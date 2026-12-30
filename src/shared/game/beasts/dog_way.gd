extends "res://src/shared/game/beasts/cat_way.gd"
## The way of a dog to its owner (WildlifeDog._round_to) round a fence or a wall, by a gate or a door standing open. It is
## looked for from the dog outwards, not from its end as the others are: shut in a yard it is known in a moment that there is none.


## Where the owner stood as it was looked for.
var leads: Vector3:
	get:
		return _prey

var _from := Vector3.ZERO


func _begin(from: Vector3) -> void:
	state = LOOKING
	_path.clear()
	_floors.clear()
	_goal = _stands_on(_prey)
	_then = -1
	_least = 0
	# Up against the fence it may stand in the fence's own cell: from there the way would lead through it.
	var start := _stands_on(from)
	_cost[start] = 0
	_floors[start] = from.y
	_from = _middle(start)
	_put(start, _ahead(start))


func _found(c: Vector2i) -> void:
	state = OPEN
	_path = _chain(c)
	_path.reverse()
	# Off the fence into the cell it was looked for from, before the next.
	_path.push_front(_from)
	_path.append(_prey)
	_at = 0
	_forget()


func _shut() -> void:
	state = SHUT
	_forget()
