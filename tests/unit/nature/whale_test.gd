extends "res://tests/unit/test_case.gd"
## The whales (Whales, WhaleMoves; decision 401, backlog 2аг item 10): when one may come and to whom, its passes by a quiet boat and
## the way it leaves, a boat rowed at it, the calf, the ambergris a sperm whale leaves, what a client is told and what a save keeps; and
## what the ambergris is for: a scent that beasts do not see through and one to sleep by.

const Whales := preload("res://src/shared/game/nature/whales.gd")
const Cheats := preload("res://src/server/cheats.gd")
const Moves := preload("res://src/shared/game/nature/whale_moves.gd")
const WhaleBody := preload("res://src/shared/game/nature/whale_body.gd")
const Vessels := preload("res://src/shared/game/placed/vessels.gd")
const WhaleModel := preload("res://src/client/view/models/whale_model.gd")
const WhaleFeel := preload("res://src/client/view/effects/whale_feel.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")

const TICK := 0.1
const SEA := 40


class FakeWorld:
	var sea_level := SEA
	var built := {}
	var ice := false
	var drops := []

	func frozen_at(_x: int, _z: int) -> bool:
		return ice

	func chunk_at(_x: int, _z: int) -> Variant:
		return self

	func add_drop(id: String, at: Vector3, _turn: float, count: int, till := INF) -> Dictionary:
		drops.append([id, at, count, till])
		return {"item": id}


## A sea as deep as `deep` cells, land west of `shore`.
class FakeGen:
	const OCEAN := 7
	var deep := 9
	var shore := -1000000

	func lay_out_apart(x: int, _z: int, w: int, h: int, step: int) -> Dictionary:
		var out := {"feature": [], "water": [], "heights": []}
		for j in w * h:
			var sea: bool = x + (j % w) * step >= shore
			out.feature.append(OCEAN if sea else 0)
			out.water.append(SEA + 1)
			out.heights.append(SEA + 1 - deep if sea else SEA + 4)
		return out


class FakeClock:
	const WEATHERS := [{}]
	const FREE_AIR := -100.0
	const FREE_WIND_DIR := -10.0
	var day := 5.0

	func now() -> float:
		return day

	func days(seconds: float) -> float:
		return seconds / 2400.0

	func season_length() -> float:
		return 7.0


class Rower:
	var id := 1
	var position := Vector3(0.0, 20.5, 0.0)
	var riding := "tools:boat"
	var view_half := Vector2(9.0, 20.0)
	var dead := false
	var said := []

	func say(text: String) -> void:
		said.append(text)

	func is_dead() -> bool:
		return dead


var _told := []


func run() -> void:
	_test_when()
	_test_passes()
	_test_far()
	_test_rowed_at()
	_test_calf()
	_test_ambergris()
	_test_record()
	_test_saved()
	_test_moves()
	_test_flukes()
	_test_solid()
	_test_felt()
	_test_scent()
	_test_incense()
	_test_called()


## A whale called by the test page (Cheats): of the kind asked for, one at a time, only to a boat at sea.
func _test_called() -> void:
	var made := _made()
	var s := FakeSession.new()
	s.whales = made[0]
	var who: Rower = made[1]
	who.riding = ""
	Cheats._take_worlds(s, who, {"whale": "sperm"}, 1.0, {})
	_check(s.whales.meeting.is_empty() and who.said == ["[whales_come_to_a_boat_at_deep_sea]"], "none comes ashore, and it is said why")
	who.riding = "tools:boat"
	for odd: Variant in ["shark", 1, false, ["sperm"]]:
		Cheats._take_worlds(s, who, {"whale": odd}, 1.0, {})
	_check(s.whales.meeting.is_empty(), "no whale of a kind there is not")
	Cheats._take_worlds(s, who, {"whale": "sperm"}, 1.0, {})
	_check(s.whales.meeting.get("kind") == "sperm", "the kind asked for comes")
	Cheats._take_worlds(s, who, {"whale": "humpback"}, 1.0, {})
	_check(s.whales.meeting.kind == "sperm" and who.said.size() == 2, "one at a time")


