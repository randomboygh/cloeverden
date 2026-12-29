extends RefCounted
## What tells the dogs (WildlifeDog) from the other tame animals, and what a save keeps of them and of the house cats (WildlifeCats),
## which run off where a dog lies down.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")


## Whether a species, once tame, goes with its owner on foot and lies wounded where another would die: a dog and its pup.
static func goes(spec: Dictionary) -> bool:
	return float(spec.get("heals_days", 0.0)) > 0.0 and not spec.get("flies", false)


## Whether animal `a` is a tame one of these.
static func is_one(a) -> bool:
	return a.owner >= 0 and goes(AiRules.SPECIES[a.kind])


## Whether animal `a` lies wounded.
static func lies(a) -> bool:
	return a.lies_till >= 0.0


## What dog `a` is about for the save, {} for nothing: {lies: when it gets up (days of the clock), hurt: its health when not
## whole, carries: the prey in its mouth}.
static func to_data(a) -> Dictionary:
	var d := {}
	if not is_one(a):
		return d
	if lies(a):
		d.lies = a.lies_till
	if a.health < int(AiRules.SPECIES[a.kind].health):
		d.hurt = a.health
	if a.carries != "":
		d.carries = a.carries
	return d


## Puts on animal `a`, just added, what record `t` of the save says.
static func from_data(a, t: Dictionary) -> void:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	if not goes(spec):
		return
	a.lies_till = maxf(-1.0, float(t.get("lies", -1.0)))
	a.health = clampi(int(t.get("hurt", spec.health)), 1, int(spec.health))
	var thing: Variant = t.get("carries")
	a.carries = Items.canon(thing) if thing is String and (float(spec.get("fetches", 0.0)) > 0.0 or float(spec.get("mouses", 0.0)) > 0.0) and Items.has(Items.canon(thing)) else ""


## Puts tame cat `a` of Wildlife `life`, just added, out of the world when record `t` of the save says it ran off (Companions.to_data
## writes it): Cats brings it back when it is time.
static func hidden_from_data(life, a, t: Dictionary) -> void:
	var away: Variant = t.get("away")
	if not AiRules.SPECIES[a.kind].homely or not away is Array or away.size() != 2 or not away[0] is String or away[0] != "heal":
		return
	a.leaves = "heal"
	a.back_at = float(away[1])
	if a.back_at < 0.0:
		# It was still running: from now on.
		a.back_at = life._now() + float(AiRules.SPECIES[a.kind].heals_days)
	life.house(a, null)
