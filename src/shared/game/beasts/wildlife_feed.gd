extends "res://src/shared/game/beasts/wildlife_strikes.gd"
## Wildlife, the bodies of beasts and who eats them (plan/design/creatures-ai.md,
## «Сценарии взаимодействия» 2): a hunter that kills prey too big to swallow at once leaves
## its body where it fell and eats it a while; a hungry meat eater that sees a body goes
## to eat it before it hunts, so the hunters come back to their kill and the scavengers
## (crows, a fox) take what is left once the hunters, a threat to them, are gone. A body
## eaten past GNAWED becomes its item's `gnawed` (what is left of a carcass), and one
## eaten whole is gone. The bodies people leave are eaten the same way. A kill left
## lies ROT_DAYS (WorldActions.expire_sacks takes it then). A bird that pecks (its
## species' `pecks`, crows) now and then comes down on a ripe bed it sees, pecks there and
## takes its share of the harvest (ActionsFarm.peck); a scarecrow keeps the beds round it
## and frightens such birds off (_scarecrows; backlog 2г item 19).


## Prey up to this share of the hunter's mass is eaten whole where it is caught.
const WHOLE := 0.3
## A meal: this share of the eater's own mass, eaten in EAT_TIME seconds by one at
## hunger 1 (less by one less hungry).
const MEAL := 0.2
const EAT_TIME := 20.0
## A meat eater this hungry goes to a body it sees.
const SCAVENGE := 0.4
## Eaten past this share, a body is what its item's `gnawed` is.
const GNAWED := 0.5
## The sorts of food (an item's `lures`) every meat eater goes to when it sees them.
const MEAT := ["meat"]
## Seconds one that sees meat it cannot get at does not look again.
const BALKED := 6.0
## Seconds a thing of a heap (a piece of meat, a fish) is eaten in, and the least it feeds.
const PIECE_TIME := 2.5
const PIECE_FEEDS := 0.12
## How near a body an eater eats, past its own body's half width (world units).
const EAT_REACH := 0.6
## Seconds a beast come by night runs on with the prey it took (Animal.raid, Yard), and the most such prey weighs, a share
## of the beast's own mass: a heavier one it kills and eats where it lay.
const CARRIES_OFF := 8.0
const CARRIES := 0.5
## The days a hunter's kill lies before it rots away (the drop's day, see add_drop).
const ROT_DAYS := 3.0
## Seconds between the looks for bodies taken or gone (see _step_bodies).
const BODY_EVERY := 2.0
## The chance a bird that pecks, awake and calm, looks round for a ripe bed when it thinks (twice a second or so).
const PECK_LOOK := 0.05
## How near the middle of its bed a bird pecks, in world units.
const PECK_REACH := 0.3

## The bodies of beasts on the ground: [chunk key, the drop (see WorldData.drops)], noted
## as they are left (note_body) and when the wildlife starts (find_bodies).
var bodies := []
var _body_timer := 0.0

## A body changed or was eaten in chunk `key` (the session tells the players' drops).
signal bodies_changed(key: Vector2i)


## Notes body `d` lying in chunk `key` for the eaters to find.
func note_body(key: Vector2i, d: Array) -> void:
	if not d.is_empty():
		bodies.append([key, d])


## Notes every body on the ground the world holds (after a load).
func find_bodies() -> void:
	bodies.clear()
	for key: Vector2i in world.drops:
		for d: Array in world.drops[key]:
			if _is_body(d):
				bodies.append([key, d])


static func _is_body(d: Array) -> bool:
	return d.size() > 3 and d[3] is Dictionary and d[3].has("body")


## Whether body `b` (see bodies) still lies there.
func _lies(b: Array) -> bool:
	for d: Array in world.drops.get(b[0], []):
		if is_same(d, b[1]):
			return true
	return false


