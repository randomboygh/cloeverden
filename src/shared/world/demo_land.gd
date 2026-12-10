extends "res://src/shared/world/world_gen.gd"
## The demo world (the «Демо-мир» row of the worlds' list, seed SEED): an island the
## generator makes from a seed of its own (the plan's `seed` and `settings`), with a walled
## town on its plain and a castle on its hill built over it from the plan
## (content/core/demo_world.yaml, DemoLand.plan). The land outside the plan's `bounds` is
## the seed's as it is; inside them the plan levels the ground (`ground`), lays the roads
## (`roads`) and the buildings' plots, keeps the wild trees, bushes and the caves' mouths off
## the town, and plants and sows what it names. This part is the land; demo_build.gd builds
## the walls, the towers and the houses on it, demo_world.gd sets the things in them (the
## last part: callers preload that one). Made the way WorldGen makes a world, a chunk in
## three stages in any order: the plan is read per column, never a whole area at once.

const Content := preload("res://src/shared/content/content.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const SEED := preload("res://src/shared/world/world_store.gd").DEMO_SEED
const PLAN := "core/demo_world.yaml"

## The kinds of the ground's shapes (see `shapes`).
const KEEP := 0
const FLAT := 1
const ROAD := 2
const PLOT := 3
const FIELD := 4

static var _plan := {}
## What the static `growth` reads (the plan's flower beds and bare ground), made with the plan.
static var _beds: Array = []

## The plan's `bounds`.
var area := Rect2i()
## The shapes of the ground in the plan's order, then the plots of the buildings and the
## fields: {kind, box (Rect2i, the cells it may touch), ...} (see _prepare).
var shapes: Array = []
## The shapes reaching into each chunk, by its key: indices of `shapes`, in order.
var _by_chunk := {}
## The boxes no wild tree, bush or wood lying takes (the town, the roads, the plots, the
## fields, `margin` round each), by chunk like `_by_chunk`.
var _clear_by_chunk := {}
## The trees and bushes of the plan by chunk: [x, z, species] and [x, z, type].
var _trees_by_chunk := {}
var _bushes_by_chunk := {}
## While a plot's level is worked out (_plot_level), the plots do not count.
var _plots_off := false


func _init(_seed_value := SEED, sy := 48, _options := {}) -> void:
	# The seed and settings are the plan's: no world setting counts.
	super(int(plan().get("seed", 1)), sy, plan().get("settings", {}), false)
	seeking = false
	_beds = _read_beds(plan())
	_prepare()
	# A static func, so the world holds no reference back to its maker.
	world.grows = Callable(get_script(), "growth")
	var at: Array = plan().get("spawn", [0, 0])
	spawn_guess = Vector3i(int(at[0]), ground_at(int(at[0]), int(at[1])) + 1, int(at[1]))


## The demo world's town stays as the plan built it: no decay (Session.from_saved).
func decays() -> bool:
	return false


## The plan (PLAN), read once; a key it lacks is an empty list.
static func plan() -> Dictionary:
	if _plan.is_empty():
		var got: Variant = Content.parsed(Content.ROOT.path_join(PLAN))
		_plan = got if got is Dictionary else {"": []}
		if not got is Dictionary:
			push_error("demo world: cannot read %s" % PLAN)
		_beds = _read_beds(_plan)
	return _plan


static func listed(key: String) -> Array:
	var v: Variant = plan().get(key)
	return v if v is Array else []


## The block of the plan's role `role` (its `blocks`), `fallback` when the mod is not loaded.
static func block(role: String, fallback := Mat.STONE) -> int:
	var v: Variant = plan().get("blocks", {})
	var id := str(v.get(role, "")) if v is Dictionary else ""
	var m := Mat.index(id) if id != "" else -1
	return m if m >= 0 else fallback


## The ground's level at column x, z as the plan leaves it (the top cell's level), -1 in water.
func ground_at(x: int, z: int) -> int:
	var lay := lay_out(x, z, 1, 1)
	return lay.heights[0] if lay.water[0] < 0 else -1


# --- The plan made into shapes --------------------------------------------------------


## The ground's shapes, the plots and the fields, indexed by chunk; the trees and bushes.
func _prepare() -> void:
	var b: Array = plan().get("bounds", [0, 0, 0, 0])
	area = Rect2i(int(b[0]), int(b[1]), int(b[2]) - int(b[0]), int(b[3]) - int(b[1]))
	var margin := int(plan().get("margin", 4))
	for g: Array in listed("ground"):
		if g[0] == "keep":
			var poly := PackedVector2Array()
			for p: Array in g[1]:
				poly.append(Vector2(p[0], p[1]))
			_add({"kind": KEEP, "poly": poly, "low": int(g[2]), "high": int(g[3]), "box": _poly_box(poly)}, margin)
		elif g[0] == "flat":
			var r := Rect2i(int(g[1]), int(g[2]), int(g[3]), int(g[4]))
			_add({"kind": FLAT, "box": r, "level": int(g[5]), "top": _top(str(g[6]))}, margin)
	for r: Array in listed("roads"):
		var pts: Array = r.slice(2)
		for i in pts.size() - 1:
			var a: Array = pts[i]
			var e: Array = pts[i + 1]
			var half := float(r[0]) / 2.0
			var from := Vector2(a[0], a[1])
			var to := Vector2(e[0], e[1])
			var box := Rect2i(Vector2i(floori(minf(from.x, to.x) - half), floori(minf(from.y, to.y) - half)), Vector2i.ZERO)
			box = box.expand(Vector2i(ceili(maxf(from.x, to.x) + half) + 1, ceili(maxf(from.y, to.y) + half) + 1))
			_add({"kind": ROAD, "a": from, "b": to, "half": half, "top": _top(str(r[1])), "box": box,
				"la": int(a[2]) if a.size() > 2 else -1, "lb": int(e[2]) if e.size() > 2 else -1}, margin)
	for f: Array in listed("fields"):
		_add({"kind": FIELD, "box": Rect2i(int(f[0]), int(f[1]), int(f[2]), int(f[3])), "rows": str(f[4]),
			"crops": f[5]}, margin)
	_plots(margin)
	for t: Array in _planned_trees():
		_file(_trees_by_chunk, t)
	for t: Array in _planned_bushes():
		_file(_bushes_by_chunk, t)


## The plots of the buildings (PLOT): each levelled to the ground at its middle, a cell
## round it.
func _plots(margin: int) -> void:
	for b: Array in listed("buildings"):
		var r := Rect2i(int(b[1]), int(b[2]), int(b[3]), int(b[4]))
		_add({"kind": PLOT, "box": r.grow(1), "level": -1, "middle": r.get_center()}, margin)


## Files shape `s` under every chunk its box reaches, and its box grown by `margin` under
## the chunks kept clear.
func _add(s: Dictionary, margin: int) -> void:
	var i := shapes.size()
	shapes.append(s)
	_file_box(_by_chunk, s.box, i)
	_file_box(_clear_by_chunk, (s.box as Rect2i).grow(margin), i)


static func _file_box(by: Dictionary, box: Rect2i, i: int) -> void:
	for kz in range(box.position.y >> WorldData.SHIFT, ((box.end.y - 1) >> WorldData.SHIFT) + 1):
		for kx in range(box.position.x >> WorldData.SHIFT, ((box.end.x - 1) >> WorldData.SHIFT) + 1):
			var key := Vector2i(kx, kz)
			if not by.has(key):
				by[key] = []
			by[key].append(i)


static func _file(by: Dictionary, t: Array) -> void:
	var key := Vector2i(int(t[0]) >> WorldData.SHIFT, int(t[1]) >> WorldData.SHIFT)
	if not by.has(key):
		by[key] = []
	by[key].append(t)


static func _poly_box(poly: PackedVector2Array) -> Rect2i:
	var box := Rect2i(Vector2i(poly[0]), Vector2i.ZERO)
	for p in poly:
		box = box.expand(Vector2i(p))
	return box.grow_individual(0, 0, 1, 1)


## The block of a top's role, -1 for grass ("").
static func _top(role: String) -> int:
	return block(role, Mat.STONE) if role != "" else -1


# --- The ground -----------------------------------------------------------------------


## The plan's ground lies over some columns (and notes them in the window's `demo`): its
## columns are not kept from window to window (WorldGen._lay_row).
func _keeps_columns() -> bool:
	return false


## Lays out one row of the window as WorldGen does, then the plan's ground over it.
func _layout_row(lay: Dictionary, lz: int) -> void:
	super(lay, lz)
	var step: int = lay.step
	var z: int = lay.z0 + lz * step
	if z < area.position.y or z >= area.end.y:
		return
	var kept: Dictionary = lay.get("demo", {})
	for lx in lay.w:
		var x: int = lay.x0 + lx * step
		if x >= area.position.x and x < area.end.x:
			var j: int = lz * lay.w + lx
			if _settle(lay, j, x, z) and step == 1:
				kept[j] = Vector2i(lay.heights[j], lay.tops[j])
	if step == 1 and not kept.is_empty():
		lay.demo = kept


## The plan's ground on window column j (x, z): the zones, the roads and the plots over the
## seed's; true when the plan touches it. A touched column is dry level land with no snow.
func _settle(lay: Dictionary, j: int, x: int, z: int) -> bool:
	var list: Array = _by_chunk.get(Vector2i(x >> WorldData.SHIFT, z >> WorldData.SHIFT), [])
	if list.is_empty():
		return false
	var h: int = lay.heights[j]
	var wet: bool = lay.water[j] >= 0
	var level := -1
	var top := -2
	var p := Vector2(x + 0.5, z + 0.5)
	for i: int in list:
		var s: Dictionary = shapes[i]
		var box: Rect2i = s.box
		if not box.has_point(Vector2i(x, z)):
			continue
		match s.kind:
			KEEP:
				if Geometry2D.is_point_in_polygon(p, s.poly):
					level = clampi(s.low if wet else h, s.low, s.high)
					top = -1
			FLAT:
				level = s.level
				top = s.top
			PLOT:
				if not _plots_off:
					level = _plot_level(s)
			FIELD:
				if top == -2:
					top = -1
			ROAD:
				var t := _road_at(s, p)
				if t >= 0.0:
					top = s.top
					if s.la >= 0 and s.lb >= 0:
						level = int(round(lerpf(s.la, s.lb, t)))
	if top == -2 and level < 0:
		return false
	lay.heights[j] = level if level >= 0 else (maxi(h, sea + 1) if wet else h)
	if top != -2:
		lay.tops[j] = Mat.GRASS if top < 0 else top
	elif wet or lay.tops[j] != Mat.GRASS:
		lay.tops[j] = Mat.GRASS
	lay.water[j] = -1
	lay.flags[j] = 0
	lay.feature[j] = DRY
	lay.kind[j] = PLAIN
	lay.frost[j] = 0
	return true


## Where along road piece `s` point `p` lies (0 at its start, 1 at its end), -1 when it is
## off the band (a square end, `half` cells each side of the line).
static func _road_at(s: Dictionary, p: Vector2) -> float:
	var a: Vector2 = s.a + Vector2(0.5, 0.5)
	var d: Vector2 = s.b - s.a
	var t := 0.0 if d.length_squared() == 0.0 else clampf((p - a).dot(d) / d.length_squared(), 0.0, 1.0)
	var off := p - (a + d * t)
	var half: float = s.half
	return t if absf(off.x) <= half and absf(off.y) <= half else -1.0


## The level of plot `s`: the ground the zones and roads leave at its middle (worked out once).
func _plot_level(s: Dictionary) -> int:
	if s.level < 0:
		var m: Vector2i = s.middle
		_plots_off = true
		s.level = ground_at(m.x, m.y)
		_plots_off = false
	return s.level if s.level >= 0 else sea + 3


## The passes over the whole window (cave mouths, pits filled, banks) and the caves cut
## after them leave the plan's columns as _settle made them.
func _banks(lay: Dictionary) -> void:
	super(lay)
	_restore(lay)


func _cut_descents(lay: Dictionary) -> void:
	super(lay)
	_restore(lay)


func _restore(lay: Dictionary) -> void:
	var kept: Dictionary = lay.get("demo", {})
	for j: int in kept:
		var v: Vector2i = kept[j]
		lay.heights[j] = v.x
		lay.tops[j] = v.y
		lay.water[j] = -1
		lay.flags[j] = 0
		for k: String in ["adit", "pit", "cut", "descent", "pile", "grotto", "vault"]:
			lay[k][j] = 0


## No cave opens within the plan's `cave_margin` of its bounds.
func _away(x: float, z: float) -> bool:
	return not area.grow(int(plan().get("cave_margin", 40))).has_point(Vector2i(floori(x), floori(z)))


func _find_tunnel(gx: int, gz: int) -> Array:
	var r := super(gx, gz)
	return r if r.is_empty() or _away(r[0], r[1]) else []


func _find_grotto(gx: int, gz: int) -> Array:
	var r := super(gx, gz)
	return r if r.is_empty() or _away(r[0], r[1]) else []


func _find_sinkhole(gx: int, gz: int) -> Array:
	var r := super(gx, gz)
	return r if r.is_empty() or _away(r[0], r[1]) else []


func _find_descent(gx: int, gz: int) -> Array:
	var r := super(gx, gz)
	return r if r.is_empty() or _away(r[0], r[1]) else []


# --- What grows -----------------------------------------------------------------------


## Whether column x, z is kept clear of the wild trees, bushes and wood lying.
func cleared(x: int, z: int) -> bool:
	for i: int in _clear_by_chunk.get(Vector2i(x >> WorldData.SHIFT, z >> WorldData.SHIFT), []):
		var s: Dictionary = shapes[i]
		var box: Rect2i = s.box
		if box.grow(int(plan().get("margin", 4))).has_point(Vector2i(x, z)):
			return true
	return false


## The wild trees of the chunk off the cleared ground, and the plan's.
func _tree_candidates(key: Vector2i, lay: Dictionary) -> Array:
	var out := []
	for t: Array in super(key, lay):
		if not cleared(t[0], t[1]):
			out.append(t)
	for t: Array in _trees_by_chunk.get(key, []):
		var j: int = (int(t[1]) - lay.z0) * WINDOW + int(t[0]) - lay.x0
		out.append([t[0], t[1], t[2], lay.heights[j]])
	return out


## The wild bushes of the chunk off the cleared ground (WorldGen's rule), and the plan's.
func _bushes(key: Vector2i, lay: Dictionary) -> void:
	if not _clear_by_chunk.has(key):
		super(key, lay)
	else:
		var biome: PackedByteArray = lay.biome
		for lz in range(MARGIN, MARGIN + CHUNK):
			for lx in range(MARGIN, MARGIN + CHUNK):
				var j := lz * WINDOW + lx
				var sparsity := Biomes.sparsity(biome[j])
				var x: int = lay.x0 + lx
				var z: int = lay.z0 + lz
				if sparsity == 0 or _hash(x, z, 4) % sparsity != 0 or cleared(x, z):
					continue
				var y: int = world.surface_y(x, z)
				if not Growth.bush_fits(world, x, y, z) or not Growth.bush_level(world, x, y, z):
					continue
				var type := Biomes.bush(biome[j], _chance(x, z, 5))
				if type >= 0:
					Growth.place_bush(world, x, y, z, type)
	for b: Array in _bushes_by_chunk.get(key, []):
		var y: int = world.surface_y(b[0], b[1])
		if Growth.bush_fits(world, b[0], y, b[1]):
			Growth.place_bush(world, b[0], y, b[1], b[2])


## The trees of the plan: its single `trees` [species, x, z] and its `orchards` [[species...],
## x, z, w, d, spacing] (a tree every `spacing` cells, the rows shifted by half, the species
## in turn): [x, z, species] for the loaded species.
func _planned_trees() -> Array:
	var out := []
	for t: Array in listed("trees"):
		var s := Trees.index(str(t[0]))
		if s >= 0:
			out.append([int(t[1]), int(t[2]), s])
	for o: Array in listed("orchards"):
		var kinds := []
		for id: String in o[0]:
			if Trees.index(id) >= 0:
				kinds.append(Trees.index(id))
		if kinds.is_empty():
			continue
		var step: int = maxi(3, int(o[5]))
		var row := 0
		for z in range(int(o[2]) + step / 2, int(o[2]) + int(o[4]), step):
			var shift := (step / 2) * (row % 2)
			for x in range(int(o[1]) + step / 2 + shift, int(o[1]) + int(o[3]), step):
				out.append([x, z, kinds[posmod(x / step + row, kinds.size())]])
			row += 1
	return out


## The bushes of the plan: its `hedges` [[type...], x, z, w, d, spacing] (a row along the
## longer side, a bush every `spacing` cells): [x, z, type] for the loaded types.
func _planned_bushes() -> Array:
	var out := []
	for o: Array in listed("hedges"):
		var kinds := []
		for id: String in o[0]:
			if Bushes.index(id) >= 0:
				kinds.append(Bushes.index(id))
		if kinds.is_empty():
			continue
		var step: int = maxi(2, int(o[5]))
		var i := 0
		for z in range(int(o[2]), int(o[2]) + int(o[4]), step):
			for x in range(int(o[1]), int(o[1]) + int(o[3]), step):
				out.append([x, z, kinds[i % kinds.size()]])
				i += 1
	return out


## The plan's flower beds and bare ground for `growth`: [Rect2i, the GROW_* or plant of
## each cell by turn (Array)].
static func _read_beds(p: Dictionary) -> Array:
	var out := []
	var beds: Variant = p.get("flowers", [])
	for f: Array in beds if beds is Array else []:
		var grows := []
		for id: String in f[4]:
			var k := Plants.BY_ID.keys().find(id)
			if k >= 0:
				grows.append(Grass.GROW_PLANT + k)
		out.append([Rect2i(int(f[0]), int(f[1]), int(f[2]), int(f[3])), grows if not grows.is_empty() else [Grass.GROW_NONE]])
	var bare: Variant = p.get("bare", [])
	for f: Array in bare if bare is Array else []:
		out.append([Rect2i(int(f[0]), int(f[1]), int(f[2]), int(f[3])), [Grass.GROW_NONE]])
	return out


## What grows on the grass of column x, z (WorldData.grows): the plan's flowers in its
## beds, nothing on its bare ground, else what the noises say (0).
static func growth(x: int, z: int) -> int:
	plan()
	for b: Array in _beds:
		var r: Rect2i = b[0]
		if r.has_point(Vector2i(x, z)):
			var g: Array = b[1]
			return g[posmod(x + z, g.size())]
	return 0
