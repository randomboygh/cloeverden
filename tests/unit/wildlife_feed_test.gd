extends "res://tests/unit/test_case.gd"
## The beasts among themselves (plan/design/creatures-ai.md, «Сценарии взаимодействия» 2): a
## pack takes prey one alone could not, a chase tires, a hunter's kill leaves a body it eats
## a while, scavengers come for the rest, a body eaten half is gnawed, eaten whole is gone,
## and a kill left rots away. Crows come down on the ripe beds they see and peck half
## their harvest off, never a bed a scarecrow keeps, and fly off from a scarecrow (backlog 2г
## item 19).


func run() -> void:
	_test_relations()
	var w := _meadow()
	_test_pack(w)
	_test_tiring(w)
	_test_scavengers(w)
	_test_rot(w)
	_test_crows(_meadow())


func _test_relations() -> void:
	_check(not AiRules.is_food("animals:wolf", "animals:deer") and AiRules.is_pack_food("animals:wolf", "animals:deer"),
		"a deer is too big for one wolf but not for its pack")
	_check(AiRules.is_pack_food("animals:wolf", "animals:boar"), "a full pack of wolves can take a boar")
	_check(not AiRules.is_pack_food("animals:wolf", "animals:bear"), "no pack of wolves takes a bear")
	_check(not AiRules.is_pack_food("animals:wolf", AiRules.HUMAN), "a person is no pack's prey here (Wildlife._strong_enough is)")
	_check(not AiRules.is_pack_food("animals:wolf", "animals:rabbit"), "a rabbit is a wolf's own prey, not the pack's")
	_check(AiRules.is_threat("animals:deer", "animals:wolf") and AiRules.is_threat("animals:boar", "animals:wolf"),
		"deer and boars fear wolves")
	_check(not AiRules.is_pack_food("animals:deer", "animals:boar"), "a herd of plant eaters hunts nobody")


## A flat meadow of grass, its top at cell 5.
func _meadow() -> WorldData:
	var size := WorldData.CHUNK * 4
	var w := WorldData.new(8, Vector2i(size, size))
	for z in size:
		for x in size:
			w.set_cell(x, 5, z, Mat.GRASS)
	return w


## Wildlife on meadow `w` at night with no one about and no new animals coming.
func _life(w: WorldData) -> Wildlife:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.0
	var far := Who.new()
	far.position = Vector3(-500.0, 3.0, -500.0)
	life.people = [far]
	life._settle_timer = -INF
	life.respawn_timer = -INF
	life._daylight = life.clock.daylight()
	for key: Vector2i in w.chunks:
		life._settled[key] = true
	return life


func _middle(life: Wildlife, w: WorldData, dx := 0.0, dz := 0.0) -> Vector3:
	var at := Vector3(WorldData.CHUNK * 2 + dx, 0.0, WorldData.CHUNK * 2 + dz) * WorldData.CELL
	at.y = life.ground(at.x, at.z)
	return at


func _animal(life: Wildlife, kind: String, at: Vector3) -> Wildlife.Animal:
	var a := Wildlife.Animal.new()
	a.kind = kind
	a.pos = at
	a.target = at
	a.radius = Wildlife.radius(AiRules.SPECIES[kind])
	a.wind = Wildlife.stamina(AiRules.SPECIES[kind])
	a.health = AiRules.SPECIES[kind].health
	life.animals.append(a)
	life._kin_of = -1
	return a


func _bodies(w: WorldData) -> Array:
	var out := []
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if d.size() > 3 and d[3] is Dictionary and d[3].has("body"):
				out.append(d)
	return out


