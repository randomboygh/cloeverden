extends RefCounted
## Pixel-perfect oblique 3/4 view. The 3D scene renders into a low-resolution image
## that is scaled up, by a whole number on a computer. The orthographic camera looks straight down,
## and the shaders move every vertex north by its height (`shear`), so on screen a
## cell's top and its south wall are both exactly PIXELS_PER_UNIT pixels square and
## one texel of a 16 px texture is always one pixel. Things that move are snapped to
## 1/16 of a cell; the camera follows smoothly by shifting the upscaled image by the
## leftover fraction of a pixel.

const PIXELS_PER_UNIT := 16.0
## Wanted height of the low-res image; the real one is within about 20% of it.
const TARGET_HEIGHT := 360.0
## Low-res pixels across the short side of a phone: the reference phone, 1200 px wide
## at ×7, about 11 cells.
const PHONE_SIDE := 1200.0 / 7.0
## Extra low-res pixels rendered on each side, room for the sub-pixel camera shift.
const MARGIN := 1
## Height of the camera above the world; it must be above the highest level.
const CAMERA_HEIGHT := 48.0
## Render layers that pick which lights a thing casts its shadow from (each light's
## shadow_caster_mask); everything else is on layer 1 (the ground on LAYER_GROUND) and
## casts from every light.
## The shadow discs under crowns and bushes cast only from the sun and the moon: from
## a fire below a crown they would throw the crown's shadow upward.
const LAYER_SUN_CASTER := 4
## The player's sprite, which the torch in the player's hand does not shade.
const LAYER_PLAYER := 8
## The shadows of the trees drawn in 3D (TreeVolumes, their CASTER copy) from a fire, a torch or a lamp with a real
## shadow (Effects.pick_shadow_fires), whose light the shader takes from where it stands: a chunk's trees by their
## low part alone (TreeVolumes.LOW_CUT, this layer only; Sky.SUN_CASTERS leaves it out), a felled tree's own copy
## whole (on LAYER_SUN_CASTER as well, which the sun and the moon cast from).
const LAYER_TREE_CASTER := 128
## The snowdrifts, on the ground's layer too: the few lamps of lava and crystals (GlowLights) light them and not the ground,
## whose light from those is drawn over its own faces (GlowSkin); a mound would stand dark on it.
const LAYER_DRIFTS := 2
## What is drawn unshaded (particles, the cursor, the fishing line, tracks, labels...),
## put there by `unlit` as it enters the tree. The fires and torches (omni lights) leave
## it out (LIT_BY_FIRES): light does not change how it looks, but the renderer builds
## its shaders anew for each mix of the lights that reach it, and they were a fifth of
## the shaders built ahead (2026-11-06, see ShaderWarmup).
const LAYER_UNLIT := 16
## The layers the fires and torches light: not the unshaded things, nor the shadow
## discs under crowns (unshaded too, which cast only from the sun). What is on a light's own layer (LAYERS_REACH) they
## light by its other one.
const LIT_BY_FIRES := 0xFFFFF & ~(LAYER_UNLIT | LAYER_SUN_CASTER | LAYER_DRIFTS | LAYERS_REACH)
## The ground and the walls of the world (the chunks' meshes and the caps of the view in
## layers) and the grass on it: all a fire or a torch with a real shadow lights itself, the rest it lights
## through its twin, a light without a shadow in the same place (see real_shadow). A light
## with a shadow lights what it reaches in a pass of its own, and the renderer builds that
## pass's shaders for each kind of thing anew (some 50 on a phone at 150-600 ms each
## stopped the game at dusk, 2026-11-08); for the ground alone they are a few.
const LAYER_GROUND := 32
const LIT_BY_SHADOW := LAYER_GROUND
## The things set on the ground (chests, workbenches, lamps, what lies there): lit by a real shadow too
## (shadow_on_things: wherever there is one, from «среднее» of «Качество теней»), so the player's shadow falls on
## them; that builds their shaders of the shadow's pass as well, a few more, behind the loading screen (ShaderWarmup).
const LAYER_THINGS := 64
## The lights set down (lanterns, candles, torches: Props._add_lamp), whose flame burns just over their top: from
## their own light with a real shadow (Effects.pick_shadow_fires) the top threw a dark ring metres round them and the
## model drew black, so a lamp's shadow leaves them out (Effects.LAMP_CASTERS) and its twin lights them; a fire's
## shadow falls from them as from the other things.
const LAYER_LAMP := 256
## The grass, flowers and herbs' shadow twins (ChunkStreamer._caster_twin, «очень высокое» shadows): not from the sun and
## the moon (Sky.SUN_CASTERS), only from a fire, a torch or a lamp with a real shadow while plant_casters holds this
## layer, and only the tall grass and the ears (grass.gdshader folds the rest; user 2026-12-10).
const LAYER_PLANT_CASTER := 512
## LAYER_PLANT_CASTER on «очень высокое» of «Качество теней» (Settings `shadow_quality`), else 0: joined to the shadow
## casters of every fire, torch and lamp with a real shadow (Effects.pick_shadow_fires, Sky._update_torch).
static var plant_casters := 0
## The other players' figures (Others), apart from the rest of the world's first layer: a light in one's hand throws
## its real shadow (from «высокое», Effects.OTHERS_TORCH_CASTERS) of all but them, as the player's own torch leaves
## the player out (Player.TORCH_CASTERS); else the figure holding it would throw its own dark shape behind it.
const LAYER_OTHERS := 1024
## What moves on its own: the animals (their carcasses too), the boats and their oars, the tumbleweeds and the thing
## held for placing. A light with a real shadow does not light them (its twin does, as the player's figure): the
## renderer marks a light's shadow to be drawn again whenever a shadow-casting thing it lights moves (Godot 4.5.1
## renderer_scene_cull.cpp, pairing by the light's cull mask), so an animal walking by a campfire redrew the fire's
## whole cube every frame (town at night: +313,700 shadow primitives and +207 draws a frame, optimization row 24).
## They still cast (shadow_caster_mask), caught up by ShadowRefresh's refreshes as the player's shadow is; the
## player's real shadow no longer darkens them.
const LAYER_MOVING := 2048
## What cooks at a fire (Cooking) hangs round its very light: in the fire's real shadow a pot over the flames left the
## whole camp dark. The fires throw none from it (Effects.FIRE_CASTERS), the sun, the moon and a torch do.
const LAYER_COOKING := 4096
## The layers of the lights with a real shadow that keep to what they reach in the world (ReachLayers), one each:
## REACH_LIGHTS of them from REACH_FIRST on.
const REACH_FIRST := 8192
const REACH_LIGHTS := 7
const LAYERS_REACH := ((1 << REACH_LIGHTS) - 1) * REACH_FIRST
## What such a light lights and casts from by its own layer alone (within): what there is much of round it.
const REACHABLE := LAYER_GROUND | LAYER_THINGS | LAYER_TREE_CASTER | LAYER_PLANT_CASTER
## The benchmark's «as before» (BenchWalker): a real shadow lights LAYER_MOVING too, as it lit the animals on
## LAYER_THINGS before optimization row 24.
static var moving_lit := false
## How many torches, fires and other point lights Android's renderer (Vulkan Mobile) lights
## a mesh with at most: the first it finds of those that reach the mesh, in no order, the
## rest left out. Lights of no energy count too, so they are hidden, and the glows give way
## to the fires (Effects.warm_lights): a player standing by a campfire in a wood of glowing
## mushrooms was lit by eight of them and not by the fire (2026-12-07).
const MOBILE_LIGHTS := 8
## Whether a fire's or a torch's real shadow lights LAYER_THINGS (Settings `shadow_quality` from «среднее»).
static var shadow_on_things := true

