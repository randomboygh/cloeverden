extends Control
## A collectible card put together, on the whole screen (CardViewer; docs/systems/cards.md «Putting together»). Its four
## parts, or the three equal cards that make it, come in one by one and hang there a moment; the cards go round one
## another ever faster, melt into one light, and it bursts; the new card comes out of it turning over (CardStage.come_out).
## Every step has its sound and its buzz. The richer the grade the longer it takes and the more there is of all (SHOWS).
## The light behind the card and what flies before it are drawn in the interface's own pixels (Layer). A tap hurries it on.
## A thing of a collection just got (a card with `of`) comes itself in place of the parts: it grows out of the middle of
## the screen, turns about ever faster and bursts into its card.

const CardFace := preload("res://src/client/ui/book/card_face.gd")
const CardNames := preload("res://src/client/ui/book/card_names.gd")
const CardSheet := preload("res://src/client/ui/book/card_sheet.gd")
const CardStage := preload("res://src/client/ui/book/card_stage.gd")
const Shade := preload("res://src/client/ui/kit/shade.gd")
const Vibration := preload("res://src/client/common/vibration.gd")

## The new card is there and at rest.
signal rested

## How each grade comes: `gather` the seconds till the burst, `round` how many times its cards go round one another,
## `out` the seconds the new card comes out in and `overs` how many times it turns over; `rays` of light behind it and
## `stay` how much of them is left afterwards; `rings` that spread, `sparks`, `stars`, `shards` that fly, `leaves` that
## fall over the screen; `flash` how bright it is, `shake` how far all of it is shaken (pixels of the interface).
const SHOWS := [
	{"gather": 0.62, "round": 0.0, "out": 0.8, "overs": 0, "rays": 0, "stay": 0.0, "rings": 1, "sparks": 16, "stars": 0,
		"shards": 0, "scraps": 34, "leaves": 0, "flash": 0.55, "shake": 1.5},
	{"gather": 1.0, "round": 1.34, "out": 1.1, "overs": 2, "rays": 10, "stay": 0.0, "rings": 1, "sparks": 60, "stars": 6,
		"shards": 0, "scraps": 0, "leaves": 0, "flash": 0.7, "shake": 3.0},
	{"gather": 1.15, "round": 1.67, "out": 1.25, "overs": 3, "rays": 14, "stay": 0.0, "rings": 2, "sparks": 54, "stars": 30,
		"shards": 0, "scraps": 0, "leaves": 0, "flash": 0.8, "shake": 4.0},
	{"gather": 1.35, "round": 2.34, "out": 1.45, "overs": 4, "rays": 18, "stay": 0.4, "rings": 2, "sparks": 80, "stars": 20,
		"shards": 0, "scraps": 0, "leaves": 70, "flash": 0.9, "shake": 5.0},
	{"gather": 1.75, "round": 3.34, "out": 1.7, "overs": 6, "rays": 24, "stay": 0.5, "rings": 3, "sparks": 90, "stars": 44,
		"shards": 40, "scraps": 0, "leaves": 40, "flash": 1.0, "shake": 7.0},
]
## The light of each grade: the brightest, its own, its shade; a gem's is of every colour.
const LIGHTS := [
	[Color("fff1c9"), Color("ffdf9a"), Color("b8955a")],
	[Color("ffe2c4"), Color("f0934f"), Color("57a48d")],
	[Color("ffffff"), Color("a9dcff"), Color("b9a8ff")],
	[Color("fff6cf"), Color("ffcb3d"), Color("e07f1a")],
	[Color("ffffff"), Color("cdb8ff"), Color("7fe6ff")],
]
## Seconds: before the first comes, from one to the next, one's way in, the moment they hang there.
const BEFORE := 0.12
const NEXT := 0.2
const COME := 0.46
const HANG := 0.14
## Seconds the light goes out in once the card is at rest.
const AFTER := 2.4
## What the card sheds as it flies off (CardViewer), of each kind about so many a second, and what flies as it lands: a row
## a grade.
const SHEDS := [{SCRAP: 14}, {SPARK: 60}, {SPARK: 40, STAR: 36}, {SPARK: 80, STAR: 24}, {SPARK: 70, STAR: 44, SHARD: 20}]
const LANDS := [{SCRAP: 14}, {SPARK: 28}, {SPARK: 20, STAR: 12}, {SPARK: 36, STAR: 12}, {SPARK: 34, STAR: 18, SHARD: 14}]
## The part of its pace that what it sheds has from it.
const CARRIED := 0.4
## A wave of light spreads from the edges of a card that has landed: in how many seconds, how far, and how bright it is
## at its edge and behind it, a step of WAVE_STEP each.
const WAVE := 0.46
const SPREAD := 40.0
const WAVE_STEP := 2.0
const WAVE_LIGHT := [0.95, 0.6, 0.36, 0.2, 0.1, 0.05]
## The seconds left to what still flies as the card leaves.
const LAST := 0.45
## How long the sound of the gathering is (tools/make_sounds.gd): it ends as they burst.
const GATHER := 1.75
## How dark it is behind while they gather, and in the end.
const DARK_TONE := Color(0.025, 0.018, 0.035)
const DARK := 0.88
const DARK_LEFT := 0.55
## The parts of a sketch as the shader tears it, in the order they come: which way each lies from the middle.
const PARTS := [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1)]
## Where the three cards stand on their ring: behind on the left, behind on the right, before.
const PLACES := [-1.0 / 3.0, 1.0 / 3.0, 0.0]
## How deep the ring is of how wide, how far the eye is from it (pixels of the interface).
const DEEP := 0.55
const EYE := 460.0

