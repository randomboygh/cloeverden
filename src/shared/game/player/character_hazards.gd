extends "res://src/shared/game/player/character_lights.gd"
## The character, part 3 (see character.gd): what hurts the body (fire, a hot cell, a plant that
## pricks, a fall), hardiness growing by it, the jump and the pace of a vessel ridden.

const Vessels := preload("res://src/shared/game/placed/vessels.gd")
const Guards := preload("res://src/shared/game/people/guards.gd")


## Hardiness grows by the health lost (Vitals.suffered) and the time spent in hardship.
func _endure(delta: float) -> void:
	var s := SkillSet.Skills.of_role("endure")
	var v := vitals
	var points: float = v.suffered * float(s.get("each", 0.0))
	v.suffered = 0.0
	if v.satiety < v.HUNGRY or v.water < v.THIRSTY or v.warmth < v.COLD or v.warmth > v.HOT:
		points += ENDURE_HARDSHIP * delta
	skills.gain("endure", points)


## A body that lands more than Vitals.FALL_SAFE levels below where it last stood is hurt
## (Vitals.fall): measured from the ground, not from the top of a jump; deep water under
## the landing takes the whole fall, shallow water half. What the body stands on is
## asked of the world at the place the client told (Body.standing), not of the client's
## word; on a ladder the body falls nowhere (Body.on_ladder). A drop faster than any fall or a step longer than any stride (`leapt`: a
## teleport, the test page's «перейти») or the playtest's jumps in the air start the
## count again; the playtest's walk through everything (Body.noclip) never falls.
func _fall(p: Vector3, delta: float, leapt := false) -> void:
	if body == null or body.world == null:
		return
	var y := p.y / CELL
	var prev := _prev_y
	_prev_y = y
	if body.noclip:
		# The walk through everything falls nowhere: a fall counts from where it next stands without it.
		_ground_y = -INF
		return
	if y == prev and y == _ground_y and not leapt and not body.air_jumps:
		# Standing where it stood, on the ground it last stood on: nothing to measure (the
		# ladder, the water and the ground were asked of the world every frame, WA-032).
		return
	if leapt or body.air_jumps or not is_finite(prev) or prev - y > body.MAX_FALL * delta + 1.0:
		_ground_y = -INF
	if body.on_ladder(p):
		# Held by a ladder: no fall from there, the next counts from it.
		_ground_y = y
		return
	var water: int = body.water_under(p)
	if water == 0 and not body.standing(p):
		return
	var levels := _ground_y - y
	_ground_y = y
	if levels <= vitals.FALL_SAFE or water >= 2:
		return
	var hurt: float = vitals.fall(levels, water == 1)
	if hurt > 0.0:
		note("falls")
		say(Lang.line("[fall_from_a_height_health]", [roundi(hurt)]))


## A burning campfire the body at `p` touches the logs of (Placed.burning), or tried to
## walk into this step (Body.bumped: a step stops short of what is in the way), burns
## it and throws it back, away from the fire's middle.
func _touch_fire(p: Vector3) -> void:
	var fire: Dictionary = placed.burning(p)
	if fire.is_empty() and body.bumped.is_finite():
		fire = placed.burning(body.bumped)
	if fire.is_empty():
		return
	vitals.burn(placed.fuel_share(fire))
	_burn_wait = BURN_PAUSE
	var mid: Vector3 = placed.center(fire)
	var away := Vector2(p.x - mid.x, p.z - mid.z)
	if away.length() < 0.01:
		away = Vector2(0.0, 1.0)
	body.knock(away, BURN_KNOCK, BURN_HOP)


## A forest fire burning the column the body at `p` stands in (Wildfire.burning) burns it
## as a campfire's flames do, and throws it back out of the column.
func _touch_wildfire(p: Vector3) -> void:
	var col := Vector2i(floori(p.x / WorldData.CELL), floori(p.z / WorldData.CELL))
	var fire: Dictionary = wildfire.burning.get(col, {})
	if fire.is_empty() or p.y / WorldData.CELL > fire.y + 2.5 or p.y / WorldData.CELL < fire.y - 1.0:
		return
	vitals.burn(1.0)
	_burn_wait = BURN_PAUSE
	var away := Vector2(p.x / WorldData.CELL - col.x - 0.5, p.z / WorldData.CELL - col.y - 0.5)
	if away.length() < 0.01:
		away = Vector2(0.0, 1.0)
	body.knock(away, BURN_KNOCK, BURN_HOP)


## Ground that burns (Mat.burns: lava) the body at `p` (world units) stands on, or tried
## to walk into this step (Body.bumped), burns it and throws it back, away from the
## middle of the burning cell.
func _touch_hot(p: Vector3) -> void:
	if world == null or body == null:
		return
	var cell := Vector3i(floori(p.x / CELL), floori(p.y / CELL - 0.01), floori(p.z / CELL))
	var hot := _burns_at(cell)
	if hot <= 0.0 and body.bumped.is_finite():
		var b: Vector3 = body.bumped
		cell = Vector3i(floori(b.x / CELL), floori(b.y / CELL + 0.01), floori(b.z / CELL))
		hot = _burns_at(cell)
	if hot <= 0.0:
		return
	vitals.wound(hot, "fire")
	_burn_wait = BURN_PAUSE
	var away := Vector2(p.x - (cell.x + 0.5) * CELL, p.z - (cell.z + 0.5) * CELL)
	if away.length() < 0.01:
		away = Vector2(0.0, 1.0)
	body.knock(away, BURN_KNOCK, BURN_HOP)


