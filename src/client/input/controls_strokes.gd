extends "res://src/client/input/controls_acts.gd"
## The controls' part (Controls) with the strokes: a finger or the mouse led over the world digs, builds or paints.

const Territory := preload("res://src/shared/game/people/territory.gd")

## Touch indices now on the screen.
var fingers := {}


## The build mode's stroke on a thing now (a thing set down, "prop", one new from the bag,
## "put", or a ghost thing of the blueprint, "ghost_thing"; held, BuildMode.drag, or let go
## and not yet released), {} for none.
func dragging() -> Dictionary:
	return stroke if _thing_stroke(stroke) else {}


## Whether the stroke now holds the copy of a building or a ready blueprint (BuildMode._copy_stroke).
func holding_copy() -> bool:
	return stroke.has("paste")


## Where on the screen a stroke of a blueprint's figure is led now, null with none (StrokeSize).
func figure_point() -> Variant:
	return stroke.pos if stroke.has("plan") else null


## Whether stroke `s` is the build mode's on a thing (see dragging).
static func _thing_stroke(s: Dictionary) -> bool:
	return s.has("prop") or s.has("put") or s.has("ghost_thing")


## A stroke of the hand with mouse `button` from screen point `pos`: digging (and all a tap
## on a cell does, `dig`) or placing; a digging one keeps to cell `at` when given (a bush), tapped on its `face`.
func _start_stroke(button: int, pos: Vector2, dig: bool, at: Variant = null, face := Vector3i.UP) -> void:
	stroke = {"button": button, "dig": dig, "pos": pos, "held": true, "pending": true, "normal": null,
		"first": Vector3i.ZERO, "last": Vector3i.ZERO, "axis": -1}
	if at is Vector3i:
		stroke.at = at
		stroke.face = face
	if cooldown <= 0.0:
		_run_stroke()


## A stroke of painting the land (Land.painting): the first square tapped says whether
## the stroke paints (not the player's land yet) or clears (theirs); each square the
## finger then goes over is painted or cleared alike.
func _start_paint(button: int, pos: Vector2) -> void:
	var hit := pick(pos)
	if _on_post_square(pos, hit):
		# One's own post or anything in its first square: ends painting.
		game.land.toggle_painting(false)
		return
	if hit.is_empty():
		return
	var sq := Territory.square_of(hit.cell)
	var claim: Dictionary = game.land.claim_of(sq)
	stroke = {"button": button, "dig": false, "pos": pos, "held": true, "pending": false, "paint": not game.land.own(claim),
		"square": sq}
	game.land.paint(sq, stroke.paint)


func _run_stroke() -> void:
	stroke.pending = false
	if stroke.has("plan"):
		var on: Variant = _on_plane(stroke.pos, stroke.first, Vector3i.UP)
		if on != null:
			stroke.last = on
		return
	if stroke.has("paint"):
		var hit := pick(stroke.pos)
		if not hit.is_empty():
			var sq := Territory.square_of(hit.cell)
			if sq != stroke.square:
				stroke.square = sq
				game.land.paint(sq, stroke.paint)
		return
	if stroke.dig:
		# A rod casts or pulls once a tap, however long it is held.
		if stroke.get("once", false):
			return
		var hit := {}
		if stroke.has("at"):
			hit = {"cell": stroke.at, "normal": stroke.face}
		else:
			# A finger held on goes on with what it began: a drink does not turn into digging the bed once the thirst is
			# gone, nor digging into a drink.
			hit = pick_work(stroke.pos, stroke.get("water", true))
			if not stroke.has("water"):
				stroke.water = hit.has("water")
			elif stroke.water and not hit.has("water"):
				return
		var beast: Variant = shot_at(stroke.pos)
		if beast == null:
			beast = fish_aim.cell_at(stroke.pos)
		if beast != null:
			hit = {"cell": beast, "normal": Vector3i.UP}
		if not hit.is_empty():
			dig_at(hit.cell, hit.normal)
			stroke.once = Tools.can_fish(tool_record()) or Tools.casts_net(tool_record())
		return
	if stroke.normal == null:
		var hit := pick(stroke.pos)
		if hit.is_empty():
			return
		var normal: Vector3i = hit.normal
		var cell: Vector3i = hit.cell + normal
		stroke.normal = normal
		stroke.first = cell
		stroke.last = cell
		place_at(cell, normal)
		return
	var on: Variant = _on_plane(stroke.pos, stroke.last, stroke.normal)
	if on == null:
		return
	var to: Vector3i = _on_line(on)
	# A finger moves faster than a cell a frame: every cell on the way gets the brush.
	var from: Vector3i = stroke.last
	var steps: int = maxi(maxi(absi(to.x - from.x), absi(to.y - from.y)), absi(to.z - from.z))
	for i in range(1, steps + 1):
		var cell := Vector3i((Vector3(from) + Vector3(to - from) * (float(i) / steps)).round())
		stroke.last = cell
		place_at(cell, stroke.normal)


## Drops the stroke held, if any (the build mode coming or going).
func cancel_stroke() -> void:
	stroke = {}
	press.drop()
	if game.cursor != null:
		game.cursor.show_cells([], true)


## The fingers on the world are let go of with what they do: a card has come over the game and hears of their lifts from now
## on (Hud._let_go).
func let_go() -> void:
	fingers.clear()
	gestures.forget()
	shield.lower()
	cancel_stroke()
