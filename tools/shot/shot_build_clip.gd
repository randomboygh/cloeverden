extends "res://tools/shot/shot_menus.gd"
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
## "look" {hair, hair_colour, face, on_face}: a new look at the mirror near (Protocol.MIRROR_LOOKS);
## "leave": out of the build mode.
func _build_act(act: Array, i: int) -> bool:
	var first := i == int(act[0])
	var what := str(act[2])
	var b = main.build
	if first and what != "raise" and what != "finger":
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
				main.host.player.inventory.add(act[3], 1)
				print("light ", act[3], ": ", main.net.request(Protocol.LIGHT_PUT, [act[3], clip_feet + at, main.world.size_y, 0,
					int(act[5]) if act.size() > 5 else 0]))
			"look":
				_change_look(act[3])
			"leave":
				b.leave()
			_:
				return false
		return true
	match what:
		"finger":
			_draw_finger(act, i)
		"raise":
			_raise(int(act[3]), i)
		"shape", "ready", "copy", "turn", "mirror", "repeats", "light", "look", "leave":
			pass
		_:
			return false
	return true


## The shape `kind` chosen on the build panel, with block `opts.block`, a roof's kind `opts.roof`, `opts.height` levels.
func _choose_shape(kind: String, opts: Dictionary) -> void:
	var b = main.build
	b.set_copying(false)
	if opts.has("block"):
		var hp = main.host.player
		if hp.inventory.count(opts.block) == 0:
			hp.inventory.add(opts.block, 40)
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
	var keys: Array = act[3]
	var from: Array = keys[0]
	var to: Array = keys[0]
	for k: Array in keys:
		if int(k[0]) <= i:
			from = k
			to = k
		else:
			to = k
			break
	var along := 0.0
	if int(to[0]) > int(from[0]):
		along = smoothstep(float(from[0]), float(to[0]), float(i))
	var off := Vector3(from[1], from[2], from[3]).lerp(Vector3(to[1], to[2], to[3]), along)
	var at: Vector2 = main.view.screen_of((Vector3(clip_feet) + off) * CELL)
	if i == int(act[0]):
		_finger(true, at)
	elif i >= int(act[1]):
		_finger(false, at)
	else:
		_finger_move(at)
	# The copy held is meshed a few columns a frame: whole at once.
	main.plan_view.finish_copy()


## `n` cells and things of the blueprint near built in this frame, the first by the build button (Controls.build_step:
## the hands' swing), the others by the server the same way (Plans.build); then the land's meshes brought up to it.
func _raise(n: int, _i: int) -> void:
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


## Look `wanted` asked of the mirror nearest the player, a dye of the new hair colour put in the bag for it.
func _change_look(wanted: Dictionary) -> void:
	var hp = main.host.player
	if wanted.has("hair_colour"):
		hp.inventory.add(Looks.hair_dye(int(wanted.hair_colour)), 1)
	var near: Dictionary = {}
	for e: Dictionary in main.session.placed.things:
		if Placed.is_mirror(e) and (near.is_empty() or main.session.placed.center(e).distance_to(hp.position) \
				< main.session.placed.center(near).distance_to(hp.position)):
			near = e
	if not near.is_empty():
		var looks: Dictionary = hp.looks.duplicate()
		looks.merge(wanted, true)
		print("look: ", main.net.request(Protocol.MIRROR_LOOKS, [near.cell, looks]))
