extends RefCounted
## What a character's queue would have made while they were out of the world, made up for on their return (decision
## 245, backlog 2ю item 7, the user's pick «6. А»). Nothing works on the queue meanwhile: it is saved with the second
## the world had run when it was last worked on (Workshop.up_to, Clock.ran), and the seconds the world has run since,
## its server on with whoever in it or nobody, are the time the hands get, at the place they left and come back to.
## The rules are those of the queue beside its character (Workshop.update): what is made by hand goes on all along, what is
## made at a station as long as one stands near that they may use, at a fire only while that burned (Placed.burned), with
## bellows blowing into it faster; the tools are in the bag, a job queued after its parts takes them as it comes first,
## and the first job that cannot be worked on stops the rest. What is made goes where it always goes (Workshop.finish):
## the bag, a chest near, the feet; the skill grows, the tools wear. It is told in one line, not one a thing.
## Only the jobs queued before the character left get this time, not one queued since. A character in the world who
## walked away from a station has none of this: their queue waits for them as ever. Workshop makes one of these as a save
## is read (settle) and steps it till the queue has caught up.

const Crafting := preload("res://src/shared/content/crafting.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## The time a step may take, in microseconds: a queue of hundreds of jobs is made up for over a few steps.
const STEP_US := 2000
## The world was not left when it ran less than this without the character, in seconds: the parts of a save may be a
## moment apart.
const LEAST := 2.0
## How many kinds of things the line of what was made names, and how many lines say what went into the chests near.
const NAMED := 2
const CHESTS_TOLD := 2

## The serial of the first job queued since the character came back (CraftQueue.serial as it was read).
var _since: int
## What was made: item id -> how many, in the order it was first made; what of all that went into the chests near:
## [item id, the chest's item id] -> how many.
var _made := {}
var _chests := {}
## What had room nowhere, till it is laid at the feet at the end of the step, alike things together:
## [item id, worn, quality, text] -> how many.
var _left := {}


func _init(since: int) -> void:
	_since = since


## Works on the queue of `shop` (Workshop), as far as STEP_US allows; whether it has caught up with the world.
func step(shop) -> bool:
	var who = shop.who
	# What has no room is laid at the feet: not before the land there is made.
	var c := Vector3i((who.position / WorldData.CELL).floor())
	var world = who.get("world")
	var land = world.chunk_at(c.x, c.z) if world != null else null
	if world != null and (land == null or not land.final):
		return false
	var now: float = who.clock.ran
	var from := Time.get_ticks_usec()
	var done := true
	while shop.up_to < now and not shop.paused and not shop.queue.jobs.is_empty() and int(shop.queue.jobs[0].n) < _since:
		if Time.get_ticks_usec() - from >= STEP_US:
			done = false
			break
		if not _work(shop, now):
			break
	_lay(who)
	if done:
		# The first job may stand half done: whoever copies the queue learns how far.
		shop.queue.changed.emit()
		_tell(who)
	return done


## Works on the first job of `shop` up to second `now`, as long as it goes at one stretch (till it is done, or a fire
## near goes out or is lit); false when nothing could have worked on it any more: the queue stands.
func _work(shop, now: float) -> bool:
	var job: Dictionary = shop.queue.jobs[0]
	var r := Crafting.get_recipe(job.recipe)
	if r.is_empty() or Crafting.lacks_tool(r, shop.who.inventory) != "":
		return false
	var place := _place(shop, r)
	if place.is_empty():
		return false
	if not shop.claim_first():
		return true
	shop.up_to = maxf(shop.up_to, place.from)
	var pace: float = shop.pace_of(r, place.blow)
	var needs: float = 0.0 if shop.rules.instant_craft else float(job.left) * pace
	var till := minf(now, place.till)
	if shop.up_to + needs > till:
		job.left -= (till - shop.up_to) / pace
		shop.up_to = till
		return true
	shop.up_to += needs
	var cap: int = shop.quality_cap(r, place.near)
	for made: Dictionary in shop.queue.step(INF, func(_r: Dictionary) -> bool: return true):
		shop.finish(made, cap, self)
	return true


## When recipe `r` could next be worked on after the second the queue of `shop` is at, and at what: {"from", "till": the
## seconds the same stations served it, "near": these (item id -> true), "blow": how many times faster it went with
## the bellows of the best}; {} when never. One made by hand could be all along.
static func _place(shop, r: Dictionary) -> Dictionary:
	var out := {"from": shop.up_to, "till": INF, "near": {}, "blow": 1.0}
	if r.get("at", "") == "":
		return out
	var burned := []
	for e: Dictionary in shop.placed.stations_of(shop.who.position + Vector3(0.0, 0.5, 0.0), shop.REACH, r.at, shop.who):
		var b: Array = shop.placed.burned(e)
		var since := maxf(b[0], shop.up_to)
		if b[1] > since:
			burned.append([since, b[1], e])
	if burned.is_empty():
		return {}
	out.from = INF
	for b: Array in burned:
		out.from = minf(out.from, b[0])
	for b: Array in burned:
		if b[0] > out.from:
			# A fire lit later serves from then on.
			out.till = minf(out.till, b[0])
			continue
		out.till = minf(out.till, b[1])
		out.near[b[2].item] = true
		out.blow = maxf(out.blow, shop.placed.blown(b[2]))
	return out


# --- What Workshop.finish tells of what is made ---------------------------------------

## `n` of item `id` were made.
func note_made(id: String, n: int) -> void:
	_made[id] = _made.get(id, 0) + n


## `n` of item `id` went into a chest near, item `chest`.
func note_chest(id: String, n: int, chest: String) -> void:
	var k := [id, chest]
	_chests[k] = _chests.get(k, 0) + n


## `n` of item `id`, worn by `worn`, of quality `q`, saying `text`, had room nowhere.
func note_left(id: String, n: int, worn: int, q: int, text: String) -> void:
	var k := [id, worn, q, text]
	_left[k] = _left.get(k, 0) + n


func _lay(who) -> void:
	for k: Array in _left:
		who.lay(k[0], Inventory.drop_data(Inventory.stack(k[0], _left[k], k[1], null, k[2], k[3])))
	_left.clear()


## What was made, the line of it last: the screen keeps the last few.
func _tell(who) -> void:
	if _made.is_empty():
		return
	var chests := _chests.keys()
	chests.sort_custom(func(a: Array, b: Array) -> bool: return _chests[a] < _chests[b])
	for k: Array in chests.slice(-CHESTS_TOLD):
		who.say(Lang.line("[put_into_s]", [Items.title(k[0]), _chests[k], Items.title(k[1])]))
	who.say(line_of(_made))


## «Пока вас не было, сделано: X ×40, Y ×3 и ещё N»: the line of what was made, `made` (item id -> how many).
static func line_of(made: Dictionary) -> String:
	var what := []
	for id: String in made:
		if what.size() < NAMED:
			what.append(Lang.line("[item_count]", [Items.title(id), made[id]]) if made[id] > 1 else Items.title(id))
	if made.size() > NAMED:
		return Lang.line("[made_while_away_and_more]", what + [made.size() - NAMED])
	return Lang.line("[made_while_away]" if made.size() == 1 else "[made_while_away_two]", what)
