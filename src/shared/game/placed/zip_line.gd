extends RefCounted
## The lines of zip lines (backlog 2аг line 13, decision 401): what is worked out alike by the server, which carries the
## one who rides (Zips), and by the client, which draws the rope (ZipRopes) and moves its own player along it
## (src/client/game/zip_ride.gd). A line runs between the tops of two posts (things with `zip_high`, content/tools/zip_line;
## a rope arrow stuck in the ground is one too), told in voxels, 8 a cell, whole numbers, so that both ends name the
## same points: each post's record has the way to its other end (`zip`, Placed). Pure functions: no state of its own.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed_kinds.gd")
const Body := preload("res://src/shared/game/player/body_base.gd")

const CELL := WorldData.CELL
## Voxels in a cell and in a world unit.
const CELL_VOXELS := 8
const UNIT := 16.0
## How far the rope sags at its middle, as a share of its length across the ground: with nobody on it, and under a rider.
const SAG := 0.045
const SAG_LADEN := 0.06
## How far (cells) the feet of one hanging by the hands are under the rope.
const HANG := 3.0
## Cells before the end of the line where a ride begins and ends.
const FROM_END := 1.2
## The slope (rise over way) from which it goes down by itself, and the steepest one climbs hand over hand.
const GLIDE_FROM := -0.06
const CLIMB_MOST := 0.4
## Going down: cells a second at most, what it gains a second, the pace it begins with; it brakes before the end.
const GLIDE_PACE := Body.SPEED * 3.0
const GLIDE_GAIN := 11.0
const GLIDE_LEAST := 3.0
const GLIDE_BRAKE := 22.0
## Hand over hand: cells a second on the level, and the share of it left on the steepest climb.
const HANDS_PACE := Body.SPEED * 0.55
const HANDS_STEEP := 0.6


## Whether thing `e` holds the end of a zip line.
static func is_post(e: Dictionary) -> bool:
	return not e.is_empty() and int(Items.get_item(e.item).get("zip_high", 0)) > 0


## Whether post `e` has a rope on it.
static func is_strung(e: Dictionary) -> bool:
	return e.has("zip")


## The most cells rope item `id` spans, 0 for no such rope.
static func rope_of(id: String) -> int:
	return int(Items.get_item(id).get("zip", 0)) if id != "" else 0


## Where the rope is tied on post `e`, in voxels.
static func tip(e: Dictionary) -> Vector3i:
	var mid := Placed.size_of(e.item) * CELL_VOXELS / 2
	return e.cell * CELL_VOXELS + Vector3i(mid, int(Items.get_item(e.item).get("zip_high", 0)), mid)


## Voxel point `v` in world units.
static func point(v: Vector3i) -> Vector3:
	return Vector3(v) / UNIT


## How long the line from `a` to `b` (voxels) is, in cells.
static func length(a: Vector3i, b: Vector3i) -> float:
	return Vector3(b - a).length() / CELL_VOXELS


## The rise over the way across the ground from `a` to `b` (voxels).
static func slope(a: Vector3i, b: Vector3i) -> float:
	return (b.y - a.y) / maxf(Vector2(b.x - a.x, b.z - a.z).length(), 1.0)


## The rope from `a` to `b` (world units) at share `k` of its way, sagging `sag` of its length, over the ground it lies on
## (`world` null: as it hangs).
static func at(world, a: Vector3, b: Vector3, k: float, sag := SAG) -> Vector3:
	var p := a.lerp(b, k)
	p.y -= Vector2(b.x - a.x, b.z - a.z).length() * sag * 4.0 * k * (1.0 - k)
	if world != null:
		var c := Vector3i((p / CELL).floor())
		if _solid(world, c) and not _solid(world, c + Vector3i.UP):
			p.y = (c.y + 1.02) * CELL
	return p


## Where the feet of one hanging at `p` on the rope are (world units): `hang` cells under it, on the ground where that is higher.
static func feet(world, p: Vector3, hang := HANG) -> Vector3:
	var x := floori(p.x / CELL)
	var z := floori(p.z / CELL)
	var y := floori(p.y / CELL)
	var low := p.y - hang * CELL
	while y * CELL > low and not world.is_solid(x, y - 1, z):
		y -= 1
	return Vector3(p.x, maxf(low, minf(y * CELL, p.y)), p.z)


## Whether nothing stands in the way of the rope from `a` to `b` (voxels) and of the one riding it: no solid cell at the
## rope but the ground it lies on, and a crown's leaves.
static func clear(world, a: Vector3i, b: Vector3i) -> bool:
	var from := point(a)
	var to := point(b)
	var steps := maxi(2, ceili(length(a, b) * 2.0))
	for i in range(1, steps):
		var p := at(null, from, to, float(i) / steps, SAG_LADEN)
		var c := Vector3i((p / CELL).floor())
		if _solid(world, c) and _solid(world, c + Vector3i.UP):
			return false
	return true


## A ride along the line from `a` to `b` (voxels) as it begins: {"from", "to", "d": the cells gone, "v": cells a second,
## "long": where it ends}.
static func start(a: Vector3i, b: Vector3i) -> Dictionary:
	var far := length(a, b)
	return {"from": a, "to": b, "d": minf(FROM_END, far * 0.5), "v": 0.0, "long": maxf(far - FROM_END, far * 0.5)}


## Whether a ride from `a` to `b` goes down by itself.
static func glides(a: Vector3i, b: Vector3i) -> bool:
	return slope(a, b) <= GLIDE_FROM


## Ride `r` goes on for `delta` seconds; whether it came to its end.
static func step(r: Dictionary, delta: float) -> bool:
	if glides(r.from, r.to):
		r.v = minf(maxf(float(r.v), GLIDE_LEAST) + GLIDE_GAIN * delta, GLIDE_PACE)
		r.v = minf(r.v, sqrt(GLIDE_LEAST * GLIDE_LEAST + 2.0 * GLIDE_BRAKE * maxf(0.0, r.long - r.d)))
	else:
		r.v = HANDS_PACE * lerpf(1.0, HANDS_STEEP, clampf(slope(r.from, r.to) / CLIMB_MOST, 0.0, 1.0))
	r.d = minf(r.d + r.v * delta, r.long)
	return r.d >= r.long


## Where on the rope the hands of ride `r` are (world units).
static func hands(world, r: Dictionary) -> Vector3:
	return at(world, point(r.from), point(r.to), float(r.d) / maxf(length(r.from, r.to), 0.01), SAG_LADEN)


static func _solid(world, c: Vector3i) -> bool:
	return world.is_solid(c.x, c.y, c.z) and world.get_cell(c.x, c.y, c.z) != Mat.LEAVES
