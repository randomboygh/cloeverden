extends "res://tests/unit/test_case.gd"
## Music boxes (MusicBoxes): a melody packed into a slot's words and back (MelodyPack), one set on a table with its melody, wound
## up by anyone, playing once and shutting, another melody put in, what a save, a move and a server's new run keep of it, a
## player playing along, the rest by a fire, and how the client hears it, draws it and shows its window.

const Music := preload("res://src/shared/game/people/music.gd")
const Melody := preload("res://src/shared/game/people/melody.gd")
const MelodyPack := preload("res://src/shared/game/people/melody_pack.gd")
const MusicBoxes := preload("res://src/shared/game/placed/music_boxes.gd")
const Instruments := preload("res://src/client/audio/instruments.gd")
const ServerTime := preload("res://src/client/net/server_time.gd")
const Props := preload("res://src/client/game/props.gd")
const MusicBoxWindow := preload("res://src/client/ui/things/music_box_window.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const PlayerLink := preload("res://src/server/player_link.gd")

const CELL := WorldData.CELL
const BOX := "tools:music_box"

var _s: Session
var _n := 0


func run() -> void:
	_test_pack()
	_test_pack_bad()
	_test_box()
	_test_melody_in()
	_test_marked()
	_test_kept()
	_test_along()
	_test_heard()
	_test_window()


## A melody of `n` notes in two tracks, no two alike in a row.
func _long(n: int, seed_of := 1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of
	var tracks := {"main": [], "gusli": []}
	for i in n:
		tracks["gusli" if i % 3 == 0 else "main"].append(Melody.make(i * 1000 / n, rng.randi_range(-7, 21), rng.randi_range(1, 8), rng.randi_range(-1, 1), rng.randi_range(1, 8)))
	return Melody.clean({"title": "Лес", "beat": 0.217, "steps": 1024, "tracks": tracks})


func _sorted(m: Dictionary) -> Dictionary:
	var out := m.duplicate(true)
	for t: String in out.tracks:
		out.tracks[t].sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
	return out


func _test_pack() -> void:
	for m: Dictionary in Music.presets() + [_long(300), Melody.blank()]:
		var text := MelodyPack.pack(m)
		_check(text != "" and MelodyPack.read(text) == _sorted(m), "%s comes back as it was, %d letters" % [m.title, text.length()])
		_check(Inventory.read_text(BOX, text) == text, "a bag's slot keeps it whole")
	_check(MelodyPack.pack(_long(2000)) == "", "one too long is not packed at all")


func _test_pack_bad() -> void:
	var text := MelodyPack.pack(_long(40))
	for bad: String in ["", "x", "Not a melody", "AAAA", "====", text.substr(0, 40), text + "AAAA", "A".repeat(4000), text.replace(text[20], "é")]:
		var m := MelodyPack.read(bad)
		_check(m.is_empty() or Melody.clean(m) == m, "words of another kind give no melody: %s" % bad.left(20))


func _who(id: int, called: String) -> PlayerLink:
	var link := PlayerLink.new(_s)
	link.who.id = id
	link.who.player_name = called
	link.who.teleport(Vector3(10.5, 1.0, 10.5) * CELL)
	return link


func _open() -> void:
	var w := _flat(64)
	_s = Session.new(w, null, Clock.new(), Rules.new(), _placed(w))


func _close(links: Array) -> void:
	for link in links:
		link.leave()
	_s.close()
	_s = null


func _ask(link, kind: String, args: Array) -> Variant:
	_n += 1
	link.requests._sparing_times.clear()
	return link.requests.handle(Protocol.request(kind, _n, args))[1]


func _hold(who, id: String) -> void:
	who.hands = [id, ""]
	who.active = 0


## A box of `who`'s with the words `text` set on a new table: [the table's key, its place].
func _set_down(who, text := "") -> Array:
	var e: Dictionary = _s.placed.put("tools:table", Vector3i(11, 1, 10), {"by": who.id})
	who.inventory.add(BOX, 1, 0, null, Inventory.NORMAL, text)
	_hold(who, BOX)
	_check(_s.placed.tap_top(who, e, e.cell), "the box is set on the table")
	e = _s.placed.by_key(e.key)
	return [e.key, e.top.find(BOX)]


func _test_box() -> void:
	_open()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var at := _set_down(a.who)
	var key: Vector3i = at[0]
	var slot: int = at[1]
	var e: Dictionary = _s.placed.by_key(key)
	_check(slot >= 0 and e.tunes.size() == e.top.size() and not Placed.record(e).has("tunes"), "a new box says nothing of its own")
	var m := MusicBoxes.melody_in(e, slot)
	_check(m.get("title") == "[tools.melodies.lullaby]" and MusicBoxes.melody_in(e, (slot + 1) % 4).is_empty(), "it has the lullaby in it")
	_check(_ask(b, Protocol.MUSIC_BOX_WIND, [key, (slot + 1) % 4, true]) == false and _ask(b, Protocol.MUSIC_BOX_WIND, [key, slot, false]) == false, "no box beside it, and none to stop")
	_check(_ask(b, Protocol.MUSIC_BOX_WIND, [key, slot, true]) == true and Placed.tune_at(_s.placed.by_key(key), slot).has("at"), "anyone winds it up")
	_check(_ask(b, Protocol.MUSIC_BOX_WIND, [key, slot, true]) == false, "not while it plays")
	var began: float = Placed.tune_at(_s.placed.by_key(key), slot).at
	_s.music_boxes.step(began + Melody.seconds(m) - 0.1)
	_check(Placed.tune_at(_s.placed.by_key(key), slot).has("at") and _s.music.boxes.size() == 1, "it plays its melody to the end")
	_s.music_boxes.step(began + Melody.seconds(m) + MusicBoxes.RINGS)
	_check(Placed.tune_at(_s.placed.by_key(key), slot).is_empty(), "once, and shuts")
	_s.music_boxes.step(began + 999.0)
	_check(_s.music.boxes.is_empty() and _s.music_boxes._playing.is_empty(), "nothing plays after it")
	_ask(b, Protocol.MUSIC_BOX_WIND, [key, slot, true])
	_check(_ask(a, Protocol.MUSIC_BOX_WIND, [key, slot, false]) == true and Placed.tune_at(_s.placed.by_key(key), slot).is_empty(), "or it is stopped")
	_close([a, b])


func _test_melody_in() -> void:
	_open()
	var a := _who(1, "Аня")
	var at := _set_down(a.who)
	var key: Vector3i = at[0]
	var slot: int = at[1]
	a.who.melodies = [_long(60), _long(2000), Melody.blank()]
	a.who.melodies_given = true
	_check(_ask(a, Protocol.MUSIC_BOX_PUT, [key, slot, 1]) == false and _ask(a, Protocol.MUSIC_BOX_PUT, [key, slot, 2]) == false
		and _ask(a, Protocol.MUSIC_BOX_PUT, [key, slot, 3]) == false and _ask(a, Protocol.MUSIC_BOX_PUT, [key, slot, -1]) == false, "none too long, empty or not there")
	_ask(a, Protocol.MUSIC_BOX_WIND, [key, slot, true])
	_check(_ask(a, Protocol.MUSIC_BOX_PUT, [key, slot, 0]) == true, "a melody of one's own is put in")
	var tune := Placed.tune_at(_s.placed.by_key(key), slot)
	_check(tune == {"t": tune.t} and MelodyPack.read(tune.t) == _sorted(a.who.melodies[0]), "and the box stops")
	# Back into the bag, with it.
	_hold(a.who, "")
	_check(_s.placed.tap_top(a.who, _s.placed.by_key(key), _s.placed.by_key(key).cell), "the box is taken")
	var i: int = a.who.inventory.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == BOX)
	_check(i >= 0 and Inventory.text_of(a.who.inventory.slots[i]) == tune.t and _s.placed.by_key(key).get("tunes", []).is_empty(), "with its melody")
	_hold(a.who, BOX)
	_s.placed.tap_top(a.who, _s.placed.by_key(key), _s.placed.by_key(key).cell)
	slot = _s.placed.by_key(key).top.find(BOX)
	_check(Placed.tune_at(_s.placed.by_key(key), slot) == {"t": tune.t}, "and set down again it has it")
	# The table taken up lays it into the bag too.
	_hold(a.who, "")
	_check(_ask(a, Protocol.PROP_TAKE, [key]) != null and _s.placed.by_key(key).is_empty(), "the table is taken up")
	i = a.who.inventory.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == BOX)
	_check(i >= 0 and Inventory.text_of(a.who.inventory.slots[i]) == tune.t, "the box on it keeps its melody")
	_close([a])


