extends RefCounted
## A painting's picture (backlog 2в item 10, decision 210): the grid of points a canvas (an item
## with `canvas.width` and `canvas.height` in points, a point a voxel of its model, a pixel of the world)
## is painted with, kept as the placed thing's text (Placed `text`, a slot's text in the bag) the
## way a sign keeps its words. A point is bare canvas or a shade of a dye (an item with `dye`:
## light, middle, dark): the colours a painter has are the dyes' shades, three to a dye, in the
## dye's `paint` colours (plainer and brighter than its cloth's, user 2026-12-16).
##
## The text: the dyes used, by id, joined by commas, a ";", then a letter a point (DIGITS),
## row by row from the top left: BARE for bare canvas, else the digit of 1 + 3 × the dye's place
## in the list + its shade (0 light, 1 middle, 2 dark). So at most MOST_DYES dyes a picture.
## A picture of the photo mode (PhotoPrint) has colours of its own in place of dyes: a "#" and three
## colours of six hex digits each, light, middle and dark of nothing, up to PHOTO_INKS such threes.
## Then, for a frame other than the first of the canvas's `canvas.frames`, a ";" and its digit.
##
## A mosaic tile of the floor (`mosaic`, a canvas too) is laid of pebbles instead (items with `pebbles`, a point a
## pebble): their ids stand for the dyes' and the shade is always the middle one, as no two pebbles of a stone are
## quite alike: which of its three shades a point shows goes by its place (pebble_shade).

const Items := preload("res://src/shared/content/items.gd")

## A point's letter by its number (0 is never written: BARE stands for it).
const DIGITS := "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-_"
const BARE := "."
## The most dyes a picture's text can name: (DIGITS - 1) / 3.
const MOST_DYES := 21
## The longest text a canvas holds: the largest canvas, MOST_DYES ids, room to spare.
const MOST_TEXT := 2900
## The most threes of colours a photo's picture has, and the letters of one: "#" and three colours.
const PHOTO_INKS := 16
const INK_LETTERS := 19
## The mortar a mosaic tile shows where no pebble lies, in its three shades (point_colour).
const MORTAR: Array[Color] = [Color("#a19c90"), Color("#979286"), Color("#8d887c")]


## The points across and down of canvas `item` (its `canvas.width`, `canvas.height`), ZERO for
## an item that is none.
static func size_of(item: String) -> Vector2i:
	var rec := Items.get_item(item)
	var size := Vector2i(int(rec.get("canvas", {}).get("width", 0)), int(rec.get("canvas", {}).get("height", 0)))
	return size if size.x > 0 and size.y > 0 else Vector2i.ZERO


## The voxel level of canvas `item`'s model its picture's bottom row stands at (`canvas.at`).
static func bottom_of(item: String) -> int:
	return int(Items.get_item(item).get("canvas", {}).get("at", 0))


## Whether item `item` is a canvas to paint on.
static func is_canvas(item: String) -> bool:
	return size_of(item) != Vector2i.ZERO


## Whether item `item` is a mosaic tile of the floor: its picture is laid of pebbles.
static func is_mosaic(item: String) -> bool:
	return is_canvas(item) and Items.get_item(item).get("mosaic", false)


## Whether item `id` is what a picture on `item` is made of: pebbles for a mosaic, a dye for any other canvas.
static func is_paint(id: String, item := "") -> bool:
	return Items.is_pebbles(id) if is_mosaic(item) else Items.is_dye(id)


## The pictures a mosaic tile may be laid with at a tap (its `canvas.patterns`), made safe.
static func patterns_of(item: String) -> Array[String]:
	var out: Array[String] = []
	for text: String in Items.get_item(item).get("canvas", {}).get("patterns", []):
		out.append(clean(item, text))
	return out


## Every dye of the game (the kinds of pebbles for a mosaic `item`): the painter's palette, as a painter's box is laid
## out: the greys from white to black, then the colours round the wheel from red (by their middle shade's hue).
static func palette(item := "") -> PackedStringArray:
	var out: Array[String] = []
	for id in Items.IDS:
		if is_paint(id, item):
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool: return _place(a) < _place(b))
	return PackedStringArray(out)


## Where dye `dye` stands among the dyes, for sorting any list of them (greys, then the wheel).
static func rank(dye: String) -> float:
	return _place(dye)


## Items `ids` with the dyes among them put in the palette's order, each into a place a dye held:
## the rest keep theirs (so a list sorted by kind stays so).
static func dyes_in_order(ids: Array) -> Array:
	var at := []
	var dyes := []
	for i in ids.size():
		if Items.is_dye(ids[i]):
			at.append(i)
			dyes.append(ids[i])
	dyes.sort_custom(func(a: String, b: String) -> bool: return _place(a) < _place(b))
	var out := ids.duplicate()
	for k in at.size():
		out[at[k]] = dyes[k]
	return out


