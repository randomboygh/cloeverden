extends RefCounted
## The blueprint, part 1 of a chain (plans_shapes ← plans_cells ← plans_things ← plans_blueprint ←
## plans_farm ← plans; callers preload plans.gd, see it for the whole): the limits, the state kept
## (the ghost cells, their forms, the ghost things) and the shapes drawn (shape, flight, erase_box),
## static. A part calls only itself and the parts before it.

const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Stock := preload("res://src/shared/game/placed/stock.gd")


const CELL := WorldData.CELL
## Cells one shape may have at most, and the ghost cells in the world at most.
const MAX_SHAPE := 1000
const MAX_CELLS := 4000
## How far (cells, across the ground and up or down) from the one drawing a shape's
## corners may lie: about the screen the shape is drawn on, so nobody draws ghosts far
## off where they cannot see.
const PLAN_REACH := 64
## How high a wall, a floor or a room (with its floor and ceiling) is drawn, in levels;
## a room is at least a floor, one level of walls and a ceiling.
const MIN_HEIGHT := 1
const MAX_HEIGHT := 6
const MIN_ROOM := 3
## How thick a wall (and how deep a floor) is drawn, in cells.
const MIN_THICK := 1
const MAX_THICK := 4
## The time a ghost cell takes to build, in seconds.
const BUILD_SWING := 0.3
## Ghost things in the world at most, and how far from its north-west cell one's cells
## lie at most (one of a save or of the server's copy is read no further).
const MAX_THINGS := 200
const THING_REACH := 4


## Ghost cells were added (`item` the block of each) or taken off (`item` ""); none and ""
## when the whole blueprint was read anew (from_list).
signal changed(cells: Array, item: String)
## Ghost thing `t` (things) was set down (`came`) or taken off.
signal thing_changed(t: Dictionary, came: bool)


## The ghost cells: Vector3i → the item id of the block that goes there.
var cells := {}
## The same cells by the chunk of the world they lie in (WorldData.chunk_key → {cell: true}), kept as `changed` tells
## of them (_note_cells): a client is told of a chunk's with the chunk (Plans.in_chunk).
var _chunk_cells := {}
## The form of the block that goes in a ghost cell when it is not a cube (a slope,
## stairs: WorldData.forms), with LEG for a leg's, by cell; read by form_at.
var forms := {}
## The ghost things (the user's picks, 2026-11-26, 1А, 2А): doors, windows, furniture set
## down in the blueprint to be built after its blocks (build), seen as their models,
## see-through and blue (PlanThings). Each {"item", "cell" (its north-west cell), "turn",
## "cells" (every cell it fills, as high as it stands: Placed.volume_of), "wall" (an
## opening's: the ghost blocks it took the place of, offset from "cell" -> the block's
## item; they come back when it goes, as a door's place is walled up again)}.
var things: Array = []
## The ghost things by each cell they fill.
var _thing_cells := {}
## The ghost cell each builder built last (by the instance id of `who`): the next one built is
## the nearest to it, so a blueprint fills one cell after another along its rows (the user's
## ask, 2026-11-26), not jumping about as the builder moves.
var _last_built := {}
## The four cells beside one on its level.
const ROW_SIDES: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]


func _init() -> void:
	changed.connect(_note_cells)


## Cells `list` came or went (`changed`; none: the whole blueprint was read anew).
func _note_cells(list: Array, _item: String) -> void:
	if list.is_empty():
		_chunk_cells.clear()
		list = cells.keys()
	for c: Vector3i in list:
		var key := WorldData.chunk_key(c.x, c.z)
		if cells.has(c):
			_chunk_cells.get_or_add(key, {})[c] = true
		elif _chunk_cells.has(key):
			_chunk_cells[key].erase(c)
			if _chunk_cells[key].is_empty():
				_chunk_cells.erase(key)


