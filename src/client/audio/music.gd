extends "res://src/client/audio/music_moments.gd"
## Quiet music, now and then (decision 89): pieces composed anew each time
## (music_score.gd) from the themes of the mods (content/music/data/music.yaml, kind
## `music`, a theme a moment, by its bare id: the last loaded mod's wins) and played
## with their notes (note_pluck, note_bell, note_flute, note_kalimba, note_choir, pad,
## drone: a C each, played at other pitches) and the instruments' (pipe_note, gusli_note,
## drum_boom, drum_tap, as their items say: Score.STAND_INS when that bundle is off).
##
## The moments that call a piece of their own are watched by music_moments.gd. A piece of a
## moment that ends (the player walks from the fire, out of the cave) or a blow to the
## player lets the piece go: no new notes, the held tone glides out. The notes are
## scheduled ahead and started on the frame they fall in, which a slow piece forgives; a
## held note (the pipe's) is cut at its length, and a voice whose note is over is the
## first taken for a new one. `game` is the Main node; Sound runs it each frame.

const Score := preload("res://src/client/audio/music_score.gd")

## Note voices.
const VOICES := 8
## Seconds a piece swells in, and a let-go piece's notes ring out; a cut note fades in
## this many seconds.
const FADE_IN := 5.0
const LET_GO := 3.0
const CUT_FADE := 0.06

## The notes waiting: [time, voice id, semitones over the file's C, volume, seconds], in order.
var _notes: Array = []
var _voices: Array[AudioStreamPlayer] = []
## Per voice: when its note is over, whether it is cut then, and its loudness while fading.
var _over: PackedFloat32Array = []
var _cut: Array[bool] = []
var _pad: AudioStreamPlayer
var _pad_level := 0.0
var _pad_want := 0.0
var _pad_target := 0.35
var _pad_rate := 0.15
## The held tone's note of the piece playing (pad, drone).
var _held := "pad"
## How the instruments' notes are played, from their items (Score.compose's `voices`).
var _instruments := {}


func _init(g) -> void:
	game = g
	rng.randomize()
	_since = (GAPS[0] - 1.0) * 60.0
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		g.sound.add_child(p)
		_voices.append(p)
		_cut.append(false)
	_over.resize(VOICES)
	_pad = AudioStreamPlayer.new()
	_pad.bus = "Music"
	g.sound.add_child(_pad)
	for rec: Dictionary in Content.records("music"):
		_themes[_bare(rec.id)] = rec
	_instruments = instrument_voices()


## How the instruments' notes are played, from the items that have them (note_sound,
## note_octave, note_hold): {note: {"octave": .., "hold": ..}}.
static func instrument_voices() -> Dictionary:
	var out := {}
	for it: Dictionary in Content.records("items"):
		var note: String = it.get("instrument", {}).get("sound", "")
		if note != "" and not out.has(note):
			out[note] = {"octave": int(it.get("instrument", {}).get("octave", 0)), "hold": bool(it.get("instrument", {}).get("hold", false))}
	return out


## The themes by their bare ids.
func themes() -> Dictionary:
	return _themes


## Starts the notes due and fades the held tone; every frame.
func update(delta: float) -> void:
	_time += delta
	_cut_notes(delta)
	_play_due()
	_fade_pad(delta)
	if playing() and _time >= _end:
		_end = -1.0
		_since = 0.0
		mood = ""


## Looks whether a piece is due or its moment is over, `delta` seconds since the last look.
func think(delta: float) -> void:
	# The game's music keeps quiet while players' music is heard (decision 210).
	if game.instruments != null and game.instruments.playing():
		if playing():
			let_go()
		return
	var hurt := _hurt()
	var occasion := _occasion(delta)
	if playing():
		if hurt or not _lasts(mood):
			let_go()
		return
	_since += delta
	if occasion == "fire":
		# The same piece for everyone by this fire tonight.
		var at: Vector3 = game.sound.fire_position()
		start(occasion, hash([floori(at.x), floori(at.z), game.clock.day]) | 1)
	elif occasion != "":
		start(occasion)


