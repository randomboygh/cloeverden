extends Node3D
## The whales near the player (Whales on the server, told by Protocol.WHALE), each drawn out of its course and the time alone
## (WhaleMoves, WhaleModel, WhaleFx): the body, its blow, the splash of a leap, its voice, how it rocks the boats about; and the
## camera, which draws back by itself while one is near and visible, so that more of it is seen, and comes back after.
## `game` is the Main node.

const Moves := preload("res://src/shared/game/nature/whale_moves.gd")
const WhaleBody := preload("res://src/shared/game/nature/whale_body.gd")
const WhaleModel := preload("res://src/client/view/models/whale_model.gd")
const WhaleFx := preload("res://src/client/view/effects/whale_fx.gd")
const WhaleFeel := preload("res://src/client/view/effects/whale_feel.gd")
const WhaleShader := preload("res://shaders/whale.gdshader")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const PXU := 1.0 / 16.0
## Milliseconds of a frame for a mesh that is being made: it is done long before its whale comes up.
const WORK := 2.0
## The seconds the camera takes to draw back (CameraRig.draw_back) for one that is in the picture, and to come home, which it does so long after the last
## of it has left the picture or sunk out of sight (FAINT of the depth the shader still draws it at): each pass draws it back anew.
const BACK_TIME := 3.0
const HOME_TIME := 2.0
const BACK_WAIT := 2.5
const FAINT := 0.75
## A whale with its spine less deep than this (times its size) is seen, at least as a shadow.
const SHADOW := 1.75
## How far the wave of one going by, and of a leap, is felt.
const PASS_WAVE := 24.0
const LEAP_WAVE := 60.0

var game
var effects
## Its id -> {c (the course), age, m (the body, null while it is made), fx, was (how far its blowhole was out), marks (what it did)}.
var swimmers := {}
## The courses of those that are real, each with its `age` as it is drawn: what the player's body does not go through (Body.whales).
var solid := []
var _making := {}
var _back := 0.0
var _back_left := 0.0
## Where the camera leans to (the screen plane, from the player): the nearest that is seen of a whale, at the most LEAN of the way to
## the picture's edge.
var _to := Vector2.ZERO
const LEAN := 0.4


func _init(g, fx) -> void:
	game = g
	effects = fx


## A whale's course as the server tells it (Whales.from_record): a new one, or another way for one that is about.
func take(c: Dictionary) -> void:
	if swimmers.has(c.id):
		var one: Dictionary = swimmers[c.id]
		if absf(one.age - c.age) > 0.5:
			one.age = c.age
		_let_by(one)
		one.c = c
		_make_solid(one)
		return
	_let_in(c)


## For a shot and the benchmark, whatever the server says: a whale on course `c`, standing still from its second `stays` on, or
## (`stays` below 0) going the same way again and again, the water at `level` (world units; NAN: the sea's).
func hold(c: Dictionary, stays := -1.0, level := NAN) -> void:
	WhaleModel.build(c.kind)
	if swimmers.has(c.id):
		_leave(c.id)
	_let_in(c.merged({"stays": stays, "level": level if is_finite(level) else sea()}))


## For the benchmark: a humpback going by the player on the grass, breathing as it goes, the land's top its water.
func go_round() -> void:
	var feet: Vector3 = game.player.position
	hold({"id": -1, "kind": "humpback", "at": Vector2(feet.x - 6.0, feet.z - 9.0), "way": 0.0, "bend": 0.0, "size": 10.0, "length": 62.5, "pace": 4.3,
		"till": 125.0, "acts": [[Moves.BREATH, 40.0], [Moves.BREATH, 70.0]], "age": 6.0}, -1.0, feet.y)


func _let_in(c: Dictionary) -> void:
	swimmers[c.id] = {"c": c, "age": c.age, "m": null, "fx": null, "was": -1.0, "marks": {}}
	_make_solid(swimmers[c.id])
	if not WhaleModel.is_built(c.kind) and not _making.has(c.kind):
		_making[c.kind] = WhaleModel.new(c.kind)


func _make_solid(one: Dictionary) -> void:
	one.c.age = one.age
	if not one.c.has("stays"):
		solid.append(one.c)


func _let_by(one: Dictionary) -> void:
	for i in range(solid.size() - 1, -1, -1):
		if is_same(solid[i], one.c):
			solid.remove_at(i)


## The level of the sea's water (world units).
func sea() -> float:
	return (game.world.sea_level + 1) * WorldData.CELL


