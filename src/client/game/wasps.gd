extends RefCounted
## The wasps of a nest shaken off a tree (backlog 2г.2; the rule is the server's Wasps): a swarm of dark
## and yellow pixels whirls out of a nest freshly fallen and flies at the nearest one near it, as the
## server's does (Wasps.fly, from the same nest and bodies), until its item's `swarm_time` is out, then
## whirls back over the nest and is gone. Drawn like the bees (Bees): one MultiMesh of dots in the
## particles' material, placed each frame; a buzz now and then near the player. Owned by Props, which tells
## it of each nest that comes to lie (stir).

const Items := preload("res://src/shared/content/items.gd")
const Wasps := preload("res://src/shared/game/wasps.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")

const PX := 1.0 / 16.0
## The wasps of a swarm, and how wide and high it whirls (world units).
const WASPS := 20
const WIDE := 0.5
const HIGH := 0.35
## The colours of a wasp's pixel: its yellow and its black band, flickering as it flies.
const YELLOW := Color(0.98, 0.82, 0.12)
const DARK := Color(0.08, 0.07, 0.05)
## Seconds between two buzzes of a swarm near the player, and how near (world units).
const BUZZ_EVERY := 2.2
const BUZZ_NEAR := 5.0

var game
## The swarms out: {"nest": where it lies, "at": where the swarm is, "left": seconds it stays out, "seed"}.
var _swarms: Array = []
var _node: MultiMeshInstance3D
var _mat: ShaderMaterial
var _last := -1.0
var _buzz := 0.0


func _init(g) -> void:
	game = g


## Thing `d` came to lie (Props.show_drops): a nest whose swarm is still out (its `swarm_time` since it
## fell, by the day it goes, Wasps and ActionsGather.lies_until) lets its swarm out here too.
func stir(d: Array) -> void:
	if not Wasps.swarming(d[0]) or d.size() < 5 or not (d[4] is float or d[4] is int) or game.clock == null:
		return
	var rec := Items.get_item(d[0])
	var fell: float = float(d[4]) - float(rec.get("lies_days", 3.0))
	var per_day: float = game.clock.days(1.0)
	# A clock standing still (paused, a shot) counts no time since.
	var since: float = maxf(0.0, game.clock.now() - fell) / per_day if per_day > 0.0 else 0.0
	var left: float = float(rec.swarm_time) - maxf(0.0, since - Wasps.WAKE)
	if left <= 0.0:
		return
	var nest: Vector3 = d[1]
	for s: Dictionary in _swarms:
		if (s.nest as Vector3).distance_to(nest) < 0.05:
			return
	_buzz = 0.0
	_swarms.append({"nest": nest, "at": nest + Vector3(0.0, Wasps.OVER_NEST, 0.0), "left": left,
		"seed": float(hash(nest) % 1000)})


## The swarm of the nest lying at `nest` goes back in: the nest is drawn falling still, and its wasps come
## out as it lands (Props._dropped stirs it again).
func hold(nest: Vector3) -> void:
	for i in range(_swarms.size() - 1, -1, -1):
		if (_swarms[i].nest as Vector3).distance_to(nest) < 0.05:
			_swarms.remove_at(i)


## Each frame: every swarm flies (Wasps.fly) and its wasps are drawn round it.
func update() -> void:
	if _swarms.is_empty():
		if _node != null:
			_node.visible = false
		_last = -1.0
		return
	var now := Time.get_ticks_msec() / 1000.0
	var delta := 0.0 if _last < 0.0 else minf(now - _last, 0.25)
	_last = now
	var bodies := _bodies()
	for i in range(_swarms.size() - 1, -1, -1):
		var s: Dictionary = _swarms[i]
		s.left -= delta
		if s.left <= 0.0:
			_swarms.remove_at(i)
			continue
		s.at = Wasps.fly(s.at, s.nest, bodies, delta)
	if _swarms.is_empty():
		return
	_draw(now)
	_buzz -= delta
	if _buzz <= 0.0:
		_buzz = BUZZ_EVERY
		_buzz_near()


## The feet of those the swarms may chase: the player and the others shown, none swimming.
func _bodies() -> Array:
	var out := []
	var p = game.player
	if p != null and not p.dead and not p.body.swimming:
		out.append(p.position)
	var others = game.get("others")
	if others != null:
		for one in others.people.values():
			var f = one.figure
			if f != null and f.is_inside_tree() and not f.dead and not f.body.swimming:
				out.append(f.global_position)
	return out


func _draw(t: float) -> void:
	_ensure()
	var mm := _node.multimesh
	var n := _swarms.size() * WASPS
	if mm.instance_count < n:
		mm.instance_count = n
	mm.visible_instance_count = n
	var i := 0
	for s: Dictionary in _swarms:
		var at: Vector3 = s.at
		for k in WASPS:
			var q: float = s.seed + k * 2.3
			# Each wasp darts round the swarm's heart on its own quick loop.
			var p := at + Vector3(sin(t * 4.1 + q) * WIDE * (0.4 + 0.6 * absf(sin(q))),
				sin(t * 3.3 + q * 0.7) * HIGH * 0.5,
				cos(t * 4.7 + q * 1.3) * WIDE * 0.6)
			mm.set_instance_transform(i, Transform3D(Basis(), p))
			mm.set_instance_color(i, YELLOW if fposmod(t * 8.0 + q, 1.0) < 0.6 else DARK)
			mm.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
			i += 1


func _ensure() -> void:
	if _node != null:
		_node.visible = true
		_mat.set_shader_parameter("light", clampf(game.clock.daylight(), 0.3, 1.0))
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var dot := QuadMesh.new()
	dot.size = Vector2(PX, PX)
	_mat = ShaderMaterial.new()
	_mat.shader = ParticleShader
	_mat.set_shader_parameter("brightness", 1.0)
	dot.material = _mat
	mm.mesh = dot
	_node = MultiMeshInstance3D.new()
	_node.multimesh = mm
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.extra_cull_margin = 64.0
	_node.layers = PixelView.LAYER_THINGS
	game.world_root.add_child(_node)


## An angry buzz from the nearest swarm when the player is near it.
func _buzz_near() -> void:
	var player = game.player
	if player == null or game.sound == null:
		return
	for s: Dictionary in _swarms:
		if (s.at as Vector3).distance_to(player.position) < BUZZ_NEAR:
			game.sound.play("wasps", s.at, 0.8)
			return
