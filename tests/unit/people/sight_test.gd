extends "res://tests/unit/test_case.gd"
## Who sees whom in the dark (Sight, decision 244) and what the server tells of the others by it (PlayerLink): one not
## seen is not told of at all, a shape has no name and a number made up, one in the light is known by name from anywhere;
## music from the dark has no more than a rough place; nobody is found in the dark by asking.

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Mirror := preload("res://src/client/net/mirror.gd")
const Sight := preload("res://src/shared/game/player/sight.gd")
const Wildfire := preload("res://src/shared/game/nature/wildfire.gd")
const Vessels := preload("res://src/shared/game/placed/vessels.gd")
const Choices := preload("res://src/client/common/choices.gd")
const SettingsBase := preload("res://src/client/ui/settings/settings_base.gd")

const CELL := WorldData.CELL
## A name nobody else in the messages has.
const STRANGER := "Незнакомка"


func run() -> void:
	_test_sky()
	_test_cave()
	_test_edge()
	_test_lights()
	_test_glow()
	_test_friends()
	_test_attack()
	_test_told()
	_test_hurt_told()
	_test_known()
	_test_works()
	_test_music()
	_test_asked()
	_test_crew()
	_test_beasts()
	_test_day()


## One to be seen: where they stand and how far the light they carry reaches.
class Someone extends RefCounted:
	var id := 0
	var position := Vector3.ZERO
	var light := 0.0
	var vessel := 0

	func _init(i: int, at: Vector3) -> void:
		id = i
		position = at

	func light_reach() -> float:
		return light

	func is_dead() -> bool:
		return false


## A field of stone under the open sky, its floor over the sea's surface, at midnight with no moon and no clouds:
## [Sight, who sees, who is seen].
func _night(size := 64) -> Array:
	var w := _flat(size)
	w.sea_level = 0
	var sight := Sight.new()
	sight.world = w
	sight.clock = _midnight()
	sight.placed = _placed(w)
	var a := Someone.new(1, Vector3(4.5, 1.0, 4.5) * CELL)
	var b := Someone.new(2, Vector3(4.5, 1.0, 4.5) * CELL)
	sight.players = [a, b]
	return [sight, a, b]


static func _midnight() -> Clock:
	var clock := Clock.new()
	clock.time_of_day = 0.0
	clock.moon_pin = 0.0
	clock.clouds = 0.0
	return clock


## What `b` is to `a` standing `cells` east of them, as looked at anew; `was` what they were.
func _at(n: Array, cells: float, was := Sight.HIDDEN) -> int:
	n[2].position = n[1].position + Vector3(cells * CELL, 0.0, 0.0)
	n[0]._looks.clear()
	return n[0].sees(n[1], n[2], was, 0.0)


## How far (whole cells) `b` is seen, and known by name.
func _reach(n: Array, least := Sight.SHAPE) -> int:
	var out := 0
	for i in range(1, 58):
		if _at(n, i) >= least:
			out = i
	return out


func _test_sky() -> void:
	var n := _night()
	var clock: Clock = n[0].clock
	_check(_reach(n) == 10 and _reach(n, Sight.NAMED) == 4, "with no moon a shape from 10 cells, a name from 4: %d, %d" % [_reach(n), _reach(n, Sight.NAMED)])
	clock.snow = 1.0
	_check(_reach(n) == 16 and _reach(n, Sight.NAMED) == 4, "over snow from 16: %d" % _reach(n))
	for x in range(0, 64):
		n[0].world.set_cell(x, 6, 4, Mat.STONE)
	_check(_reach(n) == 10, "no snow under a roof: %d" % _reach(n))
	for x in range(0, 64):
		n[0].world.set_cell(x, 6, 4, Mat.AIR)
	clock.snow = 0.0
	clock.moon_pin = 0.05
	var dim := _reach(n)
	var dim_name := _reach(n, Sight.NAMED)
	_check(dim > 14 and dim < 25 and dim_name > 6 and dim_name < dim, "a thin moon shows farther, smoothly: %d, %d" % [dim, dim_name])
	clock.moon_pin = 0.376
	_check(_at(n, 57.0) == Sight.NAMED, "by half a moon everybody is seen")
	clock.moon_pin = 1.0
	clock.clouds = 1.0
	_check(_reach(n) > 28, "the full moon behind the clouds nearly so: %d" % _reach(n))
	clock.moon_pin = 0.0
	clock.clouds = 0.0
	clock.time_of_day = 0.5
	_check(_at(n, 57.0) == Sight.NAMED, "by day everybody is seen")
	_check(is_equal_approx(clock.sky_light(0.0), clock.daylight()), "a clear day is as light as it is")


