extends RefCounted
## The drawing on the map of a player's own treasure (OwnTreasure.sketch): a picture on old paper made of its marks,
## as if drawn by hand with washed colours and brown ink: water with waves, a wood as crowns, rock hatched, what is
## built in red-brown, the ground's falls as short strokes, a red cross in the middle; the paper's edge is worn.

const OwnTreasure := preload("res://src/shared/game/placed/own_treasure.gd")

## Pixels a mark, the paper's margin and the side of the whole picture.
const PX := 6
const MARGIN := 8
const SIDE := OwnTreasure.SIDE * PX + 2 * MARGIN
const PAPER := Color("#dcc896")
const STAIN := Color("#cbb27c")
const EDGE := Color("#9c7c4a")
const INK := Color("#5c4024")
const CROSS := Color("#b8322a")
const WASH := {"w": Color("#8fb4b4"), "s": Color("#ecdcae"), "g": Color("#b9bd7c"), "e": Color("#cfae78"),
	"r": Color("#b3a890"), "n": Color("#eee9da"), "t": Color("#98a05c"), "b": Color("#b9704c")}
const CROWN := Color("#7f8c4a")
const CROWN_LIT := Color("#9aa55c")
const WAVE := Color("#5f8a8c")
## Pixels between two crowns of a wood, along a row and from row to row; how far each stands off its place.
const CROWNS := Vector2i(9, 7)
const STRAY := 5


## The picture of sketch `marks` ("" or a broken one: bare paper with its cross).
static func draw(marks: String) -> Image:
	var img := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var kinds := _kinds(marks)
	var known := not kinds.is_empty()
	var washes := {}
	for k: String in WASH:
		washes[k.unicode_at(0)] = [PAPER.lerp(WASH[k], 0.8), STAIN.lerp(WASH[k], 0.8)]
	var bare := [PAPER, STAIN]
	for y in SIDE:
		for x in SIDE:
			var worn := 0
			if x < 4 or y < 4 or x >= SIDE - 4 or y >= SIDE - 4:
				worn = _worn(x, y)
				if worn > 0:
					if worn == 1:
						img.set_pixel(x, y, EDGE)
					if known:
						kinds[y * SIDE + x] = 0
					continue
			var pair: Array = washes.get(kinds[y * SIDE + x], bare) if known else bare
			img.set_pixel(x, y, pair[0])
	# The paper's stains and the grain of the wash.
	for y in range(4, SIDE - 4, 5):
		for x in range(4, SIDE - 4, 5):
			if _noise(x / 5, y / 5) < 0.22:
				for d in 25:
					var at := Vector2i(mini(x + d % 5, SIDE - 5), mini(y + d / 5, SIDE - 5))
					img.set_pixelv(at, (washes.get(kinds[at.y * SIDE + at.x], bare) if known else bare)[1])
			for g in 2:
				var at := Vector2i(mini(x + int(_noise(x + g, y) * 5.0), SIDE - 5), mini(y + int(_noise(x, y + g + 9) * 5.0), SIDE - 5))
				img.set_pixelv(at, img.get_pixelv(at).darkened(0.05))
	if known:
		_ink(img, kinds, marks)
	_cross(img)
	return img


## The mark (its letter's code, 0 for bare paper) of each pixel of the picture, the borders between them wavering as a
## hand's; empty for a sketch that does not read.
static func _kinds(marks: String) -> PackedByteArray:
	var out := PackedByteArray()
	var n := OwnTreasure.SIDE
	var low := marks.to_lower().to_ascii_buffer()
	if low.size() != n * n:
		return out
	out.resize(SIDE * SIDE)
	var across := PackedFloat32Array()
	var down := PackedFloat32Array()
	for k in n * PX:
		across.append(sin(k * 0.55) + sin(k * 0.21 + 1.0))
		down.append(sin(k * 0.5 + 2.0) + sin(k * 0.23))
	for y in n * PX:
		for x in n * PX:
			var i := floori((x + across[y]) / PX)
			var j := floori((y + down[x]) / PX)
			if i >= 0 and j >= 0 and i < n and j < n:
				out[(y + MARGIN) * SIDE + x + MARGIN] = low[j * n + i]
	return out


