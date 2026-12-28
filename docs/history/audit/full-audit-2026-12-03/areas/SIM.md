# SIM: the world's own simulation (deep audit 2026-12-03, commit 5e87467)

**Read:** `session.gd` (steps, 1-450), `sweep.gd`, `server/runner.gd`, `clock.gd` (time, weather, snow, ice, save),
`storms.gd` (whole), `ice.gd` (whole), `wildlife.gd` (update), `wildlife_herds.gd` (whole), `wildlife_spawn.gd` (1-200),
`wildlife_feed.gd` (1-80), `wildlife_move.gd` (fires, snow pace, jostle, tread), `actions_nature.gd` (whole),
`actions_farm.gd` (saplings, step_fields), `actions_gather.gd` (blow_down, expire_sacks, blow_branch/drop_fruit/wash_up),
`actions_tame.gd` (step_traps, step_herds), `actions_boat.gd` (step_drift), `actions_dig.gd` (finds), `felling.gd`
(blow_over, fallen_spot), `growth.gd` (place, fill), `placed_fires.gd` (step, melt, spoil), `decay.gd` (step, _look),
`world_cells.gd` (set_cell, note_edit, tread, frozen_at, surface_y, get_cell), `world_gen.gd` (forget), `body.gd`/`body_sail.gd`
(ice), `world_actions.gd` (on_season).

**Checks run** (scratch scripts in `scratchpad/work-SIM/`, run with `runner.gd`; none committed):
`delta_probe.gd` (engine delta after a 3 s stall), `edited_test.gd`, `walk_test.gd`, `mem_test.gd` (chunks pinned by
weather, memory per chunk), `root_test.gd` (saplings / fallen trunk vs placed things, 5 failing checks), `thaw_test.gd`
(1 failing check), `sacks_bench.gd`, `traps_bench.gd`, `spring_bench.gd`, `tread_bench*.gd`, `steps_bench.gd`
(session steps on a generated world, seed 42). All numbers desktop, Godot 4.5.1 headless, median of 5 unless said.

**Limits:** no phone numbers (×10 rule used); no real long-lived server save to measure drop/placed counts, so the
counts used are synthetic and named in each row.

---

