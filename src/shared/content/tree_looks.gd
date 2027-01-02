extends RefCounted
## A tree species' looks (`picture` in trees.yaml: the bundle's tree/look.yaml): a few looks (sizes and
## variants), the cells of each look's crown, the rings its trunk holds a body off by, its stumps and the pieces of it
## lying in the woods, and its colours. The numbers are fitted to the species' looks in 3D (volume.yaml, the client's
## TreeVolumes) by tools/tree_fit.gd: Growth grows such a tree's trunk and crown cells from its look, Body holds a body
## off its trunk, stumps and pieces as they are drawn.

const Content := preload("res://src/shared/content/content.gd")
const Yaml := preload("res://src/shared/content/yaml.gd")

## How many variants each size has (the looks are size by size, a variant each in turn): export_p3d.py's. A species'
## file may hold another count (`variants`, read).
const VARIANTS := 2
## The room over its trunk (read) of a look whose file gives none.
const ROOM := 3
## The young tree's and the sapling's variants (volume.yaml `young`, `sapling`: export_p3d.py's YOUNG_VARIANTS).
const YOUNG_VARIANTS := 2
## How many ways round a tree may stand (Growth.turn_of: a turn is TURNS-ths of a full one, turn_angle): as many as
## the 3D trees' shader is told (tree_volume.gdshader: the low 3 bits in COLOR.a, the high 3 over the bark map in
## COLOR.b), 5.6 degrees apart; until 2026-11-30 eight.
const TURNS := 64

## The kinds of pieces of wood lying in the woods (look.yaml `pieces`), in the order of
## Growth.PIECE_LOG, PIECE_FALLEN, PIECE_BROKEN.
const PIECES := ["log", "fallen", "broken"]

## How far the middle of a body's feet keeps off a trunk's ring or a lying piece's bark (Body): pixels, the feet's own
## half width.
const FEET := 3.0
## Pixels a cell (16 a world unit, a cell half a unit).
const TEXELS_CELL := 8.0
## The radius of the trunk of a look whose look.yaml gives no `ring` (px).
const NO_RING := 4.0
## How much larger or smaller than its look each tree grows (Growth.own_scale: its rings and its stump's with it), the
## most a tree grows (1 + it).
const OWN_SPREAD := 0.15
const OWN_MOST := 1.0 + OWN_SPREAD
## The farthest any look's, stump's or broken trunk's ring holds the feet from its column's middle (cells, FEET with
## it, a tree grown its largest), so a body looks for trunks only this far round.
static var hold_most := 0.0
## The farthest any piece's bark lying along its axis (`axis`) holds the feet from its column's middle (cells, FEET
## with it).
static var lying_most := 0.0


