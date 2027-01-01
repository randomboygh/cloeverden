extends "res://src/shared/game/hands/actions_tame.gd"
## Catching insects with a net (backlog 2г item 12, decision 213; content/animals/insects): the action button with
## a net (a tool of class `net`) in the hand, or a tap on a butterfly with it, swings the net: a creature in front
## that some insect item is caught off (its `insect.of`, in that tint) is taken out of the world into the bag as
## that item; with none there, a sweep over what is in front (water, a flower, tall grass) finds one of the insects
## that live there (`insect.where`) in their season and time of day by their `insect.chance`, else nothing. Each swing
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
## The share of a swing at which the net reaches the butterfly (frames 3-4 of the swing).
const NET_REACHES := 0.5
## The daylight over which it is day for the insects of the day (Clock.daylight).
const DAY_LIGHT := 0.3
## The seasons by Clock.season, as the insects' `insect.seasons` name them.
const SEASONS := ["spring", "summer", "autumn", "winter"]


## Whether the hand in use of `who` holds a net.
static func nets(who) -> bool:
	return Tools.of(who.held()).get("tool", "") == "net"


## Whether item `id` is a live insect (`insect`).
static func is_insect(id: String) -> bool:
	return id != "" and Items.get_item(id).get("insect", {}).get("here", false)


## The insect item a creature of `kind` in tint `tint` is caught as, "" for none.
static func insect_of(kind: String, tint: int) -> String:
	for id: String in Items.IDS:
		var rec := Items.get_item(id)
		if rec.get("insect", {}).get("here", false) and rec.get("insect", {}).get("of", "") == kind and int(rec.get("insect", {}).get("tint", -1)) in [-1, tint]:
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
		# It is taken as the net reaches it, not as the swing starts (step_nets).
		_netting.append([who, a, swing * NET_REACHES])
		return _work(swing, "", a.pos)
	var found := _swept(who, way)
	if found != "":
		if _come(who, found) < 1:
			who.nag("full", "[the_bag_is_full]")
		else:
			who.note("insects")
			who.use_tool()
			did.emit(who, "caught", Items.get_item(found).get("id", found))
	return _work(swing, "", at)


## The butterflies a net swing is on its way to: [who, animal, seconds left till the net reaches it].
var _netting: Array = []


## Whether a swing of a net is already on its way to animal `a`.
func _is_netting(a) -> bool:
	for n: Array in _netting:
		if n[1] == a:
			return true
	return false


## The swings of nets that reach their butterfly: it goes into the bag of the one swinging when `seconds` pass
## (NET_REACHES of the swing), and is not taken when the bag is full, or it is gone already (caught by
## another, or the one swinging died).
func step_nets(seconds: float) -> void:
	for i in range(_netting.size() - 1, -1, -1):
		var n: Array = _netting[i]
		n[2] -= seconds
		if n[2] > 0.0:
			continue
		_netting.remove_at(i)
		var who = n[0]
		var a = n[1]
		if a.gone or wildlife == null or who.is_dead():
			continue
		var id := insect_of(a.kind, a.tint)
		if id == "" or _come(who, id) < 1:
			who.nag("full", "[the_bag_is_full]")
			continue
		wildlife.take(a)
		who.note("insects")
		who.use_tool()
		did.emit(who, "caught", Items.get_item(id).get("id", id))


## The animal in front of `who` along `way` that the net catches (some insect is caught off it), the nearest;
## null for none.
func _netted(who, way: Vector2):
	if wildlife == null:
		return null
	var mid: Vector3 = who.position + Vector3(0.0, 0.5 * CELL, 0.0)
	var best = null
	var best_d := INF
	for a in wildlife.animals:
		if a.gone or insect_of(a.kind, a.tint) == "" or _is_netting(a):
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
		if not rec.get("insect", {}).get("here", false) or rec.get("insect", {}).get("where", "none") != where:
			continue
		var seasons: Array = rec.get("insect", {}).get("seasons", [])
		if not seasons.is_empty() and not season in seasons:
			continue
		var time: String = rec.get("insect", {}).get("time", "day")
		if time == "day" and not day or time == "night" and day:
			continue
		if Dice.unit() < float(rec.get("insect", {}).get("chance", 0.0)):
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
	var kind: String = rec.get("insect", {}).get("of", "")
	if wildlife != null and kind != "" and AiRules.SPECIES.has(kind):
		var a = wildlife.release(kind, at, -1)
		var tints: Array = AiRules.SPECIES[kind].tints
		var tint := int(rec.get("insect", {}).get("tint", -1))
		if tint >= 0 and tint < tints.size():
			a.tint = tint
	return _work(IDLE_SWING, "reach", at)