## Where dye `dye` stands in the palette (see palette): a grey by its lightness, a colour after
## every grey by its hue.
static func _place(dye: String) -> float:
	var c := shade_colour(dye, 1)
	return 1.0 - c.v if c.s < 0.2 else 2.0 + fposmod(c.h + 0.04, 1.0)


## The colour of shade `shade` (0..2) of dye `dye` on a canvas (its `paint`, else its `dye`),
## white for one that is no dye.
static func shade_colour(dye: String, shade: int) -> Color:
	if is_ink(dye):
		return Color(dye.substr(1 + 6 * clampi(shade, 0, 2), 6))
	var p = Items.get_item(dye).get("paint", [])
	var s: Array = p if p is Array and p.size() == 3 else Items.get_item(dye).get("pebbles", []) if Items.is_pebbles(dye) else Items.dye_shades(dye)
	return Color(s[clampi(shade, 0, 2)]) if s.size() == 3 else Color.WHITE


## Whether `dye` is three colours of a photo, not a dye ("#" and 18 hex digits).
static func is_ink(dye: String) -> bool:
	if dye.length() != INK_LETTERS or dye[0] != "#":
		return false
	for i in range(1, INK_LETTERS):
		if not dye[i] in "0123456789abcdef":
			return false
	return true


## Whether picture text `text` is a photo's: colours of its own, no dyes.
static func is_photo(text: String) -> bool:
	return text.begins_with("#")


## Whether a photo may be put on canvas `item` (one with `photo_needs`).
static func takes_photo(item: String) -> bool:
	return is_canvas(item) and not Items.get_item(item).get("photo_needs", {}).is_empty()


## Whether canvas `item` with picture text `text` has nothing painted on it by a player: bare, or
## as it came from the workbench.
static func untouched(item: String, text: String) -> bool:
	var points: PackedByteArray = read(item, text).points
	return points.count(0) == points.size() or points == read(item, made(item)).points and not is_photo(text)


## Whether canvas `item` lies flat on the floor (a woven rug, backlog 2г item 25: not `wall`):
## its picture on its top face, the top row at the far (north) edge, a fringe for a frame.
static func lies(item: String) -> bool:
	var rec := Items.get_item(item)
	return is_canvas(item) and not rec.get("wall", false) and not rec.get("banner", false)


## The colour of the fringe at the short ends of a canvas lying on the floor (its `canvas.fringe`),
## transparent for none.
static func fringe_of(item: String) -> Color:
	var c = Items.get_item(item).get("canvas", {}).get("fringe")
	return c if c is Color else Color(0, 0, 0, 0)


## The colours canvas `item`'s frame may be chosen in (its `canvas.frames`; one dark wood if none).
static func frames_of(item: String) -> Array[Color]:
	var out: Array[Color] = []
	for c in Items.get_item(item).get("canvas", {}).get("frames", []):
		out.append(Color(c))
	if out.is_empty():
		out.append(Color("#5c3820"))
	return out


## The colour of frame `frame` of canvas `item` (the first for one it has not).
static func frame_colour(item: String, frame: int) -> Color:
	var frames := frames_of(item)
	return frames[frame] if frame >= 0 and frame < frames.size() else frames[0]


## Text `text` of canvas `item` read: {"size": its points, "dyes": the dyes named,
## "points": PackedByteArray, a byte a point row by row, 0 bare, else 1 + 3 × dye + shade,
## "frame": the frame's place in its `canvas.frames`}. What does not read (a short text, an
## unknown letter, a frame it has not) is bare, the first frame.
static func read(item: String, text: String) -> Dictionary:
	var size := size_of(item)
	var points := PackedByteArray()
	points.resize(size.x * size.y)
	var dyes: PackedStringArray = []
	var frame := 0
	var parts := text.split(";", true, 2)
	if parts.size() == 3:
		var f := DIGITS.find(parts[2].left(1))
		frame = f if f > 0 and f < frames_of(item).size() else 0
	if parts.size() >= 2:
		for id in parts[0].split(",", false):
			if dyes.size() < (PHOTO_INKS if is_photo(text) else MOST_DYES):
				dyes.append(id)
		var body: String = parts[1]
		for i in mini(body.length(), points.size()):
			var ch := body[i]
			if ch == BARE:
				continue
			var k := DIGITS.find(ch)
			if k >= 1 and (k - 1) / 3 < dyes.size():
				points[i] = k
	return {"size": size, "dyes": dyes, "points": points, "frame": frame}


