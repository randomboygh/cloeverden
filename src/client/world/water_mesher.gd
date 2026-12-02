extends "res://src/client/world/mesh_faces.gd"
## Water in the chunk meshes: the surface with its shore, murk and depth colours,
## the water of cut corners, waterfalls with their sheet and foam, the water on a
## shore that follows the slope under it, and the surf washing up over the land level
## with the sea (swash). Called by ChunkMesher a column at a time.

const Slopes := preload("res://src/client/world/slope_mesher.gd")


## Water standing in the cut corners of padded cell `i` beside water with air above,
## up to the curve of each corner's shape (`shapes`, 2 bits a corner, NW lowest).
static func cut_water(w: WorldData, water, c: PackedByteArray, i: int, dy: int, base: Vector3, cuts: int, shapes := 0) -> void:
	for k in 4:
		var o: Vector2i = CORNER_DIRS[k]
		if cuts & (1 << k) and c[i + o.x] == WATER and c[i + o.x + dy] == AIR:
			var shape := shapes >> (2 * k) & 3
			var depth := 1
			while depth < 8 and w.get_cell(int(base.x) + o.x, int(base.y) - depth, int(base.z)) == WATER:
				depth += 1
			var foam := 1 << (12 + k) | shape << (16 + 2 * k)
			var murk: int = w.murk(int(base.x) + o.x, int(base.y), int(base.z))
			var top := water_top(int(base.y))
			var sea: bool = w.sea(int(base.x) + o.x, int(base.y), int(base.z))
			var col := water_color(depth - 1.0 + top, 1.0, kind(false, murk / 2.0), sea, surf_here(sea, int(base.y)))
			_piece(water, base, top, k, CORNER, Vector3.UP, col, Vector2(float(foam), float(depth)), shape)


## Foam bits of the water in padded cell `i`: the half edges (see HALF_CORNER) that
## touch land, not where the land beside has its corner cut and the water goes on, nor
## where the water goes on up the slope of a shore (see shore).
static func foam(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dy: int, dz: int) -> int:
	var foam := 0
	var shores := 0
	for e in 4:
		var n: int = i + (-dz if e == 0 else (dz if e == 1 else (-1 if e == 2 else 1)))
		if cov[c[n]] and sh[n] & 15 != 0 and not cov[c[n + dy]] and shore(c, cov, n, dy, dz):
			shores |= 1 << e
		# A slope a level up going on down under this water (see deep_shore): its water goes
		# on over it, with the foam where its ground comes up through the surface
		# (bank_foam), not at its foot (on a straight one it lay off the bank in bits,
		# the user 2026-12-02).
		elif cov[c[n]] and sh[n] & 15 != 0 and cov[c[n + dy]] and deep_shore(c, sh, cov, n + dy, dy, dz):
			shores |= 1 << e
	for h in 8:
		var e := h >> 1
		var n: int = i + (-dz if e == 0 else (dz if e == 1 else (-1 if e == 2 else 1)))
		var bits: int = 1 << HALF_CORNER[h]
		if cov[c[n]] and sh[n] >> 4 & bits == 0 and shores & (1 << e) == 0:
			foam |= 1 << h
	return foam


## The sides a waterfall can face, in DIRS order, and for each the sides of the cell it
## lands in that its foam may spill over: [out, left, right] (left and right across it,
## left the lower x or z).
const FALL_DIRS := [0, 1, 4, 5]
const FALL_SIDES := [[0, 5, 4], [1, 5, 4], [4, 1, 0], [5, 1, 0]]
## How far the foam of a fall spills over the open water beside the cell it lands in,
## out along the fall and to each side, in cells.
const FOAM_OUT := 1.0
const FOAM_SIDE := 0.5


## Water falling over a step of a river from padded cell `i` (see WorldGen.FALL_STEP):
## a key for each side open to the air over lower water or ground, added to `keys` (the
## cell `lx`, `lz` from the chunk's corner and level `y`, the side, the drop, whether it
## lands in water, over which sides of that cell its foam spills, and which halves of the
## side the diagonal lip leaves out, see trims and fall_faces); a key of a diagonal fall
## for each corner the lip cuts off (see lip_cuts). They are drawn after the chunk's other
## water (ChunkMesher.step), so the foam and the spray lie over the pool they land in
## whichever of its cells came later.
static func falls(keys: PackedInt32Array, c: PackedByteArray, nb: PackedByteArray, side_offsets: PackedInt32Array,
		i: int, dy: int, dz: int, lx: int, lz: int, y: int) -> void:
	if nb[2] != AIR:
		return
	for q in 4:
		var d: int = FALL_DIRS[q]
		if nb[d] != AIR:
			continue
		var trim := trims(c, i, dy, dz, d, side_offsets[d])
		if trim == 3:
			continue
		var n := i + side_offsets[d]
		var k := _drop(c, n, dy)
		var landing := n - k * dy
		var wet := c[landing] == WATER
		var spill := 0
		if wet:
			var sides: Array = FALL_SIDES[q]
			for e in 3:
				var o: int = landing + side_offsets[sides[e]]
				if c[o] == WATER and c[o + dy] == AIR:
					spill |= 1 << e
		keys.append(_key(lx, lz, y, q, k, wet, spill, trim, false))
	var cuts := lip_cuts(c, i, dy, dz)
	for q in 4:
		if cuts & (1 << q):
			var o: Vector2i = CORNER_DIRS[q]
			var n := i + o.x + o.y * dz
			var k := _drop(c, n, dy)
			keys.append(_key(lx, lz, y, q, k, c[n - k * dy] == WATER, 0, 0, true))


## Levels from padded cell `n` (air) down to the first that is not air (up to 12).
static func _drop(c: PackedByteArray, n: int, dy: int) -> int:
	var k := 1
	while k < 12 and c[n - k * dy] == AIR:
		k += 1
	return k


## A waterfall's key (see falls): the cell, its side (or corner, for a diagonal fall),
## the drop `k`, whether it lands in water, the sides its foam spills over, the halves of
## the side left out (a diagonal fall: 1 when it is a filled corner's, see lip_fill).
static func _key(lx: int, lz: int, y: int, q: int, k: int, wet: bool, spill: int, trim: int, diag: bool) -> int:
	return ((((((((y * 2 + int(diag)) * 4 + trim) * 8 + spill) * 2 + int(wet)) * 16 + k - 1) * 4 + q) << 12) \
		| lz << 6 | lx)


## The diagonal lip of a step of a river: water seen from above runs straight across the
## step instead of in stairs. Its corners where the three cells around it on its level
## are air (the lower side of the step) are cut off along the diagonal across it, as
## the land's corners are (WorldData.update_corners), so the
## water lines up with the bed under it, cut the same way; an air cell whose three cells
## around a corner are water with air above (the step turning back) gets that corner of
## water (lip_fill). The corners of the water cut off in padded cell `i`, as bits 1 << k.
static func lip_cuts(c: PackedByteArray, i: int, dy: int, dz: int) -> int:
	var cuts := 0
	for k in 4:
		var o: Vector2i = CORNER_DIRS[k]
		var x := i + o.x
		var z := i + o.y * dz
		if c[x] == AIR and c[z] == AIR and c[x + o.y * dz] == AIR:
			cuts |= 1 << k
	return cuts


