extends "res://tests/unit/test_case.gd"
## What the jungle gives (backlog 2х item 3, the user's picks 1А–5А, 2026-12-22): its trees and the little cocoa trees
## grow there alone, the pods come off by hand; mahogany's hardness (Trees `hardness`): an iron axe the least; the cup
## for a hevea's sap (Taps): where it hangs, a cup a tree, how it fills, is emptied, saved, falls with its tree. What is
## made of it: rubber boots (`wade_walk`), a swimming vest (`buoys`), a tall clock (`strikes`), the ball (Balls,
## BallRoll): how it rolls, bounces, where it comes to rest, who kicks it. The kick told to the clients is in
## net_requests_test.gd.

const Taps := preload("res://src/shared/game/placed/taps.gd")
const Balls := preload("res://src/shared/game/placed/balls.gd")
const BallRoll := preload("res://src/shared/game/placed/ball_roll.gd")
const Gathering := preload("res://src/client/game/gathering.gd")
const WayWords := preload("res://src/client/ui/book/way_words.gd")

const CUP := "tools:latex_cup"
const LATEX := "plants:latex"
const BALL := "tools:rubber_ball"
const CELL := WorldData.CELL


func run() -> void:
	_test_grow()
	_test_pods()
	_test_told()
	_test_cocoa()
	_test_boots()
	_test_vest()
	_test_clock()
	_test_mahogany()
	_test_cup()
	_test_cup_falls()
	_test_roll()
	_test_kick()
	_test_ball_rests()


## A flat world of earth, its ground at y 2 (the cells 0 to 2 solid), all its chunks made.
func _ground(size := 48) -> WorldData:
	var w := WorldData.new(40, Vector2i(size, size))
	for z in size:
		for x in size:
			w.set_cell(x, 0, z, Mat.STONE)
			for y in [1, 2]:
				w.set_cell(x, y, z, Mat.DIRT)
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	return w


class Walker extends Survivor:
	var id := 0


## The new trees and the cocoa grow in the jungle alone. They came with bundles a world begun before them has (one with
## trees or bushes of its own never joins it, Mods.ADDITIVE), so its jungle not walked yet has them too.
func _test_grow() -> void:
	for id: String in ["plants:hevea", "plants:mahogany", "plants:cocoa"]:
		var tree := id != "plants:cocoa"
		var lands := []
		for b: Dictionary in Biomes.RECORDS:
			if float(b.get("trees" if tree else "bushes", {}).get(id, 0.0)) > 0.0:
				lands.append(b.id)
		_check(lands == ["biomes:jungle"], "%s grows in the jungle alone: %s" % [id, str(lands)])
		var bundle := str(Content.find("trees" if tree else "bushes", id).get("bundle", ""))
		_check(bundle == ("plants/ceiba" if tree else "plants/banana"), "%s is in a bundle older worlds have: %s" % [id, bundle])


## Cocoa pods come off the little tree by a bare hand in summer and autumn, none in winter and spring, and a shovel digs
## the tree up to be planted by a house.
func _test_pods() -> void:
	var w := _ground()
	var actions := _actions(w)
	var b: Dictionary = Bushes.TYPES[Bushes.index("plants:cocoa")]
	var cell := Vector3i(24, 3, 24)
	w.add_bush(cell, Bushes.index("plants:cocoa"))
	var who := Who.new()
	who.position = (Vector3(cell) + Vector3(0.5, 0.0, 1.5)) * CELL
	var got := []
	for season in 4:
		actions.clock.season = season
		got.append(actions.ripe(cell, b))
	_check(got == [false, true, true, false], "pods hang in summer and autumn: %s" % str(got))
	actions.clock.season = 1
	_check(actions.gather(who, {"bush": cell}), "a bare hand takes them off")
	var n: int = who.inventory.count("plants:cocoa_pod")
	_check(n >= int(b.fruit_count[0]) and n <= int(b.fruit_count[1]) and w.bushes.has(cell) and not actions.ripe(cell, b),
		"%d of them, the tree stands" % n)
	who.item = "tools:flint_shovel" if Items.has("tools:flint_shovel") else Items.with_tool("shovel")
	_check(actions.gather(who, {"bush": cell}) and not w.bushes.has(cell) and _lying(w, "plants:cocoa_bush") + who.inventory.count("plants:cocoa_bush") == 1,
		"a shovel digs it up whole")
	_check(Items.get_item("plants:cocoa_bush").plant == "plants:cocoa", "to be planted anywhere")


