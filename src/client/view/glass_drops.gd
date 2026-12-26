extends RefCounted
## The drops of rain on the screen's glass (the user's pick, 2026-12-26: a misted glass, few drops, and a drop running
## down takes up the ones it touches). A few dozen drops lie round the screen's edges: each lands, sits, dries away or,
## grown heavy, runs down by jerks, takes up every drop in its way, grows by them, leaves small ones behind and wipes a
## clear way in the mist. They are worked out here STEPS times a second and drawn into one small picture, a pixel of the
## game's picture each, which grade.gdshader (`glass_drops`, drops_at) reads with one tap. Of its pixel:
##   red, green  how far the picture under it is moved, pixels, 128 none;
##   blue        its light, 128 none (LIGHT to the whole);
##   alpha       255 a drop; 1..STAMPS when a drop wiped it (`stamp`); 0 the glass untouched.
## Held and stepped by AirEffects (_rain_drops); it draws nothing itself.

const STEPS := 30.0
## The most steps made up for in one frame.
const MOST_STEPS := 3
## The drops at the hardest rain: one to so many pixels of the screen's edges.
const EDGE_A_DROP := 34.0
## How far in from the edge they land, pixels, and the most of the screen's short side that is.
const DEEP := 48.0
const DEEP_SHARE := 0.28
## The drops that land a second, a share of the ones there may be.
const LANDS := 0.35
## The radius of a drop as it lands (mostly near the least), the one it runs from and the one it stops at.
const LEAST := 1.2
const MOST := 4.0
const HEAVY := 3.7
const LIGHT_AGAIN := 1.7
const FATTEST := 5.5
## What the fine rain adds to the radius of a drop that hangs, a second.
const GROWS := 0.12
## Seconds a drop lies before it dries away, and dries.
const LIES := Vector2(20.0, 45.0)
const DRIES := 1.5
## The small ones a running drop left behind lie less.
const LEFT_LIES := Vector2(3.0, 7.0)
## Seconds it is flat after it hit the glass.
const FLAT := 0.1
## What a running drop loses a pixel of its way, and how often (a pixel) it leaves a small one behind.
const LOSES := 0.011
const LEAVES := 0.045
## A wiped way: the stamps of the clock (STAMP_TIME seconds each) go round after STAMPS; the mist is back over it after
## WIPED seconds (grade.gdshader has the same three).
const STAMP_TIME := 0.1
const STAMPS := 250
const WIPED := 9.0

## A drop: where it is, its radius, its age and its life (seconds), how fast it runs (0 it sits), what its jerks and its
## winding go by.
class Drop:
	var at := Vector2.ZERO
	var r := 1.0
	var age := 0.0
	var life := 10.0
	var speed := 0.0
	var runs := false
	var salt := 0.0

var drops: Array[Drop] = []
var size := Vector2i.ZERO
## The picture for the shader; null before the first drop.
var texture: ImageTexture
var _rng := RandomNumberGenerator.new()
var _map: Image
## The wiped ways alone, under the drops, and each wiped pixel with its time, the oldest first.
var _ways: Image
var _wiped: Array[Vector3] = []
var _first := 0
var _left := 0.0
var _clock := 0.0
var _due := 0.0
var _changed := false
## The drops' pictures by their radius in halves of a pixel, and flat.
static var _pictures := {}


func _init(salt := 0) -> void:
	if salt != 0:
		_rng.seed = salt


## The clock of the wiped ways, for the shader.
func stamp() -> float:
	return fmod(_clock / STAMP_TIME, float(STAMPS))


## Whether anything is on the glass.
func any() -> bool:
	return not drops.is_empty() or _first < _wiped.size()


## The glass of `of` pixels, empty again when its size is another.
func fit(of: Vector2i) -> void:
	if of == size or of.x < 8 or of.y < 8:
		return
	size = of
	clear()
	_map = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	_ways = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	texture = ImageTexture.create_from_image(_map)


func clear() -> void:
	drops.clear()
	_wiped.clear()
	_first = 0
	_due = 0.0
	_changed = true
	if _ways != null:
		_ways.fill(Color(0, 0, 0, 0))


