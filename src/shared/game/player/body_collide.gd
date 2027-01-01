extends "res://src/shared/game/player/body_trunks.gd"
## The body, part 3 (see body.gd): colliding with all of it (_collides), the ground's top,
## moving a step (_try_move: sliding along, round a trunk), ladders and climbing.

## The turn of the ladder the body with its feet at `at` (world units) is on (see
## WorldData.ladders), -1 for none: a ladder in the column under its middle, in the cell of
## the feet, or under them while the feet are less than `over` cells over the top of it.
func ladder_turn(at: Vector3, over := CLIMB_OVER) -> int:
	if world == null or world.ladders.is_empty():
		return -1
	var p := at / CELL
	var c := Vector3i(floori(p.x), floori(p.y + 0.001), floori(p.z))
	while not world.ladders.has(c):
		if p.y - c.y >= over:
			return -1
		c.y -= 1
	return world.ladders[c]


## True when the body with its feet at `at` (world units) is on a ladder: it does not fall
## there (Character._fall counts no fall from it).
func on_ladder(at: Vector3) -> bool:
	return ladder_turn(at) >= 0


## Whether the body at `p` (world units) is on a rope, down which it slides (WorldData.slides).
func slides_at(p: Vector3) -> bool:
	if world == null or world.slides.is_empty():
		return false
	var c := Vector3i((p / CELL + Vector3(0.0, 0.001, 0.0)).floor())
	return world.slides.has(c) or world.slides.has(c + Vector3i.DOWN)


## A step of the body at `p` (cells) on the ladder turned `turn`: no gravity, the stick
## toward the ladder (its back, where it leans) up and away from it down, the body drawn to
## the middle of the ladder's cell, clear of the edges of a hatch's hole and of a door's
## lintel; the stick more across it (CLIMB_SLANT) goes along the ladder, off it. Over its
## top the body goes onto the floor on the side pushed to, up out of the hole only till a
## step takes it there: away from the ladder only where it came up by it (_risen), else that
## way is down. From the floor over a hole (FLOOR_OVER) the stick away from the ladder takes
## the body down it. At the foot on solid ground the stick away walks off, and a jump lets go
## (LET_GO). Null when the body is not held by the ladder this step (it walks).
func _climb(p: Vector3, delta: float, turn: int, jump: bool) -> Variant:
	var back := Vector2([Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][turn])
	var dir := move_input.limit_length(1.0)
	var along := dir.dot(back)
	var side := dir - back * along
	var wish := clampf(climb, -1.0, 1.0) if is_finite(climb) else along
	if jump and not _jump_was:
		_let_go = LET_GO
		on_ground = true
		return null
	var climbs := side.length() <= absf(along) * CLIMB_SLANT
	var cell := Vector3i(floori(p.x), floori(p.y + 0.001), floori(p.z))
	var column := Vector2i(cell.x, cell.z)
	var came_up := _risen == column
	var down := climbs and wish < 0.0 and not came_up and _goes_down(p)
	if not down and ladder_turn(p * CELL) < 0:
		return null
	var over: bool = not world.ladders.has(cell)
	var onto := -INF
	if over and not climbs:
		onto = _floor_beside(cell, side.normalized())
	if over and (along > 0.0 or along < 0.0 and climbs and came_up):
		onto = maxf(onto, _floor_beside(cell, back * signf(along)))
	# On the ground it only climbs up, and onto a floor a step up or less it walks.
	if not down and (wish <= 0.0 or onto > -INF and onto <= p.y + STEP_UP) \
			and _collides(Vector3(p.x, p.y - STAND_PROBE, p.z)):
		return null
	climbing = true
	on_ground = true
	velocity_y = 0.0
	swimming = false
	water_depth = 0.0
	water_level = -INF
	jumped = false
	_jump_was = jump
	bumped = Vector3.INF
	if onto > -INF and not is_finite(climb):
		wish = dir.length() if onto > p.y + STEP_UP else 0.0
	if wish < 0.0:
		_risen = NO_COLUMN
	elif wish > 0.0 and not over:
		_risen = column
	var pace := SPEED * speed_scale * load_scale * 0.5
	if onto > -INF or over and along > 0.0:
		glide = dir * pace
	elif climbs:
		var off := Vector2(cell.x + 0.5 - p.x, cell.z + 0.5 - p.z)
		glide = off.limit_length(pace * maxf(absf(wish), absf(along)) * delta) / maxf(delta, 0.001)
	else:
		glide = side * pace
	p = _try_move(p, Vector3(glide.x * delta, 0.0, 0.0), -INF)
	p = _try_move(p, Vector3(0.0, 0.0, glide.y * delta), -INF)
	if wish != 0.0:
		var fast := SLIDE if wish < 0.0 and slides_at(p * CELL) else 1.0
		var ny := p.y + wish * CLIMB_SPEED * fast * speed_scale * load_scale * delta
		var q := Vector3(p.x, ny, p.z)
		if wish > 0.0 and ladder_turn(q * CELL) < 0:
			# The top: held at the most its highest segment reaches.
			var base := floorf(p.y + 0.001)
			var top := base if world.ladders.has(Vector3i(floori(p.x), int(base), floori(p.z))) else base - 1.0
			ny = maxf(p.y, minf(ny, top + 1.0 + CLIMB_OVER - 0.001))
			q.y = ny
		if not _collides(q):
			p.y = ny
		elif wish < 0.0:
			var ground := _ground_top(p, ny - LAND_EPS, p.y)
			if ground > -INF:
				p.y = ground
	return p


