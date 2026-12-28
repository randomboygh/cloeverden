extends RefCounted
## The aim of a leister, the fish spear (a tool of class `leister`, WorldActions.thrust; the user's pick 2026-12-22): while
## the hand in use holds one, the fish a thrust would go for is outlined (AimMarks): with a mouse the one under the
## pointer, else the one ahead, kept while it stays there and in reach (Fishing.leister_fish, the server's own rule, asked
## of the client's copies). The action button thrusts at it (thrust); a tap goes for the fish drawn under the finger, else
## for the water there (cell_at). `game` is the Main node.

const Tools := preload("res://src/shared/content/tools.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## Seconds between two looks at which fish is in reach.
const LOOK_EVERY := 0.1
## A tap this many cells past the reach is still the leister's: farther the body walks there (TapWalk).
const PAST_REACH := 0.5

var game
## The fish outlined (an animal of game.wildlife), null for none.
var fish = null
var _wait := 0.0


func _init(g) -> void:
	game = g


## Whether a leister is in the hand in use of a player who can strike with it now.
func on() -> bool:
	return Tools.spears_fish(game.controls.tool_record()) and game.wildlife != null and game.world != null and game.player != null \
			and not game.player.dead and not game.player.asleep and not game.controls.mode().on


## Looks again which fish is outlined, every LOOK_EVERY seconds.
func update(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 and (fish == null or not fish.gone):
		return
	_wait = LOOK_EVERY
	var now = _best() if on() else null
	if now == null and fish == null:
		return
	fish = now
	game.aim_marks.outline(game.creatures.sprite_of(fish) if fish != null and game.creatures != null else null)


## The action button with a leister: thrust at the fish outlined. False with none, and the button does as it does in front.
func thrust() -> bool:
	if fish == null or fish.gone or not on():
		return false
	game.controls.dig_at(_cell_of(fish), Vector3i.UP)
	return true


## The cell a tap at screen point `pos` thrusts the leister at: the one of the fish drawn there, else the water's under the
## finger; null with no leister in the hand and for what is no water or out of its reach.
func cell_at(pos: Vector2) -> Variant:
	if not on():
		return null
	var a = fish_at(pos)
	if a != null:
		return _cell_of(a)
	var hit: Dictionary = game.controls.pick(pos, false, true)
	if hit.is_empty() or game.world.get_cell(hit.cell.x, hit.cell.y, hit.cell.z) != Mat.WATER:
		return null
	var off := Vector2(hit.cell.x + 0.5, hit.cell.z + 0.5) - Vector2(game.player.position.x, game.player.position.z) / CELL
	return hit.cell if off.length() <= _reach() + PAST_REACH else null


## The fish in the leister's reach drawn nearest screen point `pos` (as near as a tap with a bow is to a beast), null for
## none.
func fish_at(pos: Vector2):
	var view = game.view
	var me: Vector3 = game.player.position
	var reach := _reach() * CELL
	var best = null
	var best_d: float = game.controls.SHOT_FINGER if game.controls.touch else game.controls.SHOT_POINTER
	for a in game.wildlife.animals:
		if a.gone or Vector2(a.pos.x - me.x, a.pos.z - me.z).length() > reach:
			continue
		var d: float = view.screen_of(a.pos + Vector3(0.0, a.lift, 0.0)).distance_to(pos) / view.view_scale
		if d < best_d and Fishing.leister_takes(a, game.world, me.y):
			best_d = d
			best = a
	return best


## The fish to outline now, null for none.
func _best():
	if not game.controls.touch:
		var under = fish_at(game.controls.mouse_pos)
		if under != null:
			return under
	var me: Vector3 = game.player.position
	var way := Vector2(game.controls.step()).normalized()
	if fish != null and Fishing.leister_fish([fish], game.world, me, _reach() * CELL, way) != null:
		return fish
	return Fishing.leister_fish(game.wildlife.animals, game.world, me, _reach() * CELL, way)


func _reach() -> float:
	return float(game.controls.tool_record().reach)


static func _cell_of(a) -> Vector3i:
	return Vector3i((a.pos / CELL).floor())
