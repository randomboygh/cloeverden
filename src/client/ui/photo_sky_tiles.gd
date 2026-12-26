extends RefCounted
## The small pictures of the photo mode's sky (PhotoMode's strips of hours, seasons, weathers and
## moons): each a tiny pixel scene drawn here, SIZE pixels square, so the strips cost nothing to
## show (a picture of the world in each look would need the world drawn once for each). Made once
## and kept.

## Pixels a picture's side; the ground's first row.
const SIZE := 22
const GROUND := 15

const NIGHT := Color(0.06, 0.08, 0.2)
const STAR := Color(0.85, 0.88, 1.0)
const SUN := Color(1.0, 0.92, 0.55)
const MOON := Color(0.93, 0.93, 0.85)
const MOON_DARK := Color(0.16, 0.18, 0.3)
const GRASS := Color(0.36, 0.6, 0.27)
const CLOUD := Color(0.93, 0.94, 0.97)
const GREY_CLOUD := Color(0.5, 0.53, 0.58)
const TRUNK := Color(0.4, 0.27, 0.17)
const SNOW := Color(0.94, 0.96, 1.0)
const RAIN := Color(0.55, 0.7, 0.95)

static var _made := {}


## The picture of the hour at sun time `t` (Clock.sun_time: 0.25 sunrise, 0.5 noon, 0.75 sunset).
static func hour(t: float) -> Texture2D:
	var key: String = "hour%.3f" % t
	if _made.has(key):
		return _made[key]
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var h := -cos(t * TAU)
	var golden := clampf(1.0 - absf(h) * 3.0, 0.0, 1.0) if h > -0.25 else 0.0
	var day := clampf(h * 2.0 + 0.3, 0.0, 1.0)
	var top := NIGHT.lerp(Color(0.3, 0.55, 0.9), day).lerp(Color(0.35, 0.3, 0.6), golden * 0.6)
	var low := NIGHT.lerp(Color(0.62, 0.8, 0.98), day).lerp(Color(1.0, 0.55, 0.35), golden)
	_sky(img, top, low)
	if day < 0.2:
		_stars(img)
		_disc(img, Vector2(15, 5), 2.5, MOON)
	else:
		# Across the sky from the left (morning) to the right (evening), as high as it stands.
		var x := lerpf(2.0, 19.0, clampf((t - 0.22) / 0.56, 0.0, 1.0))
		_disc(img, Vector2(x, lerpf(GROUND - 1.0, 3.0, clampf(h, 0.0, 1.0))), 2.5,
			SUN.lerp(Color(1.0, 0.5, 0.25), golden))
	_ground(img, GRASS * lerpf(0.35, 1.0, day) + Color(0.12, 0.04, 0.0) * golden)
	return _keep(key, img)


## The picture of season `s` (Clock.SPRING..WINTER): a tree and the ground under a clear sky.
static func season(s: int) -> Texture2D:
	var key: String = "season%d" % s
	if _made.has(key):
		return _made[key]
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var winter := s == 3
	_sky(img, Color(0.4, 0.62, 0.92) if not winter else Color(0.6, 0.7, 0.86),
		Color(0.7, 0.85, 0.98) if not winter else Color(0.85, 0.9, 0.97))
	var ground: Color = [Color(0.48, 0.72, 0.32), GRASS, Color(0.66, 0.56, 0.24), SNOW][s]
	_ground(img, ground)
	_rect(img, Rect2i(10, 10, 2, 7), TRUNK)
	if winter:
		for b: Array in [[Vector2i(7, 6), Vector2i(10, 10)], [Vector2i(15, 5), Vector2i(11, 9)], [Vector2i(9, 3), Vector2i(10, 8)],
				[Vector2i(13, 2), Vector2i(11, 7)]]:
			_line(img, b[0], b[1], TRUNK)
		for p: Vector2i in [Vector2i(7, 5), Vector2i(15, 4), Vector2i(9, 2), Vector2i(13, 1)]:
			img.set_pixelv(p, SNOW)
		return _keep(key, img)
	var crown: Color = [Color(0.45, 0.75, 0.35), Color(0.2, 0.48, 0.2), Color(0.88, 0.45, 0.15), Color()][s]
	_disc(img, Vector2(10.5, 7.0), 5.5, crown)
	_disc(img, Vector2(9.0, 5.5), 2.0, crown.lightened(0.15))
	var spots: Array = [[Vector2i(8, 4), Vector2i(13, 6), Vector2i(10, 9), Vector2i(6, 8), Vector2i(14, 9)],
		[], [Vector2i(7, 5), Vector2i(12, 3), Vector2i(14, 8), Vector2i(9, 10)], []][s]
	var spot: Color = Color(1.0, 0.7, 0.8) if s == 0 else Color(0.8, 0.22, 0.1)
	for p: Vector2i in spots:
		img.set_pixelv(p, spot)
	if s == 2:
		for p: Vector2i in [Vector2i(4, 18), Vector2i(16, 17), Vector2i(18, 20), Vector2i(7, 20)]:
			img.set_pixelv(p, Color(0.88, 0.45, 0.15))
	return _keep(key, img)


