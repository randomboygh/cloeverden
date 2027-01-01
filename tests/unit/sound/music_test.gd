extends "res://tests/unit/test_case.gd"
## Music (decision 210): the bundles' melodies, a melody played and joined on another
## instrument's track, its end, the pose, the rest by a fire, the melodies in a save.

const Music := preload("res://src/shared/game/people/music.gd")
const Melody := preload("res://src/shared/game/people/melody.gd")
const MelodyAbc := preload("res://src/shared/game/people/melody_abc.gd")
const Character := preload("res://src/shared/game/player/character.gd")
const NoteGrid := preload("res://src/client/ui/things/note_grid.gd")
const PianoKeys := preload("res://src/client/ui/things/piano_keys.gd")
const MusicWindow := preload("res://src/client/ui/things/music_window.gd")
const Instruments := preload("res://src/client/audio/instruments.gd")
const ServerTime := preload("res://src/client/net/server_time.gd")
const Connection := preload("res://src/client/net/connection.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const SeaTune := preload("res://src/shared/game/people/sea_tune.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const TuneWindow := preload("res://src/client/ui/things/tune_window.gd")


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


## The game as Instruments asks of it: over a socket (no host), the sound still locked.
class Game:
	var host = null
	var net = null
	var player = null
	var others = null
	var sound := {"unlocked": false, "mute": true}
	var link := Link.new()


class Link:
	func my_id(_none: int) -> int:
		return 1


## A connection that keeps what is asked over it.
class AskedNet:
	var asked := []

	func request(kind: String, args: Array) -> Connection.Reply:
		asked.append([kind, args])
		return Connection.Reply.new()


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
	_test_server_time()
	_test_heard_in_time()
	_test_dance_beat()
	_test_no_place()
	_test_fire_rest()
	_test_saved()
	_test_sea_tune()
	_test_grid()
	_test_piano()
	_test_abc()
	_test_abc_pasted()
	_test_rows()
	_test_window()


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
	_check(music.join(mate, lead) and told[-1] == [2, "drum", 10.0],
		"one near joins it from where it is, on their own instrument's part: %s" % [told])
	_check(not music.join(far, lead) and not music.join(bare, lead) and not music.join(mate, mate),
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


## The server's clock as a client reads it: the quickest answer of the last ones is believed
## (half the way there, half back), the slow ones' jitter counts for nothing.
func _test_server_time() -> void:
	var c := ServerTime.new()
	_check(not c.known() and is_nan(c.local_of(5.0)), "not known before an answer")
	# The server's clock is 100 s ahead; the network takes 40 ms each way, now and then 300.
	c.take(10.0, 10.6, 110.3)
	c.take(20.0, 20.08, 120.04)
	c.take(30.0, 30.5, 130.1)
	_check(c.known() and is_equal_approx(c.offset(), 100.0), "the quickest answer tells the offset: %s" % c.offset())
	_check(is_equal_approx(c.local_of(150.0), 50.0), "a server's second on this clock")
	for i in ServerTime.KEEP:
		c.take(40.0 + i, 40.2 + i, 140.1 + i + 0.05)
	_check(c.samples.size() == ServerTime.KEEP and is_equal_approx(c.offset(), 100.05),
		"only the last %d answers are kept: %s" % [ServerTime.KEEP, c.offset()])
	c.take(5.0, 4.0, 1.0)
	_check(c.samples.size() == ServerTime.KEEP and is_equal_approx(c.offset(), 100.05), "an answer before its question is none")
	# The ping: the middle of the last three, so one answer held up on its way changes nothing; told with the next question.
	var net := AskedNet.new()
	var d := ServerTime.new()
	_check(d.ping() == 0.0, "no ping before an answer")
	d.update(net)
	d.take(1.0, 1.05, 100.0)
	_check(is_equal_approx(d.ping(), 0.05), "the first answer's: %s" % d.ping())
	d.take(2.0, 2.9, 101.0)
	d.take(3.0, 3.07, 102.0)
	d._waiting = false
	d._asked_at = -INF
	d.update(net)
	_check(is_equal_approx(d.ping(), 0.07) and net.asked == [[Protocol.TIME, []], [Protocol.TIME, [d.ping()]]],
		"the middle one of the last three goes to the server with the next question: %s" % [net.asked])
	# A question that waits longer than the ping counts at once.
	d._asked_at = ServerTime.now() - 1.5
	_check(d.ping_now() >= 1.5 and is_equal_approx(d.ping(), 0.07), "a slowed link is told before its answer: %s" % d.ping_now())
	d._waiting = false
	_check(is_equal_approx(d.ping_now(), 0.07), "and as the ping once it came: %s" % d.ping_now())


## Two clients hear a melody and one joined to it at the same step whatever their delay:
## its start comes from the server's clock, not from when the message came; one heard
## before the clock was known is put right once it is; a game paused meanwhile goes on
## where the melody is (real time, not frames).
func _test_heard_in_time() -> void:
	var parent := Node.new()
	var m: Dictionary = Music.presets()[0]
	var now := ServerTime.now()
	var starts := []
	# The server's clock 1000 s ahead of each client; one 30 ms away, the other 400 ms.
	for delay in [0.03, 0.4]:
		var g := Game.new()
		var ins = Instruments.new(g, parent)
		ins.clock.take(now - 1.0, now - 1.0 + 2.0 * delay, 1000.0 + now - 1.0 + delay)
		# The lead began 3 s ago by the server; the message says so `delay` late.
		ins.heard(7, "tools:pipe", m, "main", 3.0 - delay, 0, 1000.0 + now - 3.0)
		# A mate joined them later: the same start, told later still.
		ins.heard(8, "tools:drum", m, "drum", 3.0 - delay, 7, 1000.0 + now - 3.0)
		starts.append([ins.shows[7].start, ins.shows[8].start, ins.step_of(7), ins.step_of(8)])
	_check(absf(starts[0][0] - (now - 3.0)) < 0.001 and absf(starts[1][0] - (now - 3.0)) < 0.001,
		"the melody started at the same moment on both clients, whatever their delay: %s" % [starts])
	_check(starts[0][0] == starts[0][1] and starts[1][0] == starts[1][1] and absi(starts[0][2] - starts[1][3]) <= 1,
		"the one joined to it plays the same step as the lead: %s" % [starts])
	var late := Instruments.new(Game.new(), parent)
	late.heard(7, "tools:pipe", m, "main", 1.0, 0, 1000.0 + now - 1.4)
	_check(not late.shows[7].timed and absf(late.shows[7].start - (now - 1.0)) < 0.01,
		"before the server's clock is known the message's seconds time it")
	late.clock.take(now - 0.02, now, 1000.0 + now - 0.01)
	late.update(0.0)
	_check(late.shows[7].timed and absf(late.shows[7].start - (now - 1.4)) < 0.01,
		"once it is known the melody is put where it is by it: %s" % late.shows[7].start)
	var paused := Instruments.new(Game.new(), parent)
	paused.heard(7, "tools:pipe", m, "main", 0.0)
	var start: float = paused.shows[7].start
	paused.update(10.0)
	paused.update(0.0)
	_check(paused.shows[7].start == start, "frames' times do not move it: real time does")
	parent.free()


## Dancers keep time with the melody played nearest, on the same half beat on every client whatever its delay; with none
## near they have none.
func _test_dance_beat() -> void:
	var parent := Node.new()
	var m: Dictionary = Music.presets()[0]
	var now := ServerTime.now()
	var beats := []
	for delay in [0.03, 0.4]:
		var ins := Instruments.new(Game.new(), parent)
		_check(ins.dance_beat(Vector3.ZERO) < 0.0, "no melody, no beat")
		ins.clock.take(now - 1.0, now - 1.0 + 2.0 * delay, 1000.0 + now - 1.0 + delay)
		ins._places[7] = Vector3(4.0, 0.0, 0.0)
		ins.heard(7, "tools:pipe", m, "main", 3.0 - delay, 0, 1000.0 + now - 3.0)
		beats.append(ins.dance_beat(Vector3.ZERO))
		_check(ins.dance_beat(Vector3(4.0 + Instruments.FARTHEST + 1.0, 0.0, 0.0)) < 0.0, "nor one too far off to be heard")
	_check(absf(beats[0] - beats[1]) < 0.1 and absf(beats[0] - 3.0 / (2.0 * Instruments.half_beat(m.beat))) < 0.2,
		"both clients are on the same beat: %s" % [beats])
	var paces := []
	for i in 51:
		paces.append(Instruments.half_beat(lerpf(Melody.FASTEST, Melody.SLOWEST, i / 50.0)))
	_check(paces.min() >= Instruments.DANCE_LEAST and paces.max() <= Instruments.DANCE_MOST, "a dance is neither a blur nor still: %s" % [paces])
	parent.free()


## The voices of the main menu's music editor (MusicDesk): no world, no player and no ear, each track of a melody on
## its own instrument, from the step asked.
func _test_no_place() -> void:
	var parent := Node.new()
	var ins := Instruments.new(Game.new(), parent, true)
	_check(parent.get_children().all(func(c: Node) -> bool: return c is AudioStreamPlayer) and parent.get_child_count() == Instruments.VOICES,
		"with no world the voices sound from no place")
	var m: Dictionary = Music.presets()[0]
	_check(ins.listen_band(m, 6) and ins.band_playing(), "a melody is heard")
	var items := {}
	for id: int in ins.shows:
		items[ins.shows[id].part] = ins.shows[id].item
	_check(items == {"main": "tools:pipe", "gusli": "tools:gusli", "drum": "tools:drum"} and items.drum == Instruments.item_of("drum"),
		"each of its tracks on its own instrument: %s" % [items])
	var own := Items.by_track()
	_check(Melody.TRACKS.slice(1).all(func(t: String) -> bool: return own.has(t)), "every track has an instrument of its own: %s" % [own])
	_check(ins.step_of(Instruments.LISTEN) == 6, "from the step asked: %d" % ins.step_of(Instruments.LISTEN))
	ins.update(0.1)
	ins.stop_band()
	_check(not ins.band_playing() and ins.shows.is_empty(), "and stopped whole")
	parent.free()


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
	_test_record(music, p)
	var told := []
	music.noted.connect(func(id: int, item: String, semi: int, on: bool) -> void: told.append([id, item, semi, on]))
	_check(music.note(p, 13, true, 6.0) and not music.note(p, 13, true, 6.05), "a black key is held, once")
	_check(music.note(p, 13, false, 6.1) and not music.note(p, 13, false, 6.2), "and let go, once")
	music.note(p, 2, true, 6.3)
	p.hand = ""
	music.step([p], 6.4, null)
	_check(told[-1] == [1, "", 2, false], "the instrument put away lets its keys go: %s" % [told])


## The melodies in the record of a player (Music.to_saved, from_saved: a server's and single player's), `p` having one.
func _test_record(music: Music, p: Musician) -> void:
	var record := Music.to_saved(p)
	var was: Dictionary = p.melodies[0]
	var again := Musician.new(2, Vector3.ZERO, "")
	Music.from_saved(again, JSON.parse_string(JSON.stringify(record)))
	_check(Music.mine(again) == [was], "the record gives back their melodies alone, not the presets deleted")
	_check(music.save(p, 0, Melody.blank()) and music.save(p, 1, was) and record == [was],
		"a record taken keeps what they were, whatever the player writes since")
	Music.from_saved(again, [])
	_check(Music.mine(again).is_empty(), "one who deleted every melody finds none after a save either")
	Music.from_saved(again, null)
	_check(Music.mine(again).size() == 10, "a record from before the melodies were kept there: the presets")
	_check(music.delete(p, 0) and p.melodies == [was], "back to the one")


## A sheet of notes out of a bottle (SeaTune, Treasure.tune_of): the same number gives the
## same tune, other numbers others; each is a melody the server keeps as it is (Melody.clean),
## 8–16 bars of a meter, ending on its key's note, its tracks the instruments' within their
## keys, and it is saved to a player's melodies like any.
func _test_sea_tune() -> void:
	var a := SeaTune.compose(7, "[resources.tunes.1]")
	_check(a == SeaTune.compose(7, "[resources.tunes.1]"), "the same number gives the same tune")
	var seen := {}
	var ok := true
	var why := ""
	for n in range(1, 41):
		var m := SeaTune.compose(n * 7919)
		seen[JSON.stringify(m.tracks.main)] = true
		var c: Variant = Melody.clean(m)
		var bars_ok: bool = m.steps >= 48 and m.steps <= 96
		var drum_ok := true
		for d: Array in m.tracks.get("drum", []):
			drum_ok = drum_ok and (d[1] == 0 or d[1] == 7)
		var last: Array = m.tracks.main[m.tracks.main.size() - 1]
		var ends: bool = last[0] + last[2] == m.steps
		var seconds := Melody.seconds(m)
		if c != m or not bars_ok or not drum_ok or not ends or seconds < 12.0 or seconds > 36.0 \
				or not m.tracks.has("gusli") or not m.tracks.has("pipe") or Melody.count(m) > Melody.MOST_MELODY_NOTES:
			ok = false
			why = "%d: steps %d, %.1f s, ends %s, drum %s, kept as it is %s" % [n, m.steps, seconds, ends, drum_ok, c == m]
	_check(ok, "every tune is a melody kept as it is, 12–36 s, ending with its last bar, gusli and pipe parts, the drum on its two keys %s" % why)
	_check(seen.size() >= 38, "the tunes of other numbers differ: %d of 40" % seen.size())
	var sheet := Inventory.stack("resources:sea_tune", 1, 0, null, Inventory.NORMAL, "12345")
	var tune: Variant = Treasure.tune_of(sheet)
	var titles: Array = Items.get_item("resources:sea_tune").tune_titles
	_check(Treasure.reads("resources:sea_tune") and not Treasure.opens("resources:sea_tune") and tune is Dictionary
		and tune.title == titles[12345 % titles.size()] and tune.tracks == SeaTune.compose(12345).tracks,
		"a sheet is read in the bag, its tune the number's, named by it")
	_check(Treasure.tune_of(Inventory.stack("resources:sea_tune", 1, 0, null, Inventory.NORMAL, "x")) == null
		and Treasure.tune_of(Inventory.stack("resources:traveller_note", 1, 0, null, Inventory.NORMAL, "1")) == null,
		"a sheet with no number and a thing that is no sheet have no tune")
	var music := Music.new()
	var p := Musician.new(1, Vector3.ZERO, "tools:pipe")
	p.melodies_given = true
	_check(music.save(p, 0, tune) and p.melodies[0].title == tune.title and p.melodies[0].tracks == tune.tracks,
		"the tune is saved to the player's melodies as it is, its name a key")
	_check(TuneWindow.about(tune).begins_with("0:"), "the window tells how long it lasts: %s" % TuneWindow.about(tune))


## The editor's grid: a finger led along a row draws one note from where it began, up or
## down a column a note of each row; from a note it takes away the same way, a tap the
## whole note; the note under the finger heard while held.
func _test_grid() -> void:
	var g := NoteGrid.new()
	var m := Melody.blank(32)
	g.show_melody(m)
	var heard := []
	g.held.connect(func(semi: int) -> void: heard.append(semi))
	g.let_go.connect(func(semi: int) -> void: heard.append(["up", semi]))
	g.press(2, 5)
	g.drag(3, 5)
	g.drag(6, 7)
	g.release()
	_check(m.tracks.main == [[2, 5, 5]], "led along a row: one note from the first cell to the finger: %s" % [m.tracks.main])
	_check(heard == [9, ["up", 9]], "its note (A4) heard while held: %s" % [heard])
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
	# B3 (row -1, semitone -1) sounds like any other (user 2026-12-15: it was taken for none).
	heard.clear()
	g.press(0, -1)
	g.release()
	_check(heard == [-1, ["up", -1]] and m.tracks.main.has([0, -1, 1]), "B3 written and heard: %s" % [heard])
	# Signs (user 2026-12-15): notes written sharp, heard a semitone up; a tap on a note of
	# another sign gives it this one, of the same sign takes it away; a note cut keeps its sign.
	heard.clear()
	g.sign = 1
	g.press(8, 3)
	g.drag(11, 3)
	g.release()
	_check(m.tracks.main.has([8, 3, 4, 1]) and heard == [6, ["up", 6]], "a sharp written (F#4) and heard: %s %s" % [m.tracks.main, heard])
	g.sign = -1
	g.press(8, 3)
	g.release()
	_check(m.tracks.main.has([8, 3, 4, -1]), "a tap with the flat makes the sharp a flat: %s" % [m.tracks.main])
	g.press(9, 3)
	g.drag(10, 3)
	g.release()
	_check(m.tracks.main.has([8, 3, 1, -1]) and m.tracks.main.has([11, 3, 1, -1]), "a flat note cut keeps its sign: %s" % [m.tracks.main])
	g.press(8, 3)
	g.release()
	_check(not m.tracks.main.any(func(n: Array) -> bool: return n[0] == 8), "a tap of the same sign takes it away: %s" % [m.tracks.main])
	g.free()


## The piano: a key sounds while held, once however many fingers hold it; a finger slid
## along lets the key go and strikes the next; at most MOST_FINGERS at once.
func _test_piano() -> void:
	var p := PianoKeys.new()
	p.size = Vector2(320, 200)
	var told := []
	p.down.connect(func(semi: int) -> void: told.append(semi))
	p.up.connect(func(semi: int) -> void: told.append(-1 - semi))
	p._move(7, -1)
	p._move(7, PianoKeys.OFF)
	_check(told == [-1, 0], "B3 (semitone -1) struck and let go like any key: %s" % [told])
	told.clear()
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


## Any text may be pasted as a tune: a page of something else, a tune of thousands of fermatas or repeats is read in a moment
## and never more than MelodyAbc.TEXT_MOST of it, which the largest melody written fits.
func _test_abc_pasted() -> void:
	var tracks := {}
	for t: String in Melody.TRACKS:
		tracks[t] = []
		for i in Melody.MOST_MELODY_NOTES / Melody.TRACKS.size():
			tracks[t].append(Melody.make(i * 2 % Melody.MOST_STEPS, i * 2 / Melody.MOST_STEPS, 1, 1 if i % 2 == 0 else 0, 1 + i % 8))
	var full: Dictionary = Melody.clean({"beat": 0.25, "steps": Melody.MOST_STEPS, "tracks": tracks})
	var text := MelodyAbc.write(full, "a".repeat(Melody.MOST_TITLE))
	_check(text.length() < MelodyAbc.TEXT_MOST, "the largest melody written is read whole (%d letters)" % text.length())
	var t := Time.get_ticks_msec()
	for junk: String in ["HCz".repeat(6000), "|:C:|".repeat(4000), "(9:9:9C[CEG]".repeat(1500), "[".repeat(20000), "C!D.C.!".repeat(3000)]:
		MelodyAbc.read("X:1\nK:C\n" + junk)
	MelodyAbc.read("no tune at all ".repeat(200000))
	t = Time.get_ticks_msec() - t
	_check(t < 5000, "odd texts pasted do not hold the game (%d ms)" % t)
	var held: Dictionary = MelodyAbc.read("X:1\nL:1/8\nK:C\nHC2 D2 HE2 F2").melody
	_check(held.tracks.main.map(func(n: Array) -> int: return n[0]) == [0, 4, 6, 10], "fermatas hold what comes after them: %s" % [held.tracks.main])


## A melody as ABC notation (MelodyAbc, user 2026-12-15): each preset written and read back is
## the same melody (overlapping notes in voices of their own, the drum on a percussion staff),
## also found in a message with its lines run together (a field drops line ends); a tune from
## elsewhere is read with its key, repeats, chords, ties and broken rhythm, moved onto white
## keys, and what does not fit is told; text with no notes is none. Any tune plays in full (user
## 2026-12-15): sharps and flats kept, four voices, the jump to the coda, dynamics, fermatas.
func _test_abc() -> void:
	for m: Dictionary in Music.presets():
		var text := MelodyAbc.write(m, "Tune")
		var got := MelodyAbc.read(text)
		var back: Variant = got.melody
		var same: bool = back != null and back.steps == m.steps and absf(back.beat - m.beat) < 0.005 and back.title == "Tune"
		for t: String in m.tracks:
			same = same and _sorted(back.tracks.get(t, [])) == _sorted(m.tracks[t])
		if not same or got.moved != 0 or got.dropped != 0 or got.rounded or got.cut != 0:
			_check(false, "a preset goes through ABC: %s\n%s\n%s" % [m.title, text, got])
			return
	_check(true, "every preset goes through ABC as it was")
	var m: Dictionary = Melody.clean({"title": "Mine", "beat": 0.3, "steps": 20, "tracks": {"main": [[0, 2, 8], [2, 5, 1],
		[2, 6, 1], [4, -3, 2], [12, 20, 1]], "drum": [[0, 0, 1], [4, 2, 1]]}})
	var text := MelodyAbc.write(m, "Mine 100%")
	_check(text.begins_with("X:1\nT:Mine 100\\%\n") and text.contains("\nQ:1/4=100\n") and text.contains("\nV:main2\n")
		and text.contains("\nV:drum clef=perc\n") and text.contains("[V:main2] z2 [AB] z G,2 z2 |"),
		"overlapping notes in two voices, the drum on its staff, the pace in quarters: %s" % text)
	for wrapped: String in ["Listen to this! " + text.replace("\n", "") + " nice tune?", text.replace("\n", " ")]:
		var back: Variant = MelodyAbc.read(wrapped).melody
		_check(back != null and back.title == "Mine 100%" and back.steps == 20 and _sorted(back.tracks.main) == _sorted(m.tracks.main)
			and _sorted(back.tracks.drum) == _sorted(m.tracks.drum), "found in a message, its lines run together: %s" % [back])
	# A tune in G (F sharp) with a repeat and two endings: played twice, its F sharp kept.
	var g := MelodyAbc.read("X:1\nT:Elsewhere\nM:4/4\nL:1/8\nQ:1/4=100\nK:G\n|: GABc d2 B2 |1 A4 G4 :|2 A2 F2 G4 |]\n")
	_check(g.moved == 0 and g.dropped == 0 and not g.rounded and g.melody.steps == 32 and absf(g.melody.beat - 0.3) < 0.001
		and g.melody.tracks.main.slice(13) == [[22, 6, 2], [24, 5, 2], [26, 3, 2, 1], [28, 4, 4]],
		"a tune in G with a repeat and endings: %s" % [g])
	# Chords, ties, broken rhythm; a percussion voice to the drum; words after it are not notes.
	var c := MelodyAbc.read("X:1\nL:1/4\nK:C\nV:1\n[CEG] C-C G>A|]\nV:2 clef=perc\nC4|]\n\nNice, isn't it?")
	_check(c.melody != null and _sorted(c.melody.tracks.main) == [[0, 0, 2], [0, 2, 2], [0, 4, 2], [2, 0, 4], [6, 4, 3], [9, 5, 1]]
		and c.melody.tracks.drum == [[0, 0, 8]] and c.melody.steps == 10 and not c.rounded, "chords, ties, broken rhythm, a drum: %s" % [c])
	var t := MelodyAbc.read("X:1\nK:C\n(3CDE F2 c'''' ^C |")
	_check(t.rounded and t.dropped == 1 and t.moved == 0 and t.melody.tracks.main[-1] == [5, 0, 1, 1],
		"triplets rounded, a note out of range dropped, a black key a sharp: %s" % [t])
	var long := MelodyAbc.read("X:1\nL:1/4\nK:C\n" + "C D E F | ".repeat(300))
	_check(long.cut == Melody.MOST_STEPS and long.melody.steps == Melody.MOST_STEPS and long.melody.tracks.main.all(
		func(n: Array) -> bool: return n[0] + n[2] <= Melody.MOST_STEPS), "a long tune cut: %s" % [long.cut])
	_check(MelodyAbc.read("hello world").melody == null and MelodyAbc.read("X:1\nT:x\nK:C\n").melody == null,
		"text with no notes is no melody")
	_test_abc_carol()
	# Signs and loudness written back as they were: a natural after a sharp in the bar, a flat
	# over a bar line, a chord of a sharp and a flat.
	var signs: Dictionary = Melody.clean({"title": "", "beat": 0.25, "steps": 16, "tracks": {"main": [[0, 3, 1, 1],
		[1, 3, 1], [2, 6, 8, -1, 3], [10, 0, 2, 1, 7], [10, 2, 2, -1, 7], [12, 3, 1]]}})
	var signed := MelodyAbc.write(signs, "")
	var again: Variant = MelodyAbc.read(signed).melody
	_check(signed.contains("^F =F !p! _B6- | _B2 !ff! [^C_E]2 !mf! F") and again != null
		and _sorted(again.tracks.main) == _sorted(signs.tracks.main), "signs and loudness through ABC: %s\n%s" % [signed, again])


## The user's test piece (tests/unit/sound/carol_of_the_bells.abc, user 2026-12-15): four voices in
## G minor on the tune's track, a repeat whose last time goes to the coda, sharps and flats,
## !p! and !f!, chords of notes of their own lengths, fermatas held by every voice, lyrics,
## annotations, spacers and a stray line of dashes; nothing dropped, rounded or cut, and it
## goes through ABC again unchanged.
func _test_abc_carol() -> void:
	var text := FileAccess.get_file_as_string("res://tests/unit/sound/carol_of_the_bells.abc")
	var got := MelodyAbc.read(text)
	var m: Variant = got.melody
	_check(m != null and got.dropped == 0 and got.cut == 0 and not got.rounded and got.moved == 0 and m.steps == 468
		and absf(m.beat - 0.25) < 0.001 and m.title == "Carol of the Bells" and m.tracks.keys() == ["main"],
		"the carol is read whole: %s" % [got.duplicate().merged({"melody": null}, true)])
	if m == null:
		return
	var at := func(step: int, row: int) -> Array:
		for n: Array in m.tracks.main:
			if n[0] == step and n[1] == row:
				return n
		return []
	# «Merry, merry»: D =E ^F G A B(flat by the key), loud (!f! two lines before), then !p!.
	_check(at.call(168, 1) == [168, 1, 1, 0, 6] and at.call(169, 2) == [169, 2, 1, 0, 6] and at.call(170, 3) == [170, 3, 1, 1, 6]
		and at.call(173, 6) == [173, 6, 1, -1, 6] and at.call(180, 1) == [180, 1, 1, 0, 3], "sharps, flats, dynamics: %s %s %s"
		% [at.call(168, 1), at.call(170, 3), at.call(180, 1)])
	# The alto's chord [f6g2]: its F held six steps, its G two.
	_check(at.call(204, 10) == [204, 10, 6] and at.call(204, 11) == [204, 11, 2],
		"a chord's notes of their own lengths: %s %s" % [at.call(204, 10), at.call(204, 11)])
	# Played again from «|:» (step 48) up to «to Coda», then the coda: no «Hark how the bells» line.
	_check(at.call(360, 1) == [360, 1, 1, 0, 6] and at.call(408, 4) == [408, 4, 6, 0, 3],
		"the repeat goes to the coda: %s %s" % [at.call(360, 1), at.call(408, 4)])
	# Fermatas: the soprano's d held twice as long, its tied B flat to the end with the others'.
	_check(at.call(432, 8) == [432, 8, 6, 0, 3] and at.call(444, 6) == [444, 6, 24, -1, 3] and at.call(456, 4) == [456, 4, 12],
		"fermatas held by every voice: %s %s %s" % [at.call(432, 8), at.call(444, 6), at.call(456, 4)])
	var back: Variant = MelodyAbc.read(MelodyAbc.write(m, m.title)).melody
	_check(back != null and back.steps == m.steps and _sorted(back.tracks.main) == _sorted(m.tracks.main),
		"the carol goes through ABC again unchanged")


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
	g.size = Vector2(16 * 10 + NoteGrid.NAMES_W, 150)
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
	g.drag_rows(20 + 3 * 10)
	_check(g.low == 3, "led down the names, three rows higher come in: %d" % g.low)
	g.drag_rows(20 - 100)
	_check(g.low == Melody.LOWEST_ROW, "and back down, no lower than the lowest: %d" % g.low)
	b.pressed = false
	g._gui_input(b)
	# A wide room: the table in its middle, square cells, as many rows as fit; a finger in
	# the room beside the table scrolls too (user 2026-12-15).
	g.size = Vector2(400, 200)
	var t := g.table()
	_check(g._cell == 22.0 and g.rows == 9 and t.position.x > NoteGrid.NAMES_W and t.end.x < 400.0,
		"the grid fills its room: cells %s, rows %d, table %s" % [g._cell, g.rows, t])
	g.low = 0
	b.pressed = true
	b.position = Vector2(398, 100)
	g._gui_input(b)
	g.drag_rows(100 + 2 * 22)
	_check(g.low == 2 and m.tracks.main == [[0, -5, 1]], "led down the room right of the table: rows scrolled, nothing written")
	b.pressed = false
	g._gui_input(b)
	_check(g.cell_at(t.position + Vector2(1, 1), false) == Vector2i(0, g.low + g.rows - 1), "the table's first cell found in the middle")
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
	# A finger put on the first key and led on past the keys' left end: it stays on the end
	# key and the row scrolls down under it; led above the keys it plays the upper row.
	p.follow([7, 7] as Array[int])
	touch.position = Vector2(5, 190)
	p._gui_input(touch)
	drag.position = Vector2(-60, 190)
	p._gui_input(drag)
	_check(p._fingers[0] == p.white_semi(1, 0), "past the left end: the end key held")
	for i in 20:
		p.step_edges(0.05)
	_check(p.firsts[1] < 7, "past the end the row scrolls on: %d" % p.firsts[1])
	drag.position = Vector2(60, -40)
	p._gui_input(drag)
	_check(p._fingers[0] == p.key_at(Vector2(60, 50)), "above the keys: the upper row's key under the finger")
	p.release_all()
	p.free()


## The window: one size on every tab, upright and on its side, the line of what plays in a
## frame of its own under it; the editor's changes undone and redone; a melody heard, paused
## and stopped back to its start by its play box, the line of what plays showing it with a
## play box of its own; clearing and a new melody over changes asking a second tap; the
## window opens folded.
func _test_window() -> void:
	# The tests run before the first frame, out of the tree: the window is made by hand.
	for screen: Vector2 in [Vector2(400, 869), Vector2(869, 400)]:
		var host := Control.new()
		host.size = screen
		var w = MusicWindow.new("pipe", Music.presets())
		host.add_child(w)
		w._ready()
		_check(w.compact, "the window opens folded")
		w.set_compact(false)
		var sizes := []
		for i in 3:
			w.show_tab(i)
			w.fit()
			sizes.append(w.panel.size)
		_check(sizes[0] == sizes[1] and sizes[1] == sizes[2], "one size on every tab at %s: %s" % [screen, sizes])
		_check(w._foot.visible and w._foot.get_parent() == w._main.get_parent()
			and w._foot.get_index() == w._main.get_index() + 1 and w._bottom_row.get_parent() == w._foot,
			"the line of what plays in a frame of its own under the window's")
		w.set_compact(true)
		_check(not w._foot.visible, "folded: no line of what plays")
		host.free()
	var host := Control.new()
	host.size = Vector2(400, 869)
	var w = MusicWindow.new("pipe", Music.presets())
	host.add_child(w)
	w._ready()
	w.edit(w.melodies.size())
	_check(w._undo_button.disabled and w._redo_button.disabled, "a new melody: nothing to undo")
	w._grid.press(0, 3)
	w._grid.release()
	w._grid.press(1, 4)
	w._grid.release()
	_check(w.draft.tracks.main.size() == 2 and not w._undo_button.disabled, "two notes written")
	w.undo()
	_check(w.draft.tracks.main == [[0, 3, 1]] and not w._redo_button.disabled, "undone: one note left")
	w.undo()
	_check(w.draft.tracks.main.is_empty() and w._undo_button.disabled, "undone again: none")
	w.redo()
	w.redo()
	_check(w.draft.tracks.main.size() == 2 and w._redo_button.disabled, "redone twice: both back")
	w._clear()
	w.undo()
	_check(w.draft.tracks.main.size() == 2, "clearing is undone too")
	w._set_length(64)
	w.undo()
	_check(w.draft.steps == Melody.blank().steps, "a new length undone: %d" % w.draft.steps)
	var heard := []
	w.listen.connect(func(_m: Dictionary, from: int) -> void: heard.append(from))
	w.hush.connect(func() -> void: heard.append(-1))
	_check(w._listen_start.visible and not w._listen_pair.visible, "nothing heard: the wide ▶ alone")
	_check(w._foot_start.visible and w._foot_start.disabled and w._playing.text == "[nothing_plays]",
		"the line of what plays: nothing, its ▶ off")
	w._grid.page = 1
	w._listen_or_pause()
	_check(heard == [Melody.PAGE] and w._listen_pair.visible and not w._listen_start.visible,
		"played from the page shown, pause | stop in the ▶'s place: %s" % [heard])
	_check(w._foot_pair.visible and w._playing.text == "[melody_untitled]", "the line shows it, its pause | stop")
	w._listen_or_pause()
	var first: Button = w._listen_pair.get_child(0)
	var foot_first: Button = w._foot_pair.get_child(0)
	_check(heard == [Melody.PAGE, -1] and w._listen_pair.visible and first.tooltip_text == "[listen]",
		"paused: ▶ | stop")
	_check(w._foot_pair.visible and foot_first.tooltip_text == "[play_melody]", "the line too: ▶ | stop")
	w._foot_play()
	_check(w._listening and heard.size() == 3, "the line's ▶ plays it on")
	w._foot_stop()
	_check(not w._listening and w._foot_start.visible and w._playing.text == "[nothing_plays]",
		"the line's stop: back to nothing")
	w._listen_or_pause()
	w._stop_listening()
	_check(w._grid.page == 0 and w._listen_start.visible and not w._listen_pair.visible,
		"stopped: back to the start, the wide ▶ again")
	heard.clear()
	w._listen_or_pause()
	_check(heard[0] == 0, "then played from the start: %s" % [heard])
	w._stop_listening()
	_check(heard.size() == 2 and heard[1] == -1, "stopped while heard: hushed")
	# Played to its end (heard no more, not paused here): back on the first page, ▶ from there.
	w._grid.page = 1
	w._listen_or_pause()
	w.show_playing("[melody_untitled]", Melody.PAGE + 2, w.LISTENED)
	_check(w._grid.page == 1 and w._grid.played == Melody.PAGE + 2, "heard: the grid follows it")
	w._listen_ms = Time.get_ticks_msec() - 2000
	w.show_playing("", -1, w.NONE)
	_check(not w._listening and w._grid.page == 0 and w._grid.played == -1 and w._listen_start.visible,
		"played to its end: back to the start, the wide ▶ again")
	heard.clear()
	w._listen_or_pause()
	_check(heard == [0], "then played from the start: %s" % [heard])
	w._stop_listening()
	w._grid.page = 1
	w._listen_or_pause()
	w._listen_or_pause()
	w.show_playing("", -1, w.NONE)
	_check(w._grid.page == 1 and w._listen_paused >= 0, "paused: the page stays")
	w._stop_listening()
	w._play_row(1)
	_check(w._row_pair[1].visible and not w._row_start[1].visible and w._row_start[0].visible,
		"a melody of the list played: its pause | stop, the others' ▶")
	_check(w._foot_pair.visible and w._playing.text == w.melodies[1].title, "the line shows it: %s" % w._playing.text)
	w._play_row(1)
	_check(w._row_pair[1].visible and not w._row_start[1].visible, "paused: ▶ | stop stay")
	_check(w._foot_pair.visible and w._playing.text == w.melodies[1].title, "paused: the line keeps it")
	w._stop_row(1)
	_check(w._row_start[1].visible and not w._row_pair[1].visible, "stopped: the wide ▶ again")
	_check(w._foot_start.visible and w._playing.text == "[nothing_plays]", "and the line shows nothing")
	# Heard but not begun here (played along with another's): only stopped, then nothing.
	w._let_ms = -100000
	w.show_playing("Another's", 3, w.JOINED)
	_check(w._foot_pair.visible and foot_first.disabled and w._playing.text == "Another's",
		"heard from elsewhere: its pause off, its stop on")
	w.show_playing("", -1, w.NONE)
	_check(w._foot_start.visible and w._playing.text == "[nothing_plays]", "then nothing again")
	# The list's melody open in the editor, played to its end: the editor back at its start too.
	w.edit(1)
	w._play_row(1)
	w.show_playing(w.melodies[1].title, Melody.PAGE + 1, w.MINE)
	_check(w._grid.page == 1, "the list's melody open in the editor: the grid follows it")
	w._asked_ms = Time.get_ticks_msec() - 2000
	w.show_playing("", -1, w.NONE)
	_check(w._playing_slot == -1 and w._grid.page == 0, "played to its end: back to the start")
	w.edit(1)
	w._grid.press(0, 0)
	w._grid.release()
	w.edit(2)
	_check(w._undo_button.disabled, "another melody opened: nothing of the last to undo")
	# Clearing, and a new melody over unsaved changes, ask a second tap on their buttons.
	w._grid.press(0, 0)
	w._grid.release()
	var notes: int = w.draft.tracks.main.size()
	w._clear_button.pressed.emit()
	_check(notes > 0 and w.draft.tracks.main.size() == notes, "clearing waits for a second tap")
	w._clear_button.pressed.emit()
	_check(w.draft.tracks.main.is_empty(), "the second tap clears")
	var count: int = w.melodies.size()
	w._new_button.pressed.emit()
	_check(w.slot == 2, "a new melody over unsaved changes waits for a second tap")
	w._new_button.pressed.emit()
	_check(w.slot == count and w.draft.tracks.main.is_empty(), "the second tap opens a new one: %d" % w.slot)
	# Saved and told kept by the server: «Сохранить» green until the melody changes.
	w.edit(1)
	w._save()
	w.kept([])
	_check(not w._kept_lit, "saved, not yet among the server's melodies: not green")
	w.kept(w.melodies.duplicate(true))
	_check(w._kept_lit, "kept by the server: «Сохранить» green")
	w._grid.press(0, 5)
	w._grid.release()
	_check(not w._kept_lit, "changed again: amber")
	w._save()
	w.kept(w.melodies.duplicate(true))
	w.edit(2)
	_check(not w._kept_lit, "another melody opened: amber")
	host.free()
