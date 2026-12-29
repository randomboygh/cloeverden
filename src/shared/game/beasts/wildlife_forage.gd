extends "res://src/shared/game/beasts/wildlife_feed.gd"
## Wildlife, the beasts that come to food (docs/systems/wildlife/food.md; backlog 2ав line 5): a kind with a `nose` scents
## what it `forages` that many cells off (meat and fish left on the ground, a body; ripe beds and roots or fruit thrown down)
## and walks there, a flock behind its lead. Meat draws it hungry and at any hour, the beds from dusk to dawn, and after a
## meal it lets both be a while. What people do keeps it off: things in a chest are not scented, a fire's reach is never
## walked into, and a fence stops it, for its way is looked for over the ground it walks (WayIn): with no way in it goes round
## the fence a while and leaves. No beast breaks anything.


const WayIn := preload("res://src/shared/game/beasts/way_in.gd")
const SummerSteam := preload("res://src/shared/game/nature/summer_steam.gd")

## How much farther off one stepping quietly frightens a beast that looks at them (`alert`).
const ALERT_NOTICE := 1.25

## Seconds between two times a beast scents about, and between those of a mate whose lead found something.
const SNIFF_EVERY := 5.0
const SNIFF_MATE := 1.0
## The longest it is on its way to food, and how long it goes round a fence with no way in (seconds).
const FARE_TIME := 60.0
const PROWL := 14.0
## After a meal, and after food it could not get at, it goes for none this many days of the game.
const FULL_DAYS := 0.5
const GAVE_UP_DAYS := 0.12
## How hungry the smell of food makes one that grazes all day (it is fed at 0).
const APPETITE := 0.5
## Seconds a beast eats at a ripe bed.
const CROP_TIME := 7.0
## Cells of a way looked at in a tick, for one beast at a time.
const FARE_LOOKS := 12
## The parts of the day (Clock.day_part) the beds draw them in.
const BED_HOURS := ["dusk", "night", "dawn"]


## Food a beast is on its way to, or a bed it eats at.
class Fare:
	## The thing on the ground ([chunk key, the drop], as Wildlife.bodies), [] for a bed; the bed's cell, null for a thing.
	var thing := []
	var bed: Variant = null
	## The feeder it nibbles out of (its species' `nibbles`), {} for the others.
	var crib := {}
	## Where it is, the way there where something stands between (WayIn, null: straight on), and the seconds left to get there.
	var at := Vector3.ZERO
	var way = null
	var left := FARE_TIME
	## Whether it set off, whether it found no way in, the beds eaten so far, and the seconds left at this one.
	var off := false
	var shut := false
	var eaten := 0
	var chew := CROP_TIME


## Animal `a`, one of a kind that `nibbles`, ate at a bed or out of a feeder.
signal nibbled(a: Animal)

## The beasts whose way to food is looked for, one after another.
var _faring: Array[Animal] = []


## The ways to food are looked for a little farther, with every tick of the animals.
func step_fares() -> void:
	while not _faring.is_empty():
		var a := _faring[0]
		if a.gone or a.fare == null or a.fare.way == null or a.fare.way.state != WayIn.LOOKING:
			_faring.pop_front()
			continue
		a.fare.way.look(FARE_LOOKS)
		return


## What wild animal `a` does about food it scents: true when that took its decision. `lead`: of its flock, null for none.
func _forages(a: Animal, spec: Dictionary, lead: Animal) -> bool:
	if int(spec.get("nose", 0)) <= 0 or a.owner >= 0:
		return false
	if a.fare == null:
		if a.state == "eat" and not a.meal.is_empty() and a.hunger > 0.0 and _lies(a.meal):
			return true
		if a.sniff > 0.0:
			return false
		var mate := lead != null and lead != a
		a.sniff = (SNIFF_MATE if mate else SNIFF_EVERY) * (0.8 + 0.04 * (a.id % 11))
		if a.full > 0.0 or mate and lead.fare == null and lead.state != "eat":
			return false
		a.fare = _scent(a, spec)
		if a.fare == null:
			return false
	return _fares(a, spec)


