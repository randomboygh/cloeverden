extends RefCounted
## The players' music as this player hears it (decision 210, Music on the server): the
## melodies played within Music.HEARD (Protocol.MUSIC, MUSIC_STOP, the player's own too),
## the live notes (MUSIC_NOTE) and a melody listened to in the editor (`listen`, heard only
## here). Each note is its instrument's sample (an item's `note_*`, items_schema.gd) at
## the note's pitch, from where the player stands, quieter with the distance; a pipe's
## note is cut at its end (CUT of its length, faded over FADE), the others ring out.
## The player's own melodies (Protocol.MELODIES) are kept here for the music window.
## A melody is timed by the server's clock (ServerTime, `clock`): it is at the same step on
## every device, whatever the network's delay, the frame rate, or the game paused or in the
## background meanwhile (this module's time is real time, not the frames' sum); notes
## missed while nothing was drawn are left out, the melody goes on where it is.
## Nothing sounds before the first tap (Sound.unlocked). A module of Main (Main.instruments);
## the main menu's music editor (MusicDesk) has one of its own, `flat`: there is no world and
## no ear in it, so its notes come from no place, by plain voices.

const Melody := preload("res://src/shared/game/people/melody.gd")
const Items := preload("res://src/shared/content/items.gd")
const Music := preload("res://src/shared/game/people/music.gd")
const ServerTime := preload("res://src/client/net/server_time.gd")
const Score := preload("res://src/client/audio/music_score.gd")

## The voices notes are played by (the oldest one is taken when all sound).
const VOICES := 24
## A held note (`instrument.hold`) stops at this share of its length, fading over FADE seconds.
const CUT := 0.92
const FADE := 0.08
## The distance (world units) a note is heard at full, and the farthest.
const FULL := 3.0
const FARTHEST := Music.HEARD * 0.5
## The longest a key is heard held (a let-go lost with a player gone).
const MOST_HOLD := 12.0
## The most seconds a melody's start by the server's clock may differ from the one told by
## the seconds since it started (a clock read wrong, a server started anew): then the latter.
const MOST_SKEW := 2.0
## A note this late (seconds) is not struck any more: it was missed (no frames meanwhile).
const LATE := 0.25
## The id of the melody listened to in the editor; a sheet of notes' tune heard by a band
## (`listen_band`) takes the ids from it down, a track each.
const LISTEN := -1
## A dance's frame takes a half beat: as many of the melody's steps, or such a part of one, as come between these (seconds),
## so that neither a quick melody's dance is a blur nor a slow one's stands still.
const DANCE_LEAST := 0.2
const DANCE_MOST := 0.45
## The ids of the music boxes heard (`box_heard`) go from this one up, past every player's number.
const BOX := 1 << 40
## How much quieter (levels of Melody.LOUD) a music box plays what goes with the tune.
const UNDER := 2

## The melodies heard or the one listened to started or stopped.
signal changed
## The player's melodies came from the server.
signal mine_changed

var game
## The server's clock as this device reads it.
var clock := ServerTime.new()
## The player's own melodies (Music.mine), [] before the server tells them.
var mine: Array = []
## The melodies heard, by player id (LISTEN the one listened to): {"item", "melody",
## "part", "start" (this module's time its step 0 sounded), "step" (the next step to sound)}.
var shows := {}
## With no world: the notes sound from no place (see the head of this script).
var flat := false
## Where those heard but not seen in the dark play (world units), by player id (Protocol.MUSIC_AT), the one told of last
## the last; at most PLACES of them.
var _places := {}
const PLACES := 32
## The music boxes heard: id (from BOX) -> [their table's key, the place on it, where it stands (world units)].
var _boxes := {}
var _box_next := BOX
## AudioStreamPlayer3D each, or AudioStreamPlayer (`flat`).
var _voices: Array[Node] = []
## [voice, the time it is let go, its volume] of the held notes sounding.
var _held: Array = []
## The keys held live (`hold`): "id:semi" → [voice, its volume, the time it was struck].
var _keys := {}
## This module's time: real seconds (ServerTime.now), as of the last call.
var _time := 0.0
## Until when the player's own figure keeps the pose of a live note, and its instrument.
var _pose_until := -1.0
var _pose_item := ""


