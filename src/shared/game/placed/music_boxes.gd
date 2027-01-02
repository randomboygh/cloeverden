extends RefCounted
## The music boxes standing on tables and shelves (an item with `music_box`, backlog 2аг item 16). Each keeps one melody
## (MelodyPack) in its table's record, `tunes`, one for each place of its top: {} for a box with the melody it is made with or no
## box, else {"t": the melody's text, "at": the server's second it was wound up at, "run": in which run of the server}, `at` and `run`
## only while it plays. Whoever is near winds it up and stops it; it plays its melody once and shuts. Whoever may build there puts one of
## their own melodies in. Taken off its table a box carries its melody as its slot's text. It is heard by everyone near
## (the client's MusicBoxes), one with an instrument plays along, and by a fire it rests like any music (Music.boxes).
## A rule of the server: it takes the one acting as `who`, and every change sets the table down anew (Placed.set_tune).

const Placed := preload("res://src/shared/game/placed/placed.gd")
const Items := preload("res://src/shared/content/items.gd")
const Content := preload("res://src/shared/content/content.gd")
const Melody := preload("res://src/shared/game/people/melody.gd")
const MelodyPack := preload("res://src/shared/game/people/melody_pack.gd")
const Music := preload("res://src/shared/game/people/music.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const BoardParty := preload("res://src/shared/game/people/board_party.gd")

## The seconds a box stays open past its melody's end, its last note ringing out.
const RINGS := 1.0

var placed
var music
## The boxes playing: their table's key -> {place on it: the second it ends at}.
var _playing := {}


## The melody a box of item `id` keeps with the words `text` in its slot or record: the one it is made with for none.
static func melody_of(id: String, text: String) -> Dictionary:
	var own := MelodyPack.read(Marks.own(text))
	return own if not own.is_empty() else Music.preset(Items.get_item(id).get("music_box", ""))


## The melody in the box at place `slot` of `e`, {} for no box there.
static func melody_in(e: Dictionary, slot: int) -> Dictionary:
	return melody_of(Placed.top_thing(e, slot), Placed.tune_at(e, slot).get("t", "")) if Placed.is_music_box(e, slot) else {}


## Winds up the box at place `slot` of `e` (`on`), or stops it. False for no box there, or one that does so already.
func wind(e: Dictionary, slot: int, on: bool, now: float) -> bool:
	if not Placed.is_music_box(e, slot):
		return false
	var tune := Placed.tune_at(e, slot).duplicate()
	if tune.has("at") == on or on and melody_in(e, slot).is_empty():
		return false
	tune.erase("at")
	tune.erase("run")
	if on:
		tune.merge({"at": now, "run": BoardParty.RUN})
	placed.set_tune(e, slot, tune)
	return true


## `who` puts their melody `index` into the box at place `slot` of `e`, where they may build. It stops, if it played.
func put_in(who, e: Dictionary, slot: int, index: int) -> bool:
	var mine := Music.mine(who)
	if not Placed.is_music_box(e, slot) or index < 0 or index >= mine.size() or Melody.count(mine[index]) == 0:
		return false
	if not placed.lets(who, e, "build"):
		return false
	var text := MelodyPack.pack(mine[index])
	if text == "":
		who.nag("music_box", "[music_box_too_long]")
		return false
	# The box keeps its maker's name, unless the melody leaves no room for it.
	var signed := Marks.join(Placed.top_thing(e, slot), text, Marks.maker(Placed.tune_at(e, slot).get("t", "")))
	placed.set_tune(e, slot, {"t": signed if signed.length() <= Inventory.TEXT_MOST else text})
	return true


## `who` plays along with the box at place `slot` of the table by key `key` (Music.join_box).
func join(who, key: Vector3i, slot: int) -> bool:
	var e: Dictionary = placed.by_key(key)
	if e.is_empty() or not Placed.is_music_box(e, slot) or not Placed.tune_at(e, slot).has("at"):
		return false
	return music.join_box(who, Placed.top_point(e, slot), melody_in(e, slot), Placed.tune_at(e, slot).at)


## Table `e` came into the world (Placed.added), told so with every change of it.
func note(e: Dictionary) -> void:
	_playing.erase(e.key)
	for slot in e.get("tunes", []).size():
		var tune: Dictionary = e.tunes[slot]
		if tune.has("at"):
			if not _playing.has(e.key):
				_playing[e.key] = {}
			# (One that played as the server went down has long ended.)
			_playing[e.key][slot] = tune.at + Melody.seconds(melody_in(e, slot)) + RINGS if tune.run == BoardParty.RUN else -INF


## A box whose melody is over shuts; Music is told where the others play.
func step(now: float) -> void:
	var at: Array[Vector3] = []
	for key: Vector3i in _playing.keys():
		var e: Dictionary = placed.by_key(key)
		if not e.has("tunes"):
			_playing.erase(key)
			continue
		var ends: Dictionary = _playing[key]
		for slot: int in ends:
			if now >= ends[slot]:
				wind(e, slot, false, now)
				break
			at.append(Placed.top_point(e, slot))
	music.boxes = at
