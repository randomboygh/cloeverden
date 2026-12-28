extends "res://tests/unit/test_case.gd"
## The looks picked by tabs with pictures (LooksBoard), on the «Персонаж» page (CharacterPage), and the name made up for a
## player who has none (MadeName).

const LooksBoard := preload("res://src/client/ui/character/looks_board.gd")
const CharacterPage := preload("res://src/client/ui/character/character_page.gd")
const MadeName := preload("res://src/client/ui/character/made_name.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const Looks := preload("res://src/shared/content/looks.gd")


func run() -> void:
	_test_board()
	_test_names()
	_test_page()


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.pressed = true
	e.physical_keycode = code
	return e


func _test_board() -> void:
	_check(LooksBoard.FIELDS.size() == Looks.FIELDS.size() and Looks.FIELDS.all(func(f: String) -> bool: return LooksBoard.FIELDS.has(f)),
		"every field of the looks has its tab")
	var board := LooksBoard.new()
	var told := []
	board.picked.connect(func(field: String, option: Variant) -> void: told.append([field, option]))
	var look := Looks.default_look()
	board.show_looks(look)
	_check(board.field == "build" and board._grid.get_child_count() == Looks.ids("build").size(), "it opens on the first tab, a picture an option")
	board.open("hair")
	var all := Looks.ids("hair")
	var lit := func() -> Array: return range(board._grid.get_child_count()).filter(func(i: int) -> bool:
		return board._grid.get_child(i).get_meta("lit", false))
	var named := func() -> Array: return range(board._grid.get_child_count()).filter(func(i: int) -> bool:
		return board._grid.get_child(i).has_meta("name") and board._grid.get_child(i).get_meta("name").visible)
	_check(named.call() == lit.call() and board._grid.get_child(lit.call()[0]).get_meta("name").text == LooksBoard.title_of("hair", look.hair),
		"its name stands on it")
	_check(board._grid.get_child_count() == all.size() and lit.call() == [all.find(look.hair)], "the option picked is lit, and it alone")
	board._grid.get_child(all.find("afro")).pressed.emit()
	_check(told == [["hair", "afro"]], "a tap on a picture picks it: %s" % [told])
	var tile: Node = board._grid.get_child(0)
	board.show_looks(look.merged({"hair": "afro"}, true))
	_check(board._grid.get_child(0) == tile and lit.call() == [all.find("afro")] and named.call() == lit.call(), "a pick lights another, the pictures stay")
	board.show_looks(look.merged({"hair": "afro", "skin": 7}, true))
	_check(board._grid.get_child(0) != tile and board.field == "hair", "another skin draws them anew on the same tab")
	told.clear()
	board.key(_key(KEY_RIGHT))
	board.key(_key(KEY_LEFT))
	_check(told == [["hair", all[posmod(all.find("afro") + 1, all.size())]], ["hair", all[all.find("afro") - 1]]], "left and right pick the next: %s" % [told])
	board.key(_key(KEY_DOWN))
	_check(board.field == "hair_colour" and board._grid.get_child_count() == Looks.count("hair_colour"), "down opens the next tab")
	_check(not board.key(_key(KEY_ENTER)), "other keys are the window's")
	board.free()
	var page := LooksBoard.new()
	page.show_looks(look)
	page.open("hair")
	page.see_all()
	_check(page._scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and page._scroll.custom_minimum_size.y == 0.0,
		"in a page that scrolls whole the pictures have no scroll")
	page.see_rows()
	_check(page._scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO and page._scroll.custom_minimum_size.y > 0.0, "and one of their own again")
	page.free()
	var mirror := LooksBoard.new(Looks.MIRROR)
	_check(mirror._tabs.get_child_count() == Looks.MIRROR.size(), "a mirror's board has what a mirror changes")
	mirror.free()


func _test_names() -> void:
	var look := Looks.default_look()
	_check(MadeName.list_for(look) == MadeName.ANY, "a plain look has a name for anyone")
	_check(MadeName.list_for(look.merged({"beard": "goatee", "hair": "braids"}, true)) == MadeName.LISTS.men, "one with a beard a man's")
	_check(MadeName.list_for(look.merged({"hair": "braids"}, true)) == MadeName.LISTS.women, "one with braids a woman's")
	for list: String in MadeName.LISTS.values() + [MadeName.ANY]:
		for code: String in ["en", "ru"]:
			var was := Lang.code
			Lang.use(code)
			var names := Array(Lang.t(list).split(",")).map(func(n: String) -> String: return n.strip_edges())
			Lang.use(was)
			_check(names.size() >= 10 and names.all(func(n: String) -> bool: return n != "" and n.length() <= ServerList.NAME_MAX), "%s has names in %s" % [list, code])
	_check(MadeName.pick(MadeName.ANY, "Moss") != "Moss", "another name than the one there")


func _test_page() -> void:
	var was: String = ServerList.path
	ServerList.path = "user://test_made_name.cfg"
	DirAccess.remove_absolute(ServerList.path)
	var page := CharacterPage.new(300.0)
	var first := page.name_field.text
	_check(first != "" and page.name_is_new and ServerList.player_name() == first and ServerList.name_is_made(), "a player with no name gets one: %s" % first)
	page._pick("beard", "beard")
	_check(MadeName.LISTS.men == page._names and page.name_field.text != first, "it goes with the look")
	var second := page.name_field.text
	page._pick("skin", 3)
	_check(page.name_field.text == second, "a look that suits it leaves it")
	page._roll()
	_check(page.name_field.text != second and ServerList.player_looks() == page.looks, "a look at random brings another")
	var field := page.name_field
	var watch: Node = field.get_children().filter(func(c: Node) -> bool: return c.has_method("_take"))[0]
	watch._take()
	_check(field.text == "" and ServerList.player_name() != "", "a tap on a name made up empties the field for one's own")
	field.focus_exited.emit()
	_check(field.text == ServerList.player_name(), "left empty, it is back")
	page.name_field.text = "Аня"
	page.name_field.text_changed.emit("Аня")
	watch._take()
	_check(field.text == "Аня", "a name typed is not emptied")
	page._roll()
	page._pick("beard", "" if page.looks.beard != "" else "beard")
	_check(page.name_field.text == "Аня" and ServerList.player_name() == "Аня", "a name typed stays")
	page.name_field.text_changed.emit("")
	page.free()
	page = CharacterPage.new(300.0)
	_check(page.name_field.text == "" and not page.name_is_new, "a name wiped out is not made up again")
	page.free()
	DirAccess.remove_absolute(ServerList.path)
	ServerList.path = was