func _init(g, parent: Node, no_place := false) -> void:
	game = g
	flat = no_place
	for i in VOICES:
		if flat:
			var plain := AudioStreamPlayer.new()
			plain.bus = "Sounds"
			parent.add_child(plain)
			_voices.append(plain)
			continue
		var p := AudioStreamPlayer3D.new()
		p.bus = "Sounds"
		p.unit_size = FULL
		p.max_distance = FARTHEST
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		parent.add_child(p)
		_voices.append(p)


## The server's melodies of the player.
func take_mine(list: Array) -> void:
	mine = Music.kept(list)
	mine_changed.emit()


## Player `id` plays `melody` (Melody.clean'd here again) on item `item`, its track
## `part`, `elapsed` seconds in, along with player `lead`'s (0: their own), started at the
## server's second `since` (NAN: not told, the melody starts `elapsed` before now).
func heard(id: int, item: String, melody: Variant, part: String, elapsed: float, lead := 0, since := NAN) -> void:
	_time = ServerTime.now()
	var m: Variant = Melody.clean(melody)
	if m == null or not Items.has(item):
		return
	if not m.tracks.has(part):
		part = "main"
	var beat: float = m.beat
	var start := _time - elapsed
	var by_clock := _local_of(since)
	if is_finite(by_clock) and absf(by_clock - start) <= MOST_SKEW:
		start = by_clock
	var step := maxi(0, ceili((_time - start) / beat - 0.001))
	# The track's notes by the step they start at: a long melody's step finds its own at once.
	var at_step := {}
	for n: Array in m.tracks[part]:
		if not at_step.has(n[0]):
			at_step[n[0]] = []
		at_step[n[0]].append(n)
	shows[id] = {"item": item, "melody": m, "part": part, "start": start, "step": step, "lead": lead,
		"at_step": at_step, "since": since, "timed": is_finite(by_clock) or not is_finite(since)}
	changed.emit()


## Player `id`'s melody stopped.
func stopped(id: int) -> void:
	if shows.erase(id):
		changed.emit()


## Player `id`, heard from the dark where nobody is seen, plays about at `at` (Protocol.MUSIC_AT).
func take_place(id: int, at: Vector3) -> void:
	_places.erase(id)
	if _places.size() >= PLACES:
		_places.erase(_places.keys()[0])
	_places[id] = at


## The one heard under number `was` is player `id` (Protocol.PERSON's last field): their melody and the keys they hold
## sound on as that player's.
func known_as(was: int, id: int) -> void:
	_places.erase(was)
	if shows.has(was):
		shows[id] = shows[was]
		shows.erase(was)
	for s: Dictionary in shows.values():
		if s.lead == was:
			s.lead = id
	for k: String in _keys.keys():
		if k.begins_with(str(was) + ":"):
			_keys[_key(id, int(k.get_slice(":", 1)))] = _keys[k]
			_keys.erase(k)


## Plays `melody` from step `from` here only, on instrument `item`, track `part` (the
## editor's «Listen»); stopped by `stopped(LISTEN)`.
func listen(melody: Dictionary, from: int, item: String, part := "main") -> void:
	heard(LISTEN, item, melody, part, float(from) * float(melody.beat))


## The music box `key` ([its table's cell, the place on it], MusicBoxes) of item `item`, wound up at the server's second `at`,
## plays `melody` at `place` (world units). False while the server's clock is not known yet: ask again.
func box_heard(key: Array, item: String, melody: Dictionary, at: float, place: Vector3) -> bool:
	var start := _local_of(at)
	if not is_finite(start) or melody.is_empty():
		return false
	box_stopped(key)
	_boxes[_box_next] = [key[0], key[1], place]
	heard(_box_next, item, box_tune(melody), "main", ServerTime.now() - start, 0, at)
	_box_next += 1
	return true


## The box `key` is heard no more: stopped, taken away or left behind.
func box_stopped(key: Array) -> void:
	for id: int in _boxes.keys():
		if _boxes[id][0] == key[0] and _boxes[id][1] == key[1]:
			_boxes.erase(id)
			stopped(id)


## The box [its table's cell, the place on it] heard under `id`, [] for a player's.
func box_of(id: int) -> Array:
	return _boxes[id].slice(0, 2) if _boxes.has(id) else []


## Plays `melody` here only, as music box `item` would; stopped by `stopped(LISTEN)`.
func listen_box(item: String, melody: Dictionary) -> void:
	heard(LISTEN, item, box_tune(melody), "main", 0.0)