### SIM-101 · High · Memory / save growth
**What:** The world's own simulation marks the chunks around a player as edited by a player, so `forget_far` never lets
them go and every one is saved: a storm's broken branches (`blow_branch`), fruit falling in autumn (`drop_fruit`, even
in a calm), things washed up, wind-sown grass and flowers, nature's regrowth (grass, bushes, saplings) and a hunter's
kill (`add_drop`). A chunk is forgotten only when `!c.edited`.
**Where:** `src/shared/game/actions_gather.gd:659` and `:675` (`world.note_edit(col.x, col.y)` in blow_branch /
drop_fruit), `:693` (`world.add_drop` in wash_up → `world_cells.gd:698` `note_edit(x, z)`), `actions_nature.gd:111,133,154`
(set_material / set_field → `_touch`), `world_cells.gd:978-985` ("The chunk is kept from then on and saved"),
`world_gen.gd:256` (`if c != null and c.edited: return false`).
**Evidence:** `edited_test.gd`: a fresh 225-chunk world, 0 edited; one game day of a summer thunderstorm (wind 1.8)
around a standing player → 31 chunks edited, and after the player walks away all 31 stay in `world.chunks` (FAIL:
"the chunks nobody touched are forgotten … (31 kept)"). `walk_test.gd`: walking 1024 cells east keeps 0 chunks in a
calm, 2 in rain (wind 0.8), **122 in a thunderstorm**. `mem_test.gd`: ~86 KB of memory per chunk kept, ~46 KB per
chunk packed (`var_to_bytes`). Downpour, thunderstorm, hail and blizzard all pass GALE 0.9 (`clock.gd:54-58`).
**Why it matters:** memory and the save grow with every chunk any player walked by in a storm or an autumn orchard,
not with what players built: ~10 MB of memory and ~5 MB of save per kilometre walked in a thunderstorm, unbounded over
a long game. Phone browser memory is the limit. It also feeds SIM-102 (drops), `Decay._look` (walks every edited chunk,
`decay.gd:138`) and nature's round (SIM-109). Not in the old audit.
**Proposed fix:** card for the owner (structure): (a) let `forget_far` drop an edited chunk once it is saved (not in
`unsaved`); the generator already reads a saved chunk back (`Session._note_work` "a chunk from the save comes back
SHAPED"), so memory is bounded by the zones whatever was edited; and/or (b) do not count the weather's and nature's own
writes as a player's edit (a "nature" flag that saves but does not pin). (a) fixes memory for player edits too.
**Effort:** M · **Risk:** medium (chunk life cycle, save round-trip; needs `save_test`, `chunk_job`) · **Confidence:** high (failing scratch test, measured).

### SIM-102 · High · Performance (grows with the world)
**What:** The sack check every 2 s (`Session.step_things` → `WorldActions.expire_sacks`) walks every thing lying on
the ground in the whole world, not near the players, to find the sacks, kills and washed-up things whose time is up.
**Where:** `src/shared/game/actions_gather.gd:371` (`for key: Vector2i in world.drops.keys():` … every drop),
called from `session.gd` (`_sack_wait`, `SACK_CHECK := 2.0`).
**Evidence:** `sacks_bench.gd` (drops of branches with 1 in 10 a kill): 1 000 drops 0.47 ms, 10 000 drops **4.8 ms**,
50 000 drops **35 ms** per call → ≈ 48 ms / 350 ms on a phone every 2 s. Drops in edited chunks stay for ever and SIM-101
adds every storm's branches. `blow_down` also walks `world.drops` twice per fall (`actions_gather.gd:166-168`, `:193`).
**Why it matters:** a hitch every 2 s that grows with the world's lifetime, in single player too (the server is in
the game). Part of GAME-10 not covered by the sweep fix.
**Proposed fix:** keep an index of the drops that expire (a list or a min-heap by `d[4]`, added in `add_drop` when
`until >= 0`, as the placed role lists do), check only its head; or run it through `Sweep` like spoil.
**Effort:** S · **Risk:** low · **Confidence:** high (measured).

### SIM-103 · Medium · Performance (grows with the world)
**What:** `step_traps` (every 2 s) goes over every thing set down in the world and asks `Items.get_item` of each to
find the traps.
**Where:** `src/shared/game/actions_tame.gd:249-251` (`for e: Dictionary in wildlife.placed.things: if e.items != null
and float(Items.get_item(e.item).get("trap", 0.0)) > 0.0`).
**Evidence:** `traps_bench.gd` (chests and fences, no traps): 500 things 0.12 ms, 2 000 things **0.63 ms**, 8 000 things
**4.6 ms** per call → ≈ 6 / 46 ms on a phone every 2 s.
**Why it matters:** a base of hundreds of fences on a long server costs every 2 s for no trap at all. GAME-10 family
("still open: GAME-10" for this step).
**Proposed fix:** a `traps` role list in `placed_store.gd` (as `scarers`, `stores`), filled in `put`/`_remove`.
**Effort:** S · **Risk:** low · **Confidence:** high (measured).

### SIM-104 · Medium · Performance (one-frame spike)
**What:** At the start of each spring `WorldActions.on_season` resets in one call every bush picked, every tree's twigs,
seeds and fruit taken, and every cell of grass cut short in the whole world, and emits `looks_changed` for each chunk.
**Where:** `src/shared/game/world_actions.gd:563-586` (`for key: Vector2i in world.turf.keys(): … for cell in cells.keys()`).
**Evidence:** `spring_bench.gd`: 5 000 cut cells + 1 250 twigs 5.7 ms; 20 000 + 5 000 **20 ms**; 80 000 + 20 000
**97 ms** in one frame (≈ 0.2 s / 1 s on a phone), plus a chunk resend per key to the clients.
**Why it matters:** a freeze once a game year that grows with how much grass was ever mown. Rule: nothing map-sized in
one frame.
**Proposed fix:** mark the season's reset (a "spring number") and apply it lazily per chunk when a chunk is looked at /
sent, or spread it with a job like `step_nature`.
**Effort:** M · **Risk:** low · **Confidence:** high (measured; real counts of cut grass unknown: ask for a long save).

