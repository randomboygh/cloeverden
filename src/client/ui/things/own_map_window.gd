extends "res://src/client/ui/kit/window.gd"
## The map of a treasure a player buried (OwnTreasure), opened from the bag or a chest: the drawing of the place
## (MapSketch), how far and which way its cross lies from the player, and its maker's hint. The maker, while it is in
## their own bag, writes the hint in a box, its letters counted; «Сохранить» sends it (Protocol.MAP_WRITE), green once
## the map says it. Anyone else reads it. Opened by Hud.open_treasure_map, as the chest is buried too; the cross or
## Escape closes it.

const TextBox := preload("res://src/client/ui/kit/text_box.gd")
const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const OwnTreasure := preload("res://src/shared/game/placed/own_treasure.gd")
const NoteWindow := preload("res://src/client/ui/things/note_window.gd")
const MapSketch := preload("res://src/client/ui/things/map_sketch.gd")

const WIDTH := Kit.WIDTH
const HINT_H := 62

signal closed

var game
var bag
var slot: int
var _stack: Array = []
var _hint: TextEdit
var _count: Label
var _save: Button


func _init(g, bag_of, i: int) -> void:
	game = g
	bag = bag_of
	slot = i


## The map's stack now, null once it is gone from its slot.
func stack() -> Variant:
	var s = bag.slots[slot] if slot >= 0 and slot < bag.slots.size() else null
	return s if s != null and OwnTreasure.is_map(s[0]) else null


func _ready() -> void:
	var s = stack()
	if s == null:
		close.call_deferred()
		return
	_stack = s
	var m := OwnTreasure.read(Inventory.text_of(s))
	build(Lang.t(Items.title(s[0])), 6, WIDTH)
	var picture := TextureRect.new()
	picture.texture = ImageTexture.create_from_image(MapSketch.draw(m.sketch))
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	box.add_child(picture)
	var at = Treasure.spot_of(s)
	if at != null:
		var me: Vector3 = game.player.position / game.CELL
		var way := Kit.note(NoteWindow.where(Vector2(at) - Vector2(me.x, me.z), game.CELL))
		way.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		way.custom_minimum_size.x = WIDTH
		box.add_child(way)
	if bag == game.character.inventory and m.by == game.link.my_id(0):
		_writing(m)
	else:
		_reading(m)
	game.character.state_changed.connect(_bag_changed)
	show_fitted()


func _reading(m: Dictionary) -> void:
	if m.hint != "":
		var words := UiStyle.label(m.hint, UiStyle.INK)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = WIDTH
		words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		box.add_child(words)
	if m.author != "":
		var sign := _signature(m.author)
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sign.custom_minimum_size.x = WIDTH
		box.add_child(sign)


func _signature(author: String) -> Label:
	var sign := Kit.note(Lang.f("[book_signature]", [author]))
	sign.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return sign


func _writing(m: Dictionary) -> void:
	_hint = TextBox.new(OwnTreasure.LETTERS)
	_hint.text = m.hint
	_hint.placeholder_text = Lang.t("[hint_hint]")
	_hint.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_hint.custom_minimum_size = Vector2(WIDTH, HINT_H)
	_hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_hint.text_changed.connect(_changed)
	box.add_child(_hint)
	var row := Kit.row(4)
	var sign := _signature(Lang.t(m.author))
	sign.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sign)
	_count = Kit.note("")
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_count)
	box.add_child(row)
	_save = Kit.accent_button("[save]", save, 0.0, Kit.BUTTON_H)
	box.add_child(_save)
	_changed()


## Whether the box says something else than the map.
func changed() -> bool:
	return _hint != null and OwnTreasure.clean(_hint.text) != OwnTreasure.read(Inventory.text_of(_stack)).hint


func _changed() -> void:
	var n := _hint.text.length()
	_count.text = Lang.f("[book_letters]", [n, OwnTreasure.LETTERS])
	_count.add_theme_color_override("font_color", UiStyle.MUTED if n <= OwnTreasure.LETTERS else UiStyle.DANGER)
	_paint_save()


func _paint_save() -> void:
	if changed():
		UiStyle.accent(_save)
	else:
		UiStyle.succeed(_save, true)


func save() -> void:
	if changed():
		game.net.request(Protocol.MAP_WRITE, [slot, OwnTreasure.clean(_hint.text)])


## The bag changed: the map says what was sent, or is no longer there.
func _bag_changed() -> void:
	var s = stack()
	if s == null or OwnTreasure.read(Inventory.text_of(s)).at != OwnTreasure.read(Inventory.text_of(_stack)).at:
		close()
		return
	_stack = s
	if _save != null:
		_paint_save()


## True while the box has the keys (the phone's keyboard is up).
func typing() -> bool:
	return _hint != null and _hint.has_focus()


func close() -> void:
	if _hint != null:
		_hint.release_focus()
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
