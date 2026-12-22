# Torchmaster for Horizon

Port of **Torchmaster 21.1.14** (`Xalcon/TorchMaster`, MIT) for Minecraft Java
1.21.1 NeoForge, running on Horizon **`7ec3f5b4`** (Minecraft 26.3, mixins
`e59da90`). Published in the Horizon mods registry (MIT, with this source):
`main` carries **0.2.17**; this tree is
**0.2.18**, which clamps the Feral Flare Lantern's drawn target y to the
column's `WORLD_SURFACE` heightmap height plus 4 and then to the world build
bounds, exactly upstream's `FeralFlareLanternBlockEntity.java:88-96`, on top of
0.2.17's uniform draw from the level's own random stream (three bounded draws
per attempt, upstream's `radius - nextInt(2 * radius)` per axis), 0.2.16's
entity-list overrides at all three spawn gates, 0.2.14's two config toggles
(`blockVillageSieges`, `blockOnlyNaturalSpawns`) and 0.2.13's flare/pearl
config keys.

One flat `.hmod` carries both halves: `assets/` and `data/` are the content
(three blocks, their items, recipes, loot, tags, models and textures, plus the
frozen pearl item and its recipe, adapted from the upstream MIT assets), `src/`
is the native half.

| Block / item | What it does |
|---|---|
| `torchmaster:megatorch` | vetoes natural spawns of every non-friendly category (vanilla: `monster`) in a cube of `megaTorchRadius` (default 64) around it |
| `torchmaster:dreadlamp` | vetoes natural spawns of the friendly categories except `misc` in a cube of `dreadLampRadius` (default 64) |
| `torchmaster:feral_flare_lantern` | writes `torchmaster:invisible_light` blocks (light 15) into empty, dark cells within 16 blocks, one uniformly drawn cell per attempt every 5 ticks (its y clamped to the surface heightmap + 4 and the build bounds), up to 255; breaking it removes them; that light also quietens a mob spawner whose cell it reaches |
| `torchmaster:frozen_pearl` | right-click clears residual `invisible_light` blocks in a 31×31×31 cube around the player, spending one of its 1024 charges per light |

The two blocking lights veto the **natural spawn path** by default, as the
original's `blockOnlyNaturalSpawns` default asks: spawn eggs, breeding and
commands are untouched. Setting `blockOnlyNaturalSpawns = false` widens the veto
to the artificial spawn reasons the pin exposes (spawner, structure, summoned,
jockey, reinforcement). A Mega Torch within its configured radius also stops
phantoms from spawning near an insomniac player and stops zombie sieges of
villages — upstream's other two vetoes (`PlayerSpawnPhantomsEvent` and
`VillageSiegeEvent`), which do not go through the natural-spawn path;
`blockVillageSieges = false` turns the siege veto off. A Dread Lamp vetoes only
the friendly categories: phantoms and siege zombies are monsters, so it never
stops them. A mob spawner is also left alone by the blocking lights in the
default mode — unless a feral lantern's light raises the block light at its
cell above vanilla's limit (7), in which case the spawn is cancelled.

`/torchmaster` prints how many blocking lights the world's registry holds, and
`/torchmaster list` prints each light's dimension, position and kind; a file the
port could not read or write is reported on the same readout. That readout is
what the removed `log` calls used to say (see `notes.md` §0.2.2).

The veto radii, the feral lantern's numbers and the pearl's durability are the
mod's own config: `config/torchmaster-common.toml` is written on first launch
with upstream's defaults and re-read live when it changes on disk (the game
polls it once a second):

```toml
megaTorchRadius = 64
dreadLampRadius = 64
feralFlareRadius = 16
feralFlareTickRate = 5
feralFlareMinLightLevel = 10
feralFlareLanternLightCountHardcap = 255
frozenPearlDurability = 1024
blockOnlyNaturalSpawns = true
blockVillageSieges = true
megaTorchEntityBlockListOverrides = []
dreadLampEntityBlockListOverrides = []
```

