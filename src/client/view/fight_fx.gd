extends Node2D
## How a fight feels (decision 349, the user's picks 2026-12-27): the camera drawn to the aim as a weapon is drawn, the
## streak behind a shot, the camera going along with a shot that kills something far off, the jolt of one's own blow, the
## moment both stand still as it lands, the arc of a swung blade, the star and the sparks where it meets, the slow last
## blow, and the camera backing off while a beast makes ready to attack. The side of the screen a hurt comes from is
## BodyFeedback's (hurt_from). Drawn on the world's own pixels, inside the 3D view's viewport (as NearAir); the streak
## lies in the world, so trees hide it. It only looks: the server has decided the blow by the time any of it shows.
## `game` is the Main node; Main steps it before the camera.

const WorldData := preload("res://src/shared/world/world_data.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const LineShader := preload("res://shaders/fishing_line.gdshader")

const CELL := WorldData.CELL
## How strong it all is (Settings `fight_fx`): OFF, SOFT, BRIGHT (LOOKS).
const OFF := 0
const SOFT := 1
const BRIGHT := 2
## By strength: `draw_zoom`, `draw_aside` (world units toward the aim) and `draw_dark` of a weapon drawn to the full;
## `streak` how see-through and `tail` how long (seconds) the streak behind a shot is; `chase` how near the camera goes
## with a shot; `kick` pixels of the jolt (a plain blow, the strongest); `stop` seconds of the standstill (the same);
## `arc` how see-through the blade's arc is and its radius in pixels; `star` its rays in pixels, `sparks` how many;
## `last_zoom`, `last_pace`, `last_time` of the last blow; `wary` how far the camera backs off and `wary_dark`.
const LOOKS := [{},
	{"draw_zoom": 1.05, "draw_aside": 1.2, "draw_dark": 0.35, "streak": 0.55, "tail": 0.16, "chase": 1.2,
		"kick": Vector2(1.0, 2.0), "stop": Vector2(0.05, 0.07), "arc": 0.7, "arc_px": 13.0, "star": 3, "sparks": 4,
		"last_zoom": 1.12, "last_pace": 0.5, "last_time": 0.45, "wary": 0.93, "wary_dark": 0.25},
	{"draw_zoom": 1.14, "draw_aside": 2.6, "draw_dark": 0.75, "streak": 0.95, "tail": 0.3, "chase": 1.6,
		"kick": Vector2(3.0, 6.0), "stop": Vector2(0.09, 0.13), "arc": 1.0, "arc_px": 17.0, "star": 7, "sparks": 12,
		"last_zoom": 1.35, "last_pace": 0.25, "last_time": 0.6, "wary": 0.84, "wary_dark": 0.6}]
## The share of the weapon's range past which a killing shot is followed, and the least of it (world units).
const FAR_SHARE := 0.45
const FAR_LEAST := 7.0
## Seconds the camera stays with what was shot, and takes to come back.
const STAYS := 0.75
const RETURNS := 0.8
## The player gone this far (world units) brings the camera back from a shot.
const STRAYS := 1.0
## A beast this heavy (kg) falls slowly (the last blow).
const BIG := 30.0
## How near a beast making ready to attack moves the camera (world units), and how fast it does (a share a second).
const WARY_REACH := 9.0
const WARY_PACE := 2.2
## Seconds the camera stays back once the beast has calmed down: making the image larger and smaller again costs a frame.
const WARY_STAYS := 1.5
const DRAW_PACE := 5.0
## Seconds of the jolt, of the arc's sweep and of the star.
const KICK_TIME := 0.2
const ARC_TIME := 0.24
## The frame of the cut shows by so much after the blow lands by the rules: the standstill holds that one, not the blade raised.
const MEETS := 0.045
const STAR_TIME := 0.12
const SPARK_TIME := 0.34
## How far each way the arc sweeps (radians), a plain blow's and the strongest's.
const ARC_HALF := Vector2(1.0, 1.5)
const PALE := Color(1.0, 0.98, 0.9)
const KEEN := Color(0.78, 0.92, 1.0)
## Seconds between the blows the benchmark plays (hold), and how near another player's figure is the one struck.
const HELD_EVERY := 0.3
const STRUCK_NEAR := 0.9

var game
var strength := SOFT
var look: Dictionary = LOOKS[SOFT]
## Whether one's own blow jolts the picture (Settings `shake`).
var jolts := true
var _dark: TextureRect
var _dark_now := 0.0
var _pull := 0.0
var _full := false
var _wary := 0.0
var _wary_left := 0.0
## The camera's shift toward the aim, toward the beast, and how much of the last blow's nearness shows.
var _aside := Vector2.ZERO
var _to_foe := Vector2.ZERO
var _last := 0.0
var _kick := Vector2.ZERO
var _kick_left := 0.0
## Blows on their way: {left, at, from, way, power, killed, kind, animal, shot}.
var _blows: Array[Dictionary] = []
## Arcs: {age, way (on the screen), power}; stars: {age, at, size, colour}; sparks: {age, at, go, colour}.
var _arcs: Array[Dictionary] = []
var _stars: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
## Shots flying: {node, points: [[at, age]], landed}.
var _shots: Array[Dictionary] = []
var _streak := MeshInstance3D.new()
var _streak_lines := ImmediateMesh.new()
## The camera with a shot: {node, stage ("fly", "stay", "back"), left, at, to, from, near}.
var chase := {}
var _last_left := 0.0
var _last_at := Vector3.INF
var _slowed := false
var _rng := RandomNumberGenerator.new()
## The benchmark's blows one after another (hold), and the seconds to the next.
var _held := false
var _held_left := 0.0
## The other player of the duel going on (0 for none): its end is told once it is over.
var _rival := 0
var _drawn := false
var _quiet := true


func _init(g) -> void:
	game = g


func _ready() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 0.8, 1.0])
	ramp.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.02, 0.02, 0.06, 0.5), Color(0.02, 0.02, 0.06, 0.85)])
	var pic := GradientTexture2D.new()
	pic.gradient = ramp
	pic.fill = GradientTexture2D.FILL_RADIAL
	pic.fill_from = Vector2(0.5, 0.5)
	pic.fill_to = Vector2(1.08, 0.5)
	pic.width = 128
	pic.height = 128
	_dark = TextureRect.new()
	_dark.texture = pic
	_dark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.visible = false
	add_child(_dark)
	_streak.mesh = _streak_lines
	var m := ShaderMaterial.new()
	m.shader = LineShader
	m.render_priority = 3
	_streak.material_override = m
	_streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_streak.extra_cull_margin = 64.0
	_streak.visible = false
	game.world_root.add_child(_streak)