## Each frame, `delta` seconds after the last (Effects.step_whales).
func step(delta: float) -> void:
	if swimmers.is_empty() and _back <= 0.0:
		return
	for kind: String in _making.keys():
		if _making[kind].work(WORK):
			_making.erase(kind)
		break
	var near := INF
	for id: int in swimmers.keys():
		var one: Dictionary = swimmers[id]
		one.age += delta
		var stays: float = one.c.get("stays", INF)
		if stays >= 0.0:
			one.age = minf(one.age, stays)
		elif Moves.over(one.c, one.age):
			one.age = 0.0
			one.marks.clear()
		if Moves.over(one.c, one.age):
			_leave(id)
			continue
		one.c.age = one.age
		if one.m == null:
			if not WhaleModel.is_built(one.c.kind):
				continue
			_enter(one)
		var off := _swim(one, delta)
		if off < near and not one.c.has("stays"):
			near = off
			_to = PixelView.screen_plane(one.near_at) - PixelView.screen_plane(game.player.position)
	_draw_back(near, delta)


## No whales: the world is left, or the benchmark's is let go.
func clear() -> void:
	for id: int in swimmers.keys():
		_leave(id)


func _enter(one: Dictionary) -> void:
	var m := MeshInstance3D.new()
	m.mesh = WhaleModel.build(one.c.kind)
	var mat := ShaderMaterial.new()
	mat.shader = WhaleShader
	mat.render_priority = 3
	WhaleModel.dress(mat, one.c.kind, one.c.size)
	mat.set_shader_parameter("water_line", one.c.get("level", sea()))
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	one.m = m
	one.fx = WhaleFx.new(effects, one.c.size)
	add_child(one.fx)


func _leave(id: int) -> void:
	var one: Dictionary = swimmers[id]
	if one.m != null:
		one.m.queue_free()
		one.fx.queue_free()
	_let_by(one)
	swimmers.erase(id)


## Puts the whale `one` where it is by now. How far what is seen of it in the picture is from the player, INF for nothing.
func _swim(one: Dictionary, delta: float) -> float:
	var c: Dictionary = one.c
	var level: float = c.get("level", sea())
	var s: Dictionary = WhaleBody.pose(c)
	# (A copy: its heights from the water are the body's, Body.whales.)
	var pts: PackedVector4Array = s.spine.duplicate()
	var kind: Dictionary = WhaleModel.KINDS[c.kind]
	var side := Vector3(-s.way.y, 0, s.way.x)
	# Where its body cuts the surface (whale_foam.gdshader `body`).
	var cut := PackedVector4Array()
	var wet := PackedVector3Array()
	var me: Vector3 = game.player.position
	var near := INF
	var drawn := false
	var half_seen: Vector2 = game.view.half_drawn_back()
	var mine := PixelView.screen_plane(me)
	var low := Vector3.INF
	var high := -Vector3.INF
	for i in pts.size():
		if pts[i].y > -SHADOW * c.size:
			drawn = true
		pts[i].y += level
		var p := Vector3(pts[i].x, pts[i].y, pts[i].z)
		low = low.min(p)
		high = high.max(p)
		var r: Vector4 = WhaleModel.ring_at(kind.rings, kind.length * i / (pts.size() - 1.0)) * PXU * c.size
		# Seen: not too deep, and in the picture as it is with the camera drawn back.
		if p.y + r.y > level - FAINT * 4.4 * sqrt(c.size):
			var at := PixelView.screen_plane(Vector3(p.x, maxf(p.y, level), p.z)) - mine
			var off := Vector2(p.x - me.x, p.z - me.z).length()
			if off < near and (_in_picture(at, half_seen, r.x) or _in_picture(at - game.view.lean, half_seen, r.x)):
				near = off
				one.near_at = Vector3(p.x, level, p.z)
		var half := 0.0
		if p.y + r.y > level and p.y - r.z < level:
			half = sqrt(maxf(1.0 - pow((level - p.y) / (r.y if level > p.y else r.z), 2.0), 0.0)) * r.x
		cut.append(Vector4(p.x, p.z, half, lerpf(0.5, 0.75, float(i) / pts.size())))
		if p.y - r.z > level + 0.15 * c.size and i < 11:
			wet.append(Vector3(p.x, p.y - r.z, p.z) + side * randf_range(-0.6, 0.6) * r.x)
	# Off the hind edge of its flukes, as they are held now.
	for i in 14:
		var tip := WhaleModel.fluke_at(c.kind, pts, s.way, s.fluke, c.size, randf_range(-1.0, 1.0))
		if tip.y > level + 0.03 * c.size:
			wet.append(tip)
	var mat: ShaderMaterial = one.m.material_override
	mat.set_shader_parameter("spine", pts)
	mat.set_shader_parameter("heading", s.way)
	mat.set_shader_parameter("flippers", s.flippers)
	mat.set_shader_parameter("fluke", s.fluke)
	# Its height is drawn up the screen, whichever way the camera is turned (common.gdshaderinc, shear).
	var wide: Vector3 = Vector3(2.5, 0.0, 2.5) * c.size + Vector3(1.0, 0.0, 1.0) * maxf(high.y - level, 0.0) * 1.5
	one.m.custom_aabb = AABB(low - wide - Vector3(0, 20, 0), high - low + wide * 2.0 + Vector3(0, 60, 0))
	one.m.visible = drawn
	one.fx.follow(cut, wet, level, delta)
	var leaps := _acts(one, pts, s, level)
	_blows(one, pts, s, level, leaps, delta)
	return near


