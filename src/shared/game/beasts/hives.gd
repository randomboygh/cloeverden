extends RefCounted
## Beehives (decision 210, backlog 2в.11): a thing set down whose item has `hive` is a store
## bees settle in and fill with honeycombs. Empty, in spring and summer, a swarm settles in it
## by itself on average in its item's `hive.settle` days where the flowers round it come to at
## least its `hive.bloom` (its `hive.bees`, the colony, put in a slot of it; a colony carried
## to another hive lives there). Settled, it fills with its `hive.comb`: `hive` a day in full
## bloom, by the bloom round it and the season's share (SEASON_BLOOM: none in winter), up to
## `hive.holds`; what is not yet a whole comb waits in the thing's `honey` (saved).
## The bloom (0..1, the thing's `bloom`, saved) is how much of the ground within its
## `hive.reach` cells feeds bees: the cells sampled every SAMPLE cells, each by the most
## `nectar` of the plants growing on it (Grass.plants_on), and the trees within that reach by
## their species' `nectar`, each as TREE_CELLS cells; FULL of the cells in flower is full
## bloom. It is measured anew once a game day, a few rows of samples a step (the phone is
## slow), and kept where the land round it is not in memory.
## One who takes from a settled hive outside winter without something that `calms_bees` in
## a hand (a smoker; a torch only burning) is stung at its `hive.sting` of the times, once in
## STING_GAP seconds at most: a little health and its `hive.stung` illness.
## The bees of a settled hive pollinate what grows within its `hive.reach` cells (backlog 2и.6):
## a bed reaped there gives its `hive.crop` share more, a fruit tree there gives its `hive.fruit`
## share more of each fruit shaken or fallen off it (pollen_at; the hives round each chunk are
## indexed at each look, so a reap or a fall looks only at a few).
## A rule of the server: it takes the one acting as `who` and tells what changed by its signals.

