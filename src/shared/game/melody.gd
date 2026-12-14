extends RefCounted
## A melody the players play on their instruments (decision 210, item 2): a name, a pace and
## the notes of its tracks. A note is [step, row, length]: the step it starts at, the row of
## the note grid (a white key counted from C4: 0 C4, 1 D4 … 7 C5 … 14 C6, -1 B3 …; from
## LOWEST_ROW to HIGHEST_ROW, the editor shows ROWS of them at once) and how many steps it
## holds. The track `main` is the tune; a track named after an instrument (`pipe`, `gusli`,
## `drum`) is that instrument's part when it plays along with someone who started the melody
## (Music.part). The player keeps up to MOST_MELODIES, the server checks every one it is sent
## (`clean`); a bundle's preset melodies are written as text (`parse`), "row:length" a note,
## "row+row:length" a chord, "-:length" a rest; a melody shared between players is the same
## text with its name and pace (`to_text`, `from_text`).

## The rows the editor shows at once: the white keys of two octaves and the top C.
const ROWS := 15
## The lowest and the highest row a note may have: C3 and C7.
const LOWEST_ROW := -7
const HIGHEST_ROW := 21
## The keys played live, in semitones above C4 (the black keys too): C3 to C7, an
## instrument may keep to fewer (its `note_lowest`, `note_highest`).
const LOWEST_SEMI := -12
const HIGHEST_SEMI := 36
## The semitones of the white keys above an octave's C.
const WHITE := [0, 2, 4, 5, 7, 9, 11]
## The most steps a melody is long, and the steps a page of the editor shows.
const MOST_STEPS := 128
const PAGE := 16
## The most melodies a player keeps (a bundle's presets given to a new character, the
## player's own added and deleted).
const MOST_MELODIES := 100
## The tracks a melody may have, the tune first.
const TRACKS := ["main", "pipe", "gusli", "drum"]
## The most notes a track holds, and the longest name.
const MOST_NOTES := 512
const MOST_TITLE := 24
## The longest name that is a translation key (a bundle's preset).
const MOST_KEY := 48
## The pace: seconds a step lasts, from the fastest to the slowest.
const FASTEST := 0.1
const SLOWEST := 0.6


## The semitones above C4 of the white key of row `row`.
static func semi_of(row: int) -> int:
	return 12 * floori(row / 7.0) + int(WHITE[posmod(row, 7)])


## Whether melody `m` is empty: no name and no note (an old save's unused slot).
static func blank_one(m: Dictionary) -> bool:
	if m.title != "":
		return false
	for t: String in m.tracks:
		if not m.tracks[t].is_empty():
			return false
	return true


## An empty melody `steps` long.
static func blank(steps := 32, beat := 0.25) -> Dictionary:
	return {"title": "", "beat": beat, "steps": steps, "tracks": {"main": []}}


## The notes written as text (see the head of this script).
static func parse(text: String) -> Array:
	var notes := []
	var step := 0
	for token in text.split(" ", false):
		var parts := token.split(":")
		if parts.size() != 2:
			continue
		var length := maxi(1, parts[1].to_int())
		if parts[0] != "-":
			for row in parts[0].split("+"):
				notes.append([step, clampi(row.to_int(), LOWEST_ROW, HIGHEST_ROW), length])
		step += length
	return notes


## How many steps the notes of `text` take.
static func length_of(text: String) -> int:
	var step := 0
	for token in text.split(" ", false):
		var parts := token.split(":")
		if parts.size() == 2:
			step += maxi(1, parts[1].to_int())
	return step


## Melody `m` as the server keeps it: only the known fields, every number in its bounds,
## notes inside the melody and not doubled; null when it is not a melody at all.
static func clean(m: Variant) -> Variant:
	if not m is Dictionary:
		return null
	var steps := clampi(int(m.get("steps", 0)) if m.get("steps") is int or m.get("steps") is float else 0, 1, MOST_STEPS)
	var beat_v: Variant = m.get("beat", 0.25)
	var beat := clampf(float(beat_v) if (beat_v is float or beat_v is int) else 0.25, FASTEST, SLOWEST)
	var title_v: Variant = m.get("title", "")
	var title: String = (title_v as String) if title_v is String else ""
	# A preset's name is its translation key (Music.presets), kept whole; a typed one is cut.
	if not (title.length() <= MOST_KEY and title.begins_with("[") and title.ends_with("]") and title.count("[") == 1):
		title = title.left(MOST_TITLE)
	var tracks := {}
	var given: Variant = m.get("tracks", {})
	if given is Dictionary:
		for t in TRACKS:
			var notes: Variant = given.get(t)
			if not notes is Array:
				continue
			var kept := []
			var seen := {}
			for i in mini((notes as Array).size(), MOST_NOTES * 4):
				var n: Variant = notes[i]
				if kept.size() >= MOST_NOTES:
					break
				if not n is Array or n.size() != 3:
					continue
				if not (n[0] is int or n[0] is float) or not (n[1] is int or n[1] is float) or not (n[2] is int or n[2] is float):
					continue
				var step := int(n[0])
				var row := int(n[1])
				if step < 0 or step >= steps or row < LOWEST_ROW or row > HIGHEST_ROW:
					continue
				var key := step * 64 + row - LOWEST_ROW
				if seen.has(key):
					continue
				seen[key] = true
				kept.append([step, row, clampi(int(n[2]), 1, steps - step)])
			if not kept.is_empty() or t == "main":
				tracks[t] = kept
	if not tracks.has("main"):
		tracks["main"] = []
	return {"title": title, "beat": beat, "steps": steps, "tracks": tracks}