## What it does at its hour: the splashes of a leap, the wave of its back, its voice. Whether it is leaping.
func _acts(one: Dictionary, pts: PackedVector4Array, s: Dictionary, level: float) -> bool:
	var c: Dictionary = one.c
	var leaps := false
	if not one.marks.has("song") and one.age * c.pace > 0.3 * c.length and one.age * c.pace < c.length:
		one.marks.song = true
		_sound("whale_song" if c.kind == "humpback" else "whale_clicks", Vector3(pts[4].x, level, pts[4].z), 0.8)
	for a: Array in c.acts:
		var into: float = (one.age - a[1] / c.pace) / Moves.slow(c)
		if a[0] == Moves.BREATH and into > 0.0 and into < 1.0 and not one.marks.has(a):
			one.marks[a] = true
			_wave(Vector3(pts[6].x, level, pts[6].z), PASS_WAVE, 0.35 * c.size / 10.0)
		if a[0] != Moves.LEAP or into <= -0.2 or into >= Moves.LEAP_LONG:
			continue
		leaps = true
		if into >= Moves.LEAP_OUT - 0.25 and into < Moves.LEAP_IN and not one.marks.has("out"):
			one.marks.out = true
			one.fx.crash(Vector3(pts[3].x, level, pts[3].z), Vector2(0.7, 0.5) * c.size, 0.55)
			_sound("whale_rise", Vector3(pts[3].x, level, pts[3].z), 0.8)
		if into >= Moves.LEAP_IN - 0.12 and into < Moves.LEAP_IN + 1.0 and not one.marks.has("in"):
			one.marks["in"] = true
			var at := Vector3(pts[7].x, level, pts[7].z)
			one.fx.crash(at, (Vector2(absf(s.way.x), absf(s.way.y)) * 2.6 + Vector2(0.6, 0.6)) * c.size, 1.0)
			_sound("whale_splash", at, 1.0)
			_wave(at, LEAP_WAVE, 1.0)
	return leaps


## The blow as its blowholes come out, which goes along with it.
func _blows(one: Dictionary, pts: PackedVector4Array, s: Dictionary, level: float, leaps: bool, delta: float) -> void:
	var c: Dictionary = one.c
	var hole := WhaleModel.hole_at(c.kind, pts, s.way, c.size)
	var out: float = hole.y - level
	var at := Vector3(hole.x, level + maxf(out, 0.05), hole.z)
	var ahead := Vector3(s.way.x, 0.0, s.way.y)
	if out > 0.02 and one.was <= 0.02 and not leaps:
		# A sperm whale's goes forward and to its left.
		one.fx.blow(at, ahead * 0.8 + Vector3(s.way.y, 0.0, -s.way.x) * 0.35 if c.kind == "sperm" else ahead * 0.05)
		_sound("whale_blow", at, 1.0 if c.size > 6.0 else 0.6)
	one.fx.carry(at, ahead * c.pace, delta)
	one.was = out


## `id` heard far over the water, `far` times as far as a great whale's blow, and felt in the phone.
func _sound(id: String, at: Vector3, far: float) -> void:
	if game.sound != null:
		WhaleFeel.heard(game, id, game.sound.far(id, at, 70.0 * far), at.distance_to(game.player.position))


## A wave from `at` rocks the boats within `reach`, `power` 1 as a leap's right beside it.
func _wave(at: Vector3, reach: float, power: float) -> void:
	if game.boats != null:
		game.boats.rock(at, reach, power)


## Whether what reaches `round_it` about `at` (the screen plane, from the picture's middle) shows in a picture `half` of which is so large.
static func _in_picture(at: Vector2, half: Vector2, round_it: float) -> bool:
	return absf(at.x) < half.x + round_it and absf(at.y) < half.y + round_it


## The camera goes back from one seen `near` the player (INF for none) and comes home once it is gone.
func _draw_back(near: float, delta: float) -> void:
	_back_left = BACK_WAIT if near < INF else maxf(0.0, _back_left - delta)
	var to := 1.0 if _back_left > 0.0 else 0.0
	var view = game.view
	var half: Vector2 = game.get_viewport().get_visible_rect().size * 0.5 / maxf(view.view_scale, 0.01) / PixelView.PIXELS_PER_UNIT
	var most := half * LEAN
	var lean := _to.clamp(-most, most) if near < INF else Vector2.ZERO
	view.lean = view.lean.lerp(lean, minf(1.0, delta * 0.9)) if _back > 0.0 else Vector2.ZERO
	if _back == to:
		return
	_back = move_toward(_back, to, delta / (BACK_TIME if to > _back else HOME_TIME))
	view.draw_back(smoothstep(0.0, 1.0, _back))
