// Torchmaster for Horizon — the spawn-prevention engine (pure, no game access).
//
// Ported from Torchmaster 21.1.14 (mod id `torchmaster`, MIT) for Minecraft
// 1.21.1 NeoForge. Local-only until the maintainer approves publishing.
//
// Behaviour, from the mod's public documentation and upstream source:
// 1. The **Mega Torch** blocks natural spawns of non-friendly entities (in
//    vanilla, the `monster` category) in a cube of `megaTorchRadius` (default
//    64) around it (`MegatorchEntityBlockingLight.java:27-33`,
//    `VanillaCompat.registerTorchEntities`, `IDistanceLogic.Cubic`).
// 2. The **Dread Lamp** blocks natural spawns of friendly entities in a cube
//    of `dreadLampRadius` (default 64), excluding `MISC`
//    (`DreadLampEntityBlockingLight.java:24-30`,
//    `VanillaCompat.registerDreadLampEntities`).
// 3. The default `blockOnlyNaturalSpawns = true` means only the natural spawn
//    path is vetoed; spawners and every other intentional spawn is untouched.
//    The pin's `potential_spawns` hook is exactly that path.
//
// `IDistanceLogic.Cubic` tests the entity position against
// `[torch - r, torch + r + 1]` on each axis. A mob's x/z are block centre
// (`x + 0.5`) and its y is the feet block's y, so the reachable block cells are
// `[torch - r, torch + r]` on x/z and `[torch - r, torch + r + 1]` on y.
// `in_range` reproduces that exactly instead of silently squaring the cube.
//
// The Feral Flare Lantern (0.2.3) is a different family: it owns no spawn veto. It
// writes `torchmaster:invisible_light` blocks into empty, dark cells around itself
// and removes exactly those when it breaks. Its ids, light level and placement
// numbers are read from the artefact (`ModRegistry.java:82-107`,
// `FeralFlareLanternBlockEntity.java:65-124`, `TorchmasterNeoforgeConfig.java:99-120`).

pub const MEGA_TORCH: &str = "torchmaster:megatorch";
pub const DREAD_LAMP: &str = "torchmaster:dreadlamp";

/// Upstream's `megaTorchRadius` / `dreadLampRadius` default
/// (`TorchmasterNeoforgeConfig.java:67-76`).
pub const RADIUS: i32 = 64;

/// The blocking lights' radii and the flare/pearl numbers, read from the mod's
/// own config file (`config/torchmaster-common.toml`). Upstream keeps one radius
/// per block (`megaTorchRadius`, `dreadLampRadius`; `TorchmasterNeoforgeConfig.java:67-76`),
/// both 64 by default, and its phantom and village-siege checks use the Mega
/// Torch's radius as well (`TorchmasterEventHandler.java:106-149`). The feral
/// lantern's radius, cadence, light target and hard cap and the frozen pearl's
/// durability are the same file's other keys (`:99-125`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Settings {
    pub mega_torch_radius: i32,
    pub dread_lamp_radius: i32,
    pub flare_radius: i32,
    pub flare_tick_rate: u64,
    pub flare_min_light: i32,
    pub flare_hard_cap: usize,
    pub pearl_durability: u32,
    /// `blockOnlyNaturalSpawns` (upstream default **true**): only the natural
    /// spawn path is vetoed. `false` widens the veto to the artificial reasons
    /// the pin exposes (`TorchmasterEventHandler.java:86-87`).
    pub block_only_natural_spawns: bool,
    /// `blockVillageSieges` (upstream default **true**): a Mega Torch vetoes a
    /// village siege. `false` lets every raid through (`:134`).
    pub block_village_sieges: bool,
}

impl Default for Settings {
    fn default() -> Self {
        Self {
            mega_torch_radius: RADIUS,
            dread_lamp_radius: RADIUS,
            flare_radius: FLARE_RADIUS,
            flare_tick_rate: FLARE_TICK_RATE,
            flare_min_light: FLARE_MIN_LIGHT,
            flare_hard_cap: FLARE_HARD_CAP,
            pearl_durability: PEARL_DURABILITY,
            block_only_natural_spawns: true,
            block_village_sieges: true,
        }
    }
}

impl Settings {
    /// The radius this kind of blocking light vetoes with.
    #[must_use]
    pub fn radius(self, kind: LightKind) -> i32 {
        match kind {
            LightKind::MegaTorch => self.mega_torch_radius,
            LightKind::DreadLamp => self.dread_lamp_radius,
        }
    }
}

/// The config file's text for `settings`: upstream's keys with their values.
#[must_use]
pub fn format_settings(settings: Settings) -> String {
    format!(
        "# Torchmaster: the radius in blocks of each blocking light's veto cube.\n\
         # These are the upstream defaults (TorchmasterNeoforgeConfig.java:67-125).\n\
         megaTorchRadius = {}\n\
         dreadLampRadius = {}\n\
         feralFlareRadius = {}\n\
         feralFlareTickRate = {}\n\
         feralFlareMinLightLevel = {}\n\
         feralFlareLanternLightCountHardcap = {}\n\
         frozenPearlDurability = {}\n\
         blockOnlyNaturalSpawns = {}\n\
         blockVillageSieges = {}\n",
        settings.mega_torch_radius,
        settings.dread_lamp_radius,
        settings.flare_radius,
        settings.flare_tick_rate,
        settings.flare_min_light,
        settings.flare_hard_cap,
        settings.pearl_durability,
        settings.block_only_natural_spawns,
        settings.block_village_sieges
    )
}

/// The one-line readout of the settings the mod currently holds:
/// `/torchmaster config` prints it, so an operator can see the effective values
/// (after a live reload) without a log. Same keys and order as the file.
#[must_use]
pub fn settings_line(settings: Settings) -> String {
    format!(
        "torchmaster: config megaTorchRadius={} dreadLampRadius={} feralFlareRadius={} \
         feralFlareTickRate={} feralFlareMinLightLevel={} feralFlareLanternLightCountHardcap={} \
         frozenPearlDurability={} blockOnlyNaturalSpawns={} blockVillageSieges={}",
        settings.mega_torch_radius,
        settings.dread_lamp_radius,
        settings.flare_radius,
        settings.flare_tick_rate,
        settings.flare_min_light,
        settings.flare_hard_cap,
        settings.pearl_durability,
        settings.block_only_natural_spawns,
        settings.block_village_sieges
    )
}

/// Parse the config text. Sections, comments and unknown keys are ignored; a
/// value that is not a non-negative integer keeps the default, and one outside
/// upstream's declared range is clamped to it (NeoForge's `defineInRange`), so a
/// hand-edited file can neither overflow the flare's cube nor silently disable a
/// key.
#[must_use]
pub fn parse_settings(text: &str) -> Settings {
    let mut settings = Settings::default();
    for line in text.lines() {
        let line = line.split('#').next().unwrap_or("").trim();
        let Some((key, value)) = line.split_once('=') else {
            continue;
        };
        let value = value.trim();
        match key.trim().trim_matches('"') {
            "megaTorchRadius" => set(&mut settings.mega_torch_radius, value, 0..=i32::MAX),
            "dreadLampRadius" => set(&mut settings.dread_lamp_radius, value, 0..=i32::MAX),
            "feralFlareRadius" => set(&mut settings.flare_radius, value, 1..=127),
            "feralFlareTickRate" => {
                set(&mut settings.flare_tick_rate, value, 1..=(i32::MAX as u64));
            }
            "feralFlareMinLightLevel" => set(&mut settings.flare_min_light, value, 0..=15),
            "feralFlareLanternLightCountHardcap" => {
                set(&mut settings.flare_hard_cap, value, 0..=32767);
            }
            "frozenPearlDurability" => set(&mut settings.pearl_durability, value, 0..=32767),
            "blockOnlyNaturalSpawns" => set_bool(&mut settings.block_only_natural_spawns, value),
            "blockVillageSieges" => set_bool(&mut settings.block_village_sieges, value),
            _ => {}
        }
    }
    settings
}

/// Keep the default when `value` is not a non-negative integer of `T`; store it
/// clamped to `range`, the bounds upstream declares for that key.
fn set<T>(target: &mut T, value: &str, range: std::ops::RangeInclusive<T>)
where
    T: std::str::FromStr + Ord + Default + Copy,
{
    let Ok(parsed) = value.parse::<T>() else {
        return;
    };
    if parsed < T::default() {
        return;
    }
    *target = parsed.clamp(*range.start(), *range.end());
}

/// Keep the default when `value` is not `true` or `false`: NeoForge's boolean
/// config reads exactly those two words, so anything else is a hand-edited
/// file's mistake and must not silently flip a toggle.
fn set_bool(target: &mut bool, value: &str) {
    match value {
        "true" => *target = true,
        "false" => *target = false,
        _ => {}
    }
}

/// The lantern block id (`ModRegistry.java:82`).
pub const FERAL_FLARE_LANTERN: &str = "torchmaster:feral_flare_lantern";
/// The invisible light block it writes (`ModRegistry.java:100`).
pub const INVISIBLE_LIGHT: &str = "torchmaster:invisible_light";
/// `feralFlareRadius` (NeoForge default 16, `TorchmasterNeoforgeConfig.java:99-102`).
pub const FLARE_RADIUS: i32 = 16;
/// `feralFlareTickRate` (NeoForge default 5, `TorchmasterNeoforgeConfig.java:104-107`).
pub const FLARE_TICK_RATE: u64 = 5;
/// `feralFlareMinLightLevel` (NeoForge default 10, `TorchmasterNeoforgeConfig.java:109-112`).
pub const FLARE_MIN_LIGHT: i32 = 10;
/// `feralFlareLanternLightCountHardcap` (NeoForge default 255, `:114-120`).
pub const FLARE_HARD_CAP: usize = 255;
/// Both blocks declare `.lightLevel(state -> 15)` (`ModRegistry.java:87,102`).
pub const FLARE_LIGHT_LEVEL: u8 = 15;

/// The two blocking lights this slice carries.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum LightKind {
    MegaTorch,
    DreadLamp,
}

impl LightKind {
    /// The light a block id names, if it is one of the port's blocking lights.
    #[must_use]
    pub fn of_block(name: &str) -> Option<Self> {
        match name {
            MEGA_TORCH => Some(Self::MegaTorch),
            DREAD_LAMP => Some(Self::DreadLamp),
            _ => None,
        }
    }

    /// The block id this light is placed as.
    #[must_use]
    pub fn block(self) -> &'static str {
        match self {
            Self::MegaTorch => MEGA_TORCH,
            Self::DreadLamp => DREAD_LAMP,
        }
    }

    /// The word the world file and the `/torchmaster` readout use for this light.
    #[must_use]
    pub fn name(self) -> &'static str {
        match self {
            Self::MegaTorch => "megatorch",
            Self::DreadLamp => "dreadlamp",
        }
    }

    /// The light a world-file word names.
    #[must_use]
    pub fn of_name(name: &str) -> Option<Self> {
        match name {
            "megatorch" => Some(Self::MegaTorch),
            "dreadlamp" => Some(Self::DreadLamp),
            _ => None,
        }
    }

    /// Whether this light vetoes a spawn of `category` (`MobCategory.name()`).
    /// The mega torch takes every non-friendly category (`monster`); the dread
    /// lamp takes every friendly one except `misc`.
    #[must_use]
    pub fn blocks_category(self, category: &str) -> bool {
        match self {
            Self::MegaTorch => category == "monster",
            Self::DreadLamp => !matches!(category, "monster" | "misc"),
        }
    }
}

/// One placed blocking light.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Light {
    pub dimension: String,
    pub pos: [i32; 3],
    pub kind: LightKind,
}

/// `IDistanceLogic.Cubic.isPositionInRange` for a spawn attempt at `pos`.
#[must_use]
pub fn in_range(light: [i32; 3], pos: [i32; 3], radius: i32) -> bool {
    // The entity is at the block centre on x/z and at the feet block's y;
    // upstream's `[torch - r, torch + r + 1]` therefore covers
    // `[torch - r, torch + r]` in whole x/z cells and one extra y layer.
    let x = f64::from(pos[0]) + 0.5;
    let y = f64::from(pos[1]);
    let z = f64::from(pos[2]) + 0.5;
    let reach = f64::from(radius);
    let within = |value: f64, centre: i32| {
        value >= f64::from(centre) - reach && value <= f64::from(centre) + reach + 1.0
    };
    within(x, light[0]) && within(y, light[1]) && within(z, light[2])
}

