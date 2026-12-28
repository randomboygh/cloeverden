extends RefCounted
## What a character crafts from (Workshop.stock): its bag and the chests it may open
## near (Placed.chests_near), read and spent as one bag. Materials are counted in all of
## them and taken from the bag first, then from the chests, nearest first; tools are
## only the bag's (`slots`: they wear in the hand that holds them, Tools.held_of). The build
## mode builds its blueprint's blocks from one too (Plans.stock_of), and a fire is lit and fed
## from one (Placed.light, feed).

const Inventory := preload("res://src/shared/game/player/inventory.gd")

## How far from the character the chests it takes from may stand, in world units (ten cells): all that is done with a chest
## is done from there: crafting from it, opening it, laying things in, seeing it in the bag (WorldActions.STORE_REACH;
## the user's pick of 2026-12-28).
const REACH := 5.0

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


## What character `who` takes from now: its bag and the chests near it may open, of the things
## placed `placed` (Placed; null: the bag alone).
static func of(who, placed):
	return new(who.inventory, placed.chests_near(who.position + Vector3(0.0, 0.5, 0.0), REACH, who) if placed != null else [])


## How many of item `id` the bag and the chests hold (`which` stacks, Inventory.count).
func count(id: String, which := Inventory.ANY) -> int:
	var n: int = bag.count(id, which)
	for c in chests:
		n += c.count(id, which)
	return n


## Takes up to `n` of item `id`, from the bag first, then the chests (Inventory.remove, noting the stacks in `took`), the
## fine finds of all of them (Specimens) only after everything else; returns how many were taken.
func remove(id: String, n: int, took: Variant = null) -> int:
	var got := 0
	for which: int in [Inventory.PLAIN, Inventory.FINE]:
		for b in [bag] + chests:
			if got < n:
				got += b.remove(id, n - got, took, which)
	return got
