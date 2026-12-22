//! Torchmaster for Horizon: the Mega Torch and the Dread Lamp keep natural spawns
//! out of a cube around themselves.
//!
//! Upstream (see `notes.md`) keeps its placed blocking lights in the level's saved data
//! and vetoes a natural spawn attempt before the entity exists. Horizon's
//! `potential_spawns` hook is that same point; `block_changed` keeps the registry exact,
//! `server_started` and `world_lifecycle` load and save the world file, and
//! `level_tick_post` prunes a light whose block is gone.
//!
//! A feral lantern's light also quiets a mob spawner: `finalize_spawn` reads the
//! block light at the spawner and cancels the spawn above vanilla's limit. That
//! is the one spawn path `potential_spawns` does not see (0.2.5).
//!
//! `register_commands` and `run_mod_command` carry `/torchmaster` and `/torchmaster list`,
//! the readout that says which lights the registry holds. It replaced the five `log`
//! calls this port used to make: the registry's R9 refuses every dependency but the SDK,
//! and the pin has no logging surface a mod may write to (see `notes.md`).
//!
//! The decisions — which block vetoes which spawn category, the cubic range, the file
//! format, the readout wording — are in [`runtime`], which uses no `mod_api` types and is
//! tested by `cargo test` alone. This file is the glue that maps each moment of the game
//! onto one of those functions.

pub mod runtime;

use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};

use mod_api::{
    self, BlockChangedEvent, BlockState, BlockUpdateFlags, ChunkLoadEvent, Command, Config,
    ConfigKind, ConfigLoadingEvent, ConfigReloadingEvent, EquipmentSlot, FinalizeSpawnEvent, Flow,
    Hand, Heightmap, Hooks, Host, HostSide, InteractionResult, ItemPart, LevelHost, LevelRef,
    LevelTickPostEvent, LightLayer, PhantomSpawnResult, PlayerSpawnPhantomsEvent,
    PotentialSpawnsEvent, RandomSource, RegisterCommandsEvent, RegisterConfigsEvent, Registrar,
    RegistrationContext, RunModCommandEvent, ServerHost, ServerStartedEvent, SpawnReason, Text,
    UseItemEvent, VillageSiegeEvent, WorldLifecycleEvent, WorldPhase,
};

use runtime::{
    FLARE_FILE_NAME, FROZEN_PEARL, Flare, INVISIBLE_LIGHT, Light, LightKind, PEARL_RADIUS,
    READOUT_DENIED, READOUT_LEVEL, STORE_DIR_NAME, STORE_FILE_NAME, Settings,
    artificial_spawn_veto, blocks, count_line, file_problem, flare_cell, flare_clamp_y,
    flare_restore, flare_surface, format_flares, format_lights, format_settings, is_flare_block,
    is_invisible_light, is_residual_light, light_lines, parse_flares, parse_lights, parse_settings,
    pearl_removals, phantom_veto, readout_permitted, remove, settings_line, should_place,
    siege_veto, spawner_light_suppresses, take_flare, upsert, upsert_flare,
};

/// The mod id the config file is registered under (`horizon-mod.toml`'s `id`).
const MOD_ID: &str = "torchmaster";

/// The lights live in `<world>/torchmaster/lights.tsv`, the path the retired bundle used,
/// so a world that already has that file keeps its lights.
const STORE_DIR: &str = STORE_DIR_NAME;
const STORE_FILE: &str = STORE_FILE_NAME;

/// The Feral Flare Lanterns live in their own file: a lantern carries per-instance
/// state (`ticks`, `cursor`, its children) the light rows have no room for.
const FLARE_FILE: &str = FLARE_FILE_NAME;

/// A chunk is 16 blocks on a side; a `chunk_load`-restored lantern sits inside it.
const CHUNK: i32 = 16;

/// Upstream checks every light on every tick; the port prunes every five seconds (100
/// ticks) instead, which only widens the window in which a removed block in an unloaded
/// chunk still vetoes.
const PRUNE_TICKS: i64 = 100;

/// A poisoned lock means a previous hook panicked mid-update; the registry is then a value
/// the mod cannot reason about, so it is not recovered from silently.
const LOCK: &str = "the torchmaster light lock is held for one short update";

/// How many lights `/torchmaster list` prints before it says how many are left out.
const LIST_LIMIT: usize = 32;

