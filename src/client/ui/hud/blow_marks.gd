extends RefCounted
## The marks blows leave on the screen's edge for a moment (the user's pick 2027-01-02): the scratches of claws, the bite
## of teeth, the dent of a tusk or a blunt thing, the cut of a blade, on the side the blow came from. Scratched into the
## picture as into glass: a dark groove with a pale edge, no blood. Drawn once each as small pictures (_picture) and
## laid in whole pixels of the interface. Held and stepped by BodyFeedback.

## Pixels of a mark's picture, and how large it is: a share of the screen's shorter side for a light and a heavy blow.
const SIZE := 80
const SHARE := [Vector2(0.4, 0.68), Vector2(0.52, 0.8)]
## How see-through it is at first, soft and bright; seconds it stays whole and fades in.
const SEEN := [0.22, 0.36]
const STAYS := 0.35
const FADES := 0.75
## How far from the edge its middle lies (a share of its size), and how far along the edge from the middle it may (of the side).
const INSIDE := 0.3
const ALONG := 0.16
const MOST := 3
const GROOVE := Color(0.12, 0.03, 0.05, 0.95)
const DEEP := Color(0.34, 0.06, 0.08, 0.85)
const RIM := Color(1.0, 0.9, 0.82, 0.75)

static var _pictures := {}
## Those shown: {mark, way, along, power, bright, flip, age}.
var _shown := []


## A blow that came from `way` (the screen's) leaves `mark`.
func add(mark: String, way: Vector2, power: float, bright: bool) -> void:
	_shown.append({"mark": mark, "way": way, "along": randf_range(-ALONG, ALONG), "power": power, "bright": bright,
		"flip": randf() < 0.5, "age": 0.0})
	if _shown.size() > MOST:
		_shown.pop_front()


## `delta` seconds on. Whether there is anything to draw anew.
func step(delta: float) -> bool:
	if _shown.is_empty():
		return false
	for m: Dictionary in _shown:
		m.age += delta
	_shown = _shown.filter(func(m: Dictionary) -> bool: return m.age < STAYS + FADES)
	return true


func draw(on: CanvasItem, full: Rect2) -> void:
	for m: Dictionary in _shown:
		var i := 1 if m.bright else 0
		var wide := minf(full.size.x, full.size.y) * lerpf(SHARE[i].x, SHARE[i].y, m.power)
		var px := maxf(1.0, roundf(wide / SIZE))
		var size := Vector2.ONE * SIZE * px
		# Where the way the blow came from meets the edge, in from there.
		var half := full.size * 0.5
		var reach := minf(half.x / maxf(absf(m.way.x), 0.001), half.y / maxf(absf(m.way.y), 0.001))
		var at: Vector2 = full.get_center() + m.way * reach + m.way.orthogonal() * m.along * minf(full.size.x, full.size.y)
		var inside := full.grow(-size.x * INSIDE)
		at = at.clamp(inside.position, inside.end)
		var a: float = SEEN[i] * (1.0 - smoothstep(STAYS, STAYS + FADES, m.age))
		var box := Rect2((at - size * 0.5).round(), size)
		if m.flip:
			box.size.x = -box.size.x
		on.draw_texture_rect(_picture(m.mark), box, false, Color(1, 1, 1, a))


static func _picture(mark: String) -> Texture2D:
	if _pictures.has(mark):
		return _pictures[mark]
	var deep := {}
	match mark:
		"claws":
			for i in 4:
				var x := 9.0 + i * 7.5
				var drop := [5.0, 0.0, 1.0, 6.0][i] as float
				_gouge(deep, Vector2(x + 7.0, 2.0 + drop) * 2.0, Vector2(x - 6.0, 31.0 + drop * 0.8) * 2.0, 6.0, 4.4)
		"cut":
			_gouge(deep, Vector2(74.0, 10.0), Vector2(6.0, 66.0), 8.0, 4.0)
		"teeth":
			for side in [-1.0, 1.0]:
				for i in 7:
					var t := (i - 3) / 3.0
					var root := Vector2(20.0 + t * 15.0, 20.0 + side * (14.0 - 7.0 * t * t))
					var long := 9.0 if absi(i - 3) == 2 else 5.0
					_gouge(deep, root * 2.0, (root + Vector2(-t * 2.0, -side * long)) * 2.0, 0.0, 5.4 if long > 6.0 else 4.0, true)
		_:
			# A small crushed place and cracks running out of it in jags, joined here and there.
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			var mid := Vector2(40, 40)
			for y in range(30, 51):
				for x in range(30, 51):
					var d := Vector2(x, y) - mid
					if d.length() < 5.4 + 2.0 * sin(d.angle() * 3.0 + 1.0):
						deep[Vector2i(x, y)] = 1.0
			var knees := []
			for i in 8:
				var at := mid
				var turn := TAU * i / 8.0 + rng.randf_range(-0.22, 0.22)
				for j in rng.randi_range(2, 4):
					var to := at + Vector2.from_angle(turn + rng.randf_range(-0.5, 0.5)) * rng.randf_range(9.0, 13.0)
					_gouge(deep, at, to, 0.0, 3.6 - j * 0.7, true)
					at = to
					if j == 1:
						knees.append(at)
			for i in [0, 3, 4, 6]:
				_gouge(deep, knees[i], knees[(i + 1) % 8], -2.0, 1.4, true)
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for p: Vector2i in deep:
		# Lit from above on the left: the far side of the groove catches the light.
		for q: Vector2i in [p + Vector2i(1, 0), p + Vector2i(0, 1)]:
			if not deep.has(q) and q.x < SIZE and q.y < SIZE:
				img.set_pixelv(q, RIM)
	for p: Vector2i in deep:
		img.set_pixelv(p, GROOVE if deep[p] > 0.45 else DEEP)
	_pictures[mark] = ImageTexture.create_from_image(img)
	return _pictures[mark]


## A gouge from `a` to `b` into `deep` (pixel: how deep), bowed aside by `bow` pixels and `wide` at its widest: in the
## middle, or at its root (`tooth`).
static func _gouge(deep: Dictionary, a: Vector2, b: Vector2, bow: float, wide: float, tooth := false) -> void:
	var n := ceili(a.distance_to(b) * 3.0)
	var side := (b - a).normalized().orthogonal()
	for i in n + 1:
		var t := float(i) / n
		var at := a.lerp(b, t) + side * bow * sin(PI * t)
		var w := wide * 0.5 * (1.0 - t * 0.85 if tooth else pow(sin(PI * clampf(t * 0.94 + 0.04, 0.0, 1.0)), 0.6))
		for y in range(floori(at.y - w), ceili(at.y + w) + 1):
			for x in range(floori(at.x - w), ceili(at.x + w) + 1):
				var d := Vector2(x, y).distance_to(at)
				if d <= maxf(w, 0.5) and x >= 0 and y >= 0 and x < SIZE and y < SIZE:
					deep[Vector2i(x, y)] = maxf(deep.get(Vector2i(x, y), 0.0), 1.0 - d / maxf(w + 0.5, 0.5))
