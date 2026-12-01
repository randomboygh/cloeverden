extends "res://src/shared/game/body_base.gd"
## The body, part 2 (see body.gd): what stops it besides cells: the trunks of trees standing,
## logs and stumps lying, posts of placed things, plants that stop a body (solid_near).

## Whether the middle of the feet at `p` (cells) is within TreeLooks.FEET of the bark of a grown tree's trunk, of the
## stump it left or of a broken trunk standing in the woods (WorldData.trunk_look: its rings, round its axis as the
## trunk is drawn in 3D, grown its tree's own height), at the height of the feet or of the head where a step began (a
## leaning trunk: it falls past a trunk narrowing up, not onto it), and the body is between the ground and the rings'
## top (a stump's cut, a tree's crown): the trunk as it is drawn, not the square cells it takes. A body there already
## (one grown or uprooted there, come down beside a narrower trunk) is only kept from going deeper in; one coming down
## from over it (onto a stump) stands on its top (_trunk_top).
func _trunk_touched(p: Vector3) -> bool:
	return not _trunk_near(p).is_empty()


## The trunk _trunk_touched finds at `p`: [its column, the ring that holds the feet (_trunk_depth: its middle x, z and
## its radius with the feet's gap, cells)], [] for none.
func _trunk_near(p: Vector3) -> Array:
	var here := Vector2(p.x, p.z)
	var y := _from.y if _from.is_finite() else p.y
	for t: Array in _trunks_round(p):
		var top: float = t[3]
		var y0: float = t[2]
		var r: float = t[5]
		if p.y + 0.001 >= top or p.y + HEIGHT <= y0 or here.distance_squared_to(t[4]) >= r * r:
			continue
		var near := _trunk_depth(t, here, y)
		if near.x >= 1.0:
			continue
		if not _from.is_finite() or _from.y + 0.001 >= top or _from.y + HEIGHT <= y0 \
				or near.x < _trunk_depth(t, Vector2(_from.x, _from.z), y).x - 0.0001:
			return [t[0], Vector3(near.y, near.z, near.w)]
	return []


## Where the feet's middle `q` (cells, x and z) is from the bark of trunk `t` (_find_trunks) for a body with its feet at
## height `y` (cells): the deeper of its rings at the feet and at the head (TreeLooks.ring_at, between its foot and its
## top), as Vector4(depth: under 1 inside it, 1 on its edge; its middle x, z; its radius with the feet's gap).
func _trunk_depth(t: Array, q: Vector2, y: float) -> Vector4:
	var rings: PackedFloat32Array = t[6]
	var best := Vector4(INF, 0.0, 0.0, 0.0)
	for h: float in [y, y + HEIGHT]:
		var ring := TreeLooks.ring_at(rings, clampf(h, t[2], t[3]))
		var reach := ring.z + TreeLooks.FEET / TreeLooks.TEXELS_CELL
		var depth := Vector2(q.x - ring.x, q.y - ring.y).length() / reach
		if depth < best.x:
			best = Vector4(depth, ring.x, ring.y, reach)
	return best


## Point `q` (cells, x and z) put on the edge of the ring `ring` (_trunk_near's: its middle and radius) a hair out,
## straight away from its middle (Body slides a body round a trunk so).
static func _off_ring(ring: Vector3, q: Vector2) -> Vector2:
	var off := q - Vector2(ring.x, ring.y)
	var reach := ring.z + 0.002
	return Vector2(ring.x, ring.y) + (off * (reach / off.length()) if off.length() > 0.000001 else Vector2(0.0, -reach))


## The top of the highest trunk (_trunk_touched: a stump's cut, as drawn) the feet at `p` (cells) stand on between
## heights `lo` and `hi`, -INF for none: within its ring there.
func _trunk_top(p: Vector3, lo: float, hi: float) -> float:
	if TreeLooks.hold_most <= 0.0 or world.trees.is_empty():
		return -INF
	var best := -INF
	var here := Vector2(p.x, p.z)
	for t: Array in _trunks_round(p):
		var top: float = t[3]
		var r: float = t[5]
		if top < lo - 0.001 or top > hi + 0.001 or top <= best or here.distance_squared_to(t[4]) >= r * r:
			continue
		if _on_top(t, here):
			best = top
	return best


## Whether the feet's middle `q` (cells, x and z) is within the ring of trunk `t` (_find_trunks) at its top.
func _on_top(t: Array, q: Vector2) -> bool:
	var ring := TreeLooks.ring_at(t[6], t[3])
	return Vector2(q.x - ring.x, q.y - ring.y).length() < ring.z + TreeLooks.FEET / TreeLooks.TEXELS_CELL


