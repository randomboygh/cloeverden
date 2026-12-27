extends PanelContainer
## The recipe pinned in the craft tab (by the pin of its panel), in the top left corner under the
## state: its picture and name with a cross that unpins it, then a line for each thing it
## needs (picture, how many of how many the bag and the chests near hold, the name), for
## the station and each tool; a line turns green with a tick once that is there, red
## «нет» while a station or tool is missing. When everything is there the name turns green
## too. A tap on the panel opens the craft tab on the recipe (`opened`). Looks at the bag
## every LOOK_EVERY ms while shown and lays itself out only when a line changes.
## The recipe pinned is kept on this device in user://pinned.cfg, one per world and character
## (BookMarks.section_of), and pinned again once that world's knowledge has come.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")

const PATH := "user://pinned.cfg"

## A tap on the panel (not its cross): the craft tab is opened on `id`.
signal opened(id: String)
## The cross: the recipe is unpinned.
signal unpinned

const LOOK_EVERY := 250
## The widest the panel grows, in UI pixels (names longer are cut).
const MOST_WIDTH := 180
const ICON := 12
## The room of a line's tick, as wide as it is drawn.
const TICK := 12

var game
## The recipe pinned, or "".
var recipe := ""
var _icon: TextureRect
var _title: Label
var _lines: VBoxContainer
var _seen := ""
var _looked_at := 0
## The recipe kept for this world was read (_restore).
var _restored := false


func _init(g) -> void:
	game = g
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(Vector4(5, 4, 5, 4)))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	_icon = _picture(16)
	head.add_child(_icon)
	_title = UiStyle.label()
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_title)
	var cross := TabRow.icon_button(UiStyle.icon("close"), "[unpin]", func() -> void: unpinned.emit())
	cross.custom_minimum_size = Vector2(18, 16)
	head.add_child(cross)
	_lines = VBoxContainer.new()
	_lines.add_theme_constant_override("separation", 1)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_lines)
	gui_input.connect(_on_input)


## Pins recipe `id` ("" unpins) and keeps it for this world.
func pin(id: String) -> void:
	_show(id)
	_restored = true
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	var section := BookMarks.section_of(game)
	if recipe == "":
		if cfg.has_section(section):
			cfg.erase_section(section)
	else:
		cfg.set_value(section, "recipe", recipe)
	cfg.save(PATH)


func _show(id: String) -> void:
	recipe = id if not Crafting.get_recipe(id).is_empty() else ""
	visible = recipe != ""
	_seen = ""
	look()


## Pins again the recipe kept for this world, once its knowledge has come (the HUD is
## built before the world loads).
func _restore() -> void:
	if game == null or game.get("workshop") == null or not game.workshop.get("knowledge_in"):
		return
	_restored = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		_show(str(cfg.get_value(BookMarks.section_of(game), "recipe", "")))


func _process(_delta: float) -> void:
	if not _restored:
		_restore()
	if not visible:
		return
	var now := Time.get_ticks_msec()
	if now - _looked_at >= LOOK_EVERY:
		look()


## Looks at what the bag and the chests near hold and lays the lines out if any changed.
func look() -> void:
	_looked_at = Time.get_ticks_msec()
	if recipe == "" or game == null or game.get("workshop") == null:
		return
	var r := Crafting.get_recipe(recipe)
	var rows := lines_of(r, game.workshop.stock(), game.workshop.stations())
	var key := str(rows)
	if key == _seen:
		return
	_seen = key
	_icon.texture = ItemIcons.of_item(Crafting.shows(r))
	_title.text = Lang.f("[s_times_d]", [r.title, r.count]) if r.count > 1 else Lang.t(r.title)
	var all := true
	while _lines.get_child_count() < rows.size():
		_lines.add_child(_line())
	for i in _lines.get_child_count():
		var line: HBoxContainer = _lines.get_child(i)
		line.visible = i < rows.size()
		if not line.visible:
			continue
		var row: Array = rows[i]
		all = all and row[3]
		(line.get_child(0) as TextureRect).texture = UiStyle.icon("tick") if row[3] else null
		(line.get_child(1) as TextureRect).texture = row[0]
		var count: Label = line.get_child(2)
		count.text = row[1]
		count.visible = row[1] != ""
		count.add_theme_color_override("font_color", UiStyle.GOOD if row[3] else (UiStyle.DANGER if row[4] else UiStyle.INK))
		var name: Label = line.get_child(3)
		name.text = row[2]
		name.add_theme_color_override("font_color", UiStyle.GOOD if row[3] else UiStyle.MUTED)
	_title.add_theme_color_override("font_color", UiStyle.GOOD if all else UiStyle.INK)
	# As wide as its longest line, MOST_WIDTH at the most (the names are cut).
	var wide := 16 + 4 + UiStyle.text_width(_title.text) + 4 + 18
	for row: Array in rows:
		wide = maxf(wide, TICK + 3 + ICON + 3 + UiStyle.text_width(tr(row[1])) + 3 + UiStyle.text_width(row[2]))
	custom_minimum_size.x = minf(ceilf(wide) + 20, MOST_WIDTH)
	reset_size()


## The lines of recipe `r` for what `inv` holds and stations `near`: [picture, count
## text, name, there, missing (drawn red)] each: its materials, its station, its tools.
static func lines_of(r: Dictionary, inv, near: Dictionary) -> Array:
	var out := []
	for id: String in r.needs:
		var have: int = inv.count(id)
		var need := int(r.needs[id])
		out.append([ItemIcons.of_item(id), "%d/%d" % [mini(have, need), need], Lang.t(Items.title(id)), have >= need, false])
	# Any items of a group (two fish of any kind), as the craft tab shows them.
	for g: String in r.get("any", {}):
		var have := Crafting.group_count(r, g, inv)
		var need := int(r.any[g])
		out.append([ItemIcons.of_group(g, inv), "%d/%d" % [mini(have, need), need], Lang.t(Items.group_title(g)), have >= need, false])
	if r.at != "":
		out.append([ItemIcons.of_item(r.at), "" if near.has(r.at) else "[no_n2]", Lang.t(Items.title(r.at)), near.has(r.at), not near.has(r.at)])
	for kind: String in r.tools:
		var has := Tools.holds(inv, kind)
		var name := Items.tool_title(kind)
		out.append([ItemIcons.of_tool(kind), "" if has else "[no_n2]", name.left(1).to_upper() + name.substr(1), has, not has])
	return out


func _line() -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 3)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Drawn pixel for pixel: stretched to a box its steps came out uneven.
	var tick := _picture(TICK)
	tick.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	line.add_child(tick)
	line.add_child(_picture(ICON))
	var count := UiStyle.label()
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(count)
	var name := UiStyle.label("", UiStyle.MUTED)
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(name)
	return line


func _picture(side: int) -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(side, side)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		accept_event()
		opened.emit(recipe)
