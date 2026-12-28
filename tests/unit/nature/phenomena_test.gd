extends "res://tests/unit/test_case.gd"
## The rare phenomena (decision 239, backlog 2х item 5): the records a mod adds (Phenomena), the calendar the server
## keeps of them (Calendar), the plants they bring (Grass._bloom) and what a character knows of them (Knowledge, Notice).

const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Calendar := preload("res://src/shared/game/nature/calendar.gd")
const Eclipses := preload("res://src/shared/game/nature/eclipses.gd")
const Notice := preload("res://src/shared/game/player/notice.gd")
const Places := preload("res://src/shared/game/player/places.gd")
const Cheats := preload("res://src/server/cheats.gd")
const Hives := preload("res://src/shared/game/beasts/hives.gd")

const BLOOMS := ["biomes:tulip_bloom", "biomes:poppy_bloom", "biomes:feather_bloom"]


func run() -> void:
	_test_blooms()
	_test_plan()
	_test_rarer()
	_test_wave()
	_test_calendar()
	_test_take()
	_test_plants()
	_test_hive()
	_test_place_by_place()
	_test_lands()
	_test_notice()
	_test_brought()


## A clock of the world of `seed_value` in `year` (Clock.springs), at the share `part` of season `season`.
static func _clock_at(seed_value: int, year: int, season: int, part: float) -> Clock:
	var c := Clock.new()
	c.gen = WorldGen.new(seed_value)
	c.springs = year
	c.season = season
	c.season_clock = part * c.season_days
	c.look_at_calendar()
	return c


## A flat world 48 cells wide of grass on stone, all of it biome `biome`.
static func _steppe(biome := "biomes:steppe") -> WorldData:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
			w.chunk_at(x, z).biome[WorldData.col_of(x, z)] = Biomes.index(biome)
	return w


## The three blooms of the steppe are loaded in their order, one group that takes turns, and nothing is wrong with them.
func _test_blooms() -> void:
	_check(Phenomena.check().is_empty(), "nothing is wrong with the mods' phenomena: %s" % [Phenomena.check()])
	var group: Array = []
	for g: Array in Phenomena.GROUPS:
		if g[0].get("group", "") == "biomes:steppe_bloom" or g[0].get("group", "") == "steppe_bloom":
			group = g.map(func(r: Dictionary) -> String: return r.id)
	_check(group == BLOOMS, "the steppe's blooms take turns in their order: %s" % [group])
	_check(Phenomena.LANDS.has(Biomes.index("biomes:steppe")), "the steppe is a land of a phenomenon")
	for id: String in BLOOMS:
		_check(Phenomena.ALL[Phenomena.index(id)].id == id, "%s is found by its place" % id)
		for d: Dictionary in Phenomena.get_record(id).drifts:
			_check(Plants.custom(d.plant).get("phenomenon", false), "%s brings %s, a plant of phenomena only" % [id, d.plant])
	_check(Phenomena.index("biomes:nothing") == -1 and Phenomena.get_record("biomes:nothing").is_empty(), "an unknown one is none")


## Once a year, another bloom each year of three, within its days of the year, the same whenever it is asked; another
## world begins from another one.
func _test_plan() -> void:
	var firsts := {}
	var starts := {}
	for seed_value in [1, 2, 3, 77, 1234, 99999]:
		var came := []
		for year in 12:
			var found := []
			for season in 4:
				var plan := Phenomena.plan(seed_value, year, season)
				_check(plan == Phenomena.plan(seed_value, year, season), "the plan is the same asked twice")
				for p: Array in plan.filter(func(q: Array) -> bool: return q[0] in BLOOMS):
					found.append(p[0])
					var r := Phenomena.get_record(p[0])
					_check(Phenomena.SEASONS[season] == r.season and p[1] >= r.from - 0.0001 and p[1] <= r.to + 0.0001,
						"%s begins within its days: %.3f of season %d" % [p[0], p[1], season])
					_check(is_equal_approx(p[2] - p[1], 5.0 / 14.0) and p[2] <= 1.0001, "it lasts five days of a season of fourteen")
					starts[snappedf(p[1], 0.01)] = true
			_check(found.size() == 1, "one bloom a year: %s in year %d of world %d" % [found, year, seed_value])
			came.append(found[0] if not found.is_empty() else "")
		firsts[came[0]] = true
		for year in 10:
			_check(came[year] != came[year + 1] and came[year] != came[year + 2] and came[year + 1] != came[year + 2],
				"three years running have three different blooms")
	_check(firsts.size() >= 2, "worlds begin from different blooms: %s" % [firsts.keys()])
	_check(starts.size() >= 10, "the day it begins is another one each year: %d of them" % starts.size())