/// The placed blocking lights, whether the world file is behind them, and the last problem
/// an operator may need to know about.
#[derive(Default)]
struct Store {
    lights: Vec<Light>,
    /// Feral Flare Lanterns and the invisible lights they currently own.
    flares: Vec<Flare>,
    /// Child lights of a lantern that was broken or replaced, waiting for the next
    /// level tick: `block_changed` only gets a read-only level, so the writes
    /// happen where a writable `LevelRef` is in hand.
    flare_removals: Vec<(String, [i32; 3])>,
    dirty: bool,
    /// The blocking lights' radii, from `config/torchmaster-common.toml` (the upstream
    /// defaults when the file or a key is missing or unreadable).
    settings: Settings,
    /// The two entity-list overrides from the same file, in its order.
    overrides: runtime::EntityOverrides,
    /// A file the port could not read or write. The port once wrote this to the game log;
    /// `/torchmaster` reports it now, because R9 allows no logging crate.
    problem: Option<String>,
}

/// The mod's only state: the registry every hook below reads or writes, shared
/// with the pearl Part so a config reload reaches both.
#[derive(Default)]
struct Mod {
    store: Arc<Mutex<Store>>,
}

#[mod_api::horizon_mod]
impl Hooks for Mod {
    /// Attach the frozen pearl's behaviour to the item the content declares. The
    /// Part is asked only when that item is right-clicked; its id comes from the
    /// artefact (`ModRegistry.java:97`), not from the mod's name.
    fn register(&self, r: &mut dyn Registrar, _cx: &RegistrationContext) {
        let pearl = r.item_key(FROZEN_PEARL);
        r.item_part(
            pearl,
            PearlPart {
                store: Arc::clone(&self.store),
            },
        );
    }

    /// Declare `config/torchmaster-common.toml` with upstream's defaults; the game
    /// writes the text when the file is missing (NeoForge's `registerConfig`).
    fn register_configs(&self, _host: HostSide<'_>, event: &mut RegisterConfigsEvent<'_>) {
        let mut text = format_settings(Settings::default());
        text.push_str(&runtime::format_overrides(
            &runtime::EntityOverrides::default(),
        ));
        event
            .configs
            .push(Config::new(MOD_ID, ConfigKind::Common, &text));
    }

    /// The config was read: keep this mod's settings. Every mod hears every config,
    /// so the file's owner is checked first.
    fn config_loading(&self, _host: HostSide<'_>, event: &mut ConfigLoadingEvent<'_>) {
        self.read_settings(event.config);
    }

    /// The file changed on disk: apply the new settings without a restart.
    fn config_reloading(&self, _host: HostSide<'_>, event: &mut ConfigReloadingEvent<'_>) {
        self.read_settings(event.config);
    }

    /// Natural spawning asks which mobs could spawn at `pos`: a mega torch or dread lamp in
    /// range vetoes the category by emptying that list, which is what `Flow::Cancel` does.
    /// An entity-list override adjusts that per candidate (a `-id` lets that mob through, a
    /// `+id` denies one the category does not veto): the entries are filtered instead, and
    /// the list is cancelled only when nothing survives. With no overrides the answer is
    /// exactly the whole-list veto it always was.
    /// The host is read-only here, as the spawn pass is.
    fn potential_spawns(&self, _host: &dyn Host, event: &mut PotentialSpawnsEvent<'_>) -> Flow {
        let store = self.store.lock().expect(LOCK);
        if store.overrides.is_empty() {
            if blocks(
                event.dimension,
                event.category,
                event.pos,
                &store.lights,
                store.settings,
            ) {
                return Flow::Cancel;
            }
            return Flow::Continue;
        }
        let before = event.entries.len();
        // Copy the event's read-only fields out first: `retain` borrows the
        // entries list mutably, and these are plain values.
        let dimension = event.dimension;
        let category = event.category;
        let pos = event.pos;
        event.entries.retain(|entry| {
            !runtime::blocks_entity(
                dimension,
                category,
                &entry.entity,
                pos,
                &store.lights,
                store.settings,
                &store.overrides,
            )
        });
        if before > 0 && event.entries.is_empty() {
            return Flow::Cancel;
        }
        Flow::Continue
    }

