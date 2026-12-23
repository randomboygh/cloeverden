extends RefCounted
## A collectible card in a few points (docs/systems/cards.md): its front in SIZE of them, for a wall (CardModel) and the
## message of a part (HudMessages), and in ICON of them, for a slot of the bag (ItemIcons). The picture is the card's `mini`:
## "#", its 16 colours as RRGGBB, ":", a letter 0-f a point, row by row (tools/art/cards/make_cards.py `minis`); a card
## without one (a mod's) has its picture made that small. The frame is its grade's, drawn here.

const Cards := preload("res://src/shared/content/cards.gd")
const Content := preload("res://src/shared/content/content.gd")

const SIZE := Vector2i(16, 24)
const ICON := Vector2i(9, 12)
## Where in the front the picture is.
const WINDOW := Rect2i(2, 3, 12, 18)
const COLOURS := 16
## The frames by grade: the colours of the letters ("." none); the three rows over the picture; the rows beside it in turn,
## the two points to the left of it and to the right; the three rows under it.
const FRAMES := [
	{"colours": {"l": "efe3c2", "m": "d9c89c", "d": "b7a06e", "o": "8c754a"},
		"top": ["lmmmlmmmmlmmmm..", "mlllllllllllllm.", "mlddddddddddddlm"], "side": ["mllm", "mlld", "dllm"],
		"low": ["mlddddddddddddlm", "mllldooododlllld", ".mmmmdmmmmmmdmm."]},
	{"colours": {"w": "ffcfa0", "l": "e8935c", "m": "b9623a", "d": "7f3a22", "o": "3f1c16"},
		"top": ["lllllllllllllllm", "lwmmmmmmmmmmmmwd", "lmoooooooooooomd"], "side": ["lmmd", "ldmd"],
		"low": ["lmoooooooooooomd", "lwmdllllllllldwd", "mddddddddddddddd"]},
	{"colours": {"w": "ffffff", "l": "d3e0ee", "m": "93a9c0", "d": "56697f", "o": "232c3b"},
		"top": ["w.....lwwl.....w", "lwllllwmmwllllwm", "lmooooommoooooom"], "side": ["lmlm", "wmlm", "lmld"],
		"low": ["lmoooooooooooomd", "lwmddddddddddmwd", "m..mmmmddmmmm..d"]},
	{"colours": {"w": "fff6c0", "l": "ffd758", "m": "dd9a26", "d": "96590f", "o": "3d1f0c", "r": "d8344a"},
		"top": ["wl...lwrrwl...lw", "lwllwwmmmmwwllwm", "lmmoooddddooommd"], "side": ["wmlm", "ldwd", "mwml", "dldw"],
		"low": ["lmmooooooooooomd", "lwmwddddddddwmwd", "ml..mllwwllm..md"]},
	{"colours": {"w": "ffffff", "l": "ffe08a", "m": "d79a3a", "o": "2a1230", "p": "ffb6dc", "q": "a8e6ff", "r": "cdb0ff",
			"s": "b8ffe0", "1": "ff4f6d", "2": "4fc3ff", "3": "b86bff"},
		"top": ["13.31lw22wl13.31", "3wpqlswllwsqlpw3", "lpoooolllloooopl"], "side": ["lqsl", "lrpl", "lsql", "lprl"],
		"low": ["lpooooooooooooql", "1wrsplllllllpsw1", "31.13l2ww2l31.13"]},
]
## A sketch is drawn in ink on paper; how the parts of it not got yet are darkened.
const INK := Color("5c4832")
const PAPER := Color("e9dcb8")
const GONE := Color(0.0, 0.0, 0.0, 0.35)

## Card id -> its picture (an Image of WINDOW's size).
static var _pictures := {}


## The front of card `card` in grade `grade`; of a sketch not whole yet only its first `parts` quarters.
static func front(card: String, grade: int, parts := Cards.PARTS) -> Image:
	var out := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var pic := picture(card)
	var look: Dictionary = FRAMES[grade]
	for y in SIZE.y:
		for x in SIZE.x:
			var c := Color.TRANSPARENT
			if WINDOW.has_point(Vector2i(x, y)):
				c = pic.get_pixel(x - WINDOW.position.x, y - WINDOW.position.y)
				if grade == 0:
					c = _inked(c)
			else:
				var letter := _letter(look, x, y)
				if letter != ".":
					c = Color(look.colours[letter])
			if c.a > 0.0 and _quarter(x, y) >= parts:
				c = GONE
			out.set_pixel(x, y, c)
	return out


