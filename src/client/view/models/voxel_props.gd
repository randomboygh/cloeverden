extends RefCounted
## The voxel models of things: read from `content/<mod>/models/<model>.png` (an item's
## `model`, see VoxelModel.from_image), drawn once by `tools/art/voxels/voxel_art.gd` and
## written by `tools/art/make_models.gd`, so a mod paints its own. Here only what the engine
## makes itself: a clod of a block's colour, the sack a death leaves and the bundle of a
## thing without a model (the boxes a placed thing takes are Placed.footprint's).

const Content := preload("res://src/shared/content/content.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const Items := preload("res://src/shared/content/items.gd")
const RES := VoxelModel.RES
## A torch hung on a wall leans out of it a voxel every this many rows (hung).
const LEAN := 4

## Models read, by their file.
static var _read := {}


## The model of a thing placed on cells by its item's `prop`, not turned (16 voxels a
## world unit, the front to the south, the file's pixels as voxel columns), a plain
## crate for a prop without a model file.
static func prop(kind: String) -> VoxelModel:
	var item := Items.get_item(Items.with_prop(kind))
	# Set down it may have a model of its own (`placed_model`: a note hangs flat, lies rolled up).
	var m := of_item(item, false) if item.get("placed_model", "") == "" else of_item(item, false, "", item.placed_model)
	if m == null:
		return crate()
	if Items.in_wall(item):
		var key := "two-faced|" + kind
		if not _read.has(key):
			_read[key] = two_faced(m)
		return _read[key]
	return m


## The model of a thing of prop `kind` with `n` things seen in it (its item's `fill_models`: a nest with its eggs,
## `<model>_<n>`), its plain one when there is none.
static func filled(kind: String, n: int) -> VoxelModel:
	var item := Items.get_item(Items.with_prop(kind))
	var m := of_item(item, false, "_%d" % n, item.get("placed_model", ""))
	return m if m != null else prop(kind)


## Upright leaf model `m` (a door's, a window's) alike from both sides (user 2026-11-27: the
## back had no handle): its front half (south of the middle of its leaf, the layers along z
## holding a quarter of the voxels of the fullest one at least, and what stands before them:
## the handle) mirrored across that middle onto the back.
static func two_faced(m: VoxelModel) -> VoxelModel:
	var count := {}
	var most := 0
	for p: Vector3i in m.voxels:
		count[p.z] = count.get(p.z, 0) + 1
		most = maxi(most, count[p.z])
	var lo := 1 << 20
	var hi := -(1 << 20)
	for z: int in count:
		if count[z] * 4 >= most:
			lo = mini(lo, z)
			hi = maxi(hi, z)
	if lo > hi:
		return m
	# Twice the middle, so an odd leaf keeps its middle layer.
	var mid2 := lo + hi
	var out := VoxelModel.new()
	for p: Vector3i in m.voxels:
		if p.z * 2 >= mid2:
			out.set_voxel(p, m.voxels[p], m.foliage.has(p))
			out.set_voxel(Vector3i(p.x, p.y, mid2 - p.z), m.voxels[p], m.foliage.has(p))
	return out


## The model of item `item` lying on the ground, centred on the origin (see
## WorldData.drops), null without a model file.
static func drop(item: Dictionary) -> VoxelModel:
	return of_item(item, true)


## The model of `item`'s `model` from its mod's `models/` folder, null for none; `suffix` names
## another form of it beside it (`<model><suffix>.png`: a fertiliser's `_bed`, its crumbs on a bed); `model`
## another model of its mod in the place of its own (its `placed_model`).
static func of_item(item: Dictionary, centred: bool, suffix := "", model := "") -> VoxelModel:
	var name: String = item.get("model", "") if model == "" else model
	if name == "":
		return null
	name += suffix
	var path := model_path(item, name)
	# A model centred on the origin (a drop) and one at its corner (placed) are two.
	var key := path + ("|centred" if centred else "|corner")
	if not _read.has(key):
		var img := Content.picture(path)
		_read[key] = VoxelModel.from_image(img, centred) if img != null else null
	return _read[key]


## Model `m` of item `rec` dyed with dye `dye`, its trim (`model_trim`) in the colours it has on dyed wood.
static func dyed(m, rec: Dictionary, dye: String):
	return m.recoloured(rec.get("model_trim", []), rec.get("dyed_trim", [])) \
		.dyed(rec.get("model_cloth", []), Items.dye_shades(dye), rec.get("dye_strength", 0.75))


## The model of light `item` set down standing on a cell (Placed.lights), centred on the
## origin, the ground at 0: its model as it lies on the ground when it stands already (a
## candle, a lantern, a pumpkin lantern: not more than twice as wide as high), else stood up on its long side, the end with more voxels (a
## torch's head) on top; a bundle without a model.
static func standing(item: Dictionary) -> VoxelModel:
	var key := "standing|%s" % item.get("id", "")
	if _read.has(key):
		return _read[key]
	var m: VoxelModel = of_item(item, true)
	if m == null or m.voxels.is_empty():
		m = bundle()
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for p: Vector3i in m.voxels:
		lo = lo.min(p)
		hi = hi.max(p)
	var size := hi - lo + Vector3i.ONE
	var out := m
	if size.y * 2 < maxi(size.x, size.z):
		var along_x := size.x >= size.z
		var a0 := lo.x if along_x else lo.z
		var a1 := hi.x if along_x else hi.z
		var w_mid := ((lo.z + hi.z) if along_x else (lo.x + hi.x)) / 2
		var y_mid := (lo.y + hi.y) / 2
		var high := 0
		for p: Vector3i in m.voxels:
			high += 1 if 2 * (p.x if along_x else p.z) > a0 + a1 else -1
		out = VoxelModel.new()
		for p: Vector3i in m.voxels:
			var a := p.x if along_x else p.z
			var w := p.z if along_x else p.x
			out.set_voxel(Vector3i(w - w_mid, a - a0 if high >= 0 else a1 - a, p.y - y_mid), m.voxels[p])
	_read[key] = out
	return out


## The iron of a hung light's bracket, chain and hook (hung), and its lit side.
const IRON := Color(0.22, 0.21, 0.23)
const IRON_LIT := Color(0.36, 0.34, 0.35)
## Voxels a cell (VoxelModel: 16 a world unit, a cell half of one).
const CELL_VOXELS := 8


## Light `item` hung (Placed.hang_of, backlog 2з item 4), centred on its cell's middle, its floor at 0:
## {"model": its standing model with the iron that holds it, "top": the voxel point its flame burns at, "mid":
## its middle, "low": low in it (a fire inside, `glow_inside`)}. On a wall (`ceiling` false) the wall is to the
## north (-z; turned by the caller, the side the light hangs on): a tall one (a torch) leans out of an iron
## ring on a bracket, a box (a lantern, a jar) hangs from an arm out of the wall. From a ceiling it hangs on a
## chain from the cell's top, its bottom at the cell's floor when `low` (the cell under it solid), else lower.
## One with a model of its own hung (`<model>_hung`: a basket on its cords) hangs by its top and reaches down as far as it
## does, `bare` as its `bare_model`.
static func hung(item: Dictionary, ceiling: bool, low: bool, bare := false) -> Dictionary:
	var key := "hung|%s|%s|%s|%s" % [item.get("id", ""), ceiling, low, bare]
	if _read.has(key):
		return _read[key]
	var own: VoxelModel = of_item(item, true, "", item.get("bare_model", "")) if bare else of_item(item, true, "_hung")
	var basket := own != null
	var m := own if basket else standing(item)
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for p: Vector3i in m.voxels:
		lo = lo.min(p)
		hi = hi.max(p)
	var high := hi.y - lo.y + 1
	var half := CELL_VOXELS / 2
	var out := VoxelModel.new()
	var lean := not ceiling and _stood_up(item)
	var shift := Vector3i.ZERO
	if ceiling:
		# A chain from the ceiling down to its top. No plate where it is fixed: with the ceiling left out by the view
		# in layers or the build mode's cut its top is seen from above, and a plate was a black square over the light.
		var top_y := half if not low else maxi(half, high)
		if basket:
			top_y = CELL_VOXELS - 2
		shift = Vector3i(0, top_y - hi.y, 0)
		for y in range(hi.y + shift.y + 1, CELL_VOXELS):
			out.set_voxel(Vector3i(0, y, 0), IRON_LIT if y % 2 == 0 else IRON)
	elif lean:
		# A torch: its foot in a ring on a bracket, leaning out one voxel every LEAN rows.
		shift = Vector3i(0, 2 - lo.y, -half + 3 - lo.z)
		var ring := 2 + 1
		for y in range(ring - 1, ring + 2):
			out.set_voxel(Vector3i(0, y, -half), IRON)
		for z in range(-half + 1, -half + 3):
			out.set_voxel(Vector3i(0, ring, z), IRON_LIT)
		# Its sides only: the handle shows between them.
		for z in range(lo.z + shift.z, hi.z + shift.z + 1):
			out.set_voxel(Vector3i(lo.x - 1, ring, z), IRON)
			out.set_voxel(Vector3i(hi.x + 1, ring, z), IRON)
	elif basket:
		# A basket: its front half against the wall, on a hook (its back left out below).
		shift = Vector3i(0, CELL_VOXELS - 3 - hi.y, -half)
		for x in 2:
			out.set_voxel(Vector3i(x, hi.y + shift.y + 1, -half), IRON)
			out.set_voxel(Vector3i(x, hi.y + shift.y + 1, -half + 1), IRON_LIT)
	else:
		# A box: hangs from a hook at the end of an arm out of the wall, a voxel clear of it.
		shift = Vector3i(0, 2 - lo.y, maxi(0, -half + 2 - lo.z))
		var arm := hi.y + shift.y + 2
		for y in range(arm - 2, arm + 1):
			out.set_voxel(Vector3i(0, y, -half), IRON)
		for z in range(-half + 1, shift.z + 1):
			out.set_voxel(Vector3i(0, arm, z), IRON_LIT)
		out.set_voxel(Vector3i(0, arm - 1, shift.z), IRON)
	var tops := Vector3.ZERO
	var n := 0
	for p: Vector3i in m.voxels:
		var q := p + shift
		if basket and not ceiling and p.z < 0:
			continue
		if lean:
			q.z += (p.y - lo.y) / LEAN
		out.set_like(q, m, p)
		if p.y == hi.y:
			tops += Vector3(q) + Vector3(0.5, 1.0, 0.5)
			n += 1
	var top := tops / maxf(1.0, float(n))
	var bottom := float(lo.y + shift.y)
	var mid := Vector3(top.x, bottom + high * 0.5, top.z)
	var found := {"model": out, "top": top, "mid": mid, "low": Vector3(top.x, bottom + high * 0.4, top.z)}
	_read[key] = found
	return found


## Whether light `item`'s model lies on its side and is stood up to stand (standing: a torch).
static func _stood_up(item: Dictionary) -> bool:
	var m: VoxelModel = of_item(item, true)
	if m == null or m.voxels.is_empty():
		return false
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for p: Vector3i in m.voxels:
		lo = lo.min(p)
		hi = hi.max(p)
	var size := hi - lo + Vector3i.ONE
	return size.y * 2 < maxi(size.x, size.z)


## Where item `item` keeps model `name`: in its bundle (see Content.asset).
static func model_path(item: Dictionary, name: String) -> String:
	return Content.asset(item, "models/%s.png" % name)


## Forgets the models read, for a reload of the mods.
static func forget() -> void:
	_read = {}


## A plain crate on the four cells, for a placed thing without a model.
static func crate() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.55, 0.4, 0.24)
	for y in 8:
		for z in range(1, 15):
			for x in range(1, 15):
				if x == 1 or x == 14 or z == 1 or z == 14 or y == 0 or y == 7:
					m.set_voxel(Vector3i(x, y, z), wood * (0.85 if (x + y + z) % 5 == 0 else 1.0))
	return m


