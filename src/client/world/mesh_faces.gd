extends RefCounted
## What the meshers share: the tables of the cell faces and the words packed into a
## vertex for the world shader (see world.gdshader), the constants of edges, flags and
## corner curves, and the primitives every mesh is drawn with: a quad or a polygon
## wound clockwise (`_wound`), a piece of a cell's top (`_piece`), a curved diagonal
## wall (`_diag_wall`), a cell face (`_add`). ChunkMesher, SlopeMesher, WaterMesher and
## TrunkMesher extend it and keep its static tables between them.


const Mat := preload("res://src/shared/content/materials.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Trees := preload("res://src/shared/content/trees.gd")

const DIRS := [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0),
	Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1),
]
const FACE_TOP := 2
const FACE_BOTTOM := 3
const CORNERS := [
	[Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(1, 0, 1)],
	[Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(0, 0, 1)],
	[Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)],
	[Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)],
	[Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1)],
	[Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0)],
]
## Water stands half a cell (4 px) below the shore, so the bank shows above it; the
## sea's top level fills its cells (water_top).
const WATER_TOP := WorldData.WATER_TOP
## Vertex alpha of a waterfall's sheet, of the spray at its foot and of the foam where
## it lands (see WaterMesher.fall_faces).
const FALL_SHEET := 0.0
const FALL_SPRAY := 0.3
const FALL_FOAM := 0.5
## Half the width of a fall's spray and the most it rises, in cells.
const SPRAY_HALF := 0.75
const SPRAY_HIGH := 2.5
## Vertex alpha of the sea's water (WorldData.SEA_WATER; other water has 1), and of the
## sea's water in its top level where the surf runs on over the land beside (SURF_ALPHA,
## see WaterMesher.water_color): it draws no foam of its own along the shore, the surf's
## front is its outline there.
const SEA_ALPHA := 0.85
const SURF_ALPHA := 0.9
## Vertex alpha of the surf washing over the land level with the sea (see
## WaterMesher.swash): between the foam of a fall's (below 0.6) and the sea's.
const SWASH_ALPHA := 0.68
## How far out from the step a waterfall's sheet reaches at its foot, in cells.
const FALL_SPREAD := 0.75
static var AIR: int = Mat.AIR
static var WATER: int = Mat.WATER
static var LEAVES: int = Mat.LEAVES
## Tile index meaning "no texture" (voxels) or "no neighbour" (transitions).
const NO_TILE := 255
## A material code in UV2 (see pack): NO_MATERIAL for a face drawn in its vertex colour
## (NO_TILE), and the lanes of UV2.y with no neighbour's top (NO_TILES, see
## ChunkMesher._around_tiles).
const NO_MATERIAL := 63
## A material times this is it in all four lanes of UV2.y.
const ALL_ROUND := 0x41041
const NO_TILES := NO_MATERIAL * ALL_ROUND
## Plain tops merged per step of a job once its columns are done: as costly as a column.
const PLAIN_RUNS := 64
## Edge codes, 2 bits per edge in the order N, S, W, E (see world.gdshader).
const LIGHT := 1
const DARK := 2
const CONTACT := 3
const EDGE_N := 0
const EDGE_S := 2
const EDGE_W := 4
const EDGE_E := 6
## Face flags (see world.gdshader): a season-tinted voxel, a wall with open sky above,
## a slanted face (slopes: screen texels, built ones and diagonal walls in their own plane), a diagonal edge across
## corner k (flag bits 16..32) on the corner's side of it or away from it, with an edge
## code (bits 128..256).
const FOLIAGE_VOXEL := 1
## A voxel of a model that shines by itself (VoxelModel.glowing: its EMISSION in world.gdshader); only with NO_TILE.
const GLOW_VOXEL := 16
## A glowing voxel that glints like a gem now and then (VoxelModel.glints): the bits of both, as no voxel that glows is
## tinted by the season; only with NO_TILE.
const GLINT_VOXEL := GLOW_VOXEL | FOLIAGE_VOXEL
## A voxel of glass (VoxelModel.glass): world.gdshader leaves out most of its texels in a fixed
## pattern of the screen and the whole of it from the sun's shadow; only with NO_TILE.
const GLASS_VOXEL := 32
## A voxel's face its own model keeps from the sun or the moon (HullShade: a boat's seats and sides over its floor):
## world.gdshader's light() takes it as in the sun's shadow; only with NO_TILE.
const SHADED_VOXEL := 128
## A voxel of a thing in a room: what stands on its floor or hangs on its wall, no part of the building
## (VoxelModel.marks). The view in layers leaves it whole behind the player (layer_keeps_thing in layers.gdshaderinc); only
## with NO_TILE.
const ROOM_VOXEL := 64
## A voxel of a light set down or hung: the view in layers draws the whole light or none of it; only with NO_TILE.
const LIGHT_VOXEL := 256
## A strip of the contour round a model of voxels (VoxelContour); only with NO_TILE.
const CONTOUR := 512
## The same bit on a textured face: it shows its material's sides' tile (see pack).
const SIDE_TILE := 1
const OPEN_TOP := 2
const SLOPE := 4
const DIAG := 8
const DIAG_CORNER := 64
## Its diagonal is straight whatever the material's corner shape (see _diag).
const DIAG_STRAIGHT := 512
## On a face without DIAG, the corners (this << 0..3: NW, NE, SW, SE; of a wall the upper W, upper E, lower W, lower E one)
## across which its own material goes on, where another lies beside (ChunkMesher._own_corners, _side_corners): the border
## with that other one turns there.
const OWN_CORNERS := 16
## The contact shadow's code (0..63), which a face carries in its vertex colour's blue (shaded): what the creases round its
## cell look like beside the straight ones its CONTACT edges tell. Bits 0..3, the corners NW, NE, SE, SW (CORNER_DIRS; of
## a wall the upper W, upper E, lower E and lower W one): between two CONTACT edges the corner is filled (rounded), at the
## end of one the wall there is cut back (or, square, gets lower down to nothing: a slope goes up beside it), and with
## neither something stands beyond the corner alone. From SHADE_SHAPE the shape of those corners, 0 square or 1 + a corner
## shape (CORNER_P). Of a wall it is how its foot goes: 0 level, 1 or 2 along a slope rising to its W or E end, 3 along a
## built ramp (straight), rising to the E or W with bit 2 or 3 (with neither the foot is a ledge of a few texels, whose
## shadow is as short); with no CONTACT edge S that foot lies a cell lower.
const SHADE_SHAPE := 4
const FOOT_RISES_W := 1 << SHADE_SHAPE
const FOOT_RISES_E := 2 << SHADE_SHAPE
const FOOT_LEDGE := 3 << SHADE_SHAPE
const RAMP_RISES_W := 3 << SHADE_SHAPE | 8
const RAMP_RISES_E := 3 << SHADE_SHAPE | 4
## Per direction (DIRS) the low corners (bits, CORNER_DIRS) of a slope along that side of its cell: with neither low the
## side is a whole wall.
const SIDE_LOW := [6, 9, 0, 0, 12, 3]
## Corner shapes are kept 2 bits a corner (NW lowest): one shape times this is that shape
## at every corner.
const ALL_CORNERS := 0x55
const CORNER_DIRS := WorldData.CORNER_DIRS
## Pieces of a top (see _piece): a whole quarter of the cell, the part of quarter q
## away from its cut corner, and the corner q beyond the curve (a fill).
const QUARTER := 0
const OLD_CUT := 1
const CORNER := 2
## Cut and filled corners (WorldData.corner_cut) take a triangle half a cell along each
## side, from the middle of one side to the middle of the next, along a curve by the
## material's corner shape: CORNER_P and CURVE_STEPS (see corner_curve,
## Mat.corner_shape); a cell may be cut at several corners, each quarter on its own
## (OLD_CUT).
const CORNER_P := [1.0, 1.5, 2.0]
const CURVE_STEPS := 4
## Diagonals reach past their line, so the texels it runs through belong to the ground
## side and the shader's edge texels match what is drawn. A straight diagonal runs
## right through the middles of its pixels: an eighth of a pixel each way, well over
## the rounding of a phone's GPU, which would otherwise give those pixels to one side
## or the other from frame to frame (the light rims flickered).
const EPS := 1.0 / 64.0
## Cells around the chunk copied for neighbour lookups: corners look two cells away.
const PAD := 2
## The two corners on the sides E, W, S, N (in DIRS order), the one nearer the origin first.
const SIDE_CORNERS := [[1, 2], [0, 3], [], [], [3, 2], [0, 1]]
## Half edges of a top, 2 * edge + half (edges N, S, W, E; halves west/east or north/south):
## the corner of the neighbour across each, and the two half edges of each quarter.
const HALF_CORNER := [3, 2, 0, 1, 1, 2, 0, 3]
const QUARTER_HALVES := [[0, 4], [1, 6], [3, 7], [2, 5]]
## A log pillar that is no noted tree is drawn as a trunk 6 texels wide in its 8-texel
## cell; a tree's trunk has its own girth (see Growth.trunk_box).
const PILLAR := Rect2i(1, 1, 6, 6)
## What tops a piece of a trunk (see _bark).
const CAP_NONE := 0
const CAP_CUT := 1
const CAP_BARK := 2
const CELL := WorldData.CELL

