extends RefCounted
## Sacks of deaths lying where nobody gets to them (backlog 2р item 3, decision 228): in water deeper
## than a man is tall or under the ice, on ground that burns (lava), in a cell a body does not fit in
## (built over, a thing set down there). Such a sack is taken on to the nearest dry cell one can stand on
## that a way leads to: over water, lava and the ground by steps of a level up or down, through no wall
## and no shut door (_go). Where walls stand round it (a well, a crater, a lake under cliffs) that is the
## land over the lowest and nearest of them (_edge). With none within FAR it stays: on the open sea it
## floats where the bag was lost.
## The sacks in the chunks held are looked at every Session.SACK_CHECK (look_round), so one left on the ice
## goes ashore at the thaw, and one of an older save too; a death's own at once (fell). A search goes over
## the columns ring by ring, the nearest first, a share of a frame at a time (step), also while the death
## screen holds the world: the runner calls it.
## The marks of the maps and the death screen of its owner follow a sack (Character.sack_lies).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Items := preload("res://src/shared/content/items.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const Journal := preload("res://src/shared/log/journal.gd")

const CELL := WorldData.CELL
## Water deeper than this over its bottom (cells) keeps a sack from the hands; in shallower it lies on
## the bottom.
const DEEP := Body.HEIGHT
## How far (cells, straight) from a sack dry ground is looked for: within the land made round a player
## (Session.ZONE).
const FAR := 64
const WIDE := 2 * FAR + 1
## How many cells of way a level up to the land over a wall counts for.
const UP_COST := 4
## Levels a column holds in a search's list (WorldData: at most 62).
const LEVELS := 64
## Microseconds a frame a search takes: in play, while the world stands behind the death screen or the
## menu, and at once on a death.
const STEP_US := 500
const HELD_US := 2000
const FELL_US := 4000
## Milliseconds until a sack no dry ground was found for is searched for again: where the land round it
## was not all made yet, and where it was.
const AGAIN_MS := 10000
const LATER_MS := 300000
## Two days of the clock (Clock.now) this close are the same: a saved one comes back rounded.
const SAME_DAY := 1e-4
const WAYS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


## A search for dry ground round a sack.
class Search extends RefCounted:
	## Which sack: where it lies (world units) and the day it is gone.
	var at := Vector3.ZERO
	var ends := 0.0
	## Its column, and how high (cells) it floats there when no dry ground is found, below 0 out of water.
	var x := 0
	var z := 0
	var floats := -1.0
	## The columns come to, and those to go on from by their distance (whole cells): the column's place
	## in `seen` times LEVELS, and the level of the feet there. `taken` of each ring were gone on from.
	var seen := PackedByteArray()
	var rings: Array[PackedInt32Array] = []
	var taken := PackedInt32Array()
	var ring := 0
	## Where it goes: a dry cell, else the best land over the walls met and what that counts for.
	var to := Vector3.INF
	var cost := 1 << 30
	## It came to land not made yet.
	var cut := false
	var columns := 0
	var us := 0


## The things lying in chunk `key` changed (WorldActions.drops_changed).
signal drops_changed(key: Vector2i)

var world
## The things placed (Placed), and the characters playing (Session.players).
var placed
var players: Array = []
## The body tried in a cell.
var _probe := Body.new()
## The sacks still to be looked at ([where, the day it is gone]), and the searches, the first going on.
var _looks: Array = []
var _searches: Array[Search] = []
## Until when (Time.get_ticks_msec) a sack is not searched for again, by [where, the day it is gone].
var _rest := {}


## The sacks `lying` in the chunks held, [where, the day it is gone] each, are to be looked at
## (Session.look_at_sacks).
func look_round(lying: Array) -> void:
	if _looks.is_empty():
		_looks = lying
	var now := Time.get_ticks_msec()
	for k: Array in _rest.keys():
		if _rest[k] <= now:
			_rest.erase(k)


## `who` died just now: their sack is looked at at once, and dry ground looked for (FELL_US), before the
## death screen comes up and holds the world.
func fell(who) -> void:
	if who.sacks.is_empty() or who.sack_ends.size() != who.sacks.size() or not who.death.get("sack") is Array:
		return
	_look(who.sacks[-1], who.sack_ends[-1], true)
	_search(Time.get_ticks_usec() + FELL_US)


## Goes on with the looks and the searches for `us` microseconds (Runner, every frame).
func step(us: int) -> void:
	if _looks.is_empty() and _searches.is_empty():
		return
	var until := Time.get_ticks_usec() + us
	while not _looks.is_empty():
		var l: Array = _looks.pop_back()
		_look(l[0], l[1])
		if Time.get_ticks_usec() >= until:
			return
	_search(until)


