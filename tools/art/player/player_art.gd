extends RefCounted
## Draws the player's sheet: the layers of player.yaml, the places of the hands and the clothes worn. The person is put
## together of a head (HEAD), a trunk (TRUNK), two feet and two hands of 2x2 pixels set at the points of a pose
## (player_moves_art.gd), so no frame is drawn by itself and a thing held is one picture turned round the hand
## (tool_art.gd). The figure is 13x16 pixels with its outline, as close to the user's reference as can be (picks of
## 2026-12-27; the pictures and the sources: the library's cloeverden-builds/character/simple-redraw/): a head nine wide
## with ears, no neck, hands like cubes with a brown line between them and the body, feet a row high. The outer outline
## is the game's (SpriteSheet.outline_rect, in player.yaml `outline`).
## Not loaded by the game: tools/art/make_sprites.gd saves what it draws.

const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const Moves := preload("res://tools/art/player/player_moves_art.gd")
const LooksArt := preload("res://tools/art/player/player_looks_art.gd")
const WearArt := preload("res://tools/art/player/player_wear_art.gd")

## Directions drawn as another one flipped.
const MIRROR := {"sw": "se", "w": "e", "nw": "ne"}
## Where the figure's box sits in a frame: the outline under its feet on the frame's last row, room round it for a tool
## swung out or overhead.
const ORIGIN := Vector2i(9, 16)
## The column a west direction is mirrored about: the middle of the head, so the figure does not step aside as it turns.
const MIDDLE := 15

const TOWARD := Moves.TOWARD
const LOW := Moves.LOW
const LOW_LEFT := Moves.LOW_LEFT

## Colours of the letters.
const INK := {
	"S": "e8b48a", "s": "c98a62", "k": "a0603e",
	# The line between a hand and the body.
	"B": "6b4730",
	# The eyes: the pupil above, the iris under it, the white beside them (shaded above).
	"E": "1f1a14", "I": "272727", "w": "b4b4b4", "W": "ffffff",
	"J": "8a5a36", "H": "6b4228", "D": "4a2c1a", "#": "1f1a14",
	"N": "c9a66e", "n": "9c7c4c",
	# The raft's oar and an instrument played: wood in its shades, a string or bone, a drum's rim and skin, bronze.
	"=": "a8804f", "%": "8f6845", "!": "3e2a1c", "$": "84593a", "&": "a77850", "*": "5a3b22", "~": "e2dfc8", "^": "6b4a2c",
	"?": "d9c79a", "(": "dbab4c", ")": "94601f",
	# The shapes of clothes: the cloth's light, middle and dark, the trim's light and dark (painted).
	"1": "c0c0c0", "2": "808080", "3": "404040", "4": "f0f0f0", "5": "202020", "6": "e0e0e0", "7": "101010",
	# The face's options: stubble, a freckle, blush, a scar (made of the chosen skin and hair, Figure.MADE), war paint,
	# gold, a dark lens, the frame of glasses or a patch.
	"O": "906042", "F": "925333", "P": "e8867c", "X": "eaa590", "Q": "c42430", "Y": "f0c040", "Z": "4a4a5a", "G": "2a2a33",
	# A tattoo, a kerchief's folds, an open mouth, lips.
	"t": "2f6478", "R": "8e1a24", "m": "6e2420", "p": "c8504e",
}
## The head in the box, from its row 1 (its outline is the game's; written here to see the figure).
const HEAD := {
	"s": ["...SSSSSSS...", "..SSSSSSSSS..", "..SSSSSSSSS..", "..SSSSSSSSS..", "..SSSSSSSSS..",
		".sSwESSSEwSs.", ".sSWISSSIWSs.", "..SSSSSSSSS..", "...sSSSSSs..."],
	"se": ["...SSSSSSS...", "..SSSSSSSSS..", "..SSSSSSSSS..", "..SSSSSSSSS..", "..SSSSSSSSS..",
		"..sSwESSwES..", "..sSWISSWIS..", "..SSSSSSSSS..", "...ssSSSSS..."],
	"e": ["...SSSSSSS...", "..SSSSSSSSS..", "..SSSSSSSSS..", "..SSSSSSSSS..", "..SSSSSSSSS..",
		"..SSssSSwES..", "..SSssSSWIS..", "..SSSSSSSSS..", "...ssSSSSS..."],
	"ne": ["...SSSSSSS...", "..SSSSSSSSS..", "..SSSSSSSSS..", "..SSSSSSSSS..", "..SSSSSSSSS..",
		"..SSSSSSssS..", "..SSSSSSssS..", "..SSSSSSSSS..", "...sssssSS..."],
	"n": ["...SSSSSSS...", "..SSSSSSSSS..", "..SSSSSSSSS..", "..SSSSSSSSS..", "..SSSSSSSSS..",
		".sSSSSSSSSSs.", ".sSSSSSSSSSs.", "..SSSSSSSSS..", "...sssssss..."],
}
## The trunk's four rows from row 10, five pixels from column 4: the shade under the chin, the chest, the belly, the hips
## (N, n: the loincloth over the skin).
const TRUNK := {
	"s": ["sssss", "SSSSS", "SSSSS", "NNnNN"], "se": ["sssss", "SSSSS", "SSSSS", "NNNnN"], "e": ["sssss", "SSSSS", "SSSSs", "NNNNN"],
	"ne": ["sssss", "SSSSS", "SSSSS", "NNNNN"], "n": ["sssss", "SSSSS", "SSSSS", "NNnNN"],
}
const TOP := 10
## How much lower one who sits is: the seat on the ground (no row of the belly), the legs stretched out before it.
const SEAT := 2
const LEFT := 4
## The builds: how many pixels wider the trunk is each side (from the side: only before it) and the hands stand out.
const BUILDS := {"thin": -1, "normal": 0, "stocky": 1}
## The way each direction shows the body.
const VIEW := {"s": "front", "se": "front", "e": "side", "ne": "back", "n": "back"}
## The shapes clothes are worn in (painted): on the head WearArt's; the others by the rows of the trunk (_clothes).
const SHAPES := ["shirt", "coat", "trousers", "wraps", "boots", "tall_boots", "tunic", "vest", "poncho", "cloak", "apron", "kilt",
	"sandals", "moccasins", "high_boots", "snowshoes", "skates", "beads", "fangs", "amulet", "bracelet", "ring",
	"sweater", "sleeves", "scarf", "shawl", "felt_boots", "jacket", "jacket_sleeves"]
