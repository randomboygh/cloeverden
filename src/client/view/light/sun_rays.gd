extends Node3D
## Sunlight among the trees by day (the «Солнечные лучи» setting): god rays, wide soft beams that come down through the
## crowns in groups, a bright one among pale ones side by side, with specks of dust glinting in them and patches of sun where
## they meet the ground. A wood has one group in each square of SQUARE chunks, so a picture shows one or two: at a spot of
## its ground that shows in the picture beside a tree (_group), the same one every time. A beam is held by its foot: the sun
## moves only the way it is drawn (_beam_way), not its patch on the ground. The squares near the player are worked out a few
## a frame within WORK_US, again when their trees or the view change; the shader (sun_rays.gdshader) draws the light. New
## light never jumps in: it is laid into the second of two sets of beams and patches and dissolves in, texel by texel, as
## the old dissolves out over FADE seconds (a beam in both stays as it was), one change at a time. Sky tells how strong and
## what colour it is and where the sun is (see Sky._update_rays). `game` is the Main node.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const SunRaysShader := preload("res://shaders/sun_rays.gdshader")
const EclipseSuns := preload("res://src/client/view/light/eclipse_suns.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")

const CELL := WorldData.CELL
## The player moves this far, in world units, before the light is laid out again.
const MOVE := 2.0
## The beams turn this much in the picture (radians) before the light is laid out again: their dust goes after them.
const TURN := 0.03
## Once they have turned this much (radians) the groups are worked out anew: their feet stand side by side across the way.
const TURN_FEET := 0.17
## A wood has one group of beams in each square of so many chunks a side, and only where so many trees stand in it.
const SQUARE := 2
const WOOD := 5
## How far from its square's middle a group is looked for first, in shares of the square's side: neighbours keep apart.
const OFF_MIDDLE := 0.2
## The trees of a square whose foot is looked at for a group, the nearest to that place first, and how far down the picture
## from the trunk the light falls, in world units.
const LOOKED_AT := 12
const BESIDE := Vector2(1.6, 4.0)
## A group: how many beams, how wide the bright one and the pale ones are, how much of them shows, and the gaps between.
const BEAMS := Vector2i(4, 6)
const BRIGHT_WIDTH := Vector2(1.0, 1.6)
const PALE_WIDTH := Vector2(0.4, 0.9)
const BRIGHT := Vector2(0.85, 1.0)
const PALE := Vector2(0.4, 0.7)
const GAP := Vector2(0.05, 0.35)
## How long a beam is drawn, in world units, and how far along its way its foot stands from the others'.
const LENGTH := Vector2(11.0, 16.0)
const UNEVEN := 1.2
## The patches of sun where a group comes down: discs one over another like lights out of focus, from hardly seen to bright,
## in bunches. How many bunches, how far from the group's foot across the picture and up and down it, and how much lower in
## it (out from under the crown); how many discs in a bunch, how far from its middle at most, how wide, and how much of each
## shows (more pale ones than bright).
const BUNCHES := Vector2i(4, 6)
const BUNCH_OFF := Vector2(3.4, 2.4)
const BUNCH_DOWN := 1.4
const PATCHES := Vector2i(9, 14)
const PATCH_OFF := 1.25
const PATCH_WIDTH := Vector2(0.5, 0.85)
const PATCH_LIGHT := Vector2(0.15, 1.0)
## How far the beams' way in the picture is from a handsome slant to the sun's own (0..1), see _beam_way.
const LEAN := 0.75
## How high over its foot a beam's top is, as far as what hides what goes: over the tallest crowns.
const OVER_CROWNS := 24.0
const MAX_BEAMS := 128
const MAX_PATCHES := 768
## Floats of one instance in a MultiMesh's buffer: a transform (12) and a colour (4).
const INSTANCE_FLOATS := 16
## How high over a spot crowns are looked for that hide it (_seen), in world units.
const SEEN_ABOVE := 12.0
## Specks of dust a beam gives the motes to come from for each world unit of its width.
const DUST_SPECKS := 12
## Microseconds a frame spends on working out groups; a frame that runs over gives the frames after it that much less
## (_owed).
const WORK_US := 500
## Milliseconds after which squares whose land was not laid out yet are looked at again.
const AGAIN_MS := 1000
## Seconds new light takes to dissolve in, and the old out.
const FADE := 1.5


