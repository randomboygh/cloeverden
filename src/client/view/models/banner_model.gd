extends RefCounted
## The cloth of a banner (an item with `banner`, backlog 2г item 26) as the wind waves it: its picture (Picture, a
## point a voxel) a voxel thick, laid along x from the pole (x 0 at the pole, y 0 its top row, the picture's top),
## each column of points pushed across the cloth (z) by a wave that runs from the pole to the free end and grows
## towards it, and the free end sagging. Drawn in WAVES strengths (still air, a breeze, a gale) of FRAMES phases each;
## GardenDecor hangs them from the pole's top, turns them downwind and shows the phase the time has come to.

const Picture := preload("res://src/shared/game/people/picture.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")

## The colour of bare cloth (the canvases' linen, PaintingModel.BARE).
const BARE := Color(0.86, 0.82, 0.72)
## The phases of a wave drawn, the strengths, and for each strength: the share of its length the cloth reaches out
## (in still air it hangs in folds by the pole), how far the free end swings across (voxels), how many waves the
## cloth holds along it, and how far its free end sags (voxels).
const FRAMES := 12
const WAVES := 3
const REACH := [0.45, 0.85, 1.0]
const SWING := [1.6, 1.6, 2.4]
const ALONG := [1.4, 0.9, 1.3]
const SAG := [4.0, 2.0, 0.0]
## How much darker a column turned away from the light (where the wave falls back) is drawn.
const FOLD_DARK := 0.14

## The frames drawn, by item and picture text: [strength * FRAMES + phase] → VoxelModel, null not drawn yet.
static var _drawn := {}


## The cloth of banner `item` painted with picture text `text` at wave strength `s` (0 still .. WAVES - 1 a gale) and
## phase `f` (0 .. FRAMES - 1), drawn the first time it is asked for: all 36 at once stop a frame.
static func frame(item: String, text: String, s: int, f: int) -> VoxelModel:
	var key := item + "|" + text
	if not _drawn.has(key):
		if _drawn.size() > 64:
			_drawn.clear()
		var none := []
		none.resize(WAVES * FRAMES)
		_drawn[key] = none
	var i := s * FRAMES + f
	if _drawn[key][i] == null:
		_drawn[key][i] = _waved(item, text, s, f)
	return _drawn[key][i]


static func _waved(item: String, text: String, s: int, f: int) -> VoxelModel:
	var size := Picture.size_of(item)
	var pic := Picture.read(item, text)
	var points: PackedByteArray = pic.points
	var m := VoxelModel.new()
	# Whole where its pole is in the view in layers (Props).
	m.marks = ChunkMesher.ROOM_VOXEL
	var phase := TAU * f / FRAMES
	var swing: float = SWING[s]
	var along: float = ALONG[s]
	var sag: float = SAG[s]
	var reach: float = REACH[s]
	for x in size.x:
		var share := float(x + 1) / size.x
		var angle := TAU * along * share - phase
		var z := roundi(sin(angle) * swing * share)
		var down := roundi(sag * share * share)
		# The slope of the wave there: the side falling back from the light is a little darker.
		var dark := FOLD_DARK if cos(angle) * swing * share < -0.35 else 0.0
		for row in size.y:
			var c := Picture.colour_of(points[row * size.x + x], pic.dyes, BARE)
			m.set_voxel(Vector3i(floori(x * reach), -row - down, z), c.darkened(dark))
	return m
