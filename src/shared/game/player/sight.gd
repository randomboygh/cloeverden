extends RefCounted
## Who sees whom in the dark (decision 244, queue 2э item 3). On a night with no moon one away from any light is barely
## a shape on the screen, so the server does not tell of them to a player who could not make them out (PlayerLink): a
## changed client would show them as by day. The rule is the same for every device and on every server, whether players
## may fight there or not:
## - one's own team is always seen, and so are the two of a duel;
## - in the light a player is seen from any distance, by name: by a fire, a light set down, one somebody holds, lava, a
##   forest fire (_in_light), or carrying a light themself;
## - out of it as far as the light of the sky lets (Clock.sky_light, less by each level under the sea's surface): all of
##   the screen from BRIGHT on, and DARK cells on a night with no moon, SNOW over snow, CAVE in the black of a cave;
## - out of it they are a shape with no name, but within NAME cells;
## - one who struck or shot (WorldActions.attacked) is seen by all those near for REVEAL seconds, as that shape;
## - one in a raft or a boat is seen as far as it is: the map marks it for everybody, and it would go by itself.
## `sees` says which it is. The light round a player is looked for every LOOK_EVERY seconds at most, and only when there
## is somebody to see them. What stands between the two is not asked: the screen turns, so the server must tell of one
## behind a wall in time, and the game itself hides their name (Others).

