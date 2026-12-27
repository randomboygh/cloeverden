extends VBoxContainer
## «Копии мира»: the copies the server keeps of its world, a page of its window (HostScreen; 2п item 3, decision 227) opened by
## its line on the tab «Сервер» (`row_text`), as WorldBackups.told says them: how often they are made (that is set on
## «Настройки»), «Сделать копию сейчас» and the copies, the newest first, each with «Вернуть», which asks first: everyone is
## put out for a moment and the world is as it was then. `run` does a command of the host's (HostScreen._run).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const LoadSheet := preload("res://src/client/ui/debug/load_sheet.gd")
const WorldList := preload("res://src/client/ui/menu/world_list.gd")

const WIDTH := Kit.ROW
const BUTTON := 84
const ROW_H := 34
## Why one was made (WorldBackups), said in its row; those of the schedule say nothing.
const WHY := {"asked": "[backup_by_hand]", "before": "[backup_before_going_back]"}

var _run: Callable
var _plan: Label
var _make: Button
var _rows: VBoxContainer
var _shown: Variant = null
var _asks := TwoTap.new(4.0)


func _init(run: Callable) -> void:
	_run = run
	add_theme_constant_override("separation", 6)
	_plan = Kit.note("", WIDTH)
	add_child(_plan)
	_make = Kit.button("[make_a_backup]", _run.bind("backup"), WIDTH)
	add_child(_make)
	add_child(Kit.section("clock", "", "[backups_kept]"))
	add_child(Kit.note("[backups_about]", WIDTH))
	_rows = Kit.column(4)
	add_child(_rows)
	_asks.paint = _paint


## The line of the tab «Сервер» for `told` (WorldBackups.told; {} while a server apart has not told it, or saves nothing).
static func row_text(told: Dictionary) -> String:
	if told.get("busy", false):
		return Lang.t("[backups_row_busy]")
	var list: Array = told.get("list", [])
	return Lang.t("[backups_row_none]") if list.is_empty() else Lang.f("[backups_row]", [WorldList.ago_unix(_local(list[0].at), _local(_now()))])


## How often copies are made, `every` hours as Config.backup_every has it.
static func how_often(every: Variant) -> String:
	var h := float(every)
	if h < 0.0:
		return "[backups_off]"
	if h == 0.0:
		return "[backups_at_start]"
	return "[backups_daily]" if h == 24.0 else Lang.f("[backups_hours]", [str(snappedf(h, 0.01)).trim_suffix(".0")])


func show_backups(told: Dictionary) -> void:
	var off := float(told.get("every", -1.0)) < 0.0
	_plan.text = "[backups_plan_off]" if off else Lang.f("[backups_plan]", [how_often(told.every), int(told.keep)])
	_make.disabled = told.get("busy", false)
	_make.text = "[backup_is_made]" if _make.disabled else "[make_a_backup]"
	var today := _local(_now())
	var rows: Array = told.get("list", []).map(func(b: Dictionary) -> Array: return [b.name, when(_local(b.at), today), _about(b)])
	if rows == _shown:
		return
	_shown = rows
	_asks.disarm()
	Kit.clear(_rows)
	if rows.is_empty():
		_rows.add_child(Kit.caption("[no_backups_yet]"))
	for r: Array in rows:
		_rows.add_child(_row(r[0], r[1], r[2]))


func _row(name: String, title: String, about: String) -> Control:
	var row := Kit.row(4)
	row.custom_minimum_size.y = ROW_H
	var words := Kit.column(3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for l: Label in [UiStyle.label(title), Kit.caption(about)]:
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.clip_text = true
		words.add_child(l)
	row.add_child(words)
	var back := Kit.button("[go_back_to_it]", Callable(), BUTTON)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_asks.guard(back, _run.bind("restore " + name)))
	return row


## The day of the world, the size and why it was made.
static func _about(b: Dictionary) -> String:
	var parts := [Lang.f("[day_n4]", [b.day]), LoadSheet.volume(b.size)]
	if WHY.has(b.why):
		parts.append(Lang.t(WHY[b.why]))
	return " · ".join(parts)


## Local time `at` in words, `now` the time it is: today and yesterday by name.
static func when(at: int, now: int) -> String:
	var t := Time.get_datetime_dict_from_unix_time(at)
	var days := now / 86400 - at / 86400
	var day := Measure.date(t.day, t.month, t.year)
	if days == 0 or days == 1:
		day = Lang.capital(Lang.t("[ago_today]" if days == 0 else "[ago_yesterday]"))
	return "%s, %s" % [day, Measure.clock(t.hour, t.minute)]


static func _paint(b: Button, on: bool) -> void:
	UiStyle.arm(b, on)
	b.text = "[go_back_for_sure]" if on else "[go_back_to_it]"


static func _now() -> int:
	return int(Time.get_unix_time_from_system())


static func _local(at: int) -> int:
	return at + int(Time.get_time_zone_from_system().bias) * 60
