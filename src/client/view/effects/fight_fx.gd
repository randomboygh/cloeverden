extends Node2D
## How a fight feels (decision 349, the user's picks 2026-12-27): the camera drawn to the aim as a weapon is drawn, the
## streak behind a shot, the camera going along with a shot that kills something far off, the jolt of one's own blow, the
## moment both stand still as it lands, the moment all does as it kills (the user's ask 2027-01-02), the trail of a strong blow (and now and then of a tool's swing), the star and the sparks where it meets, the slow last
## blow, and the camera backing off while a beast makes ready to attack. The side of the screen a hurt comes from is
## BodyFeedback's (hurt_from). Drawn on the world's own pixels, inside the 3D view's viewport (as NearAir); the streak
## lies in the world, so trees hide it. It only looks: the server has decided the blow by the time any of it shows.
## `game` is the Main node; Main steps it before the camera.

const WorldData := preload("res://src/shared/world/world_data.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const HurtFx := preload("res://src/client/view/effects/hurt_fx.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const Flinch := preload("res://src/client/common/flinch.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const LineShader := preload("res://shaders/fishing_line.gdshader")

const CELL := WorldData.CELL
## How strong it all is (Settings `fight_fx`): OFF, SOFT, BRIGHT (LOOKS).
const OFF := 0
const SOFT := 1
const BRIGHT := 2
## By strength: `draw_zoom`, `draw_aside` (world units toward the aim) and `draw_dark` of a weapon drawn to the full;
## `streak` how see-through and `tail` how long (seconds) the streak behind a shot is; `chase` how near the camera goes
## with a shot; `kick` pixels of the jolt (a plain blow, the strongest); `stop` seconds of the standstill (the same);
## `arc` how see-through a swing's trail is and `arc_wide` how many pixels wider; `star` its rays in pixels, `sparks` how many;
## `freeze` seconds all stands still as a blow kills (freeze); `last_zoom`, `last_pace`, `last_time` of the last blow; `wary` how far the camera backs off and `wary_dark`.
const LOOKS := [{},
	{"draw_zoom": 1.05, "draw_aside": 1.2, "draw_dark": 0.35, "streak": 0.55, "tail": 0.16, "chase": 1.2,
		"kick": Vector2(1.0, 2.0), "stop": Vector2(0.05, 0.07), "arc": 0.75, "arc_wide": 0.0, "star": 3, "sparks": 4, "freeze": 0.12,
		"last_zoom": 1.12, "last_pace": 0.5, "last_time": 0.45, "wary": 0.93, "wary_dark": 0.25},
	{"draw_zoom": 1.14, "draw_aside": 2.6, "draw_dark": 0.75, "streak": 0.95, "tail": 0.3, "chase": 1.6,
		"kick": Vector2(3.0, 6.0), "stop": Vector2(0.09, 0.13), "arc": 1.0, "arc_wide": 1.5, "star": 7, "sparks": 12, "freeze": 0.18,
		"last_zoom": 1.35, "last_pace": 0.25, "last_time": 0.6, "wary": 0.84, "wary_dark": 0.6}]
## The share of the weapon's range past which a killing shot is followed, and the least of it (world units).
const FAR_SHARE := 0.45
const FAR_LEAST := 7.0
## Seconds the camera stays with what was shot, and takes to come back.
const STAYS := 0.75
const RETURNS := 0.8
## The player gone this far (world units) brings the camera back from a shot.
const STRAYS := 1.0
## The world's pace while all stands still (not 0: that is the photo mode's).
const FREEZE_PACE := 0.01
## The most one frame takes of it (seconds).
const FREEZE_FRAME := 0.05
## A beast this heavy (kg) falls slowly (the last blow).
const BIG := 30.0
## How near a beast making ready to attack moves the camera (world units), and how fast it does (a share a second).
const WARY_REACH := 9.0
const WARY_PACE := 2.2
## Seconds the camera stays back once the beast has calmed down: making the image larger and smaller again costs a frame.
const WARY_STAYS := 1.5
const DRAW_PACE := 5.0
## Seconds of the jolt, of the trail and of the star.
const KICK_TIME := 0.2
const ARC_TIME := 0.24
## The frame of the cut shows by so much after the blow lands by the rules: the standstill holds that one, not the blade raised.
const MEETS := 0.045
const STAR_TIME := 0.12
const SPARK_TIME := 0.34
## The trail of what is swung, by the swing (player.yaml: its two blows, the scythe's) and the way the figure is drawn (the
## west ones flipped): a crescent on an ellipse round [x, y] of the figure's 13x16 pixels, [its half width and height], from
## one angle to another (degrees clockwise from up, as the frames of the swing go: tools/art/player/player_moves_art.gd), how many
## pixels wide at its front, whether it is before the body. The user's picks of 2026-12-27.
const TRAILS := {
	"chop": {"s": [3, 3, 5, 12, 350, 190, 3, true], "se": [5, 6, 13, 14, 0, 102, 4, true], "e": [6, 5, 14, 13, 0, 100, 4, true],
		"ne": [6, 6, 14, 14, -5, 95, 4, false], "n": [6, 7, 13, 16, -15, 64, 4, false]},
	"slash": {"s": [6, 8, 12, 7, 275, 95, 4, true], "se": [6, 8, 14, 7, 275, 95, 4, true], "e": [6, 8, 14, 7, 275, 95, 4, true],
		"ne": [6, 8, 13, 13, 125, -48, 4, false], "n": [6, 8, 13, 12, 125, -52, 4, false]},
	"mow": {"s": [6, 8, 15, 7, 280, 95, 3, true], "se": [6, 8, 15, 7, 280, 95, 3, true], "e": [6, 8, 15, 7, 280, 95, 3, true],
		"ne": [6, 11, 15, 8, 85, -85, 3, false], "n": [6, 11, 15, 8, 85, -85, 3, false]},
}
const WEST := {"sw": "se", "w": "e", "nw": "ne"}
## Its colours: by the front, along it, at the tail.
const TRAIL_INK := [Color("f7f1e6"), Color("e2d8c6"), Color("c9bda9")]
## The body a trail behind it does not show through, in the figure's pixels.
const BODY := Rect2i(1, -1, 11, 17)
## A tool leaves a trail about once in so many swings; a blade by a strong blow only.
const TOOL_TRAIL := 4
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
## Trails of swings: {age, ends, px (_trail_px), flip, power}; stars: {age, at, size, colour}; sparks: {age, at, go, colour}.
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
## Seconds left of the standstill of all (freeze), and whether the world's pace was taken for it.
var _freeze_left := 0.0
var _stilled := false
var _rng := RandomNumberGenerator.new()
## The benchmark's blows one after another (hold), and the seconds to the next.
var _held := false
var _held_left := 0.0
## The other player of the duel going on (0 for none): its end is told once it is over.
var _rival := 0
var _drawn := false
var _quiet := true
## The pixels of the trails drawn so far (_trail_px), by "swing|way".
var _trails := {}
## The player's last swing looked at (Player.work_n; _watch_swing).
var _swings := -1


## The blows that hurt somebody (Protocol.HURT), with the effects off too: then only the flinch and the sound.
var hurts: HurtFx


func _init(g) -> void:
	game = g
	hurts = HurtFx.new(g)


## The server's word of a blow that hurt somebody (HurtFx.took).
func hurt(number: int, from: Vector3, points: int, what: String, last := false) -> void:
	hurts.took(number, from, points, what, last)


## The voice of the player's blow `done` with `item` in the hand (HurtFx.voice).
func voice(done: Dictionary, item: String) -> String:
	return hurts.voice(done, item)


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
	if game.creatures != null:
		game.creatures.whitens = n != OFF


## The benchmark's fight without an end (`on`), bright, the camera backed off.
func hold(on: bool) -> void:
	_held = on
	hurts.held = on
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
	_freeze_left = 0.0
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
	if _slowed or _stilled:
		_slowed = false
		_stilled = false
		Engine.time_scale = 1.0


## A blow that kills (or ends a duel) meets the body: for a moment all stands still. The picture keeps its frame, that of the
## touch (still, MainFrame._draw_view), so it is the same with others in the world; alone, the world waits too, and nothing
## jumps after it. Seconds the one struck is white (Player.whiten).
func freeze() -> float:
	if game.view.perspective or Engine.time_scale <= 0.0:
		return Flinch.WHITE_TIME
	_freeze_left = look.freeze
	if game.link.alone():
		_stilled = true
		Engine.time_scale = FREEZE_PACE
	return look.freeze + Flinch.WHITE_TIME


## Whether all stands still now: the 3D view is left on its last picture.
func still() -> bool:
	return _freeze_left > 0.0


## All goes on again (the standstill is over, or the game paused in it).
func thaw() -> void:
	_freeze_left = 0.0
	if _stilled:
		_stilled = false
		Engine.time_scale = look.last_pace if _slowed else 1.0


## The standstill goes by the frames' real time. Whether it is on.
func _step_freeze(delta: float) -> bool:
	if _freeze_left <= 0.0:
		return false
	# (The frame it began in was still counted at the pace before.)
	_freeze_left -= minf(delta / maxf(Engine.time_scale, FREEZE_PACE), FREEZE_FRAME)
	if _freeze_left <= 0.0:
		thaw()
	return true


## A shot's model `node` begins its flight to `to` (Props.fly_shot): it leaves a streak, but `what` burns: that one
## has a tail of its own (BurningShots).
func trail(node: Node3D, to: Vector3, what: String) -> void:
	if strength != OFF:
		_shots.append({"node": node, "points": [], "to": to, "hit": Tools.bursts(Items.get_item(what)), "bare": float(Items.get_item(what).get("shot", {}).get("burning", 0.0)) > 0.0})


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
	if not is_shot and share >= WorldActions.STRONG_FROM and _is_blade():
		_swept(game.player.swing, share, maxf(0.0, lands - 0.02))
	if not done.get("hit", false):
		return
	var b := {"left": lands + (0.0 if is_shot else MEETS), "at": at, "from": me, "power": share, "killed": false, "kind": "", "animal": null, "shot": is_shot, "ends": null}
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


## The nearest beast making ready to attack or attacking the player (not one at a mouse or at another), null for none.
func _threat():
	var best = null
	var best_d := WARY_REACH
	for a in game.wildlife.animals:
		if a.gone or not a.after_me or not AiRules.attacks(a):
			continue
		var d: float = a.pos.distance_to(game.player.position)
		if d < best_d:
			best_d = d
			best = a
	return best


func step(delta: float) -> void:
	var view = game.view
	hurts.step(delta)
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
	if _step_freeze(delta):
		return
	_watch_swing()
	if _held:
		_play_held(delta)
	# The last blow goes by the real time of the frame, not the slowed one.
	var real := delta / maxf(Engine.time_scale, 0.01)
	_step_blows(delta)
	_step_kicks(delta)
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
		if _slowed and not still():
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
		if strength != OFF:
			game.player.whiten(freeze())
	elif f != null:
		last_blow(f.position)
		if not decides(f) and strength != OFF:
			f.whiten(freeze())


func _play_held(delta: float) -> void:
	_held_left -= delta
	if _held_left > 0.0:
		return
	_held_left = HELD_EVERY
	var at: Vector3 = game.player.position + Vector3(0.9, 0.6, 0.0)
	_swept("slash", 1.0, 0.0)
	_sparkle(at, Vector2.RIGHT, 1.0)


## Whether the hand in use holds a blade to fight with: it leaves a trail by a strong blow only (struck).
func _is_blade() -> bool:
	return game.player.work_kind == "slash" and bool(Tools.weapon(game.controls.held()).get("trail", false))


## A tool's swing begun leaves a trail now and then (TOOL_TRAIL).
func _watch_swing() -> void:
	var p = game.player
	if p.work_n == _swings:
		return
	var first := _swings < 0
	_swings = p.work_n
	if first or not TRAILS.has(p.swing) or _is_blade() or _rng.randi() % TOOL_TRAIL != 0:
		return
	if p.work_kind == "slash" and not Items.get_item(game.controls.held()).get("trail", false):
		return
	_swept(p.swing, 0.0, p.work_length * 0.5 - 0.02)


## The trail of the player's swing `swing` of power `power`, `wait` seconds from now.
func _swept(swing: String, power: float, wait: float) -> void:
	var p = game.player
	var way: String = p.drawn_facing()
	# With the left hand in use the figure is the opposite direction's, flipped (Figure).
	var flip: bool = p.held.active == "left"
	if flip:
		way = Figure.opposite(way)
	if WEST.has(way):
		way = WEST[way]
		flip = not flip
	_arcs.append({"age": -wait, "ends": ARC_TIME, "px": _trail_px(swing, way), "flip": flip, "power": power})


## The pixels of the trail of swing `swing` drawn facing `way`: [the pixel from the figure's box, how far along the trail
## (1 at its front), how deep in it from its outer edge, how wide it is there].
func _trail_px(swing: String, way: String) -> Array:
	var key := swing + "|" + way
	if not _trails.has(key):
		var t: Array = TRAILS.get(swing, TRAILS.slash)[way]
		var out := []
		for y in range(t[1] - t[3] - 1, t[1] + t[3] + 2):
			for x in range(t[0] - t[2] - 1, t[0] + t[2] + 2):
				if not t[7] and BODY.has_point(Vector2i(x, y)):
					continue
				var d := Vector2((x - t[0]) / float(t[2]), (t[1] - y) / float(t[3]))
				var r := d.length()
				var depth: float = (1.0 - r) * Vector2(t[2] * d.x, t[3] * d.y).length() / maxf(r, 0.001)
				if depth < -0.5 or depth > 9.0:
					continue
				var a := rad_to_deg(atan2(d.x, d.y))
				for turn: float in [-360.0, 0.0, 360.0]:
					var u: float = (a + turn - t[4]) / (t[5] - t[4])
					if u >= 0.0 and u <= 1.0:
						out.append([Vector2(x, y), u, depth, t[6] * pow(u, 0.8)])
		_trails[key] = out
	return _trails[key]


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


## A shield held up at `at` met a blow that came from `from`: the star and the sparks fly from it toward the one who
## struck, the picture jolts with the player's own (`mine`).
func parried(at: Vector3, from: Vector3, mine: bool) -> void:
	if strength == OFF:
		return
	var off := Vector2(from.x - at.x, from.z - at.z)
	var way := PixelView.screen_dir(off).normalized() if off.length() > 0.01 else Vector2.RIGHT
	if mine and jolts:
		_kick = -way * look.kick.x
		_kick_left = KICK_TIME
	_sparkle(at, way, 0.5)


## The body dashes along `way` (Dash): dust off the ground where it stood.
func dashed(way: Vector2) -> void:
	var at: Vector3 = game.player.position
	_ground_dust(at)
	_ground_dust(at - Vector3(way.x, 0.0, way.y).normalized() * 0.2)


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
		if k > 0.0 and not b.shot:
			# A strong blow shoves it: the ground flies from under it.
			_ground_dust(b.at + Vector3(off.x, 0.0, off.y).normalized() * 0.3)
	else:
		var f = b.ends if is_instance_valid(b.ends) else person_at(b.at)
		if f != null:
			f.hold_work(stop)
			f.take_blow(b.from, k)
			if b.ends != null:
				f.whiten(freeze())
	_sparkle(b.at, way, k)
	_ground_dust(b.at)
	if b.killed and (b.shot and not chase.is_empty() or float(AiRules.SPECIES.get(b.kind, {}).get("mass", 0.0)) >= BIG):
		last_blow(b.at)
	if b.killed and game.creatures.finish(look.freeze):
		freeze()


## The figure of another player standing where a blow lands, `at`, null for none.
func person_at(at: Vector3):
	if game.others != null and at.is_finite():
		for id: int in game.others.people:
			var f = game.others.figure_of(id)
			if f != null and f.position.distance_to(at) < STRUCK_NEAR:
				return f
	return null


## Whether a blow of the player's own is on its way to somebody at `at`: it shows them struck as it lands.
func expects(at: Vector3) -> bool:
	return _blows.any(func(b: Dictionary) -> bool: return b.animal == null and not b.killed and b.at.distance_to(at) < STRUCK_NEAR * 1.5)


## A blow of the player's own on its way to the player of figure `f` ends them: shown so as it lands. Whether there is one.
func decides(f) -> bool:
	for b in _blows:
		if b.animal == null and not b.killed and b.at.distance_to(f.position) < STRUCK_NEAR * 1.5:
			b.ends = f
			return true
	return false


## The last blow of a hunt or a duel, at `at`: near and, alone in one's own world, slow.
func last_blow(at: Vector3) -> void:
	if strength == OFF:
		return
	_last_left = look.last_time
	_last_at = at
	if game.link.alone():
		_slowed = true
		Engine.time_scale = look.last_pace


## A beast that rushes throws up the ground: as it paws it making ready, and on its way.
func _step_kicks(delta: float) -> void:
	_kick_in -= delta
	if _kick_in > 0.0:
		return
	_kick_in = KICKS
	for a in game.wildlife.animals:
		if (a.state == "rush" or a.state == "windup" and AiRules.SPECIES[a.kind].strike == "rush") and not a.gone \
				and a.pos.distance_to(game.player.position) < KICKS_SEEN:
			_ground_dust(a.pos)

## Seconds between two such puffs, how far off they are drawn (world units).
const KICKS := 0.16
const KICKS_SEEN := 24.0
var _kick_in := 0.0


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
			_draw_trail(a)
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


## The trail `a` of a swing: a crescent whose front runs the way of the swing and whose tail runs after it.
func _draw_trail(a: Dictionary) -> void:
	var k: float = clampf(a.power, 0.0, 1.0)
	var t: float = clampf(a.age / ARC_TIME, 0.0, 1.0)
	var front := smoothstep(0.0, 0.35, t)
	var back := smoothstep(0.3, 1.0, t)
	var wider: float = look.arc_wide + 1.5 * k
	# The figure's box in its frame (tools/art/player/player_art.gd ORIGIN), the frame's middle and bottom at the feet.
	var corner: Vector2 = game.view.image_of(game.player.position).floor() + Vector2(-7.0, -16.0)
	for q: Array in a.px:
		var u: float = q[1]
		if u > front or u < back:
			continue
		var wide: float = q[3] * (1.0 - 0.5 * back) + wider * u
		if q[2] > maxf(0.5, wide - 0.5):
			continue
		var tone: Color = TRAIL_INK[2 if u < 0.35 else (1 if u < 0.65 or q[2] > wide * 0.6 else 0)]
		var at: Vector2 = q[0]
		if a.flip:
			at.x = 12.0 - at.x
		_draw_px(corner + at, Color(tone.lerp(KEEN, k * 0.5), look.arc * (1.0 - pow(t, 4.0))))


func _exit_tree() -> void:
	_pace_back()
