extends SceneTree
## Fits each tree species' look.yaml (TreeLooks: what the server grows its trees by and holds a body off them by) to
## its looks in 3D (volume.yaml, tools/art/trees/src/export_p3d.py, as the client draws them: TreeVolumes):
## - crown: each look's crown cells, column by column (TreeLooks.crown_of): a cell of the tree's own frame is crown
##   when its middle is within a clump's leaves (CLUMP_ACROSS across, CLUMP_UP up and down: a clump's card faces the
##   camera, so it stands half as high as it is wide in the world), a frond's spray (its card's half width across,
##   FROND_UP of it up and down), a willow's bunch (BUNCH_DROP of its drawing's height down from its anchor), or holds a
##   corner of the crown's body (its core, a palm's leaves); the cells between them in a column too, from CROWN_LOW
##   cells over the foot's up. A look with no crown in 3D (the dead tree's) has its crown where its limbs spread (the
##   twigs to gather, the cursor), as the dead trees' crowns always were.
## - trunk: its cells of log, kept from the file, lowered where its crown would not reach over them on some side for
##   some own height (Growth._probes tells a standing tree from a stump cut as high by the leaves over its top), the
##   smaller looks' of its variant with it (a look is told by its height: Growth.standing_look). The looks are
##   volume.yaml's (its sizes and variants, in its order): a variant the file has not yet (export_p3d.py's VARIANTS
##   raised) starts from the trunk of its size's variant that many less (the file's count: 2 and 3 from 0 and 1), a
##   great look from the thick ones' (_great).
## - ring: its trunk's bark (the first tube of its wood) as rings by height, from its foot up to its cells of log, as
##   few as keep the bark within RING_TOL px; its stumps' up to their cuts (`top`, kept: export_p3d cuts its stumps
##   there), a broken trunk's up to its top.
## - axis: the line a log's and a fallen trunk's bark lies along (its first tube), as few points as keep it in RING_TOL.
## Colours, `since`, the pieces' logs, twigs and reach are kept; the file is written whole in this layout.
## godot --headless --path . --script res://tools/tree_fit.gd [-- oak,spruce,... [--since N]]
## (--since N: `since` raised to N, WorldCells.TREE_LOOKS once the crown cells changed: old worlds grow their trees
## again.) view_trees_test._test_tree_fit checks every look.yaml is as this writes it.

const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Content := preload("res://src/shared/content/content.gd")
const Yaml := preload("res://src/shared/content/yaml.gd")

## Pixels a world unit and a cell.
const TEX := 16.0
const CELL := 8.0
## How far across from its middle a clump's leaves reach, and up and down (px).
const CLUMP_ACROSS := 10.0
const CLUMP_UP := 6.0
## A frond's spray up and down off its line, a part of its half width across.
const FROND_UP := 0.5
## A willow's bunch hangs this part of its drawing's height down from its anchor (its card faces the camera: a pixel
## down the screen is half a pixel down in the world), as wide as its drawing.
const BUNCH_DROP := 0.5
## The lowest crown cell over the foot's (a body walks and builds under a crown).
const CROWN_LOW := 2
## The cells across (each way) the crown's columns are looked for in, the tree's own frame: beyond Growth.TREE_REACH
## for its smallest own height.
const CROWN_REACH := 10
## How far (px) a ring or an axis point may be off the bark it stands for.
const RING_TOL := 0.25


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var only: PackedStringArray = []
	var since := 0
	var i := 0
	while i < args.size():
		if args[i] == "--since" and i + 1 < args.size():
			since = int(args[i + 1])
			i += 1
		elif not args[i].begins_with("--"):
			only = args[i].split(",")
		i += 1
	_match_volumes()
	TreeVolumes.setup()
	var wrote := 0
	for sp in Trees.SPECIES.size():
		var s: Dictionary = Trees.SPECIES[sp]
		if not only.is_empty() and not only.has(s.id.get_slice(":", 1)):
			continue
		var text := fit_text(sp, since)
		if text == "":
			continue
		var path := Content.asset(s, str(s.picture))
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			push_error("tree fit: cannot write %s" % path)
			continue
		f.store_string(text)
		f.close()
		wrote += 1
		print("tree fit: %s" % path)
	print("tree fit: %d files" % wrote)
	quit()


