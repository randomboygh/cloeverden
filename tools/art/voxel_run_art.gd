extends RefCounted
## The voxel models of what the salmon run gives (animals/fish, animals/roe): the male in his spawning dress, the
## female full of roe, a skein of the red roe, a wooden bowl of it salted and a flatbread with it. See voxel_art.gd.

const VoxelModel := preload("res://src/client/view/voxel_model.gd")

## The colours of the run's fish (tools/art/animals/salmon_run.py, SOCKEYE): the male's back, side and belly, the
## female's, their heads, the pale hooked jaw, the eye.
const RED := [Color8(142, 34, 30), Color8(200, 56, 46), Color8(224, 104, 90)]
const ROSE := [Color8(150, 57, 47), Color8(194, 90, 72), Color8(240, 160, 112)]
const GREEN := Color8(110, 142, 68)
const OLIVE := Color8(122, 138, 84)
const JAW := Color8(210, 216, 168)
const EYE := Color(0.08, 0.08, 0.08)
## The roe: a bead in the light, one in the shade, one with a gleam on it.
const ROE := [Color8(232, 88, 40), Color8(184, 50, 26), Color8(255, 176, 120)]
const BOWL := Color8(172, 116, 62)
const BOWL_DARK := Color8(134, 84, 40)
const CRUST := Color(0.72, 0.5, 0.26)
const CRUMB := Color(0.84, 0.66, 0.38)


## The model `name` of these, null for another.
static func thing(name: String) -> VoxelModel:
	match name:
		"spawning_salmon":
			return _fish(RED, GREEN, true)
		"roe_salmon":
			return _fish(ROSE, OLIVE, false)
		"salmon_roe":
			return _roe()
		"salted_roe":
			return _bowl()
		"roe_flatbread":
			return _flatbread()
	return null


## A salmon of the run lying on its side, head to the east: `coat` its back, side and belly, the head of `head`; `male`
## with a hump and a hooked jaw, the female with a full belly.
static func _fish(coat: Array, head: Color, male: bool) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-4, 2):
		var back := 1 if x < -2 else 2
		var belly := 1 if x < -2 or male else 2
		for z in range(-back, belly + 1):
			m.set_voxel(Vector3i(x, 0, z), coat[0] if z == -back else (coat[2] if z == belly else coat[1]))
		if x > -4:
			m.set_voxel(Vector3i(x, 1, 0), coat[1])
			m.set_voxel(Vector3i(x, 1, -1), coat[0])
	if male:
		for x in range(-1, 2):
			m.set_voxel(Vector3i(x, 1, -2), coat[0])
	for x in range(2, 4):
		for z in range(-1, 2):
			m.set_voxel(Vector3i(x, 0, z), JAW if z == 1 else head)
		m.set_voxel(Vector3i(x, 1, 0), head)
	m.set_voxel(Vector3i(3, 1, 0), EYE)
	m.set_voxel(Vector3i(4, 0, 0), head)
	if male:
		m.set_voxel(Vector3i(4, 0, 1), JAW)
	for z in range(-1, 2):
		m.set_voxel(Vector3i(-5, 0, z), coat[0])
	m.set_voxel(Vector3i(-6, 0, -2), coat[0])
	m.set_voxel(Vector3i(-6, 0, 2), coat[0])
	return m


## Whether the bead at `x`, `z` of level `y` lies in the shade, in the light or gleams (an index of ROE).
static func _bead(x: int, y: int, z: int) -> int:
	return 2 if posmod(x * 2 + z * 3 + y, 7) == 0 else posmod(x + z + y, 2)


## A skein of roe lying: two lobes of beads.
static func _roe() -> VoxelModel:
	var m := VoxelModel.new()
	for lobe: Array in [[-1.0, -0.5, 2.7, 1.7], [1.0, 1.6, 2.1, 1.3]]:
		for z in range(-3, 4):
			for x in range(-4, 4):
				var d := Vector2((x + 0.5 - lobe[0]) / lobe[2], (z + 0.5 - lobe[1]) / lobe[3]).length()
				if d <= 1.0:
					m.set_voxel(Vector3i(x, 0, z), ROE[_bead(x, 0, z)])
				if d <= 0.62:
					m.set_voxel(Vector3i(x, 1, z), ROE[_bead(x, 1, z)])
	return m


## A low wooden bowl heaped with roe.
static func _bowl() -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(-3, 3):
		for x in range(-3, 3):
			var d := Vector2(x + 0.5, z + 0.5).length()
			if d <= 1.6:
				m.set_voxel(Vector3i(x, 0, z), BOWL_DARK)
			if d <= 2.6:
				m.set_voxel(Vector3i(x, 1, z), BOWL_DARK if x > 0 or z > 1 else BOWL)
				m.set_voxel(Vector3i(x, 2, z), ROE[_bead(x, 2, z)] if d < 1.9 else BOWL)
			if d <= 1.3:
				m.set_voxel(Vector3i(x, 3, z), ROE[_bead(x, 3, z)])
	return m


## A flatbread lying flat, the roe spread over it to a rim of crust.
static func _flatbread() -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(-3, 3):
		for x in range(-3, 3):
			if (x == -3 or x == 2) and (z == -3 or z == 2):
				continue
			m.set_voxel(Vector3i(x, 0, z), CRUST)
			var d := Vector2(x + 0.5, z + 0.5).length()
			if d <= 2.0:
				m.set_voxel(Vector3i(x, 1, z), ROE[_bead(x, 1, z)])
			elif absi(x * 2 + 1) < 5 and absi(z * 2 + 1) < 5:
				m.set_voxel(Vector3i(x, 1, z), CRUMB)
	return m
