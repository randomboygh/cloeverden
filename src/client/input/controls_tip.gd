extends "res://src/client/input/controls_strokes.gd"
## The controls' part (Controls) that tells beforehand: the action button's word, the preview of what a tap would do, the
## line by the cursor.

## How often the hint under the mouse pointer is updated, in seconds.
const TIP_INTERVAL := 0.1

var tip_clock := 0.0
var mouse_pos := Vector2(-1, -1)
## The hint by the pointer of what the mouse's buttons and the action key do (PointerWords): shown after the pointer
## stays WORDS_WAIT_MS in one frame of the cursor (with the same hands), when `action_hints` (the setting
## «Подсказки действий»); the hint key shows it at once either way.
var action_hints := true

const WORDS_WAIT_MS := 1000

var _words_key := []
var _words_since := 0
var _touch_tip_clock := 0.0


## What the action button does with the hand in use, for its label: what it would do in
## front of the player now (WorldActions.front_kind: drink at the water, gather berries
## with a torch in hand, dig once all round is gathered), else what the hand's tool is for.
func action_name() -> String:
	if game.carry != null and game.carry.busy():
		return game.carry.word()
	if game.zip != null and game.zip.riding():
		return "[let_go_of_the_rope]"
	if game.horseback != null and game.horseback.busy():
		return "[eat]" if game.horseback.eats() else ("[get_off]" if game.character.steed_cart else "[dismount]")
	if work_lock.on:
		return "[stop]"
	if game.build.on:
		if game.build.auto:
			return "[stop]"
		# Blocks the eraser marked are taken down first (Plans.build): «Разобрать».
		if game.plans.taking_down(game.actions, game.character):
			return "[take_down]"
		return "[level]" if game.build.stroke_kind() == "flatten" else "[build]"
	if game.farm.on:
		return game.farm.button_name()
	if game.crew != null and game.crew.offered():
		return game.crew.word(game.crew.shown()[1]) if not game.crew.shown().is_empty() else "[stop]"
	match pond_kind():
		"pour":
			return "[pour_water]"
		"release":
			return "[release]"
	var said := use_word()
	if said != "":
		return said
	var item := Items.get_item(held()) if held() != "" else {}
	var tool: String = item.get("tool", "none")
	# In a duel a hand that strikes only strikes (WorldActions.duels_with).
	if duel_blow():
		return "[hit]"
	var kind := ""
	if game.actions != null and game.character != null:
		kind = game.actions.front_kind(game.character)
	match kind:
		"drink":
			return "[have_a_drink]"
		"fill":
			return "[fill_with_water]"
		"catch":
			return "[catch_fireflies]"
		"pan":
			return "[wash_sand]"
		"hit":
			return "[hit]"
		"take":
			return "[pick_up]"
		"chop":
			return "[chop]"
		"gather":
			return "[gather]"
		"mow":
			# Bare hands and what works as them pull the grass up; a blade cuts it.
			return "[mow]" if Tools.mows(Tools.of(held())) and tool != "none" else "[gather]"
		"dig":
			return "[dig]"
		"till":
			return "[till]"
		"water":
			return "[water_plants]"
		"reap":
			return "[reap]"
		"weed":
			return "[weed]"
		"feed", "shear", "milk", "saddle", "bags", "cart":
			return TENDED[kind]
		"mount":
			return "[get_on_the_cart]" if _carted() else "[get_on]"
		"cub":
			return "[pick_up_the_young]"
		"stroke":
			return "[stroke]"
		"stay":
			return "[stay]"
		"follow":
			return "[call]"
		"release":
			return "[release]"
		"launch":
			return "[launch]"
		"board":
			return "[sit]"
		"ashore":
			return "[ashore]"
	match tool:
		"axe":
			return "[chop]"
		"sword":
			return "[hit]"
		"scythe":
			return "[mow]"
		"pickaxe", "shovel":
			return "[dig]"
		"hoe":
			return "[till]"
		"can":
			return "[water_plants]"
		"sickle":
			return "[reap]"
		"ice":
			return "[cut_ice]"
		"rod":
			if game.character.bite:
				return "[hook]"
			return "[reel_in]" if game.character.line_cast() else "[cast]"
		"cast_net":
			return "[cast]"
		"spear":
			return "[throw]"
		"snowball":
			return "[throw_snowball]"
		"bow", "sling":
			return "[shoot]"
	if kind == "" and not sketch_ahead().is_empty():
		return "[sketch_draw]"
	# Bare hands, and what works as them (a knife, a needle, a torch, a stick).
	return "[gather]"


