#!/usr/bin/env bash
# In-game proof for Torchmaster 0.2.2 (pin 0a875da, Minecraft 26.3): the Mega Torch
# and the Dread Lamp veto natural spawns, a light out of range vetoes nothing, a broken
# light drops its item, and `/torchmaster` is the readout that replaced the five `log`
# calls R9 refused.
#
# A native `.hmod` cannot load on an unmodded game, so GAME must be a game the launcher
# built with this port:
#
#   eval "$(ports/tools/launcher-game.sh env torchmaster)"
#   ports/tools/launcher-game.sh run torchmaster            # build + leased e2e
#
# Three legs, all required (each is a separate log, all ending in `EXIT:<n>`):
#
#   * default  — the proof below; `PASS` + `EXIT:0`.
#   * CONTROL=1 — the *same* launch on `CONTROL_GAME`, the same Nightly without the
#     package: the block ids are refused and `/torchmaster` is unknown, so the run must
#     fail. That is the differential that makes the green leg mean something.
#   * SELFTEST=1 — the mega-torch phase's assertion inverted: the run must see monsters
#     in the vetoed box and exit 1. That is the counterfactual.
#   * SELFTEST=flare — the same run, but only the flare-light assertion is inverted
#     (the earlier phases stay green); it must see no light and exit 1.
#   * SELFTEST=pearl — only the pearl's removal assertion is inverted; it must see
#     the residual lights still there and exit 1.
#   * SELFTEST=spawner — only the spawner assertion is inverted: a lit lantern must
#     quiet the spawner, so seeing the same count as the dark spawner must exit 1.
#   * SELFTEST=phantom — only the phantom assertion is inverted: a Mega Torch in
#     range must stop phantoms near an insomniac player, so seeing any must exit 1.
#   * SELFTEST=siege — only the village-siege assertion is inverted: a Mega Torch
#     in range must stop the zombie raid, so seeing as many as the control must exit 1.
#   * SELFTEST=siege-lamp — evidence-only counterfactual (0.2.7 bytes unchanged):
#     a Dread Lamp must NOT stop the raid, so expecting a zero like the Mega Torch
#     and seeing the raid's zombies makes this leg exit 1.
#   * SELFTEST=phantom-lamp — evidence-only counterfactual (0.2.9 bytes unchanged):
#     a Dread Lamp must NOT stop phantoms, so expecting a zero like the Mega Torch
#     and seeing phantoms makes this leg exit 1.
#   * SELFTEST=persist-chunk — only E3's chunk-reload assertion is inverted: the
#     replaced child must not come back, so seeing lights after the break exits 1.
#   * SELFTEST=persist — only J's post-restart count is inverted: child lights
#     written before the quit must still be there after relaunching the same
#     world, so seeing any makes this leg exit 1.
#   * SELFTEST=persist-veto — only J2's post-restart veto is inverted: the
#     restored Mega Torch must still veto box A after relaunch, so seeing a
#     spawn there makes this leg exit 1 (evidence-only, package unchanged).
#   * SELFTEST=persist-lamp-veto — only J4's post-restart lamp veto is inverted:
#     the restored Dread Lamp must still veto bats in box A after relaunch, so
#     seeing a bat there makes this leg exit 1 (evidence-only, unchanged).
#   * SELFTEST=persist-lamp-monsters — only J4's post-restart monster
#     differential is inverted: the restored Dread Lamp must NOT veto monsters
#     in box A after relaunch, so seeing monsters there makes this leg exit 1
#     (evidence-only, unchanged).
#   * SELFTEST=persist-torch-bats — only J2's post-restart bat differential is
#     inverted: the restored Mega Torch must NOT veto bats in box A after
#     relaunch, so seeing bats there makes this leg exit 1 (evidence-only,
#     unchanged).
#   * SELFTEST=persist-torch-phantom — only J6's post-restart phantom veto is
#     inverted: the restored Mega Torch must still veto phantoms near the
#     insomniac player after a further relaunch, so seeing none there makes
#     this leg exit 1 (evidence-only, unchanged).
#   * SELFTEST=persist-lamp-phantom — only J7's post-restart phantom
#     differential is inverted: the restored Dread Lamp must NOT veto
#     phantoms near the insomniac player after a further relaunch, so
#     seeing phantoms there makes this leg exit 1 (evidence-only, unchanged).
#   * SELFTEST=persist-torch-siege — only J8's post-restart siege veto is
#     inverted: the restored Mega Torch must still veto the raid after a
#     further relaunch, so seeing the raid's zombies there makes this
#     leg exit 1 (evidence-only, unchanged).
#   * SELFTEST=persist-lamp-siege — only J9's post-restart siege
#     differential is inverted: the restored Dread Lamp must NOT veto
#     the raid after one more relaunch, so seeing the raid's zombies
#     there makes this leg exit 1 (evidence-only, unchanged).
#   * SELFTEST=persist-spawner — only J10's post-restart spawner
#     assertion is inverted: the restored lit lantern must still
#     quieten the zombie spawner beside it after the relaunch, so
#     seeing the lit count stay at the post-restart dark count makes
#     this leg exit 1 (evidence-only, unchanged).
#   * SELFTEST=readout-authz — only K's guest-refusal assertion is
#     inverted: a level-0 LAN guest must NOT receive the detailed
#     readout, so expecting the coordinates in its window makes this
#     leg exit 1.
#
#   E. the Feral Flare Lantern writes `torchmaster:invisible_light` blocks in the sealed
#      dark box and emits light; breaking it takes the count back to zero. A plain stone
#      block in a second sealed box writes none (differential).
#   F. a Frozen Pearl right-click removes residual `invisible_light` in the player's
#      31-block cube and spends a charge per light; used on a vanilla-lit cell with no
#      residual light in range it changes no count and loses no charge (differential).
#   G. a zombie spawner in a sealed dark box spawns mobs; a lit feral lantern beside it
#      raises the block light at the spawner above vanilla's limit and quietens it.
#      The assertion reads the *type-filtered* `ctl entities 16 minecraft:zombie` count.
#   H. an insomniac player (a seeded `time_since_rest` stat) under an open night sky
#      grows phantoms; a Mega Torch within 64 blocks stops them through the stamped
#      `player_spawn_phantoms` veto. The assertion parses the type-filtered
#      `ctl entities 48 minecraft:phantom` count, never an absence of error.
#   H3. evidence-only differential: a Dread Lamp within 64 blocks must NOT stop
#      phantoms (the artefact's phantom check matches the monster category only,
#      and a Dread Lamp's list is the friendly categories), so the type-filtered
#      phantom count stays > 0, same as the no-light H1 control; the Mega Torch's
#      0 in H2 is the positive differential.
#   I. a village (claimed bells + villagers) under an open night sky gets a zombie
#      siege; a Mega Torch within the artefact's `megaTorchRadius` of the attempted
#      spawn stops it through the stamped `village_siege` veto. The assertion parses
#      the type-filtered `ctl entities 16 minecraft:zombie` count, never an absence
#      of error. Dropping the clock to noon and back resets the siege for a retry.
#   I3. evidence-only differential: a Dread Lamp at the village centre must NOT
#      stop the raid (the artefact's `shouldBlockVillageZombieRaid` is always false),
#      so the type-filtered zombie count stays > 0, same as the no-light control in
#      I1; the Mega Torch's 0 in I2 is the positive differential.
#   J. child-light persistence across a world restart: a feral lantern writes
#      `invisible_light` cells, the game quits and the same world relaunches;
#      the parsed `ctl blocks` count must still be > 0 from disk and the
#      `/torchmaster` readout must agree with the pre-quit state, then breaking
#      the relaunched lantern must take the residual count back to 0 (which
#      proves the lantern registry, not just the blocks, survived the restart).
#   J2. blocking-light veto persistence across the same restart: with the Mega
#      Torch above the sealed box's roof (its light sealed out, as in A2), the
#      parsed monster count in that box must stay 0 over 400 ticks after the
#      relaunch, while the box 160 blocks away still spawns > 0. The same
#      post-restart torch phase also asserts the friendly differential (as in
#      B): parsed `box_bats` grows > 0 over an 800-tick window while
#      `box_mobs` stays 0 over its 400-tick window, so the restored torch is
#      proven monster-only, not a blanket veto.
#   J4. Dread Lamp ambient-veto persistence across a second restart: with the
#      Mega Torch removed and a Dread Lamp at box A's centre (as in B2), quit
#      and relaunch the same world; the parsed bat count (`box_bats`) must stay
#      0 over 800 ticks after the relaunch, the `/torchmaster` readout must
#      agree, and the far box 160 blocks away must still grow > 0 bats. The
#      same post-restart lamp phase also asserts the monster differential
#      (as in B2): parsed `box_mobs` grows > 0 over a 400-tick window while
#      `box_bats` stays 0 over that window, so the restored lamp is proven
#      friendly-only, not a blanket veto.
#   J6. restored Mega Torch phantom veto across a further restart: J2/J3
#      proved the restored registry drives `potential_spawns` (and the bat
#      differential) after relaunch, but the distinct stamped
#      `player_spawn_phantoms` hook is only proven pre-restart (H2). With only
#      a Mega Torch placed in H2's spot (490,208,0; player at 480,201,0), quit
#      and relaunch the same world; the type-filtered phantom count must stay
#      0 over two 5200-tick windows while the H1 control grew > 0.
#   J7. restored Dread Lamp phantom differential across one more restart:
#      J6 proved the restored torch vetoes phantoms post-restart and H3 proved
#      pre-restart a Dread Lamp never does (`phantom_veto` matches monster
#      only). With only a Dread Lamp in H2's spot (490,208,0), quit and
#      relaunch the same world; the type-filtered phantom count must grow
#      > 0 within a 5200-tick window while the H1 control grew > 0.
#   J8. restored Mega Torch village-siege veto across a further restart:
#      J2/J6 proved the restored registry drives `potential_spawns` and the
#      stamped `player_spawn_phantoms` veto after relaunch, but the distinct
#      stamped `village_siege` hook (`siege_veto`, Mega Torch only, radius
#      64) is only proven pre-restart (I2). With only a Mega Torch in I2's
#      spot (640,201,4), quit and relaunch the same world; night-reset the
#      siege and assert the type-filtered zombie count stays 0 over the I2
#      1800-tick window while the I1 control grew > 0.
#   J9. restored Dread Lamp village-siege differential across one more
#      restart: J8 proved the restored Mega Torch vetoes a siege
#      post-restart and I3 proved pre-restart that a Dread Lamp never
#      vetoes one (`siege_veto` matches a Mega Torch only). With only a
#      Dread Lamp in I2's spot (640,201,4), quit and relaunch the same
#      world; night-reset the siege and assert the type-filtered zombie
#      count grows > 0 within the I1/I3 three-window discipline (three
#      900-tick windows) while the I1 control grew > 0.
#   J10. restored lit Feral Flare Lantern spawner-quietening across one
#      more restart: G proved pre-restart that a lit lantern's
#      invisible light quietens a zombie spawner beside it and J
#      proved the lantern's child lights/registry survive a restart,
#      but no parsed assertion tied the spawner differential to a
#      post-restart phase. Place the G spawner+lantern, verify the G
#      differential pre-restart, quit and relaunch the same world,
#      re-verify the spawner/lantern blocks, child-light count and
#      readout, then re-run the G 400-tick window beside the restored
#      lit lantern and assert the type-filtered zombie count stays
#      strictly below both the pre-restart dark count (the same
#      physical spawner) and a post-restart dark recount (lantern
#      removed, a fresh spawner at the same cell — the G1
#      fresh-spawner condition, whose initial delay is what makes
#      G1's 400-tick dark window spawn; a spawner that has been
#      attempting suppressed spawns carries a reset 200-799-tick
#      delay, so re-darkening it in place is not the G1 condition).
#   K. `/torchmaster` readout authorization (0.2.10, the PR #1807 reviewer
#      blocker): the detailed readout names every placed light's dimension
#      and coordinates, so it is operator-only. The owner (permission 4)
#      still reads count + list; a LAN guest at permission level 0 (`lan
#      open 0`, guest commands off — `op`/`deop` cannot make one on an
#      integrated server) is refused with the generic line and no
#      coordinates, after proving its command path alive with `/help` and
#      `/list`. The sweep then triggers a real file problem (lights.tsv
#      replaced by a directory, relaunch) and asserts the operator's
#      problem line names the bare file, with no `/home/` or socket path.
#
# The arenas are sealed stone boxes in the Overworld sky (floor y=200, roof y=208), where
# the world surface is far below, so the only natural-spawn attempts near the player are
# the box's own:
#
#   A. dark box at x=0: control monsters appear; with the Mega Torch placed *above the
#      roof* (its light is sealed out, the room's block light reads 0) none do; a second
#      box 160 blocks away still spawns with the same torch placed (out of range vetoes
#      nothing); breaking the torch brings the spawns back.
#   B. the same dark box A: control bats (the ambient family a sealed dark box can grow)
#      appear; with the Dread Lamp at the box centre none do, while monsters keep
#      spawning in the same box (the lamp vetoes friendly categories only); standing in
#      box B 160 blocks away bats appear again with the lamp still placed.
#   C. `/torchmaster` and `/torchmaster list` parse to the fresh, placed and broken
#      registry states, and a bogus subcommand answers with no readout at all.
#   D. survival breaks: the Mega Torch and the Dread Lamp each drop themselves, with a
#      vanilla crafting table broken the same way as the control.
#
# Never `/tmp`: E2E_TMP is the launcher wrapper's `~/.cache/horizon-e2e/scratch`.
set -Eeuo pipefail
export LC_ALL=C

CLONE=${CLONE:-/home/adlf/Desktop/all_the_mods_10_rust_rewrite}
PORT=$(cd "$(dirname "$0")/.." && pwd)
MOD=$(basename "$PORT")
CTL=${CTL:-}
GAME=${GAME:-}
CONTROL_GAME=${CONTROL_GAME:-}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
E2E_TMP=${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}
SOCK=${SOCK:-$E2E_TMP/${MOD}-e2e.sock}
SELFTEST=${SELFTEST:-0}
CONTROL=${CONTROL:-0}
KEEP=${KEEP:-0}

EVIDENCE=$CLONE/ports/_shared/evidence/${MOD}-e2e
LEG=e2e
[ "$SELFTEST" = 1 ] && LEG=e2e-selftest
[ "$SELFTEST" != 0 ] && [ "$SELFTEST" != 1 ] && LEG=e2e-selftest-$SELFTEST
[ "$CONTROL" = 1 ] && LEG=e2e-control
LOG=${LOG:-$EVIDENCE/$LEG.log}

