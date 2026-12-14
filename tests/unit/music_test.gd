extends "res://tests/unit/test_case.gd"
## Music (decision 210): the bundles' melodies, a melody played and joined on another
## instrument's track, its end, the pose, the rest by a fire, the melodies in a save.

const Music := preload("res://src/shared/game/music.gd")
const Melody := preload("res://src/shared/game/melody.gd")
const Character := preload("res://src/shared/game/character.gd")
const NoteGrid := preload("res://src/client/ui/note_grid.gd")
const PianoKeys := preload("res://src/client/ui/piano_keys.gd")


## Someone holding a thing, as a rule asks of them.
class Musician:
	var id := 0
	var position := Vector3.ZERO
	var hand := ""
	var gesture := ""
	var gesture_until := 0.0
	var melodies: Array = []
	var melodies_given := false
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
	_test_grid()
	_test_piano()
	_test_text()
	_test_rows()


func _test_presets() -> void:
	var all := Music.presets()
	_check(all.size() == 10, "a new character finds the bundles' 10 melodies: %d" % all.size())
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
	_check(c.melodies.is_empty() and Music.mine(c).size() == 10, "a character with none given gets the presets")
	c.melodies.append(Melody.clean({"title": "Mine", "beat": 0.3, "steps": 8, "tracks": {"main": [[0, 2, 4]]}}))
	var back := Music.kept(JSON.parse_string(JSON.stringify(c.melodies)))
	_check(back.size() == 11 and back[10].title == "Mine" and back[10].tracks.main == [[0, 2, 4]] and back[0] == c.melodies[0],
		"the melodies go through a save's JSON as they were: %s" % [back[10]])
	_check(Music.kept(null).is_empty() and Music.kept("x").is_empty() and Music.kept([1, 2]).is_empty()
		and Music.kept([Melody.blank(), back[10]]).size() == 1,
		"nothing saved is none; junk and an old save's empty slots are left out")
	var music := Music.new()
	var p := Musician.new(1, Vector3.ZERO, "tools:pipe")
	p.melodies = []
	p.melodies_given = true
	_check(Music.mine(p).is_empty(), "one who deleted every melody is not given the presets again")
	_check(music.save(p, 0, back[10]) and music.save(p, 1, back[10]) and p.melodies.size() == 2 and not music.save(p, 3, back[10]),
		"new melodies go past the last, not further")
	_check(music.delete(p, 0) and p.melodies.size() == 1 and not music.delete(p, 1), "one is deleted, none past the last")
	_check(music.play(p, 0, 5.0, 4) and is_equal_approx(float(music.playing[1].since), 5.0 - 4 * 0.3),
		"a paused melody goes on from its step")
	var told := []
	music.noted.connect(func(id: int, item: String, semi: int, on: bool) -> void: told.append([id, item, semi, on]))
	_check(music.note(p, 13, true, 6.0) and not music.note(p, 13, true, 6.05), "a black key is held, once")
	_check(music.note(p, 13, false, 6.1) and not music.note(p, 13, false, 6.2), "and let go, once")
	music.note(p, 2, true, 6.3)
	p.hand = ""
	music.step([p], 6.4, null)
	_check(told[-1] == [1, "", 2, false], "the instrument put away lets its keys go: %s" % [told])


## The editor's grid: a finger led along a row draws one note from where it began, up or
## down a column a note of each row; from a note it takes away the same way, a tap the
## whole note; the note under the finger heard while held.
func _test_grid() -> void:
	var g := NoteGrid.new()
	var m := Melody.blank(32)
	g.show_melody(m)
	var heard := []
	g.held.connect(func(row: int) -> void: heard.append(row))
	g.let_go.connect(func(row: int) -> void: heard.append(-1 - row))
	g.press(2, 5)
	g.drag(3, 5)
	g.drag(6, 7)
	g.release()
	_check(m.tracks.main == [[2, 5, 5]], "led along a row: one note from the first cell to the finger: %s" % [m.tracks.main])
	_check(heard == [5, -6], "its row heard while held: %s" % [heard])
	g.press(10, 1)
	g.drag(10, 3)
	g.release()
	_check(m.tracks.main.size() == 4 and m.tracks.main.has([10, 2, 1]) and m.tracks.main.has([10, 3, 1]),
		"led up a column: a note of each row: %s" % [m.tracks.main])
	g.press(4, 5)
	g.drag(5, 5)
	g.release()
	_check(m.tracks.main.has([2, 5, 2]) and m.tracks.main.has([6, 5, 1]) and m.tracks.main.size() == 5,
		"led along a note: its cells taken away, the rest kept: %s" % [m.tracks.main])
	g.press(10, 3)
	g.drag(10, 1)
	g.release()
	g.press(2, 5)
	g.release()
	_check(m.tracks.main == [[6, 5, 1]], "down a column from a note it erases, a tap takes a whole note: %s" % [m.tracks.main])
	g.free()