## The corners of air cell `i` that the water of a step's lip fills (see lip_cuts): the
## three cells around it on its level are water with air above.
static func lip_fills(c: PackedByteArray, i: int, dy: int, dz: int) -> int:
	var fills := 0
	for k in 4:
		var o: Vector2i = CORNER_DIRS[k]
		var x := i + o.x
		var z := i + o.y * dz
		var d := x + o.y * dz
		if c[x] == WATER and c[z] == WATER and c[d] == WATER and c[x + dy] == AIR and c[z + dy] == AIR \
				and c[d + dy] == AIR:
			fills |= 1 << k
	return fills


## The halves of side `d` (`off` the way to the cell beside) of water cell `i` that its
## fall leaves out (bit 0 the half at the side's first corner, see SIDE_CORNERS, bit 1
## the other): where the lip runs diagonally across the corner there, cut from this cell
## or filled into the air cell beside (see lip_cuts, lip_fills).
static func trims(c: PackedByteArray, i: int, dy: int, dz: int, d: int, off: int) -> int:
	var out := 0
	var ks: Array = SIDE_CORNERS[d]
	for h in 2:
		var o: Vector2i = CORNER_DIRS[ks[h]]
		var e := o.y * dz if d < 2 else o.x
		var b := c[i + e]
		var bd := c[i + off + e]
		if b == AIR and bd == AIR or b == WATER and bd == WATER and c[i + e + dy] == AIR and c[i + off + e + dy] == AIR:
			out |= 1 << h
	return out


## The water of the corners `fills` of air cell `i` at the lip of a step (see lip_fills):
## a corner of surface each, coloured as the water beside, and a diagonal fall from it.
static func lip_fill(buf: MeshBuffers, keys: PackedInt32Array, w: WorldData, c: PackedByteArray, i: int, dy: int, dz: int, base: Vector3,
		fills: int, lx: int, lz: int) -> void:
	for k in 4:
		if fills & (1 << k) == 0:
			continue
		var o: Vector2i = CORNER_DIRS[k]
		var n := i + o.x + o.y * dz
		var depth := 1
		while depth < 8 and c[n - depth * dy] == WATER:
			depth += 1
		var x := int(base.x) + o.x
		var z := int(base.z) + o.y
		var murk: int = w.murk(x, int(base.y), z)
		var top := water_top(int(base.y))
		var col := water_color(depth - 1.0 + top, 1.0, kind(false, murk / 2.0), w.sea(x, int(base.y), z))
		_piece(buf, base, top, k, CORNER, Vector3.UP, col, Vector2(0.0, float(depth)))
		var drop := _drop(c, i, dy)
		keys.append(_key(lx, lz, int(base.y), k, drop, c[i - drop * dy] == WATER, 0, 1, true))


## Draws the waterfalls of `keys` (see falls) of the chunk with its corner at `x0`, `z0`,
## from the `from`-th, `runs` of them; returns where it stopped. On each, a sheet slants
## out from the lip down to the water or ground below (so a fall to the east or west
## shows from above too); where it lands in water, foam on the pool, spilling over the
## open water beside, and an upright quad of spray and mist at its foot. They are marked
## by vertex alpha (FALL_SHEET, FALL_FOAM, FALL_SPRAY, see water.gdshader).
static func fall_faces(buf: MeshBuffers, faces: Array, keys: PackedInt32Array, x0: int, z0: int, from := 0,
		runs := 1 << 30) -> int:
	var j := from
	var n := keys.size()
	while j < n and runs > 0:
		runs -= 1
		var key := keys[j]
		j += 1
		var q := key >> 12 & 3
		var k := (key >> 14 & 15) + 1
		var wet := (key >> 18 & 1) == 1
		var spill := key >> 19 & 7
		var trim := key >> 22 & 3
		var base := Vector3(x0 + (key & 63), key >> 25, z0 + (key >> 6 & 63))
		var foot := base.y - k + (water_top(int(base.y) - k) if wet else 1.0)
		var lip := water_top(int(base.y))
		if key >> 24 & 1:
			_diag_fall(buf, base, q, trim == 1, k, wet, foot, float((key & 4095) % 97))
			continue
		var d: int = FALL_DIRS[q]
		var out := Vector3(DIRS[d])
		var size := Vector3(1.0, lip - (foot - base.y), 1.0)
		var lift := Vector3(0.0, foot - base.y, 0.0)
		var face: Dictionary = faces[d]
		# The part of the side drawn, along it: the halves the diagonal lip leaves out
		# are not (see trims).
		var lo := 0.5 if trim & 1 else 0.0
		var hi := 0.5 if trim & 2 else 1.0
		var pts := []
		var uvs := []
		for corner: Vector3 in face.corners:
			var cc := corner
			if d < 2:
				cc.z = lerpf(lo, hi, corner.z)
			else:
				cc.x = lerpf(lo, hi, corner.x)
			var v: Vector3 = lift + cc * size
			pts.append(base + v + out * (0.04 if corner.y > 0.5 else FALL_SPREAD))
			uvs.append(face_uv(d, v))
		# UV2: the levels of its lip and of its foot.
		buf.quad(pts, (face.normal + Vector3.UP * FALL_SPREAD / size.y).normalized(), uvs, Color(0, 1, 0, FALL_SHEET),
			Vector2(base.y + lip, foot))
		if wet:
			_fall_foam(buf, faces, base + out + Vector3(0.0, -k, 0.0), out, spill)
			_fall_spray(buf, base + out + Vector3(0.5, foot - base.y, 0.5) + out * (FALL_SPREAD - 0.4), k,
				float((key & 4095) % 97))
	return j


## A fall over the diagonal lip of a step (see lip_cuts) across corner `q` of the cell at
## `base`: off the cut corner of the water there, or (`filled`) from the corner of water
## in the air cell beside the step (lip_fill), facing away from that corner. It runs from
## the middle of one side to the middle of the next; its foot spreads out along those
## sides as the falls over them do, so it meets them and the next diagonal piece without
## a gap. The foam where it lands reaches a cell out the same way.
static func _diag_fall(buf: MeshBuffers, base: Vector3, q: int, filled: bool, k: int, wet: bool, foot: float, seed: float) -> void:
	var o := Vector2(CORNER_DIRS[q]) * (-1.0 if filled else 1.0)
	var line := corner_curve(q, 0)
	var out := Vector3(o.x, 0.0, o.y).normalized()
	var spread := PackedVector3Array()
	for p in line:
		# Along the axis of the side it lies on, outwards.
		spread.append(Vector3(o.x, 0.0, 0.0) if p.x == 0.0 or p.x == 1.0 else Vector3(0.0, 0.0, o.y))
	var lip := water_top(int(base.y))
	var high := base.y + lip
	var tall := high - foot
	var a := base + Vector3(line[0].x, lip, line[0].y)
	var b := base + Vector3(line[1].x, lip, line[1].y)
	var drop := Vector3(0.0, -tall, 0.0)
	var pts := [a + out * 0.04, b + out * 0.04, b + drop + spread[1] * FALL_SPREAD, a + drop + spread[0] * FALL_SPREAD]
	var uvs := [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, tall), Vector2(0.0, tall)]
	_wound(buf, pts, (out + Vector3.UP * FALL_SPREAD / tall).normalized(), uvs, Color(0, 1, 0, FALL_SHEET),
		Vector2(high, foot))
	if not wet:
		return
	var lift := Vector3(0.0, 0.02, 0.0)
	var fa := a + drop + lift
	var fb := b + drop + lift
	var foam := [fa, fb, fb + spread[1], fa + spread[0]]
	_wound(buf, foam, Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0)],
		Color(0, 1, 0, FALL_FOAM), Vector2(1.0, 0.0))
	_fall_spray(buf, (fa + fb) * 0.5 - lift + out * (0.5 + FALL_SPREAD - 0.4), k, seed)


