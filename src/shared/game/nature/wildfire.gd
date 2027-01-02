extends RefCounted
## Lightning and the forest fire (plan/backlog.md 2а.6). In a thunderstorm out of winter
## lightning strikes now and then near a player (STRIKES a day round each), most often the
## tallest tree near where it falls; a dry one catches fire (by dryness: the world's rain,
## how wet the ground is, the season, snow lying). A fire creeps from a burning column to
## the trees and the grass round it, most downwind and in a strong wind, and not at all in
## rain: grass burns GRASS_BURNS seconds and leaves scorched ground (ActionsNature.scorch,
## which grows back), a tree TREE_BURNS and burns down to its stump, charcoal and ash by it
## (ActionsNature.burn_tree); the tree lightning struck splits and falls. Rain puts the fire
## out, water, sand and stone stop it, and it keeps off claimed land and from anything the
## players built or set down (PROTECT cells round them). The cost stays bounded: at most
## MOST_BURNING columns burn at once, only within REACH of a player (farther they go out),
## and a fire spends itself after about MOST_BURNT trees. The burning columns are not
## saved: a fire is over in a game hour or two.
##
## The rules of what burning does are WorldActions' (burn_tree, scorch); this picks what
## catches and when, a tick at a time (TICK), and tells the clients through the actions'
## signals (fire_changed, struck).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const HeatLightning := preload("res://src/shared/game/nature/heat_lightning.gd")

const CELL := WorldData.CELL
## How far (world units) the light of one burning column reaches.
const LIGHT := 7.0
## What burns in a column: a standing tree or the grass on the ground.
const TREE := 0
const GRASS := 1
## Seconds between two ticks.
const TICK := 0.25
## Lightning strikes this many times a game day of a thunderstorm round each player, within
## STRIKE_REACH cells; it takes the tallest tree within STRIKE_TREE cells of where it falls.
const STRIKES := 40.0
const STRIKE_REACH := 28
const STRIKE_TREE := 6
## A struck tree catches fire with this chance at full dryness (see dryness).
const IGNITE := 0.9
## Seconds a column burns before it is burnt out.
const TREE_BURNS := 45.0
const GRASS_BURNS := 10.0
## A burning column sets each one round it alight with this chance a second at full dryness
## and no wind: grass the grass beside it (8 columns) and a tree's trunk next to it; a tree
## the trees within TREE_SPREAD cells (crowns touching) and the grass under it within
## UNDER cells.
const GRASS_TO_GRASS := 0.06
const GRASS_TO_TREE := 0.1
const TREE_TO_TREE := 0.05
const TREE_TO_GRASS := 0.05
const TREE_SPREAD := 5
const UNDER := 2
## Downwind a fire spreads up to (1 + WIND_PUSH × wind) times as fast, upwind as much
## slower (never under UPWIND_LEAST of it); `wind` is Clock.storm_wind over WIND_FULL.
const WIND_PUSH := 2.5
const WIND_FULL := 1.5
const UPWIND_LEAST := 0.1
## How dry each season leaves the woods (spring, summer, autumn, winter).
const SEASON_DRY := [0.4, 1.0, 0.7, 0.0]
## Rain this strong (Clock.rain) stops a fire spreading, and puts out grass at once and a
## tree after QUENCH seconds of it (a tree burnt half through by then still burns down).
const RAIN_STOPS := 0.35
const QUENCH := 12.0
## At most this many columns burn at once, only within REACH cells of a player.
const MOST_BURNING := 40
const REACH := 48
## A fire spreads slower the more it has burnt, not at all after MOST_BURNT: a tree burnt
## counts 1, grass GRASS_SPENT.
const MOST_BURNT := 120
const GRASS_SPENT := 0.25
## Nothing catches within PROTECT cells of a block the players built or a thing set down.
const PROTECT := 2

