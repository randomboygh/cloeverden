extends Control
## The dots: behind this closed door (a button, a tab, a kind, a row, a cell) there is something the player has not
## seen yet. One rule for all of them (the user 2026-12-22; in words docs/systems/ui/kit.md, «Dots»): one look, one
## place, one meaning of a colour, and nothing hides anything: every reason has its dot, the dots lie one on another
## in a stack, the more important above. So nothing else draws a dot: Kit.dot (`mark`) puts the red one,
## NewsMarks.paint those of the novelties (`lead`) and the light of a new part (`light`), and this node, the control's
## one child "Dot", made with its first reason, draws them all:
## - red on top, something of the game not seen (an entry of the book, a recipe, an ask missed, a newer build);
## - under it one for each kind of novelty of the interface somewhere behind, in the kind's colour (KINDS);
## - a light, not a dot: a frame in its kind's colour round a control that is itself a new part of the interface;
## - a throbber (throbber.gd) in the red one's place while it is not known yet what there is behind (`busy`: the newer
##   build asked for).
## An open door has no dots (a tab lit as the one shown, TabRow.light; a button whose window is on the screen,
## `opened`): what is new stands inside, with dots of its own.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Throbber := preload("res://src/client/ui/kit/throbber.gd")

## A dot is a berry of the bag in small: lit and shaded as the items' pictures are (tools/art/icons/icon_art.gd: the light
## from the upper left with a few pixels of shine, the shade at the lower right, an outline in the darkest tone of its
## own colour). A letter is a pixel, its place in TONE_LETTERS the tone of the colour (TONES), "." nothing.
const BEAD: Array[String] = [
	"..####..",
	".#cccb#.",
	"#cddcbb#",
	"#cdcbbb#",
	"#ccbbba#",
	"#cbbbaa#",
	".#baaa#.",
	"..####..",
]
const TONE_LETTERS := "#abcd"
const SIDE := 8
## How far the top one stands off the control's top and right edges: in the very corner, over the frame, so that a
## dot ends above the letters of a name.
const INSET := 2
## How far each dot of a stack looks out from under the one above it, at the most (`step_of`).
const STEP := 4
const NODE := "Dot"
## The meta of a control that stands open (TabRow.light gives it to the tab shown).
const OPEN := "lit"
## The kinds of novelties of the interface, the more important first, in their colours: those of «Что нового» (its
## icons change_<kind>, tools/build_info.py KINDS) and "changed" (moved, works otherwise) of its own.
const KINDS := {
	"new": UiStyle.GOOD,
	"better": Color("#9fd2f7"),
	"changed": Color("#b79be3"),
	"fix": Color("#a9b0b4"),
	"fast": Color("#f6d27a"),
}
## The five tones of each reason's dot, from the dark: the outline, the shade, the body, the light, the shine. The red
## of something of the game not seen is that of the bag's berries (icon_art.gd RAMPS), the kinds' are made of KINDS.
const TONES := {
	"unread": ["#5a1424", "#9a2232", "#d0383e", "#f06c54", "#ffc8a8"],
	"new": ["#1c3a14", "#3a742c", "#6cb246", "#a2dc70", "#ecffc8"],
	"better": ["#1e2e4c", "#2f6296", "#5c9fd6", "#9fd2f7", "#f0fbff"],
	"changed": ["#2e1a50", "#5a3c98", "#8f6ccc", "#bfa0ee", "#f3e8ff"],
	"fix": ["#2a2d34", "#646b72", "#99a0a5", "#cbd1d3", "#ffffff"],
	"fast": ["#5e3414", "#b07035", "#e4ae4a", "#fad86c", "#fff6bd"],
}

## Dots show at all (`show_all`).
static var enabled := true
## The pictures of the dots, by reason (`bead`).
static var _beads := {}

## Something of the game behind it is not seen.
var unread := false
## What there is behind it is still being asked for or loaded.
var waits := false
## The kinds (KINDS) of the new parts of the interface behind it.
var news: Array = []
## The kind of the control itself, a new part of the interface, "" for none.
var lit := ""
## Its throbber, made with its first wait.
var _throbber: Control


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


## What there is behind `c` is still being asked for or loaded (`on`): a throbber in the red dot's place (Kit.busy).
static func busy(c: Control, on: bool) -> void:
	var d := of(c, on)
	if d != null and d.waits != on:
		d.waits = on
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


## The dots on `c` now, from the top one down: "busy" (the throbber) or "unread", kinds of KINDS; [] for none.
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
	var why := reasons()
	visible = enabled and (lit != "" or not why.is_empty())
	if waits and _throbber == null:
		_throbber = Throbber.new()
		_throbber.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, INSET)
		_throbber.grow_horizontal = GROW_DIRECTION_BEGIN
		add_child(_throbber)
	if _throbber != null:
		_throbber.visible = "busy" in why
	queue_redraw()


## Why there are dots here, a name each, the more important first: "busy" or "unread", kinds of KINDS; [] on an open door.
func reasons() -> Array:
	if get_parent() != null and get_parent().get_meta(OPEN, false):
		return []
	return (["busy"] if waits else ["unread"] if unread else []) + news


func _draw() -> void:
	if lit != "":
		draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)).abs(), KINDS[lit], false, 1.0)
	# From the lowest up: the first reason's dot lies on top, in the corner; a throbber there draws itself.
	var all := reasons()
	var step := step_of(all.size(), size.x)
	var right := floorf(size.x) - INSET - SIDE
	for i in range(all.size() - 1, -1, -1):
		if all[i] != "busy":
			draw_texture(bead(all[i]), Vector2(right - i * step, INSET))


## How far each of `count` dots on a control `width` wide looks out from under the one above it, to the left (along
## the edge, clear of the name and the picture): STEP, less where the stack would be wider than the control.
static func step_of(count: int, width: float) -> int:
	return clampi(floori((width - 2 * INSET - SIDE) / maxi(1, count - 1)), 1, STEP)


## The picture of `reason`'s dot (BEAD in its TONES), made once, on the interface's page of small pictures.
static func bead(reason: String) -> Texture2D:
	if not _beads.has(reason):
		var img := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
		for y in SIDE:
			for x in SIDE:
				var tone := TONE_LETTERS.find(BEAD[y][x])
				if tone >= 0:
					img.set_pixel(x, y, Color(TONES[reason][tone]))
		_beads[reason] = UiStyle.UiAtlas.add(img, "dot:" + reason)
	return _beads[reason]