/// Whether a candidate spawn at `pos` is vetoed by any light in `lights`,
/// each light tested at its own configured radius.
#[must_use]
pub fn blocks(
    dimension: &str,
    category: &str,
    pos: [i32; 3],
    lights: &[Light],
    settings: Settings,
) -> bool {
    lights.iter().any(|light| {
        light.dimension == dimension
            && light.kind.blocks_category(category)
            && in_range(light.pos, pos, settings.radius(light.kind))
    })
}

// ---- the entity-list overrides (0.2.15) --------------------------------------------

/// The Mega Torch's entity-list override key (`TorchmasterNeoforgeConfig.java:77-89`).
pub const MEGA_OVERRIDES_KEY: &str = "megaTorchEntityBlockListOverrides";
/// The Dread Lamp's entity-list override key (`:91-97`).
pub const DREAD_OVERRIDES_KEY: &str = "dreadLampEntityBlockListOverrides";

/// One parsed `+id`/`-id` entry of an entity-list override.
///
/// Upstream keeps each light's block list as a set of entity types and applies
/// these entries on top of it (`EntityFilterList.applyListOverrides`,
/// `EntityFilterList.java:38-70`): `+` adds the entity (its spawns are denied)
/// and `-` removes it (its spawns are allowed).
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct EntityOverride {
    /// `true` for `+` (deny), `false` for `-` (allow).
    pub deny: bool,
    /// The entity type id, namespace included (`minecraft:creeper`).
    pub entity: String,
}

/// The two entity-list overrides, in config order.
///
/// Order is the behaviour: upstream applies the entries one after another to
/// the base list, so `["-minecraft:creeper", "+minecraft:creeper"]` ends denied.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct EntityOverrides {
    pub mega: Vec<EntityOverride>,
    pub dread: Vec<EntityOverride>,
}

impl EntityOverrides {
    /// The list a light of `kind` reads.
    #[must_use]
    pub fn of(&self, kind: LightKind) -> &[EntityOverride] {
        match kind {
            LightKind::MegaTorch => self.mega.as_slice(),
            LightKind::DreadLamp => self.dread.as_slice(),
        }
    }

    /// Whether `kind` blocks a spawn of `entity` in `category`: the light's
    /// category list, then every override entry in order, a `+` forcing deny
    /// and a `-` forcing allow.
    #[must_use]
    pub fn blocks(&self, kind: LightKind, entity: &str, category: &str) -> bool {
        let mut blocked = kind.blocks_category(category);
        for entry in self.of(kind) {
            if entry.entity == entity {
                blocked = entry.deny;
            }
        }
        blocked
    }

    /// Whether both lists are empty, the default config.
    #[must_use]
    pub fn is_empty(&self) -> bool {
        self.mega.is_empty() && self.dread.is_empty()
    }
}

/// Parse one override entry. Upstream's validator is
/// `[+-][a-z0-9_-]+:[a-z0-9_-]+` (`EntityFilterList.FILTER_PATTERN`), so an
/// entry without a prefix, a namespace or a colon is no override at all.
#[must_use]
pub fn parse_override(text: &str) -> Option<EntityOverride> {
    let mut chars = text.chars();
    let deny = match chars.next()? {
        '+' => true,
        '-' => false,
        _ => return None,
    };
    let entity = chars.as_str();
    let (namespace, path) = entity.split_once(':')?;
    let valid = |part: &str| {
        !part.is_empty()
            && part
                .chars()
                .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || matches!(c, '_' | '-'))
    };
    if !(valid(namespace) && valid(path)) {
        return None;
    }
    Some(EntityOverride {
        deny,
        entity: entity.to_owned(),
    })
}

/// Parse the two entity-list override keys from the config text.
///
/// Each is a TOML-style list of quoted `+id`/`-id` strings, on one line or
/// wrapped over several. Entries that do not match upstream's filter pattern
/// are skipped, as `applyListOverrides` skips them (`EntityFilterList.java:43-70`).
#[must_use]
pub fn parse_overrides(text: &str) -> EntityOverrides {
    let mut overrides = EntityOverrides::default();
    let mut lines = text.lines();
    while let Some(raw) = lines.next() {
        let line = raw.split('#').next().unwrap_or("").trim();
        let Some((key, value)) = line.split_once('=') else {
            continue;
        };
        let key = key.trim().trim_matches('"');
        let list = if key == MEGA_OVERRIDES_KEY {
            &mut overrides.mega
        } else if key == DREAD_OVERRIDES_KEY {
            &mut overrides.dread
        } else {
            continue;
        };
        let mut value = value.trim().to_owned();
        while !value.contains(']') {
            let Some(next) = lines.next() else { break };
            value.push(' ');
            value.push_str(next.split('#').next().unwrap_or("").trim());
        }
        // TOML string literals: the text between an odd and an even quote.
        for (index, part) in value.split('"').enumerate() {
            if index % 2 == 1
                && let Some(entry) = parse_override(part)
            {
                list.push(entry);
            }
        }
    }
    overrides
}

/// The config text of both override keys: upstream's empty default.
#[must_use]
pub fn format_overrides(overrides: &EntityOverrides) -> String {
    format!(
        "# Entity-list overrides: a \"+id\" entry denies that entity's spawns and a \"-id\" allows them.\n\
         {} = {}\n{} = {}\n",
        MEGA_OVERRIDES_KEY,
        list_text(&overrides.mega),
        DREAD_OVERRIDES_KEY,
        list_text(&overrides.dread)
    )
}

/// One override list as the config and the readout write it.
fn list_text(list: &[EntityOverride]) -> String {
    let entries: Vec<String> = list
        .iter()
        .map(|entry| {
            let sign = if entry.deny { '+' } else { '-' };
            format!("\"{sign}{}\"", entry.entity)
        })
        .collect();
    format!("[{}]", entries.join(", "))
}

/// The `/torchmaster config` line for the overrides, after the settings line.
#[must_use]
pub fn overrides_line(overrides: &EntityOverrides) -> String {
    format!(
        "torchmaster: entity overrides megatorch={} dreadlamp={}",
        id_text(&overrides.mega),
        id_text(&overrides.dread)
    )
}

/// One override list as the readout names it: `[+id,-id]`, no quotes.
fn id_text(list: &[EntityOverride]) -> String {
    let entries: Vec<String> = list
        .iter()
        .map(|entry| {
            let sign = if entry.deny { '+' } else { '-' };
            format!("{sign}{}", entry.entity)
        })
        .collect();
    format!("[{}]", entries.join(","))
}

/// Whether a candidate spawn of `entity` in `category` at `pos` is vetoed by
/// any light in `lights`.
///
/// Like [`blocks`], but each light's entity list is its category default
/// adjusted by that kind's entity-list overrides: a `+` entry denies an entity
/// whose category the light does not veto, and a `-` entry allows one it does
/// (`EntityFilterList.java:38-70`, `MegatorchEntityBlockingLight.java:27-33`).
#[must_use]
pub fn blocks_entity(
    dimension: &str,
    category: &str,
    entity: &str,
    pos: [i32; 3],
    lights: &[Light],
    settings: Settings,
    overrides: &EntityOverrides,
) -> bool {
    lights.iter().any(|light| {
        light.dimension == dimension
            && in_range(light.pos, pos, settings.radius(light.kind))
            && overrides.blocks(light.kind, entity, category)
    })
}

/// The one entity type the phantom hook names: upstream's
/// `onPlayerSpawnPhantoms` asks `shouldBlockEntityType(EntityType.PHANTOM, …)`
/// (`TorchmasterEventHandler.java:106-129`).
pub const PHANTOM: &str = "minecraft:phantom";

/// Whether a phantom spawn attempt near the player at `pos` is vetoed.
///
/// Upstream's `onPlayerSpawnPhantoms` calls `shouldBlockEntityType(EntityType.PHANTOM,
/// level, player.position(), MobSpawnType.NATURAL)` — the same mega-torch rule as
/// the natural-spawn veto, so the range is `megaTorchRadius`. A phantom is in the
/// `monster` category, so only the Mega Torch's list matches by default; the
/// Dread Lamp's friendly list does not. The entity list is the light's category
/// list adjusted by the entity-list overrides, exactly as on the natural path
/// (`FilteredLightManager.shouldBlockEntityType` consults the same registry
/// here), so a `-minecraft:phantom` entry re-opens this veto and a `+` entry on
/// either light's list can close it.
/// Source: `common/.../events/TorchmasterEventHandler.java:106-129`.
#[must_use]
pub fn phantom_veto(
    dimension: &str,
    pos: [i32; 3],
    lights: &[Light],
    settings: Settings,
    overrides: &EntityOverrides,
) -> bool {
    blocks_entity(
        dimension, "monster", PHANTOM, pos, lights, settings, overrides,
    )
}

/// Whether a village siege that found `pos` is vetoed by any light in `lights`.
///
/// Upstream's `FilteredLightManager.shouldBlockVillageZombieRaid` ORs every
/// registered light's `shouldBlockVillageZombieRaid(pos)`; the Mega Torch's is
/// the cubic radius check with `megaTorchRadius` (with **no** entity-type filter
/// — a siege is by definition a zombie raid) and the Dread Lamp's returns
/// `false` unconditionally (`DreadLampEntityBlockingLight.java:35-39`). The port
/// keeps that asymmetry: only a Mega Torch in the same dimension and within the
/// configured Mega Torch radius vetoes, regardless of the attempted spawn's
/// category. Source: `MegatorchEntityBlockingLight.java:35-38`,
/// `TorchmasterNeoforgeConfig.java:67-70`, `TorchmasterEventHandler.java:131-149`.
#[must_use]
pub fn siege_veto(dimension: &str, pos: [i32; 3], lights: &[Light], settings: Settings) -> bool {
    // `onVillageSiege` returns before the registry check when the toggle is off
    // (`TorchmasterEventHandler.java:134`), so no light can veto the raid.
    if !settings.block_village_sieges {
        return false;
    }
    lights.iter().any(|light| {
        light.dimension == dimension
            && light.kind == LightKind::MegaTorch
            && in_range(light.pos, pos, settings.mega_torch_radius)
    })
}

/// Whether an **artificial** spawn of `entity` in `category` at `pos` is vetoed by `lights`.
///
/// `potential_spawns` only sees the natural path. Upstream's `CheckSpawn`
/// handler checks the same registry for non-natural reasons too, but only when
/// `blockOnlyNaturalSpawns` is `false` (`TorchmasterEventHandler.java:86-87`);
/// with the default `true` every artificial spawn is left to the game. The
/// caller at `finalize_spawn` decides which reasons upstream would widen to and
/// supplies the unspawned mob's type and category word; this rule is the flag
/// plus the same light/entity-list/dimension/range test as [`blocks_entity`],
/// so the entity-list overrides adjust it exactly as they do the natural path
/// (upstream consults one registry at every gate).
#[must_use]
pub fn artificial_spawn_veto(
    dimension: &str,
    category: &str,
    entity: &str,
    pos: [i32; 3],
    lights: &[Light],
    settings: Settings,
    overrides: &EntityOverrides,
) -> bool {
    !settings.block_only_natural_spawns
        && blocks_entity(
            dimension, category, entity, pos, lights, settings, overrides,
        )
}

/// Insert `light`, replacing a light already at the same dimension and
/// position (a mega torch swapped for a dread lamp keeps one entry).
pub fn upsert(lights: &mut Vec<Light>, light: Light) {
    match lights
        .iter_mut()
        .find(|held| held.dimension == light.dimension && held.pos == light.pos)
    {
        Some(held) => *held = light,
        None => lights.push(light),
    }
}

/// Remove the light at `dimension`/`pos`, if any.
pub fn remove(lights: &mut Vec<Light>, dimension: &str, pos: [i32; 3]) {
    lights.retain(|light| !(light.dimension == dimension && light.pos == pos));
}