func set_strength(n: int) -> void:
	n = clampi(n, OFF, BRIGHT)
	if n == strength:
		return
	if n == OFF:
		_stop()
	strength = n
	look = LOOKS[strength]


## The benchmark's fight without an end (`on`), bright, the camera backed off.
func hold(on: bool) -> void:
	_held = on
	set_strength(BRIGHT if on else int(game.settings.value("fight_fx", SOFT)))


## Leaves nothing of it on the screen: the camera, the edges and the world's pace as they were.
func _stop() -> void:
	_quiet = true
	chase = {}
	for list: Array in [_blows, _arcs, _stars, _sparks, _shots]:
		list.clear()
	_pull = 0.0
	_wary = 0.0
	_wary_left = 0.0
	_last = 0.0
	_last_left = 0.0
	_kick_left = 0.0
	_dark_now = 0.0
	_aside = Vector2.ZERO
	_to_foe = Vector2.ZERO
	_pace_back()
	if _dark != null:
		_dark.visible = false
	_streak.visible = false
	var view = game.view
	view.follow = Vector3.INF
	view.aside = Vector2.ZERO
	view.push = Vector2.ZERO
	view.set_zoom(1.0)
	queue_redraw()


func _pace_back() -> void:
	if _slowed:
		_slowed = false
		Engine.time_scale = 1.0