## A cave is dark by its depth, day or night, as the shaders darken it: by the setting as it comes.
func _test_cave() -> void:
	var n := _night()
	var clock: Clock = n[0].clock
	n[0].world.sea_level = 20
	_check(_reach(n) == 4 and _reach(n, Sight.NAMED) == 4, "in the black of a cave 4 cells: %d" % _reach(n))
	clock.time_of_day = 0.5
	_check(_reach(n) == 4, "by day too: %d" % _reach(n))
	n[0].world.sea_level = 4
	_check(_at(n, 57.0) == Sight.NAMED, "a few levels down the day still lights")
	clock.time_of_day = 0.0
	var part := _reach(n)
	_check(part > 4 and part < 10, "and the night there is darker than the open one: %d" % part)
	_check(Choices.DEPTH_STEPS[SettingsBase.DEFAULTS.cut_depth] == Sight.DEPTH_STEP, "the picture darkens the depths as the rule does")


## One seen stays seen a little farther than they come into sight at, so nobody blinks on the edge.
func _test_edge() -> void:
	var n := _night()
	_check(_at(n, 11.0) == Sight.HIDDEN and _at(n, 11.0, Sight.SHAPE) == Sight.SHAPE and _at(n, 12.5, Sight.SHAPE) == Sight.HIDDEN,
		"seen from 10, lost past 12")
	_check(_at(n, 5.0) == Sight.SHAPE and _at(n, 5.0, Sight.NAMED) == Sight.NAMED and _at(n, 6.5, Sight.NAMED) == Sight.SHAPE,
		"named from 4, a shape past 6")
	n[2].position = n[1].position + Vector3(0.0, 11.0 * CELL, 0.0)
	_check(n[0].sees(n[1], n[2], Sight.HIDDEN, 1.0) == Sight.HIDDEN, "far up is as far as far off")


