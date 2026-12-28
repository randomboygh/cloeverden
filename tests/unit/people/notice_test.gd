extends "res://tests/unit/test_case.gd"
## What the players notice round them (Notice): each looks round once a second, and at the herbs a few columns a
## step, which must tell them just what a look over all of those at once would have.

const Notice := preload("res://src/shared/game/player/notice.gd")

## Seconds of a step: a slow phone's frame, the game's own (Runner.LOCAL_TICK), a server's (ServerMain.FPS).
const STEPS := [0.08, 0.05, 1.0 / 60.0]
## How fast the player of _test_same walks, in cells a second: faster than anybody runs.
const PACE := 11.0
## The columns of herbs a look takes in all.
const HERBS := (2 * Notice.HERBS_NEAR + 1) * (2 * Notice.HERBS_NEAR + 1)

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
		var foot := Vector3i(floori(at.x), _w.surface_y(floori(at.x), floori(at.y)) + 1, floori(at.y))
		var n := _herbs_at_once(foot).size() + _trees_at_once(foot).size()
		if n > most:
			most = n
			_rich = at
	_check(most > 3, "the test's land has plants to be seen (%d in one place)" % most)
	_test_same()
	_test_reach()
	_test_lately()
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


## The trees and the bushes round the feet in cell `foot` by one look over every column, as the game took it until
## 2026-12-25 (id -> true).
func _trees_at_once(foot: Vector3i) -> Dictionary:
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
	return out


## The herbs round the feet in cell `foot` by the same look, which took all of its columns in one step.
func _herbs_at_once(foot: Vector3i) -> Dictionary:
	var out := {}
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


## How many looks player `i` of `s` has begun, and how many columns of herbs the last one has left.
func _looks(s: Session, i := 0) -> int:
	var look = s.notice._looks.get(s.workshops[i].knowledge.get_instance_id())
	return look.looks if look != null else 0


func _left(s: Session, i := 0) -> int:
	var look = s.notice._looks.get(s.workshops[i].knowledge.get_instance_id())
	return look.herbs.size() if look != null else 0


## A session on the bare land `w` with one player, and grass with a herb on it laid in the first column from `from` on
## (along x) where one grows: [session, the herb's id, its column].
func _with_herb(w: WorldData, from: Vector2i) -> Array:
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var who := Survivor.new()
	who.body = Body.new()
	s.add_player(who, Workshop.new(who, s.placed, s.rules))
	for x in range(from.x, from.x + 16):
		w.set_cell(x, 0, from.y, Mat.GRASS)
		for id: String in Grass.plants_on(w, x, 0, from.y):
			if id != Plants.TUFT and Plants.BY_ID[id].breaks_to.is_empty():
				return [s, id, Vector2i(x, from.y)]
		w.set_cell(x, 0, from.y, Mat.STONE)
	return [s, "", from]


