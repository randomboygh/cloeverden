extends "res://src/client/ui/kit/window.gd"
## «Статистика игры» (StatsPage), opened by a tap on the statistics (PerfPanel) over the game, which goes on behind it: the
## numbers are the running game's, looked at anew every second.

const PageEnd := preload("res://src/client/ui/kit/page_end.gd")
const StatsPage := preload("res://src/client/ui/debug/stats_page.gd")

## The least height of the list, UI px.
const LEAST := 80.0
const EVERY := 1.0

signal closed

var game
var _page: StatsPage
var _list: ScrollContainer
var _look := EVERY


func _init(g) -> void:
	game = g


func _ready() -> void:
	build("[stats_title]", 6, Kit.WIDTH)
	_page = StatsPage.new(game.host != null)
	_page.show_load(told())
	_list = Kit.scroll(_page, false)
	box.add_child(_list)
	if game.host == null:
		game.perf.count_bytes(_bytes)
	show_fitted()


func _exit_tree() -> void:
	game.perf.count_bytes(Callable())


## Two columns where the screen has room for them; the list as tall as its rows, less what the screen has no room for.
func layout(screen: Vector2) -> void:
	_page.set_double(Kit.double_fits(screen, MARGIN))
	box.custom_minimum_size.x = Kit.window_width(screen, true, MARGIN)
	var rows := _page.tall() + PageEnd.lacks(_page)
	_list.custom_minimum_size.y = rows
	panel.reset_size()
	_list.custom_minimum_size.y = maxf(rows - maxf(panel.size.y + 2 * MARGIN - screen.y, 0.0), LEAST)


func back() -> void:
	closed.emit()
	queue_free()


func _process(delta: float) -> void:
	_look += delta
	if _look >= EVERY:
		_look = 0.0
		_page.show_load(told())


## What this game sent and got by now (FrameLoad.counts).
func _bytes() -> Array:
	return [game.net.sent_bytes, game.net.received_bytes] if game.net != null else [0, 0]


## The numbers of the page (StatsPage.show_load): what the statistics measured and what the game holds now.
func told() -> Dictionary:
	var out: Dictionary = game.perf.told(StatsPage.FREEZES)
	out.merge(game.LocalHost.held(game))
	if out.memory < 0:
		out.memory = game.perf.memory_now()
	var clock = game.instruments.clock
	out.merge({"save": game.save.told(), "ping": roundi(clock.ping() * 1000.0) if clock.known() else -1, "free": int(OS.get_memory_info().get("free", 0))})
	return out
