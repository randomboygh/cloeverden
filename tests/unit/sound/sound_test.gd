extends "res://tests/unit/test_case.gd"
## Sound and music on the client.

const SoundScript := preload("res://src/client/audio/sound.gd")
const Volumes := preload("res://src/client/common/volumes.gd")
const Music := preload("res://src/client/audio/music.gd")
const Score := preload("res://src/client/audio/music_score.gd")
const CaveEcho := preload("res://src/client/audio/cave_echo.gd")
const Steps := preload("res://src/client/audio/steps.gd")
const RoofMap := preload("res://src/client/world/roof_map.gd")
const Voices := preload("res://src/client/audio/voices.gd")


func run() -> void:
	_test_sound()
	_test_cry()
	_test_echo()
	_test_no_stutter()
	_test_underfoot()


## What the voices ask of the game's sound and its drawing of the animals (_test_cry): what was heard, who
## was seen crying, and for how long the last of them.
class Ears:
	const HEAR_RANGE := SoundScript.HEAR_RANGE
	const LASTS := 2.5
	var marks = null
	var heard := []
	var seen := []
	var seen_for := 0.0

	func play(id: String, _at: Vector3, volume: float, _pitch: float, _bus: String) -> Dictionary:
		heard.append([id, volume])
		return {"variant": 0, "pitch": 1.0, "from": 0.0}

	func far(id: String, at: Vector3, reach: float, bus: String) -> Dictionary:
		return play(id, at, 1.0 - at.length() / reach, 1.0, bus)

	func lasts(_id: String, _played: Dictionary) -> float:
		return LASTS

	func cry(a, lasts_for: float) -> void:
		seen.append(a)
		seen_for = lasts_for


## An animal as the voices see it.
class Beast:
	var kind := ""
	var state := "idle"
	var pos := Vector3.ZERO
	var moving := false
	var flying := false
	var gone := false
	var near := true

	func _init(k: String, at: Vector3) -> void:
		kind = k
		pos = at