## A clod of a dug block, four voxels a side, of colour `c`.
static func block(c: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for y in 4:
		for z in range(-2, 2):
			for x in range(-2, 2):
				m.set_voxel(Vector3i(x, y, z), c * (1.12 if y == 3 else (0.9 if (x + z) % 2 == 0 else 1.0)))
	return m


## A tied cloth sack, a little taller than wide.
static func sack() -> VoxelModel:
	var m := VoxelModel.new()
	var cloth := Color(0.62, 0.52, 0.36)
	var rope := Color(0.36, 0.26, 0.16)
	for y in range(0, 8):
		var r := 4 if y < 5 else (3 if y < 6 else 1)
		for z in range(-r, r):
			for x in range(-r, r):
				if (x == -r or x == r - 1) and (z == -r or z == r - 1):
					continue
				var c := cloth * (0.88 if (x + y * 2 + z) % 4 == 0 else 1.0)
				m.set_voxel(Vector3i(x, y, z), rope if y == 6 else c)
	m.set_voxel(Vector3i(0, 8, 0), rope)
	m.set_voxel(Vector3i(-1, 8, -1), rope)
	return m


## A small bundle of cloth for things without a model of their own.
static func bundle() -> VoxelModel:
	var m := VoxelModel.new()
	var cloth := Color(0.55, 0.47, 0.34)
	for y in range(0, 3):
		for z in range(-2, 2):
			for x in range(-3, 3):
				if y == 2 and (x == -3 or x == 2):
					continue
				m.set_voxel(Vector3i(x, y, z), cloth * (0.85 if (x + z) % 3 == 0 else 1.0))
	return m
