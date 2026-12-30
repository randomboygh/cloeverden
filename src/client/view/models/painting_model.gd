extends RefCounted
## The model of a canvas hung on a wall (an item with `canvas_width`, Picture): its model (the
## bare linen against the wall, a voxel thick, tools/art/voxels/voxel_art.gd `canvas`) with its picture
## painted on the linen, a point a voxel, and a frame a voxel wide round it, a voxel proud of the
## linen (user 2026-12-16: thinner than at first), in the colour chosen (Picture.frame_colour). The
## frame stands out of the model's square by a voxel at the sides (the picture fills its cells),
## so it is drawn but takes no cell. Props keeps one per picture.

const Picture := preload("res://src/shared/game/people/picture.gd")

## The colour of bare linen (the model's own, tools/art/voxels/voxel_art.gd CANVAS).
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
	for row in size.y:
		for x in size.x:
			# Row 0 is the picture's top.
			var c := Picture.colour_of(points[row * size.x + x], pic.dyes, BARE)
			out.set_voxel(Vector3i(x, at + size.y - 1 - row, FACE), c)
	if Picture.is_rug(item):
		# A rug hung on a wall (user's pick 6Б): its fringe hangs at its short ends, no frame.
		var top := at + size.y - 1
		_fringe(out, item, size, func(i: int, k: int, far: bool) -> Vector3i: return Vector3i(size.x + k if far else -1 - k, top - i, FACE),
			func(i: int, k: int, far: bool) -> Vector3i: return Vector3i(i, top + 1 + k if far else at - 1 - k, FACE))
		return out
	var frame := Picture.frame_colour(item, pic.frame)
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
## `canvas_fringe` colour (_fringe); a mosaic tile's pebbles so too, with none. Hung on a wall a rug has the same fringe and no frame.
static func _rug(out, item: String, size: Vector2i, pic: Dictionary):
	var points: PackedByteArray = pic.points
	for row in size.y:
		for x in size.x:
			out.set_voxel(Vector3i(x, 0, row), Picture.point_colour(item, points[row * size.x + x], pic.dyes, Vector2i(x, row), BARE))
	_fringe(out, item, size, func(i: int, k: int, far: bool) -> Vector3i: return Vector3i(size.x + k if far else -1 - k, 0, i),
		func(i: int, k: int, far: bool) -> Vector3i: return Vector3i(i, 0, size.y + k if far else -1 - k))
	return out


## The fringe of rug `item` of `size` points put on model `out`: along the long side the threads run,
## so it is at the short ends, every other thread FRINGE_LONG voxels out of the rug. `side_at` (a row
## `i`, a voxel `k` out, the far end or the near one) places a thread of the side ends (a rug wider
## than long), `end_at` (a column) of the top and bottom ends.
static func _fringe(out, item: String, size: Vector2i, side_at: Callable, end_at: Callable) -> void:
	var fringe := Picture.fringe_of(item)
	if fringe.a <= 0.0:
		return
	var across := size.x >= size.y
	var length := size.y if across else size.x
	for i in range(0, length, 2):
		var c := fringe if i % 4 == 0 else fringe.darkened(FRINGE_DARK)
		for k in FRINGE_LONG:
			for far in [false, true]:
				out.set_voxel(side_at.call(i, k, far) if across else end_at.call(i, k, far), c)
