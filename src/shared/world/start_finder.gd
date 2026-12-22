extends RefCounted
## Looks for the start of a world in the biome its host chose («Старт» of «New world», the world setting
## `start`: Biomes.start_of), a little at a time (`step`). Without a choice the start is a meadow's, found
## by WorldGen.seek_spawn as ever.
##
## The search goes round the world's middle in rings of columns STEP cells apart, out to the start
## record's `seek_reach` (Starts.START). The climate of a ring's columns is read first from the slow
## noises alone (_climate, a twentieth of the layout's time), and only the columns whose climate the
## biome may have are laid out. By each column of the biome a spot is picked (_pick): dry gentle land
## with the most of the biome round it. What lies near the spot is read (StartLook), and it is the
## start if fresh water, trees and food are near enough (`near_water`, `near_trees`, `near_food`);
## else the search goes on, so the nearest good place is found. A spot with less than `near_share` of
## the biome round it is put by: a biome of narrow strips or patches (a swamp, a beach) may have
## none with more, so once TRIES of them are put by the best of them that has what a start needs is
## taken. None by the end: `found` stays false, the world starts on a meadow and the window says so.

const Biomes := preload("res://src/shared/content/biomes.gd")
const StartLook := preload("res://src/shared/world/start_look.gd")
const Starts := preload("res://src/shared/content/starts.gd")

## Cells between the columns of a ring.
const STEP := 64
## Columns of a ring laid out at once.
const PART := 16
## How far off the climate's windows the first reading may be: the height cools a column, water
## wets it and the edges fray (LandCover._cover_row).
const COOLER := 0.03
const WARMER := 0.07
const DRIER := 0.03
const WETTER := 0.13
## A place that was looked at and refused: none within so many cells of it is looked at any more.
const REFUSED := 128
## The spot is picked among the columns SPAN cells apart up to WANDER of them from the one met, the
## land up to CALM of them round it judged.
const SPAN := 16
const WANDER := 4
const CALM := 4
const SIDE := 2 * (WANDER + CALM) + 1
## The heights over the sea a start may have, and the cells it keeps from a river.
const LOW := 1
const HIGH := 14
const RIVER_OFF := 12.0
## The spots with less than `near_share` of the biome round them that are put by before the best of them are looked at.
const TRIES := 5

## The world's generator, set only while a step goes on (it holds the finder).
var gen
## The biome looked for (an index of Biomes).
var biome := -1
var done := false
var found := false
## The start: the cell to stand in, by the layout.
var at := Vector3i.ZERO
## What lies near the start found, or near the spot judged now.
var look: StartLook = null
## The share of the biome in the dry land round the spot.
var share := 0.0
## The spots put by, [share, at, place] each, the best last once they are looked at (`_last`).
var _by: Array[Array] = []
var _last := false
var _rule: Dictionary
var _ring := 0
var _side := 0
## Parts of the ring whose climate may be the biome's.
var _parts: Array[Rect2i] = []
## The columns of the biome met on the ring, the farthest from the world's middle first.
var _places: Array[Vector2i] = []
var _refused: Array[Vector2i] = []
## The place looked at and its land's rows.
var _place := Vector2i.ZERO
var _rows: Array[Dictionary] = []
## For the tools: columns laid out on the rings, places looked at, why they were refused.
var laid := 0
var looked := 0
var why := {}


func _init(b: int) -> void:
	biome = b
	_rule = Starts.START


## Goes on over the land of generator `g` for `budget_us` microseconds (-1: to the end); true once done.
func step(g, budget_us: int) -> bool:
	gen = g
	var t0 := Time.get_ticks_usec()
	while not done:
		_go_on()
		if budget_us >= 0 and Time.get_ticks_usec() - t0 >= budget_us:
			break
	gen = null
	return done


