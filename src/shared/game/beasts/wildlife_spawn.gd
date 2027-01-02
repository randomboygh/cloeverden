extends "res://src/shared/game/beasts/wildlife_herds.gd"
## Wildlife, where the animals come from: each chunk made gets its own, the eaten come
## back out of sight, those whose ground is forgotten go; and the tamed ones, which are
## kept by their owners, bred and let go.

const Tack := preload("res://src/shared/game/beasts/tack.gd")
const Companions := preload("res://src/shared/game/beasts/companions.gd")
const Dogs := preload("res://src/shared/game/beasts/dogs.gd")

## How near its owner a tamed one following keeps, and how far from where it was told to
## stay it wanders, in world units.
const TAME_FOLLOW := 1.2
## How near (world units) the spot it is to root at an animal is there.
const ROOTS_AT := 0.35
const TAME_ROAM := 2.5
## Seconds between two looks of one on a way with corners (WayIn) at where it goes: often, so it does not stop at each.
const WAY_THINK := 0.15
## How many times one called from out of sight looks for a place (come): the first cell not in memory ends a try.
const COME_TRIES := 4
## The longest owner's name kept with a tame one.
const NAME_MOST := 24
## Fresh water's land is looked for in rings this far round its column, in cells, and these ways (in halves of a ring).
const SHORE_RINGS: Array[int] = [6, 12, 20, 32, 48, 72]
const SHORE_WAYS: Array[Vector2i] = [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2), Vector2i(1, 1),
	Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]


## Gives the chunks made so far their animals; more come as more is made.
func start(seed_value: int) -> void:
	rng.seed = seed_value
	_started = true
	add_tamed(_kept_tame)
	_kept_tame = []
	_settle_new()


## Whether chunk `key` is made to the end (its trees too), so its animals can come.
func _made(key: Vector2i) -> bool:
	if gen != null and "stages" in gen:
		return gen.stages.get(key, 0) >= gen.SHAPED
	return world.chunks.has(key)


## Gives each chunk made within ROAM of the people that has none yet its animals
## (_populate_chunk), and forgets the chunks no longer kept (their animals went with them, see
## _leave), so a chunk made again gets them again.
## At most `most` chunks are given theirs in a call, the nearest first; true when some
## were left for the next (update then calls again in the next frame, not a second later:
## after a teleport or a respawn some hundred chunks come at once, not in one frame).
func _settle_new(most := 1 << 30) -> bool:
	for key: Vector2i in _settled.keys():
		if not world.chunks.has(key):
			_settled.erase(key)
	var r := ceili(float(SPAWN_REACH) / WorldData.CHUNK)
	for who in people:
		var c := Vector2i(floori(who.position.x / CELL), floori(who.position.z / CELL)) / WorldData.CHUNK
		for ring in r + 1:
			for kz in range(c.y - ring, c.y + ring + 1):
				for kx in range(c.x - ring, c.x + ring + 1):
					if maxi(absi(kx - c.x), absi(kz - c.y)) != ring:
						continue
					var key := Vector2i(kx, kz)
					if not _settled.has(key) and _made(key):
						if most <= 0:
							return true
						most -= 1
						_populate_chunk(key)
	return false


## The animals of chunk `key`: of each kind as many as its `count` (wanted) on the
## chunk's share of it (_share) and its district's share about (present), the fraction rolled, in flocks of its size, anywhere
## on the chunk where it lives, not at the people's feet (START_AWAY).
func _populate_chunk(key: Vector2i) -> void:
	var biomes := _chunk_biomes(key)
	var waters := _chunk_biomes(key, true)
	var water := -1.0
	var shares := {}
	_settled[key] = shares
	var cells := Rect2i(key * WorldData.CHUNK, Vector2i(WorldData.CHUNK, WorldData.CHUNK))
	for kind: String in _kinds_in(biomes, waters, _halls_here()):
		var swims: bool = AiRules.SPECIES[kind].swims
		var share := _biome_share(kind, waters if swims else biomes) / ROAM_CHUNKS
		if under_ice_swimmer(AiRules.SPECIES[kind]) and not AiRules.CAVERS.has(kind):
			# A fish's count lives on the water (FISH_WATER_CHUNKS), not on the land.
			if water < 0.0:
				water = _water_share(key)
			share *= water * ROAM_CHUNKS / FISH_WATER_CHUNKS
		if share <= 0.0:
			continue
		shares[kind] = share
		if AiRules.ESCORTS.has(kind):
			# It comes with the flocks of another kind.
			continue
		var flock: Array = AiRules.SPECIES[kind].flock
		var groups := wanted(kind) * share * present(kind, district_of_chunk(key)) / maxf(1.0, (flock[0] + flock[1]) * 0.5)
		var n := floori(groups) + (1 if rng.randf() < groups - floorf(groups) else 0)
		for i in _families(kind, key, n, groups):
			_spawn_group(kind, 1 << 20, cells, START_AWAY)


