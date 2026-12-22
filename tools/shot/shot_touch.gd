extends "res://tools/shot/shot_hands.gd"
## A finger on the screen and the build mode's walls, openings and ghosts it works on.
## A part of tools/shot.gd (its chain of parts is told there).


## A finger down on the screen (`down`) or let go at screen point `pos`, as a touch
## screen sends it (Godot makes the mouse's button of it too); with `mouse` the left
## button of a mouse.
func _finger(down: bool, pos: Vector2, mouse := false) -> void:
	if mouse:
		# The pointer comes there first: what a stroke does shows where it is (Controls.update_tip).
		var move := InputEventMouseMotion.new()
		move.position = pos
		move.global_position = pos
		Input.parse_input_event(move)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = pos
		click.global_position = pos
		click.pressed = down
		Input.parse_input_event(click)
	else:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = pos
		ev.pressed = down
		Input.parse_input_event(ev)
	_finger_down = down
	_finger_mouse = mouse
	_finger_at = pos
	print("%s %s at %s" % ["mouse" if mouse else "finger", "down" if down else "up", pos])


## A thing of the bag tapped by a finger on a phone (2026-11-26, doors into walls): `o` =
## [item, the world point tapped from the feet in cells, a ghost wall drawn first (bool),
## and, when true, ghost chairs set round the player after]; the finger goes down and up at
## once there, as a player taps; prints where it went.
func _tap_thing(o: Array, feet: Vector3i) -> void:
	var plans = main.session.plans
	var acts = main.session.actions
	var hp = main.host.player
	plans.erase(acts, hp, plans.cells.keys())
	for t: Dictionary in plans.things.duplicate():
		plans.drop_thing(t)
	for k in range(hp.inventory.slots.size() - 3, hp.inventory.slots.size()):
		hp.inventory.take_slot(k, 9999)
	hp.inventory.add(o[0], 1)
	hp.inventory.add("materials:planks", 40)
	if o.size() > 2 and o[2]:
		hp.hands = ["materials:planks", ""]
		hp.active = 0
		if o[2] is String and o[2] == "room":
			# A ghost room round the player, the door set into its wall south, before them.
			plans.draw(acts, hp, "square", feet + Vector3i(-4, 0, -5), feet + Vector3i(1, 0, 1), 3)
		else:
			plans.draw(acts, hp, "line", feet + Vector3i(-7, 0, -4), feet + Vector3i(-1, 0, -4), 3)
	for i in 30:
		await process_frame
	main.build.choose(o[0])
	for i in 3:
		await process_frame
	var on: Vector2 = main.view.screen_of((Vector3(feet) + o[1]) * CELL)
	_finger(true, on)
	for i in 3:
		await process_frame
	_finger(false, on)
	if o.size() > 3:
		# Ghost chairs round the player: before them (nearer the camera), behind, beside.
		for off: Vector3i in [Vector3i(0, 0, 1), Vector3i(-2, 0, 1), Vector3i(0, 0, -2), Vector3i(-3, 0, 0), Vector3i(1, 0, -1)]:
			plans.add_thing("tools:wooden_chair", feet + off, 0, [feet + off])
	for i in 40:
		await process_frame
	print("tap_thing: %s" % [plans.things.map(func(t: Dictionary) -> Array: return [t.item, t.cell - feet, t.turn])])


## The blueprint's forms of the ghost cells of the column at `c` and the two over it.
func _forms_over(c: Vector3i) -> Array:
	var out := []
	for dy in 3:
		out.append(main.session.plans.forms.get(c + Vector3i(0, dy, 0), -1))
	return out


