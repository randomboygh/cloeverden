extends "res://tests/unit/test_case.gd"
## The cast nets (ActionsNet, NetCast; backlog 2ад line 8): where a throw falls, over the shoal ahead or where it was tapped, no farther than
## the net's range; which fish stay in it, more with the skill; they are drawn to the hand and go into the bag as it leaves the
## water, never as trophies; it is let go by one who walks off or puts it away; nothing is thrown on land or ice; what it
## costs; how it looks in the hand.

const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const NetCast := preload("res://src/shared/game/hands/net_cast.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")
const Hands := preload("res://src/client/view/figures/hands.gd")
const CastNet := preload("res://src/client/view/models/cast_net.gd")
const SMALL := "tools:small_fishing_net"
const MIDDLE := "tools:fishing_net"
const BIG := "tools:big_fishing_net"
const CELL := WorldData.CELL
const GROUND := 8
const BANK := Vector3(7.5, 9.0, 12.5)
const SHORE := 8


class Angler extends Who:
	var skills := SkillSet.new()
	var player_name := "Аня"
	var used := 0
	var deeds := []
	var tired := false

	func act(_action: String, _role := "") -> bool:
		return not tired

	func use_tool() -> void:
		used += 1

	func note(stat: String, _n: float = 1.0) -> void:
		deeds.append(stat)


func run() -> void:
	_test_way()
	_test_aim()
	_test_catch()
	_test_chance()
	_test_let_go()
	_test_no_water()
	_test_no_trophy()
	_test_full()
	_test_hands()
	_test_kinds()
	_test_view()


## [the hands, the one on the bank looking east over the water with net `item`, the animals].
func _case(item := BIG) -> Array:
	var w := WorldData.new(24, Vector2i(48, 24))
	w.sea_level = 0
	for z in 24:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			var bed := GROUND if x < SHORE else GROUND - 4
			for y in range(1, bed + 1):
				w.set_cell(x, y, z, Mat.DIRT)
			for y in range(bed + 1, GROUND + 1):
				w.set_cell(x, y, z, Mat.WATER)
	var life := Wildlife.new()
	life.world = w
	life.density = 0.0
	var actions := WorldActions.new(w, {"season": 2, "day": 0}, Rules.new())
	actions.wildlife = life
	var who := Angler.new()
	who.position = BANK * CELL
	who.facing = Vector2i(1, 0)
	who.item = item
	who.inventory.add(item, 1)
	life.people = [who]
	return [actions, who, life]


static func _fish(life: Wildlife, x: float, z := 12.5, kind := "animals:roach") -> Wildlife.Animal:
	var a := life._add(kind, Vector3(x, GROUND + 0.6, z) * CELL)
	a.vel = Vector2.ZERO
	return a


## With the whole skill of Fishing.
static func _master(who: Angler) -> void:
	who.skills.points["core:fishing"] = 1e9
	who.skills._level("core:fishing")


## The way of a net by its time goes on without a jump and ends in the hand.
func _test_way() -> void:
	var hand := Vector3(0.0, 1.0, 0.0)
	var at := Vector3(2.0, 0.0, 0.0)
	var last := NetCast.middle(0.0, hand, at, hand)
	_check(last == hand and NetCast.open(0.0) < 0.2, "it leaves the hand folded")
	var jump := 0.0
	var t := 0.0
	while t < NetCast.LIFTED:
		t += 0.01
		var now := NetCast.middle(t, hand, at, hand)
		jump = maxf(jump, now.distance_to(last))
		last = now
	_check(jump < 0.12 and last.distance_to(hand) < 0.01, "it comes back without a jump: %.3f" % jump)
	_check(NetCast.middle(NetCast.FALLS, hand, at, hand).is_equal_approx(at) and NetCast.open(NetCast.FALLS) == 1.0, "open where it falls")
	_check(NetCast.pulls(NetCast.SUNK) == 0 and NetCast.pulls(NetCast.DRAWN) == NetCast.PULLS and NetCast.drawn(NetCast.DRAWN) == 1.0, "drawn in by its pulls")


