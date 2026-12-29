extends "res://src/shared/game/beasts/wildlife_move.gd"
## Wildlife, hunting and attacks (plan/design/creatures-ai.md: rules for all, kinds differ
## only by their properties): the blow of a person that lands on an animal, and the
## animals that go for the people.
## Only a kind with a `bite` goes for the people. One that does not fear them
## (`human_wariness` under 0.5) keeps its ground: one who comes within CLOSE of its
## sight is growled at for WARN seconds (it stands, facing them), and gone for if
## they stay; it fights back when hit. One of these that is `patient` (a wild bull) lets
## them come and stand by it: it is roused by a blow alone, and warns before it goes for
## the one who struck. A meat eater hunts a person when it is very
## hungry (BOLD_HUNGER) and awake, and its flock is stronger than the person (see
## _strong_enough: a wounded one is weaker, an armed one stronger, a flock stronger in
## winter). A fire near keeps them off as it does any threat (a light in a hand not a
## hungry flock in winter, see _fire_near). A walker does not follow into the water nor
## up where it cannot step. One that defends gives up after DEFEND_BITES bites or
## its fury, one that hunts when its prey is dead, out of reach, or it is hurt to half
## its health; then it lets the people be for CALM seconds.


## How long a hit animal flees from the place of the hit, in seconds.
const HURT_FLEE := 8.0
## How far in front of the one who strikes a blow lands, in world units, and how wide
## (the cosine of the half angle): one right by their side is hit whichever way they face.
const STRIKE_REACH := 1.4
const STRIKE_CLOSE := 0.5
const STRIKE_CONE := 0.35
## The longest a struck animal waits to take fright till the blow meets it (seconds, see
## hurt).
const LANDS_MOST := 0.5

## The share of its sight within which one that does not fear people warns them off,
## and the seconds it warns before it goes for them.
const CLOSE := 0.25
const WARN := 1.5
## Seconds of fury: of one that defends itself (anew each time it is hit), and of one
## that hunts (anew each bite it lands); seconds it lets the people be after a fight.
const DEFEND_RAGE := 8.0
const HUNT_RAGE := 15.0
const CALM := 20.0
## Bites one that defends lands before it is done.
const DEFEND_BITES := 2
## A person's body for the bites: its radius and how far up or down a bite reaches it
## (world units).
const PERSON_RADIUS := 0.25
const BITE_HIGH := 1.0
## How a bite throws the one bitten (Body.knock).
const KNOCK := 2.5
const KNOCK_HOP := 1.0
## A person's strength against a flock (see _strong_enough): their mass times this (wits
## and hands), at full health; a wounded one has PERSON_WEAK of it plus the rest by
## the health left; a weapon in hand adds ARMED. A flock is WINTER_BOLD stronger in winter.
const PERSON_WITS := 2.0
## So many of a flock near together in winter go for anybody (WildlifePack).
const PACK_LEAST := 3
## The states of a blow of its own under way (WildlifeStrikes): it thinks of nothing else till it is done.
const STRIKES := ["windup", "rush", "bite", "spent"]


## The animal a blow from `at` toward `dir` (over the ground, x east and y south)
## lands on: the nearest on the ground within `reach` (STRIKE_REACH) in front, within
## the angle whose cosine is `cone`, one that can be hit (its species has `health`); null
## for none. A shot (`shot`) reaches up too: one sitting up a tree or in a crown (perched,
## a squirrel fled up its trunk) as high as the reach, though not one in flight.
func in_front(at: Vector3, dir: Vector2, reach := STRIKE_REACH, cone := STRIKE_CONE, shot := false, only := Callable()) -> Animal:
	return ahead(animals, at, dir, reach, cone, shot, only)


