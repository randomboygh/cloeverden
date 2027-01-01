extends SceneTree
## Writes pieces of music as they would sound in the game into WAV files, to hear the
## themes without playing: each theme of content/music/data/music.yaml composed by
## src/client/audio/music_score.gd and mixed from the mod's notes like music.gd plays
## them (the same number of voices, the held tone's glide and dips), over a quiet bed of
## the sound of the place when one is named.
## godot --headless --path . --script res://tools/music_preview.gd -- <out dir> [seed] [theme ...]
##
## A score instead of a theme: a piece written out note by note for a video (tools/promo, a
## week's `music.score`), its tracks played with the game's own notes (the music mod's and the
## instruments'), mixed the same way, into <out file>:
## godot --headless --path . --script res://tools/music_preview.gd -- --score <score.yaml> <out file>
##
## A tune a message bottle brings (SeaTune, from its number), its tracks played as players
## would play them together: the tune on a pipe, the gusli's and the pipe's parts, the drum:
## godot --headless --path . --script res://tools/music_preview.gd -- --tune <number> <out file>

const Score := preload("res://src/client/audio/music_score.gd")
const Yaml := preload("res://src/shared/content/yaml.gd")
const Melody := preload("res://src/shared/game/people/melody.gd")
const SOUNDS := ["res://content/music/data/sounds.yaml", "res://content/tools/instruments/data/sounds.yaml",
	"res://content/tools/ivory/data/sounds.yaml"]
const SeaTune := preload("res://src/shared/game/people/sea_tune.gd")

const RATE := 22050
const VOICES := 8
const NOTES := "res://content/music/sounds/%s.wav"
## Where else a score's note may lie: the instruments' notes (pipe, gusli, drum).
const MORE_NOTES := ["res://content/tools/instruments/sounds/%s.wav", "res://content/tools/bell/sounds/%s.wav",
	"res://content/tools/ivory/sounds/%s.wav"]
const INSTRUMENTS := "res://content/tools/instruments/data/items.yaml"
const NATURE := "res://content/sounds/nature/sounds/%s.wav"
## The place's sound under a theme, and how loud.
const BEDS := {
	"fire": ["fire", 0.25], "stars": ["crickets", 0.2], "cave": ["water", 0.08],
	"boat": ["water", 0.25], "after_storm": ["wind", 0.2], "first_snow": ["wind", 0.12],
	"summit": ["wind", 0.2], "winter": ["wind", 0.12],
}

var _samples := {}
## The notes' sound records by id, and the turn of a sound whose files are alike.
var _records := {}
var _turn := 0
## How the instruments' notes are played (Music.instrument_voices): from their items.
var _voices := {}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: -- <out dir> [seed] [theme ...]")
		quit(1)
		return
	if args[0] == "--score" and args.size() >= 3:
		_score(args[1], args[2])
		quit()
		return
	if args[0] == "--tune" and args.size() >= 3:
		_tune(SeaTune.compose(args[1].to_int()), args[2])
		quit()
		return
	_voices = _instrument_voices()
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var seed := args[1].to_int() if args.size() > 1 else 1
	var only := args.slice(2)
	var yaml = Yaml.new()
	var themes: Array = yaml.parse(FileAccess.get_file_as_string("res://content/music/data/music.yaml"))
	for t: Dictionary in themes:
		if not only.is_empty() and not t.id in only:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = seed * 7919 + hash(t.id)
		var piece := Score.compose(t, rng, 0.0, _voices)
		var mix := _mix(piece)
		if BEDS.has(t.id):
			_bed(mix, BEDS[t.id][0], BEDS[t.id][1])
		_save(mix, "%s/%s.wav" % [out, t.id])
		print("%s: %.0f s, %d notes" % [t.id, piece.end, piece.notes.size()])
	quit()


