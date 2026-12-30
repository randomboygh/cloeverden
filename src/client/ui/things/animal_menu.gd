extends "res://src/client/ui/kit/hold_menu.gd"
## The menu of a tame animal a finger was held on (the user's pick of 2026-12-29), by the finger (HoldMenu): its picture, its
## name and whether it stays or follows; first, amber, what a tap on it does, the same as the action button by it
## (Controls.tame_main): fed, milked or shorn with what the hand holds, got on, stroked, called or left; then the rest of what
## may be asked of it (AnimalCard.asks), the whistle for all of the player's animals near, and «Подробнее»: its card with its
## hearts, its bars, its parents and its name's pencil (AnimalCard).

const AnimalCard := preload("res://src/client/ui/things/animal_card.gd")
const Bonds := preload("res://src/shared/game/beasts/bonds.gd")

const ICONS := {"hand": "act_take", "stroke": "m_heart", "stay": "pin", "follow": "walk_to", "search": "m_search", "drive": "m_drive", "take": "take",
	"mount": "m_ride", "off": "m_off", "open": "chest", "unsaddle": "m_off"}

## The animal whose menu it is (RemoteWildlife.Animal), null while closed; the one of the menu closed last.
var animal = null
var _was = null
var _card: AnimalCard


## `card` is the card «Подробнее» opens.
func _init(g, card: AnimalCard) -> void:
	super(g)
	_card = card


## Opens the menu of tame animal `a` at `screen_pos` (screen pixels), the finger `finger` still down on it (-1 none).
func show_animal(a, screen_pos: Vector2, finger := -1) -> void:
	animal = a
	_at = screen_pos
	open_menu(screen_pos, finger)

var _at := Vector2.ZERO


func close() -> void:
	super()
	if animal != null:
		_was = animal
	animal = null


func stands() -> bool:
	return animal != null and not animal.gone


func head() -> Array:
	var picture: Variant = AnimalCard.picture_of(animal)
	return [picture if picture != null else "paw", Bonds.called(animal), " · ".join(AnimalCard.facts(animal, game.land.mine(animal.owner)))]


func rows() -> Array:
	var out := []
	var tap: Array = game.controls.tame_main(animal)
	if not tap.is_empty():
		out.append({"id": tap[0], "icon": ICONS[tap[0]], "text": tap[1], "main": true})
	for ask: Array in _card.asks(animal):
		if tap.is_empty() or ask[0] != tap[0]:
			out.append({"id": ask[0], "icon": ICONS[ask[0]], "text": ask[1], "off": not ask[2]})
	var all: String = _card.whistled(animal)
	if all != "":
		out.append({"id": "whistle", "icon": "m_whistle", "text": all})
	out.append({"id": "more", "icon": "paw", "text": "[details]"})
	return out


func act(what: String) -> void:
	var a = _was
	if a == null or a.gone:
		return
	match what:
		"off":
			game.horseback.off()
		"open":
			game.hud.open_store(a.store)
		"whistle":
			game.hud.make_gesture("whistle")
		"more":
			_card.show_animal(a, _at)
		_:
			game.controls.tend(a, what)