/// Parse `<world>/torchmaster/lights.tsv`: `dimension<TAB>x<TAB>y<TAB>z<TAB>kind`.
/// Blank lines, unknown kinds and malformed numbers are ignored.
#[must_use]
pub fn parse_lights(text: &str) -> Vec<Light> {
    text.lines()
        .filter_map(|line| {
            let mut fields = line.split('\t');
            let dimension = fields.next()?;
            let x = fields.next()?.parse::<i32>().ok()?;
            let y = fields.next()?.parse::<i32>().ok()?;
            let z = fields.next()?.parse::<i32>().ok()?;
            let kind = LightKind::of_name(fields.next()?)?;
            if dimension.is_empty() || fields.next().is_some() {
                return None;
            }
            Some(Light {
                dimension: dimension.to_owned(),
                pos: [x, y, z],
                kind,
            })
        })
        .collect()
}

/// The persisted form of `lights`, one light per line.
#[must_use]
pub fn format_lights(lights: &[Light]) -> String {
    let mut text = String::new();
    for light in lights {
        text.push_str(&format!(
            "{}\t{}\t{}\t{}\t{}\n",
            light.dimension,
            light.pos[0],
            light.pos[1],
            light.pos[2],
            light.kind.name()
        ));
    }
    text
}

/// The one-line summary the `/torchmaster` readout prints: how many blocking lights the
/// registry holds, per kind. This is what the removed `log::info!` call said when a world
/// loaded its lights.
#[must_use]
pub fn count_line(lights: &[Light]) -> String {
    if lights.is_empty() {
        return "torchmaster: no blocking lights".to_owned();
    }
    let mega = lights
        .iter()
        .filter(|light| light.kind == LightKind::MegaTorch)
        .count();
    let dread = lights.len() - mega;
    let mut kinds = Vec::new();
    if mega > 0 {
        kinds.push(format!("{mega} megatorch"));
    }
    if dread > 0 {
        kinds.push(format!("{dread} dreadlamp"));
    }
    let plural = if lights.len() == 1 { "" } else { "s" };
    format!(
        "torchmaster: {} blocking light{plural}: {}",
        lights.len(),
        kinds.join(", ")
    )
}

/// One readout line per light, in registry order, at most `max` of them: the placed light's
/// dimension, position and kind. A longer registry ends with a line saying how many were
/// left out, so the readout is never silently truncated.
#[must_use]
pub fn light_lines(lights: &[Light], max: usize) -> Vec<String> {
    let mut lines: Vec<String> = lights
        .iter()
        .take(max)
        .map(|light| {
            format!(
                "torchmaster: {} {} {} {} {}",
                light.dimension,
                light.pos[0],
                light.pos[1],
                light.pos[2],
                light.kind.name()
            )
        })
        .collect();
    if lights.len() > max {
        lines.push(format!("torchmaster: … {} more", lights.len() - max));
    }
    lines
}

// ---- the readout's operator gate and path-free problems (0.2.10) -------------------

/// The permission level the `/torchmaster` readout needs: gamemasters (2),
/// the level vanilla puts `/data` at. The detailed readout names every placed
/// light's dimension and coordinates, which is an operator surface, not a
/// player-facing summary.
pub const READOUT_LEVEL: u8 = 2;

/// The whole answer a caller below [`READOUT_LEVEL`] receives: no count, no
/// coordinates, no file problem, and no host path.
pub const READOUT_DENIED: &str = "torchmaster: operators only";

/// Whether a command source at permission `level` may read the readout.
#[must_use]
pub fn readout_permitted(level: u8) -> bool {
    level >= READOUT_LEVEL
}

/// The world folder the registry files live in, named without any host path.
pub const STORE_DIR_NAME: &str = "torchmaster";
/// The blocking-lights file name.
pub const STORE_FILE_NAME: &str = "lights.tsv";
/// The lantern file name.
pub const FLARE_FILE_NAME: &str = "flares.tsv";

/// One world-file problem as the readout reports it: the action and the bare
/// file name only. Callers pass a file *name*, never a filesystem path, so no
/// host segment (`/home/…`, a socket path) can reach a player-facing line.
#[must_use]
pub fn file_problem(action: &str, name: &str, error: &str) -> String {
    format!("{action} {name}: {error}")
}

/// One placed Feral Flare Lantern and the invisible lights it currently owns.
///
/// Upstream keeps this in the lantern's block entity (`lights`, `ticks`,
/// `useLoS` in `FeralFlareLanternBlockEntity.java:132-159`). The port keeps the
/// same shape in the mod's store: the lights live until the lantern breaks or
/// is replaced, when all of them are removed (`removeChildLights`, `:177-188`).
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Flare {
    pub dimension: String,
    pub pos: [i32; 3],
    pub children: Vec<[i32; 3]>,
    /// The old nearest-first walk's resume point. Kept so a `flares.tsv` written
    /// by an earlier version still parses (and round-trips) unchanged; placement
    /// no longer reads it.
    pub cursor: usize,
    /// Ticks since placement; placement is attempted every configured
    /// `feralFlareTickRate`.
    pub ticks: u64,
}

impl Flare {
    /// A freshly placed lantern owns no lights and has made no attempts.
    #[must_use]
    pub fn new(dimension: String, pos: [i32; 3]) -> Self {
        Self {
            dimension,
            pos,
            children: Vec::new(),
            cursor: 0,
            ticks: 0,
        }
    }
}

// ---- the flare registry's world file (0.2.8) -------------------------------------

/// The persisted form of the flare registry: one lantern per line,
/// `dimension<TAB>x<TAB>y<TAB>z<TAB>ticks<TAB>cursor<TAB>child,child,…`.
///
/// The blocking lights travel in `lights.tsv` and the lanterns in their own file,
/// because a lantern carries per-instance state (`ticks`, `cursor`, `children`)
/// that the light rows have no room for. `children` are written as offsets
/// through [`flare_encode`], so the rows stay short and the decode is the same
/// arithmetic a reloaded lantern applies.
#[must_use]
pub fn format_flares(flares: &[Flare]) -> String {
    let mut text = String::new();
    for flare in flares {
        let children: Vec<String> = flare
            .children
            .iter()
            .map(|child| flare_encode(flare.pos, *child).to_string())
            .collect();
        text.push_str(&format!(
            "{}\t{}\t{}\t{}\t{}\t{}\t{}\n",
            flare.dimension,
            flare.pos[0],
            flare.pos[1],
            flare.pos[2],
            flare.ticks,
            flare.cursor,
            children.join(",")
        ));
    }
    text
}

/// Parse the lantern file. Blank lines and malformed rows are ignored: a world
/// that half-wrote a file keeps the lanterns it can still read.
#[must_use]
pub fn parse_flares(text: &str) -> Vec<Flare> {
    text.lines()
        .filter_map(|line| {
            let mut fields = line.split('\t');
            let dimension = fields.next()?;
            let x = fields.next()?.parse::<i32>().ok()?;
            let y = fields.next()?.parse::<i32>().ok()?;
            let z = fields.next()?.parse::<i32>().ok()?;
            let ticks = fields.next()?.parse::<u64>().ok()?;
            let cursor = fields.next()?.parse::<usize>().ok()?;
            let children = fields.next()?;
            if dimension.is_empty() || fields.next().is_some() {
                return None;
            }
            let origin = [x, y, z];
            let mut flare = Flare::new(dimension.to_owned(), origin);
            flare.ticks = ticks;
            flare.cursor = cursor;
            flare.children = children
                .split(',')
                .filter(|cell| !cell.is_empty())
                .filter_map(|cell| cell.parse::<i32>().ok())
                .map(|encoded| flare_decode(origin, encoded))
                .collect();
            Some(flare)
        })
        .collect()
}

// ---- flare child-light persistence (0.2.8) --------------------------------------

/// Upstream packs one child light's offset into three signed bytes.
///
/// `FeralFlareLanternBlockEntity.encodePosition` is
/// `((x & 0xFF) << 16) + ((y & 0xFF) << 8) + (z & 0xFF)` against the lantern's
/// own position, and `decodePosition` reads each byte back as `i8`. The lantern's
/// radius is 16, so every offset fits a byte and the round trip is exact for
/// every cell the port can place. Source: `…BlockEntity.java:190-203`.
#[must_use]
pub fn flare_encode(origin: [i32; 3], target: [i32; 3]) -> i32 {
    let axis = |value: i32, centre: i32| (value - centre) & 0xFF;
    (axis(target[0], origin[0]) << 16)
        | (axis(target[1], origin[1]) << 8)
        | axis(target[2], origin[2])
}

/// The cell an offset pair encodes, read back as three signed bytes — the same
/// arithmetic upstream's `decodePosition` performs, so a stored offset means the
/// cell upstream would have restored.
#[must_use]
pub fn flare_decode(origin: [i32; 3], encoded: i32) -> [i32; 3] {
    let byte = |shift: u32| ((encoded >> shift) & 0xFF) as u8 as i8;
    [
        origin[0] + i32::from(byte(16)),
        origin[1] + i32::from(byte(8)),
        origin[2] + i32::from(byte(0)),
    ]
}

/// The children a reloaded lantern keeps: those whose light is still there.
///
/// Upstream stores its child positions in the block entity's own NBT
/// (`lights`, an `IntArrayTag`) and, on load, trusts them; `checkNextChildLight`
/// then drops any whose block is no longer `invisible_light`. The pin has no
/// per-block-entity saved data a port may read at this tier, so the port reads
/// the stored lights back from the chunk instead: `still_present` is the
/// game-side test (the block at that cell is still the lantern's light).
/// A cell in an unloaded chunk answers `true` — the port keeps the entry, which
/// is the same rule the 100-tick prune applies.
#[must_use]
pub fn flare_restore<F>(origin: [i32; 3], stored: &[i32], still_present: F) -> Vec<[i32; 3]>
where
    F: Fn([i32; 3]) -> bool,
{
    stored
        .iter()
        .copied()
        .map(|encoded| flare_decode(origin, encoded))
        .filter(|pos| still_present(*pos))
        .collect()
}

/// Whether a block id names the lantern (as opposed to either blocking light).
#[must_use]
pub fn is_flare_block(name: &str) -> bool {
    name == FERAL_FLARE_LANTERN
}

/// Whether a block id names the invisible light the lantern writes.
#[must_use]
pub fn is_invisible_light(name: &str) -> bool {
    name == INVISIBLE_LIGHT
}

/// The cell one placement attempt targets, from upstream's own draws.
///
/// `FeralFlareLanternBlockEntity.tick` draws one `level.random.nextInt(diameter)`
/// per axis, x then y then z, and targets `radius - draw` on that axis with
/// `diameter = radius * 2` (`…BlockEntity.java:78-84`), so each offset is in
/// `-radius + 1 ..= radius`. `draws` are those three bounded draws in order; a
/// draw outside `0..diameter` is not one the game can produce and returns
/// `None`, as does a radius below 1 (no cube).
#[must_use]
pub fn flare_cell(origin: [i32; 3], radius: i32, draws: [i32; 3]) -> Option<[i32; 3]> {
    let diameter = 2 * radius;
    if radius < 1 || draws.iter().any(|draw| !(0..diameter).contains(draw)) {
        return None;
    }
    Some([
        origin[0] + radius - draws[0],
        origin[1] + radius - draws[1],
        origin[2] + radius - draws[2],
    ])
}

/// Which of a chunk's 256 heightmap columns `pos` names.
///
/// `ChunkRef::heightmap` returns the heights in vanilla's order, `x + z * 16`,
/// with `x` and `z` each `0..15` inside the chunk.
#[must_use]
pub fn flare_column(pos: [i32; 3]) -> usize {
    (pos[0].rem_euclid(16) + pos[2].rem_euclid(16) * 16) as usize
}

/// The surface height of `pos`'s column in a chunk's heightmap, when it has one.
///
/// `heights` is a `ChunkRef::heightmap` read: one `i16` per column of the
/// chunk, `x + z * 16`, the y one above the column's highest block that counts
/// for the heightmap kind.
#[must_use]
pub fn flare_surface(heights: &[i16], pos: [i32; 3]) -> Option<i32> {
    heights.get(flare_column(pos)).copied().map(i32::from)
}