## The player of `s` stands in cell `foot`.
func _stand_in(s: Session, foot: Vector3i) -> void:
	s.players[0].at = (Vector3(foot) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL


## A player runs across the land: with every look they know the trees round them and the herbs that the looks before it
## would have found at once, where they were as each began; a step takes a few columns, the one the next look begins in
## none, as that has the rest to look at; and all the herbs of a look are told in one step.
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
		var busy := 0
		for k in int(14.0 / seconds):
			var t := k * seconds
			# There and back along the land's diagonal, clear of its edges.
			var way := pingpong(t * PACE / sqrt(2.0), _side - 24.0)
			_stand(who, Vector2(_from) + Vector2(12.0 + way, 12.0 + way * 0.8))
			var looks := _looks(s)
			var left := _left(s)
			told.clear()
			s.notice.step(seconds, s)
			busy += int(s.notice._gone_by == 0.0)
			if _looks(s) == looks:
				most = maxi(most, left - _left(s))
				late += told.size()
				continue
			over += left
			began.append(t)
			seen.merge(last)
			seen.merge(_trees_at_once(who.feet()))
			last = _herbs_at_once(who.feet())
			if knows.plants.size() != seen.size() or not knows.plants.has_all(seen.keys()):
				other.append("%.2f s: %s, not %s" % [t, knows.plants.keys(), seen.keys()])
		kinds.merge(seen)
		var steps := "steps of %.3f s" % seconds
		_check(other.is_empty(), "%s: a player knows what the looks before would have found at once (%d plants): %s" % [steps, seen.size(), "; ".join(other)])
		_check(began.size() in [14, 15] and began[0] == 0.0, "%s: they look at once as they come and then every second: %s" % [steps, began])
		_check(late == 0, "%s: what a look found is told in the step the next one begins (%d told in others)" % [steps, late])
		_check(most == Notice.HERBS_A_STEP and over == 0,
			"%s: none looks at more than %d columns of herbs (%d), the one the next look begins in at none (%d)" % [steps, Notice.HERBS_A_STEP, most, over])
		_check(busy <= began.size() * (ceili(HERBS / float(Notice.HERBS_A_STEP)) + 2), "%s: those with nothing to look at only count the time (%d of %d had)" % [
			steps, busy, int(14.0 / seconds)])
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
	w.add_tree(tree.x, tree.y, 0)
	w.add_bush(bush, 0)
	var land := _with_herb(w, Vector2i(24, 38))
	var s: Session = land[0]
	var on: String = land[1]
	var herb: Vector2i = land[2]
	var knows = s.workshops[0].knowledge
	# Whether `id` is noted by a look from cell `foot`, taken in steps of `seconds`.
	var sees := func(foot: Vector3i, id: String, seconds: float) -> bool:
		_stand_in(s, foot)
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


## The columns looked at lately are let be: one who stands still looks at none of them till HERBS_AGAIN looks have gone
## by, one who went a cell aside at the new ones only. What came up in them meanwhile is seen after that.
func _test_lately() -> void:
	var w := _flat()
	var land := _with_herb(w, Vector2i(24, 38))
	var s: Session = land[0]
	var herb: Vector2i = land[2]
	var knows = s.workshops[0].knowledge
	w.set_cell(herb.x, 0, herb.y, Mat.STONE)
	var foot := Vector3i(herb.x + 1, 1, herb.y - 1)
	# The columns each of `n` looks takes.
	var looks := func(n: int) -> Array:
		var out := []
		while out.size() < n:
			var begun := _looks(s)
			s.notice.step(0.05, s)
			if _looks(s) > begun:
				out.append(_left(s))
		return out
	_stand_in(s, foot)
	var none := []
	none.resize(Notice.HERBS_AGAIN - 1)
	none.fill(0)
	var still: Array = looks.call(2 * Notice.HERBS_AGAIN + 1)
	_check(still == [HERBS] + none + [HERBS] + none + [HERBS], "one who stands still looks at the same herbs once in %d looks: %s" % [
		Notice.HERBS_AGAIN, still])
	_stand_in(s, foot + Vector3i(1, 0, 0))
	var aside: Array = looks.call(2)
	_check(aside == [2 * Notice.HERBS_NEAR + 1, 0], "a cell aside they look at the columns new to them: %s" % [aside])
	w.set_cell(herb.x, 0, herb.y, Mat.GRASS)
	looks.call(2)
	var early: bool = knows.plants.has(land[1])
	looks.call(Notice.HERBS_AGAIN - 2)
	_check(land[1] != "" and not early and knows.plants.has(land[1]), "a herb (%s) that came up by one who stays is seen within %d looks" % [
		land[1], Notice.HERBS_AGAIN])
	s.close()


## A step longer than a look (the nights slept through, a machine that stood still) takes all that is left of it, so
## no look is given up; and players whose looks fell due in it do not look in step from then on.
func _test_long_steps() -> void:
	var s := _session(_rich)
	var knows = s.workshops[0].knowledge
	s.notice.step(0.05, s)
	s.notice.step(0.4, s)
	var all := _trees_at_once(s.players[0].feet())
	_check(knows.plants.size() == all.size() and _left(s) > 0 and _left(s) < HERBS,
		"in the middle of a look no herb is noted yet (%s)" % [knows.plants.keys()])
	s.notice.step(0.6, s)
	var herbs := _herbs_at_once(s.players[0].feet())
	all.merge(herbs)
	_check(not herbs.is_empty() and knows.plants.size() == all.size() and knows.plants.has_all(all.keys()) and _looks(s) == 2,
		"a long step ends the look (%s of %s) and begins the next" % [knows.plants.keys(), all.keys()])
	for i in 7:
		s.notice.step(0.05, s)
	_join(s, _rich)
	var began := []
	for i in 42:
		var before := _looks(s, 1)
		s.notice.step(0.05, s)
		if _looks(s, 1) > before:
			began.append(i)
	_check(began.size() == 3 and began[0] == 0 and began[1] in [19, 20] and began[2] in [39, 40],
		"one who comes in looks at once and every second from then on: in the steps %s" % [began])
	s.notice.step(3.3, s)
	var both := 0
	var looks := 0
	for i in 200:
		var one := _looks(s, 0)
		var other := _looks(s, 1)
		s.notice.step(0.05, s)
		var begun := int(_looks(s, 0) > one) + int(_looks(s, 1) > other)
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