## Forgets the bodies taken or rotted away, now and then.
func _step_bodies(delta: float) -> void:
	_body_timer -= delta
	if _body_timer > 0.0:
		return
	_body_timer = BODY_EVERY
	for i in range(bodies.size() - 1, -1, -1):
		if not _lies(bodies[i]):
			bodies.remove_at(i)


## A hunter catches its prey: prey it can swallow (WHOLE), or one that leaves no body (no
## `death` frames to lie on, no `carcass`), is gone at once and the hunter fed; a bigger
## one lies where it fell and the hunter starts eating it.
func _catch(a: Animal, spec: Dictionary) -> void:
	if a.state != "hunt" or a.prey == null or a.prey.gone or a.pos.distance_to(a.prey.pos) >= _catch_reach(a, a.prey) \
			or (a.prey.aloft() and not spec.flies):
		super._catch(a, spec)
		return
	var prey := a.prey
	if prey == a.raid and carries_off(spec, prey):
		# Off with it, eaten elsewhere (Yard): no body.
		_remove(prey)
		a.prey = null
		a.raid = null
		a.hunger = 0.0
		a.hurt = CARRIES_OFF
		a.hurt_from = prey.pos
		a.think = 0.0
		carried_off.emit(a, prey)
		return
	var body := _leave_body(prey, spec)
	if body.is_empty():
		super._catch(a, spec)
		return
	var raided := prey == a.raid
	_remove(prey)
	a.prey = null
	a.raid = null
	_start_meal(a, body)
	if raided:
		# Too big to carry: it eats where it killed it.
		carried_off.emit(a, prey)


## Whether a beast of species `by` come by night for `prey` carries it off (CARRIES).
static func carries_off(by: Dictionary, prey: Animal) -> bool:
	return AiRules.SPECIES[prey.kind].mass <= by.mass * CARRIES


## Leaves the body of `prey` killed by a hunter of species `by`, [] when it is eaten
## whole instead (see _catch).
func _leave_body(prey: Animal, by: Dictionary) -> Array:
	var ps: Dictionary = AiRules.SPECIES[prey.kind]
	return [] if prey.aloft() or ps.mass <= by.mass * WHOLE else _lay_down(prey)


## Animal `a` dies where it stands by no one's hand (a kept one starved, Yard): its body lies there, when its species
## leaves one and its land is in memory.
func die(a: Animal) -> void:
	_lay_down(a)
	_remove(a)


## The body of animal `prey` left where it stands ([chunk key, the drop], see bodies), [] for a species that leaves none
## (no `death` frames to lie on, no `carcass`).
func _lay_down(prey: Animal) -> Array:
	var ps: Dictionary = AiRules.SPECIES[prey.kind]
	if int(ps.get("death", 0)) <= 0 or ps.carcass == "" or not Items.has(ps.carcass):
		return []
	var way: Vector2 = prey.vel if prey.vel.length() > 0.1 else Vector2(prey.facing, 0.0)
	var until: float = clock.now() + ROT_DAYS if clock != null else -1.0
	var d: Array = world.add_drop(ps.carcass, prey.pos, way.angle(), body_data(prey), until)
	if d.is_empty():
		return []
	var key := WorldData.chunk_key(floori(prey.pos.x / CELL), floori(prey.pos.z / CELL))
	note_body(key, d)
	bodies_changed.emit(key)
	return [key, d]


## Animal `a` goes to eat body `b` (see bodies).
func _start_meal(a: Animal, b: Array) -> void:
	a.state = "eat"
	a.cause = str(b[1][3].body) if _is_body(b[1]) else str(b[1][0])
	a.chewed = 0.0
	a.meal = b
	a.idle = 0.0
	var at: Vector3 = b[1][1]
	var off := Vector3(a.pos.x - at.x, 0.0, a.pos.z - at.z)
	off = off.normalized() if off.length() > 0.01 else Vector3(rng.randf_range(-1.0, 1.0), 0.0, 1.0).normalized()
	a.target = at + off * (a.radius + EAT_REACH * 0.5)
	if AiRules.SPECIES[a.kind].flies and not a.flying:
		_lift_off(a)