## A box signed by its maker keeps the name with another melody in it, on the table, in the bag and in a save.
func _test_marked() -> void:
	_open()
	var a := _who(1, "Аня")
	var at := _set_down(a.who, Marks.join(BOX, "", "Smith"))
	var key: Vector3i = at[0]
	var slot: int = at[1]
	a.who.melodies = [_long(60)]
	a.who.melodies_given = true
	_check(_ask(a, Protocol.MUSIC_BOX_PUT, [key, slot, 0]) == true, "a melody is put into a signed box")
	var e: Dictionary = _s.placed.by_key(key)
	_check(Marks.maker(Placed.tune_at(e, slot).t) == "Smith", "its maker's name stays")
	_check(MusicBoxes.melody_in(e, slot) == _sorted(a.who.melodies[0]), "and the melody is read beside it")
	_hold(a.who, "")
	_s.placed.tap_top(a.who, e, e.cell)
	var i: int = a.who.inventory.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == BOX)
	var text := Inventory.text_of(a.who.inventory.slots[i])
	_check(Marks.maker(text) == "Smith" and Inventory.read_text(BOX, text) == text, "both are in the bag and in a save of it")
	_close([a])


## A save, a table elsewhere and a server that went down as the box played.
func _test_kept() -> void:
	_open()
	var a := _who(1, "Аня")
	var text := MelodyPack.pack(_long(60))
	var at := _set_down(a.who, text)
	_ask(a, Protocol.MUSIC_BOX_WIND, [at[0], at[1], true])
	var e: Dictionary = _s.placed.by_key(at[0])
	var more := Placed.more_of(JSON.parse_string(JSON.stringify(Placed.record(e))))
	var again: Dictionary = _s.placed.put("tools:table", Vector3i(20, 1, 20), more)
	_check(again.tunes == e.tunes, "a save keeps the melody and that it plays: %s" % [again.tunes[at[1]].keys()])
	more.tunes[at[1]].run = 5
	again = _s.placed.put("tools:table", Vector3i(26, 1, 20), more)
	_s.music_boxes.step(0.0)
	_check(Placed.tune_at(_s.placed.by_key(again.key), at[1]) == {"t": text}, "one that played in another run of the server is shut")
	_s.placed._remove(_s.placed.by_key(at[0]))
	_s.placed._remove(_s.placed.by_key(Vector3i(20, 1, 20)))
	_s.music_boxes.step(0.0)
	_check(_s.music.boxes.is_empty(), "a table gone plays no more")
	more.tunes = [5, {"t": 5}, {"t": "x".repeat(5000)}, {"at": "now", "run": 1}]
	more.top = [BOX, BOX, BOX, BOX]
	again = _s.placed.put("tools:table", Vector3i(32, 1, 20), more)
	_check(again.tunes == [{}, {}, {}, {}], "junk of a save is nothing: %s" % [again.tunes])
	_check(not _s.placed.put("tools:stool", Vector3i(38, 1, 20), more).has("tunes"), "a stool has no tunes")
	_close([a])


