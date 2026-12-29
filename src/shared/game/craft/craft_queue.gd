extends RefCounted
## What a character is making, in order (plan/design/crafting.md, "Время и износ"):
## each job is a recipe whose materials were taken from the bag when it was queued, so
## a cancel gives them back. Only the first job is worked on, and only while the
## caller says it can be (the station is near). Each job has a serial of its own, which
## decides its by-products (Crafting.outputs), the same on the server. Saved with the
## player.

const Crafting := preload("res://src/shared/content/crafting.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")

## Rows of the queue (groups: runs of jobs of one recipe and dye one after another, shown as
## one cell «×N» when the cells do not fit) can be queued up to this many at a time.
const MAX_JOBS := 20
## Jobs (each one making of a recipe) can be queued up to this many at a time in all
## (plan/backlog.md 2з item 5, the user's pick 2026-12-20: a house's planks in one row).
const MAX_RUNS := 200

signal changed

## Each job: {"recipe": id, "left": seconds of work left, "n": its serial, "took": the
## stacks its materials were taken as, [id, count, worn, quality] each and its text after them
## where it has one (Inventory.remove), so a cancel gives back a worn tool worn, food as old as it was
## and a thing in its dye, by its maker, not new ones, and what is made gets the quality of its materials (a job of an older save has none: its recipe's materials
## come back, of the normal quality)}, "dye": the dye what it makes is dyed with (one
## of it is among `took`), only when one was picked, and "wait": true for a job queued
## after its parts (CraftPlan) whose materials are not taken yet: claim takes them when
## it comes first.
var jobs: Array = []
## The serial of the next job queued.
var serial := 0
## The materials of jobs whose recipe is gone (a content update, a recipe renamed with no
## `was`), as `took`'s stacks, for the workshop to give back (Workshop.update; audit
## GAME-113).
var lost: Array = []


## Queues recipe `r`, taking its materials from bag `inv`, and one of dye `dye` ("" none)
## for what it makes to be dyed with; false when they are missing or the queue is full.
## With `later` a job whose materials are missing is queued all the same, to take them
## when it comes first (claim: its parts are queued before it).
func add(r: Dictionary, inv, dye := "", later := false) -> bool:
	var took := []
	# A job taking its materials now takes its dye beside them; one waiting, only the dye.
	var now := not later or Crafting.missing(r, inv).is_empty()
	if not has_room(r, dye) or dye != "" and inv.count(dye) < 1 + (int(r.get("needs", {}).get(dye, 0)) if now else 0):
		return false
	var wait := false
	if not Crafting.take(r, inv, took):
		if not later:
			return false
		wait = true
	var job := {"recipe": r.id, "left": float(r.time), "n": serial, "took": took}
	if wait:
		job.wait = true
	if dye != "":
		inv.remove(dye, 1, took)
		job.dye = dye
	jobs.append(job)
	serial += 1
	changed.emit()
	return true


## Whether a job of recipe `r` dyed with `dye` fits the queue: fewer than MAX_RUNS jobs, and
## it goes into the last row (the same recipe and dye) or fewer than MAX_JOBS rows.
func has_room(r: Dictionary, dye := "") -> bool:
	if jobs.size() >= MAX_RUNS:
		return false
	if not jobs.is_empty() and _same(jobs[-1], r.get("id", ""), dye):
		return true
	return groups().size() < MAX_JOBS


## How many more jobs the queue takes at most (MAX_RUNS).
func room() -> int:
	return MAX_RUNS - jobs.size()


## The rows of the queue: runs of jobs of one recipe and dye one after another, [index of
## the first, how many] each, in order.
func groups() -> Array:
	var out := []
	for i in jobs.size():
		if i > 0 and _same(jobs[i], jobs[i - 1].recipe, str(jobs[i - 1].get("dye", ""))):
			out[-1][1] += 1
		else:
			out.append([i, 1])
	return out


static func _same(job: Dictionary, recipe: String, dye: String) -> bool:
	return job.recipe == recipe and str(job.get("dye", "")) == dye


## Cancels job `i`; returns its materials ([id, count] stacks, or those of `took`, see jobs,
## as they were taken) for the caller to put back into the bag.
func cancel(i: int) -> Array:
	if i < 0 or i >= jobs.size():
		return []
	var r := Crafting.get_recipe(jobs[i].recipe)
	var took: Variant = jobs[i].get("took")
	jobs.remove_at(i)
	changed.emit()
	if took is Array:
		return took.duplicate(true)
	var out := []
	for id in r.get("needs", {}):
		out.append([id, r.needs[id]])
	# A group's: its first item (a job of a save with no stacks kept cannot tell which were taken).
	var any: Dictionary = r.get("any", {})
	for g: String in any:
		if not Items.in_group(g).is_empty():
			out.append([Items.in_group(g)[0], any[g]])
	return out


