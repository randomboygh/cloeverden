extends "res://src/shared/game/beasts/wildlife_forage.gd"
## Wildlife, the day of a beast (plan/design/creatures-ai.md: rules for all, kinds differ only by their data): it grows
## hungry over a day of the game, not over a minute, so a hunter hunts once or twice a day and lies up fed the rest;
## a walker goes to the water at dawn and at dusk, lies down at noon and stands under the trees while it rains, a flock
## with its lead. One that is wary looks up at whoever comes near before it runs (_alerted): who stops then is let be.
## A beast hurt to half its health limps (Animal.limps, WildlifeMove._move) till it mends.


## The longest a beast takes to grow hungry as by the clock's day, in seconds: with the real time on a day is a real one.
const LONGEST_DAY := 7200.0
## The seconds of a day of the game where there is no clock (the tests').
const PLAIN_DAY := 2400.0
## How much less hungry a plant eater is for a day of standing at its grass, and one that also eats meat (a bear): grass
## alone leaves it wanting. That one finds enough in the ground never to be hungrier than OMNIVORE_MOST: under BOLD_HUNGER,
## so it hunts no people.
const GRAZES := 8.0
const OMNIVORE_GRAZES := 0.7
const OMNIVORE_MOST := 0.65
## A hunter less hungry than this lies up.
const SATED := 0.35
## In how many days a beast hurt to nothing is whole again.
const MEND_DAYS := 2.0

## In how many days a beast that drank is as thirsty as it gets (1); from THIRSTY on it goes to the water at dawn and at
## dusk, at 1 at any hour it is awake. One that found no water near does without (DEW) for a while.
const DRINK_DAYS := 0.5
const THIRSTY := 0.6
const DEW := 0.2
## How far it looks for water, in cells, by rings this many cells apart, in so many directions; the longest it is on its
## way, and how long it drinks (seconds).
const WATER_REACH := 48
const WATER_RING := 3
const WATER_WAYS := 16
const WATER_WALK := 30.0
const DRINKS := 8.0
## The water this near (cells) is drunk from.
const BANK := 2
## The ground of a bank stands at most this many cells over the water.
const LOW_BANK := 1

## Rain this hard sends the walkers under the trees; how far they look for one (world units), how near its foot they
## stand, and seconds between two looks.
const RAIN_HIDES := 0.25
const COVER_REACH := 12.0
const COVER_AGAIN := 6.0
## Hungrier than this no rain keeps it.
const RAIN_HUNGER := 0.7

## A wary beast looks up at a person within this many times the distance they would frighten it from (Wildlife.notice), and
## at a beast that is a threat, not hunting, farther than ALERT_FAR of its sight. It looks for ALERT_CALM seconds after they
## last moved (ALERT_STILL world units), then goes back to what it did, and minds nothing they do from afar for EASED.
const ALERT := 1.5
const ALERT_FAR := 0.7
const ALERT_CALM := 3.0
const ALERT_STILL := 0.4
const ALERT_THINK := 0.25
const EASED := 8.0


## What `dt` seconds do to animal `a`, whatever it does.
func _live(a: Animal, spec: Dictionary, dt: float) -> void:
	var days := maxf(clock.days(dt), dt / LONGEST_DAY) if clock != null else dt / PLAIN_DAY
	var plants: bool = "plants" in spec.diet
	var most := OMNIVORE_MOST if plants and "meat" in spec.diet else 1.0
	if a.hunger < most:
		a.hunger = minf(most, a.hunger + days / float(spec.get("hunger_days", 1.0)))
	if plants and a.state == "wander" and not a.moving and not a.flying:
		a.hunger = maxf(0.0, a.hunger - days * (GRAZES if most == 1.0 else OMNIVORE_GRAZES))
	a.thirst = minf(1.0, a.thirst + days / DRINK_DAYS)
	a.errand = maxf(0.0, a.errand - dt)
	a.sniff = maxf(0.0, a.sniff - dt)
	a.balked = maxf(0.0, a.balked - dt)
	a.full = maxf(0.0, a.full - days)
	if a.fare != null and a.state != "eat":
		a.fare.left -= dt
	a.eased = maxf(0.0, a.eased - dt)
	a.cover_at = maxf(0.0, a.cover_at - dt)
	if a.state == "alert":
		a.alert += dt
	if a.owner < 0 and a.health > 0 and a.health < int(spec.health):
		a.mend += days / MEND_DAYS * int(spec.health)
		if a.mend >= 1.0:
			a.health = mini(int(spec.health), a.health + int(a.mend))
			a.mend = 0.0
			_see_limp(a)


