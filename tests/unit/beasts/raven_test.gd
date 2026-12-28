extends "res://tests/unit/beasts/yard_test.gd"
## A tame bird that keeps its owner company (Companions, WildlifeCompany; decision 375): a wild one comes down to food in a quiet
## hand; tame, it follows without ever sitting on its owner, circles where there is nothing to stand on, brings things by its
## trust, warns of beasts that go for people, gets away wounded and comes back whole; one goes with a player at a time; a save
## keeps what it is about.

const Companions := preload("res://src/shared/game/beasts/companions.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const Bonds := preload("res://src/shared/game/beasts/bonds.gd")

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const BeastMarks := preload("res://src/client/ui/map/beast_marks.gd")

const RAVEN := "animals:raven"
const WOLF := "animals:wolf"
const MEAT := "animals:raw_meat"


## Its owner: quiet, alive, hears what they are told.
class Master extends Keeper:
	var heard: Array[String] = []

	func quiet() -> bool:
		return true

	func say(line: String, _more = null) -> void:
		heard.append(line)


func run() -> void:
	_test_lured()
	_test_follows()
	_test_over_water()
	_test_brings()
	_test_trust()
	_test_warns()
	_test_wounded()
	_test_caught()
	_test_one()
	_test_saved()
	_test_quiet_hand()
	_test_told()


## A tame raven by its owner in the middle of a flat world of `size` cells: [the companions, the bird, its owner, the life, the clock,
## what was dropped].
func _made(size := 160) -> Array:
	var w := WorldData.new(24, Vector2i(size, size))
	for z in size:
		for x in size:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.STONE)
	w.sea_level = 0
	var clock := Clock.new()
	clock.season = 1
	clock.time_of_day = 0.5
	var life := Wildlife.new()
	life.world = w
	life.clock = clock
	life.rules = Rules.new()
	life.rng.seed = 7
	for key: Vector2i in w.chunks:
		life._settled[key] = true
	life.respawn_timer = -INF
	var who := Master.new()
	who.position = Vector3(size * 0.5 + 0.5, 2.0, size * 0.5 + 0.5) * WorldData.CELL
	life.people = [who]
	var all := Companions.new()
	all.world = w
	all.clock = clock
	all.wildlife = life
	life.wounded.connect(all.wounded)
	var dropped := []
	all.dropped.connect(func(key: Vector2i) -> void: dropped.append(key))
	return [all, _raven(life, who.position + Vector3(1.5, 0.0, 0.0)), who, life, clock, dropped]


func _raven(life: Wildlife, at: Vector3) -> Wildlife.Animal:
	var a := life._add(RAVEN, at)
	a.owner = OWNER
	a.near = true
	a.away = 0.0
	return a


## `seconds` go by, `each` asked every tenth of one.
func _live(made: Array, seconds: float, each := Callable()) -> void:
	for i in roundi(seconds * 10.0):
		made[3].update(0.1)
		if i % 5 == 0:
			made[0].step(0.5)
		if each.is_valid():
			each.call()


static func _off(a, who) -> float:
	return Vector2(a.pos.x - who.position.x, a.pos.z - who.position.z).length()


## A wild one in a crown comes down by one who holds its food; one with an empty hand it keeps from.
func _test_lured() -> void:
	var made := _made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	a.owner = -1
	a.pos = who.position + Vector3(5.0, 3.0, 0.0)
	a.target = a.pos
	a.perched = true
	who.item = MEAT
	_live(made, 12.0)
	_check(not a.aloft() and _off(a, who) <= Wildlife.LURED, "a wild one comes down to the meat in a hand (%.1f off)" % _off(a, who))
	var stayed := [true]
	_live(made, 30.0, func() -> void: stayed[0] = stayed[0] and not a.aloft() and _off(a, who) < Wildlife.LURED)
	_check(stayed[0], "and stays by it")
	who.item = ""
	_live(made, 6.0)
	_check(_off(a, who) > Wildlife.LURED, "an empty hand it flees (%.1f off)" % _off(a, who))