## The kinds that may come into a chunk of the land `biomes` and the waters `waters`, in the order they are read in: those
## that live or stray there, and with `halls` every kind of the caves. Worked out once for each set of biomes: a
## hundred kinds asked one by one took most of a chunk's settling (2026-12-29).
func _kinds_in(biomes: Array, waters: Array, halls: bool) -> Array:
	var land := _set_of(biomes)
	var wet := _set_of(waters)
	var at := [land, wet, halls]
	if _kinds_by_land.has(at):
		return _kinds_by_land[at]
	var out := []
	for kind: String in AiRules.SPECIES:
		if kind == AiRules.HUMAN or AiRules.BORN.has(kind):
			continue
		var spec: Dictionary = AiRules.SPECIES[kind]
		var there := wet if spec.swims else land
		if halls if AiRules.CAVERS.has(kind) else there.is_empty() or there.any(func(b: int) -> bool: return lives_in(spec, b) > 0.0):
			out.append(kind)
	_kinds_by_land[at] = out
	return out


## The biomes of list `biomes`, each once, in order.
static func _set_of(biomes: Array) -> Array:
	var out := []
	for b: int in biomes:
		if b not in out:
			out.append(b)
	out.sort()
	return out


## Whether there is a hall of a cave in the chunk being settled (WildlifeCaves).
func _halls_here() -> bool:
	return false


## How many groups of `kind` come into chunk `key`, which is to have `groups` and where the dice say `n`: those with homes go by
## the land, not by the dice (WildlifeHomes).
func _families(_kind: String, _key: Vector2i, n: int, _groups: float) -> int:
	return n


## The share of chunk `key` that is water a fish can live in (at least two cells deep,
## as _spawn asks), looked at on every WATER_STEP-th column each way: the sea's counts
## FISH_SEA of a lake's or a river's, and a chunk with some of those at least
## FISH_WATER_LEAST.
func _water_share(key: Vector2i) -> float:
	var inland := 0
	var sea := 0
	var all := 0
	for j in range(WATER_STEP / 2, WorldData.CHUNK, WATER_STEP):
		for i in range(WATER_STEP / 2, WorldData.CHUNK, WATER_STEP):
			var x := key.x * WorldData.CHUNK + i
			var z := key.y * WorldData.CHUNK + j
			all += 1
			var top := WorldData.top_level(world.water_col(x, z))
			if top < 1 or world.get_cell(x, top - 1, z) != Mat.WATER:
				continue
			if world.sea(x, top, z):
				sea += 1
			else:
				inland += 1
	var share := (inland + sea * FISH_SEA) / maxf(1.0, all)
	if inland >= FISH_WATER_SEEN:
		share = maxf(share, FISH_WATER_LEAST)
	return share


## The biomes at BIOME_SAMPLES × BIOME_SAMPLES points of chunk `key`, for a swimmer (`wet`) those
## of its waters (water_biome); empty without a layout.
func _chunk_biomes(key: Vector2i, wet := false) -> Array:
	var out := []
	if gen == null:
		return out
	var step := WorldData.CHUNK / BIOME_SAMPLES
	for j in BIOME_SAMPLES:
		for i in BIOME_SAMPLES:
			var x := key.x * WorldData.CHUNK + i * step + step / 2
			var z := key.y * WorldData.CHUNK + j * step + step / 2
			out.append(water_biome(x, z) if wet else gen.biome_of(x, z))
	return out


