extends RefCounted
## Gathering on the screen: a tap or a click finds the nearest thing to gather within a
## finger's reach of the point on the screen (plan/design/ui.md: cells are too small to
## hit), within reach of the player: a thing lying on the ground, a bush, a placed thing.
## A placed thing opens its window; the rest goes to the rules (WorldActions: picking
## up, berries and branches, felling and digging out bushes). The hint under the pointer
## says what a tap would do. Things lying close to the player fly into the bag by
## themselves unless the setting is off. `game` is the Main node.

const DewRule := preload("res://src/shared/game/nature/dew.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Ivy := preload("res://src/shared/game/placed/ivy.gd")
const ZipLine := preload("res://src/shared/game/placed/zip_line.gd")
const Vessels := preload("res://src/shared/game/placed/vessels.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const CardMini := preload("res://src/client/common/card_mini.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const GardenDecor := preload("res://src/client/game/garden_decor.gd")

const CELL := WorldData.CELL
## How far from the player a thing on the ground or a placed thing can be taken or used,
## in world units (the rules' own, which the server checks with a slack).
const REACH := WorldActions.HAND_REACH
## The same for what stores things, opened by a tap (reach_of) or shown by the bag's window.
const STORES_REACH := WorldActions.STORE_REACH
## How near the point on the screen a thing must be, in pixels of the world image: a
## finger is wider than a mouse pointer.
const FINGER := 14.0
const POINTER := 7.0
## A beast's body lying on the ground is hit round its middle, BODY_UP world units over
## its feet, and BODY_GROW px farther than the radius (a lying boar is some 23 px wide).
const BODY_UP := 0.4
const BODY_GROW := 6.0
## How large the thing of a collection on a wall or the ground is on the picture (px): its card flies back there.
const FIND_SEEN := Vector2(8, 12)
## A thing set down whose own cell is farther than this from the finger on the picture (px, along either side) is not under
## it: the widest are four cells across, one hung on a trunk is drawn a little off its cells.
const THING_ROUND := 72.0
## How often the things lying near the player are taken by themselves, in seconds.
const PICKUP_INTERVAL := 0.15

var game
var _pickup_clock := 0.0


func _init(g) -> void:
	game = g


## How far from the player placed thing `e` is used, in world units: a store farther than the rest, but not a station, which
## one works at.
static func reach_of(e: Dictionary) -> float:
	return STORES_REACH if e.items != null and not Crafting.works_at(e.item) else REACH


## The thing to gather nearest the screen point, or {}: {"drop": [chunk key, index]},
## {"bush": cell}, {"web": the cell of the bush a web is told by (Dew)}, {"prop": a record of Props.placed} or {"vessel": id} (a raft or a boat
## with a seat free, Boats), with "at" its position in world units. Bushes are within the
## reach of the tool in hand, things on the ground and placed things within
## their own (reach_of), vessels a step off (ActionsBoat.in_step). With `most` (world units) every kind is looked for that far instead (a tap
## beyond the reach walks there, TapWalk).
func target_at(screen_pos: Vector2, most := 0.0) -> Dictionary:
	if not game.ready_to_play:
		return {}
	var view = game.view
	var vp_pos: Vector2 = (screen_pos - view.container.global_position) / view.view_scale
	var radius: float = FINGER if game.controls.touch else POINTER
	var best := {}
	var best_d := radius
	var player_pos: Vector3 = game.player.position + Vector3(0.0, 0.5, 0.0)
	var world = game.world
	var bush_reach: float = most if most > 0.0 else game.controls.tool_record().reach * CELL
	var reach: float = most if most > 0.0 else REACH
	# Where on the picture a step along each axis leads from the body (CameraRig.image_of adds up, but in the first person): with
	# hundreds of things and bushes round, asking it of each took a millisecond, ten times a second for the mouse.
	var o: Vector2 = view.image_of(player_pos) - vp_pos
	var sx: Vector2 = view.image_of(player_pos + Vector3.RIGHT) - vp_pos - o
	var sy: Vector2 = view.image_of(player_pos + Vector3.UP) - vp_pos - o
	var sz: Vector2 = view.image_of(player_pos + Vector3.BACK) - vp_pos - o
	var flat: bool = not view.perspective
	# A placed thing is big: it is hit 6 px farther than the radius, and the nearest wins.
	var prop_d := radius + 6.0
	for e: Dictionary in game.placed.things + game.placed.lights:
		if flat:
			var step: Vector3 = Vector3(e.cell) * CELL - player_pos
			var off := o + sx * step.x + sy * step.y + sz * step.z
			if absf(off.x) > THING_ROUND or absf(off.y) > THING_ROUND:
				continue
		if e.get("items") == null and Placed.is_wreck(e):
			# A sunken boat only lies there: the finger means its chest or the bed.
			continue
		if Ivy.is_ivy(e) or Placed.is_tile(e):
			# (A tile is floor: one walks over it; its pattern is chosen in the build mode, BuildMenu.)
			continue
		var at: Vector3 = game.placed.center(e)
		var far := at.distance_to(player_pos)
		if far <= reach or far <= STORES_REACH and far <= reach_of(e):
			# One hung on a trunk is drawn out of its bark, off its cells.
			at += game.props.off_of(e)
			var d := _screen_distance(at, vp_pos)
			if Placed.is_case(e) or Placed.is_tank(e):
				# A wide one: the pointer may be on any of its places.
				for slot in e.top.size():
					d = minf(d, _screen_distance(game.props.pin_point(e, slot), vp_pos))
			if d < prop_d:
				prop_d = d
				best_d = d
				best = {"prop": e, "at": at}
				if Placed.is_tabletop(e):
					best.top = _top_cell(e, vp_pos)
				elif Placed.is_case(e) or Placed.is_trophy_board(e) or Placed.is_tank(e):
					best.pin = _pin_near(e, vp_pos)
	if Ivy.cuts(Items.get_item(game.character.held())):
		var leaf: Dictionary = game.props.ivy_at(_screen_distance.bind(vp_pos), prop_d, player_pos, reach)
		if not leaf.is_empty():
			prop_d = leaf.d
			best_d = leaf.d
			best = {"prop": leaf.e, "at": leaf.at, "ivy": leaf.cell}
	# A vessel is big too, and long: the finger's distance is to the line from its stern to its bow.
	if game.character.vessel == 0:
		for id in game.boats.vessels:
			var v: Dictionary = game.boats.vessels[id]
			var at: Vector3 = v.at
			if (at.distance_to(player_pos) <= most if most > 0.0 else WorldActions.in_step(v, game.player.position)) and not _full(v):
				var d := off_vessel(v, screen_pos)
				if d < prop_d:
					prop_d = d
					best_d = d
					best = {"vessel": id, "at": at}
	var home := WorldData.chunk_key(floori(player_pos.x / CELL), floori(player_pos.z / CELL))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var key := home + Vector2i(dx, dz)
			var list: Array = world.drops.get(key, [])
			for i in list.size():
				var at: Vector3 = list[i][1]
				# A beast's body lying there (Creatures.show_bodies) is hit about its middle,
				# BODY_GROW px farther: it is as big as the beast.
				var body := WorldActions.is_body(list[i])
				var d := _screen_distance(at + Vector3(0.0, BODY_UP if body else 0.1, 0.0), vp_pos) \
					- (BODY_GROW if body else 0.0)
				if d < best_d and at.distance_to(player_pos) <= reach:
					best_d = d
					best = {"drop": [key, i], "at": at}
			var x0: int = key.x << WorldData.SHIFT
			var z0: int = key.y << WorldData.SHIFT
			for cell in world.bushes_in(x0, z0):
				var at := (Vector3(cell) + Vector3(0.5, 0.4, 0.5)) * CELL
				var step := at - player_pos
				var d := (o + sx * step.x + sy * step.y + sz * step.z).length() if flat else _screen_distance(at, vp_pos)
				if d < best_d and step.length() <= bush_reach:
					best_d = d
					best = {"bush": cell, "at": at}
	# A spider's web of a dewy morning, taken by the hands.
	var webs: Array = game.effects.webs_shown()
	if not webs.is_empty() and Tools.can_gather(game.controls.tool_record()):
		for web: Array in webs:
			var at := DewRule.middle(web)
			if at.distance_to(player_pos) <= reach:
				var d := _screen_distance(at, vp_pos)
				if d < best_d:
					best_d = d
					best = {"web": web[0], "at": at}
	return best


## How far screen point `screen_pos` is from the line from the stern to the bow of vessel `v`, in pixels of the world image.
func off_vessel(v: Dictionary, screen_pos: Vector2) -> float:
	var view = game.view
	var p: Vector2 = (screen_pos - view.container.global_position) / view.view_scale
	var hull := Vessels.hull_of(v.item)
	var along := Vector3(sin(v.turn), 0.0, cos(v.turn)) * maxf(0.0, hull.y - hull.x) * CELL
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, view.image_of(v.at - along), view.image_of(v.at + along)))