const WorldData := preload("res://src/shared/world/world_data.gd")
const VoxelRaycast := preload("res://src/shared/world/voxel_raycast.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Items := preload("res://src/shared/content/items.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Wildfire := preload("res://src/shared/game/nature/wildfire.gd")

const CELL := WorldData.CELL
## What another player is to one's eye: not there, a shape in the dark, or known by name.
const HIDDEN := 0
const SHAPE := 1
const NAMED := 2
## How far (cells) a shape is seen in the dark: on a night with no moon, there over snow, in the black of a cave.
const DARK := 10.0
const SNOW := 16.0
const CAVE := 4.0
## Within how many cells a shape is known by name in the dark.
const NAME := 4.0
## The light of the sky from which on everybody is seen as far as the screen goes, and how far (cells) as it comes up to
## that: past the edge of any screen.
const BRIGHT := 0.1
const FAR := 40.0
## One seen (or known by name) stays so this many cells farther, so nobody on the edge comes and goes at each step.
const KEEP := 2.0
## How many seconds one who struck or shot is seen by all.
const REVEAL := 2.0
## Seconds between two looks at the light round a player, and how long one who left it still counts as in it.
const LOOK_EVERY := 0.25
const LINGER := 0.6
## The share of the reach of a fire's light and of a lamp's in which one looks lit (the picture's light falls off to
## nothing at its reach), and how much past that (cells) one stays in it who was.
const FIRE_RING := 0.7
const LAMP_RING := 0.8
const EDGE := 1.0
## How far (cells) round a player a fire and a light set down may light them at all: the widest ring of the content's and EDGE.
const FIRE_MOST := 14.0
const LAMP_MOST := 13.0
## How much darker each level under the sea's surface is drawn (the setting «cut_depth» as it comes, Sky.settings), and
## the power that takes the shaders' colours to light (Sky.lamp_gain).
const DEPTH_STEP := 0.12
const DEPTH_POWER := 2.2
## How high over the feet (world units) the light is looked for: at the chest and at the head; how high a light is held,
## and a fire's flames over its middle.
const CHEST := Body.HEIGHT * CELL * 0.55
const HEAD := Body.HEIGHT * CELL * 0.9
const HAND := Body.HEIGHT * CELL * 0.7
const FLAME := 0.5
## How near a light (cells) nothing is looked for in its way: the cell it burns in.
const BY_LIGHT := 0.9

var world
var clock
## The things placed (Placed), the forest fire (Wildfire), the teams and the duels; each null for none.
var placed
var wildfire
var teams
var duels
## The session's players, whose lights shine on the others.
var players: Array = []
## By player id, how they show now (look).
var _looks := {}
## By player id, till when (seconds) one who struck or shot is seen by all.
var _shown := {}
## The materials whose cells shine (Mat.lit), and the table they were read out of.
var _shining := PackedInt32Array()
var _shining_of := PackedByteArray()


## What player `other` is to the eye of `who` at `now` (seconds): HIDDEN, SHAPE or NAMED. `was` is what they were till
## now (KEEP).
func sees(who, other, was: int, now: float) -> int:
	if teams != null and teams.together(who.id, other.id):
		return NAMED
	if duels != null and (duels.fighting(who.id, other.id, now) or duels.counting(who.id, other.id, now)):
		return NAMED
	var l := look(other, now)
	if now < l.lit:
		return NAMED
	var far: float = who.position.distance_to(other.position) / CELL
	if far <= l.name + (KEEP if was == NAMED else 0.0):
		return NAMED
	if far <= l.reach + (KEEP if was != HIDDEN else 0.0) or now < float(_shown.get(other.id, -INF)):
		return SHAPE
	return HIDDEN


## `who` struck somebody or shot: seen by all for REVEAL seconds from `now` (the clock's by default).
func reveal(who, now := NAN) -> void:
	_shown[who.id] = (Time.get_ticks_msec() / 1000.0 if is_nan(now) else now) + REVEAL


## `who` left the world.
func forget(who) -> void:
	_looks.erase(who.get("id"))
	_shown.erase(who.get("id"))


## How player `p` shows at `now`: {"at": when that was looked at, "reach", "name": how many cells off they are seen and
## known by name where no light falls on them, "lit": till when they stand in the light}.
func look(p, now: float) -> Dictionary:
	var l: Dictionary = _looks.get(p.id, {})
	if not l.is_empty() and now >= l.at and now < l.at + LOOK_EVERY:
		return l
	var feet: Vector3 = p.position
	var open := pow(Clock.depth_light(feet.y + CHEST, world.sea_level, DEPTH_STEP), DEPTH_POWER)
	var light := clampf(clock.sky_light(clock.moon()) * open / BRIGHT, 0.0, 1.0)
	var lit: float = l.get("lit", -INF)
	if light >= 1.0:
		l = {"at": now, "reach": INF, "name": INF, "lit": lit}
	else:
		if _in_light(p, now < lit):
			lit = now + LINGER
		var dark := lerpf(CAVE, lerpf(DARK, SNOW, _snow_at(feet)), open)
		l = {"at": now, "reach": INF if p.vessel != 0 else lerpf(dark, FAR, light), "name": lerpf(NAME, FAR, light), "lit": lit}
	_looks[p.id] = l
	return l


## How much snow lies round one standing at `feet`, 0..1: none under a roof.
func _snow_at(feet: Vector3) -> float:
	var c := Vector3i((feet / CELL).floor())
	if world.roof_level(c.x, c.z) > c.y:
		return 0.0
	return clampf(maxf(clock.snow, world.peak_snow(feet.y / CELL, c.x, c.z)), 0.0, 1.0)


## Whether a light falls on player `p` (or they carry one); `was`: one did till now (EDGE).
func _in_light(p, was: bool) -> bool:
	if p.light_reach() > 0.0:
		return true
	var feet: Vector3 = p.position
	var more := EDGE * CELL if was else 0.0
	for q in players:
		if q == p or q.is_dead():
			continue
		var held: float = q.light_reach()
		if held > 0.0 and _falls(q.position + Vector3(0.0, HAND, 0.0), held * LAMP_RING + more, feet):
			return true
	return placed != null and _by_thing(feet, more) or wildfire != null and _by_wildfire(feet, more) or _by_glow(feet, more)


## Whether a fire, a light set down or a candle on a table lights one standing at `feet`, `more` world units past its ring.
func _by_thing(feet: Vector3, more: float) -> bool:
	var c := feet / CELL
	for e: Dictionary in placed.role_round("fires", c, FIRE_MOST):
		if e.lit and _falls(Placed.center(e) + Vector3(0.0, FLAME, 0.0), Placed.fire_light(Placed.fuel_share(e)) * FIRE_RING + more, feet):
			return true
	for e: Dictionary in placed.lights_round(c, LAMP_MOST):
		if _falls(Placed.center(e), float(Items.get_item(e.item).get("light", 0.0)) * LAMP_RING + more, feet):
			return true
	for e: Dictionary in placed.role_round("tables", c, LAMP_MOST):
		for slot in Placed.top_slots(e) if int(e.get("top_lit", 0)) != 0 else 0:
			var reach: float = Items.get_item(Placed.top_thing(e, slot)).get("top_light", 0.0) if Placed.top_lit(e, slot) else 0.0
			if reach > 0.0 and _falls(Placed.top_point(e, slot) + Vector3(0.0, CELL * 0.5, 0.0), reach * LAMP_RING + more, feet):
				return true
	return false


## Whether a burning column of the forest fire lights one standing at `feet`.
func _by_wildfire(feet: Vector3, more: float) -> bool:
	for col: Vector2i in wildfire.burning:
		if _falls(Vector3(col.x + 0.5, float(wildfire.burning[col].y) + 1.0, col.y + 0.5) * CELL, Wildfire.LIGHT * FIRE_RING + more, feet):
			return true
	return false


## Whether a cell that shines by itself (lava, crystals: Mat.lit) lights one standing at `feet`.
func _by_glow(feet: Vector3, more: float) -> bool:
	if _shining_of != Mat.lit:
		_shining_of = Mat.lit
		_shining.clear()
		for m in _shining_of.size():
			if _shining_of[m] == 1:
				_shining.append(m)
	if _shining.is_empty():
		return false
	var reach := Mat.LIGHT_REACH * LAMP_RING + more
	var n := ceili(reach / CELL)
	var c := Vector3i((feet / CELL).floor())
	var from := (maxi(0, c.y - n) << WorldData.LAYER_SHIFT)
	var to := (mini(world.size_y, c.y + n + 1) << WorldData.LAYER_SHIFT)
	for cz in range((c.z - n) >> WorldData.SHIFT, ((c.z + n) >> WorldData.SHIFT) + 1):
		for cx in range((c.x - n) >> WorldData.SHIFT, ((c.x + n) >> WorldData.SHIFT) + 1):
			var chunk = world.chunks.get(Vector2i(cx, cz))
			if chunk == null or from >= to:
				continue
			for m in _shining:
				# Hardly ever one there: the whole of it is looked through at once.
				var i: int = chunk.cells.find(m, from)
				while i >= 0 and i < to:
					var at := Vector3i((cx << WorldData.SHIFT) + (i & WorldData.MASK), i >> WorldData.LAYER_SHIFT,
						(cz << WorldData.SHIFT) + ((i >> WorldData.SHIFT) & WorldData.MASK))
					if absi(at.x - c.x) <= n and absi(at.z - c.z) <= n and _falls((Vector3(at) + Vector3.ONE * 0.5) * CELL, reach, feet):
						return true
					i = chunk.cells.find(m, i + 1)
	return false


## Whether a light at `from` whose ring reaches `reach` (world units) falls on one standing at `feet`: nothing solid but
## a crown's leaves stands in its way to their chest or their head, as the picture's lights stop at a wall.
func _falls(from: Vector3, reach: float, feet: Vector3) -> bool:
	for up: float in [CHEST, HEAD]:
		var at := feet + Vector3(0.0, up, 0.0)
		var far := at.distance_to(from)
		if far > reach:
			continue
		if far <= BY_LIGHT * CELL or VoxelRaycast.cast(world, at / CELL, (from - at) / far, far / CELL - BY_LIGHT, world.size_y, _leaf).is_empty():
			return true
	return false


func _leaf(c: Vector3i) -> bool:
	return world.get_cell(c.x, c.y, c.z) == Mat.LEAVES