## The foam on the pool cell at `cell` (its corner) a fall towards `out` lands in, spilling
## over the sides of `spill` (see falls). UV: cells along the fall from the step and
## across the cell; UV2: where the patch ends along it, and which sides spill (1 left,
## 2 right), for its ragged edge.
static func _fall_foam(buf: MeshBuffers, faces: Array, cell: Vector3, out: Vector3, spill: int) -> void:
	var far := 1.0 + (FOAM_OUT if spill & 1 else 0.0)
	var left := -FOAM_SIDE if spill & 2 else 0.0
	var right := 1.0 + (FOAM_SIDE if spill & 4 else 0.0)
	# The patch in the cell's own x and z.
	var along := Vector2(0.0, far) if out.x + out.z > 0.0 else Vector2(1.0 - far, 1.0)
	var lo := Vector2(along.x, left) if out.x != 0.0 else Vector2(left, along.x)
	var hi := Vector2(along.y, right) if out.x != 0.0 else Vector2(right, along.y)
	var pts := []
	var uvs := []
	for corner: Vector3 in faces[FACE_TOP].corners:
		var x := lerpf(lo.x, hi.x, corner.x)
		var z := lerpf(lo.y, hi.y, corner.z)
		pts.append(cell + Vector3(x, water_top(int(cell.y)) + 0.02, z))
		var a := x if out.x > 0.0 else (1.0 - x if out.x < 0.0 else (z if out.z > 0.0 else 1.0 - z))
		uvs.append(Vector2(a, z if out.x != 0.0 else x))
	buf.quad(pts, Vector3.UP, uvs, Color(0, 1, 0, FALL_FOAM), Vector2(far, float(spill >> 1)))


## The spray and mist over the foot of a fall of `k` levels, rising from `root` on the
## pool: an upright quad turned to the camera by the shader, so all its corners lie at its
## root and UV holds each corner's offset from it in cells; UV2 its height in cells and a
## number of its own for the drops.
static func _fall_spray(buf: MeshBuffers, root: Vector3, k: int, seed: float) -> void:
	var tall := minf(1.0 + 0.4 * k, SPRAY_HIGH)
	var pts := [root, root, root, root]
	var uvs := [Vector2(-SPRAY_HALF, 0.0), Vector2(-SPRAY_HALF, tall), Vector2(SPRAY_HALF, tall), Vector2(SPRAY_HALF, 0.0)]
	buf.quad(pts, Vector3.UP, uvs, Color(0, 1, 0, FALL_SPRAY), Vector2(tall, seed))


## Water: the top face carries foam bits (UV2.x: the half edges that touch land, then
## the filled corners, then the cut corners of the land beside, see water.gdshader) and
## the depth to the bottom in cells (UV2.y); `corners` are the vertex colours at the
## top's corners NW, NE, SE, SW (see water_color). Filled corners, and `cuts`, those the
## lip of a step cuts off (see lip_cuts), are left out of the top; `fills`, the filled
## corners, from `foam` unless given.
static func water_faces(buf: MeshBuffers, faces: Array, nb: PackedByteArray, base: Vector3, depth: int, foam: int,
		corners: PackedColorArray, cuts := 0, fills := -1) -> void:
	if nb[0] != AIR and nb[1] != AIR and nb[2] != AIR and nb[4] != AIR and nb[5] != AIR:
		return
	var h := water_top(int(base.y)) if nb[2] == AIR else 1.0
	if fills < 0:
		fills = foam >> 8 & 15
	var data := Vector2(float(foam), float(depth))
	var mid: Color = corners[0].lerp(corners[1], 0.5).lerp(corners[3].lerp(corners[2], 0.5), 0.5)
	for d in 6:
		if d != FACE_BOTTOM and nb[d] == AIR:
			if d == FACE_TOP and ((fills | cuts) != 0 or corners[1] != corners[0] or corners[2] != corners[0] \
					or corners[3] != corners[0]):
				for q in 4:
					_piece(buf, base, h, q, quarter_kind(fills | cuts, q), Vector3.UP, mid, data,
						foam >> (16 + 2 * q) & 3, corners)
				continue
			# A side open to the air under the open sky is a fall's: its sheet covers it.
			if d != FACE_TOP and nb[2] == AIR:
				continue
			_add(buf, faces[d], d, base, Vector3(1.0, h, 1.0), Vector3.ZERO, mid, data)


## The kind of water for the shader (COLOR.b, see water_color): SHORE_WATER for water
## lying over the slope of a shore, which ice does not lift, plus how murky it is, from
## 0 clear through 0.5 a swamp's to 1 a bog's (WorldData.murk / 2), times MURK.
const SHORE_WATER := 0.5
## Vertex alpha of the water over a bank a level up going on down under it (see
## shore_water): water.gdshader does not take the bank over it for a roof (it lay in the
## bank's shadow, grey triangles along it, the user 2026-12-02).
const DEEP_ALPHA := 0.98


const MURK := 0.45


static func kind(shore: bool, murk: float) -> float:
	return (SHORE_WATER if shore else 0.0) + murk * MURK


## Vertex colour of water for water.gdshader: r the depth of the water over the ground
## in cells (/ 8), g how far the ground of a shore lies under the surface (1 where the
## water goes all the way down), b its kind (see kind), alpha SEA_ALPHA on the sea's
## (WorldData.SEA_WATER: the plankton glows there), SURF_ALPHA on the sea's in its top
## level (`surf`, see surf_here), else 1.
static func water_color(depth: float, shore: float, kind: float, sea := false, surf := false) -> Color:
	return Color(clampf(depth / 8.0, 0.0, 1.0), clampf(shore, 0.0, 1.0), kind,
		SURF_ALPHA if surf else (SEA_ALPHA if sea else 1.0))


## Whether the sea's water at level `y` (`sea`: it is the sea's) meets its shore through
## the surf: in the sea's top level, flush with the land beside, which the surf (swash)
## runs up over with the foam line at its front, so the water draws no foam of its own.
static func surf_here(sea: bool, y: int) -> bool:
	return sea and y == sea_level


## Whether water cell `cell` or one beside it is the sea's (see water_color).
static func sea_near(w: WorldData, x: int, y: int, z: int) -> bool:
	return w.sea(x, y, z) or w.sea(x + 1, y, z) or w.sea(x - 1, y, z) or w.sea(x, y, z + 1) or w.sea(x, y, z - 1)


## True when the bed under the top water cell `i` (`depth` cells of water) and under the
## water all around lies level at the same depth, so the water is as deep everywhere
## over the cell (where the bed is 8 cells down or more, it all looks as deep).
static func level_bed(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dy: int, dz: int,
		depth: int) -> bool:
	if depth < 8 and (sh[i - depth * dy] & 15 != 0 or not cov[c[i - depth * dy]]):
		return false
	for o: int in [1, -1, dz, -dz, dz + 1, dz - 1, 1 - dz, -1 - dz]:
		var n := i + o
		if c[n] != WATER:
			return false
		if depth == 8:
			if c[n - 7 * dy] != WATER:
				return false
		elif c[n - (depth - 1) * dy] != WATER or c[n - depth * dy] == WATER or sh[n - depth * dy] & 15 != 0:
			return false
	return true