## Each species' looks (TreeLooks.read) as many as its volume.yaml's, in their order, so TreeVolumes takes it: a look
## the file has not is its size's of the variant the file's count less (_from_file), with the volume's variant.
static func _match_volumes() -> void:
	for sp in Trees.SPECIES.size():
		var p: Dictionary = Trees.SPECIES[sp].pictures
		if p.is_empty() or str(p.get("volume", "")) == "":
			continue
		var data: Variant = Content.parsed(p.volume)
		if not data is Dictionary or not data.get("looks") is Array or data.looks.size() == p.looks.size():
			continue
		var mine := []
		var most := 0
		for l: Variant in data.looks:
			var look: Dictionary = _from_file(p.looks, float(l.size), int(l.variant)).duplicate()
			if look.is_empty():
				look = _great(p.looks, float(l.size))
			look.variant = int(l.variant)
			most = maxi(most, look.variant)
			mine.append(look)
		p.looks = mine
		p.variants = most + 1


## The most cells of log a great tree has (where its thick one has fewer): a higher trunk would find no room under the
## world's ceiling (Growth.open_height).
const GREAT_TRUNK := 20


## The great look (Growth.GREAT, of size `size`) the file has not yet: the thick one's with a trunk as much higher as it is
## larger, GREAT_TRUNK at most, and higher than the thick ones' anyway (a look is told by its trunk's height).
static func _great(looks: Array, size: float) -> Dictionary:
	var thick := looks.filter(func(l: Dictionary) -> bool: return absf(float(l.size) - 1.0) < 0.005)
	var most := 0
	for l: Dictionary in thick:
		most = maxi(most, int(l.trunk))
	var look: Dictionary = thick[0].duplicate()
	look.size = size
	look.trunk = maxi(most + 1, mini(roundi(most * GREAT_BY), GREAT_TRUNK))
	return look


## How many times the thick tree the great one is (tools/art/trees/src/grow_sizes.py).
const GREAT_BY := 1.45


## The look of `looks` (a look.yaml's: dictionaries with size, variant) of size `size` and variant `variant`, else of
## that size and the variant the file's count less (its variants 0, 1: 2 takes 0's, 3 takes 1's), {} none.
static func _from_file(looks: Array, size: float, variant: int) -> Dictionary:
	var have := 0
	for l: Dictionary in looks:
		have = maxi(have, int(l.variant) + 1)
	for l: Dictionary in looks:
		if absf(float(l.size) - size) < 0.005 and int(l.variant) == variant % maxi(have, 1):
			return l
	return {}


