extends "res://tests/unit/beasts/yard_test.gd"
## What binds a tame animal to its owner (Bonds, decision 375): a wild one comes to trust one who feeds it and stands
## calmly by, less one who runs or holds a weapon, not at all one who strikes it; the more it trusts, the nearer it lets
## them. Tame, it gets a name and a nature, its trust grows over well kept days and gives a little; its young have its name
## and the father's for parents and now and then their nature; a save, the bag and growing up keep all that.

const Bonds := preload("res://src/shared/game/beasts/bonds.gd")
const Natures := preload("res://src/shared/content/natures.gd")


## Someone near who steps as quietly as `calm` says, or lies dead.
class Walker extends Keeper:
	var calm := true

	func quiet() -> bool:
		return calm


func run() -> void:
	_test_natures()
	_test_calm()
	_test_fright()
	_test_taming()
	_test_days()
	_test_gifts()
	_test_names()
	_test_young()
	_test_kept()
	_test_carried()
	_test_uneasy()


func _wild(life: Wildlife) -> Wildlife.Animal:
	return life._add(KIND, Vector3(20.5, 2.0, 20.5) * WorldData.CELL)


func _test_natures() -> void:
	_check(Natures.ALL.size() >= 6 and Natures.share("core:lazy", "eats") < 1.0 and Natures.share("", "eats") == 1.0
		and Natures.warns("core:timid") and not Natures.warns(""), "six natures, each acts a little: %s" % [Natures.BY_ID.keys()])
	for r: Dictionary in Natures.ALL:
		_check(Lang.t(r.title) != r.title, "%s has a name" % r.id)
	for names: Array in Bonds.NAMES.values():
		_check(names.size() >= 20 and names.all(func(n: String) -> bool: return Lang.t(n) != n and Lang.t(n).length() <= Bonds.NAME_MOST),
			"every name given is a word a player could have written")


func _test_calm() -> void:
	var a := _wild(_yard()[0].wildlife)
	var who := Walker.new()
	who.position = a.pos + Vector3(1.0, 0.0, 0.0)
	Bonds.meets(a, [who], 12.0)
	_check(is_equal_approx(a.trust, 0.1) and Bonds.wary(a) < 1.0, "one who stands calmly near wins a little of its trust (%.2f)" % a.trust)
	for i in 100:
		Bonds.meets(a, [who], 12.0)
	_check(is_equal_approx(a.trust, Bonds.CALM_MOST), "but no more than half of it by that alone (%.2f)" % a.trust)
	who.position.x += 10.0
	var was := a.trust
	Bonds.meets(a, [who], 12.0)
	_check(a.trust == was, "one far off wins nothing")


func _test_fright() -> void:
	var life: Wildlife = _yard()[0].wildlife
	var a := _wild(life)
	var who := Walker.new()
	who.position = a.pos + Vector3(1.0, 0.0, 0.0)
	a.trust = 0.5
	who.calm = false
	Bonds.meets(a, [who], 6.0)
	_check(is_equal_approx(a.trust, 0.4), "running near it takes some away (%.2f)" % a.trust)
	who.calm = true
	who.item = "tools:flint_knife"
	Bonds.meets(a, [who], 6.0)
	_check(a.trust < 0.4, "so does a weapon in hand (%.2f)" % a.trust)
	who.item = ""
	a.health = 5
	life.hurt(a, 1, who.position, who)
	_check(a.trust == 0.0, "a blow takes all of it")
	a.owner = OWNER
	a.trust = 0.5
	life.hurt(a, 1, who.position, who)
	_check(is_equal_approx(a.trust, 0.5 - Bonds.BLOW), "a tame one is hurt by it, and stays tame (%.2f)" % a.trust)


## A feeder who stood by first needs fewer feedings; the last of it is always a feeding.
func _test_taming() -> void:
	var made := _yard()
	var life: Wildlife = made[0].wildlife
	var a := _wild(life)
	var most: int = AiRules.SPECIES[KIND].tame_feeds
	var n := 0
	while not Bonds.fed(a):
		n += 1
	_check(n + 1 == most, "fed %d times it is tame" % most)
	a = _wild(life)
	a.trust = Bonds.CALM_MOST
	n = 1
	while not Bonds.fed(a):
		n += 1
	_check(n < most, "one that was stood by is tame after %d" % n)
	a = _wild(life)
	a.trust = 0.95
	var who := Walker.new()
	who.position = a.pos
	Bonds.meets(a, [who], 60.0)
	_check(a.trust < Bonds.WHOLE, "none is tame by standing there (%.3f)" % a.trust)
	_check(made[0].told_of(a) and not made[0].tended(a), "the players near are told of one being tamed")


