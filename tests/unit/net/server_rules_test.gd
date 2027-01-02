extends "res://tests/unit/test_case.gd"
## What a server says of itself on the screen, built headless: how its fights and what a death takes read (ServerWords),
## its row and the block under the address in «Присоединиться» (ServerRow, ServerAbout), its card (ServerCard), when that
## comes again and on which servers it was seen (ServerList), the host's field of the message of the day (MotdField) and
## the box of several lines it is made of (Kit.text_box).

const Words := preload("res://src/client/ui/server/server_words.gd")
const ServerRow := preload("res://src/client/ui/server/server_row.gd")
const ServerAbout := preload("res://src/client/ui/server/server_about.gd")
const ServerCard := preload("res://src/client/ui/server/server_card.gd")
const MotdField := preload("res://src/client/ui/server/motd_field.gd")
const ChatBox := preload("res://src/client/ui/people/chat_box.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Motd := preload("res://src/shared/net/motd.gd")
const ServerFacts := preload("res://src/shared/net/server_facts.gd")
const Team := preload("res://src/client/game/team.gd")
const HostScreen := preload("res://src/client/ui/server/host_screen.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const ServerLink := preload("res://src/client/net/server_link.gd")


## A game as ServerLink.take_rules sees it: its rules, and the settings that follow them.
class _Game extends Node:
	var rules := Rules.new()
	var settings := _Settings.new()


class _Settings extends RefCounted:
	var taken := 0

	func take_shared() -> void:
		taken += 1


func run() -> void:
	_test_words()
	_test_words_fit()
	_test_row()
	_test_about()
	_test_card()
	_test_card_news()
	_test_card_seen()
	_test_motd_field()
	_test_text_box()
	_test_command_length()
	_test_fights_changed()
	_test_loss_changed()


## The texts of the labels under `node`, as the player reads them.
static func _said(node: Node) -> Array:
	var out := []
	for c in node.get_children():
		if c is Label:
			out.append(Lang.t(c.text) if c.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED else c.text)
		out.append_array(_said(c))
	return out


func _test_words() -> void:
	_check([Words.span(30), Words.span(120), Words.span(90)] == [Lang.f("[min]", [30]), Lang.f("[h]", [2]), Lang.f("[h_min]", [1, 30])],
		"a while reads as minutes, hours, or both")
	for pvp: String in ServerFacts.MODES:
		_check(Lang.t(Words.mode(pvp)) != "" and not Lang.is_key(Lang.t(Words.mode(pvp))) and not Lang.is_key(Lang.t(Words.MEANS[pvp])),
			"the mode %s has its words" % pvp)
		for minutes: int in [0, 120]:
			var short := Words.about(pvp, minutes)
			_check(short.size() == (2 if pvp == "off" else 3), "the block says the mode, what it means and, where they fight, the newcomer's safety")
			for told: Array in [[false, 0], [true, 32]]:
				var rules := Words.rules(pvp, minutes, told[0], 300.0, told[1])
				var icons := rules.map(func(t: Array) -> String: return t[0])
				var due := ["duel"] + ([] if pvp == "off" else ["shield"]) + (["peace"] if told[1] > 0 else []) + ["land", "sack"]
				_check(icons == due, "the card's rules of %s, %d min, a circle of %d: %s" % [pvp, minutes, told[1], icons])
				_check(rules.all(func(t: Array) -> bool: return UiStyle.icon(t[0]) != null and not Lang.is_key(Lang.t(t[1])) and not Lang.is_key(Lang.t(t[2]))),
					"each with its picture and words")
	var safe: Array = Words.rules("land", 120, true, 300.0, 32)[1]
	var over: Array = Words.rules("land", 120, false, 300.0, 32)[1]
	_check(safe[1] == Lang.f("[you_are_safe_for]", [Lang.f("[h]", [2])]) and over[1] == Lang.f("[newcomers_are_safe_for]", [Lang.f("[h]", [2])]),
		"one no longer a newcomer is not told that nobody may touch them")
	# A death takes the bag where nobody says otherwise; where it takes nothing there is no sack to speak of.
	_check(Words.LOSSES.keys() == Rules.DEATH_LOSSES and Words.LOSSES_MEAN.keys() == Rules.DEATH_LOSSES, "each loss at a death has its words, in the rule's order")
	var sacks := {}
	for loss: String in Rules.DEATH_LOSSES:
		sacks[loss] = Words.rules("land", 120, true, 300.0, 0, loss).back()
		_check(sacks[loss][0] == "sack" and not Lang.is_key(Lang.t(sacks[loss][1])) and not Lang.is_key(Lang.t(sacks[loss][2])), "the card says a death takes: " + loss)
	_check(sacks.bag == Words.rules("land", 120, true, 300.0, 0).back() and sacks.all[1] != sacks.bag[1] and sacks.all[2] == sacks.bag[2]
		and sacks.nothing[2] != sacks.bag[2], "how long the sack is its owner's is said where one is left: %s" % [sacks])
	_check(Words.color("off") == UiStyle.GOOD and Words.color("all") == UiStyle.DANGER and Words.color("land", UiStyle.MUTED) == UiStyle.MUTED,
		"green where nobody fights, red where everyone may")


## How wide a row's line `r` (ServerWords.line) is by the game's font: its pictures, its words, the gaps.
static func _line_width(r: HBoxContainer) -> float:
	var w := float(Words.APART * (r.get_child_count() - 1))
	for c in r.get_children():
		if c is TextureRect:
			w += c.texture.get_width()
		elif c is Label and not c.clip_text:
			w += UiStyle.text_width(c.text)
		else:
			w += c.custom_minimum_size.x
	return w


## The words fit their places in both languages the game is written in, whatever protection a host picks (or writes
## into the file: 90 minutes, a hundred thousand): a rule of the card on a line each for its heading and what it means,
## a row's line in the row.
func _test_words_fit() -> void:
	var was := Lang.code
	for lang: String in ["en", "ru"]:
		Lang.use(lang)
		var long := {}
		for minutes: int in HostScreen.NEWCOMER_MINUTES + [90, 1439, ServerFacts.NEWCOMER_MOST]:
			for pvp: String in ServerFacts.MODES:
				for room: float in [248.0, 272.0, 292.0, 316.0]:
					var r := Words.line(pvp, minutes, room)
					if _line_width(r) > room:
						long["%s %d in %d" % [pvp, minutes, room]] = _line_width(r)
					r.free()
				if minutes > 480:
					continue
				for mine: bool in [false, true]:
					var said_there: Array = Words.rules(pvp, minutes, mine, 300.0, HostScreen.PEACE_RADIUS.max())
					for loss: String in Rules.DEATH_LOSSES:
						said_there.append(Words.rules(pvp, minutes, mine, 300.0, 0, loss).back())
					for t: Array in said_there:
						for said: String in [t[1], t[2]]:
							if UiStyle.text_width(said) > ServerCard.COLUMN - ServerCard.ICON - ServerCard.ICON_GAP:
								long[Lang.t(said)] = UiStyle.text_width(said)
		_check(long.is_empty(), "%s: every rule and row on its line: %s" % [lang, long])
	Lang.code = was
	Lang.drop()
	var tight := Words.line("land", 120, 248.0)
	var wide := Words.line("land", 120, 316.0)
	_check(_said(tight).back() == Lang.f("[h]", [2]) and _said(wide).back() == Lang.f("[newcomer_safe_for]", [Lang.f("[h]", [2])]),
		"a row short of room says how long without its word: %s, %s" % [_said(tight), _said(wide)])
	tight.free()
	wide.free()


func _test_row() -> void:
	var taps := [0]
	var row := ServerRow.new("Дача", "192.168.1.34:7777", 332.0, func() -> void: taps[0] += 1)
	_check(_said(row.button) == ["Дача", "192.168.1.34:7777"], "a server not heard yet is its name and address: %s" % [_said(row.button)])
	var button := row.button
	var f := ServerFacts.read(ServerFacts.of("Дача", 2, 8, true, "land", 120))
	row.tell(f)
	var told := _said(row.button)
	_check(told == ["Дача", " · 2/8", "192.168.1.34:7777", Lang.t("[pvp_by_territory]"), Lang.f("[newcomer_safe_for]", [Lang.f("[h]", [2])])],
		"what it told stands in it: %s" % [told])
	_check(row.button.find_children("*", "TextureRect", true, false).size() == 3, "with the pictures of the fights, the shield and the lock")
	row.tell({"pvp": "off", "newcomer": 120})
	_check(_said(row.button) == ["Дача", "192.168.1.34:7777", Lang.t("[no_pvp]")], "how it told it last time shows without players: %s" % [_said(row.button)])
	row.tell({}, true)
	_check(_said(row.button) == ["Дача", "192.168.1.34:7777", Lang.t("[does_not_answer]")], "one silent says so: %s" % [_said(row.button)])
	_check(row.button == button, "the button stays the same through it all, a finger on it presses it")
	button.pressed.emit()
	_check(taps[0] == 1, "and does its action")
	# Whatever it is called, the players and some of the address are in sight, and nothing is wider than the row.
	var long := ServerRow.new("[bag_is_full] " + "Ж".repeat(40), "very-long-name-of-a-tunnel.trycloudflare.com", 288.0, Callable())
	f.pvp = "all"
	long.tell(f)
	var words := _said(long.button)
	_check(words[0].begins_with("[bag_is_full]") and words[1] == " · 2/8", "a name that looks like a key is shown as it is: %s" % [words])
	var line: Control = long.button.get_child(0)
	_check(line.get_combined_minimum_size().x <= 288.0 - 2 * ServerRow.PAD,
		"a long name gives way to the players and the address: %s" % line.get_combined_minimum_size().x)
	row.light(true)
	_check(row.row.on and row._name.get_theme_color("font_color") == UiStyle.ACCENT, "the one in the address field is lit")
	row.row.free()
	long.row.free()


func _test_about() -> void:
	var a := ServerAbout.new(332.0)
	a.say("[asking_the_server]")
	var tall := a.get_combined_minimum_size().y
	var facts := ServerFacts.of("Дача", 2, 8, false, "all", 0)
	a.tell(ServerFacts.read(facts))
	_check(_said(a) == ["Дача", Lang.f("[players_n_of_n]", [2, 8]), Lang.t("[pvp_everywhere]"), Lang.t("[pvp_all_means]"), Lang.t("[nothing_protects_newcomers]")],
		"the block tells the name, the players, the fights and the newcomer's safety: %s" % [_said(a)])
	_check(a.get_combined_minimum_size().y == tall, "and is as tall as it was while asking (%s, %s)" % [a.get_combined_minimum_size().y, tall])
	facts.c = "another"
	a.tell(ServerFacts.read(facts))
	_check(_said(a)[1] == Lang.t("[another_version]"), "a server that would not let this game in says so instead of its players")
	facts.erase("pvp")
	a.tell(ServerFacts.read(facts))
	_check(_said(a).back() == Lang.t("[an_old_server_tells_nothing]"), "one of before the rules were told says that")
	a.free()


## The card's sheet: the server's name, the host's words and the rules, the parts not told left out; the button under it
## closes the card. How it stands on a screen is seen in the tree alone: save_test, _server_card.
func _test_card() -> void:
	var card := ServerCard.new()
	card.title = "[bag_is_full]"
	card.motd = "Склад у моста\n[got_it]"
	card.newcomer = 120
	card.mine = true
	card.circle = 32
	card.loss = "all"
	card._ready()
	var said := _said(card)
	var rules := []
	for t: Array in Words.rules("land", 120, true, ServerCard.Character.SACK_SAFE, 32, "all"):
		rules.append_array([Lang.t(t[1]), Lang.t(t[2])])
	_check(said == [card.title, Lang.t("[the_hosts_message]"), card.motd] + rules, "the name, the host's words, the rules: %s" % [said])
	var closed := [0]
	card.closed.connect(func() -> void: closed[0] += 1)
	(card.whole.get_child(1) as Button).pressed.emit()
	_check(closed[0] == 1, "its button closes it")
	card.free()
	card = ServerCard.new()
	card.title = "Дача"
	card.motd = "Рынок переехал"
	card.rules = false
	card.fresh = true
	card._ready()
	_check(_said(card) == ["Дача", Lang.t("[the_hosts_new_message]"), "Рынок переехал"], "a new message comes without the rules: %s" % [_said(card)])
	card.free()


func _test_card_news() -> void:
	var first := ServerCard.stamp("Дача", "land", 120, "Привет")
	_check(ServerCard.news("", first) == [true, true] and ServerCard.news("", ServerCard.stamp("Дача", "off", 120, "")) == [true, false],
		"a server never joined shows its rules, and its message when it has one")
	_check(ServerCard.news(first, first) == [false, false], "joined again with nothing changed, nothing comes")
	_check(ServerCard.news(first, ServerCard.stamp("Дача", "land", 120, "Рынок переехал")) == [false, true], "a new message comes alone")
	_check(ServerCard.news(first, ServerCard.stamp("Дача", "land", 120, "")) == [false, false], "a message taken away is no news")
	_check(ServerCard.news(first, ServerCard.stamp("Мельница", "land", 120, "Привет")) == [false, false], "nor is another name")
	_check(ServerCard.news(first, ServerCard.stamp("Дача", "all", 120, "Привет")) == [true, false]
		and ServerCard.news(first, ServerCard.stamp("Дача", "land", 0, "Привет")) == [true, false], "other rules of the fights do come")
	var circle := ServerCard.stamp("Дача", "land", 120, "Привет", 32)
	_check(ServerCard.news(first, circle) == [true, false] and ServerCard.news(circle, ServerCard.stamp("Дача", "land", 120, "Привет", 48)) == [true, false]
		and ServerCard.news(circle, circle) == [false, false], "so do a peaceful circle and another size of it")
	var before := first.rsplit(" ", true, 1)[0]
	_check(ServerCard.news(before, circle) == [true, false] and ServerCard.news(before, first) == [false, false],
		"a card of before the circle was told comes again only where there is one, its message no news")
	# Cards seen before there was the choice are of servers where a death took the bag: nothing is new there.
	var gentle := ServerCard.stamp("Дача", "land", 120, "Привет", 0, "nothing")
	_check(ServerCard.stamp("Дача", "land", 120, "Привет", 0, "bag") == first and first.split(" ").size() == 5, "the bag taken at a death is not a word of its own: %s" % first)
	_check(ServerCard.news(first, gentle) == [true, false] and ServerCard.news(gentle, first) == [true, false]
		and ServerCard.news(gentle, ServerCard.stamp("Дача", "land", 120, "Привет", 0, "all")) == [true, false]
		and ServerCard.news(gentle, gentle) == [false, false] and ServerCard.news(before, gentle) == [true, false], "another loss at a death comes too")
	_check(not first.contains("Привет") and ServerCard.news("junk", first) == [true, true], "the words are not kept, junk counts as never")


## What the cards showed is kept by the server's address, the last ones of them; the same words of a server of the same
## name at another address (a quick tunnel's is new at each start) count as seen.
func _test_card_seen() -> void:
	var was := ServerList.path
	ServerList.path = "user://test_seen.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ServerList.path))
	var says := ServerCard.stamp("Дача", "land", 120, "Привет")
	_check(ServerList.seen("ws://a:7777", says) == "", "a server never joined")
	ServerList.set_seen("ws://a:7777", says)
	_check(ServerList.seen("ws://a:7777") == says and ServerList.seen("ws://b:7777") == "", "each address by itself")
	_check(ServerList.seen("ws://b:7777", says) == says, "but for the very same words at another address")
	_check(ServerList.seen("ws://b:7777", ServerCard.stamp("Мельница", "land", 120, "Привет")) == "", "a server of another name is another one")
	for i in ServerList.SEEN - 1:
		ServerList.set_seen("ws://c%d:7777" % i, "x%d" % i)
	ServerList.set_seen("ws://a:7777", says)
	ServerList.set_seen("ws://d:7777", "y")
	_check(ServerList.seen("ws://a:7777") == says and ServerList.seen("ws://c0:7777") == "" and ServerList.seen("ws://c1:7777") == "x1",
		"past the most of them the one seen longest ago is forgotten")
	ServerList.set_seen("ws://a:7777", "")
	_check(ServerList.seen("ws://a:7777") == "", "and one may be forgotten by hand")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ServerList.path))
	ServerList.path = was


