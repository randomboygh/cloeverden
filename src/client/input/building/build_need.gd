extends "res://src/client/input/building/build_palette.gd"
## The build mode's count of what the blueprint near the player needs (see build_mode.gd):
## what the palette shows short (the ghosts drawn red), and the action button that builds
## the blueprint by itself (`auto`), making what it lacks on the way (make_lacking).

const Workshop := preload("res://src/shared/game/craft/workshop.gd")
const CraftPlan := preload("res://src/shared/game/craft/craft_plan.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")

## The requests of make_lacking not answered yet (no more asked meanwhile).
var _lacking_asked := 0
## When make_lacking last asked (Time.get_ticks_msec), so that a queue that takes less than
## the blueprint lacks (full, or the materials short) is not asked again each check.
var _lacking_at := -100000
## The parts of what make_lacking asked for last, item id -> how many: a station near that works by itself makes some of
## them first (glass for a window, Workshop.parts_coming), and the auto build waits for those too.
var _lacking_parts := {}
## make_lacking asks at most this often, in ms.
const LACKING_EVERY_MS := 3000

## The action button: down builds the blueprint until its last cell, a second press stops.
func toggle_auto() -> void:
	if auto:
		auto = false
	elif game.plans.cell_count() == game.farm.marks() and game.plans.no_things():
		game.character.nag("plan_none", "[no_blueprint_draw_one_on]")
	elif not _has_blocks() and not _waits_for_lacking():
		game.character.nag("no_block", "[no_blocks_in_the_bag_or_chests]" if not makes_lacking()
			else "[nothing_the_blueprint_lacks_can_be_made]")
	else:
		auto = true
		_check_clock = CHECK_TIME
	changed.emit()

## Whether the auto build also makes what the blueprint lacks (plan/backlog.md 2з item 5,
## the user's rework of 2026-12-21): the setting «Создавать недостающие блоки» (Settings
## `build_make_lacking`, off by default).
func makes_lacking() -> bool:
	return bool(game.settings.value("build_make_lacking", false))

## What the blueprint near lacks, item id -> how many: what it needs (need) less what the
## bag and the chests near have (have), the craft queue already makes and the stations near
## have under way (Workshop.getting_ready: clay in a kiln).
func lacking() -> Dictionary:
	var out := {}
	var coming: Dictionary = game.workshop.getting_ready()
	for id: String in _need:
		if not short_of(id):
			continue
		var n: int = int(_need[id]) - int(_have.get(id, have(id))) - int(game.workshop.queued_count(id)) - int(coming.get(id, 0))
		if n > 0:
			out[id] = n
	return out

## Queues what makes the blocks and things the blueprint near lacks (Workshop.lacking_jobs), or
## lays it into a station near that makes it by itself, each with the parts it lacks made first
## (Workshop.PARTS_WITH, as «Делать вместе с заготовками»), the most short first; the server takes
## what fits the queue. Says how many were queued when the replies are back; false when nothing
## could be asked for.
func make_lacking() -> bool:
	var short := lacking()
	if short.is_empty() or _lacking_asked > 0 or Time.get_ticks_msec() - _lacking_at < LACKING_EVERY_MS:
		return false
	var jobs: Array = game.workshop.lacking_jobs(short)
	if jobs.is_empty():
		return false
	_lacking_asked = jobs.size()
	_lacking_at = Time.get_ticks_msec()
	_lacking_parts = {}
	for job: Array in jobs:
		var r := Crafting.get_recipe(job[0])
		_lacking_parts.merge(CraftPlan.parts_of(r, game.workshop.parts_plan(r, 1)))
	var made := [0]
	for job: Array in jobs:
		game.net.request(Protocol.CRAFT, [job[0], job[1], "", Workshop.PARTS_WITH]).then(func(n: Variant) -> void:
			_lacking_asked -= 1
			made[0] += int(n) if n is int else 0
			if _lacking_asked == 0 and made[0] > 0:
				game.character.say(Lang.line("[queued_for_the_blueprint]", [made[0]])))
	return true

## Whether something the blueprint near needs, or a part asked for it, is being made: a station
## near at work makes it (Workshop.getting_ready), or the craft queue does (Workshop.queued_count)
## and can go on with it (its station near: not Workshop.waiting).
func _making_need() -> bool:
	var shop = game.workshop
	var ids := _need.duplicate()
	ids.merge(_lacking_parts)
	if shop.getting_ready(true).keys().any(func(id: String) -> bool: return ids.has(id)):
		return true
	return not shop.waiting() and not shop.paused and ids.keys().any(func(id: String) -> bool: return shop.queued_count(id) > 0)

## Whether the auto build goes on without blocks to build from now: with «Создавать
## недостающие блоки» on, while what the blueprint needs is being made or what it lacks has
## just been asked for.
func _waits_for_lacking() -> bool:
	if not makes_lacking():
		return false
	return _lacking_asked > 0 or _making_need() or make_lacking()

