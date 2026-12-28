extends "res://src/client/input/work/work_dig.gd"
## The fourth part of the lock on the action button (WorkLock): what grows and what swims. Plants (the setting
## `work_plants`): one picked or cut, the nearest that gives the same is next, found column by column in rings round the
## body, a little a frame; low grass, crops and what somebody sowed are left. Seeds (`work_seeds`): where a tree was felled
## one of the bag's trees is planted beside its stump, one of its own kind before any other. Fishing (`work_fish`): the
## line is cast to the place it was in, pulled out as a fish bites, and cast again, while there is bait.

const Plants := preload("res://src/shared/content/plants.gd")
const Grass := preload("res://src/shared/world/grass.gd")

## The farthest plant gone to, cells across the ground, and how many levels over and under the feet the ground there may
## be.
const PLANT_FAR := 24
const PLANT_OVER := 5
const PLANT_UNDER := 7
## The body goes this many cells from where the rings were begun before they are begun anew round it.
const RINGS_KEPT := 2
## The time a frame spends on looking for plants while the body works or walks, and while it waits for them, µs.
const AHEAD_USEC := 500
const WAITING_USEC := 2500
## With this many plants found no more are looked for ahead.
const FOUND_ENOUGH := 40
## What is cut is picked up this many cells round the body.
const CUT_FAR := 6.0
## How near the middle of a plant's ground the body comes to it, cells.
const BY_PLANT := 2.4
## A seed is planted this many columns round a stump at the most.
const SEED_FAR := 6
## Seconds a bite is felt before the line is pulled, the most one cast waits for it, and how many casts in a row come to
## nothing before the lock opens.
const BITE_FELT := 0.35
const CAST_MOST := 90.0
const CASTS := 3

## The plant gathered and what of use it gives, as a set of ids (what_of).
var _plant := ""
var _gives := {}
## The columns looked at for it (a set) and the ground it was found on (a set of cells), the middle of the rings, the ring
## looked at now and the place come to in it.
var _seen := {}
var _found := {}
var _rings_at := Vector2i.ZERO
var _ring := 0
var _at := 0
## The species (Trees) of the tree felled last, and whether a seed was planted by its stump.
var _felled := -1
var _sown := false
## Where the float lay last (world units), INF for wherever the body looks; the bait there was to begin with ("" for
## none); the fish pulled out last; how long a fish bites and the line lies there now, seconds; the casts that came to
## nothing.
var _float := Vector3.INF
var _bait := ""
var _catch := ""
var _bites := 0.0
var _lies := 0.0
var _casts := 0


func _leave() -> void:
	super()
	_float = Vector3.INF


# --- Plants -------------------------------------------------------------------------------


## The plant gathered with a cut or a pick on ground `cell`, `grew` what was on it: for the hand one that is picked before
## any other and tall grass last, for a tool that mows the other way round; "" for none that goes on (low grass, one out
## of season).
func _plant_of(cell: Vector3i, grew: Array) -> String:
	var hand: bool = game.controls.tool_record().tool == "hand"
	var best := ""
	var best_rank := 0
	for id: String in game.actions.in_season(grew, cell):
		if id == "" or id == Plants.TUFT:
			continue
		var rank := 2 if Plants.BY_ID[id].get("pick", false) else 0 if id == Plants.TALL else 1
		if not hand:
			rank = -rank
		if best == "" or rank > best_rank:
			best = id
			best_rank = rank
	return best


## What grew on ground `c` by itself, cut or not (Grass.plants_on leaves out what was cut).
func _grew(c: Vector3i) -> Array:
	var w = game.world
	var m: int = w.get_cell(c.x, c.y, c.z)
	if m == Mat.STONE:
		return [Plants.MOSS]
	if Mat.mow_to[m] < 0 or Mat.is_bed(m):
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c)
	var flat: bool = w.chunk_at(c.x, c.z).shapes[c.y * WorldData.LAYER + WorldData.col_of(c.x, c.z)] == 0
	return Grass.kinds(w, c.x, c.y, c.z, m, flat, rng).map(Grass.plant_of)


## The things plant `id` gives that it is gathered for: its seeds only when it gives nothing else.
static func what_of(id: String) -> Array:
	var gives: Array = Plants.BY_ID.get(id, {}).get("gives", {}).keys()
	var use := gives.filter(func(item: String) -> bool: return not Tools.use_of(item) in ["plant", "sow"])
	return use if not use.is_empty() else gives


func _begin_plants(plant: String) -> void:
	_plant = plant
	_gives = {}
	for id: String in what_of(plant):
		_gives[id] = true
	_seen = {}
	_found = {}
	_ring = 0
	_at = 0


