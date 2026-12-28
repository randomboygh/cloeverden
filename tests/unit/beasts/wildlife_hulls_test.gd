extends "res://tests/unit/beasts/wildlife_run_test.gd"
## What swims keeps clear of the hulls (WildlifeHulls): a shoal parts round a boat rowed into it and goes round a moored one,
## which stops none of them, close by its sides, and one whose way leads past keeps to it; where the boat takes the whole river
## they pass beneath it, and so does one on its way to a float; ducks and frogs keep off it too; none leaps across one.

const Vessels := preload("res://src/shared/game/placed/vessels.gd")
const CELL := WorldData.CELL
const BOAT := "tools:boat"
const SALMON := "animals:spawning_sockeye"
## Seconds of a step.
const STEP := 1.0 / 30.0


## One who rows, or stands by.
class Boatman extends RefCounted:
	var position := Vector3.ZERO
	var body = null
	var vessel := 0
	var seat := 0

	func is_dead() -> bool:
		return false

	func held() -> String:
		return ""


func run() -> void:
	var w := _valley()
	_test_rowed(w)
	_test_moored(w)
	_test_past(w)
	_test_blocked()
	_test_lake()
	_test_leap_over(w)
	_test_float(w)


## Whether `p` lies in the hull of `item` at `mid`, its bow along `ahead`.
static func _in_hull(p: Vector2, mid: Vector2, ahead: Vector2, item: String) -> bool:
	var hull := Vessels.hull_of(item) * CELL
	var d := p - mid
	var along := d.dot(ahead)
	var wide := hull.x
	if hull.z > 0.0 and along > hull.y - hull.z:
		wide *= clampf((hull.y - along) / hull.z, 0.0, 1.0)
	return absf(along) < hull.y and absf(d.dot(Vector2(ahead.y, -ahead.x))) < wide


## The life of `w` with a vessel of `item` at `at` (cells) turned `turn`, rowed by its one person or, `rowed` false, moored
## with that person on it no more: [the life, the person, the vessel].
func _with_vessel(w: WorldData, item: String, at: Vector2, turn: float, rowed: bool) -> Array:
	var life := _life(w, at)
	var who := Boatman.new()
	who.position = Vector3(at.x, 4.5, at.y) * CELL
	life.people = [who]
	life.vessels = Vessels.new()
	var v: Dictionary = life.vessels.launch(item, who.position, turn, 0)
	if rowed:
		who.vessel = v.id
		who.body = Body.new()
		who.body.heading = turn
	return [life, who, v]


## `n` salmon of the run in a bunch `half` cells to each side of `at` (cells) and 10 long, going up the river.
func _shoal(life: Wildlife, n: int, at: Vector2, half := 2.0) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var out := []
	for i in n:
		var p := (at + Vector2(rng.randf_range(-half, half), rng.randf_range(-5.0, 5.0))) * CELL
		var a = life._add(SALMON, Vector3(p.x, life._floor(AiRules.SPECIES[SALMON], p.x, p.y), p.y))
		a.run = RUN
		a.course = Vector2(0.0, -1.0)
		a.pace = 0.34 * rng.randf_range(0.86, 1.14)
		a.state = "run"
		out.append(a)
	return out


## Steps `life` for `seconds`, its vessel `v` rowed by `who` at `speed` (0: moored): {"inside": how many of `fish` were in the
## hull, "close": how many came past its middle, going up the river, with less than a cell between them and its side,
## "beneath": how many swam beneath it, "dry": how often one was off the water}.
func _play(life: Wildlife, who: Boatman, v: Dictionary, fish: Array, seconds: float, speed := 0.0) -> Dictionary:
	var hull := Vessels.hull_of(v.item) * CELL
	var inside := {}
	var close := {}
	var beneath := {}
	var dry := 0
	var south := {}
	for i in int(seconds / STEP):
		var turn: float = who.body.heading if speed > 0.0 else v.turn
		var ahead := Vector2(sin(turn), cos(turn))
		who.position += Vector3(ahead.x, 0.0, ahead.y) * speed * STEP
		if i % 6 == 0:
			life.look_from([[v.at if speed == 0.0 else who.position, Vector2.RIGHT, Vector2(16.0, 14.0)]])
		life.update(STEP)
		var mid: Vector3 = who.position if speed > 0.0 else v.at
		for a in fish:
			if a.gone or a.flying or a.hop > 0.0:
				continue
			if a.beneath > 0.0:
				beneath[a.id] = true
			if _in_hull(Vector2(a.pos.x, a.pos.z), Vector2(mid.x, mid.z), ahead, v.item):
				inside[a.id] = true
			var side: float = absf(ahead.x) * hull.y + absf(ahead.y) * hull.x + a.radius
			if south.get(a.id, false) and a.pos.z <= mid.z and absf(a.pos.x - mid.x) < side + CELL:
				close[a.id] = true
			south[a.id] = a.pos.z > mid.z
			dry += 1 if life.water_top(a.pos.x, a.pos.z) == -INF else 0
	return {"inside": inside.size(), "close": close.size(), "beneath": beneath.size(), "dry": dry}