## Takes the materials of the first job, when it waits for them (see jobs), from bag
## `inv`; false when they are not all there (nothing taken), true when taken or not
## waited for.
func claim(inv) -> bool:
	if jobs.is_empty() or not jobs[0].get("wait", false):
		return true
	var r := Crafting.get_recipe(jobs[0].recipe)
	if r.is_empty() or not Crafting.take(r, inv, jobs[0].took):
		return false
	jobs[0].erase("wait")
	changed.emit()
	return true


## Works `delta` seconds on the first job if `can_work` (a Callable taking the recipe)
## allows; returns the jobs finished, {"recipe": the recipe, "n": the job's serial} each,
## "took" (its materials as taken, see jobs; [] for none known) and "dye" ("" none) each
## (usually none, at most one a call).
func step(delta: float, can_work: Callable) -> Array:
	if jobs.is_empty():
		return []
	var r := Crafting.get_recipe(jobs[0].recipe)
	if r.is_empty():
		lost.append_array(jobs.pop_front().get("took", []))
		changed.emit()
		return []
	if jobs[0].get("wait", false) or not can_work.call(r):
		return []
	jobs[0].left -= delta
	if jobs[0].left > 0.0:
		return []
	var job: Dictionary = jobs.pop_front()
	changed.emit()
	return [{"recipe": r, "n": job.n, "took": job.get("took", []), "dye": job.get("dye", "")}]


## How far the first job has come, 0..1.
func progress() -> float:
	if jobs.is_empty():
		return 0.0
	var r := Crafting.get_recipe(jobs[0].recipe)
	var t: float = r.get("time", 0.0)
	return 1.0 if t <= 0.0 else clampf(1.0 - jobs[0].left / t, 0.0, 1.0)


func to_dict() -> Dictionary:
	return {"jobs": jobs.duplicate(true), "serial": serial}


## Fills the queue from to_dict() data; jobs of recipes that are gone, or with no serial,
## are left out (a save from before serials got them: SaveMigrations._player_1), the
## materials of a gone recipe's job kept in `lost` to be given back.
func from_dict(d: Dictionary) -> void:
	jobs = []
	lost = []
	serial = int(d.get("serial", 0))
	for j in d.jobs if d.get("jobs") is Array else []:
		if j is Dictionary and j.get("recipe") is String and Crafting.get_recipe(Crafting.canon(j.recipe)).is_empty():
			var gone: Variant = _stacks(j.get("took"))
			if gone != null:
				lost.append_array(gone)
			continue
		if j is Dictionary and j.get("recipe") is String:
			if not (j.get("n") is float or j.get("n") is int) or int(j.n) < 0:
				continue
			var n := int(j.n)
			var job := {"recipe": Crafting.canon(j.recipe), "left": float(j.get("left", 0.0)), "n": n}
			var took: Variant = _stacks(j.get("took"))
			if took != null:
				job.took = took
			if took != null and j.get("wait", false) is bool and j.get("wait", false):
				job.wait = true
			var dye := Items.canon(str(j.get("dye", "")))
			if took != null and Items.is_dye(dye):
				job.dye = Items.get_item(dye).id
			jobs.append(job)
	changed.emit()


## The stacks a saved job's materials were taken as (see jobs), each [id, count, worn,
## quality] of an item there is (a save of before quality: normal) and its text; null for none
## saved or of another shape (the recipe's are given back).
static func _stacks(v: Variant) -> Variant:
	if not v is Array:
		return null
	var out := []
	for s in v:
		if not (s is Array and s.size() in [3, 4, 5] and s[0] is String and (s[1] is int or s[1] is float)
				and (s[2] is int or s[2] is float) and (s.size() == 3 or s[3] is int or s[3] is float)
				and (s.size() < 5 or s[4] is String)):
			return null
		var id := Items.canon(s[0])
		if Items.has(id) and int(s[1]) > 0:
			out.append([id, int(s[1]), int(s[2]), clampi(int(s[3]), Inventory.MIN_QUALITY, Inventory.MAX_QUALITY) if s.size() > 3 else Inventory.NORMAL])
			var text := Inventory.read_text(id, Inventory.took_text(s), Inventory.took_quality(s))
			if text != "":
				out[-1].append(text)
	return out
