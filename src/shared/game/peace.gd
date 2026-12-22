extends RefCounted
## The peaceful circle round the start of a server's world (queue 2щ item 3, decision 243;
## docs/systems/territory/respawn-pvp.md): the columns within `peace_radius` cells (Rules) of the
## point newcomers come in at, at every level. In it nobody hits another player, whether the one
## hitting or the one hit stands inside (Fights.why_not: a bow reaches over its border), nobody
## claims land (Territory.can_claim, paint) and one in a fight is not let in (Fights.step). Its
## middle, KEPT cells round the start and the things of its camp, stays as the world made it (keeps):
## nothing is set down nor dug there, so nobody is walled in or falls into a pit where they come in;
## what players made there before may still be taken down. None in single player: a server alone sets
## the start (Session.from_saved, kept in world.json), and tells it to its clients (the welcome's
## "start"), whose copy (Land.peace) draws it.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Lang := preload("res://src/shared/content/lang.gd")

const CELL := WorldData.CELL
## How far round the start and each thing of its camp the land is kept, in cells.
const KEPT := 6.0
## The words of the ways out, clockwise from north (-z).
const SIDES := ["[to_the_north]", "[to_the_north_east]", "[to_the_east]", "[to_the_south_east]",
	"[to_the_south]", "[to_the_south_west]", "[to_the_west]", "[to_the_north_west]"]

## The rules (Rules: peace_radius) and the world.
var rules
var world
## The columns (x, z in cells) the kept land goes round: the start first, the circle's middle, then the
## things of the camp; empty for no circle.
var spots: Array[Vector2] = []


## The circle's radius in cells, 0 for none.
func radius() -> float:
	return maxf(0.0, float(rules.peace_radius)) if rules != null and not spots.is_empty() else 0.0


func on() -> bool:
	return radius() > 0.0


## How far inside the circle's border world point `p` is, in cells: below 0 outside, -INF for no circle.
func depth(p: Vector3) -> float:
	return radius() - spots[0].distance_to(Vector2(p.x, p.z) / CELL) if on() else -INF


## Whether world point `p` lies in the circle.
func holds(p: Vector3) -> bool:
	return depth(p) > 0.0


## Whether cell `c` is of the start's own land.
func keeps(c: Vector3i) -> bool:
	if not on():
		return false
	var p := Vector2(c.x + 0.5, c.z + 0.5)
	for spot in spots:
		if spot.distance_to(p) < KEPT:
			return true
	return false


## Whether any of the start's own land lies between the columns of cells `a` and `b` (the lowest corner and the
## highest).
func keeps_any(a: Vector3i, b: Vector3i) -> bool:
	if not on():
		return false
	for spot in spots:
		var near := spot.clamp(Vector2(a.x, a.z), Vector2(b.x + 1, b.z + 1))
		if near.distance_to(spot) < KEPT:
			return true
	return false


## The point (x, z in cells) the land is kept round for thing `e` of the camp: its middle, two by two cells.
static func spot_of(e: Dictionary) -> Vector2:
	return Vector2(e.cell.x + 1.0, e.cell.z + 1.0)


## Whether thing `e` set down is one of the start's camp: put down by the world, not by a player (`by`), at one of
## the spots.
func is_camp(e: Dictionary) -> bool:
	return not e.has("by") and spots.find(spot_of(e), 1) > 0


## Whether cell `c` may be built on or dug: out of the start's own land, or a block players built there before
## the land was kept (it may be taken down).
func lets_build(c: Vector3i) -> bool:
	if not keeps(c):
		return true
	if world == null:
		return false
	var m: int = world.get_cell(c.x, c.y, c.z)
	return m != Mat.AIR and m != Mat.WATER and m != Mat.LEAVES and not world.is_natural(c.x, c.y, c.z)


## The nearest way out of the circle from cell `c` in words: [whole metres, where to (SIDES)].
func way_out(c: Vector3i) -> Array:
	var from := Vector2(c.x + 0.5, c.z + 0.5) - spots[0]
	var side := posmod(roundi(atan2(from.x, -from.y) / (TAU / 8.0)), 8)
	return [maxi(1, ceili((radius() - from.length()) * CELL)), SIDES[side]]
