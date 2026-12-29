extends RefCounted
## An ivy on a wall as it is drawn: its stems climb from the root over the wall's open face, its leaves lie on them a voxel
## out. Worked out from the root's seed and the wall alone, so one that grows keeps every stem and leaf it had, and a
## window cut into the wall turns aside only the stems that came by it. Made a bit at a time (`step`), as it takes some
## ten milliseconds on a PC. Drawn in the wall's own axes: x along it, y up, z out of it, a sixteenth a voxel (transform).

const Ivy := preload("res://src/shared/game/placed/ivy.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")

## Voxels a cell.
const CELL := 8
## The cells looked at: those it may reach and one more all round, which a leaf hangs over.
const SPAN := Ivy.ROW + 2
const RISE := Ivy.HIGH + 1
const W := SPAN * CELL
const H := RISE * CELL
## The root's voxel along the wall.
const ROOT := (Ivy.WIDE + 1) * CELL + CELL / 2
## How long the longest stem grows, in voxels, and how far off a stem its leaves lie.
const LONGEST := 74.0
const LEAF_OFF := 3
## How far one just planted reaches: a shoot and a few leaves.
const LEAST := 14.0
## The share of the leaves drawn: the wall shows between them (the user's pick, 2026-12-29).
const FULL := 0.5
const MOST_STEMS := 1600
## Shades of the leaves, outline to glint: green, turning, red, dry; after them the stems' two.
const TONES: Array[Color] = [
	Color("24402a"), Color("34592f"), Color("4a7a38"), Color("6c9d47"), Color("98be5f"),
	Color("4a3018"), Color("7d4a1e"), Color("b06a26"), Color("d18f38"), Color("e8b757"),
	Color("451522"), Color("701f2a"), Color("9c2f30"), Color("c24a35"), Color("e07a48"),
	Color("3a2219"), Color("5b3322"), Color("7a452b"), Color("94593a"), Color("a86c48"),
	Color("5d4937"), Color("7b6249")]
const GREEN := 1
const TURNING := 6
const RED := 11
const DRY := 16
const STEM := 21
## A leaf's voxels: [x, y, shade], from its stalk down.
const LEAVES := [
	[[0, 0, 4], [1, 0, 3], [0, -1, 3], [1, -1, 2], [0, -2, 1]],
	[[-1, 0, 3], [0, 0, 4], [1, 0, 2], [-1, -1, 2], [0, -1, 3], [1, -1, 1], [0, -2, 1]],
	[[0, 0, 3], [1, 0, 2], [0, -1, 2], [1, -1, 1]],
	[[-1, 0, 4], [0, 0, 3], [-1, -1, 3], [0, -1, 2], [-1, -2, 1]],
]
## The steps a season's look goes in (year).
const YEAR_STEPS := 12

## The mesh's faces once step is done (`mesh`).
var buffers: MeshBuffers
## Which cells of the wall have anything of it drawn, rows of SPAN upwards.
var covered := PackedByteArray()
var _things
var _e: Dictionary
var _age := 1.0
var _look: Array
var _stage := 0
var _row := 0
## What each cell of the wall is (Ivy.wall_at), rows of SPAN upwards.
var _cells := PackedByteArray()
## The cells the things near fill (Ivy.filled).
var _filled := {}
## The stems' tips still growing: [x, y, way (radians from up), born, thick, seed].
var _tips := []
## The stems' voxels: x, y; when each is reached, in voxels from the root; whether of the root's own stems.
var _stems := PackedInt32Array()
var _stem_born := PackedFloat32Array()
var _stem_thick := PackedByteArray()
## The leaves: [x, y, born, kind, when it turns, chance to stay, deep, drawn], and by the row they hang in, sorted along it.
var _leaves := []
var _rows: Array[PackedInt32Array] = []
## The shades (TONES + 1, 0 none) of the voxels, rows of W, and where a leaf hangs already.
var _grid := PackedByteArray()
var _taken := PackedByteArray()


## Ivy `e` of `things` (Placed) at `age` (0 just planted, 1 grown) in the look of the year `look` (year).
func _init(things, e: Dictionary, age: float, look: Array) -> void:
	_things = things
	_e = e
	_age = age
	_look = look
	_filled = Ivy.filled(things, e)
	_cells.resize(SPAN * RISE)
	covered.resize(SPAN * RISE)


## How the ivy looks when `part` of `season` has gone: [the share of its leaves that has turned red (over 1: all), the share
## fallen, whether they are dry]. Red comes over it in autumn and the leaves fall, a few dry ones stay for the winter, in
## spring it is green again.
static func year(season: int, part: float) -> Array:
	var p := floorf(clampf(part, 0.0, 1.0) * YEAR_STEPS) / YEAR_STEPS
	match season:
		Clock.SPRING:
			return [0.0, 0.93 * clampf(1.0 - p / 0.6, 0.0, 1.0), false]
		Clock.AUTUMN:
			return [1.2 * minf(1.0, p / 0.6), 0.93 * clampf((p - 0.65) / 0.35, 0.0, 1.0), false]
		Clock.WINTER:
			return [1.2, 0.93, true]
	return [0.0, 0.0, false]


