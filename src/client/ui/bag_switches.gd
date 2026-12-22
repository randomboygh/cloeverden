extends HBoxContainer
## The switches of the bag's panel, joined as one (the owner's layout, 2026-12-22): what the lock keeps in the bag;
## arranging it by hand; the order it is sorted in; what «в хранилище» under them puts there; the mark of the chosen
## stack's things. Each is a StateButton: a tap turns it on, a hold lists its states by name. They only say how the
## window's buttons work (InventoryWindow): the first four are kept in the settings (Settings.bag_switch), the mark in
## the lists of the favourites and of the things not picked up.

const StateButton := preload("res://src/client/ui/kit/state_button.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const NewsMarks := preload("res://src/client/ui/news_marks.gd")
const ListSight := preload("res://src/client/ui/kit/list_sight.gd")

## Switch `what` was turned: "lock", "manual", "sort", "put" or "mark".
signal turned(what: String)

## What the lock keeps in the bag, as bits: the hotbar row, the favourites.
const LOCK_ROW := 1
const LOCK_LIKED := 2
## What «в хранилище» puts there: the chosen stack, all the bag, each to where its like lies.
enum { PUT_ONE, PUT_ALL, PUT_SPREAD }
## The marks a thing can have.
enum { NO_MARK, LIKED, SKIPPED }
## Each switch's states (StateButton.states): picture, name, tip. The sorting's are made of Inventory.SORTS.
const STATES := {
	"lock": [
		["lock_off", "[lock_off]", "[lock_off_everything_goes]"],
		["lock_row", "[lock_the_first_row]", "[lock_on_the_first_row]"],
		["lock_liked", "[lock_the_favourites]", "[lock_on_the_favourites]"],
		["lock_both", "[lock_the_first_row_and]", "[lock_on_the_first_row_and]"],
	],
	"manual": [
		["swap", "[by_hand_off]", "[by_hand_off_the_bag_sorts]"],
		["swap", "[by_hand_on]", "[by_hand_on_tap_a_thing]"],
	],
	"put": [
		["to_chest", "[put_the_chosen]", "[put_the_chosen_thing_into]"],
		["to_chest_all", "[put_everything]", "[put_everything_the_nearest]"],
		["spread", "[put_each_to_its_like]", "[put_each_where_its_like_lies]"],
	],
	"mark": [
		["favourite_off", "[mark_none]", "[mark_none_tap_to_mark]"],
		["favourite", "[mark_favourite]", "[mark_favourite_first_in]"],
		["no_pickup", "[mark_not_picked_up]", "[mark_not_picked_up_left]", "no_pickup_on"],
	],
}
const SIDE := 30

var game
## Each switch's button.
var buttons := {}
## The item the mark is of, "" for none.
var _marked := ""
## Which of the switches lit as new the player saw (NewsMarks).
var _sight: ListSight


func _init(g, layer: Control) -> void:
	game = g
	add_theme_constant_override("separation", -2)
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for what: String in ["lock", "manual", "sort", "put", "mark"]:
		var states: Array = STATES[what] if what != "sort" else Inventory.SORTS.keys().map(func(by: String) -> Array:
			return ["sort_" + by, Inventory.SORTS[by], Inventory.SORTS[by]])
		# Lit while it is on; the order and what is put away are never off.
		var b := StateButton.new(states, -1 if what in ["sort", "put"] else 0)
		b.custom_minimum_size = Vector2(SIDE, SIDE)
		b.layer = layer
		b.set_meta("news_id", "bag/" + what)
		b.turned.connect(_turn.bind(what))
		add_child(b)
		buttons[what] = b
	_sight = ListSight.new(self)


func _turn(k: int, what: String) -> void:
	NewsMarks.see("bag/" + what)
	if what == "mark":
		_mark(k)
	else:
		game.settings.set_bag_switch(what, k)
	turned.emit(what)


## Marks the things of the chosen stack `k` (NO_MARK, LIKED, SKIPPED) and says so.
func _mark(k: int) -> void:
	var was := mark_of(_marked)
	if _marked == "" or k == was:
		return
	game.settings.set_favourite(_marked, k == LIKED)
	game.settings.set_skip(_marked, k == SKIPPED)
	game.hud.toast(Lang.line(["[picked_up_again]" if was == SKIPPED else "[removed_from_favourites]", "[added_to_favourites]",
		"[not_picked_up_now]"][k], [Items.title(_marked)]))
	game.hud.refresh_counts()


## The mark things of item `id` have; of the two an earlier build could give at once, the one that leaves them lying.
func mark_of(id: String) -> int:
	return SKIPPED if game.settings.skips(id) else LIKED if game.settings.favourite(id) else NO_MARK


## Shows the switches as they are now, the mark of item `id` ("" for none chosen).
func show_now(id: String) -> void:
	_marked = id
	for what: String in buttons:
		var b: StateButton = buttons[what]
		b.set_off(what == "mark" and id == "" or what == "sort" and manual())
		b.show_state(state(what) if what != "mark" else mark_of(id) if id != "" else NO_MARK)
	NewsMarks.paint_page(buttons.values(), "bag", _sight)


## The bag's page is left (another tab, the window closed): what was lit on the screen is seen.
func left() -> void:
	NewsMarks.saw(_sight)


func state(what: String) -> int:
	return game.settings.bag_switch(what)


## Whether the player arranges the bag by hand.
func manual() -> bool:
	return state("manual") == 1


## The way the bag is sorted (a key of Inventory.SORTS).
func by() -> String:
	return Inventory.SORTS.keys()[state("sort")]


## The first slot sorting and putting everything away take: past the hotbar row while it is locked.
func first() -> int:
	return Inventory.HOTBAR if state("lock") & LOCK_ROW else 0


## The ids putting everything away leaves in the bag: the favourites while they are locked.
func kept() -> Array:
	return game.settings.favourite_list() if state("lock") & LOCK_LIKED else []


## What the switches say in words, [picture, words] each, for the panel while nothing is chosen.
func words() -> Array:
	var out := []
	for what: String in ["lock", "sort", "put"]:
		var s: Array = buttons[what].states[state(what)]
		if what == "sort" and manual():
			s = STATES.manual[1]
		out.append(s[1])
	return out
