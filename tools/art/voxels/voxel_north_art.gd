extends RefCounted
## Voxel models of what the cold lands give (tundra, ice waste, glacier; backlog 2х item 2) and of what is made of it:
## a mammoth's tusk, the arch of two tusks, ivory figurines, the ice lantern and the ice sculptures, soapstone with
## its stove and its oil lamp. Called by `VoxelArt.prop` and `VoxelArt.drop`; one cell is 8 voxels, the north at z 0
## (z grows to the viewer).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## Mammoth ivory: its body, its lit and its shaded side, the brown of the root that lay in the ground.
const IVORY := Color(0.84, 0.72, 0.54)
const IVORY_LIGHT := Color(0.97, 0.89, 0.73)
const IVORY_SHADE := Color(0.6, 0.45, 0.3)
const IVORY_ROOT := Color(0.46, 0.35, 0.25)
const CORD := Color(0.5, 0.34, 0.18)
## Glacier ice: deep blue where it is thick, its body, its lit side and a glint.
const ICE_DEEP := Color(0.24, 0.53, 0.78)
const ICE := Color(0.5, 0.77, 0.92)
const ICE_LIGHT := Color(0.78, 0.94, 1.0)
const ICE_GLINT := Color(1.0, 1.0, 1.0)
## Soapstone: a soft grey-green stone, smooth, with darker veins.
const SOAP := Color(0.52, 0.61, 0.54)
const SOAP_LIGHT := Color(0.68, 0.77, 0.68)
const SOAP_DARK := Color(0.33, 0.41, 0.37)


static func _bezier(p: Array, t: float) -> Vector3:
	var u := 1.0 - t
	return p[0] * (u * u * u) + p[1] * (3.0 * u * u * t) + p[2] * (3.0 * u * t * t) + p[3] * (t * t * t)


## A tusk along the curve `p` (four points, voxels), `thick.x` round at the root down to `thick.y` at the tip: ivory lit
## from the upper left with faint rings of its growth, its root brown as the ground left it (`root` of its length).
static func _tusk(m: VoxelModel, p: Array, thick: Vector2, root := 0.12, cord := Vector2(2.0, 2.0)) -> void:
	const STEPS := 160
	var best := {}
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var at := _bezier(p, t)
		var r := lerpf(thick.x, thick.y, pow(t, 1.3))
		var reach := ceili(r) + 1
		for dy in range(-reach, reach + 1):
			for dz in range(-reach, reach + 1):
				for dx in range(-reach, reach + 1):
					var v := Vector3i(floori(at.x) + dx, floori(at.y) + dy, floori(at.z) + dz)
					var off := Vector3(v) + Vector3(0.5, 0.5, 0.5) - at
					var d := off.length() / r
					if d > 1.0 or v.y < 0 or (best.has(v) and best[v][0] <= d):
						continue
					best[v] = [d, t, off / r]
	for v: Vector3i in best:
		var t: float = best[v][1]
		var off: Vector3 = best[v][2]
		var side := off.y * 0.7 - off.x * 0.6 + off.z * 0.15
		var c := IVORY.lerp(IVORY_LIGHT, clampf(side * 1.3, 0.0, 1.0)) if side > 0.0 else IVORY.lerp(IVORY_SHADE, clampf(-side * 1.5, 0.0, 1.0))
		if fmod(t * 13.0, 1.0) < 0.16:
			c = c * 0.93
		if t < root:
			c = c.lerp(IVORY_ROOT, 0.85 * (1.0 - t / root))
		if t >= cord.x and t <= cord.y:
			c = CORD * (1.15 if (v.x + v.y) % 2 == 0 else 0.85)
		m.set_voxel(v, Color(c.r, c.g, c.b))


## A tusk lying on the ground: a long curve like a new moon, thick at its broken root.
static func tusk() -> VoxelModel:
	var m := VoxelModel.new()
	_tusk(m, [Vector3(-7.0, 1.0, 3.0), Vector3(-6.0, 1.0, -5.5), Vector3(5.0, 1.0, -6.0), Vector3(7.5, 1.4, 2.0)], Vector2(1.7, 0.7))
	return m


## Steel tool `m` as it lies on the ground, its handle of ivory: every voxel of wood or leather (redder than blue) becomes
## ivory, as light against its neighbours as it was.
static func with_ivory(m: VoxelModel) -> VoxelModel:
	for v: Vector3i in m.voxels.keys():
		var c: Color = m.voxels[v]
		if c.r > c.b * 1.25:
			m.set_voxel(v, IVORY_LIGHT if (v.x + v.z) % 3 == 0 else IVORY)
	return m


