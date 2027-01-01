extends "res://src/client/ui/kit/window.gd"
## The window a tap on a board for notes opens (backlog 2о item 9, Placed.pin_note): the board itself, a sheet of paper
## in each place that has a note, with its first lines and who signed it; a tap on one opens it to read (OwnNoteWindow
## over this window), where its writer and whoever may build there take it off. Under the board, after a section strip,
## the written notes of the bag: a tap pins one in the first empty place (Protocol.NOTE_PIN), on any land; one who may
## not build there sees only those they wrote, and pins `note.each` at once (Placed.notes_left); with blank
## notes in the bag «Написать записку» writes one over this window. The board follows its copy as it comes anew
## (another's note pinned or taken). The cross or Escape closes it. `game` is the Main node; it stands in Hud.sign_window.

const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const OwnNoteWindow := preload("res://src/client/ui/things/own_note_window.gd")

const WIDTH := Kit.WIDTH
const ROW_H := Kit.BUTTON_H
## Sheets in a row of the board, and in one of a window two parts wide (a landscape screen).
const ACROSS := 3
const ACROSS_WIDE := 6
## A sheet's height, the room between sheets and the board's frame round them, in UI px.
const SHEET_H := 80
const SHEET_GAP := 6
const FRAME := 8
## The board's planks, the seams between them, its frame and the mark of an empty place.
const PLANK := Color("#a07c50")
const SEAM := Color("#8c6a42")
const WOOD := Color("#5a3d22")
const EMPTY := Color(0.2, 0.12, 0.05, 0.16)
const PLANK_W := 30
## The papers and the pins of the sheets, by place (as Props draws them on the board).
const PAPERS := [Color("#ece4cc"), Color("#dccfa8"), Color("#e6dcc6"), Color("#d2c096"), Color("#efe9d8")]
const PINS := [Color("#c0392f"), Color("#3d68ae"), Color("#c0392f"), Color("#4c8a3c"), Color("#d0a030"), Color("#3d68ae"), Color("#c0392f")]

signal closed

var game
## What names the board (Placed.key_at) and its item.
var cell: Vector3i
var item: String
var _rows: VBoxContainer
var _scroll: ScrollContainer
## The note open over this window, null for none.
var _over: Control = null
## What the parts were made of last (the board's notes, the notes in the bag): made anew only when it changes.
var _seen := ""
var _across := ACROSS


func _init(g, e: Dictionary) -> void:
	game = g
	cell = Placed.key_of(e)
	item = e.item


func _ready() -> void:
	var screen := size if size.x > 0.0 else get_viewport_rect().size
	if Kit.double_fits(screen):
		_across = ACROSS_WIDE
	build(Lang.t(Items.title(item)), 4, Kit.window_width(screen, true))
	_rows = Kit.column(6)
	_scroll = Kit.scroll(_rows)
	box.add_child(_scroll)
	refresh()
	game.placed.added.connect(_on_added)
	game.character.state_changed.connect(refresh)
	show_fitted()


func layout(screen: Vector2) -> void:
	_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, screen.y - 2 * MARGIN - 64.0)


## The board and the bag's notes anew.
func refresh() -> void:
	var notes: Array = game.placed.by_key(cell).get("notes", [])
	var inv = game.character.inventory
	var mine: Array[int] = []
	var me: int = game.link.my_id(0)
	var builds: bool = game.land == null or game.land.may_build_on(cell)
	var blank := -1
	for i in inv.slots.size():
		if inv.slots[i] == null:
			continue
		if Notes.body_of(inv.slots[i]) != "":
			if builds or Notes.read(Inventory.text_of(inv.slots[i])).by == me:
				mine.append(i)
		elif blank < 0 and Notes.is_blank(inv.slots[i][0]):
			blank = i
	var seen := str(notes) + str(blank) + str(builds) + str(mine.map(func(i: int) -> Array: return [i, Inventory.text_of(inv.slots[i])]))
	if seen == _seen:
		return
	_seen = seen
	Kit.clear(_rows)
	var hung := notes.size() - notes.count("")
	_rows.add_child(Kit.caption(Lang.f("[note_board_holds]", [hung, notes.size()])))
	_rows.add_child(_board(notes))
	_rows.add_child(Kit.section("act_place", "", "[note_board_pin]"))
	var room := notes.count("") if builds else Placed.notes_left(game.placed.by_key(cell), me) if not notes.is_empty() else 0
	if hung >= notes.size():
		_rows.add_child(Kit.note("[note_board_is_full]"))
	elif room <= 0:
		_rows.add_child(Kit.note("[note_board_no_more]"))
	elif mine.is_empty() and blank < 0:
		_rows.add_child(Kit.note("[note_board_no_notes]"))
	for i in mine:
		var n := Notes.shown(Inventory.text_of(inv.slots[i]))
		var b := _row(ItemIcons.of_stack(inv.slots[i]), str(n.body).replace("\n", " "), pin.bind(i))
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.disabled = room <= 0
		_rows.add_child(b)
	if blank >= 0:
		_rows.add_child(_row(ItemIcons.of_stack(inv.slots[blank]), "[note_board_write]", _open_slot.bind(blank)))
	if is_inside_tree() and panel != null:
		fit.call_deferred()


