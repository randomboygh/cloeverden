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
## The kinds that go about in the wild flocks of another and not by numbers of their own (they have no `count`) -> the kind
## of that flock: its `mate`, one to a flock (a rooster among the hens), and its `young`, where it has `wild_young` (calves).
static var ESCORTS := {}
## The kinds born to the wild families of another (its `young`, where it has a `litter`; WildlifeHomes) -> that kind: none
## comes into the world by itself, and no blow nor beast takes one.
static var BORN := {}
## The kinds that nibble at beds and feeders by night (`nibbles`: the mice, Cats), and the tame ones that live at home by themselves
## (`homely`: the house cats): kind -> true.
static var NIBBLERS := {}
static var HOMELY := {}
## The kinds that settle in gardens (`garden_needs`, Gardens): kind -> what they like there ("plants/<id>", "bushes/<id>",
## "trees/<id>"), and all of that together (-> true).
static var GARDENERS := {}
static var GARDEN_LIKES := {}
## The kinds that live under the ground: those whose `biomes` are kinds of cave (WildlifeCaves; id -> true).
static var CAVERS := {}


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
	BORN = {}
	NIBBLERS = {}
	HOMELY = {}
	GARDENERS = {}
	GARDEN_LIKES = {}
	CAVERS = {}
	var caves := {}
	for r: Dictionary in Content.records("biomes"):
		if r.get("where", "") == "cave":
			caves[r.id] = true
	for r in Content.records("creatures"):
		SPECIES[r.id] = r
		if r.get("carcass", "") != "":
			CARCASSES[r.carcass] = true
		if r.get("catch", "") != "" and r.get("swims", false):
			CATCHES[r.catch] = true
		if not r.get("biomes", []).is_empty() and r.biomes.all(func(b: String) -> bool: return caves.has(b)):
			CAVERS[r.id] = true
	for id: String in SPECIES:
		var spec: Dictionary = SPECIES[id]
		if int(spec.get("nibbles", 0)) > 0:
			NIBBLERS[id] = true
		if spec.get("homely", false):
			HOMELY[id] = true
		if int(spec.get("garden_needs", 0)) > 0:
			var likes := []
			for what: String in ["plants", "bushes", "trees"]:
				for thing: String in spec["garden_" + what]:
					likes.append(what + "/" + thing)
					GARDEN_LIKES[what + "/" + thing] = true
			GARDENERS[id] = likes
		if int(spec.litter[1]) > 0 and SPECIES.has(spec.young):
			BORN[spec.young] = id
		if spec.count <= 0 or spec.flock[1] <= 1:
			continue
		for other: String in [spec.get("mate", ""), spec.get("young", "") if float(spec.get("wild_young", 0.0)) > 0.0 else ""]:
			if other != id and SPECIES.has(other) and SPECIES[other].count <= 0:
				ESCORTS[other] = id


## The name of breed `breed` (a word of a species' `breeds`) for the player: the phrase `[breed.<word>]` of the lang
## files (a mod with a breed of its own brings it).
static func breed_title(breed: String) -> String:
	return "[breed.%s]" % breed


## The breed of an animal of species `spec` that looks as its tint `tint` says, "" for a species without breeds.
static func breed_of(spec: Dictionary, tint: int) -> String:
	var breeds: Array = spec.get("breeds", [])
	return "" if breeds.is_empty() else breeds[posmod(tint, breeds.size())]


## Whether one of kind `spec` of tint `tint` has its kind's `trophy` and casts what it `casts`: a stag, not a doe.
static func has_trophy(spec: Dictionary, tint: int) -> bool:
	return spec.trophy_breed == "" or breed_of(spec, tint) == spec.trophy_breed


## What a person takes off a tame animal of species `spec` again and again as it grows back: its `wool` or its `milk`, ""
## for none.
static func grown(spec: Dictionary) -> String:
	return spec.wool if spec.get("wool", "") != "" else spec.get("milk", "")


## The days in which that grows back (`wool_days`, `milk_days`).
static func grown_days(spec: Dictionary) -> float:
	return float(spec.wool_days if spec.get("wool", "") != "" else spec.milk_days)