/// One drawn y, clamped as upstream does before it checks the cell.
///
/// `FeralFlareLanternBlockEntity.java:88-96` first clamps the drawn y to the
/// `WORLD_SURFACE` heightmap's height plus 4 (the column's first free cell plus
/// four), then to `[getMinBuildHeight, getMaxBuildHeight]`; `max_y` is the
/// exclusive max build height, which upstream clamps to as well. `surface`,
/// `min_y` and `max_y` are what the level reports for the drawn column.
#[must_use]
pub fn flare_clamp_y(y: i32, surface: i32, min_y: i32, max_y: i32) -> i32 {
    // `min_y <= max_y` is what `LevelRef::height` reports (min Y and a positive height).
    y.min(surface + 4).clamp(min_y, max_y)
}

/// Whether this tick should place a light: every `rate` ticks and below the cap.
///
/// Upstream tests `childLights.size() > hardcap`, which places one more light
/// than the configured cap. The port uses `>=`, so 255 really is the maximum.
#[must_use]
pub fn should_place(ticks: u64, children: usize, rate: u64, hardcap: usize) -> bool {
    rate > 0 && ticks > 0 && ticks.is_multiple_of(rate) && children < hardcap
}

/// Register a placed lantern, keeping one entry per dimension and position.
pub fn upsert_flare(flares: &mut Vec<Flare>, dimension: &str, pos: [i32; 3]) {
    if !flares
        .iter()
        .any(|flare| flare.dimension == dimension && flare.pos == pos)
    {
        flares.push(Flare::new(dimension.to_owned(), pos));
    }
}

/// Remove and return the lantern at `dimension`/`pos`, with its child lights.
pub fn take_flare(flares: &mut Vec<Flare>, dimension: &str, pos: [i32; 3]) -> Option<Flare> {
    flares
        .iter()
        .position(|flare| flare.dimension == dimension && flare.pos == pos)
        .map(|index| flares.remove(index))
}

// ---- the Frozen Pearl and residual-light cleanup (0.2.4) ---------------------------

/// The pearl item id (`ModRegistry.java:97`).
pub const FROZEN_PEARL: &str = "torchmaster:frozen_pearl";
/// Upstream's `use` walks `-15..=15` on **each** axis around the player's own
/// block position (`FrozenPearlItem.java:35-44`): a 31×31×31 cube. It is not the
/// lantern's radius and it is not centred on a clicked block — read from the jar.
pub const PEARL_RADIUS: i32 = 15;
/// `frozenPearlDurability` (NeoForge default **1024**,
/// `TorchmasterNeoforgeConfig.java:122-125`): one charge per removed light, `0`
/// disables durability.
pub const PEARL_DURABILITY: u32 = 1024;

/// Whether a block id names the residual light the pearl removes. Upstream tests
/// the block object against `ModRegistry.blockInvisibleLight`; the port compares
/// the canonical block id the SDK gives it.
#[must_use]
pub fn is_residual_light(name: &str) -> bool {
    name == INVISIBLE_LIGHT
}

/// Whether `pos` is inside the pearl's cube around `center`.
#[must_use]
pub fn in_pearl_range(center: [i32; 3], pos: [i32; 3]) -> bool {
    (0..3).all(|axis| (pos[axis] - center[axis]).abs() <= PEARL_RADIUS)
}

/// The charges one use spends: one per light removed, capped by the charges the
/// stack has left. A `max` of zero means durability is disabled, which costs
/// nothing — exactly the config's `0` setting.
#[must_use]
pub fn pearl_charges(removed: usize, max: u32, damage: u32) -> u32 {
    if max == 0 {
        return 0;
    }
    let left = max.saturating_sub(damage) as usize;
    removed.min(left) as u32
}

/// Whether the stack is already spent: its damage has reached (or somehow passed)
/// the maximum, so upstream's loop, which stops on an empty `ItemStack`, cannot
/// run at all. A maximum of zero is durability disabled and is never spent; a
/// damage above the maximum is an inconsistent worn state that is treated as
/// spent rather than as a wrapped, enormous budget.
#[must_use]
pub fn pearl_is_spent(max: u32, damage: u32) -> bool {
    max != 0 && damage >= max
}

/// Which in-range lights a pearl removes and what the use costs.
///
/// Upstream walks the cube and returns early as soon as the stack empties, so a
/// worn pearl can only remove as many lights as it has charges left. The port
/// keeps that ordering: it removes the first `charges` of the in-range lights,
/// never touching a light outside the player's 31-block cube. A spent pearl
/// removes nothing and costs nothing, because the use never gets to run.
#[must_use]
pub fn pearl_removals(
    center: [i32; 3],
    lights: &[[i32; 3]],
    max: u32,
    damage: u32,
) -> (Vec<[i32; 3]>, u32) {
    if pearl_is_spent(max, damage) {
        return (Vec::new(), 0);
    }
    let in_range: Vec<[i32; 3]> = lights
        .iter()
        .copied()
        .filter(|pos| in_pearl_range(center, *pos))
        .collect();
    let charges = pearl_charges(in_range.len(), max, damage);
    let take = if max == 0 {
        in_range.len()
    } else {
        charges as usize
    };
    (in_range.into_iter().take(take).collect(), charges)
}

// ---- the feral-lantern spawner interaction (0.2.5) ---------------------------------

/// Vanilla's light limit for a monster to spawn: `getMaxLocalRawBrightness` above
/// this (the dimension's `monster_spawn_light_level`, default 7 — the SDK exposes
/// both `DimensionSettings.monster_spawn_light_level` and the level-dimension
/// counterpart at this pin). A spawner at or below it runs; above it, it does not.
pub const SPAWNER_LIGHT_LIMIT: i32 = 7;

/// Whether the light at a spawner suppresses the spawn it just asked for.
///
/// The feral lantern's own block declares light 15 and writes `invisible_light`
/// blocks of light 15 into empty cells whose light is below 10 (all three numbers
/// are read from the artefact — `ModRegistry.java:87,102` and
/// `TorchmasterNeoforgeConfig.java:99-112`). Any of that light at the spawner
/// exceeds vanilla's limit, which is how the lantern keeps a spawner quiet.
#[must_use]
pub fn spawner_light_suppresses(block_light: i32) -> bool {
    block_light > SPAWNER_LIGHT_LIMIT
}

#[cfg(test)]
mod tests {
    use super::*;

    fn light(dimension: &str, pos: [i32; 3], kind: LightKind) -> Light {
        Light {
            dimension: dimension.to_owned(),
            pos,
            kind,
        }
    }

    fn entry(text: &str) -> EntityOverride {
        parse_override(text).expect("a valid override")
    }

    #[test]
    fn the_mega_torch_vetoes_only_the_monster_category() {
        assert!(LightKind::MegaTorch.blocks_category("monster"));
        for category in [
            "creature",
            "ambient",
            "axolotls",
            "underground_water_creature",
            "water_creature",
            "water_ambient",
            "misc",
        ] {
            assert!(
                !LightKind::MegaTorch.blocks_category(category),
                "{category}"
            );
        }
    }

    #[test]
    fn the_dread_lamp_vetoes_passive_categories_but_not_monsters_or_misc() {
        for category in [
            "creature",
            "ambient",
            "axolotls",
            "underground_water_creature",
            "water_creature",
            "water_ambient",
        ] {
            assert!(LightKind::DreadLamp.blocks_category(category), "{category}");
        }
        assert!(!LightKind::DreadLamp.blocks_category("monster"));
        assert!(!LightKind::DreadLamp.blocks_category("misc"));
    }

    #[test]
    fn only_the_two_carried_blocks_are_lights() {
        assert_eq!(
            LightKind::of_block("torchmaster:megatorch"),
            Some(LightKind::MegaTorch)
        );
        assert_eq!(
            LightKind::of_block("torchmaster:dreadlamp"),
            Some(LightKind::DreadLamp)
        );
        assert_eq!(LightKind::of_block("minecraft:torch"), None);
        assert_eq!(LightKind::of_block("torchmaster:feral_flare_lantern"), None);
        assert_eq!(LightKind::MegaTorch.block(), "torchmaster:megatorch");
        assert_eq!(LightKind::DreadLamp.block(), "torchmaster:dreadlamp");
    }

    #[test]
    fn the_cubic_range_matches_upstreams_entity_positions() {
        // The default radius is upstream's 64.
        assert_eq!(RADIUS, 64);
        let light = [0, 0, 0];
        // x/z are entity block centres: [-r, r] in whole blocks.
        assert!(in_range(light, [64, 0, 0], RADIUS));
        assert!(!in_range(light, [65, 0, 0], RADIUS));
        assert!(in_range(light, [-64, 0, 0], RADIUS));
        assert!(!in_range(light, [-65, 0, 0], RADIUS));
        assert!(in_range(light, [0, 0, 64], RADIUS));
        assert!(!in_range(light, [0, 0, 65], RADIUS));
        // y is the feet block's y, and upstream's +1 gives one more layer up.
        assert!(in_range(light, [0, 65, 0], RADIUS));
        assert!(!in_range(light, [0, 66, 0], RADIUS));
        assert!(in_range(light, [0, -64, 0], RADIUS));
        assert!(!in_range(light, [0, -65, 0], RADIUS));
        // Radius 0 is the torch's own cell (the y layer and the x/z cell).
        assert!(in_range(light, [0, 0, 0], 0));
        assert!(in_range(light, [0, 1, 0], 0));
        assert!(!in_range(light, [1, 0, 0], 0));
    }

    #[test]
    fn blocks_needs_the_dimension_the_category_and_the_range() {
        let lights = vec![light(
            "minecraft:overworld",
            [0, 64, 0],
            LightKind::MegaTorch,
        )];
        assert!(blocks(
            "minecraft:overworld",
            "monster",
            [10, 64, 10],
            &lights,
            Settings::default()
        ));
        assert!(blocks(
            "minecraft:overworld",
            "monster",
            [0, 129, 0],
            &lights,
            Settings::default()
        ));
        // A different dimension, a category the torch ignores, or a far cell.
        assert!(!blocks(
            "minecraft:the_nether",
            "monster",
            [10, 64, 10],
            &lights,
            Settings::default()
        ));
        assert!(!blocks(
            "minecraft:overworld",
            "creature",
            [10, 64, 10],
            &lights,
            Settings::default()
        ));
        assert!(!blocks(
            "minecraft:overworld",
            "monster",
            [65, 64, 0],
            &lights,
            Settings::default()
        ));

        // The dread lamp vetoes creatures in its own dimension only.
        let lamps = vec![light(
            "minecraft:overworld",
            [0, 64, 0],
            LightKind::DreadLamp,
        )];
        assert!(blocks(
            "minecraft:overworld",
            "creature",
            [10, 64, 10],
            &lamps,
            Settings::default()
        ));
        assert!(!blocks(
            "minecraft:overworld",
            "monster",
            [10, 64, 10],
            &lamps,
            Settings::default()
        ));
        assert!(!blocks(
            "minecraft:the_end",
            "creature",
            [10, 64, 10],
            &lamps,
            Settings::default()
        ));
    }

    #[test]
    fn upsert_keeps_one_light_per_position_and_remove_clears_it() {
        let mut lights = Vec::new();
        upsert(
            &mut lights,
            light("minecraft:overworld", [0, 64, 0], LightKind::MegaTorch),
        );
        assert_eq!(lights.len(), 1);
        // Replacing the block at the same position swaps the kind in place.
        upsert(
            &mut lights,
            light("minecraft:overworld", [0, 64, 0], LightKind::DreadLamp),
        );
        assert_eq!(lights.len(), 1);
        assert_eq!(lights[0].kind, LightKind::DreadLamp);
        // The same coordinates in another dimension are another light.
        upsert(
            &mut lights,
            light("minecraft:the_nether", [0, 64, 0], LightKind::MegaTorch),
        );
        assert_eq!(lights.len(), 2);
        remove(&mut lights, "minecraft:overworld", [0, 64, 0]);
        assert_eq!(
            lights,
            vec![light(
                "minecraft:the_nether",
                [0, 64, 0],
                LightKind::MegaTorch
            )]
        );
        // Removing an absent light is a no-op.
        remove(&mut lights, "minecraft:overworld", [0, 64, 0]);
        assert_eq!(lights.len(), 1);
    }

    #[test]
    fn lights_persist_as_one_tsv_line_each() {
        let lights = vec![
            light("minecraft:overworld", [12, -60, -4], LightKind::MegaTorch),
            light("minecraft:the_nether", [0, 64, 0], LightKind::DreadLamp),
        ];
        let text = format_lights(&lights);
        assert_eq!(
            text,
            "minecraft:overworld\t12\t-60\t-4\tmegatorch\n\
             minecraft:the_nether\t0\t64\t0\tdreadlamp\n"
        );
        assert_eq!(parse_lights(&text), lights);
    }

