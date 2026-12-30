extends "res://src/client/input/building/build_blueprint.gd"
## Where the build mode aims a thing (see build_mode.gd): the cell under the finger and
## the face pressed, a thing set down beside one of its kind, where a thing is grabbed,
## the tap that turns a thing, the eraser's that takes it, the hold that opens its menu.

## How many cells over the cell tapped a light under the ceiling looks for its ceiling (light_aim).
const CEILING_REACH := 8
## The panel's «Под потолок» (set_hang_up): a light that may hang from a ceiling, tapped on a floor,
## hangs from the ceiling over it (light_aim).
var hang_up := false

## What a thing new from the bag is aimed at for a finger or the mouse at screen point
## `pos` (VoxelRaycast.cast's hit): the place right under it (user 2026-11-26: no lift over
## the finger). With `planned` the blueprint's ghost blocks are met as blocks
## (Controls.pick_planned: a ghost thing goes onto, against or into them). A thing `id` that hangs on walls is aimed past
## the cells of the crowns, at the trunk seen under them (Controls.pick): it hung on them in the air before the trunk.
func _aimed(pos: Vector2, planned := false, id := "") -> Dictionary:
	var past_leaves := id != "" and (Placed.hangs_back(id) or Placed.hangs_on(id, 1))
	return game.controls.pick_planned(pos, past_leaves) if planned else game.controls.pick(pos, past_leaves)

## Whether thing `id` new from the bag goes into the blueprint as a ghost thing, built after
## its blocks (Plans.put_thing): the setting «Вещи из сумки» (Settings `build_things`, by the
## blueprint unless set to at once; the user's picks, 2026-11-26, 1А, 2А), for a thing with a
## model of its own (Props.ghostly; a campfire too, user 2026-11-27; a light is set down at once, a tile of the floor too:
## it goes into a floor already built).
func _by_blueprint(id: String) -> bool:
	return int(game.settings.value("build_things", 0)) == 0 and Props.ghostly(id) and Placed.rest_of(id) != Placed.ON_FLOOR

## The side (Placed.SIDES index) the face of hit `hit` (VoxelRaycast.cast) looks toward: a
## wall's face, which a door or a window set into it lies along (Placed.plane_turn); -1 for
## a top or a bottom.
static func face_of(hit: Dictionary) -> int:
	var n: Vector3i = hit.get("normal", Vector3i.UP)
	return Placed.SIDES.find(n) if n.y == 0 else -1

## How light `id` set down at a tap on hit `hit` (VoxelRaycast.cast) hangs (backlog 2з item 4,
## Placed.hang_of): on the side of a wall tapped, on that wall; on the underside of a ceiling, from
## it; else (or when its item does not hang so, Placed.hangs_on) it stands, HANG_NONE.
static func hang_of_hit(hit: Dictionary, id: String) -> int:
	if hit.is_empty() or not Placed.is_light_item(id):
		return Placed.HANG_NONE
	var n: Vector3i = hit.get("normal", Vector3i.UP)
	var hang := Placed.HANG_NONE
	if n == Vector3i.DOWN:
		hang = Placed.HANG_CEILING
	elif n.y == 0:
		hang = Placed.SIDES.find(-n) + 1
	return hang if Placed.hangs_on(id, hang) else Placed.HANG_NONE


## Whether light `id` in the hand goes under the ceiling (the panel's «Под потолок», hang_up; the
## camera never shows a ceiling's underside, user 2026-12-20): it may hang so; one that only hangs always does.
func hangs_up(id: String) -> bool:
	return (hang_up or Placed.hangs_only(id)) and Placed.hangs_on(id, Placed.HANG_CEILING)