## Which of the looks of what grows on it (its `wool_looks`, 0 the whole fleece or a full udder, the last just shorn or
## milked) an animal of species `spec` has on which it has grown `share` (0..1).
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
		var tail: int = SPECIES[id].limp + SPECIES[id].call + SPECIES[id].sit + SPECIES[id].run + SPECIES[id].hurt + SPECIES[id].death
		if id != HUMAN and tail > 0 and maxi(SPECIES[id].walk, 0) + SPECIES[id].hop + SPECIES[id].attack + tail >= SPECIES[id].frames:
			out.append("creatures: `%s` has %d frames of its limp, cry, sitting, run, hurt and death, after its walk, hop and attack, of %d" \
				% [id, tail, SPECIES[id].frames])
		if SPECIES[id].flock[0] > SPECIES[id].flock[1]:
			out.append("creatures: `%s`: flock [from, to] has from above to" % id)
		if SPECIES[id].litter[0] > SPECIES[id].litter[1]:
			out.append("creatures: `%s`: litter [from, to] has from above to" % id)
		if SPECIES[id].mother != "" and not SPECIES[id].mother in SPECIES[id].breeds:
			out.append("creatures: `%s`: its mother is `%s`, none of its breeds" % [id, SPECIES[id].mother])
		for breed: String in [SPECIES[id].spars, SPECIES[id].winter_breed]:
			if breed != "" and not breed in SPECIES[id].breeds:
				out.append("creatures: `%s` names `%s`, none of its breeds" % [id, breed])
		if SPECIES[id].wool != "" and SPECIES[id].milk != "":
			out.append("creatures: `%s` gives both wool and milk: one thing grows on a tame animal" % id)
		if SPECIES[id].warns > maxi(1, SPECIES[id].attack):
			out.append("creatures: `%s` warns in %d frames of its %d attack ones" % [id, SPECIES[id].warns, SPECIES[id].attack])
		for w: Dictionary in SPECIES[id].wild_breeds:
			if not w.breed in SPECIES[id].breeds:
				out.append("creatures: `%s`: wild_breeds names `%s`, none of its breeds" % [id, w.breed])
	return out


## The least mass (kg) of a beast that falls into a pit or is held by a noose for large ones (Items' `big_trap`).
const LARGE := 30.0


## Whether kind `id` of species `spec` is caught by the traps for large beasts: it walks, is heavy enough and
## no young one of a wild family (BORN).
static func is_large(id: String, spec: Dictionary) -> bool:
	return id != HUMAN and float(spec.get("mass", 0.0)) >= LARGE and not spec.get("swims", false) and not spec.get("flies", false) \
			and spec.get("roost", "") != "trees" and not BORN.has(id)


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
	return "meat" in a.diet and b.mass <= a.mass * PREY_RATIO and reaches(eater, target) and (not a.get("fishes", false) or b.swims)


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
	if BORN.get(self_kind, "") == other:
		# A young one of the wild is not afraid of its own.
		return false
	return is_food(other, self_kind) or is_pack_food(other, self_kind) or ("meat" in b.diet and b.mass >= a.mass * THREAT_RATIO and reaches(other, self_kind))


## Whether a species lays item `id` (its `lays`): an egg.
static func is_laid(id: String) -> bool:
	return SPECIES.values().any(func(s: Dictionary) -> bool: return s.lays == id)


## The most of what they lay (`clutch`) a family has in its home, item `den`; 0 for a home of none that lays.
static func most_laid(den: String) -> int:
	for s: Dictionary in SPECIES.values():
		if s.den == den and s.lays != "":
			return s.clutch
	return 0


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


## The states of a beast at somebody: warning them off, at them, round them (`circle`, `stalk`), making ready to strike
## (`windup`), striking (`rush`, `bite`) and out of breath after it (`spent`).
const ATTACKS := ["warn", "charge", "circle", "stalk", "windup", "rush", "bite", "spent"]


## Whether animal `a` (the client's copy too) makes ready to attack a person or attacks one now.
static func attacks(a) -> bool:
	return a.state in ATTACKS