## The text of species `sp`'s look.yaml fitted to its looks in 3D (TreeVolumes, set up), its `since` raised to
## `since` if that is higher; "" when it has no file or no 3D looks.
static func fit_text(sp: int, since := 0) -> String:
	var s: Dictionary = Trees.SPECIES[sp]
	if s.pictures.is_empty() or not TreeVolumes.looks.has(sp):
		return ""
	var path := Content.asset(s, str(s.picture))
	var yaml := Yaml.new()
	var data: Variant = yaml.parse(Content.text(path), path)
	if yaml.error != "" or not data is Dictionary or not data.get("looks") is Array:
		return ""
	var vols: Array = TreeVolumes.looks[sp]
	var looks := []
	var file_looks: Array = data.looks
	for i in s.pictures.looks.size():
		# The volume's looks (_match_volumes), the trunk the file gives that size and variant (or its first two's).
		var l: Dictionary = s.pictures.looks[i]
		if l.get("twin", false):
			continue
		var lk: Dictionary = vols[i] if i < vols.size() else {}
		var had := _from_file(file_looks, float(l.size), int(l.variant))
		looks.append({"size": float(l.size), "variant": int(l.variant), "trunk": int(had.get("trunk", l.trunk)),
			"crown": crown_cells(lk)})
	_fit_trunks(looks)
	# Its trunk's rings up to its cells of log, as fitted.
	for i in looks.size():
		looks[i].ring = _rings(vols[i] if i < vols.size() else {}, 0.0, looks[i].trunk * CELL)
	var stumps := []
	var cuts: Array = TreeVolumes.stumps.get(sp, [])
	var tops := []
	for st: Variant in data.get("stumps", []):
		if st is Dictionary:
			tops.append([float(st.get("size", 0.0)), float(st.get("top", CELL))])
	if not tops.is_empty():
		for i in looks.size():
			# One a look (as volume.yaml's), cut where the file's stump of its size is (its variants cut alike).
			var lk: Dictionary = cuts[i] if i < cuts.size() else {}
			var top: float = float(lk.cut) * TEX if lk.has("cut") else tops[0][1]
			for t: Array in tops:
				if absf(t[0] - looks[i].size) < 0.005:
					top = t[1]
			stumps.append({"size": looks[i].size, "variant": looks[i].variant, "top": top,
				"ring": _rings(lk, 0.0, top)})
	var pieces := {}
	var pd: Variant = data.get("pieces", {})
	var lying: Dictionary = TreeVolumes.pieces.get(sp, {})
	for kind in TreeLooks.PIECES.size():
		var name: String = TreeLooks.PIECES[kind]
		var d: Variant = pd.get(name) if pd is Dictionary else null
		if not d is Dictionary:
			continue
		var piece := {"logs": int(d.get("logs", 1)), "twigs": int(d.get("twigs", 0)), "reach": float(d.get("reach", 1.0))}
		var lk: Dictionary = lying.get(kind, {})
		if name == "broken":
			var ring := _rings(lk, 0.0, INF)
			piece.top = ring[-1][0] if not ring.is_empty() else CELL
			piece.ring = ring
		else:
			var tubes := tubes_of(lk.parts[1]) if not lk.is_empty() else []
			piece.axis = _simplified(tubes[0]) if not tubes.is_empty() else []
		pieces[name] = piece
	var kept := {}
	for k in ["leaves", "bark", "dry", "blossom", "autumn", "fruit", "fruit_unripe", "wood"]:
		if data.get(k) is Array:
			kept[k] = data[k]
	kept.evergreen = data.get("evergreen", false) == true
	kept.fruit_size = int(data.get("fruit_size", 0))
	kept.fruit_share = data.get("fruit_share")
	kept.fruit_pairs = data.get("fruit_pairs", false) == true
	kept.since = maxi(int(data.get("since", 1)), since)
	kept.volume = str(data.get("volume", ""))
	return _text(kept, looks, stumps, pieces)


## Marks in `cols` (crown_cells) what crown part `crown` of a look fills, its fronds and bunches as large as `frond`, `bunch`.
static func _mark_crown(cols: Dictionary, crown: Dictionary, frond: Vector3, bunch: Vector3) -> void:
	var pos: PackedVector3Array = crown.pos
	var nrm: PackedVector3Array = crown.nrm
	var custom: PackedFloat32Array = crown.custom
	for q in int(crown.quads):
		var b := q * 4
		var p := pos[b] * TEX
		var kind := int(custom[b * 4])
		if kind % 8 == 0:
			_mark(cols, p, p, CLUMP_ACROSS, CLUMP_UP)
		elif kind % 8 == 1:
			# A frond's card from its root along its way (TreeVolumes._rings' measure), a pine's tuft packing its scale.
			var sc := custom[b * 4 + 1]
			if (kind >> 3) & 4 != 0:
				sc = float(int(roundf(sc)) & 255) / 64.0
			var half := (maxf(frond.x, frond.y) + 1.0) * sc
			_mark(cols, p, p + nrm[b].normalized() * (1.08 * frond.z * sc), half, half * FROND_UP)
		elif kind % 8 == 6:
			# A bunch's card stands on its anchor (all its corners there) and hangs from it as its drawing.
			_mark(cols, p + Vector3(0.0, bunch.z * BUNCH_DROP, 0.0),
				p - Vector3(0.0, (bunch.y - bunch.z) * BUNCH_DROP, 0.0), bunch.x * 0.5, bunch.x * 0.5 * FROND_UP)
		else:
			var mid := Vector3.ZERO
			for k in 4:
				_point(cols, pos[b + k] * TEX)
				mid += pos[b + k] * TEX
			_point(cols, mid / 4.0)