## A shot's model `node` begins its flight to `to` (Props.fly_shot): it leaves a streak, but `what` burns: that one
## has a tail of its own (BurningShots).
func trail(node: Node3D, to: Vector3, what: String) -> void:
	if strength != OFF:
		_shots.append({"node": node, "points": [], "to": to, "hit": Tools.bursts(Items.get_item(what)), "bare": float(Items.get_item(what).get("burning_shot", 0.0)) > 0.0})


## One's own blow or shot (`done`, the server's reply; Controls._did) lands in `lands` seconds; `share` how long a blade
## was held on for it, `node` the shot's model in flight.
func struck(done: Dictionary, lands: float, share := 0.0, node: Node3D = null) -> void:
	if strength == OFF:
		return
	var me: Vector3 = game.player.position
	var is_shot := done.has("shot")
	if is_shot and node != null:
		trail(node, done.shot[2], done.shot[0])
		_shots.back().hit = _shots.back().hit or done.get("hit", false)
	var at: Vector3 = done.at if done.get("at", Vector3.INF).is_finite() else me
	if not is_shot and game.player.work_kind == "slash":
		var toward := Vector2(at.x - me.x, at.z - me.z)
		if toward.length() < 0.05:
			toward = Vector2(game.controls.step())
		_arc(PixelView.screen_dir(toward).normalized(), share, maxf(0.0, lands - 0.02))
	if not done.get("hit", false):
		return
	var b := {"left": lands + (0.0 if is_shot else MEETS), "at": at, "from": me, "power": share, "killed": false, "kind": "", "animal": null, "shot": is_shot}
	if done.has("animal"):
		var a = game.wildlife.by_id(int(done.animal))
		b.animal = a
		b.killed = a == null or a.gone
		b.kind = a.kind if a != null else game.creatures.kind_of_dying(int(done.animal))
	_blows.append(b)
	if is_shot and node != null and b.killed and me.distance_to(at) >= maxf(FAR_LEAST, FAR_SHARE * CELL * float(Tools.weapon(game.controls.held()).get("range", 0.0))) \
			and not _danger():
		chase = {"node": node, "stage": "fly", "at": done.shot[1], "to": at, "from": me, "left": 0.0, "near": 0.0}


## Whether the camera is away with a shot: a tap on the world then only brings it back (Controls).
func away() -> bool:
	return not chase.is_empty()


## Any touch or key brings the camera back at once.
func let_go() -> void:
	if not chase.is_empty() and chase.stage != "back":
		chase.stage = "back"
		chase.left = RETURNS * 0.5
		chase.whole = RETURNS * 0.5


## Whether a beast is after the player, or they are in a fight with another.
func _danger() -> bool:
	return _threat() != null or (game.duel != null and game.duel.dueling())


## The nearest beast making ready to attack or attacking the player, null for none.
func _threat():
	var best = null
	var best_d := WARY_REACH
	for a in game.wildlife.animals:
		if a.gone or not AiRules.attacks(a):
			continue
		var d: float = a.pos.distance_to(game.player.position)
		if d < best_d:
			best_d = d
			best = a
	return best


