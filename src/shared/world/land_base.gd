extends RefCounted
## The land's layout, part 1 (see land_layout.gd): the world settings' tables and the
## constants, the fields, the noises made from the seed and the hashes.


const Mat := preload("res://src/shared/content/materials.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Terrain := preload("res://src/shared/content/terrain.gd")
const WorldOptions := preload("res://src/shared/world/world_options.gd")
const CHUNK := WorldData.CHUNK
## Columns around a chunk the terrain stage lays out too, so banks, caves and trees
## can look at their neighbours.
const MARGIN := 3
## A ravine (see _ravine): how deep it cuts and how far its floor reaches either way of
## its middle line, in cells.
var ravine_depth: int
var ravine_floor: float
## Levels a cell the ravine's terraced wall rises by (by the noise's distance, which
## may run ahead of the cells where the line bends: under one, so a terrace is never
## two levels high).
var ravine_terraces: float
const WINDOW := CHUNK + 2 * MARGIN
## Cells between the samples of the slow noises (continents, rivers, lakes), which are
## sampled exactly and interpolated with their slopes in between.
const LATTICE := 4
## The biome of a column is a byte index into Biomes.RECORDS (Biomes.NONE when no loaded
## biome fits): the relief decides the sea, beaches, bare rock, plateaus and swamps, the
## climate (warmth and moisture) the rest.
## Relief kinds of a column.
const PLAIN := 0
const MOUNTAIN := 1
const HIGHLAND := 2
## How far over the river noise's start a river must flow for an oasis to green by it
## (see _cover_row): fainter ones are dry beds or trickles.
var oasis_flow: float
const CLIFFS := 3
const SEA_FLOOR := 4
## Water of a column: none, the sea, a lake or a river (a canyon floor counts as river).
const DRY := 0
const OCEAN := 1
const LAKE := 2
const RIVER := 3
const CANYON := 4
## World settings, each a level from 0 (little) to 2 (much); 1 is the usual world.
## size: how large continents and islands are; water: the share of the ocean;
## mountains: how much of the land rises into mountains; rivers: how many rivers and
## lakes; biomes: how far one climate stretches; caves: how many caves there are under
## the ground, how many mouths open to them and how many are cut into mountain sides;
## relief: how mountains and plateaus are shaped, 0 domes and flat terraces, 1 ranges
## with gorges where it is cool and wet, mesas with canyons where it is hot and dry
## (see _ranges_and_mesas); climate: 0 warmth from one noise, so any climate can lie
## next to any other, 1 in zones (see zone_spread); cave_shape: 0 hollows of 3D noise
## with mouths as pits and slits, 1 halls joined by galleries with funnels for mouths
## (see WorldGen._halls), 2 the same and grottos with wide mouths at the foot of steep
## slopes (see GROTTO_GRID) and sinkholes in the plains (see SINKHOLE_GRID); landscape: 0 as before, 1 the stage 2 landscape: biomes
## big_biomes times wider, rivers longer, wider and deeper (see river_longer, river_widest); slopes:
## no longer counts (once 0 the blocky relief, 1 the curved slopes every world has now),
## kept only so the saves keep their folders (WorldStore.world_dir); shores: 0 as before,
## 1 shores level with the water:
## the low land by the coast lies at the sea's level for tens of cells (shore_low; the
## water's surface half a level under its top, where the surf washes over it, see
## WaterMesher.swash), the shallows off it are wider (shallows_wide) and a lake's shore
## rises a level every lake_shore_run cells; hillsides: 0 as before, 1 no column sticks
## out of a hillside a level over its two opposite neighbours (see _hillsides); edges: 0 as
## before, 1 two climate biomes meet in a band of patches, not on a line (see edge_fray); grounds: 0
## as before, 1 the ground follows the biome more (moss in woods, clay by fresh water, stone on steep
## mountainsides, see _cover_row); islands: 0 as before, 1 rare islands far out in the open sea (see
## ISLAND_GRID); banks: 0 as before, 1 rivers with shallows by low banks and gentle valleys (see
## bank_shallow); swamps: 0 as before (pools only where a swamp lies at the sea's level), 1 pools
## and mires on a swamp's level ground at any of its heights (see _swamp_pools); drylands: 0 as before,
## 1 the hottest and driest biomes are picked by windows the zoned climate reaches (Biomes dry_warmth)
## and a desert's water greens it by the desert's moisture away from water (see _cover_row); springs: 0
## as before, 1 rare springs of clean water in the woods and on wooded hillsides (see _springs); smooth: 0 as before,
## 1 no posts nor slits a column or two wide on the cliffs (see _cliffs), wider buttes, and clay in the sand in
## long patches with broken edges (see _clay_at); pools: 0 as before, 1 the water of a hot spring's pool is level: where
## its ground goes up a level the pool ends at a bank (see _swamp_pools); nets: 0 as before (rivers apart, along the zero lines of
## a noise), 1 a net of rivers with tributaries, arms, oxbows and deltas (see RiverNet); start: not a
## level but the number of the biome the world's host chose to start in (Biomes.start_number), looked for by
## StartFinder, 0 for the meadow near the middle as before (WorldGen.seek_spawn): the land is the same whatever
## it is. Here caves
## is 1, relief, climate, cave_shape, landscape, slopes, shores, hillsides, edges, grounds, islands,
## banks, swamps, drylands, springs, smooth, pools, nets and start 0, what worlds
## made before those settings have;
## «Новый мир» makes caves 0, start as chosen, the others 1.
const DEFAULT_SETTINGS := WorldOptions.DEFAULT_SETTINGS
const SETTING_KEYS := WorldOptions.SETTING_KEYS
var size_scale: Array
var water_share: Array
## Where the mountain noise starts and ends raising mountains.
var mountains_from: Array
var rivers_from: Array
var lakes_from: Array
var biome_scale: Array
## Climate 1: the warmth of a column is mostly that of its zone, a noise this many times
## slower than the old warmth's, and the old warmth noise only stirs it by zone_spread,
## so the biomes of one zone (the tundra by the taiga, the steppe by the desert) lie
## side by side in patches and the zones follow one another, the cold far from the hot.
var zone_slower: float
var zone_spread: float
## Landscape 1: how many times slower the climate's noises (warmth, moisture, zones)
## run, so a biome takes minutes to walk across.
var big_biomes: float
## Further octaves of those noises, and their field bent by up to warp cells (a
## noise warp_freq fast), so the edges of a biome still wind.
var big_biomes_octaves: int
var warp: float
var warp_freq: float
## Caves by the caves setting: the 3D noise level above which the ground is hollow
## (under a cave mouth and elsewhere; about 4%, 7.5% and 11% of the ground away from
## mouths), the level of the mouths noise above which a cave mouth opens, and the
## share of TUNNEL_GRID squares with a cave cut into a mountain side.
const CAVE_FROM := [0.5, 0.42, 0.36]
const MOUTH_CAVE_FROM := [0.36, 0.3, 0.24]
const MOUTH_FROM := [0.65, 0.55, 0.45]
const TUNNEL_CHANCE := [0.15, 0.45, 0.75]
## Column flags while laying out: the top keeps a sheer wall; a cave mouth is here
## (see _entrances), with bigger caves under it.
const SHEER_TOP := 1
const ENTRANCE := 2
## The water of the column is a bog's (WorldData.BOG), or a swamp's (WorldData.SWAMP).
const MIRE := 4
const MARSH := 8
## The column is on the wooded slope of a mountain: trees grow whatever its biome says.
const WOODS := 16
## The column's walls are banded (a mesa, see _fill_row).
const STRATA := 32
## The column is in a gallery cut into a mountain's side (see _tunnels).
const GALLERY := 64
## Swamps 1: the column of a swamp above the sea's level would hold a pool or a mire (MARSH
## or MIRE with it), if the ground round it lies at its level (see _swamp_pools).
const POOL_SPOT := 128
## Cave shape 1: the hall noise's level by the caves setting above which a hall lies,
## and how near the zero line of the gallery noise a gallery runs.
const HALL_FROM := [0.42, 0.3, 0.18]
const GALLERY_WIDTH := 0.05
## Cave shape 1: the halls' middle level under the sea, how far it wanders, how much
## higher a hall's dome rises than its rim, and how much lower the second tier lies.
const HALL_MID := 4.0
const HALL_WANDER := 6.0
const HALL_RISE := 4.5
const TIER_GAP := 11.0
## Cave shape 1: how much lower a hall's floor lies than its middle level for each
## cell its dome rises: small, so the floor never steps down two levels at once where
## the dome rises fast at the rim.
const HALL_DIP := 0.25
## How far round a hollow _fill_pits looks for a way out of it, in columns (up to MARGIN).
const PIT_REACH := 3
## With smooth 1: how many levels a post or a slit narrower than three columns must stand or lie off
## the ground round it to go, where that ground slopes (see _cliffs).
const CLIFF_STEP := 2
## With smooth 1: how far a canyon's floor through mesas reaches either way of its middle line at least,
## in cells, up to how many canyon_step of the noise that is looked for, and how much slower the
## noise of the buttes runs than the crags'.
const CANYON_HALF := 2.2
const CANYON_LOOK := 4.0
const BUTTE_STRETCH := 0.4
## A butte thins out over the last BUTTE_EDGE of the plateau noise before the edges of the band it may
## stand in, by BUTTE_THIN times what it lacks, so the band's edge never cuts a post out of it.
const BUTTE_EDGE := 0.05
const BUTTE_THIN := 4.0
## With smooth 1: the clay in the sand (see _clay_at) lies where a noise of its own, slower along than
## across (CLAY_ALONG, CLAY_ACROSS), is over CLAY_FROM on a shore, over CLAY_MESA on a mesa; patches go along
## the shore up to CLAY_SHORE cells from it, all one way by twice that. Round their edges they break up
## by a faster noise (CLAY_FINE), CLAY_FRAY of it.
const CLAY_SHORE := 30.0
const CLAY_ALONG := 0.017
const CLAY_ACROSS := 0.05
const CLAY_FROM := 0.38
const CLAY_MESA := 0.05
const CLAY_FINE := 0.17
const CLAY_FRAY := 0.5
## With the setting edges 1, the warmth and the moisture a climate biome is picked by are stirred by a
## noise (`noise_edge` of terrain.yaml) by up to this much either way (_cover_row), so where two biomes meet their
## trees, grass and ground run into each other in patches over a band, not stop on a line.
var edge_fray: float
## With the setting grounds 1: a climate biome's grass within clay_reach cells of a lake or a river
## that carries water (and up to clay_fray more, by chance) is clay where the soil noise is over
## clay_soil; a wooded mountainside steeper than the steep noise's steep_stone shows scree, its
## steepest (steep_rock) stone.
var clay_reach: float
var clay_fray: float
var clay_soil: float
var steep_stone: float
var steep_rock: float
## How many times _hillsides goes over a window lowering the columns that stick out.
const HILLSIDE_ROUNDS := 4
## A cave mouth opens sideways where its ground drops by WALL cells or more within
## three columns: a gallery ADIT cells high is cut in at the foot of the wall. On
## level ground it is a pit instead, up to PIT_DEPTH cells deep in its middle.
const WALL := 5
const ADIT := 4
const PIT_DEPTH := 12
## Cells of level sand along a flat coast (see _relief).
var flat_beach: float
## Shores 1: the low land by the coast lies shore_low levels lower, down to the sea's
## level, fading out between shore_fade_from and shore_fade_to cells inland, so the land
## that rose a level every ten cells or so from the water lies level with it for tens of
## cells; and off it the sea floor stays a level under the surface (water half a level
## deep) for shallows_wide cells before it deepens.
var shore_low: float
var shore_fade_from: float
var shore_fade_to: float
var shallows_wide: float
## Shores 1: a lake's shore rises a level every this many cells (else every cell).
var lake_shore_run: float
## Rivers widen towards the sea or a lake over this many cells, so they are brooks
## at their sources and broad at their mouths.
var river_mouth: float
## Landscape 1: the river noises run river_longer times slower, so rivers are fewer,
## straighter and longer; a river is from 1 to river_widest times wider by the land's
## moisture (narrow through deserts and tundra, wide through forests, swamps and the
## jungle: from river_dry to river_wet of the climate's moisture), widens over
## river_mouth_wide cells before its mouth, and its bed sinks a level for every
## river_sink cells in from its bank, to river_deep levels.
var river_longer: float
var river_widest: float
var river_dry: float
var river_wet: float
var river_mouth_wide: float
var river_sink: float
var river_deep: int
## Banks 1: a river's water stays a level deep (wading, or a swimmer's depth at the sea's
## level) for bank_shallow cells in from its bank before its bed sinks, the bank beside it
## lies at the water's level, and its valley rises a level every bank_run columns, so a
## player walks down to the water and into it instead of stepping off a ledge.
var bank_shallow: float
var bank_run: float
## Landscape 1: the lake noise runs this many times slower (fewer, bigger lakes), and
## the land dries away from water wet_fade_wide a step of 16 cells instead of 0.04, so
## the biomes round every lake and river are not rings of their own.
var lakes_wider: float
var wet_fade_wide: float
## Mountains: the smooth rise of the highest of them over the land around, and their
## ridges on top of it (see _relief); above rock_line levels over the sea their slopes
## are bare scree with sheer stone outcrops, and above WorldData.SNOW_LINE snow lies on
## them all year. Between the foot and the rock a mountain is wooded here and there.
var mount_rise: float
var ridge_rise: float
var rock_line: int
var mount_woods: int
## With climate 1 the slopes this many levels under a mountain's rock line that no
## woods cover are the alpine biome's (Biomes.ALPINE), when its warmth window holds them.
var alpine_below: int
## The snow of the high mountains thins out from the warmth of the snowless heights
## (Biomes.SNOWLESS_FROM, a desert's) over this much warmth more, so it has no edge on
## the land (the climate changes over hundreds of cells); a desert's own heights are
## warmer still (it is the desert's warmth at their height, cooled by the levels).
var snowless_fade: float
## Relief 1 (see _ranges_and_mesas). Ranges: the rise of their feet and of their
## highest crests, the crags on the crests and the low ranges where plateaus were;
## gorges with a floor gorge_floor cells either way of the gorge noise's zero line
## (looked for within gorge_reach hundredths of it); tors where the crag noise
## is above tor_from. Mesas: from mesa_from over the plateau noise, tops mesa_levels
## levels over the land at the coast; canyon walls a tier lower every canyon_step
## hundredths of the gorge noise; buttes where the crag noise is above butte_from.
## The land is dry (mesas) where the warmth byte is over dry_warm and the moisture byte
## under dry_wet, blending over dry_blend either way.
var range_foot: float
var range_rise: float
var crag_rise: float
var low_range_rise: float
var gorge_floor: float
var gorge_terraces: float
var gorge_fade: float
var gorge_reach: float
var tor_from: float
var mesa_from: float
var mesa_levels: Array
## A hollow among mesas (see _mesas) is looked for where the plateau is under
## mesa_hollow_from from them: whether every way a higher tier stands within mesa_hollow cells.
var mesa_hollow_from: float
var mesa_hollow: int
var canyon_step: float
var butte_from: float
var dry_warm: float
var dry_wet: float
var dry_blend: float
## What _ranges_and_mesas lays on a column: the floor of a gorge, of a canyon, a mesa
## (banded walls) or a tor.
const GORGE := 1
const CANYON_FLOOR := 2
const MESA := 3
const TOR := 4
## Cuts of volcanic land (any relief, landscape 1): the slope of a cone and its crater.
const CONE := 5
const CRATER := 6
## What lay.falls says of a column a ravine cuts (smooth 1 only, so _cliffs leaves it open), beside 1 and 2 of a
## river's rapids and falls: not a cut, which starts, springs and treasures keep away from.
const RAVINE := 3
## Rivers in the mountains run higher, climbing a fraction river_climb of the
## mountain's rise in steps (see _river_level): FALL_STEP levels apart, each a rapid of
## one level and then a waterfall of the rest. Boulders stand in the channel where it
## drops a level, a share rapid_boulders of its cells.
var river_climb: float
const FALL_STEP := 4
var rapid_at: float
var rapid_boulders: float
## Within delta_reach cells of the coast a river splits into a delta: two arms that part
## from the main channel up to delta_spread cells to each side at the coast, and two
## more that part from those nearer the sea, with low sandy islands between.
var delta_reach: float
var delta_spread: float
## How steep the river noise must be per cell for the arms of a delta.
var delta_slope: float
## Rare caves in the side of a mountain: in a square of TUNNEL_GRID cells, now and then
## (TUNNEL_CHANCE by the caves setting), a gallery TUNNEL_LEN cells long is cut uphill
## into a slope, ending in a chamber over bigger caves (see _tunnels).
const TUNNEL_GRID := 48
const TUNNEL_LEN := 26
## Cave shape 1: the way into the caves is a descent (see _cut_descents), a gallery
## DESCENT_WIDTH cells wide and DESCENT_HEAD tall that goes down DESCENT_SLOPE levels a
## cell from the ground (or from the end of a gallery cut into a mountain's side; behind
## its start it rises on until it comes out of the ground) to
## the floor of the halls and runs on there DESCENT_FLAT cells; DESCENT_DEEP of them go
## on down to the lower tier. In a hall it passes, rubble slopes from it to the floor
## a level a cell, up to DESCENT_PILE cells to the side. Whoever goes in walks back up it, whatever they fell
## into on the way. In a square of DESCENT_GRID cells there is one by DESCENT_CHANCE
## (the caves setting).
const DESCENT_GRID := 64
const DESCENT_CHANCE := [0.3, 0.55, 0.8]
const DESCENT_SLOPE := 0.75
const DESCENT_WIDTH := 3.0
const DESCENT_HEAD := 4
const DESCENT_FLAT := 6.0
const DESCENT_DEEP := 0.35
const DESCENT_PILE := 14
## Cave shape 2: grottos, big halls at the foot of a steep slope that open to the side
## through a wide mouth. In a square of GROTTO_GRID cells there is one by GROTTO_CHANCE
## (the caves setting), where the ground rises GROTTO_CLIMB levels or more within
## GROTTO_REACH cells of a dry foot. Its mouth is GROTTO_MOUTH cells across and up to
## GROTTO_ARCH tall; behind it a hall GROTTO_LONG cells deep and GROTTO_WIDE across
## (give or take GROTTO_WOBBLE of them) with a vault up to GROTTO_HEAD over its floor,
## GROTTO_ROOF cells of ground kept over it (thinner, the vault opens to the sky), its floor
## sinking GROTTO_SINK levels from the mouth. From its
## back a descent goes on down to the halls (see _cut_descents).
const GROTTO_GRID := 160
const GROTTO_CHANCE := [0.45, 0.7, 0.9]
const GROTTO_CLIMB := 14
const GROTTO_REACH := 24
const GROTTO_MOUTH := 12.0
const GROTTO_ARCH := 7.0
const GROTTO_LONG := 34.0
const GROTTO_WIDE := 30.0
const GROTTO_WOBBLE := 0.18
const GROTTO_HEAD := 11.0
const GROTTO_ROOF := 3
## Cave shape 2: sinkholes, where the roof of a hall under the plains fell in. In a square
## of SINKHOLE_GRID cells there is one by SINKHOLE_CHANCE (the caves setting), on dry level
## ground of the plains or highlands SINKHOLE_DEEP levels or more over the halls' floor (SINKHOLE_FLOOR
## under the sea): a hole SINKHOLE_HOLE cells across to the sky over a hall SINKHOLE_HALL
## across (give or take GROTTO_WOBBLE of both) with a domed vault and the fallen roof heaped
## under the hole; a cone of scree runs down from one side of the rim (see _sinkholes).
const SINKHOLE_GRID := 160
const SINKHOLE_CHANCE := [0.35, 0.55, 0.75]
const SINKHOLE_HOLE := 15.0
const SINKHOLE_HALL := 36.0
const SINKHOLE_FLOOR := 8
const SINKHOLE_DEEP := 9
## How many levels a grotto's floor sinks from its mouth into the hall.
const GROTTO_SINK := 8
## How far a grotto's floor runs level from the foot of the slope before it sinks.
const GROTTO_LEVEL := 8.0
## Columns over which the ground beside water above its land falls back to it (see
## _banks); no more than MARGIN, or windows would raise their edges differently.
const BANK_SLOPE := 3
## A lake keeps this many cells (by the coast distance) from the sea: between them lies
## a strip of low shore, so a lake never opens into the shallows deeper than they are.
var lake_shore: float
## A swamp's pools and mires keep this many cells (by the distance to water, `near` in
## _cover_row) from the water a beach lies along: the beach (32 cells) lies at the
## sea's level and a pool a level over it, so a pool reaching the beach was held by a
## one-column bank of sand, a rim along the swamp. Kept back, the swamp's own wet ground
## rises from the beach in a slope.
var pool_shore: float
## Volcanic land (landscape 1, biome where: volcanic, see _volcanic): how slow its region
## noise is, the side of the grid squares that may each hold one cone, how much further
## inside the region a cone's middle must lie, how the cone's slope curves (a power of
## the distance from its rim), by how much its outline wobbles (a share of its reach),
## how deep its crater sinks under the rim and how near the coast a cone shrinks away.
const VOLCANO_FREQ := 0.0003
## Far islands (islands 1, see _island_at): each square of ISLAND_GRID cells holds a group of
## one to ISLAND_MOST at most, with the chance ISLAND_CHANCE, where its middle lies ISLAND_OFFSHORE
## cells or more out to sea (ISLAND_RINGS rings of the continent noise round its middle), the islands of a group up to ISLAND_SPREAD cells from it and
## ISLAND_GROUP_SIZE times as big as one alone; an island reaches ISLAND_REACH cells from its
## middle (its outline wobbling by ISLAND_WOBBLE of that, ISLAND_STRETCH times longer than wide
## at most), and its land rises ISLAND_STEEP times as fast from its shore as a coast's; its sea
## floor rises towards it from ISLAND_FADE cells out.
const ISLAND_GRID := 640
const ISLAND_CHANCE := 0.25
const ISLAND_MOST := 3
const ISLAND_OFFSHORE := 150.0
const ISLAND_RINGS := 8
const ISLAND_SPREAD := 75.0
const ISLAND_GROUP_SIZE := 0.85
const ISLAND_REACH := [16.0, 34.0]
const ISLAND_WOBBLE := 0.3
const ISLAND_STRETCH := 1.7
const ISLAND_STEEP := 3.0
const ISLAND_FADE := 40.0
## What lay.island says of a column: none, the reef round an island (out to ISLAND_REEF cells
## from its shore, where the sea is ISLAND_REEF_DEEP levels deep at most and the climate's warmth
## ISLAND_REEF_WARM or more, its rubble (role coral, where the corals stand) in patches where the soil noise is over ISLAND_CORAL), or its
## land, ISLE_LAND plus how far in from the shore in hundredths of the way to its middle. The land
## rises ISLAND_RISE levels over the coast's, all of it by 40% of the way in; in from ISLAND_ROCK of
## the way a knoll of rock rises a level more each ISLAND_ROCK_STEP, its ore ISLAND_ORE_EASE more
## often than in other rock, its ores by `island_veins`.
const ISLE_NONE := 0
const ISLE_REEF := 1
const ISLE_LAND := 2
const ISLAND_RISE := 4.0
const ISLAND_REEF := 14.0
const ISLAND_REEF_DEEP := 6
## How deep under the water a reef's corals stand.
const ISLAND_REEF_TOP := 2
const ISLAND_REEF_WARM := 0.5
const ISLAND_CORAL := -0.15
const ISLAND_ROCK := 0.6
## lay.island of the rock (see ISLAND_ROCK).
const ISLE_ROCK := ISLE_LAND + int(ISLAND_ROCK * 100.0)
const ISLAND_ROCK_STEP := 0.15
## How much the way in to the rock wobbles (a share of the way, by the shape noise).
const ISLAND_ROCK_WOBBLE := 0.18
const ISLAND_ORE_EASE := 18
const CONE_GRID := 128
const CONE_INSIDE := 0.06
const CONE_POWER := 1.3
const CONE_WOBBLE := 0.12
const CRATER_DEPTH := 3
const CONE_COAST := 40.0
## No volcanic land within VOLCANO_CALM cells of the world's middle, where the start is
## looked for (a world begins in ordinary land), fading in over VOLCANO_FADE cells more:
## the region noise must be up to CALM_RISE higher there.
const VOLCANO_CALM := 1200.0
const VOLCANO_FADE := 500.0
const CALM_RISE := 0.6

var world_seed: int
var settings: Dictionary
## The materials the generator lays by their roles (see Mat.ROLES): dirt or stone
## where no loaded mod gives one.
var beach: int
var bank: int
var scree: int
var snow: int
var peat: int
var salt: int
var ice: int
## The grounds a biome lays by the names of its `top` and `clay_as` (see Biomes.top).
var grounds := {}
var ore: int
var size_y: int
var sea: int
## The continent noise's value at the coast: below it is the ocean.
var coast_level := 0.0
## The caves cut into mountains' sides by grid square (see _tunnel), as they are
## worked out.
var tunnels := {}
## The column _layout_row lays out (the relief's gorges ask for it).
var _col := Vector2i.ZERO
## The descents into the caves by grid square (see _descent), as they are worked out.
var descents := {}
## The grottos by grid square (see _grotto), as they are worked out.
var grottos := {}
## The sinkholes by grid square (see _sinkhole), as they are worked out.
var sinkholes := {}
## The tiers of the mesas every second column (see _mesa_tier_at), at most MESA_TIERS_KEPT of them: all are forgotten
## then. A chunk asks for those round it only, and 20 000 serve the land round a player as well as the 200 000 kept
## before did (the same land, 5 % more of them worked out), in 1.7 MB of memory in place of 16.
var mesa_tiers := {}
const MESA_TIERS_KEPT := 20000
var n_hills: FastNoiseLite
var n_ridges: FastNoiseLite
var n_mount: FastNoiseLite
var n_shape: FastNoiseLite
var n_cliff: FastNoiseLite
var n_plateau: FastNoiseLite
var n_steep: FastNoiseLite
var n_soil: FastNoiseLite
## The clay in the sand (smooth 1, see _clay_at), read a column at a time.
var n_clay: FastNoiseLite
var n_forest: FastNoiseLite
var n_gully: FastNoiseLite
var n_mouths: FastNoiseLite
var n_pools: FastNoiseLite
var n_temp: FastNoiseLite
var n_moist: FastNoiseLite
var n_swamp: FastNoiseLite
var n_flow: FastNoiseLite
var n_dunes: FastNoiseLite
var n_roll: FastNoiseLite
var n_peak: FastNoiseLite
var n_caves: FastNoiseLite
## Cave shape 1: the halls of two tiers (n_hall, n_hall2), their middle level (n_mid)
## and the galleries along the zero lines of n_gallery (see WorldGen._halls).
var n_hall: FastNoiseLite
var n_hall2: FastNoiseLite
var n_mid: FastNoiseLite
var n_gallery: FastNoiseLite
## Relief 1 only (see _ranges_and_mesas): the crests of the ranges (along the zero
## lines of n_range), the lines of gorges and canyons, crags, tors and buttes.
var n_range: FastNoiseLite
var n_gorge: FastNoiseLite
var n_crag: FastNoiseLite
var n_ores: FastNoiseLite
## Climate 1 only: the zones' warmth, and where it lies in window_noises (-1 without).
var n_zone: FastNoiseLite
var zone_grid := -1
## Landscape 1 only: the region noise of volcanic land, and where it lies in
## window_noises (-1 without).
var n_volcano: FastNoiseLite
var volcano_grid := -1
## The noise that frays the edges of the climate biomes (edge_fray) and its grid in a window, -1 without it.
var n_edge: FastNoiseLite
var edge_grid := -1
## The cones of volcanic land by grid square (see _cone_at): [x, z, rise, reach,
## crater share], or [] for a square without one.
var cones := {}
## The far islands by grid square (see _find_islands), [] for a square without them.
var islands := {}
## Nets 1: the net of rivers (RiverNet), null without; the flow a stream shows at, by the setting rivers; the least half
## width a river is laid out with (0; a map that looks at every few columns sets it for its own look); and over how many
## cells from the coast a river's channel ends in the sea's floor.
var net
var net_source: Array
var net_least := 0.0
const MOUTH_CHANNEL := 40.0
## How far out on a volcano's cone (a share of its reach) a river of the net may still cut its foot.
const CONE_RIVERS := 0.7
const RiverNet := preload("res://src/shared/world/river_net.gd")
## The slow noises sampled on the lattice: continents, rivers (along its zero lines)
## and lakes (over its high spots).
var n_land: FastNoiseLite
var n_river: FastNoiseLite
var n_lake: FastNoiseLite
## The 2D noises sampled for a window, in the order _layout_row reads them.
var window_noises: Array
## The terrain's noises by name: [frequency, octaves] (see _terrain).
var noise_specs := {}


# --- Noises ----------------------------------------------------------------------


## Copies the loaded terrain numbers (Terrain.TERRAIN, content/core/data/terrain.yaml as the
## mods patch it) into the fields of the same names, once, before the noises are made: the
## world keeps them while a hot reload changes the records.
func _terrain() -> void:
	var t: Dictionary = Terrain.TERRAIN
	for key: String in t:
		if key.begins_with("noise_"):
			noise_specs[key.substr(6)] = t[key]
		elif key != "id" and key != "title" and key in self:
			set(key, t[key].duplicate() if t[key] is Array else t[key])


func _noises() -> void:
	var size: float = size_scale[settings.size]
	var biomes: float = biome_scale[settings.biomes]
	var wide: bool = settings.get("landscape", 0) >= 1
	if wide:
		biomes *= big_biomes
	n_hills = _spec_noise(0, "hills")
	n_ridges = _spec_noise(1, "ridges")
	n_mount = _spec_noise(2, "mount", sqrt(size))
	n_shape = _spec_noise(3, "shape")
	n_cliff = _spec_noise(4, "cliff")
	n_plateau = _spec_noise(5, "plateau")
	n_steep = _spec_noise(6, "steep")
	n_soil = _spec_noise(7, "soil")
	n_forest = _spec_noise(8, "forest")
	n_gully = _spec_noise(9, "gully")
	n_mouths = _noise(10, 0.02, 1)
	n_pools = _spec_noise(11, "pools")
	# Wider climates keep the old wobble at their edges in further octaves.
	var fray := big_biomes_octaves if wide else 0
	n_temp = _spec_noise(12, "temp", biomes, fray)
	n_moist = _spec_noise(13, "moist", biomes, fray)
	if wide:
		_warp(n_temp)
		_warp(n_moist)
	n_swamp = _spec_noise(17, "swamp")
	var longer := river_longer if wide else 1.0
	n_flow = _spec_noise(18, "flow", longer)
	n_dunes = _spec_noise(19, "dunes")
	n_roll = _spec_noise(23, "roll")
	n_peak = _spec_noise(24, "peak")
	n_caves = _noise(14, 0.03, 2)
	n_hall = _noise(30, 0.014, 2)
	n_hall2 = _noise(31, 0.017, 2)
	n_mid = _noise(32, 0.008, 1)
	n_gallery = _noise(33, 0.009, 1)
	n_ores = _noise(15, 0.075, 1)
	n_land = _spec_noise(20, "land", size)
	n_river = _spec_noise(21, "river", longer)
	n_lake = _spec_noise(22, "lake", lakes_wider if wide else 1.0)
	n_range = _spec_noise(25, "range")
	n_gorge = _spec_noise(26, "gorge")
	n_crag = _spec_noise(27, "crag")
	n_clay = _noise(36, 1.0, 1)
	window_noises = [n_hills, n_ridges, n_mount, n_shape, n_cliff, n_plateau, n_steep, n_soil,
		n_forest, n_gully, n_mouths, n_pools, n_temp, n_moist, n_swamp, n_flow, n_dunes, n_roll, n_peak]
	if settings.relief >= 1:
		window_noises.append_array([n_range, n_gorge, n_crag])
	zone_grid = -1
	if settings.get("climate", 0) >= 1:
		n_zone = _spec_noise(28, "zone", biomes, fray, zone_slower)
		if wide:
			_warp(n_zone)
		zone_grid = window_noises.size()
		window_noises.append(n_zone)
	edge_grid = -1
	if settings.get("edges", 0) >= 1:
		n_edge = _spec_noise(35, "edge")
		edge_grid = window_noises.size()
		window_noises.append(n_edge)
	net = RiverNet.new(self) if settings.get("nets", 0) >= 1 else null
	volcano_grid = -1
	if wide:
		n_volcano = _noise(34, VOLCANO_FREQ, 2)
		_warp(n_volcano)
		volcano_grid = window_noises.size()
		window_noises.append(n_volcano)


## The noise `name` of the terrain (noise_<name>: [frequency, octaves]), its frequency
## divided by `slower` and then by `slower2` (in that order, as the numbers were written),
## with `more` octaves.
func _spec_noise(salt: int, name: String, slower := 1.0, more := 0, slower2 := 1.0) -> FastNoiseLite:
	var spec: Array = noise_specs[name]
	var freq: float = spec[0]
	if slower != 1.0:
		freq /= slower
	if slower2 != 1.0:
		freq /= slower2
	return _noise(salt, freq, int(spec[1]) + more)


func _noise(salt: int, freq: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = world_seed + salt
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = octaves
	return n


## The continent noise's value below which lies the ocean, so that about the share of
## the world the water setting asks for is sea.
func _coast_level() -> float:
	var values := PackedFloat32Array()
	n_land.offset = Vector3.ZERO
	var spread := 0.5 / n_land.frequency
	for i in 32:
		for j in 32:
			values.append(n_land.get_noise_2d((i - 16) * spread * 0.37, (j - 16) * spread * 0.41))
	values.sort()
	return values[int(values.size() * water_share[settings.water])]


## Bends the field of noise `n` by warp cells, so the edges of what it lays out wind
## (landscape 1's climates: lines of a slow noise run straight for hundreds of cells).
func _warp(n: FastNoiseLite) -> void:
	n.domain_warp_enabled = true
	n.domain_warp_type = FastNoiseLite.DOMAIN_WARP_SIMPLEX
	n.domain_warp_amplitude = warp
	n.domain_warp_frequency = warp_freq
	n.domain_warp_fractal_type = FastNoiseLite.DOMAIN_WARP_FRACTAL_PROGRESSIVE
	n.domain_warp_fractal_octaves = 3


## Byte value of a noise level, as the sampled grids hold them (0..255 for -1..1).
static func _byte(v: float) -> int:
	return int((v * 0.5 + 0.5) * 255.0)


## A hash of a column, 0..2^24, different for each `salt` and world.
func _hash(x: int, z: int, salt: int) -> int:
	var h := (x * 374761393 + z * 668265263 + (world_seed + salt) * 1442695041) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	return (h ^ (h >> 16)) & 0xFFFFFF


func _chance(x: int, z: int, salt: int) -> float:
	return _hash(x, z, salt) / float(1 << 24)