## Melody `m` as a music box plays it: all its tracks but the drum's on its one comb, the tune over the others.
static func box_tune(m: Dictionary) -> Dictionary:
	var notes: Array = m.tracks.get("main", []).duplicate()
	for t: String in Melody.TRACKS:
		if t == "main" or t == "drum":
			continue
		for n: Array in m.tracks.get(t, []):
			notes.append(Melody.make(n[0], n[1], n[2], Melody.sign_of(n), maxi(1, Melody.loud_of(n) - UNDER)))
	return {"title": m.title, "beat": m.beat, "steps": m.steps, "tracks": {"main": notes}}


## The item track `track` sounds on in a band (`listen_band`): its own, the tune the pipe's,
## else any; "" when no mod has an instrument.
static func item_of(track: String) -> String:
	var items := Items.by_track()
	if items.is_empty():
		return ""
	return items.get(track, items.get("pipe", items.values()[0]))


## Plays `melody` here only from step `from`, each of its tracks on the item that plays
## that track (`Items.by_track`; the tune on the pipe's, else any): a sheet of notes heard
## in the bag (TuneWindow), a melody of the main menu's editor (MusicDesk). False when no
## instrument is there to play it. Stopped by `stop_band`.
func listen_band(melody: Dictionary, from := 0) -> bool:
	stop_band()
	var items := Items.by_track()
	if items.is_empty():
		return false
	var lead := item_of("main")
	var k := 0
	for t: String in melody.get("tracks", {}):
		var item: String = items.get(t, lead) if t != "main" else lead
		if t == "drum" and not items.has("drum"):
			continue
		heard(LISTEN - k, item, melody, t, float(from) * float(melody.beat))
		k += 1
	return k > 0


## Stops a band's tune (`listen_band`).
func stop_band() -> void:
	for k in Melody.TRACKS.size():
		stopped(LISTEN - k)


## Whether a melody is listened to here (`listen`, `listen_box`).
func listening() -> bool:
	return shows.has(LISTEN)


## Whether a band's tune (`listen_band`) is heard now.
func band_playing() -> bool:
	for k in Melody.TRACKS.size():
		if shows.has(LISTEN - k):
			return true
	return false


## Player `id` held a live key of semitone `semi` above C4 on `item` (`on`), or let it go.
func live(id: int, item: String, semi: int, on: bool) -> void:
	if on:
		hold(id, item, semi)
	else:
		release(id, semi)


## Player `id` (LISTEN: the editor's grid) holds a key of semitone `semi` above C4 on
## `item`: it sounds until `release` (at most MOST_HOLD seconds).
func hold(id: int, item: String, semi: int) -> void:
	_time = ServerTime.now()
	if not Items.has(item) or semi < Melody.LOWEST_SEMI or semi > Melody.HIGHEST_SEMI:
		return
	release(id, semi)
	_rise(id)
	var v: Variant = _strike(item, semi, _where(id))
	if v != null:
		_keys[_key(id, semi)] = [v[0], v[1], _time]


## Player `id`'s key of semitone `semi` let go: its note fades out (FADE).
func release(id: int, semi: int) -> void:
	_time = ServerTime.now()
	var k := _key(id, semi)
	if _keys.has(k):
		var h: Array = _keys[k]
		_keys.erase(k)
		_held.append([h[0], _time, h[1]])


## Every key player `id` holds let go.
func release_all(id: int) -> void:
	for k: String in _keys.keys():
		if k.begins_with(str(id) + ":"):
			release(id, int(k.get_slice(":", 1)))


static func _key(id: int, semi: int) -> String:
	return "%d:%d" % [id, semi]


## The melody player `id` plays as heard ({} none): `shows`' entry.
func show_of(id: int) -> Dictionary:
	return shows.get(id, {})


## The player nearest to this one (within Music.JOIN_REACH) playing a melody this player
## could join, or the music box (`box_of`), 0 none (this player playing one themself: none).
func lead_near() -> int:
	var me: int = game.link.my_id(0)
	if shows.has(me) or game.player == null:
		return 0
	var best := 0
	var best_d := Music.JOIN_REACH * 0.5
	for id: int in shows:
		if id <= LISTEN or id == me:
			continue
		var d := _where(id).distance_to(game.player.global_position)
		if d <= best_d:
			best_d = d
			best = id
	return best