func step(delta: float) -> void:
	var view = game.view
	if strength == OFF:
		return
	if view.perspective:
		if not _quiet:
			_stop()
		return
	if Engine.time_scale <= 0.0:
		# (The photo mode stands the world still: so do these.)
		return
	_quiet = false
	_watch_duel()
	if _held:
		_play_held(delta)
	# The last blow goes by the real time of the frame, not the slowed one.
	var real := delta / maxf(Engine.time_scale, 0.01)
	_step_blows(delta)
	_step_shots(delta)
	var zoom := 1.0
	var aside := Vector2.ZERO
	var dark := 0.0
	# A weapon drawn.
	var aim = game.controls.aim
	var pulled: float = aim.share() if aim.drawing else 0.0
	_pull = move_toward(_pull, pulled, delta * (DRAW_PACE if pulled < _pull else 100.0))
	if _pull > 0.0:
		var k := smoothstep(0.0, 1.0, _pull)
		zoom *= lerpf(1.0, look.draw_zoom, k)
		dark = maxf(dark, look.draw_dark * k)
		if aim.drawing:
			var p: Vector3 = aim.aim_point()
			var off := PixelView.screen_plane(p) - PixelView.screen_plane(game.player.position)
			_aside = _aside.lerp(off.limit_length(look.draw_aside) * k, minf(1.0, delta * DRAW_PACE))
	if not aim.drawing:
		_aside = _aside.lerp(Vector2.ZERO, minf(1.0, delta * DRAW_PACE))
	if aim.drawing and _pull >= 1.0 and not _full:
		_full = true
		_star(game.player.position + Vector3(0.0, 0.75, 0.0) + _ahead(aim.aim_point()) * 0.35, look.star, KEEN)
	elif not aim.drawing:
		_full = false
	aside += _aside
	# A beast makes ready.
	var foe = _threat()
	_wary_left = WARY_STAYS if foe != null or _held else maxf(0.0, _wary_left - delta)
	_wary = move_toward(_wary, 1.0 if _wary_left > 0.0 else 0.0, delta * WARY_PACE)
	if _wary > 0.0:
		var k := smoothstep(0.0, 1.0, _wary)
		zoom *= lerpf(1.0, look.wary, k)
		dark = maxf(dark, look.wary_dark * k)
		if foe != null:
			_to_foe = _to_foe.lerp((PixelView.screen_plane(foe.pos) - PixelView.screen_plane(game.player.position)) * 0.4, minf(1.0, delta * 3.0))
	if foe == null:
		_to_foe = _to_foe.lerp(Vector2.ZERO, minf(1.0, delta * 3.0))
	aside += _to_foe
	# The last blow.
	if _last_left > 0.0:
		_last_left = maxf(0.0, _last_left - real)
		var t: float = 1.0 - _last_left / look.last_time
		if _slowed:
			Engine.time_scale = lerpf(look.last_pace, 1.0, smoothstep(0.55, 1.0, t))
			if _last_left <= 0.0:
				_pace_back()
	_last = move_toward(_last, 1.0 if _last_left > 0.0 else 0.0, real * (9.0 if _last_left > 0.0 else 2.2))
	if _last > 0.0:
		var k := smoothstep(0.0, 1.0, _last)
		zoom *= lerpf(1.0, look.last_zoom, k)
		if chase.is_empty() and _last_at.is_finite():
			aside += (PixelView.screen_plane(_last_at) - PixelView.screen_plane(game.player.position)) * 0.6 * k
	# The camera with a shot.
	view.follow = Vector3.INF
	if not chase.is_empty():
		_step_chase(real)
		if not chase.is_empty():
			view.follow = chase.at
			zoom = maxf(zoom, lerpf(1.0, look.chase, chase.near))
	view.set_zoom(zoom, look.wary)
	view.aside = aside
	# The jolt: out at once, back with a small swing.
	view.push = Vector2.ZERO
	if _kick_left > 0.0:
		_kick_left = maxf(0.0, _kick_left - real)
		var t := 1.0 - _kick_left / KICK_TIME
		view.push = _kick * cos(t * PI * 1.5) * (1.0 - t)
	_dark_now = move_toward(_dark_now, dark, real * 4.0)
	_dark.visible = _dark_now > 0.01
	if _dark.visible:
		_dark.size = Vector2(view.image_size)
		_dark.modulate.a = _dark_now
	for list: Array in [_arcs, _stars, _sparks]:
		for i in range(list.size() - 1, -1, -1):
			list[i].age += delta
			if list[i].age > list[i].ends:
				list.remove_at(i)
	var draws := not (_arcs.is_empty() and _stars.is_empty() and _sparks.is_empty())
	if draws or _drawn:
		queue_redraw()
	_drawn = draws