## Where light `id` set down at a tap on hit `hit` goes and how it hangs: [cell, hang]. On the side of a
## wall it hangs on it (hang_of_hit); with «Под потолок» on (hangs_up) a tap on a floor hangs it from the
## ceiling over that cell, in the air cell under the first solid one within CEILING_REACH; else as tapped.
func light_aim(hit: Dictionary, id: String) -> Array:
	var aim := _aim(hit, Items.get_item(id))
	var hang := hang_of_hit(hit, id)
	if hang == Placed.HANG_NONE and hangs_up(id):
		for up in range(0, CEILING_REACH):
			var c := aim + Vector3i(0, up, 0)
			if game.world.is_solid(c.x, c.y + 1, c.z):
				return [c, Placed.HANG_CEILING] if not game.world.is_solid(c.x, c.y, c.z) else [aim, hang]
	return [aim, hang]


## Sets whether lights go under the ceiling (the panel's switch, hangs_up).
func set_hang_up(on: bool) -> void:
	hang_up = on
	changed.emit()


## The cell of thing `e` under screen point `pos`, from its north-west cell (the thing
## dragged keeps it under the finger).
func _grab(e: Dictionary, pos: Vector2) -> Vector3i:
	var n := Placed.size_of(e.item)
	var on_it: Variant = game.controls.on_plane(pos, e.cell, Vector3i.UP)
	if on_it == null:
		return Vector3i.ZERO
	var d: Vector3i = on_it - e.cell
	return Vector3i(clampi(d.x, 0, n - 1), 0, clampi(d.z, 0, n - 1))

## The cell a thing new from the bag is set down at on the cell `hit` (VoxelRaycast.cast)
## of item record `item`: a door or a window into the side of a wall tapped; on the top of
## a floor it stands on it, never cut into it; a hatch into the floor or the ceiling of
## blocks tapped; else the cell over the face tapped.
func _aim(hit: Dictionary, item: Dictionary) -> Vector3i:
	var cell: Vector3i = hit.cell
	var built: bool = not game.world.is_natural(cell.x, cell.y, cell.z)
	var into_wall: bool = Items.cuts_wall(item) and not item.get("hatch", false) \
		and hit.normal.y == 0 and built
	var into_floor: bool = item.get("hatch", false) and hit.normal.y != 0 and built
	return cell if into_wall or into_floor else cell + hit.normal

## Ghost thing `t` of the blueprint turned where it stands (a tap on it): a quarter,
## a door, a window or a hatch the other way round (Plans.move_thing).
func turn_ghost(t: Dictionary) -> void:
	var turned := (int(t.turn) + (2 if Placed.is_opening(t.item) else 1)) % 4
	if not Placed.is_opening(t.item):
		kept_turns[t.item] = turned
	game.net.request(Protocol.PLAN_THING_MOVE, [t.key, t.cell, turned, -1])

## Thing `e` turned a quarter where it stands (a tap on it), and the next of its
## kind set down turned so while the bag holds one (kept_turns); a door, a window or a
## hatch turned the other way round in its wall, its front to the other side.
func turn_thing(e: Dictionary) -> void:
	if Placed.is_opening(e.item):
		game.net.request(Protocol.PROP_MOVE, [e.key, e.cell, (int(e.get("turn", 0)) + 2) % 4])
		return
	var turned := (int(e.get("turn", 0)) + 1) % 4
	kept_turns[e.item] = turned
	game.net.request(Protocol.PROP_MOVE, [e.key, e.cell, turned])

## Ghost thing `t` taken off the blueprint.
func take_ghost(t: Dictionary) -> void:
	game.net.request(Protocol.PLAN_THING_TAKE, [t.key])

## «Переставить» of the menu of `what` ({"prop"} or {"ghost_thing"}): the next press on the world takes it up there and then.
func move_next(what: Dictionary) -> void:
	_to_move = what
	game.hud.toast("[press_where_to_put_it]")

## The stroke of a press at `pos` that carries the thing of `move_next`, already in the air; {} when it is gone.
func _carry_next(button: int, pos: Vector2) -> Dictionary:
	var what := _to_move
	_to_move = {}
	var ghost: bool = what.has("ghost_thing")
	var t: Dictionary = what.ghost_thing if ghost else what.prop
	if not (is_same(game.plans.thing_at(t.key), t) if ghost else game.placed.stands(t)):
		return {}
	var s := _held_stroke(button, pos, what, Vector3i.ZERO)
	s.ms = 0
	s.led = true
	return s

