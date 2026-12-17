extends RefCounted
## The model of a case for insects hung on a wall (an item with `pins`, backlog 2г item 12): its cork back (the
## item's model, tools/art/voxel_insect_art.gd `insect_case`) with the insects pinned in it (Placed.tap_pin, the
## record's `top`) stood up on the cork, each in its place, its head up, and a dark wooden frame round it, standing
## out of the cork like the glass's edge. The frame stands out of the model's square by a voxel at the sides, so
## it is drawn but takes no cell. Props keeps one per set of insects.

const Items := preload("res://src/shared/content/items.gd")
const VoxelProps := preload("res://src/client/view/voxel_props.gd")

## The voxels of a place (across, down) and the level of the back's bottom (VoxelInsectArt SLOT, CASE_AT).
const SLOT := Vector2i(8, 9)
const AT := 4
## The frame's colour, how much lighter its top and darker its bottom, how far it stands out of the cork.
const FRAME := Color(0.36, 0.24, 0.15)
const FRAME_TOP := 0.22
const FRAME_LOW := 0.25
const FRAME_OUT := 1
## A glint of the glass at the frame's top left corner, inside.
const GLINT := Color(0.92, 0.95, 0.97)
## The little paper label under each insect (LABEL_WIDE voxels, a voxel under the insect's place) and its ink.
const LABEL := Color(0.93, 0.9, 0.8)
const LABEL_WIDE := 2
## The most rows of an insect's picture a place shows.
const INSECT_ROWS := 6


## The size of case `item`'s back in voxels: its places and a voxel over them.
static func size_of(item: String) -> Vector2i:
	var rec := Items.get_item(item)
	var across := maxi(1, int(rec.get("pins_across", 1)))
	var rows := ceili(float(rec.get("pins", 0)) / across)
	return Vector2i(across * SLOT.x, rows * SLOT.y + 1)


## Model `m` of case `item` (not turned) with the insects `top` pinned in it and its frame.
static func cased(m, item: String, top: Array):
	var rec := Items.get_item(item)
	var across := maxi(1, int(rec.get("pins_across", 1)))
	var size := size_of(item)
	var out = m.get_script().new()
	for p: Vector3i in m.voxels:
		out.set_voxel(p, m.voxels[p], m.foliage.has(p))
	for slot in mini(top.size(), int(rec.get("pins", 0))):
		if str(top[slot]) == "":
			continue
		var w = VoxelProps.drop(Items.get_item(top[slot]))
		if w == null:
			continue
		# The insect lies flat in its model, its head to the north (low z): stood up on the cork, z becomes
		# the height from its place's top, centred in the place.
		var lo := Vector3i(1 << 20, 0, 1 << 20)
		var hi := Vector3i(-(1 << 20), 0, -(1 << 20))
		for p: Vector3i in w.voxels:
			lo = Vector3i(mini(lo.x, p.x), 0, mini(lo.z, p.z))
			hi = Vector3i(maxi(hi.x, p.x), 0, maxi(hi.z, p.z))
		var wide := hi.x - lo.x + 1
		var left := (slot % across) * SLOT.x + (SLOT.x - wide) / 2
		# Each place from its top: the insect (up to INSECT_ROWS), a gap, its label, a gap.
		var top_y := AT + size.y - 2 - (slot / across) * SLOT.y
		for p: Vector3i in w.voxels:
			if p.y != 0 or p.z - lo.z >= INSECT_ROWS:
				continue
			out.set_voxel(Vector3i(left + p.x - lo.x, top_y - (p.z - lo.z), 1), w.voxels[p])
		var label_x := (slot % across) * SLOT.x + (SLOT.x - LABEL_WIDE) / 2
		for x in LABEL_WIDE:
			out.set_voxel(Vector3i(label_x + x, top_y - INSECT_ROWS - 1, 1), LABEL)
	for y in range(AT - 1, AT + size.y + 1):
		for x in range(-1, size.x + 1):
			if x >= 0 and x < size.x and y >= AT and y < AT + size.y:
				continue
			var c := FRAME.lightened(FRAME_TOP) if y == AT + size.y else FRAME.darkened(FRAME_LOW) if y == AT - 1 else FRAME
			for z in FRAME_OUT + 1:
				out.set_voxel(Vector3i(x, y, z), c)
	if size.x >= 16:
		out.set_voxel(Vector3i(0, AT + size.y - 1, FRAME_OUT), GLINT)
		out.set_voxel(Vector3i(1, AT + size.y - 1, FRAME_OUT), GLINT)
		out.set_voxel(Vector3i(0, AT + size.y - 2, FRAME_OUT), GLINT)
	return out