static var _faces: Array = []
static var _covers_lut := PackedByteArray()
## Points of the corner curves, by corner and shape (see corner_curve).
static var _curves := {}
## The sea's top level of the world being drawn (WorldData.sea_level), set from the
## world when a mesh job starts (ChunkMesher.start_rect, build_cap): its water stands
## to the top of the cell (water_top).
static var sea_level := 12
## Material -> the meshes of the voxel models its cells are drawn as in place of cubes (its
## `models`), eight ways each (ModelCells.ways); filled on the main thread by ModelCells.prepare
## while the workers are kept out, only read by them.
static var model_cells := {}


## Takes the materials of the bundles now loaded (Mods.activate): leaves are a role a
## bundle may give, so their number may differ from the last scene's.
static func forget() -> void:
	AIR = Mat.AIR
	WATER = Mat.WATER
	LEAVES = Mat.LEAVES
	_covers_lut = PackedByteArray()
	model_cells = {}


## Per direction: corners in clockwise order seen from outside, and the normal.
static func face_table() -> Array:
	if not _faces.is_empty():
		return _faces
	for d in 6:
		var di: Vector3i = DIRS[d]
		var n := Vector3(di.x, di.y, di.z)
		var c: Array = CORNERS[d].duplicate()
		var a: Vector3 = c[0]
		var b: Vector3 = c[1]
		var e: Vector3 = c[2]
		if (b - a).cross(e - a).dot(n) > 0.0:
			c.reverse()
		_faces.append({"corners": c, "normal": n})
	return _faces


