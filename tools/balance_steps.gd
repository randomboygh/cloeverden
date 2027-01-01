extends RefCounted
## The price of a step of progress, for the tables of tools/balance_report.gd: one player going from bare hands to
## the things asked for (`reach`) or a ready blueprint (`build`) by the game's own data and rules. A thing is made by
## its own recipe (`recipe_of`), what grows or lies in the world is got by the work that gives it (`source_of`) with
## the best tool had, a tool worn out is made again, and a recipe closed by a skill's level is opened by doing more of
## the work that grows it (`learn`). The points, the pace, the care and the fade of a recipe repeated are a real
## SkillSet's, the blows and the seconds Tools', what a tree leaves Felling's: a change of them changes the price
## (tests/unit/content/balance_test.gd holds the two together). Chances are taken at their mean, so nothing here is random.
## Only the work of the hands is counted: no walking, searching, carrying, eating or resting, and no fuel of the
## stations (a log burns for twenty minutes).

const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")
const ContentWays := preload("res://src/shared/content/content_ways.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")
const Workshop := preload("res://src/shared/game/craft/workshop.gd")
const Felling := preload("res://src/shared/game/hands/felling.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")

## The work that gives a thing in the world (ContentLinks.ACTIONS), the usual one first, and the skill's role it teaches.
const ACTS := {"fell": "chop", "gather": "gather", "mow": "gather", "dig": "dig"}
## What the work of the hands done only for a skill's level gets, by the skill's role: the points are in the seconds
## worked, whatever is got, so it is what is of use on the road; for building, the block laid (earth, the cheapest).
const LESSONS := {"dig": "resources:stone", "chop": "resources:log", "gather": "resources:fiber", "build": "resources:dirt"}
## How many times a recipe is made in a row when other work comes between (`batch`).
const TENS := 10
## Seconds of real time a second of the 4-minute game day (Clock.DAY_LENGTH) lasts at the usual pace of the clock.
const CLOCK := 10.0

## The skills of the one going.
var skills := SkillSet.new()
## Whether a recipe waits for its skill's level, as in the game; false: every recipe is open, and what is spent is the
## price of the things alone.
var levels := true
## How many times a recipe is made before other recipes come between and its fade (SkillSet.REPEAT_FADE) is forgotten;
## 0: the same work is done in a row to the end.
var batch := TENS
## Every station stands and every tool lasts: the price of a building, not of the road to it.
var equipped := false

## What was spent: seconds of getting from the world, of making and of building; seconds one slot of the stations that
## work by themselves is busy (a kiln, a rack: `alone`, no work of the player's); kilograms of the raw things used up.
var spent := {"gather": 0.0, "craft": 0.0, "alone": 0.0, "build": 0.0, "raw": 0.0}
## The tools worn out by class, in whole tools.
var worn := {}
## How many times each recipe was made, by id, and each work of the hands was done (a swing), by role.
var made := {}
var swings := {}
## The work done only for a level: [skill's role, level reached, id of the recipe repeated or "" for the work of the
## hands, how many times (swings)].
var lessons: Array = []
## What no recipe and no work of the hands here gives (hunted, fished, bought): item id -> how many.
var elsewhere := {}

## The tool had of each class (item id), what is left of it, and the stations standing.
var _tools := {}
var _left := {}
var _stations := {}
## How the work of the hands for each item is done with the tools had (_job).
var _jobs := {}
## What is in the bag and the chests, item id -> how many.
var _stock := {}
## The recipes of the road so far and the things they use up (see _plan): the ones a skill is practised on.
var _road: Array = []
var _parts := {}
## How many times each recipe was made since other work last came between.
var _run := {}
var _ways := ContentWays.shared()

## What recipe_of, source_of, filled_from and felled found, by id, kept for all while the loaded set is the same.
static var _known := {}


func _init() -> void:
	if _known.get("ways") != _ways:
		_known = {"ways": _ways, "recipe": {}, "source": {}, "fill": {}, "felled": {}}


## Gets each thing of `ids` in turn and keeps it (a tool to work with from then on); the levels the road to them asks of
## the work of the hands first, as they open what the other skills are practised on (charcoal).
func reach(ids: Array) -> void:
	_plan(ids)
	for id: String in ids:
		need(id, 1.0)
		_keep(id)