## Whether wary animal `a` stands and looks at the one at `at` that is near but does not frighten it yet (`what`: "person"
## or a kind). Not one on the hunt or at its meal, nor one off the ground.
func _alerted(a: Animal, spec: Dictionary, at: Vector3, what: String) -> bool:
	if a.state in ["hunt", "eat", "peck"] or a.aloft() or a.climb or a.raid != null or spec.swims or a.hunger > BOLD_HUNGER and "meat" in spec.diet:
		return false
	var stirred := not a.watched.is_finite() or a.watched.distance_to(at) > ALERT_STILL
	if a.state != "alert":
		if a.eased > 0.0 or not stirred:
			return false
		a.state = "alert"
		a.alert = 0.0
		a.watched = at
	elif stirred:
		a.alert = 0.0
		a.watched = at
	elif a.alert >= ALERT_CALM:
		a.eased = EASED
		a.state = "wander"
		return false
	a.cause = what
	a.idle = 0.0
	a.target = a.pos
	a.think = minf(a.think, ALERT_THINK)
	if absf(at.x - a.pos.x) > 0.01:
		a.facing = signf(at.x - a.pos.x)
	return true


## What walker `a`, in peace and awake, does by the hour and the weather: true when that took its decision. A mate goes by
## its lead (null: it keeps alone).
func _day(a: Animal, spec: Dictionary, lead: Animal) -> bool:
	if spec.swims or spec.flies or clock == null:
		return false
	if lead != null and lead != a:
		return _with_lead(a, lead)
	if a.state == "drink":
		if a.errand > 0.0:
			return true
		a.thirst = 0.0
		a.idle = rng.randf_range(LINGER.x, LINGER.y)
		a.state = "wander"
		a.cause = ""
		return false
	return _goes_to_water(a, spec) or _hides_from_rain(a, spec) or _lies_up(a, spec)


## Mate `a` drinks and lies down as its lead `lead` does, once it is by it.
func _with_lead(a: Animal, lead: Animal) -> bool:
	if not lead.state in ["rest", "drink"] or lead.aloft() or a.pos.distance_to(lead.pos) > FLOCK_GAP:
		return false
	if lead.state == "drink" and not _by_bank(a.pos):
		return false
	a.state = lead.state
	a.cause = lead.cause
	a.target = a.pos
	return true


## Lead or lone animal `a`, thirsty, goes to the nearest fresh water at its hour and drinks there.
func _goes_to_water(a: Animal, spec: Dictionary) -> bool:
	if not spec.get("waters", true):
		return false
	if a.cause != "water":
		if a.thirst < THIRSTY or a.thirst < 1.0 and not clock.day_part() in ["dawn", "dusk"]:
			return false
		var pool: Variant = _water_near(a.pos)
		if pool == null:
			a.thirst = DEW
			return false
		a.pool = pool
		a.errand = WATER_WALK
		a.idle = 0.0
	elif a.state != "wander" or a.errand <= 0.0:
		# Something came between, or there is no way there.
		a.cause = ""
		a.thirst = DEW if a.errand <= 0.0 else a.thirst
		return false
	a.state = "wander"
	a.cause = "water"
	var to := Vector2(a.pool.x - a.pos.x, a.pool.z - a.pos.z)
	if _by_bank(a.pos) and (to.length() < 1.0 or a.target == a.pos):
		a.state = "drink"
		a.errand = DRINKS
		a.target = a.pos
		if absf(to.x) > 0.01:
			a.facing = signf(to.x)
		return true
	if a.target == a.pos and a.pool != a.pos and a.errand < WATER_WALK:
		# Stopped by a step or a trunk (_move): round it, by the same side each time.
		var aside := to.normalized().rotated(1.2 if a.id % 2 == 0 else -1.2) * 2.0
		a.target = a.pos + Vector3(aside.x, 0.0, aside.y)
	elif a.target == a.pool or a.errand == WATER_WALK or a.pos.distance_to(a.target) < 0.4:
		a.target = a.pool
	return true


