extends "res://src/shared/game/beasts/wildlife_heights.gd"
## Wildlife, the beasts of the caves (decision 375, backlog 2ав line 13; docs/systems/wildlife/caves.md). A kind whose `biomes` are kinds
## of cave (AiRules.CAVERS) lives under the ground: while one of them has its step (`_go_under`) every question about the
## ground, the water and the people is asked of the hall it stands in, not of the land over it. Those of the caves and
## those of the land are nothing to each other. What is their own goes by fields of the species:
##   - `hangs` (the bat): the flock sleeps under the vault by day, flies out at dusk by a way found through the air (CaveWay)
##     and is back by dawn; a light or a noise under it, and it circles over the head of whoever made it.
##   - `digs_up` (the mole): it lives under its heap, comes up near it to look round (the state "peek"), and leaves finds in it.
##   - `webs` (the spider): it sits at its web, goes for whoever is caught in it and follows nobody far.
##   - `lurks` (the centipede): it goes only for one who has no light.

const CaveWay := preload("res://src/shared/game/beasts/cave_way.gd")

## How far up and down from a height a floor of the hall is looked for (cells), and the clear cells it must have over it.
const CAVE_LEVELS := 6
const CAVE_CLEAR := 2
## A chunk's halls are looked at on every so many columns each way.
const CAVE_SAMPLE := 4
## Places tried for one of the caves to come: most columns of a square have no hall under them.
const CAVE_TRIES := 90
## A home in a cave: how far from its family (cells), and no other home so near.
const CAVE_HOME := 6
const CAVE_APART := 5
## A person is in the caves with so many cells of natural ground over them, and is met by those within CAVE_MEETS (world
## units) of their height.
const CAVE_ROOF := 1
const CAVE_MEETS := 3.0
## The bat: the room it needs from the floor to the vault (cells, the least and the most), how far under the vault its feet
## are drawn (world units), how far off it looks for a vault to hang under, how high it flies over the open land, and how far from the mouth of its cave it hunts.
const VAULT := Vector2i(4, 9)
const VAULT_NEAR := 1.5
const HANG_LOW := 0.75
const BAT_HIGH := Vector2(1.4, 3.0)
const BAT_ROAM := 9.0
## Two flocks by mouths are at least so far from each other, and a flock with no way out hunts so far round its place in the
## hall (world units).
const FLOCKS_APART := 20.0
const HALL_ROAM := 4.0
## What rouses the flock: a light held, or a loud step or a blow, so near under it; for how long it circles, how far round
## the head and how high over it, and how long it minds nobody after that (seconds).
const ROUSED_LIGHT := 3.2
const ROUSED_NOISE := 5.0
const SWIRLS := Vector2(6.0, 10.0)
const SWIRL_RING := Vector2(0.7, 1.6)
const SWIRL_HIGH := Vector2(1.1, 2.0)
const SWIRL_REST := 25.0
## One in the air turns this fast (of its speed, a second), and is this near a point of its way to go on to the next.
const BAT_GRIP := 3.5
const BAT_NEXT := 0.6
## A way out is looked for only with somebody within so far of the flock (world units), so many places a frame.
const WAY_NEAR := 45.0
const WAY_LOOKS := 40
## The mole: how often it comes up as it thinks, how far from its heap, for how long (its `call` frames, seconds), and how
## near a person must be for it to go back at once.
const PEEKS := 0.12
const PEEK_REACH := 2.2
const PEEK_TIME := 3.2
const PEEK_SCARED := 2.5
## The spider: how far it strays from the middle of its web and how far it follows (world units).
const WEB_KEEPS := 0.7
const WEB_FOLLOWS := 4.0
## Its spring ends this far past the one it goes for (world units): it is not thrown out of its web by it.
const WEB_SPRING_PAST := 0.4
const WEB_SPRING_LEAST := 0.12
## A lurker goes for one within its sight; it keeps this far from a light in a hand (world units).
const LIGHT_KEEPS := 4.5
## After its bite it lets everybody be for so long (seconds).
const LURK_REST := 45.0

## The height (world units) the questions about the ground are asked from; INF: of the open land.
var _hall_y := INF
## The people while the step of one of the caves lasts, and those of them under the ground.
var _all_people := []
var _deep_people := []
var _swapped := false
## What kinds of cave the chunk being settled has (_populate_chunk): a biome or NONE for each column looked at.
var _cave_here := []
## Whether a way into the ground opens in that chunk: a flock of bats sleeps behind it, whatever kind of cave it is.
var _mouth_here := false
## The ways out being looked for or found: the id of a flock's lead -> CaveWay.
var _cave_ways := {}


