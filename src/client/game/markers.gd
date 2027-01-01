extends RefCounted
## The markers the player sets on the map: a column, a colour, a picture (ICONS, or none)
## and a name each (backlog 2к item 4), drawn on the whole map as pins of their colour with
## the picture on them (a flag without one) and the name under them, and on the minimap as
## the picture in the colour (a dot without one), kept at its edge while beyond it;
## kept in the player's save (see SaveGame.track) and listed on the playtest page,
## which can take the player to any of them. It also keeps what the player did to the
## discovered places (Knowledge.places, PlaceMarks): the names and colours given, the ones
## taken off the map; which sacks have no mark on the screen (put_sack_off); and which markers and
## places are kept on the screen (pinned, PointWay).

const UiStyle := preload("res://src/client/common/ui_style.gd")

## The colours a marker can have: name and colour.
const COLORS := [
	["[red]", Color("#e0483a")], ["[orange]", Color("#ee8a2e")], ["[yellow]", Color("#f2d24a")],
	["[green]", Color("#6cc24a")], ["[light_blue]", Color("#55b4ec")], ["[purple]", Color("#b07ae0")],
	["[marker_pink]", Color("#f08cb8")], ["[marker_white]", Color("#ece6da")],
]
## How many markers a player keeps at most.
const MAX := 64
## How many hidden places, and how many renamed or recoloured, are kept at most.
const HIDDEN_MOST := 512
## What the keys of the sacks put away begin with in `hidden` (put_sack_off).
const SACK_KEY := "sack "
## How many markers and places together are kept on the screen at most (pinned): more would hide the game on a phone.
const PINNED_MOST := 5
## The most letters of a marker's name.
const NAME_MOST := 20
## The pictures a marker can have: id, name (a key) and the drawing, "#" a pixel of the picture
## (at most 7 by 7), drawn in white or dark on the colour of the pin (pin_image) or in the
## colour itself outlined dark (dot_image).
const ICONS := [
	["home", "[marker_home]", ["...#...", "..###..", ".#####.", "#######", ".##.##.", ".##.##.", ".##.##."]],
	["cave", "[marker_cave]", ["..###..", ".#####.", "###.###", "##...##", "##...##", "#.....#", "#.....#"]],
	["ore", "[marker_ore]", [".#####.", "##.#.##", "#..#..#", "...#...", "...#...", "...#...", "...#..."]],
	["danger", "[marker_danger]", [".#####.", "#######", "#..#..#", "#######", ".##.##.", ".#####.", ".#.#.#."]],
	["treasure", "[marker_treasure]", ["##...##", "###.###", ".#####.", "..###..", ".#####.", "###.###", "##...##"]],
	["water", "[marker_water]", ["..##..#", ".####.#", "#.#####", "######.", ".####.#", "..##..#"]],
	["field", "[marker_field]", ["##...##", "###.###", ".##.##.", "...#...", "...#...", "#######"]],
	["forest", "[marker_forest]", ["...#...", "..###..", ".#####.", "..###..", ".#####.", "#######", "...#..."]],
	["boat", "[marker_boat]", ["...#...", "...##..", "...###.", "...####", "...#...", "#######", ".#####."]],
	["mountain", "[marker_mountain]", ["...#...", "..###..", "..####.", ".######", ".######", "#######"]],
	["star", "[marker_star]", ["...#...", "..###..", "#######", ".#####.", "..###..", ".##.##.", ".#...#."]],
	["beasts", "[marker_beasts]", ["..#.#..", "#.#.#.#", "#.....#", "..###..", ".#####.", ".#####.", ".##.##."]],
	["camp", "[marker_camp]", ["...#...", "..##.#.", ".####..", ".#####.", ".##.##.", "..#.#..", "#######"]],
	["mushroom", "[marker_mushroom]", ["..###..", ".##.##.", "####.##", "#######", "..###..", "..###..", "..###.."]],
	["question", "[marker_question]", [".####.", "##..##", "....##", "...##.", "..##..", "......", "..##.."]],
]
## The pin's plate (pin_image): its side, and the stem under it to the spot.
const PIN := 11
const STEM := 3

## {"cell": Vector2i column, "color": index into COLORS, "icon": an id of ICONS or "",
## "name": what the player called it, "" for none, "shared": shown to the player's team (the
## map's «Видна команде», Team.sync_marks), "pinned": kept on the screen} each, the first set first.
var list: Array = []
## The discovered places hidden from the map: "kind x z" -> true (see hide_place).
var hidden := {}
## The discovered places renamed or recoloured: "kind x z" -> [name ("" its own), colour
## (an index into COLORS, -1 its own light plate)].
var place_edits := {}
## The discovered places kept on the screen: "kind x z" -> [kind, x, z].
var place_pins := {}
## A marker was set, recoloured or taken off, or a place hidden.
signal changed


