extends RefCounted
## The model of a canvas hung on a wall (an item with `canvas_width`, Picture): its model (the
## bare linen against the wall, a voxel thick, tools/art/voxel_art.gd `canvas`) with its picture
## painted on the linen, a point a voxel, and a frame a voxel wide round it, a voxel proud of the
## linen (user 2026-12-16: thinner than at first), in the colour chosen (Picture.frame_colour). The
## frame stands out of the model's square by a voxel at the sides (the picture fills its cells),
## so it is drawn but takes no cell. Props keeps one per picture.

const Picture := preload("res://src/shared/game/picture.gd")

## The colour of bare linen (the model's own, tools/art/voxel_art.gd CANVAS).
const BARE := Color(0.86, 0.82, 0.72)
## How much lighter the frame's top is and darker its bottom than its face.
const FRAME_TOP := 0.22
const FRAME_LOW := 0.25
## The voxel layer (z, from the wall) of the linen's face, and how far the frame stands out.
const FACE := 0
const FRAME_OUT := 1
## How far a rug's fringe runs out of its ends, in voxels, and how much darker every other thread is.
const FRINGE_LONG := 2
const FRINGE_DARK := 0.12


## Model `m` of canvas `item` (not turned) with picture text `text` painted on and its frame.
static func painted(m, item: String, text: String):
	var size := Picture.size_of(item)
	var at := Picture.bottom_of(item)
	var out = m.get_script().new()
	for p: Vector3i in m.voxels:
		out.set_voxel(p, m.voxels[p], m.foliage.has(p))
	var pic := Picture.read(item, text)
	var points: PackedByteArray = pic.points
	if Picture.lies(item):
		return _rug(out, item, size, pic)
	var frame := Picture.frame_colour(item, pic.frame)
	for row in size.y:
		for x in size.x:
			# Row 0 is the picture's top.
			var c := Picture.colour_of(points[row * size.x + x], pic.dyes, BARE)
			out.set_voxel(Vector3i(x, at + size.y - 1 - row, FACE), c)
	for y in range(at - 1, at + size.y + 1):
		for x in range(-1, size.x + 1):
			if x >= 0 and x < size.x and y >= at and y < at + size.y:
				continue
			var c := frame.lightened(FRAME_TOP) if y == at + size.y else frame.darkened(FRAME_LOW) if y == at - 1 else frame
			for z in FRAME_OUT + 1:
				out.set_voxel(Vector3i(x, y, z), c)
	return out


## Model `out` of a woven rug (Picture.lies) of `size` points with picture `pic` (Picture.read)
## woven into its top face, row 0 at the far (north) edge, and a fringe at its short ends: every
## other thread two voxels long out of the model's square (drawn, takes no cell), in its
## `canvas_fringe` colour.
static func _rug(out, item: String, size: Vector2i, pic: Dictionary):
	var points: PackedByteArray = pic.points
	for row in size.y:
		for x in size.x:
			out.set_voxel(Vector3i(x, 0, row), Picture.colour_of(points[row * size.x + x], pic.dyes, BARE))
	var fringe := Picture.fringe_of(item)
	if fringe.a <= 0.0:
		return out
	# Along the long side the threads run, so the fringe is at the short ends.
	var across := size.x >= size.y
	var length := size.y if across else size.x
	for i in range(0, length, 2):
		var c := fringe if i % 4 == 0 else fringe.darkened(FRINGE_DARK)
		for k in FRINGE_LONG:
			if across:
				out.set_voxel(Vector3i(-1 - k, 0, i), c)
				out.set_voxel(Vector3i(size.x + k, 0, i), c)
			else:
				out.set_voxel(Vector3i(i, 0, -1 - k), c)
				out.set_voxel(Vector3i(i, 0, size.y + k), c)
	return out