## The arch of two tusks over a way: three cells wide, one deep, three and a half tall, each tusk's root set in a heap
## of stones, their tips crossed at the top and tied with cord. Only the roots are solid.
static func arch() -> VoxelModel:
	var m := VoxelModel.new()
	_tusk(m, [Vector3(4.4, 0.0, 4.0), Vector3(-1.2, 12.0, 4.0), Vector3(1.2, 27.5, 4.0), Vector3(15.5, 27.0, 4.6)], Vector2(2.1, 0.8), 0.14, Vector2(0.86, 0.91))
	_tusk(m, [Vector3(19.6, 0.0, 4.0), Vector3(25.2, 12.0, 4.0), Vector3(22.8, 27.5, 4.0), Vector3(8.5, 27.0, 3.4)], Vector2(2.1, 0.8), 0.14, Vector2(0.86, 0.91))
	var stone := Color(0.52, 0.52, 0.55)
	for side in 2:
		var heap := ["..223...", ".2432211", "12221321", ".1312121", "..1211.."]
		for z in heap.size():
			for x in heap[z].length():
				var high := 0 if heap[z][x] == "." else int(heap[z][x])
				for y in mini(high, 3):
					var at := Vector3i(x if side == 0 else 23 - x, y, z + 2)
					if not m.voxels.has(at):
						m.set_voxel(at, stone * (0.78 + 0.12 * ((x * 5 + z * 3 + y * 7) % 4)))
	return m


## What each letter of an ivory figurine is, as FigurineArt.PARTS: [the z its voxels take, how light against the ivory,
## its mark].
const PARTS := {
	"b": [[3, 4, 5], 1.0, ""],
	"w": [[2, 3, 4, 5, 6], 1.0, ""],
	"h": [[4], 0.86, ""],
	"l": [[3, 5], 0.62, ""],
	"t": [[2, 6], 1.5, ""],
	"m": [[3, 4, 5], 0.7, ""],
	"d": [[3, 4, 5], 1.0, "cut"],
	"e": [[3, 4, 5], 1.0, "eye"],
	"E": [[3, 4, 5], 1.0, "face"],
	"n": [[4], 1.0, "burnt"],
}
## The ivory figurines, rows from the top, a letter a voxel; the beasts face west, the owl the viewer.
const FIGURES := {
	"ivory_mammoth": [
		"..h.....",
		".bbbhh..",
		".ebdbbb.",
		"h.bdbbbh",
		"h.tbbbbh",
		"httmbmbm",
		"...l..l.",
	],
	"ivory_seal": [
		".hh.....",
		".eb.....",
		"nbbb....",
		".bbbbh..",
		"..bdbbbh",
		".l.b..hh",
	],
	"ivory_owl": [
		".h...h..",
		".bbbbb..",
		".EbnbE..",
		".bbbbb..",
		".bdbdb..",
		".bbdbb..",
		"..l.l...",
	],
}


## Figurine `model` of polished ivory as it lies on the ground or stands on a table, centred; null for a name not
## drawn here.
static func figurine(model: String):
	if not FIGURES.has(model):
		return null
	var rows: Array = FIGURES[model]
	var m := VoxelModel.new()
	for i in rows.size():
		var y: int = rows.size() - 1 - i
		var row: String = rows[i]
		for x in row.length():
			var part: Array = PARTS.get(row[x], [])
			for z: int in part[0] if not part.is_empty() else []:
				var c: Color = IVORY * float(part[1])
				var mark: String = part[2]
				if mark == "burnt" or z != 4 and (mark == "eye" or mark == "face" and z == 5):
					c = Color(0.2, 0.13, 0.1)
				elif mark == "cut" and z != 4:
					# Lines cut in and rubbed with soot.
					c = IVORY * 0.55
				elif part[1] == 1.0 and (i == 0 or rows[i - 1][x] == "."):
					c = IVORY_LIGHT
				elif part[1] == 1.0 and (x == row.length() - 1 or row[x + 1] == "."):
					c = IVORY.lerp(IVORY_SHADE, 0.45)
				m.set_voxel(Vector3i(x - 4, y, z - 4), Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0)))
	return m