## Pictures made by pin_image and dot_image, by their id, colour and kind.
static var _images := {}


## Sets a marker of colour `color` at column `cell`, with picture `icon` and name `name`;
## the index of the new marker, -1 when there are MAX already.
func add(cell: Vector2i, color: int, icon := "", name := "") -> int:
	if list.size() >= MAX:
		return -1
	list.append({"cell": cell, "color": clampi(color, 0, COLORS.size() - 1), "icon": clean_icon(icon),
		"name": clean_name(name), "shared": false, "pinned": false})
	changed.emit()
	return list.size() - 1


func set_icon(i: int, icon: String) -> void:
	if i >= 0 and i < list.size() and list[i].icon != clean_icon(icon):
		list[i].icon = clean_icon(icon)
		changed.emit()


## Shows marker `i` to the player's team (`on`) or keeps it the player's own.
func set_shared(i: int, on: bool) -> void:
	if i >= 0 and i < list.size() and list[i].get("shared", false) != on:
		list[i].shared = on
		changed.emit()


## Keeps marker `i` on the screen (`on`) or no more. False when PINNED_MOST are kept already.
func pin(i: int, on: bool) -> bool:
	if i < 0 or i >= list.size() or list[i].get("pinned", false) == on:
		return true
	if on and pins_full():
		return false
	list[i].pinned = on
	changed.emit()
	return true


## The same for the discovered place `p`.
func pin_place(p: Array, on: bool) -> bool:
	var key := place_key(p)
	if place_pins.has(key) == on:
		return true
	if on and pins_full():
		return false
	if on:
		place_pins[key] = [p[0], int(p[1]), int(p[2])]
	else:
		place_pins.erase(key)
	changed.emit()
	return true


## Takes off the screen the pins of places for which `gone` (called with the pin) is true.
func drop_pins(gone: Callable) -> void:
	for p: Array in place_pins.values():
		if gone.call(p):
			pin_place(p, false)


func is_pinned_place(p: Array) -> bool:
	return place_pins.has(place_key(p))


func pins_full() -> bool:
	return pinned().size() >= PINNED_MOST


## What is kept on the screen: [key, the marker's Dictionary or the place's [kind, x, z]] each, the markers first. The key
## holds as long as the point is there.
func pinned() -> Array:
	var out := []
	var had := {}
	for m: Dictionary in list:
		var key := "marker %d %d" % [m.cell.x, m.cell.y]
		if m.get("pinned", false) and not had.has(key):
			had[key] = true
			out.append([key, m])
	for key: String in place_pins:
		out.append([key, place_pins[key]])
	return out


## The markers shown to the team, as the server takes them (Protocol.MARKS_SHARE): [[x, z,
## colour, picture id, name]…].
func shared_list() -> Array:
	var out := []
	for m: Dictionary in list:
		if m.get("shared", false):
			out.append([m.cell.x, m.cell.y, m.color, m.icon, m.name])
	return out


func rename(i: int, name: String) -> void:
	if i >= 0 and i < list.size() and list[i].name != clean_name(name):
		list[i].name = clean_name(name)
		changed.emit()


## `icon` when it is an id of ICONS, else "".
static func clean_icon(icon: String) -> String:
	for e: Array in ICONS:
		if e[0] == icon:
			return icon
	return ""


## A name as a marker keeps it: on one line, a control mark made a space, at most NAME_MOST letters.
static func clean_name(name: String) -> String:
	var out := ""
	for ch in name:
		out += ch if ch.unicode_at(0) >= 32 and ch.unicode_at(0) != 127 else " "
	return out.strip_edges().left(NAME_MOST)


## The drawing of picture `icon` (ICONS), [] for none.
static func drawing(icon: String) -> Array:
	for e: Array in ICONS:
		if e[0] == icon:
			return e[2]
	return []


## The pin of a marker on the whole map: a round plate of `color` outlined dark with picture
## `icon` on it (white on a dark colour, dark on a light one; `lit` outlines it in the
## accent) and a stem under it whose tip, the image's bottom middle pixel, is the spot.
static func pin_image(icon: String, color: Color, lit := false) -> Texture2D:
	var key := "pin %s %s %s" % [icon, color.to_html(), lit]
	if not _images.has(key):
		var face := Color.WHITE if color.get_luminance() < 0.55 else UiStyle.DARK_INK
		_images[key] = plate_image(drawing(icon), color, face, lit)
	return _images[key]


