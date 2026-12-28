extends "res://tests/unit/test_case.gd"
## The peaceful circle round the start of a server's world (Peace, decision 243) and the protection of one just back to
## life (Fights.shield): how far the circle and the start's kept land go; that nobody hits, claims land, builds or digs
## there, and a fight is not carried in; that the start's camp stays everyone's; what ends the protection; where one
## comes back once the start's fire is gone; what a game is told of it all and what its ground shows. What a hacked
## client asks for there is tried by request_fuzz_test too.

const Peace := preload("res://src/shared/game/people/peace.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Land := preload("res://src/client/game/land.gd")
const Team := preload("res://src/client/game/team.gd")
const PeaceView := preload("res://src/client/view/marks/peace_view.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const BuildMode := preload("res://src/client/input/building/build_mode.gd")

## The flat world of the tests: SIZE by SIZE cells, feet on FEET, newcomers coming in at START; the circle RADIUS wide.
const SIZE := 64
const FEET := 2
const START := Vector3i(32, FEET, 32)
const RADIUS := 14
## A cell in the circle but off the start's kept land, and one out of the circle.
const INSIDE := Vector3i(40, FEET, 24)
const OUTSIDE := Vector3i(56, FEET, 32)

var s: Session
var w: WorldData
var rules: Rules
var a: PlayerLink
var b: PlayerLink
var _seq := 0


func run() -> void:
	_test_circle()
	_test_claims()
	_test_kept_land()
	_test_kept_figure()
	_test_camp()
	_test_fights()
	_test_shield()
	_test_shield_thefts()
	_test_home()
	_test_told()
	_test_drawn()


static func _at(c: Vector3i) -> Vector3:
	return (Vector3(c) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL


## A new world of a server (or of single player) with its camp, and two players in it.
func _begin(server := true) -> void:
	w = WorldData.new(8, Vector2i(SIZE, SIZE))
	for z in SIZE:
		for x in SIZE:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
			w.set_natural(x, 1, z, true)
	rules = Rules.new()
	rules.peace_radius = RADIUS
	rules.newcomer_minutes = 0
	s = Session.new(w, null, Clock.new(), rules, Placed.new())
	s.placed.read_footprints()
	s.from_saved({}, _at(START), server)
	a = _player(1, "Аня")
	b = _player(2, "Боря")


func _player(id: int, called: String) -> PlayerLink:
	var link := PlayerLink.new(s)
	link.who.id = id
	link.who.player_name = called
	link.requests.paced = false
	link.requests.may_cheat = false
	_stand(link, OUTSIDE)
	return link


func _end() -> void:
	a.leave()
	b.leave()
	s.close()


## Puts `link`'s player on cell `c`, as their client would tell it.
func _stand(link: PlayerLink, c: Vector3i) -> void:
	link.who.teleport(_at(c))
	link.who.feet_cell = c


func _ask(link: PlayerLink, kind: String, args: Array) -> Variant:
	_seq += 1
	return link.requests.handle(Protocol.request(kind, _seq, args))[1]


## The players live `seconds`, a second a step (Session.CATCH_UP is the longest one).
func _live(seconds: int) -> void:
	for i in seconds:
		s.step_players(1.0)


## Аня strikes Боря, she on cell `from` and he `on` cells away: whether it hit.
func _strikes(from: Vector3i, on := Vector3i(1, 0, 0)) -> bool:
	_stand(a, from)
	a.who.facing = Vector2i(on.x, on.z)
	_stand(b, from + on)
	a.who.vitals.stamina = a.who.vitals.MAX
	b.who.vitals.health = b.who.vitals.MAX
	return s.actions.strike(a.who).get("hit", false)


## Аня shoots a bow at Боря, `on` cells away: whether it hit.
func _shoots(from: Vector3i, on: Vector3i) -> bool:
	_stand(a, from)
	_stand(b, from + on)
	a.who.hands = ["tools:wooden_bow", ""]
	a.who.inventory.add("tools:wooden_bow", 1)
	a.who.inventory.add(Tools.weapon("tools:wooden_bow").ammo, 1)
	a.who.vitals.stamina = a.who.vitals.MAX
	b.who.vitals.health = b.who.vitals.MAX
	var done := s.actions.shoot(a.who, b.who.position, 1.0)
	a.who.hands = ["", ""]
	return done.get("hit", false)


func _test_circle() -> void:
	var p := Peace.new()
	_check(not p.on() and not p.holds(_at(START)) and not p.keeps(START) and p.lets_build(START), "a world with no start has no circle")
	p.rules = Rules.new()
	_check(not p.on(), "nor has the server's rules alone")
	p.spots = [Vector2(START.x + 0.5, START.z + 0.5), Vector2(START.x - 3.0, START.z + 5.0)]
	_check(p.on() and p.radius() == 32.0, "a server's world has one of 32 cells unless its owner says otherwise")
	p.rules.peace_radius = RADIUS
	_check(p.holds(_at(START + Vector3i(RADIUS - 1, 0, 0))) and not p.holds(_at(START + Vector3i(RADIUS, 0, 0)))
		and p.holds(_at(START + Vector3i(0, 40, 0))), "it goes as far as the rule says, up and down as well")
	_check(p.holds(_at(START + Vector3i(9, 0, 9))) and not p.holds(_at(START + Vector3i(11, 0, 11))), "and it is round")
	_check(p.keeps(START + Vector3i(5, 0, 0)) and not p.keeps(START + Vector3i(6, 0, 0))
		and p.keeps(START + Vector3i(-3, 0, 10)) and not p.keeps(START + Vector3i(3, 0, 10)),
		"the land is kept within 6 cells of the start and of each thing of its camp")
	_check(p.keeps_any(START + Vector3i(5, 0, -20), START + Vector3i(20, 0, 20)) and not p.keeps_any(START + Vector3i(9, 0, 0), START + Vector3i(20, 0, 20)),
		"a building is asked whole whether it comes near it")
	_check(p.way_out(START + Vector3i(0, 0, 4)) == [5, "[to_the_south]"] and p.way_out(START + Vector3i(9, 0, -9)) == [1, "[to_the_north_east]"]
		and p.way_out(START + Vector3i(-13, 0, 0)) == [1, "[to_the_west]"], "the way out is the shortest one: %s" % [p.way_out(START + Vector3i(0, 0, 4))])
	p.rules.peace_radius = 0
	_check(not p.on() and not p.holds(_at(START)) and not p.keeps(START), "a circle of no radius is none")


## Nobody claims land in the circle, by a post or by paint, whatever the server's mode; what was claimed there before
## stays its owner's, and grows no more.
func _test_claims() -> void:
	_begin()
	var post := Items.with_prop("post")
	a.who.inventory.add(post, 2)
	for mode: String in ["land", "all", "off"]:
		rules.pvp = mode
		_stand(a, INSIDE)
		_check(_ask(a, Protocol.PROP_PUT_AT, [post, INSIDE + Vector3i(1, 0, 0), 0, true]) != true and s.territory.claims.is_empty(),
			"no post is set down in the circle (%s)" % mode)
	_stand(a, OUTSIDE)
	_check(_ask(a, Protocol.PROP_PUT_AT, [post, OUTSIDE + Vector3i(-2, 0, 0), 0, true]) == true and s.territory.used(1) == 1, "out of it one is")
	var sq: Vector2i = s.territory.claims.values()[0].sq
	_check(_ask(a, Protocol.LAND_PAINT, [sq + Vector2i(1, 0), true]) == true, "and the land is painted on, away from the circle")
	while sq.x > 0 and _ask(a, Protocol.LAND_PAINT, [sq + Vector2i(-1, 0), true]) == true:
		sq.x -= 1
	_check(sq.x * 2 == START.x + RADIUS, "toward it as far as its border: %s" % sq)
	var old := s.territory.add_claim(2, {"cell": INSIDE}, "Боря")
	for way: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		_check(_ask(b, Protocol.LAND_PAINT, [s.territory.claims[old].sq + way, true]) != true, "a claim from before the circle does not grow")
	_stand(b, INSIDE + Vector3i(2, 0, 0))
	_stand(a, INSIDE + Vector3i(2, 0, 0))
	_check(s.territory.claims.has(old) and not s.actions.dig(b.who, [INSIDE + Vector3i.DOWN] as Array[Vector3i], 0.5).is_empty()
		and s.actions.dig(a.who, [INSIDE + Vector3i(1, -1, 0)] as Array[Vector3i], 0.5).is_empty(), "and is its owner's as it was")
	rules.peace_radius = 0
	_check(_ask(b, Protocol.LAND_PAINT, [s.territory.claims[old].sq + Vector2i(1, 0), true]) == true, "with no circle it grows")
	_end()


## By the start the ground stays as it was: nothing is set down, laid, planted nor dug there, so nobody is walled in
## or falls into a pit; what players had built there may be taken down.
func _test_kept_land() -> void:
	_begin()
	var near := START + Vector3i(3, 0, 0)
	var block := _some_block()
	for id: String in [block, "tools:workbench"]:
		a.who.inventory.add(id, 8)
	var made := _makes(near, block)
	_check(not made.values().has(true) and s.plans.cells.is_empty() and s.placed.things.size() == 2 and a.who.inventory.count(block) == 8,
		"by the start no ground is dug, no block laid, no ghost of one drawn and nothing set down: %s" % [made])
	made = _makes(INSIDE, block)
	_check(not made.values().has(false), "in the rest of the circle all of it goes, as on any land: %s" % [made])
	_stand(a, START + Vector3i(1, 0, 1))
	w.set_cell(near.x, FEET, near.z, Mat.DIRT)
	var wall := s.actions.dig(a.who, [near] as Array[Vector3i], 0.5)
	_check(not wall.is_empty() and w.get_cell(near.x, FEET, near.z) == Mat.AIR, "a wall some player had built there is taken down")
	var bench: Dictionary = s.placed.put("tools:workbench", near, {"by": 2})
	_check(_ask(a, Protocol.PROP_MOVE, [bench.cell, near + Vector3i(0, 0, 2), 0]) != true and is_same(s.placed.at(near), bench),
		"a thing that stood there before is not moved about there")
	_check(_ask(a, Protocol.PROP_TAKE, [near]) == true and s.placed.at(near).is_empty(), "but taken away it is")
	rules.peace_radius = 0
	_stand(a, START + Vector3i(1, 0, 1))
	bench = s.placed.put("tools:workbench", near, {"by": 1})
	_check(_ask(a, Protocol.PROP_MOVE, [bench.cell, near + Vector3i(0, 0, 2), 0]) == true and s.placed.at(near).is_empty()
		and not s.actions.dig(a.who, [near + Vector3i.DOWN] as Array[Vector3i], 0.5).is_empty(), "with no circle the start is as any land")
	_end()


## The first item that lays a block.
static func _some_block() -> String:
	return Array(Items.IDS).filter(func(id: String) -> bool: return Items.get_item(id).get("place", "") != "")[0]


## What Аня makes by cell `c`, standing there, of the `block`s and the workbenches in her bag, each whether it went.
func _makes(c: Vector3i, block: String) -> Dictionary:
	_stand(a, c)
	a.who.facing = Vector2i(0, -1)
	a.who.hands = [block, ""]
	var dug := s.actions.dig(a.who, [c + Vector3i(-1, -1, 0)] as Array[Vector3i], 0.5)
	return {"dug": not dug.is_empty(),
		"laid": _ask(a, Protocol.PLACE, [c + Vector3i(1, 0, 1), Vector3i.UP, FEET + 4]).get("placed", 0) == 1,
		"drawn": _ask(a, Protocol.PLAN, ["line", c + Vector3i(0, 0, 2), c + Vector3i(1, 0, 2), 2, 1, false, 0, true]) == 4,
		"set": _ask(a, Protocol.PROP_PUT_AT, ["tools:workbench", c + Vector3i(2, 0, -2), 0, true]) == true,
		"set in front": _ask(a, Protocol.PROP_PUT, ["tools:workbench", -1, FEET + 4, 0]) == true}


## A figure of the build mode drawn over the edge of the start's kept land, on uneven ground: off that land it cuts into
## a bump and stands on legs over a dip, on it nothing of it is drawn; and the preview shows just what the server draws.
func _test_kept_figure() -> void:
	_begin()
	# North of the start, away from the things of its camp.
	var from := START + Vector3i(2, 0, -4)
	var to := START + Vector3i(10, 0, -3)
	for x: int in [3, 8]:
		for z: int in [-4, -3]:
			for y in 2:
				w.set_cell(START.x + x, FEET + y, START.z + z, Mat.DIRT)
				w.set_natural(START.x + x, FEET + y, START.z + z, true)
	for x: int in [2, 10]:
		for z: int in [-4, -3]:
			w.set_cell(START.x + x, FEET - 1, START.z + z, Mat.AIR)
	var block := _some_block()
	_stand(a, INSIDE)
	a.who.inventory.add(block, 1)
	a.who.hands = [block, ""]
	var g := _Game.new()
	g.world = w
	g.rules = rules
	g.character = a.who
	g.player.position = a.who.position
	g.actions = WorldActions.new(w, {"season": 1, "day": 0}, rules)
	g.plans = Plans.new()
	g.land = Land.new()
	g.land.game = g
	g.land.take_start(s.peace.spots)
	var mode := BuildMode.new(g)
	mode.height = 1
	var stroke := {"plan": "plane", "first": from, "last": to}
	var shown: Dictionary = mode._sorted(stroke, mode.stroke_cells(stroke))
	_ask(a, Protocol.PLAN, ["plane", from, to, 1, 1, false, 0, true])
	var drawn: Dictionary = s.plans.cells
	_check(not drawn.keys().any(s.peace.keeps) and drawn.size() > 8, "nothing of a figure is drawn on the start's land: %s" % [drawn])
	_check(drawn.get(START + Vector3i(8, 0, -3)) == block and drawn.get(START + Vector3i(8, 1, -3)) == Plans.CUT
		and drawn.get(START + Vector3i(10, -1, -3)) == block, "off it the figure cuts into the bump and has its legs in the dip")
	var parts: Array = shown.fit + shown.legs + shown.fill + shown.cut
	_check(parts.size() == drawn.size() and drawn.has_all(parts), "the preview lights what the server draws and no more: %s" % [shown])
	_check(not shown.blocked.is_empty() and shown.blocked.all(s.peace.keeps), "and shows red what lies on the start's land")
	g.land.game = null
	_end()


## The campfire and the chest of the start are everyone's: used by all, taken, moved, put out or taken apart by nobody,
## also on a server with no circle. In single player they are the player's own.
func _test_camp() -> void:
	_begin()
	var fire: Dictionary = s.placed.things.filter(func(e: Dictionary) -> bool: return e.item == Placed.CAMPFIRE)[0]
	var chest: Dictionary = s.placed.things.filter(func(e: Dictionary) -> bool: return Items.is_chest(e.item))[0]
	_check(s.peace.spots.size() == 3 and s.peace.is_camp(fire) and s.peace.is_camp(chest), "the start knows its campfire and its chest")
	for radius: int in [RADIUS, 0]:
		rules.peace_radius = radius
		for e: Dictionary in [fire, chest]:
			_stand(a, e.cell + Vector3i(2, 0, 0))
			_check(_ask(a, Protocol.PROP_TAKE, [e.cell]) != true and _ask(a, Protocol.PROP_MOVE, [e.cell, e.cell + Vector3i(0, 0, 3), 1]) != true
				and _ask(a, Protocol.PROP_MOVE, [e.cell, e.cell, 1]) != true and is_same(s.placed.at(e.cell), e),
				"nobody takes or moves the start's %s (the circle %d wide)" % [e.item, radius])
		_stand(a, fire.cell + Vector3i(2, 0, 0))
		_check(_ask(a, Protocol.PROP_FIRE, [fire.cell, false]) != true and fire.lit, "nor puts its fire out")
	fire.lit = false
	_check(_ask(a, Protocol.PROP_DESTROY, [fire.cell]) != true and is_same(s.placed.at(fire.cell), fire), "nor takes it apart once it went out")
	a.who.inventory.add("resources:branch", 3)
	_check(_ask(a, Protocol.PROP_FIRE, [fire.cell, true]) == true and fire.lit and a.who.inventory.count("resources:branch") == 2, "anyone lights it")
	_stand(a, chest.cell + Vector3i(2, 0, 0))
	_check(_ask(a, Protocol.BAG_ALL, [null, chest.cell, 0]) > 0 and chest.items.count("resources:branch") == 2, "puts into the chest")
	_stand(b, chest.cell + Vector3i(2, 0, 0))
	_check(_ask(b, Protocol.BAG_ALL, [chest.cell, null, 0]) > 0 and b.who.inventory.count("resources:branch") == 2, "and another takes out of it")
	var own: Dictionary = s.placed.put(Placed.CAMPFIRE, OUTSIDE, {"by": 1})
	_stand(b, OUTSIDE + Vector3i(2, 0, 0))
	_check(_ask(b, Protocol.PROP_FIRE, [own.cell, false]) == true and _ask(b, Protocol.PROP_DESTROY, [own.cell]) == true and s.placed.at(OUTSIDE).is_empty(),
		"a player's own fire on nobody's land is put out and taken apart as ever")
	_end()
	_begin(false)
	fire = s.placed.things.filter(func(e: Dictionary) -> bool: return e.item == Placed.CAMPFIRE)[0]
	_stand(a, fire.cell + Vector3i(2, 0, 0))
	_check(s.peace.spots.is_empty() and _ask(a, Protocol.PROP_FIRE, [fire.cell, false]) == true and _ask(a, Protocol.PROP_DESTROY, [fire.cell]) == true,
		"in single player the camp is the player's own")
	chest = s.placed.things[0]
	_stand(a, chest.cell + Vector3i(2, 0, 0))
	_check(chest.items != null and _ask(a, Protocol.PROP_MOVE, [chest.cell, chest.cell + Vector3i(0, 0, 3), 1]) == true
		and _ask(a, Protocol.PROP_TAKE, [s.placed.things[0].cell]) == true and s.placed.things.is_empty(), "its chest is moved and taken as well")
	_end()


## Nobody is hit in the circle, nor out of it, nor into it; one in a fight does not run into it. A duel is fought there.
func _test_fights() -> void:
	_begin()
	var edge := START + Vector3i(RADIUS, 0, 0)
	for mode: String in ["land", "all"]:
		rules.pvp = mode
		_check(_strikes(OUTSIDE), "out of the circle a blow meets (%s)" % mode)
		s.fights.tags.clear()
		_check(not _strikes(INSIDE) and s.fights.why_not(a.who, b.who).why == "[no_hitting_in_the_peace_circle]", "in it none does (%s)" % mode)
		_check(not _strikes(edge + Vector3i(-1, 0, 0)) and s.peace.holds(a.who.position) and not s.peace.holds(b.who.position), "nor out of it")
		_check(not _strikes(edge, Vector3i(-1, 0, 0)) and not s.peace.holds(a.who.position) and s.peace.holds(b.who.position), "nor into it")
		_check(s.fights.tags.is_empty(), "and nobody is in a fight for it")
	_check(_shoots(OUTSIDE, Vector3i(-6, 0, 0)), "an arrow meets one out of the circle")
	s.fights.tags.clear()
	_check(not _shoots(edge + Vector3i(4, 0, 0), Vector3i(-6, 0, 0)) and b.who.vitals.health == b.who.vitals.MAX, "over the border it does not")
	for mode: String in ["land", "all"]:
		rules.pvp = mode
		_strikes(OUTSIDE)
		s.step_players(0.1)
		var stood := b.who.position
		_stand(b, INSIDE)
		s.step_players(0.1)
		_check(s.fights.tag_left(2) > 0.0 and b.who.position.distance_to(stood) < 1.0, "one in a fight is put back out of the circle (%s)" % mode)
		s.fights.tags.clear()
		_stand(b, INSIDE)
		s.step_players(0.1)
		_check(s.peace.holds(b.who.position), "the fight over, they walk in")
	_strikes(INSIDE)
	var now := Time.get_ticks_msec() / 1000.0
	_check(s.duels.ask(a.who, b.who, now) and s.duels.answer(b.who, a.who, 1, true, now), "two agree to a duel in the circle")
	s.duels.duels[1].start = now - 1.0
	_check(s.actions.strike(a.who).get("hit", false), "and fight it there")
	s.duels.give_up(a.who, s.players)
	rules.peace_radius = 0
	_check(_strikes(INSIDE), "with no circle the start is as any land")
	_end()


## One just back to life is hit by nobody for `revive_shield` seconds; their own blow or shot ends it, also at nobody;
## time and another death do. None in single player, nor where nobody fights.
func _test_shield() -> void:
	_begin()
	var dies := func() -> void:
		b.who.vitals.health = b.who.vitals.MAX
		b.who.die()
		_check(_ask(b, Protocol.REVIVE, [b.who.position]) == true, "one comes back to life")
	dies.call()
	_check(s.fights.shield_left(2) == 60.0 and s.fights.view(2)[3] == 60 and s.fights.safe(2) and not s.fights.safe(1), "and is protected for a minute")
	_check(not _strikes(OUTSIDE) and str(s.fights.why_not(a.who, b.who).why).contains("the_player_just_came_back"), "nobody hits them, out of the circle too")
	_live(20)
	_stand(b, OUTSIDE + Vector3i(0, 0, 9))
	_live(20)
	_check(is_equal_approx(s.fights.shield_left(2), 20.0) and s.fights.view(2)[3] == 20, "walking about does not end it, the time goes on")
	_live(21)
	_check(s.fights.shield_left(2) == 0.0 and _strikes(OUTSIDE), "the minute over, they are hit as anyone")
	s.fights.tags.clear()
	dies.call()
	_strikes(OUTSIDE)
	b.who.facing = Vector2i(-1, 0)
	b.who.vitals.stamina = b.who.vitals.MAX
	_check(s.actions.strike(b.who).get("hit", false) and s.fights.shield_left(2) == 0.0 and _strikes(OUTSIDE), "their own blow at a player ends it")
	s.fights.tags.clear()
	dies.call()
	_stand(b, OUTSIDE)
	b.who.hands = ["tools:wooden_bow", ""]
	b.who.inventory.add("tools:wooden_bow", 1)
	b.who.inventory.add(Tools.weapon("tools:wooden_bow").ammo, 1)
	b.who.vitals.stamina = b.who.vitals.MAX
	_check(not s.actions.shoot(b.who, b.who.position + Vector3(0.0, 0.0, 5.0), 1.0).is_empty() and s.fights.shield_left(2) == 0.0,
		"so does a shot, whoever it was meant for")
	b.who.hands = ["", ""]
	dies.call()
	s.fights.shields[2] = 5.0
	b.who.die()
	s.step_players(0.1)
	_check(s.fights.shield_left(2) == 0.0, "and dying again")
	rules.pvp = "off"
	_ask(b, Protocol.REVIVE, [b.who.position])
	_check(s.fights.shield_left(2) == 0.0 and not s.fights.safe(2), "where nobody fights there is none")
	rules.pvp = "land"
	rules.revive_shield = 0
	dies.call()
	_check(s.fights.shield_left(2) == 0.0, "nor where the server's owner turned it off")
	_end()
	_begin(false)
	dies.call()
	_check(s.fights.shield_left(2) == 0.0, "nor in single player")
	_end()


## Taking what is another's ends that protection: out of a chest, a thing or the sack of one of no team of theirs; one's
## own, a teammate's, what is nobody's or open to all does not, nor putting something in.
func _test_shield_thefts() -> void:
	_begin()
	var item := "resources:branch"
	var protect := func() -> void:
		s.fights.shield(2)
		b.who.inventory.take_all()
	var chest_of := func(by: int, id := "tools:chest") -> Dictionary:
		var e: Dictionary = s.placed.put(id, OUTSIDE + Vector3i(2, 0, 0), {"by": by} if by >= 0 else {})
		e.items.add(item, 3)
		_stand(b, OUTSIDE)
		protect.call()
		return e
	var gone := func(e: Dictionary) -> void:
		s.placed.take_away(e)
	var takes := {
		"by one slot": func(e: Dictionary) -> Variant: return _ask(b, Protocol.BAG_PUT, [e.cell, 0, null, 0]),
		"by a tap on it": func(e: Dictionary) -> Variant: return _ask(b, Protocol.BAG_MOVE, [e.cell, 0, null]),
		"all at once": func(e: Dictionary) -> Variant: return _ask(b, Protocol.BAG_ALL, [e.cell, null, 0]),
		"to throw it away": func(e: Dictionary) -> Variant: return _ask(b, Protocol.BAG_DESTROY, [e.cell, 0]),
	}
	for how: String in takes:
		for by: int in [1, 2, -1]:
			var e: Dictionary = chest_of.call(by)
			takes[how].call(e)
			_check(e.items.count(item) < 3 and (s.fights.shield_left(2) == 0.0) == (by == 1),
				"what is taken %s out of the chest of player %d (their own number is 2) %s it" % [how, by, "ends" if by == 1 else "does not end"])
			gone.call(e)
	var open: Array = Array(Items.IDS).filter(func(id: String) -> bool: return Items.get_item(id).get("open_to_all", false))
	_check(not open.is_empty(), "there is a box open to all")
	var box: Dictionary = chest_of.call(1, open[0])
	_check(_ask(b, Protocol.BAG_ALL, [box.cell, null, 0]) > 0 and s.fights.shield_left(2) > 0.0, "taking out of a box open to all does not end it")
	gone.call(box)
	var theirs: Dictionary = chest_of.call(1)
	b.who.inventory.add(item, 2)
	_check(_ask(b, Protocol.BAG_ALL, [null, theirs.cell, 0]) > 0 and s.fights.shield_left(2) > 0.0, "nor putting something into a stranger's chest")
	theirs.items.take_all()
	_check(_ask(b, Protocol.BAG_ALL, [theirs.cell, null, 0]) == 0 and s.fights.shield_left(2) > 0.0, "nor looking into an empty one")
	_check(_ask(b, Protocol.PROP_TAKE, [theirs.cell]) == true and s.fights.shield_left(2) == 0.0, "taking the thing itself does")
	# What lies in a stranger's kiln is theirs, done or not; what is laid into it is given to them.
	var clay := "resources:clay"
	b.who.skills.gain("craft", 5000.0)
	b.who.skills.gain("build", 5000.0)
	var kiln: Dictionary = chest_of.call(1, "tools:kiln")
	kiln.items.take_all()
	b.who.inventory.add(clay, 5)
	_check(_ask(b, Protocol.BAG_MOVE, [null, b.who.inventory.slots.find_custom(func(k: Variant) -> bool: return k != null), kiln.cell]) == 5
		and s.fights.shield_left(2) > 0.0, "clay laid into a stranger's kiln does not end it")
	for how: Array in [["turned to another thing", Protocol.WORK_TURN, [kiln.cell, 0, "materials:roof_tiles"]], ["taken back by one slot", Protocol.BAG_PUT, [kiln.cell, 0, null, 0]],
			["taken back by a tap on it", Protocol.BAG_MOVE, [kiln.cell, 0, null]]]:
		kiln.items.take_all()
		kiln.items.lay_work(0, [clay, 5], {"days": 1.0, "recipe": "tools:brick", "times": 5, "gives": [["materials:brick", 1, 1.0]],
			"with": [], "was": 0, "q": 50, "text": "", "by": 1})
		protect.call()
		_check(_ask(b, how[1], how[2]) and s.fights.shield_left(2) == 0.0, "a stranger's clay in a kiln %s ends it" % how[0])
	gone.call(kiln)
	s.teams.invite(1, "Аня", 2, 0.0)
	s.teams.accept(2, "Боря", 1, 0.0)
	theirs = chest_of.call(1)
	_check(_ask(b, Protocol.BAG_ALL, [theirs.cell, null, 0]) > 0 and s.fights.shield_left(2) > 0.0, "a teammate's chest is as one's own")
	s.teams.leave(2)
	protect.call()
	_stand(a, OUTSIDE)
	a.who.inventory.add(item, 5)
	a.who.die()
	s.clock.day += ceili(s.clock.days(a.who.SACK_SAFE)) + 1
	_stand(b, OUTSIDE)
	protect.call()
	s.actions.pick_up_near(b.who, s.actions.PICKUP_ALL)
	_check(b.who.inventory.count(item) >= 5 and s.fights.shield_left(2) == 0.0, "a stranger's sack taken ends it")
	b.who.inventory.take_all()
	_stand(b, OUTSIDE + Vector3i(0, 0, 6))
	b.who.inventory.add(item, 5)
	b.who.die()
	_ask(b, Protocol.REVIVE, [b.who.position])
	_stand(b, OUTSIDE + Vector3i(0, 0, 6))
	s.actions.pick_up_near(b.who, s.actions.PICKUP_ALL)
	_check(b.who.inventory.count(item) >= 5 and s.fights.shield_left(2) > 0.0, "one's own sack does not")
	_end()


## Where one comes back with no fire of their own: by the start's campfire; once it is gone, at the start itself, never
## at the first campfire some player set down (everyone came back at a stranger's, decision 243).
func _test_home() -> void:
	_begin()
	var start := _at(START)
	var fire: Dictionary = s.placed.things.filter(func(e: Dictionary) -> bool: return e.item == Placed.CAMPFIRE)[0]
	a.who.find_home(s.placed, start)
	var by_fire := a.who.home
	_check(by_fire.distance_to(_at(fire.cell)) < 2.0, "one comes back by the start's campfire")
	s.placed.take_away(fire)
	var other: Dictionary = s.placed.put(Placed.CAMPFIRE, OUTSIDE, {"by": 2})
	a.who.find_home(s.placed, start)
	_check(a.who.home == start, "a world whose start lost its fire brings one back to the start, not to a stranger's fire")
	s.placed.put(Placed.CAMPFIRE, fire.cell)
	a.who.find_home(s.placed, start)
	_check(s.placed.things.find(other) < s.placed.things.size() - 1 and a.who.home == by_fire, "with its fire there again, by it, whatever fire is older")
	a.who.find_home(s.placed)
	_check(a.who.home.distance_to(_at(OUTSIDE)) < 2.0, "in single player by the first campfire there is, as ever")
	_end()


## What a game is told: where the start is (the welcome), so the client's copy of the circle and of the camp is the
## server's; the protection's seconds, begun and over; and who may not be hit now.
func _test_told() -> void:
	_begin()
	var land := Land.new()
	land.game = _Game.new()
	land.game.rules = rules
	land.game.world = w
	land.game.placed = s.placed
	land.take_start(null)
	_check(not land.peace.on(), "a server that tells no start has no circle")
	land.take_start(bytes_to_var(var_to_bytes(s.peace.spots)))
	_check(land.peace.spots == s.peace.spots and land.peace.on() and land.peace.radius() == RADIUS, "the start told over a socket makes the same circle")
	land.take_start([Vector2(1.0, 2.0), "north", null, Vector2(INF, 0.0), 7])
	_check(land.peace.spots == ([Vector2(1.0, 2.0)] as Array[Vector2]), "and nonsense in it is left out")
	land.take_start(s.peace.spots)
	var chest: Dictionary = s.placed.things.filter(func(e: Dictionary) -> bool: return Items.is_chest(e.item))[0]
	_check(land.everyones(chest) and not land.may_build_on(chest.cell) and not land.everyones({}), "the start's chest is known for everyone's")
	var crossed: Array = []
	land.peace_crossed.connect(func(inside: bool) -> void: crossed.append(inside))
	for c: Vector3i in [INSIDE, START + Vector3i(RADIUS, 0, 0), INSIDE, OUTSIDE, OUTSIDE + Vector3i(1, 0, 0), INSIDE]:
		land._step_peace(_at(c))
	_check(crossed == [true, false, true], "going out of the circle and back in is told, walking along its border is not: %s" % [crossed])
	var team := Team.new()
	var shown: Array = []
	var heard := func(on: bool) -> void: shown.append([on, team.shield])
	team.shield_changed.connect(heard)
	for left: float in [0.0, 60.0, 59.0, 0.0]:
		s.fights.shields[1] = left
		team.take_fight(s.fights.view(1))
	team.shield_changed.disconnect(heard)
	_check(shown == [[true, 60], [false, 0]] and team.pvp == "land", "the protection after a death is told as it begins and as it is over: %s" % [shown])
	s.fights.shields.clear()
	_stand(a, OUTSIDE)
	_stand(b, OUTSIDE + Vector3i(2, 0, 0))
	var safe := func() -> Array:
		var out := []
		for bytes: PackedByteArray in a.flush():
			var e: Array = Protocol.decode(bytes)
			if e[0] == Protocol.PEOPLE:
				out.append_array(e[1].map(func(m: Array) -> bool: return m[5] & Protocol.SAFE != 0))
		return out
	_check(safe.call() == [false], "one who may be hit is told without a mark")
	s.fights.shield(2)
	_check(safe.call() == [true], "one just back to life with it")
	s.fights.drop_shield(b.who)
	_check(safe.call() == [false], "till it is over")
	rules.newcomer_minutes = 60
	_check(safe.call() == [true], "a newcomer has it too")
	_end()


## What the ground shows (PeaceView): the stones of the border, each once its chunk is drawn and gone with it, on the
## ground or the water's face, aside from what stands in their place, laid again where the ground changed; the grass low
## round them; in the build mode the start's own land.
func _test_drawn() -> void:
	_begin()
	var game := _Game.new()
	game.rules = rules
	game.world = w
	game.placed = s.placed
	game.land = Land.new()
	game.land.game = game
	game.land.take_start(s.peace.spots)
	var view := PeaceView.new(game)
	var middle: Vector2 = s.peace.spots[0]
	var frames := func(n: int) -> void:
		for i in n:
			view._process(0.02)
	var lie := func() -> int: return Array(view._lies).filter(func(at: Vector3) -> bool: return at != PeaceView.NONE).size()
	var level := func(i: int) -> float: return view._lies[i].y / WorldData.CELL
	var off := func(i: int) -> float:
		return Vector2(view._lies[i].x, view._lies[i].z).distance_to(view._places[i] * WorldData.CELL) / WorldData.CELL
	view.look()
	var count := view._places.size()
	_check(count > 20 and Array(view._places).all(func(p: Vector2) -> bool: return is_equal_approx(p.distance_to(middle), RADIUS)),
		"the stones have their places all along the border: %d" % count)
	# The grass: known before the first chunk is drawn.
	var under := Vector2i(floori(middle.x) + RADIUS, floori(middle.y))
	_check(w.low_grass.get(under) == false and w.low_grass.get(under + Vector2i.RIGHT) == true and not w.low_grass.has(Vector2i(START.x, START.z)),
		"no grass under a stone, low grass beside it, all of it elsewhere")
	var kinds: Array[int] = [Grass.TALL + 1, Grass.FLOWER, 2, Grass.LOW]
	Grass.lower(kinds, true)
	_check(kinds == ([Grass.LOW + 1, Grass.FLOWER, 2, Grass.LOW] as Array[int]), "low grass is the tall one's own tufts: %s" % [kinds])
	Grass.lower(kinds, false)
	_check(kinds == ([Grass.FLOWER] as Array[int]), "a flower stays where there is no grass: %s" % [kinds])
	_check(is_same(w.snapshot(Vector2i(2, 2)).low_grass, w.low_grass), "the workers draw by the same")
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	frames.call(count)
	_check(lie.call() == 0 and view._left.is_empty(), "nothing is laid on a chunk not drawn yet")
	var east := WorldData.chunk_key(under.x, under.y)
	game.chunks.drawn[east] = true
	view.on_painted(null, east, true)
	_check(view._left.is_empty(), "a chunk whose crowns alone were drawn lays none")
	view.on_painted(null, east, false)
	frames.call(count)
	_check(lie.call() == view._in_chunk[east].size() and view._lies[0] != PeaceView.NONE, "a chunk drawn lays its own stones: %d" % lie.call())
	var stones: MeshInstance3D = view._stones[east]
	var corners := 0
	var held := true
	for i: int in view._in_chunk[east]:
		corners += view._faces[i % PeaceView.SHAPES.size() * 2 + i / 2 % 2].verts.size()
		held = held and AABB(stones.mesh.get_aabb().position + stones.position, stones.mesh.get_aabb().size).grow(0.01).has_point(view._lies[i])
	_check(view._stones.size() == 1 and stones.mesh.surface_get_array_len(0) == corners and held and stones.layers == PixelView.LAYER_THINGS,
		"in one mesh, drawn as the things are: %d corners of %d" % [stones.mesh.surface_get_array_len(0), corners])
	view.on_painted(null, east, false)
	frames.call(count)
	_check(is_same(view._stones[east], stones), "a chunk drawn anew keeps it while each lies where it lay")
	for key: Vector2i in w.chunks:
		game.chunks.drawn[key] = true
		view.on_painted(null, key, false)
	view._process(0.02)
	_check(not view._left.is_empty(), "not all of them in one frame")
	frames.call(count)
	_check(lie.call() == count and range(count).all(func(i: int) -> bool: return is_equal_approx(level.call(i), FEET) and off.call(i) < 0.2),
		"each on the ground at its place: %d of %d" % [lie.call(), count])
	# The ground under one changes.
	view.on_cell_changed(START)
	_check(view._left.is_empty(), "a change far from the border touches none")
	for z in range(-2, 3):
		for x in range(-2, 3):
			w.set_cell(under.x + x, 1, under.y + z, Mat.WATER)
	view.on_cell_changed(Vector3i(under.x, 1, under.y))
	_check(view._left.has(east) and view._left.size() < 4, "one by the border the stones by it alone: %s" % [view._left])
	frames.call(3)
	_check(absf(level.call(0) - (1.0 + w.water_top(1) - PeaceView.DEEP)) < 0.13, "over water it lies at its face: %s" % level.call(0))
	for z in range(-2, 3):
		for x in range(-2, 3):
			w.set_cell(under.x + x, 1, under.y + z, Mat.DIRT)
			w.set_natural(under.x + x, 1, under.y + z, true)
	w.set_cell(under.x, FEET, under.y, Mat.STONE)
	view.on_cell_changed(Vector3i(under.x, FEET, under.y))
	frames.call(3)
	_check(off.call(0) > 0.8 and off.call(0) < 1.2 and is_equal_approx(level.call(0), FEET), "a wall in its place puts it a step aside: %s" % off.call(0))
	w.set_cell(under.x, FEET, under.y, Mat.AIR)
	var bench: Dictionary = s.placed.put("tools:workbench", Vector3i(under.x, FEET, under.y))
	view.on_thing(bench)
	frames.call(3)
	_check(off.call(0) > 0.8 and off.call(0) < 1.2, "and so does a thing: %s" % off.call(0))
	s.placed.take_away(bench)
	view.on_thing(bench)
	frames.call(3)
	_check(off.call(0) < 0.2, "taken away, the stone lies there again: %s" % off.call(0))
	game.chunks.drawn.erase(east)
	view.on_freed(east)
	view.on_thing(bench)
	frames.call(3)
	_check(lie.call() == count - view._in_chunk[east].size() and view._lies[0] == PeaceView.NONE and not view._stones.has(east),
		"a chunk drawn no more takes its stones")
	# The start's own land in the build mode.
	game.player.position = _at(START)
	game.build.on = true
	frames.call(1)
	_check(view._kept.visible and view._kept.mesh == null, "the start's own land is not lit in one frame")
	frames.call(30)
	var kept := 0
	for z in SIZE:
		for x in SIZE:
			kept += int(s.peace.keeps(Vector3i(x, 0, z)))
	_check(view._kept.mesh != null and view._kept_cells.size() == kept, "but whole in a few: %d cells of %d" % [view._kept_cells.size(), kept])
	w.set_cell(START.x, FEET, START.z, Mat.STONE)
	view.on_cell_changed(START)
	frames.call(30)
	_check(view._kept_cells.has(START) and not view._kept_cells.has(START + Vector3i.DOWN), "and anew where a cell was set there")
	game.build.on = false
	game.chunks.again.clear()
	rules.peace_radius = 0
	frames.call(1)
	_check(lie.call() == 0 and view._stones.is_empty() and not view._kept.visible, "nothing shows with no circle")
	_check(w.low_grass.is_empty() and game.chunks.again.has(east), "and the grass stands as it grew")
	view.free()
	game.land.game = null
	_end()


class _Game:
	var link := _Link.new()
	var team = null
	var placed = null
	var rules = null
	var world = null
	var player := _Body.new()
	var land = null
	var build := _Build.new()
	var chunks := _Chunks.new()
	var world_mat: Material = null
	var controls := _Controls.new(self)
	var settings := _Settings.new()
	var character = null
	var actions = null
	var plans = null


class _Body:
	var position := Vector3.ZERO


## The chunks drawn and those to be drawn anew (ChunkStreamer.is_shown, remesh_chunk).
class _Chunks:
	var drawn := {}
	var again := {}

	func is_shown(key: Vector2i) -> bool:
		return drawn.has(key)

	func remesh_chunk(key: Vector2i) -> void:
		again[key] = true


class _Build:
	var on := false


## What the hand in use holds (Controls.held).
class _Controls:
	var _game: WeakRef

	func _init(game) -> void:
		_game = weakref(game)

	func held() -> String:
		return _game.get_ref().character.hands[0]


## The settings as they come.
class _Settings:
	func value(_name: String, by_default: Variant) -> Variant:
		return by_default


## The server link's own number alone (ServerLink.my_id).
class _Link:
	func my_id(_none := -1) -> int:
		return 1