## The nearest dry spot at the bank of fresh open water within WATER_REACH of `from` (world units), null for none: looked
## for along rays, ring after ring.
func _water_near(from: Vector3) -> Variant:
	var c := Vector2i(floori(from.x / CELL), floori(from.z / CELL))
	for r in range(WATER_RING, WATER_REACH + 1, WATER_RING):
		for i in WATER_WAYS:
			var way := Vector2.from_angle(TAU * i / WATER_WAYS)
			var at := c + Vector2i((way * r).round())
			var top := _fresh(at.x, at.y)
			if top < 0:
				continue
			# Back along the ray to the bank, if it is one to drink from and not a cliff.
			for back in range(r - 1, -1, -1):
				var on := c + Vector2i((way * back).round())
				var y: int = world.surface_y(on.x, on.y)
				if y > 0:
					var x := (on.x + 0.5) * CELL
					var z := (on.y + 0.5) * CELL
					if y - 1 - top <= LOW_BANK:
						return Vector3(x, ground(x, z), z)
					break
	return null


## The top level of the open fresh water of column x, z of the land kept, -1 for none.
func _fresh(x: int, z: int) -> int:
	if world.chunk_at(x, z) == null or world.surface_y(x, z) != -1:
		return -1
	var bits: int = world.water_col(x, z)
	var top := WorldData.top_level(bits) if bits != 0 else -1
	return -1 if top < 0 or world.sea(x, top, z) else top


func _by_bank(at: Vector3) -> bool:
	var x := floori(at.x / CELL)
	var z := floori(at.z / CELL)
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		for d in range(1, BANK + 1):
			var top := _fresh(x + way.x * d, z + way.y * d)
			if top >= 0 and floori(at.y / CELL + 0.01) - 1 - top <= LOW_BANK:
				return true
	return false


## Lead or lone animal `a` stands under the nearest tree while it rains.
func _hides_from_rain(a: Animal, spec: Dictionary) -> bool:
	if spec.after_rain or clock.rain < RAIN_HIDES or a.hunger > RAIN_HUNGER \
			or clock.dry_in(world.biome_at(floori(a.pos.x / CELL), floori(a.pos.z / CELL))):
		a.cover = Vector3.INF
		if a.cause == "shelter":
			a.cause = ""
		return false
	if not a.cover.is_finite():
		if a.cover_at > 0.0:
			return false
		a.cover_at = COVER_AGAIN
		a.cover = _cover_near(a.pos)
		if not a.cover.is_finite():
			return false
		a.target = a.cover
	a.state = "wander"
	a.cause = "shelter"
	a.idle = 0.0
	if a.target == a.pos and not _covered(a.pos):
		# It cannot get there: another one in a while.
		a.cover = Vector3.INF
		return false
	return true


## The nearest spot under a crown within COVER_REACH of `from`, INF for none; a few looks along each of the rays.
func _cover_near(from: Vector3) -> Vector3:
	if _covered(from):
		return from
	for r in range(1, int(COVER_REACH) + 1):
		for i in 8:
			var way := Vector2.from_angle(TAU * (i + 0.5 * (r % 2)) / 8.0) * r
			var at := Vector3(from.x + way.x, 0.0, from.z + way.y)
			if not _covered(at):
				continue
			at.y = ground(at.x, at.z)
			if at.y > 0.0 and absf(at.y - from.y) < MAX_STEP * 4.0:
				return at
	return Vector3.INF


## Whether a crown is over the ground at `at`, and no trunk stands there.
func _covered(at: Vector3) -> bool:
	var x := floori(at.x / CELL)
	var z := floori(at.z / CELL)
	var y: int = world.surface_y(x, z)
	return y > 0 and world.leaf_col(x, z) >> y != 0 and world.get_cell(x, y - 1, z) != Mat.LOG


## Lead or lone animal `a` lies down: a hunter that has eaten, one of the day at noon (its species' `naps`: the share of a day).
func _lies_up(a: Animal, spec: Dictionary) -> bool:
	var why := ""
	if not "plants" in spec.diet:
		if a.hunger < SATED:
			why = "fed"
	elif spec.active == "day" and absf(clock.sun_time() - 0.5 + (a.id % 5 - 2) * 0.01) < float(spec.get("naps", 0.0)) * 0.5:
		why = "noon"
	if why == "":
		return false
	a.state = "rest"
	a.cause = why
	a.target = a.pos
	return true
