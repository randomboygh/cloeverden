extends "res://src/shared/game/player/body_sail.gd"
## A body on the cell grid: walks up and down slopes, jumps up onto a sheer step of one
## cell (8 px) but not of two, goes around cut corners of cliffs. It wades through
## shallow water, swims in deep water with its head above the surface, sinks to the
## waist in the mud of a bog and wades slowly through it, pulls itself out onto ground
## up to one level above the water, and walks on ice in winter. Out in
## the open the weather slows it (see weather_pace): deep snow, except on a trail, a
## strong head wind, and a blizzard or a sand storm that hide the way; a strong wind
## carries it sideways in a jump (air_drift). A
## position is the middle of the feet in world units, kept by whoever owns the body
## (the player's node on the client); the body moves in cells.
##
## A chain of parts (body_base ← body_trunks ← body_collide ← body_sail ← body): this last one
## holds the step of the body (step, _step_cells), its pace (speed_at) and the weather on it
## (weather_pace, air_drift, trails in the snow).

## The pace the body at `at` (world units) walks at now, in cells a second: slower in
## water, and slower still swimming; on dry ground as quick as the ground lets
## (ground_pace).
func speed_at(at: Vector3) -> float:
	var p := at / CELL
	if vessel > 0.0 and floats(at):
		return _sail_pace()
	if noclip:
		return _ghost_pace()
	var surface := _water_surface(p)
	if surface == -INF or world.frozen_at(floori(p.x), floori(p.z)):
		return _pace(0.0) * (ground_pace(p) if on_ground else 1.0) * skate_pace(p)
	return _pace(maxf(0.0, surface - p.y), _bog(p))


## What skates (skate) make of the pace of the body at `p` (in cells) out of water: `skate`
## on ice, `skate_land` on the ground; 1 without them or in the air.
func skate_pace(p: Vector3) -> float:
	if skate <= 0.0 or not on_ground:
		return 1.0
	return skate if on_ice(p) else skate_land


## How much quicker the ground under the feet at `p` (in cells) is walked on (its
## material's `pace`: a trodden path; 1 for most, see Mat.paces).
func ground_pace(p: Vector3) -> float:
	var m: int = world.get_cell(floori(p.x), floori(p.y - 0.5), floori(p.z))
	return Mat.paces[m] if m > 0 and m < Mat.paces.size() else 1.0


## Moves the body standing at `at` (world units) for `delta` seconds by move_input,
## jumping when `jump` is held; returns where it is then. A long `delta` (the server
## catching up with a game that was away, Player._take_claim) is walked in steps of
## STEP_MOST at most: in one long step a fall would pass through a floor (a body on the
## ground over a cave dropped into it after a phone woke the game up).
func step(at: Vector3, delta: float, jump: bool) -> Vector3:
	if delta <= STEP_MOST:
		return _step(at, delta, jump)
	var n := mini(ceili(delta / STEP_MOST), STEPS_MOST)
	var p := at
	var leapt := false
	var hit := Vector3.INF
	for i in n:
		p = _step(p, delta / n, jump and not leapt)
		leapt = leapt or jumped
		if bumped != Vector3.INF:
			hit = bumped
	jumped = leapt
	_jump_was = jump
	bumped = hit
	return p


func _step(at: Vector3, delta: float, jump: bool) -> Vector3:
	var p := at / CELL
	jump = jump and not wheels
	if noclip and not (vessel > 0.0 and floats(at)):
		return _ghost(p, delta) * CELL
	_from = p
	# Snowdrifts while the snow lies deep enough to show them: those round the body are
	# made a piece a frame (Drifts.prepare).
	drift_size = Drifts.size_for(clock.snow) if clock != null else 0.0
	if drift_size > 0.0:
		Drifts.prepare(world, p)
	# The trunks it may meet in the step: those within TRUNK_STEP of where it begins.
	_trunks.clear()
	_pieces_age += 1
	if TreeLooks.hold_most > 0.0 and not world.trees.is_empty():
		_trunks_age += 1
		var here := Vector2(p.x, p.z)
		for t: Array in _find_trunks(p):
			var r: float = t[5] + TRUNK_STEP
			if here.distance_squared_to(t[4]) < r * r:
				_trunks.append(t)
	_trunks_step = true
	var out := _step_cells(at, p, delta, jump)
	if out.y < at.y and not _trunks.is_empty():
		out = _off_cone(out / CELL) * CELL
	_trunks_step = false
	_trunks.clear()
	_from = Vector3.INF
	return out