## A lone wolf leaves a deer be; two of a pack hunt it, and the one that gets it leaves its
## body there and eats it a while, till it is fed; the body is a carcass till eaten half.
func _test_pack(w: WorldData) -> void:
	var life := _life(w)
	var wolf := _animal(life, "animals:wolf", _middle(life, w))
	wolf.hunger = 1.0
	var deer := _animal(life, "animals:deer", _middle(life, w, 8.0))
	life._decide(wolf, AiRules.SPECIES[wolf.kind])
	_check(wolf.state != "hunt", "a lone wolf does not hunt a deer (%s)" % wolf.state)
	var mate := _animal(life, "animals:wolf", _middle(life, w, 0.0, 2.0))
	mate.lead = wolf
	mate.hunger = 1.0
	life._decide(wolf, AiRules.SPECIES[wolf.kind])
	_check(wolf.state == "hunt" and wolf.prey == deer, "two wolves of a pack hunt a deer (%s %s)" % [wolf.state, wolf.cause])
	life._decide(deer, AiRules.SPECIES[deer.kind])
	_check(deer.state == "flee" and deer.cause == "animals:wolf", "the deer flees the wolves")

	var changed := []
	life.bodies_changed.connect(func(key: Vector2i) -> void: changed.append(key))
	deer.pos = wolf.pos + Vector3(0.3, 0.0, 0.0)
	deer.state = "wander"
	deer.target = deer.pos
	wolf.target = deer.pos
	life._catch(wolf, AiRules.SPECIES[wolf.kind])
	var bodies := _bodies(w)
	_check(deer.gone and bodies.size() == 1 and bodies[0][3].body == "animals:deer" and life.bodies.size() == 1
		and not changed.is_empty(), "the deer killed lies where it fell, its body known to the eaters")
	_check(wolf.state == "eat" and wolf.hunger == 1.0, "the wolf eats it, not fed at once")
	var t := 0.0
	while t < Wildlife.EAT_TIME * 1.5 and wolf.state == "eat":
		mate.think = 100.0
		life.update(0.1)
		t += 0.1
	var left: float = bodies[0][3].get("left", 1.0)
	_check(wolf.state != "eat" and wolf.hunger <= 0.01, "the wolf eats its fill in about EAT_TIME (%.1f s, %s %.2f, %.2f away)"
		% [t, wolf.state, wolf.hunger, wolf.pos.distance_to(bodies[0][1])])
	_check(left < 1.0 and left > Wildlife.GNAWED, "a wolf's meal is a share of a deer (%.2f left)" % left)
	_check(Items.get_item(bodies[0][0]).get("gnawed", "") != "", "a carcass names what it is gnawed into")

	# Hungry again it comes back to its kill (before it hunts again).
	wolf.hunger = 1.0
	life._decide(wolf, AiRules.SPECIES[wolf.kind])
	_check(wolf.state == "eat", "a hungry wolf goes back to its kill")
	bodies[0][3].left = Wildlife.GNAWED + 0.001
	var carcass: String = bodies[0][0]
	for i in 40:
		life.update(0.1)
	_check(bodies[0][0] == Items.get_item(carcass).gnawed and life.bodies.size() == 1,
		"eaten past half, the body is what is left of a carcass (%s)" % bodies[0][0])
	bodies[0][3].left = 0.001
	wolf.hunger = 1.0
	wolf.state = "eat"
	for i in 10:
		life.update(0.1)
	life._body_timer = 0.0
	life.update(0.1)
	_check(_bodies(w).is_empty() and life.bodies.is_empty(), "a body eaten whole is gone")

	# A full pack of three takes a boar too; two do not.
	life.animals.clear()
	life._kin_of = -1
	wolf = _animal(life, "animals:wolf", _middle(life, w))
	wolf.hunger = 1.0
	mate = _animal(life, "animals:wolf", _middle(life, w, 0.0, 2.0))
	mate.lead = wolf
	_animal(life, "animals:boar", _middle(life, w, 6.0))
	life._decide(wolf, AiRules.SPECIES[wolf.kind])
	_check(wolf.state != "hunt", "two wolves leave a boar be")
	var third := _animal(life, "animals:wolf", _middle(life, w, 0.0, -2.0))
	third.lead = wolf
	life._decide(wolf, AiRules.SPECIES[wolf.kind])
	_check(wolf.state == "hunt", "three wolves hunt a boar")
	life.animals.clear()
	life._kin_of = -1


