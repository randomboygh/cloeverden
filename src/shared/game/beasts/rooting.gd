extends RefCounted
## The tame animals that root the ground for what lies in it (the pig; decision 375, backlog 2ав line 10): by the species' data
## `roots`, `roots_days` (AiRules.SPECIES). A rule of the server, a step of the session; the walk to the spot is the animal's own
## (WildlifeSpawn._keep_by_owner), at it its state is "root", which Creatures draws by the `root` frames.
##
## Told to stay, one digs up a thing about once in `roots_days` days near where it stays; one that follows its owner on foot
## through a wood (a tree within WOOD of the spot) does it IN_WOOD times as often. It roots only by day and out of winter (the
## ground is frozen), fed and watered, in grass under the open sky, and leaves the ground as it was: a bed, a floor and a road
## are no grass, so nothing of anybody's is spoiled. What it finds is one of `roots` by their `share`: those marked `wood` only
## under trees, those with `seasons` only in them. It lies where it was dug up, and the owner near is told.
##
## One nobody sees finds its thing without the walk, where its land is in memory; elsewhere the find waits for someone to come,
## one thing however long it took.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Bonds := preload("res://src/shared/game/beasts/bonds.gd")
const Yard := preload("res://src/shared/game/beasts/yard.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## How often (seconds) they are looked at.
const LOOK := 0.5
## The share of `roots_days` it takes one led through a wood, and how far chance stretches either.
const IN_WOOD := 0.2
const CHANCE := 0.25
## How near a tree (cells) the ground is a wood's.
const WOOD := 5
## How far (world units) the spot is from its owner or from where it stays, how many are tried at a look, and the seconds
## before the next look for one.
const NEAREST := 1.2
const FARTHEST := 4.0
const TRIES := 4
const AGAIN := 6.0
## Seconds it may take to get there, and it roots there.
const WALKS := 9.0
const DIGS := 6.0
## Its owner farther than this (world units) from one that follows: it leaves off and runs after them.
const LEFT := 9.0
## From how far (world units) its owner is told what it dug up.
const TOLD := 24.0

## A thing lies on the ground in chunk `key`: as WorldActions.drops_changed.
signal dropped(key: Vector2i)

var world
var clock
var wildlife
## WorldActions, for how long a thing of nature lies (lies_until); null in tests.
var actions
var _rng := Dice.fresh()
var _wait := 0.0


## Whether animals of species `spec` root once tame.
static func roots(spec: Dictionary) -> bool:
	return not spec.get("roots", []).is_empty()


func step(seconds: float) -> void:
	if wildlife == null or clock == null or world == null:
		return
	_wait -= seconds
	if _wait > 0.0:
		return
	var past := LOOK - _wait
	_wait = LOOK
	for a in wildlife.animals:
		if a.owner >= 0 and not a.gone and roots(AiRules.SPECIES[a.kind]):
			_step_one(a, minf(past, 1.0))


func _step_one(a, seconds: float) -> void:
	if a.rooted_at < 0.0:
		a.rooted_at = clock.now()
	a.dig_wait = maxf(0.0, a.dig_wait - seconds)
	var owner: Variant = wildlife.owner_of(a) if not a.stay.is_finite() else null
	if a.digs.is_finite():
		if not _may(a, owner) or a.dig_wait <= 0.0 and a.state != "root":
			# Called away, frightened, or something stands in its way.
			_leave_off(a)
		elif a.state == "root":
			a.dug += seconds
			if a.dug >= DIGS:
				_find(a, a.digs)
		return
	if a.dig_wait > 0.0 or clock.now() - a.rooted_at < _days(a, owner != null) or not _may(a, owner):
		return
	a.dig_wait = AGAIN
	var spot := _spot(a, owner)
	if not spot.is_finite():
		return
	if not a.near:
		_find(a, spot)
		return
	a.digs = spot
	a.dug = 0.0
	a.dig_wait = WALKS
	a.idle = 0.0
	a.think = 0.0


## The least days between two finds of `a`: of one led by its owner those in a wood (whether it is one is seen at the spot).
static func _days(a, led: bool) -> float:
	return float(AiRules.SPECIES[a.kind].roots_days) * (IN_WOOD if led else 1.0)


## Whether `a` may root now; `owner`: the one it follows, null for one that stays.
func _may(a, owner: Variant) -> bool:
	if a.hurt > 0.0 or a.still or a.going.is_finite() or a.coop != null or clock.season == clock.WINTER \
			or not AiRules.is_active(a.kind, clock.daylight()):
		return false
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	if Yard.kept(a) and (a.food <= 0.0 or float(spec.drinks) > 0.0 and a.drink <= 0.0):
		return false
	if a.stay.is_finite():
		return true
	return owner != null and not owner.is_dead() and Vector2(owner.position.x - a.pos.x, owner.position.z - a.pos.z).length() <= LEFT


func _leave_off(a) -> void:
	a.digs = Vector3.INF
	a.dig_wait = AGAIN
	a.think = 0.0


## The spot `a` is to root at (world units), INF for none this time: grass under the open sky it can walk to.
func _spot(a, owner: Variant) -> Vector3:
	var middle: Vector3 = owner.position if owner != null else a.stay
	for i in TRIES:
		var off := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(NEAREST, FARTHEST)
		var x := floori((middle.x + off.x) / CELL)
		var z := floori((middle.z + off.y) / CELL)
		if world.chunk_at(x, z) == null:
			continue
		var y: int = world.surface_y(x, z)
		if y <= 0 or world.get_cell(x, y - 1, z) != Mat.GRASS or world.roof_level(x, z) > y or absf(y * CELL - middle.y) > 2.0:
			continue
		if owner != null and clock.now() - a.rooted_at < _days(a, false) and not _wooded(x, z):
			continue
		var at := Vector3(x + 0.5, y, z + 0.5) * CELL
		if not a.near or wildlife.walks_to(a, at) > 0.0:
			return at
	return Vector3.INF


## Whether a grown tree stands within WOOD of column (x, z).
func _wooded(x: int, z: int) -> bool:
	for kz in range((z - WOOD) >> WorldData.SHIFT, ((z + WOOD) >> WorldData.SHIFT) + 1):
		for kx in range((x - WOOD) >> WorldData.SHIFT, ((x + WOOD) >> WorldData.SHIFT) + 1):
			for t: Vector2i in world.tree_chunks.get(Vector2i(kx, kz), {}):
				if absi(t.x - x) <= WOOD and absi(t.y - z) <= WOOD:
					return true
	return false


## `a` has dug up a thing at `spot`.
func _find(a, spot: Vector3) -> void:
	_leave_off(a)
	a.rooted_at = clock.now() + float(AiRules.SPECIES[a.kind].roots_days) * _rng.randf_range(-CHANCE, CHANCE) * (1.0 if a.stay.is_finite() else IN_WOOD)
	var thing := pick(a, _wooded(floori(spot.x / CELL), floori(spot.z / CELL)))
	if thing == "":
		return
	Specimens.lay(world, thing, spot, 1, Items.NORMAL_QUALITY, actions.lies_until(thing) if actions != null else -1.0)
	dropped.emit(WorldData.chunk_key(floori(spot.x / CELL), floori(spot.z / CELL)))
	var owner: Variant = wildlife.owner_of(a)
	if owner != null and owner.has_method("say") and owner.position.distance_to(a.pos) <= TOLD:
		owner.say(Lang.line("[rooted_up]", [Bonds.called(a), Items.get_item(thing).title]))


## The thing `a` digs up now, in a `wood` or not ("" for none).
func pick(a, wood: bool) -> String:
	var can: Array = AiRules.SPECIES[a.kind].roots.filter(func(f: Dictionary) -> bool:
		return Items.has(f.item) and (wood or not f.wood) and (f.seasons.is_empty() or clock.SEASON_IDS[clock.season] in f.seasons))
	var all := 0.0
	for f: Dictionary in can:
		all += f.share
	var roll := _rng.randf() * all
	for f: Dictionary in can:
		roll -= f.share
		if roll < 0.0:
			return f.item
	return "" if can.is_empty() else can[-1].item
