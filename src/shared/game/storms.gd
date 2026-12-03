extends RefCounted
## What a strong wind does to the plants around a place (plan/design/time-seasons.md):
## it breaks branches off the trees, which lie on the ground under them, a little
## downwind, and knocks the ripe berries off the bushes. A tree gives no more branches
## than its hands can break off in a year, so after a storm the forest has firewood
## lying about. Now and then a storm fells an old tree, the thickest of its kind: it
## falls downwind as one felled by an axe, leaving its stump, its logs and branches
## lying (never on claimed land). And out of winter a wind carries seeds downwind: grass
## and flowers onto bare ground and cut grass, now and then a tree's seed farther off. On
## the sea's sandy shore a storm washes things up (driftwood, seaweed, shells, now and then
## amber: each item's `washes_up`), to lie there until the sea takes them back. The rules
## of each are WorldActions (blow_branch, blow_berries, blow_down, wash_up); this picks which, one chunk of those around one of the
## places a tick (the players, each in turn), so a storm costs the same little every
## frame. The autumn wind's leaf fall is
## the Clock's (leaf_fall). Calm or not, a fruit tree's ripe fruit falls now and then by
## itself (its `fruit_drop` a day, FRUIT_WIND times that in a full wind:
## WorldActions.drop_fruit), to lie under its crown.

const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## Chunks around the place each way that the wind works in.
const REACH := 2
## Seconds between two chunks.
const TICK := 0.25
## The wind (Clock.storm_wind) breaks and knocks from GALE, fully at FULL (a blizzard).
const GALE := 0.9
const FULL := 2.5
## In a full wind, how often a day a tree loses a branch and a ripe bush its berries.
const BRANCH_RATE := 4.0
const BERRY_RATE := 3.0
## How often a day an old tree falls in a full wind; a weaker wind fells by the square
## of its share (a gale hardly ever), so a storm day fells about one of the couple of
## hundred old trees round a player in a forest (a thunderstorm is a little over half a
## full wind, so fells about a third of that).
const FELL_RATE := 0.015
## A broken branch lands this many cells from the trunk at most, and this much downwind.
const BRANCH_SPREAD := 3.5
const DOWNWIND := 1.0
## Out of winter a wind from SEED_FROM (fully at FULL) carries seeds (WorldActions.blow_seeds)
## up to SEED_REACH cells downwind: each column of a chunk gets SEED_RATE tries a day of a
## full wind, so bare ground and cut grass downwind of a meadow green over in a day or two
## of strong wind.
const SEED_FROM := 0.5
const SEED_RATE := 2.0
const SEED_REACH := 4
## And how often a day of a full wind a grown tree's seed is carried off to take root as
## a sapling downwind, past where its seeds fall by themselves (WorldActions.blow_tree_seed).
const SAPLING_RATE := 0.01
## A full wind shakes this many times as much ripe fruit off as a calm; it lands this many
## cells from the trunk at most.
const FRUIT_WIND := 4.0
const FRUIT_SPREAD := 2.5
## A thing washes up on sand at most WASH_LEVELS over the sea's level, with the sea's open
## water within WASH_REACH columns; a chunk holds WASH_MOST of them at most.
const WASH_LEVELS := 2
const WASH_REACH := 3
const WASH_MOST := 12
const Dice := preload("res://src/shared/game/dice.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")

var world
var clock
var actions
var rng := Dice.fresh()
var _clock := 0.0
## Which chunk of the square around the place comes next.
var _next := 0
## Which of the places comes next (see step_around).
var _who := 0
## Where the wind worked last, in world units; INF before it did.
var last_at := Vector3.INF


func _init(w, c, a) -> void:
	world = w
	clock = c
	actions = a
	rng.seed = 7177


## Runs the wind for `delta` seconds around world point `at`.
func step(delta: float, at: Vector3) -> void:
	step_around(delta, [at])


