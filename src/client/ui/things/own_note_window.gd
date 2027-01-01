extends "res://src/client/ui/kit/window.gd"
## The window of a player's note (backlog 2о item 4, Notes): opened from the bag (`slot`: a blank note or a written
## one), from a note lying on the ground (`drop`: its chunk and place in WorldData.drops) from one hung on a wall
## or a trunk (`cell`: Placed.is_note) or from one on a board (`cell` and `pin`, NoteBoardWindow). In the bag a blank note, or one the player wrote, is written in a box of a
## few lines, its letters counted; «Сохранить» (on the right) writes it through the server (Protocol.NOTE_WRITE),
## green once the bag holds it, and it is signed by itself. Anyone else reads its words and who signed them. A note
## on the ground is taken into the bag by «Взять» (on the right, Protocol.GATHER of the drop: a written note is
## never picked up by the feet); one hung up is taken down by «Снять» (on the left, Protocol.PROP_TAKE) by its
## writer or whoever may build there. the cross or Escape closes it. `game` is the Main node; it stands in
## Hud.sign_window.

const TextBox := preload("res://src/client/ui/kit/text_box.gd")
const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")

const WIDTH := Kit.WIDTH
const ROW_H := Kit.BUTTON_H
## The box of the words: its height, in UI px.
const BODY_H := 150

signal closed

var game
## The note's place: a slot of the bag (-1: none), a drop [chunk key, its place] ([] none) or a wall's cell.
var slot := -1
var drop: Array = []
var cell := Vector3i.ZERO
## Its place on the board at `cell` (Placed.pin_note), -1 for one that hangs by itself.
var pin := -1
## The note's item and text as the window opened (or last saved).
var item := ""
var text := ""
var writes := false
var _body: TextEdit
var _count: Label
var _save: Button
## The words «Сохранить» sent last ("" when nothing waits for the server).
var _sent := ""


## The note in slot `i` of the bag.
static func of_slot(g, i: int):
	var w = load("res://src/client/ui/things/own_note_window.gd").new(g)
	w.slot = i
	return w


## The note lying on the ground in chunk `key` at place `i` of its drops.
static func on_ground(g, key: Vector2i, i: int):
	var w = load("res://src/client/ui/things/own_note_window.gd").new(g)
	w.drop = [key, i]
	return w


## The note hung at `at` (Placed.is_note).
static func hung(g, at: Vector3i):
	var w = load("res://src/client/ui/things/own_note_window.gd").new(g)
	w.cell = at
	return w


## The note in place `k` of the board at `at` (Placed.is_note_board).
static func on_board(g, at: Vector3i, k: int):
	var w = hung(g, at)
	w.pin = k
	return w


func _init(g) -> void:
	game = g


## The note's stack now (its item and text), null when it is gone.
func stack():
	if slot >= 0:
		var inv = game.character.inventory
		var s = inv.slots[slot] if slot < inv.slots.size() else null
		return s if s != null and Notes.any_note(s[0]) else null
	if not drop.is_empty():
		var list: Array = game.world.drops_at(drop[0])
		if drop[1] >= list.size():
			return null
		var d: Array = list[drop[1]]
		var data: Variant = d[3] if d.size() > 3 else 1
		var said: String = str(data.get("text", "")) if data is Dictionary else ""
		return Inventory.stack(str(d[0]), 1, 0, null, Inventory.NORMAL, said) if Notes.is_note(str(d[0])) else null
	var e: Dictionary = game.placed.by_key(cell)
	if pin >= 0:
		var notes: Array = e.get("notes", [])
		return Inventory.stack(Notes.written_item(), 1, 0, null, Inventory.NORMAL, notes[pin]) if pin < notes.size() and notes[pin] != "" else null
	return Inventory.stack(e.item, 1, 0, null, Inventory.NORMAL, e.get("text", "")) if not e.is_empty() and Notes.is_note(e.item) else null


func _ready() -> void:
	var s = stack()
	if s == null:
		close.call_deferred()
		return
	item = s[0]
	text = Inventory.text_of(s)
	writes = slot >= 0 and _may_write(s)
	build(Lang.t(Items.title(_note_item())), 6, WIDTH)
	if writes:
		_writing()
	else:
		_reading()
	var bottom := _bottom()
	if bottom != null:
		box.add_child(bottom)
	if slot >= 0:
		game.character.state_changed.connect(_bag_changed)
	show_fitted()
	if writes and not game.controls.touch:
		_body.grab_focus()


## Whether the player writes in note stack `s` of the bag: a blank one, or one they wrote.
func _may_write(s: Array) -> bool:
	return Notes.is_blank(s[0]) or Notes.read(Inventory.text_of(s)).by == game.link.my_id(0)