## By a fire, a light set down, a candle on a table and a light held: lit from afar within the ring, not past it, not behind
## a wall, not by a fire out.
func _test_lights() -> void:
	var n := _night()
	var placed: Placed = n[0].placed
	var by := Vector3i(30, 1, 4)
	placed.put("core:campfire", by, {"fuel": 1.0e9})
	var fire: Dictionary = placed.fires[0]
	_check(_at(n, 30.0) == Sight.NAMED and _at(n, 37.0) == Sight.NAMED and _at(n, 41.0) == Sight.HIDDEN, "by a fire one is seen from anywhere")
	fire.fuel = 0.0
	_check(_at(n, 30.0) == Sight.NAMED and _at(n, 36.0) == Sight.HIDDEN, "a fire burning low lights less")
	fire.fuel = 1.0e9
	fire.lit = false
	_check(_at(n, 30.0) == Sight.HIDDEN, "one out does not")
	fire.lit = true
	for y in range(1, 6):
		for z in range(0, 12):
			n[0].world.set_cell(33, y, z, Mat.STONE)
	_check(_at(n, 31.0) == Sight.HIDDEN and _at(n, 27.0) == Sight.NAMED, "behind a wall its light does not fall")
	for y in range(1, 6):
		for z in range(0, 12):
			n[0].world.set_cell(33, y, z, Mat.LEAVES)
	_check(_at(n, 31.0) == Sight.NAMED, "the leaves of a crown let it by")
	placed._remove(fire)
	_check(_at(n, 31.0) == Sight.HIDDEN, "no fire, no light")
	placed.put_light("tools:lantern", Vector3i(40, 1, 4))
	_check(_at(n, 44.0) == Sight.NAMED and _at(n, 50.0) == Sight.HIDDEN, "by a lantern set down")
	placed._remove(placed.lights[0])
	var table := ""
	var candle := ""
	for id: String in Items.IDS:
		if table == "" and Items.BY_ID[id].get("tabletop", 0) > 0:
			table = id
		if candle == "" and Items.BY_ID[id].get("top_light", 0.0) > 0.0:
			candle = id
	var set_out := placed.put(table, Vector3i(20, 1, 4), {"top": [candle], "top_lit": 1})
	_check(set_out.top_lit == 1, "a candle burns on the table")
	_check(_at(n, 18.0) == Sight.NAMED and _at(n, 30.0) == Sight.HIDDEN, "by a candle on a table")
	set_out.top_lit = 0
	_check(_at(n, 18.0) == Sight.HIDDEN, "not by one put out")
	placed._remove(set_out)
	n[2].light = 5.0
	_check(_at(n, 57.0) == Sight.NAMED, "with a torch in the hand one is seen from anywhere")
	n[2].light = 0.0
	var c := Someone.new(3, n[1].position + Vector3(40.0 * CELL, 0.0, 0.0))
	c.light = 5.0
	n[0].players.append(c)
	_check(_at(n, 34.0) == Sight.NAMED and _at(n, 28.0) == Sight.HIDDEN, "and so is one beside them")
	# One in the light stays so for a moment and a cell past its edge.
	_at(n, 34.0)
	n[0].look(n[2], 0.0)
	n[2].position = n[1].position + Vector3(20.0 * CELL, 0.0, 0.0)
	_check(n[0].sees(n[1], n[2], Sight.NAMED, 0.3) == Sight.NAMED and n[0].sees(n[1], n[2], Sight.NAMED, 1.0) == Sight.HIDDEN,
		"out of the light, still lit for a moment")


## By lava, crystals and a forest fire.
func _test_glow() -> void:
	var n := _night()
	var shining := Mat.lit.find(1)
	_check(shining > 0, "some material shines")
	n[0].world.set_cell(33, 1, 4, shining)
	_check(_at(n, 25.0) == Sight.NAMED and _at(n, 20.0) == Sight.HIDDEN, "by a cell that shines")
	n[0].world.set_cell(31, 1, 4, Mat.STONE)
	n[0].world.set_cell(31, 2, 4, Mat.STONE)
	_check(_at(n, 25.0) == Sight.HIDDEN, "not behind a wall")
	n[0].world.set_cell(33, 1, 4, Mat.AIR)
	n[0].wildfire = Wildfire.new(n[0].world, n[0].clock, null)
	n[0].wildfire.burning[Vector2i(50, 4)] = {"kind": Wildfire.TREE, "y": 1}
	_check(_at(n, 40.0) == Sight.NAMED and _at(n, 33.0) == Sight.HIDDEN, "by a burning tree")


## One's own team, the two of a duel, one afloat.
func _test_friends() -> void:
	var n := _night()
	var s := Session.new(n[0].world, null, _midnight(), Rules.new(), n[0].placed)
	n[0].teams = s.teams
	n[0].duels = s.duels
	_check(_at(n, 30.0) == Sight.HIDDEN, "strangers to begin with")
	var duel := {"ids": [1, 2], "names": {1: "Аня", 2: "Боря"}, "start": 5.0}
	s.duels.duels = {1: duel, 2: duel}
	_check(_at(n, 30.0) == Sight.NAMED, "the two of a duel see each other from its countdown on")
	duel.start = -5.0
	_check(_at(n, 30.0) == Sight.NAMED, "and as they fight")
	s.duels.duels = {}
	s.teams.invite(1, "Аня", 2, 0.0)
	s.teams.accept(2, "Боря", 1, 0.0)
	_check(s.teams.together(1, 2) and _at(n, 57.0) == Sight.NAMED, "one's own team is always seen")
	s.teams.leave(2)
	n[2].vessel = 7
	_check(_at(n, 30.0) == Sight.SHAPE and _at(n, 3.0) == Sight.NAMED, "one in a boat is seen as far as the boat")
	s.close()


