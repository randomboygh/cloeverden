extends RefCounted
## The first part of the rules of the hands (world_actions.gd, which says what `who`
## gives and what a swing returns): the state they work on, the signals that tell the views
## what changed, and the helpers every other part uses: reach, where a thing let go comes
## to lie, a block put as a player builds it, the time a skilled hand takes, what the land's
## owner allows, and the skill learnt from a work.
##
## The rules are one script split by topic (decision 168, as decision 145): actions_base.gd
## <- actions_gather.gd <- actions_fight.gd <- actions_water.gd <- actions_dig.gd <-
## actions_build.gd <- actions_farm.gd <- actions_nature.gd <- actions_tame.gd <- actions_catch.gd <-
## actions_leister.gd <- actions_pond.gd <- actions_boat.gd <- world_actions.gd; each part extends the one before and
## calls only what it or an earlier part defines, and callers know only world_actions.gd.

const Tools := preload("res://src/shared/content/tools.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Stock := preload("res://src/shared/game/placed/stock.gd")
const CELL := WorldData.CELL
## How far from the body a thing on the ground or a placed thing is taken or used, in
## world units (five cells, half of Tools.PLACE_REACH; Gathering.REACH), and what the rules
## let pass over it and over a tool's reach: the body the server knows lags a step
## behind the player's (С6, plan/architecture/server.md).
const HAND_REACH := 2.5
## The same for what stores things: a chest, a boat's cargo, the bags of a tame animal, as far as one crafts from them.
const STORE_REACH := Stock.REACH
const REACH_SLACK := 1.5
## A cracked cell (building decay, WorldData.cracks) takes this share of a swing to break.
const CRACKED_SWING := 0.5
## The share of the time a cracked cell dug gives its item back (decision 5A: about half).
const CRACKED_YIELD := 0.5
const Dice := preload("res://src/shared/game/dice.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
## Cell `cell` changed (dug, filled, cut down to another material, a tree fell through it,
## a bush on it went): what is drawn around it is built again.
signal cell_changed(cell: Vector3i)
## Cells changed together whose redraw goes by fewer cell_changed (a felled tree: its trunk
## and crown, drawn again column by column from each column's lowest cell): the server
## still sends each of them to the clients' copies of the world (PlayerLink).
signal cells_set(cells: Array[Vector3i])
## One of the people, `who`, met an animal or a plant (`kind` "creatures" or "plants", its
## id) by `fact` (Knowledge.CREATURE_FACTS, PLANT_FACTS): the session notes it (Notice.met).
signal met(who, kind: String, id: String, fact: String)
## One of the people, `who`, did `deed` with `id`: a word of the ways of collectible cards ("harvest", "giant",
## "crossing", "found", "caught", "training"; Cards). The session gives the parts of its cards (CardDeeds).
signal did(who, deed: String, id: String)
var world
## The clock: `season` (0 spring .. 3 winter) and `day`.
var clock
## The rules of play (Rules): `free_build` (building takes nothing from the bag; digging
## gives as ever).
var rules
## The land claimed (Territory): what a player may do in another's; none in tests that
## have no claims.
var territory
## The players in the world (Session.players): blows and shots at them (ActionsFight), the
## owner of a sack another takes whole (ActionsGather._take); none in a copy.
var people: Array = []
## The forest fire (Wildfire): what a burning shot sets alight.
var wildfire
## The zip lines (Zips), null for none: a rope arrow carries a rope tied to a post over (ActionsFight.shoot).
var zips
## Players fighting players (Fights): for blows and shots at them (ActionsFight), and for a stranger's sack taken
## (ActionsGather._take); none in a copy.
var fights
## The cells players built, and those of them dug out again: digging a block a player
## built teaches nothing, nor building again where one was dug (the same block put and
## dug over and over is no useful work). Not kept in the save; past BUILT_KEPT cells the
## oldest half is forgotten (audit GAME-112).
var _built := {}
var _undone := {}
const BUILT_KEPT := 16384


func _init(w, c, r) -> void:
	world = w
	clock = c
	rules = r


## Seconds a swing of tool `t` at cell `c` takes (Tools.swing_time): a cracked one
## (building decay) breaks in CRACKED_SWING of it.
func cell_swing(t: Dictionary, c: Vector3i) -> float:
	var swing := Tools.swing_time(t, world.get_cell(c.x, c.y, c.z))
	return swing * CRACKED_SWING if world.is_cracked(c.x, c.y, c.z) else swing


## What the hands did: they swing again in `seconds`, the body plays work `kind` ("" for
## the tool's own) toward `at` (world units), and bits of material `stuff` fly off there
## (-1 for none; see Effects.burst).
static func _work(seconds: float, kind: String, at: Vector3, stuff := -1) -> Dictionary:
	return {"swing": seconds, "work": kind, "time": seconds, "at": at, "stuff": stuff}


## Swing `done` marked as work `kind` others may join (Crews: "chop", "dig", "build"; its
## "crew"); an empty one stays as it is.
static func crewed(done: Dictionary, kind: String) -> Dictionary:
	if done.has("work"):
		done.crew = kind
	return done


## Whether `cell` is farther than `reach` cells from `who`.
func too_far(who, cell: Vector3i, reach: int) -> bool:
	var center := (Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL
	var at: Vector3 = who.position
	return center.distance_to(at + Vector3(0.0, 0.5, 0.0)) > reach * CELL


## Whether world point `at` is within the hand's reach of `who` (HAND_REACH with the
## slack): a thing on the ground, a placed thing; with `store` one that stores things (STORE_REACH).
static func within_hand(who, at: Vector3, store := false) -> bool:
	var from: Vector3 = who.position
	return at.distance_to(from + Vector3(0.0, 0.5, 0.0)) <= (STORE_REACH if store else HAND_REACH) + REACH_SLACK


## Where a thing let go in `cell` comes to lie: on the ground under it, in world units.
func floor_under(cell: Vector3i) -> Vector3:
	var y := cell.y
	while y > 1 and y > cell.y - 64 and not world.is_solid(cell.x, y - 1, cell.z):
		y -= 1
	var h: float = world.ground_height(cell.x + 0.5, cell.z + 0.5)
	var at := Vector3(cell.x + 0.5, h if h >= y - 1 and h <= y else float(y), cell.z + 0.5)
	return at * CELL


## A bush disappears when its cell is filled or the ground under it is dug.
static func bushes_lose_ground(w, cell: Vector3i) -> void:
	for c in [cell, cell + Vector3i.UP]:
		if w.bushes.has(c):
			w.remove_bush(c)


## Puts `block` into `cell` as a player builds it, of `form` (WorldData.forms: a slope or
## stairs; 0 a cube); true when it is new work for the skill of building: not where a
## block a player built was dug out (see _built).
func build_cell(cell: Vector3i, block: int, form := 0) -> bool:
	world.set_cell(cell.x, cell.y, cell.z, block)
	world.set_form(cell.x, cell.y, cell.z, form)
	_changed(cell)
	return _is_new(cell)


## Remembers that a player built in `cell` (_built): whether it is new work, no block a player built dug out there.
func _is_new(cell: Vector3i) -> bool:
	_built[cell] = true
	_bound(_built)
	return not _undone.has(cell)


## Drops the oldest half of `d` once it holds BUILT_KEPT keys (a dictionary keeps the
## order keys came in).
static func _bound(d: Dictionary) -> void:
	if d.size() < BUILT_KEPT:
		return
	var keys := d.keys()
	for i in keys.size() / 2:
		d.erase(keys[i])


## The seconds a work of `role` (SkillSet) by `who` takes that would take `seconds` with no
## skill; `learn` of them go to the skill as points (0 for work that taught nothing).
func skilled(who, role: String, seconds: float, learn := 1.0) -> float:
	var sk = who.get("skills")
	if sk == null:
		return seconds
	sk.gain(role, seconds * learn)
	return seconds * sk.pace(role)


## The points of the skill of building `fresh` new blocks, roads, fences or things teach: its `each` for one, however long
## the swing was (decision 255).
static func building_points(fresh: int) -> float:
	return fresh * float(Skills.of_role("build").get("each", 0.0))


## The seconds a swing of building by `who` takes that would take `seconds` with no skill (skilled); it teaches the points
## of the `fresh` blocks, roads, fences or things it set where none stood before.
func building(who, seconds: float, fresh: int) -> float:
	var sk = who.get("skills")
	if sk != null:
		sk.gain("build", building_points(fresh))
	return skilled(who, "build", seconds, 0.0)


## What the hands did (_work), for the rules of other modules.
func work(seconds: float, kind: String, at: Vector3, stuff := -1) -> Dictionary:
	return _work(seconds, kind, at, stuff)


func _changed(cell: Vector3i) -> void:
	bushes_lose_ground(world, cell)
	cell_changed.emit(cell)


## Cells `cells` become material `m` as the land's own, not somebody's work (a stone fallen from the sky, Meteor).
func lay_natural(cells: Array[Vector3i], m: int) -> void:
	for cell in cells:
		world.set_cell(cell.x, cell.y, cell.z, m)
		world.set_natural(cell.x, cell.y, cell.z, true)
	world.refresh_shapes()
	cells_set.emit(cells)
	for cell in cells:
		_changed(cell)


# --- Trees -------------------------------------------------------------------------


## Whether `who` may do `action` (Territory.ACTIONS) at `cell` (a word to them if not).
func territory_allows(who, cell: Vector3i, action: String) -> bool:
	return _may(who, cell, action)


func _may(who, cell: Vector3i, action: String) -> bool:
	return territory == null or territory.may(who, cell, action)


## The cells of `cells` where `who` may do `action`.
func _allowed(who, cells: Array[Vector3i], action: String) -> Array[Vector3i]:
	if territory == null:
		return cells
	var out: Array[Vector3i] = []
	for c in cells:
		if territory.may(who, c, action):
			out.append(c)
	return out


## The points of a whole thing done (a beast killed, a fish caught) to the skill of work
## `role` of `who`.
static func _learn_each(who, role: String) -> void:
	var sk = who.get("skills")
	if sk != null:
		sk.gain_each(role)


## Whether the skill of work `role` of `who` gives one more this time (SkillSet.extra).
static func _extra(who, role: String) -> bool:
	var sk = who.get("skills")
	return sk != null and sk.extra(role)


## The blow a tool of `power` deals in the hands of `who` at work `role`: the power,
## more only where the skill says so (SkillSet.blow: hunting's `might`).
static func _blow(who, role: String, power: int) -> int:
	var sk = who.get("skills")
	return maxi(1, power) if sk == null else sk.blow(role, power)


## Gives `n` of `id` of quality `q` gathered by `who`: false when none fits (the bag is
## full, nothing taken); what fits goes in, the rest lies at the feet (2026-12-03 audit
## GAME-106: a partial fit lost the rest).
static func _give_gathered(who, id: String, n: int, q: int) -> bool:
	var got: int = who.give(id, n, 0, q)
	if got <= 0:
		return false
	if got < n:
		who.lay(id, Inventory.drop_data(Inventory.stack(id, n - got, 0, null, q)))
	return true


## The quality of what `who` gets from the world by work `role` now (Quality.by_hand_of:
## the tool in hand and the skill).
static func _got(who, role: String) -> int:
	return Quality.by_hand_of(who, role)


## `who` gets one of thing `id` straight out of the world into the bag (an insect netted): of a collection, it is measured
## (Specimens), and the book keeps the largest of its kind, a fine one's as it comes into the bag (Workshop). How many went
## in, 0 with no room for it.
func _come(who, id: String) -> int:
	var one := Specimens.come(id, Dice.unit())
	var got: int = who.give(id, 1, 0, Inventory.NORMAL, one[1])
	if got > 0 and one[0] > 0 and one[1] == "":
		met.emit(who, "records", id, str(one[0]))
	return got


## The skill a tree or a bush worked with tool `t` teaches (see gather): an axe fells,
## a shovel digs out, hands and the rest gather.
static func _gather_role(t: Dictionary) -> String:
	if Tools.can_gather(t):
		return "gather"
	if Tools.can_chop(t):
		return "chop"
	if Tools.can_dig_out(t):
		return "dig"
	return "gather"