### SIM-105 · Medium · Bug (cross-mechanic)
**What:** A wild sapling (nature's tree seed, or one carried by the wind) roots under a thing set down (chest, workbench,
…), and when it grows its trunk is written into the thing's cell: `can_root` asks only that the cell over the ground be
AIR, and a thing set down stands in an AIR cell as a blocker. The same holds for a dirt or grass floor inside a house.
**Where:** `src/shared/game/actions_farm.gd:378-389` (`world.get_cell(up.x, up.y, up.z) != Mat.AIR` only; compare
`can_till` at `:170-171`, which checks `blocker_top`), `_tree_spot` `actions_nature.gd:318-331`, `blow_tree_seed`
`:168-195`, `grow_young` `actions_farm.gd:414-426`, `_room` `:460-468` (air only).
**Evidence:** `root_test.gd`: chest set down on grass → `can_root` true at (11,1,11) under it; `grow_young` there → the
chest's cell becomes LOG (27) with the chest's blocker still there. Same for a workbench (4 FAILs).
**Why it matters:** a tree grows through a player's chest or station (or inside a hut), player-visible, hard to undo.
Rare per base (default `seeding` 0.12-0.15 a tree a year) but certain over a long game near woods.
**Proposed fix:** `can_root` (and `_room`) refuse a cell with `world.blocker_top(...) > 0` or a placed thing; add the
case to `farming_test.gd`.
**Effort:** S · **Risk:** low · **Confidence:** high (failing scratch test).

### SIM-106 · Medium · Bug (cross-mechanic)
**What:** A storm's fallen trunk (`Felling.blow_over` → `fallen_spot` → `_lies_free`) lies in any AIR cell with solid
ground under it, so its log cell can be put into the cell of a thing set down (a chest, a fence, a campfire) next to an
old tree; only the tree's own column is checked for a claim.
**Where:** `src/shared/game/felling.gd:123-133` (`if w.get_cell(x, y, z) != Mat.AIR or not Mat.is_solid(...)` — no
blockers), `:79` `Growth.place_piece` sets LOG; claim check only on the trunk `storms.gd:202-207`.
**Evidence:** `root_test.gd`: `fallen_spot` gives (32,2,30); with a blocker put in that cell it still gives (32,2,30) (FAIL).
**Why it matters:** a log inside a player's chest or fence after a storm, on unclaimed land (single player) or at the
edge of a claim.
**Proposed fix:** `_lies_free` also refuses `w.blocker_top(x, y, z) > 0` (and, if wanted, a claim along the way).
**Effort:** S · **Risk:** low · **Confidence:** high (failing scratch test).

### SIM-107 · Medium · Bug (multiplayer)
**What:** The weather of the whole server is picked by the biome under `players[0]` (the first to join): while that
player is in a desert, every player gets sand storms and no rain or snow — so in winter no snow lies and **no water
freezes anywhere** (ice follows `snow`), and a sand storm's wind 2.5 breaks branches and fells trees around players in
forests.
**Where:** `src/shared/game/session.gd:366` (`clock.step(delta, players[0].position …)`), `clock.gd:441-446` (biome of
`at`), `:419-426` (desert: rain/snow/hail/fog chance 0, sandstorm `DESERT_SAND_CHANCE`), `clock.gd:646` (`ice()` from
`snow`), `storms.gd:96` (`clock.storm_wind`).
**Evidence:** traced; the comment at `session.gd:363-364` admits "the first player's, until the weather goes by districts
of climate", but not its reach into ice, fishing, thin ice and storms.
**Why it matters:** on a server a winter without ice, or sand storms over a snowy forest, depending on who joined first.
**Proposed fix:** card: until weather by districts exists, take the weather felt from the biome most players stand in,
or never let a desert decide the shared precipitation (sand storms only felt locally on the client).
**Effort:** S (interim) / L (districts) · **Risk:** low · **Confidence:** high (traced).

