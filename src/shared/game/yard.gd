extends "res://src/shared/game/yard_flock.gd"
## The yard (decision 239, backlog 2х.10): how the tame animals that are kept live. A kept one is a tame
## animal whose species `eats`; it eats and drinks what is set down round where it was told to stay
## (yard_base.gd), gives wool, eggs and feathers by the days it was well kept and has its young
## (yard_flock.gd), and sleeps the night here.
## A kept animal never dies of hunger: with nothing to eat or drink it only gives nothing.
## The yard lives by the game's days gone by, not by the frames: one far from every player, on
## ground not in memory, goes on the same (what grows and flows round it as it was last seen),
## so a feeder filled for a week feeds for a week; one near the players walks to its feeder, its nest or
## its coop first (Animal.going, WildlifeSpawn._keep_by_owner).
##
## The night: one whose species' `roost` is `coop`, told to stay, sleeps out of its waking hours in the nearest
## coop near with room (Wildlife.house: it is out of sight till the morning), else by a nest under a roof,
## else where it is. At midnight it is seen whether it has a roof over it: a night in the open makes what it
## gives grow ROUGH_PACE as fast till the next midnight, and marks it as wanting a roof (needs).
##
## The beast of the night (the fox): while a player near is awake, a wild one of a species that `raids`, hunts such
## birds and lives in that land comes for one asleep in the open, on average once in RAID_DAYS days of
## darkness, and once a night at most to one player's animals. It comes out of sight, trots up to the
## bird (Animal.raid; no fence stops it), carries it off and leaves some of what the bird `sheds`. A person near, a
## fire, a light or a blow frightens it off as any wild one, and it does not come back that night; nor does it
## come in the night the world was opened in.
## A rule of the server: it tells what changed by its signals.

## Of the days of darkness, how many go by on average between two visits of a beast.
const RAID_DAYS := 1.0
## How near a player (awake) must be to a bird for one to come, and how far from the bird it comes from at most
## (world units; it is Wildlife.NEAR from the players at least, as all that come later).
const RAID_NEAR := 24.0
const RAID_FROM := 32.0
## Seconds it has to get at the bird, and to be gone out of sight after.
const RAID_TIME := 45.0
const RAID_LEAVES := 30.0
## How many of what the bird sheds it leaves.
const RAID_SHEDS := 3

## The beasts out now, by the owner of the bird each came for: {"beast", "left": seconds, "home": it is on its way
## back, "made": it was not about before}; the night (_night) the last came to each owner's.
var _out := {}
var _raided := {}
## The night the world was opened in.
var _quiet := -1
## The coops one came out of in this look: they come out one by one.
var _opened := {}


## The yard over `seconds` of play (see the top): every EVERY seconds the days gone by since
## the last look are lived by each kept animal.
func step(seconds: float) -> void:
	_wait -= seconds
	if _wait > 0.0 or wildlife == null or clock == null:
		return
	_wait = EVERY
	var now: float = clock.now()
	if _quiet < 0:
		_quiet = _night()
	var days := 0.0 if _at < 0.0 else clampf(now - _at, 0.0, DAYS_MOST)
	var midnight := _at >= 0.0 and floorf(now) > floorf(_at)
	_at = now
	_opened = {}
	var there := {}
	# A copy: what is lived may add animals or take them.
	for a in wildlife.animals + wildlife.housed:
		if (a.gone and a.coop == null) or not tended(a):
			continue
		if kept(a):
			a.going_left = maxf(0.0, a.going_left - EVERY)
			if days > 0.0:
				live(a, days)
			if a.gone and a.coop == null:
				continue
			_sleep(a, midnight, a.near and days <= NO_WALK)
			if a.going_left <= 0.0:
				# Nothing waits for it any more where it went.
				a.going = Vector3.INF
		there[a.id] = true
		if a.coop == null:
			tell(a)
	if _told.size() > there.size():
		for id: int in _told.keys():
			if not there.has(id):
				_told.erase(id)
	_step_beasts(days)


