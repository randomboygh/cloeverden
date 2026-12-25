extends "res://tests/unit/test_case.gd"
## What the players notice round them (Notice): each looks round once a second, and at the plants a few columns a
## step, which must tell them just what a look over all of those at once would have.

const Notice := preload("res://src/shared/game/notice.gd")

## Seconds of a step: a slow phone's frame, the game's own (Runner.LOCAL_TICK), a server's (ServerMain.FPS).
const STEPS := [0.08, 0.05, 1.0 / 60.0]
## How fast the player of _test_same walks, in cells a second: faster than anybody runs.
const PACE := 11.0

var _w: WorldData
var _gen
## The column the land of the test begins at, how many cells wide and deep it is, and where on it most plants are near.
var _from := Vector2i.ZERO
var _side := 0
var _rich := Vector2.ZERO


func run() -> void:
	var land := _land(42)
	_gen = land.gen
	_w = land.world
	_from = land.area[0] * WorldData.CHUNK
	_side = 4 * WorldData.CHUNK
	var most := 0
	for i in 36:
		var at := Vector2(_from) + Vector2(12.5 + (i % 6) * 8.0, 12.5 + (i / 6) * 8.0)
		var n := _at_once(Vector3i(floori(at.x), _w.surface_y(floori(at.x), floori(at.y)) + 1, floori(at.y))).size()
		if n > most:
			most = n
			_rich = at
	_check(most > 3, "the test's land has plants to be seen (%d in one place)" % most)
	_test_same()
	_test_reach()
	_test_long_steps()
	_test_players()
	_gen = null
	_w = null


## A session with one player standing at column `at` of the test's land.
func _session(at: Vector2) -> Session:
	var s := Session.new(_w, _gen, Clock.new(), Rules.new(), Placed.new())
	_join(s, at)
	return s


func _join(s: Session, at: Vector2) -> Survivor:
	var who := Survivor.new()
	who.body = Body.new()
	_stand(who, at)
	s.add_player(who, Workshop.new(who, s.placed, s.rules))
	return who


func _stand(who: Survivor, at: Vector2) -> void:
	who.at = Vector3(at.x, _w.surface_y(floori(at.x), floori(at.y)) + 1.0, at.y) * WorldData.CELL


## The plants round the feet in cell `foot` by one look over every column, as the game took it in one step until
## 2026-12-25 (id -> true).
func _at_once(foot: Vector3i) -> Dictionary:
	var out := {}
	for dz in range(-Notice.TREES_NEAR, Notice.TREES_NEAR + 1):
		for dx in range(-Notice.TREES_NEAR, Notice.TREES_NEAR + 1):
			var col := Vector2i(foot.x + dx, foot.z + dz)
			var tree: int = _w.trees.get(col, -1)
			if tree >= 0:
				out[Trees.SPECIES[tree].id] = true
			for dy in range(-2, 2):
				var bush: int = _w.bushes.get(Vector3i(col.x, foot.y + dy, col.y), -1)
				if bush >= 0:
					out[Bushes.TYPES[bush].id] = true
	for dz in range(-Notice.HERBS_NEAR, Notice.HERBS_NEAR + 1):
		for dx in range(-Notice.HERBS_NEAR, Notice.HERBS_NEAR + 1):
			for dy in [-1, -2]:
				var on := Grass.plants_on(_w, foot.x + dx, foot.y + dy, foot.z + dz)
				for id: String in on:
					if id != Plants.TUFT and Plants.BY_ID.has(id) and Plants.BY_ID[id].breaks_to.is_empty():
						out[id] = true
				if not on.is_empty():
					break
	return out


## The pieces of the look at the plants that player `i` of `s` has left.
func _left(s: Session, i := 0) -> int:
	var look = s.notice._looks.get(s.workshops[i].knowledge.get_instance_id())
	return look.left if look != null else 0


