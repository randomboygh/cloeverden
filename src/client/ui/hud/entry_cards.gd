extends Node
## The cards that wait for their moment over the game, one at a time (the user's pick 2026-12-22): as a player enters a
## world, the controls card on the very first entry (ControlsCard), then whatever else was asked for (a server's
## rules). `ask` puts a card in the line, the lower `order` first; it opens once the player is in the world, the main
## menu gone, with nothing else on the screen for SETTLE seconds (`free_now`). A window, the pause, a sleep or a death
## that comes over the one shown puts it away till the screen is free again; closed by the player it has been read:
## `read` is called and the next one comes.
##
## A card is a Control that covers the HUD, with the signal `closed` and `put_away()` (Callouts).

const Journal := preload("res://src/shared/log/journal.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")

## Seconds the screen stays free before a card opens.
const SETTLE := 0.4
## The orders of the cards known: the controls, a server's rules, the thanks said while the player was away.
const CONTROLS := 0
const SERVER := 10
const THANKS := 20

var hud
## The card shown now and its id; null and "" with none.
var card: Control = null
var shown := ""
var _line: Array[Dictionary] = []
var _free_for := 0.0


func _init(h) -> void:
	hud = h


func _ready() -> void:
	set_process(not _line.is_empty())


## Puts card `id` in the line: `make()` makes it when its turn comes (null: nothing to show after all), `read` is called
## once the player has closed it. One asked for already is not asked twice. `now`: without waiting SETTLE.
func ask(id: String, order: int, make: Callable, read := Callable(), now := false) -> void:
	if waits(id):
		return
	var at := _line.size()
	# One that is shown is not put behind another.
	while at > (1 if card != null else 0) and _line[at - 1].order > order:
		at -= 1
	_line.insert(at, {"id": id, "order": order, "make": make, "read": read})
	_free_for = SETTLE if now else 0.0
	set_process(true)


## Whether card `id` is shown or waits in the line.
func waits(id: String) -> bool:
	return _line.any(func(a: Dictionary) -> bool: return a.id == id)


## Whether a card is shown or waits.
func busy() -> bool:
	return not _line.is_empty()


## Puts the card shown away, still first in the line: what comes over it needs the screen now.
func put_away() -> void:
	if card == null:
		return
	Journal.info("ui", "%s card put away" % shown)
	var c := card
	card = null
	shown = ""
	_free_for = 0.0
	c.put_away()


## Closes the card shown as the player does.
func close() -> void:
	if card != null:
		card.close()


## Whether the player is in the world with nothing over it: no menu, window, sleep, death, photo or benchmark.
func free_now() -> bool:
	var game = hud.game
	var menu = game.get("menu")
	if not game.ready_to_play or not hud.visible or menu != null and (menu.is_open or menu.visible):
		return false
	if game.world_seed == WorldStore.BENCH_SEED or game.benchmark != null and game.benchmark.running:
		return false
	if game.character.is_dead() or game.character.asleep() or hud.photo_on() or hud.sketch_on() or hud.dueling:
		return false
	return not hud.window_open()


func _process(delta: float) -> void:
	if _line.is_empty():
		set_process(false)
		return
	var free := free_now()
	if card != null:
		if not free:
			put_away()
		return
	_free_for = _free_for + delta if free else 0.0
	if _free_for < SETTLE:
		return
	var next: Dictionary = _line[0]
	var c: Control = next.make.call()
	if c == null:
		_line.pop_front()
		return
	card = c
	shown = next.id
	card.closed.connect(_on_closed)
	hud.add_child(card)
	Journal.info("ui", "%s card shown" % shown)


func _on_closed() -> void:
	Journal.info("ui", "%s card closed" % shown)
	card = null
	shown = ""
	_free_for = 0.0
	var was: Dictionary = _line.pop_front()
	if (was.read as Callable).is_valid():
		was.read.call()