## One who struck or shot is seen by all for two seconds, as a shape.
func _test_attack() -> void:
	var n := _night()
	_at(n, 30.0)
	n[0].reveal(n[2], 10.0)
	_check(n[0].sees(n[1], n[2], Sight.HIDDEN, 11.9) == Sight.SHAPE and n[0].sees(n[1], n[2], Sight.SHAPE, 12.1) == Sight.HIDDEN,
		"two seconds and no more")
	var s := _two()
	var bow := ""
	for id: String in Items.BY_ID:
		if Tools.shoots(Tools.weapon(id)) and Items.BY_ID[id].ammo != "":
			bow = id
			break
	var b = s[2].who
	b.inventory.add(bow, 1)
	b.inventory.add(Tools.weapon(bow).ammo, 5)
	b.hands = [bow, ""]
	_check(_people(s[1]).is_empty(), "far off in the dark: not told of")
	s[0].actions.shoot(b, b.position + Vector3(5.0, 0.0, 0.0), 1.0)
	var told := _people(s[1])
	_check(told.size() == 1 and told[0][1] == "", "they shot: told of, with no name: %s" % [told])
	_close(s)


## Two players over a socket in a dark field: [session, the link of the one told, the link of the stranger], 30 cells
## apart.
func _two() -> Array:
	var w := _flat(96)
	w.sea_level = 0
	var s := Session.new(w, null, _midnight(), Rules.new(), _placed(w))
	var a := PlayerLink.new(s)
	var b := PlayerLink.new(s)
	a.who.id = 1
	a.who.player_name = "Аня"
	b.who.id = 2
	b.who.player_name = STRANGER
	a.who.teleport(Vector3(10.5, 1.0, 10.5) * CELL)
	b.who.teleport(Vector3(40.5, 1.0, 10.5) * CELL)
	return [s, a, b]


func _close(s: Array) -> void:
	s[1].leave()
	s[2].leave()
	s[0].close()


static func _events(l) -> Array:
	return l.flush().map(func(b: PackedByteArray) -> Array: return Protocol.decode(b))


## The PERSON entries among the events of link `l` now.
static func _people(l) -> Array:
	var out := []
	for e: Array in _events(l):
		if e[0] == Protocol.PERSON:
			out.append_array(e[1])
	return out


static func _of(events: Array, kind: String) -> Array:
	return events.filter(func(e: Array) -> bool: return e[0] == kind).map(func(e: Array) -> Variant: return e[1])


## Puts the stranger `cells` east of the one told, looked at anew.
static func _put(s: Array, cells: float) -> void:
	s[2].who.teleport(s[1].who.position + Vector3(cells * CELL, 0.0, 0.0))
	s[0].sight._looks.clear()


## A hurt is told to the one hurt and to those who see them, and a beast to the one it is after.
func _test_hurt_told() -> void:
	var s := _two()
	_put(s, 2.0)
	_events(s[1])
	_events(s[2])
	var from: Vector3 = s[1].who.position
	s[0].fights.struck.emit(s[2].who, from, 11.5, "tools:iron_sword")
	var own := _of(_events(s[2]), Protocol.HURT)
	var seen := _of(_events(s[1]), Protocol.HURT)
	_check(own == [[0, from, 12, "player:tools:iron_sword", false]], "the one hurt is told of it as their own: %s" % [own])
	_check(seen.size() == 1 and seen[0][0] > 0 and seen[0][2] == 12, "one who sees them is told whom: %s" % [seen])
	s[2].who.vitals.health = 0.0
	s[0].fights.struck.emit(s[2].who, from, 11.5, "tools:iron_sword")
	_check(_of(_events(s[2]), Protocol.HURT)[0][4] and _of(_events(s[1]), Protocol.HURT)[0][4], "the blow that kills is told as such")
	s[2].who.vitals.health = 50.0
	var wolf = s[0].wildlife._add("animals:wolf", s[1].who.position + Vector3(4.0, 0.0, 0.0))
	wolf.state = "charge"
	wolf.foe = s[1].who
	_check(s[0].wildlife.after(wolf, s[1].who) and not s[0].wildlife.after(wolf, s[2].who), "the wolf is after the one, not after the other")
	_put(s, 40.0)
	_events(s[1])
	s[0].wildlife.mauled.emit(wolf, s[2].who, 7.0)
	_check(_of(_events(s[1]), Protocol.HURT).is_empty() and _of(_events(s[2]), Protocol.HURT).size() == 1, "one hurt far off in the dark is not told of")
	_close(s)