## Whether a search goes on.
func searching() -> bool:
	return not _searches.is_empty()


static func _timed(d: Array) -> bool:
	return d[0] == Items.SACK and d.size() > 4 and (d[4] is float or d[4] is int)


## The chunk and the place in its list of the sack lying at `at` till day `ends`, [] when it is gone.
func _find(at: Vector3, ends: float) -> Array:
	var key := WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL))
	var list: Array = world.drops.get(key, [])
	for i in list.size():
		if _timed(list[i]) and list[i][1].distance_to(at) < 0.01 and absf(float(list[i][4]) - ends) < SAME_DAY:
			return [key, i]
	return []


# --- A look at a sack ---------------------------------------------------------------------


## Looks at the sack lying at `at` till day `ends`: its owner's marks follow it, it falls to the ground or
## the bottom under it, and out of the hands' reach dry ground is searched for (`first`: before the others).
func _look(at: Vector3, ends: float, first := false) -> void:
	var found := _find(at, ends)
	if found.is_empty():
		return
	var d: Array = world.drops[found[0]][found[1]]
	_follow(d)
	for s in _searches:
		if s.at == d[1] and s.ends == float(d[4]):
			return
	var x := floori(at.x / CELL)
	var z := floori(at.z / CELL)
	# The land round it is not made yet: a body would seem stopped by it.
	for w: Vector2i in WAYS:
		if world.chunk_at(x + w.x, z + w.y) == null:
			return
	var y := clampi(floori(at.y / CELL + 0.01), 1, world.size_y - 1)
	var open := _open(x, z)
	var wet: int = world.water_col(x, z)
	# The first cell from its own down that is not open: water it lies in or over?
	var under := y if not (open >> y & 1) else WorldData.top_level(~open & ((1 << y) - 1))
	var level := y
	var floats := -1.0
	if under >= 0 and wet >> under & 1:
		var top := _surface(wet, under)
		var bottom := WorldData.top_level(~(open | wet) & ((1 << under) - 1)) + 1
		var surface: float = top + (world.water_top(top) if open >> (top + 1) & 1 else 1.0)
		if world.frozen_at(x, z):
			surface = top + world.ice_top(x, top, z)
			if at.y / CELL > surface - 0.05:
				_lay_at(found, surface)
				return
		elif surface - bottom <= DEEP:
			_lay_at(found, bottom)
			return
		level = top + 1 if open >> (top + 1) & 1 else top
		floats = surface
	else:
		var h: float = world.ground_height(at.x / CELL, at.z / CELL, y)
		if h >= 0.0:
			if not _burns(x, floori(h - 0.01), z) and _stands(Vector3(at.x / CELL, h, at.z / CELL), 0.5).is_finite():
				_lay_at(found, h)
				return
			level = maxi(1, ceili(h - 0.01))
	if _rest.has([d[1], float(d[4])]):
		return
	var s := Search.new()
	s.at = d[1]
	s.ends = float(d[4])
	s.x = x
	s.z = z
	s.floats = floats
	_begin(s, level)
	if first:
		_searches.push_front(s)
	else:
		_searches.append(s)


## The sack `found` (_find) lies at height `h` (cells) of its column.
func _lay_at(found: Array, h: float) -> void:
	var at: Vector3 = world.drops[found[0]][found[1]][1]
	if absf(at.y - h * CELL) > 0.01:
		_move(found, Vector3(at.x, h * CELL, at.z))


## The sack `found` (_find) goes to `to` (world units) as it is, and its owner's marks with it.
func _move(found: Array, to: Vector3) -> void:
	var d: Array = world.take_drop(found[0], found[1])
	var grave: Dictionary = d[5] if d.size() > 5 and d[5] is Dictionary else {}
	var laid: Array = world.add_drop(d[0], to, d[2], d[3], float(d[4]), grave)
	if not laid.is_empty():
		_follow(laid)
	drops_changed.emit(found[0])
	var key := WorldData.chunk_key(floori(to.x / CELL), floori(to.z / CELL))
	if key != found[0]:
		drops_changed.emit(key)


## The marks of the owner of sack `d`, playing now, show where it lies: it was moved, or was while they
## were away. A sack without an owner's number (single player, an older save) is known by its day alone.
func _follow(d: Array) -> void:
	var by := int(d[5].get("by", 0)) if d.size() > 5 and d[5] is Dictionary else 0
	for who in players:
		if by != 0 and who.get("id") != by:
			continue
		for i in mini(who.sacks.size(), who.sack_ends.size()):
			if absf(who.sack_ends[i] - float(d[4])) < SAME_DAY and who.sacks[i].distance_to(d[1]) > 0.01:
				who.sack_lies(i, d[1])


