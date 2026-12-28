extends Node
## What the player sees of a thing of a collection as they get it (Knowledge.find, told by the server; docs/systems/cards.md
## «Collections»). One whose card is new to them, the first of its kind or of a richer grade than any before, comes as that
## card over the whole screen (Hud.show_specimen); any other fine one is told of in the list of notices, its small card
## beside the words (Hud.find_note); an ordinary one says nothing.
## The show waits till the player is in the world with nothing over it (EntryCards.free_now), till the thing is seen to come
## into the hand, and a while after a blow they took. Several go one after another. As it comes by itself, presses do nothing
## in its first moments (CardViewer.guard), and where the world does not stand still behind it a blow puts it away.

const Specimens := preload("res://src/shared/game/player/specimens.gd")

## Seconds from when a thing was got to its show, and from the last blow that took HURT of the health or more.
const AFTER := 0.5
const AFTER_BLOW := 4.0
const HURT := 1.0
## No more shows wait than so many: of the rest the poorest is only told of.
const MOST := 3
## Seconds in which a press on a show that has just come does nothing.
const GUARD := 0.8

## Whether shows are given. Not in the game of a test or a tool (Main.skip_setup) nor of a bot, where nobody puts the card
## away: there a new one is told of as any other.
var on := true

var _game
## The finds still to be shown: [item id, size] each.
var _due: Array[Array] = []
var _wait := 0.0
var _health := 0.0
## The card shown (CardViewer), null for none.
var _shown = null


func _init(game) -> void:
	_game = game
	on = not game.skip_setup


func _ready() -> void:
	set_process(false)
	if _game.workshop != null:
		_game.workshop.knowledge.find.connect(_on_find)


## Thing `id` of size `size` (0: not measured) was got; `new`: its card is one more to be seen.
func _on_find(id: String, size: int, new: bool) -> void:
	if not new or not on or _game.bot != null:
		_tell(id, size)
		return
	_due.append([id, size])
	if _due.size() > MOST:
		var poorest: Array = _due[0]
		for f in _due:
			if Specimens.grade(f[0], f[1]) < Specimens.grade(poorest[0], poorest[1]):
				poorest = f
		_due.erase(poorest)
		_tell(poorest[0], poorest[1])
	_wait = maxf(_wait, AFTER)
	_health = _game.character.vitals.health
	set_process(true)


func _tell(id: String, size: int) -> void:
	if Specimens.grade(id, size) > 0:
		_game.hud.when_seen(_game.hud.find_note.bind(id, size))


func _process(delta: float) -> void:
	if _game.character.is_dead():
		_due.clear()
	var open: bool = is_instance_valid(_shown) and not _shown.leaving()
	if _due.is_empty() and not open:
		_shown = null
		set_process(false)
		return
	_wait -= delta
	var health: float = _game.character.vitals.health
	if health <= _health - HURT:
		_wait = AFTER_BLOW
		if open:
			_shown.close()
	_health = health
	var hud = _game.hud
	if _due.is_empty() or _wait > 0.0 or hud.card_window != null or hud.cards.busy() or not hud.cards.free_now():
		return
	var f: Array = _due.pop_front()
	_shown = hud.show_specimen(f[0], Specimens.grade(f[0], f[1]), Specimens.told(f[0], f[1]) if f[1] > 0 else "", 1, hud.place_in_bag.bind(f[0]))
	_shown.guard = GUARD