## How many of item `id` lie on the ground of world `w`.
static func _lying(w: WorldData, id: String) -> int:
	var n := 0
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == id:
				n += WorldActions.count(d)
	return n


## The knowledge book sends one who lacks them to the jungle, and to its trees by the way each gives (WayWords.hint).
func _test_told() -> void:
	var k := Knowledge.new()
	k.from_dict({"seen": ["resources:branch"]})
	var jungle := Lang.t(Content.find("biomes", "biomes:jungle").title)
	for told: Array in [["plants:cocoa_pod", "[way_gather_s]"], [LATEX, "[way_tap_s]"], ["plants:ceiba_pod", "[way_gather_s]"],
			["plants:mahogany_log", "[way_fell_s]"]]:
		var said := WayWords.hint(told[0], k)
		_check(said.begins_with(Lang.t(told[1]).get_slice("%", 0)) and said.ends_with("(%s)" % jungle), "%s: %s" % [told[0], said])


## Hot cocoa, with milk or without, warms longer than any other drink or dish; chocolate feeds nearly as roast meat, never spoils and drives a
## little sleep off, more than none though the body is not sleepy.
func _test_cocoa() -> void:
	var cocoa := Items.warms_time("plants:hot_cocoa")
	for id: String in Items.IDS:
		if id in ["plants:hot_cocoa", "animals:milk_cocoa"]:
			_check(Items.warms_time(id) == cocoa, "%s warms as long as any cocoa" % id)
		else:
			_check(Items.warms_time(id) < cocoa, "%s warms no longer than hot cocoa" % id)
	_check(Items.spoils("plants:chocolate") <= 0.0, "chocolate never spoils")
	var ch := _walker(_ground(), Vector3i(24, 3, 24))
	ch.inventory.add("plants:chocolate", 3)
	ch.vitals.satiety = 50.0
	ch.vitals.energy = 40.0
	_check(ch.eat(0) and is_equal_approx(ch.vitals.satiety, 50.0 + Items.food("plants:chocolate"))
		and is_equal_approx(ch.vitals.energy, 40.0 + Items.wakes("plants:chocolate")), "it feeds and wakes up a little")
	ch.vitals.energy = Vitals.MAX
	_check(ch.eat(0), "and is eaten rested too")
	ch.vitals.satiety = Vitals.MAX
	ch.vitals.energy = 40.0
	_check(not ch.eat(0) and is_equal_approx(ch.vitals.energy, 40.0) and ch.inventory.count("plants:chocolate") == 1, "but not on a full belly")


## A character with a body in world `w`, standing on cell `cell`, `worn` on.
func _walker(w: WorldData, cell: Vector3i, worn := {}) -> Walker:
	var ch := Walker.new()
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.body.world = w
	ch.world = w
	ch.at = (Vector3(cell) + Vector3(0.5, 0.0, 0.5)) * CELL
	ch.inventory.gear = worn
	return ch


## Water `deep` cells deep over the whole of a flat world, its bottom at the top of y 0.
func _water(deep: int) -> WorldData:
	var w := _flat(24)
	for z in 24:
		for x in 24:
			for y in range(1, deep + 1):
				w.set_cell(x, y, z, Mat.WATER)
	return w


## How far (cells) one with `worn` on goes in a second over the middle of `w`.
func _run(w: WorldData, worn := {}, level := 1) -> float:
	var ch := _walker(w, Vector3i(4, level, 12), worn)
	ch.fit_worn(ch.body)
	var from := _push(ch.body, ch.at / CELL, Vector2.ZERO, 0.5)
	return _push(ch.body, from, Vector2(1, 0), 1.0).x - from.x


func _test_boots() -> void:
	var boots := {"feet": "tools:rubber_boots"}
	var dry := _run(_flat(24))
	var shallow := _water(1)
	var bare := _run(shallow)
	var shod := _run(shallow, boots)
	_check(bare < dry * 0.75, "a cell of water slows the feet (%.2f of the pace)" % (bare / dry))
	_check(shod > dry * 0.9 and shod < dry, "in rubber boots it hardly does (%.2f of the pace)" % (shod / dry))
	_check(is_equal_approx(_run(_flat(24), boots), dry), "on dry ground they are like any boots")
	_check(is_equal_approx(_run(_water(4), boots, 4), _run(_water(4), {}, 4)), "nor do they help to swim")
	var body := Body.new()
	_check(body._pace(0.5, true) < Body.SPEED * 0.6, "a bog holds the feet")
	body.wade_grip = Items.get_item("tools:rubber_boots").wade_walk
	_check(body._pace(0.5, true) > Body.SPEED * 0.9, "but not in rubber boots")


