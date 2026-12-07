extends RefCounted
## What a character crafts from (Workshop.stock): its bag and the chests it may open
## near (Placed.chests_near), read and spent as one bag. Materials are counted in all of
## them and taken from the bag first, then from the chests, nearest first; tools are
## only the bag's (`slots`: they wear in the hand that holds them, Tools.held_of).

## The character's bag (Inventory).
var bag
## The chests near, nearest first (Inventory each).
var chests: Array = []
## The bag's slots, for the tools (Tools.holds).
var slots: Array:
	get:
		return bag.slots


func _init(with_bag, with_chests := []) -> void:
	bag = with_bag
	chests = with_chests


## How many of item `id` the bag and the chests hold.
func count(id: String) -> int:
	var n: int = bag.count(id)
	for c in chests:
		n += c.count(id)
	return n


## Takes up to `n` of item `id`, from the bag first, then the chests (Inventory.remove,
## noting the stacks in `took`); returns how many were taken.
func remove(id: String, n: int, took: Variant = null) -> int:
	var got: int = bag.remove(id, n, took)
	for c in chests:
		if got >= n:
			break
		got += c.remove(id, n - got, took)
	return got
