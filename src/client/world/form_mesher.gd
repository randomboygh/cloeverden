extends "res://src/client/world/mesh_faces.gd"
## Draws the built blocks that are not whole cubes (WorldData.forms: the build mode's
## ramps, upturned ramps, stairs, the notches under a band of stairs and a hipped roof's corners) for ChunkMesher: each form is laid out rising
## toward the north and turned to the side it faces. A face on the side of the cell is
## left out where a cell that hides what is behind it lies beside, unless that one is a
## form too that leaves its side open (`hides`); the sloping and inner faces are
## always drawn.

const RAMP := WorldData.FORM_RAMP
const UPPER := WorldData.FORM_UPPER
const STAIRS := WorldData.FORM_STAIRS
const NOTCH := WorldData.FORM_NOTCH
const HIP := WorldData.FORM_HIP
## The faces of each form rising north: [direction (DIRS) of the side of the cell the
## face lies on, -1 inside the cell; the normal; the corners]. The normal of a slope is
## worked out from its corners.
const SHAPES := {
	RAMP: [
		[3, Vector3.DOWN, [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]],
		[5, Vector3.FORWARD, [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0)]],
		[-1, Vector3.ZERO, [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]],
		[1, Vector3.LEFT, [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]],
		[0, Vector3.RIGHT, [Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 0, 1)]],
	],
	UPPER: [
		[2, Vector3.UP, [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)]],
		[5, Vector3.FORWARD, [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0)]],
		[-1, Vector3.ZERO, [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)]],
		[1, Vector3.LEFT, [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 1, 1)]],
		[0, Vector3.RIGHT, [Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1)]],
	],
	STAIRS: [
		[3, Vector3.DOWN, [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]],
		[5, Vector3.FORWARD, [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0)]],
		[2, Vector3.UP, [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 0.5), Vector3(0, 1, 0.5)]],
		[-1, Vector3.BACK, [Vector3(0, 0.5, 0.5), Vector3(1, 0.5, 0.5), Vector3(1, 1, 0.5), Vector3(0, 1, 0.5)]],
		[-1, Vector3.UP, [Vector3(0, 0.5, 0.5), Vector3(1, 0.5, 0.5), Vector3(1, 0.5, 1), Vector3(0, 0.5, 1)]],
		[4, Vector3.BACK, [Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0.5, 1), Vector3(0, 0.5, 1)]],
		[1, Vector3.LEFT, [Vector3(0, 0, 0), Vector3(0, 0.5, 0), Vector3(0, 0.5, 1), Vector3(0, 0, 1)]],
		[1, Vector3.LEFT, [Vector3(0, 0.5, 0), Vector3(0, 1, 0), Vector3(0, 1, 0.5), Vector3(0, 0.5, 0.5)]],
		[0, Vector3.RIGHT, [Vector3(1, 0, 0), Vector3(1, 0.5, 0), Vector3(1, 0.5, 1), Vector3(1, 0, 1)]],
		[0, Vector3.RIGHT, [Vector3(1, 0.5, 0), Vector3(1, 1, 0), Vector3(1, 1, 0.5), Vector3(1, 0.5, 0.5)]],
	],
	# A hipped roof's corner, rising north and east: two slopes meeting on the diagonal
	# up to the north-east corner.
	HIP: [
		[3, Vector3.DOWN, [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]],
		[5, Vector3.FORWARD, [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0)]],
		[0, Vector3.RIGHT, [Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 0, 1)]],
		[-1, Vector3.ZERO, [Vector3(0, 0, 0), Vector3(1, 1, 0), Vector3(0, 0, 1)]],
		[-1, Vector3.ZERO, [Vector3(1, 1, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]],
	],
	NOTCH: [
		[2, Vector3.UP, [Vector3(0, 1, 0.5), Vector3(1, 1, 0.5), Vector3(1, 1, 1), Vector3(0, 1, 1)]],
		[-1, Vector3.DOWN, [Vector3(0, 0.5, 0.5), Vector3(1, 0.5, 0.5), Vector3(1, 0.5, 1), Vector3(0, 0.5, 1)]],
		[-1, Vector3.FORWARD, [Vector3(0, 0.5, 0.5), Vector3(1, 0.5, 0.5), Vector3(1, 1, 0.5), Vector3(0, 1, 0.5)]],
		[4, Vector3.BACK, [Vector3(0, 0.5, 1), Vector3(1, 0.5, 1), Vector3(1, 1, 1), Vector3(0, 1, 1)]],
		[1, Vector3.LEFT, [Vector3(0, 0.5, 0.5), Vector3(0, 1, 0.5), Vector3(0, 1, 1), Vector3(0, 0.5, 1)]],
		[0, Vector3.RIGHT, [Vector3(1, 0.5, 0.5), Vector3(1, 1, 0.5), Vector3(1, 1, 1), Vector3(1, 0.5, 1)]],
	],
}


## Point `v` of a cell turned `turns` quarter turns about its middle, north to east.
static func turn(v: Vector3, turns: int) -> Vector3:
	for k in turns:
		v = Vector3(1.0 - v.z, v.y, v.x)
	return v


## Direction `d` (DIRS) turned as `turn` turns the points.
static func turn_dir(d: int, turns: int) -> int:
	if d < 0 or d == 2 or d == 3:
		return d
	var v: Vector3i = DIRS[d]
	for k in turns:
		v = Vector3i(-v.z, 0, v.x)
	return DIRS.find(v)