## The biome (an index of Biomes) of column x, z for what lives in its water: the sea's is the column's own, a lake's or
## a river's that of the nearest land, NONE with none near. The layout names every open water the sea and its banks the
## beach, so a beach counts only where no other land lies round. A dry column's is its own.
func water_biome(x: int, z: int) -> int:
	var b: int = gen.biome_of(x, z)
	if b != Biomes.SEA and b != Biomes.BEACH:
		return b
	var kept := world.chunk_at(x, z) != null
	if kept:
		var top := WorldData.top_level(world.water_col(x, z))
		if top < 0 or world.sea(x, top, z):
			return b
	else:
		var lay: Dictionary = gen.lay_out(x, z, 1, 1)
		if lay.water[0] < 0 or lay.feature[0] == gen.OCEAN:
			return b
	var beach := Biomes.NONE
	for r: int in SHORE_RINGS:
		for way: Vector2i in SHORE_WAYS:
			var at := Vector2i(x, z) + way * r / 2
			# By kept water only the land kept is asked: laying out a column is dear.
			var land: int = world.biome_at(at.x, at.y) if kept else gen.biome_of(at.x, at.y)
			if land == Biomes.NONE or Biomes.where(land) == "sea":
				continue
			if Biomes.where(land) != "beach":
				return land
			beach = land
	return beach


## The share of `biomes` (see _chunk_biomes) that are the biomes of `kind`: 1 for a
## kind of any biome or without a layout; those it only strays to count less (lives_in).
func _biome_share(kind: String, biomes: Array) -> float:
	var spec: Dictionary = AiRules.SPECIES[kind]
	if spec.biomes.is_empty() or biomes.is_empty():
		return 1.0
	if biomes.count(biomes[0]) == biomes.size():
		# One biome all over, as most chunks are: asked once.
		return lives_in(spec, biomes[0])
	var sum := 0.0
	for b: int in biomes:
		sum += lives_in(spec, b)
	return sum / biomes.size()


## Makes up for the eaten around each of the people: a kind short of what the chunks
## settled within ROAM hold of it (their shares of its `count` times their districts'
## shares about, WildlifeHerds.present: a district hunted out stays so; fewer while the
## puddles dry for one that comes after rain) by more than REFILL_SLACK gets new ones
## out of sight on the ground made there; one over by as much loses those no one sees.
## All at once here; update notes one of the people a frame and does a kind or two a frame (_plan_refill_of,
## _refill_some): one kind's tries at places can take milliseconds (4-5 ms on CI for the whole), and eight players far
## apart noted in one frame took 45-140 ms of it every RESPAWN_EVERY (2027-01-01).
func _refill() -> void:
	_plan_refill()
	_refill_some(1 << 30)


## Notes what _refill_some is to do: for each of the people each kind the chunks around
## them hold a share of, with where.
func _plan_refill() -> void:
	_refills.clear()
	for who in people:
		_plan_refill_of(who)


## Notes it for one of the people, `who`.
func _plan_refill_of(who) -> void:
	var around: Vector3 = who.position
	var c := Vector2i(floori(around.x / CELL), floori(around.z / CELL))
	var lo := (c - Vector2i(SPAWN_REACH, SPAWN_REACH)) / WorldData.CHUNK
	var hi := (c + Vector2i(SPAWN_REACH, SPAWN_REACH)) / WorldData.CHUNK
	# By district first: how many of a kind are about in one (present) is asked once, not for every chunk of it.
	var districts := {}
	for kz in range(lo.y, hi.y + 1):
		for kx in range(lo.x, hi.x + 1):
			var of: Variant = _settled.get(Vector2i(kx, kz))
			if of == null:
				continue
			var d := district_of_chunk(Vector2i(kx, kz))
			if not districts.has(d):
				districts[d] = {}
			var sums: Dictionary = districts[d]
			for kind: String in of:
				sums[kind] = sums.get(kind, 0.0) + of[kind]
	var shares := {}
	for d: Vector2i in districts:
		for kind: String in districts[d]:
			shares[kind] = shares.get(kind, 0.0) + districts[d][kind] * present(kind, d)
	var cells := Rect2i(c - Vector2i(SPAWN_REACH, SPAWN_REACH), Vector2i(SPAWN_REACH, SPAWN_REACH) * 2 + Vector2i.ONE)
	for kind: String in shares:
		_refills.append([kind, shares[kind], around, cells])


