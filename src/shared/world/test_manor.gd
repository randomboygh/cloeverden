extends "res://src/shared/world/test_showcase.gd"
## The manor of the test world: a big house laid out as one lives in it, built only of what a
## player can build and set down, the last part of the test world (callers preload this one).
## It stands on the meadow north of the old house, west of the path to the furniture
## (x 54..95, z -96..-62, MANOR the fence round its yard), a gate in the fence's south side
## before the door, a path from it to the path north and a signpost where they meet.
##
## The house (MAIN): a ground floor of cut stone, an upper one of wattle between log posts
## (a half-timbered look), plank floors, a stepped plank roof with a brick chimney at its west
## gable. Ground floor west to east: the living room (fireplace, rugs, a dining table), the
## hall (the stairs up, the way in from the porch) with the pantry behind it, the kitchen
## (stove, work table, a dining table, barrels); a one-storey wing on the east (WING): the
## workshop. Upper floor: the master bedroom, the landing (a door out to the balcony over the
## porch), the children's room and the study. Round it the yard: a vegetable garden, flower
## beds under the windows, fruit trees, berry bushes, a smithy corner and a woodpile behind.
## The cupboards, chests and barrels are filled (MANOR_STORES), the tables laid (MANOR_TABLES).

## The fence round the yard; its gate (two cells) in the south side, at MANOR_GATE; the
## scree path from it east to the path north (MANOR_WAY), the signpost there (MANOR_POST).
const MANOR := Rect2i(54, -96, 42, 35)
const MANOR_GATE := Vector2i(72, -62)
const MANOR_WAY := Rect2i(72, -61, 25, 2)
const MANOR_POST := Vector2i(96, -62)
## The house of two floors: walls a cell thick round it, MANOR_STOREY cells floor to floor.
const MAIN := Rect2i(60, -90, 24, 15)
const MANOR_STOREY := 4
## The wing of one floor on the east, its west wall the house's east wall.
const WING := Rect2i(83, -86, 9, 11)
## The porch before the door, the balcony over it.
const PORCH := Rect2i(68, -75, 10, 3)
## The chimney outside the west wall, behind the fireplace.
const CHIMNEY := Rect2i(59, -84, 1, 2)
## The paths of cut stone in the yard: from the gate to the porch, on to the wing's door.
const YARD_PATHS := [Rect2i(72, -72, 2, 10), Rect2i(74, -69, 15, 2), Rect2i(88, -75, 1, 6)]
## The vegetable garden: beds along x, a row of grass between, a crop a strip of 2 beds.
const VEG := Rect2i(57, -72, 12, 9)
const VEG_CROPS := ["plants:carrot", "plants:turnip", "plants:peas", "plants:sown_flax", "plants:wheat"]
## The flower beds under the front windows and along the porch.
const FLOWER_BEDS := [Rect2i(61, -75, 7, 1), Rect2i(78, -75, 5, 1), Rect2i(84, -75, 3, 1)]
const FLOWERS := ["plants:evening_primrose", "plants:clover", "plants:madder", "plants:woad", "plants:flowers"]

## Inner walls (planks) of each floor: [floor, x or z (rel), from, to, along z]; rel to MAIN.
const INNER := [[0, 9, 1, 13, true], [0, 16, 1, 13, true], [0, 4, 10, 15, false],
	[1, 9, 1, 13, true], [1, 16, 1, 13, true], [1, 5, 17, 22, false]]
