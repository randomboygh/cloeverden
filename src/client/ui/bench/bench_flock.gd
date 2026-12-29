extends RefCounted
## The benchmark's beasts (Benchmark, `flock`; the cases of the novelties and of the cave): so many animals, of each kind and
## breed in turn, in rows round the player, theirs and hungry, so a mark stands over each of the yard's (YardMarks). They live by the yard's
## rules while the case is timed and are taken out of the world after it.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## The animals in a row, and the cells from one to the next.
const ROW := 6
const STEP := 3

var _life
var _actions
var _put := []
## What lay on the ground before them (WorldCells.drops): the things by chunk.
var _lay := {}


## `count` animals round the player of `game`: each kind of `of` in turn ("yard": those the player keeps, "wild": those that
## walk the land by themselves, "cave": those of the caves; the grown ones, none that swim), or all of the first kind of the yard with every field `gives` of
## its data (one that `packs` and `draws`: a donkey). One that `rides` goes under a saddle and bags, one that `draws` is put
## to a laden cart; null where no bundle has one.
static func make(game, count: int, gives: Array, of := "") -> RefCounted:
	var kinds: Array = AiRules.SPECIES.keys().filter(func(id: String) -> bool:
		var spec: Dictionary = AiRules.SPECIES[id]
		if of != "" and (id == AiRules.HUMAN or spec.get("swims", false) or not spec.get("grows_to", []).is_empty()):
			return false
		if of == "cave":
			return AiRules.CAVERS.has(id)
		var kept: bool = true if spec.eats > 0.0 or spec.get("brings") else false
		if of == "wild":
			return not kept and not spec.get("flies", false) and not AiRules.CAVERS.has(id)
		return kept and gives.all(func(field: String) -> bool: return true if spec.get(field) else false))
	if of == "":
		kinds = kinds.slice(0, 1)
	if kinds.is_empty() or game.session == null or game.session.wildlife == null:
		return null
	var out := new()
	out._life = game.session.wildlife
	out._actions = game.session.actions
	for key: Vector2i in out._life.world.drops:
		out._lay[key] = out._life.world.drops[key].duplicate()
	var yard = game.session.yard
	var owner: int = WorldActions.owner_id(game.host.player)
	for i in count:
		var kind: String = kinds[i % kinds.size()]
		var looks: int = maxi(1, AiRules.SPECIES[kind].breeds.size())
		var at: Vector3 = game.player.position + Vector3((i % ROW - ROW / 2) * STEP + 1, 0.0, (i / ROW - count / ROW / 2) * STEP + 1) * WorldData.CELL
		at.y = out._life.ground(at.x, at.z)
		var a = out._life.release(kind, at, owner, i / kinds.size() % looks)
		a.stay = at
		a.food = 0.0
		if AiRules.SPECIES[kind].rides:
			for wears: Array in _tack(["saddle", "bags"]):
				Tack.put_on(a, wears)
		elif AiRules.SPECIES[kind].get("draws"):
			for wears: Array in _tack(["cart"]):
				Tack.put_on(a, wears)
				for s in a.bags.slots.size():
					a.bags.slots[s] = wears.duplicate()
		out._put.append(a)
		yard.tell(a)
	return out


## The first item of each of `kinds` (Tack.kind_of), a slot of a bag each.
static func _tack(kinds: Array) -> Array:
	var out := []
	for wanted: String in kinds:
		for id: String in Items.BY_ID:
			if Tack.kind_of(id) == wanted:
				out.append([id, 1])
				break
	return out


## Takes the animals out of the world with all they have on and carry, and what they brought and laid down: one gone in its
## tack leaves that lying (Riding), and the donkeys' carts and loads of carts stood in the picture of every case after
## theirs (0.6.1982: 22 fps where there had been 60).
func drop() -> void:
	for a in _put:
		a.saddle = []
		a.bags = null
		a.carries = ""
		if not a.gone:
			_life._remove(a)
	_put.clear()
	var drops: Dictionary = _life.world.drops
	for key: Vector2i in drops.keys():
		var lay: Array = _lay.get(key, [])
		var had: int = drops[key].size()
		for i in range(had - 1, -1, -1):
			if not lay.any(func(d: Array) -> bool: return is_same(d, drops[key][i])):
				_life.world.take_drop(key, i)
		if drops.get(key, []).size() != had:
			_actions.drops_changed.emit(key)
