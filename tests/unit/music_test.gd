extends "res://tests/unit/test_case.gd"
## Music (decision 210): the bundles' melodies, a melody played and joined on another
## instrument's track, its end, the pose, the rest by a fire, the melodies in a save.

const Music := preload("res://src/shared/game/music.gd")
const Melody := preload("res://src/shared/game/melody.gd")
const Character := preload("res://src/shared/game/character.gd")


## Someone holding a thing, as a rule asks of them.
class Musician:
	var id := 0
	var position := Vector3.ZERO
	var hand := ""
	var gesture := ""
	var gesture_until := 0.0
	var melodies: Array = []
	var music_rest := 1.0
	var walking := false

	func _init(i: int, at: Vector3, item: String) -> void:
		id = i
		position = at
		hand = item

	func held() -> String:
		return hand

	func moving() -> bool:
		return walking

	func is_dead() -> bool:
		return false


## The fires set down, as Music asks of Placed.
class Fires:
	var fires: Array = []

	func role_round(_role: String, _c: Vector3, _reach: float) -> Array:
		return fires

	func center(e: Dictionary) -> Vector3:
		return Vector3(e.cell) * 0.5 + Vector3(0.5, 0, 0.5)


func run() -> void:
	_test_presets()
	_test_play_and_join()
	_test_fire_rest()
	_test_saved()


func _test_presets() -> void:
	var all := Music.presets()
	_check(all.size() == Melody.SLOTS, "a new character finds %d melodies" % Melody.SLOTS)
	var named := all.filter(func(m: Dictionary) -> bool: return m.title.begins_with("[tools.melodies."))
	_check(named.size() == 10 and all.all(func(m: Dictionary) -> bool: return Melody.clean(m) == m),
		"ten of them are the bundles', as the server keeps them: %d" % named.size())
	var ode: Dictionary = all[0]
	_check(ode.tracks.has("gusli") and ode.tracks.has("drum") and not ode.tracks.main.is_empty() and ode.steps <= Melody.MOST_STEPS,
		"the first has a tune and the gusli's and the drum's parts")
	_check(Lang.t(ode.title) == "Ode to Joy", "a preset's name is its key, translated: %s" % Lang.t(ode.title))


func _test_play_and_join() -> void:
	var music := Music.new()
	var lead := Musician.new(1, Vector3.ZERO, "tools:pipe")
	var mate := Musician.new(2, Vector3(2, 0, 0), "tools:drum")
	var far := Musician.new(3, Vector3(40, 0, 0), "tools:gusli")
	var bare := Musician.new(4, Vector3(1, 0, 0), "")
	var told := []
	music.started.connect(func(id: int, show: Dictionary) -> void: told.append([id, show.part, show.since]))
	_check(not music.play(bare, 0, 10.0), "no melody without an instrument")
	_check(music.play(lead, 0, 10.0) and lead.gesture == "play_pipe", "a melody plays, the figure playing its pipe")
	_check(music.join(mate, lead, 12.0) and told[-1] == [2, "drum", 10.0],
		"one near joins it from where it is, on their own instrument's part: %s" % [told])
	_check(not music.join(far, lead, 12.0) and not music.join(bare, lead, 12.0) and not music.join(mate, mate, 12.0),
		"not from far, not with bare hands, not oneself")
	var players := [lead, mate, far, bare]
	music.step(players, 11.0, null)
	_check(music.playing.has(1) and music.playing.has(2), "they play on")
	lead.walking = true
	lead.gesture = ""
	music.step(players, 11.5, null)
	_check(lead.gesture == "" and music.playing.has(1), "walking, the music goes on without the pose")
	lead.walking = false
	music.step(players, 11.6, null)
	_check(lead.gesture == "play_pipe", "and the pose comes back once still")
	mate.hand = ""
	music.step(players, 12.0, null)
	_check(not music.playing.has(2), "the drum put away stops its part")
	var end := 10.0 + Melody.seconds(music.playing[1].melody) + 1.0
	music.step(players, end, null)
	_check(music.playing.is_empty() and lead.gesture == "", "the melody ends at its end")


func _test_fire_rest() -> void:
	var music := Music.new()
	var fires := Fires.new()
	fires.fires = [{"cell": Vector3i(4, 0, 0), "lit": true}]
	var player := Musician.new(1, Vector3(1, 0, 0), "tools:gusli")
	var by := Musician.new(2, Vector3(3, 0, 1), "")
	var away := Musician.new(3, Vector3(30, 0, 0), "")
	var players := [player, by, away]
	music.step(players, 1.0, fires)
	_check(by.music_rest == 1.0, "no music, no rest")
	music.play(player, 0, 1.0)
	music.step(players, 2.0, fires)
	_check(by.music_rest == Music.FIRE_REST and player.music_rest == Music.FIRE_REST and away.music_rest == 1.0,
		"music by a fire rests those near it, not those away")
	fires.fires[0].lit = false
	music.step(players, 3.0, fires)
	_check(by.music_rest == 1.0, "not by a fire gone out")


func _test_saved() -> void:
	var c := Character.new()
	_check(c.melodies.is_empty() and Music.mine(c).size() == Melody.SLOTS, "a character with none saved gets the presets")
	c.melodies[3] = Melody.clean({"title": "Mine", "beat": 0.3, "steps": 8, "tracks": {"main": [[0, 2, 4]]}})
	var back := Music.kept(JSON.parse_string(JSON.stringify(c.melodies)))
	_check(back.size() == Melody.SLOTS and back[3].title == "Mine" and back[3].tracks.main == [[0, 2, 4]] and back[0] == c.melodies[0],
		"the melodies go through a save's JSON as they were: %s" % [back[3]])
	_check(Music.kept(null).is_empty() and Music.kept("x").is_empty() and Music.kept([1, 2]).size() == Melody.SLOTS,
		"nothing saved is none, junk is a blank melody")