func _test_vest() -> void:
	var deep := _water(6)
	var vest := {"body": "tools:swim_vest"}
	var heights := []
	for worn in [{}, vest]:
		var ch := _walker(deep, Vector3i(12, 4, 12), worn)
		ch.fit_worn(ch.body)
		var at := _push(ch.body, ch.at / CELL, Vector2.ZERO, 3.0)
		_check(ch.body.swimming, "in deep water one swims%s" % (" in a vest too" if worn == vest else ""))
		heights.append(at.y)
	_check(is_equal_approx(heights[1] - heights[0], Body.BUOYED), "a vest holds one up higher in the water")
	# Where one stands with the head out the vest does not lift them off the feet.
	var wade := _water(1)
	var waders := _walker(wade, Vector3i(12, 1, 12), vest)
	waders.fit_worn(waders.body)
	var stood := _push(waders.body, waders.at / CELL, Vector2.ZERO, 1.0)
	_check(not waders.body.swimming and is_equal_approx(stood.y, 1.0), "in a cell of water one stands in it, not swims")
	var costs := []
	var hurts := []
	for worn in [{}, vest]:
		var ch := _walker(deep, Vector3i(12, 4, 12), worn)
		ch.update(0.01)
		ch.vitals.stamina = 50.0
		ch.body.swimming = true
		var before: float = ch.vitals.stamina
		ch.update(0.5)
		costs.append(before - ch.vitals.stamina)
		ch.vitals.stamina = 0.0
		var hp: float = ch.vitals.health
		for i in 4:
			ch.body.swimming = true
			ch.vitals.stamina = 0.0
			ch.update(0.5)
		hurts.append(hp - ch.vitals.health)
	_check(costs[0] > 0.0 and absf(costs[1] / costs[0] - (1.0 - Items.get_item("tools:swim_vest").buoys)) < 0.02,
		"swimming in it takes a quarter of the strength (%.2f, %.2f)" % costs)
	_check(hurts[0] > 0.0 and hurts[1] <= 0.0, "with no strength left one drowns, but not in a vest (%.1f, %.1f)" % hurts)


func _test_clock() -> void:
	_check(Placed.is_clock({"item": "tools:tall_clock"}) and not Placed.is_clock({"item": "tools:sundial"}), "a tall clock is a clock")
	var was := Lang.code
	Lang.use("en")
	var c := Clock.new()
	c.clouds = 1.0
	c.time_of_day = 1.0 / 24.0
	_check(Gathering.clock_reading(c) == "The clock shows 1:00", "it tells the hour at night under clouds: %s" % Gathering.clock_reading(c))
	c.time_of_day = (15.0 + 37.0 / 60.0) / 24.0
	_check(Gathering.clock_reading(c) == "The clock shows 15:35", "and the minutes by fives")
	if was != "":
		Lang.use(was)
	else:
		Lang.drop()
		Lang.code = ""


## A grown tree of species `id` in the middle of ground `w`: its column.
func _grown(w: WorldData, id: String, col := Vector2i(24, 24)) -> Vector2i:
	Growth.place(w, col.x, 3, col.y, Trees.index(id))
	return col


func _actions(w: WorldData) -> WorldActions:
	var actions := WorldActions.new(w, _placed(w), null)
	actions.clock = Clock.new()
	return actions


