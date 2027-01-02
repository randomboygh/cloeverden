extends "res://src/shared/game/beasts/wildlife_day.gd"
## Wildlife, the homes of the beasts and their young (decision 375, backlog 2ав line 4; plan/design/creatures-ai.md: rules
## for all, kinds differ only by their data). A family of a kind that has a home (its `den`, an item with `lair`) lays it on
## its land where nobody sees, a thing of the world (Placed) from then on, and sleeps there: in a burrow out of sight
## (`lair_inside`, state `den`), on a bed in the open. Where a home stands its family comes again with the land, and no
## other of the kind settles near. One that `winters` sleeps in it all the winter; a noise by it or a blow wakes those inside.
## In spring the families have their `litter`: the young go with their mother, no blow nor beast takes one, and by
## autumn they are grown. She keeps people off them (WildlifeStrikes._fights); a blow at one sets her on who struck.
## A home nobody lives in any more counts the days (`empty`): it may be dug away (Placed.take_up), and after a season it has
## grown over. A home that stores (an ostrich's nest) has the eggs of its family in it (`lays`), and one that `guards_den` keeps
## people off it while there are any (_lay_in, _kept_home). The young taken home (backlog 2ав line 7) will be taken out of a home: a family's are the `litter` of its mother.

const LandWorld := preload("res://src/shared/world/world_data.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")

## Seconds between two steps of the homes: a beast is looked at in each, one place tried for its home at most.
const HOMES_EVERY := 0.1
## The most beasts passed over in a step before one that has something to do.
const HOMES_LOOKS := 24
## Seconds between two looks at which homes are lived in.
const LIVED_EVERY := 5.0
## How far from a family the place for its home is looked for, and a home that stands empty is taken (cells); how many places
## are tried.
const HOME_REACH := 32
const HOME_TRIES := 60
## No home so near to what somebody set down or claimed, nor to another home (cells).
const HOME_APART := 14
## The home of one that swims (a beaver's lodge) is no farther from the water, past its side (cells).
const HOME_SHORE := 2.0
## At least so many cells past the edge of every screen.
const HOME_UNSEEN := 4
## A family of the kind keeps others of it off so far (cells): half the way between two as its `count` has them, in bounds.
const LAND_LEAST := 32.0
const LAND_MOST := 200.0
## From how near the home is entered, past its side and the body (world units), and how long one is on its way at most
## (seconds): then it lies down where it is.
const HOME_ENTER := 0.35
const HOME_WALK := 45.0
## Kinds awake day and night sleep at home this near midnight (a share of the day, by the sun).
const DEEP_NIGHT := 0.13
## How near its side a home hears one who walks in full step, and one who strikes, digs or builds (world units); for how
## long a stroke is heard (ms).
const HEARS_STEP := 1.6
const HEARS_BLOW := 5.0
const BLOW_LASTS := 1500
## The seconds one woken stays up.
const WOKEN := 45.0
## The share of the families with a home that have young in a spring.
const LITTERS := 0.75

var _homes_timer := 0.0
var _lived_timer := 0.0
var _lived_at := -1.0
var _homes_next := 0
## Dice of its own: the seeded ones of the animals fall as before.
var _home_dice := Dice.fresh()


## The homes over `delta` seconds: a family a step is looked at (_settle_home, _have_young, _grow), the empty ones now and then.
func step_homes(delta: float) -> void:
	if placed == null or clock == null:
		return
	_homes_timer -= delta
	if _homes_timer <= 0.0:
		_homes_timer = HOMES_EVERY
		for i in mini(HOMES_LOOKS, animals.size()):
			_homes_next = (_homes_next + 1) % animals.size()
			if _see_to(animals[_homes_next]):
				break
	_lived_timer -= delta
	if _lived_timer <= 0.0:
		_lived_timer = LIVED_EVERY
		_count_empty()


