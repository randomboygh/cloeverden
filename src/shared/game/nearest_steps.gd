extends RefCounted
## The nearest steps of a character (the knowledge book's «Ближайшие шаги»; decision 237, backlog 2ф item 2): up
## to MOST things never had that are one link short, those that open the most new things first. The link left is
## the making alone (the recipe known, the station and the tools had), or one material never had, or the skill's
## level; a thing two links short is no step, nor one whose station or tool was never had (that one is a step of
## its own). Only told: nothing is marked, counted or given for a step (decision 92).
##
## What a step opens is counted over the ways things come about (ContentWays), walked layer by layer from what the
## character has had and what the world gives to the tools had: everything never had comes by its shortest chain,
## and a step's weight is how many of them have it in theirs. So a kiln weighs more than a mug, a tool of the next
## metal more than a chair, and what nothing is made of (a decoration) weighs nothing and is no step. The levels of
## the skills on the way are not asked: a chain is counted as far as the recipes go.

const ContentWays := preload("res://src/shared/content/content_ways.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")

## How many steps are told at most.
const MOST := 3
## How many levels a skill may be short: more is a long way, not a step.
const LEVELS := 3
## What a step waiting for another one told weighs by, so the steps told lead different ways; with nothing better
## it is told all the same (a cord first, then the workbench).
const WAITING := 0.1
## How many ways one part of the tables' making takes, and how many of those that wait for a tool (prepare_part).
const WAYS_PART := 200
const ACTS_PART := 6
## The kinds of ways: what a thing had is besides (set down, a tool of its class, one of a group); what comes of
## no making; a recipe's product.
enum {IS, COMES, MADE}

# --- The ways in numbers, made once for the set loaded (prepare) -----------------------------

## The ways the tables are made of (ContentWays.shared), how many of them are in the tables, and those bare hands
## cannot do, by the key they wait for: the tools that can are still to be put in.
static var _of: RefCounted = null
static var _done := 0
static var _acts := {}
## Key of the ways -> its number, and back.
static var _number := {}
static var _keys: PackedStringArray = []
## By way: the number of the key it gives, its kind, how many keys it takes and their numbers.
static var _gives: PackedInt32Array = []
static var _kind: PackedByteArray = []
static var _count: PackedInt32Array = []
static var _takes: Array[PackedInt32Array] = []
## By key: the ways that take it.
static var _taken: Array[PackedInt32Array] = []
## The ways that take nothing: the world's own.
static var _free: PackedInt32Array = []
## By key: the recipe of a "recipes/" key, {} for any other.
static var _recipe: Array[Dictionary] = []

# --- One look at a character ----------------------------------------------------------------

## By key: 1 for what the character has had; how many makings away it comes, -1 for never; the way it first comes
## by, -1 for none.
var _had: PackedByteArray = []
var _depth: PackedInt32Array = []
var _by: PackedInt32Array = []
## By way: how many of the keys it takes have not come yet.
var _left: PackedInt32Array = []
## The keys come at the present depth, and all of a making away or more in the order they came.
var _queue: Array[int] = []
var _come: Array[int] = []
## The ways open but not gone yet.
var _open: Array[int] = []
## Number of a recipe's key -> its step (see of).
var _steps := {}


## The nearest steps of a character who knows `k` (Knowledge), the one that opens the most first: {"item": the
## thing to come to, "recipe": the recipe's id, "missing": the one thing never had it takes (an item id, or
## Crafting.GROUP and a group's word), "" for none, "named": whether a recipe known makes that thing (else the
## player is not told what it is), "skill": [role, level] of the level still to reach, [] for none, "opens": how
## many things never had come of it}. Empty when nothing one link short opens anything.
static func of(k, most := MOST) -> Array:
	prepare()
	return new()._look(k, most)


## Makes the tables of the set loaded now, if they are not made: the first look at a character costs them.
static func prepare() -> void:
	while prepare_part():
		pass