## Whether plant `id` is gathered as the one begun with is.
func _like_it(id: String) -> bool:
	return id == _plant or id != Plants.TUFT and what_of(id).any(func(item: String) -> bool: return _gives.has(item))


## Whether a plant like the one begun with grows on ground `c`: of its own, in its season, for the hand's tool, in no snow.
func _grows(c: Vector3i) -> bool:
	var w = game.world
	var acts = game.actions
	if w.turf_at(c) != null or acts.crop_on(c) != "":
		return false
	var there: Array = Grass.plants_on(w, c.x, c.y, c.z).filter(_like_it)
	if there.is_empty() or acts.in_season(there, c).is_empty():
		return false
	var t: Dictionary = game.controls.tool_record()
	return acts.can_mow(c, t) and acts.snow_gathered(c, t) == ""


func _plant_fits(c: Vector3i) -> bool:
	return _round_home(c) and _grows(c) and _mine(c, "harvest")


## The ground of column `col` that something may grow on, near the level `y` of the feet; its y is -1 for none.
func _ground_near(col: Vector2i, y: int) -> Vector3i:
	var w = game.world
	var over: int = w.get_cell(col.x, y + PLANT_OVER, col.y)
	for i in range(y + PLANT_OVER - 1, maxi(y - PLANT_UNDER, 0) - 1, -1):
		var m: int = w.get_cell(col.x, i, col.y)
		if over == Mat.AIR and m != Mat.AIR and (Mat.mow_to[m] >= 0 or m == Mat.STONE):
			return Vector3i(col.x, i, col.y)
		over = m
	return Vector3i(col.x, -1, col.y)


## Column `at` of the square ring `ring` round 0, 0 (ring * 8 of them, one of ring 0).
static func ring_col(ring: int, at: int) -> Vector2i:
	if ring == 0:
		return Vector2i.ZERO
	var k := at % (2 * ring)
	match at / (2 * ring):
		0:
			return Vector2i(k - ring, -ring)
		1:
			return Vector2i(ring, k - ring)
		2:
			return Vector2i(ring - k, ring)
	return Vector2i(-ring, ring - k)


## A frame of the body at work or on its way: the next plants are looked for ahead, so it seldom waits for them.
func _look_ahead() -> void:
	if kind == PLANTS and _found.size() < FOUND_ENOUGH:
		_look_for_plants(AHEAD_USEC)


## Looks at the next columns round the body for plants like the one begun with, for `usec` µs.
func _look_for_plants(usec: int) -> void:
	var feet: Vector3i = game.character.feet()
	var off := (Vector2i(feet.x, feet.z) - _rings_at).abs()
	if maxi(off.x, off.y) > RINGS_KEPT:
		_rings_at = Vector2i(feet.x, feet.z)
		_ring = 0
		_at = 0
	var until := Time.get_ticks_usec() + usec
	while _ring <= PLANT_FAR and Time.get_ticks_usec() < until:
		var col := _rings_at + ring_col(_ring, _at)
		_at += 1
		if _at >= 8 * _ring:
			_ring += 1
			_at = 0
		if _seen.has(col):
			continue
		_seen[col] = true
		var c := _ground_near(col, feet.y)
		if c.y >= 0 and _grows(c):
			_found[c] = true


## The nearest plant found that is there still, null for none; [] while the rings have not come past it.
func _nearest_plant() -> Variant:
	var from: Vector3 = game.player.position / CELL
	while true:
		var best: Variant = null
		var best_way := float(PLANT_FAR)
		for c: Vector3i in _found:
			var way := WorkSearch.way_to(from, Vector3(c) + Vector3.UP)
			if way < best_way:
				best_way = way
				best = c
		if _ring <= PLANT_FAR and best_way > _ring - RINGS_KEPT - 1 and best_way > BY_PLANT:
			return []
		if best == null or _plant_fits(best):
			return best
		_found.erase(best)
	return null


## The next plant: one the hands reach where the body stands, then what was cut and lies about, then the nearest there is.
func _next_plant() -> void:
	_look_for_plants(WAITING_USEC)
	var cell: Variant = _nearest_plant()
	var found := cell is Vector3i
	if not found or not _by_plant(cell):
		_job = _fallen(_col(), CUT_FAR)
		if not _over.is_empty():
			_carry()
			return
		if not _job.is_empty():
			return
	if found:
		_job = {"what": "plant", "cell": cell, "at": _top_of(cell)}
	elif cell == null:
		open("[lock_no_plants]")


func _by_plant(cell: Vector3i) -> bool:
	return (game.player.position + BODY_MIDDLE).distance_to(_top_of(cell)) <= BY_PLANT * CELL