class FakeSession:
	var rules := Rules.new()
	var clock := FakeClock.new()
	var whales


## [the whales over a deep sea, the one rower on it].
func _made(seed_of := 3) -> Array:
	var w := Whales.new()
	w.world = FakeWorld.new()
	w.gen = FakeGen.new()
	w.clock = FakeClock.new()
	w.rng.seed = seed_of
	var who := Rower.new()
	w.players = [who]
	_told = []
	w.swims.connect(_on_swims)
	return [w, who]


func _on_swims(who, w: Dictionary) -> void:
	_told.append([who, Whales.record(w)])


## Runs `w` for `seconds`, `each` called every tick; whether a whale was about at its end.
func _run(w: Whales, seconds: float, each := Callable()) -> bool:
	for i in roundi(seconds / TICK):
		if each.is_valid():
			each.call()
		w.step(TICK)
	return not w.courses.is_empty()


func _test_when() -> void:
	var made := _made()
	var w: Whales = made[0]
	var who: Rower = made[1]
	_check(w.due() and w.out_at_sea(who), "one may come to a boat on the deep sea")
	who.riding = ""
	_check(not w.out_at_sea(who), "not to a swimmer")
	who.riding = "tools:boat"
	w.gen.deep = 3
	_check(not w.out_at_sea(who), "not to shallows")
	w.gen.deep = 9
	w.world.ice = true
	_check(not w.out_at_sea(who), "not under ice")
	w.world.ice = false
	w.world.built[Vector2i(0, 0)] = {1: 1}
	_check(not w.out_at_sea(who), "not where something is built")
	w.world.built.clear()
	w.last = w.clock.now()
	w.clock.day += Whales.REST * 7.0 - 0.1
	_check(not w.due(), "not again before its rest is over")
	w.clock.day += 0.2
	_check(w.due(), "and then again")
	# How long one waits for it: a boat out at sea, day after day.
	var waits := 0.0
	for i in 60:
		w.call_off()
		w.last = -1.0
		while w.meeting.is_empty():
			w._look()
			waits += w.clock.days(Whales.LOOK_EVERY)
	_check(absf(waits / 60.0 - Whales.SOON) < 0.6, "about %.1f days at sea before one comes: %.2f" % [Whales.SOON, waits / 60.0])


func _test_passes() -> void:
	var made := _made()
	var w: Whales = made[0]
	var who: Rower = made[1]
	w.begin(who, "humpback")
	var acts := []
	var nearest := INF
	var ends := 0.0
	while not w.meeting.is_empty() and ends < 400.0:
		w.step(TICK)
		ends += TICK
		for c in w.courses:
			if c.size == Whales.SIZE:
				if not c.acts[0][0] in acts:
					acts.append(c.acts[0][0])
				nearest = minf(nearest, Whales.nearest(c, c.age * c.pace, Vector2.ZERO).length())
	_check(acts.size() == 3 and acts[0] == Moves.BREATH and acts[1] == Moves.UNDER and acts[2] in [Moves.DIVE, Moves.LEAP],
		"it goes by, looks from beneath and leaves: %s in %.0f s" % [acts, ends])
	_check(nearest < 9.0, "right by the boat: %.1f" % nearest)
	_check(w.met(who) == [] and w.last == w.clock.now() and w.last_kind == "humpback", "and it is over: %s" % [w.last])
	_check(_told.size() >= 3 and _told[0][0] == who, "the client is told of each pass")


func _test_far() -> void:
	var made := _made()
	var w: Whales = made[0]
	var far := Rower.new()
	far.id = 2
	far.position.x = 900.0
	w.players.append(far)
	w.begin(made[1], "humpback")
	_run(w, 20.0)
	_check(_told.size() > 0 and _told.all(func(t: Array) -> bool: return t[0] == made[1]), "one far off is told nothing")
	var met := false
	for i in 400:
		w.step(TICK)
		met = met or w.met(made[1]) == ["humpback"]
	_check(met and w.met(far).is_empty(), "who was by has met it, the one far off has not")
	# With a shore all round it nothing comes, and the rest is not begun.
	made = _made()
	w = made[0]
	w.gen.shore = 10
	w.begin(made[1], "humpback")
	_check(not _run(w, 60.0) and w.meeting.is_empty() and w.last < 0.0, "no way through land")