## Whether every seat of vessel `v` (Boats.vessels) is taken by other players.
func _full(v: Dictionary) -> bool:
	return game.others.riding_near(v.at, CELL) >= Vessels.seats(v)


## Distance on the world image between world point `p` and image point `vp_pos`.
## The cell of table `e` whose thing (or empty place) on its top is nearest the screen point.
func _top_cell(e: Dictionary, vp_pos: Vector2) -> Vector3i:
	var best := e.cell as Vector3i
	var best_d := INF
	for slot in Placed.top_slots(e):
		var p := Placed.top_point(e, slot)
		var d := _screen_distance(p, vp_pos)
		if d < best_d:
			best_d = d
			best = Vector3i(floori(p.x / CELL), e.cell.y, floori(p.z / CELL))
	return best


## The place of case (or aquarium) `e` whose insect (or fish) is nearest the screen point, 0 for a trophy board; -1 with none pinned.
func _pin_near(e: Dictionary, vp_pos: Vector2) -> int:
	if Placed.is_trophy_board(e):
		return 0
	var best := -1
	var best_d := INF
	for slot in e.top.size():
		var d := _screen_distance(game.props.pin_point(e, slot), vp_pos) if e.top[slot] != "" else INF
		if d < best_d:
			best_d = d
			best = slot
	return best


