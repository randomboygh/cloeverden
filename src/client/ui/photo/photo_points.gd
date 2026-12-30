extends RefCounted
## A photo made into a canvas's points (PhotoWindow, backlog 2аг line 11): the screen's picture brought back to
## the world's own pixels (`native`), a part of it shrunk to the canvas's points (`cut`), and that written as a
## picture's text with its COLOURS likest colours (`text_of`, Picture's photo), so that it hangs as pixel art.

const Picture := preload("res://src/shared/game/people/picture.gd")

const COLOURS := Picture.PHOTO_INKS * 3
## The steps of how many of the world's pixels go into a point, the last below the whole photo's.
const STEPS := [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 8.0, 10.0]
## Shrunk colours fade a little into one another: brought back so much.
const SATURATION := 1.1
const SHARP := 0.7


## Picture `img` of the screen, a pixel a pixel of the world (`px` screen pixels large there).
static func native(img: Image, px: float) -> Image:
	var out: Image = img.duplicate()
	if out.is_compressed():
		out.decompress()
	out.convert(Image.FORMAT_RGB8)
	if px > 1.0:
		out.resize(maxi(1, int(out.get_width() / px)), maxi(1, int(out.get_height() / px)), Image.INTERPOLATE_NEAREST)
	return out


## How many of the pixels of photo `photo` a point takes, by the steps of nearness for a canvas of `points`: from
## a pixel a point up to the whole photo.
static func steps(photo: Image, points: Vector2i) -> Array[float]:
	var whole := minf(photo.get_width() / float(points.x), photo.get_height() / float(points.y))
	var out: Array[float] = []
	for s: float in STEPS:
		# (One step hardly nearer than the whole photo is left out.)
		if s < whole * 0.9:
			out.append(s)
	out.append(whole)
	return out


## Where the part's middle may be at `step` pixels a point: `middle` (0..1 of the photo) kept inside it.
static func inside(photo: Image, points: Vector2i, step: float, middle: Vector2) -> Vector2:
	var half := Vector2(points) * step * 0.5 / Vector2(photo.get_size())
	half = half.min(Vector2(0.5, 0.5))
	return middle.clamp(half, Vector2.ONE - half)


## The part of photo `photo` round `middle` as `points` points, `step` pixels a point.
static func cut(photo: Image, points: Vector2i, step: float, middle: Vector2) -> Image:
	var side := Vector2i((Vector2(points) * step).round()).clamp(Vector2i.ONE, photo.get_size())
	var at := Vector2i((inside(photo, points, step, middle) * Vector2(photo.get_size()) - Vector2(side) * 0.5).round())
	at = at.clamp(Vector2i.ZERO, photo.get_size() - side)
	var out := photo.get_region(Rect2i(at, side))
	if side != points:
		out.resize(points.x, points.y, Image.INTERPOLATE_LANCZOS if step > 1.0 else Image.INTERPOLATE_NEAREST)
		if step > 1.0:
			out.adjust_bcs(1.0, 1.0, SATURATION)
			out = _sharp(out)
	return out


## Picture `img` with each point set off from the four round it by SHARP, so that what is a point or two across
## (a face, a flower) does not melt into the ground.
static func _sharp(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var from := img.get_data()
	var to := from.duplicate()
	var line := w * 3
	for y in range(1, h - 1):
		for i in range(y * line + 3, y * line + line - 3):
			var v := from[i]
			to[i] = clampi(v + int((v * 4 - from[i - 3] - from[i + 3] - from[i - line] - from[i + line]) * SHARP * 0.25), 0, 255)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGB8, to)


## Points `img` (cut) as a picture's text in frame `frame`: the colours parted into COLOURS heaps, the widest heap
## parted at its middle each time, a heap one colour.
static func text_of(img: Image, frame := 0) -> String:
	var data := img.get_data()
	var n := data.size() / 3
	var all := PackedInt32Array()
	all.resize(n)
	for i in n:
		all[i] = i
	var heaps := [_heap(data, all)]
	while heaps.size() < COLOURS:
		var widest := 0
		for i in heaps.size():
			if heaps[i].worth > heaps[widest].worth:
				widest = i
		var h: Dictionary = heaps[widest]
		if h.worth <= 0.0:
			break
		var low := PackedInt32Array()
		var high := PackedInt32Array()
		for i: int in h.of:
			if data[i * 3 + h.axis] <= h.middle:
				low.append(i)
			else:
				high.append(i)
		heaps[widest] = _heap(data, low)
		heaps.append(_heap(data, high))
	var letters := PackedStringArray()
	letters.resize(n)
	var inks: PackedStringArray = []
	for k in heaps.size():
		if k % 3 == 0:
			inks.append("#")
		inks[-1] += heaps[k].colour
		for i: int in heaps[k].of:
			letters[i] = Picture.DIGITS[1 + k]
	while inks[-1].length() < Picture.INK_LETTERS:
		inks[-1] += heaps[-1].colour
	return ",".join(inks) + ";" + "".join(letters) + (";" + Picture.DIGITS[frame] if frame > 0 else "")


## Points `of` of picture data `data` as a heap: its mean `colour`, the channel `axis` it is widest in and that
## channel's `middle`, and what parting it is `worth` (0 for one colour).
static func _heap(data: PackedByteArray, of: PackedInt32Array) -> Dictionary:
	var least := [255, 255, 255]
	var most := [0, 0, 0]
	var sum := [0, 0, 0]
	for i in of:
		for c in 3:
			var v := data[i * 3 + c]
			sum[c] += v
			least[c] = mini(least[c], v)
			most[c] = maxi(most[c], v)
	var axis := 0
	for c in 3:
		if most[c] - least[c] > most[axis] - least[axis]:
			axis = c
	var wide: int = most[axis] - least[axis]
	var n := maxi(1, of.size())
	return {"of": of, "axis": axis, "middle": sum[axis] / n, "worth": wide * sqrt(float(of.size())) if wide > 0 else 0.0,
		"colour": "%02x%02x%02x" % [sum[0] / n, sum[1] / n, sum[2] / n]}
