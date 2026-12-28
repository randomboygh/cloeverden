extends "res://src/client/ui/kit/window.gd"
## «Присоединиться» (plan/architecture/server.md, «Меню и экраны»): a window of the UI kit
## made as «Создать сервер» is (docs/systems/ui/kit.md): its title, two tabs joined as one
## (TabRow.tabs) and under them the tab's page in a scroll of its own, the window as tall
## as its longest page on either tab (Kit.window_tall at most: then the pages scroll, the
## bar's room beside them only then). «Персонаж» (CharacterPage): the character drawn big
## and the name the player goes by there; the screen opens on it while no name is kept (one is made up then).
## «Сервер», its groups parted by section strips with an icon (Kit.section): the address
## of a server (`wss://…` through a tunnel, `ws://адрес:порт` in the home network; read by
## ServerList.normalize), the password when the server asks one, the servers of the home
## network found by themselves (LanFinder, not in the browser: name, players, how players fight
## there, a lock when a password is asked, faded when the build differs; a tap puts the address
## in the field) and the servers joined
## lately (a tap puts the address in the field, the trash forgets it in two taps). Under the address
## the server itself tells what it is (ServerAbout), and in their rows the recent ones do
## (ServerRow): the servers are asked before anyone joins them (ServerAsker, docs/systems/network/
## server-facts.md). On a phone on its side and on a computer the address, what the server tells and the password
## stand left, the lists right (Kit.double_fits). The row of the server in the address field stands on «Персонаж» too:
## one new to the game who came by a friend's link sees there how players fight, before they join. Enter in
## the name goes on to «Сервер» (to the password once an address is in).
## «Подключиться» says `chosen` with the address, the name and the password; the cross (or
## Escape) says `cancelled`. Why the last joining failed shows over the buttons. When the
## keyboard leaves the screen too short, the panel goes to its top so the fields stay in
## sight. It covers the whole screen over a shade of the world behind. `game` is the Main
## node.

const Journal := preload("res://src/shared/log/journal.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const CharacterPage := preload("res://src/client/ui/character/character_page.gd")
const LanFinder := preload("res://src/client/net/lan_finder.gd")
const ServerAsker := preload("res://src/client/net/server_asker.gd")
const ServerRow := preload("res://src/client/ui/server/server_row.gd")
const ServerAbout := preload("res://src/client/ui/server/server_about.gd")
const CodeWindow := preload("res://src/client/ui/character/code_window.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")

## How wide the pages' rows are, as in «Создать сервер».
const WIDTH := Kit.ROW
const ROW_H := 30
## A recent server's square trash button.
const FORGET := 40
## The fewest screen pixels a pixel of the figure takes before the page scrolls: the arrows still stand beside it.
const FIGURE_LEAST := 4

signal chosen(url: String, name: String, password: String)
signal cancelled

var game
var _url: LineEdit
var _name: LineEdit
var _password: LineEdit
var _error: Label
## The recent servers: their strip and their rows.
var _recent: Control
var _recent_rows: VBoxContainer
## The servers of the home network: who looks for them (null in the browser), their rows.
var _lan: LanFinder
var _lan_rows: VBoxContainer
## Asks the servers what they are; the rows of the recent ones by address (ServerRow) with how they last told they
## fight (ServerList.facts), and what the server in the address field tells.
var _asker := ServerAsker.new()
var _asked_rows := {}
var _known := {}
var _about: ServerAbout
## The names of the recent servers by address. On «Персонаж» the row of the server in the address field, the box it
## stands in, how wide it is and the [address, name, width] it was made for (_tell_going).
var _titles := {}
var _going_row: ServerRow
var _going: VBoxContainer
var _going_wide := float(WIDTH)
var _going_as: Array = []
## The trash buttons: two taps each.
var _bins := TwoTap.new()
## The two halves of «Сервер», side by side where the window is double, and the button under the pages.
var _halves: BoxContainer
var _go: Button
## «Код персонажа» under the name (CodeWindow), for one who has a character on servers already.
var _code: Button
## The tabs, «Персонаж» and «Сервер», their pages, the tab shown.
var _tabs: HBoxContainer
var _pages: Array[VBoxContainer] = []
var _character: CharacterPage
var _tab := 1
## The pages' scroll and the room between it and them (the bar's room, UiStyle.bar_room).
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
	_tabs = TabRow.tabs([["[character]", "", show_tab.bind(0)], ["[server_name]", "", show_tab.bind(1)]], ROW_H)
	_tabs.custom_minimum_size.x = WIDTH
	for b: Button in _tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_tabs)
	# The pages keep the settings' insets (the kit's rule) and scroll when they are taller
	# than the screen (layout), the bar's room beside them only then.
	var pages := Kit.column(6)
	_room = MarginContainer.new()
	_room.add_child(pages)
	_scroll = Kit.scroll(_room, false)
	UiStyle.inset_room(_room)
	box.add_child(_scroll)
	for i in 2:
		_pages.append(Kit.column(6))
		pages.add_child(_pages[i])
	_going = Kit.column(0)
	_pages[0].add_child(_going)
	_character = CharacterPage.new(WIDTH, false)
	_character.vertical = true
	# Beside the rows it stands at their top: in the middle of them a low screen would cut it.
	_character.stage.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_pages[0].add_child(_character)
	_name = _character.name_field
	_name.text_submitted.connect(func(_t: String) -> void: _next_after(_name))
	_code = Kit.button("", _open_code)
	_code.icon = UiStyle.icon("key")
	_character.rows.add_child(_code)
	_character.rows.move_child(_code, _character.name_row.get_index() + 1)
	_name_code()
	_halves = BoxContainer.new()
	_halves.vertical = true
	_pages[1].add_child(_halves)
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
	_recent_rows = Kit.column(4)
	server.add_child(_recent_rows)
	_fill_recent(recent)
	_asker.ask(ServerList.normalize(_url.text), _now())
	_tell_about()
	_error = Kit.note("", 0.0, UiStyle.DANGER)
	box.add_child(_error)
	_say(_start_error)
	# The button under the pages stands flush with the frame's room, as in every window.
	_go = Kit.accent_button("[connect]", submit, 0.0, ROW_H + 4)
	box.add_child(_go)
	show_tab(0 if _name.text.strip_edges() == "" or _character.name_is_new else 1)
	show_fitted()
	_announce.call_deferred()


