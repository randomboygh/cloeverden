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
## What stands, grows and is stored in it is the plan's (content/core/test_world.yaml, the
## keys manor_*): the rooms, the doors and windows, the yard, the orchard, the crops and flowers;
## the cupboards, chests and barrels are filled (manor_stores), the tables laid (manor_tables).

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
## The vegetable garden: beds along x, a row of grass between, a crop of the plan's
## manor_crops a strip of 2 beds.
const VEG := Rect2i(57, -72, 12, 9)
## The flower beds under the front windows and along the porch (the plan's manor_flowers).
const FLOWER_BEDS := [Rect2i(61, -75, 7, 1), Rect2i(78, -75, 5, 1), Rect2i(84, -75, 3, 1)]

## Inner walls (planks) of each floor: [floor, x or z (rel), from, to, along z]; rel to MAIN.
const INNER := [[0, 9, 1, 13, true], [0, 16, 1, 13, true], [0, 4, 10, 15, false],
	[1, 9, 1, 13, true], [1, 16, 1, 13, true], [1, 5, 17, 22, false]]
## The stairs: up north along the hall's west side, through a hole in the upper floor.
const MANOR_STAIRS := Vector2i(10, 13)
## The woodpile behind the house: logs lying.
const WOODPILE := Rect2i(73, -94, 3, 2)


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
				if _open(listed("manor_openings"), i, rel, y - f):
					continue
				var m := planks
				if outer:
					var post := corner or (rel.y == 0 or rel.y == MAIN.size.y - 1) and rel.x % 4 == 0 \
						or (rel.x == 0 or rel.x == MAIN.size.x - 1) and rel.y % 4 == 0
					m = stone if i == 0 else (logs if post or y == f + MANOR_STOREY - 1 else wattle)
				out.append([y, y, m, 0])
		var step := MANOR_STAIRS.y - rel.y
		if rel.x == MANOR_STAIRS.x and step >= 0 and step < MANOR_STOREY:
			out.append([g + 1 + step, g + 1 + step, logs, 0, WorldData.FORM_STAIRS])
	# The wing: a floor, walls of cut stone (its west one is the house's).
	var wrel := at - WING.position
	if WING.has_point(at) and wrel.x > 0:
		var wall := wrel.x == WING.size.x - 1 or wrel.y == 0 or wrel.y == WING.size.y - 1
		out.append([g, g, stone if wall else planks, 0])
		if wall:
			for y in range(g + 1, g + MANOR_STOREY):
				if not _open(listed("wing_openings"), 0, wrel, y - g):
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
			var flowers := listed("manor_flowers")
			if flowers.is_empty():
				return Grass.GROW_NONE
			var id: String = flowers[posmod(x + i, flowers.size())]
			var k := Plants.BY_ID.keys().find(id)
			return Grass.GROW_PLANT + k if k >= 0 else Grass.GROW_NONE
	return Grass.GROW_NONE


## The vegetable garden's beds: wet, each crop grown.
func farm_bed(x: int, z: int) -> Array:
	var at := Vector2i(x, z) - VEG.position
	if Mat.BED < 0 or not VEG.has_point(Vector2i(x, z)) or at.y % 2 == 1:
		return super(x, z)
	var crops := listed("manor_crops")
	var id: String = crops[posmod(at.x / 3 + at.y / 2, crops.size())] if not crops.is_empty() else ""
	for c in Plants.CUSTOM:
		if c.id == id and c.kind == Plants.KINDS.CROP:
			return [Mat.BED_WET, [c.id, c.grow_days * 0.999, 1.0e9]]
	return [Mat.BED_WET, ["", 0.0, 1.0e9]]


func plan_trees() -> Array:
	var out := super()
	for t: Array in listed("manor_orchard"):
		var s := Trees.index(t[0])
		if s >= 0:
			out.append([t[1], t[2], s])
	return out


func plan_bushes() -> Array:
	var out := super()
	for b: Array in listed("manor_berries"):
		var k := Bushes.index(b[0])
		if k >= 0:
			out.append([b[1], b[2], k])
	return out


func plan_drops() -> Array:
	var out := super()
	var piled := thing("woodpile")
	if Items.has(piled):
		for x in range(WOODPILE.position.x, WOODPILE.end.x):
			for z in range(WOODPILE.position.y, WOODPILE.end.y):
				out.append([piled, x, z, 5])
	return out