## The looks of species record `s`, from its `picture` file (a path in its bundle): a Dictionary {since, leaves:
## [Color], bark: [Color], looks: [look], variants}, `since` the trees' looks (WorldCells.TREE_LOOKS) its looks came
## with, 1 unless the file says (a chunk saved at an earlier one grows the species' trees again), `variants` how many
## each size has (its looks size by size, a variant each in turn: Growth.look_index). Each look {size, variant,
## trunk (cells of log up from its foot), room (the cells over its trunk up to the lowest leaves there, however it is
## grown and turned, ROOM unless the file says: Growth.open_height), crown: [x0, z0, nx, nz] and spans (crown_of), rings (rings_of: its trunk's,
## from its foot up to `top`, its cells of log), top, hold (how far from its column's middle the rings hold the feet at
## most, FEET with it, the tree grown OWN_MOST: cells)}. For the seasons (TreeVolumes' ramps) `dry` the 7 steps of the
## dry leaves a tree that keeps them shows in winter, `blossom` the 7 of its spring blossom ([] none) and `autumn` the
## colour its leaves' middle step turns in autumn ([] the season's shared tint), `fruit` the colour of its fruit in
## summer ([] none; more than one: its shades, up to TreeVolumes.FRUIT_SHADES), `fruit_size` how many px across (2 to
## 4; 4 a ball), `fruit_share` how thick it hangs (TreeVolumes._fruits: about the share of the crown's 9-px squares
## holding one), `fruit_pairs` true for fruit in pairs
## (cherries), `fruit_unripe` its green and turning colours while it ripens on the tree (Sky.fruit_ripe; [] it hangs
## ripe), `evergreen` true for a tree that
## keeps its summer leaves all year (the hot zones', the palms), `volume` the file of its looks in 3D (the client's
## TreeVolumes; "" none); empty when it has none or it cannot be read. The stump a felled tree leaves
## (Growth.stump_look): `stumps` its looks, one a look (stump_of), {size, variant, rings, top: how high its cut stands
## over its foot, hold, cut: true}, `wood` the colours of its cut wood (6 steps, then the resin's); a tree and its stump
## grow its own height (Growth.own_scale: their rings with it, a stump's top too; `grows` true). The pieces of it
## lying in the woods (Growth.place_piece): `pieces` by kind ("log", "fallen", "broken": the order of Growth's
## PIECE_*), each {logs, twigs (what the axe makes of it), reach (cells it lies out from its column at most)}, a log and
## a fallen trunk with `axis` (axis_of: the line its bark lies along, which holds a body off, Body._piece_touched), a
## broken trunk standing as a stump does (rings, top, hold), all of them as their look is (no own height).
static func read(s: Dictionary) -> Dictionary:
	var file: String = s.get("picture", "")
	if file == "":
		return {}
	var path := Content.asset(s, file)
	var yaml := Yaml.new()
	var data: Variant = yaml.parse(Content.text(path), path)
	if yaml.error != "" or not data is Dictionary or not data.get("looks") is Array:
		push_warning("tree looks: cannot read %s %s" % [path, yaml.error])
		return {}
	var out := {"since": int(data.get("since", 1)), "leaves": [], "bark": [], "looks": []}
	for c in data.get("leaves", []):
		out.leaves.append(Color(str(c)))
	for c in data.get("bark", []):
		out.bark.append(Color(str(c)))
	for k in ["dry", "blossom", "autumn", "fruit", "fruit_unripe"]:
		out[k] = []
		for c in data.get(k, []):
			out[k].append(Color(str(c)))
	out.evergreen = data.get("evergreen", false) == true
	out.fruit_size = clampi(int(data.get("fruit_size", 2)), 2, 4)
	out.fruit_share = clampf(float(data.get("fruit_share", 0.4)), 0.0, 1.0)
	out.fruit_pairs = data.get("fruit_pairs", false) == true
	# The species drawn in 3D where the client draws trees so (TreeVolumes): the file of its
	# 3D looks, "" none.
	var vf := str(data.get("volume", ""))
	out.volume = path.get_base_dir().path_join(vf) if vf != "" else ""
	out.wood = []
	for c in data.get("wood", []):
		out.wood.append(Color(str(c)))
	out.stumps = []
	for l in data.get("stumps", []):
		if l is Dictionary:
			# How high its cut stands over its foot (cells; one cell of log when not given).
			var top := float(l.get("top", TEXELS_CELL)) / TEXELS_CELL
			var st := {"size": float(l.get("size", 0.0)), "variant": int(l.get("variant", 0)), "top": top, "cut": true,
				"grows": true}
			st.rings = rings_of(l.get("ring"), top)
			st.hold = _hold(st.rings, OWN_MOST)
			hold_most = maxf(hold_most, st.hold)
			out.stumps.append(st)
	out.pieces = {}
	var pieces: Variant = data.get("pieces", {})
	for kind in PIECES:
		var d: Variant = pieces.get(kind) if pieces is Dictionary else null
		if not d is Dictionary:
			continue
		var piece := {"logs": int(d.get("logs", 1)), "twigs": int(d.get("twigs", 0)), "reach": float(d.get("reach", 1.0))}
		if kind == "broken":
			piece.top = float(d.get("top", TEXELS_CELL)) / TEXELS_CELL
			piece.rings = rings_of(d.get("ring"), piece.top)
			piece.hold = _hold(piece.rings, 1.0)
			hold_most = maxf(hold_most, piece.hold)
		else:
			piece.axis = axis_of(d.get("axis"))
			for i in range(0, piece.axis.size(), 4):
				var a: PackedFloat32Array = piece.axis
				lying_most = maxf(lying_most, Vector2(a[i], a[i + 2]).length() + a[i + 3] + FEET / TEXELS_CELL)
		out.pieces[kind] = piece
	var most := 0
	for l: Dictionary in data.looks:
		var look := {}
		for k in ["trunk", "variant"]:
			look[k] = int(l[k])
		look.size = float(l.size)
		look.room = int(l.get("room", ROOM))
		look.grows = true
		crown_of(look, l.get("crown"))
		look.top = float(look.trunk)
		look.rings = rings_of(l.get("ring"), look.top)
		look.hold = _hold(look.rings, OWN_MOST)
		hold_most = maxf(hold_most, look.hold)
		most = maxi(most, look.variant)
		out.looks.append(look)
	out.variants = most + 1
	twins(out.looks, out.variants)
	twins(out.stumps, out.variants)
	return out


## The great size (Growth.GREAT) is drawn once, for every variant: gives the looks (or stumps) `list`, size by size, its
## twins of the other variants (`twin` true), so a look is found by its size and variant as any other.
static func twins(list: Array, variants: int) -> void:
	while not list.is_empty() and list.size() % variants != 0:
		var twin: Dictionary = list[-1].duplicate()
		twin.variant = int(twin.variant) + 1
		twin.twin = true
		list.append(twin)


