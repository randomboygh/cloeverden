extends MultiMeshInstance3D
## Fallen leaves floating on the water in autumn (the user's pick, 2026-12-05) and the petals of the blossoming trees in
## spring (the user's pick, 2026-12-22): on a river
## they are carried along by its current (Currents, the same the server carries bodies
## and things by), in a lake, a pond or a pool they turn slowly round in circles, drifting
## a little with the wind; a leaf that comes to a bank stops there. Only round the view and
## only by the trees (or on a river, which brings them from upstream); none on the sea.
## They come with the leaf fall (Sky.leaf_amount) and fade as the water freezes. The petals lie in twos and threes on
## the water under the blossoming crowns alone, as many as lie on the ground there (Effects.petals_lying_at).
## One MultiMesh of at most MOST flat leaves drawn with particle.gdshader (no shader of its
## own), the broad leaves of TreeHits' pictures in the autumn colours; held by WaterEffects
## (part LEAVES_PART, setting «Вода» 1 and up), stepped by it.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const Currents := preload("res://src/shared/world/currents.gd")
const TreeHits := preload("res://src/client/view/effects/tree_hits.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")
const SkyView := preload("res://src/client/view/light/sky.gd")
const EffectsWeather := preload("res://src/client/view/effects/effects_weather.gd")
const Trees := preload("res://src/shared/content/trees.gd")

const PX := 1.0 / 16.0
const CELL := WorldData.CELL
## Leaves at most, all over the view, at the height of the leaf fall; as many handfuls of petals as the blossom goes.
const MOST := 26
## How far round a blossoming tree's trunk its petals come down on the water (world units).
const PETALS_ROUND := 4.5
## Pixels across a picture (_shapes): a leaf in its middle, or a handful of petals lying near each other, in the marks of
## TreeHits.LEAF_TONES.
const SHAPE_PX := 9
const PETAL_SHAPES := [
	["..o......", ".oo...o..", "......#..", "...#.....", "..oo...oo", ".......#.", ".#...o...", ".o..oo...", "........."],
	["....oo...", "....#....", ".oo.....o", ".......oo", "...#.....", "..oo..#..", "......oo.", ".o.......", ".#...o..."],
	[".#....oo.", ".oo....#.", ".........", "...oo....", "...#...o.", "o......o.", "#...o....", "...oo..#.", ".......o."],
	["...o....o", "..oo...#.", ".........", ".#...oo..", ".oo...#..", ".........", "...o...oo", "..o#...#.", "....o...."],
]
## Where they come: on the view (its half width and height on the screen plane, world
## units, Camera3D.size) and EDGE beyond it, no farther than REACH; one GONE beyond that
## is let go.
const EDGE := 1.0
const REACH := Vector2(14.0, 14.0)
const GONE := 3.0
## Seconds between two leaves put on the water while there are too few, and columns
## tried each time.
const COME_EVERY := 0.25
const TRIES := 10
## How far round a column a tree in leaf is looked for (cells), for a leaf in still water.
const TREE_NEAR := 16
## A leaf's life on the water (seconds), its fading in and out.
const LIFE := Vector2(50.0, 110.0)
const FADE := 1.6
## How much of the current's speed a leaf takes, how soon it takes it (per second), and
## how far the wind pushes it (world units a second for a wind of 1).
const CARRIED := 0.75
const TAKE := 0.8
const WIND_PUSH := 0.05
## The circles a leaf turns in: radius (world units), turns (radians a second, either
## way), its own turning about itself (radians a second, either way).
const CIRCLE := Vector2(0.15, 0.55)
const CIRCLING := Vector2(0.12, 0.35)
const SPIN := Vector2(0.05, 0.3)
## The share of its circle a leaf keeps on a river.
const RIVER_CIRCLE := 0.35
## The columns whose current is asked a frame at most (each a few LandLayout calls).
const ASKS := 3
const ASK_AGAIN := 2.0
## How high over the water's surface a leaf lies (world units).
const ABOVE := 0.03
## Floats a leaf takes in the MultiMesh's buffer: transform 12, colour 4, custom 4.
const FLOATS := 20
## The autumn colours: orange, red, yellow, brown, and a few still green.
const COLOURS: Array[Color] = [Color(0.88, 0.52, 0.18), Color(0.78, 0.3, 0.14), Color(0.92, 0.74, 0.28),
	Color(0.6, 0.38, 0.18), Color(0.85, 0.62, 0.22), Color(0.55, 0.6, 0.22)]
## The frames of TreeHits.LEAF_SHAPES' broad leaves seen lying flat, the first of the picture (_shapes); the petals'
## come after them.
const FLAT: Array[int] = [0, 2]

