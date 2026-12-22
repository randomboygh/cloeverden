extends PanelContainer
## A small card for teams (decision 50; plan/design/territory-pvp.md): a tap on another
## player opens it by them with their name and what can be done (call them into the
## team, put them out of it when the player leads, or that they are in it already);
## an invitation that comes opens it at the top of the screen with «Принять» and
## «Отказаться», and so does an asking to trade (Trades: «Обменяться» on the card of another player) and a
## challenge to a duel (Duels: «Вызвать на дуэль», when the server allows duels); all say a little of what the other did in the world (TeamPage.stats_text). It closes by itself after SHOW_TIME seconds, or by its buttons. `game`
## is the Main node (game.team asks the server); the HUD holds it.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const TeamPage := preload("res://src/client/ui/team_page.gd")

## Seconds the card shows for a tap on a player, and for an invitation.
const SHOW_TIME := 6.0
const INVITE_TIME := 30.0
## Seconds an asking to trade shows (Trades.ASK_TIME).
const TRADE_TIME := 30.0
## Seconds a challenge to a duel shows (Duels.ASK_TIME).
const DUEL_TIME := 30.0
## The width of the line under a challenge (HUD pixels): it wraps.
const NOTE_WIDTH := 180.0

var game
var _box: VBoxContainer
var _until := 0.0
## The invitations already shown, by who sent them.
var _shown := {}
## The askings to trade already shown, by who sent them.
var _trades_shown := {}
## The challenges to a duel already shown, by who sent them.
var _duels_shown := {}


func _init(g) -> void:
	game = g


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(Vector4(6, 4, 6, 4)))
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 3)
	add_child(_box)
	game.team.changed.connect(_on_team)
	if game.trade != null:
		game.trade.changed.connect(_on_trade)
	if game.duel != null:
		game.duel.changed.connect(_on_duel)
	set_process(false)


## Opens the card for player `id` named `name`, by `screen_pos` (screen pixels).
func show_person(id: int, name: String, screen_pos: Vector2) -> void:
	_clear()
	var team = game.team
	var mine := false
	for m: Array in team.view.get("members", []):
		mine = mine or m[0] == id
	_box.add_child(UiStyle.label(name, UiStyle.TEAM if mine else UiStyle.INK))
	_stats(id)
	if mine and team.leads():
		_button("[remove_from_the_team]", func() -> void: team.kick(id))
	elif mine:
		_box.add_child(UiStyle.label("[in_your_team]", UiStyle.MUTED))
	else:
		_button("[invite_to_the_team]", func() -> void:
			team.invite(id)
			game.hud.toast(Lang.line("[invitation_sent]", [name])))
	if game.trade != null and not game.trade.trading():
		_button("[offer_a_trade]", func() -> void:
			game.trade.ask(id)
			game.hud.toast(Lang.line("[trade_asked]", [name])))
	if game.duel != null and not game.duel.dueling() and (game.rules == null or game.rules.duels):
		# In a duel's colours (UiStyle.duel_tint), as the challenge's «Принять».
		UiStyle.duel_tint(_button("[challenge_to_a_duel]", func() -> void:
			game.duel.ask(id)
			game.hud.toast(Lang.line("[duel_asked]", [name]))))
	_open(screen_pos, SHOW_TIME)


## An invitation from player `id` named `name`: the card at the top of the screen.
func show_invite(id: int, name: String) -> void:
	_clear()
	_box.add_child(UiStyle.label(Lang.f("[invites_you_to_their_team]", [name])))
	_stats(id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_box.add_child(row)
	# «Принять», the main one, on the right (Kit's rule).
	_button("[decline]", func() -> void: game.team.decline(id), row)
	_button("[accept]", func() -> void: game.team.accept(id), row)
	var hud: Control = get_parent()
	reset_size()
	_open(Vector2.INF, INVITE_TIME)
	position = Vector2(floorf((hud.size.x - size.x) * 0.5), 34.0)


## An asking to trade from player `id` named `name` (Trades): the card at the top of the screen.
func show_trade_ask(id: int, name: String) -> void:
	_clear()
	_box.add_child(UiStyle.label(Lang.f("[offers_you_a_trade]", [name])))
	_stats(id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_box.add_child(row)
	_button("[decline]", func() -> void: game.trade.answer(id, false), row)
	_button("[accept]", func() -> void: game.trade.answer(id, true), row)
	var hud: Control = get_parent()
	reset_size()
	_open(Vector2.INF, TRADE_TIME)
	position = Vector2(floorf((hud.size.x - size.x) * 0.5), 34.0)


## A challenge to a duel from player `id` named `name` (Duels): the card at the top of the screen.
func show_duel_ask(id: int, name: String) -> void:
	_clear()
	_box.add_child(UiStyle.label(Lang.f("[duel_challenge_from]", [name])))
	_box.add_child(Kit.note("[duel_rules_short]", NOTE_WIDTH, Color(UiStyle.MUTED, 0.8)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_box.add_child(row)
	_button("[decline]", func() -> void: game.duel.answer(id, false), row)
	UiStyle.duel_tint(_button("[accept]", func() -> void: game.duel.answer(id, true), row))
	var hud: Control = get_parent()
	reset_size()
	_open(Vector2.INF, DUEL_TIME)
	position = Vector2(floorf((hud.size.x - size.x) * 0.5), 34.0)


## A line of what player `id` did in the world (Team.stats_of), when known.
func _stats(id: int) -> void:
	var st: Array = game.team.stats_of(id)
	if not st.is_empty():
		_box.add_child(UiStyle.label(TeamPage.stats_text(st), Color(UiStyle.MUTED, 0.8)))


func _open(screen_pos: Vector2, seconds: float) -> void:
	visible = true
	reset_size()
	if screen_pos.is_finite():
		var hud: Control = get_parent()
		var p := ((screen_pos - hud.position) / hud.scale.x + Vector2(10, -10)).floor()
		position = Vector2(clampf(p.x, 2.0, hud.size.x - size.x - 2.0), clampf(p.y, 2.0, hud.size.y - size.y - 2.0))
	_until = Time.get_ticks_msec() / 1000.0 + seconds
	set_process(true)


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() / 1000.0 >= _until:
		close()


func close() -> void:
	visible = false
	set_process(false)


func _clear() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()


func _button(text: String, action: Callable, parent: Node = null) -> Button:
	var b := Kit.button(text, func() -> void:
		action.call()
		close(), 0, 26)
	(parent if parent != null else _box).add_child(b)
	return b


## A new invitation opens the card; one gone is forgotten.
func _on_team() -> void:
	var now := {}
	for e: Array in game.team.invites:
		now[e[0]] = true
		if not _shown.has(e[0]):
			show_invite(e[0], str(e[1]))
	_shown = now


## A new asking to trade opens the card; one gone is forgotten; a trade begun closes it.
func _on_trade() -> void:
	var now := {}
	for e: Array in game.trade.asks:
		now[e[0]] = true
		if not _trades_shown.has(e[0]):
			show_trade_ask(e[0], str(e[1]))
	_trades_shown = now
	if game.trade.trading() and visible:
		close()


## A new challenge opens the card; one gone is forgotten; a duel begun closes it.
func _on_duel() -> void:
	var now := {}
	for e: Array in game.duel.asks:
		now[e[0]] = true
		if not _duels_shown.has(e[0]):
			show_duel_ask(e[0], str(e[1]))
	_duels_shown = now
	if game.duel.dueling() and visible:
		close()
