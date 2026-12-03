extends RefCounted
## Holes in the ice (the user's ask of 2026-11-15, winter fishing): a tool of class `ice`
## (an ice pick, an auger) cuts one in frozen water at least DEEP cells deep, in HOLE_WORK
## blows of a tool of power 1 (one of power p takes HOLE_WORK / p, at least one). An open
## hole is open water (WorldData.ice_holes, frozen_at): a line is cast into it and the fish
## under the ice come to it, and a body over it falls into the water. It skins over
## SKIN_DAYS after it was cut, and one blow breaks the crust again. The water thawed, the
## holes are gone. A step of the session (Session.step_things); what changed it tells by
## `changed` (PlayerLink sends the holes, Protocol.ICE_HOLES). The holes are saved with the
## world ("ice_holes" of world.json: to_saved, from_saved).
## Thin ice (backlog 2a, decision 201): while the water still freezes, the rim of the ice by
## its edge (WorldCells.thin_ice) cracks under a player standing or walking on it and gives
## way after BREAK_SECONDS on it, the columns round the feet that are thin too opening as
## holes: the body falls into the icy water (Warmth.ICE_WATER). Only players (step_thin);
## the animals do not break it (decision 199).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")

## Blows of a tool of power 1 a hole takes; a crust takes one.
const HOLE_WORK := 4
## Days a hole stays open before a crust grows over it.
const SKIN_DAYS := 1.0
## The least water under the ice where a hole is cut, in cells (the ice cell and one more:
## the fish swim under the ice there, Wildlife.under_ice).
const DEEP := 2
## Holes kept at most; the oldest crusts go first.
const MOST := 256
## Seconds on thin ice before it gives way; off it, the strain eases as fast.
const BREAK_SECONDS := 2.5
## How far round the feet the thin ice breaks too, in cells.
const BREAK_REACH := 1
## The warmth (Vitals.warmth, of Vitals.MAX) the icy water takes from one falling through
## at once; in it the body cools as Warmth.ICE_WATER says.
const PLUNGE := 20.0
## Seconds between two looks for holes to skin over.
const CHECK_EVERY := 2.0

## The holes or their crusts changed (cut, skinned over, gone with the ice).
signal changed

var world
var clock
## Blows so far into the ice of each column being cut (Vector2i -> blows of power 1).
var _blows := {}
## The strain on the thin ice under each player (the character -> seconds on it).
var _strain := {}
# The first look waits for the clock to tell whether the water is frozen (a world loaded).
var _wait := CHECK_EVERY


## Why the ice of column `col` cannot be cut ("" when it can): a key for the player.
func why_not(col: Vector2i) -> String:
	if not world.frozen_at(col.x, col.y) and not world.ice_holes.has(col):
		return "[the_water_is_not_frozen]"
	var bits: int = world.water_col(col.x, col.y)
	if bits == 0:
		return "[no_ice_here]"
	var top := WorldData.top_level(bits)
	if world.surface_y(col.x, col.y) != top + 1 and not is_open(col):
		# Something stands on the ice (a block put there).
		return "[no_ice_here]"
	if top + 1 < DEEP or world.get_cell(col.x, top - (DEEP - 1), col.y) != Mat.WATER:
		return "[the_ice_lies_on_the_bottom]"
	return ""


## Whether column `col` has an open hole.
func is_open(col: Vector2i) -> bool:
	return world.ice_holes.get(col, -1.0) >= 0.0


## Whether column `col` has a crust over a hole.
func is_crust(col: Vector2i) -> bool:
	return world.ice_holes.get(col, 0.0) < 0.0


## A blow of a tool of `power` at the ice of column `col` (see why_not first): true when
## the hole is open after it (a crust breaks at one blow).
func cut(col: Vector2i, power: int) -> bool:
	if is_open(col):
		return true
	var need := 1 if is_crust(col) else HOLE_WORK
	var done: int = _blows.get(col, 0) + maxi(power, 1)
	if done < need:
		_blows[col] = done
		return false
	_blows.erase(col)
	if world.ice_holes.size() >= MOST and not world.ice_holes.has(col):
		_forget_oldest()
	world.ice_holes[col] = clock.now() if clock != null else 0.0
	changed.emit()
	return true


func _forget_oldest() -> void:
	var oldest = null
	var when := INF
	for col: Vector2i in world.ice_holes:
		var t: float = world.ice_holes[col]
		# A crust (-1) goes before any open hole.
		if t < when:
			when = t
			oldest = col
	if oldest != null:
		world.ice_holes.erase(oldest)