func _go_on() -> void:
	if look != null:
		if look.step(gen):
			_judge()
	elif _last:
		if _by.is_empty():
			_last = false
			done = _ring * STEP > int(_rule.seek_reach) and _parts.is_empty() and _places.is_empty()
		else:
			var spot: Array = _by.pop_back()
			share = spot[0]
			at = spot[1]
			_place = spot[2]
			look = StartLook.new(Vector2i(at.x, at.z))
	elif not _rows.is_empty():
		_rows.append(_row(_rows.size()))
		if _rows.size() == SIDE:
			_pick()
	elif not _parts.is_empty():
		_lay_part(_parts.pop_back())
		if _parts.is_empty():
			_places.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.length_squared() > b.length_squared())
	elif not _places.is_empty():
		_place = _places.pop_back()
		for q in _refused:
			if maxi(absi(_place.x - q.x), absi(_place.y - q.y)) < REFUSED:
				return
		looked += 1
		_rows.append(_row(0))
	elif _ring * STEP > int(_rule.seek_reach):
		_look_at_best()
	else:
		_climate(_side_of(_ring, _side))
		_side += 1
		if _side > 3 or _ring == 0:
			_side = 0
			_ring += 1


## Side `s` of ring `r` as its first column and how many lie across and down, STEP cells apart.
static func _side_of(r: int, s: int) -> Rect2i:
	var a := r * STEP
	match s:
		0:
			return Rect2i(-a, -a, 2 * r + 1, 1)
		1:
			return Rect2i(-a, a, 2 * r + 1, 1)
		2:
			return Rect2i(-a, -a + STEP, 1, 2 * r - 1)
	return Rect2i(a, -a + STEP, 1, 2 * r - 1)


## Reads the climate of a side of the ring from its slow noises and keeps the parts of it where the
## biome may be (_parts).
func _climate(side: Rect2i) -> void:
	var may := PackedByteArray()
	may.resize(side.size.x * side.size.y)
	may.fill(1)
	if gen.zone_grid >= 0:
		var rec: Dictionary = Biomes.of(biome)
		var lay := {"x0": side.position.x, "z0": side.position.y, "w": side.size.x, "h": side.size.y, "step": STEP, "grids": []}
		if rec.where == "volcanic":
			gen._sample(lay, gen.volcano_grid)
			var from: int = gen._byte(rec.region_from) - 8
			var region: PackedByteArray = lay.grids[0]
			for j in may.size():
				may[j] = int(region[j] >= from)
		else:
			_climate_fits(lay, rec, may)
	# Runs of such columns, a gap of a column or two laid out with them.
	var i := 0
	while i < may.size():
		if may[i] == 0:
			i += 1
			continue
		var last := i
		for to in range(i + 1, mini(i + PART, may.size())):
			if may[to] != 0:
				last = to
			elif to - last > 2:
				break
		var n := last - i + 1
		if side.size.y == 1:
			_parts.append(Rect2i(side.position.x + i * STEP, side.position.y, n, 1))
		else:
			_parts.append(Rect2i(side.position.x, side.position.y + i * STEP, 1, n))
		i = last + 1


func _climate_fits(lay: Dictionary, rec: Dictionary, may: PackedByteArray) -> void:
	for k in [gen.zone_grid, 12, 13]:
		gen._sample(lay, k)
	var dry: bool = gen.settings.get("drylands", 0) >= 1 and rec.where == "climate"
	var warmth: Array = rec.dry_w if dry else rec.warmth
	var moisture: Array = rec.dry_m if dry else rec.moisture
	var warm_from: float = warmth[0] - COOLER
	var warm_to: float = warmth[1] + WARMER
	var moist_from: float = moisture[0] - DRIER
	var moist_to: float = moisture[1] + WETTER
	var moist: PackedByteArray = lay.grids[2]
	var w: int = lay.w
	for row in int(lay.h):
		var temp: PackedByteArray = gen._zoned(lay.grids[0], lay.grids[1], row * w, w)
		for j in range(row * w, row * w + w):
			var t: float = 0.5 + (temp[j] / 255.0 - 0.5) * 1.6
			var m: float = moist[j] / 255.0 * 0.6 + 0.4
			may[j] = int(t >= warm_from and t <= warm_to and m >= moist_from and m <= moist_to)


## Lays out a part of the ring and keeps its columns of the biome.
func _lay_part(part: Rect2i) -> void:
	var lay: Dictionary = gen.lay_out_apart(part.position.x, part.position.y, part.size.x, part.size.y, STEP)
	var count := part.size.x * part.size.y
	laid += count
	for j in count:
		# A column of rough land leaves no calm spot within WANDER of it (_pick), as CALM is no less.
		if lay.biome[j] == biome and lay.water[j] < 0 and not _is_rough(lay, j):
			_places.append(part.position + Vector2i(j % part.size.x, j / part.size.x) * STEP)


