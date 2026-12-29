extends RefCounted
## Keeps the storages near and the bags lying in the bag in the order the panel's switch says (BagSwitches.by), as the
## bag keeps itself, while the bag's tab is on the screen (the owner's ask, 2026-12-27). A storage is sorted as it comes
## near or its tab opens, as the order is turned, and whenever something is put into it or taken out. Of two players at
## one chest with different orders each sorts it once for what came: one only laid out anew by the other stays as it is.

const Protocol := preload("res://src/shared/net/protocol.gd")
const StationSlots := preload("res://src/client/ui/bag/station_slots.gd")
const StoreTypes := preload("res://src/client/ui/bag/store_types.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")

## Something changed that may leave a storage out of order; looked at by `keep`.
var due := true
## The window (InventoryWindow).
var _bag
## What each storage held as it was last sorted (_held_in), by InventoryWindow._fold_key.
var _sorted := {}


func _init(bag) -> void:
	_bag = bag


## Whether storage `e` is kept in order: not a station, nor where things come out made, caught or laid (there is nothing
## to put in order), nor one the land keeps from the player.
func sorts(e: Dictionary) -> bool:
	return not StationSlots.is_station(e) and not StationSlots.is_packed(e) and not StoreTypes.of(e) in StoreTypes.GIVING \
		and _bag.may_take(e)


## Every storage is to be sorted anew: the tab opened, the order turned.
func forget() -> void:
	due = true
	_sorted.clear()


## Sorts those of `stores` that hold something else than when they were last sorted.
func keep(stores: Array) -> void:
	for e: Dictionary in stores:
		if not sorts(e):
			continue
		var key: String = _bag._fold_key(e)
		var now := _held_in(e.items)
		if _sorted.get(key) != now:
			_sorted[key] = now
			_sort(e)
	due = false


## Sorts the window's copy of storage `e` at once, by the rule the server sorts by, and asks the server for the same if
## that moved anything: whatever is asked of a slot next names it as the server has it by then. The chosen stack stays
## chosen where it went.
func _sort(e: Dictionary) -> void:
	var items = e.items
	var was: Array = items.slots.duplicate()
	var picked = was[_bag._at] if _bag.taken_from == items and _bag._at >= 0 and _bag._at < was.size() else null
	var by: String = _bag.switches.by()
	var liked: Array = _bag.game.settings.favourite_list()
	items.set_block_signals(true)
	items.sort(by, 0, liked)
	items.set_block_signals(false)
	if items.slots == was:
		return
	if picked != null:
		var at: int = _bag._find(picked, items.slots, 0)
		_bag._at = at if at >= 0 else items.slots.rfind_custom(func(s: Variant) -> bool: return s != null and s[0] == picked[0])
	var sorted: Array = items.slots.duplicate()
	if e.has("packed"):
		# What it holds is kept in the bag's own slot, which it is filled from.
		_bag.game.character.inventory.close(e.cell, items)
	items.changed.emit()
	_bag._refresh_later()
	_bag.game.net.request(Protocol.SORT, [Placed.key_of(e), by, 0, liked]).then(func(v: Variant) -> void:
		# Refused (walked too far off, say): it lies as the server has it.
		if not v and not e.has("packed") and items.slots == sorted:
			items.slots.assign(was)
			items.changed.emit())


## How many of each thing lie in `items`.
static func _held_in(items) -> Dictionary:
	var out := {}
	for s in items.slots:
		if s != null:
			out[s[0]] = out.get(s[0], 0) + s[1]
	return out