## Builds ready blueprint `r` (Blueprints): its level, all its blocks and things, then lays them.
func build(r: Dictionary) -> void:
	var needs := materials_of(r)
	_plan(needs.keys())
	if levels:
		learn("build", int(r.level))
	var n := 0
	for id: String in needs:
		need(id, needs[id])
		n += int(needs[id])
	for i in n:
		_lay()


## What ready blueprint `r` is built of: item id -> how many (a block or a thing each).
static func materials_of(r: Dictionary) -> Dictionary:
	var out := {}
	var c := Blueprints.cells(r)
	for b: Array in c.blocks:
		out[b[1]] = out.get(b[1], 0) + 1
	for t: Array in c.things:
		out[t[0]] = out.get(t[0], 0) + 1
	return out


## The seconds of work with no skill that make `points` of skill `sk`: a point is a second of it, and for building `each` of
## them a block, a swing of the blueprint (Plans.build).
static func seconds_for(sk: Dictionary, points: float) -> float:
	return points / sk.each * Plans.BUILD_SWING if sk.role == "build" else points


## Has the tools `ids` from the start.
func give(ids: Array) -> void:
	for id: String in ids:
		_keep(id)


## The seconds of work in all: not what the stations do by themselves.
func seconds() -> float:
	return spent.gather + spent.craft + spent.build


## Takes `n` of item `id` out of what is had, first got or made when there is less.
func need(id: String, n: float) -> void:
	var short: float = n - _stock.get(id, 0.0)
	if short > 0.0001:
		_obtain(id, short)
	_stock[id] -= n
	if recipe_of(id).is_empty() and filled_from(id).is_empty() and not _is_water(id):
		spent.raw += n * float(Items.get_item(id).get("weight", 0.0))


## Makes recipe `r` `times` times: its station, its tools and its level first, then all it is made of.
func make(r: Dictionary, times: int) -> void:
	if r.at != "" and not equipped and not _stations.has(r.at):
		_stations[r.at] = true
		need(r.at, 1.0)
	for kind: String in r.tools:
		_equip(kind)
	if levels:
		learn(Crafting.skill_role(r), int(r.level))
	var needs := _needs(r)
	for id: String in needs:
		need(id, needs[id] * times)
	for i in times:
		_make_once(r)


## Does more of the work of skill `role` until it reaches `level`: the work of the hands (LESSONS), or for a trade the
## recipe of the road that gives it the most points each time (_lesson). What comes of it is kept and used.
func learn(role: String, level: int) -> void:
	var most := int(Skills.of_role(role).get("levels", 0))
	while skills.best_level_of(role) < mini(level, most):
		var id := ""
		var times := 1
		if LESSONS.has(role):
			var was: int = swings.get(role, 0)
			if role == "build":
				need(LESSONS.build, 1.0)
				_lay()
			else:
				_work(LESSONS[role])
			times = swings[role] - was
		else:
			var r := _lesson(role)
			if r.is_empty():
				push_error("balance_steps: nothing on the road teaches `%s` below level %d" % [role, level])
				return
			id = r.id
			make(r, 1)
		if lessons.is_empty() or lessons[-1][0] != role or lessons[-1][2] != id:
			lessons.append([role, 0, id, 0])
		lessons[-1][1] = skills.best_level_of(role)
		lessons[-1][3] += times


## The recipe item `id` is made by: the one named after it (another one of the same item is named by what it takes,
## docs/DATA_MODEL.md), else the first there is when the world does not give it; {} when it is got, not made.
func recipe_of(id: String) -> Dictionary:
	if not _known.recipe.has(id):
		var all := Crafting.RECIPES.filter(func(r: Dictionary) -> bool: return r.makes == id and not _is_water(id))
		var own := all.filter(func(r: Dictionary) -> bool: return _name(r.id) == _name(id))
		_known.recipe[id] = own[0] if not own.is_empty() else all[0] if not all.is_empty() and source_of(id).is_empty() else {}
	return _known.recipe[id]


## The work of the hands that gives item `id` in the world, a way of the content graph (ContentWays): the usual act
## first (ACTS), of the usual tree (usual_tree) or the thing named as the item (clay of clay), else the first; {} for none.
func source_of(id: String) -> Dictionary:
	if not _known.source.has(id):
		var acts := ACTS.keys()
		var first := {}
		for w: Dictionary in _ways.sources.get("items/" + id, []):
			if not w.act in ACTS or not _grows(w.from):
				continue
			var usual: bool = w.from == "trees/" + str(usual_tree().id) or w.from.begins_with("materials/") and _name(w.from) == _name(id)
			var place: int = acts.find(w.act) * 2 + (0 if usual else 1)
			if not first.has(place):
				first[place] = w
		var places := first.keys()
		places.sort()
		var k := places.find_custom(func(place: int) -> bool: return _gives(first[place]).get(id, 0.0) > 0.0)
		_known.source[id] = first[places[k]] if k >= 0 else {}
	return _known.source[id]


