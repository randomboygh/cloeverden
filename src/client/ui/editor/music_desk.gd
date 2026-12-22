extends "res://src/client/ui/music_window.gd"
## The music window with no world (page «Редакторы» of the main menu): the melodies kept on the device
## (Works.MELODIES, the bundles' presets at first) and the note editor, whole (`whole`): nothing to fold into, no
## keys played live. A melody is heard as a band plays it, each of its tracks by its own instrument, by voices of
## this window's own that sound from no place (Instruments, `flat`). «Сохранить» keeps it on the device.

const Works := preload("res://src/client/ui/editor/works.gd")
const Instruments := preload("res://src/client/audio/instruments.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")

signal closed

var game
var _ins: Instruments
## What sounds: the editor's melody or one of the list (LISTENED, MINE; NONE nothing).
var _sounds := NONE


func _init(g) -> void:
	super._init("pipe", Works.list(Works.MELODIES), ItemIcons.of_instruments())
	game = g
	whole = true
	heading = "[music]"
	backdrop = Color(0, 0, 0, 0)
	heard = _what_sounds


func _ready() -> void:
	_ins = Instruments.new(game, self, true)
	super._ready()
	play.connect(func(i: int, from: int) -> void: _hear(melodies[i], from, MINE))
	listen.connect(func(m: Dictionary, from: int) -> void: _hear(m, from, LISTENED))
	stop.connect(_hush)
	hush.connect(_hush)
	try_down.connect(_try)
	try_up.connect(func(semi: int) -> void: _ins.release(_ins.LISTEN, semi))
	save.connect(_keep_melody)
	remove.connect(func(i: int) -> void: Works.remove(Works.MELODIES, i))


func _process(delta: float) -> void:
	_ins.update(delta)
	super._process(delta)


func _hear(m: Dictionary, from: int, kind: int) -> void:
	_sounds = kind
	_quiet()
	_ins.listen_band(m, from)


## A note of the grid under the finger.
func _try(semi: int) -> void:
	_quiet()
	_ins.hold(_ins.LISTEN, _ins.item_of(_grid.track), semi)


## The game's own piece lets go (the menu's, over a running world): the player listens to theirs.
func _quiet() -> void:
	if game.sound.music != null:
		game.sound.music.let_go()


func _hush() -> void:
	_sounds = NONE
	_ins.stop_band()


## «Сохранить»: kept in place `slot` on the device, the button green once the file holds it (`kept`). The list always
## shows what the file has, place for place: an empty melody, which it does not keep, never comes into it.
func _save() -> void:
	if Works.bare(Works.MELODIES, draft):
		_say("[works_nothing]")
		return
	super._save()


func _keep_melody(i: int, m: Dictionary) -> void:
	if Works.put(Works.MELODIES, i, m) < 0:
		_say.call_deferred("[works_no_room]")
		return
	kept(Works.list(Works.MELODIES))


func _what_sounds() -> Array:
	if not _ins.band_playing():
		_sounds = NONE
		return ["", -1, NONE]
	var m: Dictionary = _ins.show_of(_ins.LISTEN).get("melody", {})
	return [_name_of(m) if not m.is_empty() else "", _ins.step_of(_ins.LISTEN), _sounds]


## The cross, Escape: over a melody changed and not saved it asks a second tap first.
func back() -> void:
	if changed() and not _asks.ask(_cross):
		_say("[editor_unsaved_close]")
		return
	_hush()
	closed.emit()
	queue_free()