## The picture of weather `id` (Clock.WEATHERS).
static func weather(id: String) -> Texture2D:
	var key: String = "weather" + id
	if _made.has(key):
		return _made[key]
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var grey := id in ["cloudy", "rain", "downpour", "storm", "light_snow", "snow", "blizzard", "fog"]
	var dark := id in ["downpour", "storm"]
	var top := Color(0.35, 0.6, 0.92)
	if grey:
		top = Color(0.45, 0.48, 0.55) if not dark else Color(0.25, 0.27, 0.33)
	_sky(img, top, top.lightened(0.25))
	var snowy := id in ["light_snow", "snow", "blizzard"]
	_ground(img, SNOW if snowy else GRASS * (0.7 if grey else 1.0))
	if id in ["clear", "partly_cloudy"]:
		_disc(img, Vector2(7, 6), 3.0, SUN)
	if id == "partly_cloudy":
		_cloud(img, Vector2(13, 8), CLOUD)
	if grey and id != "fog":
		var c := GREY_CLOUD if not dark else Color(0.32, 0.34, 0.4)
		if id == "cloudy" or snowy:
			c = Color(0.78, 0.8, 0.85)
		_cloud(img, Vector2(6, 4), c)
		_cloud(img, Vector2(15, 3), c)
	match id:
		"fog":
			for y in [8, 11, 14, 17]:
				_rect(img, Rect2i(0 if y % 2 == 0 else 3, y, 19, 2), Color(0.85, 0.87, 0.9))
		"rain", "downpour", "storm":
			var step := 3 if id == "rain" else 2
			for x in range(1, SIZE, step):
				var y0 := 7 + (x * 5) % 6
				_line(img, Vector2i(x, y0), Vector2i(x - 1, y0 + 3), RAIN)
			if id == "storm":
				_line(img, Vector2i(12, 6), Vector2i(10, 10), Color(1.0, 0.95, 0.4))
				_line(img, Vector2i(10, 10), Vector2i(13, 11), Color(1.0, 0.95, 0.4))
				_line(img, Vector2i(13, 11), Vector2i(11, 16), Color(1.0, 0.95, 0.4))
		"light_snow", "snow", "blizzard":
			var n: int = {"light_snow": 7, "snow": 14}.get(id, 30)
			for i in n:
				var p := Vector2i((i * 7 + 3) % SIZE, 7 + (i * 5) % 13)
				if id == "blizzard":
					_line(img, p, p + Vector2i(2, 1), SNOW)
				else:
					img.set_pixelv(p, SNOW)
			if id == "blizzard":
				_rect(img, Rect2i(0, 0, SIZE, SIZE), Color(1, 1, 1, 0.25))
	return _keep(key, img)


## The picture of the moon lit `light` (0 new .. 1 full; Clock.moon_phase_light) in a night sky.
static func moon(light: float) -> Texture2D:
	var key: String = "moon%.2f" % light
	if _made.has(key):
		return _made[key]
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	_sky(img, NIGHT, NIGHT.lightened(0.1))
	_stars(img)
	_ground(img, GRASS * lerpf(0.25, 0.5, light))
	var c := Vector2(10.5, 7.5)
	var r := 5.5
	for y in SIZE:
		for x in SIZE:
			var d := Vector2(x + 0.5, y + 0.5) - c
			if d.length() > r:
				continue
			# Lit right of the terminator: an ellipse from the right edge (new) to the left (full).
			var half := sqrt(maxf(0.0, r * r - d.y * d.y))
			img.set_pixel(x, y, MOON if d.x > (1.0 - 2.0 * light) * half else MOON_DARK)
	return _keep(key, img)


