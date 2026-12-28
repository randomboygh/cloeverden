extends RefCounted
## The voxel models of what the salmon run gives (animals/fish, animals/roe): the males in their spawning dress and the
## females full of roe of the three salmon, a skein of the red roe, a wooden bowl of it salted and a flatbread with it. See
## voxel_art.gd.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## The run's fish by model: the back, the side and the belly, the head, the spots (null for none), how high the hump is over
## the back (0 for a female, whose belly is full instead); the colours of tools/art/animals/small_fish.py.
const FISH := {
	"spawning_sockeye": [[Color8(142, 34, 30), Color8(200, 56, 46), Color8(224, 104, 90)], Color8(110, 142, 68), null, 1],
	"roe_sockeye": [[Color8(150, 57, 47), Color8(194, 90, 72), Color8(240, 160, 112)], Color8(122, 138, 84), null, 0],
	"spawning_atlantic": [[Color8(122, 82, 48), Color8(181, 108, 56), Color8(221, 156, 88)], Color8(138, 106, 56), Color8(74, 28, 22), 1],
	"roe_atlantic": [[Color8(110, 98, 80), Color8(160, 140, 112), Color8(240, 160, 112)], Color8(140, 122, 88), Color8(60, 50, 40), 0],
	"spawning_pink": [[Color8(109, 118, 96), Color8(185, 138, 146), Color8(232, 226, 210)], Color8(118, 130, 94), Color8(69, 76, 60), 2],
	"roe_pink": [[Color8(112, 124, 102), Color8(169, 176, 160), Color8(240, 160, 112)], Color8(127, 138, 104), Color8(74, 82, 66), 0],
}
## The pale hooked jaw, the eye.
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
	if FISH.has(name):
		var f: Array = FISH[name]
		return _fish(f[0], f[1], f[2], f[3])
	match name:
		"salmon_roe":
			return _roe()
		"salted_roe":
			return _bowl()
		"roe_flatbread":
			return _flatbread()
	return null


## A salmon of the run lying on its side, head to the east: `coat` its back, side and belly, the head of `head`, spotted with
## `spot` (null for none); a male with a hump `hump` high and a hooked jaw, a female (0) with a full belly.
static func _fish(coat: Array, head: Color, spot: Variant, hump: int) -> VoxelModel:
	var m := VoxelModel.new()
	var male := hump > 0
	for x in range(-4, 2):
		var back := 1 if x < -2 else 2
		var belly := 1 if x < -2 or male else 2
		for z in range(-back, belly + 1):
			var c: Color = coat[0] if z == -back else (coat[2] if z == belly else coat[1])
			m.set_voxel(Vector3i(x, 0, z), spot if spot != null and z < belly and posmod(x * 2 + z, 5) == 0 else c)
		if x > -4:
			m.set_voxel(Vector3i(x, 1, 0), spot if spot != null and posmod(x, 3) == 0 else coat[1])
			m.set_voxel(Vector3i(x, 1, -1), spot if spot != null and posmod(x, 3) == 1 else coat[0])
	for h in hump:
		for x in range(-1 - h, 2 - h):
			m.set_voxel(Vector3i(x, 1 if h == 0 else 0, -2 - h), coat[0])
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
