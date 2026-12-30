extends "res://src/shared/game/beasts/yard_base.gd"
## The yard, what the kept animals give by themselves and their young (backlog 2х.10).
##
## The days of good keeping an animal lives add up (Animal.good, at pace_of a day). Every `lays_days` of
## them one whose species `lays` has an egg: it leaves it in a nest or a coop near where it stays (an item's
## `nest`, `coop`: a store; Placed.nests), on the ground where none stands; with no room in any of them it
## waits till one is emptied, and so does one whose land is not in memory and that has no nest. Every
## `sheds_days` of them one that `sheds` leaves that on the ground where it goes, if anyone keeps that land.
## A young one (its species' `grows_to`) is grown up after `grows_days` of them. The droppings (`dung`, one in
## `dung_days` of them) it leaves by night where it sleeps (yard.gd).
##
## Brooding: with a `clutch` of its eggs left in a nest or a coop near, its `mate` of the same owner or team
## in the yard, and spring or a fire burning within HEARTH of the nest, a hen sits down on them, on average
## BROODY times a day. She sits `broods_days` days (only the warm and fed ones count), lays nothing
## meanwhile, and then as many `young` hatch as there were eggs, each of her breed or of the mate's, now and
## then (its species' `mixes`) of any. The eggs taken, the nest gone or herself called away, she gets up. None sits
## down where the family of her species round the yard would grow past its `herd`.
##
## Young born alive (a species that `bears_days`, a sheep): well kept, with its `mate` in the yard and room for one more
## (`herd`), such a one carries its next `young` (Animal.bears) in spring, and in any other season after a night under a
## roof (Animal.rough); after `bears_days` of such days it is born beside its mother, of a breed as those hatched, or as
## many at once as her species `bears`, no more than there is room for.

const Specimens := preload("res://src/shared/game/player/specimens.gd")
const Wildlife := preload("res://src/shared/game/beasts/wildlife.gd")

## How many times a day a hen sits down on a clutch left in its nest.
const BROODY := 2.0
## How near (world units) its middle a burning fire keeps a nest warm enough out of spring.
const HEARTH := 4.0
## How high over its floor the straw of a nest is, on which an animal sits (world units).
const NEST_HIGH := 3.0 / 16.0
## The days for which it holds that one that bears has its mate and room in the yard (looked at anew then).
const MATE_DAYS := 0.1


## Whether thing `e` is a nest (its item's `nest`) or a coop (is_coop): a store the animals lay in.
static func is_nest(e: Dictionary) -> bool:
	return e.get("items") != null and (Items.get_item(e.get("item", "")).get("nest", false) or is_coop(e))


## Whether thing `e` is a coop (its item's `coop`, the animals it houses for the night).
static func is_coop(e: Dictionary) -> bool:
	return e.get("items") != null and int(Items.get_item(e.get("item", "")).get("coop", 0)) > 0


## The nests and coops within REACH of where animal `a` stays, the nearest first; its own coop before all
## when it is in one.
func nests_of(a) -> Array:
	if placed == null or not a.stay.is_finite():
		return []
	var near := []
	for e: Dictionary in placed.nests:
		var d := _off(a.stay, e)
		if a.coop != null and e.cell == a.coop:
			d = -1.0
		if d <= REACH:
			near.append([d, e])
	near.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return near.map(func(x: Array) -> Dictionary: return x[1])


## Whether kept animal `a` can live at `at`: a feeder that takes its food, a nest for its eggs or a coop stands near.
func _is_yard(a, at: Vector3) -> bool:
	return not _feeder_near(a, at, REACH).is_empty() or placed != null and AiRules.SPECIES[a.kind].lays != "" \
			and placed.nests.any(func(e: Dictionary) -> bool: return _off(at, e) <= REACH)


## The nearest feeder within `reach` of `at` made for the food of animal `a`, {} for none.
func _feeder_near(a, at: Vector3, reach: float) -> Dictionary:
	var best := {}
	for e: Dictionary in placed.feeders if placed != null else []:
		var d := _off(at, e)
		if d <= reach and _takes_food_of(a, e) and (int(e.get("by", 0)) == 0 or _together(int(e.by), a.owner)):
			best = e
			reach = d
	return best


## Whether feeder `e` holds, or would take, something animal `a` eats.
func _takes_food_of(a, e: Dictionary) -> bool:
	return AiRules.SPECIES[a.kind].tame_food.any(func(id: String) -> bool: return Items.has(id) and e.items.fits(id))