func _test_rowed_at() -> void:
	var made := _made()
	var w: Whales = made[0]
	var who: Rower = made[1]
	w.begin(who, "humpback")
	while w.courses.is_empty() or not Whales._is_up(w.courses[0], w.courses[0].age * w.courses[0].pace):
		w.step(TICK)
	var till: float = w.courses[0].till
	var acts := []
	var row := func() -> void:
		if not w.courses.is_empty():
			var c: Dictionary = w.courses[0]
			acts.append(c.acts[0][0])
			var to := Whales.nearest(c, c.age * c.pace, Vector2(who.position.x, who.position.z)) - Vector2(who.position.x, who.position.z)
			who.position += Vector3(to.x, 0.0, to.y).normalized() * 2.5 * TICK
	_run(w, 8.0, row)
	_check(w.meeting.is_empty() or w.meeting.shy, "one rowed at is scared")
	_check(w.courses.is_empty() or w.courses[0].till < till, "and sinks away sooner")
	_run(w, 60.0)
	_check(w.meeting.is_empty() and not Moves.UNDER in acts and not Moves.LEAP in acts, "and does not come back")


func _test_calf() -> void:
	var with := 0
	for i in 40:
		var made := _made(i)
		var w: Whales = made[0]
		w.begin(made[1], "humpback" if i < 30 else "sperm")
		_run(w, 10.0)
		if w.courses.size() == 2:
			_check(i < 30 and w.courses[1].size < w.courses[0].size, "a calf goes with a humpback")
			with += 1
	_check(with > 3 and with < 20, "now and then a calf: %d of 30" % with)


func _test_ambergris() -> void:
	var left := 0
	for i in 20:
		var made := _made(100 + i)
		var w: Whales = made[0]
		w.begin(made[1], "sperm")
		w.meeting.legs = ["leave"]
		_run(w, 45.0)
		for d: Array in w.world.drops:
			_check(d[0] == Whales.left_by_whale() and d[2] == 1 and is_equal_approx(d[1].y, (SEA + 1) * WorldData.CELL) and d[3] == w.clock.now() + Whales.FLOATS,
				"a lump floats up: %s" % [d])
		_check(w.world.drops.size() <= 1, "one at the most")
		left += w.world.drops.size()
	_check(left >= 7 and left < 20, "not after every dive: %d of 20" % left)
	var made := _made()
	made[0].begin(made[1], "humpback")
	made[0].meeting.legs = ["leave"]
	_run(made[0], 45.0)
	_check(made[0].world.drops.is_empty(), "a humpback leaves none")


func _test_record() -> void:
	var made := _made()
	var w: Whales = made[0]
	for leg: String in ["pass", "calf", "under", "dive", "leap"]:
		var c := w.course("humpback", 10.0, 0.3, leg)
		c.merge({"id": 4, "age": 1.5})
		var r := Whales.record(c)
		var back := Whales.from_record(r)
		_check(not back.is_empty() and back.kind == "humpback" and is_equal_approx(back.till, c.till) and back.acts.size() == c.acts.size(), "%s is told whole" % leg)
		var there: Dictionary = Moves.state(c, 9.0)
		var here: Dictionary = Moves.state(back, 9.0) if not back.is_empty() else {}
		_check(here.get("spine", PackedVector4Array()).size() == Moves.NODES and here.spine[4].distance_to(there.spine[4]) < 0.01, "and swims the same")
		for i in r.size():
			for bad: Variant in [null, "x", NAN, INF, -1.0e9, [], {}]:
				var broken := r.duplicate()
				broken[i] = bad
				if i == 1 and bad is String or i == 0:
					continue
				_check(Whales.from_record(broken).is_empty(), "%s for part %d is refused" % [bad, i])
	for bad: Variant in [null, 3, [], [1, 2, 3]]:
		_check(Whales.from_record(bad).is_empty(), "%s is no whale" % [bad])


