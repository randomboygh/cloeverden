extends RefCounted
## Composes a piece of music from a theme (content/music/data/music.yaml): the notes and
## when they fall, which music.gd plays in the game and tools/music_preview.gd writes
## into a file. A piece is in a random key, at a random pace; its phrases take turns:
## the theme's motif, a little changed when it comes back, and an answer made up anew
## from the scale; the last phrase ends on the key's note. Under each bar a bass note
## and the chord's held tone, now and then a sung chord or a high note above.

## Bars a phrase, beats a bar.
const BARS := 2
const BEATS := 4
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


## A motif written "degree:beats ..." ("-" a rest) as [degree or null, beats] notes.
static func motif(text: String) -> Array:
	var out := []
	for word in text.split(" ", false):
		var parts := word.split(":")
		if parts.size() != 2:
			continue
		out.append([null if parts[0] == "-" else parts[0].to_int(), parts[1].to_float()])
	return out


## A piece of theme `t` starting at `start` seconds: {"notes": [[time, note name,
## semitones over the file's C, loudness], ...] in order, "end": seconds it ends}.
## A held tone's name starts with HELD: it holds from its time at that pitch, at the
## theme's hold level, till the next one or the end.
static func compose(t: Dictionary, rng: RandomNumberGenerator, start: float) -> Dictionary:
	var m := full(t)
	var key: int = m.keys[rng.randi() % m.keys.size()]
	var beat := rng.randf_range(m.beat[0], m.beat[1])
	var scale: Array = m.scale
	var degrees := scale.size()
	var chords: Array = m.chords
	var phrases := rng.randi_range(m.phrases[0], m.phrases[1])
	var theme := motif(m.motif)
	var lead: String = m.voice
	var answer: String = m.answer if m.answer != "" else lead
	var notes := []
	var t0 := start + 1.0
	for ph in phrases:
		# Every other phrase is the motif (the first one made up, when the theme has
		# none), a little changed after its first time.
		var own := ph % 2 == 0 and not theme.is_empty()
		var line: Array
		if own:
			line = theme.duplicate(true)
			if ph > 0:
				_vary(line, degrees, rng)
		else:
			line = _phrase(degrees, m.rests, rng)
			if theme.is_empty():
				theme = line.duplicate(true)
		if ph == phrases - 1:
			line[line.size() - 1] = [0, 2.0]
		var voice := lead if ph % 2 == 0 else answer
		var b := 0.0
		for n: Array in line:
			if n[0] != null:
				var degree: int = n[0]
				var octave := floori(float(degree) / degrees)
				var semis: int = key + scale[posmod(degree, degrees)] + 12 * octave
				var at := t0 + b * beat
				var loud := rng.randf_range(0.55, 0.8)
				notes.append([at, voice, semis, loud])
				if m.echo.size() == 2:
					notes.append([at + m.echo[0], voice, semis, loud * m.echo[1]])
					notes.append([at + 2.0 * m.echo[0], voice, semis, loud * m.echo[1] * m.echo[1]])
			b += n[1]
		for bar in BARS:
			var root: int = chords[(ph * BARS + bar) % chords.size()]
			var at := t0 + bar * BEATS * beat
			if m.bass != "":
				notes.append([at, m.bass, key + root - 12, 0.45])
			if m.hold != "":
				notes.append([at, HELD + m.hold, key + root, m.hold_level])
			if m.choir > 0.0 and rng.randf() < m.choir:
				notes.append([at, "note_choir", key + root, 0.3])
			if m.sparkle != "":
				for i in BEATS:
					if rng.randf() < m.sparkle_chance:
						var d := rng.randi_range(0, degrees - 1)
						notes.append([at + (i + 0.5) * beat, m.sparkle, key + scale[d] + 12, rng.randf_range(0.2, 0.35)])
		t0 += BARS * BEATS * beat
		beat *= m.ritard
	notes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return {"notes": notes, "end": t0 + 3.0}


## A phrase made up: [scale degree or null for a rest, beats] notes filling BARS bars,
## walking the scale by small steps within an octave and a step (degrees 0..degrees +
## 1) from about its middle; a note is a rest by chance `rests`.
static func _phrase(degrees: int, rests: float, rng: RandomNumberGenerator) -> Array:
	var out := []
	var left := float(BARS * BEATS)
	var d := rng.randi_range(2, degrees)
	while left > 0.0:
		var length: float = [0.5, 1.0, 1.0, 1.0, 2.0][rng.randi() % 5]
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
			n[0] = clampi(n[0] + rng.randi_range(-1, 1), 0, degrees + 1)
