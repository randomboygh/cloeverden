extends RefCounted
## What the server will most likely answer to a work of the hands asked over a socket (HandsAhead): the same rules
## (WorldActions, on the client's copies of the world), asked without changing anything. Each answer is shaped as a
## rule's own (ActionsBase._work): {"work", "time", "at", "stuff"} with "placed" or "shake"; {} where the outcome is not
## known here (a shot, a cast, a drink, a beast tended, a blueprint's next cell) or the server would refuse: then nothing
## is shown before its answer. `game` is the Main node.

const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Decay := preload("res://src/shared/game/placed/decay.gd")

const CELL := WorldData.CELL
const MIDDLE := Vector3(0.5, 0.5, 0.5)
const TOP := Vector3(0.5, 1.0, 0.5)
## What bits fly off at each farming work (WorldActions.farm_kind).
const FARM_STUFF := {"till": Mat.DIRT, "weed": Mat.DIRT, "water": Mat.WATER, "reap": Mat.GRASS}

var game


func _init(g) -> void:
	game = g


## The action button (WorldActions.act_in_front), with blocks set no higher than level `top`.
func front(top: int) -> Dictionary:
	var who = game.character
	var kind: String = game.actions.front_kind(who)
	if game.controls.duel_blow() and kind != "hit":
		return _swing(who, "")
	match kind:
		"place":
			return _place_front(who, top)
		"till", "weed", "water", "reap":
			return _farm(who, kind, game.actions.front_farm(who)[1])
		"hit":
			# A leister's thrust is told by its fish.
			return {} if game.actions.leisters(who) else _swing(who, "hunt")
		"chop", "gather", "mow", "dig":
			return _work_of(who, game.actions.front_choice(who))
		"":
			if game.actions.dived(who) or game.actions.frozen_ahead(who):
				return {}
			return _swing(who, "")
	return {}


## A tap on `cell`, on its face `normal` (WorldActions.dig_at).
func at(cell: Vector3i, normal: Vector3i) -> Dictionary:
	var who = game.character
	var rules = game.actions
	var t: Dictionary = who.tool()
	if Tools.shoots(Tools.weapon(who.held())) or Tools.can_fish(t) or Tools.casts_net(t) or Tools.cuts_ice(t) or rules.nets(who) or rules.leisters(who) \
			or rules.pan_tapped(who, cell, normal) != null or rules.water_tapped(who, cell, normal).is_finite() \
			or rules.ice_tapped(who, cell, normal) or _beast_on(cell):
		return {}
	var dummy: Dictionary = game.placed.training_at(cell)
	if not dummy.is_empty() and not Placed.is_target(dummy):
		return _swing(who, "")
	var m: int = game.world.get_cell(cell.x, cell.y, cell.z)
	var farm: String = rules.farm_kind(t, cell)
	if farm != "":
		return {} if rules.too_far(who, cell, t.reach) else _farm(who, farm, cell)
	if Mat.is_bed(m) or rules.wild_crop(cell) or Tools.can_till(t) or Tools.can_water(t):
		return {}
	var work: Dictionary = rules.tap_choice(who, cell)
	if not work.is_empty():
		return _work_of(who, work)
	if cell.y == 0 or m in [Mat.AIR, Mat.WATER]:
		return {}
	var tree: Variant = rules.tree_of(cell)
	if tree != null:
		var trunk: Vector3i = rules.trunk_cell(who, tree)
		if Tools.can_chop(t):
			return {} if rules.too_far(who, trunk, t.reach) else _work_of(who, {"trunk": trunk})
		return {}
	if rules.too_far(who, cell, t.reach):
		return {}
	if Tools.mows(t) and rules.can_mow(cell, t):
		return _work_of(who, {"mow": [cell]})
	if not rules.works(t, cell):
		return {}
	return _work_of(who, {"dig": rules.dig_targets(who, Tools.area_cells(cell, normal), t)})


## Cracked cell `cell` mended (Decay.mend).
func mend(cell: Vector3i) -> Dictionary:
	var who = game.character
	if not game.world.is_cracked(cell.x, cell.y, cell.z) or game.actions.too_far(who, cell, Tools.PLACE_REACH) or not _may(cell, "build"):
		return {}
	return _made(float(who.tool().get("swing", Decay.MEND_SWING)), "", (Vector3(cell) + MIDDLE) * CELL,
		game.world.get_cell(cell.x, cell.y, cell.z))


## The block in hand put at `cell` (WorldActions.place_at), no higher than level `top`.
func place(cell: Vector3i, top: int) -> Dictionary:
	var who = game.character
	var item: String = who.held()
	var block := Mat.index(Items.get_item(item).get("place", ""))
	if block < 0 or not game.actions.can_place(who, cell, top) or not _may(cell, "build") or not _able(who, "place", "build") \
			or not game.rules.free_build and who.inventory.count(item, Inventory.PLAIN) == 0:
		return {}
	var out := _made(WorldActions.PLACE_SWING * _pace(who, "build"), "reach", (Vector3(cell) + MIDDLE) * CELL, block)
	out.placed = 1
	return out


