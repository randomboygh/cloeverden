extends RefCounted
## Voxel models of the swamps' beasts (backlog 2ав line 13): the beaver's lodge and the moose's bed (prop), a moose killed (drop). Called by
## `VoxelArt.prop` and `VoxelArt.drop`; one cell is 8 voxels, the front to the south (z grows to the viewer), y up.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const DenArt := preload("res://tools/art/voxels/voxel_den_art.gd")

const MUD: Array[Color] = [Color(0.36, 0.28, 0.2), Color(0.3, 0.23, 0.16), Color(0.42, 0.33, 0.23)]
const STICKS: Array[Color] = [Color(0.56, 0.43, 0.29), Color(0.47, 0.35, 0.23), Color(0.65, 0.52, 0.36)]
## A stick stripped of its bark, and its gnawed end.
const BARE := Color(0.76, 0.65, 0.46)
const GNAWED := Color(0.86, 0.75, 0.54)
const LEAF := Color(0.4, 0.55, 0.26)
const HIDE := Color(0.34, 0.23, 0.17)
const HIDE_LIT := Color(0.43, 0.3, 0.22)
const HIDE_DARK := Color(0.25, 0.17, 0.13)
const SHIN := Color(0.62, 0.54, 0.45)
const HOOF := Color(0.15, 0.12, 0.11)
const MUZZLE := Color(0.54, 0.45, 0.37)
const ANTLER := Color(0.82, 0.73, 0.55)


## The model by its name, null for one not drawn here; `<name>_snow`: under the winter's snow.
static func prop(model: String) -> VoxelModel:
	match model:
		"beaver_lodge":
			return beaver_lodge()
		"beaver_lodge_snow":
			return DenArt._snowed(beaver_lodge())
		"moose_lay":
			return moose_lay()
	return null


static func drop(model: String) -> VoxelModel:
	return moose() if model == "moose_carcass" else null


## The lodge: a steep heap of sticks on mud, laid every way, pale where they are gnawed, a low dark mouth to the front.
static func beaver_lodge() -> VoxelModel:
	var m := VoxelModel.new()
	var tops := {}
	for x in 32:
		for z in 26:
			var h := DenArt._hill(x, z, Vector2(16, 14), 15.0, 12.5, 9.5, 12.0)
			for y in h:
				m.set_voxel(Vector3i(x, y, z), DenArt._of(MUD, x, y, z))
			tops[Vector2i(x, z)] = h
	DenArt._mouth(m, 12, 8, 6, 15, 24, MUD)
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	# Row over row from the foot to the top, two rows apart with the dark mud between them, so that each stick is seen by
	# itself: long ones lying round the heap, dipping a little one way or the other, then a few laid down its sides.
	for ring in 6:
		var high := ring * 2
		var turn := dice.randf()
		var end := turn + TAU
		while turn < end:
			var long := dice.randi_range(9, 15)
			_stick(m, tops, Vector2.from_angle(turn), long, high, dice.randf_range(-0.2, 0.2), _bark(dice))
			turn += (long + 1.0) / (15.0 - ring * 1.6)
	for i in 11:
		var out := Vector2.from_angle(TAU * i / 11.0 + dice.randf_range(-0.2, 0.2))
		var tone := _bark(dice)
		for k in range(4, 14):
			var at := Vector2i((Vector2(16, 13) + out * k + out.orthogonal() * k * 0.25).floor())
			var y := int(tops.get(at, 0)) + 1
			if y > 2 and not (at.y > 17 and at.x > 10 and at.x < 21):
				m.set_voxel(Vector3i(at.x, y, at.y), tone)
	# A few stand out of it, one with its leaves still on.
	for t: Array in [[Vector3i(9, 10, 8), Vector2(-0.5, -0.2), 6], [Vector3i(21, 10, 8), Vector2(0.6, -0.2), 7], [Vector3i(16, 12, 11), Vector2(0.2, 0.0), 4]]:
		for k in t[2]:
			m.set_voxel(t[0] + Vector3i(roundi(t[1].x * k), k, roundi(t[1].y * k)), GNAWED if k == t[2] - 1 else STICKS[1])
	for leaf: Vector3i in [Vector3i(25, 15, 7), Vector3i(24, 16, 7), Vector3i(26, 16, 7), Vector3i(23, 14, 7), Vector3i(25, 13, 7)]:
		m.set_voxel(leaf, LEAF)
	return m