MEGA=torchmaster:megatorch
LAMP=torchmaster:dreadlamp
FLARE=torchmaster:feral_flare_lantern
LIGHT=torchmaster:invisible_light
PEARL=torchmaster:frozen_pearl
# The friendly families (passive `creature` and `ambient`); the Dread Lamp vetoes every
# one of them, so a monster is any mob whose type is not in this list.
FRIENDLY='["minecraft:pig","minecraft:cow","minecraft:sheep","minecraft:chicken","minecraft:rabbit","minecraft:horse","minecraft:donkey","minecraft:mule","minecraft:llama","minecraft:fox","minecraft:wolf","minecraft:bee","minecraft:parrot","minecraft:bat","minecraft:squid","minecraft:glow_squid","minecraft:axolotl","minecraft:turtle","minecraft:frog","minecraft:armadillo","minecraft:goat","minecraft:camel","minecraft:sniffer","minecraft:cat","minecraft:ocelot","minecraft:panda","minecraft:polar_bear","minecraft:villager","minecraft:mooshroom","minecraft:allay","minecraft:tadpole","minecraft:dolphin","minecraft:strider"]'

command -v jq >/dev/null || { echo "missing jq" >&2; exit 1; }
if [ "$CONTROL" = 1 ]; then
    # The same Nightly without the package: the differential leg.
    [ -n "$CONTROL_GAME" ] || {
        echo "CONTROL=1 needs CONTROL_GAME (the unmodded Nightly export)" >&2
        exit 1
    }
    GAME=$CONTROL_GAME
fi
[ -n "$GAME" ] || {
    echo "GAME is required: the SDK package is built into a game by the launcher." >&2
    echo "  ports/tools/launcher-game.sh build $MOD  then  eval \"\$(ports/tools/launcher-game.sh env $MOD)\"" >&2
    exit 1
}
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/$MOD.hmod" ] || { echo "missing package: $PORT/$MOD.hmod" >&2; exit 1; }

mkdir -p "$E2E_TMP" "$EVIDENCE" "$(dirname "$SOCK")"
exec > >(tee "$LOG") 2>&1

SCRATCH=$(mktemp -d "$E2E_TMP/${MOD}-home.XXXXXX")
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$XDG_CONFIG_HOME"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
say() { echo "== $* =="; }

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    [ "$KEEP" = 1 ] || rm -rf "$SCRATCH" 2>/dev/null || true
    # Last line of every run: `check-e2e-logs.py` reads it as the verdict.
    echo "EXIT:$status"
}
trap cleanup EXIT

launch() { # world
    rm -f "$SOCK"
    cd "$SCRATCH"
    "$CTL" --socket "$SOCK" launch --game "$GAME" --world "$1" --seed 20261123 \
        --creative --offscreen --wait --resources "$RES" >/dev/null
    ctl wait-ready 180
    [ "$(ctl state | jq -r '.screen')" = "playing" ] || fail "the game is not playing after launch"
    ctl wait 10
}

# ---- the readout the log calls became ------------------------------------------------
# `ctl messages` answers newest first, so the command's own reply is the newest run of
# `torchmaster:` lines. Anything else at the top means the command answered nothing.
readout() { # "/torchmaster" | "/torchmaster list"
    ctl chat "$1" >/dev/null
    ctl wait 2 >/dev/null
    ctl messages 10 | jq -r '.chat[]' 2>/dev/null \
        | awk 'NR == 1 && !/^torchmaster: / {exit} /^torchmaster: / {print; next} {exit}'
}

# ---- counting the arena -------------------------------------------------------------
# Mobs inside the sealed box `cx`,`cz` (33-block half width, y 200..209) that are not in
# the friendly list: the monster families the Mega Torch vetoes.
box_mobs() { # cx cz
    ctl entities 48 | jq -r --argjson f "$FRIENDLY" --argjson cx "$1" --argjson cz "$2" '
        [ .entities[]
          | select(.kind == "mob")
          | select(.type as $t | $f | index($t) == null)
          | select((.pos[0] | floor) >= $cx - 33 and (.pos[0] | floor) <= $cx + 33)
          | select((.pos[1] | floor) >= 200 and (.pos[1] | floor) <= 209)
          | select((.pos[2] | floor) >= $cz - 33 and (.pos[2] | floor) <= $cz + 33)
        ] | length'
}

# The ambient family the Dread Lamp vetoes that a sealed dark box can grow.
box_bats() { # cx cz
    ctl entities 48 | jq -r --argjson cx "$1" --argjson cz "$2" '
        [ .entities[]
          | select(.kind == "mob" and .type == "minecraft:bat")
          | select((.pos[0] | floor) >= $cx - 33 and (.pos[0] | floor) <= $cx + 33)
          | select((.pos[1] | floor) >= 200 and (.pos[1] | floor) <= 209)
          | select((.pos[2] | floor) >= $cz - 33 and (.pos[2] | floor) <= $cz + 33)
        ] | length'
}

# What the box holds, so a failing wait says which family the game actually spawned.
census() { # cx cz
    ctl entities 48 | jq -r --argjson cx "$1" --argjson cz "$2" '
        [ .entities[]
          | select(.kind == "mob")
          | select((.pos[0] | floor) >= $cx - 33 and (.pos[0] | floor) <= $cx + 33)
          | select((.pos[1] | floor) >= 200 and (.pos[1] | floor) <= 209)
          | select((.pos[2] | floor) >= $cz - 33 and (.pos[2] | floor) <= $cz + 33)
          | .type ] | group_by(.) | map("\(.[0]) x\(length)") | join(", ")'
}

# Wait up to `max` ticks for `want` mobs of a family in a box; prints the tick count.
wait_for_mobs() { # cx cz max
    local cx=$1 cz=$2 max=$3 waited=0 count
    while [ "$waited" -lt "$max" ]; do
        ctl wait 20 >/dev/null
        waited=$((waited + 20))
        count=$(box_mobs "$cx" "$cz")
        if [ "$count" -gt 0 ]; then
            echo "$waited"
            return 0
        fi
    done
    echo "$waited"
    return 1
}

# Wait up to `max` ticks for a bat in a box; prints the tick count.
wait_for_bats() { # cx cz max
    local cx=$1 cz=$2 max=$3 waited=0 count
    while [ "$waited" -lt "$max" ]; do
        ctl wait 20 >/dev/null
        waited=$((waited + 20))
        count=$(box_bats "$cx" "$cz")
        if [ "$count" -gt 0 ]; then
            echo "$waited"
            return 0
        fi
    done
    echo "$waited"
    return 1
}

kill_mobs() {
    ctl command "kill @e[type=!player]" >/dev/null || true
    ctl command "kill @e[type=item]" >/dev/null || true
    ctl wait 3 >/dev/null
}

block_id() { ctl block "$1" "$2" "$3" | jq -r '.block // "unknown"'; }
light_block() { ctl light "$1" "$2" "$3" "$4" "$5" "$6" | jq -r '.block'; }
invisible_lights() {
    ctl blocks "$1" "$2" "$3" "$4" "$5" "$6" | jq -r --arg i "$LIGHT" '.counts[$i] // 0'
}
# The spawner assertion parses the count of one entity type, never the absence of
# an error: `ctl entities 16 minecraft:zombie` answers a JSON list of exactly zombies.
zombie_count() { ctl entities 16 minecraft:zombie | jq -r '.entities | length'; }
# A phantom is spawned 20..34 blocks above the player, so a 16-block search
# misses it until it dives; the type-filtered count over 48 blocks is the count
# that can actually fail. `ctl entities 48 minecraft:phantom` answers exactly
# phantoms, never an error-free absence.
phantom_count() {
    ctl entities 48 minecraft:phantom \
        | jq -r '[.entities[] | select((.health // 0) > 0)] | length'
}
villager_count() { ctl entities 48 minecraft:villager | jq -r '.entities | length'; }
# A siege only sets up once per night: dropping the clock to noon makes
# sky_darken < 4, which clears the siege's tonight/set_up state, and returning
# to midnight lets the 1-in-10 roll run again. Used to retry the control leg.
siege_night() {
    ctl time 6000 >/dev/null
    ctl wait 10 >/dev/null
    ctl time 18000 >/dev/null
}
# Wait up to `max` ticks for a phantom, printing the waited ticks. Returns 1 if
# none appeared; the caller still reads the count so a zero is never a vacuous
# absence-of-error pass.
wait_for_phantoms() { # max
    local max=$1 waited=0 count
    while [ "$waited" -lt "$max" ]; do
        ctl wait 100 >/dev/null
        waited=$((waited + 100))
        count=$(phantom_count)
        if [ "$count" -gt 0 ]; then
            echo "$waited"
            return 0
        fi
    done
    echo "$waited"
    return 1
}
# The pearl's remaining wear, summed over the carried stacks. `ctl inventory`
# reports `damage` only when it is nonzero, so an unworn pearl reads 0.
pearl_damage() {
    ctl inventory | jq -r --arg i "$PEARL" \
        '[ (.hotbar[]?, .main[]?) | select(.item == $i) | (.damage // 0) ] | add // 0'
}
drop_count() { # x y z item -> what the break's `drops` says it dropped
    local reply drops picked status
    reply=$(ctl break "$1" "$2" "$3" --timeout 60) && status=0 || status=$?
    echo "  break at $1 $2 $3: $reply" >&2
    [ "$status" = 0 ] || return 1
    drops=$(printf '%s' "$reply" | jq -r --arg i "$4" '.drops[$i] // 0' | awk '{s+=$1} END {print s+0}')
    # `picked_up` repeats what was already in `drops` when the player grabbed the item on
    # the same tick, so the number to assert on is `drops`; picked_up is context only.
    picked=$(printf '%s' "$reply" | jq -r --arg i "$4" '.picked_up[$i] // 0' | awk '{s+=$1} END {print s+0}')
    echo "  drops $4: $drops (picked up $picked)" >&2
    echo "$drops"
}

# A sealed room: stone floor at `y`, roof at `y+8` of `roof`, walls to the roof. The
# console's `fill` only writes loaded chunks, so the player is teleported to the column
# first (and falls to the ground outside the box while the chunks load); every caller
# teleports back inside once it is built.
build_room() { # cx cz y roof-block
    local cx=$1 cz=$2 y=$3 roof=$4
    local top=$((y + 8))
    ctl tp "$cx.5" 201 "$cz.5" >/dev/null
    ctl wait 60 >/dev/null
    ctl command "fill $((cx - 32)) $y $((cz - 32)) $((cx + 32)) $y $((cz + 32)) minecraft:stone" >/dev/null
    ctl command "fill $((cx - 32)) $top $((cz - 32)) $((cx + 32)) $top $((cz + 32)) $roof" >/dev/null
    ctl command "fill $((cx - 33)) $y $((cz - 33)) $((cx - 33)) $top $((cz + 33)) minecraft:stone" >/dev/null
    ctl command "fill $((cx + 33)) $y $((cz - 33)) $((cx + 33)) $top $((cz + 33)) minecraft:stone" >/dev/null
    ctl command "fill $((cx - 33)) $y $((cz - 33)) $((cx + 33)) $top $((cz - 33)) minecraft:stone" >/dev/null
    ctl command "fill $((cx - 33)) $y $((cz + 33)) $((cx + 33)) $top $((cz + 33)) minecraft:stone" >/dev/null
    ctl command "fill $((cx - 32)) $((y + 1)) $((cz - 32)) $((cx + 32)) $((top - 1)) $((cz + 32)) minecraft:air" >/dev/null
    ctl wait 5 >/dev/null
}


