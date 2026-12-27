extends Node3D
## The fire of the shots that burn (an item's `burning_shot`: a fire arrow): a flame on the head of the one drawn on a
## bow (`nock`), one flying with it, its tongues and sparks left behind as a tail (`fly`), and one where it fell, burning
## down (`_land`), each with a light of its own while no more than LIGHTS burn. Effects owns it (`burning_shots`) and
## runs it (`update`); Props.fly_shot tells it of the shots. Only the drawing: what they set alight is the server's
## (ActionsFight.shoot).

const PixelView := preload("res://src/client/common/pixel_view.gd")

const PX := 1.0 / PixelView.PIXELS_PER_UNIT
## At most this many of them light the world at once, the newest first (a phone gives each mesh few lights,
## PixelView.MOBILE_LIGHTS), as far round as REACH world units, as bright as ENERGY at dusk.
const LIGHTS := 3
const REACH := 6.5
const ENERGY := 1.25
## A light's share of itself by day (Sky.lamp_gain), and seconds between its flickers.
const BY_DAY := 0.35
const FLICKER := 0.08
## The specks of the flame that flies: a tail as long as they live (s) at the shot's speed.
const TAIL := 70
const TAIL_LIFE := 0.32
const SPARKS := 14
## The seconds a flame lying burns down over before it is out.
const FADE := 2.5
## Seconds what is left of a flame's specks is given to go out before its nodes are freed.
const LEFT := 1.2

var _fx
## The fires now: {"flames": [CPUParticles3D], "at": Vector3, "node": the model it flies with or null, "till": seconds
## left to burn (INF while it flies or is held), "light": OmniLight3D or null, "flicker": its brightness now}.
var _fires: Array = []
## The fire on the shot each figure holds drawn, by the figure's key.
var _nocked := {}
var _lights: Array[OmniLight3D] = []
var _clock := 0.0


## Made with `fx` (Effects: _emitter, torch_flame, anchor).
func setup(fx) -> void:
	_fx = fx
	for i in LIGHTS:
		var light := OmniLight3D.new()
		light.light_color = fx.FLAME_COLOR
		light.omni_range = REACH
		light.light_energy = 0.0
		light.visible = false
		fx.add_child(light)
		fx.anchor(light, Vector3.ZERO)
		_lights.append(light)


## The figure `key` holds a burning shot drawn, its head at world point `at`; INF: none.
func nock(key: Variant, at: Vector3) -> void:
	if not at.is_finite():
		if _nocked.has(key):
			_end(_nocked[key])
			_nocked.erase(key)
		return
	if not _nocked.has(key):
		var flame: CPUParticles3D = _fx.torch_flame()
		flame.amount = 14
		flame.initial_velocity_max = 1.0
		_nocked[key] = _add([flame], at)
	_move(_nocked[key], at)


## Holds as many as light the world burning round world point `at` (the benchmark), or lets them go when it is INF.
func hold(at: Vector3) -> void:
	for i in LIGHTS:
		nock("held%d" % i, at + Vector3(i * 2.0 - 2.0, 0.1, -1.5))


## Shot model `node` flies burning, `head` its head's offset from its middle (world units); once it lands
## at `to` it burns there `seconds` more.
func fly(node: Node3D, head: Vector3, to: Vector3, seconds: float) -> void:
	var tail: CPUParticles3D = _fx._emitter(TAIL, TAIL_LIFE, Vector2(PX, PX), 1.0)
	# A box along the way as long as the shot flies in a frame (_stretch), so the tail is whole.
	tail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	tail.emission_box_extents = Vector3(0.05, 0.05, 0.05)
	tail.rotation.y = node.rotation.y
	tail.direction = Vector3.UP
	tail.spread = 40.0
	tail.initial_velocity_min = 0.1
	tail.initial_velocity_max = 0.7
	tail.gravity = Vector3(0.0, 0.6, 0.0)
	tail.scale_amount_min = 1.0
	tail.scale_amount_max = 2.0
	tail.color_ramp = _fx._ramp(_fx.FLAME_RAMP)
	var sparks: CPUParticles3D = _fx._emitter(SPARKS, 0.7, Vector2(PX, PX), 1.5)
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINT
	sparks.initial_velocity_min = 0.2
	sparks.initial_velocity_max = 1.0
	sparks.gravity = Vector3(0.0, -2.0, 0.0)
	sparks.color_ramp = _fx._ramp([Color(1.0, 0.85, 0.45, 1.0), Color(1.0, 0.5, 0.15, 1.0), Color(0.7, 0.2, 0.05, 0.0)])
	# The flame on its head goes with it: its specks keep to it, not to the world.
	var core: CPUParticles3D = _fx.torch_flame()
	core.local_coords = true
	core.amount = 22
	core.emission_sphere_radius = 0.1
	core.initial_velocity_max = 0.6
	var f := _add([tail, sparks, core], node.position + head)
	f.node = node
	f.head = head
	f.seen = node.position + head
	f.back = -(node.basis.x).normalized()
	f.to = to
	f.burns = seconds
	for p: CPUParticles3D in f.flames:
		p.emitting = false


