extends "res://src/shared/game/body_collide.gd"
## The body, part 4 (see body.gd): afloat in a vessel: the hull on the water, sailing with the
## wind, rowing, running into things.

## True when a vessel under the body at `at` (world units) floats: open water, not
## frozen, under the whole hull (HULL round the middle), at one level.
func floats(at: Vector3) -> bool:
	return is_finite(_hull_surface(at / CELL))


## The water surface under the whole hull of a vessel at `p` (cells), INF where some of
## it is not on open water at the level of its middle's.
func _hull_surface(p: Vector3) -> float:
	if world.frozen_at(floori(p.x), floori(p.z)):
		return INF
	# The surface is looked for from a little under the feet (on the deck, DECK under it):
	# water flush with the top of its cell (the sea's level, WorldCells.water_top) has
	# only air above the surface.
	var probe := Vector3(p.x, p.y + DECK - 0.05, p.z)
	var surface := _water_surface(probe)
	if surface == -INF:
		return INF
	for c: Vector2 in [Vector2(-HULL, -HULL), Vector2(HULL, -HULL), Vector2(-HULL, HULL), Vector2(HULL, HULL)]:
		var s := _water_surface(probe + Vector3(c.x, 0.0, c.y))
		if absf(s - surface) > 0.01 or world.frozen_at(floori(p.x + c.x), floori(p.z + c.y)):
			return INF
	return surface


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
	_row(move_input.limit_length(1.0), delta)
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
	return p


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
