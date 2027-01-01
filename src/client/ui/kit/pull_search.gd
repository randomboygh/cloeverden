extends LineEdit
## The search field of a list of things (the bag, the craft tab, «Книга знаний»), as the user
## laid it out (2026-12-05, approved mockup cloeverden-builds/ui/knowledge-book/search-pull-plan-1.gif):
## - it lives inside the list's frame, over its top, so the window never changes height: the
##   list keeps its size and its rows make room under the field (the margin over them, `_room`);
## - pulled down past its top (DragScroll.pulled; `short_pull`, so a short list is pulled too;
##   the wheel up at the top on a PC), the field comes out from behind the list's top edge as
##   the rows go down, and stays there when let go;
## - with nothing typed, it scrolls away with the rows: once it is past the top edge it is put
##   away (the rows keep their place on the screen); a list too short to scroll puts it away
##   on a drag up (DragScroll.went_down);
## - with words in it (or while it is typed in) it is pinned at the list's top: the rows
##   scroll under it either way;
## - a cross at its end empties it (LineEdit's clear button, the «close» icon).
## Make it, then `mount` it once its list and the list's content are in their parents. The
## list asks `matches` for each thing's name and is shown anew on `changed` (the words
## changed, or the field came or went). `put_away` (the window closed) empties and hides it.
## The words are matched anywhere in the name, regardless of case, in the game's language,
## in English and in the name's key (`haystack`: "iron ore" finds iron ore in any language).

const Kit := preload("res://src/client/ui/kit/kit.gd")
const TextField := preload("res://src/client/ui/kit/text_field.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

## The words changed, or the field came or went.
signal changed

## The room the field takes over the rows: the field and a gap under it.
const GAP := 6
const ROOM := Kit.FIELD_H + GAP

## Off, a pull shows nothing (a dye vat's list).
var enabled := true:
	set(on):
		enabled = on
		if _drag != null:
			_drag.short_pull = on

## Whether the field is out (the rows make room for it).
var open := false

var _drag: Node
var _list: ScrollContainer
## Over the list, as large as it, clipping the field at the list's top edge.
var _holder: Control
## Round the list's content: its top margin is the field's room while the field is out.
var _room: MarginContainer


func _init(drag: Node) -> void:
	placeholder_text = "[search]"
	max_length = Kit.FIELD_MOST
	custom_minimum_size.y = Kit.FIELD_H
	visible = false
	clear_button_enabled = true
	add_theme_icon_override("clear", UiStyle.icon("close"))
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	TextField.fit(self)
	_drag = drag
	drag.short_pull = true
	drag.pulled.connect(reveal)
	drag.went_down.connect(_on_down)
	text_changed.connect(func(_t: String) -> void: changed.emit())
	editing_toggled.connect(func(_on: bool) -> void: _place())


## Puts the field over its list: the list (the DragScroll's parent) is wrapped, in its place,
## in a box that also holds the field's clipping holder, and the list's content in the
## margin that makes the field's room. Call once both are in their parents.
func mount() -> void:
	_list = _drag.get_parent() as ScrollContainer
	var content: Control = null
	for c in _list.get_children():
		if c is Control and not (c as Control).top_level:
			content = c
			break
	_room = MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		_room.add_theme_constant_override(side, 0)
	_room.size_flags_horizontal = content.size_flags_horizontal
	_room.size_flags_vertical = content.size_flags_vertical
	var at := content.get_index()
	_list.remove_child(content)
	_room.add_child(content)
	_list.add_child(_room)
	_list.move_child(_room, at)
	var box := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		box.add_theme_constant_override(side, 0)
	box.size_flags_horizontal = _list.size_flags_horizontal
	box.size_flags_vertical = _list.size_flags_vertical
	box.size_flags_stretch_ratio = _list.size_flags_stretch_ratio
	var parent := _list.get_parent()
	var place := _list.get_index()
	parent.remove_child(_list)
	box.add_child(_list)
	_holder = Control.new()
	_holder.clip_contents = true
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_holder)
	parent.add_child(box)
	parent.move_child(box, place)
	if get_parent() != null:
		get_parent().remove_child(self)
	_holder.add_child(self)
	_room.item_rect_changed.connect(_place)
	_holder.resized.connect(_place)
	_list.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _scrolled())
	_list.get_v_scroll_bar().visibility_changed.connect(_place)


## Brings the field out (a list pulled down) and keeps the rows where they are on the screen:
## the margin over them grows by the field's room and the pull's stretch shrinks by as much.
func reveal() -> void:
	if open or not enabled or _room == null:
		return
	open = true
	_room.add_theme_constant_override("margin_top", ROOM)
	_drag.make_room(ROOM)
	# Partly out (a short pull, the wheel): it glides the rest of the way.
	_drag.glide_to.call_deferred(0.0)
	_place()
	changed.emit()


## Empties and hides the field; `quiet`, without `changed` (from the list's own refresh).
func put_away(quiet := false) -> void:
	var was := open or text != ""
	text = ""
	_close(false)
	if was and not quiet:
		changed.emit()


## The words searched for, lower case ("" for none).
func words() -> String:
	return text.strip_edges().to_lower() if open else ""


## Whether `title` (a phrase key or a text) holds the words searched for (see haystack).
func matches(title: String) -> bool:
	var w := words()
	return w == "" or haystack(title).contains(w)


## What a search looks through for `title` (a phrase key or a text), lower case: its words in
## the game's language, in English and its key's own words ("[resources.iron_ore]": "resources
## iron ore"), so a name is found in any of them whatever the language.
static func haystack(title: String) -> String:
	var out := Lang.t(title)
	if Lang.is_key(title):
		out += "\n" + Lang.english().text_of(title)
		out += "\n" + title.trim_prefix("[").trim_suffix("]").replace(".", " ").replace("_", " ").replace(":", " ")
	return out.to_lower()


## Whether the field stays at the list's top as the rows scroll (words in it, or being typed in).
func pinned() -> bool:
	return open and (text.strip_edges() != "" or is_editing())


func _close(keep_rows: bool) -> void:
	if not open:
		visible = false
		return
	open = false
	_room.add_theme_constant_override("margin_top", 0)
	if keep_rows:
		_drag.make_room(-ROOM)
	_place()


## The list scrolled: an empty field scrolled past the top edge is put away, the rows staying
## where they are. Just past it, it is only coming out: a wheel turned up at the top of a long
## list begins there (reveal).
func _scrolled() -> void:
	if open and not pinned() and _list.scroll_vertical > ROOM:
		_close(true)
		changed.emit()
	_place()


## A drag up let go: a list too short to scroll the empty field away puts it away now.
func _on_down() -> void:
	if not open or pinned():
		return
	var bar := _list.get_v_scroll_bar()
	if bar.max_value - bar.page < ROOM:
		_close(false)
		changed.emit()


## Where the field stands: with the rows' top while out (at the list's top while pinned),
## just over it while a pull brings it out, hidden past the top edge.
func _place() -> void:
	if _holder == null:
		return
	var top := _room.position.y
	var y := top if open else top - ROOM
	if pinned():
		y = maxf(y, 0.0)
	var bar := _list.get_v_scroll_bar()
	var w: float = _holder.size.x - (bar.size.x + UiStyle.BAR_GAP if bar.visible else 0.0)
	position = Vector2(0, roundf(y))
	size = Vector2(w, Kit.FIELD_H)
	visible = enabled and y + Kit.FIELD_H > 0.0