## Texture position of a point on a face: x/z on tops and bottoms, across and down on
## walls (v = 0 at the top of a wall and at the north edge of a top).
static func face_uv(d: int, v: Vector3) -> Vector2:
	if d == FACE_TOP or d == FACE_BOTTOM:
		return Vector2(v.x, v.z)
	if d < 2:
		return Vector2(v.z, 1.0 - v.y)
	return Vector2(v.x, 1.0 - v.y)


## Packs a face's tile (material * 3 + kind: 0 the top's, 1 the sides', 2 the
## underside's; NO_TILE for its vertex colour), edge codes and flag into UV2.x (see
## world.gdshader): the material in 6 bits, the sides' tile as flag bit SIDE_TILE, the
## underside's by the face looking down.
static func pack(tile: int, edges: int, flag: int) -> float:
	if tile == NO_TILE:
		return float(NO_MATERIAL + 64 * edges + 16384 * flag)
	return float(tile / 3 + 64 * edges + 16384 * (flag | (SIDE_TILE if tile % 3 == 1 else 0)))


## Colour `color` of a face with the contact shadow's code `shade` (see SHADE_SHAPE) in its blue, counted in bytes down
## from 255; the faces of a built cell count it up from 0 (ChunkMesher.mark_built). The renderer cuts a colour's bytes
## off instead of rounding them, so both lie a quarter over theirs.
static func shaded(color: Color, shade: int) -> Color:
	color.b = (255.25 - shade) / 255.0
	return color


## Flag of a face with a diagonal across corner k: its corner side (or the other) is
## the face, and `code` is drawn along the diagonal. `shape` 0 draws the line straight whatever the material's corner shape (DIAG_STRAIGHT, see
## ChunkMesher._diag_shape).
static func _diag(k: int, corner_side: bool, code: int, shape := -1) -> int:
	return DIAG | k << 4 | (DIAG_CORNER if corner_side else 0) | code << 7 | (DIAG_STRAIGHT if shape == 0 else 0)