## Height of the ground at corner k of padded column `n`, from the bottom of the level of
## `n`: the bed's under water, a slope's where it goes down into the water on this
## level; NAN where the column is open or its ground stands above the water (a bank
## does not make the water beside it shallow).
static func _ground_at(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, n: int, dy: int, k: int) -> float:
	var m := c[n]
	if m != WATER:
		# A slope a level up going on down into the cell (see deep_shore) lies at its
		# bottom at this corner, under the water.
		if cov[m] and cov[c[n + dy]] and sh[n] & (1 << k) != 0:
			return 0.0
		if not cov[m] or cov[c[n + dy]]:
			return NAN
		var h := Slopes.corner_height(sh, n, dy, k)
		return float(h) if h < 1 else NAN
	var d := 1
	while d < 8 and c[n - d * dy] == WATER:
		d += 1
	var b := n - d * dy
	if not cov[c[b]]:
		return 1.0 - d
	return float(Slopes.corner_height(sh, b, dy, k) - d)


## Colours at the corners NW, NE, SE, SW of the top of water cell `i`: the depth over
## the ground at each corner, from the ground of the four columns that meet there, so
## the water darkens smoothly over a sloping bed instead of cell by cell.
static func water_corners(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dy: int, dz: int,
		depth: int, murks: PackedFloat32Array, sea := false, top := WATER_TOP, surf := false) -> PackedColorArray:
	var out := PackedColorArray()
	for k in 4:
		var o: Vector2i = CORNER_DIRS[k]
		var sum := 0.0
		var count := 0
		for n in 4:
			var j := i + (o.x if n & 1 else 0) + (o.y * dz if n & 2 else 0)
			var kk: int = [k, k ^ 1, 3 - k, (k + 2) & 3][n]
			var g := _ground_at(c, sh, cov, j, dy, kk)
			if not is_nan(g):
				sum += g
				count += 1
		out.append(water_color(maxf(0.0, top - sum / count), 1.0, kind(false, murks[k]), sea, surf))
	return out


## How murky the water is at the corners NW, NE, SE, SW of padded cell `i` (0 to 1, see
## kind): the mean of the water cells on its level that meet there, so the murk of a
## swamp fades into a bog's, or into clear water, across the cells instead of at their
## edges. A corner no water meets takes the mean of all the water around.
static func murk_corners(w: WorldData, c: PackedByteArray, i: int, dz: int, base: Vector3) -> PackedFloat32Array:
	var around := PackedFloat32Array()
	var all := 0.0
	var wet := 0
	for oz in range(-1, 2):
		for ox in range(-1, 2):
			if c[i + ox + oz * dz] == WATER:
				var m: float = w.murk(int(base.x) + ox, int(base.y), int(base.z) + oz) / 2.0
				around.append(m)
				all += m
				wet += 1
			else:
				around.append(-1.0)
	var out := PackedFloat32Array()
	for k in 4:
		var o: Vector2i = CORNER_DIRS[k]
		var sum := 0.0
		var count := 0
		for n in 4:
			var m := around[4 + (o.x if n & 1 else 0) + (o.y * 3 if n & 2 else 0)]
			if m >= 0.0:
				sum += m
				count += 1
		out.append(sum / count if count > 0 else (all / wet if wet > 0 else 0.0))
	return out


## True when the sloping top of padded cell `i` lies at the shore of water standing
## beside it on its level: water with open air above beside it, and nothing else open
## around it (the slope goes down into the water, not to dry ground).
static func shore(c: PackedByteArray, cov: PackedByteArray, i: int, dy: int, dz: int) -> bool:
	var wet := false
	for o: int in [1, -1, dz, -dz, dz + 1, dz - 1, 1 - dz, -1 - dz]:
		var n := c[i + o]
		if n == WATER:
			wet = wet or c[i + o + dy] == AIR
		elif not cov[n]:
			return false
	return wet


## True when the sloping top of padded cell `i` goes on down (its corners into the cell
## below, see WorldData._update_deep) under water a level lower: open air beside it over
## that water, and nothing else open around it (see WorldData.shore_top). The water's
## surface lies over the slope there (shore_water, `deep`); without it the slope showed
## bare under the water's level, and the water's edge went round the cells in stairs.
static func deep_shore(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dy: int,
		dz: int) -> bool:
	if sh[i - dy] & 15 == 0 or not cov[c[i - dy]]:
		return false
	var wet := false
	for o: int in [1, -1, dz, -dz, dz + 1, dz - 1, 1 - dz, -1 - dz]:
		var n := c[i + o]
		if n == AIR and c[i + o - dy] == WATER:
			wet = true
		elif not cov[n]:
			return false
	return wet


## The water over the sloping top of shore cell `i` (see shore): a level surface over
## the whole cell, which the ground hides where it rises out of it, its points telling
## the shader how far under the surface the ground lies there (foam where it comes up).
## Its murk is that of the water beside, blended across the cell (see murk_corners).
## `foam`: its foam bits (see foam), for where it comes up to the side of land beside
## instead of to its own slope; without them the land showed bare teeth between the foam
## of the slopes down a shore.
## Under water flush with the land (water_top 1: a lake or a river at the sea's level,
## without the sea's surf) the ground of a shore comes up to the surface only where it is
## level with the land: along the land's side of a straight slope, at the high corner
## of an outer corner on the diagonal, and past the diagonal of an inner one
## (WorldData.PATCH_DIAG), where it lies level at the surface over half the cell. There
## the water stops on that diagonal, so the two never fight over one height, and its foam
## runs along it from the straight shores' on into the next diagonal: the line the water
## meets the land on is the same on every kind of shore (cut half a cell short of it
## on the diagonal, it went into sharp corners where a shore turned from straight to
## diagonal, thread «Исправить диагональный берег»).
static func shore_water(buf: MeshBuffers, w: WorldData, c: PackedByteArray, sh: PackedByteArray, i: int, dy: int, dz: int,
		base: Vector3, foam := 0, deep := false, cells := {}, points := {}) -> void:
	# `deep`: the water lies a level lower (see deep_shore), its surface under this level.
	var wi := i - dy if deep else i
	var wy := int(base.y) - (1 if deep else 0)
	var murks := murk_corners(w, c, wi, dz, Vector3(base.x, wy, base.z))
	var top := water_top(wy) - (1.0 if deep else 0.0)
	var sea := sea_near(w, int(base.x), wy, int(base.z)) and not deep
	# The sea's top level is flush with the land (water_top): the slope of a beach down
	# into it lies all under the water, and the surf (swash) outlines it, not a foam line.
	# Under a bank a level up the surf does not run on (a wall rising out of the sea keeps
	# its foam, see ChunkMesher).
	var surf := surf_here(sea, wy) and not deep
	if surf:
		foam = 0
	var steps := Vector2i(Slopes.PATCH_STEPS, Slopes.PATCH_STEPS)
	var p := Slopes.patch(c, sh, i, dy, dz)
	var hs: PackedFloat32Array = Slopes.patch_grid(p, 0.0, steps)[0]
	var start: int = buf.verts.size()
	var nu := steps.x + 1
	# The points past the diagonal of an inner corner flush with the water (see above).
	var level := PackedByteArray()
	var diag := int(p[WorldData.PATCH_DIAG]) if top >= 1.0 and not surf and p.size() > WorldData.PATCH_DIAG else -1
	if diag >= 4:
		level.resize(nu * (steps.y + 1))
	if diag >= 0:
		# Foam as wide as along a straight shore's land (the half edges' foam): along the
		# diagonal, and at the high corner of an outer corner, where the foam of the two
		# diagonals beside meets (water.gdshader, corner shape 3).
		var k := diag & 3
		foam |= (1 << (12 + k) if diag >= 4 else 1 << (8 + k)) | 3 << (16 + 2 * k)
	var data := Vector2(float(foam), 1.0)
	for b in steps.y + 1:
		var z := float(b) / steps.y
		for a in nu:
			var x := float(a) / steps.x
			var under := top - hs[b * nu + a]
			buf.verts.append(base + Vector3(x, top, z))
			buf.normals.append(Vector3.UP)
			buf.uvs.append(Vector2(x, z))
			var murk := lerpf(lerpf(murks[0], murks[1], x), lerpf(murks[3], murks[2], x), z)
			var col := water_color(maxf(under, 0.0), under, kind(true, murk), sea, surf)
			if deep:
				# Its foam by how far it lies from where the bank comes up through the surface,
				# not by how deep (the bank is steep), and as the bank hides it (bank_vertex).
				var bank := bank_vertex(w, int(base.y), base.x + x, base.z + z, cells, points)
				col.g = bank.x
				col.a = DEEP_ALPHA
				buf.uv2s.append(Vector2(data.x, bank.y))
			else:
				buf.uv2s.append(data)
			buf.colors.append(col)
			if not level.is_empty():
				level[b * nu + a] = 1 if WorldData.diag_reach(p, x, z) > 1.0 + Slopes.DIAG_EPS else 0
	# A square's two triangles, split as the ground's grid is (Slopes.crease_flip), so
	# the water's edge on an inner corner's diagonal is the ground's.
	var tris := PackedInt32Array([0, 1, nu, 1, nu + 1, nu]) if Slopes.crease_flip(p) \
		else PackedInt32Array([0, 1, nu + 1, 0, nu + 1, nu])
	for b in steps.y:
		for a in steps.x:
			var j := b * nu + a
			for t in 2:
				var q0: int = j + tris[3 * t]
				var q1: int = j + tris[3 * t + 1]
				var q2: int = j + tris[3 * t + 2]
				if not level.is_empty() and level[q0] + level[q1] + level[q2] > 0:
					continue
				buf.indices.append(start + q0)
				buf.indices.append(start + q1)
				buf.indices.append(start + q2)