`megaTorchRadius` also bounds the phantom and village-siege vetoes, as upstream's
handler uses the Mega Torch's radius for all three. Unknown keys and values that
are not a non-negative integer (or, for the toggles, exactly `true`/`false`) keep
the default; a value outside upstream's declared range is clamped to it, as
NeoForge's `defineInRange` does. `frozenPearlDurability = 0` disables the
pearl's wear, as its comment says.

The two override lists are TOML arrays of quoted entity ids, applied in order on
top of each light's category list: `+id` also denies that entity's spawns, `-id`
allows them. `["-minecraft:creeper"]` on the Mega Torch therefore lets creepers
spawn while every other monster stays vetoed; `["+minecraft:pig"]` would veto
pigs as well. The same lists adjust the phantom veto and the widened
artificial-spawn path, because upstream consults one entity list at every spawn
gate: `["-minecraft:phantom"]` re-opens the phantom veto, and a `+` entry on
either light's list can close it. An entry without a sign, a namespace or a
colon is skipped, as upstream's validator skips it.

## Layout

```
horizon-mod.toml   the manifest and the only identity (api 0.2, [native] pin)
Cargo.toml         horizon-mod-api from .horizon/sdk/ — the only dependency (R9)
src/runtime.rs     the pure engine: kinds, cubic range, light/flare registries, TSV file, readout, pearl cube/charges, phantom and village-siege veto rules, config settings and entity-list overrides (64 tests)
src/lib.rs         the one impl Hooks: register, potential_spawns,
                   player_spawn_phantoms, village_siege, finalize_spawn, block_changed,
                   server_started, world_lifecycle, level_tick_post,
                   register_commands, run_mod_command; plus the frozen pearl's
                   ItemPart (use_item) attached in register
assets/torchmaster/  models, blockstates, textures, lang
data/torchmaster/    block declarations, recipes, loot, creative tab
data/minecraft/tags/ the mineable tag the blocks belong in; data/c/tags/ the recipe tags
icon.png           128x128, from the publish tree
LICENSE, LICENSE-NOTICE.md   Xalcon's MIT text and the notice, inside the package
```

No `Cargo.lock` is shipped: with `horizon-mod-api` the only dependency there is
no registry crate to pin, and the registry's R10 accepts no lock for such a
package.

## Build and check

The SDK is fetched into `.horizon/sdk/` by any `cargo horizon-mod` command and
is never packed. The slice pipeline is GitHub-hosted (Tier G primary) on branch
`test/github-actions-torchmaster` of `AdLf0208/torchmaster`:

```sh
ports/tools/gh-slice.sh prepare torchmaster     # test branch from author main + these bytes + workflow
ports/tools/gh-slice.sh dispatch torchmaster    # prints RUN_ID
ports/tools/gh-slice.sh watch-bg torchmaster <run-id>
ports/tools/gh-slice.sh await torchmaster <run-id>
ports/tools/gh-slice.sh mirror torchmaster <run-id>   # logs into the local evidence tree
```

The workflow runs the ladder (`fmt`, `clippy -D warnings`, `cargo test`),
`cargo horizon-mod build` twice (byte-identical), `check`/`fits`, the launcher
native build and the full `tools/e2e.sh` leg plus its inverted `SELFTEST` leg.
`gh-slice.sh mirror` deploys the verified artifact to `torchmaster.hmod` in the
port root — the workflow is the only build path; no local cargo step is run.

`cargo horizon-mod check` validates the manifest, the pin and the content
namespaces, but it does **not** compile the mod or run its hooks; the compile is
the workflow's `cargo test`/`clippy` (the crate is the mod), and the behaviour is
the in-game leg in `notes.md`.

See [`notes.md`](notes.md) for the behaviour, the hook mapping, the in-game
proof of both blocks, and the gap list.
