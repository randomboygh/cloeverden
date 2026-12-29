extends RefCounted
## The player's parties of draughts and chess while their window is shut (BoardWindow): a rival who sat down, moved, offered a
## draw or ended the party is told by a toast, and a piece set down on any board near is heard. It follows the things' copies
## as they come anew (`parties`, BoardGames). `game` is the Main node.

const Lang := preload("res://src/shared/content/lang.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const BoardGames := preload("res://src/shared/game/placed/board_games.gd")
const Party := preload("res://src/shared/game/people/board_party.gd")

var game
## [thing's key, place] -> the party as it was last told.
var _known := {}


func _init(g) -> void:
	game = g


## Follows the things of `placed` (Main, once they are there).
func follow(placed) -> void:
	placed.added.connect(_came)
	placed.renewed.connect(_renewed)


func _renewed(e: Dictionary, _whose: bool) -> void:
	_came(e)


func _came(e: Dictionary) -> void:
	for slot in e.get("parties", []).size():
		var p := BoardGames.party_at(e, slot)
		var key := [Placed.key_of(e), slot]
		var was: Dictionary = _known.get(key, {})
		if p.is_empty():
			_known.erase(key)
			continue
		_known[key] = p
		if was.is_empty() or was == p:
			continue
		if p.moves.length() > was.moves.length():
			game.sound.play("place", Placed.center(e), 0.5, 1.7)
		var said := news(was, p, Party.side_of(p, game.link.my_id(0)))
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