func _test_saved() -> void:
	var made := _made()
	var w: Whales = made[0]
	_check(w.to_saved() == [], "nothing to save before the first")
	w.last = 4.5
	w.last_kind = "sperm"
	var other: Whales = _made()[0]
	other.from_saved(JSON.parse_string(JSON.stringify(w.to_saved())))
	_check(other.last == 4.5 and other.last_kind == "sperm", "the last one is kept")
	for bad: Variant in [null, 1, [], ["a", "b"], [1.0], [NAN, "sperm"]]:
		other = _made()[0]
		other.from_saved(bad)
		_check(other.last < 0.0, "%s is left out" % [bad])


## The spine at every moment: finite, no longer or shorter than the body, and moving without a jump.
func _test_moves() -> void:
	var w: Whales = _made()[0]
	for kind: String in Whales.KINDS:
		for leg: String in ["pass", "under", "dive", "leap"]:
			var c := w.course(kind, 10.0, 0.4, leg)
			var was := PackedVector4Array()
			var jump := 0.0
			var ok := true
			var top := -INF
			var t := 0.0
			while not Moves.over(c, t):
				var pts: PackedVector4Array = Moves.state(c, t).spine
				for i in pts.size():
					ok = ok and pts[i].is_finite()
					top = maxf(top, pts[i].y)
					if was.size() == pts.size():
						jump = maxf(jump, Vector3(pts[i].x, pts[i].y, pts[i].z).distance_to(Vector3(was[i].x, was[i].y, was[i].z)))
				was = pts
				t += 0.1
			_check(ok and jump < 5.0, "%s, %s: smooth (%.2f)" % [kind, leg, jump])
			_check(top > 8.0 if leg == "leap" else leg == "dive" or top < 3.0, "%s, %s: as high as it should be (%.1f)" % [kind, leg, top])
		_check(WhaleModel.KINDS[kind].length / 16.0 == Moves.LONG[kind], "%s: the drawn one is as long" % kind)


## The perfume: rubbed on it hides one from a beast that hunts, till it wears off.
## Where the water runs off its flukes: their hind edge, wherever the tail is held.
func _test_flukes() -> void:
	var spine := PackedVector4Array()
	for i in 17:
		spine.append(Vector4(-i, 5.0, 0.0, 0.0))
	var long: float = WhaleModel.KINDS.humpback.length / 16.0
	var middle := WhaleModel.fluke_at("humpback", spine, Vector2.RIGHT, Vector2.ZERO, 1.0, 0.0)
	_check(absf(middle.x + 16.0) < 0.5 and absf(middle.y - 5.0) < 0.001 and absf(middle.z) < 0.001, "the middle of a level tail is at its end (%s)" % middle)
	var right := WhaleModel.fluke_at("humpback", spine, Vector2.RIGHT, Vector2.ZERO, 1.0, 1.0)
	var left := WhaleModel.fluke_at("humpback", spine, Vector2.RIGHT, Vector2.ZERO, 1.0, -1.0)
	_check(right.z > 1.0 and absf(right.z + left.z) < 0.001 and right.z < long, "its tips lie as far out on both sides (%s, %s)" % [left, right])
	_check(WhaleModel.fluke_at("humpback", spine, Vector2.RIGHT, Vector2(-0.9, 0.0), 1.0, 0.5).y > 5.1, "flukes turned up have their edge over the tail")


