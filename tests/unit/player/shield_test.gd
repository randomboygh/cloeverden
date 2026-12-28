extends "res://tests/unit/test_case.gd"
## Shields (Guards, Protocol.GUARD): one held up takes its share of what comes from before the body, a player's blow, a shot
## and a beast's bite, for strength and wear; with one up nobody strikes; the client raises it, offers its button with an
## enemy near and puts it into the hand beside the weapon.

const PlayerLink := preload("res://src/server/player_link.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Guards := preload("res://src/shared/game/people/guards.gd")
const Controls := preload("res://src/client/input/controls.gd")
const Shield := preload("res://src/client/input/work/shield.gd")

const SIZE := 32
const FEET := 2
const HERE := Vector3i(16, FEET, 16)
const SWORD := "tools:wooden_sword"
const BOW := "tools:wooden_bow"
const SHIELD := "tools:wooden_shield"
const WICKER := "tools:wicker_shield"
## The shares of a blow the user picked, by shield (decision of 2026-12-27).
const TAKES := {WICKER: 0.3, SHIELD: 0.4, "tools:copper_shield": 0.5, "tools:bronze_shield": 0.55,
	"tools:iron_shield": 0.65, "tools:steel_shield": 0.75}

var s: Session
var a: PlayerLink
var b: PlayerLink
var _seq := 0


func run() -> void:
	_test_items()
	_test_blow()
	_test_side()
	_test_tired()
	_test_shot()
	_test_bite()
	_test_hands()
	_test_told()
	_test_client()


func _begin() -> void:
	var w := WorldData.new(8, Vector2i(SIZE, SIZE))
	for z in SIZE:
		for x in SIZE:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var rules := Rules.new()
	rules.newcomer_minutes = 0
	s = Session.new(w, null, Clock.new(), rules, Placed.new())
	s.placed.read_footprints()
	a = _player(1, HERE, Vector2i(1, 0))
	b = _player(2, HERE + Vector3i(2, 0, 0), Vector2i(-1, 0))
	a.who.hands = [SWORD, ""]
	b.who.hands = [SWORD, SHIELD]
	b.who.inventory.add(SHIELD, 1)


func _player(id: int, at: Vector3i, faces: Vector2i) -> PlayerLink:
	var link := PlayerLink.new(s)
	link.who.id = id
	link.who.player_name = "P%d" % id
	link.requests.paced = false
	link.who.teleport((Vector3(at) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL)
	link.who.feet_cell = at
	link.who.facing = faces
	return link


func _end() -> void:
	a.leave()
	b.leave()
	s.close()


func _ask(link: PlayerLink, kind: String, args: Array) -> Variant:
	_seq += 1
	return link.requests.handle(Protocol.request(kind, _seq, args))[1]


## Raises `link`'s shield as if it had been up for a while.
func _raise(link: PlayerLink) -> bool:
	var up: bool = _ask(link, Protocol.GUARD, [true]) == true
	link.who.guard_from -= 1.0
	return up


## The health a blow of `a` takes from `b`.
func _hurt() -> float:
	var was: float = b.who.vitals.health
	a.who.vitals.stamina = a.who.vitals.MAX
	_ask(a, Protocol.FRONT, [FEET + 4])
	return was - b.who.vitals.health


func _test_items() -> void:
	for id: String in TAKES:
		_check(is_equal_approx(Guards.share_of(id), TAKES[id]) and Items.get_item(id).guard_sound != "", "%s takes %d%%" % [id, roundi(TAKES[id] * 100)])
		_check(Crafting.BY_ID.has(id), "%s can be made" % id)
	_check(Guards.share_of(SWORD) == 0.0 and Guards.share_of("") == 0.0, "a sword takes none")
	_check(Guards.shield_in([WICKER, SHIELD]) == SHIELD and Guards.shield_in([SWORD, ""]) == "", "of two the better is held up")


func _test_blow() -> void:
	_begin()
	var whole := _hurt()
	_check(whole > 0.0, "a shield not held up takes nothing: %.1f" % whole)
	_check(_raise(b) and b.who.guard == SHIELD, "a shield in the other hand is raised")
	var stamina: float = b.who.vitals.stamina
	_check(is_equal_approx(_hurt(), whole * 0.6), "held up it takes 40% of the blow")
	_check(is_equal_approx(stamina - b.who.vitals.stamina, Vitals.COSTS.block), "for strength")
	_check(b.who.inventory.worn(b.who.inventory.slots.find_custom(func(t) -> bool: return t != null and t[0] == SHIELD)) == 1, "and it wears")
	_check(_ask(b, Protocol.GUARD, [false]) == true and is_equal_approx(_hurt(), whole), "lowered, the blow lands whole")
	_ask(b, Protocol.GUARD, [true])
	_check(is_equal_approx(_hurt(), whole), "one thrown up in the moment of the blow does not cover yet")
	b.who.guard_from -= 1.0
	for i in 298:
		b.who.inventory.wear_tool(SHIELD, 300)
	b.who.check_moves = true
	_check(_hurt() < whole and b.who.inventory.count(SHIELD) == 0 and b.who.guard == "", "the last blow it takes breaks it, and it is up no more")
	_end()


func _test_side() -> void:
	_begin()
	_raise(b)
	var front := _hurt()
	b.who.facing = Vector2i(-1, 1)
	_check(is_equal_approx(_hurt(), front), "a little aside is still before it")
	for way: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0)]:
		b.who.facing = way
		_check(_hurt() > front, "from the side and from behind it covers nothing: %s" % way)
	_end()


