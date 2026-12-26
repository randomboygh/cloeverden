extends "res://src/client/ui/kit/window.gd"
## «Два персонажа»: the file of saves just taken in (SavesFile, «Загрузить из файла») brings another character than the
## one servers know this device by. Asked once, before the game starts again: `chosen` says whether the file's goes on
## here. The other one is set aside (PlayerCode) and comes back by «Код персонажа».

const Lang := preload("res://src/shared/content/lang.gd")

const ROW_H := 44

signal chosen(from_file: bool)

## What the player was called there and here.
var _there := ""
var _here := ""


func _init(there: String, here: String) -> void:
	_there = there
	_here = here


func _ready() -> void:
	closes = false
	build("[two_characters]", 8, Kit.WIDTH)
	box.add_child(Kit.note("[another_character_in_the_file]"))
	box.add_child(_choice("[play_the_file_s]", _there, true))
	box.add_child(_choice("[play_the_one_here]", _here, false))
	box.add_child(Kit.note("[the_other_one_can_be_back]"))
	show_fitted()


func _choice(text: String, name: String, from_file: bool) -> Button:
	var b := Kit.accent_button("", Callable(), 0, ROW_H) if from_file else Kit.button("", Callable(), 0, ROW_H)
	b.text = Lang.t(text) if name == "" else "%s\n%s" % [Lang.t(text), name]
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.pressed.connect(chosen.emit.bind(from_file))
	return b
