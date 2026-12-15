extends RefCounted
## A melody (Melody) as ABC notation (abcnotation.com, standard 2.1) and back: the text a player
## copies, shares and pastes (user 2026-12-15, in place of the game's own text).
## Written (`write`): X, T (the name), M:4/4, L:1/8 (a step is an eighth), Q:1/4=<pace>, a voice
## a track named in the head (V:main, V:pipe, V:gusli, V:drum on a percussion staff; more voices
## of a track where its notes overlap: V:main2 …), K:C, then each voice's music after its name in
## brackets ([V:main]), so the text still reads when a field drops its line ends: bars of eight
## steps, notes struck and held alike as one chord in brackets, a note over a bar line tied.
## Read (`read`): the first tune of any ABC text: its fields, voices, inline fields, notes with
## their own accidentals and the key's, lengths, chords, rests, ties, broken rhythm, tuplets,
## repeats played twice (with first and second endings); a message round it and lines run
## together too. A voice named as a track goes to it, a percussion voice to the drum, any other
## to the tune. The editor writes white keys only: the tune is moved by whole semitones to where
## the fewest of its notes are black (and by octaves into C3..C7); notes still black or out of
## range are dropped, the length cut at Melody.MOST_STEPS, lengths between steps rounded: `read`
## tells of each.

const Melody := preload("res://src/shared/game/melody.gd")

## The notes' letters and their semitones above C.
const LETTERS := "CDEFGAB"
const SEMIS := [0, 2, 4, 5, 7, 9, 11]
## Steps a bar (4/4 in eighths) and bars a line, as written.
const BAR := 8
const BARS_A_LINE := 4
## A major key's sharps (+) or flats (-) by its tonic, and each mode's shift from major.
const MAJOR := {"C": 0, "G": 1, "D": 2, "A": 3, "E": 4, "B": 5, "F#": 6, "C#": 7,
	"F": -1, "Bb": -2, "Eb": -3, "Ab": -4, "Db": -5, "Gb": -6, "Cb": -7}
const MODES := {"maj": 0, "ion": 0, "mix": -1, "dor": -2, "m": -3, "min": -3, "aeo": -3, "phr": -4, "loc": -5, "lyd": 1}
## The order sharps and flats come in a key signature.
const SHARPS := "FCGDAEB"
const FLATS := "BEADGCF"
## The fields a tune's head may hold, and those a line of its music may.
const HEAD_FIELDS := "ABCDEFGHIJKLMNOPQRSTUVWXYZw"
const BODY_FIELDS := "IKLMmNPQRrsTUVWw"
## The words that may follow a key in K: (its mode), and the clefs K: and V: may name.
const KEY_WORDS := ["maj", "major", "min", "minor", "m", "dor", "dorian", "mix", "mixolydian", "lyd", "lydian",
	"phr", "phrygian", "loc", "locrian", "aeo", "aeolian", "ion", "ionian", "exp"]
const CLEF_WORDS := ["treble", "bass", "alto", "tenor", "perc", "none"]
## The characters of ABC's music: a word with any other is a message round the tune.
const MUSIC_CHARS := "ABCDEFGabcdefgzxZXyTHLMOPSuv^_=,'/0123456789|:[]()<>-~.!+\"{}&\\$`"
## The step lengths a read tune may take (whole notes), the editor's eighth first.
const STEP_KINDS := [0.125, 0.0625, 0.25]
const EPS := 0.001


# --- Writing ---------------------------------------------------------------------

