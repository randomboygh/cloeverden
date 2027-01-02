extends RefCounted
## Felling a tree: a rule of play (WorldActions chops, the session's world changes). The
## tree's shape is Growth's, its species Trees'.

const Mat := preload("res://src/shared/content/materials.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Items := preload("res://src/shared/content/items.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")


## How many of a felled tree's ripe fruit fall where its crown lands (at most what it had).
const FRUIT_FALLS := Vector2i(3, 6)


## Fells the tree whose trunk holds the log cell `cut`: that log and the trunk above it
## go, with the leaves of the crown above it (the leaves whose nearest trunk this one
## is), and the tree falls toward `away` (x, z), lying on the ground as logs along
## that line and branches and seeds where its crown lands (see WorldData.add_drop).
## What stays below the cut is a stump, still noted as the tree: of a species with stumps
## drawn (TreeLooks `stumps`), always its foot's log and only that, wherever the axe struck
## (decision 4А of the trees' redraw, 2026-11-24): a stump of two or more logs is drawn as
## neither a stump nor the tree (Growth.stump_look), and with a neighbour's leaves over it
## read as a small tree still standing, which never fell on screen; such a stump struck down again is
## uprooted and leaves a log (`uproot`). A `young` tree (a
## sapling grown small, see WorldActions.grow_fields) leaves only branches. Returns the
## cells made air, the cut first; empty when `cut` is no log of a noted tree. What lies
## is of quality `q` (Quality.by_hand_of: the axe and the chopper's skill); `fruit` is how
## much ripe fruit it still had (ActionsGather.tree_fruits_left): some of it falls too; `luck` times its
## `seed_chance` its seeds fall (SkillSet.seed_luck: the feller's herbalism), as `found` (item, chance) -> bool says
## (the feller's Finds), by a plain roll without one (a storm's tree).
static func fell(w, cut: Vector3i, away: Vector2, young := false, q := Items.NORMAL_QUALITY,
		fruit := 0, luck := 1.0, found := Callable()) -> Array[Vector3i]:
	var at := Vector2i(cut.x, cut.z)
	if not w.trees.has(at) or w.get_cell(cut.x, cut.y, cut.z) != Mat.LOG:
		var none: Array[Vector3i] = []
		return none
	var s: Dictionary = Trees.SPECIES[w.trees[at]]
	if Growth.piece_look(w, at) >= 0:
		return cut_piece(w, cut, s, q)
	if not young and keeps_stump(s):
		var y0 := cut.y
		while w.get_cell(cut.x, y0 - 1, cut.z) == Mat.LOG:
			y0 -= 1
		if w.get_cell(cut.x, y0 + 1, cut.z) != Mat.LOG:
			return uproot(w, Vector3i(cut.x, y0, cut.z), s, q)
		cut = Vector3i(cut.x, y0 + 1, cut.z)
	var logs := 0
	while w.get_cell(cut.x, cut.y + logs, cut.z) == Mat.LOG:
		logs += 1
	var gone := clear(w, cut)
	var leaves := gone.size() - logs
	# A great trunk is thick as well as high: half as much wood again.
	if w.tree_age.get(at, 0) == Growth.GREAT_AGE:
		logs = ceili(logs * 1.5)
	# The things fall on the ground as it is now.
	if young:
		s = s.duplicate()
		s.log = ""
		s.seed = ""
		leaves = maxi(leaves, 120)
	_drops(w, cut, away, s, logs, leaves, q, fruit, luck, found)
	return gone


## A storm blows over the standing tree in column `col` toward `dir` (x, z; Storms): its
## trunk and crown go (clear), its stump stays as an axe leaves it, and the tree lies whole
## on the ground: its species' fallen trunk (TreeLooks piece "fallen", Growth.place_piece)
## in the column beside the stump whose own way (Growth.piece_line) lies nearest downwind
## (fallen_spot), chopped up later for its logs and branches (cut_piece). A species with no
## fallen trunk drawn, or no room for one, falls as an axe fells it (fell). On `rough`
## ground it need not lie level (_lies_free); it never lies on one of the `people` (where
## they stand, in cells). Returns the cells changed (the fallen trunk's log last); empty
## when no tree stands there.
static func blow_over(w, col: Vector2i, dir: Vector2, rough := false, people := []) -> Array[Vector3i]:
	var foot := []
	if Growth.standing_look(w, col, foot) < 0:
		var none: Array[Vector3i] = []
		return none
	var species: int = w.trees[col]
	var s: Dictionary = Trees.SPECIES[species]
	var spot: Variant = fallen_spot(w, col, dir, foot[0], s, rough, people)
	if spot == null:
		return fell(w, Vector3i(col.x, foot[0], col.y), dir)
	var gone := clear(w, Vector3i(col.x, foot[0] + (1 if keeps_stump(s) else 0), col.y))
	if gone.is_empty():
		return gone
	Growth.place_piece(w, spot.x, spot.y, spot.z, species, Growth.PIECE_FALLEN)
	w.note_edit(spot.x, spot.z)
	w.refresh_shapes()
	gone.append(spot)
	return gone


## How far (columns) from the stump the fallen trunk's column may be, and how near its own
## way must lie to the wind's (the cosine of the angle between them) at least.
const FALLEN_NEAR := 3
const FALLEN_ALONG := 0.8


## The cell where the fallen trunk of the tree of species `s` in column `col` (its foot at
## level `y`) lies blown down toward `dir` (see blow_over): a column within FALLEN_NEAR of
## the stump, downwind of it, whose piece's way (Growth.piece_line) lies along `dir`
## (FALLEN_ALONG), the nearest such; on ground as high as the foot's, with air over it and
## along the way the trunk lies, no tree or piece in it. On `rough` ground a level lower or
## higher will do. It keeps CLEAR_OF the `people`. Null for none, or when the species has no
## fallen trunk drawn.
static func fallen_spot(w, col: Vector2i, dir: Vector2, y: int, s: Dictionary, rough := false, people := []) -> Variant:
	var d: Dictionary = s.pictures.get("pieces", {}).get(TreeLooks.PIECES[Growth.PIECE_FALLEN], {})
	if d.is_empty() or dir.length() < 0.01:
		return null
	dir = dir.normalized()
	var best: Variant = null
	var best_score := -INF
	for dz in range(-FALLEN_NEAR, FALLEN_NEAR + 1):
		for dx in range(-FALLEN_NEAR, FALLEN_NEAR + 1):
			var c := col + Vector2i(dx, dz)
			if c == col or Vector2(dx, dz).dot(dir) < 0.5 or w.trees.has(c):
				continue
			var line := Growth.piece_line(d, c)
			var along := line.normalized().dot(dir)
			if along < FALLEN_ALONG:
				continue
			for lift: int in [0, -1, 1] if rough else [0]:
				var score := along - 0.1 * Vector2(dx, dz).length() - 0.3 * absi(lift)
				if score > best_score and _keeps_clear(c, line, people) and _lies_free(w, c, line, y + lift, rough):
					best_score = score
					best = Vector3i(c.x, y + lift, c.y)
	return best


## How far from the middle of somebody's feet a trunk lies at least (cells): on them it would hold them fast.
const CLEAR_OF := 1.6


## Whether a trunk lying from column `c` along `line` (Growth.piece_line) lies on none of the `people`.
static func _keeps_clear(c: Vector2i, line: Vector2, people: Array) -> bool:
	var at := Vector2(c.x + 0.5, c.y + 0.5)
	return people.all(func(p: Vector2) -> bool:
		return Geometry2D.get_closest_point_to_segment(p, at, at + line).distance_to(p) >= CLEAR_OF)


## From this share of its length on a trunk is thin and in branches.
const THIN := 0.6


## Whether a trunk lying from column `c` along `line` (Growth.piece_line), its log at level `y`,
## has level ground under it and air over it all the way, no thing set down in its way
## (2026-12-03 audit SIM-106: a storm's log lay in a chest). On `rough` ground a level
## lower under it will do, for it rests on its branches, and a level higher under its thin
## end.
static func _lies_free(w, c: Vector2i, line: Vector2, y: int, rough := false) -> bool:
	var at := Vector2(c.x + 0.5, c.y + 0.5)
	var reach := line.length()
	var way := line / reach
	for i in ceili(reach) + 1:
		var p := at + way * minf(float(i), reach)
		var x := floori(p.x)
		var z := floori(p.y)
		var on := y
		if rough and i > 0:
			if i >= reach * THIN and Mat.is_solid(w.get_cell(x, y, z)):
				on += 1
			elif w.get_cell(x, y - 1, z) == Mat.AIR and w.get_cell(x, y, z) == Mat.AIR:
				on -= 1
		if w.get_cell(x, on, z) != Mat.AIR or w.blocker_top(x, on, z) > 0.0 or not Mat.is_solid(w.get_cell(x, on - 1, z)) \
				or w.get_cell(x, on - 1, z) == Mat.LOG:
			return false
	return true


## Whether a tree of species `s` leaves a stump drawn as a picture when felled.
static func keeps_stump(s: Dictionary) -> bool:
	return not s.pictures.is_empty() and not s.pictures.get("stumps", []).is_empty()


## Uproots the stump whose log is `cell` (its last): the cell goes and one log of the
## species lies by it. Returns the cell made air.
static func uproot(w, cell: Vector3i, s: Dictionary, q := Items.NORMAL_QUALITY) -> Array[Vector3i]:
	var gone: Array[Vector3i] = [cell]
	w.set_cell(cell.x, cell.y, cell.z, Mat.AIR)
	w.refresh_shapes()
	if s.log != "":
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(cell)
		_drop(w, s.log, Vector2(cell.x + 0.5, cell.z + 0.5) + Vector2.from_angle(rng.randf() * TAU) * 0.6,
			rng.randf() * TAU, q)
	return gone


## Chops up the piece of wood lying in the column of `cell` (its log, Growth.piece_look):
## the cell goes, and the logs and twigs its kind gives (TreeLooks `pieces`) lie along the
## way it lay. Returns the cell made air.
static func cut_piece(w, cell: Vector3i, s: Dictionary, q := Items.NORMAL_QUALITY) -> Array[Vector3i]:
	var at := Vector2i(cell.x, cell.z)
	var kind: int = w.tree_pieces[at]
	var d: Dictionary = s.pictures.pieces[TreeLooks.PIECES[kind]]
	var gone: Array[Vector3i] = [cell]
	w.set_cell(cell.x, cell.y, cell.z, Mat.AIR)
	w.tree_pieces.erase(at)
	w.note_edit(cell.x, cell.z)
	w.refresh_shapes()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell)
	var dir := Growth.piece_line(d, at).normalized()
	var base := Vector2(cell.x + 0.5, cell.z + 0.5)
	var along := atan2(dir.y, dir.x)
	# Lying pieces spread their logs along their length; a broken trunk drops them by it.
	var length: float = 0.0 if kind == Growth.PIECE_BROKEN else float(d.reach) * 0.6
	var logs: int = d.logs if s.log != "" else 0
	for i in logs:
		var f := (i + 0.5) / logs
		var p := base + dir * (length * f) + Vector2(-dir.y, dir.x) * rng.randf_range(-0.5, 0.5)
		if kind == Growth.PIECE_BROKEN:
			p = base + Vector2.from_angle(rng.randf() * TAU) * 0.7
		_drop(w, s.log, p, along + rng.randf_range(-0.3, 0.3), q)
	for i in (d.twigs if s.twig != "" else 0):
		var p := base + dir * (rng.randf() * float(d.reach)) + Vector2(-dir.y, dir.x) * rng.randf_range(-1.5, 1.5)
		_drop(w, s.twig, p, rng.randf() * TAU, q)
	return gone