## Makes the next part of the tables, of the ways they are made of first (ContentWays.step); false once they are
## made. The game asks a part a frame ahead of the book (HudMenus._process).
static func prepare_part() -> bool:
	var list := ContentWays.begun()
	if list.step():
		return true
	if list != _of:
		_of = list
		_done = 0
		_acts = {}
		_number = {}
		_keys = []
		_recipe = []
		_gives = []
		_kind = []
		_count = []
		_takes = []
		_taken = []
		_free = []
	if _done < list.ways.size():
		for w: Dictionary in list.ways.slice(_done, _done + WAYS_PART):
			var takes: Array = ContentWays.takes(w)
			if not list.by_hand(w):
				# What bare hands cannot do waits for a tool that can.
				var act := "act/%s/%s" % [w.act, w.from]
				if int(list.records.get(w.to, {}).get("found_power", 0)) > 0:
					# A find that needs a stronger tool than its rock does (obsidian in the walls of a lava cave).
					act += "/" + w.to
				_acts[act] = w
				takes.append(act)
			_add(w.to, takes, MADE if w.step > 0 else IS if w.via in ["place", "is", "serves"] else COMES)
		_done += WAYS_PART
		return true
	if _acts.is_empty():
		return false
	var tools := Array(Items.IDS).filter(Tools.is_tool_item)
	for act: String in _acts.keys().slice(0, ACTS_PART):
		for id: String in tools:
			if list.can_do(_acts[act].act, Tools.of(id), _acts[act].from, _acts[act].to):
				_add(act, ["items/" + id], COMES)
		_acts.erase(act)
	return true


static func _add(to: String, takes: Array, kind: int) -> void:
	var w := _gives.size()
	var numbers: PackedInt32Array = []
	for key: String in takes:
		var n := _number_of(key)
		if not numbers.has(n):
			numbers.append(n)
			_taken[n].append(w)
	_gives.append(_number_of(to))
	_kind.append(kind)
	_takes.append(numbers)
	_count.append(numbers.size())
	if numbers.is_empty():
		_free.append(w)


static func _number_of(key: String) -> int:
	if not _number.has(key):
		_number[key] = _keys.size()
		_keys.append(key)
		_taken.append(PackedInt32Array())
		_recipe.append(Crafting.get_recipe(key.substr(8)) if key.begins_with("recipes/") else {})
	return _number[key]


func _look(k, most: int) -> Array:
	_depth.resize(_keys.size())
	_depth.fill(-1)
	_by = _depth.duplicate()
	_had.resize(_keys.size())
	_left = _count.duplicate()
	for id: String in k.seen:
		var n: int = _number.get("items/" + str(Items.get_item(id).get("id", "")), -1)
		if n >= 0 and _depth[n] < 0:
			_depth[n] = 0
			_queue.append(n)
	# What was had, and what that is: a station set down, a tool of its class, one of a group.
	_spread(IS, 0)
	for n in _keys.size():
		_had[n] = int(_depth[n] == 0)
	# What the world gives to the tools had.
	_open.append_array(_free)
	_go(COMES, 0)
	var near := {}
	for r: Dictionary in k.recipes():
		near[r.makes] = true
	var almost: Dictionary = k.almost()
	# Then a making at a time: the steps are among the first two layers, a thing made of what is had or gets had,
	# and one that takes the product of a recipe known.
	var depth := 0
	while not _open.is_empty():
		if depth < 2:
			_find_steps(k, almost, near)
		depth += 1
		_go(MADE, depth)
	return _choose(most)


## Takes the ways open of kind `kind` or simpler, their things `depth` makings away, and what comes of those in turn.
func _go(kind: int, depth: int) -> void:
	var open := _open
	_open = []
	_queue = []
	for w: int in open:
		if _kind[w] <= kind:
			_give(w, depth)
		else:
			_open.append(w)
	_spread(COMES, depth)


## Goes on from the keys of the queue by the ways of kind `kind` or simpler; the others open wait in `_open`.
func _spread(kind: int, depth: int) -> void:
	var i := 0
	while i < _queue.size():
		for w: int in _taken[_queue[i]]:
			_left[w] -= 1
			if _left[w] == 0:
				if _kind[w] <= kind:
					_give(w, depth)
				else:
					_open.append(w)
		i += 1


func _give(w: int, depth: int) -> void:
	var n := _gives[w]
	if _depth[n] >= 0:
		return
	_depth[n] = depth
	_by[n] = w
	_queue.append(n)
	if depth > 0:
		_come.append(n)


