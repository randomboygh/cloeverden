extends "res://tests/unit/test_case.gd"
## A player's requests done by the rules on the server's side through the loop of single player
## (LocalHost), in parts run in order on one session: the events of their state back
## (PlayerLink), a request sent twice done once, requests that do not fit refused.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Requests := preload("res://src/server/requests.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const ServerPlayer := preload("res://src/server/player.gd")
const Connection := preload("res://src/client/net/connection.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")
const RemotePlaced := preload("res://src/client/net/remote_placed.gd")
const RemoteClock := preload("res://src/client/net/remote_clock.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const RemoteActions := preload("res://src/client/net/remote_actions.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const BeastWay := preload("res://src/shared/game/beasts/beast_way.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const WorldText := preload("res://src/shared/world/world_text.gd")


## What the parts of _test_requests() share, set as they run.
var w: WorldData
var placed: Placed
var s: Session
var host: LocalHost
var net: Connection
var a
var shop
var events: Array
var copy: RemotePlaced
var clock: RemoteClock
var wild: RemoteWildlife
var at: Vector3
var cell: Vector3i
var chest
var bed_cell: Vector3i
var stood: Vector3
var fire_cell: Vector3i
var g0: Vector3i


func run() -> void:
	_test_requests()


## A character plays through the loop: joins the server in the game, tells it where
## the body is, digs, crafts, moves a stack into a chest, comes back from the dead; the
## server's events bring the client its state before the reply, and the client's copies
## of the things placed, the clock and the animals follow the server's; a request sent
## twice is done once; one that does not fit is refused.
func _test_requests() -> void:
	_test_requests_join()
	_test_requests_input()
	_test_requests_phenomena()
	_test_requests_clock_pins()
	_test_requests_input_layout()
	_test_requests_dig()
	_test_requests_craft()
	_test_requests_knowledge()
	_test_requests_album()
	_test_requests_finds()
	_test_requests_flush()
	_test_requests_chest()
	_test_requests_chest_moved()
	_test_requests_chest_erased()
	_test_requests_bag_in_bag()
	_test_requests_chests_in_turn()
	_test_requests_ordinary_chests()
	_test_requests_spread()
	_test_requests_station()
	_test_requests_reach()
	_test_requests_chat()
	_test_requests_bed()
	_test_requests_seats()
	_test_requests_one_corner()
	_test_requests_fire()
	_test_requests_door()
	_test_requests_blueprint()
	_test_requests_plan_history()
	_test_requests_animal()
	_test_requests_far_animal()
	_test_requests_trail()
	_test_requests_tame()
	_test_requests_tend()
	_test_requests_name()
	_test_requests_whistle()
	_test_requests_bird_call()
	_test_requests_throw()
	_test_requests_ball()
	_test_requests_respawn()
	_test_requests_nag()
	_test_requests_repeat()
	_test_requests_props_pieces()
	_test_requests_leave()
	# The parts' state let go, as a local would be (lambdas on signals hold this file).
	w = null
	placed = null
	s = null
	host = null
	net = null
	a = null
	shop = null
	copy = null
	clock = null
	wild = null
	chest = null


func _test_requests_join() -> void:
	w = WorldData.new(8, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	placed = Placed.new()
	s = Session.new(w, null, Clock.new(), Rules.of({"instant_craft": true}), placed)
	s.clock.weather = Clock.RAIN
	s.clock.time_of_day = 0.4
	host = LocalHost.new(s)
	net = host.join()
	a = host.player
	shop = host.workshop
	_check(a.check_moves and host.link.requests.paced and host.link.requests.may_cheat and not host.link.send_world,
		"over the loop the body told is checked and the hands' work paced, as over a socket (audit NET-11)")
	host.check_own_moves(false)
	_check(not a.check_moves and host.link.requests.paced,
		"out of the developer mode the loop's own body is taken as told, the hands still paced (check_own_moves)")
	host.check_own_moves(true)
	_check(a.check_moves, "in the developer mode it is checked as a socket's")
	# The parts below put the body anywhere and ask at any pace.
	host.trust_client()
	host.check_own_moves(true)
	_check(not a.check_moves, "the tools' trust_client stays whatever the developer mode says")
	_check(s.players == [a] and s.workshops == [shop], "the player who joins is in the session with their workshop")
	events = []
	net.event.connect(func(kind: String, args: Variant) -> void: events.append([kind, args]))
	# The client's copies, fed as Mirror feeds them.
	copy = RemotePlaced.new()
	copy.world = w
	clock = RemoteClock.new()
	wild = RemoteWildlife.new()
	net.event.connect(_feed.bind(copy, clock, wild))


func _test_requests_input() -> void:
	at = Vector3(8.5, 2.0, 8.5) * WorldData.CELL
	net.send(Protocol.INPUT, [at, Vector3i(8, 2, 8), Vector2i(0, -1), ["", ""], 0, 0, false, false, false, false, Vector3.INF,
		Vector2(0.0, 1.0), Vector2(12.0, 8.0), true, "", 0.0, 0, Vector3.INF, 1.0])
	_check(a.position == at and a.feet() == Vector3i(8, 2, 8) and a.facing_step() == Vector2i(0, -1) and a.held() == "",
		"the server's character stands where the client's body is, with its hands")
	_check(a.view_right == Vector2(0.0, 1.0) and a.view_half == Vector2(12.0, 8.0), "and with the player's screen")
	net.send(Protocol.INPUT, [at, Vector3i(8, 2, 8)])
	_check(a.position == at, "an input that does not fit changes nothing")
	host.flush(net)
	var you: Array = events.filter(func(e: Array) -> bool: return e[0] == Protocol.YOU)
	_check(you.size() == 1 and you[0][1].inventory == a.inventory.to_dict() and you[0][1].vitals[0] == a.vitals.health,
		"the first flush brings the player their state")
	_check(events.has([Protocol.CLOCK, [s.clock.snapshot()]]) and clock.weather == Clock.RAIN and clock.time_of_day == 0.4
		and events.has([Protocol.PROPS, [[], true]]) and copy.things.is_empty(), "and the clock and the things placed (none yet)")
	clock.advance(Clock.DAY_LENGTH * 0.1)
	_check(is_equal_approx(clock.time_of_day, 0.5) and clock.weather == Clock.RAIN, "the copy of the clock runs the time of day between snapshots")
	_check(not clock.from_snapshot([1, 2]) and not clock.from_snapshot(s.clock.snapshot().map(func(_v: Variant) -> String: return "x")),
		"a snapshot of another shape or of strings is refused")


func _test_requests_clock_pins() -> void:
	var pinned := RemoteClock.new()
	s.clock.moon_pin = 0.25
	_check(pinned.from_snapshot(s.clock.snapshot()) and pinned.moon_pin == 0.25, "the moon the playtest page pins comes with the clock")
	s.clock.moon_pin = -1.0
	s.clock.air_pin = 35.0
	_check(pinned.from_snapshot(s.clock.snapshot()) and pinned.air_pin == 35.0 and pinned.air_pinned(),
		"the air the playtest page pins comes with the clock")
	s.clock.air_pin = RemoteClock.FREE_AIR
	s.clock.wind_pin = 1.5
	s.clock.wind_dir_pin = PI / 2
	_check(pinned.from_snapshot(s.clock.snapshot()) and pinned.wind_pin == 1.5 and pinned.wind_dir_pin == PI / 2,
		"the wind the playtest page pins comes with the clock")
	s.clock.wind_pin = -1.0
	s.clock.wind_dir_pin = RemoteClock.FREE_WIND_DIR
	var told: Array[int] = []
	var fresh := RemoteClock.new()
	fresh.season_changed.connect(func(season: int) -> void: told.append(season))
	var server_clock := Clock.new()
	server_clock.season = Clock.WINTER
	fresh.from_snapshot(server_clock.snapshot())
	server_clock.season = Clock.SPRING
	fresh.from_snapshot(server_clock.snapshot())
	_check(told == [Clock.SPRING] and fresh.season == Clock.SPRING,
		"the copy takes the season of its first snapshot quietly and tells the next one")


## The rare phenomena that run: told with the first flush and at each change, taken by the copy of the clock, whose own
## time moves them on; the playtest page's pick is a cheat.
func _test_requests_phenomena() -> void:
	_check(events.has([Protocol.PHENOMENA, [[]]]) and clock.calendar.running.is_empty(), "one who comes in is told of the phenomena, none running now")
	events.clear()
	var ends := [0]
	clock.calendar.changed.connect(func() -> void: ends[0] += 1)
	s.clock.calendar.pin = "biomes:poppy_bloom"
	s.clock.look_at_calendar()
	host.flush(net)
	host.flush(net)
	var told: Array = events.filter(func(e: Array) -> bool: return e[0] == Protocol.PHENOMENA)
	_check(told == [[Protocol.PHENOMENA, [[["biomes:poppy_bloom", -1.0]]]]], "one that began is told once: %s" % [told])
	_check(clock.calendar.runs("biomes:poppy_bloom") and clock.calendar.bloom(clock) == 1.0 and ends[0] == 1
		and s.world.phenomena.size() == 1, "the copy has it at its height, the world its flowers")
	s.clock.calendar.pin = ""
	s.clock.look_at_calendar()
	host.flush(net)
	_check(clock.calendar.running.is_empty() and ends[0] == 2 and s.world.phenomena.is_empty(), "and its end")


func _test_requests_input_layout() -> void:
	# INPUT's layout is kept in three places (Mirror, Player.take_input, server_test):
	# one of Protocol.INPUT_SIZE in Mirror's types is taken, a short one is not.
	var input: Array = [Vector3(4, 2, 4), Vector3i(1, 0, 1), Vector2i(0, 1), ["a", "b"], 1, 0, true, false, false, false,
		Vector3.INF, Vector2(1.0, 0.0), Vector2(12.0, 8.0), true, "", 0.0, 0, Vector3.INF, 0.3]
	var taker := ServerPlayer.new()
	taker.take_input(input.slice(0, input.size() - 1))
	var refused := taker.hands == ["", ""]
	taker.take_input(input)
	_check(input.size() == Protocol.INPUT_SIZE and refused and taker.hands == ["a", "b"] and taker.feet_cell == Vector3i(1, 0, 1),
		"an INPUT of Protocol.INPUT_SIZE fields is taken, a short one is not")


func _test_requests_dig() -> void:
	events.clear()
	var r = net.request(Protocol.DIG, [Vector3i(8, 1, 7), Vector3i.UP])
	_check(r.done and r.value is Dictionary and r.value.has("swing") and w.get_cell(8, 1, 7) == Mat.AIR,
		"a dig request over the loop is done at once and answered with what the rule gave")
	a.haste = 4.0
	a.vitals.stamina = a.vitals.MAX
	var fast = net.request(Protocol.DIG, [Vector3i(9, 1, 7), Vector3i.UP])
	a.haste = 1.0
	_check(fast.value is Dictionary and fast.value.has("time") and is_equal_approx(fast.value.swing * 4.0, r.value.swing)
		and is_equal_approx(fast.value.time * 4.0, r.value.time),
		"at the playtest pace of work ×4 the swing comes back four times shorter: %s" % [fast.value])
	var seen: Array = []
	r.then(func(v: Variant) -> void: seen.append(v))
	_check(seen.size() == 1 and seen[0] == r.value, "a callback given after the reply runs at once")
	_check(net.sent_bytes > 0 and net.received_bytes > 0 and net.pending() == 0,
		"the bytes both ways are counted (%d sent, %d received)" % [net.sent_bytes, net.received_bytes])
	_check(net.request(Protocol.EAT, ["x"]).value == null and net.request(Protocol.DIG, [Vector3i.ZERO]).value == null
		and net.request("nothing", []).value == null, "a request that does not fit is answered null and does nothing")


## The album of collectible cards: a deed's part is told with what came, the cards are put together, taken into the bag
## and back by requests, each answered after the album's copy was told of it.
func _test_requests_album() -> void:
	events.clear()
	s.deeds.deed(a, "near", "animals:bear")
	s.tick(0.1)
	host.flush(net)
	var told: Array = events.filter(func(e: Array) -> bool: return e[0] == Protocol.ALBUM)
	_check(told.size() == 1 and told[0][1][1].get("core:bear", [0])[0] == 2 and ["core:bear", 2] in told[0][1][3],
		"a deed's parts are told with the card and how many came: %s" % [told])
	a.album.add_parts("core:bear", 11, 0)
	# One, whether or not the deed brought one by luck (CardDeeds.WILD).
	a.album.wild = 1
	events.clear()
	_check(net.request(Protocol.ALBUM_MAKE, ["core:bear", 0]).value == 3 and a.album.count("core:bear", 0) == 3,
		"all the sketches there are parts for are put together at once")
	_check(net.request(Protocol.ALBUM_MAKE, ["core:bear", 1]).value == 1 and net.request(Protocol.ALBUM_MAKE, ["core:bear", 1]).value == 0,
		"three of them are a copper card, and no more")
	_check(net.request(Protocol.ALBUM_WILD, ["core:bear"]).value == true and a.album.parts("core:bear") == 2
		and net.request(Protocol.ALBUM_WILD, ["core:bear"]).value == false, "a part that fits any card is added, while there is one")
	told = events.filter(func(e: Array) -> bool: return e[0] == Protocol.ALBUM)
	_check(not told.is_empty() and told[-1][1][1].get("core:bear") == a.album.of("core:bear") and told[-1][1][2] == a.album.wild
		and not told[-1][1][0], "what changed is told, not the whole album: %s" % [told])
	_check(net.request(Protocol.ALBUM_TAKE, ["core:bear", 1]).value == true and a.inventory.count("core:card") == 1
		and a.album.count("core:bear", 1) == 0, "a card goes into the bag as a thing")
	var at: int = range(a.inventory.slots.size()).filter(func(i: int) -> bool:
		return a.inventory.slots[i] != null and a.inventory.slots[i][0] == "core:card")[0]
	_check(net.request(Protocol.ALBUM_PUT, [at]).value == true and a.inventory.count("core:card") == 0
		and a.album.count("core:bear", 1) == 1, "and back into the album")
	_check(net.request(Protocol.ALBUM_MAKE, ["core:bear"]).value == null and net.request(Protocol.ALBUM_TAKE, [1, 1]).value == null
		and net.request(Protocol.ALBUM_PUT, ["x"]).value == null and net.request(Protocol.ALBUM_WILD, [["core:bear"]]).value == null,
		"a request about the album that does not fit is answered null")


## The things of the collections a player got are told together, one line a kind, a richer card marked as new; a bag filled at
## once is no find.
func _test_requests_finds() -> void:
	const LADYBIRD := "animals:ladybird"
	var told := func() -> Array:
		host.flush(net)
		var out := events.filter(func(e: Array) -> bool: return e[0] == Protocol.FINDS).map(func(e: Array) -> Array: return e[1])
		events.clear()
		return out
	told.call()
	var called: String = a.player_name
	a.player_name = "Ann"
	a.inventory.add(LADYBIRD, 2)
	var first: Array = told.call()
	_check(first == [[[LADYBIRD, 0, true]]], "the first thing of a collection is told of: %s" % [first])
	a.inventory.add(LADYBIRD, 1)
	_check(told.call().is_empty(), "the next ordinary one is not")
	var n: int = Specimens.least(LADYBIRD, 2)
	for size: int in [n + 1, n]:
		a.inventory.add(LADYBIRD, 1, 0, null, Inventory.NORMAL, "%d|" % size)
	var fine: Array = told.call()
	_check(fine == [[[LADYBIRD, n + 1, true]]], "two fine ones at once are one line, the largest, new by its grade: %s" % [fine])
	_check(a.inventory.slots.any(func(x) -> bool: return x != null and Inventory.text_of(x) == "%d|Ann" % n),
		"and they are the player's own by then")
	a.inventory.add(LADYBIRD, 1, 0, null, Inventory.NORMAL, "%d|" % n)
	fine = told.call()
	_check(fine == [[[LADYBIRD, n, false]]], "one no richer than those before is told of as no new card: %s" % [fine])
	var many := ["animals:stag_beetle", "animals:dragonfly", "animals:grasshopper", "animals:rose_chafer", "materials:seashell",
		"materials:murex", "materials:feather"]
	for id: String in many:
		a.inventory.add(id, 1)
	_check(told.call().is_empty(), "a bag filled with them is no find")
	for id: String in many + [LADYBIRD]:
		a.inventory.remove(id, 99)
	a.player_name = called
	host.flush(net)


func _test_requests_craft() -> void:
	events.clear()
	a.inventory.add("resources:fiber", 3)
	var order: Array = []
	net.event.connect(func(kind: String, _args: Variant) -> void: order.append(kind))
	var craft = net.request(Protocol.CRAFT, ["materials:cord", 1]).then(func(_v: Variant) -> void: order.append("reply"))
	_check(craft.value == 1 and shop.queue.jobs.size() == 1, "a recipe is started by its id")
	_check(order.has(Protocol.YOU) and order.has(Protocol.SHOP) and order.back() == "reply",
		"the state changed comes before the reply: %s" % [order])
	_check(events.any(func(e: Array) -> bool: return e[0] == Protocol.KNOWLEDGE and e[1][0].get("seen", []).has("resources:fiber"))
		and not events.any(func(e: Array) -> bool: return e[0] == Protocol.YOU and e[1].has("knowledge")),
		"what is known goes out as its own event when it is learned, not with the bag")
	events.clear()
	s.tick(0.1)
	host.flush(net)
	_check(a.inventory.count("materials:cord") == 1 and events.any(func(e: Array) -> bool: return e[0] == Protocol.MADE and e[1] == ["materials:cord"])
		and events.any(func(e: Array) -> bool: return e[0] == Protocol.YOU and e[1].inventory == a.inventory.to_dict()),
		"the job started by the request is made by the tick, and the flush tells it")


## Only the parts of what is known that changed go to the client, and its copy comes out the server's.
func _test_requests_knowledge() -> void:
	host.flush(net)
	var kept: Dictionary = shop.knowledge.to_dict()
	var theirs := Knowledge.new()
	theirs.take(shop.knowledge.to_dict())
	events.clear()
	shop.knowledge.events.erase("rain")
	shop.knowledge.note("events", "rain", "seen")
	host.flush(net)
	var told := events.filter(func(e: Array) -> bool: return e[0] == Protocol.KNOWLEDGE)
	_check(told.size() == 1 and told[0][1][0].keys() == ["events"], "an event lived through goes alone: %s" % [told])
	_check(theirs.take(told[0][1][0]).is_empty() and theirs.to_dict() == shop.knowledge.to_dict(), "and the rest of the copy stays")
	events.clear()
	shop.knowledge.noted.emit("events", "rain", "seen")
	host.flush(net)
	_check(not events.any(func(e: Array) -> bool: return e[0] == Protocol.KNOWLEDGE), "nothing new, nothing told")
	var known: Array = shop.knowledge.to_dict().known
	for id: String in Items.IDS:
		shop.knowledge.seen[id] = true
	shop.knowledge.learn()
	host.flush(net)
	told = events.filter(func(e: Array) -> bool: return e[0] == Protocol.KNOWLEDGE)
	_check(told.size() == 1 and told[0][1][0].keys() == ["seen", "known"], "things had go with the recipes they open")
	var fresh := theirs.take(told[0][1][0])
	_check(not fresh.is_empty() and fresh.size() == shop.knowledge.to_dict().known.size() - known.size() and theirs.to_dict() == shop.knowledge.to_dict(),
		"and the copy says which recipes are new (%d)" % fresh.size())
	shop.knowledge.from_dict(kept)
	shop.knowledge.noted.emit("events", "rain", "seen")
	host.flush(net)


## What was told without what goes out by the machine's clock whatever happened (PlayerLink.CLOCK_EVERY, TRAILS_EVERY).
func _by_itself(told := events) -> Array:
	return told.filter(func(e: Array) -> bool: return not e[0] in [Protocol.CLOCK, Protocol.TRAIL])


func _test_requests_flush() -> void:
	events.clear()
	host.flush(net)
	_check(_by_itself().is_empty(), "a flush with nothing changed sends nothing")
	a.vitals.stamina -= 1.0
	host.flush(net)
	_check(_by_itself().size() == 1 and _by_itself()[0][0] == Protocol.VITALS and _by_itself()[0][1][2] == a.vitals.stamina,
		"the body's state goes out when it changes, by itself")
	events.clear()
	a.vitals.see_visions(30.4)
	host.flush(net)
	_check(_by_itself().size() == 1 and _by_itself()[0][0] == Protocol.VITALS and _by_itself()[0][1][10] == 31,
		"visions go out in whole seconds left")
	events.clear()
	a.vitals.visions -= 0.2
	host.flush(net)
	_check(_by_itself().is_empty(), "less than a second of visions gone sends nothing")
	a.vitals.visions = 0.0
	host.flush(net)
	events.clear()
	a.vitals.spores_in(7.4)
	host.flush(net)
	_check(_by_itself().size() == 1 and _by_itself()[0][0] == Protocol.VITALS and _by_itself()[0][1][14] == 8,
		"spores in the eyes go out in whole seconds left")
	a.vitals.spores = 0.0
	host.flush(net)


func _test_requests_chest() -> void:
	events.clear()
	cell = Vector3i(10, 2, 10)
	placed.put("tools:chest", cell)
	chest = placed.at(cell).items
	_check(chest != null and placed.at(Vector3i(11, 2, 10)).is_empty(), "a thing placed is found by its north-west cell")
	host.flush(net)
	_check(_by_itself() == [[Protocol.PROP, [placed.record(placed.at(cell))]]] and copy.at(cell).item == "tools:chest"
		and copy.at(cell).items != null and copy.chest_items == copy.at(cell).items and w.blockers.has(cell),
		"the thing placed reaches the client's copy with its cells")
	events.clear()
	a.inventory.add("resources:stone", 2)
	var slot: int = a.inventory.slots.find(["resources:stone", 2])
	_check(net.request(Protocol.BAG_MOVE, [null, slot, cell]).value == 2 and chest.count("resources:stone") == 2
		and events.has([Protocol.CHEST, [cell, chest.to_dict()]]) and copy.at(cell).items.count("resources:stone") == 2
		and a.inventory.count("resources:stone") == 0, "a stack moves from the bag into a chest named by its cell")
	_check(net.request(Protocol.BAG_MOVE, [cell, 0, null]).value == 2 and a.inventory.count("resources:stone") == 2,
		"and back")


func _test_requests_chest_moved() -> void:
	# Moved and turned in the build mode (Placed.move): what it holds goes with it.
	chest.add("resources:stone", 1)
	events.clear()
	var moved_to := Vector3i(11, 2, 11)
	_check(net.request(Protocol.PROP_MOVE, [cell, moved_to, 0]).value == true and placed.at(cell).is_empty()
		and placed.at(moved_to).items.count("resources:stone") == 1, "a chest is moved, partly onto its own cells, with what it holds")
	host.flush(net)
	_check(events.has([Protocol.PROP_GONE, [cell, "tools:chest"]]) and copy.at(cell).is_empty() and copy.at(moved_to).items.count("resources:stone") == 1
		and not w.blockers.has(cell) and w.blockers.has(moved_to + Vector3i(1, 0, 1)), "and the copy has it there, its cells with it")
	_check(net.request(Protocol.PROP_MOVE, [moved_to, cell, 1]).value == true and placed.at(cell).turn == 1
		and placed.at(cell).items.count("resources:stone") == 1, "moved back, turned a quarter")
	_check(net.request(Protocol.PROP_MOVE, [cell, Vector3i(30, 2, 30), 1]).value == false and not placed.at(cell).is_empty(),
		"not out of reach")
	placed.at(cell).items.remove("resources:stone", 1)


func _test_requests_chest_erased() -> void:
	# The eraser's stroke over it takes it into the bag (Requests._take_things_in, 2026-11-30).
	var chests: int = a.inventory.count("tools:chest")
	_check(net.request(Protocol.PLAN, ["plane", cell, cell + Vector3i(1, 0, 1), 1, 1, true, 0]).value == 1
		and placed.at(cell).is_empty() and a.inventory.count("tools:chest") == chests + 1,
		"the eraser takes a thing set down in its box into the bag")
	a.inventory.remove("tools:chest", 1)
	placed.put("tools:chest", cell, {"turn": 1})
	events.clear()
	_check(net.request(Protocol.BAG_MOVE, [null, 0, Vector3i(20, 2, 20)]).value == null, "a chest at an empty cell is nobody's")


func _test_requests_bag_in_bag() -> void:
	# A bag lying in the bag is named by its slot: things go in and out of it there.
	var inv = a.inventory
	_check(net.request(Protocol.BAG_MOVE, ["quiver", 0, null]).value == null, "no quiver worn: none to take out of")
	inv.put_on(["tools:hide_quiver", 1])
	inv.add("tools:arrow", 40)
	_check(net.request(Protocol.BAG_MOVE, ["quiver", 0, null]).value == 30 and inv.quiver.count("tools:arrow") == 10 and inv.count("tools:arrow") == 40,
		"arrows go out of the quiver into the bag")
	var shots: int = inv.slots.find(["tools:arrow", 30])
	_check(net.request(Protocol.BAG_PUT, [null, shots, "quiver", 0]).value == true and inv.quiver.count("tools:arrow") == 40
		and net.request(Protocol.BAG_PUT, [null, inv.slots.find(["resources:stone", 2]), "quiver", 0]).value == false
		and net.request(Protocol.BAG_PUT, [null, 0, "quiver", 9]).value != true, "and back; a stone does not, nor past its slots")
	inv.remove("tools:arrow", 40)
	inv.strip()
	inv.add("tools:wicker_bag", 1)
	var pack: int = inv.slots.find(["tools:wicker_bag", 1])
	var rock: int = inv.slots.find(["resources:stone", 2])
	var kg: float = inv.weight()
	_check(net.request(Protocol.BAG_MOVE, [null, rock, pack]).value == 2 and inv.count("resources:stone") == 0
		and inv.contents(pack) is Dictionary and inv.open(pack).count("resources:stone") == 2
		and is_equal_approx(inv.weight(), kg),
		"a stack goes into a bag lying in the bag, and weighs there: %s" % [inv.slots[pack]])
	_check(net.request(Protocol.BAG_MOVE, [null, pack, pack]).value == 0 and net.request(Protocol.BAG_PUT, [pack, 0, null, pack]).value == false
		and net.request(Protocol.BAG_MOVE, [null, pack, cell]).value == 0 and chest.count("tools:wicker_bag") == 0,
		"a bag does not go into itself, nor a bag with things into a chest")
	_check(net.request(Protocol.BAG_ALL, [pack, null, 0]).value == 2 and inv.count("resources:stone") == 2
		and inv.slots[pack] == ["tools:wicker_bag", 1], "all out of it: the bag is empty again")
	_check(net.request(Protocol.BAG_ALL, [null, pack, 0]).value >= 1 and inv.slots[pack] != null and inv.slots[pack][0] == "tools:wicker_bag"
		and inv.open(pack).count("resources:stone") == 2, "all into it but itself")
	_check(net.request(Protocol.BAG_MOVE, [null, 0, 99]).value == null and net.request(Protocol.SORT, [pack, "kind", 0]).value == true,
		"a slot with no bag in it names none")
	net.request(Protocol.BAG_ALL, [pack, null, 0])
	inv.remove("tools:wicker_bag", 1)


func _test_requests_chests_in_turn() -> void:
	# Several chests near (user 2026-12-07): what the chest chosen has no room for goes on
	# into the others within reach, onto their stacks of it first; «full» only when all are.
	var stone := "resources:stone"
	var size: int = Inventory.Items.stack_size(stone)
	var inv = a.inventory
	var kept: Dictionary = inv.to_dict()
	inv.gear = {}
	inv.slots.fill(null)
	var first = placed.at(cell).items
	var second_cell := Vector3i(7, 2, 10)
	var second = placed.put("tools:chest", second_cell).items
	var far_cell := Vector3i(28, 2, 28)
	var far = placed.put("tools:chest", far_cell).items
	first.add(stone, first.room_for(stone))
	second.add(stone, 3)
	inv.add(stone, 5)
	var slot: int = inv.slots.find([stone, 5])
	_check(net.request(Protocol.BAG_MOVE, [null, slot, cell]).value == 5 and second.slots.has([stone, 8])
		and inv.count(stone) == 0, "a full chest's stack goes onto the same stack of the next chest near")
	second.add("resources:fiber", (second.slots.count(null) - 2) * Inventory.Items.stack_size("resources:fiber"))
	inv.add(stone, size + 3)
	_check(net.request(Protocol.BAG_ALL, [null, cell, 0]).value == size + 3 and second.slots.has([stone, size])
		and second.slots.has([stone, 11]) and far.is_empty() and inv.count(stone) == 0,
		"all into the chest: the stack there is topped up first, then the free slots; a chest out of reach gets nothing: %s" % [second.slots])
	inv.add(stone, 2 * size)
	var left: int = second.room_for(stone)
	_check(net.request(Protocol.BAG_ALL, [null, cell, 0]).value == left and inv.count(stone) == 2 * size - left
		and net.request(Protocol.BAG_ALL, [null, cell, 0]).value == 0, "when every chest near is full nothing goes: the chest is full")
	inv.from_dict(kept)
	first.remove(stone, first.count(stone))
	placed._remove(placed.at(second_cell))
	placed._remove(placed.at(far_cell))


func _test_requests_ordinary_chests() -> void:
	# Only into ordinary chests (Items.is_chest, decision 236): what a player moves into a chest never goes on into
	# a box for travellers, a station that works by itself, a fermenting barrel, a hive or a trap standing near.
	var stone := "resources:stone"
	var size: int = Inventory.Items.stack_size(stone)
	var inv = a.inventory
	var kept: Dictionary = inv.to_dict()
	inv.gear = {}
	inv.slots.fill(null)
	var first = placed.at(cell).items
	var cells := {}
	for id: String in ["tools:travel_box", "tools:drying_rack", "plants:fermenting_barrel", "plants:log_hive", "tools:trap", "tools:snare"]:
		var c := Vector3i(3 + 3 * (cells.size() % 3), 2, 4 + 9 * (cells.size() / 3))
		placed.put(id, c).items.add(stone, 1)
		cells[id] = c
	var near: Array = placed.chests_near(a.position + Vector3(0.0, 0.5, 0.0), 6.5, a)
	_check(cells.values().all(func(c: Vector3i) -> bool: return near.has(placed.at(c).items)) and near.has(first),
		"all of them stand within the hand's reach, beside the chest")
	var untouched := func() -> bool:
		return cells.values().all(func(c: Vector3i) -> bool: return placed.at(c).items.count(stone) == 1)
	inv.add(stone, 5)
	_check(net.request(Protocol.BAG_MOVE, [null, 0, cell]).value == 5 and first.count(stone) == 5 and untouched.call(),
		"a stack goes into the chest chosen, not onto the same stack in a store of another kind near")
	first.add(stone, first.room_for(stone))
	inv.add(stone, size + 1)
	_check(net.request(Protocol.BAG_ALL, [null, cell, 0]).value == 0 and inv.count(stone) == size + 1 and untouched.call(),
		"with the chest full nothing goes into them either: the chest is full")
	var spare := Vector3i(12, 2, 4)
	var cupboard = placed.put("tools:cupboard", spare).items
	_check(net.request(Protocol.BAG_ALL, [null, cell, 0]).value == size + 1 and cupboard.count(stone) == size + 1 and untouched.call(),
		"a cupboard near is an ordinary chest: it takes the rest")
	# A store the player chose himself takes what he puts in, the chests near with the same stack notwithstanding (a bait
	# into a trap, a gift into the box); only what it has no room for goes on into them.
	var fiber := "resources:fiber"
	var box: Vector3i = cells["tools:travel_box"]
	var snare = placed.at(cells["tools:snare"]).items
	cupboard.add(fiber, 1)
	inv.add(fiber, 4)
	_check(net.request(Protocol.BAG_MOVE, [null, 0, box]).value == 4 and placed.at(box).items.count(fiber) == 4 and cupboard.count(fiber) == 1,
		"the box chosen takes a stack, not the cupboard that has the same: %s" % [cupboard.slots])
	inv.add(fiber, 4)
	_check(net.request(Protocol.BAG_ALL, [null, box, 0]).value == 4 and placed.at(box).items.count(fiber) == 8 and cupboard.count(fiber) == 1,
		"and all of the bag")
	inv.add(stone, size)
	_check(net.request(Protocol.BAG_MOVE, [null, 0, cells["tools:snare"]]).value == size and snare.count(stone) == size
		and cupboard.count(stone) == size + 2, "what a snare has no room for goes on into a chest near")
	inv.from_dict(kept)
	first.remove(stone, first.count(stone))
	for c: Vector3i in cells.values() + [spare]:
		placed._remove(placed.at(c))


func _test_requests_spread() -> void:
	# The bag spread over the chests near (decision 236): each stack into the nearest ordinary chest where the same thing
	# lies already, onto its stacks and then into its free slots, the rest into the next that has it; what has no like near
	# to things of its kind, else into the nearest. The slots before the one asked, the tools and the favourites stay.
	var stone := "resources:stone"
	var fiber := "resources:fiber"
	var clay := "resources:clay"
	var berry := "plants:raspberry"
	var size: int = Inventory.Items.stack_size(stone)
	var row: int = Inventory.HOTBAR
	var inv = a.inventory
	var kept: Dictionary = inv.to_dict()
	inv.gear = {}
	inv.slots.fill(null)
	var second_cell := Vector3i(7, 2, 10)
	var box_cell := Vector3i(3, 2, 4)
	var far_cell := Vector3i(28, 2, 28)
	placed.put("tools:chest", second_cell)
	var box = placed.put("tools:travel_box", box_cell).items
	var far = placed.put("tools:chest", far_cell).items
	var near: Array = placed.stores_near(a.position + Vector3(0.0, 0.5, 0.0), 6.5, a, true)
	_check(near.size() == 2, "two ordinary chests stand within the hand's reach: %d" % near.size())
	var one = near[0].items
	var two = near[1].items
	one.add(fiber, 1)
	two.add(stone, 3)
	box.add(berry, 1)
	far.add(berry, 1)
	inv.slots[0] = [stone, 4]
	inv.slots[row] = [stone, 5]
	inv.slots[row + 1] = [clay, 2]
	inv.slots[row + 2] = [berry, 2]
	var r: Variant = net.request(Protocol.BAG_SPREAD, [row, [], false]).value
	_check(r is Array and r[0].get(stone) == 5 and two.count(stone) == 8 and one.count(stone) == 0 and inv.slots[row] == null,
		"a stack goes where the same thing lies, past a nearer chest that has none: %s" % [r])
	_check(r == [{stone: 5, clay: 2, berry: 2}, []] and two.count(clay) == 2 and one.count(berry) == 2,
		"what has no like goes to things of its kind, clay to the stone, and with none of those near into the nearest: %s" % [r])
	_check(inv.slots[0] == [stone, 4] and box.count(berry) == 1 and far.count(berry) == 1,
		"the hotbar row stays, and a store of another kind or a chest out of reach gets nothing, though the same lies there")
	_check(inv.going(row).is_empty() and not inv.going(0).is_empty()
		and net.request(Protocol.BAG_SPREAD, [row, [], false]).value == [{}, []], "nothing is left to spread but the row")
	# Of two chests that have it the nearest takes it, its free slots before the other's stack.
	one.add(stone, 1)
	inv.slots[row] = [stone, size]
	r = net.request(Protocol.BAG_SPREAD, [row, [], false]).value
	_check(r == [{stone: size}, []] and one.count(stone) == size + 1 and two.count(stone) == 8,
		"the nearest chest that has it takes all it has room for: %s" % [one.slots])
	one.add(fiber, one.room_for(fiber))
	inv.slots[row] = [stone, size]
	r = net.request(Protocol.BAG_SPREAD, [row, [], false]).value
	_check(r == [{stone: size}, []] and one.count(stone) == 2 * size and two.count(stone) == 9,
		"what it has no room for goes into the next that has it: %s" % [r])
	two.add(fiber, two.room_for(fiber))
	inv.slots[row] = [stone, size]
	inv.slots[row + 3] = [stone, 2]
	inv.slots[row + 4] = ["materials:planks", 1]
	r = net.request(Protocol.BAG_SPREAD, [row, [], false]).value
	_check(r == [{stone: size - 9}, [stone, "materials:planks"]] and inv.slots[row] == [stone, 9] and inv.slots[row + 3] == [stone, 2],
		"with every chest near full the rest stays and is told: %s" % [r])
	# Tools, favourites and a bag with things in it stay; an empty bag is a thing like any other.
	for c in [one, two]:
		c.slots.fill(null)
	inv.slots.fill(null)
	var axe := "tools:iron_axe"
	var bar := "materials:copper_bar"
	var basket := "tools:wicker_bag"
	for id: String in [axe, bar, basket]:
		one.add(id, 1)
		inv.add(id, 1)
	inv.add(basket, 1)
	var full: int = inv.slots.rfind([basket, 1])
	var inside = inv.open(full)
	inside.add(stone, 1)
	inv.close(full, inside)
	r = net.request(Protocol.BAG_SPREAD, [0, [bar], false]).value
	_check(r == [{basket: 1}, []] and inv.count(axe) == 1 and inv.count(bar) == 1 and one.count(basket) == 2 and inv.contents(full) != null,
		"a tool, a favourite and a bag with things in it stay, an empty bag goes: %s, %s" % [r, inv.slots])
	_check(net.request(Protocol.BAG_SPREAD, [0, [], false]).value == [{bar: 1}, []] and inv.count(axe) == 1 and one.count(bar) == 2,
		"no favourite any more, it goes")
	# With the lock off the tools go too (the user's pick 2026-12-22), a favourite among them only when it is none.
	inv.add("tools:stone_axe", 1)
	one.add("tools:stone_axe", 1)
	_check(net.request(Protocol.BAG_SPREAD, [0, ["tools:stone_axe"], true]).value == [{axe: 1}, []] and inv.count("tools:stone_axe") == 1
		and one.count(axe) == 2 and inv.contents(full) != null, "asked with the tools an axe goes to its like, one of the favourites stays")
	# «Всё в сундук» leaves the favourites too, whatever slot they are in.
	inv.add(stone, 4)
	_check(net.request(Protocol.BAG_ALL, [null, second_cell, 0, ["tools:stone_axe", basket]]).value == 4 and inv.count("tools:stone_axe") == 1
		and inv.count(basket) == 1 and inv.count(stone) == 0, "all into the chest leaves the favourites in the bag: %s" % [inv.slots])
	_check(net.request(Protocol.BAG_ALL, [null, second_cell, 0, []]).value == 1 and inv.count("tools:stone_axe") == 0,
		"with no favourites told it takes them as any other")
	# A store named (the button of its strip in the bag window) gets its like alone, a nearer chest or not; a bag lying in
	# the bag is one too, named by its slot.
	for c in [one, two]:
		c.slots.fill(null)
		c.add(fiber, 1)
	inv.slots.fill(null)
	inv.slots[row] = [fiber, 4]
	inv.slots[row + 1] = [stone, 2]
	_check(net.request(Protocol.BAG_SPREAD, [row, [], false, near[1].cell]).value == [{fiber: 4}, []] and two.count(fiber) == 5 and one.count(fiber) == 1
		and inv.slots[row + 1] == [stone, 2], "into the store named alone goes only what lies there: %s, %s" % [one.slots, two.slots])
	var packed := Inventory.new(4)
	packed.add(fiber, 1)
	inv.slots[0] = Inventory.stack(basket, 1, 0, packed.to_dict())
	inv.slots[row] = [fiber, 2]
	inv.slots[row + 1] = [stone, 2]
	_check(net.request(Protocol.BAG_SPREAD, [row, [], true, 0]).value == [{fiber: 2}, []] and inv.open(0).count(fiber) == 3
		and inv.slots[row] == null and inv.slots[row + 1] == [stone, 2] and one.count(fiber) == 1,
		"and into a bag lying in the bag: %s" % [inv.slots])
	_check(net.request(Protocol.BAG_SPREAD, [row, [], true, far_cell]).value == null and inv.slots[row + 1] == [stone, 2], "one out of reach is none")
	inv.from_dict(kept)
	for c in [one, two]:
		c.slots.fill(null)
	for c: Vector3i in [second_cell, box_cell, far_cell]:
		placed._remove(placed.at(c))


func _test_requests_station() -> void:
	# What is laid into a kiln by any way into a chest turns there into what is made of it (StationLoads): what is made of
	# it may be changed, it is taken back, and one lying in the bag takes nothing in.
	var clay := "resources:clay"
	var stone := "resources:stone"
	var inv = a.inventory
	var kept: Dictionary = inv.to_dict()
	var skills: Dictionary = a.skills.to_dict()
	a.skills.gain("craft", 5000.0)
	a.skills.gain("build", 5000.0)
	inv.gear = {}
	inv.slots.fill(null)
	var cell := Vector3i(7, 2, 10)
	var kiln = placed.put("tools:kiln", cell, {"fuel": 500.0})
	var there = kiln.items
	inv.slots[0] = [clay, 6]
	inv.slots[1] = [clay, 4]
	inv.slots[2] = [stone, 3]
	_check(net.request(Protocol.BAG_MOVE, [null, 0, cell]).value == 6 and there.made_of(0) == ["materials:brick", 6] and inv.slots[0] == null,
		"clay moved into the kiln is work there: %s" % [there.works])
	_check(net.request(Protocol.BAG_PUT, [null, 1, cell, 3]).value == true and there.made_of(3) == ["materials:brick", 4] and inv.slots[1] == null,
		"put into a slot of its own it is one more")
	_check(net.request(Protocol.BAG_MOVE, [null, 2, cell]).value == 0 and net.request(Protocol.BAG_ALL, [null, cell, 0, []]).value == 0
		and net.request(Protocol.BAG_SPREAD, [0, [], false, cell]).value == [{}, []] and inv.slots[2] == [stone, 3] and there.count(stone) == 0,
		"a stone does not go in, by itself, with all of the bag or to its like")
	_check(net.request(Protocol.WORK_TURN, [cell, 3, "materials:roof_tiles"]).value == true and there.made_of(3) == ["materials:roof_tiles", 4]
		and there.made_of(0) == ["materials:brick", 6], "the clay of one slot is made into tiles instead: %s" % [there.works])
	_check(net.request(Protocol.BAG_PUT, [cell, 0, cell, 5]).value == true and there.made_of(5) == ["materials:brick", 6] and there.slots[0] == null,
		"the work goes into another slot of the kiln")
	_check(net.request(Protocol.BAG_DESTROY, [cell, 5]).value == null and there.works.has(5), "and is not thrown away there")
	_check(net.request(Protocol.BAG_MOVE, [cell, 5, null]).value == 6 and inv.count(clay) == 6 and not there.works.has(5),
		"it is taken back as it was laid in")
	inv.slots[4] = Inventory.stack("tools:kiln", 1, 0, there.to_dict())
	inv.slots[0] = [clay, 6]
	_check(net.request(Protocol.BAG_MOVE, [null, 0, 4]).value == 0 and net.request(Protocol.BAG_PUT, [null, 0, 4, 1]).value == false
		and net.request(Protocol.BAG_ALL, [null, 4, 0, []]).value == 0 and net.request(Protocol.BAG_SPREAD, [0, [], false, 4]).value == [{}, []]
		and inv.slots[0] == [clay, 6], "a kiln lying in the bag takes nothing in")
	_check(net.request(Protocol.WORK_TURN, [4, 3, "tools:brick"]).value == null and net.request(Protocol.BAG_MOVE, [4, 3, null]).value == 4
		and inv.count(clay) == 10 and inv.open(4).works.is_empty(), "what is in it only comes out: %s" % [inv.slots])
	# What is ready goes where there is room, not in the place of another thing, which would lie in the kiln raw.
	var brick := "materials:brick"
	there.slots[2] = [brick, 5]
	inv.slots.fill(null)
	inv.slots[2] = [stone, 3]
	_check(net.request(Protocol.BAG_PUT, [cell, 2, null, 2]).value == true and inv.slots[2] == [stone, 3] and inv.count(brick) == 5 and there.slots[2] == null,
		"bricks dragged from the kiln onto stones lie beside them: %s" % [inv.slots])
	there.slots[2] = [brick, 5]
	for i in inv.slots.size():
		inv.slots[i] = [stone, 3]
	_check(net.request(Protocol.BAG_PUT, [cell, 2, null, 2]).value == false and there.slots[2] == [brick, 5] and there.count(stone) == 0,
		"and stay in it with the bag full")
	# The points of one who was away are given once: the save is told they were.
	var text := WorldText.new()
	there.finished = [[a.id, "tools:brick", 2], [99, "tools:brick", 3]]
	there.changed.emit()
	var owed := '[%d,"tools:brick",2]' % a.id
	var before: String = text.texts_of({}, placed).placed
	s._pay_makers(kiln)
	var after: String = text.texts_of({}, placed).placed
	_check(before.contains(owed) and not after.contains(owed) and after.contains('[99,"tools:brick",3]') and there.finished.size() == 1,
		"who has had the points is owed none in the save, one away still is: %s" % [there.finished])
	placed._remove(kiln)
	inv.from_dict(kept)
	a.skills.from_dict(skills)


func _test_requests_reach() -> void:
	# Out of the hand's reach (С6): a chest, a thing on the ground, a bush are as none.
	var far_cell := Vector3i(28, 2, 28)
	var far_chest = placed.put("tools:chest", far_cell).items
	far_chest.add("resources:stone", 1)
	_check(net.request(Protocol.BAG_MOVE, [far_cell, 0, null]).value == null and net.request(Protocol.BAG_ALL, [null, far_cell, 0]).value == null
		and net.request(Protocol.PROP_TAKE, [far_cell]).value == false and far_chest.count("resources:stone") == 1
		and not placed.at(far_cell).is_empty(), "a chest out of the hand's reach is as none: nothing goes in or out, it is not taken")
	placed._remove(placed.at(far_cell))
	# A chest is used from farther than the rest: ten cells and the slack, where a workbench is as none.
	var off := Vector3((WorldActions.STORE_REACH + WorldActions.HAND_REACH) * 0.5 + WorldActions.REACH_SLACK, 0.0, 0.0)
	_check(WorldActions.within_hand(a, a.position + off, true) and not WorldActions.within_hand(a, a.position + off), "a store is in reach where another thing is not")
	var store_cell := Vector3i(((a.position + off) / WorldData.CELL).floor())
	var bench_cell := store_cell + Vector3i(0, 0, 2)
	var store = placed.put("tools:chest", store_cell).items
	placed.put("tools:workbench", bench_cell)
	store.add("resources:stone", 1)
	var had: int = a.inventory.count("resources:stone")
	_check(net.request(Protocol.BAG_MOVE, [store_cell, 0, null]).value == 1 and store.is_empty() and a.inventory.count("resources:stone") == had + 1,
		"a thing is taken out of a chest ten cells off")
	_check(net.request(Protocol.PROP_TAKE, [bench_cell]).value == false and not placed.at(bench_cell).is_empty(), "a workbench there is out of reach")
	a.inventory.remove("resources:stone", 1)
	placed._remove(placed.at(store_cell))
	placed._remove(placed.at(bench_cell))
	w.add_drop("resources:stone", Vector3(14.0, 1.0, 14.0), 0.0, 1)
	var far_key := WorldData.chunk_key(28, 28)
	_check(net.request(Protocol.GATHER, [{"drop": [far_key, w.drops[far_key].size() - 1]}]).value == false
		and w.drops.has(far_key), "a thing on the ground out of reach is not picked up")
	w.drops.erase(far_key)
	_check(net.request(Protocol.GATHER, [{"drop": [Vector2i(0, 0), 99]}]).value == false
		and net.request(Protocol.GATHER, [{"drop": "x"}]).value == false and net.request(Protocol.GATHER, [{"bush": "x"}]).value == false
		and net.request(Protocol.GATHER, [{"web": "x"}]).value == false and net.request(Protocol.GATHER, [{"web": Vector3i(9, 9, 9)}]).value == false
		and net.request(Protocol.GATHER, [{"tree": Vector2i(1, 1)}]).value == false and net.request(Protocol.GATHER, [{"tree": 3}]).value == false,
		"a target of another shape, or a tree that is not there, is refused")


func _test_requests_chat() -> void:
	# The chat: a line is told on to the server, trimmed and cut; no more than a few at once.
	var lines: Array = []
	host.link.requests.chatted.connect(func(t: String) -> void: lines.append(t))
	var said: Array = []
	for i in Requests.CHAT_LINES + 1:
		said.append(net.request(Protocol.CHAT, ["  строка %d  " % i]).value)
	_check(lines.size() == Requests.CHAT_LINES and lines[0] == "строка 0" and said.count(true) == Requests.CHAT_LINES and said.back() == false,
		"lines of chat are told on trimmed, %d at most in a while: %s" % [Requests.CHAT_LINES, said])
	host.link.requests._chat_times.clear()
	_check(net.request(Protocol.CHAT, ["x".repeat(500)]).value == true and lines.back().length() == Requests.CHAT_MAX
		and net.request(Protocol.CHAT, ["   "]).value == false, "a long line is cut, an empty one not said")
	_check(net.request(Protocol.PROP_FIRE, [cell, true]).value == false and net.request(Protocol.PROP_DESTROY, [cell]).value == false,
		"a chest is not lit or destroyed")
	# With the item named, only a thing of that item is taken.
	placed.put("tools:rug_mat", cell)
	_check(net.request(Protocol.PROP_TAKE, [cell, "tools:door"]).value == false and net.request(Protocol.PROP_TAKE, [cell, 3]).value == null
		and placed.things.size() == 2, "a thing that is not there is not taken, whatever stands on its cell")
	_check(net.request(Protocol.PROP_TAKE, [cell, "tools:rug_mat"]).value == true and a.inventory.count("tools:rug_mat") == 1
		and placed.things.size() == 1 and a.inventory.count("tools:chest") == 0, "of two on one cell the one named is taken up")
	a.inventory.remove("tools:rug_mat", 1)
	_check(net.request(Protocol.PROP_TAKE, [cell]).value == true and placed.things.is_empty()
		and a.inventory.count("tools:chest") == 1, "a thing placed is taken up by its cell")
	_check(events.has([Protocol.PROP_GONE, [cell, "tools:chest"]]) and copy.things.is_empty() and copy.chest_items == null
		and not w.blockers.has(cell), "and leaves the copy")


func _test_requests_bed() -> void:
	events.clear()
	bed_cell = Vector3i(a.feet().x + 1, a.feet().y, a.feet().z)
	var bed := placed.put("tools:grass_mat", bed_cell)
	stood = a.position
	a.vitals.energy = Vitals.MAX
	var mats: int = a.inventory.count("tools:grass_mat")
	_check(net.request(Protocol.LIE_IN, [Vector3i(bed_cell.x + 5, bed_cell.y, bed_cell.z)]).value == false,
		"no one lies down in a bed that is not there")
	_check(net.request(Protocol.LIE_IN, [bed_cell]).value == false and a.position == stood and not a.vitals.asleep
		and placed.things.has(bed) and a.inventory.count("tools:grass_mat") == mats,
		"a rested player tapping a mat does not lie down, nor takes it (that is the build mode's)")
	a.vitals.energy = 10.0
	_check(net.request(Protocol.LIE_IN, [bed_cell]).value == true and a.vitals.asleep and a.position == placed.lying_spot(bed)
		and events.any(func(e: Array) -> bool: return e[0] == Protocol.TELEPORT and e[1] == [placed.lying_spot(bed)]),
		"a sleepy player tapping a mat lies down on it asleep, and the client is told where")
	a.vitals.sleep(false)
	a.teleport(stood)
	placed._remove(bed)
	events.clear()


func _test_requests_seats() -> void:
	# A stool (a seat) is sat on at a tap: the body put on it, sitting until it moves. The seats'
	# shapes are their models' (read when the mods are, as the game does; the client's copy
	# blocks the same world here).
	placed.read_footprints()
	copy.read_footprints()
	var stool := placed.put("tools:stool", bed_cell)
	_check(net.request(Protocol.SIT_ON, [Vector3i(bed_cell.x + 5, bed_cell.y, bed_cell.z)]).value == false
		and a.gesture == "", "no one sits on a stool that is not there")
	_check(net.request(Protocol.SIT_ON, [bed_cell]).value == true and a.position == placed.sit_spot(stool, stood)
		and a.gesture == "sit" and placed.things.has(stool),
		"a player tapping a stool sits on it, and leaves it where it stands")
	# A seat is solid as high as its seat (half a cell for the stool): the body sits on its top.
	var block: AABB = placed.world.blockers.get(bed_cell, AABB())
	_check(is_equal_approx(block.end.y, 0.5) and is_equal_approx(a.position.y, (bed_cell.y + 0.5) * WorldData.CELL),
		"a stool is solid as high as its seat, the body sits on its top")
	placed._remove(stool)
	# A bench seats on its place nearest the one sitting; a chair in front of its back.
	var bench := placed.put("tools:wooden_bench", bed_cell)
	var west := placed.sit_spot(bench, (Vector3(bed_cell) + Vector3(-1.0, 0.0, 0.5)) * WorldData.CELL)
	var east := placed.sit_spot(bench, (Vector3(bed_cell) + Vector3(3.0, 0.0, 0.5)) * WorldData.CELL)
	_check(floori(west.x / WorldData.CELL) == bed_cell.x and floori(east.x / WorldData.CELL) == bed_cell.x + 1,
		"a bench is sat on at its place nearest the one sitting")
	placed._remove(bench)
	var chair := placed.put("tools:wooden_chair", bed_cell)
	var seat := placed.sit_spot(chair, stood) / WorldData.CELL - Vector3(bed_cell)
	_check(seat.z > 0.5 and absf(seat.x - 0.5) < 0.01 and is_equal_approx(seat.y, 0.5)
		and is_equal_approx(placed.world.blocker_top(bed_cell.x, bed_cell.y, bed_cell.z), 0.5),
		"a chair turned south is sat on in front of its back, on its seat; its back is not solid")
	placed._remove(chair)
	stool = placed.put("tools:stool", bed_cell)
	_check(Placed.front_of({"turn": 0}) == Vector2i(0, 1) and Placed.front_of({"turn": 1}) == Vector2i(-1, 0)
		and Placed.front_of({"turn": Placed.turn_facing(Vector2i(0, 1))}) == Vector2i(0, -1)
		and Placed.head_of({"turn": 0}) == Vector2i(-1, 0) and Placed.head_of({"turn": 1}) == Vector2i(0, -1)
		and Placed.head_of({"turn": 2}) == Vector2i(1, 0),
		"a seat faces back at the one who set it down, a bed's head turns with it")
	a.gesture = ""
	a.teleport(stood)
	placed._remove(stool)
	var table := placed.put("tools:table", bed_cell)
	_check(net.request(Protocol.SIT_ON, [bed_cell]).value == false and a.gesture == "" and a.position == stood,
		"no one sits on a table")
	placed._remove(table)


## Things that share a north-west cell (one wider than deep stands on the far side of its square in two turns): each is
## named by the first cell it fills (Placed.key_at), so every request and every event is of the one meant.
func _test_requests_one_corner() -> void:
	# A stool (as a mat would) by a double door in the east wall.
	var mat := placed.put("tools:stool", bed_cell)
	var door := placed.put("tools:door_2x2", bed_cell, {"turn": 1})
	_check(mat.key == bed_cell and door.key == bed_cell + Vector3i(1, 0, 0) and door.cell == mat.cell, "a thing by a double door, one corner, two names")
	host.flush(net)
	var seen := func(e: Dictionary) -> Dictionary: return copy.by_key(e.key, e.item)
	_check(seen.call(mat).get("item") == "tools:stool" and seen.call(door).get("item") == "tools:door_2x2", "the copy has both")
	events.clear()
	_check(net.request(Protocol.PROP_OPEN, [door.key]).value == true and door.open, "the door opens")
	host.flush(net)
	_check(events.has([Protocol.PROP_OPENED, [door.key, true]]) and seen.call(door).open and not seen.call(mat).get("open", false), "in the copy too")
	_check(net.request(Protocol.PROP_OPEN, [mat.key]).value == false and net.request(Protocol.PROP_OPEN, [door.key]).value == true and not door.open,
		"and shuts, by its own name alone")
	var window := placed.put("tools:window", bed_cell + Vector3i(0, 2, 0), {"shutters": {"id": "tools:carved_shutters_sun"}})
	host.flush(net)
	events.clear()
	_check(net.request(Protocol.PROP_OPEN, [window.key]).value == true and window.shutters.shut, "a window's shutters are shut by the same request")
	host.flush(net)
	_check(events.has([Protocol.PROP_OPENED, [window.key, false]]) and seen.call(window).shutters.shut, "in the copy too")
	placed._remove(window)
	_check(net.request(Protocol.PROP_TAKE, [mat.key]).value == true and placed.stands(door) and not placed.stands(mat), "the other goes into the bag alone")
	_check(net.request(Protocol.PROP_TAKE, [mat.key]).value == false and placed.stands(door), "asked for once more, the door does not go in its place")
	host.flush(net)
	_check(seen.call(mat).is_empty() and not seen.call(door).is_empty(), "nor does it in the copy")
	a.inventory.remove("tools:stool", 1)
	placed._remove(door)
	# Two benches back to back: one item, one corner.
	var north := placed.put("tools:wooden_bench", bed_cell)
	var south := placed.put("tools:wooden_bench", bed_cell, {"turn": 2})
	host.flush(net)
	_check(copy.cornered(bed_cell).size() == 2 and seen.call(south).get("turn") == 2, "two benches back to back are two in the copy")
	_check(net.request(Protocol.PROP_TAKE, [north.key]).value == true and placed.stands(south) and not placed.stands(north), "the one meant is taken")
	host.flush(net)
	_check(seen.call(north).is_empty() and seen.call(south).get("turn") == 2, "and leaves the copy, the other stays")
	a.inventory.remove("tools:wooden_bench", 1)
	placed._remove(south)
	# A cupboard with a torch at its corner.
	var shelf := placed.put("tools:wide_cupboard", bed_cell, {"turn": 1})
	var light := placed.put_light("tools:torch", bed_cell)
	host.flush(net)
	shelf.items.add("resources:stone", 3)
	host.flush(net)
	_check(seen.call(shelf).items.count("resources:stone") == 3, "what a cupboard holds is told by its name")
	_check(placed.at(bed_cell) == light and net.request(Protocol.BAG_ALL, [shelf.key, null, 0]).value == 3 and shelf.items.count("resources:stone") == 0,
		"it is opened with a light at its corner")
	a.inventory.remove("resources:stone", 3)
	placed._remove(shelf)
	placed.take_away(light)
	host.flush(net)
	events.clear()


func _test_requests_fire() -> void:
	events.clear()
	fire_cell = Vector3i(12, 2, 12)
	var fire := placed.put(Placed.CAMPFIRE, fire_cell)
	placed.put_out(fire)
	host.flush(net)
	var start: float = Items.get_item(Placed.CAMPFIRE).fire.start
	_check(events.has([Protocol.PROP, [{"item": Placed.CAMPFIRE, "cell": [12, 2, 12], "fuel": start, "set_day": fire.set_day,
			"items": fire.items.to_dict()}]])
		and events.has([Protocol.PROP_LIT, [fire_cell, false]]) and not copy.at(fire_cell).lit,
		"a fire put out is told to the copy")
	events.clear()
	a.inventory.add("resources:branch", 1)
	placed.light(a, fire)
	placed.step(Placed.FUEL_TELL)
	host.flush(net)
	_check(events.has([Protocol.PROP_FUEL, [fire_cell, fire.fuel]]) and is_equal_approx(copy.at(fire_cell).fuel, fire.fuel)
		and copy.at(fire_cell).lit, "a fire lit again and burning down is told to the copy with what it has left")
	# A stove whose stone takes the heat in (`fire.keeps_heat`) tells it beside the fuel, burning and cooling.
	var stove := placed.put("tools:soapstone_stove", fire_cell + Vector3i(4, 0, 0), {"lit": true, "fuel": 500.0})
	placed.step(Placed.FUEL_TELL * 2.0)
	host.flush(net)
	var warm: float = stove.warm
	_check(warm > 0.0 and is_equal_approx(copy.at(stove.cell).warm, warm), "the stone of a stove burning is told to the copy: %.0f" % warm)
	placed.put_out(stove)
	placed.step(Placed.FUEL_TELL)
	host.flush(net)
	_check(stove.warm < warm and is_equal_approx(copy.at(stove.cell).warm, stove.warm) and not copy.at(stove.cell).lit
		and is_equal_approx(Placed.stone_warmth(copy.at(stove.cell)), Placed.stone_warmth(stove)), "and as it cools with the fire out")
	placed.fall_apart(stove)
	host.flush(net)
	events.clear()


func _test_requests_door() -> void:
	# A door by the player is opened through the server, and the copy opens it too.
	var door_cell := Vector3i(a.feet().x + 1, a.feet().y, a.feet().z + 1)
	placed.put("tools:door", door_cell, {"turn": 1})
	host.flush(net)
	_check(net.request(Protocol.PROP_OPEN, [door_cell]).value == true and placed.at(door_cell).open,
		"a tap on a door opens it")
	host.flush(net)
	_check(events.has([Protocol.PROP_OPENED, [door_cell, true]]) and copy.at(door_cell).open
		and copy.at(door_cell).turn == 1, "and the copy is told, turned as it stands")
	_check(net.request(Protocol.PROP_OPEN, [fire_cell]).value == false, "a fire is no door")
	_check(net.request(Protocol.PROP_MOVE, [fire_cell, fire_cell + Vector3i(0, 0, 3), 0]).value == false
		and net.request(Protocol.PROP_MOVE, [door_cell, door_cell, 2]).value == false and placed.at(door_cell).turn == 1,
		"a campfire is not moved, nor a door turned a quarter")
	_check(net.request(Protocol.PROP_MOVE, [door_cell, door_cell, 3]).value == true and placed.at(door_cell).turn == 3,
		"a door is turned the other way round where it stands")
	host.flush(net)
	_check(copy.at(door_cell).get("turn") == 3, "and the copy is told")
	events.clear()


func _test_requests_blueprint() -> void:
	# A wall of the blueprint drawn through the server: the ghost is told, and built.
	a.hands = ["materials:planks", ""]
	a.active = 0
	a.inventory.add("materials:planks", 4)
	g0 = Vector3i(a.feet().x - 3, a.feet().y, a.feet().z - 3)
	# A flight of ramps rising east (WorldData.FORM_RAMP, side 1), 1 to 3 levels high.
	var ramp := WorldData.FORM_RAMP | 1 << 2
	_check(net.request(Protocol.PLAN, ["line", g0, g0 + Vector3i(2, 0, 0), 3, 1, false, ramp]).value == 6 and s.plans.cells.size() == 6,
		"a flight of the blueprint is drawn on the server")
	_check(s.plans.forms.size() == 3 and s.plans.forms.values().all(func(f: int) -> bool: return f == ramp),
		"with the form chosen for its blocks")
	host.flush(net)
	_check(events.any(func(e: Array) -> bool: return e[0] == Protocol.PLAN_CELLS and e[1][1] == "materials:planks" \
		and e[1][0].size() == 6 and e[1][2].count(ramp) == 3 and e[1][2].count(0) == 3), "and the ghost is told to the client, forms too")
	_check(net.request(Protocol.PLAN, ["dome", g0, g0, 1, 1, false, 0]).value == null, "a shape of no known kind is refused")
	_check(net.request(Protocol.PLAN, ["line", g0, g0, 1, 1, true, 0, false, false, 3]).value == null
		and net.request(Protocol.PLAN, ["line", g0, g0, 1, 1, true, 0, false, false, "all"]).value == null
		and s.plans.cells.size() == 6, "an eraser touching neither blocks nor things is refused")
	_check(net.request(Protocol.PLAN, ["line", g0, g0 + Vector3i(2, 0, 0), 3, 1, true, 0, false, false, Plans.ONLY_THINGS]).value == 0
		and s.plans.cells.size() == 6, "an eraser keeping to the things leaves the ghost blocks")
	_check(net.request(Protocol.BUILD, []).value is Dictionary, "the build mode's button builds through the server")
	_check(net.request(Protocol.PLAN_CLEAR, []).value >= 2 and s.plans.cells.is_empty(), "and the ghost near is cleared")
	# A copy laid (backlog 2з item 7): its ghost cells told with their forms, one step of undo.
	events.clear()
	var packed := Plans.pack({"blocks": [[Vector3i.ZERO, "materials:planks", 0], [Vector3i(0, 1, 0), "materials:planks",
		ramp]], "things": []})
	_check(net.request(Protocol.PLAN_COPY, [g0, packed[0], packed[1], packed[2], false, false]).value == 2
		and s.plans.form_at(g0 + Vector3i.UP) == ramp, "a copy is laid through the server")
	host.flush(net)
	_check(events.any(func(e: Array) -> bool: return e[0] == Protocol.PLAN_CELLS and e[1][0].size() == 2),
		"and its ghost is told to the client")
	_check(net.request(Protocol.PLAN_UNDO, []).value == 2 and s.plans.cells.is_empty(), "and undone in one step")
	_check(net.request(Protocol.PLAN_COPY, [g0 + Vector3i.DOWN, packed[0], packed[1], packed[2], false, true]).value == 2
		and s.plans.cells.has(g0 + Vector3i.DOWN) and net.request(Protocol.PLAN_UNDO, []).value == 2,
		"one with its floor in the ground is laid a level lower")
	# A double window on the west edge of a copy, set from the west: its north-west cell lies west of the copy.
	var window := Plans.pack({"blocks": [], "things": [["tools:window_2x2", Vector3i(-1, 0, 0), 1, []]]})
	_check(net.request(Protocol.PLAN_COPY, [g0, window[0], window[1], window[2], false, false]).value == 1
		and s.plans.thing_at(g0).get("item") == "tools:window_2x2" and s.plans.thing_at(g0 + Vector3i(0, 1, 1)).get("turn") == 1,
		"a copy whose window fills its west edge is laid through the server")
	host.flush(net)
	_check(net.request(Protocol.PLAN_UNDO, []).value == 1 and s.plans.things.is_empty(), "and undone")
	host.flush(net)
	# A thing set down by the blueprint (the user's picks, 2026-11-26): its ghost is told, turned, taken off.
	a.inventory.add("tools:stool", 1)
	events.clear()
	_check(net.request(Protocol.PLAN_THING, ["tools:stool", g0, 0, false, -1]).value == true and s.plans.things.size() == 1,
		"a ghost thing is set through the server")
	host.flush(net)
	_check(events.any(func(e: Array) -> bool: return e[0] == Protocol.GHOST_THING and e[1][0].get("thing") == "tools:stool"),
		"and told to the client")
	var ghost_cell: Vector3i = s.plans.things[0].cell if not s.plans.things.is_empty() else g0
	_check(net.request(Protocol.PLAN_THING_MOVE, [ghost_cell, ghost_cell, 1, -1]).value == true and s.plans.things[0].turn == 1,
		"turned through the server")
	_check(net.request(Protocol.PLAN_THING_TAKE, [ghost_cell]).value == true and s.plans.things.is_empty(), "and taken off")
	host.flush(net)
	_check(events.any(func(e: Array) -> bool: return e[0] == Protocol.GHOST_THING_GONE and e[1][0] == ghost_cell),
		"which the client is told")


func _test_requests_plan_history() -> void:
	# Undo and redo through the server (PlanHistory), the counts told to the client.
	events.clear()
	_check(net.request(Protocol.PLAN_UNDO, []).value == 1 and s.plans.things.size() == 1, "taking the ghost thing off is undone")
	host.flush(net)
	_check(events.any(func(e: Array) -> bool: return e[0] == Protocol.PLAN_HISTORY and e[1][1] == 1),
		"and the client is told there is one step to redo")
	_check(net.request(Protocol.PLAN_REDO, []).value == 1 and s.plans.things.is_empty(), "and redone")
	_check(net.request(Protocol.PLAN_UNDO, [1]).value == null, "an undo with args is refused")
	_check(net.request(Protocol.FARM, ["dig", g0, g0, false, false]).value == null, "a farming work of no known kind is refused")
	_check(net.request(Protocol.FARM, ["till", g0, g0 + Vector3i(2, 0, 0), false, false]).value is int,
		"the farming mode's marks are drawn through the server")
	_check(net.request(Protocol.FARM_WORK, []).value is Dictionary, "and its button works them through the server")
	_check(net.request(Protocol.FARM_CLEAR, []).value is int, "and they are cleared near")
	a.hands = ["", ""]


func _test_requests_animal() -> void:
	events.clear()
	# An animal comes by the player, moves, and leaves.
	var rabbit = s.wildlife._add("animals:rabbit", at + Vector3(0.2, 0.0, 0.0))
	host.flush(net)
	_check(events.has([Protocol.ANIMAL, [rabbit.id, "animals:rabbit", rabbit.tint, rabbit.pos]])
		and events.any(func(e: Array) -> bool: return e[0] == Protocol.SNAP and e[1].size() == 1 and e[1][0][0] == rabbit.id)
		and wild.animals.size() == 1 and wild.animals[0].pos == rabbit.pos and wild.animals[0].near,
		"an animal born reaches the copy, and where it stands")
	events.clear()
	host.flush(net)
	_check(not events.any(func(e: Array) -> bool: return e[0] == Protocol.SNAP), "one that did not move is not told again")
	# It thinks within 0.5 s, then a hop takes 0.35 s: its first paw prints come within a second.
	for i in 24:
		s.wildlife.update(0.05)
		host.flush(net)
	var snaps: Array = events.filter(func(e: Array) -> bool: return e[0] == Protocol.SNAP)
	_check(rabbit.pos != at + Vector3(0.2, 0.0, 0.0) and not snaps.is_empty() and wild.animals[0].pos == rabbit.pos
		and wild.animals[0].state == rabbit.state and wild.animals[0].fresh,
		"the rabbit runs from the player, and the copy follows it (%d snapshots)" % snaps.size())
	var pushed: Array = events.filter(func(e: Array) -> bool: return e[0] == Protocol.PUSH)
	_check(not pushed.is_empty() and pushed[0][1][0] is Vector3 and pushed[0][1][0] != Vector3.ZERO,
		"the rabbit the player stood on pushed the body, the client is told")
	_check(events.any(func(e: Array) -> bool: return e[0] == Protocol.STEP and e[1][0] == rabbit.id), "its paw prints are told")
	events.clear()
	s.wildlife._remove(rabbit)
	host.flush(net)
	_check(_by_itself() == [[Protocol.ANIMAL_GONE, [rabbit.id]]] and wild.animals.is_empty() and wild.by_id(rabbit.id) == null,
		"an animal gone leaves the copy")
	rabbit = s.wildlife._add("animals:rabbit", at + Vector3(0.2, 0.0, 0.0))
	host.flush(net)
	events.clear()
	s.wildlife._take(rabbit)
	host.flush(net)
	_check(_by_itself() == [[Protocol.ANIMAL_GONE, [rabbit.id, true]]] and wild.animals.is_empty(), "one swallowed whole is told so: %s" % [_by_itself()])


func _test_requests_far_animal() -> void:
	# One far from the player is not told where it goes, until it comes near (WA-062).
	var far_at := at + Vector3((Session.reach_for(a.view_half) + 3) * WorldData.CHUNK * WorldData.CELL, 0.0, 0.0)
	var deer = s.wildlife._add("animals:deer", far_at)
	host.flush(net)
	events.clear()
	deer.pos += Vector3(1.0, 0.0, 0.0)
	s.wildlife.moved.append(deer)
	host.flush(net)
	_check(not events.any(func(e: Array) -> bool: return e[0] == Protocol.SNAP), "an animal far away is not followed")
	s.wildlife.moved.clear()
	deer.pos = at + Vector3(3.0, 0.0, 0.0)
	host.flush(net)
	_check(events.any(func(e: Array) -> bool: return e[0] == Protocol.SNAP and e[1].any(func(x: Array) -> bool: return x[0] == deer.id))
		and wild.by_id(deer.id).pos == deer.pos, "and is told where it is once near, even standing still")
	s.wildlife._remove(deer)
	host.flush(net)


## The way a wild beast near came by is told to one whose hunting skill shows trails, as far back as it does
## (Protocol.TRAIL), and as the beast walks on; nothing to one with no skill, nor of a beast far away.
func _test_requests_trail() -> void:
	var hunting: String = Skills.of_role("hunt").id
	var told := func() -> Array: return events.filter(func(e: Array) -> bool: return e[0] == Protocol.TRAIL)
	var flush := func(ticks: int) -> void:
		for i in ticks:
			s.ways.step()
			host.link._trails_sent = -1.0
			host.flush(net)
	a.skills.points.erase(hunting)
	a.skills._level(hunting)
	events.clear()
	var deer = s.wildlife._add("animals:deer", at + Vector3(1.0, 0.0, 0.0))
	flush.call(30)
	_check(told.call().is_empty() and s.ways._ways.is_empty(), "a trail is not told to one who reads none, nor its way kept")
	s.wildlife.hurt(deer, deer.health - 1, at)
	flush.call(30)
	var limps := events.filter(func(e: Array) -> bool: return e[0] == Protocol.LIMP)
	_check(limps.size() == 1 and limps[0][1] == [deer.id, true] and wild.by_id(deer.id).limps, "one lamed by a blow is told of")
	_check(told.call().size() == 1 and told.call()[0][1][2].size() == 1, "and its way from there on, to one who reads no trails")
	deer.health = AiRules.SPECIES[deer.kind].health
	s.wildlife._see_limp(deer)
	flush.call(2)
	_check(not wild.by_id(deer.id).limps, "mended it is told of too")
	s.wildlife._remove(deer)
	events.clear()
	deer = s.wildlife._add("animals:deer", at + Vector3(1.0, 0.0, 0.0))
	flush.call(2)
	events.clear()
	var skill := Skills.of_role("hunt")
	a.skills.gain("hunt", Skills.need(skill, skill.trail_from) + 1.0)
	_check(a.skills.level(hunting) == skill.trail_from and a.skills.trail_reach() == skill.trail_first, "one of its level is shown trails")
	flush.call(30)
	var mine = wild.by_id(deer.id)
	var way = s.ways.of(deer)
	var shown := floori(a.skills.trail_reach() * WorldData.CELL / BeastWay.STRIDE)
	_check(told.call().size() == 1 and way != null and mine.way.end() == way.end()
		and mine.way.points == way.points.slice(-shown), "a deer's way is told, as far back as the skill shows (%d points)" % shown)
	events.clear()
	flush.call(5)
	_check(told.call().is_empty(), "and not again while it stands")
	s.wildlife.stepped.emit(deer, deer.pos + Vector3(0.0, 0.0, 1.0), Vector2.DOWN, true, 1.0)
	flush.call(1)
	_check(told.call().size() == 1 and told.call()[0][1][2].size() == 1 and mine.way.points[-1] == deer.pos + Vector3(0.0, 0.0, 1.0),
		"its next step is told alone")
	events.clear()
	a.skills.gain("hunt", Skills.need(skill, skill.levels))
	flush.call(1)
	_check(told.call().size() == 1 and mine.way.points.size() > shown, "a higher level is told more of it")
	events.clear()
	deer.pos += Vector3((Session.reach_for(a.view_half) + 3) * WorldData.CHUNK * WorldData.CELL, 0.0, 0.0)
	s.wildlife.stepped.emit(deer, deer.pos, Vector2.RIGHT, true, 1.0)
	flush.call(5)
	_check(told.call().is_empty(), "nothing is told of one far away")
	deer.pos = at + Vector3(1.0, 0.0, 0.0)
	flush.call(1)
	_check(told.call().size() == 1 and mine.way.end() == way.end(), "till it comes near")
	var had: PackedVector3Array = mine.way.points.duplicate()
	var long := had.duplicate()
	while long.size() <= BeastWay.MOST:
		long.append_array(had)
	for bad: Array in [[deer.id, 5], [deer.id, 5, []], [deer.id, -1, had], [-7, 5, had], [deer.id, 5, PackedVector3Array()],
			[deer.id, 5, PackedVector3Array([Vector3(NAN, 0, 0)])], ["x", 5, had], [deer.id, 5.0, had], [deer.id, 5, long]]:
		wild.take_trail(bad)
	_check(mine.way.points == had, "a trail badly told changes nothing")
	s.wildlife._remove(deer)
	host.flush(net)
	_check(s.ways._ways.is_empty() and wild.by_id(deer.id) == null, "gone, it leaves no way")
	a.skills.points.erase(hunting)
	a.skills._level(hunting)
	flush.call(1)


## Whose a tame animal is and how it is kept reaches the client with it and as it changes (Protocol.TAME),
## one far away once it comes near; the client's rules name by it what the action button would do.
func _test_requests_tame() -> void:
	host.link._tames_sent = -1.0
	var hare = s.wildlife.release("animals:rabbit", at + Vector3(0.6, 0.0, 0.0), a.id)
	hare.owner_name = "Host"
	host.flush(net)
	var mine = wild.by_id(hare.id)
	_check(mine != null and mine.owner == a.id and mine.owner_name == "Host" and not mine.waits and mine.food == 7 and mine.water == -1
		and mine.wants == "" and not mine.stroked and mine.broods == -1 and mine.dies == -1, "an owner's animal let out is told as theirs, following, fed")
	var land := OneOwner.new(a.id)
	var asked := RemoteActions.new(w, clock, s.rules)
	asked.wildlife = wild
	asked.land = land
	var who := Who.new()
	who.position = at
	who.facing = Vector2i(1, 0)
	_check(asked.tend_kind(who) == "stroke" and s.actions.tend_kind(a) == asked.tend_kind(who), "the client's rules offer to stroke it, as the server's do")
	events.clear()
	hare.food = 0.0
	s.yard.stroke(hare)
	hare.stay = hare.pos
	s.yard.tell(hare)
	host.link._tames_sent = -1.0
	host.flush(net)
	_check(events.filter(func(e: Array) -> bool: return e[0] == Protocol.TAME).size() == 1 and mine.food == 0 and mine.wants == "food" and mine.stroked and mine.waits,
		"stroked, told to stay, hungry: all of it in one event")
	_check(asked.tend_kind(who) == "follow", "then the button calls it")
	hare.shorn_at = clock.now() - 100.0
	s.yard.tell(hare)
	host.link._tames_sent = -1.0
	host.flush(net)
	who.item = "tools:flint_knife"
	_check(mine.gives == 10 and asked.tend_kind(who) == "shear", "and a knife shears it once its fluff has grown")
	who.item = ""
	land.id = a.id + 1
	_check(asked.tend_kind(who) == "", "another's animal is offered nothing")
	land.copy.take_claims([[1, WorldActions._cell_at(hare.pos), a.id, "Host", [0, 1 << Territory.ACTIONS.find("animals")], 0]])
	land.copy.take_squares([[Territory.square_of(WorldActions._cell_at(hare.pos)), 1]], true)
	mine.stroked = false
	_check(asked.tend_kind(who) == "stroke", "but on its owner's land, where they let others touch the animals")
	# Far away it is told nothing, till it comes near.
	events.clear()
	hare.pos += Vector3((Session.reach_for(a.view_half) + 3) * WorldData.CHUNK * WorldData.CELL, 0.0, 0.0)
	s.yard.feed(hare)
	host.link._tames_sent = -1.0
	host.flush(net)
	_check(not events.any(func(e: Array) -> bool: return e[0] == Protocol.TAME), "one far away is not told")
	hare.pos = at + Vector3(0.6, 0.0, 0.0)
	host.link._tames_sent = -1.0
	host.flush(net)
	_check(mine.food == 7 and mine.wants == "", "and is told how it is once near")
	hare.rough = true
	hare.brood = Vector3i(1, 2, 3)
	hare.brooded = 1.0
	var roost: String = AiRules.SPECIES["animals:rabbit"].roost
	AiRules.SPECIES["animals:rabbit"].roost = "coop"
	s.yard.tell(hare)
	host.link._tames_sent = -1.0
	host.flush(net)
	AiRules.SPECIES["animals:rabbit"].roost = roost
	_check(mine.wants == "roof" and mine.broods == 5, "that it slept in the open, and how far its eggs are")
	wild.take_tame([hare.id, 5, "x", true, [1, 2, 3, 4, 5, 6, 7]])
	wild.take_tame([hare.id, 5, "x", true, [1, 2, "", true, 5, -1]])
	wild.take_tame([hare.id, "5"])
	_check(mine.owner == a.id and mine.food == 7, "an event of another shape changes nothing")
	s.wildlife._remove(hare)
	host.flush(net)
	events.clear()


## A tame animal asked by its card (Protocol.TEND): stroked, told to stay and to follow from afar, taken alive into
## the bag and let out as it was; not one out of reach, a wild one, or another's.
func _test_requests_tend() -> void:
	var hare = s.wildlife.release("animals:rabbit", at + Vector3(0.6, 0.0, 0.0), a.id)
	hare.food = 0.4
	_check(net.request(Protocol.TEND, [hare.id, "stroke"]).value.has("swing") and s.yard.pace_of(hare) > 1.0, "stroked through the server")
	_check(net.request(Protocol.TEND, [hare.id, "stroke"]).value == {}, "once a day")
	var food: String = AiRules.SPECIES["animals:rabbit"].tame_food[0]
	var held: Array = a.hands.duplicate()
	a.inventory.add(food, 1)
	a.hands = [food, ""]
	a.active = 0
	_check(net.request(Protocol.TEND, [hare.id, "hand"]).value.has("swing") and hare.food > 0.4 and a.inventory.count(food) == 0, "fed with what the hand holds")
	a.hands = ["", ""]
	_check(net.request(Protocol.TEND, [hare.id, "hand"]).value == {}, "with nothing in it nothing is given")
	a.hands = held
	hare.food = 0.4
	hare.pos = at + Vector3(6.0, 0.0, 0.0)
	_check(net.request(Protocol.TEND, [hare.id, "stay"]).value.has("swing") and hare.stay == hare.pos, "told to stay from afar")
	_check(net.request(Protocol.TEND, [hare.id, "follow"]).value.has("swing") and not hare.stay.is_finite(), "and called")
	_check(net.request(Protocol.TEND, [hare.id, "take"]).value == {} and not hare.gone, "but not taken up by the hand from there")
	hare.pos = at + Vector3(0.6, 0.0, 0.0)
	hare.owner = a.id + 1
	_check(net.request(Protocol.TEND, [hare.id, "follow"]).value == {} and net.request(Protocol.TEND, [hare.id, "take"]).value == {}
		and net.request(Protocol.TEND, [hare.id, "stroke"]).value == {} and not hare.gone and not hare.stay.is_finite(), "another's does nothing for them")
	hare.owner = -1
	_check(net.request(Protocol.TEND, [hare.id, "take"]).value == {} and not hare.gone, "nor does a wild one")
	hare.owner = a.id
	hare.good = 2.5
	_check(net.request(Protocol.TEND, [hare.id, "eat"]).value == {} and net.request(Protocol.TEND, [999999, "take"]).value == {},
		"asked something unknown or of none there is, nothing is done")
	_check(net.request(Protocol.TEND, [str(hare.id), "take"]).value == null, "nor by a request of another shape")
	_check(net.request(Protocol.TEND, [hare.id, "take"]).value.has("swing") and hare.gone and a.inventory.count("tools:live_rabbit") == 1, "taken alive into the bag")
	var hands: Array = a.hands.duplicate()
	a.hands = ["tools:live_rabbit", ""]
	a.active = 0
	_check(net.request(Protocol.FRONT, [40]).value.has("swing") and a.inventory.count("tools:live_rabbit") == 0, "and let out of it")
	var out = s.wildlife.animals[-1]
	_check(out.owner == a.id and is_equal_approx(out.food, 0.4) and is_equal_approx(out.good, 2.5), "as hungry as it went in, as far as it had grown (%.2f, %.2f)" % [out.food, out.good])
	a.hands = hands
	s.wildlife._remove(out)
	host.flush(net)
	events.clear()


## A tame animal named by its card (Protocol.NAME_ANIMAL): as typed, or, with nothing typed, another of the names given; told
## with the rest of it (TAME).
func _test_requests_name() -> void:
	var hare = s.wildlife.release("animals:rabbit", at + Vector3(0.6, 0.0, 0.0), a.id)
	host.flush(net)
	events.clear()
	_check(net.request(Protocol.NAME_ANIMAL, [hare.id, "  Боцман "]).value == true and hare.name == "Боцман", "named as typed: «%s»" % hare.name)
	host.link._tames_sent = -1.0
	host.flush(net)
	_check(events.any(func(e: Array) -> bool: return e[0] == Protocol.TAME and e[1][0] == hare.id and e[1][4][8][2] == "Боцман"), "the client is told its name")
	_check(net.request(Protocol.NAME_ANIMAL, [hare.id, ""]).value == true and hare.name.begins_with("[animal_name."), "with nothing typed one of those given")
	s.wildlife._remove(hare)
	host.link.requests._sparing_times.clear()
	host.flush(net)
	events.clear()


## A whistle (Protocol.GESTURE) calls the player's own animals through the server, once in the time it takes, and is seen
## and heard by the others as any gesture; another's animals do not heed it.
func _test_requests_whistle() -> void:
	var hare = s.wildlife.release("animals:rabbit", at + Vector3(8.0, 0.0, 0.0), a.id)
	hare.stay = hare.pos
	var theirs = s.wildlife.release("animals:rabbit", at + Vector3(0.6, 0.0, 0.6), a.id + 1)
	theirs.stay = theirs.pos
	_check(net.request(Protocol.GESTURE, ["wave"]).value == true and hare.stay.is_finite(), "a wave calls no one")
	_check(net.request(Protocol.GESTURE, ["whistle"]).value == true and a.gesture == "whistle" and not hare.stay.is_finite()
		and theirs.stay == theirs.pos, "a whistle calls one's own")
	hare.pos = at + Vector3(1.0, 0.0, 0.0)
	_check(net.request(Protocol.GESTURE, ["whistle"]).value == true and not hare.stay.is_finite(), "another within its time does nothing")
	a.whistling_until = 0.0
	_check(net.request(Protocol.GESTURE, ["whistle"]).value == true and hare.stay == hare.pos, "the next leaves it here")
	net.request(Protocol.GESTURE, [""])
	s.wildlife._remove(hare)
	s.wildlife._remove(theirs)
	host.flush(net)
	events.clear()


## A bird call in the hand (Protocol.GESTURE, Gestures.BIRD_CALL) calls a flock on its way through the server, once in the time
## it takes; the others see and hear it as any gesture.
func _test_requests_bird_call() -> void:
	var held: Array = a.hands.duplicate()
	a.hands = ["", ""]
	a.whistling_until = 0.0
	host.link.requests._sparing_times.clear()
	var f = s.wildlife.send_flock(Phenomena.get_record("animals:flight_south"), a, "animals:crane", 4, 0)
	f.at = Vector2(at.x, at.z)
	_check(net.request(Protocol.GESTURE, ["bird_call"]).value == false and a.gesture == "" and not f.called, "none without one in the hand")
	a.inventory.add("animals:bird_call", 1)
	a.hands = ["animals:bird_call", ""]
	a.active = 0
	_check(a.held() == "animals:bird_call" and net.request(Protocol.GESTURE, ["bird_call"]).value == true and a.gesture == "bird_call"
		and a.whistling_until > 0.0, "a bird call in the hand is blown")
	var until: float = a.whistling_until
	_check(net.request(Protocol.GESTURE, ["bird_call"]).value == true and a.whistling_until == until, "another within its time calls no one")
	net.request(Protocol.GESTURE, [""])
	a.whistling_until = 0.0
	for b in f.birds.duplicate():
		s.wildlife._remove(b)
	s.wildlife.flocks.clear()
	a.hands = held
	a.inventory.remove("animals:bird_call", 1)
	host.flush(net)
	events.clear()


## What Land tells RemoteActions: one player's land and animals are theirs.
class OneOwner:
	var id := 0
	var copy := Territory.new()

	func _init(who: int) -> void:
		id = who

	func me() -> int:
		return id

	func mine(by: int) -> bool:
		return by == id


func _test_requests_throw() -> void:
	events.clear()
	events.clear()
	var stone: int = a.inventory.slots.find(["resources:stone", 2])
	net.request(Protocol.THROW, [stone, 2])
	_check(a.inventory.count("resources:stone") == 0 and events.any(func(e: Array) -> bool: return e[0] == Protocol.DROPS and e[1] == [Vector2i(0, 0)])
		and events.any(func(e: Array) -> bool: return e[0] == Protocol.YOU and e[1].held_back == [at]),
		"a thing thrown away lies in the chunk the event names, and the bag holds back from it")


## Whoever runs into a ball kicks it (Balls, a step of the session): the client is told once where it lay and how it goes
## off, rolls it by itself (BallView), and once it lies still is told where.
func _test_requests_ball() -> void:
	var was: Vector3 = a.at
	var lay := Vector3i(12, 2, 27)
	# A ball rolls only over land made whole.
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	placed.put("tools:rubber_ball", lay)
	host.flush(net)
	_check(copy.at(lay).get("item", "") == "tools:rubber_ball", "a ball lies there for the client too")
	events.clear()
	for i in 12:
		a.at = Vector3(9.5 + i * 0.3, 2.0, 27.5) * WorldData.CELL
		s.balls.step(0.05, s.players)
	host.flush(net)
	var kicks: Array = events.filter(func(e: Array) -> bool: return e[0] == Protocol.BALL)
	_check(kicks.size() == 1 and kicks[0][1][0] == lay and kicks[0][1][1] == placed.ball_rest(lay) and kicks[0][1][2].x > 3.0,
		"run into, it rolls off, told once: %s" % str(kicks))
	_check(not events.any(func(e: Array) -> bool: return e[0] in [Protocol.PROP, Protocol.PROP_GONE]) and copy.at(lay).get("item", "") != "",
		"nothing else is told while it rolls")
	a.at = was
	for i in 200:
		s.balls.step(0.05, s.players)
	host.flush(net)
	var now: Array = placed.balls.keys()
	_check(now.size() == 1 and now[0].x > lay.x and copy.at(lay).is_empty() and copy.at(now[0]).get("item", "") == "tools:rubber_ball"
		and events.filter(func(e: Array) -> bool: return e[0] in [Protocol.PROP, Protocol.PROP_GONE]).size() == 2,
		"then that it is gone from there and lies where it stopped: %s" % str(now))
	placed._remove(placed.balls[now[0]])
	host.flush(net)
	for key: Vector2i in w.chunks:
		w.chunks[key].final = false


func _test_requests_respawn() -> void:
	events.clear()
	var back := Vector3(5.0, 2.0, 5.0) * WorldData.CELL
	a.home = back
	a.die()
	_check(a.is_dead(), "the character dies")
	_check(net.request(Protocol.REVIVE, [back]).value == true and not a.is_dead() and a.position == back
		and events.any(func(e: Array) -> bool: return e[0] == Protocol.TELEPORT and e[1] == [back]),
		"and comes back by request at its respawn point, the client told to put the body there")


func _test_requests_nag() -> void:
	events.clear()
	a.nag("test", "Hot!")
	a.nag("test", "Hot!")
	host.flush(net)
	_check(events.filter(func(e: Array) -> bool: return e[0] == Protocol.SAY and e[1] == ["Hot!"]).size() == 1,
		"what the rules say reaches the client once")


func _test_requests_repeat() -> void:
	# Straight to the host, past the connection's count: the same bytes twice.
	a.inventory.add("resources:fiber", 3)
	var msg := Protocol.encode(Protocol.request(Protocol.CRAFT, 1000, ["materials:cord", 1]))
	var first: Array = host.deliver(msg)
	var again := _by_itself(host.deliver(msg).map(Protocol.decode))
	_check(Protocol.decode(first.back()) == [1000, 1] and again == [[1000, 1]] and shop.queue.jobs.size() == 1,
		"a request sent twice is answered the same and done once, with nothing changed to tell")
	var late: Array = host.deliver(Protocol.encode(Protocol.request(Protocol.CRAFT, 50, ["materials:cord", 1])))
	_check(_by_itself(late.map(Protocol.decode)) == [[50, null]]
		and shop.queue.jobs.size() == 1, "a request older than the last answered is refused")
	_check(net.request(Protocol.CRAFT, ["materials:cord", 1]).value == null, "so is the connection's next, behind the count")


## On joining, the things placed go nearest the body first, in pieces of a size a
## frame can always take, a few a flush: a big base never makes a join too big to send
## (2026-12-03 audit NET-101). One taken out of the world before its piece goes is not
## told; one placed meanwhile comes once.
func _test_requests_props_pieces() -> void:
	var put: Array = []
	for y in [3, 5]:
		for z in range(0, 32, 2):
			for x in range(0, 32, 2):
				var e: Dictionary = placed.put("tools:chest", Vector3i(x, y, z))
				if not e.is_empty():
					put.append(e)
	var total: int = placed.things.size() + placed.lights.size()
	_check(total > PlayerLink.PROPS_PIECE * PlayerLink.PROPS_PIECES, "a base with more things than one flush tells: %d" % total)
	host.link.rejoin()
	events.clear()
	host.flush(net)
	var pieces: Array = events.filter(func(e: Array) -> bool: return e[0] == Protocol.PROPS)
	_check(pieces.size() == PlayerLink.PROPS_PIECES and pieces[0][1][1] == true and pieces[1][1][1] == false
		and pieces.all(func(e: Array) -> bool: return e[1][0].size() <= PlayerLink.PROPS_PIECE)
		and copy.things.size() + copy.lights.size() == PlayerLink.PROPS_PIECE * PlayerLink.PROPS_PIECES,
		"the first flush tells %d pieces of at most %d things, the first clearing the copy: %s" % [PlayerLink.PROPS_PIECES,
			PlayerLink.PROPS_PIECE, pieces.map(func(e: Array) -> Array: return [e[1][0].size(), e[1][1]])])
	var home := Vector3i((a.position / WorldData.CELL).floor())
	var near_first: Array = pieces[0][1][0].map(func(d: Dictionary) -> int:
		return maxi(absi(int(d.cell[0]) - home.x), absi(int(d.cell[2]) - home.z)))
	_check(near_first.max() <= PlayerLink.PROPS_RING, "nearest the body first: %s" % [near_first.max()])
	var far: Dictionary = put.back()
	_check(copy.at(far.cell).is_empty(), "the farthest is still to go")
	placed.fall_apart(far)
	var late: Dictionary = placed.put("tools:chest", Vector3i(1, 7, 1))
	events.clear()
	for i in 20:
		host.flush(net)
	_check(copy.at(far.cell).is_empty() and not copy.at(late.cell).is_empty()
		and copy.things.size() + copy.lights.size() == placed.things.size() + placed.lights.size(),
		"the rest follow over the next flushes, without the one taken out and with the one placed meanwhile once: %d of %d"
			% [copy.things.size() + copy.lights.size(), placed.things.size() + placed.lights.size()])
	_check(not events.any(func(e: Array) -> bool: return e[0] == Protocol.PROPS and e[1][1] == true), "no later piece clears the copy")
	for e: Dictionary in put + [late]:
		if placed.things.has(e):
			placed.fall_apart(e)
	host.flush(net)


func _test_requests_leave() -> void:
	host.link.leave()
	_check(s.players.is_empty(), "a player who leaves is out of the session")
	events.clear()
	placed.put("tools:chest", cell)
	s.wildlife._add("animals:rabbit", at)
	host.flush(net)
	_check(not events.any(func(e: Array) -> bool: return e[0] in [Protocol.PROP, Protocol.ANIMAL]),
		"and is told nothing of the world any more")


## Feeds the copies of the things placed, the clock and the animals as Mirror does.
func _feed(kind: String, args: Variant, copy: RemotePlaced, clock: RemoteClock, wild: RemoteWildlife) -> void:
	match kind:
		Protocol.PROPS:
			copy.take_props(args[0], args[1])
		Protocol.PROP:
			copy.take_prop(args[0])
		Protocol.PROP_GONE:
			copy.take_gone(args[0], args[1])
		Protocol.PROP_LIT:
			copy.take_lit(args[0], args[1])
		Protocol.PROP_OPENED:
			copy.take_open(args[0], args[1])
		Protocol.PROP_FUEL:
			copy.take_fuel.callv(args)
		Protocol.CHEST:
			copy.take_chest(args[0], args[1])
		Protocol.CLOCK:
			clock.from_snapshot(args[0])
		Protocol.PHENOMENA:
			clock.calendar.take(args[0])
		Protocol.ANIMAL:
			wild.take_born(args)
		Protocol.ANIMAL_GONE:
			wild.take_gone(args)
		Protocol.SNAP:
			wild.take_snap(args)
		Protocol.STEP:
			wild.take_step(args)
		Protocol.TRAIL:
			wild.take_trail(args)
		Protocol.LIMP:
			wild.take_limp(args)
		Protocol.TAME:
			wild.take_tame(args)
