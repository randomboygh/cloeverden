extends "res://tests/unit/test_case.gd"
## A stone from the sky (Meteorites, Meteor; decision 239, backlog 2х item 8): the hour and the place of it, the crater and the
## wood round it whether somebody saw it come down or not, the hot stone and a bucket of water, what the players are told of it
## and what a save keeps.

const Meteorites := preload("res://src/shared/game/nature/meteorites.gd")
const Meteor := preload("res://src/shared/game/nature/meteor.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")
const MeteorView := preload("res://src/client/view/effects/meteor_view.gd")
const Effects := preload("res://src/client/view/effects/effects.gd")
const ContentWays := preload("res://src/shared/content/content_ways.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")

const ID := "biomes:meteorite"
## The test's land: so many cells a side, the level one stands on, a tree every so many cells.
const SIDE := 160
const TOP := 16
const APART := 11
const TICK := 0.05


## What the client has round the view of it.
class FakeSky:
	var bolide := []
	var blow := Vector2.ZERO
	var wind_now := Vector2.ZERO
	var sky_light := 0.0


class FakeSound:
	var heard := []

	func play(id: String, _at: Vector3, _loud := 1.0, _pitch := 1.0, _bus := "", _most := -1, _from := 0.0) -> Dictionary:
		heard.append(id)
		return {"id": id}

	func duck(_to: float, _seconds: float) -> void:
		pass


class FakeSettings:
	func value(_key: String) -> Variant:
		return false


class FakeChunks:
	var indoor := false
	var looked := {}

	func fell_trees(key: Vector2i) -> bool:
		looked[key] = true
		return false


class FakeEffects extends Effects:
	var blown := []

	func blown_from(at: Vector3) -> void:
		blown.append(at)


class FakeGame:
	var player := {"position": Vector3.ZERO}
	var view := {"perspective": false}
	var sky := FakeSky.new()
	var sound := FakeSound.new()
	var settings := FakeSettings.new()
	var chunks := FakeChunks.new()
	var world


func run() -> void:
	_test_plan()
	_test_seen()
	_test_unseen()
	_test_slope()
	_test_harmless()
	_test_hour()
	_test_refused()
	_test_junk()
	_test_things()
	_test_shown()
	_test_held()
	_test_hot_stone()


## Level ground of the taiga, all of it made, a spruce every APART cells.
func _taiga() -> WorldData:
	var w := WorldData.new(40, Vector2i(SIDE, SIDE))
	var cells: PackedByteArray = w.chunks[Vector2i.ZERO].cells
	for i in TOP * WorldData.CHUNK * WorldData.CHUNK:
		var y := i / (WorldData.CHUNK * WorldData.CHUNK)
		cells[i] = Mat.STONE if y < TOP - 4 else Mat.DIRT if y < TOP - 1 else Mat.GRASS
	for c: WorldData.Chunk in w.chunks.values():
		c.cells = cells.duplicate()
		c.natural.fill(WorldData.WILD)
		c.biome.fill(Biomes.index("biomes:taiga"))
		c.final = true
	w.rebuild_columns()
	var spruce := Trees.index("plants:spruce")
	for z in range(APART / 2, SIDE, APART):
		for x in range(APART / 2, SIDE, APART):
			Growth.place(w, x, TOP, z, spruce, 1.0)
	w.refresh_shapes()
	return w


## The game over world `w` with a player on column `at`: [LocalHost, Connection, Session].
func _game(w: WorldData, at: Vector2i) -> Array:
	var s := Session.new(w, null, Clock.new(), Rules.of({}), _placed(w))
	# The far places are asked of a generator; this land is no generator's.
	s.meteorites.gen = WorldGen.new(7)
	var host := LocalHost.new(s)
	var net = host.join()
	host.trust_client()
	host.player.at = _on(at)
	return [host, net, s]


static func _on(col: Vector2i) -> Vector3:
	return Vector3(col.x + 0.5, TOP, col.y + 0.5) * WorldData.CELL


## A strike as Meteorites writes it, on column `at`.
static func _fall(at: Vector2i) -> Dictionary:
	return {"id": ID, "at": at, "seed": 5, "day": 1.0, "circle": at, "near": false, "cool": 99.0, "told": true, "stone": "meteorite_hot",
		"wood": {}, "dug": false}


## The columns where a tree stands.
static func _standing(w: WorldData) -> Dictionary:
	var out := {}
	for col: Vector2i in w.trees:
		if Growth.standing_look(w, col) >= 0:
			out[col] = true
	return out


