extends SceneTree
## Draws the voxel models of the things (tools/art/voxels/voxel_art.gd) and saves them as PNG
## slices in the mod of each item that names one as its `model`:
## content/<mod>/models/<model>.png (see VoxelModel.from_image). A model made or finished
## by hand is named in its bundle's `hand` list and left as it is (tools/hand_art.gd); name
## the models to make or make them all:
## godot --headless --path . --script res://tools/art/make_models.gd -- <model ...> | --all
## The models a material's cells are drawn as (its `models`, a crystal's druses) are made too.

const Items := preload("res://src/shared/content/items.gd")
const VoxelArt := preload("res://tools/art/voxels/voxel_art.gd")
const HandArt := preload("res://tools/hand_art.gd")
const ShuttersLook := preload("res://src/client/view/models/shutters_look.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Vines := preload("res://src/shared/game/placed/vines.gd")
const TubTrees := preload("res://src/shared/game/placed/tub_trees.gd")
const Content := preload("res://src/shared/content/content.gd")

## The parts of a model drawn apart, `<model><suffix>`, that Props moves: a vane's arrow, a wind chime's
## tubes, a clock's pendulum, a sundial's shadow; and those of a cart Carts draws behind its animal: its body, its wheel,
## what lies in it by how full it is; a beast's trophy as it hangs on a board (TrophyBoard);
## a basket of flowers on its cords and without its flowers in winter (VoxelProps.hung); a music box playing and what turns in it.
const PARTS := ["_arrow", "_swing", "_shadow", "_body", "_wheel", "_load_1", "_load_2", "_load_3", "_mounted", "_hung", "_bare", "_open", "_turns"]


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	# Everything is drawn again only when asked for by `--all`: what was painted over
	# by hand would be lost.
	if only.is_empty():
		printerr("name what to make, or --all for everything (it overwrites what was painted by hand)")
		quit(1)
		return
	if only == PackedStringArray(["--all"]):
		only = PackedStringArray()
	var done := {}
	for id in Items.IDS:
		var item := Items.get_item(id)
		var name: String = item.get("model", "")
		var prop: String = item.get("prop", "none")
		if name == "" or (not only.is_empty() and not name in only):
			continue
		var path := VoxelProps.model_path(item, name)
		if done.has(path):
			continue
		done[path] = true
		if HandArt.kept(path):
			continue
		# A thing with a model of its own set down (`placed_model`: a note hangs flat) lies as its `model`.
		var placed: String = item.get("placed_model", "")
		var lies: bool = prop == "none" or placed != ""
		var model = VoxelArt.drop(name) if lies else VoxelArt.prop(prop, name)
		if model == null:
			print("no drawing for %s" % path)
			continue
		_save(model, path, lies)
		var placed_path := VoxelProps.model_path(item, placed) if placed != "" else ""
		if placed != "" and not HandArt.kept(placed_path) and VoxelArt.prop(prop, placed) != null:
			_save(VoxelArt.prop(prop, placed), placed_path, false)
		# Parts drawn apart and moved by the view (a vane's arrow, a chime's tubes, a sundial's shadow).
		var parts := PARTS.duplicate()
		if not item.get("carvings", {}).get("list", []).is_empty():
			# A carved pole's foot, its cap and each of its beasts, bare and painted (PoleModel).
			parts.append_array(["_foot", "_cap"])
			for beast: String in item.carvings.list:
				parts.append_array(["_" + beast, "_" + beast + "_painted"])
		for suffix: String in parts:
			var part := VoxelProps.model_path(item, name + suffix)
			if not HandArt.kept(part) and VoxelArt.drop(name + suffix) != null:
				_save(VoxelArt.drop(name + suffix), part, true)
		# The leaves of shutters, a file a size (ShuttersLook.LEAVES).
		if item.get("shutters", false):
			for size: Vector2i in ShuttersLook.LEAVES:
				var leaf := "%s_%dx%d" % [name, size.x, size.y]
				if not HandArt.kept(VoxelProps.model_path(item, leaf)):
					_save(VoxelArt.CarvedArt.leaf(leaf), VoxelProps.model_path(item, leaf), false)
		# A trellis with its vine at each stage, the ripe ones in each grape's colour (Vines.look).
		if int(item.get("trellis", 0)) > 0:
			for end: String in Vines.looks():
				var grown := VoxelProps.model_path(item, name + end)
				if end != "" and not HandArt.kept(grown):
					_save(VoxelArt.prop(prop, name + end), grown, false)
		# Each fruit's little tree at each stage, to stand in whichever tub, beside the first tub's model (TubTrees.look).
		if item.get("tub", {}).get("here", false):
			for end: String in TubTrees.looks():
				var tree := VoxelProps.model_path(item, TubTrees.MODEL + end)
				if not done.has(tree) and not HandArt.kept(tree):
					done[tree] = true
					_save(VoxelArt.TubArt.tree(TubTrees.MODEL + end), tree, true)
		# A heap of many of it lying (`heap_models`): `<model>_2`, `_3`.
		for i in range(2, item.get("heap_models", []).size() + 2):
			var heap := VoxelProps.model_path(item, "%s_%d" % [name, i])
			if not HandArt.kept(heap) and VoxelArt.drop("%s_%d" % [name, i]) != null:
				_save(VoxelArt.drop("%s_%d" % [name, i]), heap, true)
		# A nest with eggs in it, a haystack with hay (`fill_models`): `<model>_1`, `_2`, … (of its `placed_model`, where it
		# has one).
		for i in range(1, int(item.get("fill_models", 0)) + 1):
			var filled := "%s_%d" % [placed if placed != "" else name, i]
			var full := VoxelProps.model_path(item, filled)
			if not HandArt.kept(full) and VoxelArt.prop(prop, filled) != null:
				_save(VoxelArt.prop(prop, filled), full, false)
		# A beast's home under the winter's snow (Props.SNOWED), with what lies in it too.
		if item.get("lair", false):
			for i in int(item.get("fill_models", 0)) + 1:
				var white := (name if i == 0 else "%s_%d" % [name, i]) + "_snow"
				var under := VoxelProps.model_path(item, white)
				if not HandArt.kept(under) and VoxelArt.prop(prop, white) != null:
					_save(VoxelArt.prop(prop, white), under, false)
		# A fertiliser's crumbs on a bed, the pumice in it (Props.show_fed): `<model>_bed`.
		if item.get("fertilises", 0.0) > 0.0 or item.get("keeps_wet", 0.0) > 0.0:
			var bed := VoxelProps.model_path(item, name + "_bed")
			if not HandArt.kept(bed) and VoxelArt.drop(name + "_bed") != null:
				_save(VoxelArt.drop(name + "_bed"), bed, true)
	for rec: Dictionary in Mat.RECORDS:
		for name: String in rec.get("models", []):
			var path := Content.asset(rec, "models/%s.png" % name)
			if (not only.is_empty() and not name in only) or done.has(path) or HandArt.kept(path):
				continue
			done[path] = true
			var model = VoxelArt.cell_model(name)
			if model == null:
				print("no drawing for %s" % path)
				continue
			_save(model, path, true)
	quit()


func _save(model, path: String, centred: bool) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var img: Image = model.to_image(centred)
	var err := img.save_png(path)
	print("%s %s: %dx%d" % ["wrote" if err == OK else "FAILED", path, img.get_width(), img.get_height()])