## The crown cells of 3D look `lk` (TreeVolumes._look) as look.yaml's `crown` gives them (TreeLooks.crown_of): [x0, z0,
## nx, nz, spans in base64]; [] for none.
static func crown_cells(lk: Dictionary) -> Array:
	if lk.is_empty():
		return []
	# Each column (its own frame x, z + CROWN_REACH) -> [its lowest cell, its highest].
	var cols := {}
	_mark_crown(cols, lk.parts[0], lk.frond, lk.bunch)
	# A broadleaf's dark core is not drawn (TreeVolumes._opened), but its crown is as full of leaves as it was.
	if lk.has("core"):
		_mark_crown(cols, lk.core, lk.frond, lk.bunch)
	if cols.is_empty():
		# No crown drawn (the dead tree): where its limbs spread, the corners of its wood over its trunk's first fork.
		var tubes := tubes_of(lk.parts[1])
		var fork: float = tubes[0][-1][1] if not tubes.is_empty() else 0.0
		var wood: Dictionary = lk.parts[1]
		var wpos: PackedVector3Array = wood.pos
		var wcu: PackedFloat32Array = wood.custom
		for v in wpos.size():
			if int(wcu[v * 4]) % 8 == 4 and wpos[v].y * TEX >= fork * 0.5:
				_point(cols, wpos[v] * TEX)
	var x0 := 1 << 20
	var z0 := 1 << 20
	var x1 := -(1 << 20)
	var z1 := -(1 << 20)
	for c: Vector2i in cols:
		var span: Vector2i = cols[c]
		if maxi(span.x, CROWN_LOW) > span.y:
			continue
		x0 = mini(x0, c.x)
		z0 = mini(z0, c.y)
		x1 = maxi(x1, c.x)
		z1 = maxi(z1, c.y)
	if x1 < x0:
		return []
	var spans := PackedByteArray()
	spans.resize((x1 - x0 + 1) * (z1 - z0 + 1) * 2)
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var span: Vector2i = cols.get(Vector2i(x, z), Vector2i(1, 0))
			var lo := maxi(span.x, CROWN_LOW)
			if lo <= span.y:
				var i := ((z - z0) * (x1 - x0 + 1) + x - x0) * 2
				spans[i] = lo
				spans[i + 1] = span.y - lo + 1
	return [x0, z0, x1 - x0 + 1, z1 - z0 + 1, Marshalls.raw_to_base64(spans)]


## Takes into `cols` the cells whose middles are within `across` px across and `up` px up or down of the line from `a`
## to `b` (px of the tree's own frame).
static func _mark(cols: Dictionary, a: Vector3, b: Vector3, across: float, up: float) -> void:
	var k := across / maxf(up, 0.01)
	var lo := a.min(b) - Vector3(across, up, across)
	var hi := a.max(b) + Vector3(across, up, across)
	# Heights scaled by k: the reach round the line is a ball of `across` there.
	var sa := Vector3(a.x, a.y * k, a.z)
	var sb := Vector3(b.x, b.y * k, b.z)
	for z in range(ceili(lo.z / CELL - 0.5), floori(hi.z / CELL + 0.5) + 1):
		for x in range(ceili(lo.x / CELL - 0.5), floori(hi.x / CELL + 0.5) + 1):
			if absi(x) > CROWN_REACH or absi(z) > CROWN_REACH:
				continue
			for y in range(maxi(0, floori(lo.y / CELL)), floori(hi.y / CELL) + 1):
				var m := Vector3(x * CELL, (y + 0.5) * CELL * k, z * CELL)
				var near := Geometry3D.get_closest_point_to_segment(m, sa, sb)
				if near.distance_squared_to(m) <= across * across:
					_take(cols, x, y, z)


## Takes into `cols` the cell that holds point `p` (px of the tree's own frame).
static func _point(cols: Dictionary, p: Vector3) -> void:
	var x := floori(p.x / CELL + 0.5)
	var z := floori(p.z / CELL + 0.5)
	if absi(x) <= CROWN_REACH and absi(z) <= CROWN_REACH and p.y >= 0.0:
		_take(cols, x, floori(p.y / CELL), z)


static func _take(cols: Dictionary, x: int, y: int, z: int) -> void:
	var c := Vector2i(x, z)
	var span: Vector2i = cols.get(c, Vector2i(y, y))
	cols[c] = Vector2i(mini(span.x, y), maxi(span.y, y))


