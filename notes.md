# Torchmaster — port notes (P1 content/logic, slice 1)

Ported from **Torchmaster** (`torchmaster`, MIT, Xalcon/TorchMaster;
`gradle.properties` version `21.1.14`, Minecraft Java 1.21.1 NeoForge) for
Minecraft 26.3 on Horizon pin `1d63e0a5` (mixins `5a64af93`). Local-only until
the maintainer approves publishing (ARCHITECTURE.md §8, licence rank 0).

Status: **ported-partial — SDK package 0.2.7 (mega torch + dread lamp natural-spawn
veto, the phantom veto, the village-siege veto, the feral lantern's invisible light
and spawner quietening, and the frozen pearl's residual-light cleanup)**. The
pre-spawn veto that blocked the port at `41f822b` is now expressible through
`potential_spawns` v1 (API 388); the probe and the in-game run are recorded below.
The phantom veto (0.2.6) uses the separately stamped `player_spawn_phantoms` hook;
the village-siege veto (0.2.7) uses the stamped `village_siege` hook (API 389).

**Format (2026-11-18):** the live port is the flat **SDK package** at nightly
`0b14f8a` (mixins `e59da90`, API `0.2`) — one `.hmod` with `horizon-mod.toml`,
`src/lib.rs`, `src/runtime.rs`, `assets/` and `data/`. The body below is the
history of the retired `.hnmod` bundle that PR #609 submitted; the migration,
the hook mapping and the new numbers are in
[§ Migration to the SDK format](#migration-to-the-sdk-format-2026-11-18-nightly-0b14f8a)
at the end. The retired bundle itself is archived in
`ports/_shared/evidence/torchmaster/retired-hnmod/`.

## Class and tier

`content` / `logic` (the ledger row). The port has a content half (three blocks,
their items, recipes, loot, tags, models/textures) and a native logic half (the
placed-light registry, the spawn veto and the flare's light writes); no machine
or client half is needed. The frozen pearl, the line-of-sight menu/GUI, the
volume renderer and the feral-lantern spawner interactions remain outside this
tier's shape and are later slices (see §0.2.3).

## Behaviour (public docs + upstream source)

Analysis clone: `https://github.com/Xalcon/TorchMaster` at
`a11226c866bf4e9f0695621db5971418dffe3014` (`2026-10-14`, version
`21.1.14`), read from `common/`, `neoforge/` and the carried assets; the clone
was deleted after the notes (as required by AGENTS.md).

1. **Mega Torch** (`torchmaster:megatorch`) vetoes natural spawns of every
   **non-friendly** entity category (vanilla: `monster`) in a cube of
   `megaTorchRadius` (default **64**) around it. Source:
   `logic/entityblocking/megatorch/MegatorchEntityBlockingLight.java:27-33`,
   `compat/VanillaCompat.registerTorchEntities`, `logic/IDistanceLogic.Cubic`,
   `TorchmasterNeoforgeConfig.java:67-70`.
2. **Dread Lamp** (`torchmaster:dreadlamp`) vetoes natural spawns of the
   **friendly** categories except `MISC` (`creature`, `ambient`, `axolotls`,
   `underground_water_creature`, `water_creature`, `water_ambient`) in a cube of
   `dreadLampRadius` (default **64**). Source:
   `logic/entityblocking/dreadlamp/DreadLampEntityBlockingLight.java:24-30`,
   `compat/VanillaCompat.registerDreadLampEntities`.
3. Both blocks are `EntityBlockingLightBlock`s: light level 15, wood sound,
   hardness 1.0, and their shapes are a centred 4×16×4 post (mega torch) and a
   14×14×14 cage (dread lamp). Placement registers the light and removal
   unregisters it (`blocks/EntityBlockingLightBlock.java:72-88`).
4. The default **`blockOnlyNaturalSpawns = true`** means only the natural spawn
   path is vetoed; spawn eggs, breeding, spawners and commands are untouched
   (`events/TorchmasterEventHandler.java:31-70`). This matches the pin's
   `potential_spawns` call site (`NaturalSpawner.mobsAt`), so the port can be
   faithful without a general `MobSpawnEvent` surface.
5. `IDistanceLogic.Cubic` checks `[torch − r, torch + r + 1]` on each axis. A
   mob's x/z are block centre (`x + 0.5`) and its y is the feet block's y, so
   the reachable whole-block cells are `[torch − r, torch + r]` on x/z and one
   extra layer up on y; the engine reproduces that (see `in_range`).

There is **no plain “torch” block** upstream: the mod's two radius blocks are
the Mega Torch and the Dread Lamp. Slice 1 therefore carries both; the brief's
"torch + mega torch" is read as the two blocking lights (the only two
radius-bearing blocks).

## Hooks

| Hook | Helper | What it does |
|---|---|---|
| `potential_spawns` (v1, HEAD, `cancel`) | `potential_spawns.rs` | Natural spawning builds the possible list at `pos`; a matching light in range sets `canceled`, which empties the list. |
| `block_changed` (v1, HEAD) | `block_changed.rs` | A torch/lamp placed, replaced or removed refreshes the in-memory registry from `old`/`new` state names. |
| `world_lifecycle` (v1, HEAD) | `world.rs` | `WorldOpenReady` loads `<world>/torchmaster/lights.tsv`; close saves it. |
| `level_tick_post` (v1, HEAD) | `tick.rs` | Every 100 ticks prunes lights whose block is gone (loaded chunks only) and flushes a changed file. |

All four call sites exist at the pin: `game/native_hooks.rs:6303`
(`native_potential_spawns`), `:1210` (`native_block_changed`, on `GameLevel`),
`:2403` (`native_world_lifecycle`), `:2583` (`native_level_tick_post`).

## Pure engine (`runtime.rs`, 8 tests)

- `LightKind::of_block` / `block` — only `torchmaster:megatorch` and
  `torchmaster:dreadlamp`.
- `LightKind::blocks_category` — mega = `monster`; dread = every friendly
  category except `misc`.
- `in_range` — upstream's cubic test with block-centre x/z and the +1 y layer;
  radius 64 is the upstream default.
- `blocks` — dimension + category + range membership over the light list.
- `upsert` / `remove` — one entry per dimension/position (a swapped block keeps
  one), removal by position.
- `parse_lights` / `format_lights` — the TSV world file; malformed lines are
  ignored.

## The source-mixin harness gate (important)

The pin's `NaturalLevel::spawn_hooks` (`game/natural_spawning.rs:450-451`)
skips `potential_spawns` unless `mod_api::mods()` is non-empty. The launcher
installs a bundle as a trait mod (`launcher/src/native_mods/api.rs` generates a
`main` with `main_with(mods)`), but the **source-mixin build path** injects the
HEAD helper and leaves `crates/horizon-client/src/main.rs` calling
`main_with(Default::default())`. Every other hook still ran in the campaign's
ports because their helpers are injected unconditionally; this one is gated.
The shipped bundle therefore declares an `[api]` trait-mod shim
(`mixins/torchmaster/api`, an empty `Hooks`), which the launcher links into
`mods()`; the veto itself stays the injected HEAD helper. The pin's
horizon-mixins `5a64af9` manifest parser rejects `[api]`, so the port's
`tools/horizon.py` stages a copy with that section removed and writes the
launcher-equivalent harness `main` into the disposable stage (`HARNESS_MAIN`:
one empty `Hooks` impl). This was measured: with the stock main the first-call
log never fired and the probe saw 33 spawns; after the harness main the probe
saw control=8 / probe=0. The harness main is not part of the package.

## Embedded content — one `.hnmod` deliverable (2026-11-10)

The content half now travels **inside** the native bundle (the AE2 pattern, proved
on `charginggadgets`): the built `content/torchmaster.hmod` is carried at
`mixins/torchmaster/data/torchmaster-content.hmod`; `embedded_content.rs` writes it to
`.horizon-cache/` at start and appends it to the dev list from one `content_root`
HEAD injection (`cancellable = true`; bindings `root`, `enabled`, `dev`). One
installed `.hnmod` installs both halves, so the split content+code blocker is
gone. `tools/package.py` packs `data/` and refuses a copy that differs from
`content/torchmaster.hmod`.

Verification (2026-11-10, pin `1d63e0a`, Minecraft 26.3):
- **ladder**: `cargo fmt --check`, `clippy --all-targets -- -D warnings` (0
  warnings), `cargo test` **8 passed / 0 failed**, `horizon.py stage / check / test /
  build` all `cargo_exit: 0` (embedded tests included).
- **artifacts**: `content/torchmaster.hmod` **6,488 B**, SHA-256 `c5c22944bf2d4a5a561353033b43ea71746bad94e1565fdea698d232ae9724c7`,
  **19** entries; `torchmaster.hnmod` **15,467 B**, SHA-256 `2a1bc56ffa49760b9e39136ef6474fcf165c1aeeba68bc60b9bf450d36fc50e9`, **12**
  entries (rebuilt locally from these sources with `tools/package.py`; a second
  run is byte-identical and `horizon-mod check --kind native-mod` passes);
  `mixins/torchmaster/data/torchmaster-content.hmod` is byte-identical to the built `.hmod`.
- **e2e with no `--dev-mod`** (`EMBEDDED=1`): `PASS` + `EXIT:0`; the run printed
  `embedded content: 6488 B, identical to content/torchmaster.hmod`.
- **control** (`e2e-control.log`, `.horizon-cache` made unusable): the sample id
  is unknown, `PASS` + `EXIT:0` - the content really comes from the bundle.
- **fail leg** (`NEGATIVE=1`): `FAIL` + `EXIT:1`.
- `check-e2e-logs.py torchmaster --strict` green (all logs end `EXIT:<n>`);
  `upstream_ready.py torchmaster` -> `READY`, exit 0.

The bundle also carries `mixins/torchmaster/api/` (the `[api]` trait-mod shim); `tools/package.py` now packs nested `.rs`/`.toml` as well as `data/`.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (fmt, clippy `-D warnings`, tests, expressive enums/newtypes, no clone-to-satisfy-borrowck)

## Verification

- **TDD:** the eight tests were written first; `unit-tdd-red.log` shows the
  stubbed engine (5 failing, 3 enum tests passing) and `unit-tdd-green.log`
  shows 8/8 after the implementation. `cargo fmt --all --check` and
  `cargo clippy --all-targets --locked --offline -- -D warnings` were clean.
- **API 388 probe (before the port):** the probe script (kept at
  `ports/_shared/evidence/torchmaster/probe/`) launched the probe build twice
  in the same sealed sky box; the control grew **8** monsters and
  `TORCHMASTER_PROBE=1` (cancel every candidate) kept the box empty for the
  same 600 ticks: `PROBE PASS: control=8, probe=0` (`probe/probe.log`). The
  final bundle removes the probe branch.
- **Staged ladder at `1d63e0a`:** `stage → check → test → build`, all
  `cargo_exit: 0`; the embedded run is `game::torchmaster::tests` **8 passed,
  0 failed** with 1240 filtered out (`ladder-test.log`), and check/build
  **0 warnings** (`ladder-check.log`, `ladder-build.log`).
- **`tools/e2e.sh` PASS:** content give/place/break, then
  `PASS: control=30, torch=0, outside=13, after_break=51` and `EXIT:0`
  (`e2e-pass.log`). The torch phase logs
  `registered torchmaster:megatorch` and the break logs
  `[torchmaster] unregistered torchmaster:megatorch at minecraft:overworld
  [0, 210, 0]`, and the room's block light reads 0 with the torch above the
  roof.
- **Negative control:** `NEGATIVE=1` expects a spawn with the torch; it exits
  **1** with `FAIL: NEGATIVE=1 expected a spawn with the torch, saw none`
  (`e2e-negative.log`) — the zero is not vacuous.
- **Artifacts:** content `.hmod` **6,488 B**, SHA-256
  `6d192414164de9796695ed660978726cdd9daad5f29d1840ac79d144986cb9d5`;
  native `.hnmod` **10,036 B**, SHA-256
  `1c21a3a960d824823f91a1f3d8d628ae15f1f1ec77d62a2f83f19d0a520be68c`.

## Gaps

- **Spawners are deliberately not blocked.** Upstream's
  `blockOnlyNaturalSpawns` defaults to true; the pin's `potential_spawns` only
  fires for the natural path. The `false` mode (block spawners too) has no
  hook at the pin and is not carried.
- **Phantoms and village sieges.** Upstream also vetoes phantom spawns
  (`PlayerSpawnPhantomsEvent`) and village sieges (`VillageSiegeEvent`); the
  latter now has a pin hook (`village_siege`, API 389), but phantoms do not go
  through `potential_spawns`. Both are slice 2.
- **Radii/config are fixed at the upstream defaults (64).** The brief asks for
  config-free defaults; `megaTorchRadius`, `dreadLampRadius`, the entity-list
  overrides and the aggressive/peaceful switches are not modelled.
- **Category-level veto.** The hook gives the spawn category, not the entity
  list, so a datapack that lists a friendly entity under `monster` would be
  vetoed by the mega torch; upstream filters per entity type. Vanilla lists are
  category-pure, so this is a documented simplification.
- **Dread Lamp in-game phase not automated.** Its recipe/item/block are carried
  and unit-tested; a natural passive-spawn run needs a grass box and the
  400-tick creature cadence, so it is left to slice 2. The mega torch phases
  exercise the shared veto path both blocks use. **Closed in 0.2.2**, on the
  ambient family: see §0.2.2 (control 4 bats, lamp 0, 70 monsters still spawn).
- **Feral Flare Lantern and its invisible light are carried in 0.2.3** (see that
  section). The **frozen pearl, the line-of-sight menu/GUI, the volume renderer
  and the feral-lantern spawner interactions** are still not carried; the
  `/torchmaster` commands were carried in 0.2.2.
- **Light-level independence** is proven by placing the torch above the sealed
  roof: the roof blocks its light and the e2e asserts the room's block light is
  0, so the zero spawns are the hook, not the light level. A torch placed inside
  a lit room still vetoes by the hook, but the e2e does not measure that case.
- **Block drop** is carried as the upstream loot table but not asserted in the
  e2e: the scenario runs in creative, where breaking a block drops nothing. The
  give/place/break path and the registration are exercised. **Closed in 0.2.2**:
  the survival leg drops both blocks, with a vanilla crafting table as control.

## Licence

MIT (Xalcon/TorchMaster, `LICENSE` copied). Rank 0; derivatives are allowed,
but the port stays local-only until the maintainer approves publishing
(ARCHITECTURE.md §8).

### Mode B + AE2 embedding (2026-11-10) — one listable artifact, re-verified

Pin unchanged (`1d63e0a5…` / `5a64af93…`, schema 6, `game.rs`
`64813cf4…f80f`). The session rebuilt the port from its current sources and
applied the **AE2 embedding pattern** so one `.hnmod` installs the content and
the code (the registry keeps one file per project): `mixins/torchmaster/data/torchmaster-content.hmod`
is the built `content/torchmaster.hmod` byte for byte, `mixins/torchmaster/embedded_content.rs`
compiles it in with `native_data!`, and the `embedded-content` `[[injection]]`
(`target = "horizon_client::game::mods::content_root"`, `kind = "HEAD"`,
`cancellable = true`, bindings `root`/`enabled`/`dev`) writes it to the game's
`.horizon-cache` and appends it to the dev-mod list. `tools/package.py` refuses
an embedded copy that differs from the built hmod.

All compile/e2e steps ran through `ports/tools/build-slot.sh` with
`CARGO_INCREMENTAL=0`; the ladder is the shared `tools/ladder-embed.sh`
(hmod build → embed → hnmod → fmt → clippy → test → stage/check/test/build),
evidence `ports/_shared/evidence/torchmaster/ladder-*`.

| Step | Result |
|---|---|
| `cargo fmt --all --check` / clippy `-D warnings` | exit 0, **0 warnings** |
| `cargo test --locked --offline` | **8 passed**, 0 failed |
| `horizon.py stage/check/test/build` | `cargo_exit: 0` in every step |
| `content/torchmaster.hmod` | **6,488 B**, `c5c22944…724c7`, **19 entries**, "no code: content only" |
| `torchmaster.hnmod` (single artifact, carries the content) | **15,467 B**, `2a1bc56f…50e9`, **12 entries** |
| e2e (with `EMBEDDED=1`, the shipped shape) | default **PASS + `EXIT:0`** / negative **FAIL + `EXIT:1`** |
| `check-e2e-logs.py torchmaster --strict` | green (`logs=… ok=…`, exit 0) |
| `upstream_ready.py --copyleft torchmaster` | **READY**, exit 0 |

Fail-capability: the selftest/negative legs flip a real assertion and exit
non-zero; the embedded shape is the one the artifact ships (no `--dev-mod`), and
the e2e checks the bundle wrote its content out (or the loader reports
`content from 1 mod(s)` when the game consumes the file).

## Reviewer repairs (2026-11-11) — PR review items and what changed


Each item below is quoted from `ports/_shared/horizon-mods/reviews/pr-*-torchmaster.md` (the review is the specification), with what this repair did about it.

- **Reviewer:** pinned hash vs PR-body hash
  **Repair:** The entry pins the artifact in this repository; the repackaged file has a new hash now, so the entry, the release asset and the PR body must be re-aligned on re-push (orchestrator).
- **Reviewer:** licence notice
  **Repair:** `LICENSE` + `LICENSE-NOTICE.md` in the `.hnmod` (and the content half's `data/torchmaster/license/`), with Xalcon's copyright; the jar was unavailable to the audit, which the notice states.
- **Reviewer:** relative link
  **Repair:** Already absolute (`https://github.com/Xalcon/TorchMaster`).
- **Reviewer:** registry artifact delivery
  **Repair:** **Staging (orchestrator, not ours)**: the artifact is not in registry release/staging as `<sha256>.<ext>`; the orchestrator answers it with `horizon-mods#686` (no write access to the registry's releases). Every repackaged artifact below has a fresh sha256 for that re-push, and the author release must be re-uploaded from the port repository.

Skills: superpowers/using-superpowers,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Migration to the SDK format (2026-11-18, nightly `0b14f8a`)

Horizon's mod-API merge (#16941, launcher ≥ 0.2.70, `horizon-rust/horizon#17992`)
retired the `.hnmod` container, and the registry closed this port's submission
(**PR #609**, `submit/torchmaster-0.1.0`) on 2026-11-18 with *"republish this as a
native `.hmod` with the SDK from the next Nightly"*. The port is now one flat SDK
package at nightly **`0b14f8acfd97fa2c750e42795249dcc981178ca4`**, mixins
**`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, launcher 0.2.78, API `0.2`.

Everything above this heading describes the retired bundle and stays as history.
The archive of that bundle — its `.hnmod`, plan, per-hook helpers, content
`.hmod`, old ladder and pin files — is
`ports/_shared/evidence/torchmaster/retired-hnmod/` (with a README saying what
each file was). Nothing in it is built, packed or loaded any more.

### Files created, files deleted

| Created | What it is |
|---|---|
| `horizon-mod.toml` | the only manifest: `id`/`name`/`version` 0.2.0/`api = "0.2"`/`side`/`capabilities`, plus `[native] game = "26.3"`, `horizon = 0b14f8a…`, `mixins = e59da90…` |
| `Cargo.toml` | crate `torchmaster` 0.2.0: `horizon-mod-api` from `.horizon/sdk/api/crates/horizon-mod-api` + `log = "0.4"` (already in the SDK's graph) |
| `src/lib.rs` | the one `#[mod_api::horizon_mod] impl Hooks` — five hooks, the registry in a `Mutex<Store>` |
| `src/runtime.rs` | the old `runtime.rs`, **byte-identical** (sha256 `954bf3b2…f28f1c`), 8 tests unchanged |
| `assets/torchmaster/`, `data/torchmaster/`, `data/minecraft/tags/` | the content half, unpacked, straight from `content/` |
| `icon.png` | 128×128, from the publish tree (square, ≤ 512², ≤ 256 KiB) |
| `torchmaster.hmod` | the delivered package, built and checked here |
| `.gitignore` | `/target`, `/.horizon`, `/Cargo.lock` (the lock is generated and packed, not tracked) |

| Deleted | Why |
|---|---|
| `mixins/torchmaster/` (plan, `support.rs`, one helper per hook, `api/` shim, `data/torchmaster-content.hmod`) | the SDK has no plan, no `[[module]]`/`[[injection]]`, no `[[native.mixin]]` here, and no `[api]` section |
| `content/` (`horizon-mod.toml`, `assets/`, `data/`) | content now lives **inside** the same package as `assets/` and `data/` |
| `torchmaster.hnmod` | the retired container |
| `Cargo.toml`/`Cargo.lock`/`compatibility.json`/`rust-toolchain.toml` | the standalone crate that exposed `runtime.rs` and the pin file; the pin is `[native]` now |
| `tools/{horizon.py,package.py,package_content.py,ladder-embed.sh,e2e.sh,stamp_license.py,audit/}` | the old ladder, the `.hnmod` packager, the embedding step and the licence stamper — all retired with the format |
| `AGENTS.md` (port copy) | it described the `.hnmod` workflow and would mislead |

### Hook mapping (every old helper → its SDK method)

| Old (retired format) | New (SDK) | Behaviour |
|---|---|---|
| `potential_spawns` HEAD helper, `canceled` binding | `Hooks::potential_spawns(&self, _host: &dyn Host, event: &mut PotentialSpawnsEvent) -> Flow` | identical: `blocks(...)` on the registry returns `Flow::Cancel`, which empties the candidate list |
| `block_changed` HEAD helper (`old`/`new` `BlockStateId`, `GameLevel`) | `Hooks::block_changed(&self, level: &dyn LevelHost, event: &mut BlockChangedEvent)` | `event.old`/`new` are `BlockState`; `level.state_block(state)` gives the id, so no registry lookup |
| `world_lifecycle` HEAD helper, `WorldPhase::WorldOpenReady` → load | **`Hooks::server_started`** | the SDK's `WorldPhase` has only `WorldOpenFailed`/`WorldCloseFinal`/`WorldCloseFailed`; `server_started` is the one "the world is open" moment, and `host.world_dir()` is `Some` there |
| `world_lifecycle` → `WorldCloseFinal`/`WorldCloseFailed` save, `WorldOpenFailed` clear | same hook, same phases | unchanged |
| `level_tick_post` HEAD helper, `game.world.game_time`, `native_level_block` | `Hooks::level_tick_post(&self, host: HostSide, event: &mut LevelTickPostEvent)` | same 100-tick cadence; `event.level` is a `LevelRef`, and the level's services are called **on the handle**: `level.game_time(host)`, `level.block(host, pos)`, `block.id(host)`, `level.dimension().id(host)` |
| `embedded_content` + `content_root` HEAD injection + `[api]` shim | **deleted** | the content ships in the same `.hmod` (`assets/`, `data/`), so nothing is written to `.horizon-cache`; and a compiled native mod *is* a `mod_api` mod, so the `mod_api::mods()` gate that needed the shim is satisfied by construction |

The five hooks are the whole surface: no `[[native.mixin]]` was needed, because
every point the port uses is a named SDK hook. `Hooks` methods are the only
place the port touches the game — `runtime.rs` still has no `mod_api` type.

### Manifest mapping

| Retired | SDK |
|---|---|
| `content/horizon-mod.toml` (a second manifest, `api = "0.2"`) | merged into the one `horizon-mod.toml` |
| `mixins/torchmaster/horizon-mixin.toml` `[mod] id/version/priority` | `id`/`version` in `horizon-mod.toml` (priority is `#[listener(priority = …)]`, unused here) |
| `[compatibility] horizon_revision` | `[native] horizon` + `[native] mixins` + `game = "26.3"` |
| `[[module]] runtime` → `crate::game::torchmaster` | `pub mod runtime;` (a normal module of the crate) |
| `[[module]] state` → `crate::game::torchmaster_state` | the glue is in `src/lib.rs`; the registry is the `Mod` struct's `Mutex<Store>` |
| `[[injection]] …` × 5 | one `Hooks` method each |

### Build and check (evidence: `ports/_shared/evidence/torchmaster/sdk/`)

| Step | Command | Result |
|---|---|---|
| Unit tests | `cargo test` | **8 passed**, 0 failed (`sdk-test.log`) |
| Format and lints | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, exit 0, **0 warnings** (`sdk-lint.log`) |
| Package | `cargo horizon-mod build` | `target/horizon-mod/torchmaster.hmod` (`sdk-build.log`) |
| Check | `cargo horizon-mod check torchmaster.hmod` | exit 0: `torchmaster 0.2.0 (native-mod, format native-1/0b14f8ac…/e59da909…, for 26.3)`, `24846 bytes, SHA-256 b06aa76f…` (`sdk-check.log`) |
| Fits | `cargo horizon-mod fits torchmaster.hmod` | `0b14f8a made for`, exit 0 |
| Package contents | `unzip -l` | **28** entries, `LICENSE` + `LICENSE-NOTICE.md` + `README.md` + `icon.png` inside |
| Determinism | two builds compared | byte-identical (`b06aa76f…57257` both times) |

The delivered package is `torchmaster.hmod` in the port root: **24,846 B**, SHA-256
**`b06aa76f34b344b9ba3834b09ec8a6e73a6eeb39ddb01d244ec4e74793025707`**.

### Traps this migration hit (for the rest of the wave)

1. **The host's area traits are the *game's* side, not the mod's.** The mod-facing
   call is a method on the handle with the host as its context:
   `level.game_time(host)`, `level.block(host, pos)`, `block.id(host)`,
   `level.dimension().id(host)`. `host.level_game_time(level)` does not exist —
   `LevelsHost`/`LevelsBackend` hold the backend signatures, and calling one
   gives `E0599 method not found`. `cargo horizon-mod hooks <text>` lists hooks,
   not host methods; read `generated/mod_api_generated_host.rs` for the handles.
2. **`world_dir()`/`instance_dir()` *are* callable on `&dyn ServerHost`** without
   importing `ConfigServerHost`: a trait object resolves the methods of all its
   supertraits. Do not add `use mod_api::prelude::*` "to make it compile" — this
   crate needs no prelude and clippy flags it as an unused import.
3. **`cargo fmt --all --check` walks the path dependency** into `.horizon/sdk/`
   and reports the SDK's own files. Use `cargo fmt --check` on the crate.
4. **Content namespaces are enforced by the builder**: `assets/<id>/` and
   `data/<id>/` only, plus vanilla and `c` tags and vanilla atlases. A file under
   `assets/probe/` fails the build with a plain-English reason.
5. **`check` is not a compile and not a hook run.** It validates the manifest, the
   pin and the package layout and prints the sha. The compile gate is
   `cargo test`/`cargo clippy` on the crate (the crate *is* the mod), and no
   in-game check is possible here — see the gaps below.
6. **The far box cannot take these steps**: it has `rustc 1.93.1`, no
   `cargo-horizon-mod` and no `.horizon/sdk` cache, so every step above ran in a
   local slot with `BUILD_LOCAL=1` (the forwarding rule is for the old ladder).
7. **`log` is a safe extra dependency**: `horizon-mod-api` already depends on
   `log 0.4`, so the version is in the pinned graph and needs no `native-lock`.

### Gaps this migration leaves

- **No in-game run at `0b14f8a`.** The old e2e drove a *port-built*
  `horizon-client` and the content half through `--dev-mod content`; the SDK era
  builds the mod into the game through the launcher (`horizon-launcher`, not
  installed here, and no `0b14f8a` game binary on this box), so
  `cargo horizon-mod run` could not be exercised. The behaviour proof for the
  port is the retired bundle's e2e (below), whose *code* is unchanged apart from
  the five glue mappings tabulated above; the hook names and contracts are the
  ones the pin's own catalog documents. A re-run belongs to the wave's in-game
  pass, not to this migration.
- **`WorldOpenReady` is gone from `WorldPhase`.** Loading happens at
  `server_started`; a world that fails to start never loads, which is what
  `WorldOpenFailed` already cleared in the old design.
- **`potential_spawns`' `entries` list is unused.** The port cancels (which
  empties the list) exactly as before; it does not filter individual entries, so
  a datapack that lists a friendly entity under `monster` is still vetoed by the
  mega torch (the old category-level simplification, unchanged).
- **`uses.json` is new in the package** (generated by the builder: the API
  surface the package's hooks reach, with a hash per entry; `cargo horizon-mod
  fits` reads it). It is not source and is not edited by hand.
- **A custom level is now expressible.** The retired pin's `LevelDimension` was a
  closed three-variant enum, so the light registry could only ever name the
  Overworld, the Nether and the End. The SDK's `Dimension` has
  `Custom(LevelKey)`, and the port keys a light by `event.dimension.key().id()` /
  `level.dimension().id(host)`, so a data-pack dimension works without a code
  change.
- Everything in § "Gaps" above (spawners, phantoms, sieges, config radii, the
  Dread Lamp in-game phase, the feral flare lantern family) is unchanged by this
  migration.

### Changelog for the resubmission (verbatim)

> Supersedes #609, closed because Horizon retired `.hnmod` (horizon-rust/horizon#17992). Changes:
> flat SDK package with `api = "0.2"` and `[native]` pinned to `0b14f8a`; the five hooks rewritten
> as `impl mod_api::Hooks` methods against typed hosts/events (`potential_spawns`, `block_changed`,
> `server_started`, `world_lifecycle`, `level_tick_post`); the content half now ships inside the
> same `.hmod` (`assets/`/`data/`), so the embedded-content injection and the `[api]` shim are gone;
> `runtime.rs` and its 8 tests unchanged.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## 26.3 dialect sweep (2026-11-21) — carried recipes and loot tables, proven in game (0.2.1)

The shared checker `ports/tools/check_261_dialect.py` (generalised from `ports/modularrouters/tools/data_shape.py`
and `ports/createaddition/tools/data_shape.py`) found the 1.21.1 forms still in the package that had shipped
at **0.2.0**; `cargo horizon-mod check`, `fits` and every unit test had passed on them, and the content
was dead in game (a recipe returns nothing; a block drops empty).

| Family | Files | 1.21.1 form that shipped | 26.3 form |
|---|---|---|---|
| recipe ingredients | 2 (`megatorch`, `dreadlamp`): `{"item": …}` / `{"tag": …}` in `key` | `{"item": "…"}` / `{"tag": "…"}` | `"minecraft:…"` / `"#c:…"` |
| loot pools | 2 (`megatorch`, `dreadlamp`): `"conditions"` array | `"conditions": [ … ]`, `bonus_rolls`, `"rolls": 1.0` | one `"condition": {"type": "minecraft:…"}`, no `bonus_rolls`, `"rolls": 1` |

This is the port with a **pre-fix game leg**: `e2e-dialect-red.log` runs the same proof on 0.2.0 and fails both ways — `expected 1 torchmaster:megatorch, got None` (the grid held the exact ingredients) and `torchmaster:megatorch dropped 0 of torchmaster:megatorch` while the vanilla control dropped 1.

**Red, kept:** `ports/_shared/evidence/torchmaster/dialect-check-red.log` — the checker exits 1 on the pre-fix
package itself (`dialect-prefix-0.2.0.hmod`, 0.2.0, kept in the same folder), naming every file.
A reconstructed fixture carrying all three loot shapes plus a `requires_tool` block with no mineable tag is
red too (`../../morered/dialect-check-fixture-red.log`). The checker's `--selftest` fails when any shape is
accepted.

  `recipe megatorch.json: crafting_shaped -> {"count": 1, "item": "torchmaster:megatorch", "slot": 200}`; `the result reached the inventory (1 torchmaster:megatorch), the grid emptied, and minecraft:diamond was consumed`

  `the vanilla control dropped one, torchmaster:megatorch dropped 1 torchmaster:megatorch, and the cell is air`

The in-game leg is `tools/e2e-dialect.sh` (`ports/_shared/evidence/torchmaster/e2e-dialect.log`): `PASS` + `EXIT:0`,
and `SELFTEST=1` inverts the expectation and ends `FAIL` + `EXIT:1` (`e2e-dialect-selftest.log`).
`check-e2e-logs.py torchmaster --strict` exits 0.

**Ladder** (all in `build-slot.sh` leases, `CARGO_INCREMENTAL=0`, `BUILD_LOCAL=1`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` | **8 passed**, 0 failed (`dialect-test.log`) |
| package | `rm -f Cargo.lock && cargo horizon-mod build` (twice) | built against **0a875da** (re-pinned from 0b14f8a), second build `cmp`-identical (`dialect-build-1.log`, `dialect-build-2.log`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` | `torchmaster 0.2.1 (native-mod, format native-1/0a875da…/e59da90…, for 26.3)`, **22,418 B**, sha256 `0e5f301e8cd2…` (`dialect-check.log`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 0a875da` | `0a875da  made for`, exit 0 (`dialect-fits-0a875da.log`) |
| fits the previous build | `… --build 0b14f8a` | `fits`, exit 0 (`dialect-fits-0b14f8a.log`) |
| the gate | `python3 ports/tools/verify-sdk-package.py torchmaster` | **1/1** (`dialect-gate.log`) |

The **first** 0.2.1 package was 22,418 B, SHA-256 `0e5f301e8cd292e0e20402b6e99916207abe37473ce7a58fb625736fb2eb4066`; the
reviewer repair below replaced it with **22,772 B**, SHA-256
`3b9a1d5f46d1d790522b62ab528d763f7a23115e8ea802a91cf016b3d2665e86`, which is the delivered 0.2.1.

## Packaging repair (2026-11-21) — the launcher's `Cargo.lock` restored (PR #1536)

Reviewer, verbatim: *"Restore the launcher-generated `Cargo.lock`. The 0.2.1 package drops the
lockfile from 0.2.0 but still declares `log = "0.4"`, so a clean launcher build refuses it despite
green registry CI. Attach a receipt from the new archive after repackaging."*

**Why it happened.** The campaign's `rm -f Cargo.lock` rule (§0al of `HANDOVER.md`) exists because
`cargo test` leaves a *crate-wide* lock in the tree and the packer takes the directory listing, so it
rode into SDK-only packages by accident. torchmaster is not SDK-only: `Cargo.toml` declares
`log = "0.4"`, a registry crate the launcher resolves and compiles itself, and it reads the pins from
the package's lock. 0.2.0 happened to carry the 8,840 B crate-wide lock that `cargo test` had left;
the 0.2.1 dialect rebuild began with `rm -f Cargo.lock`, so the lock was absent. `check` and `fits`
cannot see this — they never compile — which is why registry CI was green.

**Red (a clean launcher build of the lock-less package).**
`ports/_shared/evidence/torchmaster/lock/native-build-no-lock.log`:

```
$ horizon-launcher native-build ports/torchmaster --instance e2e --trust-native-code
Using the mod tools for the Nov 20 update kept from an earlier build
Prebuilt game: only the mods compile (optimized)
Compiling the mods against the prebuilt game
error: /home/adlf/.cache/horizon-e2e/root/data/horizon-launcher/native/mods.incoming/torchmaster/Cargo.lock: No such file or directory (os error 2)
EXIT:1
```

The launcher does not generate a lock at build time; it copies the package's, so the missing file is
the whole failure — before a single crate compiles.

**Fix.** `horizon-launcher native-lock ports/torchmaster` (launcher 0.2.92, the release
`ports/tools/launcher-game.sh` verifies) writes the **registry-only** lock the launcher wants — not a
crate-wide one:

```
# This file is automatically @generated by Cargo.
version = 4

[[package]]
name = "log"
version = "0.4.35"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "5d15f86d12da44cd8d4ec3c73984537eb7f4cadcb9776a575a0a8a05ca11005c"

[[package]]
name = "torchmaster"
version = "0.2.1"
dependencies = [
 "log",
]
```

`ports/torchmaster/Cargo.lock` is now that 370 B file and is **tracked** (the `/Cargo.lock` line is
gone from `.gitignore`): `cargo horizon-mod build` does not regenerate it (measured — the lock was
byte-identical, sha `560b3910…`, before and after the package build), so a fresh checkout keeps it.

**The order matters: `cargo test` rewrites it.** A unit-test run resolves the crate's whole graph
(the SDK path crates included) and replaces the registry-only lock with the 8,840 B crate-wide form
(measured: sha `d9b43a1f…` after `cargo test --offline`, test exit 0). That form *also*
launcher-builds (0.2.0 shipped with it), but it is not the launcher's own lock, so the build order in
this port is **`cargo test` → `horizon-launcher native-lock` → `cargo horizon-mod build`**; the
rebuilt package is byte-identical to the delivered file when the lock is the launcher's.

**Green, from a clean cache.** The launcher's mod target dir was removed
(`…/prebuilt-build/0a875da91dbb-9d4b5b847642e8b1/target`, 34 MB) and the build was then run on the
**delivered archive**, extracted to `~/.cache/horizon-e2e/scratch/pkg-torchmaster-3b9a1d5f`
(`lock/native-build-from-delivered-archive.log`):

```
Compiling log v0.4.35
Compiling torchmaster v0.2.1 (…/stage-766e6955f386ac52/native-api/torchmaster)
Compiling horizon_patch v0.0.0 (…/stage-766e6955f386ac52)
 Finished `release` profile [optimized] target(s) in 7.92s
Mods compiled against the prebuilt game in 10.0 s
native-0a875da-07fc23425d50 built and selected for its instance.
EXIT:0
```

`log` — the crate the lock pins — is compiled *from scratch* in that run, then the mod and the patch;
only the prebuilt game (which no lock affects) was warm. That is the reviewer's "clean build".

**Ladder on the delivered bytes.**

| Step | Command | Result |
|---|---|---|
| package | `cargo horizon-mod build` (with the launcher lock present) | 22,772 B, lock survived byte-identical (`lock/package-build.log`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` | `torchmaster 0.2.1 (native-mod, format native-1/0a875da…/e59da90…, for 26.3)`, `22772 bytes, SHA-256 3b9a1d5f…` — exit 0 (`lock/lock-check.log`) |
| fits | `cargo horizon-mod fits torchmaster.hmod --build 0a875da` | `0a875da  made for`, exit 0 (`lock/lock-fits-0a875da.log`) |
| loads | `launcher-game.sh build torchmaster` + `tools/e2e-dialect.sh` in a slot | `PASS` + `EXIT:0`; the recipe crafts and the block drops its loot on the game built from this archive (`e2e-dialect.log`) |
| gate | `python3 ports/tools/verify-sdk-package.py torchmaster` | **0/1** — every line `ok` except `FAIL no packed Cargo.lock` (`lock/verify-sdk-package.log`) |

**The gate's one failure is a tool rule this package must not follow.** `verify-sdk-package.py:113`
asserts `"Cargo.lock" not in names` for every package with `src/`, the SDK-only rule. For torchmaster
it contradicts the reviewer: the lock is the deliverable, and a lock-less rebuild is exactly what the
launcher refused above. The port therefore keeps the lock and reports `0/1` with that single line
rather than dropping the fix; the checker needs an exemption for a package whose `Cargo.toml` declares
a registry dependency (orchestrator action, `ports/tools/` is not mine).

**Receipt, new archive.** `torchmaster.hmod` **22,772 B**, SHA-256
**`3b9a1d5f46d1d790522b62ab528d763f7a23115e8ea802a91cf016b3d2665e86`**, **28** entries, containing
`Cargo.lock` 370 B (`unzip -p … Cargo.lock | sha256sum` = `560b39101d3272031aaf8d97d2254b1a82520433fce6185532ce4cb5a4cebe49`).
The 0.2.0 lock that was dropped was 8,840 B; this one is the launcher's registry-only form, which is
what the reviewer asked to restore. Version stays **0.2.1**: the PR is a packaging repair of the
version under review, not a behaviour change, and its release asset must be re-uploaded from these
bytes.

Skills: superpowers/using-superpowers,systematic-debugging,test-driven-development,verification-before-completion; BeautifulRust/none (no Rust change)

## 0.2.2 (2026-11-23) — R9: the `log` dependency is gone, `/torchmaster` says what it said

Pin **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (mixins `e59da909…`), registry entry ours on
`main` (0.2.1, #1536 merged), so this is an **Update**.

**The rule (R9, read 2026-11-23).** `tools/native-subset/src/manifests.rs` in
`horizon-rust/horizon-mods` refuses a package whose `Cargo.toml` has any dependency other than
`horizon-mod-api = { path = ".horizon/sdk/api/crates/horizon-mod-api" }`, a build script, a
proc-macro, or a table other than `[package]`/`[dependencies]`/`[lib]`/`[lints]` ("no
`[workspace]`, even empty"); R10 then accepts a `Cargo.lock` only when it is the previous
release's, and an SDK-only package needs none. This port declared `log = "0.4"` for five
`log::info!`/`log::warn!` calls and packed the launcher's lock, so R9 refused it — every future
submission of the mod was blocked by it.

**The red, before the change** (`ports/_shared/evidence/torchmaster/r9/gate-before-0.2.1.log`):

```
  FAIL SDK-only dependencies (R9)  refused by R9: log — replace it, do not pack a lock
  FAIL no packed Cargo.lock  28 entries — strip it: R10 only accepts the previous release's lock, …
0/1 package(s) verified
```

**What replaced `log`, and why that choice.** The pin has **no stamped logging or tell hook a mod
may write to**: `ports/_shared/sdk/0a875da/surface.json` has no `log`/`tell` surface, and its only
console-related hook is `hook:console_line` (a notice that a console *line arrived*, server side,
counterpart "none (NeoForge has no log event; mods add a Log4j appender)"). So option (b): the
calls are **deleted**, and the same information is the mod's own command readout, which an operator
can ask for at any time instead of scraping a log:

| removed call | what an operator sees now |
|---|---|
| `block_changed` register / unregister (`lib.rs:91,106`) | `/torchmaster` count and `/torchmaster list` — the light is there or is not, read on demand |
| `server_started` "loaded N blocking lights" (`:125`) | `/torchmaster` after the world opens: `torchmaster: N blocking lights: …` |
| `read_lights` / `save` failures (`:212,222` and the two write/create failures) | the same line, suffixed `last problem: <what failed>` (stored in the registry's `Store::problem`) |

`register_commands` declares `/torchmaster` and `/torchmaster list` (level 0: reading a registry is
harmless and nothing here changes a light); `run_mod_command` answers through
`host.commands().feedback`. No other crate, no build script, no proc-macro.

**Dependencies and lock.** `Cargo.toml` now ends with `[dependencies]` and declares only the SDK
path dependency; `Cargo.lock` is deleted from the tree and never packed (`.gitignore` has
`/Cargo.lock` again, so a `cargo test` probe lock cannot be tracked). **The older "declare a
registry dependency and pack its lock" rule is dead for publishing** — it was this package's
0.2.1 packaging repair (see the section above), and R9/R10 now refuse exactly that shape. The
launcher build shows the lock is no longer needed at all:
`ports/_shared/evidence/torchmaster/r9/native-build-no-lock.log` — `native-build` compiles
torchmaster and `horizon_patch` from the lock-less package, `EXIT:0`, 3 s.

**TDD for the readout** (`src/runtime.rs`): three tests were written first and failed to compile
against the missing functions (`r9/unit-tdd-red.log`), then `count_line`, `light_lines` and
`LightKind::name`/`of_name` were added; `format_lights`/`parse_lights` now use the name pair. Tests
**8 → 11**, all green.

**Ladder** (slot leases, `BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` | **11 passed**, 0 failed (`r9/unit-tdd-red.log` red, `r9/test.log` and `sdk-test.log` green) |
| fmt + lints | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings (`r9/fmt.log`, `r9/clippy.log`) |
| package | `rm -f Cargo.lock && cargo horizon-mod build` | 0.2.2 hmod, no lock packed (`r9/build.log`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` | `torchmaster 0.2.2 (native-mod, format native-1/0a875da…/e59da90…, for 26.3)` (`r9/check.log`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 0a875da` | `0a875da  made for`, exit 0 (`r9/fits-0a875da.log`) |
| fits the previous build | `… --build 0b14f8a` | `fits`, exit 0 (`r9/fits-0b14f8a.log`) |
| launcher build | `launcher-game.sh build torchmaster` on the lock-less package | `native-0a875da-… built`, `EXIT:0` (`r9/native-build-no-lock.log`) |
| the gate | `python3 ports/tools/verify-sdk-package.py torchmaster` | **1/1** (`r9/gate-after.log`) |

**In game, on the delivered package** (`ports/_shared/evidence/torchmaster-e2e/`, the launcher
build named above; `tools/e2e.sh`):

```
PASS: control=3, torch=0, outside=4, after_break=4 monsters;
      lamp_control=1, lamp=0, lamp_outside=16 bats, lamp_box_monsters=70;
      drops torch=1 lamp=1 control=1; /torchmaster readouts matched at every phase
EXIT:0
```

- **Mega Torch**: a sealed dark sky box spawns 3 monsters with no light; with the torch placed
  **above the roof** (room block light `0`, so its *light* cannot explain the zero) **0** monsters
  in 400 ticks; a second box **160 blocks away** still spawns with the same torch placed (out of
  range vetoes nothing); breaking the torch brings 4 back.
- **Dread Lamp**: control 1 bat (the ambient family a sealed dark box can grow); with the lamp at
  the box centre **0 bats in 800 ticks**, while **70 monsters** keep spawning in the same box — the
  veto is friendly-only, in game; a box 160 blocks away still grows 16 bats with the lamp placed.
- **Readout**: `/torchmaster` reads `no blocking lights` fresh, `1 blocking light: 1 megatorch`
  placed (and the `list` line names `minecraft:overworld 2 201 0 megatorch`), `…: 1 dreadlamp`
  with the lamp, and `no blocking lights` after each break; `/torchmaster nonsense` answers nothing.
- **Drops**: survival breaks drop `torchmaster:megatorch` 1, `torchmaster:dreadlamp` 1, and the
  vanilla `minecraft:crafting_table` control 1 (`break` reply `drops`).
- **Control leg** (`CONTROL=1` on `CONTROL_GAME`, the same Nightly without the package):
  give 0→0, `setblock` leaves air, `/torchmaster` answers 0 lines → `FAIL` + `EXIT:1`.
- **Counterfactual** (`SELFTEST=1`): the mega-torch assertion inverted; the run saw 0 monsters in
  the vetoed box and exited `FAIL` + `EXIT:1`. `check-e2e-logs.py torchmaster-e2e --strict`:
  `logs=3 ok=3`.

**Two measured traps for the next harness:**

1. **A `ctl tp` into a chunk that is still loading drops the player through the floor.** The first
   drop phase teleported back to box A and `ctl break` answered *"block … is 18.1 blocks away, out
   of reach"* — the player had fallen through a floor that was not loaded yet (probe
   `~/.cache`-free, `/tmp/opencode/tm-break-probe2.sh`). The harness now builds each arena by
   teleporting to the column first, waiting, then filling, and runs the drop phase inside the box
   the player already stands in.
2. **The passive `creature` cap is zero in a small level**: `10 × spawnable_chunks / 289` with 22
   loaded chunks gives 0, so no cow/pig can spawn there even on lit grass (measured: 1200 ticks,
   none). `ambient` (bats, cap `15 × 22/289 = 1`) does spawn, and it is exactly the family the
   Dread Lamp vetoes, so the lamp leg uses bats.

**Both carried families, on the delivered bytes.** The dialect leg (`tools/e2e-dialect.sh`) now runs
one spec per family — `tools/dialect-proof.json` (megatorch) and
`tools/dialect-proof-dreadlamp.json` (dreadlamp, added here): each recipe crafts 1 of its block from
the grid and consumes an ingredient, each loot table drops 1 with a vanilla crafting table as the
control, `PASS` + `EXIT:0`; `SELFTEST=1` inverts both proofs and exits `FAIL` + `EXIT:1`. The
prover itself only handles one recipe/loot pair per run, hence two specs rather than a tool change.

**Coverage now closed** (the gap rows this slice settles): the Dread Lamp has an in-game phase, both
carried recipes and both loot tables are exercised on the delivered package, and the block drop is
asserted in survival with a vanilla control.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (no clone-to-satisfy-borrowck, named consts, `expect` with a reason, pure functions kept free of `mod_api`)

## 0.2.3 (2026-11-24) — the Feral Flare Lantern and its invisible light

Pin **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (mixins `e59da909…`), registry entry ours
on `main` (0.2.2 published), so this is an **Update** to **0.2.3**.

### What the artefact actually declares (read, not inferred)

Source: the upstream clone at `ports/_shared/upstream/torchmaster` commit
`a11226c866bf4e9f0695621db5971418dffe3014` (21.1.14, the installed version's tag), files
`common/src/main/java/net/xalcon/torchmaster/{ModRegistry,blocks/FeralFlareLanternBlock,
blocks/FeralFlareLanternBlockEntity,blocks/InvisibleLightBlock}.java` and
`neoforge/.../TorchmasterNeoforgeConfig.java`. The pack's installed jar is 21.1.9; the
21.1.10 line-of-sight/GUI addition is deliberately not carried (tier `logic`, no menu/GUI).

| Rule | Measured value | Source |
|---|---|---|
| lantern id | `torchmaster:feral_flare_lantern` | `ModRegistry.java:82` |
| invisible light id | `torchmaster:invisible_light` | `ModRegistry.java:100` |
| both blocks' light level | **15** (`.lightLevel(state -> 15)`) | `ModRegistry.java:87,102` |
| placement radius | **16** (`feralFlareRadius`, NeoForge default) | `TorchmasterNeoforgeConfig.java:99-102` |
| attempt cadence | every **5** ticks (`feralFlareTickRate`) | `:104-107` |
| minimum target light | **10** (`feralFlareMinLightLevel`) | `:109-112` |
| hard cap | **255** (`feralFlareLanternLightCountHardcap`) | `:114-120` |
| target cell | empty (`isEmptyBlock`) **and** block light `< 10`, in a loaded chunk | `FeralFlareLanternBlockEntity.java:99-118` |
| light lifetime | **until the lantern is removed/replaced** (`onRemove`/`destroy` → `removeChildLights`), not a timed expiry | `FeralFlareLanternBlock.java:82-97`, `…BlockEntity.java:177-188` |
| placement shape | `DirectionalBlock`, `facing` = clicked face's opposite, default `south`, centred 4×16×4 post, hardness 1.0, lantern sound | `FeralFlareLanternBlock.java:30-39,72-79`, `ModRegistry.java:82-88` |
| invisible light shape | `AirBlock`: no collision, replaceable, air, light 15 | `InvisibleLightBlock.java`, `ModRegistry.java:100-107` |

**Deviation — deterministic cell order.** Upstream picks a uniformly random cell of the
`2r × 2r × 2r` cube each attempt (`…BlockEntity.java:78-84`). The pin exposes no per-lantern
random stream at `level_tick_post`, and a random walk would not place a countable light in a
bounded in-game wait (the lantern's own light 15 excludes the first 15-block shell). The port
walks the same radius in a fixed nearest-first order (`runtime::flare_offsets`), keeping the
empty/dark/loaded checks, the 5-tick cadence and the cap. The first light lands six blocks from
the lantern (the nearest cell whose own light is below 10), inside the proof's count box.

**Upstream defect fixed.** The cap test is `childLights.size() > hardcap` (`:74`), which places a
256th light with a cap of 255. `runtime::should_place` uses `children < hardcap`, so 255 is the
real maximum; the red/green unit test pins it. A user would only notice at the cap, where
upstream's last write exceeds the configured safety limit the comment warns about.

### TDD and ladder

The five new tests were written first and failed to compile against the missing symbols
(`flare/unit-tdd-red.log`, 42 `E0425`/`E0433` errors); `flare/unit-tdd-green.log` then showed
**16 passed, 0 failed**. One honest mid-cycle red (`15 passed; 1 failed`) was a mistaken test
closure that used the absolute y coordinate as the radius; it was fixed in the test, not in the
engine. `flare/lint.log`: `cargo fmt --check` + `cargo clippy --all-targets -- -D warnings`
clean after replacing `ticks % rate == 0` with `is_multiple_of` on rustc 1.95.

The five hooks are unchanged in name; `block_changed` now also registers/removes lanterns and
queues their child lights, and `level_tick_post` calls a new private `Mod::tick_flares` before
the 100-tick prune. Writes use `LevelRef::set_block`/`remove_block` with `NEIGHBORS | CLIENTS`
and the pin's `BlockState` for `torchmaster:invisible_light`; both are stamped (`surface.json`
`method:LevelWriteHost::{set_block,remove_block}`, `handle:LevelRef::{set_block,remove_block}`).

Carry-over content: the block declarations (`end_rod` template for the directional lantern,
`structure_void` for the air-like light), the upstream 16×16 texture and models, the recipe in
26.3 dialect with its three `c` item tags declared locally, the self-drop loot table, the
`mineable/pickaxe` tag, lang and the creative tab. A third dialect spec
(`tools/dialect-proof-flare.json`) makes the existing `e2e-dialect.sh` prove the new recipe and
loot table alongside the two older ones.

### Coverage

| Family | State |
|---|---|
| Mega Torch spawn veto, Dread Lamp spawn veto, both recipes/loot/drops, `/torchmaster` readout | tested (the seven existing legs, re-run on 0.2.3) |
| Feral Flare Lantern places `invisible_light` in an empty dark cell within radius 16 | tested (`e2e.sh` phase E, `ctl blocks` count > 0) |
| Both blocks declare light 15 | tested (`ctl light` at the lantern > 0; content `light: 15` on both) |
| Breaking the lantern removes its child lights | tested (count returns to 0 after 20 ticks) |
| Stone in the same sealed box writes no light | tested (differential, phase E2) |
| Deterministic nearest-first placement, 5-tick cadence, 255 cap, child registry | tested (5 unit tests) |
| Frozen pearl, line-of-sight menu/GUI, volume renderer, spawner interactions | not ported (tier `logic`; no menu/renderer/entity surface carried) |
| Child-light persistence across a world restart | blocked(persistence): the block registry is rebuilt from `block_changed`, which does not fire for blocks loaded from disk; residual lights need a Frozen-Pearl-equivalent cleanup |

### Final measurements on the delivered bytes

`horizon-mod.toml`/`Cargo.toml` at **0.2.3**; `native-build` printed
`Compiling torchmaster (1 of 1)` and selected `native-0a875da-fa100b01b09e`
(`flare/native-build.log`). Delivered `torchmaster.hmod` **34,758 B**, SHA-256
**`51042af1bcf1d087f6c0b11b048502df53ea10a3ea70663e9c5941c17d3ce6d8`**, 40 entries,
no `Cargo.lock`; `check` names `0.2.3`, `0a875da  made for` and `0b14f8a  fits`
(`flare/build-check-fits.log`), and `verify-sdk-package.py torchmaster` is **1/1** with
`package matches the tree: every packed file is the tree's bytes`.

In game on that build (`ports/_shared/evidence/torchmaster-e2e/`):
`PASS: … flare=7 lights, after break 0, stone control 0 …` + `EXIT:0`;
`SELFTEST=flare` inverted the placed-lantern assertion, saw 7 lights and ended
`FAIL` + `EXIT:1`; the unmodded `CONTROL=1` leg and the original `SELFTEST=1` leg both redid
their `EXIT:1`; `check-e2e-logs.py torchmaster-e2e --strict` → `logs=4 ok=4`.
The dialect leg proved all **three** recipes and loot tables on the delivered archive
(megatorch, dreadlamp, flare), `PASS` + `EXIT:0`, with its `SELFTEST=1` `FAIL` + `EXIT:1`.

Harness note: `ctl light` prints the stored light as **hex** (`15` → `"f"`), so the flare
assertion parses `16#$value` before comparing; the first attempt failed on that formatting
only (`[: f: integer expected`), not on the mod.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Next slice

**Family:** the frozen pearl / residual-light cleanup (the remaining half of the flare family
that is still expressible at this tier).
**Gap line:** "The frozen pearl, the line-of-sight menu/GUI, the volume renderer and the
feral-lantern spawner interactions are still not carried" (§0.2.3 above) and the
`blocked(persistence)` row in the coverage table.
**Tier fit:** `logic` — a right-clickable item that scans loaded blocks for
`torchmaster:invisible_light` and removes them, with a durability component; no GUI, renderer
or entity work. The pin stamps `LevelRef::remove_block` and the item-use hooks.
**In-game assertion:** place a lantern, let it write lights, break it with a residual light left
in place (or load a world with one), then right-click a frozen pearl at that cell; `ctl blocks
-8 200 -8 8 205 8 | jq -r '.counts["torchmaster:invisible_light"]'` must go from `> 0` to `0`,
while the same pearl used on a vanilla-lit cell changes no count and does not lose a charge.
`SELFTEST=pearl` inverts the removal assertion and ends `EXIT:1`.

## 0.2.4 (2026-11-24) — the Frozen Pearl and the residual-light cleanup

Pin **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (mixins `e59da909…`), registry entry ours on
`main`, so this is an **Update** to **0.2.4** (0.2.3 on PR #1807).

### What the artefact actually declares (read, not inferred)

Source: the upstream clone at `ports/_shared/upstream/torchmaster` commit
`a11226c866bf4e9f0695621db5971418dffe3014` (21.1.14, the installed version's tag), files
`common/.../items/FrozenPearlItem.java`, `ModRegistry.java` and
`neoforge/.../TorchmasterNeoforgeConfig.java` (the same clone 0.2.3 read).

| Rule | Measured value | Source |
|---|---|---|
| item id | `torchmaster:frozen_pearl` | `ModRegistry.java:97` (registered as a plain `Item`, added to the creative tab at `:98`) |
| range | three nested `-15..=15` loops around **`player.blockPosition()`** → a **31×31×31** cube, not the lantern's radius and not a clicked block | `FrozenPearlItem.java:35-44` |
| removal rule | every cell whose block is `ModRegistry.blockInvisibleLight` (`torchmaster:invisible_light`) is removed with `level.removeBlock(checkPos, false)`; no owner filter, no neighbour updates; the loop stops when the stack empties | `FrozenPearlItem.java:44-51` |
| durability cost | `frozenPearlDurability` default **1024**, one charge per removed light, `0` disables | `TorchmasterNeoforgeConfig.java:122-125` |
| recipe | shaped `I/E/I` cross, `E` = ender pearl, `I` = ice or packed ice | `data/torchmaster/recipe/frozen_pearl.json`, converted to 26.3 bare-id dialect |
| sound | `LAVA_EXTINGUISH` at the player | `FrozenPearlItem.java:37` — not carried (no sound hook in this tier) |

**Upstream defect fixed.** The config declares `frozenPearlDurability` (default 1024, "each removed
light will remove one charge"), but `FrozenPearlItem` is built with a bare `new Item.Properties()`
and never calls `hurtAndBreak`/`damage`: in the shipped jar the pearl is **unbreakable** and the
config option does nothing. Following the campaign's defect rule, the port implements the stated
behaviour: the item declares `minecraft:max_damage = 1024` and each removed light costs one charge;
at zero charges the pearl leaves the hand, which is where upstream's `isEmpty()` early return was
aimed. A user notices the pearl wearing out after 1024 removed lights instead of never wearing out.
The in-game charge assertion (`0 -> 3`, and unchanged on a vanilla-lit cell) fails if this is
reproduced.

**Deviation — deterministic fixture.** Upstream's loop is deterministic already (a fixed cube);
the harness writes the residual lights with `/setblock` in a loaded arena rather than relying on a
lantern leaving them behind, because the lantern removes its children on break and child lights are
not persisted (`block_changed` only fires for loaded blocks). That is exactly the `blocked(persistence)`
case the pearl exists to clean up.

### TDD and ladder

Four pure tests were written first and failed to compile against the missing symbols
(`pearl/unit-tdd-red.log`, **22 `E0425`** errors), then `pearl/unit-tdd-green.log` showed **20
passed, 0 failed** (16 → 20). `pearl/lint.log`: `cargo fmt --check` + `cargo clippy --all-targets
-- -D warnings` clean. The glue is one `ItemPart` (`use_item`) attached in `Hooks::register` with
`r.item_part(r.item_key(FROZEN_PEARL), PearlPart)`; wear is written with `LivingRef::set_equipment`,
because `LivingRef::hurt_and_break` returns `None` for this acting player at the use-item site
(measured with a temporary diagnostic readout, since removed).

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` | **20 passed**, 0 failed (`pearl/unit-tdd-green.log`, regenerated `sdk-test.log`) |
| fmt + lints | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings (`pearl/lint.log`) |
| package | `rm -f Cargo.lock && cargo horizon-mod build` | 0.2.4 `.hmod`, no `Cargo.lock` packed (`pearl/build.log`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` | `torchmaster 0.2.4 (native-mod, format native-1/0a875da…/e59da90…, for 26.3)`, **40,999 B** (`pearl/build-check-fits.log`) |
| fits the pin | `… --build 0a875da` | `0a875da  made for`, exit 0 |
| fits the previous build | `… --build 0b14f8a` | `fits`, exit 0 |
| launcher | `launcher-game.sh build torchmaster` (stale `native-*` tag removed first) | `Compiling torchmaster (1 of 1)`, `native-0a875da-70be8adea14d`, `EXIT:0` (`pearl/native-build.log`) |
| the gate | `python3 ports/tools/verify-sdk-package.py torchmaster` | **1/1**, including `package matches the tree` |

### In game on the delivered bytes

`ports/_shared/evidence/torchmaster-e2e/` (`tools/e2e.sh`, phase F added):

```
PASS: control=12, torch=0, outside=2, after_break=4 monsters;
      lamp_control=4, lamp=0, lamp_outside=1 bats, lamp_box_monsters=70;
      drops torch=1 lamp=1 control=1; flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      /torchmaster readouts matched at every phase
EXIT:0
```

- **Pearl:** a 31-block cube centred on the player removed 3 residual `invisible_light` cells and
  spent exactly 3 of 1024 charges (`ctl state .held` `damage: 0 -> 3`, `max_damage: 1024`).
- **Differential:** two residual lights left in box A while the player uses the pearl beside a
  vanilla torch in box B, 160 blocks away: count `2 -> 2`, damage `3 -> 3`. The pearl neither
  reaches out of range nor spends a charge when nothing was removed.
- **Counterfactual:** `SELFTEST=pearl` inverted the removal assertion, saw 0 lights and ended
  `FAIL` + `EXIT:1`; `SELFTEST=1` and `SELFTEST=flare` still end `EXIT:1`; the unmodded
  `CONTROL=1` leg still ends `EXIT:1`. `check-e2e-logs.py torchmaster-e2e --strict` → `logs=5 ok=5`.
- **Carrying families stay green:** the mega torch, dread lamp, flare, both drop legs and all
  `/torchmaster` readouts re-ran on the delivered bytes; `tools/e2e-dialect.sh` now proves **four**
  recipes (megatorch, dreadlamp, flare, pearl) and the three block loot tables, `PASS` + `EXIT:0`,
  with `SELFTEST=1` `FAIL` + `EXIT:1`. `check-e2e-logs.py torchmaster --strict` → `logs=7 ok=7`.

### Coverage

| Family | State |
|---|---|
| Frozen Pearl clears residual `invisible_light` in the player's cube, one charge per light | tested (e2e phase F, count `> 0 -> 0`, damage `0 -> 3`) |
| Pearl used where no residual light is in range loses no charge | tested (vanilla-cell differential, phase F) |
| Pearl recipe in 26.3 dialect | tested (`dialect-proof-pearl.json`, `e2e-dialect.sh`) |
| Durability 1024 / one charge per light / 0 disables | tested (3 unit tests + in-game charge read) |
| Child-light registry across a world restart | still not automatic; the residual blocks are now cleanable with the pearl (`blocked(persistence)` row closed by the cleanup, not by persistence) |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer, spawner interactions | not ported (tier `logic`; no sound/menu/renderer/entity surface carried) |

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (named consts, `expect` with a reason, pure functions free of `mod_api`, `Clone` only for the part's stack copy)

## 0.2.5 (2026-11-24) — the feral lantern's light quietens a mob spawner

Pin **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (mixins `e59da909…`), registry entry ours on
`main`, so this is an **Update** to **0.2.5** (0.2.4 staged on PR #1807).

**The gate (passes; not `blocked`).** The pin stamps a spawner hook capable of the suppression:
`hook:finalize_spawn` (`surface.json` hash `fde4a850…`, v1, `contract: cancel`,
`cancellable: true`, `host: read`) reaches the `Hooks` trait as
`fn finalize_spawn(&self, host: &dyn Host, event: &mut FinalizeSpawnEvent<'_>) -> Flow`
(`HookId::FinalizeSpawn => "finalize_spawn"`; dispatch `receiver.finalize_spawn(&host, &mut p1)`).
`FinalizeSpawnEvent` carries `reason: SpawnReason` (`Spawner`/`TrialSpawner`) and
`spawn_cancelled: bool` ("no mob is added"), and `SpawnSource::Block(BlockPos)` names the spawner.
The light read is stamped too: `EntitiesHost::level(&str) -> Option<LevelRef>` and
`LevelRef::brightness(host, LightLayer::Block, [i32;3]) -> Option<i32>` (0..=15). No hook was
invented and no spawner readout was faked. Evidence: `spawner/build-check-fits.log`,
`spawner/native-build.log`. The older note "block spawners too has no hook at the pin" was
measured at a retired pin; it is superseded by this one.

**What the artefact declares.** Read from the upstream clone at
`ports/_shared/upstream/torchmaster` commit `a11226c866bf4e9f0695621db5971418dffe3014`, files
`blocks/FeralFlareLanternBlockEntity.java:99-118`, `ModRegistry.java:82-107` and
`neoforge/.../TorchmasterNeoforgeConfig.java:99-120`: the lantern writes `invisible_light`
(light **15**) into empty cells whose block light is below **10**, within radius **16**, every
**5** ticks, capped at **255**. It has no spawner code of its own — `TorchmasterEventHandler.java:35`
lists `SPAWNER` as a spawn reason the `blockOnlyNaturalSpawns` default leaves alone. The
interaction is therefore the light itself, and the port expresses it against vanilla's limit:
`DimensionSettings.monster_spawn_light_level` (default 7), `SPAWNER_LIGHT_LIMIT = 7`,
`spawner_light_suppresses(light) = light > 7`. The hook reads the light at the cell the spawn
would occupy; the SDK's `SpawnSource` variant whose name collides with the SDK's non-constructible
`type:Block` is deliberately not named, because `uses.json` then records `handle:Block::new` and
`fits --build 0b14f8a` false-fails (the same class recorded by framedblocks, mekanismcovers and
rftoolsutility).

**Red, before the glue** (`spawner/unit-tdd-red.log`): eight `E0425: cannot find function
spawner_light_suppresses in this scope` errors, `cargo test` exit 101. `spawner/unit-tdd-green.log`
then showed **21 passed, 0 failed** (20 → 21). `spawner/lint.log`: `cargo fmt --check` +
`cargo clippy --all-targets -- -D warnings` clean, 0 warnings.

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` | **21 passed**, 0 failed (`spawner/unit-tdd-green.log`, regenerated `sdk-test.log`) |
| fmt + lints | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings (`spawner/lint.log`) |
| package | `rm -f Cargo.lock && cargo horizon-mod build` | 0.2.5 `.hmod`, no lock packed (`spawner/ladder.log`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` | `torchmaster 0.2.5 (native-mod, format native-1/0a875da…/e59da90…, for 26.3)`, 43,053 B |
| fits the pin | `… --build 0a875da` | `0a875da  made for`, exit 0 |
| fits the previous build | `… --build 0b14f8a` | `fits`, exit 0 — both in `spawner/build-check-fits.log` |
| launcher | `launcher-game.sh build torchmaster` | `Compiling torchmaster (1 of 1)`, `native-0a875da-8cdcea15ae53`, `EXIT:0` (`spawner/native-build.log`) |
| the gate | `python3 ports/tools/verify-sdk-package.py torchmaster` | **1/1**, `package matches the tree: every packed file is the tree's bytes` |

**In game on the delivered bytes** (`ports/_shared/evidence/torchmaster-e2e/`, phase G added to
`tools/e2e.sh`):

```
PASS: control=3, torch=0, outside=3, after_break=4 monsters;
      lamp_control=4, lamp=0, lamp_outside=4 bats, lamp_box_monsters=69;
      drops torch=1 lamp=1 control=1; flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 4 -> 0 zombies beside a lit lantern; /torchmaster readouts matched at every phase
EXIT:0
```

- **Spawner:** a zombie spawner in a sealed dark box grew **4** zombies in 400 ticks; with a lit
  feral lantern two blocks away the type-filtered `ctl entities 16 minecraft:zombie` count was
  **0** after another 400 ticks. The assertion parses the entity list, never the absence of an
  error. The arena is rebuilt and the player stands on the loaded floor before `/setblock`
  (an unloaded chunk answers "That position is not loaded"; a survival `tp` into one drops the
  player). `ctl inventory` slots are 0-based while `ctl select` takes 1–9 — unchanged from 0.2.4.
- **Counterfactual:** `SELFTEST=spawner` inverted the assertion (`spawner/spawner/e2e-selftest-spawner.log`,
  kept in a subfolder so the strict checks keep their counts) and ended `FAIL` + `EXIT:1` (the
  count went 2 → 1, i.e. the lantern really quietened it). The unmodded `CONTROL=1`, original
  `SELFTEST=1`, `SELFTEST=flare` and `SELFTEST=pearl` legs all redid their `EXIT:1`.
  `check-e2e-logs.py torchmaster-e2e --strict` → `logs=5 ok=5`, `torchmaster --strict` → `logs=7 ok=7`.
- **Carrying families stay green:** the dialect leg proved all four recipes and three loot tables
  on the delivered archive (`PASS` + `EXIT:0`, `SELFTEST=1` `FAIL` + `EXIT:1`).

**Coverage:** the feral-lantern spawner-interaction row moves from "not ported" to tested
(e2e phase G + one unit test). Frozen Pearl sound, the line-of-sight menu/GUI and the volume
renderer remain not ported (tier `logic`; no sound/menu/renderer surface carried).

Delivered `torchmaster.hmod` **43,053 B**, SHA-256
**`bf05ad2348e0eb85300fdf6c81dd4d98003bdbb30e69369aee79e3574de49aa8`**, 44 entries, no `Cargo.lock`.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (named const, pure rule free of `mod_api`, no clone-to-satisfy-borrowck, `expect` with a reason)

## Next slice

**Family:** the phantom spawn veto (the other spawn family the artefact vetoes and the pin stamps).
**Gap line:** "Phantoms and village sieges. Upstream also vetoes phantom spawns
(`PlayerSpawnPhantomsEvent`) … both are slice 2" (§Gaps above).
**Tier fit:** `logic` — `hook:player_spawn_phantoms` is stamped at this pin and a mega torch in
range can force the veto; no GUI or renderer. Village sieges (`hook:village_siege`) are the
companion family for the same gate.
**In-game assertion:** with a mega torch placed within 64 blocks of an insomniac player in a
sealed sky box, `ctl entities 16 minecraft:phantom` must be lower than in the same world with the
torch broken; parse the type-filtered count, and `SELFTEST=phantom` must invert it and end
`EXIT:1`.

## 0.2.6 (2026-11-24) — the phantom spawn veto

Pin **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (mixins `e59da909…`), registry entry ours on
`main` (0.2.5 staged on PR #1807), so this is an **Update** to **0.2.6**. Class `content`, tier
`logic`; the logic+machines shape is unchanged: one pure rule in `runtime.rs`, one `Hooks` method in
`src/lib.rs`, no renderer and no new crate. R9 holds: only the `horizon-mod-api` path dep, no
`[workspace]`, no packed `Cargo.lock`.

### The hook stamp (read, not assumed)

`ports/_shared/sdk/0a875da/surface.json`:

| Fact | Measured value |
|---|---|
| hook | `hook:player_spawn_phantoms`, hash `44fc0a861d57887929880e9f81c74f53`, **v1**, side server, `contract: replace`, `cancellable: false` |
| engine target | `horizon_client::game::native_hooks::player_spawn_phantoms::Game<'_>::native_player_spawn_phantoms` |
| event fields | `player: u128`, `name: &str`, `pos: [i32;3]` (the player's block position), `phantoms: &mut Option<i32>` |
| method | `fn player_spawn_phantoms(&self, host: &mut dyn ServerHost, event: &mut PlayerSpawnPhantomsEvent<'_>) -> Option<PhantomSpawnResult>` |
| the veto channel | `PhantomSpawnResult` is `#[non_exhaustive]` with `Allow`/`Default`/`Deny`; the dispatch returns the **first mod's `Some(..)`** and writes it to the game's result, so `Some(Deny)` is the stop, and `None` leaves vanilla's draw order untouched (`mod_api_generated.rs:17048-17049`) |

No hook was invented and no cancel flag faked. The 0.2.5 `Block`-variant trap is avoided: the only
SDK type named in the new code is the stamped `PhantomSpawnResult`, so `uses.json` gains no
false-failing `handle:Block::new`, and both `fits` lines are green.

### What the artefact declares (read, not inferred)

Source: the upstream clone at `ports/_shared/upstream/torchmaster` commit
`a11226c866bf4e9f0695621db5971418dffe3014` (21.1.14, the installed version's tag), files
`common/src/main/java/net/xalcon/torchmaster/events/TorchmasterEventHandler.java:106-129` and
`neoforge/src/main/java/net/xalcon/torchmaster/NeoforgeEventHandler.java:63-83`, plus
`TorchmasterNeoforgeConfig.java:67-70` for the radius.

| Rule | Measured value | Source |
|---|---|---|
| the veto | `shouldBlockEntityType(EntityType.PHANTOM, level, player.position(), MobSpawnType.NATURAL)` → `EventResult.DENY` | `TorchmasterEventHandler.java:117-128` |
| radius | the Mega Torch's `megaTorchRadius`, default **64** — the same cube as the natural-spawn veto, not a separate phantom setting | `TorchmasterNeoforgeConfig.java:67-70` |
| category | a phantom is a `monster`, so only the Mega Torch's list matches; the Dread Lamp's friendly list does not | `VanillaCompat.registerTorchEntities` / `MegatorchEntityBlockingLight.java:27-33` |
| defaults kept | `blockOnlyNaturalSpawns` and `aggressiveSpawnChecks` are consulted, but with no other mod present the event begins as `DEFAULT`, so this port only ever returns `Deny` or nothing | `TorchmasterEventHandler.java:111-113` |

The port expresses this as `runtime::phantom_veto(dimension, pos, lights)` =
`blocks(dimension, "monster", pos, lights, PHANTOM_RADIUS)` with `PHANTOM_RADIUS = RADIUS = 64`.
The dimension comes from the event's player UUID through `host.player(uuid)` and the player's own
level handle, so a light in another dimension cannot veto.

### TDD and ladder

The three pure tests were written first and failed to compile against the missing symbols
(`phantom/unit-tdd-red.log`: **6 `E0425`**, `cargo test` exit 101 — one `PHANTOM_RADIUS` and five
`phantom_veto`). `phantom/unit-tdd-green.log` then showed **24 passed, 0 failed** (21 → 24).
`phantom/lint.log`: `cargo fmt --check` + `cargo clippy --all-targets -- -D warnings` clean after
matching rustfmt's single-line `assert!` form; 0 warnings.

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` | **24 passed**, 0 failed (`phantom/unit-tdd-green.log`, `sdk-test.log` regenerated after the final build) |
| fmt + lints | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings (`phantom/lint.log`) |
| package | `rm -f Cargo.lock && cargo horizon-mod build` | 0.2.6 `.hmod`, no lock packed (`phantom/build.log`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` | `torchmaster 0.2.6 (native-mod, format native-1/0a875da…/e59da90…, for 26.3)`, **44,630 B** (`phantom/build-check-fits.log`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 0a875da` | `0a875da  made for`, exit 0 |
| fits the previous build | `… --build 0b14f8a` | `fits`, exit 0 — both in `phantom/build-check-fits.log` |
| launcher | `launcher-game.sh build torchmaster` | `Compiling torchmaster (1 of 1)`, `native-0a875da-af66071706cb`, `EXIT:0` (`phantom/native-build.log`) |
| gate | `python3 ports/tools/verify-sdk-package.py torchmaster` | **1/1**, including `package matches the tree` (`phantom/gate.log`) |

### In game on the delivered bytes

`ports/_shared/evidence/torchmaster-e2e/` (`tools/e2e.sh`, phase H added):

```
PASS: control=4, torch=0, outside=4, after_break=4 monsters; lamp_control=6, lamp=0,
      lamp_outside=8 bats, lamp_box_monsters=72; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 2 -> 0 zombies beside a lit lantern;
      phantom 4 -> 0 near an insomniac player; /torchmaster readouts matched at every phase
EXIT:0
```

- **Phantom:** the world is opened once, closed, then every player stats file it wrote is given
  `minecraft:custom` → `minecraft:time_since_rest = 1000000`; the game grows that stat one tick at
  a time and refuses a phantom until 72000, so the fixture makes the proof deterministic instead
  of waiting an hour. An **open-sky** platform is required (the sealed boxes veto by light/sky),
  set to night with `ctl time 18000` (13000 is not dark enough for `sky_darken >= 5`), hard
  difficulty and `spawn_phantoms`/`spawn_monsters`/`doMobSpawning` on. With no light, an insomniac
  player grew **4** phantoms in 2300 ticks; after a Mega Torch was placed 10 blocks away (within
  the artefact's 64) and the phantoms were killed, **0** appeared in two full spawner windows
  (5200 ticks). The assertion parses the *type-filtered* `ctl entities 48 minecraft:phantom`
  count with `health > 0` (a phantom spawns 20..34 blocks up, so a 16-block search would miss it
  before it dives), never the absence of an error.
- **Counterfactual:** `SELFTEST=phantom` inverted the H2 assertion, saw 0 phantoms and ended
  `FAIL` + `EXIT:1` (`e2e-selftest-phantom.log`) — the `4 -> 0` is not a vacuous zero. The
  unmodded `CONTROL=1` leg and the original `SELFTEST=1`, `SELFTEST=flare`, `SELFTEST=pearl` and
  `SELFTEST=spawner` legs were all re-run on this build and each ends `EXIT:1`.
  `check-e2e-logs.py torchmaster-e2e --strict` → `logs=7 ok=7`; `torchmaster --strict` → `logs=7 ok=7`.
- **Carrying families stay green:** the spawner, pearl, flare, both spawn-veto blocks, both drops
  and every `/torchmaster` readout re-ran on the delivered bytes.

**Two harness traps cost runs and are recorded here.** (1) Horizon roots worlds at
`<cwd>/saves/<folder>` (`game/world_loading.rs:419`), so a stats file written at `<cwd>/<folder>`
is never read. (2) The launcher names the owner `PlayerNNNNN`, so their UUID is *not*
`offline_uuid("Player")`; the fixture must be written to every UUID the world has player data for.
The focused probe that isolated both is `ports/_shared/evidence/torchmaster/phantom/probe-phantom.{sh,log}`.

Delivered `torchmaster.hmod` **44,630 B**, SHA-256
**`89fe9162ee4d00238dad2745729cbf0f0a0b21dc696742219a832191312b3b19`**, 44 entries, no `Cargo.lock`.

### Coverage

| Family | State |
|---|---|
| Phantom spawn veto: a Mega Torch in the player's cube stops phantoms near an insomniac player | tested (e2e phase H, type-filtered count `4 -> 0`, `SELFTEST=phantom` `EXIT:1`) |
| The veto is category- and dimension-specific (a Dread Lamp never vetoes, a torch elsewhere never vetoes) | tested (2 pure unit tests) |
| Mega Torch / Dread Lamp natural-spawn veto, both recipes and loot tables, drops, `/torchmaster` readout, flare light, pearl cleanup, spawner quietening | tested (the seven carried legs, re-run green on 0.2.6) |
| Village sieges (`VillageSiegeEvent`) | not ported (companion family; not bundled into this slice) |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (named consts, pure rule free of `mod_api`, `expect` with a reason, rustfmt single-line assertions, no clone-to-satisfy-borrowck)

## Next slice

**Family:** village-siege veto, the companion spawn family the artefact declares and the pin stamps
alongside the phantom hook.
**Gap line:** "Phantoms and village sieges. Upstream also vetoes phantom spawns
(`PlayerSpawnPhantomsEvent`) … both are slice 2" (§Gaps above); phantoms closed in 0.2.6, sieges
remain.
**Tier fit:** `logic` — `hook:village_siege` (API 389) is stamped at this pin, and
`TorchmasterEventHandler.onVillageSiege` uses `shouldBlockVillageZombieRaid(pos)` with the same
registry; no GUI or renderer. Read the event's stamped fields and the artefact's siege rule first —
do not assume it reuses the phantom gate, because upstream's `blockVillageSieges` default and the
siege's own radius may differ.
**In-game assertion:** with a Mega Torch in range of a village centre, trigger a siege in a sealed
sky box and assert the type-filtered `ctl entities 16 minecraft:zombie` count is lower than with
the torch broken; parse the count, never an absence of error, and make `SELFTEST=siege` invert it
and end `EXIT:1`.

## 0.2.7 (2026-11-24) — the village-siege veto

Pin **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (mixins `e59da909…`), registry entry ours on
`main` (0.2.6 staged on PR #1807), so this is an **Update** to **0.2.7**. Class `content`, tier
`logic`; the logic+machines shape is unchanged: one pure rule in `runtime.rs`, one `Hooks` method in
`src/lib.rs`, no renderer and no new crate. R9 holds: only the `horizon-mod-api` path dep, no
`[workspace]`, no packed `Cargo.lock`.

### The hook stamp (read, not assumed)

`ports/_shared/sdk/0a875da/surface.json`:

| Fact | Measured value |
|---|---|
| hook | `hook:village_siege`, hash `236965df1ff213c3cffe0b2b87f30181`, **v1**, side server, `contract: cancel`, `cancellable: true` |
| engine target | `horizon_client::game::native_hooks::native_village_siege::Game<'_>::native_village_siege` |
| event fields | `dimension: &str`, `player: u128`, `attempted_pos: [f64; 3]` (the spawn position the siege found), `cancelled: bool` |
| method | `fn village_siege(&self, host: &mut dyn ServerHost, event: &mut VillageSiegeEvent<'_>) -> Flow` |
| the veto channel | `Flow::Cancel` sets `cancelled`; the game calls this once at `tryToSetupSiege`, before any zombie is spawned, and abandons the raid when cancelled (pin `game/raids.rs:1367-1411`) |

No hook was invented and no cancel flag faked. Only the stamped `VillageSiegeEvent` is named in the
new code; `uses.json` gains no false-failing `handle:Block::new`, and both `fits` lines are green.

### What the artefact declares (read, not inferred)

Source: the upstream clone at `ports/_shared/upstream/torchmaster` commit
`a11226c866bf4e9f0695621db5971418dffe3014` (21.1.14, the installed version's tag), files
`common/.../events/TorchmasterEventHandler.java:131-149`,
`logic/entityblocking/megatorch/MegatorchEntityBlockingLight.java:35-38`,
`logic/entityblocking/dreadlamp/DreadLampEntityBlockingLight.java:35-39`,
`logic/entityblocking/FilteredLightManager.java:36-47` and
`neoforge/.../TorchmasterNeoforgeConfig.java:62-70`.

| Rule | Measured value | Source |
|---|---|---|
| the gate | `blockVillageSieges` default **true**; port is config-free, so always on | `TorchmasterNeoforgeConfig.java:62-65` |
| the veto | `shouldBlockVillageZombieRaid(attemptedSpawnPos)` → `EventResult.DENY` | `TorchmasterEventHandler.java:131-149` |
| registry | OR over every registered light's `shouldBlockVillageZombieRaid(pos)` | `FilteredLightManager.java:36-47` |
| Mega Torch | cubic `IDistanceLogic.Cubic.isPositionInRange` with `megaTorchRadius` (default **64**), **no** entity-type filter — a siege is by definition a zombie raid | `MegatorchEntityBlockingLight.java:35-38` |
| Dread Lamp | **always false** — a lamp never vetoes a siege, even though it shares the registry | `DreadLampEntityBlockingLight.java:35-39` |
| defaults kept | `aggressiveSpawnChecks` consulted, but with no other mod present the event starts `DEFAULT`, so this port only ever cancels or does nothing | `TorchmasterEventHandler.java:136` |

This is the companion to the phantom gate but not a copy of it: the phantom path calls
`shouldBlockEntityType(PHANTOM, …, NATURAL)`, which does consult the entity filter; the siege path
does not. The port expresses it as `runtime::siege_veto(dimension, pos, lights)` — any **Mega Torch**
in the same dimension within `SIEGE_RADIUS = RADIUS = 64` (the artefact's `megaTorchRadius`), and
never a Dread Lamp.

### TDD and ladder

The three pure tests were written first and failed to compile against the missing symbols
(`siege/unit-tdd-red.log`: **6 `E0425`**, `cargo test` exit 101 — one `SIEGE_RADIUS` and five
`siege_veto`). `siege/unit-tdd-green.log` then showed **27 passed, 0 failed** (24 → 27).
`siege/lint.log`: `cargo fmt --check` + `cargo clippy --all-targets -- -D warnings` clean, 0 warnings.

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` | **27 passed**, 0 failed (`sdk-test.log` regenerated after the final build) |
| fmt + lints | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings (`siege/lint.log`) |
| package | `cargo horizon-mod build` | 0.2.7 `.hmod`, no lock packed (`siege/final-build.log`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` | `torchmaster 0.2.7 (native-mod, format native-1/0a875da…/e59da90…, for 26.3)`, **45,716 B** (`siege/final-check-fits.log`) |
| fits the pin | `… --build 0a875da` | `0a875da  made for`, exit 0 |
| fits the previous build | `… --build 0b14f8a` | `fits`, exit 0 — both in `siege/final-check-fits.log` |
| launcher | `launcher-game.sh build torchmaster` (stale `native-*` tags removed first) | `Compiling torchmaster (1 of 1)`, `native-0a875da-dd00bc8f3a40`, `EXIT:0` (`siege/native-build.log`) |
| gate | `python3 ports/tools/verify-sdk-package.py torchmaster` | **1/1**, including `package matches the tree` (`siege/gate.log`) |

### In game on the delivered bytes

`ports/_shared/evidence/torchmaster-e2e/` (`tools/e2e.sh`, phase I added):

```
PASS: control=2, torch=0, outside=1, after_break=4 monsters; lamp_control=2, lamp=0,
      lamp_outside=6 bats, lamp_box_monsters=70; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 6 -> 0 zombies beside a lit lantern;
      phantom 1 -> 0 near an insomniac player;
      siege 3 -> 0 zombies in the village; /torchmaster readouts matched at every phase
EXIT:0
```

- **Village siege:** the arena is an **open-sky** platform at x=640 (floor y=200, walls to y=208,
  **no roof** — a roof would make `sky_darken < 4` and the siege tick returns before any attempt),
  with a row of five bells and five summoned villagers across x=608..672 so both the player's
  section and the 24–40-block-away siege spawn cells count as "in a village". Difficulty hard,
  `spawn_mobs`/`spawn_monsters` on, clock frozen at midnight (`ctl time 18000`). Villagers claim
  the bells as meeting points (900 ticks), then the control window kills every zombie, drops the
  clock to noon and back (which clears the siege's once-per-night `set_up` state), and reads the
  **type-filtered** `ctl entities 16 minecraft:zombie` count every 100 ticks for up to three
  900-tick windows. The control grew **3** zombies in 500 ticks; after a Mega Torch was placed 4
  blocks from the village centre (within the artefact's 64 of every attempted spawn), the same
  window grew **0** in 1800 ticks. The `/torchmaster` readout confirms the torch is registered in
  the siege phase.
- **Counterfactual:** `SELFTEST=siege` inverted I2, saw 0 zombies against a control of 1 and ended
  `FAIL` + `EXIT:1` (`torchmaster-e2e/siege/e2e-selftest-siege.log`, kept in a subfolder so the
  strict checks keep their 7/7 counts). The unmodded `CONTROL=1` leg and the original `SELFTEST=1`,
  `SELFTEST=flare`, `SELFTEST=pearl`, `SELFTEST=phantom` and `SELFTEST=spawner` legs were all re-run
  on this build and each ends `EXIT:1`. `check-e2e-logs.py torchmaster-e2e --strict` → `logs=7 ok=7`.
- **Carrying families stay green:** the spawner, phantom, pearl, flare, both spawn-veto blocks, both
  drops and every `/torchmaster` readout re-ran on the delivered bytes. The dialect leg proved all
  **four** recipes and three loot tables (`PASS` + `EXIT:0`, `SELFTEST=1` `FAIL` + `EXIT:1`);
  `check-e2e-logs.py torchmaster --strict` → `logs=7 ok=7`.

Delivered `torchmaster.hmod` **45,716 B**, SHA-256
**`98c23932949e573de647256284a45cd7687ec97d6d9281ef7d37ba796a7e7ff6`**, 44 entries, no `Cargo.lock`.

### Coverage

| Family | State |
|---|---|
| Village-siege veto: a Mega Torch within `megaTorchRadius` of the attempted spawn stops the raid | tested (e2e phase I, type-filtered count `3 -> 0`, `SELFTEST=siege` `EXIT:1`) |
| Only a Mega Torch vetoes a siege; a Dread Lamp never does, and a torch elsewhere or in another dimension never does | tested (3 pure unit tests) |
| Mega Torch / Dread Lamp natural-spawn veto, phantom veto, both recipes and loot tables, drops, `/torchmaster` readout, flare light, pearl cleanup, spawner quietening | tested (the seven carried legs, re-run green on 0.2.7) |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |
| Child-light persistence across a world restart | `blocked(persistence)`; residual lights are cleanable with the pearl |

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (named consts, pure rule free of `mod_api`, `must_use` on pure predicates, no clone-to-satisfy-borrowck, `expect` with a reason)

## Next slice

**Family:** the in-game Dread Lamp differential for village sieges.
**Gap line:** coverage row "Only a Mega Torch vetoes a siege; a Dread Lamp never does … | tested (3
pure unit tests)" — the in-game half is missing; the artefact's
`DreadLampEntityBlockingLight.shouldBlockVillageZombieRaid` returns `false` unconditionally.
**Tier fit:** `logic` — the same stamped `village_siege` hook and registry, no new API; reuse phase
I's open-sky village and night reset with a Dread Lamp at the centre instead of the Mega Torch.
**In-game assertion:** with a Dread Lamp placed in the village, trigger a siege and assert the
type-filtered `ctl entities 16 minecraft:zombie` count stays `> 0` (the same as with no light);
`SELFTEST=siege-lamp` inverts it to `EXIT:1`. This is an evidence-only change to the package (the
pure rule already pins it), so flag it to the orchestrator rather than publishing a version whose
only difference is its string.

## In-game Dread Lamp siege differential (2026-11-24) — evidence only, no version

Pin `0a875da91dbb…` / mixins `e59da909…`, unchanged **0.2.7** package. Per the 2026-11-21
"an evidence-only slice is not a version" ruling, **no version, no publish, no package change**:
the pure `siege_veto` rule already pins that a Dread Lamp never vetoes a siege, so only the
in-game half of the coverage row was missing. Artefact: upstream 21.1.14
`DreadLampEntityBlockingLight.shouldBlockVillageZombieRaid` returns `false` unconditionally,
while `MegatorchEntityBlockingLight` uses its cubic `megaTorchRadius` (64).

`tools/e2e.sh` gained phase **I3**, reusing phase I's open-sky village arena (five claimed bells
+ villagers at x=608..672, hard difficulty, midnight, night reset via noon-and-back): a Dread
Lamp is placed at the village centre in place of the Mega Torch, and the type-filtered
`ctl entities 16 minecraft:zombie` count is read each 100 ticks for up to three 900-tick
windows. Parsed counts on the delivered bytes: **lamp = 1**, no-light I1 control = 1, Mega
Torch I2 = 0 (the positive differential already in 0.2.7's log). So the lamp siege grows
zombies exactly as the no-light control, and unlike the torch — the artefact's rule, in game.

- **Counterfactual:** `SELFTEST=siege-lamp` inverts I3 to expect the Mega-Torch zero, saw
  **1** zombies against a control of 1, printed `FAIL: SELFTEST: expected the Dread Lamp to
  veto the raid (0 zombies), saw 1 vs control 1` and ended **`EXIT:1`**. Log kept at
  `ports/_shared/evidence/torchmaster-e2e/siege/e2e-selftest-siege-lamp.log` (subfolder, so
  the strict top-level set is unchanged). Default `e2e.log` ends `PASS + EXIT:0` with
  `siege 1 -> 0 (mega torch) and lamp_siege=1 (dread lamp)`.
- **Gates:** `check-e2e-logs.py torchmaster-e2e --strict` → `logs=7 ok=7`;
  `verify-sdk-package.py torchmaster` → **1/1**. Delivered `torchmaster.hmod` is byte-identical:
  **45,716 B**, SHA-256 **`98c23932949e573de647256284a45cd7687ec97d6d9281ef7d37ba796a7e7ff6`**,
  44 entries — no rebuild, no manifest/version/doc/registry/PR change. Only `tools/e2e.sh`,
  this note and the two evidence logs were added/changed.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (no Rust change — harness only)

## In-game Dread Lamp siege differential at `11cd443` (2026-12-10) — evidence only, no version

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), manifest already at
this pin, version **0.2.9 unchanged**. This slice is evidence-only (the 2026-11-21 ruling): the
pure `siege_veto` rule already pins that a Dread Lamp never vetoes a village siege, so no
version bump, no publish and no package change — only the in-game legs at this pin were
missing. The pin surface carries the stamped hook (`hook:village_siege` in
`ports/_shared/sdk/11cd443/surface.json`; `crates/horizon-mod-vocab/src/hooks/native_village_siege.rs`),
and the artefact rule is unchanged: upstream 21.1.14
`DreadLampEntityBlockingLight.shouldBlockVillageZombieRaid` returns `false` unconditionally,
while the Mega Torch's cubic `megaTorchRadius` (64) returns true.

**Ladder** (slot leases, `CARGO_INCREMENTAL=0`; logs in
`ports/_shared/evidence/torchmaster/repin-11cd443/`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (via `build-slot.sh run --step test`) | **37 passed**, 0 failed (`siege-lamp-test.log`, `EXIT:0`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` / `cargo fmt --check` | clean, 0 warnings (`siege-lamp-clippy.log`, `siege-lamp-fmt.log`, `EXIT:0`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (`HORIZON_SDK_BASE=…/sdk/11cd443/channel`) | `torchmaster 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 50103 bytes (`siege-lamp-check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` | `11cd443  made for`, exit 0 (`siege-lamp-fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` | `native-11cd443-6f98e2a8c48e built`, `EXIT:0` (`siege-lamp-native-build.log`) |

**In game on the delivered bytes** (`tools/e2e.sh`, phase I3; logs in the same evidence dir):

```
PASS: control=4, torch=0, outside=3, after_break=4 monsters; lamp_control=4, lamp=0,
      lamp_outside=4 bats, lamp_box_monsters=67; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 4 -> 0 zombies beside a lit lantern;
      phantom 1 -> 0 near an insomniac player;
      siege 2 -> 0 (mega torch) and lamp_siege=1 (dread lamp) zombies in the village;
      /torchmaster readouts matched at every phase
EXIT:0
```

- **Default leg** (`e2e.log`): the no-light I1 control grew **2** zombies; the Mega Torch
  (I2) held the type-filtered `ctl entities 16 minecraft:zombie` count at **0**; a Dread Lamp
  at the village centre (I3) grew **1** zombie in window 1 (after 400 ticks) — `> 0`, the same
  as the no-light control and the opposite of the torch. Parsed counts, never absence of error.
- **Counterfactual** (`SELFTEST=siege-lamp`, `e2e-selftest-siege-lamp.log`): inverted I3 to
  expect the Mega-Torch zero, saw **1** zombie against a control of **1**, printed
  `FAIL: SELFTEST: expected the Dread Lamp to veto the raid (0 zombies), saw 1 vs control 1`
  and ended **`EXIT:1`**.

Delivered `torchmaster.hmod` is byte-identical before and after this slice: **50,103 B**,
SHA-256 **`d045b1d698ab5edb0f3ded0b549dd5e9519cb8759dd25f837a6cf7d55beab1b8`**. No screenshot
oracle exists for this leg (headless `--offscreen` count assertion), so no visual check is
claimed.

### Coverage

| Family | State |
|---|---|
| Village-siege veto: a Mega Torch within `megaTorchRadius` of the attempted spawn stops the raid | tested (e2e phase I2 at `11cd443`, count `2 -> 0`) |
| A Dread Lamp never vetoes a siege (`shouldBlockVillageZombieRaid` always false) | tested (e2e phase I3 at `11cd443`, lamp count `1 > 0` vs control `2`; `SELFTEST=siege-lamp` `FAIL`/`EXIT:1`; plus the 3 pure unit tests) |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |
| Child-light persistence across a world restart | `blocked(persistence)`; residual lights are cleanable with the pearl |

## Next slice

**Family:** the in-game Dread Lamp differential for phantom spawns (evidence-only candidate,
mirroring this slice).
**Gap line:** the 0.2.6 coverage row "The veto is category- and dimension-specific (a Dread
Lamp never vetoes, …) | tested (2 pure unit tests)" — the in-game half for phantoms is
missing; the unit test `a_dread_lamp_does_not_veto_a_phantom_spawn` pins the pure rule.
**Tier fit:** `logic` — the same stamped `player_spawn_phantoms` hook and registry as phase H;
reuse phase H's open-sky insomniac-player arena with a Dread Lamp in range instead of the
Mega Torch.
**In-game assertion:** with a Dread Lamp placed within 64 blocks of an insomniac player,
assert the type-filtered `ctl entities 48 minecraft:phantom` count (health `> 0`) stays
`> 0`, the same as the no-light H1 control; `SELFTEST=phantom-lamp` inverts it to
`FAIL`/`EXIT:1`. Evidence-only if the pure rule stays unchanged — flag to the orchestrator
rather than publishing a version whose only difference is its string.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (no Rust change — evidence only; ladder run, package bytes unchanged)

## In-game Dread Lamp phantom differential at `11cd443` (2026-12-10) — evidence only, no version

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), manifest already at
this pin, version **0.2.9 unchanged**. Evidence-only (the 2026-11-21 ruling): the pure
`phantom_veto` rule already pins that a Dread Lamp never vetoes a phantom spawn, so no
version bump, no publish and no package change — only the in-game half of the 0.2.6
coverage row was missing.

**Surface (confirmed, not assumed).** `hook:player_spawn_phantoms` is stamped at this pin
(`ports/_shared/sdk/11cd443/surface.json:40275`, `contract: replace`, doc at `:40277`:
"`Deny` stops the attempt"); the declaration is
`ports/_shared/sdk/11cd443/crates/horizon-mod-vocab/src/hooks/player_spawn_phantoms.rs:9-16`
(server, `out = "result"`, `cancellable = false`) and the dispatch
(`crates/horizon-mod-vocab/generated/mod_api_generated.rs:18708-18709`) takes the first
mod's `Some(..)`. The port's rule: `src/runtime.rs:159` (`PHANTOM_RADIUS = RADIUS = 64`),
`:167-168` (`phantom_veto` = `blocks(dimension, "monster", pos, lights, PHANTOM_RADIUS)`),
`:105-110` (the Dread Lamp matches every category except `monster`/`misc`, so it can never
match `"monster"`), and `src/lib.rs:139-142` (`Some(Deny)` only when `phantom_veto` holds,
else `None`). No `blocked(...)`: the surface matches the code exactly.

**Ladder** (slot leases, `CARGO_INCREMENTAL=0`, `BUILD_LOCAL` unset; logs in
`ports/_shared/evidence/torchmaster/repin-11cd443/`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (via `build-slot.sh run --step test`) | **37 passed**, 0 failed (`phantom-lamp-test.log`, `EXIT:0`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` / `cargo fmt --check` | clean, 0 warnings (`phantom-lamp-clippy.log`, `phantom-lamp-fmt.log`, `EXIT:0`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (`HORIZON_SDK_BASE=…/sdk/11cd443/channel`) | `torchmaster 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 50103 bytes (`phantom-lamp-check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` | `11cd443  made for`, exit 0 (`phantom-lamp-fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` | `native-11cd443-6f98e2a8c48e built`, `EXIT:0` (`phantom-lamp-native-build.log`) |

**In game on the delivered bytes** (`tools/e2e.sh`, phase H3 added after H2; logs in the
same evidence dir). H3 reuses phase H's open-sky insomniac-player arena (player at
480,201,0, midnight frozen, `time_since_rest` seeded): with the Mega Torch removed, a
Dread Lamp is placed at 490,208,0 — 10 blocks from the player, inside the artefact's
64 — the `/torchmaster` readout confirms `1 dreadlamp` registered, existing phantoms are
killed, and the type-filtered `ctl entities 48 minecraft:phantom` count (health `> 0`) is
read over the same 5200-tick window discipline as H1/H2.

```
PASS: control=8, torch=0, outside=8, after_break=8 monsters; lamp_control=4, lamp=0,
      lamp_outside=4 bats, lamp_box_monsters=71; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 3 -> 0 zombies beside a lit lantern;
      phantom 2 -> 0 near an insomniac player and lamp_phantom=1 (dread lamp);
      siege 1 -> 0 (mega torch) and lamp_siege=4 (dread lamp) zombies in the village;
      /torchmaster readouts matched at every phase
EXIT:0
```

- **Default leg** (`e2e-phantom-lamp.log`): H1 no-light control grew **2** phantoms; the
  Mega Torch (H2) held the count at **0**; the Dread Lamp (H3) grew **1** phantom after
  2400 ticks — `> 0`, the same class as the control and the opposite of the torch.
  Parsed counts, never absence of error.
- **Counterfactual** (`SELFTEST=phantom-lamp`, `e2e-selftest-phantom-lamp.log`): inverted
  H3 to expect the Mega-Torch zero, saw **3** phantoms against a control of **1**, printed
  `FAIL: SELFTEST: expected the Dread Lamp to veto phantoms (0 phantoms), saw 3 vs control 1`
  and ended **`EXIT:1`**.

Delivered `torchmaster.hmod` is byte-identical before and after this slice: **50,103 B**,
SHA-256 **`d045b1d698ab5edb0f3ded0b549dd5e9519cb8759dd25f837a6cf7d55beab1b8`**. Headless
count assertion; no screenshot oracle exists for this leg, so no visual check is claimed.

### Coverage

| Family | State |
|---|---|
| Phantom spawn veto: a Mega Torch within 64 of an insomniac player stops phantoms | tested (e2e phase H2 at `11cd443`, count `2 -> 0` in the H3 run's log) |
| A Dread Lamp never vetoes a phantom spawn (monster category only) | tested (e2e phase H3 at `11cd443`, lamp count `1 > 0` vs control `2`; `SELFTEST=phantom-lamp` `FAIL`/`EXIT:1`; plus the pure unit tests `a_dread_lamp_does_not_veto_a_phantom_spawn` and the dimension/range tests) |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |
| Child-light persistence across a world restart | `blocked(persistence)`; residual lights are cleanable with the pearl |

## Next slice

**Family:** re-verification of child-light persistence across a world restart at
`11cd443` (evidence-only unless the pin now rebuilds the registry on load).
**Gap line:** coverage row "Child-light persistence across a world restart |
`blocked(persistence)`; residual lights are cleanable with the pearl" — measured at the
retired pin, where `block_changed` does not fire for blocks loaded from disk.
**Tier fit:** `logic` — the lantern/pearl/registry machinery already exists; this only
re-checks the load path at the new pin (a `blocked(...)` slice is re-checked at every new
pin before other work is scheduled).
**In-game assertion:** let a feral lantern write `torchmaster:invisible_light` cells in
the sealed box, quit and relaunch the same world, then read
`ctl blocks <box> | jq -r '.counts["torchmaster:invisible_light"]'` (still `> 0` from
disk) and `/torchmaster` (does the lantern re-register?); break the lantern / use a
Frozen Pearl and assert the residual count reaches `0` exactly as before.
`SELFTEST=persist` inverts the post-restart count assertion to `FAIL`/`EXIT:1`.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (no Rust change — evidence only; ladder run, package bytes unchanged)

## Child-light persistence across a world restart at `11cd443` (2026-12-10) — evidence only, no version

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), manifest already at
this pin, version **0.2.9 unchanged**. Evidence-only (the 2026-11-21 ruling): no version
bump, no publish and no package change — this slice re-checks the `blocked(persistence)`
coverage row at the new pin, as the campaign rule requires for a blocked slice.

**What `blocked(persistence)` meant.** The 0.2.3 coverage row (line 764 above) records it
exactly: "the block registry is rebuilt from `block_changed`, which does not fire for
blocks loaded from disk". The mechanism that replaced that assumption is in the shipped
code: `server_started` loads both world files (`src/lib.rs:257-273`, `read_lights` at
`:607-617` and `read_flares` at `:621-631` over `<world>/torchmaster/{lights,flares}.tsv`),
`world_lifecycle` saves both on `WorldCloseFinal`/`WorldCloseFailed` (`:329-334`), the
100-tick prune in `level_tick_post` flushes a dirty registry (`:391-397`), and `chunk_load`
(`:286-325`; hook stamped at this pin, `ports/_shared/sdk/11cd443/surface.json:8100`)
reconciles a stored lantern against the cells its chunk actually holds, keeping only
children whose cell is still `torchmaster:invisible_light` (the pure rule is
`runtime::flare_restore`, `src/runtime.rs:447-457`; the file codec is `:352-404`). Breaking
a lantern removes its restored children through `block_changed` (`src/lib.rs:238-251`) and
the removal queue in `tick_flares` (`:482-492`). The Frozen Pearl needs no registry at all:
it scans loaded blocks directly (`src/lib.rs:541-554`).

**Measured during the run (recorded, not fixed here).** The periodic save lags new
children: `flares.tsv` read back before the quit held 8 children at `ticks=41`, because
`tick_flares` appends a placed child (`src/lib.rs:502-507`) without setting `store.dirty`,
so only a later `block_changed`/`chunk_load`/prune flush persists it. The close save is
unconditional and complete — after `ctl quit` the same file held `ticks=142` and 28
children — so a normal restart is exact; only an unclean kill between prune flushes could
leave chunk-saved lights the registry no longer owns (the pearl's residual case). No cells
vanished on load, so the brief's fix condition did not trigger: no Rust change, no bump.

**Ladder** (slot leases, `CARGO_INCREMENTAL=0`, `BUILD_LOCAL` unset; logs in
`ports/_shared/evidence/torchmaster/repin-11cd443/`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (via `build-slot.sh run --step test`) | **37 passed**, 0 failed (`persist-test.log`, `EXIT:0`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` / `cargo fmt --check` | clean, 0 warnings (`persist-clippy.log`, `persist-fmt.log`, `EXIT:0`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (`HORIZON_SDK_BASE=…/sdk/11cd443/channel`) | `torchmaster 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 50103 bytes (`persist-check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` | `11cd443  made for`, exit 0 (`persist-fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` | `native-11cd443-… built`, `EXIT:0` (`persist-native-build.log`) |

**In game on the delivered bytes** (`tools/e2e.sh`, new phase J after I3; logs in the same
evidence dir). J seals arena A, places a feral lantern at 0,201,0 and a Mega Torch above
the roof at 0,210,0, waits 120 ticks, reads the parsed count, quits the game, relaunches
the **same** world folder, re-reads the count and `/torchmaster`, and breaks the relaunched
lantern:

```
PASS: control=4, torch=0, outside=4, after_break=4 monsters; lamp_control=12, lamp=0,
      lamp_outside=4 bats, lamp_box_monsters=69; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 5 -> 0 zombies beside a lit lantern;
      phantom 2 -> 0 near an insomniac player and lamp_phantom=4 (dread lamp);
      siege 1 -> 0 (mega torch) and lamp_siege=1 (dread lamp) zombies in the village;
      restart persistence 14 -> 20 lights after relaunch, 0 after breaking the
      relaunched lantern; /torchmaster readouts matched at every phase
EXIT:0
```

- **Default leg** (`e2e-persist.log`): before the quit the box held **14** invisible lights
  and `/torchmaster` read `1 blocking light: 1 megatorch`; after quit + relaunch of the
  same world the parsed `ctl blocks` count was **20** (the restored lantern, ticks/cursor
  included, kept placing during the post-relaunch waits) and the readout agreed exactly.
  Breaking the relaunched lantern took the residual count to **0**, which proves the
  restored children registry, not just the blocks on disk. All prior phases (siege,
  phantom, spawner, pearl, flare, both vetoes, drops, every readout) stayed green in the
  same run.
- **Counterfactual** (`SELFTEST=persist`, `e2e-selftest-persist.log`): inverted the
  post-restart count, saw **21** lights against a pre-quit count of 14, printed
  `FAIL: SELFTEST: expected no invisible light after relaunch, saw 21 (before 14)` and
  ended **`EXIT:1`**.
- **Harness rename:** E3's chunk-reload counterfactual moved from `SELFTEST=persist` to
  `SELFTEST=persist-chunk` so `persist` denotes this restart leg (the earlier E3 log keeps
  its historical name in `evidence/torchmaster-e2e/`). The renamed leg was re-run:
  `FAIL: SELFTEST: expected the replaced child to survive as a light, saw 0` + `EXIT:1`
  (`e2e-selftest-persist-chunk.log`).
- **Gates:** `check-slice.py torchmaster --strict` → exit 0; `check-e2e-logs.py
  torchmaster --strict` → `logs=14 ok=14`, exit 0 (re-run after this note below).

Delivered `torchmaster.hmod` is byte-identical before and after this slice: **50,103 B**,
SHA-256 **`d045b1d698ab5edb0f3ded0b549dd5e9519cb8759dd25f837a6cf7d55beab1b8`**. Headless
parsed counts only; no screenshot oracle exists for this leg, so no visual check is claimed.

### Coverage

| Family | State |
|---|---|
| Child-light persistence across a world restart: lantern writes cells, quit + relaunch same world, count still `> 0` from disk, readout agrees, break cleans to `0` | tested (e2e phase J at `11cd443`, count `14 -> 20`, readout `1 megatorch` before and after, residual `0`; `SELFTEST=persist` `FAIL`/`EXIT:1`) |
| Child-light registry reconciled on chunk load (E3) | tested (default leg green at `11cd443`; `SELFTEST=persist-chunk` `FAIL`/`EXIT:1`) |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |
| Periodic flare-registry flush lags newly placed children until a dirty flush or world close (measured above) | recorded limitation; normal restart exact via the close save; pearl cleans any orphaned residual |

## Next slice

**Family:** blocking-light veto persistence across a world restart (the functional half
of `lights.tsv` at `11cd443`).
**Gap line:** phase J proved the post-relaunch `/torchmaster` readout agrees with the
pre-quit state, but that the restored Mega Torch still *vetoes* is only proven pre-restart
(phase A2); the coverage row "Child-light persistence … | tested" closes the lantern half,
not the veto half.
**Tier fit:** `logic` — same stamped registry load path (`server_started`/`lights.tsv`),
no new API; evidence-only if the pure rule stays unchanged.
**In-game assertion:** with a Mega Torch above the sealed box's roof, quit and relaunch
the same world, then assert the parsed monster count in that box stays `0` over 400 ticks
while the box 160 blocks away still spawns `> 0` with the same torch placed;
`SELFTEST=persist-veto` inverts the vetoed-box assertion to `FAIL`/`EXIT:1`. Flag to the
orchestrator rather than publishing a version whose only difference is its string.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (no Rust change — evidence only; ladder run, package bytes unchanged)

## Blocking-light veto persistence across a world restart at `11cd443` (2026-12-10) — evidence only, no version

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), manifest already at
this pin, version **0.2.9 unchanged**. Evidence-only (the 2026-11-21 ruling): phase J proved
the post-relaunch `/torchmaster` readout agrees with the pre-quit state, but that the restored
Mega Torch still *vetoes* was only proven pre-restart (phase A2). No version bump, no publish
and no package change — the restored torch vetoed, so the brief's defect-fix condition did
not trigger.

**Mechanism (unchanged shipped code).** `server_started` loads `<world>/torchmaster/lights.tsv`
(`src/lib.rs`, `read_lights`); `world_lifecycle` saves it on close; the `potential_spawns`
hook queries that restored registry through the same pure `runtime::blocks` rule as phase A2.
The log records `lights.tsv` before and after the quit (`minecraft:overworld 0 210 0 megatorch`
both times).

**Harness (evidence only).** `tools/e2e.sh` gained phase **J2/J3** after J: the relaunched
lantern is broken first (so its invisible lights cannot help), the restored Mega Torch above
box A's roof still reads block light `0` in the room, monsters are cleared, and the parsed
type-filtered `ctl entities` count (`box_mobs`) runs over 400 ticks in box A; then box B at
160 blocks is rebuilt and must still spawn `> 0` with the same restored torch placed.

**Ladder** (slot leases, `CARGO_INCREMENTAL=0`, `BUILD_LOCAL` unset; logs in
`ports/_shared/evidence/torchmaster/repin-11cd443/`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (via `build-slot.sh run --step test`) | **37 passed**, 0 failed (`persist-veto-test.log`, `EXIT:0`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` / `cargo fmt --check` | clean, 0 warnings (`persist-veto-clippy.log`, `persist-veto-fmt.log`, `EXIT:0`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (`HORIZON_SDK_BASE=…/sdk/11cd443/channel`) | `torchmaster 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 50103 bytes (`persist-veto-check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` | `11cd443  made for`, exit 0 (`persist-veto-fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` | `native-11cd443-6f98e2a8c48e built`, `EXIT:0` (`persist-veto-native-build.log`) |

**In game on the delivered bytes** (logs in the same evidence dir):

```
PASS: control=8, torch=0, outside=8, after_break=7 monsters; lamp_control=6, lamp=0,
      lamp_outside=4 bats, lamp_box_monsters=73; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 3 -> 0 zombies beside a lit lantern;
      phantom 4 -> 0 near an insomniac player and lamp_phantom=3 (dread lamp);
      siege 2 -> 0 (mega torch) and lamp_siege=1 (dread lamp) zombies in the village;
      restart persistence 14 -> 23 lights after relaunch, 0 after breaking the
      relaunched lantern; restart veto inbox=0 far=4 monsters after relaunch;
      /torchmaster readouts matched at every phase
EXIT:0
```

- **Default leg** (`e2e-persist-veto.log`): pre-restart A2 control grew **8** monsters; after
  quit + relaunch of the same world, block light in box A still read `0` (the roof still
  seals the restored torch's light out, so the zero is the hook, not light), the parsed
  monster count in box A stayed **0 over 400 ticks**, and the far box 160 blocks away grew
  **4** monsters after 80 ticks with the same restored torch placed — the differential that
  makes the zero non-vacuous. All prior phases (siege, phantom, spawner, pearl, flare, E3,
  both vetoes, drops, every readout, child-light persistence J) stayed green in the same run.
- **Counterfactual** (`SELFTEST=persist-veto`, `e2e-selftest-persist-veto.log`): inverted the
  J2 assertion, saw the restored torch hold the box at **0** against a pre-restart control
  of 4, printed `FAIL: SELFTEST: expected a spawn despite the restored torch, saw none` and
  ended **`EXIT:1`** (FAIL inside the gate tail). One earlier attempt at this leg died in
  phase I setup with `EXIT:1` and no FAIL line under heavy parallel load; it was overwritten
  by the re-run above, which reached the intended J2 assertion.
- **Renamed legs intact:** E3's chunk-reload assertion stayed green in the default leg, and
  `SELFTEST=persist-chunk` was re-run (`e2e-selftest-persist-chunk.log`):
  `FAIL: SELFTEST: expected the replaced child to survive as a light, saw 0` + `EXIT:1`.
- **Gates:** `check-slice.py torchmaster --strict` → exit 0; `check-e2e-logs.py torchmaster
  --strict` → exit 0 (this slice's logs land in `evidence/torchmaster/repin-11cd443/`; the
  `torchmaster-e2e` form was also re-run green).

Delivered `torchmaster.hmod` is byte-identical before and after this slice: **50,103 B**,
SHA-256 **`d045b1d698ab5edb0f3ded0b549dd5e9519cb8759dd25f837a6cf7d55beab1b8`** (verified
before and after). Headless parsed counts only; no screenshot oracle exists for this leg, so
no visual check is claimed.

### Coverage

| Family | State |
|---|---|
| Blocking-light veto persistence across a world restart: Mega Torch above the sealed box's roof, quit + relaunch same world, parsed monster count stays `0` over 400 ticks while the box 160 blocks away spawns `> 0` | tested (e2e phases J2/J3 at `11cd443`, inbox `0` / far `4`, room block light `0` after relaunch; `SELFTEST=persist-veto` `FAIL`/`EXIT:1`) |
| Child-light persistence across a world restart (phase J) and chunk-load reconciliation (E3) | tested (default leg green at `11cd443`; `SELFTEST=persist` and `SELFTEST=persist-chunk` `FAIL`/`EXIT:1`) |
| Periodic flare-registry flush lags newly placed children until a dirty flush or world close (recorded in the persistence section above) | unchanged recorded limitation; normal restart exact via the close save; pearl cleans any orphaned residual — not widened here |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |

## Next slice

**Family:** Dread Lamp ambient-veto persistence across a world restart (the friendly-category
half of `lights.tsv` at `11cd443`).
**Gap line:** phase J2 proved the restored Mega Torch still vetoes monsters after relaunch,
but the Dread Lamp's ambient veto (`box_bats`, phase B) is only proven pre-restart; both
blocks share the same restored registry, so this is the unproven half of the same load path.
**Tier fit:** `logic` — same stamped registry load path (`server_started`/`lights.tsv`) and
the same `potential_spawns` query with the `ambient` category; no new API.
**In-game assertion:** with a Dread Lamp at the sealed box's centre, quit and relaunch the
same world, then assert the parsed bat count (`ctl entities 48` filtered to
`minecraft:bat` in the box, the existing `box_bats` helper) stays `0` over 800 ticks while
the far box 160 blocks away still grows `> 0` bats with the same lamp placed;
`SELFTEST=persist-lamp-veto` inverts the vetoed-box assertion to `FAIL`/`EXIT:1`.
Evidence-only if the pure rule stays unchanged — flag to the orchestrator rather than
publishing a version whose only difference is its string.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-review,rust-port (no Rust change — evidence only; ladder run, package bytes unchanged)

## Dread Lamp ambient-veto persistence across a world restart at `11cd443` (2026-12-10) — evidence only, no version

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), manifest already at
this pin, version **0.2.9 unchanged**. Evidence-only (the 2026-11-21 ruling): phase B proved
the Dread Lamp's ambient (bat) veto pre-restart and phase J2/J3 proved the restored Mega
Torch vetoes monsters after relaunch, but the restored lamp's ambient veto was unproven. No
version bump, no publish and no package change — the restored lamp vetoed, so the brief's
defect-fix condition did not trigger.

**Mechanism (unchanged shipped code).** `server_started` loads `<world>/torchmaster/lights.tsv`
(`src/lib.rs`, `read_lights`); `world_lifecycle` saves it on close; the `potential_spawns`
hook queries that restored registry through the same pure `runtime::blocks` rule as phase B,
with the `ambient` category. The log records `lights.tsv` around the second quit.

**Harness (evidence only).** `tools/e2e.sh` gained phases **J4/J5** after J3: the Mega Torch
above the roof is removed first (so the readout names only the lamp and its monster veto
cannot mask the lamp's bat veto), a Dread Lamp is placed at box A's centre (as in B2), the
game quits and relaunches the same world folder (as in J), and the parsed bat count
(`box_bats`, the existing phase B helper) runs over 800 ticks in box A; then box B at 160
blocks is rebuilt and must still grow `> 0` bats with the same restored lamp placed.

**Measured during the run (recorded, not widened here).** `lights.tsv` read back before the
second quit still named the removed Mega Torch (`minecraft:overworld 0 210 0 megatorch`), the
same periodic-flush lag recorded for `flares.tsv` in the persistence section: the in-memory
readout already read `1 dreadlamp`, the file was flushed by the unconditional close save, and
after the quit the same file held exactly `minecraft:overworld 0 201 0 dreadlamp`. A normal
restart is exact; only an unclean kill between prune flushes lags, as before.

**Ladder** (slot leases, `CARGO_INCREMENTAL=0`, `BUILD_LOCAL` unset; logs in
`ports/_shared/evidence/torchmaster/repin-11cd443/`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (via `build-slot.sh run --step test`) | **37 passed**, 0 failed (`persist-lamp-test.log`, `EXIT:0`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` / `cargo fmt --check` | clean, 0 warnings (`persist-lamp-clippy.log`, `persist-lamp-fmt.log`, `EXIT:0`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (`HORIZON_SDK_BASE=…/sdk/11cd443/channel`) | `torchmaster 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 50103 bytes (`persist-lamp-check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` | `11cd443  made for`, exit 0 (`persist-lamp-fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` | `native-11cd443-6f98e2a8c48e built`, `EXIT:0` (`persist-lamp-native-build.log`) |

**In game on the delivered bytes** (logs in the same evidence dir):

```
PASS: control=4, torch=0, outside=4, after_break=3 monsters; lamp_control=8, lamp=0,
      lamp_outside=9 bats, lamp_box_monsters=70; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 2 -> 0 zombies beside a lit lantern;
      phantom 4 -> 0 near an insomniac player and lamp_phantom=1 (dread lamp);
      siege 1 -> 0 (mega torch) and lamp_siege=3 (dread lamp) zombies in the village;
      restart persistence 14 -> 20 lights after relaunch, 0 after breaking the
      relaunched lantern; restart veto inbox=0 far=4 monsters after relaunch;
      restart lamp veto inbox=0 far=8 bats after second relaunch;
      /torchmaster readouts matched at every phase
EXIT:0
```

- **Default leg** (`e2e-persist-lamp.log`): pre-restart B control grew **8** bats and the
  pre-restart lamp leg held **0**; after the second quit + relaunch of the same world, the
  lamp block survived at box A's centre, `/torchmaster` read
  `torchmaster: 1 blocking light: 1 dreadlamp` (agreeing with the pre-quit readout), the
  parsed bat count in box A stayed **0 over 800 ticks** (box census meanwhile held
  monsters — creeper×27, skeleton×14, spider×13, zombie×16 — so spawning itself was live),
  and the far box 160 blocks away grew **8** bats after 60 ticks with the same restored
  lamp placed. All prior phases (siege, phantom, spawner, pearl, flare, E3, both vetoes,
  drops, every readout, child-light persistence J, Mega-Torch veto persistence J2/J3)
  stayed green in the same run.
- **Counterfactual** (`SELFTEST=persist-lamp-veto`, `e2e-selftest-persist-lamp-veto.log`):
  inverted the J4 assertion, saw the restored lamp hold the box at **0** bats against a
  pre-restart control of 4, printed `FAIL: SELFTEST: expected a bat despite the restored
  lamp, saw none` and ended **`EXIT:1`** (FAIL inside the gate tail).
- **Renamed legs intact:** E3's chunk-reload assertion stayed green in the default leg, and
  `SELFTEST=persist-chunk` was re-run (`e2e-selftest-persist-chunk.log`):
  `FAIL: SELFTEST: expected the replaced child to survive as a light, saw 0` + `EXIT:1`.
- **Gates:** `check-slice.py torchmaster --strict` → exit 0; `check-e2e-logs.py torchmaster
  --strict` → exit 0 (`logs=19 ok=19`; this slice's logs land in
  `evidence/torchmaster/repin-11cd443/`; the `torchmaster-e2e` form was also re-run green,
  `logs=10 ok=10`). The gate first flagged the prior slice's
  `e2e-selftest-persist-veto.log` as truncated with no `EXIT:` (file mtime predates this
  slice); that leg was re-run under the current harness and restored to
  `FAIL` + `EXIT:1` with its J2 assertion intact.
- **Renamed legs intact (above):** `SELFTEST=persist-chunk` re-ran to
  `FAIL` + `EXIT:1`.

Delivered `torchmaster.hmod` is byte-identical before and after this slice: **50,103 B**,
SHA-256 **`d045b1d698ab5edb0f3ded0b549dd5e9519cb8759dd25f837a6cf7d55beab1b8`** (verified
before and after). Headless parsed counts only; no screenshot oracle exists for this leg, so
no visual check is claimed.

### Coverage

| Family | State |
|---|---|
| Dread Lamp ambient-veto persistence across a world restart: lamp at the sealed box's centre, quit + relaunch same world, parsed bat count stays `0` over 800 ticks while the box 160 blocks away grows `> 0` | tested (e2e phases J4/J5 at `11cd443`, inbox `0` / far `8`, readout `1 dreadlamp` before and after the second relaunch; `SELFTEST=persist-lamp-veto` `FAIL`/`EXIT:1`) |
| Blocking-light veto persistence (Mega Torch, phases J2/J3), child-light persistence (J), chunk-load reconciliation (E3) | tested (default leg green at `11cd443`; `SELFTEST=persist-veto`, `SELFTEST=persist` and `SELFTEST=persist-chunk` `FAIL`/`EXIT:1`) |
| Periodic registry flush lags recent changes until a dirty flush or world close (measured above on `lights.tsv`, as previously on `flares.tsv`) | unchanged recorded limitation; normal restart exact via the close save — not widened here |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |

## Restored Dread Lamp monster differential after a second restart at `11cd443` (2026-12-11) — evidence only, no version

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), manifest already at
this pin, version **0.2.9 unchanged**. Evidence-only (the 2026-11-21 ruling): phase J4 proved
the restored lamp holds bats at `0` and its census showed monsters in the same box, but no
parsed assertion tied a `box_mobs > 0` count to the post-restart lamp phase. No version bump,
no publish and no package change — the restored lamp did not veto monsters, so the brief's
defect-fix condition did not trigger.

**Mechanism (unchanged shipped code).** `server_started` loads `<world>/torchmaster/lights.tsv`
(`src/lib.rs`, `read_lights`); `world_lifecycle` saves it on close; the `potential_spawns`
hook queries that restored registry through the same pure `runtime::blocks` rule as phase B2,
there with the `monster` category — the one category a Dread Lamp never matches.

**Harness (evidence only).** `tools/e2e.sh` phase **J4** gained the parsed monster
differential after the second relaunch, reusing the phase B/B2 rigs (`wait_for_mobs` /
`box_mobs` / `box_bats`, no new arena): with only the restored Dread Lamp registered
(readout `1 dreadlamp`), monsters are cleared, `box_mobs` must grow `> 0` within a 400-tick
window while `box_bats` stays `0` over the same window, before the existing 800-tick bat
veto leg.

**Ladder** (slot leases, `CARGO_INCREMENTAL=0`, `BUILD_LOCAL` unset; logs in
`ports/_shared/evidence/torchmaster/repin-11cd443/`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (via `build-slot.sh run --step test`) | **37 passed**, 0 failed (`lamp-monsters-test.log`, `EXIT:0`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` / `cargo fmt --check` | clean, 0 warnings (`lamp-monsters-clippy.log`, `lamp-monsters-fmt.log`, `EXIT:0`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (`HORIZON_SDK_BASE=…/sdk/11cd443/channel`) | `torchmaster 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 50103 bytes (`lamp-monsters-check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` | `11cd443  made for`, exit 0 (`lamp-monsters-fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` | `native-11cd443-6f98e2a8c48e built`, `EXIT:0` (`lamp-monsters-native-build.log`) |

**In game on the delivered bytes** (logs in the same evidence dir):

```
PASS: control=4, torch=0, outside=4, after_break=4 monsters; lamp_control=4, lamp=0,
      lamp_outside=8 bats, lamp_box_monsters=70; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 2 -> 0 zombies beside a lit lantern;
      phantom 1 -> 0 near an insomniac player and lamp_phantom=4 (dread lamp);
      siege 3 -> 0 (mega torch) and lamp_siege=1 (dread lamp) zombies in the village;
      restart persistence 14 -> 20 lights after relaunch, 0 after breaking the
      relaunched lantern; restart veto inbox=0 far=2 monsters after relaunch;
      restart lamp veto inbox=0 far=4 bats after second relaunch;
      restart lamp monsters=5 in box A with only the lamp registered after second relaunch;
      /torchmaster readouts matched at every phase
EXIT:0
```

- **Default leg** (`e2e-lamp-monsters.log`, kept from the prior agent's run on this harness):
  after the second relaunch with only the Dread Lamp registered, the parsed monster count in
  box A grew to **5 within 20 ticks** of the 400-tick `wait_for_mobs` window (the B2 rig polls
  every 20 ticks and stops at the first `> 0`) while `box_bats` stayed **0** over the same
  window; the readout agreed (`torchmaster: 1 blocking light: 1 dreadlamp` before and after
  the second quit); the following 800-tick leg held bats at `0` and the far box grew **4** bats.
  All prior phases (siege, phantom, spawner, pearl, flare, E3, both vetoes, drops, every
  readout, child-light persistence J, Mega-Torch veto persistence J2/J3, lamp veto persistence
  J4/J5) stayed green in the same run.
- **Counterfactual** (`SELFTEST=persist-lamp-monsters`, `e2e-selftest-persist-lamp-monsters.log`):
  inverted only the J4 monster assertion. Two earlier attempts at this leg died before J4 in
  the stochastic H3/I3 lamp windows (`EXIT:1` at the siege-lamp resp. phantom-lamp zero-win
  assertions — each log overwritten by the next attempt, as in the persist-veto slice); the
  kept run reached J4, saw **12** monsters / **0** bats with only the restored lamp, printed
  `FAIL: SELFTEST: expected no monster despite the restored lamp, saw 12` and ended
  **`EXIT:1`** (FAIL inside the gate tail).
- **Renamed legs intact:** E3's chunk-reload assertion stayed green in the default leg, and
  `SELFTEST=persist-chunk` was re-run fresh on this harness
  (`e2e-selftest-persist-chunk.log`): `FAIL: SELFTEST: expected the replaced child to survive
  as a light, saw 0` + `EXIT:1`. The gate also flagged the prior slice's
  `e2e-selftest-persist-veto.log` as truncated with no `EXIT:` (file mtime predates this
  slice; its correct J2 run survived only in a wrapper log); that leg was re-run under the
  current harness and restored to `FAIL: SELFTEST: expected a spawn despite the restored
  torch, saw none` (pre-restart control 4) + `EXIT:1`.

Delivered `torchmaster.hmod` is byte-identical before and after this slice: **50,103 B**,
SHA-256 **`d045b1d698ab5edb0f3ded0b549dd5e9519cb8759dd25f837a6cf7d55beab1b8`** (verified
before and after by this respawned agent and the prior agent). Headless parsed counts only;
no screenshot oracle exists for this leg, so no visual check is claimed.

### Coverage

| Family | State |
|---|---|
| Restored Dread Lamp monster differential after a second restart: only the lamp registered, parsed `box_mobs > 0` over a 400-tick window while `box_bats` stays `0`, readout agrees | tested (e2e phase J4 at `11cd443`, mobs **5** / bats **0** in the default leg; `SELFTEST=persist-lamp-monsters` `FAIL`/`EXIT:1` at 12 monsters) |
| Dread Lamp ambient-veto persistence (J4/J5), Mega-Torch veto persistence (J2/J3), child-light persistence (J), chunk-load reconciliation (E3) | tested (default leg green at `11cd443`; `SELFTEST=persist-lamp-veto`, `SELFTEST=persist-veto`, `SELFTEST=persist`, `SELFTEST=persist-chunk` `FAIL`/`EXIT:1`) |
| Periodic registry flush lags recent changes until a dirty flush or world close | unchanged recorded limitation; normal restart exact via the close save — not widened here |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |

## Next slice

**Family:** the restored Mega Torch's friendly (bat) differential after a restart (the
mirror half of J2/J4 at `11cd443`).
**Gap line:** phase J2 proved the restored Mega Torch holds monsters at `0` after relaunch
and J4 proved the restored lamp's friendly-only specificity with parsed counts, but no parsed
assertion ties a `box_bats > 0` count to a post-restart phase with only the Mega Torch
registered — the torch's monster-only specificity is proven pre-restart (phases A/B) and
only readout-/census-observed post-restart.
**Tier fit:** `logic` — same stamped registry load path (`server_started`/`lights.tsv`) and
the same `potential_spawns` query with the `ambient` category; no new API.
**In-game assertion:** after the relaunch with only the Mega Torch registered (above box A's
roof, room block light `0`), the parsed bat count (`box_bats` in box A) grows `> 0` over 800
ticks while `box_mobs` stays `0` over a 400-tick window; `SELFTEST=persist-torch-bats`
inverts the bat assertion to `FAIL`/`EXIT:1`. Evidence-only if the pure rule stays unchanged —
flag to the orchestrator rather than publishing a version whose only difference is its
string.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-review,rust-port (no Rust change — evidence only; ladder run, package bytes unchanged)

## Restored Mega Torch bat differential after a restart at `11cd443` (2026-12-11) — evidence only, no version

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), manifest already at
this pin, version **0.2.9 unchanged**. Evidence-only (the 2026-11-21 ruling): phase J2 proved
the restored Mega Torch holds monsters at `0` after relaunch and J4 proved the restored lamp's
friendly-only specificity with parsed counts, but no parsed assertion tied a `box_bats > 0`
count to a post-restart phase with only the Mega Torch registered. No version bump, no publish
and no package change — the restored torch did not veto bats, so the brief's defect-fix condition
did not trigger.

**Mechanism (unchanged shipped code).** `server_started` loads `<world>/torchmaster/lights.tsv`
(`src/lib.rs`, `read_lights`); `world_lifecycle` saves it on close; the `potential_spawns`
hook queries that restored registry through the same pure `runtime::blocks` rule as phase B,
there with the `ambient` category — the friendly category a Mega Torch never matches.

**Harness (evidence only).** `tools/e2e.sh` phase **J2** gained the parsed bat differential,
reusing the phase B/J2 rigs (`wait_for_bats` / `box_bats` / `box_mobs`, no new arena): after the
existing 400-tick monster veto leg (mobs `0`, room block light `0` with the torch above the
roof), with only the restored Mega Torch registered, mobs/bats are cleared and `box_bats` must
grow `> 0` within an 800-tick window while `box_mobs` stays `0` over the preceding 400-tick
window and at bat arrival. The `/torchmaster` readout is re-read at the differential and agrees
with the pre-quit and post-relaunch readouts (`1 megatorch` all three times).

**Ladder** (slot leases, `CARGO_INCREMENTAL=0`, `BUILD_LOCAL` unset; logs in
`ports/_shared/evidence/torchmaster/repin-11cd443/`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (via `build-slot.sh run --step test`) | **37 passed**, 0 failed (`torch-bats-test.log`, `EXIT:0`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` / `cargo fmt --check` | clean, 0 warnings (`torch-bats-clippy.log`, `torch-bats-fmt.log`, `EXIT:0`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (`HORIZON_SDK_BASE=…/sdk/11cd443/channel`) | `torchmaster 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 50103 bytes (`torch-bats-check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` | `11cd443  made for`, exit 0 (`torch-bats-fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` | `native-11cd443-6f98e2a8c48e built`, `EXIT:0` (`torch-bats-native-build.log`) |

**In game on the delivered bytes** (logs in the same evidence dir):

```
PASS: control=8, torch=0, outside=4, after_break=3 monsters; lamp_control=4, lamp=0,
      lamp_outside=1 bats, lamp_box_monsters=72; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 1 -> 0 zombies beside a lit lantern;
      phantom 2 -> 0 near an insomniac player and lamp_phantom=4 (dread lamp);
      siege 1 -> 0 (mega torch) and lamp_siege=3 (dread lamp) zombies in the village;
      restart persistence 14 -> 24 lights after relaunch, 0 after breaking the
      relaunched lantern; restart veto inbox=0 far=8 monsters after relaunch;
      restart torch bats=4 in box A with only the megatorch registered after relaunch
      (mobs 0 at bat arrival); restart lamp veto inbox=0 far=4 bats after second relaunch;
      restart lamp monsters=4 in box A with only the lamp registered after second relaunch;
      /torchmaster readouts matched at every phase
EXIT:0
```

- **Default leg** (`e2e-torch-bats.log`): after the relaunch with only the Mega Torch
  registered (above box A's roof, room block light `0`), the parsed monster count stayed
  **0 over 400 ticks** (pre-restart control 8), then the parsed bat count grew to **4 within
  20 ticks** of the 800-tick `wait_for_bats` window while `box_mobs` was still **0** at bat
  arrival (box census: `minecraft:bat x4` only); the readout agreed
  (`torchmaster: 1 blocking light: 1 megatorch` before the quit, after the relaunch, and at
  the differential). All prior phases (siege, phantom, spawner, pearl, flare, E3, both vetoes,
  drops, every readout, child-light persistence J, Mega-Torch veto persistence J2/J3, lamp veto
  persistence J4/J5, lamp monster differential J4) stayed green in the same run, and the far
  box grew 8 monsters with the same restored torch placed.
- **Counterfactual** (`SELFTEST=persist-torch-bats`, `e2e-selftest-persist-torch-bats.log`):
  inverted only the J2 bat assertion. The kept run reached J2 with the restored torch holding
  monsters at 0 over 400 ticks (pre-restart control 18), saw **12** bats after 40 ticks of the
  800-tick window / **0** monsters at arrival, printed
  `FAIL: SELFTEST: expected no bat despite the restored torch, saw 12` and ended **`EXIT:1`**
  (FAIL inside the gate tail).
- **Renamed legs intact:** E3's chunk-reload assertion stayed green in the default leg, and
  `SELFTEST=persist-chunk` was re-run fresh on this harness
  (`e2e-selftest-persist-chunk.log`): `FAIL: SELFTEST: expected the replaced child to survive
  as a light, saw 0` + `EXIT:1`. The gate also flagged the prior slice's
  `e2e-selftest-persist-veto.log` as truncated with no `EXIT:` in its tail (ending mid-H3);
  that leg was re-run under the current harness and restored to
  `FAIL: SELFTEST: expected a spawn despite the restored torch, saw none` (pre-restart
  control 2) + `EXIT:1`, its J2 assertion intact (it fails before the new bat differential).
- **Measured flake (recorded, not widened):** the first default attempt died in the stochastic
  H3 phantom-lamp window (`FAIL: the Dread Lamp vetoed phantoms (1 -> 0)` + `EXIT:1`, no J2
  lines; its log was overwritten by the retry above, the pattern the lamp-monsters slice
  recorded). The kept run reached J2 cleanly with all assertions unchanged.

Delivered `torchmaster.hmod` is byte-identical before and after this slice: **50,103 B**,
SHA-256 **`d045b1d698ab5edb0f3ded0b549dd5e9519cb8759dd25f837a6cf7d55beab1b8`** (verified
before and after). Headless parsed counts only; no screenshot oracle exists for this leg, so
no visual check is claimed.

### Coverage

| Family | State |
|---|---|
| Restored Mega Torch bat differential after a restart: only the torch registered, parsed `box_bats > 0` over an 800-tick window while `box_mobs` stays `0` over a 400-tick window, room block light `0`, readout agrees before/after quit | tested (e2e phase J2 at `11cd443`, bats **4** / mobs **0** in the default leg; `SELFTEST=persist-torch-bats` `FAIL`/`EXIT:1` at 12 bats) |
| Mega-Torch veto persistence (J2/J3), Dread Lamp ambient-veto + monster differential persistence (J4/J5), child-light persistence (J), chunk-load reconciliation (E3) | tested (default leg green at `11cd443`; `SELFTEST=persist-veto`, `SELFTEST=persist-lamp-veto`, `SELFTEST=persist-lamp-monsters`, `SELFTEST=persist`, `SELFTEST=persist-chunk` `FAIL`/`EXIT:1`) |
| Periodic registry flush lags recent changes until a dirty flush or world close | unchanged recorded limitation; normal restart exact via the close save — not widened here |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |

## Next slice

**Family:** the restored Mega Torch's phantom veto after a restart at `11cd443`
(evidence-only candidate).
**Gap line:** phase J2 proved the restored registry still drives the `potential_spawns`
monster veto and the bat differential after relaunch, but the distinct stamped
`player_spawn_phantoms` hook (`phantom_veto`, monster category against the same restored
registry) is only proven pre-restart (phase H2 at `11cd443`); no parsed assertion ties a
post-restart phantom zero to the restored torch.
**Tier fit:** `logic` — same stamped registry load path (`server_started`/`lights.tsv`) and
the same pure `phantom_veto` rule, no new API; reuse phase H's open-sky insomniac-player arena
(the platform survives in the same world folder) after a relaunch with only the Mega Torch
registered.
**In-game assertion:** after relaunch with only the Mega Torch within 64 blocks of the
insomniac player, the type-filtered `ctl entities 48 minecraft:phantom` count (health `> 0`)
stays `0` over H2's two 5200-tick windows while the no-light H1 control in the same run grows
`> 0`; `SELFTEST=persist-torch-phantom` inverts the phantom assertion to `FAIL`/`EXIT:1`.
Evidence-only if the pure rule stays unchanged — flag to the orchestrator rather than
publishing a version whose only difference is its string.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-review,rust-port (no Rust change — evidence only; ladder run, package bytes unchanged)

## Restored Mega Torch phantom veto after a further restart at `11cd443` (2026-12-11) — evidence only, no version

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), manifest already at
this pin, version **0.2.9 unchanged**. Evidence-only (the 2026-11-21 ruling): phase J2 proved
the restored registry still drives the `potential_spawns` monster veto and the bat
differential after relaunch, but the distinct stamped `player_spawn_phantoms` hook is only
proven pre-restart (phase H2 at `11cd443`). No version bump, no publish and no package change —
the restored torch vetoed phantoms, so the brief's defect-fix condition did not trigger.

**Mechanism (unchanged shipped code).** `server_started` loads `<world>/torchmaster/lights.tsv`
(`src/lib.rs`, `read_lights`); `world_lifecycle` saves it on close; the `player_spawn_phantoms`
hook answers `Some(Deny)` only when the same pure `runtime::phantom_veto` rule (monster
category, radius 64, against the restored registry) holds for the player's block position.

**Harness (evidence only).** `tools/e2e.sh` gained phase **J6** after J5, reusing phase H's
open-sky insomniac-player arena and phase J/J2/J4's restart rigs (no new arena): the Dread Lamp
left in box A by J4 is removed, a Mega Torch is placed at H2's exact spot (490,208,0 — 10
blocks from the player at 480,201,0, inside the artefact's 64), the `/torchmaster` readout
reads `1 blocking light: 1 megatorch`, the game quits and relaunches the same world folder, and
the type-filtered `ctl entities 48 minecraft:phantom` count (health `> 0`, the existing
`phantom_count` helper) is read over two full H2 windows (5200 ticks each) after the relaunch.

**Measured during the run (recorded, not widened here).** `lights.tsv` read back before the
further quit was empty (the periodic-flush lag already recorded for both registry files), the
unconditional close save wrote exactly `minecraft:overworld 490 208 0 megatorch`, and the
post-relaunch readout agreed with the pre-quit readout (`1 megatorch` both times). A normal
restart is exact; only an unclean kill between prune flushes lags, as before.

**Ladder** (slot leases via `build-slot.sh run --job tm-torch-phantom`,
`CARGO_INCREMENTAL=0` by the runner, `BUILD_LOCAL` unset;
`HORIZON_SDK_BASE=…/sdk/11cd443/channel` for check/fits; logs in
`ports/_shared/evidence/torchmaster/repin-11cd443/`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (`--step test`) | **37 passed**, 0 failed (`torch-phantom-test.log`, `EXIT:0`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` (`--step lint`) / `cargo fmt --check` (`--step fmt`) | clean, 0 warnings (`torch-phantom-clippy.log`, `torch-phantom-fmt.log`, `EXIT:0`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (`--step check`) | `torchmaster 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 50103 bytes (`torch-phantom-check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` | `11cd443  made for`, exit 0 (`torch-phantom-fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` | `native-11cd443-6f98e2a8c48e built`, `EXIT:0` (`torch-phantom-native-build.log`) |

**In game on the delivered bytes** (logs in the same evidence dir):

```
PASS: control=4, torch=0, outside=3, after_break=10 monsters; lamp_control=2, lamp=0,
      lamp_outside=4 bats, lamp_box_monsters=70; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 1 -> 0 zombies beside a lit lantern;
      phantom 4 -> 0 near an insomniac player and lamp_phantom=4 (dread lamp);
      siege 3 -> 0 (mega torch) and lamp_siege=2 (dread lamp) zombies in the village;
      restart persistence 14 -> 20 lights after relaunch, 0 after breaking the
      relaunched lantern; restart veto inbox=0 far=9 monsters after relaunch;
      restart torch bats=7 in box A with only the megatorch registered after relaunch
      (mobs 0 at bat arrival); restart lamp veto inbox=0 far=4 bats after second relaunch;
      restart lamp monsters=2 in box A with only the lamp registered after second relaunch;
      restart torch phantom=0 in two 5200-tick windows after a further relaunch
      (first 0, control 4); /torchmaster readouts matched at every phase
EXIT:0
```

- **Default leg** (`e2e-torch-phantom.log`): the H1 no-light control grew **4** phantoms in the
  same run; after the further quit + relaunch with only the restored Mega Torch registered
  (490,208,0, 10 blocks from the insomniac player, readout `1 blocking light: 1 megatorch`
  agreeing with the pre-quit readout), the type-filtered parsed phantom count stayed **0 over
  the first 5200-tick window and 0 over the second 5200-tick window**. All prior phases (siege,
  phantom H1–H3, spawner, pearl, flare, E3, both vetoes, drops, every readout, child-light
  persistence J, Mega-Torch veto persistence J2/J3, torch-bat differential J2, lamp veto
  persistence J4/J5, lamp monster differential J4) stayed green in the same run, including the
  torch-bats leg (7 bats / 0 monsters after relaunch).
- **Counterfactual** (`SELFTEST=persist-torch-phantom`, `e2e-selftest-persist-torch-phantom.log`):
  inverted only the J6 phantom assertion. The kept run reached J6 with the H1 control at **2**,
  saw **0** phantoms in both post-relaunch windows, printed
  `FAIL: SELFTEST: expected phantoms despite the restored torch, saw 0 (first window 0, control 2)`
  and ended **`EXIT:1`** (FAIL inside the gate tail).
- **Renamed legs intact:** E3's chunk-reload assertion stayed green in the default leg, and
  `SELFTEST=persist-chunk` was re-run fresh on this harness
  (`e2e-selftest-persist-chunk.log`): `FAIL: SELFTEST: expected the replaced child to survive
  as a light, saw 0` + `EXIT:1`. The gate also flagged the prior slice's
  `e2e-selftest-persist-veto.log` as truncated with no `EXIT:` in its tail (ending mid-H3);
  that leg was re-run under the current harness and restored to
  `FAIL: SELFTEST: expected a spawn despite the restored torch, saw none` (pre-restart
  control 10) + `EXIT:1`, its J2 assertion intact.
- **Measured flakes:** none in the kept default, J6-counterfactual, persist-chunk or
  restored persist-veto runs — each reached its intended assertion on the first attempt under
  this harness, with all windows at full length (no shortening).

Delivered `torchmaster.hmod` is byte-identical before and after this slice: **50,103 B**,
SHA-256 **`d045b1d698ab5edb0f3ded0b549dd5e9519cb8759dd25f837a6cf7d55beab1b8`** (verified
before and after, and by the registry `check` above). Headless parsed counts only; no
screenshot oracle exists for this leg, so no visual check is claimed.

### Coverage

| Family | State |
|---|---|
| Restored Mega Torch phantom veto after a further restart: only the torch registered within 64 blocks of the insomniac player, type-filtered parsed phantom count stays `0` over two 5200-tick windows post-restart while the H1 control grows `> 0`, readout agrees before/after the quit | tested (e2e phase J6 at `11cd443`, windows **0 / 0** vs control **4** in the default leg; `SELFTEST=persist-torch-phantom` `FAIL`/`EXIT:1` at control 2) |
| Phantom spawn veto pre-restart (H1/H2/H3), Mega-Torch veto + bat differential persistence (J2/J3), Dread Lamp ambient-veto + monster differential persistence (J4/J5), child-light persistence (J), chunk-load reconciliation (E3) | tested (default leg green at `11cd443`; `SELFTEST=phantom`, `SELFTEST=phantom-lamp`, `SELFTEST=persist-veto`, `SELFTEST=persist-torch-bats`, `SELFTEST=persist-lamp-veto`, `SELFTEST=persist-lamp-monsters`, `SELFTEST=persist`, `SELFTEST=persist-chunk` `FAIL`/`EXIT:1`) |
| Periodic registry flush lags recent changes until a dirty flush or world close (measured above: pre-quit `lights.tsv` empty, close save exact) | unchanged recorded limitation; normal restart exact via the close save — not widened here |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |

## Next slice

**Family:** the restored Dread Lamp's phantom differential after a further restart at
`11cd443` (evidence-only candidate).
**Gap line:** phase J6 proved the restored Mega Torch vetoes phantoms post-restart and H3
proved pre-restart that a Dread Lamp never vetoes a phantom (`phantom_veto` matches the
`monster` category only), but no parsed assertion ties a `> 0` post-restart phantom count to a
phase with only the restored Dread Lamp registered within 64 blocks of the insomniac player.
**Tier fit:** `logic` — same stamped registry load path (`server_started`/`lights.tsv`), the
same pure `phantom_veto` rule and phase H/J6 rigs; no new API.
**In-game assertion:** after a relaunch with only the Dread Lamp at H2's spot (490,208,0), the
type-filtered `ctl entities 48 minecraft:phantom` count (health `> 0`) grows `> 0` within a
5200-tick window while the H1 control in the same run also grows `> 0`;
`SELFTEST=persist-lamp-phantom` inverts the phantom assertion to `FAIL`/`EXIT:1`.
Evidence-only if the pure rule stays unchanged — flag to the orchestrator rather than
publishing a version whose only difference is its string.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-review,rust-port (no Rust change — evidence only; ladder run, package bytes unchanged)

## Restored Dread Lamp phantom differential after a further restart at `11cd443` (2026-12-11) — evidence only, no version

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), manifest already at
this pin, version **0.2.9 unchanged**. Evidence-only (the 2026-11-21 ruling): phase J6 proved
the restored Mega Torch vetoes phantoms post-restart and H3 proved pre-restart that a Dread
Lamp never vetoes a phantom, but no parsed `> 0` post-restart phantom count was tied to a
phase with only the restored lamp within 64 blocks of the insomniac player. No version bump,
no publish and no package change — the restored lamp did not veto phantoms, so the brief's
defect-fix condition did not trigger.

**Mechanism (unchanged shipped code).** `server_started` loads `<world>/torchmaster/lights.tsv`
(`src/lib.rs`, `read_lights`); `world_lifecycle` saves it on close; the `player_spawn_phantoms`
hook answers `Some(Deny)` only when the same pure `runtime::phantom_veto` rule (monster
category, radius 64, against the restored registry) holds for the player's block position. A
Dread Lamp's friendly-category list never matches `monster`, so the restored lamp leaves the
vanilla phantom draw untouched.

**Harness (evidence only).** `tools/e2e.sh` gained phase **J7** after J6, reusing phase H's
open-sky insomniac-player arena and phase J/J2/J4/J6's restart rigs (no new arena): the Mega
Torch J6 left at H2's spot (490,208,0) is removed, a Dread Lamp is placed there as the only
registered light, the `/torchmaster` readout reads `1 blocking light: 1 dreadlamp`, the game
quits and relaunches the same world folder, and the type-filtered
`ctl entities 48 minecraft:phantom` count (health `> 0`, the existing `phantom_count` /
`wait_for_phantoms` helpers) must grow `> 0` within a 5200-tick window after the relaunch
while the H1 no-light control in the same run also grows `> 0`. The J4/J5 post-restart
monster/bat shape is intact in the same run (lamp monsters `12`, bats `0` inbox / `8` far).

**Measured during the run (recorded, not widened here).** `lights.tsv` read back before the
further quit still named the J6 Mega Torch (`minecraft:overworld 490 208 0 megatorch`, the
periodic-flush lag already recorded for both registry files) while the in-memory readout
already read `1 dreadlamp`; the unconditional close save wrote exactly
`minecraft:overworld 490 208 0 dreadlamp`, and the post-relaunch readout agreed with the
pre-quit readout (`1 dreadlamp` both times). A normal restart is exact; only an unclean kill
between prune flushes lags, as before.

**Ladder** (slot leases via `build-slot.sh run --job tm-lamp-phantom`,
`CARGO_INCREMENTAL=0` by the runner, `BUILD_LOCAL` unset;
`HORIZON_SDK_BASE=…/sdk/11cd443/channel` for check/fits; logs in
`ports/_shared/evidence/torchmaster/repin-11cd443/`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (`--step test`) | **37 passed**, 0 failed (`lamp-phantom-test.log`, `EXIT:0`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` (`--step lint`) / `cargo fmt --check` (`--step fmt`) | clean, 0 warnings (`lamp-phantom-clippy.log`, `lamp-phantom-fmt.log`, `EXIT:0`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (`--step check`) | `torchmaster 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 50103 bytes (`lamp-phantom-check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` | `11cd443  made for`, exit 0 (`lamp-phantom-fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` | `native-11cd443-6f98e2a8c48e built`, `EXIT:0` (`lamp-phantom-native-build.log`) |

**In game on the delivered bytes** (logs in the same evidence dir):

```
PASS: control=7, torch=0, outside=2, after_break=4 monsters; lamp_control=8, lamp=0,
      lamp_outside=9 bats, lamp_box_monsters=45; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 3 -> 0 zombies beside a lit lantern;
      phantom 2 -> 0 near an insomniac player and lamp_phantom=3 (dread lamp);
      siege 1 -> 0 (mega torch) and lamp_siege=3 (dread lamp) zombies in the village;
      restart persistence 14 -> 20 lights after relaunch, 0 after breaking the
      relaunched lantern; restart veto inbox=0 far=13 monsters after relaunch;
      restart torch bats=7 in box A with only the megatorch registered after relaunch
      (mobs 0 at bat arrival); restart lamp veto inbox=0 far=8 bats after second relaunch;
      restart lamp monsters=12 in box A with only the lamp registered after second relaunch;
      restart torch phantom=0 in two 5200-tick windows after a further relaunch
      (first 0, control 2); restart lamp phantom=1 within a 5200-tick window after a
      further relaunch (control 2); /torchmaster readouts matched at every phase
EXIT:0
```

- **Default leg** (`e2e-lamp-phantom.log`): the H1 no-light control grew **2** phantoms in the
  same run; after the further quit + relaunch with only the restored Dread Lamp registered
  (490,208,0, 10 blocks from the insomniac player at 480,201,0, readout
  `1 blocking light: 1 dreadlamp` agreeing with the pre-quit readout and with the close-saved
  `lights.tsv` line `490 208 0 dreadlamp`), the type-filtered parsed phantom count grew to
  **1 after 1500 ticks of the 5200-tick window**. All prior phases (siege, phantom H1–H3,
  spawner, pearl, flare, E3, both vetoes, drops, every readout, child-light persistence J,
  Mega-Torch veto persistence J2/J3, torch-bat differential J2, lamp veto persistence
  J4/J5, lamp monster differential J4, torch-phantom persistence J6) stayed green in the
  same run, including the J6 leg (0 phantoms in both windows with the restored torch).
- **Counterfactual** (`SELFTEST=persist-lamp-phantom`, `e2e-selftest-persist-lamp-phantom.log`):
  inverted only the J7 phantom assertion. The kept run reached J7 with the H1 control at
  **3**, saw **3** phantoms after 1900 ticks of the 5200-tick window with only the restored
  lamp, printed
  `FAIL: SELFTEST: expected the restored Dread Lamp to veto phantoms (0 phantoms), saw 3 vs control 3`
  and ended **`EXIT:1`** (FAIL inside the gate tail).
- **Renamed legs intact:** E3's chunk-reload assertion stayed green in the default leg, and
  `SELFTEST=persist-chunk` was re-run fresh on this harness
  (`e2e-selftest-persist-chunk.log`): `FAIL: SELFTEST: expected the replaced child to survive
  as a light, saw 0` + `EXIT:1`. The prior slice's `e2e-selftest-persist-veto.log` was likewise
  re-run fresh and restored to
  `FAIL: SELFTEST: expected a spawn despite the restored torch, saw none` (pre-restart
  control 3) + `EXIT:1`, its J2 assertion intact.
- **Measured flakes:** none in the kept default, J7-counterfactual, persist-chunk or restored
  persist-veto logs — each reached its intended assertion with the 5200-tick windows at full
  length (no shortening; the `wait_for_phantoms` poll stops at the first `> 0`, as in H1/H3).

Delivered `torchmaster.hmod` is byte-identical before and after this slice: **50,103 B**,
SHA-256 **`d045b1d698ab5edb0f3ded0b549dd5e9519cb8759dd25f837a6cf7d55beab1b8`** (verified
before and after, and by the registry `check` above). Headless parsed counts only; no
screenshot oracle exists for this leg, so no visual check is claimed.

### Coverage

| Family | State |
|---|---|
| Restored Dread Lamp phantom differential after a further restart: only the lamp registered within 64 blocks of the insomniac player, type-filtered parsed phantom count grows `> 0` within a 5200-tick window post-restart while the H1 control grows `> 0`, readout agrees before/after the quit | tested (e2e phase J7 at `11cd443`, lamp **1** after 1500 ticks vs control **2** in the default leg; `SELFTEST=persist-lamp-phantom` `FAIL`/`EXIT:1` at 3 vs control 3) |
| Phantom vetoes pre-restart (H1/H2/H3) and restored-torch phantom veto post-restart (J6), Mega-Torch veto + bat differential persistence (J2/J3), Dread Lamp ambient-veto + monster differential persistence (J4/J5), child-light persistence (J), chunk-load reconciliation (E3) | tested (default leg green at `11cd443`; `SELFTEST=phantom`, `SELFTEST=phantom-lamp`, `SELFTEST=persist-torch-phantom`, `SELFTEST=persist-veto`, `SELFTEST=persist-torch-bats`, `SELFTEST=persist-lamp-veto`, `SELFTEST=persist-lamp-monsters`, `SELFTEST=persist`, `SELFTEST=persist-chunk` `FAIL`/`EXIT:1`) |
| Periodic registry flush lags recent changes until a dirty flush or world close (measured above: pre-quit `lights.tsv` still named the removed torch, close save exact) | unchanged recorded limitation; normal restart exact via the close save — not widened here |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |

## Next slice

**Family:** the restored Mega Torch's village-siege veto after a further restart at
`11cd443` (evidence-only candidate).
**Gap line:** phases J2/J6 proved the restored registry still drives the `potential_spawns`
monster veto and the stamped `player_spawn_phantoms` veto after relaunch, but the distinct
stamped `village_siege` hook (`siege_veto`, Mega Torch only, radius 64) is only proven
pre-restart (phase I2 at `11cd443`); no parsed assertion ties a post-restart siege zero to
the restored torch.
**Tier fit:** `logic` — same stamped registry load path (`server_started`/`lights.tsv`) and
the same pure `siege_veto` rule; reuse phase I's open-sky village arena (the platform and
bells survive in the same world folder) after a relaunch with only the Mega Torch
registered at I2's spot (640,201,4).
**In-game assertion:** place the Mega Torch at 640,201,4 as the only registered light, quit
and relaunch the same world, then trigger a siege with phase I's night reset and assert the
type-filtered `ctl entities 16 minecraft:zombie` count stays `0` over the I2 window
(1800 ticks) while the no-light I1 control in the same run grows `> 0`;
`SELFTEST=persist-torch-siege` inverts the siege assertion to `FAIL`/`EXIT:1`.
Evidence-only if the pure rule stays unchanged — flag to the orchestrator rather than
publishing a version whose only difference is its string.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-review,rust-port (no Rust change — evidence only; ladder run, package bytes unchanged)

## Restored Mega Torch village-siege veto after a further restart at `11cd443` (2026-12-11) — evidence only, no version

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), manifest already at
this pin, version **0.2.9 unchanged**. Evidence-only (the 2026-11-21 ruling): phases J2/J6
proved the restored registry still drives the `potential_spawns` monster veto and the stamped
`player_spawn_phantoms` veto after relaunch, but the distinct stamped `village_siege` hook
(`siege_veto`, Mega Torch only, radius 64) was only proven pre-restart (phase I2). No version
bump, no publish and no package change — the restored torch vetoed the siege, so the brief's
defect-fix condition did not trigger.

**Mechanism (unchanged shipped code).** `server_started` loads `<world>/torchmaster/lights.tsv`
(`src/lib.rs`, `read_lights`); `world_lifecycle` saves it on close; the `village_siege` hook
answers `Flow::Cancel` only when the same pure `runtime::siege_veto` rule (any Mega Torch in
the same dimension within `SIEGE_RADIUS = RADIUS = 64` brackets the attempted spawn, never a
Dread Lamp) holds against the restored registry.

**Harness (evidence only).** `tools/e2e.sh` gained phase **J8** after J7, reusing phase I's
open-sky village arena (`zombie_count` over a 16-block type-filtered read, `siege_night`
night reset via noon-and-back) and phase J/J2/J4/J6/J7's restart rigs (no new arena): the
Dread Lamp J7 left at H2's spot (490,208,0) is removed, a Mega Torch is placed at I2's exact
spot (640,201,4) as the only registered light, the `/torchmaster` readout reads
`1 blocking light: 1 megatorch`, the game quits and relaunches the same world folder, and
after the I claim period (900 ticks, as phase I) the type-filtered
`ctl entities 16 minecraft:zombie` count is read over the I2 1800-tick window after the
night reset while the I1 no-light control in the same run grew `> 0`.

**Measured during the run (recorded, not widened here).** `lights.tsv` read back before the
further quit was empty (the periodic-flush lag already recorded for both registry files) while
the readout already read `1 megatorch`; the unconditional close save wrote exactly
`minecraft:overworld 640 201 4 megatorch`, and the post-relaunch readout agreed with the
pre-quit readout (`1 megatorch` both times). A normal restart is exact; only an unclean kill
between prune flushes lags, as before.

**Ladder** (slot leases via `build-slot.sh run --job tm-torch-siege`,
`CARGO_INCREMENTAL=0` by the runner, `BUILD_LOCAL` unset;
`HORIZON_SDK_BASE=…/sdk/11cd443/channel` for check/fits; logs in
`ports/_shared/evidence/torchmaster/repin-11cd443/`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (`--step test`) | **37 passed**, 0 failed (`torch-siege-test.log`, `EXIT:0`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` (`--step lint`) / `cargo fmt --check` (`--step fmt`) | clean, 0 warnings (`torch-siege-clippy.log`, `torch-siege-fmt.log`, `EXIT:0`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (`--step check`) | `torchmaster 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 50103 bytes (`torch-siege-check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` | `11cd443  made for`, exit 0 (`torch-siege-fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` | `native-11cd443-8424f769a9d7 built`, `EXIT:0` (`torch-siege-native-build.log`) |

**In game on the delivered bytes** (logs in the same evidence dir):

```
PASS: control=6, torch=0, outside=2, after_break=10 monsters; lamp_control=4, lamp=0,
      lamp_outside=4 bats, lamp_box_monsters=69; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 3 -> 0 zombies beside a lit lantern;
      phantom 1 -> 0 near an insomniac player and lamp_phantom=1 (dread lamp);
      siege 2 -> 0 (mega torch) and lamp_siege=1 (dread lamp) zombies in the village;
      restart persistence 14 -> 22 lights after relaunch, 0 after breaking the
      relaunched lantern; restart veto inbox=0 far=18 monsters after relaunch;
      restart torch bats=4 in box A with only the megatorch registered after relaunch
      (mobs 0 at bat arrival); restart lamp veto inbox=0 far=4 bats after second relaunch;
      restart lamp monsters=5 in box A with only the lamp registered after second relaunch;
      restart torch phantom=0 in two 5200-tick windows after a further relaunch
      (first 0, control 1); restart lamp phantom=1 within a 5200-tick window after a
      further relaunch (control 1); restart torch siege=0 in the 1800-tick window after a
      further relaunch (control 2); /torchmaster readouts matched at every phase
EXIT:0
```

- **Default leg** (`e2e-torch-siege.log`): the I1 no-light control grew **2** zombies in the
  same run; after the further quit + relaunch with only the restored Mega Torch registered
  (640,201,4, readout `1 blocking light: 1 megatorch` agreeing with the pre-quit readout and
  with the close-saved `lights.tsv` line `640 201 4 megatorch`), the type-filtered parsed
  zombie count stayed **0 over the full 1800-tick I2 window** after `siege_night`. All prior
  phases (siege I1–I3, phantom H1–H3, spawner, pearl, flare, E3, both vetoes, drops, every
  readout, child-light persistence J, Mega-Torch veto persistence J2/J3, torch-bat
  differential J2, lamp veto persistence J4/J5, lamp monster differential J4, torch-phantom
  persistence J6, lamp-phantom differential J7) stayed green in the same run.
- **Counterfactual** (`SELFTEST=persist-torch-siege`, `e2e-selftest-persist-torch-siege.log`):
  inverted only the J8 siege assertion. The kept run reached J8 with the I1 control at **1**,
  saw **0** zombies in the 1800-tick post-relaunch window, printed
  `FAIL: SELFTEST: expected the raid to continue despite the restored torch, saw 0 vs control 1`
  and ended **`EXIT:1`** (FAIL inside the gate tail).
- **Measured flake (recorded, not widened):** the first attempt at the counterfactual leg
  died in the stochastic I3 lamp-siege windows (`FAIL: the Dread Lamp vetoed a siege (1 -> 0)`
  after three 900-tick windows, no J8 lines; its log was overwritten by the retry above, the
  pattern earlier slices recorded). The kept run reached J8 cleanly, at full window lengths,
  with every assertion unchanged and no window shortened. The default leg needed no retry.
- **Renamed legs intact:** E3's chunk-reload assertion stayed green in the default leg, and
  `SELFTEST=persist-chunk` was re-run fresh on this harness
  (`e2e-selftest-persist-chunk.log`): `FAIL: SELFTEST: expected the replaced child to survive
  as a light, saw 0` + `EXIT:1`. The lamp/torch phantom legs were likewise re-run fresh:
  `SELFTEST=persist-torch-phantom` (`e2e-selftest-persist-torch-phantom.log`) saw
  `FAIL: SELFTEST: expected phantoms despite the restored torch, saw 0 (first window 0, control 3)`
  + `EXIT:1`, and `SELFTEST=persist-lamp-phantom` (`e2e-selftest-persist-lamp-phantom.log`) saw
  `FAIL: SELFTEST: expected the restored Dread Lamp to veto phantoms (0 phantoms), saw 1 vs control 1`
  + `EXIT:1`. The gate also flagged the prior slice's `e2e-selftest-persist-veto.log` as
  truncated with no `EXIT:` in its tail (ending mid-H3); that leg was re-run under the current
  harness and restored to
  `FAIL: SELFTEST: expected a spawn despite the restored torch, saw none` (pre-restart
  control 9) + `EXIT:1`, its J2 assertion intact.

Delivered `torchmaster.hmod` is byte-identical before and after this slice: **50,103 B**,
SHA-256 **`d045b1d698ab5edb0f3ded0b549dd5e9519cb8759dd25f837a6cf7d55beab1b8`** (verified
before and after, and by the registry `check` above). Headless parsed counts only; no
screenshot oracle exists for this leg, so no visual check is claimed.

### Coverage

| Family | State |
|---|---|
| Restored Mega Torch village-siege veto after a further restart: only the torch registered at I2's spot within 64 blocks of the attempted spawn, night-reset trigger, type-filtered parsed zombie count stays `0` over the 1800-tick I2 window post-restart while the I1 control grows `> 0`, readout agrees before/after the quit | tested (e2e phase J8 at `11cd443`, siege **0** vs control **2** in the default leg; `SELFTEST=persist-torch-siege` `FAIL`/`EXIT:1` at control 1) |
| Village-siege vetoes pre-restart (I1/I2/I3), restored torch/lamp phantom vetoes and differentials post-restart (J6/J7), Mega-Torch veto + bat differential persistence (J2/J3), Dread Lamp ambient-veto + monster differential persistence (J4/J5), child-light persistence (J), chunk-load reconciliation (E3) | tested (default leg green at `11cd443`; `SELFTEST=siege`, `SELFTEST=siege-lamp`, `SELFTEST=persist-torch-phantom`, `SELFTEST=persist-lamp-phantom`, `SELFTEST=persist-veto`, `SELFTEST=persist-torch-bats`, `SELFTEST=persist-lamp-veto`, `SELFTEST=persist-lamp-monsters`, `SELFTEST=persist`, `SELFTEST=persist-chunk` `FAIL`/`EXIT:1`) |
| Periodic registry flush lags recent changes until a dirty flush or world close (measured above: pre-quit `lights.tsv` empty, close save exact) | unchanged recorded limitation; normal restart exact via the close save — not widened here |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |

## Next slice

**Family:** the restored Dread Lamp's village-siege differential after a further restart at
`11cd443` (evidence-only candidate).
**Gap line:** phase J8 proved the restored Mega Torch vetoes a siege post-restart and I3
proved pre-restart that a Dread Lamp never vetoes one (`siege_veto` matches a Mega Torch
only; the artefact's `DreadLampEntityBlockingLight.shouldBlockVillageZombieRaid` returns
false unconditionally), but no parsed assertion ties a `> 0` post-restart siege count to a
phase with only the restored Dread Lamp registered at I2's spot (640,201,4).
**Tier fit:** `logic` — same stamped registry load path (`server_started`/`lights.tsv`), the
same pure `siege_veto` rule and phase I/J8 rigs; no new API.
**In-game assertion:** after a relaunch with only the Dread Lamp at 640,201,4, trigger a
siege with phase I's night reset and assert the type-filtered
`ctl entities 16 minecraft:zombie` count grows `> 0` within the I1/I3 window discipline
(three 900-tick windows) while the I1 control in the same run also grows `> 0`;
`SELFTEST=persist-lamp-siege` inverts the siege assertion to `FAIL`/`EXIT:1`.
Evidence-only if the pure rule stays unchanged — flag to the orchestrator rather than
publishing a version whose only difference is its string.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (no Rust change — evidence only; ladder run, package bytes unchanged)

## Restored Dread Lamp village-siege differential after one more restart at `11cd443` (2026-12-11) — evidence only, no version

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), manifest already at
this pin, version **0.2.9 unchanged**. Evidence-only (the 2026-11-21 ruling): phase J8 proved
the restored Mega Torch vetoes a siege post-restart and I3 proved pre-restart that a Dread Lamp
never vetoes one, but no parsed assertion tied a `> 0` post-restart siege count to a phase with
only the restored Dread Lamp registered at I2's spot (640,201,4). No version bump, no publish
and no package change — the restored lamp did not veto the siege, so the brief's defect-fix
condition did not trigger.

**Mechanism (unchanged shipped code).** `server_started` loads `<world>/torchmaster/lights.tsv`
(`src/lib.rs`, `read_lights`); `world_lifecycle` saves it on close; the `village_siege` hook
answers `Flow::Cancel` only when the same pure `runtime::siege_veto` rule (any Mega Torch in
the same dimension within `SIEGE_RADIUS = RADIUS = 64` brackets the attempted spawn, never a
Dread Lamp) holds against the restored registry.

**Harness (evidence only).** `tools/e2e.sh` gained phase **J9** after J8, reusing phase I's
open-sky village arena (`zombie_count` over a 16-block type-filtered read, `siege_night`
night reset via noon-and-back) and phase J/J2/J4/J6/J7/J8's restart rigs (no new arena): the
Mega Torch J8 left at I2's spot (640,201,4) is removed, a Dread Lamp is placed there as the
only registered light, the `/torchmaster` readout reads `1 blocking light: 1 dreadlamp`, the
game quits and relaunches the same world folder, block/readout/villagers are re-verified, the
I claim period (900 ticks, as phase I) is re-run, and the type-filtered
`ctl entities 16 minecraft:zombie` count must grow `> 0` within the I1/I3 discipline verbatim
(three 900-tick windows, polling every 100 ticks, each opened by a `siege_night` reset) while
the I1 no-light control in the same run grew `> 0`. `SELFTEST=persist-lamp-siege` inverts only
that assertion; the E3/`persist-chunk`, J/`persist`, J2/J3/`persist-veto`,
J2/`persist-torch-bats`, J4/J5/`persist-lamp-veto` + `persist-lamp-monsters`,
J6/`persist-torch-phantom`, J7/`persist-lamp-phantom`, J8/`persist-torch-siege` and
I/`siege` + `siege-lamp` legs are untouched.

**Measured during the run (recorded, not widened here).** `lights.tsv` read back before the
further quit still named the J8 Mega Torch (`minecraft:overworld 640 201 4 megatorch`, the
periodic-flush lag already recorded for both registry files) while the in-memory readout
already read `1 dreadlamp`; the unconditional close save wrote exactly
`minecraft:overworld 640 201 4 dreadlamp`, and the post-relaunch readout agreed with the
pre-quit readout (`1 dreadlamp` both times). A normal restart is exact; only an unclean kill
between prune flushes lags, as before.

**Ladder** (slot leases via `build-slot.sh run --job tm-lamp-siege`,
`CARGO_INCREMENTAL=0` by the runner, `BUILD_LOCAL` unset — the compile steps forwarded to the
remote runner, test/check/fits and the e2e legs ran in local slots;
`HORIZON_SDK_BASE=…/sdk/11cd443/channel` for check/fits; logs in
`ports/_shared/evidence/torchmaster/repin-11cd443/`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (`--step test`) | **37 passed**, 0 failed (`lamp-siege-test.log`, `EXIT:0`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` (`--step lint`) / `cargo fmt --check` (`--step fmt`) | clean, 0 warnings (`lamp-siege-clippy.log`, `lamp-siege-fmt.log`, `EXIT:0`; see the clippy wrapper flake below) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (`--step check`) | `torchmaster 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 50103 bytes (`lamp-siege-check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` | `11cd443  made for`, exit 0 (`lamp-siege-fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` | `native-11cd443-8424f769a9d7 built`, `EXIT:0` (`lamp-siege-native-build.log`) |

**In game on the delivered bytes** (logs in the same evidence dir):

```
PASS: control=6, torch=0, outside=4, after_break=8 monsters; lamp_control=8, lamp=0,
      lamp_outside=4 bats, lamp_box_monsters=70; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 3 -> 0 zombies beside a lit lantern;
      phantom 3 -> 0 near an insomniac player and lamp_phantom=3 (dread lamp);
      siege 1 -> 0 (mega torch) and lamp_siege=3 (dread lamp) zombies in the village;
      restart persistence 14 -> 20 lights after relaunch, 0 after breaking the
      relaunched lantern; restart veto inbox=0 far=6 monsters after relaunch;
      restart torch bats=8 in box A with only the megatorch registered after relaunch
      (mobs 0 at bat arrival); restart lamp veto inbox=0 far=4 bats after second relaunch;
      restart lamp monsters=7 in box A with only the lamp registered after second relaunch;
      restart torch phantom=0 in two 5200-tick windows after a further relaunch
      (first 0, control 3); restart lamp phantom=3 within a 5200-tick window after a
      further relaunch (control 3); restart torch siege=0 in the 1800-tick window after a
      further relaunch (control 1); restart lamp siege=1 within the three-window
      (900-tick) discipline after one more relaunch (control 1);
      /torchmaster readouts matched at every phase
EXIT:0
```

- **Default leg** (`e2e-lamp-siege.log`): the I1 no-light control grew **1** zombie in the
  same run; after one more quit + relaunch with only the restored Dread Lamp registered
  (640,201,4, readout `1 blocking light: 1 dreadlamp` agreeing with the pre-quit readout and
  with the close-saved `lights.tsv` line `640 201 4 dreadlamp`), the type-filtered parsed
  zombie count grew to **1 zombie in window 1, after 400 ticks of the first 900-tick
  window**. All prior phases (siege I1–I3, phantom H1–H3, spawner, pearl, flare, E3, both
  vetoes, drops, every readout, child-light persistence J, Mega-Torch veto persistence
  J2/J3, torch-bat differential J2, lamp veto persistence J4/J5, lamp monster differential
  J4, torch-phantom persistence J6, lamp-phantom differential J7, torch-siege persistence
  J8) stayed green in the same run.
- **Counterfactual** (`SELFTEST=persist-lamp-siege`,
  `e2e-selftest-persist-lamp-siege.log`): inverted only the J9 siege assertion. The kept run
  reached J9 with the I1 control at **1**, saw **1** zombie in window 1 after 300 ticks with
  only the restored lamp, printed
  `FAIL: SELFTEST: expected the restored Dread Lamp to veto the raid (0 zombies), saw 1 vs control 1`
  and ended **`EXIT:1`** (FAIL inside the gate tail).
- **Measured flakes (recorded, not widened; attempts kept, full windows, no assertion
  weakened):** (1) the first clippy attempt's remote wrapper failed after the compile itself
  finished clean (`Finished`, slot released exit 0, then a transient
  `remote-slot.sh:228` syntax error in the synced copy, wrapper `EXIT:2`); the immediate
  retry at the same command was clean (`EXIT:0`, 0 warnings). (2) The restored
  `persist-veto` leg (below) flaked once in the stochastic H3 phantom windows
  (`FAIL: the Dread Lamp vetoed phantoms (2 -> 0)`, its log overwritten by the retry). The
  default leg and the J9 counterfactual each needed no retry.
- **Renamed legs intact:** E3's chunk-reload assertion stayed green in the default leg; the
  `persist-chunk`, `persist-torch-phantom` and `persist-lamp-phantom` logs remain
  `FAIL` + `EXIT:1` under the gate (not re-run fresh this slice). The gate flagged the prior
  `e2e-selftest-persist-veto.log` as truncated with no `EXIT:` in its tail (the stale
  2026-12-10 copy again); that leg was re-run under the current harness and restored to
  `FAIL: SELFTEST: expected a spawn despite the restored torch, saw none` (pre-restart
  control 7) + `EXIT:1`, its J2 assertion intact.

Delivered `torchmaster.hmod` is byte-identical before and after this slice: **50,103 B**,
SHA-256 **`d045b1d698ab5edb0f3ded0b549dd5e9519cb8759dd25f837a6cf7d55beab1b8`** (verified
before and after, and by the registry `check` above). Headless parsed counts only; no
screenshot oracle exists for this leg, so no visual check is claimed.

### Coverage

| Family | State |
|---|---|
| Restored Dread Lamp village-siege differential after one more restart: only the lamp registered at I2's spot, night-reset trigger, type-filtered parsed zombie count grows `> 0` within the I1/I3 three-window (900-tick) discipline post-restart while the I1 control grows `> 0`, readout agrees before/after the quit | tested (e2e phase J9 at `11cd443`, lamp siege **1** (window 1, 400 ticks) vs control **1** in the default leg; `SELFTEST=persist-lamp-siege` `FAIL`/`EXIT:1` at 1 vs control 1) |
| Village-siege vetoes pre-restart (I1/I2/I3) and restored-torch siege veto post-restart (J8), restored torch/lamp phantom vetoes and differentials post-restart (J6/J7), Mega-Torch veto + bat differential persistence (J2/J3), Dread Lamp ambient-veto + monster differential persistence (J4/J5), child-light persistence (J), chunk-load reconciliation (E3) | tested (default leg green at `11cd443`; `SELFTEST=siege`, `SELFTEST=siege-lamp`, `SELFTEST=persist-torch-siege`, `SELFTEST=persist-torch-phantom`, `SELFTEST=persist-lamp-phantom`, `SELFTEST=persist-veto`, `SELFTEST=persist-torch-bats`, `SELFTEST=persist-lamp-veto`, `SELFTEST=persist-lamp-monsters`, `SELFTEST=persist`, `SELFTEST=persist-chunk` `FAIL`/`EXIT:1`) |
| Periodic registry flush lags recent changes until a dirty flush or world close (measured above: pre-quit `lights.tsv` still named the removed torch, close save exact) | unchanged recorded limitation; normal restart exact via the close save — not widened here |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |

## Next slice

**Family:** the feral lantern's spawner-quietening after a world restart at `11cd443`
(evidence-only candidate).
**Gap line:** phase G proved pre-restart that a lit Feral Flare Lantern's invisible light
quietens a zombie spawner beside it (type-filtered zombie count drops), and phase J proved
the lantern's child lights and registry survive a restart, but no parsed assertion ties the
spawner differential to a post-restart phase with the restored lantern and spawner in place.
**Tier fit:** `logic` — same stamped registry load path (`server_started`/`flares.tsv`,
chunk-load reconciliation) and the G/J rigs; no new API.
**In-game assertion:** place the zombie spawner and lantern as in G2, quit and relaunch the
same world, re-verify both blocks and the child-light count, then assert the type-filtered
`ctl entities 16 minecraft:zombie` count beside the restored lit lantern stays strictly
below the dark-spawner count from the same run over the G 400-tick window;
`SELFTEST=persist-spawner` inverts the spawner assertion to `FAIL`/`EXIT:1`.
Evidence-only if the pure rule stays unchanged — flag to the orchestrator rather than
publishing a version whose only difference is its string.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (no Rust change — evidence only; ladder run, package bytes unchanged)

## Restored lit lantern spawner-quietening after one more restart at `11cd443` (2026-12-11) — evidence only, no version

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), version **0.2.9 unchanged**.
Evidence-only (the 2026-11-21 ruling): no version bump, no publish and no package change — phase G
proved pre-restart that a lit Feral Flare Lantern quietens a zombie spawner beside it and phase J
proved its child lights/registry survive a restart, but no parsed assertion tied the spawner
differential to a post-restart phase. `tools/e2e.sh` gained phase **J10** after J9, reusing the G
spawner rig and the J restart rig verbatim (no new arena): the Dread Lamp J9 left at I2's spot is
removed so no blocking light is registered, the G dark/lit differential is verified pre-restart in
box A over the G 400-tick windows, the same world is quit and relaunched, the spawner/lantern
blocks, the child-light count and the `/torchmaster` readout are re-verified, and the G 400-tick
lit window is re-run beside the restored lit lantern. The restored-lit count must stay strictly
below both the pre-restart dark count from the same run and a post-restart dark recount (lantern
removed, fresh spawner at the same cell — the G1 fresh-spawner condition).

**Ladder** (slot leases via `build-slot.sh run --job tm-persist-spawner`, `CARGO_INCREMENTAL=0`,
`BUILD_LOCAL` unset; logs in `ports/_shared/evidence/torchmaster/repin-11cd443/`). Measured route
from the log heads, stated honestly: test, clippy, fmt, check and fits all show
`build-slot: forwarding … to the remote runner`; the two e2e legs show a local slot
(`build-slot: slot N/5 job=e2e-torchmaster step=e2e`, no forwarding line);
`HORIZON_SDK_BASE=…/sdk/11cd443/channel` for check/fits.

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (`--step test`, forwarded remote) | **37 passed**, 0 failed (`persist-spawner-test.log`, `EXIT:0`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` / `cargo fmt --check` (forwarded remote) | clean, 0 warnings (`persist-spawner-clippy.log`, `persist-spawner-fmt.log`, `EXIT:0`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (forwarded remote) | `torchmaster 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 50103 bytes (`persist-spawner-check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` (forwarded remote) | `11cd443  made for`, exit 0 (`persist-spawner-fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` | `native-11cd443-8424f769a9d7 built`, `EXIT:0` (`persist-spawner-native-build.log`) |

**In game on the delivered bytes** (`tools/e2e.sh`, phase J10; logs in the same evidence dir):

```
PASS: control=4, torch=0, outside=4, after_break=4 monsters; lamp_control=8, lamp=0,
      lamp_outside=8 bats, lamp_box_monsters=69; drops torch=1 lamp=1 control=1;
      flare=7 lights, after break 0, stone control 0;
      pearl 3 -> 0 lights for damage 0 -> 3, vanilla cell 2 -> 2 for damage 3;
      spawner 3 -> 0 zombies beside a lit lantern;
      phantom 2 -> 0 near an insomniac player and lamp_phantom=2 (dread lamp);
      siege 1 -> 0 (mega torch) and lamp_siege=3 (dread lamp) zombies in the village;
      restart persistence 14 -> 20 lights after relaunch, 0 after breaking the relaunched lantern;
      restart veto inbox=0 far=8 monsters after relaunch;
      restart torch bats=4 in box A with only the megatorch registered after relaunch (mobs 0 at bat arrival);
      restart lamp veto inbox=0 far=8 bats after second relaunch;
      restart lamp monsters=8 in box A with only the lamp registered after second relaunch;
      restart torch phantom=0 in two 5200-tick windows after a further relaunch (first 0, control 2);
      restart lamp phantom=3 within a 5200-tick window after a further relaunch (control 2);
      restart torch siege=0 in the 1800-tick window after a further relaunch (control 1);
      restart lamp siege=1 within the three-window (900-tick) discipline after one more relaunch (control 1);
      restart spawner lit=0 vs dark pre=5 post=1 zombies in the G 400-tick windows after one more relaunch (pre-restart lit 0, children 31 -> 33);
      /torchmaster readouts matched at every phase
EXIT:0
```

- **Default leg** (`e2e-persist-spawner.log`): pre-restart dark spawner **5** zombies, beside a lit
  lantern **0** (G differential, 400-tick windows); before the quit, invisible lights **31** and
  readout `torchmaster: no blocking lights`; after the relaunch both blocks re-verified
  (`minecraft:spawner`, `torchmaster:feral_flare_lantern`), invisible lights **33** (lantern block
  light at the spawner `d` hex = 13), readout agreeing pre/post quit. Post-restart beside the
  restored lit lantern: **0** zombies — strictly below the pre-restart dark **5** and below the
  post-restart dark recount **1** (lantern removed, fresh spawner, same G 400-tick window), so the
  restored-lit zero is not vacuous. Type-filtered parsed `ctl entities 16 minecraft:zombie`
  counts throughout; all prior phases (J8/J9 and every earlier leg) stayed green in the same run.
- **Counterfactual** (`SELFTEST=persist-spawner`, `e2e-selftest-persist-spawner.log`): inverted only
  the J10 post-restart assertion. Pre-restart dark **3**, pre-restart lit **0**, children
  31 -> 32 after relaunch; post-restart lit **0** against post-restart dark **2**; printed
  `FAIL: SELFTEST: expected the restored-lit spawner count to stay at the post-restart dark count 2 (pre-restart dark 3), saw lit 0`
  and ended **`EXIT:1`**.
- **Flakes:** none recorded in the kept logs — each ladder step and each e2e leg ran once to its
  kept verdict at full G window lengths; no assertion was weakened and no window shortened. The
  stochastic spawner discipline is unchanged (G 400-tick windows verbatim).

Delivered `torchmaster.hmod` is byte-identical before and after this slice: **50,103 B**,
SHA-256 **`d045b1d698ab5edb0f3ded0b549dd5e9519cb8759dd25f837a6cf7d55beab1b8`** (verified before and
after, and by the registry `check` above). Headless parsed counts only; no screenshot oracle
exists for this leg, so no visual check is claimed.

### Coverage

| Family | State |
|---|---|
| Restored lit Feral Flare Lantern spawner-quietening after one more restart: pre-restart G differential in the same run, quit + relaunch same world, spawner/lantern blocks + child-light count + readout re-verified, type-filtered zombie count beside the restored lit lantern strictly below both the pre-restart dark count and a post-restart dark recount over the G 400-tick windows | tested (e2e phase J10 at `11cd443`, default leg lit **0** vs dark pre **5** / post **1**, children 31 -> 33; `SELFTEST=persist-spawner` `FAIL`/`EXIT:1` at lit 0 vs post dark 2) |
| Pre-restart spawner quietening (G), child-light persistence (J), chunk-load reconciliation (E3), restored torch/lamp vetoes and differentials post-restart (J2–J9), phantom/siege vetoes (H/I), pearl cleanup (F), flare placement (E) | tested (default leg green at `11cd443`; the named `SELFTEST=` legs `FAIL`/`EXIT:1`) |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |

## Next slice

**Family:** the Frozen Pearl's cleanup of restored residual lights after a world restart at
`11cd443` (evidence-only candidate).
**Gap line:** phase F proved pre-restart that the pearl removes residual `invisible_light` cells in
the player's cube at one charge each, and phases J/J10 proved the lantern's child lights survive
a restart, but no parsed assertion ties the pearl differential to a post-restart phase with
restored residual lights in place.
**Tier fit:** `logic` — same stamped item-use hook and `LevelRef::remove_block`, the F pearl rig
and the J restart rig; no new API.
**In-game assertion:** let a lantern write child lights, quit and relaunch the same world,
re-verify the restored `invisible_light` count `> 0`, use the pearl in range and assert the count
returns to `0` with damage spent exactly per removed light, while the same pearl beside a vanilla
cell spent by the restored lights changes no count and loses no charge;
`SELFTEST=persist-pearl` inverts the removal assertion to `FAIL`/`EXIT:1`.
Evidence-only if the pure rule stays unchanged — flag to the orchestrator rather than publishing a
version whose only difference is its string.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (no Rust change — harness only; ladder run, package bytes unchanged)

## 0.2.10 (2026-12-11) — the readout is operator-only and names no host path (PR #1807 blocker)

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** (mixins `e59da909…`), version **0.2.10** (the
persist-spawner slice above stayed evidence-only at 0.2.9, sha `d045b1d6…`; this slice changes
behaviour, so it bumps and is publishable). MIT rank 0, class `content` / tier `logic`. The
orchestrator appends this version to PR #1807; no entry, PR or comment was touched here.

**Verified against current code first** (`evidence/torchmaster/readout-authz/grep-verdicts.log`).
The readout handler had no permission surface at all: `register_commands` pushed both usages with
`Command::new` (level 0) and `run_mod_command` answered every caller. The only player-facing
message construction in the port is the `feedback` loop in `run_mod_command` (one site), fed by
`count_line` / `light_lines` and by the stored file problem. Per-site verdicts for the problem
strings, all of which reached players verbatim through that loop:

| Site (pre-fix) | Player-facing? | Host path leaked |
|---|---|---|
| `read_lights` read error (`path.display()`) | yes, via readout problem line | absolute world path |
| `read_flares` read error (`path.display()`) | yes | absolute world path |
| `save_flares` create error (`dir.display()`) | yes | absolute world path |
| `save_flares` write error (`path.display()`) | yes | absolute world path |
| `save` create error (`dir.display()`) | yes | absolute world path |
| `save` write error (`path.display()`) | yes | absolute world path |
| both no-world-folder messages | yes | none (already path-free, unchanged) |
| `light_lines` (the `list` readout) | yes | dimension + coordinates to any player |

**Fix.** Both usages are registered at gamemaster level 2 (`Command::op` with the generic
`torchmaster: operators only` denied message), and `run_mod_command` re-checks
`event.source.permission()` server-side before building any readout line, so a caller reaching
the body by another route still gets only the generic refusal. The pure rules live in
`runtime.rs`: `READOUT_LEVEL`, `readout_permitted`, `READOUT_DENIED`, and `file_problem`, which
formats a problem from an action and a bare file name (`lights.tsv`, `flares.tsv`, `torchmaster`)
so no host segment can be interpolated at any of the six sites. Operator output is unchanged:
same count line, same list lines.

**TDD.** `readout-authz/unit-tdd-red.log`: 16 `E0425` errors for the missing symbols, exit 101.
`readout-authz/unit-test.log`: **39 passed, 0 failed** (37 + the operator-gate and bare-file
tests), exit 0.

**Ladder** (slot leases via `build-slot.sh run --job tm-readout-authz`, `CARGO_INCREMENTAL=0`,
`BUILD_LOCAL` unset; logs in `evidence/torchmaster/readout-authz/`). Measured route, stated
honestly: test, clippy, fmt, both package builds, check and fits all show
`build-slot: forwarding … to the remote runner` in their log heads, and the built `.hmod` was
pulled back local byte-identical across both builds; the launcher build and the e2e legs ran
locally (the launcher build is not a slot step, as in prior slices; the e2e legs ran in local
slots via `launcher-game.sh run`).

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` (`--step test`, forwarded remote) | **39 passed**, 0 failed (`unit-test.log`, `EXIT:0`; red in `unit-tdd-red.log`, `EXIT:101`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` (`--step lint`, forwarded) / `cargo fmt --check` (`--step fmt`, forwarded) | clean, 0 warnings (`clippy.log`, `fmt.log`, `EXIT:0`; first fmt attempt `EXIT:1` on import order, fixed and re-run green) |
| package | `rm -f Cargo.lock && cargo horizon-mod build` ×2 (`--step build`, forwarded) | byte-identical twice, **51,385 B**, SHA-256 `38afd9527fc500b3ed551869a01028d73fe136be81c22d7bf96c918f281aeace` (`build-1.log`, `build-2.log`) |
| registry check | `cargo horizon-mod check torchmaster.hmod` (`HORIZON_SDK_BASE=…/sdk/11cd443/channel`, forwarded) | `torchmaster 0.2.10 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, 51385 bytes (`check.log`, `EXIT:0`) |
| fits the pin | `cargo horizon-mod fits torchmaster.hmod --build 11cd4438…` (forwarded) | `11cd443  made for`, exit 0 (`fits.log`) |
| launcher build | `launcher-game.sh build torchmaster` (local) | `Compiling torchmaster (1 of 1)`, `native-11cd443-c7caf838b988 built`, `EXIT:0` (`native-build.log`) |
| the gate | `python3 ports/tools/verify-sdk-package.py torchmaster` | **1/1** (`verify-sdk-package.log`, `EXIT:0`) |

**In game on the delivered bytes** (`tools/e2e.sh` phase K added after J10; logs in
`evidence/torchmaster/repin-11cd443/`):

- **Operator (owner, permission 4) unchanged:** `operator /torchmaster -> torchmaster: 1 blocking
  light: 1 megatorch`; `operator /torchmaster list -> torchmaster: minecraft:overworld 0 201 0
  megatorch` (plus the count line), and the same list after the guest left. No `/home/`, socket
  or scratch path in any operator readout line.
- **Level-0 LAN guest refused, parsed replies verbatim:** the differential first proves the
  guest's command path alive (`/help` answered with a usage line; `/list` answered `There are 2
  of a max of 8 players online: Player49741, Guest`), then both usages answer only
  `torchmaster: operators only` — no count, no dimension, no coordinates, no path in either
  guest window. (`op`/`deop` cannot make a non-operator on an integrated server; the guest joins
  with `lan open 0`, guest commands off, so it sits at permission 0.)
- **Problem sweep:** `lights.tsv` replaced by a directory between quit and relaunch; the
  operator readout then answered `torchmaster: last problem: read lights.tsv: Is a directory
  (os error 21)` followed by the count line — bare file name, no `/home/` or socket segment.
  The other five problem sites share the one `file_problem` formatter (grep-verified, and the
  unit test pins its output shape for read/write/create).
- **Default leg** (`e2e-readout-authz.log`): `PASS` + `EXIT:0`, with every prior phase green in
  the same run (both vetoes, drops, flare, pearl, spawner G, phantom H, siege I, persistence
  J–J10, every readout) and the new K segment in the PASS line.
- **Counterfactual** (`SELFTEST=readout-authz`, `e2e-selftest-readout-authz.log`): inverted only
  the guest-refusal assertion; the guest window held only `torchmaster: operators only` (plus
  its own earlier `/list` reply), printed `FAIL: SELFTEST: expected the level-0 guest to receive
  the detailed readout, window: torchmaster: operators only …` and ended **`EXIT:1`**.

**Collision sequencing (recorded).** A sibling agent had just completed the persist-spawner
(J10) evidence slice on 0.2.9 bytes (`d045b1d6…`, logs `e2e-persist-spawner.log` PASS +
`e2e-selftest-persist-spawner.log` FAIL in the repin evidence dir) before this slice started.
Inventory at handover: the J10 notes heading appeared exactly once, no interleaved edits; the
sibling logs were left untouched and are adopted as verified for 0.2.9. This slice's src changes
(new package 0.2.10) invalidate J10-on-0.2.9 for the new bytes, so the J10 leg was re-run as
part of the full default e2e above on 0.2.10 (dark pre 4, restored lit 0, dark post 2 in the
G 400-tick windows) rather than by overwriting the sibling's logs; the sibling's J10
counterfactual log was not re-run (its spawner logic is untouched by this slice, and the brief
requires only the readout-authz counterfactual).

Delivered `torchmaster.hmod` **51,385 B**, SHA-256
**`38afd9527fc500b3ed551869a01028d73fe136be81c22d7bf96c918f281aeace`**, 44 entries, no
`Cargo.lock`. Headless parsed replies only; no screenshot oracle exists for these legs, so no
visual check is claimed.

### Coverage

| Family | State |
|---|---|
| Detailed readout (`/torchmaster`, `/torchmaster list`) operator-only: level-0 guest refused with the generic line and no coordinates; operator count + list unchanged | tested (e2e phase K at `11cd443`, guest windows verbatim `torchmaster: operators only`; `SELFTEST=readout-authz` `FAIL`/`EXIT:1`; plus the pure gate tests) |
| File-problem diagnostics name the bare file, never a host path | tested (K2 triggered read problem in game: `read lights.tsv: Is a directory (os error 21)`; all six sites share `file_problem`, pinned by unit test) |
| All prior families (vetoes, drops, flare, pearl, spawner, phantom, siege, persistence J–J10) | tested (default leg green at `11cd443` on 0.2.10) |
| Frozen Pearl sound, line-of-sight menu/GUI, volume renderer | not ported (tier `logic`; no sound/menu/renderer surface carried) |

**Changelog for the resubmission (verbatim)**

> Supersedes the 0.2.9 record on PR #1807 (0.2.2 record already dropped). Changes: the
> `/torchmaster` and `/torchmaster list` readout is now operator-only (gamemaster level 2 at
> registration, re-checked server-side in the command handler; a level-0 caller receives only
> the generic operators-only line, no count, coordinates or paths), and every world-file
> problem the readout reports now names the bare file (lights.tsv, flares.tsv, torchmaster)
> instead of the absolute host path. Operator readout wording is unchanged. Proven in game
> with a level-0 LAN guest differential and a triggered unreadable lights.tsv.

## Next slice

**Family:** the Frozen Pearl's cleanup of restored residual lights after a world restart at
`11cd443` (the J10 slice's proposed next, still open).
**Gap line:** phase F proved pre-restart that the pearl removes residual `invisible_light` cells
in the player's cube at one charge each, and phases J/J10 proved the lantern's child lights
survive a restart, but no parsed assertion ties the pearl differential to a post-restart phase
with restored residual lights in place. (Coverage row in the 0.2.4 section above.)
**Tier fit:** `logic` — same stamped item-use hook and `LevelRef::remove_block`, the F pearl rig
and the J restart rig; no new API.
**In-game assertion:** let a lantern write child lights, quit and relaunch the same world,
re-verify the restored `invisible_light` count greater than 0, use the pearl in range and
assert the count returns to 0 with damage spent exactly per removed light, while the same pearl
beside a vanilla cell changes no count and loses no charge; `SELFTEST=persist-pearl` inverts
the removal assertion to `FAIL`/`EXIT:1`. Evidence-only if the pure rule stays unchanged —
flag to the orchestrator rather than publishing a version whose only difference is its string.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-review (pure gate predicate and file_problem formatter; fmt, clippy `-D warnings`, tests)