## Starts a piece of theme `id` now; `seed` (0 none) makes the same piece every time.
func start(id: String, seed := 0) -> void:
	if not _themes.has(id):
		return
	var r := rng
	if seed != 0:
		r = RandomNumberGenerator.new()
		r.seed = seed
	var t: Dictionary = Score.full(_themes[id])
	var piece := Score.compose(t, r, _time, _instruments)
	_notes = piece.notes
	# The piece swells in.
	for n: Array in _notes:
		n[3] *= clampf((n[0] - _time) / FADE_IN, 0.3, 1.0)
	_end = piece.end
	mood = id
	_heard[id] = _time
	_held = t.hold
	_pad_target = t.hold_level
	_pad_rate = 0.15
	_pad_want = 0.0


## Lets the piece go: no new notes, the held tone glides out, what rings rings out.
func let_go() -> void:
	if not playing():
		return
	_notes.clear()
	_pad_want = 0.0
	_pad_target = 0.0
	_pad_rate = 0.5
	_end = minf(_end, _time + LET_GO)


## Starts the notes whose time has come.
func _play_due() -> void:
	while not _notes.is_empty() and _notes[0][0] <= _time:
		var n: Array = _notes.pop_front()
		var name: String = n[1]
		if name.begins_with(Score.HELD):
			_set_pad(name.substr(Score.HELD.length()), pow(2.0, float(n[2]) / 12.0))
			continue
		var id: String = game.sound.resolve(name)
		var list: Array = game.sound.streams(id)
		if list.is_empty():
			id = game.sound.resolve(Score.STAND_INS.get(name, ""))
			list = game.sound.streams(id)
		if list.is_empty():
			continue
		var file := Score.pick(game.sound.records[id].get("pitches", []), list.size(), float(n[2]), randf())
		var i := _voice()
		var p := _voices[i]
		p.stream = list[file[0]]
		p.pitch_scale = file[1]
		p.volume_db = linear_to_db(n[3])
		var length: float = n[4] if n.size() > 4 else 0.0
		_over[i] = _time + length
		_cut[i] = length > 0.0 and _instruments.get(name, {}).get("hold", false)
		if not game.sound.mute:
			p.play()


## The voice for a new note: a free one, else one whose note is over, else the one that
## has played longest (tools/music_preview.gd takes them the same way).
func _voice() -> int:
	var best := -1
	var best_t := -1.0
	var done := false
	for i in _voices.size():
		var p := _voices[i]
		if not p.playing:
			return i
		var over := _time >= _over[i]
		var t := p.get_playback_position()
		if (over and not done) or (over == done and t > best_t):
			best = i
			best_t = t
			done = over
	return best


## Fades out and stops the held notes past their length.
func _cut_notes(delta: float) -> void:
	for i in _voices.size():
		if _cut[i] and _time >= _over[i] and _voices[i].playing:
			var v := db_to_linear(_voices[i].volume_db) - delta / CUT_FADE
			if v <= 0.01:
				_voices[i].stop()
				_cut[i] = false
			else:
				_voices[i].volume_db = linear_to_db(v)


## Holds the held tone `name` at `pitch`; a new chord glides in under a short dip.
func _set_pad(name: String, pitch: float) -> void:
	var list: Array = game.sound.streams(name)
	if list.is_empty():
		return
	if _pad.stream != list[0]:
		_pad.stop()
		_pad.stream = list[0]
	if not _pad.playing and not game.sound.mute:
		_pad.volume_db = linear_to_db(0.001)
		_pad.play()
	_pad.pitch_scale = pitch
	_pad_level *= 0.6
	_pad_want = _pad_target


func _fade_pad(delta: float) -> void:
	if not playing() or _time > _end - 4.0:
		_pad_want = 0.0
	_pad_level = move_toward(_pad_level, _pad_want, delta * _pad_rate)
	if _pad.playing:
		if _pad_level <= 0.001 and _pad_want == 0.0:
			_pad.stop()
		else:
			_pad.volume_db = linear_to_db(maxf(_pad_level, 0.001))


## An id without its mod: "music:fire" is "fire".
static func _bare(id: String) -> String:
	var i := id.find(":")
	return id if i < 0 else id.substr(i + 1)