var game
## The WaterEffects holding these (its water_top).
var water
## The rivers' currents, made on the first leaf (null: none, no generator).
var currents
var _light := -1.0
var _come := 0.0
var _asked := 0
## The leaves: arrays of the same length.
var _centre: Array[Vector2] = []
var _vel: Array[Vector2] = []
var _top: Array[float] = []
var _col: Array[Vector2i] = []
var _flow: Array[Vector2] = []
## Seconds until a leaf's current is asked again: on still water (or a river whose ends
## Currents is still looking for), every ASK_AGAIN.
var _ask: Array[float] = []
var _radius: Array[float] = []
var _angle: Array[float] = []
var _turn: Array[float] = []
var _spin: Array[float] = []
var _spinning: Array[float] = []
var _age: Array[float] = []
var _life: Array[float] = []
var _colour: Array[Color] = []
var _frame: Array[float] = []
var _buffer := PackedFloat32Array()


func _init(g, holder) -> void:
	game = g
	water = holder
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(SHAPE_PX * PX, SHAPE_PX * PX)
	quad.orientation = PlaneMesh.FACE_Y
	var mat := ShaderMaterial.new()
	mat.shader = ParticleShader
	mat.set_shader_parameter("sky_only", 0.0)
	mat.set_shader_parameter("shape", _shapes())
	mat.set_shader_parameter("frames", FLAT.size() + PETAL_SHAPES.size())
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	multimesh = mm
	# The leaves are put in world coordinates anywhere round the view.
	custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))


