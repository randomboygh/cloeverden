extends "res://tests/unit/test_case.gd"
## The bounds of what is typed or pasted (docs/systems/ui/kit.md «Text fields»): every field and box of the kit holds only so many
## letters, so a page pasted by mistake does not stop the game; an odd number in the content editor stays a word.

const Kit := preload("res://src/client/ui/kit/kit.gd")
const TextBox := preload("res://src/client/ui/kit/text_box.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")

const PAGE := 1000000


func run() -> void:
	_test_fields()
	_test_boxes()
	_test_no_bare_fields()
	_test_odd_numbers()


func _test_fields() -> void:
	var f := Kit.field()
	f.text = "a".repeat(PAGE)
	_check(f.text.length() == Kit.FIELD_MOST, "a field with no bound of its own has the kit's")
	f.free()
	f = Kit.field("", 0.0, 8)
	f.text = "a".repeat(PAGE)
	_check(f.text.length() == 8, "one with a bound keeps to it")
	f.free()
	_check(CharacterCode.read("a".repeat(PAGE)) == "", "a page is no code of a character")


func _test_boxes() -> void:
	var b := Kit.text_box("", 100.0, 60.0, 300) as TextBox
	b.put("ab ".repeat(PAGE))
	_check(b.text.length() == 300 * TextBox.ROOM, "a box takes what it has room for (%d)" % b.text.length())
	b.put("more")
	_check(b.text.length() == 300 * TextBox.ROOM, "and no more when full")
	b.select_all()
	b.put("new\nwords")
	_check(b.text == "new\nwords", "what is pasted takes the place of what was selected: " + b.text)
	DisplayServer.clipboard_set("x".repeat(5000))
	if DisplayServer.clipboard_get().length() == 5000:
		b.paste()
		_check(b.text.length() == 300 * TextBox.ROOM, "the engine's own paste goes the same way (%d)" % b.text.length())
	b.editable = false
	b.select_all()
	b.put("no")
	_check(b.text != "no", "a box to read takes nothing")
	b.free()


## No window makes a field or a box past the kit, where nothing bounds it.
func _test_no_bare_fields() -> void:
	var todo: Array[String] = ["res://src/client"]
	while not todo.is_empty():
		var dir: String = todo.pop_back()
		for d in DirAccess.get_directories_at(dir):
			todo.append(dir.path_join(d))
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd") and not dir.ends_with("/kit"):
				var code := FileAccess.get_file_as_string(dir.path_join(file))
				_check(not code.contains("LineEdit.new()") and not code.contains("TextEdit.new()"), "%s makes its fields by the kit" % file)


func _test_odd_numbers() -> void:
	_check(Yaml.new().parse("1e999") is String and Yaml.new().parse("[1e999, 2.5]") == ["1e999", 2.5], "a number past any stays a word")