## The number of the night now: from noon to noon.
func _night() -> int:
	return floori(clock.now() + 0.5)


# --- Sleep ------------------------------------------------------------------------------

## Kept animal `a` at this time of the day (see the top): to bed at dusk, out in the morning.
func _sleep(a, midnight: bool, walks: bool) -> void:
	if AiRules.SPECIES[a.kind].roost != "coop":
		return
	if midnight and a.stay.is_finite():
		a.rough = not _sheltered(a)
	var dark := not AiRules.is_active(a.kind, clock.daylight())
	if a.coop != null:
		var e: Dictionary = placed.at(a.coop)
		var stands: bool = not e.is_empty() and e.cell == a.coop and is_coop(e)
		if stands and (dark or a.brood != null or _opened.has(a.coop)):
			return
		_opened[a.coop] = true
		wildlife.let_out(a, _way_out(a, e if stands else {}))
		return
	if a.brood != null:
		return
	if not dark or not a.stay.is_finite() or a.hurt > 0.0:
		a.still = false
		return
	var coop := _coop_for(a)
	if not coop.is_empty():
		a.still = false
		if not walks or _comes(a, coop):
			wildlife.house(a, coop.cell)
		return
	if a.still:
		return
	if not roofed(a.pos):
		var nest := _roofed_nest(a)
		if not nest.is_empty():
			if walks and not _comes(a, nest):
				return
			a.pos = _under(nest, a)
	a.still = true
	a.going = Vector3.INF
	a.target = a.pos


## Whether animal `a` sleeps this night with a roof over it: in a coop, or where it lies; as last seen where the
## land is not in memory.
func _sheltered(a) -> bool:
	if a.coop != null or not _coop_for(a).is_empty():
		return true
	if not _known(a.pos):
		return not a.rough
	return roofed(a.pos) or (not a.still and not _roofed_nest(a).is_empty())


## Whether something is over the body that stands at `p` (world units) to keep the rain off: a roof, a cave's vault, a
## tent, a greenhouse.
func roofed(p: Vector3) -> bool:
	if not _known(p):
		return false
	var c := Vector3i(floori(p.x / CELL), floori(p.y / CELL + 0.01), floori(p.z / CELL))
	if world.roof_level(c.x, c.z) > c.y:
		return true
	return placed != null and (not placed.shelter_at(p).is_empty() or not placed.greenhouse_at(c.x, c.y, c.z).is_empty())


## The nearest coop near where animal `a` stays with room for it, {} for none.
func _coop_for(a) -> Dictionary:
	for e: Dictionary in nests_of(a):
		if is_coop(e) and has_room(e, a):
			return e
	return {}


## The nearest nest under a roof near where animal `a` stays, {} for none.
func _roofed_nest(a) -> Dictionary:
	for e: Dictionary in nests_of(a):
		if not is_coop(e) and roofed(PlacedScript.center(e)):
			return e
	return {}


## Where animal `a` lies down by nest `e` under a roof: beside it on a side under the roof too, else on it.
func _under(e: Dictionary, a) -> Vector3:
	var c := PlacedScript.center(e)
	var y: float = e.cell.y * CELL
	for i in 8:
		var at := _beside(e, Vector3(c.x, y, c.z) + Vector3.RIGHT.rotated(Vector3.UP, (_rng.randi() % 8) * PI / 4.0), a.radius)
		if roofed(at) and absf(wildlife.ground(at.x, at.z) - y) < 0.1:
			return at
	return Vector3(c.x, y, c.z)


## Where animal `a` comes out of coop `e`: on its side toward where it stays; there itself when the coop is gone
## or that side is shut.
func _way_out(a, e: Dictionary) -> Vector3:
	if e.is_empty():
		return a.stay if a.stay.is_finite() else a.pos
	var at := _beside(e, a.stay if a.stay.is_finite() else a.pos, a.radius)
	at.y = e.cell.y * CELL
	if _known(at):
		var y: float = wildlife.ground(at.x, at.z)
		if absf(y - at.y) > 1.5 * CELL:
			return a.stay if a.stay.is_finite() else at
		at.y = y
	return at