func _step_cells(at: Vector3, p: Vector3, delta: float, jump: bool) -> Vector3:
	afloat = vessel > 0.0 and floats(at)
	if afloat:
		return _sail(p, delta) * CELL
	_let_go = maxf(0.0, _let_go - delta)
	if _risen != NO_COLUMN and _risen != Vector2i(floori(p.x), floori(p.z)):
		_risen = NO_COLUMN
	var rung := ladder_turn(at, FLOOR_OVER if on_ground else CLIMB_OVER) if _let_go <= 0.0 else -1
	climbing = false
	_in_plant = Vector3.INF
	if not Plants.SOLID.is_empty():
		_find_posts(p, true)
		if not _posts.is_empty():
			var inside := _post_touched(p, -0.02)
			if not inside.is_empty():
				_in_plant = inside[1]
	if rung >= 0:
		var held: Variant = _climb(p, delta, rung, jump)
		if held != null:
			return held * CELL
	# The ground under the body changed (a cell dug beside it reshaped the slopes) and
	# it is in the ground now: up onto it, so it is not stuck there.
	if _collides(p):
		p = _free_spot(p)
	var surface := _water_surface(p)
	if surface > -INF and world.frozen_at(floori(p.x), floori(p.z)):
		# The water froze around the body: stand on the ice.
		p.y = maxf(p.y, surface)
		surface = -INF
	water_depth = maxf(0.0, surface - p.y)
	water_level = surface if water_depth > 0.0 else -INF
	murk = 0
	if water_depth > 0.0:
		var wet := _water_cell(p)
		murk = world.murk(wet.x, wet.y, wet.z)
	in_bog = murk == 2
	var dir := move_input.limit_length(1.0)
	weather_scale = weather_pace(p, dir)
	var speed := _pace(water_depth, in_bog) * (ground_pace(p) if water_depth <= 0.0 and on_ground else 1.0)
	# In water the body gets out onto ground up to one level above the water's cell.
	var reach := ceilf(surface) + 1.0 if surface > -INF and not _ankle_deep() else -INF
	_pull_up = 0.0
	bumped = Vector3.INF
	if skate > 0.0 and not on_ground and water_depth <= 0.0:
		# A jump on skates: the body flies on as it left the ground, neither faster nor slower.
		pass
	elif on_ice(p):
		if skate > 0.0:
			# On skates: quicker, a push gathers speed faster and let go the body coasts on.
			var pushed := dir.length_squared() > 0.01
			var grip := ICE_GRIP * (SKATE_PUSH if pushed else SKATE_COAST)
			if pushed and glide.length() > SKATE_CARVE_FROM:
				glide = _carve(glide, dir * speed * skate, grip * delta, delta)
			else:
				glide = glide.move_toward(dir * speed * skate, grip * delta)
		else:
			glide = glide.move_toward(dir * speed, ICE_GRIP * delta)
	else:
		glide = dir * speed * (skate_pace(p) if water_depth <= 0.0 else 1.0)
	if dives and water_depth > UNDER:
		# Under the water the body rises along what stands in its way (_dive), it does not climb out onto it.
		reach = -INF
	var from := p
	p = _move_flat(p, delta, jump, reach)
	if water_depth > 0.0:
		p = _off_whales(p, delta)
	if wheels and on_ground and _no_road(p) and not _no_road(from):
		# Along the bank rather than stopped by it, where one of the two ways is open.
		var along := Vector3(p.x, p.y, from.z)
		var across := Vector3(from.x, p.y, p.z)
		p = along if not _no_road(along) else (across if not _no_road(across) else from)
	if dives and water_depth > UNDER and world.frozen_at(floori(p.x), floori(p.z)):
		# Ice over the water ahead: no way up there, so no way on.
		p = from
	_leave_trail(p)
	return _rise_fall(p, surface, delta, jump) * CELL


