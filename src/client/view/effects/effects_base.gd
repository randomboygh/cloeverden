extends Node3D
## Effects, part 1 (see effects.gd): the scripts they use, the fields every later part
## reads (enabled, rng, the anchored lights), and the helpers that make the particles
## (_emitter, _ramp, _curve, _star, _fogged, _brightness) and keep lights over their
## places of the world as the view turns (anchor, reanchor).

const PixelView := preload("res://src/client/common/pixel_view.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")
const Mat := preload("res://src/shared/content/materials.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Items := preload("res://src/shared/content/items.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const GlowSkin := preload("res://src/client/view/light/glow_skin.gd")
const GlowLights := preload("res://src/client/view/light/glow_lights.gd")
const Wisps := preload("res://src/client/view/effects/wisps.gd")
const LavaVents := preload("res://src/client/view/effects/lava_vents.gd")
const CraterFires := preload("res://src/client/view/effects/crater_fires.gd")
const SkyLanternView := preload("res://src/client/view/effects/sky_lantern_view.gd")
const BurningShots := preload("res://src/client/view/effects/burning_shots.gd")
const WhirlAir := preload("res://src/client/view/effects/whirl_air.gd")
const FallBow := preload("res://src/client/view/effects/fall_bow.gd")
const WindowGlow := preload("res://src/client/view/light/window_glow.gd")

const PX := 1.0 / 16.0
const CELL := WorldData.CELL
## The pixels of a star sparkle (see _star).
const STAR := [
	"..x..",
	"..x..",
	"xxoxx",
	"..x..",
	"..x..",
]
## A small one (the dew's glints, _make_dew).
const SMALL_STAR := [
	".x.",
	"xox",
	".x.",
]
## A bigger star (Effects.glint `big`: ore through stone, OreSense): longer arms, a white heart.
const BIG_STAR := [
	"...x...",
	"...x...",
	"..xox..",
	"xxoooxx",
	"..xox..",
	"...x...",
	"...x...",
]

## Lights that stay over a place of the world, with that place: [light, world point, range, how far before and over it
## the light shines from (light_before)].
## Lights live where the shaders draw (PixelView.shear), so they move when the
## camera turns (see reanchor).
var _anchored := []
## The effects setting: off stops the weather and the ambient particles.
var enabled := true
var rng := RandomNumberGenerator.new()
## The open sky's light last given to the weather's particles' materials (Effects.update;
## -1 before the first): set again only when it changes (WA-032); the tufts off a beast
## struck take it too.
var _light_given := -1.0


## How much the fog on the ground veils a fire's flames and sparks (particle.gdshader
## `fogged`; smoke takes it fully): half, so a fire's own light still shows through it.
const FLAME_FOG := 0.5


## Lets the fog on the ground veil `p` by `share` (particle.gdshader `fogged`), as it veils
## the campfire's stones and the player beside it.
static func _fogged(p: CPUParticles3D, share := FLAME_FOG) -> void:
	((p.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("fogged", share)


## Emitter `p` (made by _emitter, whose default is the weather's: sky only) burns under a roof too: a fireplace in a
## house, a campfire in a cave, a candle on a table, a torch held indoors. The cut over the player's head takes each of
## its particles whole or not at all by its foot (particle.gdshader `foot_cut`).
static func _indoors(p: CPUParticles3D) -> void:
	var mat := (p.mesh as QuadMesh).material as ShaderMaterial
	mat.set_shader_parameter("sky_only", 0.0)
	mat.set_shader_parameter("foot_cut", 1.0)


## Sets how bright emitter `p` (made by _emitter) draws its particles.
static func _brightness(p: CPUParticles3D, b: float) -> void:
	((p.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("brightness", b)


func _emitter(amount: int, lifetime: float, size: Vector2, brightness: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emitting = false
	var quad := QuadMesh.new()
	quad.size = size
	var mat := ShaderMaterial.new()
	mat.shader = ParticleShader
	mat.set_shader_parameter("brightness", brightness)
	mat.set_shader_parameter("sky_only", 1.0)
	quad.material = mat
	p.mesh = quad
	p.extra_cull_margin = PixelView.CULL_ANYWHERE
	# Pixel specks throw no shadow worth a pass of the sun's or a fire's.
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	PixelView.blank_particles(p)
	return p


## A star sparkle: a cross of pixels, its middle white (see sack_glow); `shape` another such.
static func _star(shape: Array = STAR) -> ImageTexture:
	var n := shape.size()
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in n:
		for x in n:
			match shape[y][x]:
				"o":
					img.set_pixel(x, y, Color(1, 1, 1, 1))
				"x":
					img.set_pixel(x, y, Color(0.8, 0.8, 0.8, 1))
	return ImageTexture.create_from_image(img)


func _ramp(colors: Array) -> Gradient:
	var g := Gradient.new()
	var offsets := PackedFloat32Array()
	for i in colors.size():
		offsets.append(float(i) / (colors.size() - 1))
	g.offsets = offsets
	g.colors = PackedColorArray(colors)
	return g


func _curve(values: Array) -> Curve:
	var c := Curve.new()
	for i in values.size():
		c.add_point(Vector2(float(i) / (values.size() - 1), values[i]))
	return c


## The flames of the shots that burn (BurningShots), made by Effects.
var burning_shots: BurningShots
## The sky lanterns let go near (SkyLanternView), made by Effects.
var lanterns: SkyLanternView


## Puts omni `light` over world point `p` as the shaders draw it, lighting as far round
## it as its range is now (PixelView.light_range), and keeps it so when the view changes.
func anchor(light: OmniLight3D, p: Vector3) -> void:
	var a := [light, p, light.omni_range, Vector2.ZERO]
	_anchored.append(a)
	light.set_meta(&"anchor", a)
	light.position = PixelView.shear(p)
	PixelView.set_light_range(light, PixelView.light_range(light.omni_range))


## Moves anchored `light` to the place `p` (see anchor), the view's shear applied.
func move_anchor(light: OmniLight3D, p: Vector3) -> void:
	light.position = PixelView.shear(p)
	for a: Array in _anchored:
		if a[0] == light:
			a[1] = p
			light.position = _seat(a)


## Anchored `light` shines from off its place, so that it falls on the near sides and the tops of what hangs round it
## (Cooking): `before.x` towards the eye, however the view is turned, and `before.y` higher (world units); Vector2.ZERO is
## the place itself.
func light_before(light: OmniLight3D, before: Vector2) -> void:
	for a: Array in _anchored:
		if a[0] == light and a[3] != before:
			a[3] = before
			light.position = _seat(a)


## Where the light of anchor `a` stands in the view as it is now.
static func _seat(a: Array) -> Vector3:
	return PixelView.shear(_stand(a))


## Where the light of anchor `a` stands in the world.
static func _stand(a: Array) -> Vector3:
	var before: Vector2 = a[3]
	return a[1] + Vector3(-PixelView.up.x * before.x, before.y, -PixelView.up.y * before.x)


## Changes how far round its place anchored `light` lights (world units before
## PixelView.light_range), now and when the view changes.
func set_reach(light: OmniLight3D, reach: float) -> void:
	for a: Array in _anchored:
		if a[0] == light:
			a[2] = reach
	PixelView.set_light_range(light, PixelView.light_range(reach))


## Puts the anchored lights where the view now draws their places; forgets the freed.
func reanchor() -> void:
	var kept := []
	for a: Array in _anchored:
		if is_instance_valid(a[0]):
			a[0].position = _seat(a)
			PixelView.set_light_range(a[0], PixelView.light_range(a[2]))
			kept.append(a)
	_anchored = kept