## Melody `m` (as Melody.clean keeps it) as ABC, named `title`.
static func write(m: Dictionary, title: String) -> String:
	var head := PackedStringArray(["X:1"])
	if title != "":
		head.append("T:" + title.replace("%", "\\%"))
	head.append_array(["M:4/4", "L:1/8", "Q:1/4=" + str(roundi(30.0 / float(m.beat)))])
	var any := false
	for t: String in m.tracks:
		any = any or not (m.tracks[t] as Array).is_empty()
	var body := PackedStringArray()
	var steps := int(m.steps)
	for t: String in Melody.TRACKS:
		var voices := voices_of(m.tracks.get(t, []))
		if voices.is_empty() and t == "main" and not any:
			voices = [[]]
		for i in voices.size():
			var id := t + (str(i + 1) if i > 0 else "")
			head.append("V:" + id + (" clef=perc" if t == "drum" else ""))
			var lines := _body(voices[i], steps)
			lines[0] = "[V:" + id + "] " + lines[0]
			body.append_array(lines)
	head.append("K:C")
	head.append_array(body)
	return "\n".join(head)


## The notes of a track in voices, each a list of chords [step, rows, length] one after
## another; notes of the same step and length are one chord.
static func voices_of(notes: Array) -> Array:
	var chords := {}
	for n: Array in notes:
		var k := Vector2i(int(n[0]), int(n[2]))
		if not chords.has(k):
			chords[k] = []
		chords[k].append(int(n[1]))
	var order: Array = chords.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or a.x == b.x and a.y > b.y)
	var ends: Array[int] = []
	var voices: Array = []
	for k: Vector2i in order:
		var rows: Array = chords[k]
		rows.sort()
		var v := 0
		while v < ends.size() and ends[v] > k.x:
			v += 1
		if v == ends.size():
			ends.append(0)
			voices.append([])
		voices[v].append([k.x, rows, k.y])
		ends[v] = k.x + k.y
	return voices


## A voice's chords as lines of bars, rests between them, a note over a bar line tied.
static func _body(chords: Array, steps: int) -> PackedStringArray:
	var parts := []
	var at := 0
	for c: Array in chords:
		if c[0] > at:
			parts.append([at, c[0] - at, []])
		parts.append([c[0], c[2], c[1]])
		at = c[0] + c[2]
	if at < steps:
		parts.append([at, steps - at, []])
	var lines := PackedStringArray()
	var line := PackedStringArray()
	var bars := 0
	for p: Array in parts:
		var s: int = p[0]
		var left: int = p[1]
		while left > 0:
			var take := mini(left, BAR - s % BAR)
			line.append(_token(p[2], take) + ("-" if left > take and not p[2].is_empty() else ""))
			s += take
			left -= take
			if s % BAR == 0 and s < steps:
				line.append("|")
				bars += 1
				if bars % BARS_A_LINE == 0:
					lines.append(" ".join(line))
					line = PackedStringArray()
	line.append("|]")
	lines.append(" ".join(line))
	return lines


## A rest (no rows), a note or a chord `length` steps long.
static func _token(rows: Array, length: int) -> String:
	var tail := str(length) if length != 1 else ""
	if rows.is_empty():
		return "z" + tail
	if rows.size() == 1:
		return name_of(rows[0]) + tail
	var names := ""
	for r: int in rows:
		names += name_of(r)
	return "[" + names + "]" + tail


## The ABC name of a white key's row (0: C4 "C", 7: C5 "c", -7: C3 "C,").
static func name_of(row: int) -> String:
	var octave := 4 + floori(row / 7.0)
	var letter := LETTERS[posmod(row, 7)]
	if octave >= 5:
		return letter.to_lower() + "'".repeat(octave - 5)
	return letter + ",".repeat(4 - octave)


# --- Reading ---------------------------------------------------------------------

