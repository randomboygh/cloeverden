extends "res://src/shared/world/demo_land.gd"
## The demo world's buildings, part 2 (see demo_land.gd): the walls of the town and the
## castle with their towers and gates, and the buildings of the plan, laid in the cells of
## each column as its chunk is made (_fill_row): a column's rows [from, to, block, natural
## flags, the form of the top block] (`extras`) over the ground, the farm beds sown. Every
## building is the plan's `use` (its storeys, roof, door and windows, `uses`) in the plan's
## `style` (its blocks, `styles`): floors on a frame of beams, walls with a post every
## third cell, the door in the middle bay of the front, a window in each other bay, stairs
## (blocks of steps) up the left of the way in, a gable roof (a pyramid on a square tower, a
## flat walk under merlons on a keep), a chimney in a gable. Things set in them are demo_world.gd's.

## The kinds of the parts built (`parts`).
const PART_WALL := 0
const PART_TOWER := 1
const PART_HOUSE := 2
## The sides of a building: the front by its letter in the plan.
const SIDES := {"n": 0, "e": 1, "s": 2, "w": 3}
## A cell far off every plan: a building with no chimney has it there.
const NO_CELL := Vector2i(-1000000, -1000000)

## Every wall piece, tower and building: {kind, box (the cells it may build in), ...}.
var parts: Array = []
var _parts_by_chunk := {}


func _prepare() -> void:
	super()
	for wl: Dictionary in listed("walls"):
		_wall(wl)
	for b: Array in listed("buildings"):
		_house(b)


func _add_part(p: Dictionary) -> void:
	var i := parts.size()
	parts.append(p)
	_file_box(_parts_by_chunk, p.box, i)


# --- Walls, towers and gates -----------------------------------------------------------


## The pieces of wall `wl` (its `line` of [x, z, top], `thick` cells), its towers and gates.
## The outer side of a piece is the one away from the middle of its line's points.
func _wall(wl: Dictionary) -> void:
	var line: Array = wl.get("line", [])
	if line.size() < 2:
		return
	var mid := Vector2.ZERO
	for p: Array in line:
		mid += Vector2(p[0], p[1])
	mid /= line.size()
	var half := float(wl.get("thick", 3)) / 2.0
	var gates := []
	for g: Array in wl.get("gates", []):
		gates.append({"cell": Vector2i(int(g[0]), int(g[1])), "width": int(g[2]), "door": str(g[3]), "level": -1})
	for i in line.size() - 1:
		var a := Vector2(line[i][0], line[i][1]) + Vector2(0.5, 0.5)
		var b := Vector2(line[i + 1][0], line[i + 1][1]) + Vector2(0.5, 0.5)
		var d := (b - a).normalized()
		var normal := Vector2(-d.y, d.x)
		if normal.dot((a + b) / 2.0 - mid) < 0.0:
			normal = -normal
		var box := Rect2i(Vector2i(floori(minf(a.x, b.x) - half - 1.0), floori(minf(a.y, b.y) - half - 1.0)), Vector2i.ZERO)
		box = box.expand(Vector2i(ceili(maxf(a.x, b.x) + half + 1.0), ceili(maxf(a.y, b.y) + half + 1.0)))
		var mine := gates.filter(func(g: Dictionary) -> bool: return box.has_point(g.cell))
		_add_part({"kind": PART_WALL, "box": box, "a": a, "b": b, "ta": int(line[i][2]), "tb": int(line[i + 1][2]),
			"half": half, "out": normal, "along_x": absf(d.x) >= absf(d.y), "gates": mine})
	for t: Array in wl.get("towers", []):
		var r := float(t[2])
		var c := Vector2i(int(t[0]), int(t[1]))
		var reach := ceili(r) + 2
		_add_part({"kind": PART_TOWER, "box": Rect2i(c - Vector2i(reach, reach), Vector2i(2 * reach + 1, 2 * reach + 1)),
			"c": c, "r": r, "top": int(t[3]), "roof": str(t[4])})


