extends "res://tests/unit/beasts/yard_sheep_test.gd"
## The cows of a yard (backlog 2х.12; actions_tame.gd, yard_flock.gd, wildlife_fight.gd): once a day an empty bucket in the
## hand milks one whose udder is full, calf or no calf, and stays an empty bucket; her udder is seen full and milked; a wild
## herd has one bull and now and then a calf, and a cow of it is one's own after eight feeds; a wild bull lets people by, paws
## the ground at the one who hit it and only then charges, a tame one never does; a wolf comes for a calf and not for a grown
## one; a body as big as a cow's gets in by a doorway to sleep under a roof.
## What is played on the game's own kinds is what a player is told of them; the ways home are the sheep's with a cow's body.

const COW := "animals:cow"
const BULL := "animals:bull"
const CALF := "animals:calf"
const MILK := "animals:milk"
const BUCKET := "tools:bucket"
const HAY := "resources:fiber"


func run() -> void:
	var broad: Dictionary = AiRules.SPECIES[COW].merged({"id": SHEEP, "title": "Cow", "grazes": 0.0, "drinks": 0.0, "tame_food": [FOOD],
		"dung": "", "count": 0}, true)
	AiRules.SPECIES[SHEEP] = broad
	_test_milking()
	_test_gives_no_milk()
	_test_udder()
	_test_herd()
	_test_tamed()
	_test_calf()
	_test_bull()
	_test_bull_let_be()
	_test_prey()
	_test_barn()
	_test_walks_in()
	AiRules.SPECIES.erase(SHEEP)
	w = null
	clock = null
	life = null
	placed = null
	yard = null
	feeder = {}


func _test_milking() -> void:
	_yard()
	var cow := _bird(COW)
	var spec: Dictionary = AiRules.SPECIES[COW]
	var most: int = spec.milk_most
	var made := _shearer(BUCKET, cow)
	var who: Keeper = made[0]
	var actions: WorldActions = made[1]
	var north := Vector2(0.0, -1.0)
	cow.shorn_at = clock.now() - 0.9 * spec.milk_days
	_check(actions.front_kind(who) == "stroke" and actions.by_hand(who, cow) == "", "milked not a day ago, she is stroked with a bucket in the hand (%s)" % actions.front_kind(who))
	cow.shorn_at = clock.now() - spec.milk_days
	_check(actions.front_kind(who) == "milk" and actions.by_hand(who, cow) == "milk", "with her udder full she is milked")
	var done := actions.tend(who, north)
	_check(who.inventory.count(MILK) == most and most == 4 and done.milked == most, "four jugs of milk are in the bag (%d)" % who.inventory.count(MILK))
	_check(who.inventory.count(BUCKET) == 1 and who.inventory.count("tools:bucket_full") == 0, "and the bucket is as it was, empty")
	_check(cow.idle >= done.swing, "she stands still all the while (%.1f s)" % cow.idle)
	_check(is_equal_approx(done.swing, spec.tend_swing * most) and not actions.gives_now(cow) and yard.shown(cow)[4] == 0, "it took a while (%.1f s), and her milk comes anew" % done.swing)
	_check(actions.ask(who, cow.id, "hand") == {} and who.inventory.count(MILK) == most, "she is not milked twice")
	yard.step(Yard.EVERY)
	cow.food = float(spec.eats) * 2.0
	cow.drink = float(spec.drinks) * 2.0
	_go(spec.milk_days + 0.01)
	_check(actions.gives_now(cow) and yard.shown(cow)[4] == 10 and life.count(CALF) == 0, "a day later her udder is full again, and there is no calf")
	_check(actions.ask(who, cow.id, "hand").has("milked") and who.inventory.count(MILK) == most * 2, "asked for by her number she is milked")
	# With no room in the bag the milk stands at the feet.
	cow.shorn_at = clock.now() - spec.milk_days
	for i in who.inventory.slots.size():
		if who.inventory.slots[i] == null or who.inventory.slots[i][0] == MILK:
			who.inventory.slots[i] = ["resources:stone", Items.stack_size("resources:stone")]
	actions.tend(who, north)
	_check(who.inventory.count(MILK) == 0 and _lying(MILK) == most, "with no room in the bag it stands at the feet (%d)" % _lying(MILK))