var world
var clock
var actions
## The things set down (Placed), kept PROTECT cells clear of the fire; null for none.
var placed
var rng := Dice.fresh()
## The columns burning: Vector2i(x, z) -> {kind, y (the level the flames stand on),
## burnt (seconds), wet (seconds of rain on it), struck (lightning set it)}.
var burning := {}
## Columns burnt out since the fire began (see MOST_BURNT); 0 again once none burns.
var spent := 0.0
var _clock := 0.0
## Which player lightning looks round next.
var _who := 0


func _init(w, c, a) -> void:
	world = w
	clock = c
	actions = a
	rng.seed = 9311


## How dry the woods are now, 0..1: the season's (SEASON_DRY), less for the ground's
## wetness, none in rain of RAIN_STOPS or more, nor with snow lying.
func dryness() -> float:
	if clock.rain >= RAIN_STOPS or clock.snow > 0.2:
		return 0.0
	return SEASON_DRY[clock.season] * (1.0 - clock.wet) * (1.0 - clock.rain / RAIN_STOPS)


## Runs lightning and the fires for `delta` seconds round the world points `around` (the
## players).
func step_around(delta: float, around: Array) -> void:
	_clock += delta
	if _clock < TICK:
		return
	var waited := _clock
	_clock = 0.0
	if not around.is_empty() and float(clock.WEATHERS[clock.weather].get("lightning", 0.0)) > 0.0 \
			and clock.season != clock.WINTER:
		var at: Vector3 = around[_who % around.size()]
		_who = (_who + 1) % around.size()
		# (None where the storm's front has not come yet: there it only flashes from afar.)
		if at != Vector3.INF and not HeatLightning.waits(clock, at) and rng.randf() < STRIKES * clock.days(waited * around.size()):
			strike_near(Vector2i(floori(at.x / CELL), floori(at.z / CELL)))
	if not burning.is_empty():
		_burn(waited, around)


## Lightning falls at a random spot within STRIKE_REACH of column `near`: on the tallest
## tree within STRIKE_TREE of it (which may catch fire), else on the ground there. Returns
## the point struck (world units), INF when the land there is not made.
func strike_near(near: Vector2i) -> Vector3:
	var spot := near + Vector2i(rng.randi_range(-STRIKE_REACH, STRIKE_REACH), rng.randi_range(-STRIKE_REACH, STRIKE_REACH))
	var c = world.chunk_at(spot.x, spot.y)
	if c == null or not c.final:
		return Vector3.INF
	var best := Vector2i.ZERO
	var best_top := -1
	for z in range(spot.y - STRIKE_TREE, spot.y + STRIKE_TREE + 1):
		for x in range(spot.x - STRIKE_TREE, spot.x + STRIKE_TREE + 1):
			var col := Vector2i(x, z)
			if not world.trees.has(col) or Growth.standing_look(world, col) < 0:
				continue
			var top := WorldData.top_level(world.log_col(x, z) | world.leaf_col(x, z))
			if top > best_top:
				best_top = top
				best = col
	if best_top < 0:
		var y: int = world.surface_y(spot.x, spot.y)
		var at := Vector3(spot.x + 0.5, maxi(y, 0), spot.y + 0.5) * CELL
		actions.struck.emit(at)
		return at
	var at := Vector3(best.x + 0.5, best_top + 1, best.y + 0.5) * CELL
	actions.struck.emit(at)
	if rng.randf() < IGNITE * maxf(dryness(), 0.3):
		ignite(best, true)
	return at


## Sets column `col` alight when something there burns (a standing tree, else grass on
## top) and nothing keeps the fire off (see may_burn); `struck`: lightning did it, which
## no rule but the weather keeps off. True if it caught.
func ignite(col: Vector2i, struck := false) -> bool:
	if burning.has(col) or burning.size() >= MOST_BURNING:
		return false
	var kind := TREE
	var foot := []
	var y := 0
	if world.trees.has(col) and Growth.standing_look(world, col, foot) >= 0:
		y = foot[0]
	else:
		kind = GRASS
		y = world.surface_y(col.x, col.y)
		if y <= 0 or not _grassy(col, y - 1):
			return false
	if not may_burn(col, y):
		return false
	burning[col] = {"kind": kind, "y": y, "burnt": 0.0, "wet": 0.0, "struck": struck}
	actions.fire_changed.emit(col, [kind, y, struck])
	return true


