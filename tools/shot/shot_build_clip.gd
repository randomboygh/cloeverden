extends "res://tools/shot/shot_company.gd"
## What the player builds through the frames of a clip (its `acts`, tools/shot.gd): a finger drawing on the world,
## the build mode's shapes, ready blueprints and copies chosen, turned and laid, the blueprint built several
## blocks a frame (a time-lapse), lights hung and put out, a new look at a mirror. All of it goes through the game's own
## input and requests, as a player's does. A part of tools/shot.gd (its chain of parts is told there).

const Protocol := preload("res://src/shared/net/protocol.gd")

## The cell the player's feet were in at the clip's first frame: the acts' cells are told off it, so a walk
## does not move them.
var clip_feet := Vector3i.ZERO


## Does act `act` [first, last, what, ...] of a clip at frame `i`; false when it is not one of these:
## "finger" [[frame, x, y, z], ...]: a finger goes down at the first frame, moves (eased) through those points off
## `clip_feet` in cells and lifts at the last frame: a stroke of the build mode, a copy or a blueprint held and laid;
## "shape" kind, {roof, block, height}: the build mode's shape (Plans.KINDS, "roof" of kind 1 shed, 2 gable, 3 hipped);
## "ready" id, {repeats, swaps, furnish}: a ready blueprint (Blueprints) taken under the finger;
## "copy": the copy tool with nothing taken yet, so the finger draws the box it copies;
## "turn", "mirror": what is held turned a quarter, mirrored; "repeats" n: a ready blueprint's middle n times;
## "raise" n: n cells of the blueprint near built a frame, the materials free (a time-lapse of the build button);
## "light" item, [x, y, z], hang: a light of the bag set down there (hung as Placed.HANG_* says);
## "tap" [x, y, z]: the thing set down there tapped (a seat sat on, a door opened or shut);
## "look" {hair, hair_colour, face, on_face}: a new look at the mirror near (Protocol.MIRROR_LOOKS);
## "go" [[frame, x, z], ...]: the player walks (eased) through those points off `clip_feet` in cells, with the shot
## key `walk` 0; "face" [[frame, way], ...]: the player standing turns to those ways (SpriteSheet.COMPASS), a mirror's
## picture with them; "leave": out of the build mode.
func _build_act(act: Array, i: int) -> bool:
	var first := i == int(act[0])
	var what := str(act[2])
	# Words other acts share with these (_clip_act): a beast that goes, the player turned to one side.
	if what in ["go", "face"] and not act[3] is Array or what == "turn" and act.size() > 3:
		return false
	var b = main.build
	if first and not what in ["raise", "finger", "go", "face", "look"]:
		match what:
			"shape":
				_choose_shape(act[3], act[4] if act.size() > 4 else {})
			"ready":
				_choose_ready(act[3], act[4] if act.size() > 4 else {})
			"copy":
				b._copies_read = true
				b.copies = []
				b.set_copying(true)
				b.set_copy_tab("")
				b.select_again()
			"turn":
				b.turn_copy()
			"mirror":
				b.mirror_copy()
			"repeats":
				b.ready_repeats = int(act[3])
				b.changed.emit()
			"light":
				var at := Vector3i(act[4][0], act[4][1], act[4][2])
				# The shots stop the clock that lights the fires and the lights set down (_prepare).
				main.effects.flicker_clock = maxf(main.effects.flicker_clock, 0.0)
				_told(act, main.net.request(Protocol.LIGHT_PUT, [act[3], clip_feet + at, main.world.size_y, 0,
					int(act[5]) if act.size() > 5 else 0]))
			"tap":
				var thing: Dictionary = main.placed.at(clip_feet + Vector3i(act[3][0], act[3][1], act[3][2]))
				if thing.is_empty() or not main.gathering.gather({"prop": thing}):
					print("nothing tapped: ", act)
				_before_draw(_hold_view)
			"leave":
				b.leave()
			_:
				return false
		return true
	match what:
		"finger":
			_draw_finger(act, i)
		"raise":
			_raise(int(act[3]))
		"go":
			_go(act, i)
		"face":
			for step: Array in act[3]:
				if i == int(step[0]):
					main.player.facing = step[1]
			_before_draw(_finish_figure)
		"look":
			if first:
				_change_look(act[3])
			_before_draw(_finish_figure)
		"shape", "ready", "copy", "turn", "mirror", "repeats", "light", "tap", "leave":
			pass
		_:
			return false
	return true


