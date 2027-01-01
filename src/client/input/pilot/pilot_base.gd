extends RefCounted
## The first part of the autopilot (Autopilot: pilot_base ← pilot_show ← pilot_look ← pilot_hands ← pilot_make ← pilot_body ← pilot_house ←
## pilot_bag ← autopilot): what it is about, how the body gets somewhere and what the hand holds. Everything goes the way a player's own
## tap goes: the body walks by TapWalk, the hands ask by Controls and the protocol's requests, so the server sees a player at
## work and nothing new. `game` is the Main node.

const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const Journal := preload("res://src/shared/log/journal.gd")

const CELL := WorldData.CELL
## A walk that brings the body no nearer for so long is given up, seconds; the way to a place far off takes longer to find.
const WALK_MOST := 40.0
## A thing not reached or not done is left alone for so long, ms.
const SKIP_MS := 240000
## From the feet up to the middle of the body, from where the hands reach (WorkHaul.BODY_MIDDLE).
const HANDS_UP := Vector3(0.0, 0.5, 0.0)

var game
var on := false
## What the panel says (Autopilot.changed): the thing it is after ("" for none) and what it does now, a key of the language
## with the thing it is done to, "" for none.
var goal := ""
var doing := ""
var doing_what := ""
## The autopilot was turned on or off, or what it says changed.
signal changed

## What the body is about now, {} for nothing: {"what": the work (Autopilot._do), "at": where (world units), "cell", …}.
var _job := {}
## Seconds to stand before anything else, and how long the job has been going on.
var _wait := 0.0
var _spent := 0.0
## Things left alone, by cell (or a beast's id): till when, Time.get_ticks_msec.
var _skip := {}
## The walk under way is the autopilot's own, and how it went: whether it came there, how long it goes on.
var _walking := false
var _came := false
var _walked := 0.0
## Walks in a row that led nowhere: the body may stand in a pit (PilotHands._run_climb).
var _no_ways := 0
var _rng := RandomNumberGenerator.new()


func _init(g) -> void:
	game = g
	_rng.randomize()


## Tells what the body does now (a key, and the thing it is done to).
func _tell(what: String, item := "") -> void:
	if what == doing and item == doing_what:
		return
	doing = what
	doing_what = item
	changed.emit()


func _feet() -> Vector3:
	return game.player.position