## The camera rests turned by whole TURN_STEPs and tilted by whole TILT_STEPs
## (CameraRig turns and tilts between them).
const TURN_STEP := PI / 4.0
const TILT_STEP := 0.25

## The view the shaders draw (see set_view): which way of the world is up on the image
## (x, z), how much the tops are stretched along it and how long a wall of one unit is,
## both 1 in the default view (looking north, 45 degrees down).
static var up := Vector2(0.0, -1.0)
static var right := Vector2(1.0, 0.0)
static var squash := 1.0
static var slope := 1.0
## The world point the picture's pixel grid runs through (set_grid): the camera renders from a whole pixel of it, and
## the shaders snap the trees to it and count the picture's texels from it (the global `grid_origin`, grid_plane in
## common.gdshaderinc). The world's origin while the view rests; while it turns or tilts, a point by the player
## (CameraRig._grid_start): the screen plane turns about the world's origin, thousands of pixels away, so on the
## world's grid every tree's snap and the camera's were a new fraction of a pixel each frame and the trees jumped
## a pixel to and fro against the ground (2026-12-13).
static var grid_origin := Vector3.ZERO
## How much farther a point a world unit from a light can be drawn from it (the most
## the shear stretches a way): torches and fires reach this many times their range in
## the drawn world, and the shaders ring them by the way in the world (light_range,
## light_reach in common.gdshaderinc).
static var light_reach := reach_of(1.0)
## The views the culling boxes must hold (see sheared_box): the one shown and, while
## the camera turns, the one it turns to. Each is [up, squash, slope].
static var box_views: Array = [[Vector2(0.0, -1.0), 1.0, 1.0]]
## The shear of each of box_views as a transform, made once for the views set rather
## than for every box: a turn refits every chunk's boxes at once
## (ChunkStreamer.refit_boxes), ~50 ms a step in the browser when the shear was worked
## out in script for each box.
static var _box_shears: Array[Transform3D] = []
static var _shears_of: Array = []