## From here on the questions are asked for beast `a` (of those of the caves; of any other as ever).
func _go_under(a: Animal) -> void:
	var under: bool = AiRules.CAVERS.has(a.kind)
	_hall_y = a.pos.y if under else INF
	# A bat is met on the land too, so everybody is somebody to it.
	var deep: bool = under and not AiRules.SPECIES[a.kind].hangs
	if deep != _swapped:
		_swapped = deep
		if deep:
			_all_people = people
			people = _deep_people
		else:
			people = _all_people


## The steps are over: the questions are of the open land again.
func _come_up() -> void:
	_hall_y = INF
	if _swapped:
		_swapped = false
		people = _all_people


## Notes who of the people is under the ground.
func _find_deep() -> void:
	_deep_people = []
	if AiRules.CAVERS.is_empty():
		return
	for who in people:
		if in_cave(who.position):
			_deep_people.append(who)


## Whether world point `at` (feet) has natural ground over it.
func in_cave(at: Vector3) -> bool:
	var c := Vector3i(floori(at.x / CELL), floori(at.y / CELL + 0.01), floori(at.z / CELL))
	return world.has_method("earth_above") and world.earth_above(c.x, c.z, c.y, 62) >= CAVE_ROOF


# --- The ground of a hall --------------------------------------------------------------------


## The level of the feet on the floor of a hall in column x, z nearest to level `from`, -1 for none within CAVE_LEVELS.
func _hall_level(x: int, z: int, from: int) -> int:
	var air: int = world.air_col(x, z)
	for k in CAVE_LEVELS * 2 + 1:
		var y := from + (k + 1) / 2 * (1 if k % 2 == 1 else -1)
		if y < 1 or y + CAVE_CLEAR >= world.size_y:
			continue
		if air >> y & 1 != 0 and air >> (y + 1) & 1 != 0 and air >> (y - 1) & 1 == 0:
			return y
	return -1


func ground(x: float, z: float) -> float:
	if is_inf(_hall_y):
		return super(x, z)
	var cx := floori(x / CELL)
	var cz := floori(z / CELL)
	var y := _hall_level(cx, cz, floori(_hall_y / CELL + 0.01))
	if y < 0 or _hot(world.get_cell(cx, y - 1, cz)):
		return 0.0
	return world.ground_height(x / CELL, z / CELL, y) * CELL


## Whether material `m` burns whoever stands on it (lava).
static func _hot(m: int) -> bool:
	return m >= 0 and m < Mat.burns.size() and Mat.burns[m] > 0.0


## The top cell of the water of the hall in column x, z near the height asked from, -1 for none.
func _hall_water(x: int, z: int) -> int:
	var bits: int = world.water_col(x, z)
	if bits == 0:
		return -1
	var from := floori(_hall_y / CELL + 0.01)
	for y in range(mini(from + CAVE_LEVELS, world.size_y - 2), maxi(0, from - CAVE_LEVELS) - 1, -1):
		if bits >> y & 1 != 0 and bits >> (y + 1) & 1 == 0:
			return y if world.get_cell(x, y + 1, z) == Mat.AIR else -1
	return -1


func water_top(x: float, z: float) -> float:
	if is_inf(_hall_y):
		return super(x, z)
	var y := _hall_water(floori(x / CELL), floori(z / CELL))
	return -INF if y < 0 else (y + world.water_top(y)) * CELL


## The water of the caves does not freeze for those in it.
func under_ice(x: float, z: float) -> float:
	return super(x, z) if is_inf(_hall_y) else -INF


func water_room(x: float, z: float) -> float:
	if is_inf(_hall_y):
		return super(x, z)
	var cx := floori(x / CELL)
	var cz := floori(z / CELL)
	var top := _hall_water(cx, cz)
	if top < 0:
		return 0.0
	var bits: int = world.water_col(cx, cz)
	var bed := top
	while bed > 0 and bits >> (bed - 1) & 1 != 0:
		bed -= 1
	return (top + world.water_top(top) - bed) * CELL


func _look_floor(a: Animal, spec: Dictionary, at: Vector3) -> float:
	if not AiRules.CAVERS.has(a.kind):
		return super(a, spec, at)
	var was := _hall_y
	_hall_y = a.pos.y
	var y := super(a, spec, at)
	_hall_y = was
	return y


## A place to go in the hall: on its floor, for one that swims in its water or, near `home`, on the bank.
func _place(spec: Dictionary, around: Vector3, reach: float, tree: bool, tries := 8, home: Variant = null) -> Variant:
	if is_inf(_hall_y):
		return super(spec, around, reach, tree, tries, home)
	for i in tries:
		var p := around + Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
		if spec.swims and water_top(p.x, p.z) == -INF and (home == null or p.distance_to(home) > SHORE):
			continue
		p.y = _floor(spec, p.x, p.z)
		if p.y > 0.0:
			return p
	return null


