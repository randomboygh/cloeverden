extends RefCounted
## Voxel models of the dry lands' beasts (backlog 2ав line 13): the fennec's burrow and the ostrich's nest, bare and with one
## egg to four in it (prop), and what lies on the ground: an ostrich's egg, an ostrich killed (drop). Called by `VoxelArt.prop`
## and `VoxelArt.drop`; one cell is 8 voxels, the front to the south (z grows to the viewer), y up.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const DenArt := preload("res://tools/art/voxels/voxel_den_art.gd")

const DUNE: Array[Color] = [Color(0.8, 0.65, 0.42), Color(0.7, 0.55, 0.35), Color(0.87, 0.73, 0.5)]
const SCRAPE: Array[Color] = [Color(0.62, 0.47, 0.29), Color(0.54, 0.4, 0.25), Color(0.68, 0.53, 0.34)]
const EGG := Color(0.8, 0.73, 0.59)
const EGG_LIT := Color(0.9, 0.85, 0.73)
const EGG_DIM := Color(0.6, 0.51, 0.38)
const FEATHER := Color(0.2, 0.18, 0.2)
const FEATHER_LIT := Color(0.32, 0.29, 0.32)
const PLUME := Color(0.88, 0.86, 0.82)
const SKIN := Color(0.78, 0.58, 0.5)
const SKIN_DARK := Color(0.62, 0.43, 0.37)
const BILL := Color(0.85, 0.66, 0.4)


## The model by its name, null for one not drawn here.
static func prop(model: String) -> VoxelModel:
	match model:
		"fennec_den":
			return fennec_den()
		"ostrich_nest":
			return ostrich_nest(0)
		"ostrich_nest_1", "ostrich_nest_2", "ostrich_nest_3", "ostrich_nest_4":
			return ostrich_nest(int(model.right(1)))
	return null


static func drop(model: String) -> VoxelModel:
	match model:
		"ostrich_egg":
			var m := VoxelModel.new()
			_egg(m, Vector3i(-2, 0, -2))
			return m
		"ostrich_carcass":
			return ostrich()
	return null


## The fennec's burrow: a low swell of sand with a small round mouth, the sand it threw out before it.
static func fennec_den() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 22:
		for z in 22:
			for y in DenArt._hill(x, z, Vector2(11, 10), 10.5, 9.5, 5.0, 6.0):
				m.set_voxel(Vector3i(x, y, z), DenArt._of(DUNE, x, y, z))
			for y in DenArt._hill(x, z, Vector2(11, 16), 8.0, 5.5, 5.5, 2.0):
				m.set_voxel(Vector3i(x, y, z), DenArt._of(DUNE, x, y, z))
	DenArt._mouth(m, 8, 6, 4, 10, 16, DUNE)
	return m


## The ostrich's nest: a wide shallow scrape with a low rim of thrown-up earth, `eggs` in it.
static func ostrich_nest(eggs := 0) -> VoxelModel:
	var m := VoxelModel.new()
	for x in 20:
		for z in 18:
			var off := Vector2((x + 0.5 - 10) / 9.5, (z + 0.5 - 9) / 8.5)
			var d := off.length() * (1.0 + 0.03 * sin(off.angle() * 7.0))
			if d >= 1.0:
				continue
			var high := 1 if d < 0.68 or d > 0.92 else 2
			for y in high:
				m.set_voxel(Vector3i(x, y, z), DenArt._of(SCRAPE if d < 0.68 else DUNE, x, y, z))
	var spots: Array[Vector3i] = [Vector3i(8, 1, 7), Vector3i(3, 1, 5), Vector3i(12, 1, 6), Vector3i(8, 1, 12)]
	if eggs == 2:
		spots = [Vector3i(4, 1, 6), Vector3i(11, 1, 8)]
	for i in eggs:
		_egg(m, spots[i])
	return m


## An ostrich's egg, five voxels long and as round as so few make it, lying with its north-west corner at `at`: lit on its
## top alone, dim under its middle, so that eggs side by side stay apart.
static func _egg(m: VoxelModel, at: Vector3i) -> void:
	for x in 5:
		for y in 3:
			for z in 4:
				var d := Vector3((x - 2.0) / 2.6, (y - 0.7) / 2.1, (z - 1.5) / 2.2).length()
				if d > 1.0:
					continue
				var top := y == 2 or y == 1 and d < 0.5
				m.set_voxel(at + Vector3i(x, y, z), EGG_LIT if top and x in [1, 2] and z < 3 else (EGG if y > 0 and z < 3 else EGG_DIM))


## An ostrich lying on its side: the round dark body, white plumes behind, the long bare neck and the legs along the ground.
static func ostrich() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 6:
		for x in range(-7, 5):
			for z in range(-4, 4):
				var d := Vector3((x + 1.0) / 6.0, (y - 1.8) / 3.8, (z + 0.5) / 4.0).length()
				if d <= 1.0:
					m.set_voxel(Vector3i(x, y, z), PLUME if x < -5 or y < 2 and x < -3 else (FEATHER_LIT if (x + z + y) % 4 == 0 else FEATHER))
	for i in 9:
		var at := Vector3i(4 + i, 0, 0 - i / 4)
		m.set_voxel(at, SKIN if i % 3 else SKIN_DARK)
		m.set_voxel(at + Vector3i(0, 1, 0), SKIN)
	for x in [13, 14]:
		for y in 2:
			for z in [-3, -2]:
				m.set_voxel(Vector3i(x, y, z), SKIN)
	m.set_voxel(Vector3i(15, 0, -2), BILL)
	m.set_voxel(Vector3i(16, 0, -2), BILL)
	for leg: int in [-3, 1]:
		for i in 7:
			m.set_voxel(Vector3i(leg + i / 3, 0, 4 + i), SKIN if i % 4 else SKIN_DARK)
		m.set_voxel(Vector3i(leg + 3, 0, 10), SKIN_DARK)
	return m
