extends "res://src/client/input/building/build_carry.gd"
## The build mode: building is done here only (thread «Сделать отдельный режим
## строительства», 2026-11-06). It is entered from the bag with a block or a part of a
## house chosen (InventoryWindow's «Строить», or a block's slot on the hotbar), and the
## hotbar turns into the palette of what the bag holds to build with (BuildBar; its tabs
## «Блоки» / «Стройка» / «Мебель» / «Свет» / «Декор», BuildPalette.FILTERS). The hand in use holds what is chosen on the
## palette, the other hand keeps what it held (a torch stays lit). A stroke on the world
## draws the blueprint's shape (Plans.KINDS: line, plane, square, cube; walls `height`
## levels high and `thick` cells thick) with the block chosen, or takes the ghost off
## the box of the shape (`erasing`); the action button pressed once (`auto`) builds the
## whole blueprint near the player cell by cell and lets go after the last one (or when
## the bag has no block left for it). A tap on a part of a house set down takes it back
## into the bag: they are taken only here. A thing that moves (Placed.movable: a station,
## a chest, furniture, a sign) is taken up into the air by a finger or the mouse held on
## it, carried to another place and set down there as it is let go; a double tap turns
## it a quarter, and the next of its kind is set down turned so (`kept_turns`) while the
## bag holds one; a single tap takes it once the double tap's time is over. A thing new from the bag
## shows at once where the finger or the mouse presses, follows it while held, and is set
## down where it is let go (the user's picks, 2026-11-26), turned as Placed.put_spot finds
## best (a door in the plane of its wall, furniture with its back to one). It is aimed
## right under the finger, raised only a little over the surface (Props.LIFT; the lift over
## the finger was taken off, user 2026-11-26); a short buzz tells it is taken up
## (Vibration "lift").
## A slope or stairs drawn in one column rise away from the player; a double tap on the
## ghost of one turns it (Plans.turn_form; the panel has no turn button since 2026-11-26,
## the key Y still turns the next ones). Leaving gives the hands back what they held before.
## `game` is the Main node.
##
## The code is a chain of parts, each calling only itself and the parts before it:
## build_palette.gd (constants, shared state, the palette, shapes and forms, undo) ←
## build_need.gd (what the blueprint needs, `auto`) ← build_blueprint.gd (the strokes of
## the blueprint) ← build_aim.gd (where a thing is aimed, taps on things) ←
## build_carry.gd (things carried, turned by a second finger, set down) ← this file
## (leaving, update, the start of a stroke). Callers preload this file.


## The shade of the blocks or the things set down the tab chosen leaves alone (only: DIM, the
## user's asks, 2026-12-10, 2026-12-20), [blocks, things]; the global `build_dim` of world.gdshader is
## set only when it changes.
var _dim := Vector2.ONE

func _show_dim() -> void:
	var o := only() if on else Plans.ONLY_ALL
	var dim := Vector2(DIM, 1.0) if o == Plans.ONLY_THINGS else (Vector2(1.0, DIM) if o == Plans.ONLY_BLOCKS else Vector2.ONE)
	if dim != _dim:
		_dim = dim
		RenderingServer.global_shader_parameter_set("build_dim", dim)

## A thing dragged is set down, one new from the bag held up goes.
func _left() -> void:
	picking = false
	copy_on = false
	game.plan_view.show_copy({}, null)
	replacing = false
	_take_waiting()
	_ghost_wait = {}
	game.props.drop_new()
	if not dragged.is_empty():
		game.props.settle(dragged)
		dragged = {}