## With no day in a cave nobody there lies down for its food or for the noon.
func _lies_up(a: Animal, spec: Dictionary) -> bool:
	return is_inf(_hall_y) and super(a, spec)


## No rain falls in a cave.
func _hides_from_rain(a: Animal, spec: Dictionary) -> bool:
	return is_inf(_hall_y) and super(a, spec)


## Those of the caves and those of the land are nothing to each other.
func _sees(kind: String) -> Dictionary:
	var known := _seen.has(kind)
	var out := super(kind)
	if not known:
		var under: bool = AiRules.CAVERS.has(kind)
		for other: String in out:
			if other != AiRules.HUMAN and AiRules.CAVERS.has(other) != under:
				out[other] = NOBODY
	return out


# --- How they come ---------------------------------------------------------------------------


## What kind of cave each column looked at in chunk `key` has a hall of, NONE for no hall.
func _caves_of(key: Vector2i) -> Array:
	var out := []
	_mouth_here = false
	for j in range(CAVE_SAMPLE / 2, WorldData.CHUNK, CAVE_SAMPLE):
		for i in range(CAVE_SAMPLE / 2, WorldData.CHUNK, CAVE_SAMPLE):
			var x := key.x * WorldData.CHUNK + i
			var z := key.y * WorldData.CHUNK + j
			var levels := _halls_at(x, z, false)
			out.append(_cave_at(x, levels[0], z) if not levels.is_empty() else Biomes.NONE)
			_mouth_here = _mouth_here or not levels.is_empty() and _opens(x, levels[-1], z)
	return out


## Whether the open sky is a step or two from the hall's floor at cell x, y, z, on its level.
func _opens(x: int, y: int, z: int) -> bool:
	for d: Vector2i in [Vector2i(CAVE_SAMPLE, 0), Vector2i(-CAVE_SAMPLE, 0), Vector2i(0, CAVE_SAMPLE), Vector2i(0, -CAVE_SAMPLE)]:
		if world.chunk_at(x + d.x, z + d.y) != null and absi(world.roof_level(x + d.x, z + d.y) + 1 - y) <= 2:
			return true
	return false


## The kind of cave at cell x, y, z, NONE where no layout tells.
func _cave_at(x: int, y: int, z: int) -> int:
	return gen.cave_kind_at(x, y, z) if gen != null and gen.has_method("cave_kind_at") else Biomes.NONE


## The levels of the feet on the floors of the halls in column x, z, natural ground over them; `wet`: the top cells of
## their water, two deep, instead.
func _halls_at(x: int, z: int, wet: bool) -> Array[int]:
	var out: Array[int] = []
	var bits: int = world.roofed_floors(x, z)
	if wet:
		var water: int = world.water_col(x, z)
		bits = water & (water << 1) & (world.air_col(x, z) >> 1) & ((1 << maxi(0, world.roof_level(x, z))) - 1)
	var y := 0
	while bits != 0:
		if bits & 1 != 0 and world.earth_above(x, z, y, 62) >= CAVE_ROOF:
			out.append(y)
		bits = bits >> 1 & 0x7fffffffffffffff
		y += 1
	return out


func _populate_chunk(key: Vector2i) -> void:
	_cave_here = _caves_of(key) if not AiRules.CAVERS.is_empty() and gen != null else []
	super(key)


func _halls_here() -> bool:
	return _mouth_here or _cave_here.any(func(b: int) -> bool: return b != Biomes.NONE)


## A flock that hangs is behind every mouth but one with another flock by it.
func _families(kind: String, key: Vector2i, n: int, groups: float) -> int:
	if not _mouth_here or not AiRules.SPECIES[kind].hangs:
		return super(kind, key, n, groups)
	var middle := (Vector2(key) + Vector2(0.5, 0.5)) * WorldData.CHUNK * CELL
	for a in animals:
		if a.kind == kind and Vector2(a.pos.x, a.pos.z).distance_to(middle) < FLOCKS_APART:
			return 0
	return 1


## A kind of the caves has the share of the chunk's columns that are halls of its caves.
func _biome_share(kind: String, biomes: Array) -> float:
	if not AiRules.CAVERS.has(kind):
		return super(kind, biomes)
	var sum := 0.0
	for b: int in _cave_here:
		sum += lives_in(AiRules.SPECIES[kind], b)
	if _mouth_here and AiRules.SPECIES[kind].hangs:
		sum = maxf(sum, 1.0)
	return sum / maxf(1.0, _cave_here.size())


func _spawn_group(kind: String, most: int, cells: Rect2i, away: float) -> void:
	super(kind, most, cells, away)
	_hall_y = INF


