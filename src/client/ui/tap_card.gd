extends Control
## A card of the UI kit (AskCard) over the finger that tapped something in the world: another player
## (PersonCard), a tame animal (AnimalCard). Kept off the screen's edges and off the controls at the bottom
## (the hotbar, the stick and the buttons: Hud.asks_bottom); where it would cover those at the top (the minimap, the
## buttons: Hud.cards_top) it opens under the finger. It closes by itself after a while, by its buttons or as a
## window opens over it (Hud.close_cards). The parts that say what is on it extend this one. `game` is the Main node;
## the HUD holds it.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const AskCard := preload("res://src/client/ui/kit/ask_card.gd")

## How far over the finger the card's bottom stands, and under it its top where there is no room over it, UI pixels.
const OVER := 12.0
const UNDER := 20.0

var game
var card: AskCard
var _until := 0
## Where the finger tapped, in the HUD's pixels.
var _finger := Vector2.ZERO


func _init(g) -> void:
	game = g


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Shows `card` over `screen_pos` (screen pixels) for `seconds`.
func _open(screen_pos: Vector2, seconds: float) -> void:
	visible = true
	var hud: Control = get_parent()
	_finger = ((screen_pos - hud.position) / hud.scale.x).floor()
	# Its wrapped lines are measured at their width only once laid out: it fits again then.
	card.minimum_size_changed.connect(_fit)
	_fit()
	_until = Time.get_ticks_msec() + int(seconds * 1000.0)
	set_process(true)


## The card as small as its parts, over the finger (or under it, off the controls at the top), off the edges and the
## controls at the bottom.
func _fit() -> void:
	if card == null:
		return
	card.reset_size()
	var hud: Control = get_parent()
	# Drawn smaller where the screen is narrower than it (a large interface on a phone held upright).
	card.scale = Vector2.ONE * Kit.shrink(card.size.x, hud.size.x - 4.0, Kit.up_of(hud))
	var drawn: Vector2 = card.size * card.scale
	var at := Vector2(_finger.x - floorf(drawn.x * 0.5), _finger.y - OVER - drawn.y)
	var bottom: float = hud.asks_bottom() if hud.has_method("asks_bottom") else hud.size.y
	at.x = clampf(at.x, 2.0, hud.size.x - drawn.x - 2.0)
	var top: float = hud.cards_top(at.x, at.x + drawn.x) if hud.has_method("cards_top") else 0.0
	if at.y < top + 2.0 and _finger.y + UNDER + drawn.y + 4.0 <= bottom:
		at.y = _finger.y + UNDER
	at.y = clampf(at.y, 2.0, maxf(2.0, bottom - drawn.y - 4.0))
	position = at


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() >= _until:
		close()


func close() -> void:
	visible = false
	set_process(false)


func _clear() -> void:
	if card != null:
		remove_child(card)
		card.queue_free()
		card = null


## An action across the card: `text`, doing `action` and closing it.
func _button(text: String, action: Callable) -> Button:
	return card.action(text, func() -> void:
		action.call()
		close())