## Whether a ladder goes on down under the feet at `p` (cells), in the column of the body's
## middle, from the ground or the floor they are on: right under them or under a hole a cell
## deep (a hatch's), with room for the body in the middle of that column.
func _goes_down(p: Vector3) -> bool:
	var c := Vector3i(floori(p.x), floori(p.y + 0.001) - 1, floori(p.z))
	return (world.ladders.has(c) or world.ladders.has(c + Vector3i.DOWN)) \
		and not _collides(Vector3(c.x + 0.5, p.y - STAND_PROBE, c.z + 0.5))


## The top of the floor a body in cell `cell`, over the top of a ladder, gets out onto in the
## column beside it that `way`: no more than a step up from where the ladder still holds it,
## with room to stand there; -INF for none.
func _floor_beside(cell: Vector3i, way: Vector2) -> float:
	var q := Vector3(cell.x + 0.5 + way.x, cell.y, cell.z + 0.5 + way.y)
	q.y = _ground_top(q, cell.y - STEP_DOWN, cell.y + CLIMB_OVER + STEP_UP)
	return q.y if q.y > -INF and not _collides(q) else -INF


## Moves by `d` unless something is in the way. On the ground and in water the body follows
## ground rising a little (a slope, not a sheer step): a swimmer finds its feet on a bed
## that rises. In water, ground up to `reach` ahead sets _pull_up for a climb out.
func _try_move(p: Vector3, d: Vector3, reach: float) -> Vector3:
	if d == Vector3.ZERO:
		return p
	var np := p + d
	if not _collides(np):
		return np
	if on_ground or reach > p.y and velocity_y <= 0.0:
		var top := _ground_top(np, p.y, p.y + STEP_UP)
		if top > p.y:
			var up := Vector3(np.x, top, np.z)
			if not _collides(up) and not _collides(Vector3(p.x, top, p.z)):
				return up
	if reach > p.y:
		var top := _ground_top(np, p.y, reach)
		if top > p.y and not _collides(Vector3(np.x, top, np.z)):
			_pull_up = maxf(_pull_up, top - p.y)
	var around := _round_trunk(p, np)
	if around != p:
		return around
	var slid := _line_up(p, d)
	if slid != p:
		return slid
	bumped = np * CELL
	return _up_to(p, d)


## How many halvings _up_to takes to find where a step stopped by a wall meets it.
const UP_TO_HALVINGS := 5