## Takes away the tree whose trunk holds the log cell `cut`, as fell does but leaving
## nothing on the ground: that log and the trunk above it, and the leaves of its crown.
## Returns the cells made air, the trunk first; empty when `cut` is no log of a noted tree.
static func clear(w, cut: Vector3i) -> Array[Vector3i]:
	var gone: Array[Vector3i] = []
	var at := Vector2i(cut.x, cut.z)
	if not w.trees.has(at) or w.get_cell(cut.x, cut.y, cut.z) != Mat.LOG:
		return gone
	var y := cut.y
	while w.get_cell(cut.x, y, cut.z) == Mat.LOG:
		gone.append(Vector3i(cut.x, y, cut.z))
		y += 1
	# Felled, it counts its years no more (a great one's stump stays noted).
	if w.tree_age.get(at, Growth.GREAT_AGE) != Growth.GREAT_AGE:
		w.tree_age.erase(at)
	# Trunks around, to leave the leaves of neighbouring crowns alone.
	var reach := Growth.TREE_REACH + 1
	var others: Array[Vector2i] = []
	for tz in range((cut.z - 2 * reach) | 1, cut.z + 2 * reach + 1, 2):
		for tx in range((cut.x - 2 * reach) | 1, cut.x + 2 * reach + 1, 2):
			# A stump left (Growth.stump_look) and a trunk lying on the ground (piece_look) hold no crown: the leaves over
			# them are of the trees standing round.
			var o := Vector2i(tx, tz)
			if w.trees.has(o) and o != at and w.log_col(tx, tz) != 0 and Growth.stump_look(w, o) < 0 and Growth.piece_look(w, o) < 0:
				others.append(o)
	var above: int = w.all_bits & ~((1 << cut.y) - 1)
	for c in gone:
		w.set_cell(c.x, c.y, c.z, Mat.AIR)
	for z in range(cut.z - reach, cut.z + reach + 1):
		for x in range(cut.x - reach, cut.x + reach + 1):
			var bits: int = w.leaf_col(x, z) & above
			if bits == 0 or not _nearest(Vector2i(x, z), at, others):
				continue
			# A crown is hundreds of leaves: a column of them goes at once.
			w.drop_leaves(x, z, bits)
			while bits != 0:
				var bit := bits & -bits
				bits ^= bit
				gone.append(Vector3i(x, w.level_of(bit), z))
	w.refresh_shapes()
	return gone