## One of the caves comes on the floor of a hall of its own kinds (in its water, under its vault). The height it came at stays
## the one asked from till its flock is round it (_spawn_group).
func _spawn(kind: String, cells: Rect2i, away: float) -> Animal:
	if not AiRules.CAVERS.has(kind):
		return super(kind, cells, away)
	var spec: Dictionary = AiRules.SPECIES[kind]
	for attempt in CAVE_TRIES:
		var x := cells.position.x + rng.randi_range(0, cells.size.x - 1)
		var z := cells.position.y + rng.randi_range(0, cells.size.y - 1)
		if world.chunk_at(x, z) == null:
			return null
		var levels := _halls_at(x, z, spec.swims)
		if levels.is_empty():
			continue
		var y: int = levels[rng.randi() % levels.size()]
		if gen != null and lives_in(spec, _cave_at(x, y, z)) <= 0.0 and not (spec.hangs and _mouth_here):
			continue
		var pos := Vector3(x + 0.5, y, z + 0.5) * CELL
		if _near_people(pos, away):
			continue
		_hall_y = pos.y
		pos.y = _floor(spec, pos.x, pos.z)
		if pos.y <= 0.0:
			continue
		if spec.hangs and not _vault_over(pos).is_finite():
			continue
		return _add(kind, pos)
	_hall_y = INF
	return null


func _new(kind: String, pos: Vector3, tint: int) -> Animal:
	var a := super(kind, pos, tint)
	if AiRules.SPECIES[kind].get("hangs", false):
		var up := _vault_over(pos)
		var was := _hall_y
		_hall_y = pos.y
		for i in 12:
			if up.is_finite():
				break
			var by := pos + Vector3(rng.randf_range(-VAULT_NEAR, VAULT_NEAR), 0.0, rng.randf_range(-VAULT_NEAR, VAULT_NEAR))
			by.y = _floor(AiRules.SPECIES[kind], by.x, by.z)
			up = _vault_over(by) if by.y > 0.0 else up
		_hall_y = was
		if up.is_finite():
			a.pos = up
			a.target = up
			a.perched = true
			a.state = "rest"
		a.roost = a.pos
	return a


## Where one that hangs would hang over the floor at `at`: its feet's place in the picture under the vault, INF for no vault or
## one too low or too high.
func _vault_over(at: Vector3) -> Vector3:
	var x := floori(at.x / CELL)
	var z := floori(at.z / CELL)
	var y := floori(at.y / CELL + 0.01)
	for n in range(1, VAULT.y + 1):
		if world.get_cell(x, y + n, z) != Mat.AIR:
			return Vector3(at.x, (y + n) * CELL - HANG_LOW, at.z) if n >= VAULT.x else Vector3.INF
	return Vector3.INF


# --- Their homes -----------------------------------------------------------------------------


func _see_to(a: Animal) -> bool:
	if not AiRules.CAVERS.has(a.kind):
		return super(a)
	_hall_y = a.pos.y
	var out := super(a)
	_hall_y = INF
	return out


## A family of the caves makes its home in its hall: a flock that hangs right under itself.
func _settle_home(a: Animal, spec: Dictionary) -> void:
	if not AiRules.CAVERS.has(a.kind):
		super(a, spec)
		return
	if spec.hangs and not a.roost.is_finite():
		return
	# One left by a family before, on its level: a home stays when its beasts are forgotten with their land.
	for e: Dictionary in placed.role_round("lairs", a.pos / CELL, HOME_REACH):
		if e.item == spec.den and _family_of(e.cell) == null and absf(e.cell.y * CELL - _hall_y) < CAVE_MEETS * (2.0 if spec.hangs else 1.0):
			_take_home(a, spec, e)
			return
	var from := floori(_hall_y / CELL + 0.01)
	if spec.hangs:
		from = floori(a.roost.y / CELL) - VAULT.x + 1
	var n := Placed.size_of(spec.den)
	var reach := 1 if spec.hangs else CAVE_HOME
	var at := a.roost if spec.hangs else a.pos
	var corner := Vector2i(floori(at.x / CELL), floori(at.z / CELL)) - Vector2i(n, n) / 2 \
		+ Vector2i(_home_dice.randi_range(-reach, reach), _home_dice.randi_range(-reach, reach))
	var y := cave_home_fits(corner, n, from)
	if y < 0 or gen != null and lives_in(spec, _cave_at(corner.x, y, corner.y)) <= 0.0:
		return
	var e := lay_home(spec.den, Vector3i(corner.x, y, corner.y))
	if not e.is_empty():
		_take_home(a, spec, e)


