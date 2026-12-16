extends RefCounted
## The model of a canvas hung on a wall (an item with `canvas_width`, Picture): its model (the
## stretcher and the bare linen, tools/art/voxel_art.gd `canvas`) with its picture painted on
## the linen's front, a point a voxel, and a plank frame a voxel wide round it, a voxel proud of
## the linen. The frame stands out of the model's square by a voxel at the sides (the picture
## fills its cells), so it is drawn but takes no cell. Props keeps one per picture.

const Picture := preload("res://src/shared/game/picture.gd")

## The colour of bare linen (the model's own, tools/art/voxel_art.gd CANVAS).
const BARE := Color(0.86, 0.82, 0.72)
## The frame's planks: its face, lighter along the top, darker along the bottom.
const FRAME := Color(0.36, 0.22, 0.13)
const FRAME_TOP := Color(0.47, 0.3, 0.18)
const FRAME_LOW := Color(0.27, 0.16, 0.1)
## The voxel layer (z, from the wall) of the linen's face, and how far the frame stands out.
const FACE := 1
const FRAME_OUT := 2


## Model `m` of canvas `item` (not turned) with picture text `text` painted on and its frame.
static func painted(m, item: String, text: String):
	var size := Picture.size_of(item)
	var at := Picture.bottom_of(item)
	var out = m.get_script().new()
	for p: Vector3i in m.voxels:
		out.set_voxel(p, m.voxels[p], m.foliage.has(p))
	var pic := Picture.read(item, text)
	var points: PackedByteArray = pic.points
	for row in size.y:
		for x in size.x:
			# Row 0 is the picture's top.
			var c := Picture.colour_of(points[row * size.x + x], pic.dyes, BARE)
			out.set_voxel(Vector3i(x, at + size.y - 1 - row, FACE), c)
	for y in range(at - 1, at + size.y + 1):
		for x in range(-1, size.x + 1):
			if x >= 0 and x < size.x and y >= at and y < at + size.y:
				continue
			var c := FRAME_TOP if y == at + size.y else FRAME_LOW if y == at - 1 else FRAME
			for z in FRAME_OUT + 1:
				out.set_voxel(Vector3i(x, y, z), c)
	return out