## Where kept animal `a` is driven home to (WildlifeDrive): where it last lived by a feeder, while one still stands there, else
## beside the nearest one within `reach`; INF for nowhere.
func home_of_kept(a, reach: float) -> Vector3:
	if a.lived_at.is_finite() and _is_yard(a, a.lived_at):
		return a.lived_at
	var e := _feeder_near(a, a.pos, reach)
	if e.is_empty():
		return Vector3.INF
	var by := _beside(e, a.pos, a.radius)
	return Vector3(by.x, e.cell.y * CELL, by.z)


## Kept animal `a` lives `days` of the game (see the top of yard.gd), a SLICE at a time.
func live(a, days: float) -> void:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	_look_round(a)
	var finds := finds(a)
	var walks: bool = a.near and a.coop == null and not a.still and days <= NO_WALK
	var left := days
	while left > 0.0:
		var d := minf(left, SLICE)
		left -= d
		a.food = clampf(a.food - d * (1.0 - finds) * Natures.share(a.nature, "eats"), 0.0, full(spec))
		if float(spec.get("drinks", 0.0)) > 0.0:
			a.drink = maxf(0.0, a.drink - d / float(spec.get("dry_days", 1.0)))
		var pace := pace_of(a, clock.now() - left)
		# What is shorn or milked off it is counted from a moment (Animal.shorn_at), which the time badly kept
		# pushes on and the time well kept pulls back.
		a.shorn_at += d * (1.0 - pace)
		_give(a, spec, d * pace, walks)
		if a.gone and a.coop == null:
			# Grown up: another animal now.
			return
		_eat(a, spec, walks)
		_drink(a, spec, walks)
		if _starves(a, spec, d):
			_starved(a, spec)
			return
	_brood(a, spec, days, walks)
	if float(spec.bears_days) > 0.0:
		_bear(a, spec, days)


## Animal `a` died of hunger: its body lies where it was (by the coop it was in), and its owner is told.
func _starved(a, spec: Dictionary) -> void:
	if a.coop != null:
		wildlife.let_out(a, _way_out(a, placed.at(a.coop)))
	_tell_owner(a, Lang.line("[starved_in_the_yard]", [Bonds.called(a)]))
	wildlife.die(a)


## Animal `a` well kept for `grown` more days lays, sheds and grows up (see the top).
func _give(a, spec: Dictionary, grown: float, walks: bool) -> void:
	if a.brood != null:
		return
	if gives_dung(spec):
		a.dung = minf(a.dung + grown / float(spec.dung_days), dung_most(spec))
	var was: float = a.good
	if not a.due:
		# While an egg waits to be laid the next one does not grow.
		a.good += grown
		a.due = spec.lays != "" and Items.has(spec.lays) and _times(a.good, was, spec.lays_days)
	if a.due and _lay(a, spec, walks):
		a.due = false
	if spec.sheds != "" and Items.has(spec.sheds) and _times(a.good, was, spec.sheds_days):
		_leave(a.pos, spec.sheds, 1)
	if not spec.grows_to.is_empty() and a.good >= float(spec.grows_days):
		_grow(a, spec)


## Whether an animal of species `spec` leaves droppings (its `dung`, an item of a bundle that is on).
static func gives_dung(spec: Dictionary) -> bool:
	return spec.dung != "" and Items.has(spec.dung)


## The most droppings an animal of species `spec` has to leave at once, however long no one was near: what is older
## would have rotted away by now (the item's `lies_days`).
static func dung_most(spec: Dictionary) -> float:
	return maxf(1.0, float(Items.get_item(spec.dung).get("lies_days", 3.0)) / float(spec.dung_days))


## Whether a whole number of `every` lies between `was` and `now`.
static func _times(now: float, was: float, every: float) -> bool:
	return floorf(now / every) > floorf(was / every)


## The egg of animal `a` is laid (see the top), true once it is; one the players see goes to the nest first.
func _lay(a, spec: Dictionary, walks: bool) -> bool:
	var nests := nests_of(a)
	for e: Dictionary in nests:
		if e.items.room_for(spec.lays) > 0:
			return (not walks or _comes(a, e)) and e.items.add(spec.lays, 1) > 0
	return nests.is_empty() and _leave(a.pos, spec.lays, 1)


## `n` items `id` left on the ground at `at` for as long as such a thing of nature's lies; false where the land is
## not in memory.
func _leave(at: Vector3, id: String, n: int) -> bool:
	if not _known(at):
		return false
	var until: float = actions.lies_until(id) if actions != null else -1.0
	Specimens.lay(world, id, at, n, Items.NORMAL_QUALITY, until)
	dropped.emit(WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL)))
	return true


