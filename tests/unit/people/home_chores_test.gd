extends "res://tests/unit/test_case.gd"
## What waits at home (HomeChores): on one's own land and the team's, or round one's bed with no land; the eggs, the
## crops, the stations and the animals told, with nothing of a stranger's; how many animals die soon, told to their owner
## alone; and what the client takes of an answer (its lines, the dot, the mark on the screen).

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const HomeChores := preload("res://src/shared/game/people/home_chores.gd")
const ClientChores := preload("res://src/client/game/home_chores.gd")
const ChoreWay := preload("res://src/client/ui/map/chore_way.gd")
const HomePage := preload("res://src/client/ui/people/home_page.gd")
const Yard := preload("res://src/shared/game/beasts/yard.gd")
const WayMarks := preload("res://src/client/ui/map/way_marks.gd")

const CELL := WorldData.CELL
const HEN := "animals:hen"
const EGG := "animals:egg"
const WHEAT := "plants:wheat"

var _s: Session


## What the client's module and the mark read of Main.
class Game:
	extends RefCounted
	var net = self
	var player = self
	var controls = self
	var tap_walk = self
	var position := Vector3.ZERO
	var wildlife = null
	var home_chores
	var answers: Array = []
	var asked := 0
	var walked := Vector2i(-1, -1)

	func request(_kind: String, _args: Array):
		asked += 1
		return self

	func then(take: Callable) -> void:
		answers.append(take)

	func go_to(cell: Vector2i, _title: String, _picture) -> bool:
		walked = cell
		return true


func run() -> void:
	_test_land()
	_test_bed()
	_test_tubs()
	_test_stations()
	_test_beds()
	_test_animals()
	_test_client()
	_test_words()


func _who(id: int, called: String) -> PlayerLink:
	var link := PlayerLink.new(_s)
	link.who.id = id
	link.who.player_name = called
	link.who.teleport(Vector3(10.5, 1.0, 10.5) * CELL)
	return link


func _world() -> void:
	var w := _flat(96)
	_s = Session.new(w, null, Clock.new(), Rules.new(), _placed(w))
	_s.clock.season = 1


## A claim of player `by` over the cells `lo`..`hi`.
func _claim(by: int, lo: Vector2i, hi: Vector2i) -> void:
	var id: int = _s.territory.add_claim(by, {"cell": Vector3i(lo.x, 1, lo.y)}, "Аня")
	var all := []
	for z in range(lo.y >> 1, (hi.y >> 1) + 1):
		for x in range(lo.x >> 1, (hi.x >> 1) + 1):
			all.append(Vector2i(x, z))
	_s.territory._assign(all, id)


func _nest(cell: Vector3i, eggs: int, by: int) -> void:
	var nest := ""
	for id: String in Items.IDS:
		if nest == "" and Yard.is_nest({"item": id, "items": Inventory.new(1)}):
			nest = id
	var e: Dictionary = _s.placed.put(nest, cell, {"by": by})
	e.items.add(EGG, eggs)


func _asked(link: PlayerLink) -> Array:
	return HomeChores.list(_s, link.who)


func _of(lines: Array, part: String, id: String) -> Dictionary:
	for l: Dictionary in lines:
		if l.part == part and l.id == id:
			return l
	return {}


func _test_land() -> void:
	_world()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	_claim(1, Vector2i(8, 8), Vector2i(23, 23))
	_nest(Vector3i(12, 1, 12), 3, 1)
	_nest(Vector3i(20, 1, 20), 2, 1)
	_nest(Vector3i(40, 1, 40), 5, 1)
	var got: Variant = a.requests.handle(Protocol.request(Protocol.HOME_CHORES, 1, []))[1]
	_check(got is Array and got.size() == 1, "one line for the eggs of the land: %s" % [got])
	var eggs := _of(got, "take", EGG)
	_check(eggs.get("n") == 5 and eggs.at == Vector3i(12, 1, 12) and not eggs.has("off"), "all of them, the nearest nest led to: %s" % [eggs])
	_check(ClientChores._fits(eggs), "the client takes it")
	a.who.teleport(Vector3(80.5, 1.0, 80.5) * CELL)
	_check(_of(_asked(a), "take", EGG).at == Vector3i(20, 1, 20), "from far off too, another is nearest there")
	_check(_asked(b).is_empty(), "a stranger is told nothing")
	_s.teams.invite(1, "Аня", 2, 0.0)
	_s.teams.accept(2, "Боря", 1, 0.0)
	_check(_s.teams.together(1, 2) and _of(_asked(b), "take", EGG).get("n") == 5, "a teammate the same")


