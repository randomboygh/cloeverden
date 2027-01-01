extends RefCounted
## A living hedge (Hedges) as it is drawn: the game's own leaf sprays (TreeVolumes' clumps of a bush) laid over the faces of a
## box as high as it stands, trimmed even, in waves, in teeth, with balls or cones, or grown shaggy; a dark core behind them, a
## stem in each cell. The colours, the fall of the leaves, the bare twigs and the snow are the bush's own (tree_volume.gdshader),
## so a hedge goes through the year as the bush it is of. A cell's cards depend only on what `spec` says and are kept: a long
## hedge is made of few of them.

const TV := preload("res://src/client/world/tree_volumes.gd")
const Hedges := preload("res://src/shared/game/placed/hedges.gd")
const Items := preload("res://src/shared/content/items.gd")
const Content := preload("res://src/shared/content/content.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const TEXELS := 16.0
const W := 8.0
## Voxels between two cards (on a high hedge), how far within the cell's face they stand, how much a trimmed one's leaves turn.
const GAP := 2.7
const GAP_HIGH := 3.1
const INSET := 2.4
const MESS := 0.7
## How round the upper edges are, and those of the form "round".
const EDGE := 1.5
const ROUND := 4.0
## The waves: how long along the hedge (six cells) and how deep; the teeth: two cells high, two cells lower by this.
const WAVE := 48.0
const DEEP := 4.0
const TOOTH := 5.0
const TEETH := 4
const LOOP := 12
## The balls and the cones on the corners and the ends, and every so many cells between them.
const BALL := 5.2
const BALL_CARDS := 44
const CONE := 16.0
const EVERY := 6
## How many looks of one cell there are.
const VARIANTS := 3
## The stems of a cell in winter, with no leaves to hide between them.
const BARE_STEMS := 3
## In leaf only the stems' feet are drawn, those faces of them that begin so low (world units).
const FEET := 0.12
## How many cells' cards are kept.
const KEPT := 500
## The berries on a hedge's sprays, beside the bush's own share.
const BERRIES := 0.55
## A flower's voxels: its petals and its middle; how many of ten cells' faces have one as the bush is in full flower.
const PETALS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
const MIDDLE := Color("e8c65a")

static var _parts := {}
static var _of := {}


## What hedge `e` of the world of `things` (Placed) is drawn by on day `today`: {"kind", "leaf": the types of its bush and of its
## leaves, "form", "high", "shag", "stage" (0, 1 a bush by itself, 2 joined), "sides": how high its neighbours stand, 0 none,
## "phase": where it is along the waves, "top": whether a ball or a cone stands on it, "variant"}.
static func spec(things, e: Dictionary, today: int) -> Dictionary:
	var is_cut := Hedges.read(e)
	var age := Hedges.age(e, today)
	var stage := 2 if age >= 0.6 else 1 if age >= 0.3 else 0
	var phase := posmod(e.cell.x + e.cell.z, LOOP)
	var form: String = is_cut.form if age >= 1.0 else Hedges.FORMS[0]
	var sides := [0.0, 0.0, 0.0, 0.0]
	var joined := []
	for i in 4:
		var c: Vector3i = e.cell + Hedges.SIDES[i]
		var n: Dictionary = things.fence_at(c)
		if stage < 2 or n.is_empty() or not Hedges.is_hedge(n) or Hedges.age(n, today) < 0.6:
			continue
		joined.append(i)
		sides[i] = _level(Hedges.read(n).form if Hedges.age(n, today) >= 1.0 else "", Hedges.high(n, today), c)
	var straight: bool = joined.size() == 2 and (joined[0] + 2 == joined[1])
	var rec := Items.get_item(e.item)
	return {"kind": rec.hedge.bush, "leaf": rec.hedge.leaf if rec.hedge.leaf != "" else rec.hedge.bush, "form": form,
		"high": _level(form, Hedges.high(e, today), e.cell), "shag": Hedges.shag(e, today), "stage": stage, "sides": sides,
		"phase": phase if form == "wave" else 0, "top": form in ["balls", "cones"] and (not straight or phase % EVERY == 0),
		"variant": posmod(hash(e.cell), VARIANTS)}


## How high a hedge of `form` stands in cell `c`: its low teeth lower.
static func _level(form: String, high: float, c: Vector3i) -> float:
	return high - TOOTH * minf(1.0, high / 17.0) if form == "teeth" and posmod(c.x + c.z, TEETH) >= TEETH / 2 else high


## The type of bush `id` and whether it is drawn in 3D.
static func _type(id: String) -> int:
	if not _of.has(id) or _of[id] >= Bushes.TYPES.size() or Bushes.TYPES[_of[id]].id != id:
		_of[id] = -1
		for i in Bushes.TYPES.size():
			if Bushes.TYPES[i].id == id:
				_of[id] = i
	return _of[id] if TV.bush_looks.has(_of[id]) else -1


## Lays the hedge of `s` (spec) standing in `cell` into the surfaces of `job` (TreeVolumes.PairJob); one `in_flower` shows no
## berries.
static func lay(job, s: Dictionary, cell: Vector3i, in_flower := false) -> void:
	var type := _type(s.kind)
	var leaf := _type(s.leaf)
	if type < 0:
		return
	if leaf < 0 or not TV.bush_looks[leaf][0].parts[0].has("tone"):
		leaf = type
	var part := _part(s, type, leaf)
	var year: int = TV.bush_years[type]
	var crown := TV.crown_now(year)
	var foot := Vector3(cell.x + 0.5, cell.y, cell.z + 0.5) * WorldData.CELL
	var foot2 := Vector2(foot.x, foot.z)
	var word: int = 8 * Growth.OWN_LOOK
	var at := Transform3D(Basis.IDENTITY, foot)
	if job.quads + part.leaves.quads > TV.MAX_QUADS:
		return
	if crown:
		for k: int in [0, 2]:
			job.surfaces[k].add(part.leaves, at, Basis.IDENTITY, foot2, 0, word, year + (TV.PICKED if in_flower else 0))
		job.quads += part.leaves.quads
	elif part.has("berries"):
		job.surfaces[0].add(part.berries, at, Basis.IDENTITY, foot2, 0, word, TV.YEAR_BERRIES)
		job.quads += part.berries.quads
	# Its stems: the bush's own, as high as the hedge; bare in winter there are more of them to see.
	var looks: Array = TV.bush_looks[type]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([cell, 7])
	for i in 1 if crown else BARE_STEMS:
		var look: Dictionary = looks[(cell.x + cell.z + i) % looks.size()]
		var turned := Basis(Vector3.UP, rng.randf() * TAU)
		var wood := _feet(type, (cell.x + cell.z + i) % looks.size(), look.shade[1]) if crown else look.shade[1] as Dictionary
		var high: float = s.high / TEXELS / (look.reach.x + look.reach.y) * (1.0 if crown else rng.randf_range(0.95, 1.15))
		var off := Vector3.ZERO if crown else Vector3(rng.randf_range(-0.17, 0.17), 0.0, rng.randf_range(-0.17, 0.17))
		var t := Transform3D(turned * Basis.from_scale(Vector3(0.62 if crown else 0.75, high, 0.62 if crown else 0.75)), foot + off)
		# (The coarser copy trees throw their shadow from: behind the leaves nobody sees more.)
		for k: int in [1, 2]:
			job.surfaces[k].add(wood, t, turned, foot2, 0, word, year)
		job.quads += wood.quads
	var top: float = (s.high + (CONE if s.top else 0.0)) / TEXELS + 0.4
	job.bounds[0] = (job.bounds[0] as Vector3).min(foot - Vector3(0.5, 0.0, 0.5))
	job.bounds[1] = (job.bounds[1] as Vector3).max(foot + Vector3(0.5, top, 0.5))


## The lowest faces of the stems `wood` of look `i` of bush `type`, kept.
static func _feet(type: int, i: int, wood: Dictionary) -> Dictionary:
	var key := hash([type, i, wood.tone])
	if not _parts.has(key):
		var pos: PackedVector3Array = wood.pos
		_parts[key] = TV._part_of(wood, func(q: int) -> bool:
			return minf(minf(pos[q * 4].y, pos[q * 4 + 1].y), minf(pos[q * 4 + 2].y, pos[q * 4 + 3].y)) < FEET)
	return _parts[key]


static func _part(s: Dictionary, type: int, leaf: int) -> Dictionary:
	var key := hash([s, TV.bush_looks[type][0].parts[0].tone, TV.bush_looks[leaf][0].parts[0].tone])
	if _parts.has(key):
		return _parts[key]
	if _parts.size() >= KEPT:
		_parts.clear()
	var row: Dictionary = TV.bush_looks[type][0]
	var leafy: Dictionary = TV.bush_looks[leaf][0]
	var maker := _Maker.new(s, 0.0 if Bushes.TYPES[type].fruit == "" else float(Bushes.TYPES[type].berry_cards) * BERRIES)
	var part: Dictionary = maker.part()
	# The bush's colours, the other's drawings.
	part.tone = row.parts[0].tone
	part.tone.g = leafy.parts[0].tone.g
	# (The spheroid a card lies in the shade of, larger than the cell: else each cell's far side would be dark.)
	var reach := Vector3(s.high * 0.5 / TEXELS, (s.high * 0.8 + (12.0 if s.top else 0.0)) / TEXELS, 1.0)
	part.spheroid = TV.ranked(part, reach, fposmod(leafy.parts[0].spheroid[3], TV.RANK_UNIT), 0.0)
	_parts[key] = {"leaves": part}
	var kept := float(Bushes.TYPES[type].winter_fruit)
	if kept > 0.0:
		_parts[key].berries = TV._winter_clumps(part, kept)
	return _parts[key]


## Puts the flowers of hedge `s` in `cell` into model `m`, whose corner is at cell `from`: a share `much` of its faces' places has one.
static func flower(m: VoxelModel, s: Dictionary, cell: Vector3i, from: Vector3i, much: float, petal: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([cell, 11])
	var o := (cell - from) * int(W)
	var high := int(s.high)
	for i in 5:
		if i < 4 and s.sides[i] > 0.0:
			continue
		for n in 2 + high / 12:
			var a := rng.randi_range(1, 6)
			var b := rng.randi_range(4, maxi(4, high - 3)) if i < 4 else rng.randi_range(1, 6)
			if rng.randf() >= much:
				continue
			var way: Vector3i = Hedges.SIDES[i] if i < 4 else Vector3i.UP
			var u := Vector3i.RIGHT if way.x == 0 else Vector3i(0, 0, 1)
			var v := Vector3i.UP if i < 4 else Vector3i(0, 0, 1)
			var at := o + u * a + v * b
			if i < 4:
				at += Vector3i(7 if way.x > 0 else 0, 0, 7 if way.z > 0 else 0) + way
			else:
				at.y += high + 1
			m.set_voxel(at, MIDDLE)
			for p in PETALS:
				m.set_voxel(at + u * p.x + v * p.y, petal if p.y >= 0 else petal.darkened(0.12))


## The cards of one cell, worked out once (_part).
class _Maker:
	var s: Dictionary
	var rng := RandomNumberGenerator.new()
	var cards := []
	var berries: float
	var shag: float
	var ins := INSET
	var edge := EDGE
	var gap := GAP

	func _init(of: Dictionary, share: float) -> void:
		s = of
		rng.seed = hash(s)
		berries = share
		shag = s.shag * 0.5
		gap = GAP_HIGH if s.high > 20.0 else GAP
		if s.form == "round":
			edge = minf(ROUND, s.high * 0.4)
		if s.stage < 2:
			edge = ROUND * 0.7
			ins = INSET + (1.1 if s.stage == 0 else 0.6)

	func _top(x: float, z: float) -> float:
		if s.form == "wave":
			var deep := minf(DEEP, s.high * 0.24)
			return s.high - deep + deep * cos((s.phase * W + x + z) / WAVE * TAU)
		return s.high

	func _put(p: Vector3, n: Vector3) -> void:
		var m := rng.randi_range(0, 15)
		var j := Vector3(rng.randfn(0, 0.38), rng.randfn(0, 0.22), rng.randfn(0, 0.38)) * (MESS + shag * 0.5)
		cards.append([p, (n + Vector3.UP * 0.5 + j).normalized(), 256 * (1 + m / 8) + m % 8 + (128 if rng.randf() < berries else 0)])

	## Point `v` kept within the free ends of the cell.
	func _within(v: Vector3) -> Vector3:
		return Vector3(clampf(v.x, ins if s.sides[3] == 0.0 else 0.0, W - (ins if s.sides[1] == 0.0 else 0.0)), v.y,
			clampf(v.z, ins if s.sides[0] == 0.0 else 0.0, W - (ins if s.sides[2] == 0.0 else 0.0)))

	func _side(i: int) -> void:
		var way := Vector3(Hedges.SIDES[i])
		var along := Vector3(absf(way.z), 0.0, absf(way.x))
		var face := Vector3(4, 0, 4) + way * (4.0 - ins) - along * 4.0
		var y0: float = maxf(3.2, s.sides[i] + 0.5)
		var r := 0
		while y0 < s.high - ins * 0.6:
			var u := (0.25 if r % 2 else 0.75) * gap
			while u < W:
				var p := _within(face + along * (u + rng.randf_range(-0.8, 0.8)) + Vector3(0.0, y0 + rng.randf_range(-0.7, 0.7), 0.0))
				var t := _top(p.x, p.z)
				var over := clampf((p.y - (t - edge)) / edge, 0.0, 1.0)
				p -= way * (1.0 - sqrt(1.0 - over * over)) * edge
				if p.y < t - ins * 0.5:
					var n := (way * (1.0 - over * 0.6) + Vector3.UP * over).normalized()
					_put(p, n)
					if rng.randf() < 0.55 * shag:
						_put(p + n * rng.randf_range(1.2, 2.8) * shag, n)
				u += gap
			y0 += gap * 0.87
			r += 1

	func _over() -> void:
		var a := gap * 0.5
		var r := 0
		while a < W:
			var b := (0.25 if r % 2 else 0.75) * gap
			while b < W:
				var p := _within(Vector3(b + rng.randf_range(-0.6, 0.6), 0.0, a + rng.randf_range(-0.6, 0.6)))
				# Lower at the edges the more they are rounded.
				var out := 0.0
				for i in 4:
					if s.sides[i] == 0.0:
						out = maxf(out, (p - Vector3(4, 0, 4)).dot(Vector3(Hedges.SIDES[i])) - (4.0 - edge))
				p.y = _top(p.x, p.z) - ins - (edge - sqrt(maxf(0.0, edge * edge - out * out)) if out > 0.0 else 0.0) * 0.6
				_put(p, Vector3.UP)
				if rng.randf() < 0.7 * shag:
					_put(p + Vector3.UP * rng.randf_range(1.5, 5.0) * shag, Vector3(rng.randfn(0, 0.4), 1.0, rng.randfn(0, 0.4)))
				b += gap
			a += gap * 0.87
			r += 1

	func _ball() -> void:
		for i in BALL_CARDS:
			var y := 1.0 - 2.0 * (i + 0.5) / BALL_CARDS
			if y < -0.75:
				continue
			var n := Vector3(cos(i * 2.399) * sqrt(1.0 - y * y), y, sin(i * 2.399) * sqrt(1.0 - y * y))
			_put(Vector3(4, s.high + BALL - 1.0, 4) + n * (BALL - 1.2 + rng.randf_range(0.0, 2.0) * shag), n)

	func _cone() -> void:
		for i in BALL_CARDS:
			# As many on each of its bands as it is wide there.
			var up := 1.0 - sqrt((i + 0.5) / BALL_CARDS)
			var n := Vector3(cos(i * 2.399), 0.42, sin(i * 2.399)).normalized()
			var wide := (BALL - 0.8) * (1.0 - up) + rng.randf_range(0.0, 1.6) * shag
			_put(Vector3(4.0 + cos(i * 2.399) * wide, s.high - 1.5 + up * CONE, 4.0 + sin(i * 2.399) * wide), n)

	func part() -> Dictionary:
		for i in 4:
			if s.sides[i] < s.high - 1.0:
				_side(i)
		_over()
		if s.top:
			if s.form == "balls":
				_ball()
			else:
				_cone()
		cards.sort_custom(func(p: Array, q: Array) -> bool: return p[0].y > q[0].y)
		var out := {"quads": 0, "pos": PackedVector3Array(), "nrm": PackedVector3Array(), "uv": PackedVector2Array(), "custom": PackedFloat32Array()}
		var corners: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		var mid := Vector3(4, 0, 4)
		for c: Array in cards:
			var own := rng.randf()
			for i in 4:
				out.pos.append((c[0] - mid) / TEXELS)
				out.nrm.append(c[1])
				out.uv.append(corners[i])
				out.custom.append_array(PackedFloat32Array([8.0 * c[2], 0.15, own, c[0].y / TEXELS]))
			out.quads += 1
		_core(out, mid)
		return out

	## The dark inside behind the leaves.
	func _core(out: Dictionary, mid: Vector3) -> void:
		var i0 := ins + 2.2
		var lo := Vector3(i0 if s.sides[3] == 0.0 else 0.0, 2.5, i0 if s.sides[0] == 0.0 else 0.0)
		var hi := Vector3(W - (i0 if s.sides[1] == 0.0 else 0.0), minf(_top(0, 4), _top(W, 4)) - i0 - edge * 0.3, W - (i0 if s.sides[2] == 0.0 else 0.0))
		if hi.y <= lo.y:
			return
		var a := Vector3(lo.x, hi.y, lo.z)
		var b := Vector3(hi.x, hi.y, lo.z)
		var c := hi
		var d := Vector3(lo.x, hi.y, hi.z)
		var down := Vector3(0.0, hi.y - lo.y, 0.0)
		var faces := [[Vector3.UP, a, b, c, d]]
		var rims := [[a, b], [b, c], [d, c], [a, d]]
		for i in 4:
			if s.sides[i] < s.high - 1.0:
				faces.append([Vector3(Hedges.SIDES[i]), rims[i][0], rims[i][1], rims[i][1] - down, rims[i][0] - down])
		for f: Array in faces:
			for k in range(1, 5):
				out.pos.append((f[k] - mid) / TEXELS)
				out.nrm.append(f[0])
				out.uv.append(Vector2.ZERO)
				out.custom.append_array(PackedFloat32Array([2.0, 0.0, 0.0, f[k].y / TEXELS]))
			out.quads += 1


## A picture of a length of hedge `item` trimmed to `form` and height `high` (of Hedges.HEIGHTS), as the window of its forms shows
## it (HedgeWindow): seen from before and above, in the tones of its bush's leaves.
static func picture(item: String, form: String, high: int) -> Image:
	const WIDE := 56
	const TALL := 54
	const DEPTH := 7.0
	var img := Image.create_empty(WIDE, TALL, false, Image.FORMAT_RGBA8)
	var tones := _tones(Items.get_item(item).hedge.bush)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var full: float = Hedges.HEIGHTS[high]
	for x in range(3, WIDE - 3):
		var top := full
		if form == "teeth" and (x - 3) / 8 % 4 >= 2:
			top -= TOOTH * minf(1.0, full / 17.0)
		elif form == "wave":
			top += minf(DEEP, full * 0.24) * (cos((x - WIDE / 2) / 24.0 * TAU) - 1.0)
		var out := maxf(0.0, absf(x - (WIDE - 1) / 2.0) - (WIDE / 2 - 3 - ROUND))
		var bow := (ROUND - sqrt(maxf(0.0, ROUND * ROUND - out * out))) * (1.0 if form == "round" else 0.35)
		top -= bow
		var away := x - 10.0 if x < WIDE / 2 else x - (WIDE - 11.0)
		for y in range(0, TALL):
			# How the light falls there: the front in half shade, the top in the light, the left end dark.
			var light := -1.0
			if y < top:
				light = 2.3 + 0.8 * y / full - maxf(0.0, 6.0 - x) * 0.35
			elif y < top + DEPTH - bow:
				light = 4.3
			var over := y - (top + DEPTH * 0.5)
			if form == "balls" and Vector2(away, over - BALL + 1.0).length() < BALL:
				light = 3.2 + (away * 0.12 + (over - BALL + 1.0) * 0.32)
			elif form == "cones" and over >= 0.0 and absf(away) < BALL * (1.0 - over / CONE):
				light = 3.4 + away * 0.35
			if light < 0.0:
				continue
			light += 0.8 + rng.randf_range(-1.0, 1.0)
			img.set_pixel(x, TALL - 2 - y, tones[clampi(roundi(light), 0, tones.size() - 1)])
	return img


## The tones of the leaves of bush `id`, dark to light, as its drawing has them.
static func _tones(id: String) -> Array[Color]:
	var out: Array[Color] = []
	var type := Bushes.index(id)
	var data: Variant = Content.parsed(Content.asset(Bushes.TYPES[type], str(Bushes.TYPES[type].volume))) if type >= 0 and str(Bushes.TYPES[type].volume) != "" else null
	if data is Dictionary and data.get("ramp") is Array and data.ramp.size() >= 7:
		for i in 7:
			out.append(Color(str(data.ramp[i])))
	else:
		out.assign([Color("1e3a24"), Color("2b4c33"), Color("46703f"), Color("5c8450"), Color("74985a"), Color("8cac68"), Color("a8c486")])
	return out