## The picture of the leaves lying flat and of the petals, SHAPE_PX square each, side by side, grey by
## TreeHits.LEAF_TONES.
static func _shapes() -> ImageTexture:
	var pictures := []
	for f in FLAT:
		pictures.append(TreeHits.LEAF_SHAPES[0][f])
	pictures.append_array(PETAL_SHAPES)
	var img := Image.create_empty(pictures.size() * SHAPE_PX, SHAPE_PX, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for f in pictures.size():
		var px: int = pictures[f].size()
		var edge := (SHAPE_PX - px) / 2
		for y in px:
			for x in px:
				var tone: float = TreeHits.LEAF_TONES.get(str(pictures[f][y])[x], 0.0)
				if tone > 0.0:
					img.set_pixel(f * SHAPE_PX + edge + x, edge + y, Color(tone, tone, tone, 1.0))
	return ImageTexture.create_from_image(img)


## How many leaves (in spring handfuls of petals) the water holds now, 0..1 of MOST: the leaf fall's share in autumn, in
## spring the share of the petals that lie on the ground.
static func share(clock, sky) -> float:
	if clock == null or sky == null:
		return 0.0
	if clock.season == Clock.SPRING:
		return EffectsWeather.petals_lying_at(clock.season, clock.season_part(), SkyView.BLOSSOM_END) * (1.0 - clock.ice())
	if clock.season != Clock.AUTUMN:
		return 0.0
	var winter: float = SkyView.LEAF_AMOUNT[Clock.WINTER]
	return clampf((1.0 - sky.leaf_amount) / (1.0 - winter) + 0.25, 0.0, 1.0) * (1.0 - clock.ice())


## Steps the leaves by `delta` seconds; `on` false lets them all fade; `light` how lit the
## open sky is (WaterEffects._light).
func step(delta: float, on: bool, clock, sky, light: float) -> void:
	var want := 0
	var spring: bool = clock != null and clock.season == Clock.SPRING
	if on:
		want = ceili(MOST * share(clock, sky))
	if want == 0 and _centre.is_empty():
		if multimesh.visible_instance_count != 0:
			multimesh.visible_instance_count = 0
		return
	var view: Vector2 = game.view.cam_target
	var reach := _reach()
	_asked = 0
	_come -= delta
	if _centre.size() < want and _come <= 0.0:
		_come = COME_EVERY
		if spring:
			_put_petals(view, reach)
		else:
			_put(view, reach)
	var wind: Vector2 = sky.wind_now if sky != null else Vector2.ZERO
	var i := _centre.size() - 1
	while i >= 0:
		_age[i] += delta
		var off := PixelView.screen_plane(Vector3(_centre[i].x, _top[i], _centre[i].y)) - view
		var far := absf(off.x) > reach.x + GONE or absf(off.y) > reach.y + GONE
		if far or game.world.frozen_at(_col[i].x, _col[i].y) or (_age[i] >= _life[i] + FADE):
			_drop(i)
		else:
			if (_centre.size() > want or not on) and _life[i] > _age[i] + FADE:
				# Too many now (the leaves are going): this one fades out.
				_life[i] = _age[i]
			_move(i, delta, wind)
		i -= 1
	if not is_equal_approx(_light, light):
		_light = light
		(multimesh.mesh.material as ShaderMaterial).set_shader_parameter("light", light)
	_draw()



## Half the view's width and height on the screen plane and EDGE (world units), at most
## REACH.
func _reach() -> Vector2:
	var cam: Camera3D = game.view.camera
	var image: Vector2 = Vector2(game.view.image_size)
	var half := cam.size * 0.5
	return Vector2(minf(half * image.x / maxf(image.y, 1.0) + EDGE, REACH.x), minf(half + EDGE, REACH.y))


## Puts a leaf on open water within `reach` of screen-plane point `view`, if one of
## TRIES columns will take it.
func _put(view: Vector2, reach: Vector2) -> void:
	var w = game.world
	var p: Vector3 = game.player.position
	# The player's ground under the view's middle: the offsets turned with the view, the
	# depth stretched back from its squash.
	var mid := Vector2(p.x, p.z) + (view - PixelView.screen_plane(p)).x * PixelView.right \
		- (view - PixelView.screen_plane(p)).y * PixelView.up / maxf(PixelView.squash, 0.3)
	for t in TRIES:
		var at := mid + randf_range(-reach.x, reach.x) * PixelView.right \
			- randf_range(-reach.y, reach.y) * PixelView.up / maxf(PixelView.squash, 0.3)
		var x := floori(at.x / CELL)
		var z := floori(at.y / CELL)
		var top := _open_top(x, z)
		if top == -INF or w.sea(x, floori(top / CELL - 0.01), z):
			continue
		var flow := Vector2.ZERO
		if not _trees_near(x, z):
			# No tree by it: only a river brings leaves here.
			flow = _flow_at(Vector2i(x, z))
			if flow == Vector2.ZERO:
				continue
		var c: Color = COLOURS.pick_random()
		_add(Vector2((x + randf()) * CELL, (z + randf()) * CELL), top, Vector2i(x, z), flow,
			c.lightened(randf_range(0.0, 0.12)).darkened(randf_range(0.0, 0.12)), 0 if randf() < 0.67 else 1)
		return


## Puts a handful of petals on open water (never the sea's) by one of the blossoming trees round the view
## (Effects.blossoming), in its blossom's colour, if one of TRIES spots will take it.
func _put_petals(view: Vector2, reach: Vector2) -> void:
	var w = game.world
	var trees: Array = game.effects.blossoming()
	if trees.is_empty():
		return
	for t in TRIES:
		var tree: Vector2i = trees.pick_random()
		var at := (Vector2(tree) + Vector2(0.5, 0.5)) * CELL + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * PETALS_ROUND
		var x := floori(at.x / CELL)
		var z := floori(at.y / CELL)
		var top := _open_top(x, z)
		if top == -INF or w.sea(x, floori(top / CELL - 0.01), z) or w.frozen_at(x, z):
			continue
		var off := PixelView.screen_plane(Vector3(at.x, top, at.y)) - view
		var kind: int = w.trees.get(tree, -1)
		if absf(off.x) > reach.x or absf(off.y) > reach.y or kind < 0 or Trees.SPECIES[kind].blossom == null:
			continue
		var c: Color = Trees.SPECIES[kind].blossom
		_add(at, top, Vector2i(x, z), Vector2.ZERO, c.lightened(randf_range(0.0, 0.25)),
			FLAT.size() + randi() % PETAL_SHAPES.size())
		return


## One more on the water at `at` of column `col`, its surface at `top`, in a current of `flow` (zero: asked later).
func _add(at: Vector2, top: float, col: Vector2i, flow: Vector2, colour: Color, frame: int) -> void:
	_ask.append(0.0 if flow == Vector2.ZERO else ASK_AGAIN)
	_centre.append(at)
	_vel.append(flow * CELL * CARRIED)
	_top.append(top)
	_col.append(col)
	_flow.append(flow)
	_radius.append(randf_range(CIRCLE.x, CIRCLE.y))
	_angle.append(randf() * TAU)
	_turn.append(randf_range(CIRCLING.x, CIRCLING.y) * (1.0 if randf() < 0.5 else -1.0))
	_spin.append(randf() * TAU)
	_spinning.append(randf_range(SPIN.x, SPIN.y) * (1.0 if randf() < 0.5 else -1.0))
	_age.append(0.0)
	_life.append(randf_range(LIFE.x, LIFE.y))
	_colour.append(colour)
	_frame.append((frame + 0.5) / (FLAT.size() + PETAL_SHAPES.size()))


## The surface of column x, z's water (world units) where it lies open to the sky (crowns
## over it are no matter), -INF elsewhere: under a bridge, in a cave, on land.
func _open_top(x: int, z: int) -> float:
	if game.world.surface_y(x, z) != -1:
		return -INF
	return water.water_top(x, z)


## True when a tree in leaf (its crown's cells) stands within TREE_NEAR columns of x, z.
func _trees_near(x: int, z: int) -> bool:
	var w = game.world
	for dz in range(-TREE_NEAR, TREE_NEAR + 1, 8):
		for dx in range(-TREE_NEAR, TREE_NEAR + 1, 8):
			if w.leaf_col(x + dx, z + dz) != 0:
				return true
	return false


## The current at column `col`, cells a second; zero when no more columns may be asked
## this frame (ASKS), or with no generator.
func _flow_at(col: Vector2i) -> Vector2:
	if currents == null:
		if game.gen == null:
			return Vector2.ZERO
		currents = Currents.new(game.gen)
		# Less of a phone's frame than the server's: the leaves can wait for their river.
		currents.budget_us = Currents.BUDGET_US / 3
	if _asked >= ASKS:
		return Vector2.ZERO
	_asked += 1
	return currents.at(col.x, col.y)


func _move(i: int, delta: float, wind: Vector2) -> void:
	if _flow[i] == Vector2.ZERO:
		_ask[i] -= delta
		if _ask[i] <= 0.0 and _asked < ASKS:
			_ask[i] = ASK_AGAIN
			_flow[i] = _flow_at(_col[i])
	var goal: Vector2 = _flow[i] * CELL * CARRIED + wind * WIND_PUSH
	_vel[i] = _vel[i].lerp(goal, minf(1.0, TAKE * delta))
	var next: Vector2 = _centre[i] + _vel[i] * delta
	var col := Vector2i(floori(next.x / CELL), floori(next.y / CELL))
	if col != _col[i]:
		var top := _open_top(col.x, col.y)
		# Onto the land, or up a step of the water: it stops at the bank. Down a fall it
		# goes on.
		if top == -INF or top > _top[i] + 0.1:
			_vel[i] = -_vel[i] * 0.2
			next = _centre[i]
		elif _asked < ASKS:
			_col[i] = col
			_top[i] = top
			_flow[i] = _flow_at(col)
		else:
			# Its current is asked on a later frame.
			next = _centre[i]
	_centre[i] = next
	_angle[i] += _turn[i] * delta
	_spin[i] += _spinning[i] * delta


func _drop(i: int) -> void:
	for a: Array in [_centre, _vel, _top, _col, _flow, _ask, _radius, _angle, _turn, _spin, _spinning, _age, _life, _colour, _frame]:
		a.remove_at(i)


## Sends the leaves to the MultiMesh in one buffer (a call per leaf costs a phone's
## browser more): a 3D transform, a colour and the custom data per leaf.
func _draw() -> void:
	var n := _centre.size()
	if _buffer.size() != MOST * FLOATS:
		_buffer.resize(MOST * FLOATS)
	for i in n:
		# On a river the circles are small: eddies as it is carried along.
		var r := _radius[i] * (RIVER_CIRCLE if _flow[i] != Vector2.ZERO else 1.0)
		var c := _centre[i] + Vector2(cos(_angle[i]), sin(_angle[i])) * r
		var cs := cos(_spin[i])
		var sn := sin(_spin[i])
		var a := clampf(minf(_age[i], _life[i] + FADE - _age[i]) / FADE, 0.0, 1.0)
		var k := i * FLOATS
		# The rows of the basis turned by `spin` about the up axis, then the origin.
		_buffer[k] = cs
		_buffer[k + 1] = 0.0
		_buffer[k + 2] = sn
		_buffer[k + 3] = c.x
		_buffer[k + 4] = 0.0
		_buffer[k + 5] = 1.0
		_buffer[k + 6] = 0.0
		_buffer[k + 7] = _top[i] + ABOVE
		_buffer[k + 8] = -sn
		_buffer[k + 9] = 0.0
		_buffer[k + 10] = cs
		_buffer[k + 11] = c.y
		var col: Color = _colour[i]
		_buffer[k + 12] = col.r
		_buffer[k + 13] = col.g
		_buffer[k + 14] = col.b
		_buffer[k + 15] = a
		_buffer[k + 16] = 0.0
		_buffer[k + 17] = 0.0
		_buffer[k + 18] = _frame[i]
		_buffer[k + 19] = 0.0
	multimesh.buffer = _buffer
	multimesh.visible_instance_count = n