## The kinds of shape (the build mode's panel): a wall along a line, a floor in a
## plane, walls round a square, a box with walls, a floor and a ceiling, levelling, a roof
## over a rectangle (roof).
const KINDS := ["line", "plane", "square", "cube", "flatten", "roof"]
## The roofs (roof, backlog 2з item 6, decision 219), in bits 0..1 of a roof stroke's form:
## one slope (shed), two meeting at a ridge (gable), four (hip).
const ROOF_SHED := 1
const ROOF_GABLE := 2
const ROOF_HIP := 3
## The shapes drawn as a flight of slopes or stairs when a form is chosen (flight); the
## others are drawn of cubes whatever the form.
const FLIGHTS := ["line", "plane", "square"]
## The shapes a road (is_road) is drawn as: flat in the ground, one level high.
const ROADS := ["line", "plane", "square"]
## In the form of a stroke (draw, flight), beside WorldData's form in bits 0..3: the
## flight is a band one block thick along its slope, not filled down to the ground.
const BAND := 32
## The ghost of a cell to dig out (flattening): in `cells` in place of a block's item.
const CUT := "-"
## What the eraser touches (Plans.draw `only`): both, the blocks alone, the things alone.
const ONLY_ALL := 0
const ONLY_BLOCKS := 1
const ONLY_THINGS := 2
## The build mode's palette tabs (BuildPalette, queue 2з item 2): blocks, then the things set
## down by their kind. The tab chosen says what the hand works on (the user's ask, 2026-12-20:
## in place of the setting «Blocks and things apart»): blocks alone under «blocks», only the
## things of that tab under the others (the eraser too, draw `tab`). See tab_of.
const TABS := ["blocks", "building", "furniture", "light", "decor"]
## How far over and under the level a flattening reaches, in levels, and how many
## columns it may take at most.
const FLAT_UP := 8
const FLAT_DOWN := 4
const MAX_FLAT := 400
## How far the legs of a figure drawn out over a drop (Plans.earthwork) and a ready blueprint's «down» blocks
## (Plans.piles) run down to the ground (a deeper drop is left: the ghost hangs there), and how far apart at the most
## the posts under the edges of a floor stand, in cells.
const DOWN_MOST := 8
const POST_STEP := 4
## A bit of `forms` over the block's form (WorldData.forms) telling a leg (Plans.earthwork) from the blocks of a
## figure: the eraser and a replacing stroke take it with the figure over it (legs_under). Kept and sent with the
## ghost, never built into the world nor drawn (form_at).
const LEG := 64


## What `who` builds the blueprint's blocks (fences, roads) from (Stock): its bag first,
## then the chests near it that it may open, as crafting does (Workshop.stock; the user's
## pick, 2026-12-19, decision 219, queue 2з item 1). The bag alone where it has no Placed.
## Ghost things still come from the bag (Placed.put_ghost: their slot's data).
static func stock_of(who):
	return Stock.of(who, who.get("placed"))


## Whether item `id` is drawn as a blueprint in the build mode: a block (a `place`
## tool; a road, Tools.lays, as a flat strip in the ground: road_cells), or a fence, built
## segment by segment like a wall.
static func drawn_with(id: String) -> bool:
	return id != "" and (Tools.use_of(id) == "place" or is_fence(id))


## Whether item `id` is a road (Tools.lays): drawn as a line, a plane or a square one
## level high in the top of the ground, following it (road_cells).
static func is_road(id: String) -> bool:
	return Tools.lays(id)


## Whether item `id` is a fence (`fence`, not a wicket or a gate, which are doors).
static func is_fence(id: String) -> bool:
	var item := Items.get_item(id)
	return item.get("fence", false) and not item.get("door", false)