## It keeps near one who walks on, never on them, and stands still by one who stands.
func _test_follows() -> void:
	var made := _made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	a.finds_at = INF
	var most := [0.0]
	_live(made, 14.0, func() -> void:
		who.position.x += 0.25
		most[0] = maxf(most[0], _off(a, who)))
	_check(most[0] < 12.0, "it flies after one who walks (%.1f off at most)" % most[0])
	_live(made, 8.0)
	var least := [INF]
	var flew := [0]
	_live(made, 30.0, func() -> void:
		least[0] = minf(least[0], _off(a, who))
		flew[0] += int(a.flying))
	_check(flew[0] == 0 and not a.perched and absf(a.pos.y - who.position.y) < 0.1, "it comes down on the ground by one who stands, and stays (%d)" % flew[0])
	_check(least[0] > 0.5 and _off(a, who) < Wildlife.FAR + 0.5, "beside them, never on them (%.2f to %.2f)" % [least[0], _off(a, who)])
	a.stay = a.pos
	var at := a.pos
	who.position.x += 12.0
	_live(made, 8.0)
	_check(a.pos.distance_to(at) <= Wildlife.TAME_ROAM + 0.6, "told to stay it stays (%.1f)" % a.pos.distance_to(at))


func _test_over_water() -> void:
	var made := _made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	a.finds_at = INF
	var w: WorldData = made[3].world
	var c := Vector2i(floori(who.position.x / WorldData.CELL), floori(who.position.z / WorldData.CELL))
	for z in range(c.y - 14, c.y + 15):
		for x in range(c.x - 14, c.x + 15):
			w.set_cell(x, 1, z, Mat.WATER)
	_live(made, 4.0)
	var low := [INF]
	var far := [0.0]
	_live(made, 20.0, func() -> void:
		low[0] = minf(low[0], a.pos.y - who.position.y)
		far[0] = maxf(far[0], _off(a, who)))
	_check(a.flying and low[0] > 0.8 and far[0] < 6.0, "over water it circles above its owner (%.1f over, %.1f off at most)" % [low[0], far[0]])


func _test_brings() -> void:
	var made := _made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	var clock: Clock = made[4]
	_live(made, 1.0)
	var due: float = a.finds_at - clock.now()
	_check(due > 0.3 and due < 1.6, "it goes for its first thing within a day or so (%.2f)" % due)
	a.finds_at = clock.now()
	clock.time_of_day = 0.0
	_live(made, 2.0)
	_check(a.leaves == "", "not by night")
	clock.day += 1
	clock.time_of_day = 0.5
	_live(made, 14.0)
	_check(a.gone and a.leaves == "find" and made[3].housed.has(a) and not made[3].animals.has(a), "by day it flies off out of sight")
	clock.time_of_day += Companions.AWAY + 0.001
	made[0].step(0.5)
	_check(not a.gone and a.flying and a.carries != "" and Tack.look(a) == Tack.HOLDS and _off(a, who) > 20.0,
		"soon it is back with something in its beak (%s)" % a.carries)
	var thing := a.carries
	_live(made, 14.0)
	var lies := []
	for key: Vector2i in made[3].world.drops:
		for d: Array in made[3].world.drops[key]:
			lies.append(d)
	_check(a.carries == "" and a.leaves == "" and lies.size() == 1 and made[5].size() == 1, "and lays it down (%s: %s)" % [thing, lies])
	_check(who.heard.size() == 1 and who.heard[0].contains("companion_brings"), "its owner is told (%s)" % [who.heard])
	_check(a.finds_at > clock.now() + 0.5, "the next one is a day away")
	# Its owner in a cave: it waits outside.
	a.finds_at = clock.now()
	var c := Vector3i(who.position / WorldData.CELL)
	for z in range(c.z - 2, c.z + 3):
		for x in range(c.x - 2, c.x + 3):
			made[3].world.set_cell(x, 8, z, Mat.STONE)
	_live(made, 2.0)
	_check(a.leaves == "", "it does not go while its owner is under a roof")


## What it brings and how often go by its trust.
func _test_trust() -> void:
	var made := _made(48)
	var a: Wildlife.Animal = made[1]
	var spec: Dictionary = AiRules.SPECIES[RAVEN]
	_check(spec.brings.all(func(f: Dictionary) -> bool: return Items.has(f.item)), "all it may bring is there")
	var got := [{}, {}]
	var days := [0.0, 0.0]
	for i in 2:
		a.trust = float(i)
		for n in 600:
			var id: String = made[0].pick(a)
			got[i][id] = got[i].get(id, 0) + 1
			days[i] += made[0]._wait(a) / 600.0
	_check(not got[0].has("materials:amber") and got[1].has("materials:amber") and got[1]["materials:amber"] < 60,
		"amber is brought by a friend alone, and seldom (%s)" % [got[1].get("materials:amber")])
	_check(got[0].size() >= 4 and got[1].size() > got[0].size(), "a friend brings more kinds of things (%d, %d)" % [got[0].size(), got[1].size()])
	_check(days[0] > 1.15 and days[1] < 0.8, "and oftener (every %.2f and %.2f days)" % days)