## Whether thing `d` lying on the ground is food of one of the sorts `sorts` (its item's `lures`) that no one gathers there (what
## nature let fall lies its time, WorldData.lies_light).
static func _lures(d: Array, sorts: Array) -> bool:
	return d.size() > 3 and Items.get_item(d[0]).get("lures", "") in sorts and not WorldData.lies_light(d)


## The nearest food of the sorts `sorts` lying within `reach` of beast `a` (WildlifeForage).
func _food_near(_a: Animal, _spec: Dictionary, _reach: float, _sorts: Array) -> Array:
	return []


## The nearest body in sight of meat eater `a` that it can get to, [] for none: a walker
## only to one not in the water.
func _body_near(a: Animal, spec: Dictionary) -> Array:
	var best := []
	var best_d: float = spec.sight
	for b: Array in bodies:
		var at: Vector3 = b[1][1]
		var d := a.pos.distance_to(at)
		if d < best_d and (spec.flies or water_top(at.x, at.z) == -INF):
			best = b
			best_d = d
	return best


## What a hungry meat eater does about the bodies: goes on eating the one it eats, or
## goes to the nearest it sees (SCAVENGE); false when it has none to eat.
func _feeds(a: Animal, spec: Dictionary) -> bool:
	if not "meat" in spec.diet or spec.swims or a.owner >= 0:
		return false
	if a.state == "eat" and not a.meal.is_empty() and a.hunger > 0.0 and _lies(a.meal):
		return true
	a.meal = []
	if a.hunger < SCAVENGE or a.balked > 0.0:
		return false
	var b := _body_near(a, spec)
	if b.is_empty() or not _lies(b):
		b = _food_near(a, spec, spec.sight, MEAT)
	if b.is_empty():
		return false
	if not spec.flies and walks_to(a, b[1][1]) <= 0.0:
		# A fence or a step is between: one with a `nose` looks for a way (WildlifeForage), the others let it be.
		a.balked = BALKED
		return false
	_start_meal(a, b)
	return true


## Animal `a` eating, every step: by its body it eats (MEAL in EAT_TIME) till it is fed or
## the body is gone; the body turns `gnawed` past GNAWED and is gone eaten whole.
func _eat_step(a: Animal, spec: Dictionary, dt: float) -> void:
	if a.meal.is_empty() or not _lies(a.meal):
		a.meal = []
		a.state = "wander"
		return
	var d: Array = a.meal[1]
	var at: Vector3 = d[1]
	if Vector2(a.pos.x - at.x, a.pos.z - at.z).length() > a.radius + EAT_REACH or a.flying:
		return
	a.target = a.pos
	if not _is_body(d):
		_eat_piece(a, spec, d, dt)
		return
	var bite := minf(dt / EAT_TIME, a.hunger)
	a.hunger -= bite
	var whole: float = AiRules.SPECIES[str(d[3].body)].mass
	var was: float = d[3].get("left", 1.0)
	var left: float = was - bite * spec.mass * MEAL / whole
	var key: Vector2i = a.meal[0]
	world.note_drop(floori(at.x / CELL), floori(at.z / CELL), d)
	if left <= 0.0:
		var list: Array = world.drops[key]
		for i in list.size():
			if is_same(list[i], d):
				world.take_drop(key, i)
				break
		a.meal = []
		bodies_changed.emit(key)
	else:
		d[3].left = left
		var gnawed: String = Items.get_item(d[0]).get("gnawed", "")
		if left < GNAWED and was >= GNAWED and gnawed != "" and Items.has(gnawed):
			d[0] = gnawed
			bodies_changed.emit(key)
	if a.meal.is_empty() or a.hunger <= 0.0:
		a.meal = []
		a.state = "wander"
		a.idle = rng.randf_range(LINGER.x, LINGER.y)