## The rows of wall piece `p` on column x, z over ground `g`: stone from under the ground up
## to the walk, a merlon over every other cell of its outer side, a gate's way through.
func _wall_rows(p: Dictionary, x: int, z: int, g: int, out: Array) -> void:
	var c := Vector2(x + 0.5, z + 0.5)
	var a: Vector2 = p.a
	var d: Vector2 = p.b - a
	var length := d.length()
	var half: float = p.half
	var along := (c - a).dot(d / length)
	var across: float = (c - a).dot(p.out)
	if along < -half or along > length + half or absf(across) > half:
		return
	var top := int(round(lerpf(p.ta, p.tb, clampf(along / length, 0.0, 1.0))))
	var stone := block("stone")
	var from := g - 1
	for gate: Dictionary in p.gates:
		var cell: Vector2i = gate.cell
		var w: int = gate.width
		var through: bool = (x >= cell.x and x < cell.x + w) if p.along_x else (z >= cell.y and z < cell.y + w)
		if through:
			var level := _gate_level(gate)
			out.append([from, level, stone, 0])
			out.append([level + 4, top, stone, 0])
			_merlon(p, x, z, top, across, stone, out)
			return
	out.append([from, top, stone, 0])
	_merlon(p, x, z, top, across, stone, out)


func _merlon(p: Dictionary, x: int, z: int, top: int, out_dist: float, stone: int, out: Array) -> void:
	if out_dist > float(p.half) - 1.0 and posmod(x if p.along_x else z, 2) == 0:
		out.append([top + 1, top + 1, stone, 0])


## The level of a gate's floor: the ground at its cell (worked out once).
func _gate_level(gate: Dictionary) -> int:
	if gate.level < 0:
		gate.level = ground_at(gate.cell.x, gate.cell.y)
	return gate.level


## The rows of tower `p` on column x, z over ground `g`: a round body of stone up to its
## top, merlons round it, or a cone of slate over it.
func _tower_rows(p: Dictionary, x: int, z: int, g: int, out: Array) -> void:
	var c: Vector2i = p.c
	var dist := Vector2(x - c.x, z - c.y).length()
	var r: float = p.r
	var top: int = p.top
	var stone := block("stone")
	if dist <= r + 0.5:
		out.append([g - 1, top, stone, 0])
		if p.roof == "" and dist > r - 0.5 and posmod(x + z, 2) == 0:
			out.append([top + 1, top + 1, stone, 0])
	if p.roof != "cone":
		return
	# The cone: rings a cell narrower a level up from a cell out round the body, each
	# column's top a ramp rising toward the middle.
	var k := floori(r + 2.0 - dist)
	if k < 1:
		return
	var form := WorldData.FORM_CUBE
	if x != c.x or z != c.y:
		var to := Vector2(c.x - x, c.y - z)
		var dir := (1 if to.x > 0.0 else 3) if absf(to.x) > absf(to.y) else (2 if to.y > 0.0 else 0)
		form = WorldData.FORM_RAMP | dir << 2
	out.append([top + 1, top + k, block("slate"), 0, form])


# --- Buildings -----------------------------------------------------------------------


## Building `b` of the plan ([use, x, z, w, d, front, storeys, style, roof]) as a part: its blocks,
## its use, its openings, chimney and stairs worked out (_openings).
func _house(b: Array) -> void:
	var uses: Variant = plan().get("uses", {})
	var use: Dictionary = uses.get(str(b[0]), {}) if uses is Dictionary else {}
	var styles: Variant = plan().get("styles", {})
	var style: Array = styles.get(str(b[7]), []) if styles is Dictionary else []
	var mats := []
	for k in 5:
		mats.append(block(str(style[k]) if k < style.size() else "stone"))
	var r := Rect2i(int(b[1]), int(b[2]), int(b[3]), int(b[4]))
	var h := {"kind": PART_HOUSE, "use": str(b[0]), "rect": r, "box": r.grow(1), "front": SIDES.get(str(b[5]), 2),
		"storeys": maxi(1, int(b[6])), "storey": int(use.get("storey", 4)), "open": bool(use.get("open", false)),
		"roof": str(b[8]) if b.size() > 8 else str(use.get("roof", "gable")), "mats": mats, "plot": -1, "use_rec": use,
		"posts": str(use.get("walls", "")) == "posts", "steps": block(str(use.steps)) if use.has("steps") else mats[2]}
	h.ridge_x = r.size.x >= r.size.y
	_openings(h)
	_add_part(h)