## What the base must hold for the rarer ones to come (salmon, flocks, a meteorite): one alone (no group) that comes one
## year in `every`, or only by chance, in a world of its own turn; two of one season side by side.
func _test_rarer() -> void:
	var rare := {"id": "test:rare", "season": "autumn", "from": 0.2, "to": 0.6, "days": 1.0, "every": 4}
	var years := []
	for year in 40:
		if not Phenomena.turn_of([rare], 5, year).is_empty():
			years.append(year)
	_check(years.size() == 10 and years[1] - years[0] == 4 and years[9] - years[0] == 36, "every fourth year: %s" % [years])
	var kept := Phenomena.GROUPS
	var maybe := {"id": "test:maybe", "season": "autumn", "from": 0.0, "to": 0.5, "days": 2.0, "chance": 0.5}
	var always := {"id": "test:always", "season": "autumn", "from": 0.0, "to": 0.0, "days": 14.0}
	Phenomena.GROUPS = [[maybe], [always]]
	var some := 0
	var whole := true
	for year in 200:
		var ids := Phenomena.plan(9, year, 2).map(func(p: Array) -> String: return p[0])
		some += ids.count("test:maybe")
		whole = whole and ids.has("test:always")
	Phenomena.GROUPS = kept
	_check(some > 70 and some < 130, "a chance of a half comes about every other year: %d of 200" % some)
	_check(whole and Phenomena.length(always) == 1.0, "one of a whole season comes every year beside it")


## It comes over its first day, stands, and goes over its last.
func _test_wave() -> void:
	var r := Phenomena.get_record(BLOOMS[0])
	var day := 1.0 / Phenomena.SEASON_DAYS
	var at := func(days: float) -> float: return Phenomena.wave(r, 0.4, 0.4 + days * day)
	_check(at.call(-0.5) == 0.0 and at.call(0.0) == 0.0 and at.call(5.01) == 0.0 and at.call(7.0) == 0.0, "nothing before and after it")
	_check(absf(at.call(0.5) - 0.5) < 0.001 and absf(at.call(4.75) - 0.25) < 0.001, "half come in half a day, three quarters gone near its end")
	_check(at.call(1.0) > 0.999 and at.call(2.5) == 1.0 and at.call(4.0) > 0.999, "three days of full bloom")
	var sudden := {"days": 2.0, "rise": 0.0, "fall": 0.0}
	_check(Phenomena.wave(sudden, 0.5, 0.5) == 1.0 and Phenomena.wave(sudden, 0.5, 0.5 + 1.99 * day) == 1.0 and Phenomena.wave(sudden, 0.5, 0.499) == 0.0,
		"one with no `rise` and `fall` is whole at once, from the moment it comes")


