extends RefCounted
## Shared behaviour rules. A species only lists its properties; whether another
## creature is food, a threat or nobody is derived here, so a newly added species
## fits into the world without any per-species rules.

const Content := preload("res://src/shared/content/content.gd")

## Players.
const HUMAN := "core:human"

## id -> record from `content/*/data/creatures.yaml` (see Content): title, mass,
## diet, speed, sight, human_wariness, active, count, sprite, frames, walk, hop, attack, call, sit, run,
## hurt, death, idle_anim, views, breeds, wild_breeds, flies, swims, flock, roost, likes, biomes.
static var SPECIES := {}
## The items some species leaves as its carcass when killed (id -> true): what cutting up
## a beast takes (Workshop.yield_role).
static var CARCASSES := {}
## The items a fish becomes when caught on a line (its `catch`, id -> true): the knowledge
## book's article on fish biting opens with the first (Notice).
static var CATCHES := {}
## The kinds that go about in the wild flocks of another, one to a flock, and not by numbers of their own: a species that
## is another's `mate` and has no `count` (a rooster among the hens) -> the kind of that flock.
static var ESCORTS := {}


## The species the main menu shows on the game's name (the first marked `menu`), empty when
## the creatures loaded have none.
static func menu_species() -> Dictionary:
	for id in SPECIES:
		if SPECIES[id].get("menu", false) == true:
			return SPECIES[id]
	return {}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	SPECIES = {}
	CARCASSES = {}
	CATCHES = {}
	ESCORTS = {}
	for r in Content.records("creatures"):
		SPECIES[r.id] = r
		if r.get("carcass", "") != "":
			CARCASSES[r.carcass] = true
		if r.get("catch", "") != "" and r.get("swims", false):
			CATCHES[r.catch] = true
	for id: String in SPECIES:
		var mate: String = SPECIES[id].get("mate", "")
		if mate != id and SPECIES.has(mate) and SPECIES[id].count > 0 and SPECIES[mate].count <= 0 and SPECIES[id].flock[1] > 1:
			ESCORTS[mate] = id


## The name of breed `breed` (a word of a species' `breeds`) for the player: the phrase `[breed.<word>]` of the lang
## files (a mod with a breed of its own brings it).
static func breed_title(breed: String) -> String:
	return "[breed.%s]" % breed


## The breed of an animal of species `spec` that looks as its tint `tint` says, "" for a species without breeds.
static func breed_of(spec: Dictionary, tint: int) -> String:
	var breeds: Array = spec.get("breeds", [])
	return "" if breeds.is_empty() else breeds[posmod(tint, breeds.size())]


## Which of the looks of its wool (its `wool_looks`, 0 the whole fleece, the last just shorn) an animal of species `spec`
## has whose wool has grown `share` (0..1).
static func wool_look(spec: Dictionary, share: float) -> int:
	var n: int = spec.get("wool_looks", 1)
	return clampi(n - 1 - floori(share * (n - 1) + 0.001), 0, n - 1)


## What is wrong with the loaded creatures for the engine, if anything.
static func check() -> PackedStringArray:
	var out: PackedStringArray = []
	if not SPECIES.has(HUMAN):
		out.append("creatures: the engine needs `%s` for the players" % HUMAN)
	for id in SPECIES:
		if id != HUMAN and SPECIES[id].sprite == "":
			out.append("creatures: `%s` has no sprite" % id)
		if id != HUMAN and SPECIES[id].walk >= SPECIES[id].frames:
			out.append("creatures: `%s` walks in %d frames of %d" % [id, SPECIES[id].walk, SPECIES[id].frames])
		if id != HUMAN and SPECIES[id].hop > 0 and maxi(SPECIES[id].walk, 0) + SPECIES[id].hop >= SPECIES[id].frames:
			out.append("creatures: `%s` hops in %d frames, after its walk, of %d" % [id, SPECIES[id].hop, SPECIES[id].frames])
		if id != HUMAN and SPECIES[id].attack > 0 and maxi(SPECIES[id].walk, 0) + SPECIES[id].hop + SPECIES[id].attack >= SPECIES[id].frames:
			out.append("creatures: `%s` has %d attack frames, after its walk and hop, of %d" % [id, SPECIES[id].attack, SPECIES[id].frames])
		var tail: int = SPECIES[id].call + SPECIES[id].sit + SPECIES[id].run + SPECIES[id].hurt + SPECIES[id].death
		if id != HUMAN and tail > 0 and maxi(SPECIES[id].walk, 0) + SPECIES[id].hop + SPECIES[id].attack + tail >= SPECIES[id].frames:
			out.append("creatures: `%s` has %d frames of its cry, sitting, run, hurt and death, after its walk, hop and attack, of %d" \
				% [id, tail, SPECIES[id].frames])
		if SPECIES[id].flock[0] > SPECIES[id].flock[1]:
			out.append("creatures: `%s`: flock [from, to] has from above to" % id)
		for w: Dictionary in SPECIES[id].wild_breeds:
			if not w.breed in SPECIES[id].breeds:
				out.append("creatures: `%s`: wild_breeds names `%s`, none of its breeds" % [id, w.breed])
	return out


## A predator takes prey up to this share of its own mass.
const PREY_RATIO := 0.8
## A meat eater this much heavier is dangerous even if it would not hunt you.
const THREAT_RATIO := 1.25


## Whether `hunter` can get at `other` at all: a flyer reaches everything, a walker
## only what is on land and a swimmer only what is in the water.
static func reaches(hunter: String, other: String) -> bool:
	var a: Dictionary = SPECIES[hunter]
	return a.flies or a.swims == SPECIES[other].swims


static func is_food(eater: String, target: String) -> bool:
	var a: Dictionary = SPECIES[eater]
	var b: Dictionary = SPECIES[target]
	return "meat" in a.diet and b.mass <= a.mass * PREY_RATIO and reaches(eater, target)


## Whether a pack of `eater` (its whole `flock` together) could take `target`, which one
## alone could not (a wolf pack and a deer, Wildlife._pack_mass says whether the pack near
## is strong enough); the people are not such prey (Wildlife._strong_enough).
static func is_pack_food(eater: String, target: String) -> bool:
	var a: Dictionary = SPECIES[eater]
	var b: Dictionary = SPECIES[target]
	return target != HUMAN and target != eater and a.flock[1] > 1 and not is_food(eater, target) and "meat" in a.diet \
			and b.mass <= a.mass * a.flock[1] * PREY_RATIO and reaches(eater, target)


static func is_threat(self_kind: String, other: String) -> bool:
	var a: Dictionary = SPECIES[self_kind]
	var b: Dictionary = SPECIES[other]
	if other == HUMAN:
		return a.human_wariness >= 0.5
	return is_food(other, self_kind) or is_pack_food(other, self_kind) or ("meat" in b.diet and b.mass >= a.mass * THREAT_RATIO and reaches(other, self_kind))


## Whether a species lays item `id` (its `lays`): an egg.
static func is_laid(id: String) -> bool:
	return SPECIES.values().any(func(s: Dictionary) -> bool: return s.lays == id)


## Whether an animal kept in a yard (its species `eats`) eats item `id` (its `tame_food`).
static func is_feed(id: String) -> bool:
	return SPECIES.values().any(func(s: Dictionary) -> bool: return float(s.eats) > 0.0 and id in s.tame_food)


## `daylight` is 0 at night and 1 at day.
static func is_active(kind: String, daylight: float) -> bool:
	match SPECIES[kind].active:
		"day":
			return daylight > 0.25
		"night":
			return daylight < 0.75
	return true