## The cells of shape `kind` (one of KINDS) from cell `a` to cell `b` (the level of
## `a`): «line» a wall along the way the stroke went farthest, `height` levels high and
## `thick` cells thick (the rows past the first on the side away from `near`, a column
## in world units; INF: toward +x or +z); «plane» the rectangle, `height` levels from the
## level of `a` up (a floor laid on the ground, as walls are); «square» walls round the
## rectangle, `height` high and `thick` thick inward; «cube» `height` levels in all
## (MIN_ROOM at least): a floor on the level of `a`, walls on it and a ceiling over them.
## In no order.
## With slopes or stairs (`form`, see flight) a line or a square is a flight of them.
static func shape(kind: String, a: Vector3i, b: Vector3i, height: int, near := Vector2.INF, thick := 1,
		form := 0) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	# Counted before it is made: corners far apart would make millions of cells.
	if too_big(kind, a, b, height, thick, form):
		return out
	if kind == "roof":
		out.assign(roof(a, b, form).keys())
		return out
	if form & 3 != 0 and kind in FLIGHTS:
		out.assign(flight(kind, a, b, height, near, thick, form).keys())
		return out
	height = clampi(height, MIN_HEIGHT, MAX_HEIGHT)
	thick = clampi(thick, MIN_THICK, MAX_THICK)
	var lo := Vector2i(mini(a.x, b.x), mini(a.z, b.z))
	var hi := Vector2i(maxi(a.x, b.x), maxi(a.z, b.z))
	match kind:
		"flatten":
			for x in range(lo.x, hi.x + 1):
				for z in range(lo.y, hi.y + 1):
					out.append(Vector3i(x, a.y, z))
		"line":
			var d := b - a
			var along_x := absi(d.x) >= absi(d.z)
			var end := Vector3i(b.x, a.y, a.z) if along_x else Vector3i(a.x, a.y, b.z)
			# The rows of a thick wall go away from the one drawing.
			var side := 1
			if near.is_finite():
				var c := near / CELL
				side = 1 if (c.y if along_x else c.x) < (a.z if along_x else a.x) + 0.5 else -1
			for x in range(mini(a.x, end.x), maxi(a.x, end.x) + 1):
				for z in range(mini(a.z, end.z), maxi(a.z, end.z) + 1):
					for t in thick:
						var o := Vector3i(0, 0, t * side) if along_x else Vector3i(t * side, 0, 0)
						for y in height:
							out.append(Vector3i(x, a.y + y, z) + o)
		"plane":
			for x in range(lo.x, hi.x + 1):
				for z in range(lo.y, hi.y + 1):
					for y in height:
						out.append(Vector3i(x, a.y + y, z))
		"square":
			for x in range(lo.x, hi.x + 1):
				for z in range(lo.y, hi.y + 1):
					if _in_ring(x, z, lo, hi, thick):
						for y in height:
							out.append(Vector3i(x, a.y + y, z))
		"cube":
			var walls := maxi(height, MIN_ROOM) - 2
			for x in range(lo.x, hi.x + 1):
				for z in range(lo.y, hi.y + 1):
					out.append(Vector3i(x, a.y, z))
					out.append(Vector3i(x, a.y + walls + 1, z))
					if _in_ring(x, z, lo, hi, thick):
						for y in walls:
							out.append(Vector3i(x, a.y + 1 + y, z))
	return out