func _mix(piece: Dictionary) -> PackedFloat32Array:
	var end: float = piece.end
	var buf := PackedFloat32Array()
	buf.resize(int((end + 4.0) * RATE))
	# Every note a voice played: [start second, sample, pitch, loudness, cut second, second its
	# note is done].
	var played := []
	var held := []
	for n: Array in piece.notes:
		var name: String = n[1]
		if name.begins_with(Score.HELD):
			held.append(n)
			continue
		var note := _note(name, n[2])
		if note[0].is_empty():
			note = _note(Score.STAND_INS.get(name, ""), n[2])
		var s: PackedFloat32Array = note[0]
		if s.is_empty():
			continue
		var at: float = n[0]
		var pitch: float = note[1]
		# A free voice, else one whose note is done, else the one that has played longest
		# (Music._voice).
		var busy := played.filter(func(v: Array) -> bool: return at < minf(v[4], v[0] + v[1].size() / (RATE * v[2])))
		if busy.size() >= VOICES:
			var take: Array = busy[0]
			var done := false
			for v: Array in busy:
				var over: bool = at >= v[5]
				if (over and not done) or (over == done and v[0] < take[0]):
					take = v
					done = over
			take[4] = at
		var length: float = n[4] if n.size() > 4 else 0.0
		var cut := at + length if _voices.get(name, {}).get("hold", false) and length > 0.0 else INF
		played.append([at, s, pitch, n[3], cut, at + length])
	for v: Array in played:
		_put(buf, v[1], v[0], v[2], v[3], v[4])
	_hold(buf, held, end)
	return buf


## Adds sample `s` from `at` seconds at `pitch` times `level`, cut short at `cut`.
func _put(buf: PackedFloat32Array, s: PackedFloat32Array, at: float, pitch: float, level: float, cut: float) -> void:
	var o := int(at * RATE)
	var stop := mini(buf.size(), o + int(s.size() / pitch))
	if cut < INF:
		stop = mini(stop, int(cut * RATE))
	var fade := int(0.01 * RATE)
	for i in range(o, stop):
		var x := (i - o) * pitch
		var k := int(x)
		if k + 1 >= s.size():
			break
		var g := level * minf(1.0, float(stop - i) / fade) if cut < INF else level
		buf[i] += lerpf(s[k], s[k + 1], x - k) * g


## The held tone as music.gd's pad: it starts quiet and swells toward the theme's
## level at 0.15 a second, dips to 0.6 at each new chord and glides out from 4
## seconds before the end.
func _hold(buf: PackedFloat32Array, held: Array, end: float) -> void:
	if held.is_empty():
		return
	var s := _sample(held[0][1].substr(1))
	if s.is_empty():
		return
	var level := 0.0
	var want: float = held[0][3]
	var pitch := 1.0
	var x := 0.0
	var next := 0
	var on := false
	for i in range(int(held[0][0] * RATE), buf.size()):
		var t := float(i) / RATE
		while next < held.size() and held[next][0] <= t:
			pitch = pow(2.0, float(held[next][2]) / 12.0)
			level *= 0.6
			on = true
			next += 1
		var w := want if t < end - 4.0 else 0.0
		level = move_toward(level, w, 0.15 / RATE)
		if not on or (level <= 0.001 and w == 0.0):
			continue
		x = fmod(x + pitch, s.size())
		var k := int(x)
		buf[i] += lerpf(s[k], s[(k + 1) % s.size()], x - k) * level


## Mixes the loop `name` of nature under the piece at `level`, rising and falling at the ends.
func _bed(buf: PackedFloat32Array, name: String, level: float) -> void:
	var s := _load(NATURE % name)
	if s.is_empty():
		return
	for i in buf.size():
		var t := float(i) / RATE
		var g := level * minf(1.0, t / 2.0) * minf(1.0, (buf.size() - i) / (2.0 * RATE))
		buf[i] += s[i % s.size()] * g