## The melody in ABC text `text` and what did not fit: {"melody": the melody as Melody.clean
## keeps it, or null when the text holds no note; "moved": semitones it was moved by; "dropped":
## notes left out (black, out of range or doubled); "cut": the steps it was cut to (0: none);
## "rounded": whether starts or lengths were rounded to the steps}.
static func read(text: String) -> Dictionary:
	# A message round the tune: its words before X: are not the tune's.
	var from := text.find("X:")
	var body := text.substr(maxi(from, 0)).replace("\r\n", "\n").replace("\r", "\n")
	var flat := not body.contains("\n")
	var tune := _parse(_lines(body, flat), flat)
	var out := {"melody": null, "moved": 0, "dropped": 0, "cut": 0, "rounded": false}
	var notes: Array = []
	# The tune ends where its last note or rest does.
	var end := 0.0
	for v: Dictionary in tune.voices.values():
		for e: Array in v.events:
			end = maxf(end, float(e[0]) + float(e[1]))
			if e[2] != null:
				notes.append([e[0], e[1], e[2], v.track])
	if notes.is_empty():
		return out
	var step := _step_of(notes, end, tune.tempo)
	var beat := 60.0 / float(tune.tempo[1]) * step / float(tune.tempo[0])
	var steps := maxi(1, ceili(end / step - EPS))
	if steps > Melody.MOST_STEPS:
		out.cut = Melody.MOST_STEPS
		steps = Melody.MOST_STEPS
	var kept: Array = notes.filter(func(n: Array) -> bool: return roundi(float(n[0]) / step) < steps)
	var shift := _shift_of(kept)
	out.moved = shift
	var tracks := {"main": []}
	var placed := 0
	for n: Array in kept:
		var start := roundi(float(n[0]) / step)
		var length := maxi(1, roundi(float(n[1]) / step))
		if absf(float(n[0]) / step - start) > EPS or absf(float(n[1]) / step - length) > EPS:
			out.rounded = true
		var semi: int = int(n[2]) + (0 if n[3] == "drum" else shift)
		if n[3] == "drum" and not posmod(semi, 12) in SEMIS:
			semi -= 1
		var row: Variant = _row_of(semi)
		if row == null:
			out.dropped += 1
			continue
		if not tracks.has(n[3]):
			tracks[n[3]] = []
		tracks[n[3]].append([start, row, mini(length, steps - start)])
		placed += 1
	var m: Dictionary = Melody.clean({"title": tune.title, "beat": beat, "steps": steps, "tracks": tracks})
	var count := 0
	for t: String in m.tracks:
		count += (m.tracks[t] as Array).size()
	out.dropped += placed - count
	if count > 0:
		out.melody = m
	return out


## The row of semitone `semi` (0: C4) when it is a white key in C3..C7, else null.
static func _row_of(semi: int) -> Variant:
	if semi < Melody.LOWEST_SEMI or semi > Melody.HIGHEST_SEMI:
		return null
	var at := SEMIS.find(posmod(semi, 12))
	if at < 0:
		return null
	return 7 * floori(semi / 12.0) + at


## The semitones to move the tune's notes (not the drum's) by: the fewest black, then the
## fewest out of C3..C7, then the least move; octaves only where they bring notes in range.
static func _shift_of(notes: Array) -> int:
	var best := 0
	var best_score := Vector3i(1 << 30, 1 << 30, 1 << 30)
	for octave in [0, -12, 12, -24, 24]:
		for t in range(-5, 7):
			var black := 0
			var outside := 0
			for n: Array in notes:
				if n[3] == "drum":
					continue
				var s: int = n[2] + t + octave
				if not posmod(s, 12) in SEMIS:
					black += 1
				elif s < Melody.LOWEST_SEMI or s > Melody.HIGHEST_SEMI:
					outside += 1
			var score := Vector3i(black + outside, absi(octave), absi(t))
			if score < best_score:
				best_score = score
				best = t + octave
	return best


## The step's length (whole notes) for the tune's notes: of the steps at a pace the editor
## keeps, the one the fewest notes start or end between or are cut off at Melody.MOST_STEPS
## by, the editor's eighth first.
static func _step_of(notes: Array, end: float, tempo: Array) -> float:
	var best := 0.125
	var best_score := Vector2i(1 << 30, 1 << 30)
	for k in STEP_KINDS.size():
		var step: float = STEP_KINDS[k]
		var beat := 60.0 / float(tempo[1]) * step / float(tempo[0])
		if beat < Melody.FASTEST - EPS or beat > Melody.SLOWEST + EPS:
			continue
		var off := 0
		for n: Array in notes:
			if float(n[0]) / step > Melody.MOST_STEPS - 0.5 or not _on(float(n[0]), step) or not _on(float(n[1]), step):
				off += 1
		var score := Vector2i(off, k)
		if score < best_score:
			best_score = score
			best = step
	return best