## A door or a window (2026-11-26, the building UX's PR 2) set by the server into the north
## wall of the room's corner (places.build_room): `o` = [item, its wall cell from the feet
## `feet`, the wall cell it is moved to from the feet, what is shot]: "before" as it is set
## in; "held" pressed by a finger and carried over its new place (BuildMode._drag_opening);
## "moved" let go there, its old place walled up again (Placed._move_opening); "taken"
## tapped, back into the bag, ghost blocks left in its hole (Placed.take_up). The things
## and the ghost blocks of the shots before go first.
func _move_opening(o: Array, feet: Vector3i) -> void:
	var sp = main.session.placed
	var hp = main.host.player
	for e: Dictionary in sp.things.duplicate():
		if absi(e.cell.x - feet.x) < 14 and absi(e.cell.z - feet.z) < 14:
			sp._remove(e)
	main.session.plans.erase(main.session.actions, hp, main.session.plans.cells.keys())
	if hp.inventory.room_for(o[0]) == 0:
		hp.inventory.take_slot(hp.inventory.slots.size() - 1, 9999)
	hp.inventory.add(o[0], 1)
	var cell: Vector3i = feet + o[1]
	var put: bool = sp.put_at(hp, o[0], cell, main.world.size_y, -1, false, 2)
	for i in 40:
		await process_frame
	var e: Dictionary = main.placed.things[-1] if not main.placed.things.is_empty() else {}
	print("opening: put %s, %s" % [put, e])
	if o[3] is String and o[3] == "before" or e.is_empty():
		return
	var on: Vector2 = main.view.screen_of(Placed.center(e))
	if o[3] is Array:
		# Points beside the door (from the feet, in cells): what a finger there would take.
		for pt: Vector3 in o[3]:
			var by: Vector2 = main.view.screen_of((Vector3(feet) + pt) * CELL)
			print("opening: at %s (%d px): by radius %s, by cells %s" % [pt, roundi(by.distance_to(on)),
				main.gathering.target_at(by).has("prop"), main.controls.placed_at(by).has("prop")])
		return
	if o[3] is Vector3:
		# A tap beside the door (a point from the feet in cells, user 2026-11-26): the door stays.
		var by: Vector2 = main.view.screen_of((Vector3(feet) + o[3]) * CELL)
		_finger(true, by)
		for i in 3:
			await process_frame
		_finger(false, by)
		await _wait_ms(main.build.DOUBLE_TAP_MS + 400)
		print("opening: tapped beside, %d px from it; door still there: %s" % [roundi(by.distance_to(on)), not main.session.placed.at(e.cell).is_empty()])
		return
	if o[3] == "taken":
		_finger(true, on)
		for i in 3:
			await process_frame
		_finger(false, on)
		await _wait_ms(main.build.DOUBLE_TAP_MS + 400)
		print("opening: taken, ghost cells %s" % [main.session.plans.cells])
		return
	_finger(true, on)
	await _wait_ms(main.build.HOLD_MS + 200)
	var to: Vector3 = Vector3(feet + o[2]) + Vector3(0.5, 0.6, 1.02)
	var end: Vector2 = main.view.screen_of(to * CELL)
	for k in range(1, 9):
		_finger_move(on.lerp(end, k / 8.0))
		for i in 3:
			await process_frame
	for i in 10:
		await process_frame
	var held: Dictionary = main.controls.stroke
	print("opening: held %s, aim %s, face %s, to %s, turn %s" % [held.get("moved"), held.get("aim"), held.get("face"),
		held.get("to"), held.get("turn")])
	if o[3] == "held":
		return
	_finger(false, end)
	for i in 40:
		await process_frame
	var cells: Array = []
	for c: Vector3i in sp.opening_cells({"item": e.item, "cell": e.cell, "turn": e.turn}):
		cells.append(Mat.IDS[main.world.get_cell(c.x, c.y, c.z)])
	print("opening: moved to %s, its old cells %s, ghost cells %s" % [sp.things[-1].cell, cells, main.session.plans.cells])