## As tall as its longest tab, whichever is shown, so the window never changes its height
## on a tab, or as the screen lets it (a phone on its side): then both pages scroll, the
## bar's room beside them (none, and no bar, unless the rows need it), and «Подключиться»
## stays on the screen.
func layout(screen: Vector2) -> void:
	if _character != null:
		# The figure as big as the inventory draws it on this screen.
		_character.set_wide(screen.x > screen.y)
	if _scroll == null:
		return
	var double := Kit.double_fits(screen, MARGIN)
	_character.vertical = not double
	_character.alignment = BoxContainer.ALIGNMENT_CENTER
	_halves.vertical = not double
	_halves.add_theme_constant_override("separation", Kit.COLUMN_GAP if double else 6)
	_going_wide = 2 * WIDTH + Kit.COLUMN_GAP if double else WIDTH
	_tabs.custom_minimum_size.x = _going_wide
	_tell_going()
	UiStyle.bar_room(_room, false)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_character.board.see_rows()
	var rows := _tallest_page()
	_scroll.custom_minimum_size.y = rows
	panel.reset_size()
	# Short of room, the figure gives of its own first.
	while _character != null and panel.size.y + 2 * MARGIN > screen.y and _character.stage.shrink(FIGURE_LEAST):
		rows = _tallest_page()
		_scroll.custom_minimum_size.y = rows
		panel.reset_size()
	var s := panel.size
	if s.y + 2 * MARGIN > screen.y:
		_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		_scroll.custom_minimum_size.y = maxf(rows - (s.y + 2 * MARGIN - screen.y), 60.0)
		UiStyle.bar_room(_room, true, _scroll)
		# One scroll, the page's.
		_character.board.see_all()


## The height of the tallest tab's rows.
func _tallest_page() -> float:
	var tallest := 0.0
	for page in _pages:
		tallest = maxf(tallest, page.get_combined_minimum_size().y)
	return tallest


func back() -> void:
	cancelled.emit()


## Laid out a frame after it is added: the browser test taps the fields and the
## buttons from this line. A connection, not an await: a screen freed within that frame
## drops it quietly instead of resuming a function of a freed instance.
func _announce() -> void:
	if is_inside_tree():
		get_tree().process_frame.connect(_print_rects, CONNECT_ONE_SHOT)


func _print_rects() -> void:
	Journal.info("ui", "join screen shown: url %s, name %s, go %s, close %s" % [_url.get_global_rect(), _name.get_global_rect(),
		_go.get_global_rect(), cross.get_global_rect()])


## A field under a section strip naming it (icon `icon`); Enter in it goes to the next
## one, in the last one joins.
func _field(page: Control, icon: String, caption: String, hint: String) -> LineEdit:
	page.add_child(_strip(icon, caption))
	var f := Kit.field(hint, WIDTH, 0, ROW_H)
	f.text_submitted.connect(func(_t: String) -> void: _next_after(f))
	page.add_child(f)
	return f


