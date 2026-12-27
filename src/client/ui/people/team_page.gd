extends ScrollContainer
## The tab «Команда» of the inventory window (InventoryWindow; decision 50, plan/design/
## territory-pvp.md), shown only on a server, where teams are (ServerLink.welcome; the user's
## ask 2026-11-02 moved it there from the pause menu): the team's members (the lead
## marked «старший», the player «вы»; the lead's tap on a member puts them out), the
## asks waiting («Запросы»: invitations, askings to trade and challenges, as AskList's cards without their time), «Выйти из команды», every other
## player in the world (Team.roster, queue 2ж item 3) with «Пригласить» however far, «ждём
## ответа», «в команде» or «только от тех, кто рядом» (one who takes invitations only from
## those near, the setting «Приглашения») and a small button at its row's end that hides them or shows them again
## (Hidden; the hidden ones who are not in the world stand after the others), those invited who left still waiting, the server's rule of fighting players and the newcomer's protection
## with «Снять защиту», and a button opening the server's card (Hud.open_server_card). No title: the tab names it. It follows game.team as it changes,
## scrolls when the screen is lower than it (InventoryWindow sets its height), its rows
## inset as the settings' (UiStyle.inset). `game` is the Main node.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const WorldList := preload("res://src/client/ui/menu/world_list.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")

## The least width of its buttons.
const WIDTH := 200

## The eight sides a teammate may be in, short (from the north clockwise).
const SIDES := ["[side_n]", "[side_ne]", "[side_e]", "[side_se]", "[side_s]", "[side_sw]", "[side_w]", "[side_nw]"]
## Nearer than this (cells), a teammate stands by the player.
const BY := 3

## The server's rule of fighting players, in words (Fights.MODES).
const PVP_TITLES := {"off": "[off_pvp]", "land": "[by_territory_rights]", "all": "[everywhere]"}

var game
var _box: VBoxContainer
## Called when what it shows changed, to lay the window out again.
var on_layout := Callable()


func _init(g) -> void:
	game = g
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The page ends at the window's frame: room under its last line too.
	add_child(UiStyle.inset(_box, UiStyle.BAR_GAP))
	DragScroll.attach(self)


func _ready() -> void:
	game.team.changed.connect(refresh)
	game.hidden.changed.connect(_on_hidden)
	if game.get("trade") != null:
		game.trade.changed.connect(refresh)


## The height the page would take whole.
func full_height() -> float:
	return get_child(0).get_combined_minimum_size().y


## Builds the page again from game.team (when it is shown).
func refresh() -> void:
	if not is_visible_in_tree():
		return
	Kit.clear(_box)
	var team = game.team
	var me: int = game.link.my_id(-1)
	# The asks waiting for an answer (invitations, askings to trade, challenges), as the cards over the game
	# show them (AskList), without the time: one whose card ran out of time waits here.
	var hud = game.get("hud")
	var asks: Array = hud.asks.waiting() if hud != null and hud.get("asks") != null else []
	if not asks.is_empty():
		_box.add_child(Kit.section("ask", "", "[asks]"))
		for a: Array in asks:
			var card: Control = hud.asks.card_for(a[0], a[1], a[2])
			card.custom_minimum_size.x = 0
			_box.add_child(card)
	var mine := {}
	if team.has_team():
		_box.add_child(Kit.section("team", "", "[your_team]"))
		for m: Array in team.view.members:
			mine[m[0]] = true
			var tags := []
			if m[0] == me:
				tags.append(Lang.t("[you]"))
			else:
				tags.append(where(m))
			if m[0] == team.view.lead:
				tags.append(Lang.t("[leader]"))
			var kick := Callable()
			if team.leads() and m[0] != me:
				kick = team.kick.bind(m[0])
				tags.append(Lang.t("[remove]"))
			var b := _button(_with_hide(m[0], str(m[1])) if game.hidden.has(m[0]) else _box, str(m[1]), kick, " · ".join(tags))
			b.add_theme_color_override("font_color", UiStyle.TEAM)
			b.add_theme_color_override("font_disabled_color", UiStyle.TEAM)
			_stats(_box, m[0])
		_button(_box, "[leave_the_team]", team.leave)
	elif team.invites.is_empty():
		_box.add_child(UiStyle.label("[you_are_not_in_a]", UiStyle.MUTED))
	# Everyone else in the world, however far: a tap invites (queue 2ж item 3).
	_box.add_child(Kit.section("person", "", "[players_on_the_server]"))
	var waiting := {}
	for e: Array in team.sent_waiting():
		waiting[e[0]] = true
	var listed := {}
	for p: Array in team.roster:
		if mine.has(p[0]):
			continue
		listed[p[0]] = true
		var row := _with_hide(p[0], str(p[1]))
		if game.hidden.has(p[0]):
			_button(row, str(p[1]), Callable(), Lang.t("[player_is_hidden]"))
		elif waiting.has(p[0]):
			_button(row, str(p[1]), Callable(), Lang.t("[waiting_for_an_answer]"))
		elif p[2]:
			_button(row, str(p[1]), Callable(), Lang.t("[in_a_team]"))
		elif not p[3]:
			_button(row, str(p[1]), Callable(), Lang.t("[only_from_those_near]"))
		else:
			_button(row, str(p[1]), _invite.bind(p[0], str(p[1])), Lang.t("[invite]"))
		_stats(_box, p[0])
	if listed.is_empty():
		_box.add_child(UiStyle.label("[nobody_else_in_the_world]", UiStyle.MUTED))
	# The hidden ones who are not in the world now can be shown again too.
	for h: Array in game.hidden.list():
		if not listed.has(h[0]) and not mine.has(h[0]):
			_button(_with_hide(h[0], h[1]), h[1], Callable(), Lang.t("[hidden_not_in_the_game]"))
	# One invited who has left the world since still waits for an answer.
	for e: Array in team.sent_waiting():
		if listed.has(e[0]):
			continue
		var who: String = game.others.name_of(e[0]) if game.others != null else ""
		if who == "":
			who = Lang.f("[player_n3]", [e[0]])
		_box.add_child(UiStyle.label(Lang.f("[you_invited_waiting_for_an]", [who]), UiStyle.MUTED))
	_box.add_child(UiStyle.label(Lang.line("[pvp_mode]", [PVP_TITLES.get(team.pvp, team.pvp)]), UiStyle.MUTED))
	if team.protected > 0 and team.pvp != "off":
		_box.add_child(UiStyle.label(Lang.f("[newcomer_protection_min_more]", [team.protected]), UiStyle.MUTED))
		_button(_box, "[drop_the_protection]", team.give_up_protection)
	NewsMarks.watch(_button(_box, "[server_rules_and_message]", hud.open_server_card if hud != null else Callable()), "team/server_rules")
	if on_layout.is_valid():
		on_layout.call_deferred()