static func _on(x: float, step: float) -> bool:
	var k := x / step
	return absf(k - round(k)) < EPS


## The text's lines, comments taken out ("%" to the line's end, "\%" a percent sign; a line of a
## comment alone left out, an empty line kept: it ends the tune); a text of one line (`flat`: its
## line ends lost) cut before each field it runs into.
static func _lines(text: String, flat: bool) -> PackedStringArray:
	text = text.replace("\t", " ").replace(" ", " ")
	if flat:
		var fields := RegEx.new()
		fields.compile("(?<!\\[)(?=[XTMLQKV]:)|(?<![\\[A-Za-z])(?=w:)")
		text = fields.sub(text, "\n", true)
	var comment := RegEx.new()
	comment.compile("(?<!\\\\)%.*$")
	var out := PackedStringArray()
	for line in text.split("\n"):
		var kept := comment.sub(line, "").replace("\\%", "%").strip_edges()
		if kept != "" or line.strip_edges() == "":
			out.append(kept)
	return out


## The first tune of `lines` (`flat`: their line ends were lost): its title, its pace [note
## length, count a minute] and its voices (id → {"track", "events": [start, length, semitone or
## null (a rest)] in whole notes}); an empty line after its music ends it.
static func _parse(lines: PackedStringArray, flat: bool) -> Dictionary:
	var tune := {"title": "", "tempo": [0.25, 120], "voices": {}, "unit": 0.0, "meter": 1.0, "key": {},
		"in": false, "body": false, "voice": null, "done": false}
	for line in lines:
		if line == "":
			if tune.body and _has_notes(tune):
				break
			continue
		var f := ""
		if line.length() >= 2 and line[1] == ":" and (line.length() < 3 or line[2] != "|"):
			f = line[0]
		if f != "" and ((BODY_FIELDS.contains(f) or f == "X") if tune.body else HEAD_FIELDS.contains(f)):
			var value := line.substr(2).strip_edges()
			# Lines run together: what follows a key or a voice's name is music.
			var music := ""
			if flat and (f == "K" or f == "V"):
				var parts := _field_part(f, value)
				value = parts[0]
				music = parts[1]
			_field(tune, f, value)
			if music.strip_edges() != "" and tune.body and not tune.done:
				_music(tune, music)
		elif tune.body:
			_music(tune, line)
		if tune.done:
			break
	return tune


## K: or V: `value` of a text whose line ends were lost, split into the field's own words and
## the music run on after them: a key with its mode and clef, a voice's name with its settings
## ("clef=perc", "name=\"…\""); the music begins at an inline field or a chord ("["), at a word
## that is none of these, or inside the first word where the key or a numbered voice ends.
static func _field_part(f: String, value: String) -> Array:
	var music := ""
	var cut := value.find("[")
	if cut >= 0:
		music = value.substr(cut)
		value = value.left(cut)
	var words := value.split(" ", false)
	if words.is_empty():
		return ["", music]
	var first := words[0]
	var head := _key_length(first) if f == "K" else _id_length(first)
	if head < first.length():
		words[0] = first.substr(head)
		return [first.left(head), " ".join(words) + " " + music]
	var n := 1
	var quoted := false
	while n < words.size():
		var w := words[n]
		var own := w.length()
		if quoted or w.contains("=\""):
			var close := w.find("\"", 0 if quoted else w.find("=\"") + 2)
			quoted = close < 0
			own = w.length() if quoted else close + 1
		elif w.contains("="):
			var at := w.find("=") + 1
			var clef := _clef_length(w.substr(at)) if w.to_lower().begins_with("clef=") else 0
			own = at + clef if clef > 0 else w.length()
		elif not (f == "K" and w.to_lower() in KEY_WORDS):
			own = _clef_length(w)
			if own == 0:
				break
		if own < w.length():
			words[n] = w.substr(own)
			return [" ".join(words.slice(0, n)) + " " + w.left(own), " ".join(words.slice(n)) + " " + music]
		n += 1
	return [" ".join(words.slice(0, n)), " ".join(words.slice(n)) + " " + music]