## The doors and windows: [item, x, z (rel to MAIN, its first wall cell: the west or the
## north one), turn (0 in walls along x, 1 along z), floor, level over the floor, cells
## along the wall, cells high].
const OPENINGS := [
	# Ground floor: the way in, the living room's, the pantry's, the kitchen's.
	["tools:door_2x3", 12, 14, 0, 0, 1, 2, 3], ["tools:window_3x2", 3, 14, 0, 0, 1, 3, 2],
	["tools:window_3x2", 18, 14, 0, 0, 1, 3, 2], ["tools:window_2x2", 4, 0, 0, 0, 1, 2, 2],
	["tools:window", 12, 0, 0, 0, 2, 1, 1], ["tools:window_2x2", 19, 0, 0, 0, 1, 2, 2],
	["tools:window_2x2", 0, 2, 1, 0, 1, 2, 2], ["tools:window_2x2", 0, 10, 1, 0, 1, 2, 2],
	["tools:door", 9, 8, 1, 0, 1, 1, 2], ["tools:door", 16, 10, 1, 0, 1, 1, 2],
	["tools:door", 13, 4, 0, 0, 1, 1, 2], ["tools:door", 23, 10, 1, 0, 1, 1, 2],
	# Upper floor: out to the balcony, the bedrooms', the study's.
	["tools:door_2x2", 12, 14, 0, 1, 1, 2, 2], ["tools:window_2x2", 2, 14, 0, 1, 1, 2, 2],
	["tools:window_2x2", 6, 14, 0, 1, 1, 2, 2], ["tools:window_2x2", 18, 14, 0, 1, 1, 2, 2],
	["tools:window_2x2", 21, 14, 0, 1, 1, 2, 2], ["tools:window_2x2", 4, 0, 0, 1, 1, 2, 2],
	["tools:window_1x2", 11, 0, 0, 1, 1, 1, 2], ["tools:window_1x2", 14, 0, 0, 1, 1, 1, 2],
	["tools:window_2x2", 19, 0, 0, 1, 1, 2, 2], ["tools:window_2x2", 0, 2, 1, 1, 1, 2, 2],
	["tools:window_2x2", 0, 10, 1, 1, 1, 2, 2], ["tools:window_2x2", 23, 1, 1, 1, 1, 2, 2],
	["tools:door", 9, 8, 1, 1, 1, 1, 2], ["tools:door", 16, 2, 1, 1, 1, 1, 2],
	["tools:door", 16, 9, 1, 1, 1, 1, 2], ["tools:door", 19, 5, 0, 1, 1, 1, 2]]
## The wing's: rel to WING, on the ground floor.
const WING_OPENINGS := [["tools:door", 5, 10, 0, 0, 1, 1, 2], ["tools:window_2x2", 2, 10, 0, 0, 1, 2, 2],
	["tools:window_3x2", 8, 3, 1, 0, 1, 3, 2], ["tools:window_2x2", 4, 0, 0, 0, 1, 2, 2]]
