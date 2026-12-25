extends "res://src/client/ui/kit/hold_button.gd"
## A button of several states (UI kit, the owner's ask 2026-12-22): a tap turns it to the next one round, a hold lists
## them all by name. Its picture is the state's, and a row of dots at its foot tells how many there are and which it is
## in, so it is not taken for a button that does something. A state other than `off` lights it amber. The owner hears
## `turned` with the state asked for and shows it with `show_state`. The bag's switches (InventoryWindow).

## State `k` is asked for, by a tap or from the list.
signal turned(k: int)

## A dot's side and the room between two, UI px.
const DOT := 2
const DOT_GAP := 2
## The room the dots take from the picture, UI px.
const RAISE := 4

## The states in the order taps go round: [picture (a name of UiStyle.ICONS), its name in the list, its tip], and for one
## whose picture is more than ink the picture on the lit button (else its own, dark there: TabRow.dark_icon).
var states: Array = []
var state := 0
## The state in which the button is not lit, -1 none: it is never lit (a choice of alike ones).
var off := -1
## The state a tap in the last one turns to: the first, or another of the owner's (a sorting turned off comes back in the
## order it had).
var back := 0


func _init(of: Array, unlit := -1) -> void:
	super()
	states = of
	off = unlit
	rows = _rows
	tapped.connect(_next)
	chosen.connect(_named)
	show_state(0)


func _rows() -> Array:
	return range(states.size()).map(func(i: int) -> Array: return [UiStyle.icon(states[i][0]), states[i][1], i == state])


func _next() -> void:
	turned.emit(state + 1 if state + 1 < states.size() else back)


func _named(k: int) -> void:
	turned.emit(k)


func show_state(k: int) -> void:
	if k == state and icon != null:
		return
	state = k
	var lit := off >= 0 and k != off
	if lit != get_meta("lit"):
		TabRow.light(self, lit)
	var own: bool = lit and states[k].size() > 3
	TabRow.dark_icon(self, lit and not own)
	icon = _raised(UiStyle.centred(UiStyle.icon(states[k][3 if own else 0])))
	tooltip_text = states[k][2]
	queue_redraw()


## Picture `p` with room under it for the dots, so it stands above them.
static func _raised(p: Texture2D) -> Texture2D:
	var up := AtlasTexture.new()
	up.atlas = p
	up.region = Rect2(Vector2.ZERO, p.get_size())
	up.margin = Rect2(0, 0, 0, RAISE)
	return up


## The button pale and deaf (`on`): there is nothing to turn now.
func set_off(on: bool) -> void:
	if disabled != on:
		disabled = on
		queue_redraw()


## The dots along the foot, the one of the state it is in bright (dark on an amber button).
func _draw() -> void:
	var lit := off >= 0 and state != off
	var wide := states.size() * (DOT + DOT_GAP) - DOT_GAP
	var x := floorf((size.x - wide) * 0.5)
	for i in states.size():
		var ink: Color = UiStyle.DARK_INK if lit else UiStyle.ACCENT
		if i != state:
			ink = UiStyle.ACCENT_DARK if lit else UiStyle.HIGHLIGHT
		if disabled:
			ink.a *= 0.4
		draw_rect(Rect2(x + i * (DOT + DOT_GAP), size.y - 7, DOT, DOT), ink)