## The build mode's staging, then what a player sets into it by hand (`set_in` [[item, [x, y, z]], ...]: doors and
## windows into the walls `flights` built, furniture, cells off the feet), and the bag filled with what the clip's
## acts take from it: before the clip, so the client's copy of the bag has them when they are chosen.
func _build_and_farm(shot: Dictionary) -> void:
	await super(shot)
	var wanted := []
	for act: Array in shot.get("acts", []):
		wanted += _taken_by(act, shot)
	var feet := Vector3i((main.player.position / CELL).floor())
	for t: Array in shot.get("set_in", []):
		_into_bag([[t[0], 1]])
		if not main.session.placed.put_at(main.host.player, t[0], feet + Vector3i(t[1][0], t[1][1], t[1][2]),
				main.world.size_y, int(t[2]) if t.size() > 2 else -1):
			print("not set in: ", t)
	if shot.has("set_in"):
		_take_cut_out()
	_into_bag(wanted)
	if not wanted.is_empty():
		_room_in_bag(wanted, 4)
	if shot.has("stand_on"):
		# `stand_on` [x, y, z]: the player put there, cells off the feet, on what was built (a porch over a slope).
		main.player.position = (Vector3(feet) + Vector3(0.5 + float(shot.stand_on[0]), float(shot.stand_on[1]), 0.5 + float(shot.stand_on[2]))) * CELL
	if shot.has("set_in") or not wanted.is_empty():
		for i in 30:
			await process_frame
	if shot.has("set_in") or shot.has("flights"):
		# The doors' and windows' holes in the walls and what was built, whole before the first frame.
		_catch_up()
	if not wanted.is_empty() and main.build.on:
		# What was new in the bag went into the hand and turned the panel to its tab: a things' tab shades every
		# block (BuildPalette.only).
		main.build.set_filter("blocks")


## The blocks that doors and windows took out of their walls picked up: a player at work does it, but only three cells
## around, and the rest would lie in the openings behind the glass.
func _take_cut_out() -> void:
	for e: Dictionary in main.session.placed.things:
		for off: Vector3i in e.get("cut", {}):
			var cell: Vector3i = e.cell + off
			var key := WorldData.chunk_key(cell.x, cell.z)
			var lying: Array = main.world.drops.get(key, [])
			for i in range(lying.size() - 1, -1, -1):
				if Vector3i((lying[i][1] / CELL + Vector3.UP * 0.1).floor()) == cell:
					main.world.take_drop(key, i)
			main.session.actions.drops_changed.emit(key)


## What act `act` of `shot` takes from the bag, [[item, count], ...].
func _taken_by(act: Array, shot: Dictionary) -> Array:
	var out := []
	match str(act[2]):
		"shape":
			if act.size() > 4 and act[4].has("block"):
				out.append([act[4].block, 40])
		"light":
			out.append([act[3], 1])
		"look":
			if act[3].has("hair_colour"):
				out.append([Looks.hair_dye(int(act[3].hair_colour)), 1])
		"copy":
			for t: Array in shot.get("set_in", []):
				out.append([t[0], 1])
		"ready":
			var furnish: bool = act.size() > 4 and act[4].get("furnish", false)
			for t: Array in Blueprints.cells(Blueprints.get_record(act[3]), Blueprints.MOST_REPEATS, {}, furnish).things:
				out.append([t[0], 1])
	return out