    /// Upstream's `PlayerSpawnPhantomsEvent` handler asks the same registry the
    /// natural-spawn veto uses: `shouldBlockEntityType(PHANTOM, level,
    /// player.position(), NATURAL)` (`TorchmasterEventHandler.java:106-129`). A
    /// Mega Torch within `megaTorchRadius` of an insomniac player therefore stops
    /// the phantom attempt, while a Dread Lamp (friendly categories) does not
    /// unless one of its entity-list overrides adds the phantom. The event begins
    /// with no result: returning `None` leaves vanilla's default, and `Deny` is
    /// the one veto channel the stamped hook offers.
    fn player_spawn_phantoms(
        &self,
        host: &mut dyn ServerHost,
        event: &mut PlayerSpawnPhantomsEvent<'_>,
    ) -> Option<PhantomSpawnResult> {
        // The event names its player by UUID; their own level handle names the
        // dimension, so a light in another dimension cannot veto. No local type
        // is named here: the stamped result variant is the whole signal, which
        // keeps `uses.json` free of a `Block`-shaped false fail in `fits`.
        let player = host.player(event.player)?;
        let dimension = player.dimension(&*host)?.to_string();
        let store = self.store.lock().expect(LOCK);
        if phantom_veto(
            &dimension,
            event.pos,
            &store.lights,
            store.settings,
            &store.overrides,
        ) {
            return Some(PhantomSpawnResult::Deny);
        }
        None
    }

    /// Upstream's `VillageSiegeEvent` handler (`TorchmasterEventHandler.java:131-149`)
    /// denies the siege when `shouldBlockVillageZombieRaid(attemptedSpawnPos)` is
    /// true. The event names the dimension and the attempted spawn position
    /// directly, so this companion veto needs no player/level indirection and no
    /// guessed range: the pure rule checks the same registry with the Mega
    /// Torch's `megaTorchRadius` cube, and a Dread Lamp never answers. Returning
    /// `Flow::Cancel` sets the stamped `cancelled` field, which stops the siege.
    fn village_siege(&self, _host: &mut dyn ServerHost, event: &mut VillageSiegeEvent<'_>) -> Flow {
        // The attempted position is an entity spawn position (x/z at the block
        // centre, y at the feet block); flooring recovers the whole block cell
        // that `runtime::in_range` reproduces upstream's cubic test against.
        let pos = cell(event.attempted_pos);
        let store = self.store.lock().expect(LOCK);
        if siege_veto(event.dimension, pos, &store.lights, store.settings) {
            return Flow::Cancel;
        }
        Flow::Continue
    }

    /// A spawn is being finalized: the spawner light quietening (0.2.5) and, when
    /// `blockOnlyNaturalSpawns` is false, the blocking lights on the artificial
    /// reasons upstream widens its registry check to.
    fn finalize_spawn(&self, host: &dyn Host, event: &mut FinalizeSpawnEvent<'_>) -> Flow {
        // Only a spawner block (or trial spawner): spawn eggs, commands, breeding,
        // natural spawning and reinforcements are left to the game, as upstream does.
        if matches!(
            event.reason,
            SpawnReason::Spawner | SpawnReason::TrialSpawner
        ) {
            // Read the light at the cell the spawn would occupy, not a guessed range:
            // the lantern's `invisible_light` blocks are light 15, so the cell is above
            // vanilla's limit wherever the lantern has lit the spawner's neighbourhood.
            // Both handles are stamped: `EntitiesHost::level` resolves the dimension and
            // `LevelRef::brightness` reads the stored block light (0..=15). The matched
            // reason is the stamped spawner signal; the SDK's `SpawnSource` variant named
            // after a type is deliberately not named here, because `uses.json` reads a
            // bare `Block` as a construction and `fits --build 0b14f8a` then false-fails.
            if let Some(level) = host.level(event.dimension)
                && let Some(light) = level.brightness(host, LightLayer::Block, cell(event.pos))
                && spawner_light_suppresses(light)
            {
                event.spawn_cancelled = true;
            }
        }
        // `blockOnlyNaturalSpawns = false`: upstream also runs the registry on the
        // artificial reasons (`TorchmasterEventHandler.java:86-87`), with the mob
        // type's own list (category plus entity overrides). The mob type's own
        // classification decides which light matches; a kind the pin cannot
        // classify leaves the spawn to the game. `spawn_cancelled` is the field
        // that stops the mob (the pin maps `Flow::Cancel` to a skipped
        // finalization, which still adds an uninitialised mob).
        if artificial_reason(event.reason)
            && let Some(category) = artificial_category(host, event.kind)
        {
            let store = self.store.lock().expect(LOCK);
            if artificial_spawn_veto(
                event.dimension,
                category,
                event.kind,
                cell(event.pos),
                &store.lights,
                store.settings,
                &store.overrides,
            ) {
                event.spawn_cancelled = true;
            }
        }
        Flow::Continue
    }

