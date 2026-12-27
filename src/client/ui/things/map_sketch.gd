extends RefCounted
## The drawing on the map of a player's own treasure (OwnTreasure.sketch): a picture on old paper made of its marks,
## as if drawn by hand with washed colours and brown ink: water with waves, a wood as crowns, rock hatched, what is
## built in red-brown, the ground's falls as short strokes, a red cross in the middle; the paper's edge is worn.

const OwnTreasure := preload("res://src/shared/game/own_treasure.gd")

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
	var n := OwnTreasure.SIDE
	var known := marks.length() == n * n
	var low := marks.to_lower()
	# What each pixel shows, "" for bare paper.
	var kinds := PackedStringArray()
	kinds.resize(SIDE * SIDE)
	for y in SIDE:
		for x in SIDE:
			var worn := _worn(x, y)
			if worn > 0:
				if worn == 1:
					img.set_pixel(x, y, EDGE)
				continue
			var c := STAIN if _noise(x / 5, y / 5) < 0.22 else PAPER
			var k := _kind(low, x - MARGIN, y - MARGIN) if known else ""
			kinds[y * SIDE + x] = k
			if WASH.has(k):
				c = c.lerp(WASH[k], 0.8)
				if _noise(x, y) < 0.08:
					c = c.darkened(0.05)
			img.set_pixel(x, y, c)
	if known:
		_ink(img, kinds, marks)
	_cross(img)
	return img


## The mark at pixel (x, y) inside the margin, its borders wavering as a hand's.
static func _kind(low: String, x: int, y: int) -> String:
	var n := OwnTreasure.SIDE
	var wave := Vector2(sin(y * 0.55) + sin(y * 0.21 + 1.0), sin(x * 0.5 + 2.0) + sin(x * 0.23))
	var i := floori((x + wave.x) / PX)
	var j := floori((y + wave.y) / PX)
	if i < 0 or j < 0 or i >= n or j >= n:
		return ""
	return low[j * n + i]


## Shores and walls in ink, waves, crowns, hatched rock and the falls of the ground.
static func _ink(img: Image, kinds: PackedStringArray, marks: String) -> void:
	for y in range(MARGIN, SIDE - MARGIN):
		for x in range(MARGIN, SIDE - MARGIN):
			var k := kinds[y * SIDE + x]
			if k == "":
				continue
			for near: String in [kinds[y * SIDE + x + 1], kinds[(y + 1) * SIDE + x]]:
				if near != k and near != "" and (k in "wb" or near in "wb"):
					img.set_pixel(x, y, INK)
			if k == "w" and y % 8 == 3 and (x + y) % 12 < 5 and _noise(x / 12, y) < 0.6:
				img.set_pixel(x, y - (1 if (x + y) % 12 in [1, 2, 3] else 0), WAVE)
			elif k == "s" and _noise(x, y + 40) < 0.05:
				img.set_pixel(x, y, INK.lerp(PAPER, 0.45))
			elif k == "r" and (x + y) % 5 == 0 and _noise(x / 6, y / 6) < 0.5:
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
	for y in range(MARGIN + 6, SIDE - MARGIN - STRAY, CROWNS.y):
		for x in range(MARGIN + 4 + (y / CROWNS.y % 2) * 4, SIDE - MARGIN - 4, CROWNS.x):
			var at := Vector2i(x + int(_noise(x, y) * STRAY) - STRAY / 2, y + int(_noise(y, x) * STRAY) - STRAY / 2)
			if kinds[at.y * SIDE + at.x] == "t":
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