## The water's foam toward a bank a level over it going on down under it (see
## deep_shore) is worked out from the world, so the chunks on both sides of it agree, up
## to BANK_REACH cells from where the bank comes up through the water's surface; water
## farther takes none of it. Its UV2.y is BANK_DATA and up (water.gdshader).
const BANK_REACH := 2
const BANK_DATA := 1024.0


## Cell (x, y, z) of the world as a bank a level over water going on down under it (see
## deep_shore): [where its ground as drawn comes up through the water's surface (segments:
## pairs of points, x and z in cells, through the triangles of its patch's grid split as
## the ground's are, Slopes.slope_faces), the way down at each into the water (a unit
## vector a segment), how far that line lies from the bank's top (_bank_reach), how high
## the top stands over the surface, in levels]; [] for any other cell. Kept in `cells`.
static func bank_cell(w: WorldData, x: int, y: int, z: int, cells: Dictionary) -> Array:
	var key := Vector3i(x, y, z)
	var got: Variant = cells.get(key)
	if got != null:
		return got
	var out := []
	if _world_bank(w, x, y, z):
		var p := w.surface_patch(x, y, z)
		var steps := Vector2i(Slopes.PATCH_STEPS, Slopes.PATCH_STEPS)
		var hs: PackedFloat32Array = Slopes.patch_grid(p, 0.0, steps)[0]
		# The water's surface under this level (see shore_water, `deep`).
		var s := water_top(y - 1) - 1.0
		var nu := steps.x + 1
		var tris := PackedInt32Array([0, 1, nu, 1, nu + 1, nu]) if Slopes.crease_flip(p) \
			else PackedInt32Array([0, 1, nu + 1, 0, nu + 1, nu])
		var segs := PackedVector2Array()
		var ways := PackedVector2Array()
		var cross := PackedVector2Array()
		for b in steps.y:
			for a in steps.x:
				var j := b * nu + a
				for t in 2:
					cross.clear()
					# The way down is away from the highest corner: never on the line (a
					# corner level with the surface could be, and turned it round).
					var dry := Vector2.ZERO
					var top := -INF
					for e in 3:
						var q0: int = j + tris[3 * t + e]
						var q1: int = j + tris[3 * t + (e + 1) % 3]
						var p0 := Vector2(x + float(q0 % nu) / steps.x, z + float(q0 / nu) / steps.y)
						var h0 := hs[q0] - s
						var h1 := hs[q1] - s
						if h0 > top:
							top = h0
							dry = p0
						if (h0 > 0.0) != (h1 > 0.0):
							var p1 := Vector2(x + float(q1 % nu) / steps.x, z + float(q1 / nu) / steps.y)
							cross.append(p0.lerp(p1, h0 / (h0 - h1)))
					if cross.size() == 2 and cross[0] != cross[1]:
						var way := (cross[1] - cross[0]).orthogonal().normalized()
						segs.append_array(cross)
						ways.append(way if (dry - cross[0]).dot(way) <= 0.0 else -way)
		if not ways.is_empty():
			out = [segs, ways, _bank_reach(p, s), 1.0 - s]
	cells[key] = out
	return out


## True when cell (x, y, z) of the world is a bank a level over water going on down under
## it, as WaterMesher.deep_shore tells from a chunk's copy of the cells.
static func _world_bank(w: WorldData, x: int, y: int, z: int) -> bool:
	if not _covers(w.get_cell(x, y, z)) or _covers(w.get_cell(x, y + 1, z)) or w.shape_now(x, y, z) & 15 == 0 \
			or not _covers(w.get_cell(x, y - 1, z)) or w.shape_now(x, y - 1, z) & 15 == 0:
		return false
	var wet := false
	for o: Vector2i in WorldData.AROUND:
		var n := w.get_cell(x + o.x, y, z + o.y)
		if n == AIR and w.get_cell(x + o.x, y - 1, z + o.y) == WATER:
			wet = true
		elif not _covers(n):
			return false
	return wet


## How far down the slope of patch `p` from its top the ground goes down through the water's
## surface at `s` above its level, in cells: down an outer corner on the diagonal from its
## high corner, an inner one from its diagonal, a straight one from its high side (half a
## cell for any other).
static func _bank_reach(p: PackedFloat32Array, s: float) -> float:
	var top := maxf(maxf(p[0], p[1]), maxf(p[2], p[3]))
	var highs := 0
	for k in 4:
		if p[k] >= top:
			highs |= 1 << k
	var corners: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var from := Vector2(0.5, 0.5)
	var to := Vector2(0.5, 0.5)
	for k in 4:
		var next := (k + 1) & 3
		if highs == 1 << k:
			from = corners[k]
		elif highs == 15 & ~(1 << k):
			to = corners[k]
		elif highs == (1 << k) | (1 << next):
			from = (corners[k] + corners[next]) * 0.5
			to = Vector2(1.0, 1.0) - from
	if from == to:
		return 0.5
	var lo := 0.0
	var hi := 1.0
	for n in 12:
		var mid := (lo + hi) * 0.5
		var at := from.lerp(to, mid)
		if WorldData.patch_height(p, at.x, at.y) > s:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5 * from.distance_to(to)