## Runs the wind for `delta` seconds around the world points `around` (the players),
## one of them a tick in turn; a tick does as much as the chunk waited for, so each
## chunk gets the same wind however many places there are.
func step_around(delta: float, around: Array) -> void:
	_clock += delta
	if _clock < TICK:
		return
	var waited := _clock
	_clock = 0.0
	var wind: float = clampf((clock.storm_wind - GALE) / (FULL - GALE), 0.0, 1.0)
	var blow: float = clampf((clock.storm_wind - SEED_FROM) / (FULL - SEED_FROM), 0.0, 1.0)
	if clock.season == clock.WINTER:
		blow = 0.0
	var ripe: bool = Trees.fruit_ripeness(clock.season, clock.season_part()) >= Trees.FRUIT_FALL_FROM
	if (wind <= 0.0 and blow <= 0.0 and not ripe) or around.is_empty():
		return
	var at: Vector3 = around[_who % around.size()]
	_who = (_who + 1) % around.size()
	if at == Vector3.INF:
		return
	last_at = at
	var side := 2 * REACH + 1
	var i := _next
	_next = (_next + 1) % (side * side)
	var key := WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL)) + Vector2i(i % side - REACH, i / side - REACH)
	var c = world.chunks.get(key)
	if c == null or not c.final:
		return
	# Each chunk comes round once in side * side ticks of its place.
	var day_share: float = clock.days(waited * side * side * around.size())
	var dir: Vector2 = clock.wind_dir()
	if ripe:
		_fruit_falls(key, day_share * (1.0 + (FRUIT_WIND - 1.0) * wind))
	if blow > 0.0:
		_sow(key, day_share * blow, dir)
	var days := day_share * wind
	if days <= 0.0:
		return
	wash_up(key, days)
	for col: Vector2i in world.tree_chunks.get(key, {}).keys():
		if rng.randf() < BRANCH_RATE * days:
			_break_branch(col, dir)
		elif rng.randf() < FELL_RATE * days * wind:
			_blow_down(col, dir)
	for cell: Vector3i in world.bushes_in(key.x << WorldData.SHIFT, key.y << WorldData.SHIFT):
		if rng.randf() < BERRY_RATE * days:
			actions.blow_berries(cell, true)


## Seeds blown over chunk `key` for `days` of a full wind: as many tries at random columns
## as SEED_RATE gives, and now and then a tree's seed (SAPLING_RATE).
func _sow(key: Vector2i, days: float, dir: Vector2) -> void:
	var tries := SEED_RATE * days * WorldData.CHUNK * WorldData.CHUNK
	var n := floori(tries) + (1 if rng.randf() < tries - floorf(tries) else 0)
	for i in n:
		actions.blow_seeds((key.x << WorldData.SHIFT) + rng.randi_range(0, WorldData.CHUNK - 1),
			(key.y << WorldData.SHIFT) + rng.randi_range(0, WorldData.CHUNK - 1), dir, SEED_REACH)
	for col: Vector2i in world.tree_chunks.get(key, {}).keys():
		if rng.randf() < SAPLING_RATE * days:
			actions.blow_tree_seed(col, dir, rng)


## Breaks a branch off the tree in `col`, to fall under it downwind of `dir`.
func _break_branch(col: Vector2i, dir: Vector2) -> void:
	var a := rng.randf() * TAU
	var off := Vector2(cos(a), sin(a)) * rng.randf_range(1.5, BRANCH_SPREAD) + dir * DOWNWIND
	var x := col.x + 0.5 + off.x
	var z := col.y + 0.5 + off.y
	var cx := floori(x)
	var cz := floori(z)
	# Not on a trunk, and not into open water.
	if world.log_col(cx, cz) != 0 or world.chunk_at(cx, cz) == null:
		return
	var y: int = world.surface_y(cx, cz)
	if y <= 0:
		return
	actions.blow_branch(col, Vector3(x, y, z) * CELL, rng.randf() * TAU)