func _test_bed() -> void:
	_world()
	var a := _who(1, "Аня")
	_nest(Vector3i(12, 1, 12), 3, 1)
	_check(_asked(a).is_empty(), "with no home there is nothing")
	var bed: Dictionary = {}
	for id: String in Items.IDS:
		if bed.is_empty() and Items.get_item(id).get("bedding", 1.0) > 1.0:
			bed = _s.placed.put(id, Vector3i(16, 1, 16), {"by": 1})
	_check(_s.placed.beds.has(bed), "a bed stands")
	_nest(Vector3i(14, 1, 12), 4, 2)
	_check(_of(_asked(a), "take", EGG).get("n") == 3, "round the bed one's own things are home, another's are not")
	_claim(2, Vector2i(8, 8), Vector2i(13, 13))
	_check(_asked(a).is_empty(), "nor what stands on another's land")


## The fruit of the little trees in tubs is told once it is ripe.
func _test_tubs() -> void:
	_world()
	var a := _who(1, "Аня")
	_claim(1, Vector2i(8, 8), Vector2i(31, 31))
	_s.clock.day = 50
	_s.placed.put("plants:fruit_tub", Vector3i(12, 1, 12), {"by": 1, "text": "plants:lemon|0|48|1"})
	_s.placed.put("plants:fruit_tub", Vector3i(16, 1, 12), {"by": 1})
	_check(_asked(a).is_empty(), "an empty tub and a tree picked of late say nothing")
	_s.placed.put("plants:fruit_tub_box", Vector3i(20, 1, 12), {"by": 1, "text": "plants:lemon|0|40|1"})
	var ripe := _of(_asked(a), "take", "plants:lemon")
	_check(ripe.get("n") == 5 and ripe.at == Vector3i(20, 1, 12) and ClientChores._fits(ripe), "ripe lemons are to be taken: %s" % [ripe])


func _test_stations() -> void:
	_world()
	var a := _who(1, "Аня")
	_claim(1, Vector2i(8, 8), Vector2i(31, 31))
	var rack: Dictionary = _s.placed.put("tools:drying_rack", Vector3i(12, 1, 12), {"by": 1})
	rack.items.lay_work(0, ["animals:raw_meat", 3], {"days": 0.5, "times": 3, "gives": [["animals:jerky", 1]], "recipe": "animals:jerky", "with": [], "was": 1, "q": 1, "text": "", "by": 1})
	rack.items.add("animals:jerky", 2)
	var lines := _asked(a)
	var soon := _of(lines, "soon", "animals:jerky")
	_check(soon.get("n") == 3 and soon.left > 0.0 and soon.left <= 0.5 and soon.share == 0.0, "what dries, and for how long: %s" % [soon])
	_check(_of(lines, "take", "animals:jerky").get("n") == 2, "what is dry is taken")
	var smoke: Dictionary = _s.placed.put("animals:smokehouse", Vector3i(20, 1, 20), {"by": 1})
	smoke.items.lay_work(0, ["animals:raw_meat", 2], {"days": 0.1, "times": 1, "gives": [["animals:smoked_meat", 2]], "recipe": "animals:smoked_meat", "with": [], "was": 1, "q": 1, "text": "", "by": 1})
	smoke.lit = false
	lines = _asked(a)
	_check(_of(lines, "care", "animals:smokehouse").get("need") == "out" and _of(lines, "soon", "animals:smoked_meat").is_empty(), "a fire gone out under its work wants care")
	smoke.lit = true
	_check(not _of(_asked(a), "soon", "animals:smoked_meat").is_empty(), "lit again it goes on")
	var barrel: Dictionary = _s.placed.put("plants:fermenting_barrel", Vector3i(26, 1, 26), {"by": 1})
	var brews := []
	for r: Dictionary in Crafting.PUTS:
		if r.at == barrel.item and brews.is_empty() and r.shows != r.makes and Items.ferments_at(barrel.items.brews, r.shows) > 0.0 \
				and Items.ferments_at(barrel.items.brews, r.makes) > 0.0 and not Crafting.put_there(barrel.item, r.shows):
			brews = [r.makes, r.shows]
	_check(brews.size() == 2, "something the barrel makes goes on there into another")
	barrel.items.add(brews[0], 2)
	lines = _asked(a)
	_check(_of(lines, "soon", brews[1]).get("n") == 2 and _of(lines, "take", brews[0]).is_empty(), "what is put into a barrel ferments: %s" % [lines])
	barrel.items.slots.fill(null)
	barrel.items.add(brews[1], 2)
	_check(_of(_asked(a), "take", brews[1]).get("n") == 2, "what came of it is ready, though it goes on into another: %s" % [brews])
	_check(_asked(a).all(ClientChores._fits), "the client takes them all")