## The cells of log of `looks` (fit_text's, their crowns fitted) lowered where a crown grown at some own height
## (Growth.own_of), turned any way (TreeLooks.TURNS), on a foot of either parity, has no point whose leaves reach over
## its trunk's top (Growth._probes would find none), and so each variant's looks stay as many cells apart as they were,
## each at least 2 (a look is told by its trunk's height).
static func _fit_trunks(looks: Array) -> void:
	var variants := 0
	for l: Dictionary in looks:
		variants = maxi(variants, int(l.variant) + 1)
		var look := {"trunk": l.trunk}
		TreeLooks.crown_of(look, l.crown if not l.crown.is_empty() else null)
		if look.crown[2] == 0:
			continue
		var cap: int = l.trunk
		var ways := []
		for step in Growth.OWN_STEPS + 1:
			for turn in TreeLooks.TURNS:
				for odd in 2:
					var top := -1
					var points := Growth._offsets(look, turn, odd, step)
					for p: Vector3i in points:
						top = maxi(top, p.y)
					ways.append(points)
					cap = mini(cap, top + 1)
		l.trunk = maxi(2, cap)
		l.room = _room(ways, l.trunk)
	for v in variants:
		var above := 1 << 20
		for i in range(looks.size() - 1, -1, -1):
			if looks[i].variant == v:
				looks[i].trunk = mini(looks[i].trunk, above - 1)
				above = looks[i].trunk


## The cells over a trunk of `trunk` up to the lowest leaves of the points that tell the tree from a stump (Growth._probes),
## the most of all the `ways` it is grown and turned (the points of its crown in each).
static func _room(ways: Array, trunk: int) -> int:
	var most := 0
	for points: Array[Vector3i] in ways:
		# The nearest few (Growth._nearer: across first, then up), their keys in order.
		var near := PackedInt32Array()
		for p in points:
			if p.y + 1 < trunk:
				continue
			var key := (p.x * p.x + p.z * p.z) * 256 + p.y
			if near.size() < Growth.PROBES or key < near[-1]:
				near.insert(near.bsearch(key), key)
				if near.size() > Growth.PROBES:
					near.resize(Growth.PROBES)
		var low := 1 << 20
		for key in near:
			low = mini(low, maxi(key % 256 - 1, trunk) + 1 - trunk)
		if not near.is_empty():
			most = maxi(most, low)
	return most


## The rings (look.yaml `ring`) of the first tube of 3D look `lk`'s wood (its trunk), from height `from` px over its
## foot up to `to` (as far as it rises: its top), as few as keep them within RING_TOL of it: [[h, x, z, r], ...] px;
## [] none.
static func _rings(lk: Dictionary, from: float, to: float) -> Array:
	if lk.is_empty():
		return []
	var tubes := tubes_of(lk.parts[1])
	if tubes.is_empty():
		return []
	# Its rings while it rises, cut at `from` and `to`.
	var all: Array = tubes[0]
	var up := []
	for i in all.size():
		var r: Array = all[i]
		if i > 0 and r[1] <= all[i - 1][1]:
			break
		up.append(r)
	var out := []
	for i in up.size():
		var r: Array = up[i]
		var prev: Array = up[i - 1] if i > 0 else r
		if r[1] < from:
			continue
		if prev[1] < from and r[1] > from:
			out.append(_between(prev, r, from))
		if r[1] >= to:
			if prev[1] < to:
				out.append(_between(prev, r, to))
			break
		out.append(r)
	var rings := []
	for r: Array in _simplified(out):
		rings.append([r[1], r[0], r[2], r[3]])
	return rings


## The point of tube points `a`, `b` ([x, y, z, r]) at height `y`.
static func _between(a: Array, b: Array, y: float) -> Array:
	var t := (y - float(a[1])) / maxf(float(b[1]) - float(a[1]), 0.000001)
	return [lerpf(a[0], b[0], t), y, lerpf(a[2], b[2], t), lerpf(a[3], b[3], t)]