## A quiver slung over the right shoulder (_slung), by layer: by direction the row of the figure's box the first string
## stands on, then the strings. Its body seen past the figure (`_behind`) or over its back, the feathers of the arrows in
## it so too, its strap over the breast.
const SLUNG := {
	"quiver_behind": {
		"s": [6, ".44", ".12", "..2"],
		"se": [6, ".444.", ".122.", ".123.", "..123", "..123"],
	},
	"quiver": {
		"e": [7, "444", "123", "123", ".123", ".123", ".443"],
		"ne": [6, "....444.", "....123.", "...123..", "...123..", "..123...", "..123...", "..443..."],
		"n": [6, "........444.", ".......1223", ".......1223", "......1223.", ".....1223..", ".....1223..", ".....443..."],
	},
	"quiver_strap": {
		"s": [10, "....5", ".....5", "......5", ".......5"],
		"se": [10, "....5", ".....5", "......5", ".......5"],
		"e": [10, "....5", ".....5", "......5"],
	},
	"feathers_behind": {
		"s": [3, "1.4", "141", "252"],
		"se": [3, "1.4..", "141..", "2521."],
	},
	"feathers": {
		"e": [4, "1.4", "141", "252"],
		"ne": [3, ".....1.4", ".....141", ".....252"],
		"n": [3, ".........1.4", ".........141", "........1252"],
	},
}
## A cloak of a whole bear's hide (_cape), by direction as in the figure's box: the collar over the shoulders, the four rows of the
## trunk, the ragged hem beside the feet. Tones past the fifth: a bone clasp, the dark of the opening.
const CAPE := {
	"s": ["...5.....5...", "..545464545..", "..124161423..", "..122373223..", "..122373223..", "..3.33.33.3.."],
	"se": ["...5.....5...", "..54545645...", "..12241642...", "..12223723...", "..12223723...", "..3.333.33..."],
	"e": ["...55........", "..5454545....", "..1222412....", "..1222223....", ".11222223....", ".3.33.3.3...."],
	"ne": ["...5454545...", "..54545454...", "..11222222...", "..12232223...", "..12232223...", "..3.33.33.3.."],
	"n": ["...5454545...", "..545454545..", "..112222223..", "..122323223..", "..122323223..", "..3.33.33.3.."],
}