## A player runs across the land: with every look they know what the looks before it would have found at once, where
## they were as each began; no step takes more of a look than its share, the one the next look begins in none of it, as
## that has the rest to look at; and all of a look is told in one step.
func _test_same() -> void:
	var kinds := {}
	for seconds: float in STEPS:
		var s := _session(Vector2.ZERO)
		var who = s.players[0]
		var knows = s.workshops[0].knowledge
		var told := []
		knows.noted.connect(func(kind: String, _id: String, _fact: String) -> void:
			if kind == "plants":
				told.append(true))
		var seen := {}
		var last := {}
		var began := PackedFloat32Array()
		var other := PackedStringArray()
		var most := 0
		var over := 0
		var late := 0
		for k in int(14.0 / seconds):
			var t := k * seconds
			# There and back along the land's diagonal, clear of its edges.
			var way := pingpong(t * PACE / sqrt(2.0), _side - 24.0)
			_stand(who, Vector2(_from) + Vector2(12.0 + way, 12.0 + way * 0.8))
			var before := _left(s)
			told.clear()
			s.notice.step(seconds, s)
			var begun := _left(s) == Notice.PIECES
			if not begun:
				most = maxi(most, before - _left(s))
				late += told.size()
				continue
			over += before
			began.append(t)
			seen.merge(last)
			last = _at_once(who.feet())
			if knows.plants.size() != seen.size() or not knows.plants.has_all(seen.keys()):
				other.append("%.2f s: %s, not %s" % [t, knows.plants.keys(), seen.keys()])
		kinds.merge(seen)
		var steps := "steps of %.3f s" % seconds
		_check(other.is_empty(), "%s: a player knows what the looks before would have found at once (%d plants): %s" % [steps, seen.size(), "; ".join(other)])
		_check(began.size() in [14, 15] and began[0] == 0.0, "%s: they look at once as they come and then every second: %s" % [steps, began])
		_check(late == 0, "%s: what a look found is told in the step the next one begins (%d told in others)" % [steps, late])
		_check(most == ceili(Notice.PIECES * seconds / (Notice.EVERY - seconds)) and over == 0,
			"%s: none looks at more than its share (%d of %d pieces), the one the next look begins in at none (%d)" % [steps, most, Notice.PIECES, over])
		s.close()
	var herbs := kinds.keys().filter(func(id: String) -> bool: return Plants.BY_ID.has(id))
	var trees := kinds.keys().filter(func(id: String) -> bool: return not Content.find("trees", id).is_empty())
	var bushes := kinds.keys().filter(func(id: String) -> bool: return not Content.find("bushes", id).is_empty())
	_check(herbs.size() > 3 and trees.size() > 1 and not bushes.is_empty(), "trees, bushes and herbs were there to be seen: %s" % [kinds.keys()])