func _test_aim() -> void:
	var c := _case()
	var actions: WorldActions = c[0]
	var who: Angler = c[1]
	var life: Wildlife = c[2]
	_fish(life, 9.0, 11.0)
	for z: float in [12.5, 13.3, 13.9]:
		_fish(life, 12.0, z)
	var done := actions.throw_net(who)
	_check(done.line.is_equal_approx(who.line) and done.line.x > 11.5 * CELL and done.line.z > 13.0 * CELL and done.line.y > GROUND * CELL,
		"it goes over the shoal, not the nearest fish: %s" % done.line)
	_check(actions.throw_net(who) == {"swing": WorldActions.IDLE_SWING}, "one net at a time")
	actions.let_net_go(who)
	done = actions.throw_net(who, Vector3(10.5, 8.5, 10.5) * CELL)
	_check(absf(done.line.x - 10.5 * CELL) < 0.01 and absf(done.line.z - 10.5 * CELL) < 0.01, "a tap says where")
	actions.let_net_go(who)
	done = actions.throw_net(who, Vector3(30.5, 8.5, 12.5) * CELL)
	_check(absf(done.line.x - who.position.x - 6.0 * CELL) < 0.01, "no farther than its range: %s" % done.line)
	actions.let_net_go(who)
	life.animals.clear()
	done = actions.throw_net(who)
	_check(absf(done.line.x - who.position.x - 6.0 * CELL) < 0.01, "with no fish as far out as it goes: %s" % done.line)
	actions.let_net_go(who)
	who.tired = true
	_check(not actions.throw_net(who).has("line") and not who.line.is_finite(), "too tired, none is thrown")


## All of a shoal under it: they swim free till it falls, come in with it, fly into the bag; the net wears by one.
func _test_catch() -> void:
	var c := _case()
	var actions: WorldActions = c[0]
	var who: Angler = c[1]
	var life: Wildlife = c[2]
	_master(who)
	var shoal := []
	for i in 40:
		shoal.append(_fish(life, 11.0 + (i % 5) * 0.2, 12.0 + (i / 5) * 0.12))
	var beside := _fish(life, 11.0, 16.0)
	var flown := []
	actions.taken.connect(func(id: String, _from: Vector3, by: Object) -> void: flown.append([id, by]))
	var done := actions.throw_net(who, Vector3(11.5, 8.5, 12.5) * CELL)
	_check(done.swing > NetCast.LIFTED, "the hands are busy till it is back")
	actions.step_casts(NetCast.FALLS - 0.05)
	_check(shoal.all(func(a) -> bool: return not a.bait.is_finite()), "they swim on while it flies")
	actions.step_casts(0.1)
	var held: Array = actions.casts[who].fish.map(func(f: Array): return f[0])
	_check(held.size() > 28 and held.size() < 40, "most stay in it: %d of 40" % held.size())
	_check(shoal.all(func(a) -> bool: return a in held or a.hurt > 0.0) and beside.hurt > 0.0 and not beside in held, "the others flee")
	var was: float = held[0].pos.x
	actions.step_casts(NetCast.DRAWN - NetCast.FALLS - 0.2)
	_check(held[0].pos.x < was - 0.5 and who.inventory.count("animals:roach") == 0, "they are drawn in with it")
	actions.step_casts(0.2)
	_check(held.all(func(a) -> bool: return a.gone) and who.inventory.count("animals:roach") == held.size() and flown.size() == held.size()
		and flown[0] == ["animals:roach", who], "and are in the bag: %d" % who.inventory.count("animals:roach"))
	_check(who.said.size() == 1 and who.deeds.count("fished") == held.size(), "told of in one word: %s" % [who.said])
	_check(who.used == 0 and who.line.is_finite(), "it is not back yet")
	actions.step_casts(NetCast.LIFTED - NetCast.DRAWN + 0.01)
	_check(who.used == 1 and not who.line.is_finite() and actions.casts.is_empty() and who.skills.points_of("core:fishing") > 0.0, "then it is, worn by one")


func _test_chance() -> void:
	_check(absf(WorldActions.net_chance(0.5) - 0.6) < 0.01 and absf(WorldActions.net_chance(1.0) - 0.9) < 0.01, "six of ten at Fishing 5, nine at 10")
	# One another's float has, or another's net, is theirs.
	var c := _case()
	_master(c[1])
	var hooked := _fish(c[2], 11.0)
	hooked.bait = hooked.pos
	c[0].throw_net(c[1], hooked.pos)
	c[0].step_casts(NetCast.FALLS + 0.01)
	_check(c[0].casts[c[1]].fish.is_empty() and hooked.bait.is_finite() and hooked.hurt == 0.0, "one on a hook is left")


func _test_let_go() -> void:
	for how in ["walks", "puts away", "sleeps", "leaves"]:
		var c := _case()
		var actions: WorldActions = c[0]
		var who: Angler = c[1]
		_master(who)
		for i in 10:
			_fish(c[2], 11.0)
		actions.throw_net(who, Vector3(11.0, 8.5, 12.5) * CELL)
		actions.step_casts(NetCast.SUNK)
		var n: int = actions.casts[who].fish.size()
		match how:
			"walks":
				who.position.x -= 2.0
			"puts away":
				who.item = ""
			"sleeps":
				who.vitals.asleep = true
			"leaves":
				actions.let_net_go(who)
		actions.step_casts(0.05)
		_check(n > 0 and actions.casts.is_empty() and not who.line.is_finite() and c[2].animals.size() == 10
			and c[2].animals.all(func(a) -> bool: return not a.bait.is_finite() and a.hurt > 0.0), "one who %s lets them go" % how)


