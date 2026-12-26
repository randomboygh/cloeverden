extends SubViewport
## The names of the cards shown together, drawn once in the game's letters, white on black, a row to each: the card's
## shader (shaders/card.gdshader, `words`) lays them on the plates in the frames' own metal. Any language's letters do.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
## A row: as wide as the widest plate, two lines of letters and under them a line as long as the name.
const WIDE := 184
const ROW := 17
## The longest line, in px, that lies on the narrowest plate; a longer name goes in two.
const LINE := 128.0
## How much lower than the middle of its row a name of one line is: there the plate's own middle is.
const LOWER := 3

## The names asked for before it was in the tree: out of it a label is measured by the engine's own letters, too tall for its
## row, and one of two lines would lie past it.
var _waits: Array = []


func _init() -> void:
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	if not _waits.is_empty():
		write(_waits)


## Draws `names` (texts or keys), a row each, at the end of this frame.
func write(names: Array) -> void:
	_waits = [] if is_inside_tree() else names
	for c in get_children():
		remove_child(c)
		c.queue_free()
	size = Vector2i(WIDE, ROW * maxi(names.size(), 1))
	if not is_inside_tree():
		return
	var ground := ColorRect.new()
	ground.color = Color.BLACK
	ground.size = size
	add_child(ground)
	for i in names.size():
		var text := Lang.t(names[i])
		var wide := UiStyle.text_width(text)
		var lines := 1 if wide <= LINE else 2
		if lines == 2:
			text = UiStyle.text_balanced(text, 2)
			wide = 0.0
			for part in text.split("\n"):
				wide = maxf(wide, UiStyle.text_width(part))
		var l := Label.new()
		l.theme = UiStyle.theme()
		l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_constant_override("line_spacing", 0)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.text = text
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		add_child(l)
		l.position = Vector2(0, i * ROW + (LOWER if lines == 1 else 0))
		l.size = Vector2(WIDE, ROW - 1)
		var under := ColorRect.new()
		under.size = Vector2(minf(roundf(wide), WIDE), 1)
		under.position = Vector2(roundf((WIDE - under.size.x) * 0.5), i * ROW + ROW - 1)
		add_child(under)
	render_target_update_mode = SubViewport.UPDATE_ONCE
