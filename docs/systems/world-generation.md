# World generation

Status: ACTIVE. A Russian copy: [world-generation_RU.md](world-generation_RU.md).

**Purpose.** From a seed and settings to make a world without an edge: the layout of any window of columns
(height, water, top, biome, flags) and a chunk's cells in three stages. The result does not depend on the
order in which chunks are made (a test checks it), so far untouched chunks are forgotten and made again the
same.

**Files**
- `src/shared/world/currents.gd` — the rivers' currents (decision 178, answer 5А): `at(x, z)` — cells per
  second along the river (across the slope the layout's `side`), downstream, in the middle `SPEED`,
  at the bank the share `AT_BANK`; on a lake, in the sea, outside rivers and in a world with no layout of
  rivers (the test one) — zero; a column is laid out once (`lay_out` of three columns across) and stored.
  In a world with a net of rivers (setting `nets` 1) the net tells the way at once (`_by_net`); what follows is for the others.
  Where its water steps down a fall or a rapid it runs to the lower water (its level `LEVEL_LOOK` cells up and
  down the river). Elsewhere its way belongs to the river's middle line, never to where it was asked first (the server
  and each client ask in an order of their own and must be told the same): the line (the river's noise is zero) is taken
  through a net of squares `NET` cells wide laid over the whole world, as links from one crossed side of a square to the
  next (`_next`), their nodes (`_node`: a layout of one column) the same from anywhere. Between nodes of two levels it
  runs down; at one level the whole flat stretch is followed both ways (`_follow`, `_trace_step`), through lakes and
  dry gaps under `DRY_GAP` nodes, to where the water steps up or down, meets the sea or dries up, and it runs to the sea,
  else to lower water, else to where it dries up, never up; between ends of one kind by where they are (`_way`). So a
  river turns only on a ridge and at the bottom between two slopes. The way is kept for every link of the stretch. The
  search runs `BUDGET_US` a frame, one stretch at a time; till it ends the river stands still (`budget_us` — more in
  tests and tools).
  Where the river's noise is nearly flat (`delta_slope`: wide bends, where rivers meet) `side` is not told, so no current is and the
  water stands; the middle line there is still told by `middle` (from the noise's own value and slope,
  `LandLayout.river_slope`) and the way up by `rises` (from where the sea is nearer), for the fish that go up a river
  ([wildlife/rules.md](wildlife/rules.md) «Runs up a river»).
- `src/shared/world/land_layout.gd` — a chain of parts (each calls only itself and the parts before it;
  callers preload `land_layout.gd`, `WorldGen` extends it): `land_base.gd` (the settings' tables, the
  constants, the fields, the noises and hashes) ← `land_relief.gd` (`_window`, the lattice, `_relief`, ranges
  and mesas) ← `land_water.gd` (`_water_row`, volcano cones) ← `land_cover.gd` (`_layout_row`, `_cover_row`,
  ravines, biomes) ← `land_caves.gd` (`_cliffs`, `_fill_pits`, `_entrances`, `_banks`, `_hillsides`) ← `land_layout.gd` (`_tunnels`,
  descents, `lay_out`, `find_place`, `column_color`). The text below names the layout as a whole.
- `src/shared/world/land_layout.gd` — the layout from noises: slow noises on a lattice through `LATTICE`
  cells, the distances to the shore and a river; each row of a window in two passes, `_water_row` (relief, sea,
  lakes, rivers, deltas) then `_cover_row` (climate, ground, biome); continents, mountains with scree and snow above
  `WorldData.SNOW_LINE`, rivers by steps (rapids, waterfalls), deltas, lakes (no nearer than `lake_shore` to
  the sea: a low shore stays between a lake and the sea, a lake does not cut into the shallows deeper than
  it), the climate (warmth, moisture), caves (`_tunnels`, the number by the setting `caves`; with the setting
`cave_shape` 1 (worlds before the grottos; 0 — old ones, hollows of 3D noise with pits and slits for mouths) halls of two
tiers, lenses with a domed ceiling and a floor rising gently to the rim, joined by galleries three to five
cells wide, every hollow three cells tall or more: `WorldGen._halls`; the way in is a descent
(`_cut_descents`, `DESCENT_*`): a trench three cells wide from dry ground that sinks three levels in four
cells, turns into a tunnel `DESCENT_HEAD` cells tall and ends on a hall's floor, which is filled up to it, with
rubble sloping a level a cell from its sides, so whoever comes down walks back up; a gallery into a
mountain's side goes on down the same way; with `cave_shape` 2 (new worlds since the grottos) also
grottos and sinkholes (`_grottos`, `_sinkholes` into the layout's `grotto` — the floor plus one — and `vault`,
cut by `WorldGen._grotto_air`; the halls keep `GROTTO_ROOF`+ cells under them): a grotto (`GROTTO_*`, a square
of `GROTTO_GRID` by `GROTTO_CHANCE`, found by a glance over the square and a closer look, `_grotto_near`) lies at
the foot of a slope rising `GROTTO_CLIMB` within `GROTTO_REACH`, dry and level in front: a level floor
`GROTTO_LEVEL` cells in (open to the sky between sheer sides where the slope is low over it), a mouth
`GROTTO_MOUTH` wide and up to `GROTTO_ARCH` tall, a hall `GROTTO_LONG` × `GROTTO_WIDE` with a vault up to
`GROTTO_HEAD` and stalactites, its floor sinking `GROTTO_SINK` levels, and from its back a descent on down; a
sinkhole (`SINKHOLE_*`) on level dry plains or highlands: a hole `SINKHOLE_HOLE` across to the sky over a hall
`SINKHOLE_HALL` across at `SINKHOLE_FLOOR` under the sea, the fallen roof heaped under the hole and a cone of
scree from one side of the rim falling a level a cell, the way back up. Each square is worked out once, a square a
step of a chunk's job (`_settle_caves`), so no step lays out a big window; kinds of caves (biomes `where: cave`, `Biomes.CAVES` by tier): each
region of about `CAVE_REGION` cells of a tier, its edges bent by `CAVE_WOBBLE`, is one kind picked by `cave_share`
(`WorldGen.cave_kind(x, z, tier)`), and `_cave_kind_cells` gives its halls the kind's floor (`cave_floor`:
mycelium, on which `Grass._cave_floor` grows moss and mushrooms, glowing ones too), a pool of `pools` where the floor
dips deepest (lava; the hall's size over `pools_from` of `HALL_MOST`), still water to `flood` (at most
`FLOOD_HEADROOM` under the ceiling, its bits in `_hall_water`), blocks of `crystals` on the floor (never under the
ceiling since 2026-12-20) by `crystal_chance`, and `cave_walls` (deep rock) `CAVE_WALL` levels round its halls and in a thinning shell
beside them; with no cave bundle the caves are bare stone as before). A kind with `instead_of` (the caves of the coloured
gems, in the crystal cave's bundle, which old worlds have) has no share of its tier: it takes the place of that kind in
`cave_share` (0..1) of its regions, those where the land over the region's middle is one of its `under` (none: any), by a
roll of its own (`Biomes.CAVES_INSTEAD`, `cave_instead`; the region's kind is remembered in the generator). So the kinds of
all other regions stay as they were, and a world begun before gets such caves where no chunk is made yet: turquoise under
deserts and savanna, emerald under jungle and hot shores, amethyst under taiga and tundra, topaz under steppe, ruby in the
lower tier under any land (`tests/unit/world/gem_caves_test.gd`). Lava (`burns`) burns a body that stands
on it or walks into it and throws it back (`Character._touch_hot`), and a thing dropped on it burns up
(`WorldCells.add_drop`, a death's sack stays); lava and crystals (`light`) light the cave round them
(`GlowSkin`, and `GlowLights` for people and things). Water is still, so nothing yet turns lava under water to stone; with the
  setting `relief` 1 (new worlds; 0 — old ones) ridges, gorges and outliers where it is cool and damp, mesas
  with striped walls and canyons where it is hot and dry (`_ranges_and_mesas`); with the setting `climate` 1
  (new worlds; 0 — old ones) warmth goes by climate zones: the slow noise of a zone (`n_zone`, `zone_slower`
  times slower than the former warmth noise), which the former noise only stirs by `zone_spread` (`_zoned`),
  so the biomes of one zone lie in patches side by side, and the cold ones far from the hot; with height it
  gets cold half as strongly; with the setting `landscape` 1 (new worlds; 0 — old ones, the stage 2 landscape)
  the noises of warmth, moisture and zones run `big_biomes` times slower with `big_biomes_octaves` more octaves
  and their field bent by `WARP` cells (`_warp`, scaled with the window's step in `_sample`), so a biome takes
  minutes to walk across and its edges still wind; the river noises run `river_longer` times slower (fewer,
  longer, straighter rivers), a river is 1 to `river_widest` times wider by the moisture of its land (`river_dry`..`river_wet`: narrow through deserts and tundra, wide through forests, swamps and jungle), widens over `river_mouth_wide` cells before
  its mouth and its bed sinks a level every `river_sink` cells in from the bank, to `river_deep`; lakes are
  fewer and bigger (`lakes_wider`) and the land dries away from water more slowly (`wet_fade_wide`), so no
  ring of another biome lies round every pond. Also with `landscape` 1: land of a climate biome with `by_water` within its
  `by_water_reach` cells of a lake (a low one in the plains, as lakes are laid) or of a river that carries water
  (`oasis_flow` over the river noise's start; dry beds do not count) is that biome (a desert's oasis); a swamp's level
  open ground stands a level up in a hummock on the share `hummocks` of its columns; the plateau and the alpine
  meadow show their record's stone and `clay_as` patches (`_patches`, scree among them: the ground name `scree`). Also with
  `landscape` 1, volcanic land (`Biomes.VOLCANIC`, a biome `where: volcanic`; none without its bundle): where the region
  noise `n_volcano` (`VOLCANO_FREQ`, warped, the last of `window_noises`, `volcano_grid`) is over the record's
  `region_from` the land is that biome whatever the climate (never within `VOLCANO_CALM` of the world's middle, where
  the start is looked for, `_calm`), its ground the record's `ground` with `ground_below` and
  `ground_above` patches (basalt, black sand, ash; black sand by the sea); in each square of `CONE_GRID` cells a cone
  stands with the chance `cones` where the region noise at its middle is `CONE_INSIDE` higher (`_cone_at`, cached in
  `cones`): `cone_rise` levels over the land at its rim, `cone_reach` cells round (shrinking within `CONE_COAST` of
  the coast), its slope a power `CONE_POWER` of the distance, its crater (`crater_share` of the reach) `CRATER_DEPTH`
  under the rim and floored with `crater` (lava: drawn flowing, with sparks and smoke over it, no snow on or round it and blue fires round it by night, see
  [rendering/camera-effects.md](rendering/camera-effects.md) `lava_vents.gd`, `crater_fires.gd`); the cuts `CONE` and `CRATER` keep rivers, lakes and cave mouths off
  it. Hot springs lie in the deepest hollows of the low patches, where the soil noise is under `springs_below`: a pool
  a level or two into the ground, on black sand, its water tinted by the record and warm by its `water_heat` (`WorldCells.water_heat`: any water in a column of that biome; see [time-weather.md](time-weather.md) «Hot springs»). What the land gives, and the tools it
  takes: [interaction/hands.md](interaction/hands.md) «Deposits». With the setting `shores` 1 (new worlds; 0 — old ones) the low land by the coast lies `shore_low` levels lower, down to the sea's level, fading out `shore_fade_from`..`shore_fade_to` cells inland, so it lies level with the water for tens of cells (the surf washes over it, see [chunks.md](chunks.md)); the shallows off it run `shallows_wide` cells, and a lake's shore rises a level every `lake_shore_run` cells. `SETTING_KEYS` lists the settings for the saves and menus. `DEFAULT_SETTINGS` — the settings of the «New world» screen. Ground by the
  water above the sea rises to its level (`_banks`), and farther goes down a level per column, up to
  `BANK_SLOPE` columns: the bank of a river above a rapid, going past land laid out lower, is a slope, not a
  wall of one column. Beyond its banks a river digs the land into a valley that rises a level a column; a
  river through land more than ten levels over its bed (a range's crest at a river's head, a plateau) runs in a
  canyon instead: its walls stay sheer and the land beyond keeps its height (dug into a valley, it left the
  walls standing as a stone ridge two columns thick).
- With the setting `banks` 1 (new worlds; 0 — old ones) a river's water stays a level deep for `bank_shallow`
  cells in from its bank before its bed sinks (a player wades there; at the sea's level, where the water is
  flush with its cell, the bank's slope is the wading strip), the bank beside the water lies at the water's
  level (not a level over it) and the valley beyond rises a level every `bank_run` columns, not every column:
  a player panning gold walks down to the water instead of stepping off a ledge into a deep channel.
- With the setting `swamps` 1 (new worlds, folder letter `w`; 0 — old ones) a swamp's pools and mires lie on its
  ground at any of its heights, not only where it lies at the sea's level (most swamps stand two to four levels
  over it, so a mangrove thicket held no water): the row lays such a column out as a pool at the ground's level,
  marked `POOL_SPOT`, and `_swamp_pools` (the first window pass, before `_entrances`) keeps it only where the eight
  columns round it are dry and lie at that level or a level over it, by the rows' layout alone (the same in every
  window), else turns it back into dry ground. Test `generation_test._test_swamps`.
- With the setting `pools` 1 (new worlds, folder letter `q`; 0 — old ones) a hot spring's columns are laid out as
  `POOL_SPOT` too and judged by the same `_swamp_pools`: its water is level, with banks and islets where the ground
  goes up, where in old worlds each column's water lay at its own ground's height and fell in steps from one to the
  next. Test `volcanic_test._test_level_pools`.
- **The net of rivers.** With the setting `nets` 1 (new worlds, folder letter `t`; 0 — old ones: rivers apart along the zero
  lines of `n_river`) rivers are told by `RiverNet` (`src/shared/world/river_net.gd`, the layout's `net`), not by the noise. The
  land is cut into squares of `S` cells with a node in each. A node lies as high as the continent noise round it says
  (`pot`, higher on mountains and volcanoes); its water goes to a lower neighbour, the one deepest in a valley of a slow noise
  (`down`), so it always comes to the sea, seldom to a hollow (a lake). What it carries is the rain of all above it (`carries`); a
  stream shows from `net_source` of `terrain.yaml` on (by the setting `rivers`), or where a brook rises on a mountain (`_brook`).
  From what it carries come its width, its arms (`_arm`), the bends it has left (`_oxbows`: still water, the feature `LAKE`)
  and its delta (`_delta`). Its level (`climb`) never rises downstream: it comes down a mountain by the same rapids and falls
  (`_river_level`). `_water_row` asks `at` for each column: the cells from the middle, half the width, the climb, the kind of water
  (kept in the layout's `flows` plus one, 0 for no river within `REACH` of its bank). For each square of `FINE` cells it keeps the
  few pieces a column there is measured to (`_square`) and how the net is bent at its corners; for columns far apart (`apart`, a map) it does not. All is worked out from the noises alone and kept, so
  windows agree; a chunk's job works it out first, a node a step (`settle`). `Currents` asks the net which way the water runs
  (`line_by`), at once. A map that looks at every few columns sets `net_least`, so a brook is still drawn a pixel wide. Tests
  `river_net_test.gd`; the land is pinned in `generation_test._test_terrain`.
- With the setting `springs` 1 (new worlds, folder letter `f`; 0 — old ones; backlog 2н.7) each `SPRING_GRID` square
  has one spot (`spring_spot`, a hash, kept `SPRING_CLEAR` / `SPRING_CLEAR_SOUTH` from the square's edges) where a
  spring may rise with its biome's `spring_chance` (+`SPRING_WOODS` on a wooded mountainside, `WOODS`). `_springs`
  (the window pass right after `_swamp_pools`) makes it a pool of `SPRING_SIZE` × `SPRING_SIZE` columns a level
  deep, its water at its lowest column's level, floored with the biome's stone and stones here and there round it,
  where the pool's columns are dry land away from water (`SPRING_AWAY`) off sheer tops, cuts and cave mouths and the
  ring round it lies from `SPRING_DROP` under to `SPRING_RISE` over that level, judged by the rows alone (the same in
  every window). No tree nor bush grows within `SPRING_CLEAR` of it, `SPRING_CLEAR_SOUTH` to its south where crowns
  would hide it from the 3/4 camera (`spring_near` in `_tree_at` and `_bushes`; `spring_rises` remembers each spot
  in the generator). `spring_at(x, z)` tells a pool's column: raw water drunk there never makes one ill
  (`ActionsWater.spring_water`). Test `generation_test._test_springs`.
- With the setting `smooth` 1 (new worlds, folder letter `m`; 0 — old ones) nothing on a cliff is narrower than three
  columns: `_cliffs` (the window pass before `_entrances`) lowers posts, fills slits, then lowers the posts left where
  only a part of a slit could fill (`_level_narrow`: a column goes to the level of the best square of three it lies in,
  and takes that column's ground, biome and sheerness; `CLIFF_STEP` levels off or more, one on sheer ground, stone and mesas). Not by
  water, on cones or craters; the floors of canyons, gorges and ravines (`RAVINE` in the layout's `falls`) are ways through and are not
  filled, and a canyon's floor is `CANYON_HALF` columns wide either way at least. The buttes by the mesas stand by a
  slower noise (`_butte`, `BUTTE_STRETCH`): fewer and wider. The clay in the sand (beaches, water's floors, mesa tops)
  goes by a noise of its own (`_clay_at`, `CLAY_*`): long patches along the shore, or all one way far from water, that
  break up into islets at their edges; its share is about as before. Test `generation_test._test_smooth`.
- With the setting `drylands` 1 (new worlds; 0 — old ones) climate biomes are picked by their `dry_warmth` /
  `dry_moisture` windows where they have them (`Biomes.pick(t, m, true)`, the smaller dry window first): the zoned
  climate of `climate` 1 with `landscape` 1 is never warmer than ~0.9 nor drier than ~0.36, so the old windows of the
  red rocks (warmth ≥ 0.86) and the salt flat (moisture ≤ 0.36) were never reached and the steppe's (≤ 0.42) seldom;
  the steppe takes the dry side of the warm land and the forest steppe its wetter edge. A warmth below 0 (cold
  polar mountains) is picked as 0, not as no biome. And the biome a lake or a river
  greens (`by_water`, the oasis) is asked of the biome of the column's moisture away from water (`OASIS_LOOK`): land
  by the water is wetter by up to `wet_fade_wide` × 5, which took it out of the desert's window first, so no oasis grew.
- With the setting `hillsides` 1 (new worlds; 0 — old ones) no column of soft dry ground sticks out of a
  hillside (`_hillsides`, after the banks): one with its two opposite neighbours a level lower (a ridge or a
  tongue one column wide, a peak), or an outer corner whose high corner has the column across it a level
  lower, stays a cube under the slope rules ([world-data.md](world-data.md)), and on a steep hillside running on
  the diagonal many of them made a checkerboard of cubes. Such a column goes down a level, up to
  `HILLSIDE_ROUNDS` times over the window (lowering one can make its neighbour stick out); not sheer tops,
  stone, mesas, mires or cave mouths, nor next to water. The window's margin is judged as the window has it, so
  by a chunk's edge a column may come out a little differently from the next window (a cube left, never a hole).
- With the setting `edges` 1 (new worlds; 0 — old ones) two climate biomes meet in a band of patches 20–30
  cells wide, not on a line: the warmth and the moisture a climate biome is picked by (`_cover_row`, `Biomes.pick`)
  are stirred by the noise `n_edge` (`noise_edge` of `terrain.yaml`, its window grid `edge_grid`) by up to `edge_fray` either way,
  warmer as drier, so a wood's trees, grass and ground run into a meadow in tongues and islands (the user's pick
  2026-12-02; a wider band, 0.02, broke the biomes up into crumbs). Only the climate's pick: relief biomes,
  glaciers, alpine meadows and the snow of dry beds keep the warmth unstirred. Test `generation_test._test_edges`.
- With the setting `grounds` 1 (new worlds; 0 — old ones) the ground follows the biome more (`_cover_row`,
  `_ground_of`; the user's pick 2026-12-02): a climate biome's grass is its `moss` material (`plants:moss_ground`
  in the woods, role `moss`, `Mat.MOSS_GROUND`: `Grass.kinds` grows on it `CARPET_CARDS` cards of the dense moss pile
  `Grass.CARPET`, blades 1–2 texels high, the user's pick) where the soil noise is over its `moss_above`; clay (the `bank` role) within `clay_reach` cells
  (+ up to `CLAY_FRAY` by chance) of a lake or a river that carries water (`fresh_reach`) where the soil noise
  is over `clay_soil`; a wooded mountainside shows scree where the steep noise is over `steep_stone` and
  stone over `steep_rock`. The woods' darker grass is their `tints` (every world). Test
  `generation_test._test_grounds`.
- With the setting `islands` 1 (new worlds; 0 — old ones; the user's picks 2026-12-17) rare groups of one to three far
  islands rise out of the open sea (`_lattice_row`, `_island_at`, `_find_islands`, cached in `islands` by square): one
  square of `ISLAND_GRID` cells in `1 / ISLAND_CHANCE` holds a group, its middle at least `ISLAND_OFFSHORE` cells from
  any land of the continent noise (checked on `ISLAND_RINGS` rings), each island a stretched, wobbling ellipse
  `ISLAND_REACH` cells across that rises from the sea floor by `ISLAND_STEEP` and replaces the coast value where it is
  higher (no rivers or lakes on it). The window keeps `island` per column: `ISLE_REEF` in the shallows round it,
  `ISLE_LAND` + the share toward its middle on its land (lifted up to `ISLAND_RISE` levels inland, no swamp). Its biome
  is the record with `where: island` by warmth (temperate pines, tropical palms on white sand, cold scree); from
  `ISLAND_ROCK` of the way in a stony knoll of one to four levels (`ISLE_ROCK`, by the shape and hills noise) whose
  stone holds the rare ores by their `island_veins` share, `ISLAND_ORE_EASE` points easier than the ore noise elsewhere
  (`Mat.island_vein_at`, `world_gen._isle_vein`). Warm reef shallows (`ISLAND_REEF_WARM`, at most `ISLAND_REEF_DEEP`
  levels down) get the `coral` role material on their floor, raised to `ISLAND_REEF_TOP` below the sea, on which the
  coral plants grow (`grows: seafloor`, [world-data.md](world-data.md)). Test `generation_test._test_islands`.
- A body walks out of whatever it falls into (it climbs one level, `tools/escape_map.gd` checks a patch):
  ravines (`_ravine`) are `ravine_depth` deep on a floor `ravine_floor` wide and come up their sides in
  terraces of one level, by the distance from the noise's zero line (`_across`: the noise over its slope); a
  gorge (relief 1) goes down to its floor in such terraces too (`gorge_*`); a swamp's pools and mires lie only
  on ground at the sea's level (with `swamps` 1 on any level ground of the swamp, its shore at the water's level
  or a level over it) and `pool_shore` cells from the water a beach lies along (a pool by the beach was
  held by a one-column rim of sand); a hollow of a few columns two levels or more below all round, with no way out
  within `PIT_REACH` columns, rises to a level under its lowest rim (`_fill_pits`, before the banks); a
  hollow among mesas walled round by a higher tier, or the lowland ringed by mesas, rises to the lowest tier
  round it (`_mesa_wall`: eight rays to `mesa_hollow` cells over the tiers of every second column, kept in
  `mesa_tiers`). What is left: now and then a slot of a mesa's tier a couple of cells long, joined to the
  rest only across a corner.
- `src/shared/world/world_gen.gd` (inherits the layout) — writes the cells: `TERRAIN` (stone, ore, soil, top,
  water, caves) → `PLANTED` (trees by biome; needs its own TERRAIN only: a crown that reaches into a chunk not made yet
  is grown into it with that chunk's terrain, `_regrown`, `Growth.crown_into`, the world the same in any order; until
  2026-12-25 the trees waited for TERRAIN on 3×3 around, a ring of chunks more round everything built: 128 made for 40
  built in a strip three wide, 90 now) → `SHAPED` (slopes, corners,
  shrubs; needs PLANTED around); the jobs `start` / `step` by a row or a tree (the window's end, entrances, pits, banks and
  hillsides, a step each, `WINDOW_ENDS`; a crown `CROWN_STEP` 16 points a step, the points of a column at once,
  `Growth.fill`: no step over ~1 ms on a PC,
  optimization row 12); `find_spawn`, `pack` / a saved
  chunk comes at once SHAPED, `forget`. A chunk's window is `WINDOW` (22) columns a side for its 16, so its
  margins are its neighbours' columns: `_lay_row` takes the columns another window laid out before (`_laid`,
  only those within `MARGIN` of a chunk's sides, before the window passes; listed per chunk once, row 10) and lays out only the rest, which a
  column the same in any window allows (the test and demo worlds lay out every column, `_keeps_columns`); kept
  till every window round them is laid out (`_drop_laid`), `LAID_KEPT` chunks at most. Terrain stage
  2026-12-10: ~15 → ~10 ms a chunk on a PC, the loading of a new world in a browser −20 %. A new chunk's cells start
  as a copy of `_stone` (all stone, made with the generator) up to its columns' lowest dirt, and the columns write
  from there up, below it only their ores (optimization row 11, WORLD-6B; ~5 % of the rows' writing).
  **The terrain in a worker thread** (optimization row 12b, WORLD-1B): where the build has threads (`can_thread`, by
  `TableLock.threads`: a PC, the Android app, a server on them; not the browser, not the worlds laid out by plan nor a
  client's copy of a server's world) `start(key, TERRAIN, true)` sends a new chunk's terrain to a task of the engine's
  `WorkerThreadPool` (`Away`, one at a time: `has_room`). The task runs the same terrain job on a twin generator
  (`_make_twin`: the same seed, settings, terrain numbers and grounds as this one took them, with noises, caches,
  `_laid` and a world of its own), `AWAY_BATCH` steps between two looks at `TableLock` (slot `GEN_SLOT`), and
  leaves the chunk and its window. `step` of such a job does nothing till the task is done (`landed`), then puts
  the chunk into the world (`WorldCells.put_chunk`) and grows the crowns of the neighbours' trees that reach in, those
  still growing too (`planted` holds a chunk's trees from the start of their job);
  with `AT_ONCE` steps or more it waits for the task. The trees and the shapes stay on the main thread (they
  write into the neighbours). A chunk from the save is brought back by the main thread; a task begun before the
  content tables changed (`TableLock.epoch`) is made again here; the chunk a task is at is not forgotten nor
  started twice (`_pending`); a generator let go waits for its task. `missing(..., ready)` gives only what can
  start now (`READY_AWAY`: terrain for the worker; `READY_HERE`: a saved chunk, the trees of a chunk with its terrain),
  `work(key)` what the main thread can do towards a chunk meanwhile. The world is the same to the bit (1152
  chunks of 18 worlds made both ways; a session walking with and without the worker, the chunks made in another
  order). New code reached from the terrain stage (`_sample` … `_fill_row`) keeps to the workers' rule: it writes
  no static, and what it remembers it keeps in the generator (the twin has its own).
- `src/shared/content/biomes.gd` — a column's biome by climate (`pick(t, m)`: the narrowest window first, over
  packed copies of the windows) or
  by relief (`where`: sea, beach, rock, plateau, swamp), its top, the shares of trees and shrubs, chances;
  `Biomes.NONE` — bare grass.
- `src/shared/content/trees.gd`, `bushes.gd` — the registries of species of trees and kinds of shrubs (the
  mods' data). Every species has its looks and is drawn from them in 3D (`picture` is required and its look.yaml
  must name a `volume`, `Trees.check`; the generators of the old leaf-cluster crowns left in trees PR 6, the
  pictures with step 6 of the pseudo-3D trees): `src/shared/content/tree_looks.gd` reads them (`picture:
  tree/look.yaml` in its `trees.yaml`): its looks (3 sizes × 2 variants, `variants`), each with its trunk's height in cells, its
  crown's cells (`crown`: a span of cells up for each column of the tree's own frame, `crown_of`; `to_world` for the
  tree's own turn) and its trunk's rings (`ring`: the axis and radius of its bark by height, `rings_of`, `ring_at`),
  a stump a look (`stumps`: how high its cut stands, `top`, and its rings), the pieces (`pieces`: a log's and a fallen
  trunk's `axis`, the line its bark lies along, a broken trunk's `top` and rings) and its colours: what the server grows
  its trees by and holds a body off them by (see character.md; the grass round a trunk's foot follows its ring too).
  They are fitted to the looks in 3D (`volume.yaml`) by `tools/tree_fit.gd`, run after
  `tools/art/trees/src/export_p3d.py` (view_trees_test `_test_tree_fit` checks each file is as it writes it); the client
  draws each look from `volume.yaml` (`tools/art/trees/README.md`; [chunks/foliage-trees.md](chunks/foliage-trees.md)).
- `src/shared/world/growth.gd` — how a tree and a shrub grow into the world's cells: the shape of the trunk
  and crown (`trunk_box`, `height` by the looks, `fit`), `place` / `grow` / `fill`, `place_young` (a young tree
  grown from a sapling: a short stem under a crown of one or two lattice points, drawn in 3D by its species' young
  looks, in leaf clusters by Foliage for a species without them), `bush_fits` / `place_bush`; the
  generator plants a shrub only where there is no drop down around (`bush_level`), otherwise on a lone mound
  or at the edge of a cliff it hangs over air. The client puts a shrub on the ground under its middle
  (`Foliage.bush_foot`): if beside it was dug and under it became a slope, the shrub goes down onto the slope.
  Felling is a rule of the game: `src/shared/game/hands/felling.gd` (`fell`), see [interaction.md](interaction.md).
  A species with looks grows by its look (`_pictured`): `look_index` (size by the scale and the column,
  `variant_of`; `turn_of` — the tree stands turned in the world, one of `TreeLooks.TURNS` 64 ways, 5.6° apart, since
  2026-11-30, eighths before), a trunk of logs exactly the look's height and
  crown points where the look's crown cells are, grown the tree's own height (`_offsets`, worked out each time: the
  lattice's columns whose middles, turned and shrunk back, fall in a crown column, at the levels whose middles fall
  in its span, a span of one level of the other parity getting its point under it; a crown too small for the lattice
  gets one point over the trunk). The crown's cells are those its 3D crown's clumps, fronds and bunches reach (the
  core's corners, a palm's leaves; the dead tree's limbs), from two cells over the foot up; a look's cells of log are
  the pictures' (a broadleaf look's trunk ending a cell into its crown, a conifer's up inside it as far as its drawn
  trunk, the willow's up to its dome's rim, a palm's its trunk's height), lowered by `tree_fit.gd` where its crown,
  grown some own height and turned some way, would have no leaves over them. `standing_look` tells a standing tree
  from a young one (its sapling's record) and from a stump by the trunk's height and the leaves over its top round the
  crown points nearest the trunk (`_probes`, kept in the look for each way it stands): a stump cut as high as a smaller
  look's trunk lost them to Felling. A saved chunk packed at earlier trees' looks (`WorldCells.TREE_LOOKS`, «looks» in
  `pack_chunk`) grows its old trees of the species given looks since (TreeLooks `since`, 1 unless look.yaml
  says: 5 for every species since its trees stand any of 64 ways, 4 since its crown cells were fitted to the 3D
  looks and grown to each tree's own height)
  again as their looks in its last restore steps (`Growth.outgrown` / `regrow`, `WorldGen.Job.regrow`); stumps
  and young trees stay. Not by `standing_look`: an old tree's trunk may be as high as a look's, its crown over it.
  A great tree (`Growth.GREAT`, size 3; one look a species, `has_great`, none of the dead tree) never comes of a column's
  roll: the generator makes `GREAT_CHANCE` (4 %) of a wood's trees great (`WorldGen._greats`, off the chunk's edges, no
  other tree within `GREAT_ROOM`), and a planted one becomes it in `great_years`
  ([interaction/hands.md](interaction/hands.md)). Its column is noted in `WorldData.tree_age` (`GREAT_AGE`; a `TREE_MAPS`
  record, saved and sent with the chunk), which tells its stump's size. Under the open sky a tree needs room only for its
  trunk and the lowest leaves over it (`open_height`, a look's `room`): the rest of a crown rises over the world's
  ceiling, drawn whole, with no cells there.
  A wood is planted a quarter thinner than its biome's chance says (`WorldGen._crowded`, decision 455): of two trees
  within 4 columns the one of the later roll is left out, the nearest places looked at first and only so many of them
  (`CROWD_TREES`) that woods of any thickness lose about a quarter, the closest pairs first. It reads the columns' rolls alone, so
  it comes out the same from any chunk.
  Undergrowth: near some 4 trees in 10, where there is ground for it, stands a sapling of their kind at one of its four
  stages (`WorldGen._undergrowth`, `_sprout`: an ordinary sapling's record with `Growth.UNDERGROWTH` for its third
  field). All three come only in chunks made anew: a saved chunk keeps what it has. Test `tree_sizes_test`.
  Pieces of wood lying in the woods (decision 5А of the trees' redraw): a log, a fallen trunk with its limbs, a broken
  trunk with a sprout (`Growth.PIECE_LOG` / `PIECE_FALLEN` / `PIECE_BROKEN`, TreeLooks `pieces`, drawn in 3D from
  the species' `volume.yaml`, `tools/art/trees/src/p3d_wood.py`). One place in each `Growth.PIECE_BLOCK` (8) square of
  cells (`WorldGen._piece_site`, a lattice column by the square's hash) has one by the biome's `pieces` chances
  (`_piece_kind`; the woods' biomes), of one of the biome's species, on ground a tree would take (`_ground_takes`);
  a log or a fallen trunk only on level dry ground as far as the layout reaches (`_level_way`), and no tree grows on
  its place or within `PIECE_ROOM` cells of the way it lies (`_piece_blocks`, in `_tree_at`; the way is
  `Growth.piece_dir`, its length the kind's largest `reach`). A piece is a candidate with a fifth field, its kind:
  `Growth.place_piece` notes the tree, lays one log cell on the ground and the kind in `WorldData.tree_pieces` (a
  tree record, saved with the chunk); `Growth.piece_look` tells it (a stump's look is none there).
- `src/shared/world/test_ground.gd` — the test world, two of them (the world setting `slopes` 0 and 1, folders `test` and `test-o1`), listed last on «Load a world» in the developer mode (`WorldList.test_worlds`): sites of relief,
  biomes, plants (a garden — pens of trees of 15 cells, east of it fields of ears), «Camp», «Star cave»
  (`TestGround.STAR_*`), a two-storey brick «House» (`HOUSE_*`: walls, floors and the stairs of block steps — cells from `extras`, the
  door, windows, furniture and lanterns — `plan_things`, put by `Placed.put_plan` only in a new
  test world), «Descent» and «Descent at 45°» (`DESCENT*`: steps 5×1 to the world's bottom, an entrance
  10×10×10) and «Beach» (`BEACH*`: gentle sand into a sea as deep as the bottom); it replaces `WorldGen` at
  `TestGround.SEED`.
- `src/shared/world/test_showcase.gd` — a part of the test world: the grounds of what
  came with v0.3 and later — «Felling» (stumps and lying pieces: a plan tree's fifth field, `STUMP` or a
  `Growth.PIECE_*`), «Diagonal pond», «Lake by the sea», «Caves» (a hall per cave kind, dressed from its
  record, the gems' east of the others), «Volcano», «Oasis», «Meadow of curiosities», «Furniture» and «Workshop» (every `furniture` item,
  the lights, the fires, the stations), «Ruins» (cracks laid in `_init`), «Zoo» (tamed animals of
  `plan_animals`, brought in by `Session.from_saved` in a new test world) — and the scree `PATHS` from the
  spawn to every ground, a board on a wall by the start camp and signposts (`BOARD`, `POSTS`: one key a line).
- `src/shared/world/test_manor.gd` — the last part of the test world (callers preload it): «Manor» (`MANOR`,
  x 54..95, z -96..-62), a big furnished house built only of what a player builds and sets down: two floors
  (`MAIN`: cut stone below, wattle between log posts above, a hollow roof two cells thick so the view
  under it opens like under a ceiling, its top of ramps (`extras` rows take a fifth field, the top block's form)
  in red roof tiles, log gables, a brick chimney; the wing's roof in slate with a stone gable), a one-storey wing (`WING`), a porch with a balcony
  (`PORCH`), inner walls and doors (`INNER`, the plan's `manor_openings`), rooms dressed from `manor_rooms` with
  their stores filled (`manor_stores`, `Placed.put_plan`'s `items`), and a yard: a vegetable garden (`farm_bed`), flower beds
  (`growth`), fruit trees, berry bushes, a smithy corner, a woodpile (`plan_drops`), the fence with its gate and
  a scree path (`MANOR_WAY`) to the path north with a signpost.
- `content/core/test_world.yaml` — the test world's plan (audit DATA-10): what stands, lies, grows and lives on
  the grounds (the houses' furniture, doors and windows, the camp's drops and things, the curiosities, the
  workshop row, the zoo's pens, the manor's rooms, tables, stores, yard, crops, flowers and trees), the ids the
  code puts by a role of its own (`things`: fence, gate, signpost…) and the cells of the buildings
  (`blocks`). It is a file of the core mod, not a kind of record: `TestGround.plan()` reads it once through
  `Content.parsed`, whatever bundles the world has (an old test world too), and `listed(key)`, `thing(role)`,
  `block_or_none(name)` ask it; a thing of a bundle the world is without is left out where it would stand. The
  shapes of the land (caves, descents, relief, roofs, walls) stay the code's. The three scripts name no id of a
  mod but the core's, and every id of the plan is a record of some bundle (`content_test`
  `_test_test_world_plan`).
- `src/shared/world/demo_land.gd` ← `demo_build.gd` ← `demo_world.gd` (callers load the last) — the demo world
  (seed `WorldStore.DEMO_SEED` -2, folder `demo`; offered in the developer mode only, saved or not: the «Demo world» row
  last on «Load a game», `WorldList.demo_worlds`, its trash button builds it anew, and among the worlds of «Create a
  server»; played last, «Continue» goes on in it without the mode too, as in the test world; `/test new demo` on a
  server; `save_test` `_demo_world_offered`): an island the generator
  makes from a seed of its own with a walled town on its plain and a castle on its hill, all from
  `content/core/demo_world.yaml` (read once through `Content`, `DemoLand.plan()`; ids of any bundle, a thing of
  one the world is without left out). `DemoLand` extends `WorldGen` with the plan's `seed` and `settings` and
  changes the layout column by column inside the plan's `bounds` (`_settle`): the ground's zones (`keep` between
  two levels, `flat`), the roads (a band of a block, stepped between two levels), each building's plot levelled;
  no wild tree, bush or wood lying within `margin` of the town, the roads and the fields, no cave mouth within
  `cave_margin`; it sows the plan's `fields`, plants its `orchards`, `trees` and `hedges` and its flower beds
  (`flowers`). `demo_build.gd` lays the walls (a line of [x, z, top], `thick`, merlons on the outer side, round
  `towers` with merlons or a slate cone, `gates`) and the `buildings` as `extras` rows: each its `use` (`uses`:
  storeys, roof gable, pyramid or flat, a door and windows by bays, `windows` 2 in every other, a chimney, a
  belfry, stalls on posts) in its `style` (`styles`: the blocks of the walls, the frame, the roof, the floors),
  stairs up the storeys, blocks of steps of the use's `steps` (logs in the houses, cut stone in the towers). `DemoWorld`
  sets down what stands in them (`plan_things`, put by `Placed.put_plan` in a
  new world): the doors and windows, the hearth before the chimney (cold but where the use is `lit`:
  every fire burning is a light the phone pays for), the furniture by the `furnish` list of the use, its depth
  and storeys (`furnish_key`; the other way round, left for right, in a building whose stairs go up on the right,
  `stairs_right`), the `things` of the streets and yards, `graves`, `fences`, and the tamed
  `animals` (`plan_animals`). The town never falls into ruin (`DemoLand.decays`, `Session.from_saved`). A
  client of a server's demo world lays the land out from the plan's seed and settings (`main_world._join_world`).
  `content_test` `_test_demo_world_plan` checks the ids; `generation_test` `_test_demo_world` builds the town
  and checks where each thing and animal stands, that no tree grows into a building, a wall or a tower and that a
  body gets up all the stairs past the furniture; `graph_test` `_test_full_set` that neither this world nor the test
  world sets down a thing no one can make or find, `plans_test` `_test_copy_of_demo` that its houses copied are built to
  the end. Till 2026-12-22 the stairs of both worlds were things (`tools:stairs`, the plans' `old_stairs`): a world
  saved then loses them (`Session.still_set`, [saving.md](saving.md) «Conversions of old saves»).
- `src/shared/world/bench_land.gd` — the benchmark's world (seed `WorldStore.BENCH_SEED` -3, folder `bench`, never
  listed nor saved: `SaveGame.bench_next`, see [logs.md](logs.md) «Benchmark»): `BenchLand` extends `WorldGen` with
  the `seed` and `settings` of `content/core/bench_world.yaml` (the new world's defaults pinned) and leaves the land
  as it is; the plan names its `spawn` and `places` (forest, meadow, the lake's shore, the sea, the fire by a birch
  grove, the field of ears: dry columns a few hundred cells apart, `BenchLand.place`; a cave's hall, whose level `depths` gives, `BenchLand.depth`) and its campfires burning by
  the places `fire` and `field` (`fires`, set down by `plan_things`), a town at the place `town`: 96 things in
  rows (`town`; optimization row 16), and the latest things of the game in rows at the place `novelties` (the
  benchmark's run «Новинки»; a thing may hold what it holds, a hive its bees; its `veins`, laid `BenchLand.VEIN_DEPTH` cells under the grass by `_fill_row`, grow a patch of each plant over ore, its `druses` stand on the grass); and the quick
  check's camp on a lake's beach, `camp`, 90 cells from the forest: a campfire, a lantern and the last of the novelties (its
  `things` name that block, so the list is one). For a run the player comes in in the
  forest (`BenchLand.come_to`). Each block is in a clearing of the wood no
  wild tree takes (`BenchLand.ROWS`, `things_of`, `_tree_candidates` off each block's `_box`); no camp of the start (`starts_camp`, read by `Session.from_saved`). Nothing decays. `generation_test` `_test_bench_world` checks that each place is still what its name says (the forest under
  crowns, the meadow open, water by the shores and none elsewhere, both by the camp, ears round the field, no trunk among the town's
  things nor the novelties; a change of the generator
  moves them: find them again with `tools/map.gd` on the plan's seed and settings). Shots `bench-*`.

**Interface.** `WorldGen.new(seed, 48, options)`, `lay_out(x0, z0, w, h, step)`, `lay_out_apart(x0, z0, w, h, step)`
(columns `step` cells apart, each laid out as a window of its own lays it out: the lattice stays LATTICE cells apart),
`find_place(what, near)` (and a
ring of it at a time, `find_on_ring(what, near, r, stride)`, for a search spread over frames),
`column_color(lay, j)` (maps), `start(key, stage)` / `step(job, n)`, `stage_of(key)`, `missing(key, reach,
stage)`, `needed(key)` (what else is needed for a chunk to be built: the terrain and trees within 1,
SHAPED itself), the signal `made(key, stage)` (a job finished), `forget(key)`, `generate_area(from, to)`
(tests, tools), `WorldGen.find_spawn(world, around)`, `seek_spawn(budget_us)` and `look_round(budget_us)` (below).

**The start of a world** is the cell `spawn_guess`, found in `_init` or, with `spawn` false, a little at a time by
`seek_spawn` (the map of «New world», the loading of a new world: `SPAWN_BUDGET_US` a frame).

- Without a choice (the setting `start` 0) it is the first good column of rings 16 cells apart out to `SPAWN_RINGS`: of a
  biome a player may start in (the biomes' `spawn`, the meadow; any when no climate biome is loaded), 3 to 8 levels over
  the sea, out of woods, rivers and rough land; else the first land met. The rings are laid out a part of a side at a time
  (`SEEK_PART` columns, `lay_out_apart`), and only the parts whose climate may hold such a biome: `start_sieve.gd`
  (`StartSieve`) tells it from the slow noises alone, as nearly every column on the way to a meadow is of another biome.
  The start is the very one a window a column finds (`generation_test` `_test_spawn_search`), three to seven times sooner.
- With `start` a biome its host chose («Start» of «New world», `[world] start` of `server.cfg`): the number of the biome
  made of its id (`Biomes.start_number`, `start_of`), so it means the same whatever mods are loaded. Which biomes may be
  chosen, and how hard each is on a newcomer (`Biomes.STARTS`: mild, cold, hot, frost), is their field `start`: a mod's biome with it
  joins the page. `start_finder.gd` (`StartFinder`) goes in rings 64 cells apart out to `seek_reach`, reads the climate first,
  picks by each column of the biome the calm dry spot with the most of the biome round it (less than `near_share` waits
  until a few such are met) and takes the first that has fresh water within `near_water` cells on foot and `near_trees`
  trees and `near_food` plants with food within 128 cells (all fields of the start's record, `content/core/data/starts.yaml`;
  the usual start is not judged by them). No such place: `start_missed`, the usual start. The setting changes no land. The
  body then stands on natural ground of the biome (`find_spawn(world, around, true)`), not only on grass.
- «Start» of «New world» offers those the player has been in, and the usual start always. `src/client/game/known_biomes.gd`
  (`KnownBiomes`) keeps them on the device in `user://biomes.json`, apart from the worlds, so that deleting a world closes
  nothing: the HUD tells it the biome the player stands in (`visit`: on the surface, on a server too, not in the test
  worlds); seen from afar is not enough. The worlds saved before it was kept (`old` in the file) say nothing of the kind, so
  `src/client/ui/map/map_biomes.gd` (`MapBiomes`) looks through their maps, once, `BUDGET_US` a frame while «New world» is
  open: the biome in the middle of every chunk the player saw themselves, as that world's generator and bundles lay it.
  `KnownBiomes.start(settings)` is the start chosen, 0 while its biome is not known or its mod is off. The host's
  `server.cfg` is not asked for any of this.
- `start_look.gd` (`StartLook`, `look_round` → `start_look`) reads from the layout alone what lies near a start: the ways on foot
  to fresh water, clay, woods and food, the trees and the plants with food. The finder judges by it, «New world» shows it
  under its map, and `tools/start_check.gd` measures by it the starts of many seeds, kinds of world and biomes (a table;
  run it after a change of the biomes, the climate or the start's numbers).
- A start found is kept for the run by what it depends on (`_found_spawns`: generator, seed, settings, the numbers of the terrain and
  the start, biomes), so the world made from the map of «New world» starts without looking again. A world keeps its start in
  `world.json` (`spawn`: `start_to_saved`, `take_start`; since 2026-12-22), so a later build's numbers do not move where
  newcomers to a server come. A save that keeps the player's place, and a server's world joined (`RemoteGen`), look for
  none. The biomes decide only where the start is, never the relief: switching a biome bundle off moves the start to the
  nearest meadow left, the land stays.

**Who uses it.** `session.gd` (orders the stages around the players within a budget, forgets the far ones —
[session.md](session.md)), `chunk_streamer.gd` (`needed`, `made`), the maps (`minimap.gd`, `map_view.gd`,
`world_setup.gd`), beasts (`gen.lay_out`: the column's biome for a kind with `biomes`), `clock.gd` (weather by
place), `tools/map.gd`, benches.

**Data.** Biomes are the kind `biomes` (`content/biomes/<biome>/data/biomes.yaml`); species and shrubs —
`trees`, `bushes` (the «Plants» mods); materials by roles (`beach`, `bank`, `scree`, `snow`, `peat`, `salt`,
`ice`, `ore`, `trunk`, `crown`; no role — soil or stone is put). A biome's soil is `top`, and where the soil
noise is above `clay_above` — `clay_as` (clay, peat…): the soils' names are turned into materials by
`gen.grounds` (`Biomes.top`, `Biomes.clay_as`). The generator's numbers are the kind `terrain`
(`content/core/data/terrain.yaml`, one record `core:default`, the registry `src/shared/content/terrain.gd`):
26 noises as `noise_<name>: [frequency, octaves]` (the settings still scale some: `size`, `biomes`, `landscape`),
the world settings' tables (`size_scale`, `water_share`, `mountains_from`, `rivers_from`, `lakes_from`,
`biome_scale`) and about 70 numbers of mountains, ranges and mesas, rivers and deltas, lakes, shores, climate and
ground. `LandBase._terrain` copies the record into the generator's fields of the same names when a generator is
made (so the old constants are fields now: `gen.rock_line`, not `WorldGen.ROCK_LINE`), `_spec_noise` makes the
noises. A mod changes them by a patch of `core:default`; the kind is not additive, so the patch holds only in the
worlds made with its bundle. Caves, grottos, sinkholes, volcanoes, the window's sizes and the noises' salts stay
constants of `land_base.gd`. `generation_test._test_terrain` pins the land core's numbers lay out (two worlds):
an edit that changes old worlds fails it.

**Limits.** Worlds of old seeds after a change of biomes are laid out differently (accepted, decision 146);
the settings `relief` and `climate` are stored in the world so that old worlds do not change. A biome's zone
(`zone` in the record) is only a label for the map and reports: which zone lies where is decided by the
record's warmth window. A column's moisture is never below 0.2 (`m` in `_cover_row`: the noise gives
0.4–1.0, nearness of water takes it down to 0.2), so windows drier than 0.2 are empty; the shares of biomes
on the world's map — by a script over `gen.lay_out` with a step (like `tools/map.gd`). With `climate` 1 the
mountain zone is relief biomes: the rocks of mountains in the warmth window of the biome `glacier` — a glacier
(snow on slopes, ice in walls, a mammoth's tusk in it now and then; what the tundras and the ice waste give:
[interaction/hands.md](interaction/hands.md) «Deposits»), open slopes up to `alpine_below` levels under the line of rocks without a
forest in the window `alpine` — an alpine meadow; a dry channel in a land under snow (an icy waste) — snow,
not sand. A relief record (`beach`, `swamp`…) with its own warmth or moisture window is its variant
(`Biomes.VARIANTS`, `Biomes.relief`): with `climate` 1 a shore and a swamp in this window take it (a tropical
shore, mangroves), an open sea — the sea's variant (a tropical sea; lakes and rivers stay the sea). A chunk
stores the biome of each column (`Chunk.biome`, `WorldData.biome_at`): `_fill_row` writes it from the layout,
it is saved and goes to the client with the chunk; a chunk saved earlier has it laid out again by a row per
step (`_biome_row`). Beside it the chunk keeps each column's frost (`Chunk.frost`, 0..255): how much of the
snow of the heights over `WorldData.SNOW_LINE` lies there by the column's warmth at the sea, none from the warmth
of a biome with `snowless_peaks` (a desert, `Biomes.SNOWLESS_FROM`) and up, thinning out over
`snowless_fade` of `terrain.yaml` (so the hills of a hot land, of whatever biome their height cools them into, stay bare);
`WorldData.peak_snow(y, x, z)` and the world shader (`biome_map`'s g) read it. By the biome the client paints the soil and water (the biome's `tints`), and plants with a list
`biomes` grow only there. The rules ask for the biome through `WorldGen.biome_of(x, z)`: from the chunk, and
without it — by the layout of one column (the same, generation_test checks it). Trees grow on grass and on
the soils from the biome's `trees_on` (`Biomes.tree_grounds`: palms on sand); a palm's crown is laid by its 3D looks
as any other tree's ([chunks/foliage-trees.md](chunks/foliage-trees.md)). A
chunk is made only by stages and in pieces: no generation of a whole chunk in a frame
(`tests/frame_test.gd`).

**Tests.** `tests/unit/world/tree_sizes_test.gd` (great trees and undergrowth), `tests/unit/world/generation_test.gd` (`generation`: independence from order; `mountains`, `caves`,
`cave_shape`, `grottos` (grottos and sinkholes: a roof, open to the sky, a body walks out, the same in any order), `relief`, `trees`, `bushes`, `custom_plants`), `tools/bench_gen.gd`, `tools/map.gd` (the map from
above), `tools/cave_map.gd` (the caves of a patch: from above and in slices from the side),
`tools/escape_map.gd` (the places of a patch a body falls into and cannot walk out of: a list of pits and a
picture; `cave_shape` checks a patch with it).

**In more detail.** `plan/design/landscape.md`, `plan/design/world.md`, `plan/design/trees.md`,
`plan/architecture/performance.md`; the decisions about relief in the journal `plan/decisions.md`.