static var _drawn := {}
static var _marks := []
## The build drawn; use_form changes it.
static var build := "normal"


## Draws the body in another build from now on.
static func use_form(b: String) -> void:
	if b != build:
		build = b
		_drawn = {}
		_marks = []


## The image of layer `name` (`body`, `loincloth`, `fists`, `oar`, `oar_back`, `hair`; `hair/<style>`, `face/<option>`,
## `eyes/<gap>`, `shapes/<shape>`).
static func layer(name: String) -> Image:
	if _drawn.is_empty():
		_draw()
	return _drawn[name]


static func _draw() -> void:
	var s := SpriteSheet.new(Figure.data())
	for row in s.directions.size():
		var dir: String = s.directions[row]
		for col in s.columns:
			var c := column(col)
			if c.is_empty():
				continue
			var all := _letters(MIRROR.get(dir, dir), dir, c)
			for name: String in all:
				if not _drawn.has(name):
					_drawn[name] = Image.create_empty(s.image_size().x, s.image_size().y, false, Image.FORMAT_RGBA8)
				for p: Vector2i in all[name]:
					var at := ORIGIN + p
					if MIRROR.has(dir):
						at.x = 2 * MIDDLE - at.x
					# The frame's top and sides stay clear for the outline.
					if at.x > 0 and at.y > 0 and at.x < s.frame_size.x - 1 and at.y < s.frame_size.y:
						_drawn[name].set_pixelv(Vector2i(col, row) * s.frame_size + at, Color.html(INK[all[name][p]]))


## What column `col` of the sheet shows: [the animation, which frame of Moves.frames], [] for one the figure makes itself
## (player.yaml `falls`). Animations made of others' columns are not asked.
static func column(col: int) -> Array:
	var anims: Dictionary = Figure.data().animations
	var taken := {}
	for name: String in anims:
		if name in BORROW:
			continue
		var own := []
		for c: int in anims[name].frames:
			if not taken.has(c):
				taken[c] = true
				own.append(c)
		own.sort()
		if col in own:
			return [name, own.find(col)]
	return []


## Animations put together of the columns of others.
const BORROW := ["throw", "sneeze", "whistle", "blow", "die_sit", "die_back", "die_face"]


## The pose of frame `c` (column) in direction `dir` with every part named: Moves' frame, its hands as the build has them.
static func pose(dir: String, c: Array) -> Dictionary:
	var f: Dictionary = {"legs": "stand", "up": 0, "fold": 0, "hop": 0, "nod": 0, "lean": 0, "trunk": 0, "shut": false, "work": false, "a": -1,
		"ccw": false, "slide": 0, "two": false, "bare": false, "free": false, "guard": false, "r": Moves.REST[dir][0], "l": Moves.REST[dir][1]}
	f.merge(Moves.frames(c[0], dir)[c[1]], true)
	if f.legs == "sit":
		f.up -= SEAT
	f.up += f.hop - f.fold
	for hand: String in ["r", "l"]:
		f[hand] = [_out(f[hand][0], f[hand][1], dir), f[hand][1], f[hand][2]]
	if f.has("at"):
		f.at.x = _out(f.at.x, f.at.y, dir) if not f.has("bow") and c[0] != "eat" else f.at.x
	return f


## Column `x` of a hand on row `y` as the build has it: by the sides of the trunk a pixel nearer or farther.
static func _out(x: int, y: int, dir: String) -> int:
	if dir == "e" or y < 8:
		return x
	return x - BUILDS[build] if x <= 3 else (x + BUILDS[build] if x >= 9 else x)


## Where the hands are, by row and column of the sheet: {"right": hand, "left": hand}, a hand being {"at": the pixel a thing
## held is put at, "front", "angle": the way it points, -1 as carried}, or {} for one that shows nothing. A work is done by
## the hand it is drawn with, mirrored in the west directions; otherwise each thing stays in its own hand as the figure
## turns, so there the hands change places.
static func anchors() -> Array:
	if _marks.is_empty():
		var s := SpriteSheet.new(Figure.data())
		for row in s.directions.size():
			var dir: String = s.directions[row]
			var cols := []
			for col in s.columns:
				var c := column(col)
				var both := {"right": {}, "left": {}}
				if not c.is_empty():
					both = _held(MIRROR.get(dir, dir), pose(MIRROR.get(dir, dir), c), MIRROR.has(dir))
				cols.append(both)
			_marks.append(cols)
	return _marks


