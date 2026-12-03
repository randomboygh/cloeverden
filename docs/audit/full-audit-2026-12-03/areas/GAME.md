# GAME audit (deep audit 2026-12-03, commit 5e87467): `src/shared/game/` player-driven rules

**Read:** CLAUDE.md, the brief, deep_audit.md §4–7, the old GAME audit (2026-11-27). Code: `session.gd` (148–470 whole:
init, to_saved/from_saved, remove_player, every step), `placed_store.gd` (1–120 index), `placed.gd` (66–371), `placed_build.gd`
(1–262, 380–529), `placed_fires.gd` (55–371), `placed_spots.gd` (10–75), `character.gd` (1–270), `character_needs.gd`
(60–276), `character_base.gd` (240–300), `workshop.gd` (whole), `craft_queue.gd` (whole), `ice.gd` (whole), `fishing.gd`
(60–140), `notice.gd` (whole), `decay.gd` (80–320), `actions_dig.gd` (60–200, 380–424), `actions_farm.gd` (515–560, 620–776),
`actions_gather.gd` (95–160, 206–470, 515–700), `actions_fight.gd` (1–135), `actions_tame.gd` (125–200, 243–376),
`actions_boat.gd` (85–182, 273–402), `actions_nature.gd` (100–200), `actions_base.gd` (40–120), `fights.gd` (82–150),
`dice.gd`, `sweep.gd`, `vitals.gd` (285–330, 459–510). Outside, only where the rules are reached: `src/server/requests.gd`
(20–130), `requests_hands.gd` (9–90), `requests_bags.gd` (8–40), `requests_things.gd` (50–90), `player.gd` (104–260),
`player_link.gd` (148–200, 265–300, 325–345, 410–430, 740–800), `runner.gd` (40–75), `server_store.gd` (150–215),
`world_cells.gd` (add_drop/heap_drop/note_edit/remove_chunk).
**Checks run:** 7 scratch tests/benches in `scratchpad/work-GAME/` (`run.gd` runner + `dead_test.gd`, `place_test.gd`,
`bed_test.gd`, `berries_test.gd`, `fields_bench.gd`, `scan_bench.gd`, `notice_bench.gd`), each run with
`timeout … godot --headless --path . --script work-GAME/run.gd -- <test>`. Function-length scan over `src/shared/game/*.gd`.
**Limits:** desktop timings only (phone ≈ ×10 for GDScript); no real save of a played world to count beds/seats/things.

---