## Whether the natural ground at level `y` of column `col` is grass (any material with a
## `scorch`) open to the air.
func _grassy(col: Vector2i, y: int) -> bool:
	var m: int = world.get_cell(col.x, y, col.y)
	return m >= 0 and m < Mat.scorch_to.size() and Mat.scorch_to[m] >= 0 and world.is_natural(col.x, y, col.y) \
		and world.get_cell(col.x, y + 1, col.y) != Mat.WATER


## Whether fire may take column `col` with its flames at level `y`: off claimed land, no
## water beside it, and nothing the players built or set down within PROTECT cells (a
## tree's trunk and crown are not built, whoever planted it).
func may_burn(col: Vector2i, y: int) -> bool:
	var t = actions.get("territory")
	if t != null and not t.claim_at(Vector3i(col.x, y, col.y)).is_empty():
		return false
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if world.surface_y(col.x + d.x, col.y + d.y) == -1:
			return false
	if placed != null and not placed.near(col - Vector2i(PROTECT, PROTECT), col + Vector2i(PROTECT, PROTECT)).is_empty():
		return false
	for z in range(col.y - PROTECT, col.y + PROTECT + 1):
		for x in range(col.x - PROTECT, col.x + PROTECT + 1):
			for yy in range(y - 1, y + 3):
				if world.is_solid(x, yy, z) and not world.is_natural(x, yy, z) and not _wood(world.get_cell(x, yy, z)):
					return false
	return true


## Whether material `m` is a tree's own (its trunk, its crown), which a tree that grew
## from a seed holds as no natural cells.
static func _wood(m: int) -> bool:
	return m == Mat.LOG or m == Mat.LEAVES


## The fires burn `delta` seconds: each column spreads to those round it, burns out, or goes
## out in the rain or far from every player.
func _burn(delta: float, around: Array) -> void:
	var dry := dryness() * maxf(0.0, 1.0 - spent / MOST_BURNT)
	var wind := clampf(clock.storm_wind / WIND_FULL, 0.0, 1.0)
	var dir: Vector2 = clock.wind_dir()
	var raining: bool = clock.rain >= RAIN_STOPS
	for col: Vector2i in burning.keys():
		var f: Dictionary = burning[col]
		if not _near(col, around) or world.chunk_at(col.x, col.y) == null:
			_out(col)
			continue
		f.burnt += delta
		if raining:
			f.wet += delta
			if f.kind == GRASS or f.wet >= QUENCH and f.burnt < TREE_BURNS * 0.5:
				_out(col)
				continue
		if f.burnt >= (TREE_BURNS if f.kind == TREE else GRASS_BURNS):
			_burn_out(col, f, dir)
			continue
		if dry > 0.0:
			_spread(col, f, delta * dry, wind, dir)
	if burning.is_empty():
		spent = 0.0


## Column `col` burning as `f` sets those round it alight over `share` seconds of full
## dryness (see the top's rates), by the wind (`wind` 0..1 toward `dir`).
func _spread(col: Vector2i, f: Dictionary, share: float, wind: float, dir: Vector2) -> void:
	if f.kind == GRASS:
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dz == 0:
					continue
				var to := col + Vector2i(dx, dz)
				var rate := GRASS_TO_TREE if world.trees.has(to) else GRASS_TO_GRASS
				_try(to, rate * share * _pushed(Vector2(dx, dz), wind, dir))
		return
	for dz in range(-TREE_SPREAD, TREE_SPREAD + 1):
		for dx in range(-TREE_SPREAD, TREE_SPREAD + 1):
			var to := col + Vector2i(dx, dz)
			if (dx != 0 or dz != 0) and world.trees.has(to) and dx * dx + dz * dz <= TREE_SPREAD * TREE_SPREAD:
				_try(to, TREE_TO_TREE * share * _pushed(Vector2(dx, dz), wind, dir))
	for dz in range(-UNDER, UNDER + 1):
		for dx in range(-UNDER, UNDER + 1):
			if dx != 0 or dz != 0:
				_try(col + Vector2i(dx, dz), TREE_TO_GRASS * share * _pushed(Vector2(dx, dz), wind, dir))


