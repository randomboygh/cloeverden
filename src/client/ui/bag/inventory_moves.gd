extends "res://src/client/ui/bag/inventory_stores.gd"
## The bag window's part (InventoryWindow) with what is done to a stack: tapped, dragged, sorted, thrown away, put on,
## cast or launched, its page of the book opened.

const WorldData := preload("res://src/shared/world/world_data.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const SkyLanterns := preload("res://src/shared/game/placed/sky_lanterns.gd")
const OwnTreasure := preload("res://src/shared/game/placed/own_treasure.gd")
const WearList := preload("res://src/client/ui/bag/wear_list.gd")
const OutfitList := preload("res://src/client/ui/bag/outfit_list.gd")
const OutfitPanel := preload("res://src/client/ui/bag/outfit_panel.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
## The buzz of a stack taken up by the finger, ms.
const LIFT_BUZZ_MS := 14

## The skill or the state of the character the panel tells about (PersonPanel.asked), "" for none, and what it tells
## (PersonPanel.hint).
var _told := ""
var _hint := {}
var slots := []
## «Взять» into the hand in use, «Съесть» for food, «Поставить» for what is set down,
## «Посадить» for a bush.
var _use: Button
## When the launch button last looked for water (msec; -1: it is not the launch button now).
var _launch_look := -1
## The vessel the «launch» button is lit for (its hull must fit on the water near).
var _launch_item := ""
## The entries of chests for the bags and chests lying in the bag, by slot: the item,
## the bag opened from it (Inventory.open), the slot as `cell` (how requests name it).
var _packed := {}
var _packed_dirty := true
## The bag changed since it was last put in order, or never was (_keep_order).
var _order_due := true
## The asks to sort the bag the server has not answered yet (sort_bag), and the chosen stack of the bag as the window last
## showed it, to be found again when what the server tells moves it (_tidy).
var _sorts := 0
var _picked = null


## How many «Бросить» held offers to throw away: one, half and all of the chosen stack.
func _drop_counts() -> Array:
	var n: int = taken_from.slots[_at][1] if taken_from != null and taken_from.slots[_at] != null else 0
	return [1, n / 2, n] if n > 3 else [1, n] if n > 1 else [n] if n == 1 else []


func _drop_rows() -> Array:
	var counts := _drop_counts()
	return counts.map(func(n: int) -> Array:
		return [UiStyle.icon("drop_all" if n == counts[-1] else "drop_one"), Lang.f("[drop_n]", [n])])


## Throws `n` of the chosen stack away, as many as it has.
func _throw(n: int) -> void:
	game.net.request(Protocol.THROW, [_at, n])


## The slot of bag `inv` with the next thing to wear in body slot `k`: the first after
## slot `from` (where what was worn before came off, see _wear_from) that is another
## thing, -1 past the last (take off then). Nothing worn: the first, the bag with the
## most slots for the back.
static func _next_wear(inv, k: String, from := -1) -> int:
	if inv.gear.get(k, "") == "":
		return _to_wear(inv, k)
	var worn: String = inv.gear.get(k, "")
	for i in range(from + 1, inv.base if k == "back" else inv.slots.size()):
		var s = inv.slots[i]
		if s != null and Items.wear_on(s[0]) == k and s[0] != worn:
			return i
	return -1


## The slot of bag `inv` with a thing worn in body slot `k`, the bag with the most slots
## for the back; -1 for none.
static func _to_wear(inv, k: String) -> int:
	var best := -1
	for i in inv.slots.size():
		if WearList.goes(inv, i, k) and (best < 0 or Items.worn_slots(inv.slots[i][0]) > Items.worn_slots(inv.slots[best][0])):
			best = i
	return best


## The wide button with a slot of the figure chosen: takes off what is worn there, or
## empties the hand.
func _use_worn() -> void:
	if _worn.begins_with("hand"):
		game.controls.put_in_hand("", int(_worn.right(1)))
	else:
		game.net.request(Protocol.TAKE_OFF, [_worn])
		let_go()
	refresh()


## The name pressed: opens the card in «Книга знаний» of the thing chosen, or of what is worn or held in the slot of the figure
## chosen; a collectible card, which has none there, itself; with nothing chosen the book's list with the bag's search that
## found nothing.
func _ask_book() -> void:
	if _told != "":
		if not _hint.page.is_empty():
			game.hud.open_book_at(_hint.page[0], _hint.page[1])
		return
	if _worn != "":
		game.hud.open_book_at("item", _worn_item())
		return
	if taken_from == null:
		# What is typed next goes into the book's field, not into the one under it.
		_search.release_focus()
		game.hud.look_in_book(_search.text)
		return
	var chest := chests.find_custom(func(e: Dictionary) -> bool: return is_same(e.items, taken_from))
	if chest < 0 and taken_from != game.character.inventory:
		if taken_from == pot.bag:
			_book(_at, StationPot.PLACE)
		return
	var id := _named()
	if id != "" and not CardThings.is_card(id):
		# (One of a collection too, with «?» till that page was read: its own card on the whole screen is in the menu of a hold.)
		game.hud.open_book_at("item", id)
	else:
		_book(_at, chest)


## «Страница в книге» of the menu of slot `i` of the bag (`chest` -1) or of a chest: the card of the thing there in «Книга знаний», a
## collectible card itself and that of a thing of a collection on the whole screen.
func _book(i: int, chest: int) -> void:
	if chest >= chests.size():
		return
	if chest == StationPot.PLACE:
		if pot.bag.slots[i] != null:
			game.hud.open_book_at("item", pot.bag.slots[i][0])
		return
	var inv = game.character.inventory if chest < 0 else chests[chest].get("items")
	if inv == null or i >= inv.slots.size() or inv.slots[i] == null:
		return
	var home := Kit.place_of.bind(slots[i] if chest < 0 else chest_grids[chest].cells[i])
	if CardThings.is_card(inv.slots[i][0]):
		game.hud.show_card_of(Inventory.text_of(inv.slots[i]), home)
		return
	if not game.hud.show_find(inv.slots[i][0], Inventory.text_of(inv.slots[i]), home):
		game.hud.open_book_at("item", inv.slots[i][0])


## A tap on slot `i` of the bag (`chest` -1) or of chest `chest` of chests: picks it, or
## lets the chosen one go. A chest tapped is the one the chest buttons work on. What else can
## be done with a stack is in the menu of a hold (_open_menu).
func tap_slot(i: int, chest := -1) -> void:
	if not drag.take_tap():
		return
	if chest >= chests.size():
		return
	if chest >= 0:
		_show_chest(chests[chest])
	var to = pot.bag if chest == StationPot.PLACE else game.character.inventory if chest < 0 else chests[chest].get("items")
	if to == null:
		return
	var bowls: bool = to == pot.bag and i == StationPot.RESULT or taken_from == pot.bag and _at == StationPot.RESULT
	if switches.manual() and taken_from != null and not (taken_from == to and _at == i) and not bowls:
		_put(taken_from, _at, to, i)
		return
	var again: bool = taken_from == to and _at == i
	let_go()
	if not again and to.slots[i] != null:
		taken_from = to
		_at = i
	refresh()


## Chooses slot `i` of the character's bag as a tap does (the autopilot points at what it takes, PilotShow); false when it is chosen.
func point_at(i: int) -> bool:
	var inv = game.character.inventory
	if taken_from == inv and _at == i or i < 0 or i >= inv.slots.size() or inv.slots[i] == null:
		return false
	let_go()
	taken_from = inv
	_at = i
	refresh()
	return true


## Every cell of the list: the bag's, then each chest's.
func _all_cells() -> Array:
	var all := slots.duplicate()
	for g: Dictionary in chest_grids:
		all.append_array(g.cells)
	return all + pot.cells


## Where cell `cell` of the list is: [its bag or chest's items, the slot, the chest's place
## in chests or -1 for the bag], empty for no cell of the list.
func _cell_place(cell: Control) -> Array:
	var i := slots.find(cell)
	if i >= 0:
		return [game.character.inventory, i, -1]
	for k in chest_grids.size():
		i = chest_grids[k].cells.find(cell)
		if i >= 0 and k < chests.size():
			return [chests[k].get("items"), i, k]
	i = pot.cells.find(cell)
	# (The bowls come out of the pot only cooked.)
	return [pot.bag, i, StationPot.PLACE] if i >= 0 and i < StationPot.RESULT else []


## A stack taken up by the finger (SlotDrag): it is the chosen one while carried.
func _drag_lifted(cell: Control) -> void:
	var at := _cell_place(cell)
	if at.is_empty() or at[0] == null:
		return
	let_go()
	taken_from = at[0]
	_at = at[1]
	if at[2] >= 0:
		_show_chest(chests[at[2]])
	# A short buzz: the stack is in the finger now.
	Vibration.buzz(game, LIFT_BUZZ_MS)
	refresh()


## The hotbar's slots and hands a carried stack may be let go on: those shown and not
## under the window (a window at the bottom over the hotbar hides it).
func _bar_cells() -> Array:
	var out := []
	if game.hud == null or not game.hud.has_method("drop_cells"):
		return out
	var xf := panel.get_global_transform_with_canvas()
	var mine := Rect2(xf.origin, panel.size * xf.get_scale())
	for c: Control in game.hud.drop_cells():
		var cxf := c.get_global_transform_with_canvas()
		if not mine.intersects(Rect2(cxf.origin, c.size * cxf.get_scale())):
			out.append(c)
	return out


## A carried stack let go on cell `to`: there it goes;
## on a slot of the hotbar into that slot of the bag; on a hand into that hand (from a
## chest moved into the bag first).
func _drag_dropped(from: Control, to: Control) -> void:
	var a := _cell_place(from)
	if not a.is_empty() and a[0] != null and _bar_cells().has(to):
		_drop_on_bar(a[0], a[1], to)
		return
	var b := _cell_place(to)
	if a.is_empty() or b.is_empty() or a[0] == null or b[0] == null:
		let_go()
		refresh()
		return
	if b[2] >= 0:
		_show_chest(chests[b[2]])
	_put(a[0], a[1], b[0], b[1])


## The stack at slot `at` of `from` let go on cell `cell` of the hotbar: a hand takes it
## (Controls.put_in_hand), a slot of the bag's first row gets it.
func _drop_on_bar(from, at: int, cell: Control) -> void:
	if from == pot.bag:
		pot.take(at)
		let_go()
		refresh()
		return
	var inv = game.character.inventory
	var hand: int = game.hud.hand_of(cell)
	if hand < 0:
		var i: int = game.hud.slot_of(cell)
		if i >= 0:
			_put(from, at, inv, i)
		return
	var s = from.slots[at] if at < from.slots.size() else null
	let_go()
	if s == null:
		refresh()
		return
	var id: String = s[0]
	if from == inv:
		game.controls.put_in_hand(id, hand)
		return
	# From a chest: into the bag, then into the hand. Of work taken back unfinished the server says itself (StationLoads).
	var work: bool = from.works.has(at)
	game.net.request(Protocol.BAG_MOVE, [_where(from), at, null]).then(func(v: Variant) -> void:
		if v is int and v == 0:
			if not work:
				game.character.nag("chest", "[no_room_in_the_bag]")
		else:
			game.controls.put_in_hand(id, hand)
		refresh())


## Keeps the bag in order while its slots are on the screen, whatever changed it: a thing made, picked up or taken out of
## a chest, the order itself (the user, 2026-12-25). What came with the window shut or under another tab is put in its
## place as the bag's tab shows. Not while the player arranges the bag by hand or has turned the sorting off, and nothing
## moves under their finger (_held): refresh_state looks again.
func _keep_order() -> void:
	if _order_due and visible and _bag_page.visible and switches.sorts() and not _held():
		sort_bag()
		_order_due = false


## Puts the bag in the order its switch says (past the hotbar row while it is locked), the favourites' stacks first.
func sort_bag() -> void:
	var inv = game.character.inventory
	if taken_from == inv and (_at >= inv.slots.size() or inv.slots[_at] == null):
		let_go()
	_picked = inv.slots[_at] if taken_from == inv else null
	_ask_order()


## The window's copy of the bag is sorted at once, by the rule the server sorts the bag itself by, and the server is asked
## for it whenever that moved something: whatever is asked of a slot next names it as the server has it by then.
func _ask_order() -> void:
	if _tidy():
		_sorts += 1
		game.net.request(Protocol.SORT, [null, switches.by(), switches.first(), game.settings.favourite_list()]).then(
			func(_v: Variant) -> void: _sorts -= 1)


## Sorts the window's copy of the bag; whether anything moved. The chosen stack stays chosen where it went: one just like
## it, else (others topped it up, or it them) the last of its item. A bag lying in the bag keeps its entry of _packed, so
## it stays chosen, folded and under its strip.
func _tidy() -> bool:
	var inv = game.character.inventory
	var from := switches.first()
	var was: Array = inv.slots.duplicate()
	# It is told once, with all that names its slots here moved along.
	inv.set_block_signals(true)
	inv.sort(switches.by(), from, game.settings.favourite_list())
	inv.set_block_signals(false)
	if taken_from == inv and _picked != null and _at >= from:
		_at = _find(_picked, inv.slots, from)
		if _at < 0:
			_at = inv.slots.rfind_custom(func(s: Variant) -> bool: return s != null and s[0] == _picked[0])
		if _at < from:
			let_go()
		else:
			_picked = inv.slots[_at]
	if inv.slots == was:
		return false
	var packed := {}
	for k: int in _packed:
		var at := _find(was[k], inv.slots, from) if k < was.size() and was[k] != null else -1
		if at >= 0:
			_packed[k].cell = at
			packed[at] = _packed[k]
	_packed = packed
	inv.changed.emit()
	return true


## Where stack `s` lies in `slots`: the very one, else one just like it from slot `from` on; -1 for none.
static func _find(s: Array, slots: Array, from: int) -> int:
	var at := slots.find_custom(func(t: Variant) -> bool: return is_same(t, s))
	return at if at >= 0 else slots.find(s, from)


## The chosen stack is gone for good: the second tap on «Уничтожить».
func destroy_chosen() -> void:
	if taken_from != null:
		game.net.request(Protocol.BAG_DESTROY, [_where(taken_from), _at]).then(_destroyed)
	let_go()
	refresh()


## Stack `taken` (as Inventory.take_slot gave it) is gone: the bin's toast.
func _destroyed(taken: Variant) -> void:
	if taken is Array and taken.size() >= 2:
		game.hud.toast(Lang.line("[destroyed]", [Items.title(taken[0]), taken[1]]))
	refresh()


func _bag_changed() -> void:
	_packed_dirty = true
	_order_due = true
	# Told with a sort asked and not answered yet: before the server did it, or with something come right behind it. It is
	# sorted here at once, as its slots are named from then on; but not once the player has laid a stack by hand.
	if _sorts > 0 and switches.sorts():
		_ask_order()


## A raft or a boat goes on the water near, and only where there is some: the button
## «launch» is lit or not by that now.
func _check_launch() -> void:
	if SeaPost.casts(_launch_item):
		var at: Vector3 = game.character.position
		_use.disabled = not SeaPost.by_sea(game.world, floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
	else:
		_use.disabled = game.character.vessel != 0 or game.actions.launch_near(game.character, _launch_item).is_empty()
	_launch_look = Time.get_ticks_msec()


## How long the map of a chest buried is waited for in the bag (_buried).
const MAP_WAIT_MS := 2000


## Whether slot `i` of the bag holds a little chest to bury with things in it (OwnTreasure).
func _buries(i: int) -> bool:
	var inv = game.character.inventory
	if taken_from != inv or i < 0 or i >= inv.slots.size() or inv.slots[i] == null or not OwnTreasure.buries(inv.slots[i][0]):
		return false
	var inside: Variant = inv.contents(i)
	return inside is Dictionary and inside.get("slots", []).any(func(t: Variant) -> bool: return t is Array and not t.is_empty())


## Buries the little chest in slot `i` under the player: the server says why it may not; when it may, the bag is shut,
## the player is seen digging and the map opens for its hint.
func _bury(i: int) -> void:
	if OwnTreasure.why_not(game.character, i, game.world) == "":
		close()
	game.net.request(Protocol.BURY, [i]).then(_buried.bind(i))


## The server buried the chest of slot `i` (`done`: what the hands did): its map opens once the bag has it, which a
## server far away may tell a little after its answer.
func _buried(done: Variant, i: int) -> void:
	if not game.controls.take_on(done):
		return
	var inv = game.character.inventory
	var until := Time.get_ticks_msec() + MAP_WAIT_MS
	while Time.get_ticks_msec() < until:
		var s = inv.slots[i]
		if s != null and OwnTreasure.is_map(s[0]):
			game.hud.open_treasure_map(inv, i)
			return
		await get_tree().process_frame


## Throws the bottle in slot `i` into the sea (SeaPost.cast): the server says why it may not go; when it may, the
## bag is shut and, once the server has taken it, the player is seen throwing it (_threw).
func _cast(i: int) -> void:
	var inv = game.character.inventory
	# Looked at before asking: the bag may change at once (a local game).
	var goes: bool = SeaPost.why_not(inv.slots[i], inv.contents(i)) == ""
	var sealed: String = Items.get_item(inv.slots[i][0]).casts_to if inv.slots[i] != null else ""
	var from: Vector3 = game.character.position
	var spot = SeaPost.lands(game.world, floori(from.x / WorldData.CELL), floori(from.z / WorldData.CELL),
		Vector2(game.controls.step()))
	var asked = game.net.request(Protocol.SEA_CAST, [i])
	if not goes or spot == null:
		return
	close()
	asked.then(_threw.bind(Vector3(spot.x + 0.5, 0.0, spot.y + 0.5) * WorldData.CELL, Items.get_item(sealed).id))


## Lets go the sky lantern in slot `i` with the note in it (SkyLanterns): the server says why it may not go; when it may,
## the bag is shut, so that it is seen.
func _let_go_lantern(i: int) -> void:
	var inv = game.character.inventory
	if SkyLanterns.why_not(game.character, inv.slots[i], inv.contents(i), game.world) == "":
		close()
	game.net.request(Protocol.SKY_LANTERN, [i])


## The server took the bottle thrown (`went`): the player turns to the water and throws it to `to` (Props.cast), the
## hands at nothing else meanwhile.
func _threw(went: Variant, to: Vector3, kind: String) -> void:
	if went is bool and went:
		game.controls.cooldown = game.props.CAST_SWING
		game.props.cast(game.player, to, kind)
