extends "res://src/shared/game/yard_flock.gd"
## The yard (decision 239, backlog 2х.10): how the tame animals that are kept live. A kept one is a tame
## animal whose species `eats`; it eats and drinks what is set down round where it was told to stay
## (yard_base.gd), gives wool, eggs and feathers by the days it was well kept and has its young
## (yard_flock.gd), and sleeps the night here.
## With nothing to eat or drink it gives nothing; one whose species `starves_days` (a hen) dies after so many days
## with nothing to eat while its owner or one of their team is in the world.
## The yard lives by the game's days gone by, not by the frames: one far from every player, on
## ground not in memory, goes on the same (what grows and flows round it as it was last seen),
## so a feeder filled for a week feeds for a week; one near the players walks to its feeder, its nest or
## its coop first (Animal.going, WildlifeSpawn._keep_by_owner).
##
## The night: one whose species' `roost` is `coop`, told to stay, sleeps out of its waking hours in the nearest
## coop near with room (Wildlife.house: it is out of sight till the morning), else by a nest under a roof,
## else where it is. At midnight it is seen whether it has a roof over it: a night in the open makes what it
## gives grow ROUGH_PACE as fast till the next midnight, and marks it as wanting a roof (needs). After midnight it
## leaves the droppings of its days (its species' `dung`): those of a coop in one heap beside it, never among the eggs,
## else where it lies; on land not in memory they wait till someone comes.
##
## One whose `roost` is `fold` (a sheep) lies down under a roof near where it stays, each on a place of its own, or where
## it is: the open does it no harm, but it bears young out of spring only after a night under a roof (yard_flock.gd).
##
## The beast of the night: while a player near is awake, a wild one of a species that `raids`, hunts such animals (alone
## or in a pack) and lives in that land comes for one asleep in the open, on average once in RAID_DAYS days of
## darkness (its species' `raid_days`, when it comes seldomer), and once a night at most to one player's animals. It comes
## out of sight, trots up to it (Animal.raid), carries it off and leaves some of what it `sheds`; prey too heavy to carry
## it kills and eats there (WildlifeFeed.CARRIES). No fence stops a fox; a `raid_fenced` beast (a wolf) gets in only by a
## gap in the fence or an open gate (WayIn), else it goes round outside a while. A person near, a
## fire, a light or a blow frightens it off as any wild one, and it does not come back that night; nor does it
## come in the night the world was opened in.
## A rule of the server: it tells what changed by its signals.

const WayIn := preload("res://src/shared/game/way_in.gd")

## Of the days of darkness, how many go by on average between two visits of a beast.
const RAID_DAYS := 1.0
## How near a player (awake) must be to an animal for one to come, and how far from it the beast comes from at most
## (world units; it is Wildlife.NEAR from the players at least, as all that come later).
const RAID_NEAR := 24.0
const RAID_FROM := 32.0
## Seconds it has to get at the animal, and to be gone out of sight after; how many cells of its way in are looked at in
## a step (WayIn).
const RAID_TIME := 45.0
const RAID_LEAVES := 30.0
const RAID_LOOKS := 12
## How many of what the animal sheds it leaves.
const RAID_SHEDS := 3
## The least room (world units) between two asleep under one roof, and the most places the way to which one looks at.
const BED_ROOM := 0.7
const BED_LOOKS := 12
## How far (cells) from where it stays one looks for a roof to lie down under, every second cell.
const BED_CELLS := 16
const BED_STEP := 2
## The sides of a coop its heap of droppings lies on, the first free one: by its front corners, seen and out of the
## birds' way, then any other; how far from its wall (world units); and how many pieces a heap holds at most: what lies
## under more of them is soil again.
const DUNG_SIDES: Array[Vector3] = [Vector3(1.0, 0.0, 0.6), Vector3(-1.0, 0.0, 0.6), Vector3(0.6, 0.0, 1.0), Vector3(-0.6, 0.0, 1.0),
	Vector3(1.0, 0.0, -0.5), Vector3(-1.0, 0.0, -0.5), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.0, -1.0)]
const DUNG_OFF := 0.4
const DUNG_HEAP := 60