    /// A block was placed, replaced or removed: a mega torch or a dread lamp enters or
    /// leaves the registry. The event carries both states, so this alone keeps the list
    /// exact for every block write in a loaded chunk.
    fn block_changed(&self, level: &dyn LevelHost, event: &mut BlockChangedEvent) {
        if event.old == event.new {
            return;
        }
        let before = light_kind(level, event.old);
        let after = light_kind(level, event.new);
        let old_flare = level.state_block(event.old).is_some_and(is_flare_block);
        let new_flare = level.state_block(event.new).is_some_and(is_flare_block);
        if before == after && old_flare == new_flare {
            return;
        }
        let dimension = event.dimension.key().id();
        let pos = [event.pos.x, event.pos.y, event.pos.z];
        let mut store = self.store.lock().expect(LOCK);
        if before != after {
            match after {
                Some(kind) => upsert(
                    &mut store.lights,
                    Light {
                        dimension: dimension.to_owned(),
                        pos,
                        kind,
                    },
                ),
                None => remove(&mut store.lights, dimension, pos),
            }
        }
        if old_flare != new_flare {
            if new_flare {
                upsert_flare(&mut store.flares, dimension, pos);
            } else if let Some(flare) = take_flare(&mut store.flares, dimension, pos) {
                // The lantern is gone: all of its invisible lights go with it,
                // just as `FeralFlareLanternBlock.onRemove` does upstream.
                store.flare_removals.extend(
                    flare
                        .children
                        .into_iter()
                        .map(|child| (dimension.to_owned(), child)),
                );
            }
        }
        store.dirty = true;
    }

    /// The server is up and its world is open: read the blocking lights the last session
    /// saved, once per open. A world that never saved has no file, which is an empty list.
    fn server_started(&self, host: &mut dyn ServerHost, _event: &mut ServerStartedEvent) {
        let (loaded, problem) = host
            .world_dir()
            .as_deref()
            .map(read_lights)
            .unwrap_or_default();
        let (lanterns, flare_problem) = host
            .world_dir()
            .as_deref()
            .map(read_flares)
            .unwrap_or_default();
        let mut store = self.store.lock().expect(LOCK);
        store.lights = loaded;
        store.flares = lanterns;
        store.dirty = false;
        store.problem = problem.or(flare_problem);
    }

    /// A chunk came into the world: the lanterns it holds are registered again, with the
    /// child lights whose cells still carry them.
    ///
    /// A lantern is a block entity upstream and carries its `childLights` in its own NBT
    /// (`FeralFlareLanternBlockEntity.java:131-159`), so a reload restores them with the
    /// block. The pin has no per-block-entity saved data a port may read at this level, and
    /// a chunk loaded from disk does not fire `block_changed`, so the port keeps its own
    /// lantern file and reconciles it here: every stored lantern inside this chunk is
    /// re-registered, keeping only the children whose cell is still `invisible_light`
    /// (a cell in an unloaded chunk is kept, as the 100-tick prune does; a cell something
    /// else took is dropped, as upstream's `checkNextChildLight` drops it).
    fn chunk_load(&self, host: &mut dyn ServerHost, event: &mut ChunkLoadEvent<'_>) {
        let dimension = event.dimension;
        let [chunk_x, chunk_z] = event.chunk;
        let min = [chunk_x * CHUNK, i32::MIN, chunk_z * CHUNK];
        let max = [min[0] + CHUNK - 1, i32::MAX, min[2] + CHUNK - 1];
        let game: &dyn Host = host;
        let Some(level) = host.levels().list_levels().into_iter().find(|level| {
            level
                .dimension()
                .id(&*host)
                .is_some_and(|id| id == dimension)
        }) else {
            return;
        };
        let mut store = self.store.lock().expect(LOCK);
        let mut restored = Vec::new();
        store.flares.retain(|flare| {
            let inside = flare.dimension == dimension
                && (min[0]..=max[0]).contains(&flare.pos[0])
                && (min[2]..=max[2]).contains(&flare.pos[2]);
            if !inside {
                return true;
            }
            let encoded: Vec<i32> = flare
                .children
                .iter()
                .map(|child| runtime::flare_encode(flare.pos, *child))
                .collect();
            let mut kept = flare.clone();
            kept.children = flare_restore(flare.pos, &encoded, |pos| {
                level
                    .block(game, pos)
                    .is_none_or(|block| is_invisible_light(&block.id(game)))
            });
            restored.push(kept);
            false
        });
        store.flares.extend(restored);
        store.dirty = true;
    }

    /// The world's own phases: write the registry before the world goes away, and forget it
    /// when an open failed, so a failed attempt cannot leak its lights into the next one.
    fn world_lifecycle(&self, host: &mut dyn ServerHost, event: &mut WorldLifecycleEvent<'_>) {
        match event.phase {
            WorldPhase::WorldCloseFinal | WorldPhase::WorldCloseFailed => {
                save(&self.store, host.world_dir());
                save_flares(&self.store, host.world_dir());
            }
            WorldPhase::WorldOpenFailed => {
                let mut store = self.store.lock().expect(LOCK);
                store.lights.clear();
                store.dirty = false;
            }
            // The phase list is not exhaustive: a later phase that is neither a close nor a
            // failed open changes nothing here.
            _ => {}
        }
    }

