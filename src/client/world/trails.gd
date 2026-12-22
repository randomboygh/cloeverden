extends RefCounted
## The trails a hunter reads: the ways of the wild beasts (BeastWay) laid into the map of the
## footprints (Tracks) as prints that keep no clock (PRINT_KEPT in ground.gdshaderinc), each
## in the shape of the one who left it, dark by the beast and paler the further back.

const BeastWay := preload("res://src/shared/game/beast_way.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
const TEXELS := 16
## b of the texels of a trail's print (PRINT_KEPT in ground.gdshaderinc).
const KEPT := 97
## In how many steps a trail pales.
const SHADES := 10
## How dark its oldest prints are before the last ones fade out.
const PALE := 0.45
## Prints this near the edge of the map's window (world units) are not laid: it moves on with the player.
const EDGE := 1.0
## The shapes of the prints, a letter a texel, for a beast going up the picture and for one
## going up and to the right; the rest are these turned.
const SHAPES := {
	"hoof": [[".X.X.", "XX.XX", "XX.XX", ".X.X."], ["..XX.", ".XX.X", "XX.XX", "..XX.", "..X.."]],
	"boar": [["XX.XX", "XX.XX", ".X.X.", ".....", "X...X"], ["..XX..", ".XX.X.", "...XX.", "X.XX..", "......", "..X..."]],
	"paw": [[".X.X.", "X...X", "..X..", ".XXX."], [".X.X.", "....X", ".XX..", ".XX.X"]],
	"small_paw": [["X.X", "...", ".X.", "XXX"], ["..X.", "...X", "XX..", ".X.."]],
	"bear": [["X.X.X.X", ".......", ".XXXXX.", ".XXXXX.", "..XXX.."], ["..X.X..", "X.....X", "..XXX..", ".XXXX.X", ".XXXX..", "..XX..."]],
	"hare": [["X.X", "X.X", "...", ".X.", "...", ".X."], ["..X..", ".X..X", "...X.", ".X...", ".....", "X...."]],
	"bird": [["X.X.X", ".XXX.", "..X..", "..X.."], ["XXX..", "..XX.", "..XX.", ".X..X"]],
}

var tracks
## How far back along its way (world units) a beast's trail shows; 0 none.
var reach := 0.0
var _trails := {}
var _order: Array = []
var _next := 0
var _glyphs := {}
var _snowy := false
## PROTOTYPE: 0 the dark look, 1 the light one; how low the grass lies along the trail; how wide the lane is.
var look := 0
var press := 0.0
var lane := 0.42


class Trail:
	var way := BeastWay.new()
	var shape := "hoof"
	## How far off its middle the prints of each foot fall, in texels, and how many points
	## of the way go by between two prints.
	var apart := 2.5
	var every := 1
	## The prints in the map now: the number of the point -> [its shade, r, its map texels].
	var laid := {}


func start(id: int, shape: String, apart: float, every: int, points: PackedVector3Array) -> void:
	var t := Trail.new()
	t.shape = shape
	t.apart = apart
	t.every = every
	t.way.points = points
	_trails[id] = t
	_order = _trails.keys()


## Looks over the trail whose turn it is.
func step() -> void:
	if _order.is_empty():
		return
	var snowy: bool = tracks.snow > 0.6
	if snowy != _snowy:
		_snowy = snowy
		for t: Trail in _trails.values():
			t.laid.clear()
	_next = (_next + 1) % _order.size()
	_look_over(_trails[_order[_next]])


func all() -> void:
	for id in _order:
		_look_over(_trails[id])


func _look_over(t: Trail) -> void:
	var points := t.way.points
	var n := points.size()
	var most := mini(n, int(reach / BeastWay.STRIDE))
	var near: float = tracks.REACH - EDGE
	for key: int in t.laid.keys():
		if key < t.way.first + n - most or key >= t.way.first + n:
			_rub_out(t.laid[key])
			t.laid.erase(key)
	for i in range(n - most, n):
		var key := t.way.first + i
		if key % t.every != 0:
			continue
		var p := points[i]
		if absf(p.x - tracks.focus.x) > near or absf(p.z - tracks.focus.z) > near:
			t.laid.erase(key)
			continue
		var shade := _shade(n - 1 - i, int(reach / BeastWay.STRIDE))
		var was: Array = t.laid.get(key, [])
		if was.is_empty():
			var to := points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]
			was = _lay(t, p, Vector2(to.x, to.z), (key / t.every) % 2 == 0)
			t.laid[key] = was
		if was[0] != shade:
			was[0] = shade
			_ink(was)
			if press > 0.0:
				var to := points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]
				_press(p, Vector2(to.x, to.z), press * shade / SHADES)