## The curve of corner k's cut or fill for corner shape `shape` (see CORNER_P) on the top
## of a cell, from the middle of its west or east side to the middle of its north or
## south side: u^p + v^p = 0.5^p around the cell's middle, p 1 a straight diagonal
## (stone), 1.5 a little rounded (soil), 2 a quarter circle (sand), in CURVE_STEPS
## straight pieces.
static func corner_curve(k: int, shape := 0) -> PackedVector2Array:
	var key := 16 + k * 4 + shape
	if _curves.has(key):
		return _curves[key]
	var o := Vector2(CORNER_DIRS[k])
	var p: float = CORNER_P[shape]
	var steps := 1 if shape == 0 else CURVE_STEPS
	var pts := PackedVector2Array()
	for j in steps + 1:
		var a := PI * 0.5 * j / steps
		var cs := cos(a)
		var sn := sin(a)
		var r := 0.5 / pow(pow(cs, p) + pow(sn, p), 1.0 / p) if j > 0 and j < steps else 0.5
		pts.append(Vector2(0.5, 0.5) + Vector2(cs * o.x, sn * o.y) * r)
	_curves[key] = pts
	return pts


## The kind of piece for quarter q of a top cut at corners `cuts`: each quarter by its
## own corner (OLD_CUT).
static func quarter_kind(cuts: int, q: int) -> int:
	return OLD_CUT if cuts & (1 << q) else QUARTER


## A flat piece of quarter `q` of a cell at height `h` (see QUARTER, OLD_CUT, CORNER).
## `corners`, when given, are colours at the cell's corners NW, NE, SE, SW, blended
## across the piece.
static func _piece(buf: MeshBuffers, base: Vector3, h: float, q: int, kind: int, n: Vector3, color: Color, packed: Vector2,
		shape := 0, corners := PackedColorArray()) -> void:
	var o := Vector2(CORNER_DIRS[q])
	var corner := Vector2(0.5, 0.5) + o * 0.5
	var pts: Array
	if kind == OLD_CUT or kind == CORNER:
		# A fan from the middle of the cell (a cut) or from the corner (the corner beyond
		# the curve).
		var hub := Vector2(0.5, 0.5) if kind == OLD_CUT else corner
		var curve := corner_curve(q, shape)
		var off := o * (EPS if kind == OLD_CUT else -EPS)
		# The curve stands EPS past its line, which turns its ends off the sides of the
		# cell: the thin wedges between each end and the middle of its side are drawn
		# too, or the ground beside showed through there (a crack of single pixels).
		var last := curve.size() - 1
		for j in range(-1, last + 1):
			if j == -1:
				pts = [hub, curve[0], curve[0] + off]
			elif j == last:
				pts = [hub, curve[last] + off, curve[last]]
			else:
				pts = [hub, curve[j] + off, curve[j + 1] + off]
			var tri := []
			for p: Vector2 in pts:
				tri.append(base + Vector3(p.x, h, p.y))
			_wound(buf, tri, n, pts, color, packed, _blend(corners, pts))
		return
	# A whole quarter.
	pts = [Vector2(0.5, 0.5), Vector2(0.5, corner.y), corner, Vector2(corner.x, 0.5)]
	var vs := []
	for p: Vector2 in pts:
		vs.append(base + Vector3(p.x, h, p.y))
	_wound(buf, vs, n, pts, color, packed, _blend(corners, pts))


## Colours at points `pts` of a cell (x, z in 0..1) blended from those at its corners
## NW, NE, SE, SW; none without corners.
static func _blend(corners: PackedColorArray, pts: Array) -> Array:
	if corners.is_empty():
		return []
	var out := []
	for p: Vector2 in pts:
		out.append(corners[0].lerp(corners[1], p.x).lerp(corners[3].lerp(corners[2], p.x), p.y))
	return out


