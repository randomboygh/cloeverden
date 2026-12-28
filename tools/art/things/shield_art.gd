extends RefCounted
## The sheets of the shields held (tools/art/make_sprites.gd saves them as sprites/held/<sprite>.png): a row for each
## direction of the player's sheet as held in the right hand, two columns: hanging at the side, raised before the body
## (`guard`, PlayerMoves). A shield is drawn from its face (FACES), 8 pixels wide; turned away it is the same with fewer
## columns, from its edge three wide, from inside the boards with the strap (BACK). Not loaded by the game.

const Figure := preload("res://src/client/view/figures/figure.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## The colours of the letters: R r the rim lit and shaded, L M D the face lit, plain and shaded, B b the boss, S its shine;
## w W the wood inside, k the strap.
const INK := {
	"wicker_shield": {"R": "a77850", "r": "6b4a2c", "L": "e2c48c", "M": "c39c64", "D": "8f6c3c", "B": "a77850", "b": "6b4a2c", "S": "e2c48c"},
	"wooden_shield": {"R": "b08a5c", "r": "5a3b22", "L": "b47e50", "M": "94643e", "D": "6e4629", "B": "c3c8cc", "b": "777d86", "S": "eef2f4"},
	"copper_shield": {"R": "ecad72", "r": "8c4a26", "L": "e2955c", "M": "c0703a", "D": "94502c", "B": "fdd9a4", "b": "a85c30", "S": "fff0d0"},
	"bronze_shield": {"R": "f0cc70", "r": "7d4c19", "L": "dbab4c", "M": "b47d2e", "D": "85581c", "B": "f6dc94", "b": "94601f", "S": "fff4c8"},
	"iron_shield": {"R": "a8b2c2", "r": "464f68", "L": "7a5338", "M": "5e3d28", "D": "44291a", "B": "c6d0dc", "b": "5c667c", "S": "eef4fa"},
	"steel_shield": {"R": "e0f0fa", "r": "3a5a80", "L": "9cc4de", "M": "6c98bc", "D": "47709a", "B": "f0faff", "b": "3a5a80", "S": "ffffff"},
}
const WOOD := {"w": "84593a", "W": "a77850", "k": "3e2a1c"}
const FACES := {
	# Willow rods round a frame, over and under by turns.
	"wicker_shield": ["..RRRR..", ".RLDLDr.", "RDLDLDLr", "RLDLDLDr", "RDLDLDLr", "RLDLDLDr", ".RLDLDr.", "..rrrr.."],
	# Boards side by side in a wooden rim, a stone boss.
	"wooden_shield": ["..RRRR..", ".RLDMDr.", "RLLDMDMr", "RLLSBDMr", "RLLBbDMr", "RLLDMDMr", ".RLDMDr.", "..rrrr.."],
	# Beaten copper with a raised middle.
	"copper_shield": ["..RRRR..", ".RLLMMr.", "RLSMMMDr", "RLMBbMDr", "RMMbbMDr", "RMMMMDDr", ".RMDDDr.", "..rrrr.."],
	# A ring round a wide bowl.
	"bronze_shield": ["..RRRR..", ".RMMMMr.", "RMSLLbMr", "RMLBMbMr", "RMLMDbDr", "RMbbbbDr", ".RMDDDr.", "..rrrr.."],
	# Pointed below: dark boards in an iron rim, an iron boss.
	"iron_shield": ["RRRRRRRr", "RLLLMMMr", "RLLBBMMr", "RLBSBbMr", "RLBBbbDr", "RLMBbMDr", ".RMMDDr.", "..RMDr..", "...rr..."],
	# Pointed below: whole of steel, a chevron across.
	"steel_shield": ["RRRRRRRr", "RLLLMMMr", "RLSLMMDr", "RLLBBMDr", "RLBBBbDr", "RBBMMbbr", ".RMMDDr.", "..RMDr..", "...rr..."],
}
const ROUND_BACK := ["..wwww..", ".wWWWWw.", "wWWWWWWw", "wWkkkkWw", "wWWWWWWw", "wWWWWWWw", ".wWWWWw.", "..wwww.."]
const POINTED_BACK := ["wwwwwwww", "wWWWWWWw", "wWkkkkWw", "wWWWWWWw", "wWWWWWWw", "wWWWWWWw", ".wWWWWw.", "..wWWw..", "...ww..."]
## Which columns of the face are left of it, turned a little.
const TURNED := [0, 1, 3, 4, 6, 7]
## Carried in the right hand, by direction: [what is seen, the middle from the grip].
const CARRIED := {
	"s": ["turned", [0, -1]], "se": ["turned", [0, -1]], "e": ["face", [0, -1]], "ne": ["turned", [0, -1]],
	"n": ["edge", [1, -1]], "nw": ["edge", [1, -1]], "w": ["back", [0, -1]], "sw": ["edge", [-1, -1]],
}
## Raised, seen from the side it is held to, by the body's direction, as the left hand holds it (the west ones mirrored).
const RAISED := {"s": "face", "se": "turned", "e": "slant", "ne": "turned_back", "n": "back"}


## The shield lying on the ground face up (VoxelArt.drop): a voxel a pixel of its face, the boss standing out of it.
static func lying(sprite: String) -> VoxelModel:
	var m := VoxelModel.new()
	var face: Array = FACES[sprite]
	for z in face.size():
		for x in face[z].length():
			var letter: String = face[z][x]
			if letter == ".":
				continue
			var c := Color(INK[sprite][letter])
			m.set_voxel(Vector3i(x - 4, 0, z - 4), c)
			if letter in ["B", "b", "S"] and sprite != "wicker_shield":
				m.set_voxel(Vector3i(x - 4, 1, z - 4), c)
	return m


static func sheet(sprite: String) -> Image:
	var d := Figure.data()
	var cell := Vector2i(d.held.cell[0], d.held.cell[1])
	var grip := Vector2i(d.held.grip[0], d.held.grip[1])
	var dirs: Array = d.directions
	var img := Image.create_empty(cell.x * 2, cell.y * dirs.size(), false, Image.FORMAT_RGBA8)
	for row in dirs.size():
		var c: Array = CARRIED[dirs[row]]
		_put(img, Rect2i(Vector2i(0, row) * cell, cell), grip + Vector2i(c[1][0], c[1][1]), _seen(sprite, c[0]), sprite, false)
		# The left hand's picture is the opposite direction's mirrored (Figure._put_things).
		var body: String = Figure.opposite(dirs[row])
		var west := not RAISED.has(body)
		_put(img, Rect2i(Vector2i(1, row) * cell, cell), grip, _seen(sprite, RAISED[Figure.opposite(body) if west else body]), sprite, not west)
	return img


## The rows of shield `sprite` seen in way `how`.
static func _seen(sprite: String, how: String) -> Array:
	var face: Array = FACES[sprite]
	var back: Array = ROUND_BACK if face.size() == 8 else POINTED_BACK
	match how:
		"face":
			return face
		"back":
			return back
		"turned", "turned_back":
			return (face if how == "turned" else back).map(func(r: String) -> String:
				return "".join(TURNED.map(func(i: int) -> String: return r[i])))
		"slant":
			# Nearly from the edge: a strip of the face, the wood behind it.
			var strip := []
			for y in face.size():
				strip.append(("w" if y > 0 and y < 6 else ".") + "".join([0, 3, 4, 7].map(func(i: int) -> String: return face[y][i])))
			strip[0] = ".RRr." if face.size() == 8 else ".RRRr"
			strip[-1] = "..rr."
			return strip
	# From the edge: the rim, the inside behind it and the boss standing out before.
	var out := []
	for y in face.size():
		var end := y == 0 or y == face.size() - 1
		out.append(".r." if end else ("wRB" if y in [3, 4] else "wR."))
	return out


## Draws `rows` with their middle at `at` of `cell`, `flipped` about it.
static func _put(img: Image, cell: Rect2i, at: Vector2i, rows: Array, sprite: String, flipped: bool) -> void:
	var w: int = rows[0].length()
	for y in rows.size():
		for x in w:
			var c: String = rows[y][x]
			if c == ".":
				continue
			var p := Vector2i(x - w / 2, y - rows.size() / 2)
			if flipped:
				p.x = -p.x
			img.set_pixelv(cell.position + at + p, Color.html(INK[sprite].get(c, WOOD.get(c, "ff00ff"))))