## The level of building `h`'s floor: its plot's (the ground at its middle).
func _floor(h: Dictionary) -> int:
	if h.plot < 0:
		var m: Vector2i = (h.rect as Rect2i).get_center()
		h.plot = ground_at(m.x, m.y)
	return h.plot


## The length of side `side` (0 north, 1 east, 2 south, 3 west) of rect `r`.
static func _side_len(r: Rect2i, side: int) -> int:
	return r.size.x if side % 2 == 0 else r.size.y


## Building `h`'s openings: {side, from, to (cells along the side from its west or north
## end), storey, low, high (levels over the floor), item, turn}; its chimney cell; the steps of
## its stairs by column (Vector2i -> [[level over the floor, the side it rises to]...]), whether
## they go up on the right (`stairs_right`) and the holes over them.
func _openings(h: Dictionary) -> void:
	var r: Rect2i = h.rect
	var use: Dictionary = h.use_rec
	var front: int = h.front
	var ops := []
	var door: Array = use.get("door", ["", 2, 3])
	var window: Array = use.get("window", ["", 2, 2])
	var every := int(use.get("windows", 1))
	var hh: int = h.storey
	var belfry := bool(use.get("belfry", false))
	for side in 4:
		var n := _side_len(r, side)
		var bays := (n - 1) / 3
		var door_bay := (bays - 1) / 2 if side == front else -1
		for s in h.storeys:
			for k in bays:
				var from := 3 * k + 1
				if s == 0 and k == door_bay and str(door[0]) != "":
					var dw := int(door[1])
					ops.append({"side": side, "from": from, "to": from + dw - 1, "storey": 0, "low": 1,
						"high": int(door[2]), "item": str(door[0])})
					continue
				if str(window[0]) == "" or (belfry and s < h.storeys - 1) or posmod(k + s, every) != 0:
					continue
				var ww := int(window[1])
				var wh := int(window[2])
				var low := 2 if not belfry else 1
				ops.append({"side": side, "from": from, "to": from + ww - 1, "storey": s, "low": low,
					"high": mini(low + wh - 1, hh - 1), "item": str(window[0]) if not belfry else ""})
	h.ops = ops
	# The chimney: on the post nearest the middle of a gable wall, the back one when the
	# door is in a gable, else the one on the right of the way in.
	h.chimney = NO_CELL
	if bool(use.get("chimney", false)) and h.roof in ["gable", "hip"]:
		var gables := [1, 3] if h.ridge_x else [0, 2]
		var side := (front + 2) % 4 if front in gables else (front + 3) % 4
		var n := _side_len(r, side)
		h.chimney = side_cell(r, side, clampi(int(round((n - 1) / 6.0)) * 3, 3, n - 4))
		h.chimney_side = side
	# The stairs: a run up each storey along the inner wall on the left of the way in,
	# every other run back the other way a column further in.
	var stairs := {}
	var holes := {}
	var right := false
	var runs: int = h.storeys - (1 if h.roof != "flat" else 0)
	if not h.open and not h.posts:
		# On the left of the way in; on the right when the door is at the left wall.
		var across := r.size.x - 2 if front % 2 == 0 else r.size.y - 2
		for o: Dictionary in ops:
			if o.side == front and o.storey == 0 and o.low == 1:
				var a: int = o.from - 1 if front == 2 or front == 3 else _side_len(r, front) - 2 - o.to
				right = a <= 1
		for i in runs:
			var u := i % 2 if not right else across - 1 - i % 2
			for s in hh:
				var at := local_cell(h, u, s if i % 2 == 0 else hh - s, 1)
				stairs.get_or_add(at, []).append([i * hh + 1 + s, world_turn(h, 0 if i % 2 == 0 else 2)])
				holes[Vector3i(at.x, i + 1, at.y)] = true
	h.stairs = stairs
	h.stairs_right = right and not stairs.is_empty()
	h.holes = holes