## The family of `a` has home `e`: those that live inside one are in it at once; a flock that hangs hangs over it.
func _take_home(a: Animal, spec: Dictionary, e: Dictionary) -> void:
	a.den = e.cell
	e.empty = 0.0
	if spec.hangs and not a.near and Vector2(Placed.center(e).x - a.roost.x, Placed.center(e).z - a.roost.z).length() > 2.0:
		for o in _family(a):
			var off := Vector3(_home_dice.randf_range(-1.0, 1.0), 0.0, _home_dice.randf_range(-1.0, 1.0))
			var up := _vault_over(Vector3(0.0, e.cell.y * CELL, 0.0) + Vector3(Placed.center(e).x, 0.0, Placed.center(e).z) + off)
			if up.is_finite():
				o.pos = up
				o.target = up
				o.roost = up
	if Items.get_item(spec.den).get("lair_inside", false):
		for o in _family(a):
			_lie_in(o, e)


## The level a home `n` cells wide would stand on in a hall near level `from`, as home_fits; -1 where it does not fit.
func cave_home_fits(corner: Vector2i, n: int, from: int) -> int:
	if world.chunk_at(corner.x, corner.y) == null or world.chunk_at(corner.x + n, corner.y + n) == null:
		return -1
	var y := _hall_level(corner.x, corner.y, from)
	if y < 0:
		return -1
	for z in range(corner.y, corner.y + n):
		for x in range(corner.x, corner.x + n):
			if _hall_level(x, z, y) != y or not world.is_natural(x, y - 1, z) or not world.is_solid(x, y - 1, z) \
					or world.earth_above(x, z, y, 62) < CAVE_ROOF or _hot(world.get_cell(x, y - 1, z)):
				return -1
	var apart := Vector2i(CAVE_APART, CAVE_APART)
	if not placed.near(corner - apart, corner + Vector2i(n, n) + apart).is_empty():
		return -1
	var land = placed.territory
	if land != null and land.any_claimed(Vector3i(corner.x - CAVE_APART, 0, corner.y - CAVE_APART),
			Vector3i(corner.x + n + CAVE_APART, world.size_y - 1, corner.y + n + CAVE_APART)):
		return -1
	var middle := Vector3(corner.x + n * 0.5, 0.0, corner.y + n * 0.5) * CELL
	return -1 if _seen_from(middle, n * CELL) else y


func _come_home(kind: String, e: Dictionary) -> void:
	if not AiRules.CAVERS.has(kind):
		super(kind, e)
		return
	_hall_y = e.cell.y * CELL
	super(kind, e)
	_hall_y = INF


func _lie_in(a: Animal, e: Dictionary) -> void:
	if AiRules.SPECIES[a.kind].hangs:
		# Its home is the heap under it: it sleeps over that.
		a.homing = 0.0
		return
	var was := _hall_y
	if AiRules.CAVERS.has(a.kind):
		_hall_y = e.cell.y * CELL
	super(a, e)
	_hall_y = was


func _come_out(a: Animal, e: Dictionary, toward := Vector3.INF) -> void:
	var was := _hall_y
	if AiRules.CAVERS.has(a.kind):
		_hall_y = a.pos.y
	super(a, e, toward)
	_hall_y = was


## One that digs has found something under its land now and then: one of its `digs_up` by their shares, into its heap.
func _lay_in(a: Animal, spec: Dictionary) -> void:
	if spec.digs_up.is_empty():
		super(a, spec)
		return
	var e: Dictionary = placed.named(spec.den, a.den)
	if e.get("items") == null:
		return
	var now: float = clock.now()
	var first := not e.has("laid")
	if not first and now - float(e.laid) < float(spec.lays_days):
		return
	e.laid = now
	if not e.items.is_empty() or first and _home_dice.randf() < 0.5:
		return
	var roll := _home_dice.randf()
	for d: Dictionary in spec.digs_up:
		roll -= float(d.share)
		if roll < 0.0:
			if Items.has(d.item):
				e.items.add(d.item, 1)
			return


# --- The bat ---------------------------------------------------------------------------------


