extends RefCounted
## The words of the hint by the mouse pointer (the user's picks 2026-12-17): what each mouse button would do with
## its hand at the point under the pointer, as a click there does (Controls.tap: the left button the left hand, the
## right one the right hand), and what the action key does in front (Controls.action_name, the touch screen's action
## button) when that differs; a word that cannot be done names why, drawn red (Hud.show_action_tip). Controls asks
## for them (update_tip) once the pointer stays a second in one frame of the cursor, or at once while the hint key is
## held. `game` is the Main node.

const Mat := preload("res://src/shared/content/materials.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const FarTap := preload("res://src/client/input/pilot/far_tap.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

var game
## The reach is not asked (cell_word_anywhere).
var _anywhere := false


func _init(g) -> void:
	game = g


## The hint for screen point `pos`: {"title": the name of the thing there ("" for ground), "rows": [[the key
## ("lmb", "rmb" or "act"), its word (translated, with a capital), whether it can be done]]}; {} for nothing to say.
func at(pos: Vector2) -> Dictionary:
	var c = game.controls
	if game.world == null or game.character == null or game.gathering == null:
		return {}
	if game.others != null and game.others.anyone():
		var ray: Array = c.ray(pos)
		if not game.others.person_at(ray[0] * WorldData.CELL, ray[1]).is_empty():
			return {}
	var title := ""
	var rows := []
	for h in 2:
		var w := hand_word(h, pos)
		if w[0] == "":
			continue
		if title == "":
			title = w[2]
		if h == 1 and w[0] == FarTap.WALK and not rows.is_empty() and rows[0][1] == Lang.capital(w[0]):
			# Either button walks there: said once.
			continue
		rows.append(["lmb" if h == 0 else "rmb", Lang.capital(w[0]), w[1]])
	var front := Lang.capital(c.action_name())
	if front != "" and not rows.any(func(r: Array) -> bool: return r[1] == front):
		rows.append(["act", front, true])
	if rows.is_empty():
		return {}
	return {"title": title, "rows": rows}


## What a click of hand `hand` at screen point `pos` would do, in the order Controls.tap goes: [the word (a key or
## a text), whether it can be done, the name of the thing clicked ("" for a cell)]. The hand is made the hand in use
## while it is looked at (everything asked reads that hand), and put back.
func hand_word(hand: int, pos: Vector2) -> Array:
	var c = game.controls
	var was: int = c.active
	c.active = hand
	var out := _word(pos)
	c.active = was
	return out


func _word(pos: Vector2) -> Array:
	var c = game.controls
	var tended: Variant = c.tended_at(pos)
	if tended != null:
		return [c.TENDED[c.by_hand(tended)], true, AiRules.SPECIES[tended.kind].title]
	if c.shot_at(pos) != null:
		return ["[shoot]", true, ""]
	var target: Dictionary = game.gathering.target_at(pos)
	if c.marks_land(pos, target):
		return ["[mark_the_land]", true, ""]
	if c.training_aim(target) != null:
		var act: Array = game.gathering.act_of(target)
		return [act[1], true, act[0]]
	var use: String = c.use_of()
	var idle: bool = game.gathering.idle(target)
	if not idle and (target.has("bush") and c.tool_record().tool in ["hand", "sword"]
			or use in ["tool", "hand"] or not target.has("bush")):
		var act: Array = game.gathering.act_of(target)
		return [act[1], act[2], act[0]]
	if idle and not c.aim.shoots() and c.fish_aim.cell_at(pos) == null:
		var far: Dictionary = c.far_tap.plan(pos)
		if not far.is_empty():
			return far.word
	match c.pond_at(pos):
		"pour":
			return ["[pour_water]", true, ""]
		"release":
			return ["[release]", true, ""]
	var hit: Dictionary = c.pick_work(pos)
	if not target.is_empty() and idle and not c.aim.shoots() and c.fish_aim.cell_at(pos) == null and not hit.has("water"):
		# What only stands there: its name alone.
		return ["", true, game.gathering.act_of(target)[0]]
	var said: String = c.use_word()
	if said != "" and not hit.has("water"):
		return [said, true, ""]
	if hit.is_empty():
		return ["", true, ""]
	var w := tap_word(hit.cell, hit.normal)
	return [w[0], w[1], ""]


## What hand `hand` would do at `cell`, tapped on its face `normal`, with a tool or the bare hand: [its word, whether it
## can be done].
func cell_word(hand: int, cell: Vector3i, normal := Vector3i.UP) -> Array:
	var c = game.controls
	var was: int = c.active
	c.active = hand
	var out := _cell_word(cell, normal)
	c.active = was
	return out


## As cell_word, wherever `cell` is (a tap beyond the reach walks there, TapWalk).
func cell_word_anywhere(hand: int, cell: Vector3i, normal := Vector3i.UP) -> Array:
	_anywhere = true
	var out := cell_word(hand, cell, normal)
	_anywhere = false
	return out


## What a tap of the hand in use on `cell` (its face `normal`) does, with the tool of the bag that would go into the hand by
## itself for it (AutoTool.finds); `anywhere`, once the body has walked up to it (FarTap): [its word, whether it can be done].
func tap_word(cell: Vector3i, normal: Vector3i, anywhere := false) -> Array:
	var c = game.controls
	if c.sketches(cell, normal):
		return ["[sketch_draw]", true]
	var asked: Callable = cell_word_anywhere if anywhere else cell_word
	var found: Array = c.auto_tool.finds(cell, normal, anywhere)
	if found.is_empty():
		return asked.call(c.active, cell, normal)
	return c.auto_tool.with_tool(found[0], found[1], asked.bind(found[0], cell, normal))


## What the hand in use would do at the water at world point `water` once it reaches there (WaterAim): its word.
func water_word(water: Vector3) -> String:
	var actions = game.actions
	var who = game.character
	if actions.pans(who):
		return "[wash_sand]"
	return "[have_a_drink]" if actions.vessel_to_fill(who, actions.fresh_water(water)).is_empty() else "[fill_with_water]"


## The words of the work on a field (ActionsFarm.farm_kind), as the action button's.
const FARM := {"till": "[till]", "water": "[water_plants]", "weed": "[weed]", "reap": "[reap]"}


## The work of the hand in use at `cell` (its face `normal`; WorldActions.dig_at, in its order): shot, line cast, ice cut,
## a fish struck, sand washed in a gold pan, a drink or a vessel filled from the water there, a bed tilled, watered, weeded or
## reaped, a tree chopped or its branches broken off, grass cut, digging; [its word, whether it can be done], with why not
## when not.
func _cell_word(cell: Vector3i, normal: Vector3i) -> Array:
	var c = game.controls
	var actions = game.actions
	var who = game.character
	var t: Dictionary = c.tool_record()
	var m: int = game.world.get_cell(cell.x, cell.y, cell.z)
	if Tools.shoots(Tools.weapon(c.held())):
		return ["[shoot]", true]
	if Tools.can_fish(t):
		return ["[reel_in]" if game.character.line_cast() else "[cast]", true]
	if Tools.casts_net(t):
		return ["[cast]", true]
	if Tools.cuts_ice(t):
		return ["[cut_ice]", true]
	if Tools.spears_fish(t):
		return ["[hit]", true]
	if actions.pan_tapped(who, cell, normal) != null:
		return ["[wash_sand]", true]
	var water: Vector3 = actions.water_tapped(who, cell, normal)
	if water.is_finite():
		return [water_word(water), true]
	if actions.ice_tapped(who, cell, normal):
		return ["[the_water_is_frozen]", false]
	if cell.y <= 0 or m == Mat.AIR:
		return ["", true]
	var farm: String = actions.farm_kind(t, cell)
	if farm != "":
		return ["[too_far_n3]", false] if not _anywhere and actions.too_far(who, cell, t.reach) else [FARM[farm], true]
	var tree: Variant = actions.tree_of(cell)
	var near: Vector3i = actions.worked_cell(who, cell, t)
	if not _anywhere and actions.too_far(who, near, t.reach):
		return ["[too_far_n3]", false]
	if tree != null and t.tool == "axe":
		return ["[too_hard_n2]", false] if actions.too_hard(near, int(t.power)) else ["[chop_n2]", true]
	if tree != null and t.tool == "hand":
		return ["[break_off_branches]", true]
	if m == Mat.LOG and tree != null:
		return ["[needs_an_axe_n2]", false]
	if Tools.mows(t) and actions.can_mow(cell, t):
		var picked: String = actions.picking(cell)
		if t.tool == "hand" and picked != "":
			return [Lang.f("[gather_n2]", [Lang.t(picked).to_lower()]), true]
		return ["[mow_n2]" if t.tool == "scythe" else ("[cut_grass]" if t.tool == "sword" else "[pull_grass]"), true]
	if actions.works(t, cell):
		if actions.deposit_at(cell) != "":
			return ["[mine_n2]", true]
		var slow: bool = t.tool == "hand" and Mat.RECORDS[m].dig == "shovel"
		return [slow_dig_word() if slow else Lang.f("[dig_n2]", [""]), true]
	return [_why_not(t, actions.dug_record(cell)), false]


## The word of bare hands digging soft ground, slowly (AutoTool takes a shovel for them).
static func slow_dig_word() -> String:
	return Lang.f("[dig_n2]", ["[slowly_by_hand]"])


## Why tool `t` does not take what `rec` is the record of (WorldActions.dug_record), in a few words (Tools.lacking names
## it and the tool: too long for the hotbar's line, the user's ask 2026-12-17).
static func _why_not(t: Dictionary, rec: Dictionary) -> String:
	match rec.dig:
		"pickaxe":
			return "[too_hard_n2]" if t.tool == "pickaxe" else "[needs_a_pickaxe_n2]"
		"axe":
			return "[needs_an_axe_n2]"
		"shovel":
			return "[needs_a_better_shovel_n2]" if t.tool == "shovel" else "[needs_a_shovel_n2]"
	return "[cant_dig_n2]"