    /// After a level's tick: the flare lanterns write their invisible lights every tick
    /// (each one decides on its own 5-tick cadence), and every five seconds the registry
    /// drops blocking lights whose block is gone and flushes a changed file. A light in
    /// an unloaded chunk is kept; its chunk will report the truth once it loads.
    fn level_tick_post(&self, host: HostSide<'_>, event: &mut LevelTickPostEvent) {
        let HostSide::Server(host) = host else {
            // The client's levels are not where the registry lives, and a veto there would
            // only hide mobs the server already spawned.
            return;
        };
        let level = event.level;
        let world = host.world_dir();
        // The level's services are called on the handle, with the host as their context;
        // the host's own area traits are the game's side of them, not the mod's.
        let time = level.game_time(&*host);
        let dimension = level.dimension().id(&*host);
        let (Some(time), Some(dimension)) = (time, dimension) else {
            return;
        };
        // The flare writes need the mutable host, so it happens before the read-only
        // borrow that the pruning pass keeps.
        self.tick_flares(host, level, &dimension);

        if time % PRUNE_TICKS != 0 {
            return;
        }
        let game: &dyn Host = &*host;
        let mut changed = false;
        let mut store = self.store.lock().expect(LOCK);
        store.lights.retain(|light| {
            if light.dimension != dimension {
                return true;
            }
            match level.block(game, light.pos) {
                Some(block) => {
                    // Both blocks have no state properties, so the canonical id is the whole
                    // answer: the light still is the block it was placed as.
                    let current = LightKind::of_block(&block.id(game)) == Some(light.kind);
                    changed |= !current;
                    current
                }
                // The chunk is not loaded: keep the entry until it is.
                None => true,
            }
        });
        store.dirty |= changed;
        let dirty = store.dirty;
        drop(store);
        if dirty {
            save(&self.store, world.clone());
            save_flares(&self.store, world);
        }
    }

    /// `/torchmaster` and `/torchmaster list` in the server's command tree, at the
    /// gamemaster level: the detailed readout names every placed light's dimension
    /// and coordinates (and the last file problem), so it is an operator surface.
    /// A player below that level is answered with the one generic refusal.
    fn register_commands(&self, _host: &mut dyn ServerHost, event: &mut RegisterCommandsEvent<'_>) {
        event
            .commands
            .push(Command::op("torchmaster", READOUT_LEVEL).denied_message(READOUT_DENIED));
        event
            .commands
            .push(Command::op("torchmaster list", READOUT_LEVEL).denied_message(READOUT_DENIED));
        event
            .commands
            .push(Command::op("torchmaster config", READOUT_LEVEL).denied_message(READOUT_DENIED));
    }

    /// The readout: the count, the lights themselves for `list`, and the last file problem.
    /// This is where the removed `log::info!`/`log::warn!` lines went. The source is
    /// checked again here, server-side, so a caller that reaches the body by another
    /// route (a function, a future dispatcher change) is still refused with the same
    /// generic line and no coordinates or paths beyond it.
    fn run_mod_command(
        &self,
        host: &mut dyn ServerHost,
        event: &mut RunModCommandEvent<'_>,
    ) -> Flow {
        let path: Vec<&str> = event.command.literals.iter().map(String::as_str).collect();
        let lines = match path.as_slice() {
            ["torchmaster"] => {
                if !readout_permitted(event.source.permission().level()) {
                    vec![READOUT_DENIED.to_owned()]
                } else {
                    readout(&self.store, false)
                }
            }
            ["torchmaster", "list"] => {
                if !readout_permitted(event.source.permission().level()) {
                    vec![READOUT_DENIED.to_owned()]
                } else {
                    readout(&self.store, true)
                }
            }
            ["torchmaster", "config"] => {
                if !readout_permitted(event.source.permission().level()) {
                    vec![READOUT_DENIED.to_owned()]
                } else {
                    let store = self.store.lock().expect(LOCK);
                    let line = runtime::overrides_line(&store.overrides);
                    vec![settings_line(store.settings), line]
                }
            }
            _ => return Flow::Continue,
        };
        for line in lines {
            let _ = host.commands().feedback(Text::literal(line));
        }
        Flow::Cancel
    }
}

