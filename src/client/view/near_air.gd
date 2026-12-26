extends Node2D
## What the wind carries right before the lens, out of focus while the eye rests on the ground (the user's pick,
## 2026-12-26, decision 323): now and then a leaf in autumn or in a strong wind and a petal while the trees round are in
## blossom, one in GAP seconds; flurries of big soft flakes in a blizzard (a quiet snow is Snowfall's); and clouds of sand with a few
## grains in a sand storm. Drawn over the 3D view inside its own viewport, so the colour grade, the screen effects and the
## picture's pixels take it as all else, by pictures blurred beforehand (_soft): no shader and no texture taps of its own.
## Whatever is close passes by faster than the ground as the camera moves (NEAR_PACE), and keeps off the middle of the picture,
## where the player is (CLEAR). Held by Effects (`near`), stepped by Sky; with the setting «Жизнь в воздухе» (`on`).

const PixelView := preload("res://src/client/view/pixel_view.gd")
const Snowflakes := preload("res://assets/snowflakes.png")

## The part's name in «Что рисуется» (parts).
const PART := "effects: things before the lens"
## Seconds between two leaves or petals.
const GAP := Vector2(10.0, 20.0)
## In a storm (Clock.storm_wind from STORM) things come in gusts: seconds between them, how many each brings and over how long.
const STORM := 1.5
const GUST_GAP := Vector2(3.5, 7.0)
const GUST_FLAKES := Vector2i(6, 11)
const GUST_LEAVES := Vector2i(2, 4)
const GUST_SAND := Vector2i(2, 4)
const GUST_LASTS := 1.1
## The least of the wind (Sky.wind_now) a leaf flies in, and a green one of summer.
const LEAF_WIND := 0.35
const GREEN_WIND := 1.6
## How much of the ground's own shift on the picture a thing takes on top of it as the camera moves.
const NEAR_PACE := 1.6
## The band across the middle, a share of the picture's shorter side each way, that leaves and flakes pass outside of.
const CLEAR := 0.16
## How far out toward the picture's edge they pass at most, a share of the way there.
const FAR := 0.7
## The most of them at once.
const MOST := 24
## The side of a blurred picture, pixels, and of the small one it is blurred through (the smaller, the softer).
const SIDE := 96
## Rows of a picture painted a frame (_paint).
const ROWS := 2
const KINDS := {"leaf": 13, "maple": 15, "petal": 8, "flake": 34, "flake2": 34, "sand": 9, "grain": 9}
## The pictures of the flakes in assets/snowflakes.png, which holds FLAKE_KINDS across: the kind and the blur.
const FLAKES := {"flake": Vector2i(1, 0), "flake2": Vector2i(3, 0)}
const FLAKE_KINDS := 6
## Leaves and petals come in depth: each kind is blurred so many times softer the nearer it is to the lens (its picture
## `kind` + the number of the blur, 0 the sharpest), the farthest being FAR_SIZE of the nearest's size and FAR_PACE of its pace.
const DEEP := {"leaf": [44, 24, 14], "maple": [44, 26, 16], "petal": [30, 16, 9]}
const FAR_SIZE := 0.3
const FAR_PACE := 0.55
## How many leaves or petals come together, at different depths, and over how many seconds.
const TOGETHER := Vector2i(2, 4)
const TOGETHER_LASTS := 2.5
## The petals', the snow's and the sand's colours.
const PETALS := [Color(1.0, 0.88, 0.92), Color(1.0, 0.95, 0.96)]
const SNOW := Color(0.88, 0.94, 1.0)
const SAND := [Color(0.60, 0.40, 0.22), Color(0.70, 0.49, 0.28), Color(1.0, 0.88, 0.66)]