## The stairs: up north along the hall's west side, through a hole in the upper floor.
const MANOR_STAIRS := Vector2i(10, 13)
## What stands in the rooms: [item, x, z (rel to MAIN, the north-west cell), turn (0 faces
## south, 1 west, 2 north, 3 east), floor]; a thing of a wall (`wall`) hangs a cell over
## the floor on the wall beside its cell.
const ROOMS := [
	# The living room: a fireplace with chairs before it, a dining table, a bench.
	["tools:fireplace", 1, 6, 3, 0], ["tools:hide_rug", 3, 6, 0, 0], ["tools:wooden_chair", 5, 6, 1, 0],
	["tools:wooden_chair", 5, 7, 1, 0], ["tools:wide_cupboard", 1, 1, 0, 0], ["tools:wooden_bench", 4, 1, 0, 0],
	["tools:cupboard", 8, 1, 0, 0], ["tools:table", 4, 10, 0, 0], ["tools:wooden_chair", 3, 10, 3, 0],
	["tools:wooden_chair", 3, 11, 3, 0], ["tools:wooden_chair", 6, 10, 1, 0], ["tools:wooden_chair", 6, 11, 1, 0],
	["tools:rug", 1, 12, 0, 0], ["tools:lantern", 8, 13, 0, 0],
	["tools:wall_hide", 1, 8, 0, 0], ["plants:flower_frame", 8, 4, 0, 0], ["tools:wall_shelf", 7, 1, 0, 0],
	# The hall and the pantry.
	["tools:rug", 12, 11, 0, 0], ["tools:cupboard", 15, 6, 1, 0], ["tools:stool", 14, 6, 0, 0],
	["tools:lantern", 15, 13, 0, 0], ["tools:wall_hide", 15, 8, 0, 0],
	["tools:big_chest", 10, 1, 0, 0], ["tools:chest", 14, 1, 0, 0], ["tools:barrel", 12, 1, 0, 0],
	["tools:barrel", 13, 1, 0, 0], ["tools:brine_tub", 12, 2, 0, 0], ["tools:barrel", 10, 3, 0, 0],
	# The kitchen: the stove, cupboards, a work table, a dining table, barrels.
	["tools:brick_stove", 17, 1, 0, 0], ["tools:cupboard", 21, 1, 0, 0], ["tools:cupboard", 22, 1, 0, 0],
	["tools:brine_tub", 22, 3, 1, 0], ["tools:barrel", 22, 4, 0, 0], ["tools:stone_table", 17, 4, 3, 0],
	["tools:table", 19, 8, 0, 0], ["tools:wooden_chair", 18, 8, 3, 0], ["tools:wooden_chair", 21, 9, 1, 0],
	["tools:wooden_chair", 19, 7, 0, 0], ["tools:wooden_chair", 20, 10, 2, 0],
	["tools:barrel", 22, 12, 0, 0], ["tools:barrel", 22, 13, 0, 0], ["tools:lantern", 17, 13, 0, 0],
	# The master bedroom.
	["tools:iron_bed", 1, 1, 0, 1], ["tools:hide_rug", 1, 3, 0, 1], ["tools:stool", 3, 1, 0, 1],
	["tools:wide_cupboard", 7, 1, 0, 1], ["tools:iron_safe", 1, 12, 2, 1], ["tools:table", 5, 11, 0, 1],
	["tools:wooden_chair", 7, 11, 1, 1], ["tools:lantern", 8, 13, 0, 1],
	["tools:wall_hide", 1, 8, 0, 1], ["plants:flower_frame", 8, 6, 0, 1],
	# The landing: a bench under the windows, stools round a rug.
	["tools:wooden_bench", 12, 1, 0, 1], ["tools:rug", 12, 4, 0, 1], ["tools:stool", 11, 4, 0, 1],
	["tools:stool", 14, 4, 0, 1], ["tools:barrel", 15, 1, 0, 1], ["tools:lantern", 15, 13, 0, 1],
	# The children's room.
	["tools:wooden_bed", 17, 1, 0, 1], ["tools:wooden_bed", 21, 1, 0, 1], ["tools:rug", 19, 3, 0, 1],
	["tools:stool", 20, 1, 0, 1], ["tools:lantern", 22, 4, 0, 1],
	# The study: a stone table, bookcases by the north and the west walls, the curiosities found, a safe.
	["tools:wide_bookcase", 17, 6, 0, 1], ["tools:bookcase", 17, 8, 3, 1], ["tools:stone_table", 19, 8, 0, 1], ["tools:iron_chair", 19, 10, 2, 1], ["tools:wide_cupboard", 21, 6, 1, 1],
	["materials:amber", 17, 11, 0, 1], ["materials:geode", 17, 12, 0, 1], ["materials:ammonite", 18, 13, 0, 1],
	["tools:stone_bench", 21, 12, 2, 1], ["tools:tallow_candle", 21, 9, 0, 1], ["tools:lantern", 17, 13, 0, 1]]
## The things on the tables of ROOMS (Placed.tap_top), by the table's [x, z, floor]: [what stands on each
## cell of the unturned table (north-west, north-east, south-west, south-east), the lit candles (a bit a cell)].
const MANOR_TABLES := {
	Vector3i(4, 10, 0): [["tools:table_candle", "tools:table_bread", "tools:table_jug", "tools:table_cups"], 1],
	Vector3i(17, 4, 0): [["tools:table_jug", "tools:table_bread", "", "tools:table_cups"], 0],
	Vector3i(19, 8, 0): [["tools:table_bread", "tools:table_cups", "tools:table_vase", "tools:table_jug"], 0],
	Vector3i(5, 11, 1): [["tools:table_vase", "", "", "tools:table_candle"], 0],
	Vector3i(19, 8, 1): [["tools:table_candle", "", "", "tools:table_vase"], 1],
}
## The wing's workshop: rel to WING.
const WORKSHOP_ROOM := [["tools:workbench", 1, 1, 0], ["tools:loom", 3, 1, 0], ["tools:potters_wheel", 6, 1, 0],
	["plants:dye_vat", 1, 5, 3], ["tools:chest", 6, 7, 1], ["tools:lantern", 7, 9, 0], ["tools:drying_rack", 3, 6, 0]]