impl Mod {
    /// Keep the settings when the config is this mod's. Every mod hears every
    /// config, and another mod's text must never change this one's settings.
    fn read_settings(&self, config: &mod_api::ConfigFile) {
        if config.mod_id != MOD_ID {
            return;
        }
        let settings = parse_settings(&config.text);
        let overrides = runtime::parse_overrides(&config.text);
        let mut store = self.store.lock().expect(LOCK);
        store.settings = settings;
        store.overrides = overrides;
    }

    /// One level tick of every Feral Flare Lantern in `dimension`, plus the child
    /// lights a broken lantern left queued for removal.
    fn tick_flares(&self, host: &mut dyn ServerHost, level: LevelRef, dimension: &str) {
        let light_state = {
            let game: &dyn Host = &*host;
            game.block_state_id(INVISIBLE_LIGHT)
        };
        let (placements, removals) = {
            let mut store = self.store.lock().expect(LOCK);
            let settings = store.settings;
            let mut removals = Vec::new();
            store.flare_removals.retain(|(where_, pos)| {
                if where_ == dimension {
                    removals.push(*pos);
                    false
                } else {
                    true
                }
            });
            let mut placements = Vec::new();
            for (index, flare) in store.flares.iter_mut().enumerate() {
                if flare.dimension != dimension {
                    continue;
                }
                flare.ticks += 1;
                if !should_place(
                    flare.ticks,
                    flare.children.len(),
                    settings.flare_tick_rate,
                    settings.flare_hard_cap,
                ) {
                    continue;
                }
                let Some(state) = light_state else {
                    continue;
                };
                // Upstream draws one bounded int per axis from the level's own random
                // for every attempt and checks only that cell
                // (`FeralFlareLanternBlockEntity.java:78-84`), so the draw moves
                // vanilla's later ones exactly as the Java mod's did. A bad bound
                // cannot happen (the config clamps the radius to 1..=127); a draw of
                // 0 for a zero-radius setting is then refused by `flare_cell`.
                let diameter = 2 * settings.flare_radius;
                let Some(draws) = level.with_random(&mut *host, |random| {
                    [
                        random.next_int_bound(diameter).unwrap_or(0),
                        random.next_int_bound(diameter).unwrap_or(0),
                        random.next_int_bound(diameter).unwrap_or(0),
                    ]
                }) else {
                    continue; // a level that is closing has no random stream
                };
                let Some(cell) = flare_cell(flare.pos, settings.flare_radius, draws) else {
                    continue;
                };
                let game: &dyn Host = &*host;
                // Upstream clamps the drawn y to the column's WORLD_SURFACE
                // height plus 4 and then to the build bounds before it checks
                // the cell (`FeralFlareLanternBlockEntity.java:88-96`). The
                // heightmap is the target chunk's stored one: a read of memory
                // that loads nothing, and an unloaded column has no entry.
                let Some(surface) = level
                    .chunk_ref(game, [cell[0] >> 4, cell[2] >> 4])
                    .and_then(|chunk| chunk.heightmap(game, Heightmap::WorldSurface))
                    .and_then(|heights| flare_surface(&heights, cell))
                else {
                    continue;
                };
                let Some((min_y, height)) = level.height(game) else {
                    continue;
                };
                let pos = [
                    cell[0],
                    flare_clamp_y(cell[1], surface, min_y, min_y + height),
                    cell[2],
                ];
                let usable = match level.block(game, pos) {
                    Some(block) => {
                        let id = block.id(game);
                        matches!(
                            id.as_str(),
                            "minecraft:air" | "minecraft:cave_air" | "minecraft:void_air"
                        ) && level
                            .brightness(game, LightLayer::Block, pos)
                            .is_some_and(|light| light < settings.flare_min_light)
                    }
                    None => false, // the chunk is not loaded
                };
                if usable {
                    placements.push((index, pos, state));
                }
            }
            (placements, removals)
        };

        for pos in removals {
            let is_ours = {
                let game: &dyn Host = &*host;
                level
                    .block(game, pos)
                    .is_some_and(|block| is_invisible_light(&block.id(game)))
            };
            if is_ours {
                let _ = level.remove_block(host, pos, false);
            }
        }
        for (index, pos, state) in placements {
            let wrote = level
                .set_block(
                    host,
                    pos,
                    state,
                    BlockUpdateFlags::NEIGHBORS | BlockUpdateFlags::CLIENTS,
                )
                .unwrap_or(false);
            if wrote {
                let mut store = self.store.lock().expect(LOCK);
                if let Some(flare) = store.flares.get_mut(index) {
                    flare.children.push(pos);
                }
            }
        }
    }
}

