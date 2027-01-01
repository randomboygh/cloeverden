extends "res://tests/unit/test_case.gd"
## The shots that burn (an item's `shot.burning`: a fire arrow): which arrow a bow takes (Tools.shot_of), what they set
## alight and when (ActionsFight.step_shots), what is left of them and what others see of them (Others).

const Wildfire := preload("res://src/shared/game/nature/wildfire.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Teams := preload("res://src/shared/game/people/teams.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const Others := preload("res://src/client/view/figures/others.gd")
const BOW := "tools:wooden_bow"
const ARROW := "tools:arrow"
const FIRE := "tools:fire_arrow"
const SPEAR := "tools:flint_spear"


class _Archer extends Who:
	var other := ""

	func other_hand() -> String:
		return other


func run() -> void:
	_test_choice()
	_test_alight()
	_test_harder()
	_test_seen()


func _test_choice() -> void:
	var bag := {ARROW: 2, FIRE: 3, SPEAR: 1}
	var count := func(id: String) -> int: return bag.get(id, 0)
	var bow := Tools.weapon(BOW)
	_check(Tools.shot_of(bow, count) == ARROW, "a bow takes plain arrows by itself")
	_check(Tools.shot_of(bow, count, FIRE) == FIRE, "fire arrows out of the other hand")
	_check(Tools.shot_of(bow, count, SPEAR) == ARROW and Tools.shot_of(Tools.weapon(SPEAR), count, FIRE) == SPEAR,
		"a spear is no arrow, and one thrown is itself")
	bag.erase(ARROW)
	_check(Tools.shot_of(bow, count) == ARROW and Tools.other_shot(bow, count) == FIRE, "never fire arrows unasked: a word names them")
	bag.erase(FIRE)
	_check(Tools.shot_of(bow, count, FIRE) == ARROW and Tools.other_shot(bow, count) == "", "none left, none shot")
	_check(Tools.loads(FIRE, BOW) and Tools.loads(ARROW, BOW) and not Tools.loads(FIRE, SPEAR) and not Tools.loads("", BOW)
		and not Tools.loads(SPEAR, SPEAR), "what lies ready beside a weapon")


## A dry meadow of 40 x 40 cells, an archer in its middle with a bow and `arrows` fire arrows in the other hand.
func _meadow(arrows := 5) -> Dictionary:
	var w := WorldData.new(24, Vector2i(40, 40))
	for z in 40:
		for x in 40:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
			w.set_natural(x, 0, z, true)
			w.set_natural(x, 1, z, true)
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	var clock := Clock.new()
	clock.world = w
	clock.season = 1
	clock.wet = 0.0
	clock.rain = 0.0
	var actions := WorldActions.new(w, clock, Rules.new())
	actions.placed = _placed(w)
	actions.wildfire = Wildfire.new(w, clock, actions)
	actions.wildfire.placed = actions.placed
	var who := _Archer.new()
	who.position = Vector3(20.5, 2.0, 30.5) * WorldData.CELL
	who.item = BOW
	who.other = FIRE
	who.inventory.add(BOW, 1)
	who.inventory.add(FIRE, arrows)
	return {"w": w, "clock": clock, "actions": actions, "who": who}


func _test_alight() -> void:
	var m := _meadow()
	var actions: WorldActions = m.actions
	var fires: Dictionary = actions.wildfire.burning
	var fire: Dictionary = actions.placed.put("core:campfire", Vector3i(20, 2, 18))
	fire.lit = false
	fire.fuel = 0.5
	var at := Vector3(20.5, 2.0, 18.5) * WorldData.CELL
	_check(not actions.placed.cold_fire_at(Vector3i(20, 2, 18)).is_empty(), "a cold campfire with fuel")
	var done: Dictionary = {}
	for i in 5:
		_sure_shot()
		done = actions.shoot(m.who, at, 1.0)
		if absf(done.shot[2].x - at.x) < WorldData.CELL * 0.5:
			break
	_check(done.shot[0] == FIRE and not fire.lit, "a fire arrow lights nothing while it flies")
	actions.step_shots(done.shot[3] * 0.8)
	_check(not fire.lit, "nor just before it is there")
	actions.step_shots(done.shot[3] * 0.3)
	_check(fire.lit and fires.is_empty(), "the campfire takes light as it comes down")
	var left := 0
	for key in m.w.drops:
		for d: Array in m.w.drops[key]:
			left += int(d[0] == ARROW)
			_check(d[0] != FIRE, "no fire arrow lies there")
	_check(left > 0, "a plain arrow is left of it")
	actions.wildfire = null
	# The dry grass, and not when it is wet.
	m = _meadow(40)
	actions = m.actions
	fires = actions.wildfire.burning
	m.clock.wet = 1.0
	m.clock.rain = 1.0
	_shoot_all(m, 20)
	_check(fires.is_empty(), "wet grass does not take light")
	m.clock.wet = 0.0
	m.clock.rain = 0.0
	_check(actions.wildfire.dryness() > 0.3, "it is dry (%.2f)" % actions.wildfire.dryness())
	_shoot_all(m, 20)
	_check(not fires.is_empty(), "dry grass does where it falls")
	actions.wildfire = null
	# On another's land neither the campfire nor the grass.
	m = _meadow(40)
	actions = m.actions
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	t.add_claim(77, {"cell": Vector3i(20, 2, 18)}, "Аня")
	actions.territory = t
	actions.placed.territory = t
	fire = actions.placed.put("core:campfire", Vector3i(20, 2, 18))
	fire.lit = false
	fire.fuel = 0.5
	_shoot_all(m, 20)
	_check(not fire.lit and actions.wildfire.burning.keys().all(func(c: Vector2i) -> bool: return not t.claim_at(Vector3i(c.x, 2, c.y))),
		"nothing on another's land")
	actions.wildfire = null


func _shoot_all(m: Dictionary, times: int) -> void:
	for i in times:
		Dice.reseed(i)
		m.actions.shoot(m.who, Vector3(20.5, 2.0, 18.5) * WorldData.CELL, 1.0)
		m.actions.step_shots(10.0)


func _sure_shot() -> void:
	for seed_i in 1000:
		Dice.reseed(seed_i)
		if absf(Dice.unit() + Dice.unit() - 1.0) < 0.02:
			Dice.reseed(seed_i)
			return


func _test_harder() -> void:
	var more: int = Items.get_item(FIRE).shot.power
	_check(more > 0 and int(Items.get_item(ARROW).get("shot", {}).get("power", 0)) == 0, "a fire arrow burns whom it hits")


## What another's shot looks like: the flight of what they had ready beside the bow.
func _test_seen() -> void:
	var at := Vector3.ZERO
	var e := [1, "a", at, Vector2i(0, 1), [BOW, FIRE], 0, false, false, true, "aim", 0.6, 1, Vector3(5.0, 0.0, 0.0)]
	_check(Others._shot_of(e, at, FIRE)[0] == FIRE and Others._shot_of(e, at)[0] == ARROW, "their fire arrow flies as one")
	_check(Others._shot_of(e, at, SPEAR)[0] == ARROW, "nothing else does")