func _test_days() -> void:
	var made := _yard(Mat.GRASS)
	var yard = made[0]
	var a: Wildlife.Animal = made[1]
	var days := 0
	while Bonds.step_of(a.trust) < Bonds.CLOSE and days < 100:
		Bonds.live(a, 1.0, 1.0, days % 2 == 0)
		days += 1
	_check(days in range(15, 26), "well kept it is close to its owner in some twenty days (%d)" % days)
	a.trust = 0.5
	Bonds.live(a, 1.0, 0.0, false)
	_check(a.trust == 0.5, "thirsty it does not grow")
	a.food = 0.0
	Bonds.live(a, 2.0, 0.0, false)
	_check(is_equal_approx(a.trust, 0.5 - 2.0 * Bonds.HUNGER), "hunger takes it")
	Bonds.live(a, 90.0, 0.0, false)
	_check(a.trust == 0.0 and a.owner == OWNER, "all of it in the end, and it stays tame")
	Bonds.treat(a, 10.0)
	Bonds.treat(a, 10.1)
	_check(is_equal_approx(a.trust, Bonds.TREAT), "a treat counts once in half a day")
	# Only the days someone of its owner's is in the world count.
	a.food = 1.0
	a.trust = 0.0
	yard._look(a)
	made[3].day += 1
	yard._look(a)
	_check(a.trust == 0.0, "with nobody of its owner's in the world it does not grow")
	var who := Walker.new()
	who.position = a.pos
	yard.wildlife.people = [who]
	made[3].day += 1
	yard._look(a)
	_check(a.trust > 0.0, "with its owner there it does (%.3f)" % a.trust)


func _test_gifts() -> void:
	var made := _yard(Mat.GRASS)
	var a: Wildlife.Animal = made[1]
	var reach := Bonds.hears(a)
	var pace: float = made[0].pace_of(a)
	var wind := Bonds.wind(a)
	a.trust = Bonds.STEPS[Bonds.TRUSTS]
	_check(Bonds.hears(a) > reach and made[0].pace_of(a) == pace, "one that trusts hears the whistle from farther")
	a.trust = Bonds.STEPS[Bonds.FRIEND]
	_check(is_equal_approx(made[0].pace_of(a), pace * Bonds.GIVES) and Bonds.wind(a) > wind, "a friend gives faster and gallops longer")


func _test_names() -> void:
	var life: Wildlife = _yard()[0].wildlife
	var seen := {}
	for i in Bonds.NAMES[""].size():
		var a := _wild(life)
		a.owner = OWNER
		Bonds.begin(a, 3.5, life.animals)
		seen[a.name] = true
		_check(a.since_day == 3 and Natures.BY_ID.has(a.nature) and a.trust == 0.0, "named and with a nature from that day on")
	_check(seen.size() == Bonds.NAMES[""].size() and not seen.has(""), "no two of one owner's have one name (%d)" % seen.size())
	var more := _wild(life)
	more.owner = OWNER
	Bonds.begin(more, 0.0, life.animals)
	_check(more.name != "", "with all of them taken it has one all the same")
	_check(Bonds.clean_name("  [animal_name.moth]|;x\n ") == "animal_name.mothx".left(Bonds.NAME_MOST), "a name typed is no key and parts no text: «%s»"
		% Bonds.clean_name("  [animal_name.moth]|;x\n "))
	_check(Bonds.known_name("[bag_is_full]") == "bag_is_full" and Bonds.known_name("[animal_name.moth]") == "[animal_name.moth]"
		and Bonds.known_name(5) == "", "of the keys only the names given are names")


func _test_young() -> void:
	var life: Wildlife = _yard()[0].wildlife
	var pair := []
	for i in 2:
		var a := _wild(life)
		a.owner = OWNER
		Bonds.begin(a, 1.0, life.animals)
		a.nature = ["core:brave", "core:lazy"][i]
		pair.append(a)
	var like := 0
	for i in 120:
		var young := life.breed(pair[0], pair[1])
		if young.nature in ["core:brave", "core:lazy"]:
			like += 1
		if i == 0:
			_check(young.born and young.mother == pair[0].name and young.father == pair[1].name and young.name != ""
				and Bonds.step_of(young.trust) == Bonds.TRUSTS, "a young one knows its parents and trusts from birth")
			var grown := life.grow_up(young, KIND)
			_check(grown.name == young.name and grown.nature == young.nature and grown.mother == young.mother and grown.born
				and grown.trust == young.trust, "grown up it is the same one")
		life._remove(young)
	# Half take after a parent, and two of six of the rest by chance.
	_check(like in range(55, 108), "more than half take after a parent (%d of 120)" % like)


