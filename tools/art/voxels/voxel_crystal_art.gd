extends RefCounted
## The voxel models of the rock crystal's druses (resources/caves, the crystal cave): a few
## six-sided points of pale, almost white crystal growing out of a little heap of dark rubble,
## the middle one upright and the others leaning out (after the user's reference of
## 2026-12-20). ChunkMesher draws one of them in place of each crystal cell's cube (the
## material's `models`, ModelCells), upright on a floor, upside down under a roof. Drawn for
## tools/art/make_models.gd; not loaded by the game.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## The facets from the lit one to the shaded one, the dark line along the points' edges and
## the rubble at their foot.
const WHITE := Color8(244, 244, 250)
const LIGHT := Color8(214, 212, 230)
const MID := Color8(156, 152, 180)
const DARK := Color8(96, 92, 122)
const EDGE := Color8(64, 58, 86)
const RUBBLE := Color8(58, 46, 54)
const RUBBLE_LIGHT := Color8(84, 68, 76)

## The druses by their model's name: their points, each [x, z of its foot (voxels from the
## middle), lean along x, lean along z (voxels a voxel up), length, radius, turn of its six
## sides (sixths of a half turn)].
const DRUSES := {
	"crystal_druse_1": [
		[0.0, -0.5, 0.0, -0.05, 12, 2.6, 0.0], [-3.0, 0.5, -0.7, 0.12, 8, 2.3, 0.5],
		[3.0, 0.5, 0.7, 0.12, 8, 2.3, 0.5], [-1.0, 2.5, -0.2, 0.45, 5, 1.7, 0.2],
		[1.5, 2.5, 0.3, 0.4, 4, 1.5, 0.1]],
	"crystal_druse_2": [
		[-1.0, 0.0, -0.18, 0.0, 11, 2.5, 0.2], [2.3, -0.5, 0.5, -0.1, 9, 2.3, 0.6],
		[-3.2, 1.2, -0.8, 0.2, 6, 1.8, 0.1], [1.2, 2.5, 0.25, 0.5, 5, 1.7, 0.4]],
	"crystal_druse_3": [
		[0.0, 0.0, 0.05, 0.0, 8, 2.5, 0.4], [-2.5, -1.0, -0.6, -0.15, 7, 2.0, 0.0],
		[2.5, 1.0, 0.6, 0.25, 7, 1.9, 0.2], [0.0, 2.5, 0.0, 0.5, 4, 1.5, 0.5]],
}

## Voxels a model reaches from its middle along x and z.
const REACH := 10
## How high a point may reach, in voxels.
const TALLEST := 16
## The share of a point's length that is its upright body; the rest narrows to the tip.
const BODY := 0.55


## The druse `name` (DRUSES), centred on the middle of its cell, the floor at 0; null for none.
static func druse(name: String) -> VoxelModel:
	if not DRUSES.has(name):
		return null
	var m := VoxelModel.new()
	for point: Array in DRUSES[name]:
		_point(m, point)
	_rubble(m)
	return m


## One six-sided point grown into `m` (see DRUSES): its facets shaded by how they face the light
## (from the south and a little from the east), lit to white toward the tip, a dark line
## along the edges between the shaded facets.
static func _point(m: VoxelModel, p: Array) -> void:
	var length: float = p[4]
	var radius: float = p[5]
	var turn: float = p[6] * PI / 3.0
	for y in TALLEST:
		var t := float(y)
		if t > length:
			break
		var cx: float = p[0] + p[2] * t
		var cz: float = p[1] + p[3] * t
		var r := radius if t < length * BODY else radius * (length - t) / (length * (1.0 - BODY))
		r = maxf(r, 0.4)
		for z in range(-REACH, REACH):
			for x in range(-REACH, REACH):
				var u := x + 0.5 - cx
				var v := z + 0.5 - cz
				var a := atan2(v, u) - turn
				var far := Vector2(u, v).length()
				var d := 0.0
				for k in 6:
					d = maxf(d, cos(a - k * PI / 3.0) * far)
				if d > r:
					continue
				var side := fposmod(a / (PI / 3.0) + 0.5, 6.0)
				var facet := floorf(side) * PI / 3.0 + turn
				var light := 0.55 * sin(facet) + 0.35 * cos(facet)
				var c := WHITE if light > 0.45 else (LIGHT if light > 0.05 else (MID if light > -0.4 else DARK))
				if t > length * BODY and light > 0.3:
					c = WHITE
				if d > r - 0.9 and absf(fposmod(side, 1.0) - 0.5) > 0.38:
					c = EDGE if c == MID or c == DARK else MID
				m.set_voxel(Vector3i(x, y, z), c, false, true)


## A low heap of dark rubble round the points' foot, a voxel high, with gaps.
static func _rubble(m: VoxelModel) -> void:
	for z in range(-5, 5):
		for x in range(-6, 6):
			var p := Vector3i(x, 0, z)
			if m.voxels.has(p) or x * x * 0.6 + z * z >= 20.0 or posmod(x * 7 + z * 13, 5) == 0:
				continue
			m.set_voxel(p, RUBBLE_LIGHT if posmod(x + z, 3) != 0 else RUBBLE)