func _test_motd_field() -> void:
	var said := []
	var field := MotdField.new("Добро пожаловать", 332.0)
	field.told.connect(func(t: String) -> void: said.append(t))
	var count: Label = field.get_child(0).get_child(1)
	_check(count.text == "16/300" and not field._links.visible, "the letters are counted: %s" % count.text)
	field.box.text = "Правила: www.evil.example/x"
	field.box.text_changed.emit()
	_check(field._links.visible and said.is_empty(), "a link is warned of while it is written, nobody is told yet")
	field.box.focus_exited.emit()
	_check(said == ["Правила: " + Motd.CUT] and field.box.text == said[0] and not field._links.visible,
		"the host done writing sees the words as they are kept, told once: %s" % [said])
	field.box.focus_exited.emit()
	_check(said.size() == 1, "nothing changed, nothing is told")
	field.box.text = "Ж".repeat(Motd.MOST + 5)
	field.box.text_changed.emit()
	_check(count.get_theme_color("font_color") == UiStyle.DANGER and field.text().length() == Motd.MOST, "past the most letters the count is red, the rest is cut")
	field.show_text("Из команды")
	field.box.focus_exited.emit()
	_check(field.box.text == "Из команды" and said.size() == 1, "one written by the command shows, and is not told again")
	field.free()


