extends "res://src/client/ui/kit/window.gd"
## «Копии мира» (decision 454): the copies kept of a world of one's own (WorldCopies), the newest first, each with its day,
## how long ago and why it was made, and «Вернуться», which asks first: the world is as it was then, a copy of it as it is now
## kept too. `closed(back)` says whether it went back; the world behind the menu is saved first and no more after.

const Lang := preload("res://src/shared/content/lang.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const WorldBackups := preload("res://src/shared/world/world_backups.gd")
const WorldCopies := preload("res://src/client/common/world_copies.gd")
const WorldList := preload("res://src/client/ui/menu/world_list.gd")

const ROW_H := 46
const BUTTON := 100
const WHY := {WorldBackups.PLANNED: "[backups_daily]", WorldBackups.ASKED: "[backup_by_hand]", WorldBackups.BEFORE: "[backup_before_going_back]",
	WorldBackups.FILE: "[copy_before_a_file]", WorldBackups.ANEW: "[copy_before_anew]"}

signal closed(back: bool)

var game
## The world: a row of WorldStore.list_worlds.
var world := {}
var _rows: VBoxContainer
var _said: Label
var _asks := TwoTap.new(4.0)
var _busy := false


func _init(g, w: Dictionary) -> void:
	game = g
	world = w


func _ready() -> void:
	build("[backups_title]", 8, Kit.WIDTH)
	var most := WorldCopies.kept()
	box.add_child(Kit.note("[copies_about_one]" if most == 1 else Lang.line("[copies_about_d]", [most])))
	_rows = Kit.column(6)
	box.add_child(_rows)
	var now := int(Time.get_unix_time_from_system())
	for b in WorldBackups.listed(world.dir):
		_rows.add_child(_row(b, now))
	if _rows.get_child_count() == 0:
		_rows.add_child(Kit.caption("[no_backups_yet]"))
	_said = Kit.note("", 0.0, UiStyle.DANGER)
	_said.visible = false
	box.add_child(_said)
	_asks.paint = func(b: Button, on: bool) -> void:
		UiStyle.arm(b, on)
		b.text = "[go_back_for_sure]" if on else "[go_back_to_copy]"
	show_fitted()


func back() -> void:
	if not _busy:
		closed.emit(false)


func _row(b: Dictionary, now: int) -> Control:
	var row := Kit.row(6)
	# Its words on a button's plate, which answers no tap.
	var plate := Kit.button("%s\n%s" % [Lang.f("[day_ago]", [b.day, WorldList.ago_unix(b.at, now)]), Lang.t(WHY.get(b.why, WHY.asked))],
		Callable(), 0, ROW_H)
	plate.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.focus_mode = Control.FOCUS_NONE
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(plate)
	row.add_child(_asks.guard(Kit.button("[go_back_to_copy]", Callable(), BUTTON, ROW_H), go_back.bind(b.name)))
	return row


## The world goes back to copy `name`, unless somebody else on this computer plays it by now.
func go_back(name: String) -> void:
	if _busy:
		return
	if game.save.taken(world.dir):
		_tell("[world_played_already]")
		return
	_busy = true
	for row in _rows.get_children():
		row.get_child(1).disabled = true
	_tell("[copying_the_world]", UiStyle.MUTED)
	var plays: bool = game.save.world_dir() == world.dir
	var was: bool = game.save.active
	if plays:
		game.save.flush()
		game.save.active = false
	var error: String = await WorldCopies.go_back(world.dir, name, get_tree())
	_busy = false
	if error == "":
		closed.emit(true)
		return
	if plays:
		game.save.active = was
	for row in _rows.get_children():
		row.get_child(1).disabled = false
	_tell(error)


func _tell(text: String, color := UiStyle.DANGER) -> void:
	_said.text = text
	_said.add_theme_color_override("font_color", color)
	_said.visible = true
