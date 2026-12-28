extends RefCounted
## A tune the sea brings in a message bottle (decision 213 thread «notes in bottles»): a
## melody of the music window (Melody) composed anew from a number, so that the server and
## every client make the same tune from the number a sheet of notes keeps as its slot's
## text (`compose`). It is written the way the game's own music is (music_score.gd, taught
## by the video scores in #1493), with a motif of its own: a random key, mode (major,
## minor, dorian, the two pentatonics), meter (4/4, a 3/4 waltz, a rocking 6/8) and pace;
## phrases of two bars take turns, the motif (a little changed when it comes back) and an
## answer made up from the scale, the last one ends on the key's note. The tracks are the
## melody's: `main` the tune, `gusli` a bass note and the chord on each bar (strummed on the
## meter's beats or broken into a run), `pipe` held tones of the chord and now and then a
## second voice a third below, `drum` the meter's beat with a roll into a phrase (not every
## tune has a drum). Who plays along with the tune's player plays their instrument's track
## (Music.part). Nothing here reads content: the same number gives the same tune whatever
## mods are on (a change of this script changes the tunes of the sheets already found).

const Melody := preload("res://src/shared/game/people/melody.gd")

## Bars a phrase, phrases a tune.
const BARS := 2
const PHRASES := {"4/4": [4, 6], "3/4": [6, 8], "6/8": [6, 8]}
## The meters: steps a beat and beats a bar (a step an eighth: 6/8's beats are steps), the
## lengths a made-up note takes (steps), where a chord is strummed ([step, whole chord or
## only its upper notes]) and the drum's bar ([step, low or high, loud level]).
const METERS := {
	"4/4": {"beats": 4, "beat": 2, "lengths": [1, 2, 2, 2, 4],
		"strum": [[0, true], [2, false], [4, true], [6, false]],
		"drum": [[0, true, 5], [2, false, 4], [4, true, 5], [6, false, 4]]},
	"3/4": {"beats": 3, "beat": 2, "lengths": [1, 2, 2, 4],
		"strum": [[0, true], [2, false], [4, false]],
		"drum": [[0, true, 5], [2, false, 3], [4, false, 3]]},
	"6/8": {"beats": 6, "beat": 1, "lengths": [1, 1, 2, 2, 3],
		"strum": [[0, true], [3, true]],
		"drum": [[0, true, 5], [2, false, 3], [3, true, 4], [5, false, 3]]},
}
## The modes, semitones over the key, and how often each is picked.
const MODES := {
	"major": [0, 2, 4, 5, 7, 9, 11],
	"minor": [0, 2, 3, 5, 7, 8, 10],
	"dorian": [0, 2, 3, 5, 7, 9, 10],
	"pentatonic": [0, 2, 4, 7, 9],
	"minor_pentatonic": [0, 3, 5, 7, 10],
}
const MODE_SHARES := {"major": 3, "minor": 2, "dorian": 1, "pentatonic": 3, "minor_pentatonic": 1}
const METER_SHARES := {"4/4": 4, "3/4": 2, "6/8": 2}
## The keys: semitones of the key's note over C4.
const KEYS := [-3, -2, 0, 2, 3, 5]
## The chords of a tune, scale degrees of their roots a bar each (picked one for a tune).
const PROGRESSIONS := [[0, 5, 3, 4], [0, 3, 4, 0], [0, 5, 1, 4], [0, 4, 5, 3], [0, 3, 0, 4], [5, 3, 0, 4]]
## Seconds a step lasts: an eighth of a quarter of 0.5..0.66 s, the game's music's pace.
const PACE := [0.25, 0.33]
## The chance a made-up note is a rest, a tune has a drum, a phrase is strummed (else broken
## into a run), and a phrase has the pipe's second voice.
const RESTS := 0.12
const DRUM := 0.55
const STRUM := 0.55
const SECOND := 0.35
## How loud each track's notes are (Melody.LOUD's levels).
const LOUD_MAIN := 5
const LOUD_GUSLI := 4
const LOUD_PIPE := 3


