extends Node3D
## The whirls of wind round the view (Whirls: dust devils on a hot day, whirls of fallen leaves in autumn), each drawn by a
## DustDevil out of a few made beforehand. Where they are and how strong is the rule's; here they are eased, so that one
## that comes to water, to a house or over a ledge fades and rises smoothly. Held by Effects (`whirls`).

const Whirls := preload("res://src/shared/game/nature/whirls.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const DustDevil := preload("res://src/client/view/effects/dust_devil.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## How many of each kind are drawn at most.
const DEVILS := {"dust": 2, "leaves": 2}
## How near the middle of the view one is drawn (world units), and how often they are looked for (seconds).
const REACH := 34.0
const LOOK_EVERY := 0.5
## The dust over sand and over earth: in the light, in the shade; and how far the ground's own colour goes into it.
const SAND := [Color(0.96, 0.86, 0.66), Color(0.70, 0.52, 0.36)]
const EARTH := [Color(0.87, 0.78, 0.62), Color(0.60, 0.48, 0.34)]
const GROUND_SHARE := 0.15
## How fast one's strength follows the rule's (a second), and how fast its foot and its place do.
const EASE := 0.45
const FOOT_EASE := 4.0
const PLACE_EASE := 8.0

## The nearest whirl's place (world; INF for none) and how strong it is there, 0..1: its rustle (Nature).
var near := Vector3.INF
var near_level := 0.0
## Whirls held circling this world point whatever the weather and the land (the benchmark), or INF.
var held := Vector3.INF
## How lit the open sky is (Effects._slow_light).
var light := 1.0

var _pool := []
var _found := []
var _look_left := 0.0
var _held_clock := 0.0


func _ready() -> void:
	for kind: String in DEVILS:
		for i in int(DEVILS[kind]):
			var devil := DustDevil.new()
			add_child(devil)
			devil.make(kind == "leaves", 7 + _pool.size())
			devil.colour(EARTH[0], EARTH[1])
			devil.begin(8.0, 2.6)
			devil.visible = false
			_pool.append({"devil": devil, "leafy": kind == "leaves", "id": null, "at": Vector2.ZERO, "foot": 0.0, "power": 0.0, "last": {}})


## The whirls about the screen-plane point `view`, the ground there `ground` high; none new when not `on`.
func update(delta: float, view: Vector2, ground: float, world, clock, on: bool) -> void:
	near = Vector3.INF
	near_level = 0.0
	if world == null:
		return
	var middle := PixelView.world_at(view, ground)
	var now := {}
	if on and held.is_finite():
		now = _hold(delta)
	elif on:
		_look_left -= delta
		if _look_left <= 0.0:
			_look_left = LOOK_EVERY
			_found = Whirls.candidates(clock, middle, REACH)
		for c: Array in _found:
			var s := Whirls.state(c, world, clock)
			if not s.is_empty() and s.at.distance_to(Vector2(middle.x, middle.z)) < REACH:
				now[[s.id, s.leafy]] = s
	for slot: Dictionary in _pool:
		_step(slot, delta, now, world)
	for key: Array in now:
		_take(key, now[key], world)
	var far := INF
	for slot: Dictionary in _pool:
		var level: float = slot.power * slot.last.get("grown", 0.0) * (1.0 - slot.last.get("gone", 1.0))
		if level > 0.0 and slot.devil.position.distance_to(middle) < far:
			far = slot.devil.position.distance_to(middle)
			near = slot.devil.position
			near_level = level


## One drawn goes on as the rule has it in `now` (taken out of there), or fades where it was last.
func _step(slot: Dictionary, delta: float, now: Dictionary, world) -> void:
	if slot.id == null:
		return
	var s: Dictionary = now.get(slot.id, {})
	now.erase(slot.id)
	var want := 0.0
	if s.is_empty():
		slot.at += slot.last.way * delta
	else:
		slot.last = s
		want = s.power
		slot.at = slot.at.lerp(s.at, 1.0 - exp(-delta * PLACE_EASE))
	slot.power = move_toward(slot.power, want, EASE * delta)
	if slot.power <= 0.0 and (s.is_empty() or want <= 0.0) or slot.last.gone >= 1.0:
		slot.id = null
		slot.power = 0.0
		slot.devil.visible = false
		return
	var g := _ground(world, slot.at)
	if g > 0.0:
		slot.foot = lerpf(slot.foot, g, 1.0 - exp(-delta * FOOT_EASE))
	var l: Dictionary = slot.last
	slot.devil.stand(delta, Vector3(slot.at.x, slot.foot, slot.at.y), l.way, l.grown, l.gone, slot.power, light)


## Whirl `s` (Whirls.state) with key `key` gets a free place of the pool, if its kind has one and it is strong enough to show.
func _take(key: Array, s: Dictionary, world) -> void:
	if s.power <= 0.0 or s.gone >= 1.0:
		return
	var g := _ground(world, s.at)
	if g <= 0.0:
		return
	for slot: Dictionary in _pool:
		if slot.id == null and slot.leafy == s.leafy:
			slot.id = key
			slot.at = s.at
			slot.foot = g
			slot.power = 0.0
			slot.last = s
			slot.devil.begin(s.high, s.wide)
			var tones := _dust_of(world, s.at)
			slot.devil.colour(tones[0], tones[1])
			slot.devil.stand(0.0, Vector3(s.at.x, g, s.at.y), s.way, s.grown, s.gone, 0.0, light)
			slot.devil.visible = true
			return


## How high the ground is under a whirl at `at` (world units), the lowest of the columns round it (a trunk counts as ground);
## 0 where no land is known or all is water.
static func _ground(world, at: Vector2) -> float:
	var low := INF
	for d: Vector2i in [Vector2i.ZERO, Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
		var y: int = world.surface_y(floori(at.x / CELL) + d.x, floori(at.y / CELL) + d.y)
		if y > 0:
			low = minf(low, y)
	return low * CELL if is_finite(low) else 0.0


## The dust it raises at `at`: [in the light, in the shade], of sand or earth with something of the ground's own colour.
static func _dust_of(world, at: Vector2) -> Array:
	var x := floori(at.x / CELL)
	var z := floori(at.y / CELL)
	var sandy := Biomes.sandstorms(world.biome_at(x, z))
	var tones: Array = SAND if sandy else EARTH
	var y: int = world.surface_y(x, z)
	if y <= 0:
		return tones
	var own := PixelTextures.tint(world.get_cell(x, y - 1, z))
	return [tones[0].lerp(own.lightened(0.35), GROUND_SHARE), tones[1].lerp(own.darkened(0.15), GROUND_SHARE)]


## The whirls held for the benchmark: every one of the pool going round `held`.
func _hold(delta: float) -> Dictionary:
	_held_clock += delta
	var out := {}
	for i in _pool.size():
		var leafy: bool = _pool[i].leafy
		var turn := _held_clock * 0.2 + TAU * i / _pool.size()
		out[[i, leafy]] = {"id": i, "at": Vector2(held.x, held.z) + Vector2.from_angle(turn) * 4.0,
			"way": Vector2.from_angle(turn + PI / 2.0) * 0.8, "grown": 1.0, "gone": 0.0, "power": 1.0, "leafy": leafy,
			"high": 5.5 if leafy else 9.0, "wide": 3.0}
	return out
