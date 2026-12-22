extends "res://src/client/ui/kit/window.gd"
## «Отправить отчёт» (docs/systems/logs.md): after a crash from the main menu, after a long freeze from the pause. Why,
## where it goes and what of the player is not in it, the field «Что случилось?» and the whole report (RunReport), all
## before anything leaves the device. «Отправить» puts the report into the clipboard and opens a new issue on GitHub
## with its short part in it; then the window tells the steps left there. «Скопировать» only copies. On a landscape
## screen with room the report stands beside the words.

const Lang := preload("res://src/shared/content/lang.gd")
const RunReport := preload("res://src/client/ui/run_report.gd")
const Clipboard := preload("res://src/client/common/clipboard.gd")

const GAP := 6
## The least height of the report's list, UI px.
const LEAST := 60.0
## The most letters of the player's own words.
const WORDS := 200

## The window was closed; `sent`: GitHub was opened, the crash is told of.
signal closed(sent: bool)

var report: RunReport
var sent := false
var words: LineEdit
var copy: Button
var send: Button
var _said: VBoxContainer
var _well: PanelContainer
var _scroll: ScrollContainer
var _shown: Label
var _foot: HBoxContainer


func _init(r: RunReport) -> void:
	report = r


func _ready() -> void:
	build("[send_report]", GAP, Kit.WIDTH)
	_said = Kit.column(GAP)
	box.add_child(_said)
	_foot = Kit.row(GAP)
	_say(Lang.f("[report_froze]", [report.froze]) if report.froze > 0 else "[report_crashed]", UiStyle.INK)
	_say("[report_public]", UiStyle.ACCENT)
	_say("[report_at_once]", UiStyle.MUTED)
	words = Kit.field("[report_words]", 0, WORDS)
	words.text_changed.connect(_show_report)
	_said.add_child(words)
	_say("[report_nothing_of_you]", UiStyle.MUTED)
	_well = PanelContainer.new()
	_well.add_theme_stylebox_override("panel", UiStyle.well())
	_shown = Kit.note("", 0.0)
	_scroll = Kit.scroll(_shown, false)
	_well.add_child(_scroll)
	_said.add_child(_well)
	copy = Kit.button("[copy]", _copy_only)
	send = Kit.accent_button("[report_send]", _send)
	_fill_foot([Kit.button("[back]", back), copy, send])
	box.add_child(_foot)
	_show_report("")
	show_fitted()


## After «Отправить»: what is left to do on GitHub's page, in place of everything else.
func _tell_steps() -> void:
	for c in _said.get_children():
		_said.remove_child(c)
		c.queue_free()
	_say("[report_opened]", UiStyle.GOOD)
	_say("[report_steps]", UiStyle.INK)
	_fill_foot([Kit.button("[report_open_again]", _open), Kit.accent_button("[close]", back)])
	fit()


func _say(text: String, color: Color) -> void:
	var l := Kit.note(text, 0.0, color)
	Kit.text_room(l)
	_said.add_child(l)


func _fill_foot(buttons: Array) -> void:
	for c in _foot.get_children():
		_foot.remove_child(c)
		c.queue_free()
	for b: Button in buttons:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_foot.add_child(b)


func _show_report(_words: String) -> void:
	_shown.text = report.text(words.text)


## The report's list as tall as its text, or as the screen leaves it after the words and the buttons.
func layout(screen: Vector2) -> void:
	if sent:
		return
	_scroll.custom_minimum_size.y = 0.0
	var room := screen.y - 2 * MARGIN - panel.get_combined_minimum_size().y
	var line := UiStyle.FONT_SIZE + _shown.get_theme_constant("line_spacing")
	var across := Kit.WIDTH - 2 * UiStyle.WELL_PAD - UiStyle.BAR_GAP - UiStyle.SCROLL_BAR
	var tall := UiStyle.text_lines(_shown.text, across) * line
	_scroll.custom_minimum_size.y = clampf(tall, LEAST, maxf(room, LEAST))


func _copy_only() -> void:
	Clipboard.copy(report.text(words.text))
	copy.text = "[copied]"
	UiStyle.succeed(copy, true)


func _send() -> void:
	Clipboard.copy(report.text(words.text))
	_open()
	sent = true
	_tell_steps()


func _open() -> void:
	OS.shell_open(report.link())


func back() -> void:
	closed.emit(sent)
	queue_free()