## The foam toward the banks (bank_cell) at point (`px`, `pz`, in cells) of the water's top
## under bank level y: [how far from where the nearest within BANK_REACH comes up through
## the surface, in cells (less than 0 on its side of that line; BANK_REACH where none is
## that near), the way down it into the water (x, z), how far that line lies from its top,
## how high its top stands over the surface]. Worked out at each point rather than blended
## from the cells' corners: at a step of the bank the line bends within a cell. Kept in
## `points`.
static func bank_point(w: WorldData, y: int, px: float, pz: float, cells: Dictionary,
		points: Dictionary) -> PackedFloat32Array:
	var key := Vector3(px, y, pz)
	var got: Variant = points.get(key)
	if got != null:
		return got
	var at := Vector2(px, pz)
	var best := float(BANK_REACH)
	var out := PackedFloat32Array([best, 0.0, 0.0, 1.0, 0.0])
	for cz in range(floori(pz - BANK_REACH), floori(pz + BANK_REACH) + 1):
		for cx in range(floori(px - BANK_REACH), floori(px + BANK_REACH) + 1):
			# No nearer than the cell's square.
			var gap := Vector2(maxf(maxf(cx - px, px - cx - 1.0), 0.0), maxf(maxf(cz - pz, pz - cz - 1.0), 0.0))
			if gap.length_squared() >= best * best:
				continue
			var bank := bank_cell(w, cx, y, cz, cells)
			if bank.is_empty():
				continue
			var segs: PackedVector2Array = bank[0]
			var ways: PackedVector2Array = bank[1]
			for k in ways.size():
				var q := Geometry2D.get_closest_point_to_segment(at, segs[2 * k], segs[2 * k + 1])
				var d := at.distance_to(q)
				if d < best:
					best = d
					out = PackedFloat32Array([d if (at - q).dot(ways[k]) >= 0.0 else -d, ways[k].x, ways[k].y,
						bank[2], bank[3]])
	points[key] = out
	return out


## The foam toward the banks at point (`px`, `pz`, in cells) of the water's top under bank
## level y (bank_point): [its vertex green (from -0.5 to 2 cells from where the bank comes
## up), its UV2.y (BANK_DATA plus that line's distance from the bank's top in 64ths of a
## cell, 64 times the way down it in 256ths of a turn, 16384 times how high the top stands
## in half levels)] (water.gdshader).
static func bank_vertex(w: WorldData, y: int, px: float, pz: float, cells: Dictionary, points: Dictionary) -> Vector2:
	var v := bank_point(w, y, px, pz, cells, points)
	var turn := 0 if v[1] == 0.0 and v[2] == 0.0 else posmod(roundi(atan2(v[2], v[1]) / TAU * 256.0), 256)
	var reach := clampi(roundi(v[3] * 64.0), 0, 63)
	var over := clampi(roundi(v[4] * 2.0), 0, 3)
	return Vector2(clampf((v[0] + 0.5) / 2.5, 0.0, 1.0), BANK_DATA + reach + 64 * turn + 16384 * over)


## Sets the foam toward the banks (bank_vertex) on the water's top vertices from `from` on
## in `buf`, under bank level y.
static func bank_foam(buf: MeshBuffers, from: int, w: WorldData, y: int, cells: Dictionary, points: Dictionary) -> void:
	for k in range(from, buf.verts.size()):
		var v: Vector3 = buf.verts[k]
		var bank := bank_vertex(w, y, v.x, v.z, cells, points)
		var col: Color = buf.colors[k]
		col.g = bank.x
		buf.colors[k] = col
		buf.uv2s[k] = Vector2(buf.uv2s[k].x, bank.y)


