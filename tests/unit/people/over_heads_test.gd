extends "res://tests/unit/test_case.gd"
## What hangs over a figure, a beast, a crop or a thing (a gesture's icon, the dots and the clouds of one who does not look,
## the notes, the letters of sleep, the numbers of the body, a balloon, a mark, the words of a sign) stands as many pixels
## over it at every tilt of the camera (PixelView.up_drawn): a figure's picture is as tall at any of them, a height in the
## world is not. So do the breath at a mouth and the midges over a head (particle.gdshader `over_feet`). The names of the
## other players are in server_test, in a real game.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const PixelMarks := preload("res://src/client/game/pixel_marks.gd")
const PlayerScript := preload("res://src/client/view/figures/player.gd")
const Others := preload("res://src/client/view/figures/others.gd")
const YardMarks := preload("res://src/client/game/yard_marks.gd")
const BedMarks := preload("res://src/client/game/bed_marks.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const BodyFeedback := preload("res://src/client/ui/hud/body_feedback.gd")
const SackMarks := preload("res://src/client/ui/map/sack_marks.gd")
const SackWay := preload("res://src/client/ui/map/sack_way.gd")
const SignLabels := preload("res://src/client/view/models/sign_labels.gd")
const Effects := preload("res://src/client/view/effects/effects.gd")
const AirEffects := preload("res://src/client/view/effects/air_effects.gd")
const NatureEffects := preload("res://src/client/view/effects/nature_effects.gd")
const Creatures := preload("res://src/client/game/creatures.gd")

const CELL := WorldData.CELL
## The tilts the camera rests at, the least steep view first, and how many of them.
const TILTS := [-4, -3, -2, -1, 0, 1, 2, 3]
## Where what is marked stands.
const AT := Vector3(3.0, 2.0, 5.0)


class _View:
	## Interface pixels a pixel of the picture takes.
	var view_scale := 4.0
	var cam_target := Vector2.ZERO
	var idle := 0.0

	func screen_of(p: Vector3) -> Vector2:
		return PixelView.screen_plane(p) * PixelView.PIXELS_PER_UNIT * view_scale


class _Clock:
	func daylight() -> float:
		return 1.0


class _Sky:
	var sky_light := 1.0
	var flash := 0.0
	var daylight := 1.0
	var sun_height := 0.2
	var wind_now := Vector2.ZERO


class _Creatures:
	var looks := {"animals:hen": {"body": Vector2(0.5, 0.5)}}


## The marks drawn, kept.
class _Drawn extends PixelMarks:
	var list: Array = []

	func draw(what: Array) -> void:
		list = what


class _Way extends SackWay:
	var words := ""

	func _init() -> void:
		super(null)

	func at(_i: int) -> Vector3:
		return AT

	func level(_i: int) -> String:
		return words


class _Game:
	var view := _View.new()
	var clock := _Clock.new()
	var creatures = _Creatures.new()
	var player = {"position": AT}
	var others = null
	var world = null
	var wildlife = null
	var land := true
	var link = null
	var hud = null


func run() -> void:
	_test_up_drawn()
	_test_figure()
	_test_words()
	_test_marks()
	_test_things()
	_test_air()
	PixelView.set_view(0.0, 0.0)


## How many pixels of the picture up from `foot` the drawn (sheared) point `p` is.
static func _up(p: Vector3, foot := AT) -> float:
	return (PixelView.screen_plane(foot) - PixelView.plane_of(Vector2(p.x, p.z))).y * PixelView.PIXELS_PER_UNIT


## `what` is as far up at every tilt, for the camera turned any way, as `high` (a call: pixels up from its foot) finds it at
## the first of them: `most` pixels off at the most.
func _keeps(what: String, high: Callable, most := 0.02) -> void:
	for turn: float in [0.0, PI / 4.0]:
		PixelView.set_view(turn, 0.0)
		var rest: float = high.call()
		var found := TILTS.map(func(tilt: int) -> float:
			PixelView.set_view(turn, tilt * PixelView.TILT_STEP)
			return snappedf(high.call(), 0.01))
		_check(rest > 4.0 and found.all(func(px: float) -> bool: return absf(px - rest) <= most),
			"%s stands as high at every tilt (%.2f px at rest, %s)" % [what, rest, found])
	PixelView.set_view(0.0, 0.0)


func _test_up_drawn() -> void:
	for tilt: int in TILTS:
		PixelView.set_view(0.7, tilt * PixelView.TILT_STEP)
		var way := PixelView.screen_plane(AT + PixelView.up_drawn(1.5)) - PixelView.screen_plane(AT)
		_check(way.is_equal_approx(Vector2(0.0, -1.5)), "straight up the picture by as much at tilt %d: %s" % [tilt, way])
	PixelView.set_first_person(0.0)
	_check(PixelView.up_drawn(1.5) == Vector3(0.0, 1.5, 0.0), "heights drawn as they are are taken as they are")
	PixelView.set_view(0.0, 0.0)


## Over the player's figure and another's.
func _test_figure() -> void:
	var f = PlayerScript.new()
	f.gesture_icon = PlayerScript.snore_letter()
	f.add_child(f.gesture_icon)
	f.gesture = "wave"
	_keeps("a gesture's icon", func() -> float:
		f._gesture_from = Time.get_ticks_msec() / 1000.0
		f._show_gesture(AT)
		return _up(f.gesture_icon.position))
	f.gesture = ""
	f.set_away("typing")
	# A dot hops a pixel up in its turn.
	_keeps("the dots of one writing", func() -> float:
		f._show_away(AT)
		return _up(f._away_parts[1].position), 1.02)
	f.set_away("menu")
	_keeps("the clouds round the head of one in a window", func() -> float:
		f._show_away(AT)
		return f._away_parts.reduce(func(sum: float, z: Sprite3D) -> float: return sum + _up(z.position), 0.0) / 3.0)
	f.set_away("")
	for i in PlayerScript.SNORE_LETTERS:
		f.snore.append(PlayerScript.snore_letter())
		f.add_child(f.snore[i])
	f.anim = "sleep"
	f.anim_time = PlayerScript.SNORE_TIME * 0.9
	for i in PlayerScript.SNORE_LETTERS:
		_keeps("letter %d of a sleeper" % i, func() -> float:
			f._snore(AT)
			return _up(f.snore[i].position))
	f.tunes.append(PlayerScript.snore_letter())
	f.add_child(f.tunes[0])
	f._tune_from.append(0.0)
	f._tune_side.append(1.0)
	f._tune_clock = PlayerScript.TUNE_TIME * 0.5
	_keeps("a note over one who plays", func() -> float:
		f._show_tunes(AT)
		return _up(f.tunes[0].position))
	f.free()


## The balloon of what the player said and the numbers of the body, on the interface: whole pixels of it.
func _test_words() -> void:
	var game := _Game.new()
	var others = Others.new()
	others.speak(-1, "hello")
	others.game = game
	var step := 1.0 / game.view.view_scale + 0.01
	_keeps("one's own balloon", func() -> float:
		others._place_labels()
		var line: Control = others._own.line
		return (game.view.screen_of(AT).y - line.position.y - line.size.y) / game.view.view_scale, step)
	others.free()
	var body = BodyFeedback.new(game)
	body.preview("heal", 7)
	_keeps("a number of the body", func() -> float:
		body._move_floats(0.0)
		var row: Control = body.floats[0].node
		return (game.view.screen_of(AT).y - row.position.y - row.size.y) / game.view.view_scale, step)
	body.free()


## The same of the middle of mark `m` (PixelMarks.draw), which the shader draws up from the point it stands at as it does the
## rows of a beast's picture.
static func _mark_up(m: Array) -> float:
	var t := PixelMarks.place(m)
	return _up(PixelView.shear(t.origin)) + (t * PixelMarks.MIDDLE - t.origin).y * PixelView.PIXELS_PER_UNIT


## Over a beast of the yard and over a bed.
func _test_marks() -> void:
	var game := _Game.new()
	var hen := RemoteWildlife.Animal.new()
	hen.kind = "animals:hen"
	hen.pos = AT
	game.wildlife = {"animals": []}
	var yard := YardMarks.new(game)
	var drawn := _Drawn.new(null, YardMarks.shape(), 1)
	yard._drawn = drawn
	yard.marks = [[hen, 0]]
	yard._look_at = INF
	_keeps("a mark over a beast", func() -> float:
		yard.update(0.0)
		return _mark_up(drawn.list[0]))
	_check(drawn.list[0][0] == AT, "it stands where the beast does, so the cut of the levels takes it with the beast (%s)" % [drawn.list[0][0]])
	var high: float = drawn.list[0][3]
	hen.lift = 1.0
	yard.update(0.0)
	_check(drawn.list[0][0] == AT + Vector3.UP and drawn.list[0][3] == high, "one that leaps takes its mark up with it (%s)" % [drawn.list[0]])
	var beds := BedMarks.new(game)
	drawn = _Drawn.new(null, BedMarks.shape(), 1)
	beds._drawn = drawn
	beds.marks = [[AT, 0, 0.0]]
	_keeps("a mark over a bed", func() -> float:
		beds._draw()
		return _mark_up(drawn.list[0]))
	_check(drawn.list[0][0] == AT, "it stands on the bed (%s)" % [drawn.list[0][0]])


## Over a thing its height in the world goes with the tilt, as it is drawn, and the room between it and what hangs over it
## does not.
func _test_things() -> void:
	var game := _Game.new()
	var scale := game.view.view_scale
	var way := _Way.new()
	var sacks = SackMarks.new(game, way)
	var top := AT + Vector3(0.0, SackMarks.SACK, 0.0)
	_keeps("the mark of a sack", func() -> float: return (game.view.screen_of(top).y - SackMarks.TIP - sacks._spot(0).y) / scale)
	way.words = "far below"
	var body: Vector3 = sacks._body() + Vector3(0.0, SackMarks.SACK, 0.0)
	_keeps("the mark of one far below", func() -> float: return (game.view.screen_of(body).y - SackMarks.TIP - sacks._spot(0).y) / scale)
	sacks.free()
	var signs = SignLabels.new(game)
	var panel := PanelContainer.new()
	panel.add_child(Label.new())
	PixelView.set_view(0.0, 0.0)
	var room := func() -> float:
		signs._place(panel, AT, Transform2D.IDENTITY)
		return (game.view.screen_of(AT).y - panel.position.y - panel.size.y) / scale
	var rest: float = room.call()
	var found := TILTS.map(func(tilt: int) -> float:
		PixelView.set_view(0.0, tilt * PixelView.TILT_STEP)
		return room.call())
	_check(rest > 1.0 and found.all(func(px: float) -> bool: return absf(px - rest) <= 1.0 / scale + 0.01),
		"the words of a sign stand as far over its top at every tilt (%.2f px, %s)" % [rest, found])
	panel.free()
	signs.free()


## The same of a speck at the middle of emitter `p`, which the shader draws `over_feet` of its height as it does the rows of a
## figure's picture and the rest as a height.
static func _speck_up(p: CPUParticles3D) -> float:
	var over: Variant = ((p.mesh as QuadMesh).material as ShaderMaterial).get_shader_parameter("over_feet")
	var high: float = over if over != null else 0.0
	return _up(PixelView.shear(p.position + Vector3(0.0, PixelView.height_drawn(high) - high, 0.0)))


## The breath of a figure and of a beast, and the midges over the head: each stands at its own height in the world, so the cut
## of the levels takes it with the one it is over.
func _test_air() -> void:
	var game := _Game.new()
	var effects = Effects.new()
	var f = PlayerScript.new()
	f.position = AT
	game.player = f
	var air = AirEffects.new(game, effects)
	for i in AirEffects.PUFFS:
		air._puffs.append(effects._emitter(8, 1.0, Vector2.ONE, 1.0))
		# Out of the tree none has a place in the world to ask for.
		air._puffs[i].local_coords = true
	var breath := func(mouths: Array) -> float:
		var m: Array = mouths[0]
		air._puff_next = 0
		air._puff(m[2], m[3], m[6], 1.0, 1.0)
		return _speck_up(air._puffs[0])
	_keeps("the breath of a figure", func() -> float:
		var mouths := []
		air._figure_mouths(mouths, PixelView.screen_plane(AT))
		return breath.call(mouths))
	_check(is_equal_approx(air._puffs[0].position.y, AT.y + 0.74), "it stands at the mouth (%s)" % air._puffs[0].position)
	var beasts := Creatures.new()
	beasts._build_looks()
	beasts.wildlife = RemoteWildlife.new()
	var deer := RemoteWildlife.Animal.new()
	deer.id = 1
	deer.kind = "animals:deer"
	deer.pos = AT
	beasts.wildlife.animals.append(deer)
	beasts._on_born(deer)
	game.creatures = beasts
	_keeps("the breath of a beast", func() -> float:
		beasts._process(0.05)
		var mouths := []
		air._beast_mouths(mouths, PixelView.screen_plane(AT))
		return breath.call(mouths), 1.02)
	beasts.free()
	air.free()
	var nature = NatureEffects.new(game, effects)
	nature._ready()
	# The middle of the cloud wanders a little by the clock.
	_keeps("the midges over a head", func() -> float:
		nature.update(0.0, _Sky.new(), Clock.new(), true)
		return _speck_up(nature.head_midges), 2.0)
	nature.free()
	effects.free()
	f.free()