var on := true
## The benchmark's: as many flakes at once as there may be, whatever the weather.
var held := false
var put_out := {}
var game
## The effects (Effects): the setting, the blossoming trees.
var fx
## Each thing before the lens: {kind, at, go (pixels a second), size, turn, spin, flip, flips, colour, alpha, sway}.
var things: Array[Dictionary] = []
## What a gust under way still brings: [seconds till it, kind].
var _coming: Array = []
var _next := 4.0
var _pictures := {}
## The kinds whose picture is still to be painted (all of them in the first seconds of play), the one under way and its next row.
var _wanted: Array[String] = []
var _canvas: Image = null
var _row := 0
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _mark := Vector3.INF
var _mark_px := Vector2.ZERO
var _light := 1.0


func _init(g, effects) -> void:
	game = g
	fx = effects
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_rng.randomize()
	_noise.frequency = 0.045
	_wanted.assign(KINDS.keys())


func parts() -> Array:
	return [[PART, func(hide_it: bool) -> void:
		if hide_it:
			put_out[PART] = true
		else:
			put_out.erase(PART)]]


## Steps by `delta` seconds: `sky` (Sky) gives the wind now and the light, `clock` the weather; `indoor` under a roof or in a cave.
func update(delta: float, sky, clock, indoor: bool) -> void:
	var view = game.view
	if view == null or game.player == null:
		return
	var shown: bool = on and fx.enabled and not put_out.has(PART) and not view.perspective
	if not shown:
		if not things.is_empty():
			things.clear()
			queue_redraw()
		return
	var shift := _shift(view)
	if held:
		while things.size() < MOST:
			_add("flake", sky, clock)
	elif not indoor:
		_bring(delta, sky, clock)
	else:
		_coming.clear()
	if not _wanted.is_empty():
		_paint()
	if things.is_empty():
		return
	_light = clampf(maxf(sky.sky_light, sky.flash), 0.12, 1.0)
	var size := Vector2(view.image_size)
	for i in range(things.size() - 1, -1, -1):
		var t := things[i]
		t.age += delta
		t.at += t.go * delta + shift
		t.at.y += cos(t.age * t.sway.y) * t.sway.x * delta
		t.turn += t.spin * delta
		t.flip += t.flips * delta
		# Under a roof what still flies goes quickly.
		t.alpha = move_toward(t.alpha, 0.0 if indoor else t.full, delta * 2.0)
		if (indoor and t.alpha <= 0.0) or not Rect2(Vector2.ZERO, size).grow(t.size * 1.6 + 8.0).has_point(t.at):
			if t.age > 0.5:
				things.remove_at(i)
	# (After the last one too, so that nothing of it stays.)
	queue_redraw()


## How far the ground went on the picture since the last frame, times NEAR_PACE; nothing after a jump of the camera.
func _shift(view) -> Vector2:
	var out := Vector2.ZERO
	if _mark.is_finite():
		out = (view.image_of(_mark) - _mark_px) * NEAR_PACE
		if out.length() > 40.0:
			out = Vector2.ZERO
	_mark = game.player.position
	_mark_px = view.image_of(_mark)
	return out


## Sends in what the weather brings now.
func _bring(delta: float, sky, clock) -> void:
	var wind: float = sky.wind_now.length()
	var storm: bool = clock.storm_wind >= STORM
	for i in range(_coming.size() - 1, -1, -1):
		_coming[i][0] -= delta
		if _coming[i][0] <= 0.0:
			_add(_coming[i][1], sky, clock)
			_coming.remove_at(i)
	_next -= delta
	if _next > 0.0:
		return
	var kind := _kind(wind, sky, clock)
	if kind == "":
		_next = 2.0
		return
	if not storm:
		_next = _rng.randf_range(GAP.x, GAP.y)
		_add(kind, sky, clock)
		if DEEP.has(kind):
			for i in _rng.randi_range(TOGETHER.x, TOGETHER.y) - 1:
				_coming.append([_rng.randf() * TOGETHER_LASTS, kind])
		return
	_next = _rng.randf_range(GUST_GAP.x, GUST_GAP.y)
	var many: Vector2i = {"flake": GUST_FLAKES, "sand": GUST_SAND}.get(kind, GUST_LEAVES)
	for i in _rng.randi_range(many.x, many.y):
		_coming.append([_rng.randf() * GUST_LASTS, kind])
		if kind == "sand":
			for k in 2:
				_coming.append([_rng.randf() * GUST_LASTS, "grain"])


