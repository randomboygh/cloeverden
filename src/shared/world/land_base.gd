extends RefCounted
## The land's layout, part 1 (see land_layout.gd): the world settings' tables and the
## constants, the fields, the noises made from the seed and the hashes.


const Mat := preload("res://src/shared/content/materials.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const CHUNK := WorldData.CHUNK
## Columns around a chunk the terrain stage lays out too, so banks, caves and trees
## can look at their neighbours.
const MARGIN := 3
## A ravine (see _ravine): how deep it cuts and how far its floor reaches either way of
## its middle line, in cells.
const RAVINE_DEPTH := 6
const RAVINE_FLOOR := 1.5
## Levels a cell the ravine's terraced wall rises by (by the noise's distance, which
## may run ahead of the cells where the line bends: under one, so a terrace is never
## two levels high).
const RAVINE_TERRACES := 0.7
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
const OASIS_FLOW := 0.25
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
## next to any other, 1 in zones (see ZONE_SPREAD); cave_shape: 0 hollows of 3D noise
## with mouths as pits and slits, 1 halls joined by galleries with funnels for mouths
## (see WorldGen._halls), 2 the same and grottos with wide mouths at the foot of steep
## slopes (see GROTTO_GRID) and sinkholes in the plains (see SINKHOLE_GRID); landscape: 0 as before, 1 the stage 2 landscape: biomes
## BIG_BIOMES times wider, rivers longer, wider and deeper (see RIVER_*_WIDE); slopes:
## no longer counts (once 0 the blocky relief, 1 the curved slopes every world has now),
## kept only so the saves keep their folders (WorldStore.world_dir); shores: 0 as before,
## 1 shores level with the water:
## the low land by the coast lies at the sea's level for tens of cells (SHORE_LOW; the
## water's surface half a level under its top, where the surf washes over it, see
## WaterMesher.swash), the shallows off it are wider (SHALLOWS_WIDE) and a lake's shore
## rises a level every LAKE_SHORE_RUN cells; hillsides: 0 as before, 1 no column sticks
## out of a hillside a level over its two opposite neighbours (see _hillsides); edges: 0 as
## before, 1 two climate biomes meet in a band of patches, not on a line (see EDGE_FRAY); grounds: 0
## as before, 1 the ground follows the biome more (moss in woods, clay by fresh water, stone on steep
## mountainsides, see _cover_row); boulders: 0 as before, 1 boulders of stone lie about the land (see
## _boulders). Here caves is 1, relief, climate, cave_shape, landscape, slopes,
## shores, hillsides, edges, grounds and boulders 0, what worlds
## made before those settings have;
## «Новый мир» makes caves 0, the others 1.
const DEFAULT_SETTINGS := {"size": 1, "water": 1, "mountains": 1, "rivers": 1, "biomes": 1, "caves": 1, "relief": 0,
	"climate": 0, "cave_shape": 0, "landscape": 0, "slopes": 0, "shores": 0,
	"hillsides": 0, "edges": 0, "grounds": 0, "boulders": 0}
## Every world setting, in the order the saves and the menus list them.
const SETTING_KEYS := ["size", "water", "mountains", "rivers", "biomes", "caves", "relief", "climate", "cave_shape",
	"landscape", "slopes", "shores", "hillsides", "edges", "grounds", "boulders"]
const SIZE_SCALE := [0.4, 1.0, 2.2]
const WATER_SHARE := [0.25, 0.4, 0.58]
## Where the mountain noise starts and ends raising mountains.
const MOUNTAIN_FROM := [0.5, 0.3, 0.12]
const RIVER_FROM := [0.1, -0.1, -0.3]
const LAKE_FROM := [0.66, 0.55, 0.45]
const BIOME_SCALE := [0.5, 1.0, 2.0]
## Climate 1: the warmth of a column is mostly that of its zone, a noise this many times
## slower than the old warmth's, and the old warmth noise only stirs it by ZONE_SPREAD,
## so the biomes of one zone (the tundra by the taiga, the steppe by the desert) lie
## side by side in patches and the zones follow one another, the cold far from the hot.
const ZONE_SLOWER := 2.5
const ZONE_SPREAD := 0.18
## Landscape 1: how many times slower the climate's noises (warmth, moisture, zones)
## run, so a biome takes minutes to walk across.
const BIG_BIOMES := 4.0
## Further octaves of those noises, and their field bent by up to WARP cells (a
## noise WARP_FREQ fast), so the edges of a biome still wind.
const BIG_BIOMES_OCTAVES := 2
const WARP := 220.0
const WARP_FREQ := 0.004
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
## With the setting edges 1, the warmth and the moisture a climate biome is picked by are stirred by a
## noise EDGE_FREQ fast by up to this much either way (_cover_row), so where two biomes meet their
## trees, grass and ground run into each other in patches over a band, not stop on a line.
const EDGE_FRAY := 0.006
const EDGE_FREQ := 0.04
## With the setting grounds 1: a climate biome's grass within CLAY_REACH cells of a lake or a river
## that carries water (and up to CLAY_FRAY more, by chance) is clay where the soil noise is over
## CLAY_SOIL; a wooded mountainside steeper than the steep noise's STEEP_STONE shows scree, its
## steepest (STEEP_ROCK) stone.
const CLAY_REACH := 2.0
const CLAY_FRAY := 3.0
const CLAY_SOIL := 0.1
const STEEP_STONE := 0.15
const STEEP_ROCK := 0.4
## With the setting boulders 1: one boulder may lie in each BOULDER_GRID square of columns, with
## its biome's `boulders` chance, at a place BOULDER_EDGE or more columns inside the square; its
## size (BOULDER_SIZES: the radius in columns and the height in cells at its middle) by chance, no
## boulder on water, sheer ground, a cave mouth or ground a level off the place's.
const BOULDER_GRID := 9
const BOULDER_EDGE := 2
const BOULDER_SIZES := [[0.8, 1], [1.4, 1], [1.9, 2], [2.6, 2]]
## How many times _hillsides goes over a window lowering the columns that stick out.
const HILLSIDE_ROUNDS := 4
## A cave mouth opens sideways where its ground drops by WALL cells or more within
## three columns: a gallery ADIT cells high is cut in at the foot of the wall. On
## level ground it is a pit instead, up to PIT_DEPTH cells deep in its middle.
const WALL := 5
const ADIT := 4
const PIT_DEPTH := 12
## Cells of level sand along a flat coast (see _relief).
const FLAT_BEACH := 28.0
## Shores 1: the low land by the coast lies SHORE_LOW levels lower, down to the sea's
## level, fading out between SHORE_FADE_FROM and SHORE_FADE_TO cells inland, so the land
## that rose a level every ten cells or so from the water lies level with it for tens of
## cells; and off it the sea floor stays a level under the surface (water half a level
## deep) for SHALLOWS_WIDE cells before it deepens.
const SHORE_LOW := 1.5
const SHORE_FADE_FROM := 70.0
const SHORE_FADE_TO := 140.0
const SHALLOWS_WIDE := 14.0
## Shores 1: a lake's shore rises a level every this many cells (else every cell).
const LAKE_SHORE_RUN := 4.0
## Rivers widen towards the sea or a lake over this many cells, so they are brooks
## at their sources and broad at their mouths.
const MOUTH_REACH := 400.0
## Landscape 1: the river noises run RIVER_LONGER times slower, so rivers are fewer,
## straighter and longer; a river is from 1 to RIVER_WIDEST times wider by the land's
## moisture (narrow through deserts and tundra, wide through forests, swamps and the
## jungle: from RIVER_DRY to RIVER_WET of the climate's moisture), widens over
## MOUTH_REACH_WIDE cells before its mouth, and its bed sinks a level for every
## RIVER_SINK cells in from its bank, to RIVER_DEEP levels.
const RIVER_LONGER := 2.0
const RIVER_WIDEST := 4.0
const RIVER_DRY := 0.45
const RIVER_WET := 0.9
const MOUTH_REACH_WIDE := 900.0
const RIVER_SINK := 1.5
const RIVER_DEEP := 4
## Landscape 1: the lake noise runs this many times slower (fewer, bigger lakes), and
## the land dries away from water WET_FADE_WIDE a step of 16 cells instead of 0.04, so
## the biomes round every lake and river are not rings of their own.
const LAKES_WIDER := 2.0
const WET_FADE_WIDE := 0.02
## Mountains: the smooth rise of the highest of them over the land around, and their
## ridges on top of it (see _relief); above ROCK_LINE levels over the sea their slopes
## are bare scree with sheer stone outcrops, and above WorldData.SNOW_LINE snow lies on
## them all year. Between the foot and the rock a mountain is wooded here and there.
const MOUNT_RISE := 15.0
const RIDGE_RISE := 5.0
const ROCK_LINE := 15
const MOUNT_WOODS := 7
## With climate 1 the slopes this many levels under a mountain's rock line that no
## woods cover are the alpine biome's (Biomes.ALPINE), when its warmth window holds them.
const ALPINE_BELOW := 6
## The snow of the high mountains thins out from the warmth of the snowless heights
## (Biomes.SNOWLESS_FROM, a desert's) over this much warmth more, so it has no edge on
## the land (the climate changes over hundreds of cells); a desert's own heights are
## warmer still (it is the desert's warmth at their height, cooled by the levels).
const SNOWLESS_FADE := 0.02
## Relief 1 (see _ranges_and_mesas). Ranges: the rise of their feet and of their
## highest crests, the crags on the crests and the low ranges where plateaus were;
## gorges with a floor GORGE_FLOOR cells either way of the gorge noise's zero line
## (looked for within GORGE_REACH hundredths of it); tors where the crag noise
## is above TOR_FROM. Mesas: from MESA_FROM over the plateau noise, tops MESA_TIERS
## levels over the land at the coast; canyon walls a tier lower every CANYON_STEP
## hundredths of the gorge noise; buttes where the crag noise is above BUTTE_FROM.
## The land is dry (mesas) where the warmth byte is over DRY_WARM and the moisture byte
## under DRY_WET, blending over DRY_BLEND either way.
const RANGE_FOOT := 4.0
const RANGE_RISE := 26.0
const CRAG_RISE := 3.0
const LOW_RANGE_RISE := 14.0
const GORGE_FLOOR := 2.0
const GORGE_TERRACES := 0.7
const GORGE_FADE := 60.0
const GORGE_REACH := 40.0
const TOR_FROM := 0.7
const MESA_FROM := 0.18
const MESA_TIERS := [5.0, 9.0, 12.0, 17.0, 21.0]
## A hollow among mesas (see _mesas) is looked for where the plateau is under
## MESA_HOLLOW_P from them: whether every way a higher tier stands within MESA_HOLLOW cells.
const MESA_HOLLOW_P := 0.15
const MESA_HOLLOW := 12
const CANYON_STEP := 3.5
const BUTTE_FROM := 0.56
const DRY_WARM := 140.0
const DRY_WET := 135.0
const DRY_BLEND := 10.0
## What _ranges_and_mesas lays on a column: the floor of a gorge, of a canyon, a mesa
## (banded walls) or a tor.
const GORGE := 1
const CANYON_FLOOR := 2
const MESA := 3
const TOR := 4
## Cuts of volcanic land (any relief, landscape 1): the slope of a cone and its crater.
const CONE := 5
const CRATER := 6
## Rivers in the mountains run higher, climbing a fraction RIVER_CLIMB of the
## mountain's rise in steps (see _river_level): FALL_STEP levels apart, each a rapid of
## one level and then a waterfall of the rest. Boulders stand in the channel where it
## drops a level, a share BOULDERS of its cells.
const RIVER_CLIMB := 0.85
const FALL_STEP := 4
const RAPID_AT := 0.65
const BOULDERS := 0.12
## Within DELTA_REACH cells of the coast a river splits into a delta: two arms that part
## from the main channel up to DELTA_SPREAD cells to each side at the coast, and two
## more that part from those nearer the sea, with low sandy islands between.
const DELTA_REACH := 160.0
const DELTA_SPREAD := 16.0
## How steep the river noise must be per cell for the arms of a delta.
const DELTA_SLOPE := 0.001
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
const LAKE_SHORE := 16.0
## A swamp's pools and mires keep this many cells (by the distance to water, `near` in
## _cover_row) from the water a beach lies along: the beach (32 cells) lies at the
## sea's level and a pool a level over it, so a pool reaching the beach was held by a
## one-column bank of sand, a rim along the swamp. Kept back, the swamp's own wet ground
## rises from the beach in a slope.
const POOL_SHORE := 40.0
## Volcanic land (landscape 1, biome where: volcanic, see _volcanic): how slow its region
## noise is, the side of the grid squares that may each hold one cone, how much further
## inside the region a cone's middle must lie, how the cone's slope curves (a power of
## the distance from its rim), by how much its outline wobbles (a share of its reach),
## how deep its crater sinks under the rim and how near the coast a cone shrinks away.
const VOLCANO_FREQ := 0.0003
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
## The tiers of the mesas every second column (see _mesa_tier_at).
var mesa_tiers := {}
var n_hills: FastNoiseLite
var n_ridges: FastNoiseLite
var n_mount: FastNoiseLite
var n_shape: FastNoiseLite
var n_cliff: FastNoiseLite
var n_plateau: FastNoiseLite
var n_steep: FastNoiseLite
var n_soil: FastNoiseLite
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
## The noise that frays the edges of the climate biomes (EDGE_FRAY) and its grid in a window, -1 without it.
var n_edge: FastNoiseLite
var edge_grid := -1
## The cones of volcanic land by grid square (see _cone_at): [x, z, rise, reach,
## crater share], or [] for a square without one.
var cones := {}
## The slow noises sampled on the lattice: continents, rivers (along its zero lines)
## and lakes (over its high spots).
var n_land: FastNoiseLite
var n_river: FastNoiseLite
var n_lake: FastNoiseLite
## The 2D noises sampled for a window, in the order _layout_row reads them.
var window_noises: Array


# --- Noises ----------------------------------------------------------------------


func _noises() -> void:
	var size: float = SIZE_SCALE[settings.size]
	var biomes: float = BIOME_SCALE[settings.biomes]
	var wide: bool = settings.get("landscape", 0) >= 1
	if wide:
		biomes *= BIG_BIOMES
	n_hills = _noise(0, 0.005, 4)
	n_ridges = _noise(1, 0.009, 3)
	n_mount = _noise(2, 0.0022 / sqrt(size), 2)
	n_shape = _noise(3, 0.012, 2)
	n_cliff = _noise(4, 0.006, 2)
	n_plateau = _noise(5, 0.0035, 2)
	n_steep = _noise(6, 0.045, 2)
	n_soil = _noise(7, 0.025, 2)
	n_forest = _noise(8, 0.015, 2)
	n_gully = _noise(9, 0.01, 1)
	n_mouths = _noise(10, 0.02, 1)
	n_pools = _noise(11, 0.07, 2)
	# Wider climates keep the old wobble at their edges in further octaves.
	var fray := BIG_BIOMES_OCTAVES if wide else 0
	n_temp = _noise(12, 0.0005 / biomes, 1 + fray)
	n_moist = _noise(13, 0.0008 / biomes, 2 + fray)
	if wide:
		_warp(n_temp)
		_warp(n_moist)
	n_swamp = _noise(17, 0.006, 2)
	var longer := RIVER_LONGER if wide else 1.0
	n_flow = _noise(18, 0.0009 / longer, 2)
	n_dunes = _noise(19, 0.035, 2)
	n_roll = _noise(23, 0.003, 2)
	n_peak = _noise(24, 0.0016, 1)
	n_caves = _noise(14, 0.03, 2)
	n_hall = _noise(30, 0.014, 2)
	n_hall2 = _noise(31, 0.017, 2)
	n_mid = _noise(32, 0.008, 1)
	n_gallery = _noise(33, 0.009, 1)
	n_ores = _noise(15, 0.075, 1)
	n_land = _noise(20, 0.00028 / size, 4)
	n_river = _noise(21, 0.0018 / longer, 2)
	n_lake = _noise(22, 0.004 / (LAKES_WIDER if wide else 1.0), 2)
	n_range = _noise(25, 0.003, 1)
	n_gorge = _noise(26, 0.005, 2)
	n_crag = _noise(27, 0.06, 2)
	window_noises = [n_hills, n_ridges, n_mount, n_shape, n_cliff, n_plateau, n_steep, n_soil,
		n_forest, n_gully, n_mouths, n_pools, n_temp, n_moist, n_swamp, n_flow, n_dunes, n_roll, n_peak]
	if settings.relief >= 1:
		window_noises.append_array([n_range, n_gorge, n_crag])
	zone_grid = -1
	if settings.get("climate", 0) >= 1:
		n_zone = _noise(28, 0.0005 / biomes / ZONE_SLOWER, 1 + fray)
		if wide:
			_warp(n_zone)
		zone_grid = window_noises.size()
		window_noises.append(n_zone)
	edge_grid = -1
	if settings.get("edges", 0) >= 1:
		n_edge = _noise(35, EDGE_FREQ, 2)
		edge_grid = window_noises.size()
		window_noises.append(n_edge)
	volcano_grid = -1
	if wide:
		n_volcano = _noise(34, VOLCANO_FREQ, 2)
		_warp(n_volcano)
		volcano_grid = window_noises.size()
		window_noises.append(n_volcano)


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
	return values[int(values.size() * WATER_SHARE[settings.water])]


## Bends the field of noise `n` by WARP cells, so the edges of what it lays out wind
## (landscape 1's climates: lines of a slow noise run straight for hundreds of cells).
static func _warp(n: FastNoiseLite) -> void:
	n.domain_warp_enabled = true
	n.domain_warp_type = FastNoiseLite.DOMAIN_WARP_SIMPLEX
	n.domain_warp_amplitude = WARP
	n.domain_warp_frequency = WARP_FREQ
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
