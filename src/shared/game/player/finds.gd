extends RefCounted
## What a character finds now and then, without the long unlucky runs (decision 240): flint in the earth, a lodestone
## in the rock, the seeds of wild plants and felled trees, what a pan washes out. A plain roll at every try leaves one
## digger in a hundred waiting four or five averages. So the character remembers how much is left until the next find
## of each thing (`left`, in averages): a try takes its chance off the number, at zero the thing is found and a new
## number is drawn, from none to MOST averages. The average stays what the chance says and no wait is longer than MOST
## averages, yet when the next one comes is still not known. The chance may differ from try to try (a skill, the
## river's height over the sea, another material with the same find): each takes off what it is worth, and the number
## goes with the thing, not with its source. A try where the thing cannot come (`found.lands`, `found.below`) is none.
## Kept in the player's record (ServerStore, single player's save), never told the client; a record without a number
## draws it at the first try.
##
## Rolled as ever: bites and hunting, treasure, illnesses, the insect net, a skill's extra piece, a plant's own yield.

const Dice := preload("res://src/shared/game/dice.gd")
const Items := preload("res://src/shared/content/items.gd")

## The longest wait for a find, in averages: at a chance of 0.01 it comes with the 200th try at the latest.
const MOST := 2.0
## A number this small is none: a chance taken off many times leaves a crumb of rounding.
const CRUMB := 0.000001

## How many averages are left until the next find, by the item's id.
var left := {}


## A try that finds item `id` with chance `p`: whether it is found.
func found(id: String, p: float) -> bool:
	if p <= 0.0:
		return false
	if p >= 1.0:
		return true
	if not left.has(id):
		# The lesser of two draws: what is left of a wait at a moment picked at random. Begun with a whole wait,
		# every character would stay a third of a find short of the average for good.
		left[id] = minf(Dice.between(0.0, MOST), Dice.between(0.0, MOST))
	left[id] -= p
	if left[id] > CRUMB:
		return false
	# What this try took past zero counts towards the next find, or finds would come rarer than `p`.
	left[id] += Dice.between(0.0, MOST)
	return true


## The find of `id` just made was lost, with no room for it: the next try finds it.
func lost(id: String) -> void:
	left[id] = 0.0


func to_dict() -> Dictionary:
	var out := {}
	for id: String in left:
		out[id] = snappedf(left[id], 0.0001)
	return out


func from_dict(d: Dictionary) -> void:
	left.clear()
	for k: Variant in d:
		var id := Items.canon(str(k))
		if Items.has(id) and (d[k] is float or d[k] is int):
			left[id] = clampf(float(d[k]), -1.0, MOST)