## The colour of one stick: bark, now and then stripped of it.
static func _bark(dice: RandomNumberGenerator) -> Color:
	return BARE if dice.randf() < 0.28 else STICKS[dice.randi() % 3]


## A stick `long` voxels long laid along the side of the heap of `tops` that `out` looks from, its middle at level `high`,
## one end `tilt` a voxel higher.
static func _stick(m: VoxelModel, tops: Dictionary, out: Vector2, long: int, high: int, tilt: float, tone: Color) -> void:
	for k in range(-long / 2, long - long / 2):
		var y := high + roundi(k * tilt)
		if y < 0:
			continue
		var at := _slope(tops, out, out.orthogonal() * k, y)
		if at.x < 0 or at.y < 0:
			continue
		# Not over the mouth.
		if at.y <= 16 or at.x <= 11 or at.x >= 20 or y >= 6:
			m.set_voxel(Vector3i(at.x, y, at.y), tone)


## The column just outside the heap of `tops` at level `y`, going from its middle by `out`, `aside` from there.
static func _slope(tops: Dictionary, out: Vector2, aside: Vector2, y: int) -> Vector2i:
	var last := Vector2i((Vector2(16, 13) + aside).floor())
	for i in 40:
		var at := Vector2i((Vector2(16, 13) + aside + out * i * 0.5).floor())
		if int(tops.get(at, 0)) <= y:
			return at
		last = at
	return last


## Where a moose lies: a broad oval of moss and grass pressed flat and dark, long blades round it.
static func moose_lay() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 30:
		for z in 22:
			var off := Vector2((x + 0.5 - 15) / 14.5, (z + 0.5 - 11) / 10.5)
			var d := off.length() * (1.0 + 0.07 * sin(off.angle() * 3.0 + 1.0) + 0.05 * sin(off.angle() * 5.0))
			if d >= 1.0:
				continue
			var tones := DenArt.MOSS if d > 0.8 or DenArt._dice(x / 3, z / 2, 7) < 0.35 else DenArt.STRAW
			m.set_voxel(Vector3i(x, 0, z), DenArt._of(tones, x + z / 2, 0, z) * (0.86 if d < 0.55 else 1.0))
			if d > 0.8 and DenArt._dice(x, z, 8) < 0.55:
				for y in range(1, 2 + int(DenArt._dice(x, z, 9) * 4.0)):
					m.set_voxel(Vector3i(x, y, z), DenArt._of(DenArt.TURF if DenArt._dice(x, z, 4) < 0.7 else DenArt.STRAW, x, y, z))
	return m


## A moose lying on its side: the high hump, pale shins along the ground, the heavy muzzle, an antler up.
static func moose() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-9, 8):
		for y in 8:
			for z in range(-5, 4):
				var hump := 1.0 if x > 1 else 0.0
				var d := Vector3((x + 0.5) / 9.0, (y - 2.0) / (4.6 + hump), (z + 1.0) / 4.4).length()
				if d <= 1.0:
					m.set_voxel(Vector3i(x, y, z), HIDE_LIT if y > 4 else (HIDE_DARK if y < 1 or DenArt._dice(x, z, y) < 0.12 else HIDE))
	for i in 9:
		# The neck and the long head on the ground.
		var thick := 3 if i < 5 else 2
		for y in thick:
			for z in range(-1, 2):
				m.set_voxel(Vector3i(7 + i, y, z), MUZZLE if i > 5 else HIDE)
	m.set_voxel(Vector3i(15, 0, 1), HOOF)
	m.set_voxel(Vector3i(11, 2, 1), HOOF)
	for p: Vector3i in [Vector3i(9, 3, -1), Vector3i(9, 4, -2), Vector3i(10, 5, -2), Vector3i(9, 5, -2), Vector3i(8, 5, -2), Vector3i(8, 6, -2), Vector3i(10, 6, -2),
			Vector3i(11, 6, -2), Vector3i(9, 6, -2), Vector3i(7, 7, -2), Vector3i(9, 7, -2), Vector3i(11, 7, -2), Vector3i(12, 7, -2)]:
		m.set_voxel(p, ANTLER)
	for leg: int in [-7, -4, 3, 5]:
		for i in 8:
			m.set_voxel(Vector3i(leg + i / 4, 0, 3 + i), HOOF if i == 7 else (SHIN if i > 1 else HIDE))
			if i < 3:
				m.set_voxel(Vector3i(leg + 1, 0, 3 + i), HIDE)
	return m
