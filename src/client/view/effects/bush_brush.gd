extends Node
## A bush answers someone walking through it (the user's pick, 2026-12-05, effect 27):
## it sways, a lean away from the walker that rocks back and dies away, and sheds a bit
## by the weather: a leaf in fair weather (none off a bush gone bare), a few drops in
## and after rain, a puff of snow while snow lies on it. Every stride near the player
## (Tracks.strode: the player's and the beasts') is looked at; a bush within reach of
## the feet shakes through TreeHits.sway (tree_volume.gdshader's `shakes`, the same
## lean as a tree under the axe, lower and slower). Cheap: a few dictionary lookups a
## stride, pools of LEAF_EMITTERS and SPECK_EMITTERS small emitters.
## Held by Effects (`bushes`).

const Bushes := preload("res://src/shared/content/bushes.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const TreeHits := preload("res://src/client/view/effects/tree_hits.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
## How far from a bush's middle the feet brush it (world units, at a person's size).
const REACH := 0.45
## How far over or under its foot the feet still reach it (world units).
const REACH_UP := 0.6
## The sway: the top's first lean (times TreeHits.SHAKE_PX), to and fro a second, how
## fast it dies away, how long it lasts (s) and how soon a stride starts it again (s).
const LEAN := 1.0
const HZ := 2.2
const DAMP := 1.6
const TIME := 1.8
const AGAIN := 0.6
## The share of strides through a bush that shed something, and the least seconds
## between two sheds of one bush.
const SHED_CHANCE := 0.8
const SHED_GAP := 0.7
## Snow lying (Clock.snow) from which a bush carries snow (SEASON_SNOW_FIRST in
## tree_seasons.gdshaderinc), rain or wetness from which it drips.
const SNOW_FROM := 0.05
const RAIN_FROM := 0.15
const WET_FROM := 0.3
## Specks (drops, snow) at once, and the emitters used in turn.
const SPECKS_MOST := 12
const SPECK_EMITTERS := 2
const DROP_COLOUR := Color(0.85, 0.93, 1.0, 1.0)
const SNOW_COLOUR := Color(0.96, 0.97, 1.0, 1.0)
## A leaf off a bush is tossed up out of it (TreeHits' leaves fall from high crowns), drifts
## down slowly and lies a moment: seconds, its toss (world units a second), its fall.
const LEAF_EMITTERS := 2
const LEAF_TIME := 2.4
const LEAF_TOSS := Vector2(1.2, 1.8)
const LEAF_FALL := 0.6
const PALE := Color(0.78, 0.84, 0.42)

var game
var fx
## Bush cell -> Time.get_ticks_msec() of its last shed.
var _shed := {}
var _specks: Array[CPUParticles3D] = []
var _leaves: Array[CPUParticles3D] = []
var _next_leaf := 0
var _next := 0
var rng := RandomNumberGenerator.new()


func _init(g, effects) -> void:
	game = g
	fx = effects
	rng.randomize()


## A stride at world point `feet` toward `heading` (x east, y south), `scale` times a
## person's size (Tracks.strode): the bushes it brushes sway and may shed.
func stride(feet: Vector3, heading: Vector2, scale: float) -> void:
	var w = game.world
	if w == null or w.bushes.is_empty():
		return
	var reach := REACH * clampf(scale, 0.5, 1.6)
	var c := Vector3i((feet / CELL).floor())
	for dy in range(-1, 2):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var cell := c + Vector3i(dx, dy, dz)
				if not w.bushes.has(cell):
					continue
				var foot: Vector3 = Foliage.bush_foot(w, cell)
				if Vector2(foot.x - feet.x, foot.z - feet.z).length() > reach or absf(foot.y - feet.y) > REACH_UP:
					continue
				_brush(cell, int(w.bushes[cell]), foot, heading, scale)


func _brush(cell: Vector3i, type: int, foot: Vector3, heading: Vector2, scale: float) -> void:
	# It leans first away from the walker, along the screen; a walker going up or down
	# the screen pushes it aside a little all the same.
	var along := heading.normalized().dot(PixelView.right) if heading.length_squared() > 0.0001 else 0.0
	var side := 1.0 if along >= 0.0 else -1.0
	var amount := LEAN * side * maxf(absf(along), 0.6) * clampf(scale, 0.6, 1.3)
	if fx.trees != null:
		fx.trees.sway(foot, amount, HZ, DAMP, TIME, AGAIN)
	if not fx.enabled or type < 0 or type >= Bushes.TYPES.size():
		return
	var now := Time.get_ticks_msec()
	if now - int(_shed.get(cell, -100000)) < SHED_GAP * 1000.0 or rng.randf() > SHED_CHANCE:
		return
	if _shed.size() > 64:
		_shed.clear()
	_shed[cell] = now
	var b: Dictionary = Bushes.TYPES[type]
	var top := foot + Vector3(0.0, float(b.get("rise", 0.3)), 0.0)
	var clock = game.clock
	if clock.snow >= SNOW_FROM:
		_specks_off(top, SNOW_COLOUR, rng.randi_range(8, SPECKS_MOST), true)
	elif clock.rain >= RAIN_FROM or clock.wet >= WET_FROM:
		_specks_off(top, DROP_COLOUR, rng.randi_range(6, 10), false)
	else:
		_leaf_off(top, b, TreeVolumes.bush_years.get(type, TreeVolumes.YEAR_BARE) != TreeVolumes.YEAR_BARE)


## Two leaves (now and then three) off the bush `b` whose top is at `top`, of its colour by the
## season; none off one gone bare (as leaves_left in common.gdshaderinc).
func _leaf_off(top: Vector3, b: Dictionary, evergreen: bool) -> void:
	var sky = game.sky
	var amount: float = sky.leaf_amount
	var left := 1.0 if evergreen else (amount if amount >= 0.7 else maxf(0.0, amount - 0.55) / 0.15 * 0.7)
	if rng.randf() > left:
		return
	var f: Vector3 = sky.foliage
	# A leaf turning over in the air shows its pale side: a bush's own green toward PALE.
	var tint: Color = Color(b.tint).lerp(PALE, 0.35)
	var colours := []
	for c: Color in [tint.darkened(0.15), tint, tint.lightened(0.2)]:
		colours.append(Color(c.r * f.x, c.g * f.y, c.b * f.z))
	var p := _leaf_emitter()
	p.amount = 3 if rng.randf() < 0.3 else 2
	p.color_initial_ramp = fx._ramp(colours)
	var mat := (p.mesh as QuadMesh).material as ShaderMaterial
	mat.set_shader_parameter("row", 1 if evergreen else 0)
	mat.set_shader_parameter("light", _light())
	_place(p, top, 0.25)
	p.restart()


## A few specks off the bush's top at `top`: snow drifting down slowly, or drops falling.
func _specks_off(top: Vector3, colour: Color, n: int, snow: bool) -> void:
	var p := _speck_emitter()
	p.amount = n
	p.color = colour
	p.lifetime = 1.6 if snow else 0.6
	p.gravity = Vector3(0.0, -1.2 if snow else -9.0, 0.0)
	p.initial_velocity_min = 0.4 if snow else 0.8
	p.initial_velocity_max = 0.9 if snow else 1.6
	p.damping_min = 0.6 if snow else 0.0
	p.damping_max = 1.2 if snow else 0.0
	var mat := (p.mesh as QuadMesh).material as ShaderMaterial
	mat.set_shader_parameter("light", _light())
	_place(p, top, 0.3)
	p.restart()


## Puts emitter `p` over the bush at `top`, as wide as it and toward the camera, so what
## comes off is seen in front of the leaves and of the one walking through, thrown out
## sideways and up a little.
func _place(p: CPUParticles3D, top: Vector3, box: float) -> void:
	var toward := -PixelView.up
	p.position = top + Vector3(toward.x, 0.0, toward.y) * 0.4
	p.emission_box_extents = Vector3(box, box * 0.6, box * 0.5)
	p.direction = Vector3(toward.x * 0.5, 0.8, toward.y * 0.5)


func _light() -> float:
	var sky = game.sky
	return clampf(maxf(sky.sky_light, sky.flash), 0.12, 1.0)


func _leaf_emitter() -> CPUParticles3D:
	if _leaves.size() < LEAF_EMITTERS:
		var e: CPUParticles3D = fx._emitter(3, LEAF_TIME, Vector2(TreeHits.LEAF_PX * PX, TreeHits.LEAF_PX * PX), 1.0)
		fx.remove_child(e)
		add_child(e)
		e.one_shot = true
		e.explosiveness = 0.8
		e.randomness = 0.5
		e.lifetime_randomness = 0.25
		e.spread = 50.0
		e.initial_velocity_min = LEAF_TOSS.x
		e.initial_velocity_max = LEAF_TOSS.y
		# The air holds it back: it drifts down slowly, curving its own way.
		e.damping_min = 0.8
		e.damping_max = 1.2
		e.gravity = Vector3(0.0, -LEAF_FALL, 0.0)
		e.tangential_accel_min = -TreeHits.LEAF_CURVE
		e.tangential_accel_max = TreeHits.LEAF_CURVE
		e.anim_offset_min = 0.0
		e.anim_offset_max = 1.0
		var mat := (e.mesh as QuadMesh).material as ShaderMaterial
		mat.set_shader_parameter("sky_only", 0.0)
		mat.set_shader_parameter("shape", TreeHits.leaf_shapes())
		mat.set_shader_parameter("frames", TreeHits.LEAF_SHAPES[0].size())
		mat.set_shader_parameter("rows", TreeHits.LEAF_SHAPES.size())
		mat.set_shader_parameter("flips", TreeHits.LEAF_FLIPS)
		_leaves.append(e)
	var p := _leaves[_next_leaf]
	_next_leaf = (_next_leaf + 1) % LEAF_EMITTERS
	return p


func _speck_emitter() -> CPUParticles3D:
	if _specks.size() < SPECK_EMITTERS:
		var e: CPUParticles3D = fx._emitter(SPECKS_MOST, 1.0, Vector2(PX, PX), 1.0)
		fx.remove_child(e)
		add_child(e)
		e.one_shot = true
		e.explosiveness = 0.85
		e.randomness = 0.5
		e.lifetime_randomness = 0.3
		e.spread = 80.0
		var mat := (e.mesh as QuadMesh).material as ShaderMaterial
		mat.set_shader_parameter("sky_only", 0.0)
		_specks.append(e)
	var p := _specks[_next]
	_next = (_next + 1) % SPECK_EMITTERS
	return p