func _test_beds() -> void:
	_world()
	var a := _who(1, "Аня")
	_claim(1, Vector2i(8, 8), Vector2i(31, 31))
	var days := float(Plants.BY_ID[WHEAT].grow_days)
	var till: float = _s.clock.now() + 5.0
	for i in 6:
		_s.world.set_cell(12 + i, 0, 12, Mat.BED)
	_s.world.set_field(Vector3i(12, 0, 12), [WHEAT, days, till])
	_s.world.set_field(Vector3i(13, 0, 12), [WHEAT, days, till])
	_s.world.set_field(Vector3i(14, 0, 12), [WHEAT, 0.0, 0.0])
	_s.world.set_field(Vector3i(15, 0, 12), [WHEAT, days * 0.5, till])
	_s.world.set_field(Vector3i(16, 0, 12), [WHEAT, days * 0.25, till])
	_s.world.set_field(Vector3i(17, 0, 12), ["", 0.0, 0.0])
	var lines := _asked(a)
	_check(_of(lines, "take", WHEAT).get("n") == 2 and _of(lines, "care", WHEAT).get("n") == 1 and _of(lines, "care", WHEAT).need == "dry",
		"the ripe beds and the dry one: %s" % [lines])
	var soon := _of(lines, "soon", WHEAT)
	_check(soon.get("n") == 2 and is_equal_approx(soon.share, 0.5) and soon.left > 0.0 and soon.left <= days * 0.5 + 0.01, "of those that grow the first to ripen is told: %s" % [soon])
	_check(lines.map(func(l: Dictionary) -> String: return l.part) == ["care", "take", "soon"], "care first, then what is ready")
	_s.clock.season = _s.clock.WINTER
	_check(_of(_asked(a), "soon", WHEAT).is_empty(), "in winter nothing grows, nor is said to")


func _test_animals() -> void:
	_world()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var life = _s.wildlife
	if life == null:
		life = Wildlife.new()
		life.world = _s.world
		life.clock = _s.clock
		_s.wildlife = life
	var hens := []
	for i in 3:
		var hen = life._add(HEN, Vector3(60.5 + i, 1.0, 60.5) * CELL, 1)
		hen.owner = 1
		hen.shorn_at = _s.clock.now()
		hen.food = 1.0
		hens.append(hen)
	_check(_asked(a).all(func(l: Dictionary) -> bool: return l.get("need") != "food"), "fed ones want no food")
	hens[0].food = 0.0
	hens[1].food = 0.0
	var line := _of(_asked(a), "care", HEN)
	_check(line.get("need") == "food" and line.n == 2, "two hungry ones, far from any land: %s" % [line])
	var starves := float(AiRules.SPECIES[HEN].starves_days)
	hens[1].hungry = starves - 1.0
	hens[1].name = "Ряба"
	line = _of(_asked(a), "care", HEN)
	_check(line.get("need") == "dies" and line.n == 1 and line.get("name") == "Ряба" and absf(line.left - 1.0) < 0.01 and line.beast == hens[1].id,
		"the one that dies soon stands first, by its name: %s" % [line])
	_check(ClientChores._fits(line) and _asked(b).is_empty(), "nobody else is told of them")
	_check(Yard.dies_in(hens[0]) == -1.0 and Yard.dies_in(hens[2]) == -1.0, "the others do not die soon")
	a.flush()
	b.flush()
	_s.yard.dying = {1: 1}
	_check(_told(a) == [[1]] and _told(b).is_empty() and _told(a).is_empty(), "its owner alone is told how many, once")
	_s.yard.dying = {}
	_check(_told(a) == [[0]], "and that there are none")