## Nothing but an empty bucket milks, and only a cow of one's own that is fed.
func _test_gives_no_milk() -> void:
	_yard()
	var cow := _bird(COW)
	cow.shorn_at = clock.now() - 5.0
	var made := _shearer("tools:bucket_full", cow)
	var who: Keeper = made[0]
	var actions: WorldActions = made[1]
	_check(actions.by_hand(who, cow) == "", "a bucket full of water does not milk")
	who.item = "tools:iron_shears"
	_check(actions.by_hand(who, cow) == "", "nor do shears, she has no wool")
	who.item = ""
	_check(actions.front_kind(who) == "stroke", "a bare hand strokes her")
	who.item = BUCKET
	who.inventory.add(BUCKET, 1)
	_check(actions.by_hand(who, cow) == "milk", "an empty one does")
	for kind: String in [BULL, CALF]:
		var other := _bird(kind)
		other.shorn_at = clock.now() - 5.0
		_check(actions.by_hand(who, other) == "" and actions.ask(who, other.id, "hand") == {}, "%s gives no milk" % kind)
		life._remove(other)
	cow.owner = -1
	_check(actions.by_hand(who, cow) == "" and actions.ask(who, cow.id, "hand") == {}, "a wild one is not milked")
	cow.owner = OWNER + 1
	_check(actions.ask(who, cow.id, "hand") == {} and who.inventory.count(MILK) == 0, "nor another's")
	cow.owner = OWNER
	feeder.items.take_all()
	cow.shorn_at = clock.now()
	cow.food = 0.0
	cow.pasture = 0.0
	cow.land_at = clock.now() + 100.0
	_go(2.0)
	_check(not actions.gives_now(cow) and yard.shown(cow)[4] == 0, "a hungry one gives none (%d of 10)" % yard.shown(cow)[4])


## Her udder is seen: full on a wild one and on one that may be milked, small on one just milked.
func _test_udder() -> void:
	_yard()
	var spec: Dictionary = AiRules.SPECIES[COW]
	var looks := []
	for tenths in 11:
		looks.append(AiRules.wool_look(spec, tenths / 10.0))
	_check(looks == [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0], "milked till it is whole again: %s" % [looks])
	_check(CreaturePictures.rows_of(spec) == 3 * 5 * 2 and CreaturePictures.rows_of(AiRules.SPECIES[BULL]) == 3 * 5, "her picture has each breed with both")
	var wild := life._add(COW, Vector3(60.5, 2.0, 60.5) * CELL)
	_check(life.body_data(wild) == {"n": 1, "body": COW}, "a wild one's is full")
	var cow := _bird(COW, 48.5, 48.5, 1)
	_check(life.body_data(cow) == {"n": 1, "body": COW, "tint": 1, "wool": 1}, "one just milked is seen so: %s" % [life.body_data(cow)])


## A wild herd: a cow leads it, one bull is in it, and about one in four of the rest is a calf; all of the wild coat.
func _test_herd() -> void:
	_check(AiRules.ESCORTS.get(BULL, "") == COW and AiRules.ESCORTS.get(CALF, "") == COW, "the bull and the calves go with the cows")
	_yard()
	var spec: Dictionary = AiRules.SPECIES[COW]
	life.density = 1.0
	_check(is_equal_approx(life.wanted(BULL) * (spec.flock[0] + spec.flock[1]) * 0.5, life.wanted(COW)) and is_equal_approx(life.wanted(CALF), life.wanted(COW) * spec.wild_young),
		"as many bulls are wanted as herds, a calf to four cows (%.2f, %.2f, %.2f)" % [life.wanted(COW), life.wanted(BULL), life.wanted(CALF)])
	var bad := []
	var all := {COW: 0, BULL: 0, CALF: 0}
	var herds := 0
	for i in 200:
		life.animals.clear()
		life._spawn_group(COW, 1 << 20, Rect2i(16, 16, 64, 64), 0.0)
		if life.animals.is_empty():
			continue
		herds += 1
		for kind: String in all:
			all[kind] += life.count(kind)
		if life.count(BULL) != 1 or life.animals[0].kind != COW or life.count(COW) + life.count(CALF) + 1 != life.animals.size() \
				or life.animals.size() < spec.flock[0] or life.animals.size() > spec.flock[1] or life.animals.any(func(a) -> bool: return a.tint != 0):
			bad.append([life.count(COW), life.count(BULL), life.count(CALF)])
	_check(herds > 100 and bad.is_empty(), "each of %d herds has one bull, a cow leads it %s" % [herds, bad])
	var young: float = float(all[CALF]) / (all[CALF] + all[COW] - herds)
	_check(absf(young - spec.wild_young) < 0.07, "and a calf now and then: %s" % [all])