## Whether column `c` is no nearer any of `others` than to trunk `at`.
static func _nearest(c: Vector2i, at: Vector2i, others: Array[Vector2i]) -> bool:
	var d := (c - at).length_squared()
	if d > Growth.TREE_REACH * Growth.TREE_REACH * 2:
		return false
	for o in others:
		if (c - o).length_squared() < d:
			return false
	return true


## Lays what a felled tree leaves on the ground (the species' `log`, `twig` and `seed`,
## each when the species names one): a log for every two cells of trunk, end to end from
## the stump toward `away`, and twigs and seeds where the crown lands, more of them for a
## larger crown; of its ripe `fruit` (how much it had left) FRUIT_FALLS where the crown
## lands too.
static func _drops(w, cut: Vector3i, away: Vector2, s: Dictionary, logs: int, leaves: int, q: int,
		fruit: int, luck: float, found: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cut)
	var dir := away.normalized() if away.length() > 0.01 else Vector2.from_angle(rng.randf() * TAU)
	var side := Vector2(-dir.y, dir.x)
	var base := Vector2(cut.x + 0.5, cut.z + 0.5)
	var along := atan2(dir.y, dir.x)
	for i in (maxi(1, (logs + 1) / 2) if s.log != "" else 0):
		var p := base + dir * (2.0 + i * 1.8) + side * rng.randf_range(-0.4, 0.4)
		_drop(w, s.log, p, along + rng.randf_range(-0.3, 0.3), q)
	if leaves == 0:
		return
	var crown: float = 2.0 * s.crown[0]
	var land := base + dir * (logs + crown)
	for i in (clampi(leaves / 60, 2, 8) if s.twig != "" else 0):
		var p := land + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * crown
		_drop(w, s.twig, p, rng.randf() * TAU, q)
	var chance: float = s.get("seed_chance", 1.0) * luck
	if s.seed != "" and (found.call(s.seed, chance) if found.is_valid() else rng.randf() < chance):
		var fall: Array = s.get("seed_fall", [2, 4])
		for i in rng.randi_range(fall[0], maxi(fall[0], fall[1])):
			var p := land + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * crown * 0.8
			_drop(w, s.seed, p, rng.randf() * TAU, q)
	if s.get("fruit", "") != "":
		for i in mini(fruit, rng.randi_range(FRUIT_FALLS.x, FRUIT_FALLS.y)):
			var p := land + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * crown * 0.8
			_drop(w, s.fruit, p, rng.randf() * TAU, q)


## One thing of `kind` lying on the ground at column point `p` (in cells), turned by
## `angle`, of quality `q`; none over open water.
static func _drop(w, kind: String, p: Vector2, angle: float, q: int) -> void:
	var h: float = w.ground_height(p.x, p.y)
	if h < 0.0:
		return
	w.add_drop(kind, Vector3(p.x, h, p.y) * w.CELL, angle, w.heap_data(1, q))