## The instruments' notes as Score.compose wants them, read from their items' file.
func _instrument_voices() -> Dictionary:
	var out := {}
	var items: Array = Yaml.new().parse(FileAccess.get_file_as_string(INSTRUMENTS))
	for it: Dictionary in items:
		if it.get("instrument", {}).get("sound", "") != "":
			out[it.instrument.sound] = {"octave": int(it.get("instrument", {}).get("octave", 0)), "hold": it.get("instrument", {}).get("hold", false)}
	return out


## Note `name` sounded `semis` semitones over its own: [the samples, the pitch they are played at] (Score.pick), no
## samples when there is no such note.
func _note(name: String, semis: float) -> Array:
	if _records.is_empty():
		for path: String in SOUNDS:
			for r: Dictionary in Yaml.new().parse(FileAccess.get_file_as_string(path)):
				_records[r.id] = r
	var rec: Dictionary = _records.get(name, {})
	var count := int(rec.get("variants", 1))
	_turn = (_turn + 1) % count
	var pick := Score.pick(rec.get("pitches", []), count, semis, (_turn + 0.5) / count)
	return [_sample(name if count == 1 else "%s_%d" % [name, pick[0] + 1]), pick[1]]


func _sample(name: String) -> PackedFloat32Array:
	if not _samples.has(name):
		_samples[name] = _load(NOTES % name)
		for more: String in MORE_NOTES:
			if _samples[name].is_empty():
				_samples[name] = _load(more % name)
	return _samples[name]


## Writes score `path` into WAV `out`. A score: `step` (seconds a step), `key` (semitones the
## whole score is moved up), `lead` (seconds of quiet before the first step), `tail` (seconds
## after the last), `echo` [seconds, loudness] for the whole mix, and `tracks`, each a `sound`
## (a note of the game, e.g. note_flute, pipe_note, drum_boom) at `loud`, moved `octave`
## octaves (pipe_note is a C5: -1), its pitch steps times `bend` (the drum's 0.333), `cut`
## true to stop each note at its length like a held pipe, `held` true for a held tone (pad,
## drone) gliding from chord to chord like music.gd's, and `notes`: a string or a list of
## strings (one per scene, read one after another) in Melody.parse's words, "row:steps",
## "row+row:steps" a chord, "-:steps" a rest, rows the white keys from C4 (0 C4, 7 C5, -7 C3);
## a row may end with "#" or "b" for its sharp or flat and with "!" (louder) or "?" (softer).
func _score(path: String, out: String) -> void:
	var yaml = Yaml.new()
	var sc: Dictionary = yaml.parse(FileAccess.get_file_as_string(path), path)
	if yaml.error != "":
		printerr(yaml.error)
		return
	var step := float(sc.get("step", 0.25))
	var key := int(sc.get("key", 0))
	var lead := float(sc.get("lead", 0.0))
	var steps := 0
	var tracks := []
	for tr: Dictionary in sc.tracks:
		var notes := _score_notes(tr.notes)
		tracks.append([tr, notes])
		for n: Array in notes:
			steps = maxi(steps, n[0] + n[2])
	var end := lead + steps * step
	var buf := PackedFloat32Array()
	buf.resize(int((end + float(sc.get("tail", 3.0))) * RATE))
	for pair: Array in tracks:
		var tr: Dictionary = pair[0]
		var name := String(tr.sound)
		var level := float(tr.get("loud", 0.7))
		var octave := float(tr.get("octave", 0))
		var bend := float(tr.get("bend", 1.0))
		if tr.get("held", false):
			var held := []
			for n: Array in pair[1]:
				held.append([lead + n[0] * step, Score.HELD + name, key + n[1], level])
			_hold(buf, held, end + 4.0 - step)
			continue
		if _note(name, 0.0)[0].is_empty():
			printerr("no note " + name)
			continue
		for n: Array in pair[1]:
			var note := _note(name, float(key + n[1]) * bend + octave * 12.0)
			var s: PackedFloat32Array = note[0]
			var pitch: float = note[1]
			var at: float = lead + n[0] * step
			var cut: float = at + n[2] * step * 0.95 if tr.get("cut", false) else INF
			_put(buf, s, at, pitch, level * n[3], cut)
	var e: Array = sc.get("echo", [])
	if e.size() == 2:
		var d := int(float(e[0]) * RATE)
		for i in range(d, buf.size()):
			buf[i] += buf[i - d] * float(e[1])
	# Below clipping, as loud as the game's pieces are mixed.
	var peak := 0.0
	for x in buf:
		peak = maxf(peak, absf(x))
	if peak > 0.9:
		for i in buf.size():
			buf[i] *= 0.9 / peak
	_save(buf, out)
	print("%s: %.1f s, %d steps" % [out, end, steps])


