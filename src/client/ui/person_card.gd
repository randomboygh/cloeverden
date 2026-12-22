extends Control
## The card of another player tapped (decision 50; plan/design/territory-pvp.md), a card of the UI
## kit (AskCard) like the asks over the game (AskList): in its head the player's own figure, 1 to 1,
## and their name (in the team's colour when in the player's team), what they did in the world
## (TeamPage.stats_text), then what can be done: call them into the team, put them out of it when
## the player leads (or that they are in it already), offer a trade, challenge them to a duel (Duels,
## when the server allows duels). It stands over the finger
## that tapped, kept off the screen's edges and off the controls at the bottom (the hotbar, the
## stick and the buttons: Hud.asks_bottom), and closes by itself after SHOW_TIME seconds or by its
## buttons. The invitations, the askings to trade and the challenges are AskList's. `game` is the Main
## node; the HUD holds it.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const AskCard := preload("res://src/client/ui/kit/ask_card.gd")
const TeamPage := preload("res://src/client/ui/team_page.gd")
const NewsMarks := preload("res://src/client/ui/news_marks.gd")

## Seconds the card shows.
const SHOW_TIME := 6.0
## How far over the finger the card's bottom stands, UI pixels.
const OVER := 12.0

var game
var card: AskCard
var _until := 0
## Where the finger tapped, in the HUD's pixels.
var _finger := Vector2.ZERO


func _init(g) -> void:
	game = g


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Opens the card for player `id` named `name`, over `screen_pos` (screen pixels).
func show_person(id: int, name: String, screen_pos: Vector2) -> void:
	_clear()
	var team = game.team
	var mine := false
	for m: Array in team.view.get("members", []):
		mine = mine or m[0] == id
	var st: Array = team.stats_of(id)
	var asks = game.hud.get("asks") if game.get("hud") != null else null
	var face: Variant = asks.face_of(id) if asks != null else null
	card = AskCard.new(face if face != null else "person", name, TeamPage.stats_text(st) if not st.is_empty() else "")
	if mine:
		card.head().add_theme_color_override("font_color", UiStyle.TEAM)
	add_child(card)
	if mine and team.leads():
		_button("[remove_from_the_team]", func() -> void: team.kick(id))
	elif mine:
		var l := UiStyle.label("[in_your_team]", UiStyle.MUTED)
		Kit.text_room(l)
		card.box.add_child(l)
	else:
		_button("[invite_to_the_team]", func() -> void:
			team.invite(id)
			game.hud.toast(Lang.line("[invitation_sent]", [name])))
	if game.trade != null and not game.trade.trading():
		_button("[offer_a_trade]", func() -> void:
			game.trade.ask(id)
			game.hud.toast(Lang.line("[trade_asked]", [name])))
	if game.duel != null and not game.duel.dueling() and (game.rules == null or game.rules.duels):
		# In a duel's colours, as a challenge's «Принять» (AskCard.answers).
		var b := _button("[challenge_to_a_duel]", func() -> void:
			game.duel.ask(id)
			game.hud.toast(Lang.line("[duel_asked]", [name])))
		UiStyle.duel(b)
		NewsMarks.watch(b, "person/duel")
	visible = true
	var hud: Control = get_parent()
	_finger = ((screen_pos - hud.position) / hud.scale.x).floor()
	# Its wrapped lines are measured at their width only once laid out: it fits again then.
	card.minimum_size_changed.connect(_fit)
	_fit()
	_until = Time.get_ticks_msec() + int(SHOW_TIME * 1000.0)
	set_process(true)


## The card as small as its parts, over the finger, off the edges and the controls at the bottom.
func _fit() -> void:
	if card == null:
		return
	card.reset_size()
	var hud: Control = get_parent()
	# Drawn smaller where the screen is narrower than it (a large interface on a phone held upright).
	card.scale = Vector2.ONE * Kit.shrink(card.size.x, hud.size.x - 4.0, Kit.up_of(hud))
	var drawn: Vector2 = card.size * card.scale
	var at := Vector2(_finger.x - floorf(drawn.x * 0.5), _finger.y - OVER - drawn.y)
	var bottom: float = hud.asks_bottom() if hud.has_method("asks_bottom") else hud.size.y
	at.x = clampf(at.x, 2.0, hud.size.x - drawn.x - 2.0)
	at.y = clampf(at.y, 2.0, maxf(2.0, bottom - drawn.y - 4.0))
	position = at


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() >= _until:
		close()


func close() -> void:
	visible = false
	set_process(false)


func _clear() -> void:
	if card != null:
		remove_child(card)
		card.queue_free()
		card = null


func _button(text: String, action: Callable) -> Button:
	return card.action(text, func() -> void:
		action.call()
		close())