## Rowed down the river into a shoal coming up it, at each vessel's own pace: the record of the vessel stands still meanwhile,
## as it follows its rower but twice a second.
func _test_rowed(w: WorldData) -> void:
	for r: Array in [["tools:raft", 1.6, 0.0], [BOAT, 3.2, 0.0], [BOAT, 3.2, 0.6], ["tools:canoe", 4.2, 0.0]]:
		var way := Vector2(sin(r[2]), cos(r[2]))
		var shoal_at := Vector2(MIDDLE, 151)
		var s := _with_vessel(w, r[0], shoal_at - way * 11.0, r[2], true)
		var fish := _shoal(s[0], 24, shoal_at)
		var got := _play(s[0], s[1], s[2], fish, 6.0, r[1])
		var past := fish.filter(func(a) -> bool: return a.gone or a.pos.z < s[1].position.z - 1.5).size()
		_check(got.inside == 0 and got.dry == 0 and past == fish.size() and got.close > 8,
			"%s rowed at %.1f, turned %.1f, into 24 salmon: none in the hull, many close by it, none off the water, all past: %s, %d past" % [r[0], r[1], r[2], got, past])
	# Unknown to them, it went right through.
	var s := _with_vessel(w, BOAT, Vector2(MIDDLE, 140), 0.0, true)
	s[0].vessels = null
	var got := _play(s[0], s[1], s[2], _shoal(s[0], 24, Vector2(MIDDLE, 151)), 6.0, 3.2)
	_check(got.inside > 5, "a boat unknown to them runs through the shoal: %s" % got)


## A boat moored across the river: they go round its ends and on up it.
func _test_moored(w: WorldData) -> void:
	var s := _with_vessel(w, BOAT, Vector2(MIDDLE, 140), PI * 0.5, false)
	var fish := _shoal(s[0], 24, Vector2(MIDDLE, 150))
	var got := _play(s[0], s[1], s[2], fish, 20.0)
	var past := fish.filter(func(a) -> bool: return a.gone or a.pos.z < s[2].at.z - 1.5).size()
	_check(got.inside == 0 and got.dry == 0 and past == fish.size() and got.close > 16, "a boat moored across the river: %s, %d of 24 past" % [got, past])


## One whose way leads close past a hull, moored or coming at it, swims straight on; one whose way leads into it is turned, and
## only once it is near.
func _test_past(w: WorldData) -> void:
	for speed: float in [0.0, 3.2]:
		var s := _with_vessel(w, BOAT, Vector2(MIDDLE, 140), 0.0, false)
		var life: Wildlife = s[0]
		var a = _shoal(life, 1, Vector2(MIDDLE, 144.0), 0.0)[0]
		life._find_hulls()
		life._step_hulls(STEP)
		var hull = life._hulls[0]
		hull.vel = Vector2(0.0, speed)
		hull.fast = speed
		var want := Vector2(0.0, -1.0)
		var way: float = hull.wide + a.radius + life.HULL_CLEAR
		var turned := []
		# A little before the bow: by its side, in its way; and far before it, in its way too.
		for at: Vector2 in [Vector2(way + 0.02, 0.2), Vector2(way - 0.1, 0.2), Vector2(way - 0.1, 3.0)]:
			a.pos.x = hull.at.x + at.x
			a.pos.z = hull.at.y + hull.keel + hull.wide + at.y
			turned.append(life._round_hulls(a, AiRules.SPECIES[SALMON], want, STEP) != want)
		_check(turned == [false, true, false], "a boat at %.1f turns only what is in its way and near: %s" % [speed, turned])


