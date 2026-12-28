extends RefCounted
## Voxel models of what the flight of the flocks gives (backlog 2х item 7), lying on the ground: the bird call, a tuft of goose
## down, a goose taken, a dish of goose with apples. Called by `VoxelArt.drop`; one cell is 8 voxels, z grows to the viewer.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const DOWN := Color(0.86, 0.87, 0.92)
const DOWN_DARK := Color(0.66, 0.68, 0.79)
const QUILL := Color(0.72, 0.62, 0.42)
const WOOD := Color(0.63, 0.38, 0.2)
const WOOD_LIGHT := Color(0.8, 0.54, 0.3)
const WOOD_DARK := Color(0.36, 0.2, 0.12)
const CORD := Color(0.7, 0.57, 0.34)
const COAT := Color(0.44, 0.38, 0.31)
const COAT_DARK := Color(0.3, 0.25, 0.2)
const COAT_LIGHT := Color(0.58, 0.51, 0.42)
const BILL := Color(0.9, 0.5, 0.2)
const ROAST := Color(0.62, 0.36, 0.17)
const ROAST_LIGHT := Color(0.8, 0.54, 0.26)
const ROAST_DARK := Color(0.42, 0.22, 0.11)
const APPLE := Color(0.76, 0.18, 0.2)
const APPLE_LIGHT := Color(0.9, 0.36, 0.3)
const DISH := Color(0.66, 0.68, 0.74)
const DISH_DARK := Color(0.45, 0.47, 0.54)


static func drop(model: String):
	match model:
		"bird_call":
			return _bird_call()
		"goose_down":
			return _down()
		"goose_carcass":
			return _goose()
		"goose_with_apples":
			return _dish()
	return null


## Down seen from above, a row a step south: a curled feather on its quill (q), its shaft and edge in the shade (d), and a tuft
## by it two voxels high (W).
const DOWN_ROWS := [
	"......ww....",
	"....wwwd....",
	"...wwdww....",
	"..wwdwd...WW",
	"..wdwd...WWWd",
	".qdd.....WWWd",
	"q.....w...dd.",
	".....ww......"]


static func _down() -> VoxelModel:
	var m := VoxelModel.new()
	for z in DOWN_ROWS.size():
		for x in DOWN_ROWS[z].length():
			var k: String = DOWN_ROWS[z][x]
			if k == ".":
				continue
			var at := Vector3i(x - 6, 0, z - 4)
			m.set_voxel(at, {"w": DOWN, "W": DOWN_DARK, "d": DOWN_DARK, "q": QUILL}[k])
			if k == "W":
				m.set_voxel(at + Vector3i(0, 1, 0), DOWN)
	return m


## The bird call lying on its side: a thin mouthpiece to the west, a dark ring, the pipe with its hollow end, its cord in a loop.
static func _bird_call() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-4, -1):
		m.set_voxel(Vector3i(x, 0, 0), WOOD_LIGHT if x > -4 else WOOD)
	for x in range(-1, 4):
		for z in 2:
			m.set_voxel(Vector3i(x, 0, z), WOOD_DARK if x == -1 or x == 3 and z == 1 else WOOD_LIGHT if z == 0 else WOOD)
	for p: Vector2i in [Vector2i(-3, 1), Vector2i(-4, 2), Vector2i(-4, 3), Vector2i(-3, 4), Vector2i(-2, 4), Vector2i(-1, 3), Vector2i(0, 3)]:
		m.set_voxel(Vector3i(p.x, 0, p.y), CORD)
	return m


## A goose lying on its breast, its neck stretched out to the east, white under the tail.
static func _goose() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 5:
		for x in range(-6, 5):
			for z in range(-3, 3):
				var d := Vector3((x + 0.5) / 5.6, (y + 0.5 - 1.8) / 2.6, (z + 0.5) / 3.0).length()
				if d > 1.0:
					continue
				var c := COAT_LIGHT if y >= 3 and (x + z) % 3 == 0 else COAT_DARK if z < -1 or y == 0 else COAT
				m.set_voxel(Vector3i(x, y, z), DOWN if x < -4 or (x < -2 and y == 0) else c)
	for x in range(5, 10):
		for z in [0, 1]:
			m.set_voxel(Vector3i(x, 0, z), COAT if x < 9 else COAT_DARK)
			if x > 7:
				m.set_voxel(Vector3i(x, 1, z), COAT)
	for x in [10, 11]:
		m.set_voxel(Vector3i(x, 0, 1), BILL)
	for p: Vector2i in [Vector2i(-4, 3), Vector2i(-4, 4), Vector2i(-3, 4), Vector2i(-1, 3), Vector2i(-1, 4), Vector2i(0, 4)]:
		m.set_voxel(Vector3i(p.x, 0, p.y), BILL)
	return m


## A goose roasted whole on a dish, its legs' ends to the east, apples round it.
static func _dish() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-7, 7):
		for z in range(-5, 5):
			var d := Vector2((x + 0.5) / 7.0, (z + 0.5) / 5.0).length()
			if d <= 1.0:
				m.set_voxel(Vector3i(x, 0, z), DISH if d > 0.8 else DISH_DARK)
	for y in range(1, 6):
		for x in range(-5, 5):
			for z in range(-3, 3):
				var d := Vector3((x + 0.5) / 4.6, (y - 0.6) / 4.4, (z + 0.5) / 2.9).length()
				if d <= 1.0:
					m.set_voxel(Vector3i(x, y, z), ROAST_LIGHT if y > 3 and x < 2 else ROAST_DARK if y == 1 or z < -1 else ROAST)
	# Its wing along the near side.
	for x in range(-2, 2):
		m.set_voxel(Vector3i(x, 3, 2), ROAST_LIGHT if x < 1 else ROAST)
		m.set_voxel(Vector3i(x, 4, 1), ROAST_DARK)
	for z in [-2, 1]:
		m.set_voxel(Vector3i(4, 2, z), ROAST)
		m.set_voxel(Vector3i(5, 2, z), ROAST_DARK)
		m.set_voxel(Vector3i(6, 3, z), DOWN)
	for a: Vector2i in [Vector2i(-6, 1), Vector2i(-3, 3), Vector2i(1, 3), Vector2i(4, 2), Vector2i(-5, -3)]:
		for x in 2:
			for y in 2:
				for z in 2:
					m.set_voxel(Vector3i(a.x + x, 1 + y, a.y + z - 1), APPLE_LIGHT if y == 1 and x == 0 else APPLE)
	return m
