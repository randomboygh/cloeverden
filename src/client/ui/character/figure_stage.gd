extends PanelContainer
## The character drawn big, the same on every «Персонаж» tab (the inventory's, PersonPanel;
## those of the window «Персонаж», «Создать сервер» and «Присоединиться», CharacterPage): `preview`
## (FigurePreview) in a window's frame (UiStyle.stage), the part CROP of its frame drawn
## PIXELS screen pixels a pixel on an upright screen and PIXELS_WIDE on a wide one
## (set_wide), the arrows that turn it in the frame's bottom corners: a step by a tap, on and on while held.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const FigurePreview := preload("res://src/client/ui/character/figure_preview.gd")

## The part of the figure's frame drawn (FigurePreview.crop): its whole width (a scythe
## carried reaches both edges), the rows over the head left out (nothing standing, the
## things held neither, reaches above row 15: the room of the works' swings).
const CROP := Rect2i(0, 12, 32, 20)
## Screen pixels a pixel of the figure on an upright screen and on a wide one (where what
## is beside it keeps its room: the skills' names, the looks' rows), and the fewest where
## a window is short of room (shrink).
const PIXELS := 7
const PIXELS_WIDE := 5
const PIXELS_LEAST := 3
## The side of the arrows that turn the figure, in the bottom corners of its frame, by the
## stand (nothing held hangs below the feet).
const ARROW := 22
## An arrow held this long, in seconds, turns the figure on, a step each TURN_EVERY.
const TURN_HOLD := 0.3
const TURN_EVERY := 0.14

var preview: FigurePreview
## The arrow held (null for none), its way, how long till its next step, and whether the hold has turned the figure.
var _held: Button = null
var _way := 0
var _next := 0.0
var _went := false


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.stage())
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	preview = FigurePreview.new([], PIXELS, CROP)
	preview.tooltip_text = "[drag_to_turn_the_character]"
	add_child(preview)
	for d: int in [-1, 1]:
		var b := Kit.icon_button("prev" if d < 0 else "next",
			"[turn_the_character_left]" if d < 0 else "[turn_the_character_right]", _tapped.bind(d), ARROW)
		# Its own hold: no hint over it then (ButtonTips).
		b.button_down.connect(_hold.bind(b, d))
		b.focus_mode = Control.FOCUS_NONE
		preview.add_child(b)
		# Pinned to its corner and growing from it into the frame, as large as it asks:
		# what it asks is known only in the tree (the theme), after this.
		b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if d < 0 else Control.PRESET_BOTTOM_RIGHT, true)
		b.grow_horizontal = Control.GROW_DIRECTION_END if d < 0 else Control.GROW_DIRECTION_BEGIN
		b.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _hold(b: Button, way: int) -> void:
	_held = b
	_way = way
	_next = TURN_HOLD
	_went = false


## A lift after a hold that turned the figure turns it no more.
func _tapped(way: int) -> void:
	if not _went:
		preview.turn(way)
	_went = false


func _process(delta: float) -> void:
	if _held == null:
		return
	# Let go, or the press taken by the list it stands in, which a drag scrolls.
	if not _held.is_pressed() or not _held.is_visible_in_tree():
		_held = null
		return
	_next -= delta
	if _next <= 0.0:
		_next = TURN_EVERY
		_went = true
		preview.turn(_way)


## Drawn for a wide screen (a phone on its side, a PC) or an upright one.
func set_wide(wide: bool) -> void:
	preview.set_pixels(PIXELS_WIDE if wide else PIXELS)


## The figure drawn a step smaller, a window having no room for it, down to `least`; whether it could be.
func shrink(least := PIXELS_LEAST) -> bool:
	if preview.pixels <= least:
		return false
	preview.set_pixels(preview.pixels - 1)
	return true
