extends Control
## The mark of the connection to the server by the clock (backlog 2п item 6, decision 227), as a phone shows its own: three
## bars, all green with a quick answer, two amber with a slow one, one red with a bad one or with a server not heard; so it
## reads without its colours too. Only on a server of another's: in single player and on the server made here there is no
## way to be slow. A tap on the clock opens the numbers (LinkCard). How a ping is judged is LoadRow's, the same as the host sees.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const LoadRow := preload("res://src/client/ui/server/load_row.gd")

## How the connection stands: not measured yet, good, slow, bad, the server not heard.
enum {UNKNOWN, GOOD, SLOW, BAD, LOST}
## The bars lit and their colour, by how it stands.
const LIT := [0, 3, 2, 1, 1]
const COLORS := [UiStyle.MUTED, UiStyle.GOOD, UiStyle.ACCENT, UiStyle.DANGER, UiStyle.DANGER]
## The server says its clock four times a second: silent this long (seconds), it is not heard.
const QUIET := 2.0
## A bar's width, the room between two, the height of the least and how much each next is taller, UI pixels.
const BAR := 3
const GAP := 1
const LOW := 4
const STEP := 3
const OFF := Color("#6b5842")

var state := UNKNOWN


func _init() -> void:
	custom_minimum_size = Vector2(3 * BAR + 2 * GAP, LOW + 2 * STEP)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The connection of `game` now: {"ms" (-1 not measured), "quiet" (seconds the server is silent), "state"}; {} where there is none.
static func told(game) -> Dictionary:
	if game.host != null or game.net == null or game.link.made_here() != null:
		return {}
	var ms: int = game.instruments.ping_ms()
	var quiet: float = game.link.quiet()
	return {"ms": ms, "quiet": quiet, "state": state_of(ms, quiet)}


## How a connection stands that answers in `ms` (-1 not measured) and was last heard `quiet` seconds ago.
static func state_of(ms: int, quiet: float) -> int:
	if quiet >= QUIET:
		return LOST
	if ms < 0:
		return UNKNOWN
	return BAD if ms >= LoadRow.BAD_PING else (SLOW if ms >= LoadRow.SLOW_PING else GOOD)


## Shows `t` (told); hidden with {}.
func show_link(t: Dictionary) -> void:
	visible = not t.is_empty()
	var now: int = t.get("state", UNKNOWN)
	if now != state:
		state = now
		queue_redraw()


func _draw() -> void:
	for i in 3:
		var tall := LOW + i * STEP
		var r := Rect2(i * (BAR + GAP), size.y - tall, BAR, tall)
		var lit: bool = i < LIT[state]
		var fill: Color = COLORS[state] if lit else OFF
		draw_rect(r, fill)
		if lit:
			# The light from the upper left, as on the interface's icons.
			draw_rect(Rect2(r.position, Vector2(1, tall)), fill.lightened(0.3))
			draw_rect(Rect2(r.position + Vector2(BAR - 1, 0), Vector2(1, tall)), fill.darkened(0.25))