func _test_mahogany() -> void:
	var w := _ground()
	var actions := _actions(w)
	var col := _grown(w, "plants:mahogany")
	var foot := Vector3i(col.x, 3, col.y)
	var who := Who.new()
	who.position = (Vector3(foot) + Vector3(0.5, 0.0, 1.5)) * CELL
	for id: String in ["tools:stone_axe", "tools:copper_axe", "tools:bronze_axe"]:
		who.item = id
		who.said.clear()
		_check(actions.chop(who, foot).is_empty() and who.said.size() == 1, "%s does not take mahogany, and it is said" % id)
	var struck := {}
	for id: String in ["tools:iron_axe", "tools:steel_axe"]:
		who.item = id
		actions.chops.clear()
		var n := 0
		while w.trees.has(col) and w.get_cell(foot.x, foot.y + 3, foot.z) == Mat.LOG and n < 200:
			actions.chop(who, foot)
			n += 1
		struck[id] = n
		w = _ground()
		actions = _actions(w)
		_grown(w, "plants:mahogany")
	_check(struck["tools:iron_axe"] < 200 and struck["tools:steel_axe"] < struck["tools:iron_axe"], "iron and steel do: %s blows" % str(struck))
	var soft := _ground()
	_grown(soft, "plants:ceiba")
	who.item = "tools:stone_axe"
	_check(not _actions(soft).chop(who, foot).is_empty(), "a ceiba falls to a stone one")


## A hevea with a cup hung on it by who stands south of it: [world, placed, taps, who, cup].
func _tapped() -> Array:
	var w := _ground()
	var col := _grown(w, "plants:hevea")
	var placed := _placed(w)
	var who := Builder.new()
	who.placed = placed
	who.position = Vector3(col.x + 0.5, 3.0, col.y + 3.5) * CELL
	who.inventory.add(CUP, 2)
	who.inventory.add("tools:flint_knife", 1)
	var taps := Taps.new()
	taps.placed = placed
	taps.clock = Clock.new()
	var done: bool = placed.put_at(who, CUP, Vector3i(col.x, 3, col.y + 1), 40)
	_check(done and placed.cups.size() == 1, "a cup is hung on a hevea: %s" % ", ".join(who.said))
	return [w, placed, taps, who, placed.cups[0] if done else {}]


func _test_cup() -> void:
	var made := _tapped()
	var w: WorldData = made[0]
	var placed: Placed = made[1]
	var taps = made[2]
	var who = made[3]
	var e: Dictionary = made[4]
	if e.is_empty():
		return
	var back: Vector3i = e.cell + Placed.SIDES[e.turn]
	_check(w.trees.has(Vector2i(back.x, back.z)) and w.get_cell(back.x, back.y, back.z) == Mat.LOG and w.blockers.get(e.cell) == [],
		"its back is to the trunk, and it stops nobody")
	who.said.clear()
	_check(not placed.put_at(who, CUP, Vector3i(back.x, 3, back.z + 1), 40) and placed.cups.size() == 1 and who.said.size() == 1,
		"a tree bears one cup: %s" % ", ".join(who.said))
	_check(not placed.take_sap(who, e), "nothing is in it at first")
	taps.run(e, 0.5)
	_check(placed.sap_in(e) == 1, "half a day fills half of it")
	taps.run(e, 5.0)
	_check(placed.sap_in(e) == 2, "it holds two portions")
	_check(placed.take_sap(who, e) and who.inventory.count(LATEX) == 2 and placed.sap_in(e) == 0, "a tap takes them into the bag")
	taps.run(e, 0.6)
	var again := _placed(w)
	again.from_list(placed.to_list())
	_check(again.cups.size() == 1 and is_equal_approx(again.cups[0].sap, 1.2) and again.cups[0].turn == e.turn, "the save keeps it with what is in it")
	# The clock's days run into it, whoever is near.
	taps.step(3.0)
	taps.clock.day += 1
	taps.step(3.0)
	_check(placed.sap_in(e) == 2, "a day of the game fills it")
	# A trunk without sap, and a young hevea, bear none.
	var bare := _ground()
	_grown(bare, "plants:ceiba")
	var other := _placed(bare)
	who.placed = other
	who.said.clear()
	_check(not other.put_at(who, CUP, Vector3i(24, 3, 25), 40) and not who.said.is_empty(), "a ceiba has no sap: %s" % ", ".join(who.said))


func _test_cup_falls() -> void:
	for how in ["felled", "walled in"]:
		var made := _tapped()
		var w: WorldData = made[0]
		var e: Dictionary = made[4]
		if e.is_empty():
			return
		made[2].step(3.0)
		_check(made[1].cups.size() == 1, "a cup on a standing tree hangs")
		if how == "felled":
			Felling.fell(w, Vector3i(24, 3, 24), Vector2(1, 0))
		else:
			w.set_cell(e.cell.x, e.cell.y, e.cell.z, Mat.STONE)
		made[2].step(3.0)
		var lies := 0
		for key: Vector2i in w.drops:
			for d: Array in w.drops[key]:
				lies += int(d[0] == CUP)
		_check(made[1].cups.is_empty() and lies == 1, "%s, it falls to the ground" % how)