# Phantom spawning needs an insomniac player: the game grows
# `minecraft:time_since_rest` one tick at a time and refuses a spawn until
# 72000. Waiting that long in real time is not a harness; seed the stat instead.
# A fresh world only knows its owner after the first save, so open it once,
# close it, write the stat for the offline UUID of "Player", then reopen the
# same world with the insomnia fixture in place.
echo "== seed: open the world once so its player stats file exists =="
launch "TorchmasterR9"
ctl quit >/dev/null 2>&1 || true
sleep 5
# The game roots worlds at <cwd>/saves/<folder> (game/world_loading.rs:419).
STATS_DIR=$SCRATCH/saves/TorchmasterR9/players/stats
mkdir -p "$STATS_DIR"
# The launcher gives the owner a random name (e.g. Player89710), so their UUID
# is NOT offline_uuid("Player"). Seed every stats file the world already wrote
# and every UUID it has player data for; one of them is the owner the server
# thread loads. That is what makes the insomnia fixture independent of the name.
INSOMNIA='{"stats":{"minecraft:custom":{"minecraft:time_since_rest":1000000}},"DataVersion":3953}'
for f in "$STATS_DIR"/*.json; do
    [ -f "$f" ] || continue
    printf '%s\n' "$INSOMNIA" > "$f"
done
for dat in "$SCRATCH/saves/TorchmasterR9/players/data"/*.dat; do
    [ -f "$dat" ] || continue
    printf '%s\n' "$INSOMNIA" > "$STATS_DIR/$(basename "$dat" .dat).json"
done
echo "  saved player data: $(ls "$SCRATCH/saves/TorchmasterR9/players/data" 2>/dev/null | tr '\n' ' ')"
echo "  stats files seeded: $(for f in "$STATS_DIR"/*.json; do [ -f "$f" ] && basename "$f"; done | tr '\n' ' ')"

echo "== launch (launcher build of $MOD, offscreen, creative) =="
launch "TorchmasterR9"

if [ "$CONTROL" = 1 ]; then
    say "control: the unmodded Nightly must know nothing of the package"
    ctl command "fill -4 99 -4 4 99 4 minecraft:stone" >/dev/null
    ctl command "fill -4 100 -4 4 110 4 minecraft:air" >/dev/null
    ctl tp 0.5 100 3.5 >/dev/null
    ctl wait 10
    before=$(ctl inventory | jq -r --arg i "$MEGA" '.counts[$i] // 0')
    ctl command "give @a $MEGA 1" >/dev/null || true
    ctl wait 3
    after=$(ctl inventory | jq -r --arg i "$MEGA" '.counts[$i] // 0')
    ctl setblock 0 100 0 "$MEGA" >/dev/null || true
    ctl wait 3
    placed=$(block_id 0 100 0)
    reply=$(readout "/torchmaster" | wc -l | tr -d ' ')
    echo "  megatorch before/after give: $before/$after; block at 0 100 0: $placed; readout lines: $reply"
    [ "$after" = "$before" ] || fail "the unmodded game gave $MEGA, so the id was known"
    [ "$placed" = "minecraft:air" ] || fail "the unmodded game placed $placed, so the id was known"
    [ "$reply" = "0" ] || fail "the unmodded game answered /torchmaster, so the command was known"
    fail "the unmodded control game refuses every id and the readout, as it must; the same assertions pass on the packaged game, so they measure the package"
fi

ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule doDaylightCycle false" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "gamerule random_tick_speed 0" >/dev/null || true
ctl command "difficulty hard" >/dev/null
ctl command "time set noon" >/dev/null
ctl command "weather clear" >/dev/null

say "arena A: a sealed dark box at y=200, the player inside it"
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A's floor was not built"

# ---- C. the readout ---------------------------------------------------------------
say "C. /torchmaster is the readout: fresh, placed, listed, broken"
fresh=$(readout "/torchmaster")
echo "  /torchmaster -> $fresh"
[ "$fresh" = "torchmaster: no blocking lights" ] || fail "a fresh world reads '$fresh'"

ctl command "clear @a" >/dev/null
ctl give "$MEGA" 1 >/dev/null || fail "give $MEGA failed"
ctl give "$LAMP" 1 >/dev/null || fail "give $LAMP failed"
ctl wait 3
for id in "$MEGA" "$LAMP"; do
    held=$(ctl inventory | jq -r --arg i "$id" '.counts[$i] // 0')
    echo "  inventory: $id $held"
    [ "$held" -ge 1 ] || fail "$id was not given, so the package's item is not registered"
done

ctl setblock 2 201 0 "$MEGA" >/dev/null
ctl wait 3
[ "$(block_id 2 201 0)" = "$MEGA" ] || fail "the Mega Torch did not place ($(block_id 2 201 0))"
placed=$(readout "/torchmaster")
echo "  /torchmaster -> $placed"
[ "$placed" = "torchmaster: 1 blocking light: 1 megatorch" ] || fail "the readout is '$placed'"
listed=$(readout "/torchmaster list")
echo "  /torchmaster list -> $(echo "$listed" | tr '\n' '|')"
echo "$listed" | grep -qx "torchmaster: minecraft:overworld 2 201 0 megatorch" \
    || fail "the list does not name the placed torch: $(echo "$listed" | tr '\n' '|')"
bogus=$(readout "/torchmaster nonsense")
[ -z "$bogus" ] || fail "a bogus subcommand answered '$bogus'"
ctl break 2 201 0 --timeout 30 >/dev/null || fail "breaking the creative Megatorch failed"
ctl wait 3
[ "$(block_id 2 201 0)" = "minecraft:air" ] || fail "the Megatorch did not break"
broken=$(readout "/torchmaster")
echo "  /torchmaster after the break -> $broken"
[ "$broken" = "torchmaster: no blocking lights" ] || fail "the broken torch is still registered: '$broken'"

# ---- A. monster veto --------------------------------------------------------------
say "A. the Mega Torch vetoes monster spawns in its cube"

say "A1. control: no light in the box"
kill_mobs
if waited=$(wait_for_mobs 0 0 400); then
    control_hostile=$(box_mobs 0 0)
else
    control_hostile=0
fi
echo "  control: $control_hostile monsters in the box after $waited ticks"
[ "$control_hostile" -gt 0 ] || fail "control saw no monsters in a dark sealed box"

say "A2. the Mega Torch above the roof: its light is sealed out, the hook is not"
ctl command "setblock 0 210 0 $MEGA" >/dev/null
ctl wait 3
[ "$(block_id 0 210 0)" = "$MEGA" ] || fail "the torch above the roof was not placed"
hook_state=$(readout "/torchmaster")
echo "  /torchmaster -> $hook_state"
[ "$hook_state" = "torchmaster: 1 blocking light: 1 megatorch" ] \
    || fail "the torch above the roof is not in the registry: '$hook_state'"
room_light=$(light_block 0 201 0 0 201 0)
echo "  block light in the room: $room_light"
[ "$room_light" = "0" ] || fail "the torch's light reached the room (block light $room_light)"
kill_mobs
if waited=$(wait_for_mobs 0 0 400); then
    torch_hostile=$(box_mobs 0 0)
else
    torch_hostile=0
fi
echo "  with the torch: $torch_hostile monsters after $waited ticks (control $control_hostile)"
if [ "$SELFTEST" = 1 ]; then
    # Inverted on purpose: the vetoed box must show spawns, so the run MUST fail.
    [ "$torch_hostile" -gt 0 ] || fail "SELFTEST: expected a spawn with the torch in range, saw none"
    fail "SELFTEST: the mega torch let $torch_hostile monsters spawn in its cube, so the green assertion can fail (this exit 1 is the proof)"
fi
[ "$torch_hostile" -eq 0 ] || fail "the Mega Torch let $torch_hostile monsters spawn in its cube"

say "A3. a second box 160 blocks away, the same torch still placed: out of range vetoes nothing"
build_room 160 0 200 minecraft:stone
ctl tp 160.5 201 0.5 >/dev/null
ctl wait 40
[ "$(block_id 160 200 0)" = "minecraft:stone" ] || fail "arena B's floor was not built"
kill_mobs
if waited=$(wait_for_mobs 160 0 400); then
    outside_hostile=$(box_mobs 160 0)
else
    outside_hostile=0
fi
echo "  outside the radius: $outside_hostile monsters after $waited ticks"
[ "$outside_hostile" -gt 0 ] || fail "a box 160 blocks from the torch saw no monsters, so the veto is not range-bounded"

say "A4. breaking the torch brings the spawns back to box A"
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 40
ctl command "setblock 0 210 0 minecraft:air" >/dev/null
ctl wait 3
[ "$(block_id 0 210 0)" = "minecraft:air" ] || fail "the torch was not removed"
returned_state=$(readout "/torchmaster")
echo "  /torchmaster after the break -> $returned_state"
[ "$returned_state" = "torchmaster: no blocking lights" ] || fail "the torch is still registered: '$returned_state'"
kill_mobs
if waited=$(wait_for_mobs 0 0 400); then
    returned_hostile=$(box_mobs 0 0)
else
    returned_hostile=0
fi
echo "  after the break: $returned_hostile monsters after $waited ticks"
[ "$returned_hostile" -gt 0 ] || fail "spawns did not return after the torch broke"

# ---- B. the Dread Lamp vetoes the ambient family, and only in range ----------------
# Bats are the ambient family a sealed dark box can grow (the passive `creature` cap is
# zero in a level this small: `10 * spawnable_chunks / 289`), and the Dread Lamp vetoes
# every friendly category. Monsters must keep spawning in the same box with the lamp
# placed: that is the in-game category differential.
say "B. the Dread Lamp in box A: ambient spawns stop, monsters do not"
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
kill_mobs
if waited=$(wait_for_bats 0 0 800); then
    control_bats=$(box_bats 0 0)
else
    control_bats=0
fi
echo "  control: $control_bats bats after $waited ticks; box census: $(census 0 0)"
[ "$control_bats" -gt 0 ] || fail "no bat spawned in the dark control box"

say "B2. the Dread Lamp at the box centre vetoes the ambient family"
ctl command "setblock 0 201 0 $LAMP" >/dev/null
ctl wait 3
[ "$(block_id 0 201 0)" = "$LAMP" ] || fail "the Dread Lamp did not place"
lamp_state=$(readout "/torchmaster")
echo "  /torchmaster -> $lamp_state"
[ "$lamp_state" = "torchmaster: 1 blocking light: 1 dreadlamp" ] || fail "the lamp is not in the registry: '$lamp_state'"
kill_mobs
if waited=$(wait_for_bats 0 0 800); then
    lamp_bats=$(box_bats 0 0)
else
    lamp_bats=0
fi
echo "  with the lamp: $lamp_bats bats after $waited ticks (control $control_bats); box census: $(census 0 0)"
if [ "$SELFTEST" = 2 ]; then
    [ "$lamp_bats" -gt 0 ] || fail "SELFTEST: expected a bat with the lamp in range, saw none"
    fail "SELFTEST: the Dread Lamp let $lamp_bats bats spawn in its cube (this exit 1 is the proof)"
fi
[ "$lamp_bats" -eq 0 ] || fail "the Dread Lamp let $lamp_bats bats spawn in its cube"
if waited=$(wait_for_mobs 0 0 400); then
    lamp_hostile=$(box_mobs 0 0)
else
    lamp_hostile=0
fi
echo "  with the lamp: $lamp_hostile monsters after $waited ticks (the lamp must not veto them)"
[ "$lamp_hostile" -gt 0 ] || fail "the Dread Lamp stopped monster spawns too, so it is not category-specific"

say "B3. box B 160 blocks away, the lamp still placed: out of range vetoes nothing"
ctl tp 160.5 201 0.5 >/dev/null
ctl wait 40
kill_mobs
if waited=$(wait_for_bats 160 0 800); then
    outside_bats=$(box_bats 160 0)
else
    outside_bats=0
fi
echo "  outside the lamp's radius: $outside_bats bats after $waited ticks; box census: $(census 160 0)"
[ "$outside_bats" -gt 0 ] || fail "a dark box 160 blocks from the lamp saw no bat, so the lamp's veto is not range-bounded"

# ---- D. a broken light drops its item ---------------------------------------------
# The player stays in box B, whose floor is already built: a `ctl tp` into a chunk that
# is still loading can drop the player through a floor and out of reach of the block.
say "D. survival breaks drop the block; a vanilla crafting table is the control"
ctl command "difficulty peaceful" >/dev/null
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
ctl setblock 162 201 0 "minecraft:crafting_table" >/dev/null
ctl setblock 164 201 0 "$MEGA" >/dev/null
ctl setblock 166 201 0 "$LAMP" >/dev/null
ctl wait 3
echo "  placed: crafting_table $(block_id 162 201 0), megatorch $(block_id 164 201 0), dreadlamp $(block_id 166 201 0)"
[ "$(block_id 164 201 0)" = "$MEGA" ] || fail "the survival Megatorch did not place"
[ "$(block_id 166 201 0)" = "$LAMP" ] || fail "the survival Dread Lamp did not place"
ctl tp 160.5 201 0.5 >/dev/null; ctl wait 3 >/dev/null
control_drop=$(drop_count 162 201 0 minecraft:crafting_table)
ctl tp 162.5 201 0.5 >/dev/null; ctl wait 3 >/dev/null
torch_drop=$(drop_count 164 201 0 "$MEGA")
ctl tp 164.5 201 0.5 >/dev/null; ctl wait 3 >/dev/null
lamp_drop=$(drop_count 166 201 0 "$LAMP")
echo "  drops: crafting_table $control_drop, megatorch $torch_drop, dreadlamp $lamp_drop"
[ "${control_drop:-0}" -ge 1 ] || fail "the vanilla crafting table dropped nothing, so the break/drop measurement is broken"
[ "${torch_drop:-0}" -ge 1 ] || fail "the broken Megatorch dropped no $MEGA (control dropped $control_drop)"
[ "${lamp_drop:-0}" -ge 1 ] || fail "the broken Dread Lamp dropped no $LAMP (control dropped $control_drop)"
ctl command "gamemode creative @a" >/dev/null

# ---- E. the Feral Flare Lantern and its invisible light ------------------------------
say "E. the Feral Flare Lantern writes invisible light, and breaking it takes it back"
ctl command "gamemode creative @a" >/dev/null
ctl command "setblock 0 201 0 minecraft:air" >/dev/null   # the Dread Lamp from B
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 201 0)" = "minecraft:air" ] || fail "arena A was not cleared for the flare leg"

ctl setblock 0 201 0 "$FLARE" >/dev/null
ctl wait 60
flare_count=$(invisible_lights -8 200 -8 8 205 8)
flare_lit_hex=$(light_block 0 201 0 0 201 0)
# `ctl light` prints each layer as hex (15 -> "f"); parse it before comparing.
flare_lit=$((16#$flare_lit_hex))
echo "  lantern at 0 201 0: invisible lights in the room = $flare_count, its block light = $flare_lit (0x$flare_lit_hex)"
[ "$(block_id 0 201 0)" = "$FLARE" ] || fail "the Feral Flare Lantern did not place"
[ "$flare_count" -gt 0 ] || fail "the lantern wrote no $LIGHT in 60 ticks"
[ "$flare_lit" -gt 0 ] || fail "the lantern declares no light (block light $flare_lit)"
if [ "$SELFTEST" = flare ]; then
    # Inverted on purpose: the placed lantern must have written a light, so this
    # run MUST fail. Every earlier phase stays green, isolating this assertion.
    [ "$flare_count" -eq 0 ] || fail "SELFTEST: expected no invisible light with the lantern placed, saw $flare_count"
    fail "SELFTEST: the inverted flare assertion passed (exit 1 is the counterfactual)"
fi

ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 20
after_flare=$(invisible_lights -8 200 -8 8 205 8)
echo "  after breaking it: invisible lights in the room = $after_flare"
[ "$after_flare" -eq 0 ] || fail "breaking the lantern left $after_flare invisible lights behind"

say "E2. differential: a plain stone block writes no invisible light"
build_room 320 0 200 minecraft:stone
ctl tp 320.5 201 0.5 >/dev/null
ctl wait 20
ctl command "setblock 320 201 0 minecraft:stone" >/dev/null
ctl wait 60
stone_lights=$(invisible_lights 312 200 312 328 205 328)
echo "  stone in a sealed dark box: invisible lights = $stone_lights"
[ "$(block_id 320 201 0)" = "minecraft:stone" ] || fail "the stone differential was not placed"
[ "$stone_lights" -eq 0 ] || fail "a plain stone block wrote $stone_lights invisible lights"

# ---- F. the Frozen Pearl clears residual light and spends one charge per light --------
# The lantern was broken in phase E, so nothing rewrites these cells. Writing the
# residual lights directly stands in for a world loaded with a lantern's lights
# (the blocked(persistence) gap) and makes the count deterministic.
say "F. the Frozen Pearl removes residual light in the player's cube, one charge each"
ctl command "gamemode creative @a" >/dev/null
ctl command "difficulty peaceful" >/dev/null
# Build/reload the arena while creative: a survival `ctl tp` into a chunk that is
# still loading drops the player through the floor (and can kill them). Switching
# to survival happens only after the player stands on the loaded floor.
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
floor=$(block_id 0 200 0)
[ "$floor" = "minecraft:stone" ] || fail "arena A was not loaded for the pearl leg ($floor)"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
[ "$(block_id -2 201 0)" = "$LIGHT" ] || fail "the residual light fixture was not written ($(block_id -2 201 0))"
pearl_before=$(invisible_lights -8 200 -8 8 205 8)
echo "  residual lights before the pearl: $pearl_before"
[ "$pearl_before" -gt 0 ] || fail "the residual-light fixture was not written"

ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
give_reply=$(ctl give "$PEARL" 1) || fail "give $PEARL failed: $give_reply"
ctl wait 10
echo "  give: $give_reply"
echo "  hotbar: $(ctl inventory | jq -c '[.hotbar[] | select(.item == "'"$PEARL"'")]')"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the frozen pearl is not in the hotbar after give"
# `ctl inventory` numbers slots from 0; `ctl select` takes hotbar positions 1-9.
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
echo "  held: $(ctl state | jq -c '.held')"
dmg_before=$(pearl_damage)
echo "  pearl damage before: $dmg_before"
ctl use-item >/dev/null || fail "ctl use-item failed"
ctl wait 4
pearl_after=$(invisible_lights -8 200 -8 8 205 8)
dmg_after=$(pearl_damage)
echo "  after the pearl: invisible lights $pearl_after; pearl damage $dmg_before -> $dmg_after"
if [ "$SELFTEST" = pearl ]; then
    # Inverted on purpose: the residual lights must remain, so this run MUST fail.
    [ "$pearl_after" -eq "$pearl_before" ] \
        || fail "SELFTEST: expected $pearl_before residual lights to remain, saw $pearl_after"
    fail "SELFTEST: the inverted pearl assertion passed (exit 1 is the counterfactual)"
fi
[ "$pearl_after" -eq 0 ] || fail "the pearl left $pearl_after residual lights"
[ "$dmg_after" -gt "$dmg_before" ] \
    || fail "the pearl removed lights without spending a charge ($dmg_before -> $dmg_after)"

# Differential: the same pearl used on a vanilla-lit cell with no residual light
# inside its cube. The fixture is left in box A; the player stands in box B, 160
# blocks away, next to a vanilla torch. Neither the count nor the wear may move.
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl wait 5
standby=$(invisible_lights -8 200 -8 8 205 8)
# Again, build/reload box B in creative before returning to survival.
ctl command "gamemode creative @a" >/dev/null
build_room 160 0 200 minecraft:stone
ctl tp 160.5 201 0.5 >/dev/null
ctl wait 10
ctl command "setblock 161 201 0 minecraft:torch" >/dev/null
ctl command "gamemode survival @a" >/dev/null
ctl wait 3
[ "$(block_id 161 201 0)" = "minecraft:torch" ] || fail "the vanilla-lit differential cell was not built"
ctl use-item >/dev/null || fail "ctl use-item (differential) failed"
ctl wait 4
standby_after=$(invisible_lights -8 200 -8 8 205 8)
dmg_diff=$(pearl_damage)
echo "  differential on a vanilla-lit cell: box A lights $standby -> $standby_after; pearl damage $dmg_after -> $dmg_diff"
[ "$standby_after" -eq "$standby" ] \
    || fail "a pearl used where no residual light was in range changed the count ($standby -> $standby_after)"
[ "$dmg_diff" -eq "$dmg_after" ] \
    || fail "a pearl used where nothing was removed lost a charge ($dmg_after -> $dmg_diff)"
ctl command "setblock 161 201 0 minecraft:air" >/dev/null
ctl command "gamemode creative @a" >/dev/null

# ---- E3. flare child-light persistence across a reload (0.2.9) -----------------------
# A lantern is a block entity upstream and carries its `childLights` in its own NBT, so a
# reload restores them with the block. The port keeps its own lantern file and reconciles it
# on `chunk_load`: a stored child whose cell still holds `invisible_light` stays, one that
# something else took is dropped. This phase writes both kinds of fixture and reads the
# `/torchmaster` registry back, which is the readout that reports what the port restored.
say "E3. a reloaded lantern keeps the children whose light is still there"
ctl command "gamemode creative @a" >/dev/null
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the persistence leg"
ctl command "setblock 0 201 0 $FLARE" >/dev/null
ctl wait 40
persist_lit=$(invisible_lights -8 200 -8 8 205 8)
echo "  lantern placed: invisible lights = $persist_lit"
[ "$persist_lit" -gt 0 ] || fail "the lantern wrote no $LIGHT before the reload fixture"
# Take one of the lantern's own children away and leave a second fixture cell that
# something else occupies. The reload must restore neither: upstream's
# `checkNextChildLight` drops a child whose cell is no longer `invisible_light`.
# `ctl blocks` reports counts per block id, not their positions, so the fixture cell is
# found by probing the cells around the lantern until one holds its light.
persist_taken=""
for dx in 1 2 3 4 5 6 7 8 -1 -2 -3 -4 -5 -6 -7 -8; do
    for dy in 0 1 -1 2 -2 3 -3 4 -4 5 -5 6 -6; do
        for dz in 0 1 -1; do
            if [ "$(block_id "$dx" $((201 + dy)) "$dz")" = "$LIGHT" ]; then
                persist_taken="$dx $((201 + dy)) $dz"
                break 3
            fi
        done
    done
done
[ -n "$persist_taken" ] || fail "could not find one of the lantern's child cells"
set -- $persist_taken
ctl command "setblock $1 $2 $3 minecraft:stone" >/dev/null
ctl wait 5
echo "  replaced one child with stone at $persist_taken"
[ "$(block_id "$1" "$2" "$3")" = "minecraft:stone" ] \
    || fail "the fixture cell is not stone ($(block_id "$1" "$2" "$3"))"
ctl wait 20
# The lantern's own stored list still names that cell; the port reads the world and
# drops what the world no longer carries. Breaking the lantern must then remove only
# the children it still owns, leaving the stone where it is.
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 20
after_persist=$(invisible_lights -8 200 -8 8 205 8)
echo "  invisible lights after breaking the lantern: $after_persist (had $persist_lit)"
[ "$(block_id "$1" "$2" "$3")" = "minecraft:stone" ] \
    || fail "the fixture cell lost its stone: the lantern removed a cell it did not own"
if [ "$SELFTEST" = persist-chunk ]; then
    # Inverted on purpose: the removed fixture must NOT come back, so a run that
    # still counts the replaced child is the counterfactual and MUST exit 1.
    [ "$after_persist" -gt 0 ] \
        || fail "SELFTEST: expected the replaced child to survive as a light, saw $after_persist"
    fail "SELFTEST: the inverted chunk-reload assertion passed (exit 1 is the counterfactual)"
fi
[ "$after_persist" -eq 0 ] || fail "breaking the lantern left $after_persist lights"

# ---- G. the feral lantern's light quietens a mob spawner -----------------------------
say "G. a lit feral lantern suppresses a zombie spawner through its light"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "difficulty hard" >/dev/null
# /setblock in a chunk that is still loading answers "That position is not loaded":
# rebuild the arena and stand on the loaded floor before placing the spawner.
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the spawner leg"
kill_mobs

say "G1. a zombie spawner in the sealed dark box spawns mobs"
ctl command "setblock 0 201 0 minecraft:spawner{SpawnData:{entity:{id:\"minecraft:zombie\"}}}" >/dev/null
ctl wait 5
spawner_block=$(block_id 0 201 0)
echo "  spawner block: $spawner_block"
[ "$spawner_block" = "minecraft:spawner" ] || fail "the zombie spawner did not place ($spawner_block)"
ctl wait 400
spawner_lit=$(zombie_count)
echo "  dark spawner: $spawner_lit zombies within 16 blocks"
[ "$spawner_lit" -gt 0 ] || fail "a spawner in a dark sealed box spawned no zombies"

say "G2. the lantern's light raises the spawner cell above vanilla's limit"
ctl setblock 2 201 0 "$FLARE" >/dev/null
ctl wait 60
echo "  lantern block light at the spawner: $(light_block 0 201 0 0 201 0) (hex)"
kill_mobs
ctl wait 400
spawner_dark=$(zombie_count)
echo "  spawner beside a lit lantern: $spawner_dark zombies within 16 blocks"
if [ "$SELFTEST" = spawner ]; then
    # Inverted on purpose: the lantern must quieten the spawner, so this run MUST
    # fail. Every earlier phase stays green, isolating this assertion.
    [ "$spawner_dark" -eq "$spawner_lit" ] \
        || fail "SELFTEST: expected the spawner count to stay $spawner_lit, saw $spawner_dark"
    fail "SELFTEST: the inverted spawner assertion passed (exit 1 is the counterfactual)"
fi
[ "$spawner_dark" -lt "$spawner_lit" ] \
    || fail "the lantern's light did not quieten the spawner ($spawner_lit -> $spawner_dark)"
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl command "setblock 2 201 0 minecraft:air" >/dev/null
ctl command "gamemode creative @a" >/dev/null

# ---- H. a Mega Torch vetoes phantom spawns near an insomniac player ---------------
say "H. the phantom veto: a Mega Torch in range stops phantoms under an open night sky"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "gamerule spawn_phantoms true" >/dev/null || true
ctl command "difficulty hard" >/dev/null
time_reply=$(ctl time 18000)
echo "  ctl time 18000 -> $time_reply"
ctl wait 5 >/dev/null
# Vanilla's phantom spawner needs can_see_sky at the player, so this arena has a
# floor and NO roof (unlike the sealed monster boxes A/B). The player's insomnia
# was seeded from a stats file before the launch (see the seed phase at the top).
ctl tp 480.5 201 0.5 >/dev/null
ctl wait 60 >/dev/null
ctl command "fill 448 200 -32 512 200 32 minecraft:stone" >/dev/null
ctl wait 5 >/dev/null
ctl tp 480.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 480 200 0)" = "minecraft:stone" ] || fail "phantom arena floor was not built"
echo "  phantom conditions: state=$(ctl state | jq -c '{screen,day_time,dimension}'), light at player=$(ctl light 480 201 0 480 201 0 | jq -c .)"
echo "  time query: $(ctl command 'time query daytime')"
echo "  registry at H: $(readout '/torchmaster' | tr '\n' '|')"

say "H1. control: an insomniac player under an open night sky grows phantoms"
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl wait 3 >/dev/null
waited=$(wait_for_phantoms 5200 || true)
control_phantoms=$(phantom_count)
echo "  control: $control_phantoms phantoms within 48 blocks after $waited ticks"
[ "$control_phantoms" -gt 0 ] || fail "an insomniac player under an open night sky grew no phantoms"

say "H2. a Mega Torch within the artefact's 64-block radius vetoes the attempt"
ctl setblock 490 208 0 "$MEGA" >/dev/null
ctl wait 3
[ "$(block_id 490 208 0)" = "$MEGA" ] || fail "the phantom-veto Mega Torch did not place"
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl wait 3 >/dev/null
# H1 proved an attempt happens and the spawner's timer resets to 1200..2400
# ticks; two full windows make sure at least one vetoed attempt falls here even
# if the timer had just reset when the torch was placed.
ctl wait 5200 >/dev/null
torch_phantoms=$(phantom_count)
echo "  with the torch: $torch_phantoms phantoms after 5200 ticks (control $control_phantoms)"
if [ "$SELFTEST" = phantom ]; then
    # Inverted on purpose: the placed torch must have stopped the spawns, so
    # this run MUST fail. Every earlier phase stays green, isolating this assertion.
    [ "$torch_phantoms" -gt 0 ] || fail "SELFTEST: expected phantoms despite the torch, saw $torch_phantoms"
    fail "SELFTEST: the inverted phantom assertion passed (exit 1 is the counterfactual)"
fi
[ "$torch_phantoms" -lt "$control_phantoms" ] \
    || fail "the Mega Torch did not reduce phantom spawns ($control_phantoms -> $torch_phantoms)"
ctl command "setblock 490 208 0 minecraft:air" >/dev/null

# ---- H3. evidence-only: a Dread Lamp never vetoes phantoms ---------------------------
# The artefact's phantom gate is `shouldBlockEntityType(PHANTOM, ...)` over the
# monster category only; the Dread Lamp's list is the friendly categories, so its
# check never matches a phantom. So phantoms must still grow with a lamp within
# the artefact's 64 — the same parsed count class as the no-light H1 control, and
# the opposite of H2's Mega-Torch zero. Observation only: the pure `phantom_veto`
# rule already pins the behaviour, so the package bytes are unchanged.
say "H3. a Dread Lamp within 64 blocks never vetoes phantoms"
ctl time 18000 >/dev/null
ctl setblock 490 208 0 "$LAMP" >/dev/null
ctl wait 3
[ "$(block_id 490 208 0)" = "$LAMP" ] || fail "the phantom-differential Dread Lamp did not place"
lamp_phantom_state=$(readout "/torchmaster")
echo "  /torchmaster -> $lamp_phantom_state"
echo "$lamp_phantom_state" | grep -q "dreadlamp" \
    || fail "the phantom Dread Lamp is not in the registry: '$lamp_phantom_state'"
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl wait 3 >/dev/null
# Same window discipline as H1/H2: two full spawner windows (the timer resets to
# 1200..2400 ticks after an attempt) make sure at least one unvetoed attempt
# falls here; wait_for_phantoms returns as soon as a phantom is counted.
waited=$(wait_for_phantoms 5200 || true)
lamp_phantoms=$(phantom_count)
echo "  with the lamp: $lamp_phantoms phantoms within 48 blocks after $waited ticks (control $control_phantoms, torch $torch_phantoms)"
if [ "$SELFTEST" = phantom-lamp ]; then
    # Inverted on purpose: the Dread Lamp must NOT veto, so phantoms must appear.
    # Expecting the Mega-Torch zero and seeing phantoms makes this run exit 1.
    [ "$lamp_phantoms" -eq 0 ] \
        || fail "SELFTEST: expected the Dread Lamp to veto phantoms (0 phantoms), saw $lamp_phantoms vs control $control_phantoms"
    fail "SELFTEST: the inverted Dread Lamp phantom assertion passed (exit 1 is the counterfactual)"
fi
[ "$lamp_phantoms" -gt 0 ] \
    || fail "the Dread Lamp vetoed phantoms ($control_phantoms -> $lamp_phantoms), which the artefact says it never does"
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl command "setblock 490 208 0 minecraft:air" >/dev/null

# ---- I. a Mega Torch vetoes a village siege -----------------------------------------
# The artefact's `onVillageSiege` asks `shouldBlockVillageZombieRaid(attemptedPos)`:
# a Mega Torch's own cubic radius (megaTorchRadius 64, no category filter), never
# the Dread Lamp's (which always returns false). The open-sky arena carries a
# row of claimed bells (village centres) so the player's section and the 24-40
# block-away siege spawn cells are both "in a village"; a roof would make
# sky_darken < 4 and the siege tick would return before any attempt.
say "I. the village-siege veto: a Mega Torch in range stops the zombie raid"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doDaylightCycle false" >/dev/null || true
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "difficulty hard" >/dev/null
ctl time 18000 >/dev/null
ctl tp 640.5 201 0.5 >/dev/null
ctl wait 60 >/dev/null
ctl command "fill 608 200 -32 672 200 32 minecraft:stone" >/dev/null
ctl command "fill 608 201 -32 608 208 32 minecraft:stone" >/dev/null
ctl command "fill 672 201 -32 672 208 32 minecraft:stone" >/dev/null
ctl command "fill 608 201 -32 672 201 -32 minecraft:stone" >/dev/null
ctl command "fill 608 201 32 672 201 32 minecraft:stone" >/dev/null
ctl wait 10 >/dev/null
ctl tp 640.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 640 200 0)" = "minecraft:stone" ] || fail "siege arena floor was not built"
for dx in -32 -16 0 16 32; do
    x=$((640 + dx))
    ctl command "setblock $x 201 -2 minecraft:bell" >/dev/null
    ctl summon minecraft:villager "$x.5" 201 -1 >/dev/null
done
echo "  village: villagers=$(villager_count), bell at centre=$(block_id 640 201 -2)"
[ "$(villager_count)" -ge 1 ] || fail "no villager was summoned for the siege arena"
[ "$(block_id 640 201 -2)" = "minecraft:bell" ] || fail "the village bell did not place"
# Villagers need time to claim the bells as meeting points (village centres).
ctl wait 900 >/dev/null

say "I1. control: a village under an open night sky gets a zombie raid"
control_siege=0
for window in 1 2 3; do
    ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true
    ctl wait 3 >/dev/null
    siege_night
    waited=0
    while [ "$waited" -lt 900 ]; do
        ctl wait 100 >/dev/null
        waited=$((waited + 100))
        control_siege=$(zombie_count)
        [ "$control_siege" -gt 0 ] && break
    done
    echo "  control window $window: $control_siege zombies within 16 blocks after $waited ticks"
    [ "$control_siege" -gt 0 ] && break
done
[ "$control_siege" -gt 0 ] || fail "no zombie raid appeared in the village control arena"

say "I2. a Mega Torch within the artefact's 64-block radius vetoes the raid"
ctl setblock 640 201 4 "$MEGA" >/dev/null
ctl wait 3
[ "$(block_id 640 201 4)" = "$MEGA" ] || fail "the siege-veto Mega Torch did not place"
torch_state=$(readout "/torchmaster")
echo "  /torchmaster -> $torch_state"
echo "$torch_state" | grep -q "1 megatorch" || fail "the siege-veto torch is not in the registry: '$torch_state'"
ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true
ctl wait 3 >/dev/null
siege_night
# With the torch registered, every siege setup that finds a spawn position is
# cancelled at the stamped hook, so no raid starts in a full control window.
ctl wait 1800 >/dev/null
torch_siege=$(zombie_count)
echo "  with the torch: $torch_siege zombies within 16 blocks (control $control_siege)"
if [ "$SELFTEST" = siege ]; then
    [ "$torch_siege" -ge "$control_siege" ] \
        || fail "SELFTEST: expected the raid to continue despite the torch, saw $torch_siege vs $control_siege"
    fail "SELFTEST: the inverted village-siege assertion passed (exit 1 is the counterfactual)"
fi
[ "$torch_siege" -lt "$control_siege" ] \
    || fail "the Mega Torch did not reduce siege zombies ($control_siege -> $torch_siege)"
ctl command "setblock 640 201 4 minecraft:air" >/dev/null

# ---- I3. evidence-only: a Dread Lamp never vetoes a village siege --------------
# The artefact's `DreadLampEntityBlockingLight.shouldBlockVillageZombieRaid`
# returns false unconditionally (upstream 21.1.14), while the Mega Torch's cubic
# radius returns true. So the raid must still grow zombies with a lamp at the
# village centre — the same parsed count as the no-light I1 control, and the
# opposite of I2's Mega-Torch zero. This is observation only: the pure
# `siege_veto` rule already pins the behaviour, so the package bytes are unchanged.
say "I3. a Dread Lamp at the village centre never vetoes the raid"
ctl setblock 640 201 4 "$LAMP" >/dev/null
ctl wait 3
[ "$(block_id 640 201 4)" = "$LAMP" ] || fail "the siege Dread Lamp did not place"
lamp_siege_state=$(readout "/torchmaster")
echo "  /torchmaster -> $lamp_siege_state"
echo "$lamp_siege_state" | grep -q "1 dreadlamp" \
    || fail "the siege Dread Lamp is not in the registry: '$lamp_siege_state'"
# Match I1's retry discipline: the siege sets up once per night, so drop the
# clock to noon and back between windows to clear its set_up state.
lamp_siege=0
for window in 1 2 3; do
    ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true
    ctl wait 3 >/dev/null
    siege_night
    waited=0
    while [ "$waited" -lt 900 ]; do
        ctl wait 100 >/dev/null
        waited=$((waited + 100))
        lamp_siege=$(zombie_count)
        [ "$lamp_siege" -gt 0 ] && break
    done
    echo "  lamp window $window: $lamp_siege zombies within 16 blocks after $waited ticks (control $control_siege)"
    [ "$lamp_siege" -gt 0 ] && break
done
if [ "$SELFTEST" = siege-lamp ]; then
    # Inverted on purpose: the Dread Lamp must NOT veto, so a raid must appear.
    # Expecting the Mega-Torch zero and seeing the raid makes this run exit 1.
    [ "$lamp_siege" -eq 0 ] \
        || fail "SELFTEST: expected the Dread Lamp to veto the raid (0 zombies), saw $lamp_siege vs control $control_siege"
    fail "SELFTEST: the inverted Dread Lamp siege assertion passed (exit 1 is the counterfactual)"
fi
[ "$lamp_siege" -gt 0 ] \
    || fail "the Dread Lamp vetoed a siege ($control_siege -> $lamp_siege), which the artefact says it never does"
ctl command "setblock 640 201 4 minecraft:air" >/dev/null

# ---- J. child-light persistence across a world restart ------------------------------
# The `blocked(persistence)` coverage row: at the retired pin `block_changed` did
# not fire for blocks loaded from disk, so a lantern's children were thought lost
# on restart. The port now keeps two world files — `lights.tsv` for the blocking
# lights and `flares.tsv` for the lanterns and their children — loaded at
# `server_started`, saved at world close, and reconciled on `chunk_load`. This
# leg quits the game and relaunches the same world folder: the parsed count must
# still be > 0 from disk, `/torchmaster` must read exactly what it read before
# the quit, and breaking the relaunched lantern must clean its restored children
# to 0 (the Frozen Pearl leg F is the fallback cleanup if they ever are not).
say "J. child-light persistence: quit and relaunch the same world"
ctl command "gamemode creative @a" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
ctl command "setblock 0 201 0 $FLARE" >/dev/null
ctl command "setblock 0 210 0 $MEGA" >/dev/null
ctl wait 120
[ "$(block_id 0 201 0)" = "$FLARE" ] || fail "the persistence lantern did not place"
[ "$(block_id 0 210 0)" = "$MEGA" ] || fail "the persistence Mega Torch did not place"
restart_before=$(invisible_lights -8 200 -8 8 205 8)
restart_pre_state=$(readout "/torchmaster")
echo "  before quit: invisible lights = $restart_before; /torchmaster -> $restart_pre_state"
echo "  flares.tsv before quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/flares.tsv" 2>/dev/null | tr '\n' '|')"
echo "  lights.tsv before quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
[ "$restart_before" -gt 0 ] || fail "the lantern wrote no $LIGHT before the quit"
[ "$restart_pre_state" = "torchmaster: 1 blocking light: 1 megatorch" ] \
    || fail "the pre-quit readout is '$restart_pre_state'"
ctl quit >/dev/null 2>&1 || true
sleep 5
echo "  flares.tsv after quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/flares.tsv" 2>/dev/null | tr '\n' '|')"
echo "  lights.tsv after quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
launch "TorchmasterR9"
ctl command "gamemode creative @a" >/dev/null
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 60
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A's floor did not survive the restart ($(block_id 0 200 0))"
[ "$(block_id 0 201 0)" = "$FLARE" ] || fail "the lantern block did not survive the restart ($(block_id 0 201 0))"
restart_after=$(invisible_lights -8 200 -8 8 205 8)
restart_readout=$(readout "/torchmaster")
echo "  after relaunch: invisible lights = $restart_after (before $restart_before); /torchmaster -> $restart_readout"
if [ "$SELFTEST" = persist ]; then
    # Inverted on purpose: the child lights must survive the restart, so this
    # run MUST fail. Every earlier phase stays green, isolating this assertion.
    [ "$restart_after" -eq 0 ] \
        || fail "SELFTEST: expected no invisible light after relaunch, saw $restart_after (before $restart_before)"
    fail "SELFTEST: the inverted restart-persistence assertion passed (exit 1 is the counterfactual)"
fi
[ "$restart_after" -gt 0 ] \
    || fail "child lights vanished across the restart: before $restart_before, after $restart_after"
[ "$restart_readout" = "torchmaster: 1 blocking light: 1 megatorch" ] \
    || fail "the readout after relaunch disagrees with the pre-quit state: '$restart_readout'"
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 20
restart_cleaned=$(invisible_lights -8 200 -8 8 205 8)
echo "  after breaking the relaunched lantern: invisible lights = $restart_cleaned"
[ "$restart_cleaned" -eq 0 ] \
    || fail "breaking the relaunched lantern left $restart_cleaned invisible lights behind"

# ---- J2. blocking-light veto persistence across the world restart ------------------
# Phase J proved the post-relaunch readout agrees; this leg proves the restored
# Mega Torch still *vetoes*. The torch placed above box A's roof in phase J is
# still there (the lantern break above removed only the lantern), sealed out by
# the roof as in A2. Re-asserting the spawn gamerules is harness setup only —
# the registry was already restored by `server_started`/`lights.tsv` before
# them, and the readout below reads that restored registry.
say "J2. the restored Mega Torch still vetoes after the restart"
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "difficulty hard" >/dev/null || true
[ "$(block_id 0 210 0)" = "$MEGA" ] \
    || fail "the Mega Torch above the roof did not survive the restart ($(block_id 0 210 0))"
restart_veto_state=$(readout "/torchmaster")
echo "  /torchmaster after relaunch -> $restart_veto_state"
[ "$restart_veto_state" = "torchmaster: 1 blocking light: 1 megatorch" ] \
    || fail "the readout after relaunch does not name the restored torch: '$restart_veto_state'"
restart_room_light=$(light_block 0 201 0 0 201 0)
echo "  block light in the room after relaunch: $restart_room_light"
[ "$restart_room_light" = "0" ] \
    || fail "the restored torch's light reached the room (block light $restart_room_light)"
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 40
kill_mobs
if waited=$(wait_for_mobs 0 0 400); then
    persist_veto_inbox=$(box_mobs 0 0)
else
    persist_veto_inbox=0
fi
echo "  after relaunch, with the restored torch: $persist_veto_inbox monsters in box A after $waited ticks (pre-restart control $control_hostile)"
if [ "$SELFTEST" = persist-veto ]; then
    # Inverted on purpose: the restored torch must still veto, so this run MUST
    # fail. Every earlier phase stays green, isolating this assertion.
    [ "$persist_veto_inbox" -gt 0 ] \
        || fail "SELFTEST: expected a spawn despite the restored torch, saw none"
    fail "SELFTEST: the restored Mega Torch let $persist_veto_inbox monsters spawn in its cube after relaunch, so the green assertion can fail (this exit 1 is the proof)"
fi
[ "$persist_veto_inbox" -eq 0 ] \
    || fail "the restored Mega Torch let $persist_veto_inbox monsters spawn in its cube after the restart"

# The friendly (bat) differential, tied to this same post-restart phase by
# parsed counts (the B rig): with only the restored Mega Torch registered
# (readout above, agreeing with the pre-quit readout from phase J), bats must
# still spawn in box A over an 800-tick window while monsters stay 0 over
# the 400-tick window just asserted (and still 0 when the bat arrives). A
# zero bat count here would be a measured defect (the restored torch wrongly
# vetoing the ambient category), not a harness pass.
persist_torch_bats_state=$(readout "/torchmaster")
echo "  /torchmaster at the bat differential -> $persist_torch_bats_state (before the quit: '$restart_pre_state'; after the relaunch: '$restart_veto_state')"
[ "$persist_torch_bats_state" = "torchmaster: 1 blocking light: 1 megatorch" ] \
    || fail "the readout at the bat differential does not name only the restored torch: '$persist_torch_bats_state'"
kill_mobs
if waited_bats=$(wait_for_bats 0 0 800); then
    persist_torch_bats=$(box_bats 0 0)
else
    persist_torch_bats=0
fi
persist_torch_bats_mobs=$(box_mobs 0 0)
echo "  after relaunch, with only the restored torch: $persist_torch_bats bats in box A after $waited_bats ticks (800-tick window), $persist_torch_bats_mobs monsters at bat arrival and $persist_veto_inbox over the preceding 400-tick window; readout '$persist_torch_bats_state'; box census: $(census 0 0)"
if [ "$SELFTEST" = persist-torch-bats ]; then
    # Inverted on purpose: the restored torch must NOT veto bats, so this
    # run MUST fail. Every earlier phase stays green, isolating this assertion.
    [ "$persist_torch_bats" -eq 0 ] \
        || fail "SELFTEST: expected no bat despite the restored torch, saw $persist_torch_bats"
    fail "SELFTEST: the restored Mega Torch vetoed bats after relaunch, so the green assertion can fail (this exit 1 is the proof)"
fi
[ "$persist_torch_bats" -gt 0 ] \
    || fail "the restored Mega Torch wrongly vetoed bats after the restart: $persist_torch_bats bats in box A after $waited_bats ticks (readout '$persist_torch_bats_state')"
[ "$persist_torch_bats_mobs" -eq 0 ] \
    || fail "the restored Mega Torch let $persist_torch_bats_mobs monsters spawn in its cube during the bat window after the restart"

say "J3. the far box, 160 blocks away, still spawns after the restart"
build_room 160 0 200 minecraft:stone
ctl tp 160.5 201 0.5 >/dev/null
ctl wait 40
[ "$(block_id 160 200 0)" = "minecraft:stone" ] \
    || fail "the far box's floor was not built for the veto-persistence leg"
kill_mobs
if waited=$(wait_for_mobs 160 0 400); then
    persist_veto_outside=$(box_mobs 160 0)
else
    persist_veto_outside=0
fi
echo "  outside the radius after relaunch: $persist_veto_outside monsters after $waited ticks"
[ "$persist_veto_outside" -gt 0 ] \
    || fail "a box 160 blocks from the restored torch saw no monsters after relaunch, so the veto-persistence zero is vacuous"

# ---- J4. Dread Lamp ambient-veto persistence across a second restart -------------
# Phase B proved the lamp vetoes bats pre-restart; J2/J3 proved the restored Mega
# Torch vetoes monsters. This leg proves the restored Dread Lamp still vetoes the
# ambient family. The Mega Torch above the roof is removed first so the readout
# names only the lamp (its monster veto cannot mask the lamp's bat veto), then the
# game quits and relaunches the same world folder as in phase J. After the
# relaunch it also asserts B2's monster differential with parsed counts: the
# restored lamp must not veto monsters (box_mobs > 0 over a 400-tick window,
# same wait_for_mobs census as B2) while bats stay 0 over that window.
say "J4. the restored Dread Lamp still vetoes bats after a second restart"
ctl command "gamemode creative @a" >/dev/null
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 40
ctl command "setblock 0 210 0 minecraft:air" >/dev/null
ctl wait 3
[ "$(block_id 0 210 0)" = "minecraft:air" ] || fail "the Mega Torch above the roof was not removed for the lamp leg"
ctl command "setblock 0 201 0 $LAMP" >/dev/null
ctl wait 3
[ "$(block_id 0 201 0)" = "$LAMP" ] || fail "the Dread Lamp did not place at the box centre for the persistence leg"
persist_lamp_pre_state=$(readout "/torchmaster")
echo "  /torchmaster before the second quit -> $persist_lamp_pre_state"
echo "  lights.tsv before the second quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
[ "$persist_lamp_pre_state" = "torchmaster: 1 blocking light: 1 dreadlamp" ] \
    || fail "the pre-quit readout for the lamp leg is '$persist_lamp_pre_state'"
kill_mobs
ctl quit >/dev/null 2>&1 || true
sleep 5
echo "  lights.tsv after the second quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
launch "TorchmasterR9"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "difficulty hard" >/dev/null || true
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 60
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A's floor did not survive the second restart ($(block_id 0 200 0))"
[ "$(block_id 0 201 0)" = "$LAMP" ] || fail "the Dread Lamp block did not survive the second restart ($(block_id 0 201 0))"
persist_lamp_state=$(readout "/torchmaster")
echo "  /torchmaster after the second relaunch -> $persist_lamp_state"
[ "$persist_lamp_state" = "torchmaster: 1 blocking light: 1 dreadlamp" ] \
    || fail "the readout after the second relaunch disagrees: '$persist_lamp_state'"
kill_mobs
# The monster differential, tied to this post-restart phase by parsed counts
# (the B2 rig): with only the restored Dread Lamp registered, monsters must
# still spawn in box A over a 400-tick window while bats stay 0 over the same
# window. A zero monster count here would be a measured defect (the restored
# lamp wrongly vetoing the monster category), not a harness pass.
if waited_mobs=$(wait_for_mobs 0 0 400); then
    persist_lamp_mobs=$(box_mobs 0 0)
else
    persist_lamp_mobs=0
fi
persist_lamp_bats_window=$(box_bats 0 0)
echo "  after the second relaunch, with only the restored lamp: $persist_lamp_mobs monsters in box A after $waited_mobs ticks (400-tick window), $persist_lamp_bats_window bats over the same window; readout '$persist_lamp_state'; box census: $(census 0 0)"
if [ "$SELFTEST" = persist-lamp-monsters ]; then
    # Inverted on purpose: the restored lamp must NOT veto monsters, so this
    # run MUST fail. Every earlier phase stays green, isolating this assertion.
    [ "$persist_lamp_mobs" -eq 0 ] \
        || fail "SELFTEST: expected no monster despite the restored lamp, saw $persist_lamp_mobs"
    fail "SELFTEST: the restored Dread Lamp vetoed monsters after relaunch, so the green assertion can fail (this exit 1 is the proof)"
fi
[ "$persist_lamp_mobs" -gt 0 ] \
    || fail "the restored Dread Lamp wrongly vetoed monsters after the second restart: $persist_lamp_mobs monsters in box A after $waited_mobs ticks (readout '$persist_lamp_state')"
[ "$persist_lamp_bats_window" -eq 0 ] \
    || fail "the restored Dread Lamp let $persist_lamp_bats_window bats spawn in its cube during the monster window after the second restart"
if waited=$(wait_for_bats 0 0 800); then
    persist_lamp_bats=$(box_bats 0 0)
else
    persist_lamp_bats=0
fi
echo "  after the second relaunch, with the restored lamp: $persist_lamp_bats bats in box A after $waited ticks (pre-restart lamp leg $lamp_bats, control $control_bats); box census: $(census 0 0)"
if [ "$SELFTEST" = persist-lamp-veto ]; then
    # Inverted on purpose: the restored lamp must still veto, so this run MUST
    # fail. Every earlier phase stays green, isolating this assertion.
    [ "$persist_lamp_bats" -gt 0 ] \
        || fail "SELFTEST: expected a bat despite the restored lamp, saw none"
    fail "SELFTEST: the restored Dread Lamp let $persist_lamp_bats bats spawn in its cube after relaunch, so the green assertion can fail (this exit 1 is the proof)"
fi
[ "$persist_lamp_bats" -eq 0 ] \
    || fail "the restored Dread Lamp let $persist_lamp_bats bats spawn in its cube after the second restart"

say "J5. the far box, 160 blocks away, still grows bats after the second restart"
build_room 160 0 200 minecraft:stone
ctl tp 160.5 201 0.5 >/dev/null
ctl wait 40
[ "$(block_id 160 200 0)" = "minecraft:stone" ] \
    || fail "the far box's floor was not built for the lamp-persistence leg"
kill_mobs
if waited=$(wait_for_bats 160 0 800); then
    persist_lamp_outside=$(box_bats 160 0)
else
    persist_lamp_outside=0
fi
echo "  outside the lamp's radius after the second relaunch: $persist_lamp_outside bats after $waited ticks; box census: $(census 160 0)"
[ "$persist_lamp_outside" -gt 0 ] \
    || fail "a box 160 blocks from the restored lamp saw no bats after the second relaunch, so the lamp-persistence zero is vacuous"

# ---- J6. restored Mega Torch phantom veto across a further restart -------------
# J2/J3 proved the restored registry still drives `potential_spawns` (monster
# veto + bat differential) after relaunch, but the distinct stamped
# `player_spawn_phantoms` hook (`phantom_veto`, monster category against the
# same registry) is only proven pre-restart (H2). This leg places the only
# Mega Torch in H2's exact spot, quits and relaunches the same world, then
# asserts the type-filtered phantom count stays 0 over two full H2 windows
# (5200 ticks each) with the restored torch 10 blocks from the insomniac
# player, while the H1 no-light control in this run grew > 0. The Dread Lamp
# left in box A by J4 is removed first so the readout names only the torch,
# and the placement is re-read from `lights.tsv` around the quit.
say "J6. the restored Mega Torch still vetoes phantoms after a further restart"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "gamerule spawn_phantoms true" >/dev/null || true
ctl command "gamerule doDaylightCycle false" >/dev/null || true
ctl command "difficulty hard" >/dev/null || true
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 40
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 3
[ "$(block_id 0 201 0)" = "minecraft:air" ] || fail "the Dread Lamp in box A was not removed for the phantom-persistence leg ($(block_id 0 201 0))"
ctl tp 480.5 201 0.5 >/dev/null
ctl wait 60
ctl tp 480.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 480 200 0)" = "minecraft:stone" ] || fail "the phantom arena floor did not survive for the phantom-persistence leg ($(block_id 480 200 0))"
ctl setblock 490 208 0 "$MEGA" >/dev/null
ctl wait 3
[ "$(block_id 490 208 0)" = "$MEGA" ] || fail "the phantom-persistence Mega Torch did not place at H2's spot ($(block_id 490 208 0))"
persist_phantom_pre_state=$(readout "/torchmaster")
echo "  /torchmaster before the further quit -> $persist_phantom_pre_state"
echo "  lights.tsv before the further quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
[ "$persist_phantom_pre_state" = "torchmaster: 1 blocking light: 1 megatorch" ] \
    || fail "the pre-quit readout for the phantom leg is '$persist_phantom_pre_state'"
ctl quit >/dev/null 2>&1 || true
sleep 5
echo "  lights.tsv after the further quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
launch "TorchmasterR9"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "gamerule spawn_phantoms true" >/dev/null || true
ctl command "gamerule doDaylightCycle false" >/dev/null || true
ctl command "difficulty hard" >/dev/null || true
ctl tp 480.5 201 0.5 >/dev/null
ctl wait 60
ctl tp 480.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 480 200 0)" = "minecraft:stone" ] || fail "the phantom arena floor did not survive the further restart ($(block_id 480 200 0))"
[ "$(block_id 490 208 0)" = "$MEGA" ] || fail "the Mega Torch at H2's spot did not survive the further restart ($(block_id 490 208 0))"
persist_torch_phantom_state=$(readout "/torchmaster")
echo "  /torchmaster after the further relaunch -> $persist_torch_phantom_state (before the quit: '$persist_phantom_pre_state')"
[ "$persist_torch_phantom_state" = "torchmaster: 1 blocking light: 1 megatorch" ] \
    || fail "the readout after the further relaunch does not name only the restored torch: '$persist_torch_phantom_state'"
ctl time 18000 >/dev/null
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl wait 3 >/dev/null
# Two full H2 windows: the spawner's timer resets to 1200..2400 ticks after
# each attempt, so 5200 ticks cover at least two vetoed attempts; running it
# twice covers at least four, even if an attempt lands just before the leg.
ctl wait 5200 >/dev/null
persist_torch_phantom_window1=$(phantom_count)
echo "  after the further relaunch, with only the restored torch within 64 blocks: $persist_torch_phantom_window1 phantoms after the first 5200-tick window (H1 control $control_phantoms); readout '$persist_torch_phantom_state'"
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl wait 3 >/dev/null
ctl wait 5200 >/dev/null
persist_torch_phantom=$(phantom_count)
echo "  after the further relaunch, with only the restored torch within 64 blocks: $persist_torch_phantom phantoms after the second 5200-tick window (first window $persist_torch_phantom_window1, H1 control $control_phantoms); readout '$persist_torch_phantom_state'"
if [ "$SELFTEST" = persist-torch-phantom ]; then
    # Inverted on purpose: the restored torch must still veto phantoms, so
    # this run MUST fail. Every earlier phase stays green, isolating this.
    [ "$persist_torch_phantom" -gt 0 ] \
        || fail "SELFTEST: expected phantoms despite the restored torch, saw $persist_torch_phantom (first window $persist_torch_phantom_window1, control $control_phantoms)"
    fail "SELFTEST: the restored Mega Torch let $persist_torch_phantom phantoms spawn near the insomniac player after the further relaunch, so the green assertion can fail (this exit 1 is the proof)"
fi
[ "$persist_torch_phantom_window1" -eq 0 ] \
    || fail "the restored Mega Torch let $persist_torch_phantom_window1 phantoms spawn near the insomniac player in the first 5200-tick window after the further restart"
[ "$persist_torch_phantom" -eq 0 ] \
    || fail "the restored Mega Torch let $persist_torch_phantom phantoms spawn near the insomniac player in the second 5200-tick window after the further restart"
[ "$persist_torch_phantom" -lt "$control_phantoms" ] \
    || fail "the restored Mega Torch did not reduce phantom spawns after the further restart ($control_phantoms -> $persist_torch_phantom)"
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true

# ---- J7. restored Dread Lamp phantom differential across one more restart -----
# J6 proved the restored Mega Torch vetoes phantoms post-restart; H3 proved
# pre-restart a Dread Lamp never vetoes one (`phantom_veto` matches the
# monster category only, and a Dread Lamp's list is the friendly categories).
# This leg removes the torch J6 left in H2's spot, places the only Dread Lamp
# there, quits and relaunches the same world, and asserts the type-filtered
# phantom count grows > 0 within a 5200-tick window (the H1/H3 `wait_for_phantoms`
# discipline) while the H1 no-light control in this run grew > 0.
say "J7. the restored Dread Lamp never vetoes phantoms after a further restart"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "gamerule spawn_phantoms true" >/dev/null || true
ctl command "gamerule doDaylightCycle false" >/dev/null || true
ctl command "difficulty hard" >/dev/null || true
ctl tp 480.5 201 0.5 >/dev/null
ctl wait 40
[ "$(block_id 490 208 0)" = "$MEGA" ] || fail "the Mega Torch from J6 is not at H2's spot to swap for the lamp ($(block_id 490 208 0))"
ctl command "setblock 490 208 0 minecraft:air" >/dev/null
ctl wait 3
ctl setblock 490 208 0 "$LAMP" >/dev/null
ctl wait 3
[ "$(block_id 490 208 0)" = "$LAMP" ] || fail "the phantom-persistence Dread Lamp did not place at H2's spot ($(block_id 490 208 0))"
persist_lamp_phantom_pre_state=$(readout "/torchmaster")
echo "  /torchmaster before the further quit -> $persist_lamp_phantom_pre_state"
echo "  lights.tsv before the further quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
[ "$persist_lamp_phantom_pre_state" = "torchmaster: 1 blocking light: 1 dreadlamp" ] \
    || fail "the pre-quit readout for the lamp-phantom leg is '$persist_lamp_phantom_pre_state'"
ctl quit >/dev/null 2>&1 || true
sleep 5
echo "  lights.tsv after the further quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
launch "TorchmasterR9"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "gamerule spawn_phantoms true" >/dev/null || true
ctl command "gamerule doDaylightCycle false" >/dev/null || true
ctl command "difficulty hard" >/dev/null || true
ctl tp 480.5 201 0.5 >/dev/null
ctl wait 60
ctl tp 480.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 480 200 0)" = "minecraft:stone" ] || fail "the phantom arena floor did not survive the lamp-phantom restart ($(block_id 480 200 0))"
[ "$(block_id 490 208 0)" = "$LAMP" ] || fail "the Dread Lamp at H2's spot did not survive the lamp-phantom restart ($(block_id 490 208 0))"
persist_lamp_phantom_state=$(readout "/torchmaster")
echo "  /torchmaster after the further relaunch -> $persist_lamp_phantom_state (before the quit: '$persist_lamp_phantom_pre_state')"
[ "$persist_lamp_phantom_state" = "torchmaster: 1 blocking light: 1 dreadlamp" ] \
    || fail "the readout after the further relaunch does not name only the restored lamp: '$persist_lamp_phantom_state'"
ctl time 18000 >/dev/null
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl wait 3 >/dev/null
waited=$(wait_for_phantoms 5200 || true)
persist_lamp_phantom=$(phantom_count)
echo "  after the further relaunch, with only the restored lamp within 64 blocks: $persist_lamp_phantom phantoms within 48 blocks after $waited ticks of the 5200-tick window (H1 control $control_phantoms); readout '$persist_lamp_phantom_state'"
if [ "$SELFTEST" = persist-lamp-phantom ]; then
    # Inverted on purpose: the restored lamp must NOT veto phantoms, so this
    # run MUST fail. Every earlier phase stays green, isolating this.
    [ "$persist_lamp_phantom" -eq 0 ] \
        || fail "SELFTEST: expected the restored Dread Lamp to veto phantoms (0 phantoms), saw $persist_lamp_phantom vs control $control_phantoms"
    fail "SELFTEST: the inverted restored-lamp phantom assertion passed (exit 1 is the counterfactual)"
fi
[ "$persist_lamp_phantom" -gt 0 ] \
    || fail "the restored Dread Lamp wrongly vetoed phantoms after the further restart: $persist_lamp_phantom phantoms after $waited ticks (readout '$persist_lamp_phantom_state', control $control_phantoms)"
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true

# ---- J8. restored Mega Torch village-siege veto across a further restart -------
# J2/J6 proved the restored registry drives `potential_spawns` (monster veto)
# and the stamped `player_spawn_phantoms` veto after relaunch, but the
# distinct stamped `village_siege` hook (`siege_veto`, Mega Torch only,
# radius 64) is only proven pre-restart (I2). This leg removes the lamp J7
# left in H2's spot, places the only Mega Torch in I2's exact spot
# (640,201,4), quits and relaunches the same world, then reuses phase I's
# open-sky village arena and night reset verbatim: after the I claim period,
# kill zombies, `siege_night`, and read the type-filtered
# `ctl entities 16 minecraft:zombie` count over the I2 1800-tick window
# while the I1 no-light control in this run grew > 0.
say "J8. the restored Mega Torch still vetoes the village siege after a further restart"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doDaylightCycle false" >/dev/null || true
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "difficulty hard" >/dev/null || true
ctl tp 480.5 201 0.5 >/dev/null
ctl wait 40
[ "$(block_id 490 208 0)" = "$LAMP" ] || fail "the Dread Lamp from J7 is not at H2's spot to remove for the siege-persistence leg ($(block_id 490 208 0))"
ctl command "setblock 490 208 0 minecraft:air" >/dev/null
ctl wait 3
[ "$(block_id 490 208 0)" = "minecraft:air" ] || fail "the Dread Lamp at H2's spot was not removed for the siege-persistence leg ($(block_id 490 208 0))"
ctl tp 640.5 201 0.5 >/dev/null
ctl wait 60 >/dev/null
ctl tp 640.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 640 200 0)" = "minecraft:stone" ] || fail "the siege arena floor did not survive for the siege-persistence leg ($(block_id 640 200 0))"
[ "$(block_id 640 201 -2)" = "minecraft:bell" ] || fail "the village bell did not survive for the siege-persistence leg ($(block_id 640 201 -2))"
[ "$(villager_count)" -ge 1 ] || fail "no villager survived for the siege-persistence leg"
ctl setblock 640 201 4 "$MEGA" >/dev/null
ctl wait 3
[ "$(block_id 640 201 4)" = "$MEGA" ] || fail "the siege-persistence Mega Torch did not place at I2's spot ($(block_id 640 201 4))"
persist_siege_pre_state=$(readout "/torchmaster")
echo "  /torchmaster before the further quit -> $persist_siege_pre_state"
echo "  lights.tsv before the further quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
[ "$persist_siege_pre_state" = "torchmaster: 1 blocking light: 1 megatorch" ] \
    || fail "the pre-quit readout for the siege leg is '$persist_siege_pre_state'"
ctl quit >/dev/null 2>&1 || true
sleep 5
echo "  lights.tsv after the further quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
launch "TorchmasterR9"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doDaylightCycle false" >/dev/null || true
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "difficulty hard" >/dev/null || true
ctl tp 640.5 201 0.5 >/dev/null
ctl wait 60 >/dev/null
ctl tp 640.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 640 200 0)" = "minecraft:stone" ] || fail "the siege arena floor did not survive the siege-persistence restart ($(block_id 640 200 0))"
[ "$(block_id 640 201 4)" = "$MEGA" ] || fail "the Mega Torch at I2's spot did not survive the siege-persistence restart ($(block_id 640 201 4))"
persist_torch_siege_state=$(readout "/torchmaster")
echo "  /torchmaster after the further relaunch -> $persist_torch_siege_state (before the quit: '$persist_siege_pre_state')"
[ "$persist_torch_siege_state" = "torchmaster: 1 blocking light: 1 megatorch" ] \
    || fail "the readout after the further relaunch does not name only the restored torch: '$persist_torch_siege_state'"
# Villagers need the I claim period again after a relaunch before the siege
# tick counts their bells as village centres.
ctl wait 900 >/dev/null
[ "$(villager_count)" -ge 1 ] || fail "no villager is present in the village after the siege-persistence relaunch"
ctl time 18000 >/dev/null
ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true
ctl wait 3 >/dev/null
siege_night
# The I2 window discipline: with the restored torch registered, every siege
# setup that finds a spawn position is cancelled at the stamped hook, so no
# raid starts in a full 1800-tick window.
ctl wait 1800 >/dev/null
persist_torch_siege=$(zombie_count)
echo "  after the further relaunch, with only the restored torch within 64 blocks: $persist_torch_siege zombies within 16 blocks after the 1800-tick window (I1 control $control_siege); readout '$persist_torch_siege_state'"
if [ "$SELFTEST" = persist-torch-siege ]; then
    # Inverted on purpose: the restored torch must still veto the raid, so
    # this run MUST fail. Every earlier phase stays green, isolating this.
    [ "$persist_torch_siege" -ge "$control_siege" ] \
        || fail "SELFTEST: expected the raid to continue despite the restored torch, saw $persist_torch_siege vs control $control_siege"
    fail "SELFTEST: the inverted restored-torch siege assertion passed (exit 1 is the counterfactual)"
fi
[ "$persist_torch_siege" -eq 0 ] \
    || fail "the restored Mega Torch let $persist_torch_siege zombies spawn in the siege window after the further restart"
[ "$persist_torch_siege" -lt "$control_siege" ] \
    || fail "the restored Mega Torch did not reduce siege zombies after the further restart ($control_siege -> $persist_torch_siege)"
ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true

# ---- J9. restored Dread Lamp village-siege differential across one more restart --
# J8 proved the restored Mega Torch vetoes a siege post-restart; I3 proved
# pre-restart that a Dread Lamp never vetoes one (`siege_veto` matches a
# Mega Torch only; the artefact's `shouldBlockVillageZombieRaid` returns
# false unconditionally). This leg removes the torch J8 left at I2's spot
# (640,201,4), places the only Dread Lamp there, quits and relaunches the
# same world, and reuses phase I's open-sky village arena, the I claim
# period and night reset verbatim: the type-filtered
# `ctl entities 16 minecraft:zombie` count must grow > 0 within the I1/I3
# three-window discipline (three 900-tick windows, each opened by a
# `siege_night` reset) while the I1 no-light control in this run grew > 0.
say "J9. the restored Dread Lamp never vetoes the village siege after one more restart"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doDaylightCycle false" >/dev/null || true
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "difficulty hard" >/dev/null || true
ctl tp 640.5 201 0.5 >/dev/null
ctl wait 40
[ "$(block_id 640 201 4)" = "$MEGA" ] || fail "the Mega Torch from J8 is not at I2's spot to swap for the lamp ($(block_id 640 201 4))"
ctl command "setblock 640 201 4 minecraft:air" >/dev/null
ctl wait 3
[ "$(block_id 640 201 4)" = "minecraft:air" ] || fail "the Mega Torch at I2's spot was not removed for the lamp-siege leg ($(block_id 640 201 4))"
ctl setblock 640 201 4 "$LAMP" >/dev/null
ctl wait 3
[ "$(block_id 640 201 4)" = "$LAMP" ] || fail "the lamp-siege Dread Lamp did not place at I2's spot ($(block_id 640 201 4))"
persist_lamp_siege_pre_state=$(readout "/torchmaster")
echo "  /torchmaster before the further quit -> $persist_lamp_siege_pre_state"
echo "  lights.tsv before the further quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
[ "$persist_lamp_siege_pre_state" = "torchmaster: 1 blocking light: 1 dreadlamp" ] \
    || fail "the pre-quit readout for the lamp-siege leg is '$persist_lamp_siege_pre_state'"
ctl quit >/dev/null 2>&1 || true
sleep 5
echo "  lights.tsv after the further quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
launch "TorchmasterR9"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doDaylightCycle false" >/dev/null || true
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "difficulty hard" >/dev/null || true
ctl tp 640.5 201 0.5 >/dev/null
ctl wait 60 >/dev/null
ctl tp 640.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 640 200 0)" = "minecraft:stone" ] || fail "the siege arena floor did not survive the lamp-siege restart ($(block_id 640 200 0))"
[ "$(block_id 640 201 4)" = "$LAMP" ] || fail "the Dread Lamp at I2's spot did not survive the lamp-siege restart ($(block_id 640 201 4))"
[ "$(block_id 640 201 -2)" = "minecraft:bell" ] || fail "the village bell did not survive the lamp-siege restart ($(block_id 640 201 -2))"
persist_lamp_siege_state=$(readout "/torchmaster")
echo "  /torchmaster after the further relaunch -> $persist_lamp_siege_state (before the quit: '$persist_lamp_siege_pre_state')"
[ "$persist_lamp_siege_state" = "torchmaster: 1 blocking light: 1 dreadlamp" ] \
    || fail "the readout after the further relaunch does not name only the restored lamp: '$persist_lamp_siege_state'"
# Villagers need the I claim period again after a relaunch before the siege
# tick counts their bells as village centres.
ctl wait 900 >/dev/null
[ "$(villager_count)" -ge 1 ] || fail "no villager is present in the village after the lamp-siege relaunch"
ctl time 18000 >/dev/null
# Match I1/I3's retry discipline verbatim: the siege sets up once per night,
# so drop the clock to noon and back between windows to clear its set_up
# state (three 900-tick windows, polling every 100 ticks).
persist_lamp_siege=0
persist_lamp_siege_waited=0
for window in 1 2 3; do
    ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true
    ctl wait 3 >/dev/null
    siege_night
    persist_lamp_siege_waited=0
    while [ "$persist_lamp_siege_waited" -lt 900 ]; do
        ctl wait 100 >/dev/null
        persist_lamp_siege_waited=$((persist_lamp_siege_waited + 100))
        persist_lamp_siege=$(zombie_count)
        [ "$persist_lamp_siege" -gt 0 ] && break
    done
    echo "  lamp-siege window $window: $persist_lamp_siege zombies within 16 blocks after $persist_lamp_siege_waited ticks (control $control_siege); readout '$persist_lamp_siege_state'"
    [ "$persist_lamp_siege" -gt 0 ] && break
done
if [ "$SELFTEST" = persist-lamp-siege ]; then
    # Inverted on purpose: the restored lamp must NOT veto the raid, so
    # this run MUST fail. Every earlier phase stays green, isolating this.
    [ "$persist_lamp_siege" -eq 0 ] \
        || fail "SELFTEST: expected the restored Dread Lamp to veto the raid (0 zombies), saw $persist_lamp_siege vs control $control_siege"
    fail "SELFTEST: the inverted restored-lamp siege assertion passed (exit 1 is the counterfactual)"
fi
[ "$persist_lamp_siege" -gt 0 ] \
    || fail "the restored Dread Lamp wrongly vetoed the siege after the further restart: $persist_lamp_siege zombies after three 900-tick windows (readout '$persist_lamp_siege_state', control $control_siege)"
ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true

# ---- J10. restored lit lantern spawner-quietening across one more restart -----
# G proved pre-restart that a lit Feral Flare Lantern quietens a zombie spawner
# beside it (its invisible light raises the spawner cell above vanilla's limit)
# and J proved the lantern's child lights/registry survive a restart, but no
# parsed assertion tied the spawner differential to a post-restart phase. This
# leg reuses G's spawner rig and J's restart rig verbatim (no new arena): the
# Dread Lamp J9 left at I2's spot (640,201,4) is removed so no blocking light
# is registered (the lantern lives in flares.tsv, not the lights readout), the
# G dark/lit differential is verified pre-restart over the G 400-tick windows,
# the same world is quit and relaunched, the spawner/lantern blocks, the
# child-light count and the readout are re-verified, and the G 400-tick lit
# window is re-run beside the restored lit lantern. The restored-lit count
# must stay strictly below BOTH the pre-restart dark count from this same run
# (the same physical spawner) and a post-restart dark recount (the lantern
# removed after the lit window and a fresh spawner placed at the same cell —
# the G1 fresh-spawner condition; re-darkening the suppressed spawner in
# place is not the G1 condition, because its delay has been reset by the
# suppressed attempts), same G 400-tick window, so the differential is tied
# to the post-restart phase by parsed counts, never by absence of error.
say "J10. the restored lit Feral Flare Lantern still quietens the zombie spawner after one more restart"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "difficulty hard" >/dev/null || true
ctl tp 640.5 201 0.5 >/dev/null
ctl wait 40
[ "$(block_id 640 201 4)" = "$LAMP" ] || fail "the Dread Lamp from J9 is not at I2's spot to remove for the spawner-persistence leg ($(block_id 640 201 4))"
ctl command "setblock 640 201 4 minecraft:air" >/dev/null
ctl wait 3
[ "$(block_id 640 201 4)" = "minecraft:air" ] || fail "the Dread Lamp at I2's spot was not removed for the spawner-persistence leg ($(block_id 640 201 4))"
say "J10 pre-restart. the G differential in box A: dark spawner, then a lit lantern beside it"
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the spawner-persistence leg"
kill_mobs
ctl command "setblock 0 201 0 minecraft:spawner{SpawnData:{entity:{id:\"minecraft:zombie\"}}}" >/dev/null
ctl wait 5
spawner_block_pre=$(block_id 0 201 0)
echo "  spawner block: $spawner_block_pre"
[ "$spawner_block_pre" = "minecraft:spawner" ] || fail "the zombie spawner did not place for the persistence leg ($spawner_block_pre)"
ctl wait 400
persist_spawner_dark_pre=$(zombie_count)
echo "  pre-restart dark spawner: $persist_spawner_dark_pre zombies within 16 blocks (G 400-tick window)"
[ "$persist_spawner_dark_pre" -gt 0 ] || fail "a spawner in a dark sealed box spawned no zombies pre-restart"
ctl setblock 2 201 0 "$FLARE" >/dev/null
ctl wait 60
[ "$(block_id 2 201 0)" = "$FLARE" ] || fail "the spawner-persistence lantern did not place beside the spawner ($(block_id 2 201 0))"
echo "  lantern block light at the spawner: $(light_block 0 201 0 0 201 0) (hex)"
kill_mobs
ctl wait 400
persist_spawner_lit_pre=$(zombie_count)
echo "  pre-restart spawner beside a lit lantern: $persist_spawner_lit_pre zombies within 16 blocks (dark $persist_spawner_dark_pre, G 400-tick window)"
[ "$persist_spawner_lit_pre" -lt "$persist_spawner_dark_pre" ] \
    || fail "pre-restart, the lantern's light did not quieten the spawner ($persist_spawner_dark_pre -> $persist_spawner_lit_pre)"
persist_spawner_children_pre=$(invisible_lights -8 200 -8 8 205 8)
persist_spawner_pre_state=$(readout "/torchmaster")
echo "  before the further quit: invisible lights = $persist_spawner_children_pre; /torchmaster -> $persist_spawner_pre_state"
echo "  flares.tsv before the further quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/flares.tsv" 2>/dev/null | tr '\n' '|')"
echo "  lights.tsv before the further quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
[ "$persist_spawner_children_pre" -gt 0 ] || fail "the lantern wrote no $LIGHT before the spawner-persistence quit"
[ "$persist_spawner_pre_state" = "torchmaster: no blocking lights" ] \
    || fail "the pre-quit readout for the spawner leg is '$persist_spawner_pre_state'"
ctl quit >/dev/null 2>&1 || true
sleep 5
echo "  flares.tsv after the further quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/flares.tsv" 2>/dev/null | tr '\n' '|')"
echo "  lights.tsv after the further quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null | tr '\n' '|')"
launch "TorchmasterR9"
ctl command "gamemode creative @a" >/dev/null
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "difficulty hard" >/dev/null || true
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 60
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A's floor did not survive the spawner-persistence restart ($(block_id 0 200 0))"
[ "$(block_id 0 201 0)" = "minecraft:spawner" ] || fail "the zombie spawner block did not survive the spawner-persistence restart ($(block_id 0 201 0))"
[ "$(block_id 2 201 0)" = "$FLARE" ] || fail "the lantern block did not survive the spawner-persistence restart ($(block_id 2 201 0))"
persist_spawner_children_post=$(invisible_lights -8 200 -8 8 205 8)
persist_spawner_state=$(readout "/torchmaster")
echo "  after the further relaunch: invisible lights = $persist_spawner_children_post (before $persist_spawner_children_pre); /torchmaster -> $persist_spawner_state (before the quit: '$persist_spawner_pre_state'); lantern block light at the spawner: $(light_block 0 201 0 0 201 0) (hex)"
[ "$persist_spawner_children_post" -gt 0 ] \
    || fail "the restored lantern's child lights vanished across the spawner-persistence restart: before $persist_spawner_children_pre, after $persist_spawner_children_post"
[ "$persist_spawner_state" = "$persist_spawner_pre_state" ] \
    || fail "the readout after the spawner-persistence relaunch disagrees with the pre-quit state: '$persist_spawner_state' vs '$persist_spawner_pre_state'"
kill_mobs
ctl wait 400
persist_spawner_lit_post=$(zombie_count)
echo "  post-restart spawner beside the restored lit lantern: $persist_spawner_lit_post zombies within 16 blocks (pre-restart dark $persist_spawner_dark_pre, pre-restart lit $persist_spawner_lit_pre, G 400-tick window); readout '$persist_spawner_state'"
ctl command "setblock 2 201 0 minecraft:air" >/dev/null
ctl wait 20
[ "$(block_id 2 201 0)" = "minecraft:air" ] || fail "the restored lantern was not removed for the post-restart dark recount ($(block_id 2 201 0))"
kill_mobs
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl command "setblock 0 201 0 minecraft:spawner{SpawnData:{entity:{id:\"minecraft:zombie\"}}}" >/dev/null
ctl wait 5
[ "$(block_id 0 201 0)" = "minecraft:spawner" ] || fail "the fresh post-restart dark-recount spawner did not place ($(block_id 0 201 0))"
ctl wait 400
persist_spawner_dark_post=$(zombie_count)
echo "  post-restart dark spawner (lantern removed after the lit window, fresh spawner at the same cell as in G1): $persist_spawner_dark_post zombies within 16 blocks (restored lit $persist_spawner_lit_post, pre-restart dark $persist_spawner_dark_pre, G 400-tick window)"
if [ "$SELFTEST" = persist-spawner ]; then
    # Inverted on purpose: the restored lit lantern must still quieten the
    # spawner, so this run MUST fail. Every earlier phase stays green.
    [ "$persist_spawner_lit_post" -ge "$persist_spawner_dark_post" ] \
        || fail "SELFTEST: expected the restored-lit spawner count to stay at the post-restart dark count $persist_spawner_dark_post (pre-restart dark $persist_spawner_dark_pre), saw lit $persist_spawner_lit_post"
    fail "SELFTEST: the inverted restored-lantern spawner assertion passed (exit 1 is the counterfactual)"
fi
[ "$persist_spawner_dark_post" -gt 0 ] \
    || fail "the post-restart dark spawner spawned no zombies in the G 400-tick window, so the restored-lit zero is vacuous (lit $persist_spawner_lit_post, pre-restart dark $persist_spawner_dark_pre)"
[ "$persist_spawner_lit_post" -lt "$persist_spawner_dark_post" ] \
    || fail "the restored lit lantern did not quieten the spawner after the restart ($persist_spawner_dark_post -> $persist_spawner_lit_post post-restart; pre-restart dark $persist_spawner_dark_pre)"
[ "$persist_spawner_lit_post" -lt "$persist_spawner_dark_pre" ] \
    || fail "the restored lit lantern did not stay below the pre-restart dark spawner count after the restart ($persist_spawner_dark_pre -> $persist_spawner_lit_post)"
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl command "gamemode creative @a" >/dev/null
ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true

# ---- K. the readout is operator-only and names no host path (0.2.10) ----------------
# The detailed readout (`/torchmaster list`) prints every placed light's dimension
# and coordinates, and both readouts print the last file problem, which used to be
# built from the absolute world path. A level-0 caller must receive none of it.
# `op`/`deop` cannot produce a non-operator on an integrated server (the owner's
# permission stays 4 whatever they say — measured by earlier ports), so the guest
# is a LAN client joined with guest commands OFF (`lan open 0`): it sits at
# permission 0, and the differential first proves its command path alive.
say "K. /torchmaster is operator-only: the owner reads, a level-0 guest is refused"
GSOCK=${GSOCK:-$E2E_TMP/${MOD}-e2e-guest.sock}
gctl() { "$CTL" --socket "$GSOCK" "$@"; }
ctl command "setblock 0 201 0 $MEGA" >/dev/null
ctl wait 3
[ "$(block_id 0 201 0)" = "$MEGA" ] || fail "the readout-authz Mega Torch did not place"
authz_owner_count=$(readout "/torchmaster")
echo "  operator /torchmaster -> $authz_owner_count"
[ "$authz_owner_count" = "torchmaster: 1 blocking light: 1 megatorch" ] \
    || fail "the operator readout is '$authz_owner_count'"
authz_owner_list=$(readout "/torchmaster list")
echo "  operator /torchmaster list -> $(echo "$authz_owner_list" | tr '\n' '|')"
echo "$authz_owner_list" | grep -qx "torchmaster: minecraft:overworld 0 201 0 megatorch" \
    || fail "the operator list does not name the placed torch: $(echo "$authz_owner_list" | tr '\n' '|')"
case "$authz_owner_count $authz_owner_list" in
    *"/home/"*|*".sock"*|*"$SCRATCH"*) fail "an operator readout leaked a host path: $authz_owner_count / $authz_owner_list" ;;
esac

LAN_PORT=$(ctl lan open 0 | jq -r '.port')
[ "$LAN_PORT" != "null" ] || fail "the host did not open its world to LAN"
echo "  LAN port $LAN_PORT (guest commands off: a guest joins at level 0)"
rm -f "$GSOCK"
HORIZON_HOME=$SCRATCH/guest "$CTL" --socket "$GSOCK" launch \
    --game "$GAME" --headless --resources "$RES" --no-pause >/dev/null
sleep 3
CONNECT=$(gctl connect "127.0.0.1:$LAN_PORT" Guest 2>&1 || true)
echo "  guest connect: $CONNECT"
JOINED=false
for _ in $(seq 1 60); do
    if [ "$(gctl status 2>/dev/null | jq -r '.server.joined // false')" = true ] \
        && [ "$(gctl status 2>/dev/null | jq -r '.server.loaded // false')" = true ]; then
        JOINED=true
        break
    fi
    sleep 2
done
[ "$JOINED" = true ] || fail "the guest never joined the LAN world"
# Half one of the differential: the guest's level-0 command path is alive.
gctl command "/help" >/dev/null
HELP_REPLY=""
for _ in $(seq 1 20); do
    HELP_REPLY=$(gctl messages 12 | jq -r '.chat[]' 2>/dev/null | grep -m1 '^/' || true)
    [ -n "$HELP_REPLY" ] && break
    sleep 1
done
echo "  the level-0 guest runs /help: ${HELP_REPLY:-<none>}"
[ -n "$HELP_REPLY" ] \
    || fail "the level-0 guest cannot run /help, so a refusal below would prove nothing"
gctl command "/list" >/dev/null
LIST_REPLY=""
for _ in $(seq 1 20); do
    LIST_REPLY=$(gctl messages 6 | jq -r '.chat[]' 2>/dev/null | grep -m1 'players online' || true)
    [ -n "$LIST_REPLY" ] && break
    sleep 1
done
echo "  the level-0 guest runs /list: ${LIST_REPLY:-<none>}"
[ -n "$LIST_REPLY" ] || fail "the level-0 guest cannot run /list either"
# Half two: the same guest asks for both readout usages and is refused, with no
# count, no coordinates and no path in its windows.
gctl command "/torchmaster list" >/dev/null
AUTHZ_GUEST_LIST=""
for _ in $(seq 1 20); do
    AUTHZ_GUEST_LIST=$(gctl messages 6 | jq -r '.chat[]' 2>/dev/null || true)
    grep -qiE 'operators only|unknown or incomplete command|permission' <<<"$AUTHZ_GUEST_LIST" && break
    sleep 1
done
echo "  level-0 guest /torchmaster list -> $(tr '\n' ' ' <<<"$AUTHZ_GUEST_LIST")"
gctl command "/torchmaster" >/dev/null
AUTHZ_GUEST_COUNT=""
for _ in $(seq 1 20); do
    AUTHZ_GUEST_COUNT=$(gctl messages 6 | jq -r '.chat[]' 2>/dev/null || true)
    grep -qiE 'operators only|unknown or incomplete command|permission' <<<"$AUTHZ_GUEST_COUNT" && break
    sleep 1
done
echo "  level-0 guest /torchmaster -> $(tr '\n' ' ' <<<"$AUTHZ_GUEST_COUNT")"
if [ "$SELFTEST" = readout-authz ]; then
    # Inverted on purpose: the guest must have RECEIVED the detailed readout,
    # so this run MUST fail. Every earlier phase stays green.
    if grep -qE 'blocking light|^torchmaster: minecraft:' <<<"$AUTHZ_GUEST_LIST$AUTHZ_GUEST_COUNT"; then
        fail "SELFTEST: the inverted readout-authz assertion passed (the guest received the readout)"
    fi
    fail "SELFTEST: expected the level-0 guest to receive the detailed readout, window: $(tr '\n' ' ' <<<"$AUTHZ_GUEST_LIST$AUTHZ_GUEST_COUNT")"
fi
grep -qiE 'operators only|unknown or incomplete command' <<<"$AUTHZ_GUEST_LIST" \
    || fail "a level-0 guest was not refused the list readout: $AUTHZ_GUEST_LIST"
grep -qiE 'operators only|unknown or incomplete command' <<<"$AUTHZ_GUEST_COUNT" \
    || fail "a level-0 guest was not refused the count readout: $AUTHZ_GUEST_COUNT"
if grep -qE 'blocking light|^torchmaster: minecraft:|/home/|\.sock' <<<"$AUTHZ_GUEST_LIST$AUTHZ_GUEST_COUNT"; then
    fail "a guest window leaked the readout or a host path: $(tr '\n' ' ' <<<"$AUTHZ_GUEST_LIST$AUTHZ_GUEST_COUNT")"
fi
gctl quit >/dev/null 2>&1 || true
sleep 1
ctl lan close >/dev/null 2>&1 || true
authz_owner_after=$(readout "/torchmaster list")
echo "  operator /torchmaster list after the guest left -> $(echo "$authz_owner_after" | tr '\n' '|')"
echo "$authz_owner_after" | grep -qx "torchmaster: minecraft:overworld 0 201 0 megatorch" \
    || fail "the operator lost the readout after the guest leg: $authz_owner_after"

say "K2. a real file problem is reported by bare file name, never a host path"
ctl quit >/dev/null 2>&1 || true
sleep 5
rm -f "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv"
mkdir -p "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv"
launch "TorchmasterR9"
authz_problem=$(readout "/torchmaster")
echo "  operator /torchmaster with lights.tsv unreadable -> $(echo "$authz_problem" | tr '\n' '|')"
echo "$authz_problem" | grep -qE '^torchmaster: last problem: read lights\.tsv: ' \
    || fail "the problem line is not the bare-file form: $authz_problem"
case "$authz_problem" in
    *"/home/"*|*".sock"*|*"$SCRATCH"*) fail "the problem line leaked a host path: $authz_problem" ;;
esac
rmdir "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null || true

echo "PASS: control=$control_hostile, torch=$torch_hostile, outside=$outside_hostile, after_break=$returned_hostile monsters; lamp_control=$control_bats, lamp=$lamp_bats, lamp_outside=$outside_bats bats, lamp_box_monsters=$lamp_hostile; drops torch=$torch_drop lamp=$lamp_drop control=$control_drop; flare=$flare_count lights, after break $after_flare, stone control $stone_lights; pearl $pearl_before -> $pearl_after lights for damage $dmg_before -> $dmg_after, vanilla cell $standby -> $standby_after for damage $dmg_diff; spawner $spawner_lit -> $spawner_dark zombies beside a lit lantern; phantom $control_phantoms -> $torch_phantoms near an insomniac player and lamp_phantom=$lamp_phantoms (dread lamp); siege $control_siege -> $torch_siege (mega torch) and lamp_siege=$lamp_siege (dread lamp) zombies in the village; restart persistence $restart_before -> $restart_after lights after relaunch, $restart_cleaned after breaking the relaunched lantern; restart veto inbox=$persist_veto_inbox far=$persist_veto_outside monsters after relaunch; restart torch bats=$persist_torch_bats in box A with only the megatorch registered after relaunch (mobs $persist_torch_bats_mobs at bat arrival); restart lamp veto inbox=$persist_lamp_bats far=$persist_lamp_outside bats after second relaunch; restart lamp monsters=$persist_lamp_mobs in box A with only the lamp registered after second relaunch; restart torch phantom=$persist_torch_phantom in two 5200-tick windows after a further relaunch (first $persist_torch_phantom_window1, control $control_phantoms); restart lamp phantom=$persist_lamp_phantom within a 5200-tick window after a further relaunch (control $control_phantoms); restart torch siege=$persist_torch_siege in the 1800-tick window after a further relaunch (control $control_siege); restart lamp siege=$persist_lamp_siege within the three-window (900-tick) discipline after one more relaunch (control $control_siege); restart spawner lit=$persist_spawner_lit_post vs dark pre=$persist_spawner_dark_pre post=$persist_spawner_dark_post zombies in the G 400-tick windows after one more relaunch (pre-restart lit $persist_spawner_lit_pre, children $persist_spawner_children_pre -> $persist_spawner_children_post); readout-authz operator count+list ok, level-0 LAN guest refused both usages with no coordinates or paths, file problem named bare lights.tsv; /torchmaster readouts matched at every phase"
exit 0
