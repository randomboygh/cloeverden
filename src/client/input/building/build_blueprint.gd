extends "res://src/client/input/building/build_need.gd"
## The build mode's strokes of the blueprint (see build_mode.gd): the cells a stroke of a
## line, a plane, a square or a cube takes and shows, a stroke replacing the material, and
## the tap that turns the ghost of a slope or stairs.

const PixelView := preload("res://src/client/common/pixel_view.gd")

## What a figure (show_stroke) or the copy held finds under it (_found_at) is looked for again this often at the most,
## in ms, while it stays.
const HELD_AGAIN_MS := 1000

## A stroke of replacing (`replacing`) pressed at `pos`: it begins at the block (or the
## ghost block, when nearer) under the finger and takes the box of the shape drawn from
## there (a plane for «выровнять»); none without a block in hand.
func _replace_stroke(button: int, pos: Vector2) -> Dictionary:
	if Mat.index(Items.get_item(chosen()).get("place", "")) < 0:
		game.character.nag("plan_block", "[choose_a_block_for_the]")
		return {}
	var hit: Dictionary = game.controls.pick(pos)
	var ghost: Variant = game.controls.ghost_at(pos)
	if hit.is_empty() and ghost == null:
		return {}
	var first: Vector3i = ghost if ghost != null else hit.cell
	return {"button": button, "dig": false, "pos": pos, "held": true, "pending": false,
		"plan": "plane" if kind == "flatten" else kind, "first": first, "last": first, "normal": Vector3i.UP, "from": pos}

## The cells stroke `s` of replacing would mark (Plans.replace, as the server finds them):
## the blocks built and the ghost blocks of another material in its box.
func replaced_cells(s: Dictionary) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var item := chosen()
	var block := Mat.index(Items.get_item(item).get("place", ""))
	var p: Vector3 = game.player.position
	for c in game.plans.with_legs(Plans.erase_box(s.plan, s.first, s.last, height, Vector2(p.x, p.z), thick)):
		var was: String = game.plans.planned_at(c)
		if was == item or Plans.is_mark(was) or Plans.is_earth(was) or was != "" and not Items.get_item(was).has("place"):
			continue
		if was != "" or game.plans.replaceable(game.actions, c, block):
			out.append(c)
	return out

## The ghost of a slope or stairs in the column at `cell` turned a quarter (Plans.turn_form), or its cell taken off.
func turn_slope(cell: Vector3i) -> void:
	game.net.request(Protocol.PLAN_TURN, [cell])

func take_slope(cell: Vector3i) -> void:
	game.net.request(Protocol.PLAN, ["line", cell, cell, 1, 1, true, 0, false, false, Plans.ONLY_BLOCKS, false, filter]).then(_erased)

func _erased(_n: Variant) -> void:
	Vibration.play(game, "lay")

## Whether stroke `s` is still a tap on the ghost of a slope or stairs (start_stroke): it
## began on one and the finger has not gone a little way (its first and last cells may
## still differ by one: the cell tapped and the one on the plane under it are found
## apart, Controls._run_stroke).
func _ghost_tap(s: Dictionary) -> bool:
	return s.has("ghost") and s.pos.distance_to(s.get("from", s.pos)) < _slop()

## How far a finger or the mouse goes before a press is a stroke and no longer a tap:
## DRAG_SHARE of the screen's shorter side.
func _slop() -> float:
	var screen: Vector2 = game.get_viewport().get_visible_rect().size
	return minf(screen.x, screen.y) * DRAG_SHARE

## The cell a stroke begins at on the cell `hit` (start_hit): the cell over the surface
## tapped (walls, floors and rooms stand on it, as the ghost taken off), the ground cell
## itself for flattening; walls begun on walls, built or ghost, begin at their foot
## (Plans.stroke_base).
func start_cell(hit: Dictionary) -> Vector3i:
	if stroke_kind() == "flatten" and not erasing:
		return hit.cell
	if erasing or replacing or stroke_kind() not in Plans.ON_BASE:
		return hit.cell + hit.normal
	return game.plans.stroke_base(game.actions, hit.cell, hit.normal)

## What a stroke begins on at screen point `pos` (`hit` the cell the view meets there): for
## walls the ghost blocks stand as blocks (a blueprint drawn over another one begins on its
## plane, start_cell).
func start_hit(pos: Vector2, hit: Dictionary) -> Dictionary:
	if erasing or replacing or stroke_kind() not in Plans.ON_BASE:
		return hit
	return game.controls.pick_planned(pos)