func old_stairs() -> Array:
	var out := super()
	for s in MANOR_STOREY:
		out[1][MAIN.position + MANOR_STAIRS - Vector2i(0, s)] = true
	return out


func plan_things() -> Array:
	var out := super()
	var g := ground
	var o := Vector3i(MAIN.position.x, g, MAIN.position.y)
	# The stores and the tables by [x, z, floor] (the plan writes the cell as a list).
	var stores := {}
	for s: Array in listed("manor_stores"):
		stores[Vector3i(s[0][0], s[0][1], s[0][2])] = s[1]
	var tables := {}
	for s: Array in listed("manor_tables"):
		tables[Vector3i(s[0][0], s[0][1], s[0][2])] = s.slice(1)
	for t: Array in listed("manor_rooms"):
		var cell := o + Vector3i(t[1], t[4] * MANOR_STOREY + 1, t[2])
		var rec := Items.get_item(t[0]) if Items.has(t[0]) else {}
		if rec.get("wall", false):
			cell.y += 1
		var more := {}
		var key := Vector3i(t[1], t[2], t[4])
		if stores.has(key):
			more.items = stores[key]
		if tables.has(key):
			more.top = tables[key][0]
			more.top_lit = tables[key][1]
		# The fires burn, full of fuel.
		out.append([t[0], cell, t[3], float(rec.get("fire", {}).get("most", -1.0)), more])
	var w := Vector3i(WING.position.x, g + 1, WING.position.y)
	for t: Array in listed("wing_workshop"):
		out.append([t[0], w + Vector3i(t[1], 0, t[2]), t[3]])
	for t: Array in listed("manor_yard"):
		out.append([t[0], Vector3i(t[1], g + 1, t[2]), t[3]])
	# The doors and the windows, in their gaps (the thing's north-west cell: as many cells
	# west of the first wall cell as it is wide, less one, in the walls along z).
	var openings := []
	for p: Array in listed("manor_openings"):
		openings.append([p[0], o + Vector3i(p[1] - (p[6] - 1 if p[3] == 1 else 0), p[4] * MANOR_STOREY + p[5], p[2]), p[3]])
	for p: Array in listed("wing_openings"):
		openings.append([p[0], Vector3i(WING.position.x + p[1] - (p[6] - 1 if p[3] == 1 else 0), g + p[5], WING.position.y + p[2]), p[3]])
	var wreath := ""
	for id: String in Items.IDS:
		if Items.get_item(id).get("wreath", false):
			wreath = id
			break
	for p: Array in openings:
		out.append(p + ([-1.0, {"wreath": wreath}] if p[0] == thing("wreathed_door") else []))
	# The balcony's railing and the fence round the yard, its gate.
	var fence := thing("fence")
	for x in range(PORCH.position.x, PORCH.end.x):
		out.append([fence, Vector3i(x, g + MANOR_STOREY + 1, PORCH.end.y - 1), 0])
	for z in range(PORCH.position.y, PORCH.end.y - 1):
		out.append([fence, Vector3i(PORCH.position.x, g + MANOR_STOREY + 1, z), 0])
		out.append([fence, Vector3i(PORCH.end.x - 1, g + MANOR_STOREY + 1, z), 0])
	for x in range(MANOR.position.x, MANOR.end.x):
		out.append([fence, Vector3i(x, g + 1, MANOR.position.y), 0])
		if x != MANOR_GATE.x and x != MANOR_GATE.x + 1:
			out.append([fence, Vector3i(x, g + 1, MANOR.end.y - 1), 0])
	for z in range(MANOR.position.y + 1, MANOR.end.y - 1):
		out.append([fence, Vector3i(MANOR.position.x, g + 1, z), 0])
		out.append([fence, Vector3i(MANOR.end.x - 1, g + 1, z), 0])
	out.append([thing("gate"), Vector3i(MANOR_GATE.x, g + 1, MANOR_GATE.y), 0])
	out.append([thing("signpost"), Vector3i(MANOR_POST.x, g + 1, MANOR_POST.y), 0, -1.0,
		{"text": "\n".join(["[tg.manor]", "[tg.manor.what]"])}])
	return out.filter(func(t: Array) -> bool: return Items.has(t[0]))
