extends "res://src/client/ui/bag/slot_list.gd"
## The list of the player's outfits (Outfits, decision 439): each with its picture, its name and what warmth it gives, the
## one that is on in amber, one the player lacks things for with how many of them are at hand. A tap on a row puts the whole
## outfit on out of the bag and the ordinary chests near (Protocol.OUTFIT_WEAR); what was found nowhere a message names.
## There are two of these lists: by the hanger in the corner of the figure on the tab «Персонаж» (a tap opens it, and its
## last row remembers what is worn now), and by the HUD's button of the bag, held (`hold_by`), where there is an outfit.

const Outfits := preload("res://src/shared/game/player/outfits.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Measure := preload("res://src/client/common/measure.gd")
const Phrases := preload("res://src/client/common/phrases.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const ButtonTips := preload("res://src/client/ui/kit/button_tips.gd")

## The value of the row «Запомнить надетое».
const NEW := -1
## What an outfit with no name of its own is called, by its picture (Outfits.PICTURES): in the reader's language.
const NAMES := {
	"snow": "[outfit_snow]", "sun": "[outfit_sun]", "shield": "[outfit_shield]", "rain": "[outfit_rain]",
	"campfire": "[outfit_campfire]", "hammer": "[outfit_hammer]", "heart": "[outfit_heart]", "star": "[outfit_star]",
	"boat": "[outfit_boat]", "moon": "[outfit_moon]", "leather_bag": "[outfit_leather_bag]", "walk_to": "[outfit_walk_to]",
}

## Outfit `i` was put on by this list.
signal chosen(i: int)
## What is worn is to be remembered as a new outfit.
signal wanted

## Whether the list has the row that remembers what is worn.
var adds := false
## The button held (`hold_by`), and whether its last press opened or closed the list: then its end is no tap.
var _button: Button
var _used := false
var _down_at := Vector2.ZERO
## Which press this is: a hold waited for by an older one does nothing.
var _turn := 0


## The name of `outfit` as the player reads it.
static func title(outfit: Dictionary) -> String:
	return outfit.name if outfit.name != "" else Lang.t(NAMES[outfit.pic])


## What the ordinary chests within reach that the player may open hold, the nearest first: where the server looks too
## (Requests._chests_open).
static func stores(game) -> Array:
	var found := []
	var here: Vector3 = game.player.position + Vector3(0.0, 0.5, 0.0)
	for e: Dictionary in game.placed.things:
		if e.items == null or not Items.is_chest(e.item):
			continue
		var d: float = game.placed.center(e).distance_to(here)
		if d <= game.gathering.STORES_REACH and (game.land == null or game.land.may_open(e)):
			found.append([d, e.items])
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return found.map(func(f: Array) -> Variant: return f[1])


## The degrees outfit `outfit` warms by, its things being where `found` says (Outfits.find): one that is nowhere as an
## ordinary one.
static func warmth(inv, outfit: Dictionary, found: Dictionary) -> float:
	var gear := {}
	var quality := {}
	for on: String in outfit.gear:
		gear[on] = outfit.gear[on][0]
		var at: Variant = found.get(on)
		if at is Array:
			quality[on] = inv.gear_quality().get(on, Inventory.NORMAL) if at.is_empty() else Inventory.quality(at[0].slots[at[1]])
	return Warmth.clothes(gear, quality)


## Asks for outfit `i` to be put on, and tells what was found nowhere.
static func put_on(game, i: int) -> void:
	game.net.request(Protocol.OUTFIT_WEAR, [i]).then(func(lacks: Variant) -> void:
		if lacks is Array and not lacks.is_empty():
			game.hud.toast(Phrases.naming(["[outfit_lacks]", "[outfit_lacks_two]", "[outfit_lacks_and_more]"],
				lacks.map(func(id: String) -> Array: return [Items.title(id)]))))


func fill(into: HoldList, _key: Variant) -> bool:
	var inv = game.character.inventory
	var list_of: Array = game.character.outfits
	into.add_section(UiStyle.icon("hanger"), "[outfits]")
	var near := stores(game)
	for i in list_of.size():
		var o: Dictionary = list_of[i]
		var found := Outfits.find(inv, near, o)
		var here := found.values().filter(func(at: Variant) -> bool: return at != null).size()
		var facts := []
		if here < found.size():
			facts.append([UiStyle.icon("hanger"), "%d/%d" % [here, found.size()], true])
		facts.append([ItemIcons.picture("thermo"), Measure.warmer(warmth(inv, o, found)), false])
		into.add_row(UiStyle.icon(o.pic), title(o), i, Outfits.is_on(inv, o), facts, here == 0 and not found.is_empty())
	if adds and list_of.size() < Outfits.MOST:
		into.add_row(UiStyle.icon("plus"), "[remember_what_is_worn]", NEW)
	return not into.rows.is_empty()


func take(value: Variant, _key: Variant) -> void:
	if value == NEW:
		wanted.emit()
	elif value < game.character.outfit_count():
		put_on(game, value)
		chosen.emit(value)


## By the hanger over the figure, by the bag's button under it.
func place(at: Rect2, room: Rect2) -> void:
	list.stand(at, room, [HoldList.UNDER, HoldList.LEFT] if _button != null else [HoldList.RIGHT, HoldList.UNDER])


## Button `b` opens the list when held, while there is an outfit to put on; its tap asks `took_press` first.
func hold_by(b: Button) -> void:
	_button = b
	b.gui_input.connect(_on_button)
	b.tree_exiting.connect(close)
	game.character.state_changed.connect(_mark_button)
	_mark_button()


## The button shows its hint when held only while it has no list.
func _mark_button() -> void:
	if game.character.outfit_count() == 0:
		_button.remove_meta(ButtonTips.OWN_HOLD)
	else:
		_button.set_meta(ButtonTips.OWN_HOLD, true)


## Whether the press of the button that ends now opened or closed the list, so it is no tap.
func took_press() -> bool:
	var was := _used
	_used = false
	return was


## The finger's own press starts the hold, not the mouse's one the engine makes of it: the list follows that finger.
func _on_button(event: InputEvent) -> void:
	var real: bool = event.device != InputEvent.DEVICE_ID_EMULATION
	if event is InputEventScreenTouch or event is InputEventMouseButton and real and event.button_index == MOUSE_BUTTON_LEFT:
		_turn += 1
		Press.end(self)
		if not event.pressed:
			return
		_used = is_open()
		if _used:
			close()
		elif game.character.outfit_count() > 0 and not game.hud.bag_open():
			_finger = event.index if event is InputEventScreenTouch else HoldList.MOUSE
			_down_at = event.position
			Press.begin(self, _button.get_global_transform_with_canvas() * event.position)
			_button.get_tree().create_timer(HOLD_MS / 1000.0, true).timeout.connect(_held_long.bind(_turn))
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion and real) and event.position.distance_to(_down_at) > Press.SLIP:
		_turn += 1
		Press.end(self)


func _held_long(turn: int) -> void:
	if turn != _turn or not _button.is_visible_in_tree():
		return
	open_by(_button, 0)
	if list != null:
		Press.done(self, game)
		_used = true
		list.follow(_finger, _button)