/// The frozen pearl's right-click. `FrozenPearlItem.use` walks a `-15..=15` cube
/// around the player's own block position and removes every `invisible_light` it
/// finds, spending one durability charge per light. The game calls this Part only
/// for `torchmaster:frozen_pearl` (attached in [`Hooks::register`]); the pure
/// rules live in [`runtime`], and the shared store supplies the configured
/// `frozenPearlDurability` (`0` disables durability, as upstream's comment says).
#[derive(Clone)]
struct PearlPart {
    store: Arc<Mutex<Store>>,
}

#[mod_api::horizon_part]
impl ItemPart for PearlPart {
    fn use_item(
        &self,
        host: HostSide<'_>,
        event: &mut UseItemEvent<'_>,
    ) -> Option<InteractionResult> {
        // Only the authoritative side may remove blocks and spend the charge;
        // the client's prediction is left to the item's own use.
        let HostSide::Server(host) = host else {
            return None;
        };
        let game: &dyn Host = &*host;
        // The event names its player explicitly: unlike a command hook, a use
        // does not guarantee `players().acting_player()` is set.
        let entity = host.entity(event.player_entity_id.try_into().ok()?)?;
        let center = entity.block_position(game)?;
        let level = entity.level(game)?;

        // Upstream reads every cell of the 31×31×31 cube; an unloaded chunk
        // answers no block and contributes nothing, which is the same rule.
        let mut found = Vec::new();
        for dx in -PEARL_RADIUS..=PEARL_RADIUS {
            for dy in -PEARL_RADIUS..=PEARL_RADIUS {
                for dz in -PEARL_RADIUS..=PEARL_RADIUS {
                    let pos = [center[0] + dx, center[1] + dy, center[2] + dz];
                    if level
                        .block(game, pos)
                        .is_some_and(|block| is_residual_light(&block.id(game)))
                    {
                        found.push(pos);
                    }
                }
            }
        }

        // The item's declared max_damage is the same 1024 default; the config is
        // what upstream registers the item with, and a reload may change it.
        let max = self.store.lock().expect(LOCK).settings.pearl_durability;
        let before = event.stack.damage();
        let (removed, charges) = pearl_removals(center, &found, max, before);
        for pos in &removed {
            // Upstream calls `removeBlock(pos, false)`: no neighbour updates.
            let _ = level.remove_block(&mut *host, *pos, false);
        }
        if charges > 0 {
            let slot = match event.hand {
                Hand::Main => EquipmentSlot::MainHand,
                Hand::Off => EquipmentSlot::OffHand,
            };
            if let Some(living) = host.living(entity) {
                let damage = before.saturating_add(charges);
                if max > 0 && damage >= max {
                    // The stack is spent: upstream's loop stops on an empty
                    // `ItemStack`, so the pearl leaves the hand here.
                    let _ = living.set_equipment(&mut *host, slot, None);
                } else {
                    let mut worn = event.stack.clone();
                    worn.set_damage(damage);
                    let _ = living.set_equipment(&mut *host, slot, Some(worn));
                }
            }
        }
        Some(InteractionResult::SuccessServer)
    }
}

/// The readout lines `/torchmaster` answers with: always the count, the lights when `list`
/// asked for them, and the last file problem when there was one.
fn readout(store: &Mutex<Store>, list: bool) -> Vec<String> {
    let store = store.lock().expect(LOCK);
    let mut lines = vec![count_line(&store.lights)];
    if list {
        lines.extend(light_lines(&store.lights, LIST_LIMIT));
    }
    if let Some(problem) = &store.problem {
        lines.push(format!("torchmaster: last problem: {problem}"));
    }
    lines
}

/// The blocking light a block state names, if it is one of the port's two.
fn light_kind(level: &dyn LevelHost, state: BlockState) -> Option<LightKind> {
    level.state_block(state).and_then(LightKind::of_block)
}

/// The whole-block cell an entity spawn position floors to: x/z are block
/// centres and y is the feet block, the coordinates `runtime::in_range`
/// reproduces upstream's cubic test with.
fn cell(pos: [f64; 3]) -> [i32; 3] {
    [
        pos[0].floor() as i32,
        pos[1].floor() as i32,
        pos[2].floor() as i32,
    ]
}

/// The spawn reasons upstream widens the blocking-light registry check to when
/// `blockOnlyNaturalSpawns` is false.
///
/// `TorchmasterEventHandler.java:18-70`: the intentional reasons (spawn egg,
/// breeding, dispenser, bucket, conversion, triggered, command, event, trial
/// spawner) are always exempt, and the natural ones (`NATURAL`,
/// `CHUNK_GENERATION`, `PATROL`) are the path `potential_spawns` already
/// covers. What is left is the artificial set below; `Load` and
/// `DimensionTravel` are Horizon-only and are not spawn attempts.
fn artificial_reason(reason: SpawnReason) -> bool {
    matches!(
        reason,
        SpawnReason::Spawner
            | SpawnReason::Structure
            | SpawnReason::MobSummoned
            | SpawnReason::Jockey
            | SpawnReason::Reinforcement
    )
}