static func _held(dir: String, f: Dictionary, flipped: bool) -> Dictionary:
	var out := {"right": {}, "left": {}}
	if f.bare:
		return out
	for hand: String in ["r", "l"]:
		if hand == "l" and f.two or hand == "r" and f.free:
			continue
		var h: Array = f[hand]
		var at := Vector2i(h[0], h[1] + 1)
		if f.work and hand == "r":
			at = f.at if f.has("at") else at + Vector2i(0 if dir in ["s", "se"] else 1, -1 if f.a == TOWARD else 0)
		elif f.guard and (hand == "l" or dir == "e"):
			at = Vector2i(h[0], h[1])
		elif dir == "e":
			# A hand swung back keeps its thing before the face.
			at.x = maxi(at.x + 2, 7) if hand == "r" else maxi(at.x + 1, 8)
		elif at.x >= 6:
			at.x += 1
		at += ORIGIN + Vector2i(0, -f.up)
		var angle := eighth(f.a) if hand == "r" else -1
		if flipped:
			at.x = 2 * MIDDLE - at.x
			angle = mirrored(angle) if angle >= 0 else -1
		var swap: bool = flipped and not f.work and not f.guard
		out["left" if (hand == "l") != swap else "right"] = {"at": at, "front": h[2] == 1, "angle": angle}
	return out


## Way `a` (eighths) seen flipped.
static func mirrored(a: int) -> int:
	return (8 - a) % 8


## The eighth nearest to way `a`, for the hands' marks (an icon held turns by it).
static func eighth(a: int) -> int:
	return {TOWARD: 4, LOW: 3, LOW_LEFT: 5}.get(a, a)


## The hands picture: in each frame a pixel at each hand, red for the right one, blue for the left one, darker behind the
## body, its green the way what the hand holds points (player.yaml).
static func marks() -> Image:
	var s := SpriteSheet.new(Figure.data())
	var img := Image.create_empty(s.image_size().x, s.image_size().y, false, Image.FORMAT_RGBA8)
	var all := anchors()
	for row in all.size():
		for col in all[row].size():
			for hand: String in ["left", "right"]:
				var a: Dictionary = all[row][col][hand]
				if a.is_empty():
					continue
				var other: Dictionary = all[row][col].left
				if hand == "right" and not other.is_empty() and other.at == a.at:
					push_error("both hands on one pixel in row %d, column %d" % [row, col])
				var c: Color = Figure.MARKS[hand] * (1.0 if a.front else 0.5)
				c.a = 1.0
				c.g = (a.angle + 1) / 8.0 if a.angle >= 0 else 0.0
				var at: Vector2i = a.at.clamp(Vector2i.ZERO, s.frame_size - Vector2i.ONE)
				img.set_pixelv(Vector2i(col, row) * s.frame_size + at, c)
	return img


## The picture of clothes worn in shape `shape`: its light, middle and dark tones in `colors` (html colours), then the
## trim's light and dark (the middle and dark tones when not given), as the game lays it over the figure (Figure.dressed).
static func painted(shape: String, colors: Array) -> Image:
	var img: Image = layer("shapes/" + shape).duplicate()
	var tones := {}
	for i in maxi(5, colors.size()):
		tones[INK[str(i + 1)]] = Color.html(colors[i] if i < colors.size() else colors[i - 2])
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.0:
				img.set_pixel(x, y, tones[p.to_html(false)])
	return img