func _col() -> Vector2i:
	var p := _feet() / CELL
	return Vector2i(floori(p.x), floori(p.z))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _middle(cell: Vector3i) -> Vector3:
	return (Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL


## The middle of the top of ground `cell`, world units.
static func _top_of(cell: Vector3i) -> Vector3:
	return (Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL


func _walk():
	return game.controls.tap_walk


func _vitals():
	return game.character.vitals


func _bag():
	return game.character.inventory


func _trees() -> Dictionary:
	return game.world.trees


func _bushes() -> Dictionary:
	return game.world.bushes


# --- What is left alone -------------------------------------------------------------------


func _left_alone(key: Variant) -> bool:
	return int(_skip.get(key, 0)) > Time.get_ticks_msec()


func _leave_alone(key: Variant, ms := SKIP_MS) -> void:
	_skip[key] = Time.get_ticks_msec() + ms


## The job is over, done or not; the body stands a moment, as one looks round for what is next.
func _done(pause := 0.0) -> void:
	_stop_walk()
	_job = {}
	_spent = 0.0
	_wait = maxf(_wait, pause if pause > 0.0 else _rng.randf_range(0.1, 0.45))


## The job cannot be done: what it is about is left alone for a while.
func _give_up(why: String) -> void:
	Journal.info("game", "autopilot: %s given up: %s" % [_job.get("what", ""), why], true)
	_rethinks(why)
	if _job.get("what", "") == "take":
		# More of the same is as little to be had: too heavy, or no room for it.
		_leave_alone("take " + _job.item, 60000)
	if _job.has("key"):
		_leave_alone(_job.key)
	elif _job.has("cell"):
		_leave_alone(_job.cell)
	_done()


## A job given up as `why` tells: what is thought of it (PilotShow).
func _rethinks(_why: String) -> void:
	pass


# --- The way there ------------------------------------------------------------------------


func _stop_walk() -> void:
	if _walking:
		_walk().stop()
	_walking = false
	_walked = 0.0


## Whether the body is within `reach` (world units) of `at` now, `from` over its feet.
func _within(at: Vector3, reach: float, from := HANDS_UP) -> bool:
	return (_feet() + from).distance_to(at) <= reach


## Brings the body within `reach` (world units) of `at`, a frame of it: true once it is there. A place it cannot come to
## ends the job.
func _go(at: Vector3, reach: float, cell: Vector3i, delta: float) -> bool:
	if _within(at, reach):
		_stop_walk()
		_no_ways = 0
		return true
	var walk = game.controls.tap_walk
	if not _walking:
		if walk.walking():
			return false
		_came = false
		_walking = true
		_walked = 0.0
		walk.start(at, reach, cell, func() -> void: _came = true, true, false, true)
		return false
	_walked += delta
	if not walk.walking() or _walked > WALK_MOST:
		var came := _came
		_stop_walk()
		if came and _within(at, reach + CELL):
			# As near as it gets: the hands reach a little farther than the walk was asked to come.
			return true
		_give_up("no way there, %.1f cells off, came: %s" % [(_feet() + HANDS_UP).distance_to(at) / CELL, came])
		_no_ways += 1
	return false


## Turns the body to world point `at`.
func _face(at: Vector3) -> void:
	var d := Vector2(at.x - _feet().x, at.z - _feet().z)
	if d.length() > 0.05:
		game.player.facing = SpriteSheet.direction_of(d)


# --- What the hand holds and the bag has --------------------------------------------------


## Item `id` ("" for bare hands) into the hand in use.
func _hold(id: String) -> void:
	if game.controls.held() != id:
		game.controls.put_in_hand(id, -1, false)


## Whether `id` is something to sleep on (`bedding`; 1 is none).
static func _is_bed(id: String) -> bool:
	return float(Items.get_item(id).get("bedding", 1.0)) > 1.0


func _has(id: String) -> int:
	return game.character.count(id)


## The slot of the bag with the item that `rank` (a call of an item id) puts highest, over 0; -1 for none.
func _slot(rank: Callable) -> int:
	var best := -1
	var most := 0.0
	var slots: Array = game.character.slots()
	for i in slots.size():
		if slots[i] is Array:
			var r: float = rank.call(slots[i][0])
			if r > most:
				most = r
				best = i
	return best


## Whether the body has the strength for `action` (Vitals.COSTS); without it stands and rests a while.
func _able(action: String) -> bool:
	var v = game.character.vitals
	if v.can(action) and v.stamina > 6.0:
		return true
	_tell("[pilot_rests]")
	_wait = 3.0
	return false


## The thing set down nearest the body that `fits` (a call of its record), within `far` cells; {} for none.
func _placed_near(fits: Callable, far: float) -> Dictionary:
	var best := {}
	var best_way := far * CELL
	for e: Dictionary in game.placed.things:
		if e.get("item", "") == "" or _left_alone(e.cell):
			continue
		var way := _flat(Placed.center(e), _feet())
		if way < best_way and fits.call(e):
			best_way = way
			best = e
	return best


## Whether the player may do `action` at `cell` (the land of others is left alone).
func _may(cell: Vector3i, action := "harvest") -> bool:
	var land = game.actions.territory
	if land == null:
		return true
	if action == "build" and not _on_open_land(cell):
		return false
	var claim: Dictionary = land.claim_at(cell)
	return claim.is_empty() or land.allowed(claim, int(game.character.id), action)


## Whether cell `cell` lies out of the land a server keeps round its start (Peace), where nobody digs or builds.
func _on_open_land(cell: Vector3i) -> bool:
	var peace = game.land.peace
	return peace.lets_build(cell)