## A hard run spends the wind: past it the runner goes at TIRED of its speed, and a hunter
## out of breath gives the chase up; the wolf runs longer than the deer.
func _test_tiring(w: WorldData) -> void:
	var life := _life(w)
	_check(Wildlife.stamina(AiRules.SPECIES["animals:wolf"]) > Wildlife.stamina(AiRules.SPECIES["animals:deer"]),
		"a wolf has more wind than a deer")
	var deer := _animal(life, "animals:deer", _middle(life, w))
	var spec: Dictionary = AiRules.SPECIES[deer.kind]
	deer.state = "flee"
	deer.target = deer.pos + Vector3(100.0, 0.0, 0.0)
	for i in 20:
		life._move(deer, spec, 0.1)
	var fresh := deer.vel.length()
	deer.wind = 0.0
	for i in 20:
		life._move(deer, spec, 0.1)
	var tired := deer.vel.length()
	_check(fresh > spec.speed * 0.9 and tired < spec.speed * (Wildlife.TIRED + 0.05),
		"a deer out of breath runs slower (%.1f, then %.1f)" % [fresh, tired])
	deer.state = "wander"
	deer.target = deer.pos
	life._move(deer, spec, 1.0)
	_check(deer.wind > 0.0, "and gets its wind back resting")

	life.animals.clear()
	var wolf := _animal(life, "animals:wolf", _middle(life, w))
	wolf.hunger = 1.0
	wolf.wind = 0.0
	var mate := _animal(life, "animals:wolf", _middle(life, w, 0.0, 2.0))
	mate.lead = wolf
	_animal(life, "animals:deer", _middle(life, w, 8.0))
	life._decide(wolf, AiRules.SPECIES[wolf.kind])
	_check(wolf.state != "hunt", "a wolf out of breath does not hunt")
	life.animals.clear()
	life._kin_of = -1


## By day crows come down to a body and eat at it, but keep off while a wolf is at it.
func _test_scavengers(w: WorldData) -> void:
	var life := _life(w)
	life.clock.time_of_day = 0.5
	life._daylight = life.clock.daylight()
	var at := _middle(life, w)
	var body: Array = w.add_drop("animals:carcass", at, 0.0, {"n": 1, "body": "animals:deer"})
	life.note_body(WorldData.chunk_key(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL)), body)
	var crow := _animal(life, "animals:crow", _middle(life, w, 10.0))
	crow.hunger = 1.0
	var wolf := _animal(life, "animals:wolf", at + Vector3(0.6, 0.0, 0.0))
	life._decide(crow, AiRules.SPECIES[crow.kind])
	_check(crow.state == "flee", "a crow keeps off a body a wolf is at (%s)" % crow.state)
	life.animals.erase(wolf)
	life._kin_of = -1
	crow.state = "wander"
	life._decide(crow, AiRules.SPECIES[crow.kind])
	_check(crow.state == "eat" and crow.flying, "a hungry crow flies to a body (%s)" % crow.state)
	for i in 100:
		crow.think = 100.0
		life.update(0.1)
	_check(not crow.flying and crow.hunger < 1.0 and float(body[3].get("left", 1.0)) < 1.0,
		"and eats at it (hunger %.2f)" % crow.hunger)
	life.animals.clear()
	life._kin_of = -1
	w.drops.clear()


## Found again after a load (find_bodies); a hunter's kill rots away on its day, one a
## person killed (no day) lies till taken.
func _test_rot(w: WorldData) -> void:
	var life := _life(w)
	var at := _middle(life, w)
	var deer := _animal(life, "animals:deer", at)
	var body: Array = life._leave_body(deer, AiRules.SPECIES["animals:wolf"])
	_check(not body.is_empty() and body[1].size() > 4, "a kill left has its day to rot")
	w.add_drop("animals:carcass", at + Vector3(2.0, 0.0, 0.0), 0.0, {"n": 1, "body": "animals:deer"})
	life.find_bodies()
	_check(life.bodies.size() == 2, "the bodies on the ground are found after a load")
	var actions := WorldActions.new(w, life.clock, Rules.new())
	actions.expire_sacks(life.clock.now() + Wildlife.ROT_DAYS + 0.1, [])
	_check(_bodies(w).size() == 1 and not _bodies(w)[0].size() > 4, "the kill rots away, the person's stays")
	var fox_spec: Dictionary = AiRules.SPECIES["animals:fox"]
	_check(life._leave_body(_animal(life, "animals:sparrow", at), fox_spec).is_empty(), "small prey is eaten whole")
	w.drops.clear()