## Things set down by the blueprint in the room's corner (places.build_room; the building
## UX's PR 3, 2026-11-26): a ghost wall of planks across the room, a ghost door into it, a
## ghost window into the brick wall, a ghost table and chair before them, set as a player
## sets them (Plans.put_thing); `mode` "drawn" leaves them so, "built" builds the blueprint
## with the action button's rule (Plans.build: the blocks, then the things).
## Undo and redo of the blueprint (the building UX's PR 4): over the ghosts of
## _ghost_things, a ghost wall drawn by the player's request ("drawn"), undone by the bar's
## ↶ ("undone"), and done again by its ↷ ("redone").
func _undo_wall(mode: String, feet: Vector3i) -> void:
	await _ghost_things("drawn", feet)
	var h = main.host.link.requests.history
	h.undos.clear()
	h.redos.clear()
	main.build.choose("materials:planks")
	for i in 10:
		await process_frame
	var r = main.net.request(load("res://src/shared/net/protocol.gd").PLAN, ["line", feet + Vector3i(1, 0, -6), feet + Vector3i(4, 0, -6), 2, 1, false, 0])
	for i in 30:
		await process_frame
	print("undo: wall drawn %s, held %s" % [r.value, main.host.player.held()])
	var bar = main.hud.build_bar
	if mode in ["undone", "redone"]:
		bar._undo.pressed.emit()
		for i in 20:
			await process_frame
	if mode == "redone":
		bar._redo.pressed.emit()
		for i in 20:
			await process_frame
	print("undo: %s, %d ghost cells, can undo %d, redo %d" % [mode, main.plans.cells.size(), main.build.undos, main.build.redos])


## What the blueprint needs on the palette (the building UX's PR 5): over the ghosts of
## _ghost_things, a ghost wall of cut stone 6 long and 3 high with only 10 in the bag (short),
## and the table taken out of the bag (needed, none: dimmed).
func _need_wall(feet: Vector3i) -> void:
	await _ghost_things("drawn", feet)
	var hp = main.host.player
	hp.inventory.remove("tools:table", hp.inventory.count("tools:table"))
	hp.inventory.remove("materials:cut_stone", hp.inventory.count("materials:cut_stone"))
	hp.inventory.add("materials:cut_stone", 10)
	for i in 10:
		await process_frame
	main.build.choose("materials:cut_stone")
	for i in 10:
		await process_frame
	var r = main.net.request(load("res://src/shared/net/protocol.gd").PLAN, ["line", feet + Vector3i(1, 0, -6), feet + Vector3i(6, 0, -6), 3, 1, false, 0])
	await _wait_ms(1200)
	print("need: wall drawn %s, need %s, palette %s" % [r.value, main.build.need(), main.build.palette().slice(0, 6)])


## Replacing the material (the building UX's PR 8): stroke `s` along the room's brick wall
## sent with planks in hand ("marked": the wall's blocks become ghosts of planks); "built":
## then its two lower rows swapped for planks, as the action button does (Plans.build), the
## top row still a ghost.
func _replace_wall(mode: String, s: Dictionary) -> void:
	# The stroke's boxes of the shot before (kept on, see build_mode) off.
	main.controls._cursor_clock = 0.0
	main.cursor.show_boxes([], [])
	var r = main.net.request(load("res://src/shared/net/protocol.gd").PLAN, [s.plan, s.first, s.last, 3, 1, false, 0,
		false, true])
	await _wait_ms(1200)
	var plans = main.session.plans
	if mode == "built":
		var block := Mat.index("materials:planks")
		for c: Vector3i in plans.cells.keys():
			if c.y < s.first.y + 2:
				main.session.actions.build_cell(c, block, plans.forms.get(c, 0))
				plans.cells.erase(c)
				plans.changed.emit([c], "")
		await _wait_ms(1200)
	print("replace: %s, sent %s, %d ghost cells" % [mode, r.value, plans.cells.size()])