## The tubes of wood part `part` (TreeVolumes._look's parts[1]) as export_p3d.tube_quads lays them (a stretch between
## two rings a quad for each of its sides, stretch by stretch): each its rings [[x, y, z, r], ...] px (the axis in the
## tree's own frame, the middle of a ring's corners, and the radius), in the order they come.
static func tubes_of(part: Dictionary) -> Array:
	var pos: PackedVector3Array = part.pos
	var uv: PackedVector2Array = part.uv
	var custom: PackedFloat32Array = part.custom
	var n: int = part.quads
	var tubes := []
	var q := 0
	while q < n:
		var b := q * 4
		if int(custom[b * 4]) % 8 != 4:
			q += 1
			continue
		# The quads round this stretch: its rings' radii, and the bark's along at one of them (a ring cut aslant, a
		# tube's first or last at a cut, has its corners moved along the tube: p3d_wood.tube_cut).
		var e := q + 1
		while e < n and int(custom[e * 16]) % 8 == 4 and custom[e * 16 + 1] == custom[b * 4 + 1] \
				and custom[e * 16 + 5] == custom[b * 4 + 5] and (uv[e * 4].y == uv[b].y or uv[e * 4 + 1].y == uv[b + 1].y):
			e += 1
		var a0 := Vector3.ZERO
		var a1 := Vector3.ZERO
		for k in range(q, e):
			a0 += pos[k * 4]
			a1 += pos[k * 4 + 1]
		a0 *= TEX / (e - q)
		a1 *= TEX / (e - q)
		var r0 := custom[b * 4 + 1]
		var r1 := custom[(b + 1) * 4 + 1]
		var last: Array = tubes[-1][-1] if not tubes.is_empty() else []
		if not last.is_empty() and Vector3(last[0], last[1], last[2]).distance_to(a0) < 0.01 and absf(last[3] - r0) < 0.001:
			tubes[-1].append([a1.x, a1.y, a1.z, r1])
		else:
			tubes.append([[a0.x, a0.y, a0.z, r0], [a1.x, a1.y, a1.z, r1]])
		q = e
	return tubes


## Points `pts` ([[x, y, z, r], ...]) as few as keep each one left out within RING_TOL of the line between the two kept
## round it (its place and its radius), the ends kept (Douglas-Peucker), rounded to tenths of a pixel.
static func _simplified(pts: Array) -> Array:
	if pts.size() <= 2:
		return _rounded(pts)
	var keep := []
	keep.resize(pts.size())
	keep.fill(false)
	keep[0] = true
	keep[-1] = true
	var todo := [[0, pts.size() - 1]]
	while not todo.is_empty():
		var span: Array = todo.pop_back()
		var a: Array = pts[span[0]]
		var b: Array = pts[span[1]]
		var pa := Vector3(a[0], a[1], a[2])
		var pb := Vector3(b[0], b[1], b[2])
		var worst := -1
		var most := RING_TOL
		for i in range(span[0] + 1, span[1]):
			var p: Array = pts[i]
			var at := Vector3(p[0], p[1], p[2])
			var near := Geometry3D.get_closest_point_to_segment(at, pa, pb)
			var t := (near - pa).length() / maxf((pb - pa).length(), 0.000001)
			var off := maxf(near.distance_to(at), absf(float(p[3]) - lerpf(a[3], b[3], t)))
			if off > most:
				most = off
				worst = i
		if worst >= 0:
			keep[worst] = true
			todo.append([span[0], worst])
			todo.append([worst, span[1]])
	var out := []
	for i in pts.size():
		if keep[i]:
			out.append(pts[i])
	return _rounded(out)


static func _rounded(pts: Array) -> Array:
	var out := []
	for p: Array in pts:
		var r := []
		for v: float in p:
			r.append(snappedf(v, 0.1))
		out.append(r)
	return out


## A number as look.yaml writes it: tenths at most, no trailing zero.
static func _n(v: float) -> String:
	var s := "%.1f" % snappedf(v, 0.1)
	if s.ends_with(".0"):
		s = s.left(-2)
	return "0" if s == "-0" else s


static func _list(pts: Array) -> String:
	var parts := PackedStringArray()
	for p: Array in pts:
		var row := PackedStringArray()
		for v: float in p:
			row.append(_n(v))
		parts.append("[" + ", ".join(row) + "]")
	return "[" + ", ".join(parts) + "]"


static func _colours(cs: Array) -> String:
	var parts := PackedStringArray()
	for c: Variant in cs:
		parts.append("\"%s\"" % str(c))
	return "[" + ", ".join(parts) + "]"


