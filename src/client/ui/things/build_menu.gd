extends "res://src/client/ui/kit/hold_menu.gd"
## The menu of what a finger was held on in the build mode and let go in place (the user's pick of 2026-12-29), by the finger
## (HoldMenu): a thing or a light set down ({"prop": it}), a ghost thing of the blueprint ({"ghost_thing": it}) or the ghost
## of a slope or stairs ({"slope": its cell}): turn it (what a tap does), move it (the next press carries it; held and led
## away it is carried at once), a mosaic tile's pattern, and take it into the bag or off the blueprint, as the eraser does.

const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")

var _what := {}


func show_built(what: Dictionary, screen_pos: Vector2) -> void:
	_what = what
	open_menu(screen_pos)


func stands() -> bool:
	if _what.has("prop"):
		return game.placed.stands(_what.prop)
	if _what.has("ghost_thing"):
		return is_same(game.plans.thing_at(_what.ghost_thing.key), _what.ghost_thing)
	return game.plans.formed_at(_what.slope)


func _in_mode() -> bool:
	return true


func head() -> Array:
	var id: String = _what.prop.item if _what.has("prop") else _what.ghost_thing.item if _what.has("ghost_thing") \
		else game.plans.planned_at(_what.slope)
	return [ItemIcons.of_item(id), Lang.t(Items.title(id)), "" if _what.has("prop") else Lang.t("[in_the_blueprint]")]


func rows() -> Array:
	var tile: bool = _what.has("prop") and Placed.is_tile(_what.prop)
	var out := [{"id": "turn", "icon": "turn_right", "text": "[turn_it]", "main": not tile}]
	if tile:
		# A tile of the floor: its pattern (PaintWindow), which the next tiles are laid with too.
		out.push_front({"id": "pattern", "icon": "paint_solid", "text": "[mosaic_pattern]", "main": true})
	if not _what.has("slope"):
		out.append({"id": "move", "icon": "m_move", "text": "[move_the_thing]"})
	out.append({"id": "take", "icon": "take", "text": "[take_into_the_bag]"} if _what.has("prop")
		else {"id": "take", "icon": "trash", "text": "[take_off_the_blueprint]"})
	return out


func act(what: String) -> void:
	var build = game.build
	if not stands():
		return
	match what:
		"pattern":
			game.hud.open_sign(_what.prop)
		"turn":
			if _what.has("prop"):
				build.turn_thing(_what.prop)
			elif _what.has("ghost_thing"):
				build.turn_ghost(_what.ghost_thing)
			else:
				build.turn_slope(_what.slope)
		"move":
			build.move_next(_what)
		"take":
			if _what.has("prop"):
				build.take(_what.prop.key)
			elif _what.has("ghost_thing"):
				build.take_ghost(_what.ghost_thing)
			else:
				build.take_slope(_what.slope)
