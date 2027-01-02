extends "res://src/shared/game/player/body_collide.gd"
## The body, part 4 (see body.gd): afloat in a vessel: the hull on the water, sailing with the
## wind, rowing, running into things.

## True when a vessel under the body at `at` (world units) floats: open water, not
## frozen, under the whole hull (`hull`, pointing `heading`), at one level.
func floats(at: Vector3) -> bool:
	return is_finite(_hull_surface(at / CELL))


## The hull points last made (_hull_points) and the hull and way they are of.
var _points_of := Vector4.INF
var _points: PackedVector2Array = []


## The points of the hull (`hull`) pointing `way` (radians, 0 south), round its middle in
## cells (x east, y south): rows across it at most HULL_STEP apart from the stern to the
## bow, each at most HULL_STEP between its points, narrowing along the bow.
func _hull_points(way: float) -> PackedVector2Array:
	var key := Vector4(hull.x, hull.y, hull.z, way)
	if key == _points_of:
		return _points
	_points_of = key
	_points.clear()
	var ahead := Vector2(sin(way), cos(way))
	var across := Vector2(ahead.y, -ahead.x)
	var rows := maxi(1, ceili(2.0 * hull.y / HULL_STEP))
	for i in rows + 1:
		var along := lerpf(-hull.y, hull.y, float(i) / rows)
		var wide := hull.x
		if hull.z > 0.0 and along > hull.y - hull.z:
			wide *= clampf((hull.y - along) / hull.z, 0.0, 1.0)
		var n := ceili(2.0 * wide / HULL_STEP)
		for k in n + 1:
			var side := lerpf(-wide, wide, float(k) / n) if n > 0 else 0.0
			_points.append(ahead * along + across * side)
	return _points


## The water surface under the whole hull of a vessel at `p` (cells) pointing `way`
## (radians; NAN for `heading`), INF where some of it is not on open water at the level of
## its middle's.
func _hull_surface(p: Vector3, way := NAN) -> float:
	if world.frozen_at(floori(p.x), floori(p.z)):
		return INF
	# The surface is looked for from a little under the feet (on the deck, DECK under it):
	# water flush with the top of its cell (the sea's level, WorldCells.water_top) has
	# only air above the surface.
	var probe := Vector3(p.x, p.y + DECK - 0.05, p.z)
	var surface := _water_surface(probe)
	if surface == -INF:
		return INF
	for c: Vector2 in _hull_points(heading if is_nan(way) else way):
		var s := _water_surface(probe + Vector3(c.x, 0.0, c.y))
		if absf(s - surface) > 0.01 or world.frozen_at(floori(p.x + c.x), floori(p.z + c.y)):
			return INF
	return surface


## How far the hull (`hull`, pointing `way`) reaches from its middle along `dir` (of length
## 1), in cells: what the ground must be beyond to be stepped onto from it.
func hull_reach(dir: Vector2, way: float) -> float:
	var ahead := Vector2(sin(way), cos(way))
	return absf(dir.dot(ahead)) * hull.y + absf(dir.dot(Vector2(ahead.y, -ahead.x))) * hull.x


## The pace afloat, cells a second: the vessel's share of walking, the skill of swimming
## (rowing) and the playtest's speed; the load is the vessel's to carry.
func _sail_pace() -> float:
	return SPEED * speed_scale * swim_scale * vessel


## A step afloat (see `vessel`): along the stick on water only, the feet on the deck at
## DECK under the surface; a move that would take any of the hull off the water or into
## something solid is not made.
func _sail(p: Vector3, delta: float) -> Vector3:
	var surface := _hull_surface(p)
	swimming = false
	on_ground = false
	velocity_y = 0.0
	jumped = false
	_jump_was = false
	bumped = Vector3.INF
	weather_scale = 1.0
	p.y = surface - DECK
	water_depth = DECK
	water_level = surface
	murk = world.murk(floori(p.x), floori(surface - 0.1), floori(p.z))
	in_bog = false
	var was := heading
	_row(move_input.limit_length(1.0), delta)
	if heading != was and absf(_hull_surface(p) - surface) >= 0.01:
		# Turning would swing the bow or the stern into the bank or a rock: the hull pushes
		# off it a little (PIVOT_PUSH), or does not turn.
		var off := _pivot(p, surface)
		if off.is_finite():
			p = off
		else:
			heading = was
	var push := glide + shove + flow + _sail_wind()
	shove = shove.move_toward(Vector2.ZERO, SHOVE_DRAG * delta)
	for axis in 2:
		var q := p + (Vector3(push.x * delta, 0.0, 0.0) if axis == 0 else Vector3(0.0, 0.0, push.y * delta))
		if absf(_hull_surface(q) - surface) < 0.01 and not _collides(q + Vector3(0.0, 0.05, 0.0)):
			p = q
		elif axis == 0 and glide.x * push.x > 0.0:
			# The bank or a rock stops the hull going that way (not one the river pushes
			# against it while it rows away); a fast one bumps back off it.
			glide.x = _hit(glide.x)
		elif axis == 1 and glide.y * push.y > 0.0:
			glide.y = _hit(glide.y)
	nudge = Vector2.ZERO
	return _off_whales(p, delta)