## Whether a cart does not go to `p` (cells): the ground there is more than LEDGE lower than the wheels, or the water over it
## deeper than FORD.
func _no_road(p: Vector3) -> bool:
	var ground := _ground_top(p, p.y - LEDGE, p.y + 0.01)
	if ground <= -INF:
		return true
	var surface := _water_surface(Vector3(p.x, ground, p.z))
	return surface - ground > FORD and not world.frozen_at(floori(p.x), floori(p.z))


## A skater's glide `v` (cells a second) pushed towards `want` for `delta` seconds: its heading
## swings round towards the push along an arc, at most SKATE_CARVE / speed radians a second, and its
## speed moves by up to `pick` towards the push's speed, or towards a stop while the push is more
## than a right angle behind the heading. Slowed below SKATE_CARVE_FROM the caller swings it freely.
static func _carve(v: Vector2, want: Vector2, pick: float, delta: float) -> Vector2:
	var pace := v.length()
	var angle := v.angle_to(want)
	var most := SKATE_CARVE / pace * delta
	var aim := want.length() if absf(angle) <= PI * 0.5 else 0.0
	return (v / pace).rotated(clampf(angle, -most, most)) * move_toward(pace, aim, pick)


## The playtest's walk through everything (`noclip`, Cheats «noclip»): the body at `p` (cells) goes where the stick
## points for `delta` seconds at the walking pace alone (_ghost_pace: no load, weather, water nor mud slows it),
## through trunks, walls, plants and animals, and stands on the highest ground or water under its head where it is
## (_ghost_floor: up onto a wall or out of a cliff it walks into, down off it, on the water's surface); it never falls,
## swims, climbs nor is pushed. Land not made yet stops it, as it stops a body walking (the benchmark's walks wait for
## the world built ahead). Returns where it is then (cells).
func _ghost(p: Vector3, delta: float) -> Vector3:
	afloat = false
	climbing = false
	swimming = false
	dives = false
	jumped = false
	on_ground = true
	velocity_y = 0.0
	water_depth = 0.0
	water_level = -INF
	murk = 0
	in_bog = false
	weather_scale = 1.0
	bumped = Vector3.INF
	_pull_up = 0.0
	_in_plant = Vector3.INF
	shove = Vector2.ZERO
	nudge = Vector2.ZERO
	glide = move_input.limit_length(1.0) * _ghost_pace()
	var q := Vector3(p.x + glide.x * delta, p.y, p.z)
	if not _ghost_made(q):
		q.x = p.x
	q.z += glide.y * delta
	if not _ghost_made(q):
		q.z = p.z
	q.y = _ghost_floor(q)
	return q


## The pace of the walk through everything, cells a second: the walking pace, the playtest's multiplier with it.
func _ghost_pace() -> float:
	return SPEED * speed_scale


## Whether the land under every part of the body at `p` (cells) is made: a chunk not made yet holds a body walking
## (WorldData.blocks_part), and so it holds the walk through everything.
func _ghost_made(p: Vector3) -> bool:
	var x0 := floori(p.x - HALF_WIDTH)
	var x1 := floori(p.x + HALF_WIDTH)
	var z0 := floori(p.z - HALF_DEPTH)
	var z1 := floori(p.z + HALF_DEPTH)
	return world.chunk_at(x0, z0) != null and world.chunk_at(x1, z0) != null and world.chunk_at(x0, z1) != null \
		and world.chunk_at(x1, z1) != null


## Where the walk through everything (_ghost) stands in the column of the middle of the body at `p` (cells): on the
## top of the highest ground under its head there, or on the water's surface over it (the drawn wood of the trees
## and their leaves are not ground, _cell_top's slopes and things standing are); `p`'s height where nothing is.
func _ghost_floor(p: Vector3) -> float:
	var x := floori(p.x)
	var z := floori(p.z)
	var feet := _feet(x, z, p)
	for y in range(floori(p.y + HEIGHT), -2, -1):
		var top := _ghost_top(x, y, z, p, feet)
		if top > -INF:
			# A slope going on down into the cell below: the higher of the two.
			return maxf(top, _ghost_top(x, y - 1, z, p, feet))
	return p.y