## The clock's calendar: begins and ends each by the time, tells of it once, holds the one pinned, and a year that has
## passed brings the next one.
func _test_calendar() -> void:
	var seed_value := 21
	var year := 3
	var id := ""
	var season := -1
	var from := 0.0
	for s in 4:
		for p: Array in Phenomena.plan(seed_value, year, s):
			if p[0] in BLOOMS:
				id = p[0]
				season = s
				from = p[1]
	var c := _clock_at(seed_value, year, season, from - 0.01)
	var told := [0]
	c.calendar.changed.connect(func() -> void: told[0] += 1)
	_check(c.calendar.running.is_empty() and c.calendar.bloom(c) == 0.0 and c.calendar.planted().is_empty(), "nothing runs the day before")
	c.season_clock = (from + 0.5 / 14.0) * c.season_days
	c.look_at_calendar()
	c.look_at_calendar()
	_check(c.calendar.runs(id) and told[0] == 1 and absf(c.calendar.bloom(c) - 0.5) < 0.01, "it runs, told once, half up after half a day")
	_check(c.calendar.planted() == PackedInt32Array([Phenomena.index(id)]) and not c.calendar.going(id, c), "its plants are named by its place")
	c.season_clock = (from + 4.5 / 14.0) * c.season_days
	c.look_at_calendar()
	_check(c.calendar.going(id, c) and told[0] == 1 and absf(c.calendar.wave(id, c) - 0.5) < 0.01, "on its last day it is going")
	c.season_clock = (from + 5.1 / 14.0) * c.season_days
	c.look_at_calendar()
	_check(c.calendar.running.is_empty() and told[0] == 2 and c.calendar.wave(id, c) == 0.0, "after five days it is over, told once more")
	# A world with seasons twice as long has it twice as long.
	var slow := _clock_at(seed_value, year, season, from + 0.5 / 14.0)
	slow.season_days = 28.0
	slow.season_clock = (from + 0.5 / 14.0) * 28.0
	slow.look_at_calendar()
	_check(slow.calendar.runs(id) and absf(slow.calendar.bloom(slow) - 0.5) < 0.01, "a phenomenon stretches with the world's season")
	# The playtest page's pick, over the time of the year; another mod's id is none.
	var session := {"clock": c, "rules": Rules.new(), "eclipses": Eclipses.new()}
	Cheats.apply(session, null, {"phenomenon": BLOOMS[2]})
	c.look_at_calendar()
	_check(c.calendar.runs(BLOOMS[2]) and c.calendar.bloom(c) == 1.0 and not c.calendar.going(BLOOMS[2], c), "the playtest page holds one in full bloom")
	Cheats.apply(session, null, {"phenomenon": "biomes:nothing"})
	c.look_at_calendar()
	_check(c.calendar.runs(BLOOMS[2]), "an unknown one asked for changes nothing")
	Cheats.apply(session, null, {"phenomenon": ""})
	c.look_at_calendar()
	_check(c.calendar.running.is_empty(), "let go, nothing runs")


## The client's copy takes only a list of [id, share] pairs, leaves out what its mods do not have, and tells of a change.
func _test_take() -> void:
	var c := Calendar.new()
	var told := [0]
	c.changed.connect(func() -> void: told[0] += 1)
	_check(c.take([[BLOOMS[0], 0.4], ["other:thing", 0.1]]) and c.running == [[BLOOMS[0], 0.4]] and told[0] == 1, "takes what it knows")
	_check(c.take([[BLOOMS[0], 0.4]]) and told[0] == 1, "the same again is no change")
	var many := []
	for i in Calendar.MOST + 1:
		many.append([BLOOMS[0], 0.4])
	for junk: Array in [[1], ["a"], [[BLOOMS[0]]], [[BLOOMS[0], "0.4"]], [[BLOOMS[0], NAN]], [[3, 0.4]], [[BLOOMS[0], 0.4, 1]], many]:
		_check(not c.take(junk) and c.running == [[BLOOMS[0], 0.4]], "junk changes nothing: %s" % [str(junk).left(60)])
	_check(c.take([]) and c.running.is_empty() and told[0] == 2, "none run any more")
	# One that has a place in the world is told with the middle of its circle.
	var stone := "biomes:meteorite"
	_check(c.take([[stone, 0.4, -700, 1200]]) and c.runs(stone) and c.running == [[stone, 0.4, -700, 1200]], "one with a place is taken with it")
	for junk: Array in [[[stone, 0.4, 1.5, 2]], [[stone, 0.4, "1", 2]], [[stone, 0.4, 1, 1 << 40]], [[stone, INF, 1, 2]], [[stone, 0.4, 1, 2, 3]], [[stone, 0.4, null, 2]]]:
		_check(not c.take(junk) and c.running == [[stone, 0.4, -700, 1200]], "a place that is none changes nothing: %s" % [str(junk).left(60)])


