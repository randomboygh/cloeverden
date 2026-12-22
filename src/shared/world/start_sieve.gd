extends RefCounted
## Tells from the slow noises of a world alone (its zones, warmth and moisture: a twentieth of a layout's time) whether
## a row of columns may have climate biomes a start is looked for in, so that the search (WorldGen.seek_spawn) lays
## out only such rows. It never refuses a column the layout gives one of them: round the climate of the noises it
## looks over all the climates the height, the water near and the frayed edges can make of it (LandCover._cover_row).
## The biomes' windows cut the plane of warmth and moisture into cells, each of one biome (Biomes.pick); a cell is
## asked once.

const Biomes := preload("res://src/shared/content/biomes.gd")

## The edges of the windows, ascending: warmth and moisture.
var _warmth := PackedFloat64Array()
var _moisture := PackedFloat64Array()
## The cells between them, a row a step of moisture: 0 not asked yet, 1 no biome looked for, 2 one of them.
var _cells := PackedByteArray()
## Whether biome `b` (an index of Biomes) is looked for.
var _wanted: Callable
## Whether the world picks by the windows dry_warmth and dry_moisture (its setting drylands).
var _dry := false
## How far under the noises' climate the layout's may be: the warmth by the height, the moisture by the water near.
var _cooler := 0.0
var _drier := 0.0
var _fray := 0.0


## For the biomes `wanted` says, on land of generator `gen` at most `high` levels over the sea.
func _init(gen, wanted: Callable, high: int) -> void:
	_wanted = wanted
	_dry = gen.settings.get("drylands", 0) >= 1
	# The numbers of LandCover._cover_row (a ravine is cut after the biome is picked).
	_cooler = (high + gen.ravine_depth) * (0.003 if gen.zone_grid >= 0 else 0.006)
	_drier = 5.0 * (gen.wet_fade_wide if gen.settings.get("landscape", 0) >= 1 else 0.04)
	_fray = gen.edge_fray if gen.edge_grid >= 0 else 0.0
	var t := {0.0: true, 1.0: true}
	var m := {0.0: true, 1.0: true}
	for b: int in Biomes.CLIMATE:
		var r := Biomes.of(b)
		for v: float in (r.dry_w if _dry else r.warmth):
			t[v] = true
		for v: float in (r.dry_m if _dry else r.moisture):
			m[v] = true
	_warmth = PackedFloat64Array(t.keys())
	_warmth.sort()
	_moisture = PackedFloat64Array(m.keys())
	_moisture.sort()
	_cells.resize((_warmth.size() - 1) * (_moisture.size() - 1))


## Whether a column of the `w` by `h` from x, z on, `step` cells apart, may be of a biome looked for.
func may(gen, x: int, z: int, w: int, h: int, step: int) -> bool:
	var lay := {"x0": x, "z0": z, "w": w, "h": h, "step": step, "grids": []}
	gen._sample(lay, 12)
	gen._sample(lay, 13)
	var temp: PackedByteArray = lay.grids[0]
	if gen.zone_grid >= 0:
		gen._sample(lay, gen.zone_grid)
		temp = gen._zoned(lay.grids[2], temp, 0, w * h)
	var moist: PackedByteArray = lay.grids[1]
	var t0 := 255
	var t1 := 0
	var m0 := 255
	var m1 := 0
	for j in w * h:
		t0 = mini(t0, temp[j])
		t1 = maxi(t1, temp[j])
		m0 = mini(m0, moist[j])
		m1 = maxi(m1, moist[j])
	return _may_be(clampf(0.5 + (t0 / 255.0 - 0.5) * 1.6, 0.0, 1.0) - _cooler - _fray, clampf(0.5 + (t1 / 255.0 - 0.5) * 1.6, 0.0, 1.0) + _fray,
		m0 / 255.0 * 0.6 + 0.4 - _drier - _fray, m1 / 255.0 * 0.6 + 0.4 + _fray)


## Whether a biome looked for has some of the climates from `t0` to `t1` and from `m0` to `m1`.
func _may_be(t0: float, t1: float, m0: float, m1: float) -> bool:
	if _dry:
		t0 = clampf(t0, 0.0, 1.0)
		t1 = clampf(t1, 0.0, 1.0)
	var wide := _warmth.size() - 1
	for k in _moisture.size() - 1:
		if _moisture[k + 1] < m0 or _moisture[k] > m1:
			continue
		for i in wide:
			if _warmth[i + 1] < t0 or _warmth[i] > t1:
				continue
			if _cells[k * wide + i] == 0:
				var b := Biomes.pick((_warmth[i] + _warmth[i + 1]) / 2.0, (_moisture[k] + _moisture[k + 1]) / 2.0, _dry)
				_cells[k * wide + i] = 2 if _wanted.call(b) or _wanted.call(Biomes.by_water(b)) else 1
			if _cells[k * wide + i] == 2:
				return true
	return false