## How much of word `w` is a key: its tonic, sharp or flat and mode ("Gm", "F#dor", "none").
static func _key_length(w: String) -> int:
	if w.to_lower().begins_with("none"):
		return 4
	if w.begins_with("HP") or w.begins_with("Hp"):
		return 2
	if w == "" or not LETTERS.contains(w.left(1)):
		return w.length()
	var n := 2 if w.substr(1, 1) == "#" or w.substr(1, 1) == "b" else 1
	var mode := 0
	for word: String in KEY_WORDS:
		if w.substr(n).to_lower().begins_with(word):
			mode = maxi(mode, word.length())
	return n + mode


## How much of word `w` names a voice: a numbered voice's digits when music runs on after them,
## else all of it.
static func _id_length(w: String) -> int:
	var n := 0
	while n < w.length() and "0123456789".contains(w[n]):
		n += 1
	if n > 0 and n < w.length() and (LETTERS.contains(w[n].to_upper()) or "^_=zxZ|:(".contains(w[n])):
		return n
	return w.length()


## How much of word `w` names a clef ("bass", "treble-8"), 0 when none.
static func _clef_length(w: String) -> int:
	for c: String in CLEF_WORDS:
		if w.to_lower().begins_with(c):
			var n := c.length()
			while n < w.length() and "+-0123456789".contains(w[n]):
				n += 1
			return n
	return 0


## Field `f` with `value`, in the head or the music (an inline one too).
static func _field(tune: Dictionary, f: String, value: String) -> void:
	match f:
		"X":
			if tune.in and _has_notes(tune):
				tune.done = true
			tune.in = true
		"T":
			tune.in = true
			if tune.title == "":
				tune.title = " ".join(value.split(" ", false))
		"M":
			tune.in = true
			var parts := value.split("/")
			if value.begins_with("C|"):
				tune.meter = 1.0
			elif parts.size() == 2 and parts[0].strip_edges().is_valid_int() and parts[1].strip_edges().is_valid_int():
				tune.meter = float(parts[0].to_int()) / maxf(1.0, float(parts[1].to_int()))
		"L":
			tune.in = true
			var l := _fraction(value)
			if l > 0.0:
				tune.unit = l
		"Q":
			tune.in = true
			var re := RegEx.new()
			re.compile("(\\d+)\\s*/\\s*(\\d+)\\s*=\\s*(\\d+)")
			var found := re.search(value)
			if found != null and found.get_string(1).to_int() > 0:
				tune.tempo = [float(found.get_string(1).to_int()) / maxf(1.0, float(found.get_string(2).to_int())),
					maxi(1, found.get_string(3).to_int())]
			else:
				var word := value.get_slice(" ", 0)
				if word.is_valid_int() and word.to_int() > 0:
					tune.tempo = [_unit(tune), word.to_int()]
		"K":
			tune.in = true
			tune.key = _key(value)
			if tune.unit <= 0.0:
				tune.unit = _unit(tune)
			tune.body = true
		"V":
			tune.in = true
			var id := value.get_slice(" ", 0)
			if id == "":
				return
			if not tune.voices.has(id):
				tune.voices[id] = _voice(id, value)
			elif value.contains("perc"):
				tune.voices[id].track = "drum"
			# Named in the head, a voice is only described; in the music it is chosen.
			if tune.body:
				tune.voice = id


static func _has_notes(tune: Dictionary) -> bool:
	for v: Dictionary in tune.voices.values():
		if not v.events.is_empty():
			return true
	return false