func _test_warns() -> void:
	var made := _made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	a.finds_at = INF
	var said := []
	made[0].warned.connect(func(b, beast) -> void: said.append([b, beast]))
	var life: Wildlife = made[3]
	var other := life._add("animals:deer", who.position + Vector3(6.0, 0.0, 0.0))
	_live(made, 2.0)
	_check(said.is_empty(), "a deer is nothing to warn of")
	life._remove(other)
	var wolf := life._add(WOLF, who.position + Vector3(30.0, 0.0, 0.0))
	wolf.hunger = 0.0
	made[0].step(1.0)
	_check(said.is_empty(), "nor a wolf far off")
	wolf.pos = who.position + Vector3(15.0, 0.0, 0.0)
	made[0].step(1.0)
	_check(said.size() == 1 and said[0] == [a, wolf] and a.alarm > 0.0, "a wolf near is warned of")
	life._remove(wolf)
	var flew := [false]
	var high := [0.0]
	_live(made, Companions.ALARM, func() -> void:
		flew[0] = flew[0] or a.flying
		high[0] = maxf(high[0], a.pos.y - who.position.y))
	_check(flew[0] and high[0] > 1.5, "it rises and circles (%.1f high)" % high[0])
	_live(made, 6.0)
	_check(not a.flying and a.alarm == 0.0, "and comes down again")
	life.animals.append(wolf)
	wolf.gone = false
	made[0].step(1.0)
	_check(said.size() == 1, "of the same one it does not warn twice at once")
	made[0]._told.clear()
	life.rules.animal_attacks = false
	made[0].step(1.0)
	_check(said.size() == 1, "nor where no beast goes for people")


func _test_wounded() -> void:
	var made := _made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	var clock: Clock = made[4]
	a.trust = 0.6
	_check(not made[3].hurt(a, 99, who.position, who), "a blow that would kill another does not kill it")
	_check(a.leaves == "heal" and a.flying and is_equal_approx(a.trust, 0.6 - Bonds.BLOW), "it flies away, and trusts less (%.2f)" % a.trust)
	_live(made, 14.0)
	_check(a.gone and made[3].housed.has(a), "and is gone")
	clock.day += 1
	clock.time_of_day = 0.4
	made[0].step(0.5)
	_check(a.gone, "for a whole day")
	clock.time_of_day = 0.55
	made[0].step(0.5)
	_check(not a.gone and a.health == AiRules.SPECIES[RAVEN].health, "then it comes back whole")
	_live(made, 14.0)
	_check(a.leaves == "" and _off(a, who) < 4.0 and who.heard.size() == 2, "to its owner, who was told of both (%s)" % [who.heard])
	a.owner = -1
	_check(made[3].hurt(a, 99, who.position, who) and a.gone, "a wild one dies as any")


## A beast that catches it gets no more than feathers.
func _test_caught() -> void:
	var made := _made()
	var a: Wildlife.Animal = made[1]
	var life: Wildlife = made[3]
	var fox := life._add("animals:fox", a.pos + Vector3(0.3, 0.0, 0.0))
	fox.state = "hunt"
	fox.prey = a
	life._catch(fox, AiRules.SPECIES[fox.kind])
	_check(not a.gone and a.leaves == "heal" and fox.prey == null and fox.state != "hunt", "caught, it gets away wounded")


## One goes with a player at a time.
func _test_one() -> void:
	var made := _made()
	var a: Wildlife.Animal = made[1]
	var b := _raven(made[3], a.pos + Vector3(1.0, 0.0, 0.0))
	made[0].one_of(b)
	_check(a.stay.is_finite() and not b.stay.is_finite(), "the one called goes, the other stays where it is")
	a.stay = Vector3.INF
	a.owner = OWNER + 1
	made[0].one_of(b)
	_check(not a.stay.is_finite(), "another player's is nothing to it")