## What flies in this weather: "leaf", "petal", "flake", "sand", or "" for nothing.
func _kind(wind: float, sky, clock) -> String:
	if clock.sand > 0.3:
		return "sand"
	# A quiet snow has its own near flakes (Snowfall).
	if clock.snowing > 0.15 and clock.storm_wind >= STORM:
		return "flake"
	if clock.season == 0 and sky.blossom_amount > 0.05 and not fx.blossoming().is_empty():
		return "petal"
	# (The crowns round the view that leaves blow off: none in a land without trees.)
	if fx.torn.emission_points.is_empty():
		return ""
	if clock.season == 2 and sky.leaf_amount > 0.1 and wind > LEAF_WIND:
		return "leaf"
	if clock.season != 3 and sky.leaf_amount > 0.5 and wind > GREEN_WIND:
		return "leaf"
	return ""


func _add(kind: String, sky, clock) -> void:
	if things.size() >= MOST:
		return
	var size := Vector2(game.view.image_size)
	var short := minf(size.x, size.y)
	# The way of the wind on the picture, mostly across it: a wind straight at the lens or away still carries things aside.
	var dir: Vector2 = clock.wind_dir()
	var way := Vector2(dir.dot(Vector2(-PixelView.up.y, PixelView.up.x)), -dir.dot(PixelView.up) * 0.6)
	if absf(way.x) < 0.35:
		way.x = 0.35 if way.x >= 0.0 else -0.35
	way = way.normalized()
	var storm: float = clampf(clock.storm_wind / 2.5, 0.0, 1.0)
	var t := {"kind": kind, "age": 0.0, "turn": _rng.randf() * TAU, "spin": 0.0, "flip": _rng.randf() * TAU, "flips": 0.0, "colour": SNOW,
		"full": 1.0, "sway": Vector2.ZERO, "stretch": Vector2.ONE}
	var pace := 1.0
	match kind:
		"leaf":
			if _rng.randf() < 0.35:
				t.kind = "maple"
			# As the leaves off the crowns round the view.
			t.colour = fx.torn.emission_colors[_rng.randi() % fx.torn.emission_colors.size()]
			t.size = short * _rng.randf_range(0.17, 0.26)
			t.full = 0.92
			pace = lerpf(0.32, 0.95, storm)
			t.spin = _rng.randf_range(-2.2, 2.2)
			t.flips = _rng.randf_range(2.5, 4.5)
			t.sway = Vector2(short * 0.12, _rng.randf_range(2.0, 3.2))
			way.y += 0.12
		"petal":
			t.colour = PETALS.pick_random()
			t.size = short * _rng.randf_range(0.1, 0.14)
			t.full = 0.9
			pace = lerpf(0.2, 0.7, storm)
			t.spin = _rng.randf_range(-1.5, 1.5)
			t.flips = _rng.randf_range(1.5, 3.0)
			t.sway = Vector2(short * 0.1, _rng.randf_range(1.6, 2.6))
			way.y += 0.3
		"flake":
			if _rng.randf() < 0.5:
				t.kind = "flake2"
			t.size = short * _rng.randf_range(0.07, 0.15)
			t.full = _rng.randf_range(0.55, 0.85)
			pace = lerpf(0.14, 1.5, storm) * _rng.randf_range(0.8, 1.25)
			t.sway = Vector2(short * 0.06, _rng.randf_range(1.5, 3.0))
			way.y += lerpf(1.2, 0.15, storm)
			# Drawn out along its way by its speed.
			t.stretch = Vector2(1.0 + 0.2 * storm, 1.0)
			t.turn = way.angle()
		"sand":
			t.colour = SAND.pick_random()
			t.size = short * _rng.randf_range(0.7, 1.1)
			t.full = _rng.randf_range(0.6, 0.8)
			pace = _rng.randf_range(1.0, 1.5)
			t.stretch = Vector2(1.5, 0.55)
			t.turn = way.angle()
		"grain":
			t.colour = SAND[0]
			t.size = short * _rng.randf_range(0.03, 0.06)
			t.full = 0.75
			pace = _rng.randf_range(1.6, 2.2)
			t.stretch = Vector2(1.9, 0.8)
			t.turn = way.angle()
	# How near the lens it is, 0..1; few are right before it.
	var near := pow(_rng.randf(), 1.4)
	if DEEP.has(t.kind):
		t.size *= lerpf(FAR_SIZE, 1.15, near)
		t.full *= lerpf(1.0, 0.85, near)
		pace *= lerpf(FAR_PACE, 1.15, near)
		t.kind += str(mini(int(near * 3.0), 2))
	way = way.normalized()
	t.go = way * pace * maxf(short, 160.0)
	t.alpha = t.full
	# It crosses the picture by a point off its middle: above or below for a way across, beside for one down.
	var aside := Vector2(-way.y, way.x) * (1.0 if _rng.randf() < 0.5 else -1.0)
	var half := size * 0.5
	var room: float = absf(aside.x) * half.x + absf(aside.y) * half.y
	var clear: float = 0.0 if kind == "sand" else short * CLEAR + t.size * 0.5
	var through := half + aside * _rng.randf_range(clear, maxf(clear, room * FAR))
	# Back from there against its way to just past the edge.
	var back := INF
	for k in 2:
		if absf(way[k]) > 0.01:
			back = minf(back, ((through[k] if way[k] > 0.0 else size[k] - through[k])) / absf(way[k]))
	t.at = through - way * (back + t.size * 0.9)
	things.append(t)