## Whether the feet at `at` (world units) stand on the top of a trunk (a stump's cut) or on the bark of a piece lying
## in the woods: the player's figure is drawn a hair nearer then (Player.place_sprite), so the wood under its feet does
## not cover them.
func on_trunk(at: Vector3) -> bool:
	if world == null or world.trees.is_empty() or not on_ground:
		return false
	var p := at / CELL
	var here := Vector2(p.x, p.z)
	if TreeLooks.hold_most > 0.0:
		# Asked each frame of a body not stepped (another player's): the trunks found round it age by the frames.
		_trunks_age += 1
		for t: Array in _trunks_round(p):
			var r: float = t[5]
			if absf(p.y - t[3]) < 0.01 and here.distance_squared_to(t[4]) < r * r and _on_top(t, here):
				return true
	if world.tree_pieces.is_empty():
		return false
	_pieces_age += 1
	return absf(_lying_top(p, p.y - 0.01, p.y + 0.01) - p.y) < 0.01


## The trunks a body at `p` (cells) may meet (_trunks_found): in a step, near where it began, those it found then;
## else those round the cell of `p`.
func _trunks_round(p: Vector3) -> Array:
	if TreeLooks.hold_most <= 0.0 or world.trees.is_empty():
		return []
	if _trunks_step and p.distance_squared_to(_from) < TRUNK_STEP * TRUNK_STEP:
		return _trunks
	return _find_trunks(p)


## The trunks round the cell of `p` (cells), _trunks_found: those whose bark may come within TRUNK_STEP of it
## (TreeLooks.hold_most) with a log at the levels a body there, or a step from there, may meet or stand on. They are
## found again when `p` is in another cell than they were found round, or TRUNKS_FRESH steps after, among the trees of
## the chunks round (WorldData.tree_chunks), so a step pays for them only as it comes into a cell.
func _find_trunks(p: Vector3) -> Array:
	var c := Vector3i(floori(p.x), floori(p.y + 0.001), floori(p.z))
	if c == _trunks_at and _trunks_age < TRUNKS_FRESH:
		return _trunks_found
	_trunks_at = c
	_trunks_age = 0
	_trunks_found = []
	var lo := maxi(0, c.y - TRUNK_UNDER - ceili(TRUNK_STEP) - 1)
	var hi := mini(world.size_y - 1, c.y + ceili(HEIGHT + TRUNK_STEP))
	if hi < lo:
		return _trunks_found
	var levels: int = (-1 << lo) & ~(-2 << hi)
	var r := TreeLooks.hold_most + TRUNK_STEP
	var x0 := floori(c.x - r - 0.5)
	var x1 := floori(c.x + r + 0.5)
	var z0 := floori(c.z - r - 0.5)
	var z1 := floori(c.z + r + 0.5)
	var foot := [0]
	for kz in range(z0 >> WorldData.SHIFT, (z1 >> WorldData.SHIFT) + 1):
		for kx in range(x0 >> WorldData.SHIFT, (x1 >> WorldData.SHIFT) + 1):
			for col: Vector2i in world.tree_chunks.get(Vector2i(kx, kz), {}):
				if col.x < x0 or col.x > x1 or col.y < z0 or col.y > z1 or world.log_col(col.x, col.y) & levels == 0:
					continue
				var look: Dictionary = world.trunk_look(col, foot)
				if not look.is_empty():
					_trunks_found.append(trunk_of(look, col, float(foot[0])))
	return _trunks_found


## The trunk of `look` (WorldData.trunk_look: a tree's, a stump's or a broken trunk's) standing in column `col` with its
## foot at level `y0`, as _find_trunks keeps it: [its column, its look, its foot's level, its top (cells: a tree's cells
## of log, a stump's cut grown its own height), its column's middle, how far from that its rings hold the feet at most,
## its rings in the world (TreeLooks.rings_of's four a ring: the height, the middle x, z, the radius; cells), the look's
## own turned as the tree stands (Growth.turn_of) and grown its own height (Growth.own_scale) when it grows so].
static func trunk_of(look: Dictionary, col: Vector2i, y0: float) -> Array:
	var grown := Growth.own_scale(col) if look.get("grows", false) else 1.0
	var mid := Vector2(col.x + 0.5, col.y + 0.5)
	var turn := Growth.turn_of(col)
	var own: PackedFloat32Array = look.rings
	var rings := PackedFloat32Array()
	rings.resize(own.size())
	var hold := 0.0
	for i in range(0, own.size(), 4):
		var at := mid + TreeLooks.to_world(Vector2(own[i + 1], own[i + 2]), turn) * grown
		rings[i] = y0 + own[i] * grown
		rings[i + 1] = at.x
		rings[i + 2] = at.y
		rings[i + 3] = own[i + 3] * grown
		hold = maxf(hold, at.distance_to(mid) + rings[i + 3])
	var top := y0 + float(look.top) * (grown if look.get("cut", false) else 1.0)
	return [col, look, y0, top, mid, hold + TreeLooks.FEET / TreeLooks.TEXELS_CELL, rings]


