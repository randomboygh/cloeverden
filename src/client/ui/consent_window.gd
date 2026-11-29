extends "res://src/client/ui/kit/window.gd"
## Asks the player's consent before an option of «Конфиденциальность» (the settings'
## «Другое») is turned on (docs/PRIVACY.md): «Аналитика» (the anonymous part of the
## journal: Journal, Settings.analytics) or «Помощь в улучшении» (the details too, with
## «Аналитика»). What is kept, why, where, and that nothing leaves the device but by the
## player's own «Скопировать» or «Поделиться»; «Политика конфиденциальности» shows the
## whole text in place. Nothing is ticked beforehand: «Отмена» (Escape, «Назад») and
## «Согласиться» are alike, as easy to press; `answered` tells which.

const Lang := preload("res://src/shared/content/lang.gd")

const WIDTH := 332
const ROW_H := 30

signal answered(yes: bool)

## "analytics" or "improve".
var which := "analytics"
var _text: Label
var _scroll: ScrollContainer
var _more: Button
var _full := false


func _init(w: String) -> void:
	which = w


func _ready() -> void:
	build("[analytics]" if which == "analytics" else "[help_improve]", 6, WIDTH)
	_text = Kit.note("", WIDTH - 2 * UiStyle.BAR_GAP - UiStyle.SCROLL_BAR, UiStyle.INK)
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


## The short text of the option asked about, or the whole policy.
func _show_text() -> void:
	if _full:
		_text.text = Lang.t("[privacy_policy_text]")
	else:
		_text.text = Lang.t("[consent_analytics_text]") if which == "analytics" else Lang.t("[consent_improve_text]")
	_more.text = "[short_text]" if _full else "[privacy_policy]"
	_scroll.scroll_vertical = 0


func _toggle_full() -> void:
	_full = not _full
	_show_text()


func layout(screen: Vector2) -> void:
	# The text scrolls in what the screen leaves after the title and the buttons.
	_scroll.custom_minimum_size.y = clampf(screen.y - 2 * MARGIN - 3 * ROW_H - 40 - 4 * 6, 80.0, 320.0)


func _agree() -> void:
	answered.emit(true)
	queue_free()


func back() -> void:
	answered.emit(false)
	queue_free()