func _draw() -> void:
	for t in things:
		# Its picture is still being painted.
		if not _pictures.has(t.kind):
			continue
		# White flakes catch what light there is.
		var c: Color = t.colour * (pow(_light, 0.3) if t.kind.begins_with("flake") else _light)
		c.a = t.alpha
		var thin := 1.0
		if t.flips != 0.0:
			# Turning over it shows its edge now and then, its other side a little darker.
			thin = maxf(absf(cos(t.flip)), 0.42)
			if cos(t.flip) < 0.0:
				c = Color(c.r * 0.82, c.g * 0.82, c.b * 0.82, c.a)
		var scaled: Vector2 = Vector2.ONE * (t.size / (SIDE * 0.5)) * t.stretch * Vector2(1.0, thin)
		draw_set_transform(t.at, t.turn, scaled)
		draw_texture(_pictures[t.kind], -Vector2.ONE * SIDE * 0.5, c)
	draw_set_transform(Vector2.ZERO)


## Paints ROWS more rows of a picture asked for (`_wanted`), so that none holds a frame of a phone's browser; the last row
## done, it is blurred: taken down to KINDS pixels and back up smoothly. White, its thing within the middle half of the square.
func _paint() -> void:
	var kind: String = _wanted[0]
	if _canvas == null:
		_canvas = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
		_canvas.fill(Color(1, 1, 1, 0))
		_row = 0
	for y in range(_row, mini(_row + ROWS, SIDE)):
		for x in SIDE:
			var p := (Vector2(x + 0.5, y + 0.5) / SIDE - Vector2(0.5, 0.5)) * 4.0
			var a := _flake_at(kind, p) if kind.begins_with("flake") else _outline(kind, p)
			if a <= 0.0:
				continue
			if kind == "sand":
				a *= clampf(0.55 + _noise.get_noise_2d(x * 0.6, y * 1.8) * 1.6, 0.0, 1.0)
			_shade = 1.0
			a = _tone(kind, p, a)
			var v := _shade
			_canvas.set_pixel(x, y, Color(v, v, v, a))
	_row += ROWS
	if _row < SIDE:
		return
	if DEEP.has(kind):
		for i in 3:
			_pictures[kind + str(i)] = _blurred(DEEP[kind][i])
	else:
		_pictures[kind] = _blurred(KINDS[kind])
	_canvas = null
	_wanted.pop_front()