## Where teammate entry `m` (of Team.view.members) is, in words: in the world, how far and
## to which side («в игре · 120 м, СВ», «рядом»), lying dead, or since when away («был 2 ч назад»).
func where(m: Array) -> String:
	var team = game.team
	if team.online(m[0]):
		var at: Variant = team.column_of(m[0])
		if at == null:
			return Lang.t("[fallen]")
		var me: Vector3 = game.player.position / game.CELL if game.player != null else Vector3.ZERO
		return Lang.t("[in_the_game]") + " · " + way(Vector2(at) + Vector2(0.5, 0.5) - Vector2(me.x, me.z), game.CELL)
	var away: int = team.away_of(m)
	if away < 0:
		return Lang.t("[not_in_the_game]")
	# In local time: «вчера» turns at the player's midnight.
	var now := int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	return Lang.f("[was_here]", [WorldList.ago_unix(now - away, now)])


## "120 m, NE" for a way `d` in cells, `cell` metres a cell; "near" closer than BY cells.
static func way(d: Vector2, cell: float) -> String:
	if d.length() < BY:
		return Lang.t("[near_you]")
	var side := posmod(roundi(atan2(d.x, -d.y) / (TAU / 8.0)), 8)
	return "%s, %s" % [Measure.distance(d.length() * cell), Lang.t(SIDES[side])]


## Under a row of player `id`: a little of what they did in the world (Team.stats_of), when
## known.
func _stats(parent: Node, id: int) -> void:
	var st: Array = game.team.stats_of(id)
	if st.is_empty():
		return
	var l := UiStyle.label(stats_text(st), Color(UiStyle.MUTED, 0.8))
	l.add_theme_constant_override("line_spacing", 0)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_top", -4)
	pad.add_child(l)
	parent.add_child(pad)


## [days, skills, squares] (Team.stats_of) in words: «12 дн. · навыки 34 · земля 8».
static func stats_text(st: Array) -> String:
	return Lang.f("[player_stats]", [st[0], st[1], st[2]])


func _on_hidden(_id: int) -> void:
	refresh()


## A row of the page for player `id` named `name`: room for its button and, at the end, the one that hides them or shows
## them again (toggle_hidden).
func _with_hide(id: int, name: String) -> HBoxContainer:
	var row := Kit.row(4)
	var off: bool = game.hidden.has(id)
	var b := Kit.icon_button("hidden" if off else "chat", "[show_player_again]" if off else "[hide_player]",
		toggle_hidden.bind(game, id, name), Kit.BUTTON_H)
	row.add_child(b)
	_box.add_child(row)
	return row


## Hides player `id` named `name` (Hidden) or shows them again, and says what that does.
static func toggle_hidden(g, id: int, name: String) -> void:
	var off: bool = g.hidden.has(id)
	if off:
		g.hidden.show(id)
	else:
		g.hidden.hide(id, name)
	if g.hud != null:
		g.hud.toast(Lang.line("[player_shown_again]" if off else "[player_hidden]", [name]))


## Invites player `id` named `name` (the list's row), saying so.
func _invite(id: int, name: String) -> void:
	game.team.invite(id)
	if game.hud != null:
		game.hud.toast(Lang.line("[invitation_sent]", [name]))


## A button of the page, `tag` at its right edge; one with no action is disabled.
func _button(parent: Node, text: String, action: Callable, tag := "", width := WIDTH) -> Button:
	var b := Kit.button(text, Callable(), width, 30)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if action.is_valid():
		b.pressed.connect(action)
	else:
		b.disabled = true
	if tag != "":
		var l := UiStyle.label(tag, Color(UiStyle.MUTED, 0.8))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.offset_right = -8
		l.offset_bottom = -2
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	parent.add_child(b)
	if parent is HBoxContainer:
		# Before the small button at the row's end (_with_hide).
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		parent.move_child(b, 0)
	return b