## Nobody goes through a whale: not a boat rowed at it, not a swimmer, and one that comes up against a boat puts it aside. One deep under
## a keel, and flukes held high over it, are in nobody's way.
func _test_solid() -> void:
	const WIDE := 120
	var land := WorldData.new(8, Vector2i(WIDE, WIDE))
	for z in WIDE:
		for x in WIDE:
			land.set_cell(x, 0, z, Mat.STONE)
			for y in range(1, 4):
				land.set_cell(x, y, z, Mat.WATER)
	var middle := Vector2(WIDE, WIDE) * 0.5 * WorldData.CELL
	var sea := (3.0 + WorldData.WATER_TOP) * WorldData.CELL
	var w: Whales = _made()[0]
	for kind: String in Whales.KINDS:
		# A small one, lying along x with its back out, its middle in the middle of the sea.
		var c := w.course(kind, 3.0, 0.0, "pass")
		c.bend = 0.0
		var up: float = c.acts[0][1] + 0.4 * c.length
		c.at = middle - Vector2(up - 0.45 * c.length, 0.0)
		c.age = up / Moves.pace_of(c)
		var half := _half_at(c, middle)
		_check(half > 0.8, "%s: its back is out (%.2f)" % [kind, half])
		for afloat: bool in [true, false]:
			var who := "%s, %s" % [kind, "a boat" if afloat else "a swimmer"]
			var body := _body(land, afloat)
			body.whales = [c]
			var at := Vector3(middle.x, sea, middle.y + 9.0)
			body.move_input = Vector2(0.0, -1.0)
			for i in 60 * 8:
				at = body.step(at, 1.0 / 60.0, false)
			_check(at.z > middle.y + half + Body.WHALE_GAP and at.z < middle.y + half + 3.0, "%s comes up to its side and no farther (%.2f, half %.2f)" % [who, at.z - middle.y, half])
			body.whales = []
			for i in 60 * 8:
				at = body.step(at, 1.0 / 60.0, false)
			_check(at.z < middle.y - 1.0, "%s goes on once it is gone" % who)
		# Where its back goes under before it and behind it, no more of a hull lies over what is out than at its side.
		for end: float in [1.0, -1.0]:
			var body := _body(land, true)
			body.whales = [c]
			body.heading = -PI * 0.5 * end
			var at := Vector3(middle.x + end * 20.0, sea, middle.y + 0.1)
			body.move_input = Vector2(-end, 0.0)
			var over := 0.0
			for i in 60 * 10:
				at = body.step(at, 1.0 / 60.0, false)
				for along: float in [-body.hull.y, 0.0, body.hull.y]:
					var q := Vector2(at.x, at.z) + Vector2(sin(body.heading), cos(body.heading)) * along * WorldData.CELL
					over = maxf(over, WhaleBody.off([c], q, 0.0, -0.05, 1.2).length())
			_check(over < 0.15, "%s: a boat rowed at its %s stops before it (%.2f over it)" % [kind, "head" if end > 0.0 else "tail", over])
		# It comes at one who lies still, from every side of its way.
		for aside: float in [-1.5, -0.2, 0.0, 0.9]:
			for afloat: bool in [true, false]:
				var body := _body(land, afloat)
				var go := c.duplicate()
				go.at = middle - Vector2(c.acts[0][1] + 0.2 * c.length, aside)
				go.age = 0.0
				body.whales = [go]
				var at := Vector3(middle.x, sea, middle.y)
				var in_it := 0.0
				var step := 0.0
				while not Moves.over(go, go.age):
					go.age += 1.0 / 30.0
					var was := at
					at = body.step(at, 1.0 / 30.0, false)
					step = maxf(step, Vector2(at.x - was.x, at.z - was.z).length())
					in_it = maxf(in_it, WhaleBody.off(body.whales, Vector2(at.x, at.z), 0.0, -0.3, 0.5).length())
				_check(in_it < 0.4 and step < 0.35 and at != Vector3(middle.x, sea, middle.y),
					"%s, %s %.1f off its way: put aside smoothly (in it %.2f, a step %.2f)" % [kind, "a boat" if afloat else "a swimmer", aside, in_it, step])
		var deep := w.course(kind, 10.0, 0.0, "under")
		deep.at = middle - Moves.ground(deep, deep.meets)
		var most := 0.0
		deep.age = 0.0
		while not Moves.over(deep, deep.age):
			most = maxf(most, WhaleBody.off([deep], middle, 1.05, -Body.HULL_DEEP, Body.HULL_HIGH).length())
			deep.age += 0.1
		_check(most == 0.0, "%s: one that goes by right beneath leaves the boat alone (%.2f)" % [kind, most])
	_check(WhaleBody.off([], middle, 0.5, 0.0, 1.0) == Vector2.ZERO, "no whales, nothing in the way")
	for kind: String in Whales.KINDS:
		var drawn: Array = WhaleModel.KINDS[kind].fluke
		_check(drawn[1] == WhaleBody.FLUKES[kind][0] and drawn[3] == WhaleBody.FLUKES[kind][1], "%s: its flukes are as wide as they are drawn" % kind)