## The word of what the hand in use does wherever it is used (see use_of: built, planted, set down, eaten,
## played...), "" for a tool or the bare hand, whose work is what is tapped or in front.
func use_word() -> String:
	match use_of():
		"place":
			return "[build]"
		"plant", "sow":
			return "[plant]"
		"prop":
			return "[place]"
		"set":
			return "[hang_it]" if Placed.rest_of(held()) == Placed.ON_TRUNK else "[place]"
		"eat":
			return "[drink]" if Items.food(held()) <= 0.0 else "[eat]"
		"heal":
			return "[bandage_up]"
		"sharpen":
			return "[sharpen]"
		"play":
			if game.instruments != null and game.instruments.mine_playing():
				return "[finish_playing]"
			return "[join_in]" if game.instruments != null and game.instruments.lead_near() != 0 else "[play_music]"
		"kite":
			return "[reel_in_kite]" if game.character.kite_up else "[fly_kite]"
		"sky_lantern":
			return "[let_the_lantern_go]"
		"bird_call":
			return "[blow_the_bird_call]"
	return ""

## Whether the action button only strikes now: the player duels and the hand in use has something to strike with (the
## server's rule: WorldActions.duel_blow).
func duel_blow() -> bool:
	return game.get("duel") != null and game.duel.dueling() and game.character != null \
			and not Tools.shoots(Tools.weapon(held())) and Tools.strikes(held(), game.character.tool())


## Whether the animal the action button would do something to is put to a cart.
func _carted() -> bool:
	var a = game.actions.tended(game.character)
	return a != null and game.actions.worn(a) >= Tack.CARTED


## The words of what a hand does to an animal (by_hand).
const TENDED := {"feed": "[feed]", "shear": "[shear]", "milk": "[to_milk]", "saddle": "[to_saddle]", "bags": "[hang_the_bags]", "cart": "[put_to_the_cart]"}


## The cells the action button would work on now, for the cursor frame.
func _front_preview() -> Array[Vector3i]:
	var actions = game.actions
	var who = game.character
	match use_of():
		"place":
			var ghost: Array[Vector3i] = game.plans.near(who)
			if not ghost.is_empty():
				return [ghost[0]]
			for cell: Vector3i in actions.front_place_cells(who):
				if _can_place(cell):
					return [cell]
			return []
		"plant", "sow":
			var spot: Variant = actions.plant_spot(who, held())
			var cells: Array[Vector3i] = []
			if spot != null:
				cells.append(spot)
			return cells
		"prop", "eat", "heal", "sharpen", "play", "set":
			return []
	if front_body() != "":
		# A beast's body before the feet is taken up (WorldActions.take_body), no cell worked.
		return []
	var work: Dictionary = actions.front_choice(who)
	if work.has("trunk"):
		return [work.trunk]
	if work.has("bush"):
		return [work.bush]
	if work.has("tree"):
		return [actions.trunk_cell(who, work.tree)]
	var out: Array[Vector3i] = []
	out.assign(work.get("mow", work.get("dig", [])))
	return out


