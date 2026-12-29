extends "res://src/client/ui/kit/window.gd"
## Asks the player's consent before an option of «Конфиденциальность» (the settings'
## «Другое») is turned on (docs/PRIVACY.md): «Аналитика» (the anonymous part of the
## journal: Journal, Settings.analytics) or «Помощь в улучшении» (the details too, with
## «Аналитика»). What is kept, why, where, and that nothing leaves the device but by the
## player's own «Скопировать» or «Поделиться»; «Политика конфиденциальности» shows the
## whole text in place. Nothing is ticked beforehand: «Отмена» (Escape) and
## «Согласиться» are alike, as easy to press; `answered` tells which.

const Lang := preload("res://src/shared/content/lang.gd")

const WIDTH := Kit.WIDTH
const ROW_H := 30

signal answered(yes: bool)

## "analytics" or "improve".
var which := "analytics"
## Asked again: it was given to an older version of the policy (Settings.asks_again).
var again := false
var _text: Label
var _scroll: ScrollContainer
var _more: Button
var _full := false


func _init(w: String, anew := false) -> void:
	which = w
	again = anew


func _ready() -> void:
	closes = false
	build("[privacy_changed]" if again else _name(), 6, WIDTH)
	_text = Kit.note("", WIDTH - 2 * UiStyle.BAR_GAP - UiStyle.SCROLL_BAR, UiStyle.INK)
	Kit.text_room(_text)
	_scroll = Kit.scroll(_text, false)
	box.add_child(_scroll)
	_more = Kit.button("[privacy_policy]", _toggle_full, WIDTH, ROW_H)
	box.add_child(_more)
	var row := Kit.row(6)
	box.add_child(row)
	for b: Button in [Kit.button("[cancel]", back, 0, ROW_H), Kit.button("[agree]", _agree, 0, ROW_H)]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	_show_text()
	show_fitted()


func _name() -> String:
	return "[analytics]" if which == "analytics" else "[help_improve]"


## The short text of the option asked about, or the whole policy.
func _show_text() -> void:
	if _full:
		_text.text = Lang.t("[privacy_policy_text]")
	elif again:
		_text.text = Lang.f("[consent_again_text]", [_name()])
	else:
		_text.text = Lang.t("[consent_analytics_text]") if which == "analytics" else Lang.t("[consent_improve_text]")
	_more.text = "[short_text]" if _full else "[privacy_policy]"
	_scroll.scroll_vertical = 0


func _toggle_full() -> void:
	_full = not _full
	_show_text()
	if again:
		fit()


func layout(screen: Vector2) -> void:
	# The text scrolls in what the screen leaves after the title and the buttons.
	var room := maxf(screen.y - 2 * MARGIN - 3 * ROW_H - 40 - 4 * 6, 80.0)
	if again and not _full:
		# A few words: the window no taller than they are.
		var line := UiStyle.FONT_SIZE + _text.get_theme_constant("line_spacing")
		room = minf(room, UiStyle.text_lines(_text.text, _text.custom_minimum_size.x) * line)
	_scroll.custom_minimum_size.y = room


func _agree() -> void:
	answered.emit(true)
	queue_free()


func back() -> void:
	answered.emit(false)
	queue_free()
