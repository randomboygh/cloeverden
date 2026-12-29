extends RefCounted
## The names of mountains, lakes and islands on the whole map (PlaceNames): the kind's small picture over the name in the
## kind's colour. One is written where the player has explored its middle, and only when its form is wide enough on the screen
## for it, so that seen from afar the map keeps the large ones. A tap on one opens its window (`at`).

const Minimap := preload("res://src/client/ui/map/minimap.gd")
const PlaceNames := preload("res://src/client/game/place_names.gd")
const Rules := preload("res://src/shared/game/people/place_names.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

## The least share of its name's width a form is wide on the screen to have it written.
const LEAST := 0.4

## What was drawn last: [Rect2, Rules.key] each.
var _drawn: Array = []


## `lit` is the Rules.key of the one whose window is open, always written.
func draw(l: CanvasItem, rect: Rect2, minimap: Minimap, names: PlaceNames, centre: Vector2, zoom: float, lit: String, taken: Array) -> void:
	_drawn.clear()
	if names == null or not minimap.shows("names"):
		return
	var list := names.given.values()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.wide > b.wide)
	for e: Dictionary in list:
		var k := Rules.key(e.kind, e.cell)
		var p := Minimap.to_screen(Vector2(e.cell), rect, centre, zoom).floor()
		var w := UiStyle.text_width(e.name)
		if not rect.has_point(p) or k != lit and float(e.wide) / Minimap.STEP * zoom < w * LEAST or not minimap.knows(e.cell):
			continue
		var tex := PlaceNames.picture(e.kind)
		var pic := Rect2(p - Vector2(floorf(tex.get_width() * 0.5), 12), tex.get_size())
		if not rect.encloses(pic):
			continue
		var before := taken.size()
		Minimap.draw_name(l, rect, e.name, Vector2(p.x, p.y + 7), PlaceNames.COLORS[e.kind], taken, k == lit)
		if taken.size() > before:
			l.draw_texture(tex, pic.position)
			_drawn.append([(taken[-1] as Rect2).merge(pic), k])


## The Rules.key of the name under point `p`, "" for none.
func at(p: Vector2) -> String:
	for d: Array in _drawn:
		if d[0].has_point(p):
			return d[1]
	return ""
