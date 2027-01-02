extends "res://src/client/ui/kit/window.gd"
## «Присоединиться» (plan/architecture/server.md, «Меню и экраны»): a window of the UI kit
## made as «Создать сервер» is (docs/systems/ui/kit.md). Who goes in, a strip with «Сменить» (CharactersWindow): under the name
## what the character had on the server of the address when it left last (ServerList.life), or that it is there for the first
## time. Under it in a scroll of its own (only where the window would be taller than Kit.window_tall) groups parted by section
## strips with an icon (Kit.section): the address of a server (`wss://…` through a tunnel, `ws://адрес:порт` in the home network;
## read by ServerList.normalize), the password when the server asks one, the servers of the home
## network found by themselves (LanFinder, not in the browser: name, players, how players fight
## there, a lock when a password is asked, faded when the build differs; a tap puts the address
## in the field) and the servers joined
## lately (a tap puts the address in the field, the trash forgets it in two taps). Under the address
## the server itself tells what it is (ServerAbout), and in their rows the recent ones do
## (ServerRow): the servers are asked before anyone joins them (ServerAsker, docs/systems/network/
## server-facts.md). On a phone on its side and on a computer the address, what the server tells and the password
## stand left, the lists right (Kit.double_fits).
## «Подключиться» says `chosen` with the address, the name and the password; the cross (or
## Escape) says `cancelled`. Why the last joining failed shows over the button. It covers the whole screen over a shade of the
## world behind. `game` is the Main node.

