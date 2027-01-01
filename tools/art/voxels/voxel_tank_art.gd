extends RefCounted
## Voxel models of the aquariums ("Tools", the "Aquariums" bundle): a tank on a cabinet, a bowl on a turned foot, a large
## tank in a bronze frame. Called by `VoxelArt.prop`; one cell is 8 voxels, the front to the south (z grows to the viewer).
## The glass itself is not drawn, only a glint, the water's line and the bowl's rim: a pane's pattern (VoxelModel.glass)
## would cover the fish (src/client/game/aquariums.gd puts them inside; their room is the item's `tank.room`). The water is
## the back of the tank, and that is thick, else the sand, seen from above, would take half of the picture.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const WOOD := Color(0.5, 0.33, 0.19)
const WOOD_LIGHT := Color(0.62, 0.43, 0.26)
const WOOD_DARK := Color(0.38, 0.24, 0.14)
const BRONZE := Color(0.72, 0.52, 0.28)
const BRONZE_LIGHT := Color(0.9, 0.72, 0.44)
const DEEP := Color(0.12, 0.36, 0.46)
const SHALLOW := Color(0.3, 0.62, 0.68)
const PANE := Color(0.78, 0.93, 0.95)
const LINE := Color(0.55, 0.82, 0.87)
const SAND := [Color(0.55, 0.56, 0.44), Color(0.47, 0.5, 0.41), Color(0.63, 0.63, 0.5)]
const WEED := [Color(0.2, 0.5, 0.26), Color(0.32, 0.64, 0.3), Color(0.46, 0.76, 0.36)]
const STONE := Color(0.52, 0.52, 0.5)
const STONE_LIGHT := Color(0.66, 0.66, 0.62)
## Voxels a tank is deep, and those of them its back takes.
const DEPTH := 8
const BACK := 3
## The bowl's radius at each level over its foot, and the foot's own.
const BOWL := [4.6, 6.2, 7.2, 7.8, 8.0, 8.0, 8.0, 8.0, 7.8, 7.2, 6.4, 5.4, 5.0, 5.4]
const FOOT := [5.0, 3.0, 2.2, 2.2, 3.2, 5.6]


static func prop(kind: String) -> VoxelModel:
	match kind:
		"aquarium":
			return aquarium()
		"fish_bowl":
			return bowl()
		"large_aquarium":
			return large()
	return null


## The water at level `y` between `low` and `high`, lighter to its top, a pattern of dots where one shade meets the next.
static func _water(x: int, y: int, low: int, high: int) -> Color:
	var k := float(y - low) / float(high - low)
	return DEEP.lerp(SHALLOW, clampf(floorf(k * 4.0 + (0.5 if (x + y) % 2 == 0 else 0.0)) / 4.0, 0.0, 1.0))


static func _sand(x: int, z: int) -> Color:
	return SAND[posmod(x * 13 + z * 29 + (x * x * 7 + z * 5) / 3, 3)]


## A weed `high` voxels tall rooted at (x, z), waving from side to side.
static func _weed(m: VoxelModel, x: int, z: int, foot: int, high: int) -> void:
	for i in high:
		var at := Vector3i(x + (i / 2) % 2, foot + i, z)
		m.set_voxel(at, WEED[mini(2, i * 3 / high)])
		if i % 3 == 1:
			m.set_voxel(at + Vector3i(1 if i % 2 else -1, 0, 0), WEED[1])


## A heap of stones: `row` of them from (x, z), one on the second.
static func _stones(m: VoxelModel, x: int, z: int, foot: int, row: int) -> void:
	for i in row:
		m.set_voxel(Vector3i(x + i, foot, z), STONE)
	if row > 2:
		m.set_voxel(Vector3i(x + 1, foot + 1, z), STONE_LIGHT)


