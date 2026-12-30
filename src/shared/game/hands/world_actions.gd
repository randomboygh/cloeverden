extends "res://src/shared/game/hands/actions_dive.gd"
## What a character's hands do to the world (plan/design/character.md, "Взаимодействие с
## миром"): digging cells, cutting the grass, chopping and felling trees, placing blocks,
## the action button's work in front of the body, taking things off the ground, berries
## and branches off bushes and trees, planting, farming (beds, sowing, watering,
## reaping, the growth of crops), and the spring that gives them back. What
## each tool can do is Tools; these are the rules the server will run.
##
## `who` is the one acting (Character on the client) and gives: `inventory` (Inventory),
## `position` (the body, in world units), `held_back` (where it threw things away),
## `feet()` (the cell of its feet), `facing_step()` (the column step it faces),
## `moving()`, `overlaps_cell(cell)`, `held()` (the item in the hand in use), `tool()`
## (that item's record as a tool, Tools.of), `brush()` (one of Tools.BRUSHES), `act(action)`
## (pays the stamina, false when too tired), `give(id, n, worn)` (into the bag, returns how
## many fit), `use_tool()` (wears the tool in use), `nag(reason, text)` and `say(text)`
## (messages to the player), `note(stat, n)` (counts a deed in its life's statistics),
## `is_dead()` and `sacks` (where its death sacks lie).
##
## A swing that did something returns {"swing": seconds until the hands can swing again,
## "work": the work to play (see Player.work), "time": its seconds, "at": what it is done
## to, in world units}; one that did nothing returns {}, or only {"swing"} for a short
## wait. What changes in the world is told through the signals, for the views (the
## chunks, the things on the ground) and later the network.

const Plans := preload("res://src/shared/game/plans/plans.gd")

## The blueprint's ghost cells (Plans): the action button with a block builds them.
var plans
## Chunks a step the spring's reset clears at most (step_spring), and the chunks still to
## look at since the spring began.
const SPRING_CHUNKS := 8
var _spring_keys: Array = []


## The action button: works in front of `who` with the hand in use (placing nothing higher
## than level `top`). With a block in hand it builds the blueprint's ghost cells within
## reach (Plans.build), else the block is placed in front (filling a hole first), seeds and bushes
## planted. A weapon strikes an animal in front, or shoots; a tool strikes a foe of a fight or a beast that attacks; a beast's body lying before the
## feet is taken up (take_body). A tool or bare hands first work the nearest tree or bush in front that they
## can do something to (see useful: an axe chops, hands gather, a sword knocks berries
## off, a shovel digs a bush out) after the farming work in front (a hoe tills, a can
## waters, a ripe crop is reaped: front_farm), then cut the grass in front (hands, sword, scythe),
## then dig one cell, in the order of Tools.front_cells (round the body, the one it faces
## first); with none of that the hand
## swings at the air. Setting down a placed thing and eating are not this module's.
func act_in_front(who, top: int) -> Dictionary:
	if plans != null and Plans.is_fence(who.held()) and plans.builds(who):
		return plans.build(self, who)
	match Tools.use_of(who.held()):
		"place":
			if plans != null and plans.builds(who):
				return plans.build(self, who)
			return place_in_front(who, top)
		"plant", "sow":
			if plant(who, who.held()):
				return _work(FRONT_PLACE_SWING, "reach", Vector3.INF)
			return {"swing": IDLE_SWING}
	if dived(who):
		return dive_work(who)
	if in_duel(who) and boat_kind(who) != "ashore":
		var arm := Tools.weapon(who.held())
		if Tools.shoots(arm):
			return shoot(who)
		if Tools.strikes(who.held(), who.tool()):
			return duel_blow(who)
	var pond := pond_work(who)
	if not pond.is_empty():
		return pond
	var afloat := boat(who)
	if not afloat.is_empty():
		return afloat
	var t: Dictionary = who.tool()
	if Tools.can_fish(t):
		return fish(who)
	if nets(who):
		return net_swing(who)
	if leisters(who):
		return thrust(who)
	if casts_net(who):
		return throw_net(who)
	if pans(who):
		return pan_wash(who)
	if is_insect(who.held()):
		return let_go(who)
	if Tools.cuts_ice(t) and not _attacked_ahead(who):
		return cut_ice(who)
	if fireflies_near(who):
		return catch_fireflies(who)
	var water := water_first(who)
	if water.is_finite():
		return drink(who, water)
	var tending := tend(who)
	if not tending.is_empty():
		return tending
	var arm := Tools.weapon(who.held())
	# A spear, a sling or a bow shoots ahead; a sword or a knife goes for an animal in
	# front first, any other hand for one right by the body. A beast's body lying before
	# it is taken up (as a tap on it takes it): after an animal to strike, before a shot.
	var body := body_ahead(who)
	if Tools.shoots(arm):
		return take_body(who, body) if not body.is_empty() else shoot(who)
	var blow := strike(who, Tools.hunts(arm))
	if not blow.is_empty():
		return blow
	miss(who)
	var missed := miss_with_tool(who)
	if not missed.is_empty():
		return missed
	var strong := strong_blow(who)
	if not strong.is_empty():
		return strong
	if not body.is_empty():
		return take_body(who, body)
	var farm := farm_in_front(who)
	if not farm.is_empty():
		return farm
	var work := front_choice(who)
	if work.has("trunk"):
		return chop(who, work.trunk)
	if work.has("tree") or work.has("bush"):
		return _gather_work(who, work)
	var salty := salty_ahead(who)
	if salty.is_finite():
		return drink(who, salty)
	if work.has("mow"):
		return mow_swing(who, work.mow)
	if work.has("dig"):
		var c: Vector3i = work.dig[0]
		return crewed(dig(who, work.dig, cell_swing(t, c)), "dig")
	if frozen_ahead(who):
		who.nag("ice", "[the_water_is_frozen]")
		return {"swing": IDLE_SWING}
	return swing_air(who, Vector3.INF)


