extends RefCounted
## The way the player walked lately (backlog 2к item 2): the columns they passed through in the last KEEP seconds
## of play, of which the maps draw the last minute as a dotted line, or, with a compass in the bag, as much as it
## keeps (its `compass_trail`) as a thin line, fading with age (Minimap.draw_trail), so that the way home can be
## walked back. A point is taken every STEP cells; a point in line with the two before it
## moves the last one on instead of adding one (a straight walk is a single piece of line). A jump farther than
## JUMP cells (a respawn, a move by the playtest page) starts a new piece. Kept in the player's save
## (SaveGame.track), like the markers.

## Seconds of play the trail reaches back.
const KEEP := 1800.0
## Cells between two points of the trail.
const STEP := 4
## Cells between two looks farther than this start a new piece of the trail.
const JUMP := 24
## How far (cells) a point may stand off the line from the point before the last to the new one for the last
## point to move on, and the longest a piece of line becomes so.
const BEND := 1.0
const LONGEST := 96.0
## The most points kept (the oldest go first).
const MOST := 3000

## The points, oldest first: their columns (the middles of the cells), the seconds of play they were reached at
## (played), and whether a new piece starts at each.
var cells := PackedVector2Array()
var times := PackedFloat32Array()
var starts := PackedByteArray()
## The map's pixels (Minimap.STEP cells a side) the line from the point before to each point runs through (Bresenham,
## the pixel of the point before left out; a piece's first point has its own pixel), each as the two ends of a line one
## pixel long across its middle (drawn with Canvas.draw_multiline as a square of a map pixel, as the ground is), and
## only those of the dashes (DASH: pixels drawn, left out, counted along from the trail's start, `along`, so the dashes
## stay put as the trail grows and its old end goes).
var pixels: Array[PackedVector2Array] = []
var dashed: Array[PackedVector2Array] = []
var along := PackedInt32Array()
const MAP_STEP := 2
var dash := [2, 2]
## Seconds of play counted by walk.
var played := 0.0
## A point was added, moved, or the old ones dropped.
signal changed


## Called as the player moves (Hud, every few frames): `delta` seconds of play went by and the player stands in
## column `cell`.
func walk(delta: float, cell: Vector2i) -> void:
	played += delta
	var at := Vector2(cell) + Vector2(0.5, 0.5)
	var n := cells.size()
	var moved := false
	if n == 0:
		_add(at, true)
		moved = true
	else:
		var last := cells[n - 1]
		var d := last.distance_to(at)
		if d > JUMP:
			_add(at, true)
			moved = true
		elif d >= STEP:
			if n >= 2 and starts[n - 1] == 0 and _in_line(cells[n - 2], last, at):
				cells[n - 1] = at
				times[n - 1] = played
				_raster(n - 1)
			else:
				_add(at, false)
			moved = true
	if _drop_old() or moved:
		changed.emit()


## Whether `b` stands within BEND of the line from `a` to `c` and that line is no longer than LONGEST.
static func _in_line(a: Vector2, b: Vector2, c: Vector2) -> bool:
	var ac := c - a
	var length := ac.length()
	if length > LONGEST or length < 0.001:
		return false
	return absf(ac.cross(b - a)) / length <= BEND and (b - a).dot(ac) > 0.0


func _add(at: Vector2, start: bool) -> void:
	cells.append(at)
	times.append(played)
	starts.append(1 if start else 0)
	pixels.append(PackedVector2Array())
	dashed.append(PackedVector2Array())
	along.append(0)
	_raster(cells.size() - 1)