    #[test]
    fn the_readout_counts_the_lights_by_kind() {
        assert_eq!(count_line(&[]), "torchmaster: no blocking lights");
        assert_eq!(
            count_line(&[light(
                "minecraft:overworld",
                [0, 64, 0],
                LightKind::MegaTorch
            )]),
            "torchmaster: 1 blocking light: 1 megatorch"
        );
        let both = vec![
            light("minecraft:overworld", [0, 64, 0], LightKind::MegaTorch),
            light("minecraft:overworld", [8, 64, 0], LightKind::DreadLamp),
            light("minecraft:the_nether", [0, 64, 0], LightKind::MegaTorch),
        ];
        assert_eq!(
            count_line(&both),
            "torchmaster: 3 blocking lights: 2 megatorch, 1 dreadlamp"
        );
    }

    #[test]
    fn the_readout_lists_lights_in_registry_order_and_caps_the_list() {
        let lights = vec![
            light("minecraft:overworld", [2, 201, 0], LightKind::MegaTorch),
            light("minecraft:the_nether", [0, 64, 0], LightKind::DreadLamp),
        ];
        assert_eq!(
            light_lines(&lights, 8),
            vec![
                "torchmaster: minecraft:overworld 2 201 0 megatorch",
                "torchmaster: minecraft:the_nether 0 64 0 dreadlamp",
            ]
        );
        let many: Vec<Light> = (0..40)
            .map(|x| light("minecraft:overworld", [x, 64, 0], LightKind::MegaTorch))
            .collect();
        let capped = light_lines(&many, 2);
        assert_eq!(capped.len(), 3, "two lines plus the left-out line");
        assert_eq!(capped[2], "torchmaster: … 38 more");
    }

    #[test]
    fn the_world_file_word_and_the_kind_name_each_other() {
        for kind in [LightKind::MegaTorch, LightKind::DreadLamp] {
            assert_eq!(LightKind::of_name(kind.name()), Some(kind));
        }
        assert_eq!(LightKind::of_name("feral_flare_lantern"), None);
    }

    #[test]
    fn malformed_persistence_lines_are_ignored() {
        let text = "\
            minecraft:overworld\t1\t2\t3\tmegatorch\n\
            \n\
            bogus line\n\
            minecraft:overworld\tx\t2\t3\tmegatorch\n\
            minecraft:overworld\t1\t2\t3\tferal_flare_lantern\n\
            minecraft:overworld\t-7\t-8\t9\tdreadlamp\n";
        assert_eq!(
            parse_lights(text),
            vec![
                light("minecraft:overworld", [1, 2, 3], LightKind::MegaTorch),
                light("minecraft:overworld", [-7, -8, 9], LightKind::DreadLamp),
            ]
        );
    }

    // ---- the Feral Flare Lantern and its invisible light (0.2.3) --------------------

    #[test]
    fn the_flare_ids_and_upstream_defaults_are_what_the_artefact_declares() {
        assert_eq!(FERAL_FLARE_LANTERN, "torchmaster:feral_flare_lantern");
        assert_eq!(INVISIBLE_LIGHT, "torchmaster:invisible_light");
        assert!(is_flare_block(FERAL_FLARE_LANTERN));
        assert!(!is_flare_block(MEGA_TORCH));
        assert!(is_invisible_light(INVISIBLE_LIGHT));
        assert!(!is_invisible_light("minecraft:air"));
        // TorchmasterNeoforgeConfig.java:99-120 and ModRegistry.java:82-107.
        assert_eq!(FLARE_RADIUS, 16);
        assert_eq!(FLARE_TICK_RATE, 5);
        assert_eq!(FLARE_MIN_LIGHT, 10);
        assert_eq!(FLARE_HARD_CAP, 255);
        assert_eq!(FLARE_LIGHT_LEVEL, 15);
    }

    #[test]
    fn the_cell_is_upstreams_uniform_draw_of_the_diameter_cube() {
        // FeralFlareLanternBlockEntity.java:78-84 draws
        // `radius - level.random.nextInt(radius * 2)` per axis, x then y then z,
        // so the cube is `-radius + 1 ..= radius` on every axis (2r wide, not
        // 2r + 1): a draw of 0 is the far positive corner and 2r - 1 the far
        // negative one.
        let last = 2 * FLARE_RADIUS - 1;
        assert_eq!(
            flare_cell([0, 201, 0], FLARE_RADIUS, [0, 0, 0]),
            Some([16, 217, 16])
        );
        assert_eq!(
            flare_cell([0, 201, 0], FLARE_RADIUS, [last, last, last]),
            Some([-15, 186, -15])
        );
        // Each axis is its own draw, in x, y, z order.
        assert_eq!(flare_cell([100, 64, -7], 4, [0, 3, 6]), Some([104, 65, -9]));
        // A draw outside the diameter is not one the game can produce, and a
        // radius below 1 has no cube.
        assert_eq!(flare_cell([0, 0, 0], 4, [8, 0, 0]), None);
        assert_eq!(flare_cell([0, 0, 0], 0, [0, 0, 0]), None);
    }

    #[test]
    fn the_heightmap_column_is_the_chunks_local_x_plus_z_times_16() {
        // `ChunkRef::heightmap` returns the 256 heights in vanilla's order,
        // `x + z * 16`, x and z each 0..15 inside the chunk.
        assert_eq!(flare_column([0, 201, 0]), 0);
        assert_eq!(flare_column([15, 64, 15]), 255);
        assert_eq!(flare_column([16, 64, 0]), 0);
        assert_eq!(flare_column([-1, 64, -1]), 255);
        assert_eq!(flare_column([3, 201, 7]), 115);
        assert_eq!(flare_column([-16, 0, 32]), 0);
    }

    #[test]
    fn a_surface_height_is_read_from_the_column_heights_the_chunk_gave() {
        let heights = [0i16, 5, 7];
        assert_eq!(flare_surface(&heights, [0, 0, 0]), Some(0));
        assert_eq!(flare_surface(&heights, [1, 0, 0]), Some(5));
        assert_eq!(flare_surface(&heights, [2, 64, 0]), Some(7));
        assert_eq!(flare_surface(&heights, [3, 0, 0]), None);
    }

    #[test]
    fn the_drawn_y_is_clamped_to_the_surface_heightmap_then_the_build_bounds() {
        // FeralFlareLanternBlockEntity.java:88-96, in this order: the
        // WORLD_SURFACE height plus 4 first, then
        // [getMinBuildHeight, getMaxBuildHeight].
        let (min, max) = (-64, 320);
        assert_eq!(flare_clamp_y(250, 100, min, max), 104);
        assert_eq!(flare_clamp_y(105, 100, min, max), 104);
        assert_eq!(flare_clamp_y(104, 100, min, max), 104);
        assert_eq!(flare_clamp_y(103, 100, min, max), 103);
        assert_eq!(flare_clamp_y(-10, 100, min, max), -10);
        assert_eq!(flare_clamp_y(-70, 100, min, max), -64);
        assert_eq!(flare_clamp_y(324, 318, min, max), 320);
        assert_eq!(flare_clamp_y(400, 400, min, max), 320);
        assert_eq!(flare_clamp_y(319, 400, min, max), 319);
    }

    #[test]
    fn a_flare_only_places_on_its_cadence_and_stops_at_the_hard_cap() {
        assert!(!should_place(0, 0, FLARE_TICK_RATE, FLARE_HARD_CAP));
        assert!(!should_place(4, 0, FLARE_TICK_RATE, FLARE_HARD_CAP));
        assert!(should_place(5, 0, FLARE_TICK_RATE, FLARE_HARD_CAP));
        assert!(!should_place(
            5,
            FLARE_HARD_CAP,
            FLARE_TICK_RATE,
            FLARE_HARD_CAP
        ));
        // Upstream tests `size() > hardcap`, which allows 256 with a cap of 255.
        // The port fixes that off-by-one: the cap is the last allowed light.
        assert!(should_place(
            5,
            FLARE_HARD_CAP - 1,
            FLARE_TICK_RATE,
            FLARE_HARD_CAP
        ));
        assert!(!should_place(10, FLARE_HARD_CAP, 5, 0));
    }

    #[test]
    fn the_flare_registry_keeps_one_lantern_per_position_and_returns_its_children() {
        let mut flares = Vec::new();
        upsert_flare(&mut flares, "minecraft:overworld", [0, 201, 0]);
        upsert_flare(&mut flares, "minecraft:overworld", [0, 201, 0]);
        assert_eq!(flares.len(), 1);
        upsert_flare(&mut flares, "minecraft:the_end", [0, 201, 0]);
        assert_eq!(flares.len(), 2);
        let mut flare = take_flare(&mut flares, "minecraft:overworld", [0, 201, 0])
            .expect("the placed lantern is in the registry");
        flare.children.push([-6, 201, 0]);
        assert_eq!(flare.children, vec![[-6, 201, 0]]);
        assert_eq!(flares.len(), 1);
        assert!(take_flare(&mut flares, "minecraft:overworld", [0, 201, 0]).is_none());
    }

    // ---- the Frozen Pearl and residual-light cleanup (0.2.4) ------------------------

    #[test]
    fn the_pearl_rules_are_what_the_artefact_declares() {
        assert_eq!(FROZEN_PEARL, "torchmaster:frozen_pearl");
        assert_eq!(PEARL_RADIUS, 15);
        assert_eq!(PEARL_DURABILITY, 1024);
        assert!(is_residual_light(INVISIBLE_LIGHT));
        assert!(!is_residual_light(MEGA_TORCH));
        assert!(!is_residual_light("minecraft:torch"));
    }

    #[test]
    fn the_pearl_cube_is_a_31_block_cube_centred_on_the_player() {
        let c = [0, 201, 0];
        assert!(in_pearl_range(c, [15, 201, 15]));
        assert!(in_pearl_range(c, [-15, 186, -15]));
        assert!(!in_pearl_range(c, [16, 201, 0]));
        assert!(!in_pearl_range(c, [0, 201, -16]));
        assert!(!in_pearl_range(c, [0, 217, 0]));
        // It is the player's own block position that centres the cube, not a clicked block.
        assert!(in_pearl_range([2, 201, 3], [17, 201, 3]));
        assert!(!in_pearl_range([2, 201, 3], [18, 201, 3]));
    }

    #[test]
    fn each_removed_light_costs_one_charge_and_zero_disables_durability() {
        assert_eq!(pearl_charges(3, PEARL_DURABILITY, 0), 3);
        assert_eq!(pearl_charges(0, PEARL_DURABILITY, 0), 0);
        assert_eq!(pearl_charges(3, 0, 0), 0);
    }

    #[test]
    fn a_worn_pearl_stops_when_it_runs_out_of_charges() {
        let center = [0, 201, 0];
        let lights = vec![[1, 201, 0], [2, 201, 0], [3, 201, 0], [40, 201, 0]];
        // 40 is outside the 31-block cube and is always left alone.
        let (removed, charges) = pearl_removals(center, &lights, PEARL_DURABILITY, 0);
        assert_eq!(removed, vec![[1, 201, 0], [2, 201, 0], [3, 201, 0]]);
        assert_eq!(charges, 3);
        // One charge left: only one light is removed before the pearl empties.
        let (removed, charges) = pearl_removals(center, &lights, 4, 3);
        assert_eq!(removed, vec![[1, 201, 0]]);
        assert_eq!(charges, 1);
        // With durability disabled every in-range light goes, at no charge.
        let (removed, charges) = pearl_removals(center, &lights, 0, 0);
        assert_eq!(removed.len(), 3);
        assert_eq!(charges, 0);
    }

    // ---- the pearl's charge exhaustion (0.2.9) --------------------------------------

    #[test]
    fn a_spent_pearl_spends_nothing_and_removes_nothing() {
        // Upstream's loop stops the moment the stack empties: a pearl whose damage has
        // reached its maximum is gone, so it cannot be used again at all.
        assert!(pearl_is_spent(PEARL_DURABILITY, PEARL_DURABILITY));
        assert!(!pearl_is_spent(PEARL_DURABILITY, PEARL_DURABILITY - 1));
        // Durability disabled (`max == 0`) is never spent, exactly as the config asks.
        assert!(!pearl_is_spent(0, 0));
        assert!(!pearl_is_spent(0, 77));
    }