## A round plate of `color` outlined dark (in the accent when `lit`) with drawing `rows` on it
## in `face`, and a stem under it whose tip, the image's bottom middle pixel, is the spot.
static func plate_image(rows: Array, color: Color, face: Color, lit := false) -> Texture2D:
	var w := PIN + 2
	var img := Image.create_empty(w, PIN + 2 + STEM, false, Image.FORMAT_RGBA8)
	var ink := UiStyle.ACCENT if lit else UiStyle.DARK_INK
	var mid := (w - 1) * 0.5
	for y in PIN + 2:
		for x in w:
			var d := Vector2(x - mid, y - mid).length()
			if d <= mid + 0.25:
				img.set_pixel(x, y, ink if d > mid - 1.0 else color)
	for y in STEM:
		img.fill_rect(Rect2i(int(mid) - 1, PIN + 1 + y, 3, 1), ink)
		if y < STEM - 1:
			img.set_pixel(int(mid), PIN + 1 + y, color.darkened(0.3))
	var at := Vector2i((w - _width(rows)) / 2, (PIN + 2 - rows.size()) / 2)
	for y in rows.size():
		for x in (rows[y] as String).length():
			if rows[y][x] == "#":
				img.set_pixel(at.x + x, at.y + y, face)
	return ImageTexture.create_from_image(img)


## Picture `icon` of a marker on the minimap: drawn in `color`, outlined dark.
static func dot_image(icon: String, color: Color) -> Texture2D:
	var key := "dot %s %s" % [icon, color.to_html()]
	if not _images.has(key):
		_images[key] = outlined_image(drawing(icon), color)
	return _images[key]


## Drawing `rows` in `color`, outlined dark.
static func outlined_image(rows: Array, color: Color) -> Texture2D:
	var img := Image.create_empty(_width(rows) + 2, rows.size() + 2, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in (rows[y] as String).length():
			if rows[y][x] == "#":
				for o: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(2, 1), Vector2i(1, 2)]:
					var q := Vector2i(x, y) + o
					if img.get_pixelv(q).a == 0.0:
						img.set_pixelv(q, UiStyle.DARK_INK)
	for y in rows.size():
		for x in (rows[y] as String).length():
			if rows[y][x] == "#":
				img.set_pixel(x + 1, y + 1, color)
	return ImageTexture.create_from_image(img)


