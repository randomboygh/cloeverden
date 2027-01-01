extends "res://tests/unit/test_case.gd"
## Shaking trees and their wasps (backlog 2г.2; ActionsGather._from_tree, Wasps): bare hands shake a tree's
## things down under its crown, not into the bag; a broadleaf crown in leaf now and then drops a wasp nest
## (never in winter, never a conifer); the swarm comes out once it has landed, chases one standing near and stings (health, the illness,
## told), never one who swims or ran past its reach, and is gone after its time.

const Wasps := preload("res://src/shared/game/beasts/wasps.gd")

const NEST := "plants:wasp_nest"


## One the wasps may chase: alive, on its feet or swimming.
class Shaker extends Who:
	var body := {"swimming": false}

	func is_dead() -> bool:
		return false


func run() -> void:
	_test_shake_down()
	_test_nest()
	_test_swarm()


## A summer world with one tree of a species with `leaves` (Trees.BROAD, NEEDLES) and twigs, and one by it.
func _tree(leaves: int, season: int = 1) -> Array:
	var sp := -1
	for i in Trees.SPECIES.size():
		var t: Dictionary = Trees.SPECIES[i]
		if t.leaves == leaves and not t.get("dead", false) and t.twig != "" and t.twigs > 1 and t.fruit == "":
			sp = i
			break
	var w := _flat()
	if sp >= 0:
		Growth.place(w, 24, 1, 24, sp)
	var actions := WorldActions.new(w, {"season": season, "day": 0}, Rules.new())
	var who := Shaker.new()
	who.position = Vector3(24.5, 1.0, 25.5) * WorldData.CELL
	return [w, actions, who, sp]


func _lying(w, id: String) -> int:
	var n := 0
	for key in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == id:
				n += WorldActions.count(d)
	return n


func _test_shake_down() -> void:
	reseed("wasps_shake")
	var made := _tree(Trees.BROAD)
	var w: WorldData = made[0]
	var actions = made[1]
	var who: Shaker = made[2]
	_check(made[3] >= 0, "some broadleaf species has twigs")
	if made[3] < 0:
		return
	var s: Dictionary = Trees.SPECIES[made[3]]
	_check(actions.gather(who, {"tree": Vector2i(24, 24)}), "bare hands shake the tree")
	var fell := _lying(w, s.twig)
	_check(who.inventory.count(s.twig) == 0 and fell >= 1 and fell <= s.shake[1] + 1, "its twigs fall under it (%d), none into the bag" % fell)
	_check(w.tree_twigs.get(Vector2i(24, 24), 0) == fell, "and are counted off the tree's year")
	for k in 20:
		actions.gather(who, {"tree": Vector2i(24, 24)})
	_check(_lying(w, s.twig) == s.twigs and not actions.useful(who, {"tree": Vector2i(24, 24)}),
		"no more fall than the tree has a year")


## Shaken with the nest's chance made certain: a broadleaf tree in leaf drops it and tells (Wasps.stir);
## in winter or a conifer, never.
func _test_nest() -> void:
	reseed("wasps_nest")
	var rec := Items.get_item(NEST)
	_check(not rec.is_empty() and Items.shaken_off().has(NEST) and Wasps.swarming(NEST), "the wasp nest is loaded")
	if rec.is_empty():
		return
	var chance: float = rec.shaken_off
	rec.shaken_off = 1.0
	var made := _tree(Trees.BROAD)
	var told := []
	made[1].shaken_off.connect(func(id: String, at: Vector3) -> void: told.append([id, at]))
	made[1].gather(made[2], {"tree": Vector2i(24, 24)})
	_check(_lying(made[0], NEST) == 1 and told.size() == 1 and told[0][0] == NEST, "a crown in leaf drops a wasp nest")
	var winter := _tree(Trees.BROAD, Clock.WINTER)
	winter[1].gather(winter[2], {"tree": Vector2i(24, 24)})
	_check(_lying(winter[0], NEST) == 0, "never in winter")
	var pine := _tree(Trees.NEEDLES)
	if pine[3] >= 0:
		pine[1].gather(pine[2], {"tree": Vector2i(24, 24)})
		_check(_lying(pine[0], NEST) == 0, "never off a conifer")
	rec.shaken_off = chance


## The swarm stings one standing by its nest, not one swimming nor one out of its reach, and goes.
func _test_swarm() -> void:
	reseed("wasps_swarm")
	var nest := Vector3(10.0, 1.0, 10.0)
	var wasps := Wasps.new()
	var still := Shaker.new()
	still.position = nest + Vector3(0.6, 0.0, 0.0)
	var swim := Shaker.new()
	swim.position = nest + Vector3(-0.6, 0.0, 0.0)
	swim.body.swimming = true
	var far := Shaker.new()
	far.position = nest + Vector3(Wasps.CHASE + 1.0, 0.0, 0.0)
	var stung := []
	wasps.stung.connect(func(who, _id: String, _at: Vector3) -> void: stung.append(who))
	wasps.stir(NEST, nest)
	for k in 10:
		wasps.step(0.1, [still, swim, far])
	_check(stung.is_empty(), "the wasps stay in the nest a moment while it lands (WAKE)")
	for k in 40:
		wasps.step(0.1, [still, swim, far])
	_check(stung.has(still) and still.vitals.health < Vitals.MAX and still.vitals.illness == "plants:wasp_stings"
		and not still.said.is_empty(), "one standing by the nest is stung (health, swelling, told)")
	var times := stung.count(still)
	_check(times >= 1 and times <= ceili((5.0 - Wasps.WAKE) / float(Items.get_item(NEST).swarm.gap)) + 1, "once in a while, not every step (%d)" % times)
	_check(not stung.has(swim) and not stung.has(far), "never one swimming nor one out of its reach")
	for k in ceili(float(Items.get_item(NEST).swarm.time) / 0.5) + 2:
		wasps.step(0.5, [])
	_check(wasps.swarms.is_empty(), "its time out, the swarm is gone")