## Card `card` in grade `grade` as a thing in the bag: ICON of points in a square of 12, a frame a point wide.
static func icon(card: String, grade: int) -> Image:
	var out := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	var pic: Image = picture(card).duplicate()
	pic.resize(ICON.x - 2, ICON.y - 2, Image.INTERPOLATE_TRILINEAR)
	var colours: Dictionary = FRAMES[grade].colours
	var light := Color(colours.l)
	var dark := Color(colours.get("d", colours.get("r")))
	for y in ICON.y:
		for x in ICON.x:
			var c := dark if x == ICON.x - 1 or y == ICON.y - 1 else light
			if x > 0 and y > 0 and x < ICON.x - 1 and y < ICON.y - 1:
				c = pic.get_pixel(x - 1, y - 1)
				if grade == 0:
					c = _inked(c)
			elif (x == 0 or x == ICON.x - 1) and (y == 0 or y == ICON.y - 1):
				c = Color.TRANSPARENT if grade == 0 else Color(colours.get("1", colours.get("w")))
			elif grade >= 3 and y == 0 and x == ICON.x / 2:
				c = Color(colours.get("2", colours.get("r")))
			out.set_pixel(x + 1, y, c)
	return out


## The picture of card `card` in WINDOW's points, made once.
static func picture(card: String) -> Image:
	if _pictures.has(card):
		return _pictures[card]
	var out := Image.create(WINDOW.size.x, WINDOW.size.y, false, Image.FORMAT_RGBA8)
	out.fill(Color(FRAMES[1].colours.o))
	var rec: Dictionary = Cards.get_record(card)
	var text: String = rec.get("mini", "")
	if valid(text):
		var colours: Array[Color] = []
		for i in COLOURS:
			colours.append(Color(text.substr(1 + i * 6, 6)))
		for i in WINDOW.size.x * WINDOW.size.y:
			out.set_pixel(i % WINDOW.size.x, i / WINDOW.size.x, colours[text[2 + COLOURS * 6 + i].hex_to_int()])
	else:
		var t := Content.texture(Content.asset(rec, rec.picture)) if rec.get("picture", "") != "" else null
		if t != null:
			var img := t.get_image()
			img.convert(Image.FORMAT_RGBA8)
			# The first of the panels it has (CardFace), without its edges, which the frame covers.
			var wide := mini(img.get_width(), roundi(img.get_height() * 0.84))
			img = img.get_region(Rect2i(wide / 8, img.get_height() / 12, wide * 3 / 4, img.get_height() * 5 / 6))
			img.resize(WINDOW.size.x, WINDOW.size.y, Image.INTERPOLATE_TRILINEAR)
			out = img
	_pictures[card] = out
	return out


## Whether `text` is a card's `mini`.
static func valid(text: String) -> bool:
	var parts := text.split(":")
	return parts.size() == 2 and parts[0].length() == 1 + COLOURS * 6 and parts[0].begins_with("#") \
		and parts[0].substr(1).is_valid_hex_number() and parts[1].length() == WINDOW.size.x * WINDOW.size.y and parts[1].is_valid_hex_number()


## Forgets the pictures made: the mods were read anew (ItemIcons.forget).
static func forget() -> void:
	_pictures.clear()


static func _letter(look: Dictionary, x: int, y: int) -> String:
	var under := y - WINDOW.end.y
	if y < WINDOW.position.y or under >= 0:
		return (look.top[y] if under < 0 else look.low[under])[x]
	var row: String = look.side[(y - WINDOW.position.y) % look.side.size()]
	return row[x] if x < WINDOW.position.x else row[x - WINDOW.size.x]


## Which part of a sketch point `x`, `y` is on, as shaders/card.gdshader tears it (part_of): 0 the first got.
static func _quarter(x: int, y: int) -> int:
	if x < SIZE.x / 2:
		return 0 if y < SIZE.y / 2 else 3
	return 2 if y < SIZE.y / 2 else 1


static func _inked(c: Color) -> Color:
	return INK.lerp(PAPER, snappedf(clampf((c.get_luminance() - 0.12) / 0.62, 0.0, 1.0), 0.25))
