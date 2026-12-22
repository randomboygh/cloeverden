extends "res://src/client/ui/kit/window.gd"
## «Отправить отчёт» (docs/systems/logs.md): after a crash from the main menu, after a long freeze from the pause. Why,
## where it goes and what of the player is not in it, the field «Что случилось?» and the whole report (RunReport), all
## before anything leaves the device. «Отправить» puts the report into the clipboard and opens a new issue on GitHub
## with its short part in it; then the window tells what became of both and the steps left there. «Скопировать» only
## copies.

const Lang := preload("res://src/shared/content/lang.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const RunReport := preload("res://src/client/ui/run_report.gd")
const Clipboard := preload("res://src/client/common/clipboard.gd")

const GAP := 6
## The least height of the report's list, UI px.
const LEAST := 60.0
## The most letters of the player's own words.
const WORDS := 200
## Seconds between two looks whether the clipboard has the report (Clipboard.copied).
const LOOK_EVERY := 0.2
## A new page of the browser with an address, inside the tap's own handler, where `pressed` comes (no other may open
## one); 1 when the browser let it.
const NEW_PAGE := "(function () { 'use strict'; var w = window.open(%s, '_blank'); if (w) { w.opener = null; } return w ? 1 : 0; })()"

## GitHub's page was opened with the report: the crash or the freeze is told of.
signal told
signal closed

## Opens the page at an address, true when it did: the device's browser, a new page of this one (a test puts its own).
var open_page: Callable = _new_page
var report: RunReport
var words: LineEdit
var copy: Button
var send: Button
## What became of the report sent, "" keys while it was not (_hand_over).
var became: Label
## The report as it is sent, "" before that.
var _whole := ""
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
	get_tree().process_frame.connect(_print_rects, CONNECT_ONE_SHOT)


## Laid out by now; the browser test taps the field and the button from this line.
func _print_rects() -> void:
	Journal.info("ui", "report window shown: words %s, list %s, send %s" % [words.get_global_rect(), _scroll.get_global_rect(),
		send.get_global_rect()])


func _say(text: String, color: Color) -> Label:
	var l := Kit.note(text, 0.0, color)
	Kit.text_room(l)
	_said.add_child(l)
	return l


func _fill_foot(buttons: Array) -> void:
	Kit.clear(_foot)
	for b: Button in buttons:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_foot.add_child(b)


func _show_report(_words: String) -> void:
	_shown.text = report.text(words.text)


## The report's list as tall as its text, or as the screen leaves it after the words and the buttons.
func layout(screen: Vector2) -> void:
	if _whole != "":
		return
	_scroll.custom_minimum_size.y = 0.0
	var room := screen.y - 2 * MARGIN - panel.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = clampf(_shown.get_combined_minimum_size().y, LEAST, maxf(room, LEAST))


func _copy_only() -> void:
	_let_field_go()
	if Clipboard.copy(report.text(words.text)):
		_copied()
	else:
		copy.text = "[copy_tap_again]"
		UiStyle.succeed(copy, false)
		_look_copied()


func _copied() -> void:
	copy.text = "[copied]"
	UiStyle.succeed(copy, true)


## «Отправить»: the report leaves, and what is left to do on GitHub's page stands in place of everything else.
func _send() -> void:
	_let_field_go()
	_whole = report.text(words.text)
	Kit.clear(_said)
	became = _say("", UiStyle.GOOD)
	_say("[report_steps]", UiStyle.INK)
	_fill_foot([Kit.button("[report_open_again]", _hand_over), Kit.accent_button("[close]", back)])
	_hand_over()


## A phone's keyboard closed before the report is copied: under it a browser copies only later (Clipboard), and the page
## opened takes the focus that needs.
func _let_field_go() -> void:
	if words.has_focus():
		words.release_focus()


## The whole report into the clipboard, then GitHub's page with its short part.
func _hand_over() -> void:
	var copied := Clipboard.copy(_whole)
	var opened: bool = open_page.call(report.link())
	Journal.info("ui", "report sent: copied %s, GitHub's page opened %s" % [copied, opened])
	if not opened:
		_tell(Lang.f("[report_not_opened]", [RunReport.PAGE]), false)
	elif copied:
		_tell("[report_opened]", true)
	else:
		# Any tap on the game copies it now (Clipboard).
		_tell("[report_not_copied]", false)
		_look_copied()
	if opened:
		told.emit()


func _tell(text: String, good: bool) -> void:
	became.text = text
	became.add_theme_color_override("font_color", UiStyle.GOOD if good else UiStyle.ACCENT)
	fit()


## Asks the clipboard every LOOK_EVERY whether a later tap copied the report.
func _look_copied() -> void:
	if not (copy.text == "[copy_tap_again]" if _whole == "" else became.text == "[report_not_copied]"):
		return
	if not Clipboard.copied():
		get_tree().create_timer(LOOK_EVERY).timeout.connect(_look_copied)
	elif _whole == "":
		_copied()
	else:
		_tell("[report_opened]", true)


func _new_page(address: String) -> bool:
	if OS.has_feature("web"):
		return int(JavaScriptBridge.eval(NEW_PAGE % JSON.stringify(address), true)) == 1
	return OS.shell_open(address) == OK


func back() -> void:
	closed.emit()
	queue_free()