## The cells of a flight of slopes or stairs (`form`, WorldData.forms: its kind in bits
## 0..1, the side a lone column rises to in bits 2..3, BAND) drawn as shape `kind` (a
## line, a plane or a square, FLIGHTS) from `a` to `b`, by cell → its form (0 a cube). It
## climbs from the first corner, one level high, to the last, `height` levels high: a line
## and a plane along the way the stroke went (a plane all across its width), a square
## along both its sides to the far corner (each row of a thick wall the same). A column is
## filled with cubes under its top, which is a slope or a step rising toward `b` where the
## column is higher than the one before it. An upturned slope mirrors that from the top:
## every column reaches `height` levels, the first hangs one level high at the top, the
## last goes down to the ground, and the lowest cell of each column that reaches lower
## than the one before it is the upturned slope. With BAND a column holds only the cells
## from its top down to the level of the one before it, and the lowest of them, where the
## column rises, is the slope turned the other way (an upturned one under a slope, a
## slope over an upturned one) or, under stairs, a notch (WorldData.FORM_NOTCH), so the
## underside steps as the top does: a band one block thick that hangs by its shape.
static func flight(kind: String, a: Vector3i, b: Vector3i, height: int, near := Vector2.INF, thick := 1,
		form := 0) -> Dictionary:
	var out := {}
	if kind not in FLIGHTS or form & 3 == 0 or too_big(kind, a, b, height, thick):
		return out
	height = clampi(height, MIN_HEIGHT, MAX_HEIGHT)
	thick = clampi(thick, MIN_THICK, MAX_THICK)
	var f := form & 3
	var band := form & BAND != 0
	var d := b - a
	var along_x := absi(d.x) >= absi(d.z)
	var lo := Vector2i(mini(a.x, b.x), mini(a.z, b.z))
	var hi := Vector2i(maxi(a.x, b.x), maxi(a.z, b.z))
	var straight := kind != "square"
	# How many steps along the way from the first corner to the last.
	var span := (absi(d.x) if along_x else absi(d.z)) if straight else absi(d.x) + absi(d.z)
	for c in shape(kind, a, b, 1, near, thick):
		var t := absi(c.x - a.x) + absi(c.z - a.z)
		var by_x := along_x
		if straight:
			t = absi(c.x - a.x) if along_x else absi(c.z - a.z)
		elif d.x == 0 or d.z == 0:
			by_x = d.x != 0
		else:
			# Along the side it lies on; a corner along the side the way comes into it by.
			var row := c.z - lo.y < thick or hi.y - c.z < thick
			var col := c.x - lo.x < thick or hi.x - c.x < thick
			by_x = row and not (col and absi(c.x - a.x) < thick and absi(c.z - a.z) >= thick)
		var side := form >> 2 & 3
		if span > 0:
			side = (1 if d.x > 0 else 3) if by_x else (2 if d.z > 0 else 0)
		var h := _rise(t, span, height)
		var before := _rise(t - 1, span, height) if t > 0 else h
		var formed := t == 0 or h > before
		# The cell that takes the form: the top, or the bottom of an upturned flight.
		var edge := Vector3i(c.x, a.y + height - h, c.z) if f == WorldData.FORM_UPPER else Vector3i(c.x, a.y + h - 1, c.z)
		var up := 1 if f == WorldData.FORM_UPPER else -1
		var cells := h - before + 1 if band else h
		for y in cells:
			out[edge + Vector3i(0, y * up, 0)] = 0
		if formed:
			out[edge] = f | side << 2
			if band and cells > 1:
				var low := edge + Vector3i(0, (cells - 1) * up, 0)
				if f == WorldData.FORM_STAIRS:
					# Under stairs a notch, so the underside steps as the top does.
					out[low] = WorldData.FORM_NOTCH | side << 2
				else:
					var under := WorldData.FORM_RAMP if f == WorldData.FORM_UPPER else WorldData.FORM_UPPER
					out[low] = under | ((side + 2) % 4) << 2
	return out


## Whether a flight of form `form` (see flight) hangs by its shape, so its cells over a
## void are not told as hanging (sort): an upturned one, or a band.
static func hangs_by_shape(form: int) -> bool:
	return form & 3 == WorldData.FORM_UPPER or form & BAND != 0