# --- The search -----------------------------------------------------------------------------


## The searches go on till `until` (Time.get_ticks_usec).
func _search(until: int) -> void:
	while not _searches.is_empty():
		var s := _searches[0]
		var t := Time.get_ticks_usec()
		var done := _go(s, until)
		s.us += Time.get_ticks_usec() - t
		if not done:
			return
		_searches.pop_front()
		_end(s)
		if Time.get_ticks_usec() >= until:
			return


## Search `s` is over: the sack goes where it found, floats on the water it lies in, or stays.
func _end(s: Search) -> void:
	var found := _find(s.at, s.ends)
	if found.is_empty():
		return
	var to := s.to
	if not to.is_finite():
		to = s.at if s.floats < 0.0 else Vector3(s.at.x, s.floats * CELL, s.at.z)
		_rest[[to, s.ends]] = Time.get_ticks_msec() + (AGAIN_MS if s.cut else LATER_MS)
	if to.distance_to(s.at) > 0.01:
		_move(found, to)
	Journal.info("game", "a death's sack %s: %d columns looked at in %.1f ms" % [
		"moved %.1f m to dry ground" % to.distance_to(s.at) if s.to.is_finite() else "stays, no dry ground near", s.columns, s.us / 1000.0])


## The search `s` starts in the sack's own column, the feet at level `level`.
func _begin(s: Search, level: int) -> void:
	s.seen.resize(WIDE * WIDE)
	s.taken.resize(FAR + 1)
	for r in FAR + 1:
		s.rings.append(PackedInt32Array())
	s.seen[FAR * WIDE + FAR] = 1
	s.rings[0].append((FAR * WIDE + FAR) * LEVELS + level)
	# Built over: the first place to stand over it.
	var open := _open(s.x, s.z)
	if not (open >> level & 1) and not (world.water_col(s.x, s.z) >> level & 1):
		var feet := open & (open >> 1) & ~(open << 1) & ~((1 << (level + 1)) - 1)
		if feet != 0:
			_offer(s, s.x, s.z, WorldData.top_level(feet & -feet), level, 0)


## Goes on with search `s` till `until` (Time.get_ticks_usec); true when it is over. The columns are taken
## the nearest to the sack first, so the first dry cell come to is the nearest; the land over a wall
## (`s.cost`) waits till nothing nearer is left.
func _go(s: Search, until: int) -> bool:
	while s.ring <= FAR and s.ring < s.cost:
		# In the order they were come to: the straight way first.
		var k := s.taken[s.ring]
		if k >= s.rings[s.ring].size():
			s.ring += 1
			continue
		var v := s.rings[s.ring][k]
		s.taken[s.ring] = k + 1
		s.columns += 1
		var i := v / LEVELS
		var g := v % LEVELS
		var x := s.x + i % WIDE - FAR
		var z := s.z + i / WIDE - FAR
		var c: WorldData.Chunk = world.chunk_at(x, z)
		if c == null:
			s.cut = true
			continue
		var col := WorldData.col_of(x, z)
		if not (c.water[col] >> (g - 1) & 1):
			var to := _lies(s, x, z, g)
			if to.is_finite():
				s.to = to
				return true
		_spread(s, x, z, g, c.air[col] | c.leaf[col])
		if s.columns % 8 == 0 and Time.get_ticks_usec() >= until:
			return false
	return true


## The columns beside x, z come to from the feet's level `g` there (`own`: its open cells).
func _spread(s: Search, x: int, z: int, g: int, own: int) -> void:
	var climbs := own >> (g + 1) & 3 == 3
	for w: Vector2i in WAYS:
		var nx := x + w.x
		var nz := z + w.y
		var dx := nx - s.x
		var dz := nz - s.z
		var far := dx * dx + dz * dz
		if far > FAR * FAR:
			continue
		var i := (dz + FAR) * WIDE + dx + FAR
		if s.seen[i] != 0:
			continue
		var c: WorldData.Chunk = world.chunk_at(nx, nz)
		if c == null:
			s.cut = true
			continue
		var col := WorldData.col_of(nx, nz)
		var open: int = c.air[col] | c.leaf[col]
		var wet: int = c.water[col]
		var l := -1
		if open >> g & 1:
			# Ground or water at the feet, or a level lower.
			if not (open >> (g - 1) & 1):
				l = g
			elif g > 1 and not (open >> (g - 2) & 1):
				l = g - 1
		elif wet >> g & 1:
			l = _afloat(open, wet, g)
		elif climbs and open >> (g + 1) & 1:
			l = g + 1
		elif climbs and wet >> (g + 1) & 1:
			l = _afloat(open, wet, g + 1)
		var ring := floori(sqrt(far))
		if l < 0 or not (wet >> (l - 1) & 1 or wet >> l & 1 or open >> (l + 1) & 1):
			_edge(s, nx, nz, g, ring, open, c.wild[col])
			continue
		# What stands higher than a man jumps (a shut door, a fence, a cupboard) is a wall.
		if not world.blockers.is_empty() and world.blocker_top(nx, l + 1, nz) > 0.0:
			continue
		s.seen[i] = 1
		s.rings[ring].append(i * LEVELS + l)
		s.ring = mini(s.ring, ring)


