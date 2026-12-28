extends RefCounted
## The model of a case for insects hung on a wall (an item with `pins`, backlog 2г item 12): its cork back (the
## item's model, tools/art/voxels/voxel_insect_art.gd `insect_case`) with the insects pinned in it (Placed.tap_pin, the
## record's `top`) stood up on the cork, each in its place, its head up, and a dark wooden frame round it, standing
## out of the cork like the glass's edge. The frame stands out of the model's square by a voxel at the sides, so
## it is drawn but takes no cell. Props keeps one per set of insects.

const Items := preload("res://src/shared/content/items.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const CardMini := preload("res://src/client/common/card_mini.gd")

## The voxels of a place (across, down) and the level of the back's bottom (VoxelInsectArt SLOT, CASE_AT).
const SLOT := Vector2i(8, 7)
const AT := 4
## The frame's colour, how much lighter its top and darker its bottom, how far it stands out of the cork.
const FRAME := Color(0.36, 0.24, 0.15)
const FRAME_TOP := 0.22
const FRAME_LOW := 0.25
const FRAME_OUT := 1
## A glint of the glass at the frame's top left corner, inside.
const GLINT := Color(0.92, 0.95, 0.97)
## The most rows of an insect's picture a place shows.
const INSECT_ROWS := 6
## The cork under a fine specimen (Specimens) in a case of several is of the colour of its grade's metal, a gem's of two
## colours running into each other, with a bright line of it under the insect; the frame of a case of one is of the metal itself.
const TINT := 0.85
const GEM_GROUND := ["3", "2"]
## The rim of a gem's frame, its top, its foot and its sides from corner to corner: stones on the colours of a pearl (CardMini.FRAMES).
const GEM_RIM := ["1www33www2", "3ppp22ppp1", "1rrr22rrr3", "2qqq11qqq1"]


## The size of case `item`'s back in voxels: its places and a voxel over them.
static func size_of(item: String) -> Vector2i:
	var rec := Items.get_item(item)
	var across := maxi(1, int(rec.get("pins_across", 1)))
	var rows := ceili(float(rec.get("pins", 0)) / across)
	return Vector2i(across * SLOT.x, rows * SLOT.y + 1)


## The middle of place `slot` of case `item` (not turned), in voxels of its model.
static func middle_of(item: String, slot: int) -> Vector3:
	var across := maxi(1, int(Items.get_item(item).get("pins_across", 1)))
	return Vector3((slot % across + 0.5) * SLOT.x, AT + size_of(item).y - 1 - (slot / across + 0.5) * SLOT.y, 1.0)


## Model `m` of case `item` (not turned) with the insects `top` pinned in it ("<item id>|<grade>" each, "" for none) and its
## frame.
static func cased(m, item: String, top: Array):
	var rec := Items.get_item(item)
	var across := maxi(1, int(rec.get("pins_across", 1)))
	var size := size_of(item)
	var out = m.get_script().new()
	for p: Vector3i in m.voxels:
		out.set_voxel(p, m.voxels[p], m.foliage.has(p))
	var metal := {}
	for slot in mini(top.size(), int(rec.get("pins", 0))):
		if str(top[slot]) == "":
			continue
		var insect: String = top[slot].get_slice("|", 0)
		var grade: int = top[slot].get_slice("|", 1).to_int()
		if grade > 0:
			metal = CardMini.FRAMES[grade].colours
			if int(rec.get("pins", 0)) > 1:
				_tint(out, Vector2i((slot % across) * SLOT.x, AT + size.y - 2 - (slot / across) * SLOT.y), metal, slot < across)
		var w = VoxelProps.drop(Items.get_item(insect))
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
		# Each place from its top: the insect (up to INSECT_ROWS), a gap under it (no labels: the user's pick 2026-12-17).
		var top_y := AT + size.y - 2 - (slot / across) * SLOT.y
		for p: Vector3i in w.voxels:
			if p.y != 0 or p.z - lo.z >= INSECT_ROWS:
				continue
			out.set_voxel(Vector3i(left + p.x - lo.x, top_y - (p.z - lo.z), 1), w.voxels[p])
	for y in range(AT - 1, AT + size.y + 1):
		for x in range(-1, size.x + 1):
			if x >= 0 and x < size.x and y >= AT and y < AT + size.y:
				continue
			var c := FRAME.lightened(FRAME_TOP) if y == AT + size.y else FRAME.darkened(FRAME_LOW) if y == AT - 1 else FRAME
			if not metal.is_empty() and int(rec.get("pins", 0)) == 1:
				c = _rim(metal, Vector2i(x + 1, size.y + AT - y), size + Vector2i.ONE)
			for z in FRAME_OUT + 1:
				out.set_voxel(Vector3i(x, y, z), c)
	if size.x >= 16:
		out.set_voxel(Vector3i(0, AT + size.y - 1, FRAME_OUT), GLINT)
		out.set_voxel(Vector3i(1, AT + size.y - 1, FRAME_OUT), GLINT)
		out.set_voxel(Vector3i(0, AT + size.y - 2, FRAME_OUT), GLINT)
	return out


## The cork of the place whose top left voxel is `at` in the colours of the metal `metal`; `top`: up to the frame over it.
static func _tint(m, at: Vector2i, metal: Dictionary, top: bool) -> void:
	for y in range(-1 if top else 0, SLOT.y):
		for x in SLOT.x:
			var p := Vector3i(at.x + x, at.y - y, 0)
			if not m.voxels.has(p):
				continue
			if y == SLOT.y - 1:
				m.set_voxel(p, Color(metal.l))
				continue
			var c := Color(metal.m)
			if metal.has("1"):
				c = Color(metal[GEM_GROUND[0]]).lerp(Color(metal[GEM_GROUND[1]]), clampf(float(x + y) / (SLOT.x + SLOT.y - 3), 0.0, 1.0))
			m.set_voxel(p, (m.voxels[p] as Color).lerp(c, TINT))


## The colour of a frame of the metal `metal` at `at` from its top left corner, `last` its last voxel: lit from above.
static func _rim(metal: Dictionary, at: Vector2i, last: Vector2i) -> Color:
	if not metal.has("1"):
		return Color(metal.get("w", metal.l) if at.y == 0 else metal.m if at.y == last.y else metal.l)
	var across := at.y == 0 or at.y == last.y
	var line: String = GEM_RIM[(0 if at.y == 0 else 1) if across else (2 if at.x == 0 else 3)]
	return Color(metal[line[clampi(at.x if across else at.y, 0, line.length() - 1)]])
