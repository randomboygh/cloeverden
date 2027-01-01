extends RefCounted
## The model of a carved pole (an item with `carvings`, Carvings): the log's foot, the heads picked one over another, painted
## or bare, and the cut top, each a model file of its own (tools/art/voxels/voxel_pole_art.gd). A log is a voxel wider than its
## cell on each side, and wings and antlers more: they are drawn and take no cell. Props keeps one a set of beasts. `picture`
## is the same pole from the front as the game shows it, for the window that picks them.

const Carvings := preload("res://src/shared/game/people/carvings.gd")
const Items := preload("res://src/shared/content/items.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## The middle of the cell, where the parts' middles go.
const MIDDLE := 4
## Bare heads of one wood part better a shade from one another: the lowest, those over it.
const TONES := [0.92, 1.0, 1.08]
## The picture's voxels to each side of the cell, and the light of a face to the front and of one up.
const ASIDE := 6
const FACE := 0.86
const TOP := 1.1


static func carved(item: String, text: String) -> VoxelModel:
	var rec := Items.get_item(item)
	var is_cut := Carvings.read(item, text)
	var out := VoxelModel.new()
	_add(out, VoxelProps.of_item(rec, true, "_foot"), 0, 1.0)
	var y := Carvings.FOOT
	for i in is_cut.beasts.size():
		var tone: float = 1.0 if is_cut.painted else TONES[i % TONES.size()]
		_add(out, VoxelProps.of_item(rec, true, "_" + is_cut.beasts[i] + ("_painted" if is_cut.painted else "")), y, tone)
		y += Carvings.TALL
	_add(out, VoxelProps.of_item(rec, true, "_cap"), y, 1.0)
	out.foot = 2 * MIDDLE
	return out


static func _add(out: VoxelModel, part: VoxelModel, y: int, tone: float) -> void:
	if part == null:
		return
	for p: Vector3i in part.voxels:
		var c: Color = part.voxels[p]
		out.set_voxel(p + Vector3i(MIDDLE, y, MIDDLE), c if tone == 1.0 else Color(minf(c.r * tone, 1.0), minf(c.g * tone, 1.0), minf(c.b * tone, 1.0)))


## The pole seen from the front and above, a pixel a voxel, on a picture as high as the highest one of `item`.
static func picture(item: String, text: String) -> Image:
	var m := carved(item, text)
	var most: int = Items.get_item(item).get("carvings", {}).get("most", 3)
	var high := Carvings.FOOT + Carvings.TALL * most + 1
	var img := Image.create(8 + 2 * ASIDE, high + 13, false, Image.FORMAT_RGBA8)
	# From the back to the front, so what stands nearer covers what is behind it.
	for z in range(-1, 12):
		for y in high:
			for x in range(-ASIDE, 8 + ASIDE):
				var p := Vector3i(x, y, z)
				if not m.voxels.has(p):
					continue
				var c: Color = m.voxels[p]
				var row := high - 1 - y + z + 1
				if not m.voxels.has(p + Vector3i(0, 1, 0)):
					img.set_pixel(x + ASIDE, row, Color(minf(c.r * TOP, 1.0), minf(c.g * TOP, 1.0), minf(c.b * TOP, 1.0)))
				if not m.voxels.has(p + Vector3i(0, 0, 1)):
					img.set_pixel(x + ASIDE, row + 1, Color(c.r * FACE, c.g * FACE, c.b * FACE))
	return img