## Lays point i's pixels (pixels, dashed, along) from the point before it, counted along from `base` (by default
## where the point before ends).
func _raster(i: int, base := -1) -> void:
	var to := Vector2i((cells[i] / MAP_STEP).floor())
	var from := to if starts[i] == 1 or i == 0 else Vector2i((cells[i - 1] / MAP_STEP).floor())
	var count: int = base if base >= 0 else (0 if i == 0 else along[i - 1])
	var all := PackedVector2Array()
	var some := PackedVector2Array()
	var period: int = dash[0] + dash[1]
	var d := Vector2i(absi(to.x - from.x), -absi(to.y - from.y))
	var s := Vector2i(1 if from.x < to.x else -1, 1 if from.y < to.y else -1)
	var err := d.x + d.y
	var p := from
	var first := from != to
	while true:
		if not first:
			var a := Vector2(p.x, p.y + 0.5)
			var b := Vector2(p.x + 1, p.y + 0.5)
			all.append(a)
			all.append(b)
			if count % period < dash[0]:
				some.append(a)
				some.append(b)
			count += 1
		first = false
		if p == to:
			break
		var e2 := 2 * err
		if e2 >= d.y:
			err += d.y
			p.x += s.x
		if e2 <= d.x:
			err += d.x
			p.y += s.y
	pixels[i] = all
	dashed[i] = some
	along[i] = count


## Drops the points older than KEEP and over MOST; true when any went.
func _drop_old() -> bool:
	var cut := 0
	while cut < times.size() and played - times[cut] > KEEP:
		cut += 1
	cut = maxi(cut, cells.size() - MOST)
	if cut <= 0:
		return false
	cells = cells.slice(cut)
	times = times.slice(cut)
	starts = starts.slice(cut)
	pixels = pixels.slice(cut)
	dashed = dashed.slice(cut)
	along = along.slice(cut)
	if not starts.is_empty() and starts[0] == 0:
		starts[0] = 1
		_raster(0, maxi(0, along[0] - 1))
	return true


## The pieces of the trail walked in the last `reach` seconds, each split by age into `bands` runs: [the ends of
## its pixels' lines (see pixels; only the dashes' with `dots`), age 0 the newest .. 1 the oldest of the reach] each.
func runs(bands: int, reach := KEEP, dots := false) -> Array:
	var out := []
	var n := cells.size()
	var from := n
	while from > 0 and played - times[from - 1] <= reach:
		from -= 1
	var lay: Array[PackedVector2Array] = pixels
	if dots:
		lay = dashed
	var i := from
	while i < n:
		var band := _band(times[i], bands, reach)
		var line := lay[i].duplicate()
		var j := i + 1
		while j < n and starts[j] == 0 and _band(times[j], bands, reach) == band:
			line.append_array(lay[j])
			j += 1
		if not line.is_empty():
			out.append([line, float(band) / maxf(1.0, bands - 1.0)])
		i = j
	return out


func _band(t: float, bands: int, reach: float) -> int:
	return clampi(int((played - t) / maxf(1.0, reach) * bands), 0, bands - 1)


func to_dict() -> Dictionary:
	var flat := []
	for i in cells.size():
		flat.append_array([floori(cells[i].x), floori(cells[i].y), roundi(played - times[i]), starts[i]])
	return {"points": flat}


func from_dict(d: Dictionary) -> void:
	cells = PackedVector2Array()
	times = PackedFloat32Array()
	starts = PackedByteArray()
	pixels.clear()
	dashed.clear()
	along = PackedInt32Array()
	played = 0.0
	var flat = d.get("points", [])
	if flat is Array:
		var ages := []
		for i in range(0, flat.size() - 3, 4):
			var age := float(flat[i + 2])
			cells.append(Vector2(float(flat[i]), float(flat[i + 1])) + Vector2(0.5, 0.5))
			ages.append(age)
			starts.append(1 if int(flat[i + 3]) != 0 or cells.size() == 1 else 0)
		# The ages were counted back from the moment of the save: the play starts again at KEEP.
		played = KEEP
		for age: float in ages:
			times.append(played - clampf(age, 0.0, KEEP))
		for i in cells.size():
			pixels.append(PackedVector2Array())
			dashed.append(PackedVector2Array())
			along.append(0)
			_raster(i)
	changed.emit()