func _test_saved() -> void:
	var made := _made()
	var a: Wildlife.Animal = made[1]
	a.finds_at = 3.25
	_live(made, 1.0)
	made[3].hurt(a, 1, made[2].position, made[2])
	_live(made, 14.0)
	var list: Array = JSON.parse_string(JSON.stringify(made[3].tamed_list()))
	_check(list.size() == 1 and list[0].away[0] == "heal", "a save knows where it is (%s)" % [list])
	var again := _made()
	again[3]._remove(again[1])
	again[3]._started = true
	again[4].day = made[4].day
	again[3].add_tamed(list)
	var b: Wildlife.Animal = again[3].housed[0] if again[3].housed.size() == 1 else null
	_check(b != null and b.gone and b.leaves == "heal" and is_equal_approx(b.back_at, a.back_at) and b.finds_at == 3.25, "and so does the world loaded")
	again[4].day += 2
	again[0].step(0.5)
	_check(not b.gone and again[3].animals.has(b), "it comes back there")
	b.carries = "materials:feather"
	list = JSON.parse_string(JSON.stringify(again[3].tamed_list()))
	var third := _made()
	third[3]._remove(third[1])
	third[3]._started = true
	third[3].add_tamed(list)
	third[0].step(0.5)
	_check(third[3].animals.size() == 1 and third[3].animals[0].leaves == "back", "one on its way home comes home")
	_live(third, 14.0)
	_check(third[5].size() == 1, "with what it had")
	list[0].away = ["nowhere", "x", 3]
	list[0].carries = 12
	third[3].add_tamed(list)
	_check(third[3].animals[-1].leaves == "" and third[3].animals[-1].carries == "", "nonsense in a save is nothing")


## The bird's own hand: fed, it is tame, named and goes with its feeder.
func _test_quiet_hand() -> void:
	var made := _made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	a.owner = -1
	var actions := WorldActions.new(made[3].world, made[4], Rules.new())
	actions.wildlife = made[3]
	actions.companions = made[0]
	who.item = MEAT
	who.inventory.add(MEAT, 9)
	var n := 0
	while a.owner < 0 and n < 9:
		a.pos = who.position + Vector3(0.0, 0.0, 0.8)
		actions.ask(who, a.id, "hand")
		n += 1
	_check(a.owner == OWNER and n == AiRules.SPECIES[RAVEN].tame_feeds and a.name in Bonds.NAMES.male, "fed %d times out of the hand it is tame: %s" % [n, a.name])
	_check(not a.stay.is_finite() and made[0].keeps_company(AiRules.SPECIES[a.kind]), "and goes with its feeder")


## Its owner alone is told which beast it warns of and where; another who sees the bird only that it cries.
func _test_told() -> void:
	var w := _flat(64)
	var s := Session.new(w, null, Clock.new(), Rules.new(), _placed(w))
	var links := []
	for id in [1, 2]:
		var link := PlayerLink.new(s)
		link.who.id = id
		link.who.player_name = "ABC"[id]
		link.who.teleport(Vector3(20.5 + id, 1.0, 20.5) * WorldData.CELL)
		links.append(link)
	var life: Wildlife = s.wildlife
	var a := life._add(RAVEN, Vector3(22.5, 1.0, 22.5) * WorldData.CELL)
	a.owner = 1
	a.near = true
	a.finds_at = INF
	var wolf := life._add(WOLF, Vector3(40.5, 1.0, 20.5) * WorldData.CELL)
	for link: PlayerLink in links:
		link.flush()
	s.companions.step(1.0)
	var told: Array = links.map(func(l: PlayerLink) -> Array:
		return l.flush().map(func(p: PackedByteArray) -> Array: return Protocol.decode(p)).filter(func(e: Array) -> bool:
			return e[0] == Protocol.WARNED).map(func(e: Array) -> Variant: return e[1]))
	_check(told[0] == [[a.id, wolf.id, WOLF, wolf.pos]], "its owner is told of the wolf: %s" % [told[0]])
	_check(told[1] == [[a.id, 0, "", a.pos]], "another hears the bird, not where the wolf is: %s" % [told[1]])
	# What it holds goes with how it is kept.
	var wild := RemoteWildlife.new()
	wild.take_born([a.id, RAVEN, 0, a.pos])
	a.carries = "materials:feather"
	wild.take_tame([a.id, 1, "B", false, s.yard.shown(a)])
	_check(wild.by_id(a.id).tack == Tack.HOLDS and not Tack.carries(AiRules.SPECIES[RAVEN], Tack.HOLDS), "the client draws the thing in its beak, and nobody gets on it")
	a.carries = ""
	wild.take_tame([a.id, 1, "B", false, s.yard.shown(a)])
	_check(wild.by_id(a.id).tack == Tack.BARE, "and none once it is laid down")
	for link: PlayerLink in links:
		link.leave()
	s.close()
	# The mark: over a beast on the screen, at its edge on the way to one that is not.
	var room := Vector2(800.0, 400.0)
	_check(BeastMarks.held(Vector2(300.0, 200.0), room) == Vector2(300.0, 200.0), "a mark stands over a beast in sight")
	var aside := BeastMarks.held(Vector2(3000.0, 200.0), room)
	_check(aside.x > 760.0 and aside.x < 800.0 and absf(aside.y - 200.0) < 30.0, "and at the edge toward one off the screen: %s" % aside)