## The yard (world cells): the porch, the smithy corner and the woodpile behind the house,
## the rain barrel, the well by the path to the porch, the benches under the fruit trees, the
## signpost at the gate.
const YARD := [["tools:wooden_bench", 69, -74, 2], ["tools:lantern", 77, -75, 0], ["tools:lantern", 68, -75, 0],
	["tools:forge", 57, -95, 0], ["tools:anvil", 60, -95, 0], ["tools:bloomery", 63, -95, 0], ["tools:kiln", 66, -95, 0],
	["tools:drying_rack", 77, -95, 0], ["tools:rain_catcher", 81, -95, 0], ["tools:rain_barrel", 92, -77, 0],
	["tools:rain_barrel", 59, -77, 0], ["tools:stone_bench", 80, -65, 2], ["tools:stone_bench", 86, -65, 2],
	["tools:big_chest", 70, -95, 0], ["tools:well", 70, -71, 0]]
## The fruit trees and the berry bushes: [species id, x, z].
const ORCHARD := [["plants:apple", 81, -63], ["plants:cherry", 86, -63], ["plants:apple", 91, -64],
	["plants:cherry", 56, -92]]
const BERRIES := [["plants:raspberry", 56, -88], ["plants:raspberry", 56, -85], ["plants:currant", 56, -82],
	["plants:currant", 56, -79], ["plants:blueberry", 93, -92], ["plants:rosehip", 93, -89]]
## The woodpile behind the house: logs lying.
const WOODPILE := Rect2i(73, -94, 3, 2)
## What the stores hold: [item at (as in ROOMS: rel x, z, floor), [[id, count]...]].
const MANOR_STORES := [
	[Vector3i(12, 1, 0), [["plants:apple", 20], ["plants:carrot", 15], ["plants:turnip", 12]]],
	[Vector3i(13, 1, 0), [["plants:flour", 10], ["plants:grain", 20]]],
	[Vector3i(10, 3, 0), [["plants:raspberry", 20], ["plants:blueberry", 20]]],
	[Vector3i(12, 2, 0), [["animals:jerky", 10], ["plants:mushroom", 10]]],
	[Vector3i(10, 1, 0), [["resources:log", 20], ["materials:planks", 30], ["resources:stone", 20], ["resources:fiber", 30],
		["materials:cloth", 10], ["materials:leather", 6], ["resources:clay", 15]]],
	[Vector3i(14, 1, 0), [["tools:pot", 3], ["plants:flatbread", 6], ["plants:peas", 10], ["materials:tar", 4]]],
	[Vector3i(1, 1, 0), [["materials:cloth", 6], ["plants:linen_thread", 10], ["animals:wool_yarn", 8]]],
	[Vector3i(21, 1, 0), [["plants:flatbread", 8], ["animals:roasted_meat", 4], ["tools:pot", 2], ["tools:bucket", 2]]],
	[Vector3i(22, 1, 0), [["plants:apple", 10], ["plants:cherry", 10], ["plants:primrose_tea", 3]]],
	[Vector3i(22, 4, 0), [["animals:raw_meat", 6], ["animals:fat", 4]]],
	[Vector3i(1, 12, 1), [["materials:gold_bar", 3], ["materials:silver_bar", 5], ["materials:amber", 2]]],
	[Vector3i(7, 1, 1), [["tools:fur_coat", 1], ["tools:linen_shirt", 1], ["tools:linen_trousers", 1], ["tools:fur_boots", 1], ["tools:fur_hat", 1]]],
	[Vector3i(21, 6, 1), [["materials:geode", 1], ["materials:ammonite", 2], ["plants:bandage", 4], ["plants:poultice", 4]]]]


func extras(x: int, z: int) -> Array:
	var out := super(x, z)
	_manor_house(x, z, out)
	return out


