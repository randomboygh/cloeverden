extends ScrollContainer
## The tab «Команда» of the inventory window (InventoryWindow; decision 50, plan/design/
## territory-pvp.md), shown only on a server, where teams are (ServerLink.welcome; the user's
## ask 2026-11-02 moved it there from the pause menu): the team's members (the lead
## marked «старший», the player «вы»; the lead's tap on a member puts them out), the
## invitations waiting with «Принять» and «Отказаться», «Выйти из команды», every other
## player in the world (Team.roster, queue 2ж item 3) with «Пригласить» however far, «ждём
## ответа», «в команде» or «только от тех, кто рядом», «Приглашения»: от всех / только рядом (a tap
## switches, Team.set_near_only), those invited who left still waiting, the server's rule of fighting players and the newcomer's protection
## with «Снять защиту». No title: the tab names it. It follows game.team as it changes,
## scrolls when the screen is lower than it (InventoryWindow sets its height), its rows
## inset as the settings' (UiStyle.inset). `game` is the Main node.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const DragScroll := preload("res://src/client/ui/drag_scroll.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The least width of its buttons.
const WIDTH := 200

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


## The height the page would take whole.
func full_height() -> float:
	return get_child(0).get_combined_minimum_size().y


## Builds the page again from game.team (when it is shown).
func refresh() -> void:
	if not is_visible_in_tree():
		return
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var team = game.team
	var me: int = game.link.my_id(-1)
	for e: Array in team.invites:
		_box.add_child(UiStyle.label(Lang.f("[invites_you_to_their_team]", [e[1]])))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_box.add_child(row)
		_button(row, "[accept]", team.accept.bind(e[0]), "", WIDTH / 2 - 2).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_button(row, "[decline]", team.decline.bind(e[0]), "", WIDTH / 2 - 2).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mine := {}
	if team.has_team():
		_box.add_child(Kit.section("team", "", "[your_team]"))
		for m: Array in team.view.members:
			mine[m[0]] = true
			var tags := []
			if m[0] == me:
				tags.append("[you]")
			if m[0] == team.view.lead:
				tags.append("[leader]")
			var kick := Callable()
			if team.leads() and m[0] != me:
				kick = team.kick.bind(m[0])
				tags.append("[remove]")
			var b := _button(_box, str(m[1]), kick, ", ".join(tags.map(Lang.t)))
			b.add_theme_color_override("font_color", UiStyle.TEAM)
			b.add_theme_color_override("font_disabled_color", UiStyle.TEAM)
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
		if waiting.has(p[0]):
			_button(_box, str(p[1]), Callable(), Lang.t("[waiting_for_an_answer]"))
		elif p[2]:
			_button(_box, str(p[1]), Callable(), Lang.t("[in_a_team]"))
		elif not p[3]:
			_button(_box, str(p[1]), Callable(), Lang.t("[only_from_those_near]"))
		else:
			_button(_box, str(p[1]), _invite.bind(p[0], str(p[1])), Lang.t("[invite]"))
	if listed.is_empty():
		_box.add_child(UiStyle.label("[nobody_else_in_the_world]", UiStyle.MUTED))
	# Whom the player takes invitations from: anyone, or only one near (Teams.near_only).
	var near: bool = team.near_only
	_button(_box, "[invitations]", team.set_near_only.bind(not near), Lang.t("[only_from_those_near]" if near else "[from_everyone]"))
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
	if on_layout.is_valid():
		on_layout.call_deferred()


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
	return b