## What a tap on the top of table `e` at its cell `c` does: "put" (the thing for a table in the hand set
## there), "ring" (the bell there), "play" (the board or the pack of cards there opened), "music" (the window of the music box there), "light" (the candle there lit or put out), "take" (the thing there back into the bag) or "".
func top_action(e: Dictionary, c: Vector3i) -> String:
	if Items.get_item(game.character.held()).get("on_table", false) and Placed.top_slot_for(e, c, true) >= 0:
		return "put"
	var there := Placed.top_thing(e, Placed.top_slot_for(e, c, false))
	if there == "":
		return ""
	if Items.get_item(there).get("bell", {}).get("reach", 0.0) > 0.0:
		return "ring"
	if Items.get_item(there).get("board_game", false) or Items.get_item(there).get("card_game", false):
		return "play"
	if Items.get_item(there).get("music_box", "") != "":
		return "music"
	return "light" if Items.get_item(there).get("top_light", 0.0) > 0.0 else "take"


func _screen_distance(p: Vector3, vp_pos: Vector2) -> float:
	return game.view.image_of(p).distance_to(vp_pos)


## What a tap on `target` would do, for the debug hint under the pointer: its name and, on the next line, the
## mouse's word (`act_of`).
func describe(target: Dictionary) -> String:
	if target.has("prop") and game.build.on:
		var e: Dictionary = target.prop
		var title := Lang.t(Items.title(e.item))
		if Placed.movable(e):
			return Lang.f("[lmb_turn_drag_hold_menu]", [title])
		if Items.is_interior(e.item):
			return Lang.f("[lmb_take]", [title])
	var act := act_of(target)
	if act[1] == "":
		return act[0]
	return Lang.f("[lmb]" if act[2] else "[s_line_s]", [act[0], act[1]])


