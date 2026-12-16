extends RefCounted
## A painting's picture (backlog 2в item 10, decision 210): the grid of points a canvas (an item
## with `canvas_width` and `canvas_height` in points, a point a voxel of its model, a pixel of the world)
## is painted with, kept as the placed thing's text (Placed `text`, a slot's text in the bag) the
## way a sign keeps its words. A point is bare canvas or a shade of a dye (an item with `dye`:
## light, middle, dark): the colours a painter has are the dyes' shades, three to a dye.
##
## The text: the dyes used, by id, joined by commas, a ";", then a letter a point (DIGITS),
## row by row from the top left: BARE for bare canvas, else the digit of 1 + 3 × the dye's place
## in the list + its shade (0 light, 1 middle, 2 dark). So at most MOST_DYES dyes a picture.

const Items := preload("res://src/shared/content/items.gd")

## A point's letter by its number (0 is never written: BARE stands for it).
const DIGITS := "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-_"
const BARE := "."
## The most dyes a picture's text can name: (DIGITS - 1) / 3.
const MOST_DYES := 21
## The longest text a canvas holds: the largest canvas, MOST_DYES ids, room to spare.
const MOST_TEXT := 1400


## The points across and down of canvas `item` (its `canvas_width`, `canvas_height`), ZERO for
## an item that is none.
static func size_of(item: String) -> Vector2i:
	var rec := Items.get_item(item)
	var size := Vector2i(int(rec.get("canvas_width", 0)), int(rec.get("canvas_height", 0)))
	return size if size.x > 0 and size.y > 0 else Vector2i.ZERO


## The voxel level of canvas `item`'s model its picture's bottom row stands at (`canvas_at`).
static func bottom_of(item: String) -> int:
	return int(Items.get_item(item).get("canvas_at", 0))


## Whether item `item` is a canvas to paint on.
static func is_canvas(item: String) -> bool:
	return size_of(item) != Vector2i.ZERO


## Every dye of the game, in the order the content loaded them: the painter's palette.
static func palette() -> PackedStringArray:
	var out: PackedStringArray = []
	for id in Items.IDS:
		if Items.is_dye(id):
			out.append(id)
	return out


## The colour of shade `shade` (0..2) of dye `dye`, white for one that is no dye.
static func shade_colour(dye: String, shade: int) -> Color:
	var s := Items.dye_shades(dye)
	return Color(s[clampi(shade, 0, 2)]) if s.size() == 3 else Color.WHITE


## Text `text` of canvas `item` read: {"size": its points, "dyes": the dyes named,
## "points": PackedByteArray, a byte a point row by row, 0 bare, else 1 + 3 × dye + shade}.
## What does not read (a short text, an unknown letter, a dye named twice) is bare.
static func read(item: String, text: String) -> Dictionary:
	var size := size_of(item)
	var points := PackedByteArray()
	points.resize(size.x * size.y)
	var dyes: PackedStringArray = []
	var parts := text.split(";", true, 1)
	if parts.size() == 2:
		for id in parts[0].split(",", false):
			if dyes.size() < MOST_DYES:
				dyes.append(id)
		var body: String = parts[1]
		for i in mini(body.length(), points.size()):
			var ch := body[i]
			if ch == BARE:
				continue
			var k := DIGITS.find(ch)
			if k >= 1 and (k - 1) / 3 < dyes.size():
				points[i] = k
	return {"size": size, "dyes": dyes, "points": points}


## The text of a picture of dyes `dyes` and points `points` (as read gives them): the dyes no
## point uses and those that are no dye any more (a mod left out) dropped, their points bare.
## "" for a picture all bare.
static func write(dyes: PackedStringArray, points: PackedByteArray) -> String:
	var keep := {}
	for p in points:
		if p > 0 and (p - 1) / 3 < dyes.size() and Items.is_dye(dyes[(p - 1) / 3]):
			keep[(p - 1) / 3] = true
	if keep.is_empty():
		return ""
	var order := keep.keys()
	order.sort()
	var names: PackedStringArray = []
	var moved := {}
	for d: int in order:
		moved[d] = names.size()
		names.append(dyes[d])
	var body := PackedStringArray()
	body.resize(points.size())
	for i in points.size():
		var p := points[i]
		var d := (p - 1) / 3
		body[i] = DIGITS[1 + moved[d] * 3 + (p - 1) % 3] if p > 0 and moved.has(d) else BARE
	return ",".join(names) + ";" + "".join(body)


## Text `text` made safe for canvas `item`: read and written again (see write), "" for an
## item that is no canvas.
static func clean(item: String, text: String) -> String:
	if not is_canvas(item) or text == "":
		return ""
	var r := read(item, text.left(MOST_TEXT))
	return write(r.dyes, r.points)


## The dyes picture text `text` of canvas `item` paints with (each once).
static func dyes_used(item: String, text: String) -> PackedStringArray:
	var r := read(item, text)
	var seen := {}
	for p in r.points:
		if p > 0:
			seen[r.dyes[(p - 1) / 3]] = true
	return PackedStringArray(seen.keys())


## The colour of point byte `p` of a picture with dyes `dyes`, `bare` for bare canvas.
static func colour_of(p: int, dyes: PackedStringArray, bare: Color) -> Color:
	if p <= 0 or (p - 1) / 3 >= dyes.size():
		return bare
	return shade_colour(dyes[(p - 1) / 3], (p - 1) % 3)
