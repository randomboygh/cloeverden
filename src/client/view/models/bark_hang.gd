extends RefCounted
## Where a thing hung on the trunk of a tree is drawn and tapped: against the trunk's bark as it is drawn. Such a thing
## (one of a wall, Placed.ON_WALL: a note, a notice board, a wreath; a cup for its sap, Placed.ON_TRUNK; a light hung there, Placed.hang_of) keeps the cell
## beside the trunk's, its back at that cell's face, 4 pixels from the trunk's middle, while the bark of a grown trunk
## goes 2 to 17 pixels from it (WorldData.bark_at) and hid what hung there. `off` is how far from its cell the thing is
## drawn: Props keeps it for each (off_of, seat_hung) and PlanThings, SignLabels and WallMirrors go by it too. It is no
## part of the thing's record: it follows the trees as they stand, grown or felled since.

const Mat := preload("res://src/shared/content/materials.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")

const CELL := WorldData.CELL
## How far out of the bark the back of the thing is, in pixels: a tree is drawn up to half a pixel off its place (on the
## pixel grid) and a hair nearer the camera than it stands (TreeVolumes); the face of a note is a pixel out of its back.
const GAP := 0.15


## The way (Placed.SIDES) to the wall or the trunk thing `id` turned `turn` hangs on (a light: hung as `hang`), -1 for
## one that hangs on none.
static func side_of(id: String, turn: int, hang := Placed.HANG_NONE) -> int:
	if Placed.is_light_item(id):
		return hang - 1 if hang >= 1 and hang <= 4 else -1
	return posmod(turn, 4) if Placed.hangs_back(id) else -1


## The cells right behind the back of thing `id` hung in north-west cell `cell`, at each of its levels; none for one
## that hangs on no wall (side_of).
static func behind(placed, id: String, cell: Vector3i, turn: int, hang := Placed.HANG_NONE) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var side := side_of(id, turn, hang)
	if side < 0:
		return out
	var back: Vector3i = Placed.SIDES[side]
	if Placed.is_light_item(id):
		out.append(cell + back)
		return out
	var cells: Array[Vector3i] = placed.volume_of(id, cell, side)
	for c in cells:
		if not cells.has(c + back):
			out.append(c + back)
	return out


## How far from its cells thing `id` of north-west cell `cell`, turned `turn` (a light: hung as `hang`), is drawn
## (world units), its back out of the bark of the trunk behind it at its levels: Vector3.ZERO for one with no trunk
## there. On a trunk thinner than its cell it keeps the cell's face (nearer the bark a low crown would hide it), on a
## leaning one (a palm) it goes along with the lean; one with a wall behind it as well (a wide one) only comes out.
static func off(placed, id: String, cell: Vector3i, turn: int, hang := Placed.HANG_NONE) -> Vector3:
	var w = placed.world
	if w == null or w.trees.is_empty():
		return Vector3.ZERO
	var far := -INF
	var lean := Vector2.ZERO
	var trunks := 0
	var wall := false
	var back := Vector2.ZERO
	for b in behind(placed, id, cell, turn, hang):
		if not w.is_solid(b.x, b.y, b.z):
			continue
		var bark: PackedFloat32Array = w.bark_at(b)
		if bark.is_empty():
			wall = true
			continue
		var side: Vector3i = Placed.SIDES[side_of(id, turn, hang)]
		back = Vector2(side.x, side.z)
		var mid := Vector2(b.x + 0.5, b.z + 0.5)
		var levels: Array[float] = [float(b.y), b.y + 1.0]
		for i in range(0, bark.size(), 4):
			if bark[i] > b.y and bark[i] < b.y + 1.0:
				levels.append(bark[i])
		for h in levels:
			var ring := TreeLooks.ring_at(bark, h)
			far = maxf(far, ring.z - (Vector2(ring.x, ring.y) - mid).dot(back))
		var at := TreeLooks.ring_at(bark, b.y + 0.5)
		lean += Vector2(at.x, at.y) - mid
		trunks += 1
	if trunks == 0:
		return Vector3.ZERO
	lean = Vector2.ZERO if wall else lean / trunks
	var side_way := back.orthogonal()
	var out := maxf(far + GAP / TreeLooks.TEXELS_CELL - 0.5, minf(-lean.dot(back), 0.0))
	var to := side_way * lean.dot(side_way) - back * out
	return Vector3(to.x, 0.0, to.y) * CELL


## How far from its cells the thing or the light set down `e` is drawn (off).
static func off_of(placed, e: Dictionary) -> Vector3:
	return off(placed, e.item, e.cell, int(e.get("turn", 0)), Placed.hang_of(e))


## Whether the thing or the light set down `e` hangs on a tree's trunk (on its stump, on a piece of one standing).
static func on_trunk(placed, e: Dictionary) -> bool:
	var w = placed.world
	for b in behind(placed, e.item, e.cell, int(e.get("turn", 0)), Placed.hang_of(e)):
		if w.trees.has(Vector2i(b.x, b.z)) and w.get_cell(b.x, b.y, b.z) == Mat.LOG:
			return true
	return false