## The tune of number `number`, titled `title`: a melody as Melody.clean keeps it.
static func compose(number: int, title := "") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var meter_name: String = _pick(METER_SHARES, rng)
	var meter: Dictionary = METERS[meter_name]
	var scale: Array = MODES[_pick(MODE_SHARES, rng)]
	var degrees := scale.size()
	var key: int = KEYS[rng.randi() % KEYS.size()]
	var pace := snappedf(rng.randf_range(PACE[0], PACE[1]), 0.01)
	var bar_steps: int = meter.beats * meter.beat
	var phrase_steps := BARS * bar_steps
	var phrases := rng.randi_range(PHRASES[meter_name][0], PHRASES[meter_name][1])
	var chords: Array = PROGRESSIONS[rng.randi() % PROGRESSIONS.size()]
	var drums := rng.randf() < DRUM
	var motif := _phrase(degrees, phrase_steps, meter, rng)
	var tracks := {"main": [], "gusli": [], "pipe": [], "drum": []}
	for ph in phrases:
		var at := ph * phrase_steps
		var last := ph == phrases - 1
		var line: Array
		if ph % 2 == 0:
			line = motif.duplicate(true)
			if ph > 0:
				_vary(line, degrees, rng)
		else:
			line = _phrase(degrees, phrase_steps, meter, rng)
		if last:
			# The tune comes home: its last note the key's own, held to the end.
			var held := 0
			while line.size() > 1 and held + int(line[line.size() - 1][1]) < meter.beat * 2:
				held += int(line.pop_back()[1])
			held += int(line[line.size() - 1][1])
			line[line.size() - 1] = [0, held]
		var second := rng.randf() < SECOND
		var s := at
		for n: Array in line:
			if n[0] != null:
				var semis := key + _degree(scale, n[0])
				_note(tracks.main, s, semis, n[1], LOUD_MAIN + (1 if s == at and ph % 2 == 0 else 0))
				if second:
					_note(tracks.pipe, s, key + _degree(scale, n[0] - 2), n[1], LOUD_PIPE)
			s += int(n[1])
		var strum := rng.randf() < STRUM
		for bar in BARS:
			var b := at + bar * bar_steps
			var root_degree: int = chords[(ph * BARS + bar) % chords.size()]
			if last and bar == BARS - 1:
				root_degree = 0
			var chord := _triad(key + _degree(scale, root_degree), scale, key)
			var low := _low(chord[0])
			# The bass on the bar's first step, then the chord: strummed or broken.
			if strum:
				var hits: Array = meter.strum
				for i in hits.size():
					var hit: Array = hits[i]
					var until: int = hits[i + 1][0] if i + 1 < hits.size() else bar_steps
					var tones: Array = [low] + chord.slice(1) if hit[1] else chord.slice(1)
					for t: int in tones:
						_note(tracks.gusli, b + hit[0], t, until - hit[0], LOUD_GUSLI)
					if last and bar == BARS - 1:
						break
			else:
				var run: Array = [low, chord[1], chord[2], chord[1] + 12, chord[2], chord[1]]
				var count := 1 if last and bar == BARS - 1 else bar_steps
				for i in count:
					_note(tracks.gusli, b + i, run[i % run.size()], bar_steps - i if count == 1 else 1, LOUD_GUSLI - (0 if i == 0 else 1))
			if not second:
				_note(tracks.pipe, b, chord[1], bar_steps, LOUD_PIPE)
			if drums and (ph > 0 or last):
				for hit: Array in ([meter.drum[0]] if last and bar == BARS - 1 else meter.drum):
					tracks.drum.append(Melody.make(b + hit[0], 0 if hit[1] else 7, 1, 0, hit[2]))
				if bar == BARS - 1 and not last and rng.randf() < 0.35 and bar_steps > 4:
					tracks.drum.append(Melody.make(b + bar_steps - 1, 7, 1, 0, 3))
	var out := {"title": title, "beat": pace, "steps": phrases * phrase_steps, "tracks": {}}
	for t: String in tracks:
		if not tracks[t].is_empty():
			out.tracks[t] = tracks[t]
	return Melody.clean(out)


## A key of `shares` ({key: share}) picked by its share.
static func _pick(shares: Dictionary, rng: RandomNumberGenerator) -> Variant:
	var total := 0
	for k: Variant in shares:
		total += int(shares[k])
	var r := rng.randi() % total
	for k: Variant in shares:
		r -= int(shares[k])
		if r < 0:
			return k
	return shares.keys()[0]


## Adds to `notes` a note at `step` sounding `semis` over C4, `length` steps long: the white
## key's row with a sharp for a black key, an octave moved into the grid's rows.
static func _note(notes: Array, step: int, semis: int, length: int, loud: int) -> void:
	while semis < Melody.LOWEST_SEMI:
		semis += 12
	while semis > Melody.HIGHEST_SEMI - 1:
		semis -= 12
	var octave := floori(semis / 12.0)
	var within := posmod(semis, 12)
	var sign := 0
	if not within in Melody.WHITE:
		within -= 1
		sign = 1
	var row := 7 * octave + Melody.WHITE.find(within)
	notes.append(Melody.make(step, row, maxi(1, length), sign, clampi(loud, 1, Melody.LOUD.size() - 1)))


## Semitones of scale degree `degree` (past the scale's ends: in the octaves round it).
static func _degree(scale: Array, degree: int) -> int:
	var n := scale.size()
	return scale[posmod(degree, n)] + 12 * floori(float(degree) / n)


## The bass note under a chord on `root`: an octave down, kept within the grid (C3 up).
static func _low(root: int) -> int:
	var low := root - 12
	while low < Melody.LOWEST_SEMI:
		low += 12
	return low


## The chord on `root` in a tune in `key`: its third and fifth on the scale where it can (a
## pentatonic has no third on some degrees: a major or a minor third is taken then).
static func _triad(root: int, scale: Array, key: int) -> Array:
	var on := func(semis: int) -> bool: return posmod(semis - key, 12) in scale
	var third := root + 4
	if on.call(root + 3) and not on.call(root + 4):
		third = root + 3
	var fifth := root + 7
	if not on.call(root + 7) and on.call(root + 6):
		fifth = root + 6
	return [root, third, fifth]


## A phrase made up: [scale degree or null for a rest, steps] notes filling `steps`, of the
## meter's lengths, walking the scale by small steps (a leap now and then) from about its
## middle; the first note never a rest, a phrase never ends on a rest.
static func _phrase(degrees: int, steps: int, meter: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out := []
	var left := steps
	var d: int = [0, 2, degrees - 1, degrees][rng.randi() % 4]
	var lengths: Array = meter.lengths
	while left > 0:
		var length := mini(int(lengths[rng.randi() % lengths.size()]), left)
		if not out.is_empty() and left > length and rng.randf() < RESTS:
			out.append([null, length])
		else:
			var move := rng.randi_range(-2, 2)
			if rng.randf() < 0.15:
				move = [-4, -3, 3, 4][rng.randi() % 4]
			d = clampi(d + move, -1, degrees + 2)
			out.append([d, length])
		left -= length
	return out


## Changes a few notes of phrase `line` by a step of the scale.
static func _vary(line: Array, degrees: int, rng: RandomNumberGenerator) -> void:
	for n: Array in line:
		if n[0] != null and rng.randf() < 0.3:
			n[0] = clampi(n[0] + rng.randi_range(-1, 1), -1, degrees + 2)