## A plant that pricks (its `pricks`: a cactus, which stops the body, Body.solid_near)
## the body at `p` touches, or tried to walk into this step (Body.bumped), takes its
## `pricks` of health and throws the body back, away from its root.
func _touch_spines(p: Vector3) -> void:
	if body == null or body.world == null or Plants.SOLID.is_empty() or riding != "":
		return
	var plant: Array = body.solid_near(p, PRICK_REACH)
	if plant.is_empty() and body.bumped.is_finite():
		plant = body.solid_near(body.bumped, PRICK_REACH)
	if plant.is_empty():
		return
	var hurt: float = Plants.SOLID[plant[0]].get("pricks", 0.0)
	if hurt <= 0.0:
		return
	vitals.wound(hurt, "plant:" + str(plant[0]))
	_prick_wait = PRICK_PAUSE
	var root: Vector3 = plant[1]
	var away := Vector2(p.x - root.x, p.z - root.z)
	if away.length() < 0.01:
		away = Vector2(0.0, 1.0)
	body.knock(away, PRICK_KNOCK, PRICK_HOP)


## The health a touch of the cell at `c` takes (Mat.burns), 0 for most.
func _burns_at(c: Vector3i) -> float:
	var m: int = world.get_cell(c.x, c.y, c.z)
	return Mat.burns[m] if m >= 0 and m < Mat.burns.size() else 0.0


## Whether the character may jump now: not when overloaded or out of breath.
func can_jump() -> bool:
	return vitals.can("jump") and not inventory.overloaded()


## The body was put somewhere (coming back, a teleport): a fall counts from where it
## next stands.
func forget_fall() -> void:
	_ground_y = -INF
	_prev_y = INF


## The share of the walking pace left while another player is on the back (Carries): the stronger, the more.
func carry_pace() -> float:
	return lerpf(BACK_PACE, BACK_PACE_MOST, skills.share_of("carry")) if carries != 0 else 1.0


## The share of the walking pace on the back of the animal ridden (Riding): its species' `ride_walk`, or `ride_run`, slower by
## its load, at a gallop; what the rider themselves carries does not slow it.
func steed_pace() -> float:
	var spec: Dictionary = AiRules.SPECIES.get(steed_kind, {})
	if spec.is_empty():
		return 1.0
	var walk := float(spec.ride_walk)
	return maxf(walk, float(spec.ride_run) * steed_slow) if gallop and not steed_tired else walk


## The share of the walking pace the body goes at with all it bears (Body.load_scale).
func load_pace() -> float:
	return steed_pace() if steed != 0 else inventory.speed_factor() * vitals.speed_factor() * carry_pace() * guard_pace() * web_pace()


## The share of the walking pace left with a shield held up (Guards).
func guard_pace() -> float:
	return Guards.PACE if guard != "" else 1.0


## The share of the walking pace left in a spider's web (its item's `web`).
func web_pace() -> float:
	var e: Dictionary = placed.web_at(position) if placed != null else {}
	return 1.0 if e.is_empty() else float(Items.get_item(e.item).web.share)


## Carried on another's back to `at` (Carries): no walk of their own, nor a fall.
func carry_to(at: Vector3) -> void:
	_last_at = at
	forget_fall()


## Put down where they were carried to.
func let_down() -> void:
	forget_fall()


## How much the wind takes the vessel ridden (its item's `windage`, Body.windage); 0 on foot.
func windage() -> float:
	return float(Items.get_item(riding).get("vessel", {}).get("windage", 0.0)) if riding != "" and Items.has(riding) else 0.0


## The hull of the vessel rowed that must lie on water (Body.hull): its item's `hull` (half
## the width, half the length, the bow's narrowing, cells); Body.HULL round carried on
## the back seat (where the rower's hull is the one kept to the water) or for none.
func hull() -> Vector3:
	return Vessels.hull_of(riding if seat == 0 else "")


## The share of the walking pace the vessel ridden goes at (Body.vessel): the item's
## `vessel` (its oars come with it), slower by LOAD_AFLOAT of what an overloaded bag
## takes off walking and by what it carries (cargo_slow); 0 on foot.
func vessel_pace() -> float:
	if riding == "" or not Items.has(riding):
		return 0.0
	var it := Items.get_item(riding)
	return float(it.get("vessel", {}).get("speed", 0.0)) * (1.0 - (1.0 - inventory.speed_factor()) * LOAD_AFLOAT) \
		* cargo_slow(riding, cargo_kg)


## The share of its pace vessel item `item` keeps carrying `kg` (user 2026-12-20: a laden
## boat goes slower): down in even steps by its `cargo.slow` at its `cargo.full` kg and
## past it; 1 for none.
static func cargo_slow(item: String, kg: float) -> float:
	var it := Items.get_item(item)
	var full := float(it.get("cargo", {}).get("full", 0.0))
	if full <= 0.0 or kg <= 0.0:
		return 1.0
	return 1.0 - float(it.get("cargo", {}).get("slow", 0.0)) * minf(1.0, kg / full)