## Ripe wheat on a row of beds of meadow `w` from `x0`, `n` of them, on its top cell (5).
func _ripe_row(w: WorldData, x0: int, z: int, n: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for i in n:
		var c := Vector3i(x0 + i, 5, z)
		w.set_cell(c.x, c.y, c.z, Mat.BED)
		w.set_field(c, ["plants:wheat", Plants.BY_ID["plants:wheat"].grow_days, 0.0])
		out.append(c)
	return out


## A crow by ripe beds in the day comes down on one and pecks half its harvest off; a scarecrow keeps the beds
## within its `scares_birds` cells and frightens a crow on the ground there off; one peck is all a bed takes.
func _test_crows(w: WorldData) -> void:
	var life := _life(w)
	life.clock.season = 1
	life.clock.time_of_day = 0.5
	life._daylight = life.clock.daylight()
	var actions := WorldActions.new(w, life.clock, Rules.new())
	life.farm = actions
	life.placed = _placed(w)
	var spec: Dictionary = AiRules.SPECIES["animals:crow"]
	_check(spec.pecks > 0.0 and spec.peck_takes > 0.0 and spec.peck_takes < 1.0, "crows peck the ripe beds")
	var mid := WorldData.CHUNK * 2
	var beds := _ripe_row(w, mid, mid - 4, 3)
	_check(actions.peckable(beds[0]), "a ripe bed under the open sky can be pecked")
	var crow := _animal(life, "animals:crow", _middle(life, w, 6.0, 4.0))
	var pecked: Variant = null
	for i in 3000:
		life.update(0.1)
		for c in beds:
			if WorldActions.pecked_of(w.field_at(c)) > 0.0:
				pecked = c
		if pecked != null:
			break
	_check(pecked != null and crow.state != "flee", "a crow came down on a ripe bed and pecked it (in %s)" % [crow.state])
	if pecked != null:
		_check(is_equal_approx(WorldActions.pecked_of(w.field_at(pecked)), spec.peck_takes) and not actions.peckable(pecked)
			and Plants.ripe(w.field_at(pecked)[0], w.field_at(pecked)[1]), "the bed keeps its ripe crop, %d%% pecked off, once" % roundi(spec.peck_takes * 100.0))
	# A scarecrow by the beds: no bed within its reach is chosen, one beyond it is.
	var scarecrow: Dictionary = life.placed.put("tools:scarecrow", Vector3i(mid - 1, 6, mid - 6))
	_check(not scarecrow.is_empty(), "a scarecrow stands by the beds")
	life._find_fires()
	var reach: float = Items.get_item("tools:scarecrow").scares_birds
	_check(reach >= 4.0 and life._kept(beds[1]) and life._kept(beds[2]), "the scarecrow keeps the beds near it")
	var far := _ripe_row(w, mid + 20, mid - 4, 1)[0]
	_check(not life._kept(far) and actions.bird_bed(crow.pos, 40.0, life._kept) == far,
		"a crow looking for a bed passes the kept ones for one beyond the scarecrow's reach")
	# A crow on the ground in the scarecrow's reach flies off.
	var near := _animal(life, "animals:crow", _middle(life, w, -1.0, -3.0))
	near.think = 0.0
	life._decide(near, spec)
	_check(near.state == "flee" and near.cause == "scarecrow", "a crow by a scarecrow flies off (%s, %s)" % [near.state, near.cause])
	# A crow pecking a bed a scarecrow is put up by gives it up.
	life.placed.fall_apart(scarecrow)
	life._find_fires()
	var bird := _animal(life, "animals:crow", Vector3((beds[1].x + 0.5) * WorldData.CELL, crow.pos.y, (beds[1].z + 0.5) * WorldData.CELL))
	bird.state = "peck"
	bird.cause = "peck"
	bird.bed = beds[1]
	bird.target = bird.pos
	_check(life._pecks(bird, spec) and bird.cause == "pecking", "a crow at its bed starts pecking")
	life.placed.put("tools:scarecrow", Vector3i(mid - 1, 6, mid - 6))
	life._find_fires()
	_check(not life._pecks(bird, spec) and bird.bed == null and bird.state == "wander", "a scarecrow put up sends it from the bed")