    #[test]
    fn a_pearl_with_one_charge_left_clears_one_light_then_leaves_the_hand() {
        let center = [0, 201, 0];
        let lights = vec![[1, 201, 0], [2, 201, 0], [3, 201, 0]];
        let before = PEARL_DURABILITY - 1;
        let (removed, charges) = pearl_removals(center, &lights, PEARL_DURABILITY, before);
        // The last charge buys exactly one light, never three.
        assert_eq!(removed, vec![[1, 201, 0]]);
        assert_eq!(charges, 1);
        // That spend empties the stack, which the glue then takes out of the hand.
        assert!(pearl_is_spent(PEARL_DURABILITY, before + charges));
        // A charge already above the maximum says the worn state is inconsistent: the
        // pearl is spent rather than "negative charges left" wrapping into a huge budget.
        assert!(pearl_is_spent(PEARL_DURABILITY, PEARL_DURABILITY + 3));
    }

    #[test]
    fn a_full_pearl_removes_every_in_range_light_at_one_charge_each() {
        let center = [0, 201, 0];
        let lights = vec![[1, 201, 0], [-2, 202, 3], [15, 186, -15], [16, 201, 0]];
        let (removed, charges) = pearl_removals(center, &lights, PEARL_DURABILITY, 0);
        assert_eq!(
            removed,
            vec![[1, 201, 0], [-2, 202, 3], [15, 186, -15]],
            "the 16-block-away light is outside the 31-block cube"
        );
        assert_eq!(charges, 3);
        assert!(!pearl_is_spent(PEARL_DURABILITY, charges));
    }

    #[test]
    fn a_pearl_over_its_cap_is_spent_and_removes_nothing() {
        let center = [0, 201, 0];
        let lights = vec![[1, 201, 0]];
        let (removed, charges) =
            pearl_removals(center, &lights, PEARL_DURABILITY, PEARL_DURABILITY + 1);
        assert!(removed.is_empty(), "a spent pearl has no budget to spend");
        assert_eq!(charges, 0);
    }

    // ---- the feral-lantern spawner interaction (0.2.5) ------------------------------

    #[test]
    fn a_spawner_is_suppressed_only_above_vanillas_light_limit() {
        assert_eq!(SPAWNER_LIGHT_LIMIT, 7);
        // A sealed dark box at light 0 spawns; the exact limit is still allowed.
        assert!(!spawner_light_suppresses(0));
        assert!(!spawner_light_suppresses(SPAWNER_LIGHT_LIMIT));
        // One above the limit and both of the lantern's light values suppress it.
        assert!(spawner_light_suppresses(SPAWNER_LIGHT_LIMIT + 1));
        assert!(spawner_light_suppresses(i32::from(FLARE_LIGHT_LEVEL)));
        assert!(spawner_light_suppresses(FLARE_MIN_LIGHT));
    }

    // ---- the phantom spawn veto (0.2.6) --------------------------------------------

    #[test]
    fn a_mega_torch_within_the_artefact_radius_vetoes_a_phantom_near_the_player() {
        // Upstream's `onPlayerSpawnPhantoms` asks `shouldBlockEntityType(PHANTOM,
        // level, player.position(), NATURAL)`: the same mega-torch rule as the
        // natural-spawn veto, with `megaTorchRadius` (default 64).
        assert_eq!(Settings::default().mega_torch_radius, 64);
        let lights = vec![light(
            "minecraft:overworld",
            [0, 201, 0],
            LightKind::MegaTorch,
        )];
        assert!(phantom_veto(
            "minecraft:overworld",
            [0, 201, 0],
            &lights,
            Settings::default(),
            &EntityOverrides::default()
        ));
        assert!(phantom_veto(
            "minecraft:overworld",
            [40, 201, 40],
            &lights,
            Settings::default(),
            &EntityOverrides::default()
        ));
    }

    #[test]
    fn a_dread_lamp_does_not_veto_a_phantom_spawn() {
        // A phantom is a `monster`; the lamp vetoes only the friendly categories.
        let lights = vec![light(
            "minecraft:overworld",
            [0, 201, 0],
            LightKind::DreadLamp,
        )];
        assert!(!phantom_veto(
            "minecraft:overworld",
            [0, 201, 0],
            &lights,
            Settings::default(),
            &EntityOverrides::default()
        ));
    }

    #[test]
    fn a_torch_out_of_range_or_in_another_dimension_does_not_veto() {
        let lights = vec![light(
            "minecraft:overworld",
            [0, 201, 0],
            LightKind::MegaTorch,
        )];
        assert!(!phantom_veto(
            "minecraft:overworld",
            [160, 201, 0],
            &lights,
            Settings::default(),
            &EntityOverrides::default()
        ));
        assert!(!phantom_veto(
            "minecraft:the_end",
            [0, 201, 0],
            &lights,
            Settings::default(),
            &EntityOverrides::default()
        ));
    }

    // ---- the village-siege veto (0.2.7) ---------------------------------------------

    #[test]
    fn a_mega_torch_within_the_artefact_radius_vetoes_a_village_siege() {
        // Upstream's `onVillageSiege` asks `shouldBlockVillageZombieRaid(pos)`;
        // on the Mega Torch that is the same cubic radius check as the natural
        // spawn veto, with `megaTorchRadius` (default 64) and no category filter.
        assert_eq!(Settings::default().mega_torch_radius, 64);
        let lights = vec![light(
            "minecraft:overworld",
            [0, 201, 0],
            LightKind::MegaTorch,
        )];
        assert!(siege_veto(
            "minecraft:overworld",
            [0, 201, 0],
            &lights,
            Settings::default()
        ));
        assert!(siege_veto(
            "minecraft:overworld",
            [40, 201, 40],
            &lights,
            Settings::default()
        ));
    }

    #[test]
    fn a_dread_lamp_never_vetoes_a_village_siege() {
        // `DreadLampEntityBlockingLight.shouldBlockVillageZombieRaid` returns false.
        let lights = vec![light(
            "minecraft:overworld",
            [0, 201, 0],
            LightKind::DreadLamp,
        )];
        assert!(!siege_veto(
            "minecraft:overworld",
            [0, 201, 0],
            &lights,
            Settings::default()
        ));
    }

    #[test]
    fn a_torch_out_of_range_or_in_another_dimension_does_not_veto_a_siege() {
        let lights = vec![light(
            "minecraft:overworld",
            [0, 201, 0],
            LightKind::MegaTorch,
        )];
        assert!(!siege_veto(
            "minecraft:overworld",
            [160, 201, 0],
            &lights,
            Settings::default()
        ));
        assert!(!siege_veto(
            "minecraft:the_end",
            [0, 201, 0],
            &lights,
            Settings::default()
        ));
    }
    // ---- flare child-light persistence (0.2.8) --------------------------------------

    #[test]
    fn a_child_light_encodes_its_offset_in_three_signed_bytes() {
        // The offsets are relative to the lantern and each axis is masked to one
        // byte, exactly upstream's `((x & 0xFF) << 16) + ((y & 0xFF) << 8) + (z & 0xFF)`.
        let origin = [0, 201, 0];
        assert_eq!(flare_encode(origin, [1, 201, 3]), 0x00_01_00_03);
        assert_eq!(flare_decode(origin, 0x00_01_00_03), [1, 201, 3]);
        // A negative offset keeps its two's-complement byte and reads back signed.
        assert_eq!(flare_encode(origin, [-6, 201, -6]), 0x00_FA_00_FA);
        assert_eq!(flare_decode(origin, 0x00_FA_00_FA), [-6, 201, -6]);
        // The byte form is what makes the offsets work: `decode` reads each byte as
        // `i8`, so an offset of -199 (±) is outside its range and wraps — which is
        // why every cell the lantern draws (|d| <= 16) is the only safe input.
        assert_eq!(
            flare_decode(origin, flare_encode(origin, [16, 201, -16])),
            [16, 201, -16]
        );
    }

    #[test]
    fn a_child_light_offset_survives_the_round_trip_for_every_radius_cell() {
        let origin = [160, 200, -32];
        let diameter = 2 * FLARE_RADIUS;
        let mut seen = 0;
        for x in 0..diameter {
            for y in 0..diameter {
                for z in 0..diameter {
                    let target = flare_cell(origin, FLARE_RADIUS, [x, y, z])
                        .expect("every draw of the diameter is a cell");
                    let encoded = flare_encode(origin, target);
                    assert_eq!(
                        flare_decode(origin, encoded),
                        target,
                        "offset {target:?} did not round-trip"
                    );
                    seen += 1;
                }
            }
        }
        assert_eq!(seen, 32usize.pow(3), "the cube is the diameter cubed");
    }

    #[test]
    fn a_reloaded_lantern_keeps_the_children_whose_light_is_still_there() {
        let origin = [0, 201, 0];
        let kept = [6, 201, 0];
        let replaced = [0, 201, 6];
        let stored = vec![flare_encode(origin, kept), flare_encode(origin, replaced)];
        // The second cell no longer holds the lantern's light: something else
        // took it, which upstream's `checkNextChildLight` then drops.
        let restored = flare_restore(origin, &stored, |pos| pos == kept);
        assert_eq!(restored, vec![kept]);
    }

    #[test]
    fn a_lantern_in_an_unloaded_chunk_keeps_every_child_it_recorded() {
        let origin = [0, 201, 0];
        let child = [3, 201, 3];
        let stored = vec![flare_encode(origin, child)];
        // `None` is "the chunk is not loaded": keep the entry, as the prune does.
        let restored = flare_restore(origin, &stored, |_| true);
        assert_eq!(restored, vec![child]);
    }

    #[test]
    fn the_flare_section_round_trips_through_the_world_file() {
        let mut flares = Vec::new();
        upsert_flare(&mut flares, "minecraft:overworld", [0, 201, 0]);
        let mut flare = take_flare(&mut flares, "minecraft:overworld", [0, 201, 0])
            .expect("the lantern is registered");
        flare.children.push([6, 201, 0]);
        flare.children.push([-6, 201, 0]);
        flare.ticks = 42;
        flare.cursor = 7;
        upsert_flare(&mut flares, "minecraft:overworld", [160, 200, -32]);
        flares.push(flare);

        let text = format_flares(&flares);
        let back = parse_flares(&text);
        assert_eq!(back, flares, "the flare registry must survive its own file");
    }

    #[test]
    fn a_malformed_flare_line_is_ignored_not_guessed() {
        let text = "garbage\n\nminecraft:overworld\t0\t201\t0\n";
        assert!(parse_flares(text).is_empty());
    }

    // ---- the readout's operator gate and path-free problems (0.2.10) ----------------

    #[test]
    fn the_readout_is_operator_only_at_gamemaster_level() {
        // The detailed readout names every placed light's dimension and
        // coordinates, so it is an operator surface (level 2, as `/data` is):
        // below it the caller gets the generic refusal and nothing else.
        assert_eq!(READOUT_LEVEL, 2);
        assert!(!readout_permitted(0));
        assert!(!readout_permitted(1));
        assert!(readout_permitted(2));
        assert!(readout_permitted(4));
        assert_eq!(READOUT_DENIED, "torchmaster: operators only");
        assert!(
            !READOUT_DENIED.contains('/'),
            "the refusal names no path and no coordinate"
        );
    }

    #[test]
    fn file_problems_name_the_file_never_a_host_path() {
        // The readout is player-facing, so a world-file failure must name the
        // bare file (`lights.tsv`), never the host path it was read from.
        for (problem, want) in [
            (
                file_problem("read", STORE_FILE_NAME, "Is a directory (os error 21)"),
                "read lights.tsv: Is a directory (os error 21)",
            ),
            (
                file_problem("write", FLARE_FILE_NAME, "Permission denied (os error 13)"),
                "write flares.tsv: Permission denied (os error 13)",
            ),
            (
                file_problem("create", STORE_DIR_NAME, "Permission denied (os error 13)"),
                "create torchmaster: Permission denied (os error 13)",
            ),
        ] {
            assert_eq!(problem, want);
            assert!(!problem.contains("/home/"), "{problem}");
            assert!(!problem.contains(".sock"), "{problem}");
            assert!(!problem.starts_with('/'), "{problem}");
        }
        assert_eq!(STORE_FILE_NAME, "lights.tsv");
        assert_eq!(FLARE_FILE_NAME, "flares.tsv");
        assert_eq!(STORE_DIR_NAME, "torchmaster");
    }