## A sprite's scale along z, which its flat quad does not use, carries to sprite.gdshader
## (an instance uniform reads 0 in the web build) two things: past 1, in its fraction,
## how much a drawn shadow of a fire or the torch darkens it (FireShadows: shade 1 is
## 1, shade 0.01 is 1.99), and in twice its whole part past that the red flash of a blow
## on an animal (Creatures, 0 to FLASH_STEPS). It never goes under 1: the culling box
## grows with it and an animal's (Creatures._fit, even about z) holds the picture;
## one squeezed to a hundredth along z, or stretched off its foot, hid the animal.
const FLASH_STEPS := 4
## Steps a world unit of incline_sprite, and the most of them it tells.
const INCLINE_STEPS := 16.0
const INCLINE_MOST := 63


## Sets shader parameter `name` of `mat` to `value` unless it already has it: each set packs
## all the material's parameters for the GPU again before its next draw (the water's are many).
static func give(mat: ShaderMaterial, name: StringName, value: Variant) -> void:
	var was = mat.get_shader_parameter(name)
	if typeof(was) == typeof(value) and was == value:
		return
	mat.set_shader_parameter(name, value)


## Colour `c` as a 3D shader's `SRGB` uniform takes it, a vec4 (paint3: a vec3): never as a Color, which Android's
## renderer makes linear on the way and the shader's COMPAT_ALBEDO once more (darker and redder there than on a PC).
static func paint4(c: Color) -> Vector4:
	return Vector4(c.r, c.g, c.b, c.a)


static func paint3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## Draws `sprite` `shade` dark (1: as it is), its flash kept.
static func shade_sprite(sprite: Node3D, shade: float) -> void:
	sprite.basis.z.z = 1.0 + 2.0 * sprite_flash(sprite) + (1.0 - clampf(shade, 0.01, 1.0))


## Flashes `sprite` red `step` FLASH_STEPS-ths (0: not at all), its shade kept.
static func flash_sprite(sprite: Node3D, step: int) -> void:
	sprite.basis.z.z = 2.0 - sprite_shade(sprite) + 2.0 * clampi(step, 0, FLASH_STEPS)


## How many FLASH_STEPS-ths `sprite` is flashed red (see flash_sprite).
static func sprite_flash(sprite: Node3D) -> int:
	return maxi(0, floori((sprite.basis.z.z - 1.0) * 0.5 + 0.001))


## How dark a drawn shadow leaves `sprite` (see shade_sprite).
static func sprite_shade(sprite: Node3D) -> float:
	return clampf(2.0 - (sprite.basis.z.z - 2.0 * sprite_flash(sprite)), 0.0, 1.0)


## Draws `sprite` nearer the camera than it stands, its depth alone: by `lift.y` world units at its middle, `lift.x` at the
## left end of its picture on the screen and `lift.z` at the right one (sprite_incline.gdshaderinc). Told by the first two
## numbers of its z axis, so its scale is set by the axes (`basis.x.x`), never by `scale`, which makes them anew.
static func incline_sprite(sprite: Node3D, lift: Vector3) -> void:
	var steps := Vector3i((lift * INCLINE_STEPS).ceil()).clamp(Vector3i.ZERO, Vector3i.ONE * INCLINE_MOST)
	var x := (steps.x * 64.0 + steps.y) / 65536.0
	var y := steps.z / 1024.0
	var axis := sprite.basis.z
	if axis.x != x or axis.y != y:
		sprite.basis.z = Vector3(x, y, axis.z)


## The lifts incline_sprite gave `sprite`.
static func sprite_incline(sprite: Node3D) -> Vector3:
	var axis := sprite.basis.z
	var first := roundi(axis.x * 65536.0)
	return Vector3(first / 64, first % 64, roundi(axis.y * 1024.0)) / INCLINE_STEPS


