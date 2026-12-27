extends "res://src/client/ui/debug/load_sheet.gd"
## «Нагрузка сервера»: how the server keeps up, a page of its window (HostScreen; 2п item 5, decision 227) opened by its line
## on the tab «Сервер» (LoadRow), as ServerLoad.told says it: the last minutes second by second with the long ticks marked,
## what the time goes on, the long ticks and what took them, the players (ping, traffic, what they cost), the traffic, the
## memory and the world held, the saves. HostScreen gives it the numbers at every look (`show_load`).

const LoadRow := preload("res://src/client/ui/server/load_row.gd")

## How the server stands, by LoadRow.state_of.
const WORDS := ["[load_plenty]", "[load_near]", "[load_behind]"]
## A tick from which on it is a long one, ms (ServerLoad.SLOW_US).
const LONG := 50
## The scales of the graph: a quarter, a half or the whole of the time, as the greatest load asks.
const SCALES := [0.25, 0.5, 1.0]
## The steps of a tick as they are named here: [name, ServerLoad.STEPS it is of].
const STEPS := [["[load_wildlife]", ["wildlife"]], ["[load_players]", ["players"]], ["[load_requests]", ["requests"]],
	["[load_sending]", ["sending"]], ["[load_world]", ["world"]], ["[load_things]", ["things"]],
	["[load_weather]", ["clock", "storms", "fires"]], ["[load_saving]", ["saving"]]]
## The columns of the players' table: [head, width].
const COLUMNS := [["[load_ping]", 58], ["[load_traffic]", 72], ["[load_share]", 76]]
const PLAYER_H := 18
## A step's bar is as long as its share of the greatest one, or of this much when none takes as much.
const BAR_LEAST := 0.1

var _bars := []
var _long: GridContainer
var _long_shown: Variant = null
var _players: VBoxContainer
var _players_shown: Variant = null


func _init() -> void:
	super()
	_head("[load_measuring]")
	_group([["most", "[load_most]"], ["ticks", "[load_ticks]"]])
	add_child(Kit.section("gauge", "", "[load_at_what]"))
	var steps := _table(6)
	for s: Array in STEPS:
		_bars.append(_bar(s[0], steps))
	add_child(steps)
	add_child(Kit.section("warning", "", "[load_long_ticks]"))
	add_child(Kit.note("[load_tick_note]", WIDTH))
	_long = _table(8)
	add_child(_long)
	add_child(Kit.section("person", "", "[players]"))
	_players = Kit.column(0)
	add_child(_players)
	add_child(Kit.section("server", "", "[load_net]"))
	_group([["sent", "[load_sent]"], ["got", "[load_got]"]])
	add_child(Kit.section("map_layers", "", "[load_world_memory]"))
	_group([["memory", ""], ["chunks", "[load_chunks]"], ["animals", "[load_animals]"], ["things", "[load_things_set]"]])
	add_child(Kit.section("chest", "", "[load_saving]"))
	_group([["saved", "[load_last_save]"], ["saves", "[load_saves]"]])


## Shows `t` (ServerLoad.told); with {}, nothing told, what it showed stays.
func show_load(t: Dictionary) -> void:
	if t.is_empty():
		return
	var state := LoadRow.state_of(t)
	_lamp.color = LoadRow.COLORS[state]
	_state.text = WORDS[state] if LoadRow.known(t) else "[load_measuring]"
	_number.text = percent(t.load) if LoadRow.known(t) else ""
	_show_graph(t)
	_put("most", percent(t.most))
	_put("ticks", str(roundi(t.ticks)), LoadRow.COLORS[LoadRow.of_ticks(t.ticks)] if LoadRow.known(t) and LoadRow.of_ticks(t.ticks) != LoadRow.PLENTY else UiStyle.INK)
	_show_bars(_bars, STEPS.map(func(s: Array) -> float: return _sum(t.steps, s[1])), BAR_LEAST, percent)
	_show_long(t)
	_show_players(t.players)
	_put("sent", Lang.f("[load_speed_all]", [speed(t.sent), volume(t.sent_all)]))
	_put("got", Lang.f("[load_speed_all]", [speed(t.got), volume(t.got_all)]))
	(_values.memory[0] as Label).text = "[load_memory_free]" if t.memory < 0 else ("[load_memory_shared]" if t.shared else "[load_memory]")
	_put("memory", volume(t.memory if t.memory >= 0 else t.get("free", 0)))
	for key: String in ["chunks", "animals", "things"]:
		_put(key, str(t[key]))
	_show_save(t.save)


## The last seconds: how much of each the server worked, in the colour of that; red over it where a tick was a long one.
func _show_graph(t: Dictionary) -> void:
	var shares := PackedFloat32Array()
	var most := 0.0
	for v: int in t.graph:
		shares.append(v / 255.0)
		most = maxf(most, v / 255.0)
	var top: float = SCALES[SCALES.find_custom(func(s: float) -> bool: return most <= s)]
	_graph.lines = [[0.5, ""], [1.0, percent(top)]]
	var colors := Array(shares).map(func(share: float) -> Color: return LoadRow.COLORS[LoadRow.of_load(share)])
	for i in shares.size():
		shares[i] /= top
	_graph.show_columns(shares, colors, Array(t.ticks_ms).map(func(ms: int) -> bool: return ms >= LONG))


func _show_long(t: Dictionary) -> void:
	if t.slow == _long_shown:
		return
	_long_shown = t.slow.duplicate(true)
	var rows: Array = t.slow.map(func(tick: Dictionary) -> Array:
		return [int(tick.at), tick.ms, tick.more, tick.parts.map(func(p: Array) -> String: return name_of(p[0]))])
	rows.reverse()
	_show_long_rows(_long, rows)


func _show_players(players: Array) -> void:
	var rows := players.map(func(p: Array) -> Array:
		return [p[1], p[2], speed(p[3]), percent(p[4])])
	if rows == _players_shown:
		return
	_players_shown = rows
	Kit.clear(_players)
	if rows.is_empty():
		_players.add_child(Kit.caption("[nobody_yet]"))
		return
	var head := Kit.row(0)
	head.alignment = BoxContainer.ALIGNMENT_END
	for c: Array in COLUMNS:
		head.add_child(_cell(c[0], UiStyle.MUTED, c[1]))
	_players.add_child(head)
	for r: Array in rows:
		var row := Kit.row(0)
		row.custom_minimum_size.y = PLAYER_H
		var l := UiStyle.label(r[0])
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(_cell(Lang.f("[load_ms]", [r[1]]) if r[1] >= 0 else "–", LoadRow.ping_color(r[1]), COLUMNS[0][1]))
		row.add_child(_cell(r[2], UiStyle.INK, COLUMNS[1][1]))
		row.add_child(_cell(r[3], UiStyle.INK, COLUMNS[2][1]))
		_players.add_child(row)


static func _cell(text: String, color: Color, width: float) -> Label:
	var l := UiStyle.label(text, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = width
	return l


## The name here of step `step` (ServerLoad.STEPS).
static func name_of(step: String) -> String:
	for s: Array in STEPS:
		if step in s[1]:
			return s[0]
	return step