    // ---- the blocking lights' config radii (0.2.12) --------------------------------

    #[test]
    fn the_config_defaults_are_upstreams_two_radii() {
        // TorchmasterNeoforgeConfig.java:67-76: both radii default to 64.
        let settings = Settings::default();
        assert_eq!(settings.mega_torch_radius, 64);
        assert_eq!(settings.dread_lamp_radius, 64);
        assert_eq!(settings.radius(LightKind::MegaTorch), 64);
        assert_eq!(settings.radius(LightKind::DreadLamp), 64);
    }

    #[test]
    fn the_config_text_parses_both_radii_and_keeps_the_default_on_anything_else() {
        let settings = parse_settings(
            "# a comment\n[general]\nmegaTorchRadius = 200\ndreadLampRadius = 8\nunknown = 3\n",
        );
        assert_eq!(settings.mega_torch_radius, 200);
        assert_eq!(settings.dread_lamp_radius, 8);
        // A malformed value, a negative radius and a missing key all keep the default.
        assert_eq!(
            parse_settings("megaTorchRadius = wide\ndreadLampRadius = -4\n"),
            Settings::default()
        );
        // The key is matched inside a section too, with or without spaces.
        assert_eq!(
            parse_settings("[general]\nmegaTorchRadius=12\n").mega_torch_radius,
            12
        );
        // A radius of zero is a real setting (only the light's own cell), not a default.
        assert_eq!(parse_settings("dreadLampRadius = 0\n").dread_lamp_radius, 0);
    }

    #[test]
    fn the_default_config_text_round_trips() {
        let text = format_settings(Settings::default());
        assert!(text.contains("megaTorchRadius = 64"), "{text}");
        assert!(text.contains("dreadLampRadius = 64"), "{text}");
        assert_eq!(parse_settings(&text), Settings::default());
        // And every non-default value the parser accepts survives its own text.
        let settings = Settings {
            mega_torch_radius: 7,
            dread_lamp_radius: 200,
            ..Settings::default()
        };
        assert_eq!(parse_settings(&format_settings(settings)), settings);
    }

    #[test]
    fn each_light_vetoes_with_its_own_configured_radius() {
        let lights = vec![
            light("minecraft:overworld", [0, 64, 0], LightKind::MegaTorch),
            light("minecraft:overworld", [0, 64, 8], LightKind::DreadLamp),
        ];
        // 10 blocks from the torch is inside 40, 10 from the lamp is outside 2.
        let wide_mega = Settings {
            mega_torch_radius: 40,
            dread_lamp_radius: 2,
            ..Settings::default()
        };
        assert!(blocks(
            "minecraft:overworld",
            "monster",
            [10, 64, 0],
            &lights,
            wide_mega
        ));
        assert!(!blocks(
            "minecraft:overworld",
            "ambient",
            [10, 64, 8],
            &lights,
            wide_mega
        ));
        // Swap which light is wide: the answers swap with the kind, not the position.
        let wide_lamp = Settings {
            mega_torch_radius: 2,
            dread_lamp_radius: 40,
            ..Settings::default()
        };
        assert!(!blocks(
            "minecraft:overworld",
            "monster",
            [10, 64, 0],
            &lights,
            wide_lamp
        ));
        assert!(blocks(
            "minecraft:overworld",
            "ambient",
            [10, 64, 8],
            &lights,
            wide_lamp
        ));
    }

    // ---- the flare and pearl config keys (0.2.13) ------------------------------------

    #[test]
    fn the_flare_and_pearl_config_defaults_are_the_artefacts() {
        // TorchmasterNeoforgeConfig.java:99-125: 16 / 5 / 10 / 255 / 1024.
        let settings = Settings::default();
        assert_eq!(settings.flare_radius, 16);
        assert_eq!(settings.flare_tick_rate, 5);
        assert_eq!(settings.flare_min_light, 10);
        assert_eq!(settings.flare_hard_cap, 255);
        assert_eq!(settings.pearl_durability, 1024);
    }

    #[test]
    fn the_config_text_carries_every_flare_and_pearl_key() {
        let text = format_settings(Settings::default());
        for line in [
            "feralFlareRadius = 16",
            "feralFlareTickRate = 5",
            "feralFlareMinLightLevel = 10",
            "feralFlareLanternLightCountHardcap = 255",
            "frozenPearlDurability = 1024",
        ] {
            assert!(text.contains(line), "{line} missing from {text}");
        }
        assert_eq!(parse_settings(&text), Settings::default());
    }

    #[test]
    fn the_flare_and_pearl_keys_parse_and_out_of_range_values_are_clamped() {
        let settings = parse_settings(
            "feralFlareRadius = 8\nferalFlareTickRate = 2\nferalFlareMinLightLevel = 4\n\
             feralFlareLanternLightCountHardcap = 3\nfrozenPearlDurability = 12\n",
        );
        assert_eq!(settings.flare_radius, 8);
        assert_eq!(settings.flare_tick_rate, 2);
        assert_eq!(settings.flare_min_light, 4);
        assert_eq!(settings.flare_hard_cap, 3);
        assert_eq!(settings.pearl_durability, 12);
        // A malformed or negative value keeps the default.
        assert_eq!(
            parse_settings(
                "feralFlareRadius = wide\nferalFlareTickRate = -2\nferalFlareMinLightLevel = x\n\
                 feralFlareLanternLightCountHardcap = -1\nfrozenPearlDurability = nope\n"
            ),
            Settings::default()
        );
        // Upstream's defineInRange bounds clamp the value, they do not overflow it
        // (`:102,107,112,120,125`).
        let clamped = parse_settings(
            "feralFlareRadius = 500\nferalFlareTickRate = 0\nferalFlareMinLightLevel = 20\n\
             feralFlareLanternLightCountHardcap = 40000\nfrozenPearlDurability = 40000\n",
        );
        assert_eq!(clamped.flare_radius, 127);
        assert_eq!(clamped.flare_tick_rate, 1);
        assert_eq!(clamped.flare_min_light, 15);
        assert_eq!(clamped.flare_hard_cap, 32767);
        assert_eq!(clamped.pearl_durability, 32767);
    }

    #[test]
    fn the_drawn_cell_stays_in_the_radius_the_settings_name() {
        for radius in [1, 2, FLARE_RADIUS] {
            let diameter = 2 * radius;
            let mut span = [(i32::MAX, i32::MIN); 3];
            let mut distinct = std::collections::HashSet::new();
            for x in 0..diameter {
                for y in 0..diameter {
                    for z in 0..diameter {
                        let pos = flare_cell([10, 201, 0], radius, [x, y, z])
                            .expect("every draw of the diameter is a cell");
                        for (axis, value) in pos.iter().enumerate() {
                            span[axis].0 = span[axis].0.min(*value);
                            span[axis].1 = span[axis].1.max(*value);
                        }
                        distinct.insert(pos);
                    }
                }
            }
            assert_eq!(span[0], (10 - radius + 1, 10 + radius));
            assert_eq!(span[1], (201 - radius + 1, 201 + radius));
            assert_eq!(span[2], (-radius + 1, radius));
            assert_eq!(distinct.len(), (diameter * diameter * diameter) as usize);
        }
    }

    #[test]
    fn a_hardcap_of_two_stops_the_lantern_at_two() {
        let settings = parse_settings("feralFlareLanternLightCountHardcap = 2\n");
        assert!(should_place(
            5,
            1,
            settings.flare_tick_rate,
            settings.flare_hard_cap
        ));
        assert!(!should_place(
            5,
            2,
            settings.flare_tick_rate,
            settings.flare_hard_cap
        ));
        // The configured tick rate gates the same attempt cadence.
        let fast = parse_settings("feralFlareTickRate = 2\n");
        assert!(should_place(
            2,
            0,
            fast.flare_tick_rate,
            fast.flare_hard_cap
        ));
        assert!(!should_place(
            3,
            0,
            fast.flare_tick_rate,
            fast.flare_hard_cap
        ));
    }

    #[test]
    fn the_pearl_spends_against_the_configured_durability() {
        let settings = parse_settings("frozenPearlDurability = 2\n");
        let lights = [[1, 0, 0], [2, 0, 0], [3, 0, 0]];
        let (removed, charges) = pearl_removals([0, 0, 0], &lights, settings.pearl_durability, 0);
        assert_eq!(removed.len(), 2);
        assert_eq!(charges, 2);
    }

    #[test]
    fn phantom_and_siege_follow_the_mega_torch_radius_not_a_fixed_64() {
        let lights = vec![light(
            "minecraft:overworld",
            [0, 201, 0],
            LightKind::MegaTorch,
        )];
        let small = Settings {
            mega_torch_radius: 4,
            dread_lamp_radius: 64,
            ..Settings::default()
        };
        assert!(!phantom_veto(
            "minecraft:overworld",
            [20, 201, 0],
            &lights,
            small,
            &EntityOverrides::default()
        ));
        assert!(!siege_veto(
            "minecraft:overworld",
            [20, 201, 0],
            &lights,
            small
        ));
        let wide = Settings {
            mega_torch_radius: 200,
            dread_lamp_radius: 64,
            ..Settings::default()
        };
        assert!(phantom_veto(
            "minecraft:overworld",
            [160, 201, 0],
            &lights,
            wide,
            &EntityOverrides::default()
        ));
        assert!(siege_veto(
            "minecraft:overworld",
            [160, 201, 0],
            &lights,
            wide
        ));
    }

    // ---- the expressible config toggles (0.2.14) -------------------------------------

    #[test]
    fn the_two_toggle_defaults_are_upstreams_true() {
        // TorchmasterNeoforgeConfig.java:52-65: `blockOnlyNaturalSpawns` and
        // `blockVillageSieges` both default to true.
        let settings = Settings::default();
        assert!(settings.block_only_natural_spawns);
        assert!(settings.block_village_sieges);
    }

    #[test]
    fn the_config_text_carries_both_toggles_and_parses_them() {
        let text = format_settings(Settings::default());
        assert!(text.contains("blockOnlyNaturalSpawns = true"), "{text}");
        assert!(text.contains("blockVillageSieges = true"), "{text}");
        assert_eq!(parse_settings(&text), Settings::default());
        let off = parse_settings("blockOnlyNaturalSpawns = false\nblockVillageSieges = false\n");
        assert!(!off.block_only_natural_spawns);
        assert!(!off.block_village_sieges);
        // A malformed value keeps the default, exactly as the numeric keys do.
        assert_eq!(
            parse_settings("blockOnlyNaturalSpawns = maybe\nblockVillageSieges = 0\n"),
            Settings::default()
        );
    }

    #[test]
    fn the_settings_readout_names_every_effective_value() {
        let line = settings_line(Settings::default());
        for part in [
            "megaTorchRadius=64",
            "dreadLampRadius=64",
            "feralFlareRadius=16",
            "feralFlareTickRate=5",
            "feralFlareMinLightLevel=10",
            "feralFlareLanternLightCountHardcap=255",
            "frozenPearlDurability=1024",
            "blockOnlyNaturalSpawns=true",
            "blockVillageSieges=true",
        ] {
            assert!(line.contains(part), "{part} missing from {line}");
        }
        let off = parse_settings("blockOnlyNaturalSpawns = false\nblockVillageSieges = false\n");
        let line = settings_line(off);
        assert!(line.contains("blockOnlyNaturalSpawns=false"), "{line}");
        assert!(line.contains("blockVillageSieges=false"), "{line}");
    }

    #[test]
    fn the_siege_veto_honours_block_village_sieges() {
        let lights = vec![light(
            "minecraft:overworld",
            [0, 201, 0],
            LightKind::MegaTorch,
        )];
        assert!(siege_veto(
            "minecraft:overworld",
            [0, 201, 0],
            &lights,
            Settings::default()
        ));
        let off = Settings {
            block_village_sieges: false,
            ..Settings::default()
        };
        assert!(
            !siege_veto("minecraft:overworld", [0, 201, 0], &lights, off),
            "blockVillageSieges=false must let the raid through a torch that would veto it"
        );
    }