## Columns of the padded layer from padded cell `layer` on (dy cells) within two cells of
## ground under a bank a level up going on down into it (WorldData._update_deep), 1 each:
## the water there takes the bank's foam (bank_foam).
static func bank_mask(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, layer: int, dy: int,
		dz: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(dy)
	var rows := dy / dz
	for col in dy:
		var n := layer + col
		if sh[n] & 15 != 0 and cov[c[n]] and cov[c[n + dy]]:
			var cx := col % dz
			var cz := col / dz
			for oz in range(maxi(cz - BANK_REACH, 0), mini(cz + BANK_REACH + 1, rows)):
				for ox in range(maxi(cx - BANK_REACH, 0), mini(cx + BANK_REACH + 1, dz)):
					out[oz * dz + ox] = 1
	return out


## Surf: the sea washes up over the land whose top is level with it (the sea's level,
## where its water fills the cell, see water_top) in a thin sheet with foam
## at its front, up to SWASH_REACH cells from the waterline (water.gdshader draws the
## waves). The flat beaches of worlds with the setting shores 1 lie at that level.
const SWASH_REACH := 8.0
## How far over the ground the sheet lies, in cells.
const SWASH_LIFT := 0.03
## swash_map's value of a slope under the sea's flush water by the waterline.
const SWASH_UNDER := 0.0
## The sheet's vertex green over such a slope: the water.gdshader draws the sea where
## it is behind the waterline (shore_water leaves the slope out).
const SWASH_UNDER_G := 0.5
## How far out over the sea's water from the waterline its waves are seen coming in to
## the surf, in cells (surf_crest in common.gdshaderinc): the sea's water in its top
## level this near land level with it carries how far out it lies (surf_corners) in its
## vertex green, a cell at a time, not in plain rows.
const SURF_OUT := 12.0


## How far each column of x0 - 1..x1 + 1, z0 - 1..z1 + 1 (ends exclusive, row by row)
## lies from the sea's waterline, in cells, going only over land whose top is at the
## sea's level: from the middle of the column, -0.5 on the sea's water at its edge, INF
## where it is farther than SWASH_REACH or not level; and out over the sea's water in its
## top level, below 0, up to SURF_OUT (INF beyond); empty when the surf and its waves
## reach none of them. Chamfer distances (a pass each way) over a window SURF_OUT + 2
## wider all round, from its column masks; the sea is told only for the water next to
## land, the rest of the water at its level taken as the sea's but water by the land
## that is not. Made at once here; a chunk's job makes it a part a step (swash_step).
static func swash_map(w: WorldData, x0: int, z0: int, x1: int, z1: int) -> PackedFloat32Array:
	var s := Swash.new(w, x0, z0, x1, z1)
	for part in SWASH_STEPS:
		swash_step(s, part)
	return s.map


## The parts swash_map is made in (swash_step): on a beach the whole took up to 2.3 ms
## on a desktop, ten times that on a phone, a part up to some 0.6 ms.
const SWASH_STEPS := 4


## swash_map being made, between its parts.
class Swash:
	var w
	var x0: int
	var z0: int
	var x1: int
	var z1: int
	## The window: its first column and its size, m columns wider all round.
	var m := 0
	var gx0 := 0
	var gz0 := 0
	var gw := 0
	var gh := 0
	## What each column of the window is (see _swash_kinds), those of its land that slope
	## at the sea's level, and its distance up the land (d) and out over the sea (e).
	var kind := PackedByteArray()
	var slopes := PackedInt32Array()
	## The first and the last column of land in each row of the window (gw and -1 where none).
	var spans := PackedInt32Array()
	var d := PackedFloat32Array()
	var e := PackedFloat32Array()
	## False once the surf can reach none of the columns: the map stays empty.
	var live := true
	## The map, once the last part is done.
	var map := PackedFloat32Array()

	func _init(world, ax0: int, az0: int, ax1: int, az1: int) -> void:
		w = world
		x0 = ax0
		z0 = az0
		x1 = ax1
		z1 = az1


## Part `part` (0 to SWASH_STEPS - 1) of making swash_map `s`: the columns' kinds, the
## waterline, the pass forward, the pass back and the map.
static func swash_step(s: Swash, part: int) -> void:
	if not s.live:
		return
	match part:
		0:
			_swash_kinds(s)
		1:
			_swash_seeds(s)
		2:
			_swash_pass(s, true)
		3:
			_swash_pass(s, false)
			_swash_out(s)


static func _swash_kinds(s: Swash) -> void:
	var w = s.w
	var lv: int = w.sea_level
	if lv < 0 or lv + 1 >= w.size_y:
		s.live = false
		return
	var m := int(maxf(SWASH_REACH, SURF_OUT)) + 2
	var gw := s.x1 - s.x0 + 2 * m
	var gh := s.z1 - s.z0 + 2 * m
	s.m = m
	s.gx0 = s.x0 - m
	s.gz0 = s.z0 - m
	s.gw = gw
	s.gh = gh
	var wet := 1 << lv
	var above: int = w.all_bits & ~((1 << (lv + 1)) - 1)
	var mask: int = w.MASK
	var shift: int = w.SHIFT
	# 1 land with its top at the sea's level, 2 water with open air over it there, 3 a
	# slope of that land under the water (_swash_seeds), 4 water by that land not the
	# sea's. Read from the chunks' column masks a run of a row in a chunk at a time;
	# where no chunk is kept every cell is air.
	var kind := PackedByteArray()
	kind.resize(gw * gh)
	var slopes := PackedInt32Array()
	var spans := PackedInt32Array()
	spans.resize(gh * 2)
	var lands := false
	var waters := false
	var k := 0
	var gx1 := s.gx0 + gw
	for gz in range(s.gz0, s.gz0 + gh):
		var row := (gz & mask) << shift
		var start := k
		var first := gw
		var last := -1
		var gx := s.gx0
		while gx < gx1:
			var b := mini(gx1, (gx | mask) + 1)
			var c = w.chunk_at(gx, gz)
			if c == null:
				k += b - gx
				gx = b
				continue
			var air: PackedInt64Array = c.air
			var leaf: PackedInt64Array = c.leaf
			var water: PackedInt64Array = c.water
			var sloped: PackedInt64Array = c.sloped
			for col in range(row + (gx & mask), row + ((b - 1) & mask) + 1):
				var open: int = air[col] | leaf[col]
				if open & above == above and open & wet == 0:
					if water[col] & wet != 0:
						kind[k] = 2
						waters = true
					else:
						kind[k] = 1
						lands = true
						first = mini(first, k - start)
						last = k - start
						if sloped[col] & wet != 0:
							slopes.append(k)
				k += 1
			gx = b
		spans[(gz - s.gz0) * 2] = first
		spans[(gz - s.gz0) * 2 + 1] = last
	s.kind = kind
	s.slopes = slopes
	s.spans = spans
	s.live = lands and waters


static func _swash_seeds(s: Swash) -> void:
	var w = s.w
	var lv: int = w.sea_level
	var gw := s.gw
	var gh := s.gh
	var kind := s.kind
	var d := PackedFloat32Array()
	d.resize(gw * gh)
	d.fill(INF)
	# Out over the sea's water from its water by the land (0.5 out), kept apart so the
	# land's distances never take it.
	var e := d.duplicate()
	var any := false
	# Only between the first and the last land of the rows round each row.
	var spans := s.spans
	for z in range(1, gh - 1):
		var a := mini(spans[z * 2 - 2], mini(spans[z * 2], spans[z * 2 + 2])) - 1
		var b := maxi(spans[z * 2 - 1], maxi(spans[z * 2 + 1], spans[z * 2 + 3])) + 1
		for x in range(maxi(a, 1), mini(b, gw - 2) + 1):
			var k := z * gw + x
			if kind[k] != 2:
				continue
			if kind[k - 1] == 1 or kind[k + 1] == 1 or kind[k - gw] == 1 or kind[k + gw] == 1 \
					or kind[k - gw - 1] == 1 or kind[k - gw + 1] == 1 or kind[k + gw - 1] == 1 or kind[k + gw + 1] == 1:
				if w.sea(s.gx0 + x, lv, s.gz0 + z):
					d[k] = -0.5
					e[k] = 0.5
					any = true
				else:
					kind[k] = 4
	# A beach's slope down into the sea (one beside the sea's water, also across a corner)
	# lies under its flush water: SWASH_UNDER, the waterline running through it, so on a
	# diagonal shore it runs straight along the diagonal (see swash).
	var under := PackedInt32Array()
	for k in s.slopes:
		var x := k % gw
		if x < 1 or x > gw - 2 or k < gw or k >= gw * (gh - 1):
			continue
		for n: int in [k - 1, k + 1, k - gw, k + gw, k - gw - 1, k - gw + 1, k + gw - 1, k + gw + 1]:
			if kind[n] == 2 and d[n] < 0.0:
				under.append(k)
				break
	for k in under:
		kind[k] = 3
		d[k] = SWASH_UNDER
		any = true
	s.d = d
	s.e = e
	s.live = any


## A pass of the chamfer distances of swash_map, forward or back: up the land in d, out
## over the sea's water in e.
static func _swash_pass(s: Swash, forward: bool) -> void:
	const DIAG := 1.4142
	var gw := s.gw
	var gh := s.gh
	var kind := s.kind
	var d := s.d
	var e := s.e
	if forward:
		for z in range(1, gh - 1):
			for x in range(1, gw - 1):
				var k := z * gw + x
				var t := kind[k]
				if t == 1:
					d[k] = minf(d[k], minf(minf(d[k - 1] + 1.0, d[k - gw] + 1.0), minf(d[k - gw - 1] + DIAG, d[k - gw + 1] + DIAG)))
				elif t == 2:
					e[k] = minf(e[k], minf(minf(e[k - 1] + 1.0, e[k - gw] + 1.0), minf(e[k - gw - 1] + DIAG, e[k - gw + 1] + DIAG)))
		return
	for z in range(gh - 2, 0, -1):
		for x in range(gw - 2, 0, -1):
			var k := z * gw + x
			var t := kind[k]
			if t == 1:
				d[k] = minf(d[k], minf(minf(d[k + 1] + 1.0, d[k + gw] + 1.0), minf(d[k + gw + 1] + DIAG, d[k + gw - 1] + DIAG)))
			elif t == 2:
				e[k] = minf(e[k], minf(minf(e[k + 1] + 1.0, e[k + gw] + 1.0), minf(e[k + gw + 1] + DIAG, e[k + gw - 1] + DIAG)))


static func _swash_out(s: Swash) -> void:
	var m := s.m
	var gw := s.gw
	var gh := s.gh
	var kind := s.kind
	var d := s.d
	var e := s.e
	var out := PackedFloat32Array()
	var reached := false
	for z in range(m - 1, gh - m + 1):
		for x in range(m - 1, gw - m + 1):
			var k := z * gw + x
			var v := d[k]
			if v > SWASH_REACH + 1.0:
				v = -e[k] if kind[k] == 2 and e[k] <= SURF_OUT + 1.0 else INF
			reached = reached or v < INF
			out.append(v)
	if reached:
		s.map = out


## The surf's sheet over the filled corners `fills` of the sea's water cell at `base` in
## its top level (see surf_here; `foam` its foam bits, with the corners' shapes): the land
## of a fill is level with the water, so the surf runs on over it from the diagonal, as
## over the land beside. The distance from the waterline is 0 on the diagonal and grows
## to the corner (the bilinear blend of the cell's corners gives the mid-sides, 0).
## A fill whose land beside slopes down under the water (swash_map counts it as the
## sea's, below 0) lies under the water too: no sheet, the surf starts at the slopes' top.
static func swash_fills(buf: MeshBuffers, base: Vector3, fills: int, foam: int, sw: PackedFloat32Array, sw_w: int, gx: int,
		gz: int) -> void:
	var tip := 0.35
	var rest := -0.35
	var g := gz * sw_w + gx
	for k in 4:
		if fills & (1 << k) == 0:
			continue
		var o: Vector2i = CORNER_DIRS[k]
		if sw[g + o.x] <= SWASH_UNDER or sw[g + o.y * sw_w] <= SWASH_UNDER:
			continue
		var corners := PackedColorArray()
		for n in 4:
			var far := tip if n == k else rest
			corners.append(Color(clampf((far + 0.5) / 8.0, 0.0, 1.0), 1.0, 0.0, SWASH_ALPHA))
		_piece(buf, base, 1.0 + SWASH_LIFT, k, CORNER, Vector3.UP, corners[k], Vector2.ZERO, foam >> (16 + 2 * k) & 3,
			corners)


## The corners of column `g` of the map `sw` (swash_map, `sw_w` a row): the mean of the
## columns that meet there, NW, NE, SE, SW.
static func _swash_corners(sw: PackedFloat32Array, sw_w: int, g: int) -> PackedFloat32Array:
	var corners := PackedFloat32Array()
	for k in 4:
		var o: Vector2i = CORNER_DIRS[k]
		var sum := 0.0
		var count := 0
		for n: int in [g, g + o.x, g + o.y * sw_w, g + o.x + o.y * sw_w]:
			if sw[n] < INF:
				sum += sw[n]
				count += 1
		corners.append(sum / count)
	return corners


## Over a slope under the sea's flush water by the waterline (SWASH_UNDER), one flat
## sheet at the water's surface: the sea's water behind the waterline (below 0, drawn
## as the water there), the surf beyond it, the waterline running through the cell, so
## along a diagonal shore it is straight, not stepping round the cells.
static func _swash_under(buf: MeshBuffers, sw: PackedFloat32Array, sw_w: int, g: int, base: Vector3) -> void:
	var corners := _swash_corners(sw, sw_w, g)
	var start: int = buf.verts.size()
	for k in 4:
		var x := 1.0 if k == 1 or k == 2 else 0.0
		var z := 1.0 if k >= 2 else 0.0
		buf.verts.append(base + Vector3(x, water_top(int(base.y)) + SWASH_LIFT, z))
		buf.normals.append(Vector3.UP)
		buf.uvs.append(Vector2(x, z))
		buf.uv2s.append(Vector2.ZERO)
		buf.colors.append(Color(clampf((corners[k] + 0.5) / 8.0, 0.0, 1.0), SWASH_UNDER_G, 0.0, SWASH_ALPHA))
	for j: int in [0, 1, 2, 0, 2, 3]:
		buf.indices.append(start + j)


## How far out over the sea's water from the waterline the corners NW, NE, SE, SW of
## column `gx`, `gz` of the map `sw` (swash_map, `sw_w` a row) lie, over SURF_OUT (0 at
## the waterline, 1 that far or farther): the vertex green of the sea's water in its top
## level, for its waves coming in (surf_crest in common.gdshaderinc); empty where the
## column is not the sea's water that near land level with it.
static func surf_corners(sw: PackedFloat32Array, sw_w: int, gx: int, gz: int) -> PackedFloat32Array:
	if sw.is_empty():
		return PackedFloat32Array()
	var g := gz * sw_w + gx
	if not sw[g] < 0.0:
		return PackedFloat32Array()
	var corners := _swash_corners(sw, sw_w, g)
	for k in 4:
		corners[k] = clampf(-corners[k] / SURF_OUT, 0.0, 1.0)
	return corners


## The top of the sea's plain water cell at `base` (`depth` cells deep over a level bed)
## near the surf, a cell on its own with `out` (surf_corners) in the green of its
## corners, where it lies in a plain row elsewhere (ChunkMesher._plain_rows).
static func surf_top(buf: MeshBuffers, base: Vector3, depth: int, out: PackedFloat32Array) -> void:
	var h := water_top(int(base.y))
	var color := water_color(depth - 1.0 + h, 1.0, 0.0, true, true)
	var pts := []
	var uvs := []
	var cols := []
	for v: Vector3 in face_table()[FACE_TOP].corners:
		pts.append(base + Vector3(v.x, v.y * h, v.z))
		uvs.append(Vector2(v.x, v.z))
		var c := color
		# Corners NW, NE, SE, SW at (0, 0), (1, 0), (1, 1), (0, 1).
		c.g = out[(0 if v.x < 0.5 else 1) if v.z < 0.5 else (3 if v.x < 0.5 else 2)]
		cols.append(c)
	buf.quad(pts, Vector3.UP, uvs, color, Vector2(0.0, depth), cols)


## Whether column `gx`, `gz` of the map `sw` (see swash_map) is a slope under the sea's
## water by the waterline, which the surf's sheet covers instead of shore_water.
static func under_swash(sw: PackedFloat32Array, sw_w: int, gx: int, gz: int) -> bool:
	return not sw.is_empty() and sw[gz * sw_w + gx] == SWASH_UNDER


## The surf's sheet over the top of land cell `i` (see swash), column `gx`, `gz` of the
## map `sw` (swash_map, `sw_w` columns a row): over the cell's top, its slope's where it
## slopes, never under the water's surface; each point tells the shader how far from the
## waterline it is, from the columns that meet at the cell's corners.
static func swash(buf: MeshBuffers, sw: PackedFloat32Array, sw_w: int, c: PackedByteArray, sh: PackedByteArray, i: int, dy: int,
		dz: int, gx: int, gz: int, base: Vector3) -> void:
	var g := gz * sw_w + gx
	if sw[g] > SWASH_REACH or sw[g] < 0.0:
		return
	if sw[g] == SWASH_UNDER:
		_swash_under(buf, sw, sw_w, g, base)
		return
	var corners := _swash_corners(sw, sw_w, g)
	# Never behind the waterline: where the sea's water meets the land at a corner
	# (a diagonal shore), the corner lies on it, and the land's whole top is covered.
	for k in 4:
		corners[k] = maxf(corners[k], 0.0)
	var sloped := sh[i] & 15 != 0
	var steps := Vector2i(Slopes.PATCH_STEPS, Slopes.PATCH_STEPS) if sloped else Vector2i(1, 1)
	var hs := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
	if sloped:
		hs = Slopes.patch_grid(Slopes.patch(c, sh, i, dy, dz), 0.0, steps)[0]
	var start: int = buf.verts.size()
	var nu := steps.x + 1
	for b in steps.y + 1:
		var z := float(b) / steps.y
		for a in nu:
			var x := float(a) / steps.x
			# Corners NW, NE, SE, SW at (0, 0), (1, 0), (1, 1), (0, 1).
			var far := lerpf(lerpf(corners[0], corners[1], x), lerpf(corners[3], corners[2], x), z)
			buf.verts.append(base + Vector3(x, maxf(hs[b * nu + a], water_top(int(base.y))) + SWASH_LIFT, z))
			buf.normals.append(Vector3.UP)
			buf.uvs.append(Vector2(x, z))
			buf.uv2s.append(Vector2.ZERO)
			buf.colors.append(Color(clampf((far + 0.5) / 8.0, 0.0, 1.0), 1.0, 0.0, SWASH_ALPHA))
	for b in steps.y:
		for a in steps.x:
			var j := start + b * nu + a
			buf.indices.append(j)
			buf.indices.append(j + 1)
			buf.indices.append(j + nu + 1)
			buf.indices.append(j)
			buf.indices.append(j + nu + 1)
			buf.indices.append(j + nu)