## Draws none of emitter `p`'s particles till it first emits. A CPUParticles3D made with
## emitting off draws every one of its `amount` instances from a buffer nothing wrote
## (Godot sets the instances drawn to none only when an emission ends): fresh memory
## is zeros and nothing shows, but after a scene is made anew (a game of one's own,
## then a server) the GPU hands out memory the last scene used, and rain, flames and
## sparks stood about as big yellow wedges, blue lines and black squares (Android and
## PC, 2026-11-15, found by hiding «effects» in «Что рисуется»). Call it after setting
## `amount`, which allocates the buffer anew.
static func blank_particles(p: CPUParticles3D) -> void:
	if not p.emitting:
		RenderingServer.multimesh_set_visible_instances(p.get_base(), 0)


## Upscale factor and low-res image size for a screen. Both sides are even, so the
## camera centre falls on a pixel corner; the image covers the whole screen and is
## cropped by less than 2 * scale screen pixels at the right and bottom. On a computer
## the scale is a whole number picked from the height. `turning` (a phone or a tablet)
## scales by a fraction instead, so the short side shows as much of the world as on the
## reference phone (PHONE_SIDE) whatever the screen and held either way.
## `target_height` is TARGET_HEIGHT divided by the pixel size setting (Settings.PIXEL_SIZES);
## on a computer the setting moves the whole scale picked from the height by whole steps
## (pc_step), as a fraction of the height it gave two sizes the same scale on most windows.
static func layout(screen: Vector2, target_height := TARGET_HEIGHT, turning := false) -> Array:
	var scale: float
	if turning:
		scale = maxf(1.0, minf(screen.x, screen.y) / (PHONE_SIDE * target_height / TARGET_HEIGHT))
	else:
		scale = maxi(1, roundi(screen.y / TARGET_HEIGHT) + pc_step(TARGET_HEIGHT / target_height))
	var w := maxi(2, ceili(screen.x / scale / 2.0) * 2)
	var h := maxi(2, ceili(screen.y / scale / 2.0) * 2)
	return [scale, Vector2i(w, h)]


## The step a computer's scale moves by for a pixel size (Settings.PIXEL_SIZES): −2 and
## −1 for the two smaller ones, 0 for the normal one (1), +1 and +2 for the two larger;
## on a 1080 px window ×1 to ×5.
static func pc_step(pixel_size: float) -> int:
	if pixel_size < 0.8:
		return -2
	if pixel_size < 0.95:
		return -1
	if pixel_size < 1.1:
		return 0
	return 1 if pixel_size < 1.4 else 2


## Orthographic camera size (vertical extent in world units) for a low-res image height.
static func camera_size(image_height: int) -> float:
	return image_height / PIXELS_PER_UNIT


## Sets the view: the camera turned `turn` radians to the left from looking north
## (a quarter turn looks west) and tilted `tilt` steeper: a wall of one cell drawn
## (1 - tilt) as tall, so at the steps CameraRig takes it is a whole number of pixels.
## The camera still looks straight down; the shaders move each point up the image by
## its height (`slope`), so walls get shorter as a steeper camera would draw them,
## while the tops keep their 8 px a cell (`squash` 1) and the pixel grid holds. Sets
## the shader globals too, and `rest_view`, the step the camera is nearest to, by which
## the shaders lay what goes by texels of the picture on the world (rest_plane in
## common.gdshaderinc), so a slope's pattern does not crawl while the view turns.
static func set_view(turn: float, tilt: float) -> void:
	var v := view_of(turn, tilt)
	up = v[0]
	right = Vector2(-up.y, up.x)
	squash = v[1]
	slope = v[2]
	RenderingServer.global_shader_parameter_set("view_up", up)
	RenderingServer.global_shader_parameter_set("view_squash", squash)
	RenderingServer.global_shader_parameter_set("view_slope", slope)
	RenderingServer.global_shader_parameter_set("rest_view", rest_of(turn, tilt))
	light_reach = reach_of(slope)
	RenderingServer.global_shader_parameter_set("light_reach", light_reach)