## Frames what a tap at `screen_pos` would work on: the cells to dig, cut or fill, red
## when nothing can be done there.
func _show_preview(screen_pos: Vector2, dig: bool) -> void:
	if stroke.has("prop") or stroke.has("ghost_thing"):
		# A thing dragged frames where it goes itself (BuildMode.drag).
		return
	if stroke.has("plan"):
		mode().show_stroke(stroke)
		return
	if stroke.has("paint"):
		# The land marked is seen by its own lines (LandView).
		game.cursor.show_cells([], true)
		return
	if stroke.is_empty() and not mode().on and not aim.shoots() and fish_aim.cell_at(screen_pos) == null:
		var far := far_tap.plan(screen_pos)
		if not far.is_empty():
			# What a tap there walks to.
			game.cursor.show_cells([far.cell], far.word[1], far.top)
			return
	if ink_held() > 0 and stroke.is_empty() and not mode().on:
		var wall := pick(screen_pos)
		if not wall.is_empty() and sketches(wall.cell, wall.normal):
			game.cursor.show_cells([wall.cell], true)
			return
	var hit := pick_work(screen_pos) if dig and not mode().on else pick(screen_pos)
	if hit.is_empty():
		game.cursor.show_cells([], true)
		return
	if mode().on:
		# Where a stroke would begin.
		var at: Dictionary = mode().start_hit(screen_pos, hit) if mode() == game.build else hit
		game.cursor.show_boxes([mode().start_cell(at if not at.is_empty() else hit)], [])
		return
	var actions = game.actions
	var who = game.character
	var cell: Vector3i = hit.cell
	if use_of() == "set":
		var aimed: Variant = set_aim(screen_pos)
		if aimed != null:
			var spot: Variant = game.placed.put_spot(who, held(), aimed, game.chunks.top_level(), game.props.view_turn())[0]
			var there: Array[Vector3i] = [spot if spot != null else aimed]
			game.cursor.show_cells(there, spot != null and Placed.in_reach(who, aimed))
		return
	if hit.has("water"):
		game.cursor.show_cells([hit.seen], true, true)
		return
	if dig:
		var t := tool_record()
		var m: int = game.world.get_cell(cell.x, cell.y, cell.z)
		var near: bool = not actions.too_far(who, cell, t.reach)
		var tree: Variant = actions.tree_of(cell)
		if tree != null and (t.tool in ["axe", "hand"] or m == Mat.LOG):
			var trunk: Vector3i = actions.trunk_cell(who, tree)
			if Tools.can_chop(t) or Tools.can_gather(t):
				near = not actions.too_far(who, trunk, t.reach)
			var ok: bool = near and (t.tool == "axe" and not actions.too_hard(trunk, int(t.power))
				or t.tool == "hand" and actions.useful(who, {"tree": tree}))
			game.cursor.show_cells([trunk if t.tool == "axe" else cell], ok)
			return
		if Tools.mows(t) and actions.can_mow(cell, t):
			# Typed: `actions` is untyped, so a bare [cell] reaches it as an untyped Array.
			var order: Array[Vector3i] = [cell]
			var mown: Array[Vector3i] = actions.mow_targets(who, order, t)
			game.cursor.show_cells(mown if not mown.is_empty() else [cell], not mown.is_empty())
			return
		var cells: Array[Vector3i] = actions.dig_targets(who, Tools.area_cells(cell, hit.normal), t)
		var ok: bool = m != Mat.AIR and actions.works(t, cell) and near and cell.y > 0
		if hit.has("seen"):
			game.cursor.show_cells([hit.seen], ok, true)
		else:
			game.cursor.show_cells(cells if ok else [cell], ok)
		return
	var normal: Vector3i = hit.normal
	if not stroke.is_empty() and stroke.normal != null:
		normal = stroke.normal
		var on: Variant = _on_plane(screen_pos, stroke.last, normal)
		if on == null:
			return
		cell = on
	else:
		cell += normal
	var cells: Array[Vector3i] = []
	for c in Tools.brush_shape(cell, normal, brush_record()):
		if _can_place(c):
			cells.append(c)
	game.cursor.show_cells(cells if not cells.is_empty() else [cell], not cells.is_empty())