## The unit note length when L: is not given: by the meter, as the standard has it.
static func _unit(tune: Dictionary) -> float:
	return tune.unit if tune.unit > 0.0 else (0.0625 if tune.meter < 0.75 else 0.125)


## A new voice `id` (its V: field `value`): the track it goes to and where it is.
static func _voice(id: String, value: String) -> Dictionary:
	var low := id.to_lower()
	var track := "main"
	for t: String in Melody.TRACKS:
		if low.begins_with(t):
			track = t
	if value.contains("perc"):
		track = "drum"
	return {"track": track, "events": [], "at": 0.0, "bar": {}, "from": [0, 0.0], "ending": [-1, 0.0],
		"tuplet": [0, 1.0], "broken": 0.0, "last": [], "ties": {}}


## The key signature of K: `value`: letter → semitones (+1 sharp, -1 flat).
static func _key(value: String) -> Dictionary:
	var out := {}
	var v := value.strip_edges()
	if v == "" or v.to_lower().begins_with("none") or v.begins_with("H"):
		return out
	var tonic := v.left(1).to_upper()
	if not tonic in LETTERS:
		return out
	var rest := v.substr(1)
	if rest.begins_with("#") or rest.begins_with("b"):
		tonic += rest.left(1)
		rest = rest.substr(1)
	var mode := rest.strip_edges().to_lower().left(3)
	if mode.begins_with("m") and not mode.begins_with("mix") and not mode.begins_with("maj"):
		mode = "m"
	var count: int = MAJOR.get(tonic, 0) + int(MODES.get(mode, 0))
	if count > 7:
		count -= 12
	elif count < -7:
		count += 12
	for i in absi(count):
		out[(SHARPS if count > 0 else FLATS)[i]] = 1 if count > 0 else -1
	return out


## A fraction "1/8", "3/16", "1" as a number (0 when it is none).
static func _fraction(s: String) -> float:
	var parts := s.strip_edges().split("/")
	if parts.size() == 1:
		return float(parts[0].to_int()) if parts[0].is_valid_int() else 0.0
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int() and parts[1].to_int() > 0:
		return float(parts[0].to_int()) / float(parts[1].to_int())
	return 0.0