## The beasts out now, by the owner of the animal each came for: {"beast", "left": seconds, "home": it is on its way
## back, "made": it was not about before}; the night (_night) the last came to each owner's.
var _out := {}
var _raided := {}
static var _bed_spots: Array[Vector2i] = []
## The night the world was opened in.
var _quiet := -1
## The round now (step): the animals still to be looked at, the seconds it lasts yet, all there were as it began (by
## id), and the clock's days as the last one ended (-1 before the first).
var _turn := []
var _left := 0.0
var _there := {}
var _ended_at := -1.0
## The coops one came out of in this round: they come out one by one.
var _opened := {}
## How many nests and coops stood as the round began, and whether that is another number than a round ago: then
## those asleep in the open look for a coop again.
var _beds := 0
var _new_beds := false


## The yard over `seconds` of play (see the top): in rounds of EVERY seconds each of the tame ones is looked at once,
## a few of them at each step, so a big yard does not take one long frame.
func step(seconds: float) -> void:
	if wildlife == null or clock == null:
		return
	for owner: int in _out:
		var way = _out[owner].beast.raid_way
		if way != null:
			way.look(RAID_LOOKS)
	if _left <= 0.0:
		_begin()
	var n := _turn.size()
	if seconds < _left:
		n = mini(n, ceili(n * seconds / _left))
	_left -= seconds
	for i in n:
		_look(_turn.pop_back())
	if _left <= 0.0:
		_end()


func _begin() -> void:
	_left = EVERY
	_turn = []
	_there = {}
	_opened = {}
	if _quiet < 0:
		_quiet = _night()
	var beds: int = placed.nests.size() if placed != null else 0
	_new_beds = beds != _beds
	_beds = beds
	for a in wildlife.animals:
		if a.owner >= 0 and tended(a):
			_turn.append(a)
			_there[a.id] = true
	for a in wildlife.housed:
		_turn.append(a)
		_there[a.id] = true
	_turn.reverse()


## A look at tame animal `a`: it lives the days gone by since the last one, goes to sleep or wakes, and is told when
## something shown of it changed.
func _look(a) -> void:
	if (a.gone and a.coop == null) or not tended(a):
		return
	var now: float = clock.now()
	var days := 0.0 if a.lived < 0.0 else clampf(now - a.lived, 0.0, DAYS_MOST)
	var midnight: bool = a.lived >= 0.0 and floorf(now) > floorf(a.lived)
	a.lived = now
	if kept(a):
		a.going_left = maxf(0.0, a.going_left - EVERY)
		if days > 0.0:
			live(a, days)
		if a.gone and a.coop == null:
			# Grown up: another animal now. Or starved.
			return
		if midnight:
			a.fouled = false
		if not a.fouled:
			a.fouled = _foul(a)
		_sleep(a, midnight, a.near and days <= NO_WALK)
		if a.going_left <= 0.0:
			# Nothing waits for it any more where it went.
			a.going = Vector3.INF
	if a.coop == null:
		tell(a)


func _end() -> void:
	var now: float = clock.now()
	var days := 0.0 if _ended_at < 0.0 else clampf(now - _ended_at, 0.0, DAYS_MOST)
	_ended_at = now
	if _told.size() > _there.size():
		for id: int in _told.keys():
			if not _there.has(id):
				_told.erase(id)
	_step_beasts(days)


## The number of the night now: from noon to noon.
func _night() -> int:
	return floori(clock.now() + 0.5)


# --- Sleep ------------------------------------------------------------------------------

## Kept animal `a` at this time of the day (see the top): to bed at dusk, out in the morning.
func _sleep(a, midnight: bool, walks: bool) -> void:
	var roost: String = AiRules.SPECIES[a.kind].roost
	if roost == "fold":
		_fold(a, midnight, walks)
	if roost != "coop":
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
		wildlife.let_out(a, _way_out(a, e))
		return
	if a.brood != null:
		return
	if not dark or not a.stay.is_finite() or a.hurt > 0.0:
		a.still = false
		return
	if a.still and not _new_beds:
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


## Kept animal `a` of those that sleep in a fold at this time of the day (see the top): down at dusk, up in the morning.
func _fold(a, midnight: bool, walks: bool) -> void:
	if midnight and _known(a.pos):
		a.rough = not roofed(a.pos)
	if AiRules.is_active(a.kind, clock.daylight()) or not a.stay.is_finite() or a.hurt > 0.0:
		a.still = false
		a.bed_at = Vector3.INF
		return
	if a.still:
		return
	if not a.bed_at.is_finite():
		a.bed_at = a.pos if roofed(a.pos) else _bed_for(a)
	if a.bed_at.is_finite() and a.bed_at != a.pos:
		if walks and not _comes_to(a, a.bed_at, Vector3i((a.bed_at / CELL).floor())):
			return
		if not walks:
			a.pos = a.bed_at
	a.still = true
	a.going = Vector3.INF
	a.target = a.pos


