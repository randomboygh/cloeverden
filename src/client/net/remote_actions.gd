extends "res://src/shared/game/hands/world_actions.gd"
## The rules of the players' deeds as the game asks them in another's world (Main._join_world): they
## change nothing there, only name what the action button would do (front_kind). The world and the
## animals they look at are the client's copies (RemoteGen, RemoteWildlife), so what those do not
## know is answered here from what the server told: whose a tame animal is (Protocol.TAME) and
## whether that is the player or one of their team (Land.mine), the rights of the land (Land.copy),
## whether it was stroked lately and has wool to shear or milk to give.

## The land and the teams as the client knows them (Land).
var land


func keeps(_who, a) -> bool:
	return land != null and land.mine(a.owner)


func _let_tend(_who, a) -> bool:
	if land == null:
		return false
	var claim: Dictionary = land.copy.claim_at(_cell_at(a.pos))
	return not claim.is_empty() and claim.by == a.owner and land.copy.allowed(claim, land.me(), "animals")


func gives_now(a) -> bool:
	return a.owner >= 0 and a.gives >= 10


func _to_stroke(a) -> bool:
	return a.food >= 0 and not a.stroked


func _waits(a) -> bool:
	return a.waits


func worn(a) -> int:
	return a.tack