## Sets the first-person view (CameraRig.first_person): the camera, a perspective one at
## the eyes, looks along `yaw` (radians to the left of north, as a turn), and the shaders
## draw the world as it is: no shear (slope 0, squash 1), and the upright pictures
## (sprites, crowns) turned to face along `yaw`.
static func set_first_person(yaw: float) -> void:
	up = Vector2(-sin(yaw), -cos(yaw))
	right = Vector2(-up.y, up.x)
	squash = 1.0
	slope = 0.0
	RenderingServer.global_shader_parameter_set("view_up", up)
	RenderingServer.global_shader_parameter_set("view_squash", squash)
	RenderingServer.global_shader_parameter_set("view_slope", slope)
	RenderingServer.global_shader_parameter_set("rest_view", Vector3(up.x, up.y, 0.0))
	light_reach = reach_of(slope)
	RenderingServer.global_shader_parameter_set("light_reach", light_reach)


## The most the shear with `s` (see set_view) stretches a way: its larger singular value.
static func reach_of(s: float) -> float:
	return (sqrt(s * s + 4.0) + absf(s)) * 0.5


## The range to give a light that lights `r` world units round it in the world.
static func light_range(r: float) -> float:
	return r * light_reach


## How the lights of torches and fires fall off in Godot (omni_attenuation): as the square of the
## distance, so the attenuation a shader gets tells the distance near the light as well as far
## (light_share in common.gdshaderinc). What they light falls off by the shaders' own gradient.
const LIGHT_DECAY := 2.0
## A light's range in the drawn world goes to the shaders in its light_specular, as range /
## RANGE_CODE (LIGHT_RANGE_CODE in common.gdshaderinc).
const RANGE_CODE := 32.0


## Makes omni `light` reach `drawn` units round it in the drawn world (see light_range), with the
## falloff and the specular by which the shaders read how far it is (light_share in
## common.gdshaderinc). Every light the shaders light by goes through here. Writes only what
## changes: each write of the range re-pairs the light with what it lights.
static func set_light_range(light: OmniLight3D, drawn: float) -> void:
	if not is_equal_approx(light.omni_range, drawn):
		light.omni_range = drawn
	if not is_equal_approx(light.light_specular, drawn / RANGE_CODE):
		light.light_specular = drawn / RANGE_CODE
	if light.omni_attenuation != LIGHT_DECAY:
		light.omni_attenuation = LIGHT_DECAY


## The view of the step the camera turned `turn` and tilted `tilt` rests at or is
## nearest to, as the shaders' `rest_view`: up in x and y, slope in z.
static func rest_of(turn: float, tilt: float) -> Vector3:
	var v := view_of(roundf(turn / TURN_STEP) * TURN_STEP, roundf(tilt / TILT_STEP) * TILT_STEP)
	return Vector3(v[0].x, v[0].y, v[2])


## [up, squash, slope] of a view (see set_view).
static func view_of(turn: float, tilt: float) -> Array:
	return [Vector2(-sin(turn), -cos(turn)), 1.0, 1.0 - tilt]


## Where the shaders draw a world point: moved up the image by its height, the tops
## stretched along it (see set_view; in the default view simply north by its height).
static func shear(p: Vector3) -> Vector3:
	return _shear(p, up, squash, slope)


static func _shear(p: Vector3, u: Vector2, sq: float, sl: float) -> Vector3:
	var s := Vector2(p.x, p.z)
	s += u * (s.dot(u) * (sq - 1.0) + sl * p.y)
	return Vector3(s.x, p.y, s.y)


## The height drawn `far` world units up the picture (shear): a figure and the signs over it are as many pixels tall at any
## tilt of the camera, a height is not. `far` itself where heights are drawn as they are (the first-person view).
static func height_drawn(far: float) -> float:
	return far / slope if slope > 0.0 else far


## The way from a world point to the one drawn `far` world units straight up the picture from it, at any tilt: where what
## hangs over a figure, a beast or a crop stands (their pictures are as tall at any tilt), or the room between a thing's
## top and the mark over it.
static func up_drawn(far: float) -> Vector3:
	return Vector3(0.0, height_drawn(far), 0.0)


## The way from a drawn (sheared) point to another, `d`, as the way between the world points they were: shear
## undone (unshear_dir in common.gdshaderinc). The sun shines in the drawn world (light_dir): what stands in the way
## of its light from a world point lies along unshear_dir of it.
static func unshear_dir(d: Vector3) -> Vector3:
	var s := Vector2(d.x, d.z) - up * (slope * d.y)
	var along := s.dot(up)
	s += up * (along / squash - along)
	return Vector3(s.x, d.y, s.y)