## The written note's item (a blank one's `note_to`).
func _note_item() -> String:
	return Items.get_item(Items.get_item(item).note_to).id if Notes.is_blank(item) else item


## The words and who signed them, to read.
func _reading() -> void:
	var n := Notes.shown(text)
	var words := UiStyle.label(n.body if n.body != "" else "[nothing_is_written_here]", UiStyle.INK if n.body != "" else UiStyle.MUTED)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = WIDTH
	if n.body != "":
		words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(words)
	if n.author != "":
		var sign := Kit.note(Lang.f("[book_signature]", [n.author]))
		sign.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sign.custom_minimum_size.x = WIDTH
		box.add_child(sign)


## The box of the words, its letters counted, and the signature it will have.
func _writing() -> void:
	_body = TextBox.new(Notes.letters(_note_item()))
	_body.text = Notes.read(text).body
	_body.placeholder_text = Lang.t("[note_hint]")
	_body.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_body.custom_minimum_size = Vector2(WIDTH, BODY_H)
	_body.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_body.text_changed.connect(_changed)
	box.add_child(_body)
	var row := Kit.row(4)
	var sign := Kit.note(Lang.f("[book_signature]", [Lang.t(game.link.player_name)]))
	sign.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sign.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sign)
	_count = Kit.note("")
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_count)
	box.add_child(row)


## What can be done with the note, null for nothing: «Сохранить», «Взять» or «Снять».
func _bottom() -> Button:
	if writes:
		_save = Kit.accent_button("[save]", save, 0.0, ROW_H)
		_changed()
		return _save
	if not drop.is_empty():
		return Kit.accent_button("[note_take]", take, 0.0, ROW_H)
	if slot < 0 and _may_take_down():
		return Kit.button("[note_take_down]", take_down, 0.0, ROW_H)
	return null


## Whether the player may take the hung note down: its writer, or whoever may build where it hangs (the
## client's copy of the land).
func _may_take_down() -> bool:
	if Notes.read(text).by == game.link.my_id(0):
		return true
	return game.land == null or game.land.may_build_on(cell)


## The words changed: the count told anew, «Сохранить» amber again.
func _changed() -> void:
	if _body == null:
		return
	var n := _body.text.length()
	var most := Notes.letters(_note_item())
	_count.text = Lang.f("[book_letters]", [n, most])
	_count.add_theme_color_override("font_color", UiStyle.MUTED if n <= most else UiStyle.DANGER)
	_paint_save()


## «Сохранить» amber while there is something to save, green once the note says it.
func _paint_save() -> void:
	if changed():
		UiStyle.accent(_save)
	else:
		UiStyle.succeed(_save, true)


## Whether the words differ from the note's (a blank one is never saved).
func changed() -> bool:
	return writes and (Notes.is_blank(item) or Notes.clean(_note_item(), _body.text) != Notes.read(text).body)


## «Сохранить»: the words written through the server; green once the bag holds them (`_bag_changed`).
func save() -> void:
	if not changed() or Notes.clean(_note_item(), _body.text) == "":
		_paint_save()
		return
	_sent = Notes.clean(_note_item(), _body.text)
	game.net.request(Protocol.NOTE_WRITE, [slot, _body.text.left(Notes.letters(_note_item()) * 2)])


## The bag changed: when the slot's note says what was sent, it is saved (a blank one is a note now).
func _bag_changed() -> void:
	var s = stack()
	if s == null or not Notes.is_note(s[0]) or _sent == "" or Notes.read(Inventory.text_of(s)).body != _sent:
		return
	_sent = ""
	item = s[0]
	text = Inventory.text_of(s)
	_paint_save()


## «Взять»: the note on the ground into the bag; the window closes.
func take() -> void:
	if stack() != null and Inventory.text_of(stack()) == text:
		game.net.request(Protocol.GATHER, [{"drop": drop.duplicate()}])
	close()


## «Снять»: the hung note into the bag; the window closes.
func take_down() -> void:
	if pin >= 0:
		if stack() != null and Inventory.text_of(stack()) == text:
			game.net.request(Protocol.NOTE_UNPIN, [cell, pin])
	else:
		game.net.request(Protocol.PROP_TAKE, [cell])
	close()


## True while the box has the keys (the phone's keyboard is up).
func typing() -> bool:
	return _body != null and _body.has_focus()


func close() -> void:
	if _body != null:
		_body.release_focus()
	if game.character.state_changed.is_connected(_bag_changed):
		game.character.state_changed.disconnect(_bag_changed)
	closed.emit()
	queue_free()


func back() -> void:
	close()


## Escape closes it even while the box has the keys.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE and typing():
		get_viewport().set_input_as_handled()
		close()