## The top (cells) of cell (x, y, z) under the `feet` of the body at `p` when it is ground there, or of the water's
## surface when it is water (ice is ground); -INF otherwise.
func _ghost_top(x: int, y: int, z: int, p: Vector3, feet: Rect2) -> float:
	if world.ground_part(x, y, z, feet.position.x, feet.end.x, feet.position.y, feet.end.y):
		return y + _cell_top(x, y, z, p)
	if world.get_cell(x, y, z) == Mat.WATER:
		return y + (world.water_top(y) if world.get_cell(x, y + 1, z) == Mat.AIR else 1.0)
	return -INF


## How far aside (cells) a body caught in the ground looks for room (_free_spot), nearest first.
const FREE_ASIDE := [0.25, 0.5]


## Where the body at `p` (in cells), caught in the ground, gets out: up onto the ground
## it is in (a cell dug beside it reshaped the slopes, _up_onto) or, where that has no room
## either (a narrow shaft, a corner), onto the ground or the place a hair aside within half a
## cell, or in the middle of its column, where only that column is under it (a trench under a
## low roof); `p` where none is free (the body is held, as before).
func _free_spot(p: Vector3) -> Vector3:
	var up := _up_onto(p, true)
	if up != p:
		return up
	var spots := []
	for d: float in FREE_ASIDE:
		for k in 8:
			var a := k * TAU / 8.0
			spots.append(Vector3(p.x + cos(a) * d, p.y, p.z + sin(a) * d))
	spots.append(Vector3(floorf(p.x) + 0.5, p.y, floorf(p.z) + 0.5))
	for q: Vector3 in spots:
		if not _collides(q):
			return q
		up = _up_onto(q, floori(q.x) == floori(p.x) and floori(q.z) == floori(p.z))
		if up != q:
			return up
	return _off_bed(p)


## How far (cells) a body whose head is in a ceiling gets off what it was put on (_off_bed), how far apart the places it
## tries are, how many ways it tries, and how far under its feet the floor there may be.
const OFF_BED := 2.25
const OFF_BED_STEP := 0.25
const OFF_BED_WAYS := 16
const OFF_BED_DOWN := 1.0


## The body at `p` (in cells) put on a bed or a seat with no room over it to stand (two cells from the floor to the
## ceiling) gets off it once it is pushed: ducked as low as the floor beside lets it stand, it goes over the bed to the
## nearest place where it stands whole, ahead of the push if it can, else on another side; through nothing that stands higher than the bed. `p`
## for none, and while nothing pushes it: one asleep or sitting stays (the user's report, 2026-12-31).
func _off_bed(p: Vector3) -> Vector3:
	if move_input == Vector2.ZERO or _collides(p, HEIGHT - OFF_BED_DOWN):
		return p
	var push := move_input.normalized()
	var ways: Array[Vector2] = []
	for k in OFF_BED_WAYS:
		ways.append(push.rotated(k * TAU / OFF_BED_WAYS))
	ways.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.dot(push) > b.dot(push))
	for ahead: bool in [true, false]:
		var open := ways.filter(func(way: Vector2) -> bool: return (way.dot(push) > 0.5) == ahead)
		for i in range(1, roundi(OFF_BED / OFF_BED_STEP) + 1):
			for way: Vector2 in open.duplicate():
				var q := p + Vector3(way.x, 0.0, way.y) * OFF_BED_STEP * i
				if _collides(q, HEIGHT - OFF_BED_DOWN):
					open.erase(way)
					continue
				var floor_y := _ground_top(q, p.y - OFF_BED_DOWN, p.y)
				q.y = floor_y if floor_y > -INF else p.y - OFF_BED_DOWN
				if not _collides(q):
					return q
	return p