## The wall along the curve of corner k (see corner_curve), a cell high, facing the
## corner (a cut) or away from it (a fill), a straight piece per piece of the curve; a
## round one has the curve's own normals at its points, so the light runs smoothly
## around it. It stands EPS inside the solid side, so where it meets the ground below
## on the line the ground is in front and the pixels on the line are the ground's.
## `foot`: the corner shape of the wall it stands on, where one goes on below (-1: none);
## of another shape, its own foot goes along that curve (_joined_wall).
static func _diag_wall(buf: MeshBuffers, base: Vector3, k: int, outward: bool, color: Color, packed: Vector2,
		shape := 0, foot := -1) -> void:
	if foot >= 0 and foot != shape:
		_joined_wall(buf, base, k, outward, color, packed, shape, foot)
		return
	var o := Vector2(CORNER_DIRS[k])
	var curve := corner_curve(k, shape)
	var inside := o * (-EPS if outward else EPS)
	for j in curve.size() - 1:
		var p1 := curve[j] + inside
		var p2 := curve[j + 1] + inside
		var d := p2 - p1
		var side := Vector2(d.y, -d.x).normalized()
		if side.dot(o) < 0.0:
			side = -side
		var facing := 1.0 if outward else -1.0
		var n := Vector3(side.x, 0.0, side.y) * facing
		var vs := [base + Vector3(p1.x, 0.0, p1.y), base + Vector3(p2.x, 0.0, p2.y),
			base + Vector3(p2.x, 1.0, p2.y), base + Vector3(p1.x, 1.0, p1.y)]
		var uvs := [Vector2(p1.x, 1.0), Vector2(p2.x, 1.0), Vector2(p2.x, 0.0), Vector2(p1.x, 0.0)]
		if shape == 0:
			_wound(buf, vs, n, uvs, color, packed)
			continue
		var n1 := _curve_normal(p1, o, shape) * facing
		var n2 := _curve_normal(p2, o, shape) * facing
		var ns := [n1, n2, n2, n1]
		if (vs[1] - vs[0]).cross(vs[2] - vs[0]).dot(n) > 0.0:
			vs.reverse()
			uvs.reverse()
			ns.reverse()
		buf.tri_n([vs[0], vs[1], vs[2]], [ns[0], ns[1], ns[2]], [uvs[0], uvs[1], uvs[2]], color, packed)
		buf.tri_n([vs[0], vs[2], vs[3]], [ns[0], ns[2], ns[3]], [uvs[0], uvs[2], uvs[3]], color, packed)


## The wall of _diag_wall on one of another corner shape: its top goes along the curve of `shape`, its foot along that of
## `foot`. Each along its own, they left a slit up to a pixel wide where the lower one reaches out farther (round sand
## under soft clay), and what lies behind the ground showed through it. A straight line stays one piece, as it is in the
## wall it meets there: both have the same points.
static func _joined_wall(buf: MeshBuffers, base: Vector3, k: int, outward: bool, color: Color, packed: Vector2,
		shape: int, foot: int) -> void:
	var o := Vector2(CORNER_DIRS[k])
	var inside := o * (-EPS if outward else EPS)
	var facing := 1.0 if outward else -1.0
	var tops := corner_curve(k, shape)
	var feet := corner_curve(k, foot)
	var half := CURVE_STEPS / 2
	for j in CURVE_STEPS:
		# Each end of a straight line goes with its half of the curve.
		var t0 := tops[j if shape != 0 else int(j >= half)] + inside
		var t1 := tops[j + 1 if shape != 0 else int(j + 1 >= half)] + inside
		var f0 := feet[j if foot != 0 else int(j > half)] + inside
		var f1 := feet[j + 1 if foot != 0 else int(j + 1 > half)] + inside
		# A triangle on a piece of the foot, and one hanging from a piece of the top.
		for hung in 2:
			var line: Array = [t1, t0, f1] if hung else [f0, f1, t0]
			if line[0] == line[1]:
				continue
			var vs := []
			var ns := []
			var uvs := []
			for i in 3:
				var q: Vector2 = line[i]
				var h := 1.0 if (hung == 1) == (i < 2) else 0.0
				vs.append(base + Vector3(q.x, h, q.y))
				ns.append(_curve_normal(q, o, shape if h > 0.0 else foot) * facing)
				uvs.append(Vector2(q.x, 1.0 - h))
			if (vs[1] - vs[0]).cross(vs[2] - vs[0]).dot(Vector3(o.x, 0.0, o.y) * facing) > 0.0:
				vs.reverse()
				ns.reverse()
				uvs.reverse()
			buf.tri_n(vs, ns, uvs, color, packed)