## Animal `a` eats at heap `d` of food (not a body): one thing of it in PIECE_TIME, till it is fed or none is left.
func _eat_piece(a: Animal, spec: Dictionary, d: Array, dt: float) -> void:
	a.chewed += dt
	if a.chewed < PIECE_TIME:
		return
	a.chewed = 0.0
	a.hunger = maxf(0.0, a.hunger - maxf(PIECE_FEEDS, float(Items.get_item(d[0]).get("weight", 0.0)) / (spec.mass * MEAL)))
	var key: Vector2i = a.meal[0]
	var n: int = d[3].get("n", 1) if d[3] is Dictionary else int(d[3])
	world.note_drop(floori(d[1].x / CELL), floori(d[1].z / CELL), d)
	if n <= 1:
		var list: Array = world.drops[key]
		for i in list.size():
			if is_same(list[i], d):
				world.take_drop(key, i)
				break
	elif d[3] is Dictionary:
		d[3].n = n - 1
	else:
		d[3] = n - 1
	bodies_changed.emit(key)
	if n <= 1 or a.hunger <= 0.0:
		a.meal = []
		a.state = "wander"
		a.idle = rng.randf_range(LINGER.x, LINGER.y)


## What a bird that pecks (`pecks` seconds a bed) does about the ripe beds: goes on to the one it chose and pecks
## there, then takes its share (ActionsFarm.peck); now and then (PECK_LOOK) it chooses the nearest it sees that no
## scarecrow keeps. False when it has no bed to go to.
func _pecks(a: Animal, spec: Dictionary) -> bool:
	var secs: float = spec.get("pecks", 0.0)
	if secs <= 0.0 or farm == null or a.owner >= 0:
		a.bed = null
		return false
	if a.state == "peck" and a.bed != null:
		if not farm.peckable(a.bed) or _kept(a.bed):
			# Reaped, pecked by another, or a scarecrow put up by it since.
			a.bed = null
			a.state = "wander"
			a.cause = ""
			return false
		if a.flying or Vector2(a.pos.x - a.target.x, a.pos.z - a.target.z).length() > PECK_REACH:
			return true
		if a.cause != "pecking":
			a.cause = "pecking"
			a.idle = secs
			return true
		if a.idle > 0.0:
			return true
		farm.peck(a.bed, spec.get("peck_takes", 0.5))
		a.bed = null
		a.state = "wander"
		a.cause = ""
		a.idle = rng.randf_range(LINGER.x, LINGER.y)
		return true
	a.bed = null
	if rng.randf() > PECK_LOOK:
		return false
	var bed: Variant = farm.bird_bed(a.pos, spec.sight, _kept)
	if bed == null:
		return false
	a.bed = bed
	a.state = "peck"
	a.cause = "peck"
	a.idle = 0.0
	var x: float = (bed.x + rng.randf_range(0.3, 0.7)) * CELL
	var z: float = (bed.z + rng.randf_range(0.3, 0.7)) * CELL
	a.target = Vector3(x, _floor(spec, x, z), z)
	if spec.flies:
		_lift_off(a)
	return true


## Whether a scarecrow keeps the birds off bed `cell` (_scarecrows: it is within one's reach).
func _kept(cell: Vector3i) -> bool:
	for s: Array in _scarecrows:
		var at: Vector3 = s[0]
		if Vector2((cell.x + 0.5) * CELL - at.x, (cell.z + 0.5) * CELL - at.z).length() <= s[1]:
			return true
	return false


## The scarecrow that frightens bird `a` that pecks (of species `spec`) off where it is on the ground, null for none:
## the middle of the first whose reach it is within.
func _scarecrow_near(a: Animal, spec: Dictionary) -> Variant:
	if spec.get("pecks", 0.0) <= 0.0 or a.aloft() or a.owner >= 0:
		return null
	for s: Array in _scarecrows:
		var at: Vector3 = s[0]
		if Vector2(a.pos.x - at.x, a.pos.z - at.z).length() <= s[1]:
			return at
	return null