## A tank `wide` voxels long from level `low` to `high` in a frame of `rim`, `lit` on its top.
static func _tank(m: VoxelModel, wide: int, low: int, high: int, rim: Color, lit: Color) -> void:
	for y in range(low, high + 1):
		for x in wide:
			for z in DEPTH:
				var p := Vector3i(x, y, z)
				var end := x == 0 or x == wide - 1
				var front := z == DEPTH - 1
				if y == low or (y == high and (end or front or z < BACK - 1)) or (end and (front or z == 0)):
					m.set_voxel(p, lit if y == high else rim)
				elif z < BACK:
					m.set_voxel(p, _water(x, y, low, high) if y < high - 1 else SHALLOW.lightened(0.15))
				elif front and y == low + 1:
					m.set_voxel(p, rim)
				elif y == low + 1:
					m.set_voxel(p, _sand(x, z))
				elif front and y == high - 1:
					m.set_voxel(p, LINE)
				elif front and (x == 2 and y in [high - 3, high - 4] or x == 3 and y == high - 2):
					m.set_voxel(p, PANE.lerp(SHALLOW, 0.35))
				elif end:
					m.set_voxel(p, SHALLOW.lerp(DEEP, 0.3) if y < high - 2 else PANE.darkened(0.2))


## Three cells long, on a cabinet with two doors.
static func aquarium() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 6:
		for x in 24:
			for z in DEPTH:
				var c := WOOD
				if y == 5:
					c = WOOD_LIGHT
				elif y == 0:
					c = WOOD_DARK
				elif z == DEPTH - 1 and x in [0, 11, 12, 23]:
					c = WOOD_DARK
				elif z == DEPTH - 1 and y == 3 and x in [9, 14]:
					c = BRONZE_LIGHT
				m.set_voxel(Vector3i(x, y, z), c)
	_tank(m, 24, 6, 22, WOOD_DARK, WOOD_LIGHT)
	_weed(m, 2, 3, 8, 8)
	_weed(m, 19, 3, 8, 10)
	_weed(m, 21, 5, 8, 4)
	_stones(m, 6, 4, 8, 3)
	return m


## Four cells long, on six short legs.
static func large() -> VoxelModel:
	var m := VoxelModel.new()
	for x in [0, 1, 14, 15, 16, 17, 30, 31]:
		for z in [0, 1, 6, 7]:
			for y in 4:
				m.set_voxel(Vector3i(x, y, z), WOOD_DARK if y == 0 else WOOD)
	_tank(m, 32, 4, 22, BRONZE, BRONZE_LIGHT)
	_weed(m, 2, 3, 6, 10)
	_weed(m, 5, 4, 6, 5)
	_weed(m, 27, 3, 6, 12)
	_weed(m, 29, 5, 6, 5)
	_weed(m, 16, 3, 6, 5)
	_stones(m, 9, 4, 6, 3)
	_stones(m, 21, 5, 6, 2)
	return m


## A round glass on two by two cells.
static func bowl() -> VoxelModel:
	var m := VoxelModel.new()
	for y in FOOT.size():
		for z in 16:
			for x in 16:
				if Vector2(x - 7.5, z - 7.5).length() <= FOOT[y]:
					m.set_voxel(Vector3i(x, y, z), WOOD_LIGHT if y == FOOT.size() - 1 else (WOOD_DARK if y == 0 else WOOD))
	for y in BOWL.size():
		var r: float = BOWL[y]
		for z in 16:
			for x in 16:
				var d := Vector2(x - 7.5, z - 7.5).length()
				if d > r:
					continue
				var p := Vector3i(x, FOOT.size() + y, z)
				var shell := d > r - 1.0
				if y <= 1:
					m.set_voxel(p, _sand(x, z))
				elif y >= 11:
					if shell:
						m.set_voxel(p, PANE.lerp(SHALLOW, 0.35 if y == BOWL.size() - 1 else 0.6))
				elif z < 6:
					m.set_voxel(p, _water(x, y, 0, 11))
				elif shell and absf(x - 7.5) > r - 1.3:
					m.set_voxel(p, PANE.lerp(SHALLOW, 0.7))
				elif y == 10:
					# The water's top, open in front: the fish is seen under it.
					if z <= 9:
						m.set_voxel(p, Color(0.45, 0.74, 0.8))
				elif shell and x == 3 and y in [7, 8]:
					m.set_voxel(p, PANE.lerp(SHALLOW, 0.35))
	_weed(m, 3, 6, 8, 6)
	_weed(m, 12, 6, 8, 5)
	return m