## The nearest food animal `a` scents within its `nose` that nothing it knows of keeps it from, null for none.
func _scent(a: Animal, spec: Dictionary) -> Fare:
	var reach: float = spec.nose * CELL
	var best: Fare = null
	var best_d := INF
	if not "meat" in spec.diet or a.hunger >= SCAVENGE:
		var b := _food_near(a, spec, reach, spec.forages)
		if not b.is_empty():
			best = Fare.new()
			best.thing = b
			best.at = b[1][1]
			best_d = a.pos.distance_to(best.at)
		if "crops" in spec.forages and farm != null and clock != null and clock.day_part() in BED_HOURS:
			var bed: Variant = farm.bird_bed(a.pos, minf(reach, best_d), _unfit_bed.bind(a, spec))
			if bed != null:
				best = Fare.new()
				best.bed = bed
				best.at = _on_bed(bed)
	if float(spec.get("nibbles", 0)) > 0 and placed != null:
		for e: Dictionary in placed.feeders:
			var at := _by_crib(e)
			var d := a.pos.distance_to(at)
			if d < minf(reach, best_d) and in_crib(e) != "" and _fit(a, spec, at):
				best = Fare.new()
				best.crib = e
				best.at = at
				best_d = d
	return best


## What a mouse eats out of feeder `e`: the first thing in it that is not meat, "" for nothing.
func in_crib(e: Dictionary) -> String:
	for s: Variant in e.items.slots:
		if s != null and Items.get_item(s[0]).get("lures", "") != "meat":
			return s[0]
	return ""


## Where a mouse stands at feeder `e`: before it, seen from the south.
func _by_crib(e: Dictionary) -> Vector3:
	var c := Placed.center(e)
	return Vector3(c.x, e.cell.y * CELL, c.z + Placed.size_of(e.item) * 0.5 * CELL + 0.1)


## The nearest thing on the ground within `reach` of beast `a` (world units) that is food of one of the sorts `sorts` ("meat",
## "crops": an item's `lures`; a body is meat), as [chunk key, the drop], [] for none. What nature let fall (it lies its
## time) is left to those who gather.
func _food_near(a: Animal, spec: Dictionary, reach: float, sorts: Array) -> Array:
	var best := []
	var best_d := reach
	var lo := WorldData.chunk_key(floori((a.pos.x - reach) / CELL), floori((a.pos.z - reach) / CELL))
	var hi := WorldData.chunk_key(floori((a.pos.x + reach) / CELL), floori((a.pos.z + reach) / CELL))
	for kz in range(lo.y, hi.y + 1):
		for kx in range(lo.x, hi.x + 1):
			var key := Vector2i(kx, kz)
			for d: Array in world.drops.get(key, []):
				var at: Vector3 = d[1]
				var off := a.pos.distance_to(at)
				if off >= best_d or not (("meat" in sorts) if _is_body(d) else _lures(d, sorts)) or not _fit(a, spec, at):
					continue
				best = [key, d]
				best_d = off
	return best


## Whether beast `a` would go to food at `at`: no fire keeps it off there, no water lies over it, and nobody it fears stands by.
func _fit(a: Animal, spec: Dictionary, at: Vector3) -> bool:
	if _fire_near(a, spec, at) != null or not spec.flies and water_top(at.x, at.z) > -INF:
		return false
	if AiRules.is_threat(a.kind, AiRules.HUMAN):
		for who in people:
			if at.distance_to(who.position) < notice(a, spec.sight, who):
				return false
	return true


## How near person `who` comes before animal `a` that fears people, of `sight`, takes
## fright: WARY of its sight, QUIET_NOTICE (FISH_NOTICE a fish) of that while they step
## quietly (Character.quiet: stalking, the user's pick 2026-12-02), less by their skill of
## hunting (SkillSet.stealth, up to 30 % at its last level); its whole sight once it flees.
## Nearer in the steam after a summer rain (SummerSteam), and the more it trusts people (Bonds.wary). `who` without `quiet` (a test's stand-in) is never quiet.
func notice(a: Animal, sight: float, who) -> float:
	if a.state == "flee":
		return sight
	sight *= SummerSteam.hides(clock, world, who.position) * Bonds.wary(a)
	if who.has_method("quiet") and who.quiet():
		var skill: float = who.skills.stealth("hunt") if "skills" in who else 1.0
		if a.state == "alert":
			# It looks at them already: one who goes on toward it is noticed sooner than one who waits till it turns away.
			skill = minf(skill * ALERT_NOTICE, 1.0 / QUIET_NOTICE)
		return sight * WARY * (FISH_NOTICE if dives(AiRules.SPECIES[a.kind]) else QUIET_NOTICE) * skill
	return sight * WARY


## Whether beast `a` leaves ripe bed `cell` be: not fit to go to (_fit), or another of its kind is at it.
func _unfit_bed(cell: Vector3i, a: Animal, spec: Dictionary) -> bool:
	for o: Animal in _kin().get(a.kind, []):
		if o != a and o.fare != null and o.fare.bed == cell:
			return true
	return not _fit(a, spec, _on_bed(cell))


