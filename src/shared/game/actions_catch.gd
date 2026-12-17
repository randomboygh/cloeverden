extends "res://src/shared/game/actions_tame.gd"
## Catching insects with a net (backlog 2г item 12, decision 213; content/animals/insects): the action button with
## a net (a tool of class `net`) in the hand, or a tap on a butterfly with it, swings the net: a creature in front
## that some insect item is caught off (its `insect_of`, in that tint) is taken out of the world into the bag as
## that item; with none there, a sweep over what is in front (water, a flower, tall grass) finds one of the insects
## that live there (`insect_in`) in their season and time of day by their `insect_chance`, else nothing. Each swing
## costs a swing's stamina and teaches Hunting a little (`skilled`, NET_LEARN of its time). Held, the action button
## lets an insect go (let_go): a butterfly flies off as a creature of its tint again. Pinning insects in a case is
## Placed.tap_pin.


## How far in front a net reaches a flying insect (world units, from the body's middle), how wide (the cosine of
## the half angle) and how far over or under the body's middle.
const NET_REACH := 1.6
const NET_CONE := 0.5
const NET_HIGH := 1.6
## The share of a swing's time that goes to Hunting as points.
const NET_LEARN := 0.5
## The daylight over which it is day for the insects of the day (Clock.daylight).
const DAY_LIGHT := 0.3
## The seasons by Clock.season, as the insects' `insect_seasons` name them.
const SEASONS := ["spring", "summer", "autumn", "winter"]


## Whether the hand in use of `who` holds a net.
static func nets(who) -> bool:
	return Tools.of(who.held()).get("tool", "") == "net"


## Whether item `id` is a live insect (`insect`).
static func is_insect(id: String) -> bool:
	return id != "" and Items.get_item(id).get("insect", false)


## The insect item a creature of `kind` in tint `tint` is caught as, "" for none.
static func insect_of(kind: String, tint: int) -> String:
	for id: String in Items.IDS:
		var rec := Items.get_item(id)
		if rec.get("insect", false) and rec.get("insect_of", "") == kind and int(rec.get("insect_tint", -1)) in [-1, tint]:
			return id
	return ""


## A swing of the net of `who` (toward `dir`, else the way the body faces): the creature caught, or an insect
## swept out of what is in front, or a swing at the air. The swing done, {"swing"} with no strength left.
func net_swing(who, dir := Vector2.ZERO) -> Dictionary:
	var t: Dictionary = who.tool()
	if not who.act("swing", "hunt"):
		return {"swing": IDLE_SWING}
	var way := Vector2(who.facing_step()) if dir == Vector2.ZERO else dir
	way = way.normalized() if way != Vector2.ZERO else Vector2(0.0, 1.0)
	var at: Vector3 = who.position + Vector3(way.x, 0.5, way.y) * CELL
	var swing := skilled(who, "hunt", t.swing, NET_LEARN)
	var a = _netted(who, way)
	if a != null:
		var id := insect_of(a.kind, a.tint)
		if who.give(id, 1) < 1:
			who.nag("full", "[the_bag_is_full]")
		else:
			wildlife.take(a)
			who.note("insects")
			who.use_tool()
		return _work(swing, "", a.pos)
	var found := _swept(who, way)
	if found != "":
		if who.give(found, 1) < 1:
			who.nag("full", "[the_bag_is_full]")
		else:
			who.note("insects")
			who.use_tool()
	return _work(swing, "", at)


## The animal in front of `who` along `way` that the net catches (some insect is caught off it), the nearest;
## null for none.
func _netted(who, way: Vector2):
	if wildlife == null:
		return null
	var mid: Vector3 = who.position + Vector3(0.0, 0.5 * CELL, 0.0)
	var best = null
	var best_d := INF
	for a in wildlife.animals:
		if a.gone or insect_of(a.kind, a.tint) == "":
			continue
		var d := Vector2(a.pos.x - mid.x, a.pos.z - mid.z)
		if d.length() > NET_REACH + a.radius or absf(a.pos.y - mid.y) > NET_HIGH:
			continue
		if d.length() > 0.2 and d.normalized().dot(way) < NET_CONE:
			continue
		if d.length() < best_d:
			best_d = d.length()
			best = a
	return best


## What a sweep of the net of `who` along `way` finds in front: one of the insects living there by its chance, in
## its season and time; "" for none.
func _swept(who, way: Vector2) -> String:
	var where := _sweep_place(who, way)
	if where == "":
		return ""
	var season: String = SEASONS[clampi(clock.season, 0, 3)] if clock != null else "summer"
	var day: bool = clock == null or clock.daylight() > DAY_LIGHT
	for id: String in Items.IDS:
		var rec := Items.get_item(id)
		if not rec.get("insect", false) or rec.get("insect_in", "none") != where:
			continue
		var seasons: Array = rec.get("insect_seasons", [])
		if not seasons.is_empty() and not season in seasons:
			continue
		var time: String = rec.get("insect_time", "day")
		if time == "day" and not day or time == "night" and day:
			continue
		if Dice.unit() < float(rec.get("insect_chance", 0.0)):
			return id
	return ""


## What is in front of `who` along `way` for a sweep of the net: "water" (open water), "flowers" (a flower),
## "grass" (tall grass), "" for none.
func _sweep_place(who, way: Vector2) -> String:
	if water_ahead(who.position, way, DRINK_REACH).is_finite():
		return "water"
	var feet: Vector3i = who.feet()
	var step := Tools.step_of(way)
	for c: Vector3i in [feet + Vector3i(step.x, 0, step.y), feet, feet + Vector3i(step.x, -1, step.y)]:
		var top := Vector3i(c.x, world.surface_y(c.x, c.z) - 1, c.z)
		if absi(top.y - feet.y) > 2:
			continue
		var on: Array = Grass.plants_on(world, top.x, top.y, top.z)
		if Plants.FLOWERS != "" and Plants.FLOWERS in on:
			return "flowers"
		if Grass.has_tall(world, top):
			return "grass"
	return ""


## `who` lets the insect in the hand go in front of them: a butterfly (an insect caught off a creature) flies off
## again in its tint. The swing done, {} for no insect in the hand.
func let_go(who) -> Dictionary:
	var id: String = who.held()
	if not is_insect(id) or who.is_dead() or who.inventory.remove(id, 1) < 1:
		return {}
	var dir := Vector2(who.facing_step())
	dir = dir.normalized() if dir != Vector2.ZERO else Vector2(0.0, 1.0)
	var at: Vector3 = who.position + Vector3(dir.x, 0.5, dir.y) * CELL
	var rec := Items.get_item(id)
	var kind: String = rec.get("insect_of", "")
	if wildlife != null and kind != "" and AiRules.SPECIES.has(kind):
		var a = wildlife.release(kind, at, -1)
		var tints: Array = AiRules.SPECIES[kind].tints
		var tint := int(rec.get("insect_tint", -1))
		if tint >= 0 and tint < tints.size():
			a.tint = tint
	return _work(IDLE_SWING, "reach", at)