## Things `wanted` [[item, count], ...] (added up) put into the bag, its last slots emptied for them when it is full.
func _into_bag(wanted: Array) -> void:
	var inv = main.host.player.inventory
	var counts := {}
	for st: Array in wanted:
		counts[st[0]] = int(counts.get(st[0], 0)) + int(st[1])
	var last: int = inv.slots.size() - 1
	for id: String in counts:
		while inv.count(id) < counts[id] and last >= 0:
			if inv.add(id, counts[id] - inv.count(id)) == 0:
				if inv.slots[last] != null and not counts.has(inv.slots[last][0]):
					inv.take_slot(last, 9999)
				last -= 1


## At least `n` slots of the bag empty, none of `wanted`'s: the earth dug under a building would fall at the feet from
## a full bag.
func _room_in_bag(wanted: Array, n: int) -> void:
	var inv = main.host.player.inventory
	var kept := wanted.map(func(st: Array) -> String: return st[0])
	var free: int = inv.slots.count(null)
	for i in range(inv.slots.size() - 1, -1, -1):
		if free >= n:
			return
		if inv.slots[i] != null and not inv.slots[i][0] in kept:
			inv.take_slot(i, 9999)
			free += 1


## Where path `keys` [[frame, a point's numbers...], ...] is at frame `i`, eased from point to point.
static func _on_path(keys: Array, i: int) -> Array:
	var from: Array = keys[0]
	var to: Array = keys[0]
	for k: Array in keys:
		to = k
		if int(k[0]) > i:
			break
		from = k
	var along := smoothstep(float(from[0]), float(to[0]), float(i)) if int(to[0]) > int(from[0]) else 1.0
	var out := []
	for n in range(1, from.size()):
		out.append(lerpf(float(from[n]), float(to[n]), along))
	return out


## The walker of the clip (shot key `walk`) pushed to where path act `act` has it in the next frame.
func _go(act: Array, i: int) -> void:
	if main.bot == null:
		return
	if i >= int(act[1]):
		main.bot.way = Vector2.ZERO
		return
	var at: Array = _on_path(act[3], i + 1)
	var goal := Vector2(clip_feet.x + 0.5 + at[0], clip_feet.z + 0.5 + at[1])
	var here := Vector2(main.player.position.x, main.player.position.z) / CELL
	main.bot.way = ((goal - here) / maxf(root.get_process_delta_time(), 0.001) / main.player.body.SPEED).limit_length(1.0)


## The shape `kind` chosen on the build panel, with block `opts.block`, a roof's kind `opts.roof`, `opts.height` levels.
func _choose_shape(kind: String, opts: Dictionary) -> void:
	var b = main.build
	b.set_copying(false)
	if opts.has("block"):
		b.choose(opts.block)
	b.set_kind(kind)
	b.roof_kind = int(opts.get("roof", b.roof_kind))
	if opts.has("height"):
		b.set_height(int(opts.height))
	b.changed.emit()


## Ready blueprint `id` chosen under its tab, as the copy tool's panel does it.
func _choose_ready(id: String, opts: Dictionary) -> void:
	var b = main.build
	var r := Blueprints.get_record(id)
	b._copies_read = true
	b.copies = []
	b.set_copying(true)
	b.set_copy_tab(r.kind)
	b.choose_ready(r.id)
	b.ready_repeats = int(opts.get("repeats", 1))
	b.ready_swaps = opts.get("swaps", {})
	b.ready_furnish = opts.get("furnish", false)
	b.changed.emit()