## What a tap on `target` (see target_at) does with the hand in use, for the hints under the pointer
## (Controls.pointer_words): [its name, the work's word ("" for none: a tap only looks), whether it can be done].
func act_of(target: Dictionary) -> Array:
	if target.has("prop"):
		var e: Dictionary = target.prop
		var title := Lang.t(Items.title(e.item))
		# A thing made by hand names its maker (Marks).
		if e.get("mark", "") != "":
			title = Lang.f("[thing_by_s]", [title, Marks.name_in(e.mark)])
		if Placed.is_rope(e):
			return [title, "[take_n2]", true]
		if ZipLine.is_post(e):
			return [title, post_act(e), true]
		if Ivy.is_ivy(e):
			return [title, "[cut_the_ivy_n2]", true]
		if Placed.is_light(e) and Items.refills_to(e.item) != "":
			return [title, "[refuel_n2]", true]
		if Placed.is_light(e):
			return [title, "", true]
		if Placed.is_sign(e) or Placed.is_note(e):
			return [title, "[read_n2]", true]
		if Placed.is_note_board(e):
			return [title, "[notes_n2]", true]
		if Placed.is_played(e, 0) and not Placed.is_tabletop(e):
			return [title, "[board_play_n2]", true]
		if Placed.is_card(e):
			var named := CardThings.title(e.get("text", ""))
			return [Lang.t(named) if named != "" else title, "[look_at_the_card]", named != ""]
		if Placed.is_canvas(e):
			return [title, "[paint_n2]", true]
		if Placed.is_carved(e):
			return [title, "[pick_the_beast_n2]" if Placed.Statues.is_statue(e.item) else "[pick_the_beasts_n2]", true]
		if Placed.is_bookcase(e):
			return [title, "[books_n2]", true]
		if Placed.is_mirror(e):
			return [title, "[mirror_n2]", true]
		if Placed.is_trophy_board(e):
			match Placed.trophy_action(e, game.character.held(), game.character.inventory):
				"hang":
					return [title, "[hang_trophy_n2]", true]
				"look":
					return _look_act(e, target.get("pin", -1), title)
			return [title, "", true]
		if Placed.is_tank(e):
			if Placed.is_tank_fish(game.character.held()):
				return [title, "[let_the_fish_in_n2]", true]
			var fish := Placed.find_in(e, target.get("pin", -1))
			return [title, "", true] if fish.is_empty() else [Lang.t(Items.title(fish[0])), "[take_the_fish_out_n2]", true]
		if Placed.is_case(e):
			match Placed.pin_action(e, game.character.held()):
				"pin":
					return [title, "[hang_trophy_n2]" if Specimens.of_beast(game.character.held()) else "[pin_insect_n2]", true]
				"look":
					return _look_act(e, target.get("pin", -1), title)
			return [title, "", true]
		if not Placed.find_in(e, 0).is_empty():
			# A fossil set down: a thing of a collection.
			return [title, "[look_at_the_card]", true]
		if Placed.is_bed(e):
			var v = game.character.vitals
			var sleepy: bool = v.asleep or v.sleepy()
			return [title, "[go_to_sleep_n2]" if sleepy else "[not_sleepy_n2]", sleepy]
		if Placed.is_seat(e):
			return [title, "[sit_down_n2]", true]
		if target.has("top"):
			var slot := Placed.top_slot_for(e, target.top, false)
			match top_action(e, target.top):
				"put":
					var on_shelf: bool = not Items.get_item(e.item).get("shelves", []).is_empty()
					return [title, "[set_on_the_shelf_n2]" if on_shelf else "[set_on_the_table_n2]", true]
				"light":
					return [Lang.t(Items.title(Placed.top_thing(e, slot))), "[put_out_n2]" if Placed.top_lit(e, slot) else "[light_n2]", true]
				"ring":
					return [Lang.t(Items.title(Placed.top_thing(e, slot))), "[touch_it_n2]", true]
				"play":
					return [Lang.t(Items.title(Placed.top_thing(e, slot))), "[board_play_n2]", true]
				"music":
					return [Lang.t(Items.title(Placed.top_thing(e, slot))), "[open]", true]
				"take":
					var plate := Placed.plate_text(e, slot)
					return [Lang.t(Items.title(Placed.top_thing(e, slot))) + (Lang.f("[fell_on_day]", [plate.to_int()]) if plate != "" else ""), "[take_n2]", true]
		if Placed.is_window(e):
			if e.has("shutters"):
				return [title, "[open_shutters_n2]" if e.shutters.shut else "[close_shutters_n2]", true]
			if Items.get_item(game.character.held()).get("shutters", false):
				return [title, "[hang_shutters_n2]", true]
		if Placed.Vines.is_trellis(e):
			return _vine_act(e, title)
		if Placed.Hedges.is_hedge(e):
			return _hedge_act(e, title)
		if Placed.TubTrees.is_tub(e):
			return _tub_act(e, title)
		if Placed.is_part(e) and not Placed.is_clock(e):
			return [title, "", true]
		if Placed.is_ball(e):
			return [title, "[take_n2]", true]
		if Placed.is_door(e):
			if e.get("wreath", "") == "" and Items.get_item(game.character.held()).get("wreath", false):
				return [title, "[hang_the_wreath_n2]", true]
			return [title, "[close_n2]" if e.get("open", false) else "[open]", true]
		if Placed.is_bell(e):
			return [title, "[ring_n2]", true]
		if e.items != null:
			return [title, "[open]", true]
		if Placed.is_cup(e):
			# How many portions have run in, of how many.
			var n := Placed.sap_in(e)
			return [Lang.f("[cup_holds]", [title, n, int(Items.get_item(e.item).taps)]), "[take_the_sap_n2]" if n > 0 else "[the_sap_runs_n2]", n > 0]
		if Placed.is_vane(e):
			return [title, "[read_the_weather_n2]", true]
		if Placed.is_sundial(e) or Placed.is_clock(e):
			return [title, "[read_the_time_n2]", true]
		if Placed.is_target(e):
			if Tools.shoots(Tools.weapon(game.character.held())):
				return [title, "[shoot_it_n2]", true]
			var n: int = e.get("stuck", []).size()
			return [Lang.f("[target_stuck]", [title, n]), "[take_n2]", true] if n > 0 else [title, "", true]
		if Placed.trains(e):
			return [title, "[strike_it_n2]", true]
		if Placed.is_well(e):
			return [title, "[draw_water_n2]", true]
		if Placed.is_catcher(e):
			var held: String = game.character.held()
			var bag = game.character.inventory
			var word := "[drink_n2]"
			if Placed.takes_water(e) and Placed.pours_into(game.character, held):
				word = "[pour_in_n2]"
			elif held != "" and not bag.vessel_for(held, true).is_empty():
				word = "[fill_n2]"
			return [Lang.f("[catcher_water_share]", [title, roundi(Placed.water_share(e) * 100.0)]), word, true]
		if _claims(e):
			# One's own post and its square mark the land (Controls.marks_land), another's tells whose it is.
			return [title, "[mark_the_land]" if game.land.is_own_post(e) else "[see_whose_land]", true]
		# A scarecrow, bellows, a wind chime only stand: nothing is made at them.
		return [title, "[craft_n2]" if Crafting.works_at(e.item) else "", true]
	if target.has("vessel"):
		# Its cargo is in the bag's window, among the chests near.
		return [Lang.t(Items.title(game.boats.vessels[target.vessel].item)), "[sit_down_n2]", true]
	if target.has("drop"):
		var d: Array = game.world.drops[target.drop[0]][target.drop[1]]
		if d[0] == Items.SACK:
			return [Lang.t("[belongings_sack]"), "[take_n2]", true]
		if Notes.is_note(str(d[0])):
			# A player's note lying is read first, taken from its window (OwnNoteWindow).
			return [Lang.t(Items.title(d[0])), "[read_n2]", true]
		var n: int = WorldActions.count(d)
		return [Lang.f("[item_count]", [Lang.t(Items.title(d[0])), n]) if n > 1 else Lang.t(Items.title(d[0])), "[pick_up_n2]", true]
	if target.has("web"):
		return [Lang.t("[spider_web]"), "[pick]", true]
	var cell: Vector3i = target.bush
	var b: Dictionary = Bushes.TYPES[game.world.bushes[cell]]
	var tool: String = game.controls.tool_record().tool
	if tool == "shovel":
		return [Lang.t(b.title), "[dig_up_n2]", true]
	if tool == "axe":
		return [Lang.t(b.title), "[chop_down_n2]", true]
	if game.actions.ripe(cell, b):
		return [Lang.f("[s_berries]", [b.title]), "[knock_down]" if tool == "sword" else "[pick]", true]
	if game.actions.twigs_left(cell, b) > 0 and tool == "hand":
		return [Lang.t(b.title), "[break_off_branches]", true]
	return [Lang.t(b.title), "[empty_until_spring_n2]", false]


## Whether a tap on `target` (target_at) does something of its own, so that it goes before the land round it (Controls.marks_land):
## not what only stands (a wall, a lamp), nor a boundary post, whose tap is the land's, nor a bush with nothing on it.
func answers(target: Dictionary) -> bool:
	if target.is_empty() or target.has("prop") and _claims(target.prop):
		return false
	var act := act_of(target)
	return act[1] != "" and (act[2] or not target.has("bush"))


