extends "res://tests/unit/beasts/yard_sheep_test.gd"
## The goats (backlog 2ав.9; wildlife_move.gd, actions_tame.gd, yard_flock.gd): a goat gives half the milk of a cow for half the
## food, a billy goat has down combed off him as wool is shorn; a wild flock has one billy goat and kids in it and lives in the
## rocks; a wild one, and one's own that follows, goes up a ledge of two cells where no other beast does, and flees that way; one
## told to stay keeps to the ground, and a fence holds it; the billy goat butts only who hit him.
## All of it is played on the game's own kinds: what a player is told of them.

const GOAT := "animals:goat"
const BILLY := "animals:billy_goat"
const KID := "animals:kid"
const COW := "animals:cow"
const DOWN := "animals:goat_down"
const MILK := "animals:milk"
const BUCKET := "tools:bucket"
const HAY := "resources:fiber"


func run() -> void:
	_test_milk()
	_test_down()
	_test_flock()
	_test_tamed()
	_test_kid()
	_test_ledge()
	_test_leap()
	_test_kept_down()
	_test_fence()
	_test_flees_up()
	_test_billy()
	w = null
	clock = null
	life = null
	placed = null
	yard = null
	feeder = {}


## Rock `high` cells over the meadow from the cell `x0` east.
func _ledge(x0: int, high: int) -> void:
	for z in 96:
		for x in range(x0, 96):
			for y in high:
				w.set_cell(x, 2 + y, z, Mat.STONE)


## Animal `a` sent to the cell `to` and led there for `seconds`: the highest it came.
func _sent(a: Wildlife.Animal, to: Vector3, seconds: float) -> float:
	var highest := a.pos.y
	for i in ceili(seconds / 0.05):
		a.target = to * CELL
		a.state = "walk"
		life._move(a, AiRules.SPECIES[a.kind], 0.05)
		highest = maxf(highest, a.pos.y)
	return highest


func _test_milk() -> void:
	_yard()
	var goat := _bird(GOAT)
	var spec: Dictionary = AiRules.SPECIES[GOAT]
	var cow: Dictionary = AiRules.SPECIES[COW]
	_check(spec.milk == cow.milk and spec.milk_most * 2 == cow.milk_most and is_equal_approx(spec.eats * 2.0, cow.eats), "half a cow's milk for half her food")
	var made := _shearer(BUCKET, goat)
	var who: Keeper = made[0]
	var actions: WorldActions = made[1]
	goat.shorn_at = clock.now() - spec.milk_days
	_check(actions.by_hand(who, goat) == "milk", "a goat with a full udder is milked")
	actions.tend(who, Vector2(0.0, -1.0))
	_check(who.inventory.count(MILK) == spec.milk_most and who.inventory.count(BUCKET) == 1, "into jugs, the bucket stays (%d)" % who.inventory.count(MILK))
	_check(actions.by_hand(who, goat) == "", "not twice")
	var billy := _bird(BILLY, 52.5)
	billy.shorn_at = clock.now() - 9.0
	_check(actions.by_hand(who, billy) == "", "a billy goat gives no milk")


func _test_down() -> void:
	var got := {}
	for tool: String in ["tools:iron_shears", "tools:flint_knife"]:
		_yard()
		var billy := _bird(BILLY)
		billy.shorn_at = clock.now() - AiRules.SPECIES[BILLY].wool_days
		var made := _shearer(tool, billy)
		var who: Keeper = made[0]
		var actions: WorldActions = made[1]
		_check(actions.by_hand(who, billy) == "shear", "a billy goat is combed with %s" % tool)
		actions.tend(who, Vector2(0.0, -1.0))
		got[tool] = who.inventory.count(DOWN)
		_check(actions.by_hand(who, billy) == "", "and then has to grow it again")
	_check(got["tools:iron_shears"] == AiRules.SPECIES[BILLY].wool_most and got["tools:flint_knife"] > 0 and got["tools:flint_knife"] < got["tools:iron_shears"],
		"shears take all the down, a knife less: %s" % [got])


