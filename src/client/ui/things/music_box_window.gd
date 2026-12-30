extends "res://src/client/ui/kit/window.gd"
## The window of a music box on a table (Placed.is_music_box, MusicBoxes): the melody in it, its notes on a staff, «Wind up»
## or «Stop» for whoever is near; and, for one who may build there, the player's own melodies, each heard here in the box's
## voice (▶) and put in, and the box taken back into the bag. Every ask goes to the server (MUSIC_BOX_WIND, MUSIC_BOX_PUT,
## TOP_TAP); the window follows its copy of the table as it comes anew.

const Lang := preload("res://src/shared/content/lang.gd")
const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const MusicBoxes := preload("res://src/shared/game/placed/music_boxes.gd")
const Melody := preload("res://src/shared/game/people/melody.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const TuneWindow := preload("res://src/client/ui/things/tune_window.gd")

const WIDTH := Kit.WIDTH
const ROW_H := 30
const MAIN_H := 36
## Seconds between two looks whether the box is still there.
const LOOK := 0.5

signal closed

var game
## The table's cell and the place the box stands on.
var cell: Vector3i
var slot := 0
var _name: Label
var _time: Label
var _sheet: TuneWindow.Sheet
var _wind: Button
var _take: Button
var _list: VBoxContainer
var _scroll: ScrollContainer
var _asks: Label
## The melody listened to here, by its number, -1 none.
var _heard := -1
var _made_for: Variant = null
var _since := 0.0


func _init(g, e: Dictionary, at: int) -> void:
	game = g
	cell = Placed.key_of(e)
	slot = at


func _ready() -> void:
	build(Lang.t(Items.title(Placed.top_thing(_table(), slot))), 6, WIDTH)
	var head := Kit.row(4)
	_name = _called(MusicBoxes.melody_in(_table(), slot))
	head.add_child(_name)
	_time = _words("", UiStyle.MUTED)
	head.add_child(_time)
	box.add_child(head)
	_sheet = TuneWindow.Sheet.new()
	_sheet.custom_minimum_size = Vector2(WIDTH, TuneWindow.SHEET_H)
	box.add_child(_sheet)
	var row := Kit.row(4)
	_take = Kit.button("[music_box_take]", _take_off, 0.0, MAIN_H)
	_wind = Kit.accent_button("[music_box_wind]", _wind_up, 0.0, MAIN_H)
	for b: Button in [_take, _wind]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	box.add_child(row)
	_asks = Kit.note("[music_box_put_another]", WIDTH)
	box.add_child(_asks)
	_list = Kit.column(4)
	_scroll = Kit.scroll(_list)
	box.add_child(_scroll)
	refresh()
	game.placed.added.connect(_on_thing)
	game.placed.renewed.connect(_on_renewed)
	game.instruments.changed.connect(refresh)
	game.instruments.mine_changed.connect(refresh)
	show_fitted()


## The list as tall as its rows or as the screen has room for, a few rows at least.
func layout(screen: Vector2) -> void:
	_scroll.custom_minimum_size.y = 0.0
	var rest := panel.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, maxf(screen.y - 2 * MARGIN - rest, 3.0 * (ROW_H + 4)))


## The table as it stands now, {} when it or its box is gone.
func _table() -> Dictionary:
	var e: Dictionary = game.placed.by_key(cell)
	return e if not e.is_empty() and Placed.is_music_box(e, slot) else {}


## A label of a player's own words or of ones translated already.
static func _words(text: String, ink: Color) -> Label:
	var l := UiStyle.label(text, ink)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


## A melody's name, as wide as the row leaves it.
static func _called(m: Dictionary) -> Label:
	var l := _words(_title(m), UiStyle.INK)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func _title(m: Dictionary) -> String:
	return Lang.t(m.title if m.title != "" else "[melody_untitled]")


static func _long(m: Dictionary) -> String:
	var s := roundi(Melody.seconds(m))
	return "%d:%02d" % [s / 60, s % 60]