## The cells stroke `s` covers now: the shape, or the box the ghost goes off; none for a shape too big or not one of
## those what is chosen is drawn by.
func stroke_cells(s: Dictionary) -> Array[Vector3i]:
	var p: Vector3 = game.player.position
	if erasing or replacing:
		return Plans.erase_box(s.plan, s.first, s.last, stroke_height(), Vector2(p.x, p.z), thick, levels() and not replacing)
	var road := Plans.is_road(chosen())
	if road and s.plan not in Plans.ROADS or Plans.is_fence(chosen()) and s.plan not in FENCE_SHAPES:
		return []
	if road:
		# A road: one level, laid into the ground under it (Plans.road_cells).
		return Plans.shape(s.plan, s.first, s.last, 1, Vector2(p.x, p.z), thick)
	if Plans.is_fence(chosen()):
		# A fence: one segment high and thick (Plans.draw).
		return Plans.shape(s.plan, s.first, s.last, 1, Vector2(p.x, p.z), 1)
	return Plans.shape(s.plan, s.first, s.last, height, Vector2(p.x, p.z), thick, form_of(s.first, s.last))

## Shows what stroke `s` would do: the cells the ghost goes on light, those it cannot and
## those over a dip red, the ground a figure cuts away as it will be dug; the ghost to be taken off red; and the
## figure's size over it (_tell_size). Asked every frame under a finger: the same figure is worked out again only every
## HELD_AGAIN_MS (someone may dig or build there).
func show_stroke(s: Dictionary) -> void:
	if s.plan == "copy":
		_show_copy(s)
		return
	if _ghost_tap(s):
		# Pressed on the ghost of a slope or stairs: a tap there draws nothing.
		game.cursor.show_boxes([], [])
		return
	var of := [s.first, s.last, s.plan, stroke_height(), thick, form_of(s.first, s.last), chosen(), erasing, replacing, filter,
		levels(), Vector3i((game.player.position / Plans.CELL).floor())]
	var now := Time.get_ticks_msec()
	if s.get("shown_of") == of and now - int(s.shown_ms) < HELD_AGAIN_MS and game.cursor.shows_boxes():
		return
	s.shown_of = of
	s.shown_ms = now
	var cells := stroke_cells(s)
	if cells.is_empty():
		# Too big a shape: its corners red.
		game.cursor.show_boxes([], [s.first, s.last])
		_tell_size(s, [s.first, s.last + Vector3i(0, stroke_height() - 1, 0)], -1, true)
		return
	if replacing:
		# The box lit, the blocks to be replaced in it as the figure.
		var old := replaced_cells(s)
		game.cursor.show_boxes(old, [], cells)
		_tell_size(s, cells, old.size())
		return
	if erasing:
		# Only the blocks or only the things of the tab chosen are taken (only, in_tab).
		var only := only()
		var gone: Array[Vector3i] = []
		var figure := Plans.erase_box(s.plan, s.first, s.last, stroke_height(), Vector2(game.player.position.x,
			game.player.position.z), thick)
		var ys := Vector2i(figure[0].y, figure[-1].y) if not figure.is_empty() else Vector2i.ZERO
		for c in cells:
			var inside := c.y >= ys.x and c.y <= ys.y
			# Over and under the figure only the ghost of its earth goes (Plans.draw); in it
			# the blocks built are marked to be taken down (Plans.takes_down).
			if game.plans.has_cell(c) and (inside or Plans.is_earth(game.plans.planned_at(c))) \
					and Plans.erases(only, game.plans.planned_at(c)) \
					and (not Plans.is_fence(game.plans.planned_at(c)) or in_tab(game.plans.planned_at(c))) \
					or inside and only != Plans.ONLY_THINGS and game.plans.takes_down(game.actions, game.character, c):
				gone.append(c)
			if c.y == ys.x and only != Plans.ONLY_THINGS:
				# The legs of the figure whose lowest level it is, and the road in the ground under it (Plans.road_under).
				gone.append_array(game.plans.legs_under(c))
				for r: Vector3i in game.plans.road_under(game.actions, game.character, c):
					if not gone.has(r):
						gone.append(r)
		# The things set down in it go into the bag (Requests._take_things_in): their cells red.
		var box := {}
		for c in figure:
			box[c] = true
		var lo := Vector2i(mini(s.first.x, s.last.x) - Plans.MAX_THICK, mini(s.first.z, s.last.z) - Plans.MAX_THICK)
		var hi := Vector2i(maxi(s.first.x, s.last.x) + Plans.MAX_THICK, maxi(s.first.z, s.last.z) + Plans.MAX_THICK)
		for e: Dictionary in game.placed.near(lo, hi) + game.placed.lights if only != Plans.ONLY_BLOCKS else []:
			if Placed.is_grave(e) or Placed.is_lair(e) or Placed.is_wreck(e) or Placed.is_fire(e) and not Placed.is_hearth(e) or not in_tab(e.item):
				continue
			# Another's on land nobody claimed is taken only near (Placed.strangers).
			if game.land != null and game.land.strangers(e) and not game.actions.within_hand(game.player, game.placed.center(e)):
				continue
			var mine: Array[Vector3i] = [e.cell]
			if not Placed.is_light(e):
				mine = game.placed.cells_of(e)
			if mine.any(func(c: Vector3i) -> bool: return box.has(c)):
				gone.append_array(mine)
		# The frame is the figure's box, as high as set (the user's report, 2026-11-30: it
		# reached the earthwork's levels under it too and stood much taller).
		game.cursor.show_boxes([], gone, figure)
		if not figure.is_empty():
			_tell_size(s, figure)
		return
	if s.plan == "flatten":
		# The level the ground is brought to.
		game.cursor.show_boxes(cells, [])
		_tell_size(s, cells)
		return
	var sorted := _sorted(s, cells)
	var bad: Array[Vector3i] = []
	bad.assign(sorted.blocked + sorted.hanging)
	var good: Array[Vector3i] = []
	for c: Vector3i in sorted.fit:
		if not sorted.hanging.has(c):
			good.append(c)
	# Its legs and the soil a dip under it is filled with show as the figure does, the ground cut away as dug.
	for c: Vector3i in sorted.get("legs", []) + sorted.get("fill", []):
		good.append(c)
	var cut: Array = sorted.get("cut", [])
	game.cursor.show_boxes(good, bad, [], cut)
	_tell_size(s, cells, sorted.fit.size() + sorted.get("legs", []).size(), false, cut)