## The letters of every layer of frame `c` in direction `dir`, shown as `seen` (a west one is flipped): {layer: {pixel of
## the box: letter}}.
static func _letters(dir: String, seen: String, c: Array) -> Dictionary:
	var f := pose(dir, c)
	var body := {}
	var cloth := {}
	var fists := {}
	var hands := {}
	# The far hands, under the body.
	for h: Array in [f.l, f.r]:
		if h[2] == 0:
			for p: Vector2i in _block(h, f.up):
				body[p] = "s"
				hands[p] = true
	# The feet: {pixel: [its place across the foot, the foot's width, whether it is the far one, which foot]}.
	var feet := _feet(dir, f)
	for p: Vector2i in feet:
		body[p] = "k" if feet[p][2] else "s"
		hands.erase(p)
	# The trunk: {pixel: [row, place across it, width]}.
	var trunk := {}
	var wide: int = BUILDS[build]
	var from: int = LEFT - (0 if dir == "e" else wide)
	var sits: bool = f.legs == "sit"
	# Towards the viewer the feet lie on the frame's last row, the seat over them.
	var shown_rows := [0, 1, 2, 3]
	if sits:
		shown_rows = [0, 3] if dir in ["s", "se"] else [0, 1, 3]
	elif f.fold > 0:
		shown_rows = [0, 3] if f.fold > 1 else [0, 1, 3]
	for j: int in shown_rows:
		var r: String = TRUNK[dir][j]
		if wide > 0:
			r = r[0] + r + ("" if dir == "e" else r[-1])
		elif wide < 0:
			r = r.substr(0, 4) if dir == "e" else r.substr(1, 3)
		for i in r.length():
			var p := Vector2i(from + i + (f.trunk if j < 3 else 0), TOP + shown_rows.find(j) - f.up)
			if sits and feet.has(p):
				continue
			trunk[p] = [j, i, r.length()]
			hands.erase(p)
			if r[i] in ["N", "n"]:
				cloth[p] = r[i]
			body[p] = r[i] if not r[i] in ["N", "n"] else "S"
	var up := Vector2i(f.lean, f.nod - f.up)
	var head := {}
	# A head turned another way than the body: its drawing, and what is on it, flipped or not.
	var faced: String = f.head[0] if f.has("head") else dir
	var turned: bool = f.has("head") and f.head[1]
	for y in HEAD[faced].size():
		for x in 13:
			var ch: String = HEAD[faced][y][12 - x if turned else x]
			if ch == ".":
				continue
			var p := Vector2i(x, 1 + y) + up
			if f.shut:
				ch = {"w": "S", "E": "S", "W": "k", "I": "k"}.get(ch, ch)
			body[p] = ch
			head[p] = true
			hands.erase(p)
	# The near hands over whatever they hold, a line round them where they meet the body.
	var near := []
	for h: Array in [f.l, f.r]:
		if h[2] == 1:
			var cells := _block(h, f.up)
			for p: Vector2i in cells:
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if not p + d in cells and (body.has(p + d) or fists.has(p + d)):
						fists[p + d] = "B"
			for p: Vector2i in cells:
				fists[p] = cells[p]
				hands[p] = true
			near.append(cells)
	# A gap a pixel wide between a hand and the body is that line too, not the outline.
	for p: Vector2i in hands:
		for d: int in [-1, 1]:
			var gap := p + Vector2i(d, 0)
			var beyond := gap + Vector2i(d, 0)
			if not body.has(gap) and not fists.has(gap) and body.has(beyond) and not hands.has(beyond):
				fists[gap] = "B"
	var shown := faced if f.has("head") else seen
	var out := {"body": body, "loincloth": _off(cloth, head), "fists": fists, "oar": {}, "oar_back": {}}
	if f.has("oar"):
		out["oar" if f.oar[1] else "oar_back"] = f.oar[0]
	for kind: String in LooksArt.LAYERS:
		for id: String in LooksArt.LAYERS[kind]:
			# Eyes shut show no eyes of another kind.
			out[kind + "/" + id] = {} if kind == "eyes" and f.shut else _on_head(LooksArt.LAYERS[kind][id], faced, shown, up, turned)
	out.hair = out["hair/short"]
	for id: String in WearArt.SHAPES:
		out["shapes/" + id] = _on_head(WearArt.SHAPES[id], faced, shown, up, turned)
	var far := {}
	for h: Array in [f.l, f.r]:
		if h[2] == 0:
			for p: Vector2i in _block(h, f.up):
				if hands.has(p):
					far[p] = p.y == h[1] - f.up
	var worn := _clothes(dir, trunk, feet, near, far, f.up)
	for id: String in worn:
		out["shapes/" + id] = _off(worn[id], head) if not id in ["sleeves", "jacket_sleeves", "bracelet", "ring"] else worn[id]
	out["shapes/bear_cloak"] = _off(_cape(CAPE[dir], dir, f, shown_rows, feet), head)
	for id: String in SLUNG:
		out["shapes/" + id] = _slung(SLUNG[id].get(dir, []), f, trunk if id == "quiver_strap" else {})
	out["shapes/quiver_strap"] = _off(out["shapes/quiver_strap"], head)
	return out