func _ghost_things(mode: String, feet: Vector3i) -> void:
	var sp = main.session.placed
	var plans = main.session.plans
	var acts = main.session.actions
	var hp = main.host.player
	for e: Dictionary in sp.things.duplicate():
		if absi(e.cell.x - feet.x) < 14 and absi(e.cell.z - feet.z) < 14:
			sp._remove(e)
	plans.erase(acts, hp, plans.cells.keys())
	for t: Dictionary in plans.things.duplicate():
		plans.drop_thing(t)
	var bag := {"tools:table": 1, "tools:wooden_chair": 1, "tools:door": 1, "tools:window": 1, "materials:planks": 30}
	# Slots for them: the bag of a run of shots is full by now.
	for k in range(hp.inventory.slots.size() - bag.size() - 1, hp.inventory.slots.size()):
		hp.inventory.take_slot(k, 9999)
	for id: String in bag:
		hp.inventory.add(id, bag[id])
	hp.hands = ["materials:planks", ""]
	hp.active = 0
	var drawn: int = plans.draw(acts, hp, "line", feet + Vector3i(-7, 0, -4), feet + Vector3i(-1, 0, -4), 3)
	var view: int = main.props.view_turn()
	var set := [plans.put_thing(acts, hp, "tools:door", feet + Vector3i(-4, 0, -4), -1, false, 2),
		plans.put_thing(acts, hp, "tools:window", feet + Vector3i(-2, 1, -7), -1, false, 2),
		plans.put_thing(acts, hp, "tools:table", feet + Vector3i(-6, 0, -2), view),
		plans.put_thing(acts, hp, "tools:wooden_chair", feet + Vector3i(-3, 0, -2), view)]
	for i in 40:
		await process_frame
	print("ghosts: wall %d cells, things set %s, %s" % [drawn, set, plans.things.map(func(t: Dictionary) -> Array: return [t.item, t.cell, t.turn])])
	if mode in ["tapped", "turned", "dragged", "moved"]:
		# The ghost chair tapped once (taken off) or twice (turned); the ghost table held and
		# carried two cells east (held up, or let go: moved), as a player does.
		var t: Dictionary = main.plans.thing_at(feet + (Vector3i(-3, 0, -2) if mode in ["tapped", "turned"] else Vector3i(-6, 0, -2)))
		if t.is_empty():
			print("ghosts: no ghost thing there on the client's copy")
			return
		var on: Vector2 = main.view.screen_of(Placed.center({"item": t.item, "cell": t.cell, "turn": t.turn}))
		if mode != "dragged" and mode != "moved":
			for k in (2 if mode == "turned" else 1):
				_finger(true, on)
				await process_frame
				_finger(false, on)
				await process_frame
			await _wait_ms(main.build.DOUBLE_TAP_MS + 400)
		else:
			_finger(true, on)
			await _wait_ms(main.build.HOLD_MS + 200)
			var to: Vector3 = Vector3(t.cell + Vector3i(3, 0, 0)) + Vector3(0.5, 0.0, 0.5)
			var end: Vector2 = main.view.screen_of(to * CELL)
			for k in range(1, 9):
				_finger_move(on.lerp(end, k / 8.0))
				for i in 3:
					await process_frame
			for i in 10:
				await process_frame
			var held: Dictionary = main.controls.stroke
			print("ghosts: held %s, to %s, turn %s" % [held.get("moved"), held.get("to"), held.get("found_turn")])
			if mode == "dragged":
				return
			_finger(false, end)
		for i in 40:
			await process_frame
		print("ghosts: after %s: %s" % [mode, plans.things.map(func(g: Dictionary) -> Array: return [g.item, g.cell, g.turn])])
		return
	if mode != "built":
		return
	var built := 0
	for i in 80:
		hp.vitals.stamina = hp.vitals.MAX
		var done: Dictionary = plans.build(acts, hp)
		if not done.has("placed"):
			break
		built += 1
	for i in 40:
		await process_frame
	print("ghosts: built %d, %d cells and %d things left, door %s, window %s" % [built, plans.cells.size(), plans.things.size(),
		sp.at(feet + Vector3i(-4, 0, -4)), sp.at(feet + Vector3i(-2, 1, -7))])


## A finger on a touch screen moved to `pos` (a drag; the stroke follows its emulated mouse).
func _finger_move(pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = 0
	ev.position = pos
	ev.relative = pos - _finger_at
	Input.parse_input_event(ev)
	_finger_at = pos


## Lets go the finger (or the mouse) a shot held down (`press`, a copy held) without
## setting its thing down: the stroke is dropped first, and what it held up with it.
func _lift_finger() -> void:
	if main.controls.stroke.has("prop"):
		main.props.settle(main.controls.stroke.prop)
	main.controls.stroke = {}
	main.props.drop_new()
	main.cursor.show_boxes([], [])
	_finger(false, _finger_at, _finger_mouse)
	main.controls.mouse_pos = Vector2(-1, -1)
	for i in 3:
		await process_frame


## The nearest spot to `p` with level dry ground and no trees for 7 cells around.
func _hold(keys: Array, down: bool) -> void:
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		ev.pressed = down
		Input.parse_input_event(ev)