## What flies: one of these, [kind, where, how fast, seconds left, seconds in all, colour, a turn of its own] each.
enum {SPARK, STAR, SHARD, SCRAP, LEAF, MOTE}
## How soon each of the first four slows down, and how fast it falls.
const SLOWS: Array[float] = [1.6, 3.4, 1.5, 2.6]
const FALLS: Array[float] = [260.0, 4.0, 230.0, 120.0]


## A picture of the interface's own pixels, one to one, drawn anew every frame by `what`: whatever its angle, an edge
## goes in steps, as the rest of the game's do.
class Layer extends TextureRect:
	var canvas := Control.new()
	var _view := SubViewport.new()

	func _init(what: Callable) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		material = CardSheet.over()
		_view.disable_3d = true
		_view.transparent_bg = true
		add_child(_view)
		canvas.draw.connect(what)
		_view.add_child(canvas)
		show_it(true)

	## Shown or not, and drawn in just the same frames, before the screen is: left to itself the picture is drawn only
	## when the frame before has shown it, so its first frame is what the memory held, on a phone rubbish all over.
	func show_it(on: bool) -> void:
		visible = on
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

	## Covers a control of `s` pixels.
	func cover(s: Vector2) -> void:
		_view.size = Vector2i(s.ceil()).max(Vector2i.ONE)
		canvas.size = _view.size
		texture = _view.get_texture()
		size = _view.size

	func paint() -> void:
		canvas.queue_redraw()


var stage: CardStage
var _game
var _card: Dictionary
var _grade := 0
## It is a thing of a collection.
var _alone := false
var _show: Dictionary
var _names := CardNames.new()
var _faces: Array[CardFace] = []
var _dark := ColorRect.new()
var _behind: Layer
var _before: Layer
var _flash := ColorRect.new()
var _held := Control.new()
## Seconds since it began, and when: the last one is there, it bursts, the new card is at rest.
var _t := 0.0
var _go := 0.0
var _burst_at := 0.0
var _rest_at := 0.0
var _bits: Array = []
var _due := 0.0
## How many have gone by before the eye, and when the next beat of the flutter is felt.
var _passed := 0
var _beat_at := 0.0
## Till when the buzz asked for last goes on.
var _buzzing := 0.0
var _rest := false
var _glow := 0.0
## How much is left of the light and the dark, 1..0 as the card leaves; when it landed, and where.
var _left := 1.0
var _landed_at := -INF
var _landed_on := Rect2()
## Where the card was when it last shed something.
var _shed_at := Rect2()