## The cells of a roof over the rectangle from `a` to `b`, on the level of `a`, by cell → its
## form (0 a cube): of ramps rising one level a cell (45°), the kind of roof in bits 0..1 of
## `form` (ROOF_*; 0 the tallest any could be, a shed along the longer side: the box the eraser takes) and the side its slopes
## rise toward in bits 2..3 (0 north, 1 east, 2 south, 3 west). A shed rises across the
## rectangle toward that side, its high edge walled down to the level of `a`; a gable rises
## from both edges along that side's axis to a ridge across it (two ramps meeting, a row of
## cubes flush with the ramps' tops where the width is odd); both have their gable ends walled in under the slopes. A
## hipped roof rises from all four edges, its corners hip corners (WorldData.FORM_HIP), its
## ridge along the longer side cubes where it is flat, flush with the ramps' tops. Empty where the rectangle is wider
## than MAX_FLAT columns.
static func roof(a: Vector3i, b: Vector3i, form: int) -> Dictionary:
	var out := {}
	var lo := Vector2i(mini(a.x, b.x), mini(a.z, b.z))
	var hi := Vector2i(maxi(a.x, b.x), maxi(a.z, b.z))
	if (hi.x - lo.x + 1) * (hi.y - lo.y + 1) > MAX_FLAT:
		return out
	var kind := form & 3
	var side := form >> 2 & 3
	if kind == 0:
		# The box of any roof over the rectangle (an eraser's): a shed rising along its longer side.
		kind = ROOF_SHED
		side = 1 if hi.x - lo.x >= hi.y - lo.y else 0
	var across_x := side % 2 == 1
	# A hipped roof over an odd short side is flat on top: the cells as far in as its middle,
	# the ends of the ridge too (no slope rises past the ridge's height).
	var short := mini(hi.x - lo.x, hi.y - lo.y) + 1
	var flat_top := short / 2 if short % 2 == 1 else -1
	var ramp := WorldData.FORM_RAMP
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			# How far from the low edges along x and z, and the side the slope rises toward.
			var px := x - lo.x
			var qx := hi.x - x
			var pz := z - lo.y
			var qz := hi.y - z
			var sx := 1 if px < qx else 3
			var sz := 2 if pz < qz else 0
			var level := 0
			var f := 0
			# The cells walled in under the slope: a gable end, a shed's high edge.
			var walled := false
			match kind:
				ROOF_SHED:
					level = (px if side == 1 else qx) if across_x else (pz if side == 2 else qz)
					f = ramp | side << 2
					walled = (pz == 0 or qz == 0) if across_x else (px == 0 or qx == 0)
					walled = walled or level == ((hi.x - lo.x) if across_x else (hi.y - lo.y))
				ROOF_GABLE:
					var p := px if across_x else pz
					var q := qx if across_x else qz
					level = mini(p, q)
					f = 0 if p == q else ramp | (sx if across_x else sz) << 2
					walled = (pz == 0 or qz == 0) if across_x else (px == 0 or qx == 0)
				_:
					var dx := mini(px, qx)
					var dz := mini(pz, qz)
					level = mini(dx, dz)
					var rx := dx == level and px != qx
					var rz := dz == level and pz != qz
					if level == flat_top:
						pass
					elif rx and rz:
						# North-east 0, south-east 1, south-west 2, north-west 3: the corner it rises to.
						var corner := (0 if sz == 0 else 1) if sx == 1 else (2 if sz == 2 else 3)
						f = WorldData.FORM_HIP | corner << 2
					elif rx:
						f = ramp | sx << 2
					elif rz:
						f = ramp | sz << 2
			if f == 0 and level > 0:
				# A flat top (a hip's apex or ridge, an odd gable's ridge) lies flush with the tops
				# of the ramps beside it, not a cube standing on them.
				level -= 1
			out[Vector3i(x, a.y + level, z)] = f
			if walled:
				for y in level:
					out[Vector3i(x, a.y + y, z)] = 0
	return out


## How many levels high the column `t` steps along a flight `span` steps long is: one at
## the first, `height` at the last, evenly between.
static func _rise(t: int, span: int, height: int) -> int:
	if span <= 0:
		return height
	return 1 + ((height - 1) * 2 * t + span) / (2 * span)


## Whether column x, z lies in the walls `thick` cells thick round the rectangle lo..hi.
static func _in_ring(x: int, z: int, lo: Vector2i, hi: Vector2i, thick: int) -> bool:
	return x - lo.x < thick or hi.x - x < thick or z - lo.y < thick or hi.y - z < thick


## The cells a stroke from `a` to `b` takes the ghost off: every cell of the box round
## shape `kind` (see shape), whatever ghost lies there.
## With `level` (a figure drawn with its earthwork) it reaches as far as that would:
## FLAT_DOWN levels under the figure's bottom.
static func erase_box(kind: String, a: Vector3i, b: Vector3i, height: int, near := Vector2.INF, thick := 1,
		level := false) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var cells := shape(kind, a, b, height, near, thick)
	if cells.is_empty():
		return out
	var lo: Vector3i = cells[0]
	var hi: Vector3i = cells[0]
	for c in cells:
		lo = lo.min(c)
		hi = hi.max(c)
	if kind == "flatten":
		lo.y -= FLAT_DOWN - 1
		hi.y += FLAT_UP
	elif level:
		lo.y -= FLAT_DOWN
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.z, hi.z + 1):
			for y in range(lo.y, hi.y + 1):
				out.append(Vector3i(x, y, z))
	return out