## Does up to `most` of what _plan_refill noted: a kind short around one of the people
## gets new ones, one over loses some.
func _refill_some(most: int) -> void:
	while most > 0 and not _refills.is_empty():
		most -= 1
		var job: Array = _refills.pop_back()
		var kind: String = job[0]
		if not AiRules.SPECIES.has(kind):
			continue
		var around: Vector3 = job[2]
		var cells: Rect2i = job[3]
		var want: float = wanted(kind) * job[1]
		var have := _count_near(kind, around)
		# A flock comes whole (_populate_chunk rolls it by the fraction), so the slack
		# is at least its size: a herd of five is no surplus where one is wanted.
		var slack := maxf(REFILL_SLACK, float(AiRules.SPECIES[kind].flock[1]))
		if have > want + slack:
			_thin(kind, have - ceili(want), around)
			continue
		if AiRules.ESCORTS.has(kind):
			continue
		for i in floori(want - slack) - have:
			var n := animals.size()
			_spawn_group(kind, floori(want) - have, cells, NEAR)
			have += animals.size() - n
			if have >= floori(want):
				break


## The animals of `kind` within ROAM of `around` (on the ground: in cells, each way), but those a run brought (step_runs).
func _count_near(kind: String, around: Vector3) -> int:
	var n := 0
	for a in animals:
		if a.kind == kind and a.owner < 0 and a.run == "" and _within(a.pos, around, ROAM):
			n += 1
	return n


## Takes out the animals no one looks at whose ground is no longer kept (forgotten far
## from the people, Session.DROP): they went with it, and come again with it.
func _leave() -> void:
	for a in animals.duplicate():
		if not a.near and a.owner < 0 and a.flock == 0 and world.chunk_at(floori(a.pos.x / CELL), floori(a.pos.z / CELL)) == null:
			_remove(a)


## Takes up to `n` of `kind` within ROAM of `around` out of the world, those no one
## looks at (they hid away); those of a run go by its own rule (_let_go).
func _thin(kind: String, n: int, around: Vector3) -> void:
	for a in animals.duplicate():
		if n <= 0:
			return
		if a.kind == kind and not a.near and a.owner < 0 and a.run == "" and a.den == null and _within(a.pos, around, ROAM):
			_remove(a)
			n -= 1


## A tamed animal safe from threats: it follows its owner (one of the people with its
## number), or wanders a little round where it was told to stay; with its owner not
## here it stays where it is.
func _keep_by_owner(a: Animal) -> void:
	a.state = "wander"
	a.cause = "owner"
	if a.going.is_finite():
		# To its feeder, its water, its nest, its coop or its fold (Yard).
		a.cause = "yard"
		var to: Vector3 = a.going
		if a.home_way != null and a.home_way.place == a.going:
			a.think = WAY_THINK
			to = a.home_way.next(a.pos, a.going)
			if not a.home_way.place.is_finite():
				# Something stands in the way now: another one is looked for.
				a.going = Vector3.INF
		a.target = Vector3(to.x, a.pos.y, to.z)
		return
	if a.digs.is_finite():
		# To what it smells under the ground, and at it (Rooting).
		a.cause = "root"
		a.target = Vector3(a.digs.x, a.pos.y, a.digs.z)
		if Vector2(a.digs.x - a.pos.x, a.digs.z - a.pos.z).length() < ROOTS_AT:
			a.state = "root"
			a.target = a.pos
		return
	if a.idle > 0.0:
		return
	if a.stay.is_finite():
		if Tack.draws(a):
			# In the shafts it stands where it was left.
			a.target = a.pos
			return
		if a.pos.distance_to(a.target) < 0.3 or a.target.distance_to(a.stay) > TAME_ROAM:
			if rng.randf() < 0.4:
				a.idle = rng.randf_range(LINGER.x, LINGER.y)
				return
			a.target = roomy(a, a.stay + Vector3(rng.randf_range(-TAME_ROAM, TAME_ROAM), 0.0, rng.randf_range(-TAME_ROAM, TAME_ROAM)))
		return
	var owner: Variant = owner_of(a)
	if owner == null:
		a.stay = a.pos
		a.target = a.pos
		return
	var at: Vector3 = owner.position
	if Vector2(at.x - a.pos.x, at.z - a.pos.z).length() > TAME_FOLLOW:
		var off := Vector2(a.pos.x - at.x, a.pos.z - at.z).normalized() * TAME_FOLLOW * 0.7
		a.target = Vector3(at.x + off.x, a.pos.y, at.z + off.y)
	else:
		a.target = a.pos


