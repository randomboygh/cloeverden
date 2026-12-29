extends RefCounted
## The model of a trophy board hung on a wall (an item with `trophy_board`, backlog 2г item 16): its varnished
## wooden shield and brass plate (the item's model, tools/art/voxels/voxel_art.gd `trophy_board`) with the trophy fish
## (Placed.trophy_of) mounted on it, seen from the side, its head to the east, in the colours of its own model
## (the back, the belly and the fins of VoxelArt._fish). A beast's trophy has a model of its own for the board
## (`<model>_mounted`, VoxelTrophyArt), flat, stood up over the plate. Props keeps one per kind of trophy.

const Items := preload("res://src/shared/content/items.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const CardMini := preload("res://src/client/common/card_mini.gd")

## The fish seen from the side, a letter a voxel, its top row first, its head to the right: B its back, b its belly,
## f a fin, e its eye, g the dark of its gills.
const SHAPE := [
	"......ff.....",
	"f...BBBBBB...",
	"ffBBBBBBBgBe.",
	"ffbbbbbbbgbbB",
	"f...bbbbbbb..",
	"......f.f....",
]
## Where the fish's top-left voxel goes on the board (x, the voxel level of its top row), and how far out of the
## shield's face it stands (z).
const AT := Vector2i(2, 10)
const OUT := 2
## The level of a beast's trophy's foot, over the plate, and the middle of the board across.
const FOOT := 4
const MIDDLE := 8
const MOUNTED := "_mounted"
const EYE := Color(0.06, 0.06, 0.06)
## The board's rim and plate are of the metal of the trophy's grade (Specimens, CardMini.FRAMES): which of the item's own
## voxels they are, and the letters of the metal for the rim's top, its sides, its foot and the plate.
const RIM_Z := 1
const PLATE_Z := 2
const METAL := ["w", "l", "m", "l"]
## The stones of a gem's rim, one after another round it.
const STONES := ["1", "2", "3"]


## Model `m` of a trophy board (not turned) with fish `fish` (its item id, "" none) of grade `grade` mounted on it.
static func mounted(m, fish: String, grade := 0):
	if fish == "" or not Items.has(fish):
		return m
	var beast = VoxelProps.of_item(Items.get_item(fish), true, MOUNTED)
	if beast != null:
		return _beast(m, beast, grade)
	var w = VoxelProps.drop(Items.get_item(fish))
	if w == null:
		return m
	# The colours of the fish as it lies (VoxelArt._fish: back at z -1, belly at z 1, the tail's fin at x -4).
	var back: Color = w.voxels.get(Vector3i(0, 0, -1), Color(0.4, 0.45, 0.3))
	var belly: Color = w.voxels.get(Vector3i(0, 0, 1), back.lightened(0.3))
	var fin: Color = w.voxels.get(Vector3i(-4, 0, 0), back.darkened(0.2))
	var colours := {"B": back, "b": belly, "f": fin, "e": EYE, "g": back.darkened(0.35)}
	var out = _board(m, grade)
	for row in SHAPE.size():
		var line: String = SHAPE[row]
		for x in line.length():
			var c: String = line[x]
			if colours.has(c):
				out.set_voxel(Vector3i(AT.x + x, AT.y - row, OUT), colours[c])
	return out


## Board `m` with the flat model `w` of a beast's trophy stood up on it.
static func _beast(m, w, grade: int):
	var lo := 1 << 20
	var hi := -(1 << 20)
	var low := -(1 << 20)
	for p: Vector3i in w.voxels:
		lo = mini(lo, p.x)
		hi = maxi(hi, p.x)
		low = maxi(low, p.z)
	var out = _board(m, grade)
	for p: Vector3i in w.voxels:
		out.set_voxel(Vector3i(MIDDLE - (hi - lo + 1) / 2 + p.x - lo, FOOT + low - p.z, OUT), w.voxels[p])
	return out


## A copy of board `m`, its rim and plate of the metal of grade `grade`.
static func _board(m, grade: int):
	var out = m.get_script().new()
	for p: Vector3i in m.voxels:
		out.set_voxel(p, m.voxels[p], m.foliage.has(p))
	if grade > 0:
		_trim(out, grade)
	return out


## The rim and the plate of board `m` in the metal of grade `grade`: lit from above, a gem's set with stones.
static func _trim(m, grade: int) -> void:
	var colours: Dictionary = CardMini.FRAMES[grade].colours
	var metal: Array = METAL.map(func(k: String) -> Color: return Color(colours.get(k, colours.l)))
	var face := {}
	for p: Vector3i in m.voxels:
		if p.z == RIM_Z:
			face[Vector2i(p.x, p.y)] = true
	for p: Vector3i in m.voxels.keys():
		var at := Vector2i(p.x, p.y)
		if p.z == PLATE_Z:
			m.set_voxel(p, metal[3])
			continue
		if p.z != RIM_Z:
			continue
		var up: bool = not face.has(at + Vector2i(0, 1))
		var down: bool = not face.has(at - Vector2i(0, 1))
		if not (up or down or not face.has(at + Vector2i(1, 0)) or not face.has(at - Vector2i(1, 0))):
			continue
		var c: Color = metal[0] if up else metal[2] if down else metal[1]
		if colours.has("1") and (at.x * 3 + at.y * 5) % 7 == 0:
			c = Color(colours[STONES[(at.x + at.y) % STONES.size()]])
		m.set_voxel(p, c)