### SIM-108 · Medium · Bug / design check
**What:** Out of winter the lying snow melts by real seconds (`delta * 0.03`), not by game days, and the ice follows the
snow, so when spring begins every frozen lake in the world goes from whole ice to open water in about 23 seconds of
real time (whole ice gone after 10 s). A player, a boat or things in the middle of a lake drop into water with no thin-ice
crack (the rim passes them in a moment). With `real_time` (a day of 24 h) or a slowed clock it is still 23 s.
**Where:** `src/shared/game/clock.gd:478-481` (`elif not winter: snow = move_toward(snow, 0.0, delta * 0.03)`), `:646`
(`ice()`), `:494-497` (`freeze_water`).
**Evidence:** `thaw_test.gd`: winter, snow 1, `set_season(SPRING)` → whole ice for 10.0 s, no ice at all after 23.4 s real
(0.097 game days) (FAIL against "takes some game time"). Freezing from a snowfall takes 36-76 s.
**Why it matters:** the thin-ice mechanic (#1113) warns at the rim while the ice spreads, but the thaw is a near-instant
plunge for anyone on a lake; also odd beside the slow game seasons.
**Proposed fix:** melt by `days(delta)` (a thaw over a day or two), ask the owner for the wanted length.
**Effort:** S · **Risk:** low · **Confidence:** high (scratch test).

### SIM-109 · Medium · Bug (throughput)
**What:** Nature's regrowth is meant to work a row of a chunk every `NATURE_EVERY` (0.1 s), but the runner steps the
world's things only every `THINGS_EVERY` (0.5 s) with one row per call, so it goes 5× slower than designed (a chunk takes
~8.5 s: 16 rows + the pick). With the chunks kept (one player up to 19×19 = 361; more with SIM-101 or several players)
a round takes 361 × 8.5 s ≈ 13 game days; past ~1 200 kept chunks it passes `CATCH_UP_DAYS` (42) and the growth over the
cap is lost.
**Where:** `src/shared/game/actions_nature.gd:23` (`NATURE_EVERY := 0.1`), `:42-57` (one row per call), `server/runner.gd:19`
(`THINGS_EVERY := 0.5`), `session.gd:398` (`actions.step_nature(d)`).
**Evidence:** traced (arithmetic above); not measured over a game year.
**Proposed fix:** work `ceil(seconds / NATURE_EVERY)` rows per call (bounded), or set NATURE_EVERY to the real cadence
and say so.
**Effort:** S · **Risk:** low · **Confidence:** high (traced).

### SIM-110 · Medium · Exploit (fossils #1111)
**What:** A find (a fossil, amber in chalk…) is rolled for any dug cell that a player did not build *this session*:
`_built` is not saved, while the world keeps a saved per-cell "grew here" flag (`is_natural`). A player can put stone into
a deep pit, reload (single player) or wait for a server restart, and dig it again for another roll, over and over.
**Where:** `src/shared/game/actions_dig.gd:125` (`var grown := not _built.has(c)`), `:153-155` (finds only `if grown`),
`actions_base.gd:49-52` ("Not kept in the save"); `world_cells.gd:366` (`set_cell` clears `natural`), `:448` `is_natural`.
**Evidence:** traced.
**Proposed fix:** roll finds only where `world.is_natural(c)` (read before the cell is cleared).
**Effort:** S · **Risk:** low · **Confidence:** high (traced).

### SIM-111 · Low · Bug
**What:** The trails trodden in the snow are capped at 4 096; past it the old ones (over a day) are pruned, and if all are
fresher the whole map is cleared at once, so every trail (players' and animals') vanishes together. Near ~4 096 strides a
game day each new stride rescans the map.
**Where:** `src/shared/world/world_cells.gd:742-751` (`tread`).
**Evidence:** `tread_bench.gd`: 4 096 fresh trails + a new stride → map cleared (2 000 left after 2 000 strides).
`tread_bench2.gd`: at 4 090 strides/day 146 rescans per 60 s, 0.63 ms/s; 0.02 ms/s at 3 800 or 8 000.
**Proposed fix:** drop the oldest only (keep a ring of columns by time) instead of clearing.
**Effort:** S · **Risk:** low · **Confidence:** high (scratch bench).