## Every column in reach is looked at and none past it, in the game's own steps and in long ones: a bare land with one
## tree, one bush and one cell of grass with a herb on it, the player looking from each place round them.
func _test_reach() -> void:
	var w := _flat()
	var tree := Vector2i(10, 10)
	var bush := Vector3i(38, 5, 10)
	w.trees[tree] = 0
	w.bushes[bush] = 0
	var herb := Vector2i(24, 38)
	var on := ""
	while on == "" and herb.x < 40:
		herb.x += 1
		w.set_cell(herb.x, 0, herb.y, Mat.GRASS)
		var herbs := Grass.plants_on(w, herb.x, 0, herb.y).filter(func(id: String) -> bool: return id != Plants.TUFT and Plants.BY_ID[id].breaks_to.is_empty())
		if herbs.is_empty():
			w.set_cell(herb.x, 0, herb.y, Mat.STONE)
		else:
			on = herbs[0]
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var who := Survivor.new()
	who.body = Body.new()
	s.add_player(who, Workshop.new(who, s.placed, s.rules))
	var knows = s.workshops[0].knowledge
	# Whether `id` is noted by a look from cell `foot`, taken in steps of `seconds`.
	var sees := func(foot: Vector3i, id: String, seconds: float) -> bool:
		who.at = (Vector3(foot) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
		s.notice.forget(knows)
		knows.plants.clear()
		for i in ceili(Notice.EVERY / seconds) + 1:
			s.notice.step(seconds, s)
		return knows.plants.has(id)
	for seconds: float in [0.05, 0.35]:
		var wrong := []
		for d: Array in [[Trees.SPECIES[0].id, Vector3i(tree.x, 1, tree.y), Notice.TREES_NEAR], [on, Vector3i(herb.x, 1, herb.y), Notice.HERBS_NEAR]]:
			var far: int = d[2] + 1
			for dz in range(-far, far + 1):
				for dx in range(-far, far + 1):
					if sees.call(d[1] + Vector3i(dx, 0, dz), d[0], seconds) != (maxi(absi(dx), absi(dz)) < far):
						wrong.append([d[0], dx, dz])
		_check(on != "" and wrong.is_empty(), "steps of %.3f s: a tree is seen from %d cells and a herb (%s) from %d, on every side, and no farther: %s" % [
			seconds, Notice.TREES_NEAR, on, Notice.HERBS_NEAR, wrong])
	var levels := range(-3, 4).filter(func(dy: int) -> bool: return sees.call(bush + Vector3i(1, dy, 1), Bushes.TYPES[0].id, 0.05))
	_check(levels == [-1, 0, 1, 2], "a bush is seen from a cell below it to two above: %s" % [levels])
	s.close()


## A step longer than a look (the nights slept through, a machine that stood still) takes all that is left of it, so
## no look is given up; and players whose looks fell due in it do not look in step from then on.
func _test_long_steps() -> void:
	var s := _session(_rich)
	var knows = s.workshops[0].knowledge
	s.notice.step(0.05, s)
	s.notice.step(0.4, s)
	_check(knows.plants.is_empty() and _left(s) > 0 and _left(s) < Notice.PIECES, "in the middle of a look nothing is noted yet")
	s.notice.step(0.6, s)
	var all := _at_once(s.players[0].feet())
	_check(not all.is_empty() and knows.plants.size() == all.size() and knows.plants.has_all(all.keys()) and _left(s) == Notice.PIECES,
		"a long step ends the look (%s of %s) and begins the next" % [knows.plants.keys(), all.keys()])
	for i in 7:
		s.notice.step(0.05, s)
	_join(s, _rich)
	s.notice.step(3.3, s)
	var both := 0
	var looks := 0
	for i in 200:
		s.notice.step(0.05, s)
		var begun := int(_left(s, 0) == Notice.PIECES) + int(_left(s, 1) == Notice.PIECES)
		looks += begun
		both += int(begun == 2)
	_check(looks in [19, 20, 21] and both == 0, "after a long stop two players still look in different steps (%d of %d looks at once)" % [both, looks])
	s.close()


## The dead do not look round, one who came to life does; nothing is kept of one who left.
func _test_players() -> void:
	var s := _session(_rich)
	var who = s.players[0]
	var knows = s.workshops[0].knowledge
	who.death = {"at": who.at}
	for i in 60:
		s.notice.step(0.05, s)
	_check(who.is_dead() and knows.plants.is_empty() and knows.events.is_empty(), "one who lies dead notices nothing")
	who.death = {}
	for i in 60:
		s.notice.step(0.05, s)
	_check(not who.is_dead() and not knows.plants.is_empty(), "alive again they look round")
	_join(s, _rich)
	s.notice.step(0.05, s)
	_check(s.notice._looks.size() == 2, "each player has a look of their own")
	s.remove_player(who)
	_check(s.notice._looks.size() == 1 and s.notice._looked.size() == 1 and not s.notice._looks.has(knows.get_instance_id()),
		"nothing is kept of one who left")
	s.close()