## Drawing `rows` alone in `color`, as large as it is (a mark on the screen, PointWay).
static func face_image(rows: Array, color: Color) -> Texture2D:
	var key := "face %s %s" % ["/".join(rows), color.to_html()]
	if not _images.has(key):
		var img := Image.create_empty(maxi(_width(rows), 1), maxi(rows.size(), 1), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in (rows[y] as String).length():
				if rows[y][x] == "#":
					img.set_pixel(x, y, color)
		_images[key] = ImageTexture.create_from_image(img)
	return _images[key]


## Picture `icon` alone in `color`, for a button that picks it.
static func button_image(icon: String, color: Color) -> Texture2D:
	var key := "button %s %s" % [icon, color.to_html()]
	if _images.has(key):
		return _images[key]
	var rows := drawing(icon)
	var img := Image.create_empty(7, 7, false, Image.FORMAT_RGBA8)
	var at := Vector2i((7 - _width(rows)) / 2, (7 - rows.size()) / 2)
	for y in rows.size():
		for x in (rows[y] as String).length():
			if rows[y][x] == "#":
				img.set_pixel(at.x + x, at.y + y, color)
	_images[key] = ImageTexture.create_from_image(img)
	return _images[key]


static func _width(rows: Array) -> int:
	var w := 0
	for r: String in rows:
		w = maxi(w, r.length())
	return w


func recolor(i: int, color: int) -> void:
	if i >= 0 and i < list.size():
		list[i].color = clampi(color, 0, COLORS.size() - 1)
		changed.emit()


func remove(i: int) -> void:
	if i >= 0 and i < list.size():
		list.remove_at(i)
		changed.emit()



## Hides place `p` ([kind, x, z] of Knowledge.places) from the map for good.
func hide_place(p: Array) -> void:
	var key := place_key(p)
	if not hidden.has(key):
		hidden[key] = true
		place_edits.erase(key)
		place_pins.erase(key)
		changed.emit()


## Puts away the mark on the screen of the sack of a death gone on game day `ends`, or brings it back (SackWay);
## `lying` are the last days of the sacks that lie: of the others nothing is kept.
func put_sack_off(ends: float, off: bool, lying: Array) -> void:
	if off == sack_off(ends):
		return
	var kept := lying.map(sack_key)
	for key: String in hidden.keys():
		if key.begins_with(SACK_KEY) and not key in kept:
			hidden.erase(key)
	if off:
		hidden[sack_key(ends)] = true
	else:
		hidden.erase(sack_key(ends))
	changed.emit()


func sack_off(ends: float) -> bool:
	return hidden.has(sack_key(ends))


static func sack_key(ends: float) -> String:
	return SACK_KEY + "%.4f" % ends


## The name the player gave place `p`, "" for its own.
func place_name(p: Array) -> String:
	return place_edits.get(place_key(p), ["", -1])[0]


## The colour the player gave place `p` (an index into COLORS), -1 for its own.
func place_color(p: Array) -> int:
	return place_edits.get(place_key(p), ["", -1])[1]


## Names place `p` `name`; "" or `own` (its own name in the player's language) gives it its own back.
func rename_place(p: Array, name: String, own: String) -> void:
	var clean := clean_name(name)
	_edit_place(p, "" if clean == own else clean, place_color(p))


func recolor_place(p: Array, color: int) -> void:
	_edit_place(p, place_name(p), clampi(color, -1, COLORS.size() - 1))


func _edit_place(p: Array, name: String, color: int) -> void:
	var key := place_key(p)
	var was: Array = place_edits.get(key, ["", -1])
	if was == [name, color]:
		return
	if name == "" and color < 0:
		place_edits.erase(key)
	elif place_edits.has(key) or place_edits.size() < HIDDEN_MOST:
		place_edits[key] = [name, color]
	changed.emit()


## Forgets the name, the colour and the pin of `p`: what they were of is gone.
func forget_place(p: Array) -> void:
	var key := place_key(p)
	var known := place_edits.erase(key)
	if place_pins.erase(key) or known:
		changed.emit()


func is_hidden(p: Array) -> bool:
	return hidden.has(place_key(p))


static func place_key(p: Array) -> String:
	return "%s %d %d" % [p[0], p[1], p[2]]


static func color_of(m: Dictionary) -> Color:
	return COLORS[m.color][1]


## Each marker as [x, z, colour, picture, name, shown to the team]; a save from before pictures
## and names has the first three only, one from before the team's markers the first five, one from before those kept on
## the screen (its last) the first six.
func to_dict() -> Dictionary:
	return {"list": list.map(func(m: Dictionary) -> Array: return [m.cell.x, m.cell.y, m.color, m.icon, m.name, m.get("shared", false), m.get("pinned", false)]),
		"pins": place_pins.values(), "hidden": hidden.keys(), "places": place_edits.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	list.clear()
	place_pins.clear()
	for m in d.get("list", []):
		if m is Array and m.size() >= 3 and list.size() < MAX:
			list.append({"cell": Vector2i(int(m[0]), int(m[1])), "color": clampi(int(m[2]), 0, COLORS.size() - 1),
				"icon": clean_icon(str(m[3])) if m.size() > 3 else "", "name": clean_name(str(m[4])) if m.size() > 4 else "",
				"shared": m.size() > 5 and m[5] == true,
				"pinned": m.size() > 6 and m[6] == true and not pins_full()})
	var pins: Variant = d.get("pins", [])
	for p: Variant in pins if pins is Array else []:
		if p is Array and p.size() == 3 and p[0] is String and (p[1] is float or p[1] is int) and (p[2] is float or p[2] is int) \
				and not pins_full():
			place_pins[place_key(p)] = [p[0], int(p[1]), int(p[2])]
	hidden.clear()
	for key in d.get("hidden", []):
		if key is String and hidden.size() < HIDDEN_MOST:
			hidden[key] = true
	place_edits.clear()
	var edits: Variant = d.get("places", {})
	if edits is Dictionary:
		for key: Variant in edits:
			var e: Variant = edits[key]
			if key is String and e is Array and e.size() == 2 and place_edits.size() < HIDDEN_MOST:
				place_edits[key] = [clean_name(str(e[0])), clampi(int(e[1]), -1, COLORS.size() - 1)]
	changed.emit()



## How many markers are put.
func count() -> int:
	return list.size()