func _body(land: WorldData, afloat: bool) -> Body:
	var body := Body.new()
	body.world = land
	if afloat:
		body.vessel = 1.0
		body.hull = Vessels.hull_of("tools:boat")
	return body


## How far from its middle line the whale of course `c` is solid at the water, abreast of `p`.
func _half_at(c: Dictionary, p: Vector2) -> float:
	var half := 0.0
	while half < 20.0 and WhaleBody.off([c], p + Vector2(0.0, half + 0.01), 0.0, -0.3, 1.2) != Vector2.ZERO:
		half += 0.05
	return half


## The song is felt as a low tremble as long as it sounds, fainter from afar; a browser, which has no strength, gets short pulses.
func _test_felt() -> void:
	for v in WhaleFeel.SONGS.size():
		var near: Array = WhaleFeel.song_steps(v, 1.0, 1.0)
		var far: Array = WhaleFeel.song_steps(v, 1.0, 0.4)
		var web: Array = WhaleFeel.song_steps(v, 1.0, 1.0, true)
		var long := 0
		for ms: int in near[0]:
			long += ms
		_check(near[0].size() % 2 == 1 and near[0].size() < Vibration.WEB_MOST and near[1].size() == (near[0].size() + 1) / 2 and long > 2500 and long < 5600
			and near[0].min() > 0, "song %d is felt while it is heard (%d ms)" % [v, long])
		_check(near[1].max() < 0.31 and far[1].max() < near[1].max(), "quietly, and fainter from afar (%s, %s)" % [near[1].max(), far[1].max()])
		_check(range(0, web[0].size(), 2).all(func(i: int) -> bool: return web[0][i] <= 32), "in a browser by short pulses")
	var clicks: Array = WhaleFeel.click_steps(1.0, 1.0)
	_check(clicks[0].size() % 2 == 1 and clicks[0].size() < Vibration.WEB_MOST and clicks[0][1] > clicks[0][-2], "the clicks quicken")
	for id: String in WhaleFeel.REACH:
		_check(Vibration.PATTERNS.has(id) and WhaleFeel.near_of(id, 0.0) == 1.0 and WhaleFeel.near_of(id, 100.0) == 0.0, "%s is felt near, not from far away" % id)


func _test_scent() -> void:
	var id := ""
	for i: String in Items.IDS:
		if Items.get_item(i).get("masks", 0.0) > 0.0:
			id = i
	_check(id != "", "there is a scent to rub on")
	var v := Vitals.new()
	v.masked = 10.0
	v.step(4.0, 0.0, false)
	_check(is_equal_approx(v.masked, 6.0), "it wears off: %s" % v.masked)
	var other := Vitals.new()
	other.from_dict(JSON.parse_string(JSON.stringify(v.to_dict())))
	_check(is_equal_approx(other.masked, 6.0), "it is saved")
	other.from_dict({"masked": 1.0e9})
	_check(other.masked == Vitals.MASKED_MOST, "and never more than the longest")


## The incense: a light by the sleeper gives the longer rested morning.
func _test_incense() -> void:
	var v := Vitals.new()
	v.slept_well = 1.0
	v.scented = true
	v.wake_rested(100.0)
	_check(is_equal_approx(v.rested, 100.0 * Vitals.SCENTED) and not v.scented, "twice as long")
	v.slept_well = 1.0
	v.scented = true
	v.purred = true
	v.wake_rested(100.0)
	_check(is_equal_approx(v.rested, 100.0 * Vitals.SCENTED), "with a cat too, no more")
	_check(not Warmth.scented(null, Vector3.ZERO), "nothing burns where nothing stands")
