extends RefCounted
## The tame birds that keep their owner company (the raven; decision 375, backlog 2ав line 12): what they bring, whom they
## warn of and how they heal. How they move is WildlifeCompany's; taming, trust, names and the card are those of every tame
## animal (ActionsTame, Bonds, Yard). Everything by the species' data:
##
## `brings`, `brings_days`: one that follows its owner flies off by itself in the light of day, about once in so many days
## of the game (seldomer while it hardly trusts, oftener once it does), is away a little (AWAY) and flies back with a trifle in
## its beak (Animal.carries), which it lays down beside its owner: one of `brings` by their `share`, of those its `trust`
## is enough for. It goes and comes only while its owner is alive under the open sky.
##
## `watches`: a beast that goes for people within so far (world units) of its owner, one it did not warn of in REMIND seconds:
## it cries, then circles over them (Animal.alarm), and its owner sees where the beast is (warned; Protocol.WARNED). Never of
## a player, and never of a beast that lets people be till it is struck (`patient`).
##
## `heals_days`: it never dies. Struck or caught it flies away and comes back whole after so many days.
##
## One goes with a player at a time (one_of): called, tamed or let out of the bag, it leaves another that followed where it is.
## Away it is among Wildlife.housed with no coop. A rule of the server, a step of the session.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Bonds := preload("res://src/shared/game/beasts/bonds.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## The days it is away for a thing (0.02 are 48 seconds of the usual day), how many times longer than `brings_days` it takes
## one that does not trust and one that is close, and how far chance stretches that.
const AWAY := 0.02
const SELDOM := 1.25
const OFTEN := 0.7
const CHANCE := 0.2
## How far (world units) it flies till it is out of sight, how high over the ground there, and from how far it comes back;
## the seconds of flight after which it is gone, or home, wherever it is.
const OUT := 34.0
const HIGH := 6.0
const FROM := 28.0
const TRIP := 12.0
## Its owner farther than this (world units) from one that follows: it comes to them as from a flight.
const LOST := 45.0
## The seconds of an alarm, of them the last ones after its cry in the air; how long it does not warn of the same beast
## again; how near its owner it must be.
const ALARM := 7.0
const CRIES := 5.0
const REMIND := 90.0
const BY_OWNER := 16.0
## How near its owner (world units) it lays down what it brought.
const LAYS := 5.0
## How far before it (world units) the thing lies.
const ASIDE := 0.6
## How often (seconds) the beasts about are looked at.
const LOOK := 1.0

## Bird `a` warns its owner of `beast`.
signal warned(a, beast)
## A thing lies on the ground in chunk `key`: as WorldActions.drops_changed.
signal dropped(key: Vector2i)

var world
var clock
var wildlife
var yard
var _rng := Dice.fresh()
var _look := 0.0
## The seconds each beast is not warned of again, by "owner:id".
var _told := {}


## Whether a species is a flyer that keeps its tamer company (see the top); one on foot is a dog (WildlifeDog).
static func keeps_company(spec: Dictionary) -> bool:
	return spec.get("flies", false) and (not spec.get("brings", []).is_empty() or float(spec.get("watches", 0.0)) > 0.0 or float(spec.get("heals_days", 0.0)) > 0.0)


## Whether tame animal `a` gets away wounded from what would kill another.
static func heals(a) -> bool:
	return a.owner >= 0 and float(AiRules.SPECIES[a.kind].get("heals_days", 0.0)) > 0.0 and keeps_company(AiRules.SPECIES[a.kind])


## What bird `a` is about for the save, {} for nothing: {finds: when it goes for the next thing, away: [why it is off, when it is back],
## carries}.
static func to_data(a) -> Dictionary:
	var d := {}
	if a.finds_at >= 0.0:
		d.finds = a.finds_at
	if a.leaves != "":
		d.away = [a.leaves, a.back_at if a.gone else -1.0]
	if a.carries != "":
		d.carries = a.carries
	return d


## Puts on animal `a` of Wildlife `life`, just added, what record `t` of the save says: one that was off or on its way home is
## out of the world and comes back when it is time.
static func from_data(life, a, t: Dictionary) -> void:
	if not keeps_company(AiRules.SPECIES[a.kind]):
		return
	a.finds_at = float(t.get("finds", -1.0))
	var thing: Variant = t.get("carries")
	a.carries = Items.canon(thing) if thing is String and Items.has(Items.canon(thing)) else ""
	var away: Variant = t.get("away")
	if away is Array and away.size() == 2 and away[0] in ["find", "heal", "back"]:
		a.leaves = away[0]
		a.back_at = float(away[1])
		if a.back_at < 0.0 and a.leaves != "back":
			# It was still in sight: from now on.
			a.back_at = life._now() + (AWAY if a.leaves == "find" else float(AiRules.SPECIES[a.kind].heals_days))
		life.house(a, null)