## The word of what a tap on post `e` of a zip line does (Zips.tap): ride the rope strung there, tie the rope in the hand, string
## the one tied to another post, untie it here; "" for nothing.
func post_act(e: Dictionary) -> String:
	if ZipLine.is_strung(e):
		return "[ride_the_rope_n2]"
	if game.zip.holds_end():
		return "[untie_the_rope_n2]" if game.zip.tied_at(ZipLine.tip(e)) else "[string_the_rope_n2]"
	return "[tie_the_rope_n2]" if ZipLine.rope_of(game.character.held()) > 0 else ""


## Whether a tap finds nothing to do at `target` (target_at): there is none, or it only stands there (a fence, a lamp, a part
## of a house). Such a thing does not come before the land and the water by it.
func idle(target: Dictionary) -> bool:
	return target.is_empty() or act_of(target)[1] == ""


## Whether screen point `screen_pos` is on `target` (target_at) itself, not only within a finger's width of it.
func is_on(target: Dictionary, screen_pos: Vector2) -> bool:
	var view = game.view
	return _screen_distance(target.at, (screen_pos - view.container.global_position) / view.view_scale) <= POINTER


## Whether `a` and `b` (target_at) are one thing, looked for at two moments (a press and its lift, ThingPress). What lies on the
## ground is known by its place: the server's word of a chunk lays its list anew (Mirror), and a river carries it on.
func same(a: Dictionary, b: Dictionary) -> bool:
	if a.has("prop"):
		return b.has("prop") and is_same(a.prop, b.prop) and a.get("ivy") == b.get("ivy")
	if a.has("vessel"):
		return a.vessel == b.get("vessel")
	if a.has("web"):
		return a.web == b.get("web")
	return a.has("drop") and b.has("drop") and a.at.distance_to(b.at) < CELL


## The item of `target` (target_at): what is set down, floats or lies there; "" for a bush.
func item_of(target: Dictionary) -> String:
	if target.has("prop"):
		return target.prop.item
	if target.has("vessel"):
		return game.boats.vessels[target.vessel].item
	return str(game.world.drops[target.drop[0]][target.drop[1]][0]) if target.has("drop") else ""


## `target` (target_at) of item `id` as it is a while later (its card, ThingMenu): where a boat floats by now, where in its chunk's
## list a thing lies; {} once it is gone.
func still(target: Dictionary, id: String) -> Dictionary:
	if target.has("prop"):
		return target if target.prop.item == id and game.placed.stands(target.prop) else {}
	if target.has("vessel"):
		var vessels: Dictionary = game.boats.vessels
		return {"vessel": target.vessel, "at": vessels[target.vessel].at} if vessels.has(target.vessel) else {}
	var best := {}
	var best_d := CELL
	var key := WorldData.chunk_key(floori(target.at.x / CELL), floori(target.at.z / CELL))
	var drops: Dictionary = game.world.drops
	var list: Array = drops.get(key, [])
	for i in list.size():
		var d: float = target.at.distance_to(list[i][1])
		if list[i][0] == id and d < best_d:
			best_d = d
			best = {"drop": [key, i], "at": list[i][1]}
	return best