## The ice sculptures, rows from the top: a digit is how many voxels deep the ice is there (round the middle of its
## cell), t a pair of tusks on both sides, e an eye. They face west and stand on a slab of ice.
const SCULPTURES := {
	"ice_swan": [
		"...22...........",
		"..2222..........",
		".12.22..........",
		"....22.....1....",
		"...22.....11..1.",
		"..22.....221.11.",
		"..22....2222211.",
		"..22...33333322.",
		"..222.333333332.",
		"..2333344444433.",
		"...44444444444..",
		"...4444444444...",
		"....33333333....",
	],
	"ice_mammoth": [
		"....11..........",
		"...2233.........",
		"..233333.122....",
		"..3333333333....",
		".333333333444...",
		".33e33344444444.",
		".333334444444444",
		"2233334444444444",
		"22.t334444444444",
		"2..tt34444444443",
		"2...t.4444444442",
		"2tttt.4444444442",
		"22.....44444442.",
		".2.....4....44..",
		".......4....44..",
	],
	"ice_deer": [
		"..1...1.........",
		"1.1.1.1.1.......",
		"11..1.1.1.......",
		".1..11.11.......",
		".11..1.1........",
		"..111111........",
		"....22..........",
		"...2222.........",
		".22e222.........",
		"2222222.........",
		"...22223........",
		"....333333333...",
		"....33333333332.",
		"....33333333333.",
		"....33333333333.",
		"....3333333333..",
		"....22......22..",
		"....2.2.....2.2.",
		"....2.2.....2.2.",
		"....2.2.....2.2.",
	],
}


## Ice sculpture `model`, a cell or two wide: carved of one block of the glacier's ice. Its lit edges are nearly white,
## its far ones deep blue, long glints run across it as over glass.
static func sculpture(model: String) -> VoxelModel:
	var m := VoxelModel.new()
	var rows: Array = SCULPTURES[model]
	const BASE := 2
	var wide: int = rows[0].length()
	for y in BASE:
		for z in 8:
			for x in wide:
				if (x == 0 or x == wide - 1) and (z == 0 or z == 7):
					continue
				var rim := x == 0 or x == wide - 1 or z == 0 or z == 7
				m.set_voxel(Vector3i(x, y, z), ICE_LIGHT if y == 1 and rim else ICE.lerp(ICE_DEEP, 0.35 if y == 1 else 0.7))
	var full := func(r: int, x: int) -> bool:
		return r >= 0 and r < rows.size() and x >= 0 and x < wide and rows[r][x] != "."
	for i in rows.size():
		var y: int = BASE + rows.size() - 1 - i
		for x in wide:
			var ch: String = rows[i][x]
			if ch == ".":
				continue
			var up: bool = not full.call(i - 1, x)
			var left: bool = not full.call(i, x - 1)
			var right: bool = not full.call(i, x + 1)
			var down: bool = not full.call(i + 1, x) and i < rows.size() - 1
			var c := ICE
			if up and left:
				c = ICE_GLINT
			elif up or left:
				c = ICE_LIGHT
			elif right or down:
				c = ICE_DEEP
			elif posmod(x + i, 7) == 0:
				c = ICE_LIGHT
			elif posmod(x + i, 7) == 1:
				c = ICE.lerp(ICE_LIGHT, 0.45)
			elif posmod(x + i, 7) == 5:
				c = ICE.lerp(ICE_DEEP, 0.4)
			if ch == "t":
				for z in [1, 6]:
					m.set_voxel(Vector3i(x, y, z), ICE_GLINT)
				continue
			var deep := 6 if ch == "e" else int(ch)
			var z0 := 4 - ceili(deep / 2.0)
			for z in range(z0, z0 + deep):
				m.set_voxel(Vector3i(x, y, z), ICE_DEEP * 0.75 if ch == "e" and z == z0 + deep - 1 else c)
	return m