# --- The beast of the night -------------------------------------------------------------------

## The beasts of the night over a look, `days` long (see the top).
func _step_beasts(days: float) -> void:
	for owner: int in _out.keys():
		_beast_goes(owner)
	if days <= 0.0 or days > NO_WALK or _night() == _quiet:
		return
	var open := {}
	for a in wildlife.animals:
		if a.still and not a.gone and kept(a) and not _out.has(a.owner) and _raided.get(a.owner, -1) != _night() and exposed(a):
			if not open.has(a.owner):
				open[a.owner] = []
			open[a.owner].append(a)
	for owner: int in open:
		if _rng.randf() < 1.0 - exp(-days / RAID_DAYS):
			_raided[owner] = _night()
			call_beast(open[owner][_rng.randi() % open[owner].size()])


## Whether tame animal `a` may be taken where it is: asleep in the dark with no roof over it, someone awake near.
func exposed(a) -> bool:
	if not a.still or a.coop != null or AiRules.is_active(a.kind, clock.daylight()) or not _known(a.pos) or roofed(a.pos):
		return false
	for who in wildlife.people:
		if who.position.distance_to(a.pos) <= RAID_NEAR and not (who.has_method("asleep") and who.asleep()) \
				and not (who.has_method("is_dead") and who.is_dead()):
			return true
	return false


## A beast comes for tame animal `bird`: one about there already that no one sees, else one made out of sight; null when
## none that would lives there.
func call_beast(bird) -> Variant:
	var kinds := []
	for kind: String in AiRules.SPECIES:
		if comes_for(kind, bird.kind) and wildlife.wanted(kind) > 0.0:
			kinds.append(kind)
	var beast = null
	for a in wildlife.animals:
		if a.owner < 0 and a.kind in kinds and not a.near and a.raid == null and a.hurt <= 0.0 and a.pos.distance_to(bird.pos) <= RAID_FROM:
			beast = a
			break
	var made := beast == null
	while beast == null and not kinds.is_empty():
		beast = wildlife.come(kinds.pop_at(_rng.randi() % kinds.size()), bird.pos, RAID_FROM, Wildlife.NEAR)
	if beast == null:
		return null
	beast.raid = bird
	beast.over_fences = true
	beast.think = 0.0
	_out[bird.owner] = {"beast": beast, "left": RAID_TIME, "home": false, "made": made}
	return beast


## Whether wild beasts of `kind` come by night for tame ones of kind `bird` (a species that `raids`): such prey is
## food to them, and they are abroad at this hour.
func comes_for(kind: String, bird: String) -> bool:
	return AiRules.SPECIES[kind].raids and AiRules.is_food(kind, bird) and AiRules.is_active(kind, clock.daylight())


## The beast out for the birds of `owner` over a look: too slow, or its bird up and away, it goes home, as one with
## its bird or frightened off does (Wildlife); one made for the visit is gone once no one sees it.
func _beast_goes(owner: int) -> void:
	var r: Dictionary = _out[owner]
	var beast = r.beast
	r.left -= EVERY
	if beast.gone:
		_out.erase(owner)
		return
	if beast.raid != null and (r.left <= 0.0 or not exposed(beast.raid)):
		beast.raid = null
	if beast.raid != null:
		return
	if not r.home:
		r.home = true
		r.left = RAID_LEAVES
	if r.left <= 0.0 or not beast.near:
		_out.erase(owner)
		beast.over_fences = false
		if r.made and not beast.near:
			wildlife.send_off(beast)


## Beast `beast` carried tame animal `bird` off (Wildlife.carried_off): some of what it sheds is left there, and its
## owner is told.
func lost(beast, bird) -> void:
	var spec: Dictionary = AiRules.SPECIES[bird.kind]
	if spec.sheds != "" and Items.has(spec.sheds):
		_leave(bird.pos, spec.sheds, RAID_SHEDS)
	_tell_owner(bird, Lang.line("[carried_off_by_night]", [AiRules.SPECIES[beast.kind].title, spec.title]))
