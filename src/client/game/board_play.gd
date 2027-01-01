extends RefCounted
## The player's parties of draughts, chess and cards while their window is shut (BoardWindow, CardWindow): a rival who sat down, moved, offered a
## draw or ended the party is told by a toast, and a piece or a card set down on any table near is heard. It follows the things' copies
## as they come anew (`parties`, BoardGames). `game` is the Main node.

const Lang := preload("res://src/shared/content/lang.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const BoardGames := preload("res://src/shared/game/placed/board_games.gd")
const Party := preload("res://src/shared/game/people/board_party.gd")
const CardParty := preload("res://src/shared/game/people/card_party.gd")
const Durak := preload("res://src/shared/game/people/durak_rules.gd")
const Poker := preload("res://src/shared/game/people/poker_rules.gd")
const ServerList := preload("res://src/client/net/server_list.gd")

var game
## [thing's key, place] -> the party as it was last told.
var _known := {}


func _init(g) -> void:
	game = g


## Follows the things of `placed` (Main, once they are there).
func follow(placed) -> void:
	placed.added.connect(_came)
	placed.renewed.connect(_renewed)


## The party at place `slot` of `e` with a name for every seat taken. A world played alone knows its player by a number only, so
## their own seat gets the name of the «Character» page; a seat still without one is «Player».
static func party_of(e: Dictionary, slot: int, mine: int) -> Dictionary:
	var p := BoardGames.party_at(e, slot)
	if not p.get("names", []).has(""):
		return p
	p = p.duplicate()
	p.names = p.names.duplicate()
	for s in p.names.size():
		if p.names[s] != "" or p.who[s] == Party.EMPTY:
			continue
		var own: String = ServerList.player_name() if p.who[s] == mine else ""
		p.names[s] = own if own != "" else Lang.t("[player_n2]")
	return p


func _renewed(e: Dictionary, _whose: bool) -> void:
	_came(e)


func _came(e: Dictionary) -> void:
	for slot in e.get("parties", []).size():
		var p := party_of(e, slot, game.link.my_id(0))
		var key := [Placed.key_of(e), slot]
		var was: Dictionary = _known.get(key, {})
		if p.is_empty():
			_known.erase(key)
			continue
		_known[key] = p
		if was.is_empty() or was == p or CardParty.is_cards(was) != CardParty.is_cards(p):
			continue
		var said := ""
		if CardParty.is_cards(p):
			if lain(was, p):
				game.sound.play("rustle", Placed.center(e), 0.4, 1.5)
			elif p.game == "poker" and CardParty.going(p) and p.put != was.get("put") and p.street != Poker.SHOWN:
				game.sound.play("place", Placed.center(e), 0.4, 2.1)
			said = card_news(was, p, CardParty.seat_of(p, game.link.my_id(0)))
		else:
			if p.moves.length() > was.moves.length():
				game.sound.play("place", Placed.center(e), 0.5, 1.7)
			said = news(was, p, Party.side_of(p, game.link.my_id(0)))
		var window = game.hud.sign_window
		var seen: bool = window != null and window.get("slot") == slot and window.get("cell") == key[0]
		if said != "" and not seen:
			game.hud.toast(said)


## What is told to who plays side `mine` when party `was` became `p`, "" for nothing.
static func news(was: Dictionary, p: Dictionary, mine: int) -> String:
	if mine < 0:
		return ""
	var rival := Protocol.clean_text(p.names[1 - mine], Party.NAME_LONG)
	if Party.waiting(was) and Party.going(p):
		return Lang.line("[board_rival_came]", [rival])
	if was.end == "" and p.end != "":
		return "[board_party_over]" if p.won < 0 else Lang.line("[board_party_won]", [Protocol.clean_text(p.names[p.won], Party.NAME_LONG)])
	if p.offer == 1 - mine and was.offer != p.offer:
		return Lang.line("[board_draw_offered]", [rival])
	if Party.going(p) and Party.moves(p).size() > Party.moves(was).size() and Party.turn(p) == mine:
		return Lang.line("[board_rival_moved]", [rival, Party.said(p)[-1]])
	return ""


## Whether a card was laid down or the cards were dealt as party `was` became `p`.
static func lain(was: Dictionary, p: Dictionary) -> bool:
	if p.game == "poker" and CardParty.going(p) and CardParty.going(was):
		return p.hands != was.hands or p.board.size() != was.board.size()
	return CardParty.going(p) and (not CardParty.going(was) or str(p.table).length() > str(was.table).length())


## What is told to who holds seat `mine` when the party of cards `was` became `p`, "" for nothing.
static func card_news(was: Dictionary, p: Dictionary, mine: int) -> String:
	if mine < 0:
		return ""
	if p.stage == "over":
		if was.stage == "over" or p.end == "closed":
			return ""
		if p.end == "draw":
			return "[card_over_draw]"
		if p.end == "cup":
			return Lang.line("[card_over_cup]", [CardParty.name_of(p, p.who.find(p.fool))])
		var s := CardParty.seat_of(p, p.fool)
		return Lang.line("[card_over_left]" if p.end == "left" else "[card_over_fool]", [CardParty.name_of(p, s)]) if s >= 0 else ""
	if p.game == "poker":
		if not CardParty.going(p):
			return ""
		if p.street == Poker.SHOWN and p.won[mine] > 0 and was.get("street") != Poker.SHOWN:
			return Lang.line("[card_bank_yours]", [int(p.won[mine])])
		return "[card_your_turn]" if p.turn == mine and (was.get("turn") != mine or was.street != p.street) else ""
	if CardParty.going(p) and not CardParty.going(was):
		return "[card_dealt]"
	if mine in Durak.waits(p) and (not mine in Durak.waits(was) or was.att != p.att):
		return "[card_your_turn]"
	return ""