## Does what `a` needs for its home and its young; true when that took a while.
func _see_to(a: Animal) -> bool:
	if a.gone or a.owner >= 0:
		return false
	if AiRules.BORN.has(a.kind):
		return _grow(a)
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	if spec.casts != "":
		_cast(a, spec)
	if a.run != "" or a.flock > 0 or a.lead != null and a.lead != a:
		return false
	if spec.den == "":
		# With no home of its own: the young are born where the family is.
		return _have_young(a, spec)
	if not Items.has(spec.den):
		return false
	if a.den != null and placed.named(spec.den, a.den).is_empty():
		a.den = null
		a.den_tries = 0
	if a.den == null:
		if a.den_tries < HOME_TRIES:
			a.den_tries += 1
			_settle_home(a, spec)
			return true
		if spec.winters and clock.season == clock.WINTER and not a.near:
			# No place to sleep the winter through: it has gone to look for one elsewhere.
			_remove(a)
			return true
		return false
	_lay_in(a, spec)
	return _have_young(a, spec)


## The family of lead or lone `a` lays an egg into its home every `lays_days`, up to its `clutch`: all it would have by now.
## A home new to the world has some already.
func _lay_in(a: Animal, spec: Dictionary) -> void:
	if spec.lays == "" or not Items.has(spec.lays):
		return
	var e: Dictionary = placed.named(spec.den, a.den)
	if e.get("items") == null:
		return
	var now: float = clock.now()
	var due := 0
	if not e.has("laid"):
		e.laid = now
		due = _home_dice.randi_range(1, maxi(1, int(spec.clutch) - 1))
	elif e.items.count(spec.lays) >= int(spec.clutch):
		# The next one is counted from when there is room again.
		e.laid = now
	else:
		due = floori((now - e.laid) / float(spec.lays_days))
		e.laid += due * float(spec.lays_days)
	due = mini(due, int(spec.clutch) - e.items.count(spec.lays))
	if due > 0:
		e.items.add(spec.lays, due)


## Wild `a` loses what its kind `casts` now and then (a stag its antlers in spring, a viper its skin, an eagle a feather) where
## nobody sees, on dry ground: by its home if it `guards_den`, else where it stands. One new to the world is somewhere between two.
func _cast(a: Animal, spec: Dictionary) -> void:
	if spec.casts_in_spring and clock.season != clock.SPRING:
		a.cast_at = -1.0
		return
	var now: float = clock.now()
	if a.cast_at < 0.0:
		a.cast_at = now + _home_dice.randf() * float(spec.casts_days)
	if now < a.cast_at or not Items.has(spec.casts) or not AiRules.has_trophy(spec, a.tint):
		return
	var at := a.pos
	if spec.guards_den:
		var e := home_of(a)
		if e.is_empty():
			return
		at = Placed.center(e) + Vector3(0.0, 0.0, (Placed.size_of(e.item) * 0.5 + 0.7) * CELL)
	elif a.aloft():
		return
	at.y = ground(at.x, at.z)
	if at.y <= world.sea_level * CELL or world.chunk_at(floori(at.x / CELL), floori(at.z / CELL)) == null \
			or world.get_cell(floori(at.x / CELL), floori(at.y / CELL + 0.01), floori(at.z / CELL)) == Mat.WATER or _seen_from(at):
		return
	a.cast_at = now + float(spec.casts_days)
	Specimens.lay(world, spec.casts, at, 1, Items.NORMAL_QUALITY, now + Items.get_item(spec.casts).lies_days)
	strewn.emit(LandWorld.chunk_key(floori(at.x / CELL), floori(at.z / CELL)))


## The home that is not empty of a family that `guards_den`, near `a` (YOUNG_NEAR): where it is, INF for none.
func _kept_home(a: Animal) -> Vector3:
	if not AiRules.SPECIES[a.kind].get("guards_den", false) or a.owner >= 0:
		return Vector3.INF
	var e := home_of(a)
	if e.is_empty() or e.get("items") == null or e.items.is_empty():
		return Vector3.INF
	var at := Placed.center(e)
	return at if at.distance_to(a.pos) < YOUNG_NEAR else Vector3.INF


## Whether whom `a` drives off its home is DRIVES from it, whether anything is left in it or not.
func _driven_off(a: Animal) -> bool:
	if not AiRules.SPECIES[a.kind].get("guards_den", false):
		return false
	var e := home_of(a)
	return not e.is_empty() and Placed.center(e).distance_to(a.foe.position) > DRIVES