## The stroke of a press at `pos` on `what`, {"prop": a thing or a light set down} or {"ghost_thing": one of the blueprint},
## taken `grab` off its corner: held or led away it is carried (drag), let go before that it is turned, let go where it
## was pressed after a hold its menu opens (_rested).
func _held_stroke(button: int, pos: Vector2, what: Dictionary, grab: Vector3i) -> Dictionary:
	var t: Dictionary = what.get("prop", what.get("ghost_thing"))
	var s := {"button": button, "dig": false, "pos": pos, "held": true, "pending": false, "from": pos, "ms": Time.get_ticks_msec(),
		"moved": false, "led": false, "to": null, "corner": null, "turn": int(t.get("turn", 0)), "shown": null, "grab": grab,
		"aim": t.cell, "face": -1}
	s.merge(what)
	Press.begin(self, pos)
	return s

## Whether stroke `s` was let go where it was pressed after a hold, the thing not turned by a second finger: its menu opens
## (BuildMenu) in place of a move.
func _rested(s: Dictionary) -> bool:
	var t: Dictionary = s.get("prop", s.get("ghost_thing"))
	if s.led or int(s.turn) != int(t.get("turn", 0)) and not Placed.is_opening(t.item):
		return false
	game.hud.show_build_menu({"prop": t} if s.has("prop") else {"ghost_thing": t}, s.pos)
	return true

## The thing named `cell` (Placed.key_at) back into the bag (Protocol.PROP_TAKE); taken, its slot is chosen
## on the palette (WorkMode._on_bag_changed).
func take(cell: Vector3i) -> void:
	game.net.request(Protocol.PROP_TAKE, [cell])

## Whether a tap on thing `e` sets the next of its kind down beside it: it is one cell big
## and the hand holds one of its kind. A tile of the floor is turned: the next goes onto the floor beside it.
func beside_kind(e: Dictionary) -> bool:
	return e.item == chosen() and Placed.size_of(e.item) == 1 and not Placed.is_tile(e) and game.character.count(e.item) > 0

## The cell beside thing `e` (one cell big) the finger at `pos` points to: the cell under the
## finger when it is not the thing's own, else the cell past the face of the thing the
## finger's ray goes in by.
func _beside(e: Dictionary, pos: Vector2) -> Vector3i:
	var hit: Dictionary = game.controls.pick(pos)
	if not hit.is_empty():
		var aim := _aim(hit, Items.get_item(chosen()))
		if aim != e.cell and game.placed.at(aim).is_empty():
			return aim
	var ray: Array = game.controls.ray(pos)
	return e.cell + face_in(Vector3(e.cell), ray[0], ray[1])

## The face of the unit cube at `corner` a ray from `from` along `dir` goes in by, as the
## step out of it (up when it misses).
static func face_in(corner: Vector3, from: Vector3, dir: Vector3) -> Vector3i:
	var enter := -INF
	var face := Vector3i.UP
	for axis in 3:
		if absf(dir[axis]) < 0.000001:
			continue
		var t0 := (corner[axis] - from[axis]) / dir[axis]
		var t1 := (corner[axis] + 1.0 - from[axis]) / dir[axis]
		var near := minf(t0, t1)
		if near > enter:
			enter = near
			var step := Vector3i.ZERO
			step[axis] = -1 if dir[axis] > 0.0 else 1
			face = step
	return face

## Whether stroke `s` takes its thing up into the air now: held HOLD_MS, or gone DRAG_SHARE
## of the screen.
func _lift_due(s: Dictionary) -> bool:
	if s.pos.distance_to(s.from) >= _slop():
		s.led = true
	var due: bool = s.get("led", false) or Time.get_ticks_msec() - int(s.ms) >= HOLD_MS
	if due:
		Press.end(self)
	return due