## The body at `p` (in cells), in the ground there, put up onto it where it has room to stand: on the highest top within
## a cell over the feet or, in its `own` column, on the loose ground its middle is in, up to two cells over them; `p` for
## no room. A slope's low corner may go on down into the cell below (WorldData._deep_corner), and the block becomes a whole
## cube once the last cells round it are dug: the one left for last, under the feet, then stood round the body with its
## top out of reach and held it for good (the user's report, 2026-12-23).
func _up_onto(p: Vector3, own: bool) -> Vector3:
	var top := _ground_top(p, p.y, p.y + 1.0)
	if top > -INF and not _collides(Vector3(p.x, top, p.z)):
		return Vector3(p.x, top, p.z)
	var x := floori(p.x)
	var z := floori(p.z)
	var y := floori(p.y + 0.001)
	if not own or not Mat.can_slope(world.get_cell(x, y, z)):
		return p
	if Mat.can_slope(world.get_cell(x, y + 1, z)):
		y += 1
	top = y + _cell_top(x, y, z, p)
	return Vector3(p.x, top, p.z) if top > p.y and not _collides(Vector3(p.x, top, p.z)) else p


## The body at `p` (in cells) moves over the ground for `delta` seconds: its glide, the
## wind's and the river's drift, a shove and a nudge, each stopped by what it bumps
## into (`reach`: how high it gets out of water), along a slope at its pace, down a
## slope or a step with its feet on it; returns where it is (part of _step_cells).
func _move_flat(p: Vector3, delta: float, jump: bool, reach: float) -> Vector3:
	var before := p
	p = _try_move(p, Vector3(glide.x * delta, 0.0, 0.0), reach)
	p = _try_move(p, Vector3(0.0, 0.0, glide.y * delta), reach)
	var drift := air_drift(p) + whirl_drift(p, delta)
	if flow != Vector2.ZERO and water_depth > 0.0 and not _ankle_deep():
		drift += flow * clampf(water_depth / SWIM_DEPTH, 0.0, 1.0)
	if drift != Vector2.ZERO:
		p = _try_move(p, Vector3(drift.x * delta, 0.0, 0.0), reach)
		p = _try_move(p, Vector3(0.0, 0.0, drift.y * delta), reach)
	if shove != Vector2.ZERO:
		var bump := bumped
		p = _try_move(p, Vector3(shove.x * delta, 0.0, 0.0), reach)
		p = _try_move(p, Vector3(0.0, 0.0, shove.y * delta), reach)
		# What the shove pushed the body against is not what it pushed against itself.
		bumped = bump
		shove = shove.move_toward(Vector2.ZERO, SHOVE_DRAG * delta)
	if nudge != Vector2.ZERO:
		var bump := bumped
		p = _try_move(p, Vector3(nudge.x, 0.0, 0.0), reach)
		p = _try_move(p, Vector3(0.0, 0.0, nudge.y), reach)
		bumped = bump
		nudge = Vector2.ZERO
	# Up a slope the way along the ground is longer than the way over it: the same pace
	# along the ground, not over it (a step up of a block is not a slope).
	if on_ground and not jump and p.y > before.y:
		var run := Vector2(p.x - before.x, p.z - before.z)
		var rise := p.y - before.y
		var h := run.length()
		if h > 0.0 and rise <= h * SLOPE_MOST:
			var k := h / sqrt(h * h + rise * rise)
			p.x = before.x + run.x * k
			p.z = before.z + run.y * k
	# A wall stops the glide along it.
	if absf(p.x - before.x) < absf(glide.x * delta) * 0.5:
		glide.x = 0.0
	if absf(p.z - before.z) < absf(glide.y * delta) * 0.5:
		glide.y = 0.0
	# Down a slope or a step with the feet on it; standing still, gravity below finds
	# the ground (a frame of a body standing is most of what it costs).
	if on_ground and not jump and p != before:
		var below := _ground_top(p, p.y - STEP_DOWN, p.y)
		if below > -INF:
			p.y = below
	return p