## Whether shape `kind` from `a` to `b`, `height` levels high and `thick` cells thick,
## would have more than MAX_SHAPE cells (counted from its corners, not made; a roof of
## `form`, at most MAX_FLAT columns, counted as made), or is of no known kind.
static func too_big(kind: String, a: Vector3i, b: Vector3i, height: int, thick := 1, form := 0) -> bool:
	var w := absi(b.x - a.x) + 1
	var d := absi(b.z - a.z) + 1
	if w > MAX_SHAPE or d > MAX_SHAPE:
		return true
	var h := clampi(height, MIN_HEIGHT, MAX_HEIGHT)
	var t := clampi(thick, MIN_THICK, MAX_THICK)
	var ring := w * d - maxi(0, w - 2 * t) * maxi(0, d - 2 * t)
	match kind:
		"line":
			return maxi(w, d) * h * t > MAX_SHAPE
		"plane":
			return w * d * h > MAX_SHAPE
		"flatten":
			return w * d > MAX_FLAT
		"square":
			return ring * h > MAX_SHAPE
		"cube":
			return 2 * w * d + ring * (maxi(h, MIN_ROOM) - 2) > MAX_SHAPE
		"roof":
			return w * d > MAX_FLAT or roof(a, b, form).size() > MAX_SHAPE
	return true


## Whether cell `c` is near enough to `who` for a shape's corner (PLAN_REACH).
static func within_reach(who, c: Vector3i) -> bool:
	var p: Vector3 = who.position / CELL
	return Vector2(c.x + 0.5 - p.x, c.z + 0.5 - p.z).length() <= PLAN_REACH and absf(c.y - p.y) <= PLAN_REACH


# --- What the client's build and farm modes ask (UI-4: one step, not the dictionaries) -----

## What is planned at cell `c`: a block's item, an earthwork or a farm mark; "" for none.
func planned_at(c: Vector3i) -> String:
	return cells.get(c, "")


## Whether anything is planned at cell `c`.
func has_cell(c: Vector3i) -> bool:
	return cells.has(c)


## How many cells are planned (blocks, earthwork and farm marks).
func cell_count() -> int:
	return cells.size()


## The planned block's form at cell `c` (`forms`), 0 for a whole block.
func form_at(c: Vector3i) -> int:
	return int(forms.get(c, 0)) & ~LEG


## The legs (LEG) of a figure right under cell `c` of its lowest level, down to the ground.
func legs_under(c: Vector3i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var down := c + Vector3i.DOWN
	while int(forms.get(down, 0)) & LEG != 0:
		out.append(down)
		down += Vector3i.DOWN
	return out


## Box `box` of a stroke (erase_box) with the legs of the figures whose lowest level is its own (legs_under).
func with_legs(box: Array[Vector3i]) -> Array[Vector3i]:
	var out := box.duplicate()
	var low: int = box.reduce(func(y: int, c: Vector3i) -> int: return mini(y, c.y), 1 << 20)
	for c in box:
		if c.y == low:
			out.append_array(legs_under(c))
	return out


## What `forms` keeps of form `f` that came from a save or the server: a form of the world's (WorldData.forms: 0 for a
## cube) and LEG.
static func form_kept(f: int) -> int:
	var form := f & (15 | WorldData.FORM_NOTCH)
	return (0 if WorldData.form_kind(form) == WorldData.FORM_CUBE else form) | f & LEG


## Whether no thing is planned.
func no_things() -> bool:
	return things.is_empty()


## Forgets the cell builder `who`, who left, built last (Session.remove_player; audit
## GAME-112).
func forget_player(who) -> void:
	_last_built.erase(who.get_instance_id())


## The palette tab (one of TABS) item `id` is under: a block (Tools.use_of "place") under
## «blocks», a thing by its kind (Items.category), a station or a thing of another kind (music,
## a hive) under «furniture».
static func tab_of(id: String) -> String:
	if Tools.use_of(id) == "place":
		return "blocks"
	var c := Items.category(id)
	return c if c in TABS else "furniture"


## Whether the eraser keeping to tab `tab` (draw; "" for any) touches thing or fence `id`.
static func in_tab(id: String, tab: String) -> bool:
	return tab == "" or tab_of(id) == tab
