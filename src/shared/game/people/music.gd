extends RefCounted
## Music (decision 210, queue 2в item 2): a player with an instrument in the hand (an item
## with `instrument`, items_schema.gd) plays its keys live (`note`) or one of their
## melodies (`play`, Melody), and everyone within HEARD cells hears it (PlayerLink tells
## them: Protocol.MUSIC, MUSIC_NOTE, MUSIC_STOP). Someone near with an instrument joins
## (`join`): they play the same melody from where it is now, on their instrument's own
## track when it has one, else the tune. The figure plays its item's `instrument.anim` standing (a
## gesture, Gestures.of). While music plays by a burning fire, stamina comes back FIRE_REST
## times faster at rest for those within FIRE_NEAR of it (`step`, Character.music_rest).
## A player keeps up to Melody.MOST_MELODIES melodies (Character.melodies, a part of the
## player's record: `to_saved`, `from_saved`), a new character the bundles' presets
## (`presets`); they write over them, add new ones and delete them. A rule of the server: it
## takes the one acting as `who` and tells what changed by its signals.

const Melody := preload("res://src/shared/game/people/melody.gd")
const Items := preload("res://src/shared/content/items.gd")
const Content := preload("res://src/shared/content/content.gd")

## Cells round a player within which their music is heard.
const HEARD := 24.0
## The farthest (cells) a player may be from the one whose melody they join.
const JOIN_REACH := 8.0
## Stamina back at rest this many times faster while music plays by a fire: for those
## within FIRE_NEAR cells of a burning fire that has music within FIRE_NEAR of it.
const FIRE_REST := 1.5
const FIRE_NEAR := 8.0
## The most live keys a player strikes a second (more are not sent on, audit-style pacing:
## ten fingers slid along the keys), and holds at once (ten fingers).
const NOTES_A_SECOND := 30
const MOST_KEYS := 10
## Seconds the figure keeps its playing pose after a live note.
const LIVE_POSE := 2.0
const CELL := 0.5

## A player started a melody: `id` the player, `show` {"item", "melody", "part", "since"
## (session seconds it started at), "lead" (whom they joined, 0 none)}.
signal started(id: int, show: Dictionary)
## A player's melody stopped (by them, at its end, or the instrument put away).
signal stopped(id: int)
## A player wrote one of their melodies (their client is told them again, Protocol.MELODIES).
signal saved(id: int)
## A player held a live key (`on`) or let it go: their instrument and its semitone above C4.
signal noted(id: int, item: String, semi: int, on: bool)

## The melodies playing, by player id: the `show` of `started`.
var playing := {}
## Where the music boxes play (world units), set each step by MusicBoxes.
var boxes: Array[Vector3] = []
var _notes := {}
## The bundles' record `preset` read last and its melody.
static var _read := [{}, {}]
## The live keys each player holds: id → {semitone: true}.
var _keys := {}


## The melodies a new character finds: the bundles' (content kind `melodies`).
static func presets() -> Array:
	var out := []
	for r: Dictionary in Content.records("melodies"):
		if out.size() >= Melody.MOST_MELODIES:
			break
		out.append(_made(r))
	return out


## The melody of the bundles' record `id`, {} for none. The same dictionary each time: not to be changed.
static func preset(id: String) -> Dictionary:
	for r: Dictionary in Content.records("melodies") if id != "" else []:
		if r.id == id:
			if not is_same(_read[0], r):
				_read = [r, _made(r)]
			return _read[1]
	return {}


## The melody record `r` writes as text (Melody.parse).
static func _made(r: Dictionary) -> Dictionary:
	var tracks := {}
	var steps := 1
	for t: String in Melody.TRACKS:
		var text: String = r.get(t, "")
		if text != "":
			tracks[t] = Melody.parse(text)
			steps = maxi(steps, Melody.length_of(text))
	return Melody.clean({"title": r.title, "beat": r.beat, "steps": steps, "tracks": tracks})


## Saved melodies `v` as a character keeps them (from_saved): each cleaned, the
## empty ones (an old save's unused slots) and junk left out, at most Melody.MOST_MELODIES.
static func kept(v: Variant) -> Array:
	if not v is Array:
		return []
	var out := []
	for m: Variant in v:
		if out.size() >= Melody.MOST_MELODIES:
			break
		var c: Variant = Melody.clean(m)
		if c != null and not Melody.blank_one(c):
			out.append(c)
	return out


## `who`'s melodies, the presets given to a character that was given none yet
## (`melodies_given`: one who deleted them all keeps none).
static func mine(who) -> Array:
	if not who.melodies_given:
		who.melodies = presets()
		who.melodies_given = true
	return who.melodies