## What is told of one who comes out of the dark and goes back into it.
func _test_told() -> void:
	var s := _two()
	var first := _events(s[1])
	var text := var_to_str(first.filter(func(e: Array) -> bool: return e[0] != Protocol.ROSTER))
	_check(not text.contains(STRANGER) and _of(first, Protocol.PERSON).is_empty() and _of(first, Protocol.PEOPLE).is_empty(),
		"one not seen in the dark is not told of at all")
	_check(var_to_str(first).contains(STRANGER), "but in the list of who plays")
	s[0].fights.shield(2)
	_put(s, 9.0)
	var near := _events(s[1])
	var who: Array = _of(near, Protocol.PERSON)
	var how: Array = _of(near, Protocol.PEOPLE)
	_check(who.size() == 1 and who[0].size() == 1 and who[0][0][0] >= PlayerLink.ALIAS and who[0][0][1] == "" and who[0][0][8] == 0
		and how.size() == 1 and how[0][0][0] == who[0][0][0], "within ten cells a shape: no name, a number made up: %s" % [who])
	_check(not var_to_str(near).contains(STRANGER), "its name is nowhere")
	_check(how[0][0][5] & Protocol.SAFE == 0, "nor is it told that nobody may hit them now, just back to life")
	var alias: int = who[0][0][0]
	_put(s, 11.5)
	_check(_of(_events(s[1]), Protocol.PERSON_GONE).is_empty(), "a step back over the edge does not hide them")
	_put(s, 13.0)
	_check(_of(_events(s[1]), Protocol.PERSON_GONE) == [[alias]], "farther off they are gone, by the number told")
	_put(s, 9.0)
	var again := _people(s[1])
	_check(again.size() == 1 and again[0][0] >= PlayerLink.ALIAS and again[0][0] != alias, "back, they are somebody new")
	alias = again[0][0]
	_put(s, 3.0)
	var named := _events(s[1])
	who = _of(named, Protocol.PERSON)
	how = _of(named, Protocol.PEOPLE)
	_check(who.size() == 1 and who[0][0][0] == 2 and who[0][0][1] == STRANGER and who[0][0][8] == alias and how[0][0][0] == 2,
		"close by the shape has a name, and is told to be that shape: %s" % [who])
	_check(how[0][0][5] & Protocol.SAFE != 0, "and to be one nobody may hit")
	_put(s, 8.0)
	who = _of(_events(s[1]), Protocol.PERSON)
	_check(who.size() == 1 and who[0][0][0] == 2 and who[0][0][1] == "" and who[0][0][8] == 0, "stepping away they lose the name, not who they are: %s" % [who])
	_put(s, 20.0)
	_check(_of(_events(s[1]), Protocol.PERSON_GONE) == [[2]], "and are gone")
	# Whoever is told of is one the player may see: nothing else says where the hidden one is.
	s[0].placed.put("core:campfire", Vector3i(32, 1, 10), {"fuel": 1.0e9})
	s[0].sight._looks.clear()
	who = _of(_events(s[1]), Protocol.PERSON)
	_check(who.size() == 1 and who[0][0][0] == 2 and who[0][0][1] == STRANGER, "by a fire they are known from afar")
	_close(s)


