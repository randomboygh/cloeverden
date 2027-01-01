extends RefCounted
## The pictures of the dishes of a pot (Dishes, decision 401; the look is the user's pick of 2026-12-29): a clay bowl, 12
## pixels as the items' icons, with the broth of all that is in it and the one or two products there are most of over its
## rim, each in the shape and the colour its record names (`pot.look`, `pot.color`, else its kind's). Drawn when first asked
## for (ItemIcons keeps them); the dishes' own files, for a bowl of nothing in particular, are drawn by the same (tools/art/make_icons.gd).

const Dishes := preload("res://src/shared/content/dishes.gd")

const SIDE := 12
## The bowl by rows: o outline, A B b the broth, D F C E the clay from light to dark.
const BOWL := ["............", "............", "............", "............", "............", "..oooooooo..", ".oABBBBBBCo.",
	"oDBBBBBBBbEo", "oFDDCCCCCEEo", ".oDCCCCCEEo.", "..oCCCCEEo..", "...oooooo..."]
## What stands over the rim, by its look: h light, m its own colour, d dark, g a green top, w v the pale of a bone or a stem.
const LOOKS := {
	"meat": ["......", ".hm...", "hmmd..", "mmmdw.", ".dd.ww"],
	"fish": [".d..h.", ".md.m.", "..mhm.", "..hmd.", "..hmd."],
	"root": ["..g.g.", "..gg..", ".hmm..", "hmmmd.", "hmmdd."],
	"round": ["......", "......", ".hhm..", "hhmmd.", "mmmdd."],
	"head": ["......", ".hhm..", "hhmhm.", "hmhmd.", "mmhdd."],
	"cap": ["......", ".hmm..", "hmmmd.", "mmmdd.", ".wwv.."],
	"berries": ["......", "..hm..", "hmmd..", "mdhmm.", ".dmdd."],
	"honey": ["......", "......", ".hhm..", "hhmmd.", "mmmdd."],
	"ears": ["...h..", ".h.m..", ".m.hm.", "hmhmd.", "mhmdm."],
	"milk": ["......", "......", "......", ".wwww.", "wwvvww"],
}
const OUTLINE := Color("#4a1c12")
const CLAY := {"D": Color("#e09070"), "F": Color("#e8a080"), "C": Color("#b85c3c"), "E": Color("#8e3c26")}
const GREEN := Color("#5fa038")
const PALE := Color("#f6efd8")
const PALE_DARK := Color("#d0c0a0")
## Where one product stands over the rim, and where two do, the one there is most of in front.
const ALONE := Vector2i(3, 2)
const BESIDE := [Vector2i(1, 2), Vector2i(6, 2)]


## The picture of a bowl of products `ids`.
static func bowl(ids: Array) -> Image:
	var img := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var soup := broth(ids)
	var ink := {"o": OUTLINE, "A": soup.lightened(0.3), "B": soup, "b": soup.darkened(0.25)}
	ink.merge(CLAY)
	_draw(img, BOWL, Vector2i.ZERO, ink)
	var tops := most_of(ids)
	for k in range(tops.size() - 1, -1, -1):
		_top(img, tops[k], ALONE if tops.size() == 1 else BESIDE[k])
	return img


## The one or two products of `ids` there are most of, the first of them first.
static func most_of(ids: Array) -> Array:
	var order: Array = Dishes.needs(ids).keys()
	var out := order.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool:
		return ids.count(a) > ids.count(b) or ids.count(a) == ids.count(b) and order.find(a) < order.find(b))
	return out.slice(0, 2)


## The colour of the broth of products `ids`: all of them together.
static func broth(ids: Array) -> Color:
	if ids.is_empty():
		return Color("#4a2a20")
	var sum := Vector3.ZERO
	for id: String in ids:
		var c := color_of(id)
		sum += Vector3(c.r, c.g, c.b)
	sum /= ids.size()
	return Color(sum.x, sum.y, sum.z).darkened(0.12)


static func color_of(id: String) -> Color:
	var r: Dictionary = Dishes.PRODUCTS[id]
	return r.pot.color if r.pot.color is Color else Dishes.KINDS[r.pot.kind].color


static func _top(img: Image, id: String, at: Vector2i) -> void:
	var r: Dictionary = Dishes.PRODUCTS[id]
	var rows: Array = LOOKS[r.pot.look if r.pot.look != "" else Dishes.KINDS[r.pot.kind].look]
	var c := color_of(id)
	var edge := c.darkened(0.68)
	for y in rows.size():
		for x: int in rows[y].length():
			if rows[y][x] == ".":
				continue
			for by: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
				var p := at + Vector2i(x, y) + by
				if p.x >= 0 and p.y >= 0 and p.x < SIDE and p.y < 7:
					img.set_pixelv(p, edge)
	_draw(img, rows, at, {"h": c.lightened(0.35), "m": c, "d": c.darkened(0.35), "g": GREEN, "w": PALE, "v": PALE_DARK})


static func _draw(img: Image, rows: Array, at: Vector2i, ink: Dictionary) -> void:
	for y in rows.size():
		for x: int in rows[y].length():
			var p := at + Vector2i(x, y)
			if ink.has(rows[y][x]) and p.x < SIDE and p.y < SIDE:
				img.set_pixelv(p, ink[rows[y][x]])
