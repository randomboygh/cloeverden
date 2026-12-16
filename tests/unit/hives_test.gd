extends "res://tests/unit/test_case.gd"
## Beehives (plants/beekeeping, Hives): a swarm settles in an empty hive only in a warm season
## amid enough bloom; a settled one fills with combs by the bloom and the season up to what it
## holds; the bloom counts the trees in flower round it; the bees sting one without a smoker or
## a burning torch in hand, never one with a smoker; a hive's honey and bloom are saved.

const Hives := preload("res://src/shared/game/hives.gd")


func run() -> void:
	_test_settle()
	_test_combs()
	_test_bloom()
	_test_stings()
	_test_saved()


## A hive set on a flat world, its Hives with the world, the things and a summer clock.
func _hive(item := "plants:log_hive") -> Array:
	var w := _flat()
	var placed := _placed(w)
	var hives := Hives.new()
	hives.world = w
	hives.placed = placed
	hives.clock = Clock.new()
	var e := placed.put(item, Vector3i(24, 1, 24))
	return [hives, e, placed]


func _test_settle() -> void:
	reseed("hives_settle")
	var made := _hive()
	var hives = made[0]
	var e: Dictionary = made[1]
	_check(Hives.is_hive(e) and not Hives.settled_in(e) and made[2].hives.has(e), "a log hive set down is a hive, empty, in the hives' list")
	e.bloom = 0.0
	hives.grow(e, 20.0, 1.0)
	_check(not Hives.settled_in(e), "no swarm settles where nothing blooms")
	e.bloom = 1.0
	hives.grow(e, 20.0, 0.25)
	_check(not Hives.settled_in(e), "nor in autumn")
	hives.grow(e, 20.0, 1.0)
	_check(Hives.settled_in(e) and e.items.count("plants:bee_colony") == 1, "amid flowers in summer a swarm settles in it (the colony in a slot)")
	var settles := 0
	for k in 200:
		var other: Dictionary = _hive()[1]
		other.bloom = 1.0
		if made[0].grow(other, 0.1, 1.0):
			settles += 1
	# 1.5 days on average: about 6.4 % in a tenth of a day.
	_check(settles > 3 and settles < 30, "a swarm settles in about a day and a half (%d of 200 in a tenth of a day)" % settles)


func _test_combs() -> void:
	reseed("hives_combs")
	var made := _hive()
	var hives = made[0]
	var e: Dictionary = made[1]
	e.items.add("plants:bee_colony", 1)
	e.bloom = 1.0
	hives.grow(e, 4.0, 1.0)
	_check(e.items.count("plants:honeycomb") == 2, "a log hive in full bloom fills with a comb every two days")
	hives.grow(e, 4.0, 0.0)
	_check(e.items.count("plants:honeycomb") == 2, "none in winter")
	e.bloom = 0.5
	hives.grow(e, 2.0, 1.0)
	_check(e.items.count("plants:honeycomb") == 2 and is_equal_approx(e.honey, 0.5), "half the bloom, half the honey (a comb on the way)")
	hives.grow(e, 100.0, 1.0)
	_check(e.items.count("plants:honeycomb") == 4, "no more than it holds")
	var frame := _hive("plants:frame_hive")
	var f: Dictionary = frame[1]
	f.items.add("plants:bee_colony", 1)
	f.bloom = 1.0
	frame[0].grow(f, 4.0, 1.0)
	_check(f.items.count("plants:honeycomb") == 4, "a frame hive gives twice as much")


func _test_bloom() -> void:
	var made := _hive()
	var hives = made[0]
	var e: Dictionary = made[1]
	var bare: float = hives.measure(e)
	_check(bare == 0.0, "bare stone round a hive: no bloom")
	var linden := Trees.index("plants:linden")
	var w: WorldData = hives.world
	for k in 6:
		w.add_tree(20 + k, 30, linden)
	var with_trees: float = hives.measure(e)
	_check(with_trees > 0.05, "lindens near feed its bees (%.2f)" % with_trees)
	w.add_tree(2, 2, linden)
	_check(is_equal_approx(hives.measure(e), with_trees), "a linden beyond its reach does not")


func _test_stings() -> void:
	reseed("hives_stings")
	var made := _hive()
	var hives = made[0]
	var e: Dictionary = made[1]
	var calm := Who.new()
	calm.item = "plants:smoker"
	_check(not hives.disturb(calm, e), "an empty hive never stings")
	e.items.add("plants:bee_colony", 1)
	var stung := 0
	for k in 40:
		var with_smoke := Who.new()
		with_smoke.item = "plants:smoker"
		if hives.disturb(with_smoke, e):
			stung += 1
	_check(stung == 0, "with a smoker in hand the bees never sting")
	var bare := []
	for k in 40:
		var who := Who.new()
		who.item = "tools:torch"
		if hives.disturb(who, e):
			bare.append(who)
	_check(bare.size() > 10 and bare.size() < 40, "with a torch not burning they often sting (%d of 40)" % bare.size())
	if not bare.is_empty():
		var who: Who = bare[0]
		_check(who.vitals.health < Vitals.MAX and who.vitals.illness == "plants:bee_stings" and not who.said.is_empty(),
			"a sting takes health, swells (the illness) and is told")
		_check(not hives.disturb(who, e), "the same one is not stung again at once")
	hives.clock.set_season(Clock.WINTER)
	var winter := 0
	for k in 40:
		if hives.disturb(Who.new(), e):
			winter += 1
	_check(winter == 0, "in winter the bees sleep")


func _test_saved() -> void:
	var made := _hive()
	var e: Dictionary = made[1]
	e.honey = 0.42
	e.bloom = 0.7
	var rec: Dictionary = made[2].record(e)
	var again: Dictionary = _placed(_flat()).put(rec.item, Vector3i(10, 1, 10), rec)
	_check(is_equal_approx(again.honey, 0.42) and is_equal_approx(again.bloom, 0.7), "a hive's honey and bloom are saved")