## The cell `along` cells from the west or north end of side `side` of rect `r`.
static func side_cell(r: Rect2i, side: int, along: int) -> Vector2i:
	match side:
		0:
			return Vector2i(r.position.x + along, r.position.y)
		1:
			return Vector2i(r.end.x - 1, r.position.y + along)
		2:
			return Vector2i(r.position.x + along, r.end.y - 1)
	return Vector2i(r.position.x, r.position.y + along)


## The world cell of building `h`'s inner cell u, v (u from the left of the inner walls seen
## from the front outside, v in from the front wall; negative ones count from the right
## and the back), as the north-west cell of a square of `size` cells there.
func local_cell(h: Dictionary, u: int, v: int, size := 1) -> Vector2i:
	var r: Rect2i = h.rect
	var ix0 := r.position.x + 1
	var iz0 := r.position.y + 1
	var ix1 := r.end.x - 2
	var iz1 := r.end.y - 2
	var front: int = h.front
	var across := (ix1 - ix0 + 1) if front % 2 == 0 else (iz1 - iz0 + 1)
	var deep := (iz1 - iz0 + 1) if front % 2 == 0 else (ix1 - ix0 + 1)
	if u < 0:
		u += across - size + 1
	if v < 0:
		v += deep - size + 1
	match front:
		2:
			return Vector2i(ix0 + u, iz1 - v - size + 1)
		0:
			return Vector2i(ix1 - u - size + 1, iz0 + v)
		1:
			return Vector2i(ix1 - v - size + 1, iz1 - u - size + 1)
	return Vector2i(ix0 + v, iz0 + u)


## A turn of a thing in building `h` seen from its front (0 facing out of the front) as the
## world's (Placed.put).
static func world_turn(h: Dictionary, turn: int) -> int:
	return posmod(turn + [2, 3, 0, 1][h.front], 4)


## Whether the cell along side `side` at `along` is in an opening of storey `s` at `level`
## over its floor.
static func _opened(h: Dictionary, side: int, along: int, s: int, level: int) -> bool:
	for o: Dictionary in h.ops:
		if o.side == side and o.storey == s and along >= o.from and along <= o.to and level >= o.low and level <= o.high:
			return true
	return false


## The rows of building `h` on column x, z: its floors, walls, stairs, roof and chimney.
func _house_rows(h: Dictionary, x: int, z: int, out: Array) -> void:
	var r: Rect2i = h.rect
	var rel := Vector2i(x - r.position.x, z - r.position.y)
	var w := r.size.x
	var d := r.size.y
	var base_m: int = h.mats[0]
	var upper_m: int = h.mats[1]
	var frame_m: int = h.mats[2]
	var floor_m: int = h.mats[4]
	var level := _floor(h)
	var hh: int = h.storey
	var storeys: int = h.storeys
	var inside := r.has_point(Vector2i(x, z))
	if inside and h.posts:
		# A stall: a post at each corner, nothing else under its roof.
		if (rel.x == 0 or rel.x == w - 1) and (rel.y == 0 or rel.y == d - 1):
			out.append([level + 1, level + hh - 1, frame_m, 0])
	elif inside:
		var sides := []
		if rel.y == 0:
			sides.append([0, rel.x])
		if rel.x == w - 1:
			sides.append([1, rel.y])
		if rel.y == d - 1:
			sides.append([2, rel.x])
		if rel.x == 0:
			sides.append([3, rel.y])
		var edge := not sides.is_empty()
		var corner := sides.size() > 1
		var holes: Dictionary = h.holes
		for s in storeys:
			var f := level + s * hh
			if edge:
				out.append([f, f, frame_m, 0])
			elif (s == 0 or not h.open) and not holes.has(Vector3i(x, s, z)):
				out.append([f, f, floor_m, 0])
			if not edge:
				continue
			for y in range(f + 1, f + hh):
				var open := false
				for sd: Array in sides:
					if _opened(h, sd[0], sd[1], s, y - f):
						open = true
				if open:
					continue
				var along: int = sides[0][1]
				var post := corner or along % 3 == 0
				out.append([y, y, frame_m if post else (base_m if s == 0 else upper_m), 0])
		for st: Array in h.stairs.get(Vector2i(x, z), []):
			out.append([level + st[0], level + st[0], h.steps, 0, WorldData.FORM_STAIRS | int(st[1]) << 2])
		var top := level + storeys * hh
		if h.roof == "flat":
			if not holes.has(Vector3i(x, storeys, z)):
				out.append([top, top, frame_m, 0])
			if edge and posmod(x + z, 2) == 0:
				out.append([top + 1, top + 1, frame_m, 0])
	if h.roof != "flat":
		_roof_rows(h, x, z, level + storeys * hh, out)
	if Vector2i(x, z) == h.chimney:
		out.append([level + 1, level + storeys * hh + _roof_rise(h) + 1, block("brick"), 0])