func _test_no_water() -> void:
	var c := _case()
	var actions: WorldActions = c[0]
	var who: Angler = c[1]
	var idle := {"swing": WorldActions.IDLE_SWING}
	who.facing = Vector2i(-1, 0)
	_check(actions.throw_net(who) == idle and who.said.size() == 1, "not on land: %s" % [who.said])
	_check(actions.throw_net(who, Vector3(5.5, 8.5, 12.5) * CELL) == idle, "nor where the ground is tapped")
	who.facing = Vector2i(1, 0)
	actions.world.water_frozen = true
	who.said.clear()
	_check(actions.throw_net(who) == idle and actions.casts.is_empty() and who.said.size() == 1, "nor on ice: %s" % [who.said])
	actions.world.water_frozen = false
	actions.wildlife = null
	_check(actions.throw_net(who).has("line"), "a world without animals has water still")
	actions.step_casts(5.0)
	_check(actions.casts.is_empty(), "and it comes back empty")


func _test_no_trophy() -> void:
	var c := _case()
	var who: Angler = c[1]
	var line: float = Items.get_item("animals:pike").trophy * 1000.0
	var r := Fishing.land(who, _fish(c[2], 11.0, 12.5, "animals:pike"), 1.0, false)
	_check(r.caught == "animals:pike" and not r.trophy and r.grams < line and r.grams > line * 0.9, "the heaviest of a net is under a trophy: %s" % r)
	_check(Fishing.land(who, c[2].animals[0], 1.0).trophy, "a rod's is one")


func _test_full() -> void:
	var c := _case()
	var who: Angler = c[1]
	_master(who)
	for i in 10:
		_fish(c[2], 11.0)
	who.inventory.add("materials:planks", 1 << 20)
	c[0].throw_net(who, Vector3(11.0, 8.5, 12.5) * CELL)
	c[0].step_casts(NetCast.FALLS + 0.01)
	c[0].step_casts(NetCast.DRAWN)
	_check(c[2].animals.size() == 10 and who.inventory.count("animals:roach") == 0 and c[2].animals.all(func(a) -> bool: return not a.bait.is_finite()),
		"with the bag full they swim off")


func _test_hands() -> void:
	var c := _case()
	var actions: WorldActions = c[0]
	var who: Angler = c[1]
	_check(actions.front_kind(who) == "fish" and actions.act_in_front(who, 20).has("line"), "the action button throws it")
	actions.let_net_go(who)
	_check(actions.dig_at(who, Vector3i(10, GROUND, 12), Vector3i.UP).has("line") and actions.world.get_cell(10, GROUND, 12) == Mat.WATER, "a tap too")


## The three: each wider, later and dearer than the one before, each with its colours and pictures.
func _test_kinds() -> void:
	var wide := 0.0
	var level := 0
	var cord := 0
	var looks := []
	for id: String in [SMALL, MIDDLE, BIG]:
		var item := Items.get_item(id)
		var r := Crafting.get_recipe(id)
		_check(WorldActions.net_radius(id) > wide and int(r.level) > level and int(r.needs["materials:cord"]) > cord, "%s is wider, later and dearer" % id)
		wide = WorldActions.net_radius(id)
		level = int(r.level)
		cord = int(r.needs["materials:cord"])
		var look := Hands.net_look(id)
		_check(look.radius == wide and look.cord.size() == 3 and not look.cord in looks, "%s has colours of its own" % id)
		looks.append(look.cord)
		_check(item.tool == "cast_net" and Tools.role_of(id) == "fish", "%s is a tool of fishing" % id)
	_check(Hands.net_look("tools:fishing_rod").is_empty(), "a rod is no net")


## The net drawn: hidden till it leaves the hand, then seen till it is lifted; it tells of its fall, its pulls and its end once each.
func _test_view() -> void:
	var net := CastNet.new()
	var told := []
	var seen := 0
	for i in 150:
		net.step(1.0 / 30.0, Hands.net_look(BIG), Vector3(2.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0))
		seen += int(net.visible)
		if net.made != CastNet.NONE:
			told.append(net.made)
			net.made = CastNet.NONE
	_check(told == [CastNet.FELL, CastNet.PULLED, CastNet.PULLED, CastNet.PULLED, CastNet.LIFTED], "what it made: %s" % [told])
	_check(absi(seen - roundi((NetCast.LIFTED - NetCast.LEAVES) * 30.0)) <= 1 and not net.visible, "seen while it is out: %d" % seen)
	net.rest()
	_check(net.clock == INF and not net.away(), "and rests")
	net.free()
