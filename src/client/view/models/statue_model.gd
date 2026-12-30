extends RefCounted
## The model of a stone statue (an item with `statue`, Statues): the beast's own picture blown up into a body and cut in one
## stone, on a plinth. No beast has a model of its own, so an animal a mod brings has its statue by itself. The side view
## gives the outline, and its light and dark the relief; a pixel is as thick as it is far from the outline, as wide as the
## beast is from the front. Turned a quarter the beast would show the camera a flat face, so then it is another carving, made of
## the front and the back view (`facing`); one that lies along the ground (`statue: flat`) is the same all round.
## Antlers, wings and a tail may stand out over the plinth: they are drawn and take no cell. Props keeps one a text.

const Items := preload("res://src/shared/content/items.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Statues := preload("res://src/shared/game/people/statues.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## A cell's voxels, and how deep every plinth is.
const CELL := 8
const DEEP := 16
## Half of the thickest and the thinnest body.
const THICK := Vector2i(2, 6)
## Each stone's dark and light.
const STONES := {"grey": [Color8(74, 76, 82), Color8(176, 178, 178)], "moss": [Color8(66, 70, 66), Color8(158, 162, 150)],
	"basalt": [Color8(40, 42, 50), Color8(112, 116, 126)]}
const MOSS := [Color8(60, 88, 38), Color8(122, 148, 62)]
## How tall the block not cut yet is, on its plinth.
const BLOCK := 16
## The picture: the light of a face to the front and of one up.
const FACE := 0.76
const TOP := 1.0


## The statue item `item` is with text `text`, its plinth's corner at the origin and its face to the east; `facing` the carving
## for the quarter turns that show its face or its back.
static func cut(item: String, text: String, facing := false) -> VoxelModel:
	var is_cut := Statues.read(text)
	var long: int = Items.get_item(item).get("statue", 2) * CELL
	if is_cut.beast == "":
		return block(long / CELL)
	var out := VoxelModel.new()
	var high := Statues.plinth(is_cut.beast)
	_plinth(out, long, high, is_cut.stone)
	var spec: Dictionary = AiRules.SPECIES[is_cut.beast]
	var views: Array = [0, 1, 2].map(func(v: int) -> Image: return Statues.view_of(is_cut.beast, v))
	var at := {}
	if facing and spec.get("statue", "stands") != "flat":
		var body := _body(views[1], views[0], 0)
		_back(body, views[2])
		var wide: int = views[1].get_width()
		var side := floori((DEEP - wide) / 2.0)
		for p: Vector3i in body:
			at[Vector3i(p.z + long / 2 + 2, p.y, side + wide - 1 - p.x)] = body[p]
	else:
		var body := _body(views[0], views[1], spec.get("horn_rows", 0))
		var from := floori((long - views[0].get_width()) / 2.0)
		for p: Vector3i in body:
			at[Vector3i(p.x + from, p.y, p.z + DEEP / 2)] = body[p]
	_dress(out, at, high, is_cut.stone)
	out.foot = long
	return out


## A plinth `cells` long with a rough block on it, nothing cut of it yet: the thing's own model (tools/art/voxels/voxel_art.gd).
static func block(cells: int) -> VoxelModel:
	var out := VoxelModel.new()
	var long := cells * CELL
	_plinth(out, long, Statues.PLINTH.x, "grey")
	var at := {}
	for y in BLOCK:
		for z in range(3, DEEP - 3):
			for x in range(3, long - 3):
				var edge := int(x == 3 or x == long - 4) + int(z == 3 or z == DEEP - 4) + int(y == BLOCK - 1)
				# Its corners are knocked off, its faces hewn in rough flakes.
				if edge >= 2 and _noise(x / 2, y / 2, z / 2) < 0.6:
					continue
				at[Vector3i(x, y, z)] = 0.3 + 0.4 * _noise(x / 3, y / 3, z / 3 + 7)
	_dress(out, at, Statues.PLINTH.x, "grey")
	out.foot = long
	return out


## A plinth `long` voxels long and `high` high: a foot and a slab a voxel wider than the rest of it, a dark line under the slab.
static func _plinth(out: VoxelModel, long: int, high: int, stone: String) -> void:
	var at := {}
	for y in high:
		var i := 0 if y < 2 or y == high - 1 else 1
		var tone := 0.46 if y == high - 1 else 0.25 if y == high - 2 else 0.5 if y >= 2 else 0.42
		for x in range(i, long - i):
			for z in range(i, DEEP - i):
				if not ((x == i or x == long - 1 - i) and (z == i or z == DEEP - 1 - i)):
					at[Vector3i(x, y, z)] = tone
	_dress(out, at, 0, stone, 0.22, 0.62)


## Puts tones `at` (voxel -> 0 dark to 1 light) into `out`, `up` higher, in the colours of `stone`: a tone goes `least` +
## `share` of itself from its dark to its light, uneven by small patches; moss lies on what looks up and near the ground.
static func _dress(out: VoxelModel, at: Dictionary, up: int, stone: String, least := 0.12, share := 0.86) -> void:
	var dark: Color = STONES[stone][0]
	var light: Color = STONES[stone][1]
	var lift := Vector3i(0, up, 0)
	for p: Vector3i in at:
		var c := dark.lerp(light, clampf(least + share * at[p] + (_noise(p.x >> 1, p.y >> 1, p.z >> 1) - 0.5) * 0.1, 0.0, 1.0))
		if stone == "moss":
			if not at.has(p + Vector3i(0, 1, 0)) and _noise(floori(p.x / 4.0), p.y / 5, floori(p.z / 3.0) + 5) < 0.38:
				c = MOSS[0].lerp(MOSS[1], _noise(p.x, p.y, p.z))
			elif p.y < 4 and _noise(p.x >> 1, p.y, p.z) < 0.22:
				c = MOSS[0].lerp(MOSS[1], 0.8 * _noise(p.z, p.y, p.x))
		out.voxels[p + lift] = c


static func _noise(x: int, y: int, z: int) -> float:
	return posmod((x * 73856093) ^ (y * 19349663) ^ (z * 83492791), 997) / 997.0


## The picture's pixels: [how light each is, -1 where nothing is drawn; the dark and the light its tones go between].
static func _tones(img: Image) -> Array:
	var out := PackedFloat32Array()
	var sorted := PackedFloat32Array()
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var l := (c.r * 0.3 + c.g * 0.59 + c.b * 0.11) * 255.0 if c.a > 0.5 else -1.0
			out.append(l)
			if l >= 0.0:
				sorted.append(l)
	sorted.sort()
	var lo := sorted[sorted.size() / 12]
	return [out, lo, maxf(sorted[-maxi(1, sorted.size() / 20)], lo + 30.0)]


## The body of the beast seen as `seen`, as wide as it is in `across` (its view from a quarter turn away): voxel (x of the
## picture, y from the ground, z from the middle, the near side up) -> its tone. The first `horns` rows are two horns.
static func _body(seen: Image, across: Image, horns: int) -> Dictionary:
	var wide := seen.get_width()
	var high := seen.get_height()
	var tones := _tones(seen)
	var light: PackedFloat32Array = tones[0]
	var deep := _depths(light, wide, high)
	var half := clampi((_widest(across) - 3) / 2, THICK.x, THICK.y)
	var legs := _leg_rows(light, wide, high)
	var near := []
	var runs := []
	if legs > 0:
		var row := high - legs / 2 - 1
		runs = _runs(light, wide, row)
		# The far legs are drawn darker.
		var by_light := runs.duplicate()
		var mean := func(r: Vector2i) -> float:
			var sum := 0.0
			for x in range(r.x, r.y + 1):
				sum += light[row * wide + x]
			return sum / (r.y - r.x + 1)
		by_light.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return mean.call(a) > mean.call(b))
		near = by_light.slice(0, maxi(2, (runs.size() + 1) / 2))
	var thick := 2 if half < 4 else 3
	var out := {}
	for y in high:
		var up := high - 1 - y
		for x in wide:
			var i := y * wide + x
			if deep[i] == 0:
				continue
			var t := clampf((light[i] - tones[1]) / (tones[2] - tones[1]), 0.0, 1.0)
			if deep[i] == 1:
				# The outline is the picture's, not the stone's: it takes a little of the tone further in.
				t = maxf(t, _inner(light, deep, wide, high, x, y, tones))
			if y < horns:
				var out_by := 1 + (horns - y) / 5
				out[Vector3i(x, up, out_by)] = t
				out[Vector3i(x, up, -out_by - 1)] = t
				if y >= horns - 2:
					for z in range(-out_by - 1, out_by + 1):
						out[Vector3i(x, up, z)] = t
			elif up >= legs:
				var h := clampi(roundi(deep[i] * 1.5), 1, half)
				for z in range(-h, h):
					out[Vector3i(x, up, z)] = t
			else:
				var mine: Vector2i = runs[0]
				for r: Vector2i in runs:
					if maxi(maxi(r.x - x, x - r.y), 0) < maxi(maxi(mine.x - x, x - mine.y), 0):
						mine = r
				var is_near: bool = mine in near
				if is_near or runs.size() <= 3:
					for z in range(half - thick, half):
						out[Vector3i(x, up, z)] = t
				if not is_near or runs.size() <= 3:
					for z in range(-half, thick - half):
						out[Vector3i(x, up, z)] = t * 0.9 + 0.05
	return out