## The ice lantern: a bucket of clear ice, hollow, a candle burning in it (`glow_inside`): its walls glow, warm in the
## middle where the flame is behind them, blue to their edges. `empty`: burned out, plain ice round a black wick.
static func lantern(empty := false) -> VoxelModel:
	var m := VoxelModel.new()
	for y in 7:
		for z in range(-3, 4):
			for x in range(-3, 4):
				var r := absi(x) + absi(z)
				if r > 4:
					continue
				var wall := absi(x) == 3 or absi(z) == 3 or r == 4
				var at := Vector3i(x, y, z)
				if y == 0:
					m.set_voxel(at, ICE_DEEP.lerp(ICE, 0.5))
				elif y == 6 and wall:
					m.set_voxel(at, ICE_LIGHT if (x + z) % 3 != 0 else ICE_GLINT)
				elif wall and y < 6:
					if empty:
						m.set_voxel(at, ICE.lerp(ICE_LIGHT, 0.5 if x < 0 else 0.1))
						continue
					# How near the wall is to the flame as seen through it.
					var off := minf(absf(x), absf(z)) if r < 4 else 2.0
					var near := clampf(1.0 - off / 2.6 - absf(y - 2.5) * 0.14, 0.0, 1.0)
					m.set_voxel(at, Color(0.36, 0.7, 0.96).lerp(Color(1.0, 0.93, 0.7), near), false, true)
				elif x == 0 and z == 0 and y < 4 and not wall:
					m.set_voxel(at, Color(0.93, 0.88, 0.76) if y < 3 else Color(0.16, 0.13, 0.12))
	return m


## Soapstone lying on the ground: a smooth lump, its edges worn round.
static func soapstone() -> VoxelModel:
	var m := VoxelModel.new()
	var rows := [".1221.", "123321", "233332", "133321", ".2221."]
	for z in rows.size():
		for x in rows[z].length():
			var high := 0 if rows[z][x] == "." else int(rows[z][x])
			for y in high:
				var c := SOAP
				if y == high - 1:
					c = SOAP_LIGHT if x < 3 else SOAP.lerp(SOAP_LIGHT, 0.5)
				if (x + y * 2 + z * 3) % 9 == 0:
					c = SOAP_DARK
				m.set_voxel(Vector3i(x - 3, y, z - 2), c)
	return m


## The soapstone stove, two cells wide, one deep, three tall: big smooth blocks with thin joints, a deep arched mouth
## its fire burns in (`flame`), a warming niche over it, a ledge round its foot and its top and a square chimney.
static func stove() -> VoxelModel:
	var m := VoxelModel.new()
	const W := 16
	const TOP := 14
	const HIGH := 19
	var soot := Color(0.15, 0.14, 0.14)
	# The mouth's arch and the niche's, by row from the floor: from which x to which.
	var mouth := {1: [4, 11], 2: [4, 11], 3: [4, 11], 4: [4, 11], 5: [5, 10], 6: [6, 9]}
	var niche := {9: [9, 13], 10: [9, 13], 11: [10, 12]}
	for y in HIGH:
		for z in 8:
			for x in W:
				if y >= TOP and not (x >= 2 and x <= 6 and z >= 1 and z <= 5):
					continue
				var ledge := y == 0 or y == TOP - 1
				if not ledge and y < TOP and (z == 7 or x == 0 or x == W - 1):
					continue
				var hollow := -1
				if mouth.has(y) and x >= mouth[y][0] and x <= mouth[y][1]:
					hollow = 2
				elif niche.has(y) and x >= niche[y][0] and x <= niche[y][1]:
					hollow = 4
				if hollow >= 0 and z >= hollow:
					continue
				var c := SOAP
				# Blocks six voxels long and four high, every other course shifted by half.
				var course := y / 4
				if hollow >= 0 and z == hollow - 1:
					c = soot if hollow == 2 else SOAP_DARK * 0.7
				elif ledge or y == HIGH - 1:
					c = SOAP_LIGHT
				elif y % 4 == 3 or posmod(x + 3 * (course % 2), 6) == 5:
					c = SOAP.lerp(SOAP_DARK, 0.6)
				elif posmod(x * 5 + y * 3, 11) == 0:
					c = SOAP.lerp(SOAP_DARK, 0.3)
				elif posmod(x * 3 + y * 7, 13) == 0:
					c = SOAP.lerp(SOAP_LIGHT, 0.6)
				m.set_voxel(Vector3i(x, y, z), c)
	# The arch's edge, lighter, and its soot-black floor with the logs on it.
	for y: int in mouth:
		for x: int in [mouth[y][0] - 1, mouth[y][1] + 1]:
			m.set_voxel(Vector3i(x, y, 6), SOAP_LIGHT)
	for x in range(6, 10):
		m.set_voxel(Vector3i(x, 7, 6), SOAP_LIGHT)
	for x in range(4, 12):
		for z in range(2, 7):
			m.set_voxel(Vector3i(x, 0, z), soot * 1.3)
	for x in range(5, 11):
		m.set_voxel(Vector3i(x, 1, 4), Color(0.4, 0.27, 0.17) * (0.8 if x % 3 == 0 else 1.0))
	for x in range(6, 10):
		m.set_voxel(Vector3i(x, 2, 4), Color(0.44, 0.3, 0.19))
	return m