/// The category word the blocking lights match for an unspawned mob kind, on
/// the artificial spawn path.
///
/// Upstream matches the mob's `MobCategory`, but the pin forwards no
/// entity-type category query to mods (only `entity_type_is_enemy` and
/// `entity_type_is_animal`), so this classifies with the pin's own documented
/// hostile-mob helper: an `Enemy` type is the Mega Torch's `monster` family and
/// every other type is a friendly one, which the Dread Lamp matches. The
/// natural path keeps the exact category. Known difference: a monster-category
/// type that is no `Enemy` (the zombie horse, camel husk, zombie nautilus) is
/// not vetoed here, and a `Misc` non-enemy would count as friendly.
fn artificial_category(host: &dyn Host, kind: &str) -> Option<&'static str> {
    if !host.entity_type_exists(kind) {
        return None;
    }
    if host.entity_type_is_enemy(kind) {
        Some("monster")
    } else {
        Some("creature")
    }
}

/// `<world>/torchmaster/lights.tsv`, parsed; a missing file is an empty registry and any
/// other read error keeps the world playable with the lights it can still see. The error
/// text is kept for `/torchmaster` instead of being written to the game log.
fn read_lights(world: &Path) -> (Vec<Light>, Option<String>) {
    let path = world.join(STORE_DIR).join(STORE_FILE);
    match std::fs::read_to_string(&path) {
        Ok(text) => (parse_lights(&text), None),
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => (Vec::new(), None),
        Err(error) => (
            Vec::new(),
            Some(file_problem("read", STORE_FILE, &error.to_string())),
        ),
    }
}

/// The lantern file, parsed the same way the blocking lights are: a missing file is an
/// empty registry and any other read error keeps the world playable.
fn read_flares(world: &Path) -> (Vec<Flare>, Option<String>) {
    let path = world.join(STORE_DIR).join(FLARE_FILE);
    match std::fs::read_to_string(&path) {
        Ok(text) => (parse_flares(&text), None),
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => (Vec::new(), None),
        Err(error) => (
            Vec::new(),
            Some(file_problem("read", FLARE_FILE, &error.to_string())),
        ),
    }
}

/// Write the lantern file. Kept beside the blocking lights' file so one world folder
/// holds every piece of the mod's state.
fn save_flares(store: &Mutex<Store>, world: Option<PathBuf>) {
    let Some(world) = world else {
        let mut store = store.lock().expect(LOCK);
        store.problem = Some("no world folder to save the lanterns to".to_owned());
        return;
    };
    let dir = world.join(STORE_DIR);
    if let Err(error) = std::fs::create_dir_all(&dir) {
        store.lock().expect(LOCK).problem =
            Some(file_problem("create", STORE_DIR, &error.to_string()));
        return;
    }
    let path = dir.join(FLARE_FILE);
    let text = {
        let store = store.lock().expect(LOCK);
        format_flares(&store.flares)
    };
    if let Err(error) = std::fs::write(&path, text) {
        store.lock().expect(LOCK).problem =
            Some(file_problem("write", FLARE_FILE, &error.to_string()));
    }
}

/// Write the registry to its world file. A world that is already gone cannot be written to,
/// so the change is dropped and the next save of the world re-derives the list.
fn save(store: &Mutex<Store>, world: Option<PathBuf>) {
    let Some(world) = world else {
        let mut store = store.lock().expect(LOCK);
        store.dirty = false;
        store.problem = Some("no world folder to save the blocking lights to".to_owned());
        return;
    };
    let dir = world.join(STORE_DIR);
    if let Err(error) = std::fs::create_dir_all(&dir) {
        store.lock().expect(LOCK).problem =
            Some(file_problem("create", STORE_DIR, &error.to_string()));
        return;
    }
    let path = dir.join(STORE_FILE);
    let text = {
        let store = store.lock().expect(LOCK);
        format_lights(&store.lights)
    };
    match std::fs::write(&path, text) {
        Ok(()) => {
            let mut store = store.lock().expect(LOCK);
            store.dirty = false;
            store.problem = None;
        }
        Err(error) => {
            store.lock().expect(LOCK).problem =
                Some(file_problem("write", STORE_FILE, &error.to_string()));
        }
    }
}