## How dark, of SHADES, a print `back` prints from the beast is on a trail of `most`.
static func _shade(back: int, most: int) -> int:
	var left := 1.0 - float(back) / maxi(1, most)
	return ceili(SHADES * lerpf(PALE, 1.0, left) * clampf(left / 0.12, 0.0, 1.0))


func _lay(t: Trail, p: Vector3, way: Vector2, left: bool) -> Array:
	var kind: int = tracks._kind(p)
	if kind == 0:
		return [-1, 0, PackedInt32Array()]
	var k := posmod(roundi((way.angle() + PI / 2.0) / (PI / 4.0)), 8)
	var ahead := Vector2.from_angle(k * PI / 4.0 - PI / 2.0)
	var side := Vector2(-ahead.y, ahead.x) * t.apart * (-1.0 if left else 1.0)
	var c := Vector2(p.x, p.z) * TEXELS + side
	var texels := PackedInt32Array()
	for o: Vector2 in _glyph(t.shape, k):
		var x := posmod(floori(c.x + o.x + 0.5), tracks.MAP)
		var z := posmod(floori(c.y + o.y + 0.5), tracks.MAP)
		texels.append(z * tracks.MAP + x)
	return [-1, kind << 5 | posmod(roundi(p.y / CELL), 32), texels]


func _ink(print_: Array) -> void:
	var mark := Color8(print_[1], int(255.0 * print_[0] / SHADES), KEPT + look)
	for packed: int in print_[2]:
		var at := Vector2i(packed % tracks.MAP, packed / tracks.MAP)
		if not tracks._is_chip(tracks.image.get_pixelv(at)):
			tracks.image.set_pixelv(at, mark)
	tracks._dirty = true


func _rub_out(print_: Array) -> void:
	for packed: int in print_[2]:
		var at := Vector2i(packed % tracks.MAP, packed / tracks.MAP)
		if roundi(tracks.image.get_pixelv(at).b * 255.0) == KEPT + look:
			tracks.image.set_pixelv(at, Color(0, 0, 0))
	tracks._dirty = true


## The texels of a print of `shape`, off its middle, of a beast going `k` eighths of a turn from north.
func _glyph(shape: String, k: int) -> PackedVector2Array:
	var key := [shape, k]
	if _glyphs.has(key):
		return _glyphs[key]
	var rows: Array = SHAPES[shape][k % 2]
	var out := PackedVector2Array()
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "X":
				var o := Vector2(x - (rows[y].length() - 1) / 2.0, y - (rows.size() - 1) / 2.0)
				for turn in k / 2:
					o = Vector2(-o.y, o.x)
				out.append(o)
	_glyphs[key] = out
	return out


## PROTOTYPE: the grass lies along the trail round `p`.
func _press(p: Vector3, way: Vector2, low: float) -> void:
	var tr = tracks.trample
	var f := way.normalized()
	var reach := ceili(lane * tr.TEXELS)
	var centre := Vector2i(floori(p.x * tr.TEXELS), floori(p.z * tr.TEXELS))
	var level := posmod(roundi(p.y / CELL), 256)
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var t := centre + Vector2i(dx, dz)
			var o := Vector2((t.x + 0.5) / tr.TEXELS - p.x, (t.y + 0.5) / tr.TEXELS - p.z)
			var k := o.length() / lane
			if k > 1.0:
				continue
			var side := o - f * o.dot(f)
			var push := f + side / lane * 1.6
			var dir := posmod(roundi(atan2(push.y, push.x) / (TAU / 16.0)), 16)
			var at := Vector2i(posmod(t.x, tr.MAP), posmod(t.y, tr.MAP))
			var was: Color = tr.image.get_pixelv(at)
			if was.a > 0.4 and was.a < 0.9 and was.r > low:
				continue
			tr.image.set_pixelv(at, Color8(int(low * 255.0), dir + 16 * clampi(4 - floori(k * 2.0), 2, 3), level, 128))
	tr._dirty = true
