extends RefCounted
## The mountains, the lakes and the islands of a generated land as whole things (decision 413, queue 2аг item 9;
## docs/systems/territory/place-names.md): which one a column lies in, how far it goes and where its middle is. The generator
## knows only columns, so a form is flooded over points STEP cells apart: a mountain is the ground from HIGH levels over the
## sea on, a lake what the generator calls one, an island land with the sea or the mouths of rivers all round it. The land's columns are laid out a
## tile at a time and the flood goes on over many calls (`step`), so nothing of it takes a frame. Only the generated land
## counts: a pond dug or a hill heaped up is no form. The same form found from any of its points is the same: its middle is.

const WorldGen := preload("res://src/shared/world/world_gen.gd")

const KINDS := ["mountain", "lake", "island"]
## Cells between two points of the flood (WorldGen.LATTICE), and points along a side of a tile.
const STEP := 4
const TILE := 4
## Levels over the sea the ground of a mountain begins at: over the plains' hills, under the lowest mesa.
const HIGH := 9
## The points a form has at least and at most, by KINDS; land larger than an island may be is the mainland.
const LEAST := [16, 12, 12]
const MOST := [8000, 8000, 4000]
## Forms, tiles and points known to lie in none, kept at most.
const FORMS_KEPT := 24
const TILES_KEPT := 4096
const NONE_KEPT := 40000
## The points of a look or a flood gone through between two looks at the clock.
const BATCH := 32

## A form found: its kind (KINDS), its middle (a column in it), its highest ground (a level), how many cells it is wide, and
## its points: `from` the first point of their rectangle, `across` points a row, `bits` a bit a point.
class Form:
	extends RefCounted
	var kind := ""
	var cell := Vector2i.ZERO
	var top := 0
	var wide := 0
	var from := Vector2i.ZERO
	var across := 0
	var bits := PackedByteArray()

	func has(c: Vector2i) -> bool:
		return Form.covers(from, across, bits, c)

	## Whether column `c` lies in the points `bits` of a rectangle (the same for the client's copy).
	static func covers(first: Vector2i, row: int, points: PackedByteArray, c: Vector2i) -> bool:
		var p := Vector2i(floori(c.x / float(STEP)), floori(c.y / float(STEP))) - first
		if p.x < 0 or p.y < 0 or p.x >= row:
			return false
		var i := p.y * row + p.x
		return i >> 3 < points.size() and points[i >> 3] >> (i & 7) & 1 == 1


var gen
## Tile -> its points: a bit of KINDS each, and their heights.
var _tiles := {}
## The tiles asked for by `find` and not laid out yet.
var _wanted: Array[Vector2i] = []
## By KINDS: point -> the Form it lies in, or null for none.
var _of: Array[Dictionary] = [{}, {}, {}]
var _forms: Array[Form] = []
## The floods waiting, [kind index, point] each; the first runs: its points in order, those seen, how far it is.
var _floods: Array = []
var _points: Array[Vector2i] = []
var _seen := {}
var _at := 0
var _top := 0


func _init(g) -> void:
	gen = g


static func point(c: Vector2i) -> Vector2i:
	return Vector2i(floori(c.x / float(STEP)), floori(c.y / float(STEP)))


## The form of kind `k` (an index of KINDS) column `c` lies in: a Form, null for none, or false while it is not known yet
## (it is looked for by `step` from now on).
func find(k: int, c: Vector2i) -> Variant:
	var p := point(c)
	if _of[k].has(p):
		return _of[k][p]
	var bits := _bits(p)
	if bits < 0:
		_want(_tile_of(p))
		return false
	if bits >> k & 1 == 0:
		return null
	if not _floods.has([k, p]):
		_floods.append([k, p])
	return false


## The lake column `c` lies in or by, at most `near` points off, as `find`.
func find_lake(c: Vector2i, near: int) -> Variant:
	var p := point(c)
	var known := true
	for r in near + 1:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var f: Variant = find(1, (p + Vector2i(dx, dz)) * STEP)
				if f is Form:
					return f
				known = known and f == null
	return null if known else false


## Goes on with what is looked for, for about `us` microseconds, at least a tile laid out; whether anything is left.
func step(us: int) -> bool:
	var until := Time.get_ticks_usec() + us
	while not (_wanted.is_empty() and _floods.is_empty()):
		if not _wanted.is_empty():
			_lay(_wanted.pop_back())
		else:
			_flood()
		if Time.get_ticks_usec() >= until:
			break
	return not (_wanted.is_empty() and _floods.is_empty())


