extends "res://src/client/ui/kit/window.gd"
## «Add» of the list of needs (Errands): a thing, picked among those the player ever had, and how many of it should lie in the
## chests; or an errand in words.

const Lang := preload("res://src/shared/content/lang.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const Rules := preload("res://src/shared/game/people/errands.gd")

const COLUMNS := 7
const CELL := 44
const GAP := 4
## The rows of cells shown before they scroll.
const ROWS := 4.5
## The cells made a frame: a player late in the game had hundreds of things.
const CELLS_A_FRAME := 28
## How many are asked for before the player says it.
const FIRST := 10

signal closed

var game
## The field of the page shown has the words; the things' search, how many, the errand.
var search: LineEdit
var count: LineEdit
var errand: LineEdit
var picked := ""
var cells: Array = []
var _tabs: HBoxContainer
var _things: VBoxContainer
var _words: VBoxContainer
var _scroll: ScrollContainer
var _grid: GridContainer
var _name: Label
var _done: Button
var _n := FIRST
var _in_words := false
## The things to make cells of.
var _ids: Array = []


func _init(g) -> void:
	game = g


func _ready() -> void:
	build("[errand_new]", 6, Kit.WIDTH)
	_tabs = TabRow.tabs([["[errand_thing]", "", _show.bind(false)], ["[errand_words]", "", _show.bind(true)]], Kit.BUTTON_H)
	for b: Button in _tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_tabs)
	_things = Kit.column(6)
	box.add_child(_things)
	search = Kit.field("[errand_find]")
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_changed.connect(func(_t: String) -> void: _sift())
	_things.add_child(search)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", GAP)
	_scroll = Kit.scroll(_grid, false)
	_things.add_child(_scroll)
	_name = UiStyle.label()
	_name.clip_text = true
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_things.add_child(_name)
	var row := Kit.row(4)
	_things.add_child(row)
	for d: int in [-10, -1]:
		_step(row, d)
	count = Kit.field("", 0.0, str(Rules.MOST_ASKED).length(), Kit.BUTTON_H)
	count.alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.text_changed.connect(func(t: String) -> void: _n = clampi(t.to_int(), 1, Rules.MOST_ASKED))
	count.focus_exited.connect(func() -> void: count.text = str(_n))
	row.add_child(count)
	for d: int in [1, 10]:
		_step(row, d)
	_words = Kit.column(6)
	box.add_child(_words)
	errand = Kit.field("[errand_hint]", 0.0, Rules.WORDS)
	errand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	errand.text_changed.connect(func(_t: String) -> void: _light())
	errand.text_submitted.connect(func(_t: String) -> void: save())
	_words.add_child(errand)
	_done = Kit.accent_button("[errand_ask_team]" if game.errands.team() else "[errand_add]", save)
	box.add_child(_done)
	count.text = str(_n)
	var known = game.workshop.knowledge
	# What the player had, and what the recipes they know take.
	var some: Dictionary = known.seen.duplicate()
	for r: Dictionary in Crafting.RECIPES:
		if known.knows(r):
			some.merge(r.needs)
	_ids = things(some)
	_show(false)
	show_fitted()


## The things of `some` (by id) to pick from, as the bag's kinds go (Items.CATEGORIES), materials first.
static func things(some: Dictionary) -> Array:
	var order: Array = ["materials"] + Items.CATEGORIES.keys()
	var out := []
	for id: String in some:
		if Items.has(id):
			out.append([order.find(Items.category(id)), out.size(), id])
	out.sort()
	return out.map(func(e: Array) -> String: return e[2])


func layout(screen: Vector2) -> void:
	_scroll.custom_minimum_size.y = clampf(screen.y - 230.0, 1.5 * (CELL + GAP), ROWS * (CELL + GAP))


## The cells come a few a frame.
func _process(_delta: float) -> void:
	for i in mini(CELLS_A_FRAME, _ids.size() - cells.size()):
		var id: String = _ids[cells.size()]
		var cell := HotbarSlot.new(CELL)
		cell.on_release = true
		cell.texture = ItemIcons.of_item(id)
		cell.tooltip_text = Lang.t(Items.title(id))
		cell.pressed.connect(_pick.bind(id))
		cell.set_meta("hay", PullSearch.haystack(Items.title(id)))
		cells.append(cell)
		cell.visible = _fits(cell)
		_grid.add_child(cell)
	if picked == "" and not cells.is_empty():
		_pick(_ids[0])
	if cells.size() >= _ids.size():
		set_process(false)


func _step(row: Control, d: int) -> void:
	row.add_child(Kit.button(("+%d" if d > 0 else "−%d") % absi(d), func() -> void:
		# From the ten the player began with: 1, 10, 20.
		_n = clampi((0 if _n == 1 and d == 10 else _n) + d, 1, Rules.MOST_ASKED)
		count.text = str(_n), 48))


func _fits(cell: Control) -> bool:
	# (Nothing is found in any text by "".)
	var words := search.text.strip_edges().to_lower()
	return words == "" or str(cell.get_meta("hay")).contains(words)


func _sift() -> void:
	for cell: Control in cells:
		cell.visible = _fits(cell)
	_scroll.scroll_vertical = 0


func _pick(id: String) -> void:
	picked = id
	for i in cells.size():
		cells[i].selected = _ids[i] == id
	_name.text = Lang.t(Items.title(id))
	_light()


func _show(in_words: bool) -> void:
	_in_words = in_words
	for i in 2:
		TabRow.light(_tabs.get_child(i), (i == 1) == in_words)
	_things.visible = not in_words
	_words.visible = in_words
	_light()
	if in_words and is_inside_tree() and not game.controls.touch:
		errand.grab_focus()


func _light() -> void:
	_done.disabled = errand.text.strip_edges() == "" if _in_words else picked == ""


## True while a field has the keys.
func typing() -> bool:
	return [search, count, errand].any(func(f: LineEdit) -> bool: return f != null and f.has_focus())


func save() -> void:
	if _done.disabled:
		return
	if _in_words:
		game.errands.say(errand.text.strip_edges())
	else:
		game.errands.ask([[picked, _n]])
	close()


func close() -> void:
	if is_queued_for_deletion():
		return
	# The fields let the keys go first, so the phone's keyboard closes with the window.
	for f: LineEdit in [search, count, errand]:
		f.release_focus()
	closed.emit()
	queue_free()


func back() -> void:
	close()


## Escape closes it even while a field has the keys.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
