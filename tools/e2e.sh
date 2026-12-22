#!/usr/bin/env bash
# In-game proof for Torchmaster 0.2.2 (pin 0a875da, Minecraft 26.3): the Mega Torch
# and the Dread Lamp veto natural spawns, a light out of range vetoes nothing, a broken
# light drops its item, and `/torchmaster` is the readout that replaced the five `log`
# calls R9 refused.
#
# A native `.hmod` cannot load on an unmodded game, so GAME must be a game the launcher
# built with this port:
#
#   eval "$(ports/tools/hosted workflow env (gh-slice.sh) torchmaster)"
#   ports/tools/gh-slice.sh (hosted) torchmaster            # build + leased e2e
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
#   * SELFTEST=flare-config — only M's hard-cap window is inverted: the
#     lantern must stop at exactly 2 invisible lights under
#     feralFlareLanternLightCountHardcap = 2, so expecting the cap to be
#     ignored (count != 2) and seeing exactly 2 makes this leg exit 1.
#   * SELFTEST=flare-clamp — only S's high-lantern box is inverted: the drawn
#     y must clamp to the surface heightmap + 4, so expecting the lantern's
#     own box to fill (the unclamped draw) and seeing it empty makes this
#     leg exit 1.
#   * SELFTEST=flare-minlight — only T's minimum-light window is inverted: at
#     feralFlareMinLightLevel = 0 no cell can be below the minimum, so
#     expecting the lantern to fill the cube and seeing it empty makes this
#     leg exit 1.
#   * SELFTEST=pearl-config — only U's capped pearl window is inverted: at
#     frozenPearlDurability = 2 a fresh pearl must remove exactly 2 lights
#     (3 -> 1) and leave the hand, so expecting the cap to be ignored
#     (count != 1) and seeing exactly 1 makes this leg exit 1.
#   * SELFTEST=siege-config — only N1's restored-veto window is inverted:
#     with blockVillageSieges back at true the Mega Torch must veto the raid,
#     so expecting one makes this leg exit 1.
#   * SELFTEST=override-config — only O's creeper assertion is inverted: with
#     megaTorchEntityBlockListOverrides = ["-minecraft:creeper"] the creeper
#     must get through the Mega Torch, so expecting no creeper makes this
#     leg exit 1.
#   * SELFTEST=override-lamp-natural — only O2's `+minecraft:creeper`
#     assertion is inverted: with dreadLampEntityBlockListOverrides =
#     ["+minecraft:creeper"] the creeper must be vetoed by the Dread Lamp,
#     so expecting the entry to be ignored (a creeper) makes this leg
#     exit 1 (evidence-only: the pure rule already pins it, the package
#     is unchanged).
#   * SELFTEST=override-phantom — only P1's phantom assertion is inverted:
#     with megaTorchEntityBlockListOverrides = ["-minecraft:phantom"] the
#     phantom must get through the Mega Torch, so expecting no phantom
#     makes this leg exit 1.
#   * SELFTEST=override-phantom-lamp — only P3's phantom assertion is
#     inverted: with dreadLampEntityBlockListOverrides =
#     ["+minecraft:phantom"] the phantom must be vetoed by the Dread Lamp,
#     so expecting it to be ignored makes this leg exit 1 (evidence-only:
#     the pure rule already pins it, the package is unchanged).
#   * SELFTEST=override-lamp-artificial — only P4's `+minecraft:zombie`
#     assertion is inverted: with dreadLampEntityBlockListOverrides =
#     ["+minecraft:zombie"] the zombie spawn must be vetoed by the Dread
#     Lamp on the widened artificial path, so expecting the entry to be
#     ignored (a zombie) makes this leg exit 1 (evidence-only: the shared
#     pure rule already pins it, the package is unchanged).
#   * SELFTEST=override-phantom-lamp-minus — only P5's phantom assertion is
#     inverted: the Dread Lamp's category list never vetoes a phantom, so
#     dreadLampEntityBlockListOverrides = ["-minecraft:phantom"] removes
#     nothing and the phantom must still grow; expecting the entry to be
#     honoured (0 phantoms) makes this leg exit 1 (evidence-only: the pure
#     rule already pins it, the package is unchanged).
#   * SELFTEST=persist-pearl — only J11's post-restart pearl-removal
#     assertion is inverted: the restored residual lights must be
#     removed by the pearl, so expecting them to remain makes this
#     leg exit 1 (evidence-only, unchanged).
#   * SELFTEST=worn-pearl — only J12's worn-stack exhaustion assertion
#     is inverted: a pearl at damage 1023 with 3 fixture lights must
#     remove exactly 1 and leave the hand, so expecting all 3 lights
#     to remain makes this leg exit 1 (evidence-only, unchanged).
#   * SELFTEST=worn-pearl-offhand — only J13's off-hand worn-stack
#     exhaustion assertion is inverted: a pearl at damage 1023 in the
#     off hand with 3 fixture lights must remove exactly 1 and empty
#     the off hand, so expecting all 3 lights to remain makes this leg
#     exit 1 (evidence-only, unchanged).
#   * SELFTEST=spent-pearl — only J14's spent-stack assertion is
#     inverted: a pearl given directly at damage 1024 with 3 fixture
#     lights must remove exactly 0 and stay held, so expecting all 3
#     lights to be removed makes this leg exit 1 (evidence-only).
#   * SELFTEST=overcap-pearl — only J15's over-cap assertion is
#     inverted: a pearl given directly at damage 1030 with 3 fixture
#     lights must remove exactly 0 and stay held at damage 1030, so
#     expecting all 3 lights to be removed makes this leg exit 1.
#   * SELFTEST=overcap-pearl-offhand — only J16's over-cap off-hand
#     assertion is inverted: a pearl at damage 1030 in the off hand
#     with 3 fixture lights must remove exactly 0 and stay in the off
#     hand at damage 1030 (main hand empty), so expecting all 3
#     lights to be removed makes this leg exit 1 (evidence-only).
#   * SELFTEST=spent-pearl-offhand — only J17's spent off-hand
#     assertion is inverted: a pearl at damage 1024 (the cap) in the
#     off hand with 3 fixture lights must remove exactly 0 and stay
#     in the off hand at damage 1024 (main hand empty), so expecting
#     all 3 lights to be removed makes this leg exit 1 (evidence-only).
#   * SELFTEST=both-hands-pearl — only J18's offhand-untouched
#     assertion is inverted: with a fresh main-hand pearl and a spent
#     off-hand pearl, one click must be consumed by the main hand
#     (cube 3 -> 0, main damage 0 -> 3, offhand still 1024 held), so
#     expecting the off-hand spent pearl to be touched makes exit 1.
#   * SELFTEST=both-hands-spent-main — only J19's fall-through
#     assertion is inverted: with a spent main-hand pearl (1024) and a
#     fresh off-hand pearl (0 at slot 504), measured behaviour is
#     fall-through (cube 3 -> 0, main still 1024 held, offhand 0 -> 3),
#     so expecting the fresh off-hand pearl untouched makes exit 1.
#   * SELFTEST=both-hands-worn-main — only J20's offhand-remainder
#     assertion is inverted: with a worn main-hand pearl (1023, one
#     charge) and a fresh off-hand pearl (0 at slot 504), expected
#     sequential processing is cube 3 -> 0, main spent/gone (held
#     none), offhand 0 -> 2 (durability_left 1022, carried 1), so
#     expecting the off-hand pearl untouched makes exit 1.
#   * SELFTEST=both-hands-worn-both — only J21's cube-remainder
#     assertion is inverted: with a worn main-hand pearl (1023) and a
#     worn off-hand pearl (1023 at slot 504), expected double spend
#     is cube 3 -> 1 (main spent/gone held none, offhand spent/gone
#     none, carried 0), so expecting all 3 lights cleared (cube
#     3 -> 0, no remainder) makes exit 1.
#   * SELFTEST=both-hands-spent-main-worn-off — only J22's
#     offhand-spent assertion is inverted: with a spent main-hand
#     pearl (1024) and a worn off-hand pearl (1023 at slot 504),
#     expected fall-through with limited charge is cube 3 -> 2
#     (main still 1024 held, offhand spent/gone none, carried 1),
#     so expecting the worn off-hand pearl untouched (damage 1023
#     still held) makes exit 1.
#   * SELFTEST=both-hands-worn-main-spent-off — only J23's
#     offhand-still-spent assertion is inverted: with a worn
#     main-hand pearl (1023, one charge) and a spent off-hand
#     pearl (1024 at slot 504), expected sequential processing
#     is cube 3 -> 2 (main spent/gone held none, offhand still
#     1024 held, carried 1), so expecting the spent off-hand
#     pearl spent/gone makes exit 1.
#   * SELFTEST=both-hands-fresh-fresh — only J24's
#     offhand-still-fresh assertion is inverted: with a fresh
#     main-hand pearl (0 componentless) and a fresh off-hand
#     pearl (0 at slot 504 componentless), expected sequential
#     processing with no double charge is cube 3 -> 0 (main
#     0 -> 3 still held, offhand still 0 held, carried 2), so
#     expecting the fresh off-hand pearl touched makes exit 1.
#   * SELFTEST=both-hands-fresh-main-worn-off — only J25's
#     offhand-still-worn assertion is inverted: with a fresh
#     main-hand pearl (0 componentless) and a worn off-hand
#     pearl (1023 at slot 504, durability_left 1), expected
#     sequential processing is cube 3 -> 0 (main 0 -> 3 still
#     held, offhand still 1023 held, carried 2), so expecting
#     the worn off-hand pearl spent/gone or moved makes exit 1.
#   * SELFTEST=both-hands-spent-spent — only J26's
#     both-still-spent assertion is inverted: with a spent
#     main-hand pearl (1024) and a spent off-hand pearl
#     (1024 at slot 504), expected is no removal and no write
#     in either hand (cube 3 -> 3, main still 1024 held,
#     offhand still 1024 held, carried 2), so expecting a
#     spend (a light removed or a stack touched/gone) makes exit 1.
#   * SELFTEST=both-hands-overcap-overcap — only J27's
#     both-still-overcap assertion is inverted: with an
#     over-cap main-hand pearl (1030) and an over-cap off-hand
#     pearl (1030 at slot 504), expected is no removal and no
#     write in either hand (cube 3 -> 3, main still 1030 held,
#     offhand still 1030 held, carried 2), so expecting a
#     spend (a light removed or a stack touched/gone) makes exit 1.
#   * SELFTEST=both-hands-overcap-main-fresh-off — only J28's
#     offhand-still-fresh assertion is inverted: with an
#     over-cap main-hand pearl (1030) and a fresh off-hand
#     pearl (0 at slot 504 componentless), expected is
#     fall-through with no write in the main hand (cube 3 -> 0,
#     main still 1030 held, offhand 0 -> 3 still held, carried
#     2), so expecting the fresh off-hand pearl untouched
#     makes exit 1.
#   * SELFTEST=both-hands-overcap-main-worn-off — only J29's
#     offhand-still-worn assertion is inverted: with an
#     over-cap main-hand pearl (1030) and a worn off-hand
#     pearl (1023 at slot 504, durability_left 1), expected
#     is fall-through with no write in the main hand (cube
#     3 -> 2, main still 1030 held, offhand 1023 -> spent/gone
#     none, carried 1), so expecting the worn off-hand pearl
#     untouched makes exit 1.
#   * SELFTEST=both-hands-overcap-main-spent-off — only J30's
#     both-still-held assertion is inverted: with an
#     over-cap main-hand pearl (1030) and a spent off-hand
#     pearl (1024 at slot 504), expected is no removal and no
#     write in either hand (cube 3 -> 3, main still 1030 held,
#     offhand still 1024 held, carried 2), so expecting a
#     spend (a light removed or a stack touched/gone) makes
#     exit 1.
#   * SELFTEST=both-hands-fresh-main-overcap-off — only J31's
#     offhand-still-overcap assertion is inverted: with a fresh
#     main-hand pearl (0 componentless) and an over-cap off-hand
#     pearl (1030 at slot 504, durability_left 0), expected is
#     main-hand consumption with no write in the off hand (cube
#     3 -> 0, main 0 -> 3 still held, offhand still 1030 held,
#     carried 2), so expecting the over-cap off-hand pearl
#     spent/gone or moved makes exit 1.
#   * SELFTEST=both-hands-worn-main-overcap-off — only J32's
#     offhand-still-overcap assertion is inverted: with a worn
#     main-hand pearl (1023, one charge) and an over-cap off-hand
#     pearl (1030 at slot 504), expected is sequential processing
#     with no write in the off hand (cube 3 -> 2, main spent/gone
#     held none, offhand still 1030 held, carried 1), so expecting
#     the over-cap off-hand pearl spent/gone or moved makes exit 1.
#   * SELFTEST=both-hands-spent-main-overcap-off — only J33's
#     both-still-held assertion is inverted: with a spent
#     main-hand pearl (1024) and an over-cap off-hand pearl
#     (1030 at slot 504), expected is no removal and no write
#     in either hand (cube 3 -> 3, main still 1024 held,
#     offhand still 1030 held, carried 2), so expecting a
#     spend (a light removed or a stack touched/gone) makes
#     exit 1.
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
#   J11. Frozen Pearl cleanup of restored residual lights after a restart:
#      F proved pre-restart cleanup and J/J10 proved lights survive a restart,
#      but no parsed assertion tied the pearl to a post-restart phase. A lantern
#      writes child lights, the game quits and relaunches the same world, the
#      restored count is read > 0, then the pearl used in range must return the
#      pearl-cube count to 0 at exactly one damage per removed light, while the
#      same pearl beside a vanilla cell changes nothing (the F differential).
#      The restored lantern keeps writing after relaunch (J's count grew), so
#      the leg freezes it before the pearl snapshot: its radius-16 cube's air
#      cells become glowstone (`replace minecraft:air` preserves the lights).
#      Glowstone, not stone: a pearl-emptied cell is air again and a live lantern
#      would rewrite it (measured in the first J11 attempt: cube 48 -> 1 with
#      damage exactly 48); surrounded by glowstone its block light stays >= 10,
#      below the lantern's placement threshold is never met, so it cannot be
#      rewritten. Two equal snapshots 25 ticks apart (five cadence attempts)
#      prove no new light is written between the snapshot and the pearl use, and
#      a further 25-tick wait after the use proves none is written after it
#      either. Expected counts
#      are derived before the leg from the pure rule: the pearl cube is the
#      player's block ±15 (`PEARL_RADIUS`), so the snapshot box is exactly that
#      cube, and a fresh pearl's damage after the use equals that count
#      (`pearl_removals`: one charge per in-range light).
#   J12. Frozen Pearl worn-stack exhaustion: the cap/spent stop is pinned by
#      pure unit tests (`pearl_removals` at damage 1023/1024) and fresh
#      removal is proven in game (F, J11), but no in-game assertion drove a
#      worn pearl to exhaustion. The fixture is the F rig (no lantern: the
#      box is emptied by `build_room`, so no live lantern can rewrite a
#      pearl-emptied cell — the J11 glowstone lesson; two equal pearl-cube
#      snapshots 25 ticks apart prove the fixture is stable before the use).
#      Expected counts, derived before the leg from the pure rule: a pearl
#      at damage 1023 (`PEARL_DURABILITY - 1`) with exactly 3 fixture lights
#      in its cube spends its last charge on exactly 1 light (3 -> 2),
#      reaches damage 1024 (spent), and leaves the hand; the count is still
#      2 after a further 25 ticks. Differential (chosen): a fresh pearl on
#      the same re-fixtured 3-light cube removes all 3 (3 -> 0, damage
#      0 -> 3), proving the fixture/count is live and the cap was binding.
#      The worn pearl is fixtured with console give component syntax
#      (`give @a torchmaster:frozen_pearl[minecraft:damage=1023] 1`, the
#      simplemagnets worn-item precedent) and the parsed inventory damage
#      must read exactly 1023 before the use.
#   J13. Frozen Pearl off-hand worn-stack exhaustion: J12 proves the
#      main-hand `Hand::Main` write; the glue's `Hand::Off` branch
#      (`src/lib.rs:587-590`, spent write `:596`, worn write `:598-600`)
#      is the same rule on the other slot. Route (verified first at
#      the pin): `item replace entity @a weapon.offhand with
#      torchmaster:frozen_pearl[minecraft:damage=1023] 1` fixtures the
#      off hand with components (`commands/items.rs:195-196` maps
#      `weapon.offhand` to `Slot::Offhand`, slot_set writes
#      `self.offhand` at `:717-721`; the pin test at `:2479` puts
#      components and a count on exactly that slot), parsed back as
#      `ctl inventory` `.offhand` slot 504 with damage/durability_left
#      (`agent/mod.rs:850`, `:418-428`). Use: `ctl use-item` is a
#      right mouse click (`agent/mod.rs:1576`); `startUseItem` tries
#      the main hand first, then the off hand (client
#      `first_person.rs:1013` over `Hand::BOTH`; server
#      `item_actions.rs:60-74` with `with_hand`, `held` resolving
#      `Hand::Off` to `OFFHAND_SLOT` at `held_items.rs:89-93`). An
#      empty main hand cannot consume the click (`use_hand.rs:402-404`
#      returns false on an empty stack), so with the main hand empty
#      the off hand's turn fires the pearl with `event.hand == Off`.
#      Expected counts, derived from the pure rule as in J12: off-hand
#      pearl at damage 1023 (`durability_left` 1 parsed from slot
#      504) + 3 fixture lights -> exactly 1 removed (3 -> 2), spent
#      at 1024 so the off hand reads empty, main hand unchanged
#      (parsed held still none), still 2 after 25 ticks.
#      Differential (chosen): a fresh pearl in the off hand on the
#      same re-fixtured 3-light cube removes all 3 (3 -> 0, off-hand
#      damage 0 -> 3), proving the fixture/count and the off-hand
#      worn write with the same rig J12 used for the main hand.
#   J14. Frozen Pearl spent stack given directly (damage at cap):
#      J12/J13 drive a worn pearl to exhaustion in game, but no leg
#      fixtures a stack already at damage 1024 (the pure rule's spent
#      stop was unit-tested only). Route (verified first at the pin):
#      console give `[minecraft:damage=1024]` — `command_item_stack`
#      decodes damage with only a non-negative clamp
#      (`horizon-items/item_data.rs:2009`, no max_damage clamp), no
#      possession sweep removes a held max-damage stack, and parsed
#      inventory reports `durability_left` saturating at 0
#      (`agent/mod.rs:428`). Main hand via the J12 rig (chosen
#      pre-play: the hand the gap line names, no off-hand fallthrough
#      needed); the parsed fixture (damage 1024, durability_left 0,
#      held item) is asserted before the use, so a runtime coercion
#      fails as a fixture failure. Expected, from the pure rule
#      (`pearl_is_spent` at 1024 -> charges 0 -> the glue's wear write
#      is skipped): exactly 0 removed (3 -> 3), damage still 1024,
#      stack still held, still 3 after 25 ticks.
#      Differential (chosen, J12 precedent): a fresh pearl on the
#      same re-fixtured 3-light cube removes all 3 (3 -> 0, damage
#      0 -> 3), proving the fixture/count is live.
#   J15. Frozen Pearl over-cap stack given directly (damage 1030):
#      J14 fixtures a stack already at the cap in game, but a stack
#      past it (1030 > max_damage 1024) is unit-tested only
#      (`a_pearl_over_its_cap...`). Route (verified first at the pin,
#      `evidence/torchmaster/overcap-pearl/grep-verdicts.log`):
#      console give `[minecraft:damage=1030]` — the decode floors at
#      zero only (`horizon-items/item_data.rs:2009`, no max_damage
#      clamp on the give/decode/parsed path), and parsed inventory
#      reports the raw damage with `durability_left` saturating at 0
#      (`agent/mod.rs:420-428`). Main hand, the J14 rig (chosen
#      pre-play); the parsed fixture (damage 1030, durability_left 0,
#      max_damage 1024, held item) is asserted before the use, so a
#      runtime coercion fails as a fixture failure. Expected, from
#      the pure rule (`pearl_is_spent` at damage >= max -> charges 0
#      -> the glue's wear write is skipped): exactly 0 removed
#      (3 -> 3), damage still 1030, stack still held, still 3 after
#      25 ticks. Differential (chosen, J14 precedent): a fresh pearl
#      on the same re-fixtured 3-light cube removes all 3
#      (3 -> 0, damage 0 -> 3).
#   J16. Frozen Pearl over-cap stack in the OFF hand (damage 1030):
#      J13 proves the worn off-hand path (damage 1023) and J15 the
#      over-cap main-hand path (1030), but no leg combines them.
#      Route (verified first at the pin,
#      `evidence/torchmaster/overcap-offhand/grep-verdicts.log`):
#      console `item replace entity @a weapon.offhand with
#      ...[minecraft:damage=1030]` — cmd_item builds its stack through
#      the same command_item_stack decode as give (floor only, no
#      clamp), equipment_slot_accepts takes Slot::Offhand, and slot_set
#      stores it verbatim; parsed inventory at slot 504 reports the raw
#      damage with durability_left saturating at 0. The J13 rig (chosen
#      pre-play): F no-lantern 3-light fixture, two equal snapshots 25
#      ticks apart, main hand empty and asserted so the click falls
#      through to the off hand, and the parsed fixture (offhand item,
#      damage 1030, durability_left 0, max_damage 1024, main held none)
#      asserted before the use, so a runtime coercion fails as a
#      fixture failure. Expected, from the pure rule (spent -> charges
#      0 -> the glue's wear write, incl. its Hand::Off branch, is
#      skipped): exactly 0 removed (3 -> 3), offhand damage still
#      1030, stack still in the off hand, main hand still none, still
#      3 after 25 ticks. Differential (chosen, J13 precedent): a fresh
#      pearl in the off hand on the same re-fixtured cube removes all
#      3 (3 -> 0, offhand damage 0 -> 3, main hand still none).
#   J17. Frozen Pearl spent stack in the OFF hand (damage 1024, the cap):
#      J13 proves the worn off-hand path (damage 1023), J16 the over-cap
#      off-hand path (1030) and J14 the at-cap main-hand path (1024), but
#      no leg combines the at-cap value with the off hand. Route (verified
#      first at the pin, `evidence/torchmaster/spent-offhand/grep-verdicts.log`,
#      re-derived for the item-replace route at exactly 1024): console
#      `item replace entity @a weapon.offhand with
#      ...[minecraft:damage=1024]` — cmd_item builds its stack through
#      the same command_item_stack decode as give (floor only, no clamp),
#      equipment_slot_accepts takes Slot::Offhand, and slot_set stores it
#      verbatim; parsed inventory at slot 504 reports the raw damage with
#      durability_left saturating at 0. The J13/J16 rig (chosen pre-play):
#      F no-lantern 3-light fixture, two equal snapshots 25 ticks apart,
#      main hand empty and asserted so the click falls through to the off
#      hand, and the parsed fixture (offhand item, damage 1024,
#      durability_left 0, max_damage 1024, main held none) asserted before
#      the use, so a runtime coercion fails as a fixture failure. Expected,
#      from the pure rule (spent -> charges 0 -> the glue's wear write,
#      incl. its Hand::Off branch, is skipped): exactly 0 removed
#      (3 -> 3), offhand damage still 1024, stack still in the off hand,
#      main hand still none, still 3 after 25 ticks. Differential
#      (chosen, J13/J16 precedent): a fresh pearl in the off hand on the
#      same re-fixtured cube removes all 3 (3 -> 0, offhand damage 0 -> 3,
#      main hand still none).
#   J18. pearls in BOTH hands: J13/J17 prove the click falls through to
#      the off hand only when the main hand is empty (`use_hand` returns
#      false on an empty stack); no leg puts a pearl in both hands.
#      Route (verified first, `evidence/torchmaster/both-hands/grep-verdicts.log`):
#      `startUseItem` iterates `Hand::BOTH = [Main, Off]` and returns on
#      the first consuming hand; the mod's PearlPart returns
#      `SuccessServer` and writes wear only to `event.hand`'s slot
#      (`Hand::Main` -> MainHand, `Hand::Off` -> OffHand). Rig: F
#      no-lantern 3-light fixture, fresh main-hand pearl (damage 0,
#      selected) + spent off-hand pearl (1024 via `item replace
#      ... weapon.offhand`, parsed at slot 504 durability_left 0),
#      BOTH parsed pre-click. Expected: one click consumed by the main
#      hand only — cube 3 -> 0, main damage 0 -> 3, offhand still 1024
#      and still held, pearls carried 2, still 0/3/1024 after 25 ticks.
#      Inverse differential in the same run: J17 (empty main, spent
#      offhand alone removes 0).
#   J19. pearls in BOTH hands, damage roles swapped: J18's spent off
#      hand made main-hand consumption indistinguishable from
#      fall-through (a spent off hand acts as a no-op either way); the
#      mirror case — SPENT main-hand pearl (1024 parsed held) + fresh
#      off-hand pearl (0 at slot 504) — decides it. Measured (attempt
#      log kept): FALL-THROUGH. Cube 3 -> 0, main still 1024 held, off
#      hand 0 -> 3 (durability_left 1021 once worn), still 0/1024/3/2
#      after 25 ticks. Root cause, not a guess: upstream
#      FrozenPearlItem.use returns PASS on the client
#      (FrozenPearlItem.java:32-33) and SUCCESS only on the server
#      (:55); the glue mirrors that shape (client None -> PASS, server
#      SuccessServer), and the pin sends each hand's packet then lets
#      prediction pass to the off hand. Route (parsed pre-click gate
#      in the leg): spent main via console give
#      `[minecraft:damage=1024]` (J14 rig), fresh off hand via
#      `item replace ... weapon.offhand` at slot 504, BOTH parsed
#      exact pre-click (main 1024 held left 0, offhand 0@504, cube 3,
#      carried 2). Differentials in the same run: J18 (fresh main
#      acts, cube 3 -> 0) and J14/J17 (spent alone removes 0).
#   J20. pearls in BOTH hands, worn main + fresh off hand: J19 measured
#      that both hands' packets are processed in order (spent main
#      removes 0, fresh off hand then acts). The combination that
#      quantifies sequential processing — main can act but only
#      partly — is WORN main-hand pearl (1023, one charge left, parsed
#      held) + fresh off-hand pearl (0 at slot 504). Gate first by
#      parsing both fixtures pre-click (main 1023 held durability_left
#      1, offhand fresh 0@504 held, cube 3, carried 2), asserted before
#      the click and again after `select`. Expected from the pure rule
#      applied twice (J12 worn main alone removes 1 and leaves the
#      hand; J19 server processes both hands in order): one click,
#      cube 3 -> 0, main stack spent and gone (held none), offhand
#      0 -> 2 (durability_left 1022 once worn, carried 1), still 0
#      after 25 ticks. If measurement falsifies those counts, the
#      first attempt log is kept and the assertions are rewritten to
#      the measured values exactly — never weakened to pass.
#   J21. pearls in BOTH hands, worn + worn: J20 measured sequential
#      processing (worn main removes 1 and spends, fresh off hand
#      removes the remainder). The double-spend combination is WORN
#      main-hand pearl (1023, one charge left, parsed held
#      durability_left 1) + WORN off-hand pearl (1023 at slot 504,
#      durability_left 1). Gate first by parsing both fixtures
#      pre-click exact (main 1023 held, offhand 1023@504 held, cube
#      3, carried 2), asserted before the click and again after
#      `select`. Expected from the pure rule applied twice (J12 worn
#      main alone removes 1 and leaves the hand; J13 worn off hand
#      alone removes 1 and empties; J19/J20 server processes both
#      hands in order): one click, cube 3 -> 1, main held none,
#      offhand none, pearls carried 0, still 1 after 25 ticks. If
#      measurement falsifies those counts (J19 precedent), the first
#      attempt log is kept as evidence and the assertions are
#      rewritten to the measured values exactly — never weakened to
#      pass, and `src/` is not changed (a client-consume glue change
#      is an orchestrator decision, not this evidence slice).
#   J22. pearls in BOTH hands, spent main + worn off hand: J19 measured
#      fall-through with a fresh off hand (spent main removes 0, fresh
#      off hand removes all 3) and J21 measures worn+worn double spend.
#      The remaining combination is SPENT main-hand pearl (1024 parsed
#      held durability_left 0) + WORN off-hand pearl (1023 at slot 504,
#      durability_left 1). Gate first by parsing both fixtures
#      pre-click exact (main 1024 held, offhand 1023@504 held, cube 3,
#      carried 2), asserted before the click and again after
#      `select`. Expected from the pure rule applied in order
#      (pearl_is_spent at 1024 removes 0 and writes nothing; J13 worn
#      off hand alone removes exactly 1 and empties the off hand;
#      J19 server processes both hands in order): one click, cube
#      3 -> 2, main still 1024 held, offhand spent/gone none, pearls
#      carried 1, still 2 after 25 ticks. If measurement falsifies
#      those counts, the first attempt log is kept as evidence and
#      the assertions are rewritten to the measured values exactly —
#      never weakened to pass, and `src/` is not changed.
#   J23. pearls in BOTH hands, worn main + spent off hand: J22
#      measured fall-through with limited off-hand charge (spent
#      main removes 0, worn off hand removes exactly 1). The
#      remaining combination is WORN main-hand pearl (1023,
#      durability_left 1 parsed held, one charge) + SPENT
#      off-hand pearl (1024 at slot 504, durability_left 0).
#      Gate first by parsing both fixtures pre-click exact
#      (main 1023 held, offhand 1024@504 held, cube 3, carried
#      2), asserted before the click and again after `select`.
#      Expected from the pure rule applied in order
#      (pearl_removals at 1023 removes exactly 1 and spends;
#      pearl_is_spent at 1024 removes 0 and writes nothing;
#      `src/runtime.rs:629-662`, glue charges>0 gate
#      `src/lib.rs:586`; J19/J20/J21/J22 server processes both
#      hands in order): one click, cube 3 -> 2, main held none
#      (spent/gone), offhand damage still 1024 and still held,
#      pearls carried 1, still 2 after 25 ticks. If measurement
#      falsifies those counts, the first attempt log is kept as
#      evidence and the assertions are rewritten to the measured
#      values exactly — never weakened to pass, and `src/` is
#      not changed (a client-consume glue change is an
#      orchestrator decision, not this evidence slice).
#   J24. pearls in BOTH hands, fresh main + fresh off hand: J18-J23
#      measured every both-hands pairing involving at least one worn
#      or spent stack, but no leg puts a fresh stack in both hands.
#      Gate first by parsing both fixtures pre-click exact (main
#      frozen_pearl damage 0 held, offhand frozen_pearl damage 0 at
#      slot 504 held; a fresh stack carries no damage component, so
#      neither reports durability_left/max_damage — J19/J20 lesson —
#      and those absent fields are asserted exactly; cube 3, carried
#      2), asserted before the click and again after `select`.
#      Expected from the pure rule applied in order (main fresh
#      removes all 3, 0 -> 3; the off hand, processed second against
#      the now-empty cube, removes 0 so the glue's charges>0 write at
#      `src/lib.rs:586` is skipped — `src/runtime.rs:629-662`; J19/J20
#      server processes both hands in order): one click, cube
#      3 -> 0, main damage 0 -> 3 still held, offhand damage still 0
#      and still held componentless, pearls carried 2, still
#      0/3/0/2 after 25 ticks — no double charge after the cube
#      empties mid-click. If measurement falsifies those counts, the
#      first attempt log is kept as evidence and the assertions are
#      rewritten to the measured values exactly — never weakened to
#      pass, and `src/` is not changed (a client-consume glue change
#      is an orchestrator decision, not this evidence slice).
#   J25. pearls in BOTH hands, fresh main + worn off hand: J18-J24
#      measured fresh main with spent off (J18), fresh off (J24) and
#      every worn/spent pairing, but no leg puts a worn stack in the
#      off hand under a fresh main hand. Gate first by parsing both
#      fixtures pre-click exact (main frozen_pearl damage 0 held,
#      componentless — no durability_left/max_damage fields, the
#      J19/J20/J24 lesson — offhand frozen_pearl damage 1023 at slot
#      504 held, durability_left 1 / max_damage 1024; cube 3, carried
#      2), asserted before the click and again after `select`.
#      Expected from the pure rule applied in order (main fresh
#      removes all 3, 0 -> 3; the worn off hand, processed second
#      against the now-empty cube, removes 0 so the glue's charges>0
#      write at `src/lib.rs:586` is skipped — `src/runtime.rs:629-662`;
#      J19/J20/J21/J22/J23/J24 server processes both hands in order):
#      one click, cube 3 -> 0, main damage 0 -> 3 still held, offhand
#      damage still 1023 (durability_left 1) still held, pearls
#      carried 2, still 0/3/1023/2 after 25 ticks — no charge spent
#      on an emptied cube even though the off stack had one left. If
#      measurement falsifies those counts, the first attempt log is
#      kept as evidence and the assertions are rewritten to the
#      measured values exactly — never weakened to pass, and `src/`
#      is not changed (a client-consume glue change is an
#      orchestrator decision, not this evidence slice).
#   J26. pearls in BOTH hands, spent main + spent off hand: J18-J25
#      measured fresh main with spent off (J18), fresh off (J24), worn
#      off (J25) and every worn/spent pairing, but no leg puts a spent
#      stack in both hands. Gate first by parsing both fixtures
#      pre-click exact (main frozen_pearl damage 1024 held,
#      durability_left 0 / max_damage 1024; offhand frozen_pearl
#      damage 1024 at slot 504 held, durability_left 0 / max_damage
#      1024; cube 3, carried 2), asserted before the click and again
#      after `select`; fixture coercion fails the gate here as
#      blocked(route) evidence, before any click. Expected from the
#      pure rule applied in order (pearl_is_spent at 1024 removes 0
#      in both invocations, so the glue's charges>0 wear write at
#      `src/lib.rs:586` is skipped twice — `src/runtime.rs:629-662`;
#      J19/J20/J21/J22/J23/J24/J25 server processes both hands in
#      order): one click, cube 3 -> 3, main damage still 1024 still
#      held, offhand damage still 1024 still held, pearls carried 2,
#      still 3/1024/1024/2 after 25 ticks. If measurement falsifies
#      those counts, the first attempt log is kept as evidence and
#      the assertions are rewritten to the measured values exactly —
#      never weakened to pass, and `src/` is not changed (a
#      client-consume glue change is an orchestrator decision, not
#      this evidence slice).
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
#   L. the blocking lights' config radii (0.2.12): `config/torchmaster-common.toml`
#      is written with both upstream defaults (64), then rewritten live to 200 and
#      the box 160 blocks away that spawns at 64 is vetoed (monsters for the Mega
#      Torch, bats for the Dread Lamp), then restored to 64 and it spawns again.
#      An ignored config fails the widened half; a one-way reload fails the
#      restored half. `SELFTEST=config` inverts the widened Mega Torch window.
#   M. the flare/pearl config keys (0.2.13): the same file's
#      feralFlareLanternLightCountHardcap is rewritten live around a placed
#      Feral Flare Lantern. At the default 255 the sealed box saturates above
#      2 invisible lights; at 2 the lantern stops at exactly 2; restored to
#      255 it passes 2 again. An ignored key fails the capped window; a
#      one-way reload fails the restored window.
#   U. the Frozen Pearl's configured durability: frozenPearlDurability = 2 is
#      live-reloaded and one use of a fresh pearl on a 3-light fixture removes
#      exactly 2 lights and empties the hand (damage reached the configured
#      max); restored to 1024, the same use removes all 3 with damage 0 -> 3
#      and the pearl still held. An ignored key fails the capped window; a
#      one-way reload fails the restored one.
#   P. entity-list overrides on the phantom and artificial-spawn paths (0.2.16):
#      the same two lists of the O phase, read by the stamped
#      `player_spawn_phantoms` hook and by `finalize_spawn`'s widened path.
#      P1: with a Mega Torch in range, `-minecraft:phantom` re-opens the
#      phantom veto (phantoms > 0), where the default list held it at 0 in H2.
#      P2: with blockOnlyNaturalSpawns=false and a skeleton spawner beside a
#      Mega Torch, the widened path stays vetoed by default, `+minecraft:skeleton`
#      keeps it at 0 and `-minecraft:skeleton` lets skeletons through (> 0).
#      P3: the Dread Lamp's own list: H3 measured that the default lamp never
#      vetoes phantoms (the count grew in the same run); with
#      dreadLampEntityBlockListOverrides = ["+minecraft:phantom"] the same lamp
#      and arena must hold the parsed count at 0.
#      P4: the lamp's own list on the widened artificial path: with
#      blockOnlyNaturalSpawns=false and a zombie spawner beside a Dread Lamp,
#      the default lamp lets zombies through (> 0, it does not veto monsters),
#      `+minecraft:zombie` holds the parsed count at 0, and `-minecraft:bat`
#      leaves the zombies alone (no-op for another entity).
#      P5: the mirror of P3's `+`: the lamp's list holds no phantom, so
#      dreadLampEntityBlockListOverrides = ["-minecraft:phantom"] removes
#      nothing and the phantom must still grow (> 0, exactly as H3's default
#      lamp), while the readout names the live-reloaded list.
#      `SELFTEST=override-phantom` inverts P1,
#      `SELFTEST=override-phantom-lamp` inverts P3,
#      `SELFTEST=override-lamp-artificial` inverts P4 and
#      `SELFTEST=override-phantom-lamp-minus` inverts P5.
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

PORT=$(cd "$(dirname "$0")/.." && pwd)
CLONE=${CLONE:-$(cd "$PORT/../.." && pwd)}
MOD=$(basename "$PORT")
CTL=${CTL:-}
GAME=${GAME:-}
CONTROL_GAME=${CONTROL_GAME:-}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
E2E_TMP=${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}
SOCK=${SOCK:-$E2E_TMP/${MOD}-e2e.sock}
# The hosted workflow exports SHOT_DIR (e2e-shots/, uploaded as e2e-shots-<runid>);
# a local fallback keeps the same layout under the scratch dir.
SHOT_DIR=${SHOT_DIR:-$E2E_TMP/${MOD}-shots}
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
    echo "  ports/tools/gh-slice.sh prepare (hosted) $MOD  then  eval \"\$(ports/tools/hosted workflow env (gh-slice.sh) $MOD)\"" >&2
    exit 1
}
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/$MOD.hmod" ] || { echo "missing package: $PORT/$MOD.hmod" >&2; exit 1; }

mkdir -p "$E2E_TMP" "$(dirname "$LOG")" "$(dirname "$SOCK")"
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
# The full lantern radius cube, as two y halves (one `ctl blocks` request takes at
# most 32,768 blocks): a uniform draw may legally land anywhere in it, including
# below the box floor (measured 0.2.13) or above its roof, so a room-sized read
# would miss most placements.
invisible_lights_cube() {
    local low high
    low=$(invisible_lights -16 185 -16 16 200 16)
    high=$(invisible_lights -16 201 -16 16 217 16)
    echo $((low + high))
}
# The spawner assertion parses the count of one entity type, never the absence of
# an error: `ctl entities 16 minecraft:zombie` answers a JSON list of exactly zombies.
zombie_count() { ctl entities 16 minecraft:zombie | jq -r '.entities | length'; }
# The same count as the peak of one G-length 400-tick window (five reads): a
# spawned zombie strolls, so the instantaneous count can read 0 while it is
# still alive, and a single snapshot at the window's end read 0 after an
# earlier window's 2 (run 49943925302).
zombie_peak_400() {
    local peak=0 c
    for _ in 1 2 3 4 5; do
        ctl wait 80 >/dev/null
        c=$(zombie_count)
        if [ "$c" -gt "$peak" ]; then peak=$c; fi
    done
    echo "$peak"
}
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
# Force a siege instead of waiting for luck. The siege rolls its once-per-night
# chance only when it sees day_time % 24000 == 18000
# (horizon-gameplay/src/village_siege.rs:55-60) and this engine always advances
# the clock (the 26.3 rule is `advance_time`; `doDaylightCycle` does not exist),
# so a single `time 18000` may or may not be observed before the next tick. Drive
# BOTH orderings: approach 18000 from below (the natural crossing) and set it
# directly. Stop as soon as a siege zombie exists at 48 blocks (a winning roll
# sets the siege up in that same tick; a later losing roll only pauses the
# remaining spawns until the next win), then leave the clock at midnight.
siege_force() {
    ctl time 6000 >/dev/null
    ctl wait 10 >/dev/null
    local seen=0
    for _ in $(seq 1 15); do
        ctl time 17990 >/dev/null
        ctl wait 15 >/dev/null
        seen=$(ctl entities 48 minecraft:zombie | jq -r '.entities | length')
        [ "$seen" -gt 0 ] && break
        ctl time 18000 >/dev/null
        ctl wait 5 >/dev/null
        seen=$(ctl entities 48 minecraft:zombie | jq -r '.entities | length')
        [ "$seen" -gt 0 ] && break
    done
    ctl time 18000 >/dev/null
}
# The raid spawns at ~32 blocks from the player, so the 48-block count is the
# one that sees a running siege at all; the 16-block count is the I phases'.
zombie_count_wide() { ctl entities 48 minecraft:zombie | jq -r '.entities | length'; }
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

# One rendered frame for the local read-open check (owner ruling 2026-12-19: an
# in-game default leg must capture screenshots in the same run; the inverted
# legs end in a deliberate failure and skip it so their budget is untouched).
shot() { # name
    [ "$SELFTEST" = 0 ] || return 0
    mkdir -p "$SHOT_DIR" 2>/dev/null || true
    ctl screenshot "$SHOT_DIR/$1.png" >/dev/null || fail "the screenshot $1 failed"
    [ -s "$SHOT_DIR/$1.png" ] || fail "the screenshot $1 is empty"
    echo "  frame: $SHOT_DIR/$1.png ($(stat -c %s "$SHOT_DIR/$1.png") bytes)"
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
    [ "$torch_hostile" -gt 0 ] || fail "SELFTEST: expected a spawn with the torch in range, saw none (selftest, must fail)"
    fail "SELFTEST: the mega torch let $torch_hostile monsters spawn in its cube, so the green assertion can fail (this exit 1 is the proof) (selftest, must fail)"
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

# ---- L. the blocking lights' config radii: a live reload widens and restores --------
say "L. config/torchmaster-common.toml: a live reload widens both veto radii and restoring them re-opens the box"
# The pin's game folder is the working directory the harness launches from
# (`game/interface/options.rs`: game_dir = current_dir), and the harness cd's to
# $SCRATCH, so the config/ folder is under $SCRATCH (not under HORIZON_HOME).
CONFIG_FILE=$(find "$SCRATCH" -maxdepth 3 -name 'torchmaster-common.toml' -print -quit)
[ -n "$CONFIG_FILE" ] || fail "the mod's config file was not written under $SCRATCH"
echo "  config file: $CONFIG_FILE"
echo "  default config: $(tr '\n' '|' < "$CONFIG_FILE")"
grep -qx 'megaTorchRadius = 64' "$CONFIG_FILE" || fail "the default megaTorchRadius is not 64: $(grep megaTorchRadius "$CONFIG_FILE")"
grep -qx 'dreadLampRadius = 64' "$CONFIG_FILE" || fail "the default dreadLampRadius is not 64: $(grep dreadLampRadius "$CONFIG_FILE")"
config_set() { # key value
    sed -i "s/^$1 = .*/$1 = $2/" "$CONFIG_FILE"
    grep -qx "$1 = $2" "$CONFIG_FILE" || fail "the config rewrite $1 = $2 did not take"
    # The game polls the config files' modification times once a second (the
    # `config_reloading` hook doc), so give the poll a real second and a tick window.
    sleep 5
    ctl wait 100 >/dev/null
}

# Box B is 160 blocks from box A's lights: it spawns at the default radius 64
# (phases A3/B3), so only a reloaded radius the veto really reads can stop it.
# Every move uses the J2/J3 pattern: a ctl tp into a still-loading chunk drops
# the player through the floor, so tp, wait, tp again and check the feet.
stand_at() { # x z
    ctl tp "$1" 201 "$2" >/dev/null
    ctl wait 60
    ctl tp "$1" 201 "$2" >/dev/null
    ctl wait 20
    local y
    y=$(ctl state | jq -r '.player.position[1] | floor' 2>/dev/null || echo none)
    [ "$y" = 201 ] || fail "the player did not stand at $1 201 $2 (y=$y)"
}
build_room 160 0 200 minecraft:stone
stand_at 0 0
# The registry starts empty after K2's unreadable load; clear the cells the
# later phases left blocks in, then place both lights, so one visit to box B
# covers both radii (the torch vetoes monsters, the lamp the friendly families).
ctl command "setblock 0 210 0 minecraft:air" >/dev/null
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl command "setblock 0 210 0 $MEGA" >/dev/null
ctl command "setblock 0 201 0 $LAMP" >/dev/null
ctl wait 3
[ "$(block_id 0 210 0)" = "$MEGA" ] || fail "phase L could not place the Mega Torch above box A's roof (0 210 0 is $(block_id 0 210 0))"
[ "$(block_id 0 201 0)" = "$LAMP" ] || fail "phase L could not place the Dread Lamp in box A (0 201 0 is $(block_id 0 201 0))"
cfg_state=$(readout "/torchmaster")
echo "  /torchmaster -> $(echo "$cfg_state" | tr '\n' '|')"
echo "$cfg_state" | grep -q "1 megatorch" || fail "the Mega Torch is not registered for phase L: $cfg_state"
echo "$cfg_state" | grep -q "1 dreadlamp" || fail "the Dread Lamp is not registered for phase L: $cfg_state"

stand_at 160 0
cfg_mega_64=0
for w in 1 2 3; do
    kill_mobs
    if waited=$(wait_for_mobs 160 0 400); then cfg_mega_64=$(box_mobs 160 0); fi
    echo "  mega radius 64 window $w: $cfg_mega_64 monsters in box B after $waited ticks; box census: $(census 160 0)"
    if [ "$cfg_mega_64" -gt 0 ]; then break; fi
done
[ "$cfg_mega_64" -gt 0 ] || fail "box B did not spawn at the default 64 radius in three windows, so the widened window would be vacuous"
config_set megaTorchRadius 200
kill_mobs
cfg_mega_200=0
for _ in $(seq 1 20); do
    ctl wait 20 >/dev/null
    cfg_mega_200=$(box_mobs 160 0)
    if [ "$cfg_mega_200" -gt 0 ]; then break; fi
done
echo "  mega radius 200: $cfg_mega_200 monsters in box B"
if [ "$SELFTEST" = config ]; then
    # Inverted on purpose: with the radius read, the box must stay empty, so a
    # spawn is what this leg expects and the green assertion is what it fails.
    [ "$cfg_mega_200" -gt 0 ] || fail "SELFTEST: expected a spawn despite the 200 radius, saw none (selftest: must fail)"
    fail "SELFTEST: the 200 radius still vetoed box B, so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$cfg_mega_200" -eq 0 ] || fail "megaTorchRadius=200 did not veto box B 160 blocks away: $cfg_mega_200 monsters"
config_set megaTorchRadius 64
kill_mobs
cfg_mega_back=0
for w in 1 2 3; do
    if waited=$(wait_for_mobs 160 0 400); then cfg_mega_back=$(box_mobs 160 0); fi
    echo "  mega radius restored 64 window $w: $cfg_mega_back monsters in box B after $waited ticks"
    if [ "$cfg_mega_back" -gt 0 ]; then break; fi
done
[ "$cfg_mega_back" -gt 0 ] || fail "box B still did not spawn after 64 was restored: the reload is one-way"

cfg_lamp_64=0
for w in 1 2 3; do
    kill_mobs
    if waited=$(wait_for_bats 160 0 800); then cfg_lamp_64=$(box_bats 160 0); fi
    echo "  lamp radius 64 window $w: $cfg_lamp_64 bats in box B after $waited ticks; box census: $(census 160 0)"
    if [ "$cfg_lamp_64" -gt 0 ]; then break; fi
done
[ "$cfg_lamp_64" -gt 0 ] || fail "box B grew no bat at the default 64 radius in three windows, so the widened window would be vacuous"
config_set dreadLampRadius 200
kill_mobs
cfg_lamp_200=0
for _ in $(seq 1 40); do
    ctl wait 20 >/dev/null
    cfg_lamp_200=$(box_bats 160 0)
    if [ "$cfg_lamp_200" -gt 0 ]; then break; fi
done
echo "  lamp radius 200: $cfg_lamp_200 bats in box B"
[ "$cfg_lamp_200" -eq 0 ] || fail "dreadLampRadius=200 did not veto box B 160 blocks away: $cfg_lamp_200 bats"
config_set dreadLampRadius 64
kill_mobs
cfg_lamp_back=0
for w in 1 2 3; do
    if waited=$(wait_for_bats 160 0 800); then cfg_lamp_back=$(box_bats 160 0); fi
    echo "  lamp radius restored 64 window $w: $cfg_lamp_back bats in box B after $waited ticks"
    if [ "$cfg_lamp_back" -gt 0 ]; then break; fi
done
[ "$cfg_lamp_back" -gt 0 ] || fail "box B still grew no bat after 64 was restored: the reload is one-way"

# Leave the world as A4 expects it: the lamp goes, the torch above the roof stays
# for A4 to break (its readout must then read no blocking lights).
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 3
[ "$(block_id 0 201 0)" = "minecraft:air" ] || fail "the phase L Dread Lamp was not removed (0 201 0 is $(block_id 0 201 0))"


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
# The cell is a uniform draw from the level random now, so a fixed wait is a
# coin-flip window: poll the radius cube up to 600 ticks, keeping the assertion below.
flare_count=0
for _ in $(seq 1 15); do
    ctl wait 40
    flare_count=$(invisible_lights_cube)
    [ "$flare_count" -ge 3 ] && break
done
flare_lit_hex=$(light_block 0 201 0 0 201 0)
# `ctl light` prints each layer as hex (15 -> "f"); parse it before comparing.
flare_lit=$((16#$flare_lit_hex))
echo "  lantern at 0 201 0: invisible lights in the radius cube = $flare_count, its block light = $flare_lit (0x$flare_lit_hex)"
[ "$(block_id 0 201 0)" = "$FLARE" ] || fail "the Feral Flare Lantern did not place"
[ "$flare_count" -gt 0 ] || fail "the lantern wrote no $LIGHT in 600 ticks"
[ "$flare_lit" -gt 0 ] || fail "the lantern declares no light (block light $flare_lit)"
if [ "$SELFTEST" = flare ]; then
    # Inverted on purpose: the placed lantern must have written a light, so this
    # run MUST fail. Every earlier phase stays green, isolating this assertion.
    [ "$flare_count" -eq 0 ] || fail "SELFTEST: expected no invisible light with the lantern placed, saw $flare_count"
    fail "SELFTEST: the inverted flare assertion passed (exit 1 is the counterfactual)"
fi

ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 20
after_flare=$(invisible_lights_cube)
echo "  after breaking it: invisible lights in the radius cube = $after_flare"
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

# ---- M. the flare/pearl config keys: the lantern's hard cap is live-reloaded ---------
say "M. config/torchmaster-common.toml: the lantern's light hardcap is read and live-reloaded"
ctl command "gamemode creative @a" >/dev/null
build_room 0 0 200 minecraft:stone
stand_at 0 0
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 5
config_set feralFlareLanternLightCountHardcap 2
echo "  config line: $(grep -i hardcap "$CONFIG_FILE" || true)"
ctl setblock 0 201 0 "$FLARE" >/dev/null
# A uniform draw needs a variable number of attempts to reach the cap: poll it
# (the cap is the assertion below; the poll only waits for it to be reached).
flare_capped=0
for _ in $(seq 1 15); do
    ctl wait 40
    flare_capped=$(invisible_lights_cube)
    [ "$flare_capped" -ge 2 ] && break
done
flare_file=$(find "$SCRATCH" -maxdepth 4 -name flares.tsv -print -quit)
echo "  hardcap 2: $flare_capped lights in the radius cube; flares.tsv: $(tr '\n' '|' < "${flare_file:-/dev/null}" 2>/dev/null)"
ctl wait 100
flare_capped_late=$(invisible_lights_cube)
echo "  hardcap 2 after 100 more ticks: $flare_capped_late lights"
if [ "$SELFTEST" = flare-config ]; then
    # Inverted on purpose: with the cap read, the lantern must stop at exactly
    # 2, so expecting the cap to be ignored is what this leg fails.
    [ "$flare_capped" -ne 2 ] || fail "SELFTEST: expected the cap to be ignored (count != 2), saw exactly 2 (selftest: must fail)"
    fail "SELFTEST: the cap-2 window held at $flare_capped, so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$flare_capped" -eq 2 ] || fail "feralFlareLanternLightCountHardcap=2 did not stop the lantern at 2: $flare_capped lights (late $flare_capped_late)"
config_set feralFlareLanternLightCountHardcap 255
flare_restored=0
for _ in $(seq 1 15); do
    ctl wait 40
    flare_restored=$(invisible_lights_cube)
    [ "$flare_restored" -gt 2 ] && break
done
echo "  hardcap restored to 255: $flare_restored lights"
[ "$flare_restored" -gt 2 ] || fail "the lantern did not pass the 2-light cap after 255 was restored: $flare_restored (the reload is one-way)"
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 40
flare_cleanup=$(invisible_lights_cube)
echo "  after breaking the restored lantern: $flare_cleanup lights"
[ "$flare_cleanup" -eq 0 ] || fail "the restored lantern left $flare_cleanup invisible lights"

# ---- U. the Frozen Pearl's configured durability is read and live-reloaded ---------
# `frozenPearlDurability` (Settings::pearl_durability, default 1024) is the charge
# pool the pearl spends one unit of per removed light. The pure rule is pinned
# (`the_pearl_spends_against_the_configured_durability`) and the default 1024 is
# driven by F and the J11-J33 matrix, but no in-game leg has ever changed the key.
# This window sets it to 2 on the F rig (three residual lights in the player's
# pearl cube): a fresh pearl can spend only 2 charges, so exactly 2 lights go
# (3 -> 1) and the stack reaches damage 2 = the configured max, which the glue's
# spent write turns into an empty hand (upstream's loop stops on an empty stack).
# Restoring 1024 and recreating the three lights removes all 3 with damage 0 -> 3
# and the pearl still held, so the reload is proven both ways.
say "U. config/torchmaster-common.toml: the Frozen Pearl's durability is read and live-reloaded"
ctl command "gamemode creative @a" >/dev/null
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
stand_at 0 0
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the pearl-config leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the pearl-config fixture cell ($(block_id 0 201 0))"
config_set frozenPearlDurability 2
u_readout=$(readout "/torchmaster config")
echo "  /torchmaster config -> $(echo "$u_readout" | tr '\n' '|')"
echo "$u_readout" | grep -q 'frozenPearlDurability=2' \
    || fail "the live reload of frozenPearlDurability to 2 is not in the readout: $u_readout"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
u_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
u_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $u_cube_frozen1 -> $u_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$u_before" -eq 3 ] || fail "the pearl-config fixture is not exactly 3 lights in the pearl cube (saw $u_before)"
[ "$u_before" -eq "$u_cube_frozen1" ] || fail "the pearl-config fixture moved before the use: $u_cube_frozen1 -> $u_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
give_reply=$(ctl give "$PEARL" 1) || fail "give $PEARL failed: $give_reply"
ctl wait 10
echo "  give: $give_reply"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the frozen pearl is not in the hotbar after give"
# `ctl inventory` numbers slots from 0; `ctl select` takes hotbar positions 1-9.
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
u_dmg_before=$(pearl_damage)
echo "  pearl damage before: $u_dmg_before (a fresh stack)"
ctl use-item >/dev/null || fail "ctl use-item (capped pearl) failed"
ctl wait 4
u_capped_after=$(invisible_lights -15 186 -15 15 216 15)
u_capped_count=$(ctl inventory | jq -r --arg i "$PEARL" '[ (.hotbar[]?, .main[]?) | select(.item == $i) ] | length')
u_capped_held=$(ctl state | jq -r '.held.item // "none"')
echo "  after the capped pearl: pearl-cube lights $u_before -> $u_capped_after; pearls carried $u_capped_count; held item $u_capped_held (2 charges spent = the configured max, so the stack leaves the hand)"
if [ "$SELFTEST" = pearl-config ]; then
    # Inverted on purpose: with the cap read, exactly 2 must be removed (3 -> 1),
    # so expecting the cap to be ignored is what this leg fails.
    [ "$u_capped_after" -ne 1 ] || fail "SELFTEST: expected the cap to be ignored (count != 1), saw exactly 1 (selftest: must fail)"
    fail "SELFTEST: the cap-2 pearl window held at $u_capped_after, so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$u_capped_after" -eq 1 ] || fail "frozenPearlDurability=2 did not cap the use at 2 removals: $u_before -> $u_capped_after (expected exactly 1 light left)"
[ "$u_capped_count" -eq 0 ] || fail "the pearl spent to the configured max is still carried ($u_capped_count stack(s))"
[ "$u_capped_held" != "$PEARL" ] || fail "the pearl spent to the configured max is still in the hand"
config_set frozenPearlDurability 1024
u_restored_readout=$(readout "/torchmaster config")
echo "  /torchmaster config -> $(echo "$u_restored_readout" | tr '\n' '|')"
echo "$u_restored_readout" | grep -q 'frozenPearlDurability=1024' \
    || fail "the restored frozenPearlDurability is not in the readout: $u_restored_readout"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
u_restored_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  restored fixture: pearl-cube lights $u_restored_before (expected exactly 3)"
[ "$u_restored_before" -eq 3 ] || fail "the restored pearl-config fixture is not exactly 3 lights (saw $u_restored_before)"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
give_reply=$(ctl give "$PEARL" 1) || fail "give fresh $PEARL failed: $give_reply"
ctl wait 10
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the fresh frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
u_restored_dmg_before=$(pearl_damage)
ctl use-item >/dev/null || fail "ctl use-item (restored pearl) failed"
ctl wait 4
u_restored_after=$(invisible_lights -15 186 -15 15 216 15)
u_restored_dmg_after=$(pearl_damage)
u_restored_held=$(ctl state | jq -r '.held.item // "none"')
echo "  after the restored pearl: pearl-cube lights $u_restored_before -> $u_restored_after; damage $u_restored_dmg_before -> $u_restored_dmg_after; held $u_restored_held"
[ "$u_restored_after" -eq 0 ] || fail "with 1024 restored the pearl left $u_restored_after lights (expected 0)"
[ "$u_restored_dmg_before" -eq 0 ] || fail "the restored pearl was not fresh (damage $u_restored_dmg_before)"
[ $((u_restored_dmg_after - u_restored_dmg_before)) -eq 3 ] || fail "the restored pearl's damage delta ($u_restored_dmg_before -> $u_restored_dmg_after) is not exactly 3"
[ "$u_restored_held" = "$PEARL" ] || fail "the pearl worn to damage 3 left the hand under the 1024 max (held $u_restored_held)"
shot u-pearl-config
ctl command "gamemode creative @a" >/dev/null

# ---- R. the lantern's cell is a uniform draw from the level's random stream ----------
# FeralFlareLanternBlockEntity.java:78-84 draws one `level.random.nextInt(2r)` per
# axis for EVERY attempt and checks only that cell. Two fresh placements at the same
# spot therefore pick different first cells once the draw is real; the old
# nearest-first walk always picked the same one. `find-block` is the ctl read of the
# nearest loaded blocks of a kind and `ctl block` confirms the cell it names.
say "R. two fresh lantern placements draw different first cells from the level random"
ctl command "gamemode creative @a" >/dev/null
build_room 0 0 200 minecraft:stone
stand_at 0 0
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 5
R_OFFSET=""
first_light_offset() { # polls up to 800 ticks; sets R_OFFSET to "dx dy dz"
    local waited=0 reply x y z
    while [ "$waited" -lt 800 ]; do
        reply=$(ctl find-block "$LIGHT" 32)
        if [ "$(echo "$reply" | jq -r '.count')" -gt 0 ]; then
            read -r x y z <<< "$(echo "$reply" | jq -r '.nearest[0].pos | @tsv')"
            [ "$(block_id "$x" "$y" "$z")" = "$LIGHT" ] \
                || fail "find-block named $x $y $z but ctl block reads $(block_id "$x" "$y" "$z")"
            R_OFFSET="$x $((y - 201)) $z"
            return 0
        fi
        ctl wait 40 >/dev/null
        waited=$((waited + 40))
    done
    fail "the lantern placed no $LIGHT in $waited ticks"
}
ctl setblock 0 201 0 "$FLARE" >/dev/null
first_light_offset
r_first=$R_OFFSET
echo "  placement 1: first $LIGHT at offset $r_first"
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 40
r_cleared=$(invisible_lights_cube)
echo "  after breaking the lantern: $r_cleared lights in the radius cube"
[ "$r_cleared" -eq 0 ] || fail "breaking the lantern left $r_cleared lights, so the second placement is not fresh"
ctl setblock 0 201 0 "$FLARE" >/dev/null
first_light_offset
r_second=$R_OFFSET
echo "  placement 2: first $LIGHT at offset $r_second"
if [ "$SELFTEST" = flare-random ]; then
    # Inverted on purpose: the old nearest-first order picked the same first cell
    # every time, so expecting that from the random draw is what this leg fails.
    [ "$r_first" = "$r_second" ] || fail "SELFTEST: expected the same first cell twice (a fixed order), saw $r_first then $r_second (selftest: must fail)"
    fail "SELFTEST: both placements chose $r_first, so the random assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$r_first" != "$r_second" ] || fail "two fresh placements chose the same first cell ($r_first): the cell choice is not random"
shot r-flare-random

# ---- S. the drawn y is clamped to the WORLD_SURFACE heightmap + 4 -------------------
# FeralFlareLanternBlockEntity.java:88-96 clamps the drawn y first to the
# WORLD_SURFACE height plus 4 and then to the build bounds, before the cell is
# checked. The room's roof is the surface at these columns (surface 209), so the
# clamp line is 213: a lantern above it may only write at that line, never in its
# own draw box; the same counting at the room lantern proves the boxes are live.
s_witness() { # every invisible light from the room floor up to below the high box
    echo $(( $(invisible_lights_cube) + $(invisible_lights -16 218 -16 16 231 16) ))
}
say "S. the drawn y is clamped to the surface heightmap + 4"
ctl command "gamemode creative @a" >/dev/null
# R left its lantern at 0 201 0: break it and wait for its children to go.
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
s_clean=1
for _ in $(seq 1 15); do
    ctl wait 40
    s_clean=$(invisible_lights_cube)
    [ "$s_clean" -eq 0 ] && break
done
echo "  after R's lantern: invisible lights in the radius cube = $s_clean"
[ "$s_clean" -eq 0 ] || fail "R's lantern left $s_clean invisible lights, so the clamp boxes are not clean"

s_before=$(s_witness)
# y=240 draws 225..256, every one of them above the clamp line 213: the box
# 232..256 can only fill if the clamp is absent, and the witness box below it
# can only fill if the clamp is applied.
place_reply=$(ctl setblock 0 240 0 "$FLARE")
ctl wait 5
high_read=$(ctl block 0 240 0 | jq -c '{block,loaded}')
echo "  high lantern: setblock replied $(echo "$place_reply" | jq -c '{ok,block}'), read back $high_read"
# The setblock reply is the server-side readback (it runs in the owner's level)
# and names the full state, e.g. `torchmaster:feral_flare_lantern[facing=south]`;
# the in-game block read is the client's copy, which can trail a tick.
[ "$(echo "$place_reply" | jq -r --arg f "$FLARE" '(.block // "") | if startswith($f) then "yes" else "no" end')" = yes ] \
    || fail "the high lantern was not placed server-side: $place_reply"
[ "$(echo "$high_read" | jq -r '.block // ""')" = "$FLARE" ] \
    || fail "the high lantern is not in the client's world after 5 ticks: $high_read"
ctl wait 600
clamp_box=$(invisible_lights -8 232 -8 8 256 8)
# The high lantern is itself a solid block, so its own column's WORLD_SURFACE
# is 241 and that column's clamp line is 245: a draw landing there may legally
# write at 232..245, inside the box. Every other column of the box sits under
# the sealed roof (surface 209, clamp 213), so excluding exactly the lantern's
# column keeps the assertion exact while accounting for the one raised column.
clamp_own=$(invisible_lights 0 232 0 0 256 0)
clamp_other=$((clamp_box - clamp_own))
clamp_witness=$(s_witness)
echo "  lantern at y=240: invisible lights in its own draw box 225..256 = $clamp_box (its own column $clamp_own), at the clamp line = $((clamp_witness - s_before)) new"
if [ "$SELFTEST" = flare-clamp ]; then
    # Inverted on purpose: without the clamp every draw stays around the
    # lantern, so expecting its own box to fill is what this leg fails.
    [ "$clamp_other" -gt 0 ] || fail "SELFTEST: expected the unclamped draw to fill the lantern's box, saw 0 outside its column (selftest: must fail)"
    fail "SELFTEST: the lantern wrote $clamp_box lights in its own box ($clamp_own in its column), so the clamp assertion can fail (exit 1 is the proof) (selftest: must fail)"
fi
[ "$clamp_other" -eq 0 ] || fail "the drawn y was not clamped to the surface: $clamp_other invisible lights outside the lantern's own column"
[ "$clamp_witness" -gt "$s_before" ] || fail "the high lantern wrote nothing at the clamp line either, so its empty box is vacuous"
shot s-flare-clamp
ctl command "setblock 0 240 0 minecraft:air" >/dev/null
s_after=1
for _ in $(seq 1 15); do
    ctl wait 40
    s_after=$(invisible_lights_cube)
    [ "$s_after" -eq 0 ] && break
done
echo "  after breaking the high lantern: invisible lights in the radius cube = $s_after"
[ "$s_after" -eq 0 ] || fail "the high lantern left $s_after invisible lights behind"

# The differential: a lantern below the clamp line fills the same cube.
ctl setblock 0 201 0 "$FLARE" >/dev/null
clamp_low=0
for _ in $(seq 1 15); do
    ctl wait 40
    clamp_low=$(invisible_lights_cube)
    [ "$clamp_low" -gt 0 ] && break
done
echo "  lantern at 0 201 0 (below the clamp line): invisible lights in the radius cube = $clamp_low"
[ "$clamp_low" -gt 0 ] || fail "a lantern below the clamp line wrote no $LIGHT, so the box counting is broken"
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
s_low_after=1
for _ in $(seq 1 15); do
    ctl wait 40
    s_low_after=$(invisible_lights_cube)
    [ "$s_low_after" -eq 0 ] && break
done
echo "  after breaking the low lantern: invisible lights in the radius cube = $s_low_after"
[ "$s_low_after" -eq 0 ] || fail "the low lantern left $s_low_after invisible lights behind"

# ---- T. the lantern's minimum target light is read and live-reloaded ----------------
# FeralFlareLanternBlockEntity.java:99-118 writes a light only into a cell whose
# BLOCK light is below feralFlareMinLightLevel (default 10). At 0 no cell can be
# below it (block light is never negative), so a lantern that fills the cube at
# the default must write nothing; restoring 10 must fill it again.
say "T. config/torchmaster-common.toml: the lantern's minimum target light is read and live-reloaded"
ctl command "gamemode creative @a" >/dev/null
build_room 0 0 200 minecraft:stone
stand_at 0 0
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 5
lantern_window() { # place the lantern, poll the cube up to 900 ticks, break it; echoes the count
    local count=0 clean=1
    ctl setblock 0 201 0 "$FLARE" >/dev/null
    for _ in $(seq 1 15); do
        ctl wait 60 >/dev/null
        count=$(invisible_lights_cube)
        [ "$count" -gt 0 ] && break
    done
    ctl command "setblock 0 201 0 minecraft:air" >/dev/null
    for _ in $(seq 1 15); do
        ctl wait 40 >/dev/null
        clean=$(invisible_lights_cube)
        [ "$clean" -eq 0 ] && break
    done
    [ "$clean" -eq 0 ] || fail "the lantern window's lantern left $clean invisible lights"
    echo "$count"
}
t_default=$(lantern_window)
echo "  default feralFlareMinLightLevel 10: $t_default lights in the radius cube"
[ "$t_default" -gt 0 ] || fail "the lantern wrote no light at the default min light, so the window is not live"
config_set feralFlareMinLightLevel 0
t_readout=$(readout "/torchmaster config")
echo "  /torchmaster config -> $(echo "$t_readout" | tr '\n' '|')"
echo "$t_readout" | grep -q 'feralFlareMinLightLevel=0' \
    || fail "the live reload of feralFlareMinLightLevel to 0 is not in the readout: $t_readout"
ctl setblock 0 201 0 "$FLARE" >/dev/null
ctl wait 600
t_zero=$(invisible_lights_cube)
echo "  feralFlareMinLightLevel 0 (no cell is below 0): $t_zero lights after 600 ticks"
if [ "$SELFTEST" = flare-minlight ]; then
    # Inverted on purpose: a key that is ignored would still fill the cube, so
    # expecting lights under min 0 MUST fail when the gate reads the key.
    [ "$t_zero" -ne 0 ] || fail "SELFTEST: expected the min-light key to be ignored (lights placed), saw 0 (selftest: must fail)"
    fail "SELFTEST: the min-light key was ignored ($t_zero lights), so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$t_zero" -eq 0 ] || fail "feralFlareMinLightLevel=0 did not stop the lantern: $t_zero lights"
shot t-flare-minlight
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 20
config_set feralFlareMinLightLevel 10
t_restored=$(lantern_window)
echo "  restored feralFlareMinLightLevel 10: $t_restored lights"
[ "$t_restored" -gt 0 ] || fail "the lantern did not fill the cube after 10 was restored: $t_restored (the reload is one-way)"

# ---- V. the lantern's placement cadence is read and live-reloaded --------------------
# FeralFlareLanternBlockEntity.java:60-76 places at most one light per
# feralFlareTickRate ticks (default 5). At a huge rate no attempt is due inside a
# 600-tick window, so a fresh lantern writes nothing; restoring 5 must fill the
# cube again. The count is the parsed `ctl blocks` count, never an absence of error.
say "V. config/torchmaster-common.toml: the lantern's placement cadence is read and live-reloaded"
ctl command "gamemode creative @a" >/dev/null
build_room 0 0 200 minecraft:stone
stand_at 0 0
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 5
v_clean=$(invisible_lights_cube)
echo "  before the window: invisible lights in the radius cube = $v_clean"
[ "$v_clean" -eq 0 ] || fail "the tick-rate window does not start clean: $v_clean invisible lights"
config_set feralFlareTickRate 100000
v_readout=$(readout "/torchmaster config")
echo "  /torchmaster config -> $(echo "$v_readout" | tr '\n' '|')"
echo "$v_readout" | grep -q 'feralFlareTickRate=100000' \
    || fail "the live reload of feralFlareTickRate to 100000 is not in the readout: $v_readout"
ctl setblock 0 201 0 "$FLARE" >/dev/null
ctl wait 600
v_zero=$(invisible_lights_cube)
v_lantern=$(block_id 0 201 0)
echo "  feralFlareTickRate 100000 (no attempt is due): $v_zero lights after 600 ticks, lantern $( [ "$v_lantern" = "$FLARE" ] && echo placed || echo "missing ($v_lantern)")"
[ "$v_lantern" = "$FLARE" ] || fail "the tick-rate window's lantern is not placed after 600 ticks ($v_lantern), so the zero would be vacuous"
if [ "$SELFTEST" = flare-tickrate ]; then
    # Inverted on purpose: a key that is ignored still places every 5 ticks, so
    # expecting lights under a 100000-tick cadence MUST fail when the gate reads the key.
    [ "$v_zero" -ne 0 ] || fail "SELFTEST: expected the tick-rate key to be ignored (lights placed), saw 0 (selftest: must fail)"
    fail "SELFTEST: the tick-rate key was ignored ($v_zero lights), so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$v_zero" -eq 0 ] || fail "feralFlareTickRate=100000 did not stop the lantern: $v_zero lights"
shot v-flare-tickrate
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 20
config_set feralFlareTickRate 5
v_readout=$(readout "/torchmaster config")
echo "  /torchmaster config -> $(echo "$v_readout" | tr '\n' '|')"
echo "$v_readout" | grep -q 'feralFlareTickRate=5' \
    || fail "the restored feralFlareTickRate is not in the readout: $v_readout"
v_restored=$(lantern_window)
echo "  restored feralFlareTickRate 5: $v_restored lights"
[ "$v_restored" -gt 0 ] || fail "the lantern did not fill the cube after 5 was restored: $v_restored (the reload is one-way)"

# ---- W. the lantern's placement radius is read and live-reloaded --------------------
# FeralFlareLanternBlockEntity.java:78-84 draws each axis in [0, 2r) around the
# lantern, so feralFlareRadius (default 16) bounds every written cell. At 8 no
# cell can land beyond +-8 on any axis (the draw box is -r+1..=r), while the same
# lantern at 16 draws in the wider cube. The counts are parsed `ctl blocks`
# counts, never an absence of an error.
say "W. config/torchmaster-common.toml: the lantern's placement radius is read and live-reloaded"
ctl command "gamemode creative @a" >/dev/null
build_room 0 0 200 minecraft:stone
stand_at 0 0
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 5
w_clean=$(invisible_lights_cube)
echo "  before the window: invisible lights in the radius cube = $w_clean"
[ "$w_clean" -eq 0 ] || fail "the radius window does not start clean: $w_clean invisible lights"
# One read triple with the inside box read on both sides of the total: equal
# inside counts prove no placement happened between the reads, so the outside
# difference is exact (each attempt adds at most one light).
w_read() { # sets W_INSIDE and W_OUTSIDE
    local i1 total i2 tries=0
    while [ "$tries" -lt 10 ]; do
        i1=$(invisible_lights -8 193 -8 8 209 8)
        total=$(invisible_lights_cube)
        i2=$(invisible_lights -8 193 -8 8 209 8)
        if [ "$i1" = "$i2" ]; then
            W_INSIDE=$i2
            W_OUTSIDE=$((total - i2))
            return 0
        fi
        tries=$((tries + 1))
    done
    fail "the invisible-light counts did not hold still across one read triple"
}
config_set feralFlareRadius 8
w_readout=$(readout "/torchmaster config")
echo "  /torchmaster config -> $(echo "$w_readout" | tr '\n' '|')"
echo "$w_readout" | grep -q 'feralFlareRadius=8' \
    || fail "the live reload of feralFlareRadius to 8 is not in the readout: $w_readout"
ctl setblock 0 201 0 "$FLARE" >/dev/null
W_INSIDE=0
W_OUTSIDE=0
for _ in $(seq 1 15); do
    ctl wait 60 >/dev/null
    w_read
    [ "$W_INSIDE" -gt 0 ] && break
done
w_lantern=$(block_id 0 201 0)
echo "  feralFlareRadius 8: $W_INSIDE lights inside -8..8, $W_OUTSIDE outside, lantern $( [ "$w_lantern" = "$FLARE" ] && echo placed || echo "missing ($w_lantern)")"
[ "$w_lantern" = "$FLARE" ] || fail "the radius window's lantern is not placed ($w_lantern), so the bound window would be vacuous"
if [ "$SELFTEST" = flare-radius ]; then
    # Inverted on purpose: a key that is ignored draws in the 16 cube, so
    # expecting an outside light under radius 8 MUST fail when the bound is read.
    [ "$W_OUTSIDE" -ne 0 ] || fail "SELFTEST: expected the radius key to be ignored (lights outside the 8 box), saw 0 (selftest: must fail)"
    fail "SELFTEST: the radius key was ignored ($W_OUTSIDE lights outside the 8 box), so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$W_INSIDE" -gt 0 ] || fail "feralFlareRadius=8 wrote no light inside its own box: $W_INSIDE (the window is not live)"
[ "$W_OUTSIDE" -eq 0 ] || fail "feralFlareRadius=8 did not bound the draw: $W_OUTSIDE lights outside the 8 box"
shot w-flare-radius
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
w_after=1
for _ in $(seq 1 15); do
    ctl wait 40 >/dev/null
    w_after=$(invisible_lights_cube)
    [ "$w_after" -eq 0 ] && break
done
echo "  after breaking the radius-8 lantern: $w_after lights"
[ "$w_after" -eq 0 ] || fail "the radius-8 lantern left $w_after invisible lights"
config_set feralFlareRadius 16
w_readout=$(readout "/torchmaster config")
echo "  /torchmaster config -> $(echo "$w_readout" | tr '\n' '|')"
echo "$w_readout" | grep -q 'feralFlareRadius=16' \
    || fail "the restored feralFlareRadius is not in the readout: $w_readout"
ctl setblock 0 201 0 "$FLARE" >/dev/null
w_restored_outside=0
for _ in $(seq 1 15); do
    ctl wait 60 >/dev/null
    w_read
    w_restored_outside=$W_OUTSIDE
    [ "$w_restored_outside" -gt 0 ] && break
done
echo "  restored feralFlareRadius 16: $w_restored_outside lights outside the 8 box"
[ "$w_restored_outside" -gt 0 ] || fail "the lantern did not draw outside the 8 box after 16 was restored: $w_restored_outside (the reload is one-way)"
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 20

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
# Return to box A before recounting: at a short render distance its chunks
# unload while the player stands in box B and `ctl blocks` reads 0 for them
# (measured hosted: render_distance 6 vs 12 locally). Creative tp avoids the
# survival fall-through-chunk death; no use happens after the tp.
ctl command "gamemode creative @a" >/dev/null
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 60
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
# The cell is a uniform draw now: poll the room up to 600 ticks for a child.
persist_lit=0
for _ in $(seq 1 15); do
    ctl wait 40
    persist_lit=$(invisible_lights_cube)
    [ "$persist_lit" -gt 0 ] && break
done
echo "  lantern placed: invisible lights = $persist_lit"
[ "$persist_lit" -gt 0 ] || fail "the lantern wrote no $LIGHT before the reload fixture"
# Take one of the lantern's own children away and leave a second fixture cell that
# something else occupies. The reload must restore neither: upstream's
# `checkNextChildLight` drops a child whose cell is no longer `invisible_light`.
# `ctl blocks` reports counts per block id, not their positions; `find-block` names
# the nearest child's position and `ctl block` confirms it.
persist_taken=""
persist_reply=$(ctl find-block "$LIGHT" 32)
if [ "$(echo "$persist_reply" | jq -r '.count')" -gt 0 ]; then
    persist_taken=$(echo "$persist_reply" | jq -r '.nearest[0].pos | "\(.[0]) \(.[1]) \(.[2])"')
fi
[ -n "$persist_taken" ] || fail "could not find one of the lantern's child cells"
set -- $persist_taken
[ "$(block_id "$1" "$2" "$3")" = "$LIGHT" ] \
    || fail "find-block named $persist_taken but ctl block reads $(block_id "$1" "$2" "$3")"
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
after_persist=$(invisible_lights_cube)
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
# Further full windows on a zero read (run 49671039123 drew no successful
# attempt in 5200 ticks while H1 grew 2; run 49679887457 the same at J7):
# attempts land every 1200..2380 ticks and each then draws difficulty and
# time_since_rest rolls (engine spawn_phantoms), so a zero window is a draw,
# not a veto. Up to five extra windows (matching J7), early return on the
# first phantom; the >0 assertion below is unchanged.
for extra_window in 1 2 3 4 5; do
    [ "$lamp_phantoms" -eq 0 ] || break
    waited2=$(wait_for_phantoms 5200 || true)
    waited=$((waited + waited2))
    lamp_phantoms=$(phantom_count)
    echo "  with the lamp: extra window $extra_window ends at $lamp_phantoms phantoms (total waited $waited ticks)"
done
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
# With the torch registered, every siege setup that finds a spawn position is
# cancelled at the stamped hook, so no raid starts in a full window. A natural
# night-time zombie within 16 blocks of the player is counted too (the count is
# type-filtered, not siege-filtered), and one such stray flipped a 1-vs-1 window
# in run 49923089715: retry the window up to three times, exactly as I1/I3 do,
# and keep the assertion (a torch that does veto reaches 0 in a window; a broken
# one keeps drawing raid zombies in every window).
torch_siege=$control_siege
for window in 1 2 3; do
    ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true
    ctl wait 3 >/dev/null
    siege_night
    waited=0
    while [ "$waited" -lt 900 ]; do
        ctl wait 100 >/dev/null
        waited=$((waited + 100))
        torch_siege=$(zombie_count)
        if [ "$torch_siege" -gt 0 ]; then break; fi
    done
    echo "  torch window $window: $torch_siege zombies within 16 blocks after $waited ticks (control $control_siege)"
    if [ "$torch_siege" -eq 0 ]; then break; fi
done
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

# ---- N. the expressible config toggles: blockVillageSieges, blockOnlyNaturalSpawns ----
# Upstream gates the siege veto on `blockVillageSieges` (:134) and widens the
# blocking-light registry check from the natural path to the artificial spawn
# reasons when `blockOnlyNaturalSpawns` is false (:86-87). The pin has a hook for
# both: the already-used `village_siege`, and `finalize_spawn`, where the widened
# check classifies the mob type with the pin's forwarded `entity_type_is_enemy`.
say "N. config/torchmaster-common.toml: blockVillageSieges and blockOnlyNaturalSpawns are live-reloaded"
ctl command "gamemode creative @a" >/dev/null
ctl command "difficulty hard" >/dev/null
ctl time 18000 >/dev/null

say "N1. blockVillageSieges=false lets the raid through a Mega Torch that vetoes it"
ctl setblock 640 201 4 "$MEGA" >/dev/null
ctl wait 3
[ "$(block_id 640 201 4)" = "$MEGA" ] || fail "the siege-config Mega Torch did not place"
config_set blockVillageSieges false
siege_config_line=$(readout "/torchmaster config")
echo "  /torchmaster config -> $siege_config_line"
echo "$siege_config_line" | grep -q "blockVillageSieges=false" \
    || fail "the live-reloaded blockVillageSieges is not false: '$siege_config_line'"
siege_config_off=0
for window in 1 2 3 4 5 6; do
    # The siege needs a living villager holding a bell as a village centre; a
    # previous window's raid zombies can kill them (the J9 fixture repair has
    # the same reason). Presence is a precondition, not the claim.
    if [ "$(villager_count)" -lt 1 ]; then
        echo "  no villager remains in the village; summoning a fresh fixture villager at the centre"
        ctl summon minecraft:villager 640.5 201 -1 >/dev/null
        ctl wait 900 >/dev/null
    fi
    ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true
    ctl command "kill @e[type=minecraft:iron_golem]" >/dev/null || true
    ctl wait 3 >/dev/null
    siege_force
    waited=0
    while [ "$waited" -lt 900 ]; do
        ctl wait 100 >/dev/null
        waited=$((waited + 100))
        siege_config_off=$(zombie_count_wide)
        [ "$siege_config_off" -gt 0 ] && break
    done
    echo "  blockVillageSieges=false window $window: $siege_config_off zombies within 48 blocks after $waited ticks (control $control_siege, villagers $(villager_count))"
    [ "$siege_config_off" -gt 0 ] && break
done
[ "$siege_config_off" -gt 0 ] || fail "blockVillageSieges=false still vetoed the raid (0 zombies in six windows with the torch placed)"
config_set blockVillageSieges true
siege_config_line=$(readout "/torchmaster config")
echo "  /torchmaster config -> $siege_config_line"
echo "$siege_config_line" | grep -q "blockVillageSieges=true" \
    || fail "the live-reloaded blockVillageSieges is not true: '$siege_config_line'"
echo "  /torchmaster -> $(readout "/torchmaster" | tr '\n' '|')"
siege_config_on=$siege_config_off
for window in 1 2 3; do
    ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true
    ctl command "kill @e[type=minecraft:iron_golem]" >/dev/null || true
    ctl wait 3 >/dev/null
    siege_force
    waited=0
    while [ "$waited" -lt 900 ]; do
        ctl wait 100 >/dev/null
        waited=$((waited + 100))
        siege_config_on=$(zombie_count_wide)
        [ "$siege_config_on" -gt 0 ] && break
    done
    echo "  blockVillageSieges=true window $window: $siege_config_on zombies within 48 blocks after $waited ticks (control $control_siege)"
    [ "$siege_config_on" -eq 0 ] && break
done
if [ "$SELFTEST" = siege-config ]; then
    # Inverted on purpose: with the toggle back at true the torch must veto, so
    # expecting a raid is what this leg fails on.
    [ "$siege_config_on" -gt 0 ] || fail "SELFTEST: expected a raid despite blockVillageSieges=true, saw none (selftest: must fail)"
    fail "SELFTEST: the restored veto still held, so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$siege_config_on" -eq 0 ] || fail "blockVillageSieges restored to true did not re-veto the raid: $siege_config_on zombies"
ctl command "setblock 640 201 4 minecraft:air" >/dev/null
# Stop the siege the flag-off window started: the veto gates setup, not the
# already-set-up spawns, so a brief noon clears its state (sky_darken < 4) and
# midnight returns for the later phases. The raid can also have killed the
# village's villagers, which J8 asserts survive much later: top the fixture up.
ctl time 6000 >/dev/null
ctl wait 5 >/dev/null
ctl time 18000 >/dev/null
ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true
for _ in 1 2 3 4 5; do
    [ "$(villager_count)" -ge 5 ] && break
    ctl summon minecraft:villager 640.5 201 -1 >/dev/null
done
ctl wait 20 >/dev/null

say "N2. blockOnlyNaturalSpawns=false widens the veto to the spawner path"
build_room 0 0 200 minecraft:stone
stand_at 0 0
ctl command "setblock 0 210 0 $MEGA" >/dev/null
ctl command "setblock 0 201 0 minecraft:spawner{SpawnData:{entity:{id:\"minecraft:zombie\"}}}" >/dev/null
ctl wait 5
[ "$(block_id 0 210 0)" = "$MEGA" ] || fail "the spawner-config Mega Torch did not place"
[ "$(block_id 0 201 0)" = "minecraft:spawner" ] || fail "the spawner-config spawner did not place ($(block_id 0 201 0))"
# A spawner attempts every 200..800 ticks, so one 400-tick window can miss even
# with no veto at all: poll up to `windows` windows and keep the peak.
spawner_peak() { # windows
    local windows=$1 peak=0 c
    for _ in $(seq 1 "$windows"); do
        c=$(zombie_peak_400)
        [ "$c" -gt "$peak" ] && peak=$c
        [ "$peak" -gt 0 ] && break
    done
    echo "$peak"
}
kill_mobs
spawner_config_default=$(spawner_peak 3)
echo "  default blockOnlyNaturalSpawns=true: $spawner_config_default zombies beside the spawner with the torch in range"
[ "$spawner_config_default" -gt 0 ] || fail "the default vetoed a spawner (0 zombies), so the widened window would be vacuous"
config_set blockOnlyNaturalSpawns false
spawner_config_line=$(readout "/torchmaster config")
echo "  /torchmaster config -> $spawner_config_line"
echo "$spawner_config_line" | grep -q "blockOnlyNaturalSpawns=false" \
    || fail "the live-reloaded blockOnlyNaturalSpawns is not false: '$spawner_config_line'"
kill_mobs
# Twice the window: a spawn that slips through the widened veto must show here.
spawner_config_widened=$(spawner_peak 2)
echo "  blockOnlyNaturalSpawns=false: $spawner_config_widened zombies beside the same spawner"
[ "$spawner_config_widened" -eq 0 ] || fail "the widened mode did not veto the spawner: $spawner_config_widened zombies"
config_set blockOnlyNaturalSpawns true
spawner_config_line=$(readout "/torchmaster config")
echo "  /torchmaster config -> $spawner_config_line"
echo "$spawner_config_line" | grep -q "blockOnlyNaturalSpawns=true" \
    || fail "the live-reloaded blockOnlyNaturalSpawns is not true: '$spawner_config_line'"
kill_mobs
spawner_config_restored=$(spawner_peak 3)
echo "  restored blockOnlyNaturalSpawns=true: $spawner_config_restored zombies"
[ "$spawner_config_restored" -gt 0 ] || fail "the restored default still vetoed the spawner: the reload is one-way"
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl command "setblock 0 210 0 minecraft:air" >/dev/null
ctl wait 3

# ---- O. entity-list overrides: a removal lets exactly one monster through ------------
# Upstream keeps one entity-type list per blocking light and applies the two
# config lists on top of it (`EntityFilterList.applyListOverrides`): a `+id`
# entry denies that entity's spawns, a `-id` entry allows them. The pin hands
# `potential_spawns` the candidate entries with their entity ids, so the port
# filters them per entry instead of emptying the whole category.
say "O. config/torchmaster-common.toml: megaTorchEntityBlockListOverrides lets the creeper through a Mega Torch"
ctl command "gamemode creative @a" >/dev/null
build_room 0 0 200 minecraft:stone
stand_at 0 0
ctl command "setblock 0 210 0 $MEGA" >/dev/null
ctl wait 5
[ "$(block_id 0 210 0)" = "$MEGA" ] || fail "the override-config Mega Torch did not place"
echo "  /torchmaster -> $(readout "/torchmaster" | tr '\n' '|')"
# The list keys are TOML arrays, so `config_set`'s regex grep cannot check them:
# rewrite and read them back literally.
config_set_list() { # key value
    sed -i "s/^$1 = .*/$1 = $2/" "$CONFIG_FILE"
    grep -Fqx "$1 = $2" "$CONFIG_FILE" || fail "the config rewrite $1 = $2 did not take"
    sleep 5
    ctl wait 100 >/dev/null
}
# One snapshot of the box: "creepers monsters", monsters being the non-friendly
# mobs `box_mobs` counts. Both numbers come from the same read, so a creeper
# spawning between two counts cannot make them disagree.
creeper_and_monsters() { # cx cz
    ctl entities 48 | jq -r --argjson f "$FRIENDLY" --argjson cx "$1" --argjson cz "$2" '
        [ .entities[]
          | select(.kind == "mob")
          | select((.pos[0] | floor) >= $cx - 33 and (.pos[0] | floor) <= $cx + 33)
          | select((.pos[1] | floor) >= 200 and (.pos[1] | floor) <= 209)
          | select((.pos[2] | floor) >= $cz - 33 and (.pos[2] | floor) <= $cz + 33) ]
        | [ ([.[] | select(.type == "minecraft:creeper")] | length),
            ([.[] | select(.type as $t | $f | index($t) == null)] | length) ]
        | "\(.[0]) \(.[1])"'
}
override_line=$(readout "/torchmaster config" | grep "entity overrides" || true)
echo "  /torchmaster config -> $override_line"
echo "$override_line" | grep -Fq "megatorch=[] dreadlamp=[]" \
    || fail "the default override readout is '$override_line'"
kill_mobs
ctl wait 200 >/dev/null
read -r base_creeper base_monsters <<< "$(creeper_and_monsters 0 0)"
echo "  no override: $base_monsters monsters ($base_creeper creepers) after 200 ticks"
[ "$base_monsters" -eq 0 ] || fail "the Mega Torch let $base_monsters monsters spawn before any override"
config_set_list megaTorchEntityBlockListOverrides '["-minecraft:creeper"]'
override_line=$(readout "/torchmaster config" | grep "entity overrides" || true)
echo "  /torchmaster config -> $override_line"
echo "$override_line" | grep -Fq "megatorch=[-minecraft:creeper]" \
    || fail "the live-reloaded override readout is '$override_line'"
kill_mobs
override_creeper=0
override_monsters=0
for _ in $(seq 1 30); do
    ctl wait 20 >/dev/null
    read -r override_creeper override_monsters <<< "$(creeper_and_monsters 0 0)"
    if [ "$override_creeper" -gt 0 ]; then break; fi
done
echo "  override -minecraft:creeper: $override_creeper creepers among $override_monsters monsters in box A"
if [ "$SELFTEST" = override-config ]; then
    # Inverted on purpose: the override must let the creeper through, so seeing
    # none is what this leg fails on.
    [ "$override_creeper" -eq 0 ] || fail "SELFTEST: expected the override to be ignored (no creeper), saw $override_creeper (selftest: must fail)"
    fail "SELFTEST: the creeper override was ignored, so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$override_creeper" -gt 0 ] || fail "the creeper override let no creeper spawn in 600 ticks"
[ "$override_monsters" -eq "$override_creeper" ] \
    || fail "a non-creeper monster spawned with only the creeper allowed: $override_monsters monsters, $override_creeper creepers"
config_set_list megaTorchEntityBlockListOverrides '[]'
override_line=$(readout "/torchmaster config" | grep "entity overrides" || true)
echo "  /torchmaster config -> $override_line"
echo "$override_line" | grep -Fq "megatorch=[] dreadlamp=[]" \
    || fail "the restored override readout is '$override_line'"
kill_mobs
restored_monsters=0
restored_creeper=0
for _ in $(seq 1 10); do
    ctl wait 40 >/dev/null
    read -r restored_creeper restored_monsters <<< "$(creeper_and_monsters 0 0)"
    if [ "$restored_monsters" -gt 0 ]; then break; fi
done
echo "  restored []: $restored_monsters monsters ($restored_creeper creepers) after the poll"
[ "$restored_monsters" -eq 0 ] || fail "restoring the empty override list did not restore the veto: $restored_monsters monsters"
ctl command "setblock 0 210 0 minecraft:air" >/dev/null
ctl wait 3

# ---- O2. the Dread Lamp's entity-list overrides on the natural path ----------------
# O proved the Mega Torch's natural-path override (a `-id` lets one monster
# through). The Dread Lamp reads its own list with the same rule, in both
# directions: a `+id` denies an entity its category does not veto (a creeper,
# which a lamp leaves alone), and a `-id` allows one its category does veto
# (a bat, ambient). The default lamp in the same run is the differential: it
# grows creepers and holds bats at 0, so neither window can be vacuous.
say "O2. dreadLampEntityBlockListOverrides on the natural path: +creeper holds creepers at 0, -bat lets bats in"
build_room 0 0 200 minecraft:stone
stand_at 0 0
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl command "setblock 0 201 0 $LAMP" >/dev/null
ctl wait 3
[ "$(block_id 0 201 0)" = "$LAMP" ] || fail "the override-lamp Dread Lamp did not place"
o2_state=$(readout "/torchmaster")
echo "  /torchmaster -> $(echo "$o2_state" | tr '\n' '|')"
echo "$o2_state" | grep -q "1 dreadlamp" || fail "the override-lamp Dread Lamp is not in the registry: '$o2_state'"
# The default lamp, same box, same run: it never vetoes a monster, so a
# creeper appears; it vetoes the ambient family, so no bat does.
kill_mobs
o2_default_creeper=0
o2_default_monsters=0
for _ in $(seq 1 30); do
    ctl wait 20 >/dev/null
    read -r o2_c o2_m <<< "$(creeper_and_monsters 0 0)"
    o2_default_monsters=$o2_m
    if [ "$o2_c" -gt "$o2_default_creeper" ]; then o2_default_creeper=$o2_c; fi
    if [ "$o2_default_creeper" -gt 0 ]; then break; fi
done
echo "  default lamp: $o2_default_creeper creepers among $o2_default_monsters monsters in box A"
[ "$o2_default_creeper" -gt 0 ] \
    || fail "the default Dread Lamp grew no creeper in 600 ticks, so the +creeper window would be vacuous"
kill_mobs
if o2_waited=$(wait_for_bats 0 0 800); then
    o2_default_bats=$(box_bats 0 0)
else
    o2_default_bats=0
fi
echo "  default lamp: $o2_default_bats bats after $o2_waited ticks (the lamp vetoes the ambient family)"
[ "$o2_default_bats" -eq 0 ] \
    || fail "the default Dread Lamp let $o2_default_bats bats spawn, so the -bat window would be vacuous"

config_set_list dreadLampEntityBlockListOverrides '["+minecraft:creeper"]'
o2_line=$(readout "/torchmaster config" | grep "entity overrides" || true)
echo "  /torchmaster config -> $o2_line"
echo "$o2_line" | grep -Fq "dreadlamp=[+minecraft:creeper]" \
    || fail "the live-reloaded Dread Lamp +creeper readout is '$o2_line'"
kill_mobs
o2_plus_creeper=0
o2_plus_monsters=0
for _ in $(seq 1 20); do
    ctl wait 20 >/dev/null
    read -r o2_c o2_m <<< "$(creeper_and_monsters 0 0)"
    if [ "$o2_c" -gt "$o2_plus_creeper" ]; then o2_plus_creeper=$o2_c; fi
    if [ "$o2_m" -gt "$o2_plus_monsters" ]; then o2_plus_monsters=$o2_m; fi
done
echo "  +minecraft:creeper: peak $o2_plus_creeper creepers among $o2_plus_monsters monsters in the 400-tick window"
if [ "$SELFTEST" = override-lamp-natural ]; then
    # Inverted on purpose: the `+` entry must veto the creeper, so a creeper
    # must NOT appear; expecting the override to be ignored is what fails.
    [ "$o2_plus_creeper" -gt 0 ] || fail "SELFTEST: expected the +minecraft:creeper override to be ignored (a creeper), saw none over 400 ticks (selftest: must fail)"
    fail "SELFTEST: the +minecraft:creeper override was honoured (0 creepers), so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$o2_plus_creeper" -eq 0 ] || fail "the +minecraft:creeper override let $o2_plus_creeper creepers spawn"
[ "$o2_plus_monsters" -gt 0 ] \
    || fail "no monster spawned during the +creeper window, so the creeper zero is vacuous"

config_set_list dreadLampEntityBlockListOverrides '["-minecraft:bat"]'
o2_line=$(readout "/torchmaster config" | grep "entity overrides" || true)
echo "  /torchmaster config -> $o2_line"
echo "$o2_line" | grep -Fq "dreadlamp=[-minecraft:bat]" \
    || fail "the live-reloaded Dread Lamp -bat readout is '$o2_line'"
kill_mobs
if o2_waited=$(wait_for_bats 0 0 800); then
    o2_minus_bat=$(box_bats 0 0)
else
    o2_minus_bat=0
fi
echo "  -minecraft:bat: $o2_minus_bat bats after $o2_waited ticks"
[ "$o2_minus_bat" -gt 0 ] \
    || fail "the -minecraft:bat override let no bat spawn in 800 ticks (the default lamp held 0)"
config_set_list dreadLampEntityBlockListOverrides '[]'
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 3

# ---- P. entity-list overrides on the phantom and artificial-spawn paths (0.2.16) -----
# Upstream keeps one entity-type list per blocking light and consults it at every
# spawn gate (`FilteredLightManager.shouldBlockEntityType`): the natural path, the
# phantom event (`onPlayerSpawnPhantoms`) and `CheckSpawn` (the artificial reasons).
# The O phase proved the natural path; this one drives the other two with the same
# two config lists.
say "P. the entity-list overrides also adjust the phantom and artificial-spawn paths"
ctl command "gamemode creative @a" >/dev/null
ctl command "difficulty hard" >/dev/null

say "P1. megaTorchEntityBlockListOverrides = [\"-minecraft:phantom\"] re-opens the phantom veto"
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "gamerule spawn_phantoms true" >/dev/null || true
ctl time 18000 >/dev/null
ctl tp 480.5 201 0.5 >/dev/null
ctl wait 60 >/dev/null
ctl command "fill 448 200 -32 512 200 32 minecraft:stone" >/dev/null
ctl wait 5 >/dev/null
ctl tp 480.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 480 200 0)" = "minecraft:stone" ] || fail "phantom arena floor was not built for the override leg"
ctl command "setblock 490 208 0 minecraft:air" >/dev/null
ctl wait 3
ctl setblock 490 208 0 "$MEGA" >/dev/null
ctl wait 3
[ "$(block_id 490 208 0)" = "$MEGA" ] || fail "the phantom-override Mega Torch did not place"
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl wait 3
config_set_list megaTorchEntityBlockListOverrides '["-minecraft:phantom"]'
override_phantom_line=$(readout "/torchmaster config" | grep "entity overrides" || true)
echo "  /torchmaster config -> $override_phantom_line"
echo "$override_phantom_line" | grep -Fq "megatorch=[-minecraft:phantom]" \
    || fail "the live-reloaded phantom override readout is '$override_phantom_line'"
override_phantom=0
for window in 1 2 3 4 5 6; do
    waited=$(wait_for_phantoms 5200 || true)
    override_phantom=$(phantom_count)
    echo "  override window $window: $override_phantom phantoms after $waited ticks (torch in range, -minecraft:phantom)"
    [ "$override_phantom" -gt 0 ] && break
done
if [ "$SELFTEST" = override-phantom ]; then
    # Inverted on purpose: the override must let the phantom through, so
    # seeing none is what this leg fails on.
    [ "$override_phantom" -eq 0 ] || fail "SELFTEST: expected the override to be ignored (no phantom), saw $override_phantom (selftest: must fail)"
    fail "SELFTEST: the phantom override was honoured, so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$override_phantom" -gt 0 ] \
    || fail "the -minecraft:phantom override let no phantom spawn in six 5200-tick windows"
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl command "setblock 490 208 0 minecraft:air" >/dev/null
config_set_list megaTorchEntityBlockListOverrides '[]'
ctl wait 3

say "P2. the same lists on the widened artificial-spawn path: +skeleton denies, -skeleton allows"
skeleton_count() { ctl entities 16 minecraft:skeleton | jq -r '.entities | length'; }
# The same G-length peak discipline as the spawner legs: a spawned mob strolls,
# so one snapshot can read 0 while it is alive.
skeleton_peak_400() {
    local peak=0 c
    for _ in 1 2 3 4 5; do
        ctl wait 80 >/dev/null
        c=$(skeleton_count)
        if [ "$c" -gt "$peak" ]; then peak=$c; fi
    done
    echo "$peak"
}
skeleton_peak() { # windows
    local windows=$1 peak=0 c
    for _ in $(seq 1 "$windows"); do
        c=$(skeleton_peak_400)
        [ "$c" -gt "$peak" ] && peak=$c
        [ "$peak" -gt 0 ] && break
    done
    echo "$peak"
}
build_room 0 0 200 minecraft:stone
stand_at 0 0
ctl command "setblock 0 210 0 $MEGA" >/dev/null
ctl command "setblock 0 201 0 minecraft:spawner{SpawnData:{entity:{id:\"minecraft:skeleton\"}}}" >/dev/null
ctl wait 5
[ "$(block_id 0 210 0)" = "$MEGA" ] || fail "the artificial-override Mega Torch did not place"
[ "$(block_id 0 201 0)" = "minecraft:spawner" ] || fail "the skeleton spawner did not place ($(block_id 0 201 0))"
config_set blockOnlyNaturalSpawns false
kill_mobs
skeleton_default=$(skeleton_peak 2)
echo "  widened path, default list: $skeleton_default skeletons beside the spawner"
[ "$skeleton_default" -eq 0 ] || fail "the widened path let $skeleton_default skeletons through with the default list"
config_set_list megaTorchEntityBlockListOverrides '["+minecraft:skeleton"]'
kill_mobs
skeleton_denied=$(skeleton_peak 2)
echo "  +minecraft:skeleton: $skeleton_denied skeletons beside the spawner"
[ "$skeleton_denied" -eq 0 ] || fail "the +minecraft:skeleton override did not veto the spawner: $skeleton_denied skeletons"
config_set_list megaTorchEntityBlockListOverrides '["-minecraft:skeleton"]'
kill_mobs
skeleton_allowed=$(skeleton_peak 3)
echo "  -minecraft:skeleton: $skeleton_allowed skeletons beside the spawner"
[ "$skeleton_allowed" -gt 0 ] || fail "the -minecraft:skeleton override let no skeleton through in three windows"
config_set_list megaTorchEntityBlockListOverrides '[]'
config_set blockOnlyNaturalSpawns true
kill_mobs
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl command "setblock 0 210 0 minecraft:air" >/dev/null
ctl wait 3

# ---- P3. the Dread Lamp's own `+minecraft:phantom` entry closes the veto ------------
# H3 measured that the default Dread Lamp never vetoes a phantom (the count grew in
# the same run). A `+id` entry adds that entity to the light's own list
# (`EntityFilterList.applyListOverrides`, applied per light), so the same lamp in the
# same arena must now hold the parsed type-filtered count at 0. Observation only: the
# pure rule is pinned by `a_dread_lamp_override_can_add_a_phantom_to_its_own_list`, so
# the package bytes are unchanged.
say "P3. dreadLampEntityBlockListOverrides = [\"+minecraft:phantom\"] closes the Dread Lamp's phantom veto"
stand_at 480 0
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "gamerule spawn_phantoms true" >/dev/null || true
ctl command "difficulty hard" >/dev/null
ctl time 18000 >/dev/null
ctl command "setblock 490 208 0 minecraft:air" >/dev/null
ctl wait 3
ctl setblock 490 208 0 "$LAMP" >/dev/null
ctl wait 3
[ "$(block_id 490 208 0)" = "$LAMP" ] || fail "the phantom-override Dread Lamp did not place"
lamp_override_state=$(readout "/torchmaster")
echo "  /torchmaster -> $lamp_override_state"
echo "$lamp_override_state" | grep -q "dreadlamp" \
    || fail "the phantom-override Dread Lamp is not in the registry: '$lamp_override_state'"
config_set_list dreadLampEntityBlockListOverrides '["+minecraft:phantom"]'
lamp_override_line=$(readout "/torchmaster config" | grep "entity overrides" || true)
echo "  /torchmaster config -> $lamp_override_line"
echo "$lamp_override_line" | grep -Fq "dreadlamp=[+minecraft:phantom]" \
    || fail "the live-reloaded Dread Lamp override readout is '$lamp_override_line'"
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl wait 3
# Two full spawner windows: H3 grew its phantom in 1400 ticks in this same run, so
# 10400 vetoed ticks cover several times that exposure; a phantom appearing is the
# failure the assertion exists to catch, so the loop stops there. The inverted leg
# needs one window only: its job is to prove the assertion can fail, and the selftest
# leg has a 2400 s budget it shares with every phase before P3.
override_windows=2
[ "$SELFTEST" = override-phantom-lamp ] && override_windows=1
lamp_override_phantom=0
lamp_override_waited=0
for window in $(seq 1 "$override_windows"); do
    waited=$(wait_for_phantoms 5200 || true)
    lamp_override_waited=$((lamp_override_waited + waited))
    lamp_override_phantom=$(phantom_count)
    echo "  lamp-override window $window: $lamp_override_phantom phantoms after $lamp_override_waited ticks (lamp in range, +minecraft:phantom)"
    [ "$lamp_override_phantom" -gt 0 ] && break
done
echo "  with the lamp override: $lamp_override_phantom phantoms (default lamp grew $lamp_phantoms in H3)"
if [ "$SELFTEST" = override-phantom-lamp ]; then
    # Inverted on purpose: the `+` entry must close the veto, so a phantom must
    # NOT appear; expecting the override to be ignored is what makes this exit 1.
    [ "$lamp_override_phantom" -eq 0 ] || fail "SELFTEST: expected the lamp override to be ignored (no phantom), saw $lamp_override_phantom (selftest: must fail)"
    fail "SELFTEST: the lamp phantom override was honoured (0 phantoms), so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$lamp_override_phantom" -eq 0 ] \
    || fail "the Dread Lamp +minecraft:phantom override let $lamp_override_phantom phantoms spawn"
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl command "setblock 490 208 0 minecraft:air" >/dev/null
config_set_list dreadLampEntityBlockListOverrides '[]'
ctl wait 3

# ---- P4. the Dread Lamp's own list on the widened artificial-spawn path ------------
# P2 proved the widened path for the Mega Torch (default deny, `+` deny, `-` allow).
# The Dread Lamp reads its own list through the same rule, and its category list
# does NOT veto monsters: the default lamp must let a spawner's zombies through, a
# `+minecraft:zombie` entry must veto them, and a `-minecraft:bat` entry must leave
# them alone (it names another entity). Observation only: the shared rule is
# pinned by the EntityOverrides unit tests, so the package bytes are unchanged.
say "P4. the Dread Lamp's entity-list override on the widened artificial-spawn path: default allows, +zombie denies, -bat is a no-op"
zombie_peak() { # windows
    local windows=$1 peak=0 c
    for _ in $(seq 1 "$windows"); do
        c=$(zombie_peak_400)
        [ "$c" -gt "$peak" ] && peak=$c
        [ "$peak" -gt 0 ] && break
    done
    echo "$peak"
}
build_room 0 0 200 minecraft:stone
stand_at 0 0
ctl setblock 0 210 0 "$LAMP" >/dev/null
ctl command "setblock 0 201 0 minecraft:spawner{SpawnData:{entity:{id:\"minecraft:zombie\"}}}" >/dev/null
ctl wait 5
[ "$(block_id 0 210 0)" = "$LAMP" ] || fail "the artificial-override Dread Lamp did not place"
[ "$(block_id 0 201 0)" = "minecraft:spawner" ] || fail "the zombie spawner did not place ($(block_id 0 201 0))"
lamp_art_state=$(readout "/torchmaster")
echo "  /torchmaster -> $(echo "$lamp_art_state" | tr '\n' '|')"
echo "$lamp_art_state" | grep -q "1 dreadlamp" || fail "the artificial-override Dread Lamp is not in the registry: '$lamp_art_state'"
config_set blockOnlyNaturalSpawns false
kill_mobs
lamp_artificial_default=$(zombie_peak 2)
echo "  widened path, default lamp list: $lamp_artificial_default zombies beside the spawner"
[ "$lamp_artificial_default" -gt 0 ] \
    || fail "the default Dread Lamp vetoed the spawner's zombies ($lamp_artificial_default), so the +zombie window would be vacuous"
config_set_list dreadLampEntityBlockListOverrides '["+minecraft:zombie"]'
lamp_art_line=$(readout "/torchmaster config" | grep "entity overrides" || true)
echo "  /torchmaster config -> $lamp_art_line"
echo "$lamp_art_line" | grep -Fq "dreadlamp=[+minecraft:zombie]" \
    || fail "the live-reloaded Dread Lamp +zombie readout is '$lamp_art_line'"
kill_mobs
lamp_artificial_plus=$(zombie_peak 2)
echo "  +minecraft:zombie: $lamp_artificial_plus zombies beside the spawner"
if [ "$SELFTEST" = override-lamp-artificial ]; then
    # Inverted on purpose: the `+` entry must veto the zombie, so a zombie must
    # NOT appear; expecting the override to be ignored is what makes this exit 1.
    [ "$lamp_artificial_plus" -gt 0 ] \
        || fail "SELFTEST: expected the +minecraft:zombie override to be ignored (a zombie), saw none over 400 ticks (selftest: must fail)"
    fail "SELFTEST: the +minecraft:zombie override was honoured (0 zombies), so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$lamp_artificial_plus" -eq 0 ] \
    || fail "the +minecraft:zombie override did not veto the spawner: $lamp_artificial_plus zombies"
config_set_list dreadLampEntityBlockListOverrides '["-minecraft:bat"]'
lamp_art_line=$(readout "/torchmaster config" | grep "entity overrides" || true)
echo "  /torchmaster config -> $lamp_art_line"
echo "$lamp_art_line" | grep -Fq "dreadlamp=[-minecraft:bat]" \
    || fail "the live-reloaded Dread Lamp -bat readout is '$lamp_art_line'"
kill_mobs
lamp_artificial_minus_bat=$(zombie_peak 2)
echo "  -minecraft:bat: $lamp_artificial_minus_bat zombies beside the spawner (a no-op for zombies)"
[ "$lamp_artificial_minus_bat" -gt 0 ] \
    || fail "the -minecraft:bat override stopped the zombies, so it is not a no-op for them"
config_set_list dreadLampEntityBlockListOverrides '[]'
config_set blockOnlyNaturalSpawns true
kill_mobs
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl command "setblock 0 210 0 minecraft:air" >/dev/null
ctl wait 3

# ---- P5. the Dread Lamp's own `-minecraft:phantom` entry is a no-op ---------------
# P3 proved the lamp's `+` direction closes its phantom veto; the `-` direction
# is the mirror: the lamp's category list never denies a phantom, so a `-`
# entry removes nothing and the phantom must still grow exactly as with the
# default lamp (H3). Observation only: the shared rule is pinned by the
# EntityOverrides unit tests, so the package bytes are unchanged.
say "P5. dreadLampEntityBlockListOverrides = [\"-minecraft:phantom\"] is a no-op: the Dread Lamp still lets phantoms grow"
stand_at 480 0
ctl command "gamerule doMobSpawning true" >/dev/null || true
ctl command "gamerule spawn_monsters true" >/dev/null || true
ctl command "gamerule spawn_phantoms true" >/dev/null || true
ctl command "difficulty hard" >/dev/null
ctl time 18000 >/dev/null
ctl command "setblock 490 208 0 minecraft:air" >/dev/null
ctl wait 3
ctl setblock 490 208 0 "$LAMP" >/dev/null
ctl wait 3
[ "$(block_id 490 208 0)" = "$LAMP" ] || fail "the phantom-override Dread Lamp did not place"
lamp_minus_state=$(readout "/torchmaster")
echo "  /torchmaster -> $lamp_minus_state"
echo "$lamp_minus_state" | grep -q "dreadlamp" \
    || fail "the phantom-override Dread Lamp is not in the registry: '$lamp_minus_state'"
config_set_list dreadLampEntityBlockListOverrides '["-minecraft:phantom"]'
lamp_minus_line=$(readout "/torchmaster config" | grep "entity overrides" || true)
echo "  /torchmaster config -> $lamp_minus_line"
echo "$lamp_minus_line" | grep -Fq "dreadlamp=[-minecraft:phantom]" \
    || fail "the live-reloaded Dread Lamp -phantom readout is '$lamp_minus_line'"
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl wait 3
# Same window discipline as H3/P3: attempts land every 1200..2380 ticks and
# each then draws rolls, so a zero window is a draw, not a veto; early return
# on the first phantom. The `-` entry cannot veto anything (the lamp's list
# holds no phantom), so this must behave exactly like H3's default lamp. The
# inverted leg needs one window only (as P3): its job is to prove the green
# assertion can fail, and the selftest leg has a 2400 s budget it shares with
# every phase before P5.
lamp_minus_windows=3
[ "$SELFTEST" = override-phantom-lamp-minus ] && lamp_minus_windows=1
lamp_minus_phantom=0
lamp_minus_waited=0
for window in $(seq 1 "$lamp_minus_windows"); do
    waited=$(wait_for_phantoms 5200 || true)
    lamp_minus_waited=$((lamp_minus_waited + waited))
    lamp_minus_phantom=$(phantom_count)
    echo "  lamp-minus window $window: $lamp_minus_phantom phantoms after $lamp_minus_waited ticks (lamp in range, -minecraft:phantom)"
    [ "$lamp_minus_phantom" -gt 0 ] && break
done
echo "  with the lamp -minecraft:phantom override: $lamp_minus_phantom phantoms (default lamp grew $lamp_phantoms in H3)"
if [ "$SELFTEST" = override-phantom-lamp-minus ]; then
    # Inverted on purpose: the `-` entry is a no-op, so phantoms must appear;
    # expecting the override to be honoured (0 phantoms) is what makes this exit 1.
    [ "$lamp_minus_phantom" -eq 0 ] || fail "SELFTEST: expected the -minecraft:phantom override to be honoured (no phantom), saw $lamp_minus_phantom (selftest: must fail)"
    fail "SELFTEST: the -minecraft:phantom override was a no-op as the rule says (phantoms can grow), so the green assertion can fail (this exit 1 is the proof) (selftest: must fail)"
fi
[ "$lamp_minus_phantom" -gt 0 ] \
    || fail "the Dread Lamp -minecraft:phantom override held the phantoms at 0 in $lamp_minus_windows window(s), but the lamp's list holds no phantom"
# Vision (owner ruling 2026-12-19): the parsed count above is the claim; the
# frames are its corroboration, captured in this same default leg. The first
# frame faces a counted phantom, the second the Dread Lamp that holds the list.
phantom_id=$(ctl entities 48 minecraft:phantom | jq -r '[.entities[] | select((.health // 0) > 0)][0].id // empty')
if [ -n "$phantom_id" ]; then
    ctl look-at-entity "$phantom_id" --over 1 >/dev/null 2>&1 || ctl look-at-entity "$phantom_id" >/dev/null 2>&1 || true
    ctl wait 5 >/dev/null
fi
shot p5-lamp-minus-phantom
ctl look-at-block 490 208 0 >/dev/null 2>&1 || true
ctl wait 5 >/dev/null
shot p5-lamp-minus-block
ctl command "kill @e[type=minecraft:phantom]" >/dev/null || true
ctl command "setblock 490 208 0 minecraft:air" >/dev/null
config_set_list dreadLampEntityBlockListOverrides '[]'
ctl wait 3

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
restart_before=$(invisible_lights_cube)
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
restart_after=$(invisible_lights_cube)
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
restart_cleaned=$(invisible_lights_cube)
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
# Further full windows on a zero read: same stochastic lamp-phantom attempt
# draw as H3 (run3 and runs 49679887457/49686754607 J7 zeros in
# 5200/10400/15600 ticks; J7 passed in runs 7/8/10 on the same bytes). Up to
# five extra windows, early return on the first phantom; the >0 assertion
# below is unchanged.
for extra_window in 1 2 3 4 5; do
    [ "$persist_lamp_phantom" -eq 0 ] || break
    waited2=$(wait_for_phantoms 5200 || true)
    waited=$((waited + waited2))
    persist_lamp_phantom=$(phantom_count)
    echo "  after the further relaunch: extra window $extra_window ends at $persist_lamp_phantom phantoms (total waited $waited ticks)"
done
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
# The I2 window discipline: with the restored torch registered, every siege
# setup that finds a spawn position is cancelled at the stamped hook, so no
# raid starts in a full window. As in I2, a stray natural zombie is not a raid:
# retry up to three windows and keep the zero assertion.
persist_torch_siege=$control_siege
for window in 1 2 3; do
    ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true
    ctl wait 3 >/dev/null
    siege_night
    waited=0
    while [ "$waited" -lt 900 ]; do
        ctl wait 100 >/dev/null
        waited=$((waited + 100))
        persist_torch_siege=$(zombie_count)
        if [ "$persist_torch_siege" -gt 0 ]; then break; fi
    done
    echo "  post-restart torch siege window $window: $persist_torch_siege zombies within 16 blocks after $waited ticks (control $control_siege)"
    if [ "$persist_torch_siege" -eq 0 ]; then break; fi
done
echo "  after the further relaunch, with only the restored torch within 64 blocks: $persist_torch_siege zombies within 16 blocks after the retried window (I1 control $control_siege); readout '$persist_torch_siege_state'"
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
# Fixture repair (logged): the phase-I villagers have survived every restart
# and siege window up to J9 and can die or wander out of the 48-block count
# radius (run 49663828854). Presence is a precondition, not the claim — the
# claim is the lamp not vetoing the raid below — so summon a fresh villager
# at the centre in the phase-I form and let the unchanged assertion judge it.
if [ "$(villager_count)" -lt 1 ]; then
    echo "  no phase-I villager remains in the village; summoning a fresh fixture villager at the centre"
    ctl summon minecraft:villager 640.5 201 -1 >/dev/null
    ctl wait 20 >/dev/null
fi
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
# Poll in G-length windows until the dark spawner has spawned: the spawner's
# initial delay is a fresh draw per placement and three consecutive hosted
# runs drew >400 ticks here while G1's identical window passed (5, 4, 2);
# a later hosted run drew >1200 ticks (3 windows) with G1 passing in-run, and
# run 49910466444 never passed 1 in twelve windows, which made the 1<1 lit
# comparison meaningless. The assertion is unchanged (dark > 0 before any lit
# comparison); only the observation windows repeat, capped at twenty-four,
# polling until the dark count reaches 3 so the lit<dark differential has an
# adequate control count (a single spawn through a <=7-light cell beside the
# spawner is legitimate per the finalize_spawn rule and must not flip a 1<1
# comparison).
persist_spawner_dark_pre=0
for dsp_try in $(seq 1 24); do
    dsp_peak=$(zombie_peak_400)
    if [ "$dsp_peak" -gt "$persist_spawner_dark_pre" ]; then persist_spawner_dark_pre=$dsp_peak; fi
    echo "  pre-restart dark spawner window $dsp_try: $dsp_peak zombies within 16 blocks (peak of the G 400-tick window; best $persist_spawner_dark_pre)"
    if [ "$persist_spawner_dark_pre" -ge 3 ]; then break; fi
done
[ "$persist_spawner_dark_pre" -gt 0 ] || fail "a spawner in a dark sealed box spawned no zombies pre-restart"
ctl setblock 2 201 0 "$FLARE" >/dev/null
ctl wait 60
[ "$(block_id 2 201 0)" = "$FLARE" ] || fail "the spawner-persistence lantern did not place beside the spawner ($(block_id 2 201 0))"
echo "  lantern block light at the spawner: $(light_block 0 201 0 0 201 0) (hex)"
# Read the lit window up to three times and stop at the first suppression:
# one legitimate stray spawn in a single window flipped the comparison in run
# 49910466444 (dark never passed 1, lit 1 -> 1), while a spawner the light does
# not quieten stays at or above the dark count in every window.
persist_spawner_lit_pre=999
for lsp_try in 1 2 3; do
    kill_mobs
    lsp_peak=$(zombie_peak_400)
    if [ "$lsp_peak" -lt "$persist_spawner_lit_pre" ]; then persist_spawner_lit_pre=$lsp_peak; fi
    echo "  pre-restart spawner beside a lit lantern window $lsp_try: $lsp_peak zombies within 16 blocks (peak; best $persist_spawner_lit_pre, dark $persist_spawner_dark_pre, G 400-tick window)"
    if [ "$persist_spawner_lit_pre" -lt "$persist_spawner_dark_pre" ]; then
        break
    fi
done
[ "$persist_spawner_lit_pre" -lt "$persist_spawner_dark_pre" ] \
    || fail "pre-restart, the lantern's light did not quieten the spawner ($persist_spawner_dark_pre -> $persist_spawner_lit_pre)"
persist_spawner_children_pre=$(invisible_lights_cube)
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
persist_spawner_children_post=$(invisible_lights_cube)
persist_spawner_state=$(readout "/torchmaster")
echo "  after the further relaunch: invisible lights = $persist_spawner_children_post (before $persist_spawner_children_pre); /torchmaster -> $persist_spawner_state (before the quit: '$persist_spawner_pre_state'); lantern block light at the spawner: $(light_block 0 201 0 0 201 0) (hex)"
[ "$persist_spawner_children_post" -gt 0 ] \
    || fail "the restored lantern's child lights vanished across the spawner-persistence restart: before $persist_spawner_children_pre, after $persist_spawner_children_post"
[ "$persist_spawner_state" = "$persist_spawner_pre_state" ] \
    || fail "the readout after the spawner-persistence relaunch disagrees with the pre-quit state: '$persist_spawner_state' vs '$persist_spawner_pre_state'"
persist_spawner_lit_post=999
for lsp_post_try in 1 2 3; do
    kill_mobs
    lsp_post_peak=$(zombie_peak_400)
    if [ "$lsp_post_peak" -lt "$persist_spawner_lit_post" ]; then persist_spawner_lit_post=$lsp_post_peak; fi
    echo "  post-restart spawner beside the restored lit lantern window $lsp_post_try: $lsp_post_peak zombies within 16 blocks (peak; best $persist_spawner_lit_post, pre-restart dark $persist_spawner_dark_pre, pre-restart lit $persist_spawner_lit_pre, G 400-tick window); readout '$persist_spawner_state'"
    if [ "$persist_spawner_lit_post" -eq 0 ]; then break; fi
done
ctl command "setblock 2 201 0 minecraft:air" >/dev/null
ctl wait 20
[ "$(block_id 2 201 0)" = "minecraft:air" ] || fail "the restored lantern was not removed for the post-restart dark recount ($(block_id 2 201 0))"
kill_mobs
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl command "setblock 0 201 0 minecraft:spawner{SpawnData:{entity:{id:\"minecraft:zombie\"}}}" >/dev/null
ctl wait 5
[ "$(block_id 0 201 0)" = "minecraft:spawner" ] || fail "the fresh post-restart dark-recount spawner did not place ($(block_id 0 201 0))"
# Poll in G-length windows until the fresh post-restart spawner has spawned:
# same fresh initial-delay draw as the pre-restart poll above (run 49621430548
# drew >400 ticks here while the pre-restart poll passed on window 2). The
# assertion is unchanged (dark > 0, lit < dark); only observation windows
# repeat, capped at twelve. Lit windows stay verbatim.
persist_spawner_dark_post=0
for dsp_post_try in $(seq 1 12); do
    dsp_post_peak=$(zombie_peak_400)
    if [ "$dsp_post_peak" -gt "$persist_spawner_dark_post" ]; then persist_spawner_dark_post=$dsp_post_peak; fi
    echo "  post-restart dark spawner window $dsp_post_try (lantern removed after the lit window, fresh spawner at the same cell as in G1): $dsp_post_peak zombies within 16 blocks (peak; best $persist_spawner_dark_post, restored lit $persist_spawner_lit_post, pre-restart dark $persist_spawner_dark_pre, G 400-tick window)"
    if [ "$persist_spawner_dark_post" -ge 3 ]; then break; fi
done
if [ "$SELFTEST" = persist-spawner ]; then
    # Inverted on purpose: the restored lit lantern must still quieten the
    # spawner, so this run MUST fail. Every earlier phase stays green.
    [ "$persist_spawner_lit_post" -ge "$persist_spawner_dark_post" ] \
        || fail "SELFTEST: expected the restored-lit spawner count to stay at the post-restart dark count $persist_spawner_dark_post (pre-restart dark $persist_spawner_dark_pre), saw lit $persist_spawner_lit_post"
    fail "SELFTEST: the inverted restored-lantern spawner assertion passed (exit 1 is the counterfactual)"
fi
[ "$persist_spawner_dark_post" -gt 0 ] \
    || fail "the post-restart dark spawner spawned no zombies in six G 400-tick windows, so the restored-lit zero is vacuous (lit $persist_spawner_lit_post, pre-restart dark $persist_spawner_dark_pre)"
[ "$persist_spawner_lit_post" -lt "$persist_spawner_dark_post" ] \
    || fail "the restored lit lantern did not quieten the spawner after the restart ($persist_spawner_dark_post -> $persist_spawner_lit_post post-restart; pre-restart dark $persist_spawner_dark_pre)"
[ "$persist_spawner_lit_post" -lt "$persist_spawner_dark_pre" ] \
    || fail "the restored lit lantern did not stay below the pre-restart dark spawner count after the restart ($persist_spawner_dark_pre -> $persist_spawner_lit_post)"
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl command "gamemode creative @a" >/dev/null
ctl command "kill @e[type=minecraft:zombie]" >/dev/null || true

# ---- J11. Frozen Pearl cleanup of restored residual lights after a restart --------
# F proved pre-restart that the pearl removes residual `invisible_light` cells in
# the player's cube at one charge each, and J/J10 proved the lantern's child lights
# survive a restart, but no parsed assertion tied the pearl differential to a
# post-restart phase. This leg reuses the F pearl rig and the J restart rig
# verbatim (no new arena): a lantern writes child lights, the same world is quit
# and relaunched, the restored count is re-read > 0, and the pearl must return
# the pearl-cube count to 0 at exactly one damage per removed light, while the
# same pearl beside a vanilla cell changes nothing (the F differential).
# The restored lantern keeps writing after relaunch (phase J's count grew during
# the load waits), so the leg freezes it before the pearl snapshot: every air
# cell of its radius-16 cube becomes glowstone (`fill ... replace minecraft:air`
# preserves the lights themselves). Glowstone rather than stone is load-bearing:
# the pearl turns its cells back to air, and an air cell beside stone is a valid
# lantern target again (measured: cube 48 -> 1 after an exact 48-damage pearl use
# under a stone freeze), while an air cell surrounded by glowstone reads block
# light >= 10 and the lantern's own dark-cell rule (`FLARE_MIN_LIGHT`) rejects it.
# Two equal snapshots 25 ticks apart (five 5-tick cadence attempts) prove nothing
# new is written between the snapshot and the pearl use, and a further 25-tick
# wait after the use proves nothing is rewritten after it either. Expected
# counts, derived before the leg from the pure rule: the
# pearl cube is the player's block position ±15 on each axis (`PEARL_RADIUS`,
# runtime.rs), and the player stands at block (0,201,0), so the snapshot box is
# exactly -15 186 -15 .. 15 216 15; a fresh pearl (damage 0, max 1024) spends
# `pearl_removals` charges = the in-cube light count, so damage-after must equal
# the frozen cube snapshot and the cube count after must be 0. The box-A count
# (-8 200 -8 .. 8 205 8) is read too, for continuity with phase J.
say "J11. the Frozen Pearl cleans the restored residual lights after a restart"
ctl command "gamemode creative @a" >/dev/null
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the persist-pearl leg"
ctl command "setblock 0 201 0 $FLARE" >/dev/null
ctl wait 120
[ "$(block_id 0 201 0)" = "$FLARE" ] || fail "the persist-pearl lantern did not place"
persist_pearl_before=$(invisible_lights_cube)
persist_pearl_pre_state=$(readout "/torchmaster")
echo "  before quit: invisible lights (box A) = $persist_pearl_before; /torchmaster -> $persist_pearl_pre_state"
echo "  flares.tsv before quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/flares.tsv" 2>/dev/null | tr '\n' '|')"
[ "$persist_pearl_before" -gt 0 ] || fail "the lantern wrote no $LIGHT before the persist-pearl quit"
[ "$persist_pearl_pre_state" = "torchmaster: no blocking lights" ] \
    || fail "the pre-quit readout for the persist-pearl leg is '$persist_pearl_pre_state'"
ctl quit >/dev/null 2>&1 || true
sleep 5
echo "  flares.tsv after quit: $(cat "$SCRATCH/saves/TorchmasterR9/torchmaster/flares.tsv" 2>/dev/null | tr '\n' '|')"
launch "TorchmasterR9"
ctl command "gamemode creative @a" >/dev/null
ctl command "difficulty peaceful" >/dev/null
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 60
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A's floor did not survive the persist-pearl restart ($(block_id 0 200 0))"
[ "$(block_id 0 201 0)" = "$FLARE" ] || fail "the lantern block did not survive the persist-pearl restart ($(block_id 0 201 0))"
persist_pearl_restored=$(invisible_lights_cube)
persist_pearl_state=$(readout "/torchmaster")
echo "  after relaunch: invisible lights (box A) = $persist_pearl_restored (before $persist_pearl_before); /torchmaster -> $persist_pearl_state (before the quit: '$persist_pearl_pre_state')"
[ "$persist_pearl_restored" -gt 0 ] \
    || fail "the restored residual lights vanished across the persist-pearl restart: before $persist_pearl_before, after $persist_pearl_restored"
[ "$persist_pearl_state" = "$persist_pearl_pre_state" ] \
    || fail "the readout after the persist-pearl relaunch disagrees with the pre-quit state: '$persist_pearl_state' vs '$persist_pearl_pre_state'"
# Freeze the restored lantern: turn every air cell of its radius-16 cube to
# glowstone, preserving the lights (two slabs, each under the fill volume limit).
ctl command "fill -16 185 -16 16 201 16 minecraft:glowstone replace minecraft:air" >/dev/null
ctl command "fill -16 202 -16 16 217 16 minecraft:glowstone replace minecraft:air" >/dev/null
ctl wait 5
[ "$(block_id 10 201 10)" = "minecraft:glowstone" ] \
    || fail "the freeze fill did not turn air to glowstone at 10 201 10 ($(block_id 10 201 10))"
[ "$(block_id 0 201 0)" = "$FLARE" ] || fail "the freeze fill overwrote the lantern ($(block_id 0 201 0))"
persist_pearl_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
persist_pearl_cube=$(invisible_lights -15 186 -15 15 216 15)
echo "  frozen: pearl-cube lights $persist_pearl_cube_frozen1 -> $persist_pearl_cube over 25 ticks (five cadence attempts, no new light written)"
[ "$persist_pearl_cube" -gt 0 ] \
    || fail "no restored residual lights in the pearl cube after the persist-pearl restart (frozen snapshot $persist_pearl_cube)"
[ "$persist_pearl_cube" -eq "$persist_pearl_cube_frozen1" ] \
    || fail "the restored lantern kept writing after the freeze fill: $persist_pearl_cube_frozen1 -> $persist_pearl_cube"
# The F pearl rig, verbatim: survival, clear, give, select, damage, use.
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
give_reply=$(ctl give "$PEARL" 1) || fail "give $PEARL failed: $give_reply"
ctl wait 10
echo "  give: $give_reply"
echo "  hotbar: $(ctl inventory | jq -c '[.hotbar[] | select(.item == "'"$PEARL"'")]')"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
echo "  held: $(ctl state | jq -c '.held')"
pp_dmg_before=$(pearl_damage)
echo "  pearl damage before: $pp_dmg_before (expected damage after = $pp_dmg_before + frozen cube count $persist_pearl_cube)"
ctl use-item >/dev/null || fail "ctl use-item failed"
ctl wait 4
persist_pearl_after=$(invisible_lights -15 186 -15 15 216 15)
pp_dmg_after=$(pearl_damage)
echo "  after the pearl: pearl-cube lights $persist_pearl_cube -> $persist_pearl_after; pearl damage $pp_dmg_before -> $pp_dmg_after (delta $((pp_dmg_after - pp_dmg_before)), expected exactly the frozen cube count $persist_pearl_cube)"
if [ "$SELFTEST" = persist-pearl ]; then
    # Inverted on purpose: the restored residual lights must be removed, so
    # this run MUST fail. Every earlier phase stays green.
    [ "$persist_pearl_after" -eq "$persist_pearl_cube" ] \
        || fail "SELFTEST: expected $persist_pearl_cube restored residual lights to remain, saw $persist_pearl_after"
    fail "SELFTEST: the inverted persist-pearl assertion passed (exit 1 is the counterfactual)"
fi
[ "$persist_pearl_after" -eq 0 ] \
    || fail "the pearl left $persist_pearl_after restored residual lights in the cube (frozen snapshot $persist_pearl_cube)"
[ $((pp_dmg_after - pp_dmg_before)) -eq "$persist_pearl_cube" ] \
    || fail "the pearl's damage delta ($pp_dmg_before -> $pp_dmg_after) is not exactly one charge per removed restored light ($persist_pearl_cube)"
# No rewrite after the use either: five more cadence attempts at the emptied
# (glowstone-lit) cells must write nothing.
ctl wait 25
persist_pearl_after_wait=$(invisible_lights -15 186 -15 15 216 15)
echo "  25 ticks after the pearl: pearl-cube lights still $persist_pearl_after_wait (the emptied cells read glowstone light, so the lantern cannot rewrite them)"
[ "$persist_pearl_after_wait" -eq 0 ] \
    || fail "the restored lantern rewrote $persist_pearl_after_wait light(s) into pearl-emptied cells within 25 ticks"
# Differential: fixture lights in box A's cube, the same pearl used beside a
# vanilla torch outside that cube (x=32 within box A; see below for why not
# the F rig's 160-block box B). Neither count nor wear moves.
# The restored lantern must go first, exactly as in F (broken in E) and J12-J33
# (fixture cell asserted not FLARE): while it lives, its registry still lists
# the 52 pearl-removed children. Breaking it queue-flushes those stale
# removals against empty cells (the is_ours guard no-ops) before the fixture
# is placed.
ctl command "setblock 0 201 0 minecraft:air" >/dev/null
ctl wait 20
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "the restored lantern was not removed before the persist-pearl differential ($(block_id 0 201 0))"
# Air the fixture cells first (F parity: its fixture sits in air cells of the
# stone room; run 49695489280 still read 2 -> 0 with the fixture set into the
# glowstone-freeze cells after the lantern break above).
ctl command "setblock -2 201 0 minecraft:air" >/dev/null
ctl command "setblock -3 201 0 minecraft:air" >/dev/null
ctl wait 5
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl wait 5
[ "$(block_id -2 201 0)" = "$LIGHT" ] || fail "the persist-pearl differential fixture was not written ($(block_id -2 201 0))"
pp_standby=$(invisible_lights -15 186 -15 15 216 15)
# The pearl is used at x=32: outside the fixture's pearl cube (player block
# 32 -> cube x 17..47, fixture at -2/-3) but inside the same loaded chunks.
# The 160-block box-B rig (phase F, still proven there every run) forces an
# RD6 unload/reload of box A, and this box's setblock fixture does not survive
# that cycle (runs 49695489280/49704010817: fixture cell reads air after
# reload). The differential claim is cube-local — a pearl used where no
# fixture light is in range changes neither count nor wear — so x=32 keeps it.
ctl command "gamemode creative @a" >/dev/null
ctl tp 32.5 201 0.5 >/dev/null
ctl wait 10
[ "$(block_id 32 200 0)" = "minecraft:stone" ] || fail "the differential spot at x=32 was not loaded ($(block_id 32 200 0))"
ctl command "setblock 31 201 0 minecraft:torch" >/dev/null
ctl command "gamemode survival @a" >/dev/null
ctl wait 3
[ "$(block_id 31 201 0)" = "minecraft:torch" ] || fail "the vanilla-lit differential cell was not built"
ctl use-item >/dev/null || fail "ctl use-item (differential) failed"
ctl wait 4
# Return to box A before recounting.
ctl command "gamemode creative @a" >/dev/null
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 60
# Loaded-chunk guard: the fixture cells sit in chunk (-1,0), which reloads
# asynchronously after the tp-back; poll until the fixture block itself reads
# back (bounded) so a still-loading chunk cannot masquerade as a removal.
# The count assertion below is unchanged and still judges the result.
for pp_load_try in 1 2 3 4 5 6; do
    pp_fixture_back=$(block_id -2 201 0)
    echo "  differential recount load check $pp_load_try: block at -2 201 0 = $pp_fixture_back"
    [ "$pp_fixture_back" = "$LIGHT" ] && break
    ctl wait 20 >/dev/null
done
pp_standby_after=$(invisible_lights -15 186 -15 15 216 15)
pp_dmg_diff=$(pearl_damage)
echo "  differential on a vanilla-lit cell: box A cube lights $pp_standby -> $pp_standby_after; pearl damage $pp_dmg_after -> $pp_dmg_diff"
[ "$pp_standby" -gt 0 ] || fail "the differential fixture was not written in box A (cube count $pp_standby)"
[ "$pp_standby_after" -eq "$pp_standby" ] \
    || fail "a pearl used where no restored residual light was in range changed the count ($pp_standby -> $pp_standby_after)"
[ "$pp_dmg_diff" -eq "$pp_dmg_after" ] \
    || fail "a pearl used where nothing was removed lost a charge ($pp_dmg_after -> $pp_dmg_diff)"
ctl command "setblock -2 201 0 minecraft:air" >/dev/null
ctl command "setblock -3 201 0 minecraft:air" >/dev/null
ctl command "setblock 31 201 0 minecraft:air" >/dev/null
ctl command "gamemode creative @a" >/dev/null

# ---- J12. the Frozen Pearl's worn stack exhausts after exactly one removal --------
# The cap/spent stop is unit-tested only (`pearl_removals` at damage
# 1023/1024, `a_pearl_with_one_charge_left...`); F and J11 prove a fresh
# pearl in game. This leg drives a worn pearl to exhaustion on the F rig:
# no lantern in the box (`build_room` empties the interior, and the cell
# is asserted not to hold one), so nothing can rewrite a pearl-emptied
# cell — the J11 glowstone-freeze lesson, satisfied by removing the
# writer instead of freezing it; two equal snapshots 25 ticks apart prove
# the fixture stable either way. Expected counts, derived before the leg
# from the pure rule: 3 fixture lights in the pearl cube (player block
# (0,201,0) ±15 → snapshot box -15 186 -15 .. 15 216 15), pearl damage
# exactly 1023 before the use, then exactly 1 removed (3 -> 2), damage
# 1023 + 1 = 1024 spent so the pearl leaves the hand (parsed inventory
# carries 0 pearls, held item is not the pearl), still 2 after 25 ticks.
# Differential (chosen): a fresh pearl on the same re-fixtured 3-light
# cube removes all 3 (3 -> 0 for damage 0 -> 3).
say "J12. a pearl at damage 1023 removes exactly one light and leaves the hand"
ctl command "gamemode creative @a" >/dev/null
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the worn-pearl leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the worn-pearl fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
worn_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
worn_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $worn_cube_frozen1 -> $worn_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$worn_before" -eq 3 ] || fail "the worn-pearl fixture is not exactly 3 lights in the pearl cube (saw $worn_before)"
[ "$worn_before" -eq "$worn_cube_frozen1" ] || fail "the worn-pearl fixture moved before the use: $worn_cube_frozen1 -> $worn_before"
# The F rig, with the wear fixtured by console give component syntax: the
# parsed inventory damage must read exactly 1023 before the use, or the
# fixture (not the mod) is what failed.
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1023] 1") || fail "give worn $PEARL failed: $give_reply"
ctl wait 10
echo "  give worn: $give_reply"
echo "  hotbar: $(ctl inventory | jq -c '[.hotbar[]? | select(.item == "'"$PEARL"'")]')"
worn_dmg_before=$(pearl_damage)
echo "  pearl damage before: $worn_dmg_before (expected exactly 1023 = PEARL_DURABILITY - 1)"
[ "$worn_dmg_before" -eq 1023 ] || fail "the worn pearl fixture did not arrive at damage 1023 (saw $worn_dmg_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the worn frozen pearl is not in the hotbar after give"
# `ctl inventory` numbers slots from 0; `ctl select` takes hotbar positions 1-9.
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
echo "  held: $(ctl state | jq -c '.held')"
ctl use-item >/dev/null || fail "ctl use-item (worn) failed"
ctl wait 4
worn_after=$(invisible_lights -15 186 -15 15 216 15)
worn_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '[ (.hotbar[]?, .main[]?) | select(.item == $i) ] | length')
worn_held_after=$(ctl state | jq -r '.held.item // "none"')
echo "  after the worn pearl: pearl-cube lights $worn_before -> $worn_after; pearls carried $worn_count_after; held item $worn_held_after (damage 1023 + 1 charge = 1024 spent, so the stack leaves the hand)"
if [ "$SELFTEST" = worn-pearl ]; then
    # Inverted on purpose: all 3 fixture lights must remain, so this run
    # MUST fail. Every earlier phase stays green.
    [ "$worn_after" -eq 3 ] \
        || fail "SELFTEST: expected all 3 fixture lights to remain, saw $worn_after"
    fail "SELFTEST: the inverted worn-pearl assertion passed (exit 1 is the counterfactual)"
fi
[ "$worn_after" -eq 2 ] || fail "the worn pearl left $worn_after lights (expected exactly 2: one removal for its last charge)"
[ "$worn_count_after" -eq 0 ] || fail "the spent pearl is still carried ($worn_count_after stack(s) after spending to 1024)"
[ "$worn_held_after" != "$PEARL" ] || fail "the spent pearl is still in the hand after spending to 1024"
ctl wait 25
worn_after_wait=$(invisible_lights -15 186 -15 15 216 15)
echo "  25 ticks after the worn pearl: pearl-cube lights still $worn_after_wait (no lantern rewrites the emptied cell)"
[ "$worn_after_wait" -eq 2 ] || fail "the count moved after the worn pearl use ($worn_after -> $worn_after_wait; expected still 2)"
# Differential (chosen): a fresh pearl on the same 3-light fixture removes
# all 3. Re-fixture all three cells (idempotent on the two survivors),
# then the F fresh rig verbatim.
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
worn_fresh_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  differential fixture restored: pearl-cube lights $worn_fresh_before (expected exactly 3)"
[ "$worn_fresh_before" -eq 3 ] || fail "the differential fixture is not exactly 3 lights (saw $worn_fresh_before)"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
give_reply=$(ctl give "$PEARL" 1) || fail "give fresh $PEARL failed: $give_reply"
ctl wait 10
echo "  give fresh: $give_reply"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the fresh frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
worn_fresh_dmg_before=$(pearl_damage)
ctl use-item >/dev/null || fail "ctl use-item (fresh differential) failed"
ctl wait 4
worn_fresh_after=$(invisible_lights -15 186 -15 15 216 15)
worn_fresh_dmg_after=$(pearl_damage)
echo "  differential after the fresh pearl: pearl-cube lights $worn_fresh_before -> $worn_fresh_after; pearl damage $worn_fresh_dmg_before -> $worn_fresh_dmg_after"
[ "$worn_fresh_after" -eq 0 ] || fail "the fresh pearl left $worn_fresh_after lights on the same 3-light fixture (expected 0)"
[ "$worn_fresh_dmg_before" -eq 0 ] || fail "the differential pearl was not fresh (damage $worn_fresh_dmg_before)"
[ $((worn_fresh_dmg_after - worn_fresh_dmg_before)) -eq 3 ] || fail "the fresh pearl's damage delta ($worn_fresh_dmg_before -> $worn_fresh_dmg_after) is not exactly 3"
ctl command "gamemode creative @a" >/dev/null

# ---- J13. the Frozen Pearl's off-hand worn stack exhausts after exactly one removal ----
# J12 proves the main-hand write; this leg is the glue's `Hand::Off`
# branch on the same F rig (no lantern: `build_room` empties the interior,
# the cell is asserted not to hold one, two equal snapshots 25 ticks apart
# prove the fixture stable). The worn pearl is fixtured into the off hand
# by console `item replace ... weapon.offhand` with component syntax; the
# parsed slot-504 damage must read exactly 1023 (`durability_left` 1)
# before the use, or the fixture (not the mod) failed. The main hand is
# empty and asserted so: `startUseItem` tries main first, an empty stack
# cannot consume the click, and the off hand's turn fires the pearl.
# Expected, from the pure rule: exactly 1 removed (3 -> 2), 1023 + 1 =
# 1024 spent so the off hand empties, main hand unchanged (still none),
# still 2 after 25 ticks. Differential (chosen): a fresh pearl in the
# off hand on the same re-fixtured cube removes all 3 (3 -> 0, off-hand
# damage 0 -> 3).
say "J13. a pearl at damage 1023 in the off hand removes exactly one light and empties the off hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the worn-pearl-offhand leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the worn-pearl-offhand fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
woff_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
woff_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $woff_cube_frozen1 -> $woff_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$woff_before" -eq 3 ] || fail "the worn-pearl-offhand fixture is not exactly 3 lights in the pearl cube (saw $woff_before)"
[ "$woff_before" -eq "$woff_cube_frozen1" ] || fail "the worn-pearl-offhand fixture moved before the use: $woff_cube_frozen1 -> $woff_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1023] 1") || fail "item replace worn $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace worn offhand: $replace_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
woff_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
woff_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
woff_main_before=$(ctl inventory | jq -r '.held.item // "none"')
echo "  offhand pearl damage before: $woff_dmg_before (durability_left $woff_left_before, expected 1023 / 1); main hand held: $woff_main_before (expected none)"
[ "$woff_dmg_before" -eq 1023 ] || fail "the worn off-hand pearl fixture did not arrive at damage 1023 (saw $woff_dmg_before)"
[ "$woff_left_before" -eq 1 ] || fail "the worn off-hand pearl fixture does not read durability_left 1 (saw $woff_left_before)"
[ "$(ctl inventory | jq -r '.offhand.item // "none"')" = "$PEARL" ] || fail "the worn pearl is not in the off hand after item replace ($(ctl inventory | jq -c '.offhand'))"
[ "$woff_main_before" = "none" ] || fail "the main hand is not empty before the off-hand use (held $woff_main_before), so the fallthrough is not the empty-main route"
ctl use-item >/dev/null || fail "ctl use-item (worn offhand) failed"
ctl wait 4
woff_after=$(invisible_lights -15 186 -15 15 216 15)
woff_offhand_after=$(ctl inventory | jq -r '.offhand.item // "none"')
woff_main_after=$(ctl inventory | jq -r '.held.item // "none"')
woff_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after the worn off-hand pearl: pearl-cube lights $woff_before -> $woff_after; offhand item $woff_offhand_after; pearls carried $woff_count_after; main hand held $woff_main_after (damage 1023 + 1 charge = 1024 spent, so the off hand empties)"
if [ "$SELFTEST" = worn-pearl-offhand ]; then
    # Inverted on purpose: all 3 fixture lights must remain, so this run
    # MUST fail. Every earlier phase stays green.
    [ "$woff_after" -eq 3 ] \
        || fail "SELFTEST: expected all 3 fixture lights to remain, saw $woff_after"
    fail "SELFTEST: the inverted worn-pearl-offhand assertion passed (exit 1 is the counterfactual)"
fi
[ "$woff_after" -eq 2 ] || fail "the worn off-hand pearl left $woff_after lights (expected exactly 2: one removal for its last charge)"
[ "$woff_offhand_after" = "none" ] || fail "the spent pearl is still in the off hand after spending to 1024 (offhand $woff_offhand_after)"
[ "$woff_count_after" -eq 0 ] || fail "the spent off-hand pearl is still carried ($woff_count_after stack(s)/count after spending to 1024)"
[ "$woff_main_after" = "$woff_main_before" ] || fail "the main hand changed across the off-hand use ($woff_main_before -> $woff_main_after)"
[ "$woff_main_after" = "none" ] || fail "the main hand is not empty after the off-hand use (held $woff_main_after)"
ctl wait 25
woff_after_wait=$(invisible_lights -15 186 -15 15 216 15)
echo "  25 ticks after the worn off-hand pearl: pearl-cube lights still $woff_after_wait (no lantern rewrites the emptied cell)"
[ "$woff_after_wait" -eq 2 ] || fail "the count moved after the worn off-hand pearl use ($woff_after -> $woff_after_wait; expected still 2)"
# Differential (chosen): a fresh pearl in the off hand on the same
# 3-light fixture removes all 3, spending 3 charges into the off hand.
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
woff_fresh_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  differential fixture restored: pearl-cube lights $woff_fresh_before (expected exactly 3)"
[ "$woff_fresh_before" -eq 3 ] || fail "the off-hand differential fixture is not exactly 3 lights (saw $woff_fresh_before)"
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL 1") || fail "item replace fresh $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace fresh offhand: $replace_reply"
woff_fresh_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
woff_fresh_main_before=$(ctl inventory | jq -r '.held.item // "none"')
echo "  offhand before the fresh differential: $(ctl inventory | jq -c '.offhand'); main hand held: $woff_fresh_main_before (expected none)"
[ "$(ctl inventory | jq -r '.offhand.item // "none"')" = "$PEARL" ] || fail "the fresh pearl is not in the off hand for the differential"
[ "$woff_fresh_main_before" = "none" ] || fail "the main hand is not empty before the fresh off-hand use (held $woff_fresh_main_before)"
ctl use-item >/dev/null || fail "ctl use-item (fresh offhand differential) failed"
ctl wait 4
woff_fresh_after=$(invisible_lights -15 186 -15 15 216 15)
woff_fresh_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
woff_fresh_main_after=$(ctl inventory | jq -r '.held.item // "none"')
echo "  differential after the fresh off-hand pearl: pearl-cube lights $woff_fresh_before -> $woff_fresh_after; offhand pearl damage $woff_fresh_dmg_before -> $woff_fresh_dmg_after; main hand held $woff_fresh_main_after"
[ "$woff_fresh_after" -eq 0 ] || fail "the fresh off-hand pearl left $woff_fresh_after lights on the same 3-light fixture (expected 0)"
[ "$woff_fresh_dmg_before" -eq 0 ] || fail "the differential off-hand pearl was not fresh (damage $woff_fresh_dmg_before)"
[ $((woff_fresh_dmg_after - woff_fresh_dmg_before)) -eq 3 ] || fail "the fresh off-hand pearl's damage delta ($woff_fresh_dmg_before -> $woff_fresh_dmg_after) is not exactly 3"
[ "$woff_fresh_main_after" = "none" ] || fail "the main hand changed across the fresh off-hand use (held $woff_fresh_main_after)"
ctl command "gamemode creative @a" >/dev/null

# ---- J14. a spent pearl given directly at damage 1024 removes exactly 0 --------
# The spent stop is unit-tested only (`pearl_removals` at damage 1024,
# `a_spent_pearl...`); J12/J13 exhaust a worn pearl in game but no leg
# fixtures a stack already at the cap. Route verified first in
# `evidence/torchmaster/spent-pearl/grep-verdicts.log`: console give
# `[minecraft:damage=1024]` decodes with no max_damage clamp at the pin
# and parsed inventory reads durability_left 0. Main hand, the J12 rig
# (chosen pre-play): build_room empties the interior (player cell
# asserted not a lantern), two equal snapshots 25 ticks apart prove the
# 3-light fixture stable, and the parsed fixture (damage 1024,
# durability_left 0, held item) must hold before the use or the fixture,
# not the mod, failed. Expected from the pure rule: spent -> charges 0
# -> glue writes nothing back, so exactly 0 removed (3 -> 3), damage
# still 1024, stack still held, still 3 after 25 ticks. Differential
# (chosen, J12 precedent): a fresh pearl on the same re-fixtured cube
# removes all 3 (3 -> 0, damage 0 -> 3).
say "J14. a pearl given at damage 1024 removes no light and stays held"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the spent-pearl leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the spent-pearl fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
spent_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
spent_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $spent_cube_frozen1 -> $spent_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$spent_before" -eq 3 ] || fail "the spent-pearl fixture is not exactly 3 lights in the pearl cube (saw $spent_before)"
[ "$spent_before" -eq "$spent_cube_frozen1" ] || fail "the spent-pearl fixture moved before the use: $spent_cube_frozen1 -> $spent_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1024] 1") || fail "give spent $PEARL failed: $give_reply"
ctl wait 10
echo "  give spent: $give_reply"
echo "  hotbar: $(ctl inventory | jq -c '[.hotbar[]? | select(.item == "'"$PEARL"'")]')"
spent_dmg_before=$(pearl_damage)
spent_left_before=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[]? | select(.item == $i) | (.durability_left // -1)][0] // -1')
spent_max_before=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[]? | select(.item == $i) | (.max_damage // -1)][0] // -1')
echo "  pearl damage before: $spent_dmg_before (expected exactly 1024 = PEARL_DURABILITY; durability_left $spent_left_before, max_damage $spent_max_before)"
[ "$spent_dmg_before" -eq 1024 ] || fail "the spent pearl fixture did not arrive at damage 1024 (saw $spent_dmg_before; clamped, rejected or removed by the give path)"
[ "$spent_left_before" -eq 0 ] || fail "the spent pearl fixture does not read durability_left 0 (saw $spent_left_before)"
[ "$spent_max_before" -eq 1024 ] || fail "the spent pearl fixture does not read max_damage 1024 (saw $spent_max_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the spent frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
spent_held_before=$(ctl state | jq -r '.held.item // "none"')
echo "  held before the use: $spent_held_before (expected $PEARL)"
[ "$spent_held_before" = "$PEARL" ] || fail "the spent pearl is not the held item before the use (held $spent_held_before)"
ctl use-item >/dev/null || fail "ctl use-item (spent) failed"
ctl wait 4
spent_after=$(invisible_lights -15 186 -15 15 216 15)
spent_dmg_after=$(pearl_damage)
spent_left_after=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[]? | select(.item == $i) | (.durability_left // -1)][0] // -1')
spent_held_after=$(ctl state | jq -r '.held.item // "none"')
spent_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after the spent pearl: pearl-cube lights $spent_before -> $spent_after; pearl damage $spent_dmg_before -> $spent_dmg_after (durability_left $spent_left_before -> $spent_left_after); held item $spent_held_after; pearls carried $spent_count_after (charges 0, so the glue writes nothing back and the spent stack stays held)"
if [ "$SELFTEST" = spent-pearl ]; then
    # Inverted on purpose: all 3 fixture lights must be removed, so this
    # run MUST fail. Every earlier phase stays green.
    [ "$spent_after" -eq 0 ] \
        || fail "SELFTEST: expected all 3 fixture lights to be removed, saw $spent_after"
    fail "SELFTEST: the inverted spent-pearl assertion passed (exit 1 is the counterfactual)"
fi
[ "$spent_after" -eq 3 ] || fail "the spent pearl left $spent_after lights (expected exactly 3: zero charges at damage 1024 remove nothing)"
[ "$spent_dmg_after" -eq 1024 ] || fail "the spent pearl's damage moved across the use ($spent_dmg_before -> $spent_dmg_after; expected still 1024)"
[ "$spent_left_after" -eq 0 ] || fail "the spent pearl does not read durability_left 0 after the use (saw $spent_left_after)"
[ "$spent_held_after" = "$PEARL" ] || fail "the spent pearl left the hand across the use (held $spent_held_after; charges 0 must write nothing back)"
[ "$spent_count_after" -eq 1 ] || fail "the spent pearl is not still carried exactly once ($spent_count_after stack(s)/count after the use)"
ctl wait 25
spent_after_wait=$(invisible_lights -15 186 -15 15 216 15)
spent_dmg_wait=$(pearl_damage)
echo "  25 ticks after the spent pearl: pearl-cube lights still $spent_after_wait, pearl damage still $spent_dmg_wait (no lantern rewrites the fixture)"
[ "$spent_after_wait" -eq 3 ] || fail "the count moved after the spent pearl use ($spent_after -> $spent_after_wait; expected still 3)"
[ "$spent_dmg_wait" -eq 1024 ] || fail "the spent pearl's damage moved after the use ($spent_dmg_after -> $spent_dmg_wait; expected still 1024)"
# Differential (chosen, J12 precedent): a fresh pearl on the same
# 3-light fixture removes all 3. Re-fixture all three cells
# (idempotent: the spent pearl removed none), then the F fresh rig.
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
spent_fresh_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  differential fixture restored: pearl-cube lights $spent_fresh_before (expected exactly 3)"
[ "$spent_fresh_before" -eq 3 ] || fail "the spent-pearl differential fixture is not exactly 3 lights (saw $spent_fresh_before)"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
give_reply=$(ctl give "$PEARL" 1) || fail "give fresh $PEARL failed: $give_reply"
ctl wait 10
echo "  give fresh: $give_reply"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the fresh frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
spent_fresh_dmg_before=$(pearl_damage)
ctl use-item >/dev/null || fail "ctl use-item (fresh differential) failed"
ctl wait 4
spent_fresh_after=$(invisible_lights -15 186 -15 15 216 15)
spent_fresh_dmg_after=$(pearl_damage)
echo "  differential after the fresh pearl: pearl-cube lights $spent_fresh_before -> $spent_fresh_after; pearl damage $spent_fresh_dmg_before -> $spent_fresh_dmg_after"
[ "$spent_fresh_after" -eq 0 ] || fail "the fresh pearl left $spent_fresh_after lights on the same 3-light fixture (expected 0)"
[ "$spent_fresh_dmg_before" -eq 0 ] || fail "the differential pearl was not fresh (damage $spent_fresh_dmg_before)"
[ $((spent_fresh_dmg_after - spent_fresh_dmg_before)) -eq 3 ] || fail "the fresh pearl's damage delta ($spent_fresh_dmg_before -> $spent_fresh_dmg_after) is not exactly 3"
ctl command "gamemode creative @a" >/dev/null

# ---- J15. an over-cap pearl given directly at damage 1030 removes exactly 0 --------
# The over-cap stop is unit-tested only (`pearl_removals` past the cap,
# `a_pearl_over_its_cap...`); J14 fixtures a stack at the cap but no leg
# fixtures a stack already past it. Route verified first in
# `evidence/torchmaster/overcap-pearl/grep-verdicts.log`: console give
# `[minecraft:damage=1030]` decodes with only a non-negative floor at the
# pin and parsed inventory reports the raw damage with durability_left
# saturating at 0. Main hand, the J14 rig (chosen pre-play): build_room
# empties the interior (player cell asserted not a lantern), two equal
# snapshots 25 ticks apart prove the 3-light fixture stable, and the
# parsed fixture (damage 1030, durability_left 0, max_damage 1024, held
# item) must hold before the use or the fixture, not the mod, failed.
# Expected from the pure rule: spent (damage >= max) -> charges 0 -> the
# glue writes nothing back, so exactly 0 removed (3 -> 3), damage still
# 1030 (not clamped on the use), stack still held, still 3 after 25
# ticks. Differential (chosen, J14 precedent): a fresh pearl on the same
# re-fixtured cube removes all 3 (3 -> 0, damage 0 -> 3).
say "J15. a pearl given at damage 1030 removes no light and stays held"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the over-cap leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the over-cap fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
overcap_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
overcap_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $overcap_cube_frozen1 -> $overcap_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$overcap_before" -eq 3 ] || fail "the over-cap fixture is not exactly 3 lights in the pearl cube (saw $overcap_before)"
[ "$overcap_before" -eq "$overcap_cube_frozen1" ] || fail "the over-cap fixture moved before the use: $overcap_cube_frozen1 -> $overcap_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1030] 1") || fail "give over-cap $PEARL failed: $give_reply"
ctl wait 10
echo "  give over-cap: $give_reply"
echo "  hotbar: $(ctl inventory | jq -c '[.hotbar[]? | select(.item == "'"$PEARL"'")]')"
overcap_dmg_before=$(pearl_damage)
overcap_left_before=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[]? | select(.item == $i) | (.durability_left // -1)][0] // -1')
overcap_max_before=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[]? | select(.item == $i) | (.max_damage // -1)][0] // -1')
echo "  pearl damage before: $overcap_dmg_before (expected exactly 1030 > cap 1024; durability_left $overcap_left_before, max_damage $overcap_max_before)"
[ "$overcap_dmg_before" -eq 1030 ] || fail "the over-cap pearl fixture did not arrive at damage 1030 (saw $overcap_dmg_before; clamped, rejected or removed by the give path — blocked(give-damage-clamp>1024))"
[ "$overcap_left_before" -eq 0 ] || fail "the over-cap pearl fixture does not read durability_left 0 (saw $overcap_left_before)"
[ "$overcap_max_before" -eq 1024 ] || fail "the over-cap pearl fixture does not read max_damage 1024 (saw $overcap_max_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the over-cap frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
overcap_held_before=$(ctl state | jq -r '.held.item // "none"')
echo "  held before the use: $overcap_held_before (expected $PEARL)"
[ "$overcap_held_before" = "$PEARL" ] || fail "the over-cap pearl is not the held item before the use (held $overcap_held_before)"
ctl use-item >/dev/null || fail "ctl use-item (over-cap) failed"
ctl wait 4
overcap_after=$(invisible_lights -15 186 -15 15 216 15)
overcap_dmg_after=$(pearl_damage)
overcap_left_after=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[]? | select(.item == $i) | (.durability_left // -1)][0] // -1')
overcap_held_after=$(ctl state | jq -r '.held.item // "none"')
overcap_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after the over-cap pearl: pearl-cube lights $overcap_before -> $overcap_after; pearl damage $overcap_dmg_before -> $overcap_dmg_after (durability_left $overcap_left_before -> $overcap_left_after); held item $overcap_held_after; pearls carried $overcap_count_after (charges 0, so the glue writes nothing back and the over-cap stack stays held)"
if [ "$SELFTEST" = overcap-pearl ]; then
    # Inverted on purpose: all 3 fixture lights must be removed, so this
    # run MUST fail. Every earlier phase stays green.
    [ "$overcap_after" -eq 0 ] \
        || fail "SELFTEST: expected all 3 fixture lights to be removed, saw $overcap_after"
    fail "SELFTEST: the inverted over-cap assertion passed (exit 1 is the counterfactual)"
fi
[ "$overcap_after" -eq 3 ] || fail "the over-cap pearl left $overcap_after lights (expected exactly 3: zero charges past the cap remove nothing)"
[ "$overcap_dmg_after" -eq 1030 ] || fail "the over-cap pearl's damage moved across the use ($overcap_dmg_before -> $overcap_dmg_after; expected still 1030, not clamped on the use)"
[ "$overcap_left_after" -eq 0 ] || fail "the over-cap pearl does not read durability_left 0 after the use (saw $overcap_left_after)"
[ "$overcap_held_after" = "$PEARL" ] || fail "the over-cap pearl left the hand across the use (held $overcap_held_after; charges 0 must write nothing back)"
[ "$overcap_count_after" -eq 1 ] || fail "the over-cap pearl is not still carried exactly once ($overcap_count_after stack(s)/count after the use)"
ctl wait 25
overcap_after_wait=$(invisible_lights -15 186 -15 15 216 15)
overcap_dmg_wait=$(pearl_damage)
echo "  25 ticks after the over-cap pearl: pearl-cube lights still $overcap_after_wait, pearl damage still $overcap_dmg_wait (no lantern rewrites the fixture)"
[ "$overcap_after_wait" -eq 3 ] || fail "the count moved after the over-cap pearl use ($overcap_after -> $overcap_after_wait; expected still 3)"
[ "$overcap_dmg_wait" -eq 1030 ] || fail "the over-cap pearl's damage moved after the use ($overcap_dmg_after -> $overcap_dmg_wait; expected still 1030)"
# Differential (chosen, J14 precedent): a fresh pearl on the same
# 3-light fixture removes all 3. Re-fixture all three cells
# (idempotent: the over-cap pearl removed none), then the F fresh rig.
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
overcap_fresh_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  differential fixture restored: pearl-cube lights $overcap_fresh_before (expected exactly 3)"
[ "$overcap_fresh_before" -eq 3 ] || fail "the over-cap differential fixture is not exactly 3 lights (saw $overcap_fresh_before)"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
give_reply=$(ctl give "$PEARL" 1) || fail "give fresh $PEARL failed: $give_reply"
ctl wait 10
echo "  give fresh: $give_reply"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the fresh frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
overcap_fresh_dmg_before=$(pearl_damage)
ctl use-item >/dev/null || fail "ctl use-item (fresh differential) failed"
ctl wait 4
overcap_fresh_after=$(invisible_lights -15 186 -15 15 216 15)
overcap_fresh_dmg_after=$(pearl_damage)
echo "  differential after the fresh pearl: pearl-cube lights $overcap_fresh_before -> $overcap_fresh_after; pearl damage $overcap_fresh_dmg_before -> $overcap_fresh_dmg_after"
[ "$overcap_fresh_after" -eq 0 ] || fail "the fresh pearl left $overcap_fresh_after lights on the same 3-light fixture (expected 0)"
[ "$overcap_fresh_dmg_before" -eq 0 ] || fail "the differential pearl was not fresh (damage $overcap_fresh_dmg_before)"
[ $((overcap_fresh_dmg_after - overcap_fresh_dmg_before)) -eq 3 ] || fail "the fresh pearl's damage delta ($overcap_fresh_dmg_before -> $overcap_fresh_dmg_after) is not exactly 3"
ctl command "gamemode creative @a" >/dev/null

# ---- J16. an over-cap pearl in the off hand at damage 1030 removes exactly 0 --------
# J13 proves the worn off-hand write (damage 1023) and J15 the over-cap
# main-hand stop (1030), but no leg combines them. Route verified first in
# `evidence/torchmaster/overcap-offhand/grep-verdicts.log` (re-derived for
# the item-replace route, not copied from J13/J15): console `item replace
# ... weapon.offhand with ...[minecraft:damage=1030]` builds its stack
# through command_item_stack (the give decode: floor only, no clamp),
# Slot::Offhand is accepted and stored verbatim, and parsed inventory at
# slot 504 reports the raw damage with durability_left saturating at 0.
# The J13 rig (chosen pre-play): build_room empties the interior (player
# cell asserted not a lantern), two equal snapshots 25 ticks apart prove
# the 3-light fixture stable, the main hand is empty and asserted so the
# click falls through to the off hand, and the parsed fixture (offhand
# item, damage 1030, durability_left 0, max_damage 1024, main held none)
# must hold before the use or the fixture, not the mod, failed.
# Expected from the pure rule: spent (damage >= max) -> charges 0 -> the
# glue's wear write (incl. its Hand::Off branch) is skipped, so exactly
# 0 removed (3 -> 3), offhand damage still 1030 (not clamped on the use),
# stack still in the off hand, main hand still none, still 3 after 25
# ticks. Differential (chosen, J13 precedent): a fresh pearl in the off
# hand on the same re-fixtured cube removes all 3 (3 -> 0, offhand
# damage 0 -> 3, main hand still none).
say "J16. a pearl at damage 1030 in the off hand removes no light and stays in the off hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the over-cap offhand leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the over-cap offhand fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
overoff_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
overoff_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $overoff_cube_frozen1 -> $overoff_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$overoff_before" -eq 3 ] || fail "the over-cap offhand fixture is not exactly 3 lights in the pearl cube (saw $overoff_before)"
[ "$overoff_before" -eq "$overoff_cube_frozen1" ] || fail "the over-cap offhand fixture moved before the use: $overoff_cube_frozen1 -> $overoff_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1030] 1") || fail "item replace over-cap $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace over-cap offhand: $replace_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
overoff_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
overoff_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
overoff_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
overoff_main_before=$(ctl inventory | jq -r '.held.item // "none"')
echo "  offhand pearl damage before: $overoff_dmg_before (expected exactly 1030 > cap 1024; durability_left $overoff_left_before, max_damage $overoff_max_before); main hand held: $overoff_main_before (expected none)"
[ "$overoff_dmg_before" -eq 1030 ] || fail "the over-cap off-hand pearl fixture did not arrive at damage 1030 at slot 504 (saw $overoff_dmg_before; clamped, rejected or removed by the item-replace path — blocked(item-replace-damage-clamp>1024))"
[ "$overoff_left_before" -eq 0 ] || fail "the over-cap off-hand pearl fixture does not read durability_left 0 (saw $overoff_left_before)"
[ "$overoff_max_before" -eq 1024 ] || fail "the over-cap off-hand pearl fixture does not read max_damage 1024 (saw $overoff_max_before)"
[ "$(ctl inventory | jq -r '.offhand.item // "none"')" = "$PEARL" ] || fail "the over-cap pearl is not in the off hand after item replace ($(ctl inventory | jq -c '.offhand'))"
[ "$overoff_main_before" = "none" ] || fail "the main hand is not empty before the off-hand use (held $overoff_main_before), so the fallthrough is not the empty-main route"
ctl use-item >/dev/null || fail "ctl use-item (over-cap offhand) failed"
ctl wait 4
overoff_after=$(invisible_lights -15 186 -15 15 216 15)
overoff_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
overoff_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
overoff_offhand_after=$(ctl inventory | jq -r '.offhand.item // "none"')
overoff_main_after=$(ctl inventory | jq -r '.held.item // "none"')
overoff_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after the over-cap off-hand pearl: pearl-cube lights $overoff_before -> $overoff_after; offhand pearl damage $overoff_dmg_before -> $overoff_dmg_after (durability_left $overoff_left_before -> $overoff_left_after); offhand item $overoff_offhand_after; pearls carried $overoff_count_after; main hand held $overoff_main_after (charges 0, so the glue writes nothing back and the over-cap stack stays in the off hand)"
if [ "$SELFTEST" = overcap-pearl-offhand ]; then
    # Inverted on purpose: all 3 fixture lights must be removed, so this
    # run MUST fail. Every earlier phase stays green.
    [ "$overoff_after" -eq 0 ] \
        || fail "SELFTEST: expected all 3 fixture lights to be removed, saw $overoff_after"
    fail "SELFTEST: the inverted over-cap offhand assertion passed (exit 1 is the counterfactual)"
fi
[ "$overoff_after" -eq 3 ] || fail "the over-cap off-hand pearl left $overoff_after lights (expected exactly 3: zero charges past the cap remove nothing)"
[ "$overoff_dmg_after" -eq 1030 ] || fail "the over-cap off-hand pearl's damage moved across the use ($overoff_dmg_before -> $overoff_dmg_after; expected still 1030, not clamped on the use)"
[ "$overoff_left_after" -eq 0 ] || fail "the over-cap off-hand pearl does not read durability_left 0 after the use (saw $overoff_left_after)"
[ "$overoff_offhand_after" = "$PEARL" ] || fail "the over-cap pearl left the off hand across the use (offhand $overoff_offhand_after; charges 0 must write nothing back)"
[ "$overoff_count_after" -eq 1 ] || fail "the over-cap off-hand pearl is not still carried exactly once ($overoff_count_after stack(s)/count after the use)"
[ "$overoff_main_after" = "none" ] || fail "the main hand is not empty after the over-cap off-hand use (held $overoff_main_after)"
ctl wait 25
overoff_after_wait=$(invisible_lights -15 186 -15 15 216 15)
overoff_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
echo "  25 ticks after the over-cap off-hand pearl: pearl-cube lights still $overoff_after_wait, offhand pearl damage still $overoff_dmg_wait (no lantern rewrites the fixture)"
[ "$overoff_after_wait" -eq 3 ] || fail "the count moved after the over-cap off-hand pearl use ($overoff_after -> $overoff_after_wait; expected still 3)"
[ "$overoff_dmg_wait" -eq 1030 ] || fail "the over-cap off-hand pearl's damage moved after the use ($overoff_dmg_after -> $overoff_dmg_wait; expected still 1030)"
# Differential (chosen, J13 precedent): a fresh pearl in the off hand on
# the same 3-light fixture removes all 3, spending 3 charges into the
# off hand. Re-fixture all three cells (idempotent: the over-cap pearl
# removed none), then the J13 fresh off-hand rig.
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
overoff_fresh_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  differential fixture restored: pearl-cube lights $overoff_fresh_before (expected exactly 3)"
[ "$overoff_fresh_before" -eq 3 ] || fail "the over-cap offhand differential fixture is not exactly 3 lights (saw $overoff_fresh_before)"
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL 1") || fail "item replace fresh $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace fresh offhand: $replace_reply"
overoff_fresh_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
overoff_fresh_main_before=$(ctl inventory | jq -r '.held.item // "none"')
echo "  offhand before the fresh differential: $(ctl inventory | jq -c '.offhand'); main hand held: $overoff_fresh_main_before (expected none)"
[ "$(ctl inventory | jq -r '.offhand.item // "none"')" = "$PEARL" ] || fail "the fresh pearl is not in the off hand for the differential"
[ "$overoff_fresh_main_before" = "none" ] || fail "the main hand is not empty before the fresh off-hand use (held $overoff_fresh_main_before)"
ctl use-item >/dev/null || fail "ctl use-item (fresh offhand differential) failed"
ctl wait 4
overoff_fresh_after=$(invisible_lights -15 186 -15 15 216 15)
overoff_fresh_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
overoff_fresh_main_after=$(ctl inventory | jq -r '.held.item // "none"')
echo "  differential after the fresh off-hand pearl: pearl-cube lights $overoff_fresh_before -> $overoff_fresh_after; offhand pearl damage $overoff_fresh_dmg_before -> $overoff_fresh_dmg_after; main hand held $overoff_fresh_main_after"
[ "$overoff_fresh_after" -eq 0 ] || fail "the fresh off-hand pearl left $overoff_fresh_after lights on the same 3-light fixture (expected 0)"
[ "$overoff_fresh_dmg_before" -eq 0 ] || fail "the differential off-hand pearl was not fresh (damage $overoff_fresh_dmg_before)"
[ $((overoff_fresh_dmg_after - overoff_fresh_dmg_before)) -eq 3 ] || fail "the fresh off-hand pearl's damage delta ($overoff_fresh_dmg_before -> $overoff_fresh_dmg_after) is not exactly 3"
[ "$overoff_fresh_main_after" = "none" ] || fail "the main hand changed across the fresh off-hand use (held $overoff_fresh_main_after)"
ctl command "gamemode creative @a" >/dev/null

# ---- J17. a spent pearl in the off hand at damage 1024 (the cap) removes exactly 0 --------
# J13 proves the worn off-hand write (damage 1023), J16 the over-cap
# off-hand stop (1030) and J14 the at-cap main-hand stop (1024), but no
# leg combines the at-cap value with the off hand. Route verified first in
# `evidence/torchmaster/spent-offhand/grep-verdicts.log` (re-derived for
# the item-replace route at exactly 1024, not copied from J13/J14/J16):
# console `item replace ... weapon.offhand with ...[minecraft:damage=1024]`
# builds its stack
# through command_item_stack (the give decode: floor only, no clamp),
# Slot::Offhand is accepted and stored verbatim, and parsed inventory at
# slot 504 reports the raw damage with durability_left saturating at 0.
# The J13 rig (chosen pre-play): build_room empties the interior (player
# cell asserted not a lantern), two equal snapshots 25 ticks apart prove
# the 3-light fixture stable, the main hand is empty and asserted so the
# click falls through to the off hand, and the parsed fixture (offhand
# item, damage 1024, durability_left 0, max_damage 1024, main held none)
# must hold before the use or the fixture, not the mod, failed.
# Expected from the pure rule: spent (damage >= max) -> charges 0 -> the
# glue's wear write (incl. its Hand::Off branch) is skipped, so exactly
# 0 removed (3 -> 3), offhand damage still 1024 (unchanged on the use),
# stack still in the off hand, main hand still none, still 3 after 25
# ticks. Differential (chosen, J13 precedent): a fresh pearl in the off
# hand on the same re-fixtured cube removes all 3 (3 -> 0, offhand
# damage 0 -> 3, main hand still none).
say "J17. a pearl at damage 1024 in the off hand removes no light and stays in the off hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the spent offhand leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the spent offhand fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
spentoff_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
spentoff_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $spentoff_cube_frozen1 -> $spentoff_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$spentoff_before" -eq 3 ] || fail "the spent offhand fixture is not exactly 3 lights in the pearl cube (saw $spentoff_before)"
[ "$spentoff_before" -eq "$spentoff_cube_frozen1" ] || fail "the spent offhand fixture moved before the use: $spentoff_cube_frozen1 -> $spentoff_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1024] 1") || fail "item replace spent $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace spent offhand: $replace_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
spentoff_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
spentoff_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
spentoff_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
spentoff_main_before=$(ctl inventory | jq -r '.held.item // "none"')
echo "  offhand pearl damage before: $spentoff_dmg_before (expected exactly 1024 (at the cap); durability_left $spentoff_left_before, max_damage $spentoff_max_before); main hand held: $spentoff_main_before (expected none)"
[ "$spentoff_dmg_before" -eq 1024 ] || fail "the spent off-hand pearl fixture did not arrive at damage 1024 at slot 504 (saw $spentoff_dmg_before; clamped, rejected or removed by the item-replace path — blocked(item-replace-fixture))"
[ "$spentoff_left_before" -eq 0 ] || fail "the spent off-hand pearl fixture does not read durability_left 0 (saw $spentoff_left_before)"
[ "$spentoff_max_before" -eq 1024 ] || fail "the spent off-hand pearl fixture does not read max_damage 1024 (saw $spentoff_max_before)"
[ "$(ctl inventory | jq -r '.offhand.item // "none"')" = "$PEARL" ] || fail "the spent pearl is not in the off hand after item replace ($(ctl inventory | jq -c '.offhand'))"
[ "$spentoff_main_before" = "none" ] || fail "the main hand is not empty before the off-hand use (held $spentoff_main_before), so the fallthrough is not the empty-main route"
ctl use-item >/dev/null || fail "ctl use-item (spent offhand) failed"
ctl wait 4
spentoff_after=$(invisible_lights -15 186 -15 15 216 15)
spentoff_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
spentoff_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
spentoff_offhand_after=$(ctl inventory | jq -r '.offhand.item // "none"')
spentoff_main_after=$(ctl inventory | jq -r '.held.item // "none"')
spentoff_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after the spent off-hand pearl: pearl-cube lights $spentoff_before -> $spentoff_after; offhand pearl damage $spentoff_dmg_before -> $spentoff_dmg_after (durability_left $spentoff_left_before -> $spentoff_left_after); offhand item $spentoff_offhand_after; pearls carried $spentoff_count_after; main hand held $spentoff_main_after (charges 0, so the glue writes nothing back and the spent stack stays in the off hand)"
if [ "$SELFTEST" = spent-pearl-offhand ]; then
    # Inverted on purpose: all 3 fixture lights must be removed, so this
    # run MUST fail. Every earlier phase stays green.
    [ "$spentoff_after" -eq 0 ] \
        || fail "SELFTEST: expected all 3 fixture lights to be removed, saw $spentoff_after"
    fail "SELFTEST: the inverted spent offhand assertion passed (exit 1 is the counterfactual)"
fi
[ "$spentoff_after" -eq 3 ] || fail "the spent off-hand pearl left $spentoff_after lights (expected exactly 3: zero charges at the cap remove nothing)"
[ "$spentoff_dmg_after" -eq 1024 ] || fail "the spent off-hand pearl's damage moved across the use ($spentoff_dmg_before -> $spentoff_dmg_after; expected still 1024, not clamped on the use)"
[ "$spentoff_left_after" -eq 0 ] || fail "the spent off-hand pearl does not read durability_left 0 after the use (saw $spentoff_left_after)"
[ "$spentoff_offhand_after" = "$PEARL" ] || fail "the spent pearl left the off hand across the use (offhand $spentoff_offhand_after; charges 0 must write nothing back)"
[ "$spentoff_count_after" -eq 1 ] || fail "the spent off-hand pearl is not still carried exactly once ($spentoff_count_after stack(s)/count after the use)"
[ "$spentoff_main_after" = "none" ] || fail "the main hand is not empty after the spent off-hand use (held $spentoff_main_after)"
ctl wait 25
spentoff_after_wait=$(invisible_lights -15 186 -15 15 216 15)
spentoff_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
echo "  25 ticks after the spent off-hand pearl: pearl-cube lights still $spentoff_after_wait, offhand pearl damage still $spentoff_dmg_wait (no lantern rewrites the fixture)"
[ "$spentoff_after_wait" -eq 3 ] || fail "the count moved after the spent off-hand pearl use ($spentoff_after -> $spentoff_after_wait; expected still 3)"
[ "$spentoff_dmg_wait" -eq 1024 ] || fail "the spent off-hand pearl's damage moved after the use ($spentoff_dmg_after -> $spentoff_dmg_wait; expected still 1024)"
# Differential (chosen, J13 precedent): a fresh pearl in the off hand on
# the same 3-light fixture removes all 3, spending 3 charges into the
# off hand. Re-fixture all three cells (idempotent: the spent pearl
# removed none), then the J13 fresh off-hand rig.
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
spentoff_fresh_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  differential fixture restored: pearl-cube lights $spentoff_fresh_before (expected exactly 3)"
[ "$spentoff_fresh_before" -eq 3 ] || fail "the spent offhand differential fixture is not exactly 3 lights (saw $spentoff_fresh_before)"
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL 1") || fail "item replace fresh $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace fresh offhand: $replace_reply"
spentoff_fresh_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
spentoff_fresh_main_before=$(ctl inventory | jq -r '.held.item // "none"')
echo "  offhand before the fresh differential: $(ctl inventory | jq -c '.offhand'); main hand held: $spentoff_fresh_main_before (expected none)"
[ "$(ctl inventory | jq -r '.offhand.item // "none"')" = "$PEARL" ] || fail "the fresh pearl is not in the off hand for the differential"
[ "$spentoff_fresh_main_before" = "none" ] || fail "the main hand is not empty before the fresh off-hand use (held $spentoff_fresh_main_before)"
ctl use-item >/dev/null || fail "ctl use-item (fresh offhand differential) failed"
ctl wait 4
spentoff_fresh_after=$(invisible_lights -15 186 -15 15 216 15)
spentoff_fresh_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
spentoff_fresh_main_after=$(ctl inventory | jq -r '.held.item // "none"')
echo "  differential after the fresh off-hand pearl: pearl-cube lights $spentoff_fresh_before -> $spentoff_fresh_after; offhand pearl damage $spentoff_fresh_dmg_before -> $spentoff_fresh_dmg_after; main hand held $spentoff_fresh_main_after"
[ "$spentoff_fresh_after" -eq 0 ] || fail "the fresh off-hand pearl left $spentoff_fresh_after lights on the same 3-light fixture (expected 0)"
[ "$spentoff_fresh_dmg_before" -eq 0 ] || fail "the differential off-hand pearl was not fresh (damage $spentoff_fresh_dmg_before)"
[ $((spentoff_fresh_dmg_after - spentoff_fresh_dmg_before)) -eq 3 ] || fail "the fresh off-hand pearl's damage delta ($spentoff_fresh_dmg_before -> $spentoff_fresh_dmg_after) is not exactly 3"
[ "$spentoff_fresh_main_after" = "none" ] || fail "the main hand changed across the fresh off-hand use (held $spentoff_fresh_main_after)"
ctl command "gamemode creative @a" >/dev/null

# ---- J18. pearls in both hands: one click consumed by the main hand only ----
say "J18. both hands: fresh main pearl (0) + spent offhand pearl (1024@504), one click consumed by main only"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
both_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
both_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $both_cube_frozen1 -> $both_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$both_before" -eq 3 ] || fail "the both-hands fixture is not exactly 3 lights in the pearl cube (saw $both_before)"
[ "$both_before" -eq "$both_cube_frozen1" ] || fail "the both-hands fixture moved before the use: $both_cube_frozen1 -> $both_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1024] 1") || fail "item replace spent $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace spent offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL 1") || fail "give fresh main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give fresh main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
both_main_dmg_before=$(pearl_damage)
both_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
both_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
both_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
both_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
both_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
both_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  both hands before the click: main held $both_main_held_before damage $both_main_dmg_before (expected $PEARL 0); offhand $both_off_item_before damage $both_off_dmg_before (expected 1024, durability_left $both_off_left_before, max_damage $both_off_max_before); pearls carried $both_count_before (expected 2)"
[ "$both_main_held_before" = "$PEARL" ] || fail "the fresh pearl is not the held main-hand item before the click (held $both_main_held_before; both-hands fixture did not arrive)"
[ "$both_main_dmg_before" -eq 0 ] || fail "the fresh main-hand pearl fixture did not arrive at damage 0 (saw $both_main_dmg_before)"
[ "$both_off_item_before" = "$PEARL" ] || fail "the spent pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand'))"
[ "$both_off_dmg_before" -eq 1024 ] || fail "the spent off-hand pearl fixture did not arrive at damage 1024 at slot 504 (saw $both_off_dmg_before)"
[ "$both_off_left_before" -eq 0 ] || fail "the spent off-hand pearl fixture does not read durability_left 0 (saw $both_off_left_before)"
[ "$both_off_max_before" -eq 1024 ] || fail "the spent off-hand pearl fixture does not read max_damage 1024 (saw $both_off_max_before)"
[ "$both_count_before" -eq 2 ] || fail "both-hands pearls carried is not 2 before the click (saw $both_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the fresh frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
both_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
both_main_dmg_sel=$(pearl_damage)
echo "  after select: main held $both_main_held_sel damage $both_main_dmg_sel (expected $PEARL 0); offhand damage $(ctl inventory | jq -r '.offhand.damage // 0') (expected 1024)"
[ "$both_main_held_sel" = "$PEARL" ] || fail "the fresh pearl is not held after select (held $both_main_held_sel)"
[ "$both_main_dmg_sel" -eq 0 ] || fail "the main-hand pearl damage moved on select ($both_main_dmg_sel; expected 0)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands) failed"
ctl wait 4
both_after=$(invisible_lights -15 186 -15 15 216 15)
both_main_dmg_after=$(pearl_damage)
both_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
both_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
both_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
both_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
both_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with both hands: pearl-cube lights $both_before -> $both_after; main held $both_main_held_after damage $both_main_dmg_before -> $both_main_dmg_after; offhand $both_off_item_after damage $both_off_dmg_before -> $both_off_dmg_after (durability_left $both_off_left_after); pearls carried $both_count_after (expected cube 0, main 0 -> 3, offhand still 1024 held)"
if [ "$SELFTEST" = both-hands-pearl ]; then
    # Inverted on purpose: the off-hand spent pearl must be untouched
    # (still 1024 and still held), so expecting it touched MUST fail.
    [ "$both_off_dmg_after" -ne 1024 ] || [ "$both_off_item_after" != "$PEARL" ] \
        || fail "SELFTEST: expected the spent off-hand pearl to be touched (damage != 1024 or not still held), saw damage $both_off_dmg_after still offhand $both_off_item_after (cube $both_before -> $both_after, main damage $both_main_dmg_before -> $both_main_dmg_after)"
    fail "SELFTEST: the inverted both-hands-pearl assertion passed (exit 1 is the counterfactual)"
fi
[ "$both_after" -eq 0 ] || fail "one click with both hands left $both_after lights (expected 0: the fresh main-hand pearl removes all 3)"
[ "$both_main_dmg_after" -eq 3 ] || fail "the main-hand pearl damage is not 3 after the click (saw $both_main_dmg_before -> $both_main_dmg_after; expected 0 -> 3)"
[ "$both_main_held_after" = "$PEARL" ] || fail "the main-hand pearl left the main hand across the click (held $both_main_held_after)"
[ "$both_off_dmg_after" -eq 1024 ] || fail "the off-hand spent pearl's damage moved across the main-hand click ($both_off_dmg_before -> $both_off_dmg_after; expected still 1024 untouched)"
[ "$both_off_left_after" -eq 0 ] || fail "the off-hand spent pearl does not read durability_left 0 after the click (saw $both_off_left_after)"
[ "$both_off_item_after" = "$PEARL" ] || fail "the off-hand spent pearl left the off hand across the main-hand click (offhand $both_off_item_after; expected still held)"
[ "$both_count_after" -eq 2 ] || fail "pearls carried is not 2 after the click (saw $both_count_after; expected both stacks still held)"
ctl wait 25
both_after_wait=$(invisible_lights -15 186 -15 15 216 15)
both_main_dmg_wait=$(pearl_damage)
both_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
echo "  25 ticks after: cube $both_after_wait, main damage $both_main_dmg_wait, offhand damage $both_off_dmg_wait (no lantern rewrites)"
[ "$both_after_wait" -eq 0 ] || fail "the count moved after the both-hands click ($both_after -> $both_after_wait; expected still 0)"
[ "$both_main_dmg_wait" -eq 3 ] || fail "main damage moved after the click ($both_main_dmg_after -> $both_main_dmg_wait; expected still 3)"
[ "$both_off_dmg_wait" -eq 1024 ] || fail "offhand damage moved after the click ($both_off_dmg_after -> $both_off_dmg_wait; expected still 1024)"
ctl command "gamemode creative @a" >/dev/null

# ---- J19. pearls in both hands, damage swapped: spent main + fresh off hand ----
say "J19. both hands swapped: spent main pearl (1024) + fresh offhand pearl (0@504), measured fall-through to the fresh off hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-spent-main leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-spent-main fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
sbm_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
sbm_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $sbm_cube_frozen1 -> $sbm_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$sbm_before" -eq 3 ] || fail "the both-hands-spent-main fixture is not exactly 3 lights in the pearl cube (saw $sbm_before)"
[ "$sbm_before" -eq "$sbm_cube_frozen1" ] || fail "the both-hands-spent-main fixture moved before the use: $sbm_cube_frozen1 -> $sbm_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
# damage=0 is explicit but measured stripped by the pin's decode (attempt
# logs): a fresh stack carries no damage component, so parsed inventory
# reports damage absent (-> 0) and no durability_left/max_damage fields at
# all (the damageable gate). Freshness is asserted as parsed damage 0 at
# slot 504, the J18 main-hand convention — not as a durability_left read
# no fresh stack can produce.
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=0] 1") || fail "item replace fresh $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace fresh offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1024] 1") || fail "give spent main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give spent main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
sbm_main_dmg_before=$(pearl_damage)
sbm_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
sbm_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
sbm_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
sbm_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
sbm_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
sbm_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
sbm_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
sbm_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
sbm_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  both hands before the click: main held $sbm_main_held_before damage $sbm_main_dmg_before (expected $PEARL 1024, durability_left $sbm_main_left_before, max_damage $sbm_main_max_before); offhand $sbm_off_item_before damage $sbm_off_dmg_before slot $sbm_off_slot_before (expected $PEARL 0@504 fresh, parsed durability_left/max_damage $sbm_off_left_before/$sbm_off_max_before absent for a componentless fresh stack); pearls carried $sbm_count_before (expected 2); cube $sbm_before (expected 3)"
[ "$sbm_main_held_before" = "$PEARL" ] || fail "the spent pearl is not the held main-hand item before the click (held $sbm_main_held_before; both-hands-spent-main fixture did not arrive)"
[ "$sbm_main_dmg_before" -eq 1024 ] || fail "the spent main-hand pearl fixture did not arrive at damage 1024 (saw $sbm_main_dmg_before)"
[ "$sbm_main_left_before" -eq 0 ] || fail "the spent main-hand pearl fixture does not read durability_left 0 (saw $sbm_main_left_before)"
[ "$sbm_main_max_before" -eq 1024 ] || fail "the spent main-hand pearl fixture does not read max_damage 1024 (saw $sbm_main_max_before)"
[ "$sbm_off_item_before" = "$PEARL" ] || fail "the fresh pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand'))"
[ "$sbm_off_dmg_before" -eq 0 ] || fail "the fresh off-hand pearl fixture did not arrive at damage 0 at slot 504 (saw $sbm_off_dmg_before)"
# No durability_left/max_damage assertion for the fresh stack: measured
# absent above (no damage component on a fresh stack).
[ "$sbm_off_slot_before" -eq 504 ] || fail "the fresh off-hand pearl is not at slot 504 before the click (saw slot $sbm_off_slot_before)"
[ "$sbm_count_before" -eq 2 ] || fail "both-hands-spent-main pearls carried is not 2 before the click (saw $sbm_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the spent frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
sbm_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
sbm_main_dmg_sel=$(pearl_damage)
sbm_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
sbm_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
sbm_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
echo "  after select: main held $sbm_main_held_sel damage $sbm_main_dmg_sel (expected $PEARL 1024, durability_left $sbm_main_left_sel); offhand $sbm_off_item_sel damage $sbm_off_dmg_sel (expected $PEARL 0)"
[ "$sbm_main_held_sel" = "$PEARL" ] || fail "the spent pearl is not held after select (held $sbm_main_held_sel)"
[ "$sbm_main_dmg_sel" -eq 1024 ] || fail "the main-hand spent pearl damage moved on select ($sbm_main_dmg_sel; expected 1024)"
[ "$sbm_main_left_sel" -eq 0 ] || fail "the main-hand spent pearl durability_left moved on select ($sbm_main_left_sel; expected 0)"
[ "$sbm_off_item_sel" = "$PEARL" ] || fail "the fresh pearl is not in the off hand after select (offhand $sbm_off_item_sel)"
[ "$sbm_off_dmg_sel" -eq 0 ] || fail "the off-hand fresh pearl damage moved on select ($sbm_off_dmg_sel; expected 0)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-spent-main) failed"
ctl wait 4
sbm_after=$(invisible_lights -15 186 -15 15 216 15)
sbm_main_dmg_after=$(pearl_damage)
sbm_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
sbm_main_left_after=$(ctl inventory | jq -r '.held.durability_left // -1')
sbm_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
sbm_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
sbm_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
sbm_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
sbm_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with both hands swapped: pearl-cube lights $sbm_before -> $sbm_after; main held $sbm_main_held_after damage $sbm_main_dmg_before -> $sbm_main_dmg_after (durability_left $sbm_main_left_after); offhand $sbm_off_item_after damage $sbm_off_dmg_before -> $sbm_off_dmg_after (durability_left $sbm_off_left_after, max_damage $sbm_off_max_after once worn); pearls carried $sbm_count_after (expected measured fall-through: cube 0, main still 1024 held, offhand 0 -> 3 still held)"
if [ "$SELFTEST" = both-hands-spent-main ]; then
    # Inverted on purpose: measured behaviour is fall-through (the fresh
    # off-hand pearl acts, 0 -> 3), so expecting it untouched MUST fail.
    [ "$sbm_off_dmg_after" -eq 0 ] || [ "$sbm_off_item_after" != "$PEARL" ] \
        || fail "SELFTEST: expected the fresh off-hand pearl untouched (damage 0 still held, no fall-through), saw damage $sbm_off_dmg_after still offhand $sbm_off_item_after (cube $sbm_before -> $sbm_after, main damage $sbm_main_dmg_before -> $sbm_main_dmg_after)"
    fail "SELFTEST: the inverted both-hands-spent-main assertion passed (exit 1 is the counterfactual)"
fi
[ "$sbm_after" -eq 0 ] || fail "one click with both hands swapped left $sbm_after lights (expected 0: measured fall-through — spent main removes 0, fresh off hand removes all 3)"
[ "$sbm_main_dmg_after" -eq 1024 ] || fail "the main-hand spent pearl damage moved across the click ($sbm_main_dmg_before -> $sbm_main_dmg_after; expected still 1024)"
[ "$sbm_main_held_after" = "$PEARL" ] || fail "the main-hand spent pearl left the main hand across the click (held $sbm_main_held_after)"
[ "$sbm_main_left_after" -eq 0 ] || fail "the main-hand spent pearl does not read durability_left 0 after the click (saw $sbm_main_left_after)"
[ "$sbm_off_dmg_after" -eq 3 ] || fail "the off-hand fresh pearl did not act across the spent-main click ($sbm_off_dmg_before -> $sbm_off_dmg_after; expected 0 -> 3 fall-through)"
[ "$sbm_off_left_after" -eq 1021 ] || fail "the worn off-hand pearl does not read durability_left 1021 after acting (saw $sbm_off_left_after)"
[ "$sbm_off_max_after" -eq 1024 ] || fail "the worn off-hand pearl does not read max_damage 1024 after acting (saw $sbm_off_max_after)"
[ "$sbm_off_item_after" = "$PEARL" ] || fail "the off-hand pearl left the off hand across the click (offhand $sbm_off_item_after; expected still held)"
[ "$sbm_count_after" -eq 2 ] || fail "pearls carried is not 2 after the click (saw $sbm_count_after; expected both stacks still held)"
ctl wait 25
sbm_after_wait=$(invisible_lights -15 186 -15 15 216 15)
sbm_main_dmg_wait=$(pearl_damage)
sbm_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
sbm_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $sbm_after_wait, main damage $sbm_main_dmg_wait, offhand damage $sbm_off_dmg_wait, pearls carried $sbm_count_wait (no lantern rewrites)"
[ "$sbm_after_wait" -eq 0 ] || fail "the count moved after the both-hands-spent-main click ($sbm_after -> $sbm_after_wait; expected still 0)"
[ "$sbm_main_dmg_wait" -eq 1024 ] || fail "main damage moved after the click ($sbm_main_dmg_after -> $sbm_main_dmg_wait; expected still 1024)"
[ "$sbm_off_dmg_wait" -eq 3 ] || fail "offhand damage moved after the click ($sbm_off_dmg_after -> $sbm_off_dmg_wait; expected still 3)"
[ "$sbm_count_wait" -eq 2 ] || fail "pearls carried moved after the click ($sbm_count_after -> $sbm_count_wait; expected still 2)"
ctl command "gamemode creative @a" >/dev/null

# ---- J20. both hands, worn main (1023, one charge) + fresh off hand -----
# J19 rig with main damage 1023 instead of 1024. Gate FIRST: parse both
# fixtures pre-click exact (main worn 1023 held durability_left 1,
# offhand fresh 0@504 held, cube 3, carried counts 2) in the log before
# any click, and again after `select`. A fresh stack carries no damage
# component (J19 attempts 1/3), so freshness is parsed damage 0 at slot
# 504 held, with no durability fields expected until worn. Expected
# (J19 Next slice, from the pure rule applied twice): main removes
# exactly 1 and spends (J12), then the off hand removes the remainder
# 2 — cube 3 -> 0, main held none, offhand 0 -> 2 (durability_left
# 1022, max_damage 1024 once worn), pearls carried 1, still 0 after
# 25 ticks. If measurement falsifies this, keep the attempt log, assert
# the measured behaviour exactly, and record the falsification; do not
# change `src/` (a client-consume glue change is an orchestrator
# decision, not this evidence slice).
say "J20. both hands: worn main pearl (1023, one charge) + fresh offhand pearl (0@504), sequential processing"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-worn-main leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-worn-main fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bwm_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bwm_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bwm_cube_frozen1 -> $bwm_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bwm_before" -eq 3 ] || fail "the both-hands-worn-main fixture is not exactly 3 lights in the pearl cube (saw $bwm_before)"
[ "$bwm_before" -eq "$bwm_cube_frozen1" ] || fail "the both-hands-worn-main fixture moved before the use: $bwm_cube_frozen1 -> $bwm_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=0] 1") || fail "item replace fresh $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace fresh offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1023] 1") || fail "give worn main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give worn main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bwm_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
bwm_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bwm_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bwm_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bwm_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bwm_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bwm_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bwm_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bwm_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bwm_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bwm_main_held_before damage $bwm_main_dmg_before (expected $PEARL 1023, durability_left $bwm_main_left_before, max_damage $bwm_main_max_before); offhand $bwm_off_item_before damage $bwm_off_dmg_before slot $bwm_off_slot_before (expected $PEARL 0@504 fresh, parsed durability_left/max_damage $bwm_off_left_before/$bwm_off_max_before absent for a componentless fresh stack); pearls carried $bwm_count_before (expected 2); cube $bwm_before (expected 3)"
[ "$bwm_main_held_before" = "$PEARL" ] || fail "the worn pearl is not the held main-hand item before the click (held $bwm_main_held_before; both-hands-worn-main fixture did not arrive)"
[ "$bwm_main_dmg_before" -eq 1023 ] || fail "the worn main-hand pearl fixture did not arrive at damage 1023 (saw $bwm_main_dmg_before)"
[ "$bwm_main_left_before" -eq 1 ] || fail "the worn main-hand pearl fixture does not read durability_left 1 (saw $bwm_main_left_before)"
[ "$bwm_main_max_before" -eq 1024 ] || fail "the worn main-hand pearl fixture does not read max_damage 1024 (saw $bwm_main_max_before)"
[ "$bwm_off_item_before" = "$PEARL" ] || fail "the fresh pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand'))"
[ "$bwm_off_dmg_before" -eq 0 ] || fail "the fresh off-hand pearl fixture did not arrive at damage 0 at slot 504 (saw $bwm_off_dmg_before)"
[ "$bwm_off_slot_before" -eq 504 ] || fail "the fresh off-hand pearl is not at slot 504 before the click (saw slot $bwm_off_slot_before)"
[ "$bwm_count_before" -eq 2 ] || fail "both-hands-worn-main pearls carried is not 2 before the click (saw $bwm_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the worn frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bwm_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bwm_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
bwm_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bwm_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bwm_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bwm_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE after select: main held $bwm_main_held_sel damage $bwm_main_dmg_sel (expected $PEARL 1023, durability_left $bwm_main_left_sel); offhand $bwm_off_item_sel damage $bwm_off_dmg_sel (expected $PEARL 0); pearls carried $bwm_count_sel (expected 2); cube $(invisible_lights -15 186 -15 15 216 15) (expected 3)"
[ "$bwm_main_held_sel" = "$PEARL" ] || fail "the worn pearl is not held after select (held $bwm_main_held_sel)"
[ "$bwm_main_dmg_sel" -eq 1023 ] || fail "the main-hand worn pearl damage moved on select ($bwm_main_dmg_sel; expected 1023)"
[ "$bwm_main_left_sel" -eq 1 ] || fail "the main-hand worn pearl durability_left moved on select ($bwm_main_left_sel; expected 1)"
[ "$bwm_off_item_sel" = "$PEARL" ] || fail "the fresh pearl is not in the off hand after select (offhand $bwm_off_item_sel)"
[ "$bwm_off_dmg_sel" -eq 0 ] || fail "the off-hand fresh pearl damage moved on select ($bwm_off_dmg_sel; expected 0)"
[ "$bwm_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bwm_count_sel; expected 2)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-worn-main) failed"
ctl wait 4
bwm_after=$(invisible_lights -15 186 -15 15 216 15)
bwm_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bwm_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
bwm_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bwm_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bwm_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bwm_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bwm_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bwm_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with worn main + fresh off hand: pearl-cube lights $bwm_before -> $bwm_after; main held $bwm_main_held_after damage $bwm_main_dmg_before -> $bwm_main_dmg_after; offhand $bwm_off_item_after damage $bwm_off_dmg_before -> $bwm_off_dmg_after (durability_left $bwm_off_left_after, max_damage $bwm_off_max_after once worn, slot $bwm_off_slot_after); pearls carried $bwm_count_after (expected sequential: cube 0, main held none spent/gone, offhand 0 -> 2 still held, carried 1)"
if [ "$SELFTEST" = both-hands-worn-main ]; then
    # Inverted on purpose: expected sequential processing wears the
    # off hand 0 -> 2 for the remainder, so expecting it untouched
    # (damage 0 still held) MUST fail.
    [ "$bwm_off_dmg_after" -eq 0 ] || [ "$bwm_off_item_after" != "$PEARL" ] \
        || fail "SELFTEST: expected the fresh off-hand pearl untouched (damage 0 still held, no remainder), saw damage $bwm_off_dmg_after still offhand $bwm_off_item_after (cube $bwm_before -> $bwm_after, main held $bwm_main_held_after)"
    fail "SELFTEST: the inverted both-hands-worn-main assertion passed (exit 1 is the counterfactual)"
fi
[ "$bwm_after" -eq 0 ] || fail "one click with worn main + fresh off hand left $bwm_after lights (expected 0: main removes 1, off hand removes the remainder 2)"
[ "$bwm_main_held_after" = "none" ] || fail "the worn main-hand pearl is not spent/gone after the click (held $bwm_main_held_after; expected none parsed)"
[ "$bwm_off_dmg_after" -eq 2 ] || fail "the off-hand fresh pearl did not remove exactly the remainder 2 ($bwm_off_dmg_before -> $bwm_off_dmg_after; expected 0 -> 2)"
[ "$bwm_off_left_after" -eq 1022 ] || fail "the worn off-hand pearl does not read durability_left 1022 after acting (saw $bwm_off_left_after)"
[ "$bwm_off_max_after" -eq 1024 ] || fail "the worn off-hand pearl does not read max_damage 1024 after acting (saw $bwm_off_max_after)"
[ "$bwm_off_item_after" = "$PEARL" ] || fail "the off-hand pearl left the off hand across the click (offhand $bwm_off_item_after; expected still held)"
[ "$bwm_off_slot_after" -eq 504 ] || fail "the off-hand pearl is not at slot 504 after the click (saw slot $bwm_off_slot_after)"
[ "$bwm_count_after" -eq 1 ] || fail "pearls carried is not 1 after the click (saw $bwm_count_after; expected main spent/gone, off hand still held)"
ctl wait 25
bwm_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bwm_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bwm_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
bwm_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bwm_after_wait, main held $bwm_main_held_wait, offhand damage $bwm_off_dmg_wait, pearls carried $bwm_count_wait (no lantern rewrites)"
[ "$bwm_after_wait" -eq 0 ] || fail "the count moved after the both-hands-worn-main click ($bwm_after -> $bwm_after_wait; expected still 0)"
[ "$bwm_main_held_wait" = "none" ] || fail "main held moved after the click ($bwm_main_held_after -> $bwm_main_held_wait; expected still none)"
[ "$bwm_off_dmg_wait" -eq 2 ] || fail "offhand damage moved after the click ($bwm_off_dmg_after -> $bwm_off_dmg_wait; expected still 2)"
[ "$bwm_count_wait" -eq 1 ] || fail "pearls carried moved after the click ($bwm_count_after -> $bwm_count_wait; expected still 1)"
ctl command "gamemode creative @a" >/dev/null

# ---- J21. both hands worn+worn (1023 + 1023@504), double spend -----------
# J20 rig with the off hand worn (1023, J13 route) instead of fresh.
# Gate FIRST: parse both fixtures pre-click exact (main worn 1023 held
# durability_left 1, offhand worn 1023@504 held durability_left 1,
# cube 3, carried 2) in the log before any click, and again after
# `select`. Expected (J20 Next slice, pure rule applied twice — J12
# worn main alone removes 1 and leaves the hand, J13 worn off hand
# alone removes 1 and empties, J19/J20 server processes both hands
# in order): main removes 1 and spends, off hand removes 1 more and
# spends — cube 3 -> 1, main held none, offhand none, pearls carried
# 0, still 1 after 25 ticks. If measurement falsifies this, keep the
# attempt log as evidence, assert the measured behaviour exactly,
# and record the falsification; do not change `src/` (a client-
# consume glue change is an orchestrator decision, not this slice).
say "J21. both hands: worn main pearl (1023, one charge) + worn offhand pearl (1023@504, one charge), double spend"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-worn-both leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-worn-both fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bwb_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bwb_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bwb_cube_frozen1 -> $bwb_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bwb_before" -eq 3 ] || fail "the both-hands-worn-both fixture is not exactly 3 lights in the pearl cube (saw $bwb_before)"
[ "$bwb_before" -eq "$bwb_cube_frozen1" ] || fail "the both-hands-worn-both fixture moved before the use: $bwb_cube_frozen1 -> $bwb_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1023] 1") || fail "item replace worn $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace worn offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1023] 1") || fail "give worn main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give worn main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bwb_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
bwb_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bwb_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bwb_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bwb_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bwb_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bwb_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bwb_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bwb_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bwb_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bwb_main_held_before damage $bwb_main_dmg_before (expected $PEARL 1023, durability_left $bwb_main_left_before, max_damage $bwb_main_max_before); offhand $bwb_off_item_before damage $bwb_off_dmg_before slot $bwb_off_slot_before (expected $PEARL 1023@504, durability_left $bwb_off_left_before, max_damage $bwb_off_max_before); pearls carried $bwb_count_before (expected 2); cube $bwb_before (expected 3)"
[ "$bwb_main_held_before" = "$PEARL" ] || fail "the worn pearl is not the held main-hand item before the click (held $bwb_main_held_before; both-hands-worn-both fixture did not arrive)"
[ "$bwb_main_dmg_before" -eq 1023 ] || fail "the worn main-hand pearl fixture did not arrive at damage 1023 (saw $bwb_main_dmg_before)"
[ "$bwb_main_left_before" -eq 1 ] || fail "the worn main-hand pearl fixture does not read durability_left 1 (saw $bwb_main_left_before)"
[ "$bwb_main_max_before" -eq 1024 ] || fail "the worn main-hand pearl fixture does not read max_damage 1024 (saw $bwb_main_max_before)"
[ "$bwb_off_item_before" = "$PEARL" ] || fail "the worn pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand'))"
[ "$bwb_off_dmg_before" -eq 1023 ] || fail "the worn off-hand pearl fixture did not arrive at damage 1023 at slot 504 (saw $bwb_off_dmg_before)"
[ "$bwb_off_left_before" -eq 1 ] || fail "the worn off-hand pearl fixture does not read durability_left 1 (saw $bwb_off_left_before)"
[ "$bwb_off_max_before" -eq 1024 ] || fail "the worn off-hand pearl fixture does not read max_damage 1024 (saw $bwb_off_max_before)"
[ "$bwb_off_slot_before" -eq 504 ] || fail "the worn off-hand pearl is not at slot 504 before the click (saw slot $bwb_off_slot_before)"
[ "$bwb_count_before" -eq 2 ] || fail "both-hands-worn-both pearls carried is not 2 before the click (saw $bwb_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the worn frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bwb_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bwb_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
bwb_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bwb_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bwb_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bwb_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bwb_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE after select: main held $bwb_main_held_sel damage $bwb_main_dmg_sel (expected $PEARL 1023, durability_left $bwb_main_left_sel); offhand $bwb_off_item_sel damage $bwb_off_dmg_sel (expected $PEARL 1023, durability_left $bwb_off_left_sel); pearls carried $bwb_count_sel (expected 2); cube $(invisible_lights -15 186 -15 15 216 15) (expected 3)"
[ "$bwb_main_held_sel" = "$PEARL" ] || fail "the worn pearl is not held after select (held $bwb_main_held_sel)"
[ "$bwb_main_dmg_sel" -eq 1023 ] || fail "the main-hand worn pearl damage moved on select ($bwb_main_dmg_sel; expected 1023)"
[ "$bwb_main_left_sel" -eq 1 ] || fail "the main-hand worn pearl durability_left moved on select ($bwb_main_left_sel; expected 1)"
[ "$bwb_off_item_sel" = "$PEARL" ] || fail "the worn pearl is not in the off hand after select (offhand $bwb_off_item_sel)"
[ "$bwb_off_dmg_sel" -eq 1023 ] || fail "the off-hand worn pearl damage moved on select ($bwb_off_dmg_sel; expected 1023)"
[ "$bwb_off_left_sel" -eq 1 ] || fail "the off-hand worn pearl durability_left moved on select ($bwb_off_left_sel; expected 1)"
[ "$bwb_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bwb_count_sel; expected 2)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-worn-both) failed"
ctl wait 4
bwb_after=$(invisible_lights -15 186 -15 15 216 15)
bwb_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bwb_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
bwb_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bwb_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bwb_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bwb_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with worn main + worn off hand: pearl-cube lights $bwb_before -> $bwb_after; main held $bwb_main_held_after damage $bwb_main_dmg_before -> $bwb_main_dmg_after; offhand $bwb_off_item_after damage $bwb_off_dmg_before -> $bwb_off_dmg_after (slot $bwb_off_slot_after); pearls carried $bwb_count_after (expected double spend: cube 1, main held none, offhand none, carried 0)"
if [ "$SELFTEST" = both-hands-worn-both ]; then
    # Inverted on purpose: expected double spend leaves a remainder
    # of 1 (cube 3 -> 1), so expecting all 3 lights cleared (cube
    # 3 -> 0, no remainder) MUST fail.
    [ "$bwb_after" -eq 0 ] || fail "SELFTEST: expected one click to clear all 3 lights (cube 3 -> 0, no remainder), saw cube $bwb_before -> $bwb_after (main held $bwb_main_held_after, offhand $bwb_off_item_after, pearls carried $bwb_count_after)"
    fail "SELFTEST: the inverted both-hands-worn-both assertion passed (exit 1 is the counterfactual)"
fi
[ "$bwb_after" -eq 1 ] || fail "one click with worn main + worn off hand left $bwb_after lights (expected 1: main removes 1, off hand removes 1 more; double spend)"
[ "$bwb_main_held_after" = "none" ] || fail "the worn main-hand pearl is not spent/gone after the click (held $bwb_main_held_after; expected none parsed)"
[ "$bwb_off_item_after" = "none" ] || fail "the worn off-hand pearl is not spent/gone after the click (offhand $bwb_off_item_after; expected none parsed)"
[ "$bwb_count_after" -eq 0 ] || fail "pearls carried is not 0 after the click (saw $bwb_count_after; expected both spent/gone)"
ctl wait 25
bwb_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bwb_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bwb_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
bwb_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bwb_after_wait, main held $bwb_main_held_wait, offhand $bwb_off_item_wait, pearls carried $bwb_count_wait (no lantern rewrites)"
[ "$bwb_after_wait" -eq 1 ] || fail "the count moved after the both-hands-worn-both click ($bwb_after -> $bwb_after_wait; expected still 1)"
[ "$bwb_main_held_wait" = "none" ] || fail "main held moved after the click ($bwb_main_held_after -> $bwb_main_held_wait; expected still none)"
[ "$bwb_off_item_wait" = "none" ] || fail "offhand moved after the click ($bwb_off_item_after -> $bwb_off_item_wait; expected still none)"
[ "$bwb_count_wait" -eq 0 ] || fail "pearls carried moved after the click ($bwb_count_after -> $bwb_count_wait; expected still 0)"
ctl command "gamemode creative @a" >/dev/null

# ---- J22. both hands spent main + worn off hand (1024 + 1023@504) -----
# J19 rig (spent main) with the off hand worn (1023, J13 route) instead
# of fresh. Gate FIRST: parse both fixtures pre-click exact (main spent
# 1024 held durability_left 0, offhand worn 1023@504 held
# durability_left 1, cube 3, carried 2) in the log before any click,
# and again after `select`. Expected (J21 Next slice, pure rule applied
# in order — spent main removes 0 and writes nothing, J13 worn off hand
# alone removes 1 and empties, J19 server processes both hands in
# order): main removes 0, off hand removes exactly 1 and spends — cube
# 3 -> 2, main still 1024 held, offhand none, pearls carried 1, still 2
# after 25 ticks. If measurement falsifies this, keep the attempt log
# as evidence, assert the measured behaviour exactly, and record the
# falsification; do not change `src/` (a client-consume glue change is
# an orchestrator decision, not this evidence slice).
say "J22. both hands: spent main pearl (1024, zero charges) + worn offhand pearl (1023@504, one charge), fall-through limited spend"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-spent-main-worn-off leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-spent-main-worn-off fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bsmwo_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bsmwo_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bsmwo_cube_frozen1 -> $bsmwo_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bsmwo_before" -eq 3 ] || fail "the both-hands-spent-main-worn-off fixture is not exactly 3 lights in the pearl cube (saw $bsmwo_before)"
[ "$bsmwo_before" -eq "$bsmwo_cube_frozen1" ] || fail "the both-hands-spent-main-worn-off fixture moved before the use: $bsmwo_cube_frozen1 -> $bsmwo_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1023] 1") || fail "item replace worn $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace worn offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1024] 1") || fail "give spent main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give spent main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bsmwo_main_dmg_before=$(pearl_damage)
bsmwo_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bsmwo_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bsmwo_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bsmwo_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bsmwo_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bsmwo_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bsmwo_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bsmwo_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bsmwo_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bsmwo_main_held_before damage $bsmwo_main_dmg_before (expected $PEARL 1024, durability_left $bsmwo_main_left_before, max_damage $bsmwo_main_max_before); offhand $bsmwo_off_item_before damage $bsmwo_off_dmg_before slot $bsmwo_off_slot_before (expected $PEARL 1023@504, durability_left $bsmwo_off_left_before, max_damage $bsmwo_off_max_before); pearls carried $bsmwo_count_before (expected 2); cube $bsmwo_before (expected 3)"
[ "$bsmwo_main_held_before" = "$PEARL" ] || fail "the spent pearl is not the held main-hand item before the click (held $bsmwo_main_held_before; both-hands-spent-main-worn-off fixture did not arrive)"
[ "$bsmwo_main_dmg_before" -eq 1024 ] || fail "the spent main-hand pearl fixture did not arrive at damage 1024 (saw $bsmwo_main_dmg_before)"
[ "$bsmwo_main_left_before" -eq 0 ] || fail "the spent main-hand pearl fixture does not read durability_left 0 (saw $bsmwo_main_left_before)"
[ "$bsmwo_main_max_before" -eq 1024 ] || fail "the spent main-hand pearl fixture does not read max_damage 1024 (saw $bsmwo_main_max_before)"
[ "$bsmwo_off_item_before" = "$PEARL" ] || fail "the worn pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand'))"
[ "$bsmwo_off_dmg_before" -eq 1023 ] || fail "the worn off-hand pearl fixture did not arrive at damage 1023 at slot 504 (saw $bsmwo_off_dmg_before)"
[ "$bsmwo_off_left_before" -eq 1 ] || fail "the worn off-hand pearl fixture does not read durability_left 1 (saw $bsmwo_off_left_before)"
[ "$bsmwo_off_max_before" -eq 1024 ] || fail "the worn off-hand pearl fixture does not read max_damage 1024 (saw $bsmwo_off_max_before)"
[ "$bsmwo_off_slot_before" -eq 504 ] || fail "the worn off-hand pearl is not at slot 504 before the click (saw slot $bsmwo_off_slot_before)"
[ "$bsmwo_count_before" -eq 2 ] || fail "both-hands-spent-main-worn-off pearls carried is not 2 before the click (saw $bsmwo_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the spent frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bsmwo_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bsmwo_main_dmg_sel=$(pearl_damage)
bsmwo_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bsmwo_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bsmwo_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bsmwo_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bsmwo_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE after select: main held $bsmwo_main_held_sel damage $bsmwo_main_dmg_sel (expected $PEARL 1024, durability_left $bsmwo_main_left_sel); offhand $bsmwo_off_item_sel damage $bsmwo_off_dmg_sel (expected $PEARL 1023, durability_left $bsmwo_off_left_sel); pearls carried $bsmwo_count_sel (expected 2); cube $(invisible_lights -15 186 -15 15 216 15) (expected 3)"
[ "$bsmwo_main_held_sel" = "$PEARL" ] || fail "the spent pearl is not held after select (held $bsmwo_main_held_sel)"
[ "$bsmwo_main_dmg_sel" -eq 1024 ] || fail "the main-hand spent pearl damage moved on select ($bsmwo_main_dmg_sel; expected 1024)"
[ "$bsmwo_main_left_sel" -eq 0 ] || fail "the main-hand spent pearl durability_left moved on select ($bsmwo_main_left_sel; expected 0)"
[ "$bsmwo_off_item_sel" = "$PEARL" ] || fail "the worn pearl is not in the off hand after select (offhand $bsmwo_off_item_sel)"
[ "$bsmwo_off_dmg_sel" -eq 1023 ] || fail "the off-hand worn pearl damage moved on select ($bsmwo_off_dmg_sel; expected 1023)"
[ "$bsmwo_off_left_sel" -eq 1 ] || fail "the off-hand worn pearl durability_left moved on select ($bsmwo_off_left_sel; expected 1)"
[ "$bsmwo_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bsmwo_count_sel; expected 2)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-spent-main-worn-off) failed"
ctl wait 4
bsmwo_after=$(invisible_lights -15 186 -15 15 216 15)
bsmwo_main_dmg_after=$(pearl_damage)
bsmwo_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bsmwo_main_left_after=$(ctl inventory | jq -r '.held.durability_left // -1')
bsmwo_main_max_after=$(ctl inventory | jq -r '.held.max_damage // -1')
bsmwo_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bsmwo_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bsmwo_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bsmwo_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with spent main + worn off hand: pearl-cube lights $bsmwo_before -> $bsmwo_after; main held $bsmwo_main_held_after damage $bsmwo_main_dmg_before -> $bsmwo_main_dmg_after (durability_left $bsmwo_main_left_after, max_damage $bsmwo_main_max_after); offhand $bsmwo_off_item_after damage $bsmwo_off_dmg_before -> $bsmwo_off_dmg_after (slot $bsmwo_off_slot_after); pearls carried $bsmwo_count_after (expected fall-through limited: cube 2, main still 1024 held, offhand none spent/gone, carried 1)"
if [ "$SELFTEST" = both-hands-spent-main-worn-off ]; then
    # Inverted on purpose: expected fall-through spends the worn off
    # hand (1023 -> spent/gone, offhand none), so expecting it
    # untouched (damage 1023 still held) MUST fail.
    { [ "$bsmwo_off_item_after" = "$PEARL" ] && [ "$bsmwo_off_dmg_after" -eq 1023 ]; } \
        || fail "SELFTEST: expected the worn off-hand pearl untouched (damage 1023 still held, no fall-through spend), saw offhand $bsmwo_off_item_after damage $bsmwo_off_dmg_after (cube $bsmwo_before -> $bsmwo_after, main held $bsmwo_main_held_after damage $bsmwo_main_dmg_after, pearls carried $bsmwo_count_after)"
    fail "SELFTEST: the inverted both-hands-spent-main-worn-off assertion passed (exit 1 is the counterfactual)"
fi
[ "$bsmwo_after" -eq 2 ] || fail "one click with spent main + worn off hand left $bsmwo_after lights (expected 2: spent main removes 0, worn off hand removes exactly 1)"
[ "$bsmwo_main_dmg_after" -eq 1024 ] || fail "the main-hand spent pearl damage moved across the click ($bsmwo_main_dmg_before -> $bsmwo_main_dmg_after; expected still 1024)"
[ "$bsmwo_main_held_after" = "$PEARL" ] || fail "the main-hand spent pearl left the main hand across the click (held $bsmwo_main_held_after; expected still held)"
[ "$bsmwo_main_left_after" -eq 0 ] || fail "the main-hand spent pearl does not read durability_left 0 after the click (saw $bsmwo_main_left_after)"
[ "$bsmwo_main_max_after" -eq 1024 ] || fail "the main-hand spent pearl does not read max_damage 1024 after the click (saw $bsmwo_main_max_after)"
[ "$bsmwo_off_item_after" = "none" ] || fail "the worn off-hand pearl is not spent/gone after the click (offhand $bsmwo_off_item_after damage $bsmwo_off_dmg_after; expected none parsed)"
[ "$bsmwo_count_after" -eq 1 ] || fail "pearls carried is not 1 after the click (saw $bsmwo_count_after; expected main still held, off hand spent/gone)"
ctl wait 25
bsmwo_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bsmwo_main_dmg_wait=$(pearl_damage)
bsmwo_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bsmwo_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
bsmwo_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bsmwo_after_wait, main held $bsmwo_main_held_wait damage $bsmwo_main_dmg_wait, offhand $bsmwo_off_item_wait, pearls carried $bsmwo_count_wait (no lantern rewrites)"
[ "$bsmwo_after_wait" -eq 2 ] || fail "the count moved after the both-hands-spent-main-worn-off click ($bsmwo_after -> $bsmwo_after_wait; expected still 2)"
[ "$bsmwo_main_dmg_wait" -eq 1024 ] || fail "main damage moved after the click ($bsmwo_main_dmg_after -> $bsmwo_main_dmg_wait; expected still 1024)"
[ "$bsmwo_main_held_wait" = "$PEARL" ] || fail "main held moved after the click ($bsmwo_main_held_after -> $bsmwo_main_held_wait; expected still $PEARL)"
[ "$bsmwo_off_item_wait" = "none" ] || fail "offhand moved after the click ($bsmwo_off_item_after -> $bsmwo_off_item_wait; expected still none)"
[ "$bsmwo_count_wait" -eq 1 ] || fail "pearls carried moved after the click ($bsmwo_count_after -> $bsmwo_count_wait; expected still 1)"
ctl command "gamemode creative @a" >/dev/null

# ---- J23. both hands worn main + spent off hand (1023 + 1024@504) -----
# J20 rig (worn main) with the off hand spent (1024, J17 route) instead
# of fresh. Gate FIRST: parse both fixtures pre-click exact (main worn
# 1023 held durability_left 1, offhand spent 1024@504 held
# durability_left 0, cube 3, carried 2) in the log before any click,
# and again after `select`. Expected (J22 Next slice, pure rule applied
# in order — worn main removes exactly 1 and spends, spent off hand
# removes 0 and stays; J19/J20/J21/J22 server processes both hands in
# order): main removes 1 and spends, off hand removes 0 and stays —
# cube 3 -> 2, main held none, offhand still 1024 held, pearls carried
# 1, still 2 after 25 ticks. If measurement falsifies this, keep the
# attempt log as evidence, assert the measured behaviour exactly, and
# record the falsification; do not change `src/` (a client-consume glue
# change is an orchestrator decision, not this evidence slice).
say "J23. both hands: worn main pearl (1023, one charge) + spent offhand pearl (1024@504, zero charges), sequential processing with a spent off hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-worn-main-spent-off leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-worn-main-spent-off fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bwmso_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bwmso_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bwmso_cube_frozen1 -> $bwmso_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bwmso_before" -eq 3 ] || fail "the both-hands-worn-main-spent-off fixture is not exactly 3 lights in the pearl cube (saw $bwmso_before)"
[ "$bwmso_before" -eq "$bwmso_cube_frozen1" ] || fail "the both-hands-worn-main-spent-off fixture moved before the use: $bwmso_cube_frozen1 -> $bwmso_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1024] 1") || fail "item replace spent $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace spent offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1023] 1") || fail "give worn main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give worn main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bwmso_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
bwmso_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bwmso_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bwmso_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bwmso_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bwmso_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bwmso_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bwmso_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bwmso_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bwmso_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bwmso_main_held_before damage $bwmso_main_dmg_before (expected $PEARL 1023, durability_left $bwmso_main_left_before, max_damage $bwmso_main_max_before); offhand $bwmso_off_item_before damage $bwmso_off_dmg_before slot $bwmso_off_slot_before (expected $PEARL 1024@504, durability_left $bwmso_off_left_before, max_damage $bwmso_off_max_before); pearls carried $bwmso_count_before (expected 2); cube $bwmso_before (expected 3)"
[ "$bwmso_main_held_before" = "$PEARL" ] || fail "the worn pearl is not the held main-hand item before the click (held $bwmso_main_held_before; both-hands-worn-main-spent-off fixture did not arrive)"
[ "$bwmso_main_dmg_before" -eq 1023 ] || fail "the worn main-hand pearl fixture did not arrive at damage 1023 (saw $bwmso_main_dmg_before)"
[ "$bwmso_main_left_before" -eq 1 ] || fail "the worn main-hand pearl fixture does not read durability_left 1 (saw $bwmso_main_left_before)"
[ "$bwmso_main_max_before" -eq 1024 ] || fail "the worn main-hand pearl fixture does not read max_damage 1024 (saw $bwmso_main_max_before)"
[ "$bwmso_off_item_before" = "$PEARL" ] || fail "the spent pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand'))"
[ "$bwmso_off_dmg_before" -eq 1024 ] || fail "the spent off-hand pearl fixture did not arrive at damage 1024 at slot 504 (saw $bwmso_off_dmg_before)"
[ "$bwmso_off_left_before" -eq 0 ] || fail "the spent off-hand pearl fixture does not read durability_left 0 (saw $bwmso_off_left_before)"
[ "$bwmso_off_max_before" -eq 1024 ] || fail "the spent off-hand pearl fixture does not read max_damage 1024 (saw $bwmso_off_max_before)"
[ "$bwmso_off_slot_before" -eq 504 ] || fail "the spent off-hand pearl is not at slot 504 before the click (saw slot $bwmso_off_slot_before)"
[ "$bwmso_count_before" -eq 2 ] || fail "both-hands-worn-main-spent-off pearls carried is not 2 before the click (saw $bwmso_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the worn frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bwmso_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bwmso_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
bwmso_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bwmso_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bwmso_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bwmso_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bwmso_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE after select: main held $bwmso_main_held_sel damage $bwmso_main_dmg_sel (expected $PEARL 1023, durability_left $bwmso_main_left_sel); offhand $bwmso_off_item_sel damage $bwmso_off_dmg_sel (expected $PEARL 1024, durability_left $bwmso_off_left_sel); pearls carried $bwmso_count_sel (expected 2); cube $(invisible_lights -15 186 -15 15 216 15) (expected 3)"
[ "$bwmso_main_held_sel" = "$PEARL" ] || fail "the worn pearl is not held after select (held $bwmso_main_held_sel)"
[ "$bwmso_main_dmg_sel" -eq 1023 ] || fail "the main-hand worn pearl damage moved on select ($bwmso_main_dmg_sel; expected 1023)"
[ "$bwmso_main_left_sel" -eq 1 ] || fail "the main-hand worn pearl durability_left moved on select ($bwmso_main_left_sel; expected 1)"
[ "$bwmso_off_item_sel" = "$PEARL" ] || fail "the spent pearl is not in the off hand after select (offhand $bwmso_off_item_sel)"
[ "$bwmso_off_dmg_sel" -eq 1024 ] || fail "the off-hand spent pearl damage moved on select ($bwmso_off_dmg_sel; expected 1024)"
[ "$bwmso_off_left_sel" -eq 0 ] || fail "the off-hand spent pearl durability_left moved on select ($bwmso_off_left_sel; expected 0)"
[ "$bwmso_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bwmso_count_sel; expected 2)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-worn-main-spent-off) failed"
ctl wait 4
bwmso_after=$(invisible_lights -15 186 -15 15 216 15)
bwmso_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bwmso_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
bwmso_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bwmso_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bwmso_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bwmso_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bwmso_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bwmso_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with worn main + spent off hand: pearl-cube lights $bwmso_before -> $bwmso_after; main held $bwmso_main_held_after damage $bwmso_main_dmg_before -> $bwmso_main_dmg_after; offhand $bwmso_off_item_after damage $bwmso_off_dmg_before -> $bwmso_off_dmg_after (durability_left $bwmso_off_left_after, max_damage $bwmso_off_max_after, slot $bwmso_off_slot_after); pearls carried $bwmso_count_after (expected sequential with spent off hand: cube 2, main held none spent/gone, offhand still 1024 held, carried 1)"
if [ "$SELFTEST" = both-hands-worn-main-spent-off ]; then
    # Inverted on purpose: expected sequential processing leaves the
    # spent off hand still held at 1024, so expecting it spent/gone
    # (not held, or damage moved) MUST fail.
    { [ "$bwmso_off_item_after" != "$PEARL" ] || [ "$bwmso_off_dmg_after" -ne 1024 ]; } \
        || fail "SELFTEST: expected the spent off-hand pearl spent/gone (no longer held at 1024), saw offhand $bwmso_off_item_after damage $bwmso_off_dmg_after still held (cube $bwmso_before -> $bwmso_after, main held $bwmso_main_held_after, pearls carried $bwmso_count_after)"
    fail "SELFTEST: the inverted both-hands-worn-main-spent-off assertion passed (exit 1 is the counterfactual)"
fi
[ "$bwmso_after" -eq 2 ] || fail "one click with worn main + spent off hand left $bwmso_after lights (expected 2: worn main removes exactly 1, spent off hand removes 0)"
[ "$bwmso_main_held_after" = "none" ] || fail "the worn main-hand pearl is not spent/gone after the click (held $bwmso_main_held_after; expected none parsed)"
[ "$bwmso_off_item_after" = "$PEARL" ] || fail "the spent off-hand pearl left the off hand across the click (offhand $bwmso_off_item_after damage $bwmso_off_dmg_after; expected still held)"
[ "$bwmso_off_dmg_after" -eq 1024 ] || fail "the spent off-hand pearl's damage moved across the click ($bwmso_off_dmg_before -> $bwmso_off_dmg_after; expected still 1024)"
[ "$bwmso_off_left_after" -eq 0 ] || fail "the spent off-hand pearl does not read durability_left 0 after the click (saw $bwmso_off_left_after)"
[ "$bwmso_off_max_after" -eq 1024 ] || fail "the spent off-hand pearl does not read max_damage 1024 after the click (saw $bwmso_off_max_after)"
[ "$bwmso_off_slot_after" -eq 504 ] || fail "the spent off-hand pearl is not at slot 504 after the click (saw slot $bwmso_off_slot_after)"
[ "$bwmso_count_after" -eq 1 ] || fail "pearls carried is not 1 after the click (saw $bwmso_count_after; expected main spent/gone, spent off hand still held)"
ctl wait 25
bwmso_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bwmso_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bwmso_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
bwmso_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
bwmso_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bwmso_after_wait, main held $bwmso_main_held_wait, offhand $bwmso_off_item_wait damage $bwmso_off_dmg_wait, pearls carried $bwmso_count_wait (no lantern rewrites)"
[ "$bwmso_after_wait" -eq 2 ] || fail "the count moved after the both-hands-worn-main-spent-off click ($bwmso_after -> $bwmso_after_wait; expected still 2)"
[ "$bwmso_main_held_wait" = "none" ] || fail "main held moved after the click ($bwmso_main_held_after -> $bwmso_main_held_wait; expected still none)"
[ "$bwmso_off_item_wait" = "$PEARL" ] || fail "offhand moved after the click ($bwmso_off_item_after -> $bwmso_off_item_wait; expected still $PEARL held)"
[ "$bwmso_off_dmg_wait" -eq 1024 ] || fail "offhand damage moved after the click ($bwmso_off_dmg_after -> $bwmso_off_dmg_wait; expected still 1024)"
[ "$bwmso_count_wait" -eq 1 ] || fail "pearls carried moved after the click ($bwmso_count_after -> $bwmso_count_wait; expected still 1)"
ctl command "gamemode creative @a" >/dev/null

# ---- J24. both hands fresh main + fresh off hand (0 + 0@504) ----------
# J18 rig (fresh main, plain give) with the J19/J20 fresh off-hand route
# (`item replace ... weapon.offhand` with [minecraft:damage=0]) instead
# of a spent off hand. Gate FIRST: parse both fixtures pre-click exact
# (main fresh 0 held, offhand fresh 0@504 held, cube 3, carried 2) in
# the log before any click, and again after `select`. A fresh stack
# carries no damage component (J19/J20 lesson), so parsed inventory
# reports damage absent (-> 0) and no durability_left/max_damage
# fields at all for either fresh stack; those measured absent fields
# are asserted exactly (-1 sentinel). Expected (J23 Next slice, pure
# rule applied in order): main removes all 3 (0 -> 3), the off hand
# processed second against the now-empty cube removes 0 and the
# glue's charges>0 wear write is skipped (src/lib.rs:586;
# pearl_removals at src/runtime.rs:629-662 returns 0 charges over the
# emptied cube) — cube 3 -> 0, main damage 0 -> 3 still held (now worn:
# durability_left 1021, max_damage 1024), offhand damage still 0 still
# held componentless (no durability fields), pearls carried 2, still
# 0/3/0/2 after 25 ticks, no double charge. If measurement falsifies
# this, keep the attempt log as evidence, assert the measured
# behaviour exactly, and record the falsification; do not change
# `src/` (a client-consume glue change is an orchestrator decision,
# not this evidence slice).
say "J24. both hands: fresh main pearl (0) + fresh offhand pearl (0@504), sequential processing with no double charge"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-fresh-fresh leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-fresh-fresh fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bff_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bff_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bff_cube_frozen1 -> $bff_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bff_before" -eq 3 ] || fail "the both-hands-fresh-fresh fixture is not exactly 3 lights in the pearl cube (saw $bff_before)"
[ "$bff_before" -eq "$bff_cube_frozen1" ] || fail "the both-hands-fresh-fresh fixture moved before the use: $bff_cube_frozen1 -> $bff_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=0] 1") || fail "item replace fresh $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace fresh offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL 1") || fail "give fresh main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give fresh main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bff_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
bff_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bff_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bff_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bff_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bff_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bff_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bff_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bff_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bff_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bff_main_held_before damage $bff_main_dmg_before (expected $PEARL 0 fresh, parsed durability_left/max_damage $bff_main_left_before/$bff_main_max_before absent for a componentless fresh stack); offhand $bff_off_item_before damage $bff_off_dmg_before slot $bff_off_slot_before (expected $PEARL 0@504 fresh, parsed durability_left/max_damage $bff_off_left_before/$bff_off_max_before absent for a componentless fresh stack); pearls carried $bff_count_before (expected 2); cube $bff_before (expected 3)"
[ "$bff_main_held_before" = "$PEARL" ] || fail "the fresh pearl is not the held main-hand item before the click (held $bff_main_held_before; both-hands-fresh-fresh fixture did not arrive)"
[ "$bff_main_dmg_before" -eq 0 ] || fail "the fresh main-hand pearl fixture did not arrive at damage 0 (saw $bff_main_dmg_before)"
[ "$bff_main_left_before" -eq -1 ] || fail "the fresh main-hand pearl fixture does not read absent durability_left (saw $bff_main_left_before; expected -1 sentinel for a componentless fresh stack)"
[ "$bff_main_max_before" -eq -1 ] || fail "the fresh main-hand pearl fixture does not read absent max_damage (saw $bff_main_max_before; expected -1 sentinel for a componentless fresh stack)"
[ "$bff_off_item_before" = "$PEARL" ] || fail "the fresh pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand'))"
[ "$bff_off_dmg_before" -eq 0 ] || fail "the fresh off-hand pearl fixture did not arrive at damage 0 at slot 504 (saw $bff_off_dmg_before)"
[ "$bff_off_left_before" -eq -1 ] || fail "the fresh off-hand pearl fixture does not read absent durability_left (saw $bff_off_left_before; expected -1 sentinel for a componentless fresh stack)"
[ "$bff_off_max_before" -eq -1 ] || fail "the fresh off-hand pearl fixture does not read absent max_damage (saw $bff_off_max_before; expected -1 sentinel for a componentless fresh stack)"
[ "$bff_off_slot_before" -eq 504 ] || fail "the fresh off-hand pearl is not at slot 504 before the click (saw slot $bff_off_slot_before)"
[ "$bff_count_before" -eq 2 ] || fail "both-hands-fresh-fresh pearls carried is not 2 before the click (saw $bff_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the fresh frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bff_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bff_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
bff_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bff_main_max_sel=$(ctl inventory | jq -r '.held.max_damage // -1')
bff_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bff_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bff_off_max_sel=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bff_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bff_off_slot_sel=$(ctl inventory | jq -r '.offhand.slot // -1')
bff_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE after select: main held $bff_main_held_sel damage $bff_main_dmg_sel (expected $PEARL 0 fresh, parsed durability_left/max_damage $bff_main_left_sel/$bff_main_max_sel absent); offhand $bff_off_item_sel damage $bff_off_dmg_sel slot $bff_off_slot_sel (expected $PEARL 0@504 fresh, parsed durability_left/max_damage $bff_off_left_sel/$bff_off_max_sel absent); pearls carried $bff_count_sel (expected 2); cube $(invisible_lights -15 186 -15 15 216 15) (expected 3)"
[ "$bff_main_held_sel" = "$PEARL" ] || fail "the fresh pearl is not held after select (held $bff_main_held_sel)"
[ "$bff_main_dmg_sel" -eq 0 ] || fail "the main-hand fresh pearl damage moved on select ($bff_main_dmg_sel; expected 0)"
[ "$bff_main_left_sel" -eq -1 ] || fail "the main-hand fresh pearl durability_left moved on select ($bff_main_left_sel; expected -1 absent)"
[ "$bff_main_max_sel" -eq -1 ] || fail "the main-hand fresh pearl max_damage moved on select ($bff_main_max_sel; expected -1 absent)"
[ "$bff_off_item_sel" = "$PEARL" ] || fail "the fresh pearl is not in the off hand after select (offhand $bff_off_item_sel)"
[ "$bff_off_dmg_sel" -eq 0 ] || fail "the off-hand fresh pearl damage moved on select ($bff_off_dmg_sel; expected 0)"
[ "$bff_off_left_sel" -eq -1 ] || fail "the off-hand fresh pearl durability_left moved on select ($bff_off_left_sel; expected -1 absent)"
[ "$bff_off_max_sel" -eq -1 ] || fail "the off-hand fresh pearl max_damage moved on select ($bff_off_max_sel; expected -1 absent)"
[ "$bff_off_slot_sel" -eq 504 ] || fail "the off-hand fresh pearl is not at slot 504 after select (saw slot $bff_off_slot_sel)"
[ "$bff_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bff_count_sel; expected 2)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-fresh-fresh) failed"
ctl wait 4
bff_after=$(invisible_lights -15 186 -15 15 216 15)
bff_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bff_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
bff_main_left_after=$(ctl inventory | jq -r '.held.durability_left // -1')
bff_main_max_after=$(ctl inventory | jq -r '.held.max_damage // -1')
bff_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bff_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bff_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bff_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bff_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bff_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with fresh main + fresh off hand: pearl-cube lights $bff_before -> $bff_after; main held $bff_main_held_after damage $bff_main_dmg_before -> $bff_main_dmg_after (durability_left $bff_main_left_after, max_damage $bff_main_max_after once worn); offhand $bff_off_item_after damage $bff_off_dmg_before -> $bff_off_dmg_after (durability_left $bff_off_left_after, max_damage $bff_off_max_after, slot $bff_off_slot_after); pearls carried $bff_count_after (expected sequential with no double charge: cube 0, main 0 -> 3 still held, offhand still 0 held componentless, carried 2)"
if [ "$SELFTEST" = both-hands-fresh-fresh ]; then
    # Inverted on purpose: expected sequential processing over the
    # emptied cube leaves the fresh off hand still held at damage 0
    # componentless, so expecting it touched MUST fail.
    { [ "$bff_off_item_after" != "$PEARL" ] || [ "$bff_off_dmg_after" -ne 0 ]; } \
        || fail "SELFTEST: expected the fresh off-hand pearl touched (damage moved or gone), saw offhand $bff_off_item_after damage $bff_off_dmg_after still held (cube $bff_before -> $bff_after, main held $bff_main_held_after damage $bff_main_dmg_before -> $bff_main_dmg_after, pearls carried $bff_count_after)"
    fail "SELFTEST: the inverted both-hands-fresh-fresh assertion passed (exit 1 is the counterfactual)"
fi
[ "$bff_after" -eq 0 ] || fail "one click with fresh main + fresh off hand left $bff_after lights (expected 0: fresh main removes all 3, fresh off hand against the emptied cube removes 0)"
[ "$bff_main_dmg_after" -eq 3 ] || fail "the main-hand fresh pearl damage is not 3 after the click (saw $bff_main_dmg_before -> $bff_main_dmg_after; expected 0 -> 3)"
[ "$bff_main_held_after" = "$PEARL" ] || fail "the main-hand fresh pearl left the main hand across the click (held $bff_main_held_after; expected still held)"
[ "$bff_main_left_after" -eq 1021 ] || fail "the worn main-hand pearl does not read durability_left 1021 after the click (saw $bff_main_left_after)"
[ "$bff_main_max_after" -eq 1024 ] || fail "the worn main-hand pearl does not read max_damage 1024 after the click (saw $bff_main_max_after)"
[ "$bff_off_item_after" = "$PEARL" ] || fail "the fresh off-hand pearl left the off hand across the click (offhand $bff_off_item_after damage $bff_off_dmg_after; expected still held)"
[ "$bff_off_dmg_after" -eq 0 ] || fail "the fresh off-hand pearl's damage moved across the click ($bff_off_dmg_before -> $bff_off_dmg_after; expected still 0, no double charge)"
[ "$bff_off_left_after" -eq -1 ] || fail "the fresh off-hand pearl does not read absent durability_left after the click (saw $bff_off_left_after; expected -1 sentinel, componentless)"
[ "$bff_off_max_after" -eq -1 ] || fail "the fresh off-hand pearl does not read absent max_damage after the click (saw $bff_off_max_after; expected -1 sentinel, componentless)"
[ "$bff_off_slot_after" -eq 504 ] || fail "the fresh off-hand pearl is not at slot 504 after the click (saw slot $bff_off_slot_after)"
[ "$bff_count_after" -eq 2 ] || fail "pearls carried is not 2 after the click (saw $bff_count_after; expected both stacks still held)"
ctl wait 25
bff_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bff_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bff_main_dmg_wait=$(ctl inventory | jq -r '.held.damage // 0')
bff_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
bff_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
bff_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bff_after_wait, main held $bff_main_held_wait damage $bff_main_dmg_wait, offhand $bff_off_item_wait damage $bff_off_dmg_wait, pearls carried $bff_count_wait (no lantern rewrites)"
[ "$bff_after_wait" -eq 0 ] || fail "the count moved after the both-hands-fresh-fresh click ($bff_after -> $bff_after_wait; expected still 0)"
[ "$bff_main_held_wait" = "$PEARL" ] || fail "main held moved after the click ($bff_main_held_after -> $bff_main_held_wait; expected still $PEARL)"
[ "$bff_main_dmg_wait" -eq 3 ] || fail "main damage moved after the click ($bff_main_dmg_after -> $bff_main_dmg_wait; expected still 3)"
[ "$bff_off_item_wait" = "$PEARL" ] || fail "offhand moved after the click ($bff_off_item_after -> $bff_off_item_wait; expected still $PEARL held)"
[ "$bff_off_dmg_wait" -eq 0 ] || fail "offhand damage moved after the click ($bff_off_dmg_after -> $bff_off_dmg_wait; expected still 0)"
[ "$bff_count_wait" -eq 2 ] || fail "pearls carried moved after the click ($bff_count_after -> $bff_count_wait; expected still 2)"
ctl command "gamemode creative @a" >/dev/null

# ---- J25. both hands fresh main + worn off hand (0 + 1023@504) ----------
# J18/J24 rig (fresh main, plain give) with the J13/J21 worn off-hand
# route (`item replace ... weapon.offhand` with
# [minecraft:damage=1023]) instead of a fresh off hand. Gate FIRST:
# parse both fixtures pre-click exact (main fresh 0 held
# componentless, offhand worn 1023@504 held durability_left 1, cube
# 3, carried 2) in the log before any click, and again after
# `select`. A fresh stack carries no damage component (J19/J20/J24
# lesson), so parsed inventory reports no durability_left/max_damage
# fields at all for the fresh main stack; those measured absent
# fields are asserted exactly (-1 sentinel). The worn off-hand stack
# reports durability_left 1 / max_damage 1024. Fixture coercion
# (either route not arriving parsed-exact) fails the gate here as
# blocked(route) evidence, before any click. Expected (J24 Next
# slice, pure rule applied in order): main removes all 3 (0 -> 3),
# the worn off hand processed second against the now-empty cube
# removes 0 and the glue's charges>0 wear write is skipped
# (src/lib.rs:586; pearl_removals at src/runtime.rs:629-662 returns
# 0 charges over the emptied cube) — cube 3 -> 0, main damage
# 0 -> 3 still held (now worn: durability_left 1021, max_damage
# 1024), offhand damage still 1023 still held (durability_left 1,
# max_damage 1024), pearls carried 2, still 0/3/1023/2 after
# 25 ticks, no charge spent on an emptied cube even though the off
# stack had one left. If measurement falsifies this, keep the
# attempt log as evidence, assert the measured behaviour exactly,
# and record the falsification; do not change `src/` (a
# client-consume glue change is an orchestrator decision, not this
# evidence slice).

say "J25. both hands: fresh main pearl (0) + worn offhand pearl (1023@504), sequential processing with no charge on the emptied cube"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-fresh-main-worn-off leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-fresh-main-worn-off fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bfmo_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bfmo_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bfmo_cube_frozen1 -> $bfmo_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bfmo_before" -eq 3 ] || fail "the both-hands-fresh-main-worn-off fixture is not exactly 3 lights in the pearl cube (saw $bfmo_before)"
[ "$bfmo_before" -eq "$bfmo_cube_frozen1" ] || fail "the both-hands-fresh-main-worn-off fixture moved before the use: $bfmo_cube_frozen1 -> $bfmo_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1023] 1") || fail "item replace worn $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace worn offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL 1") || fail "give fresh main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give fresh main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bfmo_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
bfmo_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bfmo_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bfmo_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bfmo_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bfmo_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bfmo_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bfmo_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bfmo_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bfmo_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bfmo_main_held_before damage $bfmo_main_dmg_before (expected $PEARL 0 fresh, parsed durability_left/max_damage $bfmo_main_left_before/$bfmo_main_max_before absent for a componentless fresh stack); offhand $bfmo_off_item_before damage $bfmo_off_dmg_before slot $bfmo_off_slot_before (expected $PEARL 1023@504 worn, parsed durability_left $bfmo_off_left_before max_damage $bfmo_off_max_before); pearls carried $bfmo_count_before (expected 2); cube $bfmo_before (expected 3)"
[ "$bfmo_main_held_before" = "$PEARL" ] || fail "the fresh pearl is not the held main-hand item before the click (held $bfmo_main_held_before; both-hands-fresh-main-worn-off fixture did not arrive)"
[ "$bfmo_main_dmg_before" -eq 0 ] || fail "the fresh main-hand pearl fixture did not arrive at damage 0 (saw $bfmo_main_dmg_before)"
[ "$bfmo_main_left_before" -eq -1 ] || fail "the fresh main-hand pearl fixture does not read absent durability_left (saw $bfmo_main_left_before; expected -1 sentinel for a componentless fresh stack)"
[ "$bfmo_main_max_before" -eq -1 ] || fail "the fresh main-hand pearl fixture does not read absent max_damage (saw $bfmo_main_max_before; expected -1 sentinel for a componentless fresh stack)"
[ "$bfmo_off_item_before" = "$PEARL" ] || fail "the worn pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand'))"
[ "$bfmo_off_dmg_before" -eq 1023 ] || fail "the worn off-hand pearl fixture did not arrive at damage 1023 at slot 504 (saw $bfmo_off_dmg_before)"
[ "$bfmo_off_left_before" -eq 1 ] || fail "the worn off-hand pearl fixture does not read durability_left 1 (saw $bfmo_off_left_before)"
[ "$bfmo_off_max_before" -eq 1024 ] || fail "the worn off-hand pearl fixture does not read max_damage 1024 (saw $bfmo_off_max_before)"
[ "$bfmo_off_slot_before" -eq 504 ] || fail "the worn off-hand pearl is not at slot 504 before the click (saw slot $bfmo_off_slot_before)"
[ "$bfmo_count_before" -eq 2 ] || fail "both-hands-fresh-main-worn-off pearls carried is not 2 before the click (saw $bfmo_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the fresh frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bfmo_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bfmo_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
bfmo_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bfmo_main_max_sel=$(ctl inventory | jq -r '.held.max_damage // -1')
bfmo_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bfmo_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bfmo_off_max_sel=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bfmo_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bfmo_off_slot_sel=$(ctl inventory | jq -r '.offhand.slot // -1')
bfmo_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE after select: main held $bfmo_main_held_sel damage $bfmo_main_dmg_sel (expected $PEARL 0 fresh, parsed durability_left/max_damage $bfmo_main_left_sel/$bfmo_main_max_sel absent); offhand $bfmo_off_item_sel damage $bfmo_off_dmg_sel slot $bfmo_off_slot_sel (expected $PEARL 1023@504 worn, parsed durability_left $bfmo_off_left_sel max_damage $bfmo_off_max_sel); pearls carried $bfmo_count_sel (expected 2); cube $(invisible_lights -15 186 -15 15 216 15) (expected 3)"
[ "$bfmo_main_held_sel" = "$PEARL" ] || fail "the fresh pearl is not held after select (held $bfmo_main_held_sel)"
[ "$bfmo_main_dmg_sel" -eq 0 ] || fail "the main-hand fresh pearl damage moved on select ($bfmo_main_dmg_sel; expected 0)"
[ "$bfmo_main_left_sel" -eq -1 ] || fail "the main-hand fresh pearl durability_left moved on select ($bfmo_main_left_sel; expected -1 absent)"
[ "$bfmo_main_max_sel" -eq -1 ] || fail "the main-hand fresh pearl max_damage moved on select ($bfmo_main_max_sel; expected -1 absent)"
[ "$bfmo_off_item_sel" = "$PEARL" ] || fail "the worn pearl is not in the off hand after select (offhand $bfmo_off_item_sel)"
[ "$bfmo_off_dmg_sel" -eq 1023 ] || fail "the off-hand worn pearl damage moved on select ($bfmo_off_dmg_sel; expected 1023)"
[ "$bfmo_off_left_sel" -eq 1 ] || fail "the off-hand worn pearl durability_left moved on select ($bfmo_off_left_sel; expected 1)"
[ "$bfmo_off_max_sel" -eq 1024 ] || fail "the off-hand worn pearl max_damage moved on select ($bfmo_off_max_sel; expected 1024)"
[ "$bfmo_off_slot_sel" -eq 504 ] || fail "the off-hand worn pearl is not at slot 504 after select (saw slot $bfmo_off_slot_sel)"
[ "$bfmo_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bfmo_count_sel; expected 2)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-fresh-main-worn-off) failed"
ctl wait 4
bfmo_after=$(invisible_lights -15 186 -15 15 216 15)
bfmo_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bfmo_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
bfmo_main_left_after=$(ctl inventory | jq -r '.held.durability_left // -1')
bfmo_main_max_after=$(ctl inventory | jq -r '.held.max_damage // -1')
bfmo_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bfmo_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bfmo_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bfmo_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bfmo_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bfmo_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with fresh main + worn off hand: pearl-cube lights $bfmo_before -> $bfmo_after; main held $bfmo_main_held_after damage $bfmo_main_dmg_before -> $bfmo_main_dmg_after (durability_left $bfmo_main_left_after, max_damage $bfmo_main_max_after once worn); offhand $bfmo_off_item_after damage $bfmo_off_dmg_before -> $bfmo_off_dmg_after (durability_left $bfmo_off_left_after, max_damage $bfmo_off_max_after, slot $bfmo_off_slot_after); pearls carried $bfmo_count_after (expected sequential with no charge on the emptied cube: cube 0, main 0 -> 3 still held, offhand still 1023 held, carried 2)"
if [ "$SELFTEST" = both-hands-fresh-main-worn-off ]; then
    # Inverted on purpose: expected sequential processing over the
    # emptied cube leaves the worn off hand still held at damage
    # 1023, so expecting it spent/gone or moved MUST fail.
    { [ "$bfmo_off_item_after" != "$PEARL" ] || [ "$bfmo_off_dmg_after" -ne 1023 ] || [ "$bfmo_off_left_after" -ne 1 ]; } \
        || fail "SELFTEST: expected the worn off-hand pearl spent/gone or its damage moved, saw offhand $bfmo_off_item_after damage $bfmo_off_dmg_after still held (cube $bfmo_before -> $bfmo_after, main held $bfmo_main_held_after damage $bfmo_main_dmg_before -> $bfmo_main_dmg_after, pearls carried $bfmo_count_after)"
    fail "SELFTEST: the inverted both-hands-fresh-main-worn-off assertion passed (exit 1 is the counterfactual)"
fi
[ "$bfmo_after" -eq 0 ] || fail "one click with fresh main + worn off hand left $bfmo_after lights (expected 0: fresh main removes all 3, worn off hand against the emptied cube removes 0)"
[ "$bfmo_main_dmg_after" -eq 3 ] || fail "the main-hand fresh pearl damage is not 3 after the click (saw $bfmo_main_dmg_before -> $bfmo_main_dmg_after; expected 0 -> 3)"
[ "$bfmo_main_held_after" = "$PEARL" ] || fail "the main-hand fresh pearl left the main hand across the click (held $bfmo_main_held_after; expected still held)"
[ "$bfmo_main_left_after" -eq 1021 ] || fail "the worn main-hand pearl does not read durability_left 1021 after the click (saw $bfmo_main_left_after)"
[ "$bfmo_main_max_after" -eq 1024 ] || fail "the worn main-hand pearl does not read max_damage 1024 after the click (saw $bfmo_main_max_after)"
[ "$bfmo_off_item_after" = "$PEARL" ] || fail "the worn off-hand pearl left the off hand across the click (offhand $bfmo_off_item_after damage $bfmo_off_dmg_after; expected still held)"
[ "$bfmo_off_dmg_after" -eq 1023 ] || fail "the worn off-hand pearl's damage moved across the click ($bfmo_off_dmg_before -> $bfmo_off_dmg_after; expected still 1023, no charge on the emptied cube)"
[ "$bfmo_off_left_after" -eq 1 ] || fail "the worn off-hand pearl does not read durability_left 1 after the click (saw $bfmo_off_left_after)"
[ "$bfmo_off_max_after" -eq 1024 ] || fail "the worn off-hand pearl does not read max_damage 1024 after the click (saw $bfmo_off_max_after)"
[ "$bfmo_off_slot_after" -eq 504 ] || fail "the worn off-hand pearl is not at slot 504 after the click (saw slot $bfmo_off_slot_after)"
[ "$bfmo_count_after" -eq 2 ] || fail "pearls carried is not 2 after the click (saw $bfmo_count_after; expected both stacks still held)"
ctl wait 25
bfmo_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bfmo_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bfmo_main_dmg_wait=$(ctl inventory | jq -r '.held.damage // 0')
bfmo_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
bfmo_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
bfmo_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bfmo_after_wait, main held $bfmo_main_held_wait damage $bfmo_main_dmg_wait, offhand $bfmo_off_item_wait damage $bfmo_off_dmg_wait, pearls carried $bfmo_count_wait (no lantern rewrites)"
[ "$bfmo_after_wait" -eq 0 ] || fail "the count moved after the both-hands-fresh-main-worn-off click ($bfmo_after -> $bfmo_after_wait; expected still 0)"
[ "$bfmo_main_held_wait" = "$PEARL" ] || fail "main held moved after the click ($bfmo_main_held_after -> $bfmo_main_held_wait; expected still $PEARL)"
[ "$bfmo_main_dmg_wait" -eq 3 ] || fail "main damage moved after the click ($bfmo_main_dmg_after -> $bfmo_main_dmg_wait; expected still 3)"
[ "$bfmo_off_item_wait" = "$PEARL" ] || fail "offhand moved after the click ($bfmo_off_item_after -> $bfmo_off_item_wait; expected still $PEARL held)"
[ "$bfmo_off_dmg_wait" -eq 1023 ] || fail "offhand damage moved after the click ($bfmo_off_dmg_after -> $bfmo_off_dmg_wait; expected still 1023)"
[ "$bfmo_count_wait" -eq 2 ] || fail "pearls carried moved after the click ($bfmo_count_after -> $bfmo_count_wait; expected still 2)"
ctl command "gamemode creative @a" >/dev/null

# ---- J26. both hands spent main + spent off hand (1024 + 1024@504) --------
# J22 rig (spent main, give [minecraft:damage=1024]) with the J17/J23
# spent off-hand route (`item replace ... weapon.offhand` with
# [minecraft:damage=1024]). Gate FIRST: parse both fixtures pre-click
# exact (main spent 1024 held durability_left 0 / max_damage 1024,
# offhand spent 1024@504 held durability_left 0 / max_damage 1024,
# cube 3, carried 2) in the log before any click, and again after
# `select`. Fixture coercion (either route not arriving parsed-exact)
# fails the gate here as blocked(route) evidence, before any click.
# Expected (J25 Next slice, pure rule applied in order): both stacks
# spent at 1024, so pearl_is_spent removes 0 in both invocations and
# the glue's charges>0 wear write is skipped twice (src/lib.rs:586;
# src/runtime.rs:629-662) — cube 3 -> 3, main damage still 1024 still
# held (durability_left 0, max_damage 1024), offhand damage still
# 1024 still held (durability_left 0, max_damage 1024, slot 504),
# pearls carried 2, still 3/1024/1024/2 after 25 ticks. If
# measurement falsifies this, keep the attempt log as evidence,
# assert the measured behaviour exactly, and record the
# falsification; do not change `src/` (a client-consume glue change
# is an orchestrator decision, not this evidence slice).

say "J26. both hands: spent main pearl (1024) + spent offhand pearl (1024@504), no removal and no write in either hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-spent-spent leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-spent-spent fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bss_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bss_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bss_cube_frozen1 -> $bss_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bss_before" -eq 3 ] || fail "the both-hands-spent-spent fixture is not exactly 3 lights in the pearl cube (saw $bss_before)"
[ "$bss_before" -eq "$bss_cube_frozen1" ] || fail "the both-hands-spent-spent fixture moved before the use: $bss_cube_frozen1 -> $bss_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1024] 1") || fail "item replace spent $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace spent offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1024] 1") || fail "give spent main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give spent main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bss_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
bss_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bss_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bss_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bss_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bss_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bss_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bss_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bss_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bss_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bss_main_held_before damage $bss_main_dmg_before (expected $PEARL 1024 spent, parsed durability_left $bss_main_left_before max_damage $bss_main_max_before); offhand $bss_off_item_before damage $bss_off_dmg_before slot $bss_off_slot_before (expected $PEARL 1024@504 spent, parsed durability_left $bss_off_left_before max_damage $bss_off_max_before); pearls carried $bss_count_before (expected 2); cube $bss_before (expected 3)"
[ "$bss_main_held_before" = "$PEARL" ] || fail "the spent pearl is not the held main-hand item before the click (held $bss_main_held_before; both-hands-spent-spent fixture did not arrive)"
[ "$bss_main_dmg_before" -eq 1024 ] || fail "the spent main-hand pearl fixture did not arrive at damage 1024 (saw $bss_main_dmg_before)"
[ "$bss_main_left_before" -eq 0 ] || fail "the spent main-hand pearl fixture does not read durability_left 0 (saw $bss_main_left_before)"
[ "$bss_main_max_before" -eq 1024 ] || fail "the spent main-hand pearl fixture does not read max_damage 1024 (saw $bss_main_max_before)"
[ "$bss_off_item_before" = "$PEARL" ] || fail "the spent pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand'))"
[ "$bss_off_dmg_before" -eq 1024 ] || fail "the spent off-hand pearl fixture did not arrive at damage 1024 at slot 504 (saw $bss_off_dmg_before)"
[ "$bss_off_left_before" -eq 0 ] || fail "the spent off-hand pearl fixture does not read durability_left 0 (saw $bss_off_left_before)"
[ "$bss_off_max_before" -eq 1024 ] || fail "the spent off-hand pearl fixture does not read max_damage 1024 (saw $bss_off_max_before)"
[ "$bss_off_slot_before" -eq 504 ] || fail "the spent off-hand pearl is not at slot 504 before the click (saw slot $bss_off_slot_before)"
[ "$bss_count_before" -eq 2 ] || fail "both-hands-spent-spent pearls carried is not 2 before the click (saw $bss_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the spent frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bss_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bss_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
bss_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bss_main_max_sel=$(ctl inventory | jq -r '.held.max_damage // -1')
bss_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bss_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bss_off_max_sel=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bss_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bss_off_slot_sel=$(ctl inventory | jq -r '.offhand.slot // -1')
bss_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE after select: main held $bss_main_held_sel damage $bss_main_dmg_sel (expected $PEARL 1024 spent, parsed durability_left $bss_main_left_sel max_damage $bss_main_max_sel); offhand $bss_off_item_sel damage $bss_off_dmg_sel slot $bss_off_slot_sel (expected $PEARL 1024@504 spent, parsed durability_left $bss_off_left_sel max_damage $bss_off_max_sel); pearls carried $bss_count_sel (expected 2); cube $(invisible_lights -15 186 -15 15 216 15) (expected 3)"
[ "$bss_main_held_sel" = "$PEARL" ] || fail "the spent pearl is not held after select (held $bss_main_held_sel)"
[ "$bss_main_dmg_sel" -eq 1024 ] || fail "the main-hand spent pearl damage moved on select ($bss_main_dmg_sel; expected 1024)"
[ "$bss_main_left_sel" -eq 0 ] || fail "the main-hand spent pearl durability_left moved on select ($bss_main_left_sel; expected 0)"
[ "$bss_main_max_sel" -eq 1024 ] || fail "the main-hand spent pearl max_damage moved on select ($bss_main_max_sel; expected 1024)"
[ "$bss_off_item_sel" = "$PEARL" ] || fail "the spent pearl is not in the off hand after select (offhand $bss_off_item_sel)"
[ "$bss_off_dmg_sel" -eq 1024 ] || fail "the off-hand spent pearl damage moved on select ($bss_off_dmg_sel; expected 1024)"
[ "$bss_off_left_sel" -eq 0 ] || fail "the off-hand spent pearl durability_left moved on select ($bss_off_left_sel; expected 0)"
[ "$bss_off_max_sel" -eq 1024 ] || fail "the off-hand spent pearl max_damage moved on select ($bss_off_max_sel; expected 1024)"
[ "$bss_off_slot_sel" -eq 504 ] || fail "the off-hand spent pearl is not at slot 504 after select (saw slot $bss_off_slot_sel)"
[ "$bss_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bss_count_sel; expected 2)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-spent-spent) failed"
ctl wait 4
bss_after=$(invisible_lights -15 186 -15 15 216 15)
bss_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bss_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
bss_main_left_after=$(ctl inventory | jq -r '.held.durability_left // -1')
bss_main_max_after=$(ctl inventory | jq -r '.held.max_damage // -1')
bss_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bss_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bss_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bss_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bss_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bss_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with spent main + spent off hand: pearl-cube lights $bss_before -> $bss_after; main held $bss_main_held_after damage $bss_main_dmg_before -> $bss_main_dmg_after (durability_left $bss_main_left_after, max_damage $bss_main_max_after); offhand $bss_off_item_after damage $bss_off_dmg_before -> $bss_off_dmg_after (durability_left $bss_off_left_after, max_damage $bss_off_max_after, slot $bss_off_slot_after); pearls carried $bss_count_after (expected no removal and no write in either hand: cube 3, main still 1024 held, offhand still 1024 held, carried 2)"
if [ "$SELFTEST" = both-hands-spent-spent ]; then
    # Inverted on purpose: expected no removal and no write in
    # either hand leaves cube 3 with both stacks still held at
    # damage 1024, so expecting a spend (a light removed or a
    # stack touched/gone) MUST fail.
    { [ "$bss_after" -ne 3 ] || [ "$bss_main_held_after" != "$PEARL" ] || [ "$bss_main_dmg_after" -ne 1024 ] || [ "$bss_main_left_after" -ne 0 ] || [ "$bss_off_item_after" != "$PEARL" ] || [ "$bss_off_dmg_after" -ne 1024 ] || [ "$bss_off_left_after" -ne 0 ] || [ "$bss_count_after" -ne 2 ]; } \
        || fail "SELFTEST: expected a spend (a light removed or a stack touched/gone), saw cube $bss_before -> $bss_after, main held $bss_main_held_after damage $bss_main_dmg_after still held, offhand $bss_off_item_after damage $bss_off_dmg_after still held, pearls carried $bss_count_after"
    fail "SELFTEST: the inverted both-hands-spent-spent assertion passed (exit 1 is the counterfactual)"
fi
[ "$bss_after" -eq 3 ] || fail "one click with spent main + spent off hand left $bss_after lights (expected 3: spent stacks remove 0 in both hands)"
[ "$bss_main_dmg_after" -eq 1024 ] || fail "the main-hand spent pearl damage moved across the click ($bss_main_dmg_before -> $bss_main_dmg_after; expected still 1024, no write)"
[ "$bss_main_held_after" = "$PEARL" ] || fail "the main-hand spent pearl left the main hand across the click (held $bss_main_held_after; expected still held)"
[ "$bss_main_left_after" -eq 0 ] || fail "the main-hand spent pearl does not read durability_left 0 after the click (saw $bss_main_left_after)"
[ "$bss_main_max_after" -eq 1024 ] || fail "the main-hand spent pearl does not read max_damage 1024 after the click (saw $bss_main_max_after)"
[ "$bss_off_item_after" = "$PEARL" ] || fail "the spent off-hand pearl left the off hand across the click (offhand $bss_off_item_after damage $bss_off_dmg_after; expected still held)"
[ "$bss_off_dmg_after" -eq 1024 ] || fail "the spent off-hand pearl's damage moved across the click ($bss_off_dmg_before -> $bss_off_dmg_after; expected still 1024, no write)"
[ "$bss_off_left_after" -eq 0 ] || fail "the spent off-hand pearl does not read durability_left 0 after the click (saw $bss_off_left_after)"
[ "$bss_off_max_after" -eq 1024 ] || fail "the spent off-hand pearl does not read max_damage 1024 after the click (saw $bss_off_max_after)"
[ "$bss_off_slot_after" -eq 504 ] || fail "the spent off-hand pearl is not at slot 504 after the click (saw slot $bss_off_slot_after)"
[ "$bss_count_after" -eq 2 ] || fail "pearls carried is not 2 after the click (saw $bss_count_after; expected both stacks still held)"
ctl wait 25
bss_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bss_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bss_main_dmg_wait=$(ctl inventory | jq -r '.held.damage // 0')
bss_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
bss_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
bss_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bss_after_wait, main held $bss_main_held_wait damage $bss_main_dmg_wait, offhand $bss_off_item_wait damage $bss_off_dmg_wait, pearls carried $bss_count_wait (no lantern rewrites)"
[ "$bss_after_wait" -eq 3 ] || fail "the count moved after the both-hands-spent-spent click ($bss_after -> $bss_after_wait; expected still 3)"
[ "$bss_main_held_wait" = "$PEARL" ] || fail "main held moved after the click ($bss_main_held_after -> $bss_main_held_wait; expected still $PEARL)"
[ "$bss_main_dmg_wait" -eq 1024 ] || fail "main damage moved after the click ($bss_main_dmg_after -> $bss_main_dmg_wait; expected still 1024)"
[ "$bss_off_item_wait" = "$PEARL" ] || fail "offhand moved after the click ($bss_off_item_after -> $bss_off_item_wait; expected still $PEARL held)"
[ "$bss_off_dmg_wait" -eq 1024 ] || fail "offhand damage moved after the click ($bss_off_dmg_after -> $bss_off_dmg_wait; expected still 1024)"
[ "$bss_count_wait" -eq 2 ] || fail "pearls carried moved after the click ($bss_count_after -> $bss_count_wait; expected still 2)"
ctl command "gamemode creative @a" >/dev/null

# ---- J27. both hands over-cap main + over-cap off hand (1030 + 1030@504) ----
# J15 rig (over-cap main, give [minecraft:damage=1030]) with the J16
# over-cap off-hand route (`item replace ... weapon.offhand` with
# [minecraft:damage=1030]). Gate FIRST: parse both fixtures pre-click
# exact (main over-cap 1030 held durability_left 0 / max_damage 1024,
# offhand over-cap 1030@504 held durability_left 0 / max_damage 1024,
# cube 3, carried 2) in the log before any click, and again after
# `select`. Fixture coercion (either route not arriving parsed-exact,
# e.g. clamped to 1024) fails the gate here as blocked(route) evidence,
# before any click.
# Expected (J26 Next slice, pure rule applied in order): both stacks
# over-cap at 1030 (> max 1024), so pearl_is_spent removes 0 in both
# invocations and the glue's charges>0 wear write is skipped twice
# (src/lib.rs:586; src/runtime.rs:629-662) — cube 3 -> 3, main damage
# still 1030 still held (durability_left 0, max_damage 1024), offhand
# damage still 1030 still held (durability_left 0, max_damage 1024,
# slot 504), pearls carried 2, still 3/1030/1030/2 after 25 ticks. If
# measurement falsifies this, keep the attempt log as evidence,
# assert the measured behaviour exactly, and record the
# falsification; do not change `src/` (a client-consume glue change
# is an orchestrator decision, not this evidence slice).

say "J27. both hands: over-cap main pearl (1030) + over-cap offhand pearl (1030@504), no removal and no write in either hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-overcap-overcap leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-overcap-overcap fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
boo_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
boo_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $boo_cube_frozen1 -> $boo_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$boo_before" -eq 3 ] || fail "the both-hands-overcap-overcap fixture is not exactly 3 lights in the pearl cube (saw $boo_before)"
[ "$boo_before" -eq "$boo_cube_frozen1" ] || fail "the both-hands-overcap-overcap fixture moved before the use: $boo_cube_frozen1 -> $boo_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1030] 1") || fail "item replace over-cap $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace over-cap offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1030] 1") || fail "give over-cap main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give over-cap main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
boo_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
boo_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
boo_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
boo_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
boo_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
boo_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
boo_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
boo_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
boo_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
boo_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $boo_main_held_before damage $boo_main_dmg_before (expected $PEARL 1030 over-cap, parsed durability_left $boo_main_left_before max_damage $boo_main_max_before); offhand $boo_off_item_before damage $boo_off_dmg_before slot $boo_off_slot_before (expected $PEARL 1030@504 over-cap, parsed durability_left $boo_off_left_before max_damage $boo_off_max_before); pearls carried $boo_count_before (expected 2); cube $boo_before (expected 3)"
[ "$boo_main_held_before" = "$PEARL" ] || fail "the over-cap pearl is not the held main-hand item before the click (held $boo_main_held_before; both-hands-overcap-overcap fixture did not arrive — blocked(route))"
[ "$boo_main_dmg_before" -eq 1030 ] || fail "the over-cap main-hand pearl fixture did not arrive at damage 1030 (saw $boo_main_dmg_before; clamped, rejected or removed by the give path — blocked(route))"
[ "$boo_main_left_before" -eq 0 ] || fail "the over-cap main-hand pearl fixture does not read durability_left 0 (saw $boo_main_left_before — blocked(route))"
[ "$boo_main_max_before" -eq 1024 ] || fail "the over-cap main-hand pearl fixture does not read max_damage 1024 (saw $boo_main_max_before)"
[ "$boo_off_item_before" = "$PEARL" ] || fail "the over-cap pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand') — blocked(route))"
[ "$boo_off_dmg_before" -eq 1030 ] || fail "the over-cap off-hand pearl fixture did not arrive at damage 1030 at slot 504 (saw $boo_off_dmg_before; clamped, rejected or removed by the item-replace path — blocked(route))"
[ "$boo_off_left_before" -eq 0 ] || fail "the over-cap off-hand pearl fixture does not read durability_left 0 (saw $boo_off_left_before — blocked(route))"
[ "$boo_off_max_before" -eq 1024 ] || fail "the over-cap off-hand pearl fixture does not read max_damage 1024 (saw $boo_off_max_before)"
[ "$boo_off_slot_before" -eq 504 ] || fail "the over-cap off-hand pearl is not at slot 504 before the click (saw slot $boo_off_slot_before)"
[ "$boo_count_before" -eq 2 ] || fail "both-hands-overcap-overcap pearls carried is not 2 before the click (saw $boo_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the over-cap frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
boo_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
boo_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
boo_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
boo_main_max_sel=$(ctl inventory | jq -r '.held.max_damage // -1')
boo_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
boo_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
boo_off_max_sel=$(ctl inventory | jq -r '.offhand.max_damage // -1')
boo_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
boo_off_slot_sel=$(ctl inventory | jq -r '.offhand.slot // -1')
boo_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE after select: main held $boo_main_held_sel damage $boo_main_dmg_sel (expected $PEARL 1030 over-cap, parsed durability_left $boo_main_left_sel max_damage $boo_main_max_sel); offhand $boo_off_item_sel damage $boo_off_dmg_sel slot $boo_off_slot_sel (expected $PEARL 1030@504 over-cap, parsed durability_left $boo_off_left_sel max_damage $boo_off_max_sel); pearls carried $boo_count_sel (expected 2); cube $(invisible_lights -15 186 -15 15 216 15) (expected 3)"
[ "$boo_main_held_sel" = "$PEARL" ] || fail "the over-cap pearl is not held after select (held $boo_main_held_sel)"
[ "$boo_main_dmg_sel" -eq 1030 ] || fail "the main-hand over-cap pearl damage moved on select ($boo_main_dmg_sel; expected 1030)"
[ "$boo_main_left_sel" -eq 0 ] || fail "the main-hand over-cap pearl durability_left moved on select ($boo_main_left_sel; expected 0)"
[ "$boo_main_max_sel" -eq 1024 ] || fail "the main-hand over-cap pearl max_damage moved on select ($boo_main_max_sel; expected 1024)"
[ "$boo_off_item_sel" = "$PEARL" ] || fail "the over-cap pearl is not in the off hand after select (offhand $boo_off_item_sel)"
[ "$boo_off_dmg_sel" -eq 1030 ] || fail "the off-hand over-cap pearl damage moved on select ($boo_off_dmg_sel; expected 1030)"
[ "$boo_off_left_sel" -eq 0 ] || fail "the off-hand over-cap pearl durability_left moved on select ($boo_off_left_sel; expected 0)"
[ "$boo_off_max_sel" -eq 1024 ] || fail "the off-hand over-cap pearl max_damage moved on select ($boo_off_max_sel; expected 1024)"
[ "$boo_off_slot_sel" -eq 504 ] || fail "the off-hand over-cap pearl is not at slot 504 after select (saw slot $boo_off_slot_sel)"
[ "$boo_count_sel" -eq 2 ] || fail "pearls carried moved on select ($boo_count_sel; expected 2)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-overcap-overcap) failed"
ctl wait 4
boo_after=$(invisible_lights -15 186 -15 15 216 15)
boo_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
boo_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
boo_main_left_after=$(ctl inventory | jq -r '.held.durability_left // -1')
boo_main_max_after=$(ctl inventory | jq -r '.held.max_damage // -1')
boo_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
boo_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
boo_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
boo_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
boo_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
boo_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with over-cap main + over-cap off hand: pearl-cube lights $boo_before -> $boo_after; main held $boo_main_held_after damage $boo_main_dmg_before -> $boo_main_dmg_after (durability_left $boo_main_left_after, max_damage $boo_main_max_after); offhand $boo_off_item_after damage $boo_off_dmg_before -> $boo_off_dmg_after (durability_left $boo_off_left_after, max_damage $boo_off_max_after, slot $boo_off_slot_after); pearls carried $boo_count_after (expected no removal and no write in either hand: cube 3, main still 1030 held, offhand still 1030 held, carried 2)"
if [ "$SELFTEST" = both-hands-overcap-overcap ]; then
    # Inverted on purpose: expected no removal and no write in
    # either hand leaves cube 3 with both stacks still held at
    # damage 1030, so expecting a spend (a light removed or a
    # stack touched/gone) MUST fail.
    { [ "$boo_after" -ne 3 ] || [ "$boo_main_held_after" != "$PEARL" ] || [ "$boo_main_dmg_after" -ne 1030 ] || [ "$boo_main_left_after" -ne 0 ] || [ "$boo_off_item_after" != "$PEARL" ] || [ "$boo_off_dmg_after" -ne 1030 ] || [ "$boo_off_left_after" -ne 0 ] || [ "$boo_count_after" -ne 2 ]; } \
        || fail "SELFTEST: expected a spend (a light removed or a stack touched/gone), saw cube $boo_before -> $boo_after, main held $boo_main_held_after damage $boo_main_dmg_after still held, offhand $boo_off_item_after damage $boo_off_dmg_after still held, pearls carried $boo_count_after"
    fail "SELFTEST: the inverted both-hands-overcap-overcap assertion passed (exit 1 is the counterfactual)"
fi
[ "$boo_after" -eq 3 ] || fail "one click with over-cap main + over-cap off hand left $boo_after lights (expected 3: over-cap stacks remove 0 in both hands)"
[ "$boo_main_dmg_after" -eq 1030 ] || fail "the main-hand over-cap pearl damage moved across the click ($boo_main_dmg_before -> $boo_main_dmg_after; expected still 1030, not clamped on the use, no write)"
[ "$boo_main_held_after" = "$PEARL" ] || fail "the main-hand over-cap pearl left the main hand across the click (held $boo_main_held_after; expected still held)"
[ "$boo_main_left_after" -eq 0 ] || fail "the main-hand over-cap pearl does not read durability_left 0 after the click (saw $boo_main_left_after)"
[ "$boo_main_max_after" -eq 1024 ] || fail "the main-hand over-cap pearl does not read max_damage 1024 after the click (saw $boo_main_max_after)"
[ "$boo_off_item_after" = "$PEARL" ] || fail "the over-cap off-hand pearl left the off hand across the click (offhand $boo_off_item_after damage $boo_off_dmg_after; expected still held)"
[ "$boo_off_dmg_after" -eq 1030 ] || fail "the over-cap off-hand pearl's damage moved across the click ($boo_off_dmg_before -> $boo_off_dmg_after; expected still 1030, not clamped on the use, no write)"
[ "$boo_off_left_after" -eq 0 ] || fail "the over-cap off-hand pearl does not read durability_left 0 after the click (saw $boo_off_left_after)"
[ "$boo_off_max_after" -eq 1024 ] || fail "the over-cap off-hand pearl does not read max_damage 1024 after the click (saw $boo_off_max_after)"
[ "$boo_off_slot_after" -eq 504 ] || fail "the over-cap off-hand pearl is not at slot 504 after the click (saw slot $boo_off_slot_after)"
[ "$boo_count_after" -eq 2 ] || fail "pearls carried is not 2 after the click (saw $boo_count_after; expected both stacks still held)"
ctl wait 25
boo_after_wait=$(invisible_lights -15 186 -15 15 216 15)
boo_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
boo_main_dmg_wait=$(ctl inventory | jq -r '.held.damage // 0')
boo_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
boo_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
boo_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $boo_after_wait, main held $boo_main_held_wait damage $boo_main_dmg_wait, offhand $boo_off_item_wait damage $boo_off_dmg_wait, pearls carried $boo_count_wait (no lantern rewrites)"
[ "$boo_after_wait" -eq 3 ] || fail "the count moved after the both-hands-overcap-overcap click ($boo_after -> $boo_after_wait; expected still 3)"
[ "$boo_main_held_wait" = "$PEARL" ] || fail "main held moved after the click ($boo_main_held_after -> $boo_main_held_wait; expected still $PEARL)"
[ "$boo_main_dmg_wait" -eq 1030 ] || fail "main damage moved after the click ($boo_main_dmg_after -> $boo_main_dmg_wait; expected still 1030)"
[ "$boo_off_item_wait" = "$PEARL" ] || fail "offhand moved after the click ($boo_off_item_after -> $boo_off_item_wait; expected still $PEARL held)"
[ "$boo_off_dmg_wait" -eq 1030 ] || fail "offhand damage moved after the click ($boo_off_dmg_after -> $boo_off_dmg_wait; expected still 1030)"
[ "$boo_count_wait" -eq 2 ] || fail "pearls carried moved after the click ($boo_count_after -> $boo_count_wait; expected still 2)"
ctl command "gamemode creative @a" >/dev/null

# ---- J28. both hands over-cap main + fresh off hand (1030 + 0@504) ------
# J15/J27 rig (over-cap main, give [minecraft:damage=1030]) with the
# J19/J20 fresh off-hand route (`item replace ... weapon.offhand` with
# [minecraft:damage=0]). Gate FIRST: parse both fixtures pre-click
# exact (main over-cap 1030 held durability_left 0 / max_damage 1024,
# offhand fresh 0@504 held componentless — no damage component, so
# parsed durability_left/max_damage absent, the -1 sentinels of
# J19/J20/J24 — cube 3, carried 2) in the log before any click, and
# again after `select`. Fixture coercion (either route not arriving
# parsed-exact, e.g. the main route clamped to 1024) fails the gate
# here as blocked(route) evidence, before any click; no fixture
# coercion is applied to make it pass.
# Expected (J27 Next slice, pure rule applied in order): the over-cap
# main hand is spent (pearl_is_spent at damage >= max removes 0, so
# the glue's charges>0 wear write at src/lib.rs:586 is skipped there;
# src/runtime.rs:629-662), and the server processes both hands' packets
# in order (J19 measured fall-through; upstream client PASS
# FrozenPearlItem.java:32-33, mirrored at src/lib.rs:552-554), so the
# fresh off hand then removes all 3 — cube 3 -> 0, main damage still
# 1030 still held (durability_left 0, max_damage 1024, no write),
# offhand damage 0 -> 3 still held (durability_left 1021, max_damage
# 1024 once worn, slot 504), pearls carried 2, still 0/1030/3/2 after
# 25 ticks. If measurement falsifies this, keep the attempt log as
# evidence, assert the measured behaviour exactly, and record the
# falsification; do not change `src/` (a client-consume glue change
# is an orchestrator decision, not this evidence slice).

say "J28. both hands: over-cap main pearl (1030) + fresh offhand pearl (0@504), fall-through with no write in the main hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-overcap-main-fresh-off leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-overcap-main-fresh-off fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bomfo_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bomfo_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bomfo_cube_frozen1 -> $bomfo_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bomfo_before" -eq 3 ] || fail "the both-hands-overcap-main-fresh-off fixture is not exactly 3 lights in the pearl cube (saw $bomfo_before)"
[ "$bomfo_before" -eq "$bomfo_cube_frozen1" ] || fail "the both-hands-overcap-main-fresh-off fixture moved before the use: $bomfo_cube_frozen1 -> $bomfo_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=0] 1") || fail "item replace fresh $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace fresh offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1030] 1") || fail "give over-cap main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give over-cap main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bomfo_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
bomfo_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bomfo_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bomfo_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bomfo_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bomfo_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bomfo_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bomfo_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bomfo_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bomfo_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bomfo_main_held_before damage $bomfo_main_dmg_before (expected $PEARL 1030 over-cap, parsed durability_left $bomfo_main_left_before max_damage $bomfo_main_max_before); offhand $bomfo_off_item_before damage $bomfo_off_dmg_before slot $bomfo_off_slot_before (expected $PEARL 0@504 fresh, parsed durability_left/max_damage $bomfo_off_left_before/$bomfo_off_max_before absent for a componentless fresh stack); pearls carried $bomfo_count_before (expected 2); cube $bomfo_before (expected 3)"
[ "$bomfo_main_held_before" = "$PEARL" ] || fail "the over-cap pearl is not the held main-hand item before the click (held $bomfo_main_held_before; both-hands-overcap-main-fresh-off fixture did not arrive — blocked(route))"
[ "$bomfo_main_dmg_before" -eq 1030 ] || fail "the over-cap main-hand pearl fixture did not arrive at damage 1030 (saw $bomfo_main_dmg_before; clamped, rejected or removed by the give path — blocked(route))"
[ "$bomfo_main_left_before" -eq 0 ] || fail "the over-cap main-hand pearl fixture does not read durability_left 0 (saw $bomfo_main_left_before — blocked(route))"
[ "$bomfo_main_max_before" -eq 1024 ] || fail "the over-cap main-hand pearl fixture does not read max_damage 1024 (saw $bomfo_main_max_before — blocked(route))"
[ "$bomfo_off_item_before" = "$PEARL" ] || fail "the fresh pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand') — blocked(route))"
[ "$bomfo_off_dmg_before" -eq 0 ] || fail "the fresh off-hand pearl fixture did not arrive at damage 0 at slot 504 (saw $bomfo_off_dmg_before — blocked(route))"
[ "$bomfo_off_left_before" -eq -1 ] || fail "the fresh off-hand pearl fixture does not read absent durability_left (saw $bomfo_off_left_before; expected -1 sentinel for a componentless fresh stack — blocked(route))"
[ "$bomfo_off_max_before" -eq -1 ] || fail "the fresh off-hand pearl fixture does not read absent max_damage (saw $bomfo_off_max_before; expected -1 sentinel for a componentless fresh stack — blocked(route))"
[ "$bomfo_off_slot_before" -eq 504 ] || fail "the fresh off-hand pearl is not at slot 504 before the click (saw slot $bomfo_off_slot_before — blocked(route))"
[ "$bomfo_count_before" -eq 2 ] || fail "both-hands-overcap-main-fresh-off pearls carried is not 2 before the click (saw $bomfo_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the over-cap frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bomfo_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bomfo_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
bomfo_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bomfo_main_max_sel=$(ctl inventory | jq -r '.held.max_damage // -1')
bomfo_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bomfo_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bomfo_off_max_sel=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bomfo_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bomfo_off_slot_sel=$(ctl inventory | jq -r '.offhand.slot // -1')
bomfo_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
bomfo_cube_sel=$(invisible_lights -15 186 -15 15 216 15)
echo "  GATE after select: main held $bomfo_main_held_sel damage $bomfo_main_dmg_sel (expected $PEARL 1030 over-cap, parsed durability_left $bomfo_main_left_sel max_damage $bomfo_main_max_sel); offhand $bomfo_off_item_sel damage $bomfo_off_dmg_sel slot $bomfo_off_slot_sel (expected $PEARL 0@504 fresh, parsed durability_left/max_damage $bomfo_off_left_sel/$bomfo_off_max_sel absent for a componentless fresh stack); pearls carried $bomfo_count_sel (expected 2); cube $bomfo_cube_sel (expected 3)"
[ "$bomfo_main_held_sel" = "$PEARL" ] || fail "the over-cap pearl is not held after select (held $bomfo_main_held_sel)"
[ "$bomfo_main_dmg_sel" -eq 1030 ] || fail "the main-hand over-cap pearl damage moved on select ($bomfo_main_dmg_sel; expected 1030)"
[ "$bomfo_main_left_sel" -eq 0 ] || fail "the main-hand over-cap pearl durability_left moved on select ($bomfo_main_left_sel; expected 0)"
[ "$bomfo_main_max_sel" -eq 1024 ] || fail "the main-hand over-cap pearl max_damage moved on select ($bomfo_main_max_sel; expected 1024)"
[ "$bomfo_off_item_sel" = "$PEARL" ] || fail "the fresh pearl is not in the off hand after select (offhand $bomfo_off_item_sel)"
[ "$bomfo_off_dmg_sel" -eq 0 ] || fail "the off-hand fresh pearl damage moved on select ($bomfo_off_dmg_sel; expected 0)"
[ "$bomfo_off_left_sel" -eq -1 ] || fail "the off-hand fresh pearl durability_left moved on select ($bomfo_off_left_sel; expected -1 absent)"
[ "$bomfo_off_max_sel" -eq -1 ] || fail "the off-hand fresh pearl max_damage moved on select ($bomfo_off_max_sel; expected -1 absent)"
[ "$bomfo_off_slot_sel" -eq 504 ] || fail "the off-hand fresh pearl is not at slot 504 after select (saw slot $bomfo_off_slot_sel)"
[ "$bomfo_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bomfo_count_sel; expected 2)"
[ "$bomfo_cube_sel" -eq 3 ] || fail "cube moved on select ($bomfo_cube_sel; expected 3)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-overcap-main-fresh-off) failed"
ctl wait 4
bomfo_after=$(invisible_lights -15 186 -15 15 216 15)
bomfo_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bomfo_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
bomfo_main_left_after=$(ctl inventory | jq -r '.held.durability_left // -1')
bomfo_main_max_after=$(ctl inventory | jq -r '.held.max_damage // -1')
bomfo_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bomfo_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bomfo_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bomfo_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bomfo_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bomfo_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with over-cap main + fresh off hand: pearl-cube lights $bomfo_before -> $bomfo_after; main held $bomfo_main_held_after damage $bomfo_main_dmg_before -> $bomfo_main_dmg_after (durability_left $bomfo_main_left_after, max_damage $bomfo_main_max_after); offhand $bomfo_off_item_after damage $bomfo_off_dmg_before -> $bomfo_off_dmg_after (durability_left $bomfo_off_left_after, max_damage $bomfo_off_max_after once worn, slot $bomfo_off_slot_after); pearls carried $bomfo_count_after (expected fall-through with no write in the main hand: cube 0, main still 1030 held, offhand 0 -> 3 still held, carried 2)"
if [ "$SELFTEST" = both-hands-overcap-main-fresh-off ]; then
    # Inverted on purpose: expected fall-through (the fresh off
    # hand acts, 0 -> 3) leaves it untouched at damage 0 only if
    # the main hand consumed the click, so expecting it untouched
    # MUST fail under the expected behaviour.
    [ "$bomfo_off_dmg_after" -eq 0 ] || [ "$bomfo_off_item_after" != "$PEARL" ] \
        || fail "SELFTEST: expected the fresh off-hand pearl untouched (damage 0 still held, no fall-through), saw damage $bomfo_off_dmg_after still offhand $bomfo_off_item_after (cube $bomfo_before -> $bomfo_after, main held $bomfo_main_held_after damage $bomfo_main_dmg_before -> $bomfo_main_dmg_after, pearls carried $bomfo_count_after)"
    fail "SELFTEST: the inverted both-hands-overcap-main-fresh-off assertion passed (exit 1 is the counterfactual)"
fi
[ "$bomfo_after" -eq 0 ] || fail "one click with over-cap main + fresh off hand left $bomfo_after lights (expected 0: over-cap main removes 0 with no write, fresh off hand falls through and removes all 3)"
[ "$bomfo_main_dmg_after" -eq 1030 ] || fail "the main-hand over-cap pearl damage moved across the click ($bomfo_main_dmg_before -> $bomfo_main_dmg_after; expected still 1030, not clamped on the use, no write)"
[ "$bomfo_main_held_after" = "$PEARL" ] || fail "the main-hand over-cap pearl left the main hand across the click (held $bomfo_main_held_after; expected still held)"
[ "$bomfo_main_left_after" -eq 0 ] || fail "the main-hand over-cap pearl does not read durability_left 0 after the click (saw $bomfo_main_left_after)"
[ "$bomfo_main_max_after" -eq 1024 ] || fail "the main-hand over-cap pearl does not read max_damage 1024 after the click (saw $bomfo_main_max_after)"
[ "$bomfo_off_item_after" = "$PEARL" ] || fail "the off-hand fresh pearl left the off hand across the click (offhand $bomfo_off_item_after damage $bomfo_off_dmg_after; expected still held)"
[ "$bomfo_off_dmg_after" -eq 3 ] || fail "the off-hand fresh pearl did not act across the over-cap-main click ($bomfo_off_dmg_before -> $bomfo_off_dmg_after; expected 0 -> 3 fall-through)"
[ "$bomfo_off_left_after" -eq 1021 ] || fail "the worn off-hand pearl does not read durability_left 1021 after acting (saw $bomfo_off_left_after)"
[ "$bomfo_off_max_after" -eq 1024 ] || fail "the worn off-hand pearl does not read max_damage 1024 after acting (saw $bomfo_off_max_after)"
[ "$bomfo_off_slot_after" -eq 504 ] || fail "the off-hand pearl is not at slot 504 after the click (saw slot $bomfo_off_slot_after)"
[ "$bomfo_count_after" -eq 2 ] || fail "pearls carried is not 2 after the click (saw $bomfo_count_after; expected both stacks still held)"
ctl wait 25
bomfo_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bomfo_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bomfo_main_dmg_wait=$(ctl inventory | jq -r '.held.damage // 0')
bomfo_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
bomfo_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
bomfo_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bomfo_after_wait, main held $bomfo_main_held_wait damage $bomfo_main_dmg_wait, offhand $bomfo_off_item_wait damage $bomfo_off_dmg_wait, pearls carried $bomfo_count_wait (no lantern rewrites)"
[ "$bomfo_after_wait" -eq 0 ] || fail "the count moved after the both-hands-overcap-main-fresh-off click ($bomfo_after -> $bomfo_after_wait; expected still 0)"
[ "$bomfo_main_held_wait" = "$PEARL" ] || fail "main held moved after the click ($bomfo_main_held_after -> $bomfo_main_held_wait; expected still $PEARL)"
[ "$bomfo_main_dmg_wait" -eq 1030 ] || fail "main damage moved after the click ($bomfo_main_dmg_after -> $bomfo_main_dmg_wait; expected still 1030)"
[ "$bomfo_off_item_wait" = "$PEARL" ] || fail "offhand moved after the click ($bomfo_off_item_after -> $bomfo_off_item_wait; expected still $PEARL held)"
[ "$bomfo_off_dmg_wait" -eq 3 ] || fail "offhand damage moved after the click ($bomfo_off_dmg_after -> $bomfo_off_dmg_wait; expected still 3)"
[ "$bomfo_count_wait" -eq 2 ] || fail "pearls carried moved after the click ($bomfo_count_after -> $bomfo_count_wait; expected still 2)"
ctl command "gamemode creative @a" >/dev/null

# ---- J29. both hands over-cap main + worn off hand (1030 + 1023@504) -----
# J15/J27/J28 rig (over-cap main, give [minecraft:damage=1030]) with the
# J13/J21/J22 worn off-hand route (`item replace ... weapon.offhand`
# with [minecraft:damage=1023]). Gate FIRST: parse both fixtures
# pre-click exact (main over-cap 1030 held durability_left 0 /
# max_damage 1024, offhand worn 1023@504 held durability_left 1 /
# max_damage 1024, cube 3, carried 2) in the log before any click, and
# again after `select`. Fixture coercion (either route not arriving
# parsed-exact) fails the gate here as blocked(route) evidence, before
# any click; no fixture coercion is applied to make it pass.
# Expected (J28 Next slice, pure rule applied in order): the over-cap
# main hand is spent (pearl_is_spent at damage >= max removes 0, so
# the glue's charges>0 wear write at src/lib.rs:586 is skipped there;
# src/runtime.rs:629-662), and the server processes both hands' packets
# in order (J19 measured fall-through; upstream client PASS
# FrozenPearlItem.java:32-33, mirrored at src/lib.rs:552-554), so the
# worn off hand then removes its last charge — cube 3 -> 2, main
# damage still 1030 still held (durability_left 0, max_damage 1024, no
# write), offhand 1023 -> spent/gone (parsed none), pearls carried 1,
# still 2/1030/none/1 after 25 ticks. If measurement falsifies this,
# keep the attempt log as evidence, assert the measured behaviour
# exactly, and record the falsification; do not change `src/` (a
# client-consume glue change is an orchestrator decision, not this
# evidence slice).

say "J29. both hands: over-cap main pearl (1030) + worn offhand pearl (1023@504), fall-through with no write in the main hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-overcap-main-worn-off leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-overcap-main-worn-off fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bomwo_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bomwo_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bomwo_cube_frozen1 -> $bomwo_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bomwo_before" -eq 3 ] || fail "the both-hands-overcap-main-worn-off fixture is not exactly 3 lights in the pearl cube (saw $bomwo_before)"
[ "$bomwo_before" -eq "$bomwo_cube_frozen1" ] || fail "the both-hands-overcap-main-worn-off fixture moved before the use: $bomwo_cube_frozen1 -> $bomwo_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1023] 1") || fail "item replace worn $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace worn offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1030] 1") || fail "give over-cap main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give over-cap main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bomwo_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
bomwo_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bomwo_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bomwo_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bomwo_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bomwo_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bomwo_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bomwo_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bomwo_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bomwo_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bomwo_main_held_before damage $bomwo_main_dmg_before (expected $PEARL 1030 over-cap, parsed durability_left $bomwo_main_left_before max_damage $bomwo_main_max_before); offhand $bomwo_off_item_before damage $bomwo_off_dmg_before slot $bomwo_off_slot_before (expected $PEARL 1023@504 worn, parsed durability_left $bomwo_off_left_before max_damage $bomwo_off_max_before); pearls carried $bomwo_count_before (expected 2); cube $bomwo_before (expected 3)"
[ "$bomwo_main_held_before" = "$PEARL" ] || fail "the over-cap pearl is not the held main-hand item before the click (held $bomwo_main_held_before; both-hands-overcap-main-worn-off fixture did not arrive — blocked(route))"
[ "$bomwo_main_dmg_before" -eq 1030 ] || fail "the over-cap main-hand pearl fixture did not arrive at damage 1030 (saw $bomwo_main_dmg_before; clamped, rejected or removed by the give path — blocked(route))"
[ "$bomwo_main_left_before" -eq 0 ] || fail "the over-cap main-hand pearl fixture does not read durability_left 0 (saw $bomwo_main_left_before — blocked(route))"
[ "$bomwo_main_max_before" -eq 1024 ] || fail "the over-cap main-hand pearl fixture does not read max_damage 1024 (saw $bomwo_main_max_before — blocked(route))"
[ "$bomwo_off_item_before" = "$PEARL" ] || fail "the worn pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand') — blocked(route))"
[ "$bomwo_off_dmg_before" -eq 1023 ] || fail "the worn off-hand pearl fixture did not arrive at damage 1023 at slot 504 (saw $bomwo_off_dmg_before — blocked(route))"
[ "$bomwo_off_left_before" -eq 1 ] || fail "the worn off-hand pearl fixture does not read durability_left 1 (saw $bomwo_off_left_before — blocked(route))"
[ "$bomwo_off_max_before" -eq 1024 ] || fail "the worn off-hand pearl fixture does not read max_damage 1024 (saw $bomwo_off_max_before — blocked(route))"
[ "$bomwo_off_slot_before" -eq 504 ] || fail "the worn off-hand pearl is not at slot 504 before the click (saw slot $bomwo_off_slot_before — blocked(route))"
[ "$bomwo_count_before" -eq 2 ] || fail "both-hands-overcap-main-worn-off pearls carried is not 2 before the click (saw $bomwo_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the over-cap frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bomwo_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bomwo_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
bomwo_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bomwo_main_max_sel=$(ctl inventory | jq -r '.held.max_damage // -1')
bomwo_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bomwo_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bomwo_off_max_sel=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bomwo_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bomwo_off_slot_sel=$(ctl inventory | jq -r '.offhand.slot // -1')
bomwo_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
bomwo_cube_sel=$(invisible_lights -15 186 -15 15 216 15)
echo "  GATE after select: main held $bomwo_main_held_sel damage $bomwo_main_dmg_sel (expected $PEARL 1030 over-cap, parsed durability_left $bomwo_main_left_sel max_damage $bomwo_main_max_sel); offhand $bomwo_off_item_sel damage $bomwo_off_dmg_sel slot $bomwo_off_slot_sel (expected $PEARL 1023@504 worn, parsed durability_left $bomwo_off_left_sel max_damage $bomwo_off_max_sel); pearls carried $bomwo_count_sel (expected 2); cube $bomwo_cube_sel (expected 3)"
[ "$bomwo_main_held_sel" = "$PEARL" ] || fail "the over-cap pearl is not held after select (held $bomwo_main_held_sel)"
[ "$bomwo_main_dmg_sel" -eq 1030 ] || fail "the main-hand over-cap pearl damage moved on select ($bomwo_main_dmg_sel; expected 1030)"
[ "$bomwo_main_left_sel" -eq 0 ] || fail "the main-hand over-cap pearl durability_left moved on select ($bomwo_main_left_sel; expected 0)"
[ "$bomwo_main_max_sel" -eq 1024 ] || fail "the main-hand over-cap pearl max_damage moved on select ($bomwo_main_max_sel; expected 1024)"
[ "$bomwo_off_item_sel" = "$PEARL" ] || fail "the worn pearl is not in the off hand after select (offhand $bomwo_off_item_sel)"
[ "$bomwo_off_dmg_sel" -eq 1023 ] || fail "the off-hand worn pearl damage moved on select ($bomwo_off_dmg_sel; expected 1023)"
[ "$bomwo_off_left_sel" -eq 1 ] || fail "the off-hand worn pearl durability_left moved on select ($bomwo_off_left_sel; expected 1)"
[ "$bomwo_off_max_sel" -eq 1024 ] || fail "the off-hand worn pearl max_damage moved on select ($bomwo_off_max_sel; expected 1024)"
[ "$bomwo_off_slot_sel" -eq 504 ] || fail "the off-hand worn pearl is not at slot 504 after select (saw slot $bomwo_off_slot_sel)"
[ "$bomwo_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bomwo_count_sel; expected 2)"
[ "$bomwo_cube_sel" -eq 3 ] || fail "cube moved on select ($bomwo_cube_sel; expected 3)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-overcap-main-worn-off) failed"
ctl wait 4
bomwo_after=$(invisible_lights -15 186 -15 15 216 15)
bomwo_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bomwo_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
bomwo_main_left_after=$(ctl inventory | jq -r '.held.durability_left // -1')
bomwo_main_max_after=$(ctl inventory | jq -r '.held.max_damage // -1')
bomwo_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bomwo_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bomwo_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bomwo_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bomwo_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bomwo_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with over-cap main + worn off hand: pearl-cube lights $bomwo_before -> $bomwo_after; main held $bomwo_main_held_after damage $bomwo_main_dmg_before -> $bomwo_main_dmg_after (durability_left $bomwo_main_left_after, max_damage $bomwo_main_max_after); offhand $bomwo_off_item_after damage $bomwo_off_dmg_before -> $bomwo_off_dmg_after (durability_left $bomwo_off_left_after, max_damage $bomwo_off_max_after, slot $bomwo_off_slot_after); pearls carried $bomwo_count_after (expected fall-through with no write in the main hand: cube 2, main still 1030 held, offhand 1023 -> spent/gone none, carried 1)"
if [ "$SELFTEST" = both-hands-overcap-main-worn-off ]; then
    # Inverted on purpose: expected fall-through spends the worn off
    # hand (1023 -> spent/gone, offhand none), so expecting it
    # untouched (damage 1023 still held) MUST fail.
    { [ "$bomwo_off_item_after" = "$PEARL" ] && [ "$bomwo_off_dmg_after" -eq 1023 ]; } \
        || fail "SELFTEST: expected the worn off-hand pearl untouched (damage 1023 still held, no fall-through), saw offhand $bomwo_off_item_after damage $bomwo_off_dmg_after (cube $bomwo_before -> $bomwo_after, main held $bomwo_main_held_after damage $bomwo_main_dmg_before -> $bomwo_main_dmg_after, pearls carried $bomwo_count_after)"
    fail "SELFTEST: the inverted both-hands-overcap-main-worn-off assertion passed (exit 1 is the counterfactual)"
fi
[ "$bomwo_after" -eq 2 ] || fail "one click with over-cap main + worn off hand left $bomwo_after lights (expected 2: over-cap main removes 0 with no write, worn off hand falls through and removes exactly 1)"
[ "$bomwo_main_dmg_after" -eq 1030 ] || fail "the main-hand over-cap pearl damage moved across the click ($bomwo_main_dmg_before -> $bomwo_main_dmg_after; expected still 1030, not clamped on the use, no write)"
[ "$bomwo_main_held_after" = "$PEARL" ] || fail "the main-hand over-cap pearl left the main hand across the click (held $bomwo_main_held_after; expected still held)"
[ "$bomwo_main_left_after" -eq 0 ] || fail "the main-hand over-cap pearl does not read durability_left 0 after the click (saw $bomwo_main_left_after)"
[ "$bomwo_main_max_after" -eq 1024 ] || fail "the main-hand over-cap pearl does not read max_damage 1024 after the click (saw $bomwo_main_max_after)"
[ "$bomwo_off_item_after" = "none" ] || fail "the worn off-hand pearl is not spent/gone after the click (offhand $bomwo_off_item_after damage $bomwo_off_dmg_after; expected none parsed)"
[ "$bomwo_count_after" -eq 1 ] || fail "pearls carried is not 1 after the click (saw $bomwo_count_after; expected main still held, off hand spent/gone)"
ctl wait 25
bomwo_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bomwo_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bomwo_main_dmg_wait=$(ctl inventory | jq -r '.held.damage // 0')
bomwo_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
bomwo_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
bomwo_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bomwo_after_wait, main held $bomwo_main_held_wait damage $bomwo_main_dmg_wait, offhand $bomwo_off_item_wait damage $bomwo_off_dmg_wait, pearls carried $bomwo_count_wait (no lantern rewrites)"
[ "$bomwo_after_wait" -eq 2 ] || fail "the count moved after the both-hands-overcap-main-worn-off click ($bomwo_after -> $bomwo_after_wait; expected still 2)"
[ "$bomwo_main_held_wait" = "$PEARL" ] || fail "main held moved after the click ($bomwo_main_held_after -> $bomwo_main_held_wait; expected still $PEARL)"
[ "$bomwo_main_dmg_wait" -eq 1030 ] || fail "main damage moved after the click ($bomwo_main_dmg_after -> $bomwo_main_dmg_wait; expected still 1030)"
[ "$bomwo_off_item_wait" = "none" ] || fail "offhand moved after the click ($bomwo_off_item_after -> $bomwo_off_item_wait; expected still none)"
[ "$bomwo_count_wait" -eq 1 ] || fail "pearls carried moved after the click ($bomwo_count_after -> $bomwo_count_wait; expected still 1)"
ctl command "gamemode creative @a" >/dev/null

# ---- J30. both hands over-cap main + spent off hand (1030 + 1024@504) -----
# J15/J27/J28/J29 rig (over-cap main, give [minecraft:damage=1030]) with the
# J17/J23 spent off-hand route (`item replace ... weapon.offhand` with
# [minecraft:damage=1024]). Gate FIRST: parse both fixtures pre-click
# exact (main over-cap 1030 held durability_left 0 / max_damage 1024,
# offhand spent 1024@504 held durability_left 0 / max_damage 1024,
# cube 3, carried 2) in the log before any click, and again after
# `select`. Fixture coercion (either route not arriving parsed-exact,
# e.g. the spent off-hand route clamped or removed) fails the gate
# here as blocked(route) evidence, before any click; no fixture
# coercion is applied to make it pass.
# Expected (J29 Next slice, pure rule applied in order): both stacks
# spent (main over-cap at 1030 >= max, offhand at the cap 1024), so
# pearl_is_spent removes 0 in both invocations and the glue's
# charges>0 wear write at src/lib.rs:586 is skipped twice
# (src/runtime.rs:629-662; spent+spent measured at J26, over-cap main
# measured at J28/J29) — cube 3 -> 3, main damage still 1030 still
# held (durability_left 0, max_damage 1024, no write), offhand damage
# still 1024 still held (durability_left 0, max_damage 1024, slot 504),
# pearls carried 2, still 3/1030/1024/2 after 25 ticks. If measurement
# falsifies this, keep the attempt log as evidence, assert the measured
# behaviour exactly, and record the falsification; do not change `src/`
# (a client-consume glue change is an orchestrator decision, not this
# evidence slice).

say "J30. both hands: over-cap main pearl (1030) + spent offhand pearl (1024@504), no removal and no write in either hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-overcap-main-spent-off leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-overcap-main-spent-off fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bomso_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bomso_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bomso_cube_frozen1 -> $bomso_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bomso_before" -eq 3 ] || fail "the both-hands-overcap-main-spent-off fixture is not exactly 3 lights in the pearl cube (saw $bomso_before)"
[ "$bomso_before" -eq "$bomso_cube_frozen1" ] || fail "the both-hands-overcap-main-spent-off fixture moved before the use: $bomso_cube_frozen1 -> $bomso_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1024] 1") || fail "item replace spent $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace spent offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1030] 1") || fail "give over-cap main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give over-cap main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bomso_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
bomso_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bomso_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bomso_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bomso_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bomso_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bomso_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bomso_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bomso_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bomso_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bomso_main_held_before damage $bomso_main_dmg_before (expected $PEARL 1030 over-cap, parsed durability_left $bomso_main_left_before max_damage $bomso_main_max_before); offhand $bomso_off_item_before damage $bomso_off_dmg_before slot $bomso_off_slot_before (expected $PEARL 1024@504 spent, parsed durability_left $bomso_off_left_before max_damage $bomso_off_max_before); pearls carried $bomso_count_before (expected 2); cube $bomso_before (expected 3)"
[ "$bomso_main_held_before" = "$PEARL" ] || fail "the over-cap pearl is not the held main-hand item before the click (held $bomso_main_held_before; both-hands-overcap-main-spent-off fixture did not arrive — blocked(route))"
[ "$bomso_main_dmg_before" -eq 1030 ] || fail "the over-cap main-hand pearl fixture did not arrive at damage 1030 (saw $bomso_main_dmg_before; clamped, rejected or removed by the give path — blocked(route))"
[ "$bomso_main_left_before" -eq 0 ] || fail "the over-cap main-hand pearl fixture does not read durability_left 0 (saw $bomso_main_left_before — blocked(route))"
[ "$bomso_main_max_before" -eq 1024 ] || fail "the over-cap main-hand pearl fixture does not read max_damage 1024 (saw $bomso_main_max_before — blocked(route))"
[ "$bomso_off_item_before" = "$PEARL" ] || fail "the spent pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand') — blocked(route))"
[ "$bomso_off_dmg_before" -eq 1024 ] || fail "the spent off-hand pearl fixture did not arrive at damage 1024 at slot 504 (saw $bomso_off_dmg_before — blocked(route))"
[ "$bomso_off_left_before" -eq 0 ] || fail "the spent off-hand pearl fixture does not read durability_left 0 (saw $bomso_off_left_before — blocked(route))"
[ "$bomso_off_max_before" -eq 1024 ] || fail "the spent off-hand pearl fixture does not read max_damage 1024 (saw $bomso_off_max_before — blocked(route))"
[ "$bomso_off_slot_before" -eq 504 ] || fail "the spent off-hand pearl is not at slot 504 before the click (saw slot $bomso_off_slot_before — blocked(route))"
[ "$bomso_count_before" -eq 2 ] || fail "both-hands-overcap-main-spent-off pearls carried is not 2 before the click (saw $bomso_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the over-cap frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bomso_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bomso_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
bomso_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bomso_main_max_sel=$(ctl inventory | jq -r '.held.max_damage // -1')
bomso_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bomso_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bomso_off_max_sel=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bomso_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bomso_off_slot_sel=$(ctl inventory | jq -r '.offhand.slot // -1')
bomso_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
bomso_cube_sel=$(invisible_lights -15 186 -15 15 216 15)
echo "  GATE after select: main held $bomso_main_held_sel damage $bomso_main_dmg_sel (expected $PEARL 1030 over-cap, parsed durability_left $bomso_main_left_sel max_damage $bomso_main_max_sel); offhand $bomso_off_item_sel damage $bomso_off_dmg_sel slot $bomso_off_slot_sel (expected $PEARL 1024@504 spent, parsed durability_left $bomso_off_left_sel max_damage $bomso_off_max_sel); pearls carried $bomso_count_sel (expected 2); cube $bomso_cube_sel (expected 3)"
[ "$bomso_main_held_sel" = "$PEARL" ] || fail "the over-cap pearl is not held after select (held $bomso_main_held_sel)"
[ "$bomso_main_dmg_sel" -eq 1030 ] || fail "the main-hand over-cap pearl damage moved on select ($bomso_main_dmg_sel; expected 1030)"
[ "$bomso_main_left_sel" -eq 0 ] || fail "the main-hand over-cap pearl durability_left moved on select ($bomso_main_left_sel; expected 0)"
[ "$bomso_main_max_sel" -eq 1024 ] || fail "the main-hand over-cap pearl max_damage moved on select ($bomso_main_max_sel; expected 1024)"
[ "$bomso_off_item_sel" = "$PEARL" ] || fail "the spent pearl is not in the off hand after select (offhand $bomso_off_item_sel)"
[ "$bomso_off_dmg_sel" -eq 1024 ] || fail "the off-hand spent pearl damage moved on select ($bomso_off_dmg_sel; expected 1024)"
[ "$bomso_off_left_sel" -eq 0 ] || fail "the off-hand spent pearl durability_left moved on select ($bomso_off_left_sel; expected 0)"
[ "$bomso_off_max_sel" -eq 1024 ] || fail "the off-hand spent pearl max_damage moved on select ($bomso_off_max_sel; expected 1024)"
[ "$bomso_off_slot_sel" -eq 504 ] || fail "the off-hand spent pearl is not at slot 504 after select (saw slot $bomso_off_slot_sel)"
[ "$bomso_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bomso_count_sel; expected 2)"
[ "$bomso_cube_sel" -eq 3 ] || fail "cube moved on select ($bomso_cube_sel; expected 3)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-overcap-main-spent-off) failed"
ctl wait 4
bomso_after=$(invisible_lights -15 186 -15 15 216 15)
bomso_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bomso_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
bomso_main_left_after=$(ctl inventory | jq -r '.held.durability_left // -1')
bomso_main_max_after=$(ctl inventory | jq -r '.held.max_damage // -1')
bomso_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bomso_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bomso_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bomso_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bomso_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bomso_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with over-cap main + spent off hand: pearl-cube lights $bomso_before -> $bomso_after; main held $bomso_main_held_after damage $bomso_main_dmg_before -> $bomso_main_dmg_after (durability_left $bomso_main_left_after, max_damage $bomso_main_max_after); offhand $bomso_off_item_after damage $bomso_off_dmg_before -> $bomso_off_dmg_after (durability_left $bomso_off_left_after, max_damage $bomso_off_max_after, slot $bomso_off_slot_after); pearls carried $bomso_count_after (expected no removal and no write in either hand: cube 3, main still 1030 held, offhand still 1024 held, carried 2)"
if [ "$SELFTEST" = both-hands-overcap-main-spent-off ]; then
    # Inverted on purpose: expected no removal and no write in
    # either hand leaves cube 3 with main still held at damage
    # 1030 and offhand still held at damage 1024, so expecting a
    # spend (a light removed or a stack touched/gone) MUST fail.
    { [ "$bomso_after" -ne 3 ] || [ "$bomso_main_held_after" != "$PEARL" ] || [ "$bomso_main_dmg_after" -ne 1030 ] || [ "$bomso_main_left_after" -ne 0 ] || [ "$bomso_off_item_after" != "$PEARL" ] || [ "$bomso_off_dmg_after" -ne 1024 ] || [ "$bomso_off_left_after" -ne 0 ] || [ "$bomso_count_after" -ne 2 ]; } \
        || fail "SELFTEST: expected a spend (a light removed or a stack touched/gone), saw cube $bomso_before -> $bomso_after, main held $bomso_main_held_after damage $bomso_main_dmg_after still held, offhand $bomso_off_item_after damage $bomso_off_dmg_after still held, pearls carried $bomso_count_after"
    fail "SELFTEST: the inverted both-hands-overcap-main-spent-off assertion passed (exit 1 is the counterfactual)"
fi
[ "$bomso_after" -eq 3 ] || fail "one click with over-cap main + spent off hand left $bomso_after lights (expected 3: over-cap main and spent off hand each remove 0 in both hands)"
[ "$bomso_main_dmg_after" -eq 1030 ] || fail "the main-hand over-cap pearl damage moved across the click ($bomso_main_dmg_before -> $bomso_main_dmg_after; expected still 1030, not clamped on the use, no write)"
[ "$bomso_main_held_after" = "$PEARL" ] || fail "the main-hand over-cap pearl left the main hand across the click (held $bomso_main_held_after; expected still held)"
[ "$bomso_main_left_after" -eq 0 ] || fail "the main-hand over-cap pearl does not read durability_left 0 after the click (saw $bomso_main_left_after)"
[ "$bomso_main_max_after" -eq 1024 ] || fail "the main-hand over-cap pearl does not read max_damage 1024 after the click (saw $bomso_main_max_after)"
[ "$bomso_off_item_after" = "$PEARL" ] || fail "the spent off-hand pearl left the off hand across the click (offhand $bomso_off_item_after damage $bomso_off_dmg_after; expected still held)"
[ "$bomso_off_dmg_after" -eq 1024 ] || fail "the spent off-hand pearl's damage moved across the click ($bomso_off_dmg_before -> $bomso_off_dmg_after; expected still 1024, no write)"
[ "$bomso_off_left_after" -eq 0 ] || fail "the spent off-hand pearl does not read durability_left 0 after the click (saw $bomso_off_left_after)"
[ "$bomso_off_max_after" -eq 1024 ] || fail "the spent off-hand pearl does not read max_damage 1024 after the click (saw $bomso_off_max_after)"
[ "$bomso_off_slot_after" -eq 504 ] || fail "the spent off-hand pearl is not at slot 504 after the click (saw slot $bomso_off_slot_after)"
[ "$bomso_count_after" -eq 2 ] || fail "pearls carried is not 2 after the click (saw $bomso_count_after; expected both stacks still held)"
ctl wait 25
bomso_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bomso_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bomso_main_dmg_wait=$(ctl inventory | jq -r '.held.damage // 0')
bomso_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
bomso_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
bomso_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bomso_after_wait, main held $bomso_main_held_wait damage $bomso_main_dmg_wait, offhand $bomso_off_item_wait damage $bomso_off_dmg_wait, pearls carried $bomso_count_wait (no lantern rewrites)"
[ "$bomso_after_wait" -eq 3 ] || fail "the count moved after the both-hands-overcap-main-spent-off click ($bomso_after -> $bomso_after_wait; expected still 3)"
[ "$bomso_main_held_wait" = "$PEARL" ] || fail "main held moved after the click ($bomso_main_held_after -> $bomso_main_held_wait; expected still $PEARL)"
[ "$bomso_main_dmg_wait" -eq 1030 ] || fail "main damage moved after the click ($bomso_main_dmg_after -> $bomso_main_dmg_wait; expected still 1030)"
[ "$bomso_off_item_wait" = "$PEARL" ] || fail "offhand moved after the click ($bomso_off_item_after -> $bomso_off_item_wait; expected still $PEARL held)"
[ "$bomso_off_dmg_wait" -eq 1024 ] || fail "offhand damage moved after the click ($bomso_off_dmg_after -> $bomso_off_dmg_wait; expected still 1024)"
[ "$bomso_count_wait" -eq 2 ] || fail "pearls carried moved after the click ($bomso_count_after -> $bomso_count_wait; expected still 2)"
ctl command "gamemode creative @a" >/dev/null


# ---- J31. both hands fresh main + over-cap off hand (0 + 1030@504) ----------
# J18/J24/J25 rig (fresh main, plain componentless give) with the
# J16/J27 over-cap off-hand route (`item replace ... weapon.offhand`
# with [minecraft:damage=1030]). Gate FIRST: parse both fixtures
# pre-click exact (main fresh 0 held componentless, offhand over-cap
# 1030@504 held durability_left 0 / max_damage 1024, cube 3, carried
# 2) in the log before any click, and again after `select`. A fresh
# stack carries no damage component (J19/J20/J24/J25 lesson), so
# parsed inventory reports no durability_left/max_damage fields at
# all for the fresh main stack; those measured absent fields are
# asserted exactly (-1 sentinel). The over-cap off-hand stack reports
# durability_left 0 / max_damage 1024. Fixture coercion (either route
# not arriving parsed-exact, e.g. the off-hand route clamped from
# 1030 to the cap) fails the gate here as blocked(route) evidence,
# before any click; no fixture coercion is applied to make it pass.
# Expected (J30 Next slice, pure rule applied in order): main removes
# all 3 (0 -> 3); the over-cap off hand, processed second against the
# now-empty cube, is spent (pearl_is_spent at damage >= max removes
# 0) so the glue's charges>0 wear write is skipped there
# (src/lib.rs:586; pearl_removals at src/runtime.rs:629-662) — cube
# 3 -> 0, main damage 0 -> 3 still held (now worn: durability_left
# 1021, max_damage 1024), offhand damage still 1030 still held
# (durability_left 0, max_damage 1024, slot 504), pearls carried 2,
# still 0/3/1030/2 after 25 ticks — main-hand consumption only, no
# write in the off hand (fresh main + spent off measured at J18,
# over-cap off hand alone measured at J16/J27). If measurement
# falsifies this, keep the attempt log as evidence, assert the
# measured behaviour exactly, and record the falsification; do not
# change `src/` (a client-consume glue change is an orchestrator
# decision, not this evidence slice).

say "J31. both hands: fresh main pearl (0) + over-cap offhand pearl (1030@504), main-hand consumption with no write in the off hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-fresh-main-overcap-off leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-fresh-main-overcap-off fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bfmoo_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bfmoo_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bfmoo_cube_frozen1 -> $bfmoo_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bfmoo_before" -eq 3 ] || fail "the both-hands-fresh-main-overcap-off fixture is not exactly 3 lights in the pearl cube (saw $bfmoo_before)"
[ "$bfmoo_before" -eq "$bfmoo_cube_frozen1" ] || fail "the both-hands-fresh-main-overcap-off fixture moved before the use: $bfmoo_cube_frozen1 -> $bfmoo_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1030] 1") || fail "item replace over-cap $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace over-cap offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL 1") || fail "give fresh main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give fresh main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bfmoo_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
bfmoo_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bfmoo_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bfmoo_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bfmoo_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bfmoo_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bfmoo_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bfmoo_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bfmoo_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bfmoo_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bfmoo_main_held_before damage $bfmoo_main_dmg_before (expected $PEARL 0 fresh, parsed durability_left/max_damage $bfmoo_main_left_before/$bfmoo_main_max_before absent for a componentless fresh stack); offhand $bfmoo_off_item_before damage $bfmoo_off_dmg_before slot $bfmoo_off_slot_before (expected $PEARL 1030@504 over-cap, parsed durability_left $bfmoo_off_left_before max_damage $bfmoo_off_max_before); pearls carried $bfmoo_count_before (expected 2); cube $bfmoo_before (expected 3)"
[ "$bfmoo_main_held_before" = "$PEARL" ] || fail "the fresh pearl is not the held main-hand item before the click (held $bfmoo_main_held_before; both-hands-fresh-main-overcap-off fixture did not arrive)"
[ "$bfmoo_main_dmg_before" -eq 0 ] || fail "the fresh main-hand pearl fixture did not arrive at damage 0 (saw $bfmoo_main_dmg_before)"
[ "$bfmoo_main_left_before" -eq -1 ] || fail "the fresh main-hand pearl fixture does not read absent durability_left (saw $bfmoo_main_left_before; expected -1 sentinel for a componentless fresh stack)"
[ "$bfmoo_main_max_before" -eq -1 ] || fail "the fresh main-hand pearl fixture does not read absent max_damage (saw $bfmoo_main_max_before; expected -1 sentinel for a componentless fresh stack)"
[ "$bfmoo_off_item_before" = "$PEARL" ] || fail "the over-cap pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand'))"
[ "$bfmoo_off_dmg_before" -eq 1030 ] || fail "the over-cap off-hand pearl fixture did not arrive at damage 1030 at slot 504 (saw $bfmoo_off_dmg_before)"
[ "$bfmoo_off_left_before" -eq 0 ] || fail "the over-cap off-hand pearl fixture does not read durability_left 0 (saw $bfmoo_off_left_before)"
[ "$bfmoo_off_max_before" -eq 1024 ] || fail "the over-cap off-hand pearl fixture does not read max_damage 1024 (saw $bfmoo_off_max_before)"
[ "$bfmoo_off_slot_before" -eq 504 ] || fail "the over-cap off-hand pearl is not at slot 504 before the click (saw slot $bfmoo_off_slot_before)"
[ "$bfmoo_count_before" -eq 2 ] || fail "both-hands-fresh-main-overcap-off pearls carried is not 2 before the click (saw $bfmoo_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the fresh frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bfmoo_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bfmoo_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
bfmoo_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bfmoo_main_max_sel=$(ctl inventory | jq -r '.held.max_damage // -1')
bfmoo_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bfmoo_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bfmoo_off_max_sel=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bfmoo_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bfmoo_off_slot_sel=$(ctl inventory | jq -r '.offhand.slot // -1')
bfmoo_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
bfmoo_cube_sel=$(invisible_lights -15 186 -15 15 216 15)
echo "  GATE after select: main held $bfmoo_main_held_sel damage $bfmoo_main_dmg_sel (expected $PEARL 0 fresh, parsed durability_left/max_damage $bfmoo_main_left_sel/$bfmoo_main_max_sel absent); offhand $bfmoo_off_item_sel damage $bfmoo_off_dmg_sel slot $bfmoo_off_slot_sel (expected $PEARL 1030@504 over-cap, parsed durability_left $bfmoo_off_left_sel max_damage $bfmoo_off_max_sel); pearls carried $bfmoo_count_sel (expected 2); cube $bfmoo_cube_sel (expected 3)"
[ "$bfmoo_main_held_sel" = "$PEARL" ] || fail "the fresh pearl is not held after select (held $bfmoo_main_held_sel)"
[ "$bfmoo_main_dmg_sel" -eq 0 ] || fail "the main-hand fresh pearl damage moved on select ($bfmoo_main_dmg_sel; expected 0)"
[ "$bfmoo_main_left_sel" -eq -1 ] || fail "the main-hand fresh pearl durability_left moved on select ($bfmoo_main_left_sel; expected -1 absent)"
[ "$bfmoo_main_max_sel" -eq -1 ] || fail "the main-hand fresh pearl max_damage moved on select ($bfmoo_main_max_sel; expected -1 absent)"
[ "$bfmoo_off_item_sel" = "$PEARL" ] || fail "the over-cap pearl is not in the off hand after select (offhand $bfmoo_off_item_sel)"
[ "$bfmoo_off_dmg_sel" -eq 1030 ] || fail "the off-hand over-cap pearl damage moved on select ($bfmoo_off_dmg_sel; expected 1030)"
[ "$bfmoo_off_left_sel" -eq 0 ] || fail "the off-hand over-cap pearl durability_left moved on select ($bfmoo_off_left_sel; expected 0)"
[ "$bfmoo_off_max_sel" -eq 1024 ] || fail "the off-hand over-cap pearl max_damage moved on select ($bfmoo_off_max_sel; expected 1024)"
[ "$bfmoo_off_slot_sel" -eq 504 ] || fail "the off-hand over-cap pearl is not at slot 504 after select (saw slot $bfmoo_off_slot_sel)"
[ "$bfmoo_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bfmoo_count_sel; expected 2)"
[ "$bfmoo_cube_sel" -eq 3 ] || fail "cube moved on select ($bfmoo_cube_sel; expected 3)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-fresh-main-overcap-off) failed"
ctl wait 4
bfmoo_after=$(invisible_lights -15 186 -15 15 216 15)
bfmoo_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bfmoo_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
bfmoo_main_left_after=$(ctl inventory | jq -r '.held.durability_left // -1')
bfmoo_main_max_after=$(ctl inventory | jq -r '.held.max_damage // -1')
bfmoo_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bfmoo_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bfmoo_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bfmoo_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bfmoo_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bfmoo_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with fresh main + over-cap off hand: pearl-cube lights $bfmoo_before -> $bfmoo_after; main held $bfmoo_main_held_after damage $bfmoo_main_dmg_before -> $bfmoo_main_dmg_after (durability_left $bfmoo_main_left_after, max_damage $bfmoo_main_max_after once worn); offhand $bfmoo_off_item_after damage $bfmoo_off_dmg_before -> $bfmoo_off_dmg_after (durability_left $bfmoo_off_left_after, max_damage $bfmoo_off_max_after, slot $bfmoo_off_slot_after); pearls carried $bfmoo_count_after (expected main-hand consumption with no write in the off hand: cube 0, main 0 -> 3 still held, offhand still 1030 held, carried 2)"
if [ "$SELFTEST" = both-hands-fresh-main-overcap-off ]; then
    # Inverted on purpose: expected main-hand consumption over the
    # emptied cube leaves the over-cap off hand still held at damage
    # 1030, so expecting it spent/gone, touched or its damage moved
    # (a fall-through spend in the off hand) MUST fail.
    { [ "$bfmoo_off_item_after" != "$PEARL" ] || [ "$bfmoo_off_dmg_after" -ne 1030 ] || [ "$bfmoo_off_left_after" -ne 0 ]; } \
        || fail "SELFTEST: expected the over-cap off-hand pearl spent/gone or its damage moved (fall-through spend), saw offhand $bfmoo_off_item_after damage $bfmoo_off_dmg_after still held (cube $bfmoo_before -> $bfmoo_after, main held $bfmoo_main_held_after damage $bfmoo_main_dmg_before -> $bfmoo_main_dmg_after, pearls carried $bfmoo_count_after)"
    fail "SELFTEST: the inverted both-hands-fresh-main-overcap-off assertion passed (exit 1 is the counterfactual)"
fi
[ "$bfmoo_after" -eq 0 ] || fail "one click with fresh main + over-cap off hand left $bfmoo_after lights (expected 0: fresh main removes all 3, over-cap off hand against the emptied cube removes 0 with no write)"
[ "$bfmoo_main_dmg_after" -eq 3 ] || fail "the main-hand fresh pearl damage is not 3 after the click (saw $bfmoo_main_dmg_before -> $bfmoo_main_dmg_after; expected 0 -> 3)"
[ "$bfmoo_main_held_after" = "$PEARL" ] || fail "the main-hand fresh pearl left the main hand across the click (held $bfmoo_main_held_after; expected still held)"
[ "$bfmoo_main_left_after" -eq 1021 ] || fail "the worn main-hand pearl does not read durability_left 1021 after the click (saw $bfmoo_main_left_after)"
[ "$bfmoo_main_max_after" -eq 1024 ] || fail "the worn main-hand pearl does not read max_damage 1024 after the click (saw $bfmoo_main_max_after)"
[ "$bfmoo_off_item_after" = "$PEARL" ] || fail "the over-cap off-hand pearl left the off hand across the click (offhand $bfmoo_off_item_after damage $bfmoo_off_dmg_after; expected still held)"
[ "$bfmoo_off_dmg_after" -eq 1030 ] || fail "the over-cap off-hand pearl's damage moved across the click ($bfmoo_off_dmg_before -> $bfmoo_off_dmg_after; expected still 1030, no write in the off hand)"
[ "$bfmoo_off_left_after" -eq 0 ] || fail "the over-cap off-hand pearl does not read durability_left 0 after the click (saw $bfmoo_off_left_after)"
[ "$bfmoo_off_max_after" -eq 1024 ] || fail "the over-cap off-hand pearl does not read max_damage 1024 after the click (saw $bfmoo_off_max_after)"
[ "$bfmoo_off_slot_after" -eq 504 ] || fail "the over-cap off-hand pearl is not at slot 504 after the click (saw slot $bfmoo_off_slot_after)"
[ "$bfmoo_count_after" -eq 2 ] || fail "pearls carried is not 2 after the click (saw $bfmoo_count_after; expected both stacks still held)"
ctl wait 25
bfmoo_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bfmoo_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bfmoo_main_dmg_wait=$(ctl inventory | jq -r '.held.damage // 0')
bfmoo_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
bfmoo_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
bfmoo_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bfmoo_after_wait, main held $bfmoo_main_held_wait damage $bfmoo_main_dmg_wait, offhand $bfmoo_off_item_wait damage $bfmoo_off_dmg_wait, pearls carried $bfmoo_count_wait (no lantern rewrites)"
[ "$bfmoo_after_wait" -eq 0 ] || fail "the count moved after the both-hands-fresh-main-overcap-off click ($bfmoo_after -> $bfmoo_after_wait; expected still 0)"
[ "$bfmoo_main_held_wait" = "$PEARL" ] || fail "main held moved after the click ($bfmoo_main_held_after -> $bfmoo_main_held_wait; expected still $PEARL)"
[ "$bfmoo_main_dmg_wait" -eq 3 ] || fail "main damage moved after the click ($bfmoo_main_dmg_after -> $bfmoo_main_dmg_wait; expected still 3)"
[ "$bfmoo_off_item_wait" = "$PEARL" ] || fail "offhand moved after the click ($bfmoo_off_item_after -> $bfmoo_off_item_wait; expected still $PEARL held)"
[ "$bfmoo_off_dmg_wait" -eq 1030 ] || fail "offhand damage moved after the click ($bfmoo_off_dmg_after -> $bfmoo_off_dmg_wait; expected still 1030)"
[ "$bfmoo_count_wait" -eq 2 ] || fail "pearls carried moved after the click ($bfmoo_count_after -> $bfmoo_count_wait; expected still 2)"
ctl command "gamemode creative @a" >/dev/null


# ---- J32. both hands worn main + over-cap off hand (1023 + 1030@504) -----
# J20/J23 rig (worn main, give [minecraft:damage=1023]) with the
# J16/J27/J31 over-cap off-hand route (`item replace ... weapon.offhand`
# with [minecraft:damage=1030]). Gate FIRST: parse both fixtures
# pre-click exact (main worn 1023 held durability_left 1 / max_damage
# 1024, offhand over-cap 1030@504 held durability_left 0 / max_damage
# 1024, cube 3, carried 2) in the log before any click, and again
# after `select` including the cube. Fixture coercion (either route
# not arriving parsed-exact, e.g. the off-hand route clamped from
# 1030 to the cap) fails the gate here as blocked(route) evidence,
# before any click; no fixture coercion is applied to make it pass.
# Expected (J31 Next slice, pure rule applied in order): the worn
# main hand removes exactly 1 and spends (1023 -> spent/gone, held
# none; src/runtime.rs:629-662); the over-cap off hand, processed
# second against the remaining cube, is spent (pearl_is_spent at
# damage >= max removes 0) so the glue's charges>0 wear write is
# skipped there (src/lib.rs:586) — cube 3 -> 2, main held none,
# offhand damage still 1030 still held (durability_left 0,
# max_damage 1024, slot 504), pearls carried 1, still 2/none/1030/1
# after 25 ticks, sequential processing with no write in the off
# hand (worn main + spent off measured at J23, over-cap off hand
# alone measured at J16/J27). If measurement falsifies this, keep
# the attempt log as evidence, assert the measured behaviour
# exactly, and record the falsification; do not change `src/` (a
# client-consume glue change is an orchestrator decision, not this
# evidence slice).

say "J32. both hands: worn main pearl (1023, one charge) + over-cap offhand pearl (1030@504), sequential processing with no write in the off hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-worn-main-overcap-off leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-worn-main-overcap-off fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bwmsoo_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bwmsoo_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bwmsoo_cube_frozen1 -> $bwmsoo_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bwmsoo_before" -eq 3 ] || fail "the both-hands-worn-main-overcap-off fixture is not exactly 3 lights in the pearl cube (saw $bwmsoo_before — blocked(route))"
[ "$bwmsoo_before" -eq "$bwmsoo_cube_frozen1" ] || fail "the both-hands-worn-main-overcap-off fixture moved before the use: $bwmsoo_cube_frozen1 -> $bwmsoo_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1030] 1") || fail "item replace over-cap $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace over-cap offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1023] 1") || fail "give worn main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give worn main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bwmsoo_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
bwmsoo_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bwmsoo_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bwmsoo_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bwmsoo_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bwmsoo_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bwmsoo_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bwmsoo_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bwmsoo_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bwmsoo_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bwmsoo_main_held_before damage $bwmsoo_main_dmg_before (expected $PEARL 1023, durability_left $bwmsoo_main_left_before, max_damage $bwmsoo_main_max_before); offhand $bwmsoo_off_item_before damage $bwmsoo_off_dmg_before slot $bwmsoo_off_slot_before (expected $PEARL 1030@504 over-cap, durability_left $bwmsoo_off_left_before, max_damage $bwmsoo_off_max_before); pearls carried $bwmsoo_count_before (expected 2); cube $bwmsoo_before (expected 3)"
[ "$bwmsoo_main_held_before" = "$PEARL" ] || fail "the worn pearl is not the held main-hand item before the click (held $bwmsoo_main_held_before; both-hands-worn-main-overcap-off fixture did not arrive — blocked(route))"
[ "$bwmsoo_main_dmg_before" -eq 1023 ] || fail "the worn main-hand pearl fixture did not arrive at damage 1023 (saw $bwmsoo_main_dmg_before — blocked(route))"
[ "$bwmsoo_main_left_before" -eq 1 ] || fail "the worn main-hand pearl fixture does not read durability_left 1 (saw $bwmsoo_main_left_before — blocked(route))"
[ "$bwmsoo_main_max_before" -eq 1024 ] || fail "the worn main-hand pearl fixture does not read max_damage 1024 (saw $bwmsoo_main_max_before — blocked(route))"
[ "$bwmsoo_off_item_before" = "$PEARL" ] || fail "the over-cap pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand') — blocked(route))"
[ "$bwmsoo_off_dmg_before" -eq 1030 ] || fail "the over-cap off-hand pearl fixture did not arrive at damage 1030 at slot 504 (saw $bwmsoo_off_dmg_before — blocked(route))"
[ "$bwmsoo_off_left_before" -eq 0 ] || fail "the over-cap off-hand pearl fixture does not read durability_left 0 (saw $bwmsoo_off_left_before — blocked(route))"
[ "$bwmsoo_off_max_before" -eq 1024 ] || fail "the over-cap off-hand pearl fixture does not read max_damage 1024 (saw $bwmsoo_off_max_before — blocked(route))"
[ "$bwmsoo_off_slot_before" -eq 504 ] || fail "the over-cap off-hand pearl is not at slot 504 before the click (saw slot $bwmsoo_off_slot_before — blocked(route))"
[ "$bwmsoo_count_before" -eq 2 ] || fail "both-hands-worn-main-overcap-off pearls carried is not 2 before the click (saw $bwmsoo_count_before — blocked(route))"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the worn frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bwmsoo_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bwmsoo_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
bwmsoo_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bwmsoo_main_max_sel=$(ctl inventory | jq -r '.held.max_damage // -1')
bwmsoo_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bwmsoo_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bwmsoo_off_max_sel=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bwmsoo_off_slot_sel=$(ctl inventory | jq -r '.offhand.slot // -1')
bwmsoo_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bwmsoo_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
bwmsoo_cube_sel=$(invisible_lights -15 186 -15 15 216 15)
echo "  GATE after select: main held $bwmsoo_main_held_sel damage $bwmsoo_main_dmg_sel (expected $PEARL 1023, durability_left $bwmsoo_main_left_sel); offhand $bwmsoo_off_item_sel damage $bwmsoo_off_dmg_sel (expected $PEARL 1030, durability_left $bwmsoo_off_left_sel); pearls carried $bwmsoo_count_sel (expected 2); cube $bwmsoo_cube_sel (expected 3)"
[ "$bwmsoo_main_held_sel" = "$PEARL" ] || fail "the worn pearl is not held after select (held $bwmsoo_main_held_sel)"
[ "$bwmsoo_main_dmg_sel" -eq 1023 ] || fail "the main-hand worn pearl damage moved on select ($bwmsoo_main_dmg_sel; expected 1023)"
[ "$bwmsoo_main_left_sel" -eq 1 ] || fail "the main-hand worn pearl durability_left moved on select ($bwmsoo_main_left_sel; expected 1)"
[ "$bwmsoo_main_max_sel" -eq 1024 ] || fail "the main-hand worn pearl max_damage moved on select ($bwmsoo_main_max_sel; expected 1024)"
[ "$bwmsoo_off_item_sel" = "$PEARL" ] || fail "the over-cap pearl is not in the off hand after select (offhand $bwmsoo_off_item_sel)"
[ "$bwmsoo_off_dmg_sel" -eq 1030 ] || fail "the off-hand over-cap pearl damage moved on select ($bwmsoo_off_dmg_sel; expected 1030)"
[ "$bwmsoo_off_left_sel" -eq 0 ] || fail "the off-hand over-cap pearl durability_left moved on select ($bwmsoo_off_left_sel; expected 0)"
[ "$bwmsoo_off_max_sel" -eq 1024 ] || fail "the off-hand over-cap pearl max_damage moved on select ($bwmsoo_off_max_sel; expected 1024)"
[ "$bwmsoo_off_slot_sel" -eq 504 ] || fail "the off-hand over-cap pearl is not at slot 504 after select (saw slot $bwmsoo_off_slot_sel)"
[ "$bwmsoo_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bwmsoo_count_sel; expected 2)"
[ "$bwmsoo_cube_sel" -eq 3 ] || fail "cube moved on select ($bwmsoo_cube_sel; expected 3)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-worn-main-overcap-off) failed"
ctl wait 4
bwmsoo_after=$(invisible_lights -15 186 -15 15 216 15)
bwmsoo_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bwmsoo_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
bwmsoo_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bwmsoo_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bwmsoo_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bwmsoo_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bwmsoo_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bwmsoo_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with worn main + over-cap off hand: pearl-cube lights $bwmsoo_before -> $bwmsoo_after; main held $bwmsoo_main_held_after damage $bwmsoo_main_dmg_before -> $bwmsoo_main_dmg_after; offhand $bwmsoo_off_item_after damage $bwmsoo_off_dmg_before -> $bwmsoo_off_dmg_after (durability_left $bwmsoo_off_left_after, max_damage $bwmsoo_off_max_after, slot $bwmsoo_off_slot_after); pearls carried $bwmsoo_count_after (expected sequential with over-cap off hand: cube 2, main held none spent/gone, offhand still 1030 held, carried 1)"
if [ "$SELFTEST" = both-hands-worn-main-overcap-off ]; then
    # Inverted on purpose: expected sequential processing leaves the
    # over-cap off hand still held at 1030, so expecting it spent/gone
    # (not held, or damage moved) MUST fail.
    { [ "$bwmsoo_off_item_after" != "$PEARL" ] || [ "$bwmsoo_off_dmg_after" -ne 1030 ]; } \
        || fail "SELFTEST: expected the over-cap off-hand pearl spent/gone (no longer held at 1030), saw offhand $bwmsoo_off_item_after damage $bwmsoo_off_dmg_after still held (cube $bwmsoo_before -> $bwmsoo_after, main held $bwmsoo_main_held_after, pearls carried $bwmsoo_count_after)"
    fail "SELFTEST: the inverted both-hands-worn-main-overcap-off assertion passed (exit 1 is the counterfactual)"
fi
[ "$bwmsoo_after" -eq 2 ] || fail "one click with worn main + over-cap off hand left $bwmsoo_after lights (expected 2: worn main removes exactly 1, over-cap off hand removes 0)"
[ "$bwmsoo_main_held_after" = "none" ] || fail "the worn main-hand pearl is not spent/gone after the click (held $bwmsoo_main_held_after; expected none parsed)"
[ "$bwmsoo_off_item_after" = "$PEARL" ] || fail "the over-cap off-hand pearl left the off hand across the click (offhand $bwmsoo_off_item_after damage $bwmsoo_off_dmg_after; expected still held)"
[ "$bwmsoo_off_dmg_after" -eq 1030 ] || fail "the over-cap off-hand pearl's damage moved across the click ($bwmsoo_off_dmg_before -> $bwmsoo_off_dmg_after; expected still 1030)"
[ "$bwmsoo_off_left_after" -eq 0 ] || fail "the over-cap off-hand pearl does not read durability_left 0 after the click (saw $bwmsoo_off_left_after)"
[ "$bwmsoo_off_max_after" -eq 1024 ] || fail "the over-cap off-hand pearl does not read max_damage 1024 after the click (saw $bwmsoo_off_max_after)"
[ "$bwmsoo_off_slot_after" -eq 504 ] || fail "the over-cap off-hand pearl is not at slot 504 after the click (saw slot $bwmsoo_off_slot_after)"
[ "$bwmsoo_count_after" -eq 1 ] || fail "pearls carried is not 1 after the click (saw $bwmsoo_count_after; expected main spent/gone, over-cap off hand still held)"
ctl wait 25
bwmsoo_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bwmsoo_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bwmsoo_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
bwmsoo_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
bwmsoo_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bwmsoo_after_wait, main held $bwmsoo_main_held_wait, offhand $bwmsoo_off_item_wait damage $bwmsoo_off_dmg_wait, pearls carried $bwmsoo_count_wait (no lantern rewrites)"
[ "$bwmsoo_after_wait" -eq 2 ] || fail "the count moved after the both-hands-worn-main-overcap-off click ($bwmsoo_after -> $bwmsoo_after_wait; expected still 2)"
[ "$bwmsoo_main_held_wait" = "none" ] || fail "main held moved after the click ($bwmsoo_main_held_after -> $bwmsoo_main_held_wait; expected still none)"
[ "$bwmsoo_off_item_wait" = "$PEARL" ] || fail "offhand moved after the click ($bwmsoo_off_item_after -> $bwmsoo_off_item_wait; expected still $PEARL held)"
[ "$bwmsoo_off_dmg_wait" -eq 1030 ] || fail "offhand damage moved after the click ($bwmsoo_off_dmg_after -> $bwmsoo_off_dmg_wait; expected still 1030)"
[ "$bwmsoo_count_wait" -eq 1 ] || fail "pearls carried moved after the click ($bwmsoo_count_after -> $bwmsoo_count_wait; expected still 1)"
ctl command "gamemode creative @a" >/dev/null


# ---- J33. both hands spent main + over-cap off hand (1024 + 1030@504) -----
# J26 rig (spent main, give [minecraft:damage=1024]) with the
# J16/J27/J31/J32 over-cap off-hand route (`item replace ...
# weapon.offhand` with [minecraft:damage=1030]). Gate FIRST: parse
# both fixtures pre-click exact (main spent 1024 held durability_left
# 0 / max_damage 1024, offhand over-cap 1030@504 held durability_left
# 0 / max_damage 1024, cube 3, carried 2) in the log before any
# click, and again after `select` including the cube. Fixture
# coercion (either route not arriving parsed-exact, e.g. the off-hand
# route clamped from 1030 to the cap) fails the gate here as
# blocked(route) evidence, before any click; no fixture coercion is
# applied to make it pass.
# Expected (J32 Next slice, pure rule applied in order): both stacks
# spent (main at the cap 1024, offhand over-cap at 1030 >= max), so
# pearl_is_spent removes 0 in both invocations and the glue's
# charges>0 wear write is skipped twice (src/lib.rs:586;
# src/runtime.rs:629-662; spent+spent measured at J26, over-cap off
# hand alone measured at J16/J27/J31/J32) — cube 3 -> 3, main damage
# still 1024 still held (durability_left 0, max_damage 1024), offhand
# damage still 1030 still held (durability_left 0, max_damage 1024,
# slot 504), pearls carried 2, still 3/1024/1030/2 after 25 ticks.
# This completes the 4x4 both-hands matrix over damage values
# {0, 1023, 1024, 1030} in both hands (J18-J32). If measurement
# falsifies this, keep the attempt log as evidence, assert the
# measured behaviour exactly, and record the falsification; do not
# change `src/` (a client-consume glue change is an orchestrator
# decision, not this evidence slice).

say "J33. both hands: spent main pearl (1024) + over-cap offhand pearl (1030@504), no removal and no write in either hand"
ctl command "difficulty peaceful" >/dev/null
build_room 0 0 200 minecraft:stone
ctl tp 0.5 201 0.5 >/dev/null
ctl wait 20
[ "$(block_id 0 200 0)" = "minecraft:stone" ] || fail "arena A was not loaded for the both-hands-spent-main-overcap-off leg"
[ "$(block_id 0 201 0)" != "$FLARE" ] || fail "a live lantern occupies the both-hands-spent-main-overcap-off fixture cell ($(block_id 0 201 0))"
ctl command "setblock -2 201 0 $LIGHT" >/dev/null
ctl command "setblock -3 201 0 $LIGHT" >/dev/null
ctl command "setblock -4 201 0 $LIGHT" >/dev/null
ctl wait 5
bsmoo_cube_frozen1=$(invisible_lights -15 186 -15 15 216 15)
ctl wait 25
bsmoo_before=$(invisible_lights -15 186 -15 15 216 15)
echo "  fixture: pearl-cube lights $bsmoo_cube_frozen1 -> $bsmoo_before over 25 ticks (no lantern in the box, so nothing rewrites the fixture)"
[ "$bsmoo_before" -eq 3 ] || fail "the both-hands-spent-main-overcap-off fixture is not exactly 3 lights in the pearl cube (saw $bsmoo_before — blocked(route))"
[ "$bsmoo_before" -eq "$bsmoo_cube_frozen1" ] || fail "the both-hands-spent-main-overcap-off fixture moved before the use: $bsmoo_cube_frozen1 -> $bsmoo_before"
ctl command "gamemode survival @a" >/dev/null
ctl command "clear @a" >/dev/null
ctl wait 3
replace_reply=$(ctl command "item replace entity @a weapon.offhand with $PEARL[minecraft:damage=1030] 1") || fail "item replace over-cap $PEARL into the off hand failed: $replace_reply"
ctl wait 10
echo "  item replace over-cap offhand: $replace_reply"
give_reply=$(ctl command "give @a $PEARL[minecraft:damage=1024] 1") || fail "give spent main-hand $PEARL failed: $give_reply"
ctl wait 10
echo "  give spent main: $give_reply"
echo "  offhand before: $(ctl inventory | jq -c '.offhand')"
echo "  hotbar pearls before: $(ctl inventory | jq -c --arg i "$PEARL" '[.hotbar[]? | select(.item == $i)]')"
echo "  held before: $(ctl inventory | jq -c '.held')"
bsmoo_main_dmg_before=$(ctl inventory | jq -r '.held.damage // 0')
bsmoo_main_held_before=$(ctl inventory | jq -r '.held.item // "none"')
bsmoo_main_left_before=$(ctl inventory | jq -r '.held.durability_left // -1')
bsmoo_main_max_before=$(ctl inventory | jq -r '.held.max_damage // -1')
bsmoo_off_dmg_before=$(ctl inventory | jq -r '.offhand.damage // 0')
bsmoo_off_left_before=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bsmoo_off_max_before=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bsmoo_off_item_before=$(ctl inventory | jq -r '.offhand.item // "none"')
bsmoo_off_slot_before=$(ctl inventory | jq -r '.offhand.slot // -1')
bsmoo_count_before=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  GATE both hands before the click: main held $bsmoo_main_held_before damage $bsmoo_main_dmg_before (expected $PEARL 1024 spent, parsed durability_left $bsmoo_main_left_before max_damage $bsmoo_main_max_before); offhand $bsmoo_off_item_before damage $bsmoo_off_dmg_before slot $bsmoo_off_slot_before (expected $PEARL 1030@504 over-cap, parsed durability_left $bsmoo_off_left_before max_damage $bsmoo_off_max_before); pearls carried $bsmoo_count_before (expected 2); cube $bsmoo_before (expected 3)"
[ "$bsmoo_main_held_before" = "$PEARL" ] || fail "the spent pearl is not the held main-hand item before the click (held $bsmoo_main_held_before; both-hands-spent-main-overcap-off fixture did not arrive — blocked(route))"
[ "$bsmoo_main_dmg_before" -eq 1024 ] || fail "the spent main-hand pearl fixture did not arrive at damage 1024 (saw $bsmoo_main_dmg_before — blocked(route))"
[ "$bsmoo_main_left_before" -eq 0 ] || fail "the spent main-hand pearl fixture does not read durability_left 0 (saw $bsmoo_main_left_before — blocked(route))"
[ "$bsmoo_main_max_before" -eq 1024 ] || fail "the spent main-hand pearl fixture does not read max_damage 1024 (saw $bsmoo_main_max_before — blocked(route))"
[ "$bsmoo_off_item_before" = "$PEARL" ] || fail "the over-cap pearl is not in the off hand before the click ($(ctl inventory | jq -c '.offhand') — blocked(route))"
[ "$bsmoo_off_dmg_before" -eq 1030 ] || fail "the over-cap off-hand pearl fixture did not arrive at damage 1030 at slot 504 (saw $bsmoo_off_dmg_before — blocked(route))"
[ "$bsmoo_off_left_before" -eq 0 ] || fail "the over-cap off-hand pearl fixture does not read durability_left 0 (saw $bsmoo_off_left_before — blocked(route))"
[ "$bsmoo_off_max_before" -eq 1024 ] || fail "the over-cap off-hand pearl fixture does not read max_damage 1024 (saw $bsmoo_off_max_before — blocked(route))"
[ "$bsmoo_off_slot_before" -eq 504 ] || fail "the over-cap off-hand pearl is not at slot 504 before the click (saw slot $bsmoo_off_slot_before — blocked(route))"
[ "$bsmoo_count_before" -eq 2 ] || fail "both-hands-spent-main-overcap-off pearls carried is not 2 before the click (saw $bsmoo_count_before)"
pearl_slot=$(ctl inventory | jq -r --arg i "$PEARL" '[.hotbar[] | select(.item == $i) | .slot][0] // empty')
[ -n "$pearl_slot" ] || fail "the spent frozen pearl is not in the hotbar after give"
pearl_slot=$((pearl_slot + 1))
ctl select "$pearl_slot" >/dev/null || fail "select slot $pearl_slot failed"
ctl wait 4
bsmoo_main_held_sel=$(ctl inventory | jq -r '.held.item // "none"')
bsmoo_main_dmg_sel=$(ctl inventory | jq -r '.held.damage // 0')
bsmoo_main_left_sel=$(ctl inventory | jq -r '.held.durability_left // -1')
bsmoo_main_max_sel=$(ctl inventory | jq -r '.held.max_damage // -1')
bsmoo_off_dmg_sel=$(ctl inventory | jq -r '.offhand.damage // 0')
bsmoo_off_left_sel=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bsmoo_off_max_sel=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bsmoo_off_item_sel=$(ctl inventory | jq -r '.offhand.item // "none"')
bsmoo_off_slot_sel=$(ctl inventory | jq -r '.offhand.slot // -1')
bsmoo_count_sel=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
bsmoo_cube_sel=$(invisible_lights -15 186 -15 15 216 15)
echo "  GATE after select: main held $bsmoo_main_held_sel damage $bsmoo_main_dmg_sel (expected $PEARL 1024 spent, parsed durability_left $bsmoo_main_left_sel max_damage $bsmoo_main_max_sel); offhand $bsmoo_off_item_sel damage $bsmoo_off_dmg_sel slot $bsmoo_off_slot_sel (expected $PEARL 1030@504 over-cap, parsed durability_left $bsmoo_off_left_sel max_damage $bsmoo_off_max_sel); pearls carried $bsmoo_count_sel (expected 2); cube $bsmoo_cube_sel (expected 3)"
[ "$bsmoo_main_held_sel" = "$PEARL" ] || fail "the spent pearl is not held after select (held $bsmoo_main_held_sel)"
[ "$bsmoo_main_dmg_sel" -eq 1024 ] || fail "the main-hand spent pearl damage moved on select ($bsmoo_main_dmg_sel; expected 1024)"
[ "$bsmoo_main_left_sel" -eq 0 ] || fail "the main-hand spent pearl durability_left moved on select ($bsmoo_main_left_sel; expected 0)"
[ "$bsmoo_main_max_sel" -eq 1024 ] || fail "the main-hand spent pearl max_damage moved on select ($bsmoo_main_max_sel; expected 1024)"
[ "$bsmoo_off_item_sel" = "$PEARL" ] || fail "the over-cap pearl is not in the off hand after select (offhand $bsmoo_off_item_sel)"
[ "$bsmoo_off_dmg_sel" -eq 1030 ] || fail "the off-hand over-cap pearl damage moved on select ($bsmoo_off_dmg_sel; expected 1030)"
[ "$bsmoo_off_left_sel" -eq 0 ] || fail "the off-hand over-cap pearl durability_left moved on select ($bsmoo_off_left_sel; expected 0)"
[ "$bsmoo_off_max_sel" -eq 1024 ] || fail "the off-hand over-cap pearl max_damage moved on select ($bsmoo_off_max_sel; expected 1024)"
[ "$bsmoo_off_slot_sel" -eq 504 ] || fail "the off-hand over-cap pearl is not at slot 504 after select (saw slot $bsmoo_off_slot_sel)"
[ "$bsmoo_count_sel" -eq 2 ] || fail "pearls carried moved on select ($bsmoo_count_sel; expected 2)"
[ "$bsmoo_cube_sel" -eq 3 ] || fail "cube moved on select ($bsmoo_cube_sel; expected 3)"
ctl use-item >/dev/null || fail "ctl use-item (both-hands-spent-main-overcap-off) failed"
ctl wait 4
bsmoo_after=$(invisible_lights -15 186 -15 15 216 15)
bsmoo_main_held_after=$(ctl inventory | jq -r '.held.item // "none"')
bsmoo_main_dmg_after=$(ctl inventory | jq -r '.held.damage // 0')
bsmoo_main_left_after=$(ctl inventory | jq -r '.held.durability_left // -1')
bsmoo_main_max_after=$(ctl inventory | jq -r '.held.max_damage // -1')
bsmoo_off_dmg_after=$(ctl inventory | jq -r '.offhand.damage // 0')
bsmoo_off_left_after=$(ctl inventory | jq -r '.offhand.durability_left // -1')
bsmoo_off_max_after=$(ctl inventory | jq -r '.offhand.max_damage // -1')
bsmoo_off_item_after=$(ctl inventory | jq -r '.offhand.item // "none"')
bsmoo_off_slot_after=$(ctl inventory | jq -r '.offhand.slot // -1')
bsmoo_count_after=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  after one click with spent main + over-cap off hand: pearl-cube lights $bsmoo_before -> $bsmoo_after; main held $bsmoo_main_held_after damage $bsmoo_main_dmg_before -> $bsmoo_main_dmg_after (durability_left $bsmoo_main_left_after, max_damage $bsmoo_main_max_after); offhand $bsmoo_off_item_after damage $bsmoo_off_dmg_before -> $bsmoo_off_dmg_after (durability_left $bsmoo_off_left_after, max_damage $bsmoo_off_max_after, slot $bsmoo_off_slot_after); pearls carried $bsmoo_count_after (expected no removal and no write in either hand: cube 3, main still 1024 held, offhand still 1030 held, carried 2)"
if [ "$SELFTEST" = both-hands-spent-main-overcap-off ]; then
    # Inverted on purpose: expected no removal and no write in
    # either hand leaves cube 3 with both stacks still held at
    # damage 1024, so expecting a spend (a light removed or a
    # stack touched/gone) MUST fail.
    { [ "$bsmoo_after" -ne 3 ] || [ "$bsmoo_main_held_after" != "$PEARL" ] || [ "$bsmoo_main_dmg_after" -ne 1024 ] || [ "$bsmoo_main_left_after" -ne 0 ] || [ "$bsmoo_off_item_after" != "$PEARL" ] || [ "$bsmoo_off_dmg_after" -ne 1030 ] || [ "$bsmoo_off_left_after" -ne 0 ] || [ "$bsmoo_count_after" -ne 2 ]; } \
        || fail "SELFTEST: expected a spend (a light removed or a stack touched/gone), saw cube $bsmoo_before -> $bsmoo_after, main held $bsmoo_main_held_after damage $bsmoo_main_dmg_after still held, offhand $bsmoo_off_item_after damage $bsmoo_off_dmg_after still held, pearls carried $bsmoo_count_after"
    fail "SELFTEST: the inverted both-hands-spent-main-overcap-off assertion passed (exit 1 is the counterfactual)"
fi
[ "$bsmoo_after" -eq 3 ] || fail "one click with spent main + over-cap off hand left $bsmoo_after lights (expected 3: spent stacks remove 0 in both hands)"
[ "$bsmoo_main_dmg_after" -eq 1024 ] || fail "the main-hand spent pearl damage moved across the click ($bsmoo_main_dmg_before -> $bsmoo_main_dmg_after; expected still 1024, no write)"
[ "$bsmoo_main_held_after" = "$PEARL" ] || fail "the main-hand spent pearl left the main hand across the click (held $bsmoo_main_held_after; expected still held)"
[ "$bsmoo_main_left_after" -eq 0 ] || fail "the main-hand spent pearl does not read durability_left 0 after the click (saw $bsmoo_main_left_after)"
[ "$bsmoo_main_max_after" -eq 1024 ] || fail "the main-hand spent pearl does not read max_damage 1024 after the click (saw $bsmoo_main_max_after)"
[ "$bsmoo_off_item_after" = "$PEARL" ] || fail "the over-cap off-hand pearl left the off hand across the click (offhand $bsmoo_off_item_after damage $bsmoo_off_dmg_after; expected still held)"
[ "$bsmoo_off_dmg_after" -eq 1030 ] || fail "the over-cap off-hand pearl's damage moved across the click ($bsmoo_off_dmg_before -> $bsmoo_off_dmg_after; expected still 1030, no write)"
[ "$bsmoo_off_left_after" -eq 0 ] || fail "the over-cap off-hand pearl does not read durability_left 0 after the click (saw $bsmoo_off_left_after)"
[ "$bsmoo_off_max_after" -eq 1024 ] || fail "the over-cap off-hand pearl does not read max_damage 1024 after the click (saw $bsmoo_off_max_after)"
[ "$bsmoo_off_slot_after" -eq 504 ] || fail "the over-cap off-hand pearl is not at slot 504 after the click (saw slot $bsmoo_off_slot_after)"
[ "$bsmoo_count_after" -eq 2 ] || fail "pearls carried is not 2 after the click (saw $bsmoo_count_after; expected both stacks still held)"
ctl wait 25
bsmoo_after_wait=$(invisible_lights -15 186 -15 15 216 15)
bsmoo_main_held_wait=$(ctl inventory | jq -r '.held.item // "none"')
bsmoo_main_dmg_wait=$(ctl inventory | jq -r '.held.damage // 0')
bsmoo_off_item_wait=$(ctl inventory | jq -r '.offhand.item // "none"')
bsmoo_off_dmg_wait=$(ctl inventory | jq -r '.offhand.damage // 0')
bsmoo_count_wait=$(ctl inventory | jq -r --arg i "$PEARL" '.counts[$i] // 0')
echo "  25 ticks after: cube $bsmoo_after_wait, main held $bsmoo_main_held_wait damage $bsmoo_main_dmg_wait, offhand $bsmoo_off_item_wait damage $bsmoo_off_dmg_wait, pearls carried $bsmoo_count_wait (no lantern rewrites)"
[ "$bsmoo_after_wait" -eq 3 ] || fail "the count moved after the both-hands-spent-main-overcap-off click ($bsmoo_after -> $bsmoo_after_wait; expected still 3)"
[ "$bsmoo_main_held_wait" = "$PEARL" ] || fail "main held moved after the click ($bsmoo_main_held_after -> $bsmoo_main_held_wait; expected still $PEARL)"
[ "$bsmoo_main_dmg_wait" -eq 1024 ] || fail "main damage moved after the click ($bsmoo_main_dmg_after -> $bsmoo_main_dmg_wait; expected still 1024)"
[ "$bsmoo_off_item_wait" = "$PEARL" ] || fail "offhand moved after the click ($bsmoo_off_item_after -> $bsmoo_off_item_wait; expected still $PEARL held)"
[ "$bsmoo_off_dmg_wait" -eq 1030 ] || fail "offhand damage moved after the click ($bsmoo_off_dmg_after -> $bsmoo_off_dmg_wait; expected still 1030)"
[ "$bsmoo_count_wait" -eq 2 ] || fail "pearls carried moved after the click ($bsmoo_count_after -> $bsmoo_count_wait; expected still 2)"
ctl command "gamemode creative @a" >/dev/null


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
LIST_WINDOW=""
for _ in $(seq 1 20); do
    LIST_WINDOW=$(gctl messages 12 | jq -r '.chat[]' 2>/dev/null || true)
    LIST_REPLY=$(grep -m1 -iE 'players online|unknown|permission|operators only' <<<"$LIST_WINDOW" || true)
    [ -n "$LIST_REPLY" ] && break
    sleep 1
done
echo "  the level-0 guest runs /list: ${LIST_REPLY:-<none>}"
# /list is the pin's policy for a guest: at 7ec3f5b guest command access
# gates it (lan_actions/commands.rs; 11cd443 had no such gate), so it is
# recorded, not asserted. /me below is the liveness assertion that does not
# depend on that policy.
gctl command "/me probe" >/dev/null
ME_REPLY=""
for _ in $(seq 1 20); do
    ME_REPLY=$(gctl messages 6 | jq -r '.chat[]' 2>/dev/null | grep -m1 'probe' || true)
    [ -n "$ME_REPLY" ] && break
    sleep 1
done
echo "  the level-0 guest runs /me probe: ${ME_REPLY:-<none>}"
[ -n "$ME_REPLY" ] \
    || fail "the level-0 guest cannot run /me, so a refusal below would prove nothing (list window: $(tr '\n' ' ' <<<"$LIST_WINDOW"))"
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
# Either verb is the bare-file form: the read fails at load, but a 100-tick
# prune flush before this readout overwrites the single stored problem with
# the write failure (both via the one `file_problem` formatter, bare name,
# no host path — the path-leak case below still guards that). Measured:
# attempt 1 of the worn-pearl run read `write lights.tsv: Is a directory`
# after a full J12-green prefix; earlier runs read the `read` form.
echo "$authz_problem" | grep -qE '^torchmaster: last problem: (read|write) lights\.tsv: ' \
    || fail "the problem line is not the bare-file form: $authz_problem"
case "$authz_problem" in
    *"/home/"*|*".sock"*|*"$SCRATCH"*) fail "the problem line leaked a host path: $authz_problem" ;;
esac
rmdir "$SCRATCH/saves/TorchmasterR9/torchmaster/lights.tsv" 2>/dev/null || true

echo "PASS: control=$control_hostile, torch=$torch_hostile, outside=$outside_hostile, after_break=$returned_hostile monsters; lamp_control=$control_bats, lamp=$lamp_bats, lamp_outside=$outside_bats bats, lamp_box_monsters=$lamp_hostile; drops torch=$torch_drop lamp=$lamp_drop control=$control_drop; flare=$flare_count lights, after break $after_flare, stone control $stone_lights; pearl $pearl_before -> $pearl_after lights for damage $dmg_before -> $dmg_after, vanilla cell $standby -> $standby_after for damage $dmg_diff; spawner $spawner_lit -> $spawner_dark zombies beside a lit lantern; phantom $control_phantoms -> $torch_phantoms near an insomniac player and lamp_phantom=$lamp_phantoms (dread lamp); siege $control_siege -> $torch_siege (mega torch) and lamp_siege=$lamp_siege (dread lamp) zombies in the village; restart persistence $restart_before -> $restart_after lights after relaunch, $restart_cleaned after breaking the relaunched lantern; restart veto inbox=$persist_veto_inbox far=$persist_veto_outside monsters after relaunch; restart torch bats=$persist_torch_bats in box A with only the megatorch registered after relaunch (mobs $persist_torch_bats_mobs at bat arrival); restart lamp veto inbox=$persist_lamp_bats far=$persist_lamp_outside bats after second relaunch; restart lamp monsters=$persist_lamp_mobs in box A with only the lamp registered after second relaunch; restart torch phantom=$persist_torch_phantom in two 5200-tick windows after a further relaunch (first $persist_torch_phantom_window1, control $control_phantoms); restart lamp phantom=$persist_lamp_phantom within a 5200-tick window after a further relaunch (control $control_phantoms); restart torch siege=$persist_torch_siege in the 1800-tick window after a further relaunch (control $control_siege); restart lamp siege=$persist_lamp_siege within the three-window (900-tick) discipline after one more relaunch (control $control_siege); restart spawner lit=$persist_spawner_lit_post vs dark pre=$persist_spawner_dark_pre post=$persist_spawner_dark_post zombies in the G 400-tick windows after one more relaunch (pre-restart lit $persist_spawner_lit_pre, children $persist_spawner_children_pre -> $persist_spawner_children_post); persist-pearl restored box=$persist_pearl_restored (before $persist_pearl_before) cube $persist_pearl_cube -> $persist_pearl_after lights for damage $pp_dmg_before -> $pp_dmg_after, vanilla-cell differential cube $pp_standby -> $pp_standby_after for damage $pp_dmg_diff; worn-pearl cube $worn_before -> $worn_after lights for damage $worn_dmg_before -> spent (pearls carried $worn_count_after, held $worn_held_after), still $worn_after_wait after 25 ticks, fresh differential cube $worn_fresh_before -> $worn_fresh_after for damage $worn_fresh_dmg_before -> $worn_fresh_dmg_after; worn-offhand cube $woff_before -> $woff_after lights for offhand damage $woff_dmg_before (durability_left $woff_left_before) -> spent (offhand $woff_offhand_after, pearls carried $woff_count_after, main held $woff_main_after), still $woff_after_wait after 25 ticks, fresh-offhand differential cube $woff_fresh_before -> $woff_fresh_after for offhand damage $woff_fresh_dmg_before -> $woff_fresh_dmg_after (main held $woff_fresh_main_after); spent-pearl cube $spent_before -> $spent_after lights for damage $spent_dmg_before (durability_left $spent_left_before) -> $spent_dmg_after (durability_left $spent_left_after, still held $spent_held_after, pearls carried $spent_count_after), still $spent_after_wait after 25 ticks at damage $spent_dmg_wait, fresh differential cube $spent_fresh_before -> $spent_fresh_after for damage $spent_fresh_dmg_before -> $spent_fresh_dmg_after; overcap-pearl cube $overcap_before -> $overcap_after lights for damage $overcap_dmg_before (durability_left $overcap_left_before) -> $overcap_dmg_after (durability_left $overcap_left_after, still held $overcap_held_after, pearls carried $overcap_count_after), still $overcap_after_wait after 25 ticks at damage $overcap_dmg_wait, fresh differential cube $overcap_fresh_before -> $overcap_fresh_after for damage $overcap_fresh_dmg_before -> $overcap_fresh_dmg_after; overcap-offhand cube $overoff_before -> $overoff_after lights for offhand damage $overoff_dmg_before (durability_left $overoff_left_before) -> $overoff_dmg_after (durability_left $overoff_left_after, still offhand $overoff_offhand_after, pearls carried $overoff_count_after, main held $overoff_main_after), still $overoff_after_wait after 25 ticks at offhand damage $overoff_dmg_wait, fresh-offhand differential cube $overoff_fresh_before -> $overoff_fresh_after for offhand damage $overoff_fresh_dmg_before -> $overoff_fresh_dmg_after (main held $overoff_fresh_main_after); spent-offhand cube $spentoff_before -> $spentoff_after lights for offhand damage $spentoff_dmg_before (durability_left $spentoff_left_before) -> $spentoff_dmg_after (durability_left $spentoff_left_after, still offhand $spentoff_offhand_after, pearls carried $spentoff_count_after, main held $spentoff_main_after), still $spentoff_after_wait after 25 ticks at offhand damage $spentoff_dmg_wait, fresh-offhand differential cube $spentoff_fresh_before -> $spentoff_fresh_after for offhand damage $spentoff_fresh_dmg_before -> $spentoff_fresh_dmg_after (main held $spentoff_fresh_main_after); both-hands cube $both_before -> $both_after lights for main damage $both_main_dmg_before -> $both_main_dmg_after (held $both_main_held_after), offhand damage $both_off_dmg_before -> $both_off_dmg_after (durability_left $both_off_left_after, still offhand $both_off_item_after, pearls carried $both_count_after), still cube $both_after_wait after 25 ticks at main damage $both_main_dmg_wait offhand damage $both_off_dmg_wait; both-hands-spent-main cube $sbm_before -> $sbm_after lights for main damage $sbm_main_dmg_before -> $sbm_main_dmg_after (durability_left $sbm_main_left_after, held $sbm_main_held_after), offhand damage $sbm_off_dmg_before -> $sbm_off_dmg_after (durability_left $sbm_off_left_after, still offhand $sbm_off_item_after, pearls carried $sbm_count_after), still cube $sbm_after_wait after 25 ticks at main damage $sbm_main_dmg_wait offhand damage $sbm_off_dmg_wait pearls carried $sbm_count_wait; both-hands-worn-main cube $bwm_before -> $bwm_after lights for main damage $bwm_main_dmg_before -> spent/gone (held $bwm_main_held_after), offhand damage $bwm_off_dmg_before -> $bwm_off_dmg_after (durability_left $bwm_off_left_after, still offhand $bwm_off_item_after, pearls carried $bwm_count_after), still cube $bwm_after_wait after 25 ticks at main held $bwm_main_held_wait offhand damage $bwm_off_dmg_wait pearls carried $bwm_count_wait; both-hands-worn-both cube $bwb_before -> $bwb_after lights for main damage $bwb_main_dmg_before -> spent/gone (held $bwb_main_held_after), offhand damage $bwb_off_dmg_before -> spent/gone (offhand $bwb_off_item_after, pearls carried $bwb_count_after), still cube $bwb_after_wait after 25 ticks at main held $bwb_main_held_wait offhand $bwb_off_item_wait pearls carried $bwb_count_wait; both-hands-spent-main-worn-off cube $bsmwo_before -> $bsmwo_after lights for main damage $bsmwo_main_dmg_before -> $bsmwo_main_dmg_after (durability_left $bsmwo_main_left_after, held $bsmwo_main_held_after), offhand damage $bsmwo_off_dmg_before -> spent/gone (offhand $bsmwo_off_item_after, pearls carried $bsmwo_count_after), still cube $bsmwo_after_wait after 25 ticks at main held $bsmwo_main_held_wait damage $bsmwo_main_dmg_wait offhand $bsmwo_off_item_wait pearls carried $bsmwo_count_wait; both-hands-worn-main-spent-off cube $bwmso_before -> $bwmso_after lights for main damage $bwmso_main_dmg_before -> spent/gone (held $bwmso_main_held_after), offhand damage $bwmso_off_dmg_before -> $bwmso_off_dmg_after (durability_left $bwmso_off_left_after, still offhand $bwmso_off_item_after, pearls carried $bwmso_count_after), still cube $bwmso_after_wait after 25 ticks at main held $bwmso_main_held_wait offhand $bwmso_off_item_wait damage $bwmso_off_dmg_wait pearls carried $bwmso_count_wait; both-hands-fresh-fresh cube $bff_before -> $bff_after lights for main damage $bff_main_dmg_before -> $bff_main_dmg_after (durability_left $bff_main_left_after, held $bff_main_held_after), offhand damage $bff_off_dmg_before -> $bff_off_dmg_after (durability_left $bff_off_left_after, max_damage $bff_off_max_after, still offhand $bff_off_item_after, slot $bff_off_slot_after, pearls carried $bff_count_after), still cube $bff_after_wait after 25 ticks at main held $bff_main_held_wait damage $bff_main_dmg_wait offhand $bff_off_item_wait damage $bff_off_dmg_wait pearls carried $bff_count_wait; both-hands-fresh-main-worn-off cube $bfmo_before -> $bfmo_after lights for main damage $bfmo_main_dmg_before -> $bfmo_main_dmg_after (durability_left $bfmo_main_left_after, held $bfmo_main_held_after), offhand damage $bfmo_off_dmg_before -> $bfmo_off_dmg_after (durability_left $bfmo_off_left_after, max_damage $bfmo_off_max_after, still offhand $bfmo_off_item_after, slot $bfmo_off_slot_after, pearls carried $bfmo_count_after), still cube $bfmo_after_wait after 25 ticks at main held $bfmo_main_held_wait damage $bfmo_main_dmg_wait offhand $bfmo_off_item_wait damage $bfmo_off_dmg_wait pearls carried $bfmo_count_wait; both-hands-spent-spent cube $bss_before -> $bss_after lights for main damage $bss_main_dmg_before -> $bss_main_dmg_after (durability_left $bss_main_left_after, max_damage $bss_main_max_after, held $bss_main_held_after), offhand damage $bss_off_dmg_before -> $bss_off_dmg_after (durability_left $bss_off_left_after, max_damage $bss_off_max_after, still offhand $bss_off_item_after, slot $bss_off_slot_after, pearls carried $bss_count_after), still cube $bss_after_wait after 25 ticks at main held $bss_main_held_wait damage $bss_main_dmg_wait offhand $bss_off_item_wait damage $bss_off_dmg_wait pearls carried $bss_count_wait; both-hands-overcap-overcap cube $boo_before -> $boo_after lights for main damage $boo_main_dmg_before -> $boo_main_dmg_after (durability_left $boo_main_left_after, max_damage $boo_main_max_after, held $boo_main_held_after), offhand damage $boo_off_dmg_before -> $boo_off_dmg_after (durability_left $boo_off_left_after, max_damage $boo_off_max_after, still offhand $boo_off_item_after, slot $boo_off_slot_after, pearls carried $boo_count_after), still cube $boo_after_wait after 25 ticks at main held $boo_main_held_wait damage $boo_main_dmg_wait offhand $boo_off_item_wait damage $boo_off_dmg_wait pearls carried $boo_count_wait; both-hands-overcap-main-fresh-off cube $bomfo_before -> $bomfo_after lights for main damage $bomfo_main_dmg_before -> $bomfo_main_dmg_after (durability_left $bomfo_main_left_after, max_damage $bomfo_main_max_after, held $bomfo_main_held_after), offhand damage $bomfo_off_dmg_before -> $bomfo_off_dmg_after (durability_left $bomfo_off_left_after, max_damage $bomfo_off_max_after, still offhand $bomfo_off_item_after, slot $bomfo_off_slot_after, pearls carried $bomfo_count_after), still cube $bomfo_after_wait after 25 ticks at main held $bomfo_main_held_wait damage $bomfo_main_dmg_wait offhand $bomfo_off_item_wait damage $bomfo_off_dmg_wait pearls carried $bomfo_count_wait; both-hands-overcap-main-worn-off cube $bomwo_before -> $bomwo_after lights for main damage $bomwo_main_dmg_before -> $bomwo_main_dmg_after (durability_left $bomwo_main_left_after, max_damage $bomwo_main_max_after, held $bomwo_main_held_after), offhand damage $bomwo_off_dmg_before -> spent/gone (offhand $bomwo_off_item_after, pearls carried $bomwo_count_after), still cube $bomwo_after_wait after 25 ticks at main held $bomwo_main_held_wait damage $bomwo_main_dmg_wait offhand $bomwo_off_item_wait pearls carried $bomwo_count_wait; both-hands-overcap-main-spent-off cube $bomso_before -> $bomso_after lights for main damage $bomso_main_dmg_before -> $bomso_main_dmg_after (durability_left $bomso_main_left_after, max_damage $bomso_main_max_after, held $bomso_main_held_after), offhand damage $bomso_off_dmg_before -> $bomso_off_dmg_after (durability_left $bomso_off_left_after, max_damage $bomso_off_max_after, still offhand $bomso_off_item_after, slot $bomso_off_slot_after, pearls carried $bomso_count_after), still cube $bomso_after_wait after 25 ticks at main held $bomso_main_held_wait damage $bomso_main_dmg_wait offhand $bomso_off_item_wait damage $bomso_off_dmg_wait pearls carried $bomso_count_wait; both-hands-fresh-main-overcap-off cube $bfmoo_before -> $bfmoo_after lights for main damage $bfmoo_main_dmg_before -> $bfmoo_main_dmg_after (durability_left $bfmoo_main_left_after, max_damage $bfmoo_main_max_after, held $bfmoo_main_held_after), offhand damage $bfmoo_off_dmg_before -> $bfmoo_off_dmg_after (durability_left $bfmoo_off_left_after, max_damage $bfmoo_off_max_after, still offhand $bfmoo_off_item_after, slot $bfmoo_off_slot_after, pearls carried $bfmoo_count_after), still cube $bfmoo_after_wait after 25 ticks at main held $bfmoo_main_held_wait damage $bfmoo_main_dmg_wait offhand $bfmoo_off_item_wait damage $bfmoo_off_dmg_wait pearls carried $bfmoo_count_wait; both-hands-worn-main-overcap-off cube $bwmsoo_before -> $bwmsoo_after lights for main damage $bwmsoo_main_dmg_before -> spent/gone (held $bwmsoo_main_held_after), offhand damage $bwmsoo_off_dmg_before -> $bwmsoo_off_dmg_after (durability_left $bwmsoo_off_left_after, max_damage $bwmsoo_off_max_after, still offhand $bwmsoo_off_item_after, slot $bwmsoo_off_slot_after, pearls carried $bwmsoo_count_after), still cube $bwmsoo_after_wait after 25 ticks at main held $bwmsoo_main_held_wait offhand $bwmsoo_off_item_wait damage $bwmsoo_off_dmg_wait pearls carried $bwmsoo_count_wait; both-hands-spent-main-overcap-off cube $bsmoo_before -> $bsmoo_after lights for main damage $bsmoo_main_dmg_before -> $bsmoo_main_dmg_after (durability_left $bsmoo_main_left_after, max_damage $bsmoo_main_max_after, held $bsmoo_main_held_after), offhand damage $bsmoo_off_dmg_before -> $bsmoo_off_dmg_after (durability_left $bsmoo_off_left_after, max_damage $bsmoo_off_max_after, still offhand $bsmoo_off_item_after, slot $bsmoo_off_slot_after, pearls carried $bsmoo_count_after), still cube $bsmoo_after_wait after 25 ticks at main held $bsmoo_main_held_wait damage $bsmoo_main_dmg_wait offhand $bsmoo_off_item_wait damage $bsmoo_off_dmg_wait pearls carried $bsmoo_count_wait; readout-authz operator count+list ok, level-0 LAN guest refused both usages with no coordinates or paths, file problem named bare lights.tsv; config mega $cfg_mega_64 -> $cfg_mega_200 -> $cfg_mega_back monsters at 160 and lamp $cfg_lamp_64 -> $cfg_lamp_200 -> $cfg_lamp_back bats after live reloads of the radii; flare hardcap $flare_count (phase E) -> $flare_capped -> $flare_restored wide-cube lights after live reloads of the cap; config min-light $t_default -> $t_zero -> $t_restored cube lights after live reloads of the minimum target light; config pearl-durability $u_before -> $u_capped_after lights for damage $u_dmg_before -> spent (held $u_capped_held), restored $u_restored_before -> $u_restored_after for damage $u_restored_dmg_before -> $u_restored_dmg_after (held $u_restored_held); config siege $control_siege -> $siege_config_off -> $siege_config_on zombies and spawner $spawner_config_default -> $spawner_config_widened -> $spawner_config_restored zombies with blockOnlyNaturalSpawns toggled; override creeper $override_creeper of $override_monsters monsters -> $restored_monsters after restore; override phantom $override_phantom with -minecraft:phantom, skeleton $skeleton_default -> $skeleton_denied -> $skeleton_allowed with the widened path; dread-lamp override phantom $lamp_override_phantom after $lamp_override_waited ticks; lamp-override natural creeper $o2_default_creeper default -> $o2_plus_creeper with +minecraft:creeper (monsters $o2_plus_monsters), bats $o2_default_bats default -> $o2_minus_bat with -minecraft:bat; lamp-override artificial default $lamp_artificial_default -> $lamp_artificial_plus with +minecraft:zombie -> $lamp_artificial_minus_bat with -minecraft:bat; lamp-minus override phantom $lamp_minus_phantom after $lamp_minus_waited ticks; /torchmaster readouts matched at every phase"
exit 0
