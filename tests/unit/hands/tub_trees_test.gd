extends "res://tests/unit/test_case.gd"
## Little fruit trees in tubs (backlog 2ад item 14, TubTrees, VinesView): a seed planted in a tub, grown by the clock alone, by the
## seasons outside and without them in a shut room; picked and ripe again; carried with its tree, saved and read back; drawn.

const TubTrees := preload("res://src/shared/game/placed/tub_trees.gd")
const Rooms := preload("res://src/shared/game/placed/rooms.gd")
const VinesView := preload("res://src/client/game/vines_view.gd")
const Props := preload("res://src/client/game/props.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const Gathering := preload("res://src/client/game/gathering.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const TUBS := ["plants:fruit_tub", "plants:fruit_tub_clay", "plants:fruit_tub_box"]
const SEED := "plants:apple_seeds"
const APPLE := "plants:apple"
const LEMON := "plants:lemon"
const AT := Vector3i(8, 1, 8)


## Who is told of a changed look (VinesView's Props).
class Told:
	var changed := []

	func look_changed(e: Dictionary) -> void:
		changed.append(e.key)


class Net:
	var asked := []

	func request(kind: String, args: Array) -> Dictionary:
		asked.append([kind, args])
		return {"done": true, "value": true}


class Game:
	var clock
	var character
	var net := Net.new()


func run() -> void:
	_test_wild_lemon()
	_test_planting()
	_test_outside()
	_test_at_home()
	_test_picking()
	_test_text()
	_test_carried()
	_test_rooms()
	_test_looks()
	_test_view()
	_test_taps()


func _who(placed) -> Builder:
	var who := Builder.new()
	who.placed = placed
	who.position = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	return who


## The clock on day `day`, `part` of season `season` gone.
func _clock(day: int, season: int, part: float) -> Clock:
	var c := Clock.new()
	c.day = day
	c.season = season
	c.season_clock = part * c.season_days
	return c


func _e(text: String) -> Dictionary:
	return {"item": TUBS[0], "text": text}


## The first lemon: wild bushes stand in an oasis of a new world (progress_test's trips do not reach one).
func _test_wild_lemon() -> void:
	var gen := WorldGen.new(77, 48, {"caves": 1, "relief": 1, "climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1, "hillsides": 1,
		"edges": 1, "grounds": 1, "islands": 1, "banks": 1, "swamps": 1, "drylands": 1, "springs": 1, "smooth": 1, "pools": 1}, false)
	var at := Vector2i(-1840, -4320)
	gen.generate_area(Vector2i(at.x >> 4, at.y >> 4) - Vector2i(3, 3), Vector2i(at.x >> 4, at.y >> 4) + Vector2i(4, 4))
	var w = gen.world
	var lemons := 0
	for x in range(at.x - 40, at.x + 40):
		for z in range(at.y - 40, at.y + 40):
			lemons += int(Grass.plants_on(w, x, w.surface_y(x, z) - 1, z).has("plants:wild_lemon"))
	_check(lemons >= 5, "wild lemons grow in an oasis: %d" % lemons)


func _test_planting() -> void:
	for id: String in TUBS:
		var placed = _placed(_flat())
		var who := _who(placed)
		placed.put(id, AT)
		var winter := _clock(50, TubTrees.WINTER, 0.2)
		_check(not TubTrees.tap(placed, who, placed.at(AT), winter), "%s: nothing is planted with no seed" % id)
		who.inventory.add(SEED, 2)
		_check(TubTrees.tap(placed, who, placed.at(AT), winter) and who.inventory.count(SEED) == 1, "a seed of the bag is planted, on a floor and in winter too")
		_check(placed.at(AT).text == APPLE + "|50|-1|0", "the record says what and when: %s" % placed.at(AT).text)
		_check(not TubTrees.tap(placed, who, placed.at(AT), winter) and who.inventory.count(SEED) == 1, "no second one in the same tub")
	var placed = _placed(_flat())
	var who := _who(placed)
	who.inventory.add(SEED, 1)
	who.inventory.add("plants:cherry_pit", 1)
	who.item = "plants:cherry_pit"
	placed.put(TUBS[0], AT)
	placed.put("tools:chest", AT + Vector3i(4, 0, 0))
	_check(TubTrees.tap(placed, who, placed.at(AT), _clock(5, 0, 0.0)) and TubTrees.fruit_on(placed.at(AT)) == "plants:cherry", "the one in the hand comes first")
	_check(not TubTrees.tap(placed, who, placed.at(AT + Vector3i(4, 0, 0)), _clock(5, 0, 0.0)), "only a tub takes a tree")


func _stage(text: String, day: int, season: int, part: float) -> int:
	return TubTrees.stage(_e(text), day, season, part)


func _test_outside() -> void:
	var young := APPLE + "|50|-1|0"
	_check(_stage("", 5, TubTrees.SUMMER, 0.9) == TubTrees.BARE, "no tree, no stage")
	_check(_stage(young, 51, TubTrees.SUMMER, 0.9) == TubTrees.PLANTED and _stage(young, 55, TubTrees.SUMMER, 0.9) == TubTrees.YOUNG
		and _stage(young, 55, TubTrees.WINTER, 0.1) == TubTrees.YOUNG_WINTER and _stage(young, 58, TubTrees.SUMMER, 0.9) == TubTrees.RIPE, "it grows up in eight days")
	_check(_stage(young, 90, TubTrees.WINTER, 0.0) == TubTrees.SLEEPS and _stage(young, 90, TubTrees.SPRING, 0.5) == TubTrees.BLOOM
		and _stage(young, 90, TubTrees.SUMMER, 0.2) == TubTrees.GREEN and _stage(young, 90, TubTrees.AUTUMN, 0.2) == TubTrees.RIPE
		and _stage(young, 90, TubTrees.AUTUMN, 0.8) == TubTrees.GOLD, "outside it goes by the seasons and wakes in spring")
	var picked := APPLE + "|50|105|0"
	_check(_stage(picked, 109, TubTrees.SUMMER, 0.8) == TubTrees.GREEN and _stage(picked, 110, TubTrees.SUMMER, 0.9) == TubTrees.RIPE, "picked, it ripens again in five days")
	var lemon := LEMON + "|50|-1|0"
	_check(_stage(lemon, 55, TubTrees.WINTER, 0.5) == TubTrees.YOUNG and _stage(lemon, 90, TubTrees.WINTER, 0.5) == TubTrees.SLEEPS
		and _stage(lemon, 90, TubTrees.AUTUMN, 0.9) == TubTrees.RIPE, "a lemon keeps its leaves")
	_check(_stage(APPLE + "|500|600|0", 20, TubTrees.SUMMER, 0.9) == TubTrees.RIPE, "days yet to come are long gone ones")


func _test_at_home() -> void:
	for season in 4:
		_check(_stage(APPLE + "|50|-1|1", 90, season, 0.2) == TubTrees.RIPE and _stage(APPLE + "|50|89|1", 90, season, 0.2) == TubTrees.BLOOM
			and _stage(APPLE + "|50|87|1", 90, season, 0.2) == TubTrees.GREEN and _stage(APPLE + "|50|85|1", 90, season, 0.2) == TubTrees.RIPE
			and _stage(APPLE + "|87|-1|1", 90, season, 0.2) == TubTrees.YOUNG, "at home it bears in season %d" % season)


func _test_picking() -> void:
	var placed = _placed(_flat())
	var who := _who(placed)
	placed.put(TUBS[1], AT, {"text": LEMON + "|50|-1|1"})
	var winter := _clock(80, TubTrees.WINTER, 0.2)
	_check(TubTrees.tap(placed, who, placed.at(AT), winter), "ripe at home in winter, it is picked")
	var n: int = who.inventory.count(LEMON)
	_check(n >= 5 and n <= 8, "five to seven: %d" % n)
	_check(placed.at(AT).text == LEMON + "|50|80|1" and not TubTrees.tap(placed, who, placed.at(AT), winter) and who.inventory.count(LEMON) == n, "once")
	_check(TubTrees.tap(placed, who, placed.at(AT), _clock(85, TubTrees.WINTER, 0.6)) and who.inventory.count(LEMON) > n, "and again in five days")


func _test_text() -> void:
	_check(TubTrees.clean(APPLE + "|50|-1|1") == APPLE + "|50|-1|1" and TubTrees.clean(APPLE + "|-9|-9|0") == APPLE + "|-1|-1|0", "a tree's text is kept")
	for bad: String in ["", "x", "|1|2|0", "tools:chest|1|2|0", SEED + "|1|2|0", APPLE + "|a|2|0", APPLE + "|1|2", APPLE + "|1|2|3", APPLE + "|1|2|0|1"]:
		_check(TubTrees.clean(bad) == "", "no tree: %s" % bad)
	var w := _flat()
	var placed = _placed(w)
	placed.put(TUBS[0], AT, {"text": APPLE + "|50|60|1"})
	placed.put(TUBS[2], AT + Vector3i(4, 0, 0), {"text": "Mine"})
	var other := Placed.new()
	other.world = w
	other.from_list(JSON.parse_string(JSON.stringify(placed.to_list())))
	_check(other.at(AT).text == APPLE + "|50|60|1" and other.tubs.size() == 2 and other.at(AT + Vector3i(4, 0, 0)).text == "", "saved and read back")


## Taken up and set down elsewhere, through the bag, the tub keeps its tree.
func _test_carried() -> void:
	var w := _flat()
	var placed = _placed(w)
	var who := _who(placed)
	placed.put(TUBS[0], AT, {"text": APPLE + "|50|60|1"})
	_check(Placed.movable(placed.at(AT)), "it is moved with its tree")
	_check(placed.take_up(who, placed.at(AT)) and who.inventory.count(TUBS[0]) == 1 and placed.tubs.is_empty(), "taken up")
	_check(placed.put_at(who, TUBS[0], Vector3i(12, 1, 12), w.size_y) and who.inventory.count(TUBS[0]) == 0, "set down")
	_check(placed.tubs.size() == 1 and placed.tubs[0].text == APPLE + "|50|60|1", "the tree came along: %s" % [placed.tubs])


## A hut of stone round the tub with a hole in its wall or none; the trees know of their room by the server's step.
func _test_rooms() -> void:
	var w := _flat()
	var at := Vector3i(24, 1, 24)
	for x in range(20, 30):
		for z in range(20, 30):
			w.set_cell(x, 5, z, Mat.STONE)
			if x in [20, 29] or z in [20, 29]:
				for y in range(1, 5):
					w.set_cell(x, y, z, Mat.STONE)
	for key in w.chunks:
		w.chunks[key].final = true
	var placed = _placed(w)
	var rooms := Rooms.new()
	rooms.world = w
	rooms.placed = placed
	for changed: Signal in [placed.added, placed.removed, placed.opened]:
		changed.connect(rooms.touched)
	var trees := TubTrees.new()
	trees.placed = placed
	trees.rooms = rooms
	trees.clock = _clock(80, TubTrees.WINTER, 0.2)
	placed.put(TUBS[0], at, {"text": APPLE + "|50|-1|0"})
	placed.put(TUBS[0], Vector3i(24, 1, 18), {"text": LEMON + "|50|-1|1"})
	var live := func(seconds: float) -> void:
		var t := 0.0
		while t < seconds:
			trees.step(0.5)
			rooms.step(0.5)
			t += 0.5
	live.call(60.0)
	_check(placed.at(at).text == APPLE + "|50|80|1" and TubTrees.stage_by(placed.at(at), trees.clock) == TubTrees.BLOOM, "brought into a shut room, it wakes in blossom: %s" % placed.at(at).text)
	_check(placed.at(Vector3i(24, 1, 18)).text == LEMON + "|50|-1|0", "one under the open sky is outside")
	w.set_cell(20, 1, 24, Mat.AIR)
	w.set_cell(20, 2, 24, Mat.AIR)
	live.call(60.0)
	_check(TubTrees.at_home(placed.at(at)), "a door left open for a minute does it no harm")
	live.call(TubTrees.AIRED * TubTrees.LOOK + 10.0)
	_check(not TubTrees.at_home(placed.at(at)), "a room that is no room any more is outside")


func _test_looks() -> void:
	_check(TubTrees.looks().size() == 4 * 8 + 6, "five fruits, an evergreen among them: %d" % TubTrees.looks().size())
	for id: String in TUBS:
		var rec := Items.get_item(id)
		for end: String in TubTrees.looks():
			var whole = VinesView.in_tub(rec, end)
			_check(whole.voxels.size() > VoxelProps.of_item(rec, false).voxels.size() and Props._other_of(rec.prop + end) == end, "drawn: %s%s" % [id, end])
			_check(whole.voxels.keys().all(func(p: Vector3i) -> bool: return p.y < 24), "under a ceiling three cells up: %s" % end)
	for fruit: String in [APPLE, LEMON]:
		for season in 4:
			for day in [51, 55, 90]:
				for home in 2:
					var e := _e("%s|50|88|%d" % [fruit, home])
					_check(TubTrees.look(e, TubTrees.stage(e, day, season, 0.8)) in TubTrees.looks(), "every stage has its look")


func _test_view() -> void:
	var game := Game.new()
	game.clock = _clock(80, TubTrees.SUMMER, 0.1)
	var told := Told.new()
	var view := VinesView.new(game, told)
	var e := _e(APPLE + "|50|-1|0")
	e.key = AT
	view.add(e)
	view.update(5.0)
	_check(told.changed.is_empty(), "nothing is drawn anew while it looks the same")
	game.clock = _clock(85, TubTrees.SUMMER, 0.8)
	view.update(5.0)
	view.update(5.0)
	_check(told.changed == [AT], "drawn anew once as it ripens")


## What a tap on a tub says it does, and that it asks the server for it.
func _test_taps() -> void:
	var game := Game.new()
	game.character = Builder.new()
	var hands := Gathering.new(game)
	var word := func(text: String, season: int, part: float) -> Array:
		game.clock = _clock(80, season, part)
		var e := _e(text)
		e.items = null
		e.key = AT
		return hands.act_of({"prop": e}).slice(1)
	_check(word.call("", TubTrees.SUMMER, 0.1) == ["[needs_a_fruit_seed_n2]", false], "an empty one wants a seed")
	game.character.inventory.add(SEED, 1)
	_check(word.call("", TubTrees.SUMMER, 0.1) == ["[plant_in_the_tub_n2]", true], "with one in the bag, it is planted")
	_check(word.call(APPLE + "|50|-1|0", TubTrees.AUTUMN, 0.1) == ["[pick]", true] and word.call(APPLE + "|50|-1|0", TubTrees.WINTER, 0.1) == ["[the_tree_sleeps_n2]", false]
		and word.call(APPLE + "|50|-1|0", TubTrees.SPRING, 0.1) == ["[the_tree_blooms_n2]", false] and word.call(APPLE + "|50|78|0", TubTrees.AUTUMN, 0.1) == ["[the_fruit_ripens_n2]", false]
		and word.call(APPLE + "|75|-1|0", TubTrees.SUMMER, 0.1) == ["[the_tree_grows_n2]", false], "a tree says how it is")
	var ripe := _e(APPLE + "|50|-1|1")
	ripe.items = null
	ripe.key = AT
	_check(hands.gather({"prop": ripe}) and game.net.asked == [[Protocol.PROP_PLUCK, [AT]]], "a tap asks the server: %s" % [game.net.asked])