## The piano: a key sounds while held, once however many fingers hold it; a finger slid
## along lets the key go and strikes the next; at most MOST_FINGERS at once.
func _test_piano() -> void:
	var p := PianoKeys.new()
	p.size = Vector2(320, 200)
	var told := []
	p.down.connect(func(semi: int) -> void: told.append(semi))
	p.up.connect(func(semi: int) -> void: told.append(-1 - semi))
	_check(p.key_at(Vector2(5, 190)) == 0 and p.key_at(Vector2(40, 10)) == 13 and p.key_at(Vector2(315, 190)) == 12
		and p.key_at(Vector2(5, 10)) == 12, "the keys found: the lower octave's C, the upper's C sharp and Cs")
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.index = 0
	touch.position = Vector2(5, 190)
	p._gui_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(60, 190)
	p._gui_input(drag)
	_check(told == [0, -1, 2], "slid from C to D: C let go, D struck: %s" % [told])
	for i in range(1, 12):
		var t := InputEventScreenTouch.new()
		t.pressed = true
		t.index = i
		t.position = Vector2(20 * i + 5, 190)
		p._gui_input(t)
	_check(p._fingers.size() == PianoKeys.MOST_FINGERS, "ten fingers at most: %d" % p._fingers.size())
	p.release_all()
	_check(p.held().is_empty(), "every key let go")
	p.free()


## A melody as text: each preset written and read back is the same melody (its notes in
## voices where they overlap), found in a message round it and with its lines run together
## (a field that drops line ends); text with no notes is none.
func _test_text() -> void:
	for m: Dictionary in Music.presets():
		var text := Melody.to_text(m, "Tune", "A melody:")
		var back: Variant = Melody.from_text(text)
		var same: bool = back != null and back.steps == m.steps and is_equal_approx(back.beat, m.beat) and back.title == "Tune"
		for t: String in m.tracks:
			same = same and _sorted(back.tracks.get(t, [])) == _sorted(m.tracks[t])
		if not same:
			_check(false, "a preset goes through its text: %s\n%s" % [m.title, text])
			return
	_check(true, "every preset goes through its text as it was")
	var m := {"title": "Mine", "beat": 0.3, "steps": 20, "tracks": {"main": [[0, 2, 8], [2, 5, 1], [2, 6, 1], [4, -3, 2], [12, 20, 1]]}}
	var text := Melody.to_text(Melody.clean(m), "Mine")
	_check(text.count("main:") == 2, "overlapping notes in two voices: %s" % text)
	var wrapped: Variant = Melody.from_text("Listen to this! " + text.replace("\n", "") + " ok?")
	_check(wrapped != null and _sorted(wrapped.tracks.main) == _sorted(Melody.clean(m).tracks.main) and wrapped.steps == 20
		and wrapped.title == "Mine", "found in a message, its lines run together: %s" % [wrapped])
	_check(Melody.from_text("hello world") == null and Melody.from_text("title: x main: a:b") == null,
		"text with no notes is no melody")
	var big: Variant = Melody.from_text("main: 99:1 -50:1 3:9999")
	_check(big != null and big.tracks.main.all(func(n: Array) -> bool:
		return n[1] >= Melody.LOWEST_ROW and n[1] <= Melody.HIGHEST_ROW and n[0] + n[2] <= Melody.MOST_STEPS),
		"what is read is kept in bounds: %s" % [big])


static func _sorted(notes: Array) -> Array:
	var out := notes.duplicate(true)
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
	return out


## The rows past the editor's two octaves: a white key's semitones, the grid scrolled by
## its names, the piano's rows scrolled by their arrows and by a finger kept on the edge
## key (a scale), within an instrument's keys.
func _test_rows() -> void:
	_check(Melody.semi_of(0) == 0 and Melody.semi_of(7) == 12 and Melody.semi_of(-1) == -1 and Melody.semi_of(-7) == -12
		and Melody.semi_of(Melody.HIGHEST_ROW) == Melody.HIGHEST_SEMI, "a row's semitones, below C4 too")
	var g := NoteGrid.new()
	g.fit(16 * 10 + NoteGrid.NAMES_W, 150)
	var m := Melody.blank(16)
	m.tracks.main = [[0, -5, 1]]
	g.show_melody(m)
	g.show_rows_of(m)
	_check(g.low == -5, "a melody below C4 opens at its notes: %d" % g.low)
	g.low = 0
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = true
	b.position = Vector2(5, 20)
	g._gui_input(b)
	g.names_drag(20 + 3 * 10)
	_check(g.low == 3, "led down the names, three rows higher come in: %d" % g.low)
	g.names_drag(20 - 100)
	_check(g.low == Melody.LOWEST_ROW, "and back down, no lower than the lowest: %d" % g.low)
	g.free()
	var p := PianoKeys.new()
	p.size = Vector2(320, 200)
	p.set_range(0, 24)
	_check(p.lowest == 0 and p.highest == 14 and not p.can_scroll(0, 1) and p.can_scroll(0, -1),
		"a drum's keys: the upper row cannot go higher")
	p.set_range(Melody.LOWEST_SEMI, Melody.HIGHEST_SEMI)
	var told := []
	p.down.connect(func(semi: int) -> void: told.append(semi))
	p.scroll(1, -2)
	_check(p.firsts[1] == -2 and p.white_semi(1, 0) == -3, "the lower row scrolled two keys down: A3 first")
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.index = 0
	touch.position = Vector2(260, 190)
	p._gui_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(300, 190)
	p._gui_input(drag)
	told.clear()
	for i in 20:
		p.step_edges(0.05)
	_check(p.firsts[1] > -2 and told.size() >= 2 and told[0] < told[1],
		"a finger slid onto the last key and kept there scrolls the row up, a scale: %s" % [told])
	p.release_all()
	p.free()
