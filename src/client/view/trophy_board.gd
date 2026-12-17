extends RefCounted
## The model of a trophy board hung on a wall (an item with `trophy_board`, backlog 2г item 16): its varnished
## wooden shield and brass plate (the item's model, tools/art/voxel_art.gd `trophy_board`) with the trophy fish
## (Placed.trophy_of) mounted on it, seen from the side, its head to the east, in the colours of its own model
## (the back, the belly and the fins of VoxelArt._fish). Props keeps one per kind of fish.

const Items := preload("res://src/shared/content/items.gd")
const VoxelProps := preload("res://src/client/view/voxel_props.gd")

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
const EYE := Color(0.06, 0.06, 0.06)


## Model `m` of a trophy board (not turned) with fish `fish` (its item id, "" none) mounted on it.
static func mounted(m, fish: String):
	if fish == "" or not Items.has(fish):
		return m
	var w = VoxelProps.drop(Items.get_item(fish))
	if w == null:
		return m
	# The colours of the fish as it lies (VoxelArt._fish: back at z -1, belly at z 1, the tail's fin at x -4).
	var back: Color = w.voxels.get(Vector3i(0, 0, -1), Color(0.4, 0.45, 0.3))
	var belly: Color = w.voxels.get(Vector3i(0, 0, 1), back.lightened(0.3))
	var fin: Color = w.voxels.get(Vector3i(-4, 0, 0), back.darkened(0.2))
	var colours := {"B": back, "b": belly, "f": fin, "e": EYE, "g": back.darkened(0.35)}
	var out = m.get_script().new()
	for p: Vector3i in m.voxels:
		out.set_voxel(p, m.voxels[p], m.foliage.has(p))
	for row in SHAPE.size():
		var line: String = SHAPE[row]
		for x in line.length():
			var c: String = line[x]
			if colours.has(c):
				out.set_voxel(Vector3i(AT.x + x, AT.y - row, OUT), colours[c])
	return out