func _test_tired() -> void:
	_begin()
	var whole := _hurt()
	_raise(b)
	b.who.vitals.stamina = Vitals.COSTS.block - 1.0
	_check(is_equal_approx(_hurt(), whole) and b.who.guard == "", "with no strength the blow lands whole and the shield goes down")
	_end()


func _test_shot() -> void:
	_begin()
	a.who.hands = [BOW, ""]
	a.who.inventory.add(BOW, 1)
	a.who.inventory.add(Tools.weapon(BOW).ammo, 5)
	reseed("shield_test._test_shot")
	var shot := func() -> float:
		var was: float = b.who.vitals.health
		for i in 5:
			a.who.vitals.stamina = a.who.vitals.MAX
			s.actions.shoot(a.who, b.who.position, 1.0)
			if b.who.vitals.health < was:
				break
			a.who.inventory.add(Tools.weapon(BOW).ammo, 1)
		return was - b.who.vitals.health
	var whole: float = shot.call()
	_raise(b)
	_check(whole > 0.0 and is_equal_approx(shot.call(), whole * 0.6), "an arrow is taken as a blow is")
	_end()


func _test_bite() -> void:
	_begin()
	var wolf: Wildlife.Animal = Wildlife.Animal.new()
	wolf.kind = "animals:wolf"
	wolf.pos = a.who.position
	var spec: Dictionary = AiRules.SPECIES[wolf.kind]
	var bite := func() -> float:
		var was: float = b.who.vitals.health
		s.wildlife._land_bite(wolf, spec, b.who)
		return was - b.who.vitals.health
	var whole: float = bite.call()
	_raise(b)
	_check(is_equal_approx(whole, float(spec.bite)) and is_equal_approx(bite.call(), whole * 0.6), "a wolf's bite too")
	_end()


## What a client cannot do with it, and what the one who holds it up may not.
func _test_hands() -> void:
	_begin()
	_check(_ask(a, Protocol.GUARD, [true]) == false and a.who.guard == "", "no shield is raised that is in no hand")
	b.who.check_moves = true
	b.who.inventory.remove(SHIELD, 1)
	_check(_ask(b, Protocol.GUARD, [true]) == false, "nor one the bag has not")
	b.who.inventory.add(SHIELD, 1)
	b.who.inventory.add(SWORD, 1)
	_check(_ask(b, Protocol.GUARD, ["yes"]) == null and _ask(b, Protocol.GUARD, []) == null, "it is only on or off")
	_raise(b)
	_check(is_equal_approx(b.who.guard_pace(), 0.5) and b.who.load_pace() <= 0.5, "with one up the walk is half as fast")
	var health: float = a.who.vitals.health
	_check(_ask(b, Protocol.FRONT, [FEET + 4]) == {} and a.who.vitals.health == health, "and nobody strikes")
	_check(_ask(b, Protocol.DRAW, [true]) == false and _ask(b, Protocol.SHOOT, [a.who.position]) == {}, "nor shoots")
	b.who.hands = [SWORD, ""]
	s.guards.step(s.players)
	_check(b.who.guard == "", "put out of the hand it is up no more")
	b.who.hands = [SWORD, SHIELD]
	b.who.body.swimming = true
	_check(_ask(b, Protocol.GUARD, [true]) == false, "a swimmer holds none up")
	_end()