## The box of several lines acts as every text field does (ui_test, _test_field_on_lift): it takes the keys at the lift
## and keeps its caret when a finger scrolls the list from it.
func _test_text_box() -> void:
	var list := ScrollContainer.new()
	list.add_child(DragScroll.new())
	var b := Kit.text_box("hint", 200.0, 80.0, 300)
	list.add_child(b)
	var covers := b.get_children(true).filter(func(c: Node) -> bool: return c is Button)
	_check(covers.size() == 1 and covers[0].visible, "a box not edited is under a cover acting at the lift")
	b.focus_entered.emit()
	_check(not covers[0].visible, "away while it is edited")
	b.text = "one\ntwo words\nthree"
	b.focus_entered.emit()
	_check(b.get_caret_line() == 2 and b.get_caret_column() == 5, "the caret goes after the text")
	b.set_caret_line(1)
	b.set_caret_column(3)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.global_position = Vector2(50, 50)
	b.gui_input.emit(press)
	b.set_caret_line(0)
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.global_position = Vector2(50, 50 + DragScroll.DEADZONE + 4)
	b.gui_input.emit(move)
	_check(b.get_caret_line() == 1 and b.get_caret_column() == 3 and not b.has_selection(), "a drag from it keeps the caret where it was")
	var lift := press.duplicate() as InputEventMouseButton
	lift.pressed = false
	b.gui_input.emit(lift)
	b.select(0, 0, 1, 3)
	b.gui_input.emit(press)
	b.deselect()
	b.gui_input.emit(move)
	_check(b.has_selection() and b.get_selection_from_line() == 0 and b.get_selection_to_line() == 1 and b.get_selection_to_column() == 3,
		"and what was selected")
	b.gui_input.emit(lift)
	list.free()