## Runs the auto build for a frame; called while playing.
func update(delta: float) -> void:
	_show_dim()
	if game.plan_view.copy_held() and not game.controls.holding_copy():
		# The copy held goes with the finger that held it.
		game.plan_view.show_copy({}, null)
	if copying():
		# Meshed from the moment it is chosen or turned, so that it shows as the finger comes down.
		game.plan_view.prepare_copy(copy_turned())
	if not _tap_wait.is_empty() and Time.get_ticks_msec() - int(_tap_wait.ms) > DOUBLE_TAP_MS:
		_take_waiting()
	for id: String in kept_turns.keys():
		if game.character.count(id) <= 0:
			kept_turns.erase(id)
	if game.props.holding_new() and not game.controls.dragging().has("put"):
		# A thing new from the bag held up with no stroke on it any more goes.
		game.cursor.show_boxes([], [])
		game.props.drop_new()
	if not _dragged_ghost.is_empty() and not is_same(game.controls.dragging().get("ghost_thing"), _dragged_ghost):
		game.cursor.show_boxes([], [])
		game.plan_view.settle_ghost(_dragged_ghost)
		_dragged_ghost = {}
	if not dragged.is_empty() and not is_same(game.controls.dragging().get("prop"), dragged):
		# Held up with no finger or button on it any more (its stroke went another way):
		# it drops back where it stands, never left hanging in the air.
		game.cursor.show_boxes([], [])
		game.props.settle(dragged)
		dragged = {}
	_count_need(delta)
	if not on or not auto:
		return
	_check_clock -= delta
	if _check_clock <= 0.0:
		_check_clock = CHECK_TIME
		if game.plans.cell_count() == game.farm.marks() and game.plans.no_things():
			if game.plans.more_out_of_sight():
				return
			auto = false
			game.hud.toast("[blueprint_built]")
			changed.emit()
			return
		# With «Создавать недостающие блоки» on, what the blueprint lacks goes into the craft
		# queue at once, and the work waits for it while the queue makes it.
		if makes_lacking() and _lacking_asked == 0 and not lacking().is_empty():
			make_lacking()
		if not _has_blocks():
			if _waits_for_lacking():
				return
			auto = false
			game.character.nag("no_block", "[no_blocks_in_the_bag_or_chests]" if not makes_lacking()
				else "[nothing_the_blueprint_lacks_can_be_made]")
			changed.emit()
			return
	game.controls.build_step()

