extends Node2D
## A diver's bubbles (DiveView): a soft handful with each breath let out. A bubble belongs to the world from the moment it
## leaves the mouth: it goes up from there by itself, swaying a little, and melts away at the water's surface, wherever the
## diver has swum to meanwhile. Small pictures over the 3D view, in its own pixels.

const PixelView := preload("res://src/client/common/pixel_view.gd")

## Seconds from a breath let out to the next, from-to, how long one lasts and how many bubbles a full one has.
const EVERY := Vector2(1.9, 2.6)
const LASTS := 1.1
const MOST := 7
## The most bubbles at once.
const ALL := 28
## World units a second a small and a large bubble rise.
const RISES := Vector2(0.4, 0.62)
## How far one sways to a side, world units, and how fast.
const SWAY := 0.09
const SWAYS := 2.2
## Seconds one takes to show and to melt away, and the world units under the surface where it starts to.
const SHOWS := 0.3
const MELTS := 0.6
## How much of them is seen from over the water.
const FROM_ABOVE := 0.6
const COLOUR := Color(0.7, 0.94, 0.96)
## The pictures, the smallest first: how dense each pixel is, 0..9.
const SHAPES := [
	["6"],
	["76", "65"],
	["0640", "6214", "4125", "0450"],
	["02620", "26214", "62114", "21124", "04540"],
	["026620", "262114", "621114", "611115", "411125", "045540"],
]

## The bubbles: {at (world, without the sway), age, kind, seed, left (seconds to melt, INF while it rises)}.
var all: Array[Dictionary] = []
var _view
var _rng := RandomNumberGenerator.new()
var _next := 0.2
var _due: Array[float] = []
var _pictures: Array[Texture2D] = []


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for rows: Array in SHAPES:
		var image := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				image.set_pixel(x, y, Color(COLOUR, int(rows[y][x]) / 9.0))
		_pictures.append(ImageTexture.create_from_image(image))


## Steps them by `delta` seconds under the surface at `top`; while `under`, breaths come out at the mouth `from` (world),
## the smaller the less air is left (`air`, 0..1).
func step(delta: float, under: bool, from: Vector3, top: float, air: float) -> void:
	if under:
		_breathe(delta, from, air)
	else:
		_due.clear()
		_next = 0.2
	for b in all:
		b.age += delta
		b.at.y = minf(b.at.y + lerpf(RISES.x, RISES.y, b.kind / float(SHAPES.size() - 1)) * delta, top)
		if b.left == INF and b.at.y >= top - RISES.x * MELTS:
			b.left = MELTS
		b.left -= delta
	all = all.filter(func(b: Dictionary) -> bool: return b.left > 0.0)


func _breathe(delta: float, from: Vector3, air: float) -> void:
	_next -= delta
	if _next <= 0.0:
		_next = _rng.randf_range(EVERY.x, EVERY.y)
		for i in ceili(air * MOST):
			_due.append(LASTS * (i + _rng.randf() * 0.7) / MOST)
	for i in _due.size():
		_due[i] -= delta
	while not _due.is_empty() and _due[0] <= 0.0:
		_due.pop_front()
		if all.size() < ALL:
			var aside := PixelView.right * _rng.randf_range(0.02, 0.28)
			all.append({"at": from + Vector3(aside.x, 0.0, aside.y), "age": 0.0, "left": INF,
				"kind": _rng.randi_range(0, SHAPES.size() - 1), "seed": _rng.randf() * TAU})


## Where bubble `b` is now, its sway with it: none as it leaves the mouth.
func spot(b: Dictionary) -> Vector3:
	var aside: float = (sin(b.seed + b.age * SWAYS) - sin(b.seed)) * SWAY * minf(b.age, 1.0)
	return b.at + Vector3(PixelView.right.x, 0.0, PixelView.right.y) * aside


## Draws them by the camera `view`, `seen` of them (0..1) in the light `light`.
func show_by(view, seen: float, light: float) -> void:
	_view = view
	modulate = Color(Color.WHITE * lerpf(0.5, 1.0, light), lerpf(FROM_ABOVE, 1.0, seen))
	queue_redraw()


func _draw() -> void:
	if _view == null:
		return
	for b in all:
		var picture := _pictures[b.kind]
		var at: Vector2 = (_view.image_of(spot(b)) - picture.get_size() * 0.5).round()
		draw_texture(picture, at, Color(1.0, 1.0, 1.0, minf(b.age / SHOWS, 1.0) * minf(b.left / MELTS, 1.0)))