var game
## How strong the light is (0 none) and its colour, and the way to the sun.
var amount := 0.0
var color := Color(1.0, 0.95, 0.8)
var to_sun := Vector3.UP
## How much of the sun the moon covers (Clock.eclipse): the patches turn into its crescents.
var eclipse := 0.0
## The moon is on its way out (Clock.eclipse_passing).
var passing := false
## The suns under the trees while an eclipse lasts, made with the first one.
var suns: EclipseSuns
## Two sets of beams and patches (see FADE): the light shown now is in set _front.
var beams: Array[MultiMeshInstance3D] = []
var patches: Array[MultiMeshInstance3D] = []
var motes: CPUParticles3D
var _mats: Array[ShaderMaterial] = []
var _front := 0
## How far set _front has dissolved in (1 done), and the light waiting to be shown
## after it: [beams' data, patches' data] or empty.
var _fade := 1.0
var _waiting := []
## The light set _front shows: [beams' data, patches' data].
var _shown := [PackedFloat32Array(), PackedFloat32Array()]
## The groups of the squares near worked out so far: {square: Group}.
var _groups := {}
## The squares near, nearest first, and the next to be looked at.
var _squares: Array[Vector2i] = []
var _next := 0
## When (ms) to look at the squares again, some of whose land was not laid out yet; 0 for not at all.
var _again_at := 0
## A group was worked out since the light was laid out last.
var _worked := false
## Where, for what view, for which of the world's trees (WorldData.trees_changed) and for what way of the beams the light
## was laid out last.
var _laid_at := Vector3.INF
var _laid_view := []
var _laid_trees := []
var _laid_way := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
## The light last given to the materials: [its amount in 512ths, its colour as 32 bits, the beams' way in the picture, the
## eclipse in 256ths]; given again only when it changes. Whether the light showed last (-1 unknown).
var _given := []
var _was_on := -1
## Microseconds the frames before ran over WORK_US, taken off the next frames' work.
var _owed := 0


## The light in one square of the world (_group).
class Group:
	## What it was worked out for: how many trees stood in the square, the view (its up, squash and slope) and the way of
	## the beams.
	var trees := 0
	var view := []
	var way := Vector2.ZERO
	## The beams and the patches as MultiMesh.buffer has them (INSTANCE_FLOATS each).
	var beams := PackedFloat32Array()
	var patches := PackedFloat32Array()


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


func _ready() -> void:
	for i in 2:
		var beam_mat := _material(0)
		var patch_mat := _material(1)
		_mats.append_array([beam_mat, patch_mat])
		beams.append(_instances(MAX_BEAMS, beam_mat))
		patches.append(_instances(MAX_PATCHES, patch_mat))
	motes = CPUParticles3D.new()
	motes.amount = 128
	motes.lifetime = 4.0
	motes.local_coords = false
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	motes.emission_points = PackedVector3Array([Vector3.ZERO])
	motes.direction = Vector3.UP
	motes.spread = 180.0
	motes.initial_velocity_min = 0.04
	motes.initial_velocity_max = 0.14
	motes.gravity = Vector3(0.0, -0.015, 0.0)
	# Each speck glints a few times as it turns in the light, between dim drifting.
	motes.color_ramp = Gradient.new()
	motes.color_ramp.offsets = PackedFloat32Array([0.0, 0.12, 0.2, 0.32, 0.45, 0.55, 0.68, 0.8, 1.0])
	var glint := Color(1.0, 0.97, 0.85, 1.0)
	var dim := Color(1.0, 0.92, 0.75, 0.3)
	motes.color_ramp.colors = PackedColorArray([Color(1, 0.92, 0.75, 0), glint, dim, dim, glint, dim, dim, glint, Color(1, 0.92, 0.75, 0)])
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE / PixelView.PIXELS_PER_UNIT
	var m := ShaderMaterial.new()
	m.shader = ParticleShader
	m.set_shader_parameter("brightness", 1.6)
	quad.material = m
	motes.mesh = quad
	motes.extra_cull_margin = 32.0
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.emitting = false
	add_child(motes)
	PixelView.blank_particles(motes)