## Tells the size of the figure of stroke `s` (its cells or two corners `cells`) over it and the ground it cuts away,
## `cut`, its sides as they lie on the screen (Hud.show_stroke_size; the user's ask, 2026-12-22): how many of the block
## held it takes, `count` (below 0 not told), red past what the bag and the chests near hold over what the blueprint
## near needs already; the sides red when it is `too_big`.
func _tell_size(s: Dictionary, cells: Array, count := -1, too_big := false, cut: Array = []) -> void:
	var low: Vector3i = cells[0]
	var high: Vector3i = cells[0]
	for c: Vector3i in cells:
		low = low.min(c)
		high = high.max(c)
	var side := high - low + Vector3i.ONE
	var across := absf(PixelView.right.x) >= absf(PixelView.right.y)
	var sides := "%d×%d" % ([side.x, side.z] if across else [side.z, side.x])
	if s.plan != "flatten" and not Plans.is_road(chosen()) and not Plans.is_fence(chosen()):
		sides += "×%d" % side.y
	for c: Vector3i in cut:
		high = high.max(c)
	var id := chosen()
	var short: bool = not game.rules.free_build and int(_need.get(id, 0)) + count > have(id)
	game.hud.show_stroke_size(low, high, sides, too_big, id, count, short)

## The stroke ended: the server draws its ghost or takes it off; uneven ground is told.
func end_stroke(s: Dictionary) -> void:
	game.cursor.show_cells([], true)
	Press.end(self)
	if s.plan == "copy":
		_end_copy(s)
		return
	if _ghost_tap(s):
		# A tap on the ghost of a slope or stairs: nothing drawn, it is turned; after a hold its menu opens.
		game.cursor.show_boxes([], [])
		if Time.get_ticks_msec() - int(s.ms) >= HOLD_MS:
			game.hud.show_build_menu({"slope": s.ghost}, s.pos)
		else:
			turn_slope(s.ghost)
		return
	if replacing:
		if replaced_cells(s).is_empty():
			game.hud.toast("[nothing_to_replace_here_tap_a]")
		game.net.request(Protocol.PLAN, [s.plan, s.first, s.last, height, thick, false, 0, false, true]).then(_laid)
		return
	if not erasing and s.plan != "flatten":
		var cells := stroke_cells(s)
		if Plans.is_road(chosen()) and s.plan not in Plans.ROADS:
			game.character.nag("plan_road", "[a_road_is_drawn_as_a]")
			return
		if cells.is_empty():
			game.character.nag("plan_big", "[the_blueprint_is_too_big]")
			return
		var sorted := _sorted(s, cells)
		if not sorted.blocked.is_empty():
			game.hud.toast("[a_blueprint_cant_be_drawn]")
		elif not sorted.hanging.is_empty():
			game.hud.toast("[uneven_ground_nothing_under_the]")
	var args := [s.plan, s.first, s.last, stroke_height(), thick, erasing, form_of(s.first, s.last), levels()]
	if erasing:
		# The tab chosen keeps the eraser to the blocks, or to its things (Plans.draw `only`, `tab`).
		args.append_array([false, only(), false, filter])
	elif s.plan == "cube" and room_door():
		args.append_array([false, Plans.ONLY_ALL, true])
	game.net.request(Protocol.PLAN, args).then(_laid)