## The file's text: its header, its colours, its looks, stumps and pieces as fitted.
static func _text(kept: Dictionary, looks: Array, stumps: Array, pieces: Dictionary) -> String:
	var L := PackedStringArray([
		"# The species' looks: the data the server grows its trees by and the client draws them from (in 3D: volume.yaml,",
		"# made by tools/art/trees/src/export_p3d.py); the numbers fitted to the 3D looks by tools/tree_fit.gd (TreeLooks).",
		"# A look: its size and variant (Growth.look_index), trunk (cells of log up from the foot), ring (its trunk's bark",
		"# by height: [height over the foot, x, z, radius], px, the axis in the tree's own frame: x east, z south), crown",
		"# (its cells, column by column of the tree's own frame: x0, z0, nx, nz, base64 of the lowest cell over the foot's",
		"# and how many cells up, x fastest). leaves, bark, dry, blossom, wood: the colours of the steps of its leaves,",
		"# bark, dry leaves kept in winter, blossom and cut wood (6 and the resin's; TreeVolumes' ramps); autumn: the colour",
		"# its leaves' middle step turns in autumn (none: the season's shared tint); fruit, fruit_size: the colour of its",
		"# fruit in summer and how many px across (none: no fruit); evergreen: it",
		"# keeps its leaves all year (the hot zones', the palms); since: the trees' looks (WorldCells.TREE_LOOKS) its",
		"# looks came with. room: the cells over its trunk up to its lowest leaves there, where more than TreeLooks.ROOM."])
	for k in ["leaves", "bark", "dry", "blossom", "autumn", "fruit", "fruit_unripe"]:
		if kept.has(k):
			L.append("%s: %s" % [k, _colours(kept[k])])
	if int(kept.get("fruit_size", 0)) > 0:
		L.append("fruit_size: %d" % int(kept.fruit_size))
	if kept.get("fruit_share") != null:
		L.append("fruit_share: %s" % str(kept.fruit_share))
	if kept.get("fruit_pairs", false):
		L.append("fruit_pairs: true")
	if kept.evergreen:
		L.append("evergreen: true")
	if int(kept.since) > 1:
		L.append("since: %d" % int(kept.since))
	L.append("looks:")
	for l: Dictionary in looks:
		var c: Array = l.crown
		var crown := "[%d, %d, %d, %d, \"%s\"]" % c if not c.is_empty() else "[0, 0, 0, 0, \"\"]"
		var room := "room: %d, " % l.room if int(l.get("room", 0)) > TreeLooks.ROOM else ""
		L.append("  - {size: %.2f, variant: %d, trunk: %d, %sring: %s, crown: %s}" % [l.size, l.variant, l.trunk, room,
			_list(l.ring), crown])
	if kept.has("wood"):
		L.append("wood: %s" % _colours(kept.wood))
	if not stumps.is_empty():
		L.append("# The stump a felled tree leaves, one a look: top (px its cut stands over its foot, where the exporter")
		L.append("# cuts it), ring (its bark as a tree's), which hold a body off (Body).")
		L.append("stumps:")
		for st: Dictionary in stumps:
			L.append("  - {size: %.2f, variant: %d, top: %s, ring: %s}" % [st.size, st.variant, _n(st.top), _list(st.ring)])
	if not pieces.is_empty():
		L.append("# The pieces lying in the woods (Growth.place_piece): logs and twigs, what the axe makes of it; reach, cells")
		L.append("# it lies out from its column at most; axis, the line a log's and a fallen trunk's bark lies along ([x, y,")
		L.append("# z, radius], px, its own frame: x along its way); a broken trunk's top and ring, as a stump's (Body).")
		L.append("pieces:")
		for name: String in TreeLooks.PIECES:
			if not pieces.has(name):
				continue
			var d: Dictionary = pieces[name]
			L.append("  %s:" % name)
			L.append("    logs: %d" % d.logs)
			L.append("    twigs: %d" % d.twigs)
			L.append("    reach: %s" % _n(d.reach))
			if d.has("axis"):
				L.append("    axis: %s" % _list(d.axis))
			if d.has("ring"):
				L.append("    top: %s" % _n(d.top))
				L.append("    ring: %s" % _list(d.ring))
	if kept.volume != "":
		L.append("# Drawn in 3D (tools/art/trees/src/export_p3d.py): what volume.yaml holds.")
		L.append("volume: %s" % kept.volume)
	return "\n".join(L) + "\n"
