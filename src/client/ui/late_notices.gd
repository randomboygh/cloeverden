extends Node
## What is told in the list of notices (Hud.toast, LevelUp, the parts of a card) before the game is seen, kept for when it
## is. The world still loads behind the menu's painted land as the server tells what the queue made while the player was
## away (AwayWork), the levels this raised and the cards it brought parts of: told at once it all came and went unseen.
## It waits here till the loading screen fades and the player has read the card of the entry (EntryCards), if there is
## one; then as much comes at once as the list holds (Hud.MAX_TOASTS) and the rest as that goes, the lines before the
## notices, for these come of what the lines tell.

## How much waits at the most: over it the first line gives way.
const MOST := 9

var hud
## What waits: [the callable that puts it into the list, whether it is a line].
var _waiting: Array[Array] = []


func _init(h) -> void:
	hud = h


func _ready() -> void:
	set_process(false)


## Whether the world still loads behind the menu's painted land (MainMenu): nothing told now is seen.
func loading() -> bool:
	var menu = hud.game.get("menu")
	return menu != null and hud.game.world_started and menu.hides_world()


## Calls `put`, which puts a line (`line`) or a notice into the list: now, or once the game is seen.
func tell(put: Callable, line := false) -> void:
	if not loading():
		put.call()
		return
	var at := _waiting.size()
	while line and at > 0 and not _waiting[at - 1][1]:
		at -= 1
	_waiting.insert(at, [put, line])
	if _waiting.size() > MOST:
		_waiting.pop_front()
	set_process(true)


func _process(_delta: float) -> void:
	if loading() or hud.cards.busy():
		return
	while not _waiting.is_empty() and hud.toasts.shown().size() < hud.MAX_TOASTS:
		(_waiting.pop_front()[0] as Callable).call()
	set_process(not _waiting.is_empty())