## The game puts the shape and the one it turns out to be together: one figure, known by name (Mirror).
func _test_known() -> void:
	var m := Mirror.new(null)
	var alias := PlayerLink.ALIAS + 1
	var move := [alias, Vector3.ONE, Vector2i(0, 1), ["", ""], 0, Protocol.ON_GROUND, "", 0.0, 5, Vector3.INF, Vector3.INF, "", "", "", 1, 0, 0]
	m.take_persons([[alias, "", {}, false, {}, {}, "", 0.0, 0]])
	var shape: Array = m.take_moves([move])
	_check(shape.size() == 1 and shape[0][0] == alias and shape[0][1] == "", "a shape comes as one with no name")
	var known: Array = m.take_persons([[2, STRANGER, {}, false, {}, {}, "", 0.0, alias]])
	_check(known.size() == 1 and known[0][0] == 2 and known[0][1] == STRANGER and known[0][2] == Vector3.ONE,
		"known, they stand where the shape stood: %s" % [known])
	move[0] = 2
	_check(m.take_moves([move]).size() == 1, "and go on from there")


## A work over long ago is not done again on coming into sight; one just begun is, and those after.
func _test_works() -> void:
	var s := _two()
	var b = s[2].who
	b.work = ["chop", 0.5, 7, Vector3(3.0, 1.0, 3.0)]
	b.work_since = Time.get_ticks_msec() / 1000.0 - 60.0
	_put(s, 9.0)
	var old: Array = _of(_events(s[1]), Protocol.PEOPLE)[0][0]
	_check(old[6] == "" and old[9] == Vector3.INF, "a work of a minute ago is not told: %s" % [old])
	b.work = ["chop", 0.5, 8, Vector3(3.0, 1.0, 3.0)]
	var next: Array = _of(_events(s[1]), Protocol.PEOPLE)[0][0]
	_check(next[6] == "chop" and next[8] == old[8] + 1, "the next one is: %s" % [next])
	_check(old[8] != 7, "the count tells nothing of them")
	_put(s, 20.0)
	_events(s[1])
	b.work_since = Time.get_ticks_msec() / 1000.0
	_put(s, 9.0)
	var fresh: Array = _of(_events(s[1]), Protocol.PEOPLE)[0][0]
	_check(fresh[6] == "chop", "one just begun is seen on coming into sight: %s" % [fresh])
	_close(s)


