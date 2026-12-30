extends RefCounted
## Voxel models of the zip lines (backlog 2аг line 13, content/tools/zip_line): the three posts, the rope arrow stuck in the
## ground that holds a rope too, the coil of rope as it lies, and the roller that hangs on a rope (ZipRopes). Called by
## `VoxelArt.prop` and `VoxelArt.drop`; one cell is 8 voxels, 16 a world unit. The posts stand on three by three cells, their
## front (the way the rope goes) to the south; the rope is tied over their middle, HIGH voxels up (their items' `zip_high`).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const HIGH := 20
## The middle of the three cells: the first of the two voxels beside it.
const MID := 11
## Where the middle of the roller's wheel is over its lowest voxel.
const WHEEL := 4

const BARK := Color(0.42, 0.29, 0.19)
const BARK_LIGHT := Color(0.52, 0.37, 0.24)
const BARK_DARK := Color(0.32, 0.21, 0.14)
const CUT := Color(0.78, 0.6, 0.38)
const PLANK := Color(0.68, 0.49, 0.3)
const PLANK_DARK := Color(0.56, 0.39, 0.23)
const CORD := Color(0.79, 0.65, 0.43)
const CORD_DARK := Color(0.55, 0.41, 0.25)
const STONES := [Color(0.56, 0.56, 0.58), Color(0.47, 0.47, 0.5), Color(0.64, 0.64, 0.65)]
const COPPER := Color(0.72, 0.42, 0.25)
const COPPER_LIT := Color(0.92, 0.62, 0.38)
const SHAFT := Color(0.6, 0.45, 0.28)
const FEATHER := Color(0.85, 0.82, 0.76)


static func prop(kind: String) -> VoxelModel:
	match kind:
		"zip_post":
			return _post()
		"zip_trestle":
			return _trestle()
		"zip_gate":
			return _gate()
		"rope_arrow_stuck":
			return _stuck()
	return null


static func drop(model: String) -> VoxelModel:
	match model:
		"zip_rope":
			return _coil()
		"zip_rope_wheel":
			return _roller()
		"rope_arrow":
			return _arrow()
	return null


## A post of one log in a ring of stones, a brace against the pull behind it.
static func _post() -> VoxelModel:
	var m := VoxelModel.new()
	_log(m, MID - 1, MID - 1, HIGH + 3, 4)
	_beam(m, Vector3(MID, 0, 1), Vector3(MID, 15, MID - 2), 2)
	for i in 12:
		var a := i * TAU / 12.0
		var r := 4.0 if i % 2 else 3.4
		var p := Vector2(MID + 0.5 + cos(a) * r, MID + 0.5 + sin(a) * r)
		for y in (3 if i % 3 == 0 else 2):
			m.set_voxel(Vector3i(roundi(p.x), y, roundi(p.y)), STONES[(i + y) % 3])
	_wind(m, Vector3i(MID - 2, HIGH - 2, MID - 2), Vector3i(MID + 3, HIGH, MID + 3), true)
	return m


## Trestles: two logs crossed and lashed, held against the pull by a cord to a peg behind.
static func _trestle() -> VoxelModel:
	var m := VoxelModel.new()
	_beam(m, Vector3(1, 0, MID - 1), Vector3(14, HIGH + 4, MID - 1), 3)
	_beam(m, Vector3(20, 0, MID), Vector3(7, HIGH + 4, MID), 3)
	_wind(m, Vector3i(MID - 3, HIGH - 5, MID - 2), Vector3i(MID + 4, HIGH - 1, MID + 3), false)
	for i in 11:
		m.set_voxel(Vector3i(MID, int(lerpf(HIGH - 2, 3, i / 10.0)), MID - 1 - i), CORD if i % 2 else CORD_DARK)
	for y in 5:
		m.set_voxel(Vector3i(MID, y, 0), BARK_DARK)
		m.set_voxel(Vector3i(MID + 1, y, 0), BARK)
	return m


## A gate of two posts and a beam over a platform of planks, the rope in loops under the beam.
static func _gate() -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(2, 16):
		for x in 24:
			var c := PLANK_DARK if z % 4 == 1 else (PLANK if (x + z / 4 * 7) % 9 else PLANK_DARK)
			m.set_voxel(Vector3i(x, 0, z), c)
	_log(m, 1, MID - 1, HIGH + 5, 3)
	_log(m, 20, MID - 1, HIGH + 5, 3)
	for x in 24:
		for y in 3:
			for z in 3:
				m.set_voxel(Vector3i(x, HIGH + 2 + y, MID - 1 + z), CUT if x in [0, 23] else (BARK if (x + z) % 4 else BARK_LIGHT))
	for y in range(HIGH - 1, HIGH + 6):
		for x in [MID - 1, MID + 2]:
			for z in [MID - 2, MID + 2]:
				m.set_voxel(Vector3i(x, y, z), CORD if z > MID else CORD_DARK)
	for x in range(MID - 1, MID + 3):
		for z in range(MID - 2, MID + 3):
			if x in [MID - 1, MID + 2] or z in [MID - 2, MID + 2]:
				m.set_voxel(Vector3i(x, HIGH + 5, z), CORD_DARK)
		m.set_voxel(Vector3i(x, HIGH - 1, MID), CORD)
	return m