## What one that hangs does: true (nothing else decides for it).
func _flutters(a: Animal, spec: Dictionary) -> bool:
	if not spec.hangs:
		return false
	if a.lead != null and not a.perched and not a.flying and a.roost.y < a.lead.roost.y - 1.0:
		# No vault over the place it came to: it hangs by its lead.
		a.roost = a.lead.roost + Vector3(0.4 - 0.2 * (a.id % 5), 0.0, 0.3 - 0.3 * (a.id % 3))
		a.pos = a.roost
		a.perched = true
	a.calm = maxf(0.0, a.calm)
	var by = null if a.soar > 0.0 or a.calm > 0.0 or a.cause in ["out", "midges"] else _rouses(a)
	if by != null or a.hurt > 0.0 and a.soar <= 0.0:
		for o in _family(a.lead if a.lead != null else a):
			if o.cause in ["out", "midges"]:
				continue
			o.soar = _home_dice.randf_range(SWIRLS.x, SWIRLS.y)
			o.mob = by
			o.think = _home_dice.randf() * 0.5
			o.cause = "swirl"
			_drops(o)
		return true
	if a.soar > 0.0:
		_swirls(a)
		return true
	var lead := a.lead if a.lead != null else a
	var night: bool = clock != null and AiRules.is_active(a.kind, _daylight) and clock.season != clock.WINTER and clock.rain < 0.3
	if a.cause == "midges":
		if not night:
			a.cause = "back"
			a.trail_at = lead.trail.size() - 1
		else:
			_hunts_midges(a, lead)
		return true
	if a.cause in ["out", "back"]:
		return true
	if night and lead.trail.is_empty() and _cave_ways.has(lead.id) and _cave_ways[lead.id].done:
		# No way out of its hall: it hunts in there.
		a.cause = "midges"
		_drops(a)
		_hunts_midges(a, lead)
		return true
	if night and not lead.trail.is_empty():
		if a.near or _seen_from(a.pos) or _seen_from(lead.trail[-1]):
			a.cause = "out"
			a.trail_at = 0
			_drops(a)
		else:
			# Out with nobody to see it go.
			a.cause = "midges"
			a.pos = lead.trail[-1]
			_drops(a)
			_hunts_midges(a, lead)
		return true
	if night and lead == a and not _cave_ways.has(a.id) and _nearest_to(a.pos, WAY_NEAR) != null:
		_cave_ways[a.id] = CaveWay.new(world, a.roost)
	if a.flying:
		# Its turn is over: back under the vault.
		a.cause = "home"
		a.target = a.roost
		return true
	a.state = "rest"
	a.cause = "home"
	a.target = a.pos
	return true


## Flyer `a` lets go of the vault.
func _drops(a: Animal) -> void:
	a.state = "wander"
	a.idle = 0.0
	if not a.flying:
		a.from = a.pos
		a.flying = true
		a.perched = false


## Who rouses sleeping `a`: one under it with a light, or one that makes a noise; null for none.
func _rouses(a: Animal) -> Variant:
	for who in people:
		if who.position.y > a.pos.y or a.pos.y - who.position.y > VAULT.y * CELL + 1.0 or who.has_method("is_dead") and who.is_dead():
			continue
		var d := Vector2(who.position.x - a.pos.x, who.position.z - a.pos.z).length()
		if d < ROUSED_LIGHT and who.has_method("lights_held") and not who.lights_held().is_empty():
			return who
		if d < ROUSED_NOISE and "worked_at" in who and Time.get_ticks_msec() - who.worked_at < BLOW_LASTS:
			return who
		if d < ROUSED_LIGHT and who.has_method("quiet") and not who.quiet() and who.get("pace") is float and who.pace > 0.8:
			return who
	return null


## Roused `a` goes round over the head of whoever did it (round its place under the vault with nobody there), each its own way.
func _swirls(a: Animal) -> void:
	var middle := a.roost + Vector3(0.0, -SWIRL_HIGH.y, 0.0)
	if a.mob != null and a.mob in people:
		middle = a.mob.position
	var off := Vector2(a.pos.x - middle.x, a.pos.z - middle.z)
	var way := (off.angle() if off.length() > 0.05 else a.id * 2.4) + (1.1 if a.id % 2 == 0 else -1.1)
	var far := lerpf(SWIRL_RING.x, SWIRL_RING.y, fposmod(a.id * 0.618, 1.0)) + rng.randf_range(-0.2, 0.2)
	a.think = 0.18
	a.target = _airy(middle + Vector3(cos(way) * far, rng.randf_range(SWIRL_HIGH.x, SWIRL_HIGH.y), sin(way) * far))


## World point `at`, no higher than a body has room under the vault there.
func _airy(at: Vector3) -> Vector3:
	var x := floori(at.x / CELL)
	var z := floori(at.z / CELL)
	var y := floori(at.y / CELL)
	for up in 2:
		if world.get_cell(x, y + up, z) != Mat.AIR:
			at.y = (y + up) * CELL - 0.7
			break
	return at


## `a` zigzags after midges over the land round the mouth of its cave.
func _hunts_midges(a: Animal, lead: Animal) -> void:
	a.think = rng.randf_range(0.35, 0.9)
	if lead.trail.is_empty():
		var off := Vector3(rng.randf_range(-HALL_ROAM, HALL_ROAM), rng.randf_range(-1.2, 0.1), rng.randf_range(-HALL_ROAM, HALL_ROAM))
		a.target = _airy(a.roost + off)
		return
	var mouth: Vector3 = lead.trail[-1]
	var to := mouth + Vector3(rng.randf_range(-BAT_ROAM, BAT_ROAM), 0.0, rng.randf_range(-BAT_ROAM, BAT_ROAM))
	var was := _hall_y
	_hall_y = INF
	to.y = _canopy(to.x, to.z)
	_hall_y = was
	to.y = (to.y if to.y > 0.0 else mouth.y) + rng.randf_range(BAT_HIGH.x, BAT_HIGH.y)
	a.target = a.pos + (to - a.pos).limit_length(3.0)