## What the blueprint within PLAN_REACH of the player needs, item id -> how many: one block
## of its item for each ghost cell (a slope or stairs too; digging out takes none), one
## thing for each ghost thing. The palette shows it beside what the bag has (and the chests
## near, for a block: have).
func need() -> Dictionary:
	return _need

## Whether the bag (and the chests near, for a block) holds less of item `id` than the
## blueprint near needs (`need`): blocks are never short when building is free, things
## always come from the bag.
func short_of(id: String) -> bool:
	if game.rules.free_build and not Items.is_interior(id):
		return false
	return int(_need.get(id, 0)) > int(_have.get(id, have(id)))

## How many of item `id` the build mode may build from: a block (a fence, a road:
## Plans.drawn_with) in the bag and the chests near the player that they may open
## (Plans.stock_of, as the server builds; the user's pick, 2026-12-19), anything else in
## the bag alone (a ghost thing is set down from the bag).
func have(id: String) -> int:
	if Plans.drawn_with(id):
		return game.workshop.stock().count(id)
	return game.character.count(id)

## The world materials of the ghost blocks the bag has too little of (short_of), for
## PlanBlocks to tint; none out of the mode.
func short_blocks() -> Array[int]:
	var out: Array[int] = []
	if not on:
		return out
	for id: String in _need:
		var m := Mat.index(Items.get_item(id).get("place", ""))
		if m > 0 and short_of(id):
			out.append(m)
	return out

## Counts the blueprint near again (need) when it changed or the player went NEED_STEP
## cells, at most every CHECK_TIME while the mode is on; the bar is told when it differs.
func _count_need(delta: float) -> void:
	if not on:
		return
	if _need_of != game.plans:
		_need_of = game.plans
		_need_of.changed.connect(_on_plans_changed)
		_need_of.thing_changed.connect(_on_plans_changed)
		_need_due = true
	if _need_bag != game.character.inventory:
		_need_bag = game.character.inventory
		_need_bag.changed.connect(_on_plans_changed)
		_need_due = true
	_need_clock -= delta
	_need_settle -= delta
	if _need_clock > 0.0 or _need_due and _need_settle > 0.0:
		return
	var at := Vector3i((game.player.position / Plans.CELL).floor())
	var now := _need
	_need_clock = CHECK_TIME
	if _need_due or maxi(absi(at.x - _need_from.x), maxi(absi(at.y - _need_from.y), absi(at.z - _need_from.z))) >= NEED_STEP:
		_need_due = false
		_need_from = at
		now = count_need(game.plans, game.player.position / Plans.CELL)
	# What the chests near hold is looked at each CHECK_TIME (they change without the bag:
	# another player, a chest left behind), a few counts of the blueprint's items.
	var stock = game.workshop.stock()
	var held := {}
	for id: String in now:
		held[id] = stock.count(id) if Plans.drawn_with(id) else game.character.count(id)
	if now != _need or held != _have:
		_need = now
		_have = held
		changed.emit()

## The blueprint or the bag changed: counted again once nothing more came for NEED_SETTLE.
func _on_plans_changed(_a = null, _b = null) -> void:
	_need_due = true
	_need_settle = NEED_SETTLE

## What blueprint `plans` needs within PLAN_REACH of point `p` (in cells), item id -> how
## many (see need).
static func count_need(plans, p: Vector3) -> Dictionary:
	var out := {}
	var r := float(Plans.PLAN_REACH)
	for c: Vector3i in plans.cells:
		var item: String = plans.cells[c]
		if item == Plans.CUT or Plans.is_mark(item):
			continue
		if absf(c.y - p.y) <= r and Vector2(c.x + 0.5 - p.x, c.z + 0.5 - p.z).length() <= r:
			out[item] = int(out.get(item, 0)) + 1
	for t: Dictionary in plans.things:
		var c: Vector3i = t.cell
		if absf(c.y - p.y) <= r and Vector2(c.x + 0.5 - p.x, c.z + 0.5 - p.z).length() <= r:
			out[t.item] = int(out.get(t.item, 0)) + 1
	return out

## Whether the bag or the chests near hold a block for some ghost cell (or building is
## free), or the bag a thing for a ghost thing (taken from the bag whatever the rules).
func _has_blocks() -> bool:
	var inv = game.character.inventory
	var stock = game.workshop.stock()
	for t: Dictionary in game.plans.things:
		if inv.count(t.item) > 0:
			return true
	if game.rules.free_build:
		return game.plans.cell_count() > game.farm.marks()
	var seen := {}
	for c: Vector3i in game.plans.cells:
		var item: String = game.plans.planned_at(c)
		if item == Plans.CUT:
			return true
		if Plans.is_mark(item):
			continue
		if not seen.has(item):
			seen[item] = true
			if stock.count(item) > 0:
				return true
	return false