## The recipes the things `ids` come down to, with those of their stations and tools; `parts` gets what they use up.
func chain(ids: Array, parts := {}) -> Array:
	var out: Array = []
	var seen := {}
	var left := ids.duplicate()
	while not left.is_empty():
		var id: String = left.pop_front()
		if seen.has(id):
			continue
		seen[id] = true
		var r := recipe_of(id)
		if r.is_empty():
			left.append_array(filled_from(id))
			continue
		out.append(r)
		for part: String in _needs(r):
			parts[part] = true
			left.append(part)
		if r.at != "":
			left.append(r.at)
		for kind: String in r.tools:
			left.append(_simplest(kind, 0))
	return out


## The species felled on the road: the one of the report's control table (balance_report.gd).
static func usual_tree() -> Dictionary:
	return Trees.SPECIES[Trees.first(Trees.BROAD)]


## The logs (x) and the twigs (y) a felled tree of species `id` leaves: the mean of a few really felled (Felling).
func felled(id: String) -> Vector2:
	if _known.felled.has(id):
		return _known.felled[id]
	var k := Trees.SPECIES.find_custom(func(s: Dictionary) -> bool: return s.id == id)
	var s: Dictionary = Trees.SPECIES[k]
	var lie := Vector2.ZERO
	var spots := 6
	for i in spots:
		var w := WorldData.new(40, Vector2i(48, 48))
		for z in 48:
			for x in 48:
				w.set_cell(x, 1, z, Mat.GRASS)
		var at := Vector3i(17 + 2 * i, 2, 23)
		Growth.place(w, at.x, at.y, at.z, k)
		Felling.fell(w, at, Vector2.DOWN)
		for key: Vector2i in w.drops:
			for d: Array in w.drops[key]:
				lie += Vector2(float(d[0] == s.log), float(d[0] == s.twig))
	_known.felled[id] = lie / spots
	return _known.felled[id]


# --- The road ------------------------------------------------------------------------


## The road to `ids` is known: what its recipes ask of the work of the hands is learned at once.
func _plan(ids: Array) -> void:
	for r: Dictionary in chain(ids, _parts):
		if not r in _road:
			_road.append(r)
	if not levels:
		return
	var asked := {}
	for r: Dictionary in _road:
		var role := Crafting.skill_role(r)
		if role != "build" and LESSONS.has(role):
			asked[role] = maxi(asked.get(role, 0), int(r.level))
	for role: String in asked:
		learn(role, asked[role])


## The recipe of the road that gives skill `role` the most points each time it is made: one open now whose thing the
## road uses up (so not a tool or a station made for nothing), and not at a station that waits for more of the same
## skill (a kiln the craft's second level opens teaches nothing before it); {} for none.
func _lesson(role: String) -> Dictionary:
	var best := {}
	for r: Dictionary in _road:
		if Workshop.role_of(r) != role or not _parts.has(r.makes) or not Crafting.level_reached(r, skills):
			continue
		var station := recipe_of(r.at) if r.at != "" else {}
		if not station.is_empty() and Crafting.skill_role(station) == role and not Crafting.level_reached(station, skills):
			continue
		if best.is_empty() or Workshop.points_of(r) > Workshop.points_of(best):
			best = r
	return best


## What recipe `r` uses up: item id -> how many (of a group, the first item of it).
func _needs(r: Dictionary) -> Dictionary:
	if r.any.is_empty():
		return r.needs
	var out: Dictionary = r.needs.duplicate()
	for g: String in r.any:
		var id: String = Items.in_group(g)[0]
		out[id] = out.get(id, 0) + r.any[g]
	return out


## Gets or makes at least `n` of item `id` more.
func _obtain(id: String, n: float) -> void:
	var want: float = _stock.get(id, 0.0) + n
	var r := recipe_of(id)
	if not r.is_empty():
		make(r, ceili((n - 0.0001) / r.count))
		return
	var from := filled_from(id)
	if not from.is_empty() or source_of(id).is_empty():
		for part: String in from:
			need(part, n)
		if from.is_empty() and not _is_water(id):
			elsewhere[id] = elsewhere.get(id, 0.0) + n
		_put(id, n)
		return
	while _stock.get(id, 0.0) < want - 0.0001:
		_work(id)