## Young animal `a` is grown up: one of the kinds it grows to by chance; asleep in its coop it waits for the morning.
func _grow(a, spec: Dictionary) -> void:
	if a.coop != null:
		return
	var kind: String = spec.grows_to[_rng.randi() % spec.grows_to.size()]
	if not AiRules.SPECIES.has(kind):
		a.good = 0.0
		return
	var grown = wildlife.grow_up(a, kind)
	# Those of one clutch do not lay all at one hour.
	grown.good = _rng.randf() * 0.5
	tell(grown)


## The kept animals of the owner of `a` and their team round where it stays, in their coops and out of them, of the
## kinds `kinds`.
func family(a, kinds: Array) -> Array:
	return (wildlife.animals + wildlife.housed).filter(func(o) -> bool:
		return o.kind in kinds and kept(o) and _together(o.owner, a.owner) \
			and Vector2(o.pos.x - a.stay.x, o.pos.z - a.stay.z).length() <= REACH * 2.0)


## The kinds the family of species `spec`, of kind `kind`, is of: itself, its mate, its young.
static func _kin_of(kind: String, spec: Dictionary) -> Array:
	return [kind, spec.mate, spec.young].filter(func(k: String) -> bool: return k != "")


## Kept animal `a` over `days` days and the eggs near it (see the top): sits down on a clutch, sits on, and they hatch.
func _brood(a, spec: Dictionary, days: float, walks: bool) -> void:
	if int(spec.clutch) <= 0 or not Items.has(spec.lays):
		return
	if a.brood == null:
		if a.food > 0.0 and _rng.randf() < 1.0 - exp(-days * BROODY):
			var nest := _clutch_for(a, spec)
			if not nest.is_empty():
				a.brood = nest.cell
				a.brooded = 0.0
		return
	var e: Dictionary = placed.at(a.brood)
	if e.is_empty() or e.cell != a.brood or not is_nest(e) or not a.stay.is_finite() or a.hurt > 0.0 \
			or e.items.count(spec.lays) < int(spec.clutch):
		get_up(a)
		return
	if not _sits(a, e, walks):
		return
	if pace_of(a) > 0.0 and _warm(e):
		a.brooded += days
	if a.brooded >= float(spec.broods_days):
		_hatch(a, spec, e)


## Animal `a` sits on the eggs of nest `e`: on it, or in the coop; false while it is on its way there.
func _sits(a, e: Dictionary, walks: bool) -> bool:
	if is_coop(e):
		if a.coop == null:
			if walks and not _comes(a, e):
				return false
			wildlife.house(a, e.cell)
		return true
	if not a.still:
		if walks and not _comes(a, e):
			return false
		a.still = true
		a.going = Vector3.INF
	# Pushed off it (someone walked by), it is back at the next look.
	a.pos = _on_nest(e)
	a.target = a.pos
	return true


## Where an animal sits on nest `e`: on its straw, in its middle.
static func _on_nest(e: Dictionary) -> Vector3:
	var c := PlacedScript.center(e)
	return Vector3(c.x, e.cell.y * CELL + NEST_HIGH, c.z)


## Animal `a` broods no more: the eggs hatched, or were taken, or it was called away.
func get_up(a) -> void:
	a.brood = null
	a.brooded = 0.0
	a.still = false


## The nest near animal `a` with a clutch to sit on, {} for none (see the top).
func _clutch_for(a, spec: Dictionary) -> Dictionary:
	var ours := []
	for e: Dictionary in nests_of(a):
		if a.coop != null and e.cell != a.coop:
			# Shut in for the night: the nests outside wait for the morning.
			continue
		if e.items.count(spec.lays) < int(spec.clutch) or not _warm(e) or (is_coop(e) and a.coop == null and not has_room(e, a)):
			continue
		if ours.is_empty():
			ours = family(a, _kin_of(a.kind, spec))
			if ours.size() + int(spec.clutch) > int(spec.herd) or (spec.mate != "" and _mate_of(a, spec) == null):
				return {}
		if not ours.any(func(o) -> bool: return o.brood != null and o.brood == e.cell):
			return e
	return {}


