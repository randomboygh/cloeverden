extends RefCounted
## Composes a piece of music from a theme (content/music/data/music.yaml): the notes and
## when they fall, which music.gd plays in the game and tools/music_preview.gd writes
## into a file. A piece is in a random key, at a random pace, in its motif's meter (4/4,
## a 3/4 waltz or a rocking 6/8); its phrases take turns: one of the theme's motifs, a
## little changed when it comes back, and an answer made up anew from the scale; the last
## phrase ends on the key's note. Under each bar a bass note and the chord's held tone;
## a phrase may be strummed (a gusli's chords on the meter's beats) or broken into a
## kalimba's run up and down the chord, a second voice may sing it a third below, a drum
## may keep the beat, the middle of a piece may move to another key and come home, and
## now and then a sung chord or a high note sounds above (the video scores of 2026-12-18
## taught it these, tools/promo/weekly/*.score.yaml).

## Bars a phrase.
const BARS := 2
## The meters: beats a bar and a beat's length against the theme's `beat` (6/8 counts
## eighths); the lengths a made-up note takes, in beats; where a strummed chord falls in a
## bar ([beat, whole chord or only its upper notes]); the drum's bar ([beat, low or high,
## loudness]).
const METERS := {
	"4/4": {"beats": 4, "pace": 1.0, "lengths": [0.5, 1.0, 1.0, 1.0, 2.0],
		"strum": [[0.0, true], [2.0, true]],
		"drum": [[0.0, true, 1.0], [1.0, false, 0.7], [2.0, true, 0.8], [3.0, false, 0.7]]},
	"3/4": {"beats": 3, "pace": 1.0, "lengths": [0.5, 1.0, 1.0, 2.0],
		"strum": [[1.0, false], [2.0, false]],
		"drum": [[0.0, true, 1.0], [1.0, false, 0.6], [2.0, false, 0.6]]},
	"6/8": {"beats": 6, "pace": 0.5, "lengths": [1.0, 1.0, 2.0, 2.0, 3.0],
		"strum": [[0.0, true], [3.0, true]],
		"drum": [[0.0, true, 1.0], [2.0, false, 0.5], [3.0, true, 0.7], [5.0, false, 0.5]]},
}
## Scales a motif may name for itself ("minor | ..."), semitones over the key.
const MODES := {
	"major": [0, 2, 4, 5, 7, 9, 11],
	"minor": [0, 2, 3, 5, 7, 8, 10],
	"dorian": [0, 2, 3, 5, 7, 9, 10],
	"pentatonic": [0, 2, 4, 7, 9],
	"minor_pentatonic": [0, 3, 5, 7, 10],
}
## The notes played instead when an instrument's bundle is off (its note is not there), or "Music" is off and a player's
## instrument has its voice there.
const STAND_INS := {"pipe_note": "note_flute", "gusli_note": "note_pluck", "music:note_flute": "gusli_note",
	"music:note_kalimba": "gusli_note", "music:note_pluck": "gusli_note", "music:note_bell": "gusli_note"}
## A theme's fields where it does not say.
const DEFAULTS := {
	"scale": [0, 2, 4, 7, 9],
	"keys": [-5, -3, -2, 0],
	"beat": [0.55, 0.7],
	"chords": [0, 5, 9, 7],
	"voice": "note_pluck",
	"answer": "",
	"bass": "note_pluck",
	"hold": "pad",
	"hold_level": 0.35,
	"choir": 0.0,
	"sparkle": "",
	"sparkle_chance": 0.0,
	"motif": "",
	"motifs": [],
	"meters": ["4/4"],
	"second": "",
	"second_chance": 0.0,
	"strum": "",
	"strum_chance": 0.0,
	"arp": "",
	"arp_chance": 0.0,
	"drum": 0.0,
	"drum_low": "drum_boom",
	"drum_high": "drum_tap",
	"drum_level": 0.35,
	"modulate": 0.0,
	"shifts": [2, -3, -5],
	"phrases": [4, 6],
	"rests": 0.25,
	"echo": [],
	"ritard": 1.0,
}
## The held tones' note names start with this.
const HELD := "~"


## The theme `t` with every field filled.
static func full(t: Dictionary) -> Dictionary:
	var out := DEFAULTS.duplicate(true)
	out.merge(t, true)
	return out


## A motif written "[meter] [mode] | degree:beats ..." ("-" a rest) as [degree or null,
## beats] notes; the head before "|" is left to `head`.
static func motif(text: String) -> Array:
	var out := []
	var bar := text.find("|")
	for word in text.substr(bar + 1).split(" ", false):
		var parts := word.split(":")
		if parts.size() != 2:
			continue
		out.append([null if parts[0] == "-" else parts[0].to_int(), parts[1].to_float()])
	return out


## A motif's head: {"meter": "4/4" by default, "mode": a MODES name or ""}.
static func head(text: String) -> Dictionary:
	var out := {"meter": "4/4", "mode": ""}
	var bar := text.find("|")
	if bar < 0:
		return out
	for word in text.left(bar).split(" ", false):
		if METERS.has(word):
			out.meter = word
		elif MODES.has(word):
			out.mode = word
	return out