## Whether placed thing `e` claims land (a boundary post).
static func _claims(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("claims", false)


## Gathers `target` (see target_at) with what is in the hand in use: a placed thing
## opens (a door swings, a bell rings: Protocol.PROP_RING, a sign shows its text, a light is taken up, a bed is lain in to sleep: Protocol.LIE_IN; a stool is sat on: Protocol.SIT_ON; a rain catcher is drunk from or a vessel filled there, a well drawn from: Protocol.PROP_DRINK; parts of a house are taken up only in the build mode, BuildMode), the rest is WorldActions.gather through the server. True if anything was done
## (over the loop the reply is in at once; over a socket it is false until then).
func gather(target: Dictionary) -> bool:
	if target.has("prop") and (Placed.is_rope(target.prop) or Placed.is_ball(target.prop)):
		# A rope left hanging goes back into the bag (Ropes, Placed.take_up), so does a ball.
		var taken = game.net.request(Protocol.PROP_TAKE, [target.prop.key])
		return taken.done and taken.value is bool and taken.value
	if target.has("prop") and ZipLine.is_post(target.prop):
		var held_on = game.net.request(Protocol.ZIP_TAP, [target.prop.key])
		return held_on.done and held_on.value is bool and held_on.value
	if target.has("ivy"):
		var off = game.net.request(Protocol.IVY_CUT, [target.prop.key, target.ivy])
		return off.done and off.value is bool and off.value
	if target.has("prop") and (Placed.is_door(target.prop) or Placed.is_window(target.prop) \
			and (target.prop.has("shutters") or Items.get_item(game.character.held()).get("shutters", false))):
		var swung = game.net.request(Protocol.PROP_OPEN, [target.prop.key])
		return swung.done and swung.value is bool and swung.value
	if target.has("prop") and Placed.is_bell(target.prop):
		var rung = game.net.request(Protocol.PROP_RING, [target.prop.key])
		return rung.done and rung.value is bool and rung.value
	if target.has("prop") and (Placed.is_sign(target.prop) or Placed.is_canvas(target.prop) or Placed.is_carved(target.prop)):
		game.hud.open_sign(target.prop)
		return true
	if target.has("prop") and Placed.Hedges.is_hedge(target.prop):
		return _tap_hedge(target.prop)
	if target.has("prop") and Placed.is_note(target.prop):
		game.hud.open_own_note(target.prop.key)
		return true
	if target.has("prop") and Placed.is_note_board(target.prop):
		game.hud.open_note_board(target.prop)
		return true
	if target.has("prop") and Placed.is_played(target.prop, 0) and not Placed.is_tabletop(target.prop):
		game.hud.open_board(target.prop, 0)
		return true
	if target.has("prop") and Placed.is_card(target.prop):
		# A collectible card hung: looked at on the whole screen, then back to where it hangs.
		return game.hud.show_card_of(target.prop.get("text", ""), _hung_at.bind(target.prop))
	if target.has("drop") and _note_drop(target.drop):
		game.hud.open_own_note(target.drop.duplicate())
		return true
	if target.has("prop") and Placed.is_bookcase(target.prop):
		game.hud.open_bookcase(target.prop)
		return true
	if target.has("prop") and Placed.is_mirror(target.prop):
		game.hud.open_mirror(target.prop)
		return true
	if target.has("prop") and Placed.is_bed(target.prop):
		var lain = game.net.request(Protocol.LIE_IN, [target.prop.key])
		return lain.done and lain.value is bool and lain.value
	if target.has("prop") and Placed.is_seat(target.prop):
		var sat = game.net.request(Protocol.SIT_ON, [target.prop.key])
		if sat.done and sat.value is bool and sat.value:
			game.player.set_gesture("sit")
			# Facing the way the seat does, its back behind.
			game.player.facing = SpriteSheet.direction_of(Vector2(Placed.front_of(target.prop)))
			return true
		return false
	if target.has("prop") and Placed.is_tank(target.prop):
		# A fish in the hand is let in (the server says why not), else the one tapped is taken out.
		var letting := Placed.is_tank_fish(game.character.held())
		var slot: int = target.get("pin", -1)
		if not letting and slot < 0:
			return false
		var went = game.net.request(Protocol.PIN_TAP, [target.prop.key] if letting else [target.prop.key, slot])
		return went.done and went.value is bool and went.value
	if target.has("prop") and (Placed.is_trophy_board(target.prop) or Placed.is_case(target.prop)):
		var held: String = game.character.held()
		var does := Placed.pin_action(target.prop, held) if Placed.is_case(target.prop) \
			else Placed.trophy_action(target.prop, held, game.character.inventory)
		if does == "look":
			return _look(target.prop, target.get("pin", -1))
		if does == "":
			return false
		var hung = game.net.request(Protocol.PIN_TAP, [target.prop.key])
		return hung.done and hung.value is bool and hung.value
	if target.has("prop") and not Placed.find_in(target.prop, 0).is_empty():
		return _look(target.prop, 0)
	if target.has("top") and top_action(target.prop, target.top) == "play":
		game.hud.open_board(target.prop, Placed.top_slot_for(target.prop, target.top, false))
		return true
	if target.has("top") and top_action(target.prop, target.top) == "music":
		game.hud.open_music_box(target.prop, Placed.top_slot_for(target.prop, target.top, false))
		return true
	if target.has("top") and top_action(target.prop, target.top) != "":
		var tapped = game.net.request(Protocol.TOP_TAP, [target.prop.key, target.top])
		return tapped.done and tapped.value is bool and tapped.value
	if target.has("prop") and Placed.is_part(target.prop) and not Placed.is_clock(target.prop) and not Placed.Vines.is_trellis(target.prop) and not Placed.TubTrees.is_tub(target.prop):
		# Parts of a house are taken up only in the build mode: a tap does nothing (but tells the time on a tall clock).
		return false
	if target.has("prop") and Placed.is_light(target.prop) and Items.refills_to(target.prop.item) != "":
		# An empty lantern set down is refilled where it stands with lamp oil from the bag.
		var filled = game.net.request(Protocol.PROP_FIRE, [target.prop.key, true])
		return filled.done and filled.value is bool and filled.value
	if target.has("prop") and Placed.is_light(target.prop):
		# A light set down is taken, moved and turned only in the build mode, like furniture.
		return false
	if target.has("prop") and Placed.is_vane(target.prop):
		game.hud.toast(vane_reading(game.clock))
		return true
	if target.has("prop") and Placed.is_sundial(target.prop):
		game.hud.toast(sundial_reading(game.clock, game.sky.sun_light if game.get("sky") != null else 1.0))
		return true
	if target.has("prop") and Placed.is_clock(target.prop):
		game.hud.toast(clock_reading(game.clock))
		return true
	if target.has("prop") and (Placed.is_target(target.prop) or Placed.is_cup(target.prop) or Placed.Vines.is_trellis(target.prop) or Placed.TubTrees.is_tub(target.prop)):
		# What sticks in a straw target goes back into the bag, so does the sap in a cup on a trunk; a vine and a tree in a tub are planted and picked.
		var plucked = game.net.request(Protocol.PROP_PLUCK, [target.prop.key])
		return plucked.done and plucked.value is bool and plucked.value
	if target.has("prop") and Placed.trains(target.prop):
		# A dummy is struck by a tap with a weapon or the bare hand (Controls.tap), not opened.
		return false
	if target.has("prop") and Placed.is_well(target.prop):
		var up = game.net.request(Protocol.PROP_DRINK, [target.prop.key])
		if up.done and up.value is bool and up.value:
			game.sound.play("splash", Placed.center(target.prop), 1.0, 0.6)
			return true
		return false
	if target.has("prop") and Placed.is_catcher(target.prop):
		var drawn = game.net.request(Protocol.PROP_DRINK, [target.prop.key])
		return drawn.done and drawn.value is bool and drawn.value
	if target.has("prop") and target.prop.items == null and not _claims(target.prop) and not Crafting.works_at(target.prop.item):
		# A scarecrow, bellows, a wind chime only stand: the craft tab would open with nothing in it.
		return false
	if target.has("prop"):
		game.hud.open_prop(target.prop)
		return true
	if target.has("vessel"):
		var aboard = game.net.request(Protocol.VESSEL_BOARD, [target.vessel])
		return aboard.done and aboard.value is bool and aboard.value
	var r = game.net.request(Protocol.GATHER, [target])
	return r.done and r.value is bool and r.value


## What a tap on hedge `e` called `title` does now (act_of): with shears in the hand trims it or picks its form, else says how it is.
func _hedge_act(e: Dictionary, title: String) -> Array:
	var today: int = game.clock.day if game.clock != null else -1
	if Placed.Hedges.trims(Items.get_item(str(game.character.held()))):
		return [title, "[trim_the_hedge_n2]", true]
	if Placed.Hedges.age(e, today) < 1.0:
		return [title, "[the_hedge_grows_n2]", false]
	return [title, "" if Placed.Hedges.shag(e, today) == Placed.Hedges.TRIMMED else "[the_hedge_needs_shears_n2]", false]


## A tap on hedge `e` with shears in the hand: one that has grown over the form somebody chose is trimmed to it at once, with all that is
## joined to it, any other opens the window of the forms (HedgeWindow).
func _tap_hedge(e: Dictionary) -> bool:
	var hedges := Placed.Hedges
	if not hedges.trims(Items.get_item(str(game.character.held()))):
		return false
	var is_cut: Dictionary = hedges.read(e)
	if not is_cut.chosen or hedges.shag(e, game.clock.day) == hedges.TRIMMED or hedges.age(e, game.clock.day) < 1.0:
		game.hud.open_sign(e)
		return true
	var cut = game.net.request(Protocol.HEDGE_TRIM, [e.key, "", is_cut.high, true])
	return cut.done and cut.value is bool and cut.value


## What a tap on trellis `e` called `title` does now (act_of): plants the cutting in the hand, picks the ripe grapes, else says how the vine is.
func _vine_act(e: Dictionary, title: String) -> Array:
	var vines := Placed.Vines
	var at: int = vines.stage_by(e, game.clock)
	if at == vines.BARE:
		return [title, "[plant_the_vine_n2]", true] if vines.grape_of(str(game.character.held())) != "" else [title, "[needs_a_cutting_n2]", false]
	var grape := Lang.t(Items.title(vines.grape_on(e)))
	if vines.is_ripe(at):
		return [grape, "[pick]", true]
	return [grape, "[the_vine_sleeps_n2]" if at in [vines.SLEEPS, vines.YOUNG_WINTER] else "[the_grapes_ripen_n2]" if at == vines.GREEN else "[the_vine_grows_n2]" if at != vines.GOLD else "[the_vine_is_picked_n2]", false]


## What a tap on tub `e` called `title` does now (act_of): plants a seed in it, picks the ripe fruit, else says how the tree is.
func _tub_act(e: Dictionary, title: String) -> Array:
	var trees := Placed.TubTrees
	var at: int = trees.stage_by(e, game.clock)
	if at == trees.BARE:
		var seed: String = trees.seed_of(game.character)
		return [title, "[needs_a_fruit_seed_n2]", false] if seed == "" else [Lang.t(Items.title(seed)), "[plant_in_the_tub_n2]", true]
	var fruit := Lang.t(Items.title(trees.fruit_on(e)))
	if at == trees.RIPE:
		return [fruit, "[pick]", true]
	return [fruit, {trees.SLEEPS: "[the_tree_sleeps_n2]", trees.YOUNG_WINTER: "[the_tree_sleeps_n2]", trees.BLOOM: "[the_tree_blooms_n2]",
		trees.GREEN: "[the_fruit_ripens_n2]", trees.GOLD: "[the_vine_is_picked_n2]"}.get(at, "[the_tree_grows_n2]"), false]


## What a tap on the thing of a collection in place `slot` of `e` (Placed.find_in) says (act_of): its card is looked at;
## `title` alone, the name of `e`, when no place is named.
static func _look_act(e: Dictionary, slot: int, title: String) -> Array:
	var one := Placed.find_in(e, slot)
	return [Lang.t(Items.title(one[0])) if not one.is_empty() else title, "[look_at_the_card]", true]


## Whether a tap on `target` opens a window with no ask of the server: a note lying on the ground.
func opens(target: Dictionary) -> bool:
	return target.has("drop") and _note_drop(target.drop)


## The card of the thing of a collection in place `slot` of `e` (Placed.find_in) on the whole screen; whether there is one.
func _look(e: Dictionary, slot: int) -> bool:
	var one := Placed.find_in(e, slot)
	return not one.is_empty() and game.hud.show_find(one[0], one[1], _find_at.bind(e, slot))


## Where card `e`, hung on a wall, is seen: a rectangle of the screen (CardViewer.home).
func _hung_at(e: Dictionary) -> Rect2:
	return _seen_at(_middle_of(e), CardMini.SIZE)


## The same for the thing of a collection in place `slot` of `e`.
func _find_at(e: Dictionary, slot: int) -> Rect2:
	return _seen_at(game.props.pin_point(e, slot) if Placed.is_case(e) else _middle_of(e), FIND_SEEN)


func _seen_at(middle: Vector3, pixels: Vector2) -> Rect2:
	var s: Vector2 = pixels * game.view.view_scale
	return Rect2(game.view.screen_of(middle) - s * 0.5, s)


## The middle of what thing `e` takes up, as it is drawn.
func _middle_of(e: Dictionary) -> Vector3:
	var cells: Array[Vector3i] = game.placed.volume_of(e.item, e.cell, int(e.get("turn", 0)))
	var middle: Vector3 = game.props.off_of(e)
	for c in cells:
		middle += (Vector3(c) + Vector3.ONE * 0.5) * CELL / cells.size()
	return middle


## Whether drop `at` ([chunk key, its place]) is a player's note (Notes), read before it is taken.
func _note_drop(at: Array) -> bool:
	var list: Array = game.world.drops_at(at[0])
	return at[1] >= 0 and at[1] < list.size() and Notes.is_note(str(list[at[1]][0]))


## The wind's sides as a vane tells them, where it comes from, by eighths from the north
## clockwise.
const WIND_FROM := ["[wind_from_n]", "[wind_from_ne]", "[wind_from_e]", "[wind_from_se]", "[wind_from_s]",
	"[wind_from_sw]", "[wind_from_w]", "[wind_from_nw]"]
## How hard it blows as a vane tells it: the names, and the strength (Clock.storm_wind)
## each begins at.
const WIND_FORCE := ["[wind_still]", "[wind_light]", "[wind_moderate]", "[wind_strong]", "[wind_stormy]"]
const WIND_FORCE_FROM := [0.0, 0.1, 0.5, 1.0, 1.6]


## What a weather vane tells (`clock`: the client's copy): where the wind comes from and
## how hard it blows, and a storm the weather holds within Clock.WARN_DAYS, in game hours
## (none told when the weather does not change by itself: a pin, the real weather).
static func vane_reading(clock) -> String:
	var force := 0
	for i in WIND_FORCE_FROM.size():
		if clock.storm_wind >= WIND_FORCE_FROM[i]:
			force = i
	var lines: Array[String] = []
	if force == 0:
		lines.append(Lang.f("[vane_calm]", [WIND_FORCE[0]]))
	else:
		# Where it comes from: against where it blows (x east, y south), north up.
		var from: Vector2 = -clock.wind_dir()
		var eighth := posmod(roundi((atan2(from.x, -from.y)) / (PI / 4.0)), 8)
		lines.append(Lang.f("[vane_wind]", [WIND_FROM[eighth], WIND_FORCE[force]]))
	if clock.storm_coming():
		var kind: Dictionary = clock.WEATHERS[clock.storm_kind]
		var hours := roundi(clock.storm_in * 24.0)
		if hours < 1:
			lines.append(Lang.f("[vane_storm_soon]", [kind.name]))
		else:
			lines.append(Lang.f("[vane_storm_in]", [kind.name, hours]))
	elif clock.weather_auto and clock.real_wind < 0.0:
		lines.append(Lang.t("[vane_no_storm]"))
	return "\n".join(lines)


## What a sundial tells (`clock`: the client's copy, `sun`: the sun's light now, Sky.sun_light): the hour by its
## shadow, rounded to the nearest; nothing at night (GardenDecor hides the shadow the same way) or under thick clouds.
static func sundial_reading(clock, sun: float) -> String:
	if sun <= 0.2 or clock.daylight() <= 0.0:
		return Lang.t("[sundial_night]")
	if clock.clouds >= GardenDecor.THICK_CLOUDS:
		return Lang.t("[sundial_cloudy]")
	return Lang.f("[sundial_time]", [posmod(roundi(clock.time_of_day * 24.0), 24)])


## What a clock's hands tell (`clock`: the client's copy) by night and under clouds alike: the hour and the minutes, by
## fives.
static func clock_reading(clock) -> String:
	var fives := floori(clock.time_of_day * 24.0 * 12.0 + 0.001)
	return Lang.f("[clock_time]", [posmod(fives / 12, 24), fives % 12 * 5])


## Takes by themselves the things lying near the player's feet, unless the setting is
## off; called every frame.
func update(delta: float) -> void:
	_pickup_clock += delta
	if _pickup_clock < PICKUP_INTERVAL:
		return
	_pickup_clock = 0.0
	var v: Dictionary = game.settings.values
	var skip: Array = v.pickup_skip
	# What the autopilot threw away stays where it lies.
	var pilot = game.controls.pilot
	skip = skip + pilot.spurned(WorldActions.PICKUP_SKIP_MAX - skip.size())
	# The things marked «Не подбирать» go along, when there are any (the server keeps no list).
	game.net.request(Protocol.PICKUP, [int(v.pickup), bool(v.pickup_heavy), skip] if not skip.is_empty() \
		else [int(v.pickup), bool(v.pickup_heavy)])
