extends RefCounted
## How the shutters hung on a window look (an item with `shutters`, Placed.tap_shutters): leaves put together for a window
## of any size, on the wall before it. Shut, they cover it; open, each lies on the wall beside it, or stands straight out
## from it where there is no room: another opening, its shutters, a wall coming up.

const Placed := preload("res://src/shared/game/placed/placed_kinds.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")

## The leaves drawn, in voxels: half a window's width by its height; a window three cells wide has three of the widest,
## and open shows two, the third folded behind.
const LEAVES: Array[Vector2i] = [Vector2i(4, 8), Vector2i(4, 16), Vector2i(8, 8), Vector2i(8, 16)]
## A window this many cells off or nearer may share the wall beside it (Props._mind_shutters).
const NEAR := 5


## How wide the leaves of a window `w` voxels wide are.
static func leaf_width(w: int) -> int:
	return mini(8, w / 2)


## The sizes counted (window_size), by the item: [its model, its size].
static var _sizes := {}


## The size of the window or the door `item` in voxels, across and up.
static func window_size(item: String) -> Vector2i:
	var m := VoxelProps.prop(Items.get_item(item).prop)
	if _sizes.has(item) and is_same(_sizes[item][0], m):
		return _sizes[item][1]
	var size := Vector2i.ZERO
	if m != null:
		for p: Vector3i in m.voxels:
			size = size.max(Vector2i(p.x + 1, p.y + 1))
	_sizes[item] = [m, size]
	return size


## What the shutters of window `e` are drawn by, as a word (Props keeps a model for each): their item, dye, side, whether
## shut, and which of the open ones have no room on the wall (1 west, 2 east on the unturned model).
static func look_of(e: Dictionary, placed, world) -> String:
	var s: Dictionary = e.shutters
	var out := 0
	if not s.shut:
		var w := window_size(e.item)
		var leaf := leaf_width(w.x)
		for i in 2:
			if not _room(e, placed, world, -leaf if i == 0 else w.x, leaf, w.y):
				out |= 1 << i
	return "%s|%s|%d|%d|%d" % [s.id, s.dye, int(s.back), int(s.shut), out]


## Whether a leaf `leaf` wide lies on the wall from `x` (voxels along the window's unturned model) beside window `e`.
static func _room(e: Dictionary, placed, world, x: int, leaf: int, high: int) -> bool:
	var front := 12 if not e.shutters.back else -4
	for y in high / 8:
		var before := _cell(e, Vector3i(x + leaf / 2, y * 8, front))
		if world.chunk_at(before.x, before.z) != null and not world.get_cell(before.x, before.y, before.z) in [Mat.AIR, Mat.WATER, Mat.LEAVES]:
			return false
	var at := Vector2i(e.cell.x, e.cell.z)
	for o: Dictionary in placed.near_role("openings", at - Vector2i(NEAR, NEAR), at + Vector2i(NEAR, NEAR)):
		if is_same(o, e) or (int(o.get("turn", 0)) - int(e.get("turn", 0))) % 2 != 0:
			continue
		var wide := window_size(o.item)
		if o.cell.y >= e.cell.y + high / 8 or e.cell.y >= o.cell.y + ceili(wide.y / 8.0):
			continue
		# Where the other begins and ends along this one's wall, with its own leaves when they are on the same side.
		var over := leaf_width(wide.x) if o.has("shutters") and not o.shutters.shut and _face(o) == _face(e) else 0
		var a := _along(e, o, -over)
		var b := _along(e, o, wide.x + over)
		if a.y != 0:
			continue
		if mini(a.x, b.x) < x + leaf and maxi(a.x, b.x) > x:
			return false
	return true


## Which way the shutters of window `e` face in the world.
static func _face(e: Dictionary) -> Vector3i:
	var ps := Placed.turn_voxels([Vector3i(0, 0, 0), Vector3i(0, 0, -1 if e.shutters.back else 1)], 8, e.get("turn", 0))
	return ps[1] - ps[0]


## Voxel edge `x` along window `o` as it lies on the unturned model of window `e`: along it, and how many cells off its wall.
static func _along(e: Dictionary, o: Dictionary, x: int) -> Vector2i:
	var at := _point(o, Vector2(x, 4.0)) - _point(e, Vector2(0.0, 4.0))
	var across := _point(e, Vector2(1.0, 4.0)) - _point(e, Vector2(0.0, 4.0))
	var off := _point(e, Vector2(0.0, 5.0)) - _point(e, Vector2(0.0, 4.0))
	return Vector2i(roundi(at.dot(across)), floori(at.dot(off) / 8.0 + 0.5))


## Point `p` (voxels from the corner of its square, east and south) of thing `e`'s unturned model in the world's voxels.
static func _point(e: Dictionary, p: Vector2) -> Vector2:
	var side: float = Placed.size_of(e.item) * 8.0
	for i in int(e.get("turn", 0)):
		p = Vector2(side - p.y, p.x)
	return p + Vector2(e.cell.x, e.cell.z) * 8.0


## The world cell voxel `v` of thing `e`'s unturned model lies in.
static func _cell(e: Dictionary, v: Vector3i) -> Vector3i:
	var at := _point(e, Vector2(v.x + 0.5, v.z + 0.5)) / 8.0
	return Vector3i(floori(at.x), e.cell.y + v.y / 8, floori(at.y))


## Window model `m` (unturned) with the shutters of look `look` (look_of) on it.
static func hung(m, look: String):
	var f := look.split("|")
	var item := Items.get_item(f[0])
	var size := Vector2i.ZERO
	for p: Vector3i in m.voxels:
		size = size.max(Vector2i(p.x + 1, p.y + 1))
	var w := leaf_width(size.x)
	var leaf := VoxelProps.of_item(item, false, "_%dx%d" % [w, size.y])
	if leaf == null:
		return m
	if f[1] != "":
		leaf = VoxelProps.dyed(leaf, item, f[1])
	var out = VoxelModel.new()
	for p: Vector3i in m.voxels:
		out.set_voxel(p, m.voxels[p], m.foliage.has(p), m.glowing.has(p), m.glass.has(p))
	var back := f[2] == "1"
	var stands := int(f[4])
	# The leaves are drawn as the west one shut: its hinge in the west. The east one is its mirror.
	if f[3] == "1":
		for i in size.x / w:
			_lay(out, leaf, w, i * w, i * w * 2 >= size.x, back)
		return out
	for i in 2:
		if stands & (1 << i):
			for p: Vector3i in leaf.voxels:
				_put(out, Vector3i(p.z if i == 0 else size.x - 1 - p.z, p.y, 8 + p.x), leaf.voxels[p], back)
		else:
			_lay(out, leaf, w, -w if i == 0 else size.x, i == 0, back)
	return out


## Leaf `leaf` laid on the wall from `x`, mirrored or not.
static func _lay(out, leaf, w: int, x: int, mirrored: bool, back: bool) -> void:
	for p: Vector3i in leaf.voxels:
		_put(out, Vector3i(x + (w - 1 - p.x if mirrored else p.x), p.y, 8 + p.z), leaf.voxels[p], back)


static func _put(out, p: Vector3i, c: Color, back: bool) -> void:
	out.set_voxel(Vector3i(p.x, p.y, 7 - p.z) if back else p, c)