## Eight handfuls of grass or grain, and a wild cow is one's own, and may be milked at once; she is not taken into the bag.
func _test_tamed() -> void:
	_yard()
	var cow := life._add(COW, Vector3(48.5, 2.0, 48.5) * CELL)
	var made := _shearer(HAY, cow)
	var who: Keeper = made[0]
	var actions: WorldActions = made[1]
	who.inventory.add(HAY, 20)
	var feeds := 0
	while cow.owner < 0 and feeds < 20:
		feeds += 1
		who.item = [HAY, "plants:grain"][feeds % 2]
		who.inventory.add(who.item, 1)
		cow.pos = who.position + Vector3(0.0, 0.0, -0.8)
		_check(actions.by_hand(who, cow) == "feed" and actions.ask(who, cow.id, "hand").has("swing"), "a wild cow eats %s from the hand" % who.item)
	_check(cow.owner == OWNER and feeds == 8, "after eight feeds she is one's own (%d)" % feeds)
	who.item = BUCKET
	who.inventory.add(BUCKET, 1)
	_check(actions.by_hand(who, cow) == "milk", "and her udder is full")
	_check(AiRules.SPECIES[COW].get("live_item", "") == "", "she goes into no bag")


## With a bull in the yard a cow bears a calf in eight days of spring, of the coat of one of the two; it is grown up in six.
func _test_calf() -> void:
	_yard(Clock.SPRING)
	var cow := _bird(COW, 48.5, 48.5, 1)
	var bull := _bird(BULL, 50.5, 50.5, 4)
	var spec: Dictionary = AiRules.SPECIES[COW]
	yard.step(Yard.EVERY)
	var fed := func(days: float) -> void:
		for i in ceili(days / 0.5):
			for a: Wildlife.Animal in life.animals:
				a.food = float(AiRules.SPECIES[a.kind].eats) * 2.0
				a.drink = float(AiRules.SPECIES[a.kind].drinks) * 2.0
			_go(0.5)
	fed.call(spec.bears_days - 0.5)
	_check(life.count(CALF) == 0 and yard.shown(cow)[5] == 9, "a week on she carries it still (%d of 10)" % yard.shown(cow)[5])
	fed.call(1.0)
	var calves := life.animals.filter(func(a: Wildlife.Animal) -> bool: return a.kind == CALF)
	_check(calves.size() == 1 and calves[0].owner == OWNER and calves[0].stay == cow.stay, "in eight days a calf is born beside her, her owner's (%d)" % calves.size())
	fed.call(AiRules.SPECIES[CALF].grows_days + 0.5)
	_check(life.count(CALF) == 0 and life.count(COW) + life.count(BULL) == 3, "and is grown up in six: %d cows, %d bulls" % [life.count(COW), life.count(BULL)])
	_check(not bull.gone and yard.shown(bull)[4] == -1, "the bull gives nothing of his own")


## A wild bull with someone beside it: how it is after `seconds`, and the states it went through.
func _watch(bull: Wildlife.Animal, seconds: float) -> Dictionary:
	var seen := {}
	for i in ceili(seconds / 0.05):
		life.update(0.05)
		seen[bull.state] = true
	return seen