## A rooster (`crows`) cries seldom by day, oftener as the day breaks, never at night, asleep or walking; far off too,
## quieter; each cry is seen (Creatures.cry) while its voice lasts. A hen calls as any bird, near only. A sheep's bleats are
## seen as well (frames of its cry: `call`), but it is no louder at daybreak, and a flock never bleats twice within BLEAT_GAP.
## A wolf howls at night, from far off too, on the screen only as it stands in peace, and is seen howling.
func _test_cry() -> void:
	const Clock := preload("res://src/shared/game/nature/clock.gd")
	var clock := Clock.new()
	var ears := Ears.new()
	var life := {"animals": []}
	var voices := Voices.new({"wildlife": life, "clock": clock, "player": {"position": Vector3.ZERO}, "sound": ears, "creatures": ears})
	voices.rng.seed = 7
	# What is heard of animals `list` in ten minutes at the hour `hour`.
	var listen := func(list: Array, hour: float) -> int:
		life.animals = list
		clock.time_of_day = hour
		ears.heard.clear()
		ears.seen.clear()
		for i in 6000:
			voices.update(0.1)
		return ears.heard.size()
	var rooster := Beast.new("animals:rooster", Vector3(5.0, 0.0, 0.0))
	var dawn := 0.0
	for i in 100:
		dawn = 0.2 + i * 0.002
		clock.time_of_day = dawn
		if clock.daylight() > 0.5:
			break
	var noon: int = listen.call([rooster], 0.5)
	_check(noon >= 1 and noon <= 8 and ears.seen.size() == noon and ears.seen[0] == rooster and ears.seen_for == Ears.LASTS,
		"by day a rooster cries now and then, and is seen crying as long as it is heard (%d times in ten minutes)" % noon)
	var morning: int = listen.call([rooster], dawn)
	_check(morning > noon * 2 and morning < 60, "as the day breaks it cries oftener (%d times)" % morning)
	var five := []
	for i in 5:
		five.append(Beast.new("animals:rooster", Vector3(5.0 + i, 0.0, 0.0)))
	var many: int = listen.call(five, 0.5)
	_check(many <= 600.0 / Voices.CRY_GAP + 1.0, "five of them by day are no louder than that (%d)" % many)
	rooster.pos.x = 50.0
	var far: int = listen.call([rooster], dawn)
	_check(far > 0 and ears.heard[0][1] < 0.6, "it is heard from far off, quieter")
	rooster.pos.x = 5.0
	rooster.state = "rest"
	_check(listen.call([rooster], dawn) == 0, "one asleep does not cry")
	rooster.state = "idle"
	_check(listen.call([rooster], 0.0) == 0, "nor one at night")
	rooster.moving = true
	_check(listen.call([rooster], dawn) == 0, "nor one on its way")
	var hen := Beast.new("animals:hen", Vector3(5.0, 0.0, 0.0))
	_check(listen.call([hen], 0.5) > 3 and ears.seen.is_empty(), "a hen clucks as any bird, with no picture of it")
	hen.pos.x = 50.0
	_check(listen.call([hen], 0.5) == 0, "and is not heard from far off")
	var sheep := Beast.new("animals:sheep", Vector3(5.0, 0.0, 0.0))
	var alone: int = listen.call([sheep], 0.5)
	_check(alone > 1 and alone < 15 and ears.seen.size() == alone, "a sheep bleats now and then, and is seen bleating (%d)" % alone)
	_check(listen.call([sheep], dawn) < 15, "at daybreak no more")
	var flock := []
	for i in 12:
		flock.append(Beast.new("animals:sheep", Vector3(5.0 + i * 0.5, 0.0, 0.0)))
	flock.append(Beast.new("animals:lamb", Vector3(4.0, 0.0, 0.0)))
	many = listen.call(flock, 0.5)
	var lambs: int = ears.heard.filter(func(h: Array) -> bool: return h[0] == "lamb").size()
	_check(many - lambs <= 600.0 / Voices.BLEAT_GAP + 1.0 and many - lambs > 10 and lambs > 0, "a flock is not much louder (%d, its lamb %d)" % [many, lambs])
	sheep.pos.x = 50.0
	_check(listen.call([sheep], 0.5) == 0, "it is not heard from far off either")
	var wolf := Beast.new("animals:wolf", Vector3(5.0, 0.0, 0.0))
	var night: int = listen.call([wolf], 0.0)
	_check(night >= 2 and night <= 15 and ears.seen.size() == night and ears.seen_for == Ears.LASTS and ears.heard[0][0] == "wolf_howl",
		"a wolf howls now and then at night, and is seen howling as long as it is heard (%d times in ten minutes)" % night)
	_check(listen.call([wolf], 0.5) == 0, "by day it is silent")
	wolf.state = "eat"
	_check(listen.call([wolf], 0.0) == 0, "nor does it howl over its meal")
	wolf.state = "wander"
	wolf.moving = true
	_check(listen.call([wolf], 0.0) == 0, "nor on its way, seen on the screen")
	wolf.near = false
	wolf.pos.x = 50.0
	_check(listen.call([wolf], 0.0) > 0 and ears.heard[0][1] < 0.6, "off the screen it is heard on its way too, from far off quieter")
	# A bull hit paws the ground and snorts, whoever has just mooed.
	var bull := Beast.new("animals:bull", Vector3(12.0, 0.0, 0.0))
	life.animals = [bull]
	clock.time_of_day = 0.5
	voices.update(0.1)
	ears.heard.clear()
	voices._gap = Voices.GAP
	bull.state = "warn"
	voices.update(0.01)
	_check(ears.heard.size() == 1 and str(ears.heard[0][0]).ends_with("bull_snort"), "a warning is heard though another voice has only just started: %s" % [ears.heard])
	# A flock on the wing (`aloft`) is heard before it is seen, by night too, the more birds the livelier; one that rests as any bird.
	var goose := Beast.new("animals:goose", Vector3(50.0, 0.0, 0.0))
	goose.state = "wedge"
	goose.moving = true
	goose.flying = true
	var one: int = listen.call([goose], 0.5)
	_check(one > 60 and one < 400 and ears.heard[0][0] == "goose" and ears.heard[0][1] < 0.5, "a goose on the wing calls every few seconds, heard from far off (%d in ten minutes)" % one)
	_check(listen.call([goose], 0.0) > 60, "by night too")
	var wedge := []
	for i in 7:
		var bird := Beast.new("animals:goose", Vector3(50.0 + i, 0.0, 0.0))
		bird.flying = true
		wedge.append(bird)
	var seven: int = listen.call(wedge, 0.5)
	_check(seven > one * 2 and seven <= 600.0 / Voices.GAP + 1.0, "seven of them are livelier, no two at once (%d)" % seven)
	goose.pos.x = Voices.FLOCK_REACH + 5.0
	_check(listen.call([goose], 0.5) == 0, "past its reach nothing is heard")
	goose.pos.x = 50.0
	goose.flying = false
	goose.state = "idle"
	goose.moving = false
	_check(listen.call([goose], 0.5) == 0, "nor of one come down so far off")


