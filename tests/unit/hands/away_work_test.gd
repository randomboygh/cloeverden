extends "res://tests/unit/test_case.gd"
## The queue of a character out of the world (AwayWork, Workshop.settle; decision 245, backlog 2ю item 7): what the
## world's running on without them would have made of it is made up for on their return, by the same rules as beside
## them, once.

const AwayWork := preload("res://src/shared/game/player/away_work.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")
const Album := preload("res://src/shared/game/player/album.gd")
const CardDeeds := preload("res://src/shared/game/player/card_deeds.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const Moving := preload("res://src/client/game/moving.gd")

const CORD := "materials:cord"
const FIBER := "resources:fiber"
const AXE := "tools:stone_axe"
const HAT := "tools:fiber_hat"
const BENCH := "tools:workbench"
const KILN := "tools:kiln"
const BRICK := "tools:brick"
## A tick of the server, in seconds.
const TICK := 0.05


## A character with the world and its clock, as a server's player has them; with skills when `skills` is set.
class Crafter extends Who:
	var clock
	var world
	var skills
	var album
	var player_name := "Аня"
	## The workshop, weak, and how many times «Done» rang: for each thing made (Workshop.made) but while the queue
	## catches up (PlayerLink._on_made).
	var shop: WeakRef
	var rang := 0

	func _on_made(_r: Dictionary) -> void:
		if not shop.get_ref().catching_up():
			rang += 1


func run() -> void:
	_test_by_hand()
	_test_once()
	_test_no_absence()
	_test_station()
	_test_fire()
	_test_two_fires()
	_test_bellows()
	_test_parts()
	_test_full_bag()
	_test_skill_and_tools()
	_test_hand()
	_test_deeds()
	_test_paused()
	_test_queued_since()
	_test_long_queue()
	_test_line()
	_test_clock()
	_test_fire_times()


## A crafter's workshop in a land of their own, its chunks ready, the world having run for a while; what they make they
## had before, unless not `knowing`.
func _at_work(skilled := false, rules := Rules.new(), knowing := true) -> Workshop:
	var w := _flat(48)
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	var clock := Clock.new()
	clock.ran = 1000.0
	var placed := _placed(w)
	placed.clock = clock
	var shop := _shop_of(w, clock, placed, rules, skilled)
	for id: String in [FIBER, CORD, AXE, BRICK] if knowing else []:
		shop.knowledge.seen[id] = true
	shop.knowledge.learn(false)
	return shop


func _shop_of(w: WorldData, clock: Clock, placed: Placed, rules, skilled: bool) -> Workshop:
	var who := Crafter.new()
	who.world = w
	who.clock = clock
	who.position = Vector3(20.5, 1.0, 20.5) * WorldData.CELL
	if skilled:
		who.skills = SkillSet.new()
	var shop := Workshop.new(who, placed, rules)
	who.shop = weakref(shop)
	shop.made.connect(who._on_made)
	return shop


## The crafter of `shop` as their save keeps them (ServerStore.record_of).
func _record(shop: Workshop) -> Dictionary:
	var who = shop.who
	return JSON.parse_string(JSON.stringify({"inventory": who.inventory.to_dict(), "crafting": shop.to_dict(),
		"knowledge": shop.knowledge.to_dict(), "skills": who.skills.to_dict() if who.skills != null else {},
		"at": [who.position.x, who.position.y, who.position.z]}))


## The world of `shop` runs on for `secs` with the crafter out of it: its clock counts, its fires burn.
func _run_on(shop: Workshop, secs: float) -> void:
	var left := secs
	while left > 0.0:
		var d := minf(left, 0.25)
		shop.who.clock.ran += d
		shop.placed.step(d)
		left -= d


## The crafter of `rec` (_record) come back to the world of `shop`, their workshop anew, as ServerStore.restore puts it.
func _come_back(shop: Workshop, rec: Dictionary) -> Workshop:
	var back := _shop_of(shop.who.world, shop.who.clock, shop.placed, shop.rules, shop.who.skills != null)
	back.who.inventory.from_dict(rec.inventory)
	back.knowledge.from_dict(rec.knowledge)
	if back.who.skills != null:
		back.who.skills.from_dict(rec.skills)
	back.from_dict(rec.crafting)
	back.settle()
	back.who.position = Vector3(rec.at[0], rec.at[1], rec.at[2])
	back.who.said.clear()
	return back


## The workshop `back` of one come back steps till its queue has caught up (a tick makes up for only so much), the last
## tick worked on as ever; returns how many ticks it took.
func _catch_up(back: Workshop) -> int:
	for i in range(1, 5000):
		back.update(TICK)
		if back._away == null:
			return i
	_check(false, "the queue catches up")
	return 0


## The crafter of `shop` leaves, the world runs on for `secs` and they come back, their queue caught up.
func _away(shop: Workshop, secs: float) -> Workshop:
	var rec := _record(shop)
	_run_on(shop, secs)
	var back := _come_back(shop, rec)
	_catch_up(back)
	return back


## `n` of recipe `id` queued with their materials for it, a tick worked on. What is made at a kiln or a forge is laid into it
## now and never queued (StationLoads): such jobs are those of an older save, finished beside it as they were begun.
func _queue(shop: Workshop, id: String, n: int) -> void:
	var r := Crafting.get_recipe(id)
	for need: String in r.needs:
		shop.who.inventory.add(need, r.needs[need] * n)
	if Workshop.works_alone(r):
		_check(range(n).all(func(_i: int) -> bool: return shop.queue.add(r, shop.who.inventory)), "an older save has %d of %s queued" % [n, id])
	else:
		_check(shop.start(r, n) == n, "%d of %s are queued: %s" % [n, id, Lang.t(shop.why_not(r))])
	shop.update(TICK)


func _test_by_hand() -> void:
	var shop := _at_work(false, Rules.new(), false)
	var cord := Crafting.get_recipe(CORD)
	_queue(shop, CORD, 4)
	# Two whole cords and half of the third.
	var back := _away(shop, float(cord.time) * 2.5 - TICK)
	var who: Crafter = back.who
	_check(who.inventory.count(CORD) == 2 * int(cord.count) and who.inventory.count(FIBER) == 0 and back.queue.jobs.size() == 2,
		"what is made by hand is made while its maker is away: %d cords, %d jobs left" % [who.inventory.count(CORD), back.queue.jobs.size()])
	_check(absf(back.queue.jobs[0].left - (float(cord.time) * 0.5 - TICK)) < 0.011, "the one begun goes on from where it came to: %.3f s left" % back.queue.jobs[0].left)
	_check(who.said.size() == 2 and who.said[0].begins_with("New recipes: ") and who.said[1] == "Made while you were away: Cord ×2" and who.rang == 0,
		"it is told in one line, the last, with no «Done» of each: %s, rang %d" % [who.said, who.rang])
	_check(back.knowledge.knows(Crafting.get_recipe("tools:grass_mat")), "what it teaches is learned as from any other")
	who.said.clear()
	back.update(float(cord.time))
	_check(who.said == ["Done: Cord"] and who.rang == 1 and back.queue.jobs.size() == 1, "then the queue goes on as ever: %s" % [who.said])


## The same seconds are given once, whenever the character leaves again, and none for what was made in the world.
func _test_once() -> void:
	var shop := _at_work()
	var cord := Crafting.get_recipe(CORD)
	_queue(shop, CORD, 10)
	var back := _away(shop, float(cord.time) * 3.0)
	_check(back.who.inventory.count(CORD) == 3, "three made in the time of three: %d" % back.who.inventory.count(CORD))
	back = _away(back, 0.0)
	_check(back.who.inventory.count(CORD) == 3 and back.queue.jobs.size() == 7 and back.who.said.is_empty(), "come back again at once: no more")
	back = _away(back, float(cord.time) * 3.0)
	_check(back.who.inventory.count(CORD) == 6 and back.queue.jobs.size() == 4, "a second absence gives its own time: %d" % back.who.inventory.count(CORD))
	# Left in the middle of catching up: the rest of it is not lost, what was made is not made again.
	var rec := _record(back)
	_run_on(back, float(cord.time) * 2.5)
	var midway := _come_back(back, rec)
	midway.up_to += float(cord.time)
	midway.queue.jobs.pop_front()
	var again := _come_back(midway, _record(midway))
	_catch_up(again)
	_check(again.queue.jobs.size() == 2, "and one left in the midst of it goes on with the rest: %d jobs" % again.queue.jobs.size())


## No absence: a save of before the queue kept its second, one a moment older or newer than the world, an empty queue.
func _test_no_absence() -> void:
	var shop := _at_work()
	_queue(shop, CORD, 3)
	var rec := _record(shop)
	_check(rec.crafting.get("up_to") == 1000.0 and not rec.crafting.has("paused"), "a queue is saved with the second it was worked on: %s" % [rec.crafting.keys()])
	_run_on(shop, 1.5)
	var back := _come_back(shop, rec)
	_catch_up(back)
	_check(back.queue.jobs.size() == 3 and absf(back.queue.jobs[0].left - (2.0 - 2.0 * TICK)) < 0.011 and back.who.said.is_empty(),
		"a moment apart is no absence: %.2f left" % back.queue.jobs[0].left)
	_run_on(shop, 100.0)
	var before := rec.duplicate(true)
	before.crafting.erase("up_to")
	for up_to: Variant in [null, "1000", 5000.0, NAN, INF, -7.0, [1000.0]]:
		before.crafting.up_to = up_to
		back = _come_back(shop, before)
		back.update(TICK)
		_check(back.queue.jobs.size() == 3 and back.who.said.is_empty() and back.up_to == shop.who.clock.ran,
			"with no second to count from (%s) nothing is made, and it counts from now on" % [up_to])
	back = _at_work()
	back.update(TICK)
	_check(not back.to_dict().has("up_to") and back.to_dict().jobs.is_empty(), "an empty queue keeps no second")
	# The world's own seconds do not follow the player into another world (Moving).
	var parts := {"crafting": rec.crafting.duplicate(true)}
	_check(not Moving.carried(parts).crafting.has("up_to") and Moving.carried(parts).crafting.jobs.size() == 3 and parts.crafting.has("up_to"),
		"moving into another world the queue comes, not the seconds of the world left")


## What is made at a station goes on while one stands near that the character may use.
func _test_station() -> void:
	var axe := Crafting.get_recipe(AXE)
	for way: String in ["stands", "taken", "claimed", "far"]:
		var shop := _at_work()
		var bench: Dictionary = shop.placed.put(BENCH, Vector3i(20, 1, 22))
		_queue(shop, AXE, 2)
		var rec := _record(shop)
		_run_on(shop, float(axe.time) * 2.0 + 1.0)
		if way == "taken":
			shop.placed.take_away(bench)
		elif way == "claimed":
			shop.placed.territory = _held(9, Vector2i(14, 14), Vector2i(29, 29))
		elif way == "far":
			rec.at = [2.0, 0.5, 2.0]
		var back := _come_back(shop, rec)
		_catch_up(back)
		var made: int = back.who.inventory.count(AXE)
		_check(made == (2 if way == "stands" else 0) and back.queue.jobs.size() == 2 - made,
			"a workbench that %s: %d axes made" % [way, made])
		if way == "stands":
			continue
		_check(back.who.said.is_empty() and back.up_to == shop.who.clock.ran, "a queue that stood says nothing: %s" % [back.who.said])
		# The time it stood does not come with a station set down later.
		back.placed.territory = null
		if way != "claimed":
			back.placed.put(BENCH, back.who.feet() + Vector3i(0, 0, 2))
		back.update(TICK)
		_check(back.who.inventory.count(AXE) == 0 and back.queue.jobs[0].left > float(axe.time) - 1.0, "with a workbench by it again it goes on from there")


## A kiln (a fire) serves only while it burned.
func _test_fire() -> void:
	var brick := Crafting.get_recipe(BRICK)
	var secs := float(brick.time)
	# [the fuel it burns by, when it is lit again, when the crafter is back (seconds from their leaving)] -> bricks made.
	for c: Array in [[900.0, -1.0, secs * 5.0, 5, "burning all along"], [secs * 2.5, -1.0, secs * 5.0, 2, "burnt down midway"],
			[secs * 1.5, secs * 6.0, secs * 9.5, 3, "lit again by a friend"], [900.0, -1.0, 0.0, 0, "just left"]]:
		var shop := _at_work()
		var kiln: Dictionary = shop.placed.put(KILN, Vector3i(20, 1, 22), {"fuel": c[0]})
		_queue(shop, BRICK, 6)
		var rec := _record(shop)
		if c[1] >= 0.0:
			_run_on(shop, c[1])
			_check(not kiln.lit, "the kiln went out")
			var friend := Who.new()
			friend.inventory.add("resources:branch", 1)
			_check(shop.placed.light(friend, kiln), "and is lit again")
			kiln.fuel = 900.0
			_run_on(shop, c[2] - c[1])
		else:
			_run_on(shop, c[2])
		var back := _come_back(shop, rec)
		_catch_up(back)
		_check(back.who.inventory.count(brick.makes) == c[3] and back.queue.jobs.size() == 6 - int(c[3]),
			"a kiln %s: %d bricks of 6 (%s)" % [c[4], back.who.inventory.count(brick.makes), shop.placed.burned(kiln)])
	# Cold all along: nothing, and nothing for that time once it is lit.
	var shop := _at_work()
	var kiln: Dictionary = shop.placed.put(KILN, Vector3i(20, 1, 22), {"fuel": 900.0})
	_queue(shop, BRICK, 3)
	shop.placed.put_out(kiln)
	var back := _away(shop, 60.0)
	_check(back.queue.jobs.size() == 3 and back.who.said.is_empty(), "a kiln cold all along fires nothing")
	kiln.erase("lit_at")
	kiln.erase("out_at")
	back = _away(back, 60.0)
	_check(back.queue.jobs.size() == 3 and back.who.said.is_empty(), "nor does one of a save that kept no times")
	back.who.inventory.add("resources:branch", 1)
	_check(back.placed.light(back.who, kiln), "it is lit")
	back.update(TICK)
	_check(back.queue.jobs.size() == 3 and is_equal_approx(back.queue.jobs[0].left, secs - 2.0 * TICK), "and the first brick goes on")


## Two fires near: the queue goes on at the one as the other goes out, waits while both are cold, and what is made is as
## good as the best of those that burned.
func _test_two_fires() -> void:
	var shop := _at_work()
	var brick := Crafting.get_recipe(BRICK)
	var a: Dictionary = shop.placed.put(KILN, Vector3i(17, 1, 22), {"fuel": 900.0})
	var b: Dictionary = shop.placed.put(KILN, Vector3i(22, 1, 22), {"fuel": 900.0})
	_queue(shop, BRICK, 9)
	var rec := _record(shop)
	a.lit = false
	a.lit_at = 990.0
	a.out_at = 1010.0
	b.lit_at = 1006.0
	# [the second the queue is at, when the second fire was lit] -> the stretch it goes at one pace.
	for c: Array in [[1000.0, 1006.0, 1000.0, 1006.0, "the first alone, till the second is lit"], [1006.0, 1006.0, 1006.0, 1010.0, "both, till the first goes out"],
			[1010.0, 1006.0, 1010.0, INF, "the second alone"], [1010.0, 1020.0, 1020.0, INF, "neither, till the second is lit"]]:
		shop.up_to = c[0]
		b.lit_at = c[1]
		var place := AwayWork._place(shop, brick)
		_check(place.from == c[2] and place.till == c[3] and place.near == {KILN: true}, "%s: %s" % [c[4], place])
	b.lit = false
	b.out_at = 1015.0
	_check(AwayWork._place(shop, brick).is_empty(), "a fire a broken save says went out before it was lit serves none")
	# Ten seconds at the first, ten at the second, none between and after.
	b.out_at = 1030.0
	shop.who.clock.ran = 2000.0
	var back := _come_back(shop, rec)
	_catch_up(back)
	_check(back.who.inventory.count(brick.makes) == int(20.0 / float(brick.time)) and back.up_to == 2000.0,
		"a fire then another, the seconds between them not worked: %d bricks" % back.who.inventory.count(brick.makes))
	# A campfire cooks plainer than a fireplace.
	var roast := Crafting.get_recipe("animals:roasted_meat")
	_check(shop.quality_cap(roast, {roast.at: true}) < shop.quality_cap(roast, {roast.at: true, "tools:fireplace": true}),
		"the best of the stations that burned sets how good it can be: %d, %d" % [
		shop.quality_cap(roast, {roast.at: true}), shop.quality_cap(roast, {roast.at: true, "tools:fireplace": true})])


func _test_bellows() -> void:
	var bar := Crafting.get_recipe("tools:copper_bar")
	var made := []
	for blown: bool in [false, true]:
		var shop := _at_work()
		shop.placed.put("tools:forge", Vector3i(20, 1, 22), {"fuel": 9000.0})
		if blown:
			shop.placed.put("tools:bellows", Vector3i(22, 1, 22))
		_queue(shop, "tools:copper_bar", 20)
		made.append(_away(shop, float(bar.time) * 10.0).who.inventory.count(bar.makes))
	_check(made[0] == 10 and made[1] == int(10.0 * Items.get_item("tools:bellows").bellows.pace), "bellows beside a forge blow on: %s bars" % [made])


## A thing queued after its parts takes them as it comes first; when they are gone it is cancelled and the rest goes on.
func _test_parts() -> void:
	for gone: bool in [false, true]:
		var shop := _at_work()
		shop.placed.put(BENCH, Vector3i(20, 1, 22))
		for s: Array in [[FIBER, 3], ["resources:flint", 1], ["resources:branch", 2]]:
			shop.who.inventory.add(s[0], s[1])
		_check(shop.start(Crafting.get_recipe(AXE), 1, "", Workshop.PARTS_WITH) == 1 and shop.queue.jobs.size() == 2
			and shop.queue.jobs[1].get("wait", false), "an axe is queued after its cord")
		_queue(shop, CORD, 1)
		var rec := _record(shop)
		_run_on(shop, 60.0)
		var back := _come_back(shop, rec)
		if gone:
			back.who.inventory.remove("resources:flint", 1)
		_catch_up(back)
		var bag: Inventory = back.who.inventory
		if gone:
			_check(back.queue.jobs.is_empty() and bag.count(AXE) == 0 and bag.count(CORD) == 2 and bag.count("resources:branch") == 2
				and back.who.said.size() == 2 and back.who.said[-1] == "Made while you were away: Cord ×2", "its flint gone, the axe is let go, and the cord after it is made: %s" % [back.who.said])
		else:
			_check(back.queue.jobs.is_empty() and bag.count(AXE) == 1 and bag.count(CORD) == 1 and bag.count("resources:flint") == 0
				and back.who.said == ["Made while you were away: Cord ×2, Stone axe"], "its cord made, the axe takes it: %s" % [back.who.said])


## The bag full, what is made goes into a chest near, and with none lies at the feet, alike things of a step in one heap
## (a slow machine catches up in more steps than one, AwayWork.STEP_US).
func _test_full_bag() -> void:
	for chest: bool in [true, false]:
		var shop := _at_work()
		var e: Dictionary = shop.placed.put("tools:chest", Vector3i(20, 1, 23)) if chest else {}
		_queue(shop, CORD, 5)
		while shop.who.inventory.add("resources:stone", 1) == 1:
			pass
		var rec := _record(shop)
		_run_on(shop, 60.0)
		var back := _come_back(shop, rec)
		var steps := _catch_up(back)
		var who: Crafter = back.who
		_check(back.queue.jobs.is_empty() and who.inventory.count(CORD) == 0, "all is made with the bag full")
		if chest:
			_check(e.items.count(CORD) == 5 and who.laid.is_empty()
				and who.said.slice(-2) == ["Laid in: Cord ×5 → Chest", "Made while you were away: Cord ×5"], "it goes into the chest near, told in one line: %s" % [who.said])
		else:
			var n := 0
			for l: Array in who.laid:
				n += (l[1].n if l[1] is Dictionary else l[1]) if l[0] == CORD else 100
			_check(n == 5 and who.laid.size() <= steps
				and who.said.has("The bag is full") and who.said[-1] == "Made while you were away: Cord ×5",
				"with no chest it lies at the feet, a heap a step (%d): %s %s" % [steps, who.laid, who.said])


## The skill grows and the tools wear as beside the queue, and none is worked on with no tool for it left.
func _test_skill_and_tools() -> void:
	var worked := _at_work(true)
	var left := _at_work(true)
	for shop: Workshop in [worked, left]:
		_queue(shop, CORD, 6)
	for i in 400:
		worked.who.clock.ran += TICK
		worked.update(TICK)
	var back := _away(left, 400.0 * TICK)
	_check(worked.queue.jobs.is_empty() and back.queue.jobs.is_empty() and back.who.skills.points.size() == 1
		and is_equal_approx(back.who.skills.points.values()[0], worked.who.skills.points.values()[0]),
		"the skill grows as it does beside the queue: %s, %s" % [back.who.skills.points, worked.who.skills.points])
	# One made by hand with a tool in the bag, which wears by it.
	var with_tool: Array = Crafting.RECIPES.filter(func(r: Dictionary) -> bool:
		return r.at == "" and r.wear > 0 and r.tools.size() == 1 and r.any.is_empty() and r.get("seasons", []).is_empty())
	_check(not with_tool.is_empty(), "something is made by hand with a tool")
	if with_tool.is_empty():
		return
	var r: Dictionary = with_tool[0]
	var knives := Array(Items.IDS).filter(func(id: String) -> bool:
		var it := Items.get_item(id)
		return it.durability > 4 * int(r.wear) and Tools.holds(_with(Who.new(), id).inventory, r.tools[0]))
	var shop := _at_work(false, Rules.of({"tool_wear": true}))
	shop.who.inventory.add(knives[0], 1)
	_queue(shop, r.id, 2)
	var rec := _record(shop)
	_run_on(shop, float(r.time) * 2.0 + 1.0)
	var done := _come_back(shop, rec)
	_catch_up(done)
	var slot := -1
	for i in done.who.inventory.slots.size():
		if done.who.inventory.slots[i] != null and done.who.inventory.slots[i][0] == knives[0]:
			slot = i
	_check(done.queue.jobs.is_empty() and slot >= 0 and done.who.inventory.worn(slot) == 2 * int(r.wear), "%s wears by each %s" % [knives[0], r.id])
	done = _come_back(shop, rec)
	done.who.inventory.remove(knives[0], 1)
	_catch_up(done)
	_check(done.queue.jobs.size() == 2 and done.who.said.is_empty(), "with no such tool in the bag it stands")


## What is made while its maker is away teaches their hand as ever (Mastery), and is signed and as good as it had
## become by then: of six hats the last ones bear the first hallmark.
func _test_hand() -> void:
	var shop := _at_work(true)
	shop.who.skills.gain("clothes", 2.0)
	_queue(shop, HAT, 6)
	var back := _away(shop, 600.0)
	var by_mark := {}
	for i in back.who.inventory.slots.size():
		var s = back.who.inventory.slots[i]
		if s != null and s[0] == HAT:
			var mark := Marks.hallmark_in(Inventory.maker_of(s))
			by_mark[mark] = by_mark.get(mark, 0) + int(s[1])
			_check(Marks.name_in(Inventory.maker_of(s)) == "Аня" and Inventory.quality(s) == Inventory.NORMAL + 4 * mark,
				"a hat of hallmark %d is so much better: %s" % [mark, s])
	var skills = back.who.skills
	_check(back.queue.jobs.is_empty() and by_mark.size() == 2 and by_mark.get(0, 0) + by_mark.get(1, 0) == 6, "the last hats bear a hallmark: %s, %s" % [by_mark, skills.points])
	_check(skills.level_of("clothes") >= 1, "the hand has learnt: %s" % [skills.points])


## What is made while its maker is away is a deed for their collectible cards as any other: the thing, its station.
func _test_deeds() -> void:
	var shop := _at_work()
	shop.placed.put(BENCH, Vector3i(20, 1, 22))
	_queue(shop, AXE, 2)
	var rec := _record(shop)
	_run_on(shop, float(Crafting.get_recipe(AXE).time) * 2.0 + 1.0)
	var back := _come_back(shop, rec)
	back.who.album = Album.new()
	var deeds := CardDeeds.new()
	deeds.join(back.who, back)
	_catch_up(back)
	_check(back.who.inventory.count(AXE) == 2 and back.who.album.parts("core:joiner") == 2 and back.who.rang == 0,
		"two axes made at the workbench by one who is away: the joiner's card gets the parts of a day's first deed, %d" % back.who.album.parts("core:joiner"))
	deeds.leave(back.who, back)


## A queue paused stands while its maker is away too, and is paused still when they are back.
func _test_paused() -> void:
	var shop := _at_work()
	_queue(shop, CORD, 3)
	shop.paused = true
	_run_on(shop, 10.0)
	shop.update(TICK)
	var rec := _record(shop)
	_check(rec.crafting.get("paused") == true and rec.crafting.up_to == 1010.0, "a pause is saved")
	_run_on(shop, 60.0)
	var back := _come_back(shop, rec)
	_catch_up(back)
	_check(back.paused and back.queue.jobs.size() == 3 and back.who.said.is_empty(), "a queue paused stands")
	back.paused = false
	back.update(TICK)
	_check(back.queue.jobs.size() == 3 and back.queue.jobs[0].left > 1.5, "let go, it goes on from there: %.2f" % back.queue.jobs[0].left)
	for bad: Variant in [1, "true", null]:
		rec.crafting.paused = bad
		_check(not _come_back(shop, rec).paused, "a pause is only a pause: %s" % [bad])
	rec.crafting.paused = true
	rec.crafting.jobs = []
	_check(not _come_back(shop, rec).paused, "an empty queue is not paused")


## Only what was queued before the character left gets the time they were away; it is made once the land they stand on is
## there, and what they ask for meanwhile waits for it.
func _test_queued_since() -> void:
	var shop := _at_work()
	_queue(shop, CORD, 1)
	var rec := _record(shop)
	_run_on(shop, 600.0)
	var back := _come_back(shop, rec)
	var land = back.who.world.chunk_at(20, 20)
	land.final = false
	for i in 3:
		back.update(TICK)
	_check(back.queue.jobs.size() == 1 and back.who.inventory.count(CORD) == 0, "the land not made yet, nothing is made")
	back.who.inventory.add(FIBER, 30)
	_check(back.start(Crafting.get_recipe(CORD), 10) == 10, "ten more are queued meanwhile")
	land.final = true
	back.update(TICK)
	_check(back.who.inventory.count(CORD) == 1 and back.queue.jobs.size() == 10 and back.who.said == ["Made while you were away: Cord"],
		"only the one queued before is made: %d, %s" % [back.who.inventory.count(CORD), back.who.said])
	_check(is_equal_approx(back.queue.jobs[0].left, float(Crafting.get_recipe(CORD).time) - TICK), "the others begin now")
	# Cancelled before it was made up for: nothing is made of it.
	back = _come_back(shop, rec)
	back.cancel_all()
	back.update(TICK)
	_check(back.who.inventory.count(CORD) == 0 and back.who.inventory.count(FIBER) == 3 and back.who.said.is_empty(), "one cancelled gives its fibre back")


## A long queue is made up for over a few ticks, no longer than a moment each.
func _test_long_queue() -> void:
	var shop := _at_work(true)
	shop.who.inventory.grow(60)
	_queue(shop, CORD, CraftQueue.MAX_RUNS)
	var rec := _record(shop)
	_run_on(shop, 1200.0)
	var back := _come_back(shop, rec)
	var ticks := _catch_up(back)
	_check(back.queue.jobs.is_empty() and back.who.inventory.count(CORD) == CraftQueue.MAX_RUNS
		and back.who.said.count("Made while you were away: Cord ×%d" % CraftQueue.MAX_RUNS) == 1,
		"two hundred cords are made up for, told once, in %d ticks: %d" % [ticks, back.who.inventory.count(CORD)])


func _test_line() -> void:
	_check(Lang.t(AwayWork.line_of({CORD: 1})) == "Made while you were away: Cord", "one thing")
	_check(Lang.t(AwayWork.line_of({CORD: 12})) == "Made while you were away: Cord ×12", "many of it")
	_check(Lang.t(AwayWork.line_of({CORD: 12, AXE: 1})) == "Made while you were away: Cord ×12, Stone axe", "two kinds")
	_check(Lang.t(AwayWork.line_of({CORD: 12, AXE: 2, BRICK: 3, BENCH: 1})) == "Made while you were away: Cord ×12, Stone axe ×2 and 2 more", "many kinds")


## The seconds of play the world has run (Clock.ran; counted by the session, session_test) are kept by the save.
func _test_clock() -> void:
	var clock := Clock.new()
	clock.ran = 123456.789
	var kept: Dictionary = JSON.parse_string(JSON.stringify(clock.to_dict()))
	var other := Clock.new()
	other.from_dict(kept)
	_check(absf(other.ran - 123456.789) < 0.01, "the seconds the world has run are saved: %.3f" % other.ran)
	for bad: Variant in ["9", -5.0, NAN, INF, null, [1]]:
		kept.ran = bad
		other.from_dict(kept)
		_check(other.ran == 0.0, "a save with none, or one broken (%s), begins at none" % [bad])


## When a fire was last lit and went out (Placed.burned) is kept with it.
func _test_fire_times() -> void:
	var shop := _at_work()
	var placed: Placed = shop.placed
	var clock: Clock = shop.who.clock
	var fire: Dictionary = placed.put("campfire", Vector3i(24, 1, 24), {"fuel": 50.0})
	_check(placed.burned(fire) == [1000.0, INF], "a fire set down burning burns from now: %s" % [placed.burned(fire)])
	_run_on(shop, 20.0)
	placed.put_out(fire)
	_run_on(shop, 20.0)
	_check(placed.burned(fire) == [1000.0, 1020.0], "one put out burned till then: %s" % [placed.burned(fire)])
	var rec: Dictionary = JSON.parse_string(JSON.stringify(placed.to_list()[placed.things.find(fire)]))
	_check(is_equal_approx(rec.get("lit_at", 0.0), 1000.0) and is_equal_approx(rec.get("out_at", 0.0), 1020.0), "the save keeps both: %s" % [rec])
	_check(not Placed.record(fire).has("lit_at") and not Placed.record(fire).has("out_at"), "a client is told neither: %s" % [Placed.record(fire)])
	shop.who.inventory.add("resources:branch", 1)
	_check(placed.light(shop.who, fire) and placed.burned(fire) == [1040.0, INF], "lit again it burns from then: %s" % [placed.burned(fire)])
	placed.take_away(fire)
	var again: Dictionary = placed.put("campfire", Vector3i(24, 1, 24), Placed.more_of(rec))
	_check(not again.lit and is_equal_approx(placed.burned(again)[0], 1000.0) and is_equal_approx(placed.burned(again)[1], 1020.0),
		"and comes back with it: %s" % [placed.burned(again)])
	placed.take_away(again)
	# Of a save whose clock is behind its things.
	rec.lit_at = 9000.0
	rec.out_at = 9999.0
	again = placed.put("campfire", Vector3i(24, 1, 24), Placed.more_of(rec))
	_check(placed.burned(again) == [clock.ran, clock.ran], "never later than now: %s" % [placed.burned(again)])
	var bench: Dictionary = placed.put(BENCH, Vector3i(28, 1, 24))
	_check(placed.burned(bench) == [0.0, INF] and not Placed.saved(bench).has("lit_at"), "what is no fire serves all along")
	# Fuel laid into a cold forge (StationLoads) lights it from then, as lighting it by hand does.
	var forge: Dictionary = placed.put("tools:forge", Vector3i(24, 1, 28), {"fuel": 0.0, "lit_at": 100.0, "out_at": 200.0})
	shop.who.inventory.add("materials:charcoal", 1)
	var coal: int = shop.who.inventory.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == "materials:charcoal")
	_check(placed.feed_from(shop.who, forge, shop.who.inventory, coal) == 1 and placed.burned(forge) == [clock.ran, INF],
		"a forge lit by the charcoal laid into it burns from then: %s" % [placed.burned(forge)])
	# A cold kiln and one burning are both found by what they do; stations_near finds only the one burning.
	placed.put(KILN, Vector3i(20, 1, 22))
	_check(placed.stations_of(shop.who.position, Workshop.REACH, KILN).size() == 1 and not placed.stations_near(shop.who.position, Workshop.REACH).has(KILN),
		"a cold kiln is a station to come back to, not one to work at")