## Where the model of ivy `e` stands.
static func transform(e: Dictionary) -> Transform3D:
	var along := Vector3(Ivy.along(e.turn))
	var out := -Vector3(Ivy.SIDES[e.turn])
	var foot: Vector3 = (Vector3(e.cell) + Vector3(0.5, 0.0, 0.5)) * Ivy.CELL
	return Transform3D(Basis(along, Vector3.UP, out) / 16.0, foot + (along * -ROOT - out * (CELL / 2)) / 16.0)


## The middle of cell [a, y] of ivy `e` on its wall, in world units.
static func middle(e: Dictionary, a: int, y: int) -> Vector3:
	return (Vector3(Ivy.front(e, a, y)) + Vector3(0.5, 0.5, 0.5) + Vector3(Ivy.SIDES[e.turn]) * 0.4) * Ivy.CELL


## Works at it for `budget` microseconds; true once `buffers` is whole.
func step(budget: int) -> bool:
	var till := Time.get_ticks_usec() + budget
	while _stage < 6:
		match _stage:
			0:
				_look_at_row()
			1:
				_grow_stem()
			2:
				_sort_row()
			3:
				_lay_stems()
			4:
				_lay_leaves()
			5:
				_face_row()
		if Time.get_ticks_usec() >= till:
			break
	return _stage == 6


func _look_at_row() -> void:
	for i in SPAN:
		_cells[_row * SPAN + i] = Ivy.wall_at(_things, _e, i - Ivy.WIDE - 1, _row, _filled)
	_row += 1
	if _row < RISE:
		return
	_row = 0
	_stage = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_e.cell, _e.turn])
	for i in 5:
		_tips.append([ROOT + rng.randf_range(-2.0, 2.0), 0.0, lerpf(-1.15, 1.15, i / 4.0) + rng.randf_range(-0.2, 0.2), i % 2 * 3.0, true, rng.randi()])


## A stem from its tip to its end, the shoots off it left for later.
func _grow_stem() -> void:
	if _tips.is_empty() or _stem_born.size() >= MOST_STEMS:
		_stage = 2
		_rows.resize(H)
		for i in _leaves.size():
			var l: Array = _leaves[i]
			if l[1] >= 0 and l[1] < H:
				_rows[l[1]].append((l[0] << 16) | i)
		return
	var tip: Array = _tips.pop_back()
	var x: float = tip[0]
	var y: float = tip[1]
	var way: float = tip[2]
	var born: float = tip[3]
	var lean := way
	var rng := RandomNumberGenerator.new()
	rng.seed = tip[5]
	while born < LONGEST:
		way = lerpf(way, lean * 0.8, 0.1) + rng.randf_range(-0.35, 0.35)
		var nx := x + sin(way)
		var ny := y + cos(way)
		if not _free(nx, ny):
			# Round what is in the way: along the wall's top, beside a window.
			var turned := false
			for t: float in [0.7, -0.7, 1.4, -1.4]:
				if _free(x + sin(way + t), y + cos(way + t)):
					way += t
					lean = clampf(way, -1.5, 1.5)
					turned = true
					break
			if not turned:
				return
			born += 0.5
			continue
		x = nx
		y = ny
		born += 1.0
		_stems.append(floori(x))
		_stems.append(floori(y))
		_stem_born.append(born)
		_stem_thick.append(1 if tip[4] else 0)
		if rng.randf() < 0.075:
			_tips.append([x, y, clampf(way + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.5, 1.1), -1.7, 1.7), born + 4.0, false, rng.randi()])
		for k in 2:
			if rng.randf() < 0.62:
				var lx := floori(x + rng.randf_range(-LEAF_OFF, LEAF_OFF))
				var ly := floori(y + rng.randf_range(-LEAF_OFF, LEAF_OFF))
				var by := rng.randf()
				# The leaves of a patch turn together: a slow wave over the wall and each leaf's own chance.
				var patch := 0.5 + 0.28 * sin(lx * 0.17 + ly * 0.11) + 0.22 * sin(ly * 0.31 - lx * 0.07)
				# A leaf in three lies deeper, in the shade of the others.
				_leaves.append([lx, ly, born + rng.randf_range(3.0, 12.0), rng.randi() % LEAVES.size(), clampf(patch * 0.7 + by * 0.3, 0.0, 1.0),
					rng.randf(), 1 if by < 0.35 else 0, rng.randf() < FULL])


func _sort_row() -> void:
	_rows[_row].sort()
	_row += 1
	if _row == H:
		_stage = 3


func _cell_of(x: int, y: int) -> int:
	return _cells[(y >> 3) * SPAN + (x >> 3)] if x >= 0 and x < W and y >= 0 and y < H else Ivy.SHUT