## Whether the middle of the feet at `p` (cells) is within TreeLooks.FEET of the bark of a log or a fallen trunk lying
## in the woods (_pieces_round: its first tube as it is drawn in 3D), the body's height meeting the bark there: one
## walks round it or steps up onto it as onto a stump (the user's pick 2Б, 2026-11-26), the limbs of a fallen crown
## walked through; one coming down on it stands on its top (_lying_top). A body in it already is only kept from going
## deeper in.
func _piece_touched(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	for piece: Array in _pieces_round(p):
		var near := _lying_depth(piece, q, p.y)
		if near < 0.0 and (not _from.is_finite() \
				or near < _lying_depth(piece, Vector2(_from.x, _from.z), _from.y) - 0.0001):
			return true
	return false


## The logs and fallen trunks lying in the woods (Growth.piece_look) whose bark may come within TreeLooks.FEET of the
## feet anywhere in the cell of `p` (cells; TreeLooks.lying_most): each [its axis (TreeLooks `axis`: the line its bark
## lies along in its own frame and its radius there, cells), its column's middle, its turn (Growth.turn_of: it lies as
## the tree would stand), its foot's level]. A piece is not grown its own height. Found again when `p` is in another
## cell than they were found round, or TRUNKS_FRESH steps after (_pieces_found).
func _pieces_round(p: Vector3) -> Array:
	var c := Vector3i(floori(p.x), floori(p.y + 0.001), floori(p.z))
	if c == _pieces_at and _pieces_age < TRUNKS_FRESH:
		return _pieces_found
	_pieces_at = c
	_pieces_age = 0
	_pieces_found = []
	var far := TreeLooks.lying_most + 0.75
	var here := Vector2(c.x + 0.5, c.z + 0.5)
	for kz in range(floori(here.y - far) >> WorldData.SHIFT, (floori(here.y + far) >> WorldData.SHIFT) + 1):
		for kx in range(floori(here.x - far) >> WorldData.SHIFT, (floori(here.x + far) >> WorldData.SHIFT) + 1):
			for col: Vector2i in world.tree_chunks.get(Vector2i(kx, kz), {}):
				var mid := Vector2(col.x + 0.5, col.y + 0.5)
				if not world.tree_pieces.has(col) or here.distance_squared_to(mid) > far * far:
					continue
				var foot := [0]
				var kind := Growth.piece_look(world, col, foot)
				if kind < 0 or kind == Growth.PIECE_BROKEN:
					continue
				var d: Dictionary = Trees.SPECIES[world.trees[col]].pictures.pieces[TreeLooks.PIECES[kind]]
				var axis: PackedFloat32Array = d.get("axis", PackedFloat32Array())
				if axis.size() >= 8:
					_pieces_found.append([axis, mid, Growth.turn_of(col), float(foot[0])])
	return _pieces_found


## How far the feet's middle `q` (cells, x and z) of a body with its feet at height `y` is out of the reach of the bark
## of `piece` (_pieces_round): the least of its stretches' the body's height meets there (_stretch: cells, under 0
## within TreeLooks.FEET of the bark); INF when it meets none.
func _lying_depth(piece: Array, q: Vector2, y: float) -> float:
	var best := INF
	var axis: PackedFloat32Array = piece[0]
	var y0: float = piece[3]
	for i in range(4, axis.size(), 4):
		var s := _stretch(piece, i, q)
		if s.x < best and y + 0.001 < y0 + s.y + s.z and y + HEIGHT > y0 + s.y - s.z:
			best = s.x
	return best


## The top of the bark of the highest piece lying in the woods (_pieces_round) the feet at `p` (cells) are within
## TreeLooks.FEET of, between heights `lo` and `hi`, -INF for none: the highest its bark is over them (a body stands on
## it there, _ground_top).
func _lying_top(p: Vector3, lo: float, hi: float) -> float:
	if world.tree_pieces.is_empty():
		return -INF
	var best := -INF
	var q := Vector2(p.x, p.z)
	for piece: Array in _pieces_round(p):
		var axis: PackedFloat32Array = piece[0]
		var y0: float = piece[3]
		for i in range(4, axis.size(), 4):
			var s := _stretch(piece, i, q)
			var top := y0 + s.y + s.z
			if s.x < 0.0 and top >= lo - 0.001 and top <= hi + 0.001:
				best = maxf(best, top)
	return best


## Stretch `i` of the axis of `piece` (_pieces_round: from its point i / 4 - 1 to point i / 4) against the feet's middle
## `q` (cells, x and z): Vector3(how far `q` is out of the reach of its bark, cells, under 0 within TreeLooks.FEET of
## it; the height of its axis over the foot and its radius at the point of it nearest `q`). Each stretch ends flat, as
## a piece's cut end is drawn; where two meet, the next goes on from there.
static func _stretch(piece: Array, i: int, q: Vector2) -> Vector3:
	var axis: PackedFloat32Array = piece[0]
	var mid: Vector2 = piece[1]
	var a := mid + TreeLooks.to_world(Vector2(axis[i - 4], axis[i - 2]), piece[2])
	var b := mid + TreeLooks.to_world(Vector2(axis[i], axis[i + 2]), piece[2])
	var l := a.distance_to(b)
	var way := (b - a) / l if l > 0.000001 else Vector2.RIGHT
	var along := (q - a).dot(way)
	var u := clampf(along / l, 0.0, 1.0) if l > 0.000001 else 0.0
	var r := lerpf(axis[i - 1], axis[i + 3], u)
	var past := maxf(-along, along - l)
	var side := absf((q - a).cross(way)) - r
	var out := Vector2(maxf(past, 0.0), maxf(side, 0.0)).length() if past > 0.0 or side > 0.0 else maxf(past, side)
	return Vector3(out - TreeLooks.FEET / TreeLooks.TEXELS_CELL, lerpf(axis[i - 3], axis[i + 1], u), r)


## The plant that stops a body (Grass.solid_plant: a cactus) the body with its feet at
## `at` (world units), wider by `margin` cells each way, touches: [id, the root's world
## point], [] for none.
func solid_near(at: Vector3, margin: float) -> Array:
	if Plants.SOLID.is_empty() or world == null:
		return []
	_find_posts(at / CELL, false)
	return _post_touched(at / CELL, margin)


## As solid_near, among the posts found already (_find_posts), `p` in cells.
func _post_touched(p: Vector3, margin: float) -> Array:
	var ax := p.x - HALF_WIDTH - margin
	var bx := p.x + HALF_WIDTH + margin
	var az := p.z - HALF_DEPTH - margin
	var bz := p.z + HALF_DEPTH + margin
	var lo := p.y + 0.001
	var hi := p.y + HEIGHT + margin
	var found := []
	for i in _posts.size():
		var b: AABB = _posts[i]
		if ax < b.end.x and bx > b.position.x and az < b.end.z and bz > b.position.z and lo < b.end.y and hi > b.position.y:
			found = [_post_ids[i], Vector3(b.get_center().x, b.position.y, b.get_center().z) * CELL]
			# One the body is in already is passed over for another.
			if found[1] != _in_plant:
				return found
	return found


## Finds the posts of the plants that stop a body (Grass.solid_plant) within POST_REACH
## columns of `p` (cells), from SOLID_HIGH levels under its feet to over its head: once
## the body has gone a cell off where they were last found (`moved`: as the step begins,
## off its own cell), or POSTS_FRESH steps after. A step asks of these only, so a body
## far from any (most of them) pays nothing for them; a cactus cut beside a body still
## stops it until it moves on.
func _find_posts(p: Vector3, moved: bool) -> void:
	var c := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var off := (c - _posts_at).abs()
	_posts_age += 1
	if (off == Vector3i.ZERO or not moved and maxi(off.x, maxi(off.y, off.z)) <= 1) and _posts_age < POSTS_FRESH:
		return
	_posts_at = c
	_posts_age = 0
	_posts.clear()
	_post_ids.clear()
	if Plants.SOLID.is_empty() or world == null:
		return
	var y0 := maxi(0, c.y - SOLID_HIGH - 2)
	var y1 := mini(world.size_y - 2, c.y + 3)
	if y1 < y0:
		return
	var levels: int = ((1 << (y1 + 1)) - 1) & ~((1 << y0) - 1)
	for z in range(c.z - POST_REACH, c.z + POST_REACH + 1):
		for x in range(c.x - POST_REACH, c.x + POST_REACH + 1):
			var ch: WorldData.Chunk = world.chunk_at(x, z)
			if ch == null:
				continue
			var col := WorldData.col_of(x, z)
			var air: int = ch.air[col]
			# Ground with air over it, at the levels a post from there would reach.
			var tops: int = ~(air | ch.water[col] | ch.leaf[col]) & world.all_bits & (air >> 1) & levels
			while tops != 0:
				var bit := tops & -tops
				tops ^= bit
				var y := WorldData.level_of(bit)
				var plant := Grass.solid_plant(world, x, y, z)
				if plant.is_empty():
					continue
				var rx: float = x + plant[1]
				var rz: float = z + plant[2]
				_posts.append(AABB(Vector3(rx - SOLID_HALF, y + 1, rz - SOLID_HALF), Vector3(SOLID_HALF * 2.0, SOLID_HIGH, SOLID_HALF * 2.0)))
				_post_ids.append(plant[0])