## `who`'s melodies for their record, a server's (ServerStore) and single player's (SaveGame) alike: a list of its
## own of the same melodies, for one is always replaced whole (save), never changed in place.
static func to_saved(who) -> Array:
	return mine(who).duplicate()


## Gives `who` the melodies `v` of their record; a record with none (a new character, single player's saves from
## before they were kept there) leaves them to be given the presets (mine).
static func from_saved(who, v: Variant) -> void:
	who.melodies = kept(v)
	who.melodies_given = v is Array


## The record of the instrument in `who`'s hand in use, {} for none.
static func instrument_of(who) -> Dictionary:
	var id: String = who.held()
	if id == "" or not Items.has(id):
		return {}
	var item := Items.get_item(id)
	return item if item.get("instrument", {}).get("sound", "") != "" else {}


## `who` writes melody `m` into their place `slot`, or as a new one past the last (up to
## Melody.MOST_MELODIES), while all their melodies keep within Melody.MOST_KEPT_NOTES notes.
## False for a place out of bounds, no melody or one too many notes.
func save(who, slot: int, m: Variant) -> bool:
	var list := mine(who)
	if slot < 0 or slot > list.size() or slot >= Melody.MOST_MELODIES:
		return false
	var c: Variant = Melody.clean(m)
	if c == null:
		return false
	var notes := Melody.count(c)
	for i in list.size():
		if i != slot:
			notes += Melody.count(list[i])
	if notes > Melody.MOST_KEPT_NOTES:
		return false
	if slot == list.size():
		list.append(c)
	else:
		list[slot] = c
	saved.emit(who.id)
	return true


## `who` deletes their melody `slot`. False for one out of bounds.
func delete(who, slot: int) -> bool:
	var list := mine(who)
	if slot < 0 or slot >= list.size():
		return false
	list.remove_at(slot)
	saved.emit(who.id)
	return true


## `who` plays their melody `slot` from step `from` (0 its start; a paused one goes on), at
## `now` (session seconds), on the instrument in their hand. False without one, for an
## empty melody or a step past its end.
func play(who, slot: int, now: float, from := 0) -> bool:
	var item := instrument_of(who)
	var list := mine(who)
	if item.is_empty() or slot < 0 or slot >= list.size() or who.is_dead():
		return false
	var m: Dictionary = list[slot]
	if _empty(m) or from < 0 or from >= int(m.steps):
		return false
	_start(who, item, m, "main", now - float(from) * float(m.beat), 0)
	return true


## `who` joins the melody player `lead` plays, within JOIN_REACH cells: from where it is
## now, on their instrument's track if the melody has one, else the tune.
func join(who, lead) -> bool:
	var item := instrument_of(who)
	if item.is_empty() or lead == null or lead == who or who.is_dead() or not playing.has(lead.id):
		return false
	if who.position.distance_to(lead.position) > JOIN_REACH * CELL:
		return false
	var show: Dictionary = playing[lead.id]
	_let_go(who.id)
	_start(who, item, show.melody, _part_of(item, show.melody), show.since, lead.id)
	return true


## `who` plays along with the music box at `at` (world units), whose melody `m` began at `since` (MusicBoxes.join).
func join_box(who, at: Vector3, m: Dictionary, since: float) -> bool:
	var item := instrument_of(who)
	if item.is_empty() or m.is_empty() or who.is_dead() or playing.has(who.id) or who.position.distance_to(at) > JOIN_REACH * CELL:
		return false
	_let_go(who.id)
	_start(who, item, m, _part_of(item, m), since, 0)
	return true


## The track of melody `m` instrument `item` plays along by: its own if the melody has one, else the tune.
static func _part_of(item: Dictionary, m: Dictionary) -> String:
	return item.instrument.kind if not m.tracks.get(item.instrument.kind, []).is_empty() else "main"


## `who` stops their melody. False when none was playing.
func stop(who) -> bool:
	if not playing.has(who.id):
		return false
	playing.erase(who.id)
	_pose(who, false)
	stopped.emit(who.id)
	return true