func _free(x: float, y: float) -> bool:
	return _cell_of(floori(x), floori(y)) == Ivy.WALL


## Whether the cell of the wall under voxel `x`, `y` was cut bare.
func _bare(x: int, y: int) -> bool:
	return Ivy.is_cut(_e.get("text", ""), (x >> 3) - Ivy.WIDE - 1, y >> 3)


func _reach() -> float:
	return lerpf(LEAST, LONGEST + 12.0, _age)


func _lay_stems() -> void:
	_grid.resize(W * H)
	_grid.fill(0)
	_taken.resize(W * H)
	_taken.fill(0)
	# (Bare tips would run ahead of the leaves; without leaves only the older stems read as stems.)
	var reach := _reach() - 7.0
	var leafless: bool = _look[1] >= 0.5
	for i in _stem_born.size():
		var x := _stems[i * 2]
		var y := _stems[i * 2 + 1]
		if _stem_born[i] <= reach and (_stem_thick[i] or not leafless) and not _bare(x, y):
			_grid[y * W + x] = STEM + (1 if (x + y) % 3 == 0 else 0)
	_row = H - 1
	_stage = 4


## The leaves of a row, from the top down: the lower lie over the upper, so each shows its lit top; one that has another
## right beside it is left out.
func _lay_leaves() -> void:
	var reach := _reach()
	var turned: float = _look[0]
	var fallen: float = _look[1]
	for k in _rows[_row]:
		var l: Array = _leaves[k & 0xffff]
		var x: int = l[0]
		if l[2] > reach or x < 1 or x >= W - 1 or _cell_of(x, _row) != Ivy.WALL:
			continue
		var at := _row * W + x
		if _taken[at]:
			continue
		_taken[at] = 1
		_taken[at + 1] = 1
		_taken[at - 1] = 1
		if _row > 0:
			_taken[at - W] = 1
		if not l[7] or l[5] < fallen or _bare(x, _row):
			continue
		var tones := GREEN
		if _look[2]:
			tones = DRY
		elif turned > l[4] + 0.12:
			tones = RED
		elif turned > l[4]:
			tones = TURNING
		for v: Array in LEAVES[l[3]]:
			var vx: int = x + v[0]
			var vy: int = _row + v[1]
			if _cell_of(vx, vy) != Ivy.SHUT and not _bare(vx, vy):
				_grid[vy * W + vx] = tones + maxi(v[2] - l[6], 0)
	_row -= 1
	if _row < 0:
		_row = 0
		_stage = 5
		buffers = MeshBuffers.new()


## The faces of a row: out of the wall, up and to the sides, runs of a shade in one. Nobody sees those toward the wall and
## down.
func _face_row() -> void:
	var y := float(_row)
	var from := _row * W
	var x := 0
	while x < W:
		var t := _grid[from + x]
		if t == 0:
			x += 1
			continue
		var x0 := x
		while x < W and _grid[from + x] == t:
			x += 1
		for k in range(x0 >> 3, ((x - 1) >> 3) + 1):
			covered[(_row >> 3) * SPAN + k] = 1
		var near := 1.0 if t >= STEM else 2.0
		_quad(Vector3(x0, y + 1, near), Vector3(x, y + 1, near), Vector3(x, y, near), Vector3(x0, y, near), Vector3.BACK, t)
		if x0 == 0 or not _hides(_grid[from + x0 - 1], t):
			_quad(Vector3(x0, y + 1, near - 1), Vector3(x0, y + 1, near), Vector3(x0, y, near), Vector3(x0, y, near - 1), Vector3.LEFT, t)
		if x == W or not _hides(_grid[from + x], t):
			_quad(Vector3(x, y + 1, near), Vector3(x, y + 1, near - 1), Vector3(x, y, near - 1), Vector3(x, y, near), Vector3.RIGHT, t)
		# The tops not under another.
		var u := x0
		while u < x:
			if _row + 1 < H and _hides(_grid[from + W + u], t):
				u += 1
				continue
			var u0 := u
			while u < x and not (_row + 1 < H and _hides(_grid[from + W + u], t)):
				u += 1
			_quad(Vector3(u0, y + 1, near - 1), Vector3(u, y + 1, near - 1), Vector3(u, y + 1, near), Vector3(u0, y + 1, near), Vector3.UP, t)
	_row += 1
	if _row == H:
		_stage = 6


## Whether a voxel of shade `other` beside one of `t` hides its side: a leaf a leaf's, either a stem's.
static func _hides(other: int, t: int) -> bool:
	return other != 0 and (t >= STEM or other < STEM)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, tone: int) -> void:
	# (Half alpha keeps the colour as it is, VoxelModel.whole_faces.)
	var col := TONES[tone - 1]
	col.a = 0.5
	buffers.quad4(a, b, c, d, n, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, col,
		Vector2(ChunkMesher.pack(ChunkMesher.NO_TILE, 0, 0), ChunkMesher.NO_TILES))
