extends "res://src/client/ui/kit/hold_menu.gd"
## The menu of another player tapped or held (decision 50; plan/design/territory-pvp.md; a menu in place of a card since the
## user's pick of 2026-12-29), by the finger (HoldMenu). A player has no one main thing to do with, so a tap opens it too; with
## a weapon in a fight the tap strikes (Controls.tap). In its head the player's own figure, their name and what they did in
## the world (TeamPage.stats_text), whether they are in the team or hidden; then what can be done: offer a trade, go after
## them (FollowWalk, the setting `follow_player`), take them on the back (Carries), call them into the team or put them out
## of it when the player leads, challenge them to a duel (Duels, when the server allows duels), hide them (Hidden: their
## chat, gestures and asks) or show them again. The invitations, the askings to trade and the challenges are AskList's.

const TeamPage := preload("res://src/client/ui/people/team_page.gd")

var _id := 0
var _name := ""


## Opens the menu of player `id` named `name` at `screen_pos` (screen pixels), the finger `finger` still down (-1 none).
func show_person(id: int, name: String, screen_pos: Vector2, finger := -1) -> void:
	_id = id
	_name = name
	open_menu(screen_pos, finger)


func _mine() -> bool:
	var team = game.team
	return team.view.get("members", []).any(func(m: Array) -> bool: return m[0] == _id)


func head() -> Array:
	var asks = game.hud.get("asks") if game.get("hud") != null else null
	var face: Variant = asks.face_of(_id) if asks != null else null
	var facts := PackedStringArray()
	if game.hidden.has(_id):
		facts.append(Lang.t("[you_hid_this_player]"))
	if _mine():
		facts.append(Lang.t("[in_your_team]"))
	var st: Array = game.team.stats_of(_id)
	if not st.is_empty():
		facts.append(Lang.t(TeamPage.stats_text(st)))
	return [face if face != null else "person", _name, "\n".join(facts)]


func rows() -> Array:
	var out := []
	if game.trade != null and not game.trade.trading():
		out.append({"id": "trade", "icon": "swap", "text": "[offer_a_trade]"})
	if game.settings == null or bool(game.settings.value("follow_player", true)):
		out.append({"id": "follow", "icon": "walk_to", "text": "[follow_player]", "news": "person/follow"})
	if game.get("carry") != null and game.character.carries == _id:
		out.append({"id": "put_down", "icon": "m_carry", "text": "[put_down]"})
	elif game.get("carry") != null and not game.carry.busy():
		out.append({"id": "carry", "icon": "m_carry", "text": "[take_on_the_back]", "news": "person/carry"})
	if not _mine():
		out.append({"id": "invite", "icon": "m_invite", "text": "[invite_to_the_team]"})
	elif game.team.leads():
		out.append({"id": "kick", "icon": "m_leave", "text": "[remove_from_the_team]"})
	if game.duel != null and not game.duel.dueling() and (game.rules == null or game.rules.duels):
		out.append({"id": "duel", "icon": "duel", "text": "[challenge_to_a_duel]", "news": "person/duel"})
	var off: bool = game.hidden.has(_id)
	out.append({"id": "hide", "icon": "eye" if off else "m_hide", "text": "[show_player_again]" if off else "[hide_player]", "news": "person/hide"})
	return out


func act(what: String) -> void:
	match what:
		"trade":
			game.trade.ask(_id)
			game.hud.toast(Lang.line("[trade_asked]", [_name]))
		"follow":
			var walk = game.controls.tap_walk
			walk.follow(_id, _name)
		"put_down":
			game.carry.put_down()
		"carry":
			game.carry.ask(_id)
			if not _mine():
				game.hud.toast(Lang.line("[carry_asked]", [_name]))
		"invite":
			game.team.invite(_id)
			game.hud.toast(Lang.line("[invitation_sent]", [_name]))
		"kick":
			game.team.kick(_id)
		"duel":
			game.duel.ask(_id)
			game.hud.toast(Lang.line("[duel_asked]", [_name]))
		"hide":
			TeamPage.toggle_hidden(game, _id, _name)