## The tamed animals as plain data for a save (JSON: numbers only): {kind, at: [x, y, z],
## tint, owner, stay: [x, y, z] or null (it follows), fed: when it last ate from a hand or a feeder,
## shorn: when it was last shorn or milked, name: its owner's, bond: Bonds.to_data}; a kept one (Yard) also {food, drink: the days of each it
## carries, stroked: when it was last stroked, land: [the share of the land round it that feeds
## it, open water there], good: the days it was well kept} and, when so, {hungry: the days it had nothing to eat, due: an
## egg waits to be laid, rough: it slept in the open, dung: its droppings not left yet, bears: the days it carried its next
## young one, brood: [x, y, z, days] the nest it broods in, coop: [x, y, z] the coop it is in}; one that is ridden what it wears
## and its strength (Tack.to_data); a bird that keeps its owner company its errand (Companions.to_data), a dog its wounds
## (Dogs.to_data), one that roots {rooted: when it last dug a thing up}.
func tamed_list() -> Array:
	var out := []
	for a: Animal in animals + housed:
		if a.owner >= 0:
			var t := {"kind": a.kind, "at": [a.pos.x, a.pos.y, a.pos.z], "tint": a.tint, "owner": a.owner,
				"stay": [a.stay.x, a.stay.y, a.stay.z] if a.stay.is_finite() else null,
				"fed": maxf(a.fed_at, -1.0), "shorn": a.shorn_at, "bond": Bonds.to_data(a)}
			if a.rider != 0 or a.drive != null and a.drive.dog != a:
				# It waits where its rider left it, or where it was on its way home before a dog.
				t.stay = t.at
			if a.owner_name != "":
				t.name = a.owner_name
			if float(AiRules.SPECIES[a.kind].get("eats", 0.0)) > 0.0:
				t.merge({"food": a.food, "drink": a.drink, "stroked": maxf(a.stroked_at, -1.0),
					"land": [a.pasture, 1 if a.by_water else 0], "good": a.good})
				if a.hungry > 0.0:
					t.hungry = a.hungry
				if a.due:
					t.due = 1
				if a.rough:
					t.rough = 1
				if a.dung > 0.0:
					t.dung = a.dung
				if a.bears > 0.0:
					t.bears = a.bears
				if a.brood != null:
					t.brood = [a.brood.x, a.brood.y, a.brood.z, a.brooded]
				if a.coop != null:
					t.coop = [a.coop.x, a.coop.y, a.coop.z]
				if a.lived_at.is_finite():
					t.lived_at = [a.lived_at.x, a.lived_at.y, a.lived_at.z]
			t.merge(Tack.to_data(a))
			t.merge(Companions.to_data(a))
			t.merge(Dogs.to_data(a))
			if a.rooted_at >= 0.0:
				t.rooted = a.rooted_at
			out.append(t)
	return out


## Brings back the tamed animals of a save (see tamed_list) once the animals start; ones
## of a kind no longer loaded are left out.
func add_tamed(list: Array) -> void:
	if not _started:
		_kept_tame.append_array(list)
		return
	for t in list:
		if not t is Dictionary or not t.get("kind") is String or not AiRules.SPECIES.has(t.kind):
			continue
		var at: Variant = _vector(t.get("at"))
		if at == null:
			continue
		var coop: Variant = _cell_of(t.get("coop"))
		var a := _add(t.kind, at, maxi(0, int(t.get("tint", 0)))) if coop == null else _new(t.kind, at, maxi(0, int(t.get("tint", 0))))
		if coop != null:
			# Asleep in its coop: it comes out in the morning (Yard).
			a.gone = true
			a.coop = coop
			housed.append(a)
		Companions.from_data(self, a, t)
		Dogs.from_data(a, t)
		Dogs.hidden_from_data(self, a, t)
		a.rooted_at = float(t.get("rooted", -1.0))
		a.owner = maxi(0, int(t.get("owner", 0)))
		a.owner_name = str(t.get("name", "")).left(NAME_MOST)
		Bonds.from_data(a, t.get("bond"), _now(), animals + housed)
		var stay: Variant = _vector(t.get("stay"))
		a.stay = stay if stay != null else Vector3.INF
		var lived: Variant = _vector(t.get("lived_at"))
		a.lived_at = lived if lived != null else Vector3.INF
		a.fed_at = float(t.get("fed", -1.0))
		a.shorn_at = float(t.get("shorn", 0.0))
		# Kept ones (Yard); one of a save from before the yard starts full.
		a.food = clampf(float(t.get("food", 1.0)), 0.0, 100.0)
		a.drink = clampf(float(t.get("drink", 1.0)), 0.0, 100.0)
		a.stroked_at = float(t.get("stroked", -1.0))
		var land: Variant = t.get("land")
		if land is Array and land.size() == 2:
			a.pasture = clampf(float(land[0]), 0.0, 1.0)
			a.by_water = int(land[1]) != 0
		a.good = maxf(0.0, float(t.get("good", 0.0)))
		a.hungry = maxf(0.0, float(t.get("hungry", 0.0)))
		a.due = int(t.get("due", 0)) != 0
		a.rough = int(t.get("rough", 0)) != 0
		a.dung = clampf(float(t.get("dung", 0.0)), 0.0, 100.0)
		Tack.from_data(a, t)
		a.bears = clampf(float(t.get("bears", 0.0)), 0.0, 100.0)
		var nest: Variant = t.get("brood")
		if nest is Array and nest.size() == 4:
			a.brood = _cell_of(nest.slice(0, 3))
			a.brooded = maxf(0.0, float(nest[3]))