## A figure of the blueprint drawn, taken off or marked (Plans.draw: how many cells), or a
## ghost thing set in it (true): felt as a light tick (Vibration "lay").
func _laid(done: Variant) -> void:
	if done is bool and done or done is int and done > 0:
		Vibration.play(game, "lay")

## Whether a figure drawn cuts into a slope and stands on legs out of it (Plans.earthwork): the setting
## «Земля под фигурой» (Settings `build_level`, on unless set to as it is; the user's picks, 2026-11-26 and
## 2026-12-22).
func levels() -> bool:
	return int(game.settings.value("build_level", 0)) == 0

## Whether a room drawn gets the ghost of a door of the bag in its wall on the player's
## side (Plans.room_door): the setting «Дверь в комнате» (Settings `build_room_door`, off by
## default; backlog 2з item 3).
func room_door() -> bool:
	return bool(game.settings.value("build_room_door", false))

## The cells of stroke `s` sorted (Plans.sort) with its earthwork (Plans.earthwork):
## {"fit", "blocked", "hanging", "legs", "fill" (the soil under it), "cut" (the ground dug away)}.
func _sorted(s: Dictionary, cells: Array[Vector3i]) -> Dictionary:
	return _off_start(s, _sort_stroke(s, cells))


## `out` (_sort_stroke) of stroke `s` with what of it lies on the start's own land (Peace.keeps), where nothing is built
## nor dug, blocked: no legs, soil or cut there either.
func _off_start(s: Dictionary, out: Dictionary) -> Dictionary:
	var peace = game.land.peace if game.land != null else null
	# A thick wall goes past its corners (Plans.shape).
	var past := Vector3i(thick, 0, thick)
	if peace == null or not peace.keeps_any(s.first.min(s.last) - past, s.first.max(s.last) + past):
		return out
	out.blocked = out.blocked + out.fit.filter(peace.keeps)
	for part in ["fit", "legs", "fill", "cut"]:
		if out.has(part):
			out[part] = out[part].filter(func(c: Vector3i) -> bool: return not peace.keeps(c))
	return out


func _sort_stroke(s: Dictionary, cells: Array[Vector3i]) -> Dictionary:
	if Plans.is_road(chosen()):
		var p: Vector3 = game.player.position
		return game.plans.road_cells(game.actions, game.character, s.plan, s.first, s.last, thick, Vector2(p.x, p.z))
	var block := Mat.index(Items.get_item(chosen()).get("place", ""))
	var form := form_of(s.first, s.last)
	var work := {}
	if s.plan == "roof":
		# A roof rests on the walls under it (Plans.draw): no earthwork, nothing hangs.
		return game.plans.sort(game.actions, game.character, s.plan, s.first, cells, block, true).merged({"fill": []})
	if levels() and block >= 0:
		work = game.plans.earthwork(game.actions, game.character, s.plan, s.first, s.last, cells, form, block)
	var out: Dictionary = game.plans.sort(game.actions, game.character, s.plan, s.first, cells, block,
		Plans.hangs_by_shape(form), work)
	out.fill = work.get("fill", [])
	out.cut = work.get("cut", [])
	return out

# --- The copy of a building (the shape «copy», backlog 2з item 7) ----------------------------

## A stroke of the copy tool pressed at `pos` (start_stroke): with no copy taken it takes one off the box of
## columns drawn from the surface tapped; with one it lays it, its middle under the finger (paste_at).
func _copy_stroke(button: int, pos: Vector2) -> Dictionary:
	var hit: Dictionary = game.controls.pick(pos)
	if hit.is_empty() or ready_tab() and copied().is_empty():
		return {}
	var s := {"button": button, "dig": false, "pos": pos, "held": true, "pending": false, "plan": "copy",
		"first": hit.cell, "last": hit.cell, "normal": Vector3i.UP, "from": pos}
	if not copied().is_empty():
		s.paste = true
	return s