## Music from the dark: heard, by nobody known, from about there.
func _test_music() -> void:
	var s := _two()
	_events(s[1])
	_put(s, 14.0)
	var now := Time.get_ticks_msec() / 1000.0
	s[0].music.playing[2] = {"item": "tools:flute", "melody": {"tracks": {"main": []}, "beat": 0.2, "steps": 8}, "part": "main",
		"since": now, "lead": 0, "until": now + 100.0}
	var heard := _events(s[1])
	var music: Array = _of(heard, Protocol.MUSIC)
	var place: Array = _of(heard, Protocol.MUSIC_AT)
	_check(_of(heard, Protocol.PERSON).is_empty() and music.size() == 1 and music[0][0] >= PlayerLink.ALIAS, "music from the dark is nobody's: %s" % [music])
	_check(place.size() == 1 and place[0][0] == music[0][0] and place[0][1].distance_to(s[2].who.position) <= PlayerLink.HEARD_STEP
		and place[0][1] == place[0][1].snapped(Vector3.ONE * PlayerLink.HEARD_STEP), "it comes from about there: %s" % [place])
	s[2].who.teleport(s[2].who.position + Vector3(0.05, 0.0, 0.0))
	_check(_of(_events(s[1]), Protocol.MUSIC_AT).is_empty(), "a step is not heard")
	var alias: int = music[0][0]
	_put(s, 8.0)
	var seen := _events(s[1])
	_check(_of(seen, Protocol.PERSON)[0][0][0] == alias and _of(seen, Protocol.MUSIC).is_empty(), "the shape that plays is told as the one heard")
	_check(s[1].player_told(alias) == s[2].who and s[1].player_told(2) == null, "and is asked to play along by that number alone")
	_put(s, 3.0)
	var known := _events(s[1])
	_check(_of(known, Protocol.PERSON)[0][0][8] == alias and _of(known, Protocol.MUSIC).is_empty(), "known, they play on")
	_put(s, 14.0)
	var gone := _events(s[1])
	_check(_of(gone, Protocol.PERSON_GONE) == [[2]] and _of(gone, Protocol.MUSIC_AT).size() == 1 and _of(gone, Protocol.MUSIC_AT)[0][0] == 2,
		"back in the dark they are heard as the one they are known to be")
	s[0].music.playing.erase(2)
	_check(_of(_events(s[1]), Protocol.MUSIC_STOP) == [[2]], "it stops by the number told")
	_events(s[1])
	s[0].music.noted.emit(2, "tools:flute", 3, true)
	var struck := _events(s[1])
	var note: Array = _of(struck, Protocol.MUSIC_NOTE)
	_check(note.size() == 1 and note[0][0] >= PlayerLink.ALIAS and _of(struck, Protocol.MUSIC_AT)[0][0] == note[0][0],
		"a live note from the dark is nobody's too, and has a place: %s" % [struck])
	s[0].music.noted.emit(2, "tools:flute", 3, false)
	var let_go := _events(s[1])
	_check(_of(let_go, Protocol.MUSIC_NOTE)[0][0] == note[0][0] and _of(let_go, Protocol.MUSIC_AT).is_empty(), "its key is let go by the same number")
	s[1]._noted[2] -= PlayerLink.NOTE_LASTS + 1.0
	_events(s[1])
	s[0].music.noted.emit(2, "tools:flute", 5, true)
	struck = _events(s[1])
	_check(_of(struck, Protocol.MUSIC_NOTE)[0][0] > note[0][0] and _of(struck, Protocol.MUSIC_AT).size() == 1,
		"long after they are somebody new, their place told again")
	_close(s)


## Nobody in the dark is found by asking them for a trade or a duel, or to a team they join only from near: the word is
## that of one far off.
func _test_asked() -> void:
	var s := _two()
	var words := []
	s[1].who.said.connect(func(t: String) -> void: words.append(t))
	_put(s, 8.0)
	_events(s[1])
	for kind: String in [Protocol.TRADE_ASK, Protocol.DUEL_ASK, Protocol.CARRY_ASK]:
		s[1].requests.last_seq = -1
		s[1].handle_msg([kind, 1, [2]])
	_check(s[0].trades.asks.is_empty() and s[0].duels.asks.is_empty() and s[0].carries.asks.is_empty() and words.size() == 3, "a shape is not asked by a name found elsewhere: %s" % [words])
	_put(s, 3.0)
	_events(s[1])
	s[1].requests.last_seq = -1
	s[1].handle_msg([Protocol.TRADE_ASK, 1, [2]])
	_check(s[0].trades.asks.has(2), "one known by name is")
	# One who takes invitations only from those near is near only to those who know they are there.
	s[0].teams.set_near_only(2, true)
	var known: Array = s[1].roster_now()
	for cells: float in [30.0, 8.0]:
		_put(s, cells)
		_events(s[1])
	var shape: Array = s[1].roster_now()
	_check(known[0][3] and not shape[0][3], "the list of everyone does not say that a shape is they: %s, %s" % [known, shape])
	words.clear()
	s[1].requests.last_seq = -1
	s[1].handle_msg([Protocol.TEAM_INVITE, 1, [2]])
	_check(s[0].teams.invites.is_empty() and words.size() == 1, "nor does an invitation to a team: %s" % [words])
	_close(s)


