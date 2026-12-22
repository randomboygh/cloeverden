extends VBoxContainer
## The tab «Бои» of the running server's window (HostScreen; plan/design/territory-pvp.md, decisions 243 and 244): what the
## server's journal of fights holds (FightLog). «Игроки»: a table of the players, those in the world first: how many they
## killed, how often they died of a player and the share of their blows that met one; a sign by the name when some number
## of theirs is out of the ordinary (_odd). «Кто кого убил»: the deaths, the newest first, by days: the one who killed, the
## weapon, the one killed, when, which time in a row it was, with what, on whose land and where. A tap on a player's row
## opens all their numbers in words and leaves only the deaths they had a part in; a second tap shows everyone's again.
## HostScreen gives it the journal at every look (show_log).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const WorldList := preload("res://src/client/ui/world_list.gd")

## The page's width.
const WIDTH := Kit.ROW
## Deaths and players shown at first; «Показать ещё» adds as many.
const DEATHS := 10
const PLAYERS := 8
## A player's number is out of the ordinary from: this share of blows that met (of at least ODD_BLOWS), so many steps
## refused or requests too fast an hour, this share of the server's time.
const ODD_AIM := 0.9
const ODD_BLOWS := 20
const ODD_AN_HOUR := 10.0
const ODD_WORK := 0.1
## The columns of the table: [its head, its width].
const COLUMNS := [["[fights_killed]", 44], ["[fights_died]", 52], ["[fights_aim]", 52]]
## How many numbers a player has (_word): those of the table, the steps refused, the requests too fast, the server's time.
const NUMBERS := 6
const ROW_H := 24
## What a death in a fight that was not of the blow itself says (FightLog's `cause`).
const CAUSES := {"fall": "[died_of_a_fall]", "fire": "[died_of_fire]", "water": "[died_of_water]", "cold": "[died_of_cold]",
	"hunger": "[died_of_hunger]", "thirst": "[died_of_thirst]"}

## The look of the draft: "table" or "lines".
static var look := "table"

var log
## The numbers of the players in the world.
var _here := {}
## The player whose numbers are open and whose deaths alone are shown, 0 none.
var _only := 0
var _most := DEATHS
var _most_players := PLAYERS
## What is shown now, so it is made anew only when it changed.
var _shown := []
var _players: VBoxContainer
var _deaths: VBoxContainer


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_players = Kit.column(0 if look == "table" else 4)
	_deaths = Kit.column(6)
	add_child(_players)
	add_child(_deaths)


## Shows journal `l` (FightLog); `here`: the numbers of the players in the world.
func show_log(l, here: Array) -> void:
	log = l
	_here.clear()
	for id: int in here:
		_here[id] = true
	_refresh()


func _refresh() -> void:
	var rows := _rows()
	var deaths: Array = log.deaths_of(_only, _most)
	# The day too: «сегодня» becomes «вчера» at midnight.
	var now := [rows, deaths, log.deaths.size(), _only, _most_players, floori((log.unix() + _bias()) / 86400.0)]
	if now == _shown:
		return
	_shown = now
	_fill_players(rows)
	_fill_deaths(deaths)


## The players: [number, name, in the world, killed, died, share of blows that met (-1 none), blows, steps, requests too
## fast, share of the server's time, hours], those in the world first, then who killed most.
func _rows() -> Array:
	var out := []
	for id: int in log.counts:
		var c: Dictionary = log.counts[id]
		out.append([id, c.name, _here.has(id), c.killed, c.died, snappedf(log.hit_share(id), 0.01), c.hit + c.missed, c.steps, c.pace,
			snappedf(log.work_share(id), 0.001), snappedf(c.time / 3600.0, 0.1)])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		if a[2] != b[2]:
			return a[2]
		return a[3] > b[3] if a[3] != b[3] else a[0] < b[0])
	return out


## Whether number `i` (_word) of row `r` (_rows) is out of the ordinary.
static func _odd(r: Array, i: int) -> bool:
	var hours: float = maxf(1.0, r[10])
	match i:
		2:
			return r[5] >= ODD_AIM and r[6] >= ODD_BLOWS
		3:
			return r[7] / hours >= ODD_AN_HOUR
		4:
			return r[8] / hours >= ODD_AN_HOUR
		5:
			return r[9] >= ODD_WORK
	return false


static func _any_odd(r: Array) -> bool:
	for i in NUMBERS:
		if _odd(r, i):
			return true
	return false


