extends RefCounted
## The miner's sense (backlog 2л.4, decision 222): a skilled digger striking stone now and
## then sees a little star of the ore's own colour glint on the face of the wall nearest to
## ore hidden behind it (Effects.glint). How far behind and how often follow the digging
## skill (SkillSet.ore_sense: from its `sense_from` level, 1 cell, up to `sense_reach`).
## Only the one digging sees it and nothing goes over the network: the client's copy of
## the world already holds the cells (decision 153), so a strike looks over the few cells
## round it, (2 × (reach + 1) + 1)³ at most (729 at a reach of 3), never more. Owned by Props.

const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
## Seconds after the strike meets the stone before the ore glints (the chips fly first).
const AFTER := 0.18
## How far off the wall's face (world units) the star's middle is, toward the open side.
const OFF := 2.0 * PX
## Cells of distance a face the camera does not see counts as farther (glint_for).
const SEEN_FIRST := 3.0
## And how much farther a face of the hole just dug counts (the digger stands before it).
const BEHIND := 1.0
const SIDES: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0),
	Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]

var game
## Every strike with ore near glints, whatever the chance (a shot that shows the sense).
var always := false
## The glints waiting for their moment: [seconds left, world point, colour] each.
var _wait := []


func _init(g) -> void:
	game = g


## The player's tool struck `cell` (dug out, or being dug), `delay` seconds from now the
## blow meets it: a glint may come if ore is hidden near (see glint_for).
func struck(cell: Vector3i, delay: float) -> void:
	var character = game.get("character")
	var world = game.get("world")
	if character == null or world == null:
		return
	var sense: Vector2 = character.skills.ore_sense()
	if sense.x < 1.0 or (not always and randf() >= sense.y):
		return
	var g := glint_for(world, cell, int(sense.x), eye())
	if not g.is_empty():
		_wait.append([delay + AFTER, g[0], g[1]])


## The way toward the camera (PixelView.shear: the camera looks straight down, a point a unit
## higher is drawn `slope` further toward the image's top, `up`): the faces it sees are turned
## along it.
static func eye() -> Vector3:
	return Vector3(-PixelView.up.x * PixelView.slope, 1.0, -PixelView.up.y * PixelView.slope)


## Each frame: the glints whose moment has come shine.
func update(delta: float) -> void:
	if _wait.is_empty():
		return
	var fx = game.get("effects")
	for i in range(_wait.size() - 1, -1, -1):
		_wait[i][0] -= delta
		if _wait[i][0] <= 0.0:
			if fx != null:
				fx.glint(_wait[i][1], _wait[i][2], true)
			_wait.remove_at(i)


## Where ore hidden behind the stone round `cell` (just struck, taken as open) glints, and in
## what colour: [world point, colour], empty for none. Ore counts when no side of it is open
## (what is seen needs no sense) and it lies at most `reach` cells (counted along each axis)
## behind a face of stone open to `cell` or to an open cell round it. The face nearest to the
## ore wins, one turned toward the camera (`eye`, see eye()) before one the camera does
## not see, one round the hole before one inside it (the digger's body hides it); the star sits just off it, the ore's `glint` colour (its texture's, lighter, without).
static func glint_for(world, cell: Vector3i, reach: int, eye := Vector3.ZERO) -> Array:
	if reach < 1:
		return []
	var faces := _faces(world, cell)
	var best := []
	var best_d := INF
	var r := reach + 1
	for dy in range(-r, r + 1):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var o := cell + Vector3i(dx, dy, dz)
				var m: int = world.get_cell(o.x, o.y, o.z)
				if m <= 0 or m >= Mat.RECORDS.size() or Mat.RECORDS[m].get("role", "none") != "ore":
					continue
				if _seen(world, o, cell):
					continue
				var mid := Vector3(o) + Vector3(0.5, 0.5, 0.5)
				for f: Array in faces:
					if _apart(f[0], o) > reach:
						continue
					var at: Vector3 = f[2]
					var d := at.distance_to(mid)
					var way := Vector3(f[1] - f[0])
					if way.dot(eye) <= 0.0 and eye != Vector3.ZERO:
						d += SEEN_FIRST
					# The hole just dug is behind the digger's own body: the wall round it first.
					if f[1] == cell:
						d += BEHIND
					if d < best_d:
						best_d = d
						best = [f, m]
	if best.is_empty():
		return []
	var face: Array = best[0]
	var at: Vector3 = face[2] * CELL + Vector3(face[1] - face[0]) * OFF
	var own: Variant = Mat.RECORDS[best[1]].get("glint")
	return [at, own if own is Color else PixelTextures.tint(best[1]).lightened(0.25)]


## The faces of stone round the digger: [stone cell, open cell beside it, the face's middle
## (in cells)] for each solid side of each open cell round `cell` (itself open).
static func _faces(world, cell: Vector3i) -> Array:
	var faces := []
	for dy in range(-1, 2):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var a := cell + Vector3i(dx, dy, dz)
				if a != cell and Mat.is_solid(world.get_cell(a.x, a.y, a.z)):
					continue
				for s in SIDES:
					var c := a + s
					if c != cell and Mat.is_solid(world.get_cell(c.x, c.y, c.z)):
						faces.append([c, a, (Vector3(c) + Vector3(a)) * 0.5 + Vector3(0.5, 0.5, 0.5)])
	return faces


## Whether cell `o` shows: a side of it open (`cell`, just struck, counts as open).
static func _seen(world, o: Vector3i, cell: Vector3i) -> bool:
	for s in SIDES:
		var c := o + s
		if c == cell or not Mat.is_solid(world.get_cell(c.x, c.y, c.z)):
			return true
	return false


## Cells apart along the longest axis.
static func _apart(a: Vector3i, b: Vector3i) -> int:
	var d := (a - b).abs()
	return maxi(d.x, maxi(d.y, d.z))