func _test_command_length() -> void:
	var f := Kit.field("", 120.0, ChatBox.MAX)
	ChatBox.fit_length(f)
	f.text_changed.emit("/motd ")
	_check(f.max_length == ChatBox.COMMAND_MAX, "a command may carry a whole message of the day")
	f.text_changed.emit("привет")
	_check(f.max_length == ChatBox.MAX, "a line of the chat is as long as it was")
	f.free()


func _test_fights_changed() -> void:
	var team := Team.new(null)
	var told := []
	team.fights_changed.connect(func(mode: String) -> void: told.append(mode))
	team.take_fight(["off", 120, 0, 0])
	team.take_fight(["off", 119, 0, 0])
	_check(told.is_empty(), "the rules a player comes in to are no change")
	team.take_fight(["all", 119, 0, 0])
	team.take_fight(["all", 118, 0, 0])
	_check(told == ["all"], "the host's change is told once: %s" % [told])


## What a death takes comes with the server's rules: the first are those the player comes in to, a change is told once.
func _test_loss_changed() -> void:
	var game := _Game.new()
	var link := ServerLink.new(game)
	var told := []
	link.loss_changed.connect(func(loss: String) -> void: told.append(loss))
	link.take_rules({"death_loss": "nothing"})
	link.take_rules({"death_loss": "nothing", "pvp": "all"})
	_check(told.is_empty() and game.rules.death_loss == "nothing" and game.rules.pvp == "all" and game.settings.taken == 2,
		"the rules a player comes in to are no change: %s" % [told])
	link.take_rules({"death_loss": "all"})
	link.take_rules({"death_loss": "junk"})
	_check(told == ["all"] and game.rules.death_loss == "all", "the host's change is told once, junk is none: %s" % [told])
	game.free()