## The body at `p` (in cells) jumps, swims at the water's `surface`, falls or lands for
## `delta` seconds; returns where it is (part of _step_cells).
func _rise_fall(p: Vector3, surface: float, delta: float, jump: bool) -> Vector3:
	jumped = jump and (on_ground or (air_jumps and not _jump_was))
	_jump_was = jump
	if jumped:
		velocity_y = JUMP_SPEED
	elif _pull_up > 0.0 and velocity_y <= 0.0:
		velocity_y = sqrt(2.0 * GRAVITY * (_pull_up + 0.2))
	if dives:
		# (Hanging, it must be under the water already: one who came up along a bank dives no more.)
		if surface > -INF and floats_up <= 0.0 and (water_depth > UNDER or swimming and sinks > 0.0):
			return _dive(p, surface, delta)
		dives = false
	var float_y := surface - SWIM_DEPTH
	var stand_y := surface - STAND_DEPTH
	# A swimming vest lifts the body higher where the water is too deep to stand in.
	if floats_up > 0.0 and water_depth > 0.0 and not _collides(Vector3(p.x, stand_y, p.z)):
		float_y += floats_up
	swimming = velocity_y <= 0.0 and p.y <= maxf(float_y, stand_y) + 0.01
	if swimming:
		# Deep water holds the body up with its head above the surface.
		velocity_y = 0.0
		on_ground = false
		var fy := move_toward(p.y, float_y, FLOAT_SPEED * delta)
		if not _collides(Vector3(p.x, fy, p.z)) or _collides(p):
			p.y = fy
		return p
	velocity_y = maxf(velocity_y - GRAVITY * delta, -SINK_SPEED if water_depth > 0.0 else -MAX_FALL)
	var ny := p.y + velocity_y * delta
	# Falling, the ground a hair below counts as reached: at a high frame rate a body
	# standing still sinks less a frame than _collides lets pass (0.001), so it would
	# drop a frame and land the next, on and off the ground every other frame (and
	# tell the server so each time).
	var probe := ny - LAND_EPS if velocity_y < 0.0 else ny
	if _collides(Vector3(p.x, probe, p.z)):
		if velocity_y < 0.0:
			var ground := _ground_top(p, probe, p.y)
			p.y = ground if ground > -INF else floorf(ny) + 1.0
			on_ground = true
		velocity_y = 0.0
	else:
		p.y = ny
		on_ground = false
	return p


## The body at `p` (in cells) under the water's `surface` goes down to HOVER over the bed for `delta` seconds, as
## fast as it `sinks` (at 0 it hangs where it is), and along it there, up over what it swims against; where the water over the bed is no deeper than UNDER it dives no more. Returns
## where it is (part of _rise_fall).
func _dive(p: Vector3, surface: float, delta: float) -> Vector3:
	velocity_y = 0.0
	on_ground = false
	swimming = true
	if bumped.is_finite() and move_input != Vector2.ZERO:
		var up := minf(p.y + DIVE_SPEED * delta, surface - SWIM_DEPTH)
		if up > p.y and not _collides(Vector3(p.x, up, p.z)):
			p.y = up
		return p
	var bed := _ground_top(p, p.y - HOVER - DIVE_SPEED * sinks * delta, p.y)
	if bed > -INF:
		if surface - bed <= UNDER:
			dives = false
			return p
		var over := move_toward(p.y, bed + HOVER, DIVE_SPEED * delta)
		if over < p.y or not _collides(Vector3(p.x, over, p.z)):
			p.y = over
		return p
	var down := p.y - DIVE_SPEED * sinks * delta
	if not _collides(Vector3(p.x, down, p.z)):
		p.y = down
	return p


## Whether the body is under the water with its head: it breathes there no more (Vitals.air).
func under() -> bool:
	return swimming and water_depth > UNDER


## Whether the body at `at` (world units), swimming, has water under it deep enough to dive into (UNDER).
func can_dive(at: Vector3) -> bool:
	if not swimming or floats_up > 0.0 or vessel > 0.0 and afloat or noclip:
		return false
	var p := at / CELL
	var surface := _water_surface(p)
	return surface > -INF and not world.frozen_at(floori(p.x), floori(p.z)) and _ground_top(p, surface - UNDER, p.y) == -INF


