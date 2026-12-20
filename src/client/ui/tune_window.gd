extends "res://src/client/ui/kit/window.gd"
## The window «Читать» opens for a sheet of notes out of a bottle (Treasure.is_tune): its
## tune's name, how long it lasts and who plays it, the tune drawn as notes on a staff, and
## two buttons: ▶ hears it here (Instruments.listen_band: each track on its instrument, ■
## stops it), «Сохранить в мои мелодии» sends it to the server as a new melody of the
## player's (Protocol.MELODY_SAVE), after which it shows «Уже в моих мелодиях» (also when the
## same tune is there already). The sheet stays in the bag: it may be given to another. Opened
## by Hud.open_note in the place of the note's window.

const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Treasure := preload("res://src/shared/game/treasure.gd")
const Melody := preload("res://src/shared/game/melody.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

const WIDTH := Kit.WIDTH
const ROW_H := 36
## The height of the staff drawn.
const SHEET_H := 64

signal closed

var game
## The slot array of the sheet (its id and number).
var stack: Array
## The sheet's tune (Melody), {} when the sheet has none.
var tune: Dictionary = {}
var _play: Button
var _keep: Button


## The tune drawn on a staff of paper: the tune's notes as heads by their row, the steps
## across, the other tracks faint under it.
class Sheet extends Control:
	const PAPER := Color("#e8e0cc")
	const EDGE := Color("#9a8e74")
	const LINE := Color("#725088")
	const HEAD := Color("#1a1020")
	const FAINT := Color(0.29, 0.17, 0.35, 0.28)
	var tune: Dictionary

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, PAPER)
		draw_rect(r, EDGE, false, 2.0)
		var top := 10.0
		var gap := (size.y - 2.0 * top) / 4.0
		for i in 5:
			draw_line(Vector2(8, top + i * gap), Vector2(size.x - 8, top + i * gap), LINE, 1.0)
		var steps := maxi(1, int(tune.get("steps", 1)))
		var across := (size.x - 24.0) / steps
		# The rows the tune's notes take, laid over the staff's height.
		var low := 99
		var high := -99
		for n: Array in tune.tracks.get("main", []):
			low = mini(low, n[1])
			high = maxi(high, n[1])
		if low > high:
			return
		var y_of := func(row: int) -> float:
			var t := 0.5 if high == low else float(row - low) / float(high - low)
			return size.y - top - t * (size.y - 2.0 * top)
		for t: String in tune.tracks:
			if t == "main" or t == "drum":
				continue
			for n: Array in tune.tracks[t]:
				var y: float = y_of.call(clampi(n[1], low, high))
				draw_rect(Rect2(12.0 + n[0] * across, y - 1.0, maxf(2.0, n[2] * across - 1.0), 2.0), FAINT)
		var head := clampf(across * 1.6, 3.0, 6.0)
		for n: Array in tune.tracks.main:
			var x: float = 12.0 + n[0] * across
			var y: float = y_of.call(n[1])
			draw_circle(Vector2(x + head * 0.5, y), head * 0.5, HEAD)
			if Melody.sign_of(n) != 0:
				draw_line(Vector2(x - 1.0, y - head), Vector2(x - 1.0, y + head), HEAD, 1.0)
			if n[2] >= 2:
				draw_line(Vector2(x + head, y), Vector2(x + head, y - head * 2.5), HEAD, 1.0)


func _init(g, s: Array) -> void:
	game = g
	stack = s
	var t: Variant = Treasure.tune_of(s)
	tune = t if t is Dictionary else {}


func _ready() -> void:
	build(Lang.t(Items.title(stack[0])), 6, WIDTH)
	if tune.is_empty():
		box.add_child(UiStyle.label("[nothing_is_written_here]", UiStyle.INK))
	else:
		var name_label := UiStyle.label(Lang.t(tune.title), UiStyle.INK)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.custom_minimum_size.x = WIDTH
		box.add_child(name_label)
		box.add_child(Kit.note(about(tune), WIDTH))
		var sheet := Sheet.new()
		sheet.tune = tune
		sheet.custom_minimum_size = Vector2(WIDTH, SHEET_H)
		box.add_child(sheet)
		var row := Kit.row(4)
		_play = Kit.icon_button("play", "[listen]", _toggle_play, ROW_H)
		_play.custom_minimum_size.x = 2 * ROW_H - 2
		row.add_child(_play)
		_keep = Kit.accent_button("[sea_tune_save]", _save, 0.0, ROW_H)
		_keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(_keep)
		box.add_child(row)
		game.instruments.mine_changed.connect(_show)
		game.instruments.changed.connect(_show)
	box.add_child(Kit.button("[close]", close, WIDTH, ROW_H))
	_show()
	show_fitted()


## "0:24 · Pipe, Gusli, Drum": how long tune `m` lasts and the instruments of its tracks.
static func about(m: Dictionary) -> String:
	var seconds := roundi(Melody.seconds(m))
	var who := []
	for t: String in Melody.TRACKS:
		if not m.tracks.has(t) or m.tracks[t].is_empty():
			continue
		var item := _item_of(t if t != "main" else "pipe")
		var title := Lang.t(Items.title(item)) if item != "" else ""
		if title != "" and not title in who:
			who.append(title)
	var time := "%d:%02d" % [seconds / 60, seconds % 60]
	return " · ".join([time, ", ".join(who)]) if not who.is_empty() else time


## The first item that plays track `track` (its `instrument`), "" for none.
static func _item_of(track: String) -> String:
	for id: String in Items.IDS:
		if Items.get_item(id).get("instrument", "") == track:
			return id
	return ""


## Whether the player's melodies hold this tune already (its name and notes).
func kept() -> bool:
	for m: Dictionary in game.instruments.mine:
		if m.get("title") == tune.title and m.get("tracks") == tune.tracks:
			return true
	return false


func _show() -> void:
	if tune.is_empty() or not is_instance_valid(_keep):
		return
	var on: bool = game.instruments.band_playing()
	_play.icon = UiStyle.icon("stop" if on else "play")
	_play.tooltip_text = "[stop]" if on else "[listen]"
	var have := kept()
	_keep.text = "[sea_tune_saved]" if have else "[sea_tune_save]"
	_keep.disabled = false
	UiStyle.succeed(_keep, have)


func _toggle_play() -> void:
	if game.instruments.band_playing():
		game.instruments.stop_band()
	else:
		game.instruments.listen_band(tune)
	_show()


func _save() -> void:
	if kept():
		return
	var mine: Array = game.instruments.mine
	if mine.size() >= Melody.MOST_MELODIES:
		game.hud.toast("[sea_tune_full]")
		return
	var notes := Melody.count(tune)
	for m: Dictionary in mine:
		notes += Melody.count(m)
	if notes > Melody.MOST_KEPT_NOTES:
		game.hud.toast("[melody_too_many_notes]")
		return
	game.net.request(Protocol.MELODY_SAVE, [mine.size(), tune])


func typing() -> bool:
	return false


func close() -> void:
	if not tune.is_empty() and game.instruments.band_playing():
		game.instruments.stop_band()
	closed.emit()
	queue_free()


func back() -> void:
	close()