## The point in the air out of sight of `from`, `way` (radians) from there, for Wildlife `life`.
static func off_there(life, from: Vector3, way: float) -> Vector3:
	var to := Vector2(from.x, from.z) + Vector2.from_angle(way) * OUT
	return Vector3(to.x, maxf(life._canopy(to.x, to.y), from.y) + HIGH, to.y)


## Tame bird `a` is the one that goes with its owner: another of theirs that did stays where it is.
func one_of(a) -> void:
	if a.stay.is_finite() or not keeps_company(AiRules.SPECIES[a.kind]):
		return
	for o in wildlife.animals + wildlife.housed:
		if o != a and o.owner == a.owner and not o.stay.is_finite() and keeps_company(AiRules.SPECIES[o.kind]):
			var owner: Variant = wildlife.owner_of(o)
			o.stay = o.pos if o.leaves == "" or owner == null else owner.position
			if yard != null:
				yard.tell(o)


func step(seconds: float) -> void:
	if wildlife == null or clock == null:
		return
	_look -= seconds
	var looks := _look <= 0.0
	if looks:
		_look = LOOK
		for key: String in _told.keys():
			_told[key] -= LOOK
			if _told[key] <= 0.0:
				_told.erase(key)
	var here := []
	for a in wildlife.animals:
		if a.owner >= 0 and keeps_company(AiRules.SPECIES[a.kind]):
			here.append(a)
	for a in here:
		_step_one(a, seconds, looks)
	for a in wildlife.housed.duplicate():
		if a.leaves != "" and a.coop == null and keeps_company(AiRules.SPECIES[a.kind]):
			_step_away(a)


func _step_one(a, seconds: float, looks: bool) -> void:
	a.alarm = maxf(0.0, a.alarm - seconds)
	if a.leaves != "":
		a.trip -= seconds
		if a.leaves == "back":
			if not a.flying or a.trip <= 0.0:
				_home(a)
			return
		if a.trip <= 0.0 and not a.flying:
			a.trip = TRIP
		if Vector2(a.target.x - a.pos.x, a.target.z - a.pos.z).length() < 4.0 or a.trip <= 0.0 or not _known(a.pos):
			a.back_at = clock.now() + (AWAY if a.leaves == "find" else float(AiRules.SPECIES[a.kind].heals_days))
			wildlife.house(a, null)
		return
	var owner: Variant = wildlife.owner_of(a)
	if owner == null or owner.is_dead():
		return
	var off: float = Vector2(owner.position.x - a.pos.x, owner.position.z - a.pos.z).length()
	if not a.stay.is_finite():
		if off > LOST:
			wildlife.house(a, null)
			a.leaves = "back"
			a.back_at = clock.now()
			return
		if a.alarm <= 0.0 and _goes(a, owner):
			_leave(a)
			return
	if looks and off < BY_OWNER and a.alarm <= 0.0:
		_watch(a, owner)


## The seconds a way off or home of `a` may take begin.
func _set_off(a, why: String) -> void:
	a.leaves = why
	a.trip = TRIP
	a.idle = 0.0
	a.think = 0.0


## Whether it is time for `a` to fly for the next thing.
func _goes(a, owner) -> bool:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	if spec.get("brings", []).is_empty():
		return false
	if a.finds_at < 0.0:
		a.finds_at = clock.now() + _wait(a) * _rng.randf_range(0.5, 1.0)
	return clock.now() >= a.finds_at and AiRules.is_active(a.kind, clock.daylight()) and _open(owner.position)


## The days till the next thing.
func _wait(a) -> float:
	return float(AiRules.SPECIES[a.kind].brings_days) * lerpf(SELDOM, OFTEN, a.trust) * _rng.randf_range(1.0 - CHANCE, 1.0 + CHANCE)


func _leave(a) -> void:
	_set_off(a, "find")
	a.target = off_there(wildlife, a.pos, _rng.randf() * TAU)
	wildlife._lift_off(a)