## The player's own figure plays `item`'s pose for Music.LIVE_POSE seconds (a live note).
func pose_live(item: String) -> void:
	_time = ServerTime.now()
	_pose_until = _time + Music.LIVE_POSE
	_pose_item = item


## Whether this player plays a melody now (their own or one played along with).
func mine_playing() -> bool:
	return shows.has(game.link.my_id(0))


## Whether music is heard now (the game's own music keeps quiet then).
func playing() -> bool:
	return not shows.is_empty()


## The step the melody of player `id` is at, -1 for none.
func step_of(id: int) -> int:
	if not shows.has(id):
		return -1
	_time = ServerTime.now()
	var s: Dictionary = shows[id]
	return clampi(floori((_time - float(s.start)) / float(s.melody.beat)), 0, int(s.melody.steps) - 1)


## The beats gone of the melody played nearest to `at` (within Music.HEARD), for those dancing there; -1 with none played.
## Counted from the melody's start on the server's clock: every device shows every dancer on the same step.
func dance_beat(at: Vector3) -> float:
	var best := {}
	var best_d := FARTHEST
	for id: int in shows:
		if id <= LISTEN:
			continue
		var d := _where(id).distance_to(at)
		if d <= best_d:
			best_d = d
			best = shows[id]
	if best.is_empty():
		return -1.0
	return maxf(0.0, ServerTime.now() - float(best.start)) / half_beat(float(best.melody.beat)) * 0.5


## The seconds a dance's frame takes to a melody whose step is `step` seconds.
static func half_beat(step: float) -> float:
	while step < DANCE_LEAST:
		step *= 2.0
	while step > DANCE_MOST:
		step *= 0.5
	return step


## Asks the server's clock when due (ServerTime); every frame, the sound locked or not.
func time_server() -> void:
	clock.update(game.net if game.host == null else null)


## The ping to the server as it stands now, ms (ServerTime.ping_now); -1 not measured yet.
func ping_ms() -> int:
	return roundi(clock.ping_now() * 1000.0) if clock.known() else -1


## The server's second `since` on this module's clock, NAN when not known (nor told).
## Single player's server runs in this process, on this very clock.
func _local_of(since: float) -> float:
	if not is_finite(since):
		return NAN
	return since if game.host != null else clock.local_of(since)


## The server's clock now, by which a board game's time runs (BoardParty.left).
func server_now() -> float:
	return clock.now() + (0.0 if game.host != null else clock.offset())


## Sounds the notes due; every frame.
func update(_delta: float) -> void:
	_time = ServerTime.now()
	for id: int in shows.keys():
		var s: Dictionary = shows[id]
		var m: Dictionary = s.melody
		var beat: float = m.beat
		if not s.timed:
			_retime(s)
		var at := _where(id)
		while int(s.step) < int(m.steps) and float(s.start) + float(s.step) * beat <= _time:
			if _time - (float(s.start) + float(s.step) * beat) < LATE:
				for n: Array in s.at_step.get(s.step, []):
					note(s.item, n, beat, at, id)
			s.step = int(s.step) + 1
		if int(s.step) >= int(m.steps) and _time > float(s.start) + float(m.steps) * beat:
			shows.erase(id)
			changed.emit()
	_pose_own()
	for k: String in _keys.keys():
		if _time - float(_keys[k][2]) > MOST_HOLD:
			release(int(k.get_slice(":", 0)), int(k.get_slice(":", 1)))
	for i in range(_held.size() - 1, -1, -1):
		var h: Array = _held[i]
		var v = h[0]
		var left: float = (float(h[1]) + FADE - _time) / FADE
		if left <= 0.0:
			v.stop()
			_held.remove_at(i)
		elif left < 1.0:
			v.volume_db = linear_to_db(maxf(0.0001, float(h[2]) * left))


## A melody heard before the server's clock was known, timed by it once it is: from the
## step it is at by it (never back, a note is not struck twice).
func _retime(s: Dictionary) -> void:
	var by_clock := _local_of(float(s.since))
	if not is_finite(by_clock):
		return
	s.timed = true
	if absf(by_clock - float(s.start)) > MOST_SKEW:
		return
	s.start = by_clock
	s.step = maxi(int(s.step), ceili((_time - by_clock) / float(s.melody.beat) - 0.001))