## The highest level a building's roof rises over its base (the ridge).
static func _roof_rise(h: Dictionary) -> int:
	var r: Rect2i = h.rect
	var span: int = (mini(r.size.x, r.size.y) if h.roof in ["pyramid", "hip"] else (r.size.y if h.ridge_x else r.size.x)) + 2
	return (span - 1) / 2


## The roof of building `h` on column x, z from level `base` (over its walls): a cell out
## round them, rising a cell a cell in to a ridge along its longer side (from all four
## sides on a hipped roof, `hip`, and a pyramid's, its corners hip corners as Plans.roof
## makes them), a shell two cells thick (hollow, so the view under it opens as under a
## ceiling), its tops ramps rising toward the ridge, a flat ridge flush with their tops; the
## gable walls under it.
func _roof_rows(h: Dictionary, x: int, z: int, base: int, out: Array) -> void:
	var r: Rect2i = h.rect
	var north := z - (r.position.y - 1)
	var south := r.end.y - z
	var west := x - (r.position.x - 1)
	var east := r.end.x - x
	if north < 0 or south < 0 or west < 0 or east < 0:
		return
	var roof_m: int = h.mats[3]
	var wall_m: int = h.mats[1]
	var k := 0
	var form := WorldData.FORM_CUBE
	var gable := false
	var eaves := false
	if h.roof == "pyramid" or h.roof == "hip":
		var dx := mini(west, east)
		var dz := mini(north, south)
		k = mini(dx, dz)
		var sx := 1 if west < east else 3
		var sz := 2 if north < south else 0
		var rx := dx == k and west != east
		var rz := dz == k and north != south
		# Over an odd short side flat on top, the ends of the ridge too (as Plans.roof).
		var short := mini(r.size.x, r.size.y) + 2
		if short % 2 == 1 and k == short / 2:
			pass
		elif rx and rz:
			# North-east 0, south-east 1, south-west 2, north-west 3: the corner it rises to.
			var corner := (0 if sz == 0 else 1) if sx == 1 else (2 if sz == 2 else 3)
			form = WorldData.FORM_HIP | corner << 2
		elif rx:
			form = WorldData.FORM_RAMP | sx << 2
		elif rz:
			form = WorldData.FORM_RAMP | sz << 2
	elif h.ridge_x:
		k = mini(north, south)
		if north != south:
			form = WorldData.FORM_RAMP | (2 if north < south else 0) << 2
		gable = x == r.position.x or x == r.end.x - 1
		eaves = x == r.position.x - 1 or x == r.end.x
	else:
		k = mini(west, east)
		if west != east:
			form = WorldData.FORM_RAMP | (1 if west < east else 3) << 2
		gable = z == r.position.y or z == r.end.y - 1
		eaves = z == r.position.y - 1 or z == r.end.y
	if gable and r.has_point(Vector2i(x, z)) and k > 1 and not h.posts:
		out.append([base, base + k - 2, wall_m, 0])
	# A flat cell (the ridge of an odd width, a peak) lies flush with the ramps' tops beside it.
	var drop := 1 if form == WorldData.FORM_CUBE and k > 0 else 0
	out.append([maxi(base + (k if eaves else maxi(k - 1, 0)) - drop, base), base + k - drop, roof_m, 0, form])


# --- The cells of a chunk --------------------------------------------------------------