## What the weather leaves of the pace of the body at `p` (in cells) walking `dir`
## (x east, y south): 1 under a roof or with no clock. In the open deep snow (in
## winter, or all year on the high mountains, see WorldData.peak_snow) slows it
## unless the column is a fresh trail or the feet wear snowshoes (snow_grip), the
## wind against it slows it and the wind behind it helps, and a blizzard or a sand storm slows it more.
func weather_pace(p: Vector3, dir: Vector2) -> float:
	if clock == null:
		return 1.0
	var x := floori(p.x)
	var z := floori(p.z)
	if world.roof_level(x, z) >= floori(p.y + 0.01):
		return 1.0
	var k := 1.0
	# A desert feels its own weather (Clock.felt): no snow falling, sand for the world's.
	var snowing: float = clock.snowing
	var fills: float = clock.snow_fills()
	var sand: float = clock.sand
	var gust: float = clock.storm_wind
	if clock.dry_in(world.biome_at(x, z)):
		snowing = 0.0
		fills = 0.0
		sand = clock.dry_sand()
		gust = clock.dry_wind()
	if on_ground and water_depth <= 0.0:
		var deep: float = smoothstep(SNOW_DEEP.x, SNOW_DEEP.y, maxf(clock.snow, world.peak_snow(p.y, x, z)))
		if deep > 0.0:
			var life: float = TRAIL_DAYS * (1.0 - 0.75 * fills)
			k -= SNOW_SLOW * deep * (1.0 - TRAIL_EASE * world.trail(x, z, clock.now(), life)) * (1.0 - snow_grip)
	var wind: float = clampf((gust - WIND_FELT) / (WIND_FULL - WIND_FELT), 0.0, 1.0)
	if wind > 0.0 and dir != Vector2.ZERO:
		var along: float = dir.normalized().dot(clock.wind_dir())
		k += wind * along * (TAIL_WIND if along > 0.0 else HEAD_WIND)
	var hidden: float = clampf(gust / WIND_FULL, 0.0, 1.0) * maxf(snowing, sand)
	k -= SNOWFALL_SLOW * snowing + HIDDEN_WAY * hidden * hidden
	return maxf(k, WEATHER_FLOOR)


## How the wind carries the body at `p` (in cells) while it is in the air, in cells a
## second (x east, y south): along the wind as strong as it is felt (see WIND_FELT), none
## on the ground, in water or under a roof.
func air_drift(p: Vector3) -> Vector2:
	if clock == null or on_ground or swimming or water_depth > 0.0:
		return Vector2.ZERO
	var wind: float = clampf((clock.storm_wind - WIND_FELT) / (WIND_FULL - WIND_FELT), 0.0, 1.0)
	if wind <= 0.0 or world.roof_level(floori(p.x), floori(p.z)) >= floori(p.y + 0.01):
		return Vector2.ZERO
	return clock.wind_dir() * (AIR_DRIFT * wind)


## How a whirl of wind (Whirls) the body at `p` (in cells) is in carries it, in cells a second: round it and along with it,
## none under a roof, in water or over a drop. The whirls round are looked for every WHIRLS_EVERY seconds.
func whirl_drift(p: Vector3, delta: float) -> Vector2:
	if clock == null or water_depth > 0.0 or vessel > 0.0:
		return Vector2.ZERO
	_whirls_left -= delta
	if _whirls_left <= 0.0:
		_whirls_left = WHIRLS_EVERY
		_whirls = Whirls.candidates(clock, p * CELL, WHIRLS_REACH)
	if _whirls.is_empty():
		return Vector2.ZERO
	var push := Whirls.push(_whirls, world, clock, p * CELL)
	if push == Vector2.ZERO or world.roof_level(floori(p.x), floori(p.z)) >= floori(p.y + 0.01):
		return Vector2.ZERO
	var ahead := Vector2(p.x, p.z) + push.normalized() * 0.8
	if world.surface_y(floori(ahead.x), floori(ahead.y)) < floori(p.y + 0.01) - Whirls.DROP:
		return Vector2.ZERO
	return push


## Walking off a column of snow leaves a trail in it (see WorldData.trodden).
func _leave_trail(p: Vector3) -> void:
	var col := Vector2i(floori(p.x), floori(p.z))
	if col == _col:
		return
	if clock != null and on_ground and maxf(clock.snow, world.peak_snow(p.y, col.x, col.y)) > SNOW_DEEP.x and _col.x != 1 << 30:
		world.tread(_col.x, _col.y, clock.now())
	_col = col
