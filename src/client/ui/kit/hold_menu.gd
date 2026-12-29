extends Control
## The menu a hold opens on something in the world (UI kit; the user's pick of 2026-12-29, in place of the cards of a
## thing and of a player): a HoldList by the finger with everything that can be done with it. In its head its picture, its
## name and a line of facts (`head`); its first row, amber, is what a tap does; what cannot be done now is pale. The
## finger that opened it slides to a row and lets go there; let go where it was, the menu stays for a tap. A menu opened
## by a tap (another player's) stays from the start. It is written anew as the thing changes, and closes by itself after
## SHOW_TIME seconds, by its rows, by a press elsewhere, as a mode or a window opens (Hud.close_cards), or when the thing
## is gone. The menus of a thing (ThingMenu), a tame animal (AnimalMenu), another player (PersonMenu) and a thing of the
## build mode (BuildMenu) extend this one and say their rows. `game` is the Main node; the HUD holds it.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const HoldList := preload("res://src/client/ui/kit/hold_list.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const Press := preload("res://src/client/common/press.gd")

## Seconds the menu stands, how long a row that asks first waits for its second press, how often the thing is looked at
## again, ms.
const SHOW_TIME := 10.0
const ASK_WAIT := 4.0
const LOOK_EVERY := 500
## The room round the finger the menu keeps off, and round itself, UI pixels.
const ROUND := 14.0
const EDGE := 2.0

var game
var list: HoldList
var _until := 0
var _looked_at := 0
## Where the finger pressed, in the HUD's pixels.
var _finger := Vector2.ZERO
## What the list is made for (its head's words but the line, its rows), and the row waiting for its second press.
var _made_for := []
var _armed := ""


func _init(g) -> void:
	game = g


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


# --- What a menu says ---------------------------------------------------------------------


## [its picture (a texture or an icon's name), its name, the line of facts or ""].
func head() -> Array:
	return ["", "", ""]


## What can be done: {"id": what (`act`), "icon": a name of UiStyle's icons, "text", and, when not the usual, "off": it
## cannot be done now, "main": it is what a tap does, "news": its mark of NewsMarks, "asks": it asks for a second press,
## "stays": the menu stays after it} each.
func rows() -> Array:
	return []


## Does row `id`; the menu is closed by then, unless the row stays.
func act(_id: String) -> void:
	pass


## Whether what the menu is of is there still; looked at every LOOK_EVERY.
func stands() -> bool:
	return true


# --- The list -----------------------------------------------------------------------------


## Opens the menu at screen point `at`; `finger` (a touch's index, HoldList.MOUSE, -1 for none) is the one still down.
func open_menu(at: Vector2, finger := -1) -> void:
	var hud: Control = get_parent()
	_finger = ((at - hud.position) / hud.scale.x).floor()
	_armed = ""
	_until = Time.get_ticks_msec() + int(SHOW_TIME * 1000.0)
	visible = true
	_make(finger)
	set_process(true)


func is_open() -> bool:
	return list != null


func close() -> void:
	visible = false
	set_process(false)
	_drop_list()


func _drop_list() -> void:
	if list != null:
		remove_child(list)
		list.queue_free()
		list = null


func _make(finger: int) -> void:
	_drop_list()
	_looked_at = Time.get_ticks_msec()
	var h := head()
	var now := rows()
	_made_for = [h, now]
	list = HoldList.new()
	list.solid = true
	list.centred = true
	list.add_head(h[0], h[1], h[2])
	for i in now.size():
		var r: Dictionary = now[i]
		var row := list.add_row(UiStyle.icon(r.icon), r.text, r.id, r.get("main", false))
		if r.id == _armed:
			for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
				row.add_theme_color_override(c, UiStyle.DANGER)
		if r.has("news"):
			NewsMarks.watch(row, r.news)
		if r.get("off", false):
			list.bar_row(i)
	list.picked.connect(_picked)
	list.left.connect(close)
	add_child(list)
	_place()
	if finger != -1:
		list.home = get_global_transform() * Rect2(_finger - position, Vector2.ZERO).grow(ROUND)
		list.follow(finger, null)


## By the finger: over it, else beside or under it, off the controls at the top and at the bottom of the screen.
func _place() -> void:
	var hud: Control = get_parent()
	var bottom: float = hud.asks_bottom() if hud.has_method("asks_bottom") else hud.size.y
	var wide := list.get_combined_minimum_size().x
	var from := clampf(_finger.x - wide * 0.5, EDGE, maxf(EDGE, hud.size.x - wide - EDGE))
	var top: float = hud.cards_top(from, from + wide) if hud.has_method("cards_top") else 0.0
	var room := Rect2(EDGE, top + EDGE, hud.size.x - 2.0 * EDGE, maxf(40.0, bottom - top - 2.0 * EDGE))
	list.stand(Rect2(_finger, Vector2.ZERO).grow(ROUND), room, [HoldList.OVER, HoldList.UNDER, HoldList.RIGHT, HoldList.LEFT])


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now >= _until or game.controls.mode().on != _in_mode():
		close()
		return
	if now - _looked_at < LOOK_EVERY:
		return
	_looked_at = now
	if not stands():
		close()
		return
	var fresh := [head(), rows()]
	if fresh == _made_for:
		return
	# Only the line of facts is another (how long a fire burns on): written in place, a finger may be on a row.
	if fresh[1] == _made_for[1] and list.head_line != null and fresh[0][2] != "":
		list.head_line.text = fresh[0][2]
		_made_for = fresh
	else:
		_make(list.finger)


## Whether the menu is one of the build mode, else it closes there.
func _in_mode() -> bool:
	return false


## A press off the menu closes it.
func _input(event: InputEvent) -> void:
	if list == null or not (event is InputEventScreenTouch or event is InputEventMouseButton) or not event.pressed:
		return
	if not list.has(get_viewport_transform().affine_inverse() * event.position):
		close()


func _picked(id: String) -> void:
	var r: Dictionary = {}
	for one: Dictionary in _made_for[1]:
		if one.id == id:
			r = one
	if r.is_empty() or r.get("off", false):
		return
	if r.has("news"):
		NewsMarks.see(r.news)
	if r.get("asks", false) and _armed != id:
		_armed = id
		_until = maxi(_until, Time.get_ticks_msec() + int(ASK_WAIT * 1000.0))
		_make.call_deferred(-1)
		return
	if not r.get("stays", false):
		close()
	act(id)
