extends "res://src/client/ui/editor/content_editor.gd"
## The models' own way into the voxel editor (page «Редакторы» of the main menu): the content editor with one list,
## the items that have a model of their own, each with its picture and id; a tap opens it at once (VoxelEditor),
## «Сохранить» there writes it into the own mod chosen on top, as a record's «Изменить модель» does.

const ItemIcons := preload("res://src/client/common/item_icons.gd")


func _ready() -> void:
	title = "[editors_models]"
	super._ready()
	# One kind: nothing to choose.
	(_choices.rows[1].row as Control).visible = false


func records() -> Array:
	return super.records().filter(func(r: Array) -> bool: return str(Content.find(kind, r[1]).get("model", "")) != "")


func _show_list() -> void:
	super._show_list()
	for b: Node in _list.get_children():
		if not b is Button:
			continue
		var id: String = b.tooltip_text
		b.icon = ItemIcons.of_item(id)
		b.add_theme_constant_override("h_separation", 8)
		var l := UiStyle.label(id.get_slice(":", 1), Color(UiStyle.MUTED, 0.7))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.offset_right = -10
		l.offset_bottom = -2
		b.add_child(l)


## Opens the model of item `id` in the voxel editor; the list stays as it is under it.
func open(id: String, _keep_scroll := false) -> void:
	record = id
	var voxels := edit_model("model")
	if voxels == null:
		record = ""
		return
	voxels.closed.connect(func() -> void: record = "")
