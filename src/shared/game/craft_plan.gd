extends RefCounted
## Making a thing together with its parts (decision 217, plan/backlog.md 2е item 4; the
## player's switch «Делать вместе с заготовками», off by default): when a recipe's
## materials are short, the recipes the character knows that make the missing ones (and
## theirs, a few steps deep) are put before it, as long as what the world gave is enough
## for all of them and each can be started but for its materials (its station near, its
## tools in the bag, its season). Only planned here: Workshop.start queues what this
## gives, CraftQueue takes a job's materials when they are there (a job waiting for its
## parts takes them when it comes first).

const Crafting := preload("res://src/shared/content/crafting.gd")

## How many steps of parts below the thing are looked for (a plank for a board for a
## table is two).
const MAX_DEPTH := 4
## How many recipes one plan looks at for each time the thing is made, at most: an item made many ways (18 salted fish)
## would branch too far, and a request is planned on the server.
const BUDGET := 300


## The recipes to queue, in order (the parts first, each before what uses it), to make
## recipe `r` up to `times` times from what `from` (a Stock or a bag: `count`) holds, with
## recipes `known` (the character's, Workshop.recipes) for the parts, each of them made
## only when `ok` (a Callable taking a recipe) says it can be started but for its
## materials; at most `room` jobs in all. As many times as fit; [] when not once (or when
## `r` needs no parts: its own materials are there).
static func plan(r: Dictionary, times: int, from, known: Array, ok: Callable, room: int) -> Array:
	var makers := {}
	for k: Dictionary in known:
		if k.id != r.id and k.makes != r.makes and not k.get("puts", false):
			if not makers.has(k.makes):
				makers[k.makes] = []
			makers[k.makes].append(k)
	var have := {}
	var out := []
	for _t in times:
		var left := [BUDGET]
		var next := have.duplicate()
		var chain := []
		if not _make(r, 1, from, makers, ok, next, chain, 0, [r.makes], left) or out.size() + chain.size() > room:
			break
		have = next
		out.append_array(chain)
	# No parts in it: its own materials are there, the plain queue makes it.
	return grouped(out) if out.any(func(k: Dictionary) -> bool: return k.id != r.id) else []


## Chain `chain` (plan's) with the jobs of one recipe side by side, so that the queue shows
## them as one row «×N» (CraftQueue.groups): ordered by how deep in parts a recipe is (a
## recipe after those making what it needs), keeping the order within a depth. Every part
## stays before what uses it.
static func grouped(chain: Array) -> Array:
	var by_makes := {}
	for k: Dictionary in chain:
		by_makes[k.makes] = true
	var rank := {}
	for k: Dictionary in chain:
		_rank(k, chain, by_makes, rank, 0)
	var first := {}
	for i in chain.size():
		if not first.has(chain[i].id):
			first[chain[i].id] = i
	var out := chain.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if rank[a.id] != rank[b.id]:
			return rank[a.id] < rank[b.id]
		return first[a.id] < first[b.id])
	return out


## How deep recipe `k` is among chain `chain`'s recipes: 0 when none of them makes what it
## needs, else one more than the deepest that does; into `rank` (recipe id -> depth).
static func _rank(k: Dictionary, chain: Array, by_makes: Dictionary, rank: Dictionary, depth: int) -> int:
	if rank.has(k.id):
		return rank[k.id]
	var most := 0
	if depth <= MAX_DEPTH + 1:
		for id: String in k.needs:
			if not by_makes.has(id):
				continue
			for m: Dictionary in chain:
				if m.makes == id and m.id != k.id:
					most = maxi(most, _rank(m, chain, by_makes, rank, depth + 1) + 1)
					break
	rank[k.id] = most
	return most


## The rows of chain `chain` (plan's): [recipe, how many times] for each run of one recipe side by side, in order.
static func rows(chain: Array) -> Array:
	var out := []
	for k: Dictionary in chain:
		if not out.is_empty() and out[-1][0].id == k.id:
			out[-1][1] += 1
		else:
			out.append([k, 1])
	return out


## How many times recipe `r` is among chain `chain` (plan's).
static func times_in(r: Dictionary, chain: Array) -> int:
	return chain.filter(func(k: Dictionary) -> bool: return k.id == r.id).size()


## The parts chain `chain` makes before recipe `r` (plan's), item id -> how many.
static func parts_of(r: Dictionary, chain: Array) -> Dictionary:
	var out := {}
	for k: Dictionary in chain:
		if k.id != r.id:
			out[k.makes] = out.get(k.makes, 0) + int(k.count)
	return out


## Plans `runs` jobs of recipe `r` into `chain`: its materials taken from `have` (counts
## left, item id -> n, what is not there yet read off `from`), made first where short;
## false (with `have` and `chain` as they were) when they cannot be had or `left[0]`, the
## recipes still to be looked at, has run out.
static func _make(r: Dictionary, runs: int, from, makers: Dictionary, ok: Callable, have: Dictionary,
		chain: Array, depth: int, path: Array, left: Array) -> bool:
	left[0] -= 1
	if left[0] < 0:
		return false
	var was := have.duplicate()
	var mark := chain.size()
	if not _find_all(r, runs, from, makers, ok, have, chain, depth, path, left):
		have.clear()
		have.merge(was)
		chain.resize(mark)
		return false
	for _i in runs:
		chain.append(r)
	return true


## Takes all that `runs` jobs of recipe `r` use up from `have`, planning what makes the short ones into `chain`; false
## when something cannot be had. What it takes of a group (its `any`: three of any wool) has to be there: none is made.
static func _find_all(r: Dictionary, runs: int, from, makers: Dictionary, ok: Callable, have: Dictionary,
		chain: Array, depth: int, path: Array, left: Array) -> bool:
	for id: String in r.needs:
		if not _find(id, int(r.needs[id]) * runs, from, makers, ok, have, chain, depth, path, left):
			return false
	for g: String in r.get("any", {}):
		var short := int(r.any[g]) * runs
		for id: String in Crafting.items_for(Crafting.GROUP + g):
			if not have.has(id):
				have[id] = from.count(id)
			var k := mini(short, have[id])
			have[id] -= k
			short -= k
		if short > 0:
			return false
	return true


## Takes `n` of item `id` from `have`, planning what makes the rest into `chain`; false
## (nothing changed) when it cannot be had.
static func _find(id: String, n: int, from, makers: Dictionary, ok: Callable, have: Dictionary,
		chain: Array, depth: int, path: Array, left: Array) -> bool:
	var had := have.has(id)
	var h: int = have[id] if had else from.count(id)
	if h >= n:
		have[id] = h - n
		return true
	if depth >= MAX_DEPTH or path.has(id):
		return false
	for k: Dictionary in makers.get(id, []):
		if not ok.call(k):
			continue
		var runs := ceili(float(n - h) / maxf(1.0, float(k.count)))
		have[id] = 0
		if _make(k, runs, from, makers, ok, have, chain, depth + 1, path + [id], left):
			have[id] = h + runs * int(k.count) - n
			return true
	if had:
		have[id] = h
	else:
		have.erase(id)
	return false