func column(x: int, z: int) -> Array:
	var c := super(x, z)
	if c[0] != ground or c[1] >= 0:
		return c
	if MANOR_WAY.has_point(Vector2i(x, z)) and c[2] == Mat.GRASS:
		return [c[0], -1, scree if scree >= 0 else Mat.DIRT, c[3], false]
	if not MANOR.has_point(Vector2i(x, z)):
		return c
	for r: Rect2i in YARD_PATHS:
		if r.has_point(Vector2i(x, z)):
			return [c[0], -1, _block("cut_stone"), c[3], false]
	return c


## The house, the wing, the porch and the chimney in column x, z.
func _manor_house(x: int, z: int, out: Array) -> void:
	if x < MANOR.position.x or x >= MANOR.end.x or z < MANOR.position.y or z >= MANOR.end.y:
		return
	var g := ground
	var stone := _block("cut_stone")
	var logs := _block("log_wall")
	var wattle := _block("wattle")
	var at := Vector2i(x, z)
	var rel := at - MAIN.position
	# The main house: floors, outer and inner walls with their openings.
	if MAIN.has_point(at):
		var outer := rel.x == 0 or rel.x == MAIN.size.x - 1 or rel.y == 0 or rel.y == MAIN.size.y - 1
		var corner := (rel.x == 0 or rel.x == MAIN.size.x - 1) and (rel.y == 0 or rel.y == MAIN.size.y - 1)
		for i in 2:
			var f := g + i * MANOR_STOREY
			var hole := i > 0 and rel.x == MANOR_STAIRS.x and rel.y <= MANOR_STAIRS.y and rel.y > MANOR_STAIRS.y - MANOR_STOREY
			if not hole:
				out.append([f, f, (stone if i == 0 else logs) if outer else planks, 0])
			var inner := _inner_wall(i, rel)
			if not outer and not inner:
				continue
			for y in range(f + 1, f + MANOR_STOREY):
				if _open(OPENINGS, i, rel, y - f):
					continue
				var m := planks
				if outer:
					var post := corner or (rel.y == 0 or rel.y == MAIN.size.y - 1) and rel.x % 4 == 0 \
						or (rel.x == 0 or rel.x == MAIN.size.x - 1) and rel.y % 4 == 0
					m = stone if i == 0 else (logs if post or y == f + MANOR_STOREY - 1 else wattle)
				out.append([y, y, m, 0])
	# The wing: a floor, walls of cut stone (its west one is the house's).
	var wrel := at - WING.position
	if WING.has_point(at) and wrel.x > 0:
		var wall := wrel.x == WING.size.x - 1 or wrel.y == 0 or wrel.y == WING.size.y - 1
		out.append([g, g, stone if wall else planks, 0])
		if wall:
			for y in range(g + 1, g + MANOR_STOREY):
				if not _open(WING_OPENINGS, 0, wrel, y - g):
					out.append([y, y, stone, 0])
	# The porch: its floor, two log posts, the balcony over it.
	if PORCH.has_point(at):
		out.append([g, g, planks, 0])
		if z == PORCH.end.y - 1 and (x == PORCH.position.x or x == PORCH.end.x - 1):
			out.append([g + 1, g + MANOR_STOREY - 1, logs, 0])
		out.append([g + MANOR_STOREY, g + MANOR_STOREY, planks, 0])
	# The roofs: the house's from over its upper walls, a cell out round it, stepping in a
	# cell a level from the north and the south to a ridge along x; the wing's from over its
	# walls, out on the east, north and south.
	var base := g + 2 * MANOR_STOREY
	if x >= MAIN.position.x - 1 and x <= MAIN.end.x:
		_roof(x, z, MAIN, base, logs, true, out)
	if x >= WING.position.x + 1 and x <= WING.end.x:
		_roof(x, z, WING, g + MANOR_STOREY, stone, false, out)
	# The chimney: brick from the ground up past the ridge.
	if CHIMNEY.has_point(at):
		out.append([g + 1, base + (MAIN.size.y + 2) / 2 + 1, brick, 0])