## A tap on a bush, a tree, a web or a thing on the ground (`target`, Gathering.target_at).
func gather(target: Dictionary) -> Dictionary:
	var who = game.character
	var t: Dictionary = who.tool()
	if target.has("tree") or target.has("bush"):
		var on: Vector3i = game.actions.trunk_cell(who, target.tree) if target.has("tree") else target.bush
		if not game.actions.useful(who, target) or not _may(on, "harvest"):
			return {}
		var out := _made(t.swing, "", target.at, Mat.LEAVES)
		if target.has("tree"):
			out.shake = target.tree
		return out
	return _made(t.swing, "", target.at, -1)


## `work` (WorldActions.front_choice, tap_choice): the tree chopped, what grows gathered or mown, the ground dug.
func _work_of(who, work: Dictionary) -> Dictionary:
	var rules = game.actions
	var t: Dictionary = who.tool()
	if work.has("trunk"):
		var cell: Vector3i = work.trunk
		if rules.too_hard(cell, t.power) or not _may(cell, "harvest") or not _able(who, "chop", "chop"):
			return {}
		return _made(t.swing * _pace(who, "chop"), "", (Vector3(cell) + MIDDLE) * CELL, Mat.LOG)
	if work.has("tree"):
		var cell: Vector3i = rules.trunk_cell(who, work.tree)
		if not _may(cell, "harvest"):
			return {}
		var out := _made(t.swing * _pace(who, "gather"), "reach", (Vector3(cell) + MIDDLE) * CELL, Mat.LEAVES)
		out.shake = true
		return out
	if work.has("bush"):
		if not _may(work.bush, "harvest"):
			return {}
		return _made(t.swing * _pace(who, rules._gather_role(t)), "", (Vector3(work.bush) + Vector3(0.5, 0.4, 0.5)) * CELL, Mat.LEAVES)
	if work.has("mow") and not work.mow.is_empty():
		var cell: Vector3i = work.mow[0]
		if not _may(cell, "harvest") or not _able(who, "gather", "gather"):
			return {}
		var stuff := Mat.GRASS if game.world.get_cell(cell.x, cell.y, cell.z) != Mat.STONE else Mat.LEAVES
		if rules.snow_gathered(cell, t) != "":
			stuff = Mat.of_role("snow", stuff)
		return _made(t.swing * _pace(who, "gather"), "", (Vector3(cell) + TOP) * CELL, stuff)
	if work.has("dig") and not work.dig.is_empty():
		var cell: Vector3i = work.dig[0]
		if not _may(cell, "build") or not _able(who, "dig", "dig"):
			return {}
		return _made(rules.cell_swing(t, cell) * _pace(who, "dig"), "", (Vector3(cell) + MIDDLE) * CELL,
			game.world.get_cell(cell.x, cell.y, cell.z))
	return {}


func _place_front(who, top: int) -> Dictionary:
	for cell: Vector3i in game.actions.front_place_cells(who):
		if game.actions.can_place(who, cell, top):
			return place(cell, top)
	return {}


## Farming work `kind` at `cell`.
func _farm(who, kind: String, cell: Vector3i) -> Dictionary:
	if not _may(cell, "harvest" if kind in ["reap", "weed"] else "build") or not _able(who, "dig" if kind == "till" else "gather", "farm"):
		return {}
	var t: Dictionary = who.tool()
	var seconds: float = t.water_swing if kind == "water" else t.swing
	return _made(seconds * _pace(who, "farm"), "", (Vector3(cell) + TOP) * CELL, FARM_STUFF[kind])


## A blow whose end only the server knows, or a swing at the air: the arm goes, and what it meets comes with the answer.
func _swing(who, role: String) -> Dictionary:
	if not _able(who, "swing", role):
		return {}
	return _made(who.tool().swing * _pace(who, role), "", Vector3.INF, -1)


func _made(seconds: float, kind: String, to: Vector3, stuff: int) -> Dictionary:
	return WorldActions._work(seconds / maxf(1.0, game.character.haste), kind, to, stuff)


static func _pace(who, role: String) -> float:
	return who.skills.pace(role) if role != "" else 1.0


static func _able(who, action: String, role: String) -> bool:
	return who.vitals.can(action, who.skills.effort(role) if role != "" else 1.0)


func _may(cell: Vector3i, action: String) -> bool:
	return game.land.lets(cell, action)


## Whether an animal stands on `cell` (WorldActions._tap_animal): what a tap does to it, the server says.
func _beast_on(cell: Vector3i) -> bool:
	var aim := (Vector3(cell) + TOP) * CELL
	for a in game.wildlife.animals:
		if not a.gone and a.state != "den" and absf(a.pos.y - aim.y) <= 1.5 * CELL \
				and Vector2(a.pos.x - aim.x, a.pos.z - aim.z).length() <= a.radius + 0.5 * CELL:
			return true
	return false