## The words of number `i` of row `r`.
static func _word(r: Array, i: int) -> String:
	match i:
		0:
			return str(r[3])
		1:
			return str(r[4])
		2:
			return "%d%%" % roundi(r[5] * 100.0) if r[5] >= 0.0 else "–"
		3:
			return str(r[7])
		4:
			return str(r[8])
	return "%d%%" % roundi(r[9] * 100.0)


func _fill_players(rows: Array) -> void:
	Kit.clear(_players)
	_players.add_child(Kit.section("person", "", "[players]"))
	if rows.is_empty():
		_players.add_child(Kit.note("[fights_no_players]", WIDTH))
		return
	if look == "table":
		_players.add_child(Kit.gap(4))
		_players.add_child(_head())
	for r: Array in rows.slice(0, _most_players):
		_players.add_child(_table_row(r) if look == "table" else _line_row(r))
		if _only == r[0]:
			_players.add_child(_details(r))
	if rows.size() > _most_players:
		_players.add_child(_more(func() -> void:
			_most_players += PLAYERS
			_refresh()))
	_players.add_child(Kit.gap(4))


func _head() -> HBoxContainer:
	var row := Kit.row(0)
	row.alignment = BoxContainer.ALIGNMENT_END
	for c: Array in COLUMNS:
		row.add_child(_cell(c[0], UiStyle.MUTED, c[1]))
	return row


