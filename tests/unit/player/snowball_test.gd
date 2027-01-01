extends "res://tests/unit/test_case.gd"
## Snowballs (an item's `bursts`; ActionsFight._burst_on, Character.pelted, Wildlife.spook): moulded from snow, thrown for
## fun, they hurt no one, whoever is hit, and leave nothing lying there.

const Fights := preload("res://src/shared/game/people/fights.gd")
const Character := preload("res://src/shared/game/player/character.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const DuelView := preload("res://src/client/game/duel.gd")
const BALL := "resources:snowball"
const CELL := WorldData.CELL


## One who can be hit by a snowball: what the rules ask of a player there.
class _Friend extends Who:
	var id := 0
	var player_name := ""
	var hits := 0

	func is_dead() -> bool:
		return false

	func pelted(_item: Dictionary, _by := "") -> void:
		hits += 1


func run() -> void:
	_test_things()
	_test_friend()
	_test_ground()
	_test_pelted()
	_test_spook()


func _test_things() -> void:
	var item := Tools.weapon(BALL)
	_check(Tools.shoots(item) and Tools.bursts(item) and int(item.power) == 0, "a snowball is thrown and has no power")
	_check(not Tools.bursts(Tools.weapon("tools:flint_spear")), "a spear does not break up")
	_check(Mat.index(item.shot.bursts) == Mat.SNOW, "it breaks up into snow")
	var r: Dictionary = Crafting.BY_ID["resources:snowball"]
	_check(r.needs == {"resources:snow": 1} and r.get("at", "") == "", "moulded by hand out of snow")
	_check(DuelView.things([[BALL, 5], ["tools:flint_spear", 1]], 5) == ["tools:flint_spear"], "no weapon of a duel")


func _field() -> Dictionary:
	var w := WorldData.new(24, Vector2i(40, 40))
	for z in 40:
		for x in 40:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	var actions := WorldActions.new(w, Clock.new(), Rules.new())
	actions.placed = _placed(w)
	actions.fights = Fights.new()
	actions.fights.rules = Rules.new()
	actions.fights.rules.pvp = "off"
	var who := _Friend.new()
	who.id = 1
	who.player_name = "Ann"
	who.position = Vector3(20.5, 2.0, 30.5) * CELL
	who.item = BALL
	who.inventory.add(BALL, 3)
	return {"w": w, "actions": actions, "who": who}


func _drops(w: WorldData) -> int:
	var n := 0
	for key: Vector2i in w.drops:
		n += w.drops[key].size()
	return n


func _test_friend() -> void:
	var m := _field()
	var actions: WorldActions = m.actions
	var other := _Friend.new()
	other.id = 2
	other.position = Vector3(20.5, 2.0, 24.5) * CELL
	actions.people = [m.who, other]
	var struck := []
	actions.fights.hit.connect(func(_by, _to, _d, _i) -> void: struck.append(1))
	actions.attacked.connect(func(_by) -> void: struck.append(2))
	Dice.reseed(1)
	var done: Dictionary = actions.shoot(m.who, other.position, 1.0)
	_check(done.has("shot") and done.shot[0] == BALL and not done.get("hit", false), "a snowball flies at another player where fights are off")
	_check(m.who.inventory.count(BALL) == 2 and _drops(m.w) == 0, "it is gone from the bag and lies nowhere")
	actions.step_shots(done.shot[3] * 0.8)
	_check(other.hits == 0, "nobody is wet while it flies")
	actions.step_shots(done.shot[3] * 0.3)
	_check(other.hits == 1 and struck.is_empty() and actions.fights.tags.is_empty() and actions.fights.brave.is_empty(),
		"it hits as it gets there and is no attack")
	actions.step_shots(1.0)
	_check(other.hits == 1, "once")


func _test_ground() -> void:
	var m := _field()
	var done: Dictionary = m.actions.shoot(m.who, m.who.position + Vector3(0.0, 0.0, -5.0), 0.0)
	_check(is_equal_approx(done.shot[2].y, 2.0 * CELL), "one that met nothing comes down on the ground")
	for y in range(2, 6):
		for x in range(10, 31):
			m.w.set_cell(x, y, 27, Mat.STONE)
	done = m.actions.shoot(m.who, m.who.position + Vector3(0.0, 0.0, -5.0), 1.0)
	_check(done.shot[2].y > 2.2 * CELL and done.shot[2].z > 28.0 * CELL - 0.01, "one that met a wall breaks on it")


func _test_pelted() -> void:
	var c := Character.new()
	var item := Items.get_item(BALL)
	var health: float = c.vitals.health
	c.pelted(item, "Ann")
	_check(c.vitals.wet > 0.0 and c.vitals.warmth < Vitals.COMFORT and c.vitals.health == health, "a snowball wets and chills, and does not hurt")
	for i in 200:
		c.pelted(item)
	_check(c.vitals.wet <= Character.PELTED_WET + 0.001 and c.vitals.warmth >= Vitals.COLD, "however many hit, nobody is left cold")
	c.vitals.warmth = 20.0
	c.vitals.wet = 0.9
	c.pelted(item)
	_check(c.vitals.warmth == 20.0 and is_equal_approx(c.vitals.wet, 0.9), "one already cold and wet is no worse")


func _test_spook() -> void:
	var life := Wildlife.new()
	life.world = _field().w
	var a = life._add("animals:deer", Vector3(20.5, 2.0, 20.5) * CELL)
	var health: int = a.health
	life.spook(a, Vector3(20.5, 2.0, 25.5) * CELL)
	_check(a.hurt > 0.0 and a.health == health, "a deer takes fright unhurt")
	var pet = life._add("animals:deer", Vector3(22.5, 2.0, 20.5) * CELL)
	pet.owner = 1
	life.spook(pet, Vector3.ZERO)
	_check(pet.hurt <= 0.0, "a tame one minds it not")
