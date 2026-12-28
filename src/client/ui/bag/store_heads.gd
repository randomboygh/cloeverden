extends RefCounted
## The headings over the storages near in the bag's list (InventoryWindow), one over those of each type (StoreTypes),
## while they are of two types or more (the owner's ask, 2026-12-23): the type, how many of them stand near, how much in
## them is ready and a button that takes it all; a tap on it folds them. The types folded are kept by the device
## (Settings.folds); one led to or opened by a tap in the world shows till the window shuts and stays folded for the next
## time. A button a type at the end of the bag's own strip leads to its heading, a green tick on it while something waits
## there. The station opened stands over the bag, apart from them.

const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const FoldPart := preload("res://src/client/ui/kit/fold_part.gd")
const HeadStrip := preload("res://src/client/ui/kit/head_strip.gd")
const StoreTypes := preload("res://src/client/ui/bag/store_types.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const Hives := preload("res://src/shared/game/beasts/hives.gd")

## A type was folded or opened.
signal turned
## The way to type `type` at the end of the bag's strip was tapped.
signal led(type: String)
## The button of the heading over `stores` (storages of the window) was tapped: what is ready there is to be taken.
signal taken(stores: Array)

## The room over a heading besides the list's own gap, in UI pixels.
const ROOM := 2
## How far the tick stands off a button's side and top, in UI pixels: right at the frame, so the type's picture stays whole
## (the last column of the tick's own picture is clear, UiIcons KEPT).
const TICK_SIDE := 1
const TICK_TOP := 2

## The headings shown: type -> {"line" (HeadStrip), "part" what it folds (FoldPart: the strips of the storages with their own
## parts), "box" the two of them, "gap" the room over it, "stores" the storages under it, "shown" those of them a search
## shows (all with none), "take" its button (null for a type that gives nothing)}.
var heads := {}
## The room between a heading and the first strip under it and between the strips, and the list they stand in.
var gap := 0
var list: ScrollContainer
## Whether the player may take things out of a storage (InventoryWindow.may_take), and whether it holds what is searched
## for in the bag (_found; none given: any does).
var may_take := Callable()
var found := Callable()
var _game
var _own: FoldStrip
var _ways := {}
## The folded types shown till the window shuts (`show_type`).
var _peeked := {}
## Whether something is searched for in the bag (`refresh`), and the types folded (false) by a tap since (`search_anew`).
var _searching := false
var _turned := {}
## The type a tap folds or opens now (`refresh` has it move, the others stand at once), and whether the tap leads to it.
var _moved := ""
var _led := false


## `own`: the strip over the bag's own slots, which gets the ways.
func _init(game, own: FoldStrip) -> void:
	_game = game
	_own = own
	for type: String in StoreTypes.TYPES:
		var way := own.add_button(StoreTypes.TYPES[type][0], StoreTypes.TYPES[type][1], _lead.bind(type))
		var tick := TextureRect.new()
		tick.texture = UiStyle.icon("ready_tick")
		tick.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tick.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, TICK_SIDE)
		tick.offset_top += TICK_TOP - TICK_SIDE
		tick.offset_bottom += TICK_TOP - TICK_SIDE
		way.add_child(tick)
		own.show_button(way, false)
		_ways[type] = way


## Makes the headings over storages `stores`, which come type by type; none while they are all of one.
func make(stores: Array) -> void:
	for h: Dictionary in heads.values():
		for n: Control in [h.gap, h.box]:
			n.get_parent().remove_child(n)
			n.queue_free()
	heads.clear()
	var by_type := {}
	for e: Dictionary in stores:
		by_type.get_or_add(StoreTypes.of(e), []).append(e)
	if by_type.size() < 2:
		return
	for type: String in by_type:
		var line := HeadStrip.new(StoreTypes.TYPES[type][0], StoreTypes.TYPES[type][1])
		line.turned.connect(_turn.bind(type))
		var part := FoldPart.new(line, gap, gap)
		part.sleep = true
		var room := Control.new()
		room.custom_minimum_size.y = ROOM
		heads[type] = {"line": line, "part": part, "box": part.boxed(), "gap": room, "stores": by_type[type], "shown": by_type[type], "take": null}
		if type in StoreTypes.GIVING:
			heads[type].take = line.add_button("from_chest_all", "[take_what_is_ready]", _take.bind(type))