## Goes on for `delta` seconds under `sky` (sky.gd).
func update(delta: float, sky) -> void:
	if _fires.is_empty():
		return
	_clock -= delta
	var flicker := _clock <= 0.0
	if flicker:
		_clock = FLICKER
	for i in range(_fires.size() - 1, -1, -1):
		var f: Dictionary = _fires[i]
		if f.has("to"):
			if is_instance_valid(f.node) and not f.node.is_queued_for_deletion():
				var gone: bool = f.node.visible
				for p: CPUParticles3D in f.flames:
					p.emitting = gone
				# The model moves on after this in the same frame (its tween): the flame goes to where it will be.
				var seen: Vector3 = f.node.position + f.head
				var now: Vector3 = seen + (seen - f.seen if gone else Vector3.ZERO)
				f.seen = seen
				if gone:
					# As long as a frame's way, behind the head.
					var step: float = f.at.distance_to(now)
					f.flames[0].emission_box_extents.x = maxf(0.05, step * 0.5)
					_move(f, now)
					f.flames[0].position = now + f.back * step * 0.5
				else:
					_move(f, now)
			else:
				_land(f)
		elif f.till != INF:
			f.till -= delta
			for p: CPUParticles3D in f.flames:
				p.scale_amount_max = lerpf(0.6, 1.8, clampf(f.till / FADE, 0.0, 1.0))
			if f.till <= 0.0:
				_end(f)
				continue
		if flicker:
			f.flicker = randf_range(0.85, 1.08)
	_light(sky)


## How many of them light the world now (Effects.warm_lights).
func lights() -> int:
	return mini(_fires.size(), LIGHTS)


func _add(flames: Array, at: Vector3) -> Dictionary:
	var f := {"flames": flames, "at": at, "node": null, "till": INF, "flicker": 1.0}
	for p: CPUParticles3D in flames:
		p.position = at
		p.emitting = true
	_fires.append(f)
	return f


func _move(f: Dictionary, at: Vector3) -> void:
	f.at = at
	for p: CPUParticles3D in f.flames:
		p.position = at


## The shot of fire `f` came down: it burns on where it lies.
func _land(f: Dictionary) -> void:
	_put_out(f.flames)
	var flame: CPUParticles3D = _fx.torch_flame()
	flame.amount = 26
	flame.lifetime = 0.5
	flame.emission_sphere_radius = 0.12
	flame.initial_velocity_max = 1.1
	f.flames = [flame]
	f.till = f.burns
	_move(f, f.to + Vector3(0.0, 0.1, 0.0))
	flame.emitting = true
	f.erase("to")


func _end(f: Dictionary) -> void:
	_put_out(f.flames)
	_fires.erase(f)
	if _fires.is_empty():
		for light in _lights:
			light.visible = false


## The specks of `flames` fly on and go out, then their nodes go.
func _put_out(flames: Array) -> void:
	for p: CPUParticles3D in flames:
		p.emitting = false
		get_tree().create_timer(LEFT).timeout.connect(p.queue_free)


## The newest fires get the lights.
func _light(sky) -> void:
	for i in LIGHTS:
		var light := _lights[i]
		var k := _fires.size() - 1 - i
		var on: bool = k >= 0 and (not _fires[k].has("to") or _fires[k].flames[0].emitting)
		if light.visible != on:
			light.visible = on
		if not on:
			continue
		var f: Dictionary = _fires[k]
		_fx.move_anchor(light, f.at + Vector3(0.0, 0.2, 0.0))
		light.light_color = _fx.FLAME_COLOR.lerp(_fx.SNOW_FLAME, _fx.over_snow)
		light.light_energy = ENERGY * f.flicker * clampf(f.till / FADE, 0.0, 1.0) \
			* sky.lamp_gain(f.at.y, _fx.sheltered(f.at), BY_DAY)