## The roof over `r` in column x, z: a shell two cells thick (hollow, so the view under
## it opens as under a ceiling), from `base` over its walls, a cell out round them, a cell
## up a cell in from the north and the south to a flat ridge along x. Its top blocks are
## ramps rising toward the ridge, so the roof is a smooth slope, not steps. Its east end
## (and its west one where `west`) is a gable: the end wall goes up under the slope in
## `wall`, and the eaves out past it are the ramps alone.
func _roof(x: int, z: int, r: Rect2i, base: int, wall: int, west: bool, out: Array) -> void:
	var north := z - (r.position.y - 1)
	var south := r.end.y - z
	var k := mini(north, south)
	if k < 0:
		return
	var roof := _block("roof_slate" if r == WING else "roof_tiles")
	# Each side a ramp rising toward the ridge; an odd span's middle row is a cube as
	# high as the ramps beside it (one higher would put it over the snow line).
	var form := WorldData.FORM_CUBE
	if north != south:
		form = WorldData.FORM_RAMP | (2 if north < south else 0) << 2
	k = mini(k, (r.size.y + 2) / 2 - 1)
	var eaves := x == r.end.x or west and x == r.position.x - 1
	var gable := x == r.end.x - 1 or west and x == r.position.x
	if gable and z >= r.position.y and z < r.end.y and k > 1:
		out.append([base, base + k - 2, wall, 0])
	out.append([base + (k if eaves else maxi(k - 1, 0)), base + k, roof, 0, form])


## Whether rel cell `rel` of the house's floor `i` is on an inner wall (INNER).
static func _inner_wall(i: int, rel: Vector2i) -> bool:
	for w: Array in INNER:
		if w[0] != i:
			continue
		if w[4] and rel.x == w[1] and rel.y >= w[2] and rel.y <= w[3]:
			return true
		if not w[4] and rel.y == w[1] and rel.x >= w[2] and rel.x <= w[3]:
			return true
	return false


## Whether `level` cells over floor `i` at rel cell `rel` is in an opening of `list`.
static func _open(list: Array, i: int, rel: Vector2i, level: int) -> bool:
	for o: Array in list:
		if o[4] != i or level < o[5] or level >= o[5] + o[7]:
			continue
		var along: int = rel.x - o[1] if o[3] == 0 else rel.y - o[2]
		var line: bool = rel.y == o[2] if o[3] == 0 else rel.x == o[1]
		if line and along >= 0 and along < o[6]:
			return true
	return false


static func growth(x: int, z: int) -> int:
	var at := Vector2i(x, z)
	if MANOR_WAY.has_point(at):
		return Grass.GROW_NONE
	if not MANOR.has_point(at):
		return super(x, z)
	for i in FLOWER_BEDS.size():
		if FLOWER_BEDS[i].has_point(at):
			var id: String = FLOWERS[posmod(x + i, FLOWERS.size())]
			var k := Plants.BY_ID.keys().find(id)
			return Grass.GROW_PLANT + k if k >= 0 else Grass.GROW_NONE
	return Grass.GROW_NONE


## The vegetable garden's beds: wet, each crop grown.
func farm_bed(x: int, z: int) -> Array:
	var at := Vector2i(x, z) - VEG.position
	if Mat.BED < 0 or not VEG.has_point(Vector2i(x, z)) or at.y % 2 == 1:
		return super(x, z)
	var id: String = VEG_CROPS[posmod(at.x / 3 + at.y / 2, VEG_CROPS.size())]
	for c in Plants.CUSTOM:
		if c.id == id and c.kind == Plants.KINDS.CROP:
			return [Mat.BED_WET, [c.id, c.grow_days * 0.999, 1.0e9]]
	return [Mat.BED_WET, ["", 0.0, 1.0e9]]


func plan_trees() -> Array:
	var out := super()
	for t: Array in ORCHARD:
		var s := Trees.index(t[0])
		if s >= 0:
			out.append([t[1], t[2], s])
	return out


func plan_bushes() -> Array:
	var out := super()
	for b: Array in BERRIES:
		var k := Bushes.index(b[0])
		if k >= 0:
			out.append([b[1], b[2], k])
	return out