## The end of a duel is a last blow too: of the one who lost it.
func _watch_duel() -> void:
	if game.duel != null and game.duel.dueling():
		_rival = game.duel.rival_id()


## The player's duel ended with `outcome` (Duel.over).
func duel_over(outcome: String) -> void:
	var f = game.others.figure_of(_rival) if game.others != null and outcome == "won" else null
	_rival = 0
	if outcome == "lost":
		last_blow(game.player.position)
	elif f != null:
		last_blow(f.position)


func _play_held(delta: float) -> void:
	_held_left -= delta
	if _held_left > 0.0:
		return
	_held_left = HELD_EVERY
	var at: Vector3 = game.player.position + Vector3(0.9, 0.6, 0.0)
	_arc(Vector2.RIGHT, 1.0, 0.0)
	_sparkle(at, Vector2.RIGHT, 1.0)


func _arc(way: Vector2, power: float, wait: float) -> void:
	_arcs.append({"age": -wait, "ends": ARC_TIME, "way": way, "power": power})


func _star(at: Vector3, size: int, colour: Color) -> void:
	_stars.append({"age": 0.0, "ends": STAR_TIME + look.stop.x, "at": at, "size": size, "colour": colour})


## The star and the sparks where a blow of power `k` going `way` on the screen meets at `at`.
func _sparkle(at: Vector3, way: Vector2, k: float) -> void:
	var from := at + Vector3(0.0, 0.1, 0.0)
	_star(from, roundi(look.star * lerpf(1.0, 1.5, k)), PALE.lerp(KEEN, k))
	for i in roundi(look.sparks * lerpf(1.0, 1.6, k)):
		_sparks.append({"age": _rng.randf_range(-0.03, 0.05), "ends": SPARK_TIME, "at": from,
			"go": Vector2.from_angle(way.angle() + _rng.randf_range(-1.0, 1.0)) * _rng.randf_range(35.0, 90.0),
			"colour": PALE.lerp(Color(1.0, 0.75, 0.35), _rng.randf())})


func _ahead(to: Vector3) -> Vector3:
	var d := Vector3(to.x - game.player.position.x, 0.0, to.z - game.player.position.z)
	return d.normalized() if d.length() > 0.01 else Vector3.ZERO


func _step_chase(delta: float) -> void:
	var me: Vector3 = game.player.position
	if _danger() or me.distance_to(chase.from) > STRAYS:
		let_go()
	match chase.stage:
		"fly":
			chase.near = minf(1.0, chase.near + delta * 2.5)
			if is_instance_valid(chase.node) and chase.node.visible and chase.at.distance_to(chase.to) > 0.4:
				chase.at = chase.node.position
			elif not is_instance_valid(chase.node) or chase.at.distance_to(chase.to) <= 0.4:
				chase.at = chase.to
				chase.stage = "stay"
				chase.left = STAYS
			else:
				chase.at = game.player.position + Vector3(0.0, 0.5, 0.0)
		"stay":
			chase.left -= delta
			if chase.left <= 0.0:
				chase.stage = "back"
				chase.left = RETURNS
				chase.whole = RETURNS
		"back":
			chase.left -= delta
			var k := smoothstep(0.0, 1.0, 1.0 - maxf(0.0, chase.left) / chase.whole)
			if not chase.has("back_from"):
				chase.back_from = chase.at
			chase.near = 1.0 - k
			chase.at = chase.back_from.lerp(game.player.position + Vector3(0.0, 0.5, 0.0), k)
			if chase.left <= 0.0:
				chase = {}