## The one of `list` in front of `at` (see in_front): the client's copy of the animals (RemoteWildlife) asks
## it of its own, so the action button names what the server would do. Of those `only` (a call of an animal) says yes to.
static func ahead(list: Array, at: Vector3, dir: Vector2, reach: float, cone: float, shot: bool, only := Callable()) -> Variant:
	var best: Variant = null
	var best_d := INF
	var way := dir.normalized() if dir.length() > 0.01 else Vector2.ZERO
	for a in list:
		if a.gone or a.health <= 0 or a.flying or a.state == "den":
			continue
		if (a.perched and not shot) or absf(a.pos.y - at.y) > (reach if shot else 1.5):
			continue
		var off := Vector2(a.pos.x - at.x, a.pos.z - at.z)
		var d := maxf(0.0, off.length() - a.radius)
		if d > reach or d >= best_d:
			continue
		if d > STRIKE_CLOSE and off.normalized().dot(way) < cone:
			continue
		if only.is_valid() and not only.call(a):
			continue
		best = a
		best_d = d
	return best


## The animal a shot from `at` along `dir` (over the ground) meets first within `reach` world units: the nearest
## whose body (its radius and `grace` more) the line passes, one that can be hit, up a tree too (as `in_front` with
## `shot`), not one in flight; null for none.
func on_line(at: Vector3, dir: Vector2, reach: float, grace: float) -> Animal:
	var best: Animal = null
	var best_d := INF
	var way := dir.normalized() if dir.length() > 0.01 else Vector2.ZERO
	if way == Vector2.ZERO:
		return null
	for a in animals:
		if a.gone or a.health <= 0 or a.flying or a.inside() or absf(a.pos.y - at.y) > reach:
			continue
		var off := Vector2(a.pos.x - at.x, a.pos.z - at.z)
		var along := off.dot(way)
		if along < 0.0 or along - a.radius > reach or along >= best_d:
			continue
		if absf(off.cross(way)) > a.radius + grace:
			continue
		best = a
		best_d = along
	return best


## Animal `a` is hit with `power` from world point `from` (by `by`, one of the people,
## or null): it loses that much health and flees (its flock with it), or, when it fights
## back (see _fights_back), goes for `by`; at none it dies and is taken out of the world.
## The blow meets it in `lands` seconds (the swing's strike, a shot's flight): one that
## flees takes fright only then, as the client draws it flinching (Creatures.flinch), and
## goes on as it went till then. Whether it died.
func hurt(a: Animal, power: int, from: Vector3, by = null, lands := 0.0) -> bool:
	if a.gone or a.health <= 0:
		return false
	a.health -= maxi(1, power)
	if by != null:
		Bonds.struck(a)
	if a.health <= 0:
		if by != null:
			_died(a, true)
		_remove(a)
		return true
	_see_limp(a)
	if a.trap != null:
		# It has nowhere to run.
		return false
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	if by != null and _fights_back(a, spec, by):
		var roused: bool = a.foe == null
		if a.foe != by:
			a.bites = 0
		a.foe = by
		a.rage = maxf(a.rage, DEFEND_RAGE)
		a.calm = 0.0
		a.hurt = 0.0
		a.idle = 0.0
		if not spec.get("patient", false):
			a.warn = 0.0
			if not a.state in STRIKES:
				a.state = "charge"
		elif roused:
			# A patient one paws the ground first (see _fights), from when the blow meets it, whatever hits it by then: its
			# fury runs from the end of that.
			a.think = clampf(lands, 0.0, LANDS_MOST)
			a.rage += a.think + WARN
		return false
	if a.foe != null:
		# Too hurt to fight on: it runs, and lets the people be a while.
		a.foe = null
		a.calm = CALM
	a.hurt = HURT_FLEE
	a.hurt_from = from
	a.idle = 0.0
	a.think = clampf(lands, 0.0, LANDS_MOST)
	return false


## Animal `a` is hit by something that does not hurt (a snowball) from world point `from`, meeting it in `lands` seconds:
## a wild one takes fright and runs; a tame one, one that would fight back and one already after somebody mind it not.
func spook(a: Animal, from: Vector3, lands := 0.0) -> void:
	if a.gone or a.owner >= 0 or a.trap != null or a.foe != null or _fighter(a, AiRules.SPECIES[a.kind]):
		return
	a.hurt = HURT_FLEE
	a.hurt_from = from
	a.idle = 0.0
	a.think = clampf(lands, 0.0, LANDS_MOST)