## The player's own figure plays its instrument while its melody plays or a live note was
## just struck, standing (Music._pose on the server does it for the others' view of it).
func _pose_own() -> void:
	var p = game.player
	if p == null or flat:
		return
	if p.gesture != "":
		p.dance_beat = dance_beat(p.position)
	var item := ""
	var me: int = game.link.my_id(0)
	if shows.has(me):
		item = shows[me].item
	elif _time < _pose_until:
		item = _pose_item
	var anim: String = Items.get_item(item).get("instrument", {}).get("anim", "") if item != "" and Items.has(item) else ""
	var now: String = p.gesture
	if anim != "" and not game.character.moving() and now != anim:
		p.set_gesture(anim)
	elif (anim == "" or game.character.moving()) and now.begins_with("play_"):
		p.set_gesture("")


## Plays note `n` (Melody: its row and sign, its length in steps of `beat` seconds, how loud)
## on item `item` at `at`.
func note(item: String, n: Array, beat: float, at: Vector3, id := LISTEN) -> void:
	_rise(id)
	var length: int = n[2]
	var v: Variant = _strike(item, clampi(Melody.semi(n), Melody.LOWEST_SEMI, Melody.HIGHEST_SEMI), at,
		float(Melody.LOUD[Melody.loud_of(n)]))
	if v != null and Items.get_item(item).get("instrument", {}).get("hold", false):
		_held.append([v[0], _time + float(length) * beat * CUT, v[1]])


## Strikes a note `semis` semitones above C4 on item `item` at `at`, `loud` times its
## instrument's volume: [the voice, its volume], null when nothing sounds.
func _strike(item: String, semis: int, at: Vector3, loud := 1.0) -> Variant:
	var sound = game.sound
	if not sound.unlocked or sound.mute or not at.is_finite():
		return null
	var it := Items.get_item(item)
	var name: String = it.get("instrument", {}).get("sound", "") if it.get("music_box", "") == "" else it.box_sound
	if it.get("instrument", {}).get("high", "") != "":
		# A drum: the octave's top C and over are its rim, each half counted from its own C.
		if semis >= 12:
			name = it.instrument.high
		semis = posmod(semis, 12)
	var id: String = sound.resolve(name)
	if id == "":
		id = sound.resolve(Score.STAND_INS.get(name, ""))
	var list: Array = sound.streams(id) if id != "" else []
	if list.is_empty():
		return null
	var v = sound.free_voice(_voices)
	for i in range(_held.size() - 1, -1, -1):
		if _held[i][0] == v:
			_held.remove_at(i)
	for k: String in _keys.keys():
		if _keys[k][0] == v:
			_keys.erase(k)
	var volume: float = sound.records[id].volume * loud
	var over := float(semis) * float(it.get("instrument", {}).get("bend", 1.0)) + 12.0 * float(it.get("instrument", {}).get("octave", 0))
	var file := Score.pick(sound.records[id].get("pitches", []), list.size(), over, randf())
	v.stream = list[file[0]]
	v.pitch_scale = file[1]
	v.volume_db = linear_to_db(volume)
	if v.is_inside_tree():
		if not flat:
			v.global_position = at
			v.bus = sound.echo_bus("Sounds")
		v.play()
	return [v, volume]


## A little note rises over player `id`'s figure (Player.tune_up): one of their notes was
## heard. Not for the editor's own notes (LISTEN), heard by this player alone.
func _rise(id: int) -> void:
	if id <= LISTEN:
		return
	var f = null
	if id == game.link.my_id(0):
		f = game.player
	elif game.others != null:
		f = game.others.figure_of(id)
	if f != null:
		f.tune_up()


## Where player `id` stands (world units): the player themself, another, about there for one not seen in the dark
## (take_place), INF unknown.
func _where(id: int) -> Vector3:
	if flat:
		return Vector3.ZERO
	if _boxes.has(id):
		return _boxes[id][2]
	if id <= LISTEN or id == game.link.my_id(0):
		return game.player.global_position if game.player != null and game.player.is_inside_tree() else Vector3.INF
	var at: Vector3 = game.others.position_of(id) if game.others != null else Vector3.INF
	return at if at.is_finite() else _places.get(id, Vector3.INF)
