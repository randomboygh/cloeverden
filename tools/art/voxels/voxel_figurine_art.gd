extends RefCounted
## Voxel models of the carved figurines (backlog 2г item 14, the "Carved figurines" bundle of "Tools"): little
## beasts and people cut of a log with a knife, set on a table or on the figurines' shelf (`on_table`), and that
## shelf (prop `figurine_shelf`). Called by `VoxelArt.prop` and `VoxelArt.drop`; one cell is 8 voxels, the north
## at z 0 (z grows to the viewer). A figurine is drawn from a side view (FIGURES: rows from the top, a letter a
## voxel, its depth and colour by PARTS); the beasts face west, people the viewer.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## Carved lime wood, pale, and the burnt marks of the eyes, noses and hooves; each figure is cut of its own wood
## (FIGURES), so they tell apart on a shelf.
const WOOD := Color(0.84, 0.68, 0.46)
const BURNT := Color(0.2, 0.13, 0.08)
## The shelf's wood (the bookcase's, VoxelArt furniture): darker than the figurines, so they stand out on it.
const SHELF := Color(0.49, 0.35, 0.21)
const SHELF_BACK := Color(0.27, 0.18, 0.1)
## How deep the shelf is from its back at the cell's north edge: a figurine (three deep about z 4) stands flush with
## its boards' front, so the board over it hides nothing of it.
const SHELF_DEPTH := 6

## The levels the shelf bears things at (its board tops; the item's `tabletop` and `shelves`): the floor board,
## the middle board and the top.
const SHELF_LEVELS := [1, 9, 17]

## What each letter of a figure is: [the z the voxels take (the middle at 4), how dark against the figure's wood
## (1 the wood itself), how it is marked: "" none, "eye" burnt on both sides of the head, "face" burnt only at the
## front (people's eyes), "burnt" burnt through].
## b body, three deep; w wide body, five deep; h thin (ears, tails, antlers, hands), one deep; l legs, a near and
## a far one; m dark wood (a mane, hair, a belt), three deep; d a dark thin part; e an eye; E eyes on the face; n a
## burnt nose or hoof, one deep; N a burnt part three deep.
const PARTS := {
	"b": [[3, 4, 5], 1.0, ""],
	"w": [[2, 3, 4, 5, 6], 1.0, ""],
	"h": [[4], 1.0, ""],
	"l": [[3, 5], 0.86, ""],
	"m": [[3, 4, 5], 0.62, ""],
	"d": [[4], 0.62, ""],
	"e": [[3, 4, 5], 1.0, "eye"],
	"E": [[3, 4, 5], 1.0, "face"],
	"n": [[4], 1.0, "burnt"],
	"N": [[3, 4, 5], 1.0, "burnt"],
}

## The figures by model name: their wood and rows from the top down, a letter a voxel from x 0 (west).
const FIGURES := {
	"figurine_hare": [WOOD, [
		"..hh....",
		"..h.h...",
		".bbb....",
		"nebb.bb.",
		"..bbbbbh",
		"..bbbbb.",
		"..l..ll.",
	]],
	"figurine_duck": [Color(0.9, 0.78, 0.56), [
		".bb.....",
		"nebb....",
		"..b.....",
		"..bbbbbh",
		"..bbbbb.",
		"...bbb..",
	]],
	"figurine_horse": [Color(0.78, 0.6, 0.4), [
		".hm.....",
		"bbm.....",
		"ebbm....",
		"n.bbbbbd",
		"..bbbbbd",
		"..l..l.d",
		"..n..n..",
	]],
	"figurine_person": [WOOD, [
		"..mmm...",
		"..EbE...",
		".bbbbb..",
		".hmmmh..",
		"..bbb...",
		"..b.b...",
		"..n.n...",
	]],
	"figurine_fox": [Color(0.82, 0.5, 0.3), [
		".h.h....",
		".bbb....",
		"nebb....",
		"..bbbbb.",
		"..bbbbbh",
		"..l..lhh",
		"..n..n.d",
	]],
	"figurine_deer": [Color(0.74, 0.56, 0.36), [
		"h.h.....",
		".hh.....",
		".bb.....",
		"nebbbbbh",
		"..bbbbb.",
		"..l..l..",
		"..n..n..",
	]],
	"figurine_bear": [Color(0.55, 0.38, 0.24), [
		"..h.....",
		".bbw....",
		"Nebww...",
		"..wwwwww",
		"..wwwwww",
		"..ll.ll.",
	]],
}


## The figurine `model` as it lies on the ground, centred (VoxelArt.drop), null for a name not drawn here.
static func figurine(model: String):
	if not FIGURES.has(model):
		return null
	var wood: Color = FIGURES[model][0]
	var rows: Array = FIGURES[model][1]
	var width := 0
	for row: String in rows:
		for x in row.length():
			if row[x] != ".":
				width = maxi(width, x + 1)
	var m := VoxelModel.new()
	for i in rows.size():
		var y: int = rows.size() - 1 - i
		var row: String = rows[i]
		for x in row.length():
			var part: Array = PARTS.get(row[x], [])
			if part.is_empty():
				continue
			for z: int in part[0]:
				var c: Color = wood * float(part[1])
				var mark: String = part[2]
				if mark == "burnt" or z != 4 and (mark == "eye" or mark == "face" and z == 5):
					c = BURNT
				elif (x * 3 + y * 5 + z) % 7 == 0:
					c = c * 0.9
				elif i == 0 or rows[i - 1].length() <= x or rows[i - 1][x] == ".":
					c = c * 1.1
				m.set_voxel(Vector3i(x - width / 2, y, z - 4), c)
	return m


## The figurines' shelf on one cell, facing south, SHELF_DEPTH deep from the cell's north edge: a dark back between
## two posts (no sides, so a figurine as wide as the cell shows whole), three boards (the floor one, one in the middle, the top a voxel wider at the front) with a
## darker front edge; it bears a figurine on each (SHELF_LEVELS).
static func shelf() -> VoxelModel:
	var m := VoxelModel.new()
	var top: int = SHELF_LEVELS[-1]
	for y in top:
		for x in 8:
			m.set_voxel(Vector3i(x, y, 0), SHELF_BACK * (0.9 if (x + y / 3) % 3 == 0 else 1.0))
		for x in [0, 7]:
			for z in range(0, 2):
				m.set_voxel(Vector3i(x, y, z), SHELF * (1.0 if (y + z) % 5 != 0 else 0.92))
	for level: int in SHELF_LEVELS:
		var y := level - 1
		var front := SHELF_DEPTH + (1 if y == top - 1 else 0)
		for z in front:
			for x in 8:
				var c := SHELF * (1.12 if y == top - 1 else 1.0)
				if z == front - 1:
					c = SHELF * 0.8
				m.set_voxel(Vector3i(x, y, z), c)
	return m
