extends RefCounted
## Music (decision 210, queue 2в item 2): a player with an instrument in the hand (an item
## with `instrument`, content_schema.gd) plays its keys live (`note`) or one of their
## melodies (`play`, Melody), and everyone within HEARD cells hears it (PlayerLink tells
## them: Protocol.MUSIC, MUSIC_NOTE, MUSIC_STOP). Someone near with an instrument joins
## (`join`): they play the same melody from where it is now, on their instrument's own
## track when it has one, else the tune. The figure plays its item's `play_anim` standing (a
## gesture, Gestures.of). While music plays by a burning fire, stamina comes back FIRE_REST
## times faster at rest for those within FIRE_NEAR of it (`step`, Character.music_rest).
## A player keeps Melody.SLOTS melodies (Character.melodies, saved with the character),
## the bundles' presets (`presets`) until they write over them. A rule of the server: it
## takes the one acting as `who` and tells what changed by its signals.

const Melody := preload("res://src/shared/game/melody.gd")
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
## The most live notes a player strikes a second (more are not sent on, audit-style pacing).
const NOTES_A_SECOND := 16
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
## A player struck a live note: their instrument and the row.
signal noted(id: int, item: String, row: int)

## The melodies playing, by player id: the `show` of `started`.
var playing := {}
var _notes := {}


## The melodies a new character finds: the bundles' (content kind `melodies`), at most
## Melody.SLOTS, the empty slots blank.
static func presets() -> Array:
	var out := []
	for r: Dictionary in Content.records("melodies"):
		if out.size() >= Melody.SLOTS:
			break
		var tracks := {}
		var steps := 1
		for t: String in Melody.TRACKS:
			var text: String = r.get(t, "")
			if text != "":
				tracks[t] = Melody.parse(text)
				steps = maxi(steps, Melody.length_of(text))
		out.append(Melody.clean({"title": r.title, "beat": r.beat, "steps": steps, "tracks": tracks}))
	while out.size() < Melody.SLOTS:
		out.append(Melody.blank())
	return out


## Saved melodies `v` as a character keeps them (Character.from_dict): each cleaned, the
## slots filled; [] for none saved (`mine` gives the presets then).
static func kept(v: Variant) -> Array:
	if not v is Array or (v as Array).is_empty():
		return []
	var out := []
	for m: Variant in v:
		if out.size() >= Melody.SLOTS:
			break
		var c: Variant = Melody.clean(m)
		out.append(c if c != null else Melody.blank())
	while out.size() < Melody.SLOTS:
		out.append(Melody.blank())
	return out


## `who`'s melodies, the presets given to a character that has none yet.
static func mine(who) -> Array:
	if who.melodies.is_empty():
		who.melodies = presets()
	return who.melodies


## The record of the instrument in `who`'s hand in use, {} for none.
static func instrument_of(who) -> Dictionary:
	var id: String = who.held()
	if id == "" or not Items.has(id):
		return {}
	var item := Items.get_item(id)
	return item if item.get("note_sound", "") != "" else {}


## `who` writes melody `m` into their slot `slot`. False for a slot out of bounds or no melody.
func save(who, slot: int, m: Variant) -> bool:
	if slot < 0 or slot >= Melody.SLOTS:
		return false
	var c: Variant = Melody.clean(m)
	if c == null:
		return false
	mine(who)[slot] = c
	saved.emit(who.id)
	return true


## `who` plays their melody in slot `slot` from its start, at `now` (session seconds), on
## the instrument in their hand. False without one, or for an empty melody.
func play(who, slot: int, now: float) -> bool:
	var item := instrument_of(who)
	if item.is_empty() or slot < 0 or slot >= Melody.SLOTS or who.is_dead():
		return false
	var m: Dictionary = mine(who)[slot]
	if _empty(m):
		return false
	_start(who, item, m, "main", now, 0)
	return true


## `who` joins the melody player `lead` plays, within JOIN_REACH cells: from where it is
## now, on their instrument's track if the melody has one, else the tune.
func join(who, lead, now: float) -> bool:
	var item := instrument_of(who)
	if item.is_empty() or lead == null or lead == who or who.is_dead() or not playing.has(lead.id):
		return false
	if who.position.distance_to(lead.position) > JOIN_REACH * CELL:
		return false
	var show: Dictionary = playing[lead.id]
	var m: Dictionary = show.melody
	var part: String = item.instrument if m.tracks.has(item.instrument) and not m.tracks[item.instrument].is_empty() else "main"
	_start(who, item, m, part, show.since, lead.id)
	return true


## `who` stops their melody. False when none was playing.
func stop(who) -> bool:
	if not playing.has(who.id):
		return false
	playing.erase(who.id)
	_pose(who, false)
	stopped.emit(who.id)
	return true


## `who` strikes a live note of `row` at `now`: heard by those near (`noted`), at most
## NOTES_A_SECOND a second. False without an instrument or past the pace.
func note(who, row: int, now: float) -> bool:
	var item := instrument_of(who)
	if item.is_empty() or row < 0 or row >= Melody.ROWS or who.is_dead():
		return false
	var times: Array = _notes.get(who.id, [])
	while not times.is_empty() and now - float(times[0]) > 1.0:
		times.pop_front()
	if times.size() >= NOTES_A_SECOND:
		return false
	times.append(now)
	_notes[who.id] = times
	who.gesture = item.play_anim
	who.gesture_until = now + LIVE_POSE
	noted.emit(who.id, item.id, row)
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
		p.music_rest = FIRE_REST if not playing.is_empty() and _by_fire(p, players, placed) else 1.0
	for id: int in _notes.keys():
		if not by_id.has(id):
			_notes.erase(id)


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
	return false


func _start(who, item: Dictionary, m: Dictionary, part: String, since: float, lead: int) -> void:
	var show := {"item": item.id, "melody": m, "part": part, "since": since, "lead": lead}
	playing[who.id] = show
	_pose(who, true)
	started.emit(who.id, show)


## The figure plays its instrument's `play_anim` while it stands (a gesture: moving stops it,
## Gestures.now_of; it starts again once still), or stops it.
static func _pose(who, on: bool) -> void:
	var anim: String = Items.get_item(who.held()).get("play_anim", "") if who.held() != "" and Items.has(who.held()) else ""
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
