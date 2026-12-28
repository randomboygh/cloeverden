extends RefCounted
## The water under the finger when a tap there is for the water (WorldActions.water_meant): a drink, a vessel filled, a
## river's sand washed in a pan. A finger on the water means the water anywhere on a lake (decision 293, the user's pick
## 2026-12-25), not only over the shallow edge: the hands go for it where the finger is while they reach there, else for the
## water nearest the body on the way to the finger, which the body walks up to first when that is far too
## (FarTap). `game` is the Main node.

const Mat := preload("res://src/shared/content/materials.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const TapWalk := preload("res://src/client/input/pilot/tap_walk.gd")

var game


func _init(g) -> void:
	game = g


## The water a tap at screen point `pos` is for: {"cell": the top cell of the water the hands go for, "seen": the one under
## the finger}; {} for none.
func at(pos: Vector2) -> Dictionary:
	if game.actions == null or game.character == null:
		return {}
	var hit: Dictionary = game.controls.pick(pos, false, true)
	if hit.is_empty() or game.world.get_cell(hit.cell.x, hit.cell.y, hit.cell.z) != Mat.WATER:
		return {}
	var seen: Variant = game.actions.water_meant(game.character, hit.cell)
	return {} if seen == null else {"cell": _nearest(seen), "seen": seen}


## Whether the hands reach the water whose top cell is `cell` now.
func reached(cell: Vector3i) -> bool:
	var who = game.character
	return game.actions.reaches_water(who.position, who.feet().y, cell)


## Whether a walk to the water at `cell` is over with the feet at world point `p`: they are as near as the action button
## drinks from.
func near(p: Vector3, cell: Vector3i) -> bool:
	return game.actions.reaches_water(p, floori(p.y / TapWalk.CELL + 0.001), cell, WorldActions.DRINK_REACH)


## The top cell of the water the hands go for with the finger on the water at `seen`.
func _nearest(seen: Vector3i) -> Vector3i:
	if reached(seen):
		return seen
	var who = game.character
	var feet: Vector3i = who.feet()
	for c in TapWalk.columns_to(feet, Vector2(seen.x + 0.5, seen.z + 0.5)):
		var top: int = game.world.open_water(c.x, c.y, feet.y)
		if top < 0:
			continue
		var met: Variant = game.actions.water_meant(who, Vector3i(c.x, top, c.y))
		if met != null:
			return met
	return seen