## The place under a roof nearest to where animal `a` stays that it can walk straight to and none lies on yet, with room
## for its body if there is one (Wildlife.has_room), INF for none (of the first BED_LOOKS it could lie on).
func _bed_for(a) -> Vector3:
	if not _known(a.stay):
		return Vector3.INF
	var c := Vector3i((a.stay / CELL + Vector3(0.0, 0.01, 0.0)).floor())
	var taken: Variant = null
	var looks := BED_LOOKS
	var tight := Vector3.INF
	for off: Vector2i in _spots():
		if world.roof_level(c.x + off.x, c.z + off.y) <= c.y or world.get_cell(c.x + off.x, c.y, c.z + off.y) != Mat.AIR:
			continue
		var at := Vector3((c.x + off.x + 0.5) * CELL, a.stay.y, (c.z + off.y + 0.5) * CELL)
		if taken == null:
			taken = wildlife.animals.filter(func(o) -> bool: return o != a and o.owner >= 0 and (o.still or o.bed_at.is_finite())) \
					.map(func(o) -> Vector3: return o.bed_at if o.bed_at.is_finite() else o.pos)
		if taken.any(func(p: Vector3) -> bool: return p.distance_to(at) < BED_ROOM):
			continue
		at.y = wildlife.walks_to(a, at)
		if at.y > 0.0 and roofed(at):
			if wildlife.has_room(a, at):
				return at
			if not tight.is_finite():
				tight = at
		looks -= 1
		if looks <= 0:
			break
	return tight


## The cells looked at for a bed (_bed_for), from the one it stays on outwards.
static func _spots() -> Array[Vector2i]:
	if _bed_spots.is_empty():
		for z in range(-BED_CELLS, BED_CELLS + 1, BED_STEP):
			for x in range(-BED_CELLS, BED_CELLS + 1, BED_STEP):
				_bed_spots.append(Vector2i(x, z))
		_bed_spots.sort_custom(func(m: Vector2i, n: Vector2i) -> bool: return m.length_squared() < n.length_squared())
	return _bed_spots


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
	return _on_nest(e)


# --- Droppings -------------------------------------------------------------------------------

## Kept animal `a` leaves the droppings of its days (see the top); false while they wait: no one keeps the land
## there, or it sits on its eggs in a nest.
func _foul(a) -> bool:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var n := int(a.dung)
	if n < 1 or not gives_dung(spec):
		return true
	if not _known(a.pos) or (a.brood != null and a.coop == null):
		return false
	var at: Vector3 = a.pos
	if spec.roost == "coop":
		var coop: Dictionary = placed.at(a.coop) if a.coop != null else _coop_for(a)
		if not coop.is_empty():
			at = _heap_by(coop)
	a.dung -= n
	n = mini(n, DUNG_HEAP - _lying(spec.dung, at))
	if n > 0:
		_leave(at, spec.dung, n)
	return true


## Where the droppings of those asleep in coop `e` lie: beside it on its first free side (DUNG_SIDES), on its level.
func _heap_by(e: Dictionary) -> Vector3:
	var c := PlacedScript.center(e)
	c.y = e.cell.y * CELL
	var last := c
	for side in DUNG_SIDES:
		var at := _beside(e, c + side, DUNG_OFF)
		var y: float = world.ground_height(at.x / CELL, at.z / CELL, e.cell.y)
		if absf(y - e.cell.y) < 0.1 and placed.at(Vector3i(floori(at.x / CELL), e.cell.y, floori(at.z / CELL))).is_empty():
			return at
		if y > 0.0:
			last = Vector3(at.x, y * CELL, at.z)
	return last


## How many of item `id` lie in the heap at `at`.
func _lying(id: String, at: Vector3) -> int:
	var n := 0
	for d: Array in world.drops.get(WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL)), []):
		if d[0] == id and d[1].distance_to(at) <= WorldData.HEAP:
			n += d[3] if d[3] is int else int(d[3].get("n", 1))
	return n


# --- The beast of the night -------------------------------------------------------------------