## A line of the tune's music, in the voice it is in (the first named when none is chosen); a
## word that is not music (a message after the tune) ends the tune there.
static func _music(tune: Dictionary, line: String) -> void:
	if tune.voice == null:
		if tune.voices.is_empty():
			tune.voices["1"] = _voice("1", "")
		tune.voice = tune.voices.keys()[0]
	if not _music_word(line, 0):
		tune.done = _has_notes(tune)
		return
	var i := 0
	var n := line.length()
	while i < n:
		var v: Dictionary = tune.voices[tune.voice]
		var c := line[i]
		if c == "\"":
			var close := line.find("\"", i + 1)
			i = n if close < 0 else close + 1
		elif c == "!" or c == "+":
			var close := line.find(c, i + 1)
			i = n if close < 0 else close + 1
		elif c == "{":
			var close := line.find("}", i + 1)
			i = n if close < 0 else close + 1
		elif c == "[" and i + 2 < n and line[i + 2] == ":" and line[i + 1] in "KLMQV":
			var close := line.find("]", i)
			var inner := line.substr(i + 3, (n if close < 0 else close) - i - 3)
			_field(tune, line[i + 1], inner.strip_edges())
			i = n if close < 0 else close + 1
		elif c == "[" and i + 1 < n and line[i + 1].is_valid_int():
			_ending(v, line[i + 1].to_int())
			i += 2
		elif c == "[" and i + 1 < n and line[i + 1] == "|":
			_bar(v, "|")
			i += 2
		elif c == "[":
			var close := line.find("]", i)
			if close < 0:
				return
			var inner := _notes(line.substr(i + 1, close - i - 1), v, tune)
			i = close + 1
			var len_at := _length(line, i, tune)
			i = len_at[0]
			_place(v, inner[0], float(len_at[1]) * float(inner[1]))
			i = _tie(v, line, i)
		elif c == "|" or c == ":":
			var j := i
			while j < n and line[j] in "|:]":
				j += 1
			var mark := line.substr(i, j - i)
			if j < n and line[j].is_valid_int() and mark.ends_with("|"):
				_bar(v, mark)
				_ending(v, line[j].to_int())
				i = j + 1
			else:
				_bar(v, mark)
				i = j
				if mark.ends_with("]") and not _music_word(line, i):
					tune.done = true
					return
		elif c == "(" and i + 1 < n and line[i + 1].is_valid_int():
			# "(p:q:r": p notes in the time of q, for the next r notes.
			var j := i + 1
			while j < n and line[j] in ":0123456789":
				j += 1
			var nums := line.substr(i + 1, j - i - 1).split(":")
			var p := nums[0].to_int()
			var q := nums[1].to_int() if nums.size() > 1 and nums[1] != "" else (3 if p in [2, 4, 8] else 2)
			var r := nums[2].to_int() if nums.size() > 2 and nums[2] != "" else p
			if p >= 2 and q >= 1:
				v.tuplet = [maxi(1, r), float(q) / float(p)]
			i = j
		elif c == ">" or c == "<":
			var k := 0
			while i < n and line[i] == c:
				k += 1
				i += 1
			_broken(v, c, k)
		elif c in "^_=" or c.to_upper() in LETTERS and c != "" or c == "z" or c == "x":
			var heads := []
			var at := _one(line, i, v, tune, heads)
			var len_at := _length(line, at, tune)
			i = len_at[0]
			_place(v, heads, len_at[1])
			i = _tie(v, line, i)
		elif c == "Z":
			i += 1
			var count := ""
			while i < n and line[i].is_valid_int():
				count += line[i]
				i += 1
			_place(v, [null], float(tune.meter) * maxi(1, count.to_int() if count != "" else 1))
		else:
			i += 1


## Whether the word at `i` of `s` (after spaces) is music, or there is none: it begins with what
## ABC keeps words in (a field or chord in brackets, a quote, a decoration) or has only ABC's
## characters.
static func _music_word(s: String, i: int) -> bool:
	while i < s.length() and s[i] == " ":
		i += 1
	if i >= s.length() or "[\"!+{".contains(s[i]):
		return true
	while i < s.length() and s[i] != " ":
		if not MUSIC_CHARS.contains(s[i]):
			return false
		i += 1
	return true


## The notes of a chord's inside `s` and the length its first note gives (in units, the
## chord's own after it multiplies it): [heads, units].
static func _notes(s: String, v: Dictionary, tune: Dictionary) -> Array:
	var heads := []
	var units := -1.0
	var i := 0
	while i < s.length():
		if s[i] in "^_=" or s[i].to_upper() in LETTERS and s[i] != "":
			i = _one(s, i, v, tune, heads)
			var len_at := _length(s, i, tune)
			if units < 0.0:
				units = float(len_at[1]) / _unit(tune)
			i = len_at[0]
		else:
			i += 1
	return [heads, maxf(units, 0.0) if units >= 0.0 else 1.0]


## Reads the note or rest at `i` of `s` into `heads` (its semitone, null a rest); where it ends.
static func _one(s: String, i: int, v: Dictionary, tune: Dictionary, heads: Array) -> int:
	var acc := 0
	var given := false
	while i < s.length() and s[i] in "^_=":
		given = true
		acc += 1 if s[i] == "^" else (-1 if s[i] == "_" else 0)
		i += 1
	if i >= s.length():
		return i
	var c := s[i]
	i += 1
	if c == "z" or c == "x":
		heads.append(null)
		return i
	var at := LETTERS.find(c.to_upper())
	if at < 0:
		return i
	var octave := 0 if c == c.to_upper() else 12
	while i < s.length() and (s[i] == "," or s[i] == "'"):
		octave += -12 if s[i] == "," else 12
		i += 1
	var key := c + str(octave)
	if given:
		v.bar[key] = acc
	var shift: int = v.bar.get(key, tune.key.get(c.to_upper(), 0))
	heads.append(SEMIS[at] + octave + shift)
	return i