## The box that what a mesh with box `a` draws takes up once the shaders have moved
## each point (shear), in every view of box_views, `margin` world units larger all
## round for what the shaders sway or raise a little (leaves, grass, ice). Set as a
## node's custom_aabb, it lets the camera cull the node exactly as it shows.
static func sheared_box(a: AABB, margin: float) -> AABB:
	if not is_same(_shears_of, box_views):
		_shear_views()
	# shear is linear: x' = A (x, z) + b y, so the engine's box of a transformed box is
	# its box once sheared.
	var out := _box_shears[0] * a
	for i in range(1, _box_shears.size()):
		out = out.merge(_box_shears[i] * a)
	return out.grow(margin)


## The steepest slope the view may tilt to (CameraRig.LOWER steps of TILT_STEP down): the farthest the shear moves a
## point, for each unit of its height.
const STEEPEST := 2.0
## The extra_cull_margin of what goes about the world with no fixed place and is neither lit nor casts a shadow (the
## kite, a cord, weather, a ghost of the plan): the shear of the highest ground, and room.
const CULL_ANYWHERE := 64.0


## The extra_cull_margin, in world units, of a node whose top is `y` high, at any turn and tilt of the camera: the shear
## moves it as far as it is high times the slope, `room` more for how it moves by itself. A node scaled by s needs it
## divided by s. A fixed margin lost what stood high up in a low view: the camera and the lights cull by the box.
static func cull_margin(y: float, room := 8.0) -> float:
	return room + absf(y) * STEEPEST


## Makes _box_shears for box_views: x' = a00 x + b.x y + a01 z, y' = y,
## z' = a01 x + b.y y + a11 z.
static func _shear_views() -> void:
	_shears_of = box_views
	_box_shears.clear()
	for v: Array in box_views:
		var u: Vector2 = v[0]
		var k: float = v[1] - 1.0
		var b: Vector2 = u * float(v[2])
		var a01 := k * u.x * u.y
		_box_shears.append(Transform3D(Basis(Vector3(1.0 + k * u.x * u.x, 0.0, a01), Vector3(b.x, 1.0, b.y),
			Vector3(a01, 0.0, 1.0 + k * u.y * u.y)), Vector3.ZERO))


## Position of a world point on the screen plane, in world units (x right, y down).
static func screen_plane(p: Vector3) -> Vector2:
	var s := shear(p)
	return plane_of(Vector2(s.x, s.z))


## The screen-plane point over the drawn (sheared) point (x, z) `s`, such as the
## camera's position.
static func plane_of(s: Vector2) -> Vector2:
	return Vector2(s.dot(right), -s.dot(up))


## Snaps a world point to 1/16 of a cell, so it lands on whole pixels on screen.
static func snap(p: Vector3) -> Vector3:
	var px := 1.0 / PIXELS_PER_UNIT
	return Vector3(snappedf(p.x, px), snappedf(p.y, px), snappedf(p.z, px))


static func snap_plane(c: Vector2) -> Vector2:
	var px := 1.0 / PIXELS_PER_UNIT
	return Vector2(snappedf(c.x, px), snappedf(c.y, px))


## Screen-plane point `c` snapped to the pixel grid (grid_origin): the camera's whole pixel. The world's own grid
## (snap_plane) while the view rests.
static func snap_grid(c: Vector2) -> Vector2:
	if grid_origin == Vector3.ZERO:
		return snap_plane(c)
	var g := screen_plane(grid_origin)
	return g + snap_plane(c - g)


## Lays the pixel grid through world point `o` (grid_origin), telling the shaders when it moved.
static func set_grid(o: Vector3) -> void:
	if o == grid_origin:
		return
	grid_origin = o
	RenderingServer.global_shader_parameter_set("grid_origin", o)


## The world point at height `y` the shaders draw at screen-plane point `c`: screen_plane undone.
static func world_at(c: Vector2, y: float) -> Vector3:
	var along := (-c.y - slope * y) / squash
	var s := right * c.x + up * along
	return Vector3(s.x, y, s.y)


## Where world point `p` is on the screen plane of view `v` ([up, squash, slope], view_of), as screen_plane in it.
static func plane_in(p: Vector3, v: Array) -> Vector2:
	var u: Vector2 = v[0]
	var s := _shear(p, u, v[1], v[2])
	return Vector2(s.x * -u.y + s.z * u.x, -(s.x * u.x + s.z * u.y))


## The way along the ground (y 0) that moves a point by `d` on the screen plane of view `v`.
static func ground_way(d: Vector2, v: Array) -> Vector3:
	var u: Vector2 = v[0]
	var w := Vector2(-u.y, u.x) * d.x - u * (d.y / float(v[1]))
	return Vector3(w.x, 0.0, w.y)