## The soapstone lamp of the north (a qulliq): a wide shallow half-moon of a bowl on four low feet, its back higher, fat in
## it, a row of small flames along its straight edge, in the middle of its cell, where the flame of a light set down
## burns. `empty`: no flames, the wick black. Half as high as it is wide: a flatter light would be stood up on its end
## like a torch (VoxelProps.standing).
static func lamp(empty := false) -> VoxelModel:
	var m := VoxelModel.new()
	var fat := Color(0.92, 0.84, 0.62)
	var rows := ["..bbbb..", ".bffffb.", "bffffffb", "bwwwwwwb"]
	for z in rows.size():
		for x in 8:
			var ch: String = rows[z][x]
			if ch == ".":
				continue
			var at := Vector3i(x - 4, 1, z - 3)
			m.set_voxel(at, SOAP_DARK)
			match ch:
				"b":
					for y in range(1, 3 if z == 0 else 2):
						m.set_voxel(at + Vector3i(0, y, 0), SOAP_LIGHT if x < 4 else SOAP)
				"f":
					m.set_voxel(at, fat)
				"w":
					m.set_voxel(at, fat)
					m.set_voxel(at + Vector3i(0, 1, 0), Color(0.2, 0.15, 0.12) if empty else Color(1.0, 0.72, 0.24), false, not empty)
					if not empty and x % 2 == 1:
						m.set_voxel(at + Vector3i(0, 2, 0), Color(1.0, 0.92, 0.56), false, true)
	for x: int in [-3, 2]:
		for z: int in [-2, 0]:
			m.set_voxel(Vector3i(x, 0, z), SOAP_DARK)
	return m


## A bowl of crushed ice with berries.
static func berry_ice() -> VoxelModel:
	var m := VoxelModel.new()
	var clay := Color(0.66, 0.38, 0.26)
	for y in 4:
		for z in range(-2, 3):
			for x in range(-2, 3):
				var r := absi(x) + absi(z)
				if y == 0 and r <= 2 or y == 1 and r <= 3 and (absi(x) == 2 or absi(z) == 2 or r == 3):
					m.set_voxel(Vector3i(x, y, z), clay * (1.1 if x < 0 else 0.9))
				elif y == 1 and r <= 3 or y == 2 and r <= 2 or y == 3 and r <= 1:
					var c := Color(0.98, 0.78, 0.86) if (x + z + y) % 2 == 0 else Color(0.86, 0.95, 1.0)
					if (x * 3 + z * 5 + y) % 7 == 0:
						c = Color(0.86, 0.3, 0.44)
					m.set_voxel(Vector3i(x, y, z), c)
	return m


## A handful of cloudberries.
static func cloudberries() -> VoxelModel:
	var m := VoxelModel.new()
	for berry: Vector3i in [Vector3i(-3, 0, -1), Vector3i(1, 0, -2), Vector3i(-1, 0, 2)]:
		for y in 2:
			for z in 2:
				for x in 2:
					var c := Color(0.95, 0.62, 0.2) if (x + y + z) % 2 == 0 else Color(1.0, 0.78, 0.36)
					m.set_voxel(berry + Vector3i(x, y, z), c)
	return m


## A golden root: a knobbly root with stubs of its stems, golden outside.
static func golden_root() -> VoxelModel:
	var m := VoxelModel.new()
	var rows := ["....11.", ".12221.", "1233321", ".1222.1", "..1...."]
	for z in rows.size():
		for x in rows[z].length():
			var high := 0 if rows[z][x] == "." else int(rows[z][x])
			for y in high:
				var c := Color(0.72, 0.5, 0.24) if y < high - 1 else Color(0.86, 0.66, 0.34)
				if (x * 2 + z * 3 + y) % 5 == 0:
					c = Color(0.56, 0.37, 0.18)
				m.set_voxel(Vector3i(x - 3, y, z - 2), c)
	for p: Vector3i in [Vector3i(-1, 3, 0), Vector3i(1, 3, 0), Vector3i(0, 2, -1)]:
		m.set_voxel(p, Color(0.5, 0.64, 0.42))
	return m