## Lead or lone `a` takes the nearest home of its kind that no other family has, else one place is tried for a new one.
func _settle_home(a: Animal, spec: Dictionary) -> void:
	var c := a.pos / CELL
	var best := {}
	var best_d := INF
	for e: Dictionary in placed.role_round("lairs", c, HOME_REACH):
		if e.item != spec.den or _family_of(e.cell) != null:
			continue
		var d := Placed.center(e).distance_to(a.pos)
		if d < best_d:
			best = e
			best_d = d
	if best.is_empty():
		var n := Placed.size_of(spec.den)
		var corner := Vector2i(floori(c.x), floori(c.z)) + Vector2i(_home_dice.randi_range(-HOME_REACH, HOME_REACH),
			_home_dice.randi_range(-HOME_REACH, HOME_REACH)) - Vector2i(n, n) / 2
		var y := home_fits(corner, n)
		if y < 0 or spec.swims and not by_water(Vector3(corner.x + n * 0.5, 0.0, corner.y + n * 0.5) * CELL, (n * 0.5 + HOME_SHORE) * CELL):
			return
		if gen != null and lives_in(spec, world.biome_at(corner.x, corner.y)) <= 0.0:
			return
		best = lay_home(spec.den, Vector3i(corner.x, y, corner.y))
	a.den = best.cell
	best.empty = 0.0
	if _sleeps(a, spec) and not _seen_from(a.pos):
		# Come with its land at its hour of sleep: asleep already, all of them.
		for o in _family(a):
			_lie_in(o, best)


## The lead (or the lone one) whose home stands at `cell`, null for none.
func _family_of(cell: Vector3i) -> Animal:
	for a in animals:
		if a.den == cell and not a.gone:
			return a
	return null


## Lead or lone `a` and all that go with it.
func _family(a: Animal) -> Array[Animal]:
	var out: Array[Animal] = [a]
	for o in animals:
		if o.lead == a and o != a:
			out.append(o)
	return out


## The home animal `a` sleeps in: its own, its lead's or its mother's; {} for none.
func home_of(a: Animal) -> Dictionary:
	var of: Animal = a.lead if a.lead != null else a.dam if a.dam != null else a
	return placed.named(AiRules.SPECIES[of.kind].den, of.den) if placed != null and of.den != null else {}


## The level a home `n` cells wide would stand on with its north-west column at `corner`, -1 where it does not fit: level
## natural ground with nothing growing on it but grass, far from what people made and from other homes, that nobody sees.
func home_fits(corner: Vector2i, n: int) -> int:
	if world.chunk_at(corner.x, corner.y) == null or world.chunk_at(corner.x + n, corner.y + n) == null:
		return -1
	var y: int = world.surface_y(corner.x, corner.y)
	if y <= world.sea_level or y + 4 >= world.size_y:
		return -1
	for z in range(corner.y, corner.y + n):
		for x in range(corner.x, corner.x + n):
			if world.surface_y(x, z) != y or world.get_cell(x, y - 1, z) == Mat.LOG or not world.is_natural(x, y - 1, z) \
					or not world.is_solid(x, y - 1, z) or world.bushes.has(Vector3i(x, y, z)) or world.get_cell(x, y, z) != Mat.AIR \
					or world.get_cell(x, y + 1, z) != Mat.AIR:
				return -1
	var apart := Vector2i(HOME_APART, HOME_APART)
	if not placed.near(corner - apart, corner + Vector2i(n, n) + apart).is_empty():
		return -1
	var land = placed.territory
	if land != null and land.any_claimed(Vector3i(corner.x - HOME_APART, 0, corner.y - HOME_APART),
			Vector3i(corner.x + n + HOME_APART, world.size_y - 1, corner.y + n + HOME_APART)):
		return -1
	var middle := Vector3(corner.x + n * 0.5, 0.0, corner.y + n * 0.5) * CELL
	return -1 if _seen_from(middle, n * CELL) else y


## Whether world point `at` is on somebody's screen, however it is turned, or nearly (`more` world units farther).
func _seen_from(at: Vector3, more := 0.0) -> bool:
	for who in people:
		var half: float = who.view_half.length() if "view_half" in who and who.view_half.is_finite() else 0.0
		if Vector2(at.x - who.position.x, at.z - who.position.z).length() < (half if half > 0.0 else NEAR) + HOME_UNSEEN * CELL + more:
			return true
	return false