func _step_blows(delta: float) -> void:
	for i in range(_blows.size() - 1, -1, -1):
		var b: Dictionary = _blows[i]
		b.left -= delta
		if b.left > 0.0:
			continue
		_blows.remove_at(i)
		_land(b)


## Blow `b` meets what it was aimed at.
func _land(b: Dictionary) -> void:
	var k: float = clampf(b.power, 0.0, 1.0)
	var off := Vector2(b.at.x - b.from.x, b.at.z - b.from.z)
	var way := PixelView.screen_dir(off).normalized() if off.length() > 0.01 else Vector2.RIGHT
	var stop: float = lerpf(look.stop.x, look.stop.y, k)
	if not b.shot:
		if jolts:
			_kick = way * lerpf(look.kick.x, look.kick.y, k)
			_kick_left = KICK_TIME
		game.player.hold_work(stop)
	if b.animal != null or b.killed:
		game.creatures.hold(b.animal, stop)
	elif game.others != null:
		for id: int in game.others.people:
			var f = game.others.figure_of(id)
			if f != null and f.position.distance_to(b.at) < STRUCK_NEAR:
				f.hold_work(stop)
	_sparkle(b.at, way, k)
	_ground_dust(b.at)
	if b.killed and (b.shot and not chase.is_empty() or float(AiRules.SPECIES.get(b.kind, {}).get("mass", 0.0)) >= BIG):
		last_blow(b.at)


## The last blow of a hunt or a duel, at `at`: near and, alone in one's own world, slow.
func last_blow(at: Vector3) -> void:
	if strength == OFF:
		return
	_last_left = look.last_time
	_last_at = at
	if game.link.alone():
		_slowed = true
		Engine.time_scale = look.last_pace


## Dust, snow or chips of the ground under `at`.
func _ground_dust(at: Vector3) -> void:
	var c := Vector3i((at / CELL).floor())
	for y in range(c.y, c.y - 4, -1):
		var m: int = game.world.get_cell(c.x, y, c.z)
		if m > 0:
			game.effects.burst(Vector3(at.x, (y + 1) * CELL + 0.05, at.z), m)
			if strength == BRIGHT:
				game.effects.burst(Vector3(at.x + 0.15, (y + 1) * CELL + 0.05, at.z + 0.1), m)
			return


## The streaks behind the shots in flight.
func _step_shots(delta: float) -> void:
	if _shots.is_empty():
		_streak.visible = false
		return
	_streak_lines.clear_surfaces()
	var any := false
	for i in range(_shots.size() - 1, -1, -1):
		var s: Dictionary = _shots[i]
		var flies: bool = is_instance_valid(s.node) and not s.node.is_queued_for_deletion()
		for p: Array in s.points:
			p[1] += delta
		while not s.points.is_empty() and s.points[0][1] > look.tail:
			s.points.pop_front()
		if flies and s.node.visible:
			s.points.append([s.node.position, 0.0])
		elif not flies and not s.has("fell"):
			s.fell = true
			if not s.hit:
				_ground_dust(s.to + Vector3(0.0, 0.1, 0.0))
		if not flies and s.points.is_empty():
			_shots.remove_at(i)
			continue
		if s.bare or s.points.size() < 2:
			continue
		if not any:
			_streak_lines.surface_begin(Mesh.PRIMITIVE_LINES)
			any = true
		var up := Vector3(0.0, 1.0 / PixelView.PIXELS_PER_UNIT / maxf(PixelView.slope, 0.2), 0.0)
		for row in (2 if strength == BRIGHT else 1):
			for j in range(1, s.points.size()):
				for q: Array in [s.points[j - 1], s.points[j]]:
					var fade: float = clampf(1.0 - q[1] / look.tail, 0.0, 1.0)
					_streak_lines.surface_set_color(Color(PALE, minf(0.98, look.streak * fade * (1.0 if row == 0 else 0.45))))
					_streak_lines.surface_add_vertex(q[0] - up * row)
	if any:
		_streak_lines.surface_end()
	_streak.visible = any