## The note of `track` that sounds at `step` in `row` (started there or held from before),
## or an empty array.
static func note_at(m: Dictionary, track: String, step: int, row: int) -> Array:
	for n: Array in m.tracks.get(track, []):
		if n[1] == row and n[0] <= step and step < n[0] + n[2]:
			return n
	return []


## The seconds melody `m` lasts.
static func seconds(m: Dictionary) -> float:
	return float(m.steps) * float(m.beat)


## The pitch at which a note of `row` plays a sample recorded at C4 (`octave` up or down).
static func pitch(row: int, octave := 0) -> float:
	return pow(2.0, float(semi_of(clampi(row, LOWEST_ROW, HIGHEST_ROW))) / 12.0 + octave)


# --- A melody as text (shared between players) -----------------------------------

## The words of the text: its name, its pace (seconds a step, as a bundle's melody has it),
## its length in steps, then a line for each voice of each track.
const TEXT_KEYS := ["title", "beat", "steps"]


## Melody `m` as text a player copies or shares: `head` the first line (what it is, in the
## player's words), `title` its name in words (a preset's key translated); each track a line
## of `parse`'s notes, a track whose notes overlap in more lines (`voices`).
static func to_text(m: Dictionary, title: String, head := "") -> String:
	var lines := PackedStringArray()
	if head != "":
		lines.append(head)
	lines.append("title: " + title)
	lines.append("beat: " + str(snappedf(float(m.beat), 0.001)))
	lines.append("steps: " + str(int(m.steps)))
	for t: String in TRACKS:
		for line: String in voices(m.tracks.get(t, [])):
			lines.append(t + ": " + line)
	return "\n".join(lines)


## The notes of a track as `parse`'s lines, each a voice whose notes follow one another
## (rests between them); notes of the same step and length go as one chord.
static func voices(notes: Array) -> PackedStringArray:
	var chords := {}
	for n: Array in notes:
		var k := Vector2i(int(n[0]), int(n[2]))
		if not chords.has(k):
			chords[k] = []
		chords[k].append(int(n[1]))
	var order: Array = chords.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or a.x == b.x and a.y > b.y)
	var ends: Array[int] = []
	var lines: Array[PackedStringArray] = []
	for k: Vector2i in order:
		var rows: Array = chords[k]
		rows.sort()
		var v := 0
		while v < ends.size() and ends[v] > k.x:
			v += 1
		if v == ends.size():
			ends.append(0)
			lines.append(PackedStringArray())
		if k.x > ends[v]:
			lines[v].append("-:" + str(k.x - ends[v]))
		lines[v].append("+".join(PackedStringArray(rows.map(func(r: int) -> String: return str(r)))) + ":" + str(k.y))
		ends[v] = k.x + k.y
	var out := PackedStringArray()
	for line in lines:
		out.append(" ".join(line))
	return out


## The melody written in `text` (to_text's, found anywhere in it: a message round it, its
## lines run together), as `clean` keeps it; null when it holds no note.
static func from_text(text: String) -> Variant:
	var re := RegEx.new()
	re.compile("(?i)(" + "|".join(TEXT_KEYS + TRACKS) + "):")
	var found := re.search_all(text)
	var m := {"title": "", "beat": 0.25, "steps": 0, "tracks": {}}
	var any := false
	var longest := 1
	for i in found.size():
		var key := found[i].get_string(1).to_lower()
		var end := found[i + 1].get_start() if i + 1 < found.size() else text.length()
		var value := text.substr(found[i].get_end(), end - found[i].get_end()).strip_edges()
		match key:
			"title":
				m.title = " ".join(value.split(" ", false))
			"beat":
				var word := value.get_slice(" ", 0)
				if word.is_valid_float():
					m.beat = word.to_float()
			"steps":
				var word := value.get_slice(" ", 0)
				if word.is_valid_int():
					m.steps = word.to_int()
			_:
				var line := PackedStringArray()
				for token in value.replace("\t", " ").split(" ", false):
					if _note_token(token):
						line.append(token)
				if line.is_empty():
					continue
				var notes: Array = m.tracks.get(key, [])
				notes.append_array(parse(" ".join(line)))
				m.tracks[key] = notes
				longest = maxi(longest, length_of(" ".join(line)))
				any = true
	if not any:
		return null
	if int(m.steps) <= 0:
		m.steps = longest
	return clean(m)


## Whether `token` is one of `parse`'s: "row:length", "row+row:length" or "-:length".
static func _note_token(token: String) -> bool:
	var parts := token.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int() or parts[1].to_int() < 1:
		return false
	if parts[0] == "-":
		return true
	for row in parts[0].split("+"):
		if not row.is_valid_int():
			return false
	return true