## The glass as after `seconds` of rain `wet` (0..1), at once (the photo mode).
func fill(wet: float, seconds: float) -> void:
	for i in int(seconds * STEPS):
		_step(1.0 / STEPS, wet, 0.0)
	_draw()


## Steps by `delta` seconds: `wet` how thick the drops come (0..1; 0: none, and the ones there dry away), `wind` across
## the glass (-1..1, + to the right).
func update(delta: float, wet: float, wind: float) -> void:
	if _map == null:
		return
	_left = minf(_left + delta, MOST_STEPS / STEPS)
	while _left >= 1.0 / STEPS:
		_left -= 1.0 / STEPS
		_step(1.0 / STEPS, wet, wind)
	if _changed:
		_draw()


func _step(delta: float, wet: float, wind: float) -> void:
	_clock += delta
	_land(delta, wet)
	var i := 0
	while i < drops.size():
		var d := drops[i]
		var was := d.age
		d.age += delta
		if was < FLAT and d.age >= FLAT:
			_changed = true
		if d.runs:
			_run(d, delta, wind)
			# It may have taken up drops before it in the list.
			i = drops.find(d)
			if d.at.y - d.r > size.y or d.at.x < -d.r or d.at.x > size.x + d.r:
				drops.remove_at(i)
				continue
		elif d.age > d.life or wet <= 0.0:
			var r := roundf(d.r * 2.0)
			d.r -= delta * MOST / DRIES
			_changed = _changed or roundf(d.r * 2.0) != r
			if d.r < 0.5:
				_changed = true
				drops.remove_at(i)
				continue
		else:
			var r := roundf(d.r * 2.0)
			d.r += GROWS * delta * wet
			_changed = _changed or roundf(d.r * 2.0) != r
			_weigh(d)
		i += 1
	# The mist is back over the oldest ways.
	while _first < _wiped.size() and _clock - _wiped[_first].z > WIPED:
		var w := _wiped[_first]
		_first += 1
		# Wiped again since: that one's own time clears it. (A Vector3 keeps the time rounded, so a stamp off is the same.)
		var since := posmod(_ways.get_pixel(int(w.x), int(w.y)).a8 - _stamp_of(w.z) + 1, STAMPS)
		if since <= 2:
			_ways.set_pixel(int(w.x), int(w.y), Color(0, 0, 0, 0))
			_changed = true
	if _first > 2000:
		_wiped = _wiped.slice(_first)
		_first = 0


func _stamp_of(time: float) -> int:
	return 1 + int(time / STAMP_TIME) % STAMPS


## New drops hit the glass; one that hits another joins it.
func _land(delta: float, wet: float) -> void:
	if wet <= 0.0:
		_due = 0.0
		return
	var most := 2.0 * (size.x + size.y) / EDGE_A_DROP * wet
	_due += most * LANDS * delta
	while _due >= 1.0:
		_due -= 1.0
		if drops.size() >= most:
			continue
		var d := Drop.new()
		var deep := minf(DEEP, mini(size.x, size.y) * DEEP_SHARE) * pow(_rng.randf(), 1.3)
		var along := _rng.randf() * (size.x + size.y)
		if along < size.x:
			d.at = Vector2(along, deep if _rng.randf() < 0.5 else size.y - deep)
		else:
			d.at = Vector2(deep if _rng.randf() < 0.5 else size.x - deep, along - size.x)
		d.r = lerpf(LEAST, MOST, pow(_rng.randf(), 1.3))
		_add(d)
		_take(d)
		_weigh(d)


func _add(d: Drop) -> void:
	d.life = _rng.randf_range(LIES.x, LIES.y)
	d.salt = _rng.randf() * 100.0
	drops.append(d)
	_changed = true


## A drop too heavy to hang runs.
func _weigh(d: Drop) -> void:
	if not d.runs and d.r > HEAVY:
		d.runs = true
		d.speed = 4.0


## `d` takes up every drop it touches: it grows by them and goes on faster.
func _take(d: Drop) -> void:
	var i := drops.size() - 1
	while i >= 0:
		var o := drops[i]
		if o != d and d.at.distance_squared_to(o.at) < (d.r + o.r) * (d.r + o.r):
			var share := o.r * o.r / (d.r * d.r + o.r * o.r)
			d.at.x = lerpf(d.at.x, o.at.x, share)
			d.r = minf(FATTEST, sqrt(d.r * d.r + o.r * o.r * 0.8))
			d.speed += 14.0 * share
			drops.remove_at(i)
			_changed = true
		i -= 1