    #[test]
    fn only_the_widened_mode_vetoes_artificial_spawns() {
        let lights = vec![light(
            "minecraft:overworld",
            [0, 201, 0],
            LightKind::MegaTorch,
        )];
        let overrides = EntityOverrides::default();
        // The default leaves every artificial spawn to the game (upstream's
        // `blockOnlyNaturalSpawns = true`).
        assert!(!artificial_spawn_veto(
            "minecraft:overworld",
            "monster",
            "minecraft:zombie",
            [4, 201, 4],
            &lights,
            Settings::default(),
            &overrides
        ));
        let widened = Settings {
            block_only_natural_spawns: false,
            ..Settings::default()
        };
        assert!(artificial_spawn_veto(
            "minecraft:overworld",
            "monster",
            "minecraft:zombie",
            [4, 201, 4],
            &lights,
            widened,
            &overrides
        ));
        // It is still the same light/category/dimension/range rule underneath.
        assert!(!artificial_spawn_veto(
            "minecraft:overworld",
            "creature",
            "minecraft:zombie",
            [4, 201, 4],
            &lights,
            widened,
            &overrides
        ));
        assert!(!artificial_spawn_veto(
            "minecraft:the_nether",
            "monster",
            "minecraft:zombie",
            [4, 201, 4],
            &lights,
            widened,
            &overrides
        ));
        assert!(!artificial_spawn_veto(
            "minecraft:overworld",
            "monster",
            "minecraft:zombie",
            [400, 201, 4],
            &lights,
            widened,
            &overrides
        ));
    }

    // ---- the entity-list overrides (0.2.15) -------------------------------------------

    #[test]
    fn an_override_is_a_signed_namespaced_entity_id() {
        assert_eq!(
            parse_override("+minecraft:pig"),
            Some(EntityOverride {
                deny: true,
                entity: "minecraft:pig".to_owned(),
            })
        );
        assert_eq!(
            parse_override("-gaia:dryad"),
            Some(EntityOverride {
                deny: false,
                entity: "gaia:dryad".to_owned(),
            })
        );
        // Upstream's FILTER_PATTERN needs the sign, a namespace and a colon.
        for invalid in [
            "",
            "minecraft:pig",
            "+pig",
            "+minecraft:",
            "+:pig",
            "+Minecraft:Pig",
            "+minecraft:pig ",
            "++minecraft:pig",
        ] {
            assert_eq!(parse_override(invalid), None, "{invalid:?}");
        }
    }

    #[test]
    fn the_override_keys_parse_quoted_lists_in_file_order() {
        let text = "megaTorchEntityBlockListOverrides = [\"+minecraft:pig\", \"-minecraft:creeper\"]\n\
                    dreadLampEntityBlockListOverrides = [\"-minecraft:pig\"]\n";
        let overrides = parse_overrides(text);
        assert_eq!(
            overrides.mega,
            vec![
                EntityOverride {
                    deny: true,
                    entity: "minecraft:pig".to_owned(),
                },
                EntityOverride {
                    deny: false,
                    entity: "minecraft:creeper".to_owned(),
                },
            ]
        );
        assert_eq!(overrides.dread.len(), 1);
        // A list wrapped over lines is the same list; a comment and a malformed
        // entry are skipped, as upstream's validator skips them.
        let wrapped = "megaTorchEntityBlockListOverrides = [\n  \"+minecraft:pig\", # keep\n  \"nonsense\",\n  \"-minecraft:creeper\",\n]\n";
        let expected = EntityOverrides {
            mega: overrides.mega.clone(),
            ..EntityOverrides::default()
        };
        assert_eq!(parse_overrides(wrapped), expected);
        // No keys, and the scalar settings, are no overrides.
        assert!(parse_overrides("megaTorchRadius = 64\n").is_empty());
        assert!(EntityOverrides::default().is_empty());
    }

    #[test]
    fn a_removal_override_lets_one_monster_through_the_mega_torch() {
        let lights = vec![light(
            "minecraft:overworld",
            [0, 200, 0],
            LightKind::MegaTorch,
        )];
        let settings = Settings::default();
        let pos = [4, 201, 4];
        let none = EntityOverrides::default();
        assert!(blocks_entity(
            "minecraft:overworld",
            "monster",
            "minecraft:creeper",
            pos,
            &lights,
            settings,
            &none
        ));
        assert!(blocks_entity(
            "minecraft:overworld",
            "monster",
            "minecraft:zombie",
            pos,
            &lights,
            settings,
            &none
        ));
        let overrides = EntityOverrides {
            mega: vec![entry("-minecraft:creeper")],
            ..EntityOverrides::default()
        };
        assert!(!blocks_entity(
            "minecraft:overworld",
            "monster",
            "minecraft:creeper",
            pos,
            &lights,
            settings,
            &overrides
        ));
        assert!(blocks_entity(
            "minecraft:overworld",
            "monster",
            "minecraft:zombie",
            pos,
            &lights,
            settings,
            &overrides
        ));
        // The light's dimension and range still decide, override or not.
        assert!(!blocks_entity(
            "minecraft:the_nether",
            "monster",
            "minecraft:creeper",
            pos,
            &lights,
            settings,
            &overrides
        ));
        assert!(!blocks_entity(
            "minecraft:overworld",
            "monster",
            "minecraft:creeper",
            [400, 201, 4],
            &lights,
            settings,
            &overrides
        ));
    }

    #[test]
    fn an_addition_override_blocks_beyond_the_category() {
        let lights = vec![light(
            "minecraft:overworld",
            [0, 200, 0],
            LightKind::MegaTorch,
        )];
        let settings = Settings::default();
        let pos = [4, 201, 4];
        let overrides = EntityOverrides {
            mega: vec![entry("+minecraft:pig")],
            ..EntityOverrides::default()
        };
        // A pig is `creature`, which the Mega Torch does not veto by category.
        assert!(blocks_entity(
            "minecraft:overworld",
            "creature",
            "minecraft:pig",
            pos,
            &lights,
            settings,
            &overrides
        ));
        assert!(!blocks_entity(
            "minecraft:overworld",
            "creature",
            "minecraft:cow",
            pos,
            &lights,
            settings,
            &overrides
        ));
        // The Dread Lamp reads its own list, so the Mega Torch's entry is not its.
        let lamp = vec![light(
            "minecraft:overworld",
            [0, 200, 0],
            LightKind::DreadLamp,
        )];
        assert!(!blocks_entity(
            "minecraft:overworld",
            "monster",
            "minecraft:pig",
            pos,
            &lamp,
            settings,
            &overrides
        ));
    }

    #[test]
    fn a_later_override_wins_over_an_earlier_one() {
        // EntityFilterList.applyListOverrides applies the entries in order.
        let mut overrides = EntityOverrides {
            mega: vec![entry("-minecraft:creeper"), entry("+minecraft:creeper")],
            ..EntityOverrides::default()
        };
        let blocked = overrides.blocks(LightKind::MegaTorch, "minecraft:creeper", "monster");
        assert!(blocked);
        overrides.mega.reverse();
        let allowed = overrides.blocks(LightKind::MegaTorch, "minecraft:creeper", "monster");
        assert!(!allowed);
        // The readout names the entries the config text carries.
        assert_eq!(
            overrides_line(&overrides),
            "torchmaster: entity overrides megatorch=[+minecraft:creeper,-minecraft:creeper] dreadlamp=[]"
        );
    }

    // ---- the entity-list overrides on the phantom and artificial paths (0.2.16) --------

    #[test]
    fn the_phantom_rule_names_the_phantom_and_reads_its_override() {
        assert_eq!(PHANTOM, "minecraft:phantom");
        let lights = vec![light(
            "minecraft:overworld",
            [0, 201, 0],
            LightKind::MegaTorch,
        )];
        let settings = Settings::default();
        let none = EntityOverrides::default();
        assert!(phantom_veto(
            "minecraft:overworld",
            [0, 201, 0],
            &lights,
            settings,
            &none
        ));
        let allowed = EntityOverrides {
            mega: vec![entry("-minecraft:phantom")],
            ..EntityOverrides::default()
        };
        assert!(!phantom_veto(
            "minecraft:overworld",
            [0, 201, 0],
            &lights,
            settings,
            &allowed
        ));
        // Order decides, exactly as on the natural path.
        let denied_again = EntityOverrides {
            mega: vec![entry("-minecraft:phantom"), entry("+minecraft:phantom")],
            ..EntityOverrides::default()
        };
        assert!(phantom_veto(
            "minecraft:overworld",
            [0, 201, 0],
            &lights,
            settings,
            &denied_again
        ));
    }

    #[test]
    fn a_dread_lamp_override_can_add_a_phantom_to_its_own_list() {
        // Upstream applies the overrides to each light's registry
        // (`Torchmaster.onWorldLoaded`), so a `+` on the Dread Lamp really does
        // add the phantom to the lamp's block list.
        let lights = vec![light(
            "minecraft:overworld",
            [0, 201, 0],
            LightKind::DreadLamp,
        )];
        let settings = Settings::default();
        assert!(!phantom_veto(
            "minecraft:overworld",
            [0, 201, 0],
            &lights,
            settings,
            &EntityOverrides::default()
        ));
        let added = EntityOverrides {
            dread: vec![entry("+minecraft:phantom")],
            ..EntityOverrides::default()
        };
        assert!(phantom_veto(
            "minecraft:overworld",
            [0, 201, 0],
            &lights,
            settings,
            &added
        ));
    }

    #[test]
    fn an_override_adjusts_the_widened_artificial_spawn_veto() {
        let lights = vec![light(
            "minecraft:overworld",
            [0, 201, 0],
            LightKind::MegaTorch,
        )];
        let widened = Settings {
            block_only_natural_spawns: false,
            ..Settings::default()
        };
        let none = EntityOverrides::default();
        assert!(artificial_spawn_veto(
            "minecraft:overworld",
            "monster",
            "minecraft:zombie",
            [4, 201, 4],
            &lights,
            widened,
            &none
        ));
        let allowed = EntityOverrides {
            mega: vec![entry("-minecraft:zombie")],
            ..EntityOverrides::default()
        };
        assert!(!artificial_spawn_veto(
            "minecraft:overworld",
            "monster",
            "minecraft:zombie",
            [4, 201, 4],
            &lights,
            widened,
            &allowed
        ));
        // A `+` entry denies an entity its category would not veto.
        let added = EntityOverrides {
            mega: vec![entry("+minecraft:pig")],
            ..EntityOverrides::default()
        };
        assert!(artificial_spawn_veto(
            "minecraft:overworld",
            "creature",
            "minecraft:pig",
            [4, 201, 4],
            &lights,
            widened,
            &added
        ));
        assert!(!artificial_spawn_veto(
            "minecraft:overworld",
            "creature",
            "minecraft:cow",
            [4, 201, 4],
            &lights,
            widened,
            &added
        ));
        // The toggle still gates the widened path, override or not.
        assert!(!artificial_spawn_veto(
            "minecraft:overworld",
            "creature",
            "minecraft:pig",
            [4, 201, 4],
            &lights,
            Settings::default(),
            &added
        ));
        // And so do the light's dimension and range.
        assert!(!artificial_spawn_veto(
            "minecraft:the_nether",
            "creature",
            "minecraft:pig",
            [4, 201, 4],
            &lights,
            widened,
            &added
        ));
    }

    #[test]
    fn the_override_text_round_trips() {
        let text = format_overrides(&EntityOverrides::default());
        assert!(
            text.contains("megaTorchEntityBlockListOverrides = []"),
            "{text}"
        );
        assert!(
            text.contains("dreadLampEntityBlockListOverrides = []"),
            "{text}"
        );
        assert_eq!(parse_overrides(&text), EntityOverrides::default());
        let overrides = EntityOverrides {
            mega: vec![entry("+minecraft:pig")],
            dread: vec![entry("-minecraft:bat")],
        };
        let round_trip = parse_overrides(&format_overrides(&overrides));
        assert_eq!(round_trip, overrides);
        assert_eq!(
            overrides_line(&overrides),
            "torchmaster: entity overrides megatorch=[+minecraft:pig] dreadlamp=[-minecraft:bat]"
        );
    }
}