## The plants of a phenomenon: they stand in its biome's open grass only while it runs, and no other plant moves for
## them; the client's mesher, which reads the land round once, rolls the same.
func _test_plants() -> void:
	var w := _steppe()
	var wood := _steppe("biomes:forest")
	var plain := {}
	for z in 48:
		for x in 48:
			plain[Vector2i(x, z)] = Grass.plants_on(w, x, 1, z)
	for id: String in BLOOMS:
		var own := {}
		for d: Dictionary in Phenomena.get_record(id).drifts:
			own[d.plant] = true
			own[d.mixed] = true
		w.phenomena = PackedInt32Array([Phenomena.index(id)])
		wood.phenomena = w.phenomena
		var in_flower := 0
		var moved := 0
		var strange := 0
		var seen := {}
		var in_wood := 0
		for z in 48:
			for x in 48:
				var now := Grass.plants_on(w, x, 1, z)
				var rest := now.filter(func(p) -> bool: return not Plants.BY_ID[str(p)].get("phenomenon", false))
				moved += int(rest != plain[Vector2i(x, z)])
				if rest.size() < now.size():
					in_flower += 1
				for p in now:
					if Plants.BY_ID[str(p)].get("phenomenon", false):
						seen[str(p)] = true
						strange += int(not own.has(str(p)))
				in_wood += int(Grass.plants_on(wood, x, 1, z).any(func(p) -> bool: return Plants.BY_ID[str(p)].get("phenomenon", false)))
		_check(moved == 0, "%s moves no plant that stood there before it: %d cells" % [id, moved])
		_check(strange == 0 and seen.size() >= 2, "only its own flowers come up, of several kinds: %s" % [seen.keys()])
		_check(in_flower > 48 * 48 * 0.25 and in_flower < 48 * 48 * 0.95, "the steppe is thick with flowers: %d of %d cells" % [in_flower, 48 * 48])
		_check(in_wood == 0, "none grow in another biome")
	# Two at once (a mod's own, beside the steppe's): both grow.
	w.phenomena = PackedInt32Array([0, 1])
	var kinds := {}
	for z in 48:
		for x in 48:
			for p in Grass.plants_on(w, x, 1, z):
				kinds[str(p)] = true
	_check(kinds.has("biomes:tulip_red") and kinds.has("biomes:poppy"), "two phenomena at once bring the flowers of both")
	w.phenomena = PackedInt32Array([Phenomena.ALL.size() + 3])
	_check(Grass.plants_on(w, 5, 1, 5) == plain[Vector2i(5, 5)], "a phenomenon the mods no longer have brings nothing")
	w.phenomena = PackedInt32Array()
	_check(Grass.plants_on(w, 7, 1, 9) == plain[Vector2i(7, 9)], "after it the steppe is as it was")


## A hive by a steppe in bloom has more flowers round it than any other time of the year, so it fills quicker (Hives).
func _test_hive() -> void:
	var w := _steppe()
	var hives := Hives.new()
	hives.world = w
	hives.placed = _placed(w)
	hives.clock = Clock.new()
	var e: Dictionary = hives.placed.put("plants:log_hive", Vector3i(24, 2, 24))
	var plain: float = hives.measure(e)
	for id: String in BLOOMS:
		w.phenomena = PackedInt32Array([Phenomena.index(id)])
		var now: float = hives.measure(e)
		_check(now > plain * 1.5 and now > 0.6, "%s feeds the bees near it: a bloom of %.2f, %.2f without it" % [id, now, plain])


