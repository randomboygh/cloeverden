extends Control
## The dots: behind this closed door (a button, a tab, a kind, a row, a cell) there is something the player has not
## seen yet. One rule for all of them (the user 2026-12-22; in words docs/systems/ui/kit.md, «Dots»): one look, one
## place, one meaning of a colour, and nothing hides anything: every reason has its dot, the dots lie one on another
## in a stack, the more important above. So nothing else draws a dot: Kit.dot (`mark`) puts the red one,
## NewsMarks.paint those of the novelties (`lead`) and the light of a new part (`light`), and this node, the control's
## one child "Dot", made with its first reason, draws them all:
## - red on top, something of the game not seen (an entry of the book, a recipe, an ask missed, a newer build);
## - under it one for each kind of novelty of the interface somewhere behind, in the kind's colour (KINDS);
## - a light, not a dot: a frame in its kind's colour round a control that is itself a new part of the interface.
## An open door has no dots (a tab lit as the one shown, TabRow.light; a button whose window is on the screen,
## `opened`): what is new stands inside, with dots of its own.

const UiStyle := preload("res://src/client/common/ui_style.gd")

## A round of pixels, its rim in EDGE: the widths of its lines, and those of its colour inside.
const SIDE := 8
const RIM: Array[int] = [4, 6, 8, 8, 8, 8, 6, 4]
const FILL: Array[int] = [0, 4, 6, 6, 6, 6, 4, 0]
## How far the top one stands off the control's top and right edges: in the very corner, over the frame, clear of a
## tab's name.
const INSET := 2
## How far each dot of a stack looks out from under the one above it, at the most (`step_of`).
const STEP := 4
const NODE := "Dot"
## The meta of a control that stands open (TabRow.light gives it to the tab shown).
const OPEN := "lit"
## The colours: something of the game not seen, and the kinds of novelties of the interface, the more important first:
## those of «Что нового» (its icons change_<kind>, tools/build_info.py KINDS) and "changed" (moved, works otherwise) of
## its own.
const UNREAD := UiStyle.DANGER
const KINDS := {
	"new": UiStyle.GOOD,
	"better": Color("#9fd2f7"),
	"changed": Color("#b79be3"),
	"fix": Color("#a9b0b4"),
	"fast": Color("#f6d27a"),
}

## Dots show at all (`show_all`).
static var enabled := true

## Something of the game behind it is not seen.
var unread := false
## The kinds (KINDS) of the new parts of the interface behind it.
var news: Array = []
## The kind of the control itself, a new part of the interface, "" for none.
var lit := ""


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


## New parts of the interface of `kinds` (KINDS, in its order) are somewhere behind `c`, [] for none
## (NewsMarks.paint).
static func lead(c: Control, kinds: Array) -> void:
	var d := of(c, not kinds.is_empty())
	if d != null and d.news != kinds:
		d.news = kinds
		renew(c)


## `c` leads to `parts` and has the dots of them all (a column's arrow: those of the kinds out of sight beyond it).
static func gather(c: Control, parts: Array) -> void:
	var found := {}
	for part: Control in parts:
		var d := of(part, false)
		for reason: String in d.reasons() if d != null else []:
			found[reason] = true
	mark(c, found.has("unread"))
	lead(c, KINDS.keys().filter(func(k: String) -> bool: return found.has(k)))


## `c` is itself a new part of the interface of kind `kind`, lit in its colour; "": no more.
static func light(c: Control, kind: String) -> void:
	var d := of(c, kind != "")
	if d != null and d.lit != kind:
		d.lit = kind
		renew(c)


## The window behind button `c` is on the screen (`on`) or not.
static func opened(c: Control, on: bool) -> void:
	c.set_meta(OPEN, on)
	renew(c)


## The dots on `c` now, from the top one down: "unread", kinds of KINDS; [] for none.
static func shown(c: Control) -> Array:
	var d := of(c, false)
	return d.reasons() if d != null and enabled else []


## The kind `c` is lit in now, "" when it is not.
static func lit_in(c: Control) -> String:
	var d := of(c, false)
	return d.lit if d != null and enabled else ""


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
	visible = enabled and (lit != "" or not reasons().is_empty())
	queue_redraw()


## Why there are dots here, a name each, the more important first: "unread", kinds of KINDS; [] on an open door.
func reasons() -> Array:
	if get_parent() != null and get_parent().get_meta(OPEN, false):
		return []
	return (["unread"] if unread else []) + news


func _draw() -> void:
	if lit != "":
		draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)).abs(), KINDS[lit], false, 1.0)
	# From the lowest up: the first reason's dot lies on top, in the corner.
	var all := reasons()
	for i in range(all.size() - 1, -1, -1):
		round_at(self, Vector2(size.x - INSET - SIDE - i * step_of(all.size(), size.x), INSET), KINDS.get(all[i], UNREAD))


## How far each of `count` dots on a control `width` wide looks out from under the one above it, to the left (along
## the edge, clear of the name and the picture): STEP, less where the stack would be wider than the control.
static func step_of(count: int, width: float) -> int:
	return clampi(floori((width - 2 * INSET - SIDE) / maxi(1, count - 1)), 1, STEP)


## One dot in colour `col`, its top left at `at`.
static func round_at(ci: CanvasItem, at: Vector2, col: Color) -> void:
	for y in SIDE:
		ci.draw_rect(Rect2(at.x + (SIDE - RIM[y]) * 0.5, at.y + y, RIM[y], 1), UiStyle.EDGE)
		if FILL[y] > 0:
			ci.draw_rect(Rect2(at.x + (SIDE - FILL[y]) * 0.5, at.y + y, FILL[y], 1), col)
