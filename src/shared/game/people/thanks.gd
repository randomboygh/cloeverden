extends RefCounted
## «Спасибо» for what another player built (decision 401, queue 2аг item 2; docs/systems/territory/thanks.md): one who uses a
## thing somebody set down, a bench, a box for travellers, a bridge's railing, thanks its builder by a button of the thing's
## card (ThingMenu, Protocol.THANK). The builder is told at once, or as they next come into the world (`view`, Protocol.THANKS),
## till their game says it showed it (`read`). It gives nothing but the word, so there is nothing to gain by it: one player
## thanks another once for what stands within NEAR cells. A thing knows who set it down (`by`), a block does not, so a bridge
## is thanked for by what stands on it (`on_bridge`). Saved with the world in single player too, which may be let to guests.

const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")

## How far under a deck its water is looked for, in cells.
const OVER_WATER := 8
## Within this many cells, along x and z, all that one player built is thanked for once by another.
const NEAR := 16
## The thanks kept for one builder and in the whole world; the oldest go first.
const KEPT := 50
const MOST := 2000
## Letters of a name and of an item's id a save may give.
const WORDS := 64

## Player `id` was thanked, or thanked, or has read theirs: a THANKS is due.
signal changed(ids: Array)

## The thanks said, the oldest first: {"n" (its number, growing), "from", "name" (who thanked), "to" (whose thing it is),
## "item", "bridge" (it stood on one), "cell", "new" (not shown to the builder yet)}.
var given: Array[Dictionary] = []
## Builder's number -> how many thanks they were ever told.
var counts := {}
var _next := 1


## Whether player `id` may thank for placed thing `e`: another player set it down, and it is no post and no trap.
static func may(e: Dictionary, id: int) -> bool:
	var by := int(e.get("by", 0))
	var item := Items.get_item(e.item)
	return by != 0 and by != id and not item.get("claims", false) \
		and item.get("trap", 0.0) <= 0.0 and item.get("big_trap", "") == ""


## Whether placed thing `e` stands on a bridge or a pier: under it a deck, and under that water, with nothing but air between.
static func on_bridge(world, e: Dictionary) -> bool:
	var c: Vector3i = e.cell
	if world.get_cell(c.x, c.y - 1, c.z) in [Mat.AIR, Mat.WATER]:
		return false
	for down in range(2, OVER_WATER + 2):
		var under: int = world.get_cell(c.x, c.y - down, c.z)
		if under != Mat.AIR:
			return under == Mat.WATER
	return false


## Whether two cells are one place to thank for.
static func one_place(a: Vector3i, b: Vector3i) -> bool:
	return maxi(absi(a.x - b.x), absi(a.z - b.z)) <= NEAR


## `who` (a Character) thanks for placed thing `e` of `world` at `now` (seconds), with a bow and a heart over the head; false
## when it is not to be thanked for or was already.
func say(who, e: Dictionary, world, now: float) -> bool:
	if not who.id is int or who.id == 0 or not may(e, who.id):
		return false
	var to := int(e.by)
	if given.any(func(t: Dictionary) -> bool: return t.from == who.id and t.to == to and one_place(t.cell, e.cell)):
		return false
	given.append({"n": _next, "from": who.id, "name": str(who.player_name), "to": to, "item": str(e.item),
		"bridge": on_bridge(world, e), "cell": e.cell, "new": true})
	_next += 1
	counts[to] = int(counts.get(to, 0)) + 1
	_trim(to)
	Gestures.thank(who, now)
	changed.emit([who.id, to])
	return true


## The game of player `id` showed them their thanks up to number `n`.
func read(id: int, n: int) -> bool:
	var any := false
	for t: Dictionary in given:
		if t.to == id and t.new and t.n <= n:
			t.new = false
			any = true
	return any


## What player `id` is told: [the thanks not shown to them yet [[number, item, on a bridge, who thanked, their name]…], what
## they thanked for themselves [[whose, cell]…], how many thanks they had in all].
func view(id: int) -> Array:
	var news := []
	var mine := []
	for t: Dictionary in given:
		if t.to == id and t.new:
			news.append([t.n, t.item, t.bridge, t.from, t.name])
		elif t.from == id:
			mine.append([t.to, t.cell])
	return [news, mine, int(counts.get(id, 0))]


## Lets the oldest thanks of builder `to` and of all go past the most kept.
func _trim(to: int) -> void:
	var theirs := given.filter(func(t: Dictionary) -> bool: return t.to == to)
	if theirs.size() > KEPT:
		given.erase(theirs[0])
	if given.size() > MOST:
		given = given.slice(-MOST)


func to_saved() -> Dictionary:
	var named := {}
	for id: int in counts:
		named[str(id)] = counts[id]
	return {"given": given.map(func(t: Dictionary) -> Dictionary:
		return {"from": t.from, "name": t.name, "to": t.to, "item": t.item, "bridge": t.bridge, "new": t.new,
			"cell": [t.cell.x, t.cell.y, t.cell.z]}), "counts": named}


## Takes what a save holds (to_saved); what does not fit is left out.
func from_saved(saved: Variant) -> void:
	given.clear()
	counts.clear()
	_next = 1
	if not saved is Dictionary:
		return
	for t: Variant in (saved.given as Array).slice(-MOST) if saved.get("given") is Array else []:
		if not t is Dictionary or not _number(t.get("from")) or not _number(t.get("to")) or not t.get("name") is String \
				or not t.get("item") is String or not t.get("cell") is Array or t.cell.size() != 3 or not t.cell.all(_number):
			continue
		given.append({"n": _next, "from": int(t.from), "name": t.name.left(WORDS), "to": int(t.to), "item": t.item.left(WORDS),
			"bridge": t.get("bridge") == true, "cell": Vector3i(int(t.cell[0]), int(t.cell[1]), int(t.cell[2])), "new": t.get("new") == true})
		_next += 1
	var named: Variant = saved.get("counts")
	for id: Variant in named if named is Dictionary else {}:
		if str(id).is_valid_int() and _number(named[id]) and named[id] > 0:
			counts[int(str(id))] = int(named[id])


static func _number(v: Variant) -> bool:
	return v is int or v is float and is_finite(v)
