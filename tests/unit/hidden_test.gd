extends "res://tests/unit/test_case.gd"
## The players hidden by this one (Hidden, decision 243): kept on the device by the world and the player's number
## (ServerList), and what of a hidden one no longer shows: their lines of the chat, their gestures, their asks, their calls.
## The card, the tab «Команда» and the sign by the name are in server_test, in a real game among other players.

const Hidden := preload("res://src/client/game/hidden.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const Mirror := preload("res://src/client/net/mirror.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const ChatBox := preload("res://src/client/ui/people/chat_box.gd")
const AskList := preload("res://src/client/ui/people/ask_list.gd")

const TEMP := "user://test_hidden.cfg"


## What of the game the hidden players and those who hear them ask for.
class _Game:
	var link := _Link.new()
	var hidden
	var hud := _Told.new()
	var others := _Told.new()
	var team := _Team.new()
	var trade = null
	var duel = null
	var settings = null
	var sound = null
	var world := RefCounted.new()
	var character = null


class _Link:
	var world := "north"
	var join_url := "ws://a:7777"

	func map_name() -> String:
		return world

	func my_id(_none := -1) -> int:
		return 1


## The HUD's chat and the balloons over the heads; no figure stands near.
class _Told:
	var heard: Array = []
	var people := {}

	func hear(id: int, _who: String, text: String, _team: bool) -> void:
		heard.append([id, text])

	func speak(id: int, text: String) -> void:
		heard.append([id, text])


class _Team:
	signal changed

	var invites: Array = []
	var calls: Array = []

	func take_call(id: int, _name: String, _at: Vector2i, _left: float) -> void:
		calls.append(id)

	func of(_id: int) -> bool:
		return false

	func stats_of(_id: int) -> Array:
		return []


func run() -> void:
	var was := ServerList.path
	ServerList.path = TEMP
	_clear()
	_test_kept()
	_clear()
	_test_limits()
	_clear()
	for test: Callable in [_test_gestures, _test_told, _test_chat, _test_asks]:
		test.call()
		_clear()
	ServerList.path = was


func _clear() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP))


func _game() -> _Game:
	var game := _Game.new()
	game.hidden = Hidden.new(game)
	game.hidden.join()
	return game


func _end(game: _Game) -> void:
	# The module holds the game and the game the module.
	game.hidden.game = null


func _test_kept() -> void:
	var game := _game()
	var h: Hidden = game.hidden
	var told: Array = []
	h.changed.connect(func(id: int) -> void: told.append(id))
	_check(h.list().is_empty() and not h.has(2), "nobody is hidden at first")
	h.hide(3, "Вера")
	h.hide(2, "Боря")
	h.hide(2, "Другой")
	h.hide(0, "Сервер")
	_check(h.list() == [[3, "Вера"], [2, "Боря"]] and h.has(2) and told == [3, 2], "hidden in turn, each once; the server itself is nobody: %s" % [h.list()])
	# The same world later, its server at another address.
	game.link.join_url = "wss://other.example:443"
	h.join()
	_check(h.list() == [[3, "Вера"], [2, "Боря"]], "they stay hidden in the world on the next visit, at another address too")
	game.link.world = "south"
	h.join()
	_check(h.list().is_empty() and not h.has(2), "in another world number 2 is somebody else")
	game.link.world = ""
	h.join()
	h.hide(5, "Гена")
	_check(h.world == game.link.join_url and ServerList.hidden(game.link.join_url) == {5: "Гена"}, "a server that names no world is known by its address")
	game.link.world = "north"
	h.join()
	h.show(3)
	h.show(3)
	_check(h.list() == [[2, "Боря"]] and ServerList.hidden("north") == {2: "Боря"} and told == [3, 2, 5, 3], "shown again, they are kept no more: %s" % [told])
	h.show(2)
	var cfg := ConfigFile.new()
	cfg.load(TEMP)
	_check(not cfg.has_section_key("hidden", "north") and cfg.has_section_key("hidden", game.link.join_url), "a world with nobody hidden leaves the file")
	cfg.set_value("hidden", "junk", [5, ["a", 1], [4, 7], [1, 2, 3]])
	cfg.set_value("hidden", "worse", {4: "text"})
	cfg.save(TEMP)
	_check(ServerList.hidden("junk") == {4: "7"} and ServerList.hidden("worse").is_empty() and ServerList.hidden("").is_empty(), "what does not fit in the file is nobody")
	_end(game)