## Ball number of a roll from the middle of cell (x, z) of `w` at `way` (cells a second) till it stops: the roll.
func _rolled(w: WorldData, x: int, z: int, way: Vector2, most := 6.0, y := 3.0) -> BallRoll:
	var r := BallRoll.new(w, Vector3(x + 0.5, y, z + 0.5) * CELL, way)
	var t := 0.0
	while r.rolling and t < most:
		r.step(1.0 / 60.0)
		t += 1.0 / 60.0
	return r


func _test_roll() -> void:
	var w := _ground()
	var free := _rolled(w, 10, 10, Vector2(12, 0))
	var far := free.at.x / CELL - 10.5
	_check(not free.rolling and far > 8.0 and far < 14.0 and is_equal_approx(free.at.z / CELL, 10.5) and free.struck.is_empty(),
		"a hard kick sends it about ten cells straight (%.1f)" % far)
	# In long steps and in short ones it goes the same way.
	var slow := BallRoll.new(w, Vector3(10.5, 3.0, 10.5) * CELL, Vector2(12, 0))
	for i in 80:
		slow.step(0.05)
	_check(slow.at.distance_to(free.at) < 0.001, "the server's long steps and a client's short ones end in one place")
	for z in 48:
		w.set_cell(16, 3, z, Mat.STONE)
	var back := _rolled(w, 12, 10, Vector2(12, 0))
	_check(back.at.x / CELL < 14.0 and back.struck.size() == 1, "a wall throws it back (%.1f, %d)" % [back.at.x / CELL, back.struck.size()])
	# Down a step, never up one.
	var step := _ground()
	for z in 48:
		for x in range(20, 48):
			step.set_cell(x, 2, z, Mat.AIR)
	var down := _rolled(step, 17, 10, Vector2(10, 0))
	_check(down.at.x / CELL > 20.0 and is_equal_approx(down.at.y / CELL, 2.0), "it rolls down a step (%s)" % str(down.at / CELL))
	var up := _rolled(step, 23, 10, Vector2(-10, 0), 6.0, 2.0)
	_check(up.at.x / CELL > 20.0 and is_equal_approx(up.at.y / CELL, 2.0), "not up one")
	# The water's edge and a brink stop it.
	var shore := _ground()
	for z in 48:
		for x in range(20, 48):
			for y in [1, 2]:
				shore.set_cell(x, y, z, Mat.WATER)
	_check(_rolled(shore, 17, 10, Vector2(12, 0)).at.x / CELL < 20.0, "it does not go into the water")
	var cliff := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			cliff.set_cell(x, 0, z, Mat.STONE)
			if x < 20:
				for y in range(1, 24):
					cliff.set_cell(x, y, z, Mat.STONE)
	for key: Vector2i in cliff.chunks:
		cliff.chunks[key].final = true
	var brink := _rolled(cliff, 17, 10, Vector2(12, 0), 6.0, 24.0)
	_check(brink.at.x / CELL < 20.0 and is_equal_approx(brink.at.y / CELL, 24.0), "nor over a deep brink")


func _test_kick() -> void:
	var p := Vector3(10.0, 3.0, 10.0)
	var ball := Vector3(10.7, 3.0, 10.0)
	var run := Balls.touch(p, Vector2(8, 0), ball, Vector2.ZERO, 12.0)
	var walk := Balls.touch(p, Vector2(3, 0), ball, Vector2.ZERO, 12.0)
	_check(is_equal_approx(run.x, 12.0) and is_zero_approx(run.y) and walk.x > 3.0 and walk.x < 6.0, "the faster one runs the harder the kick (%s, %s)" % [run, walk])
	var side := Balls.touch(p, Vector2(8, 0), Vector3(10.5, 3.0, 10.5), Vector2.ZERO, 12.0)
	_check(side.x > side.y and side.y > 0.0, "off the foot's side it goes aside")
	for miss: Array in [[Vector2(-8, 0), ball, "one going away from it"], [Vector2(8, 0), Vector3(11.0, 3.0, 10.0), "one a cell from it"],
			[Vector2(8, 0), Vector3(10.7, 5.0, 10.0), "one under it"], [Vector2.ZERO, ball, "one who stands"]]:
		_check(Balls.touch(p, miss[0], miss[1], Vector2.ZERO, 12.0) == Vector2.ZERO, "%s does not kick it" % miss[2])
	_check(Balls.touch(p, Vector2(8, 0), ball, Vector2(12, 0), 12.0) == Vector2.ZERO, "nor does one it runs away from")
	var off := Balls.touch(p, Vector2.ZERO, ball, Vector2(-10, 0), 12.0)
	_check(is_equal_approx(off.x, 10.0 * Balls.SOFT) and is_zero_approx(off.y), "it bounces softly off one who stands")