## Once a game year, on a night of its own season, each year another one.
func _test_plan() -> void:
	var good := true
	for seed_value in [1, 77, 1234, 99999]:
		var last := -1
		for year in 9:
			var came := []
			for season in 4:
				for p: Array in Phenomena.plan(seed_value, year, season):
					if p[0] == ID:
						came.append([season, p[1], p[2]])
			good = good and came.size() == 1 and came[0][0] != last and came[0][1] >= 0.0 and came[0][2] <= 1.0 and came[0][2] > came[0][1]
			last = came[0][0] if not came.is_empty() else -1
	_check(good, "one comes a year, never twice running in the same season")
	var clock := Clock.new()
	clock.gen = WorldGen.new(77)
	var waited := false
	for season in 4:
		clock.season = season
		for part in 20:
			clock.season_clock = part / 20.0 * clock.season_days
			clock.look_at_calendar()
			waited = waited or clock.calendar.waiting.any(func(p: Array) -> bool: return p[0] == ID)
			_check(not clock.calendar.runs(ID), "that its time has come nobody is told")
	_check(waited, "and it waits for its night")


## One that comes down before a player's eyes: the crater, the stone, the wood in a wave, the land told a chunk at a time, the
## news and the circle, the bucket of water, the save.
func _test_seen() -> void:
	var w := _taiga()
	var game := _game(w, Vector2i(80, 92))
	var host = game[0]
	var s: Session = game[2]
	var m = s.meteorites
	var a = host.player
	var events := []
	game[1].event.connect(func(kind: String, args: Variant) -> void: events.append([kind, args]))
	var before := {}
	for key: Vector2i in w.chunks:
		before[key] = w.chunks[key].cells.duplicate()
	var stood := _standing(w)
	var whole := []
	s.actions.chunk_changed.connect(func(key: Vector2i) -> void: whole.append(key))
	m.look_for(ID, a, true)
	for i in 60:
		if m.falls.is_empty():
			m.step(TICK)
	if not _check_that(m.falls.size() == 1 and m.falls[0].near, "one is on its way to a place before the player"):
		s.close()
		return
	var at: Vector2i = m.falls[0].at
	var off := Vector2(at - Vector2i(80, 92)).length()
	_check(off >= Meteorites.HARMLESS and off < 40.0, "it comes down near by, not on anybody (%.1f cells)" % off)
	_check(s.clock.calendar.running.is_empty(), "nobody is told before it is down")
	var steps := 0
	while steps < 2000 and (m._strikes_in >= 0.0 or m._told_in >= 0.0 or m._meteor.striking() or not m._meteor._told.is_empty()):
		m.step(TICK)
		steps += 1
	host.flush(game[1])
	_check(m.falls[0].dug and steps < 2000, "the strike comes to its end (%d steps)" % steps)
	_check(a.vitals.health >= 100.0, "nobody is hurt by it")
	_crater(w, at, m.falls[0])
	# The wood.
	var stands := _standing(w)
	var wrong := []
	for col: Vector2i in stood:
		var d := Vector2(col - at).length()
		if d < Meteor.DOWN and stands.has(col) or d > Meteor.SPARED and not stands.has(col):
			wrong.append([col, d])
	_check(wrong.is_empty() and stands.size() < stood.size(), "the wood lies as far as %d cells and stands beyond %d: %s" % [Meteor.DOWN, Meteor.SPARED, wrong])
	_check(w.tree_pieces.size() > 5, "trees lie there whole (%d)" % w.tree_pieces.size())
	# What changed is told once a chunk.
	var changed := before.keys().filter(func(key: Vector2i) -> bool: return w.chunks[key].cells != before[key])
	var twice := whole.filter(func(key: Vector2i) -> bool: return whole.count(key) > 2)
	_check(changed.all(func(key: Vector2i) -> bool: return whole.has(key)), "every chunk changed is told: %s of %s" % [whole.size(), changed.size()])
	_check(twice.is_empty() and whole.size() < changed.size() * 2, "and not over and over: %d for %d" % [whole.size(), changed.size()])
	_told_of(s, a, events, at)
	_poured(s)
	_kept(s)
	s.close()


func _check_that(cond: bool, what: String) -> bool:
	_check(cond, what)
	return cond


