extends "res://tests/unit/test_case.gd"
## Sky lanterns (SkyLanterns, SkyLanternView; queue 2аг line 15): what may be let go and where, the way one flies by its
## shape and the wind, that rain brings it down, that one with a note comes down far off to be found and read, that those on
## their way are kept in the save, and that the light under them is steady, never leaps between them and
## is as much as there are lamps and pools for.

const SkyLanterns := preload("res://src/shared/game/placed/sky_lanterns.gd")
const SkyLanternView := preload("res://src/client/view/effects/sky_lantern_view.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")

const DOME := "tools:sky_lantern"
const ROUND := "tools:sky_lantern_round"
const BOX := "tools:sky_lantern_box"
const FALLEN := "tools:sky_lantern_fallen"


class Writer extends Who:
	var id := 7
	var player_name := "Anna"
	var active := 0

	func in_hands() -> Array:
		return [item, ""]


func run() -> void:
	_test_way()
	_test_let_go()
	_test_note()
	_test_view()


## A flat dry land 96 by 32, a pond in it, and one with the lantern `id` standing on it.
func _shore() -> WorldData:
	var w := WorldData.new(8, Vector2i(96, 32))
	for z in 32:
		for x in 96:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.WATER if x >= 40 and x < 44 else Mat.STONE)
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	return w


func _writer(id: String) -> Writer:
	var who := Writer.new()
	who.position = Vector3(16.5, 2.0, 16.5) * WorldData.CELL
	who.inventory.add(id, 1)
	return who


## Writes a note and puts it into the lantern in slot 0.
func _put_note(who, words: String) -> void:
	who.inventory.add("tools:blank_note", 1)
	_check(Notes.write(who, 1, words), "a note is written")
	var bag = who.inventory.open(0)
	bag.slots[0] = who.inventory.slots[1]
	who.inventory.slots[1] = null
	who.inventory.close(0, bag)


## The dome goes high and far, the box low and near, the round one between; all with the wind; a wet one is down in seconds.
func _test_way() -> void:
	var ends := []
	for id: String in [DOME, ROUND, BOX]:
		var item := Items.get_item(id)
		_check(SkyLanterns.is_lantern(id) and SkyLanterns.at(item, Vector3.ONE, Vector2.RIGHT, 5, 0.0).is_equal_approx(Vector3.ONE), "%s leaves the hands" % id)
		var last := Vector3.ZERO
		for k in 950:
			var p := SkyLanterns.at(item, Vector3.ZERO, Vector2.RIGHT, 5, k * 0.1)
			_check(p.distance_to(last) < 0.5, "%s never jumps" % id)
			last = p
		ends.append(last)
		_check(last.x > 20.0 and last.x > absf(last.z) * 4.0, "%s goes with the wind: %s" % [id, last])
		_check(SkyLanterns.at(item, Vector3.ZERO, Vector2.RIGHT, 5, 9.0, 3.0).y < 0.0, "a wet one is on the ground")
	_check(ends[0].y > ends[1].y and ends[1].y > ends[2].y and ends[2].y > 2.0, "the dome highest, the box lowest: %s" % [ends])
	_check(ends[0].x > ends[1].x and ends[1].x > ends[2].x, "and the dome the farthest")
	_check(SkyLanterns.lasts(-1.0) == SkyLanterns.BURNS and SkyLanterns.lasts(3.0) == 3.0 + SkyLanterns.WET_FALLS, "how long it is in the air")


## Only a lantern, only under the open sky, only with nothing but a written note in it.
func _test_let_go() -> void:
	var w := _shore()
	var clock := Clock.new()
	clock.world = w
	var who := _writer(DOME)
	who.inventory.add("resources:stone", 1)
	for i: int in [1, 2, 9999, -1]:
		_check(SkyLanterns.let_go(who, i, w, clock) == [], "slot %d holds no lantern, nor does the hand" % i)
	w.set_cell(16, 5, 16, Mat.STONE)
	_check(SkyLanterns.let_go(who, 0, w, clock) == [] and who.inventory.count(DOME) == 1, "under a roof it stays")
	w.set_cell(16, 5, 16, Mat.AIR)
	var bag = who.inventory.open(0)
	bag.slots[0] = Inventory.stack("resources:stone", 1)
	who.inventory.close(0, bag)
	_check(SkyLanterns.let_go(who, 0, w, clock) == [], "with a stone in it too")
	bag.slots[0] = null
	who.inventory.close(0, bag)
	var flight := SkyLanterns.let_go(who, 0, w, clock)
	_check(flight.size() == 6 and flight[0] == DOME and flight[5] == false and who.inventory.count(DOME) == 0, "an empty one goes: %s" % [flight])
	_check(w.sky_post.is_empty(), "and leaves nothing behind")
	who.inventory.add(DOME, 1)
	clock.rain = 1.0
	flight = SkyLanterns.let_go(who, who.inventory.slots.map(func(s: Variant) -> String: return s[0] if s != null else "").find(DOME), w, clock)
	_check(flight.size() == 6 and flight[5] == true, "in the rain it goes too, to get wet")