## What stands over storage `e` in the list: the heading of its type over the first of them, else nothing.
func over(e: Dictionary) -> Array:
	var h: Dictionary = heads.get(StoreTypes.of(e), {})
	return [h.gap, h.box] if not h.is_empty() and is_same(h.stores[0], e) else []


## The box the strip of storage `e` stands in: the part its type's heading folds; `else_in` with no headings.
func holder(e: Dictionary, else_in: Control) -> Control:
	var type := StoreTypes.of(e)
	return heads[type].part.column if heads.has(type) else else_in


## Whether the heading of type `type` shows, and with it the way to it at the end of the bag's strip: not while a search
## shows none of its storages.
func head_shows(type: String) -> bool:
	return heads.has(type) and not heads[type].shown.is_empty()


## Whether storage `e` has a strip under its heading: every one but while something is searched for (`searching`), when only
## those that hold it have.
func lists(e: Dictionary, searching: bool) -> bool:
	return not searching or _is_found(e)


## Whether storage `e` shows, not folded with its type; a search (`searching`) looks into the folded types too and shows
## the storages that hold what it looks for.
func shows(e: Dictionary, searching: bool) -> bool:
	var type := StoreTypes.of(e)
	return _turned.get(type, true) and _is_found(e) if searching else is_open(type)


func _is_found(e: Dictionary) -> bool:
	return not found.is_valid() or found.call(e)


func is_open(type: String) -> bool:
	return not heads.has(type) or _peeked.has(type) or not _game.settings.folds(type)


## The headings and the ways as the storages are now, their strips as they are to stand already; `picture` gives the picture
## of a storage (UiStyle.icon), `lit` is the one the window's buttons work with ({} for none): folded, its picture is lit in
## place of its strip.
func refresh(searching: bool, picture: Callable, lit: Dictionary) -> void:
	_searching = searching
	for h: Dictionary in heads.values():
		h.shown = h.stores.filter(_is_found) if searching else h.stores
	for type: String in _ways:
		_own.show_button(_ways[type], head_shows(type))
	for type: String in heads:
		var h: Dictionary = heads[type]
		h.gap.visible = head_shows(type)
		h.box.visible = h.gap.visible
		var on: bool = _turned.get(type, true) if searching else is_open(type)
		var done := 0
		var pictures := {}
		for e: Dictionary in h.shown:
			done += ready_in(e).size()
			var icon: String = picture.call(e)
			pictures[icon] = e == lit or pictures.get(icon, false)
		h.line.tell(str(h.shown.size()))
		h.line.show_folded(pictures)
		h.line.show_done(done)
		if h.take != null:
			h.take.disabled = done == 0
		_ways[type].get_child(0).visible = done > 0
		NewsMarks.paint(h.line, "stores/types", "fill")
		if h.part.open != on:
			if type == _moved:
				h.part.turn(on, null, list, _led)
			else:
				h.part.put(on)


## The slots of storage `e` a heading's button empties: what is ready there (StoreTypes.ready), but nothing the land
## keeps from the player, and no honey while the hive's bees would sting them for it (Hives.disturb).
func ready_in(e: Dictionary) -> Array:
	var slots := StoreTypes.ready(e)
	if slots.is_empty() or not may_take.call(e):
		return []
	var stings: bool = Hives.settled_in(e) and _game.clock.season != Clock.WINTER and not Hives.calmed(_game.character)
	return [] if stings else slots


## Type `type` shows till the window shuts (`forget`), folded or not.
func show_type(type: String) -> void:
	_peeked[type] = true


## Something else is searched for in the bag, or nothing any more: what a tap folded meanwhile is as it was.
func search_anew() -> void:
	_turned.clear()


## The window shut: the types folded are folded again, and that there are types is no news any more.
func forget() -> void:
	_peeked.clear()
	if not heads.is_empty():
		NewsMarks.see("stores/types")


func _turn(on: bool, type: String) -> void:
	if _searching:
		_turned[type] = on
	else:
		_peeked.erase(type)
		_game.settings.set_folded(type, not on)
	_moved = type
	turned.emit()
	_moved = ""


func _lead(type: String) -> void:
	_turned.erase(type)
	show_type(type)
	_moved = type
	_led = true
	led.emit(type)
	_moved = ""
	_led = false


func _take(type: String) -> void:
	taken.emit(heads[type].shown)