## The column the body stands in.
func _col() -> Vector2i:
	var feet: Vector3i = game.character.feet()
	return Vector2i(feet.x, feet.z)


## The middle of the top of ground `cell`, world units.
static func _top_of(cell: Vector3i) -> Vector3:
	return (Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL


# --- Seeds --------------------------------------------------------------------------------


## A seed of the bag to be planted beside the stump in column `col` of the tree felled last, {} for none, no place there or
## one planted by it already: of the tree's own kind, else (but not with `own`) the first there is.
func _seed_by(col: Vector2i, own := false) -> Dictionary:
	if _sown or not _wants("work_seeds"):
		return {}
	var seeds := {}
	var inv = game.character.inventory
	for s in inv.slots:
		if s != null and not s[0] in game.settings.bag_liked():
			var tree := WorldActions._seed_tree(Items.get_item(s[0]))
			if tree >= 0 and (tree == _felled or not seeds.has("any")):
				seeds["own" if tree == _felled else "any"] = s[0]
	for whose in ["own", "any"]:
		if not seeds.has(whose) or own and whose != "own":
			continue
		var cell: Variant = _seed_spot(col, Items.get_item(seeds[whose]))
		if cell != null:
			return {"what": "seed", "cell": cell, "at": _top_of(cell), "item": seeds[whose]}
	return {}


## The nearest ground to column `col` where tree seed `item` takes root, null for none within SEED_FAR.
func _seed_spot(col: Vector2i, item: Dictionary) -> Variant:
	var w = game.world
	var best: Variant = null
	var best_way := SEED_FAR + 0.5
	for z in range(col.y - SEED_FAR, col.y + SEED_FAR + 1):
		for x in range(col.x - SEED_FAR, col.x + SEED_FAR + 1):
			var way := Vector2(x - col.x, z - col.y).length()
			# (Trees grow in odd columns only, Growth's lattice.)
			if x & 1 == 0 or z & 1 == 0 or way >= best_way:
				continue
			var c := Vector3i(x, w.surface_y(x, z) - 1, z)
			if c.y >= 0 and not _skip.has(c) and game.actions.can_sow(item, c) and _mine(c, "build"):
				best_way = way
				best = c
	return best


## Plants the seed of the thing worked (_seed_by).
func _plant_seed() -> void:
	var c = game.controls
	game.net.request(Protocol.PLANT_AT, [_job.item, _job.cell])
	c.cooldown = maxf(c.cooldown, float(Items.get_item(_job.item).sow_swing))
	game.player.work("", c.cooldown, _job.at)


# --- Fishing ------------------------------------------------------------------------------


## Whether the rod in hand has a line in the water, or water before the body to cast it into.
func _can_fish() -> bool:
	var who = game.character
	var acts = game.actions
	if who.line_cast():
		return true
	if game.world.water_frozen:
		return acts.hole_near(who, Vector3.INF) != null
	return acts.water_ahead(who.position, Vector2(who.facing_step()).normalized(), maxi(2, who.tool().get("range", 0)), true).is_finite()


func _begin_fishing() -> void:
	var who = game.character
	_float = who.line
	_bait = Items.get_item(who.held()).get("ammo", "")
	if _bait != "" and who.inventory.count(_bait) == 0:
		_bait = ""
	_catch = ""
	_casts = 0
	_bites = 0.0
	_lies = 0.0


## Item `id` was pulled out of the water (Controls._did).
func caught(id: String) -> void:
	if not on or kind != FISH:
		return
	_catch = id
	_casts = 0
	count += 1
	changed.emit()


## A frame of fishing: the line is cast, a bite pulled out, and cast again.
func _fish(delta: float) -> void:
	var c = game.controls
	var who = game.character
	if not Tools.can_fish(c.tool_record()):
		open("[lock_no_rod]")
		return
	if c.cooldown > 0.0:
		return
	if who.line_cast():
		_float = who.line
		_lies += delta
		_bites = _bites + delta if who.bite else 0.0
		if _bites > BITE_FELT or _lies > CAST_MOST:
			_bites = 0.0
			_lies = 0.0
			c.act_in_front()
		return
	if _catch != "" and _takes_no_more(_catch):
		_over = {_catch: true}
		_carry()
		return
	if _bait != "" and who.inventory.count(_bait) == 0:
		open("[lock_no_bait]")
		return
	if _casts >= CASTS:
		open("[lock_no_bites]" if _float.is_finite() else "[lock_nothing_left]")
		return
	_casts += 1
	_lies = 0.0
	if _float.is_finite():
		c.dig_at(_cell_of(_float), Vector3i.UP)
	else:
		c.act_in_front()