## The holes for `delta` seconds: open ones SKIN_DAYS old skin over; thawed water, or a
## world not frozen, takes them all.
func step(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_EVERY
	if world.ice_holes.is_empty():
		_blows.clear()
		return
	if not world.icy():
		world.ice_holes.clear()
		_blows.clear()
		changed.emit()
		return
	var now: float = clock.now() if clock != null else 0.0
	var skinned := false
	for col: Vector2i in world.ice_holes:
		var t: float = world.ice_holes[col]
		if t >= 0.0 and now - t >= SKIN_DAYS:
			world.ice_holes[col] = -1.0
			skinned = true
	if skinned:
		changed.emit()


## The holes as a list for the network: [[x, z, open], …].
func to_list() -> Array:
	var out := []
	for col: Vector2i in world.ice_holes:
		out.append([col.x, col.y, world.ice_holes[col] >= 0.0])
	return out


## The holes for world.json: [[x, z, day cut or -1 for a crust], …].
## The players for `delta` seconds on thin ice (WorldCells.thin_ice): one standing on it
## hears it crack (Character.say; the book's `thin_ice` event, Notice, asks on_thin) and after BREAK_SECONDS
## falls through. One afloat, swimming, in the air or dead is not on it.
func step_thin(delta: float, players: Array) -> void:
	if world.water_frozen or world.ice_spread <= 0.0:
		_strain.clear()
		return
	for who in _strain.keys():
		if not players.has(who):
			_strain.erase(who)
	for who in players:
		var col = _thin_under(who)
		var was: float = _strain.get(who, 0.0)
		if col == null:
			if was > 0.0:
				var left := was - delta
				if left > 0.0:
					_strain[who] = left
				else:
					_strain.erase(who)
			continue
		if was <= 0.0:
			who.say("[the_ice_cracks_underfoot]")
		var now := was + delta
		if now < BREAK_SECONDS:
			_strain[who] = maxf(now, 0.001)
			continue
		_strain.erase(who)
		break_at(col)
		if who.vitals.cold:
			who.vitals.warmth = maxf(0.0, who.vitals.warmth - PLUNGE)
		who.say("[the_ice_gave_way]")


## Whether the player `who` has felt thin ice under the feet lately (its strain not eased).
func on_thin(who) -> bool:
	return _strain.has(who)


## The column of thin ice the player `who` stands on, or null.
func _thin_under(who):
	if who.body == null or who.riding != "" or who.is_dead() or not who.body.on_ground or who.body.swimming:
		return null
	var p: Vector3 = who.position / WorldData.CELL
	var col := Vector2i(floori(p.x), floori(p.z))
	if not world.thin_ice(col.x, col.y) or not who.body.on_ice(p):
		return null
	return col


## The thin ice at column `col` and round it within BREAK_REACH gives way: each column of
## it there opens as a hole.
func break_at(col: Vector2i) -> void:
	var now: float = clock.now() if clock != null else 0.0
	for dz in range(-BREAK_REACH, BREAK_REACH + 1):
		for dx in range(-BREAK_REACH, BREAK_REACH + 1):
			var c := col + Vector2i(dx, dz)
			if c != col and not world.thin_ice(c.x, c.y):
				continue
			if world.ice_holes.size() >= MOST and not world.ice_holes.has(c):
				_forget_oldest()
			world.ice_holes[c] = now
	changed.emit()


func to_saved() -> Array:
	var out := []
	for col: Vector2i in world.ice_holes:
		out.append([col.x, col.y, world.ice_holes[col]])
	return out


## The holes saved (to_saved) back into the world, checked.
func from_saved(list: Array) -> void:
	world.ice_holes.clear()
	for e in list:
		if e is Array and e.size() == 3 and (e[0] is int or e[0] is float) and (e[1] is int or e[1] is float) \
				and (e[2] is int or e[2] is float) and world.ice_holes.size() < MOST:
			world.ice_holes[Vector2i(int(e[0]), int(e[1]))] = maxf(float(e[2]), -1.0)
	changed.emit()


## The holes the server sent (Protocol.ICE_HOLES) into world `w`, checked.
static func take_list(w, list: Array) -> void:
	w.ice_holes.clear()
	for e in list:
		if e is Array and e.size() == 3 and e[0] is int and e[1] is int and w.ice_holes.size() < MOST:
			w.ice_holes[Vector2i(e[0], e[1])] = 0.0 if bool(e[2]) else -1.0
