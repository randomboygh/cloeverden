extends Control
## The dot: behind this closed door (a button, a tab, a kind, a row, a cell) there is something the player has
## not seen yet. One rule for all of them (the user 2026-12-22; in words docs/systems/ui/kit.md, «Dots»): one mark at
## most on a control, one look, one place, one meaning of its colour. So nothing else draws a dot: Kit.dot (`mark`)
## puts the red one, NewsMarks.paint the green one (`lead`) and the light of a new part (`light`), and this node, the
## control's one child "Dot", made with its first reason, shows the more important of them:
## - red, something of the game not seen (an entry of the book, a recipe, an ask missed, a newer build);
## - a light (a frame in its kind's colour), the control itself is a new part of the interface;
## - green, a new part of the interface is somewhere behind it.
## An open door has no dot (a tab lit as the one shown, TabRow.light; a button whose window is on the screen,
## `opened`): what is new stands inside, with dots of its own.

const UiStyle := preload("res://src/client/common/ui_style.gd")

## A round of pixels, its rim in EDGE: the widths of its lines, and those of its colour inside.
const SIDE := 8
const RIM: Array[int] = [4, 6, 8, 8, 8, 8, 6, 4]
const FILL: Array[int] = [0, 4, 6, 6, 6, 6, 4, 0]
## How far it stands off the control's top and right edges: in the very corner, over the frame, clear of a tab's name.
const INSET := 2
const NODE := "Dot"
## The meta of a control that stands open (TabRow.light gives it to the tab shown).
const OPEN := "lit"
## The two colours: something of the game not seen, something new in the interface.
const UNREAD := UiStyle.DANGER
const NEWS := UiStyle.GOOD

## Dots show at all (`show_all`).
static var enabled := true

## Something of the game behind it is not seen.
var unread := false
## A new part of the interface is behind it.
var news := false
## The colour of the light round the control, itself new; clear for none.
var lit := Color.TRANSPARENT


## The mark of `c`, made when it has none and `needed`; else null.
static func of(c: Control, needed := true) -> Control:
	var d: Control = c.get_node_or_null(NODE)
	if d == null and needed:
		d = load("res://src/client/ui/kit/dot.gd").new()
		d.name = NODE
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.set_anchors_preset(Control.PRESET_FULL_RECT)
		d.add_to_group(NODE)
		c.add_child(d)
	return d


## The marks show (`on`: the setting «Новинки» not «выкл», SettingsApply) or none does, those on the screen too.
static func show_all(on: bool) -> void:
	if enabled == on:
		return
	enabled = on
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.call_group(NODE, "update")


## Something of the game behind `c` is not seen (`on`) or all is (the red dot, Kit.dot).
static func mark(c: Control, on: bool) -> void:
	var d := of(c, on)
	if d != null and d.unread != on:
		d.unread = on
		renew(c)


## A new part of the interface is somewhere behind `c` (`on`) or none is (the green dot, NewsMarks.paint).
static func lead(c: Control, on: bool) -> void:
	var d := of(c, on)
	if d != null and d.news != on:
		d.news = on
		renew(c)


## `c` is itself a new part of the interface, lit in colour `col`; clear: no more.
static func light(c: Control, col: Color) -> void:
	var d := of(c, col.a > 0.0)
	if d != null and d.lit != col:
		d.lit = col
		renew(c)


## The window behind button `c` is on the screen (`on`) or not.
static func opened(c: Control, on: bool) -> void:
	c.set_meta(OPEN, on)
	renew(c)


## What `c` shows now: "unread", "light", "news" or "" for nothing.
static func shown(c: Control) -> String:
	var d := of(c, false)
	return d.what() if d != null else ""


## Whether something of the game behind `c` is not seen, its dot shown or not.
static func is_unread(c: Control) -> bool:
	var d := of(c, false)
	return d != null and d.unread


## Something changed: `c` lit or not as the tab shown, a reason put on or off.
static func renew(c: Control) -> void:
	var d := of(c, false)
	if d != null:
		d.update()


func update() -> void:
	visible = what() != ""
	queue_redraw()


func what() -> String:
	if not enabled:
		return ""
	var open: bool = get_parent() != null and get_parent().get_meta(OPEN, false)
	if unread and not open:
		return "unread"
	if lit.a > 0.0:
		return "light"
	return "news" if news and not open else ""


func _draw() -> void:
	match what():
		"unread":
			round_at(self, Vector2(size.x - INSET - SIDE, INSET), UNREAD)
		"news":
			round_at(self, Vector2(size.x - INSET - SIDE, INSET), NEWS)
		"light":
			draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)).abs(), lit, false, 1.0)


## The dot itself in colour `col`, its top left at `at`.
static func round_at(ci: CanvasItem, at: Vector2, col: Color) -> void:
	for y in SIDE:
		ci.draw_rect(Rect2(at.x + (SIDE - RIM[y]) * 0.5, at.y + y, RIM[y], 1), UiStyle.EDGE)
		if FILL[y] > 0:
			ci.draw_rect(Rect2(at.x + (SIDE - FILL[y]) * 0.5, at.y + y, FILL[y], 1), col)
