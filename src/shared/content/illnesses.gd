extends RefCounted
## The illnesses (decision 210), read from `content/*/data/illnesses.yaml` (see Content):
## what a character catches from food gone stale and from raw water drunk by hand, and how
## it acts until it passes (Vitals.fall_ill). Shared, so the server rolls them and the
## client names them.

const Content := preload("res://src/shared/content/content.gd")

## The illnesses loaded, by `order` (then id).
static var ALL: Array = []
static var BY_ID := {}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	ALL = Content.records("illnesses").duplicate()
	ALL.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.order < b.order or (a.order == b.order and a.id < b.id))
	BY_ID = {}
	for r: Dictionary in ALL:
		BY_ID[r.id] = r


## The record of illness `id`, {} for none.
static func get_record(id: String) -> Dictionary:
	return BY_ID.get(id, {})


## The chance illness `r` is caught from food at `fresh` of its freshness (1 fresh .. 0
## rotten, -1 for what does not spoil): none above its `stale_below`, then from
## `stale_chance`[0] growing to `stale_chance`[1] at rotten.
static func food_chance(r: Dictionary, fresh: float) -> float:
	var below: float = r.get("stale_below", 0.5)
	if fresh < 0.0 or fresh >= below or below <= 0.0:
		return 0.0
	var c: Array = r.get("stale_chance", [0.0, 0.0])
	return lerpf(float(c[0]), float(c[1]), clampf(1.0 - fresh / below, 0.0, 1.0))


## The chance illness `r` is caught from a gulp of raw water, of a swamp (`marsh`) or not.
static func water_chance(r: Dictionary, marsh: bool) -> float:
	return float(r.get("marsh_chance" if marsh else "water_chance", 0.0))


## Whether food at `fresh` of its freshness may make one ill (Inventory.freshness): what
## the item card warns of.
static func stale(fresh: float) -> bool:
	for r: Dictionary in ALL:
		if food_chance(r, fresh) > 0.0:
			return true
	return false


## The illness caught eating food at `fresh` of its freshness, rolled with `roll`
## (a Callable giving 0..1, randf on the server), "" for none: each illness in turn, the
## item's own `sickens` (raw food) with the first illness that comes from food; `guard`
## (the herbalism skill's, SkillSet.guard) takes that share off every chance.
static func from_food(fresh: float, sickens: float, roll: Callable, guard := 0.0) -> String:
	for r: Dictionary in ALL:
		var c := food_chance(r, fresh)
		var from_food := float((r.get("stale_chance", [0.0, 0.0]) as Array).max()) > 0.0
		if from_food:
			c = maxf(c, sickens)
		c *= 1.0 - clampf(guard, 0.0, 1.0)
		if c > 0.0 and float(roll.call()) < c:
			return r.id
	return ""


## The illness caught from a gulp of raw water (of a swamp: `marsh`), "" for none;
## `guard` as for from_food.
static func from_water(marsh: bool, roll: Callable, guard := 0.0) -> String:
	for r: Dictionary in ALL:
		var c := water_chance(r, marsh) * (1.0 - clampf(guard, 0.0, 1.0))
		if c > 0.0 and float(roll.call()) < c:
			return r.id
	return ""


## What is wrong with the loaded illnesses for the engine: a chance from stale food that
## falls as the food rots.
static func check() -> PackedStringArray:
	var out: PackedStringArray = []
	for r: Dictionary in ALL:
		var c: Array = r.get("stale_chance", [0.0, 0.0])
		if float(c[0]) > float(c[1]):
			out.append("illnesses: `%s` stale_chance %s falls as food rots" % [r.id, str(c)])
	return out