func _material(mode: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SunRaysShader
	m.set_shader_parameter("mode", mode)
	return m


func _instances(count: int, mat: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _quad()
	mm.instance_count = count
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shaders put each one where it falls in the view.
	node.extra_cull_margin = 16384.0
	add_child(node)
	return node


## A quad x -0.5..0.5, y 0..1, which the shader lays along a beam or on the ground.
static func _quad() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _process(delta: float) -> void:
	var on := amount > 0.0 and game != null and game.player != null and to_sun.y > 0.05
	if int(on) != _was_on:
		_was_on = int(on)
		for node in beams + patches:
			node.visible = on
	if motes.emitting != on:
		motes.emitting = on
	if not on:
		if suns != null:
			suns.visible = false
		return
	if eclipse > 0.0 and suns == null:
		suns = EclipseSuns.new(self)
		add_child(suns)
	if suns != null:
		suns.update(eclipse, passing)
	var t := Time.get_ticks_usec()
	var way := _beam_way(to_sun)
	var given := [roundi(amount * 512.0), color.to_rgba32(), way, roundi(eclipse * 256.0)]
	if given != _given:
		_given = given
		for m in _mats:
			m.set_shader_parameter("amount", amount)
			m.set_shader_parameter("light_color", PixelView.paint3(color))
			m.set_shader_parameter("beam_way", way)
			m.set_shader_parameter("eclipse", eclipse)
	if _fade < 1.0:
		_dissolve(minf(_fade + delta / FADE, 1.0))
	var p: Vector3 = game.player.position
	var view := _view()
	var trees := [game.world.get_instance_id(), game.world.trees_changed]
	if p.distance_to(_laid_at) >= MOVE or view != _laid_view or trees != _laid_trees \
			or absf(way.angle_to(_laid_way)) >= TURN or (_again_at > 0 and Time.get_ticks_msec() >= _again_at):
		_look_round(p, view, trees)
		_lay_out(p, way)
	else:
		if _owed < WORK_US:
			_work_out(t, WORK_US - _owed)
		if _worked and _next >= _squares.size():
			_lay_out(p, way)
	# All this frame's time counts, a laying out anew after a step too.
	_owed = maxi(_owed + Time.get_ticks_usec() - t - WORK_US, 0)
	if game.hud != null:
		game.perf.note("sun rays", t)


## Set _front dissolved in as far as `fade` (0..1), the other out; when it is done,
## the light waiting (see _show) comes next.
func _dissolve(fade: float) -> void:
	_fade = fade
	# The front shows where a texel's dither is under `fade`, the back where it is not:
	# a beam in both is drawn once at every texel all along.
	for m in _mats:
		m.set_shader_parameter("fade", fade)
	for i in 2:
		_mats[i * 2].set_shader_parameter("fade_out", i != _front)
		_mats[i * 2 + 1].set_shader_parameter("fade_out", i != _front)
	if fade >= 1.0:
		var back := 1 - _front
		beams[back].multimesh.visible_instance_count = 0
		patches[back].multimesh.visible_instance_count = 0
		if not _waiting.is_empty():
			var next: Array = _waiting
			_waiting = []
			_show(next[0], next[1])


## Shows the light in `beam_data` and `patch_data` (see _put): dissolved in over FADE
## (after the change under way, if one is), or `at_once`.
func _show(beam_data: PackedFloat32Array, patch_data: PackedFloat32Array, at_once := false) -> void:
	if at_once:
		_waiting = []
		_shown = [beam_data, patch_data]
		_fill(beams[_front].multimesh, beam_data, MAX_BEAMS)
		_fill(patches[_front].multimesh, patch_data, MAX_PATCHES)
		_dissolve(1.0)
		return
	if _fade < 1.0:
		_waiting = [beam_data, patch_data]
		return
	if beam_data == _shown[0] and patch_data == _shown[1]:
		return
	_shown = [beam_data, patch_data]
	_front = 1 - _front
	_fill(beams[_front].multimesh, beam_data, MAX_BEAMS)
	_fill(patches[_front].multimesh, patch_data, MAX_PATCHES)
	_dissolve(0.0)


## Finds the squares whose light can reach the picture of a player at `p`, for the view `view` (_view) and the trees `trees`
## (see _laid_trees). The groups there already stay until they are worked out anew.
func _look_round(p: Vector3, view: Array, trees: Array) -> void:
	var had := _groups if not _laid_trees.is_empty() and trees[0] == _laid_trees[0] else {}
	_laid_at = p
	_laid_view = view
	_laid_trees = trees
	_next = 0
	_again_at = 0
	var side := WorldData.CHUNK * SQUARE * CELL
	var reach := _picture(p).size.length() * 0.5 + LENGTH.y
	var keys := []
	var from := Vector2i(floori((p.x - reach) / side), floori((p.z - reach) / side))
	var to := Vector2i(floori((p.x + reach) / side), floori((p.z + reach) / side))
	for z in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			keys.append([Vector2((x + 0.5) * side - p.x, (z + 0.5) * side - p.z).length_squared(), Vector2i(x, z)])
	keys.sort()
	_squares.clear()
	_groups = {}
	for k: Array in keys:
		_squares.append(k[1])
		if had.has(k[1]):
			_groups[k[1]] = had[k[1]]


## Works out the groups of the squares near that have none for their trees, the view (what shows of the ground goes by it)
## and the way of the beams now until `budget` microseconds have gone since `t0`, the nearest first.
func _work_out(t0: int, budget: int) -> void:
	var view := _laid_view.slice(0, 3)
	while _next < _squares.size() and Time.get_ticks_usec() - t0 < budget:
		var square := _squares[_next]
		_next += 1
		var had: Group = _groups.get(square)
		var trees := _tree_count(square)
		if trees < 0:
			_again_at = Time.get_ticks_msec() + AGAIN_MS
			continue
		if had == null or had.view != view or absf(had.way.angle_to(_laid_way)) >= TURN_FEET or had.trees != trees:
			_groups[square] = _group(game.world, square, _laid_way)
			_groups[square].view = view
			_worked = true


## Works out the light all round at once and lays it out (the screenshots, which take a picture before the game would have
## worked it all out); false when the light is off.
func finish() -> bool:
	if not beams[0].visible or game == null or game.player == null:
		return false
	var p: Vector3 = game.player.position
	_look_round(p, _view(), [game.world.get_instance_id(), game.world.trees_changed])
	_laid_way = _beam_way(to_sun)
	_work_out(Time.get_ticks_usec(), 1 << 40)
	_lay_out(p, _laid_way, true)
	return true


## What of the view the light's place in the picture goes by.
func _view() -> Array:
	return [PixelView.up, PixelView.squash, PixelView.slope, game.view.image_size]


## The way the shafts run down: the sun's light's.
func _shaft_way() -> Vector3:
	return Vector3(-to_sun.x, -maxf(to_sun.y, 0.05), -to_sun.z).normalized()


## Which way the beams of a sun toward `sun` run on the screen plane (world x, z): from its side and always from above, LEAN
## of the way from a handsome slant (45 to 90 degrees, the steeper the less the sun is aside) to the light's own as the view
## draws it. (That own way lies level in the picture in the morning, when the light goes as far up the land as it comes
## down, and bare shafts of light were bright lines ruled over snow and grass.)
static func _beam_way(sun: Vector3) -> Vector2:
	var aside := Vector2(sun.x, sun.z).dot(PixelView.right)
	var handsome := 90.0 - 48.0 * minf(absf(aside) * 1.1, 1.0)
	var run := PixelView.shear(-sun)
	var flat := Vector2(run.x, run.z)
	var own := rad_to_deg(atan2(absf(flat.dot(PixelView.up)), absf(flat.dot(PixelView.right))))
	# (Where the light runs at the eye its way in the picture is short and swings fast.)
	var slant := deg_to_rad(lerpf(handsome, own, LEAN * smoothstep(0.08, 0.3, flat.length())))
	return PixelView.right * (-signf(aside) * cos(slant)) - PixelView.up * sin(slant)


## The picture round a player at `p` in screen-plane world units, grown by MOVE (the player walks that far before the
## light is laid out again).
func _picture(p: Vector3) -> Rect2:
	var half: Vector2 = Vector2(game.view.image_size) / PixelView.PIXELS_PER_UNIT * 0.5 + Vector2.ONE * MOVE
	return Rect2(PixelView.screen_plane(p) - half, half * 2.0)


## The chunks of square `square`.
static func _chunks(square: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for z in SQUARE:
		for x in SQUARE:
			out.append(square * SQUARE + Vector2i(x, z))
	return out


## How many trees stand in square `square`; -1 while a chunk of it is not laid out yet (its trees may be known already).
func _tree_count(square: Vector2i) -> int:
	var n := 0
	for key in _chunks(square):
		var chunk: WorldData.Chunk = game.world.chunk_at(key.x << WorldData.SHIFT, key.y << WorldData.SHIFT)
		if chunk == null or not chunk.final:
			return -1
		n += game.world.trees_in(key).size()
	return n


## The light of square `square` of world `w` for beams running `way`: one group of beams in a wood, none where few trees
## stand. Its foot stands under a tree near the square's middle (OFF_MIDDLE) in the picture, on ground no crown hides if
## there is any, else its beams go into the leaves.
func _group(w, square: Vector2i, way: Vector2) -> Group:
	var out := Group.new()
	out.way = way
	var rng := _rng
	rng.seed = hash(square)
	var side := WorldData.CHUNK * SQUARE * CELL
	var middle := (Vector2(square) + Vector2(0.5 + rng.randf_range(-OFF_MIDDLE, OFF_MIDDLE),
		0.5 + rng.randf_range(-OFF_MIDDLE, OFF_MIDDLE))) * side
	var trees := []
	for key in _chunks(square):
		for col: Vector2i in w.trees_in(key):
			var at := (Vector2(col) + Vector2(0.5, 0.5)) * CELL
			trees.append([at.distance_squared_to(middle), at])
	out.trees = trees.size()
	if trees.size() < WOOD:
		return out
	trees.sort()
	var foot := Vector2.INF
	for i in mini(LOOKED_AT, trees.size()):
		var at: Vector2 = trees[i][1] - PixelView.up * rng.randf_range(BESIDE.x, BESIDE.y)
		var ground := _ground(w, at)
		if ground <= -INF:
			continue
		var seen := _seen(w, Vector3(at.x, ground, at.y), 2.0)
		if seen or foot == Vector2.INF:
			foot = at
		if seen:
			break
	if foot != Vector2.INF:
		_fill_group(w, out, foot)
	return out


## The beams and patches of group `out` with its middle at `foot` (world x, z): side by side across their way.
func _fill_group(w, out: Group, foot: Vector2) -> void:
	var rng := _rng
	var count := rng.randi_range(BEAMS.x, BEAMS.y)
	var bright := rng.randi() % count
	var widths := []
	var all := 0.0
	for i in count:
		var span := BRIGHT_WIDTH if i == bright else PALE_WIDTH
		widths.append(rng.randf_range(span.x, span.y))
		all += widths[i]
	var aside := Vector2(-out.way.y, out.way.x)
	var x := -0.5 * all
	for i in count:
		var width: float = widths[i]
		var strength := rng.randf_range(BRIGHT.x, BRIGHT.y) if i == bright else rng.randf_range(PALE.x, PALE.y)
		var phase := rng.randf()
		x += width * 0.5
		var at := foot + aside * x + out.way * rng.randf_range(-UNEVEN, UNEVEN)
		x += width * 0.5 + rng.randf_range(GAP.x, GAP.y)
		var ground := _ground(w, at)
		if ground <= -INF:
			continue
		var length := rng.randf_range(LENGTH.x, LENGTH.y)
		_put(out.beams, Vector3(at.x, ground, at.y), Color(width, length, phase, strength))
	for i in rng.randi_range(BUNCHES.x, BUNCHES.y):
		var aim := _within(rng) * BUNCH_OFF
		var bunch := foot + PixelView.right * aim.x + PixelView.up * (aim.y - BUNCH_DOWN)
		for k in rng.randi_range(PATCHES.x, PATCHES.y):
			var spot := bunch + _within(rng) * PATCH_OFF
			var look := Color(rng.randf_range(PATCH_WIDTH.x, PATCH_WIDTH.y), 0.0, rng.randf(),
				lerpf(PATCH_LIGHT.x, PATCH_LIGHT.y, pow(rng.randf(), 1.6)))
			var ground := _ground(w, spot)
			if ground > -INF:
				_put(out.patches, Vector3(spot.x, ground, spot.y), look)


## A point within a unit of nought, the oftener the nearer to it.
static func _within(rng: RandomNumberGenerator) -> Vector2:
	return Vector2.from_angle(rng.randf() * TAU) * rng.randf()


## Adds one instance at `at` in `look` to MultiMesh data `data`: a transform (no turn)
## and a colour, as MultiMesh.buffer lays them out.
static func _put(data: PackedFloat32Array, at: Vector3, look: Color) -> void:
	data.append_array(PackedFloat32Array([1.0, 0.0, 0.0, at.x, 0.0, 1.0, 0.0, at.y, 0.0, 0.0, 1.0, at.z,
		look.r, look.g, look.b, look.a]))


## Lays the groups that show in the picture round the player at `p` out, as far as they are worked out, the nearest first,
## for beams running `way` (_beam_way); dissolved in (see _show), or `at_once`.
func _lay_out(p: Vector3, way: Vector2, at_once := false) -> void:
	_worked = false
	_laid_way = way
	var picture := _picture(p)
	var beam_data := PackedFloat32Array()
	var patch_data := PackedFloat32Array()
	var dust := PackedVector3Array()
	for square in _squares:
		var group: Group = _groups.get(square)
		if group == null or group.beams.is_empty() or not picture.intersects(_shown_rect(group, way)):
			continue
		if beam_data.size() + group.beams.size() > MAX_BEAMS * INSTANCE_FLOATS \
				or patch_data.size() + group.patches.size() > MAX_PATCHES * INSTANCE_FLOATS:
			break
		beam_data.append_array(group.beams)
		patch_data.append_array(group.patches)
		_dust_in(dust, group, way, picture)
	_show(beam_data, patch_data, at_once)
	if dust.is_empty():
		dust.append(Vector3(p.x, -1000.0, p.z))
	motes.emission_points = dust


## The screen-plane rectangle round the beams of `group` running `way`.
static func _shown_rect(group: Group, way: Vector2) -> Rect2:
	var data := group.beams
	var rect := Rect2(PixelView.screen_plane(Vector3(data[3], data[7], data[11])), Vector2.ZERO)
	for i in range(0, data.size(), INSTANCE_FLOATS):
		var foot := PixelView.screen_plane(Vector3(data[i + 3], data[i + 7], data[i + 11]))
		rect = rect.expand(foot).expand(foot - PixelView.plane_of(way) * data[i + 13])
	return rect.grow(BRIGHT_WIDTH.y)


## Adds to `dust` the places in the beams of `group` running `way` where specks of dust show in `picture`: world points
## drawn on them.
func _dust_in(dust: PackedVector3Array, group: Group, way: Vector2, picture: Rect2) -> void:
	var data := group.beams
	var aside := Vector2(-way.y, way.x)
	for i in range(0, data.size(), INSTANCE_FLOATS):
		_rng.seed = hash(data[i + 14])
		for k in ceili(DUST_SPECKS * data[i + 12]):
			var along := _rng.randf_range(0.05, 0.85)
			var drawn := aside * (_rng.randf_range(-0.4, 0.4) * data[i + 12]) - way * (along * data[i + 13])
			var at := Vector3(data[i + 3], data[i + 7], data[i + 11]) \
				+ PixelView.unshear_dir(Vector3(drawn.x, along * OVER_CROWNS + 0.5, drawn.y))
			if picture.has_point(PixelView.screen_plane(at)):
				dust.append(at)


## Hands the instances in `data` (see _put) to MultiMesh `mm` of `most` instances at
## once, the rest of its buffer left as it was and not drawn (`data` itself is left as it is).
static func _fill(mm: MultiMesh, data: PackedFloat32Array, most: int) -> void:
	var n := data.size() / INSTANCE_FLOATS
	if n > 0:
		var all := data.duplicate()
		all.resize(most * INSTANCE_FLOATS)
		mm.buffer = all
	mm.visible_instance_count = n


## World point `p` shows in the picture: nothing stands over it on the way to the
## camera (the view now), looked at from `from` levels up (2 for the ground: a step of
## the ground in front hides little of it) to SEEN_ABOVE world units higher.
func _seen(w, p: Vector3, from: float) -> bool:
	var run := PixelView.up * PixelView.slope / PixelView.squash
	var way := Vector3(-run.x, 1.0, -run.y) * CELL
	var at := p + way * from
	while at.y - p.y < SEEN_ABOVE:
		if w.get_cell(floori(at.x / CELL), floori(at.y / CELL), floori(at.z / CELL)) != Mat.AIR:
			return false
		at += way
	return true


## The height of the ground a walker stands on at world point `at`, -INF over water.
func _ground(w, at: Vector2) -> float:
	var h: float = w.ground_height(at.x / CELL, at.y / CELL)
	return h * CELL if h >= 0.0 else -INF