## The body at `p` moved by `d` toward a wall that stops it: as far as it goes before the wall (within 1/32 of the
## step), not left where the step began, up to a step (~0.13 cells at a run) short of it. Left short, a body in a
## narrow cave shaft stood under the shaft's roof by a hair and bumped its head jumping onto the ledge beside (the
## user's report, 2026-12-05).
func _up_to(p: Vector3, d: Vector3) -> Vector3:
	var lo := 0.0
	var hi := 1.0
	for i in UP_TO_HALVINGS:
		var mid := (lo + hi) * 0.5
		if _collides(p + d * mid):
			hi = mid
		else:
			lo = mid
	return p + d * lo


## The body at `p` stopped moving by `d` along one axis: moved sideways toward the middle
## of its column, by as much as `d`, when there the way on is open (a door, a gap of one
## cell between trunks or blocks); `p` otherwise. Not back against the way the body goes across (`glide`): walking
## on a slant into the corner of a block it slides along the block's side round the corner, where pulled back to the
## middle of its column it undid the other step and stood still at the corner.
func _line_up(p: Vector3, d: Vector3) -> Vector3:
	var along_x := d.x != 0.0
	var side := p.z if along_x else p.x
	var off := floorf(side) + 0.5 - side
	if is_zero_approx(off) or absf(off) > ASSIST:
		return p
	var across := glide.y if along_x else glide.x
	var ahead := glide.x if along_x else glide.y
	if across * off < 0.0 and absf(across) > absf(ahead) * CROSS_KEEP:
		return p
	var lined := p + (Vector3(0.0, 0.0, off) if along_x else Vector3(off, 0.0, 0.0))
	if _collides(lined + d):
		return p
	var shift := signf(off) * minf(absf(off), d.length())
	var slid := p + (Vector3(0.0, 0.0, shift) if along_x else Vector3(shift, 0.0, 0.0))
	return p if _collides(slid) else slid


## True if the body with its feet at `at` (world units) stands on something: a hair
## lower it would be inside it (Character._fall asks it of where the client says it is).
## A chunk not made yet under any part of it holds the body up without being ground:
## that is not standing.
func standing(at: Vector3) -> bool:
	var p := at / CELL
	for z in [floori(p.z - HALF_DEPTH), floori(p.z + HALF_DEPTH)]:
		for x in [floori(p.x - HALF_WIDTH), floori(p.x + HALF_WIDTH)]:
			if world.chunk_at(x, z) == null:
				return false
	return _collides(Vector3(p.x, p.y - STAND_PROBE, p.z))


## The top of the ground the body with its feet at `at` (world units) would stand on, between heights `lo` and `hi`
## (world units); -INF for none there (TapWalk's way to what was tapped, on a probe body).
func ground_between(at: Vector3, lo: float, hi: float) -> float:
	var top := _ground_top(at / CELL, lo / CELL, hi / CELL)
	return top * CELL if top > -INF else -INF


## True if the body standing at `at` (world units) would be inside something solid. Coming from `from` (world
## units), a trunk's foot it was in already holds it only where it would be deeper in (a tree grown round it, a trunk
## narrowing up it came down beside, _trunk_touched). Nothing holds a body walking through everything (noclip).
func blocked(at: Vector3, from := Vector3.INF) -> bool:
	if noclip:
		return false
	if not Plants.SOLID.is_empty():
		_find_posts(at / CELL, false)
	_from = from / CELL
	var out := _collides(at / CELL)
	_from = Vector3.INF
	return out