## The crater of strike `f` on column `at` of the test's land, and the stone in it.
func _crater(w: WorldData, at: Vector2i, f: Dictionary) -> void:
	var floor_y: int = w.surface_y(at.x, at.y - 2)
	_check(TOP - floor_y == roundi(Meteor.DEEP), "it is %d cells deep" % (TOP - floor_y))
	var rim := 0
	var steep := 0
	for i in 32:
		var way := Vector2.from_angle(TAU * i / 32.0)
		var high := 0
		var last := -1
		for d in range(2, int(Meteor.DIGS) + 2):
			var col := at + Vector2i((way * d).round())
			var y: int = w.surface_y(col.x, col.y)
			high = maxi(high, y)
			if last >= 0 and absi(y - last) > 3:
				steep += 1
			last = y
		rim += int(high > TOP)
	_check(rim > 24 and steep == 0, "a wall of earth goes round it, one can walk in and out (%d of 32 sides, %d steep)" % [rim, steep])
	var hot: int = Mat.BY_ROLE.meteorite_hot
	_check(f.cells.size() >= 4 and f.cells.all(func(c: Vector3i) -> bool: return w.get_cell(c.x, c.y, c.z) == hot and w.is_natural(c.x, c.y, c.z)),
		"a hot stone lies in it, the land's own: %s" % [f.cells])


## What the player and the calendar were told of the stone that fell on column `at` in session `s`.
func _told_of(s: Session, a, events: Array, at: Vector2i) -> void:
	var flown := events.filter(func(e: Array) -> bool: return e[0] == Protocol.METEOR)
	_check(flown.size() == 1 and flown[0][1][1] and Vector2i(floori(flown[0][1][0].x / WorldData.CELL), floori(flown[0][1][0].z / WorldData.CELL)) == at,
		"the one who sees it is told the place: %s" % [flown])
	var runs: Array = s.clock.calendar.running
	_check(runs.size() == 1 and runs[0].size() == 4 and runs[0][0] == ID, "the calendar tells everybody of it: %s" % [runs])
	if runs.is_empty():
		return
	var middle := Vector2(runs[0][2], runs[0][3])
	_check(middle.distance_to(Vector2(at)) <= Phenomena.get_record(ID).circle, "it lies in the circle of the maps (%.0f cells from its middle)" % middle.distance_to(Vector2(at)))
	_check(s.clock.calendar.last_fall == s.clock.day, "the day is kept for the plates")
	_check(s.meteorites.met(a) == [ID], "who saw it has met it: %s" % [s.meteorites.met(a)])
	var far := Survivor.new()
	far.at = _on(at + Vector2i(Meteorites.WITNESS, 0))
	_check(not s.meteorites.strikes_by(s.meteorites.falls[0], far), "from far off it is not seen")


## A bucket of water poured over the hot stone from three cells away: cold at once.
func _poured(s: Session) -> void:
	var cells: Array = s.meteorites.falls[0].cells
	var near: Vector3i = cells[0]
	for c: Vector3i in cells:
		if c.z > near.z or c.z == near.z and c.y < near.y:
			near = c
	var who := Survivor.new()
	who.at = (Vector3(near) + Vector3(0.5, 0.0, 0.5 + s.actions.DOUSE_REACH + 1)) * WorldData.CELL
	who.hands = ["tools:bucket_full", ""]
	who.inventory.add("tools:bucket_full", 1)
	_check(s.actions.hot_ahead(who).is_empty(), "water does not fly so far")
	who.at.z -= WorldData.CELL
	_check(s.actions.hot_ahead(who).size() == cells.size() and s.actions.pond_kind(who) == "pour", "from %d cells it reaches all the stone" % s.actions.DOUSE_REACH)
	var done: Dictionary = s.actions.pond_work(who)
	var cold: int = Mat.BY_ROLE.meteorite
	_check(done.get("swing", 0.0) > 0.0 and cells.all(func(c: Vector3i) -> bool: return s.world.get_cell(c.x, c.y, c.z) == cold), "the stone is cold at once")
	_check(who.inventory.count("tools:bucket_full") == 0 and who.inventory.count("tools:bucket") == 1, "the bucket is empty")
	_check(s.actions.hot_ahead(who).is_empty(), "a cold stone needs no water")
	# Broken up with an iron pickaxe it gives its metal.
	_check(not s.actions.works(Tools.of("tools:stone_pickaxe"), near) and s.actions.works(Tools.of("tools:iron_pickaxe"), near), "a stone pickaxe is no use on it, an iron one is")
	who.hands = ["tools:iron_pickaxe", ""]
	s.actions.dig(who, Array(cells, TYPE_VECTOR3I, "", null), 0.5)
	var pieces := 0
	for key: Vector2i in s.world.drops:
		for d: Array in s.world.drops[key]:
			pieces += WorldActions.count(d) if d[0] == "resources:meteoric_iron" else 0
	_check(pieces == cells.size() * 2, "two pieces a lump: %d" % pieces)