## Shores and walls in ink, waves, crowns, hatched rock and the falls of the ground.
static func _ink(img: Image, kinds: PackedByteArray, marks: String) -> void:
	var water := OwnTreasure.WATER.unicode_at(0)
	var built := OwnTreasure.BUILT.unicode_at(0)
	var sand := OwnTreasure.SAND.unicode_at(0)
	var rock := OwnTreasure.ROCK.unicode_at(0)
	for y in range(MARGIN, SIDE - MARGIN):
		for x in range(MARGIN, SIDE - MARGIN):
			var k := kinds[y * SIDE + x]
			if k == 0:
				continue
			var right := kinds[y * SIDE + x + 1]
			var under := kinds[(y + 1) * SIDE + x]
			if right != k and right != 0 and (k == water or k == built or right == water or right == built) \
					or under != k and under != 0 and (k == water or k == built or under == water or under == built):
				img.set_pixel(x, y, INK)
			if k == water:
				if y % 8 == 3 and (x + y) % 12 < 5 and _noise(x / 12, y) < 0.6:
					img.set_pixel(x, y - (1 if (x + y) % 12 in [1, 2, 3] else 0), WAVE)
			elif k == sand:
				if _noise(x, y + 40) < 0.05:
					img.set_pixel(x, y, INK.lerp(PAPER, 0.45))
			elif k == rock and (x + y) % 5 == 0 and _noise(x / 6, y / 6) < 0.5:
				img.set_pixel(x, y, INK.lerp(PAPER, 0.35))
	var n := OwnTreasure.SIDE
	for j in n:
		for i in n:
			var m := marks[j * n + i]
			# A fall of the ground: a short stroke down its side.
			if m != m.to_lower() and m.to_lower() in "gesrn" and (i + j * 2) % 2 == 0:
				var at := Vector2i(MARGIN + i * PX, MARGIN + j * PX)
				for d in 3:
					img.set_pixel(at.x + d, at.y + d, INK.lerp(PAPER, 0.4))
	# Crowns, row over row from the north, each over the wood it stands in.
	var wood := OwnTreasure.TREE.unicode_at(0)
	for y in range(MARGIN + 6, SIDE - MARGIN - STRAY, CROWNS.y):
		for x in range(MARGIN + 4 + (y / CROWNS.y % 2) * 4, SIDE - MARGIN - 4, CROWNS.x):
			var at := Vector2i(x + int(_noise(x, y) * STRAY) - STRAY / 2, y + int(_noise(y, x) * STRAY) - STRAY / 2)
			if kinds[at.y * SIDE + at.x] == wood:
				_crown(img, at.x, at.y, _noise(x + 7, y) < 0.35)


## A round crown and a pointed one (a tree here and there): `#` ink, `l` lit, `o` in the shade.
const CROWN_ROWS := ["..###..", ".#llo#.", "#llooo#", "#loooo#", ".#ooo#.", "..###..", "...#..."]
const SPIRE_ROWS := ["...#...", "..#l#..", "..#o#..", ".#llo#.", ".#loo#.", "#llooo#", "###.###"]


static func _crown(img: Image, x: int, y: int, spire: bool) -> void:
	var rows := SPIRE_ROWS if spire else CROWN_ROWS
	for j in rows.size():
		for i in 7:
			var c: String = rows[j][i]
			if c != ".":
				img.set_pixel(x + i - 3, y + j - 5, {"#": INK, "l": CROWN_LIT, "o": CROWN}[c])


## The red cross in the middle, two strokes of a brush.
static func _cross(img: Image) -> void:
	var c := SIDE / 2
	for shade in [true, false]:
		for k in range(-6, 7):
			for w in 3:
				for p: Vector2i in [Vector2i(c + k + w - 1, c + k), Vector2i(c - k + w - 1, c + k)]:
					if shade:
						for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
							img.set_pixelv(p + d, PAPER)
					else:
						img.set_pixelv(p, CROSS)


## 0 on the paper, 1 on its rim, 2 off it: the edge is worn away here and there.
static func _worn(x: int, y: int) -> int:
	var d := mini(mini(x, SIDE - 1 - x), mini(y, SIDE - 1 - y))
	var along := x if mini(y, SIDE - 1 - y) < mini(x, SIDE - 1 - x) else y
	var side := (1 if y < SIDE / 2 else 2) if along == x else (3 if x < SIDE / 2 else 4)
	var bite := int(_noise(along / 4, side * 31) * 3.0)
	return 2 if d < bite else (1 if d == bite else 0)


static func _noise(x: int, y: int) -> float:
	return float(hash(Vector2i(x, y)) & 0xffff) / 65536.0