static func _cell(text: String, color: Color, width: float) -> Label:
	var l := UiStyle.label(text, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = width
	return l


## A row of the table for player `r` (_rows): a button without a frame, the name, the sign of an odd number and the numbers
## under their heads.
func _table_row(r: Array) -> Button:
	var b := _flat(r[0], ROW_H)
	var row := Kit.row(0)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var ink := UiStyle.INK if r[2] else UiStyle.MUTED
	row.add_child(_name(r[1], ink, WIDTH - 24 - COLUMNS.reduce(func(sum: float, c: Array) -> float: return sum + c[1], 0.0)))
	if _any_odd(r):
		var sign := Kit.picture("warning")
		sign.custom_minimum_size.x = 24
		row.add_child(sign)
	for i in COLUMNS.size():
		row.add_child(_cell(_word(r, i), UiStyle.ACCENT if _odd(r, i) else ink, COLUMNS[i][1]))
	(row.get_child(-COLUMNS.size()) as Control).size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	return b


## A row of player `r` in words, two lines: the name and what they did in fights, what the server refused them.
func _line_row(r: Array) -> Button:
	var b := _flat(r[0], 40)
	var box := Kit.column(4)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var ink := UiStyle.INK if r[2] else UiStyle.MUTED
	var first := Kit.row(6)
	first.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name := _name(r[1], ink)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	first.add_child(name)
	for i in 3:
		if i > 0:
			first.add_child(_cell("·", UiStyle.MUTED, 0))
		first.add_child(_cell(Lang.t(COLUMNS[i][0]) + " " + _word(r, i), UiStyle.ACCENT if _odd(r, i) else ink, 0))
	box.add_child(first)
	var second := Kit.row(6)
	second.mouse_filter = Control.MOUSE_FILTER_IGNORE
	second.alignment = BoxContainer.ALIGNMENT_END
	for i in 3:
		if i > 0:
			second.add_child(_cell("·", UiStyle.MUTED, 0))
		second.add_child(_cell(Lang.t(["[fights_steps]", "[fights_pace]", "[fights_work]"][i]) + " " + _word(r, i + 3),
			UiStyle.ACCENT if _odd(r, i + 3) else UiStyle.MUTED, 0))
	box.add_child(second)
	return b


## All the numbers of player `r` in words, under their row.
func _details(r: Array) -> Control:
	var box := Kit.column(3)
	for l: Array in [
		[Lang.f("[fights_all_aim]", [roundi(r[5] * r[6]), r[6], _word(r, 2)]) if r[6] > 0 else Lang.t("[fights_no_blows]"), 2],
		[Lang.f("[fights_all_steps]", [r[7]]), 3],
		[Lang.f("[fights_all_pace]", [r[8]]), 4],
		[Lang.f("[fights_all_work]", [_word(r, 5), str(r[10])]), 5],
	]:
		box.add_child(Kit.note(l[0], WIDTH - 16, UiStyle.ACCENT if _odd(r, l[1]) else UiStyle.MUTED))
	box.add_child(Kit.note("[fights_note]", WIDTH - 16))
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_bottom", 6)
	pad.add_child(box)
	return pad


## A button without a frame, `tall` high, that picks player `id`; the one picked is shaded.
func _flat(id: int, tall: float) -> Button:
	var b := Kit.button("", _pick.bind(id), WIDTH, tall)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(UiStyle.ACCENT, 0.16) if _only == id else Color(UiStyle.INK, 0.08 if state != "normal" else 0.0)
		box.expand_margin_left = 4
		box.expand_margin_right = 4
		box.border_width_bottom = 1
		box.border_color = Color(UiStyle.MUTED, 0.25)
		b.add_theme_stylebox_override(state, box)
	return b


## Opens player `id`'s numbers and leaves only their deaths, or shows everyone's again.
func _pick(id: int) -> void:
	_only = 0 if _only == id else id
	_most = DEATHS
	_refresh()


func _fill_deaths(deaths: Array) -> void:
	Kit.clear(_deaths)
	_deaths.add_child(Kit.section("duel", "", "[who_killed_whom]" if _only == 0
		else Lang.line("[who_killed_whom_of]", [log.counts[_only].name if log.counts.has(_only) else ""])))
	if deaths.is_empty():
		_deaths.add_child(Kit.note("[nobody_killed_anybody]", WIDTH))
		return
	var bias := _bias()
	var now: int = log.unix() + bias
	var day := -1
	for d: Dictionary in deaths:
		var at: int = d.at + bias
		if floori(at / 86400.0) != day:
			day = floori(at / 86400.0)
			var ago := floori(now / 86400.0) - day
			var words := Lang.t("[ago_today]") if ago <= 0 else WorldList.ago_unix(at, now)
			if _deaths.get_child_count() > 1:
				_deaths.add_child(Kit.gap(2))
			_deaths.add_child(Kit.caption(words.left(1).to_upper() + words.substr(1)))
		_deaths.add_child(_death(d, at))
	if log.deaths_of(_only, _most + 1).size() > deaths.size():
		_deaths.add_child(_more(func() -> void:
			_most += DEATHS
			_refresh()))


## The seconds this device's clock is ahead of the world's.
static func _bias() -> int:
	return int(Time.get_time_zone_from_system().bias) * 60


## Death `d` (FightLog.deaths) at `at` (seconds of this device's clock): who, the weapon, whom and the time; which time in a
## row it was; with what, on whose land and where.
func _death(d: Dictionary, at: int) -> Control:
	var box := Kit.column(2)
	var row := Kit.row(5)
	var clock := "%02d:%02d" % [at / 3600 % 24, at / 60 % 60]
	# Two long names share what the weapon and the time leave them; one long takes what a short one leaves.
	var room := WIDTH - 16.0 - 3 * 5.0 - UiStyle.text_width(clock)
	row.add_child(_name(d.who, UiStyle.INK, maxf(room * 0.5, room - UiStyle.text_width(d.whom))))
	var pic := Kit.picture(ItemIcons.of_item(d.item) if d.item != "" and Items.has(d.item) else UiStyle.icon("act_take"))
	pic.custom_minimum_size = Vector2(16, 16)
	row.add_child(pic)
	row.add_child(_name(d.whom, UiStyle.INK, maxf(room * 0.5, room - UiStyle.text_width(d.who))))
	var when := UiStyle.label(clock, UiStyle.MUTED)
	when.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	row.add_child(when)
	box.add_child(row)
	if d.n > 1:
		box.add_child(Kit.note(Lang.f("[in_a_row_in_min]", [d.n, maxi(1, int((d.at - d.from) / 60.0))]), WIDTH, UiStyle.ACCENT))
	var parts := [Lang.t(Items.title(d.item)) if d.item != "" else Lang.t("[bare_hands]")]
	if d.cause != "":
		parts.append(Lang.t(CAUSES.get(d.cause, "[died_in_a_fight]")))
	if d.land != "":
		parts.append(Lang.f("[land_of]", [d.land]))
	# Never cut in two by the line's end (no-break spaces).
	parts.append("X\u00a0%d,\u00a0Y\u00a0%d" % [d.x, d.z])
	box.add_child(Kit.note(" · ".join(parts), WIDTH))
	return box


## A player's name as they wrote it, cut when longer than `room`.
static func _name(text: String, color: Color, room := float(WIDTH)) -> Label:
	var l := UiStyle.label(text, color)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = floorf(minf(ceilf(UiStyle.text_width(text)), room))
	return l


func _more(act: Callable) -> Button:
	return Kit.button("[show_more]", act, WIDTH)