func _on_bed(cell: Vector3i) -> Vector3:
	var x := (cell.x + 0.5) * CELL
	var z := (cell.z + 0.5) * CELL
	return Vector3(x, ground(x, z), z)


## Animal `a` on its way to its food (Fare), or at a bed: false once it has given it up.
func _fares(a: Animal, spec: Dictionary) -> bool:
	var f: Fare = a.fare
	if a.state == "eat" and (f.bed != null and farm.peckable(f.bed) or not f.crib.is_empty()):
		return true
	var there: bool = farm.peckable(f.bed) if f.bed != null else _lies(f.thing) if f.crib.is_empty() \
			else is_same(placed.at(f.crib.cell), f.crib) and in_crib(f.crib) != ""
	if not there or f.left <= 0.0 or _fire_near(a, spec, f.at) != null or f.way != null and f.way.state == WayIn.LOST:
		_leave_fare(a, GAVE_UP_DAYS)
		return false
	if Vector2(a.pos.x - f.at.x, a.pos.z - f.at.z).length() <= a.radius + EAT_REACH * 0.5 and walks_to(a, f.at) > 0.0:
		_begin_fare(a)
		return true
	if f.way == null and (a.target == a.pos if f.off else walks_to(a, f.at) <= 0.0):
		# Something stands in the way: round it, or in by a gap.
		f.way = WayIn.new(self, spec, a.pos, f.at)
		_faring.append(a)
	a.state = "wander"
	a.cause = "food"
	a.idle = 0.0
	f.off = true
	if f.way == null:
		a.target = f.at
		return true
	a.think = WAY_THINK
	a.target = f.way.next(a.pos, f.at)
	if f.way.state == WayIn.LOOKING and not a in _faring:
		# A gate was shut before it.
		_faring.append(a)
	elif f.way.state == WayIn.SHUT and not f.shut:
		f.shut = true
		f.left = minf(f.left, PROWL + a.pos.distance_to(f.at) / (spec.speed * STROLL))
	return true


## Animal `a` has come to its food and starts eating.
func _begin_fare(a: Animal) -> void:
	var f: Fare = a.fare
	a.hunger = maxf(a.hunger, APPETITE)
	if f.bed == null and f.crib.is_empty():
		_leave_fare(a, FULL_DAYS)
		_start_meal(a, f.thing)
		return
	a.state = "eat"
	a.cause = world.field_at(f.bed)[0] if f.bed != null else "crib"
	a.meal = []
	a.idle = 0.0
	a.target = a.pos
	f.chew = CROP_TIME
	if absf(f.at.x - a.pos.x) > 0.01:
		a.facing = signf(f.at.x - a.pos.x)


## Animal `a` goes for no food any more, and for none for `days` of the game.
func _leave_fare(a: Animal, days: float) -> void:
	if a.fare == null:
		return
	a.fare = null
	a.full = maxf(a.full, days)
	if a.state in ["wander", "eat"]:
		a.state = "wander"
		a.cause = ""
		a.target = a.pos


## As WildlifeFeed's, and at a bed: its share of the harvest is eaten in CROP_TIME (ActionsFarm.peck), then the next one, as
## many as its species' `crop_beds`.
func _eat_step(a: Animal, spec: Dictionary, dt: float) -> void:
	if a.fare == null or a.fare.bed == null and a.fare.crib.is_empty():
		super._eat_step(a, spec, dt)
		return
	var f: Fare = a.fare
	a.target = a.pos
	f.chew -= dt
	if f.chew > 0.0:
		return
	if spec.nibbles > 0:
		nibbled.emit(a)
	if f.bed == null:
		var food := in_crib(f.crib)
		if food != "":
			f.crib.items.remove(food, spec.nibbles)
		a.hunger = 0.0
		_leave_fare(a, FULL_DAYS)
		return
	if farm.peckable(f.bed):
		farm.peck(f.bed, spec.crop_takes)
	f.eaten += 1
	if f.eaten < int(spec.crop_beds):
		var bed: Variant = farm.bird_bed(a.pos, spec.sight, _unfit_bed.bind(a, spec))
		if bed != null:
			var next := Fare.new()
			next.bed = bed
			next.at = _on_bed(bed)
			next.eaten = f.eaten
			a.fare = next
			a.state = "wander"
			a.think = 0.0
			return
	a.hunger = 0.0
	_leave_fare(a, FULL_DAYS)
	a.idle = rng.randf_range(LINGER.x, LINGER.y)