## Whether column `j` of a layout is of the mountains, a plateau, a gorge, a mesa or a volcano's cone.
func _is_rough(lay: Dictionary, j: int) -> bool:
	return lay.kind[j] == gen.MOUNTAIN or lay.kind[j] == gen.HIGHLAND or lay.cut[j] != 0


## Row `i` of the land round the place.
func _row(i: int) -> Dictionary:
	var off := (WANDER + CALM) * SPAN
	return gen.lay_out_apart(_place.x - off, _place.y - off + i * SPAN, SIDE, 1, SPAN)


## Picks the spot by the place: dry gentle land of the biome, the nearest to the place with the most of the biome round it.
func _pick() -> void:
	# Sums over the rows and columns before, so a square's count is four of them.
	var wide := SIDE + 1
	var own := PackedInt32Array()
	var dry := PackedInt32Array()
	var rough := PackedInt32Array()
	for sums: PackedInt32Array in [own, dry, rough]:
		sums.resize(wide * wide)
	var spots := PackedByteArray()
	spots.resize(SIDE * SIDE)
	for z in SIDE:
		var row := _rows[z]
		for x in SIDE:
			var is_dry: bool = row.water[x] < 0
			var is_own: bool = is_dry and row.biome[x] == biome
			var is_rough := _is_rough(row, x)
			var c := (z + 1) * wide + x + 1
			own[c] = own[c - 1] + own[c - wide] - own[c - wide - 1] + int(is_own)
			dry[c] = dry[c - 1] + dry[c - wide] - dry[c - wide - 1] + int(is_dry)
			rough[c] = rough[c - 1] + rough[c - wide] - rough[c - wide - 1] + int(is_rough)
			var h: int = row.heights[x] - gen.sea
			if is_own and not is_rough and h >= LOW and h <= HIGH and row.river[x] >= RIVER_OFF and row.flags[x] & (gen.SHEER_TOP | gen.ENTRANCE) == 0:
				spots[z * SIDE + x] = 1
	var best := -INF
	var spot := Vector2i.ZERO
	var refusal := "no spot"
	for z in range(CALM, CALM + 2 * WANDER + 1):
		for x in range(CALM, CALM + 2 * WANDER + 1):
			if spots[z * SIDE + x] == 0:
				continue
			if _count(rough, x, z) > 0:
				if refusal != "":
					refusal = "rough"
				continue
			refusal = ""
			var s := _count(own, x, z) / float(_count(dry, x, z))
			var score := s - 0.02 * maxi(absi(x - CALM - WANDER), absi(z - CALM - WANDER))
			if score > best:
				best = score
				share = s
				spot = Vector2i(x, z)
	if refusal != "":
		_refuse(refusal)
		return
	var off := (WANDER + CALM) * SPAN
	var column := _place - Vector2i(off, off) + spot * SPAN
	at = Vector3i(column.x, _rows[spot.y].heights[spot.x] + 1, column.y)
	if share >= float(_rule.near_share):
		_rows.clear()
		look = StartLook.new(column)
		return
	_by.append([share, at, _place])
	_refuse("share")
	if _by.size() >= TRIES:
		_look_at_best()


## The count of sums `sums` in the square of CALM columns round column x, z.
static func _count(sums: PackedInt32Array, x: int, z: int) -> int:
	var wide := SIDE + 1
	var a := (z - CALM) * wide + x - CALM
	var b := (z + CALM + 1) * wide + x - CALM
	var s := 2 * CALM + 1
	return sums[b + s] - sums[b] - sums[a + s] + sums[a]


## Whether what lies near the spot is enough for a start.
func _judge() -> void:
	if look.water > float(_rule.near_water):
		_refuse("water")
	elif look.trees < float(_rule.near_trees):
		_refuse("trees")
	elif look.plants < float(_rule.near_food):
		_refuse("food")
	else:
		found = true
		done = true


## Goes over the spots put by, the best first, before the rings go on.
func _look_at_best() -> void:
	_last = true
	_by.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


func _refuse(because: String) -> void:
	why[because] = why.get(because, 0) + 1
	_refused.append(_place)
	_rows.clear()
	look = null