## A sword's blow held on at no one (the user's ask 2026-12-22): struck at least ActionsFight.STRONG_FROM of its
## `draw`, it chops the tree right before the body with `strong_chop` of the blow grown by the hold (STRONG_BLOW;
## an axe of that power, so far less than an axe and slower for the hold), else cuts the tall grass in an arc
## `strong_area` cells wide before it (a scythe's is wider and cuts the grass to the ground), knocking the
## berries off the ripe bushes there. {} when the blow was not held so long (the draw is put down all the same)
## or there is neither: the press works on as it does.
func strong_blow(who) -> Dictionary:
	var t: Dictionary = who.tool()
	if not Tools.strong(t):
		return {}
	var k := blow_share(who, t)
	if k < STRONG_FROM:
		return {}
	var step: Vector2i = who.facing_step()
	var chop_share := float(t.get("strong_chop", 0.0))
	if chop_share > 0.0:
		var f: Vector3i = who.feet()
		for o in Tools.sector(step):
			# Only the columns before the body, the near ring first (Tools.sector's order).
			if o.x * step.x + o.y * step.y <= 0:
				continue
			var col := Vector2i(f.x + o.x, f.z + o.y)
			if not world.trees.has(col) or world.log_col(col.x, col.y) == 0:
				continue
			var trunk := trunk_cell(who, col)
			if absi(trunk.y - f.y) > 2:
				continue
			var power := maxi(1, roundi(float(t.power) * lerpf(1.0, STRONG_BLOW, k) * chop_share))
			var done := chop(who, trunk, power)
			if not done.is_empty():
				return done
	var area := int(t.get("strong_area", 0))
	if area > 0 and Tools.mows(t):
		var wide := t.duplicate()
		wide.area = area
		var cells := mow_targets(who, front_order(who), wide)
		if not cells.is_empty():
			return mow_swing(who, cells, area)
	return {}


## Gathers from the tree or the bush of `work` (see front_targets) with the hand in use of
## `who`: the swing done, or a short wait when there was nothing to take.
func _gather_work(who, work: Dictionary) -> Dictionary:
	if not gather(who, work):
		return {"swing": IDLE_SWING}
	var t: Dictionary = who.tool()
	var at: Vector3 = Vector3(work.bush) + Vector3(0.5, 0.4, 0.5) if work.has("bush") \
		else Vector3(trunk_cell(who, work.tree)) + Vector3(0.5, 0.5, 0.5)
	var done := _work(skilled(who, _gather_role(t), t.swing), "reach" if work.has("tree") else "", at * CELL, Mat.LEAVES)
	# Hands shook the tree (backlog 2г.2): the client sways its crown (TreeHits.shake_by_hand), others see
	# the reach at its trunk (Others).
	if work.has("tree"):
		done.shake = true
	return done