## The wind's push on a fire spreading the way `way` (see WIND_PUSH).
static func _pushed(way: Vector2, wind: float, dir: Vector2) -> float:
	return maxf(UPWIND_LEAST, 1.0 + WIND_PUSH * wind * way.normalized().dot(dir))


## Sets column `col` alight with chance `chance` (unless it burns already).
func _try(col: Vector2i, chance: float) -> void:
	if not burning.has(col) and rng.randf() < chance:
		ignite(col)


## Column `col` burning as `f` has burnt out: its tree burns down (the one lightning struck
## splits and falls toward `dir`), its grass is scorched.
func _burn_out(col: Vector2i, f: Dictionary, dir: Vector2) -> void:
	_out(col)
	spent += 1.0 if f.kind == TREE else GRASS_SPENT
	if f.kind == TREE:
		var a := rng.randf() * TAU
		actions.burn_tree(col, dir if dir.length() > 0.1 else Vector2(cos(a), sin(a)), f.struck)
		actions.scorch(col)
	else:
		actions.scorch(col)


## Column `col` no longer burns.
func _out(col: Vector2i) -> void:
	burning.erase(col)
	actions.fire_changed.emit(col, [])


## The benchmark's fire (Cheats «wildfire»): the `trees` standing trees nearest column
## `near` set alight, then the grass nearest it, till as many burn as may at once
## (MOST_BURNING), all within `reach` cells; `near` and the eight columns round it are kept
## clear (a body in a burning column is thrown back, Character._touch_wildfire). Returns
## how many burn.
func light_round(near: Vector2i, trees: int, reach: int) -> int:
	var standing := []
	var ground := []
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var far := dx * dx + dz * dz
			if far <= 2 or far > reach * reach:
				continue
			var col := near + Vector2i(dx, dz)
			if not world.trees.has(col):
				ground.append([far, col])
			elif Growth.standing_look(world, col) >= 0:
				standing.append([far, col])
	standing.sort_custom(_nearer)
	ground.sort_custom(_nearer)
	var lit := 0
	for t: Array in standing:
		if lit >= trees:
			break
		if ignite(t[1]):
			lit += 1
	for g: Array in ground:
		if burning.size() >= MOST_BURNING:
			break
		ignite(g[1])
	return burning.size()


## How many trees stand within `reach` columns of `near` each way.
func standing_round(near: Vector2i, reach: int) -> int:
	var out := 0
	for z in range(near.y - reach, near.y + reach + 1):
		for x in range(near.x - reach, near.x + reach + 1):
			out += int(world.trees.has(Vector2i(x, z)))
	return out


static func _nearer(a: Array, b: Array) -> bool:
	return a[0] < b[0]


## Holds the fire as it burns: nothing more catches (as if it had burnt all a fire burns,
## MOST_BURNT) and nothing burns out; rain and being far from every player still put it
## out (the benchmark's fire, Cheats «wildfire»; the shots').
func hold() -> void:
	spent = MOST_BURNT
	for f: Dictionary in burning.values():
		f.burnt = -INF


## Every burning column goes out at once, nothing burnt (the benchmark's fire after its
## case, Cheats «wildfire»).
func put_out() -> void:
	for col: Vector2i in burning.keys():
		_out(col)
	spent = 0.0


## Whether column `col` is within REACH of one of the players at `around`.
static func _near(col: Vector2i, around: Array) -> bool:
	for p: Vector3 in around:
		if p != Vector3.INF and Vector2(p.x / CELL - col.x, p.z / CELL - col.y).length_squared() <= REACH * REACH:
			return true
	return false


## The burning columns as the clients are told of them on joining: [[col, [kind, y,
## struck]], …].
func to_list() -> Array:
	var out := []
	for col: Vector2i in burning:
		var f: Dictionary = burning[col]
		out.append([col, [f.kind, f.y, f.struck]])
	return out
