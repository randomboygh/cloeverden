extends RefCounted
## Voxel models of the insect net bundle (backlog 2г item 12, content/animals/insects): the insects caught with
## the net, each lying flat as a drop and pinned in a case on a wall (InsectCase, src/client/view/models/insect_case.gd),
## the net lying on the ground, and the case's bare cork back. Called by `VoxelArt.prop` and `VoxelArt.drop`;
## one cell is 8 voxels, the north at z 0 (z grows to the viewer). An insect is drawn as rows of letters (INSECTS,
## seen from above, its head to the north), a voxel a letter, in its own colours (INK).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## Each insect's picture seen from above, its head at the top: rows of letters of INK (`.` is empty), all
## INSECT_SIZE across and down; and the letters' colours of that insect.
const INSECT_SIZE := Vector2i(7, 6)
const INSECTS := {
	# Cabbage white: white wings with black tips and a black spot on each forewing.
	"butterfly_white": [{"L": "f4f2ea", "M": "dcdad0", "D": "b4b2aa", "k": "2e2a28", "b": "3a3430"}, [
		"kLM.MLk",
		"MLMbMLM",
		"DkMbMkD",
		".DMbMD.",
		".MDbDM.",
		"..D.D..",
	]],
	# Brimstone: lemon wings, an orange dot in the middle of each.
	"butterfly_yellow": [{"L": "fbec8a", "M": "eed35a", "D": "c8a83a", "o": "e88a2c", "b": "4a3a22"}, [
		"LLM.MLL",
		"MLMbMLM",
		"DMobMoD",
		".DMbMD.",
		".MDbDM.",
		"..D.D..",
	]],
	# Small tortoiseshell: orange wings, black blotches along the front edge, a dark hind border.
	"butterfly_orange": [{"L": "f8b265", "M": "e08243", "D": "a4512e", "k": "2a1c18", "y": "f2d27a", "b": "2a1c18"}, [
		"kyk.kyk",
		"MkMbMkM",
		"LMLbLML",
		".MMbMM.",
		".kDbDk.",
		"..k.k..",
	]],
	# Common blue: sky-blue wings with a pale edge.
	"butterfly_blue": [{"L": "a6c4f4", "M": "6a8ad8", "D": "3c5aac", "w": "eef2fa", "b": "263050"}, [
		"wLM.MLw",
		"MLMbMLM",
		"DMMbMMD",
		".DMbMD.",
		".MDbDM.",
		"..w.w..",
	]],
	# Purple emperor: dark purple wings with a white band across.
	"butterfly_purple": [{"L": "c47cd8", "M": "8a40a6", "D": "5a2a70", "w": "f2eef4", "b": "2a1838"}, [
		"DLM.MLD",
		"MMMbMMM",
		"wwMbMww",
		".DwbwD.",
		".MDbDM.",
		"..D.D..",
	]],
	# Ladybird: a round red back with black spots and a black head.
	"ladybird": [{"R": "f06c54", "r": "d0383e", "d": "9a2232", "k": "221818"}, [
		"..kkk..",
		".Rrkrr.",
		"rkRkrkr",
		"rrrkrrd",
		".rkkkd.",
		"..ddd..",
	]],
	# Stag beetle: great dark antlers and a chestnut back.
	"stag_beetle": [{"B": "b07a48", "b": "8a5a30", "d": "5e3c20", "k": "241a14"}, [
		"k.....k",
		".k...k.",
		"..kkk..",
		".BbdbB.",
		".bBdbd.",
		"..bdd..",
	]],
	# Rose chafer: a shining green back.
	"rose_chafer": [{"G": "9ed85a", "g": "5c9a2c", "d": "3a6a1c", "w": "e8f4c8", "k": "1c2a14"}, [
		"..kkk..",
		".gGwGg.",
		"gGgdgGg",
		"ggGdGgd",
		".gGdgd.",
		"..ddd..",
	]],
	# Grasshopper: a long green body, its jumping legs folded along it.
	"grasshopper": [{"G": "a8d860", "g": "6ea838", "d": "40702a", "k": "2a3a18"}, [
		"...G...",
		"..gGg..",
		"d.gGg.d",
		".dgGgd.",
		"..dgd..",
		".d.g.d.",
	]],
	# Dragonfly: four clear wings across a long blue body.
	"dragonfly": [{"W": "d8ecf4", "w": "a8c8dc", "b": "3a78b0", "B": "6aa8d8", "e": "1e4878"}, [
		"..eBe..",
		"WWwbwWW",
		".Wwbw..",
		"WWwbwWW",
		"...b...",
		"...b...",
	]],
}

## The net: an ash pole and a willow hoop with a pale linen bag.
const POLE := Color(0.6, 0.44, 0.27)
const POLE_DARK := Color(0.46, 0.32, 0.19)
const HOOP := Color(0.5, 0.36, 0.2)
const MESH := Color(0.88, 0.85, 0.76)
const MESH_SHADE := Color(0.74, 0.71, 0.62)

## A case (an item with `pins`): its cork back (InsectCase draws the insects and the frame on it): the back is
## `pins_across` × (`pins` / `pins_across`) places of SLOT voxels each, plus a voxel at its top, at the voxel
## level CASE_AT.
const CORK := Color(0.82, 0.72, 0.54)
const SLOT := Vector2i(8, 7)
const CASE_AT := 4


## Insect `id` lying flat on the ground (a drop), centred; null for no such insect.
static func insect(id: String) -> VoxelModel:
	if not INSECTS.has(id):
		return null
	var m := VoxelModel.new()
	var ink: Dictionary = INSECTS[id][0]
	var rows: Array = INSECTS[id][1]
	for z in rows.size():
		var row: String = rows[z]
		for x in row.length():
			if row[x] != ".":
				m.set_voxel(Vector3i(x, 0, z), Color(ink[row[x]]))
	return m


## The net lying flat: the pole along x, the hoop at its east end with the bag inside, a shade at its bottom.
static func net() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-11, 3):
		m.set_voxel(Vector3i(x, 0, 0), POLE_DARK if x % 4 == 0 or x == -11 else POLE)
	var ring := [Vector2i(3, 0), Vector2i(4, -1), Vector2i(5, -2), Vector2i(6, -2), Vector2i(7, -2), Vector2i(8, -1),
		Vector2i(9, 0), Vector2i(8, 1), Vector2i(7, 2), Vector2i(6, 2), Vector2i(5, 2), Vector2i(4, 1)]
	for p: Vector2i in ring:
		m.set_voxel(Vector3i(p.x, 1, p.y), HOOP)
	for x in range(4, 9):
		for z in range(-1, 2):
			if not (x == 4 or x == 8) or z == 0:
				m.set_voxel(Vector3i(x, 0, z), MESH_SHADE if (x + z) % 2 == 0 else MESH)
	return m


## The back of case `item` (its record): cork a voxel thick against the wall (north), the places of its insects
## on it; the frame and the insects are put on in the game (InsectCase).
static func insect_case(item: Dictionary) -> VoxelModel:
	var m := VoxelModel.new()
	var size := case_size(item)
	for y in size.y:
		for x in size.x:
			m.set_voxel(Vector3i(x, CASE_AT + y, 0), CORK * (0.95 if (x * 7 + y * 3) % 5 == 0 else 1.0))
	return m


## The back of case `item` in voxels: its places and a voxel over them.
static func case_size(item: Dictionary) -> Vector2i:
	var across := maxi(1, int(item.get("pins_across", 1)))
	var rows := ceili(float(item.get("pins", 0)) / across)
	return Vector2i(across * SLOT.x, rows * SLOT.y + 1)