## The cell the lowest corner of the copy goes to laid at screen point `pos`: its middle over the cell the finger
## is on (on the surface; its lowest level in place of the top ground cell when it lay so, `sunk`); null for none.
## One with «down» blocks lies on water as on the ground, and they run down to the bed: a bridge held over the middle
## of its river went to the bottom (2026-12-22).
func paste_at(pos: Vector2) -> Variant:
	var copy := copy_turned()
	var hit: Dictionary = game.controls.pick(pos, false, not copy.get("down", []).is_empty())
	if hit.is_empty() or not copy.has("size"):
		return null
	var size: Vector3i = copy.size
	var c: Vector3i = hit.cell + (hit.normal if hit.normal != Vector3i.ZERO else Vector3i.UP)
	return c - Vector3i(size.x / 2, int(copy.sunk), size.z / 2)

## The copy chosen turned (copy_turned) laid at `at`: a ready blueprint's «down» blocks run down to the ground
## (Plans.founded), as the server lays it.
func laid_at(at: Vector3i) -> Dictionary:
	return Plans.founded(game.world, copy_turned(), at)

## Shows what stroke `s` of the shape «copy» does: the box taken, its ground lit; the copy laid as its ghost,
## the cells it cannot go on red.
func _show_copy(s: Dictionary) -> void:
	if not s.has("paste"):
		var cols: Array[Vector3i] = []
		if absi(s.last.x - s.first.x) < Plans.COPY_SIDE and absi(s.last.z - s.first.z) < Plans.COPY_SIDE:
			for x in range(mini(s.first.x, s.last.x), maxi(s.first.x, s.last.x) + 1):
				for z in range(mini(s.first.z, s.last.z), maxi(s.first.z, s.last.z) + 1):
					cols.append(Vector3i(x, s.first.y, z))
			game.cursor.show_sheets(cols, [])
		else:
			game.cursor.show_sheets([], [s.first, s.last])
		return
	var at: Variant = paste_at(s.pos)
	if at == null:
		game.plan_view.show_copy({}, null)
		game.cursor.show_boxes([], [])
		return
	# Drawn as its ghost (CopyGhost), the cells it cannot go on as boxes.
	var found := _found_at(s, at)
	game.plan_view.show_copy(found.copy, at, found.piles)
	game.cursor.show_boxes([], found.blocked)

## What stroke `s` holding the copy finds at `at`: {"copy": the copy turned (copy_turned), "piles": the blocks its
## «down» blocks run down by there (Plans.piles), "blocked": the cells it cannot go on (Plans.unfit)}. Kept in the
## stroke while the copy, its cell and the player's are the same, and looked for again every HELD_AGAIN_MS at the most
## (someone may dig or build there): a big one takes too long to go through each frame.
func _found_at(s: Dictionary, at: Vector3i) -> Dictionary:
	var copy := copy_turned()
	var me := Vector3i((game.player.position / Plans.CELL).floor())
	var now := Time.get_ticks_msec()
	var found: Dictionary = s.get("found", {})
	if found.is_empty() or not is_same(found.copy, copy) or found.at != at or found.me != me or now - found.ms > HELD_AGAIN_MS:
		var laid := laid_at(at)
		found = {"copy": copy, "at": at, "me": me, "ms": now, "piles": laid.blocks.slice(copy.blocks.size()),
			"blocked": game.plans.unfit(game.actions, game.character, at, laid)}
		s.found = found
	return found

## Stroke `s` of the shape «copy» ended: the copy taken (said by a toast), or the copy laid into the blueprint.
func _end_copy(s: Dictionary) -> void:
	game.cursor.show_boxes([], [])
	game.plan_view.show_copy({}, null)
	if not s.has("paste"):
		var got: Dictionary = Plans.capture(game.world, game.placed, game.plans, s.first, s.last)
		if got.get("big", false):
			game.character.nag("plan_big", "[the_copy_is_too_big]")
			return
		if got.is_empty():
			game.hud.toast("[nothing_built_here_to_copy]")
			return
		add_copy(got)
		game.hud.toast(Lang.line("[copied_blocks_and_things]", [got.blocks.size(), got.things.size()]))
		Vibration.play(game, "lay")
		return
	var at: Variant = paste_at(s.pos)
	if at == null:
		return
	var copy := copy_turned()
	if not _found_at(s, at).blocked.is_empty():
		game.hud.toast("[part_of_the_copy_does_not_fit]")
	if ready_tab():
		# A ready blueprint: the server builds it from its own record (Plans.lay_ready).
		game.net.request(Protocol.PLAN_BLUEPRINT, [at, ready_id, copy_turns, copy_mirror, ready_repeats, ready_swaps.duplicate(),
			ready_furnish, levels()]).then(_laid)
		return
	var args: Array = [at]
	args.append_array(Plans.pack(copy))
	args.append_array([levels(), int(copy.sunk) == 1])
	game.net.request(Protocol.PLAN_COPY, args).then(_laid)