## A running drop goes down by jerks, winding, aside with the wind, and stops when it is light again.
func _run(d: Drop, delta: float, wind: float) -> void:
	# Now and then it clings for a moment.
	var clings := sin(d.age * 2.3 + d.salt) + sin(d.age * 5.1 + d.salt * 1.7) < -0.9
	d.speed = move_toward(d.speed, 3.0 if clings else 22.0 + 20.0 * (d.r - LIGHT_AGAIN), delta * 90.0)
	var way := d.speed * delta
	var from := d.at
	d.at += Vector2(wind * 0.4 + 0.28 * sin(d.at.y * 0.085 + d.salt) + 0.2 * sin(d.at.y * 0.21 + d.salt * 3.0), 1.0) * way
	_take(d)
	_wipe(from, d.at, d.r)
	d.r -= LOSES * way
	if _rng.randf() < LEAVES * way and d.r > 2.2:
		var small := Drop.new()
		small.at = from - Vector2(_rng.randf_range(-0.6, 0.6), d.r + 2.6)
		small.r = _rng.randf_range(0.8, 1.4)
		small.age = FLAT
		_add(small)
		small.life = _rng.randf_range(LEFT_LIES.x, LEFT_LIES.y)
	if d.r < LIGHT_AGAIN:
		d.runs = false
		d.speed = 0.0
		d.age = FLAT
	_changed = true


## The mist wiped from `from` to `to`, a little narrower than the drop.
func _wipe(from: Vector2, to: Vector2, r: float) -> void:
	var half := maxi(0, int(r - 0.8))
	var mark := Color8(128, 128, 128, _stamp_of(_clock))
	for y in range(maxi(0, floori(from.y)), mini(size.y - 1, floori(to.y)) + 1):
		var x := floori(lerpf(from.x, to.x, clampf((y - from.y) / maxf(to.y - from.y, 0.01), 0.0, 1.0)))
		for px in range(maxi(0, x - half), mini(size.x - 1, x + half) + 1):
			_ways.set_pixel(px, y, mark)
			_wiped.append(Vector3(px, y, _clock))


## The picture made anew: the wiped ways and the drops over them.
func _draw() -> void:
	_changed = false
	_map.copy_from(_ways)
	for d in drops:
		var pic := _picture(d.r, d.age < FLAT)
		var half := pic.get_width() / 2
		_map.blend_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i(floori(d.at.x) - half, floori(d.at.y) - half))
	texture.update(_map)


## A drop of radius `r`, `flat` as it hits the glass: it shows what is behind it upside down, dark at its top, the sky's
## light gathered at its foot, a glint at the top left.
static func _picture(r: float, flat: bool) -> Image:
	var key := Vector2i(maxi(1, int(roundf(r * 2.0))), int(flat))
	if _pictures.has(key):
		return _pictures[key]
	r = key.x * 0.5 * (1.4 if flat else 1.0)
	var half := ceili(r * 1.4)
	var img := Image.create_empty(half * 2 + 1, half * 2 + 1, false, Image.FORMAT_RGBA8)
	for y in range(-half, half + 1):
		for x in range(-half, half + 1):
			# Drawn out upwards, but not as it lands.
			var l := Vector2(x, y * (1.0 if flat else 0.72 if y < 0 else 0.92)).length()
			if l > r:
				continue
			var q := l / maxf(r, 0.5)
			var light := 0.05
			if r <= 1.6:
				light = 0.22 if r < 1.0 else 0.3 if x + y < 0 else -0.1 if x + y > 0 else 0.06
			elif absf(x + r * 0.35) < 0.7 and absf(y + r * 0.45) < 0.7:
				light = 0.65
			elif q > 0.62 and y != 0:
				light = 0.2 if y > 0 else -0.13
			img.set_pixel(x + half, y + half, Color8(128 + roundi(-x * 2.2 * q), 128 + roundi(-y * 2.2 * q), 128 + roundi(light * 127.0), 255))
	_pictures[key] = img
	return img