func _test_told() -> void:
	_begin()
	_raise(b)
	var told := _events(a.flush(), Protocol.PEOPLE)
	_check(told.size() > 0 and told[-1][0][5] & Protocol.GUARDING != 0, "the others see it up")
	b.flush()
	_hurt()
	var own := _events(b.flush(), Protocol.BLOCKED)
	var seen := _events(a.flush(), Protocol.BLOCKED)
	_check(own == [[0, SHIELD, a.who.position, true]] and seen.size() == 1 and seen[0][0] == a._number(b.who),
		"both hear of the blow it took: %s %s" % [own, seen])
	_end()


func _events(bytes: Array, kind: String) -> Array:
	var out := []
	for one: PackedByteArray in bytes:
		var msg := Protocol.decode(one)
		if msg.size() == 2 and msg[0] == kind:
			out.append(msg[1])
	return out


class _Answer:
	func then(_c: Callable) -> void:
		pass


class _Net:
	var asked := []

	func request(kind: String, args: Array) -> _Answer:
		asked.append([kind, args])
		return _Answer.new()


class _Aim:
	func cancel() -> void:
		pass

	func cancel_blow() -> void:
		pass


class _Hands:
	var hands := [SWORD, SHIELD]
	var aim := _Aim.new()
	var stroke := {}


class _Sound:
	func play(_id: String, _at: Vector3) -> void:
		pass


class _Game:
	var controls := _Hands.new()
	var net := _Net.new()
	var character := preload("res://src/shared/game/player/character.gd").new()
	var player := {"position": Vector3.ZERO, "guarding": false, "guard_way": Vector2.ZERO}
	var wildlife := {"animals": []}
	var others = null
	var duel = null
	var team = null
	var sound := _Sound.new()
	var fight_fx = null

func _test_client() -> void:
	var g := _Game.new()
	g.character.body = preload("res://src/shared/game/player/body.gd").new()
	var shield := Shield.new(g)
	shield.step(1.0, true)
	_check(not shield.offered(), "no button with nobody near")
	var wolf: Wildlife.Animal = Wildlife.Animal.new()
	wolf.pos = Vector3(3.0, 0.0, 0.0)
	wolf.state = "wander"
	g.wildlife.animals.append(wolf)
	shield.step(1.0, true)
	_check(not shield.offered(), "nor by a wolf that goes its way")
	wolf.state = "charge"
	shield.step(1.0, true)
	_check(shield.offered() and not shield.up, "with one that attacks the button is there")
	shield.hold(true)
	shield.step(0.02, true)
	_check(shield.up and g.net.asked == [[Protocol.GUARD, [true]]] and g.character.guard == SHIELD and g.player.guarding
		and g.player.guard_way.x > 0.0, "held, the shield is up, turned to the wolf")
	shield.took(0, SHIELD, Vector3(3.0, 0.0, 0.0), false)
	shield.step(0.02, true)
	_check(not shield.up and g.character.guard == "", "gone down by the server's word it stays down while the button is held on")
	shield.hold(true)
	shield.step(0.02, true)
	shield.hold(false)
	shield.step(0.02, true)
	_check(not shield.up and g.net.asked[-1] == [Protocol.GUARD, [false]], "let go it is lowered")
	g.wildlife.animals.clear()
	shield.step(1.0, true)
	_check(shield.offered(), "the button stays a moment")
	shield.step(5.0, true)
	shield.step(1.0, true)
	_check(not shield.offered(), "and goes")
	g.controls.hands = [SWORD, ""]
	wolf.state = "charge"
	g.wildlife.animals.append(wolf)
	shield.step(1.0, true)
	_check(not shield.offered(), "without a shield there is none")
