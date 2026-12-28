extends RefCounted
## The model of a collectible card hung on a wall (an item with `card`, CardThings; docs/systems/cards.md): the front of
## the card in the grade its text tells of (CardMini), a voxel a point, its frame a voxel proud of the picture. A sheet of
## no card is its item's own model. Props keeps one a card and a grade.

const CardThings := preload("res://src/shared/game/player/card_things.gd")
const CardMini := preload("res://src/client/common/card_mini.gd")


## Model `m` of a card (not turned) of text `text` with its front in place of the blank one.
static func hung(m, text: String):
	var c := CardThings.read(text)
	if c.is_empty():
		return m
	var out = m.get_script().new()
	var front := CardMini.front(c[0], c[1])
	for y in CardMini.SIZE.y:
		for x in CardMini.SIZE.x:
			var p := front.get_pixel(x, y)
			if p.a <= 0.0:
				continue
			out.set_voxel(Vector3i(x, CardMini.SIZE.y - 1 - y, 0), p)
			if c[1] > 0 and not CardMini.WINDOW.has_point(Vector2i(x, y)):
				out.set_voxel(Vector3i(x, CardMini.SIZE.y - 1 - y, 1), p)
	return out