## A wild bull hit paws the ground first, standing where it is, and then goes for the one who did it, twice.
func _test_bull() -> void:
	_yard()
	var bull := life._add(BULL, Vector3(48.5, 2.0, 48.5) * CELL)
	var spec: Dictionary = AiRules.SPECIES[BULL]
	var who := Keeper.new()
	who.position = bull.pos + Vector3(1.5, 0.0, 0.0)
	life.people = [who]
	var butted := []
	life.bit.connect(func(a: Wildlife.Animal, _who) -> void: butted.append(a))
	var seen := {}
	bull.facing = -1.0
	life.hurt(bull, 1, who.position, who, 0.3)
	life.hurt(bull, 1, who.position, who, 0.3)
	seen = _watch(bull, 0.2)
	_check(bull.foe == who and not seen.has("warn") and not seen.has("charge") and bull.facing == -1.0 and who.said.is_empty(),
		"till the blow lands on it a bull knows nothing of it, be there two of them: %s" % [seen.keys()])
	_watch(bull, 0.2)
	_check(bull.state == "warn" and bull.facing == 1.0 and who.said.size() == 1 and who.said[0].begins_with("Bull is threatening"),
		"a bull hit turns to the one who did it and warns them: %s %s" % [bull.state, who.said])
	var at := bull.pos
	seen = _watch(bull, 0.7)
	_check(seen.keys() == ["warn"] and bull.pos.is_equal_approx(at), "it stands and paws the ground: %s" % [seen.keys()])
	var left := bull.warn
	life.hurt(bull, 1, who.position, who)
	_check(bull.state == "warn" and is_equal_approx(bull.warn, left) and who.said.size() == 1, "a second blow changes nothing in it")
	seen = _watch(bull, Wildlife.WARN - 0.7 - 0.2)
	_check(not seen.has("charge") and butted.is_empty(), "for a second and a half in all, time to step away")
	seen = _watch(bull, 12.0)
	_check(seen.has("windup") and seen.has("rush") and butted.size() == 2 and is_equal_approx(who.vitals.health, Vitals.MAX - 2.0 * spec.bite),
		"then it goes for them and butts twice (%d, health %.0f)" % [butted.size(), who.vitals.health])
	_check(bull.foe == null and bull.calm > 0.0, "and lets them be")
	# One badly hurt runs.
	bull.health = 5
	bull.calm = 0.0
	life.hurt(bull, 1, who.position, who)
	_check(bull.foe == null and bull.hurt > 0.0 and bull.state != "warn", "badly hurt it runs (%s)" % bull.state)


## Left in peace a wild bull goes for nobody, however near and long they stand; a tame one does not even when hit.
func _test_bull_let_be() -> void:
	_yard()
	var who := Keeper.new()
	life.people = [who]
	var bull := life._add(BULL, Vector3(48.5, 2.0, 48.5) * CELL)
	var angry := false
	for i in 40:
		# Beside it wherever it goes.
		who.position = bull.pos + Vector3(0.9, 0.0, 0.0).rotated(Vector3.UP, i * 0.7)
		for state: String in _watch(bull, 0.5):
			angry = angry or state in ["warn", "charge", "bite"]
	_check(not angry and bull.foe == null and who.said.is_empty(), "with someone beside it a bull grazes on")
	_check(life.mind(bull)[16] == 0.0, "nor is one told to keep off it")
	bull.owner = OWNER
	bull.stay = bull.pos
	who.position = bull.pos + Vector3(1.2, 0.0, 0.0)
	life.hurt(bull, 1, who.position, who)
	var seen := _watch(bull, 4.0)
	_check(bull.foe == null and not seen.has("charge") and not seen.has("warn") and who.vitals.health == Vitals.MAX, "a tame one hit fights nobody: %s" % [seen.keys()])


## A wolf is no danger to a grown one, wild or kept, alone or in a pack; a calf is its food, and it comes for one by night.
func _test_prey() -> void:
	_yard()
	for kind: String in [COW, BULL]:
		_check(not AiRules.is_food(WOLF, kind) and not AiRules.is_threat(kind, WOLF) and not yard.comes_for(WOLF, kind), "a wolf leaves %s be" % kind)
	_check(AiRules.is_food(WOLF, CALF) and AiRules.is_threat(CALF, WOLF), "but not a calf")
	clock.time_of_day = 0.0
	_check(yard.comes_for(WOLF, CALF) and not yard.comes_for(WOLF, COW) and not yard.comes_for(WOLF, BULL), "it comes by night for a calf alone")
	for kind: String in AiRules.SPECIES:
		if kind != AiRules.HUMAN:
			_check(not AiRules.is_food(kind, COW) and not AiRules.is_food(COW, kind) and not AiRules.is_food(BULL, kind), "nor does %s, and they hunt none" % kind)