## What fell comes back from a save as it was.
func _kept(s: Session) -> void:
	var text := JSON.stringify(s.meteorites.to_saved())
	var back := Session.new(s.world, null, Clock.new(), Rules.of({}), _placed(s.world))
	back.meteorites.from_saved(JSON.parse_string(text))
	var f: Dictionary = s.meteorites.falls[0]
	var g: Dictionary = back.meteorites.falls[0] if not back.meteorites.falls.is_empty() else {}
	_check(not g.is_empty() and g.at == f.at and g.seed == f.seed and g.circle == f.circle and is_equal_approx(g.cool, f.cool) and g.dug
		and g.cells == f.cells and g.wood == f.wood and g.level == f.level, "what fell is saved: %s" % [g])
	_check(back.meteorites.came == s.meteorites.came and back.clock.calendar.last_fall == s.clock.calendar.last_fall, "and when")
	back.close()


## One nobody saw: laid a bit at a time where its land is made, the same as one that was seen; begun and broken off, it is
## finished after the save; at sunrise its stone is cold.
func _test_unseen() -> void:
	var at := Vector2i(80, 80)
	var seen := _taiga()
	var s1: Session = _game(seen, Vector2i(80, 130))[2]
	s1.meteorites._meteor.begin(_fall(at))
	s1.meteorites._meteor.strike()
	for i in 2000:
		if s1.meteorites._meteor.striking():
			s1.meteorites._meteor.step(TICK)
	var laid := _taiga()
	var game := _game(laid, Vector2i(80, 130))
	var s: Session = game[2]
	var m = s.meteorites
	# The far side of the land is not made yet.
	var late: Array = laid.chunks.keys().filter(func(key: Vector2i) -> bool: return key.y < 3)
	for key: Vector2i in late:
		laid.chunks[key].final = false
	m.falls.append(_fall(at))
	for i in 200:
		m._lay()
	_check(not m.falls[0].get("whole", false) and m.falls[0].wood.size() > 0 and _standing(laid).size() > _standing(seen).size(),
		"it is laid where the land is made (%d chunks of the wood)" % m.falls[0].wood.size())
	# Broken off by the end of the game.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(m.to_saved()))
	m._meteor.leave()
	m.from_saved(saved)
	for key: Vector2i in late:
		laid.chunks[key].final = true
	var worst := 0
	for i in 3000:
		if not m.falls[0].get("whole", false):
			var t := Time.get_ticks_usec()
			m._lay()
			worst = maxi(worst, Time.get_ticks_usec() - t)
	_check(m.falls[0].get("whole", false), "with the rest of the land made it is laid whole")
	_crater(laid, at, m.falls[0])
	var other := 0
	for z in SIDE:
		for x in SIDE:
			var col := Vector2i(x, z)
			if Vector2(col - at).length() < Meteor.DIGS and laid.surface_y(x, z) != seen.surface_y(x, z) and not laid.tree_pieces.has(col) and not seen.tree_pieces.has(col):
				other += 1
	_check(other < 12, "the crater is the one a strike before the eyes makes (%d columns another)" % other)
	_check(_standing(laid).keys().size() == _standing(seen).keys().size() and _standing(laid).has_all(_standing(seen).keys()), "and so is the wood that is left")
	# Its sunrise comes.
	m.falls[0].cool = s.clock.now() - 0.1
	m._cool()
	var cold: int = Mat.BY_ROLE.meteorite
	_check(m.falls[0].cells.all(func(c: Vector3i) -> bool: return laid.get_cell(c.x, c.y, c.z) == cold) and m.falls[0].stone == "meteorite", "at sunrise the stone is cold")
	s.close()
	s1.close()