## Something burst at world point `at` (x, z): the beasts within `reach` world units run from there for `seconds`.
func startle(at: Vector2, reach: float, seconds := 12.0) -> void:
	for a: Animal in animals:
		if not a.gone and a.trap == null and Vector2(a.pos.x, a.pos.z).distance_to(at) < reach:
			a.hurt = maxf(a.hurt, seconds)
			a.hurt_from = Vector3(at.x, a.pos.y, at.y)


## Whether the animals may go for the people now (the rules' `animal_attacks`).
func _attacks_on() -> bool:
	return rules == null or not "animal_attacks" in rules or rules.animal_attacks


## Whether animal `a` (of `spec`) is a fighter: its kind bites (one that `bites_for_young` only with them by it), it is
## wild and the rules let the animals attack.
func _fighter(a: Animal, spec: Dictionary) -> bool:
	return float(spec.get("bite", 0.0)) > 0.0 and a.owner < 0 and _attacks_on() \
			and (not spec.get("bites_for_young", false) or a.foe != null or _guards(a))


## How far from its mother a young one is still by her (world units), and how near a person comes to one of the two before
## she keeps them off it.
const YOUNG_NEAR := 14.0
const GUARDS := 4.0
## How far from its home a family drives them off (world units).
const DRIVES := 7.0


## Where the home is that `a` keeps people off (its kind's `guards_den`, WildlifeHomes), INF for none.
func _kept_home(_a: Animal) -> Vector3:
	return Vector3.INF


## Whether whom `a` drives off its home is far enough from it (WildlifeHomes).
func _driven_off(_a: Animal) -> bool:
	return false


## Whether mother `a` has a young one of hers by her, or any of a family its home with something in it.
func _guards(a: Animal) -> bool:
	if _kept_home(a).is_finite():
		return true
	for o: Animal in a.litter:
		if not o.gone and o.pos.distance_to(a.pos) < YOUNG_NEAR:
			return true
	return false


## The speed `speed` of `a` as it runs, no more than its young by it can keep up with.
func _with_young(a: Animal, speed: float) -> float:
	for o: Animal in a.litter:
		if not o.gone and o.pos.distance_to(a.pos) < YOUNG_NEAR:
			speed = minf(speed, float(AiRules.SPECIES[o.kind].speed))
	return speed


## How far `at` is from mother `a` or the nearest of her young by her, or from the home it keeps, INF for one with none.
func _from_young(a: Animal, at: Vector3) -> float:
	var home := _kept_home(a)
	var best := home.distance_to(at) if home.is_finite() else INF
	for o: Animal in a.litter:
		if not o.gone and o.pos.distance_to(a.pos) < YOUNG_NEAR:
			best = minf(best, minf(o.pos.distance_to(at), a.pos.distance_to(at)))
	return best


## Animal `a` (of `spec`) begins to warn `who` off, for WARN seconds: it growls (its alarm) or paws the ground, and
## they are told of it.
func _warn_off(a: Animal, spec: Dictionary, who) -> void:
	a.state = "warn"
	a.warn = WARN
	a.idle = 0.0
	_face_off(a, who)
	if who.has_method("nag"):
		who.nag("beast_warn", Lang.line("[is_threatening_step_back]", [spec.title]))


## Animal `a` stands where it is, facing `who`.
func _face_off(a: Animal, who) -> void:
	a.target = a.pos
	a.facing = signf(who.position.x - a.pos.x) if absf(who.position.x - a.pos.x) > 0.01 else a.facing


## Animal `a` goes for `who`: to hunt them (`hunting`), or to drive them off.
func _go_for(a: Animal, who, hunting: bool) -> void:
	if a.foe != who:
		a.bites = 0
		a.foe_was = Vector3.INF
	a.foe = who
	a.hunting = hunting
	a.rage = HUNT_RAGE if hunting else DEFEND_RAGE
	a.state = "charge"
	a.warn = 0.0
	a.idle = 0.0
	a.target = who.position