## A wild flock: a goat leads it, one billy goat is in it, now and then a kid.
func _test_flock() -> void:
	_check(AiRules.ESCORTS.get(BILLY, "") == GOAT and AiRules.ESCORTS.get(KID, "") == GOAT, "the billy goat and the kids go with the goats")
	_yard()
	var spec: Dictionary = AiRules.SPECIES[GOAT]
	life.density = 1.0
	var bad := []
	var flocks := 0
	var kids := 0
	for i in 200:
		life.animals.clear()
		life._spawn_group(GOAT, 1 << 20, Rect2i(16, 16, 64, 64), 0.0)
		if life.animals.is_empty():
			continue
		flocks += 1
		kids += life.count(KID)
		if life.count(BILLY) != 1 or life.animals[0].kind != GOAT or life.animals.size() < spec.flock[0] or life.animals.size() > spec.flock[1] \
				or life.animals.any(func(a) -> bool: return a.tint != 0):
			bad.append([life.count(GOAT), life.count(BILLY), life.count(KID)])
	_check(flocks > 100 and bad.is_empty() and kids > 0, "each of %d flocks has one billy goat, %d kids in all %s" % [flocks, kids, bad])


func _test_tamed() -> void:
	_yard()
	var goat := life._add(GOAT, Vector3(48.5, 2.0, 48.5) * CELL)
	var made := _shearer(HAY, goat)
	var who: Keeper = made[0]
	var actions: WorldActions = made[1]
	var feeds := 0
	while goat.owner < 0 and feeds < 20:
		feeds += 1
		who.item = [HAY, "plants:grain"][feeds % 2]
		who.inventory.add(who.item, 1)
		goat.pos = who.position + Vector3(0.0, 0.0, -0.8)
		_check(actions.by_hand(who, goat) == "feed" and actions.ask(who, goat.id, "hand").has("swing"), "a wild goat eats %s from the hand" % who.item)
	_check(goat.owner == OWNER and feeds == AiRules.SPECIES[GOAT].tame_feeds, "after five feeds she is one's own (%d)" % feeds)


func _test_kid() -> void:
	_yard(Clock.SPRING)
	var goat := _bird(GOAT, 48.5, 48.5, 1)
	_bird(BILLY, 50.5, 50.5, 3)
	yard.step(Yard.EVERY)
	var fed := func(days: float) -> void:
		for i in ceili(days / 0.5):
			for a: Wildlife.Animal in life.animals:
				a.food = float(AiRules.SPECIES[a.kind].eats) * 2.0
				a.drink = float(AiRules.SPECIES[a.kind].drinks) * 2.0
			_go(0.5)
	fed.call(AiRules.SPECIES[GOAT].bears_days + 0.5)
	var kids := life.animals.filter(func(a: Wildlife.Animal) -> bool: return a.kind == KID)
	_check(kids.size() == 1 and kids[0].owner == OWNER and kids[0].stay == goat.stay and kids[0].tint in [1, 3], "a kid is born, of the coat of one of the two (%d)" % kids.size())
	# Before the next one comes.
	fed.call(AiRules.SPECIES[KID].grows_days)
	_check(life.count(KID) == 0 and life.count(GOAT) + life.count(BILLY) == 3, "and grows up")


## A ledge of two cells: a goat, a billy goat and a kid go up it and down again, a wolf and a sheep do not; of three, nobody.
func _test_ledge() -> void:
	for kind: String in [GOAT, BILLY, KID, WOLF, "animals:sheep", COW]:
		_yard()
		_ledge(52, 2)
		var a := life._add(kind, Vector3(49.5, 2.0, 48.5) * CELL)
		var climbs := kind in [GOAT, BILLY, KID]
		var top := _sent(a, Vector3(58.5, 4.0, 48.5), 12.0)
		_check((a.pos.x > 53.0 * CELL and is_equal_approx(a.pos.y, 4.0 * CELL)) if climbs else (top < 2.5 * CELL and a.pos.x < 52.0 * CELL),
			"%s %s a ledge of two cells (%s)" % [kind, "goes up" if climbs else "stays under", a.pos / CELL])
		if climbs:
			_sent(a, Vector3(46.5, 2.0, 48.5), 14.0)
			_check(a.pos.x < 51.0 * CELL and is_equal_approx(a.pos.y, 2.0 * CELL), "%s comes down again (%s)" % [kind, a.pos / CELL])
	_yard()
	_ledge(52, 3)
	var goat := life._add(GOAT, Vector3(49.5, 2.0, 48.5) * CELL)
	_check(_sent(goat, Vector3(58.5, 5.0, 48.5), 8.0) < 2.5 * CELL, "a cliff of three cells is too high for a goat")