## The rows the plan builds on column x, z over ground level `g` (see the top).
func extras(x: int, z: int, g: int) -> Array:
	var out := []
	for i: int in _parts_by_chunk.get(Vector2i(x >> WorldData.SHIFT, z >> WorldData.SHIFT), []):
		var p: Dictionary = parts[i]
		var box: Rect2i = p.box
		if not box.has_point(Vector2i(x, z)):
			continue
		match p.kind:
			PART_WALL:
				_wall_rows(p, x, z, g, out)
			PART_TOWER:
				_tower_rows(p, x, z, g, out)
			PART_HOUSE:
				_house_rows(p, x, z, out)
	return out


## The bed of a field on column x, z: [its block, its record of WorldData.fields], [] for
## none. A field is strips of beds along its rows ("x": along x, "z": along z), each three
## cells wide and a crop of the field's in turn, a row of grass between, the crops grown.
func field_bed(x: int, z: int) -> Array:
	if Mat.BED_WET < 0:
		return []
	for i: int in _by_chunk.get(Vector2i(x >> WorldData.SHIFT, z >> WorldData.SHIFT), []):
		var s: Dictionary = shapes[i]
		var box: Rect2i = s.box
		if s.kind != FIELD or not box.has_point(Vector2i(x, z)):
			continue
		var across := (z - box.position.y) if s.rows == "x" else (x - box.position.x)
		if across % 4 == 3:
			return []
		var crops: Array = s.crops
		var id: String = str(crops[posmod(across / 4, crops.size())]) if not crops.is_empty() else ""
		for c in Plants.CUSTOM:
			if c.id == id and c.kind == Plants.KINDS.CROP:
				return [Mat.BED_WET, [c.id, c.grow_days * 0.999, 1.0e9]]
		return [Mat.BED_WET, ["", 0.0, 1.0e9]]
	return []


## One row of cells of the chunk as WorldGen fills it, then the plan's buildings and beds
## over it.
func _fill_row(key: Vector2i, lay: Dictionary, row: int) -> void:
	super(key, lay, row)
	if not _parts_by_chunk.has(key) and not _by_chunk.has(key):
		return
	var c: WorldData.Chunk = world.chunks[key]
	var layer := WorldData.LAYER
	var z := key.y * CHUNK + row
	for lx in CHUNK:
		var x := key.x * CHUNK + lx
		var j := (row + MARGIN) * WINDOW + lx + MARGIN
		var col := (row << WorldData.SHIFT) | lx
		var g: int = lay.heights[j]
		var rows := extras(x, z, g)
		var bed := field_bed(x, z) if lay.has("demo") and lay.demo.has(j) else []
		for e: Array in rows:
			# No bed under a wall or a tower.
			if e[0] <= g and g <= e[1]:
				bed = []
		if rows.is_empty() and bed.is_empty():
			continue
		for e: Array in rows:
			for y in range(maxi(0, e[0]), mini(size_y - 1, e[1]) + 1):
				c.cells[y * layer + col] = e[2]
				c.natural[y * layer + col] = e[3]
			# A row's optional fifth field: the form (WorldData.forms) of its top block.
			if e.size() > 4 and WorldData.form_kind(e[4]) != WorldData.FORM_CUBE and e[1] < size_y:
				var cell := Vector3i(x, e[1], z)
				world.forms[cell] = e[4]
				if not world.form_chunks.has(key):
					world.form_chunks[key] = {}
				world.form_chunks[key][cell] = true
		if not bed.is_empty():
			c.cells[g * layer + col] = bed[0]
			c.natural[g * layer + col] = 0
			if not world.fields.has(key):
				world.fields[key] = {}
			world.fields[key][Vector3i(x, g, z)] = bed[1]
		var air_bits := 0
		var water_bits := 0
		var wild_bits := 0
		for y in size_y:
			var m: int = c.cells[y * layer + col]
			if m == Mat.AIR:
				air_bits |= 1 << y
			elif m == Mat.WATER:
				water_bits |= 1 << y
			if c.natural[y * layer + col] & WorldData.WILD:
				wild_bits |= 1 << y
		c.air[col] = air_bits
		c.water[col] = water_bits
		c.wild[col] = wild_bits