func plan_drops() -> Array:
	var out := super()
	if Items.has("resources:log"):
		for x in range(WOODPILE.position.x, WOODPILE.end.x):
			for z in range(WOODPILE.position.y, WOODPILE.end.y):
				out.append(["resources:log", x, z, 5])
	return out


func plan_things() -> Array:
	var out := super()
	var g := ground
	var o := Vector3i(MAIN.position.x, g, MAIN.position.y)
	var stores := {}
	for s: Array in MANOR_STORES:
		stores[s[0]] = s[1]
	for t: Array in ROOMS:
		var cell := o + Vector3i(t[1], t[4] * MANOR_STOREY + 1, t[2])
		var rec := Items.get_item(t[0]) if Items.has(t[0]) else {}
		if rec.get("wall", false):
			cell.y += 1
		var more := {}
		var key := Vector3i(t[1], t[2], t[4])
		if stores.has(key):
			more.items = stores[key]
		if MANOR_TABLES.has(key):
			more.top = MANOR_TABLES[key][0]
			more.top_lit = MANOR_TABLES[key][1]
		# The fires burn, full of fuel.
		out.append([t[0], cell, t[3], float(rec.get("fuel_max", -1.0)), more])
	var w := Vector3i(WING.position.x, g + 1, WING.position.y)
	for t: Array in WORKSHOP_ROOM:
		out.append([t[0], w + Vector3i(t[1], 0, t[2]), t[3]])
	for t: Array in YARD:
		out.append([t[0], Vector3i(t[1], g + 1, t[2]), t[3]])
	# The doors and the windows, in their gaps (the thing's north-west cell: as many cells
	# west of the first wall cell as it is wide, less one, in the walls along z).
	var openings := []
	for p: Array in OPENINGS:
		openings.append([p[0], o + Vector3i(p[1] - (p[6] - 1 if p[3] == 1 else 0), p[4] * MANOR_STOREY + p[5], p[2]), p[3]])
	for p: Array in WING_OPENINGS:
		openings.append([p[0], Vector3i(WING.position.x + p[1] - (p[6] - 1 if p[3] == 1 else 0), g + p[5], WING.position.y + p[2]), p[3]])
	var wreath := ""
	for id: String in Items.IDS:
		if Items.get_item(id).get("wreath", false):
			wreath = id
			break
	for p: Array in openings:
		out.append(p + ([-1.0, {"wreath": wreath}] if p[0] == "tools:door_2x3" else []))
	for s in MANOR_STOREY:
		out.append(["tools:stairs", o + Vector3i(MANOR_STAIRS.x, 1 + s, MANOR_STAIRS.y - s), 0])
	# The balcony's railing and the fence round the yard, its gate.
	for x in range(PORCH.position.x, PORCH.end.x):
		out.append(["tools:fence", Vector3i(x, g + MANOR_STOREY + 1, PORCH.end.y - 1), 0])
	for z in range(PORCH.position.y, PORCH.end.y - 1):
		out.append(["tools:fence", Vector3i(PORCH.position.x, g + MANOR_STOREY + 1, z), 0])
		out.append(["tools:fence", Vector3i(PORCH.end.x - 1, g + MANOR_STOREY + 1, z), 0])
	for x in range(MANOR.position.x, MANOR.end.x):
		out.append(["tools:fence", Vector3i(x, g + 1, MANOR.position.y), 0])
		if x != MANOR_GATE.x and x != MANOR_GATE.x + 1:
			out.append(["tools:fence", Vector3i(x, g + 1, MANOR.end.y - 1), 0])
	for z in range(MANOR.position.y + 1, MANOR.end.y - 1):
		out.append(["tools:fence", Vector3i(MANOR.position.x, g + 1, z), 0])
		out.append(["tools:fence", Vector3i(MANOR.end.x - 1, g + 1, z), 0])
	out.append(["tools:gate", Vector3i(MANOR_GATE.x, g + 1, MANOR_GATE.y), 0])
	out.append(["tools:signpost", Vector3i(MANOR_POST.x, g + 1, MANOR_POST.y), 0, -1.0,
		{"text": "\n".join(["[tg.manor]", "[tg.manor.what]"])}])
	return out.filter(func(t: Array) -> bool: return Items.has(t[0]))