## Melody `m` played by a band into WAV file `out`: each track on its instrument's note
## ([note, level, octave, bend, cut at its length]), the drum's rim from the octave's C up.
func _tune(m: Dictionary, out: String) -> void:
	var band := {"main": ["pipe_note", 0.55, -1.0, 1.0, true], "pipe": ["pipe_note", 0.35, -1.0, 1.0, true],
		"gusli": ["gusli_note", 0.5, 0.0, 1.0, false], "drum": ["drum_boom", 0.6, 0.0, 0.333, false]}
	var step := float(m.beat)
	var end := step * int(m.steps)
	var buf := PackedFloat32Array()
	buf.resize(int((end + 3.0) * RATE))
	for t: String in m.tracks:
		var b: Array = band.get(t, band.main)
		for n: Array in m.tracks[t]:
			var semis := Melody.semi(n)
			var name: String = b[0]
			if t == "drum":
				if semis >= 12:
					name = "drum_tap"
				semis = posmod(semis, 12)
			var note := _note(name, float(semis) * b[3] + b[2] * 12.0)
			var s: PackedFloat32Array = note[0]
			if s.is_empty():
				continue
			var at := float(n[0]) * step
			var cut: float = at + float(n[2]) * step * 0.95 if b[4] else INF
			_put(buf, s, at, note[1], b[1] * Melody.LOUD[Melody.loud_of(n)], cut)
	var peak := 0.0
	for x in buf:
		peak = maxf(peak, absf(x))
	if peak > 0.9:
		for i in buf.size():
			buf[i] *= 0.9 / peak
	_save(buf, out)
	print("%s: %.1f s, %d steps, %d notes" % [out, end, m.steps, Melody.count(m)])


## A score track's notes (a string or a list of them, one after another) as [step, semitones
## over C4, steps, loudness].
func _score_notes(text: Variant) -> Array:
	var parts: Array = text if text is Array else [text]
	var out := []
	var step := 0
	for part: String in parts:
		for token in part.split(" ", false):
			var bits := token.split(":")
			if bits.size() != 2:
				continue
			var length := maxi(1, bits[1].to_int())
			if bits[0] != "-":
				for row: String in bits[0].split("+"):
					var loud := 1.0
					var semi := 0
					while row.length() > 1 and row[-1] in ["#", "b", "!", "?"]:
						match row[-1]:
							"#": semi += 1
							"b": semi -= 1
							"!": loud *= 1.3
							"?": loud *= 0.6
						row = row.left(-1)
					out.append([step, Melody.semi_of(row.to_int()) + semi, length, loud])
			step += length
	return out


## A 16-bit mono WAV at RATE (as tools/make_sounds.gd writes them) as numbers -1..1.
func _load(path: String) -> PackedFloat32Array:
	var bytes := FileAccess.get_file_as_bytes(path)
	var out := PackedFloat32Array()
	if bytes.size() < 44:
		return out
	# Find the data chunk.
	var p := 12
	while p + 8 <= bytes.size():
		var id := bytes.slice(p, p + 4).get_string_from_ascii()
		var size := bytes.decode_u32(p + 4)
		if id == "data":
			var n := size / 2
			out.resize(n)
			for i in n:
				out[i] = bytes.decode_s16(p + 8 + i * 2) / 32768.0
			return out
		p += 8 + size
	return out


func _save(buf: PackedFloat32Array, path: String) -> void:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	w.save_to_wav(path)
