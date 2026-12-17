extends RefCounted
## Voxel models of the training things (backlog 2г item 13): the straw target for a bow, a sling or a thrown spear
## (prop `target`) and the straw dummy for blows (prop `dummy`). Called by `VoxelArt.prop`; one cell is 8 voxels,
## 16 a world unit, the front to the south (z grows to the viewer).

const VoxelModel := preload("res://src/client/view/voxel_model.gd")

const WOOD := Color(0.6, 0.44, 0.27)
const WOOD_DARK := Color(0.42, 0.3, 0.18)
const STRAW := Color(0.86, 0.74, 0.42)
const STRAW_LIGHT := Color(0.94, 0.84, 0.52)
const STRAW_DARK := Color(0.7, 0.57, 0.3)
const CORD := Color(0.4, 0.32, 0.22)
const SACK := Color(0.66, 0.52, 0.34)
const SACK_DARK := Color(0.52, 0.4, 0.26)
const STITCH := Color(0.22, 0.16, 0.12)
const PAINT_RED := Color(0.72, 0.2, 0.16)
const PAINT_WHITE := Color(0.9, 0.88, 0.8)
const PAINT_BLACK := Color(0.16, 0.15, 0.15)
const PAINT_BLUE := Color(0.25, 0.45, 0.72)
const PAINT_GOLD := Color(0.95, 0.78, 0.25)

## The middle of the target's face (voxels): Props could stick what hit it round here.
const TARGET_MIDDLE := Vector3(7.5, 15.5, 9.0)
## The target face's radius, in voxels.
const TARGET_RADIUS := 6.5


## A straw target on two by two cells, facing south: a round mat of coiled straw three voxels thick, leaning a little back,
## on two front legs and a back prop; the face painted in rings (`look` "plain": red rings on the straw,
## "bright": gold, red, blue, black and white).
static func target(look := "plain") -> VoxelModel:
	var m := VoxelModel.new()
	var mid := TARGET_MIDDLE
	# The legs: two in front, splayed, a prop behind them to the north.
	for y in range(0, 14):
		var spread := (13 - y) / 5
		m.set_voxel(Vector3i(3 - spread, y, 11), WOOD_DARK)
		m.set_voxel(Vector3i(12 + spread, y, 11), WOOD_DARK)
	for y in range(0, 16):
		m.set_voxel(Vector3i(7, y, 3 + y / 3), WOOD)
		m.set_voxel(Vector3i(8, y, 3 + y / 3), WOOD_DARK)
	# A crossbar the mat rests on.
	for x in range(1, 15):
		m.set_voxel(Vector3i(x, 9, 11), WOOD)
	# The mat: a disc in the x-y plane, three voxels deep (z 7..9) and its face at z 10 (leaning back: the top
	# a voxel further north).
	var r := TARGET_RADIUS
	for x in range(0, 16):
		for y in range(8, 24):
			var d := Vector2(x - mid.x, y - mid.y).length()
			if d > r:
				continue
			var back := 1 if y > mid.y + 2 else 0
			var coil := int(d * 1.6) % 3
			var straw: Color = [STRAW, STRAW_LIGHT, STRAW_DARK][coil]
			for z in range(7 - back, 10 - back):
				m.set_voxel(Vector3i(x, y, z), STRAW_DARK if d > r - 1.0 else straw)
			m.set_voxel(Vector3i(x, y, 10 - back), _face(look, d, r, straw))
	# A cord bound round the rim, top and bottom.
	for y in [int(mid.y + r), int(mid.y - r) + 1]:
		m.set_voxel(Vector3i(7, y, 10 if y < mid.y else 9), CORD)
		m.set_voxel(Vector3i(8, y, 10 if y < mid.y else 9), CORD)
	return m