## Lays home `item` with its north-west cell at `corner`, the grass and the flowers under it and a cell round it trodden down.
func lay_home(item: String, corner: Vector3i) -> Dictionary:
	var n := Placed.size_of(item)
	for z in range(-1, n + 1):
		for x in range(-1, n + 1):
			var c := corner + Vector3i(x, -1, z)
			if x >= 0 and z >= 0 and x < n and z < n:
				placed.level_ground(c)
			elif world.surface_y(c.x, c.z) != corner.y:
				continue
			world.set_turf(c, "")
			if farm != null:
				farm.grass_changed.emit(c)
	# Its mouth to the south (the camera as a game begins) or to a side, never to the north alone.
	return placed.put(item, corner, {"turn": [0, 0, 1, 3][_home_dice.randi() % 4]})


## Counts the days the homes nobody lives in stand empty while their land is kept; after a season one is grown over.
func _count_empty() -> void:
	var now: float = clock.now()
	var days := clampf(now - _lived_at, 0.0, 1.0) if _lived_at >= 0.0 else 0.0
	_lived_at = now
	if placed.lairs.is_empty():
		return
	var lived := {}
	for a in animals:
		if a.den != null:
			lived[a.den] = true
	for e: Dictionary in placed.lairs.duplicate():
		if lived.has(e.cell):
			e.empty = 0.0
		elif not _settled.has(LandWorld.chunk_key(e.cell.x, e.cell.z)):
			# Its land is not there: they come again with it.
			continue
		else:
			e.empty = float(e.get("empty", 0.0)) + maxf(days, 0.0001)
			if e.empty >= clock.season_length() and not _seen_from(Placed.center(e)):
				placed.fall_apart(e)


## A kind with a home comes into a chunk or does not, the same each time its land is made again, as the chunk's own number
## has it: homes stand, so dice thrown anew with each coming added families between them till there were twice as many as
## the kind's `count` (2027-01-01). None where the home of another of the kind stands within its land (LAND_LEAST).
func _families(kind: String, key: Vector2i, n: int, per_chunk: float) -> int:
	var spec: Dictionary = AiRules.SPECIES[kind]
	if placed == null or clock == null or spec.den == "":
		return n
	n = floori(per_chunk) + (1 if _lot(kind, key) < per_chunk - floorf(per_chunk) else 0)
	if n == 0 or placed.lairs.is_empty():
		return n
	var middle := (Vector2(key) + Vector2(0.5, 0.5)) * LandWorld.CHUNK
	var groups := wanted(kind) / maxf(1.0, (spec.flock[0] + spec.flock[1]) * 0.5)
	var land := clampf(SPAWN_REACH / sqrt(maxf(groups, 0.0001)), LAND_LEAST, LAND_MOST)
	# Over all the homes: they are few, the squares of the index in so wide a land are thousands.
	for e: Dictionary in placed.lairs:
		if e.item == spec.den and float(e.get("empty", 0.0)) <= 0.0 and absf(e.cell.x - middle.x) <= land \
				and absf(e.cell.z - middle.y) <= land:
			return 0
	return n


## The number of chunk `key` for `kind`, 0 to 1, always the same in a world.
func _lot(kind: String, key: Vector2i) -> float:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([kind, key, gen.world_seed if gen != null and "world_seed" in gen else 0])
	return dice.randf()


## The families whose homes stand in chunk `key` come with it, at home.
func _populate_chunk(key: Vector2i) -> void:
	super(key)
	if placed == null or clock == null:
		return
	for e: Dictionary in placed.lairs:
		if LandWorld.chunk_key(e.cell.x, e.cell.z) != key or float(e.get("empty", 0.0)) > 0.0 or _family_of(e.cell) != null:
			continue
		for kind: String in AiRules.SPECIES:
			if AiRules.SPECIES[kind].den == e.item:
				_come_home(kind, e)
				break