## The mate of animal `a` in its yard (its species' `mate`, another of its own kind where that is it), null for none.
func _mate_of(a, spec: Dictionary) -> Variant:
	var mates := family(a, [spec.mate]).filter(func(o) -> bool: return o != a)
	return null if mates.is_empty() else mates[_rng.randi() % mates.size()]


## Whether nest `e` is warm enough to brood in: in spring, or by a burning fire (HEARTH).
func _warm(e: Dictionary) -> bool:
	if clock.season == clock.SPRING:
		return true
	var c := PlacedScript.center(e)
	for f: Dictionary in placed.fires:
		if f.lit and PlacedScript.center(f).distance_to(c) <= HEARTH:
			return true
	return false


## Whether coop `e` has room for animal `a` (its item's `coop`): the young take none.
func has_room(e: Dictionary, a) -> bool:
	if not AiRules.SPECIES[a.kind].grows_to.is_empty():
		return true
	var n := 0
	for o in wildlife.housed:
		if o.coop == e.cell and AiRules.SPECIES[o.kind].grows_to.is_empty():
			n += 1
	return n < int(Items.get_item(e.item).coop)


## Where animal `a` comes out of its coop, `e` the thing there now ({} for none): on its side toward where it stays;
## there itself when the coop is gone or that side is shut.
func _way_out(a, e: Dictionary) -> Vector3:
	if e.is_empty() or e.cell != a.coop or not is_coop(e):
		return a.stay if a.stay.is_finite() else a.pos
	var at := _beside(e, a.stay if a.stay.is_finite() else a.pos, a.radius)
	at.y = e.cell.y * CELL
	if _known(at):
		var y: float = wildlife.ground(at.x, at.z)
		if absf(y - at.y) > 1.5 * CELL:
			return a.stay if a.stay.is_finite() else at
		at.y = y
	return at


## The eggs animal `a` sat on in nest `e` hatch (see the top).
func _hatch(a, spec: Dictionary, e: Dictionary) -> void:
	var kind: String = spec.young if AiRules.SPECIES.has(spec.young) else a.kind
	var mate = _mate_of(a, spec) if spec.mate != "" else null
	var n: int = e.items.remove(spec.lays, int(spec.clutch))
	var at := _beside(e, a.stay, a.radius)
	at.y = e.cell.y * CELL
	for i in n:
		_come_young(kind, a, mate, at)
	get_up(a)
	if n > 0:
		_tell_owner(a, Lang.line("[hatched_in_the_yard]", [AiRules.SPECIES[kind].title, n]))


## A young one of `kind` comes into the yard at `at`, of its mother `a`'s breed or of its father `mate`'s (null: none
## known), now and then of any.
func _come_young(kind: String, a, mate, at: Vector3) -> void:
	var breed: int = a.tint if mate == null or _rng.randf() < 0.5 else mate.tint
	if _rng.randf() < float(AiRules.SPECIES[a.kind].mixes):
		breed = _rng.randi() % Wildlife.looks(AiRules.SPECIES[kind])
	var young = wildlife.hatch(kind, a, at, breed, mate)
	young.food = full(AiRules.SPECIES[kind]) if kept(young) else young.food
	tell(young)


## Kept animal `a` carries its next young one over `days` days and bears it (see the top).
func _bear(a, spec: Dictionary, days: float) -> void:
	if not a.stay.is_finite() or not AiRules.SPECIES.has(spec.young) or (a.rough and clock.season != clock.SPRING):
		return
	var pace := pace_of(a)
	if pace <= 0.0:
		return
	if clock.now() - a.mate_at >= MATE_DAYS:
		a.mate_at = clock.now()
		a.mated = family(a, _kin_of(a.kind, spec)).size() < int(spec.herd) and (spec.mate == "" or _mate_of(a, spec) != null)
	if not a.mated:
		return
	a.bears += days * pace
	if a.bears < float(spec.bears_days):
		return
	# One at a time: what is left of a long stretch counts for the next.
	a.bears = fmod(a.bears, float(spec.bears_days))
	a.mate_at = -INF
	var n := _rng.randi_range(spec.bears[0], spec.bears[1])
	if n > 1:
		n = clampi(int(spec.herd) - family(a, _kin_of(a.kind, spec)).size(), 1, n)
	var mate = _mate_of(a, spec) if spec.mate != "" else null
	for i in n:
		_come_young(spec.young, a, mate, a.pos)
	var title: String = AiRules.SPECIES[spec.young].title
	_tell_owner(a, Lang.line("[born_in_the_yard]", [title]) if n == 1 else Lang.line("[litter_in_the_yard]", [title, n]))