## The cell a list of three numbers of a save names, null for anything else (_vector).
static func _cell_of(v: Variant) -> Variant:
	var at: Variant = _vector(v)
	return Vector3i(at) if at != null else null


## The clock's days now, 0 with no clock (a test's).
func _now() -> float:
	return clock.now() if clock != null else 0.0


## The kind a tame one of `kind` has for its young: its species' `young` (a hare's leveret), else its own (a fish).
static func _young_of(kind: String) -> String:
	var young: String = AiRules.SPECIES[kind].get("young", "")
	return young if AiRules.SPECIES.has(young) else kind


## A young one of tamed animal `a` and its mate `father` (null: not known) beside it, its owner's and staying where `a` stays.
func breed(a: Animal, father: Animal = null) -> Animal:
	var pos := a.pos + Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.5, 0.5))
	pos.y = _floor(AiRules.SPECIES[a.kind], pos.x, pos.z)
	if pos.y <= 0.0:
		pos = a.pos
	var young := _add(_young_of(a.kind), pos, a.tint)
	young.owner = a.owner
	young.owner_name = a.owner_name
	young.stay = a.stay
	young.shorn_at = _now()
	Bonds.born(young, a, father, _now(), animals + housed)
	return young


## A young one of `kind` hatched beside the nest of tame animal `a` at `at` (world units; Yard), of look `tint`:
## its owner's, staying where `a` stays; its father is `father` (null: not known).
func hatch(kind: String, a: Animal, at: Vector3, tint: int, father: Animal = null) -> Animal:
	var pos := at + Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.5, 0.5))
	pos.y = _floor(AiRules.SPECIES[kind], pos.x, pos.z)
	if pos.y <= 0.0 or absf(pos.y - at.y) > 1.5 * CELL:
		pos = at
	var young := _belongs(_add(kind, pos, tint), a)
	Bonds.born(young, a, father, _now(), animals + housed)
	return young


## Tame animal `a` grown up into one of `kind`, where it stands: another animal of its look, its owner's.
func grow_up(a: Animal, kind: String) -> Animal:
	var grown := _belongs(_add(kind, a.pos, a.tint), a)
	grown.facing = a.facing
	grown.rough = a.rough
	grown.hungry = a.hungry
	grown.lived_at = a.lived_at
	Bonds.grown(grown, a)
	_remove(a)
	return grown


## New animal `a` is of the yard of `of`: its owner's, staying where it stays, fed and watered as it is, on land seen
## as it saw it.
func _belongs(a: Animal, of: Animal) -> Animal:
	a.owner = of.owner
	a.owner_name = of.owner_name
	a.stay = of.stay
	a.shorn_at = _now()
	a.food = of.food
	a.drink = of.drink
	a.pasture = of.pasture
	a.by_water = of.by_water
	a.land_at = of.land_at
	return a


