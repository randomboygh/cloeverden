extends PanelContainer
## A card over the game that asks the player something or offers them what to do (UI kit; the
## owner's ask 2026-12-22, thread «Сделать всплывающие окна в UI-kit»): an invitation to a team,
## an asking to trade, a duel, and the card of a player tapped. One look for all of them: the
## panel's frame, a head of an icon and a line (`text`, wrapped), a paler line under it (`sub`,
## a player's stats), then either a row of two answers (`answers`: the helper on the left, the
## main one amber on the right, Kit's rule of rows) or a column of actions (`action`), every
## button Kit.BUTTON_H tall; `timed` draws a thin line along the bottom that wanes to nothing as
## the time to answer runs out, then `ran_out` is sent. The owner places the card and frees it.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")

## The height of the line of time left, and the room above it.
const BAR_H := 2
const LINE_GAP := 0
## The room between the parts and between two buttons, as a window's (KitWindow.build, the consent's row).
const GAP := 6
## The panel's padding (left, top, right, bottom): a window's (UiStyle.PAD); its texts keep UiStyle.BAR_GAP more
## from the sides, as a window's do (Kit.text_room), its buttons and the line of time left reach the pad.
const PAD := UiStyle.PAD
## The card's width in UI pixels: one settings row (Kit.ROW) between its pads, as a window's rows
## (fits an upright phone's HUD, 360 UI pixels at the least).
const WIDTH := Kit.ROW + int(PAD.x + PAD.z)
## The share of the time left from which the line of it turns red.
const RED_FROM := 0.4

## A button was pressed: `yes` for the main answer (`answers`).
signal answered(yes: bool)
## The time to answer ran out (`timed`).
signal ran_out

var box: VBoxContainer
var _head: Label
var _sub: Label
var _bar: Control
var _until := 0
var _seconds := 0.0
var _shown_px := -1


## A card with picture `icon` (a name of UiStyle.ICONS, a texture: the player's own figure cut
## from their sheet, 1 to 1; "" none), line `text` and paler line `sub`.
func _init(icon: Variant, text: String, sub := "") -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.x = WIDTH
	add_theme_stylebox_override("panel", UiStyle.panel(PAD))
	box = Kit.column(GAP)
	add_child(box)
	var head := Kit.row(GAP)
	box.add_child(UiStyle.inset(head))
	if icon is Texture2D or (icon is String and icon != ""):
		var pic := TextureRect.new()
		pic.texture = icon if icon is Texture2D else UiStyle.icon(icon)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.custom_minimum_size = Vector2(14, 14)
		pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		head.add_child(pic)
	_head = UiStyle.label(text)
	_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_head)
	if sub != "":
		_sub = UiStyle.label(sub, UiStyle.MUTED)
		_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Kit.text_room(_sub)
		box.add_child(_sub)
	set_process(false)


## The line of the head (a player's name in the team's colour: PersonCard).
func head() -> Label:
	return _head


## The paler line under it, null with none.
func sub() -> Label:
	return _sub


## Adds the row of two answers: `no` on the left, `yes` on the right, amber, or in the colour of the
## ask's `kind`: the team's green when the answer changes the team ("team": an invitation), a duel's
## burgundy with gold letters ("duel": a challenge; the owner's asks 2026-12-22); either sends `answered`.
func answers(no := "[decline]", yes := "[accept]", kind := "") -> HBoxContainer:
	var row := Kit.row(GAP)
	var said := answered.emit.bind(true)
	var main := Kit.team_button(yes, said) if kind == "team" else (Kit.duel_button(yes, said) if kind == "duel" \
			else Kit.accent_button(yes, said))
	for b: Button in [Kit.button(no, answered.emit.bind(false)), main]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	box.add_child(row)
	return row


## Adds an action button across the card: `text`, doing `action`.
func action(text: String, act: Callable) -> Button:
	var b := Kit.button(text, act)
	box.add_child(b)
	return b


## Gives the card `seconds` to be answered, `share` of them left now (less for one that waited
## out of sight): the line of time left wanes along its bottom. It runs while the game stands
## paused too: a server's ask waits for no pause.
func timed(seconds: float, share := 1.0) -> void:
	_seconds = seconds
	_until = Time.get_ticks_msec() + int(seconds * share * 1000.0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _bar == null:
		_bar = Control.new()
		_bar.custom_minimum_size = Vector2(0, BAR_H + LINE_GAP)
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar.draw.connect(_draw_bar)
		box.add_child(_bar)
	set_process(true)


## The share of the time left, 0..1 (1 with no time set).
func left() -> float:
	if _seconds <= 0.0:
		return 1.0
	return clampf(float(_until - Time.get_ticks_msec()) / (_seconds * 1000.0), 0.0, 1.0)


func _process(_delta: float) -> void:
	# The engine turns the processing on at _ready whatever _init said: a card with no time stays still.
	if _bar == null:
		set_process(false)
		return
	var share := left()
	var px := int(_bar.size.x * share)
	if px != _shown_px:
		_shown_px = px
		_bar.queue_redraw()
	if share <= 0.0:
		set_process(false)
		ran_out.emit()


func _draw_bar() -> void:
	var y := float(LINE_GAP)
	_bar.draw_rect(Rect2(0, y, _bar.size.x, BAR_H), UiStyle.ACCENT_DIM_SHADE)
	var share := left()
	_bar.draw_rect(Rect2(0, y, floorf(_bar.size.x * share), BAR_H), bar_color(share))


## The colour of the line of time left at `share` of it: amber, turning red over the last RED_FROM
## of the time (the owner's ask 2026-12-22).
static func bar_color(share: float) -> Color:
	return UiStyle.ACCENT.lerp(UiStyle.DANGER, clampf(1.0 - share / RED_FROM, 0.0, 1.0))