## Puts the crown of look.yaml's `crown` ([x0, z0, nx, nz, spans], spans base64 of nx * nz pairs of bytes, x fastest:
## the lowest cell of the crown in that column of the tree's own frame, its cells over its foot's, and how many cells
## up from it are crown, 0 none) into `look`: crown [x0, z0, nx, nz] (columns x0.. east, z0.. south of the trunk's,
## its own frame: to_world), spans (PackedByteArray as the file's), wide (how far from the axis its farthest column's
## middle is, cells), crown_top (its highest cell, -1 none).
static func crown_of(look: Dictionary, c: Variant) -> void:
	look.crown = [0, 0, 0, 0]
	look.spans = PackedByteArray()
	look.wide = 0.0
	look.crown_top = -1
	if not c is Array or c.size() != 5:
		return
	var spans := Marshalls.base64_to_raw(str(c[4]))
	var nx := int(c[2])
	var nz := int(c[3])
	if nx <= 0 or nz <= 0 or spans.size() != nx * nz * 2:
		return
	look.crown = [int(c[0]), int(c[1]), nx, nz]
	look.spans = spans
	for i in nx * nz:
		if spans[i * 2 + 1] > 0:
			look.wide = maxf(look.wide, Vector2(int(c[0]) + i % nx, int(c[1]) + i / nx).length())
			look.crown_top = maxi(look.crown_top, spans[i * 2] + spans[i * 2 + 1] - 1)


## The rings of look.yaml's `ring` ([[height over the foot, x, z, radius], ...], px: the axis of the trunk's bark at
## that height in the tree's own frame and its radius, up from its foot): PackedFloat32Array of the same four a ring
## in cells, by height; one ring of NO_RING px round the axis up to `top` when the file gives none.
static func rings_of(ring: Variant, top: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if ring is Array:
		for e: Variant in ring:
			if e is Array and e.size() == 4:
				for k in 4:
					out.append(float(e[k]) / TEXELS_CELL)
	if out.is_empty():
		out = PackedFloat32Array([0.0, 0.0, 0.0, NO_RING / TEXELS_CELL, top, 0.0, 0.0, NO_RING / TEXELS_CELL])
	return out


## The axis of look.yaml's `axis` ([[x, y, z, radius], ...], px: a lying piece's bark, its axis in its own frame, x
## along its way, and its radius there): PackedFloat32Array of the same four a point in cells.
static func axis_of(axis: Variant) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if axis is Array:
		for e: Variant in axis:
			if e is Array and e.size() == 4:
				for k in 4:
					out.append(float(e[k]) / TEXELS_CELL)
	return out


## How far from its column's middle the rings `rings` (rings_of) hold the feet at most (cells, FEET with it), grown
## `grown` times their size.
static func _hold(rings: PackedFloat32Array, grown: float) -> float:
	var most := 0.0
	for i in range(0, rings.size(), 4):
		most = maxf(most, Vector2(rings[i + 1], rings[i + 2]).length() + rings[i + 3])
	return most * grown + FEET / TEXELS_CELL


## The ring of `rings` (rings_of) at height `h` over the foot (cells, the tree's own frame): Vector3(x, z, radius),
## between the two rings it lies between, the lowest under them, the highest over them.
static func ring_at(rings: PackedFloat32Array, h: float) -> Vector3:
	var n := rings.size() / 4
	if n == 0:
		return Vector3.ZERO
	if h <= rings[0] or n == 1:
		return Vector3(rings[1], rings[2], rings[3])
	for i in range(1, n):
		var j := i * 4
		if h <= rings[j]:
			var t := (h - rings[j - 4]) / maxf(rings[j] - rings[j - 4], 0.000001)
			return Vector3(lerpf(rings[j - 3], rings[j + 1], t), lerpf(rings[j - 2], rings[j + 2], t),
				lerpf(rings[j - 1], rings[j + 3], t))
	var k := (n - 1) * 4
	return Vector3(rings[k + 1], rings[k + 2], rings[k + 3])


## The stump of species looks `p` (read) for a tree of look size `size` (0 thin .. 3 great) and variant `variant`: an
## index of `stumps` (one a look, in their order; the last when the file has fewer), -1 none.
static func stump_of(p: Dictionary, size: int, variant: int) -> int:
	var n: int = p.get("stumps", []).size()
	return mini(size * int(p.get("variants", VARIANTS)) + variant, n - 1) if n > 0 else -1


## The angle (radians) of turn `turn` (TURNS-ths of a full one, Growth.turn_of).
static func turn_angle(turn: int) -> float:
	return turn * TAU / TURNS


## Where the point `own` of the tree's own frame (x east, z south, the trunk at 0, 0) lies off its trunk in the world,
## the tree standing turned `turn` (TURNS-ths). The camera turned by an angle `c` shows the tree as its own frame seen turned
## by c + turn_angle(turn) (PixelView.view_of: a turn `a` looks with right = (cos a, -sin a)).
static func to_world(own: Vector2, turn: int) -> Vector2:
	var a := turn_angle(turn)
	return Vector2(own.x * cos(a) - own.y * sin(a), own.x * sin(a) + own.y * cos(a))
