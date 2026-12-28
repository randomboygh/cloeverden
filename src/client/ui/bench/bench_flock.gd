extends RefCounted
## The benchmark's yard (Benchmark, `flock`; the cases of the novelties): so many animals of the yard, of each breed in
## turn, in rows round the player, theirs and hungry, so a mark stands over each (YardMarks). They live by the yard's
## rules while the case is timed and are taken out of the world after it.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tack := preload("res://src/shared/game/tack.gd")
const WorldActions := preload("res://src/shared/game/world_actions.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## The animals in a row, and the cells from one to the next.
const ROW := 6
const STEP := 3

var _life
var _put := []


## `count` animals round the player of `game`, of the first kind of the yard with all the fields `gives` of its data: a bird
## that `lays`, a beast that has `wool` and `bears_days` (a ewe), one with `milk`, a `patient` one with `wool` (a billy goat), one that `rides`, under a saddle and bags; null where no bundle has one.
static func make(game, count: int, gives: Array = ["lays"]) -> RefCounted:
	var kind := ""
	for id: String in AiRules.SPECIES:
		var spec: Dictionary = AiRules.SPECIES[id]
		if spec.eats > 0.0 and gives.all(func(field: String) -> bool: return true if spec.get(field) else false):
			kind = id
			break
	if kind == "" or game.session == null or game.session.wildlife == null:
		return null
	var out := new()
	out._life = game.session.wildlife
	var yard = game.session.yard
	var looks: int = maxi(1, AiRules.SPECIES[kind].breeds.size())
	var owner: int = WorldActions.owner_id(game.host.player)
	for i in count:
		var at: Vector3 = game.player.position + Vector3((i % ROW - ROW / 2) * STEP + 1, 0.0, (i / ROW - count / ROW / 2) * STEP + 1) * WorldData.CELL
		at.y = out._life.ground(at.x, at.z)
		var a = out._life.release(kind, at, owner, i % looks)
		a.stay = at
		a.food = 0.0
		if AiRules.SPECIES[kind].rides:
			for wears: Array in _tack():
				Tack.put_on(a, wears)
		out._put.append(a)
		yard.tell(a)
	return out


## A saddle and saddlebags, a slot of a bag each.
static func _tack() -> Array:
	var out := []
	for wanted: String in ["saddle", "bags"]:
		for id: String in Items.BY_ID:
			if Tack.kind_of(id) == wanted:
				out.append([id, 1])
				break
	return out


func drop() -> void:
	for a in _put:
		if not a.gone:
			_life._remove(a)
	_put.clear()
