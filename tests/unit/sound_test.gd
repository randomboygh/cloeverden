extends "res://tests/unit/test_case.gd"
## Sound and music on the client.

const SoundScript := preload("res://src/client/audio/sound.gd")
const Music := preload("res://src/client/audio/music.gd")


func run() -> void:
	_test_sound()


func _test_sound() -> void:
	for b: Array in SoundScript.BUSES:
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
	for mood in Music.MOODS:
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
		_check(lo >= -18 and hi <= 15, "a %s piece stays within the notes' range (%d..%d)" % [mood, lo, hi])
	s.free()
