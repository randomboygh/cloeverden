extends "res://tests/unit/test_case.gd"
## What a client cannot make the server do (stage 7, docs/security/): the hands hold only
## what the bag has, the feet and the body are the server's, claims sent faster go no
## farther, the hands' work is paced, a bag counted from its end does not grow, a craft
## cancelled gives back what it took as it was, a blueprint of huge corners is not made,
## text typed is made safe, free items only when the rules allow them, and the server's door: reserved and taken names, the list's
## names bound to their keys, wrong passwords, and who may give which command, the owner's role handed over among them; nobody comes in as another
## player, or says a word for them, by standing between, by calling a server another's world or by holding a copy of its folder; a mod is
## put on a server only by its owner or an author the owner named, in pieces in order and bounds, not too often, and only
## as an own mod of that name.

const Durak := preload("res://src/shared/game/people/durak_rules.gd")
const Poker := preload("res://src/shared/game/people/poker_rules.gd")
const Landforms := preload("res://src/shared/world/landforms.gd")
const PlaceNames := preload("res://src/shared/game/people/place_names.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const PhotoPrint := preload("res://src/shared/game/people/photo_print.gd")
const ZipLine := preload("res://src/shared/game/placed/zip_line.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")
const Server := preload("res://src/server/server.gd")
const ServerStore := preload("res://src/server/server_store.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")
const OldKeys := preload("res://src/shared/net/old_keys.gd")
const Socket := preload("res://src/client/net/socket.gd")
const ServerPlayer := preload("res://src/server/player.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const TestCommands := preload("res://src/server/test_commands.gd")
const Config := preload("res://src/server/config.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const FightLog := preload("res://src/shared/game/people/fight_log.gd")
const Requests := preload("res://src/server/requests.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const OwnTreasure := preload("res://src/shared/game/placed/own_treasure.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const Presence := preload("res://src/shared/game/player/presence.gd")
const Kites := preload("res://src/shared/game/hands/kites.gd")
const ActionsFight := preload("res://src/shared/game/hands/actions_fight.gd")
const Dashes := preload("res://src/shared/game/player/dashes.gd")
const TypedText := preload("res://src/shared/net/typed_text.gd")
const Teams := preload("res://src/shared/game/people/teams.gd")
const Melody := preload("res://src/shared/game/people/melody.gd")
const Music := preload("res://src/shared/game/people/music.gd")
const ModZip := preload("res://src/shared/content/mod_zip.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const Settings := preload("res://src/client/ui/settings/settings.gd")
const Mirror := preload("res://src/client/net/mirror.gd")
const BodyScript := preload("res://src/shared/game/player/body.gd")
const Lan := preload("res://src/shared/net/lan.gd")
const LanBeacon := preload("res://src/server/lan_beacon.gd")
const ServerFacts := preload("res://src/shared/net/server_facts.gd")
const Motd := preload("res://src/shared/net/motd.gd")
const ServerLink := preload("res://src/client/net/server_link.gd")


func run() -> void:
	_test_text()
	_test_server_args()
	_test_every_request_junk()
	_test_faces()
	_test_land_where_things_stand()
	_test_land_of_new_things()
	_test_eraser_far()
	_test_body()
	_test_shown_hands()
	_test_unpaid_jump()
	_test_air_jumps_told()
	_test_skate_claims()
	_test_ladder_claims()
	_test_grown_block_claims()
	_test_content_limits()
	_test_trunk_claims()
	_test_door_walked_into()
	_test_requests()
	_test_cup()
	_test_trellis()
	_test_hedge()
	_test_tub()
	_test_bags()
	_test_craft_cancel()
	_test_plans()
	_test_door()
	_test_identity()
	_test_share_of_time()
	_test_commands()
	_test_fight_log()
	_test_cheats_setting()
	_test_cheats_told()
	_test_cheats_kept()
	_test_cheats()
	_test_cheats_off()
	_test_prepare()
	_test_mod_put()
	_test_mend()
	_test_dye()
	_test_redye()
	_test_redye_thing()
	_test_silent_sockets()
	_test_revive_where_fell()
	_test_dead_do_nothing()
	_test_dying_fills_no_chest()
	_test_leister()
	_test_flood_bounded()
	_test_lan()
	_test_about()
	_test_motd()
	_test_map_name()


## A leister takes no fish out of its reach, whatever cell the request names, and the next thrust waits for the last (it is
## paced as the hands' other work): the fish is the server's own choice, never the client's.
func _test_leister() -> void:
	var p := _socket_player()
	var s: Session = p[0]
	var a = p[2]
	var req = p[1].link.requests
	for z in range(8, 24):
		for x in range(12, 32):
			s.world.set_cell(x, 1, z, Mat.WATER)
	s.world.sea_level = 0
	var life := Wildlife.new()
	life.world = s.world
	s.actions.wildlife = life
	a.teleport(Vector3(11.5, 2.0, 16.5) * WorldData.CELL)
	a.give("tools:bone_leister", 1)
	a.hands = ["tools:bone_leister", ""]
	# One a little out of its reach, one far off, then one before the feet.
	for x: float in [14.3, 24.5]:
		life._add("animals:roach", Vector3(x, 1.6, 16.5) * WorldData.CELL).vel = Vector2.ZERO
	for cell: Vector3i in [Vector3i(14, 1, 16), Vector3i(24, 1, 16), Vector3i(1 << 30, 1, -(1 << 30)), Vector3i(-2147483648, -2147483648, 2147483647)]:
		var done: Variant = req._rule(Protocol.DIG, [cell, Vector3i.UP])
		_check(done is Dictionary and not done.has("fish") and not done.has("work") and s.actions._thrusts.is_empty(), "no thrust at %s, out of reach: %s" % [cell, done])
	var near = life._add("animals:roach", Vector3(13.2, 1.6, 16.5) * WorldData.CELL)
	near.vel = Vector2.ZERO
	var hit: Variant = req._rule(Protocol.DIG, [Vector3i(13, 1, 16), Vector3i.UP])
	_check(hit is Dictionary and hit.get("fish", 0) == near.id and s.actions._thrusts.size() == 1, "one in reach is thrust at: %s" % [hit])
	_check(Protocol.DIG in req.PACED and Protocol.FRONT in req.PACED, "both ways to thrust take the hands' time")


## A flat world of 32 by 32 cells with a player over the socket (check_moves, paced) and
## their requests.
func _socket_player(high := 8) -> Array:
	var w := WorldData.new(high, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var host := LocalHost.new(s)
	host.join()
	var a = host.player
	# The loop checks the body told and paces the hands as a socket does (LocalHost.join).
	_check(a.check_moves and host.link.requests.paced, "the loop's player is checked as a socket's")
	# A socket's player: the playtest switches only where the server allows (Server).
	host.link.requests.may_cheat = false
	return [s, host, a]


## The sap out of a cup hung on a trunk (Placed.take_sap), by the request that plucks arrows out of a target: only out of
## a cup in reach, only the whole portions run into it, on another's land only by who may gather there.
func _test_cup() -> void:
	var made := _socket_player(40)
	var placed: Placed = made[0].placed
	var rules = made[1].link.requests
	var who = made[2]
	who.teleport(Vector3(8.5, 2.0, 8.5) * WorldData.CELL)
	var cups := []
	for x in [8, 24]:
		Growth.place(made[0].world, x, 2, 11, Trees.index("plants:hevea"))
		cups.append(placed.put("tools:latex_cup", Vector3i(x, 2, 10), {"turn": Placed.SIDES.find(Vector3i(0, 0, 1)), "sap": 1.5}))
	var held := func() -> int: return who.inventory.count("plants:latex")
	_check(rules._rule(Protocol.PROP_PLUCK, [cups[1].cell]) == false and cups[1].sap == 1.5 and held.call() == 0, "no sap out of a cup out of reach")
	placed.territory = _held(77, Vector2i(4, 4), Vector2i(13, 13))
	_check(rules._rule(Protocol.PROP_PLUCK, [cups[0].cell]) == false and held.call() == 0, "nor on the land of another")
	placed.territory = null
	_check(rules._rule(Protocol.PROP_PLUCK, [cups[0].cell]) == true and held.call() == 1 and is_equal_approx(cups[0].sap, 0.5),
		"a whole portion is taken")
	_check(rules._rule(Protocol.PROP_PLUCK, [cups[0].cell]) == false and held.call() == 1, "and only once")


## Grapes off a trellis and a cutting planted at one (Vines.tap), by the same request: only in reach, ripe, once, on another's
## land only by who may gather or build there.
func _test_trellis() -> void:
	var made := _socket_player(40)
	var placed: Placed = made[0].placed
	var rules = made[1].link.requests
	var who = made[2]
	var clock = rules.session.clock
	clock.day = 90
	clock.set_season(2)
	who.teleport(Vector3(8.5, 2.0, 8.5) * WorldData.CELL)
	var at := []
	for x in [7, 10, 24]:
		for dx in 2:
			made[0].world.set_cell(x + dx, 1, 10, Mat.DIRT)
		at.append(placed.put("plants:grape_trellis", Vector3i(x, 2, 10), {"text": "" if x == 10 else "plants:grape|50|-1"}).cell)
	var held := func() -> int: return who.inventory.count("plants:grape")
	_check(rules._rule(Protocol.PROP_PLUCK, [at[2]]) == false and held.call() == 0, "no grapes off a trellis out of reach")
	who.inventory.add("plants:grape_cutting", 2)
	who.take_input(_input(who.position, who.feet(), ["plants:grape_cutting", ""]))
	placed.territory = _held(77, Vector2i(4, 4), Vector2i(13, 13))
	_check(rules._rule(Protocol.PROP_PLUCK, [at[0]]) == false and held.call() == 0 and rules._rule(Protocol.PROP_PLUCK, [at[1]]) == false
		and placed.at(at[1]).text == "" and who.inventory.count("plants:grape_cutting") == 2, "nor on the land of another, and nothing is planted there")
	placed.territory = null
	_check(rules._rule(Protocol.PROP_PLUCK, [at[0]]) == true and held.call() >= 4, "ripe ones are picked")
	var n: int = held.call()
	_check(rules._rule(Protocol.PROP_PLUCK, [at[0]]) == false and held.call() == n, "and only once")
	_check(rules._rule(Protocol.PROP_PLUCK, [at[1]]) == true and rules._rule(Protocol.PROP_PLUCK, [at[1]]) == false
		and who.inventory.count("plants:grape_cutting") == 1, "one cutting is planted at a trellis")


## A hedge trimmed (Hedges.trim, Protocol.HEDGE_TRIM): only with shears in the hand, in reach, by who may build there, to a form and
## a height there are.
func _test_hedge() -> void:
	var made := _socket_player(40)
	var placed: Placed = made[0].placed
	var rules = made[1].link.requests
	var who = made[2]
	rules.session.clock.day = 90
	made[0].world.build_day = 90
	who.teleport(Vector3(8.5, 2.0, 8.5) * WorldData.CELL)
	var at := []
	for x in [9, 10, 24]:
		at.append(placed.put("plants:shrub_hedge", Vector3i(x, 2, 10), {"set_day": 10}).cell)
	var trim := func(cell, form = "wave", high = 1, whole = true) -> Variant: return rules._rule(Protocol.HEDGE_TRIM, [cell, form, high, whole])
	_check(trim.call(at[0]) == false, "no hedge is trimmed with bare hands")
	who.inventory.add("tools:iron_shears", 1)
	who.take_input(_input(who.position, who.feet(), ["tools:iron_shears", ""]))
	_check(trim.call(at[2]) == false and placed.at(at[2]).text == "", "nor out of reach")
	_check(trim.call("x") == null and trim.call(at[0], "res://x") == null and trim.call(at[0], "wave", 3) == null and trim.call(at[0], "wave", -1) == null
		and trim.call(at[0], 5) == null and trim.call(at[0], "wave", 1, 1) == null, "a form and a height there are, and nothing else")
	placed.territory = _held(77, Vector2i(10, 4), Vector2i(13, 13))
	_check(trim.call(at[1]) == false and placed.at(at[1]).text == "", "nor on the land of another")
	_check(trim.call(at[0]) == true and placed.at(at[0]).text == "wave|1|90" and placed.at(at[1]).text == "", "the whole of a hedge ends where another's land begins")
	_check(rules.PACED.has(Protocol.HEDGE_TRIM), "trimming takes the hands' time")


## Fruit off a tree in a tub and a seed planted in one (TubTrees.tap), by the same request: only in reach, ripe, once, on
## another's land only by who may gather or build there; a tub's words sent for set down are never the player's own.
func _test_tub() -> void:
	var made := _socket_player(40)
	var placed: Placed = made[0].placed
	var rules = made[1].link.requests
	var who = made[2]
	var clock = rules.session.clock
	clock.day = 90
	clock.set_season(2)
	who.teleport(Vector3(8.5, 2.0, 8.5) * WorldData.CELL)
	var at := []
	for x in [7, 10, 24]:
		at.append(placed.put("plants:fruit_tub", Vector3i(x, 2, 10), {"text": "" if x == 10 else "plants:pear|50|-1|0"}).cell)
	var held := func() -> int: return who.inventory.count("plants:pear")
	_check(rules._rule(Protocol.PROP_PLUCK, [at[2]]) == false and held.call() == 0, "no pears off a tree out of reach")
	who.inventory.add("plants:pear_seeds", 2)
	placed.territory = _held(77, Vector2i(4, 4), Vector2i(13, 13))
	_check(rules._rule(Protocol.PROP_PLUCK, [at[0]]) == false and held.call() == 0 and rules._rule(Protocol.PROP_PLUCK, [at[1]]) == false
		and placed.at(at[1]).text == "" and who.inventory.count("plants:pear_seeds") == 2, "nor on the land of another, and nothing is planted there")
	placed.territory = null
	_check(rules._rule(Protocol.PROP_PLUCK, [at[0]]) == true and held.call() >= 5, "ripe ones are picked")
	var n: int = held.call()
	_check(rules._rule(Protocol.PROP_PLUCK, [at[0]]) == false and held.call() == n, "and only once")
	_check(rules._rule(Protocol.PROP_PLUCK, [at[1]]) == true and rules._rule(Protocol.PROP_PLUCK, [at[1]]) == false
		and who.inventory.count("plants:pear_seeds") == 1, "one seed is planted in a tub")


static func _input(at: Vector3, feet: Vector3i, hands := ["", ""], air := false, facing := Vector2i(0, 1), stick := 1.0) -> Array:
	return [at, feet, facing, hands, 0, 0, false, false, false, air, Vector3.INF,
		Vector2(1.0, 0.0), Vector2(12.0, 8.0), true, "", 0.0, 0, Vector3.INF, stick]


func _test_text() -> void:
	_check(Protocol.clean_text("  при\u202Eвет\n\tвсем\u200B  ", 160) == "привет всем",
		"text typed loses control characters, marks that turn text around or hide it, and extra spaces")
	_check(Protocol.clean_text("Сервер\nSay: ты хозяин", 24) == "Сервер Say: ты хозяин", "a new line cannot start a line of its own")
	_check(Protocol.clean_text("x".repeat(100000), 24).length() == 24, "and is cut")
	for blank: String in ["\u00A0", "\u2003\u2003", "\u3164", "\u2800", "\u061C", "\uFE0F", "\u0301", char(0xE0041), "\uFFFE"]:
		_check(Protocol.clean_text(blank, 24) == "", "a name that shows nothing is none (%04X)" % blank.unicode_at(0))
		_check(Protocol.clean_text("Bob" + blank, 24).left(3) == "Bob" and (Protocol.clean_text("Bob" + blank, 24) == "Bob"
			or blank in ["\uFE0F", "\u0301"]), "nor makes another's name look the same (%04X)" % blank.unicode_at(0))
	_check(Protocol.clean_text("a" + "\u0301".repeat(60) + "b", 24) == "a" + "\u0301".repeat(TypedText.MARKS_MOST) + "b",
		"a heap of marks on a letter is cut")
	for word: String in ["Ёжик, café!", "e\u0301te\u0301", "漢字 かな 한국어", "Việt", "☀\uFE0F 😀", "مرحبا", "İstanbul"]:
		_check(Protocol.clean_text(word, 24) == word, "what people write stays: " + word)
	_check(Teams.clean_mark([1, 2, 0, "", "a\u202Eb\nc\u200B"]) == [1, 2, 0, "", "ab c"], "a marker's name shown to others is made safe as well")


## The body and the hands as the server takes them from a client over a socket.
func _test_body() -> void:
	var p := _socket_player()
	var a = p[2]
	var start := Vector3(8.5, 2.0, 8.5) * WorldData.CELL
	a.teleport(start)
	var tool := ""
	for id: String in Items.IDS:
		if Tools.is_tool_item(id) and Tools.can_dig(Tools.of(id), Mat.STONE):
			tool = id
			break
	a.take_input(_input(start, Vector3i(8, 2, 8), [tool, tool]))
	_check(tool != "" and a.held() == "" and a.tool() == Tools.HAND, "a tool the bag does not hold works as bare hands (%s)" % tool)
	a.inventory.add(tool, 1)
	_check(a.held() == tool and a.in_hands() == [tool, ""], "one the bag holds is held, in the hand in use only")
	a.take_input(_input(start, Vector3i(30, 5, 30), ["", ""], true, Vector2i(9, -7)))
	_check(a.feet() == Vector3i(8, 2, 8) and a.facing_step() == Vector2i(1, -1) and not a.body.air_jumps,
		"the feet are where the body is, the way it faces is a step, and the playtest's air jumps are not taken")
	# Claims of two cells each, faster than any legs: each would pass the tolerance alone.
	var claim := start
	for i in 40:
		claim += Vector3(2.0, 0.0, 0.0) * WorldData.CELL
		a.take_input(_input(claim, Vector3i(8, 2, 8)))
	_check(a.position.distance_to(start) < 6.0 * WorldData.CELL and a.refused_moves > 0,
		"claims sent faster than the body walks gain little (%.1f cells) and are refused (%d)"
		% [a.position.distance_to(start) / WorldData.CELL, a.refused_moves])
	a.teleport(start)
	var wall := start + Vector3(0.0, -1.0, 0.0) * WorldData.CELL
	a.take_input(_input(wall, Vector3i(8, 1, 8)))
	_check(a.position == start, "a claim inside the ground is not taken")
	# Asleep under a low ceiling (Body._off_bed): what the client said of its walk before it knew does not take it out of bed.
	for z in range(4, 13):
		for x in range(4, 13):
			a.body.world.set_cell(x, 4, z, Mat.STONE)
	a.body.world.blockers[Vector3i(8, 2, 8)] = AABB(Vector3.ZERO, Vector3(1.0, 0.5, 1.0))
	var lain := start + Vector3(0.0, 0.5, 0.0) * WorldData.CELL
	a.teleport(lain)
	a.vitals.asleep = true
	for i in 3:
		OS.delay_msec(20)
		a.take_input(_input(lain + Vector3(1.0, 0.0, 0.0) * WorldData.CELL, Vector3i(9, 2, 8)))
	_check(a.position == lain, "one asleep stays in the bed: %s" % (a.position / WorldData.CELL))
	# Awake, it goes where the client walks, off the bed.
	a.vitals.asleep = false
	for i in 3:
		OS.delay_msec(20)
		a.take_input(_input(start + Vector3(1.5, 0.0, 0.0) * WorldData.CELL, Vector3i(10, 2, 8)))
	_check(is_equal_approx(a.position.y, start.y) and a.position.x > start.x + 0.9 * WorldData.CELL,
		"awake, it gets off the bed: %s" % (a.position / WorldData.CELL))
	a.body.world.blockers.erase(Vector3i(8, 2, 8))
	for z in range(4, 13):
		for x in range(4, 13):
			a.body.world.set_cell(x, 4, z, Mat.AIR)
	# Stalking (Character.quiet): a stick told slow while the body runs is loud.
	for i in 3:
		# The claims a frame apart, as a client sends them.
		OS.delay_msec(30)
		a.take_input(_input(start + Vector3(0.5 * (i + 1), 0.0, 0.0) * WorldData.CELL, Vector3i(8, 2, 8), ["", ""], false, Vector2i(0, 1), 0.2))
	_check(is_equal_approx(a.stick, 0.2) and a.asked_pace() > a.QUIET_PACE,
		"a slow stick told while the body runs is not taken for stalking (%.2f)" % a.asked_pace())
	var bad := _input(start, Vector3i(8, 2, 8))
	bad[18] = NAN
	a.take_input(bad)
	_check(a.stick == 1.0, "a stick that is no number is the full one")


## What others see a player hold is what the bag lets them hold, not what the client
## claims, and no claimed name is longer than an item's id (2026-11-27 audit NET-7).
func _test_shown_hands() -> void:
	var p := _socket_player()
	var s = p[0]
	var a = p[2]
	var start := Vector3(8.5, 2.0, 8.5) * WorldData.CELL
	a.teleport(start)
	var other := PlayerLink.new(s)
	other.who.id = 9
	other.who.player_name = "Зритель"
	other.who.teleport(start + Vector3(WorldData.CELL, 0.0, 0.0))
	var long_name := "x".repeat(5000)
	var input := _input(start, Vector3i(8, 2, 8), ["tools:torch", long_name])
	input[15] = 1.0e9
	a.take_input(input)
	_check(a.hands[1].length() <= ServerPlayer.ID_MOST and a.work[1] <= ServerPlayer.WORK_MOST,
		"a claimed name is cut to an id's length, a work's length to the longest (%d, %.0f)" % [a.hands[1].length(), a.work[1]])
	var seen: Array = []
	for b: PackedByteArray in other.flush():
		var m := Protocol.decode(b)
		if m[0] == Protocol.PEOPLE:
			seen.append_array(m[1].filter(func(e: Array) -> bool: return e[0] == a.id))
	_check(seen.size() == 1 and seen[0][3] == ["", ""], "the others see empty hands, not a torch the bag lacks: %s" % [seen.map(func(e: Array) -> Array: return e[3])])
	other.leave()


## A rise no walk makes is a jump the server counts and charges, said by the client or
## not; a step up a slope is not (2026-11-27 audit NET-18).
func _test_unpaid_jump() -> void:
	var p := _socket_player()
	var w = p[0].world
	var a = p[2]
	var start := Vector3(8.5, 2.0, 8.5) * WorldData.CELL
	w.set_cell(9, 2, 8, Mat.STONE)
	a.teleport(start)
	a.take_input(_input(start, Vector3i(8, 2, 8)))
	_check(not a.body.jumped, "standing is no jump")
	a.take_input(_input(Vector3(9.5, 3.0, 8.5) * WorldData.CELL, Vector3i(9, 3, 8)))
	_check(a.body.jumped and a.position.y > start.y + 0.5 * WorldData.CELL,
		"up a whole cell without saying it jumped is a jump all the same (%s)" % [a.position / WorldData.CELL])


## The playtest's jumps in the air, running, on a screen faster than the INPUTs sent
## (Mirror.tick_input): each jump's frame is told, so the server's body jumps with the
## client's and takes every claim; a jump in the air left untold was refused claim after
## claim until the client was put back (the body thrown back, 2026-12-04).
func _test_air_jumps_told() -> void:
	_check(_air_run(true) == 0, "jumps in the air told at once: no claim refused")
	_check(_air_run(false) > 0, "untold, the server's body falls and the claims are refused")


## Runs east for 1.5 s at 120 frames a second, jumping off the ground and three times in
## the air, sending INPUT as the mirror does (every 16 ms, and a jump's frame at once when
## `told`); returns the claims the server refused.
func _air_run(told: bool) -> int:
	var p := _socket_player()
	var a = p[2]
	a.cheat_air = true
	var start := Vector3(4.5, 2.0, 8.5) * WorldData.CELL
	a.teleport(start)
	var body := BodyScript.new()
	body.world = p[0].world
	body.air_jumps = true
	body.on_ground = true
	body.move_input = Vector2(1.0, 0.0)
	var at := start
	var dt := 1.0 / 120.0
	var last := -1.0
	var refused_at: int = a.refused_moves
	for i in 180:
		at = body.step(at, dt, i in [0, 31, 61, 91])
		var now_ms := roundi(i * dt * 1000.0)
		if not (Mirror.input_due(now_ms, roundi(last * 1000.0), body.jumped and told) or last < 0.0):
			continue
		# The server times claims by the clock: as if the last came the time since before.
		var gap := i * dt - last if last >= 0.0 else dt
		a._claim_at = Time.get_ticks_msec() / 1000.0 - gap
		last = i * dt
		var ins := _input(at, Vector3i((at / WorldData.CELL).floor()), ["", ""], true)
		ins[8] = body.jumped
		ins[13] = body.on_ground
		a.take_input(ins)
	return a.refused_moves - refused_at


## Skating fast on ice (Body.skate, Body._carve) as a client does, sending INPUT every frame: speeding up, carving
## round, jumping in the glide, coasting and braking, the server's body keeps up and takes every claim.
func _test_skate_claims() -> void:
	var w := WorldData.new(8, Vector2i(96, 96))
	w.water_frozen = true
	for z in 96:
		for x in 96:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.WATER)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var host := LocalHost.new(s)
	host.join()
	var a = host.player
	host.link.requests.may_cheat = false
	var start := Vector3(10.5, 2.0, 10.5) * WorldData.CELL
	a.teleport(start)
	a.body.skate = 1.8
	var body := BodyScript.new()
	body.world = w
	body.skate = 1.8
	body.on_ground = true
	var at := start
	var dt := 1.0 / 60.0
	var top := 0.0
	var refused_at: int = a.refused_moves
	for i in 300:
		# East 1.2 s, south (a carve), a jump at 1.5 s, west (a carve), let go, then a push back east to brake.
		body.move_input = Vector2(1, 0) if i < 72 else (Vector2(0, 1) if i < 130 else (Vector2(-1, 0) if i < 200 \
			else (Vector2.ZERO if i < 240 else Vector2(1, 0))))
		at = body.step(at, dt, i == 90)
		top = maxf(top, body.glide.length())
		a._claim_at = Time.get_ticks_msec() / 1000.0 - dt
		a.body.skate = 1.8
		var ins := _input(at, Vector3i((at / WorldData.CELL).floor()), ["", ""], false, Vector2i(0, 1))
		ins[8] = body.jumped
		ins[13] = body.on_ground
		a.take_input(ins)
	_check(top > 12.0 and a.refused_moves == refused_at and a.position.distance_to(at) < 0.5 * WorldData.CELL,
		"a skater's claims at up to %.1f cells a second are all taken (%d refused, %.2f cells off)"
		% [top, a.refused_moves - refused_at, a.position.distance_to(at) / WorldData.CELL])


## Up a ladder through a hatch and down it again (Body._climb) as a client does, walked to off its middle, INPUT sent
## every third frame: the server's body is drawn to the ladder's middle, gets out of the hole and into it with the
## client's and takes every claim.
func _test_ladder_claims() -> void:
	var p := _socket_player()
	var w: WorldData = p[0].world
	var a = p[2]
	for z in range(6, 17):
		for x in range(6, 17):
			if x != 11 or z != 11:
				w.set_cell(x, 4, z, Mat.STONE)
	for y in [2, 3]:
		w.ladders[Vector3i(11, y, 11)] = 0
	var start := Vector3(11.8, 2.0, 13.5) * WorldData.CELL
	a.teleport(start)
	var body := BodyScript.new()
	body.world = w
	body.on_ground = true
	var at := start
	var dt := 1.0 / 60.0
	var top := 0.0
	var parted := 0.0
	var refused_at: int = a.refused_moves
	for i in 168:
		# Up aslant and out onto the floor to the north, a rest there, back over the hole, down it and off at the foot.
		body.move_input = Vector2(-0.2, -0.95) if i < 72 else (Vector2.ZERO if i < 78 else Vector2(0.1, 0.95))
		at = body.step(at, dt, false)
		top = maxf(top, at.y / WorldData.CELL)
		if i % 3 < 2:
			continue
		a._claim_at = Time.get_ticks_msec() / 1000.0 - dt * 3.0
		var ins := _input(at, Vector3i((at / WorldData.CELL).floor()), ["", ""], false, Vector2i(0, 1), body.move_input.length())
		ins[8] = body.jumped
		ins[13] = body.on_ground
		a.take_input(ins)
		parted = maxf(parted, a._sim.distance_to(at) / WorldData.CELL)
	_check(top == 5.0 and at.y == 2.0 * WorldData.CELL and a.refused_moves == refused_at and a.position == at and parted < 1.0,
		"up through a hatch and down again, all claims taken (%d refused, %.2f cells apart at most, up to %.2f, then at %s)"
		% [a.refused_moves - refused_at, parted, top, at / WorldData.CELL])


## The block under a still player made whole by the ones dug beside it takes the client's body up onto it by more than a
## cell at once (Body._up_onto): the server's body gets up with it and takes every claim, else the client was sent back
## into the block.
func _test_grown_block_claims() -> void:
	var w := _steep_shore()
	var host := LocalHost.new(Session.new(w, null, Clock.new(), Rules.new(), Placed.new()))
	host.join()
	var a = host.player
	host.link.requests.may_cheat = false
	w.set_cell(8, 10, 7, Mat.AIR)
	var at := Vector3(8.75, 9.4, 8.4) * WorldData.CELL
	a.teleport(at)
	var body := BodyScript.new()
	body.world = w
	var dt := 1.0 / 60.0
	var low := 0.0
	var refused_at: int = a.refused_moves
	for i in 60:
		if i == 40:
			low = at.y / WorldData.CELL
			w.set_cell(8, 8, 7, Mat.WATER)
		at = body.step(at, dt, false)
		a._claim_at = Time.get_ticks_msec() / 1000.0 - dt
		var ins := _input(at, Vector3i((at / WorldData.CELL).floor()))
		ins[13] = body.on_ground
		a.take_input(ins)
	_check(low < 8.0 and at.y / WorldData.CELL > low + 1.0 and a.refused_moves == refused_at and a.position == at,
		"up onto the block grown under it from %.2f to %.2f, the server's body with it (%d refused)"
		% [low, at.y / WorldData.CELL, a.refused_moves - refused_at])


## Mods a server sends cannot break the cells or the reader: past 255 materials the rest
## are left out and said, not wrapped round into other cells (audit DATA-7); lists nested
## past Yaml.MAX_DEPTH are an error, not a recursion to the end of the stack (DATA-8).
func _test_content_limits() -> void:
	var real: Array = Content._kinds["materials"]
	var many: Array = real.duplicate()
	for i in 300:
		var r: Dictionary = real[-1].duplicate()
		r.id = "test:many_%d" % i
		r.hotbar = 0
		many.append(r)
	Content._kinds["materials"] = many
	Mat.refresh()
	var said := Mat.engine_problems()
	_check(Mat.COUNT == Mat.MOST and Mat.index("test:many_299") < 0 and Mat.AIR == 0
		and Array(said).any(func(p: String) -> bool: return p.contains("left out")),
		"materials past 255 are left out and said: %d, %s" % [Mat.COUNT, said])
	Content._kinds["materials"] = real
	Mat.refresh()
	_check(Mat.engine_problems().is_empty() and Mat.COUNT == real.size(), "the game's own materials are fine")
	var yaml := Yaml.new()
	yaml.parse("a: " + "[".repeat(100000), "deep.yaml")
	_check(yaml.error.contains("nested"),
		"a flow list nested 100 000 deep is an error: %s" % yaml.error.left(80))
	var block := ""
	for i in Yaml.MAX_DEPTH + 5:
		block += " ".repeat(i * 2) + "k%d:\n" % i
	block += " ".repeat((Yaml.MAX_DEPTH + 5) * 2) + "v: 1\n"
	yaml.parse(block, "deep_block.yaml")
	_check(yaml.error.contains("nested"), "and so is a block mapping: %s" % yaml.error.left(80))
	_check(yaml.parse("a: [[1, 2], {b: [3]}]\n", "ok.yaml") == {"a": [[1, 2], {"b": [3]}]} and yaml.error == "",
		"what the content files nest reads as before")


## A trunk holds a body off its bark as it is drawn in 3D (Body._trunk_touched: its rings round its axis, the same
## whichever way the client's camera looks): the server refuses a claim into a trunk's ring, the camera turned or not,
## and takes one out of it (a body grown round, or put in, a ring walks out: Body.blocked from where it was).
func _test_trunk_claims() -> void:
	var species := Trees.index("plants:oak")
	if species < 0 or Trees.SPECIES[species].pictures.is_empty():
		_check(false, "the oak has looks")
		return
	var w := WorldData.new(48, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	var col := Vector2i(15, 15)
	Growth.place(w, col.x, 1, col.y, species, 1.0)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var host := LocalHost.new(s)
	host.join()
	var a = host.player
	a.check_moves = true
	var cell := WorldData.CELL
	var foot := [0]
	var trunk: Array = Body.trunk_of(w.trunk_look(col, foot), col, float(foot[0]))
	var ring: Vector3 = Body.TreeLooks.ring_at(trunk[6], 1.0)
	var reach: float = ring.z + Body.TreeLooks.FEET / Body.TreeLooks.TEXELS_CELL
	var mid := Vector3(ring.x, 1.0, ring.y)
	var ins := _input(mid * cell, Vector3i(col.x, 1, col.y + 4))
	var out := (mid + Vector3(reach + 0.4, 0.0, 0.0)) * cell
	a.teleport(out)
	ins[0] = out
	a.take_input(ins)
	_check(a.position.is_equal_approx(out), "a claim beside a trunk's ring is taken")
	var into := (mid + Vector3(reach - 0.4, 0.0, 0.0)) * cell
	for right: Vector2 in [Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(-1.0, 0.0)]:
		ins[11] = right
		ins[0] = into
		a.take_input(ins)
		_check(a.position.distance_to(into) > 0.5 * cell, "a claim into a trunk's ring is not taken, the camera turned %s" % right)
	# Put in the ring, a claim out of it is taken.
	a.teleport(into)
	var back := into + Vector3(0.3, 0.0, 0.0) * cell
	ins[0] = back
	a.take_input(ins)
	_check(a.position.is_equal_approx(back), "a claim out of a trunk's ring it stood in is taken")



## A door walked into over the socket opens (Placed.walk_open, the user's report 2026-12-07): the
## client tells where its step stopped short (INPUT's `bumped`) once, as it sends INPUT only when
## something changed, and the server's own step of the body told (Player._take_claim) must not
## wipe that point before the session's step asks walk_open.
func _test_door_walked_into() -> void:
	var p := _socket_player()
	var s = p[0]
	var a = p[2]
	var w: WorldData = s.world
	s.placed.read_footprints()
	for x in range(10, 21):
		for y in range(2, 5):
			if x != 15 or y == 4:
				w.set_cell(x, y, 16, Mat.STONE)
	var door: Dictionary = s.placed.put("tools:door", Vector3i(15, 2, 16))
	_check(Placed.is_door(door) and not door.open and w.blockers.has(door.cell), "a shut door stands in the gap")
	var body := Body.new()
	body.world = w
	body.on_ground = true
	body.move_input = Vector2(0.0, -1.0)
	var at := Vector3(15.5, 2.0, 18.5) * WorldData.CELL
	a.teleport(at)
	var last := []
	# In real time, as the server lets a body told go no farther than the time passed.
	for i in 30:
		at = body.step(at, 1.0 / 60.0, false)
		var ins := _input(at, Vector3i(floori(at.x / WorldData.CELL), 2, floori(at.z / WorldData.CELL)), ["", ""], false, Vector2i(0, -1))
		ins[6] = true
		ins[10] = body.bumped
		# As Mirror.send_input: an INPUT only when something in it changed.
		if ins != last:
			last = ins
			OS.delay_msec(4)
			a.take_input(ins)
		s.step_players(1.0 / 60.0)
		if door.open:
			break
	_check(door.open and not w.blockers.has(door.cell), "walking into it over the socket, the body stopped short at it opens it")
	for i in 90:
		at = body.step(at, 1.0 / 60.0, false)
		var ins := _input(at, Vector3i(floori(at.x / WorldData.CELL), 2, floori(at.z / WorldData.CELL)), ["", ""], false, Vector2i(0, -1))
		ins[6] = true
		ins[10] = body.bumped
		OS.delay_msec(17)
		a.take_input(ins)
		s.step_players(1.0 / 60.0)
	_check(at.z / WorldData.CELL < 15.0 and a.position.distance_to(at) < 0.1 * WorldData.CELL,
		"and the body walks on through, the server taking each step: %s, %s" % [at / WorldData.CELL, a.position / WorldData.CELL])

## What the parts of _test_requests() share, set as they run.
var p: Array
var host
var a
var req
var sign: Dictionary
var far_sign: Dictionary
var far_ghost: Vector3i


## The hands' work is paced: requests sent at once do as much as the time allows.
func _test_requests() -> void:
	_test_requests_paced()
	_test_requests_far_plan()
	_test_requests_spread()
	_test_requests_outfits()
	_test_requests_station()
	_test_requests_pot()
	_test_requests_free_items()
	_test_requests_far_raft()
	_test_requests_signs()
	_test_requests_table()
	_test_requests_far_door()
	_test_requests_far_ghost()
	_test_requests_ghost_things()
	_test_requests_undo()
	_test_requests_far_water()
	_test_requests_gesture()
	_test_requests_pickup_skip()
	_test_requests_presence()
	_test_requests_kite()
	_test_requests_sky_lantern()
	_test_requests_rope()
	_test_requests_draw()
	_test_requests_guard()
	_test_requests_dash()
	_test_requests_bell()
	_test_requests_album()
	_test_requests_music()
	_test_requests_crew()
	_test_requests_tend()
	_test_requests_name_animal()
	_test_requests_trade()
	_test_requests_duel()
	_test_requests_names()
	_test_requests_carry()
	_test_requests_zip()
	_test_requests_home_chores()
	_test_requests_errands()
	_test_requests_thank()
	_test_requests_board()
	_test_requests_cards()
	_test_requests_music_box()
	_test_requests_ride()
	_test_requests_sparing()
	_test_requests_debug()
	_test_requests_refuel()
	_test_requests_sharpen()
	_test_requests_light_at()
	_test_requests_open()
	_test_requests_sea_cast()
	_test_requests_bury()
	# The parts' state let go, as a local would be (lambdas on signals hold this file).
	host = null
	a = null
	req = null


func _test_requests_paced() -> void:
	p = _socket_player()
	host = p[1]
	a = p[2]
	a.teleport(Vector3(8.5, 2.0, 8.5) * WorldData.CELL)
	a.take_input(_input(a.position, Vector3i(8, 2, 8)))
	req = host.link.requests
	var done := 0
	for i in 40:
		var r: Array = req.handle(Protocol.request(Protocol.FRONT, i + 1, [99]))
		if r[1] is Dictionary and not r[1].is_empty():
			done += 1
	_check(done >= 1 and done < 15, "forty swings asked at once: only those the time allows are done (%d)" % done)


func _test_requests_far_plan() -> void:
	var r2: Array = req.handle(Protocol.request(Protocol.PLAN, 100, ["plane", Vector3i(-1000000000, 2, -1000000000), Vector3i(1000000000, 2, 1000000000), 1, 1, false, 0]))
	_check(r2[1] == 0, "a blueprint of corners far apart is refused at once, not made")
	var r3: Array = req.handle(Protocol.request(Protocol.SORT, 101, [null, "kind", -16]))
	_check(r3[1] == true, "a sort from a slot counted from the end is done as from the first")
	var junk := []
	for i in 10000:
		junk.append(i if i % 2 == 0 else "x%d" % i)
	_check(req.handle(Protocol.request(Protocol.SORT, 102, [null, "kind", 0, junk]))[1] == true,
		"a sort's favourites are cut to a few ids, whatever else the list holds")
	_check(req.handle(Protocol.request(Protocol.SORT, 103, [null, "kind", 0, "fish"]))[1] == null,
		"a sort whose favourites are no list is refused")
	var r4: Array = req.handle(Protocol.request(Protocol.PLAN, 104, ["plane", Vector3i(-1000000000, 2, -1000000000), Vector3i(1000000000, 2, 1000000000), 1, 1, true, 0]))
	_check(r4[1] == 0, "and so is taking the ghost off such a box")
	# A roof is counted from its corners before its cells are made (Plans.too_big, backlog 2з item 6).
	var r5: Array = req.handle(Protocol.request(Protocol.PLAN, 107, ["roof", Vector3i(-1000000000, 2, -1000000000), Vector3i(1000000000, 2, 1000000000), 1, 1, false, 63]))
	_check(r5[1] == 0, "and so is a roof over corners far apart, of any form")
	_check(req.handle(Protocol.request(Protocol.PLAN, 105, ["line", Vector3i.ZERO, Vector3i.ZERO, 1, 1, 1, 0]))[1] == null,
		"a blueprint whose «erase» is no bool is refused")
	_check(req.handle(Protocol.request(Protocol.PLAN, 106, ["line", Vector3i.ZERO, Vector3i.ZERO, 1, 1, false, 99]))[1] == null,
		"and one of a form out of bounds")
	# A copy laid (Protocol.PLAN_COPY, backlog 2з item 7): every part checked before anything is laid.
	var items := PackedStringArray(["materials:planks"])
	var one := PackedInt32Array([0, 0, 0, 0, 0])
	_check(req._rule(Protocol.PLAN_COPY, [Vector3i(-1000000000, 2, -1000000000), items, one, [],
		false, false]) == 0, "a copy laid far away lays nothing")
	_check(req._rule(Protocol.PLAN_COPY, [Vector3i.ZERO, items, [0, 0, 0, 0, 0], [], false,
		false]) == null, "a copy whose blocks are no packed numbers is refused")
	_check(req._rule(Protocol.PLAN_COPY, [Vector3i.ZERO, items, PackedInt32Array([0, 0, 0, 5, 0]),
		[], false, false]) == null, "and one naming an item it does not list")
	_check(req._rule(Protocol.PLAN_COPY, [Vector3i.ZERO, PackedStringArray(["no:such"]), one, [],
		false, false]) == null, "and one of an unknown item")
	var many := PackedInt32Array()
	for i in Plans.COPY_BLOCKS + 1:
		many.append_array([i % Plans.COPY_SIDE, 0, i / Plans.COPY_SIDE, 0, 0])
	_check(req._rule(Protocol.PLAN_COPY, [Vector3i.ZERO, items, many, [], false, false]) == null,
		"and one of more blocks than a copy holds")
	_check(req._rule(Protocol.PLAN_COPY, [Vector3i.ZERO, items, one,
		[["tools:chest", Vector3i(0, 0, 0), 7]], false, false]) == null, "and one with a thing turned out of bounds")
	# A thing whose cells begin outside the copy, however far (its north-west cell alone may: plans_test, _test_copy_reads_back).
	for off: Vector3i in [Vector3i(-1, 0, 0), Vector3i(0, -1, 0), Vector3i(0, 0, Plans.COPY_SIDE), Vector3i(0, Plans.COPY_HIGH, 0),
			Vector3i(2147483647, 0, 2147483647), Vector3i(-2147483648, 0, -2147483648)]:
		_check(req._rule(Protocol.PLAN_COPY, [Vector3i.ZERO, items, one, [["tools:chest", off, 1]], false, false]) == null,
			"and one with a thing outside it: %s" % off)
	# A ready blueprint laid (Protocol.PLAN_BLUEPRINT, decision 231): the server builds it from its own record by id.
	var near := Vector3i((a.position / WorldData.CELL).floor()) + Vector3i(3, 0, 3)
	_check(req._rule(Protocol.PLAN_BLUEPRINT, [near, "core:hut", 4, false, 1, {}, false, false]) == null,
		"a ready blueprint turned out of bounds is refused")
	_check(req._rule(Protocol.PLAN_BLUEPRINT, [near, "core:footbridge", 0, false, 99, {}, false, false]) == null,
		"and one stretched past its most")
	_check(req._rule(Protocol.PLAN_BLUEPRINT, [near, "core:hut", 0, false, 1, {}, 1, false]) == null,
		"and one whose furniture flag is no bool")
	var swaps := {}
	for i in 9:
		swaps["part%d" % i] = "materials:planks"
	_check(req._rule(Protocol.PLAN_BLUEPRINT, [near, "core:cabin", 0, false, 1, swaps, false, false]) == null,
		"and one with more swaps than a blueprint has parts")
	_check(req._rule(Protocol.PLAN_BLUEPRINT, [near, "no_such", 0, false, 1, {}, false, false]) == 0,
		"an unknown blueprint lays nothing")
	_check(req._rule(Protocol.PLAN_BLUEPRINT, [near, "core:hut", 0, false, 1, {"wall": "tools:chest"}, false, false]) == 0,
		"nor one with a part swapped for what its list does not hold")
	_check(req._rule(Protocol.PLAN_BLUEPRINT, [near, "core:keep", 0, false, 1, {}, false, false]) == 0,
		"nor one the player has not opened (the building skill under its level)")
	_check(req._rule(Protocol.PLAN_BLUEPRINT, [Vector3i(-1000000000, 2, -1000000000), "core:hut", 0, false, 1, {}, false,
		false]) == 0, "nor one far away")


func _test_requests_outfits() -> void:
	# Outfits (OUTFIT_*): a number of one's own, a clean name and a known picture; clothes come only out of the bag and the
	# chests the player may open within reach.
	var inv = a.inventory
	var kept: Dictionary = inv.to_dict()
	inv.slots.fill(null)
	inv.strip()
	inv.put_on(["tools:fur_hat", 1])
	var refused := true
	for args: Array in [[], ["0"], [0.0], [null], [0, 1]]:
		refused = refused and req._rule(Protocol.OUTFIT_WEAR, args) == null and req._rule(Protocol.OUTFIT_FORGET, args) == null
	for args: Array in [[], [0], [0, "x", "snow"], [0, 5, "snow", true], [0, "x", null, true], [0, "x", "snow", 1], [0, "x", "snow", {}]]:
		refused = refused and req._rule(Protocol.OUTFIT_SAVE, args) == null
	_check(refused and a.outfits.is_empty(), "requests of an outfit whose parts are of other types are refused")
	for i: int in [-1, 0, 5, 1 << 62, -(1 << 62)]:
		refused = refused and req._rule(Protocol.OUTFIT_WEAR, [i]) == false and req._rule(Protocol.OUTFIT_FORGET, [i]) == false
	for args: Array in [[1, "x", "snow", true], [-1, "x", "snow", true], [0, "x", "no_such", true], [0, "x", "snow", false]]:
		refused = refused and req._rule(Protocol.OUTFIT_SAVE, args) == false
	_check(refused and a.outfits.is_empty(), "nor is there one with another number, a picture unknown or a new one of nothing worn")
	_check(req._rule(Protocol.OUTFIT_SAVE, [0, "a\n\u202eb" + "x".repeat(5000), "snow", true]) == true and a.outfits[0].name == "a b" + "x".repeat(13),
		"its name is cleaned and cut: %s" % [a.outfits[0].name])
	for i in 9:
		req._rule(Protocol.OUTFIT_SAVE, [a.outfits.size(), "", "sun", true])
	_check(a.outfits.size() == 6, "no more than six are kept: %d" % a.outfits.size())
	# The hat lies in a chest: out of reach, then on another's land, then near.
	inv.strip()
	var far: Dictionary = p[0].placed.put("tools:chest", Vector3i(60, 2, 60))
	far.items.add("tools:fur_hat", 1)
	_check(req._rule(Protocol.OUTFIT_WEAR, [0]) == ["tools:fur_hat"] and inv.gear.is_empty() and far.items.count("tools:fur_hat") == 1,
		"nothing comes out of a chest out of reach")
	p[0].placed._remove(far)
	var near: Dictionary = p[0].placed.put("tools:chest", Vector3i(10, 2, 10))
	near.items.add("tools:fur_hat", 1)
	var lets = p[0].placed.territory
	p[0].placed.territory = _held(77, Vector2i(4, 4), Vector2i(13, 13))
	_check(req._rule(Protocol.OUTFIT_WEAR, [0]) == ["tools:fur_hat"] and near.items.count("tools:fur_hat") == 1, "nor out of one the land keeps shut")
	p[0].placed.territory = lets
	_check(req._rule(Protocol.OUTFIT_WEAR, [0]) == [] and inv.gear == {"head": "tools:fur_hat"} and near.items.is_empty(), "but out of an open one near")
	while not a.outfits.is_empty():
		req._rule(Protocol.OUTFIT_FORGET, [0])
	p[0].placed._remove(near)
	inv.from_dict(kept)


func _test_requests_spread() -> void:
	# The bag spread over the chests near (Protocol.BAG_SPREAD, decision 236): its favourites are a list anyone may send.
	var stone := "resources:stone"
	var chest = p[0].placed.put("tools:chest", Vector3i(10, 2, 10)).items
	chest.add(stone, 1)
	var kept: Dictionary = a.inventory.to_dict()
	a.inventory.slots.fill(null)
	a.inventory.slots[0] = [stone, 5]
	var refused := true
	for args: Array in [[], [0], [0, []], ["0", [], false], [0.0, [], false], [0, "resources:stone", false], [0, {}, false],
			[0, null, false], [0, [], 1], [0, [], null], [0, [], false, 1]]:
		refused = refused and req._rule(Protocol.BAG_SPREAD, args) == null
	for args: Array in [[null, Vector3i(10, 2, 10), 0, "resources:stone"], [null, Vector3i(10, 2, 10), 0, {}],
			[null, Vector3i(10, 2, 10), 0, null], [null, Vector3i(10, 2, 10), 0, [], 1]]:
		refused = refused and req._rule(Protocol.BAG_ALL, args) == null
	_check(refused and chest.count(stone) == 1, "a spread of the bag whose parts are not a slot, a list and a bool is refused, and so is "
		+ "«all into the chest» with favourites that are no list")
	for store: Variant in [null, 1.5, true, {}, [], "resources:stone", "-1", 99, -1, Vector3i(90, 2, 90), Vector3i(10, 3, 10), Vector3(10, 2, 10)]:
		refused = refused and req._rule(Protocol.BAG_SPREAD, [0, [], false, store]) == null
	_check(refused and a.inventory.count(stone) == 5 and chest.count(stone) == 1, "and so is one into a store there is none of, or out of reach")
	_check(req._rule(Protocol.BAG_SPREAD, [1 << 62, [], true]) == [{}, []] and a.inventory.count(stone) == 5,
		"from a slot past the bag's last it puts nothing away")
	var junk := []
	for i in 10000:
		junk.append([i, null, {"x": i}, "x%d" % i][i % 4])
	junk.append(stone)
	_check(req._rule(Protocol.BAG_SPREAD, [-(1 << 62), junk, false]) == [{stone: 5}, []] and chest.count(stone) == 6 and a.inventory.count(stone) == 0,
		"its favourites are cut to a few ids, and a slot counted from the end is the first: each stack goes once")
	a.inventory.slots[0] = [stone, 5]
	_check(req._rule(Protocol.BAG_ALL, [null, Vector3i(10, 2, 10), -(1 << 62), junk]) == 5 and chest.count(stone) == 11,
		"and so are those of «all into the chest»")
	a.inventory.from_dict(kept)
	p[0].placed._remove(p[0].placed.at(Vector3i(10, 2, 10)))


func _test_requests_station() -> void:
	# Another thing made of what lies in a station (Protocol.WORK_TURN): a cell, a slot and a recipe anyone may send.
	var clay := "resources:clay"
	var cell := Vector3i(10, 2, 10)
	var placed = p[0].placed
	var kiln: Dictionary = placed.put("tools:kiln", cell, {"fuel": 500.0})
	var far: Dictionary = placed.put("tools:kiln", Vector3i(60, 2, 60), {"fuel": 500.0})
	var kept: Dictionary = a.inventory.to_dict()
	var skills: Dictionary = a.skills.to_dict()
	a.inventory.slots.fill(null)
	a.inventory.slots[0] = [clay, 5]
	_check(req._rule(Protocol.BAG_MOVE, [null, 0, cell]) == 0 and a.inventory.count(clay) == 5 and kiln.items.is_empty(),
		"clay is not laid in to be fired by one whose skill does not open it")
	a.skills.gain("craft", 5000.0)
	_check(req._rule(Protocol.BAG_MOVE, [null, 0, cell]) == 5 and kiln.items.made_of(0) == ["materials:brick", 5], "with the skill it is")
	far.items.lay_work(0, [clay, 5], kiln.items.works[0].duplicate(true))
	var was := str(kiln.items.to_dict()) + str(far.items.to_dict())
	var refused := true
	for args: Array in [[], [cell], [cell, 0], [cell, 0, 1], [cell, 0, null], [cell, 0.0, "tools:brick"], [cell, "0", "tools:brick"],
			[Vector3(cell), 0, "tools:brick"], [null, 0, "tools:brick"], [0, 0, "tools:brick"], ["0", 0, "tools:brick"], [cell, 0, "tools:brick", 1],
			[cell, 0, "x"], [cell, 0, ""], [cell, -1, "tools:brick"], [cell, 1 << 62, "tools:brick"], [Vector3i(60, 2, 60), 0, "tools:pot"],
			[Vector3i(1 << 30, 0, 0), 0, "tools:pot"]]:
		refused = refused and req._rule(Protocol.WORK_TURN, args) == null
	_check(refused, "a turn that names no slot of a station within reach or no recipe is refused")
	for args: Array in [[cell, 1, "tools:brick"], [cell, 0, "tools:brick"], [cell, 0, "tools:charcoal"], [cell, 0, "tools:copper_bar"],
			[cell, 0, "tools:stone_axe"], [cell, 0, "materials:roof_tiles"]]:
		refused = refused and req._rule(Protocol.WORK_TURN, args) == false
	_check(refused and str(kiln.items.to_dict()) + str(far.items.to_dict()) == was,
		"and nothing is made of clay that is not made of it there, or that the player's skill does not open")
	a.inventory.from_dict(kept)
	a.skills.from_dict(skills)
	for e: Dictionary in [kiln, far]:
		placed._remove(e)


## A pot of whatever there is (Protocol.POT_COOK): a cell and ids anyone may send.
func _test_requests_pot() -> void:
	var meat := "animals:raw_meat"
	var cell := Vector3i(10, 2, 10)
	var placed = p[0].placed
	var fire: Dictionary = placed.put("core:campfire", cell, {"fuel": 500.0})
	var far: Dictionary = placed.put("core:campfire", Vector3i(60, 2, 60), {"fuel": 500.0})
	var kept: Dictionary = a.inventory.to_dict()
	var skills: Dictionary = a.skills.to_dict()
	a.inventory.slots.fill(null)
	for of: Array in [["tools:pot", 1], ["tools:waterskin_full", 2], [meat, 5], ["resources:stone", 5]]:
		a.inventory.add(of[0], of[1])
	var was := str(a.inventory.to_dict())
	var refused := true
	for args: Array in [[], [cell], [cell, meat], [cell, []], [cell, [meat, meat, meat, meat, meat]], [cell, [1]], [cell, [null]], [cell, [[meat]]],
			[cell, ["resources:stone"]], [cell, [meat, "x"]], [cell, ["tools:pot_roast#" + meat]], [cell, [meat], 1], [Vector3(cell), [meat]],
			[null, [meat]], [0, [meat]], [Vector3i(60, 2, 60), [meat]], [Vector3i(1 << 30, 0, 0), [meat]]]:
		refused = refused and req._rule(Protocol.POT_COOK, args) == null
	_check(refused, "a pot of no products, of too many or over no fire within reach is refused")
	_check(req._rule(Protocol.POT_COOK, [cell, [meat]]) == false, "so is one the player's skill does not open")
	a.skills.points["core:cooking"] = 1.0e6
	_check(req._rule(Protocol.POT_COOK, [cell, [meat, "plants:potato"]]) == false and str(a.inventory.to_dict()) == was
		and fire.items.is_empty() and far.items.is_empty(), "and one of things the player has not; nothing is taken")
	_check(req._rule(Protocol.POT_COOK, [cell, [meat]]) == true and a.inventory.count(meat) == 4 and fire.items.works.size() == 1, "a fair one is cooked")
	a.inventory.from_dict(kept)
	a.skills.from_dict(skills)
	for e: Dictionary in [fire, far]:
		placed._remove(e)


func _test_requests_free_items() -> void:
	var free := ["tools:torch"]
	_check(req.handle(Protocol.request(Protocol.CRAFT_FREE, 107, free))[1] == 0 and a.inventory.count("tools:torch") == 0,
		"a recipe's thing is not given for nothing while the rules do not allow it")
	_check(req.handle(Protocol.request(Protocol.CRAFT_FREE, 108, [7]))[1] == null, "nor for a recipe id that is no text")
	_check(req._rule(Protocol.GIVE_ALL, [true]) == 0 and a.inventory.grown == 0,
		"every thing is not given for nothing while the rules do not allow it")
	_check(req._rule(Protocol.GIVE_ALL, [1]) == null, "nor for an answer that is no bool")
	p[0].rules.free_items = true
	_check(req.handle(Protocol.request(Protocol.CRAFT_FREE, 109, free))[1] == 1 and a.inventory.count("tools:torch") == 1,
		"with «Бесплатные предметы» on it is")
	_check(req.handle(Protocol.request(Protocol.FARM, 110, ["till", Vector3i(-1000000000, 2, 0), Vector3i(1000000000, 2, 0), true, false]))[1] == 0,
		"farming marks of corners far apart are refused at once, not made")
	_check(req.handle(Protocol.request(Protocol.FARM, 111, ["till", Vector3i.ZERO, Vector3i.ZERO, 1, false]))[1] == null,
		"and marks whose «square» is no bool")
	_check(req.handle(Protocol.request(Protocol.FARM, 112, ["build", Vector3i.ZERO, Vector3i.ZERO, false, false]))[1] == null,
		"and marks of no known work")
	_check(req.PACED.has(Protocol.FARM_WORK), "the farming mode's work takes the hands' time")


func _test_requests_far_raft() -> void:
	var far: Dictionary = p[0].actions.vessels.launch("tools:raft", a.position + Vector3(40.0, 0.0, 0.0), 0.0, 2)
	_check(req.handle(Protocol.request(Protocol.VESSEL_TAKE, 113, [far.id]))[1] == false and a.inventory.count("tools:raft") == 0,
		"a raft out of reach is not taken up")
	_check(req.handle(Protocol.request(Protocol.VESSEL_TAKE, 114, ["1"]))[1] == null, "nor one by a number that is no number")
	_check(req._rule(Protocol.VESSEL_BOARD, [far.id]) == false and a.vessel == 0 and req.PACED.has(Protocol.VESSEL_BOARD),
		"nor sat in; a seat taken takes the hands' time")
	_check(req._rule(Protocol.VESSEL_BOARD, ["1"]) == null and req._rule(Protocol.VESSEL_BOARD, []) == null and req._rule(Protocol.VESSEL_BOARD, [far.id, 0]) == null
		and req._rule(Protocol.VESSEL_BOARD, [-(1 << 62)]) == false and a.vessel == 0, "nor one by a number that is none")
	far.at = a.position + Vector3(0.5, 0.0, 0.0)
	_check(req._rule(Protocol.VESSEL_BOARD, [far.id]) == false and a.vessel == 0, "nor one that lies aground")
	far.at = a.position + Vector3(40.0, 0.0, 0.0)
	_check(req.handle(Protocol.request(Protocol.VESSEL_LAUNCH, 115, ["tools:raft"]))[1] == false and a.vessel == 0,
		"no raft launched from a bag that has none")
	_check(req.handle(Protocol.request(Protocol.VESSEL_JUMP, 116, []))[1] == false and a.vessel == 0,
		"no leap off a vessel by one on foot")
	_check(req._rule(Protocol.VESSEL_JUMP, [1]) == null, "nor a leap asked with anything")
	# A boat's cargo (backlog 2к item 3) is reached only within the hand's reach.
	var boat: Dictionary = p[0].actions.vessels.launch("tools:boat", a.position + Vector3(40.0, 0.0, 0.0), 0.0, 2)
	boat.items.add("resources:stone", 5)
	a.inventory.add("resources:branch", 1)
	var k: int = a.inventory.slots.find_custom(func(x: Variant) -> bool: return x != null and x[0] == "resources:branch")
	_check(req._rule(Protocol.BAG_MOVE, [str(boat.id), 0, null]) == null and boat.items.count("resources:stone") == 5,
		"nothing is taken out of a boat out of reach")
	_check(req._rule(Protocol.BAG_MOVE, [null, k, str(boat.id)]) == null and boat.items.count("resources:branch") == 0,
		"nor put into it")
	_check(req._rule(Protocol.BAG_MOVE, ["x", 0, null]) == null and req._rule(Protocol.BAG_MOVE, ["999", 0, null]) == null,
		"a cargo named by no number, or by one no vessel has, is no bag")
	boat.at = a.position + Vector3(0.5, 0.0, 0.0)
	_check(req._rule(Protocol.BAG_MOVE, [str(boat.id), 0, null]) == 5 and a.inventory.count("resources:stone") == 5,
		"within reach it is")
	_check(req.handle(Protocol.request(Protocol.VESSEL_TAKE, 117, [boat.id]))[1] is bool, "a boat near is asked to be taken up")
	p[0].actions.vessels.remove(boat.id)


func _test_requests_signs() -> void:
	# (The rule itself: the hands may still owe work from the requests above.)
	_check(req._rule(Protocol.VESSEL_LAUNCH, [7]) == null and req.PACED.has(Protocol.VESSEL_LAUNCH),
		"nor for an id that is no text; a launch takes the hands' time")
	sign = p[0].placed.put("tools:sign", Vector3i(9, 2, 8))
	_check(req._rule(Protocol.SIGN_WRITE, [sign.cell, "x".repeat(Requests.SIGN_MAX + 1)]) == null
		and req._rule(Protocol.SIGN_WRITE, [sign.cell, 7]) == null, "a sign is not written with text too long or no text")
	_check(req._rule(Protocol.SIGN_WRITE, [sign.cell, "Привет\u202e\n" + "y".repeat(40)]) == true
		and p[0].placed.at(sign.cell).text == "Привет\n" + "y".repeat(20), "what is written is made safe and cut to the sign")
	far_sign = p[0].placed.put("tools:sign", Vector3i(28, 2, 28))
	_check(req._rule(Protocol.SIGN_WRITE, [far_sign.cell, "too far"]) == false and req._rule(Protocol.SIGN_TURN, [far_sign.cell]) == false,
		"a sign out of reach is neither written nor turned")
	_check(req.PACED.has(Protocol.SIGN_WRITE) and req.PACED.has(Protocol.SIGN_TURN), "writing and turning take the hands' time")
	# A canvas (Protocol.PAINT, backlog 2в item 10): a picture's text only, not too long, made safe; the dyes
	# it paints with anew are paid, none missing; out of reach nothing.
	var canvas: Dictionary = p[0].placed.put("tools:canvas_small", Vector3i(9, 2, 10))
	var red := Picture.write(PackedStringArray(["plants:dye_red"]), PackedByteArray([2]))
	_check(req._rule(Protocol.PAINT, [canvas.cell, "x".repeat(Requests.PAINT_MAX + 1)]) == null
		and req._rule(Protocol.PAINT, [canvas.cell, 7]) == null and req._rule(Protocol.PAINT, [7, red]) == null,
		"a canvas is not painted with text too long, no text or no cell")
	a.inventory.remove("plants:dye_red", a.inventory.count("plants:dye_red"))
	_check(req._rule(Protocol.PAINT, [canvas.cell, red]) == false and p[0].placed.at(canvas.cell).get("text", "") == "",
		"no picture is painted with a dye not in the bag")
	a.inventory.add("plants:dye_red", 2)
	_check(req._rule(Protocol.PAINT, [canvas.cell, red + "\u202e\n??"]) == true
		and p[0].placed.at(canvas.cell).text == red + ".".repeat(255) and a.inventory.count("plants:dye_red") == 1,
		"what is painted is made safe, a portion of the dye paid")
	_check(req._rule(Protocol.PAINT, [canvas.cell, "plants:dye_nothing;" + "1".repeat(256)]) == true
		and p[0].placed.at(canvas.cell).get("text", "") == "", "a dye there is not leaves the canvas bare")
	var far_canvas: Dictionary = p[0].placed.put("tools:canvas_small", Vector3i(28, 2, 26))
	_check(req._rule(Protocol.PAINT, [far_canvas.cell, red]) == false, "a canvas out of reach is not painted")
	_check(req.PACED.has(Protocol.PAINT), "painting takes the hands' time")
	# A photo on a canvas of the bag (Protocol.PHOTO_PRINT): a slot and a text not too long; made safe, paid.
	a.inventory.add("tools:canvas_mini", 1)
	var clean_at := PhotoPrint.slot_of(a.inventory, "tools:canvas_mini")
	var photo := "#" + "a1b2c3".repeat(3) + ";" + "1".repeat(64)
	_check(req._rule(Protocol.PHOTO_PRINT, [clean_at, "#".repeat(Requests.PAINT_MAX + 1)]) == null and req._rule(Protocol.PHOTO_PRINT, [clean_at, 7]) == null
		and req._rule(Protocol.PHOTO_PRINT, ["0", photo]) == null and req._rule(Protocol.PHOTO_PRINT, [9999, photo]) == null
		and req._rule(Protocol.PHOTO_PRINT, [clean_at]) == null, "no photo of a text too long, no text or no slot")
	for dye: String in ["plants:dye_red", "plants:dye_yellow", "plants:dye_blue"]:
		a.inventory.add(dye, 1)
	_check(req._rule(Protocol.PHOTO_PRINT, [clean_at, "#nothing;" + "1".repeat(64)]) == false, "nor one of no colours")
	_check(req._rule(Protocol.PHOTO_PRINT, [clean_at, photo + "\u202e[b]" + "z".repeat(900)]) == true
		and a.inventory.slots.any(func(s) -> bool: return Inventory.text_of(s) == photo) and a.inventory.count("plants:dye_blue") == 0,
		"what is put on the canvas is made safe, the dyes paid")
	a.inventory.remove("tools:canvas_mini", a.inventory.count("tools:canvas_mini"))
	_check(req.PACED.has(Protocol.PHOTO_PRINT), "making the picture takes the hands' time")
	# Books (Protocol.BOOK_*, backlog 2г item 27): the right types, texts not too long, a slot of the bag, a book
	# in it, its title and others' parts its author's only; a bookcase within reach.
	a.inventory.add("tools:blank_book", 1)
	var bi := -1
	for i in a.inventory.slots.size():
		if a.inventory.slots[i] != null and a.inventory.slots[i][0] == "tools:blank_book":
			bi = i
	_check(req._rule(Protocol.BOOK_WRITE, [bi, "x".repeat(Requests.BOOK_TITLE_MAX + 1), "", "", [], ""]) == null
		and req._rule(Protocol.BOOK_WRITE, [bi, "", "x".repeat(Requests.BOOK_BODY_MAX + 1), "", [], ""]) == null
		and req._rule(Protocol.BOOK_WRITE, [bi, "", "", "x".repeat(Requests.PAINT_MAX + 1), [], ""]) == null
		and req._rule(Protocol.BOOK_WRITE, [9999, "", "", "", [], ""]) == null and req._rule(Protocol.BOOK_WRITE, ["0", "", "", "", [], ""]) == null,
		"a book is not written with texts too long, a slot the bag has not or no slot")
	_check(req._rule(Protocol.BOOK_WRITE, [0 if bi != 0 else 1, "Т", "", "", [], ""]) == false, "nor a slot that holds no book")
	_check(req._rule(Protocol.BOOK_WRITE, [bi, "Т\u202e", "в\n", "", [], ""]) == true
		and Books.read(Inventory.text_of(a.inventory.slots[bi])).title == "Т", "a blank book written, made safe")
	var other_book := Books.make("tools:book", "", a.get("id") + 1 if a.get("id") is int else 99, "Кто-то", "Чужая", "их текст", "")
	a.inventory.slots[bi] = Inventory.stack("tools:book", 1, 0, null, Inventory.NORMAL, other_book)
	_check(req._rule(Protocol.BOOK_WRITE, [bi, "", "", "", ["1"], ""]) == null
		and req._rule(Protocol.BOOK_WRITE, [bi, "", "", "", range(Books.PARTS_MOST + 1), ""]) == null
		and req._rule(Protocol.BOOK_WRITE, [bi, "", "", "", []]) == null and req._rule(Protocol.BOOK_WRITE, [bi, "", "", "", [], "x".repeat(Requests.BOOK_DYE_MAX + 1)]) == null, "the parts to take away: numbers, not too many")
	req._rule(Protocol.BOOK_WRITE, [bi, "Моя", "", "", [a.get("id") + 1 if a.get("id") is int else 99], "plants:dye_red"])
	_check(Inventory.text_of(a.inventory.slots[bi]) == other_book, "another's book: not its title, nor their parts taken away")
	var shelf: Dictionary = p[0].placed.put("tools:bookcase", Vector3i(9, 2, 12))
	var far_shelf: Dictionary = p[0].placed.put("tools:bookcase", Vector3i(28, 2, 22))
	_check(req._rule(Protocol.BOOK_SHELVE, [shelf.cell, "1"]) == null and req._rule(Protocol.BOOK_SHELVE, [shelf.cell, 9999]) == null
		and req._rule(Protocol.BOOK_TAKE, [shelf.cell, "0"]) == null and req._rule(Protocol.BOOK_SHELVE, [far_shelf.cell, bi]) == false
		and req._rule(Protocol.BOOK_TAKE, [shelf.cell, 0]) == false, "a bookcase out of reach, a slot or a place that is none: nothing")
	_check(req._rule(Protocol.BOOK_SHELVE, [shelf.cell, bi]) == true and p[0].placed.at(shelf.cell).books == [other_book]
		and req._rule(Protocol.BOOK_TAKE, [shelf.cell, 0]) == true and p[0].placed.at(shelf.cell).books.is_empty(),
		"a book set on a bookcase near and taken back")
	_check(req.PACED.has(Protocol.BOOK_WRITE) and req.PACED.has(Protocol.BOOK_SHELVE) and req.PACED.has(Protocol.BOOK_TAKE),
		"books take the hands' time")
	# Guest books (Protocol.BOOK_GUEST, BOOK_SIGN, backlog 2о item 2): the right types, a place, a text not too long,
	# parts to take away as numbers; written in only when it is a guest book, its author's part kept.
	var guest_text := Books.make("tools:book", "", 777, "Хозяин", "Гости", "привет", "")
	var gshelf: Dictionary = p[0].placed.put("tools:bookcase", Vector3i(9, 2, 14), {"books": [guest_text]})
	_check(req._rule(Protocol.BOOK_SIGN, [gshelf.cell, 0, "мой", []]) == false, "no guest book: nobody writes in it on the bookcase")
	_check(req._rule(Protocol.BOOK_GUEST, [gshelf.cell, "0", true]) == null and req._rule(Protocol.BOOK_GUEST, [gshelf.cell, 0, 1]) == null
		and req._rule(Protocol.BOOK_GUEST, [gshelf.cell, 5, true]) == false and req._rule(Protocol.BOOK_GUEST, [far_shelf.cell, 0, true]) == false,
		"a guest book switched with the right types, on a place with a book, within reach")
	_check(req._rule(Protocol.BOOK_GUEST, [gshelf.cell, 0, true]) == true, "a book near made a guest book")
	_check(req._rule(Protocol.BOOK_SIGN, [gshelf.cell, 0, "x".repeat(Requests.BOOK_BODY_MAX + 1), []]) == null
		and req._rule(Protocol.BOOK_SIGN, [gshelf.cell, 0, "", ["1"]]) == null
		and req._rule(Protocol.BOOK_SIGN, [gshelf.cell, 0, "", range(Books.PARTS_MOST + 1)]) == null
		and req._rule(Protocol.BOOK_SIGN, [gshelf.cell, "0", "", []]) == null, "a guest's text not too long, the parts numbers, not too many")
	_check(req._rule(Protocol.BOOK_SIGN, [gshelf.cell, 0, "мой\u202e", [777]]) == true
		and Books.parts_of(Books.read(p[0].placed.at(gshelf.cell).books[0])).size() == 2
		and Books.parts_of(Books.read(p[0].placed.at(gshelf.cell).books[0]))[1].text == "мой"
		and Books.read(p[0].placed.at(gshelf.cell).books[0]).title == "Гости", "a guest's part made safe, the author's never taken away")
	_check(req.PACED.has(Protocol.BOOK_GUEST) and req.PACED.has(Protocol.BOOK_SIGN), "guest books take the hands' time")
	# Copying a book (Protocol.BOOK_COPY, BOOK_COPY_SHELF, backlog 2о item 3): the right types, a slot of the bag, a bookcase within reach.
	_check(req._rule(Protocol.BOOK_COPY, ["0"]) == null and req._rule(Protocol.BOOK_COPY, [9999]) == null
		and req._rule(Protocol.BOOK_COPY_SHELF, [gshelf.cell, "0"]) == null and req._rule(Protocol.BOOK_COPY_SHELF, [far_shelf.cell, 0]) == false
		and req._rule(Protocol.BOOK_COPY_SHELF, [gshelf.cell, 5]) == false, "copying: the right types, a slot, a bookcase near with a book there")
	_check(req.PACED.has(Protocol.BOOK_COPY) and req.PACED.has(Protocol.BOOK_COPY_SHELF), "copying takes the hands' time")
	# A note of one's own (Protocol.NOTE_WRITE, backlog 2о item 4): the right types, a slot of the bag, words not too long,
	# made safe and cut; another's note is not changed.
	var blank: int = a.inventory.add("tools:blank_note", 1)
	var ns := -1
	for i in a.inventory.slots.size():
		if a.inventory.slots[i] != null and a.inventory.slots[i][0] == "tools:blank_note":
			ns = i
	_check(blank == 1 and req._rule(Protocol.NOTE_WRITE, ["0", "x"]) == null and req._rule(Protocol.NOTE_WRITE, [ns, 7]) == null
		and req._rule(Protocol.NOTE_WRITE, [9999, "x"]) == null and req._rule(Protocol.NOTE_WRITE, [ns, "x".repeat(Requests.NOTE_MAX + 1)]) == null,
		"a note: the right types, a slot of the bag, words not too long")
	_check(req._rule(Protocol.NOTE_WRITE, [ns, "Тут\u202e\n" + "y".repeat(500)]) == true
		and Notes.read(Inventory.text_of(a.inventory.slots[ns])).body == "Тут\n" + "y".repeat(Notes.letters("tools:note") - 4),
		"what is written is made safe and cut to the note")
	a.inventory.slots[ns] = Inventory.stack("tools:note", 1, 0, null, Inventory.NORMAL, Notes.make("tools:note", 77, "Чужой", "его"))
	_check(req._rule(Protocol.NOTE_WRITE, [ns, "моё"]) == false and Notes.read(Inventory.text_of(a.inventory.slots[ns])).body == "его",
		"another's note is not changed")
	_check(req.PACED.has(Protocol.NOTE_WRITE), "writing a note takes the hands' time")
	# A board for notes (Protocol.NOTE_PIN, NOTE_UNPIN, backlog 2о item 9): the right types, a slot of the bag, a board
	# within reach, a place with a note.
	var board: Dictionary = p[0].placed.put("tools:note_board", Vector3i(11, 2, 13))
	var far_board: Dictionary = p[0].placed.put("tools:note_board", Vector3i(28, 2, 32))
	var hung_text := Inventory.text_of(a.inventory.slots[ns])
	_check(req._rule(Protocol.NOTE_PIN, [board.cell, "0"]) == null and req._rule(Protocol.NOTE_PIN, [board.cell, 9999]) == null
		and req._rule(Protocol.NOTE_PIN, [ns, ns]) == null and req._rule(Protocol.NOTE_UNPIN, [board.cell, "0"]) == null
		and req._rule(Protocol.NOTE_UNPIN, [board.cell]) == null, "a board for notes: the right types, a slot of the bag")
	_check(req._rule(Protocol.NOTE_PIN, [far_board.cell, ns]) == false and req._rule(Protocol.NOTE_PIN, [gshelf.cell, ns]) == false
		and req._rule(Protocol.NOTE_UNPIN, [board.cell, 0]) == false and req._rule(Protocol.NOTE_UNPIN, [board.cell, -1]) == false
		and req._rule(Protocol.NOTE_UNPIN, [board.cell, 99]) == false and Inventory.text_of(a.inventory.slots[ns]) == hung_text,
		"out of reach, no board, an empty place or none: nothing")
	_check(req._rule(Protocol.NOTE_PIN, [board.cell, ns]) == true and p[0].placed.at(board.cell).notes[0] == hung_text
		and a.inventory.slots[ns] == null and req._rule(Protocol.NOTE_UNPIN, [board.cell, 0]) == true
		and p[0].placed.at(board.cell).notes[0] == "", "a note pinned on a board near and taken off")
	_check(req.PACED.has(Protocol.NOTE_PIN) and req.PACED.has(Protocol.NOTE_UNPIN), "a board's notes take the hands' time")


func _test_requests_table() -> void:
	# Things on a table (Protocol.TOP_TAP): only cells, only a table in reach, nothing for a table not held.
	var far_table: Dictionary = p[0].placed.put("tools:table", Vector3i(28, 2, 24))
	a.inventory.add("tools:table_jug", 1)
	_check(req._rule(Protocol.TOP_TAP, [far_table.cell, far_table.cell]) == false and req._rule(Protocol.TOP_TAP, [far_table.cell]) == null
		and req._rule(Protocol.TOP_TAP, [far_table.cell, "x"]) == null, "a table out of reach takes nothing, a tap with no cell is refused")
	_check(req._rule(Protocol.TOP_TAP, [sign.cell, sign.cell]) == false, "a sign is no table")
	# What sticks in a straw target (Protocol.PROP_PLUCK): only a cell, only a target in reach.
	var far_target: Dictionary = p[0].placed.put("tools:straw_target", Vector3i(28, 2, 28))
	p[0].placed.stick(far_target, "tools:arrow")
	_check(req._rule(Protocol.PROP_PLUCK, ["x"]) == null and req._rule(Protocol.PROP_PLUCK, [far_target.cell]) == false
		and req._rule(Protocol.PROP_PLUCK, [sign.cell]) == false and a.inventory.count("tools:arrow") == 0,
		"no arrows taken for a cell that is no cell, a target out of reach or no target")
	_check(req.PACED.has(Protocol.PROP_PLUCK), "taking arrows out of a target takes the hands' time")
	_check(req.PACED.has(Protocol.TOP_TAP), "setting a thing on a table takes the hands' time")
	# Ivy cut off its wall (Protocol.IVY_CUT): a cell and a place on the wall it may reach, with a blade in the hand, in reach.
	var w = p[0].world
	for x in [5, 6, 28]:
		w.set_cell(x, 1, 9, Mat.DIRT)
		for y in [2, 3]:
			w.set_cell(x, y, 8, Mat.STONE)
	var near_ivy: Dictionary = p[0].placed.put("plants:ivy", Vector3i(5, 2, 9))
	var far_ivy: Dictionary = p[0].placed.put("plants:ivy", Vector3i(28, 2, 9))
	_check(req._rule(Protocol.IVY_CUT, [near_ivy.cell]) == null and req._rule(Protocol.IVY_CUT, [near_ivy.cell, "x"]) == null
		and req._rule(Protocol.IVY_CUT, [near_ivy.cell, Vector2i(1 << 30, 0)]) == null and req._rule(Protocol.IVY_CUT, [near_ivy.cell, Vector2i(0, -1)]) == null,
		"no cell of the wall, or one no ivy reaches, is refused")
	_check(req._rule(Protocol.IVY_CUT, [near_ivy.cell, Vector2i(0, 1)]) == false, "nothing is cut with bare hands")
	a.inventory.add("tools:flint_knife", 1)
	var held_before: Array = a.in_hands()
	a.take_input(_input(a.position, a.feet(), ["tools:flint_knife", ""]))
	_check(req._rule(Protocol.IVY_CUT, [far_ivy.cell, Vector2i(0, 1)]) == false and req._rule(Protocol.IVY_CUT, [sign.cell, Vector2i(0, 1)]) == false
		and req._rule(Protocol.IVY_CUT, [near_ivy.cell, Vector2i(0, 5)]) == false and a.inventory.count("plants:ivy") == 0,
		"nor out of reach, off a sign, or where there is no wall")
	_check(req._rule(Protocol.IVY_CUT, [near_ivy.cell, Vector2i(0, 1)]) == true and req._rule(Protocol.IVY_CUT, [near_ivy.cell, Vector2i(0, 1)]) == false
		and a.inventory.count("plants:ivy") == 1, "one near is cut, once")
	a.take_input(_input(a.position, a.feet(), held_before))
	_check(req.PACED.has(Protocol.IVY_CUT), "cutting ivy takes the hands' time")
	# Drawing on a wall (Protocol.SKETCH): a way, cells and their points, in reach, with the ink in the bag.
	w.set_cell(5, 3, 8, Mat.STONE)
	var wall := Vector3i(5, 3, 8)
	var dots := PackedByteArray()
	dots.resize(16)
	dots.fill(0x55)
	_check(req._rule(Protocol.SKETCH, [2, [wall]]) == null and req._rule(Protocol.SKETCH, ["x", [wall], dots]) == null
		and req._rule(Protocol.SKETCH, [2, wall, dots]) == null and req._rule(Protocol.SKETCH, [2, [wall], [1]]) == null, "no drawing at all is refused")
	_check(req._rule(Protocol.SKETCH, [2, ["x"], dots]) == false and req._rule(Protocol.SKETCH, [-1, [wall], dots]) == false
		and req._rule(Protocol.SKETCH, [2, [wall], dots.slice(1)]) == false and req._rule(Protocol.SKETCH, [2, [Vector3i(1 << 30, -5, 1 << 30)], dots]) == false
		and req._rule(Protocol.SKETCH, [2, range(500).map(func(i: int) -> Vector3i: return Vector3i(i, 3, 8)), dots]) == false, "nor cells that are none, too many or too few points")
	_check(req._rule(Protocol.SKETCH, [2, [wall], dots]) == false, "nothing is drawn without chalk")
	a.inventory.add("materials:chalk", 1)
	_check(req._rule(Protocol.SKETCH, [2, [Vector3i(28, 3, 8)], dots]) == false and req._rule(Protocol.SKETCH, [2, [wall], dots]) == true
		and req.session.drawings.count == 1, "nor out of reach; near it is")
	a.inventory.remove("materials:chalk", 1)
	_check(req.PACED.has(Protocol.SKETCH), "drawing takes the hands' time")
	# Insects pinned in a case (Protocol.PIN_TAP, backlog 2г item 12): only a cell, only a case in reach.
	var far_case: Dictionary = p[0].placed.put("animals:insect_frame", Vector3i(28, 2, 22))
	a.inventory.add("animals:ladybird", 1)
	_check(req._rule(Protocol.PIN_TAP, [far_case.cell]) == false and req._rule(Protocol.PIN_TAP, ["x"]) == null
		and req._rule(Protocol.PIN_TAP, []) == null and a.inventory.count("animals:ladybird") == 1,
		"a case out of reach pins nothing, a tap with no cell is refused")
	_check(req._rule(Protocol.PIN_TAP, [sign.cell]) == false and req._rule(Protocol.PIN_TAP, [sign.cell, 0]) == false, "a sign is no case")
	# Taking an insect off its place in a case: only a place there is, only a case in reach.
	var near_case: Dictionary = p[0].placed.put("animals:insect_frame", Vector3i(6, 2, 9), {"top": ["animals:dragonfly"]})
	p[0].placed.put("animals:insect_frame", Vector3i(28, 2, 24), {"top": ["animals:dragonfly"]})
	_check(req._rule(Protocol.PIN_TAP, [Vector3i(28, 2, 24), 0]) == false and req._rule(Protocol.PIN_TAP, [near_case.cell, "0"]) == null
		and req._rule(Protocol.PIN_TAP, [near_case.cell, 0, 0]) == null and req._rule(Protocol.PIN_TAP, [near_case.cell, -1]) == false
		and req._rule(Protocol.PIN_TAP, [near_case.cell, 1 << 40]) == false and a.inventory.count("animals:dragonfly") == 0,
		"nothing is taken off out of reach, nor from a place there is not")
	_check(req._rule(Protocol.PIN_TAP, [near_case.cell, 0]) == true and req._rule(Protocol.PIN_TAP, [near_case.cell, 0]) == false
		and a.inventory.count("animals:dragonfly") == 1, "and once from one there is")
	_check(req.PACED.has(Protocol.PIN_TAP), "pinning an insect takes the hands' time")
	# A carved pole (Protocol.CARVE, the "Carved pole" bundle): a cell and a short text only, a pole in reach; only
	# beasts it has are cut, no more than fit on it.
	var pole: Dictionary = p[0].placed.put("tools:carved_pole", Vector3i(6, 2, 8))
	var far_pole: Dictionary = p[0].placed.put("tools:carved_pole", Vector3i(28, 2, 22))
	_check(req._rule(Protocol.CARVE, [pole.cell, 5]) == null and req._rule(Protocol.CARVE, ["x", "bear"]) == null
		and req._rule(Protocol.CARVE, [pole.cell]) == null
		and req._rule(Protocol.CARVE, [pole.cell, "x".repeat(Placed.Carvings.MOST_TEXT + 1)]) == null, "a pole's beasts are a short text at a cell")
	_check(req._rule(Protocol.CARVE, [far_pole.cell, "owl"]) == false and p[0].placed.at(far_pole.cell).get("text", "") == ""
		and req._rule(Protocol.CARVE, [sign.cell, "owl"]) == false, "a pole out of reach or a sign is not carved")
	_check(req._rule(Protocol.CARVE, [pole.cell, "owl,res://x,\u202e,hare,fox,bear,wolf|plain"]) == true
		and p[0].placed.at(pole.cell).text == "owl,hare,fox|plain", "only beasts it has, three at most: %s" % [p[0].placed.at(pole.cell).text])
	_check(req.PACED.has(Protocol.CARVE), "carving takes the hands' time")
	p[0].placed._remove(p[0].placed.at(pole.cell))
	p[0].placed._remove(far_pole)
	# A stone statue goes by the same request: only a beast the one asking has met, by the server's own book.
	var statue: Dictionary = p[0].placed.put("tools:stone_statue", Vector3i(6, 2, 8))
	_check(req._rule(Protocol.CARVE, [statue.cell, "animals:owl|grey"]) == false and req._rule(Protocol.CARVE, [statue.cell, "res://x|moss"]) != null
		and p[0].placed.at(statue.cell).get("text", "") == "", "a beast not met, or none at all, is not cut")
	p[0].placed._remove(p[0].placed.at(statue.cell))
	# The fish of an aquarium go the same way (Placed.tap_tank): only one in reach, only a place there is.
	var near_tank: Dictionary = p[0].placed.put("tools:fish_bowl", Vector3i(4, 2, 10), {"top": ["animals:roach"]})
	p[0].placed.put("tools:fish_bowl", Vector3i(28, 2, 26), {"top": ["animals:roach"]})
	_check(req._rule(Protocol.PIN_TAP, [Vector3i(28, 2, 26), 0]) == false and req._rule(Protocol.PIN_TAP, [near_tank.cell, 1]) == false
		and req._rule(Protocol.PIN_TAP, [near_tank.cell, -1]) == false and req._rule(Protocol.PIN_TAP, [near_tank.cell]) == false
		and a.inventory.count("animals:roach") == 0, "no fish is taken out of reach, nor from a place there is not, nor let in out of nothing")
	_check(req._rule(Protocol.PIN_TAP, [near_tank.cell, 0]) == true and req._rule(Protocol.PIN_TAP, [near_tank.cell, 0]) == false
		and a.inventory.count("animals:roach") == 1, "and once from one there is")
	a.inventory.remove("animals:roach", 1)
	# A mirror (Protocol.MIRROR_LOOKS, the "Mirrors" bundle): a cell and a look only, not too many fields, a mirror in
	# reach; only the hair and the face change, a new hair colour for a dye of its colour.
	var mirror: Dictionary = p[0].placed.put("tools:mirror_glass", Vector3i(6, 2, 6))
	var far_mirror: Dictionary = p[0].placed.put("tools:mirror_glass", Vector3i(28, 2, 18))
	a.looks = Looks.clean({"build": "thin", "skin": 4, "hair": "short", "hair_colour": 0, "eyes": 1})
	var many := {}
	for i in Requests.LOOKS_MOST + 1:
		many["f%d" % i] = 0
	_check(req._rule(Protocol.MIRROR_LOOKS, [mirror.cell, "long"]) == null and req._rule(Protocol.MIRROR_LOOKS, ["x", {}]) == null
		and req._rule(Protocol.MIRROR_LOOKS, [mirror.cell]) == null and req._rule(Protocol.MIRROR_LOOKS, [mirror.cell, many]) == null,
		"a mirror's look is a dictionary of a few fields at a cell")
	_check(req._rule(Protocol.MIRROR_LOOKS, [far_mirror.cell, {"hair": "long"}]) == false and a.looks.hair == "short"
		and req._rule(Protocol.MIRROR_LOOKS, [sign.cell, {"hair": "long"}]) == false, "a mirror out of reach or a sign changes nothing")
	_check(req._rule(Protocol.MIRROR_LOOKS, [mirror.cell, {"hair": "long", "build": "stocky", "skin": 0, "eyes": 3, "mouth": "smile", "beard": "goatee",
			"face": "nothing"}]) == true
		and a.looks.hair == "long" and a.looks.build == "thin" and a.looks.skin == 4 and a.looks.eyes == 1 and a.looks.mouth == "" and a.looks.beard == "goatee" and a.looks.face == "",
		"the hair and the beard change at a mirror, the body, skin, eyes and mouth stay, a face there is not is none")
	var blond: int = Looks.data().hair_colour.find_custom(func(c) -> bool: return c is Dictionary and c.get("dye", "") == "plants:dye_yellow")
	a.inventory.remove("plants:dye_yellow", a.inventory.count("plants:dye_yellow"))
	_check(blond >= 0 and req._rule(Protocol.MIRROR_LOOKS, [mirror.cell, {"hair": "long", "hair_colour": blond}]) == false
		and a.looks.hair_colour == 0, "no new hair colour without its dye")
	a.inventory.add("plants:dye_yellow", 2)
	_check(req._rule(Protocol.MIRROR_LOOKS, [mirror.cell, {"hair": "long", "hair_colour": blond}]) == true
		and a.looks.hair_colour == blond and a.inventory.count("plants:dye_yellow") == 1, "a new hair colour takes one dye of its colour")
	_check(req.PACED.has(Protocol.MIRROR_LOOKS), "changing the looks at a mirror takes the hands' time")
	_check(req._rule(Protocol.PROP_MOVE, [sign.cell, sign.cell, 4]) == null and req._rule(Protocol.PROP_MOVE, [sign.cell, sign.cell, -1]) == null
		and req._rule(Protocol.PROP_MOVE, [sign.cell, "x", 1]) == null and req._rule(Protocol.PROP_MOVE, [sign.cell, sign.cell]) == null,
		"a thing is not moved with a turn out of bounds or a place that is no cell")
	_check(req._rule(Protocol.PROP_MOVE, [far_sign.cell, Vector3i(9, 2, 9), 0]) == false and not p[0].placed.at(far_sign.cell).is_empty(),
		"a thing out of reach is not moved near")
	_check(req._rule(Protocol.PROP_MOVE, [sign.cell, Vector3i(40, 2, 40), 0]) == false and not p[0].placed.at(sign.cell).is_empty(),
		"nor a thing near moved far")
	_check(req._rule(Protocol.PROP_MOVE, [sign.cell, sign.cell, 0, 4]) == null and req._rule(Protocol.PROP_MOVE, [sign.cell, sign.cell, 0, -2]) == null
		and req._rule(Protocol.PROP_MOVE, [sign.cell, sign.cell, 0, "x"]) == null and req._rule(Protocol.PROP_MOVE, [sign.cell, sign.cell, 0, 1, 1]) == null,
		"a door is not moved along a wall by a face's side out of bounds or no number")


func _test_requests_far_door() -> void:
	var far_door: Dictionary = p[0].placed.put("tools:door", Vector3i(28, 2, 26))
	_check(req._rule(Protocol.PROP_MOVE, [far_door.cell, Vector3i(9, 2, 9), 0, 2]) == false and not p[0].placed.at(far_door.cell).is_empty(),
		"nor one out of reach moved near")
	_check(req.PACED.has(Protocol.PROP_MOVE), "moving takes the hands' time")
	_check(req._rule(Protocol.PROP_TAKE, [far_sign.cell]) == false and not p[0].placed.at(far_sign.cell).is_empty(),
		"a thing out of reach is not taken up")
	_check(req._rule(Protocol.PROP_PUT, ["tools:chest", -1, 40, 4]) == null and req._rule(Protocol.PROP_PUT_AT, ["tools:chest", Vector3i(9, 2, 9), -1]) == null
		and req._rule(Protocol.PROP_PUT_AT, ["tools:chest", Vector3i(9, 2, 9), "2"]) == null
		and req._rule(Protocol.PROP_PUT_AT, ["tools:chest", Vector3i(9, 2, 9), 5, true]) == null
		and req._rule(Protocol.PROP_PUT_AT, ["tools:chest", Vector3i(9, 2, 9), 1, 1]) == null, "a thing is not set down turned out of bounds")
	_check(req._rule(Protocol.PROP_PUT_AT, ["tools:chest", Vector3i(9, 2, 9), 1, false, 4]) == null
		and req._rule(Protocol.PROP_PUT_AT, ["tools:chest", Vector3i(9, 2, 9), 1, false, -2]) == null
		and req._rule(Protocol.PROP_PUT_AT, ["tools:chest", Vector3i(9, 2, 9), 1, false, "2"]) == null,
		"nor by the face of a wall that is out of bounds or no number")


func _test_requests_far_ghost() -> void:
	far_ghost = Vector3i(200, 2, 200)
	p[0].plans.cells[far_ghost] = "materials:planks"
	p[0].plans.forms[far_ghost] = WorldData.FORM_RAMP
	_check(req._rule(Protocol.PLAN, ["line", Vector3i.ZERO, Vector3i.ZERO, 1, 1, false, 0, 1]) == null
		and req._rule(Protocol.PLAN, ["line", Vector3i.ZERO, Vector3i.ZERO, 1, 1, false, 0, true, 0]) == null
		and req._rule(Protocol.PLAN, ["line", Vector3i.ZERO, Vector3i.ZERO, 1, 1, true, 0, true, false, 0, 0]) == null
		and req._rule(Protocol.PLAN, ["line", Vector3i.ZERO, Vector3i.ZERO, 1, 1, true, 0, true, false, 5]) == null
		and req._rule(Protocol.PLAN, ["line", Vector3i.ZERO, Vector3i.ZERO, 1, 1, true, 0, true, false, false]) == null,
		"a blueprint whose «level» or «replace» is no bool, whose eraser's «only» is no ONLY_*, or with more arguments, is refused")
	_check(req._rule(Protocol.PLAN, ["cube", Vector3i.ZERO, Vector3i.ZERO, 5, 1, false, 0, true, false, 0, 1]) == null
		and req._rule(Protocol.PLAN, ["cube", Vector3i.ZERO, Vector3i.ZERO, 5, 1, false, 0, true, false, 0, true, true]) == null,
		"a room whose «door» is no bool, or with an argument past it that is no palette tab, is refused")
	_check(req._rule(Protocol.PLAN, ["line", Vector3i.ZERO, Vector3i.ZERO, 1, 1, true, 0, true, false, 2, false, "x"]) == null
		and req._rule(Protocol.PLAN, ["line", Vector3i.ZERO, Vector3i.ZERO, 1, 1, true, 0, true, false, 2, false, 3]) == null
		and req._rule(Protocol.PLAN, ["line", Vector3i.ZERO, Vector3i.ZERO, 1, 1, true, 0, true, false, 2, false, "decor", 1]) == null,
		"an eraser whose tab is no palette tab, or with more arguments, is refused")
	_check(req._rule(Protocol.PLAN_TURN, ["x"]) == null and req._rule(Protocol.PLAN_TURN, []) == null
		and req._rule(Protocol.PLAN_TURN, [far_ghost]) == 0 and p[0].plans.forms[far_ghost] == WorldData.FORM_RAMP,
		"a ghost slope is turned only by a cell, and only within reach")
	p[0].plans.cells.erase(far_ghost)
	p[0].plans.forms.erase(far_ghost)


func _test_requests_ghost_things() -> void:
	# Ghost things of the blueprint (Plans.put_thing, move_thing, erase_thing).
	_check(req._rule(Protocol.PLAN_THING, ["tools:chest", Vector3i(9, 2, 9), 4, false, -1]) == null
		and req._rule(Protocol.PLAN_THING, ["tools:chest", Vector3i(9, 2, 9), 0, false, 4]) == null
		and req._rule(Protocol.PLAN_THING, ["tools:chest", Vector3i(9, 2, 9), 0, 1, -1]) == null
		and req._rule(Protocol.PLAN_THING, ["tools:chest", "x", 0, false, -1]) == null
		and req._rule(Protocol.PLAN_THING, ["tools:chest", Vector3i(9, 2, 9), 0]) == null,
		"no ghost thing is set turned or by a face out of bounds, at a cell that is none or with args missing")
	_check(req._rule(Protocol.PLAN_THING, ["tools:chest", far_ghost, 0, false, -1]) == false
		and req._rule(Protocol.PLAN_THING, ["no:such_thing", Vector3i(9, 2, 9), 0, false, -1]) == false
		and req._rule(Protocol.PLAN_THING, ["tools:chest", Vector3i(9, 2, 9), 0, false, -1]) == false
		and p[0].plans.things.is_empty(), "nor out of reach, of a thing that is none, or of one the bag does not hold")
	var ghost: Dictionary = p[0].plans.add_thing("tools:chest", far_ghost, 0, [far_ghost])
	_check(req._rule(Protocol.PLAN_THING_MOVE, [far_ghost, Vector3i(9, 2, 9), 0, -1]) == false
		and is_same(p[0].plans.thing_at(far_ghost), ghost) and req._rule(Protocol.PLAN_THING_TAKE, [far_ghost]) == false
		and p[0].plans.things.size() == 1, "a ghost thing out of reach is neither moved near nor taken off")
	_check(req._rule(Protocol.PLAN_THING_MOVE, [far_ghost, far_ghost, 4, -1]) == null
		and req._rule(Protocol.PLAN_THING_MOVE, [far_ghost, far_ghost, 0, 4]) == null
		and req._rule(Protocol.PLAN_THING_MOVE, [far_ghost, "x", 0, -1]) == null
		and req._rule(Protocol.PLAN_THING_TAKE, ["x"]) == null and req._rule(Protocol.PLAN_THING_TAKE, []) == null,
		"nor moved turned or by a face out of bounds, nor by a cell that is none")
	p[0].plans.drop_thing(ghost)


func _test_requests_undo() -> void:
	# Undo and redo (PlanHistory): no args, not of another player, not far off.
	_check(req._rule(Protocol.PLAN_UNDO, [0]) == null and req._rule(Protocol.PLAN_REDO, ["x"]) == null
		and req._rule(Protocol.PLAN_UNDO, []) == 0 and not req.PACED.has(Protocol.PLAN_UNDO),
		"undo and redo take no args, and do nothing with nothing done")
	var other = p[0].plans
	req.history.begin()
	other.cells[far_ghost] = "materials:planks"
	other.changed.emit([far_ghost], "materials:planks")
	req.history.end()
	_check(req._rule(Protocol.PLAN_UNDO, []) == -1 and other.cells.has(far_ghost) and req.history.undos.size() == 1,
		"a step out of reach is not undone")
	other.cells.erase(far_ghost)
	req.history.undos.clear()


func _test_requests_far_water() -> void:
	var far_rain: Dictionary = p[0].placed.put("tools:rain_catcher", Vector3i(30, 2, 30))
	far_rain.water = 100.0
	a.vitals.water = 10.0
	_check(req._rule(Protocol.PROP_DRINK, [far_rain.cell]) == false and far_rain.water == 100.0 and req._rule(Protocol.PROP_DRINK, ["x"]) == null
		and req._rule(Protocol.PROP_DRINK, [sign.cell]) == false and req.PACED.has(Protocol.PROP_DRINK),
		"no drink from a rain catcher out of reach, of a cell that is none or of a thing that is no catcher; drinking takes the hands' time")
	var far_well: Dictionary = p[0].placed.put("tools:well", Vector3i(34, 2, 34))
	a.give("tools:bucket", 1)
	_check(not far_well.is_empty() and req._rule(Protocol.PROP_DRINK, [far_well.cell]) == false and a.vitals.water == 10.0,
		"no drawing from a well out of reach")
	# The water itself, asked for by a tap (decision 293): drunk only as far as the hands reach.
	var world: WorldData = p[0].world
	var held: Array = a.hands.duplicate()
	a.hands = ["", ""]
	for spec: Array in [[Vector3i(2, 0, 0), true], [Vector3i(4, 0, 0), false], [Vector3i(14, 0, 14), false]]:
		var pool: Vector3i = a.feet() + spec[0] + Vector3i.DOWN
		var was: int = world.get_cell(pool.x, pool.y, pool.z)
		world.set_cell(pool.x, pool.y, pool.z, Mat.WATER)
		a.vitals.water = 10.0
		var done: Variant = req._rule(Protocol.DIG, [pool, Vector3i.UP])
		_check(done is Dictionary and done.has("swing") == spec[1] and (a.vitals.water > 10.0) == spec[1]
			and world.get_cell(pool.x, pool.y, pool.z) == Mat.WATER, "water %s off is %s, and stays water: %s" % [spec[0], "drunk" if spec[1] else "out of reach", done])
		world.set_cell(pool.x, pool.y, pool.z, was)
	a.hands = held
	a.vitals.water = 10.0
	_check(req._rule(Protocol.GESTURE, ["dance_forever"]) == false and a.gesture == "" and req._rule(Protocol.GESTURE, [3]) == null,
		"no gesture of a name that is none, or of no name")
	_check(req._rule(Protocol.GESTURE, ["sneeze"]) == false and a.gesture == "", "no sneeze asked for: only a cold makes one (Gestures.SNEEZE)")


## Whether a player looks at the game (Presence) is a state of a short list, said seldom:
## no other name, no time that is none or far in the past, nothing but a string and a float.
func _test_requests_presence() -> void:
	_check(req._rule(Protocol.PRESENCE, ["afk_forever", 1.0]) == false and a.presence == ""
		and req._rule(Protocol.PRESENCE, ["menu"]) == null and req._rule(Protocol.PRESENCE, [1, 1.0]) == null
		and req._rule(Protocol.PRESENCE, ["menu", NAN]) == false and a.presence == "",
		"no presence of a name that is none, without its time, or with a time that is none")
	var now := Time.get_ticks_msec() / 1000.0
	_check(req._rule(Protocol.PRESENCE, ["idle", 1.0e9]) == true and a.presence == "idle"
		and a.presence_at >= now - Presence.MOST_AGO - 1.0, "a player left alone says since when, at most MOST_AGO back")
	_check(req._rule(Protocol.PRESENCE, ["idle", 70.0]) == false, "the same state again changes nothing")
	_check(req.SPARING.has(Protocol.PRESENCE), "it is told to the others near: spared")
	_check(req._rule(Protocol.PRESENCE, ["", 0.0]) == true and a.presence == "" and a.presence_at == 0.0, "and back to the game")
	Presence.lost(a, now)
	_check(a.presence == "hidden" and a.presence_at == now, "a connection lost shows the character gone from the game")
	Presence.back(a)
	_check(a.presence == "", "and coming back shows them looking")
	# The setting «Пересевать при сборе» (Protocol.RESOW): only a bool, kept on the player.
	_check(req._rule(Protocol.RESOW, ["no"]) == null and req._rule(Protocol.RESOW, []) == null and a.resow,
		"no resow switch but a bool; on until told")
	_check(req._rule(Protocol.RESOW, [false]) == true and not a.resow and req._rule(Protocol.RESOW, [true]) == true and a.resow,
		"the player turns resowing off and on")


func _test_requests_gesture() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_check(req._rule(Protocol.GESTURE, ["wave"]) == true and Gestures.now_of(a, now) == "wave", "a wave is made and lasts")
	_check(Gestures.now_of(a, now + 10.0) == "", "and is over after its time")
	req._rule(Protocol.GESTURE, ["sit"])
	_check(Gestures.now_of(a, now + 1000.0) == "sit", "one sits until they move")
	a.is_moving = true
	_check(Gestures.now_of(a, now) == "", "moving ends a gesture")
	for d: Dictionary in Gestures.DANCES:
		a.is_moving = false
		_check(req._rule(Protocol.GESTURE, [d.name]) == true and Gestures.now_of(a, now + 1000.0) == d.name and Gestures.dancing(a, now),
			"%s is danced until they move" % d.name)
	a.is_moving = true
	_check(not Gestures.dancing(a, now) and a.gesture == "", "moving ends a dance")
	_check(req._rule(Protocol.GESTURE, ["dance"]) == false and a.gesture == "", "the wheel's button of the dances is no gesture itself")
	# A thought (Gestures.THINK): the walk by itself looks for its way, seen by those near as any gesture.
	_check(req._rule(Protocol.GESTURE, ["think"]) == true and Gestures.now_of(a, now) == "think", "a thought goes on while the body walks")
	var over: float = a.gesture_until
	_check(Gestures.make(a, "think", now + 0.5) and a.gesture_until > over and Gestures.now_of(a, over) == "think",
		"told again while it goes on it lasts longer")
	_check(Gestures.now_of(a, a.gesture_until) == "", "and is over after its time")
	_check(req._rule(Protocol.GESTURE, ["whistle"]) == true and req._rule(Protocol.GESTURE, ["think"]) == false and Gestures.now_of(a, now) == "whistle",
		"it does not cut short another gesture")
	a.gesture = ""
	_check(Gestures.make(a, "think", now) and Gestures.make(a, "whistle", now) and Gestures.now_of(a, now) == "whistle", "but gives way to one")
	a.gesture = ""
	_check(Gestures.make(a, "think", now) and Gestures.sneeze(a, now) and Gestures.now_of(a, now) == "sneeze", "and to a sneeze")
	a.is_moving = false
	a.gesture = ""
	a.vitals.asleep = true
	_check(req._rule(Protocol.GESTURE, ["think"]) == false and a.gesture == "", "one asleep thinks nothing over")
	a.vitals.asleep = false
	# A bird call (Gestures.BIRD_CALL) is blown only with one in the hand.
	var blown: float = a.whistling_until
	_check(req._rule(Protocol.GESTURE, ["bird_call"]) == false and a.gesture == "" and a.whistling_until == blown, "no bird call is blown out of an empty hand")


## The pickup's «Не подбирать» list (Protocol.PICKUP's third value): only strings, only so many, none too long.
func _test_requests_pickup_skip() -> void:
	_check(req._rule(Protocol.PICKUP, [WorldActions.PICKUP_NONE, false, ["resources:stone"]]) == true,
		"a pickup with a list of ids not to take is done")
	_check(req._rule(Protocol.PICKUP, [WorldActions.PICKUP_NONE, false, [7]]) == null,
		"a list of anything but ids is refused")
	var many := []
	many.resize(WorldActions.PICKUP_SKIP_MAX + 1)
	many.fill("x")
	_check(req._rule(Protocol.PICKUP, [WorldActions.PICKUP_NONE, false, many]) == null, "and so is a list too long")
	_check(req._rule(Protocol.PICKUP, [WorldActions.PICKUP_NONE, false, ["x".repeat(WorldActions.PICKUP_SKIP_ID + 1)]]) == null,
		"and an id too long")


## A kite (Protocol.KITE, Kites): launched only from the hand in use that holds one the bag has, reeled in by
## the next tap; it comes down once it leaves the hand, and stays down when taken back.
func _test_requests_kite() -> void:
	a.hands = ["", ""]
	a.active = 0
	_check(req._rule(Protocol.KITE, []) == false and not a.kite_up, "no kite goes up from an empty hand")
	a.hands = ["tools:kite", ""]
	_check(req._rule(Protocol.KITE, []) == false and not a.kite_up, "nor from a hand claiming one the bag has not")
	a.inventory.add("tools:kite", 1)
	req._sparing_times.clear()
	_check(req._rule(Protocol.KITE, []) == true and Kites.up(a) and req.SPARING.has(Protocol.KITE),
		"one in the bag and the hand goes up; a launch is a sparing request")
	_check(req._rule(Protocol.KITE, []) == true and not Kites.up(a), "the next tap reels it in")
	req._rule(Protocol.KITE, [])
	a.hands = ["", ""]
	_check(not Kites.up(a), "it comes down once it leaves the hand")
	a.hands = ["tools:kite", ""]
	_check(not Kites.up(a), "and stays down taken back")
	a.hands = ["", ""]
	a.inventory.remove("tools:kite", 1)
	req._sparing_times.clear()


## A sky lantern (Protocol.SKY_LANTERN, SkyLanterns): only a slot, only one the bag holds; it takes the hands' time and is
## sparing, so nobody fills the sky of others with them.
func _test_requests_sky_lantern() -> void:
	a.hands = ["", ""]
	a.active = 0
	for bad: Array in [[], ["0"], [0.0], [0, 1], [null]]:
		_check(req._rule(Protocol.SKY_LANTERN, bad) == null, "no slot is no request: %s" % [bad])
	req._sparing_times.clear()
	for i: int in [-2, 1 << 40, -(1 << 40)]:
		_check(req._rule(Protocol.SKY_LANTERN, [i]) == null, "nor is slot %d" % i)
	_check(req._rule(Protocol.SKY_LANTERN, [-1]) == false, "nothing goes up from an empty hand")
	a.hands = ["tools:sky_lantern", ""]
	_check(req._rule(Protocol.SKY_LANTERN, [-1]) == false, "nor from a hand claiming one the bag has not")
	a.hands = ["", ""]
	_check(req.SPARING.has(Protocol.SKY_LANTERN) and req.HANDS.has(Protocol.SKY_LANTERN), "it is sparing and takes the hands")
	req._sparing_times.clear()


## A rope with a grappling hook (Protocol.ROPE_THROW, Ropes): only a cell, only from the hand in use holding one the
## bag has, only onto an edge within its length and reach; it takes the hands' time.
func _test_requests_rope() -> void:
	var w = p[0].world
	var had := {}
	for x in range(6, 11):
		for y in range(2, 6):
			had[Vector3i(x, y, 5)] = w.get_cell(x, y, 5)
			w.set_cell(x, y, 5, Mat.STONE)
	a.teleport(Vector3(8.5, 2.0, 8.5) * WorldData.CELL)
	var things: int = p[0].placed.things.size()
	a.hands = ["", ""]
	a.active = 0
	_check(req._rule(Protocol.ROPE_THROW, [Vector3i(8, 3, 5)]) == false, "no rope is thrown from an empty hand")
	a.hands = ["tools:grapple", ""]
	_check(req._rule(Protocol.ROPE_THROW, [Vector3i(8, 3, 5)]) == false, "nor from a hand claiming one the bag has not")
	a.inventory.add("tools:grapple", 1)
	_check(req._rule(Protocol.ROPE_THROW, [[8, 3, 5]]) == null and req._rule(Protocol.ROPE_THROW, []) == null
		and req._rule(Protocol.ROPE_THROW, [Vector3i(8, 3, 5), 1]) == null, "a cell that is no cell is no request")
	_check(req._rule(Protocol.ROPE_THROW, [Vector3i(1000000000, 3, 5)]) == false
		and req._rule(Protocol.ROPE_THROW, [Vector3i(8, -1000000000, 5)]) == false and p[0].placed.things.size() == things,
		"a cell far off is refused, nothing hung")
	_check(req._rule(Protocol.ROPE_THROW, [Vector3i(8, 3, 5)]) == true and p[0].placed.things.size() == things + 1
		and a.inventory.count("tools:grapple") == 0 and w.ladders.has(Vector3i(8, 2, 6)) and w.ladders.has(Vector3i(8, 5, 6))
		and req.PACED.has(Protocol.ROPE_THROW), "up a cliff four high it hangs from the edge, its cells climbed; it takes the hands' time")
	var e: Dictionary = p[0].placed.things[-1]
	_check(req._rule(Protocol.PROP_TAKE, [e.cell]) == true and a.inventory.count("tools:grapple") == 1 and not w.ladders.has(Vector3i(8, 2, 6)),
		"a tap takes it back into the bag")
	a.hands = ["", ""]
	a.inventory.remove("tools:grapple", 1)
	for c: Vector3i in had:
		w.set_cell(c.x, c.y, c.z, had[c])


## A weapon drawn (Protocol.DRAW, SHOOT): the server times the draw itself, so a shot claims no strength; only a
## weapon that shoots in the hand and the bag is drawn, a shot's aim must be a finite point.
func _test_requests_draw() -> void:
	a.hands = ["tools:wooden_bow", ""]
	a.active = 0
	req._sparing_times.clear()
	_check(req._rule(Protocol.DRAW, [true]) == false and not is_finite(a.draw_from), "no bow drawn the bag has not")
	a.inventory.add("tools:wooden_bow", 1)
	_check(req._rule(Protocol.DRAW, [true]) == true and is_finite(a.draw_from) and req.SPARING.has(Protocol.DRAW),
		"one in the bag is drawn, from the server's own clock; a draw is a sparing request")
	_check(req._rule(Protocol.DRAW, ["1.0"]) == null and req._rule(Protocol.SHOOT, [Vector3.INF]) == null
		and req._rule(Protocol.SHOOT, [1.0]) == null, "a draw is only on or off, a shot's aim only a finite point")
	_check(req._rule(Protocol.DRAW, [false]) == true and not is_finite(a.draw_from), "put down unshot")
	_check(ActionsFight.draw_share(a, Items.get_item("tools:wooden_bow")) == 0.0 and req.PACED.has(Protocol.SHOOT),
		"a shot never drawn is as weak as a quick press, and paced as any swing")
	a.inventory.remove("tools:wooden_bow", 1)
	# A sword held on gathers its blow (ActionsFight.drawn_blow); a working tool does not.
	req._sparing_times.clear()
	a.hands = ["tools:iron_sword", ""]
	a.inventory.add("tools:iron_sword", 1)
	_check(req._rule(Protocol.DRAW, [true]) == true and is_finite(a.draw_from), "a sword is held on for a stronger blow")
	a.inventory.remove("tools:iron_sword", 1)
	a.hands = ["tools:stone_axe", ""]
	a.inventory.add("tools:stone_axe", 1)
	_check(req._rule(Protocol.DRAW, [true]) == false and not is_finite(a.draw_from), "an axe is not")
	a.inventory.remove("tools:stone_axe", 1)
	a.hands = ["", ""]
	req._sparing_times.clear()


## A shield (Protocol.GUARD): only one in the hand and in the bag is raised, by a yes or no; the work of the hands is none
## while it is up (Guards; what it takes of a blow: shield_test).
func _test_requests_guard() -> void:
	a.hands = ["", "tools:wooden_shield"]
	_check(req._rule(Protocol.GUARD, [true]) == false and a.guard == "", "no shield is raised the bag has not")
	a.inventory.add("tools:wooden_shield", 1)
	_check(req._rule(Protocol.GUARD, [1]) == null and req._rule(Protocol.GUARD, [true, true]) == null, "it is only on or off")
	_check(req._rule(Protocol.GUARD, [true]) == true and a.guard != "", "one in the bag is")
	_check(req._do(Protocol.GATHER, [{}]) == false and req._do(Protocol.DRAW, [true]) == false, "the hands do nothing else meanwhile")
	_check(req._rule(Protocol.GUARD, [false]) == true and a.guard == "" and not req.WHILE_DEAD.has(Protocol.GUARD), "lowered")
	a.inventory.remove("tools:wooden_shield", 1)
	a.hands = ["", ""]
	req._sparing_times.clear()


## A dash (Protocol.DASH): only a finite way, not twice in a row, not without the strength; its speed is the server's own,
## however long the way told is.
func _test_requests_dash() -> void:
	a.dashed_at = -INF
	a.vitals.stamina = 100.0
	_check(req._rule(Protocol.DASH, [1]) == null and req._rule(Protocol.DASH, [Vector2.RIGHT, 1]) == null, "a dash is only a way")
	_check(req._rule(Protocol.DASH, [Vector2(NAN, 0.0)]) == false and req._rule(Protocol.DASH, [Vector2(INF, 1.0)]) == false
		and req._rule(Protocol.DASH, [Vector2.ZERO]) == false and a.vitals.stamina == 100.0, "a finite one that leads somewhere")
	_check(req._rule(Protocol.DASH, [Vector2(1e6, 0.0)]) == true and a.body.shove.length() <= Dashes.SPEED + 0.01, "as fast as any other")
	_check(a.vitals.stamina < 100.0 and req._rule(Protocol.DASH, [Vector2.RIGHT]) == false, "it costs strength, and not at once again")
	a.dashed_at = -INF
	a.vitals.stamina = 0.0
	_check(req._rule(Protocol.DASH, [Vector2.RIGHT]) == false and not req.WHILE_DEAD.has(Protocol.DASH), "without the strength there is none")
	a.vitals.stamina = 100.0
	a.body.shove = Vector2.ZERO
	a.body.velocity_y = 0.0


## A bell (Protocol.PROP_RING): only a cell, only one in reach, not again while it still sounds;
## told to the players within its reach, with its mark on the minimap for the ringer and their team.
func _test_requests_bell() -> void:
	var bell: Dictionary = p[0].placed.put("tools:bell", Vector3i(6, 2, 8))
	var far_bell: Dictionary = p[0].placed.put("tools:bell", Vector3i(28, 2, 20))
	_check(Placed.is_bell(bell) and not Placed.is_bell(sign), "a bell is a bell, a sign is not")
	host.link.flush()
	_check(req._rule(Protocol.PROP_RING, ["x"]) == null and req._rule(Protocol.PROP_RING, [far_bell.cell]) == false
		and req._rule(Protocol.PROP_RING, [sign.cell]) == false, "no bell rings for a cell that is no cell, out of reach or no bell")
	_check(req._rule(Protocol.PROP_RING, [bell.cell]) == true, "a bell in reach rings")
	var told := []
	for b: PackedByteArray in host.link.flush():
		var msg := Protocol.decode(b)
		if msg.size() == 2 and msg[0] == Protocol.RANG:
			told.append(msg[1])
	_check(told.size() == 1 and told[0][0] == p[0].placed.center(bell) and told[0][2] == 60.0,
		"its ringer hears it and sees it on the minimap for its bell.call: %s" % [told])
	_check(req._rule(Protocol.PROP_RING, [bell.cell]) == false, "not again while it still sounds")
	_check(req.SPARING.has(Protocol.PROP_RING), "bells rung over and over are spared, told far")


## Collectible cards (decision 253): nothing comes out of the album that is not in it, nor is put together of too little;
## with a full bag a card stays in the album; a hung card's text, which says what it is, is nobody's to write.
func _test_requests_album() -> void:
	var item := CardThings.item()
	a.album.add_parts("core:owl", 3, 0)
	_check(req._rule(Protocol.ALBUM_MAKE, ["core:owl", 0]) == 0 and req._rule(Protocol.ALBUM_MAKE, ["core:owl", -1]) == 0
		and req._rule(Protocol.ALBUM_MAKE, ["core:owl", 1 << 40]) == 0 and req._rule(Protocol.ALBUM_MAKE, ["nobody:here", 0]) == 0
		and req._rule(Protocol.ALBUM_TAKE, ["core:owl", 4]) == false and req._rule(Protocol.ALBUM_TAKE, ["core:owl", -7]) == false
		and req._rule(Protocol.ALBUM_WILD, ["core:owl"]) == false and a.inventory.count(item) == 0,
		"no card is put together of three parts, none taken out that is not there")
	a.album.add_parts("core:owl", 1, 0)
	a.album.make("core:owl", 0)
	var slots: Array = a.inventory.slots.duplicate(true)
	for i in a.inventory.slots.size():
		a.inventory.slots[i] = Inventory.stack("resources:stone", 1 << 10)
	_check(req._rule(Protocol.ALBUM_TAKE, ["core:owl", 0]) == false and a.album.count("core:owl", 0) == 1, "with a full bag the card stays in the album")
	_check(req._rule(Protocol.ALBUM_PUT, [0]) == false and req._rule(Protocol.ALBUM_PUT, [-1]) == null
		and req._rule(Protocol.ALBUM_PUT, [9999]) == null, "only a card goes into it")
	a.inventory.slots = slots
	var cell := Vector3i((a.position / WorldData.CELL).floor()) + Vector3i(1, 0, 0)
	var hung: Dictionary = host.session.placed.put(item, cell, {"text": "core:owl|0"})
	_check(hung.get("text", "") == "core:owl|0", "a card hung keeps what it is: %s" % [hung])
	req._rule(Protocol.SIGN_WRITE, [cell, "core:owl|4"])
	req._rule(Protocol.PAINT, [cell, "core:owl|4"])
	req._rule(Protocol.REDYE_THING, [cell, "plants:dye_red"])
	_check(host.session.placed.at(cell).get("text", "") == "core:owl|0", "and no request makes it a richer one")
	host.session.placed.take_away(hung)


## Music (decision 210): a melody saved only into a place the player has or as a new one
## past the last, up to Melody.MOST_MELODIES, and as Melody.clean keeps it (no junk, no notes
## past its end, a name cut); deleted only when there; played only with an instrument in
## the hand, a melody that has notes and a step inside it; live keys paced, at most
## Music.MOST_KEYS held, let go only when held; no joining nobody, oneself or one too far;
## the saving, deleting, playing, joining and stopping spared.
func _test_requests_music() -> void:
	var music = host.session.music
	var count := Music.mine(a).size()
	_check(req._rule(Protocol.MELODY_SAVE, [count + 1, {}]) == false and req._rule(Protocol.MELODY_SAVE, [-1, {}]) == false
		and req._rule(Protocol.MELODY_SAVE, ["x", {}]) == null and req._rule(Protocol.MELODY_SAVE, [0, "x"]) == null,
		"no melody saved into a place that is none or of no melody")
	var junk := {"title": "a".repeat(400), "beat": 99.0, "steps": 100000, "tracks": {"main": [[0, 3, 2], [0, 3, 2], [-4, 1, 1],
		[2000, 1, 1], ["x", 1, 1], [5, 99, 1], [6, 2, 100000], [7, 4, 1, 1, 2, 9], [8, 5, 1, "x"]], "trumpet": [[0, 1, 1]], "drum": "boom"}}
	_check(req._rule(Protocol.MELODY_SAVE, [count, junk]) == true and a.melodies.size() == count + 1,
		"a melody saved past the last is a new one")
	for odd: float in [NAN, INF, -INF]:
		var m: Dictionary = Melody.clean({"beat": odd, "steps": odd, "tracks": {"main": [[0, odd, 1], [odd, 1, 1], [0, 1, odd]]}})
		_check(m.beat == 0.25 and JSON.parse_string(JSON.stringify(m)) is Dictionary,
			"a pace that is no number is the usual one, and the save with the melody reads again: %s" % [m])
	var kept: Dictionary = a.melodies[count]
	_check(kept.steps == Melody.MOST_STEPS and kept.beat == Melody.SLOWEST and kept.title.length() <= Melody.MOST_KEY
		and kept.tracks.keys() == ["main"] and kept.tracks.main == [[0, 3, 2], [6, 2, Melody.MOST_STEPS - 6]],
		"what is kept is cleaned: its bounds, known tracks, notes inside it and not doubled: %s" % [kept])
	_check(a.melodies[0].title == "[tools.melodies.ode_to_joy]", "the others keep the bundles' presets")
	var full: Array = a.melodies.duplicate()
	while a.melodies.size() < Melody.MOST_MELODIES:
		a.melodies.append(kept)
	_check(music.save(a, Melody.MOST_MELODIES, kept) == false, "no more than %d melodies" % Melody.MOST_MELODIES)
	a.melodies = full
	# Notes: a melody cut at MOST_MELODY_NOTES in all its tracks, a player's at MOST_KEPT_NOTES in all.
	var big := {"title": "", "beat": 0.25, "steps": Melody.MOST_STEPS, "tracks": {}}
	for t: String in Melody.TRACKS:
		var notes := []
		for i in Melody.MOST_NOTES:
			notes.append([i % Melody.MOST_STEPS, i / Melody.MOST_STEPS, 1])
		big.tracks[t] = notes
	_check(Melody.count(Melody.clean(big)) == Melody.MOST_MELODY_NOTES, "a melody keeps %d notes at most" % Melody.MOST_MELODY_NOTES)
	var before: Array = a.melodies.duplicate()
	var saved := 0
	while saved < 10 and music.save(a, a.melodies.size(), big):
		saved += 1
	var all := 0
	for m: Dictionary in a.melodies:
		all += Melody.count(m)
	_check(saved < 10 and all <= Melody.MOST_KEPT_NOTES, "a player keeps %d notes at most: %d" % [Melody.MOST_KEPT_NOTES, all])
	a.melodies = before
	_check(req._rule(Protocol.MELODY_DELETE, [count + 1]) == false and req._rule(Protocol.MELODY_DELETE, [-1]) == false
		and req._rule(Protocol.MELODY_DELETE, ["x"]) == null, "no melody deleted that is none")
	req._sparing_times.clear()
	_check(req._rule(Protocol.MELODY_DELETE, [count]) == true and a.melodies.size() == count, "a melody is deleted")
	a.hands = ["", ""]
	_check(req._rule(Protocol.PLAY_MELODY, [0, 0]) == false and req._rule(Protocol.PLAY_NOTE, [3, true]) == false,
		"nothing plays with no instrument in the hand")
	a.inventory.add("tools:pipe", 1)
	a.hands = ["tools:pipe", ""]
	a.active = 0
	_check(req._rule(Protocol.PLAY_MELODY, [count, 0]) == false and req._rule(Protocol.PLAY_MELODY, [0, 100000]) == false
		and req._rule(Protocol.PLAY_MELODY, [0, -1]) == false and req._rule(Protocol.PLAY_MELODY, [0]) == null
		and req._rule(Protocol.PLAY_NOTE, [Melody.HIGHEST_SEMI + 1, true]) == false
		and req._rule(Protocol.PLAY_NOTE, [Melody.LOWEST_SEMI - 1, true]) == false and req._rule(Protocol.PLAY_NOTE, [3]) == null,
		"no melody, step or key out of bounds")
	_check(req._rule(Protocol.PLAY_NOTE, [Melody.LOWEST_SEMI, true]) == true
		and req._rule(Protocol.PLAY_NOTE, [Melody.LOWEST_SEMI, false]) == true, "the lowest key of the pipe plays")
	a.inventory.add("tools:drum", 1)
	a.hands = ["tools:drum", ""]
	_check(req._rule(Protocol.PLAY_NOTE, [-1, true]) == false and req._rule(Protocol.PLAY_NOTE, [25, true]) == false
		and req._rule(Protocol.PLAY_NOTE, [24, true]) == true and req._rule(Protocol.PLAY_NOTE, [24, false]) == true,
		"a drum keeps to its own keys (lowest, highest)")
	a.inventory.remove("tools:drum", 1)
	a.hands = ["tools:pipe", ""]
	req._sparing_times.clear()
	req._rule(Protocol.MELODY_SAVE, [count, Melody.blank()])
	_check(req._rule(Protocol.PLAY_MELODY, [count, 0]) == false, "an empty melody does not play")
	_check(req._rule(Protocol.PLAY_NOTE, [5, false]) == false, "a key not held is not let go")
	music.playing[a.id] = {"item": "tools:pipe", "melody": Melody.blank(), "part": "main", "since": 0.0, "lead": 987654}
	_check(req._rule(Protocol.PLAY_NOTE, [5, true]) == false, "no live key while playing along with another's melody")
	music.playing.erase(a.id)
	music._notes.erase(a.id)
	var held := 0
	for i in 20:
		if req._rule(Protocol.PLAY_NOTE, [i, true]) == true:
			held += 1
	_check(held == Music.MOST_KEYS, "at most %d keys held at once: %d" % [Music.MOST_KEYS, held])
	var notes := held
	for i in 40:
		req._rule(Protocol.PLAY_NOTE, [i % Music.MOST_KEYS, false])
		if req._rule(Protocol.PLAY_NOTE, [i % Music.MOST_KEYS, true]) == true:
			notes += 1
	_check(notes == Music.NOTES_A_SECOND, "live keys are paced: %d struck at once" % notes)
	req._sparing_times.clear()
	_check(req._rule(Protocol.PLAY_MELODY, [0, 0]) == true and music.playing.has(a.id), "a melody plays")
	_check(req._rule(Protocol.PLAY_JOIN, [a.id]) == false and req._rule(Protocol.PLAY_JOIN, [987654]) == false,
		"nobody joins themself or nobody")
	_check(req._rule(Protocol.PLAY_STOP, []) == true and not music.playing.has(a.id)
		and req._rule(Protocol.PLAY_STOP, []) == false, "it stops, once")
	_check(req.SPARING.has(Protocol.TEAM_INVITE) and req.SPARING.has(Protocol.TEAM_NEAR_ONLY),
		"invitations, which reach anyone in the world, are spared, and so is the switch of whom from")
	_check(req._rule(Protocol.TEAM_NEAR_ONLY, ["yes"]) == null, "the switch takes only a bool")
	# The team's marks (queue 2ж item 5): a call and the markers shown are spared, of the right shape only.
	_check(req.SPARING.has(Protocol.CALL_HERE) and req.SPARING.has(Protocol.MARKS_SHARE), "calls and shown markers are spared")
	_check(req._rule(Protocol.CALL_HERE, [Vector3(1, 2, 3)]) == null and req._rule(Protocol.CALL_HERE, [Vector2i(1 << 30, 0)]) == null,
		"a call takes a column within the world's reach only")
	_check(req._rule(Protocol.CALL_HERE, [Vector2i(3, 4)]) == false, "and one in no team calls no one")
	var many := []
	for i in 65:
		many.append([i, i, 0, "", ""])
	_check(req._rule(Protocol.MARKS_SHARE, [many]) == null and req._rule(Protocol.MARKS_SHARE, ["x"]) == null,
		"shown markers come as a list of 64 at most")
	# The explored map passed to a teammate near (backlog 2к item 7): of the right shape only, not by the dead; the
	# bytes are only passed on (the rest in territory_test).
	_check(req._rule(Protocol.MAP_PIECE, ["2", Vector2i.ZERO, PackedByteArray([1])]) == null
		and req._rule(Protocol.MAP_PIECE, [2, Vector2i(1 << 21, 0), PackedByteArray([1])]) == null
		and req._rule(Protocol.MAP_PIECE, [2, Vector2i.ZERO, [1]]) == null, "a piece of the map comes in the right shape only")
	_check(req._rule(Protocol.MAP_PIECE, [2, Vector3i(0, 16, 0), PackedByteArray([1])]) == null
		and req._rule(Protocol.MAP_PIECE, [2, Vector3i(0, -1, 0), PackedByteArray([1])]) == null
		and req._rule(Protocol.MAP_PIECE, [2, Vector3i(0, 0, 1 << 21), PackedByteArray([1])]) == null,
		"a piece of the caves' map (2к item 9) only of a band there and within bounds")
	_check(req._rule(Protocol.MAP_PIECE, [987654, Vector2i.ZERO, PackedByteArray([1])]) == false
		and req._rule(Protocol.MAP_PIECE, [987654, Vector3i(0, 2, 0), PackedByteArray([1])]) == false, "and to a player there")
	_check(not req.WHILE_DEAD.has(Protocol.MAP_PIECE), "the dead pass no map")
	for k in [Protocol.MELODY_SAVE, Protocol.MELODY_DELETE, Protocol.PLAY_MELODY, Protocol.PLAY_JOIN, Protocol.PLAY_STOP]:
		_check(req.SPARING.has(k), "%s asked over and over is spared" % k)
	var told: Variant = req._rule(Protocol.TIME, [])
	_check(told is float and absf(float(told) - Time.get_ticks_msec() / 1000.0) < 0.1,
		"the server's clock is told, as its melodies are timed: %s" % [told])
	_check(req.ping == -1.0 and [["0.1"], [1], [-0.1], [NAN], [0.1, 0.1], [[0.1]], [null]].all(func(args: Array) -> bool:
		return req._rule(Protocol.TIME, args) == null) and req.ping == -1.0, "but not to a question that does not fit")
	_check(req._rule(Protocol.TIME, [0.12]) is float and req.ping == 0.12 and req._rule(Protocol.TIME, [INF]) is float and req.ping == Protocol.PING_MOST,
		"the ping a game says with it is kept for the host, at most %d s of it: %s" % [Protocol.PING_MOST, req.ping])
	_check(req.WHILE_DEAD.has(Protocol.TIME) and not req.SPARING.has(Protocol.TIME) and not req.PACED.has(Protocol.TIME),
		"the clock is told to the dead too, and costs no hands' time")
	a.inventory.remove("tools:pipe", 1)
	a.hands = ["", ""]
	req._sparing_times.clear()


## Work in a group (Crews): nobody joins themself, nobody or by a number that is no number;
## asked over and over it is spared; one's own work ends one's help; a swing of work others
## may join is told to the group and comes back without its mark, a tree down breaks it up.
func _test_requests_crew() -> void:
	var crews = host.session.crews
	_check(req._rule(Protocol.CREW_JOIN, [a.id]) == false and req._rule(Protocol.CREW_JOIN, [987654]) == false,
		"nobody joins the work of themself or of nobody")
	_check(req._rule(Protocol.CREW_JOIN, ["1"]) == null, "nor of a number that is no number")
	_check(req.SPARING.has(Protocol.CREW_JOIN), "joining asked over and over is spared")
	crews.helps[a.id] = 987654
	req._owed = 0.0
	req._do(Protocol.FRONT, [99])
	_check(not crews.helps.has(a.id), "work of one's own ends one's help to another")
	var out := {"crew": "chop", "swing": 0.9, "time": 0.9, "at": a.position, "felled": false}
	req._crewed(out)
	_check(not out.has("crew") and is_equal_approx(out.swing, 0.9) and crews.works.get(a.id, {}).get("kind", "") == "chop",
		"a swing alone keeps its time, its work may be joined, its mark is not sent")
	out = {"crew": "chop", "swing": 0.9, "time": 0.9, "at": a.position, "felled": true}
	req._crewed(out)
	_check(not crews.works.has(a.id), "the tree down: the work is over")
	out = {"crew": "build", "swing": 0.3, "time": 0.3, "at": a.position, "placed": 1, "taught": 1.0}
	req._crewed(out)
	_check(not out.has("taught") and out.placed == 1, "what a block built teaches the helpers is not sent")


## A tame animal asked by its number (ActionsTame.ask): a request of another shape is refused; a wild one,
## another's, one out of the hand's or the voice's reach, one there is not and a word unknown bring nothing;
## it costs the hands' time as any work, and the dead ask nothing.
func _test_requests_tend() -> void:
	_check(req._rule(Protocol.TEND, ["1", "take"]) == null and req._rule(Protocol.TEND, [1]) == null
		and req._rule(Protocol.TEND, [1, 2]) == null and req._rule(Protocol.TEND, [1, "take", 3]) == null,
		"an animal asked by a number that is no number, or without a word, is refused")
	_check(req._rule(Protocol.TEND, [987654, "take"]) == {} and req._rule(Protocol.TEND, [-1, "stay"]) == {},
		"one there is not is asked nothing")
	var life = host.session.wildlife
	var hare = life.release("animals:rabbit", a.position + Vector3(0.6, 0.0, 0.0), a.id + 1)
	var hands: Array = a.hands.duplicate()
	var food: String = AiRules.SPECIES["animals:rabbit"].tame_food[0]
	a.inventory.add(food, 2)
	a.hands = [food, ""]
	a.active = 0
	var bag: Dictionary = a.inventory.to_dict()
	for what: String in ["hand", "stroke", "stay", "follow", "take", "search", "drive"]:
		_check(req._rule(Protocol.TEND, [hare.id, what]) == {}, "another's animal does not «%s»" % what)
	hare.owner = -1
	_check(req._rule(Protocol.TEND, [hare.id, "take"]) == {} and req._rule(Protocol.TEND, [hare.id, "stay"]) == {},
		"nor does a wild one")
	hare.owner = a.id
	_check(req._rule(Protocol.TEND, [hare.id, "kill"]) == {} and req._rule(Protocol.TEND, [hare.id, ""]) == {}, "a word unknown does nothing")
	hare.pos = a.position + Vector3(6.0, 0.0, 0.0)
	_check(req._rule(Protocol.TEND, [hare.id, "take"]) == {} and req._rule(Protocol.TEND, [hare.id, "stroke"]) == {}
		and req._rule(Protocol.TEND, [hare.id, "hand"]) == {}, "one's own is not taken, stroked or fed out of the hand's reach")
	hare.pos = a.position + Vector3(40.0, 0.0, 0.0)
	_check(req._rule(Protocol.TEND, [hare.id, "stay"]) == {}, "nor called out of the voice's")
	_check(not hare.gone and hare.owner == a.id and not hare.stay.is_finite() and a.inventory.to_dict() == bag,
		"and nothing came of any of it")
	hare.pos = a.position + Vector3(0.6, 0.0, 0.0)
	a.hands = ["", ""]
	_check(req._rule(Protocol.TEND, [hare.id, "hand"]) == {}, "an empty hand has nothing to give")
	# What the hand names must be in the bag (Character.held).
	a.inventory.remove(food, 2)
	a.hands = [food, ""]
	_check(req._rule(Protocol.TEND, [hare.id, "hand"]) == {} and a.inventory.count(food) == 0, "nor one that names food it does not hold")
	a.hands = hands
	_check(req.PACED.has(Protocol.TEND) and not req.WHILE_DEAD.has(Protocol.TEND), "it takes the hands' time, and the dead ask nothing")
	life._remove(hare)


## A tame animal is named by its owner's team alone, in reach of the voice, by a short word that is no key.
func _test_requests_name_animal() -> void:
	var life = host.session.wildlife
	var hare = life.release("animals:rabbit", a.position + Vector3(0.6, 0.0, 0.0), a.id + 1)
	hare.name = "Rex"
	_check(req._rule(Protocol.NAME_ANIMAL, ["1", "x"]) == null and req._rule(Protocol.NAME_ANIMAL, [hare.id, 5]) == null
		and req._rule(Protocol.NAME_ANIMAL, [hare.id]) == null and req._rule(Protocol.NAME_ANIMAL, [hare.id, "x".repeat(5000)]) == null,
		"a naming of another shape or as long as a book is refused")
	_check(req._rule(Protocol.NAME_ANIMAL, [hare.id, "Mine"]) == false and req._rule(Protocol.NAME_ANIMAL, [987654, "Mine"]) == false and hare.name == "Rex",
		"another's animal is not named, nor one there is not")
	hare.owner = -1
	_check(req._rule(Protocol.NAME_ANIMAL, [hare.id, "Mine"]) == false and hare.name == "Rex", "nor a wild one")
	hare.owner = a.id
	hare.pos = a.position + Vector3(40.0, 0.0, 0.0)
	_check(req._rule(Protocol.NAME_ANIMAL, [hare.id, "Mine"]) == false and hare.name == "Rex", "nor one's own out of the voice's reach")
	hare.pos = a.position + Vector3(0.6, 0.0, 0.0)
	_check(req._rule(Protocol.NAME_ANIMAL, [hare.id, "[bag_is_full]|;\n\u001c0 0 0"]) == true and not hare.name.contains("[") and not hare.name.contains("|")
		and not hare.name.contains(";") and not hare.name.contains("\u001c") and hare.name.length() <= 16, "a name is no key and breaks no text: «%s»" % hare.name)
	_check(req.SPARING.has(Protocol.NAME_ANIMAL) and not req.WHILE_DEAD.has(Protocol.NAME_ANIMAL), "naming over and over is spared, and the dead name none")
	life._remove(hare)


## Duels (Duels): nobody challenges themself or nobody, nor answers a challenge never made, nor by a
## number that is no number; out of a duel nothing is given up; a challenge asked over and over is
## spared, and the dead challenge nobody.
func _test_requests_duel() -> void:
	_check(req._rule(Protocol.DUEL_ASK, [a.id]) == false and req._rule(Protocol.DUEL_ASK, [987654]) == false,
		"nobody challenges themself or nobody to a duel")
	_check(req._rule(Protocol.DUEL_ASK, ["1"]) == null and req._rule(Protocol.DUEL_ANSWER, [1]) == null
		and req._rule(Protocol.DUEL_YIELD, [1]) == null, "nor by a number that is no number, nor answers without a yes or no")
	_check(req._rule(Protocol.DUEL_ANSWER, [987654, true]) == false, "a challenge never made is not answered")
	_check(req._rule(Protocol.DUEL_YIELD, []) == false, "out of a duel nothing is given up")
	_check(req.SPARING.has(Protocol.DUEL_ASK) and not req.WHILE_DEAD.has(Protocol.DUEL_ASK),
		"challenging over and over is spared, and the dead challenge nobody")
	req.may_cheat = false
	_check(req._rule(Protocol.DUEL_BOT, [0]) == false and req.session.duel_bots == null and req.SPARING.has(Protocol.DUEL_BOT)
		and not req.WHILE_DEAD.has(Protocol.DUEL_BOT), "one who may not cheat calls no rival of the server's")


## What waits at home (HomeChores): nothing is told with a question of another shape; asked over and over it is spared, as it
## looks over a whole land; and the eggs on another's land and another's hungry animals are told to nobody but them.
func _test_requests_home_chores() -> void:
	_check(req._rule(Protocol.HOME_CHORES, [a.id]) == null and req._rule(Protocol.HOME_CHORES, [{}]) == null, "nobody asks after another's home")
	_check(req.SPARING.has(Protocol.HOME_CHORES) and not req.WHILE_DEAD.has(Protocol.HOME_CHORES), "asked over and over it is spared")
	var p := _by_a_border()
	var s: Session = p[0]
	var nest: Dictionary = s.placed.put("animals:nest", Vector3i(20, 2, 20), {"by": p[3]})
	nest.items.add("animals:egg", 3)
	_check(p[1]._rule(Protocol.HOME_CHORES, []) == [], "a stranger by the border is told nothing of the nest across it")
	s.territory.claims[s.territory.claims.keys()[0]].by = p[2].id
	var told: Variant = p[1]._rule(Protocol.HOME_CHORES, [])
	_check(told is Array and told.size() == 1 and told[0].id == "animals:egg", "the land's own player is: %s" % [told])


## The list of what a team needs (Errands): an ask of another shape is refused, one said over and over is spared, and a
## stranger neither ticks nor takes off a line by its number; nor does a line's number tell what another's chests hold.
func _test_requests_errands() -> void:
	for bad: Array in [[Protocol.ERRAND_ASK, []], [Protocol.ERRAND_ASK, ["x"]], [Protocol.ERRAND_SAY, [4]], [Protocol.ERRAND_TICK, [1]],
			[Protocol.ERRAND_TICK, ["1", true]], [Protocol.ERRAND_DROP, [1.0]], [Protocol.ERRAND_DROP, []]]:
		_check(req._rule(bad[0], bad[1]) == null, "no ask of needs is %s" % [bad])
	for kind: String in [Protocol.ERRAND_ASK, Protocol.ERRAND_SAY, Protocol.ERRAND_TICK, Protocol.ERRAND_DROP]:
		_check(req.SPARING.has(kind) and not req.WHILE_DEAD.has(kind), "%s over and over is spared" % kind)
	var p := _by_a_border()
	var s: Session = p[0]
	# (One with no number in the world has no list.)
	p[2].id = 5
	var chest := ""
	for id: String in Items.IDS:
		if chest == "" and Items.is_chest(id):
			chest = id
	var e: Dictionary = s.placed.put(chest, Vector3i(20, 2, 20), {"by": p[3]})
	e.items.add("materials:planks", 30)
	_check(p[1]._rule(Protocol.ERRAND_ASK, [[["materials:planks", 9999]]]) == true and s.errands.view(p[2].id)[0][4] == 0,
		"what a stranger's chest holds is not told: %s" % [s.errands.view(p[2].id)])
	_check(p[1]._rule(Protocol.ERRAND_SAY, ["a\nb" + "x".repeat(500)]) == true and not s.errands.view(p[2].id)[1][2].contains("\n")
		and s.errands.view(p[2].id)[1][2].length() <= s.errands.WORDS, "an errand's words are cleaned and cut")
	s.errands.lists[-p[3]] = [{"id": 900, "item": "", "text": "theirs", "asks": [[p[3], "", 0]], "have": 0, "done": false}]
	_check(p[1]._rule(Protocol.ERRAND_TICK, [900, true]) == false and p[1]._rule(Protocol.ERRAND_DROP, [900]) == false
		and s.errands.lists[-p[3]].size() == 1, "another's line is neither ticked nor taken off")


## A thanks for another's thing (Thanks): said once, in the hand's reach, for no thing of one's own, nobody's or none; only
## one's own thanks are read.
func _test_requests_thank() -> void:
	var placed = host.session.placed
	var thanks = host.session.thanks
	var at := Vector3i((a.position / WorldData.CELL).floor()) + Vector3i(-1, 0, -1)
	var e: Dictionary = placed.put("tools:stool", at, {"by": a.id})
	_check(req._rule(Protocol.THANK, ["x"]) == null and req._rule(Protocol.THANK, []) == null and req._rule(Protocol.THANKS_READ, ["1"]) == null
		and req._rule(Protocol.THANKS_READ, []) == null, "a thanks of another shape is refused")
	_check(req._rule(Protocol.THANK, [e.key]) == false, "nobody thanks themself")
	e.by = 0
	_check(req._rule(Protocol.THANK, [e.key]) == false, "nor nobody")
	e.by = a.id + 1
	var far: Dictionary = placed.put("tools:stool", at + Vector3i(20, 0, 0), {"by": a.id + 1})
	_check(req._rule(Protocol.THANK, [far.key]) == false and thanks.given.is_empty(), "nor out of the hand's reach")
	placed._remove(far)
	_check(req._rule(Protocol.THANK, [e.key]) == true and req._rule(Protocol.THANK, [e.key]) == false and thanks.given.size() == 1,
		"another is thanked, once")
	_check(req._rule(Protocol.THANKS_READ, [1 << 40]) == false and thanks.given[0].new, "what was said to another is not marked as read")
	_check(req.SPARING.has(Protocol.THANK) and not req.WHILE_DEAD.has(Protocol.THANK), "thanking over and over is spared, and the dead thank nobody")
	thanks.from_saved(null)
	placed._remove(e)


## The names of the land (PlaceNames): only the form the player is at and has reached is named, once, with a short clean name,
## three times a game day; another's name is not mended, and taken off by the host alone.
func _test_requests_names() -> void:
	var names = host.session.place_names
	var may: bool = req.may_host
	var f := Landforms.Form.new()
	f.kind = "mountain"
	f.cell = Vector2i(8, 8)
	f.across = 4
	f.bits = PackedByteArray([255, 255])
	names.here.erase(a)
	_check(req._rule(Protocol.NAME_PLACE, ["mountain", Vector2i(8, 8)]) == null and req._rule(Protocol.NAME_PLACE, [1, Vector2i(8, 8), "x"]) == null
		and req._rule(Protocol.NAME_PLACE, ["mountain", Vector3i(8, 8, 8), "x"]) == null and req._rule(Protocol.UNNAME_PLACE, ["mountain"]) == null,
		"a name of the land of another shape is refused")
	_check(req._rule(Protocol.NAME_PLACE, ["mountain", f.cell, "Far"]) == false, "nobody names what they are not at")
	names.here[a] = [[f, false]]
	_check(req._rule(Protocol.NAME_PLACE, ["mountain", f.cell, "Low"]) == false, "nor a mountain from its foot")
	names.here[a] = [[f, true]]
	_check(req._rule(Protocol.NAME_PLACE, ["lake", f.cell, "Other"]) == false and req._rule(Protocol.NAME_PLACE, ["mountain", Vector2i(12, 8), "Aside"]) == false
		and req._rule(Protocol.NAME_PLACE, ["mountain", f.cell, " \n "]) == false and names.given.is_empty(), "nor another form, nor with nothing")
	_check(req._rule(Protocol.NAME_PLACE, ["mountain", f.cell, "A\nB" + "x".repeat(4000)]) == true, "on its top it is named")
	var e: Dictionary = names.of_form(f)
	_check(e.name.length() <= PlaceNames.NAME_MOST and not "\n" in e.name and e.by == a.id, "with a short name on one line: " + str(e.name))
	e.by = a.id + 1
	_check(req._rule(Protocol.NAME_PLACE, ["mountain", f.cell, "Mine"]) == false and e.name != "Mine", "another's name stays")
	req.may_host = false
	_check(req._rule(Protocol.UNNAME_PLACE, ["mountain", f.cell]) == false and names.given.size() == 1, "a player takes no name off")
	req.may_host = true
	_check(req._rule(Protocol.UNNAME_PLACE, ["mountain", f.cell]) == true and names.given.is_empty(), "the host does")
	_check(req.SPARING.has(Protocol.NAME_PLACE) and req.SPARING.has(Protocol.UNNAME_PLACE) and not req.WHILE_DEAD.has(Protocol.NAME_PLACE),
		"naming over and over is spared, and the dead name nothing")
	req.may_host = may
	names.here.erase(a)


## A board for draughts and chess (BoardGames): every ask of its types, in reach, for the board's own place; a stranger moves nobody's
## pieces, a move is one the rules allow, its words no longer than a move is.
func _test_requests_board() -> void:
	var placed = host.session.placed
	var at := Vector3i((a.position / WorldData.CELL).floor()) + Vector3i(-1, 0, -1)
	var e: Dictionary = placed.put("tools:game_table", at, {"by": a.id + 1})
	var key: Vector3i = e.key
	var kinds := [Protocol.BOARD_BEGIN, Protocol.BOARD_JOIN, Protocol.BOARD_MOVE, Protocol.BOARD_SAY]
	for kind: String in kinds:
		for bad: Array in [[], ["x"], [key], [key, "0"], [key, 0, 5], [key, 0, "chess", "0", 0], [key, 0, "0", "e2e4"], [key, 0, {}]]:
			_check(req._rule(kind, bad) == null, "%s of another shape is refused: %s" % [kind, bad])
		_check(req.SPARING.has(kind) and not req.WHILE_DEAD.has(kind), "%s over and over is spared, and the dead do not play" % kind)
	var far: Dictionary = placed.put("tools:game_table", at + Vector3i(20, 0, 0), {})
	_check(req._rule(Protocol.BOARD_BEGIN, [far.key, 0, "chess", 0, 0, -1]) == false, "a board out of the hand's reach is not played at")
	placed._remove(far)
	for slot: int in [-1, 1, 1 << 40]:
		_check(req._rule(Protocol.BOARD_BEGIN, [key, slot, "chess", 0, 0, -1]) == false, "no board at place %d" % slot)
	_check(req._rule(Protocol.BOARD_BEGIN, [key, 0, "chess", 0, 0, -1]) == true, "another's table is played at by anybody")
	var others: Dictionary = placed.by_key(key).parties[0].merged({"who": [a.id + 1, a.id + 2]}, true)
	placed.set_party(placed.by_key(key), 0, others)
	_check(req._rule(Protocol.BOARD_MOVE, [key, 0, 0, "e2e4"]) == false and req._rule(Protocol.BOARD_SAY, [key, 0, "resign"]) == false
		and req._rule(Protocol.BOARD_SAY, [key, 0, "close"]) == false and req._rule(Protocol.BOARD_JOIN, [key, 0]) == false,
		"a stranger does nothing to the game of two others")
	placed.set_party(placed.by_key(key), 0, others.merged({"who": [a.id, a.id + 2]}, true))
	_check(req._rule(Protocol.BOARD_MOVE, [key, 0, 0, "x".repeat(41)]) == null and req._rule(Protocol.BOARD_MOVE, [key, 0, 0, "e2e5"]) == false
		and req._rule(Protocol.BOARD_MOVE, [key, 0, -1, "e2e4"]) == false, "nor does the player what the rules do not allow")
	_check(req._rule(Protocol.BOARD_MOVE, [key, 0, 0, "e2e4"]) == true, "a move of theirs is made")
	placed._remove(placed.by_key(key))


## Cards at a table (CardGames): every ask of its types, in reach, for a place where cards lie; who does not play neither plays a card nor
## learns one, a player learns their own hand alone, and what the thing says of the party holds nobody's cards.
func _test_requests_cards() -> void:
	var placed = host.session.placed
	var at := Vector3i((a.position / WorldData.CELL).floor()) + Vector3i(-1, 0, -1)
	var e: Dictionary = placed.put("tools:card_table", at, {"by": a.id + 1})
	var key: Vector3i = e.key
	for kind: String in [Protocol.CARD_BEGIN, Protocol.CARD_JOIN, Protocol.CARD_ACT, Protocol.CARD_HAND]:
		for bad: Array in [[], ["x"], [key], [key, "0"], [key, 0, "5"], [key, 0, "durak", "throw", "60", 0], [key, 0, 0, "throw", 1.5, 0], [key, 0, "poker", "free", 60, NAN], [key, 0, {}]]:
			_check(req._rule(kind, bad) == null, "%s of another shape is refused: %s" % [kind, bad])
		_check(req.SPARING.has(kind) and not req.WHILE_DEAD.has(kind), "%s over and over is spared, and the dead do not play" % kind)
	var far: Dictionary = placed.put("tools:card_table", at + Vector3i(20, 0, 0), {})
	_check(req._rule(Protocol.CARD_BEGIN, [far.key, 0, "durak", "throw", 60, 0]) == false, "a table out of the hand's reach is not played at")
	placed._remove(far)
	for bad: Array in [[key, 1, "durak", "throw", 60, 0], [key, -1, "durak", "throw", 60, 0], [key, 0, "chess", "throw", 60, 0], [key, 0, "durak", "cheat", 60, 0], [key, 0, "durak", "throw", 1, 0]]:
		_check(req._rule(Protocol.CARD_BEGIN, bad) == false, "no such party: %s" % [bad])
	_check(req._rule(Protocol.CARD_BEGIN, [key, 0, "durak", "throw", 60, 0]) == true, "another's table is played at by anybody")
	var p: Dictionary = placed.by_key(key).parties[0].duplicate(true)
	p.merge({"who": [a.id + 1, a.id + 2], "names": ["x", "y"]}, true)
	Durak.deal(p)
	placed.set_party(placed.by_key(key), 0, p)
	var led: int = p.hidden.hands[p.att][0]
	_check(req._rule(Protocol.CARD_HAND, [key, 0]) == [] and req._rule(Protocol.CARD_JOIN, [key, 0, 0]) == false, "who looks on learns no card and takes no seat")
	for what: String in ["start", "leave", "again", "close", "throw", "beat", "pass", "take", "done", "hidden"]:
		_check(req._rule(Protocol.CARD_ACT, [key, 0, p.n, what, led, led]) == false, "nor does anything there: %s" % what)
	p = p.duplicate(true)
	p.who[p.att] = a.id
	placed.set_party(placed.by_key(key), 0, p)
	_check(req._rule(Protocol.CARD_HAND, [key, 0]) == [p.drawn[p.att], p.hidden.hands[p.att]], "a player learns their own hand")
	var told: Dictionary = placed.told(placed.by_key(key))
	_check(told.parties[0].count == [6, 6] and not told.parties[0].has("hidden") and not "hidden" in str(told), "and what is told to all holds no card of a hand")
	for card: int in [p.hidden.hands[p.def][0], p.hidden.deck[0], -1, 52, 1 << 40]:
		_check(req._rule(Protocol.CARD_ACT, [key, 0, p.n, "throw", card, -1]) == false, "a card they do not hold is not thrown: %d" % card)
	_check(req._rule(Protocol.CARD_ACT, [key, 0, p.n, "throw", led, -1]) == true, "one of theirs is")
	placed._remove(placed.by_key(key))
	_poker_asked(placed.put("tools:card_table", at, {}))


## Poker: no chips but for branches of the bag, no bet of more than one has, no word out of turn, no hand told.
func _poker_asked(e: Dictionary) -> void:
	var placed = host.session.placed
	var key: Vector3i = e.key
	var bag = a.inventory
	bag.remove("resources:branch", bag.count("resources:branch"))
	bag.add("resources:branch", 30)
	for bad: Array in [["free", 31], ["free", 1], ["free", -5], ["free", 1 << 40], ["cup", 21], ["cup", 50], ["cup", 0], ["throw", 20]]:
		_check(req._rule(Protocol.CARD_BEGIN, [key, 0, "poker", bad[0], 60, bad[1]]) == false and bag.count("resources:branch") == 30, "no such stake: %s" % [bad])
	_check(req._rule(Protocol.CARD_BEGIN, [key, 0, "poker", "free", 60, 30]) == true and bag.count("resources:branch") == 0, "the branches are given for chips")
	_check(req._rule(Protocol.CARD_JOIN, [key, 0, 30]) == false, "nobody sits down twice")
	req.may_cheat = false
	_check(req._rule(Protocol.CARD_BOT, [key, 0]) == false and placed.by_key(key).parties[0].who.size() == 1 and req.SPARING.has(Protocol.CARD_BOT)
		and not req.WHILE_DEAD.has(Protocol.CARD_BOT), "one who may not cheat calls no bot to the cards")
	var p: Dictionary = placed.by_key(key).parties[0].duplicate(true)
	Poker.sit(p, a.id + 1, "x", 30)
	Poker.deal(p)
	p.turn = 0
	placed.set_party(placed.by_key(key), 0, p)
	_check(req._rule(Protocol.CARD_HAND, [key, 0]) == [p.drawn[0], p.hidden.hands[0]], "a player learns their own hand")
	_check(not "hidden" in str(placed.told(placed.by_key(key))) and placed.told(placed.by_key(key)).parties[0].shown == [[], []], "what is told to all holds no hand")
	for bad: Array in [["raise", 31], ["raise", -1], ["raise", 2], ["raise", 1 << 40], ["throw", 5], ["shown", 0], ["deal", 0]]:
		_check(req._rule(Protocol.CARD_ACT, [key, 0, p.n, bad[0], bad[1], -1]) == false, "no such bet: %s" % [bad])
	p = p.duplicate(true)
	p.turn = 1
	placed.set_party(placed.by_key(key), 0, p)
	for what: String in Poker.ACTS:
		_check(req._rule(Protocol.CARD_ACT, [key, 0, p.n, what, 30, -1]) == false, "nobody speaks out of turn: %s" % what)
	_check(Poker.total(placed.by_key(key).parties[0]) == 60, "and the chips are as many as before")
	placed._remove(placed.by_key(key))


## A music box (MusicBoxes): every ask of its types, in reach, for the box's own place; on another's land it is wound up by
## anybody, but a melody is put in only by who may build there (request_fuzz_test).
func _test_requests_music_box() -> void:
	var placed = host.session.placed
	var at := Vector3i((a.position / WorldData.CELL).floor()) + Vector3i(-1, 0, -1)
	var on := {"top": ["tools:music_box", "", "", ""]}
	var key: Vector3i = placed.put("tools:table", at, on).key
	for kind: String in [Protocol.MUSIC_BOX_WIND, Protocol.MUSIC_BOX_PUT, Protocol.MUSIC_BOX_JOIN]:
		for bad: Array in [[], ["x"], [key], [key, "0"], [key, 0, "x"], [key, 0, 1.5], [key, 0, 0, 0], [key, 0, {}]]:
			_check(req._rule(kind, bad) == null, "%s of another shape is refused: %s" % [kind, bad])
		_check(req.SPARING.has(kind) and not req.WHILE_DEAD.has(kind), "%s over and over is spared, and the dead wind nothing up" % kind)
	var far: Dictionary = placed.put("tools:table", at + Vector3i(30, 0, 0), on)
	_check(req._rule(Protocol.MUSIC_BOX_WIND, [far.key, 0, true]) == false and req._rule(Protocol.MUSIC_BOX_PUT, [far.key, 0, 0]) == false
		and req._rule(Protocol.MUSIC_BOX_JOIN, [far.key, 0]) == false, "a box out of reach is left alone")
	placed._remove(far)
	for slot: int in [-1, 1, 4, 1 << 40]:
		_check(req._rule(Protocol.MUSIC_BOX_WIND, [key, slot, true]) == false and req._rule(Protocol.MUSIC_BOX_PUT, [key, slot, 0]) == false
			and req._rule(Protocol.MUSIC_BOX_JOIN, [key, slot]) == false, "no box at place %d" % slot)
	for index: int in [-1, 99, 1 << 40]:
		_check(req._rule(Protocol.MUSIC_BOX_PUT, [key, 0, index]) == false, "no melody %d" % index)
	_check(req._rule(Protocol.MUSIC_BOX_WIND, [key, 0, true]) == true and req._rule(Protocol.MUSIC_BOX_PUT, [key, 0, 0]) == true, "one near is wound up, a melody put in")
	placed._remove(placed.by_key(key))


## A zip line (Protocol.ZIP_TAP, ZIP_TAKE, ZIP_OFF, Zips): only a post within reach is tapped, a rope the bag has not is not tied,
## and one who rides asks for nothing else with their hands.
func _test_requests_zip() -> void:
	var placed = p[0].placed
	a.teleport(Vector3(8.5, 2.0, 8.5) * WorldData.CELL)
	a.hands = ["tools:zip_rope", ""]
	a.active = 0
	var had: int = a.inventory.count("tools:zip_rope")
	var e: Dictionary = placed.put("tools:rope_arrow_stuck", Vector3i(9, 2, 9), {"by": a.id})
	var tip := ZipLine.tip(e)
	for kind: String in [Protocol.ZIP_TAP, Protocol.ZIP_TAKE]:
		_check(req._rule(kind, []) == null and req._rule(kind, [1]) == null and req._rule(kind, [[9, 2, 9]]) == null
			and req._rule(kind, [e.key, 1]) == null, "a post that is no cell is no request")
		_check(req._rule(kind, [Vector3i(1000000000, -5, 5)]) == false, "nor is one far off there")
	_check(req._rule(Protocol.ZIP_TAP, [e.key]) == (had > 0), "a rope the bag has not is not tied")
	_check(req._rule(Protocol.ZIP_TAKE, [e.key]) == false and req._rule(Protocol.ZIP_OFF, []) == false and req._rule(Protocol.ZIP_OFF, [1]) == null,
		"no rope to take off, none to let go of")
	a.zip = ZipLine.start(tip, tip + Vector3i(160, 0, 0))
	_check(req.handle(Protocol.request(Protocol.GATHER, 999, [{"drop": [Vector2i.ZERO, 0]}]))[1] == null
		or not a.zip.is_empty(), "one who rides does nothing else with their hands")
	a.zip = {}
	_check(req.PACED.has(Protocol.ZIP_TAKE), "taking a rope off takes the hands' time")
	placed.take_away(e)


## A player on another's back (Carries): nobody takes up themself or nobody, answers an asking never made, or by a number
## that is no number; the asking over and over is spared, and the dead take nobody up.
func _test_requests_carry() -> void:
	_check(req._rule(Protocol.CARRY_ASK, [a.id]) == false and req._rule(Protocol.CARRY_ASK, [987654]) == false,
		"nobody takes up themself or nobody")
	_check(req._rule(Protocol.CARRY_ASK, ["1"]) == null and req._rule(Protocol.CARRY_ANSWER, [1]) == null
		and req._rule(Protocol.CARRY_DOWN, [1]) == null, "nor by a number that is no number, nor answers without a yes or no")
	_check(req._rule(Protocol.CARRY_ANSWER, [987654, true]) == false, "an asking to be carried never made is not answered")
	_check(req._rule(Protocol.CARRY_DOWN, []) == false, "with nobody on the back nobody is put down")
	_check(req.SPARING.has(Protocol.CARRY_ASK) and not req.WHILE_DEAD.has(Protocol.CARRY_ASK),
		"asking over and over is spared, and the dead take nobody up")


## Riding: one on foot gets off nothing, the bags of an animal that is not there, not theirs, or named by no number are
## nobody's, and the work of the hands is none of a rider's.
func _test_requests_ride() -> void:
	_check(req._rule(Protocol.RIDE_OFF, []) == false and req._rule(Protocol.RIDE_OFF, [1]) == null, "one on foot gets off nothing")
	for where: String in ["a", "a1", "a-1", "a99999999999999999999999999", "ax", "a1.5"]:
		_check(req._bag(where) == null, "no bag by the name %s" % where)
	_check(not req.WHILE_DEAD.has(Protocol.RIDE_OFF), "the dead ride no more")


## Trading (Trades): nobody trades with themself or with nobody, nor answers an asking never made;
## an offer outside the bag, of a count below none or a number that is no number is refused; the
## asking asked over and over is spared; out of a trade nothing is put, agreed or cancelled.
func _test_requests_trade() -> void:
	_check(req._rule(Protocol.TRADE_ASK, [a.id]) == false and req._rule(Protocol.TRADE_ASK, [987654]) == false,
		"nobody asks themself or nobody to trade")
	_check(req._rule(Protocol.TRADE_ASK, ["1"]) == null and req._rule(Protocol.TRADE_ANSWER, [1]) == null,
		"nor by a number that is no number, nor answers without a yes or no")
	_check(req._rule(Protocol.TRADE_ANSWER, [987654, true]) == false, "an asking never made is not answered")
	_check(req._rule(Protocol.TRADE_PUT, [-1, 1]) == null and req._rule(Protocol.TRADE_PUT, [a.inventory.slots.size(), 1]) == null
		and req._rule(Protocol.TRADE_PUT, [0, -5]) == null and req._rule(Protocol.TRADE_PUT, [0, 1 << 40]) == null,
		"an offer outside the bag or of a count out of bounds is refused")
	_check(req._rule(Protocol.TRADE_PUT, [0, 1]) == false and req._rule(Protocol.TRADE_READY, [true]) == false
		and req._rule(Protocol.TRADE_CANCEL, []) == false, "out of a trade nothing is offered, agreed to or cancelled")
	_check(req.SPARING.has(Protocol.TRADE_ASK) and not req.WHILE_DEAD.has(Protocol.TRADE_ASK),
		"asking asked over and over is spared, and the dead do not trade")


## A land colour, land rights, a team's name or a gesture asked over and over: at most
## SPARING_TIMES in SPARING_WINDOW are done (audit NET-3: each land change sends every
## player the claims).
func _test_requests_sparing() -> void:
	req._sparing_times.clear()
	var refused := 0
	for i in 12:
		if req.handle(Protocol.request(Protocol.LAND_COLOR, 1000 + i, [1 - i % 2]))[1] != true:
			refused += 1
	_check(refused == 12 - req.SPARING_TIMES, "a land colour toggled twelve times at once: only %d are done (%d refused)" % [req.SPARING_TIMES, refused])
	_check(req.handle(Protocol.request(Protocol.GESTURE, 1100, ["wave"]))[1] == false, "nor a gesture right after")
	req._sparing_times.clear()
	_check(req.handle(Protocol.request(Protocol.GESTURE, 1101, ["wave"]))[1] == true, "after the window it is")


func _test_requests_debug() -> void:
	req.may_debug = false
	_check(req._rule(Protocol.AI_DEBUG, [true]) == false and not req.ai_debug, "a player of a server does not see the animals' minds")
	_check(req._rule(Protocol.AI_DEBUG, ["yes"]) == null, "nor asks with no bool")
	req.may_debug = true
	_check(req._rule(Protocol.AI_DEBUG, [true]) == true and req.ai_debug, "one who may (a single game, a host) does")
	var minds := Array(host.link.flush()).map(func(b: PackedByteArray) -> Array: return Protocol.decode(b)) \
		.filter(func(e: Array) -> bool: return e[0] == Protocol.MINDS)
	_check(minds.size() == 1 and minds[0][1] is Array, "and is told them")
	req._rule(Protocol.AI_DEBUG, [false])


## A lantern is refilled only from the bag's own slots and only out of reach of nothing: no
## slot out of the bag, no slot that holds no empty light, no lantern set down out of reach.
func _test_requests_refuel() -> void:
	a.give("materials:tar", 2)
	_check(req._rule(Protocol.REFUEL, [999]) == null and req._rule(Protocol.REFUEL, ["0"]) == null
		and a.inventory.count("materials:tar") == 2, "no refill of a slot out of the bag, or of no slot")
	var i: int = a.inventory.slots.find(a.inventory.slots.filter(func(s) -> bool: return s != null and s[0] == "materials:tar")[0])
	_check(req._rule(Protocol.REFUEL, [i]) == false and a.inventory.count("materials:tar") == 2, "tar itself is no empty light")
	var far: Dictionary = p[0].placed.put_light("tools:lantern_empty", Vector3i(36, 2, 36))
	_check(req._rule(Protocol.PROP_FIRE, [far.cell, true]) == false and p[0].placed.light_at(far.cell).item == "tools:lantern_empty"
		and a.inventory.count("materials:tar") == 2, "no refill of a lantern set down out of reach")
	a.inventory.remove("materials:tar", 2)


## A tool sharpened (SHARPEN [slot], backlog 2т item 3): only a slot of the bag, only with a whetstone in the bag itself,
## only a worn tool the stone takes; each time costs the stone a use, and asking over and over gives nothing.
func _test_requests_sharpen() -> void:
	var stone := "tools:whetstone"
	var axe := "tools:stone_axe"
	var inv = a.inventory
	var kept: Array = inv.slots.duplicate()
	inv.slots.fill(null)
	inv.slots[0] = Inventory.stack(axe, 1, 200)
	for odd: Array in [[], ["0"], [0.0], [true], [null], [[0]], [-1], [inv.slots.size()], [1 << 40], [0, 0], [0, stone]]:
		_check(req._rule(Protocol.SHARPEN, odd) == null, "%s is no slot to sharpen" % [odd])
	_check(req._rule(Protocol.SHARPEN, [0]) == false and inv.worn(0) == 200, "nothing is sharpened without a whetstone")
	var chest: Dictionary = p[0].placed.put("tools:chest", Vector3i(9, 2, 9))
	chest.items.add(stone, 1)
	_check(req._rule(Protocol.SHARPEN, [0]) == false and inv.worn(0) == 200 and chest.items.worn(0) == 0, "nor with one in a chest beside")
	inv.slots[1] = Inventory.stack(stone, 1)
	inv.slots[2] = Inventory.stack("tools:wooden_bow", 1, 300)
	inv.slots[3] = Inventory.stack("resources:stone", 5)
	for i: int in [1, 2, 3, 4]:
		_check(req._rule(Protocol.SHARPEN, [i]) == false and inv.worn(1) == 0, "slot %d is not sharpened, and the stone keeps its use" % i)
	_check(inv.worn(2) == 300 and inv.slots[3] == ["resources:stone", 5], "what it does not take stays as it was")
	_check(req._rule(Protocol.SHARPEN, [0]) == true and inv.worn(0) == 0 and Inventory.ground_of(inv.slots[0]) == 40 and inv.worn(1) == 1,
		"a worn axe is, for a fifth of its strokes and a use of the stone")
	for i in 50:
		req._rule(Protocol.SHARPEN, [0])
	_check(Inventory.ground_of(inv.slots[0]) == 40 and inv.worn(1) == 1, "asked for over and over it does nothing more")
	p[0].placed.take_away(chest)
	inv.slots = kept
	inv.changed.emit()


## A light set down where the build mode's «Свет» tab carries it (LIGHT_PUT [id, cell, top, turn, hang], queue 2з
## items 2 and 4): not out of reach, not a thing that is no light, not with a cell or a level of no
## kind, not hung where no wall or ceiling holds it, and the bag keeps it each time.
func _test_requests_light_at() -> void:
	a.give("tools:torch", 1)
	var had: int = a.inventory.count("tools:torch")
	_check(req._rule(Protocol.LIGHT_PUT, ["tools:torch", Vector3i(40, 2, 40), 99]) == false
		and p[0].placed.light_at(Vector3i(40, 2, 40)).is_empty() and a.inventory.count("tools:torch") == had,
		"a light is not set down out of reach")
	a.give("tools:chest", 1)
	_check(req._rule(Protocol.LIGHT_PUT, ["tools:chest", Vector3i(9, 2, 9), 99]) == false and a.inventory.count("tools:chest") == 1,
		"a thing that is no light is not set down as one")
	_check(req._rule(Protocol.LIGHT_PUT, ["tools:torch", Vector3i(9, 2, 9), "99"]) == null
		and req._rule(Protocol.LIGHT_PUT, ["tools:torch", [9, 2, 9], 99]) == null
		and req._rule(Protocol.LIGHT_PUT, ["tools:torch", Vector3i(9, 2, 9), 99, 4]) == null
		and req._rule(Protocol.LIGHT_PUT, ["tools:torch", Vector3i(9, 2, 9), 99, "1"]) == null
		and a.inventory.count("tools:torch") == had, "nor with a cell, a level or a turn that is out of bounds or no number")
	# Hung (backlog 2з item 4): a hang out of bounds or no number is no request; one with no wall or ceiling
	# there, or one the light may not hang so (a torch from a ceiling), is refused and the bag keeps it.
	_check(req._rule(Protocol.LIGHT_PUT, ["tools:torch", Vector3i(9, 2, 9), 99, 0, 6]) == null
		and req._rule(Protocol.LIGHT_PUT, ["tools:torch", Vector3i(9, 2, 9), 99, 0, -1]) == null
		and req._rule(Protocol.LIGHT_PUT, ["tools:torch", Vector3i(9, 2, 9), 99, 0, "1"]) == null
		and req._rule(Protocol.LIGHT_PUT, ["tools:torch", Vector3i(9, 2, 9), 99, 0, 1]) == false
		and req._rule(Protocol.LIGHT_PUT, ["tools:torch", Vector3i(9, 2, 9), 99, 0, 5]) == false
		and p[0].placed.light_at(Vector3i(9, 2, 9)).is_empty() and a.inventory.count("tools:torch") == had,
		"a light hangs only by a wall or a ceiling there, and only as its item may")
	a.inventory.remove("tools:chest", 1)
	a.inventory.remove("tools:torch", had)


## A bag counted from its end is the same bag, not twice the things.
func _test_bags() -> void:
	var inv := Inventory.new()
	inv.add("resources:stone", 30)
	inv.add("resources:branch", 7)
	inv.sort("kind", -16)
	_check(inv.count("resources:stone") == 30 and inv.count("resources:branch") == 7, "sorting from slot -16 adds nothing")
	var chest := Inventory.new(8)
	inv.move_all(chest, -16)
	_check(inv.count("resources:stone") + chest.count("resources:stone") == 30, "nor does moving all from it")
	_check(not inv.put_into(-1, chest, 0) and inv.move_slot(-1, chest) == 0 and inv.take_slot(99, 1) == null,
		"a slot out of the bag moves nothing")


## A craft cancelled gives back a worn tool worn and food as old as it went in.
func _test_craft_cancel() -> void:
	var r := Crafting.get_recipe("tools:composite_bow")
	if r.is_empty():
		return
	var inv := Inventory.new()
	for id: String in r.needs:
		if id == "tools:wooden_bow":
			inv.add(id, 1, 7)
		else:
			inv.add(id, r.needs[id])
	var q := CraftQueue.new()
	_check(q.add(r, inv) and inv.count("tools:wooden_bow") == 0, "the materials go into the job")
	var back := q.cancel(0)
	_check(back.has(["tools:wooden_bow", 1, 7, Inventory.NORMAL]), "and come back as they were, the bow as worn: %s" % [back])
	var saved := CraftQueue.new()
	q.add(r, _filled(r))
	saved.from_dict(q.to_dict())
	_check(saved.jobs.size() == 1 and saved.jobs[0].get("took") is Array, "what a job took is kept in the save")
	# A job whose recipe is gone gives its materials back, from a save and from the queue
	# (audit GAME-113).
	var d := q.to_dict()
	d.jobs[0].recipe = "tools:no_such_recipe"
	var gone := CraftQueue.new()
	gone.from_dict(d)
	_check(gone.jobs.is_empty() and gone.lost.has(["tools:wooden_bow", 1, 0, Inventory.NORMAL]),
		"a saved job of a gone recipe is left out, its materials kept to give back: %s" % [gone.lost])
	saved.jobs[0].recipe = "tools:no_such_recipe"
	saved.step(1.0, func(_r: Dictionary) -> bool: return true)
	_check(saved.jobs.is_empty() and not saved.lost.is_empty(), "and so is one in the queue")


static func _filled(r: Dictionary):
	var inv := Inventory.new()
	for id: String in r.needs:
		inv.add(id, r.needs[id])
	return inv


func _test_plans() -> void:
	# Made, these shapes would hold billions of cells and take minutes: the bound is far
	# above any load of the machine (it was 100 ms, audit TEST-5), far below making them.
	var t0 := Time.get_ticks_msec()
	_check(Plans.shape("plane", Vector3i(-100000, 0, -100000), Vector3i(100000, 0, 100000), 1).is_empty()
		and Plans.shape("square", Vector3i(0, 0, 0), Vector3i(1 << 30, 0, 5), 4).is_empty()
		and Plans.shape("cube", Vector3i(0, 0, 0), Vector3i(1 << 30, 0, 1 << 30), 4, Vector2.INF, 1 << 20).is_empty()
		and Plans.erase_box("line", Vector3i(0, 0, 0), Vector3i(1 << 30, 0, 0), 4).is_empty()
		and Time.get_ticks_msec() - t0 < 2000, "a shape too big is not made at all")
	_check(Plans.shape("line", Vector3i(0, 0, 0), Vector3i(9, 0, 0), 2).size() == 20, "one of a fair size is")
	_check(Plans.shape("line", Vector3i(0, 0, 0), Vector3i(9, 0, 0), 99, Vector2.INF, 99).size() == 10 * Plans.MAX_HEIGHT * Plans.MAX_THICK,
		"its height and thickness are kept in bounds")


## The server's door (Server._refusal): no keys or passwords needed for a socket.
func _test_door() -> void:
	var cfg := Config.new()
	cfg.password = "тайна"
	cfg.max_players = 8
	var net := Server.new(null, cfg, {})
	var hello := func(name: String, key := "new", password := "тайна", from := "10.0.0.9") -> String:
		return net._refusal(key, Protocol.clean_text(name, Server.NAME_MAX), password == cfg.password, from)
	_check(hello.call("Аня") == "" and hello.call("  ") == Protocol.WHY_NAME, "a name is needed")
	_check(hello.call("Server") == Protocol.WHY_TAKEN and hello.call("ADMIN") == Protocol.WHY_TAKEN, "the server's own names are not taken")
	var a := Server.Account.new()
	a.id = 1
	a.name = "Аня"
	a.key = "k1"
	net.accounts["k1"] = a
	_check(hello.call("аня", "k2") == Protocol.WHY_TAKEN and hello.call("Аня", "k1") == "",
		"a name in the world is its player's only")
	net.access.listed_only = true
	net.access.listed = ["боря"]
	net.access.listed_keys = {"боря": "k3"}
	_check(hello.call("Боря", "k4") == Protocol.WHY_LIST and hello.call("Боря", "k3") == "",
		"a name on the list comes in with its own key, not with anyone's")
	net.access.listed_only = false
	for i in Server.PASSWORD_TRIES:
		hello.call("Вася", "new", "не та")
	_check(hello.call("Вася") == Protocol.WHY_WAIT and hello.call("Вася", "new", "тайна", "10.0.0.10") == "",
		"after many wrong passwords a new player from that address waits")
	_check(hello.call("Аня", "k1") == "", "one the server knows comes in all the same")
	# Whatever is in the looks a new character takes is made sound (Looks.clean): unknown styles,
	# colours out of the lists, numbers as text and other fields go.
	var odd := Looks.clean({"skin": 999, "hair": "../../secret", "hair_colour": "3", "eyes": -1.0, "face": 5,
		"on_face": "glasses", "extra": "x".repeat(10000), "build": "giant", "figure": 3, "eye_gap": ["close"],
		"beard": "../beard", "mouth": {}, "brows": "x".repeat(10000), "eye_shape": 7})
	_check(odd == {"build": "normal", "skin": 2, "hair": "short", "hair_colour": 2, "eyes": 0, "eye_gap": "wide",
		"eye_shape": "plain", "brows": "", "mouth": "", "beard": "", "face": "", "on_face": "glasses", "tan": 0},
		"looks sent wrong fall back to the default's, field by field: %s" % [odd])
	_check(Looks.picked({"tan": 2}).tan == 0, "a new player's looks bring no tan: the sun makes it (LooksLife)")
	_check(Looks.clean(null) == Looks.default_look() and Looks.clean({"skin": 4.0})["skin"] == 4,
		"no looks are the default's; a saved whole number read as a float is taken")
	# The records of wrong passwords and of flags do not pile up (Server._prune).
	var now := Server._now()
	net._wrong["10.9.9.9"] = [now - Server.PASSWORD_WINDOW - 1.0]
	net._flag_at["7:spam"] = [now - Server.SECURITY_EVERY - 1.0, 0]
	net._flag_at["8:spam"] = [now - Server.SECURITY_EVERY - 1.0, 3]
	net._pruned_at = -INF
	net._prune(now)
	_check(not net._wrong.has("10.9.9.9") and net._wrong.has("10.0.0.9") and not net._flag_at.has("7:spam")
		and net._flag_at.has("8:spam"), "the old wrong passwords and flags are forgotten, the counted kept")
	_check(hello.call("[bag_is_full]", "new", "тайна", "10.0.0.11") == Protocol.WHY_TAKEN
		and hello.call("[RU] Вася", "new", "тайна", "10.0.0.11") == "",
		"a name that is a key of a phrase is not taken (it would be put into words), a tag in brackets is")
	_test_door_limits(net, hello)


## The door under a big base and behind a tunnel (2026-12-03 audit NET-102..105): a player
## let in comes in again REJOIN_BURST times, then once a REJOIN_GAP; this machine's wrong passwords count by
## name and new players by a higher bar; elsewhere new players count by address; one
## from the server's other world comes in as known.
func _test_door_limits(net, hello: Callable) -> void:
	var now := Server._now()
	var a: Server.Account = net.accounts["k1"]
	a.rejoins = 0.5
	a.rejoins_at = now
	_check(hello.call("Аня", "k1") == Protocol.WHY_WAIT, "a player let in a few times a moment ago waits before they are let in again")
	a.rejoins_at = now - Server.REJOIN_GAP
	_check(hello.call("Аня", "k1") == "", "and comes in after REJOIN_GAP")
	net._wrong.clear()
	for i in Server.PASSWORD_TRIES:
		hello.call("Злой", "new", "не та", "127.0.0.1")
	_check(hello.call("Злой", "new", "тайна", "127.0.0.1") == Protocol.WHY_WAIT and hello.call("Гоша", "new", "тайна", "127.0.0.1") == "",
		"behind a tunnel wrong passwords hold up the name tried, not every newcomer")
	for i in Server.PASSWORD_TRIES_LOCAL:
		hello.call("Злой%d" % i, "new", "не та", "127.0.0.1")
	_check(hello.call("Гоша", "new", "тайна", "127.0.0.1") == Protocol.WHY_WAIT, "past a higher bar all of them wait")
	net._wrong.clear()
	net._new_at.clear()
	net.accounts.clear()
	for i in Server.NEW_PLAYERS:
		net._new_at.get_or_add("10.0.0.20", []).append(now)
	_check(hello.call("Петя", "new", "тайна", "10.0.0.20") == Protocol.WHY_WAIT and hello.call("Петя", "new", "тайна", "10.0.0.21") == "",
		"new players count by address: one address's many hold up no other")
	for i in Server.NEW_PLAYERS:
		net._new_at.get_or_add("local", []).append(now)
	_check(hello.call("Петя", "new", "тайна", "127.0.0.1") == "", "behind a tunnel ten newcomers a minute shut no door")
	for i in Server.NEW_PLAYERS_LOCAL - Server.NEW_PLAYERS:
		net._new_at["local"].append(now)
	_check(hello.call("Петя", "new", "тайна", "127.0.0.1") == Protocol.WHY_WAIT and hello.call("Петя", "moved", "тайна", "127.0.0.1") == Protocol.WHY_WAIT,
		"past NEW_PLAYERS_LOCAL they wait")
	net.moved_keys["moved"] = true
	_check(hello.call("Петя", "moved", "тайна", "127.0.0.1") == "", "one who was here when the server went over to this world is known")
	_check(net._fetch_life() >= Server.FETCH_LIFE and net._fetch_life() <= Server.FETCH_WAIT, "a fetch of the mods' files has a life by their size")
	# A 360 Hz screen's moves never take a request's room (NET-103).
	_check(Protocol.is_input(Protocol.encode(Protocol.event(Protocol.INPUT, [Vector3.ZERO, Vector3i.ZERO])))
		and not Protocol.is_input(Protocol.encode(Protocol.request(Protocol.CRAFT, 3, ["x", 1])))
		and not Protocol.is_input(Protocol.encode(Protocol.event(Protocol.PING, [])))
		and not Protocol.is_input(PackedByteArray([1, 2])), "an INPUT is told by its first bytes")
	var peer := Server.Peer.new()
	var answered := 0
	var asked := 0
	var t := 1000.0
	for i in 400 * 15:
		t += 1.0 / 400.0
		net._within_rate(peer, t, true)
		if i % 40 == 0:
			asked += 1
			if net._within_rate(peer, t):
				answered += 1
	_check(answered == asked and peer.close_code == 0, "INPUT at 400 a second: every request read (%d of %d), nobody put out" % [answered, asked])
	for i in 10000:
		t += 1.0 / 5000.0
		net._within_rate(peer, t, true)
	_check(peer.close_code == Server.CLOSE_FLOOD, "a flood of INPUT is still put out")
	# Messages at 450 a second, under twice MSG_RATE, are put out in time (NET-109: the
	# count faded at the whole rate, so they were refused forever).
	var steady := Server.Peer.new()
	var seconds := 0.0
	while steady.close_code == 0 and seconds < 60.0:
		seconds += 1.0 / 450.0
		net._within_rate(steady, t + seconds)
	_check(steady.close_code == Server.CLOSE_FLOOD and seconds < 20.0, "a steady 450 messages a second is put out (after %.1f s)" % seconds)


## One who stands between a game and a server, as a tunnel does or a server that calls itself another's
## world: takes the game's connection on its own port, makes one to the server and passes the packets
## on, each through `change`.
class Between extends RefCounted:
	const BUFFER := 4 << 20
	var tcp := TCPServer.new()
	var game: WebSocketPeer
	var server := WebSocketPeer.new()
	## Takes a packet and whether the game sent it; gives the packets to pass on in its place.
	var change := func(bytes: PackedByteArray, _of_game: bool) -> Array: return [bytes]
	## What came from the game, and from the server.
	var of_game: Array[PackedByteArray] = []
	var of_server: Array[PackedByteArray] = []

	func _init(port: int, to: String) -> void:
		tcp.listen(port, "127.0.0.1")
		server.inbound_buffer_size = BUFFER
		server.connect_to_url(to)

	func poll() -> void:
		server.poll()
		if game == null and tcp.is_connection_available() and server.get_ready_state() == WebSocketPeer.STATE_OPEN:
			game = WebSocketPeer.new()
			game.outbound_buffer_size = BUFFER
			game.accept_stream(tcp.take_connection())
		if game == null:
			return
		game.poll()
		while game.get_available_packet_count() > 0:
			of_game.append(game.get_packet())
			for b: PackedByteArray in change.call(of_game[-1], true):
				server.put_packet(b)
		while server.get_available_packet_count() > 0:
			of_server.append(server.get_packet())
			for b: PackedByteArray in change.call(of_server[-1], false):
				game.put_packet(b)
		if server.get_ready_state() == WebSocketPeer.STATE_CLOSED and game.get_ready_state() == WebSocketPeer.STATE_OPEN:
			game.close(maxi(server.get_close_code(), 1000), server.get_close_reason())


## The port the server of _test_identity listens on; one who stands between takes the next.
const DOOR := 7797

var door
var door_socks: Array = []


## Who a player is to a server (docs/systems/network/identity.md, decision 245): `door` is a server with
## a password over a flat world saved in a folder of the test's.
func _test_identity() -> void:
	var dir := "user://test_identity"
	WorldStore.erase_dir(dir)
	var w := WorldData.new(8, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	var cfg := Config.new()
	cfg.port = DOOR
	cfg.bind = "127.0.0.1"
	cfg.password = "тайна"
	cfg.max_players = 100
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var info := {"seed": 1, "settings": {}, "mods": [], "materials": [], "spawn": Vector3(4.0, 1.0, 4.0)}
	door = Server.new(s, cfg, info)
	door.store = ServerStore.new(WorldStore.new(dir), s, info)
	door.wild = true
	if door.listen() != OK:
		_check(false, "the test server listens on port %d" % DOOR)
		return
	_test_hello_shapes()
	_test_between()
	_test_claimed()
	_test_come_over()
	_test_own_character()
	_test_owned_by()
	_test_code()
	_test_code_early()
	_test_owner()
	# Without its folder: the flat world has no generator to be saved with.
	door.store = null
	door.stop()
	door = null
	door_socks = []
	WorldStore.erase_dir(dir)


## Polls the server, the games and those between until `cond` holds, 5 s at most.
func _talk(cond: Callable) -> bool:
	var until := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < until:
		for x in door_socks:
			x.poll()
		door.poll()
		if cond.call():
			return true
		OS.delay_msec(1)
	return false


## A game comes in at `port` from `device` with the `old` keys servers gave it, as the character `who` (Socket.hello):
## [its socket, the reply].
func _comes(name: String, device: CryptoKey, port := DOOR, password := "тайна", old: Array[String] = [], who := {}, sock := Socket.new()) -> Array:
	door_socks.append(sock)
	sock.open("ws://127.0.0.1:%d" % port)
	return [sock, sock.hello(device, name, password, door.content.digest, {}, old, who)]


## Who the player at `device` is to a server (Account.key): by the first code of their character.
static func _key_of(device: CryptoKey) -> String:
	return _key_of_code(CharacterCode.of_device(device))


static func _key_of_code(code: String) -> String:
	return Server.KEPT + CharacterCode.name_of(_half(code))


static func _half(code: String) -> PackedByteArray:
	return CharacterCode.public_of(CharacterCode.key_of(code))


## What the game tells of the codes given up, `codes` in their order, the last one the player's now (CharacterCode.show).
static func _moves(codes: Array) -> Array:
	var out := []
	for i in codes.size() - 1:
		out.append([_half(codes[i]), CharacterCode.sign_words(CharacterCode.key_of(codes[i]), CharacterCode.moved(_half(codes[i]), _half(codes[i + 1])))])
	return out


## A hello and an ask to be let in of any other shape come from another version of the game, never
## a rule with a runtime error.
func _test_hello_shapes() -> void:
	var half := Seal.public_of(Seal.make_key())
	var salt := Seal.random(Seal.SALT)
	var right := [Protocol.VERSION, Protocol.code_version(), "Аня", half, salt]
	var taken: Array = [[], [null], right.slice(0, 4), right + [1], [str(Protocol.VERSION), right[1], "Аня", half, salt],
		[Protocol.VERSION, "another code", "Аня", half, salt], [Protocol.VERSION, right[1], 5, half, salt],
		[Protocol.VERSION, right[1], "Аня", half.slice(1), salt], [Protocol.VERSION, right[1], "Аня", "x".repeat(256), salt],
		[Protocol.VERSION, right[1], "Аня", half, salt.slice(1)], [Protocol.VERSION, right[1], "Аня", half, "x".repeat(16)],
		[14, right[1], "Аня", "0".repeat(32), "тайна", "", {}]].filter(func(args: Array) -> bool: return Server._speaks(args))
	_check(Server._speaks(right) and taken.is_empty(), "a hello of another shape is another version's: %s" % [taken])
	var none := PackedByteArray()
	var was: int = door.accounts.size()
	var seal := Seal.new(Seal.random(Seal.SECRET), half, true)
	var shown := CharacterCode.show(seal, CharacterCode.key_of(CharacterCode.make()))
	var point: PackedByteArray = shown[0]
	var signature: PackedByteArray = shown[1]
	var no_point := Seal.random(CharacterCode.PUBLIC)
	no_point[0] = 4
	var link := [point, signature]
	var asks: Array = [[], [Protocol.ENTER], [Protocol.ENTER, "1", []], [Protocol.ENTER, 1, {}], [Protocol.CRAFT, 1, []], [Protocol.ENTER, 1, []],
		[Protocol.ENTER, 1, [null, null, null, null, null]], [Protocol.ENTER, 1, ["", "", {}, none, shown]], [Protocol.ENTER, 1, [none, 5, {}, none, shown]],
		[Protocol.ENTER, 1, [none, "", [], none, shown]], [Protocol.ENTER, 1, [none, "", {}, [1], shown]],
		[Protocol.ENTER, 1, [none, "", {}, Seal.random(5), shown]], [Protocol.ENTER, 1, [none, "", {}, none, shown, 1]],
		[Protocol.ENTER, 1, [none, "", {}, none]], [Protocol.ENTER, 1, [Seal.random(5000), "", {}, Seal.random(OldKeys.EACH), shown]]]
	for of_another: Variant in [null, 1, {}, [], [point], [point, signature], [point, signature, [], false], shown + [1],
			[point, signature, [], 1, false], [point, signature, [], false, null]]:
		asks.append([Protocol.ENTER, 1, [none, "", {}, none, of_another]])
	for of_another: Array in [[point.slice(1), signature, []], ["x".repeat(65), signature, []], [Seal.random(66), signature, []], [no_point, signature, []],
			[point, none, []], [point, "x".repeat(70), []], [point, Seal.random(81), []], [point, Seal.random(70), []], [point, signature, {}],
			[point, signature, [1]], [point, signature, [[]]], [point, signature, [[point]]], [point, signature, [link + [1]]],
			[point, signature, [["", signature]]], [point, signature, [[point, 5]]],
			[point, signature, range(CharacterCode.MOVES + 1).map(func(_i: int) -> Array: return link)]]:
		asks.append([Protocol.ENTER, 1, [none, "", {}, none, of_another + [false, false]]])
	for msg: Array in asks:
		var peer := Server.Peer.new()
		peer.ws = WebSocketPeer.new()
		peer.seal = seal
		peer.name = "Аня"
		peer.device = Seal.name_of(half)
		door._enter(peer, msg)
	_check(door.accounts.size() == was, "nor does an ask to be let in of another shape let anyone in")


## A tunnel passes the packets on as they are and learns nothing to come in with; one that changes, adds or
## repeats a message, whoever's it is, ends the connection and nothing it said is done.
func _test_between() -> void:
	var device := Seal.make_key()
	var given := Seal.random(16).hex_encode()
	var url := "ws://127.0.0.1:%d" % DOOR
	var b := Between.new(DOOR + 1, url)
	door_socks.append(b)
	var came := _comes("Аня", device, DOOR + 1, "тайна", [given])
	_check(_talk(func() -> bool: return came[1].done) and came[1].value.get("ok") == true and door.accounts.has(_key_of(device)),
		"a game comes in through one who passes the packets on: %s" % [came[1].value])
	var ran = came[0].net.request(Protocol.CRAFT_PAUSE, [true])
	_check(_talk(func() -> bool: return ran.done) and ran.value == true, "and plays")
	var all := ""
	for bytes: PackedByteArray in b.of_game + b.of_server:
		all += bytes.hex_encode()
	var inside := device.save_to_string()
	var code := CharacterCode.of_device(device)
	# In the file of the code's key the number that is the private half lies behind seven bytes that say what it is.
	var number := Marshalls.base64_to_raw("".join(Array(CharacterCode.key_of(code).save_to_string().split("\n"))
		.filter(func(l: String) -> bool: return not l.begins_with("-----")))).slice(7, 39)
	var secrets := {"password": "тайна".to_utf8_buffer(), "code": code.to_utf8_buffer(), "code as shown": CharacterCode.shown(code).to_utf8_buffer(),
		"private half of the code's key": number, "old key": given.to_utf8_buffer(), "old key's bytes": given.hex_decode(),
		"old key's name": given.sha256_text().left(OldKeys.NAMED).hex_decode(),
		"private half": Marshalls.base64_to_raw("".join(Array(inside.split("\n")).filter(func(l: String) -> bool: return not l.begins_with("-----")))).slice(-600, -500)}
	_check(secrets.values().all(func(v: PackedByteArray) -> bool: return not v.is_empty())
		and secrets.keys().filter(func(k: String) -> bool: return all.contains((secrets[k] as PackedByteArray).hex_encode())).is_empty(),
		"neither the password, the code, a key a server gave nor the private half of either key passes it: %d bytes" % (all.length() / 2))
	b.tcp.stop()
	# What each does to the game's messages, or to the server's; `n` of the passed on so far.
	var order := Protocol.encode(Protocol.request(Protocol.CRAFT_PAUSE, 50, [true]))
	var tricks := {
		"another name in the hello": func(bytes: PackedByteArray, of_game: bool, n: int) -> Array:
			if of_game and n == 0:
				var hello: Array = bytes_to_var(bytes)
				hello[2][2] = "Ваня"
				return [var_to_bytes(hello)]
			return [bytes],
		"a request added": func(bytes: PackedByteArray, of_game: bool, n: int) -> Array:
			return [bytes, order + Seal.random(Seal.TAG)] if of_game and n == 2 else [bytes],
		"a request changed": func(bytes: PackedByteArray, of_game: bool, n: int) -> Array:
			return [order + bytes.slice(-Seal.TAG)] if of_game and n == 2 else [bytes],
		"a request twice": func(bytes: PackedByteArray, of_game: bool, n: int) -> Array:
			return [bytes, bytes] if of_game and n == 2 else [bytes],
		"a request held back": func(bytes: PackedByteArray, of_game: bool, n: int) -> Array:
			return [] if of_game and n == 2 else [bytes],
		"the server's word changed": func(bytes: PackedByteArray, of_game: bool, n: int) -> Array:
			var other := bytes.duplicate()
			other[8] ^= 1
			return [other] if not of_game and n == 1 else [bytes],
	}
	var port := DOOR + 2
	for trick: String in tricks:
		var one := Seal.make_key()
		var m := Between.new(port, url)
		door_socks.append(m)
		m.change = func(bytes: PackedByteArray, of_game: bool) -> Array:
			return tricks[trick].call(bytes, of_game, (m.of_game if of_game else m.of_server).size() - 1)
		var c := _comes("Аня %d" % port, one, port)
		# Once welcomed the game asks for two things: what a trick lets through is done.
		var asked := []
		var ended := _talk(func() -> bool:
			if c[1].done and asked.is_empty():
				asked.append(c[0].net.request(Protocol.CRAFT_PAUSE, [false]))
				c[0].net.request(Protocol.CRAFT_PAUSE, [false])
			return c[0].ended)
		var a = door.accounts.get(_key_of(one))
		var paused: bool = a != null and a.link.workshop.paused
		_check(ended and not paused and door.players().all(func(x) -> bool: return x.name != "Ваня")
			and c[0].close_code == (-1 if trick.contains("server") else Protocol.CLOSE_SEAL),
			"%s: the connection ends and nothing of it is done (%s, %d, paused %s)" % [trick, ended, c[0].close_code, paused])
		m.tcp.stop()
		door_socks.erase(m)
		m.change = Callable()
		port += 1


## Whoever says another's public half (every server they come to has it), or whose hash stands in the
## world's folder, is not let in as them: only the device's private half reads the server's secret.
func _test_claimed() -> void:
	var device := Seal.make_key()
	var came := _comes("Боря", device)
	_check(_talk(func() -> bool: return came[1].done) and came[1].value.get("ok") == true, "a player comes in: %s" % [came[1].value])
	var a = door.accounts[_key_of(device)]
	door.access.owners[a.key] = "Боря"
	var thief := _comes("Боря", Seal.make_key())
	thief[0].say_hello([Protocol.VERSION, Protocol.code_version(), "Боря", Seal.public_of(device), Seal.random(Seal.SALT)])
	_check(_talk(func() -> bool: return thief[0].ended) and not thief[1].done and thief[0].close_code == Protocol.CLOSE_SEAL
		and a.peer != null and not came[0].ended and door.security_log[-1].what == "seal",
		"one who only knows another's public half is not let in as them, nor puts them out: %d" % thief[0].close_code)
	# A server that calls itself this world: what a game shows it opens nothing here.
	var heard := [came[0]._hello, came[0].seal.proof("тайна")]
	var again := _comes("Боря", Seal.make_key())
	again[0]._hello = heard[0]
	_check(_talk(func() -> bool: return again[0].ended) and again[0].close_code == Protocol.CLOSE_SEAL and not came[0].ended,
		"nor by a hello heard before, said again")
	_check(door.accounts.values().filter(func(x) -> bool: return x.name == "Боря").size() == 1, "there is one of them still")


## A character of before protocol 16 goes over to the device of who has its key, with all the server's lists say of
## them, once; not to one whose password is wrong, nor to a device that has a character here.
func _test_come_over() -> void:
	var store: ServerStore = door.store
	var record: Dictionary = ServerStore.record_of(door.accounts.values()[0])
	var left := func(key: String, id: int, saved: String) -> String:
		var file := ServerStore.player_file(Server.kept(key))
		store.store.write_json(file, record.merged({"id": id, "name": "Давно", "saved": saved}, true))
		return file
	var given: Array[String] = []
	for i in 4:
		given.append(Seal.random(16).hex_encode())
	var older: String = left.call(given[0], 70, "2026-11-01T10:00:00")
	var newer: String = left.call(given[1], 71, "2026-12-01T10:00:00")
	var lists: Array = Server.BY_KEY.filter(func(k: String) -> bool: return k != "banned_keys")
	for i in lists.size():
		door.access[lists[i]][Server.kept(given[i % 2])] = "Давно"
	door.access.listed_keys["давно"] = Server.kept(given[1])
	door.access.listed.append("давно")
	var device := Seal.make_key()
	var key := _key_of(device)
	var there := func(file: String) -> bool: return FileAccess.file_exists(store.store.dir.path_join(file))
	var wrong := _comes("Давно", device, DOOR, "не та", given)
	_check(_talk(func() -> bool: return wrong[1].done) and wrong[1].value.get("why") == Protocol.WHY_PASSWORD and there.call(older) and there.call(newer),
		"with the wrong password nothing goes over: %s" % [wrong[1].value])
	var came := _comes("Давно", device, DOOR, "тайна", given)
	_check(_talk(func() -> bool: return came[1].done) and came[1].value.get("ok") == true and came[1].value.get("id") == 71
		and there.call(ServerStore.player_file(key)) and not there.call(newer) and there.call(older),
		"the character saved last of the keys shown is the device's from now on: %s" % [came[1].value.get("id")])
	var kept: Dictionary = store.read_access()
	_check(lists.size() == 4 and lists.all(func(k: String) -> bool: return door.access[k].has(key) and kept[k].has(key))
		and door.access.listed_keys["давно"] == key and kept.listed_keys["давно"] == key
		and not JSON.stringify(kept).contains(Server.kept(given[0])) and not JSON.stringify(kept).contains(Server.kept(given[1])),
		"with its roles, its rights and its place on the list, saved")
	# The same key shown from another device, and the one left from the device that has its character.
	var late := _comes("Поздний", Seal.make_key(), DOOR, "тайна", [given[1]])
	_check(_talk(func() -> bool: return late[1].done) and late[1].value.get("ok") == true and late[1].value.get("id") > 71 and late[1].value.get("host") == false,
		"a key whose character went over is nobody's: %s" % [late[1].value.get("id")])
	var back := _comes("Давно", device, DOOR, "тайна", [given[0]])
	_check(_talk(func() -> bool: return back[1].done) and back[1].value.get("id") == 71 and there.call(older), "a device that has a character here keeps it")
	# A ban goes over too, so it holds when the old key is shown no more.
	door.access.banned_keys[Server.kept(given[2])] = "Злой"
	var bad := Seal.make_key()
	var first := _comes("Добрый", bad, DOOR, "тайна", [given[2]])
	_check(_talk(func() -> bool: return first[1].done) and first[1].value.get("why") == Protocol.WHY_BANNED, "one banned by an old key is not let in: %s" % [first[1].value])
	var second := _comes("Добрый", bad)
	_check(_talk(func() -> bool: return second[1].done) and second[1].value.get("why") == Protocol.WHY_BANNED, "nor when they show it no more")
	# One who read in the folder how a record is named, but has not the key.
	var folder: String = left.call(given[3], 90, "2026-12-01T10:00:00")
	var reader := _comes("Чужой", Seal.make_key(), DOOR, "тайна", [Server.kept(given[3]).get_slice(":", 1).left(32)])
	_check(_talk(func() -> bool: return reader[1].done) and reader[1].value.get("id") != 90 and there.call(folder), "a record's name in the folder is no key to it")


## The world's own character (OwnPlayer: the one single player goes on as) is let in only by its player's key, of which
## the folder has the hash alone: not to one who says the public half of it, who read the hash or the file's name
## there, who goes by their name, nor to the server's owner.
func _test_own_character() -> void:
	var store: ServerStore = door.store
	var device := Seal.make_key()
	var key := _key_of(device)
	# As a game of before protocol 32 saved it: by the key of their device.
	var by_device := Server.KEPT + Seal.name_of(Seal.public_of(device))
	var record: Dictionary = ServerStore.record_of(door.accounts.values()[0]).merged({"id": 140, "key": by_device, "name": "Хозяйка", "hands": {"active": 1}}, true)
	store.store.write_json(OwnPlayer.FILE, record)
	store.own = OwnPlayer.settle(store.store.dir, [], {"own": 140})
	_check(store.own.id == 140 and store.own.key == by_device and store.next_player() > 140, "the folder says whose world it is: %s" % [store.own.id])
	var there := func(file: String) -> bool: return FileAccess.file_exists(store.store.dir.path_join(file))
	var hash := by_device.get_slice(":", 1)
	var shown: Array[String] = [hash.left(32), hash.right(32)]
	var thief := _comes("Хозяйка", Seal.make_key(), DOOR, "тайна", shown)
	_check(_talk(func() -> bool: return thief[1].done) and thief[1].value.get("ok") == true and thief[1].value.get("id") < 140 and there.call(OwnPlayer.FILE),
		"one who read the folder is a player like any: %s" % [thief[1].value.get("id")])
	door.make_host(thief[1].value.get("id"))
	thief[0].leave()
	_talk(func() -> bool: return thief[0].ended)
	var liar := _comes("Хозяйка", Seal.make_key())
	liar[0].say_hello([Protocol.VERSION, Protocol.code_version(), "Хозяйка", Seal.public_of(device), Seal.random(Seal.SALT)])
	_check(_talk(func() -> bool: return liar[0].ended) and not liar[1].done and not door.accounts.has(key) and store.own.key == by_device,
		"nor is one who says its public half let in")
	# A key a server gave them before has a character of its own here: what the lists say of it is theirs, it is not.
	var given := Seal.random(16).hex_encode()
	var older := ServerStore.player_file(Server.kept(given))
	store.store.write_json(older, record.merged({"id": 120, "name": "Давно"}, true))
	door.access.authors[Server.kept(given)] = "Давно"
	var came := _comes("Другая", device, DOOR, "тайна", [given])
	_check(_talk(func() -> bool: return came[1].done) and came[1].value.get("id") == 140 and door.role_of(key) == Server.ROLE_PLAYER and store.is_own(key),
		"whoever holds the key is, under any name, with no rights over the server by it: %s" % [came[1].value.get("id")])
	_check(there.call(older) and door.access.authors.has(key) and not door.access.authors.has(Server.kept(given)),
		"their other character stays, the rights go over")
	var a = door.accounts[key]
	_check(door.keeps(a) and door.next_id > 140, "kept from the first moment, the next newcomer past their number")
	store.leave(a)
	var kept: Dictionary = store.read_player(key)
	_check(kept.name == "Другая" and kept.key == key and kept.hands == {"active": 1.0} and not there.call(ServerStore.player_file(key)),
		"their record stays the world's own, with what the server knows nothing of: %s" % [kept.keys()])
	# By a new code they are still the one whose world it is, and by the old one nobody is.
	var none: Array[String] = []
	var next := CharacterCode.make()
	var chain := _moves([CharacterCode.of_device(device), next])
	var again := _comes("Другая", device, DOOR, "тайна", none, {"key": CharacterCode.key_of(next), "moves": chain})
	_check(_talk(func() -> bool: return again[1].done and came[0].ended) and again[1].value.get("id") == 140 and store.is_own(_key_of_code(next))
		and not store.is_own(key) and store.read_player(_key_of_code(next)).key == _key_of_code(next), "a new code is theirs too: %s" % [again[1].value.get("id")])
	var late := _comes("Другая", device)
	_check(_talk(func() -> bool: return late[1].done) and late[1].value.get("why") == Protocol.WHY_CHANGED and not again[0].ended, "the one given up is not: %s" % [late[1].value])
	again[0].leave()
	_talk(func() -> bool: return again[0].ended)
	store.own = {}
	_check(not store.has_player(key), "a server that does not know whose world it is has nobody of that key")
	# One who has not been in their world yet: their number waits for them, and the land set down by it.
	store._leaving.clear()
	DirAccess.remove_absolute(store.store.dir.path_join(OwnPlayer.FILE))
	var host := Seal.make_key()
	store.own = {"record": {"id": 200, "key": _key_of(host)}, "id": 200, "key": _key_of(host), "ask": false}
	var land = door.session.territory
	land.from_dict({"claims": [{"id": 1, "center": [2, 0, 2], "by": 200, "name": ""}, {"id": 2, "center": [20, 0, 20], "by": 201, "name": "Соседка"}]})
	var newcomers := func() -> int: return door._new_at.values().reduce(func(n: int, times: Array) -> int: return n + times.size(), 0)
	var were: int = newcomers.call()
	# On a device their code was entered on: their world knows them all the same.
	var first := _comes("Новая", host, DOOR, "тайна", none, {"key": CharacterCode.key_of(CharacterCode.of_device(host)), "entered": true, "asks": true})
	_check(_talk(func() -> bool: return first[1].done) and first[1].value.get("id") == 200 and door.keeps(door.accounts[_key_of(host)]) and newcomers.call() == were,
		"the one whose world it is comes in by their own number and is kept, no newcomer: %s" % [first[1].value.get("id")])
	_check(land.claims[1].name == "Новая" and land.claims[2].name == "Соседка", "their land goes by their name, no other's: %s" % [land.claims.values().map(func(c: Dictionary) -> String: return c.name)])
	store.own = {}


## The player whose computer a server is on says at its door by which keys they go (HostDoor, Server.owned_by): the world's
## own character is theirs, but for one another plays now, one who has a character of their own here and one who gave the
## code up.
func _test_owned_by() -> void:
	var store: ServerStore = door.store
	var none: Array[String] = []
	var ends := func(c: Array) -> bool:
		c[0].leave()
		return _talk(func() -> bool: return c[0].ended)
	# Played alone by one who had no key yet, then by a server that nobody told whose computer it is on.
	var record: Dictionary = ServerStore.record_of(door.accounts.values()[0]).merged({"id": 240, "name": "Вика", "hands": {"active": 1}}, true)
	store.store.write_json(OwnPlayer.FILE, record)
	store.own = OwnPlayer.settle(store.store.dir, [], {"own": 240})
	_check(store.own.id == 240 and store.own.key == "", "a world whose player had no key says no key")
	var settled := store.own
	store.own = {"record": {"id": 240}, "id": 240, "key": "", "ask": false}
	door.owned_by(["one"], [])
	_check(store.own.key == "", "a number whose character is not here is no newcomer's")
	store.own = settled
	door.owned_by([""], [])
	_check(store.own.key == "", "one who has no key yet gets nothing")
	var pc := Seal.make_key()
	var key := _key_of(pc)
	door.owned_by([key, "an older one"], [])
	var came := _comes("Вика", pc)
	_check(_talk(func() -> bool: return came[1].done) and came[1].value.get("id") == 240 and store.is_own(key) and store.own.record.hands == {"active": 1.0},
		"the player of the computer comes in as the world's own character: %s" % [came[1].value.get("id")])
	door.accounts[key].link.who.inventory.add("materials:planks", 5)
	# A character of another code is played on that computer from now on.
	var code := CharacterCode.make()
	var other := _key_of_code(code)
	door.owned_by([other], [key])
	_check(store.is_own(key) and not came[0].ended, "nobody is put out for it")
	_check(ends.call(came), "the game is left")
	door.owned_by([other], ["another's"])
	_check(store.is_own(key), "a character of another player (a folder copied here) stays theirs")
	door.owned_by([other], [key])
	var again := _comes("Вика", pc, DOOR, "тайна", none, {"key": CharacterCode.key_of(code), "entered": true})
	_check(_talk(func() -> bool: return again[1].done) and again[1].value.get("id") == 240 and store.is_own(other) and not door.accounts.has(key)
		and door.accounts[other].link.who.inventory.count("materials:planks") == 5,
		"it is the world's own as it was left, as a game alone would have it: %s" % [again[1].value.get("id")])
	_check(ends.call(again), "the game is left again")
	door.owned_by([key, other], [other])
	_check(store.is_own(other), "one of the keys is the world's already: nothing changes hands")
	var guest := Seal.make_key()
	var met := _comes("Гостья", guest)
	_check(_talk(func() -> bool: return met[1].done) and ends.call(met), "a guest was here")
	door.owned_by([_key_of(guest)], [other])
	_check(store.is_own(other), "who has a character of their own here goes on as it")
	var gone := _key_of_code(CharacterCode.make())
	door.access.retired.append(ServerStore.player_name(gone))
	door.owned_by([gone], [other])
	_check(store.is_own(other), "nothing is given to a code that was given up")
	store.own = {}
	store._leaving.clear()
	DirAccess.remove_absolute(store.store.dir.path_join(OwnPlayer.FILE))


## The owner's role goes from one player to another by the command `owner`: whoever had it is a player like any other,
## whoever makes the server in the game again does not get it back. One who makes it out of a world given to them is its one
## owner whatever its lists say, and comes in whatever they say.
func _test_owner() -> void:
	var store: ServerStore = door.store
	var was: Dictionary = door.access.duplicate(true)
	door._new_at.clear()
	var comes := func(name: String, device: CryptoKey) -> Dictionary:
		var c := _comes(name, device)
		_check(_talk(func() -> bool: return c[1].done) and c[1].value.get("ok") == true, "%s comes in: %s" % [name, c[1].value])
		return {"sock": c[0], "id": c[1].value.get("id"), "key": _key_of(device)}
	# What the server says to the player of `key` alone (the test's door sends nothing out by itself).
	var told := func(key: String) -> Array:
		return door.accounts[key].link.outbox.map(Protocol.decode).filter(func(m: Array) -> bool: return m[0] is String and m[0] == Protocol.HEARD) \
			.map(func(m: Array) -> String: return Lang.t(m[1][2]))
	var uma: Dictionary = comes.call("Ума", Seal.make_key())
	var fyodor: Dictionary = comes.call("Фёдор", Seal.make_key())
	var roles := func() -> Array: return [door.role_of(uma.key), door.role_of(fyodor.key)]
	# The lists of the world's folder name who owned it on another computer.
	door.access.owners = {fyodor.key: "Фёдор"}
	door.make_host(uma.id)
	_check(roles.call() == [Server.ROLE_OWNER, Server.ROLE_PLAYER] and door.access.owners == {uma.key: "Ума"}, "whoever makes the server is its one owner: %s" % [roles.call()])
	door.command("op Фёдор", Server.ROLE_OWNER)
	_check(door.command("owner Фёдор", door.role_of(fyodor.key)).contains("owner only") and door.command("owner Никто", door.role_of(uma.key)).contains("no such player")
		and door.command("/owner", door.role_of(uma.key)) == "owner: Ума" and roles.call() == [Server.ROLE_OWNER, Server.ROLE_HOST], "a host takes no role, nobody not here is given one")
	_check(door.command("owner %d" % fyodor.id, door.role_of(uma.key)) == "owner: Фёдор" and roles.call() == [Server.ROLE_PLAYER, Server.ROLE_OWNER]
		and not door.access.hosts.has(fyodor.key), "the owner hands the role over and keeps nothing of it: %s" % [roles.call()])
	_check(told.call(uma.key) == [Lang.t(Lang.line("[s_owns_the_server_now]", ["Фёдор"]))] and told.call(fyodor.key)[-1] == Lang.t("[you_own_the_server_now]"),
		"both are told: %s, %s" % [told.call(uma.key), told.call(fyodor.key)])
	door.make_host(uma.id)
	door.command("owner Фёдор", Server.ROLE_OWNER)
	_check(roles.call() == [Server.ROLE_PLAYER, Server.ROLE_OWNER], "making the server again does not take it back")
	var next := Server.new(null, Config.new(), {})
	next.take_access(JSON.parse_string(JSON.stringify(store.read_access())))
	_check(next.access.owner_named and next.role_of(fyodor.key) == Server.ROLE_OWNER and next.role_of(uma.key) == Server.ROLE_PLAYER, "nor does its next start")
	_check(door.command("owner Ума") == "owner: Ума" and roles.call() == [Server.ROLE_OWNER, Server.ROLE_PLAYER], "the terminal gives it to anybody")

	# Whose computer the server runs on comes in past the lists of the world given to them; nobody else does.
	var home := Seal.make_key()
	var guest := Seal.make_key()
	for key: String in [_key_of(home), _key_of(guest)]:
		door.access.banned_keys[key] = "Гость"
	door.access.banned_names = ["дома"]
	door.access.listed_only = true
	store.own = {"record": {"id": 300, "key": _key_of(home)}, "id": 300, "key": _key_of(home), "keys": [_key_of(home)], "ask": false}
	var in_door: Dictionary = comes.call("Дома", home)
	_check(in_door.id == 300, "the one whose computer it is comes in, blocked and not on the list")
	var out := _comes("Гость", guest)
	_check(_talk(func() -> bool: return out[1].done) and out[1].value.get("why") == Protocol.WHY_BANNED, "another one blocked does not: %s" % [out[1].value])
	out = _comes("Дома", Seal.make_key())
	_check(_talk(func() -> bool: return out[1].done) and out[1].value.get("why") == Protocol.WHY_BANNED, "nor by their name: %s" % [out[1].value])
	out = _comes("Кто-то", Seal.make_key())
	_check(_talk(func() -> bool: return out[1].done) and out[1].value.get("why") == Protocol.WHY_LIST, "nor one not on the list: %s" % [out[1].value])
	# As a server apart from the game hears it at the door of its world: the world's own character is another's.
	door.owned_by([_key_of(guest)], [])
	var told_in: Dictionary = comes.call("Приезжий", guest)
	_check(told_in.id != 300 and store.is_own(_key_of(home)), "one of whom the game there says so does: %s" % told_in.id)
	store.own = {}
	door.access = was
	for c: Dictionary in [uma, fyodor, in_door, told_in]:
		c.sock.leave()
		_talk(func() -> bool: return c.sock.ended)


## A game that says of its character what `says` gives for the connection's seal (CharacterCode.show).
class Liar extends Socket:
	var says: Callable

	func enter(password := "", mods := "", looks := {}, old: Array[String] = []) -> Connection.Reply:
		return net.request(Protocol.ENTER, [seal.proof(password), mods, looks, OldKeys.hide(seal, old), says.call(seal)])


## Whoever has the code of a character is that character from any device (CharacterCode), and nobody else is, whatever else
## of them they know. A new code takes over what the old one had; the old one comes in no more.
func _test_code() -> void:
	var store: ServerStore = door.store
	var none: Array[String] = []
	var there := func(key: String) -> bool: return FileAccess.file_exists(store.store.dir.path_join(ServerStore.player_file(key)))
	var who := func(code: String, moves := []) -> Dictionary: return {"key": CharacterCode.key_of(code), "moves": moves}
	# One the server knew by the key of their device alone, before protocol 32.
	var phone := Seal.make_key()
	var by_device := Server.KEPT + Seal.name_of(Seal.public_of(phone))
	var record: Dictionary = ServerStore.record_of(door.accounts.values()[0]).merged({"id": 300, "name": "Вера"}, true)
	store.store.write_json(ServerStore.player_file(by_device), record)
	door.access.hosts[by_device] = "Вера"
	var code := CharacterCode.of_device(phone)
	var key := _key_of_code(code)
	var first := _comes("Вера", phone)
	_check(_talk(func() -> bool: return first[1].done) and first[1].value.get("id") == 300 and first[1].value.get("host") == true
		and there.call(key) and not there.call(by_device) and door.access.hosts.has(key) and not door.access.hosts.has(by_device),
		"a character known by its device's key goes over to its code, with its rights: %s" % [first[1].value.get("id")])
	# The other device has a character of its own here: a code entered there leaves them as they are.
	var pc := Seal.make_key()
	var by_pc := Server.KEPT + Seal.name_of(Seal.public_of(pc))
	store.store.write_json(ServerStore.player_file(by_pc), record.merged({"id": 320, "name": "Гость"}, true))
	var second := _comes("Вера", pc, DOOR, "тайна", none, who.call(code).merged({"entered": true}))
	_check(_talk(func() -> bool: return second[1].done and first[0].ended) and second[1].value.get("id") == 300 and first[0].close_code == Server.CLOSE_ELSEWHERE
		and there.call(by_pc), "the code on another device is the same character, and the first device gives way: %s, %d" % [second[1].value.get("id"), first[0].close_code])
	var guest := _comes("Гость", pc)
	_check(_talk(func() -> bool: return guest[1].done) and guest[1].value.get("id") == 320 and there.call(_key_of(pc)) and not second[0].ended,
		"whose own character comes in as before: %s" % [guest[1].value.get("id")])
	_check(WorldStore.is_number(second[1].value.map) and second[1].value.map != first[1].value.map, "each device keeps a map of its own")

	# Who knows all of the character but the code.
	var thief := Seal.make_key()
	var own := CharacterCode.make()
	var heard := CharacterCode.show(Seal.new(Seal.random(Seal.SECRET), Seal.random(300), false), CharacterCode.key_of(code))
	var next := CharacterCode.make()
	var chain := _moves([code, next])
	var lies := {
		"the public half with a signature of their own": func(seal: Seal) -> Array:
			var mine := CharacterCode.show(seal, CharacterCode.key_of(own))
			return [_half(code), mine[1], [], false, false],
		"what the game showed another server": func(_seal: Seal) -> Array: return heard,
		"what a code given up signs": func(_seal: Seal) -> Array: return [_half(code), chain[0][1], [], false, false],
	}
	for lie: String in lies:
		var liar := Liar.new()
		liar.says = lies[lie]
		var c := _comes("Вера", thief, DOOR, "тайна", none, {}, liar)
		_check(_talk(func() -> bool: return liar.ended) and not c[1].done and liar.close_code == Protocol.CLOSE_SEAL and not second[0].ended
			and door.security_log[-1].what == "code", "%s lets nobody in: %d" % [lie, liar.close_code])
	var forged := [[_half(code), CharacterCode.sign_words(CharacterCode.key_of(own), CharacterCode.moved(_half(code), _half(own)))]]
	for moves: Array in [forged, [[_half(code), chain[0][1]]]]:
		var c := _comes("Чужая %d" % randi(), thief, DOOR, "тайна", none, who.call(own, moves))
		_check(_talk(func() -> bool: return c[1].done) and c[1].value.get("ok") == true and c[1].value.get("id") != 300 and there.call(key) and not second[0].ended,
			"nor does a word that another code follows it, but by the code itself: %s" % [c[1].value.get("id")])

	# A new code while the old one plays on another device.
	var next_key := _key_of_code(next)
	door.accounts[key].link.who.inventory.add("materials:planks", 7)
	var wrong := _comes("Вера", phone, DOOR, "не та", none, who.call(next, chain))
	_check(_talk(func() -> bool: return wrong[1].done) and wrong[1].value.get("why") == Protocol.WHY_PASSWORD and not second[0].ended and there.call(key),
		"with the wrong password no code takes over another's place")
	var third := _comes("Вера", phone, DOOR, "тайна", none, who.call(next, chain))
	_check(_talk(func() -> bool: return third[1].done and second[0].ended) and third[1].value.get("id") == 300 and third[1].value.get("host") == true
		and second[0].close_reason == "[code_was_changed]" and not door.accounts.has(key) and there.call(next_key) and not there.call(key)
		and door.accounts[next_key].link.who.inventory.count("materials:planks") == 7,
		"the new code goes on with all the old one had, who came in by that is put out: %s, %s" % [third[1].value.get("id"), second[0].close_reason])
	_check(store.read_access().retired.has(ServerStore.player_name(key)) and store.read_access().hosts.has(next_key), "which is kept with the lists")
	for device: CryptoKey in [pc, phone, thief]:
		var late := _comes("Вера", device, DOOR, "тайна", none, who.call(code))
		_check(_talk(func() -> bool: return late[1].done) and late[1].value.get("why") == Protocol.WHY_CHANGED and not third[0].ended,
			"the code given up comes in from no device: %s" % [late[1].value])
	# A ban goes with the character, whatever the code.
	door.access.banned_keys[next_key] = "Вера"
	var again := CharacterCode.make()
	var banned := _comes("Честная", phone, DOOR, "тайна", none, who.call(again, _moves([code, next, again])))
	_check(_talk(func() -> bool: return banned[1].done and third[0].ended) and banned[1].value.get("why") == Protocol.WHY_BANNED
		and door.access.banned_keys.has(_key_of_code(again)), "one banned is not let in by a new code: %s" % [banned[1].value])
	door.access.banned_keys.clear()
	var free := _comes("Вера", phone, DOOR, "тайна", none, who.call(again, _moves([code, next, again])))
	_check(_talk(func() -> bool: return free[1].done) and free[1].value.get("id") == 300, "let in again they are who they were: %s" % [free[1].value.get("id")])
	# Changed over and over: no more often than new players come.
	door._new_at["local"] = range(Server.NEW_PLAYERS_LOCAL - 1).map(func(_i: int) -> float: return door._now())
	var codes := [code, next, again, CharacterCode.make(), CharacterCode.make()]
	var more := []
	for i in [4, 5]:
		var c := _comes("Вера", phone, DOOR, "тайна", none, who.call(codes[i - 1], _moves(codes.slice(0, i))))
		_talk(func() -> bool: return c[1].done)
		more.append(c[1].value.get("id"))
	_check(more == [300, null] and door.accounts.has(_key_of_code(codes[3])), "one who changes it over and over has to wait, and is who they were by the last one: %s" % [more])
	door._new_at.clear()
	# None of the codes stands in what the server keeps or says.
	var said := JSON.stringify(store.read_access()) + JSON.stringify(door.security_log) + "\n".join(door.lines)
	for file in store.player_names():
		said += FileAccess.get_file_as_string(store.store.dir.path_join(OwnPlayer.file_of(file)))
	_check(codes.all(func(c: String) -> bool: return not said.contains(c) and not said.contains(CharacterCode.shown(c))), "no code stands in the world's folder or the server's words")


## A code entered on a new device before the server has met it by the old one: the player is told, may begin anew all the
## same, and has the character that was here longest once they come in from the old device.
func _test_code_early() -> void:
	var store: ServerStore = door.store
	var none: Array[String] = []
	# The records there are, those that wait for the next save too.
	var records := func() -> Array: return store.player_names() + store._leaving.keys().map(func(f: String) -> String: return f.get_file().get_basename())
	var aside := func() -> int: return records.call().filter(func(n: String) -> bool: return n.begins_with("aside")).size()
	var kept: float = door.newcomer_kept
	door.newcomer_kept = 0.0
	var played: Dictionary = door.session.territory.played
	for longer: bool in [true, false]:
		var old := Seal.make_key()
		var by_device := Server.KEPT + Seal.name_of(Seal.public_of(old))
		var id := 310 if longer else 350
		var name := "Ида" if longer else "Ада"
		store.store.write_json(ServerStore.player_file(by_device), ServerStore.record_of(door.accounts.values()[0]).merged({"id": id, "name": name}, true))
		played[id] = 5.0 if longer else 0.5
		var code := CharacterCode.of_device(old)
		var key := _key_of_code(code)
		var fresh := Seal.make_key()
		var early := _comes(name, fresh, DOOR, "тайна", none, {"key": CharacterCode.key_of(code), "entered": true, "asks": true})
		_check(_talk(func() -> bool: return early[1].done) and early[1].value == {"ok": false, "why": Protocol.WHY_NEW} and not door.accounts.has(key),
			"a server that has not met the code just entered says so: %s" % [early[1].value])
		var anew := _comes(name, fresh, DOOR, "тайна", none, {"key": CharacterCode.key_of(code), "entered": true})
		_check(_talk(func() -> bool: return anew[1].done) and anew[1].value.get("ok") == true and anew[1].value.get("id") != id, "asked again it lets them begin anew")
		played[anew[1].value.id] = 1.0
		var asides: int = aside.call()
		var back := _comes(name, old)
		_check(_talk(func() -> bool: return back[1].done and anew[0].ended) and back[1].value.get("id") == (id if longer else anew[1].value.id),
			"from the old device the one who was here longer goes on: %s of %s and %s" % [back[1].value.get("id"), id, anew[1].value.id])
		_check(aside.call() == asides + 1 and not OwnPlayer.name_of(by_device) in records.call(), "the other one stays in the folder, set aside: %s" % [records.call()])
		var later := _comes(name, fresh, DOOR, "тайна", none, {"key": CharacterCode.key_of(code), "entered": true, "asks": true})
		_check(_talk(func() -> bool: return later[1].done) and later[1].value.get("id") == back[1].value.get("id"), "and from the new device too from then on")
	door.newcomer_kept = kept


## The share of the server's time one connection's requests have (Server.WORK_SHARE): past it
## they wait for their turn, in their order and none lost, while where the body is goes on
## being taken; too many of them waiting are a flood. One client undoing a whole blueprint
## 300 times a second would stop the server for everyone otherwise.
func _test_share_of_time() -> void:
	var p := _socket_player()
	var who = p[2]
	var net := Server.new(p[0], Config.new(), {})
	var a := Server.Account.new()
	a.id = 1
	a.name = "Вася"
	a.key = "k1"
	a.link = p[1].link
	var peer := Server.Peer.new()
	peer.ws = WebSocketPeer.new()
	peer.account = a
	a.peer = peer
	net.accounts["k1"] = a
	var asks = a.link.requests
	var first: int = asks.last_seq
	var ask := func(n: int, now: float) -> void:
		net._take_in_turn(peer, Protocol.encode(Protocol.request(Protocol.RESOW, first + n, [n % 2 == 0])), now, false)
	var t := 1000.0
	for i in 200:
		ask.call(i + 1, t)
	_check(asks.last_seq == first + 200 and peer.waiting.is_empty(), "two hundred ordinary requests at once are all done at once")
	net._count_work(peer, 5.0)
	_check(peer.worked == Server.WORK_MOST, "one long piece of work counts WORK_MOST at most")
	var spot := Vector3i(8, 2, 8)
	var block := "materials:planks"
	who.teleport(Vector3(spot) * WorldData.CELL)
	who.inventory.add(block, 1)
	who.hands = [block, ""]
	net._take_in_turn(peer, Protocol.encode(Protocol.request(Protocol.PLAN, first + 201, ["line", spot, spot, 1, 1, false, 0])), t, false)
	for i in 2:
		ask.call(202 + i, t)
	_check(asks.last_seq == first + 200 and peer.waiting.size() == 3, "after it the player's requests wait")
	var at: Vector3 = who.at
	net._take_in_turn(peer, Protocol.encode(Protocol.event(Protocol.INPUT, _input(at, who.feet_cell, ["", ""], false, Vector2i(1, 0)))), t, true)
	_check(who.facing == Vector2i(1, 0) and who.held() == "", "where the body is, how it faces and what it holds is taken all the same")
	var most := (Server.WORK_MOST - Server.WORK_BURST) / Server.WORK_SHARE
	net._take_waiting(peer, t + most - 0.1)
	_check(asks.last_seq == first + 200, "the wait is as long as the work was")
	ask.call(204, t + most + 0.1)
	_check(asks.last_seq == first + 200 and peer.waiting.size() == 4, "a new one goes behind those waiting")
	net._take_waiting(peer, t + most + 0.1)
	_check(asks.last_seq == first + 204 and peer.waiting.is_empty() and peer.waiting_bytes == 0 and who.resow == true and most <= 2.0,
		"and in %.0f s at most they are done, in their order" % most)
	_check(p[0].plans.cells.has(spot) and who.held() == "", "with what the hands held when they were asked: a block, drawn after it was put away")
	_check(net.security_log.is_empty(), "a short wait is nothing to write down")
	# As many as the rate lets through, with no time for any of them.
	net._count_work(peer, 5.0)
	for i in Server.WAITING_NOTED:
		ask.call(300 + i, t + most + 0.1)
	_check(net.security_log.size() == 1 and net.security_log[0].what == "load" and peer.close_code == 0, "many waiting are noted for the host")
	var small := PackedByteArray([1])
	var many := Server.Peer.new()
	for i in Server.WAITING_MOST:
		net._keep_waiting(many, small)
	_check(many.close_code == 0 and many.waiting.size() == Server.WAITING_MOST, "WAITING_MOST may wait")
	for i in 2:
		net._keep_waiting(many, small)
	_check(many.close_code == Server.CLOSE_FLOOD and many.waiting.is_empty(), "one more is a flood: put out, and nothing more is kept")
	# A few big ones are as much.
	var fat := Server.Peer.new()
	var piece := PackedByteArray()
	piece.resize(Server.INBOUND)
	for i in Server.WAITING_BYTES / Server.INBOUND + 1:
		net._keep_waiting(fat, piece)
	_check(fat.close_code == Server.CLOSE_FLOOD, "so are their bytes")
	# An INPUT too big to be one is a message like any other: reading it is counted.
	_check(not Protocol.is_input(Protocol.encode(Protocol.event(Protocol.INPUT, ["x".repeat(Protocol.INPUT_BYTES)])))
		and Protocol.is_input(Protocol.encode(Protocol.event(Protocol.INPUT,
			_input(at, who.feet_cell, ["x".repeat(ServerPlayer.ID_MOST), "y".repeat(ServerPlayer.ID_MOST)]))) + Seal.random(Seal.TAG)),
		"an INPUT is no longer than one can be, its tag with it")


## Who may give which command (Server.COMMANDS).
func _test_commands() -> void:
	var cfg := Config.new()
	var net := Server.new(null, cfg, {})
	_check(net.command("stop", Server.ROLE_HOST).contains("owner") and not net.stopping, "a host may not stop the server")
	_check(net.command("op кто-то", Server.ROLE_HOST).contains("owner"), "nor give others the commands")
	_check(net.command("owner", Server.ROLE_HOST) == net.refusal("owner", "", Server.ROLE_HOST) and net.command("owner") == "owner: the terminal only"
		and net.command("owner кто-то").contains("no such player") and not net.access.owner_named, "nor hand the owner's role over, which nobody gets who is not here")
	net.load_words = func() -> PackedStringArray: return PackedStringArray(["load: 1%", "by step"])
	_check(net.command("load", Server.ROLE_PLAYER).contains("owner") and net.command("load", Server.ROLE_HOST) == "load: 1%\nby step",
		"how the server keeps up is for a host")
	_check(net.command("who", Server.ROLE_PLAYER).contains("owner") and net.command("who", Server.ROLE_HOST).begins_with("Players"),
		"a player gives none; a host gives theirs")
	_check(net.command("nothing at all").begins_with("unknown"), "an unknown command is named as such")
	_check(net.command("reload", Server.ROLE_PLAYER).contains("owner"), "a player may not read the mods' data again")
	var asked: Array = []
	net.test_command = func(rest: String, _role: int) -> String:
		asked.append(rest)
		return "ок"
	_check(Lang.t(net.command("test bot+", Server.ROLE_PLAYER)).contains("host") and asked.is_empty(),
		"a player gives «test» on no server but a playtest one")
	_check(net.command("test bot+", Server.ROLE_HOST) == "ок" and asked == ["bot+"], "a host gives it on any")
	cfg.playtest = true
	_check(net.command("test bot-", Server.ROLE_PLAYER) == "ок" and asked == ["bot+", "bot-"], "on a playtest one any player gives it")
	_check(TestCommands.find_world("../saves").is_empty() and TestCommands.find_world("a/b").is_empty()
		and TestCommands.find_world("").is_empty(), "«test world» takes a folder's name, never a path")
	for address: String in ["10.0.0.5", "10.0.0.5", "10.0.0.6", "127.0.0.1"]:
		var peer := Server.Peer.new()
		peer.address = address
		peer.fetching = true
		net.peers.append(peer)
	_check(net._fetching("10.0.0.5") == 2 and net._fetching() == 4 and Server._local("127.0.0.1") and not Server._local("10.0.0.5"),
		"the links taking the mods' files are counted by address too, this machine's apart (FETCHING_PER_ADDRESS)")
	net.peers.clear()
	# Another world or other mods, or stopping, are the owner's off a playtest server (WA-015),
	# decided in the one table with every other command (Server.refusal, audit NET-8).
	cfg.playtest = false
	_check(["world x", "new 5", "new test", "new demo", "mod on", "stop"].all(func(c: String) -> bool:
		return net.refusal("test", c, Server.ROLE_HOST).contains("owner") and net.command("test " + c, Server.ROLE_HOST).contains("owner")),
		"a host may not change the server's world or mods, nor stop it")
	_check(net.refusal("test", "world nowhere", Server.ROLE_OWNER) == "" and net.refusal("test", "bot+", Server.ROLE_HOST) == "",
		"its owner may; a host gives the rest")
	cfg.playtest = true
	_check(net.refusal("test", "world nowhere", Server.ROLE_PLAYER) == "" and net.refusal("test", "stop", Server.ROLE_PLAYER) == "",
		"and anyone on a playtest server")
	cfg.playtest = false
	cfg.take_args(PackedStringArray(["--playtest", "--minutes", "-5", "--bots", "-2"]))
	_check(cfg.playtest and cfg.minutes == 0 and cfg.bots == 0, "a playtest server's numbers from the command line are never below 0")
	net.access.hosts["k"] = "Аня"
	net.access.owners["o"] = "Боря"
	_check(net.role_of("k") == Server.ROLE_HOST and net.role_of("o") == Server.ROLE_OWNER and net.role_of("x") == Server.ROLE_PLAYER,
		"the roles come from the server's lists")
	net.access.hosts.erase("k")
	_check(net.role_of("k") == Server.ROLE_PLAYER, "and a role taken away is gone at once")
	var old := {"owners": {"o2": "Боря"}, "hosts": {"k2": "Аня"}, "banned_keys": {"b2": "Злой"},
		"listed_keys": {"аня": "k2"}, "listed": ["аня"]}
	_check(net.take_access(old) and net.role_of(Server.kept("o2")) == Server.ROLE_OWNER and net.role_of(Server.kept("k2")) == Server.ROLE_HOST
		and not JSON.stringify(net.access).contains("o2") and not JSON.stringify(net.access).contains("\"k2\"")
		and net.access.listed_keys["аня"] == Server.kept("k2"), "an old save's keys are kept as their hashes")
	_check(not net.take_access(net.access.duplicate(true)) and net.role_of(Server.kept("o2")) == Server.ROLE_OWNER,
		"a save already hashed is taken as it is")


## The journal of fights (FightLog, backlog 2щ item 5 and 2э item 4) is the host's: a player gets none of it by a
## command. What the server notes in it of each player connected: how long they are here, its work their requests took,
## the steps and the requests it refused them.
func _test_fight_log() -> void:
	var p := _socket_player()
	var s: Session = p[0]
	var who = p[2]
	var net := Server.new(s, Config.new(), {})
	var a := Server.Account.new()
	a.id = 1
	a.name = "Вася"
	a.key = "k1"
	a.link = p[1].link
	var peer := Server.Peer.new()
	peer.ws = WebSocketPeer.new()
	peer.account = a
	a.peer = peer
	net.accounts["k1"] = a
	_check(["kills", "stats", "kills Вася", "/stats 1"].all(func(line: String) -> bool:
		return net.command(line, Server.ROLE_PLAYER).contains("owner")), "a player is not shown who killed whom nor anyone's numbers")
	_check(net.command("kills", Server.ROLE_HOST) == "killed by players: 0 deaths kept" and net.command("stats").begins_with("players in fights: 0"),
		"a host is, with nothing in them yet")
	var noted := func(what: String) -> float: return s.fight_log.counts.get(1, {}).get(what, 0)
	var t := 100.0
	net._note_fighters(t)
	net._count_work(peer, 0.5)
	who.refused_moves += 3
	net._note_fighters(t + Server.NOTED_EVERY - 1.0)
	_check(s.fight_log.counts.is_empty(), "the numbers are not taken every frame")
	net._note_fighters(t + Server.NOTED_EVERY)
	_check(noted.call("time") == Server.NOTED_EVERY and noted.call("work") == 0.5 and noted.call("steps") == 3, "but every few seconds: %s" % [s.fight_log.counts])
	who.refused_moves = 1
	net._note_fighters(t + 2.0 * Server.NOTED_EVERY)
	_check(noted.call("time") == 2.0 * Server.NOTED_EVERY and noted.call("work") == 0.5 and noted.call("steps") == 3, "each once, and a character made anew takes none back")
	a.peer = null
	net._note_fighters(t + 3.0 * Server.NOTED_EVERY)
	_check(noted.call("time") == 2.0 * Server.NOTED_EVERY, "one who is not connected is not counted")
	a.peer = peer
	net._on_flagged("pace", "dig: 2.0 s of work ahead", "k1")
	net._on_flagged("malformed", "dig", "k1")
	net._on_flagged("pace", "dig", "nobody")
	_check(noted.call("pace") == 1 and s.fight_log.counts.size() == 1, "a request that came too fast is, one of another trouble is not")
	var at := FightLog.unix()
	s.fight_log.from_saved([
		{"at": at - 90000, "by": 1, "who": "Вася", "to": 2, "whom": "Боря", "item": "", "cause": "fall", "x": 4, "z": -7, "land": "", "n": 1, "from": at - 90000},
		{"at": at - 60, "by": 2, "who": "Боря", "to": 1, "whom": "Вася", "item": "tools:wooden_sword", "cause": "", "x": 5, "z": 6, "land": "Лисы", "n": 3, "from": at - 780},
	], {"1": {"name": "Вася", "killed": 1, "died": 1, "hit": 3, "missed": 1, "steps": 12, "pace": 4, "work": 36.0, "time": 7200.0},
		"2": {"name": "Боря", "killed": 5}})
	var lines := net.command("/kills", Server.ROLE_HOST).split("\n")
	_check(lines.size() == 3 and lines[1].ends_with("Вася (1) killed Боря (2) with bare hands, died of fall in the fight at 4, -7")
		and lines[2].ends_with("Боря (2) killed Вася (1) with tools:wooden_sword at 5, 6, land of Лисы: 3 in a row in 12 min"), "who, whom, with what, where and how many times in a row: %s" % [lines])
	lines = net.command("stats").split("\n")
	_check(lines.size() == 3 and lines[1].begins_with("  Боря (2): killed 5, died 0, hit 0 of 0;")
		and lines[2] == "  Вася (1): killed 1, died 1, hit 3 of 4 (75%); refused 12 steps, 4 requests too fast; 0.5% of the server's time in 2.0 h",
		"a line for each player, who killed most first: %s" % [lines])
	_check(net.command("stats вася").split("\n").size() == 2 and net.command("kills 2").split("\n").size() == 3 and net.command("stats Гоша") == "no such player in the journal: Гоша",
		"of one player by the name or the number")
	net.peers.clear()
	a.peer = null


## Who may cheat on a server by its one setting (Config.cheats, the command «cheats», Server.may_cheat):
## nobody as it comes, its hosts, the players its owner named too, everyone.
func _test_cheats_setting() -> void:
	var cfg := Config.new()
	var net := Server.new(null, cfg, {})
	net.access.owners["o"] = "Боря"
	net.access.hosts["h"] = "Аня"
	# Вася took the number of Гоша for a name: a number is always the player of that number.
	for one: Array in [["g", 7, "8"], ["v", 8, "Гоша"]]:
		var a := Server.Account.new()
		a.key = one[0]
		a.id = one[1]
		a.name = one[2]
		net.accounts[a.key] = a
	var may := func() -> Array: return ["o", "h", "g", "v", "x"].filter(func(k: String) -> bool: return net.may_cheat(k))
	_check(cfg.cheats == "off" and may.call() == [], "as a server comes nobody may cheat, its owner and hosts either")
	_check(net.command("cheats all", Server.ROLE_HOST).contains("owner") and net.command("cheats add 8", Server.ROLE_HOST).contains("owner")
		and cfg.cheats == "off" and net.access.cheaters.is_empty(), "a host by «op» neither changes it nor names players")
	var kept: Array = []
	net.keep_setting = func(key: String) -> bool:
		kept.append([key, cfg.get(key)])
		return true
	net.command("cheats host", Server.ROLE_OWNER)
	_check(may.call() == ["o", "h"] and kept == [["cheats", "host"]], "«host»: its owner and hosts; the settings file keeps it: %s" % [kept])
	net.command("cheats listed")
	_check(may.call() == ["o", "h"], "«listed» with nobody named: they alone")
	net.command("cheats add 8")
	_check(may.call() == ["o", "h", "v"] and net.access.cheaters == {"v": "Гоша"} and kept.size() == 2,
		"and the player named, by their number, not one who took it for a name: %s" % [net.access.cheaters])
	_check(net.command("cheats add Никто").contains("no such player") and net.access.cheaters.size() == 1, "nobody of no name is named")
	net.command("cheats host")
	_check(may.call() == ["o", "h"], "the named ones may not while the setting is another")
	net.command("cheats listed")
	net.accounts.erase("v")
	_check(may.call() == ["o", "h", "v"] and net.command("cheats").contains("listed; chosen players: Гоша"),
		"they are remembered, away too, and the command alone tells it")
	_check(net.command("cheats remove Вася").begins_with("not among") and net.command("cheats remove гоша").begins_with("cheats: listed")
		and may.call() == ["o", "h"], "one away is taken off by their name")
	net.command("cheats all")
	_check(may.call() == ["o", "h", "g", "v", "x"], "«all»: everyone")
	_check(net.command("cheats everyone").begins_with("cheats off|") and cfg.cheats == "all", "a word that is no setting changes nothing")
	cfg.cheats = "everyone"
	_check(cfg.cheats == "off" and may.call() == [], "and from a file it is «off»")
	_check(net.take_access({"cheaters": {"k9": "Вася"}}) and net.access.cheaters == {Server.kept("k9"): "Вася"},
		"the old keys of a save's list are kept by their hashes, as the others")


## A player is told whether they may cheat as it changes (Server._tell_cheats, Protocol.CHEATS_MAY). Taken
## away, it puts their own switches back; the world's stay for the others who may, until nobody may.
func _test_cheats_told() -> void:
	var p := _socket_player()
	var s: Session = p[0]
	var link = p[1].link
	var who = p[2]
	var cfg := Config.new()
	cfg.rules = {"tool_wear": false}
	s.rules.tool_wear = false
	var net := Server.new(s, cfg, {})
	var a := Server.Account.new()
	a.id = 1
	a.key = "g"
	a.name = "Вася"
	a.link = link
	net.accounts["g"] = a
	var told := func() -> Array:
		link.outbox.clear()
		net._tell_cheats()
		var out: Array = []
		for bytes: PackedByteArray in link.outbox:
			var msg := Protocol.decode(bytes)
			out.append([msg[0], msg[1][2] if msg[0] == Protocol.HEARD else msg[1]])
		return out
	var day := cfg.day_speed()
	s.clock.time_speed = day
	_check(told.call() == [[Protocol.CHEATS_MAY, [false, "off", day]]] and told.call() == [],
		"one who comes in is told once that they may not, with no line in the chat")
	net.command("cheats all")
	_check(told.call() == [[Protocol.CHEATS_MAY, [true, "all", day]], [Protocol.HEARD, "[you_may_cheat_here]"]],
		"permitted, they are told in the chat too")
	var req: Requests = link.requests
	req.may_cheat = net.may_cheat("g")
	req.day_speed = day
	req.own_rules = cfg.rules
	var switches := {"speed": 4.0, "noclip": true, "hunger": false, "skill": 10.0, "free_build": true, "tool_wear": true,
		"boost": 10.0, "moon": 0.5, "air_temp": 30.0, "wind": 2.0, "wind_dir": 1.0, "weather": 4, "decay_days": 1.0,
		"phenomenon": "biomes:tulip_bloom"}
	req.handle(["cheats", 1, [switches]])
	_check(who.haste == 4.0 and who.body.noclip and not who.vitals.hunger and s.rules.free_build and s.rules.tool_wear
		and is_equal_approx(s.clock.time_speed, day * 10.0) and s.clock.calendar.pin == "biomes:tulip_bloom", "their switches are taken")
	net.command("cheats host")
	_check(told.call() == [[Protocol.CHEATS_MAY, [false, "host", day]], [Protocol.HEARD, "[you_may_no_longer_cheat]"]],
		"taken away, they are told")
	_check(who.haste == 1.0 and who.body.speed_scale == 1.0 and not who.body.noclip and who.vitals.hunger and who.skills.rate == 1.0,
		"and their own switches are as the game comes")
	_check(s.rules.free_build and is_equal_approx(s.clock.time_speed, day * 10.0), "the world's stay while its hosts may")
	net.command("cheats off")
	told.call()
	var c: Clock = s.clock
	_check(not s.rules.free_build and not s.rules.tool_wear and is_equal_approx(c.time_speed, day) and c.moon_pin == -1.0
		and c.air_pin == Clock.FREE_AIR and c.wind_pin == -1.0 and c.wind_dir_pin == Clock.FREE_WIND_DIR and c.weather_auto
		and c.calendar.pin == ""
		and is_equal_approx(s.rules.building_decay_days, Rules.of(cfg.rules).building_decay_days),
		"once nobody may, the world's are as the server has them, its own rules too")
	# «По умолчанию» on a server: the same by one who may.
	req.handle(["cheats", 2, [switches]])
	req.handle(["cheats", 3, [{"world_back": "yes"}]])
	_check(s.rules.free_build and c.moon_pin == 0.5, "«world_back» of another type is nothing")
	req.handle(["cheats", 4, [{"world_back": true}]])
	_check(not s.rules.free_build and not s.rules.tool_wear and is_equal_approx(c.time_speed, day) and c.moon_pin == -1.0
		and c.calendar.pin == "" and who.haste == 4.0, "«world_back» puts the world's back, a player's own left to them")


## The setting in the server's file and its arguments: a playtest server is everyone's unless told otherwise;
## what the command changed is kept (Config.keep) without the arguments of this run.
func _test_cheats_kept() -> void:
	var from := func(args: Array) -> String:
		var c := Config.new()
		c.take_args(PackedStringArray(args))
		return c.cheats
	_check(from.call([]) == "off" and from.call(["--cheats", "listed"]) == "listed" and from.call(["--cheats", "everyone"]) == "off"
		and from.call(["--cheats"]) == "off", "--cheats takes one of the four, anything else is «off»")
	_check(from.call(["--playtest"]) == "all" and from.call(["--playtest", "--cheats", "host"]) == "host"
		and from.call(["--cheats", "host", "--playtest"]) == "host", "a playtest server lets everyone cheat unless told otherwise")
	var path := "user://test_cheats_server.cfg"
	var f := ConfigFile.new()
	f.set_value("server", "title", "Дача")
	f.set_value("server", "port", 8001)
	f.set_value("rules", "tool_wear", false)
	f.save(path)
	var cfg := Config.new()
	cfg.take_args(PackedStringArray(["--config", path, "--port", "9000"]))
	cfg.cheats = "listed"
	_check(cfg.port == 9000 and cfg.keep("cheats"), "the setting is kept")
	var again := Config.new()
	again.take_args(PackedStringArray(["--config", path]))
	_check(again.cheats == "listed" and again.port == 8001 and again.title == "Дача" and again.rules.get("tool_wear") == false,
		"in the file the server read, the rest of it as it stood: %s %d" % [again.cheats, again.port])
	f = ConfigFile.new()
	f.set_value("server", "cheats", 5)
	f.save(path)
	again = Config.new()
	again.take_args(PackedStringArray(["--config", path]))
	_check(again.cheats == "off", "a number there is «off»")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The playtest page's switches go by one table (Settings.CHEAT_SWITCHES), in one's own
## world as on a server: «off» sends every key «on» sends, as the game comes, and the
## server is as it was; a season picked begins as one come by itself.
func _test_cheats_off() -> void:
	var p := _socket_player()
	var s: Session = p[0]
	var a = p[2]
	var req: Requests = p[1].link.requests
	req.may_cheat = true
	var state := func() -> Dictionary:
		var d := {"haste": a.haste, "speed": a.body.speed_scale, "air": a.cheat_air, "noclip": a.body.noclip, "skill": a.skills.rate,
			"heavy": a.inventory.heavy, "endless": a.inventory.endless, "decay": s.rules.building_decay_days, "time": s.clock.time_speed,
			"air_pin": s.clock.air_pin, "wind": s.clock.wind_pin, "wind_dir": s.clock.wind_dir_pin}
		for k: String in Requests.Cheats.VITALS:
			d[k] = a.vitals.get(k)
		for k: String in Requests.Cheats.RULES:
			d[k] = s.rules.get(k)
		return d
	var before: Dictionary = state.call()
	var st := Settings.new(null)
	var untested: Array = []
	for row: Array in Settings.CHEAT_SWITCHES:
		var f: String = row[1]
		if not f in Settings.TEST_SAVED:
			untested.append(f)
		var v: Variant = st.get(f)
		st.set(f, not v if v is bool else (row[2].size() - 1 if row.size() > 2 else 4.0))
	_check(untested.is_empty(), "every switch sent is one the page keeps as it comes: %s" % [untested])
	var on: Dictionary = st.cheats_of()
	var off: Dictionary = st.cheats_of(st._test_defaults)
	var same: Array = on.keys().filter(func(k: String) -> bool: return on[k] == off[k])
	_check(on.keys() == off.keys() and same.is_empty(), "«off» sends every key «on» does, each changed back: %s" % [same])
	req.handle(["cheats", 1, [on]])
	var changed: Dictionary = state.call()
	var kept: Array = before.keys().filter(func(k: String) -> bool: return before[k] == changed[k])
	_check(kept.is_empty() and a.inventory.count(Items.placed_by[Mat.PLACEABLE[0]]) > 0,
		"every switch on changes the server, and free building gives the blocks: %s" % [kept])
	req.handle(["cheats", 2, [off]])
	var after: Dictionary = state.call()
	var left: Array = before.keys().filter(func(k: String) -> bool: return before[k] != after[k])
	_check(left.is_empty(), "turned off, the server is as it was (the air and the wind too): %s" % [left])
	var told: Array[int] = []
	s.clock.season_changed.connect(func(n: int) -> void: told.append(n))
	s.clock.season = Clock.AUTUMN
	s.clock.leaf_fall = 0.5
	req.handle(["cheats", 3, [{"season": Clock.SPRING}]])
	_check(s.clock.season == Clock.SPRING and s.clock.leaf_fall == 0.0 and told == [Clock.SPRING],
		"a spring picked has the leaves back and is told, as one come by itself")


## The playtest page's actions «Выдать инструменты» and «Очистка территории» are requests
## (Protocol.KIT, CLEAR_LAND) with the switches' right only (audit NET-11).
func _test_kit_and_land() -> void:
	var p := _socket_player()
	var s: Session = p[0]
	var host: LocalHost = p[1]
	var a = p[2]
	var req: Requests = host.link.requests
	var kit: PackedStringArray = Items.best_kit()
	_check(not kit.is_empty() and req.handle(["kit", 1, []]) == [1, false] and a.inventory.count(kit[0]) == 0
		and req.handle(["clear_land", 2, []]) == [2, false], "without the switches' right no kit is given and no land cleared")
	req.may_cheat = true
	req.log_cheats = true
	var logged: Array = []
	req.flagged.connect(func(what: String, detail: String) -> void: logged.append([what, detail]))
	var given: bool = req.handle(["kit", 3, []]) == [3, true]
	_check(given and kit.size() > 0 and Array(kit).all(func(id: String) -> bool:
		return a.inventory.count(id) > 0 or a.inventory.gear.values().has(id)), "with it the kit is given: %s" % [kit])
	var count: float = a.inventory.weight()
	req.handle(["kit", 4, []])
	_check(a.inventory.weight() == count, "and not again what the bag and the body hold")
	_check(req.handle(["clear_land", 5, []]) == [5, s.territory.clear_painted()] and req.handle(["kit", 6, [1]]) == [6, false],
		"the land cleared answers how many squares went; args that do not fit are refused")
	_check(req.handle(["album_kit", 7, []]) == [7, true] and Cards.ALL.all(func(r: Dictionary) -> bool:
		return range(Cards.GRADES.size()).all(func(g: int) -> bool: return a.album.count(r.id, g) == (Cards.SAME if g == 0 else 1))),
		"with it every card comes into the album in each grade, sketches enough for the next one")
	_check(logged.has(["cheats", "kit"]) and logged.has(["cheats", "album_kit"]) and logged.has(["cheats", "clear_land"]),
		"and a host's go to the server's log: %s" % [logged])
	req.may_cheat = false
	a.album.from_dict({})
	_check(req.handle(["album_kit", 8, []]) == [8, false] and a.album.have.is_empty(), "taken away, the right gives no cards")


## The playtest page's switches (Protocol.CHEATS) are taken only from one who may cheat
## (Requests.may_cheat), each checked and clamped.
func _test_cheats() -> void:
	var p := _socket_player()
	var s: Session = p[0]
	var host: LocalHost = p[1]
	var a = p[2]
	var req: Requests = host.link.requests
	_check(req.handle(["cheats", 1, [{"speed": 8.0, "hunger": false, "free_items": true, "slow_death": true,
		"wildfire": true}]]) == [1, false]
		and a.haste == 1.0 and a.vitals.hunger and not s.rules.free_items and a.vitals.health > 1.0 and a.vitals.satiety > 0.0
		and s.wildfire.spent == 0.0, "from one who may not cheat none is taken (no gentle death nor fire either)")
	req.may_cheat = true
	req.log_cheats = true
	var logged: Array = []
	req.flagged.connect(func(what: String, detail: String) -> void: logged.append([what, detail]))
	req.handle(["cheats", 2, [{"speed": 1000.0, "air": true, "skill": -5, "hunger": false, "free_items": true,
		"boost": "many", "season": 9, "weather": -7, "moon": 0.5, "hour": NAN, "nothing": 1}]])
	_check(a.haste == 8.0 and a.body.speed_scale == 8.0 and a.cheat_air and a.skills.rate == 0.0,
		"from one who may the player's own switches are taken, clamped: %s %s" % [a.haste, a.skills.rate])
	_check(not a.vitals.hunger and s.rules.free_items and s.clock.season == 3 and s.clock.weather_auto
		and s.clock.moon_pin == 0.5 and s.clock.time_speed == 1.0, "and the world's, a value of a wrong type left")
	_check(logged.size() == 1 and logged[0][0] == "cheats" and logged[0][1].contains("free_items"),
		"the switches taken off a playtest server go to its log, named: %s" % [logged])
	req.log_cheats = false
	req.day_speed = 0.1
	req.handle(["cheats", 3, [{"boost": 10.0}]])
	_check(is_equal_approx(s.clock.time_speed, 1.0), "the pace of time multiplies the server's own")
	var to: Vector3 = a.at + Vector3(500.0, 0.0, -300.0)
	req.handle(["cheats", 4, [{"at": to}]])
	_check(a.at == to, "a teleport is taken as a cheat (a marker of the page)")
	req.handle(["cheats", 5, [{"at": Vector3(INF, 0.0, 0.0)}]])
	req.handle(["cheats", 6, [{"at": "far"}]])
	_check(a.at == to, "a teleport to no point is left")
	req.handle(["cheats", 7, [{"at": Vector3(1e9, 0.0, -1e9)}]])
	_check(a.at == Vector3(Requests.Cheats.MOST_FAR, 0.0, -Requests.Cheats.MOST_FAR), "and one too far is clamped")
	req.handle(["cheats", 8, [{"harm": false}]])
	_check(not a.vitals.harm, "invulnerability is taken from a playtest one")
	req.handle(["cheats", 9, [{"harm": "no"}]])
	_check(not a.vitals.harm, "and a value of a wrong type leaves it")
	req.handle(["cheats", 10, [{"air_temp": 500.0}]])
	var hot: float = s.clock.air_pin
	req.handle(["cheats", 11, [{"air_temp": "warm"}]])
	_check(hot == 60.0 and s.clock.air_pin == 60.0, "the pinned air is clamped, a string left: %s" % hot)
	req.handle(["cheats", 12, [{"air_temp": -5000.0}]])
	_check(not s.clock.air_pinned(), "an air colder than the page offers frees it")
	req.handle(["cheats", 13, [{"wind": 99.0, "wind_dir": 99.0}]])
	_check(s.clock.wind_pin == 3.0 and s.clock.wind_dir_pin == PI, "the pinned wind is clamped: %s %s" % [s.clock.wind_pin, s.clock.wind_dir_pin])
	req.handle(["cheats", 14, [{"wind": "gale", "wind_dir": null}]])
	_check(s.clock.wind_pin == 3.0 and s.clock.wind_dir_pin == PI, "a wind of a wrong type leaves it")
	req.handle(["cheats", 15, [{"wind": -5.0, "wind_dir": -5000.0}]])
	_check(s.clock.wind_pin == -1.0 and s.clock.wind_dir_pin == s.clock.FREE_WIND_DIR, "a wind below the page's range frees it")
	var own_decay: float = s.rules.building_decay_days
	req.handle(["cheats", 16, [{"decay_days": 0.0001}]])
	_check(s.rules.building_decay_days == Requests.Cheats.LEAST_DECAY_DAYS, "the pace of building decay is clamped")
	req.handle(["cheats", 17, [{"decay_days": "fast"}]])
	_check(s.rules.building_decay_days == Requests.Cheats.LEAST_DECAY_DAYS, "a pace of a wrong type leaves it")
	req.handle(["cheats", 18, [{"decay_days": 0.0}]])
	_check(s.rules.building_decay_days == own_decay, "and 0 gives the server's own back")
	req.handle(["cheats", 19, [{"slow_death": "yes"}]])
	_check(a.vitals.health > 1.0, "a gentle death asked for with a wrong type is left")
	req.handle(["cheats", 20, [{"slow_death": true}]])
	_check(a.vitals.health == 1.0 and a.vitals.satiety == 0.0 and a.vitals.water == 0.0 and a.vitals.warmth == 0.0
		and a.vitals.stamina == 0.0, "on a playtest one a gentle death leaves health 1 and all the rest at its least")
	# The benchmark's weather: settled at once, then what it left put back, each value checked.
	req.handle(["cheats", 21, [{"weather": 4, "weather_now": true}]])
	# Rain, or snow in winter (the season above is winter).
	_check(s.clock.weather == 4 and is_equal_approx(maxf(s.clock.rain, s.clock.snowing), Clock.WEATHERS[4].rain)
		and is_equal_approx(s.clock.clouds, Clock.WEATHERS[4].clouds),
		"a weather asked to settle is as strong as it gets at once: %s %s" % [s.clock.rain, s.clock.clouds])
	req.handle(["cheats", 22, [{"weather_now": "yes"}]])
	req.handle(["cheats", 23, [{"weather_state": {"rain": 5.0, "puddles": NAN, "wet": "soaked", "soak": 99.0,
		"snow": -1.0, "day": 1000, "time_of_day": 0.5}}]])
	_check(s.clock.rain == 1.0 and s.clock.puddles <= 1.0 and is_finite(s.clock.puddles)
		and s.clock.soak == Clock.SOAK_DAYS and s.clock.snow == 0.0 and s.clock.day != 1000,
		"what the weather left is put back clamped, a wrong type or another field left")
	req.handle(["cheats", 24, [{"weather_state": "dry"}]])
	# The benchmark's forest fire round the one asking, held as it burns (Wildfire.light_round, hold), then put out.
	req.handle(["cheats", 25, [{"wildfire": "yes"}]])
	_check(s.wildfire.spent == 0.0 and s.wildfire.burning.is_empty(), "a forest fire asked for with a wrong type is left")
	req.handle(["cheats", 26, [{"wildfire": true}]])
	_check(s.wildfire.spent == s.wildfire.MOST_BURNT and s.wildfire.burning.size() <= s.wildfire.MOST_BURNING,
		"on a playtest one the benchmark's fire is set round the one asking and held")
	req.handle(["cheats", 27, [{"wildfire": false}]])
	_check(s.wildfire.spent == 0.0 and s.wildfire.burning.is_empty(), "and put out")
	# The test page's: a little way off, so none burns where one stands.
	req.handle(["cheats", 27, [{"wildfire": "near"}]])
	var here := Vector2i(floori(a.at.x / WorldData.CELL), floori(a.at.z / WorldData.CELL))
	_check(s.wildfire.burning.keys().all(func(c: Vector2i) -> bool: return Vector2(c - here).length() > 4.0), "the test page's fire keeps off the one asking")
	s.wildfire.put_out()
	req.handle(["cheats", 28, [{"noclip": "yes"}]])
	_check(not a.body.noclip, "the walk through everything wants a bool")
	req.handle(["cheats", 29, [{"noclip": true}]])
	_check(a.body.noclip and not a.body.blocked(a.at), "and is taken as one: nothing holds the server's body then")
	req.handle(["cheats", 30, [{"noclip": false}]])
	a.vitals.revive(1.0)
	a.vitals.harm = true
	a.teleport(to)
	var cfg := Config.new()
	_check(is_equal_approx(cfg.day_speed(), 0.1), "a server's day lasts 40 minutes, as the game's own by default")
	cfg.take_args(PackedStringArray(["--day-minutes", "1"]))
	_check(cfg.day_minutes == 4.0, "and never less than 4")
	_check(cfg.season_days == Clock.DAYS_PER_SEASON, "a server's season lasts two weeks by default")
	cfg.take_args(PackedStringArray(["--season-days", "0"]))
	_check(cfg.season_days == 1.0, "and never less than a day")
	cfg.take_args(PackedStringArray(["--season-days", "1000"]))
	_check(cfg.season_days == 91.0, "and never more than a real season")
	_check(not cfg.real_time and not cfg.real_season, "a server's time and season are the game's own by default")
	cfg.take_args(PackedStringArray(["--real-time", "--real-season"]))
	_check(cfg.real_time and cfg.real_season, "and follow the server's clock and calendar when asked")
	var ins := _input(a.at, a.feet_cell, ["", ""], true)
	a.take_input(ins)
	_check(a.body.air_jumps, "jumps in the air are allowed then")


## A place to be made ready (Protocol.PREPARE, Character.going) is taken for a teleport of
## the playtest page only with its switches, and for the dead only at a respawn point.
func _test_prepare() -> void:
	var p := _socket_player()
	var s: Session = p[0]
	var host: LocalHost = p[1]
	var a = p[2]
	var req: Requests = host.link.requests
	var far: Vector3 = a.at + Vector3(4000.0, 0.0, 0.0)
	_check(req.handle(["prepare", 1, [far]]) == [1, false] and not a.going.is_finite(),
		"a place far away is not made ready without the switches")
	_check(req.handle(["prepare", 2, [Vector3(NAN, 0.0, 0.0)]]) == [2, false]
		and req.handle(["prepare", 3, ["far"]]) == [3, false], "nor no point, nor a word")
	req.may_cheat = true
	req.handle(["prepare", 4, [Vector3(1e9, 0.0, 0.0)]])
	var key := WorldData.chunk_key(floori(Requests.Cheats.MOST_FAR / WorldData.CELL), 0)
	_check(a.going == Vector3(Requests.Cheats.MOST_FAR, 0.0, 0.0) and s.zones().has(key),
		"with them it is, clamped, and the world is made there too")
	a.teleport(a.at)
	_check(not a.going.is_finite(), "arriving forgets it")
	req.may_cheat = false
	a.death = {"at": [a.at.x, a.at.y, a.at.z]}
	req.handle(["prepare", 5, [far]])
	_check(a.going.distance_to(a.home) < 0.01, "the dead have it made ready at a respawn point only: %s" % [a.going])


## Protocol.MOD_PUT: refused without the right (the owner's or an author's, Requests.may_author), pieces out
## of order or bounds drop what came, a second mod within MOD_PUT_EVERY is refused; the
## server takes it only from a host and only as an own mod (never the game's), and a zip
## of another mod or of one not own is not unpacked over it.
func _test_mod_put() -> void:
	var p := _socket_player()
	var req: Requests = p[1].link.requests
	var whole: Array = []
	var logged: Array = []
	req.flagged.connect(func(what: String, _detail: String) -> void: logged.append(what))
	req.author = func(mod: String, bytes: PackedByteArray) -> Dictionary:
		whole.append([mod, bytes.size()])
		return {"files": 1, "skipped": 0, "error": ""}
	var piece := PackedByteArray()
	piece.resize(16)
	var refused: Variant = req.handle(Protocol.request(Protocol.MOD_PUT, 1, ["mine", 0, 1, piece]))[1]
	_check(refused is Dictionary and refused.error == "[editor_server_authors_only]" and whole.is_empty(),
		"a player who is no author puts no mod, and is told so")
	req.may_author = true
	_check(req.handle(Protocol.request(Protocol.MOD_PUT, 2, ["mine", 0, 3, piece]))[1] == true
		and req.handle(Protocol.request(Protocol.MOD_PUT, 3, ["mine", 2, 3, piece]))[1] == false
		and req.handle(Protocol.request(Protocol.MOD_PUT, 4, ["mine", 1, 3, piece]))[1] == false, "a piece out of order drops the mod")
	var big := PackedByteArray()
	big.resize(Protocol.MOD_PIECE + 1)
	_check(req.handle(Protocol.request(Protocol.MOD_PUT, 5, ["mine", 0, 2, big]))[1] == false
		and req.handle(Protocol.request(Protocol.MOD_PUT, 6, ["mine", 0, Protocol.MOD_PIECES + 1, piece]))[1] == false
		and req.handle(Protocol.request(Protocol.MOD_PUT, 7, ["mine", 0, 1, PackedByteArray()]))[1] == false
		and req.handle(Protocol.request(Protocol.MOD_PUT, 8, ["mine", 0, 1, "zip"]))[1] == null
		and req.handle(Protocol.request(Protocol.MOD_PUT, 9, ["x".repeat(40), 0, 1, piece]))[1] == false
		and whole.is_empty(), "a piece too big, too many pieces, an empty one, one of no bytes and a long name are refused")
	_check(req.handle(Protocol.request(Protocol.MOD_PUT, 10, ["mine", 0, 2, piece]))[1] == true
		and req.handle(Protocol.request(Protocol.MOD_PUT, 11, ["mine", 1, 2, piece]))[1] is Dictionary
		and whole == [["mine", 32]], "pieces in order make the whole, handed to the server")
	_check(req.handle(Protocol.request(Protocol.MOD_PUT, 12, ["mine", 0, 1, piece]))[1] == false and whole.size() == 1
		and "pace" in logged, "another mod at once is refused (MOD_PUT_EVERY)")
	# The server: the owner's and the authors' only, an own mod's only.
	var net := Server.new(null, Config.new(), {"mods": []})
	net.access.hosts["host"] = "Host"
	_check(net.put_mod("mine", piece, "someone").error == "[editor_server_authors_only]"
		and net.put_mod("mine", piece, "host").error == "[editor_server_authors_only]" and not net.may_author("host"),
		"the server takes no mod from a player, nor from a host who is no author")
	net.access.owners["owner"] = "Owner"
	_check(net.may_author("owner"), "the owner may put mods")
	_check(net.command("author someone", Server.ROLE_HOST).contains("owner") and net.command("unauthor x", Server.ROLE_HOST).contains("owner")
		and net.command("authors", Server.ROLE_HOST).begins_with("authors"), "a host may not name authors, only see them")
	net.access.authors["author"] = "Author"
	_check(net.may_author("author") and net.command("unauthor author", Server.ROLE_OWNER).begins_with("no longer")
		and not net.may_author("author"), "an author named may, and unauthor takes it back")
	net.access.authors["author"] = "Author"
	_check(net.put_mod("core", piece, "author").error == "[editor_server_not_own]", "nor over one of the game's mods, from an author either")
	_check(net.put_mod("../x", piece, "author").error == "[editor_server_not_own]", "nor of a name that is no mod's id")
	_check(net.take_access({"authors": {"k": "Kept"}}) and net.may_author(Server.kept("k")), "the authors are kept in the world's save, old keys hashed")
	# A zip of another mod, or of one not own, is not unpacked over the mod.
	var into := "user://test_mod_put"
	ModZip.erase(into)
	DirAccess.make_dir_recursive_absolute(into.path_join("mine"))
	var keep := FileAccess.open(into.path_join("mine/mod.yaml"), FileAccess.WRITE)
	keep.store_string("id: mine\nown: true\n")
	keep.close()
	for files: Dictionary in [{"other/mod.yaml": "id: other\nown: true\n"}, {"mine/mod.yaml": "id: mine\n"}]:
		var path := into.path_join("bad.zip")
		var zip := ZIPPacker.new()
		zip.open(path)
		for name: String in files:
			zip.start_file(name)
			zip.write_file((files[name] as String).to_utf8_buffer())
			zip.close_file()
		zip.close()
		var got := ModZip.unpack_mod(FileAccess.get_file_as_bytes(path), "mine", into)
		_check(got.error == "[the_zip_is_not_that_mod]" and FileAccess.get_file_as_string(into.path_join("mine/mod.yaml")).contains("own: true")
			and not DirAccess.dir_exists_absolute(into.path_join("other")), "a zip of %s is not put over the mod" % [files.keys()])
	_test_mod_replaced(into)
	ModZip.erase(into)


## A mod put over an older copy takes its place whole, also where the mods' folder is on
## another file system than user:// (/dev/shm here; on Android, where a rename between the two
## fails, this was tried by hand), and whatever fails on the way leaves the older copy.
func _test_mod_replaced(near: String) -> void:
	var pack := near.path_join("pack/mine")
	_write(pack.path_join("mod.yaml"), "id: mine\nown: true\nversion: \"2\"\n")
	_write(pack.path_join("data/items.yaml"), "- id: pebble\n")
	var bytes := ModZip.pack(pack)
	var places := [near.path_join("mods")]
	if DirAccess.dir_exists_absolute("/dev/shm"):
		places.append("/dev/shm/cloeverden_test_mods_%d" % OS.get_process_id())
	for into: String in places:
		var mine := into.path_join("mine")
		var stage := into.path_join(ModZip.STAGE)
		# What a run broken off has left (erase sees no folder with a dot in front inside another).
		ModZip.erase(stage)
		_write(mine.path_join("mod.yaml"), "id: mine\nown: true\nversion: \"1\"\n")
		_write(mine.path_join("data/gone.yaml"), "[]\n")
		var got := ModZip.unpack_mod(bytes, "mine", into)
		_check(got.error == "" and got.files == 2 and got.skipped == 0 and FileAccess.get_file_as_string(mine.path_join("mod.yaml")).contains("\"2\"")
			and FileAccess.file_exists(mine.path_join("data/items.yaml")) and not FileAccess.file_exists(mine.path_join("data/gone.yaml"))
			and not DirAccess.dir_exists_absolute(stage), "a mod put into %s takes the older one's place whole: %s" % [into, got])
		# A file where the stage's folder should be: nothing can be unpacked.
		_write(stage, "")
		got = ModZip.unpack_mod(bytes, "mine", into)
		_check(got.error == "[the_file_could_not_be_written]" and got.files == 0 and FileAccess.file_exists(mine.path_join("data/items.yaml")),
			"a mod that cannot be written leaves the older one: %s" % [got])
		DirAccess.remove_absolute(stage)
		# The game closed between the two renames: the older copy waits in the stage.
		DirAccess.make_dir_recursive_absolute(stage.path_join("old"))
		DirAccess.rename_absolute(mine, stage.path_join("old/mine"))
		got = ModZip.unpack_mod("no zip".to_utf8_buffer(), "mine", into)
		_check(got.error != "" and FileAccess.file_exists(mine.path_join("data/items.yaml")), "a copy left in the stage is put back")
		ModZip.erase(into)


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


class NoBuild:
	func may(_who, _cell: Vector3i, _action: String) -> bool:
		return false


## A crack is mended (Protocol.MEND) only with the right argument, on a cracked cell, within
## the reach of building, where the player may build, and paced as the hands' work.
func _test_mend() -> void:
	var p := _socket_player()
	var s = p[0]
	var host = p[1]
	var a = p[2]
	var w = s.world
	a.teleport(Vector3(8.5, 2.0, 8.5) * WorldData.CELL)
	a.take_input(_input(a.position, Vector3i(8, 2, 8)))
	var req = host.link.requests
	var planks := Mat.index("materials:planks")
	var near := Vector3i(10, 2, 8)
	var far := Vector3i(30, 2, 30)
	for c: Vector3i in [near, far, near + Vector3i(0, 1, 0)]:
		w.set_cell(c.x, c.y, c.z, planks)
		w.crack(c, planks)
	var seq := 200
	for bad: Array in [[], [near, near], ["10,2,8"], [Vector2i(10, 2)], [10, 2, 8]]:
		seq += 1
		_check(req.handle(Protocol.request(Protocol.MEND, seq, bad))[1] == null, "a mend with a wrong argument is refused: %s" % [bad])
	_check(w.is_cracked(near.x, near.y, near.z), "and mends nothing")
	seq += 1
	_check(req.handle(Protocol.request(Protocol.MEND, seq, [Vector3i(8, 1, 8)]))[1] == {} and not w.is_cracked(8, 1, 8),
		"a cell not cracked is not mended")
	seq += 1
	_check(req.handle(Protocol.request(Protocol.MEND, seq, [far]))[1] == {} and w.is_cracked(far.x, far.y, far.z),
		"nor one beyond the reach of building")
	s.decay.territory = NoBuild.new()
	seq += 1
	_check(req.handle(Protocol.request(Protocol.MEND, seq, [near]))[1] == {} and w.is_cracked(near.x, near.y, near.z),
		"nor one where the player may not build")
	s.decay.territory = s.territory
	seq += 1
	var done: Variant = req.handle(Protocol.request(Protocol.MEND, seq, [near]))[1]
	_check(done is Dictionary and done.get("swing", 0.0) > 0.0 and not w.is_cracked(near.x, near.y, near.z)
		and w.get_cell(near.x, near.y, near.z) == planks, "one cracked within reach is mended, free, with a swing")
	var many := 0
	for i in 40:
		seq += 1
		var c := near + Vector3i(0, 1, 0)
		w.crack(c, planks)
		var r: Variant = req.handle(Protocol.request(Protocol.MEND, seq, [c]))[1]
		if r is Dictionary and not r.is_empty():
			many += 1
	_check(many < 40, "mends asked at once are paced (%d of 40)" % many)


## A thing is made dyed only with a dye in the bag, only a dye, only a thing that can be
## dyed; one portion of it is taken, and a cancel gives it back.
func _test_dye() -> void:
	var p := _socket_player()
	var a = p[2]
	var req = p[1].link.requests
	var shop = req.workshop
	var r := "tools:fiber_tunic"
	var dye := "plants:dye_black"
	a.inventory.add("resources:fiber", 40)
	a.inventory.add("materials:cord", 4)
	_check(req.handle(Protocol.request(Protocol.CRAFT, 200, [r, 1, dye]))[1] == 0 and shop.queue.jobs.is_empty(),
		"no thing is made dyed with a dye not in the bag")
	a.inventory.add(dye, 1)
	a.inventory.add("tools:torch", 1)
	_check(req.handle(Protocol.request(Protocol.CRAFT, 201, [r, 1, "tools:torch"]))[1] == 0, "nor with a thing that is no dye")
	_check(req.handle(Protocol.request(Protocol.CRAFT, 202, [r, 1, "nothing:at_all"]))[1] == null, "nor with an item there is not")
	_check(req.handle(Protocol.request(Protocol.CRAFT, 203, [r, 1, 7]))[1] == null, "nor with a dye that is no text")
	_check(req.handle(Protocol.request(Protocol.CRAFT, 204, ["materials:cord", 1, dye]))[1] == 0 and a.inventory.count(dye) == 1,
		"nor is a thing that cannot be dyed")
	_check(req.handle(Protocol.request(Protocol.CRAFT, 205, [r, 3, dye]))[1] == 1 and a.inventory.count(dye) == 0,
		"one dye dyes one thing: of three asked one is queued, the dye taken")
	shop.cancel(0)
	_check(a.inventory.count(dye) == 1, "a cancel gives the dye back")
	p[0].rules.instant_craft = true
	_check(req.handle(Protocol.request(Protocol.CRAFT, 206, [r, 1, dye]))[1] == 1, "queued again")
	shop.update(0.1)
	var at: int = a.inventory.slots.find(a.inventory.slots.filter(func(s) -> bool: return s != null and s[0] == "tools:fiber_tunic").front())
	_check(at >= 0 and Inventory.dye_of(a.inventory.slots[at]) == dye, "the tunic made is dyed black")
	# With its parts made first (the player's switch) or as a batch: a dye "" for none, the way a number.
	_check(req.handle(Protocol.request(Protocol.CRAFT, 207, [r, 1, "", true]))[1] == null and req.handle(Protocol.request(Protocol.CRAFT, 208, [r, 1, "", 4]))[1] == null
		and req.handle(Protocol.request(Protocol.CRAFT, 209, [r, 1, "", -1]))[1] == null, "the way it is made is a number of the four")
	_check(req.handle(Protocol.request(Protocol.CRAFT, 211, [r, 1, "nothing:at_all", 1]))[1] == null, "with the parts a dye there is not is refused too")
	_check(req.handle(Protocol.request(Protocol.CRAFT, 212, [r, 1000000, "", 1]))[1] is int and shop.queue.jobs.size() <= CraftQueue.MAX_RUNS
		and shop.queue.groups().size() <= CraftQueue.MAX_JOBS, "with the parts no more is queued than the queue holds")
	# A row of the queue cancelled («×N»): an index and a bool, any index safe.
	var rows: int = shop.queue.groups().size()
	_check(req.handle(Protocol.request(Protocol.CRAFT_CANCEL, 213, [99999, true]))[1] == true and shop.queue.groups().size() == rows
		and req.handle(Protocol.request(Protocol.CRAFT_CANCEL, 214, [-5, true]))[1] == true and shop.queue.groups().size() == rows,
		"cancelling a row that is not there changes nothing")
	_check(req.handle(Protocol.request(Protocol.CRAFT_CANCEL, 215, [0, "yes"]))[1] == null, "a row's switch is a bool")
	if rows > 0:
		_check(req.handle(Protocol.request(Protocol.CRAFT_CANCEL, 216, [0, true]))[1] == true and shop.queue.groups().size() == rows - 1,
			"the first row cancelled whole")


## A thing dyed anew or washed at a dye vat over the socket: only near a vat, a thing
## that can be dyed, a dye of the bag (one a thing), a slot and a dye of the right type,
## washing only what is dyed and with ash; what is worn is out of the bag, not dyed.
func _test_redye() -> void:
	var p := _socket_player()
	var a = p[2]
	var req = p[1].link.requests
	var inv = a.inventory
	var dye := "plants:dye_red"
	a.teleport(Vector3(8.5, 2.0, 8.5) * WorldData.CELL)
	inv.add("tools:fiber_tunic", 1)
	var at: int = inv.slots.find(inv.slots.filter(func(s) -> bool: return s != null and s[0] == "tools:fiber_tunic").front())
	inv.add(dye, 2)
	_check(req.handle(Protocol.request(Protocol.REDYE, 300, [at, dye]))[1] == false and inv.count(dye) == 2,
		"no dyeing anew far from a vat")
	var vat: Dictionary = p[0].placed.put("plants:dye_vat", Vector3i(9, 2, 9))
	var far: Dictionary = p[0].placed.put("plants:dye_vat", Vector3i(30, 2, 30))
	_check(not vat.is_empty() and not far.is_empty(), "two vats stand, one by the player")
	_check(req.handle(Protocol.request(Protocol.REDYE, 301, [at, "plants:dye_blue"]))[1] == false, "nor with a dye not in the bag")
	inv.add("tools:torch", 1)
	_check(req.handle(Protocol.request(Protocol.REDYE, 302, [at, "tools:torch"]))[1] == false, "nor with a thing that is no dye")
	_check(req.handle(Protocol.request(Protocol.REDYE, 303, [at, "nothing:at_all"]))[1] == null, "nor with an item there is not")
	_check(req.handle(Protocol.request(Protocol.REDYE, 304, [at, 3]))[1] == null
		and req.handle(Protocol.request(Protocol.REDYE, 305, ["0", dye]))[1] == null
		and req.handle(Protocol.request(Protocol.REDYE, 306, [9999, dye]))[1] == null, "nor with a slot or dye of the wrong type or out of the bag")
	var torch: int = inv.slots.find(inv.slots.filter(func(s) -> bool: return s != null and s[0] == "tools:torch").front())
	_check(req.handle(Protocol.request(Protocol.REDYE, 307, [torch, dye]))[1] == false and inv.count(dye) == 2,
		"a thing that cannot be dyed is not")
	_check(req.handle(Protocol.request(Protocol.REDYE, 308, [at, ""]))[1] == false, "a thing in its own colours is not washed")
	_check(req.handle(Protocol.request(Protocol.REDYE, 309, [at, dye]))[1] == true and inv.count(dye) == 1
		and Inventory.dye_of(inv.slots[at]) == dye, "near the vat the tunic is dyed red for one dye")
	_check(req.handle(Protocol.request(Protocol.REDYE, 310, [at, dye]))[1] == false and inv.count(dye) == 1,
		"dyeing it the colour it is takes nothing")
	_check(req.handle(Protocol.request(Protocol.REDYE, 311, [at, ""]))[1] == false, "washing it needs ash")
	inv.add("plants:ash", 1)
	_check(req.handle(Protocol.request(Protocol.REDYE, 312, [at, ""]))[1] == true and inv.count("plants:ash") == 0
		and Inventory.dye_of(inv.slots[at]) == "", "with ash it is washed back to its own colours")
	_check(a.wear(at) and inv.slots[at] == null and inv.gear.get("body", "") != "", "the tunic is worn, out of the bag")
	_check(req.handle(Protocol.request(Protocol.REDYE, 313, [at, dye]))[1] != true and inv.count(dye) == 1,
		"what is worn is not dyed: its slot of the bag is empty")


## A thing set down dyed anew where it stands over the socket (queue 2г item 9): only one that can be
## dyed, within its `dye_reach` of a vat by the player, for one portion of a dye of the bag (ash to
## wash it), a cell and a dye of the right type; it keeps its dye when taken up and set down again.
func _test_redye_thing() -> void:
	var p := _socket_player()
	var a = p[2]
	var req = p[1].link.requests
	var inv = a.inventory
	var placed = p[0].placed
	var dye := "plants:dye_blue"
	a.teleport(Vector3(8.5, 2.0, 8.5) * WorldData.CELL)
	inv.add(dye, 2)
	var rug: Dictionary = placed.put("tools:wooden_chair", Vector3i(12, 2, 8))
	var far: Dictionary = placed.put("tools:stool", Vector3i(30, 2, 8))
	var torch: Dictionary = placed.put("tools:barrel", Vector3i(12, 2, 11))
	_check(not rug.is_empty() and not far.is_empty() and not torch.is_empty(), "a chair, a stool far off and a barrel stand")
	_check(req.handle(Protocol.request(Protocol.REDYE_THING, 400, [rug.cell, dye]))[1] == false and inv.count(dye) == 2,
		"no dyeing a chair with no vat near")
	_check(not placed.put("plants:dye_vat", Vector3i(9, 2, 9)).is_empty(), "a vat stands by the player")
	_check(req.handle(Protocol.request(Protocol.REDYE_THING, 401, [far.cell, dye]))[1] == false and inv.count(dye) == 2,
		"nor a stool beyond the vat's reach")
	_check(req.handle(Protocol.request(Protocol.REDYE_THING, 402, [Vector3i(9, 2, 9), dye]))[1] == false,
		"nor the vat itself, which cannot be dyed")
	_check(req.handle(Protocol.request(Protocol.REDYE_THING, 403, [rug.cell, "plants:dye_red"]))[1] == false,
		"nor with a dye not in the bag")
	_check(req.handle(Protocol.request(Protocol.REDYE_THING, 404, [rug.cell, "nothing:at_all"]))[1] == null
		and req.handle(Protocol.request(Protocol.REDYE_THING, 405, [[12, 2, 8], dye]))[1] == null
		and req.handle(Protocol.request(Protocol.REDYE_THING, 406, [rug.cell, 3]))[1] == null, "nor with a cell or dye of the wrong type")
	_check(req.handle(Protocol.request(Protocol.REDYE_THING, 407, [rug.cell, dye]))[1] == true and inv.count(dye) == 1
		and placed.at(rug.cell).get("text", "") == dye, "the chair near the vat is dyed blue for one dye")
	_check(req.handle(Protocol.request(Protocol.REDYE_THING, 408, [rug.cell, dye]))[1] == false and inv.count(dye) == 1,
		"dyeing it the colour it is takes nothing")
	torch.items.add("resources:stone", 7)
	_check(req.handle(Protocol.request(Protocol.REDYE_THING, 409, [torch.cell, dye]))[1] == true and inv.count(dye) == 0
		and placed.at(torch.cell).items.count("resources:stone") == 7, "the barrel is painted too, and what lies in it stays there")
	_check(req.handle(Protocol.request(Protocol.REDYE_THING, 410, [rug.cell, ""]))[1] == false, "washing it needs ash")
	inv.add("plants:ash", 1)
	_check(req.handle(Protocol.request(Protocol.REDYE_THING, 411, [rug.cell, ""]))[1] == true and inv.count("plants:ash") == 0
		and placed.at(rug.cell).get("text", "") == "", "with ash the chair is washed back to its own colours")
	# The barrel's dye goes into the bag with it and comes back when it is set down again.
	var barrel: Dictionary = placed.at(torch.cell)
	_check(placed.take_up(a, barrel), "the blue barrel is taken up")
	var at: int = inv.slots.find(inv.slots.filter(func(s) -> bool: return s != null and s[0] == "tools:barrel").front())
	_check(at >= 0 and Inventory.dye_of(inv.slots[at]) == dye, "in the bag it is still blue")
	_check(placed.record(placed.put("tools:barrel", Vector3i(14, 2, 11), {"text": dye})).get("text", "") == dye
		and placed.put("tools:stool", Vector3i(16, 2, 11), {"text": "tools:torch"}).get("text", "") == "",
		"a save keeps a thing's dye; a text that is no dye is dropped")


## Connections that never say hello (2026-11-27 audit NET-2): behind a tunnel every one
## comes from this machine, so a few of them must not shut out the next player, and once
## PENDING_MAX wait, the oldest silent one makes room for a newcomer.
func _test_silent_sockets() -> void:
	var cfg := Config.new()
	cfg.port = 7795
	cfg.bind = "127.0.0.1"
	var net := Server.new(null, cfg, {"mods": []})
	if net.listen() != OK:
		_check(false, "the test server listens on port %d" % cfg.port)
		return
	var socks: Array[StreamPeerTCP] = []
	var taken := func(n: int) -> bool:
		var until := Time.get_ticks_msec() + 3000
		while Time.get_ticks_msec() < until:
			for s in socks:
				s.poll()
			net.poll()
			if net.peers.size() >= n:
				return true
			OS.delay_msec(5)
		return false
	for i in Server.PENDING_PER_ADDRESS + 1:
		var s := StreamPeerTCP.new()
		s.connect_to_host("127.0.0.1", cfg.port)
		socks.append(s)
	_check(taken.call(Server.PENDING_PER_ADDRESS + 1) and net._pending("127.0.0.1") == Server.PENDING_PER_ADDRESS + 1,
		"more silent connections from this machine than one address may hold are taken: a tunnel's (%d)" % net.peers.size())
	for i in Server.PENDING_MAX:
		var s := StreamPeerTCP.new()
		s.connect_to_host("127.0.0.1", cfg.port)
		socks.append(s)
	var newest := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < newest and net.peers.size() < Server.PENDING_MAX:
		for s in socks:
			s.poll()
		net.poll()
		OS.delay_msec(5)
	# Every connection the server took is polled a few times more: the last are accepted too.
	for i in 40:
		for s in socks:
			s.poll()
		net.poll()
		OS.delay_msec(5)
	_check(net._pending() == Server.PENDING_MAX and net.peers.size() == Server.PENDING_MAX,
		"at most PENDING_MAX wait for a hello (%d)" % net.peers.size())
	_check(socks[-1].get_status() == StreamPeerTCP.STATUS_CONNECTED and socks[0].get_status() != StreamPeerTCP.STATUS_CONNECTED,
		"the newest is let in, the oldest silent one put out to make room: %d, %d" % [socks[-1].get_status(), socks[0].get_status()])
	net.stop()
	for s in socks:
		s.disconnect_from_host()


## Over a socket the dead come back at a respawn point, not where they fell beside their
## sack; where they fell only with the playtest switches (2026-11-27 audit NET-6, the
## owner's pick).
func _test_revive_where_fell() -> void:
	var made := _socket_player()
	var a = made[2]
	var host = made[1]
	var req: Requests = host.link.requests
	var home := Vector3(4.5, 2.0, 4.5) * WorldData.CELL
	var fell := Vector3(20.5, 2.0, 20.5) * WorldData.CELL
	a.home = home
	a.teleport(fell)
	a.die()
	_check(a.is_dead() and a.death.get("at", []).size() == 3, "the character dies where it stands")
	req.handle([Protocol.REVIVE, 1, [fell]])
	_check(not a.is_dead() and Vector2(a.position.x - fell.x, a.position.z - fell.z).length() > 1.0, "over a socket it does not come back where it fell")
	a.teleport(fell)
	a.die()
	req.handle([Protocol.PREPARE, 2, [fell]])
	_check(Vector2(a.going.x - fell.x, a.going.z - fell.z).length() > 1.0, "nor is it prepared there")
	req.may_cheat = true
	req.handle([Protocol.REVIVE, 3, [fell]])
	_check(not a.is_dead() and Vector2(a.position.x - fell.x, a.position.z - fell.z).length() < 0.01, "with the playtest switches it may")


## The dead do nothing in the world over a socket (2026-12-03 audit GAME-101): their
## sack is not taken back, nothing is dug, the body does not walk; their craft queue goes
## into the sack and is not worked on (GAME-105). Coming back still works.
func _test_dead_do_nothing() -> void:
	var made := _socket_player()
	var s = made[0]
	var host = made[1]
	var a = made[2]
	var req: Requests = host.link.requests
	var at := Vector3(8.5, 2.0, 8.5) * WorldData.CELL
	a.teleport(at)
	a.inventory.add("resources:stone", 5)
	a.inventory.add("resources:fiber", 3)
	var cord := Crafting.get_recipe("materials:cord")
	_check(host.workshop.start(cord) == 1 and host.workshop.queue.jobs.size() == 1, "a cord is being made")
	a.die()
	var key := WorldData.chunk_key(8, 8)
	var sack: Array = s.world.drops.get(key, [[]])[0]
	_check(a.is_dead() and host.workshop.queue.jobs.is_empty() and sack.size() > 3 and sack[0] == Items.SACK
		and str(sack[3]).contains("resources:fiber"), "dying, the queue is cancelled into the sack: %s" % [sack])
	_check(req.handle([Protocol.GATHER, 1, [{"drop": [key, 0]}]])[1] == false and a.inventory.count("resources:stone") == 0
		and s.world.drops.get(key, []).size() == 1, "the dead do not take their sack back")
	var dirt := Vector3i(9, 1, 8)
	req.handle([Protocol.DIG, 2, [dirt, Vector3i.UP]])
	_check(s.world.get_cell(dirt.x, dirt.y, dirt.z) == Mat.DIRT, "nor dig")
	OS.delay_msec(30)
	a.take_input(_input(at + Vector3(1.0, 0.0, 0.0) * WorldData.CELL, Vector3i(9, 2, 8)))
	_check(a.position == at, "nor walk")
	a.inventory.add("resources:fiber", 3)
	host.workshop.start(cord)
	s.tick(60.0)
	_check(a.inventory.count("materials:cord") == 0, "nor is anything made for them while dead")
	a.inventory.take_all()
	req.handle([Protocol.REVIVE, 3, [at]])
	_check(not a.is_dead(), "they come back")


## Dying with a full bag fills no chest: a craft's result goes into a chest near when the bag is full, but what comes
## back of the queue of the dead lies beside their sack, never in a chest as in a death-proof stash (2026-12-03 audit
## GAME-105, decision 236).
func _test_dying_fills_no_chest() -> void:
	var made := _socket_player()
	var s = made[0]
	var host = made[1]
	var a = made[2]
	a.teleport(Vector3(8.5, 2.0, 8.5) * WorldData.CELL)
	var chest = s.placed.put("tools:chest", Vector3i(11, 2, 8)).items
	a.inventory.add("resources:fiber", 3)
	_check(host.workshop.start(Crafting.get_recipe("materials:cord")) == 1 and host.workshop.stock().chests == [chest],
		"a cord is being made beside a chest")
	while a.inventory.add("resources:stone", 1) == 1:
		pass
	a.die()
	var lying := 0
	for key: Vector2i in s.world.drops:
		for d: Array in s.world.drops[key]:
			lying += 1 if d[0] == "resources:fiber" else 0
	_check(a.is_dead() and host.workshop.queue.jobs.is_empty() and chest.is_empty() and lying == 1,
		"dying with a full bag, the fibre lies on the ground, not in the chest: %s" % [chest.slots])


## The command line of a server from the terminal (Config.take_args, read by server_main.gd,
## audit TEST-9): numbers kept in bounds, junk taken as nothing, a flag with no value at the
## end, unknown flags and a missing --config file change nothing they should not.
func _test_server_args() -> void:
	var cfg := Config.new()
	var before := cfg.port
	cfg.take_args(PackedStringArray(["--port"]))
	_check(cfg.port == 1, "a --port with nothing after it is the lowest port, not a crash: %d" % cfg.port)
	cfg.take_args(PackedStringArray(["--port", "99999"]))
	_check(cfg.port == 65535, "a port past the last is the last")
	cfg.take_args(PackedStringArray(["--port", "-7"]))
	_check(cfg.port == 1, "a port below 1 is 1")
	cfg = Config.new()
	cfg.take_args(PackedStringArray(["--port", "abc", "--players", "-3", "--autosave", "0", "--pvp", "everyone"]))
	_check(cfg.port == 1 and cfg.max_players == 1 and cfg.autosave == 1.0 and cfg.pvp == "land",
		"junk numbers fall to their bounds, an unknown pvp mode is «land»: %d %d %.1f %s" % [cfg.port, cfg.max_players, cfg.autosave, cfg.pvp])
	cfg = Config.new()
	cfg.take_args(PackedStringArray(["--death", "all", "--port", "8000"]))
	_check(cfg.death_loss == "all" and cfg.rules == {"death_loss": "all"} and cfg.port == 8000, "--death sets what a death takes")
	cfg.take_args(PackedStringArray(["--death", "the character"]))
	_check(cfg.death_loss == "bag", "an unknown loss is the bag, as it comes")
	cfg = Config.new()
	cfg.take_args(PackedStringArray(["--world", "mine", "--seed", "42"]))
	_check(cfg.seed_value == 42 and cfg.world == "", "--seed after --world starts a new world of the seed")
	cfg = Config.new()
	cfg.take_args(PackedStringArray(["--unknown", "--port", "8000", "--config", "user://no_such_server.cfg", "--what"]))
	_check(cfg.port == 8000 and cfg.max_players == Config.PLAYERS and cfg.password == "",
		"unknown flags and a missing config file change nothing else")
	cfg = Config.new()
	cfg.take_args(PackedStringArray(["--password"]))
	_check(cfg.password == "" and before == Config.PORT, "a --password with nothing after it leaves the server open, as without it")
	# The biome a new world starts in, by its id in the file or by its number, as the game's window writes it.
	var path := "user://test_start_server.cfg"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[world]\nstart=\"biomes:taiga\"\n")
	file.close()
	cfg = Config.new()
	cfg.read(path)
	var taiga: int = Biomes.number_of("biomes:taiga")
	cfg.write(path)
	var again := Config.new()
	again.read(path)
	DirAccess.remove_absolute(path)
	_check(cfg.settings.start == taiga and again.settings.start == taiga and Config.new().settings.start == 0,
		"server.cfg names the biome the world starts in")


## Every kind of request the server answers, sent with junk arguments as a hostile socket
## could (audit NET-19, NET-10): none may stop a rule with a runtime error (the runner
## counts each SCRIPT ERROR as a failure) or leave the bag or the session broken. The kinds
## are read from the requests' own scripts, so a new one is covered as it comes.
func _test_every_request_junk() -> void:
	var kinds := {}
	var names: Dictionary = (Protocol as Script).get_script_constant_map()
	var found := RegEx.create_from_string("Protocol\\.([A-Z_]+)\\b")
	for part in ["requests_hands", "requests_things", "requests_plans", "requests_bags", "requests_social"]:
		var text := FileAccess.get_file_as_string("res://src/server/%s.gd" % part)
		for m in found.search_all(text):
			var v: Variant = names.get(m.get_string(1))
			if v is String and m.get_string(1) == m.get_string(1).to_upper():
				kinds[v] = true
	_check(kinds.size() > 60, "the kinds of requests are found in the requests' scripts: %d" % kinds.size())
	var junk: Array = [[], [null], [1], ["x"], [true, true], [{}], [[]], [Vector3i.ZERO], [Vector3.INF],
		[Vector3(NAN, NAN, NAN), Vector3i(1 << 30, -(1 << 30), 1 << 30)], [1 << 62, -(1 << 62), 1 << 62],
		["x".repeat(5000)], [{"a": [1, {"b": null}]}], [-1, -1, -1, -1], [Vector3i(4, 2, 4), Vector3i.UP, 1],
		[0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]]
	var p := _socket_player()
	var s: Session = p[0]
	var host: LocalHost = p[1]
	var r: Requests = host.link.requests
	r.paced = false
	var seq := 1000
	var odd: Array[String] = []
	var t0 := Time.get_ticks_msec()
	for kind: String in kinds:
		for args: Array in junk:
			seq += 1
			var reply: Variant = r.handle([kind, seq, args.duplicate(true)])
			if not reply is Array:
				odd.append(kind)
	_check(odd.is_empty(), "every request with junk gets a reply: %s" % [odd])
	_check(Time.get_ticks_msec() - t0 < 60000, "junk makes no rule work for long: %d ms" % (Time.get_ticks_msec() - t0))
	var slots_ok := true
	for slot: Variant in host.player.inventory.slots:
		slots_ok = slots_ok and (slot == null or (slot is Array and slot.size() >= 2 and slot[0] is String
			and Items.BY_ID.has(slot[0]) and slot[1] is int and slot[1] > 0))
	_check(slots_ok, "the bag holds only real stacks after the junk")
	s.tick(0.1)
	_check(r.handle([Protocol.EAT, seq + 1, ["x"]]) is Array, "the session goes on after it")
	host.stop()


## The face of a block a dig or a block set tells is a step along one axis, or none: any other had fewer than two
## ways across it and stopped the rule with a runtime error (Tools.area_cells; request_fuzz_test, 2026-12-22).
func _test_faces() -> void:
	var p := _socket_player()
	var a = p[2]
	var req = p[1].link.requests
	req.paced = false
	a.teleport(Vector3(8.5, 2.0, 8.5) * WorldData.CELL)
	a.inventory.add("materials:planks", 9)
	var seq := 500
	for face: Vector3i in [Vector3i(1, 1, 0), Vector3i(0, 2, 0), Vector3i(20, 3, 12), Vector3i(-1, 0, 1), Vector3i(1 << 30, -(1 << 30), 5)]:
		seq += 2
		_check(req.handle(Protocol.request(Protocol.DIG, seq, [Vector3i(9, 1, 8), face]))[1] == null
			and req.handle(Protocol.request(Protocol.PLACE, seq + 1, [Vector3i(9, 2, 8), face, 7]))[1] == null,
			"a face that is none is refused: %s" % face)
	for face: Vector3i in [Vector3i.UP, Vector3i.LEFT, Vector3i.BACK, Vector3i.ZERO]:
		seq += 2
		_check(req.handle(Protocol.request(Protocol.DIG, seq, [Vector3i(9, 1, 8), face]))[1] is Dictionary
			and req.handle(Protocol.request(Protocol.PLACE, seq + 1, [Vector3i(9, 2, 8), face, 7]))[1] is Dictionary, "a face of a block is not: %s" % face)


## A player over the socket (_socket_player) at (13, 2, 16) by the land of another, who holds the cells with x and z
## of 16 and more: [the session, the requests, the player, the owner's number].
func _by_a_border() -> Array:
	var p := _socket_player()
	var s: Session = p[0]
	p[1].link.requests.paced = false
	s.placed.read_footprints()
	var owner: int = p[2].id + 7
	var id := s.territory.add_claim(owner, {"cell": Vector3i(16, 2, 16)}, "Аня")
	var all := []
	for z in range(8, 16):
		for x in range(8, 16):
			all.append(Vector2i(x, z))
	s.territory._assign(all, id)
	p[2].teleport(Vector3(14.5, 2.0, 18.5) * WorldData.CELL)
	return [s, p[1].link.requests, p[2], owner]


## The land is asked where a thing stands (Placed.lets), not at its north-west corner: a door, a window or a canvas
## in the wall on the west or the north border of a claim has that corner outside it, and a stranger opened it and
## took it away (request_fuzz_test, 2026-12-22).
func _test_land_where_things_stand() -> void:
	var p := _by_a_border()
	var s: Session = p[0]
	var req = p[1]
	var seq := 600
	for on: Array in [["tools:door_2x2", 1, Vector3i(15, 2, 20)], ["tools:gate", 1, Vector3i(15, 2, 24)],
			["tools:window_2x2", 1, Vector3i(15, 2, 28)], ["tools:canvas_wide", 1, Vector3i(13, 2, 16)],
			["tools:wide_bookcase", 1, Vector3i(15, 2, 22)], ["tools:door_2x3", 2, Vector3i(17, 2, 15)],
			["tools:canvas_small", 2, Vector3i(19, 2, 15)], ["tools:wooden_bench", 2, Vector3i(21, 2, 15)]]:
		var e: Dictionary = s.placed.put(on[0], on[2], {"turn": on[1], "by": p[3]})
		p[2].teleport((Vector3(on[2]) + Vector3(-1.5, 0.0, 0.5)) * WorldData.CELL)
		var cells: Array[Vector3i] = s.placed.cells_of(e)
		_check(not cells.is_empty() and s.territory.claim_at(e.cell).is_empty()
			and cells.all(func(c: Vector3i) -> bool: return s.territory.claim_at(c).get("by", 0) == p[3]),
			"%s stands inside the border, its corner outside" % on[0])
		seq += 10
		if Placed.is_door(e):
			_check(req.handle(Protocol.request(Protocol.PROP_OPEN, seq, [e.key]))[1] == false and not e.open,
				"a stranger does not open %s" % on[0])
		if Placed.is_canvas(e):
			_check(req.handle(Protocol.request(Protocol.PAINT, seq + 1, [e.key, "0" + "1".repeat(64)]))[1] == false, "nor paint %s" % on[0])
		_check(req.handle(Protocol.request(Protocol.PROP_MOVE, seq + 2, [e.key, Vector3i(10, 2, 20), 0]))[1] == false
			and req.handle(Protocol.request(Protocol.PROP_TAKE, seq + 3, [e.key]))[1] == false
			and req.handle(Protocol.request(Protocol.PROP_DESTROY, seq + 4, [e.key]))[1] == false
			and is_same(s.placed.at(e.cell), e) and p[2].inventory.count(on[0]) == 0,
			"a stranger neither moves nor takes %s" % on[0])
		s.territory.claims[s.territory.claims.keys()[0]].by = p[2].id
		_check(req.handle(Protocol.request(Protocol.PROP_TAKE, seq + 5, [e.key]))[1] == true and s.placed.at(e.cell).is_empty(),
			"the land's own player takes %s" % on[0])
		s.territory.claims[s.territory.claims.keys()[0]].by = p[3]


## And of a thing new or moved every cell it will fill is asked: with its corner on free land it was set down across
## the border, the ground there levelled and a bush pulled out (request_fuzz_test, 2026-12-22).
func _test_land_of_new_things() -> void:
	var p := _by_a_border()
	var s: Session = p[0]
	var req = p[1]
	var inv = p[2].inventory
	var bush := Vector3i(16, 2, 20)
	s.world.add_bush(bush, 0)
	inv.add("tools:workbench", 1)
	inv.add("tools:gate", 1)
	inv.add("tools:fence", 2)
	_check(req.handle(Protocol.request(Protocol.PROP_PUT_AT, 700, ["tools:workbench", Vector3i(15, 2, 18), 0, true]))[1] == false
		and s.placed.things.is_empty() and inv.count("tools:workbench") == 1, "a workbench is not set down across the border")
	_check(req.handle(Protocol.request(Protocol.PROP_PUT_AT, 701, ["tools:workbench", Vector3i(12, 2, 20), 0, true]))[1] == true,
		"on free land it is")
	var bench: Dictionary = s.placed.things[0]
	_check(req.handle(Protocol.request(Protocol.PROP_MOVE, 702, [bench.cell, Vector3i(15, 2, 20), 0]))[1] == false
		and is_same(s.placed.things[0], bench) and s.world.bushes.has(bush),
		"nor moved across it, and the bush stands")
	_check(req.handle(Protocol.request(Protocol.PROP_MOVE, 703, [bench.cell, Vector3i(14, 2, 20), 0]))[1] == true, "up to it, it is moved")
	# A gate takes the place of fences, but only where it may stand.
	var fence: Dictionary = s.placed.put("tools:fence", Vector3i(15, 2, 24), {"by": p[2].id})
	_check(req.handle(Protocol.request(Protocol.PROP_PUT_AT, 704, ["tools:gate", Vector3i(15, 2, 24), 0, true]))[1] == false
		and is_same(s.placed.at(fence.cell), fence) and inv.count("tools:gate") == 1 and inv.count("tools:fence") == 2,
		"a gate across the border is not set in, and the fence in its place stays")


## The build mode's eraser on land nobody claimed: another player's things go into the bag only within the hand's reach,
## one's own, the team's and nobody's as far as a plan reaches (queue 2э, 2026-12-22: a stroke emptied a
## camp with no post from 32 m off).
func _test_eraser_far() -> void:
	var p := _by_a_border()
	var s: Session = p[0]
	var req = p[1]
	var who = p[2]
	var inv = who.inventory
	var near := Vector3i(11, 2, 18)
	var far := Vector3i(3, 2, 3)
	_check(WorldActions.within_hand(who, s.placed.center({"item": "tools:chest", "cell": near, "turn": 0}))
		and not WorldActions.within_hand(who, s.placed.center({"item": "tools:chest", "cell": far, "turn": 0})), "one near, one far")
	var seq := 800
	for on: Array in [[p[3], far, false, "a stranger's chest far off stays"], [p[3], near, true, "one within the hand's reach is taken"],
			[who.id, far, true, "one's own is taken from afar"], [0, far, true, "nobody's too"]]:
		var e: Dictionary = s.placed.put("tools:chest", on[1], {"by": on[0]})
		e.items.add("resources:stone", 3)
		seq += 1
		var n: Variant = req.handle(Protocol.request(Protocol.PLAN, seq, ["plane", on[1], on[1] + Vector3i(1, 0, 1), 2, 1, true, 0]))[1]
		_check(n == int(on[2]) and is_same(s.placed.at(on[1]), e) != on[2] and inv.count("tools:chest") == int(on[2]), "%s: %s" % [on[3], n])
		if on[2]:
			inv.slots[inv.slots.find_custom(func(x) -> bool: return x != null and x[0] == "tools:chest")] = null
		else:
			s.placed._remove(e)
	# A teammate's is one's own.
	s.teams.of = {who.id: 1, p[3]: 1}
	var theirs: Dictionary = s.placed.put("tools:chest", far, {"by": p[3]})
	_check(req.handle(Protocol.request(Protocol.PLAN, seq + 1, ["plane", far, far + Vector3i(1, 0, 1), 2, 1, true, 0]))[1] == 1
		and not s.placed.things.has(theirs), "and a teammate's")


## A bottle is opened only from the bag's own slots: no slot out of the bag, no slot that
## holds nothing to open; a bottle opens into its note, map and empty bottle (Treasure).
func _test_requests_open() -> void:
	req._sparing_times.clear()
	a.give("materials:tar", 1)
	_check(req._rule(Protocol.OPEN, [999]) == null and req._rule(Protocol.OPEN, ["0"]) == null and req._rule(Protocol.OPEN, [-1]) == null,
		"no opening of a slot out of the bag, or of no slot")
	var tar: int = a.inventory.slots.find(a.inventory.slots.filter(func(s) -> bool: return s != null and s[0] == "materials:tar")[0])
	_check(req._rule(Protocol.OPEN, [tar]) == false and a.inventory.count("materials:tar") == 1, "tar is nothing to open")
	a.inventory.remove("materials:tar", 1)
	a.give("resources:message_bottle", 1)
	var i: int = a.inventory.slots.find(a.inventory.slots.filter(func(s) -> bool: return s != null and s[0] == "resources:message_bottle")[0])
	_check(req._rule(Protocol.OPEN, [i]) == true and a.inventory.count("resources:message_bottle") == 0
		and a.inventory.count("resources:treasure_map") == 1
		and a.inventory.count("resources:traveller_note") + a.inventory.count("resources:sea_tune") == 1,
		"a bottle in the bag opens into its note (or a sheet of notes) and map")
	for id: String in ["resources:treasure_map", "resources:traveller_note", "resources:sea_tune", "resources:glass_bottle"]:
		a.inventory.remove(id, a.inventory.count(id))


## A bottle is thrown into the sea only from the bag's own slots, only a bottle to send, only with a written note in
## it, only by the sea (SeaPost.cast): an empty bottle away from the water stays in the bag.
func _test_requests_sea_cast() -> void:
	req._sparing_times.clear()
	_check(req._rule(Protocol.SEA_CAST, [999]) == null and req._rule(Protocol.SEA_CAST, ["0"]) == null
		and req._rule(Protocol.SEA_CAST, [-1]) == null, "no throwing of a slot out of the bag, or of no slot")
	a.give("materials:tar", 1)
	var tar: int = a.inventory.slots.find(a.inventory.slots.filter(func(s) -> bool: return s != null and s[0] == "materials:tar")[0])
	_check(req._rule(Protocol.SEA_CAST, [tar]) == false and a.inventory.count("materials:tar") == 1, "tar is no bottle to throw")
	a.inventory.remove("materials:tar", 1)
	a.give("resources:post_bottle", 1)
	var i: int = a.inventory.slots.find(a.inventory.slots.filter(func(s) -> bool: return s != null and s[0] == "resources:post_bottle")[0])
	_check(req._rule(Protocol.SEA_CAST, [i]) == false and a.inventory.count("resources:post_bottle") == 1
		and req.session.world.sea_post.is_empty(), "an empty bottle is not thrown")
	a.inventory.remove("resources:post_bottle", 1)


## A chest is buried only from the bag's own slots, only one to bury with things in it (ActionsDig.bury), and a map says
## only what its maker writes, cut and made safe (OwnTreasure.write).
func _test_requests_bury() -> void:
	_check(req._rule(Protocol.BURY, [999]) == null and req._rule(Protocol.BURY, ["0"]) == null and req._rule(Protocol.BURY, [-1]) == null
		and req._rule(Protocol.MAP_WRITE, [999, "x"]) == null and req._rule(Protocol.MAP_WRITE, [0, 5]) == null
		and req._rule(Protocol.MAP_WRITE, [0, "x".repeat(Requests.NOTE_MAX + 1)]) == null, "burying: a slot of the bag, words not too long")
	a.give("tools:cache_box", 1)
	var i: int = a.inventory.slots.find(a.inventory.slots.filter(func(s) -> bool: return s != null and s[0] == "tools:cache_box")[0])
	var before: int = req.session.world.buried.size()
	_check(req._rule(Protocol.BURY, [i]) == {} and a.inventory.count("tools:cache_box") == 1 and req.session.world.buried.size() == before,
		"an empty chest is not buried")
	_check(req._rule(Protocol.MAP_WRITE, [i, "x"]) == false, "a chest is no map to write on")
	var own := OwnTreasure.SEP.join(PackedStringArray(["3,4", str(a.id), "A", "", ""]))
	var other := OwnTreasure.SEP.join(PackedStringArray(["3,4", "777", "B", "his", ""]))
	a.inventory.slots[i] = Inventory.stack("tools:cache_map", 1, 0, null, Inventory.NORMAL, own)
	_check(req._rule(Protocol.MAP_WRITE, [i, "Под\u202e" + OwnTreasure.SEP + "9,9\n" + "y".repeat(500)]) == true, "its maker writes the hint")
	var said := OwnTreasure.read(Inventory.text_of(a.inventory.slots[i]))
	_check(said.at == "3,4" and said.by == a.id and said.hint.length() <= OwnTreasure.LETTERS and said.hint.begins_with("Под")
		and not "\u202e" in said.hint, "the hint is made safe and cut, the spot stays: %s" % [said])
	a.inventory.slots[i] = Inventory.stack("tools:cache_map", 1, 0, null, Inventory.NORMAL, other)
	_check(req._rule(Protocol.MAP_WRITE, [i, "mine"]) == false and Inventory.text_of(a.inventory.slots[i]) == other,
		"another's map is not written on")
	_check(req.PACED.has(Protocol.BURY) and req.PACED.has(Protocol.MAP_WRITE), "burying and writing take the hands' time")
	a.inventory.slots[i] = null


## Water poured into what is dug (ActionsDig.flood_cells, decision 214) is bounded: a dig
## asked for beside a hollow running off the kept world, or bigger than FLOOD_MOST, is
## refused, so no request floods without end.
func _test_flood_bounded() -> void:
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.WATER if x < 4 else Mat.DIRT)
			w.set_cell(x, 2, z, Mat.DIRT if x >= 4 else Mat.AIR)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	# A tunnel from the shore to the world's edge: digging its end at the shore would spill off the world.
	for x in range(5, 32):
		w.set_cell(x, 1, 10, Mat.AIR)
	_check(actions.flood_cells(Vector3i(4, 1, 10)) == null and actions.water_holds(Vector3i(4, 1, 10)),
		"a hollow running off the kept world is not flooded, its wall not dug")
	for x in range(5, 32):
		w.set_cell(x, 1, 10, Mat.DIRT)
	for z in range(12, 30):
		for x in range(6, 30):
			w.set_cell(x, 1, z, Mat.AIR)
	w.set_cell(5, 1, 20, Mat.AIR)
	var fills: Variant = actions.flood_cells(Vector3i(4, 1, 20))
	_check(fills == null, "a hollow bigger than FLOOD_MOST is not flooded")
	_check(actions.flood_cells(Vector3i(4, 1, 5)) is Array and actions.flood_cells(Vector3i(4, 1, 5)).size() == 1,
		"a cell beside the water alone fills alone")


## The home network's questions and cards (src/shared/net/lan.gd): a server answers only
## an address of a home network, once per REPLY_GAP an address and REPLIES_MOST a second
## in all (no flood of answers out of a flood of questions); a game lists only a card of
## this game from a home network with every value in bounds, its name made safe.
func _test_lan() -> void:
	var b := LanBeacon.new()
	_check(not b._may_answer("8.8.8.8", 0.0) and not b._may_answer("2001:db8::1", 0.0), "a stranger of the internet is not answered")
	_check(b._may_answer("192.168.1.20", 0.0), "a home network's game is answered")
	_check(not b._may_answer("192.168.1.20", 0.2), "nor twice within REPLY_GAP")
	_check(b._may_answer("192.168.1.20", 0.6), "and again after it")
	var given := 0
	for i in 200:
		if b._may_answer("10.0.%d.%d" % [i / 250, i % 250 + 1], 5.0):
			given += 1
	_check(given == LanBeacon.REPLIES_MOST, "answers a second at most: %d" % given)
	_check(Lan.is_ask(Lan.ask()) and not Lan.is_ask("CLOEVERDEN!".to_ascii_buffer()), "only the game's question is a question")
	var good := Lan.card(7777, ServerFacts.of("ok", 1, 8, false))
	_check(not Lan.card_of(good, "192.168.1.5").is_empty(), "a card of the home network is listed")
	_check(Lan.card_of(good, "93.184.216.34").is_empty(), "a card from outside the home networks is not")
	var junk := [
		"not json", "[1,2]", JSON.stringify({"g": "other", "port": 1, "n": 0, "max": 1}),
		JSON.stringify({"g": ServerFacts.GAME, "port": 0, "n": 0, "max": 8}),
		JSON.stringify({"g": ServerFacts.GAME, "port": 70000, "n": 0, "max": 8}),
		JSON.stringify({"g": ServerFacts.GAME, "port": "7777", "n": 0, "max": 8}),
		JSON.stringify({"g": ServerFacts.GAME, "port": 7777, "n": -1, "max": 8}),
		JSON.stringify({"g": ServerFacts.GAME, "port": 7777, "n": 1, "max": 0}),
		JSON.stringify({"g": ServerFacts.GAME, "port": 7777, "n": 1e9, "max": 8}),
		JSON.stringify({"g": ServerFacts.GAME, "port": 7777, "n": 1, "max": 8, "name": "x".repeat(600)}),
	]
	for j: String in junk:
		_check(Lan.card_of(j.to_utf8_buffer(), "192.168.1.5").is_empty(), "junk is not listed: %s" % j.left(60))
	var odd := Lan.card_of(JSON.stringify({"g": ServerFacts.GAME, "port": 7777, "n": 1, "max": 8, "pw": "yes",
		"name": "a\u202eb\nc" + "z".repeat(100)}).to_utf8_buffer(), "10.1.2.3")
	_check(not odd.is_empty() and odd.title.length() <= ServerFacts.TITLE_MOST and not "\n" in odd.title and not "\u202e" in odd.title
		and odd.password == false and odd.url == "ws://10.1.2.3:7777", "a card's name is made safe, only true asks a password: %s" % [odd])
	_check(odd.pvp == "" and odd.newcomer == 0, "a server of before tells nothing of its fights")
	var longest := Lan.card(65535, ServerFacts.of("Ж".repeat(200), 999, 999, true, "land", ServerFacts.NEWCOMER_MOST))
	_check(longest.size() <= Lan.PACKET_MOST and not Lan.card_of(longest, "10.1.2.3").is_empty(), "the longest card fits its packet: %d" % longest.size())


## What a server tells of itself to one who has not joined (Protocol.ABOUT, ServerFacts): so many answers to an
## address in a while; nothing of the world, the players or the message in it; a game takes no value out of
## bounds, skips a field it does not know.
func _test_about() -> void:
	var cfg := Config.new()
	cfg.password = "тайна"
	cfg.motd = "Секретный сбор"
	var net := Server.new(null, cfg, {"mods": []})
	var given := 0
	for i in Server.ABOUT_ASKS * 3:
		given += 1 if net._may_tell("93.184.216.34", 100.0 + i * 0.01) else 0
	_check(given == Server.ABOUT_ASKS, "one address is answered so often in a while: %d" % given)
	_check(net._may_tell("93.184.216.35", 100.5), "another is answered meanwhile")
	_check(net._may_tell("93.184.216.34", 101.0 + Server.ABOUT_WINDOW), "and the first again later")
	given = 0
	for i in Server.ABOUT_ASKS_LOCAL * 2:
		given += 1 if net._may_tell("127.0.0.1", 200.0 + i * 0.01) else 0
	_check(given == Server.ABOUT_ASKS_LOCAL, "all of a tunnel's together too: %d" % given)
	for i in 5000:
		net._may_tell("10.%d.%d.1" % [i / 250, i % 250], 300.0 + i * 0.001)
	net._pruned_at = -INF
	net._prune(400.0)
	_check(net._asked.is_empty(), "the addresses that asked long ago are forgotten")
	var facts := net.facts()
	var words := str(facts)
	_check(not words.contains("тайна") and not words.contains("сбор") and facts.keys() == ["g", "b", "c", "p", "name", "n", "max", "pw", "pvp", "nm"],
		"no password and no message are told: %s" % [facts.keys()])
	_check(ServerFacts.read(facts).get("password") == true and ServerFacts.read(facts.merged({"world": "abc", "later": [1, 2]})) == ServerFacts.read(facts),
		"a field of a later version is skipped")
	for v: Variant in [null, 5, "x", [], {}, {"g": 5}, {"g": "cloeverden"}, facts.merged({"n": NAN}, true), facts.merged({"n": INF}, true),
			facts.merged({"n": 1e18}, true), facts.merged({"n": -1}, true), facts.merged({"n": "1"}, true), facts.merged({"max": 0}, true),
			facts.merged({"max": null}, true), facts.merged({"g": "other"}, true)]:
		_check(ServerFacts.read(v).is_empty(), "no server is read from %s" % str(v).left(60))
	for v: Variant in [5, null, "duel", ["all"], "ALL", "x".repeat(100000)]:
		_check(ServerFacts.read(facts.merged({"pvp": v}, true)).pvp == "", "a mode of fights that is none: %s" % str(v).left(20))
	for v: Variant in [-5, NAN, INF, "60", null, 1 << 40]:
		_check(ServerFacts.read(facts.merged({"nm": v}, true)).newcomer == 0, "minutes that are none: %s" % str(v))
	_check(ServerFacts.of("a", 0, 8, false, "junk").pvp == "land", "a mode the rules do not know works as by the land")
	_check(ServerFacts.read(facts.merged({"name": ["x"], "pw": 1, "p": "15", "c": 7}, true)).get("password") == false, "values of another kind do no harm")


## The message of the day (Motd): the host of someone else's server writes it, every player reads it.
func _test_motd() -> void:
	var says := {
		"  Привет,   путник!  ": "Привет, путник!",
		"Раз\r\nдва\rтри\u2028четыре": "Раз\nдва\nтри\nчетыре",
		"\n\n\nНе бить\n\n\n\nновичков\n\n": "Не бить\n\nновичков",
		"при\u202Eвет\u200B\u0007 всем": "привет всем",
		"[bag_is_full]": "bag_is_full",
		"[[[bag_is_full]]]": "[[[bag_is_full]]]",
		"Привет\n[bag_is_full]": "Привет\nbag_is_full",
		"\u001e[\"[you_died]\"]": "[\"[you_died]\"]",
		"[b]Жирно[/b] и [url=x]ссылка[/url]": "[b]Жирно[/b] и [url=x]ссылка[/url]",
		"Наш сайт https://evil.example/a?b=1 тут": "Наш сайт … тут",
		"HTTP://EVIL.example": "…",
		"зайди на www.evil.example": "зайди на …",
		"чат: discord.gg/abc123": "чат: …",
		"сайт evil.com, заходите": "сайт …, заходите",
		"javascript://x": "…",
		"h\u200Bttps://evil.example": "…",
		"Рейды в 19.30, т.е. вечером, и т.д. Версия v0.6.1650. Да/нет.": "Рейды в 19.30, т.е. вечером, и т.д. Версия v0.6.1650. Да/нет.",
		"": "",
		" \n \n ": "",
	}
	for t: String in says:
		_check(Motd.clean(t) == says[t], "%s -> %s" % [JSON.stringify(t), JSON.stringify(Motd.clean(t))])
	var long := Motd.clean("ж".repeat(100000))
	_check(long.length() == Motd.MOST, "a long one is cut")
	var many := Motd.clean("\n".join(range(40).map(func(i: int) -> String: return "п%d" % i)))
	_check(many.split("\n").size() == Motd.LINES and many.contains("п39"), "its lines past the last go on in it: %s" % JSON.stringify(many))
	var cut_key := Motd.clean("я".repeat(Motd.MOST - 14) + "\n[bag_is_full]!")
	_check(not Lang.is_key(cut_key.split("\n")[-1]) and Lang.written(cut_key) == cut_key, "nor is a key made by the cut: %s" % JSON.stringify(cut_key.right(16)))
	_check(Motd.clean(Motd.clean(many)) == Motd.clean(many) and Motd.clean(says.keys()[1]) == Motd.clean(Motd.clean(says.keys()[1])),
		"cleaned twice is the same")
	_check(Motd.typed("Раз\\nдва") == "Раз\nдва" and Motd.one_line("Раз\n\nдва") == "Раз два", "a command writes a new line as \\n; the chat takes one line")
	_check(Motd.has_link("на evil.com!") and not Motd.has_link("Привет. Да, т.е. нет"), "the host is told of a link")
	# The host writes it by a command, a player does not; the settings file keeps it and nothing the command line said.
	var was := Config.file
	Config.file = "user://motd_test.cfg"
	var f := ConfigFile.new()
	f.set_value("server", "title", "Дача")
	f.set_value("server", "motd", "Старое\nсообщение")
	f.save(Config.file)
	var cfg := Config.new()
	cfg.read()
	_check(cfg.motd == "Старое\nсообщение", "the settings file's message is read: %s" % cfg.motd)
	cfg.take_args(PackedStringArray(["--password", "тайна", "--port", "8123", "--motd", "Из\\nстроки"]))
	_check(cfg.motd == "Из\nстроки", "the command line's is taken over it")
	var net := Server.new(null, cfg, {"mods": []})
	net.keep_setting = cfg.keep
	_check(net.command("motd новое", Server.ROLE_PLAYER).contains("owner") and cfg.motd == "Из\nстроки", "a player does not write it")
	_check(net.command("/motd", Server.ROLE_HOST) == "message of the day: Из\nстроки", "a host reads it")
	net.command("/motd Не бить новичков\\nСклад у моста http://evil.example", Server.ROLE_HOST)
	_check(cfg.motd == "Не бить новичков\nСклад у моста …", "and writes it: %s" % cfg.motd)
	f = ConfigFile.new()
	f.load(Config.file)
	_check(f.get_value("server", "motd") == cfg.motd and f.get_value("server", "title") == "Дача"
		and not f.has_section_key("server", "password") and not f.has_section_key("server", "port"),
		"the file keeps it, and not the password of the command line")
	net.command("motd -")
	f.load(Config.file)
	_check(cfg.motd == "" and f.get_value("server", "motd") == "" and net.command("motd").begins_with("no message"), "«-» takes it away")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.file))
	Config.file = was




## What a server tells the game to keep its map under (the welcome's `map`) names a folder on the player's device: only a
## hash is taken, so no server has the game write outside the folder of the maps (MapKeeper; decision 245). The number it
## is made of is told to nobody, and each player is told another, so neither a server nor a player can name a world that is
## not theirs.
func _test_map_name() -> void:
	var link := ServerLink.new(null)
	for bad: Variant in [null, 5, true, "", ".", "..", "../saves/1-11111", "../" + "a".repeat(29), "a/" + "b".repeat(30), "a".repeat(31), "a".repeat(33),
			"g".repeat(32), "user://" + "a".repeat(25), ["a".repeat(32)], {"a": 1}]:
		link.welcome = {"ok": true, "map": bad}
		_check(link.map_name() == "", "no name for a map: %s" % [bad])
	link.welcome = {"ok": true}
	_check(link.map_name() == "", "a server may tell none")
	link.welcome = {"ok": true, "map": "0123456789abcdef".repeat(2)}
	_check(link.map_name() == "0123456789abcdef".repeat(2), "a name of the kind is taken")
	var store := WorldStore.new("user://test_saves/none")
	var cfg := Config.new()
	cfg.max_players = 4
	for saved: bool in [true, false]:
		var server := Server.new(null, cfg, {"mods": []})
		if saved:
			server.store = ServerStore.new(store, null, {}, {WorldStore.ID: "0123456789abcdef0123456789abcdef"})
		var names := {}
		for i in 3:
			var device := Seal.name_of(PackedByteArray([i]))
			names[server.map_name(device)] = true
			_check(server.map_name(device) == server.map_name(device) and not server.map_name(device).contains(device), "a device's name for the world stays")
			link.welcome = {"ok": true, "map": server.map_name(device)}
			_check(link.map_name() == server.map_name(device), "and is one the game takes")
		_check(names.size() == 3, "each player is told their own")
		if saved:
			_check(not names.keys().any(func(n: String) -> bool: return n.contains(server.store.world_id())), "the world's number is not among them")
		else:
			var other := Server.new(null, cfg, {"mods": []})
			_check(other.map_name("x") != server.map_name("x"), "a world not saved has a number of this run alone")