func _test_sound() -> void:
	for b: Array in Volumes.BUSES:
		var i := AudioServer.get_bus_index(b[0])
		_check(i >= 0 and AudioServer.get_bus_send(i) == b[1],
			"bus %s is in default_bus_layout.tres, sending to %s (buses added later are silent in the browser)" % b)
	var s := SoundScript.new(null)
	var missing := []
	for id in s.records:
		var list := s.streams(id)
		if list.is_empty() or s.records[id].loop and list[0].loop_mode != AudioStreamWAV.LOOP_FORWARD:
			missing.append(id)
	_check(missing.is_empty(), "every sound loads, the loops looping: %s" % [missing])
	for id in ["sounds:wind", "sounds:step_grass", "sounds:click", "animals:sparrow", "music:note_pluck", "animals:wolf_howl"]:
		_check(s.records.has(id), "sound %s is there" % id)
	_check(s.resolve("click") == "sounds:click" and s.resolve("sounds:click") == "sounds:click" and s.resolve("sparrow") == "animals:sparrow"
		and s.resolve("nothing") == "" and s.streams("nothing").is_empty(), "a sound is asked for by its bare name, from whichever mod gives it")
	for m in Mat.COUNT:
		var r: Dictionary = Mat.RECORDS[m]
		_check(m == Mat.AIR or r.step != "", "%s has a step sound" % r.id)
	# The main menu's buttons click before the world is built (Sound.build): on a PC the
	# sound is on from the start, and the release build crashed on a click from no voice.
	s.unlocked = true
	s.play("click")
	s.play("plants:chop", Vector3.ZERO)
	_check(s._ui_voices.size() == SoundScript.UI_VOICES and s._ui_voices[0].stream != null,
		"a button clicks before the world is built")
	var howl: float = s.streams("animals:wolf_howl")[0].get_length()
	_check(howl > 1.0 and is_equal_approx(s.lasts("animals:wolf_howl", {"variant": 0, "pitch": 0.5, "from": 1.0}), (howl - 1.0) * 2.0)
		and s.lasts("animals:wolf_howl", {}) == 0.0, "how long a sound just started lasts, by its pitch and where it began")
	s.unlocked = false
	s.play_later(0.5, "plants:chop", Vector3.ZERO)
	_check(s._later.is_empty(), "nothing waits to sound before the first tap")
	s.unlocked = true
	var at := Vector3(1.0, 0.0, 1.0)
	var cases := [
		[{"at": at, "time": 0.4, "stuff": Mat.LOG}, "chop", "plants:chop"],
		[{"at": at, "time": 0.4, "stuff": Mat.STONE}, "chop", "sounds:hit_stone"],
		[{"at": at, "time": 0.4, "stuff": Mat.GRASS}, "mow", "tools:mow"],
		[{"at": at, "time": 0.4, "stuff": Mat.DIRT}, "dig", "sounds:dig"],
		[{"at": at, "time": 0.4, "stuff": -1}, "slash", "tools:swish"],
		[{"at": at, "time": 0.4, "stuff": Mat.DIRT, "placed": 1}, "reach", "sounds:place"],
	]
	for c: Array in cases:
		s._later.clear()
		s.work(c[0], c[1], 0.5)
		_check(s._later.size() == 1 and s._later[0][1] == c[2] and is_equal_approx(s._later[0][0], 0.2),
			"%s on %d sounds %s at the strike" % [c[1], c[0].stuff, c[2]])
	s._later.clear()
	s.work({"at": at, "time": 0.4, "stuff": -1}, "reach", 0.5)
	_check(s._later.is_empty(), "reaching for nothing is silent")
	var music := Music.new({"sound": s})
	var themes := music.themes()
	for id in ["dawn", "place", "day", "night", "fire", "stars", "first_snow", "after_storm", "cave", "home",
			"spring", "summer", "autumn", "winter", "summit", "boat", "sleep", "aurora", "rainbow", "rain", "sunset",
			"together", "fishing", "skate", "swim", "road", "shore", "forest", "work"]:
		_check(themes.has(id), "the music has a theme for %s" % id)
	for mood in themes:
		music.start(mood)
		var lo := INF
		var hi := -INF
		var ordered := true
		for i in music._notes.size():
			var n: Array = music._notes[i]
			lo = minf(lo, n[2])
			hi = maxf(hi, n[2])
			ordered = ordered and (i == 0 or music._notes[i - 1][0] <= n[0])
		_check(music._notes.size() >= 16 and ordered, "a %s piece has its notes in order" % mood)
		_check(lo >= -24 and hi <= 24, "a %s piece stays within the notes' range (%d..%d)" % [mood, lo, hi])
		var t: Dictionary = Score.full(themes[mood])
		for text: String in ([t.motif] if t.motif != "" else []) + Array(t.motifs):
			var beats := 0.0
			for n: Array in Score.motif(text):
				beats += n[1]
			_check(is_equal_approx(beats, Score.phrase_beats(text)) and Score.METERS.has(Score.head(text).meter),
				"a %s motif fills its two bars (%s)" % [mood, text])
		for n: Array in music._notes:
			var name: String = n[1].trim_prefix(Score.HELD)
			if not s.records.has(s.resolve(name)) and not s.records.has(s.resolve(Score.STAND_INS.get(name, ""))):
				_check(false, "a %s piece plays only notes there are (%s)" % [mood, name])
				break
	# The same seed makes the same piece: all by one fire hear one.
	music.start("fire", 77)
	var first := str(music._notes.map(func(n: Array) -> Array: return [n[1], n[2]]))
	music.start("fire", 77)
	_check(str(music._notes.map(func(n: Array) -> Array: return [n[1], n[2]])) == first, "one seed, one piece")
	music.let_go()
	_check(music._notes.is_empty() and music._end <= music._time + Music.LET_GO, "a piece let go plays no new notes")
	# A moment rests before it comes again.
	music._heard = {"fire": music._time}
	_check(not music._rested("fire") and music._rested("cave"), "a moment rests after its piece")
	# A note is played from its nearest file, so little faster or slower than it was made; files alike go by chance.
	_check(Score.pick([-12, 0, 12], 3, -14.0) == [0, pow(2.0, -2.0 / 12.0)] and Score.pick([-12, 0, 12], 3, 12.0) == [2, 1.0]
		and Score.pick([-12, 0, 12], 3, 24.0) == [2, 2.0], "a note sounds from the file nearest to it")
	_check(Score.pick([], 1, 12.0) == [0, 2.0] and Score.pick([], 2, 0.0, 0.9) == [1, 1.0] and Score.pick([], 2, 0.0, 1.0) == [1, 1.0],
		"a sound without pitches has files alike")
	var short := []
	for id: String in s.records:
		var pitches: Array = s.records[id].get("pitches", [])
		if not pitches.is_empty() and pitches.size() != s.streams(id).size():
			short.append(id)
	_check(short.is_empty() and not s.records["music:note_pluck"].pitches.is_empty(), "a file for each pitch: %s" % [short])
	var motif := Score.motif("2:1 -:.5 4:2")
	_check(motif == [[2, 1.0], [null, 0.5], [4, 2.0]], "a motif is read from its text")
	_check(Score.motif("3/4 minor | 2:1 4:2") == [[2, 1.0], [4, 2.0]] and Score.head("3/4 minor | 2:1 4:2") == {"meter": "3/4", "mode": "minor"}
		and Score.head("2:1") == {"meter": "4/4", "mode": ""}, "a motif's head names its meter and mode")
	# A waltz in 3/4, a drum that keeps the beat at its own pitch, strummed chords, a second voice, a key change.
	var waltz := {"motif": "3/4 major | 4:1 5:.5 4:.5 2:1 5:1 7:2", "drum": 1.0, "strum": "gusli_note", "strum_chance": 1.0,
		"second": "note_kalimba", "second_chance": 1.0, "modulate": 1.0, "phrases": [6, 6], "keys": [0]}
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var piece := Score.compose(waltz, r, 0.0, {"pipe_note": {"octave": -1, "hold": true}})
	var kinds := {}
	var drum_pitch := true
	for n: Array in piece.notes:
		kinds[n[1]] = true
		drum_pitch = drum_pitch and (not n[1].begins_with("drum") or n[2] == 0)
	_check(drum_pitch, "a drum sounds at its own pitch whatever the key")
	_check(piece.meter == "3/4" and piece.shift != 0 and kinds.has("drum_boom") and kinds.has("gusli_note") and kinds.has("note_kalimba"),
		"a theme's waltz is strummed, drummed, sung in two voices and changes key")
	_check(piece.notes.all(func(n: Array) -> bool: return n.size() == 5), "every note says how long it lasts")
	# The pipe's file lies an octave up: it is played an octave down, and held only its length.
	var pipe := Score.compose({"motif": "0:8", "voice": "pipe_note", "bass": "", "hold": "", "keys": [0], "phrases": [1, 1]}, r, 0.0,
		{"pipe_note": {"octave": -1, "hold": true}})
	_check(pipe.notes[0][1] == "pipe_note" and pipe.notes[0][2] == -12, "the pipe plays an octave under its file")
	# Moments by the setting: «rarely» plays the big ones only, «often» all.
	_check(int(themes.aurora.tier) == 0 and int(themes.sunset.tier) == 1 and int(themes.skate.tier) == 2,
		"each moment plays from its setting on")
	s.free()


