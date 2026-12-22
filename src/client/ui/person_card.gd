extends "res://src/client/ui/tap_card.gd"
## The card of another player tapped (decision 50; plan/design/territory-pvp.md), over the finger
## (TapCard), like the asks over the game (AskList): in its head the player's own figure, 1 to 1,
## and their name (in the team's colour when in the player's team), what they did in the world
## (TeamPage.stats_text), then what can be done: call them into the team, put them out of it when
## the player leads (or that they are in it already), offer a trade, challenge them to a duel (Duels,
## when the server allows duels). It closes by itself after SHOW_TIME seconds or by its buttons.
## The invitations, the askings to trade and the challenges are AskList's.

const TeamPage := preload("res://src/client/ui/team_page.gd")
const NewsMarks := preload("res://src/client/ui/news_marks.gd")

## Seconds the card shows.
const SHOW_TIME := 6.0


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
	_open(screen_pos, SHOW_TIME)