## A rope arrow stuck in a clod of earth, leaning back from where it came, the end of the rope lashed under its feathers.
static func _stuck() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 11:
		m.set_voxel(Vector3i(3, y, 2 + y / 3), SHAFT if y % 3 else SHAFT.darkened(0.18))
		m.set_voxel(Vector3i(4, y, 2 + y / 3), SHAFT.darkened(0.1))
	for y in range(9, 13):
		for x in [2, 5]:
			m.set_voxel(Vector3i(x, y, 2 + y / 3), FEATHER if y < 12 else FEATHER.darkened(0.15))
	for x in range(2, 6):
		for z in range(3, 6):
			for y in range(6, 9):
				if x in [2, 5] or z in [3, 5]:
					m.set_voxel(Vector3i(x, y, z), CORD if (x + y + z) % 2 else CORD_DARK)
	for x in range(1, 7):
		for z in range(1, 5):
			if not (x in [1, 6] and z in [1, 4]):
				m.set_voxel(Vector3i(x, 0, z), BARK if (x + z) % 3 else BARK_LIGHT)
	return m


## A coil of rope lying on its side, the roller on top of it.
static func _coil() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 3:
		for x in range(-5, 6):
			for z in range(-5, 6):
				var d := Vector2(x, z).length()
				if d < 2.4 or d > 5.2:
					continue
				m.set_voxel(Vector3i(x, y, z), CORD if (int(d) + y + int(atan2(z, x) * 3.0)) % 2 else CORD_DARK)
	for x in range(-2, 3):
		for z in range(-2, 3):
			if absi(x) + absi(z) < 4:
				m.set_voxel(Vector3i(x, 3, z), COPPER_LIT if x + z < 0 else COPPER)
	return m


## The roller: a copper wheel over the rope (its middle WHEEL voxels up), a cord down to a wooden bar for the hands.
static func _roller() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-1, 2):
		for y in range(-1, 2):
			if x == 0 or y == 0:
				m.set_voxel(Vector3i(x, WHEEL + y, 0), COPPER_LIT if y == 1 or x == -1 else COPPER)
	for y in range(1, WHEEL - 1):
		m.set_voxel(Vector3i(0, y, 0), CORD_DARK)
	for x in range(-4, 5):
		m.set_voxel(Vector3i(x, 0, 0), PLANK if x % 2 else CUT)
	return m


## A rope arrow lying flat: a stout shaft, a long flint head, a loop of cord behind it.
static func _arrow() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-6, 4):
		m.set_voxel(Vector3i(x, 0, 0), SHAFT)
	for x in range(4, 7):
		m.set_voxel(Vector3i(x, 0, 0), STONES[1])
	for z in [-1, 1]:
		m.set_voxel(Vector3i(4, 0, z), STONES[2])
		for x in [-6, -5]:
			m.set_voxel(Vector3i(x, 0, z), FEATHER)
	for x in range(-3, 2):
		for z in [-1, 1]:
			m.set_voxel(Vector3i(x, 0, z), CORD if x % 2 else CORD_DARK)
		m.set_voxel(Vector3i(x, 1, 0), CORD_DARK if x % 2 else CORD)
	return m


## A log `wide` voxels across standing from the ground to `top`, its corner at `x`, `z`.
static func _log(m: VoxelModel, x: int, z: int, top: int, wide: int) -> void:
	for y in top + 1:
		for i in wide:
			for k in wide:
				var corner := i in [0, wide - 1] and k in [0, wide - 1]
				if wide > 3 and corner:
					continue
				var c := BARK if (i * 3 + k * 5 + y / 5) % 4 else BARK_LIGHT
				if (y + i * 2 + k) % 11 == 0:
					c = BARK_DARK
				if y == top:
					c = BARK_LIGHT if i in [0, wide - 1] or k in [0, wide - 1] else CUT
				m.set_voxel(Vector3i(x + i, y, z + k), c)


## A log `wide` voxels across from `a` to `b`, its ends cut.
static func _beam(m: VoxelModel, a: Vector3, b: Vector3, wide: int) -> void:
	var n := int((b - a).length() * 1.5)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var c := CUT if i <= 1 or i >= n - 1 else (BARK if (i / 3) % 3 else BARK_LIGHT)
		for x in wide:
			for y in wide:
				for z in wide:
					m.set_voxel(Vector3i(roundi(p.x) + x, roundi(p.y) + y, roundi(p.z) + z), c.darkened(0.12) if z == 0 and c != CUT else c)


## Turns of cord round the box from `lo` to `hi`, its upright edges left out when `round`.
static func _wind(m: VoxelModel, lo: Vector3i, hi: Vector3i, round: bool) -> void:
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			for z in range(lo.z, hi.z + 1):
				var on_x := x in [lo.x, hi.x]
				var on_z := z in [lo.z, hi.z]
				if (on_x or on_z) and not (round and on_x and on_z):
					m.set_voxel(Vector3i(x, y, z), CORD if (x + y + z) % 2 else CORD_DARK)