## The water in front of `who` the action button drinks from, or fills the vessel in hand
## at, before anything else (see act_in_front), INF for none: fresh water for an empty
## hand that is thirsty, water the vessel in hand takes. A tree or a bush in front that
## the hand gathers from, no farther than that water, comes first (a berry bush on the
## shore, the user's report 2026-11-20). The sea is not drunk: an empty hand only hears
## it is salty, after the gathering (salty_ahead).
func water_first(who) -> Vector3:
	if not _drinks_with(who):
		return Vector3.INF
	var water := water_ahead(who.position, Vector2(who.facing_step()).normalized(), DRINK_REACH, world.water_frozen)
	if not water.is_finite():
		return Vector3.INF
	if who.held() == "" or _drinks_bare(who):
		if not thirsty(who) or not fresh_water(water):
			return Vector3.INF
	elif not _fillable(who, water):
		return Vector3.INF
	return Vector3.INF if _gathers_before(who, water) else water


## The sea water in front of a thirsty `who` with an empty hand, INF for none: the
## action button only tells it is salty (drink), once there is nothing to gather.
func salty_ahead(who) -> Vector3:
	if not "vitals" in who or (who.held() != "" and not _drinks_bare(who)) or not thirsty(who):
		return Vector3.INF
	var water := water_ahead(who.position, Vector2(who.facing_step()).normalized(), DRINK_REACH, world.water_frozen)
	return water if water.is_finite() and not fresh_water(water) else Vector3.INF


## Whether only ice stands in front of `who` where the hand would drink or fill (winter
## queue 2д item 3, the user's pick «3Б» 2026-12-19): once all the water is frozen
## (WorldCells.water_frozen) it is not drunk, while it still freezes thin ice by open water
## is; a hole in the ice or snow melted in a pot gives water. A vessel in hand, or an empty
## one thirsty.
func frozen_ahead(who) -> bool:
	if not world.water_frozen or not _drinks_with(who) or who.held() == "" and not thirsty(who):
		return false
	var dir := Vector2(who.facing_step()).normalized()
	return water_ahead(who.position, dir, DRINK_REACH).is_finite() and not water_ahead(who.position, dir, DRINK_REACH, true).is_finite()


## How much farther than the water a tree or a bush in front may be and still come first
## (see water_first), in cells: the one it faces, right before the water, wins.
const GATHER_BEFORE_WATER := 0.25


## Whether a tree or a bush the hand of `who` gathers from (front_targets) stands in front
## of the body no farther than world point `water` (see water_first).
func _gathers_before(who, water: Vector3) -> bool:
	var from := Vector2(who.position.x, who.position.z) / CELL
	var dir := Vector2(who.facing_step()).normalized()
	var far := (Vector2(water.x, water.z) / CELL).distance_to(from) + GATHER_BEFORE_WATER
	var f: Vector3i = who.feet()
	for target in front_targets(who):
		var col := _target_col(target)
		if col == Vector2i(f.x, f.z):
			return true  # the bush the body stands in
		var off := Vector2(col.x + 0.5, col.y + 0.5) - from
		if off.dot(dir) > 0.0 and off.length() <= far:
			return true
	return false


## The top cell of the water at water cell `cell` when a tap there is for the water with the hand in use of `who`, however
## far it is (the client walks up to it, WaterAim): a drink, a vessel filled (wants_water), a river's sand washed
## in a pan. null for ice, for the water over a tunnel, and for a hand that works at the water its own way (a net, a cast net, a
## leister, a rod, an ice pick, a weapon that shoots).
func water_meant(who, cell: Vector3i) -> Variant:
	var t: Dictionary = who.tool()
	if nets(who) or leisters(who) or casts_net(who) or Tools.can_fish(t) or Tools.cuts_ice(t) or Tools.shoots(Tools.weapon(who.held())):
		return null
	var met: Variant = _water_top(who, cell)
	if met == null or world.water_frozen and world.frozen_at(met.x, met.z):
		return null
	var water := (Vector3(met) + Vector3(0.5, 1.0, 0.5)) * CELL
	return met if (river_water(water) if pans(who) else wants_water(who, water)) else null