## Rock all through but for a round cave `half` cells to each wall, on levels 5 to 9; `natural` as nature made it.
class Rock:
	var half := 4
	var natural := true
	var size_y := 20

	func is_solid(x: int, y: int, z: int) -> bool:
		return y < 5 or y > 9 or Vector2(x, z).length() >= half

	func get_cell(x: int, y: int, z: int) -> int:
		return Mat.STONE if is_solid(x, y, z) else Mat.AIR

	func is_natural(_x: int, _y: int, _z: int) -> bool:
		return natural


class Walker:
	var position := Vector3(0.1, 2.5, 0.1)

	func level() -> int:
		return 5


## No variant of three and more is heard twice in a row; all of them are heard, and of two either may come again.
func _test_no_stutter() -> void:
	var s := SoundScript.new(null)
	var seen := {}
	var last := -1
	var again := false
	for i in 200:
		var v: int = s._any_of("step", 6)
		again = again or v == last
		seen[v] = true
		last = v
	_check(not again and seen.size() == 6, "six variants: all heard, none twice in a row: %s" % [seen])
	_check(s._any_of("step", 1) == 0, "a sound with fewer variants since plays one it has")
	s.free()


## A sound of the world echoes in a cave, shortly in a grotto and long in a hall, not in a house nor under the sky; the
## buses of both have the engine's effects that tools/web_echo.js makes again in a browser.
func _test_echo() -> void:
	for name: String in [CaveEcho.GROTTO, CaveEcho.HALL]:
		var i := AudioServer.get_bus_index(name)
		var repeats: AudioEffectDelay = AudioServer.get_bus_effect(i, 0)
		var rumble: AudioEffectReverb = AudioServer.get_bus_effect(i, 1)
		_check(repeats.feedback_active and not repeats.tap1_active and not repeats.tap2_active and repeats.dry == 1.0
			and rumble.dry == 1.0 and rumble.wet > 0.0 and rumble.wet < 0.3, "the bus %s echoes, the sound itself as loud as ever" % name)
	var rock := Rock.new()
	var chunks := {"indoor": true}
	var echo := CaveEcho.new({"chunks": chunks, "world": rock, "player": Walker.new()})
	var s := SoundScript.new(null)
	_check(s.echo_bus("Sounds") == "Sounds", "with no world nothing echoes")
	s.echo = echo
	echo.update()
	_check(echo.bus == CaveEcho.GROTTO and s.echo_bus("Sounds") == CaveEcho.GROTTO and s.echo_bus("Nature") == CaveEcho.GROTTO,
		"a grotto echoes shortly, a beast's voice too")
	rock.half = 10
	echo.update()
	_check(echo.bus == CaveEcho.GROTTO, "the walls are not looked for anew on the same spot")
	echo.game.player.position.x += 1.0
	echo.update()
	_check(echo.bus == CaveEcho.HALL, "a hall echoes long")
	_check(CaveEcho.bus_for(6.0, CaveEcho.HALL) == CaveEcho.HALL and CaveEcho.bus_for(6.0, CaveEcho.GROTTO) == CaveEcho.GROTTO,
		"between the two the echo stays as it was")
	rock.natural = false
	echo.update()
	_check(echo.bus == "" and s.echo_bus("Sounds") == "Sounds", "a house does not echo")
	rock.natural = true
	echo.update()
	chunks.indoor = false
	echo.update()
	_check(echo.bus == "", "nor does the open air")
	s.free()