## Beats a motif's phrase lasts: BARS bars of its meter.
static func phrase_beats(text: String) -> float:
	return float(BARS * METERS[head(text).meter].beats)


## A piece of theme `t` starting at `start` seconds: {"notes": [[time, note name,
## semitones over the file's C, loudness, seconds it lasts], ...] in order, "end": seconds
## it ends, "meter": its meter, "shift": semitones its middle moved, 0 none}. A held tone's
## name starts with HELD: it holds from its time at that pitch, at the theme's hold level, till the next one or the end. `voices` tells how an instrument's
## note is played (the instruments' items: {name: {"octave": octaves it is moved (the pipe's
## file lies an octave up: -1), "hold": a held note, cut at its length}}); a drum's notes
## sound at their own pitch whatever the key.
static func compose(t: Dictionary, rng: RandomNumberGenerator, start: float, voices := {}) -> Dictionary:
	var m := full(t)
	var key: int = m.keys[rng.randi() % m.keys.size()]
	var texts: Array = ([m.motif] if m.motif != "" else []) + Array(m.motifs)
	var text: String = texts[rng.randi() % texts.size()] if not texts.is_empty() else ""
	var top := head(text)
	if text == "":
		top.meter = m.meters[rng.randi() % m.meters.size()]
	var meter: Dictionary = METERS.get(top.meter, METERS["4/4"])
	var beats: int = meter.beats
	var beat: float = rng.randf_range(m.beat[0], m.beat[1]) * meter.pace
	var scale: Array = MODES[top.mode] if top.mode != "" else m.scale
	var degrees := scale.size()
	var chords: Array = m.chords
	var phrases := rng.randi_range(m.phrases[0], m.phrases[1])
	var theme := motif(text)
	var lead: String = m.voice
	var answer: String = m.answer if m.answer != "" else lead
	# The middle of the piece in another key, home again for its end.
	var shift := 0
	var shift_from := phrases
	if phrases >= 4 and rng.randf() < m.modulate:
		shift = m.shifts[rng.randi() % m.shifts.size()]
		shift_from = phrases / 2
	var drums: bool = rng.randf() < m.drum
	var notes := []
	var t0 := start + 1.0
	for ph in phrases:
		var k := key + (shift if ph >= shift_from and ph < phrases - 1 else 0)
		# Every other phrase is the motif (the first one made up, when the theme has
		# none), a little changed after its first time.
		var own := ph % 2 == 0 and not theme.is_empty()
		var line: Array
		if own:
			line = theme.duplicate(true)
			if ph > 0:
				_vary(line, degrees, rng)
		else:
			line = _phrase(degrees, m.rests, beats, meter.lengths, rng)
			if theme.is_empty():
				theme = line.duplicate(true)
		if ph == phrases - 1:
			line[line.size() - 1] = [0, 2.0]
		var voice := lead if ph % 2 == 0 else answer
		var second: bool = m.second != "" and rng.randf() < m.second_chance
		var b := 0.0
		for n: Array in line:
			if n[0] != null:
				var at := t0 + b * beat
				var loud := rng.randf_range(0.55, 0.8)
				var length: float = n[1] * beat
				var semis := k + _degree(scale, n[0])
				_add(notes, voices, at, voice, semis, loud, length)
				if m.echo.size() == 2:
					_add(notes, voices, at + m.echo[0], voice, semis, loud * m.echo[1], length)
					_add(notes, voices, at + 2.0 * m.echo[0], voice, semis, loud * m.echo[1] * m.echo[1], length)
				if second:
					_add(notes, voices, at, m.second, k + _degree(scale, n[0] - 2), loud * 0.5, length)
			b += n[1]
		# How this phrase is accompanied: strummed, broken into a run, or a bass alone.
		var style := ""
		if m.strum != "" and rng.randf() < m.strum_chance:
			style = "strum"
		elif m.arp != "" and rng.randf() < m.arp_chance:
			style = "arp"
		for bar in BARS:
			var root := _snap(chords[(ph * BARS + bar) % chords.size()], scale)
			var chord := _triad(root, scale)
			var at := t0 + bar * beats * beat
			var last_bar := ph == phrases - 1 and bar == BARS - 1
			if m.bass != "":
				_add(notes, voices, at, m.bass, k + root - 12, 0.45, beats * beat)
			if m.hold != "":
				notes.append([at, HELD + m.hold, k + root, m.hold_level, 0.0])
			if style == "strum":
				var hits: Array = meter.strum
				for i in hits.size():
					var hit: Array = hits[i]
					var until: float = hits[i + 1][0] if i + 1 < hits.size() else float(beats)
					var tones: Array = chord if hit[1] else chord.slice(1)
					for j in tones.size():
						_add(notes, voices, at + hit[0] * beat + j * 0.025, m.strum, k + tones[j],
							0.22 if hit[1] else 0.17, (until - hit[0]) * beat)
					if last_bar:
						break
			elif style == "arp":
				# Up and down the chord over the melody's middle, two notes a beat (a 6/8's one).
				var up := 12 if root < 3 else 0
				var run: Array = [chord[0] + up, chord[1] + up, chord[2] + up, chord[1] + up]
				var step := beat * (1.0 if meter.pace < 1.0 else 0.5)
				var count := roundi(beats * beat / step)
				for i in (1 if last_bar else count):
					_add(notes, voices, at + i * step, m.arp, k + run[i % run.size()],
						rng.randf_range(0.18, 0.25), step * 2.0)
			if m.choir > 0.0 and rng.randf() < m.choir:
				notes.append([at, "note_choir", k + root, 0.3, beats * beat])
			if m.sparkle != "":
				for i in beats:
					if rng.randf() < m.sparkle_chance:
						var d := rng.randi_range(0, degrees - 1)
						_add(notes, voices, at + (i + 0.5) * beat, m.sparkle, k + scale[d] + 12, rng.randf_range(0.2, 0.35), beat)
			if drums and (ph > 0 or phrases <= 3):
				var level: float = m.drum_level
				for hit: Array in ([meter.drum[0]] if last_bar else meter.drum):
					var name: String = m.drum_low if hit[1] else m.drum_high
					notes.append([at + hit[0] * beat, name, 0, level * hit[2] * rng.randf_range(0.85, 1.0), beat])
				# A little roll into the next phrase.
				if bar == BARS - 1 and not last_bar and rng.randf() < 0.35:
					for i in 2:
						notes.append([at + (beats - 0.5 + 0.25 * i) * beat, m.drum_high, 0, level * 0.45, beat * 0.25])
		t0 += BARS * beats * beat
		beat *= m.ritard
	notes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return {"notes": notes, "end": t0 + 3.0, "meter": top.meter, "shift": shift}