## Column x, z stands as a wall before the feet at level `g`: its natural ground under the open sky (`open`
## and `wild`: its open and its natural cells) may take the sack, reached from the land.
func _edge(s: Search, x: int, z: int, g: int, ring: int, open: int, wild: int) -> void:
	var top := WorldData.top_level(~open & world.all_bits)
	if top >= g and wild >> top & 1:
		_offer(s, x, z, top + 1, g, ring)


## The land at level `y` of column x, z over the feet's level `g` may take the sack, if it counts for less
## than what was found before.
func _offer(s: Search, x: int, z: int, y: int, g: int, ring: int) -> void:
	var cost := ring + (y - g) * UP_COST
	if cost >= s.cost:
		return
	var to := _lies(s, x, z, y)
	if to.is_finite():
		s.to = to
		s.cost = cost


## Where a sack lies (world units) in the middle of column x, z with the feet at level `y`: dry ground with
## nothing on it a body stands on; INF where it may not.
func _lies(s: Search, x: int, z: int, y: int) -> Vector3:
	var c: WorldData.Chunk = world.chunk_at(x, z)
	# The trees of the land still being made are not there yet.
	if not c.final:
		s.cut = true
		return Vector3.INF
	var cell := Vector3i(x, y, z)
	var under: int = world.get_cell(x, y - 1, z)
	if under == Mat.WATER or under == Mat.LOG or _burns(x, y - 1, z) or world.bushes.has(cell) or not placed.bare(cell):
		return Vector3.INF
	for d: Array in world.drops.get(WorldData.chunk_key(x, z), []):
		if d[0] == Items.SACK and d[1] != s.at and floori(d[1].x / CELL) == x and floori(d[1].z / CELL) == z:
			return Vector3.INF
	var at := _stands(Vector3(x + 0.5, y, z + 0.5), 1.0)
	return at if at.is_finite() and not _awash(x, y, z) else Vector3.INF


## Whether the water beside column x, z lies over the slope its ground under level `y` goes down into it by
## (WaterMesher.shore, deep_shore): a sack there would lie under it.
func _awash(x: int, y: int, z: int) -> bool:
	if world.shape_now(x, y - 1, z) & 15 == 0:
		return false
	var levels := 1 << (y - 1)
	if y > 1 and world.shape_now(x, y - 2, z) & 15 != 0:
		levels |= 1 << (y - 2)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if world.water_col(x + dx, z + dz) & levels != 0:
				return true
	return false


## Where a body stands (world units) at `p` (cells) on ground at most `reach` over or under it, INF where
## there is none or it does not fit.
func _stands(p: Vector3, reach: float) -> Vector3:
	_probe.world = world
	var top: float = _probe.ground_between(p * CELL, (p.y - reach) * CELL, (p.y + reach) * CELL)
	var at := Vector3(p.x * CELL, top, p.z * CELL)
	return at if top != -INF and not _probe.blocked(at) and _probe.standing(at) else Vector3.INF


func _burns(x: int, y: int, z: int) -> bool:
	var m: int = world.get_cell(x, y, z)
	return m >= 0 and m < Mat.burns.size() and Mat.burns[m] > 0.0


## The cells of column x, z a body goes through in the open (air and leaves).
func _open(x: int, z: int) -> int:
	return world.air_col(x, z) | world.leaf_col(x, z)


## The highest cell of the water `wet` (a column's bits) that cell `y` of it is part of.
static func _surface(wet: int, y: int) -> int:
	var gaps := ~(wet >> y)
	return y + WorldData.top_level(gaps & -gaps) - 1


## The level of the feet of one who floats up in the water `wet` from its cell `y`: over it, or its highest
## cell under a ceiling.
static func _afloat(open: int, wet: int, y: int) -> int:
	var top := _surface(wet, y)
	return top + 1 if open >> (top + 1) & 1 else top