## Normal of the curve of a corner toward `o` with corner shape `shape` at point `q`,
## pointing to the corner: across the curve u^p + v^p = 0.5^p.
static func _curve_normal(q: Vector2, o: Vector2, shape: int) -> Vector3:
	var p: float = CORNER_P[shape]
	var u := maxf((q.x - 0.5) * o.x, 0.0)
	var v := maxf((q.y - 0.5) * o.y, 0.0)
	var g := Vector2(pow(u, p - 1.0) * o.x, pow(v, p - 1.0) * o.y).normalized()
	return Vector3(g.x, 0.0, g.y)


## Adds a triangle or quad with corners in either order, turned to face along `n`;
## `cols`, when given, are the colours of the corners.
static func _wound(buf: MeshBuffers, vs: Array, n: Vector3, uvs: Array, color: Color, packed: Vector2, cols := []) -> void:
	var a: Vector3 = vs[0]
	var b: Vector3 = vs[1]
	var e: Vector3 = vs[2]
	if (b - a).cross(e - a).dot(n) > 0.0:
		vs.reverse()
		uvs.reverse()
		cols.reverse()
	if vs.size() == 4:
		buf.quad(vs, n, uvs, color, packed, cols)
	else:
		buf.tri(vs, n, uvs, color, packed, cols)


## Adds a face of the box `offset`..`offset + size` inside the cell at `base`.
static func _add(buf: MeshBuffers, face: Dictionary, d: int, base: Vector3, size: Vector3, offset: Vector3, color: Color, packed: Vector2) -> void:
	var corners: Array = face.corners
	var va: Vector3 = offset + corners[0] * size
	var vb: Vector3 = offset + corners[1] * size
	var vc: Vector3 = offset + corners[2] * size
	var vd: Vector3 = offset + corners[3] * size
	buf.quad4(base + va, base + vb, base + vc, base + vd, face.normal, face_uv(d, va), face_uv(d, vb), face_uv(d, vc),
		face_uv(d, vd), color, packed)


## 1 for materials that hide what is behind them (not air, water or leaves).
static func covers_table() -> PackedByteArray:
	if _covers_lut.is_empty():
		_covers_lut.resize(256)
		for m in 256:
			_covers_lut[m] = 1 if _covers(m) else 0
	return _covers_lut


## Cells that hide what is behind them; leaves and water do not.
static func _covers(m: int) -> bool:
	return m != AIR and m != WATER and m != LEAVES


## Materials of the cells beside a wall of padded cell `i` on its plane, packed like
## _around_tiles for UV2.y in the order of the wall's edges: above, below, and the
## ends of its texture row (W at i - s, E at i + s), each where its own side shows on
## the same plane (the cell before it, `f` on, open), else NO_MATERIAL. The shader
## lets their texels reach in over the boundary (the materials' `side_fray`).
static func _side_tiles(c: PackedByteArray, cov: PackedByteArray, i: int, dy: int, f: int, s: int) -> int:
	var m := c[i]
	var a := c[i + dy]
	var b := c[i - dy]
	var w := c[i - s]
	var e := c[i + s]
	var most := Mat.TILED
	var tn := a if a != m and a < most and cov[a] and not cov[c[i + dy + f]] else NO_MATERIAL
	var ts := b if b != m and b < most and cov[b] and not cov[c[i - dy + f]] else NO_MATERIAL
	var tw := w if w != m and w < most and cov[w] and not cov[c[i - s + f]] else NO_MATERIAL
	var te := e if e != m and e < most and cov[e] and not cov[c[i + s + f]] else NO_MATERIAL
	return tn | ts << 6 | tw << 12 | te << 18


## The corners of a wall across which its own material goes on in its plane (OWN_CORNERS), `a` being what lies beside it
## (_side_tiles).
static func _side_corners(c: PackedByteArray, cov: PackedByteArray, i: int, dy: int, f: int, s: int, a: int) -> int:
	if a == NO_TILES or a == c[i] * ALL_ROUND:
		return 0
	var out := 0
	for k in 4:
		var j := i + (-dy if k > 1 else dy) + (s if k & 1 else -s)
		if c[j] == c[i] and not cov[c[j + f]]:
			out |= OWN_CORNERS << k
	return out


## How far up its cell water stands when level `y` is its top under open air:
## WorldData.water_top for the world being drawn.
static func water_top(y: int) -> float:
	return 1.0 if y == sea_level else WATER_TOP