## A section strip of «Сервер» (Kit.section), as wide as the rows.
func _strip(icon: String, title: String) -> HBoxContainer:
	var strip := Kit.section(icon, title, title)
	strip.custom_minimum_size.x = WIDTH
	return strip


## Shows tab `i`: 0 «Персонаж», 1 «Сервер»; its tab lit.
func show_tab(i: int) -> void:
	_tab = i
	for j in _pages.size():
		_pages[j].visible = j == i
		TabRow.light(_tabs.get_child(j), j == i)
	_scroll.scroll_vertical = 0
	if is_inside_tree():
		fit.call_deferred()


func _next_after(f: LineEdit) -> void:
	if f == _name:
		show_tab(1)
		(_password if _url.text.strip_edges() != "" else _url).grab_focus()
		return
	var order: Array[LineEdit] = [_url, _password]
	var i := order.find(f)
	if i < order.size() - 1:
		order[i + 1].grab_focus()
	else:
		f.release_focus()
		submit()


func _name_code() -> void:
	_code.text = "[character_code]" if PlayerCode.known() != "" else "[enter_a_code]"


## «Код персонажа» in the place of this window, which waits hidden behind it.
func _open_code() -> void:
	var w: Control = CodeWindow.new(game)
	get_parent().add_child(w)
	visible = false
	w.closed.connect(func() -> void:
		w.queue_free()
		visible = true
		_name_code())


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
	for r: Dictionary in recent:
		var row := Kit.row(4)
		var url: String = r.url
		var its := ServerRow.new(r.title if r.title != "" else Lang.t("[server_name]"), _short(url), WIDTH - FORGET - 4, _pick.bind(url))
		row.add_child(its.button)
		row.add_child(_bins.guard(Kit.icon_button("trash", "[remove_the_server_from_the]", Callable(), FORGET),
			_forget.bind(url)))
		_recent_rows.add_child(row)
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


## What the server of `url` told of itself: in answer to the question, or in the home network; {} nothing.
func _facts(url: String) -> Dictionary:
	if _asker.state(url) == ServerAsker.TOLD:
		return _asker.facts(url)
	return _lan.found.get(url, {}) if _lan != null else {}


## The row of the server in the address field, on «Персонаж»: its name, its players and how they fight, as in the
## lists of «Сервер», where a tap goes; with no address it says so.
func _tell_going() -> void:
	var url := ServerList.normalize(_url.text)
	var facts := _facts(url)
	var title: String = facts.get("title", _titles.get(url, ""))
	if title == "":
		title = Lang.t("[server_name]" if url != "" else "[no_server_picked]")
	var made := [url, title, _going_wide]
	if made != _going_as:
		_going_as = made
		Kit.clear(_going)
		_going_row = ServerRow.new(title, _short(url) if url != "" else Lang.t("[pick_it_on_the_tab_server]"), _going_wide, show_tab.bind(1))
		_going.add_child(_going_row.button)
	_going_row.tell(facts if not facts.is_empty() else _known.get(url, {}), facts.is_empty() and _asker.state(url) == ServerAsker.SILENT)


## Shows what the server in the address field tells of itself, or how the asking goes.
func _tell_about() -> void:
	_tell_going()
	var url := ServerList.normalize(_url.text)
	var facts := _facts(url)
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
	var found := _lan.servers()
	if found.is_empty():
		_lan_rows.add_child(Kit.note("[looking_for_servers_on_this]", WIDTH))
		return
	for c: Dictionary in found:
		var url: String = c.url
		var its := ServerRow.new(c.title if c.title != "" else Lang.t("[server_name]"),
			_short(url) if c.same else "%s · %s" % [Lang.t("[another_version]"), _short(url)], WIDTH, _pick.bind(url, c.password))
		its.tell(c)
		if not c.same:
			its.button.modulate.a = 0.55
		_lan_rows.add_child(its.button)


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


## Joins the server in the field, or says what is wrong with the address or the name.
func submit() -> void:
	var url := ServerList.normalize(_url.text)
	var why := ServerList.problem(url, _secure_page())
	var name := _name.text.strip_edges()
	if why == "" and name == "":
		why = "[enter_a_name]"
		show_tab(0)
	if why != "":
		_say(why)
		return
	_url.text = url
	ServerList.set_player_name(name)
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


## On «Персонаж» up and down pick a looks row, left and right change it (CharacterPage.key).
func _unhandled_input(event: InputEvent) -> void:
	if _tab == 0 and _character.key(event):
		get_viewport().set_input_as_handled()
		return
	super(event)