## They come up and go place by place (Clock.bloom_size), and only one that has come up can be picked: the same on the
## server and in grass.gdshader (shader_pairs_test holds the two bloom_place together).
func _test_place_by_place() -> void:
	var w := _steppe()
	var c := Clock.new()
	c.calendar.pin = BLOOMS[0]
	c.look_at_calendar()
	w.phenomena = c.calendar.planted()
	var actions := WorldActions.new(w, c, Rules.new())
	var counts := []
	for part: float in [0.0, 0.25, 0.5, 1.0]:
		# The wave by hand: a phenomenon that began so long ago.
		var r := Phenomena.get_record(BLOOMS[0])
		c.season = Phenomena.SEASONS.find(r.season)
		c.season_clock = (0.4 + part / 14.0) * c.season_days
		c.calendar.running = [[BLOOMS[0], 0.4]]
		var n := 0
		for z in 48:
			for x in 48:
				n += int(actions.in_season(Grass.plants_on(w, x, 1, z), Vector3i(x, 1, z)).any(
					func(p) -> bool: return Plants.BY_ID[str(p)].get("phenomenon", false)))
		counts.append(n)
	_check(counts[0] == 0 and counts[1] > 0 and counts[1] < counts[2] and counts[2] < counts[3], "the flowers to pick grow in number as it comes: %s" % [counts])
	# Each place has a turn of its own, spread evenly and not in rows.
	var early := 0
	var out := 0
	var fullest := 0
	for z in range(-40, 40):
		var row := 0
		for x in range(-40, 40):
			var at := Clock.bloom_place(x, z)
			out += int(at < 0.0 or at > 1.0)
			row += int(at < 0.25)
		early += row
		fullest = maxi(fullest, row)
	_check(out == 0 and early > 1400 and early < 1800, "a quarter of the places come in the first quarter: %d of 6400" % early)
	_check(fullest < 40, "no row of them comes all at once: %d of 80 in the fullest" % fullest)
	_check(Clock.bloom_size(0.0, 3, 4) == 0.0 and Clock.bloom_size(1.0, 3, 4) == 1.0, "none at first, all at its height")


## The lands of a phenomenon's biomes a character has been in: noted once each, kept by a save, read out of an old one
## that has none, and forgotten with the world by a move.
func _test_lands() -> void:
	var k := Knowledge.new()
	var heard := []
	k.noted.connect(func(kind: String, id: String, fact: String) -> void: heard.append([kind, id, fact]))
	_check(k.find_land("biomes:steppe", Vector2i(100, -50)) and heard == [["lands", "biomes:steppe", "100,-50"]], "a steppe come to is noted")
	_check(not k.find_land("biomes:steppe", Vector2i(110, -40)), "the same steppe again is not")
	_check(k.find_land("biomes:steppe", Vector2i(100 + Places.LAND_SAME * 2, -50)), "another steppe far off is")
	_check(not k.find_land("biomes:forest", Vector2i.ZERO) and k.lands.size() == 2, "a land no phenomenon comes to is not kept")
	_check(k.lands_of(Phenomena.get_record(BLOOMS[1])).size() == 2 and k.lands_of({"biomes": ["biomes:desert"]}).is_empty(), "the lands of a phenomenon")
	k.note("events", BLOOMS[1], "seen")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(k.to_dict()))
	var back := Knowledge.new()
	back.from_dict(saved)
	_check(back.lands == k.lands and back.events.has(BLOOMS[1]), "lands and the phenomena met are kept by a save")
	saved.erase("lands")
	saved.events = ["start", "biomes:gone_bloom", 7]
	back.from_dict(saved)
	_check(back.lands.is_empty() and not back.events.has("biomes:gone_bloom"), "an old save has none, and an unknown phenomenon is left out")
	back.from_dict({"lands": [["biomes:steppe", 1, 2], ["biomes:forest", 1, 2], ["biomes:steppe", "a", 2], 5, ["biomes:steppe", 1]]})
	_check(back.lands == [["biomes:steppe", 1, 2]], "junk among the lands is left out: %s" % [back.lands])


