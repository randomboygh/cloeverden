extends "res://src/client/ui/kit/window.gd"
## Naming a tame animal (its card's pencil, AnimalCard): one line to type in, a die for another of the names given
## (Bonds.NAMES), and the button that asks the server to name it so (Protocol.NAME_ANIMAL). A name of those given, left as
## it is, is not sent as typed: it stays a key, which every player reads in their own language.

const Bonds := preload("res://src/shared/game/beasts/bonds.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

const WIDTH := Kit.WIDTH

signal closed

var game
var animal
var field: LineEdit


func _init(g, a) -> void:
	game = g
	animal = a


func _ready() -> void:
	build("[name_the_animal]", 6, WIDTH)
	field = Kit.field("", 0.0, Bonds.NAME_MOST)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.text = Lang.t(Bonds.called(animal))
	field.text_submitted.connect(func(_t: String) -> void: save())
	box.add_child(field)
	var row := Kit.row(6)
	var another := Kit.button("[another_name]", _another)
	another.icon = UiStyle.icon("dice")
	var done := Kit.accent_button("[save]", save)
	for b: Button in [another, done]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	box.add_child(row)
	show_fitted()
	if not game.controls.touch:
		field.grab_focus()
		field.select_all()


## True while the field has the keys.
func typing() -> bool:
	return field != null and field.has_focus()


## Another of the names given, picked by the server among those the player's others do not have.
func _another() -> void:
	game.net.request(Protocol.NAME_ANIMAL, [animal.id, ""])
	close()


func save() -> void:
	var text := field.text.strip_edges()
	if text != "" and text != Lang.t(Bonds.called(animal)):
		game.net.request(Protocol.NAME_ANIMAL, [animal.id, text])
	close()


func close() -> void:
	if is_queued_for_deletion():
		return
	# The field lets the keys go first, so the phone's keyboard closes with the window.
	field.release_focus()
	closed.emit()
	queue_free()


func back() -> void:
	close()


## Escape closes it even while the field has the keys.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
