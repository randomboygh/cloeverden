extends RefCounted
## Voxel models of the mountains' beasts (backlog 2ав line 13): the marmots' burrow, the pika's stack of hay and the eagle's nest,
## bare and with what lies in them, and the snow leopard's lay under a rock. Called by `VoxelArt.prop`; one cell is 8 voxels,
## the front to the south (z grows to the viewer), y up.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const DenArt := preload("res://tools/art/voxels/voxel_den_art.gd")

const SCREE: Array[Color] = [Color(0.56, 0.5, 0.42), Color(0.47, 0.42, 0.35), Color(0.64, 0.58, 0.5)]
const HAY: Array[Color] = [Color(0.6, 0.62, 0.3), Color(0.5, 0.53, 0.25), Color(0.71, 0.71, 0.39)]
const PETALS: Array[Color] = [Color(0.86, 0.74, 0.3), Color(0.68, 0.46, 0.68), Color(0.84, 0.82, 0.76)]
const TWIGS: Array[Color] = [Color(0.45, 0.35, 0.26), Color(0.37, 0.28, 0.2), Color(0.55, 0.45, 0.34)]
const LINING: Array[Color] = [Color(0.62, 0.56, 0.36), Color(0.53, 0.47, 0.3), Color(0.7, 0.64, 0.44)]
const PLUME := Color(0.33, 0.22, 0.14)
const PLUME_LIT := Color(0.47, 0.33, 0.2)
const QUILL := Color(0.88, 0.84, 0.74)
const TUFT := Color(0.74, 0.72, 0.68)


## The model by its name, null for one not drawn here; `<name>_snow`: under the winter's snow.
static func prop(model: String) -> VoxelModel:
	if model.ends_with("_snow"):
		var bare := prop(model.trim_suffix("_snow"))
		return DenArt._snowed(bare) if bare != null else null
	match model:
		"marmot_burrow":
			return marmot_burrow()
		"leopard_lay":
			return leopard_lay()
		"pika_hay":
			return pika_hay(0)
		"pika_hay_1", "pika_hay_2", "pika_hay_3":
			return pika_hay(int(model.right(1)))
		"eagle_nest":
			return eagle_nest(0)
		"eagle_nest_1", "eagle_nest_2", "eagle_nest_3":
			return eagle_nest(int(model.right(1)))
	return null


## The marmots' burrow: a wide low swell of trodden earth and grass they look round from, a round hole in it, stones they dug out.
static func marmot_burrow() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 24:
		for z in 22:
			var h := DenArt._hill(x, z, Vector2(12, 10), 11.5, 9.5, 6.5, 7.0)
			for y in h:
				m.set_voxel(Vector3i(x, y, z), DenArt._of(DenArt.TURF if y > 2 and z < 11 or DenArt._dice(x / 2, z / 2, 3) < 0.2 else SCREE, x, y, z))
			var fan := DenArt._hill(x, z, Vector2(12, 16), 9.0, 6.0, 5.5, 2.0)
			for y in range(h, fan):
				m.set_voxel(Vector3i(x, y, z), DenArt._of(SCREE, x, y, z))
	DenArt._mouth(m, 9, 6, 5, 9, 16, SCREE)
	DenArt._box(m, Vector3i(4, 1, 14), Vector3i(3, 2, 3), DenArt.STONE[0])
	DenArt._box(m, Vector3i(18, 1, 13), Vector3i(3, 3, 2), DenArt.STONE[1])
	DenArt._box(m, Vector3i(17, 1, 16), Vector3i(2, 1, 2), DenArt.STONE[2])
	return m