## A work near to join is told of by the number its worker is seen under, and not at all where they are not seen.
func _test_crew() -> void:
	var s := _two()
	var near := func(cells: float) -> Array:
		_put(s, cells)
		s[0].crews.worked(s[2].who, s[0].crews.KINDS[0], s[1].who.position, 5.0, s[1].requests._now(), s[0].players)
		var told := _of(_events(s[1]), Protocol.CREW)
		return told[-1][0].map(func(w: Array) -> int: return w[0]) if not told.is_empty() else []
	_check(near.call(30.0).is_empty(), "a work by the player whose worker is far off in the dark is not told of")
	var shape: Array = near.call(8.0)
	_check(shape.size() == 1 and shape[0] >= PlayerLink.ALIAS, "a shape's work is nobody's: %s" % [shape])
	_check(near.call(3.0) == [2], "one's known by name is theirs")
	_close(s)


## A tame animal that goes after a stranger is told of only to one who knows who they are: in the dark it would show them,
## and whose it is, their name. One left at home, or far from its owner, hides nobody.
func _test_beasts() -> void:
	var s := _two()
	s[1].send_world = true
	var life = s[0].wildlife
	var hen = life._add("animals:hen", Vector3(20.5, 1.0, 10.5) * CELL, 0)
	hen.owner = 2
	hen.owner_name = STRANGER
	hen.stay = Vector3.INF
	# Who is seen is told in one flush, what goes with them in the next.
	var told := func(cells: float, steps := true) -> Array:
		_put(s, cells)
		if steps:
			hen.pos = s[2].who.position + Vector3(CELL, 0.0, 0.0)
		var out := []
		for i in 3:
			life.moved.clear()
			if steps:
				hen.away = 0.0
				life.moved.append(hen)
			s[1]._tames_sent = -1.0
			life.stepped.emit(hen, hen.pos, Vector2.RIGHT, false, 1.0)
			out.append_array(_events(s[1]).filter(func(e: Array) -> bool:
				return e[0] in [Protocol.ANIMAL, Protocol.ANIMAL_GONE, Protocol.SNAP, Protocol.TAME, Protocol.STEP]))
		return out
	_check(told.call(30.0).is_empty(), "the hen that goes after one hidden in the dark is not told of")
	_check(told.call(8.0).is_empty(), "nor the one that goes after a shape")
	var known: Array = told.call(3.0)
	_check(_of(known, Protocol.ANIMAL).size() == 1 and _of(known, Protocol.TAME).size() == 1 and _of(known, Protocol.TAME)[0].slice(0, 4) == [hen.id, 2, STRANGER, false],
		"known by name, they are told of with it: %s" % [known])
	var kept: Array = told.call(8.0)
	_check(not _of(kept, Protocol.SNAP).is_empty(), "and stay so while seen: %s" % [kept])
	var lost: Array = told.call(20.0, false)
	_check(_of(lost, Protocol.ANIMAL_GONE) == [[hen.id]] and not var_to_str(lost).contains(STRANGER), "gone into the dark, it is gone with them: %s" % [lost])
	hen.stay = hen.pos
	var left: Array = told.call(30.0, false)
	_check(_of(left, Protocol.ANIMAL).size() == 1 and _of(left, Protocol.TAME).size() == 1, "one told to stay is told of, whoever's it is: %s" % [left])
	hen.stay = Vector3.INF
	hen.pos = s[1].who.position + Vector3(2.0 * CELL, 0.0, 0.0)
	_check(_of(told.call(40.0, false), Protocol.ANIMAL_GONE).is_empty(), "nor does one far from its owner tell where they are")
	s[0].clock.time_of_day = 0.5
	_check(not _of(told.call(12.0), Protocol.SNAP).is_empty(), "by day all are told of")
	_close(s)


## By day nothing changed: all within the zone are told of by their own numbers.
func _test_day() -> void:
	var s := _two()
	s[0].clock.time_of_day = 0.5
	_put(s, 60.0)
	var who := _people(s[1])
	_check(who.size() == 1 and who[0][0] == 2 and who[0][1] == STRANGER and who[0][8] == 0, "by day a stranger is told of as far as the zone goes: %s" % [who])
	_close(s)