## A tame one of `kind` let out at `at` (world units; a catch of a trap, ActionsTame),
## owner `owner`'s and following them: on the ground there, or at `at` itself where the
## ground is more than a cell and a half off it; its look `tint` (-1: as it comes). What binds it to them is the caller's
## (Bonds.from_text).
func release(kind: String, at: Vector3, owner: int, tint := -1) -> Animal:
	var spec: Dictionary = AiRules.SPECIES[kind]
	var pos := at
	var y := _floor(spec, at.x, at.z)
	if y > 0.0 and absf(y - at.y) <= 1.5 * CELL:
		pos.y = y
	var a := _add(kind, pos, tint)
	a.owner = owner
	a.stay = Vector3.INF
	a.shorn_at = _now()
	return a


## One of wild `kind` comes from out of sight within `reach` of `around` (world units), at least `away` from the people,
## on ground of its biomes; null where none can (Yard's beast of the night).
func come(kind: String, around: Vector3, reach: float, away: float) -> Animal:
	var n := ceili(reach / CELL)
	var cells := Rect2i(floori(around.x / CELL) - n, floori(around.z / CELL) - n, n * 2 + 1, n * 2 + 1)
	for i in COME_TRIES:
		var a := _spawn(kind, cells, away)
		if a != null:
			return a
	return null


## Animal `a` called so (come) goes back out of sight: none of the land's is the fewer for it.
func send_off(a: Animal) -> void:
	if not a.gone:
		_remove(a)


## Brings a group of `kind` into the world on `cells`: one alone, or a flock of the
## species' size (at most `most`) around its lead, at least `away` from the people.
func _spawn_group(kind: String, most: int, cells: Rect2i, away: float) -> void:
	var lead := _spawn(kind, cells, away)
	if lead == null:
		return
	var flock: Array = AiRules.SPECIES[kind].flock
	if flock[1] <= 1:
		return
	var n := mini(rng.randi_range(flock[0], flock[1]), most)
	# The last of them is one of the kind that goes with such flocks (a rooster with the hens), some are its young (calves).
	var mate: String = AiRules.SPECIES[kind].get("mate", "")
	var escort: bool = AiRules.ESCORTS.get(mate, "") == kind
	var young: String = AiRules.SPECIES[kind].get("young", "")
	var calves: float = AiRules.SPECIES[kind].wild_young if AiRules.ESCORTS.get(young, "") == kind else 0.0
	for i in n - 1:
		var spot := Vector3(rng.randf_range(-FLOCK_REACH, FLOCK_REACH), 0.0, rng.randf_range(-FLOCK_REACH, FLOCK_REACH))
		var pos := lead.pos + spot
		pos.y = _floor(AiRules.SPECIES[kind], pos.x, pos.z)
		if pos.y <= 0.0:
			pos = lead.pos
		var of := mate if escort and i == n - 2 else (young if calves > 0.0 and rng.randf() < calves else kind)
		var a := _add(of, pos)
		a.lead = lead
		a.spot = spot


## One of `kind` on a place of its own on `cells`, at least `away` from every one of
## the people, or null when none of the places tried will do. Only on the ground made:
## the first place tried on ground not made yet ends the try.
func _spawn(kind: String, cells: Rect2i, away: float) -> Animal:
	var spec: Dictionary = AiRules.SPECIES[kind]
	for attempt in SPAWN_TRIES:
		var x := cells.position.x + rng.randi_range(0, cells.size.x - 1)
		var z := cells.position.y + rng.randi_range(0, cells.size.y - 1)
		if world.chunk_at(x, z) == null:
			return null
		var y: int = world.surface_y(x, z)
		if spec.swims:
			# Open water, a cell deep at least; a fish also under ice.
			var top := WorldData.top_level(world.water_col(x, z))
			var open := y == -1 or (under_ice_swimmer(spec) and under_ice((x + 0.5) * CELL, (z + 0.5) * CELL) > -INF)
			if not open or top < 1 or world.get_cell(x, top - 1, z) != Mat.WATER:
				continue
		elif y <= world.sea_level or y >= world.size_y or world.get_cell(x, y - 1, z) != Mat.GRASS:
			continue
		var pos := Vector3(x + 0.5, 0.0, z + 0.5) * CELL
		if _near_people(pos, away):
			continue
		# The biome last: the cheap tests above leave most places out first.
		if not spec.biomes.is_empty() and gen != null \
				and lives_in(spec, water_biome(x, z) if spec.swims else gen.biome_of(x, z)) <= 0.0:
			continue
		pos.y = _floor(spec, pos.x, pos.z)
		return _add(kind, pos)
	return null