func _collides(p: Vector3, tall := HEIGHT) -> bool:
	_soft = _on_slope(p)
	var x0 := floori(p.x - HALF_WIDTH)
	var x1 := floori(p.x + HALF_WIDTH)
	var z0 := floori(p.z - HALF_DEPTH)
	var z1 := floori(p.z + HALF_DEPTH)
	var y0 := floori(p.y + 0.001)
	var y1 := floori(p.y + tall)
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var f := _footprint(x, z, p)
				if not world.blocks_part(x, y, z, f.position.x, f.end.x, f.position.y, f.end.y):
					continue
				# A sloping cell only blocks below its surface under the feet, which may
				# lie below the cell where the slope goes on down.
				if p.y + 0.001 < y + _cell_top(x, y, z, p):
					return true
	# A snowdrift holds up the feet over its foot (a body above it or in a cave under it
	# is not in it).
	var drift := _drift(p)
	if drift.x != INF and p.y + 0.001 < drift.y and p.y > drift.x - 1.0:
		return true
	if TreeLooks.hold_most > 0.0 and not world.trees.is_empty() and _trunk_touched(p):
		return true
	if not world.tree_pieces.is_empty() and _piece_touched(p):
		return true
	if _posts.is_empty():
		return false
	var plant := _post_touched(p, 0.0)
	return not plant.is_empty() and plant[1] != _in_plant


## The body at `p` stopped moving to `np` by the foot of a trunk (_trunk_near) and nothing else: moved round it
## instead, to a hair off its edge the nearest way from `np` (it slides along the trunk, not catching on it), when that
## is no farther than the step and nothing stops it there; `p` otherwise.
func _round_trunk(p: Vector3, np: Vector3) -> Vector3:
	if TreeLooks.hold_most <= 0.0 or world.trees.is_empty():
		return p
	var at := np
	# A second trunk beside the first may take the step's end in turn.
	for k in 2:
		var near := _trunk_near(at)
		if near.is_empty():
			break
		var q := _off_ring(near[1], Vector2(at.x, at.z))
		at = Vector3(q.x, at.y, q.y)
	if at == np or Vector2(at.x - p.x, at.z - p.z).length() > Vector2(np.x - p.x, np.z - p.z).length() * 1.5 + 0.001:
		return p
	return p if _collides(at) else at


## The body at `p` (cells), come down in a step beside a trunk that narrows up or leans (a step keeps the rings of the
## height it began at, so it falls past the trunk's side, not onto it), inside the rings at its height now and not
## where the step began: put a hair off that ring's edge, when that is within CONE_PUSH and nothing stops it there, so
## it slides down the trunk's side; `p` otherwise.
func _off_cone(p: Vector3) -> Vector3:
	var at := p
	for t: Array in _trunks:
		if at.y + 0.001 >= t[3] or at.y + HEIGHT <= t[2]:
			continue
		var q := Vector2(at.x, at.z)
		var now := _trunk_depth(t, q, at.y)
		if now.x >= 1.0 or _trunk_depth(t, Vector2(_from.x, _from.z), _from.y).x < 1.0:
			continue
		q = _off_ring(Vector3(now.y, now.z, now.w), q)
		at = Vector3(q.x, at.y, q.y)
	if at == p or Vector2(at.x - p.x, at.z - p.z).length() > CONE_PUSH or _collides(at):
		return p
	return at


## Height of the highest ground the feet at `p` would stand on, among surfaces between
## `lo` and `hi` (a stump's cut, the bark of a piece lying in the woods and a snowdrift
## among them, _trunk_top, _lying_top, _drift); -INF when there is none.
func _ground_top(p: Vector3, lo: float, hi: float) -> float:
	_soft = _on_slope(p)
	var best := maxf(_trunk_top(p, lo, hi), _lying_top(p, lo, hi))
	for y in range(floori(lo), floori(hi) + 1):
		for z in range(floori(p.z - HALF_DEPTH), floori(p.z + HALF_DEPTH) + 1):
			for x in range(floori(p.x - HALF_WIDTH), floori(p.x + HALF_WIDTH) + 1):
				var f := _footprint(x, z, p)
				if not world.ground_part(x, y, z, f.position.x, f.end.x, f.position.y, f.end.y):
					continue
				var top := y + _cell_top(x, y, z, p)
				if top >= lo - 0.001 and top <= hi + 0.001:
					best = maxf(best, top)
	var drift := _drift(p)
	if drift.x != INF and drift.y >= lo - 0.001 and drift.y <= hi + 0.001:
		best = maxf(best, drift.y)
	return best