## The colour of a target's face `d` voxels from its middle.
static func _face(look: String, d: float, r: float, straw: Color) -> Color:
	if look == "bright":
		if d < 1.2:
			return PAINT_GOLD
		if d < 2.4:
			return PAINT_RED
		if d < 3.6:
			return PAINT_BLUE
		if d < 4.8:
			return PAINT_BLACK
		if d < r - 0.6:
			return PAINT_WHITE
		return STRAW_DARK
	if d < 1.2:
		return PAINT_RED
	if d > 2.4 and d < 3.4:
		return PAINT_RED
	if d > 4.8 and d < 5.6:
		return PAINT_RED
	return STRAW_DARK if d > r - 0.6 else straw


## A straw dummy on one cell, facing south, a little taller than a man: a post on a cross foot, a body of a sack
## stuffed with straw bound with cord at the waist and the neck, a crossbar through the shoulders for arms with
## straw tufts at its ends, a round sack head with a stitched face.
static func dummy() -> VoxelModel:
	var m := VoxelModel.new()
	# The foot.
	for i in range(0, 8):
		for k in range(3, 5):
			m.set_voxel(Vector3i(i, 0, k), WOOD_DARK)
			m.set_voxel(Vector3i(k, 0, i), WOOD_DARK)
	# The post, showing under the body.
	for y in range(1, 5):
		for x in range(3, 5):
			for z in range(3, 5):
				m.set_voxel(Vector3i(x, y, z), WOOD if (x + z) % 2 == 0 else WOOD_DARK)
	# The body: a sack round the post, from the hips to the shoulders, wider above the waist.
	for y in range(4, 13):
		var lo := 2 if y < 8 else 1
		for x in range(lo, 8 - lo):
			for z in range(2, 6):
				var c := SACK if (x * 3 + y * 5 + z) % 7 != 0 else SACK_DARK
				if (x == lo or x == 7 - lo) and z == 5:
					c = SACK_DARK
				m.set_voxel(Vector3i(x, y, z), c)
	# Straw out under the body.
	for x in [2, 4, 5]:
		m.set_voxel(Vector3i(x, 3, 5), STRAW)
	m.set_voxel(Vector3i(3, 3, 2), STRAW_DARK)
	# A cord at the waist.
	for x in range(2, 6):
		m.set_voxel(Vector3i(x, 7, 5), STITCH)
		m.set_voxel(Vector3i(x, 7, 2), STITCH)
	# The arms: a crossbar through the shoulders, straw tufts hanging at its ends.
	for x in range(0, 8):
		m.set_voxel(Vector3i(x, 11, 4), WOOD_DARK)
		m.set_voxel(Vector3i(x, 11, 3), WOOD)
	for e: int in [0, 7]:
		for y in range(8, 11):
			m.set_voxel(Vector3i(e, y, 3), STRAW if y > 8 else STRAW_DARK)
			m.set_voxel(Vector3i(e, y, 4), STRAW_LIGHT if y == 10 else STRAW)
	# The neck, bound with cord.
	for x in range(3, 5):
		for z in range(3, 5):
			m.set_voxel(Vector3i(x, 13, z), CORD)
	# The head: a sack ball.
	for x in range(1, 7):
		for y in range(14, 20):
			for z in range(1, 7):
				var d := Vector3(x - 3.5, y - 16.5, z - 3.5).length()
				if d <= 2.9:
					m.set_voxel(Vector3i(x, y, z), STRAW_LIGHT * 0.92 if (x + y + z) % 5 != 0 else SACK)
	# The stitched face on the front: two eyes and a short seam for a mouth.
	for p: Vector3i in [Vector3i(2, 17, 6), Vector3i(5, 17, 6), Vector3i(3, 15, 6), Vector3i(4, 15, 6)]:
		m.set_voxel(p, STITCH)
	# A straw tuft on top where the sack is tied.
	m.set_voxel(Vector3i(3, 19, 3), STRAW)
	m.set_voxel(Vector3i(4, 20, 4), STRAW_LIGHT)
	m.set_voxel(Vector3i(3, 20, 3), STRAW_DARK)
	return m