## A family of `kind` at its home `e`: as many as go together, the first the lead.
func _come_home(kind: String, e: Dictionary) -> void:
	var spec: Dictionary = AiRules.SPECIES[kind]
	var at := Placed.center(e)
	at.y = ground(at.x, at.z)
	if at.y <= 0.0:
		return
	var lead: Animal = null
	for i in _home_dice.randi_range(spec.flock[0], spec.flock[1]):
		var a := _new(kind, at, -1)
		animals.append(a)
		if lead == null:
			lead = a
			a.den = e.cell
		else:
			a.lead = lead
			a.spot = Vector3(_home_dice.randf_range(-FLOCK_REACH, FLOCK_REACH), 0.0, _home_dice.randf_range(-FLOCK_REACH, FLOCK_REACH))
		_kin_of = -1
		born.emit(a)
		if Items.get_item(e.item).get("lair_inside", false) or _sleeps(a, spec):
			_lie_in(a, e)


## One whose ground went out of the land kept goes home while its home's is there; else it goes with it.
func _leave() -> void:
	for a in animals:
		if a.near or a.owner >= 0 or a.gone or world.chunk_at(floori(a.pos.x / CELL), floori(a.pos.z / CELL)) != null:
			continue
		var e := home_of(a)
		if not e.is_empty() and world.chunk_at(e.cell.x, e.cell.z) != null:
			_lie_in(a, e)
	super()


## Whether it is the hour for `a` to be asleep.
func _sleeps(a: Animal, spec: Dictionary) -> bool:
	if a.woken > 0.0:
		return false
	var mother: Dictionary = AiRules.SPECIES[a.dam.kind] if a.dam != null else spec
	if mother.winters and clock.season == clock.WINTER:
		return true
	if mother.active == "any":
		return absf(wrapf(clock.sun_time(), -0.5, 0.5)) < DEEP_NIGHT
	return not AiRules.is_active(a.kind, _daylight)


## Animal `a` in peace goes to its home at its hour of sleep and lies down there; false when it does not (no home, no hour,
## no way there).
func _goes_home(a: Animal, spec: Dictionary) -> bool:
	if clock == null or not _sleeps(a, spec):
		a.homing = 0.0
		return false
	var e := home_of(a)
	if e.is_empty() or a.homing > HOME_WALK:
		return false
	var to := Placed.center(e)
	var off := Vector2(to.x - a.pos.x, to.z - a.pos.z)
	if off.length() < Placed.size_of(e.item) * CELL * 0.5 + a.radius + HOME_ENTER or not a.near and not _seen_from(a.pos) and not _seen_from(to):
		_lie_in(a, e)
		return true
	a.idle = 0.0
	if a.target == a.pos and a.homing > 0.0 and a.cause == "home":
		# Stopped by a step or a trunk: round it, by the same side each time.
		var aside := off.normalized().rotated(1.2 if a.id % 2 == 0 else -1.2) * 2.0
		a.target = a.pos + Vector3(aside.x, 0.0, aside.y)
	elif a.cause != "home" or a.pos.distance_to(a.target) < 0.4 or a.target.distance_to(to) < 0.1:
		a.target = Vector3(to.x, a.pos.y, to.z)
	a.homing = maxf(a.homing, 0.01)
	a.state = "wander"
	a.cause = "home"
	return true


## Animal `a` lies down in its home `e`: in it out of sight, or on it, each beside the others.
func _lie_in(a: Animal, e: Dictionary) -> void:
	var at := Placed.center(e)
	var inside: bool = Items.get_item(e.item).get("lair_inside", false)
	if not inside:
		var of: Array[Animal] = _family(a.lead if a.lead != null else a)
		at += Vector3.RIGHT.rotated(Vector3.UP, TAU * maxi(0, of.find(a)) / of.size()) * (0.0 if of.size() < 2 else 0.35 + a.radius)
	at.y = ground(at.x, at.z)
	if inside or not a.near:
		if inside or at.y > 0.0:
			a.pos = Vector3(at.x, at.y if at.y > 0.0 else a.pos.y, at.z)
	a.looked = Vector3(INF, 0.0, INF)
	a.state = "den" if inside else "rest"
	a.cause = "home"
	a.target = a.pos
	a.vel = Vector2.ZERO
	a.homing = 0.0
	a.warn = 0.0