### GAME-101 · High · Correctness / Security
- **What:** the requests of a dead player are carried out. Dead, one can take their own death sack back at once (death
  then costs nothing: revive anywhere with the full bag, which defeats the "no revive beside the sack" rule of #947), dig,
  gather, pick up anything, strike other players, and the dead body walks by its input — while other players do not see
  it (dead players are left out of others' snapshots).
- **Where:** `src/server/requests.gd:41` `_do` → `_rule` (no `is_dead` gate); `requests_hands.gd:12` DIG, `:21` GATHER →
  `actions_gather.gd:209` `pick_up(who, d[0], d[1])` (only `pick_up_near` :281 refuses the dead); `fights.gd:85` checks only
  `other.is_dead()`, not the striker; `player.gd:104` `take_input` → `_take_claim` moves the body with no dead check.
- **Evidence:** `work-GAME/dead_test.gd` (a socket player, `check_moves` and paced, killed by `die()`):
  `dead pick-up reply: true stones in bag: 5` (sack taken back whole), `dead dig reply: {swing 0.9…} cell before 2 after 0`,
  `dead moved from (4.25, 1.0, 4.25) to (4.25, 1.0, 5.521)` — 3 of 3 checks fail.
- **Why it matters:** the death penalty is void for any modified client, and a dead player is an invisible actor in the
  world (digging others' unclaimed ground, punching, picking things up).
- **Proposed fix:** in `Requests._do`, refuse every kind but a short allow-list (REVIVE, PREPARE, chat/social, settings,
  bag reads) while `who.is_dead()`; in `Player.take_input` ignore move claims while dead (keep `at`). Add both to
  `security_test.gd` (the existing `_test_revive_where_fell` is the place).
- **Effort:** S. **Risk:** low (the client sends nothing else while dead; check the death screen's own requests).
  **Confidence:** high (failing test).

### GAME-102 · High · Correctness / Land rights
- **What:** going to sleep carries the body into the nearest bed within 8 cells, through walls and into another's claim
  whose doors are shut to others. Sitting on a seat (`SIT_ON`, hand reach) does the same through a one-block wall.
- **Where:** `character_needs.gd:192` `sleep` → `:200-203` `placed.nearest_bed(position, BED_REACH)` (`character_base.gd:38`
  `BED_REACH := 8.0`) → `_came_back(placed.lying_spot(bed))` (a teleport); `placed.gd:303` `nearest_bed` (no land, no line
  of sight); `character_needs.gd:242` `sit_on` → `_came_back(placed.sit_spot(...))`; request `requests_hands.gd:62` SLEEP.
- **Evidence:** `work-GAME/bed_test.gd`: a closed stone box (walls and roof) in player 1's claim with a grass mat inside;
  player 2 outside, sleepy, `sleep(true)`: `slept=true now at (11.0, 2.375, 11.0) doors allowed? false` — inside the box.
- **Why it matters:** any player gets into any locked house with the ordinary Sleep button (no modified client). Then the
  inside is theirs to walk (chests stay protected, but the house is no longer closed); also out of a pit or a cage.
- **Proposed fix:** `nearest_bed(p, reach, who)` keeps only beds the body can walk to cheaply: same claim rights
  (`territory.may(who, bed.cell, "doors")` when the bed is in a claim) and no solid cell on the straight line from the feet
  to the bed (a `VoxelRaycast` at chest height), else sleep where one stands. Same filter for `sit_on`.
- **Effort:** S. **Risk:** low. **Confidence:** high (failing test).

### GAME-103 · High · Performance
- **What:** every frame, every standing player scans every seat set down in the world (`seat_near`), and every sleeping one
  every bed (`bed_under`, `sleep_rate`); every frame every player scans every fire (`burning`). These role lists (`seated`,
  `beds`, `fires`, GAME-2's fix) span the whole world: the cost grows with the world's furniture, not with what is near.
- **Where:** `character.gd:38` `vitals.rest_rate = placed.seat_near(p) if … stride < STILL` → `placed.gd:357-371`;
  `character_needs.gd:209-218` `sleep_rate` → `placed.gd:288` `bed_under`; `character.gd:79` → `_touch_fire` →
  `placed_fires.gd:67` `burning`. Runs from `session.step_players` each `_process` (`runner.gd:58`).
- **Evidence:** `work-GAME/scan_bench.gd`, 2700 things (400 seats, 200 beds, 100 lit fires, 2000 fences), player far from
  all, median of 5×100 calls: `seat_near 544 us, burning 98 us, bed_under 175 us` per call (desktop). ≈ 1.4 µs a seat. The
  demo world's plan alone names ~54 seats and 23 beds (`content/core/demo_world.yaml`): ≈75 µs a frame desktop, ≈0.75 ms a
  frame on the phone for one player standing still; a server pays it per player.
- **Why it matters:** "nothing map-sized per frame"; in single player this runs in the phone's browser every frame.
- **Proposed fix:** look only at the index near the feet: `for e in near(c - SEAT_REACH, c + SEAT_REACH)` filtered by
  `is_seat` (`placed_store.gd:650` `near` exists), same for `bed_under`/`nearest_bed` (reach `widest`/`BED_REACH`) and
  `burning` (a fire's 2×2). Measure before/after with this bench.
- **Effort:** S. **Risk:** low. **Confidence:** high (measured).

### GAME-104 · Medium · Performance (extends NET-3)
- **What:** the beds' step marks every chunk with a bed or a sapling as edited and unsaved on every look, whether anything
  changed or not, so the server's 10 s save packs and writes all of them again each time (single player likewise on its
  autosave). Wild saplings (yearly regrowth, wind-sown seeds since #1078) are field records too, so wooded chunks count.
- **Where:** `actions_farm.gd:763` `world.note_edit(key.x << WorldData.SHIFT, key.y << WorldData.SHIFT)` at the end of
  `_grow_beds`, unconditional; called for chunks near players every FIELD_TICK (1 s) and the rest every 30 s (`:657-668`);
  `server_store.gd:167-172` writes every `world.unsaved` chunk.
- **Evidence:** `work-GAME/fields_bench.gd` (seed 7, 16 chunks with one idle dry bed each, no crop): after 2 s of
  `step_fields`, `marked unsaved after 2 s with nothing changing: 16`; `pack+write one chunk (median of 5): 1121–1654 us`.
  30 such chunks ≈ 35–50 ms of saving every 10 s desktop.
- **Why it matters:** saves grow with the farmed and wooded land, not with what changed; on the phone the single-player
  autosave stalls longer.
- **Proposed fix:** set a `changed` flag in `_grow_beds` only where a field record or a cell really changed (wet flag, stage,
  removal) and call `note_edit` only then. Field records still need saving when only their numbers moved (growth): note
  those at most once per save period (a per-chunk "dirty since save" set), or save fields in their own small section.
- **Effort:** S. **Risk:** low. **Confidence:** high (failing check + measurement).

### GAME-105 · Medium · Correctness
- **What:** the craft queue survives death and goes on working while dead: its materials (taken from the bag on queueing)
  are not put in the death sack, and what is finished goes into the dead player's emptied bag, to be had on revive.
- **Where:** `character.gd:136` `die` takes `inventory.take_all()` only; `session.gd:377` `workshops[i].update(d)` runs for
  dead players; `workshop.gd:189-206` gives the output by `_receive`.
- **Evidence:** `work-GAME/dead_test.gd` `_test_dead_crafts`: `dead crafted: queue 0 bag has 1 of materials:cord`.
- **Why it matters:** a full queue (MAX_JOBS 20) is a death-proof stash; also "+1 …" and "[done]" lines while dead.
- **Proposed fix:** on `die`, cancel the queue into the sack (`queue.cancel` returns the `took` stacks; append them to
  `stacks` before `lay`), and skip `workshops[i].update` for the dead.
- **Effort:** S. **Risk:** low. **Confidence:** high (failing test).

### GAME-106 · Medium · Correctness
- **What:** what does not fit is still lost on several paths after GAME-6: berries off a bush and fruit, seeds or twigs off
  a tree go in by `who.give(...)` and only a zero result is handled; a partial fit loses the rest and still marks the bush
  picked. Same shape: the empty vessel after a drink (`eat`, `_drink_vessel`), the emptied watering can.
- **Where:** `actions_gather.gd:528` (`if who.give(b.fruit, berry_count…) == 0`), `:542`, `:626`, `:641`;
  `character_needs.gd:109`, `:162`; `actions_farm.gd:532-534`.
- **Evidence:** `work-GAME/berries_test.gd`: `bush gives 2, room 1: gathered=true, into bag 1, laid 0, on ground 0, bush
  still ripe false`. The vessel paths lose only when the emptied item's `stack` > 1 (today all are `stack: 1`).
- **Why it matters:** silent loss, the bug class GAME-6 meant to close; skilled gatherers (`_extra` +1) hit it most.
- **Proposed fix:** `Inventory.give_or_lay` at these sites (or refuse the pick when `room_for < count`). A lint rule:
  `who.give(` whose result is compared only with 0.
- **Effort:** S. **Risk:** low. **Confidence:** high (berries, failing test); medium (vessels: content-dependent).

### GAME-107 · Medium · Correctness (multiplayer view)
- **What:** the blocks a door or window cuts out of a wall (and the spare blocks of an opening moved) are laid on the ground
  by `world.heap_drop` with no `drops_changed`, so no client is told: they lie invisible (and unpickable by tap) until some
  other change of that chunk's drops is sent — over a socket and over the loop alike.
- **Where:** `placed_build.gd:172` (`_cut`: `world.heap_drop(back, …)`), `:427` (`_move_opening`: `world.heap_drop(item,
  who.position, n)`); Placed has no drops signal (`placed_kinds.gd:42-66`); `player_link.gd:167` listens only to
  `actions.drops_changed` and `Player.laid`.
- **Evidence:** `work-GAME/place_test.gd` `_test_door_drops_told` (LocalHost loop): `door: placed=true drops 0 -> 2 told
  chunks []`.
- **Proposed fix:** a `drops_changed(key)` signal on Placed (or route through `actions.drops_changed` as `burnt_down` does via
  `leave_ashes`), emitted after both heap_drops; PlayerLink connects it.
- **Effort:** S. **Risk:** low. **Confidence:** high (failing test).

### GAME-108 · Medium · Correctness
- **What:** a wicket or gate tapped onto a fence takes the fence segments up into the bag before the rest of the
  placement is checked; when the placement then fails (too tired, land of the opening, the second segment of a gate with a
  full bag), the fence is gone and the gate is not set.
- **Where:** `placed_build.gd:81` `_swap_out_fences(...)` (removes each segment at `:106-109`) before `_set_down` checks
  land and `who.act("place")` (`:186-191`).
- **Evidence:** `work-GAME/place_test.gd` `_test_gate_tired`: `tired wicket: placed=false things 10 -> 9 fence in bag 1`.
- **Proposed fix:** check everything first (`territory.may` for each segment and the spot, `vitals.can("place")`, `room_for`
  for all segments), then remove the segments and set down.
- **Effort:** S. **Risk:** low. **Confidence:** high (failing test).

### GAME-109 · Medium · Performance
- **What:** three steps still go over every thing of the world (`things`, with `Items.get_item` each) where the
  index or a role list would do: the traps' step every 2 s, decay's wear of a chunk's things (plus a full `duplicate()`),
  and `find_respawns` on each state flush of a dead player.
- **Where:** `actions_tame.gd:249` `for e: Dictionary in wildlife.placed.things` (TRAP_EVERY 2 s); `decay.gd:300`
  `for e: Dictionary in placed.things.duplicate()` per due chunk; `character.gd:198` `var things: Array = camp.things`
  (called from `player_link.gd:335` while dead).
- **Evidence:** `work-GAME/scan_bench.gd`, 2700 things, median of 5: `step_traps 391 us`, `_wear_things one chunk 671 us`,
  `find_respawns 539 us` (desktop; ≈4–7 ms on the phone, a hitch every 2 s for traps).
- **Proposed fix:** a `traps` role list kept in `put`/`_forget` like `stores`; `_wear_things` over
  `placed.near(chunk bounds)`; `find_respawns` over `fires` and `beds` (the role lists already kept).
- **Effort:** S. **Risk:** low. **Confidence:** high (measured).

### GAME-110 · Medium · Performance
- **What:** the knowledge notice looks over every item a player has ever seen, once a second per player, for as long as
  any of "campfire", "station", "fossil" is not yet noted — for most players (who never dig a fossil) for ever.
- **Where:** `notice.gd` `_events`: `if not knows.events.has("campfire") or … not knows.events.has("fossil"): for id in
  knows.seen: …` (three `Items` lookups each).
- **Evidence:** `work-GAME/notice_bench.gd`: 321 items seen, no fossil: `_events once: 553 us` (desktop, median of 5) →
  ≈5 ms once a second on the phone; the server pays it per player.
- **Proposed fix:** note these three events where an item first enters `knows.seen` (`Knowledge.note`/`look_at`), not by a
  rescan; or rescan only when `seen.size()` changed.
- **Effort:** S. **Risk:** low. **Confidence:** high (measured).

### GAME-111 · Low · Correctness
- **What:** the "player-built" set that keeps finds (ammonites, fossils since #1111) and skill points out of placed blocks
  lives only in memory: after a server restart or a reload, a block a player put counts as grown ground again (finds,
  fresh skill). The world already saves which cells the generator made (`is_natural`).
- **Where:** `actions_base.gd:52` `_built`/`_undone` ("Not kept in the save"); `actions_dig.gd:125` `var grown := not
  _built.has(c)` → `:153` finds only when `grown`.
- **Proposed fix:** `grown := world.is_natural(c.x, c.y, c.z)` for finds (and for the skill), drop `_built` for this use.
- **Effort:** S. **Risk:** low (check `set_cell` clears WILD for player blocks). **Confidence:** medium (traced; not run).

### GAME-112 · Low · Leak
- **What:** per-session dictionaries that only grow on a long-lived server: keyed by `get_instance_id()` of players who
  left (`plans_shapes.gd:65` `_last_built`, `actions_dig.gd:400` `_trod`), every cell ever built (`actions_base.gd:52-53`
  `_built`, `_undone` never erased), trees chopped part-way (`actions_gather.gd:108` `chops`), every animal ever bred
  (`actions_tame.gd:179-182` `_bred`, never erased when it dies).
- **Proposed fix:** clear the per-player ones in `Session.remove_player`; drop `_built` (GAME-111); erase `chops`/`_bred`
  entries when the tree/animal is gone (or prune them in the trap/herd step).
- **Effort:** S. **Risk:** low. **Confidence:** high (traced).

### GAME-113 · Low · Correctness
- **What:** queued jobs whose recipe no longer exists (a content update, a bundle's recipe renamed without a `was:`) are
  dropped with their materials: on load (`from_dict` skips them) and in `step` (`pop_front`). Removed items in the bag are
  paid back since #988 (`Items.canon_count`); queued materials are not.
- **Where:** `craft_queue.gd:71-73` (`if r.is_empty(): jobs.pop_front()`), `:104` (from_dict).
- **Proposed fix:** return the job's `took` to the caller in both places (Workshop gives them back by `give_or_lay`).
- **Effort:** S. **Risk:** low. **Confidence:** high (traced).

### GAME-114 · Low · Design question
- **What:** stations work for anyone near them: `stations_near` ignores land rights, so one cooks or smelts at another's
  fire, forge or workbench inside their claim (and burns its fuel), though chests there are protected.
- **Where:** `workshop.gd` `stations()` → `placed_store.gd:496` `stations_near`.
- **Proposed fix:** owner's pick — leave it (shared hearths), or require the claim's "chests" right for a station in a claim.
- **Effort:** S. **Risk:** low. **Confidence:** high (that it is so); unverified (that it is unwanted).

### GAME-115 · Low · Size
- **What:** two functions over 80 lines remain in the area (wildlife's are SIM's): `body.gd:75` `_step_cells` (128 lines,
  still open from GAME-11) and `plans_blueprint.gd:14` `draw` (124 lines). No file passes 1500 lines (largest
  `inventory.gd` 1024).
- **Proposed fix:** split `_step_cells` along its commented stages; `draw` into shape/erase/commit.
- **Effort:** S each. **Risk:** low. **Confidence:** high.

### Old rows (checked in code)
- Fixed: GAME-1 (chain of parts), GAME-2 (cell/chunk index; but see GAME-103/109), GAME-3 (`Session.to_saved/from_saved`),
  GAME-4 (`character_base.gd:329-364`), GAME-5 (`_reset_search`, `placed_spots.gd:69`), GAME-6 (listed sites; see GAME-106),
  GAME-8, GAME-10 (`Sweep`; see GAME-104), GAME-12 (weather saved), GAME-15 (FORMAT counted).
- still open: GAME-7 (rest) — `requests_things.gd:85` PROP_DESTROY checks land in the request, `placed.destroy(e)`
  (`placed_build.gd:456`) takes no `who`.
- still open: GAME-9 (rest) — bag slots are still positional arrays.
- still open: GAME-11 (rest) — `_step_cells` 128 lines (GAME-115).
- still open: GAME-13 (rest) — `static var sizes, middles` (`placed_kinds.gd:69,74`), `seats, sit_spots, widest`
  (`placed_store.gd:56,60,82`); `opened_boxes` is now cleared.
- still open: GAME-16 (rest) — `_last_built` (GAME-112), `is_fence` twice (`plans_shapes.gd:95`, `placed_kinds.gd:109`),
  `find_home` offset `Vector3(2.5, 0.0, 0.5)` (`character_base.gd:252`). The global `randf` part is fixed (`dice.gd`).
- GAME-14: not re-checked.

## Healthy
- Layers and rng: rules roll through `Dice` (seeded, reseeded per test file); no bare `randf` in the area. Statics are only
  the content-derived tables of GAME-13.
- The placed index (`_at`, `_chunks`, `near`) and role lists (`stores`, `catchers`, `snows`, `fires`) are kept in `put` /
  `_forget`; `at()` and `stations_near` use it. `Sweep` spreads far beds and chests well (GAME-10).
- `Inventory.give_or_lay` exists and is used by fishing, the workshop, take_up's wreath and table things, the eraser.
- Land rights live in the rules now for doors, signs, take_up, move, wells, rain catchers, `douse`; the request owns reach
  (`_near`). Boats check seats and the rower's right; `ice.step_thin` skips the dead, swimmers and riders.
- Thin ice, wash-up and the vessel steps keep their own small state, bounded (`Ice.MOST`, `WASH_MOST`).

## Not covered
- `plans_blueprint.build`/earthwork internals, `plans_things`, `placed_spots` search (only the reset), `body_*` physics,
  `skill_set`, `knowledge` beyond `_events`, `gestures`, `bot_brain`, `vitals` numbers.
- Whether the client UI can send PICK-UP/SLEEP-type requests on the death screen (GAME-101 is shown for a socket client).
- Real counts of beds, seats, traps and bed chunks in a played save (would rank GAME-103/104/109 by real load).
- Sleeping players acting (requests are not refused while asleep either; not tested).