## A tap or a click on `cell` (on its face `normal`) does what the action button does in
## front, in the same order, only at that cell instead of in front of the body (the user's
## ask, 2026-11-11): a shot, a rod or a drink first (the earlier parts aim them at the cell),
## then an animal standing on the cell is tended or hit, then the farming work on it,
## then with hands or a sword what is worth most on it and round it is gathered
## (tap_choice: food, then seeds, then the rest), and only then the earlier parts work the
## cell itself (a tree there, the grass on it, digging).
func dig_at(who, cell: Vector3i, normal: Vector3i) -> Dictionary:
	var t: Dictionary = who.tool()
	if nets(who):
		# A net swings toward the cell tapped: at a butterfly there, or a sweep of the grass, flowers or water.
		var toward := Vector2(cell.x + 0.5 - who.position.x / CELL, cell.z + 0.5 - who.position.z / CELL)
		return net_swing(who, toward if toward.length() > 0.05 else Vector2.ZERO)
	if leisters(who):
		return thrust(who, (Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL)
	if casts_net(who):
		return throw_net(who, (Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL)
	var washed: Variant = pan_tapped(who, cell, normal)
	if washed != null:
		return pan_wash(who, washed)
	if Tools.shoots(Tools.weapon(who.held())) or Tools.can_fish(t) or Tools.cuts_ice(t) or water_tapped(who, cell, normal).is_finite():
		return super(who, cell, normal)
	var done := _tap_animal(who, cell)
	if not done.is_empty():
		return done
	var farm: Variant = farm_at(who, cell)
	if farm != null:
		return farm
	var work := tap_choice(who, cell)
	if work.has("tree") or work.has("bush"):
		return _gather_work(who, work)
	if work.has("mow"):
		return mow_swing(who, work.mow)
	return super(who, cell, normal)


## An animal standing on `cell` (a tap on it, see dig_at) tended (fed, shorn, told to stay
## or follow) or hit by the hand in use of `who`, turned towards it; {} when none is there
## or nothing was done to it.
func _tap_animal(who, cell: Vector3i) -> Dictionary:
	if wildlife == null:
		return {}
	var aim := (Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL
	var on := false
	for a in wildlife.animals:
		if a.gone or a.health <= 0 or a.aloft() or absf(a.pos.y - aim.y) > 1.5 * CELL:
			continue
		if Vector2(a.pos.x - aim.x, a.pos.z - aim.z).length() <= a.radius + 0.5 * CELL:
			on = true
			break
	if not on:
		return {}
	var dir := Vector2(aim.x - who.position.x, aim.z - who.position.z)
	if dir.length() < 0.05:
		dir = Vector2.ZERO
	if nets(who):
		return net_swing(who, dir)
	if not tend_kind(who, dir) in ["", "release"]:
		var tending := tend(who, dir)
		if not tending.is_empty():
			return tending
	return strike(who, Tools.hunts(Tools.weapon(who.held())), dir)


## The tap ring round a tapped cell, in order: the cell itself, the four beside it, the
## four corners (see tap_choice).
const TAP_RING: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]


## What a tap or a click on `cell` gathers with hands or a sword (see dig_at), chosen as
## the action button chooses in front (front_choice), only at the cell instead of in
## front of the body: food first, also off the trees, bushes and grass right round the
## cell (TAP_RING), the nearest to it; else what is worth most on the cell itself (seeds,
## then the rest: the tree it is part of, the bush on it, its grass), so a click on grass
## or ground still works the cell it is aimed at. {"tree": column}, {"bush": cell},
## {"mow": cells}, or {} when nothing there gives anything (then the cell is dug).
func tap_choice(who, cell: Vector3i) -> Dictionary:
	var t: Dictionary = who.tool()
	if not t.tool in ["hand", "sword"] or not world.in_bounds(cell.x, cell.y, cell.z):
		return {}
	# A tap on a bush or on the air over the ground counts from the ground under it.
	var ground := cell if world.get_cell(cell.x, cell.y, cell.z) != Mat.AIR else cell + Vector3i.DOWN
	var best := {}
	var best_rank := float(DIG_RANK)
	var own: Variant = tree_of(cell)
	if own != null and _tree_in_reach(who, own) and useful(who, {"tree": own}):
		var r := _rank(_gives(who, {"tree": own}))
		if r < best_rank:
			best = {"tree": own}
			best_rank = r
	for o in TAP_RING:
		if best_rank == FOOD_RANK:
			break
		# Round the cell only food is worth going past the cell for.
		var top := float(DIG_RANK) if o == Vector2i.ZERO else FOOD_RANK + 0.25
		var col := Vector2i(ground.x + o.x, ground.z + o.y)
		if col != own and world.trees.has(col) and world.log_col(col.x, col.y) != 0 \
				and absi(trunk_cell(who, col).y - ground.y) <= 3 and _tree_in_reach(who, col) and useful(who, {"tree": col}):
			var r := _rank(_gives(who, {"tree": col}))
			if r < best_rank and r < top:
				best = {"tree": col}
				best_rank = r
		for dy in [0, -1, 1]:
			var c := Vector3i(col.x, ground.y + dy, col.y)
			var bush := c + Vector3i.UP
			if world.bushes.has(bush) and not too_far(who, bush, t.reach) and useful(who, {"bush": bush}):
				var r := _rank(_gives(who, {"bush": bush}))
				if r < best_rank and r < top:
					best = {"bush": bush}
					best_rank = r
			if Tools.mows(t) and can_mow(c, t) and not too_far(who, c, t.reach):
				var r := _mow_rank(c)
				if r < best_rank and r < top:
					best = {"mow": mow_targets(who, [c] as Array[Vector3i], t)}
					best_rank = r
	return best


## Whether the trunk of the tree on `col` is in reach of the hand in use of `who` (as dig_at checks it).
func _tree_in_reach(who, col: Vector2i) -> bool:
	return not too_far(who, trunk_cell(who, col), who.tool().reach)


## What the action button would do in front of `who` now (see act_in_front), changing
## nothing, for its label: "build" (the blueprint), "place", "plant", "fish", "pan" (a gold pan washes), "ice" (a hole cut), "drink", "fill" (a vessel at the
## water), "shoot", "hit" (a player or an animal there, a fish with a leister), "take" (a beast's body, body_ahead), "till", "water", "weed", "reap" (farming,
## front_farm), "chop", "gather" (a tree or a bush), "mow", "dig", or "" for a swing at
## the air.
func front_kind(who) -> String:
	if plans != null and Plans.is_fence(who.held()) and plans.builds(who):
		return "build"
	match Tools.use_of(who.held()):
		"place":
			return "build" if plans != null and plans.builds(who) else "place"
		"plant", "sow":
			return "plant"
	if dived(who):
		return "hit" if leisters(who) else ("gather" if bed_find(who) != NO_BED else "")
	var pond := pond_kind(who)
	if pond != "":
		return pond
	var afloat := boat_kind(who)
	if afloat != "":
		return afloat
	var t: Dictionary = who.tool()
	if Tools.can_fish(t) or Tools.casts_net(t):
		return "fish"
	if leisters(who):
		return "hit"
	if pans(who):
		return "pan"
	if Tools.cuts_ice(t) and not _attacked_ahead(who):
		return "ice"
	if fireflies_near(who):
		return "catch"
	if water_first(who).is_finite():
		return "drink" if who.held() == "" or _drinks_bare(who) else "fill"
	var tending := tend_kind(who)
	if tending != "":
		return tending
	var arm := Tools.weapon(who.held())
	var body := not body_ahead(who).is_empty()
	if Tools.shoots(arm):
		return "take" if body else "shoot"
	if _someone_in_front(who, Tools.hunts(arm)):
		return "hit"
	if body:
		return "take"
	var farm: Variant = front_farm(who)
	if farm != null:
		return farm[0]
	var choice := _choice_kind(who)
	match choice:
		"trunk":
			return "chop"
		"tree", "bush":
			return "gather"
	if salty_ahead(who).is_finite():
		return "drink"
	match choice:
		"mow":
			return "mow"
		"dig":
			return "dig"
	return ""


## Whether a blow of `who` would land on a player they may hit or an animal in front
## (see strike; only one right by the body unless `far`), without a word.
func _someone_in_front(who, far: bool) -> bool:
	var dir := Vector2(who.facing_step())
	var weapon := Tools.weapon(who.held())
	if fights != null and people.size() >= 2 and (not weapon.is_empty() or who.tool().tool == "hand"):
		var other = fights.in_front(who, people, dir, Tools.blow_reach(who.held()) if far else STRIKE_CLOSE, fights.STRIKE_CONE)
		if other != null and fights.why_not(who, other).is_empty():
			return true
	elif Tools.fights(who.tool()) and _fought(who, dir) != null:
		return true
	return wildlife != null and _beast(who, dir, far) != null


## Whether a foe of `who`'s fight or a beast that attacks stands before them within a blow's reach: an ice pick strikes
## then, not the ice.
func _attacked_ahead(who) -> bool:
	var dir := Vector2(who.facing_step())
	return _fought(who, dir) != null or wildlife != null \
			and wildlife.in_front(who.position, dir, wildlife.STRIKE_REACH, wildlife.STRIKE_CONE, false, AiRules.attacks) != null


## Places the block in hand round `who` (front_place_cells), in the hole it faces first.
func place_in_front(who, top: int) -> Dictionary:
	var s: Vector2i = who.facing_step()
	for cell in front_place_cells(who):
		if can_place(who, cell, top):
			var done := place_at(who, cell, Vector3i(s.x, 0, s.y if s.x == 0 else 0), top)
			done.swing = FRONT_PLACE_SWING
			return done
	who.nag("front", "[nowhere_nearby_to_place_it]")
	return {"swing": IDLE_SWING}


## The cells round `who` a block goes in, in order (Tools.place_cells): the near ring
## from the one it faces round to the one behind, below, level, above, then the ring
## beyond.
func front_place_cells(who) -> Array[Vector3i]:
	return Tools.place_cells(who.feet(), who.facing_step())


## What a swing of tool `t` in front of `who` would do: {"mow": cells} (the grass first,
## for the tools that cut it), {"dig": [cell]} (one cell), or {}.
func front_work(who, t: Dictionary) -> Dictionary:
	var order := front_order(who)
	if Tools.mows(t):
		var cells := mow_targets(who, order, t)
		if not cells.is_empty():
			return {"mow": cells}
	var cells := dig_targets(who, order, t, 1)
	return {"dig": cells} if not cells.is_empty() else {}


## The cells the action button digs, in order (Tools.front_cells: the near ring round
## the body, then the one beyond), counted from the cell over the ground the feet stand
## on; last the one under the feet while `who` stands still, so it is dug only once
## nothing the hand in use digs is left in both rings at the head, the waist and the
## ground and the pit it drops into is open on every side; then it starts again a level
## down.
func front_order(who) -> Array[Vector3i]:
	var f: Vector3i = who.feet()
	# On a slope the feet are down in the sloping cell: count from the cell over it.
	if world.get_cell(f.x, f.y, f.z) != Mat.AIR and world.get_cell(f.x, f.y + 1, f.z) == Mat.AIR:
		f += Vector3i.UP
	var cells := Tools.front_cells(f, who.facing_step())
	if not who.moving():
		cells.append(f + Vector3i.DOWN)
	return cells


## All the trees and bushes round `who` that the hand in use can do something to, in the
## order of Tools.sector: {"trunk": cell} for an axe at a tree, {"tree": column} for bare
## hands, {"bush": cell}; last the bush the body stands in (bushes are walked through).
func front_targets(who) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var f: Vector3i = who.feet()
	var t: Dictionary = who.tool()
	for o in Tools.sector(who.facing_step()):
		var col := Vector2i(f.x + o.x, f.z + o.y)
		if world.trees.has(col) and (Tools.can_chop(t) or Tools.can_gather(t)):
			var trunk := trunk_cell(who, col)
			if world.log_col(col.x, col.y) != 0 and absi(trunk.y - f.y) <= 2:
				if Tools.can_chop(t):
					out.append({"trunk": trunk})
				elif useful(who, {"tree": col}):
					out.append({"tree": col})
		for dy in [0, -1, 1]:
			var cell := Vector3i(col.x, f.y + dy, col.y)
			if world.bushes.has(cell) and useful(who, {"bush": cell}):
				out.append({"bush": cell})
	for dy in [0, -1, 1]:
		var cell := f + Vector3i(0, dy, 0)
		if world.bushes.has(cell) and useful(who, {"bush": cell}):
			out.append({"bush": cell})
	return out


## What the action button does in front of `who` with a tool or bare hands: {"trunk":
## cell}, {"tree": column}, {"bush": cell} (see front_targets), {"mow": cells} or {"dig":
## cells} (see front_work); {} for nothing. An axe chops the nearest tree; hands and a
## sword take what is worth most first, the nearest of it: food (berries, mushrooms),
## then seeds (acorns, ears, grass seeds), then the rest (branches, fibre, moss), and
## only then dig. A tree or a bush right before the face comes first of all, then the
## bush the body stands in, whatever grows or lies round them (_faced; the user's reports
## 2026-12-04: mushrooms by the trunk took the button, 2026-12-05: the same for bushes).
func front_choice(who) -> Dictionary:
	var t: Dictionary = who.tool()
	var targets := front_targets(who)
	var faced := _faced(who, targets)
	if not faced.is_empty():
		return faced
	if not t.tool in ["hand", "sword"]:
		return targets[0] if not targets.is_empty() else front_work(who, t)
	var best := {}
	var best_rank := float(DIG_RANK)
	for target in targets:
		var r := _rank(_gives(who, target))
		if r < best_rank:
			best = target
			best_rank = r
	var order := front_order(who)
	if Tools.mows(t):
		for c in order:
			if best_rank == FOOD_RANK:
				break
			if can_mow(c, t) and not too_far(who, c, t.reach):
				var r := _mow_rank(c)
				if r < best_rank:
					best = {"mow": mow_targets(who, [c], t)}
					best_rank = r
	if not best.is_empty():
		return best
	var cells := dig_targets(who, order, t, 1)
	return {"dig": cells} if not cells.is_empty() else {}


## Which of front_choice's keys it would give ("trunk", "tree", "bush", "mow", "dig",
## "" for nothing), without the cells: hands and a sword stop at the first grass that
## gives more than the best tree or bush, where front_choice looks over every cell
## ahead for the best (~2 ms on a PC, the action button's label 4 times a second).
func _choice_kind(who) -> String:
	var t: Dictionary = who.tool()
	if not t.tool in ["hand", "sword"]:
		var work := front_choice(who)
		return "" if work.is_empty() else str(work.keys()[0])
	var targets := front_targets(who)
	var faced := _faced(who, targets)
	if not faced.is_empty():
		return str(faced.keys()[0])
	var best := ""
	var best_rank := float(DIG_RANK)
	for target in targets:
		var r := _rank(_gives(who, target))
		if r < best_rank:
			best = str(target.keys()[0])
			best_rank = r
	var order := front_order(who)
	if Tools.mows(t) and best_rank != FOOD_RANK:
		for c in order:
			if can_mow(c, t) and not too_far(who, c, t.reach):
				if _mow_rank(c) < best_rank and not mow_targets(who, [c], t).is_empty():
					return "mow"
	if best != "":
		return best
	return "dig" if not dig_targets(who, order, t, 1).is_empty() else ""


## The one of `targets` (front_targets of `who`) that goes before the rank, {} for none:
## the tree or the bush on the column right before the face of `who` (the one the body
## stands against; the first such in front_targets, a tree before a bush), else the bush
## the body stands in.
func _faced(who, targets: Array[Dictionary]) -> Dictionary:
	var f: Vector3i = who.feet()
	var feet := Vector2i(f.x, f.z)
	var col: Vector2i = feet + who.facing_step()
	var inside := {}
	for target in targets:
		var at := _target_col(target)
		if at == col:
			return target
		if at == feet and inside.is_empty():
			inside = target
	return inside


## The column of tree or bush `target` (see front_targets).
static func _target_col(target: Dictionary) -> Vector2i:
	if target.has("tree"):
		return target.tree
	var cell: Vector3i = target.get("trunk", target.get("bush", Vector3i.ZERO))
	return Vector2i(cell.x, cell.z)


## The items gathering from tree or bush `target` (see front_targets) would give now.
func _gives(who, target: Dictionary) -> Array:
	if target.has("tree"):
		var s: Dictionary = Trees.SPECIES[world.trees[target.tree]]
		if tree_fruits_left(target.tree, s) > 0:
			return [s.fruit]
		if _tree_seeds_left(target.tree, s) > 0:
			return [s.seed]
		return [s.twig] if s.twig != "" else []
	if not target.has("bush"):
		return []
	var b: Dictionary = Bushes.TYPES[world.bushes[target.bush]]
	if ripe(target.bush, b):
		return [b.fruit]
	return [b.twig] if Tools.can_gather(who.tool()) and b.twig != "" else []


## The items cutting the grass on `cell` would likely give (see mow): what grows tall on
## it first, else the low grass and the material's own; a plant's only when it gives
## them at least every other time.
func _mow_gives(cell: Vector3i) -> Array:
	return _mow_gives_of(cell, in_season(Grass.plants_on(world, cell.x, cell.y, cell.z), cell))


## How much cutting the grass on `cell` is worth (see _rank), the least first: what the
## plants on it give, half a step better when it has plants on it (flowers, herbs, a
## mushroom) than when it is bare grass whose fibre is all there is, so that plants are
## cut first. Kept RANK_KEPT_MS while the cell, the one over it, its turf and the season
## stay the same: the action button's choice (front_choice) looks over some 70 cells
## ahead several times a second, mostly the same ones step after step, and working a
## cell's plants out anew (~40 µs on a PC, a phone's browser ten times that) took 3.6 ms
## of a PC (~30 ms in the phone's browser, the log of 2026-12-04). What a neighbour
## changed (a tree felled over a wood's moss, snow fallen) shows after RANK_KEPT_MS; the
## cut itself (mow) looks anew.
func _mow_rank(cell: Vector3i) -> float:
	var now := Time.get_ticks_msec()
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	var up: int = world.get_cell(cell.x, cell.y + 1, cell.z)
	var turf: Variant = world.turf_at(cell)
	var season: int = clock.season
	var kept: Array = _mow_ranks.get(cell, [])
	if not kept.is_empty() and now - int(kept[0]) < RANK_KEPT_MS and kept[1] == m and kept[2] == up \
			and kept[3] == season and typeof(kept[4]) == typeof(turf) and kept[4] == turf:
		return kept[5]
	var rank := _mow_rank_now(cell)
	if _mow_ranks.size() >= RANKS_KEPT:
		_mow_ranks.clear()
	_mow_ranks[cell] = [now, m, up, season, turf, rank]
	return rank


const RANK_KEPT_MS := 2000
const RANKS_KEPT := 1024
## The ranks _mow_rank keeps: cell → [msec, material, material over it, season, turf, rank].
var _mow_ranks := {}


## _mow_rank of `cell` worked out now.
func _mow_rank_now(cell: Vector3i) -> float:
	var snow := snow_gathered(cell)
	if snow != "":
		return float(_rank([snow]))
	var plants := in_season(Grass.plants_on(world, cell.x, cell.y, cell.z), cell)
	var wild := false
	for id: String in plants:
		if id != Plants.TUFT:
			wild = true
			break
	return float(_rank(_mow_gives_of(cell, plants, ""))) - (0.5 if wild else 0.0)


## _mow_gives of `cell` with its plants of the season `plants` already known, and the
## snow gathered there when it is (`snow`, null to look).
func _mow_gives_of(cell: Vector3i, plants: Array, snow: Variant = null) -> Array:
	if snow == null:
		snow = snow_gathered(cell)
	if snow != "":
		return [snow]
	var tall := plants.filter(func(id: String) -> bool: return id != Plants.TUFT)
	var out := []
	for id in (tall if not tall.is_empty() else plants):
		var p: Dictionary = Plants.BY_ID.get(id, {})
		if p.get("chance", 1.0) >= 0.5:
			out.append_array(p.get("gives", {}).keys())
	if tall.is_empty():
		var m: int = world.get_cell(cell.x, cell.y, cell.z)
		out.append_array(Mat.RECORDS[m].mow_gives.keys())
	return out


## How much what gathering gives is worth, the least first: FOOD_RANK for anything to
## eat, SEED_RANK for something to plant or sow, OTHER_RANK for the rest; DIG_RANK for
## nothing.
static func _rank(ids: Array) -> int:
	if not is_same(_ranks_of, Items.BY_ID):
		_ranks_of = Items.BY_ID
		_ranks.clear()
	var r := DIG_RANK
	for id: String in ids:
		var one: int = _ranks.get(id, -1)
		if one < 0:
			one = _rank_of(id)
			_ranks[id] = one
		r = mini(r, one)
	return r


## _rank of one item `id`, worked out (once for each item, kept in _ranks).
static func _rank_of(id: String) -> int:
	if Items.food(id) > 0.0:
		return FOOD_RANK
	if Tools.use_of(Items.get_item(id).get("id", id)) in ["plant", "sow"] or _tree_seed(id):
		return SEED_RANK
	return OTHER_RANK if Items.has(id) else DIG_RANK


## The rank of each item looked at (_rank_of), for the items of `_ranks_of` (Items.BY_ID:
## the content loaded anew, they are worked out again). The action button's choice
## looks over some 70 cells ahead, several items each, several times a second: ranked
## anew each time it took ~1.3 ms of a PC's ~3.6 (a phone's browser ~30 ms).
static var _ranks := {}
static var _ranks_of := {}


## Whether item `id` is the seed of a tree (an acorn, a cone).
static func _tree_seed(id: String) -> bool:
	var item: String = Items.get_item(id).get("id", id)
	for s: Dictionary in Trees.SPECIES:
		if Items.get_item(s.seed).get("id", s.seed) == item:
			return true
	return false


# --- Gathering ----------------------------------------------------------------------------


## A new season: in spring the bushes and trees have their berries, branches and
## seeds again, and grass cut short grows tall. The world counts the spring (WorldData.
## spring, from the clock's springs) and each chunk held is cleared a few a step after
## (step_spring); a chunk away is cleared when it comes back (WorldData.unpack_chunk, put_light),
## so nothing map-sized runs in one frame and no saved chunk keeps last year (audit
## DATA-101, SIM-104).
func on_season(season: int) -> void:
	if season != SPRING:
		return
	world.spring = clock.springs if clock is Object else world.spring + 1
	_spring_keys = world.chunks.keys()


## Clears up to SPRING_CHUNKS chunks held that are behind the spring (WorldData.
## spring_reset), telling the players of each that changed.
func step_spring() -> void:
	var n := SPRING_CHUNKS
	while n > 0 and not _spring_keys.is_empty():
		var key: Vector2i = _spring_keys.pop_back()
		n -= 1
		var c = world.chunks.get(key)
		if c == null or not world.spring_reset(key):
			continue
		if c.edited:
			world.unsaved[key] = true
		looks_changed.emit(key)