const Items := preload("res://src/shared/content/items.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Dice := preload("res://src/shared/game/dice.gd")

## The share of a hive's honey in each season (spring, summer, autumn, winter); a swarm
## settles only at the full share.
const SEASON_BLOOM := [1.0, 1.0, 0.25, 0.0]
## Seconds between two looks at the hives.
const EVERY := 2.0
## Cells between two samples of the ground; how many cells a tree in bloom counts for.
const SAMPLE := 2
const TREE_CELLS := 6.0
## The share of the sampled cells in flower (of nectar 1) that is full bloom.
const FULL := 0.25
## Game days a bloom measured holds before it is measured anew.
const BLOOM_DAYS := 1.0
## Rows of samples measured at each look (of 2 * reach / SAMPLE + 1).
const ROWS_A_LOOK := 4
## Health a sting takes; seconds before the same hive stings the same one again.
const STING_HURT := 4.0
const STING_GAP := 20.0

## A swarm settled in a hive: the thing (Placed).
signal settled(e: Dictionary)
## The bees of a hive stung `who`.
signal stung(who, e: Dictionary)

var world
var placed
var clock
var _wait := 0.0
## The clock's days at the last look (-1 before the first).
var _at := -1.0
var _rng := Dice.fresh()
## The bloom being measured: the thing, the row of samples next, the sum and count so far.
var _job := {}
## When each one was last stung at each hive: "who id|cell" -> seconds.
var _stings := {}
## The settled hives whose reach comes into each chunk: chunk key -> [hive things] (index_pollen).
var _pollen := {}


## Whether thing `e` is a beehive (its item's `hive`).
static func is_hive(e: Dictionary) -> bool:
	return e.get("items") != null and float(Items.get_item(e.get("item", "")).get("hive", {}).get("days", 0.0)) > 0.0


## Whether bees live in hive `e` (its item's `hive.bees` in it).
static func settled_in(e: Dictionary) -> bool:
	if not is_hive(e):
		return false
	var bees: String = Items.get_item(e.item).get("hive", {}).get("bees", "")
	return bees != "" and e.items.count(bees) > 0


## The hives over `seconds` of play (see the top): every EVERY seconds the days gone by
## since the last look go on each hive, and a few rows of the bloom of one are measured.
func step(seconds: float) -> void:
	_wait -= seconds
	if _wait > 0.0 or placed == null or clock == null:
		return
	_wait = EVERY
	index_pollen()
	var now: float = clock.now()
	var days := 0.0 if _at < 0.0 else maxf(now - _at, 0.0)
	_at = now
	_measure_some(now)
	if days <= 0.0:
		return
	var share: float = SEASON_BLOOM[clampi(clock.season, 0, SEASON_BLOOM.size() - 1)]
	for e: Dictionary in placed.hives:
		grow(e, days, share)


## `days` of the game go by on hive `e` in a season of `share` (SEASON_BLOOM): an empty one
## may be settled, a settled one fills with combs. True when something came into it.
func grow(e: Dictionary, days: float, share: float) -> bool:
	var rec := Items.get_item(e.item)
	var bloom := float(e.get("bloom", 0.0))
	if not settled_in(e):
		if share < 1.0 or bloom < float(rec.get("hive", {}).get("bloom", 0.0)) or rec.get("hive", {}).get("bees", "") == "":
			return false
		if _rng.randf() >= 1.0 - exp(-days / float(rec.get("hive", {}).get("settle", 1.0))):
			return false
		if e.items.add(rec.hive.bees, 1) < 1:
			return false
		settled.emit(e)
		return true
	var comb: String = rec.get("hive", {}).get("comb", "")
	var most := int(rec.get("hive", {}).get("holds", 4))
	if comb == "":
		return false
	var combs: int = e.items.count(comb)
	if combs >= most:
		e.honey = 0.0
		return false
	e.honey = float(e.get("honey", 0.0)) + days * float(rec.hive.days) * bloom * share
	var made := false
	while e.honey >= 1.0 and combs < most:
		if e.items.add(comb, 1) < 1:
			e.honey = 0.0
			break
		e.honey -= 1.0
		combs += 1
		made = true
	return made


## Indexes the settled hives that pollinate (their `hive.crop` or `hive.fruit`) by the chunks
## their `hive.reach` comes into (pollen_at).
func index_pollen() -> void:
	_pollen = {}
	if placed == null:
		return
	for e: Dictionary in placed.hives:
		var rec := Items.get_item(e.item)
		if not settled_in(e) or float(rec.get("hive", {}).get("crop", 0.0)) + float(rec.get("hive", {}).get("fruit", 0.0)) <= 0.0:
			continue
		var reach := int(rec.get("hive", {}).get("reach", 16))
		var c: Vector3i = e.cell
		var k0 := WorldData.chunk_key(c.x - reach, c.z - reach)
		var k1 := WorldData.chunk_key(c.x + reach, c.z + reach)
		for kz in range(k0.y, k1.y + 1):
			for kx in range(k0.x, k1.x + 1):
				var key := Vector2i(kx, kz)
				if not _pollen.has(key):
					_pollen[key] = []
				_pollen[key].append(e)


## How much more column `col` (x, z) gives for the bees of the hives round it (index_pollen):
## x the share more of a bed's harvest, y of a fruit tree's fruit, each the most of the settled
## hives within their `hive.reach`; zero where none is.
func pollen_at(col: Vector2i) -> Vector2:
	var most := Vector2.ZERO
	for e: Dictionary in _pollen.get(WorldData.chunk_key(col.x, col.y), []):
		var rec := Items.get_item(e.item)
		var reach := int(rec.get("hive", {}).get("reach", 16))
		var c: Vector3i = e.cell
		if (Vector2i(c.x, c.z) - col).length_squared() > reach * reach:
			continue
		most.x = maxf(most.x, float(rec.get("hive", {}).get("crop", 0.0)))
		most.y = maxf(most.y, float(rec.get("hive", {}).get("fruit", 0.0)))
	return most


## Measures some rows of the bloom of the hive whose bloom is the oldest (see the top).
func _measure_some(now: float) -> void:
	if _job.is_empty() or not placed.hives.has(_job.e):
		_job = {}
		for e: Dictionary in placed.hives:
			if now - float(e.get("bloom_at", -INF)) >= BLOOM_DAYS:
				var reach := int(Items.get_item(e.item).get("hive", {}).get("reach", 16))
				_job = {"e": e, "row": -reach, "sum": 0.0, "n": 0, "of": 0}
				break
	if _job.is_empty():
		return
	var e: Dictionary = _job.e
	var reach := int(Items.get_item(e.item).get("hive", {}).get("reach", 16))
	for k in ROWS_A_LOOK:
		if _job.row > reach:
			break
		_row(e, _job.row, reach, _job)
		_job.row += SAMPLE
	if _job.row <= reach:
		return
	# Half the land round it not in memory: the bloom it had holds.
	if _job.n * 2 >= _job.of:
		e.bloom = _bloom_of(e, reach, _job.sum, _job.n)
	e.bloom_at = now
	_job = {}


## The bloom round hive `e` measured at once (a test, a shot).
func measure(e: Dictionary) -> float:
	var reach := int(Items.get_item(e.item).get("hive", {}).get("reach", 16))
	var job := {"sum": 0.0, "n": 0, "of": 0}
	for dz in range(-reach, reach + 1, SAMPLE):
		_row(e, dz, reach, job)
	e.bloom = _bloom_of(e, reach, job.sum, job.n) if job.n > 0 else 0.0
	if clock != null:
		e.bloom_at = clock.now()
	return e.bloom


## Adds the samples of the row `dz` cells south of hive `e` within `reach` to `job`: "sum" the
## nectar, "n" the cells in memory, "of" all.
func _row(e: Dictionary, dz: int, reach: int, job: Dictionary) -> void:
	var c: Vector3i = e.cell
	for dx in range(-reach, reach + 1, SAMPLE):
		if dx * dx + dz * dz > reach * reach:
			continue
		job.of += 1
		var x := c.x + dx
		var z := c.z + dz
		if world.chunk_at(x, z) == null:
			continue
		job.n += 1
		var y: int = world.surface_y(x, z) - 1
		if y < 0:
			continue
		var best := 0.0
		for id in Grass.plants_on(world, x, y, z):
			best = maxf(best, nectar_of(str(id)))
		job.sum += best


## The bloom of hive `e`: `sum` the nectar of the `n` cells sampled within `reach`, with the
## trees standing there.
func _bloom_of(e: Dictionary, reach: int, sum: float, n: int) -> float:
	if n <= 0:
		return 0.0
	var c: Vector3i = e.cell
	var k0 := WorldData.chunk_key(c.x - reach, c.z - reach)
	var k1 := WorldData.chunk_key(c.x + reach, c.z + reach)
	var trees := 0.0
	for kz in range(k0.y, k1.y + 1):
		for kx in range(k0.x, k1.x + 1):
			for col: Vector2i in world.trees_in(Vector2i(kx, kz)):
				var d := col - Vector2i(c.x, c.z)
				if d.length_squared() > reach * reach:
					continue
				var species: int = world.tree_at(col)
				if species >= 0 and species < Trees.SPECIES.size():
					trees += float(Trees.SPECIES[species].get("nectar", 0.0))
	# The trees stand among the sampled cells: one sample stands for SAMPLE² cells.
	sum += trees * TREE_CELLS / float(SAMPLE * SAMPLE)
	return clampf(sum / (float(n) * FULL), 0.0, 1.0)


## How much plant `id` feeds bees (its `nectar`, 0 for none or one unknown).
static func nectar_of(id: String) -> float:
	return float(Plants.BY_ID.get(id, {}).get("nectar", 0.0))


## `who` takes from or puts into hive `e` (Requests): a settled one outside winter stings
## one with nothing that calms bees in a hand (see the top). True when stung.
func disturb(who, e: Dictionary) -> bool:
	if not settled_in(e) or clock == null or clock.season == clock.WINTER or calmed(who):
		return false
	var rec := Items.get_item(e.item)
	var key := "%d|%s" % [who.get_instance_id(), e.cell]
	var t := Time.get_ticks_msec() / 1000.0
	if t - float(_stings.get(key, -INF)) < STING_GAP:
		return false
	_stings[key] = t
	if _rng.randf() >= float(rec.get("hive", {}).get("sting", 0.0)):
		return false
	if "vitals" in who:
		who.vitals.wound(STING_HURT, "bees")
		var ill := Illnesses.get_record(rec.get("hive", {}).get("stung", ""))
		if not ill.is_empty():
			who.vitals.fall_ill(ill.id, float(ill.time), float(ill.hunger), float(ill.effort))
	who.say("[bees_stung]")
	stung.emit(who, e)
	return true


## Whether `who` holds something that keeps the bees calm: an item that `calms_bees`, a
## light among them only burning (Character.lights_held).
static func calmed(who) -> bool:
	var lit: Array = who.lights_held() if who.has_method("lights_held") else []
	for id: String in (who.in_hands() if who.has_method("in_hands") else [who.held()]):
		if id == "" or not Items.get_item(id).get("calms_bees", false):
			continue
		if Items.get_item(id).get("light", 0.0) <= 0.0 or lit.has(id):
			return true
	return false