func _fly(a: Animal, spec: Dictionary, delta: float) -> void:
	if not spec.hangs:
		super(a, spec, delta)
		return
	a.soar = maxf(0.0, a.soar - delta)
	if a.cause == "swirl" and a.soar <= 0.0:
		a.calm = SWIRL_REST
		a.mob = null
		a.cause = "home"
		a.target = a.roost
	var lead := a.lead if a.lead != null else a
	if a.cause in ["out", "back"]:
		if lead.trail.is_empty():
			a.cause = "home"
			a.target = a.roost
		else:
			a.trail_at = clampi(a.trail_at, 0, lead.trail.size() - 1)
			a.target = lead.trail[a.trail_at]
			if a.pos.distance_to(a.target) < BAT_NEXT + 0.15 * float(a.id % 3):
				var last := lead.trail.size() - 1 if a.cause == "out" else 0
				if a.trail_at != last:
					a.trail_at += 1 if a.cause == "out" else -1
				elif a.cause == "out":
					a.cause = "midges"
				else:
					a.cause = "home"
					a.target = a.roost
	if a.cause == "home":
		a.target = a.roost
		if a.pos.distance_to(a.roost) < 0.3 or not a.near and not _seen_from(a.pos) and not _seen_from(a.roost):
			a.pos = a.roost
			a.vel = Vector2.ZERO
			a.flying = false
			a.perched = true
			a.state = "rest"
			return
	elif a.cause == "back" and not a.near and not _seen_from(a.pos) and not _seen_from(a.roost):
		a.cause = "home"
	var speed: float = float(spec.speed) * (0.75 if a.cause == "swirl" else 1.0)
	var to := a.target - a.pos
	# It never flies straight: a wobble of its own.
	var t := Time.get_ticks_msec() * 0.001 * 3.1 + a.id * 1.7
	var want := Vector2(to.x, to.z).limit_length(1.0) * speed
	if to.length() > 0.8 and (a.cause != "swirl" or to.length() < SWIRL_RING.y * 2.0):
		want = want.rotated(sin(t) * 0.55)
	a.vel = a.vel.move_toward(want, speed * BAT_GRIP * delta)
	var np := a.pos + Vector3(a.vel.x, clampf(to.y * 2.0 + sin(t * 1.9) * 0.4, -speed * 0.7, speed * 0.7), a.vel.y) * delta
	if _in_rock(np):
		# Along the rock, the freest way first; with none, it turns.
		var way := np - a.pos
		var free := false
		for part: Vector3 in [Vector3(way.x, 0.0, way.z), Vector3(way.x, way.y, 0.0), Vector3(0.0, way.y, way.z), Vector3(way.x, 0.0, 0.0),
				Vector3(0.0, 0.0, way.z), Vector3(0.0, way.y, 0.0), Vector3(0.0, -way.y, 0.0)]:
			if part.length() > 0.2 * way.length() and not _in_rock(a.pos + part):
				np = a.pos + part
				a.vel = Vector2(part.x, part.z) / maxf(delta, 0.001)
				free = true
				break
		if not free:
			np = a.pos
			a.vel = -a.vel * 0.5
		a.homing += delta
		if a.homing > 6.0:
			# Lost behind a corner: it is at its place again the moment nobody looks.
			a.homing = 0.0 if a.near else a.homing
			if not a.near:
				np = a.roost
	a.pos = np
	if absf(a.vel.x) > 0.15 * speed and signf(a.vel.x) != a.facing:
		a.facing = signf(a.vel.x)


## Whether one in the air at world point `at` would be in the rock, its feet or its head.
func _in_rock(at: Vector3) -> bool:
	var x := floori(at.x / CELL)
	var z := floori(at.z / CELL)
	return world.get_cell(x, floori(at.y / CELL), z) != Mat.AIR or world.get_cell(x, floori((at.y + 0.2) / CELL), z) != Mat.AIR


## The ways out being looked for: a few places of one of them a frame.
func _step_cave_ways() -> void:
	for id: int in _cave_ways.keys():
		var way: CaveWay = _cave_ways[id]
		if way.done:
			continue
		way.look(WAY_LOOKS)
		if way.done:
			var a := by_id(id)
			if a == null:
				_cave_ways.erase(id)
			else:
				a.trail = way.found
		return


func _remove(a: Animal) -> void:
	_cave_ways.erase(a.id)
	if a.trail.size() > 0:
		# The next to lead the flock knows the way.
		for o in animals:
			if o.lead == a:
				o.trail = a.trail
	super(a)


# --- The mole, the spider, the lurker --------------------------------------------------------