## The ripe fruit falling off the fruit trees of chunk `key` in `days` (of a calm): each its
## species' `fruit_drop` a day, landing under its crown, not on a trunk or into water.
func _fruit_falls(key: Vector2i, days: float) -> void:
	for col: Vector2i in world.tree_chunks.get(key, {}).keys():
		var sp: int = world.trees.get(col, -1)
		if sp < 0 or sp >= Trees.SPECIES.size():
			continue
		var s: Dictionary = Trees.SPECIES[sp]
		if s.fruit == "" or s.fruit_drop <= 0.0 or rng.randf() >= s.fruit_drop * days:
			continue
		var a := rng.randf() * TAU
		var off := Vector2(cos(a), sin(a)) * rng.randf_range(0.8, FRUIT_SPREAD)
		var x := col.x + 0.5 + off.x
		var z := col.y + 0.5 + off.y
		var cx := floori(x)
		var cz := floori(z)
		if world.log_col(cx, cz) != 0 or world.chunk_at(cx, cz) == null:
			continue
		var y: int = world.surface_y(cx, cz)
		if y > 0:
			actions.drop_fruit(col, Vector3(x, y, z) * CELL, rng.randf() * TAU)


## Fells the tree in `col` downwind of `dir` when it is an old one standing (old_tree)
## off claimed land.
func _blow_down(col: Vector2i, dir: Vector2) -> void:
	var foot := []
	if not old_tree(world, col, foot):
		return
	var t = actions.get("territory")
	if t != null and not t.claim_at(Vector3i(col.x, foot[0], col.y)).is_empty():
		return
	actions.blow_down(col, dir)


## Whether the tree in column `col` of world `w` stands old enough for the wind to fell it:
## of the largest size of its species' looks (TreeLooks, size by size, a variant each in
## turn), its foot's level in `foot`.
static func old_tree(w, col: Vector2i, foot: Array = []) -> bool:
	var look := Growth.standing_look(w, col, foot)
	if look < 0:
		return false
	var p: Dictionary = Trees.SPECIES[w.trees[col]].pictures
	var variants: int = p.get("variants", TreeLooks.VARIANTS)
	return look / variants >= p.looks.size() / variants - 1


## The sea washes things up on the sandy shore of chunk `key` over `days` of a full wind:
## each column of the chunk is looked at once a day of it (a share of a look at random
## columns), and on a shore column (shore) each item that `washes_up` comes with that
## chance, to lie there its `washed_days` (WorldActions.wash_up).
func wash_up(key: Vector2i, days: float) -> void:
	var things := Items.washed_up()
	if things.is_empty():
		return
	var tries := days * WorldData.CHUNK * WorldData.CHUNK
	var n := floori(tries) + (1 if rng.randf() < tries - floorf(tries) else 0)
	for i in n:
		var x := (key.x << WorldData.SHIFT) + rng.randi_range(0, WorldData.CHUNK - 1)
		var z := (key.y << WorldData.SHIFT) + rng.randi_range(0, WorldData.CHUNK - 1)
		if not shore(world, x, z):
			continue
		for id: String in things:
			if rng.randf() < float(Items.get_item(id).washes_up):
				var at := Vector3(x + rng.randf_range(0.15, 0.85), world.surface_y(x, z), z + rng.randf_range(0.15, 0.85)) * CELL
				actions.wash_up(id, at, rng.randf() * TAU, WASH_MOST)


## Whether column x, z of world `w` is the sea's shore things wash up on: sand on top, at
## most WASH_LEVELS over the sea's level, with the sea's open water within WASH_REACH
## columns.
static func shore(w, x: int, z: int) -> bool:
	var y: int = w.surface_y(x, z)
	if y <= 0 or y - 1 > w.sea_level + WASH_LEVELS or Mat.BEACH < 0 or w.get_cell(x, y - 1, z) != Mat.BEACH:
		return false
	for dz in range(-WASH_REACH, WASH_REACH + 1):
		for dx in range(-WASH_REACH, WASH_REACH + 1):
			if w.surface_y(x + dx, z + dz) == -1 and (w.sea(x + dx, w.sea_level, z + dz) or w.sea(x + dx, w.sea_level - 1, z + dz)):
				return true
	return false