## Camera transform that shows the screen-plane point `c` (already snapped) in the
## middle of the image.
static func camera_transform(c: Vector2) -> Transform3D:
	var b := Basis(Vector3(right.x, 0.0, right.y), Vector3(up.x, 0.0, up.y), Vector3.UP)
	var s := right * c.x - up * c.y
	return Transform3D(b, Vector3(s.x, CAMERA_HEIGHT, s.y))


## A world direction (x, z) for a direction on the screen (x right, y down), such as
## the way the stick or the keys push.
static func world_dir(d: Vector2) -> Vector2:
	return right * d.x - up * d.y


## A direction on the screen for a world direction (x, z): world_dir undone.
static func screen_dir(d: Vector2) -> Vector2:
	return Vector2(d.dot(right), -d.dot(up))


## View ray through a low-res pixel `offset` from the image centre, for a camera
## centred on screen-plane point `c`. Returns [origin, direction] in the unsheared
## world; the origin is at height `top`.
static func view_ray(c: Vector2, offset: Vector2, top: float) -> Array:
	var q := c + offset / PIXELS_PER_UNIT
	var s := right * q.x - up * q.y - up * slope * top
	# The tops are stretched along `up` by `squash`: undo it.
	s += up * s.dot(up) * (1.0 / squash - 1.0)
	var run := up * slope / squash
	return [Vector3(s.x, top, s.y), Vector3(run.x, -1.0, run.y).normalized()]


## The direction to the sun the shaders must be given for the shadows to fall on the
## ground where they fall in the default view: the light is in the drawn (sheared)
## world too. `to_sun` is the direction in the default view.
static func light_dir(to_sun: Vector3) -> Vector3:
	if to_sun.y <= 0.001:
		return to_sun
	# How far the shadow of a unit of height reaches over the ground in the default
	# view, then where that lies once drawn in this one.
	var w := Vector2(0.0, -1.0) - Vector2(to_sun.x, to_sun.z) / to_sun.y
	var drawn := Vector2(w.x, w.y)
	drawn += up * drawn.dot(up) * (squash - 1.0)
	var run := up * slope - drawn
	return Vector3(run.x * to_sun.y, to_sun.y, run.y * to_sun.y).normalized()


## Upright quad for a pixel-art sprite: one texel per pixel, bottom edge at the origin,
## left and right edges on whole pixels so the sprite stays sharp when the origin is
## snapped.
## With `middle` a column of corners stands over the foot too (incline_sprite).
static func sprite_mesh(width: int, height: int, middle := false) -> ArrayMesh:
	var px := 1.0 / PIXELS_PER_UNIT
	var x0 := -floorf(width / 2.0) * px
	var x1 := x0 + width * px
	var y1 := height * px
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(x0, 0, 0), Vector3(x0, y1, 0), Vector3(x1, y1, 0), Vector3(x1, 0, 0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	if middle:
		var u := -x0 / (x1 - x0)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(x0, 0, 0), Vector3(x0, y1, 0), Vector3(0, y1, 0), Vector3(0, 0, 0),
			Vector3(x1, y1, 0), Vector3(x1, 0, 0)])
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
		arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(0, 0), Vector2(u, 0), Vector2(u, 1), Vector2(1, 0), Vector2(1, 1)])
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 3, 2, 4, 3, 4, 5])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Whether each shader is unshaded, by its code's render modes.
static var _unshaded := {}