## Finds the steps among the recipes open now, and puts the ways of the steps first, those with nothing missing
## before the others, a stronger tool before a weaker: what two of them give is counted for the nearer one.
func _find_steps(k, almost: Dictionary, near: Dictionary) -> void:
	var order: Array = []
	for i in _open.size():
		var w := _open[i]
		var key := _takes[w][0]
		if not _steps.has(key):
			_steps[key] = _step(_recipe[key], key, k, almost, near)
		var s: Dictionary = _steps[key]
		var links := 2 if s.is_empty() else 0 if s.missing == "" and s.skill.is_empty() else 1
		order.append([links, -int(Items.get_item(_keys[_gives[w]].substr(6)).get("power", 0)), i, w])
	order.sort()
	_open.assign(order.map(func(o: Array) -> int: return o[3]))


## The step recipe `r` (its key's number `key`) is, {} for none (see of).
func _step(r: Dictionary, key: int, k, almost: Dictionary, near: Dictionary) -> Dictionary:
	if _had[_number["items/" + r.makes]] == 1 or not Crafting.possible(r):
		return {}
	var short := []
	for n: int in _takes[_by[key]]:
		if _had[n] == 0:
			short.append(n)
	var skill := []
	if not Crafting.level_reached(r, k.skills):
		skill = [Crafting.skill_role(r), int(r.level)]
	if short.size() + mini(skill.size(), 1) > 1:
		return {}
	var out := {"item": r.makes, "recipe": r.id, "missing": "", "named": false, "skill": skill, "opens": 0, "waits": -1}
	if not skill.is_empty():
		return out if r.level - k.skills.best_level_of(skill[0]) <= LEVELS else {}
	if short.is_empty():
		return out
	# One material short, as the book tells such a recipe (Knowledge.almost): a station or a tool is not.
	if not almost.has(r.id):
		return {}
	out.missing = almost[r.id]
	var could: Array = Items.in_group(out.missing.trim_prefix(Crafting.GROUP)) if out.missing.begins_with(Crafting.GROUP) else [out.missing]
	out.named = could.any(func(id: String) -> bool: return near.has(id))
	if _depth[short[0]] > 0:
		# Not found but made: only by a recipe that is a step itself, to be made now.
		out.waits = _maker(short[0])
		var first: Dictionary = _steps.get(out.waits, {})
		if first.is_empty() or first.missing != "" or not first.skill.is_empty():
			return {}
	return out


## The number of the recipe's key that key `n` first comes of, -1 for none.
func _maker(n: int) -> int:
	while _by[n] >= 0 and not _takes[_by[n]].is_empty():
		n = _takes[_by[n]][0]
		if not _recipe[n].is_empty():
			return n
	return -1


## The `most` steps that open the most (their `opens` counted here).
func _choose(most: int) -> Array:
	var heirs := {}
	for n: int in _come:
		for from: int in _takes[_by[n]]:
			if not heirs.has(from):
				heirs[from] = []
			heirs[from].append(n)
	var steps := []
	for key: int in _steps:
		if not _steps[key].is_empty():
			_steps[key].opens = _count_things(key, heirs) - 1
			if _steps[key].opens > 0:
				steps.append(key)
	var out := []
	var told := {}
	while out.size() < most and not steps.is_empty():
		var best := -1
		var weight := 0.0
		for key: int in steps:
			var v: float = _steps[key].opens * (WAITING if told.has(_steps[key].waits) else 1.0)
			if v > weight:
				best = key
				weight = v
		told[best] = true
		out.append(_steps[best])
		# Nor the same thing by another recipe (raw meat out of a carcass, or a small one).
		steps = steps.filter(func(key: int) -> bool: return _steps[key].item != _steps[best].item)
	return out


## How many things have key `from` in the chain they come by, by the keys that come of each (`heirs`).
func _count_things(from: int, heirs: Dictionary) -> int:
	var been := {}
	var queue: Array = [from]
	var things := 0
	while not queue.is_empty():
		for n: int in heirs.get(queue.pop_back(), []):
			if not been.has(n):
				been[n] = true
				queue.append(n)
				things += int(_keys[n].begins_with("items/"))
	return things