func _test_along() -> void:
	_open()
	var a := _who(1, "Аня")
	var at := _set_down(a.who)
	_hold(a.who, "tools:gusli")
	a.who.inventory.add("tools:gusli", 1)
	_check(_ask(a, Protocol.MUSIC_BOX_JOIN, at) == false, "a box that is shut is not played along with")
	_ask(a, Protocol.MUSIC_BOX_WIND, at + [true])
	a.who.teleport(Vector3(60.5, 1.0, 10.5) * CELL)
	_check(_ask(a, Protocol.MUSIC_BOX_JOIN, at) == false, "nor one far off")
	a.who.teleport(Vector3(10.5, 1.0, 10.5) * CELL)
	_check(_ask(a, Protocol.MUSIC_BOX_JOIN, at) == true, "one near is")
	var show: Dictionary = _s.music.playing.get(1, {})
	_check(show.get("part") == "gusli" and show.get("since") == Placed.tune_at(_s.placed.by_key(at[0]), at[1]).at, "on the gusli's part, from where it is")
	_s.music.stop(a.who)
	_hold(a.who, "")
	_s.placed.put("core:campfire", Vector3i(13, 1, 13), {"fuel": 500.0})
	var now := Time.get_ticks_msec() / 1000.0
	_s.music_boxes.step(now)
	_s.music.step([a.who], now, _s.placed)
	_check(a.who.music_rest == Music.FIRE_REST, "by a fire it rests as any music")
	_ask(a, Protocol.MUSIC_BOX_WIND, at + [false])
	_s.music_boxes.step(now)
	_s.music.step([a.who], now, _s.placed)
	_check(a.who.music_rest == 1.0, "until it is over")
	_close([a])


