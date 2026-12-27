extends "res://src/client/ui/kit/window.gd"
## «Как я играю» (PlayPage), opened from «Настройки → Другое → Отладка» with the player's consent.

const PlayPage := preload("res://src/client/ui/play_page.gd")

## The least height of the list, UI px.
const LEAST := 80.0

var _log
var _page: PlayPage
var _list: ScrollContainer


func _init(log) -> void:
	_log = log


func _ready() -> void:
	build("[how_i_play]", 6, Kit.WIDTH)
	_page = PlayPage.new(_log)
	_list = Kit.scroll(_page, false)
	box.add_child(_list)
	show_fitted()


func layout(screen: Vector2) -> void:
	box.custom_minimum_size.x = Kit.window_width(screen, false, MARGIN)
	var rows := _page.get_combined_minimum_size().y
	_list.custom_minimum_size.y = rows
	panel.reset_size()
	_list.custom_minimum_size.y = maxf(rows - maxf(panel.size.y + 2 * MARGIN - screen.y, 0.0), LEAST)


func back() -> void:
	queue_free()