## All that the window shows, as the box, the player's melodies and the land stand now.
func refresh() -> void:
	var e := _table()
	if e.is_empty():
		close.call_deferred()
		return
	var m := MusicBoxes.melody_in(e, slot)
	var plays: bool = Placed.tune_at(e, slot).has("at")
	var may: bool = game.land.may_build_on(cell)
	if _heard >= 0 and not game.instruments.listening():
		_heard = -1
	var mine: Array = game.instruments.mine
	var for_what := [m, plays, may, _heard, mine]
	if for_what == _made_for:
		return
	_made_for = for_what.duplicate(true)
	if not m.is_empty():
		_name.text = _title(m)
		_time.text = _long(m)
		_sheet.tune = m
		_sheet.queue_redraw()
	_wind.text = "[music_box_stop]" if plays else "[music_box_wind]"
	_take.visible = may
	Kit.clear(_list)
	for i in mine.size() if may else 0:
		if Melody.count(mine[i]) > 0:
			_list.add_child(_row(i, mine[i], _same(mine[i], m)))
	_asks.visible = may and mine.any(func(one: Dictionary) -> bool: return Melody.count(one) > 0)
	_scroll.visible = _asks.visible
	if is_inside_tree() and panel != null and panel.is_inside_tree():
		fit.call_deferred()


## Whether the box keeps melody `m`: the notes come back from it in the order of their steps (MelodyPack).
static func _same(m: Dictionary, kept: Dictionary) -> bool:
	if kept.is_empty() or m.title != kept.title or m.beat != kept.beat or Melody.count(m) != Melody.count(kept):
		return false
	for t: String in kept.tracks:
		var a: Array = m.tracks.get(t, []).duplicate()
		var b: Array = kept.tracks[t].duplicate()
		a.sort()
		b.sort()
		if a != b:
			return false
	return true


## The row of the player's melody `i`: heard here, its name, how long it is, put in.
func _row(i: int, m: Dictionary, inside: bool) -> HBoxContainer:
	var row := Kit.row(4)
	row.add_child(Kit.icon_button("stop" if _heard == i else "play", "[stop]" if _heard == i else "[listen]", _listen.bind(i), ROW_H))
	row.add_child(_called(m))
	row.add_child(_words(_long(m), UiStyle.MUTED))
	var b := Kit.button("[music_box_inside]" if inside else "[music_box_put]", _put.bind(i), 84.0, ROW_H)
	b.disabled = inside
	row.add_child(b)
	return row


func _wind_up() -> void:
	_stop_listening()
	game.net.request(Protocol.MUSIC_BOX_WIND, [cell, slot, not Placed.tune_at(_table(), slot).has("at")])


func _put(i: int) -> void:
	_stop_listening()
	game.net.request(Protocol.MUSIC_BOX_PUT, [cell, slot, i])


func _listen(i: int) -> void:
	var on := _heard == i
	_stop_listening()
	if not on:
		_heard = i
		game.instruments.listen_box(Placed.top_thing(_table(), slot), game.instruments.mine[i])


func _stop_listening() -> void:
	if _heard >= 0:
		_heard = -1
		game.instruments.stopped(game.instruments.LISTEN)


## The box off its table and into the bag, with its melody.
func _take_off() -> void:
	var e := _table()
	if not e.is_empty():
		game.net.request(Protocol.TOP_TAP, [cell, Vector3i((Placed.top_point(e, slot) / Placed.CELL).floor())])


func _process(delta: float) -> void:
	_since += delta
	if _since >= LOOK:
		_since = 0.0
		if _table().is_empty():
			close()


func _on_thing(e: Dictionary) -> void:
	if Placed.key_of(e) == cell:
		refresh()


func _on_renewed(e: Dictionary, _whose: bool) -> void:
	_on_thing(e)


## No field of its own has the keys (Hud.typing).
func typing() -> bool:
	return false


func close() -> void:
	if is_queued_for_deletion():
		return
	for link: Array in [[game.placed.added, _on_thing], [game.placed.renewed, _on_renewed], [game.instruments.changed, refresh],
			[game.instruments.mine_changed, refresh]]:
		if link[0].is_connected(link[1]):
			link[0].disconnect(link[1])
	_stop_listening()
	closed.emit()
	queue_free()


func back() -> void:
	close()