## `who` holds a live key of semitone `semi` above C4 (`on`) or lets it go, at `now`: heard
## by those near (`noted`). Within the instrument's keys (`instrument.lowest`..`instrument.highest`), at
## most NOTES_A_SECOND keys struck a second and MOST_KEYS held at once, none while playing
## along with another's melody; a key let go only when held. False otherwise.
func note(who, semi: int, on: bool, now: float) -> bool:
	var keys: Dictionary = _keys.get(who.id, {})
	if not on:
		if not keys.has(semi):
			return false
		keys.erase(semi)
		var held_item: Dictionary = instrument_of(who)
		noted.emit(who.id, held_item.get("id", ""), semi, false)
		return true
	var item := instrument_of(who)
	if item.is_empty() or who.is_dead() or keys.size() >= MOST_KEYS or keys.has(semi):
		return false
	var low := maxi(int(item.get("instrument", {}).get("lowest", Melody.LOWEST_SEMI)), Melody.LOWEST_SEMI)
	var high := mini(int(item.get("instrument", {}).get("highest", Melody.HIGHEST_SEMI)), Melody.HIGHEST_SEMI)
	# Playing along with another's melody, the keys wait for its end (or a stop).
	if semi < low or semi > high or int(playing.get(who.id, {}).get("lead", 0)) != 0:
		return false
	var times: Array = _notes.get(who.id, [])
	while not times.is_empty() and now - float(times[0]) > 1.0:
		times.pop_front()
	if times.size() >= NOTES_A_SECOND:
		return false
	times.append(now)
	_notes[who.id] = times
	keys[semi] = true
	_keys[who.id] = keys
	who.gesture = item.instrument.anim
	who.gesture_until = now + LIVE_POSE
	noted.emit(who.id, item.id, semi, true)
	return true


## Seconds since the melody of player `id` started, -1 when none plays.
func elapsed(id: int, now: float) -> float:
	return now - float(playing[id].since) if playing.has(id) else -1.0


## Each tick: a melody ends when it is over, its player gone, dead or no longer holding
## the instrument; the players' figures keep their pose while standing; and the rest by a
## fire is set for every player (Character.music_rest).
func step(players: Array, now: float, placed) -> void:
	var by_id := {}
	for p in players:
		var id: Variant = p.get("id")
		if id is int:
			by_id[id] = p
	for id: int in playing.keys():
		var show: Dictionary = playing[id]
		var who = by_id.get(id)
		if who == null:
			playing.erase(id)
			stopped.emit(id)
			continue
		if who.is_dead() or who.held() != show.item or now - float(show.since) > Melody.seconds(show.melody) + 0.25:
			stop(who)
			continue
		_pose(who, true)
	for p in players:
		p.music_rest = FIRE_REST if not (playing.is_empty() and boxes.is_empty()) and _by_fire(p, players, placed) else 1.0
	for id: int in _notes.keys():
		if not by_id.has(id):
			_notes.erase(id)
	for id: int in _keys.keys():
		var who = by_id.get(id)
		if who != null and not instrument_of(who).is_empty():
			continue
		# Gone, or the instrument put away: its keys let go for those who hear them.
		_let_go(id)


## Whether `who` is within FIRE_NEAR of a burning fire that has music playing within
## FIRE_NEAR of it.
func _by_fire(who, players: Array, placed) -> bool:
	if placed == null:
		return false
	var c: Vector3 = who.position / CELL
	for e: Dictionary in placed.role_round("fires", c, FIRE_NEAR):
		if not e.get("lit", false):
			continue
		var fire: Vector3 = placed.center(e)
		if Vector2(fire.x - who.position.x, fire.z - who.position.z).length() > FIRE_NEAR * CELL:
			continue
		for p in players:
			if playing.has(p.get("id")) and Vector2(fire.x - p.position.x, fire.z - p.position.z).length() <= FIRE_NEAR * CELL:
				return true
		for at in boxes:
			if Vector2(fire.x - at.x, fire.z - at.z).length() <= FIRE_NEAR * CELL:
				return true
	return false


## Every live key player `id` holds let go (told to those who hear them).
func _let_go(id: int) -> void:
	for semi: int in _keys.get(id, {}):
		noted.emit(id, "", semi, false)
	_keys.erase(id)


func _start(who, item: Dictionary, m: Dictionary, part: String, since: float, lead: int) -> void:
	var show := {"item": item.id, "melody": m, "part": part, "since": since, "lead": lead}
	playing[who.id] = show
	_pose(who, true)
	started.emit(who.id, show)


## The figure plays its instrument's `instrument.anim` while it stands (a gesture: moving stops it,
## Gestures.now_of; it starts again once still), or stops it.
static func _pose(who, on: bool) -> void:
	var anim: String = Items.get_item(who.held()).get("instrument", {}).get("anim", "") if who.held() != "" and Items.has(who.held()) else ""
	if on and anim != "" and not who.moving():
		who.gesture = anim
		who.gesture_until = INF
	elif not on and who.gesture.begins_with("play_"):
		who.gesture = ""


static func _empty(m: Dictionary) -> bool:
	for t: String in m.tracks:
		if not m.tracks[t].is_empty():
			return false
	return true