## Whether `a` stays in its home: at its hour, unless it is hurt or hears somebody by it (woken: it comes out).
func _stays_in(a: Animal, spec: Dictionary) -> bool:
	var e := home_of(a)
	if e.is_empty() or a.hurt > 0.0 or not _sleeps(a, spec):
		_come_out(a, e)
		return false
	var by = _heard(e) if a.near else null
	if by != null:
		wake(e, by)
		return false
	a.target = a.pos
	a.idle = 0.0
	return true


## Who makes a noise by home `e` those inside wake at: one in full step close by, one at work near; null for none.
func _heard(e: Dictionary) -> Variant:
	var at := Placed.center(e)
	var half := Placed.size_of(e.item) * CELL * 0.5
	for who in people:
		var d := Vector2(who.position.x - at.x, who.position.z - at.z).length() - half
		if d > HEARS_BLOW or who.has_method("is_dead") and who.is_dead():
			continue
		if "worked_at" in who and Time.get_ticks_msec() - who.worked_at < BLOW_LASTS:
			return who
		if d < HEARS_STEP and who.has_method("quiet") and not who.quiet():
			return who
	return null


## All in home `e` wake and come out at `who`: those that fear nobody, and a mother of young, go for them.
func wake(e: Dictionary, who) -> void:
	for a in animals.duplicate():
		if a.gone or not a.inside() or not is_same(home_of(a), e):
			continue
		a.woken = WOKEN
		_come_out(a, e, who.position)
		var spec: Dictionary = AiRules.SPECIES[a.kind]
		if _fighter(a, spec) and (float(spec.human_wariness) < 0.5 or _guards(a)) and _reachable(a, who):
			a.calm = 0.0
			_go_for(a, who, false)


## Animal `a` comes out of its home `e` (it may be gone), at the side of `toward` (world units, INF: its mouth's).
func _come_out(a: Animal, e: Dictionary, toward := Vector3.INF) -> void:
	a.state = "wander"
	a.cause = ""
	a.think = 0.0
	a.looked = Vector3(INF, 0.0, INF)
	if e.is_empty():
		return
	var at := Placed.center(e)
	var way := Vector2(0.0, 1.0).rotated(TAU / 4.0 * int(e.get("turn", 0)))
	if toward.is_finite() and Vector2(toward.x - at.x, toward.z - at.z).length() > 0.1:
		way = Vector2(toward.x - at.x, toward.z - at.z).normalized()
	var far := Placed.size_of(e.item) * CELL * 0.5 + a.radius
	for k in 8:
		# Out by that side, or by the first beside it with ground to stand on.
		var side := way.rotated(TAU / 8.0 * (k / 2 + 1 if k % 2 == 1 else -k / 2))
		var x := at.x + side.x * far
		var z := at.z + side.y * far
		var y := _floor(AiRules.SPECIES[a.kind], x, z)
		if y > 0.0 and absf(y - a.pos.y) <= MAX_STEP:
			a.pos = Vector3(x, y, z)
			break
	a.target = a.pos


func _live(a: Animal, spec: Dictionary, dt: float) -> void:
	a.woken = maxf(0.0, a.woken - dt)
	if a.homing > 0.0:
		a.homing += dt
	if a.inside() and spec.winters and clock != null and clock.season == clock.WINTER:
		# It sleeps the winter through, fed since autumn.
		return
	super(a, spec, dt)


## The spring's young of the family of lead or lone `a`, once a year, where nobody sees them come: as many in the same home
## the same year, whenever its land is made anew (one of a kind without homes by its own number).
func _have_young(a: Animal, spec: Dictionary) -> bool:
	if int(spec.litter[1]) <= 0 or a.littered == clock.springs or clock.season != clock.SPRING and clock.season != clock.SPRING + 1 \
			or not AiRules.SPECIES.has(spec.young):
		return false
	var mother := _mother_of(a, spec)
	if mother == null:
		a.littered = clock.springs
		return false
	if mother.flying or not mother.inside() and _seen_from(mother.pos):
		return false
	a.littered = clock.springs
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([a.den if spec.den != "" else a.id, clock.springs])
	if dice.randf() > LITTERS:
		return false
	for i in dice.randi_range(spec.litter[0], spec.litter[1]):
		bear(mother, spec.young)
	return true


