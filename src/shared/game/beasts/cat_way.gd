extends "res://src/shared/game/beasts/way_in.gd"
## The way of a house cat (WildlifeCats) to its fire, its bed or its owner over the ground it walks: in under a roof and round
## what stands in the way; no fence and no door stops it (WildlifeCats._floor_for). Looked for a few cells a tick, as a beast's
## way in is. SHUT or LOST: there is none, and it stays where it is.

var _animal


func _init(wildlife, animal, to: Vector3) -> void:
	_animal = animal
	super(wildlife, {}, animal.pos, to)


## Whether it leads to `at`.
func leads_to(at: Vector3) -> bool:
	return _prey.distance_to(at) < THERE


func _level(c: Vector2i, from: float) -> float:
	return _wildlife.stands(_animal, (c.x + 0.5) * CELL, (c.y + 0.5) * CELL, from)