## The strings of a layer of SLUNG as the back moves in frame `f`; a strap lies only on the pixels of the trunk (`on`).
static func _slung(rows: Array, f: Dictionary, on: Dictionary) -> Dictionary:
	var out := {}
	for y in range(1, rows.size()):
		for x in rows[y].length():
			var p := Vector2i(x + f.trunk, rows[0] + y - 1 - f.up)
			if rows[y][x] != "." and (on.is_empty() or on.has(p)):
				out[p] = rows[y][x]
	return out


## The rows of CAPE on the trunk of frame `f` (`shown_rows` of it there), as wide as the build; the feet stay before the hem.
static func _cape(rows: Array, dir: String, f: Dictionary, shown_rows: Array, feet: Dictionary) -> Dictionary:
	var out := {}
	var wide: int = BUILDS[build]
	for j in range(-1, 5):
		if j in [0, 1, 2, 3] and not j in shown_rows:
			continue
		var y: int = TOP + (j if j < 0 else (shown_rows.size() if j > 3 else shown_rows.find(j))) - f.up
		for x in 13:
			var ch: String = rows[j + 1][x]
			if ch == ".":
				continue
			# A build wider or thinner by a pixel each side, from the side only before.
			var at := [x]
			if dir == "e":
				at = [x] if x < 7 else ([x, x + 1] if x == 7 and wide > 0 else [x + wide])
			elif x < 5:
				at = [x, x - 1] if x == 4 and wide > 0 else [x - wide]
			elif x > 7:
				at = [x, x + 1] if x == 8 and wide > 0 else [x + wide]
			for to: int in at:
				var p := Vector2i(to + (f.trunk if j < 3 else 0), y)
				if y <= 14 and not feet.has(p):
					out[p] = ch
	return out


## `drawn` without what the head covers: what is worn on the body never shows over the head.
static func _off(drawn: Dictionary, head: Dictionary) -> Dictionary:
	for p: Vector2i in head:
		drawn.erase(p)
	return drawn


## The four pixels of hand `h` of a body lifted by `up`, shaded in the lower corner nearer the body.
static func _block(h: Array, up: int) -> Dictionary:
	var out := {}
	for j in 2:
		for i in 2:
			out[Vector2i(h[0] + i, h[1] + j - up)] = "s" if j == 1 and i == (1 if h[0] < 6 else 0) else "S"
	return out


static func _feet(dir: String, f: Dictionary) -> Dictionary:
	var out := {}
	# [column, width, far, whether it stands]
	var feet := []
	var side := dir == "e"
	match f.legs:
		"sit":
			feet = {"e": [[6, 4, false, true]], "s": [[3, 2, false, true], [8, 2, false, true]],
				"se": [[4, 2, false, true], [8, 2, false, true]], "ne": [], "n": []}[dir]
		"bench":
			feet = [[6, 4, false, true]] if side else [[4, 2, false, true], [7, 2, false, true]]
		"ride":
			# A leg down each side of the horse; from the front and behind they are apart by its width.
			feet = [[6, 3, false, true]] if side else [[1, 2, false, true], [10, 2, false, true]]
		"a", "b":
			var a: bool = f.legs == "a"
			feet = [[7, 2, not a, true], [4, 2, a, true]] if side else [[4, 2, false, not a], [7, 2, false, a]]
		_:
			feet = [[5, 3, false, true]] if side else [[4, 2, false, true], [7, 2, false, true]]
	if f.has("feet"):
		feet = f.feet.map(func(foot: Array) -> Array: return foot + [true])
	elif build == "thin" and not side and f.legs != "sit":
		# A foot of a pixel each under a trunk of three.
		feet = [[5, 1, false, feet[0][3]], [7, 1, false, feet[1][3]]]
	for n in feet.size():
		var foot: Array = feet[n]
		for y in range(14 - maxi(f.up, 0), 15 - f.hop if foot[3] else 14):
			for i in foot[1]:
				out[Vector2i(foot[0] + i, y)] = [i, foot[1], foot[2], n]
	return out