## The device keeps the last of them: so many players of a world, so many worlds.
func _test_limits() -> void:
	var names := {}
	for i in ServerList.HIDDEN + 3:
		names[i + 1] = "P%d" % (i + 1)
	ServerList.set_hidden("w", names)
	var kept := ServerList.hidden("w")
	_check(kept.size() == ServerList.HIDDEN and not kept.has(3) and kept.has(4) and kept.has(ServerList.HIDDEN + 3), "the last players hidden are kept: %d" % kept.size())
	for i in ServerList.HIDDEN_WORLDS:
		ServerList.set_hidden("w%d" % i, {1: "A"})
	ServerList.set_hidden("w0", {1: "A", 2: "B"})
	ServerList.set_hidden("last", {1: "A"})
	_check(ServerList.hidden("w").is_empty() and ServerList.hidden("w1").is_empty() and ServerList.hidden("w0").size() == 2 and ServerList.hidden("last").size() == 1,
		"and the last worlds")


func _test_gestures() -> void:
	var game := _game()
	var h: Hidden = game.hidden
	h.hide(2, "Боря")
	_check(["wave", "point", "whistle", "bow"].all(func(g: String) -> bool: return h.gesture(2, g) == "" and h.gesture(3, g) == g),
		"a hidden player's gestures at others are not shown, anybody else's are")
	_check(["sit", "sneeze", "think", "play_flute", ""].all(func(g: String) -> bool: return h.gesture(2, g) == g),
		"they sit, sneeze, think and play as ever")
	h.show(2)
	_check(h.gesture(2, "wave") == "wave", "shown again, they wave")
	_end(game)


## What the server tells of a hidden player's words and calls goes nowhere.
func _test_told() -> void:
	var game := _game()
	game.hidden.hide(2, "Боря")
	var mirror := Mirror.new(game)
	for id: int in [2, 3]:
		mirror._on_event(Protocol.HEARD, [id, "Name", "hello", false])
		mirror._on_event(Protocol.HEARD, [id, "Name", "team", true])
		mirror._on_event(Protocol.CALLED, [id, "Name", Vector2i(4, 5), 30.0])
	mirror._on_event(Protocol.HEARD, [0, "[server_name]", "all", false])
	_check(game.hud.heard == [[3, "hello"], [3, "team"], [0, "all"]] and game.others.heard == [[3, "hello"], [0, "all"]],
		"a hidden player is not heard, near or in the team; the others and the server are: %s" % [game.hud.heard])
	_check(game.team.calls == [3], "nor do they call")
	mirror.game = null
	_end(game)


func _test_chat() -> void:
	var game := _game()
	var chat = ChatBox.new(game)
	chat._ready()
	for e: Array in [[2, "Боря"], [3, "Вера"], [2, "Боря"]]:
		chat.hear(e[0], e[1], "привет")
	_check(chat.lines.size() == 3, "lines of the chat")
	game.hidden.hide(2, "Боря")
	_check(chat.lines.size() == 1 and chat.lines[0].id == 3, "those of one just hidden go: %s" % [chat.lines])
	game.hidden.show(2)
	_check(chat.lines.size() == 1, "and do not come back")
	chat.free()
	_end(game)


## The asks of a hidden player wait unseen till their time is up; shown again, those the server still holds are there.
func _test_asks() -> void:
	var game := _game()
	var asks := AskList.new(game)
	asks._ready()
	game.team.invites = [[2, "Боря"], [3, "Вера"]]
	game.team.changed.emit()
	_check(asks.waiting().size() == 2 and asks._asks.size() == 2, "two invitations")
	game.hidden.hide(2, "Боря")
	_check(asks.waiting() == [["team", 3, "Вера"]] and asks._asks.keys() == ["team:3"], "that of one just hidden goes: %s" % [asks._asks.keys()])
	game.team.changed.emit()
	_check(asks._asks.keys() == ["team:3"] and not asks.missed(), "and does not come again, nor is it missed")
	game.hidden.show(2)
	_check(asks.waiting().size() == 2 and asks._asks.has("team:2"), "shown again, it is there")
	asks.free()
	_end(game)