## What a light is filled from (an empty lamp whose `refills_to` it is and one lamp oil, the one that is made before the
## one that is hunted); [] for the rest.
func filled_from(id: String) -> Array:
	if not _known.fill.has(id):
		_known.fill[id] = []
		for empty: String in Items.IDS:
			if Items.get_item(empty).get("refills_to", "") == id:
				var oils := Array(Items.IDS).filter(func(o: String) -> bool: return Items.get_item(o).get("lamp_oil", false))
				var made_oils := oils.filter(func(o: String) -> bool: return not recipe_of(o).is_empty())
				var only: String = Items.get_item(empty).get("refill_with", "")
				_known.fill[id] = [empty] + ([only] if only != "" else (made_oils + oils).slice(0, 1))
				break
	return _known.fill[id]


func _is_water(id: String) -> bool:
	return Items.holds(id) > 0


func _put(id: String, n: float) -> void:
	if id != "" and n > 0.0:
		_stock[id] = _stock.get(id, 0.0) + n


## Whether record `key` ("materials/…", "trees/…") comes by itself in the world, not from what a player set down.
func _grows(key: String) -> bool:
	return _ways.sources.get(key, []).any(func(w: Dictionary) -> bool: return w.via in ["world", "spawns", "lives"])


## The name of id "mod:name", and the id of key "kind/mod:name".
static func _name(id: String) -> String:
	return id.get_slice(":", 1)


static func _name_in(key: String) -> String:
	return key.substr(key.find("/") + 1)


# --- Tools ---------------------------------------------------------------------------


## Tool `id` is worked with from now on, when it is better than the one had of its class.
func _keep(id: String) -> void:
	var item := Items.get_item(id)
	var kind: String = item.get("tool", "none")
	if kind == "none":
		return
	var had := Items.get_item(_tools.get(kind, ""))
	if had.is_empty() or item.power > had.power or item.power == had.power and item.swing < had.swing:
		_tools[kind] = id
		_jobs.clear()


## Has a tool of class `kind` of at least `power`, the simplest there is when it has to be made.
func _equip(kind: String, power := 0) -> void:
	if _tools.has(kind) and Items.get_item(_tools[kind]).power >= power:
		return
	var id := _simplest(kind, power)
	if not equipped:
		need(id, 1.0)
	_keep(id)


## The simplest tool of class `kind` of at least `power` ("" for none): the weakest, then the first.
func _simplest(kind: String, power: int) -> String:
	var best := ""
	for id: String in Items.IDS:
		var item := Items.get_item(id)
		if item.get("tool", "none") == kind and item.power >= power and not recipe_of(id).is_empty() \
				and (best == "" or item.power < Items.get_item(best).power):
			best = id
	return best


## The tool had (hands too) that `can` do the work the fastest by `time` (both of a tool's record); {} for none.
func _best(can: Callable, time: Callable) -> Dictionary:
	var best := {}
	for t: Dictionary in [Tools.HAND] + _tools.values().map(Items.get_item):
		if can.call(t) and (best.is_empty() or time.call(t) < time.call(best)):
			best = t
	return best


# --- Work ----------------------------------------------------------------------------


## One piece of the work of the hands that gives item `id` (source_of): a tree felled, a crown shaken, a swing at the
## grass or the plants, a cell dug. What it gives is put by, with the mean of the one more a skilled hand gets now and
## then (SkillSet.extra_chance: a log, of what is gathered, of an ore).
func _work(id: String) -> void:
	if not _jobs.has(id):
		_jobs[id] = _job(source_of(id))
	var job: Dictionary = _jobs[id]
	for i in int(job.swings):
		_swing(job.tool, job.role, job.time)
	var more: float = skills.extra_chance(job.role) if job.lucky else 0.0
	for got: String in job.gives:
		_put(got, (job.gives[got] + more) * job.cells)
		more = 0.0