## The STARVING events `link` is sent now.
func _told(link: PlayerLink) -> Array:
	return link.flush().map(func(m: PackedByteArray) -> Array: return Protocol.decode(m)).filter(
		func(e: Array) -> bool: return e[0] == Protocol.STARVING).map(func(e: Array) -> Variant: return e[1])


func _test_client() -> void:
	var g := Game.new()
	var c := ClientChores.new(g)
	g.home_chores = c
	c.ask()
	c.ask()
	_check(g.asked == 1 and not c.came, "one question at a time")
	var eggs := {"part": "take", "of": "item", "id": EGG, "n": 3, "at": Vector3i(40, 1, 0)}
	var hen := {"part": "care", "of": "beast", "id": HEN, "n": 1, "at": Vector3i(4, 1, 4), "need": "dies", "left": 1.0, "look": 0, "beast": 7}
	g.answers[0].call([eggs, hen, 5, {}, eggs.merged({"id": "no:such"}, true), eggs.merged({"part": "x"}, true), eggs.merged({"at": "x"}, true),
		hen.merged({"need": "x"}, true), hen.merged({"left": "x"}, true), eggs.merged({"part": "soon"}, true), hen.merged({"look": "x"}, true)])
	_check(c.came and c.lines == [eggs, hen], "what does not fit is left out: %s" % [c.lines])
	c.ask()
	g.answers[1].call(false)
	_check(c.lines.size() == 2 and g.asked == 2, "a refusal changes nothing")
	# The dot: till they were seen, and again for one more.
	c.take_starving(1)
	_check(c.alarming(), "one that dies soon is a dot")
	c.saw()
	_check(not c.alarming(), "seen, it goes out")
	c.take_starving(2)
	_check(c.alarming(), "one more, it comes back")
	c.saw()
	c.take_starving(0)
	c.take_starving(1)
	_check(c.alarming(), "after they were fed a new one is news")
	# The mark on the screen.
	var way := ChoreWay.new(g)
	_check(way.marked().is_empty() and way.of_key(null) == -1, "nothing is led to")
	c.lead(eggs)
	_check(way.marked() == [0] and way.of_key(eggs.at) == 0 and way.cell(0) == Vector2i(40, 0) and way.title(0) == Lang.t(Items.title(EGG)), "a mark for the line tapped")
	_check(way.walk(0) and g.walked == Vector2i(40, 0) and way.sheet.get_size() == Vector2(WayMarks.ROW, WayMarks.TURNS / WayMarks.ROW) * way.side, "one walks there by itself")
	_check(not way.found(0), "it stays till the player is there")
	g.position = way.at(0)
	_check(way.found(0) and way.marked().is_empty(), "there, it is gone")
	c.lead(hen)
	_check(way.marked() == [0] and way.cell(0) == Vector2i(4, 4), "an animal the game does not know yet is where the server said")
	way.put_off(0)
	_check(way.marked().is_empty(), "put away by its card")


func _test_words() -> void:
	var was := Lang.code if Lang.code != "en" else ""
	Lang.use("ru")
	_check(HomePage.time(5.0 / 24.0) == "5 ч" and HomePage.time(2.1) == "2 дня" and HomePage.time(1.0) == "1 день" and HomePage.time(5.2) == "5 дней", "the time in short: %s" % HomePage.time(2.1))
	_check(HomePage.words({"part": "care", "need": "dies", "n": 1, "left": 2.0}) == "умрёт, 2 дня", "how long an animal has")
	for need: String in HomeChores.NEEDS:
		for n in [1, 2]:
			_check(not "[" in Lang.t(HomePage.words({"part": "care", "need": need, "n": n, "left": 1.0})), "%s has its words" % need)
	if was != "":
		Lang.use(was)
	else:
		TranslationServer.remove_translation(Lang._table)
		Lang._table = null
		Lang.code = ""