func _test_kept() -> void:
	var life: Wildlife = _yard()[0].wildlife
	var a: Wildlife.Animal = life.animals[0]
	Bonds.begin(a, 7.2, [], 0.3)
	a.name = "Пират"
	a.born = true
	a.mother = "[animal_name.daisy]"
	var saved: Array = JSON.parse_string(JSON.stringify(life.tamed_list()))
	var other: Wildlife = _yard()[0].wildlife
	other._started = true
	other.add_tamed(saved)
	var b: Wildlife.Animal = other.animals[-1]
	_check(Bonds.shown(b) == Bonds.shown(a) and b.name == "Пират", "a save keeps it: %s" % [Bonds.shown(b)])
	saved[0].erase("bond")
	other.add_tamed(saved)
	b = other.animals[-1]
	_check(Bonds.step_of(b.trust) == Bonds.TRUSTS and b.name != "" and b.nature != "" and b.since_day == -1 and not b.born,
		"one of a save from before trusts its owner and is named: %s" % [Bonds.shown(b)])
	saved[0].bond = {"trust": 9, "nature": "x", "name": "[bag_is_full]", "since": -7, "mother": 5}
	other.add_tamed(saved)
	b = other.animals[-1]
	_check(b.trust == 1.0 and Natures.BY_ID.has(b.nature) and b.name == "bag_is_full" and b.since_day == -1 and b.mother == "", "a spoilt one is put right")
	# What the client takes of it.
	var c := Wildlife.Animal.new()
	_check(Bonds.take(c, Bonds.shown(a)) and Bonds.shown(c) == Bonds.shown(a), "the client has it as it was told")
	for bad: Array in [[], [1, "", "", 0, false, "", 5], ["1", "", "", 0, false, "", ""], [1, "", "", 0, 1, "", ""]]:
		_check(not Bonds.take(c, bad), "and nothing of another shape: %s" % [bad])


func _test_carried() -> void:
	var made := _yard()
	var life: Wildlife = made[0].wildlife
	var actions := WorldActions.new(made[0].world, made[3], Rules.new())
	actions.wildlife = life
	var a: Wildlife.Animal = made[1]
	Bonds.begin(a, 2.0, [], 0.6)
	a.father = "Граф Орлов"
	a.food = 0.4
	var text := WorldActions.carried(a)
	var b := life.release(KIND, a.pos, OWNER)
	actions._as_carried(b, text)
	_check(Bonds.shown(b) == Bonds.shown(a) and is_equal_approx(b.food, 0.4), "carried in the bag it stays itself: %s" % [Bonds.shown(b)])
	b = life.release(KIND, a.pos, OWNER + 1)
	actions._as_carried(b, text)
	_check(b.name == a.name and b.nature == a.nature and b.father == a.father and b.trust == 0.0, "given to another it keeps its name and learns to trust anew")
	b = life.release(KIND, a.pos, OWNER)
	actions._as_carried(b, "wild\u001c0.50 0.50 1.00 0.00")
	_check(b.name != "" and is_equal_approx(b.food, 0.5), "one put in the bag before the bonds is named as it is let out")


## A timid one lets its owner know of the beast that comes; a brave one is seldomer the one it comes for.
func _test_uneasy() -> void:
	var made := _yard()
	var yard = made[0]
	var life: Wildlife = yard.wildlife
	var a: Wildlife.Animal = made[1]
	var who := Walker.new()
	who.position = a.pos
	life.people = [who]
	var fox := life._add("animals:fox", a.pos + Vector3(8.0, 0.0, 0.0))
	fox.raid = a
	yard._out[OWNER] = {"beast": fox}
	a.nature = "core:brave"
	yard._uneasy(OWNER)
	_check(who.said.is_empty(), "a brave one says nothing")
	a.nature = "core:timid"
	a.name = "Мышка"
	yard._uneasy(OWNER)
	_check(who.said == [Lang.f("[is_uneasy_by_night]", ["Мышка"])], "a timid one warns: %s" % [who.said])
	var plain := _tame(life, a.pos)
	a.nature = "core:brave"
	var brave := 0
	for i in 400:
		if yard._picked([a, plain]) == a:
			brave += 1
	_check(brave in range(70, 160), "the brave one is picked %d times of 400" % brave)
