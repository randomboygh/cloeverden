extends RefCounted
## The players this one hid (PersonCard, the tab «Команда»; plan/design/territory-pvp.md, decision 243): their lines of the
## chat, to those near and to the team, the gestures they make at others, their invitations into a team, askings to trade
## and challenges to a duel and their calls «Сюда» are not shown. The player's own game leaves them out: the server knows
## nothing of it and neither does the one hidden, whose asks wait unanswered till their time is up. Their figure, their
## name and their blows show as ever, so hiding one gives nobody an edge in a fight. Kept on this device
## (ServerList.hidden) by the world (`world`), whatever address its server has, and the player's number in it.
## `game` is the Main node.

const ServerList := preload("res://src/client/net/server_list.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")

## Somebody was hidden, or shown again.
signal changed(id: int)

var game
## What the hidden players of the world joined are kept under, "" where nobody else is.
var world := ""
## Player's number -> their name as it was when they were hidden.
var _names := {}


## `g` is the Main node (null in a unit test).
func _init(g = null) -> void:
	game = g


## A server let the player in: those hidden in its world on earlier visits stay so.
func join() -> void:
	var name: String = game.link.map_name()
	world = name if name != "" else game.link.join_url
	_names = ServerList.hidden(world)


func has(id: int) -> bool:
	return _names.has(id)


## Hides player `id` named `name`.
func hide(id: int, name: String) -> void:
	if id != 0 and not has(id):
		_names[id] = name
		_keep(id)


## Shows player `id` again.
func show(id: int) -> void:
	if _names.erase(id):
		_keep(id)


func _keep(id: int) -> void:
	if world != "":
		ServerList.set_hidden(world, _names)
	changed.emit(id)


## The hidden players: [[id, name]…], in the order they were hidden.
func list() -> Array:
	return _names.keys().map(func(id: int) -> Array: return [id, _names[id]])


## Gesture `name` of player `id` as it is shown: "" for one made at others by a hidden player. What the body does for itself
## (sits, sneezes, thinks its way over, plays) shows as ever.
func gesture(id: int, name: String) -> String:
	return "" if has(id) and Gestures.of(name) in Gestures.LIST and Gestures.of(name).get("icon", true) else name


## The entries of `asks` ([[id, name]…]) not from a hidden player.
func seen_of(asks: Array) -> Array:
	return asks if _names.is_empty() else asks.filter(func(e: Array) -> bool: return not has(e[0]))
