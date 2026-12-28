extends "res://src/shared/game/player/body.gd"
## The body a way is looked for with (WayFinder): asked where it would stand in hundreds of columns, up to eight times in
## each, it keeps what holds a body round a cell (trunks, wood lying about, a cactus) for the whole search, where a body
## walking finds them anew as it comes into a cell. That was most of a search's time (2026-12-27). `forget` before each.

## By cell: the trunks round it (_find_trunks) and the pieces lying round it (_pieces_round). By column: the plants there
## that stop a body, [[box, id]...] (_find_posts).
var _trunks_of := {}
var _pieces_of := {}
var _posts_of := {}
## The column _posts are of.
var _posts_round := NO_COLUMN


func forget() -> void:
	_trunks_of = {}
	_pieces_of = {}
	_posts_of = {}
	_posts_round = NO_COLUMN


func _find_trunks(p: Vector3) -> Array:
	var c := Vector3i(floori(p.x), floori(p.y + 0.001), floori(p.z))
	if not _trunks_of.has(c):
		_trunks_age = TRUNKS_FRESH
		_trunks_of[c] = super._find_trunks(p)
	return _trunks_of[c]


func _pieces_round(p: Vector3) -> Array:
	var c := Vector3i(floori(p.x), floori(p.y + 0.001), floori(p.z))
	if not _pieces_of.has(c):
		_pieces_age = TRUNKS_FRESH
		_pieces_of[c] = super._pieces_round(p)
	return _pieces_of[c]


## (A body reaches into the columns beside its own, no farther.)
func _find_posts(p: Vector3, _moved: bool) -> void:
	var x := floori(p.x)
	var z := floori(p.z)
	if _posts_round == Vector2i(x, z):
		return
	_posts_round = Vector2i(x, z)
	_posts.clear()
	_post_ids.clear()
	for cz in range(z - 1, z + 2):
		for cx in range(x - 1, x + 2):
			for post: Array in _posts_in(Vector2i(cx, cz)):
				_posts.append(post[0])
				_post_ids.append(post[1])


func _posts_in(col: Vector2i) -> Array:
	if _posts_of.has(col):
		return _posts_of[col]
	var out := []
	var ch: WorldData.Chunk = world.chunk_at(col.x, col.y)
	if ch != null:
		var i := WorldData.col_of(col.x, col.y)
		var air: int = ch.air[i]
		# Ground with air over it, at any level.
		var tops: int = ~(air | ch.water[i] | ch.leaf[i]) & world.all_bits & (air >> 1)
		while tops != 0:
			var bit := tops & -tops
			tops ^= bit
			var y := WorldData.level_of(bit)
			var plant := Grass.solid_plant(world, col.x, y, col.y)
			if not plant.is_empty():
				var root := Vector3(col.x + plant[1] - SOLID_HALF, y + 1, col.y + plant[2] - SOLID_HALF)
				out.append([AABB(root, Vector3(SOLID_HALF * 2.0, SOLID_HIGH, SOLID_HALF * 2.0)), plant[0]])
	_posts_of[col] = out
	return out
