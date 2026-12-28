extends RefCounted
## The first part of the lock on the action button (WorkLock: work_base ← work_haul ← work_dig ← work_field ← work_lock):
## the state of the work that goes on by itself, what of the land it takes (a tree to fell, a bush with ripe berries, ore:
## near where it began, in no claim but the one it began in), the tools for it, and what stops it by itself: a wound, a
## beast come near, night falling (the same as stops a walk to a marker, MarkerWalk). `game` is the Main node.

const Trees := preload("res://src/shared/content/trees.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Items := preload("res://src/shared/content/items.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const WorkSearch := preload("res://src/client/input/work/work_search.gd")

const CELL := WorldData.CELL
## The works that go on to the next thing by themselves, and any other, done where the body stands.
const TREES := "trees"
const ORE := "ore"
const BERRIES := "berries"
const QUARRY := "quarry"
const PLANTS := "plants"
const FISH := "fish"
const HOLD := "hold"
## The works with a switch of their own in the settings (the user's pick 2026-12-25); off, such a work goes on as HOLD.
const SWITCHES := {QUARRY: "work_quarry", PLANTS: "work_plants", FISH: "work_fish"}
## The work keeps this near the place the lock was shut at, cells across the ground: the body does not wander off.
const ROUND := 60.0
## Tired out, the body rests till it has this share of the most strength it can have now.
const REST_TO := 0.6

var game
var search: WorkSearch
var on := false
var kind := ""
## How many trees were felled, ores dug, bushes picked since the lock was shut.
var count := 0
## The lock was shut or opened, or what its panel says changed.
signal changed

## What the body is about now: {"what": "trunk", "lying", "ore", "bush", "chest", or "out" and "back" (to be somewhere: out
## of the pit, at the work again), "ground" (of the quarry), "plant", "seed" (to be planted), "cell", "at" (world units)},
## {} for nothing yet.
var _job := {}
## Things not reached or not done, by cell, left alone till the lock is opened.
var _skip := {}
## The walk going on is the lock's own (a tap's walk is the player's), and it was tried from the hands' whole reach.
var _walking := false
var _from_afar := false
## Where the body stood as the lock was shut, and the claim there ({} for none): trees and ore of any other claim, one's
## own too, are left alone.
var _home := Vector3.ZERO
var _claim := {}
var _resting := false
var _health := 0.0
var _beasts := {}
var _light := 1.0
var _look_clock := 0.0


func _init(g) -> void:
	game = g
	search = WorkSearch.new(g)


## Whether the setting is on.
func allowed() -> bool:
	return _wants("work_lock")


func _wants(key: String) -> bool:
	return game.settings == null or bool(game.settings.value(key, true))


## Whether work `what` goes on to the next thing by itself (SWITCHES).
func _goes_on(what: String) -> bool:
	return what != HOLD and (not SWITCHES.has(what) or _wants(SWITCHES[what]))


## Opens the lock: the work ends. With `text`, by itself, saying why.
func open(text := "") -> void:
	if not on:
		return
	on = false
	_leave()
	if text != "":
		game.hud.toast(text)
	Vibration.play(game, "unlock")
	changed.emit()


## Lets go of the thing worked now and of the way to it.
func _leave() -> void:
	var walk = game.controls.tap_walk
	if _walking:
		walk.stop()
	_walking = false
	_from_afar = false
	_job = {}


static func _middle(cell: Vector3i) -> Vector3:
	return (Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL


static func _cell_of(at: Vector3) -> Vector3i:
	return Vector3i((at / CELL).floor())


# --- What of the land the work takes ------------------------------------------------------


## Whether the tree in column `col` is felled next: a standing one the axe takes, not a young one, a stump or a trunk
## lying, in no claim but the one begun in, with no cup on it.
func _tree_fits(col: Vector2i) -> bool:
	var w = game.world
	var acts = game.actions
	if w.log_col(col.x, col.y) == 0 or Growth.stump_look(w, col) >= 0 or Growth.piece_look(w, col) >= 0:
		return false
	if not acts.has_crown(col) and not Trees.SPECIES[w.trees[col]].get("dead", false):
		return false
	var cell: Vector3i = acts.trunk_cell(game.character, col)
	return _round_home(cell) and not acts.too_hard(cell, _power("axe")) and not acts.young_tree(cell) \
		and _mine(cell, "harvest") and not _hung(col)


func _bush_fits(cell: Vector3i) -> bool:
	return _round_home(cell) and game.actions.ripe(cell, Bushes.TYPES[game.world.bushes[cell]]) and _mine(cell, "harvest")


func _ore_fits(cell: Vector3i) -> bool:
	return _round_home(cell) and Tools.can_dig(_tool("pickaxe"), game.world.get_cell(cell.x, cell.y, cell.z)) and _mine(cell, "build") \
		and not game.actions.water_holds(cell)


## Whether `cell` is near enough to where the lock was shut, and not one left alone.
func _round_home(cell: Vector3i) -> bool:
	return not _skip.has(cell) and Vector2(cell.x - _home.x / CELL, cell.z - _home.z / CELL).length() <= ROUND


## Whether the bush in `cell` bears berries this season, picked already or not.
func _bears(cell: Vector3i) -> bool:
	var b: Dictionary = Bushes.TYPES[game.world.bushes[cell]]
	return b.fruit != "" and Bushes.ripe_share(b, game.clock.season) > 0.0


## Whether a cup for sap hangs on the trunk in column `col`.
func _hung(col: Vector2i) -> bool:
	for e: Dictionary in game.placed.things:
		if Placed.rest_of(e.item) == Placed.ON_TRUNK and absi(e.cell.x - col.x) + absi(e.cell.z - col.y) == 1:
			return true
	return false


func _claim_at(cell: Vector3i) -> Dictionary:
	var land = game.actions.territory
	return land.claim_at(cell) if land != null else {}


## Whether the player may do `action` at `cell` and it is in no claim but the one the lock was shut in: one's own garden
## is not felled by the way.
func _mine(cell: Vector3i, action: String) -> bool:
	var claim := _claim_at(cell)
	if claim.is_empty():
		return true
	var land = game.actions.territory
	return is_same(claim, _claim) and land.allowed(claim, int(game.character.id), action)


# --- The tools ----------------------------------------------------------------------------


## The best tool of class `what` at hand: the one held, or the bag's best when the setting takes it (AutoTool).
func _tool(what: String) -> Dictionary:
	var c = game.controls
	var held: Dictionary = c.tool_record()
	var id := Tools.best_of(game.character.inventory, what) if c.auto_tool.on() else ""
	if id != "" and (held.tool != what or int(Tools.of(id).power) > int(held.power)):
		return Tools.of(id)
	return held


func _power(what: String) -> int:
	var t := _tool(what)
	return int(t.power) if t.tool == what else -1


## Whether the hand holds a tool of class `what` for `cell`, taking it out of the bag when it does not (AutoTool).
func _takes(cell: Vector3i, what: String) -> bool:
	var c = game.controls
	if c.tool_record().tool != what:
		c.auto_tool.for_cell(cell)
	return c.tool_record().tool == what


# --- What stops it, and rest --------------------------------------------------------------


## Notes what _alarm goes by as the work begins: the wounds, the beasts near and the light there are already.
func _watch() -> void:
	var walk = game.controls.tap_walk
	_health = walk.health_now()
	_beasts = walk.beasts_near()
	_light = walk.daylight()
	_look_clock = 0.0


## A wound, a beast come near or night falling opens the lock. True when it did.
func _alarm(delta: float) -> bool:
	var walk = game.controls.tap_walk
	var health: float = walk.health_now()
	if health < _health - 0.01:
		open("[walk_stopped_hurt]")
		return true
	_health = health
	_look_clock -= delta
	if _look_clock > 0.0:
		return false
	_look_clock = walk.LOOK_EVERY
	var near: Dictionary = walk.beasts_near()
	for id in near:
		if not _beasts.has(id):
			open("[walk_stopped_beast]")
			return true
	_beasts = near
	var light: float = walk.daylight()
	var care = game.controls.self_care
	if light < walk.DUSK and _light >= walk.DUSK and not care.lights_up():
		open("[walk_stopped_night]")
		return true
	_light = light
	return false


## Tired out, the body stands and rests.
func _rests() -> bool:
	var v = game.character.vitals
	var was := _resting
	if _resting:
		_resting = v.stamina < v.stamina_cap() * REST_TO
	else:
		_resting = not v.can({TREES: "chop", BERRIES: "gather", PLANTS: "gather", FISH: "swing"}.get(kind, "dig"))
	if _resting != was:
		changed.emit()
	return _resting


func resting() -> bool:
	return on and _resting