## The mother in the family of `a`: the first of the breed its species names, any where it names none.
func _mother_of(a: Animal, spec: Dictionary) -> Animal:
	for o in _family(a):
		if o.kind == a.kind and (spec.mother == "" or AiRules.breed_of(spec, o.tint) == spec.mother):
			return o
	return null


## A young one of `kind` comes by wild mother `a`, of her look: it goes where her flock goes.
func bear(a: Animal, kind: String) -> Animal:
	var way := Vector2.from_angle(_home_dice.randf() * TAU) * 0.6
	var pos := a.pos + Vector3(way.x, 0.0, way.y)
	pos.y = _floor(AiRules.SPECIES[kind], pos.x, pos.z)
	if pos.y <= 0.0 or absf(pos.y - a.pos.y) > MAX_STEP or a.inside():
		pos = a.pos
	var young := _new(kind, pos, a.tint)
	young.dam = a
	young.lead = a.lead if a.lead != null else a
	young.spot = a.spot + Vector3(way.x, 0.0, way.y)
	if a.inside():
		young.state = "den"
		young.cause = "home"
	a.litter.append(young)
	animals.append(young)
	_kin_of = -1
	born.emit(young)
	return young


## Young one `a` is grown once the summer is over: another animal, one of its mother's kind, where nobody sees it.
func _grow(a: Animal) -> bool:
	if a.dam != null and a.dam.gone:
		a.dam = null
	if clock.season == clock.SPRING or clock.season == clock.SPRING + 1 or not a.inside() and _seen_from(a.pos):
		return false
	var to: Array = AiRules.SPECIES[a.kind].grows_to
	if not to.is_empty():
		var kind: String = to[_home_dice.randi() % to.size()]
		var grown := _new(kind, a.pos, a.tint if AiRules.SPECIES[kind].mother == "" else -1)
		grown.state = a.state
		grown.cause = a.cause
		if AiRules.SPECIES[kind].flock[1] > 1:
			grown.lead = a.lead
			grown.spot = a.spot
		animals.append(grown)
		born.emit(grown)
	if a.dam != null:
		a.dam.litter.erase(a)
	_remove(a)
	return true


## A young one follows its mother, not the lead of her flock.
func _follow(a: Animal, spec: Dictionary, lead: Animal) -> void:
	super(a, spec, a.dam if a.dam != null and not a.dam.gone else lead)


## Young one `a` runs from `threat` (world units) no farther than behind its mother, where she is near; false: she is not.
func _hides_behind(a: Animal, threat: Vector3) -> bool:
	if a.dam == null or a.dam.gone or a.dam.inside() or a.dam.pos.distance_to(a.pos) > YOUNG_NEAR:
		return false
	var away := Vector2(a.dam.pos.x - threat.x, a.dam.pos.z - threat.z)
	if away.length() < 0.01:
		return false
	# Each at its own side of her.
	var by := away.normalized().rotated((float(a.id % 3) - 1.0) * 0.6) * (a.dam.radius + a.radius + 0.7)
	var to := Vector3(a.dam.pos.x + by.x, a.pos.y, a.dam.pos.z + by.y)
	a.target = to if to.distance_to(a.pos) > 0.4 else a.pos
	return true


## No blow hurts a young one of the wild: it runs, and its mother by it goes for `by`.
func hurt(a: Animal, power: int, from: Vector3, by = null, lands := 0.0) -> bool:
	if not AiRules.BORN.has(a.kind) or a.owner >= 0:
		return super(a, power, from, by, lands)
	if a.gone:
		return false
	a.hurt = HURT_FLEE
	a.hurt_from = from
	a.idle = 0.0
	a.think = clampf(lands, 0.0, LANDS_MOST)
	var dam := a.dam
	if by != null and dam != null and not dam.gone and dam.pos.distance_to(a.pos) < YOUNG_NEAR:
		if dam.inside():
			_come_out(dam, home_of(dam), by.position)
			dam.woken = WOKEN
		if _fighter(dam, AiRules.SPECIES[dam.kind]) and _reachable(dam, by):
			dam.calm = 0.0
			dam.hurt = 0.0
			_go_for(dam, by, false)
	return false


func _remove(a: Animal) -> void:
	super(a)
	if a.dam != null:
		a.dam.litter.erase(a)
	for o in a.litter:
		o.dam = null
	a.litter.clear()