## The mole stays in the earth under its heap, coming up near it for a look now and then.
func _stays_in(a: Animal, spec: Dictionary) -> bool:
	if spec.digs_up.is_empty() or home_of(a).is_empty():
		return super(a, spec)
	a.target = a.pos
	if a.near and rng.randf() < PEEKS and _nearest_to(a.pos, PEEK_SCARED) == null:
		var spot: Variant = _place(spec, a.pos, PEEK_REACH, false)
		if spot != null and absf(spot.y - a.pos.y) <= MAX_STEP and spot.distance_to(a.pos) > 0.8 and _nearest_to(spot, PEEK_SCARED) == null:
			a.pos = spot
			a.target = spot
			a.looked = Vector3(INF, 0.0, INF)
			a.state = "peek"
			a.cause = "peek"
			a.idle = PEEK_TIME
	return true


## A mole up for a look, or frightened: back into the earth; true when that took its decision.
func _digs_in(a: Animal, spec: Dictionary) -> bool:
	if spec.digs_up.is_empty():
		return false
	var e := home_of(a)
	if e.is_empty():
		return false
	if a.state == "peek" and a.idle > 0.0 and a.hurt <= 0.0:
		return true
	if a.state == "peek" or a.hurt > 0.0 or _nearest_to(a.pos, PEEK_SCARED) != null:
		_lie_in(a, e)
		a.hurt = 0.0
		return true
	# Out for another reason (new to its heap, dug up): it makes for it.
	var home := Placed.center(e)
	home.y = a.pos.y
	if a.pos.distance_to(home) < PEEK_REACH * 0.5:
		_lie_in(a, e)
		return true
	a.state = "wander"
	a.cause = "home"
	a.idle = 0.0
	a.target = home
	return true


func _own_way(a: Animal, spec: Dictionary) -> bool:
	return spec.webs and _keeps_web(a) or super(a, spec)


## The spider stands at its web, going from side to side of it now and then.
func _keeps_web(a: Animal) -> bool:
	var e := home_of(a)
	if e.is_empty():
		return false
	a.state = "wander"
	a.cause = "web"
	if a.idle > 0.0:
		return true
	var at := Placed.center(e)
	if a.pos.distance_to(a.target) < 0.2 or a.target.distance_to(at) > WEB_KEEPS * 2.0:
		var way := Vector2.from_angle(rng.randf() * TAU) * WEB_KEEPS
		a.target = Vector3(at.x + way.x, a.pos.y, at.z + way.y)
		a.idle = rng.randf_range(LINGER.x, LINGER.y) * 2.0 if a.pos.distance_to(at) < WEB_KEEPS * 1.6 else 0.0
	return true


func _fights(a: Animal, spec: Dictionary, fire: Variant) -> bool:
	if spec.webs and fire == null:
		var e := home_of(a)
		if not e.is_empty():
			var at := Placed.center(e)
			if a.foe != null and a.pos.distance_to(at) > WEB_FOLLOWS:
				_calm_down(a)
				a.calm = 4.0
				a.target = Vector3(at.x, a.pos.y, at.z)
			elif a.foe == null and a.hurt <= 0.0 and _fighter(a, spec):
				for who in people:
					if placed.web_at(who.position) == e and _reachable(a, who):
						# It feels the web shake.
						a.calm = 0.0
						_go_for(a, who, false)
						break
	return super(a, spec, fire)


## The spider springs no farther than to the one it goes for.
func _make_ready(a: Animal, spec: Dictionary, dt: float) -> void:
	super(a, spec, dt)
	if spec.webs and a.state == "bite" and a.foe != null:
		a.bite = clampf((_far_from_foe(a) + WEB_SPRING_PAST) / POUNCE_SPEED, WEB_SPRING_LEAST, a.bite)


## A lurker is a match for anyone in the dark and for nobody with a light.
func _strong_enough(a: Animal, spec: Dictionary, who) -> bool:
	return not _lit(who) if spec.lurks else super(a, spec, who)


static func _lit(who) -> bool:
	return who.has_method("lights_held") and not who.lights_held().is_empty()


func _fire_near(a: Animal, spec: Dictionary, at: Variant = null) -> Variant:
	var fire: Variant = super(a, spec, at)
	if fire == null and spec.lurks:
		var p: Vector3 = a.pos if at == null else at
		for who in people:
			if _lit(who) and p.distance_to(who.position) < LIGHT_KEEPS * (FIRE_WARY if a.state == "flee" else 1.0):
				return who.position
	return fire


## One bite is all a lurker wants.
func _land_bite(a: Animal, spec: Dictionary, who) -> void:
	super(a, spec, who)
	if spec.lurks:
		a.hunger = 0.0
		_calm_down(a)
		a.calm = LURK_REST