## The wood that goes down in a blow lies whole on gentle slopes too, where a storm's tree falls to pieces (Felling.blow_over): over
## ground a level lower, its thin end on ground a level higher; no trunk lies over a deeper step or a thing set down.
func _test_slope() -> void:
	var spruce: Dictionary = Trees.SPECIES[Trees.index("plants:spruce")]
	var trunk: Dictionary = spruce.pictures.pieces[TreeLooks.PIECES[Growth.PIECE_FALLEN]]
	var reach := 12.0
	var line := Vector2.RIGHT * reach
	var from := Vector2i(77, 77)
	# How high the ground steps so far from the trunk's foot, and whether it lies there on level ground's terms and on rough ground's.
	for case: Array in [[0, 3, true, true], [-1, 3, false, true], [-2, 3, false, false], [1, 3, false, false], [1, ceili(reach * 0.8), false, true]]:
		var w := _taiga()
		w.track_edits = true
		# (No low bough of the wood's spruces over it.)
		for x in range(from.x, from.x + ceili(reach) + 2):
			for y in range(TOP, TOP + 3):
				w.set_cell(x, y, from.y, Mat.AIR)
		for x in range(from.x + case[1], from.x + ceili(reach) + 2):
			for y in range(TOP + mini(case[0], 0), TOP + maxi(case[0], 0)):
				w.set_cell(x, y, from.y, Mat.AIR if case[0] < 0 else Mat.DIRT)
		_check(Felling._lies_free(w, from, line, TOP) == case[2] and Felling._lies_free(w, from, line, TOP, true) == case[3],
			"a trunk over a step of %d at %d cells" % [case[0], case[1]])
	var level := _taiga()
	_placed(level).put("tools:chest", Vector3i(from.x + ceili(reach) - 2, TOP, from.y))
	_check(not Felling._lies_free(level, from, line, TOP, true), "a trunk does not lie in a chest")
	# Nor on somebody: where they stand another place is found, or none.
	var tree: Vector2i = _standing(level).keys()[60]
	var spot: Variant = Felling.fallen_spot(level, tree, Vector2.RIGHT, TOP, spruce)
	if _check_that(spot is Vector3i, "a trunk has room on the test's land"):
		var foot := Vector2(spot.x + 0.5, spot.z + 0.5)
		var under := foot + Growth.piece_line(trunk, Vector2i(spot.x, spot.z)) * 0.5
		var other: Variant = Felling.fallen_spot(level, tree, Vector2.RIGHT, TOP, spruce, false, [under])
		_check(other != spot, "a trunk does not lie on somebody: %s, then %s" % [spot, other])
		_check(Felling.fallen_spot(level, tree, Vector2.RIGHT, TOP, spruce, false, [under + Vector2(0.0, 30.0)]) == spot, "one far off is in nobody's way")
	var whole := [0, 0]
	var trees := 0
	for rough in 2:
		var w := _taiga()
		var s: Session = _game(w, Vector2i(80, 150))[2]
		# Up and down a level every six cells.
		for x in range(40, 120):
			for z in range(40, 120):
				if x % 12 < 6 and not w.trees.has(Vector2i(x, z)):
					w.set_cell(x, TOP - 1, z, Mat.AIR)
		w.refresh_shapes()
		trees = 0
		for col: Vector2i in _standing(w):
			if Rect2i(50, 50, 55, 55).has_point(col):
				trees += 1
				s.actions.blow_down(col, Vector2(1.0, 0.3).normalized(), rough == 0)
		whole[rough] = w.tree_pieces.size()
		s.close()
	_check(whole[1] > trees * 0.5 and whole[1] > whole[0] * 2, "of %d trees on a slope %d lie whole, in a storm %d" % [trees, whole[1], whole[0]])


## Struck beside a hollow and a cliff it does nobody harm: who stands in the hollow is not buried, who stands on the cliff cut
## back comes down unhurt, the stone lies on nobody, and the beasts that were there stand on the new ground.
func _test_harmless() -> void:
	var w := _taiga()
	var at := Vector2i(82, 82)
	var hollow := at + Vector2i(14, 0)
	var cliff := at + Vector2i(-14, 0)
	for z in range(at.y - 24, at.y + 25):
		for x in range(at.x - 24, at.x + 25):
			if w.trees.has(Vector2i(x, z)):
				continue
			if x > at.x + 7:
				for y in range(TOP - 6, TOP):
					w.set_cell(x, y, z, Mat.AIR)
			elif x < at.x - 11:
				for y in range(TOP, TOP + 14):
					w.set_cell(x, y, z, Mat.DIRT)
	w.refresh_shapes()
	var s: Session = _game(w, Vector2i(140, 140))[2]
	var those := []
	for col: Vector2i in [hollow, cliff, at]:
		var who := Survivor.new()
		who.body = Body.new()
		who.body.world = w
		who.at = Vector3(col.x + 0.5, w.surface_y(col.x, col.y), col.y + 0.5) * WorldData.CELL
		who._fall(who.at, TICK)
		those.append(who)
	s.actions.people = those
	var beasts := []
	for d in range(-18, 19, 4):
		var p := Vector3(at.x + d + 0.5, 0.0, at.y + 3.5) * WorldData.CELL
		beasts.append(s.wildlife._add("animals:rabbit", Vector3(p.x, s.wildlife.ground(p.x, p.z), p.z)))
	s.meteorites._search = {"id": ID}
	s.meteorites._fly(at, true)
	var f: Dictionary = s.meteorites.falls[0]
	for i in 400:
		if not f.has("cells"):
			# Who stands in the very middle goes down with the ground.
			those[2].at.y = w.ground_height(at.x + 0.5, at.y + 0.5) * WorldData.CELL
		s.meteorites.step(TICK)
	_check(f.dug and w.surface_y(at.x + 3, at.y) < TOP - 2, "it strikes between a hollow and a cliff")
	var rose := []
	for x in range(at.x + 8, at.x + 21):
		rose.append(w.surface_y(x, at.y) - (TOP - 6))
	_check(rose.max() <= Meteor.PILES and rose.max() > 0, "the earth thrown out does not fill the hollow: %s" % [rose])
	var freed := (those[0].body.step(those[0].at, TICK, false) / WorldData.CELL) as Vector3
	_check(not those[0].body._collides(freed), "who stood in the hollow is not buried (%s)" % freed)
	# The way down from the cliff, once it is cut back.
	var top: float = those[1].at.y / WorldData.CELL
	var land: float = w.ground_height(cliff.x + 0.5, cliff.y + 0.5)
	var health := []
	for who in [those[1], Survivor.new()]:
		if who.body == null:
			# Another, who fell from as high by themselves.
			who.body = those[1].body
			who._ground_y = top
			who._prev_y = top
		var y := top
		while y > land:
			y = maxf(land, y - 0.5)
			who._fall(Vector3(cliff.x + 0.5, y, cliff.y + 0.5) * WorldData.CELL, TICK)
		health.append(who.vitals.health)
	_check(health[0] == 100.0 and health[1] < 100.0, "who stood on the cliff comes down %.1f levels unhurt, another would not: %s" % [top - land, health])
	_check(those[2].at.y < (TOP - 3) * WorldData.CELL and f.cells.size() >= 3 and not f.cells.any(func(c: Vector3i) -> bool: return Body.overlaps(those[2].at, c)),
		"the stone lies on nobody: %s" % [f.cells])
	var hang := beasts.filter(func(a) -> bool: return absf(s.wildlife.ground(a.pos.x, a.pos.z) - a.pos.y) > s.wildlife.MAX_STEP)
	_check(hang.is_empty() and beasts.all(func(a) -> bool: return a.hurt > 0.0), "the beasts stand on the ground and run (%d of %d do not)" % [hang.size(), beasts.size()])
	s.close()