## It leaps onto the ledge: lifted for a moment, then right on it, on the ground again.
func _test_leap() -> void:
	_yard()
	_ledge(52, 2)
	var goat := life._add(GOAT, Vector3(50.5, 2.0, 48.5) * CELL)
	var lifted := 0.0
	for i in 200:
		goat.target = Vector3(56.5, 4.0, 48.5) * CELL
		goat.state = "walk"
		life._move(goat, AiRules.SPECIES[GOAT], 0.05)
		lifted = maxf(lifted, goat.lift)
	_check(lifted > 0.15 and lifted <= Wildlife.LEDGE_HIGH + 0.001, "it leaps (%.2f)" % lifted)
	_check(goat.lift == 0.0 and goat.ledge == 0.0 and is_equal_approx(goat.pos.y, 4.0 * CELL), "and stands on the ledge (%.2f, %.2f)" % [goat.lift, goat.pos.y / CELL])


## One's own told to stay goes up no ledge; one that follows does.
func _test_kept_down() -> void:
	for stays: bool in [true, false]:
		_yard()
		_ledge(52, 2)
		var goat := _bird(GOAT, 49.5, 48.5)
		if not stays:
			goat.stay = Vector3.INF
		var top := _sent(goat, Vector3(58.5, 4.0, 48.5), 12.0)
		_check(top < 2.5 * CELL if stays else is_equal_approx(goat.pos.y, 4.0 * CELL), "a kept goat that %s: %s" % ["is told to stay keeps to the ground" if stays else "follows goes up", goat.pos / CELL])


## A pen holds goats, wild and kept: nobody gets over it, frightened or not.
func _test_fence() -> void:
	_yard()
	_pen(44, 47, 54, 57)
	var goat := _bird(GOAT, 49.5, 52.5)
	var wild := life._add(GOAT, Vector3(48.5, 2.0, 51.5) * CELL)
	var out := []
	for a: Wildlife.Animal in [goat, wild]:
		for to: Vector3 in [Vector3(60.5, 2.0, 52.5), Vector3(38.5, 2.0, 52.5), Vector3(49.5, 2.0, 64.5), Vector3(49.5, 2.0, 40.5)]:
			_sent(a, to, 5.0)
			var at := a.pos / CELL
			if at.x < 44.0 or at.x > 55.0 or at.z < 47.0 or at.z > 58.0:
				out.append([a.kind, a.owner, at])
	_check(out.is_empty(), "a fence holds them: %s" % [out])


## From a threat it runs up the rocks aside rather than straight on over the flat; where all is flat, straight on.
func _test_flees_up() -> void:
	_yard()
	var spec: Dictionary = AiRules.SPECIES[GOAT]
	var goat := life._add(GOAT, Vector3(48.5, 2.0, 48.5) * CELL)
	var north := Vector3(0.0, 0.0, -1.0)
	_check(life._flee_up(goat, spec, north).is_equal_approx(goat.pos + north * Wildlife.FLEE_FAR), "over flat land it flees straight away")
	_ledge(52, 2)
	var to: Vector3 = life._flee_up(goat, spec, north)
	_check(to.x > goat.pos.x + 2.0 and to.z < goat.pos.z, "with rocks to the east it turns to them (%s)" % [(to - goat.pos)])
	# A wolf by it: it ends up on the rock, the wolf under it.
	var wolf := life._add(WOLF, goat.pos + Vector3(-1.0, 0.0, 2.0))
	wolf.hunger = 1.0
	goat.near = true
	wolf.near = true
	var safe := false
	for i in 400:
		life.update(0.05)
		if goat.gone:
			break
		safe = safe or goat.pos.y > 3.9 * CELL
	_check(safe and not goat.gone and wolf.pos.y < 2.5 * CELL, "it gets away from a wolf up there (goat %s, wolf %s)" % [goat.pos / CELL, wolf.pos / CELL])


## A billy goat lets people by; hit, he warns, and then butts.
func _test_billy() -> void:
	_yard()
	var who := Keeper.new()
	life.people = [who]
	var billy := life._add(BILLY, Vector3(48.5, 2.0, 48.5) * CELL)
	var butts := []
	life.bit.connect(func(a: Wildlife.Animal, _who) -> void: butts.append(a))
	for i in 200:
		who.position = billy.pos + Vector3(1.0, 0.0, 0.0)
		life.update(0.05)
	_check(butts.is_empty() and billy.foe == null, "left in peace he goes for nobody")
	life.hurt(billy, 1, who.position, who)
	var seen := {}
	for i in 240:
		life.update(0.05)
		seen[billy.state] = true
	_check(seen.has("warn") and butts.size() > 0 and who.vitals.health < Vitals.MAX, "hit he warns and butts (%s, %d)" % [seen.keys(), butts.size()])