### SIM-112 · Low · Design check
**What:** Nothing happens at the thaw to what stands or lies on the ice: blocks built on it, things set down (a chest, a
campfire), things lying there (branches, fruit, a kill) stay at the ice's level over open water; things on a lake never
move (drift needs a current and ground within a cell, `actions_boat.gd:509-519`).
**Where:** no thaw rule (grep `thaw` in `src/shared` finds only Ice's holes); `ice.gd:117-121`.
**Proposed fix:** owner's choice: things on the ice sink/drift at the thaw, or building on ice is refused.
**Effort:** S-M · **Risk:** low · **Confidence:** medium (traced, not run).

### SIM-113 · Low · Performance (measure on a phone)
**What:** `Wildlife.update` costs ~0.17 ms a frame desktop with 24 animals near one player (≈ 1.7 ms on a phone, over the
1 ms line); it copies the animal list every frame (`animals.duplicate()`).
**Where:** `src/shared/game/wildlife.gd:73` and the loop after it.
**Evidence:** `steps_bench.gd` (seed 42, autumn, wind 1.8): 1 player: wildlife 169 µs, storms 13, things 64 (per 0.5 s
step), players 38 µs; 4 players far apart (900 chunks, 68 animals): 451 / 22 / 158 / 132 µs. Animals' work is paused by
the owner: only noted.
**Effort:** — · **Confidence:** medium (desktop numbers only).

---

## Old rows

- **still open: GAME-10** (in part): fields and spoil use `Sweep` now; still whole-world every step: `expire_sacks`
  (SIM-102), `step_traps` (SIM-103), `Placed.step` over all fires/lights (`placed_fires.gd:173-191`, 0.5 s; not measured),
  `_find_fires` over all scarers (`wildlife_move.gd:34`, 0.5 s), `Decay._look` over all edited chunks (`decay.gd:138`).
- GAME-12 fixed (`clock.gd:547-568` saves weather and what lies on the ground).
- TEST-4 fixed (`dice.gd`; rule objects take `Dice.fresh()`; lint forbids bare randf in `src/shared/game/`).

## Healthy (leave alone)

- No unbounded catch-up after a pause: the engine caps a frame's delta (3 s stall → 0.136 s, `delta_probe.gd`); the
  session clamps things to `CATCH_UP` 1 s, wildlife to 0.1 s and far steps to `LONGEST_STEP`/`FAR_MOST` 16; nature's
  catch-up is capped at `CATCH_UP_DAYS`, herds at `HERDS_MOST` 7 days; `real_time` catches up less than a day.
- Storms cost one chunk near a player per 0.25 s tick (12-22 µs/call); seeds, branches, fruit and wash-up never touch
  unloaded or unfinished chunks (`c.final`), a fallen trunk never lands in an unloaded chunk (`get_cell` air → no solid
  floor).
- Session step costs scale with players, not the world (numbers in SIM-113).
- Ice: holes capped (256), saved and validated, cleared on the thaw; thin ice only for players on the ground, cleared
  when all is frozen or none; a body in water that freezes is lifted onto the ice; a boat on freezing water stops floating.
- Wildlife bookkeeping bounded by loaded chunks (`_settled` pruned in `_settle_new`); herds keep only short districts,
  `herds_from_dict` validates; randomness seeded (Dice).

## Not covered

Client views (`ice_view`, `sky`, foliage of flowers and lilies), `real_weather.gd`, pack-hunt and stalking logic in depth
(`wildlife_fight.gd`), fishing beyond `step`, territory and decay rules, multiplayer desync of the thin-ice rim (the
client's `ice_spread` comes from the clock snapshot), `placed.step`/`melt` cost with many lights (not measured), memory of
a real long-lived save (counts here are synthetic).