func _want(t: Vector2i) -> void:
	if not _wanted.has(t):
		_wanted.append(t)


static func _tile_of(p: Vector2i) -> Vector2i:
	return Vector2i(floori(p.x / float(TILE)), floori(p.y / float(TILE)))


## The kinds point `p` may belong to, a bit each; -1 while its tile is not laid out.
func _bits(p: Vector2i) -> int:
	var t := _tile_of(p)
	if not _tiles.has(t):
		return -1
	return _tiles[t][0][(p.y - t.y * TILE) * TILE + p.x - t.x * TILE]


func _lay(t: Vector2i) -> void:
	if _tiles.has(t):
		return
	if _tiles.size() >= TILES_KEPT:
		_tiles.clear()
	var lay: Dictionary = gen.lay_out_apart(t.x * TILE * STEP, t.y * TILE * STEP, TILE, TILE, STEP)
	var out := PackedByteArray()
	out.resize(TILE * TILE)
	for j in out.size():
		var lake: bool = lay.feature[j] == WorldGen.LAKE
		var b := 2 if lake else 0
		if not lake and lay.heights[j] >= gen.sea + HIGH:
			b |= 1
		if lake or lay.feature[j] != WorldGen.OCEAN and lay.heights[j] >= gen.sea:
			b |= 4
		out[j] = b
	_tiles[t] = [out, lay.heights]


## A batch of the first flood's points; waits for a tile where it comes to one not laid out.
func _flood() -> void:
	var k: int = _floods[0][0]
	if _points.is_empty():
		if _of[k].has(_floods[0][1]):
			_floods.pop_front()
			return
		_points.append(_floods[0][1])
		_seen[_floods[0][1]] = true
	for n in BATCH:
		if _at == _points.size() or _points.size() > MOST[k]:
			_end(k)
			return
		var p := _points[_at]
		if _bits(p) < 0:
			_want(_tile_of(p))
			return
		var next: Array[Vector2i] = [p + Vector2i.RIGHT, p + Vector2i.LEFT, p + Vector2i.DOWN, p + Vector2i.UP]
		for q in next:
			if not _seen.has(q) and _bits(q) < 0:
				_want(_tile_of(q))
		if not _wanted.is_empty():
			return
		for q in next:
			if not _seen.has(q) and _bits(q) >> k & 1 == 1:
				_seen[q] = true
				_points.append(q)
		var t := _tile_of(p)
		_top = maxi(_top, _tiles[t][1][(p.y - t.y * TILE) * TILE + p.x - t.x * TILE])
		_at += 1


func _end(k: int) -> void:
	var form: Form = null
	if _points.size() >= LEAST[k] and _points.size() <= MOST[k]:
		form = _form(k)
		_forms.append(form)
		if _forms.size() > FORMS_KEPT:
			_forget(_forms.pop_front())
	elif _of[k].size() > NONE_KEPT:
		_of[k].clear()
		_forms = _forms.filter(func(f: Form) -> bool: return f.kind != KINDS[k])
	for p in _points:
		_of[k][p] = form
	_points.clear()
	_seen.clear()
	_at = 0
	_top = 0
	_floods.pop_front()


func _forget(form: Form) -> void:
	var of := _of[KINDS.find(form.kind)]
	for i in form.bits.size() * 8:
		if form.bits[i >> 3] >> (i & 7) & 1 == 1:
			of.erase(form.from + Vector2i(i % form.across, i / form.across))


## The form made of the flood's points: its middle is the point of it nearest the middle of them all, the first by rows of
## those as near, so it does not hang on where the flood began.
func _form(k: int) -> Form:
	var form := Form.new()
	form.kind = KINDS[k]
	var lo := _points[0]
	var hi := lo
	var sum := Vector2i.ZERO
	for p in _points:
		lo = lo.min(p)
		hi = hi.max(p)
		sum += p
	form.top = _top
	form.from = lo
	form.across = hi.x - lo.x + 1
	form.wide = form.across * STEP
	form.bits.resize((form.across * (hi.y - lo.y + 1) + 7) / 8)
	var n := _points.size()
	var best := Vector2i.ZERO
	var least := -1
	for p in _points:
		var i := (p.y - lo.y) * form.across + p.x - lo.x
		form.bits[i >> 3] |= 1 << (i & 7)
		# In whole numbers (n times the way), so that no rounding tells two floods apart.
		var d := p * n - sum
		var far := d.x * d.x + d.y * d.y
		if least < 0 or far < least or far == least and (p.y < best.y or p.y == best.y and p.x < best.x):
			least = far
			best = p
	form.cell = best * STEP
	return form