## The length written at `i` of `s` ("2", "/", "3/2", "//") times the unit: [where it ends, length].
static func _length(s: String, i: int, tune: Dictionary) -> Array:
	var num := ""
	while i < s.length() and s[i].is_valid_int():
		num += s[i]
		i += 1
	var top := float(num.to_int()) if num != "" else 1.0
	var bottom := 1.0
	while i < s.length() and s[i] == "/":
		i += 1
		var den := ""
		while i < s.length() and s[i].is_valid_int():
			den += s[i]
			i += 1
		bottom *= float(den.to_int()) if den != "" and den.to_int() > 0 else 2.0
	return [i, _unit(tune) * top / bottom]


## A note, chord or rest of `length` placed where voice `v` is: tied on to the same note held
## before, in a tuplet shortened, after a broken rhythm's mark changed.
static func _place(v: Dictionary, heads: Array, length: float) -> void:
	if heads.is_empty():
		return
	if v.tuplet[0] > 0:
		length *= v.tuplet[1]
		v.tuplet[0] -= 1
	if v.broken != 0.0:
		length *= v.broken
		v.broken = 0.0
	var placed := []
	var ties: Dictionary = v.ties
	v.ties = {}
	for h: Variant in heads:
		if h != null and ties.has(h):
			var e: Array = v.events[ties[h]]
			if absf(float(e[0]) + float(e[1]) - float(v.at)) < EPS:
				e[1] = float(e[1]) + length
				placed.append(ties[h])
				continue
		v.events.append([v.at, length, h])
		placed.append(v.events.size() - 1)
	v.last = placed
	v.at = float(v.at) + length


## A tie after the note or chord just placed: its notes go on into the next of the same pitch.
static func _tie(v: Dictionary, s: String, i: int) -> int:
	if i < s.length() and s[i] == "-":
		for k: int in v.last:
			var e: Array = v.events[k]
			if e[2] != null:
				v.ties[e[2]] = k
		return i + 1
	return i


## A broken rhythm ">" (the last longer, the next shorter) or "<", `k` marks deep.
static func _broken(v: Dictionary, c: String, k: int) -> void:
	if v.last.is_empty():
		return
	var cut := pow(0.5, k)
	var mine := 2.0 - cut if c == ">" else cut
	var start: float = v.events[v.last[0]][0]
	var length: float = v.events[v.last[0]][1]
	for e_at: int in v.last:
		v.events[e_at][1] = float(v.events[e_at][1]) * mine
	v.at = start + length * mine
	v.broken = cut if c == ">" else 2.0 - cut


## A bar line `mark` in voice `v`: the bar's own accidentals end; ":|" plays the part since
## the last "|:" (or the start) again, without its first ending; "|:" starts a part.
static func _bar(v: Dictionary, mark: String) -> void:
	v.bar = {}
	if mark.begins_with(":"):
		var from: Array = v.from
		var stop: int = v.events.size() if v.ending[0] < 0 else v.ending[0]
		var span: float = (float(v.at) if v.ending[0] < 0 else float(v.ending[1])) - float(from[1])
		var offset: float = float(v.at) - float(from[1])
		for k in range(int(from[0]), stop):
			var e: Array = v.events[k]
			v.events.append([float(e[0]) + offset, e[1], e[2]])
		v.at = float(v.at) + span
		v.ending = [-1, 0.0]
		v.from = [v.events.size(), v.at]
	if mark.ends_with(":"):
		v.from = [v.events.size(), v.at]
		v.ending = [-1, 0.0]


## Ending `which` begins: the first is left out when the part is played again, the second
## follows the repeat.
static func _ending(v: Dictionary, which: int) -> void:
	v.ending = [v.events.size(), v.at] if which == 1 else [-1, 0.0]