## The back view's tones on what looks back of `body`, made of the front view.
static func _back(body: Dictionary, back: Image) -> void:
	var tones := _tones(back)
	var last := {}
	for p: Vector3i in body:
		var at := Vector2i(p.x, p.y)
		last[at] = mini(last.get(at, 99), p.z)
	for at: Vector2i in last:
		var row := back.get_height() - 1 - at.y
		var l: float = tones[0][row * back.get_width() + mini(back.get_width() - 1, at.x)] if row >= 0 else -1.0
		if l >= 0.0 and body.has(Vector3i(at.x, at.y, last[at] + 1)):
			body[Vector3i(at.x, at.y, last[at])] = clampf((l - tones[1]) / (tones[2] - tones[1]), 0.2, 1.0)


## How far each pixel is from the outline (1 on it), 0 where nothing is drawn.
static func _depths(light: PackedFloat32Array, wide: int, high: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(wide * high)
	for y in high:
		for x in wide:
			if light[y * wide + x] < 0.0:
				continue
			var d := 1
			while x >= d and y >= d and x + d < wide and y + d < high:
				var i := y * wide + x
				var down := d * wide
				if light[i - d] < 0.0 or light[i + d] < 0.0 or light[i - down] < 0.0 or light[i + down] < 0.0 \
						or d < 3 and (light[i - down - d] < 0.0 or light[i - down + d] < 0.0 or light[i + down - d] < 0.0 or light[i + down + d] < 0.0):
					break
				d += 1
			out[y * wide + x] = d
	return out


static func _inner(light: PackedFloat32Array, deep: PackedInt32Array, wide: int, high: int, x: int, y: int, tones: Array) -> float:
	var sum := 0.0
	var n := 0
	for v in range(maxi(0, y - 1), mini(high, y + 2)):
		for u in range(maxi(0, x - 1), mini(wide, x + 2)):
			if deep[v * wide + u] > 1:
				sum += clampf((light[v * wide + u] - tones[1]) / (tones[2] - tones[1]), 0.0, 1.0)
				n += 1
	return sum / n * 0.3 if n > 0 else 0.2


## The widest row of picture `img`.
static func _widest(img: Image) -> int:
	var out := 1
	for y in img.get_height():
		var from := -1
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				if from < 0:
					from = x
				out = maxi(out, x - from + 1)
	return out


## The pieces row `y` is drawn in, each from Vector2i.x to .y.
static func _runs(light: PackedFloat32Array, wide: int, y: int) -> Array:
	var out := []
	var from := -1
	for x in wide + 1:
		var on := x < wide and light[y * wide + x] >= 0.0
		if on and from < 0:
			from = x
		elif not on and from >= 0:
			out.append(Vector2i(from, x - 1))
			from = -1
	return out


## How many rows from the ground up are legs: while the row is in pieces.
static func _leg_rows(light: PackedFloat32Array, wide: int, high: int) -> int:
	var legs := 0
	for y in range(high - 1, -1, -1):
		var filled := 0
		var runs := _runs(light, wide, y)
		for r: Vector2i in runs:
			filled += r.y - r.x + 1
		if (runs.size() < 2 or filled >= wide * 0.62) and high - 1 - y > 2:
			break
		legs += 1
	return legs if legs <= high / 2 else 0


## The statue from its side and above as the game shows it, a pixel a voxel, cut to what is drawn.
static func picture(item: String, text: String) -> Image:
	var m := cut(item, text)
	var lo := Vector3i.ONE * 999
	var hi := -lo
	for p: Vector3i in m.voxels:
		lo = lo.min(p)
		hi = hi.max(p)
	var img := Image.create(hi.x - lo.x + 1, hi.y - lo.y + hi.z - lo.z + 3, false, Image.FORMAT_RGBA8)
	# From the back to the front, so what stands nearer covers what is behind it.
	for z in range(lo.z, hi.z + 1):
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var p := Vector3i(x, y, z)
				if not m.voxels.has(p):
					continue
				var c: Color = m.voxels[p]
				var row := hi.y - y + z - lo.z
				if not m.voxels.has(p + Vector3i(0, 1, 0)):
					img.set_pixel(x - lo.x, row, Color(minf(c.r * TOP, 1.0), minf(c.g * TOP, 1.0), minf(c.b * TOP, 1.0)))
				if not m.voxels.has(p + Vector3i(0, 0, 1)):
					img.set_pixel(x - lo.x, row + 1, Color(c.r * FACE, c.g * FACE, c.b * FACE))
	return img