var _shade := 1.0
var _flakes: Image = null


## The light of `kind` at `p` into `_shade`, how solid it is there (`a`) back: a leaf's midrib and veins and its shaded
## half, a petal's paler tip and the crease down its middle, so that each reads as what it is while it turns.
func _tone(kind: String, p: Vector2, a: float) -> float:
	match kind:
		"leaf":
			var vein := absf(fposmod(absf(p.y) * 0.9 - p.x, 0.34) - 0.17) < 0.035
			_shade = 0.6 if absf(p.y) < 0.07 else ((0.82 if p.y > 0.0 else 1.0) * (0.84 if vein else 1.0))
		"maple":
			var way := absf(fposmod(p.angle() + TAU / 10.0, TAU / 5.0) - TAU / 10.0) * p.length()
			_shade = 0.62 if way < 0.06 else (0.84 if p.y > 0.0 else 1.0)
		"petal":
			_shade = lerpf(0.8, 1.0, clampf(p.x + 0.7, 0.0, 1.0)) * (0.88 if absf(p.y) < 0.05 and p.x < 0.4 else 1.0) * (0.93 if p.y > 0.0 else 1.0)
	return a


## The picture painted, blurred through one `small` times 2 pixels wide.
func _blurred(small: int) -> ImageTexture:
	var img: Image = _canvas.duplicate()
	img.resize(small * 2, small * 2, Image.INTERPOLATE_TRILINEAR)
	img.resize(SIDE, SIDE, Image.INTERPOLATE_CUBIC)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## How solid a snowflake is at `p`: the pictures of the falling snow's near flakes (Snowfall), those with the plainest arms.
func _flake_at(kind: String, p: Vector2) -> float:
	if _flakes == null:
		_flakes = Snowflakes.get_image()
	var side := _flakes.get_width() / FLAKE_KINDS
	var at := Vector2i(((p * 0.5 + Vector2(0.5, 0.5)) * side).floor())
	if at.x < 0 or at.y < 0 or at.x >= side or at.y >= side:
		return 0.0
	return minf(_flakes.get_pixel(at.x + side * int(FLAKES[kind].x), at.y + side * int(FLAKES[kind].y)).r * 1.2, 1.0)


## How solid `kind` is at `p` (-1..1 over the thing itself).
static func _outline(kind: String, p: Vector2) -> float:
	match kind:
		"leaf":
			# A pointed oval with a stalk.
			var w := 0.52 * sqrt(maxf(0.0, 1.0 - p.x * p.x)) * (1.0 - 0.25 * p.x)
			return 1.0 if absf(p.y) < w or (p.x < -0.8 and p.x > -1.35 and absf(p.y) < 0.09) else 0.0
		"maple":
			# Five pointed lobes, each with a tooth either side, and a stalk back from the middle.
			if p.x < -0.2 and p.x > -1.3 and absf(p.y) < 0.07:
				return 1.0
			var r := p.length()
			var a := p.angle()
			var lobe := absf(fposmod(a + TAU / 10.0, TAU / 5.0) - TAU / 10.0) / (TAU / 10.0)
			var long := 1.05 if absf(a) < 0.7 else (0.98 if absf(a) < 1.9 else 0.72)
			var edge := long * maxf(1.0 - 0.75 * lobe, 0.78 - 1.1 * absf(lobe - 0.42))
			return 1.0 if r < maxf(edge, 0.42) else 0.0
		"petal":
			# Narrow where it was held, broad and notched at its tip.
			var wide := 0.72 * pow(clampf((p.x + 1.0) * 0.62, 0.0, 1.0), 0.7) * sqrt(clampf((0.95 - p.x) * 2.2, 0.0, 1.0))
			return 1.0 if absf(p.y) < wide and not (p.x > 0.6 and absf(p.y) < (p.x - 0.6) * 0.8) else 0.0
		"sand":
			return clampf(1.25 - p.length(), 0.0, 1.0)
	return 1.0 if p.length() < 0.9 else 0.0