## The body at `p` (cells) in the water or afloat, put out of a whale it has come into, or that has come up against it (WhaleBody), as far as
## nothing else stops it. What it swam or rowed with straight into the whale is lost; what it goes along its side is not.
func _off_whales(p: Vector3, delta: float) -> Vector3:
	if whales.is_empty() or water_level == -INF:
		return p
	var push := Vector2.ZERO
	if afloat:
		var ahead := Vector2(sin(heading), cos(heading))
		for along: float in [0.0, hull.y - hull.x, hull.x - hull.y]:
			var at := (Vector2(p.x, p.z) + ahead * along) * CELL
			var one := WhaleBody.off(whales, at, hull.x * CELL + WHALE_GAP, -HULL_DEEP, HULL_HIGH)
			if one.length_squared() > push.length_squared():
				push = one
	else:
		# One at the surface meets it as a boat does; a diver what is as deep as they are.
		var low := minf((p.y - water_level) * CELL, -HULL_DEEP)
		push = WhaleBody.off(whales, Vector2(p.x, p.z) * CELL, HALF_WIDTH * CELL + WHALE_GAP, low, maxf((p.y - water_level + HEIGHT) * CELL, low + HEIGHT * CELL))
	if push == Vector2.ZERO:
		return p
	var out := push.normalized()
	glide -= out * minf(glide.dot(out), 0.0)
	shove -= out * minf(shove.dot(out), 0.0)
	push = (push / CELL).limit_length(WHALE_PUSH * delta)
	for axis in 2:
		var q := p + (Vector3(push.x, 0.0, 0.0) if axis == 0 else Vector3(0.0, 0.0, push.y))
		if (not afloat or absf(_hull_surface(q) - water_level) < 0.01) and not _collides(q + Vector3(0.0, 0.05, 0.0)):
			p = q
	return p


## Where the hull at `p` (cells, on water at `surface`), turned to `heading`, lies all on
## that water when pushed off the bank a little: the nearest of PIVOT_PUSH away from its
## bow, to either side or ahead, clear of anything solid; INF for none.
func _pivot(p: Vector3, surface: float) -> Vector3:
	var ahead := Vector2(sin(heading), cos(heading))
	for d: float in PIVOT_PUSH:
		for w: Vector2 in [-ahead, Vector2(ahead.y, -ahead.x), Vector2(-ahead.y, ahead.x), ahead]:
			var q := p + Vector3(w.x, 0.0, w.y) * d
			if absf(_hull_surface(q) - surface) < 0.01 and not _collides(q + Vector3(0.0, 0.05, 0.0)):
				return q
	return Vector3.INF


## The speed `v` (cells a second, along one axis) of a hull that ran into something
## after it: nothing, or bounced back by SAIL_BOUNCE when it went faster than SAIL_BUMP
## (`bump` tells how fast).
func _hit(v: float) -> float:
	if absf(v) < SAIL_BUMP:
		return 0.0
	bump = maxf(bump, absf(v))
	return -v * SAIL_BOUNCE


## How the wind pushes the vessel afloat, cells a second (x east, y south): by its
## `windage`, along the wind, SAIL_BREEZE of it in a breeze, all of it in a full wind.
func _sail_wind() -> Vector2:
	if clock == null or windage <= 0.0 or clock.storm_wind <= 0.0:
		return Vector2.ZERO
	var wind := SAIL_BREEZE * clampf(clock.storm_wind / WIND_FELT, 0.0, 1.0) \
		+ (1.0 - SAIL_BREEZE) * clampf((clock.storm_wind - WIND_FELT) / (WIND_FULL - WIND_FELT), 0.0, 1.0)
	return clock.wind_dir() * (SAIL_WIND * windage * wind)


## Rows the vessel for `delta` seconds with the stick at `dir`: turns the heading towards
## it, speeds up along the heading as far as it points that way, coasts and slows when
## let go, and the keel takes away the slide sideways (see SAIL_SPEED_UP).
func _row(dir: Vector2, delta: float) -> void:
	var pace := _sail_pace()
	var want := 0.0
	if dir.length() > 0.1:
		var off := wrapf(atan2(dir.x, dir.y) - heading, -PI, PI)
		var turn := clampf(off, -SAIL_TURN * delta, SAIL_TURN * delta)
		heading = wrapf(heading + turn, -PI, PI)
		want = pace * dir.length() * maxf(0.0, cos(off - turn))
	var ahead := Vector2(sin(heading), cos(heading))
	var across := Vector2(ahead.y, -ahead.x)
	var along := glide.dot(ahead)
	var aside := glide.dot(across)
	if along < want:
		along = move_toward(along, want, pace / SAIL_SPEED_UP * delta)
	else:
		along = move_toward(along, want, pace * SAIL_DRAG * delta)
	aside = move_toward(aside, 0.0, pace * SAIL_KEEL * delta)
	glide = ahead * along + across * aside