## It waits for a clear night and for somebody awake under the open sky; late in its time it is less choosy.
func _test_hour() -> void:
	var w := _taiga()
	var game := _game(w, Vector2i(80, 92))
	var s: Session = game[2]
	var m = s.meteorites
	var a = game[0].player
	s.clock.time_of_day = 0.0
	s.clock.clouds = 0.0
	s.clock.fog = 0.0
	_check(m.clear_night(), "a clear night")
	var began := func(part: float) -> bool:
		for i in 4000:
			if m._seen_by(part) != null:
				return true
		return false
	_check(began.call(0.1), "it comes over somebody awake under the open sky")
	s.clock.time_of_day = 0.5
	_check(not m.clear_night() and not began.call(0.1), "not by day")
	s.clock.time_of_day = 0.0
	s.clock.rain = 1.0
	_check(not began.call(0.1), "not in the rain")
	s.clock.rain = 0.0
	a.vitals.asleep = true
	_check(not began.call(0.1), "not over a sleeper")
	_check(began.call(1.0), "at the end of its time it comes whoever sleeps")
	a.vitals.asleep = false
	for x in range(78, 83):
		for z in range(90, 95):
			w.set_cell(x, TOP + 3, z, Mat.STONE)
	_check(not m._outdoors(a) and not began.call(0.1), "nor over one under a roof")
	s.close()


## Not before the player where somebody lives: by a thing set down, by blocks laid, on claimed land, by an old crater.
func _test_refused() -> void:
	var w := _taiga()
	var game := _game(w, Vector2i(80, 92))
	var s: Session = game[2]
	var m = s.meteorites
	var r := Phenomena.get_record(ID)
	var finds := func() -> bool:
		m._search = {"id": ID, "who": game[0].player, "tries": 0}
		for i in 60:
			m._search.tries = i
			if m._place_near(r) != null:
				return true
		return false
	_check(finds.call(), "in the wild taiga a place is found")
	var chests := []
	for z in [70, 114]:
		chests.append(s.placed.put("tools:chest", Vector3i(80, TOP, z)))
	_check(not finds.call(), "not where chests stand")
	for e: Dictionary in chests:
		s.placed.fall_apart(e)
	_check(finds.call(), "with them gone it is")
	for z in [70, 114]:
		w.built[WorldData.chunk_key(80, z)] = {Vector3i(80, TOP, z): 1}
	_check(not finds.call(), "not where people built")
	w.built.clear()
	m.falls.append(_fall(Vector2i(80, 70)))
	m.falls.append(_fall(Vector2i(80, 114)))
	_check(not finds.call(), "nor where one fell lately")
	m.falls.clear()
	s.territory.add_claim(1, {"cell": Vector3i(80, TOP, 70)}, "Аня")
	s.territory.add_claim(1, {"cell": Vector3i(80, TOP, 114)}, "Аня")
	_check(not finds.call(), "nor on claimed land")
	s.close()