## Bird `a`, out of the world, comes back once it is time: to its owner in the open, or to where it was told to stay.
func _step_away(a) -> void:
	if clock.now() < a.back_at:
		return
	var at: Vector3 = a.stay
	if not a.stay.is_finite():
		var owner: Variant = wildlife.owner_of(a)
		if owner == null or owner.is_dead() or not _known(owner.position) or (a.leaves != "heal" and not _open(owner.position)):
			return
		at = owner.position
	var healed: bool = a.leaves == "heal"
	if a.leaves == "find":
		a.carries = pick(a)
		a.finds_at = clock.now() + _wait(a)
	a.health = AiRules.SPECIES[a.kind].health
	var from := at + Vector3(FROM, 0.0, 0.0).rotated(Vector3.UP, _rng.randf() * TAU)
	if _known(at) and _known(from):
		from.y = maxf(wildlife._canopy(from.x, from.z), at.y) + HIGH
		wildlife.let_out(a, from)
		_set_off(a, "back")
		a.from = from
		a.alarm = 0.0
		if not wildlife._come_down(a, AiRules.SPECIES[a.kind], at, wildlife.BESIDE, wildlife.APART):
			a.target = at + Vector3(0.0, wildlife.RING_HIGH, 0.0)
			wildlife._lift_off(a)
	else:
		# Nobody is there to see it come.
		wildlife.let_out(a, at)
		a.leaves = ""
	if yard != null:
		yard.tell(a)
	if healed:
		_say(a, "[companion_is_back]", [Bonds.called(a)])


## Bird `a` is home: it lays down what it brought.
func _home(a) -> void:
	var owner: Variant = wildlife.owner_of(a)
	if a.carries != "" and not a.stay.is_finite() and owner != null and a.trip > -TRIP * 2.0 \
			and Vector2(a.pos.x - owner.position.x, a.pos.z - owner.position.z).length() > LAYS:
		# They walked on: after them.
		if not a.flying:
			wildlife._come_down(a, AiRules.SPECIES[a.kind], owner.position, wildlife.BESIDE, wildlife.APART)
		if a.flying and Vector2(a.target.x - owner.position.x, a.target.z - owner.position.z).length() > LAYS:
			wildlife._come_down(a, AiRules.SPECIES[a.kind], owner.position, wildlife.BESIDE, wildlife.APART)
		return
	a.leaves = ""
	if a.carries == "":
		return
	var thing: String = a.carries
	a.carries = ""
	if yard != null:
		yard.tell(a)
	if not Items.has(thing):
		return
	var at: Vector3 = a.pos
	if (a.perched or a.flying) and owner != null:
		# Off a crown it falls to its owner's feet.
		at = owner.position
	elif owner != null:
		# Toward its owner, not under its own feet.
		var way := Vector2(owner.position.x - at.x, owner.position.z - at.z)
		if way.length() > ASIDE and way.length() < LAYS:
			way = way.normalized() * ASIDE
			at += Vector3(way.x, 0.0, way.y)
	world.heap_drop(thing, at, 1, _rng.randf() * TAU)
	dropped.emit(WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL)))
	_say(a, "[companion_brings]", [Bonds.called(a), Items.get_item(thing).title])


## The thing bird `a` finds now ("" for none).
func pick(a) -> String:
	var can: Array = AiRules.SPECIES[a.kind].brings.filter(func(f: Dictionary) -> bool: return Items.has(f.item) and a.trust >= f.trust - 0.001)
	var all := 0.0
	for f: Dictionary in can:
		all += f.share
	var roll := _rng.randf() * all
	for f: Dictionary in can:
		roll -= f.share
		if roll < 0.0:
			return f.item
	return "" if can.is_empty() else can[-1].item


## Bird `a` looks round for a beast that goes for people near its `owner`: the nearest it has not warned of.
func _watch(a, owner) -> void:
	var reach := float(AiRules.SPECIES[a.kind].get("watches", 0.0))
	if reach <= 0.0:
		return
	var best: Variant = null
	var best_d := reach
	for b in wildlife.animals:
		var spec: Dictionary = AiRules.SPECIES[b.kind]
		if b.gone or not wildlife._fighter(b, spec) or spec.get("patient", false):
			continue
		var d: float = Vector2(b.pos.x - owner.position.x, b.pos.z - owner.position.z).length()
		if d < best_d and not _told.has("%d:%d" % [a.owner, b.id]):
			best = b
			best_d = d
	if best == null:
		return
	_told["%d:%d" % [a.owner, best.id]] = REMIND
	a.alarm = ALARM
	a.idle = 0.0
	a.think = 0.0
	warned.emit(a, best)


## Bird `a` was wounded (Wildlife.wounded): its owner is told.
func wounded(a) -> void:
	_set_off(a, "heal")
	if a.carries != "":
		a.carries = ""
	if yard != null:
		yard.tell(a)
	_say(a, "[companion_is_hurt]", [Bonds.called(a)])


func _known(at: Vector3) -> bool:
	return world != null and world.chunk_at(floori(at.x / CELL), floori(at.z / CELL)) != null


## Whether one standing at `at` is under the open sky.
func _open(at: Vector3) -> bool:
	return _known(at) and wildlife.ground(at.x, at.z) <= at.y + 1.0


func _say(a, line: String, values: Array) -> void:
	var owner: Variant = wildlife.owner_of(a)
	if owner != null and owner.has_method("say"):
		owner.say(Lang.line(line, values))