func _draw_px(at: Vector2, c: Color) -> void:
	draw_rect(Rect2(at.floor(), Vector2.ONE), c)


func _draw() -> void:
	var view = game.view
	if strength == OFF or view.camera == null:
		return
	for a in _arcs:
		if a.age >= 0.0:
			_draw_arc_of(a)
	for s in _stars:
		if s.age < 0.0:
			continue
		var at: Vector2 = view.image_of(s.at).floor()
		var t: float = clampf(s.age / (STAR_TIME + look.stop.x), 0.0, 1.0)
		var n := maxi(1, roundi(s.size * (1.0 - t * t)))
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			for i in range(1, n + 1):
				_draw_px(at + d * i, Color(s.colour, 1.0 - 0.6 * float(i) / (n + 1)))
		if s.size > 4:
			for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				for i in range(1, n / 2 + 1):
					_draw_px(at + d * i, Color(s.colour, 0.8 - 0.5 * float(i) / n))
		draw_rect(Rect2(at - Vector2.ONE * (1.0 if n > 4 else 0.0), Vector2.ONE * (3.0 if n > 4 else 1.0)), Color.WHITE)
	for s in _sparks:
		if s.age < 0.0:
			continue
		var t: float = s.age / SPARK_TIME
		var p: Vector2 = view.image_of(s.at) + s.go * s.age * (1.0 - 0.4 * t) + Vector2(0.0, 90.0 * s.age * s.age)
		_draw_px(p, Color(s.colour, 1.0 - t * t))


## The arc a blade leaves: a crescent round the body on its way, its front bright, its tail thin.
func _draw_arc_of(a: Dictionary) -> void:
	var view = game.view
	var k: float = clampf(a.power, 0.0, 1.0)
	var t: float = clampf(a.age / ARC_TIME, 0.0, 1.0)
	var half := lerpf(ARC_HALF.x, ARC_HALF.y, k)
	var middle: Vector2 = view.image_of(game.player.position + Vector3(0.0, 0.45, 0.0))
	var side := 1.0 if a.way.x >= 0.0 else -1.0
	var r: float = look.arc_px * lerpf(1.0, 1.3, k)
	var thick := (2.0 if strength == SOFT else 4.0) * lerpf(1.0, 1.5, k)
	var front := lerpf(-half, half, smoothstep(0.0, 0.6, t))
	var back := lerpf(-half, half, smoothstep(0.5, 1.0, t))
	var steps := maxi(2, ceili((front - back) * r * 1.4))
	var seen := {}
	for i in steps + 1:
		var u := float(i) / steps
		var ang: float = a.way.angle() + side * lerpf(back, front, u)
		var wide := thick * sin(PI * clampf(u * 0.75 + 0.12, 0.0, 1.0))
		# A dark edge outside it, so it reads over pale ground.
		var rim := (middle + Vector2.from_angle(ang) * (r + 1.2) * Vector2(1.0, 0.8)).floor()
		if not seen.has(rim):
			seen[rim] = true
			_draw_px(rim, Color(0.1, 0.12, 0.2, 0.45 * look.arc * u * (1.0 - pow(t, 4.0))))
		var d := 0.0
		while d <= wide:
			var q := (middle + Vector2.from_angle(ang) * (r - d) * Vector2(1.0, 0.8)).floor()
			if not seen.has(q):
				seen[q] = true
				_draw_px(q, Color(Color.WHITE.lerp(KEEN, k), look.arc * lerpf(0.75, 1.0, u) * (1.0 - 0.6 * d / maxf(thick, 1.0)) * (1.0 - pow(t, 4.0))))
			d += 0.7


func _exit_tree() -> void:
	_pace_back()