## How the work `w` is done with the best tool had, one made first when none of them does it: {"tool": its record,
## "role": the skill's, "time": seconds a swing with no skill, "swings" a piece takes, "cells" it works at once,
## "gives" (_gives), "lucky": whether a skilled hand gets one more of the first thing it gives}.
func _job(w: Dictionary) -> Dictionary:
	var t: Dictionary = Tools.HAND
	var job := {"role": ACTS[w.act], "swings": 1, "cells": 1, "gives": _gives(w), "lucky": true}
	match w.act:
		"fell":
			_equip("axe")
			t = Items.get_item(_tools.axe)
			job.swings = Tools.hits_to(_ways.records[w.from].hits, t.power)
		"mow":
			t = _best(Tools.mows_low, func(x: Dictionary) -> float: return x.swing / x.area)
			job.cells = t.area
		"dig":
			var rec: Dictionary = _ways.records[w.from]
			var m := Mat.index(rec.id)
			if _best(Tools.can_dig.bind(m), Tools.swing_time.bind(m)).is_empty():
				_equip(rec.dig, rec.hardness)
			t = _best(Tools.can_dig.bind(m), Tools.swing_time.bind(m))
			job.time = Tools.swing_time(t, m)
			job.lucky = rec.role == "ore"
	job.tool = t
	job.time = job.get("time", t.swing)
	return job


## What one piece of the work `w` gives with no skill, a cell of grass, a tree or a shake: item id -> how many, the
## mean of its chances, the thing it is done for first.
func _gives(w: Dictionary) -> Dictionary:
	var from: Dictionary = _ways.records[w.from]
	var out := {}
	match w.act:
		"fell":
			var lie := felled(from.id)
			out = {from.log: lie.x, from.twig: lie.y}
		"gather":
			var few: Array = from.get("shake", [1, 1])
			out = {_name_in(w.to): (few[0] + few[1]) / 2.0}
		"mow":
			out = from.get("mow_gives", from.get("gives", {})).duplicate()
			for id: String in out:
				out[id] *= float(from.get("chance", 1.0))
		"dig":
			out = {Items.dug[Mat.index(from.id)]: 1.0}
			out[from.bonus] = out.get(from.bonus, 0.0) + from.bonus_chance
			for id: String in from.finds:
				out[id] = out.get(id, 0.0) + from.finds[id]
	out.erase("")
	return out


## A swing of `t` that takes `time` seconds with no skill, at the work of `role`: it teaches them all
## (ActionsBase.skilled) and wears the tool (Workshop.use_tool).
func _swing(t: Dictionary, role: String, time: float) -> void:
	skills.gain(role, time)
	spent.gather += time * skills.pace(role)
	swings[role] = swings.get(role, 0) + 1
	_wear(t, 1.0, Tools.role_of(t.id))


## Tool `t` wears by `n` swings, fewer the more the skill of `role` spares it (`care`); worn out, it is made again.
func _wear(t: Dictionary, n: float, role: String) -> void:
	if t.get("durability", 0) <= 0:
		return
	var share: float = n * (1.0 - skills.care_chance(role)) / t.durability
	worn[t.tool] = worn.get(t.tool, 0.0) + share
	_left[t.id] = _left.get(t.id, 1.0) - share
	if _left[t.id] <= 0.0:
		_left[t.id] += 1.0
		if not equipped:
			need(t.id, 1.0)


## Recipe `r` is made, its materials already taken: the seconds and the points of Workshop.update, or its share of a full
## slot of a station that works by itself (Workshop.alone_days).
func _make_once(r: Dictionary) -> void:
	var role := Workshop.role_of(r)
	if Workshop.works_alone(r):
		spent.alone += r.time * skills.pace(role) * Items.alone(r.at) * CLOCK / Workshop.times_a_slot(r)
	else:
		spent.craft += r.time * skills.pace(role)
	skills.gain_recipe(role, r.id, Workshop.points_of(r))
	_put(r.makes, r.count)
	for a: Dictionary in r.also:
		_put(a.item, a.count * a.chance)
	for kind: String in r.tools:
		_wear(Items.get_item(_tools.get(kind, "")), r.wear, role)
	made[r.id] = made.get(r.id, 0) + 1
	_run[r.id] = _run.get(r.id, 0) + 1
	if batch > 0 and _run[r.id] >= batch:
		_other_work()


## Other recipes are made in between: as many as a character remembers, so the ones before are forgotten.
func _other_work() -> void:
	_run.clear()
	for i in SkillSet.REPEAT_MEMORY:
		skills.gain_recipe("craft", "other/%d" % i, 0.0)


## A new block or thing set by the blueprint (Plans.build): it teaches by the piece (WorldActions.building).
func _lay() -> void:
	skills.gain_each("build")
	spent.build += Plans.BUILD_SWING * skills.pace("build")
	swings["build"] = swings.get("build", 0) + 1
