extends "res://src/client/ui/things/book_window.gd"
## A book written and its cover drawn with no world (page «Редакторы» of the main menu, from WorksWindow): the
## book's window over a work of the device (Works.BOOKS) in place of a book in the bag. «Сохранить» hands it to the
## list to be kept (`kept`); the place and the date, which only a world has, are not put into its text here, and the
## cover's dyes are free (PaintWindow.free_dyes). Over a text not saved the cross asks a second tap, as in every editor.

const Works := preload("res://src/client/ui/editor/works.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")

## «Сохранить»: the work to keep.
signal kept(work: Dictionary)

## The book as the device keeps it.
var work := {}
## A line over «Сохранить», on both tabs: what stands in the way.
var _told: Label
var _ask := TwoTap.new(3.0)


func _init(g, w: Dictionary) -> void:
	super._init(g)
	work = w.duplicate()
	# As a book in the bag: its writer names it and draws its cover.
	slot = 0
	backdrop = Color(0, 0, 0, 0)


## The work as a book's stack, written by this player.
func stack():
	return Inventory.stack(Books.written_item(), 1, 0, null, Inventory.NORMAL, Books.make(Books.written_item(), work.cover,
		game.link.my_id(0), Lang.t(game.link.player_name), work.title, work.body, work.picture))


## The text's page without «Место» and «Дата».
func _text_page() -> Control:
	var page := super._text_page()
	var puts := page.get_child(page.get_child_count() - 1)
	for i in 2:
		(puts.get_child(i) as Control).visible = false
	return page


func _bottom() -> Control:
	var col := Kit.column(4)
	_told = Kit.note("")
	_told.visible = false
	col.add_child(_told)
	_save = Kit.accent_button("[save]", save, 0.0, ROW_H)
	col.add_child(_save)
	return col


func say(text: String) -> void:
	_told.text = text
	_told.visible = text != ""


func _changed() -> void:
	super._changed()
	_ask.disarm()
	say("")


func draw_map() -> void:
	super.draw_map()
	_map.set_free()


func _send(picture: String, dye: Variant = null) -> void:
	var w := _written()
	_sent = {"title": w.title, "body": w.body, "picture": picture, "cover": dye if dye is String else cover}
	kept.emit(_sent.duplicate())


## The list kept the work, or has no room for it (`ok` false).
func answer(ok: bool) -> void:
	if not ok:
		_sent = {}
		say("[works_no_room]")
		if _map != null:
			_map.say("[works_no_room]")
		return
	work = Works.clean_work(Works.BOOKS, _sent)
	_bag_changed()


func back() -> void:
	if _map == null and changed() and not _ask.ask(cross):
		say("[editor_unsaved_close]")
		return
	super.back()