## Animal `a` is done with its fight: it lets the people be for CALM seconds.
func _calm_down(a: Animal) -> void:
	a.foe = null
	a.hunting = false
	a.rage = 0.0
	a.warn = 0.0
	a.bites = 0
	a.calm = CALM
	a.bite = 0.0
	a.stalk = 0.0
	a.siege = 0.0
	if a.state in AiRules.ATTACKS:
		a.state = "wander"
		a.target = a.pos


## Whether animal `a`, hit by `who`, goes for them rather than run: a fighter that still
## has half its health and does not fear people, or is in a fight already.
func _fights_back(a: Animal, spec: Dictionary, who) -> bool:
	if not _fighter(a, spec) or a.health * 2 < int(spec.health) or not _reachable(a, who):
		return false
	return spec.human_wariness < 0.5 or a.foe != null or _guards(a)


## Whether animal `a` can get at `who`: one of the people, alive, with a body, on land a
## walker stands on (not in the water nor in a boat), not much above or below it. One that lies in wait in the water (its
## kind's `ambush`) gets at those in it and as near to it as that.
func _reachable(a: Animal, who) -> bool:
	if who == null or not who in people or not "vitals" in who:
		return false
	if who.has_method("is_dead") and who.is_dead():
		return false
	var at: Vector3 = who.position
	if absf(at.y - a.pos.y) > MAX_STEP * 3.0:
		return false
	var waits: float = AiRules.SPECIES[a.kind].ambush
	if not by_water(at, waits) if waits > 0.0 else ground(at.x, at.z) <= 0.0:
		return false
	if "riding" in who and str(who.riding) != "":
		return false
	return true


## Whether the flock of animal `a` (it and those of its flock within its sight) is
## strong enough to hunt person `who`: its masses, WINTER_BOLD in winter, taken as
## prey are (AiRules.PREY_RATIO) against the person's strength (PERSON_WITS times
## their mass, less as they are hurt, more with a weapon in hand). A flock of PACK_LEAST in winter hunts anybody.
func _strong_enough(a: Animal, spec: Dictionary, who) -> bool:
	var pack := _pack_mass(a, spec)
	if clock != null and clock.season == clock.WINTER:
		if _pack_of(a).size() >= PACK_LEAST:
			return true
		pack *= WINTER_BOLD
	var share: float = clampf(float(who.vitals.health) / who.vitals.most, 0.0, 1.0)
	var person: float = float(AiRules.SPECIES[AiRules.HUMAN].mass) * PERSON_WITS * (PERSON_WEAK + (1.0 - PERSON_WEAK) * share)
	if not Tools.weapon(str(who.held())).is_empty():
		person *= ARMED
	return pack * AiRules.PREY_RATIO >= person


## Animal `a` and those of its flock within its sight, by their numbers; it alone when it keeps with no flock.
func _pack_of(a: Animal) -> Array[Animal]:
	var out: Array[Animal] = []
	var lead := _lead(a)
	var sight: float = AiRules.SPECIES[a.kind].sight
	for o: Animal in _kin().get(a.kind, []):
		if o == a or not o.gone and lead != null and _lead(o) == lead and a.pos.distance_to(o.pos) < sight:
			out.append(o)
	return out


## The masses of `a` and the rest of its flock within its sight: what its pack can take
## (against a person, _strong_enough; against a beast, AiRules.is_pack_food).
func _pack_mass(a: Animal, spec: Dictionary) -> float:
	var lead := _lead(a)
	if lead == null:
		return spec.mass
	var pack := 0.0
	for o: Animal in _kin().get(a.kind, []):
		if not o.gone and _lead(o) == lead and a.pos.distance_to(o.pos) < spec.sight:
			pack += float(spec.mass)
	return pack