## The picture of the screen's glass `g` (PhotoMode.GLASSES: "drops", "flakes", "frost") over a meadow.
static func glass(g: Dictionary) -> Texture2D:
	var key: String = "glass" + ",".join(g.keys())
	if _made.has(key):
		return _made[key]
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	_sky(img, Color(0.4, 0.62, 0.92), Color(0.7, 0.85, 0.98))
	_ground(img, GRASS)
	_disc(img, Vector2(10.5, 12.0), 3.0, Color(0.2, 0.48, 0.2))
	if g.has("frost"):
		# Frost creeps in from the edges, thickest in the corners.
		for y in SIZE:
			for x in SIZE:
				var near := mini(mini(x, SIZE - 1 - x), mini(y, SIZE - 1 - y))
				var corner := mini(mini(x, SIZE - 1 - x) + mini(y, SIZE - 1 - y), 12)
				var reach := 2 + (12 - corner) / 3
				if near < reach and (x * 7 + y * 3) % 5 != 0:
					img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color(0.88, 0.94, 1.0), 0.85 if near < reach - 1 else 0.5))
	if g.has("flakes"):
		for p: Vector2i in [Vector2i(2, 3), Vector2i(18, 2), Vector2i(4, 17), Vector2i(17, 18), Vector2i(10, 1),
				Vector2i(1, 10), Vector2i(20, 11), Vector2i(12, 20)]:
			for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var q := (p + d).clamp(Vector2i.ZERO, Vector2i(SIZE - 1, SIZE - 1))
				img.set_pixelv(q, SNOW)
	if g.has("drops"):
		for p: Vector2i in [Vector2i(4, 4), Vector2i(15, 6), Vector2i(8, 13), Vector2i(17, 15), Vector2i(3, 18)]:
			_disc(img, Vector2(p) + Vector2(0.5, 0.5), 1.8, img.get_pixelv(p).lightened(0.25))
			img.set_pixelv(p + Vector2i(-1, -1), Color(1, 1, 1))
			img.set_pixelv(p + Vector2i(0, 2), img.get_pixelv(p).darkened(0.3))
	return _keep(key, img)


static func _keep(key: String, img: Image) -> Texture2D:
	_made[key] = ImageTexture.create_from_image(img)
	return _made[key]


static func _sky(img: Image, top: Color, low: Color) -> void:
	for y in GROUND:
		var row := top.lerp(low, float(y) / (GROUND - 1))
		for x in SIZE:
			img.set_pixel(x, y, row)


static func _ground(img: Image, c: Color) -> void:
	for y in range(GROUND, SIZE):
		for x in SIZE:
			img.set_pixel(x, y, c if (x + y * 3) % 7 != 0 else c.darkened(0.12))


static func _stars(img: Image) -> void:
	for p: Vector2i in [Vector2i(3, 2), Vector2i(8, 1), Vector2i(19, 3), Vector2i(5, 8), Vector2i(17, 10), Vector2i(1, 12)]:
		img.set_pixelv(p, STAR)


static func _disc(img: Image, c: Vector2, r: float, col: Color) -> void:
	for y in SIZE:
		for x in SIZE:
			if (Vector2(x + 0.5, y + 0.5) - c).length() <= r:
				img.set_pixel(x, y, col)


static func _cloud(img: Image, at: Vector2, col: Color) -> void:
	_disc(img, at, 2.5, col)
	_disc(img, at + Vector2(3, 1), 2.0, col)
	_disc(img, at + Vector2(-3, 1), 2.0, col)


static func _rect(img: Image, r: Rect2i, col: Color) -> void:
	for y in range(maxi(r.position.y, 0), mini(r.end.y, SIZE)):
		for x in range(maxi(r.position.x, 0), mini(r.end.x, SIZE)):
			img.set_pixel(x, y, img.get_pixel(x, y).blend(col) if col.a < 1.0 else col)


static func _line(img: Image, a: Vector2i, b: Vector2i, col: Color) -> void:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in n + 1:
		var p := Vector2(a).lerp(Vector2(b), float(i) / maxf(1.0, n)).round()
		if p.x >= 0 and p.y >= 0 and p.x < SIZE and p.y < SIZE:
			img.set_pixel(int(p.x), int(p.y), col)