## The pika's store between two stones: a heap of dried grass and flowers, higher the fuller it is.
static func pika_hay(full := 0) -> VoxelModel:
	var m := VoxelModel.new()
	for t: Array in [[Vector3i(0, 0, 3), Vector3i(4, 5, 7), 0], [Vector3i(1, 5, 4), Vector3i(3, 2, 5), 2], [Vector3i(11, 0, 2), Vector3i(4, 4, 6), 1],
			[Vector3i(11, 4, 3), Vector3i(3, 1, 4), 2], [Vector3i(4, 0, 0), Vector3i(7, 6, 3), 0], [Vector3i(5, 6, 0), Vector3i(5, 2, 3), 2]]:
		DenArt._box(m, t[0], t[1], DenArt.STONE[t[2]])
	var high: float = [1.0, 3.4, 5.6, 8.0][full]
	for x in range(3, 13):
		for z in range(2, 14):
			var d := Vector2((x + 0.5 - 7.8) / 5.2, (z + 0.5 - 7.6) / 6.0).length()
			if d >= 1.0 or full == 0 and DenArt._dice(x, z, 2) < 0.45:
				continue
			var top := maxi(1, roundi(high * pow(1.0 - d * d, 0.6) + DenArt._dice(x, z, 9) * 0.8 - 0.4))
			for y in top:
				var tone := DenArt._of(HAY, x + z / 3, 0, y) if DenArt._dice(x, z, y + 60) > 0.07 else PETALS[(x + z) % 3]
				m.set_voxel(Vector3i(x, y, z), tone * (0.8 if y < top - 2 else 1.0))
	# Blades that stick out of it.
	for i in full * 4:
		var out := Vector2.from_angle(TAU * i / (full * 4.0) + 0.3)
		var at := Vector2i((Vector2(7.8, 7.6) + out * Vector2(4.6, 5.8)).floor())
		for k in 2:
			m.set_voxel(Vector3i(at.x, 1 + k, at.y + k * int(out.y > 0.0)), HAY[(i + k) % 3])
	return m


## The eagle's nest: a broad low heap of branches laid across one another, a lined hollow in it, `feathers` lying there.
static func eagle_nest(feathers := 0) -> VoxelModel:
	var m := VoxelModel.new()
	var mid := Vector2(12, 11)
	for x in 24:
		for z in 22:
			var off := Vector2((x + 0.5 - mid.x) / 10.5, (z + 0.5 - mid.y) / 9.5)
			var d := off.length() * (1.0 + 0.05 * sin(off.angle() * 7.0))
			if d >= 1.0:
				continue
			var high := 3 if d < 0.55 else 5 if d < 0.86 else 3
			for y in high:
				m.set_voxel(Vector3i(x, y, z), DenArt._of(LINING, x, y, z) if d < 0.55 and y == high - 1 else DenArt._of(TWIGS, x, y, z) * 0.72)
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for ring in 3:
		for i in 13:
			var turn := TAU * (i + ring * 0.4) / 13.0
			var out := Vector2.from_angle(turn)
			var long := dice.randi_range(7, 10)
			var tone := TWIGS[dice.randi() % 3].lightened(0.1 * ring)
			for k in range(-long / 2, long - long / 2):
				var at := mid + out * Vector2(9.6 - ring * 1.1, 8.6 - ring) + out.orthogonal() * k
				m.set_voxel(Vector3i(floori(at.x), ring * 2 + int(k == long / 2 - 1), floori(at.y)), tone)
	for i in feathers:
		var at: Vector3i = [Vector3i(8, 3, 9), Vector3i(12, 3, 12), Vector3i(11, 3, 7)][i]
		for k in 6:
			var along := at + Vector3i(k, 0, 0 if i == 1 else k / 3)
			m.set_voxel(along, QUILL if k == 0 else PLUME_LIT)
			if k > 1:
				m.set_voxel(along + Vector3i(0, 0, 1), PLUME)
	return m


## Where the snow leopard lies up: a slab leaning over a dry floor of grit and old grass, tufts of its fur, a bone.
static func leopard_lay() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 30:
		for z in 22:
			var off := Vector2((x + 0.5 - 15) / 14.5, (z + 0.5 - 12) / 9.5)
			if off.length() * (1.0 + 0.06 * sin(off.angle() * 5.0)) < 1.0:
				m.set_voxel(Vector3i(x, 0, z), DenArt._of(LINING if off.length() < 0.6 and DenArt._dice(x / 2, z, 4) < 0.7 else SCREE, x, 0, z))
	for t: Array in [[Vector3i(1, 0, 1), Vector3i(8, 9, 8), 1], [Vector3i(9, 0, 0), Vector3i(12, 11, 6), 0], [Vector3i(21, 0, 1), Vector3i(8, 7, 9), 1],
			[Vector3i(3, 9, 1), Vector3i(8, 3, 9), 2], [Vector3i(10, 11, 0), Vector3i(12, 3, 9), 2], [Vector3i(21, 7, 1), Vector3i(6, 3, 7), 0]]:
		DenArt._box(m, t[0], t[1], DenArt.STONE[t[2]])
	for p: Vector3i in [Vector3i(12, 1, 14), Vector3i(13, 1, 14), Vector3i(17, 1, 11), Vector3i(18, 1, 11), Vector3i(9, 1, 12)]:
		m.set_voxel(p, TUFT)
	DenArt._bone(m, Vector3i(20, 1, 16), 5)
	return m
