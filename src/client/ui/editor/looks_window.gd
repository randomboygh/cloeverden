extends "res://src/client/ui/kit/window.gd"
## The character's editor on its own (page «Редакторы» of the main menu): the tab «Персонаж» of «Новая игра»
## (CharacterPage: the figure, the name and the looks, kept on the device at every step), with the cross in the
## corner. Characters made after take them; one met again in its world keeps its own.

const TabRow := preload("res://src/client/ui/tab_row.gd")
const CharacterPage := preload("res://src/client/ui/character_page.gd")

const ROW_H := Kit.BUTTON_H

signal closed

var _character: CharacterPage


func _init(_g) -> void:
	backdrop = Color(0, 0, 0, 0)


func _ready() -> void:
	full = true
	build("[character]", 6)
	_character = CharacterPage.new(Kit.ROW, true, true)
	_character.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_character.scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_character.scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_character)
	box.add_child(Kit.note("[looks_for_new]"))
	show_fitted()


func layout(screen: Vector2) -> void:
	var wide := Kit.double_fits(screen, MARGIN)
	_character.vertical = not wide
	_character.set_wide(wide)
	_character.scroll.custom_minimum_size.y = 80.0


func back() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if _character.key(event):
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)