## What a save of any shape holds is taken in or left out, never trusted.
func _test_junk() -> void:
	var w := WorldData.new(40, Vector2i(32, 32))
	var s := Session.new(w, null, Clock.new(), Rules.of({}), _placed(w))
	var m = s.meteorites
	var good := {"id": ID, "at": [5, 6], "seed": 3, "day": 2.5, "circle": [9, 9], "cool": 3.2, "stone": "meteorite", "dug": true, "wood": [[0, 0]], "cells": [[5, 3, 6]]}
	m.from_saved({"came": {ID: 3}, "last": 7, "falls": [good]})
	_check(m.falls.size() == 1 and m.falls[0].at == Vector2i(5, 6) and m.came == {ID: 3} and s.clock.calendar.last_fall == 7, "a good one is taken: %s" % [m.falls])
	for junk: Variant in [null, 5, "x", [], {"falls": 3}, {"falls": [1, null, {}]}, {"came": [1]}, {"came": {ID: "x", "no:such": 4}}, {"last": "x"}, {"last": NAN}]:
		m.from_saved(junk)
		_check(m.falls.is_empty() and m.came.is_empty() and s.clock.calendar.last_fall == -1, "nothing is taken of %s" % [junk])
	for wrong: Array in [["id", "no:such"], ["id", 4], ["at", [1]], ["at", [NAN, 2]], ["at", "x"], ["seed", null], ["day", INF], ["cool", "soon"], ["circle", {}]]:
		var d := good.duplicate(true)
		d[wrong[0]] = wrong[1]
		m.from_saved({"falls": [d]})
		_check(m.falls.is_empty(), "one with a wrong %s is left out" % wrong[0])
	var many := []
	for i in 100:
		many.append(good)
	var d := good.duplicate(true)
	d.wood = range(1000).map(func(i: int) -> Array: return [i, 0])
	d.cells = range(1000).map(func(i: int) -> Array: return [i, 0, 0])
	d.level = 1e9
	many.push_front(d)
	m.from_saved({"falls": many})
	_check(m.falls.size() <= Meteorites.MOST and m.falls[0].wood.size() <= Meteorites.MOST_WOOD and m.falls[0].cells.size() <= Meteor.STONE.size()
		and m.falls[0].level < w.size_y, "no more is taken than one may hold")
	s.close()


## What is made of its iron: the knife cuts as a steel one and lasts twice as long; of the pieces off one stone comes a thing of each
## kind and more; the ways of things tell where the iron is (ContentWays).
func _test_things() -> void:
	var iron := "resources:meteoric_iron"
	var steel := Items.get_item("tools:steel_knife")
	var sky := Items.get_item("tools:sky_knife")
	for f: String in ["tool", "power", "swing", "reach", "anim", "draw"]:
		_check(sky.get(f) == steel.get(f), "the sky knife is a steel one by its %s" % f)
	_check(sky.durability == steel.durability * 2, "but lasts twice as long")
	for role: String in Phenomena.FALLEN:
		var m: Dictionary = Mat.RECORDS[Mat.BY_ROLE[role]]
		_check(m.item == iron and m.bonus == iron and m.bonus_chance == 1.0, "a lump of it gives two pieces (%s)" % role)
	var pieces := 2 * Meteor.STONE.size()
	var needs := 0
	for thing: String in ["sky_knife", "pallasite_lamp", "singing_bowl", "sky_shard"]:
		needs += int(Crafting.get_recipe("tools:" + thing).needs.get(iron, 0))
	_check(pieces >= needs, "one stone is enough for all four things: %d of %d" % [pieces, needs])
	var ways := ContentWays.new()
	_check(ways.given(iron) and ways.lands("materials/resources:meteorite") == ["biomes/biomes:taiga"], "its iron is dug in the taiga")


