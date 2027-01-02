extends Timer
## Reminds the player once to write down the code of their character (SaveCharacter; docs/systems/network/identity.md): by a card
## over the game (AskList.offer) after HOUR seconds in the worlds of others, when nothing else is on the screen. Not one who
## knows of the code by then: they opened its window (ServerList.knows_code) or came here by one (PlayerCode.entered). A
## world of this device needs no reminder: its character lies in it.

const AskCard := preload("res://src/client/ui/kit/ask_card.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")

const HOUR := 3600.0
## Seconds between two looks, and of play between two writes of its time.
const EVERY := 5.0
const KEEP := 300.0
## How long the card stays when nobody answers it.
const CARD_TIME := 60.0

var hud
## Seconds played on servers: by the file, and since it was written.
var _kept := 0.0
var _since := 0.0


func _init(h) -> void:
	hud = h
	wait_time = EVERY
	autostart = true
	timeout.connect(_look)


func _ready() -> void:
	_kept = ServerList.time_on_servers()
	if _known():
		queue_free()


func _exit_tree() -> void:
	if _since > 0.0:
		_keep()


func _known() -> bool:
	return PlayerCode.entered() and not PlayerCode.made() or ServerList.knows_code()


func _look() -> void:
	var game = hud.game
	if game.bot != null or game.link.mine() != null or game.link.join_url == "" or not game.link.welcomed():
		return
	_since += EVERY
	if _since >= KEEP:
		_keep()
	if _kept + _since >= HOUR and hud.cards.free_now() and not hud.cards.busy():
		if not _known():
			_remind()
		queue_free()


func _keep() -> void:
	_kept = ServerList.time_on_servers(_since)
	_since = 0.0


func _remind() -> void:
	var card := AskCard.new("key", "[save_your_code]", "[save_your_code_about]")
	card.answers("[close]", "[open_the_code]")
	card.answered.connect(hud.open_code)
	hud.asks.offer("code", card, CARD_TIME)
	ServerList.knows_code(true)