## What the feet stand on is heard by the ground and the weather: scree and peat by themselves, leaves where they lie
## under a crown, mud on bare earth after rain, neither under a roof, in a cave or under deep snow.
func _test_underfoot() -> void:
	var w := WorldData.new(6, Vector2i(16, 16))
	for i in 256:
		w.set_cell(i % 16, 0, i / 16, Mat.DIRT)
	w.set_cell(1, 0, 1, Mat.SCREE)
	w.set_cell(3, 0, 1, Mat.PEAT)
	w.set_cell(5, 0, 1, Mat.GRASS)
	w.set_cell(9, 3, 9, Mat.STONE)
	var roof := RoofMap.new()
	roof.prepare()
	roof.fill_chunk(w, Vector2i.ZERO)
	# A crown that sheds its leaves over two columns, one of them under a roof.
	for at: Vector2i in [Vector2i(5, 1), Vector2i(9, 9)]:
		var px := roof.image.get_pixel(at.x, at.y)
		px.g8 = RoofMap.CROWN * 7 + RoofMap.NO_PUDDLE
		roof.image.set_pixel(at.x, at.y, px)
	var game := {"world": w, "roof": roof, "sky": {"litter": 0.0}, "chunks": {"indoor": false},
		"clock": {"snow": 0.0, "wet": 0.0, "puddles": 0.0, "season": Clock.AUTUMN}}
	var steps := Steps.new(game)
	var on := func(x: int, z: int) -> String: return steps._underfoot(Vector3(x + 0.5, 1.0, z + 0.5) * WorldData.CELL, false)
	_check([on.call(1, 1), on.call(3, 1), on.call(5, 1), on.call(7, 7)] == ["step_gravel", "step_mud", "step_grass", "step_dirt"],
		"scree, peat, grass and dry earth are heard apart")
	game.sky.litter = 1.0
	_check(on.call(5, 1) == "step_leaves" and on.call(7, 7) == "step_dirt" and on.call(9, 9) == "step_dirt",
		"fallen leaves rustle under a crown alone, not under a roof")
	game.clock.puddles = 1.0
	_check(on.call(7, 7) == "step_mud" and on.call(5, 1) == "step_leaves" and on.call(1, 1) == "step_gravel", "bare earth is mud after rain")
	game.chunks.indoor = true
	_check(on.call(7, 7) == "step_dirt" and on.call(5, 1) == "step_grass", "a room stays dry and bare")
	game.chunks.indoor = false
	game.clock.season = Clock.WINTER
	_check(on.call(7, 7) == "step_dirt", "frozen puddles are no mud")
	game.clock.snow = 1.0
	_check(on.call(5, 1) == "step_snow" and on.call(3, 1) == "step_snow", "deep snow lies over leaves and peat")