const Journal := preload("res://src/shared/log/journal.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const LanFinder := preload("res://src/client/net/lan_finder.gd")
const ServerAsker := preload("res://src/client/net/server_asker.gd")
const PickList := preload("res://src/client/ui/kit/pick_list.gd")
const PickRow := preload("res://src/client/ui/kit/pick_row.gd")
const ServerRow := preload("res://src/client/ui/server/server_row.gd")
const ServerAbout := preload("res://src/client/ui/server/server_about.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const OwnCharacters := preload("res://src/client/ui/character/own_characters.gd")
const CharacterRow := preload("res://src/client/ui/character/character_row.gd")
const CHARACTERS := "res://src/client/ui/character/characters_window.gd"

## How wide the rows are, as in «Создать сервер».
const WIDTH := Kit.ROW
const ROW_H := 30
## How wide a server's row is, in the frame of its list.
const INNER := WIDTH - 2 * PickList.PAD

signal chosen(url: String, name: String, password: String)
signal cancelled

var game
var _url: LineEdit
var _password: LineEdit
var _error: Label
## The recent servers: their strip and their rows.
var _recent: Control
var _recent_list: PickList
var _recent_rows: VBoxContainer
## The servers of the home network: who looks for them (null in the browser), their rows.
var _lan: LanFinder
var _lan_rows: VBoxContainer
## The rows of those by address (ServerRow).
var _lan_row := {}
## Asks the servers what they are; the rows of the recent ones by address (ServerRow) with how they last told they
## fight (ServerList.facts), and what the server in the address field tells.
var _asker := ServerAsker.new()
var _asked_rows := {}
var _known := {}
var _about: ServerAbout
## The names of the recent servers by address.
var _titles := {}
## The address the rows are lit for.
var _picked := ""
## Who goes in (the first of OwnCharacters.all), and the strip that says so.
var _who := {}
var _who_strip: PanelContainer = null
## The trash buttons: two taps each.
var _bins := TwoTap.new()
## The two halves, side by side where the window is double, and the button under them.
var _halves: BoxContainer
var _go: Button
## The rows' scroll and the room between it and them (the bar's room, UiStyle.bar_room).
var _scroll: ScrollContainer
var _room: MarginContainer
## The address and the words of the failure the screen opens with.
var _start_url := ""
var _start_error := ""


func _init(g, url := "", error := "") -> void:
	game = g
	_start_url = url
	_start_error = error


func _ready() -> void:
	build("[join]", 6)
	_fill_strip()
	# The rows keep the settings' insets (the kit's rule) and scroll when they are taller
	# than the screen (layout), the bar's room beside them only then.
	_halves = BoxContainer.new()
	_halves.vertical = true
	_room = MarginContainer.new()
	_room.add_child(_halves)
	_scroll = Kit.scroll(_room, false)
	UiStyle.inset_room(_room)
	box.add_child(_scroll)
	var server := Kit.column(6)
	server.custom_minimum_size.x = WIDTH
	_halves.add_child(server)
	_asker.secure = _secure_page()
	var recent := ServerList.recent()
	_url = _field(server, "server", "[server_address]", "[wss_or_ws_address_port]")
	_url.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	_url.text = _start_url if _start_url != "" else (recent[0].url if not recent.is_empty() else "")
	_url.text_changed.connect(func(_t: String) -> void:
		_asker.typed(ServerList.normalize(_url.text), _now())
		_tell_about())
	_about = ServerAbout.new(WIDTH)
	server.add_child(_about)
	_password = _field(server, "lock", "[password]", "[if_the_server_asks]")
	_password.secret = true
	_password.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	server = Kit.column(6)
	server.custom_minimum_size.x = WIDTH
	_halves.add_child(server)
	if LanFinder.works():
		server.add_child(_strip("server", "[on_this_network]"))
		_lan_rows = Kit.column(4)
		server.add_child(_lan_rows)
		_lan = LanFinder.new()
		_lan.open()
		_fill_lan()
	_recent = _strip("clock", "[recent]")
	server.add_child(_recent)
	_recent_list = PickList.new()
	_recent_rows = _recent_list.rows
	_bins.paint = PickRow.arm
	server.add_child(_recent_list)
	_fill_recent(recent)
	_asker.ask(ServerList.normalize(_url.text), _now())
	_tell_about()
	_error = Kit.note("", 0.0, UiStyle.DANGER)
	box.add_child(_error)
	_say(_start_error)
	# The button under the rows stands flush with the frame's room, as in every window.
	_go = Kit.accent_button("[connect]", submit, 0.0, ROW_H + 4)
	box.add_child(_go)
	show_fitted()
	_announce.call_deferred()


## As tall as its rows, or as the screen lets it (a phone on its side): then they scroll, the
## bar's room beside them (none, and no bar, unless the rows need it), and «Подключиться»
## stays on the screen.
func layout(screen: Vector2) -> void:
	if _scroll == null:
		return
	var double := Kit.double_fits(screen, MARGIN)
	_halves.vertical = not double
	_halves.add_theme_constant_override("separation", Kit.COLUMN_GAP if double else 6)
	UiStyle.bar_room(_room, false)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rows := _halves.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = rows
	panel.reset_size()
	var s := panel.size
	if s.y + 2 * MARGIN > screen.y:
		_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		_scroll.custom_minimum_size.y = maxf(rows - (s.y + 2 * MARGIN - screen.y), 60.0)
		UiStyle.bar_room(_room, true, _scroll)


func back() -> void:
	cancelled.emit()


## Laid out a frame after it is added: the browser test taps the fields and the
## buttons from this line. A connection, not an await: a screen freed within that frame
## drops it quietly instead of resuming a function of a freed instance.
func _announce() -> void:
	if is_inside_tree():
		get_tree().process_frame.connect(_print_rects, CONNECT_ONE_SHOT)


func _print_rects() -> void:
	Journal.info("ui", "join screen shown: url %s, go %s, close %s" % [_url.get_global_rect(), _go.get_global_rect(), cross.get_global_rect()])


## A field under a section strip naming it (icon `icon`); Enter in it goes to the next
## one, in the last one joins.
func _field(page: Control, icon: String, caption: String, hint: String) -> LineEdit:
	page.add_child(_strip(icon, caption))
	var f := Kit.field(hint, WIDTH, 0, ROW_H)
	f.text_submitted.connect(func(_t: String) -> void: _next_after(f))
	page.add_child(f)
	return f


## A section strip (Kit.section), as wide as the rows.
func _strip(icon: String, title: String) -> HBoxContainer:
	var strip := Kit.section(icon, title, title)
	strip.custom_minimum_size.x = WIDTH
	return strip


func _next_after(f: LineEdit) -> void:
	var order: Array[LineEdit] = [_url, _password]
	var i := order.find(f)
	if i < order.size() - 1:
		order[i + 1].grab_focus()
	else:
		f.release_focus()
		submit()


## Who goes in: the character who plays, and «Сменить».
func _fill_strip() -> void:
	_who = OwnCharacters.all(game.link.own_keys())[0]
	var at := _who_strip.get_index() if _who_strip != null else box.get_child_count()
	if _who_strip != null:
		_who_strip.free()
	_who_strip = CharacterRow.strip(OwnCharacters.bare(_who), OwnCharacters.name_of(_who), "", "[change_who_plays]", change)
	box.add_child(_who_strip)
	box.move_child(_who_strip, at)


## «Сменить» (CharactersWindow).
func change() -> void:
	var w: Control = load(CHARACTERS).new(game)
	w.closed.connect(func(again: bool) -> void:
		if again:
			# The world behind the menu is another character's: with this window open again once it is read anew.
			game.menu.back_to = "join"
			game.menu.back_world = _url.text
			game.restart(false)
			return
		_uncover(w)
		_fill_strip()
		_tell_about())
	_cover(w)


## What the character had on the server in the address field as it left last, or that it has not been there. Nothing where that
## is not known: a server it left in a game of before, or of a code that came from another device.
func _tell_going(url: String, facts: Dictionary) -> void:
	var title: String = facts.get("title", _titles.get(url, ""))
	var life := ServerList.life(url, title, _who.keys)
	var about := Lang.t("[your_character]")
	if not life.is_empty():
		about = Lang.f("[s_there]", [life.title, Lang.f("[day_d_skills_d]", [life.day, life.skills])])
	elif title != "" and (not PlayerCode.entered() or PlayerCode.made()) and ServerList.new_to(url, _who.keys):
		about = Lang.f("[s_there]", [title, Lang.t("[first_time_here]")])
	CharacterRow.tell(_who_strip, about)


## Puts the address `url` of a row in the field: its server tells what it is under it.
func _pick(url: String, asks := false) -> void:
	_url.text = url
	_say("")
	_asker.ask(url, _now())
	_tell_about()
	if asks:
		_password.grab_focus()


## A row for each server joined lately (ServerList.RECENT at most): its name, its address and, once it answered,
## its players and fights (till then the fights as it told them last); a tap puts the address in the field.
func _fill_recent(recent: Array[Dictionary]) -> void:
	Kit.clear(_recent_rows)
	_bins.disarm()
	_asked_rows.clear()
	_titles.clear()
	_recent.visible = not recent.is_empty()
	_recent_list.visible = _recent.visible
	for r: Dictionary in recent:
		var url: String = r.url
		var its := ServerRow.new(r.title if r.title != "" else Lang.t("[server_name]"), _short(url), INNER - PickRow.SIDE, _pick.bind(url))
		_bins.guard(its.row.add_bin("[remove_the_server_from_the]"), _forget.bind(url))
		_recent_rows.add_child(its.row)
		_asked_rows[url] = its
		_titles[url] = r.title
		_known[url] = ServerList.facts(url)
		_asker.ask(url, _now())
	_tell_rows()


## What the recent servers told goes into their rows, how they fight is kept for the next time.
func _tell_rows() -> void:
	for url: String in _asked_rows:
		var facts := _facts(url)
		if facts.get("pvp", "") != "" and {"pvp": facts.pvp, "newcomer": facts.newcomer} != _known[url]:
			_known[url] = {"pvp": facts.pvp, "newcomer": facts.newcomer}
			ServerList.set_facts(url, facts.pvp, facts.newcomer)
		_asked_rows[url].tell(facts if not facts.is_empty() else _known[url],
			facts.is_empty() and _asker.state(url) == ServerAsker.SILENT)


## The rows of the server in the address field are lit: it is the one picked.
func _light() -> void:
	var url := ServerList.normalize(_url.text)
	if _picked != url:
		_picked = url
		_bins.disarm()
	for rows: Dictionary in [_asked_rows, _lan_row]:
		for of: String in rows:
			rows[of].light(of == url)


## What the server of `url` told of itself: in answer to the question, or in the home network; {} nothing.
func _facts(url: String) -> Dictionary:
	if _asker.state(url) == ServerAsker.TOLD:
		return _asker.facts(url)
	return _lan.found.get(url, {}) if _lan != null else {}


## Shows what the server in the address field tells of itself, or how the asking goes.
func _tell_about() -> void:
	var url := ServerList.normalize(_url.text)
	_light()
	var facts := _facts(url)
	_tell_going(url, facts)
	if not facts.is_empty():
		_about.tell(facts)
		return
	match _asker.state(url):
		ServerAsker.ASKING:
			_about.say("[asking_the_server]")
		ServerAsker.OLD:
			_about.say("[an_old_server_tells_nothing]")
		ServerAsker.SILENT:
			_about.say("[the_server_does_not_respond]")
		_:
			# Not asked: none yet, one half typed, or one this page may not join.
			var why := ServerList.problem(url, _asker.secure) if url != "" else ""
			_about.say(why if why != "" else "[pick_a_server]")


## A row for each server of the home network (LanFinder): its name, players, address and fights,
## a lock when it asks a password, faded when its build is another; a tap puts
## the address in the field (and goes to the password when one is asked). While none is
## heard, a line says they are looked for.
func _fill_lan() -> void:
	Kit.clear(_lan_rows)
	_lan_row.clear()
	var found := _lan.servers()
	if found.is_empty():
		_lan_rows.add_child(Kit.note("[looking_for_servers_on_this]", WIDTH))
		return
	var list := PickList.new()
	_lan_rows.add_child(list)
	for c: Dictionary in found:
		var url: String = c.url
		var its := ServerRow.new(c.title if c.title != "" else Lang.t("[server_name]"),
			_short(url) if c.same else "%s · %s" % [Lang.t("[another_version]"), _short(url)], INNER, _pick.bind(url, c.password))
		its.tell(c)
		if not c.same:
			its.row.modulate.a = 0.55
		list.rows.add_child(its.row)
		_lan_row[url] = its
	_light()


func _process(_delta: float) -> void:
	var told := _asker.poll(_now())
	if _lan != null and _lan.poll(_now()):
		_fill_lan()
		told = true
		fit.call_deferred()
	if told:
		_tell_rows()
		_tell_about()


func _exit_tree() -> void:
	_asker.close()
	if _lan != null:
		_lan.close()


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Forgets the server (ServerList.forget) on the trash's second tap, lists the rest and
## fits the panel to them.
func _forget(url: String) -> void:
	ServerList.forget(url)
	Journal.info("net", "server forgotten: %s" % url, true)
	_fill_recent(ServerList.recent())
	# The panel shrinks to the rows left.
	fit.call_deferred()


## The address without its scheme, as it fits a row.
static func _short(url: String) -> String:
	return url.get_slice("://", 1) if "://" in url else url


## Joins the server in the field, or says what is wrong with the address.
func submit() -> void:
	var url := ServerList.normalize(_url.text)
	var why := ServerList.problem(url, _secure_page())
	if why != "":
		_say(why)
		return
	_url.text = url
	var name := ServerList.player_name()
	Journal.info("net", "joining %s as %s" % [url, name], true)
	chosen.emit(url, name, _password.text)


## The page was served over https: the browser joins only wss:// servers.
static func _secure_page() -> bool:
	if not OS.has_feature("web"):
		return false
	var v: Variant = JavaScriptBridge.eval("location.protocol", true)
	return v is String and v == "https:"


func _say(text: String) -> void:
	_error.text = text
	_error.visible = text != ""
	if is_inside_tree() and panel != null:
		fit.call_deferred()