## A river three cells wide, a boat across the whole of it: with no way round they pass beneath it.
func _test_blocked() -> void:
	var w := WorldData.new(16, SIZE)
	for z in SIZE.y:
		for x in SIZE.x:
			var wet := absi(x - MIDDLE) < 2 and z >= TOP
			for y in range(1, 5 if wet else 11):
				w.set_cell(x, y, z, Mat.WATER if wet and y > 1 else Mat.DIRT)
	var s := _with_vessel(w, BOAT, Vector2(MIDDLE + 0.5, 145.0), PI * 0.5, false)
	var fish := _shoal(s[0], 12, Vector2(MIDDLE + 0.5, 158.0), 1.0)
	var got := _play(s[0], s[1], s[2], fish, 30.0)
	var past := fish.filter(func(a) -> bool: return a.gone or a.pos.z < s[2].at.z - 1.5).size()
	_check(got.beneath > 0 and got.dry == 0 and past == fish.size(), "a boat across the whole river stops none: %s, %d of 12 past" % [got, past])
	# Pressed by the others to the very edge of the bank, as in the strip by a hull, it stays on the water: a hair further it
	# stood on the bank and was stuck there.
	var a = _shoal(s[0], 1, Vector2(MIDDLE, 158.0), 0.0)[0]
	a.pos.x = (MIDDLE + 2) * CELL - 0.0000019
	s[0]._look_floor(a, AiRules.SPECIES[SALMON], a.pos)
	s[0]._shove(a, AiRules.SPECIES[SALMON], Vector2(0.000001, 0.01))
	_check(s[0].water_top(a.pos.x, a.pos.z) > -INF, "a salmon pushed to the bank's edge is on the water: %.7f" % a.pos.x)


## A lake with a boat moored in its middle and ten of a kind about it, for a minute.
func _test_lake() -> void:
	var w := WorldData.new(16, Vector2i(96, 96))
	for z in 96:
		for x in 96:
			var wet := Vector2(x - 48, z - 48).length() < 12.0
			for y in range(1, 5):
				w.set_cell(x, y, z, Mat.WATER if wet and y > 1 else Mat.DIRT)
	for kind: String in ["animals:roach", "animals:duck", "animals:frog"]:
		var s := _with_vessel(w, BOAT, Vector2(48.0, 48.0), 0.4, false)
		var life: Wildlife = s[0]
		s[1].position = Vector3(90.0, 5.0, 48.0) * CELL
		life.look_from([[s[2].at, Vector2.RIGHT, Vector2(16.0, 14.0)]])
		var about := []
		for i in 10:
			var p := (Vector2(48.0, 48.0) + Vector2.from_angle(i * TAU / 10.0) * 7.0) * CELL
			about.append(life._add(kind, Vector3(p.x, life._floor(AiRules.SPECIES[kind], p.x, p.y), p.y)))
		var got := _play(life, s[1], s[2], about, 60.0)
		_check(got.inside == 0, "%s keeps off a boat moored on its lake: %s" % [kind, got])


## A leap that would come down in a hull, or over it, is not made.
func _test_leap_over(w: WorldData) -> void:
	for by: float in [2.0, 12.0]:
		var s := _with_vessel(w, BOAT, Vector2(MIDDLE, 140), PI * 0.5, false)
		var life: Wildlife = s[0]
		var a = _shoal(life, 1, Vector2(MIDDLE, 140.0), 0.0)[0]
		a.pos = Vector3(MIDDLE, 0.0, 140.0 + by) * CELL
		a.pos.y = life._floor(AiRules.SPECIES[SALMON], a.pos.x, a.pos.z)
		life._find_hulls()
		life._step_hulls(STEP)
		life._spring(a, Vector2(0.0, -1.0), 0.0)
		_check((a.state == "leap") == (by > 10.0), "%.0f cells off a boat a salmon %s" % [by, "leaps" if by > 10.0 else "does not leap over it"])


## One that swims to a float goes to it by the shortest way, beneath the boat the angler sits in.
func _test_float(w: WorldData) -> void:
	var s := _with_vessel(w, BOAT, Vector2(MIDDLE, 140), PI * 0.5, false)
	var life: Wildlife = s[0]
	var a = _shoal(life, 1, Vector2(MIDDLE, 144.0), 0.0)[0]
	life._find_hulls()
	life._step_hulls(STEP)
	a.near = true
	a.pos = Vector3(MIDDLE, a.pos.y / CELL, 142.2) * CELL
	var spec: Dictionary = AiRules.SPECIES[SALMON]
	var want := Vector2(0.0, -1.0)
	_check(life._round_hulls(a, spec, want, STEP) != want, "a boat in its way turns a salmon")
	a.bait = Vector3(MIDDLE, a.pos.y / CELL, 136.0) * CELL
	a.target = a.bait
	a.state = "bait"
	for i in 200:
		life._move(a, spec, STEP)
	_check(absf(a.pos.x / CELL - MIDDLE) < 0.2 and a.pos.z < s[2].at.z, "to a float it swims straight on beneath the boat: %s" % (a.pos / CELL))