## A ball on ground `w` at `cell`, by player `by`, and the rule of it: [balls, placed, e].
func _ball(w: WorldData, cell: Vector3i, by := 0) -> Array:
	var placed := _placed(w)
	var balls := Balls.new()
	balls.world = w
	balls.placed = placed
	return [balls, placed, placed.put(BALL, cell, {"by": by})]


## `who` walks from `from` along x at `pace` cells a second for `secs`, the rule of `balls` stepping.
func _walk(balls, who, from: Vector3, pace: float, secs: float) -> void:
	for i in int(secs * 20.0):
		who.at = (from + Vector3(pace * i / 20.0, 0.0, 0.0)) * CELL
		balls.step(0.05, [who])


func _test_ball_rests() -> void:
	var w := _ground()
	var made := _ball(w, Vector3i(14, 3, 10))
	var balls = made[0]
	var placed: Placed = made[1]
	_check(placed.balls.has(Vector3i(14, 3, 10)) and w.blockers.get(Vector3i(14, 3, 10)) == [], "a ball takes its cell and stops nobody")
	var kicks := []
	placed.kicked.connect(func(e: Dictionary, at: Vector3, way: Vector2) -> void: kicks.append([e.cell, at, way]))
	var who := _walker(w, Vector3i(10, 3, 10))
	_walk(balls, who, Vector3(10.0, 3.0, 10.5), 6.0, 0.7)
	_check(kicks.size() == 1 and kicks[0][0] == Vector3i(14, 3, 10) and kicks[0][2].x > 6.0, "who runs into it kicks it (%s)" % str(kicks))
	_check(placed.balls.has(Vector3i(14, 3, 10)), "its record stays while it rolls")
	_walk(balls, who, Vector3(4.0, 3.0, 4.5), 0.0, 3.0)
	var now: Array = placed.balls.keys()
	_check(now.size() == 1 and now[0].x > 18 and now[0].y == 3 and now[0].z == 10 and balls.rolls.is_empty() and placed.things.size() == 1
		and int(placed.balls[now[0]].get("by", -1)) == 0, "then it lies where it came to rest (%s)" % str(now))
	# Not on a bed or a chest: beside it.
	var far: Vector3i = now[0]
	for x in range(-1, 2):
		w.set_cell(24 + x, 2, 24, Mat.BED)
	placed.put("tools:chest", Vector3i(30, 3, 30))
	var e: Dictionary = placed.balls[far]
	var by_bed: Vector3i = balls.resting(e, Vector3(24.5, 3.0, 24.4))
	_check(by_bed.z == 23 and by_bed.y == 3, "it does not come to rest on a bed (%s)" % str(by_bed))
	var by_chest: Vector3i = balls.resting(e, Vector3(30.5, 3.0, 30.5))
	_check(not placed.at(by_chest).get("item", "") == "tools:chest" and placed.bare(by_chest), "nor in another thing (%s)" % str(by_chest))
	# On another's land a stranger kicks it only where they may open doors, its owner everywhere.
	var held = _held(1, Vector2i(4, 4), Vector2i(43, 43))
	for by in [1, 2]:
		var land := _ground()
		var set_down := _ball(land, Vector3i(14, 3, 10), by)
		set_down[1].territory = held
		var stranger := _walker(land, Vector3i(10, 3, 10))
		stranger.id = 2
		_walk(set_down[0], stranger, Vector3(10.0, 3.0, 10.5), 6.0, 0.9)
		_check(set_down[0].rolls.is_empty() == (by == 1), "on player 1's land player 2 kicks %s" % ("no ball of theirs" if by == 1 else "their own ball"))