## The beasts of the night over a look, `days` long (see the top).
func _step_beasts(days: float) -> void:
	for owner: int in _out.keys():
		_beast_goes(owner)
	if days <= 0.0 or days > NO_WALK or _night() == _quiet:
		return
	var owners := {}
	for a in wildlife.animals:
		if a.still and a.owner >= 0:
			owners[a.owner] = true
	for owner: int in owners:
		# The chance first: whether one lies in the open is a dearer question.
		if _out.has(owner) or _raided.get(owner, -1) == _night() or _rng.randf() >= 1.0 - exp(-days / RAID_DAYS):
			continue
		var open: Array = wildlife.animals.filter(func(a) -> bool: return a.owner == owner and kept(a) and exposed(a))
		if not open.is_empty():
			_raided[owner] = _night()
			call_beast(open[_rng.randi() % open.size()])


## Whether tame animal `a` may be taken where it is: asleep in the dark with no roof over it, someone awake near.
func exposed(a) -> bool:
	if not a.still or a.coop != null or AiRules.is_active(a.kind, clock.daylight()) or not _known(a.pos) or roofed(a.pos):
		return false
	for who in wildlife.people:
		if who.position.distance_to(a.pos) <= RAID_NEAR and not (who.has_method("asleep") and who.asleep()) \
				and not (who.has_method("is_dead") and who.is_dead()):
			return true
	return false


## A beast comes for tame animal `prey`: one about there already that no one sees, else one made out of sight; null when
## none that would lives there, or it is not the night of one that comes seldom.
func call_beast(prey) -> Variant:
	var kinds := []
	for kind: String in AiRules.SPECIES:
		if comes_for(kind, prey.kind) and wildlife.wanted(kind) > 0.0:
			var every: float = AiRules.SPECIES[kind].raid_days
			if every <= RAID_DAYS or _rng.randf() < RAID_DAYS / every:
				kinds.append(kind)
	var beast = null
	for a in wildlife.animals:
		if a.owner < 0 and a.kind in kinds and not a.near and a.raid == null and a.hurt <= 0.0 and a.pos.distance_to(prey.pos) <= RAID_FROM:
			beast = a
			break
	var made := beast == null
	while beast == null and not kinds.is_empty():
		beast = wildlife.come(kinds.pop_at(_rng.randi() % kinds.size()), prey.pos, RAID_FROM, Wildlife.NEAR)
	if beast == null:
		return null
	var spec: Dictionary = AiRules.SPECIES[beast.kind]
	beast.raid = prey
	beast.over_fences = not spec.raid_fenced
	beast.raid_way = WayIn.new(wildlife, spec, beast.pos, prey.pos) if spec.raid_fenced else null
	beast.think = 0.0
	_out[prey.owner] = {"beast": beast, "left": RAID_TIME, "home": false, "made": made}
	return beast


## Whether wild beasts of `kind` come by night for tame ones of kind `prey` (a species that `raids`): such are food to
## them, alone or in a pack, and worth coming for (`raid_least`), and they are abroad at this hour.
func comes_for(kind: String, prey: String) -> bool:
	var spec: Dictionary = AiRules.SPECIES[kind]
	return spec.raids and AiRules.SPECIES[prey].mass >= spec.raid_least and AiRules.is_active(kind, clock.daylight()) \
			and (AiRules.is_food(kind, prey) or AiRules.is_pack_food(kind, prey))


## The beast out for the animals of `owner` over a look: too slow, or its prey up and away, or no way to it, it goes home,
## as one that has it or was frightened off does (Wildlife); one made for the visit is gone once no one sees it.
func _beast_goes(owner: int) -> void:
	var r: Dictionary = _out[owner]
	var beast = r.beast
	r.left -= EVERY
	if beast.gone:
		_out.erase(owner)
		return
	if beast.raid != null and (r.left <= 0.0 or not exposed(beast.raid) \
			or (beast.raid_way != null and beast.raid_way.state == WayIn.LOST)):
		beast.raid = null
	if beast.raid != null:
		return
	beast.raid_way = null
	if not r.home:
		r.home = true
		r.left = RAID_LEAVES
	if r.left <= 0.0 or not beast.near:
		_out.erase(owner)
		beast.over_fences = false
		if r.made and not beast.near:
			wildlife.send_off(beast)


## Beast `beast` took tame animal `prey` (Wildlife.carried_off): some of what it sheds is left there, and its owner is
## told.
func lost(beast, prey) -> void:
	var spec: Dictionary = AiRules.SPECIES[prey.kind]
	var by: Dictionary = AiRules.SPECIES[beast.kind]
	if spec.sheds != "" and Items.has(spec.sheds):
		_leave(prey.pos, spec.sheds, RAID_SHEDS)
	_tell_owner(prey, Lang.line("[carried_off_by_night]" if Wildlife.carries_off(by, prey) else "[killed_by_night]", [by.title, spec.title]))