## What a player sees and hears of it (MeteorView) keeps time with the server: struck near by as the server strikes, the wood
## swept as fast as it falls there; far off it bursts beyond the horizon and the thunder comes after. Then all is still.
func _test_shown() -> void:
	_check(absf(MeteorView.DROP_FROM / MeteorView.DROP_SPEED - Meteorites.DROPS) < 0.05, "near by it is seen to strike as it does")
	_check(absf((MeteorView.BEFORE + MeteorView.PAST) / MeteorView.SPEED + MeteorView.BURSTS[-1][0] - Meteorites.FLIES) < 0.1, "far off too")
	_check(MeteorView.WAVE.is_equal_approx(Vector2(Meteor.WAVE, Meteor.SPARED) * WorldData.CELL), "the blow goes over the wood as fast and as far as it falls")
	for near: bool in [true, false]:
		var g := FakeGame.new()
		var fx := FakeEffects.new()
		var view := MeteorView.new(g, fx)
		var place := Vector3(6.0, 0.0, -7.0) if near else Vector3(300.0, 0.0, -200.0)
		view.begin(place, near)
		_check(g.sound.heard == ["meteor_fly"], "it is heard as it comes")
		var brightest := 0.0
		var steps := 0
		while not view.fall.is_empty() and steps < 4000:
			view.step(1.0 / 30.0)
			brightest = maxf(brightest, g.sky.bolide[2] if not g.sky.bolide.is_empty() else 0.0)
			steps += 1
		_check(g.sound.heard == ["meteor_fly", "meteor_strike" if near else "meteor_boom"], "then the strike, once: %s" % [g.sound.heard])
		_check(brightest > 2.0 and g.sky.bolide.is_empty() and view.fall.is_empty(), "its light comes and goes (%.1f), nothing is left of it" % brightest)
		_check(fx.blown == ([place] if near else []) and g.chunks.looked.size() > 0 == near, "the trees fall away from the strike seen, none for one far off")
		view.free()
		fx.free()


## Held for the benchmark one comes down again and again in silence, its stone smoking, and leaves nothing behind.
func _test_held() -> void:
	var g := FakeGame.new()
	var fx := FakeEffects.new()
	var view := MeteorView.new(g, fx)
	var place: Vector3 = g.player.position + Vector3(2.0, 0.0, -7.0)
	view.hold(place)
	var struck := 0
	var was := false
	for i in ceili(3.0 * MeteorView.HELD * 30.0):
		view.step(1.0 / 30.0)
		var now: bool = view.fall.struck >= 0.0
		struck += int(now and not was)
		was = now
	_check(struck == 3 and view._plume.visible and view._glow.visible, "one held strikes every time (%d), its stone smokes" % struck)
	_check(g.sound.heard.is_empty() and fx.blown.is_empty() and view._wood.is_empty(), "with no sound and the wood left alone")
	view.hold(Vector3.INF)
	_check(view.fall.is_empty() and g.sky.bolide.is_empty() and not (view._trail.visible or view._blast.visible or view._plume.visible or view._glow.visible),
		"let go it leaves nothing")
	view.free()
	fx.free()


## The hot stone in its crater glows and smokes till it is cold; gone cold under water it hisses once, dug out it does not.
func _test_hot_stone() -> void:
	var hot: int = Mat.BY_ROLE.meteorite_hot
	var g := FakeGame.new()
	g.world = _flat(32)
	var fx := FakeEffects.new()
	var view := MeteorView.new(g, fx)
	var at := PackedVector3Array()
	for off: Vector3i in Meteor.STONE:
		at.append((Vector3(off + Vector3i(10, 1, 10)) + Vector3.ONE * 0.5) * WorldData.CELL)
	var mats := PackedByteArray()
	mats.resize(at.size())
	mats.fill(hot)
	g.player.position = Vector3(5.0, 0.5, 7.0)
	var lasts := func(seconds: float) -> void:
		for i in ceili(seconds * 30.0):
			view.step(1.0 / 30.0)
	view.set_spots(Vector2i.ZERO, at, mats)
	lasts.call(3.0)
	_check(view._glow.visible and view._plume.visible and view.shines(PixelView.screen_plane(g.player.position)), "the hot stone glows and smokes")
	_check(g.sound.heard.count("meteor_tick") > 0 and not g.sound.heard.has("meteor_hiss"), "its iron ticks as it cools")
	# Under water: the cells are the cold stone's now, the chunk shows none that glow.
	for off: Vector3i in Meteor.STONE:
		g.world.set_cell(off.x + 10, off.y + 1, off.z + 10, Mat.BY_ROLE.meteorite)
	view.set_spots(Vector2i.ZERO, PackedVector3Array(), PackedByteArray())
	view.set_spots(Vector2i.ZERO, PackedVector3Array(), PackedByteArray())
	_check(g.sound.heard.count("meteor_hiss") == 1 and view._steam.emitting, "water makes it hiss, once, and steam goes up")
	lasts.call(3.0)
	_check(not view._glow.visible and not view._plume.visible and view._stone_at == Vector3.INF, "it dies down")
	# Another one, dug out hot: nothing is left there to hiss.
	for off: Vector3i in Meteor.STONE:
		g.world.set_cell(off.x + 10, off.y + 1, off.z + 10, Mat.AIR)
	view.set_spots(Vector2i.ZERO, at, mats)
	lasts.call(1.0)
	view.set_spots(Vector2i.ZERO, PackedVector3Array(), PackedByteArray())
	_check(g.sound.heard.count("meteor_hiss") == 1, "dug out it does not hiss")
	view.free()
	fx.free()