func _row(icon: Texture2D, text: String, action: Callable) -> Button:
	var b := Kit.button(text, action, 0.0, ROW_H)
	b.icon = icon
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return b


## The board: its planks and frame, and a sheet or an empty place for each of `notes`.
func _board(notes: Array) -> Control:
	var room := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, FRAME)
	room.draw.connect(_draw_board.bind(room))
	var grid := GridContainer.new()
	grid.columns = _across
	grid.add_theme_constant_override("h_separation", SHEET_GAP)
	grid.add_theme_constant_override("v_separation", SHEET_GAP)
	room.add_child(grid)
	for k in notes.size():
		grid.add_child(_sheet(k, notes[k]) if notes[k] != "" else _place())
	return room


func _draw_board(room: Control) -> void:
	room.draw_rect(Rect2(Vector2.ZERO, room.size), WOOD)
	var inside := Rect2(Vector2.ONE * 3, room.size - Vector2.ONE * 6)
	room.draw_rect(inside, PLANK)
	var x := inside.position.x + PLANK_W
	while x < inside.end.x - 2:
		room.draw_rect(Rect2(x, inside.position.y, 1, inside.size.y), SEAM)
		x += PLANK_W


## An empty place of the board.
func _place() -> Control:
	var c := ColorRect.new()
	c.color = EMPTY
	c.custom_minimum_size.y = SHEET_H
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	return c


## The sheet of note text `text` in place `k`: its first lines, who signed it, a pin at its top; a tap reads it.
func _sheet(k: int, text: String) -> Button:
	var n := Notes.shown(text)
	var paper: Color = PAPERS[k * 2 % PAPERS.size()]
	var b := Button.new()
	b.custom_minimum_size.y = SHEET_H
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.clip_contents = true
	for look: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = paper if look == "normal" else paper.lightened(0.25) if look == "hover" else paper.darkened(0.1)
		s.border_color = paper.darkened(0.3)
		s.border_width_bottom = 2
		s.border_width_right = 1
		b.add_theme_stylebox_override(look, s)
	b.pressed.connect(read.bind(k))
	var words := UiStyle.label(n.body, UiStyle.DARK_INK)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.clip_text = true
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_left = 6
	words.offset_right = -5
	words.offset_top = 10
	words.offset_bottom = -20
	b.add_child(words)
	var by := UiStyle.label(n.author, UiStyle.PAPER_FADED)
	by.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	by.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	by.clip_text = true
	by.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	by.mouse_filter = Control.MOUSE_FILTER_IGNORE
	by.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	by.offset_left = 6
	by.offset_right = -6
	by.offset_top = -19
	by.offset_bottom = -4
	b.add_child(by)
	var pin_at := Control.new()
	pin_at.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin_at.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	pin_at.draw.connect(_draw_pin.bind(pin_at, PINS[k % PINS.size()]))
	b.add_child(pin_at)
	return b


func _draw_pin(c: Control, color: Color) -> void:
	c.draw_rect(Rect2(-2, 3, 6, 6), Color(0, 0, 0, 0.25))
	c.draw_rect(Rect2(-3, 2, 6, 6), color.darkened(0.3))
	c.draw_rect(Rect2(-3, 2, 5, 5), color)
	c.draw_rect(Rect2(-2, 3, 2, 2), color.lightened(0.45))


## The note in place `k` opened to read over this window.
func read(k: int) -> void:
	_open(OwnNoteWindow.on_board(game, cell, k))


func _open_slot(i: int) -> void:
	_open(OwnNoteWindow.of_slot(game, i))


func _open(w: Control) -> void:
	_over = w
	_over.closed.connect(_over_closed)
	panel.visible = false
	add_child(_over)


func _over_closed() -> void:
	_over = null
	if not is_instance_valid(panel):
		return
	panel.visible = true
	refresh()


## The written note in slot `i` of the bag pinned on the board.
func pin(i: int) -> void:
	game.net.request(Protocol.NOTE_PIN, [cell, i])


func _on_added(e: Dictionary) -> void:
	if Placed.key_of(e) == cell and Placed.is_note_board(e) and _over == null:
		refresh()


## Whether a note written over the board has the keys (Hud.typing).
func typing() -> bool:
	return _over != null and _over.typing()


func close() -> void:
	if _over != null:
		_over.close()
	if game.placed.added.is_connected(_on_added):
		game.placed.added.disconnect(_on_added)
	if game.character.state_changed.is_connected(refresh):
		game.character.state_changed.disconnect(refresh)
	closed.emit()
	queue_free()


func back() -> void:
	if _over != null:
		_over.back()
		return
	close()