## A tap at screen point `pos` (mouse `button`): a part of a house there is taken back
## into the bag; else a stroke of the blueprint begins (the dictionary Controls keeps
## while it is held, {} for none): from the ground cell tapped for a plane or a box (a
## floor takes the place of the top ground cell), from the cell over it for the walls.
func start_stroke(button: int, pos: Vector2) -> Dictionary:
	if picking:
		pick_at(pos)
		return {}
	if replacing:
		return _replace_stroke(button, pos)
	if copying() and not erasing:
		# The shape «copy»: a box taken, or the copy laid (build_blueprint).
		return _copy_stroke(button, pos)
	# The tab chosen (only, in_tab): under «blocks» the things set down and the ghost things
	# are left alone, under a things' tab the blocks (a cracked one is not mended) and the
	# things of the other tabs.
	var only := only()
	var target: Dictionary = game.controls.placed_at(pos) if only != Plans.ONLY_BLOCKS else {}
	if target.has("prop") and not in_tab(target.prop.item):
		target = {}
	var item := Items.get_item(chosen())
	if target.has("prop") and not erasing and item.get("ladder", false) and Placed.is_ladder(target.prop):
		# A ladder tapped with a ladder goes on up from its top.
		var top: Vector3i = target.prop.cell
		while game.world.has_ladder(top + Vector3i.UP):
			top += Vector3i.UP
		game.net.request(Protocol.PROP_PUT_AT, [chosen(), top + Vector3i.UP])
		return {}
	if target.has("prop") and not erasing and item.get("door", false) and item.get("fence", false) \
			and Placed.is_fence(target.prop):
		# A wicket or a gate tapped onto a fence takes the place of its segments.
		game.net.request(Protocol.PROP_PUT_AT, [chosen(), target.prop.cell])
		return {}
	if target.has("prop") and not Placed.is_light(target.prop) and Items.is_interior(target.prop.item) \
			and not erasing and beside_kind(target.prop):
		# A thing one cell big tapped with one of its kind in the hand: the next is set down
		# beside it (held, it hangs in the air there), not the one standing taken; once the
		# bag holds none of them a tap takes them back.
		var near: Dictionary = target.prop
		return {"button": button, "dig": false, "pos": pos, "held": true, "pending": false, "put": chosen(),
			"from": pos, "ms": Time.get_ticks_msec(), "up": false, "aim": _beside(near, pos), "face": -1,
			"turn": kept_turns.get(chosen(), game.props.view_turn()), "kept": kept_turns.has(chosen()),
			"spot": null, "shown": null}
	if target.has("prop") and Placed.is_light(target.prop) and not erasing:
		# A light (a torch, a candle) set down is handled as furniture: held, it is carried to
		# another cell with its flame; a double tap turns it; a single tap takes it.
		var lit: Dictionary = target.prop
		if not _tap_wait.is_empty() and _tap_wait.cell == lit.cell:
			_tap_wait = {}
			turn_thing(lit)
			return {}
		_take_waiting()
		return {"button": button, "dig": false, "pos": pos, "held": true, "pending": false, "prop": lit,
			"from": pos, "ms": Time.get_ticks_msec(), "moved": false, "to": null, "corner": null,
			"turn": int(lit.get("turn", 0)), "shown": null, "grab": Vector3i.ZERO}
	if target.has("prop") and not Placed.is_light(target.prop) and Items.is_interior(target.prop.item):
		var e: Dictionary = target.prop
		if not Placed.movable(e):
			take(e.cell)
			return {}
		if not _tap_wait.is_empty() and _tap_wait.cell == e.cell:
			# The second tap of a double tap.
			_tap_wait = {}
			turn_thing(e)
			return {}
		_take_waiting()
		return {"button": button, "dig": false, "pos": pos, "held": true, "pending": false, "prop": e,
			"from": pos, "ms": Time.get_ticks_msec(), "moved": false, "to": null, "corner": null,
			"turn": int(e.get("turn", 0)), "shown": null, "grab": _grab(e, pos), "aim": e.cell, "face": -1}
	var ghost_thing: Dictionary = {} if erasing or only == Plans.ONLY_BLOCKS else game.controls.ghost_thing_at(pos)
	if not ghost_thing.is_empty() and not in_tab(ghost_thing.item):
		ghost_thing = {}
	if not ghost_thing.is_empty():
		# A ghost thing of the blueprint is handled as a thing set down: held, it is carried
		# (PLAN_THING_MOVE); a double tap turns it; a single tap takes it off the blueprint.
		if not _tap_wait.is_empty() and _tap_wait.cell == ghost_thing.cell and _tap_wait.get("ghost", false):
			_tap_wait = {}
			turn_ghost(ghost_thing)
			return {}
		_take_waiting()
		return {"button": button, "dig": false, "pos": pos, "held": true, "pending": false, "ghost_thing": ghost_thing,
			"from": pos, "ms": Time.get_ticks_msec(), "moved": false, "to": null, "turn": int(ghost_thing.turn),
			"shown": null, "grab": _grab(ghost_thing, pos), "aim": ghost_thing.cell, "face": -1}
	var hit: Dictionary = game.controls.pick(pos)
	if not erasing and only != Plans.ONLY_THINGS and not hit.is_empty() and game.world.is_cracked(hit.cell.x, hit.cell.y, hit.cell.z):
		# A cracked block (building decay) tapped is mended, free, with a swing of the tool
		# in the hand (decision 6A); once whole, a tap on it builds on as ever.
		game.controls.mend(hit.cell)
		return {}
	if not Plans.drawn_with(chosen()) and not erasing:
		# A thing shows at once over the place pressed (on a touch screen over the finger,
		# _aimed), follows the finger while held, and is set down where it is let go (drag,
		# release); a tap sets it down there at once. An empty hand (the last one set down)
		# does nothing.
		# A light (the «Свет» tab) is carried and set down as a thing is (build_carry).
		if item.get("prop", "none") == "none" and not Placed.is_light_item(chosen()):
			return {}
		var aimed := _aimed(pos, _by_blueprint(chosen()), chosen())
		if aimed.is_empty():
			return {}
		# A light: on a wall or under the ceiling as aimed (light_aim); any other thing as _aim.
		var at: Array = light_aim(aimed, chosen())
		return {"button": button, "dig": false, "pos": pos, "held": true, "pending": false, "put": chosen(),
			"from": pos, "ms": Time.get_ticks_msec(), "up": false, "aim": at[0], "face": face_of(aimed), "hang": at[1],
			"turn": kept_turns.get(chosen(), game.props.view_turn()), "kept": kept_turns.has(chosen()),
			"spot": null, "shown": null}
	# The ghost under the finger, when it is nearer than the cell tapped: where a stroke that
	# erases begins; the ghost of a slope or stairs tapped twice is turned.
	var ghost: Variant = game.controls.ghost_at(pos)
	var on_slope: bool = not erasing and ghost != null and game.plans.formed_at(ghost)
	if on_slope and _second_ghost_tap(ghost):
		game.net.request(Protocol.PLAN_TURN, [ghost])
		return {}
	if hit.is_empty() and not on_slope:
		return {}
	var at := start_hit(pos, hit)
	var first: Vector3i = ghost if erasing and ghost != null or at.is_empty() else start_cell(at)
	var s := {"button": button, "dig": false, "pos": pos, "held": true, "pending": false, "plan": stroke_kind(),
		"first": first, "last": first, "normal": Vector3i.UP, "from": pos}
	if on_slope:
		# Let go where it was pressed, it was a tap on the ghost: nothing is drawn, and a
		# second tap soon turns it (end_stroke).
		s.ghost = ghost
	return s