## Puts a thing drawn unshaded on LAYER_UNLIT and makes a fire's or a torch's light leave
## those out (LIT_BY_FIRES), as each enters the tree (SceneTree.node_added). Only what
## is on the first layer alone and casts no shadow moves: the layers also pick which
## light a thing casts its shadow from (shadow_caster_mask), and a light leaves out the
## shadows of what it does not light. What is REACHABLE is put on every light's own layer (LAYERS_REACH), so that none
## that keeps to its own passes it by; ReachLayers takes it off those of the lights that do not reach it.
static func unlit(node: Node) -> void:
	if node is OmniLight3D:
		# Only a light that does not pick its layers yet (see real_shadow).
		if (node as OmniLight3D).light_cull_mask == 0xFFFFFFFF:
			(node as OmniLight3D).light_cull_mask = LIT_BY_FIRES
	elif node is GeometryInstance3D and (node as GeometryInstance3D).layers & REACHABLE != 0:
		reach_by(node, LAYERS_REACH)
	elif node is GeometryInstance3D and (node as GeometryInstance3D).layers == 1 \
			and (node as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
			and _drawn_unshaded(node):
		(node as GeometryInstance3D).layers = LAYER_UNLIT


## Puts `g` on the lights' own layers `reach` (of LAYERS_REACH) beside its own, off the others. The renderer alone is
## told: `layers` stays what the node was made with, by which its kind is known.
static func reach_by(g: GeometryInstance3D, reach: int) -> void:
	RenderingServer.instance_set_layer_mask(g.get_instance(), g.layers | reach)


## The layers `mask` (what a light lights or casts from) of a light that keeps to its own layer `own` for what is
## REACHABLE; `mask` as it is with none (0).
static func within(mask: int, own: int) -> int:
	return mask if own == 0 else (mask & ~REACHABLE) | own


## Gives `light` (a fire's or a torch's) a real shadow or takes it away. With one it lights
## the ground alone (and the things with shadow_on_things, see lit_by_shadow) and its twin,
## a child light without a shadow, the rest; twin_follow keeps the twin as bright and as far-reaching.
## `own`: the layer of its own the light keeps to (ReachLayers), 0 for none.
static func real_shadow(light: OmniLight3D, on: bool, own := 0) -> void:
	if light.shadow_enabled != on:
		light.shadow_enabled = on
	var lit := lit_by_shadow(shadow_on_things)
	var mask := within(lit, own) if on else LIT_BY_FIRES
	if light.light_cull_mask != mask:
		light.light_cull_mask = mask
	var twin := light.get_node_or_null(^"Twin") as OmniLight3D
	if twin == null and on:
		twin = OmniLight3D.new()
		twin.name = "Twin"
		twin.shadow_enabled = false
		light.add_child(twin)
	if twin != null and twin.visible != on:
		twin.visible = on
	if twin != null and twin.light_cull_mask != LIT_BY_FIRES & ~lit:
		twin.light_cull_mask = LIT_BY_FIRES & ~lit
	if on:
		twin_follow(light, light.light_energy)


## The layers a real shadow lights: the ground, and the things with `things` (what moves too with moving_lit).
static func lit_by_shadow(things: bool) -> int:
	return LIT_BY_SHADOW | ((LAYER_THINGS | (LAYER_MOVING if moving_lit else 0)) if things else 0)


## The twin of `light` (see real_shadow) burns at `energy`, as far and in the colour of it.
static func twin_follow(light: OmniLight3D, energy: float) -> void:
	var twin := light.get_node_or_null(^"Twin") as OmniLight3D
	if twin == null:
		return
	twin.light_energy = energy
	set_light_range(twin, light.omni_range)
	twin.light_color = light.light_color


static func _drawn_unshaded(g: GeometryInstance3D) -> bool:
	if g is SpriteBase3D:
		return not (g as SpriteBase3D).shaded
	if g is Label3D:
		return not (g as Label3D).shaded
	var mats: Array[Material] = [g.material_override]
	if mats[0] == null:
		mats.clear()
		var mesh: Mesh = null
		if g is MeshInstance3D:
			var mi := g as MeshInstance3D
			mesh = mi.mesh
			if mesh != null:
				for i in mesh.get_surface_count():
					mats.append(mi.get_active_material(i))
		elif g is MultiMeshInstance3D:
			var mm := (g as MultiMeshInstance3D).multimesh
			mesh = mm.mesh if mm != null else null
		elif g is CPUParticles3D:
			mesh = (g as CPUParticles3D).mesh
		if mats.is_empty() and mesh != null:
			for i in mesh.get_surface_count():
				mats.append(mesh.surface_get_material(i))
	if mats.is_empty():
		return false
	for m in mats:
		if not _material_unshaded(m):
			return false
	return true


static func _material_unshaded(m: Material) -> bool:
	if m is BaseMaterial3D:
		return (m as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var shader := (m as ShaderMaterial).shader
		if not _unshaded.has(shader):
			# Every render_mode of the code: a shader with copies (tree_volume.gdshader: only its CASTER copy is
			# unshaded) has one per copy, and the first alone put the trees falling and those of the warm-up where no
			# torch lights them (2026-12-05: their lit shaders built in the game, a 1.4 s stop at dusk).
			var modes := RegEx.create_from_string("render_mode([^;]*);").search_all(shader.code)
			var all := not modes.is_empty()
			for one in modes:
				all = all and "unshaded" in one.get_string(1)
			_unshaded[shader] = all
		return _unshaded[shader]
	return false