## A phenomenon is met in its land under the open sky once it has come far enough, noted once; its article opens then.
func _test_notice() -> void:
	var w := _steppe()
	var c := Clock.new()
	var id: String = BLOOMS[0]
	c.season = Phenomena.SEASONS.find(Phenomena.get_record(id).season)
	c.calendar.running = [[id, 0.4]]
	c.season_clock = (0.4 + 0.2 / 14.0) * c.season_days
	var knows := Knowledge.new()
	var who := {"position": Vector3(20.5, 2.0, 20.5) * WorldData.CELL}
	Notice._phenomena(who, knows, w, c)
	_check(not knows.events.has(id), "hardly begun, it is not noticed yet")
	var article := {}
	for r: Dictionary in Content.records("guide"):
		if id in r.get("phenomena", []):
			article = r
	_check(not article.is_empty() and not knows.reads(article), "the article on it is shut before")
	c.season_clock = (0.4 + 2.0 / 14.0) * c.season_days
	# A cave under the steppe: ground the generator left over the head.
	for y in [5, 6]:
		w.set_cell(20, y, 20, Mat.STONE)
		w.chunk_at(20, 20).wild[WorldData.col_of(20, 20)] |= 1 << y
	Notice._phenomena(who, knows, w, c)
	_check(not knows.events.has(id), "nor in a cave under it")
	who.position = Vector3(40.5, 2.0, 40.5) * WorldData.CELL
	Notice._phenomena(who, knows, _steppe("biomes:forest"), c)
	_check(not knows.events.has(id), "nor in another land")
	Notice._phenomena(who, knows, w, c)
	_check(knows.events.has(id) and knows.reads(article), "in the steppe in bloom it is met, and its article opens")
	var other := Knowledge.new()
	other.note("events", BLOOMS[2], "seen")
	_check(other.reads(article), "any of the three blooms opens it")


## The creatures a phenomenon brings (Phenomena.kinds_of: its `runs`, its `flocks`): each knows by which it comes, and is
## about only while one of them runs. What cannot fly, or has no picture in the air, is no flock.
func _test_brought() -> void:
	var south := Phenomena.get_record("animals:flight_south")
	_check(Phenomena.kinds_of(south) == ["animals:goose", "animals:crane", "animals:swan"] and Phenomena.kinds_of(Phenomena.get_record(BLOOMS[0])).is_empty(),
		"a flight brings its birds, a bloom no one: %s" % [Phenomena.kinds_of(south)])
	_check(Phenomena.BROUGHT["animals:goose"].size() == 2 and not Phenomena.BROUGHT.has("animals:wolf"), "the geese come by two phenomena, in spring and in autumn")
	var c := Clock.new()
	_check(Phenomena.bringing("animals:goose", c).is_empty() and not Phenomena.on_run("animals:goose", c), "none while nothing runs")
	c.calendar.running = [["animals:flight_north", 0.4]]
	_check(Phenomena.bringing("animals:goose", c) == ["animals:flight_north"] and Phenomena.on_run("animals:goose", c), "in spring the flight to the north")
	_check(Phenomena.bringing("animals:wolf", c).is_empty() and Phenomena.bringing("animals:spawning_pink", c).is_empty() and Phenomena.bringing("animals:goose", null).is_empty(),
		"no one else by it, and none without a clock")
	_check(Phenomena.check().is_empty(), "the records are sound: %s" % [Phenomena.check()])
	var kept := Phenomena.ALL
	var wrong := south.duplicate(true)
	wrong.flocks = ["animals:wolf"]
	wrong.flocks_a_day = [3, 1]
	Phenomena.ALL = [wrong]
	var said := Phenomena.check()
	Phenomena.ALL = kept
	_check(said.size() == 2 and "does not fly" in said[0] and "3 to 1 flocks" in said[1], "a flock of wolves and 3 to 1 a day are told of: %s" % [said])