## What the window and the sounds ask of the game.
class Game:
	signal added(e: Dictionary)
	signal renewed(e: Dictionary, whose: bool)
	var placed = self
	var net = self
	var land = self
	var hud = self
	var host := {}
	var player = null
	var others = null
	var sound := {"unlocked": false, "mute": true}
	var link := Link.new()
	var instruments
	var thing: Dictionary
	var asked := []
	var mine := true

	func by_key(_key: Vector3i, _item := "") -> Dictionary:
		return thing

	func may_build_on(_cell: Vector3i) -> bool:
		return mine

	func request(kind: String, args: Array) -> void:
		asked.append([kind, args])


class Link:
	func my_id(_none: int) -> int:
		return 1


func _test_heard() -> void:
	var node := Node.new()
	var g := Game.new()
	var ins := Instruments.new(g, node)
	var m: Dictionary = Music.preset("tools:lullaby")
	var key := [Vector3i(3, 1, 3), 2]
	var now := ServerTime.now()
	_check(ins.box_heard(key, BOX, m, now - 2.0 * m.beat, Vector3(1, 1, 1)) and ins.shows.size() == 1, "a box near is heard")
	var id: int = ins.shows.keys()[0]
	_check(ins.box_of(id) == key and ins._where(id) == Vector3(1, 1, 1) and ins.shows[id].step >= 2, "from its place, from where its melody is")
	var tune := Instruments.box_tune(m)
	_check(tune.tracks.keys() == ["main"] and tune.tracks.main.size() == m.tracks.main.size() + m.tracks.gusli.size(), "the tune and what goes with it, no drum")
	_check(Melody.loud_of(tune.tracks.main[-1]) == Melody.MF - Instruments.UNDER, "the tune over the rest")
	_check(ins.playing() and ins.dance_beat(Vector3(1, 1, 1)) >= 0.0, "the game's own music hushes, and it is danced to")
	ins.box_stopped([Vector3i(3, 1, 3), 1])
	_check(ins.playing(), "another box stopped is another's")
	ins.box_stopped(key)
	_check(not ins.playing() and ins.box_of(id).is_empty(), "stopped, it is quiet")
	g.host = {}
	node.free()
	var e := {"item": "tools:table", "top": ["", BOX, BOX, ""], "tunes": [{}, {"at": 1.0, "run": 1}, {}, {}]}
	_check(Props._top_look(e) == ["", BOX + "|_open", BOX, ""], "one that plays is drawn open: %s" % [Props._top_look(e)])


func _test_window() -> void:
	var g := Game.new()
	var node := Node.new()
	g.instruments = Instruments.new(g, node)
	g.instruments.take_mine([_long(60), Music.preset("tools:lullaby")])
	var cell := Vector3i(3, 1, 3)
	g.thing = {"item": "tools:table", "key": cell, "cell": cell, "top": ["", BOX, "", ""], "tunes": [{}, {}, {}, {}]}
	var w := MusicBoxWindow.new(g, g.thing, 1)
	var screen := Control.new()
	screen.size = Vector2(400, 869)
	screen.add_child(w)
	w.size = screen.size
	w._ready()
	var buttons := func() -> Array: return w._list.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text != "" and not b.is_queued_for_deletion())
	_check(buttons.call().map(func(b: Button) -> bool: return b.disabled) == [false, true] and w._take.visible, "the player's melodies, the one in it marked")
	buttons.call()[0].pressed.emit()
	_check(g.asked[-1] == [Protocol.MUSIC_BOX_PUT, [cell, 1, 0]], "another is put in: %s" % [g.asked[-1]])
	w._listen(0)
	_check(g.instruments.listening() and w._heard == 0, "or heard here")
	w._wind.pressed.emit()
	_check(g.asked[-1] == [Protocol.MUSIC_BOX_WIND, [cell, 1, true]] and not g.instruments.listening(), "wound up")
	g.thing = g.thing.merged({"tunes": [{}, {"t": MelodyPack.pack(_long(60)), "at": 1.0, "run": 1}, {}, {}]}, true)
	g.renewed.emit(g.thing, false)
	_check(w._wind.text == "[music_box_stop]" and w._name.text == "Лес" and buttons.call().map(func(b: Button) -> bool: return b.disabled) == [true, false], "it follows its table")
	w._take.pressed.emit()
	_check(g.asked[-1][0] == Protocol.TOP_TAP, "and is taken off it")
	g.mine = false
	w.refresh()
	_check(not w._take.visible and buttons.call().is_empty() and not w._asks.visible, "on another's land it is only wound up")
	screen.free()
	node.free()
