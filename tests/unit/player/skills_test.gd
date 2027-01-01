extends "res://tests/unit/test_case.gd"
## The skills (decision 164): the levels the points make, what a level does to the time of
## the work, the points useful work gives (and work undone does not), the recipe made over
## and over, the save, a client's copy told a level rose, the land a player may hold; the
## recipes a level opens, a skill fading unused and the scatter of shots (decision 202); building by the piece and the
## smith's cheaper levels (decision 255).

const Skills := preload("res://src/shared/content/skills.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const Teams := preload("res://src/shared/game/people/teams.gd")
const ActionsFight := preload("res://src/shared/game/hands/actions_fight.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const OreSense := preload("res://src/client/game/ore_sense.gd")
const BeastWay := preload("res://src/shared/game/beasts/beast_way.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const ServerStore := preload("res://src/server/server_store.gd")


func run() -> void:
	_test_levels()
	_test_work()
	_test_building()
	_test_craft()
	_test_land()
	_test_yield_quality()
	_test_hardiness()
	_test_strength()
	_test_recipe_levels()
	_test_fading()
	_test_smithing()
	_test_cheaper_levels()
	_test_rebalance()
	_test_herbalism()
	_test_aim()
	_test_training()
	_test_ore_sense()
	_test_trail_reach()


## Strength adds an even share of its `carry` to the carrying limit at each level, and a
## character's bag (on the server or a client's copy) follows the points it is told.
func _test_strength() -> void:
	var strong := Skills.of_role("carry")
	_check(strong.get("carry", 0.0) == 60.0, "strength adds 60 kg at its last level")
	var s := SkillSet.new()
	_check(s.carry_bonus() == 0.0, "no strength, no more weight")
	s.gain("carry", Skills.need(strong, 1))
	_check(s.carry_bonus() == 6.0, "the first level adds 6 kg")
	var who = load("res://src/shared/game/player/character.gd").new()
	_check(who.inventory.weight_limit == 40.0, "a new character carries 40 kg")
	who.skills.take(s.to_dict(), false)
	_check(who.inventory.weight_limit == 46.0, "a level of strength raises the limit of the bag")
	who.skills.gain("carry", Skills.need(strong, 20))
	_check(who.inventory.weight_limit == 100.0, "the last level carries 100 kg")


## Hardiness adds a cell of health every second level; golden health over the most is
## lost first and runs out; the most cuts health back and a save keeps what is over MAX.
func _test_hardiness() -> void:
	var hard := Skills.of_role("endure")
	var s := SkillSet.new()
	_check(s.health_bonus() == 0.0, "no hardiness, no more health")
	s.gain("endure", Skills.need(hard, 1))
	_check(s.health_bonus() == 0.0, "the first level adds no cell yet")
	s.gain("endure", Skills.need(hard, 2) - Skills.need(hard, 1))
	_check(s.health_bonus() == Vitals.CELL, "the second level adds a cell")
	s.gain("endure", Skills.need(hard, 20))
	_check(s.health_bonus() == 50.0, "the last level five cells")
	var v := Vitals.new()
	v.set_most(Vitals.MAX + s.health_bonus())
	_check(v.most == 150.0 and v.heal(100.0) and v.health == 150.0 and not v.heal(40.0), "it heals up to the higher most, then is not hurt")
	v.wound(30.0, "test")
	_check(is_equal_approx(v.health, 120.0) and v.suffered == 30.0, "a wound counts for hardiness")
	_check(v.fortify(20.0, 60.0) and not v.fortify(10.0, 30.0) and v.extra == 20.0, "golden health tops up, never adds up")
	v.wound(25.0, "test")
	_check(v.extra == 0.0 and is_equal_approx(v.health, 115.0) and v.suffered == 55.0, "a wound takes the gold first")
	v.fortify(10.0, 1.0)
	v.step(1.5, 0.0, false)
	_check(v.extra == 0.0 and v.extra_time == 0.0, "golden health is gone when its time runs out")
	var again := Vitals.new()
	again.from_dict(v.to_dict())
	_check(is_equal_approx(again.health, 115.0), "a save keeps health over MAX until the skills set the most")
	again.set_most(110.0)
	_check(again.health == 110.0, "and a lower most cuts it back")


func _test_levels() -> void:
	var works := Skills.ALL.filter(func(s: Dictionary) -> bool: return not Skills.is_hand(s))
	_check(works.size() == 13 and Skills.ALL.slice(0, 13) == works and Skills.ALL[0].role == "gather" and Skills.ALL[4].role == "smith" and Lang.t(Skills.of_role("swim").title) == "Swim"
		and Lang.t(Skills.of_role("farm").title) == "Farm" and Lang.t(Skills.of_role("endure").title) == "Physique" and Skills.of_role("carry") == Skills.of_role("endure"),
		"thirteen skills in their order, each found by its work, the masteries (Mastery) after them")
	var dig := Skills.of_role("dig")
	_check(Skills.level_at(dig, 0.0) == 0 and Skills.level_at(dig, dig.first) == 1
		and Skills.level_at(dig, Skills.need(dig, 10) * 2.0) == dig.levels, "points make levels, no more than the last")
	_check(Skills.need(dig, 2) - Skills.need(dig, 1) > Skills.need(dig, 1), "each level takes more than the one before")
	var s := SkillSet.new()
	var rose: Array = []
	s.leveled.connect(func(id: String, n: int) -> void: rose.append([id, n]))
	_check(s.pace("dig") == 1.0 and s.boost("swim") == 1.0, "no skill: the work takes its time")
	s.gain("dig", Skills.need(dig, 3))
	_check(s.level_of("dig") == 3 and rose == [[dig.id, 3]], "points to the third level raise it and say so")
	_check(is_equal_approx(s.pace("dig"), 1.0 / (1.0 + dig.speed * 0.3)) and s.total() == 3, "a level makes the work faster")
	s.gain("dig", Skills.need(dig, 20))
	_check(is_equal_approx(s.pace("dig"), 1.0 / (1.0 + dig.speed)), "the last level adds the skill's `speed` to the pace")
	var swim := Skills.of_role("swim")
	s.gain("swim", Skills.need(swim, 20))
	_check(s.boost("swim") >= 2.0, "the last level of swimming swims twice as fast at least (×%.2f)" % s.boost("swim"))
	var back := SkillSet.new()
	back.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	_check(back.level_of("dig") == dig.levels, "the save keeps the points through JSON")
	var copy := SkillSet.new()
	var told: Array = []
	copy.leveled.connect(func(id: String, n: int) -> void: told.append([id, n]))
	copy.take(s.to_dict(), false)
	_check(told.is_empty() and copy.level_of("dig") == dig.levels, "the first points told raise no level")
	var more := s.to_dict()
	var chop := Skills.of_role("chop")
	more.points[chop.id] = Skills.need(chop, 1)
	copy.take(more)
	_check(told == [[chop.id, 1]], "points told later raise the levels they make")


func _test_work() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	who.hands = ["tools:wooden_shovel", ""]
	var done := actions.dig_at(who, Vector3i(10, 1, 10), Vector3i.UP)
	var dug := who.skills.points_of(Skills.of_role("dig").id)
	_check(not done.is_empty() and dug > 0.0 and is_equal_approx(dug, done.swing), "digging the ground teaches digging")
	who.give("resources:dirt", 4)
	who.hands = ["resources:dirt", ""]
	done = actions.place_at(who, Vector3i(10, 1, 10), Vector3i.UP, 40)
	var built := who.skills.points_of(Skills.of_role("build").id)
	_check(not done.is_empty() and w.get_cell(10, 1, 10) == Mat.DIRT and built > 0.0, "a block built teaches building")
	who.hands = ["tools:wooden_shovel", ""]
	_check(not actions.dig_at(who, Vector3i(10, 1, 10), Vector3i.UP).is_empty()
		and who.skills.points_of(Skills.of_role("dig").id) == dug, "digging out a block a player built teaches nothing")
	who.hands = ["resources:dirt", ""]
	actions.place_at(who, Vector3i(10, 1, 10), Vector3i.UP, 40)
	_check(w.get_cell(10, 1, 10) == Mat.DIRT and who.skills.points_of(Skills.of_role("build").id) == built,
		"nor building again where one was dug out")
	who.skills.gain("dig", Skills.need(Skills.of_role("dig"), 10))
	who.hands = ["tools:wooden_shovel", ""]
	var fast := actions.dig_at(who, Vector3i(12, 1, 10), Vector3i.UP)
	_check(not fast.is_empty() and fast.swing < dug * 0.9, "a skilled hand digs faster")


## Building teaches by the piece (decision 255): a point for each new block, road, fence, thing and light, by the
## blueprint and by hand alike, however long the swing; none for one set again where it was taken up or for one moved.
func _test_building() -> void:
	var w := _flat()
	for z in 48:
		for x in 48:
			w.set_cell(x, 1, z, Mat.DIRT)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	var placed := _placed(w)
	actions.plans = plans
	placed.plans = plans
	var who := Broad.new()
	who.world = w
	who.placed = placed
	who.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	who.vitals.fatigue = false
	who.inventory.weight_limit = 1000.0
	var id: String = Skills.of_role("build").id
	const DIRT := "resources:dirt"
	const SHOVEL := "tools:wooden_shovel"
	const STOOL := "tools:stool"
	const LAMP := "tools:oil_lamp"
	var road: String = Array(Items.IDS).filter(Tools.lays)[0]
	for item: String in [DIRT, SHOVEL, STOOL, LAMP, road, "tools:fence"]:
		who.give(item, 8)
	var dig := func(c: Vector3i) -> void: actions.dig(who, [c] as Array[Vector3i], 0.3, SHOVEL)
	var take := func(c: Vector3i) -> void: placed.take_up(who, placed.at(c) if not placed.at(c).is_empty() else placed.light_at(c))
	# By the blueprint: what is built, its cell, how it is taken up again.
	for row: Array in [[DIRT, Vector3i(10, 2, 10), dig], [road, Vector3i(12, 1, 10), dig], ["tools:fence", Vector3i(14, 2, 10), take],
			[STOOL, Vector3i(8, 2, 10), take], [LAMP, Vector3i(8, 2, 14), take]]:
		var points: Array[float] = []
		for i in 2:
			if row[0] in [STOOL, LAMP]:
				plans.add_thing(row[0], row[1], 0, [row[1]])
			else:
				plans.put_ghosts({row[1]: row[0]})
			var was := who.skills.points_of(id)
			var done := plans.build(actions, who)
			points.append(who.skills.points_of(id) - was)
			_check(is_equal_approx(done.get("time", 0.0), Plans.BUILD_SWING) and done.get("taught", -1.0) == points[-1],
				"%s built by the blueprint takes the same swing and tells the helpers' points: %s" % [row[0], done])
			row[2].call(row[1])
		_check(points == [1.0, 0.0], "%s built by the blueprint is a point, built again where it was taken up nothing: %s" % [row[0], points])
	# By hand, the brush laying four blocks at once.
	who.hands = [DIRT, ""]
	var was := who.skills.points_of(id)
	var done := actions.place_at(who, Vector3i(12, 2, 14), Vector3i.UP, 40)
	_check(done.get("placed", 0) == 4 and who.skills.points_of(id) == was + 4.0 and is_equal_approx(done.time, WorldActions.PLACE_SWING),
		"four blocks laid by hand in one swing are four points: %s" % (who.skills.points_of(id) - was))
	dig.call(Vector3i(12, 2, 14))
	was = who.skills.points_of(id)
	done = actions.place_at(who, Vector3i(12, 2, 14), Vector3i.UP, 40)
	_check(done.get("placed", 0) == 1 and who.skills.points_of(id) == was, "one of them dug out and laid again is none")
	for item: String in [STOOL, LAMP]:
		who.at.z += 10.0 * WorldData.CELL
		var points: Array[float] = []
		var at := Vector3i.ZERO
		for i in 2:
			was = who.skills.points_of(id)
			_check(placed.put_light_from_bag(who, item, 40) if item == LAMP else placed.put_from_bag(who, item, -1, 40), "%s is set down by hand" % item)
			points.append(who.skills.points_of(id) - was)
			at = (placed.lights if item == LAMP else placed.things)[-1].cell
			take.call(at)
		_check(points == [1.0, 0.0], "%s set down by hand is a point, again where it was taken up nothing: %s" % [item, points])
		var aim := at + Vector3i(3, 0, 0)
		was = who.skills.points_of(id)
		_check((placed.put_light_at(who, item, aim, 40) if item == LAMP else placed.put_at(who, item, aim, 40)) and who.skills.points_of(id) == was + 1.0,
			"%s set down elsewhere is a point" % item)
		var e: Dictionary = (placed.lights if item == LAMP else placed.things)[-1]
		_check(placed.move(who, e, aim + Vector3i(2, 0, 0), 0) and who.skills.points_of(id) == was + 1.0, "%s moved is none" % item)


func _test_craft() -> void:
	var r := {}
	for rec: Dictionary in Crafting.RECIPES:
		if rec.at == "" and rec.tools.is_empty() and rec.time >= 2.0 and rec.process == "craft" and Crafting.work_role(rec) == "craft":
			r = rec
			break
	_check(not r.is_empty(), "a recipe made by hand is found")
	if r.is_empty():
		return
	var who := Survivor.new()
	var placed := Placed.new()
	placed.world = WorldData.new(8, Vector2i(16, 16))
	var shop := Workshop.new(who, placed, Rules.new())
	for id: String in r.needs:
		who.give(id, r.needs[id] * 3)
	_check(shop.start(r, 3) == 3, "three of it are queued")
	shop.update(r.time + 0.01)
	var craft := Skills.of_role("craft")
	var first := who.skills.points_of(craft.id)
	_check(is_equal_approx(first, r.time), "a thing made teaches the craft by its time")
	shop.update(r.time + 0.01)
	_check(who.skills.points_of(craft.id) - first < first, "the same thing made again teaches less")
	who.skills.gain("craft", Skills.need(craft, 10))
	_check(shop.time_of(r) < r.time and shop.queue.jobs.size() == 1, "a skilled hand takes less time")
	shop.update(r.time / (1.0 + craft.speed) + 0.01)
	_check(shop.queue.jobs.is_empty(), "and makes it in that time")
	var skilled := shop.time_of(r)
	who.haste = 4.0
	_check(is_equal_approx(shop.time_of(r) * 4.0, skilled), "the playtest pace of work ×4 makes it four times faster")
	for id: String in r.needs:
		who.give(id, r.needs[id])
	_check(shop.start(r, 1) == 1, "one more is queued")
	shop.update(skilled / 4.0 + 0.01)
	_check(shop.queue.jobs.is_empty(), "and the queue works it in that time")
	who.haste = 1.0
	_check(Workshop.role_of({"process": "cook"}) == "cook" and Workshop.role_of({"process": "smelt"}) == "craft",
		"cooking teaches cooking, the rest the craft")


func _test_land() -> void:
	var t := Territory.new()
	t.rules = Rules.of({"territory_start": 4, "territory_per_level": 2})
	t.teams = Teams.new()
	var who := Numbered.new()
	who.id = 7
	who.skills.gain("chop", Skills.need(Skills.of_role("chop"), 2))
	who.skills.gain("fish", Skills.need(Skills.of_role("fish"), 1))
	t.step(0.0, [who])
	_check(t.budget(7) == 4 + 2 * 3, "each level of the skills adds land")


func _test_yield_quality() -> void:
	var s := SkillSet.new()
	_check(s.extra_chance("gather") == 0.0 and not s.extra("gather")
		and Quality.skill_cap(s.share_of("craft"), s.quality_most("craft")) == Quality.UNSKILLED_MOST,
		"no skill: no more than the work gives, things made no better than plain")
	var craft := Skills.of_role("craft")
	s.gain("craft", Skills.need(craft, craft.levels))
	s.gain("gather", Skills.need(Skills.of_role("gather"), 10))
	_check(Quality.skill_cap(s.share_of("craft"), s.quality_most("craft")) == Quality.MAX
		and is_equal_approx(s.extra_chance("gather"), Skills.of_role("gather").yield),
		"the last level: things made as good as their materials, now and then one more")
	_check(Workshop.yield_role({"process": "cook", "needs": {}}) == "cook"
		and Workshop.yield_role({"process": "craft", "needs": {"animals:carcass": 1}}) == "hunt"
		and Workshop.yield_role({"process": "craft", "needs": {"resources:stone": 1}}) == "",
		"cooking and cutting up a carcass may give one more")
	# A tool made by a skilled hand starts with swings to spare; wearing it spends them first.
	var inv := Inventory.new()
	inv.add("tools:stone_axe", 1, -5)
	var d: int = Items.get_item("tools:stone_axe").durability
	_check(inv.worn(0) == -5, "a tool made by a skilled hand keeps its swings to spare")
	inv.wear_tool("tools:stone_axe", d)
	_check(inv.worn(0) == -4 and inv.count("tools:stone_axe") == 1, "a swing spends one of them")
	var back := Inventory.new()
	back.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(back.worn(0) == -4, "the save keeps them")


class Numbered extends Survivor:
	var id := 0


## A recipe with a `level` opens only when the skill of its work reaches it (its things had
## or not), is told with the skill's name, stays open when the skill fades, and is refused
## to be made before; a save from before the levels keeps every recipe its things opened.
func _test_recipe_levels() -> void:
	var r := {}
	for rec: Dictionary in Crafting.RECIPES:
		if int(rec.level) >= 2 and Crafting.skill_role(rec) == "craft" and Crafting.possible(rec):
			r = rec
			break
	_check(not r.is_empty(), "a recipe opened by a crafting level is found")
	if r.is_empty():
		return
	var craft := Skills.of_role("craft")
	var who := Survivor.new()
	var placed := Placed.new()
	placed.world = WorldData.new(8, Vector2i(16, 16))
	var shop := Workshop.new(who, placed, Rules.new())
	for id: String in r.needs:
		who.give(id, r.needs[id])
	_check(not shop.knowledge.knows(r), "its things had, it is not known below its level")
	_check(shop.knowledge.locked().has(r.id) and shop.knowledge.locked()[r.id] == ["craft", int(r.level)],
		"the book sees it waiting for the level")
	_check(shop.knowledge.locked([r.at]).has(r.id) and shop.knowledge.locked(["core:nothing"]).is_empty(),
		"and its station's tab does, no other's")
	_check(shop.start(r, 1) == 0, "and it cannot be started")
	who.said.clear()
	who.skills.gain("craft", Skills.need(craft, int(r.level)))
	_check(shop.knowledge.knows(r), "the level reached opens it")
	var told := " ".join(who.said)
	_check(told.contains("skill_new_recipe"), "the new level tells the recipes it opened: " + told)
	who.skills.rest(1000.0)
	_check(who.skills.level(craft.id) < int(r.level) and shop.knowledge.knows(r), "a faded skill keeps the recipe")
	var saved: Dictionary = shop.knowledge.to_dict()
	var copy := Knowledge.new()
	copy.skills = SkillSet.new()
	copy.from_dict(saved)
	_check(copy.knows(r), "a recipe known is saved known")
	saved.erase("known")
	copy.from_dict(saved)
	_check(copy.knows(r), "a save from before the levels keeps the recipes its things opened")


## A skill unused for `fade_after` game days loses its `fade` share a day, never below
## `fade_floor` of its best; a gain stops the fading; the best is saved.
func _test_fading() -> void:
	var chop := Skills.of_role("chop")
	var s := SkillSet.new()
	s.gain("chop", Skills.need(chop, 6))
	var full := s.points_of(chop.id)
	s.rest(float(chop.fade_after) * 0.9)
	_check(s.points_of(chop.id) == full, "no fading in the first days")
	s.rest(float(chop.fade_after) * 0.1 + 10.0)
	_check(s.points_of(chop.id) < full and s.points_of(chop.id) > full * 0.8, "ten idle days take a little")
	s.rest(10000.0)
	_check(is_equal_approx(s.points_of(chop.id), full * chop.fade_floor), "never below its floor")
	_check(s.best_level(chop.id) == 6 and s.level(chop.id) < 6, "the best level is kept")
	var copy := SkillSet.new()
	copy.from_dict(s.to_dict())
	_check(copy.best_level(chop.id) == 6 and copy.level(chop.id) == s.level(chop.id), "and saved")
	s.gain("chop", 1.0)
	var now := s.points_of(chop.id)
	s.rest(float(chop.fade_after) * 0.5)
	_check(s.points_of(chop.id) == now, "work done starts the days again")
	var old := SkillSet.new()
	old.from_dict({"points": {chop.id: full}})
	_check(old.best_level(chop.id) == 6, "an old save's points are its best")


## The levels spread over all ten (2026-12-16): a recipe opened by a skill of making is
## that skill's work; a dish teaches cooking at least its `each`; making two recipes in
## turn does not start the repeat's fade over; every skill of making that recipe levels
## wait for can grow from nothing (a smith's first bar opens at no level); the time a line
## was in the water teaches fishing, up to Fishing.CAST_MOST seconds a cast.
func _test_rebalance() -> void:
	_check(Crafting.work_role({"skill": "smith", "at": "tools:workbench"}) == "smith"
		and Crafting.work_role({"skill": "craft", "process": "cook", "at": "tools:campfire"}) == "craft"
		and Crafting.work_role({"skill": "cook", "process": "refine"}) == "cook"
		and Crafting.work_role({"skill": "chop", "at": "tools:kiln", "process": "smelt"}) == "craft",
		"a recipe opened by a skill of making is its work, one opened by chopping the station's")
	var cook: Dictionary = Skills.of_role("cook")
	_check(cook.each > 3.0 and Workshop.points_of({"process": "cook", "time": 3}) == float(cook.each)
		and Workshop.points_of({"time": 7}) == 7.0, "a dish teaches cooking its each, a thing made its time")
	var s := SkillSet.new()
	var craft: Dictionary = Skills.of_role("craft")
	s.gain_recipe("craft", "a", 10.0)
	s.gain_recipe("craft", "b", 10.0)
	var was := s.points_of(craft.id)
	s.gain_recipe("craft", "a", 10.0)
	_check(s.points_of(craft.id) - was < 9.0, "two recipes made in turn still teach less and less")
	for i in SkillSet.REPEAT_MEMORY:
		s.gain_recipe("craft", "other %d" % i, 10.0)
	was = s.points_of(craft.id)
	s.gain_recipe("craft", "a", 10.0)
	_check(is_equal_approx(s.points_of(craft.id) - was, 10.0), "after enough other work it teaches in full again")
	# Building grows from what is built in the world too, these from recipes alone.
	for role: String in ["craft", "smith", "cook", "heal"]:
		if Skills.of_role(role).is_empty():
			continue
		var waits := false
		var opens := false
		for r: Dictionary in Crafting.RECIPES:
			if not Crafting.possible(r):
				continue
			if Crafting.skill_role(r) == role and int(r.level) > 0:
				waits = true
			if Crafting.work_role(r) == role and (int(r.level) == 0 or Crafting.skill_role(r) != role):
				opens = true
		_check(not waits or opens, "the skill of %s grows from nothing: a recipe of its work opens at no level of it" % role)
	var lines: String = preload("res://src/client/ui/book/knowledge_book.gd").skill_opens(Skills.of_role("smith"), {})
	_check(lines.split("\n").size() == int(Skills.of_role("smith").levels),
		"the book's card of smithing tells what each of its levels opens: " + lines)
	var fishing := Fishing.new()
	var angler := Survivor.new()
	var line := Fishing.Line.new()
	line.time = Fishing.CAST_MOST * 2.0
	fishing.lines[angler] = line
	fishing.pull(angler)
	_check(is_equal_approx(angler.skills.points_of(Skills.of_role("fish").id), Fishing.CAST_MOST * Fishing.CAST_POINTS),
		"a line long in the water teaches fishing its most for a cast")


## A shot misses more far off and tired, less with the hunting skill.
## The smith's craft split off the craft: what is made at a forge or an anvil is its work,
## and a character saved before it starts it with the craft's points, once.
func _test_smithing() -> void:
	var craft: Dictionary = Skills.of_role("craft")
	var smith: Dictionary = Skills.of_role("smith")
	_check(Crafting.work_role({"at": "tools:anvil"}) == "smith" and Crafting.work_role({"at": "tools:forge", "process": "smelt"}) == "smith"
		and Crafting.work_role({"at": "tools:workbench"}) == "craft" and Crafting.work_role({}) == "craft"
		and Crafting.work_role({"at": "tools:forge", "process": "cook"}) == "cook",
		"work at a forge or an anvil is the smith's, the rest the craft's, cooking the cook's")
	var old := SkillSet.new()
	old.from_dict({"points": {craft.id: 600.0}, "best": {craft.id: 900.0}})
	_check(old.points_of(smith.id) == 600.0 and old.best.get(smith.id, 0.0) == 900.0 and old.level(smith.id) == Skills.level_at(smith, 600.0),
		"a character saved before the smith's craft starts it with the craft's points and best")
	var body: Dictionary = Skills.of_role("endure")
	old.from_dict({"points": {"core:hardiness": 300.0, "core:strength": 700.0}, "best": {"core:hardiness": 800.0, "core:strength": 700.0}})
	_check(old.points_of(body.id) == 700.0 and old.best.get(body.id, 0.0) == 800.0 and old.points.size() == 1,
		"hardiness and strength of an old save are one skill, the larger of the two")
	var fresh := SkillSet.new()
	fresh.gain("craft", 600.0)
	var back := SkillSet.new()
	back.from_dict(JSON.parse_string(JSON.stringify(fresh.to_dict())))
	_check(back.points_of(smith.id) == 0.0 and back.points_of(craft.id) == fresh.points_of(craft.id),
		"one saved with it keeps the two apart")


## The smith's levels cost less since decision 255: a smelt teaches at least the skill's `each`; a character saved before
## comes back with the levels its points make now and knows the recipes they open, with nothing said (Workshop.settle).
func _test_cheaper_levels() -> void:
	var smith: Dictionary = Skills.of_role("smith")
	var bar := Crafting.get_recipe("tools:copper_bar")
	_check(Skills.need(smith, 1) < Skills.need(Skills.of_role("craft"), 1) and bar.time < smith.each and Workshop.points_of(bar) == float(smith.each),
		"a smith's level costs less than another trade's, and a quick smelt teaches its least: %s" % Workshop.points_of(bar))
	var opened := Crafting.RECIPES.filter(func(r: Dictionary) -> bool: return Crafting.skill_role(r) == "smith" and int(r.level) in [4, 5] and Crafting.possible(r))
	var link := Link.new()
	link.workshop = Workshop.new(link.who, _placed(_flat(16)), Rules.new())
	ServerStore.restore(link, {"knowledge": {"seen": Items.IDS.duplicate(), "known": []},
		"skills": {"points": {smith.id: Skills.need(smith, 5)}, "known": Skills.BY_ID.keys()}})
	_check(link.who.skills.level(smith.id) == 5 and not opened.is_empty() and opened.all(link.workshop.knowledge.knows) and link.who.said.is_empty(),
		"one saved before has the level and its %d recipes at once, unsaid: %s" % [opened.size(), link.who.said])


class Link:
	var who := Survivor.new()
	var workshop


## One laying two by two blocks at once.
class Broad extends Survivor:
	func brush() -> Dictionary:
		return Tools.BRUSHES[1]


## Herbalism (role heal): medicines and teas are its work, it grows from them and from the
## health a medicine gives back, makes them heal more and cure sooner, and a character saved
## before it starts it with the cooking's points.
func _test_herbalism() -> void:
	var herb: Dictionary = Skills.of_role("heal")
	var cook: Dictionary = Skills.of_role("cook")
	_check(not herb.is_empty() and herb.group == "make", "herbalism is a skill of making things")
	_check(Crafting.work_role(Crafting.get_recipe("plants:thyme_tea")) == "heal"
		and Crafting.work_role(Crafting.get_recipe("plants:bandage")) == "heal"
		and Workshop.yield_role(Crafting.get_recipe("plants:thyme_tea")) == "heal"
		and int(Crafting.get_recipe("plants:bandage").level) == 0,
		"teas and the bandage are herbalism's work, the bandage open at once")
	var s := SkillSet.new()
	_check(s.mend_boost() == 1.0 and s.cure_bonus() == 0.0, "no herbalism, medicines as they are")
	s.gain("heal", Skills.need(herb, 20))
	_check(is_equal_approx(s.mend_boost(), 1.0 + herb.mend) and is_equal_approx(s.cure_bonus(), herb.cure),
		"the last level: medicines heal more and cure sooner")
	_check(is_equal_approx(s.guard(), herb.guard) and SkillSet.new().guard() == 0.0, "and one falls ill less")
	_check(is_equal_approx(s.seed_luck(), 1.0 + herb.seeds) and herb.seeds > 0.0 and SkillSet.new().seed_luck() == 1.0,
		"and finds seeds on wild plants more often")
	var luck_rng := RandomNumberGenerator.new()
	var seeds := [0, 0]
	for k in 2:
		luck_rng.seed = 5
		for i in 400:
			seeds[k] += Plants.harvest(["plants:clover"], luck_rng, [1.0, s.seed_luck()][k]).get("plants:clover_seeds", 0)
	_check(seeds[1] > seeds[0] * 1.5 and Plants.SEED_ITEMS.has("plants:clover_seeds") and not Plants.SEED_ITEMS.has("plants:cactus_fruit"),
		"a herbalist finds about twice the clover seeds: %s" % [seeds])
	_check(Illnesses.from_water(true, func() -> float: return 0.15) != ""
		and Illnesses.from_water(true, func() -> float: return 0.15, 0.5) == "",
		"the guard takes its share off the chance of raw water")
	var who := Survivor.new()
	who.vitals.wound(50.0, "test")
	who.inventory.add("plants:bandage", 2)
	_check(who.eat(_slot_of(who, "plants:bandage")) and is_equal_approx(who.vitals.health, Vitals.MAX - 20.0)
		and is_equal_approx(who.skills.points_of(herb.id), 30.0), "a bandage heals and teaches a point for each health")
	who.skills.gain("heal", Skills.need(herb, 20))
	who.eat(_slot_of(who, "plants:bandage"))
	_check(is_equal_approx(who.vitals.health, Vitals.MAX), "a skilled hand heals more: %.1f" % who.vitals.health)
	who.inventory.add("plants:bandage", 1)
	_check(not who.eat(_slot_of(who, "plants:bandage")) and who.inventory.count("plants:bandage") == 1,
		"not hurt, no bandage is spent")
	var old := SkillSet.new()
	old.from_dict({"points": {cook.id: 500.0}, "best": {cook.id: 700.0}})
	_check(old.points_of(herb.id) == 500.0 and old.best_level_of("heal") == old.best_level_of("cook"),
		"a character saved before herbalism starts it with cooking's points")


## The first bag slot holding item `id`, -1 for none.
func _slot_of(who, id: String) -> int:
	for i in who.inventory.slots.size():
		var it = who.inventory.slots[i]
		if it != null and it[0] == id:
			return i
	return -1


func _test_aim() -> void:
	var who := Survivor.new()
	var loose := ActionsFight.spread(who, 0.0)
	var drawn := ActionsFight.spread(who, 1.0)
	_check(drawn < loose and is_equal_approx(loose, ActionsFight.SPREAD_LOOSE) and is_equal_approx(drawn, ActionsFight.SPREAD_DRAWN),
		"a drawn shot flies within a narrower wedge: %.2f %.2f" % [loose, drawn])
	var bow := Items.get_item("tools:wooden_bow")
	_check(ActionsFight.shot_reach(bow, 0.0) < ActionsFight.shot_reach(bow, 1.0) and ActionsFight.shot_power(bow, 0.0) < bow.power
		and ActionsFight.shot_power(bow, 1.0) == bow.power, "and reaches farther and harder")
	var walker := Walker.new()
	walker.pace = 1.0
	_check(is_equal_approx(ActionsFight.spread(walker, 1.0), drawn + ActionsFight.WALK_SPREAD), "walking, wider")
	walker.pace = 0.5
	_check(is_equal_approx(ActionsFight.spread(walker, 1.0), drawn + ActionsFight.WALK_SPREAD * 0.5),
		"as much less wider as the walk is slower")
	who.vitals.stamina = 0.0
	_check(ActionsFight.spread(who, 1.0) > drawn, "tired, wider")
	who.vitals.stamina = who.vitals.MAX
	who.skills.gain("hunt", Skills.need(Skills.of_role("hunt"), 10))
	_check(ActionsFight.spread(who, 1.0) < drawn * 0.5, "a skilled hunter's wedge is far narrower")
	_check(ActionsFight.draw_share(who, bow) == 0.0, "not drawn: a press shoots weakly")
	who.draw_from = Time.get_ticks_msec() / 1000.0 - Tools.draw_time(bow) * 0.5
	var half := ActionsFight.draw_share(who, bow)
	_check(half > 0.4 and half < 0.7, "drawn half the time: about half the draw (%.2f)" % half)
	who.draw_from = Time.get_ticks_msec() / 1000.0 - 60.0
	_check(ActionsFight.draw_share(who, bow) == 1.0, "held long: drawn to the full")
	# A blow of a sword held on (ActionsFight.drawn_blow): as it was struck at once, up to STRONG_BLOW held its draw.
	var sword := Items.get_item("tools:iron_sword")
	who.draw_from = INF
	_check(ActionsFight.drawn_blow(who, sword, 4) == 4, "a blow not held on is as strong as ever")
	who.draw_from = Time.get_ticks_msec() / 1000.0 - 60.0
	_check(ActionsFight.drawn_blow(who, sword, 4) == 6 and not is_finite(who.draw_from),
		"a blow held its whole draw is half as strong again, and the draw is put down")


## Training things (backlog 2g item 13): a blow at a straw dummy and a shot that hits a straw target teach Hunting
## half of what the same at a beast would, only below its `train.until` level; an arrow sticks in the target (as many
## as its `target`, the rest fall at its foot), a save keeps them, a touch takes them back into the bag.
func _test_training() -> void:
	var w := _flat(40)
	var placed := _placed(w)
	var clock := Clock.new()
	var actions := WorldActions.new(w, clock, Rules.new())
	var life := Wildlife.new()
	life.world = w
	life.clock = clock
	actions.wildlife = life
	actions.placed = placed
	var who := Survivor.new()
	who.at = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	var dummy := placed.put("tools:straw_dummy", Vector3i(10, 1, 9))
	var rec := Items.get_item("tools:straw_dummy")
	_check(Placed.trains(dummy) and not Placed.is_target(dummy) and rec.train.kind == "hunt" and rec.train.share == 0.5
		and rec.train.until == 4, "the dummy teaches Hunting at half, up to level 4")
	var hunt := Skills.of_role("hunt")
	var done := actions.strike(who)
	var fist: float = Tools.of("").swing
	_check(done.get("hit", false) and is_equal_approx(who.skills.points_of(hunt.id), fist * 0.5),
		"a fist at the dummy teaches half a blow's points (%.2f)" % who.skills.points_of(hunt.id))
	who.hands[0] = "tools:stone_axe"
	_check(actions.strike(who).is_empty(), "an axe does not strike the dummy")
	var boar = life._add("animals:boar", who.at + Vector3(0.0, 0.0, -1.5))
	_check(actions.strike(who, false).is_empty(), "nor, at its work, a boar at peace a step away")
	boar.state = "charge"
	_check(actions.strike(who, false).get("animal", 0) == boar.id, "one that attacks is struck as far as a sword reaches")
	life.animals.clear()
	who.hands[0] = ""
	who.skills.gain("hunt", Skills.need(hunt, 4) - who.skills.points_of(hunt.id))
	var at_four: float = who.skills.points_of(hunt.id)
	_check(actions.strike(who).get("hit", false) and who.skills.points_of(hunt.id) == at_four,
		"at level 4 the dummy teaches nothing more")
	placed.fall_apart(dummy)
	# A target ahead to the north; a sure shot each time.
	var points := SkillSet.new()
	who.skills.take(points.to_dict(), false)
	placed.put("tools:straw_target", Vector3i(10, 1, 3))
	who.hands[0] = "tools:wooden_bow"
	who.inventory.add("tools:wooden_bow", 1)
	who.inventory.add("tools:arrow", 8)
	_steady_shot(who)
	done = actions.shoot(who)
	var target: Dictionary = placed.at(Vector3i(10, 1, 3))
	var bow: float = Items.get_item("tools:wooden_bow").swing
	_check(done.get("hit", false) and target.get("stuck", []) == ["tools:arrow"] and who.inventory.count("tools:arrow") == 7
		and is_equal_approx(who.skills.points_of(hunt.id), bow * 0.5),
		"an arrow hits the target, sticks in it and teaches half (%s, %.2f)" % [target.get("stuck"), who.skills.points_of(hunt.id)])
	for i in 6:
		_steady_shot(who)
		actions.shoot(who)
	target = placed.at(Vector3i(10, 1, 3))
	var lying := 0
	for key: Variant in w.drops:
		for d: Array in w.drops[key]:
			lying += 1 if d[0] == "tools:arrow" else 0
	_check(target.stuck.size() == 6 and lying == 1, "six stick in it, the seventh falls at its foot (%d, %d)" % [target.stuck.size(), lying])
	var saved: Dictionary = Placed.record(target)
	var copy := _placed(_flat(40))
	copy.from_list([saved])
	_check(copy.at(Vector3i(10, 1, 3)).get("stuck", []).size() == 6, "a save keeps the arrows stuck in it")
	var had: int = who.inventory.count("tools:arrow")
	_check(placed.pluck(who, target) and who.inventory.count("tools:arrow") == had + 6
		and placed.at(Vector3i(10, 1, 3)).get("stuck", []).is_empty(), "a touch takes the arrows back into the bag")
	_check(not placed.pluck(who, placed.at(Vector3i(10, 1, 3))), "with nothing in it a touch takes nothing")


## Draws `who`'s weapon to the full and reseeds the dice so its next shot flies down the middle of its wedge.
func _steady_shot(who) -> void:
	who.draw_from = -INF
	for seed_i in 1000:
		Dice.reseed(seed_i)
		if absf(Dice.unit() + Dice.unit() - 1.0) < 0.02:
			Dice.reseed(seed_i)
			return


## A block of cells for OreSense: stone where `cells` has nothing, air south of z 0.
class StoneBlock:
	var cells := {}

	func get_cell(x: int, y: int, z: int) -> int:
		return cells.get(Vector3i(x, y, z), Mat.STONE if z < 0 else Mat.AIR)


## The miner's sense (backlog 2л.4): nothing below the digging skill's `sense_from`, then 1 cell
## behind the stone and half the chance, up to `sense_reach` and the whole chance at the last level;
## ore glints on the face of the stone nearest to it, never when it shows or lies too far behind.
func _test_ore_sense() -> void:
	var dig := Skills.of_role("dig")
	_check(int(dig.get("sense_from", 0)) > 0, "digging has the sense")
	var s := SkillSet.new()
	s.gain("dig", Skills.need(dig, int(dig.sense_from) - 1))
	_check(s.ore_sense() == Vector2.ZERO, "none below its level")
	s.gain("dig", Skills.need(dig, int(dig.sense_from)) - s.points_of(dig.id))
	_check(s.ore_sense().x == 1.0 and is_equal_approx(s.ore_sense().y, dig.sense_chance * 0.5),
		"one cell and half the chance at its level: %s" % s.ore_sense())
	s.gain("dig", Skills.need(dig, dig.levels))
	_check(s.ore_sense().x == float(dig.sense_reach) and is_equal_approx(s.ore_sense().y, dig.sense_chance),
		"its reach and chance at the last level: %s" % s.ore_sense())
	var ore := Mat.of_role("ore", -1)
	if ore < 0:
		return
	var w := StoneBlock.new()
	var struck := Vector3i(0, 5, -1)
	w.cells[struck] = Mat.AIR
	w.cells[Vector3i(2, 5, -2)] = ore
	var g := OreSense.glint_for(w, struck, 1)
	_check(not g.is_empty() and g[1] is Color, "ore a cell behind the face glints")
	if not g.is_empty():
		var at: Vector3 = g[0] / WorldData.CELL
		_check(at.distance_to(Vector3(2.5, 5.5, -1.5)) < 2.5 and at.z > -1.01, "on a face of the stone just before it: %s" % at)
	_check(OreSense.glint_for(w, struck, 0).is_empty(), "not with no reach")
	w.cells.erase(Vector3i(2, 5, -2))
	w.cells[Vector3i(0, 5, -4)] = ore
	_check(OreSense.glint_for(w, struck, 1).is_empty() and not OreSense.glint_for(w, struck, 2).is_empty(),
		"two cells behind only with a reach of two")
	w.cells[Vector3i(0, 5, -2)] = Mat.AIR
	w.cells[Vector3i(0, 5, -3)] = Mat.AIR
	_check(OreSense.glint_for(w, struck, 3).is_empty(), "ore that shows does not glint")


## Reading trails (SkillSet.trail_reach): none below the hunting skill's `trail_from`, `trail_first` cells of a beast's
## way at it, more at each level up to `trail_reach` at the last one, and no more than a way keeps (BeastWay.MOST).
func _test_trail_reach() -> void:
	var hunt := Skills.of_role("hunt")
	_check(hunt.trail_from > 0 and hunt.trail_reach > hunt.trail_first, "hunting reads trails, the farther the higher it is")
	var s := SkillSet.new()
	var last := 0.0
	var grows := true
	for n in hunt.levels + 1:
		s.gain("hunt", maxf(Skills.need(hunt, n) - s.points_of(hunt.id), 0.0))
		var reach := s.trail_reach()
		grows = grows and s.level(hunt.id) == n and (reach == 0.0 if n < hunt.trail_from else reach > last)
		if n == hunt.trail_from:
			_check(reach == hunt.trail_first, "at its level a trail shows as far back as told: %s" % reach)
		last = reach
	_check(grows, "nothing before it, more at each level after")
	_check(last == hunt.trail_reach and last * WorldData.CELL <= BeastWay.MOST * BeastWay.STRIDE,
		"the whole of it at the last level (%s cells)" % last)


## A survivor walking (ActionsFight.spread).
class Walker extends Survivor:
	func moving() -> bool:
		return true