## Adds a note of voice `name`: an instrument's file an octave up is played an octave down,
## a held note is cut at its length (else it rings out; `length` still tells when its
## voice may be taken).
static func _add(notes: Array, voices: Dictionary, at: float, name: String, semis: int, loud: float, length: float) -> void:
	var info: Dictionary = voices.get(name, {})
	notes.append([at, name, semis + 12 * int(info.get("octave", 0)), loud, length])


## Which file of a note sounds `semis` semitones over the note's own, and how fast it is played: [index, pitch scale].
## `pitches`: the semitones of its files (the sound's `pitches`); a sound without them has `count` files alike, one
## by chance `roll` (0..1).
static func pick(pitches: Array, count: int, semis: float, roll := 0.0) -> Array:
	if pitches.is_empty():
		return [mini(int(roll * count), count - 1), pow(2.0, semis / 12.0)]
	var best := 0
	for i in mini(pitches.size(), count):
		if absf(semis - pitches[i]) < absf(semis - pitches[best]):
			best = i
	return [best, pow(2.0, (semis - pitches[best]) / 12.0)]


## Semitones of scale degree `degree` (past the scale's ends: in the octaves round it).
static func _degree(scale: Array, degree: int) -> int:
	var n := scale.size()
	return scale[posmod(degree, n)] + 12 * floori(float(degree) / n)


## Chord root `root` moved down onto the scale when it is not on it.
static func _snap(root: int, scale: Array) -> int:
	for down in 3:
		if posmod(root - down, 12) in scale:
			return root - down
	return root


## The chord on `root`: its third and fifth the scale's own (a major or a minor chord).
static func _triad(root: int, scale: Array) -> Array:
	var third := root + 4
	if posmod(root + 3, 12) in scale and not posmod(root + 4, 12) in scale:
		third = root + 3
	var fifth := root + 7
	if not posmod(root + 7, 12) in scale and posmod(root + 6, 12) in scale:
		fifth = root + 6
	return [root, third, fifth]


## A phrase made up: [scale degree or null for a rest, beats] notes filling BARS bars of
## `beats` beats, of `lengths`, walking the scale by small steps within an octave and a
## step (degrees 0..degrees + 1) from about its middle; a note is a rest by chance `rests`.
static func _phrase(degrees: int, rests: float, beats: int, lengths: Array, rng: RandomNumberGenerator) -> Array:
	var out := []
	var left := float(BARS * beats)
	var d := rng.randi_range(2, degrees)
	while left > 0.0:
		var length: float = lengths[rng.randi() % lengths.size()]
		length = minf(length, left)
		if rng.randf() < rests:
			out.append([null, length])
		else:
			d = clampi(d + rng.randi_range(-2, 2), 0, degrees + 1)
			out.append([d, length])
		left -= length
	return out


## Changes a few notes of phrase `line` by a step of the scale.
static func _vary(line: Array, degrees: int, rng: RandomNumberGenerator) -> void:
	for n: Array in line:
		if n[0] != null and rng.randf() < 0.3:
			n[0] = clampi(n[0] + rng.randi_range(-1, 1), -2, degrees * 2)