## With a mouse, frames what the hand in use would work on and, with the playtest switch
## «debug_tips», names the cell under the pointer and what the buttons do with it. On a touch screen the debug hint of a tap
## (see tap) goes away after a while.
func update_tip(delta: float) -> void:
	tip_clock += delta
	if touch:
		if _touch_tip_clock > 0.0:
			_touch_tip_clock -= delta
			if _touch_tip_clock <= 0.0 or not game.settings.debug_tips:
				_touch_tip_clock = 0.0
				game.hud.show_tip(Vector2.ZERO, "")
		return
	if tip_clock < TIP_INTERVAL or mouse_pos.x < 0.0:
		return
	tip_clock = 0.0
	_show_preview(mouse_pos, stroke.dig if not stroke.is_empty() else use_of() != "place")
	# The cell hint over the ground only with the playtest switch; else the words of the mouse's buttons and the
	# action key once the pointer has stayed a second in one frame, or at once while the hint key (Alt) is held
	# (the user's picks 2026-12-17; «Подсказки действий» off: only with the key).
	game.hud.show_tip(mouse_pos, _tip_text(mouse_pos) if game.settings.debug_tips else "")
	var frame: Array = game.cursor.framed()
	var key := [frame, hands.duplicate(), active, mode().on]
	var now := Time.get_ticks_msec()
	if key != _words_key:
		_words_key = key
		_words_since = now
	var due := Keys.held("action_hint") or action_hints and now - _words_since >= WORDS_WAIT_MS
	var shown: bool = due and not frame.is_empty() and stroke.is_empty() and not mode().on \
		and not game.settings.debug_tips and not game.hud.covers(mouse_pos)
	game.hud.show_action_tip(words.at(mouse_pos) if shown else {})


## The hint for screen point `pos`: the thing to gather there, else the cell and what the
## hands do with it, with the debug lines when the playtest switch is on.
func _tip_text(pos: Vector2) -> String:
	var target: Dictionary = game.gathering.target_at(pos)
	var hit := pick_work(pos)
	var lines := []
	if not target.is_empty():
		lines.append(game.gathering.describe(target))
	elif not hit.is_empty():
		var cell: Vector3i = hit.cell
		var m: int = game.world.get_cell(cell.x, cell.y, cell.z)
		lines.append(Lang.f("[level_n2]", [Mat.NAMES[m], cell.y]))
		for h in 2:
			lines.append(Lang.f("[lmb_s]" if h == 0 else "[rmb_s]", [words.cell_word(h, cell, hit.normal)[0]]))
	if game.settings.debug_tips:
		if not target.is_empty():
			lines.append(Lang.f("[target]", [", ".join(target.keys())]))
		if not hit.is_empty():
			lines.append_array(_debug_lines(hit.cell, hit.normal))
	return "\n".join(lines)


## What the rules see at `cell` (tapped on face `normal`) for the hand in use, for the
## debug hint: the cell, what grows on it, and each check WorldActions.dig_at goes through.
func _debug_lines(cell: Vector3i, normal: Vector3i) -> Array:
	var w = game.world
	var actions = game.actions
	var who = game.character
	var m: int = w.get_cell(cell.x, cell.y, cell.z)
	var up: int = w.get_cell(cell.x, cell.y + 1, cell.z)
	var out := [Lang.f("[v_face_v]", [cell, normal]), Lang.f("[above_it]", [Mat.RECORDS[m].id, Mat.RECORDS[up].id])]
	var plants: Array = actions.Grass.plants_on(w, cell.x, cell.y, cell.z)
	if not plants.is_empty():
		out.append(Lang.f("[growing]", [", ".join(plants)]))
	var turf: Variant = w.turf_at(cell)
	if turf != null:
		out.append(Lang.f("[turf]", [("[mown]" if turf == "" else turf)]))
	var tree: Variant = actions.tree_of(cell)
	if tree != null:
		out.append(Lang.f("[tree_v]", [tree]))
	var t := tool_record()
	var mow: bool = Tools.mows(t) and actions.can_mow(cell, t)
	out.append(Lang.f("[reach_cut_dig]", [t.id if t.has("id") else t.tool,
		"[yes_n2]" if actions.too_far(who, cell, t.reach) else "[no_n2]", "[yes_n2]" if mow else "[no_n2]",
		actions.mow_targets(who, [cell] as Array[Vector3i], t).size() if mow else 0,
		"[yes_n2]" if m != Mat.AIR and actions.works(t, cell) else "[no_n2]", actions.dig_targets(who, Tools.area_cells(cell, normal), t).size()]))
	return out
