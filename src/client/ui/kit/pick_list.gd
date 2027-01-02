extends PanelContainer
## A list one of whose rows is picked (part of the UI kit, kit.gd; the owner's pick of 2027-01-02, docs/systems/ui/kit.md): one
## sunken frame round all the rows (PickRow), which have no frames of their own. The worlds, the characters, the servers and
## the copies of a world. The rows are children of `rows`; a list that `scrolls` shows some of them at a time (`see`).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")

## The room between the frame and the rows.
const PAD := 3

var rows: VBoxContainer
## The rows' scroll, null in a list shown whole.
var scroll: ScrollContainer = null


func _init(scrolls := false) -> void:
	var well := UiStyle.notched_well(Vector2.ZERO)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		well.set_content_margin(side, PAD)
	add_theme_stylebox_override("panel", well)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows = Kit.column(0)
	if scrolls:
		# A finger dragged over the rows scrolls them too.
		scroll = Kit.scroll(rows, false)
		add_child(scroll)
	else:
		add_child(rows)


## Shows `n` rows `height` tall at a time, the rest scrolled.
func see(n: int, height: float) -> void:
	scroll.custom_minimum_size.y = n * height