## The finger of act `act` at frame `i`: down at the first frame, on its way, up at the last.
func _draw_finger(act: Array, i: int) -> void:
	var off: Array = _on_path(act[3], i)
	var at: Vector2 = main.view.screen_of((Vector3(clip_feet) + Vector3(off[0], off[1], off[2])) * CELL)
	if i == int(act[0]):
		_finger(true, at)
	elif i >= int(act[1]):
		var s: Dictionary = main.controls.stroke
		if s.get("plan", "") == "copy" and not s.has("paste"):
			# The box of what is copied stays through this frame, the copy's ghost comes with the finger of the next.
			_before_draw(main.build.show_stroke.bind(s))
		_finger(false, at)
	else:
		_finger_move(at)
	# Done in this frame, not at the start of the next.
	Input.flush_buffered_events()
	_before_draw(_finish_ghosts)


## The copy held and the blueprint just laid, meshed a few columns a frame and hidden till then, whole at once and
## shown: else a frame with neither stands between the two.
func _finish_ghosts() -> void:
	main.plan_view.finish_copy()
	main.plan_view.finish_blueprint()
	if main.controls.stroke.get("paste", false):
		main.build.show_stroke(main.controls.stroke)


## The camera at the point it holds (shot key `cam_hold`): one who sits down takes it along at once.
func _hold_view() -> void:
	if main.view.free_at.is_finite():
		main.view.cam_target = PixelView.screen_plane(main.view.free_at)
		main.view.update(0.0)
		# What moves this late is told to the renderer in the next frame else.
		main.view.camera.force_update_transform()
		main.player.sprite.force_update_transform()


## Calls `what` once right before this frame is drawn, all that moves in it having moved.
func _before_draw(what: Callable) -> void:
	if not RenderingServer.frame_pre_draw.is_connected(what):
		RenderingServer.frame_pre_draw.connect(what, CONNECT_ONE_SHOT)


## `n` cells and things of the blueprint near built in this frame, the first by the build button (Controls.build_step:
## the hands' swing), the others by the server the same way (Plans.build); then the land's meshes brought up to it.
func _raise(n: int) -> void:
	var hp = main.host.player
	var rules = main.session.actions.rules
	var was: bool = rules.free_build
	rules.free_build = true
	hp.vitals.stamina = hp.vitals.MAX
	for t: Dictionary in main.session.plans.things:
		if hp.inventory.count(t.item) == 0:
			hp.inventory.add(t.item, 1)
	for k in n:
		if k == 0:
			main.controls.cooldown = 0.0
			main.controls.build_step()
		else:
			main.session.plans.build(main.session.actions, hp)
	rules.free_build = was
	_catch_up()


## The chunks changed in this frame meshed now, and the blueprint's ghost: the streamer's budget is of real
## time, a clip's frames take longer than the game's.
func _catch_up() -> void:
	for key: Vector2i in main.chunks.dirty_chunks.keys():
		main.chunks.build_chunk(key)
	while not main.chunks.paint_queue.is_empty():
		main.chunks._paint(main.chunks._next_paint())
	main.plan_view.finish_blueprint()


## Look `wanted` asked of the mirror nearest the player.
func _change_look(wanted: Dictionary) -> void:
	var hp = main.host.player
	var near: Dictionary = {}
	for e: Dictionary in main.session.placed.things:
		if Placed.is_mirror(e) and (near.is_empty() or main.session.placed.center(e).distance_to(hp.position) \
				< main.session.placed.center(near).distance_to(hp.position)):
			near = e
	if not near.is_empty():
		var looks: Dictionary = hp.looks.duplicate()
		looks.merge(wanted, true)
		_told(["look", wanted], main.net.request(Protocol.MIRROR_LOOKS, [near.cell, looks]))


## The figure's new sheet, drawn a part a frame (seconds of a clip), whole at once, in the mirror too.
func _finish_figure() -> void:
	while main.player.dressing():
		main.player.build_step()
	main.wall_mirrors._process(0.0)


## Says that the server refused what act `act` asked (its `reply`; over the loop it is in at once).
func _told(act: Array, reply) -> void:
	if not (reply.done and reply.value is bool and reply.value):
		print("refused: ", act, " ", reply.value if reply.done else "no reply")
