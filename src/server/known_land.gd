extends RefCounted
## What a client over a socket knows of the land claimed (PlayerLink; Protocol.CLAIMS, SQUARES): the land of its
## player and of their team wherever it lies, a stranger's once its chunk is sent, and then as it was seen last, so
## their map keeps it. `whose` is the link's own table of the numbers of the player and their team (PlayerLink._whose),
## `sent` that of the chunks the client holds.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")

## Squares along the side of a chunk.
const SIDE := WorldData.CHUNK / Territory.SQUARE

var land: Territory
var whose: Dictionary
var sent: Dictionary
## The squares the client knows of and whose each is: square -> claim; the claims it knows as they were last told
## (an entry of Territory.claims_view), by id.
var _squares := {}
var _claims := {}
## The squares that may be another's than the client knows.
var _due := {}


func _init(territory: Territory, ours: Dictionary, chunks: Dictionary) -> void:
	land = territory
	whose = ours
	sent = chunks


## The client knows nothing yet (it joined).
func clear() -> void:
	_squares.clear()
	_claims.clear()
	_due.clear()


## The land of the player's own and their team is looked at anew: they joined the world or a team.
func look_at_ours() -> void:
	for sq: Vector2i in land.squares:
		if _ours(land.squares[sq]):
			_due[sq] = true


## Squares `list` changed ([square, claim]…, Territory.squares_changed).
func changed(list: Array) -> void:
	for e: Array in list:
		_due[e[0]] = true


## Chunk `key` was sent; true when there is claimed land in it, now or as the client knows it.
func chunk_came(key: Vector2i) -> bool:
	var any := false
	for z in SIDE:
		for x in SIDE:
			var sq := key * SIDE + Vector2i(x, z)
			if land.squares.has(sq) or _squares.has(sq):
				_due[sq] = true
				any = true
	return any


## The squares to tell of now: [[square, claim (0 none)]…].
func squares() -> Array:
	var out := []
	for sq: Vector2i in _due:
		var was: int = _squares.get(sq, 0)
		var now: int = land.squares.get(sq, 0)
		if not _near(sq) and not _ours(now):
			# Lost to a stranger far away: whose it is now shows there.
			now = 0 if _ours(was) else was
		if now == was:
			continue
		if now == 0:
			_squares.erase(sq)
		else:
			_squares[sq] = now
		out.append([sq, now])
	_due.clear()
	return out


## The claims the client is to know (squares() first), by number: the player's own and their team's, those in sight as
## they are, those seen before as they were seen.
func claims() -> Array:
	var near := {}
	for sq: Vector2i in _squares:
		var id: int = _squares[sq]
		near[id] = near.get(id, false) or _near(sq)
	var now := {}
	for e: Array in land.claims_view():
		if near.get(e[0], false) or whose.has(e[2]):
			now[e[0]] = e
	for id: int in near:
		if not now.has(id) and _claims.has(id):
			now[id] = _claims[id]
	now.sort()
	_claims = now
	return now.values()


func _near(sq: Vector2i) -> bool:
	return sent.has(WorldData.chunk_key(sq.x * Territory.SQUARE, sq.y * Territory.SQUARE))


## Whether claim `id` is the player's or their team's, one just given up too.
func _ours(id: int) -> bool:
	if id == 0:
		return false
	if land.claims.has(id):
		return whose.has(land.claims[id].by)
	return _claims.has(id) and whose.has(_claims[id][2])