## What `table` (a hair style, a face's option, a hat) shows on a head at `up` turned `dir`, shown as `seen`.
static func _on_head(table: Dictionary, dir: String, seen: String, up: Vector2i, turned := false) -> Dictionary:
	var own := seen != dir and table.has(seen)
	var rows: Array = table[seen] if own else table.get(dir, [0])
	var out := {}
	for y in range(1, rows.size()):
		for x in 13:
			var ch: String = rows[y][12 - x if own != turned else x]
			if ch != ".":
				out[Vector2i(x, rows[0] + y - 1) + up] = ch
	return out


## The clothes on the body by shape: {shape: {pixel: tone}}. `trunk`, `feet`: _letters'; `near`: the pixels of each hand
## before the body, `far` those of the hands behind it that show, true on the upper row.
static func _clothes(dir: String, trunk: Dictionary, feet: Dictionary, near: Array, far: Dictionary, up: int) -> Dictionary:
	var w := {}
	for name: String in SHAPES:
		w[name] = {}
	var view: String = VIEW[dir]
	for p: Vector2i in trunk:
		var j: int = trunk[p][0]
		var i: int = trunk[p][1]
		var n: int = trunk[p][2]
		var last := i == n - 1
		# From the middle, which is a pixel wide from the front.
		var mid := absi(2 * i - (n - 1)) / 2 if view != "side" else n - 1 - i
		# The cloth: in the shade of the chin, lit on the left.
		var tone := "2" if j == 0 or last else "1"
		if j == 0 and last:
			tone = "3"
		if j < 3:
			w.shirt[p] = tone
			if not (view == "front" and mid == 0 and j > 0):
				w.vest[p] = "4" if view == "front" and mid == 1 and j == 2 else tone
			w.sweater[p] = "4" if j == 1 and i % 2 == 1 else tone
			w.jacket[p] = "4" if j == 0 and not last else ("5" if j == 0 else ("3" if view == "front" and mid == 0 else ("1" if j == 1 else "2")))
		else:
			w.sweater[p] = "2" if i % 2 == 0 else "3"
			w.jacket[p] = "3"
			w.trousers[p] = "3" if last else "2"
			w.kilt[p] = "4" if i % 2 == 0 else "2"
		if j == 2:
			w.kilt[p] = "3" if last else ("1" if i % 2 == 0 else "2")
		w.tunic[p] = "4" if j == 3 else ("5" if j == 2 else tone)
		w.coat[p] = "3" if j == 3 or (view == "front" and mid == 0 and j > 0) else tone
		w.poncho[p] = "4" if j == 1 else (("5" if i % 2 == 0 else "2") if j == 3 else tone)
		w.cloak[p] = tone if j < 3 else "3"
		if view == "front" and mid == 0:
			w.cloak[p] = "4" if j == 0 else "5"
		elif view == "back" and j > 0 and i % 2 == 1:
			w.cloak[p] = "3" if j == 3 else "2"
		# The apron: strings round the hips, a panel before them.
		if view == "front" and mid <= 1 and j > 0 or view == "side" and mid == 0 and j > 0:
			w.apron[p] = "2" if mid == 1 and i > 2 else "1"
		elif j == 2:
			w.apron[p] = "5"
		# On the neck.
		if j == 0 and view != "side" or j == 0 and i >= n - 2:
			w.beads[p] = ("1" if i % 2 == 0 else "4") if view != "back" else "3"
			w.fangs[p] = "3"
			w.amulet[p] = "3"
		if j == 1 and view != "back" and mid <= (1 if view == "front" else 0):
			if mid != 0 or view == "side":
				w.fangs[p] = "4"
			if mid == 0:
				w.amulet[p] = "1"
		if j == 2 and view == "front" and mid == 0:
			w.amulet[p] = "2"
		if j == 0:
			w.scarf[p] = "3" if last else ("1" if i < 2 else "2")
		var tail: bool = i == n - 2 if view == "front" else (i == n - 1 if view == "side" else i == 1)
		if tail and j in [1, 2]:
			w.scarf[p] = "1" if j == 1 else "4"
		# A shawl over the shoulders: its ends crossed on the breast, its corner down the back, a light fluffy edge.
		var hangs: int = {"front": [n, n, 1, -1], "back": [n, n, n, 0], "side": [n, n, -1, -1]}[view][j]
		if view == "side" and j == 2 and i < n - 1:
			w.shawl[p] = "4"
		elif mid <= hangs:
			var edge: bool = view == "front" and j == 2 and mid == 1 or view == "back" and (j == 2 and mid > 0 or j == 3)
			w.shawl[p] = "4" if edge else ("3" if view == "front" and mid == 0 and j > 0 else tone)
		if view != "side" and j == 1 and mid == n / 2:
			w.shawl[p + (Vector2i.LEFT if i == 0 else Vector2i.RIGHT)] = "4" if i == 0 else "2"
	# A cloak, a coat and a kilt stand out over the hips.
	for p: Vector2i in trunk:
		if trunk[p][0] == 3 and view != "side" and trunk[p][1] in [0, trunk[p][2] - 1]:
			var out := p + (Vector2i.LEFT if trunk[p][1] == 0 else Vector2i.RIGHT)
			w.cloak[out] = "3"
			w.kilt[out] = "5" if trunk[p][1] > 0 else "2"
			w.poncho[out] = "5"
	for p: Vector2i in feet:
		var i: int = feet[p][0]
		var n: int = feet[p][1]
		var dark: bool = feet[p][2]
		var low := not feet.has(p + Vector2i.DOWN)
		var tone := "3" if dark or i == n - 1 else "2"
		w.trousers[p] = tone if dark or i > 0 else "1"
		w.wraps[p] = ["1", "3"][(p.x + p.y) % 2] if not dark else "3"
		if not low:
			for shape: String in ["tall_boots", "high_boots", "felt_boots"]:
				w[shape][p] = "2" if dark else "1"
			continue
		w.boots[p] = "3" if dark or i > 0 else "1"
		if i % 2 == 0:
			w.sandals[p] = "3" if dark else "1"
		w.moccasins[p] = "4" if i == 0 and not dark else tone
		w.tall_boots[p] = "1" if i == 0 else tone
		w.high_boots[p] = "4" if i == 0 and not dark else tone
		w.felt_boots[p] = "3" if dark else ("1" if i == 0 else "2")
		w.snowshoes[p] = "5" if dark else "4"
		w.skates[p] = "5" if dark or i > 0 else "4"
		# What stands out round the foot: thick boots a pixel, a snowshoe's frame two, a skate's blade under it.
		var side := view == "side"
		var out_way := 0
		if side:
			out_way = -1 if i == 0 else (1 if i == n - 1 else 0)
		elif i == 0 and p.x <= 6:
			out_way = -1
		elif i == n - 1 and p.x >= 6:
			out_way = 1
		if out_way != 0:
			var q := p + Vector2i(out_way, 0)
			if not feet.has(q):
				w.felt_boots[q] = "3" if out_way > 0 or dark else "2"
				w.tall_boots[q] = "3" if out_way > 0 or dark else "1"
				w.snowshoes[q] = "5"
				w.snowshoes[q + Vector2i(out_way, 0)] = "2" if out_way < 0 else "1"
				w.snowshoes[q + Vector2i(out_way, 1)] = "3"
				w.snowshoes[q + Vector2i(0, 1)] = "2"
				w.skates[q + Vector2i.DOWN] = "2"
		w.snowshoes[p + Vector2i.DOWN] = "1"
		w.skates[p + Vector2i.DOWN] = "1"
	# The sleeves down to the hands' lower row, a bracelet on the wrist, a ring under it.
	for cells: Dictionary in near:
		var top := 1000
		var x0 := 1000
		for p: Vector2i in cells:
			top = mini(top, p.y)
			x0 = mini(x0, p.x)
		for i in 2:
			var p := Vector2i(x0 + i, top)
			w.sleeves[p] = "1" if i == 0 else "2"
			w.jacket_sleeves[p] = "1" if i == 0 else "2"
			w.bracelet[p] = "1" if i == 0 else "2"
		w.ring[Vector2i(x0 + (0 if x0 < 6 else 1), top + 1)] = "4"
	for p: Vector2i in far:
		if far[p]:
			w.sweater[p] = "3"
			w.jacket[p] = "3"
			w.bracelet[p] = "2"
	return w