## `s` the stage the new card stands on, a child of this from now on.
func _init(game, s: CardStage, card: Dictionary, grade: int) -> void:
	_game = game
	stage = s
	_card = card
	_grade = clampi(grade, 0, SHOWS.size() - 1)
	_show = SHOWS[_grade]
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_names)
	_names.write([card.get("title", "")])
	_dark.color = Color(DARK_TONE, 0.0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	_behind = Layer.new(_draw_behind)
	# Light on light is brighter still.
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_behind.canvas.material = add
	add_child(_behind)
	_held.set_anchors_preset(Control.PRESET_FULL_RECT)
	_held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_held)
	_alone = card.get("of", "") != ""
	var parts := _grade == 0 and not _alone
	for i in 1 if _alone else PARTS.size() if parts else PLACES.size():
		var f := CardFace.new()
		f.moving = true
		f.visible = false
		_held.add_child(f)
		_faces.append(f)
		if _alone:
			f.show_thing(card, _names)
			continue
		f.show_card(card, maxi(_grade - 1, 0), _names, 0, i + 1 if parts else 4, i if parts else 0)
		if parts:
			# A quarter of the canvas and what its torn edge may take of the next one.
			var half := CardFace.CANVAS * 0.5
			var way: Vector2 = PARTS[i]
			f.own = Rect2(Vector2(-half.x if way.x < 0.0 else -10.0, -half.y if way.y < 0.0 else -16.0),
				Vector2(half.x + 10.0, half.y + 6.0 if way.y < 0.0 else half.y + 16.0))
	stage.visible = false
	add_child(stage)
	_before = Layer.new(_draw_before)
	add_child(_before)
	_flash.color = Color(LIGHTS[_grade][0], 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.visible = false
	add_child(_flash)
	_go = BEFORE + NEXT * (_faces.size() - 1) + COME + HANG
	_burst_at = _go + _show.gather
	_rest_at = _burst_at + _show.out
	stage.turned.connect(func() -> void: _feel("card_turn", 0.7))
	stage.rested.connect(_on_rested)


func _ready() -> void:
	resized.connect(_cover)
	_cover()


func _cover() -> void:
	_behind.cover(size)
	_before.cover(size)
	var whole := Shade.window_rect(self).grow(20.0)
	for r: ColorRect in [_dark, _flash]:
		r.position = whole.position
		r.size = whole.size


## Is it still going on?
func going() -> bool:
	return not _rest


## A tap: on to the burst, then to the card at rest. Either comes with the very next frame, however short (the engine
## counts one as a microsecond at least).
func hurry() -> void:
	if _t < _burst_at:
		_t = _burst_at - 1e-7
	else:
		stage.arrive()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var was := _t
	_t += dt
	if _t < _burst_at:
		for i in _faces.size():
			var there := BEFORE + NEXT * i + COME * 0.62
			if was < there and _t >= there:
				_landed(i)
			_faces[i].visible = _t > BEFORE + NEXT * i
			if _alone:
				_lay_thing()
			elif _grade == 0:
				_lay_part(i)
			else:
				_lay_card(i)
		if _grade > 0 and not _alone:
			_sort()
		if was < _go and _t >= _go:
			_say("card_gather", 0, 0.45 if _grade == 0 else 0.8, 1.0, maxf(GATHER - _show.gather, 0.0))
		if _t > _go:
			_pull(dt)
			_flutter()
	elif was < _burst_at:
		_burst()
	_fly(dt)
	var since := _t - _burst_at
	if since >= 0.0:
		# White at first, then its own colour as it goes out: quickly, the round light behind the card outlives it.
		var bright: float = _show.flash * exp(-maxf(since - 0.045, 0.0) * 11.0)
		_flash.color = Color(_hue(0, 0).lerp(LIGHTS[_grade][1], clampf(since * 5.0, 0.0, 1.0)), bright if bright > 0.01 else 0.0)
	# Even clear, a cover of the whole screen is drawn at every pixel of it.
	_flash.visible = _flash.color.a > 0.0
	_dark.color.a = _left * (DARK * clampf(_t / 0.35, 0.0, 1.0) if not _rest \
		else lerpf(DARK, DARK_LEFT, clampf((_t - _rest_at) / AFTER, 0.0, 1.0)))
	_behind.modulate = Color.WHITE * _left
	# At rest the rings are over, and the light goes out altogether where the grade keeps none of it (`stay`).
	_behind.show_it(_left > 0.0 and (not _rest or _glow > 0.0))
	var shaken: float = _show.shake * exp(-since * 6.5) if since >= 0.0 else 0.6 * _show.shake * pow(_gathered(), 3.0)
	if _game is Node and _game.get("settings") != null and not _game.settings.value("shake"):
		shaken = 0.0
	position = (Vector2(sin(_t * 71.0), sin(_t * 59.0 + 1.0)) * shaken).round()
	_glow = move_toward(_glow, _glow_now(), dt * 6.0)
	_behind.paint()
	_before.show_it(flying())
	if _before.visible:
		_before.paint()


## How bright the light of the shelf behind the card is to be, 0..1.
func light() -> float:
	return lerpf(0.4, 1.0, _gathered()) if _t < _burst_at else 1.0


## How far they have gathered, 0..1.
func _gathered() -> float:
	return clampf((_t - _go) / _show.gather, 0.0, 1.0)


func _middle() -> Vector2:
	return stage.position + stage.size * 0.5


## How far one's way in is done, past its end and back.
func _in(i: int) -> float:
	var x := clampf((_t - BEFORE - NEXT * i) / COME, 0.0, 1.0) - 1.0
	return 1.0 + 2.2 * x * x * x + 1.2 * x * x


# --- What gathers -------------------------------------------------------------


## Part `i` of a sketch: from its corner of the screen, turning as paper does, to beside its place; then all four together.
func _lay_part(i: int) -> void:
	var f := _faces[i]
	f.size = stage.size
	f.position = stage.position
	var way: Vector2 = PARTS[i]
	var x := _in(i)
	var u := _gathered()
	var middle := way * Vector2(50.0, 71.0)
	var beside := 13.0 + 1.6 * sin(_t * 2.6 + i * 1.7) + 12.0 * sin(minf(u / 0.62, 1.0) * PI * 0.5)
	beside *= 1.0 - pow(clampf((u - 0.62) / 0.38, 0.0, 1.0), 2.0)
	var off := way * Vector2(size.x * 0.62, size.y * 0.42) / f.zoom() * (1.0 - x) + way * beside
	var loose := 1.0 - u * u
	f.turn = Vector3(way.y * 0.9 * (1.0 - x) + 0.13 * sin(_t * 2.1 + i) * loose, -way.x * 1.0 * (1.0 - x) + 0.16 * sin(_t * 1.7 + i * 2.0) * loose,
		way.x * way.y * 1.5 * (1.0 - x) + 0.05 * sin(_t * 1.3 + i * 1.1) * loose)
	var at := f._basis() * Vector3(middle.x, middle.y, 0.0)
	f.lift = Vector3(middle.x + off.x - at.x, middle.y + off.y - at.y, 60.0 * (1.0 - x) - at.z)
	f.lit = Color(LIGHTS[0][0], 0.85 * smoothstep(0.78, 1.0, u))


## Card `i` of three: from below to its place on the ring, then round with it, turning, the ring ever faster and closer.
func _lay_card(i: int) -> void:
	var f := _faces[i]
	var x := _in(i)
	var u := _gathered()
	var gone := _gone()
	var a: float = PLACES[i] * TAU + gone
	var wide := _ring() * (1.0 + 0.08 * sin(minf(u * 1.6, 1.0) * PI)) * (1.0 - pow(u, 4.0))
	var z := cos(a) * wide * DEEP
	var near := EYE / (EYE - z)
	var side: float = signf(PLACES[i])
	var from := Vector2(side * size.x * 0.75, size.y * 0.7)
	var at := from.lerp(Vector2(sin(a) * wide, z * 0.3 + 5.0 * sin(_t * 1.8 + i * 2.1) * (1.0 - u)) * near, x)
	f.size = CardFace.BODY * _small() * near * lerpf(1.0, 0.45, pow(u, 5.0))
	f.position = _middle() + at - f.size * 0.5
	var fan := -0.5 * sin(PLACES[i] * TAU)
	f.turn = Vector3(0.10 * sin(_t * 1.9 + i) - 0.5 * (1.0 - x), CardStage.two_faced(fan + gone + 0.12 * sin(_t * 1.5 + i * 1.3)),
		sin(a) * 0.10 * (1.0 - u) + side * 1.4 * (1.0 - x))
	f.moment = _t
	# Farther from the eye it is darker; then all of them turn into light.
	var light := smoothstep(0.5, 0.95, u)
	var dark := clampf(0.30 - 0.42 * cos(a), 0.0, 0.5) * (1.0 - light)
	f.lit = Color(0.02, 0.01, 0.03, dark) if light <= 0.0 else Color(_hue(i, 0), maxf(light, dark))


## The thing itself: from where the player stands it grows into the middle, turns about its own height, ever faster, and is light.
func _lay_thing() -> void:
	var f := _faces[0]
	var x := _in(0)
	var u := _gathered()
	f.size = stage.size * maxf(lerpf(0.12, 0.94, x), 0.05) * (1.0 + 0.06 * sin(minf(u * 1.6, 1.0) * PI) - 0.3 * pow(u, 5.0))
	f.position = _middle() + Vector2(0.0, size.y * 0.09 * (1.0 - x)) - f.size * 0.5
	f.turn = Vector3(0.10 * sin(_t * 2.3) + 0.35 * (1.0 - x), 0.24 * sin(_t * 1.9) + _gone() - 1.1 * (1.0 - x),
		0.05 * sin(_t * 1.6) - 0.5 * (1.0 - x))
	f.moment = _t
	f.lit = Color(_hue(0, 0), smoothstep(0.55, 0.97, u))


## How far round they have gone (rad): ever faster.
func _gone() -> float:
	return _show.round * TAU * pow(_gathered(), 2.1)


## How large a card of three is, how wide their ring.
func _small() -> float:
	return minf(size.x * 0.33 / 192.0, size.y * 0.40 / 272.0)


func _ring() -> float:
	return minf(_small() * 192.0 * 1.16, size.x * 0.345)


## The nearer card over the farther one.
func _sort() -> void:
	var gone := _gone()
	var order := range(_faces.size())
	order.sort_custom(func(a: int, b: int) -> bool: return cos(PLACES[a] * TAU + gone) < cos(PLACES[b] * TAU + gone))
	for i in order.size():
		if _faces[order[i]].get_index() != i:
			_held.move_child(_faces[order[i]], i)


## One is in: it is heard, felt, and a little dust flies.
func _landed(i: int) -> void:
	_say("card_lands", _grade, 0.95, 1.0 + 0.06 * i)
	# Each one stronger than the last, and the dearer it is the heavier.
	_feel("card_lands", 0.6 + 0.2 * i + 0.1 * _grade)
	var at := _middle()
	if _alone:
		pass
	elif _grade == 0:
		at += PARTS[i] * Vector2(50.0, 71.0) * _faces[i].zoom()
	else:
		at += Vector2(sin(PLACES[i] * TAU) * _ring(), 0.0)
	for k in 7:
		var way := Vector2.from_angle(randf() * TAU)
		_bits.append([SCRAP if _grade == 0 else SPARK, at + way * 30.0, way * randf_range(30.0, 90.0), 0.0, randf_range(0.3, 0.6),
			LIGHTS[maxi(_grade - 1, 0)][randi() % 3], randf() * TAU])


## Motes of light are pulled into the middle, ever more of them.
func _pull(dt: float) -> void:
	var u := _gathered()
	_due += dt * lerpf(12.0, 90.0, u) * (0.35 if _grade == 0 else 0.6 + 0.2 * _grade)
	while _due >= 1.0:
		_due -= 1.0
		var life := randf_range(0.34, 0.6)
		if _t + life < _burst_at + 0.05:
			var a := randf() * TAU
			_bits.append([MOTE, Vector2.from_angle(a) * randf_range(0.42, 0.75) * size.length() * 0.5, Vector2.ZERO, 0.0, life, _hue(randi(), randi() % 2), a])


# --- The burst ------------------------------------------------------------------


func _burst() -> void:
	for f in _faces:
		f.queue_free()
	_faces.clear()
	_glow = 1.7
	stage.visible = true
	stage.show_card(_card, _grade)
	stage.come_out(_show.out, _show.overs, _hue(0, 0))
	_say("card_made", _grade, 1.0)
	_feel("card_made_%d" % (_grade + 1))
	_bits = _bits.filter(func(b: Array) -> bool: return b[0] != MOTE)
	var reach := CardFace.BODY * (stage.size.x / CardFace.BODY.x) * 0.36
	for kind: Array in [[SPARK, _show.sparks, 90.0, 430.0, 0.5, 1.2], [STAR, _show.stars, 40.0, 260.0, 0.9, 2.3],
			[SHARD, _show.shards, 120.0, 420.0, 0.8, 1.6], [SCRAP, _show.scraps, 60.0, 280.0, 0.8, 1.7]]:
		for i in kind[1]:
			var way := Vector2.from_angle(randf() * TAU)
			_bits.append([kind[0], _middle() + way * reach * randf(), way * randf_range(kind[2], kind[3]) - Vector2(0.0, 40.0), 0.0,
				randf_range(kind[4], kind[5]), _hue(i, 0 if randf() < 0.35 else 1 if randf() < 0.7 else 2), randf() * TAU])
	for i in _show.leaves:
		_bits.append([LEAF, Vector2(randf() * size.x, -randf() * size.y * 0.9 - 6.0), Vector2(randf_range(-8.0, 8.0), randf_range(95.0, 170.0)),
			-randf() * 0.5, randf_range(3.2, 4.6), _hue(i, 1 if randf() < 0.7 else 0), randf() * TAU])


func _on_rested() -> void:
	_rest = true
	_rest_at = _t
	_feel("card_rest", 0.7 + 0.12 * _grade)
	if _grade >= 3:
		Vibration.play(_game, "card_glitter", 0.18, 0.7 + 0.3 * (_grade - 3))
	rested.emit()


# --- The card leaves ------------------------------------------------------------------


## The card begins to leave: what still flies about it is soon over.
func leave() -> void:
	for b: Array in _bits:
		b[4] = minf(b[4], maxf(b[3], 0.0) + LAST)
	_due = 0.0


## The card, `dt` seconds further on its way, is at `at`: it sheds what it is made of, the more the faster it goes, and
## `left` (1..0) of the light is left.
func shed(at: Rect2, dt: float, left: float) -> void:
	var from := _shed_at if _shed_at.has_area() else at
	_shed_at = at
	_left = left
	var was := _due
	_due += dt * lerpf(0.3, 1.7, 1.0 - left)
	for kind: int in SHEDS[_grade]:
		var many: int = SHEDS[_grade][kind]
		for i in floori(_due * many) - floori(was * many):
			var on := _on_edge()
			var here := at.get_center() + on * at.size
			_throw(kind, here, (here - from.get_center() - on * from.size) / dt * CARRIED + on.normalized() * randf_range(5.0, 40.0), 0.6)


## It is at the end of its way, `at`: sparks fly off, and where it lies there (`home`) a wave of light spreads from its
## edges.
func land(at: Rect2, home: bool) -> void:
	_left = 0.0
	for kind: int in LANDS[_grade]:
		for i in LANDS[_grade][kind]:
			var on := _on_edge() * randf_range(0.6, 1.05)
			_throw(kind, at.get_center() + on * at.size, on.normalized() * randf_range(45.0, 230.0), 0.6)
	if home:
		_landed_at = _t
		_landed_on = at


## Does anything of it still fly or spread?
func flying() -> bool:
	return not _bits.is_empty() or _t - _landed_at < WAVE


## A place on the card's edge, from its middle, as a share of its canvas (CardFace.BODY).
func _on_edge() -> Vector2:
	var half := CardFace.CARD / CardFace.BODY * 0.5
	var way := Vector2.from_angle(randf() * TAU)
	return way * minf(half.x / maxf(absf(way.x), 0.01), half.y / maxf(absf(way.y), 0.01))


## One of `kind` flies from `from` at `pace`, for about `life` seconds.
func _throw(kind: int, from: Vector2, pace: Vector2, life: float) -> void:
	_bits.append([kind, from, pace, 0.0, life * randf_range(0.5, 1.1), _hue(randi() % 50, randi() % 3), randf() * TAU])


## The wave of light round the landed card, rounder the farther it is, and a second one after it.
func _draw_landed() -> void:
	var half := _landed_on.size * 0.5 * CardFace.CARD / CardFace.BODY
	for i in 2:
		var x := (_t - _landed_at) / WAVE - i * 0.24
		if x <= 0.0 or x >= 1.0:
			continue
		var far := SPREAD * (1.0 - pow(1.0 - x, 2.0))
		for k in WAVE_LIGHT.size():
			var line := PackedVector2Array()
			for a in 41:
				var way := Vector2.from_angle(TAU * (a + 0.5) / 40.0)
				line.append(_landed_on.get_center() + half * way.sign() + way * (far - k * WAVE_STEP))
			_before.canvas.draw_polyline(line, Color(_hue(i * 2 + 1, i), pow(1.0 - x, 1.5) * WAVE_LIGHT[k]), WAVE_STEP)


# --- The colours ------------------------------------------------------------------------


## The colour of the `i`-th of something: tone `tone` of its grade's light, of a gem's one of all the colours.
func _hue(i: int, tone: int) -> Color:
	if _grade == SHOWS.size() - 1 and tone > 0:
		return Color.from_hsv(fmod(i * 0.381966, 1.0), 0.55 if tone == 1 else 0.7, 1.0)
	return LIGHTS[_grade][tone]


# --- What flies -------------------------------------------------------------------


func _fly(dt: float) -> void:
	if _bits.is_empty():
		return
	var slowed := PackedFloat32Array()
	for s in SLOWS:
		slowed.append(exp(-s * dt))
	for b: Array in _bits:
		b[3] += dt
		if b[0] == MOTE:
			continue
		if b[0] == LEAF:
			b[6] += dt * 5.0
			if b[3] > 0.0:
				b[1] += (b[2] + Vector2(26.0 * sin(b[6] * 0.7), 0.0)) * dt
			continue
		b[1] += b[2] * dt
		b[2] = b[2] * slowed[b[0]] + Vector2(0.0, dt * FALLS[b[0]])
		b[6] += dt * (7.0 if b[0] == SHARD else 4.0)
	_bits = _bits.filter(func(b: Array) -> bool: return b[3] < b[4])


func _draw_before() -> void:
	var on := _before.canvas
	var m := _middle()
	if _t - _landed_at < WAVE:
		_draw_landed()
	for b: Array in _bits:
		if b[3] < 0.0:
			continue
		var left: float = 1.0 - b[3] / b[4]
		var c: Color = b[5]
		var at: Vector2 = b[1]
		match b[0]:
			SPARK:
				# Smaller and smaller, with two paler ones after it.
				var s := 4.0 if left > 0.7 else 3.0 if left > 0.42 else 2.0 if left > 0.18 else 1.0
				on.draw_rect(Rect2((at - b[2] * 0.045).round(), Vector2.ONE * maxf(s - 2.0, 1.0)), Color(c, 0.3))
				on.draw_rect(Rect2((at - b[2] * 0.022).round(), Vector2.ONE * maxf(s - 1.0, 1.0)), Color(c, 0.6))
				on.draw_rect(Rect2(at.round(), Vector2.ONE * s), c)
			STAR:
				# Four arms that grow and go in again.
				var arm := roundf(6.0 * sin(PI * left) * (0.55 + 0.45 * sin(b[6] * 2.0)))
				at = at.round()
				on.draw_rect(Rect2(at - Vector2(arm, 0.0), Vector2(arm * 2.0 + 1.0, 1.0)), c)
				on.draw_rect(Rect2(at - Vector2(0.0, arm), Vector2(1.0, arm * 2.0 + 1.0)), c)
				if arm > 1.0:
					on.draw_rect(Rect2(at - Vector2.ONE, Vector2.ONE * 3.0), Color.WHITE)
			SHARD:
				var long := Vector2.from_angle(b[6]) * (3.0 + 7.0 * minf(left * 2.0, 1.0))
				var across := long.orthogonal() * 0.34
				on.draw_colored_polygon(PackedVector2Array([at + long, at + across, at - long * 0.7]), c)
				on.draw_colored_polygon(PackedVector2Array([at + long, at - long * 0.7, at - across]), c.darkened(0.35))
			SCRAP, LEAF:
				# A bit of paper or of gold leaf, turning over as it goes.
				var over := cos(b[6] * 1.7)
				var wide := Vector2.from_angle(b[6] * 0.6) * (4.6 if b[0] == SCRAP else 3.8)
				var tall := wide.orthogonal() * over * 0.8
				var tone := c.darkened(0.3) if over < 0.0 else c
				tone.a = minf(left * 4.0, 1.0)
				if absf(over) > 0.12:
					on.draw_colored_polygon(PackedVector2Array([at - wide - tall, at + wide - tall, at + wide + tall, at - wide + tall]), tone)
				else:
					on.draw_line(at - wide, at + wide, tone, 1.0)
			MOTE:
				# From where it was to the middle, faster and faster, a streak behind it.
				var gone := 1.0 - left
				var way: Vector2 = at.normalized()
				var from: float = at.length() * (1.0 - gone * gone)
				on.draw_line(m + way * from, m + way * (from + 5.0 + 34.0 * gone), Color(c, minf(gone * 3.0, 1.0)), 1.0 if left > 0.4 else 2.0)


# --- The light behind ----------------------------------------------------------------


## How bright the light behind is to be: with the gathering, at its most as the card comes, then what stays of it.
func _glow_now() -> float:
	if _t < _burst_at:
		return 0.12 + 0.75 * pow(_gathered(), 2.0)
	if not _rest:
		return 1.0
	return lerpf(1.0, _show.stay, clampf((_t - _rest_at) / AFTER, 0.0, 1.0))


func _draw_behind() -> void:
	var m := _middle()
	var far := size.length() * 0.62
	var since := _t - _burst_at
	if since < 0.0:
		# Faint rays of what the cards are made of, from the first one on.
		var come := smoothstep(0.0, 0.7, _t)
		_rays(9, far * 0.9 * come, _t * 0.12, 0.13, 0.16 * come, 2)
		if _t > _go:
			# The light they gather into: a core and its needles.
			var u := _gathered()
			var r := 12.0 + 70.0 * pow(u, 3.0) + 3.0 * sin(_t * 40.0) * u
			_rays(7, r * 3.2, _t * 1.4, 0.10, 0.35 + 0.5 * u, 1)
			_rays(5, r * 2.2, -_t * 2.0, 0.12, 0.35 + 0.5 * u, 0)
			_core(r, 0.6)
		return
	var open := minf(1.0, since * 3.2)
	var n: int = _show.rays
	if n > 0 and _glow > 0.0:
		_rays(n, far * open, _t * 0.22, 0.42 * PI / n, 0.9 * _glow, 1)
		if _grade >= 2:
			_rays(n - 3, far * open * 0.9, 0.2 - _t * 0.15, 0.2 * PI / n, 0.7 * _glow, 2)
	if since < 0.6:
		_core(70.0 + 260.0 * open, pow(1.0 - since / 0.6, 2.2))
	for i in _show.rings:
		var x: float = (since - i * 0.13) / 0.8
		if x > 0.0 and x < 1.0:
			var r := far * 1.05 * (1.0 - pow(1.0 - x, 2.6))
			var c := _hue(i * 3 + 1, 0 if i == 0 else 1)
			var thick := 2.0 + 20.0 * pow(1.0 - x, 2.0)
			_behind.canvas.draw_arc(m, maxf(r - thick * 0.9, 1.0), 0.0, TAU, 72, Color(c, 0.35 * (1.0 - x)), thick * 1.6)
			_behind.canvas.draw_arc(m, r, 0.0, TAU, 72, Color(c, 1.0 - x * x), thick * 0.5)


## `n` rays from the middle, `far` long, the first at angle `at`, each `wide` (rad) to a side, unlike one another.
func _rays(n: int, far: float, at: float, wide: float, bright: float, tone: int) -> void:
	var m := _middle()
	for i in n:
		var a := TAU * (i + 0.3 * sin(i * 2.4)) / n + at
		var w := wide * (1.0 + 0.6 * sin(i * 1.9 + _t * 1.1))
		var long := far * (0.8 + 0.2 * sin(i * 5.3 + _t * 0.7))
		var c := _hue(i, tone)
		# (A triangle as it is: as a polygon the engine cuts it up first, and tells of an error when it is hardly a pixel long.)
		_behind.canvas.draw_primitive(PackedVector2Array([m, m + Vector2.from_angle(a - w) * long, m + Vector2.from_angle(a + w) * long]),
			PackedColorArray([Color(c, minf(bright, 1.0)), Color(c, 0.0), Color(c, 0.0)]), PackedVector2Array())


## A round light in the middle, `r` large, in steps.
func _core(r: float, bright: float) -> void:
	for i in 6:
		_behind.canvas.draw_circle(_middle(), r * (1.0 - i * 0.155), Color(_hue(i, 1 if i < 3 else 0), bright * (0.16 + 0.09 * i)))


# --- What is heard and felt ------------------------------------------------------------


## The gathering as it is felt: a flutter ever quicker and stronger, in it a harder beat as each goes by before the eye,
## and a breath of nothing before the burst.
func _flutter() -> void:
	var u := _gathered()
	var soft := 0.6 if _grade == 0 else 1.0
	var passed := floori(_gone() / (TAU / 3.0))
	if _t > _burst_at - 0.07:
		return
	if passed > _passed:
		_passed = passed
		_beat_at = _t + 0.06
		Vibration.buzz(_game, 18, 0.0, 0.45 + 0.5 * u)
	elif _t >= _beat_at:
		_beat_at = _t + lerpf(0.10, 0.045, u)
		Vibration.buzz(_game, roundi(lerpf(8.0, 16.0, u)), 0.0, lerpf(0.12, 0.6, u * u) * soft)


func _say(id: String, variant: int, volume := 1.0, pitch := 1.0, from := 0.0) -> void:
	if _game is Node and _game.get("sound") != null:
		_game.sound.play(id, Vector3.INF, volume, pitch, "UI", variant, from)


## Buzzes pattern `id`. A new buzz cuts the one before short, so a tick waits for its next time while a longer one goes on.
func _feel(id: String, strength := 1.0) -> void:
	if id == "card_turn" and _t < _buzzing:
		return
	var ms := 0
	for s: int in Vibration.PATTERNS[id][0]:
		ms += s
	_buzzing = _t + ms / 1000.0
	Vibration.play(_game, id, 0.0, strength)