## Whether a block of form `form` has its side `d` (DIRS) wholly closed: then a cube
## beside it there hides its face, as beside a cube.
static func covers_side(form: int, d: int) -> bool:
	var kind := WorldData.form_kind(form)
	if kind == WorldData.FORM_CUBE:
		return true
	if kind == NOTCH:
		return false
	if kind == HIP:
		return d == 3
	var turns := form >> 2 & 3
	if d == turn_dir(5, turns):
		return true
	return d == (2 if kind == UPPER else 3)


## Whether a block of form `beside` hides the side `d` (DIRS) of the block of form `form` it lies against: its own side
## there is whole or of the same outline, as those of two ramps side by side. A side hidden and drawn all the same shows in
## single pixels along the edge the two tops share, dark on a snowy roof.
static func hides(form: int, beside: int, d: int) -> bool:
	if covers_side(beside, d ^ 1):
		return true
	var shape := _outline(form, d)
	return shape >= 0 and shape == _outline(beside, d ^ 1)


## The outline of the side `d` of a block of form `form` that is closed in part: 8 * its kind + the side of the cell it is
## the highest at; a hipped roof's corner has two of a ramp's. -1 for a side closed or open as a whole.
static func _outline(form: int, d: int) -> int:
	var kind := WorldData.form_kind(form)
	if kind == WorldData.FORM_CUBE:
		return -1
	var turns := form >> 2 & 3
	# The same side of the form as SHAPES has it, rising north.
	var side := turn_dir(d, 4 - turns)
	if kind == HIP:
		return RAMP * 8 + turn_dir(5 - side, turns) if side == 0 or side == 5 else -1
	return kind * 8 + turn_dir(5, turns) if side <= 1 else -1


## The low corners (bits 0..3, as a slope's: WorldData shapes) of form `form` as the contact shadow sees it: a ramp stands
## there as a slope; what hangs over the floor or leaves its foot open casts none.
static func low_corners(form: int) -> int:
	var low := 0
	match WorldData.form_kind(form):
		RAMP:
			low = 12
		HIP:
			low = 13
		UPPER, NOTCH:
			return 15
	low <<= form >> 2 & 3
	return (low | low >> 4) & 15


## Adds the faces of the block of material `m` and form `form` at `base`; `c` the padded
## cells round it (index `i`), `lean` their shapes as the contact shadow sees them (ChunkMesher.Job), `offsets` the steps to
## its neighbours in DIRS order, `forms` the forms of the padded cells by index, `shade` the contact shadow of its sloping
## top (ChunkMesher._slope_shade).
static func form_faces(buf: MeshBuffers, c: PackedByteArray, lean: PackedByteArray, cov: PackedByteArray, forms: Dictionary,
		offsets: PackedInt32Array, i: int, base: Vector3, m: int, form: int, shade := 0) -> void:
	var turns := form >> 2 & 3
	var none := float(NO_TILES)
	for f: Array in SHAPES.get(WorldData.form_kind(form), []):
		var d := turn_dir(f[0], turns)
		if d >= 0:
			var j := i + offsets[d]
			if cov[c[j]] and (not forms.has(j) or hides(form, forms[j], d)):
				continue
		var pts := []
		for v: Vector3 in f[2]:
			pts.append(turn(v, turns))
		var n: Vector3 = turn(f[1] + Vector3(0.5, 0, 0.5), turns) - Vector3(0.5, 0, 0.5)
		var flag := 0
		var edges := 0
		var color := Color(1, 1, 1)
		var tile := m * 3 + 1
		var uv_face := d
		if n == Vector3.ZERO:
			# The slope: its normal from its corners, its tile the top's (or the
			# underside's), textured in its own plane (world.gdshader plane_texel).
			var a: Vector3 = pts[0]
			n = (pts[1] - a).cross(pts[2] - a).normalized()
			if n.y < 0.0:
				n = -n
			if (form & 3) == UPPER:
				n = -n
			flag = SLOPE
			tile = m * 3 + (2 if n.y < 0.0 else 0)
			uv_face = FACE_TOP if n.y > 0.0 else FACE_BOTTOM
			if n.y > 0.0 and shade != 0:
				edges = shade & 255
				color = shaded(color, shade >> 8)
		elif n.y > 0.5:
			tile = m * 3
			uv_face = FACE_TOP
		elif n.y < -0.5:
			tile = m * 3 + 2
			uv_face = FACE_BOTTOM
		else:
			uv_face = DIRS.find(Vector3i(roundi(n.x), 0, roundi(n.z)))
			if d >= 0:
				# The contact shadow of the ground at its foot and of the walls at its ends.
				var at := i + offsets[d]
				var s := offsets[4 if d < 2 else 0]
				if cov[c[at + offsets[3]]]:
					edges = CONTACT << EDGE_S
				if cov[c[at - s]] and lean[at - s] & 15 == 0:
					edges |= CONTACT << EDGE_W
				if cov[c[at + s]] and lean[at + s] & 15 == 0:
					edges |= CONTACT << EDGE_E
		var uvs := []
		var vs := []
		for v: Vector3 in pts:
			uvs.append(face_uv(uv_face, v))
			vs.append(base + v)
		_wound(buf, vs, n, uvs, color, Vector2(pack(tile, edges, flag), none))