## The text of a picture of dyes `dyes` and points `points` (as read gives them) in frame
## `frame`: the dyes no point uses and those that are no dye any more (a mod left out) dropped,
## their points bare. "" for a picture all bare in the first frame. `item` is the canvas, for a mosaic (is_paint).
static func write(dyes: PackedStringArray, points: PackedByteArray, frame := 0, item := "") -> String:
	var mosaic := is_mosaic(item)
	var keep := {}
	for p in points:
		if p > 0 and (p - 1) / 3 < dyes.size() and (is_paint(dyes[(p - 1) / 3], item) or is_ink(dyes[(p - 1) / 3])):
			keep[(p - 1) / 3] = true
	var tail := ";" + DIGITS[frame] if frame > 0 and frame < DIGITS.length() else ""
	if keep.is_empty():
		return "" if tail == "" else ";" + BARE.repeat(points.size()) + tail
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
		body[i] = DIGITS[1 + moved[d] * 3 + (1 if mosaic else (p - 1) % 3)] if p > 0 and moved.has(d) else BARE
	return ",".join(names) + ";" + "".join(body) + tail


## Text `text` made safe for canvas `item`: read and written again (see write), "" for an
## item that is no canvas.
static func clean(item: String, text: String) -> String:
	if not is_canvas(item):
		return ""
	if is_rug(item) and not text.contains(";"):
		# A rug from before rugs were woven to a pattern (user's pick 5Б): "" or the dye a vat dyed it.
		return _rewoven(item, text)
	if text == "":
		return ""
	var r := read(item, text.left(MOST_TEXT))
	var photo := is_photo(text) and takes_photo(item)
	for i in r.dyes.size():
		# A photo's colours only where one may be, and never beside dyes.
		if is_ink(r.dyes[i]) != photo:
			r.dyes[i] = ""
	var out := write(r.dyes, r.points, r.frame, item)
	# A rug woven bare keeps a ";", so that it is not taken for an old one.
	return ";" if out == "" and is_rug(item) else out


## Whether canvas `item` is a woven rug (a `canvas.fringe`; on the floor or hung on a wall): its
## bare picture is ";", a text with no ";" is a rug's from before it was a canvas (clean).
static func is_rug(item: String) -> bool:
	return is_canvas(item) and fringe_of(item).a > 0.0


## The picture of a rug from before rugs were woven to a pattern (clean), with text `old`
## ("" or the dye it was dyed with): the pattern it is made with (`canvas.picture`), the pattern's
## first dye that dye.
static func _rewoven(item: String, old: String) -> String:
	var made := str(Items.get_item(item).get("canvas", {}).get("picture", ""))
	if not made.contains(";"):
		return ";"
	var r := read(item, made)
	var dyes: PackedStringArray = r.dyes
	var dye := Items.canon(old)
	if old != "" and Items.is_dye(dye) and dyes.size() > 0 and not dyes.has(Items.get_item(dye).id):
		dyes[0] = Items.get_item(dye).id
	var woven := write(dyes, r.points, r.frame)
	# With none of the pattern's dyes left (a mod left out) it is bare; "" would be taken for an old rug without end.
	return clean(item, woven if woven != "" else ";")


## The picture canvas `item` comes painted with from the workbench (its `canvas.picture`, made
## safe; user 2026-12-16), "" for a bare one.
static func made(item: String) -> String:
	return clean(item, str(Items.get_item(item).get("canvas", {}).get("picture", "")))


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


## Which of the three shades of its stone the pebble at point `at` of a mosaic shows: half of them the middle one.
static func pebble_shade(at: Vector2i) -> int:
	var h := absi(at.x * 73856093 ^ at.y * 19349663 ^ 0x5bd1e995)
	h = (h ^ (h >> 13)) * 1274126177 & 0x7fffffff
	return [0, 1, 1, 2][(h >> 11) & 3]


## The colour of point `at` (byte `p`) of a picture on canvas `item` with paints `dyes`, `bare` for bare canvas: a
## mosaic's pebble in the shade of its place, its mortar where none lies.
static func point_colour(item: String, p: int, dyes: PackedStringArray, at: Vector2i, bare: Color) -> Color:
	if not is_mosaic(item):
		return colour_of(p, dyes, bare)
	var shade := pebble_shade(at)
	if p <= 0 or (p - 1) / 3 >= dyes.size():
		return MORTAR[shade]
	return shade_colour(dyes[(p - 1) / 3], shade)