## One with a note comes down where the wind took it, on dry land, and gives the note; it waits there for its days.
func _test_note() -> void:
	var w := _shore()
	var clock := Clock.new()
	clock.world = w
	var who := _writer(BOX)
	_put_note(who, "Look up")
	var flight := SkyLanterns.let_go(who, 0, w, clock)
	_check(flight.size() == 6 and w.sky_post.size() == 1 and int(w.sky_post[0].by) == SeaPost._id(who), "one with a note is on its way: %s" % [w.sky_post])
	# Over the pond, as if the wind had left it there.
	w.sky_post[0].x = 41
	w.sky_post[0].z = 16
	var saved: Variant = JSON.parse_string(JSON.stringify(SkyLanterns.to_saved(w)))
	SkyLanterns.from_saved(w, saved)
	_check(w.sky_post.size() == 1, "kept in the save")
	SkyLanterns.from_saved(w, [1, {}, {"item": DOME, "text": "x", "by": 1, "x": 0, "z": 0, "due": 0, "until": 0}, saved[0]])
	_check(w.sky_post.size() == 1 and w.sky_post[0].item == FALLEN, "an odd save gives only what is one")
	var actions := WorldActions.new(w, clock, Rules.new())
	SkyLanterns.step(w, clock, actions)
	_check(w.sky_post.size() == 1 and w.drops.is_empty(), "it does not come down before its time")
	clock.day += 1
	SkyLanterns.step(w, clock, actions)
	var found := []
	for key: Vector2i in w.drops:
		found.append_array(w.drops[key])
	_check(w.sky_post.is_empty() and found.size() == 1 and found[0][0] == FALLEN, "then it lies there: %s" % [found])
	var x := floori(found[0][1].x / WorldData.CELL)
	_check(x == 39 or x == 44, "on the dry land nearest: %d" % x)
	var other := Writer.new()
	other.id = 8
	other.inventory.add(FALLEN, 1, 0, null, Inventory.NORMAL, str(found[0][3].text))
	_check(Treasure.open(other, 0, w, null, null), "whoever finds it opens it")
	var notes: Array = other.inventory.slots.filter(func(s: Variant) -> bool: return s != null and Notes.is_note(s[0]))
	_check(notes.size() == 1 and Notes.body_of(notes[0]) == "Look up" and Notes.read(Inventory.text_of(notes[0])).author == "Anna"
		and other.inventory.count(FALLEN) == 0, "and reads what Anna wrote: %s" % [other.inventory.slots])
	# Nobody came: it is gone after its days, and the sea has no part in it.
	var actions_two := WorldActions.new(w, clock, Rules.new())
	clock.day += 30
	actions_two.expire_sacks(clock.now(), [])
	_check(w.drops.values().all(func(d: Array) -> bool: return d.is_empty()) and w.sea_post.is_empty(), "nobody came upon it: gone, not into the sea")
	# So many of one's own, no more.
	for i in SkyLanterns.OWN_MOST:
		w.sky_post.append({"item": FALLEN, "text": "", "by": SeaPost._id(who), "x": 0, "z": 0, "due": INF, "until": INF})
	who = _writer(DOME)
	_put_note(who, "One more")
	_check(SkyLanterns.let_go(who, 0, w, clock) == [] and who.inventory.count(DOME) == 1, "too many with notes: it stays")


## The view: each has its picture till it burns out, a pool for the low ones, no more than POOLS; a steady light.
func _test_view() -> void:
	var w := _shore()
	var clock := Clock.new()
	clock.world = w
	var view := SkyLanternView.new()
	view._ready()
	view.add(["resources:stone", Vector3.ZERO, Vector2.ZERO, 1, "", false])
	_check(view.list.is_empty(), "a stone does not fly")
	for i in SkyLanternView.MOST + 4:
		view.add([BOX, Vector3(16.5 + i % 8, 3.0, 16.5) * WorldData.CELL, Vector2.ZERO, i, "", false])
	_check(view.list.size() == SkyLanternView.MOST, "so many are drawn at once")
	for i in 40:
		view.update(0.05, w, clock, 0.0)
	var pools: Array = view.list.filter(func(l: Dictionary) -> bool: return l.pool != null)
	_check(pools.size() == SkyLanternView.POOLS and view._pools.size() == SkyLanternView.POOLS, "a pool for %d of them" % pools.size())
	# So many have a lamp, each its own, which never leaps to another while its lantern is low.
	var had := {}
	for l: Dictionary in view.list:
		if l.lamp != null:
			had[l.lamp] = l.number
	_check(had.size() == SkyLanternView.LAMPS and view._lamps.size() == SkyLanternView.LAMPS, "%d of them have a lamp" % had.size())
	for i in 200:
		view.update(0.05, w, clock, 0.0)
		for l: Dictionary in view.list:
			if l.lamp != null and had[l.lamp] != l.number:
				_check(false, "a lamp stays with its lantern: %d, then %d" % [had[l.lamp], l.number])
	_check(view._lamps.all(func(lamp: OmniLight3D) -> bool: return not lamp.shadow_enabled), "with no settings no shadow")
	_check(view.glints().is_empty(), "nothing glitters over dry land")
	view.clear()
	view.add([BOX, Vector3(16.5, 3.0, 16.5) * WorldData.CELL, Vector2.ZERO, 3, "plants:dye_yellow", false])
	var last := -1.0
	for i in 400:
		view.update(1.0 / 30.0, w, clock, 0.0)
		var l: Dictionary = view.list[0]
		var strong: float = l.lamp.light_energy if l.lamp != null else 0.0
		if i > 30:
			_check(absf(strong - last) < 0.02, "its light does not flicker: %.3f after %.3f" % [strong, last])
		last = strong
	_check(last > 0.02, "and is there: %.3f" % last)
	view.add([BOX, Vector3(41.5, 3.0, 16.5) * WorldData.CELL, Vector2.ZERO, 3, "", false])
	for i in 60:
		view.update(1.0 / 30.0, w, clock, 0.0)
	_check(view.glints().size() == 1 and view.glints()[0][1] > 0.3, "one over the pond glitters on it: %s" % [view.glints()])
	view.update(SkyLanterns.BURNS, w, clock, 0.0)
	view.update(0.1, w, clock, 0.0)
	_check(view.list.is_empty() and not view._shown.visible, "burnt out, it is gone")
	view.free()
