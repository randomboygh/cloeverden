extends "res://src/client/world/mesh_faces.gd"
## Builds meshes from the cell grid: one quad per visible cell face, with the data the
## world shader needs for edges and material transitions (see world.gdshader). Natural
## ground also gets slopes and diagonal corners, cut-off outer corners and filled inner
## ones, as WorldData shapes them; a slope is a smooth curved surface shared with the
## slopes beside it (see `patch`). A chunk mesh holds all levels of a 16x16 column of
## cells; only the cells next to something open are looked at, found from the world's
## column masks, and plain tops in a row are merged into one long quad. The cutaway
## hides upper levels in the shader, and `build_cap` closes the cut with dark tops.
## Leaves are not cubes: Foliage draws them as leaf clumps. Meshes are built in cells
## and scaled to world units.

## The vertex colour of the faces of a cracked built cell (building decay, WorldData.cracks):
## green between CRACKED_GREEN's marks it, a step of the crack each (cracked_color),
## world.gdshader draws the cracks and keeps the tile's colours.
const CRACKED := Color(1, 0.5, 1)
const CRACKED_GREEN := [0.35, 0.5, 0.65]
const Slopes := preload("res://src/client/world/slope_mesher.gd")
const Water := preload("res://src/client/world/water_mesher.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Trunks := preload("res://src/client/world/trunk_mesher.gd")
const Forms := preload("res://src/client/world/form_mesher.gd")
const WoodShade := preload("res://src/client/world/wood_shade.gd")
const GroundShift := preload("res://src/client/common/ground_shift.gd")
const OutlineShift := preload("res://src/client/world/outline_shift.gd")

## Per direction: [corners, uvs, normal] of a whole cell face.
static var _cell_faces: Array = []
## Cells drawn as air though they are solid (cell -> true; ChunkStreamer.set_holes): the
## openings a door or a window of the blueprint, or one held up, will cut into a wall,
## shown cut in the build mode with the faces round them (user 2026-11-26). Only the view:
## the world and its picking keep the blocks.
static var holes := {}
## How far a cut's wall reaches down into a slope under it (see _cut_walls), in cells.
const CUT_SKIRT := 0.08


## The state of a chunk's meshes being built column by column (see `start`, `step`, `finish`),
## so the game can spread the work over frames.
class Job extends RefCounted:
	var w: WorldData
	var x0: int
	var z0: int
	var x1: int
	var z1: int
	var z: int
	var x: int
	var faces: Array
	var solid: MeshBuffers
	var water: MeshBuffers
	var c: PackedByteArray
	var sh: PackedByteArray
	var cov: PackedByteArray
	var dz: int
	var dy: int
	var nb: PackedByteArray
	var side_offsets: PackedInt32Array
	var plain: PackedInt32Array
	var water_plain: PackedInt32Array
	## The waterfalls, drawn after all the other water (WaterMesher.falls).
	var water_falls: PackedInt32Array
	## The banks a level over water going on down under it, and the level above them, whose
	## foam is drawn after all the other water (WaterMesher.bank_faces).
	var water_banks: PackedInt32Array
	## Their ground's patches (Slopes.patch), by key: kept for `patch`.
	var bank_patches := {}
	## The levels with water in the copy, each as the bit two up: bits y and y + 1 tell of water
	## two levels and one under a cell at y (WaterMesher.bank_over).
	var wet := 0
	## How many of the plain tops are drawn (see _plain_rows).
	var plain_j := 0
	var water_j := 0
	var falls_j := 0
	var banks_j := 0
	var cands: PackedInt64Array
	## The levels at which nothing stands (air, water, leaves, the wood of `woods`) and those at which a whole cell does (no
	## slope), a bit each, in the job's columns and a ring of one round them: a cell with nothing beside it on the level
	## over it has no contact shadow (_risen, _wall_beside).
	var open_cols: PackedInt64Array
	var whole_cols: PackedInt64Array
	## The forms of the built blocks that are not cubes (WorldData.forms) in the padded
	## grid, by index, and the steps to a cell's neighbours in DIRS order.
	var forms := {}
	## The shapes (sh) as the contact shadow sees them: a built ramp stands there as a slope, and what casts none (upturned
	## ramps, notches, voxel models, the wood of `woods`) is low at every corner.
	var lean: PackedByteArray
	var offsets: PackedInt32Array
	## Steps of copying the cells before the columns (see PREP_STEPS); 0 once done.
	var prep := PREP_STEPS
	## Where the buffers stood as each column was done, in the order of the columns:
	## solid vertices, solid indices, water vertices, water indices (see `patch`).
	var ends := PackedInt32Array()
	## Columns for `patch` only: the plain tops are left as keys, not drawn.
	var part := false
	## Where cells that cast light (Mat.lit: lava, crystals) show to the air, over their
	## middles in world units, and the material of each (GlowLights lights the nearest).
	var glows := PackedVector3Array()
	var glow_mats := PackedByteArray()
	## How far each column (and one round them) lies from the sea's waterline over land
	## level with it, for the surf (WaterMesher.swash_map); empty where it reaches none.
	var swash := PackedFloat32Array()
	## That map while it is made, a part a step (see PREP_STEPS).
	var surf: Water.Swash
	## The chunk whose stone tops picked of moss and cracked cells were last looked up
	## for a column (WorldData.turf, cracks), and those: looked up once a chunk, not each
	## column (optimization row 10, WORLD-5B).
	var looked := Vector2i(1 << 30, 0)
	## The grids of the slopes' patches built so far (Slopes.slope_faces), the job's own.
	var grids := {}
	## The patch under each sloping top drawn so far, by its cell: the chunk's plants stand on them (Foliage.Job.patches).
	var patches := {}
	var picked := {}
	var cracked := {}
	## The days the built cells of `looked` were set (WorldData.built), and which of its cells the generator left in place
	## (WorldData.WILD).
	var built := {}
	var natural: PackedByteArray
	## The cells drawn as air (`holes`) as the job began: a worker thread reads these.
	var holes := {}
	## The materials drawn as voxel models (MeshFaces.model_cells) as the job began.
	var models := {}
	## The levels whose cells are drawn, a bit each (all at first): the others' cells are only neighbours, so what is
	## meshed in parts of its levels looks as meshed at once (CopyGhost).
	var levels := -1
	## The wood by the job's columns that draws a body of its own (WoodShade.take): the columns still to look at, the
	## pieces, a column's index -> those whose contact shadow reaches it, and the job's cells `c` with theirs as air.
	var wood_cols: Array[Vector2i] = []
	var woods := []
	var near := {}
	var open: PackedByteArray
	## Whether the wood of a column draws its own body, by the column (_own_wood).
	var own_wood := {}
	## The columns of the logs and fallen trunks lying in the job's columns -> the columns their shadow may reach
	## (Rect2i), kept for the edits: once one is taken away, that ground is built again (ChunkStreamer).
	var lying := {}
	## Whether the outlines of the chunk's ground are drawn smooth (`smoothen`), how far its corners are moved then (a `part`
	## has the whole chunk's too; empty where none is), and the work that tells it, kept for the edits; whether it is done.
	var smooth := false
	var shift := PackedByteArray()
	var outlines: OutlineShift.Work
	var outlines_done := true


## The solid and water meshes of the cells x0..x0+size, z0..z0+size, all at once:
## [solid_mesh_or_null, water_mesh_or_null]. Works on copies of the chunk's cells and
## shapes with a border of PAD cells (outside the map is air, below it is stone), so
## neighbour lookups are plain array reads.
static func build_chunk(w: WorldData, x0: int, z0: int, size: int) -> Array:
	var job := start(w, x0, z0, size)
	while not step(job, 1 << 30):
		pass
	return finish(job)


## Steps a job takes to copy the cells of the chunk and a border around it before
## the columns: the surf's map in its parts (Water.SWASH_STEPS), the cells, their shapes,
## then the cells that may show a face.
const PREP_STEPS := Water.SWASH_STEPS + 3
## Added to a plain water cell's depth in its key (the depth is 8 at most) on the sea's
## water (WorldData.SEA_WATER), so the rows of the sea and of other water stay apart.
const SEA_TILE := 16


## Begins building the meshes of a chunk; `step` then copies its cells and builds a
## few columns at a time.
static func start(w: WorldData, x0: int, z0: int, size: int) -> Job:
	return start_rect(w, x0, z0, x0 + size, z0 + size)


## Like `start`, for the columns x0..x1, z0..z1 (ends exclusive); `part` for a piece of a
## chunk that `patch` puts into the chunk's meshes.
static func start_rect(w: WorldData, x0: int, z0: int, x1: int, z1: int, part := false) -> Job:
	var job := Job.new()
	job.w = w
	job.x0 = x0
	job.z0 = z0
	job.z = z0
	job.x = x0
	job.part = part
	job.holes = holes
	job.models = model_cells
	if sea_level != w.sea_level:
		# Written only when it differs: a worker thread may be reading it (ChunkWorkers).
		sea_level = w.sea_level
	job.faces = face_table()
	job.solid = MeshBuffers.new()
	job.water = MeshBuffers.new()
	job.x1 = x1
	job.z1 = z1
	job.cov = covers_table()
	# Strides of the padded grid: +x, +z, +y.
	job.dz = x1 - x0 + 2 * PAD
	job.dy = job.dz * (z1 - z0 + 2 * PAD)
	job.nb = PackedByteArray()
	job.nb.resize(6)
	job.side_offsets = PackedInt32Array([1, -1, 0, 0, job.dz, -job.dz])
	job.offsets = PackedInt32Array([1, -1, job.dy, -job.dy, job.dz, -job.dz])
	# Plain tops (no edges, corners or transitions) and plain water wait here to be
	# merged into rows.
	job.plain = PackedInt32Array()
	job.water_plain = PackedInt32Array()
	job.water_falls = PackedInt32Array()
	job.water_banks = PackedInt32Array()
	return job


## Has `job`, just started, draw the outlines of its chunk's ground smooth (GroundShift). An edit's part of a chunk goes on
## from `was`, the job the chunk was built by: the outlines of the land stay, what was dug or built holds the ground round it.
static func smoothen(job: Job, was: Job = null) -> void:
	job.smooth = true
	var x0 := job.x0 & ~WorldData.MASK
	var z0 := job.z0 & ~WorldData.MASK
	var whole := job.x1 - job.x0 == WorldData.CHUNK and job.z1 - job.z0 == WorldData.CHUNK
	if was != null and was.smooth and not whole:
		job.outlines = OutlineShift.again(job.w, x0, z0, was.outlines.bare, was.outlines.fixed,
			Rect2i(job.x0, job.z0, job.x1 - job.x0, job.z1 - job.z0))
		job.shift = job.outlines.record
		return
	job.outlines = OutlineShift.Work.new(job.w, x0, z0)
	job.outlines_done = false


## Copies the cells of the chunk and its border into the job, part `i` of PREP_STEPS
## (counting down): the surf's map, the cells, their shapes, then the cells that may show
## a face.
static func _prepare(job: Job, i: int) -> void:
	var w = job.w
	if i > 3:
		if job.surf == null:
			job.surf = Water.Swash.new(w, job.x0, job.z0, job.x1, job.z1)
		Water.swash_step(job.surf, PREP_STEPS - i)
		if i == 4:
			job.swash = job.surf.map
			job.surf = null
		return
	var x0 := job.x0 - PAD
	var z0 := job.z0 - PAD
	var x1 := job.x1 + PAD
	var z1 := job.z1 + PAD
	match i:
		3:
			job.c = w.padded(false, Mat.STONE, x0, z0, x1, z1)
			_open_holes(job, job.c, Mat.AIR)
		2:
			w.refresh_shapes()
			job.sh = w.padded(true, 0, x0, z0, x1, z1)
			_open_holes(job, job.sh, 0)
		1:
			_candidates(job)
			var at := job.c.find(WATER)
			while at >= 0:
				var level := at / job.dy
				job.wet |= 2 << level
				at = job.c.find(WATER, (level + 1) * job.dy)
			job.lean = job.sh.duplicate()
			_take_forms(job)
			_take_models(job)
			_hole_cands(job)
			if job.levels != -1:
				for j in job.cands.size():
					job.cands[j] &= job.levels
			WoodShade.find(job)


## Sets the cells of `holes` within the job's padded copy `cells` (job.c, job.sh) to `to`.
static func _open_holes(job: Job, cells: PackedByteArray, to: int) -> void:
	if job.holes.is_empty():
		return
	var x0 := job.x0 - PAD
	var z0 := job.z0 - PAD
	for h: Vector3i in job.holes:
		if h.x < x0 or h.x >= job.x1 + PAD or h.z < z0 or h.z >= job.z1 + PAD or h.y < 0 or h.y >= job.w.size_y:
			continue
		var i := (h.y + 1) * job.dy + (h.z - z0) * job.dz + h.x - x0
		if i < cells.size():
			cells[i] = to


## The cells round `holes` may show a face now (job.cands, see _candidates): the four
## beside each on its level, and the ones over and under it.
static func _hole_cands(job: Job) -> void:
	if job.holes.is_empty():
		return
	var width := job.x1 - job.x0
	for h: Vector3i in job.holes:
		for o: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1),
				Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
			var c := h + o
			if c.x < job.x0 or c.x >= job.x1 or c.z < job.z0 or c.z >= job.z1 or c.y < 0 or c.y >= job.w.size_y:
				continue
			job.cands[(c.z - job.z0) * width + c.x - job.x0] |= 1 << c.y


## Builds the next `columns` columns of cells of the chunk (a column is all levels of
## one x, z), after copying its cells over the first steps. Returns true once every
## column is built.
static func step(job: Job, columns: int) -> bool:
	while columns > 0 and job.prep > 0:
		_prepare(job, job.prep)
		job.prep -= 1
		columns -= 1
	while columns > 0 and not job.outlines_done:
		# (The world as the job has it now: a worker's copy.)
		job.outlines.w = job.w
		job.outlines_done = OutlineShift.step(job.outlines)
		if job.outlines_done:
			job.shift = job.outlines.record
			job.outlines = job.outlines.kept()
		columns -= 1
	while columns > 0 and not job.wood_cols.is_empty():
		WoodShade.take(job)
		columns -= 1
	while columns > 0 and job.z < job.z1:
		columns -= 1
		var at := (job.z - job.z0) * (job.x1 - job.x0) + job.x - job.x0
		var was := job.cands[at]
		if not _column(job, job.x, job.z) and job.cands[at] != was:
			continue
		# (A column that broke off with an error comes back with nothing done: gone past, not built again for ever.)
		var e := job.ends.size()
		job.ends.resize(e + 4)
		job.ends[e] = job.solid.verts.size()
		job.ends[e + 1] = job.solid.indices.size()
		job.ends[e + 2] = job.water.verts.size()
		job.ends[e + 3] = job.water.indices.size()
		job.x += 1
		if job.x >= job.x1:
			job.x = job.x0
			job.z += 1
			if job.z >= job.z1:
				job.plain.sort()
				job.water_plain.sort()
				# (As `patch` leaves them.)
				job.water_banks.sort()
	# Then the plain tops, PLAIN_RUNS merged quads per column (a chunk of open ground
	# has over a thousand).
	if job.part:
		return job.z >= job.z1
	while columns > 0 and job.z >= job.z1 and (job.plain_j < job.plain.size() or job.water_j < job.water_plain.size()
			or job.falls_j < job.water_falls.size() or job.banks_j < job.water_banks.size()):
		if job.plain_j < job.plain.size():
			job.plain_j = _plain_rows(job.solid, job.plain, job.x0, job.z0, false, job.plain_j, PLAIN_RUNS, job.shift)
		elif job.water_j < job.water_plain.size():
			job.water_j = _plain_rows(job.water, job.water_plain, job.x0, job.z0, true, job.water_j, PLAIN_RUNS, job.shift)
		elif job.falls_j < job.water_falls.size():
			job.falls_j = Water.fall_faces(job.water, job.faces, job.water_falls, job.x0, job.z0, job.falls_j, PLAIN_RUNS, job.w)
		else:
			job.banks_j = Water.bank_faces(job.water, job.water_banks, job.bank_patches, job.x0, job.z0, job.banks_j, BANK_RUNS)
		columns -= 1
	return (job.z >= job.z1 and job.plain_j >= job.plain.size() and job.water_j >= job.water_plain.size()
		and job.falls_j >= job.water_falls.size() and job.banks_j >= job.water_banks.size())


## Whether the wood standing or lying in column `col` draws its own body: found out once a job (WoodShade.take knows of
## most), as every cell of a trunk asks.
static func _own_wood(job: Job, col: Vector2i) -> bool:
	if not job.own_wood.has(col):
		var w: WorldData = job.w
		job.own_wood[col] = Growth.standing_look(w, col) >= 0 or Growth.stump_look(w, col) >= 0 \
			or Growth.piece_look(w, col) >= 0 or Trunks.young_drawn(w, col)
	return job.own_wood[col]


## Banks whose foam is drawn in one step (WaterMesher.bank_faces).
const BANK_RUNS := 4


## Keeps the bank at padded cell `i` (x, y, z), `over` levels over the water, for its foam
## (WaterMesher.bank_faces).
static func _add_bank(job: Job, i: int, x: int, y: int, z: int, over: int) -> void:
	var murk := Water.murk_beside(job.w, job.c, i - over * job.dy, job.dz, x, y - over, z)
	var key := Water.bank_key(x, y, z, job.x0, job.z0, over, murk)
	job.water_banks.append(key)
	job.bank_patches[key] = Slopes.patch(job.c, job.sh, i, job.dy, job.dz)


## Cells of a column built in one step: most columns show a few, but the ten cells of
## a tree's trunk took some 1.2 ms on a desktop (2026-10-24), ten times that on a phone.
const COLUMN_CELLS := 4


## Builds up to COLUMN_CELLS cells of column x, z that may show a face, and keeps the
## rest for the next call; true once the column is done.
static func _column(job: Job, x: int, z: int) -> bool:
	var w: WorldData = job.w
	var x0 := job.x0
	var z0 := job.z0
	var x1 := job.x1
	var solid: MeshBuffers = job.solid
	var c := job.c
	# The same with the wood that draws its own body as air: the walls that cast a contact shadow, the open edges.
	var open := job.open
	var sh := job.sh
	var lean := job.lean
	var cov := job.cov
	var dx := 1
	var dz := job.dz
	var dy := job.dy
	var white := Color(1, 1, 1)
	var no_tiles := float(NO_TILES)
	var nb := job.nb
	var side_offsets := job.side_offsets
	var plain := job.plain
	var cands := job.cands
	var forms := job.forms
	# What the column's chunk keeps apart from its cells, looked up where a row of columns enters it: the stone tops whose
	# moss was picked (WorldData.turf ""), the built cells cracked by decay (WorldData.cracks), the days they were set, and
	# which cells the generator left in place (WorldData.WILD; the faces of the others are built and carry BUILT_BLUE, see
	# mark_built).
	if x == x0 or x & (WorldData.CHUNK - 1) == 0:
		var here := WorldData.chunk_key(x, z)
		if here != job.looked:
			job.looked = here
			job.picked = w.turf.get(here, {})
			job.cracked = w.cracks.get(here, {}) if not w.cracks.is_empty() else {}
			job.built = w.built.get(here, {}) if not w.built.is_empty() else {}
			var home: WorldData.Chunk = w.chunk_at(x, z)
			job.natural = home.natural if home != null else PackedByteArray()
	var picked := job.picked
	var cracked_here := job.cracked
	var natural := job.natural
	var j := (z - z0) * (x1 - x0) + (x - x0)
	var cand := cands[j]
	var column := (z - z0 + PAD) * dz + PAD + x - x0
	# The column's place in the masks, and the levels at which something stands beside it.
	var sx := x1 - x0 + 2
	var at_mask := (z - z0 + 1) * sx + x - x0 + 1
	var risen := _risen(job.open_cols, at_mask, sx) & w.all_bits
	var left := COLUMN_CELLS
	var col := WorldData.col_of(x, z)
	# The first vertex of the built cell drawn last, -1 for none, and its wear step.
	var built_from := -1
	var wear := 0
	# The wood whose contact shadow reaches the column (WoodShade.mark), and the first vertex of the cell drawn last whose
	# top may have it, -1 for none, its level and whether a player's pillar of logs stands on it.
	var by_wood := job.near.has(j)
	var wood_from := -1
	var wood_y := 0
	var pillar := false
	while cand != 0:
		if wood_from >= 0:
			WoodShade.mark(job, solid, wood_from, x, wood_y, z, job.near[j], pillar)
			wood_from = -1
		if built_from >= 0:
			mark_built(solid, built_from, wear)
			built_from = -1
		if left == 0:
			cands[j] = cand
			return false
		left -= 1
		var bit := cand & -cand
		cand ^= bit
		var y := WorldData.level_of(bit)
		var i := (y + 1) * dy + column
		var m := c[i]
		var built := m != AIR and m != WATER and m != LEAVES and not natural.is_empty() \
				and natural[(y << WorldData.LAYER_SHIFT) | col] & WorldData.WILD == 0
		if built:
			built_from = solid.colors.size()
			wear = WorldData.wear_step_of(job.built.get(Vector3i(x, y, z), -1), w.build_day)
		if by_wood and (not cov[c[i + dy]] or c[i + dy] == Mat.LOG or sh[i + dy] >= 16 or sh[i] & 15 != 0):
			wood_from = solid.uvs.size()
			wood_y = y
			pillar = open[i + dy] == Mat.LOG
		if m == AIR or m == LEAVES:
			if sh[i] >= 16:
				_fill_faces(solid, c, open, lean, cov, i, dy, dz, Vector3(x, y, z))
			elif m == AIR:
				var lips := Water.lip_fills(c, i, dy, dz)
				if lips != 0:
					Water.lip_fill(job.water, job.water_falls, w, c, i, dy, dz, Vector3(x, y, z), lips, x - x0, z - z0)
			continue
		# Neighbours in DIRS order: +x, -x, +y, -y, +z, -z.
		nb[0] = c[i + dx]
		nb[1] = c[i - dx]
		nb[2] = c[i + dy]
		nb[3] = c[i - dy]
		nb[4] = c[i + dz]
		nb[5] = c[i - dz]
		var base := Vector3(x, y, z)
		if Mat.lit[m] != 0 and (nb[0] == AIR or nb[1] == AIR or nb[2] == AIR or nb[3] == AIR or nb[4] == AIR or nb[5] == AIR):
			job.glows.append((base + Vector3(0.5, 1.0, 0.5)) * CELL)
			job.glow_mats.append(m)
		if not job.models.is_empty() and job.models.has(m):
			# Not marked built: the model's own colours are its voxels' (mark_built takes the blue).
			built_from = -1
			wood_from = -1
			_model_cell(job, solid, cov, nb, base, m)
			continue
		# The surf over land level with the sea, over its slope, or over its whole top where
		# a corner is cut (the water there is as high, water_top).
		if not job.swash.is_empty() and y == w.sea_level and m != WATER and cov[m] and not cov[nb[2]] \
				and nb[2] != WATER:
			Water.swash(job.water, job.swash, x1 - x0 + 2, c, sh, i, dy, dz, x - x0 + 1, z - z0 + 1, base)
		elif not job.swash.is_empty() and y == w.sea_level and m != WATER and cov[m] and cov[nb[2]] and sh[i + dy] >= 16 \
				and sh[i] & 15 == 0:
			# A cliff rising from a beach with its corners cut: the ground under a cut lies
			# level with the beach, so the surf runs on over it (by the sea, cut_water).
			var cut := sh[i + dy] >> 4
			Water.swash_cuts(job.water, job.swash, x1 - x0 + 2, c, i, dy, dz, x - x0 + 1, z - z0 + 1, base, cut,
				_diag_shapes(c, sh, cov, i + dy, dz, cut, Mat.corner_shape[nb[2]]))
		if not forms.is_empty() and forms.has(i):
			# A ramp's top by the walls beside it, as a slope's.
			var shade := _slope_shade(open, lean, cov, i, dy, dz) if lean[i] & 15 not in [0, 15] and not cov[nb[2]] else 0
			Forms.form_faces(solid, c, lean, cov, forms, job.offsets, i, base, m, forms[i], shade)
			continue
		var by_form := not forms.is_empty() and _by_form(forms, job.offsets, i)
		if m == WATER:
			# A crown's leaves over the water leave it open: they are drawn apart
			# (TreeVolumes), and the water under them showed its bed bare in squares.
			if nb[2] == LEAVES:
				nb[2] = AIR
			var water: MeshBuffers = job.water
			var fills := sh[i] >> 4
			var foam := fills << 8
			for k in 4:
				if fills & (1 << k):
					foam |= _diag_shape(c, sh, cov, i, dz, k, _fill_shape(c, cov, i, dy, k)) << (16 + 2 * k)
			var murk := Water.murk_of(w, x, y, z) if nb[2] == AIR else 0
			var sea: bool = nb[2] == AIR and w.sea(x, y, z)
			# Open water has no land beside it, so no foam.
			if cov[nb[0]] or cov[nb[1]] or cov[nb[4]] or cov[nb[5]]:
				foam |= Water.foam(c, sh, cov, i, dy, dz)
			var surf := Water.surf_here(sea, y)
			if surf:
				# The surf outlines the sea where the land beside is level with it; along a
				# wall rising out of it the water keeps its foam.
				for e in 4:
					var n: int = i + (-dz if e == 0 else (dz if e == 1 else (-1 if e == 2 else 1)))
					if not (cov[c[n]] and cov[c[n + dy]]):
						foam &= ~(3 << (2 * e))
			var depth := 1
			while depth < 8 and c[i - depth * dy] == WATER:
				depth += 1
			var level := nb[2] == AIR and Water.level_bed(c, sh, cov, i, dy, dz, depth)
			# How far out from the surf the sea's water lies, at its corners (its waves come
			# in over it); empty farther out.
			var out := Water.surf_corners(job.swash, x1 - x0 + 2, x - x0 + 1, z - z0 + 1) if surf \
				else PackedFloat32Array()
			var plain_top := foam == 0 and level and murk == 0 and nb[0] != AIR and nb[1] != AIR and nb[4] != AIR \
				and nb[5] != AIR
			if plain_top and not out.is_empty():
				Water.surf_top(water, base, depth, out)
			elif plain_top:
				# The sea's plain water is told by SEA_TILE over its depth (see _plain_rows).
				job.water_plain.append(((y * 64 + depth + (SEA_TILE if sea else 0)) * 64 + z - z0) * 64 + x - x0)
			else:
				var corners := PackedColorArray()
				var murks := Water.murk_corners(w, c, i, dz, base) if murk > 0 else PackedFloat32Array([0, 0, 0, 0])
				if level or nb[2] != AIR:
					for k in 4:
						corners.append(Water.water_color(depth - 1.0 + water_top(y), 1.0, Water.kind(false, murks[k]), sea,
							surf))
				else:
					corners = Water.water_corners(c, sh, cov, i, dy, dz, depth, murks, sea, water_top(y), surf)
				if not out.is_empty():
					for k in 4:
						corners[k].g = out[k]
				if surf and fills != 0 and not job.swash.is_empty():
					Water.swash_fills(water, base, fills, foam, job.swash, x1 - x0 + 2, x - x0 + 1, z - z0 + 1)
				var lips := Water.lip_cuts(c, i, dy, dz) if nb[2] == AIR else 0
				Water.water_faces(water, job.faces, nb, base, depth, foam, corners, lips, fills)
				Water.falls(job.water_falls, c, nb, side_offsets, i, dy, dz, x - x0, z - z0, y)
			if fills != 0:
				_fill_faces(solid, c, open, lean, cov, i, dy, dz, base)
		elif m == Mat.LOG and Trunks.is_trunk(nb, w.trees.has(Vector2i(x, z))):
			# A grown tree (its look, drawn in 3D: TreeVolumes) draws its trunk itself, its stump
			# and the pieces of wood lying in the woods; so does a young tree drawn in 3D.
			if not _own_wood(job, Vector2i(x, z)):
				Trunks.trunk_faces(solid, w, x, y, z, nb, base, m)
				if built:
					mark_built(solid, built_from, wear, false)
					built_from = -1
			wood_from = -1
		elif sh[i] & 15 != 0 and not cov[nb[2]]:
			var cuts := sh[i] >> 4
			var shade := _slope_shade(open, lean, cov, i, dy, dz) if risen & (bit | bit << 1) != 0 \
				and _wall_beside(job.whole_cols, at_mask, sx, sh[i] & 15) & bit != 0 else 0
			var a := _around_tiles(c, sh, cov, i, dy, dz)
			job.patches[Vector3i(x, y, z)] = Slopes.slope_faces(solid, job.faces, c, sh, nb, side_offsets, i, dy, base, m,
				float(a), cuts, _trunk_sides(w, nb, x, y, z), job.grids, shade & 255, shade >> 8,
				_own_corners(c, sh, cov, i, dy, dz, a))
			if y == sea_level and Water.under_swash(job.swash, x1 - x0 + 2, x - x0 + 1, z - z0 + 1):
				pass
			elif Water.shore(c, sh, cov, i, dy, dz):
				Water.shore_water(job.water, w, c, sh, i, dy, dz, base, Water.foam(c, sh, cov, i, dy, dz))
			elif Water.deep_shore(c, sh, cov, i, dy, dz):
				Water.shore_water(job.water, w, c, sh, i, dy, dz, base, 0, true)
				_add_bank(job, i, x, y, z, 1)
			else:
				if cuts:
					Water.cut_water(w, job.water, c, i, dy, base, cuts)
				var over := Water.bank_over(c, sh, cov, i, dy, dz) if job.wet >> y & 3 != 0 else 0
				if over != 0:
					_add_bank(job, i, x, y, z, over)
		elif sh[i] & 15 != 0 and sh[i] < 16:
			# A covered cell that the slope above goes on down into.
			Slopes.deep_faces(solid, job.faces, c, sh, nb, side_offsets, i, dy, base, m, _trunk_sides(w, nb, x, y, z))
			# The ground under a cut corner of the slope above shows there (without it the
			# corner was a hole through the ground, 2026-11-18), going down with the slope.
			var exposed := sh[i + dy] >> 4 if cov[c[i + dy]] else 0
			if exposed != 0:
				var edges := _top_edges(open, lean, cov, i, dy, dz, y == sea_level)
				var halves := _covered_halves(c, sh, cov, i, dz)
				var tops := []
				for k in 4:
					tops.append(_exposed_tile(c, cov, i, dz, m, k, edges, halves, false, c[i + dy]))
				Slopes.cut_floor(solid, c, sh, i, dy, dz, base + Vector3.UP, exposed, tops)
		else:
			var cuts := sh[i] >> 4
			# Corner shapes of the cuts, 2 bits a corner (see _diag_shapes).
			var shapes := _diag_shapes(c, sh, cov, i, dz, cuts, Mat.corner_shape[m]) if cuts != 0 else 0
			var bare: bool = m == Mat.STONE and not picked.is_empty() and picked.get(Vector3i(x, y, z), null) == ""
			# Its faces drawn one by one with the crack mark (CRACKED), never merged.
			var cracked: bool = not cracked_here.is_empty() and cracked_here.has(Vector3i(x, y, z))
			# Built tops merge only with tops of the same wear (bits 25..28 of the key).
			var plain_built := (PLAIN_BUILT | wear << PLAIN_WEAR_SHIFT) if built else 0
			# Most tops lie under open sky amid the same flat ground: no sides, no
			# edges, no transitions.
			if cuts == 0 and not bare and not cracked and not by_form and not cov[nb[2]] and cov[nb[3]] and nb[0] == m and nb[1] == m and nb[4] == m \
					and nb[5] == m and (sh[i + dx] | sh[i - dx] | sh[i + dz] | sh[i - dz]) < 16 \
					and (sh[i + dx] | sh[i - dx] | sh[i + dz] | sh[i - dz]) & 15 == 0 \
					and cov[c[i + dx + dz]] and cov[c[i + dx - dz]] and cov[c[i - dx + dz]] and cov[c[i - dx - dz]] \
					and risen & bit << 1 == 0:
				if by_wood:
					# Its own quad: it carries where the bark is (WoodShade.mark).
					_add_cell_face(solid, FACE_TOP, base, white, Vector2(pack(m * 3, 0, 0), no_tiles))
				else:
					plain.append(((y * 64 + m) * 64 + z - z0) * 64 + x - x0 | plain_built)
				continue
			for d in 6:
				var n := nb[d]
				# (A top or bottom looks at the cell's own slope: a covered cell a slope goes
				# on down into keeps its cube's top and bottom hidden.)
				if cov[n] and sh[i + side_offsets[d]] & 15 == 0 \
						and not (by_form and forms.has(i + job.offsets[d]) \
						and not Forms.covers_side(forms[i + job.offsets[d]], d ^ 1)):
					# The ground under a thin trunk, and a bank beside its foot, still show around it.
					var o: Vector3i = DIRS[d]
					if not (n == Mat.LOG and d != FACE_BOTTOM and Trunks.trunk_at(w, x + o.x, y + o.y, z + o.z)):
						continue
				var tile := m * 3 + (0 if d == FACE_TOP else (2 if d == FACE_BOTTOM else 1))
				var edges := 0
				var flag := 0
				var around := no_tiles
				var color := cracked_color(cracked_here[Vector3i(x, y, z)]) if cracked else white
				if d == FACE_TOP:
					var over := risen & bit << 1 != 0
					edges = _top_edges(open, lean, cov, i, dy, dz, y == sea_level, over)
					var halves := _covered_halves(c, sh, cov, i, dz)
					var a := _around_tiles(c, sh, cov, i, dy, dz)
					var shade := 0
					var corners := 0
					if over:
						# Something rises round it: its contact shadow.
						var ramps := _ramp_sides(forms, lean, i + dy, dz) if not forms.is_empty() else 0
						edges |= ramps & 255
						corners = _top_corners(open, lean, cov, i + dy, dy, dz, edges) | ramps >> 8
						shade = shade_code(corners) if corners != 0 else 0
					if cuts != 0 or halves != 0 or shade < 0:
						_top_pieces(solid, base, m, cuts, edges, halves, float(a), shapes, corners, color,
							_own_corners(c, sh, cov, i, dy, dz, a))
						continue
					# Under a player's pillar of logs, which is a texel narrower than its cell all round.
					var under_pillar: bool = n == Mat.LOG and not by_wood and not w.trees.has(Vector2i(x, z))
					if edges == 0 and shade == 0 and not bare and not cracked and wood_from < 0 and not under_pillar \
							and _plain_around(a, m):
						plain.append(((y * 64 + m) * 64 + z - z0) * 64 + x - x0 | plain_built)
						continue
					around = float(a)
					flag = _own_corners(c, sh, cov, i, dy, dz, a)
					if bare:
						# A stone top whose moss was picked (see Grass.stone_moss): drawn bare
						# but for a ragged edge of moss along the tops beside not picked.
						color = Color(1, 1, 1, _picked_around(w, x, y, z) / 16.0)
					if shade != 0:
						color = shaded(color, shade)
					if under_pillar:
						var from := solid.uvs.size()
						_add_cell_face(solid, d, base, color, Vector2(pack(tile, edges, flag), around))
						solid.shift_tops(from, WoodShade.UNDER_PILLAR)
						continue
				elif d != FACE_BOTTOM:
					# Every side shows from some turn of the camera. Outlines (DARK) where nothing nearer or level is
					# beside or below, a contact shadow (CONTACT) where the ground, a wall or a roof comes out toward
					# the viewer; W and E are the ends of the face's texture row (see face_uv).
					var f := side_offsets[d]
					var s := dz if d < 2 else dx
					var way := 4 if d < 2 else 0
					# The low corners of a slope standing before the wall, along the wall.
					var low: int = SIDE_LOW[d ^ 1]
					var shade := 0
					var under := i - dy + f
					var ground := cov[open[under]] != 0
					# A slope before it (the wall shows over it) or under that: its foot goes up along the slope, from this
					# level or from the one below.
					var before := cov[open[i + f]] != 0
					var lows := (lean[i + f] if before else (lean[under] if ground else 0)) & low
					var rises := lows != 0 and lows != low
					var rises_e := false
					if rises:
						rises_e = lows & 1 << SIDE_CORNERS[d ^ 1][0] != 0
						shade = FOOT_RISES_E if rises_e else FOOT_RISES_W
						if not forms.is_empty() and forms.has(i + f if before else under):
							shade = RAMP_RISES_E if rises_e else RAMP_RISES_W
					if not cov[open[i + dy]]:
						flag = OPEN_TOP
					var over := cov[open[i + dy + f]] != 0
					if over:
						# Something hangs over the cell in front: the top of the wall under it.
						edges |= CONTACT << EDGE_N
					var foot := ground and lean[under] & low == 0 or by_form and before and lows != 0
					if foot:
						# Ground in front at the wall's foot (level with it along the wall: a slope may go on down from there),
						# or a ramp, whatever is under it.
						edges |= CONTACT << EDGE_S
					elif not ground and not cov[open[i - dy]]:
						edges |= DARK << EDGE_S
					elif before:
						# The slope before it goes on down past this level.
						shade = 0
					# Its ends: an outline where nothing goes on there, a wall or a ramp up to this one coming out toward the
					# viewer beside (an inner corner, not what a slope goes up to), or what stands at a corner of it alone,
					# beyond the end of its ground or of its roof.
					var level := not foot and not rises
					var at := i - s + f
					if cov[open[at]]:
						var side: int = lean[at] & SIDE_LOW[way]
						if (side == 0 or side & low == 0 and forms.has(at)) and not (rises and not rises_e and before):
							edges |= CONTACT << EDGE_W
					else:
						var hung := cov[open[at + dy]] != 0
						if hung:
							if not over:
								shade |= 1
						elif not cov[open[i - s]]:
							edges |= DARK << EDGE_W
						if level and cov[open[at - dy]] and lean[at - dy] & (SIDE_LOW[way] & low) * 17 == 0:
							shade |= 8
					at = i + s + f
					if cov[open[at]]:
						var side: int = lean[at] & SIDE_LOW[way + 1]
						if (side == 0 or side & low == 0 and forms.has(at)) and not (rises_e and before):
							edges |= CONTACT << EDGE_E
					else:
						var hung := cov[open[at + dy]] != 0
						if hung:
							if not over:
								shade |= 2
						elif not cov[open[i + s]]:
							edges |= DARK << EDGE_E
						if level and cov[open[at - dy]] and lean[at - dy] & (SIDE_LOW[way + 1] & low) * 17 == 0:
							shade |= 4
					if shade != 0:
						color = shaded(color, shade)
					var a := _side_tiles(c, cov, i, dy, f, s)
					around = float(a)
					flag |= _side_corners(c, cov, i, dy, f, s, a)
				if cuts != 0:
					# A half of the side inside a diagonal cliff is drawn as its wall across the corner cut (see _cut_side).
					var inside := _filled_halves(c, sh, cov, i + side_offsets[d], d) if d != FACE_BOTTOM else 0
					var wall := Vector2.ZERO
					if inside != 0:
						var k: int = SIDE_CORNERS[d][0 if cuts & 1 << SIDE_CORNERS[d][0] else 1]
						wall = Vector2(pack(tile, _foot(open, lean, cov, i - dy, k), SLOPE | flag & OPEN_TOP), no_tiles)
					_cut_side(solid, job.faces, d, base, cuts, color, Vector2(pack(tile, edges, flag), around), shapes, inside, wall)
				else:
					_add_cell_face(solid, d, base, color, Vector2(pack(tile, edges, flag), around))
			if cuts != 0:
				_cut_walls(w, solid, job.water, c, lean, cov, i, dy, dz, base, m, cuts, shapes)
			# The ground under a cut corner of the cell above shows there.
			var exposed := sh[i + dy] >> 4 & ~cuts if cov[c[i + dy]] else 0
			if exposed != 0:
				var edges := _top_edges(open, lean, cov, i, dy, dz, y == sea_level)
				# Under a bank's corner on the diagonal in the water, the bed's material
				# as its level part's (Slopes.level_bed_material).
				var bed := Slopes.level_bed_under(c, sh, cov, i, dy, dz)
				_exposed_tops(solid, c, lean, cov, i, dz, base, m, exposed, edges, _covered_halves(c, sh, cov, i, dz),
					sh[i + dy] & 15 == 0, c[i + dy] if bed < 0 else bed,
					_diag_shapes(c, sh, cov, i + dy, dz, exposed, Mat.corner_shape[c[i + dy]]))
	if wood_from >= 0:
		WoodShade.mark(job, solid, wood_from, x, wood_y, z, job.near[j], pillar)
	if built_from >= 0:
		mark_built(solid, built_from, wear)
	return true


## A cell of material `m` drawn as one of its voxel models (MeshFaces.model_cells: a crystal's
## druse) at `base`: hanging from the roof where it has one and no floor, else standing, turned
## and picked by the cell. It hides its neighbours' faces as a cube does, so the faces of the
## covering cells round it toward it (the floor's top, a wall, the roof's underside) are drawn here.
static func _model_cell(job: Job, buf: MeshBuffers, cov: PackedByteArray, nb: PackedByteArray, base: Vector3,
		m: int) -> void:
	var models: Dictionary = job.models
	var no_tiles := float(NO_TILES)
	for d in 6:
		var n := nb[d]
		if cov[n] and not models.has(n):
			var face := d ^ 1
			var tile := n * 3 + (0 if face == FACE_TOP else (2 if face == FACE_BOTTOM else 1))
			_add_cell_face(buf, face, base + Vector3(DIRS[d]), Color(1, 1, 1), Vector2(pack(tile, 0, 0), no_tiles))
	var ways: Array = models[m]
	var h := hash(Vector3i(base))
	var hang := cov[nb[2]] and not cov[nb[3]]
	var way: Array = ways[(h >> 2) % (ways.size() / 8) * 8 + (h & 3) + (4 if hang else 0)]
	buf.append_turned(base, way[0], way[1], way[2])


## Whether a neighbour of padded cell `i` is a built block of a form (see Forms).
static func _by_form(forms: Dictionary, offsets: PackedInt32Array, i: int) -> bool:
	for d in 6:
		if forms.has(i + offsets[d]):
			return true
	return false


## The voxel models that stand in cells of the padded grid (job.models: a crystal's druse) fill them for the faces beside
## (_model_cell), but cast no cube's contact shadow (job.lean).
static func _take_models(job: Job) -> void:
	for m: int in job.models:
		var i := job.c.find(m)
		while i >= 0:
			job.lean[i] = 15
			i = job.c.find(m, i + 1)


## Takes the forms of the built blocks in the padded grid of the job (WorldData.forms)
## and makes them and the cells beside them candidates for faces.
static func _take_forms(job: Job) -> void:
	var w = job.w
	if w.forms.is_empty():
		return
	var x0 := job.x0 - PAD
	var z0 := job.z0 - PAD
	var x1 := job.x1 + PAD
	var z1 := job.z1 + PAD
	# Every chunk the padded grid reaches: a copy held (CopyGhost) is up to four of them wide.
	var lo := WorldData.chunk_key(x0, z0)
	var hi := WorldData.chunk_key(x1 - 1, z1 - 1)
	var keys: Array[Vector2i] = []
	for kx in range(lo.x, hi.x + 1):
		for kz in range(lo.y, hi.y + 1):
			keys.append(Vector2i(kx, kz))
	var sx := job.x1 - job.x0
	for key in keys:
		for cell: Vector3i in w.form_chunks.get(key, {}):
			if cell.x < x0 or cell.x >= x1 or cell.z < z0 or cell.z >= z1:
				continue
			var i := (cell.y + 1) * job.dy + (cell.z - z0) * job.dz + cell.x - x0
			job.forms[i] = w.forms[cell]
			job.lean[i] = Forms.low_corners(w.forms[cell])
			for o: Vector3i in [Vector3i.ZERO, Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0),
					Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
				var n := cell + o
				if n.x < job.x0 or n.x >= job.x1 or n.z < job.z0 or n.z >= job.z1 or n.y < 0 or n.y >= w.size_y:
					continue
				job.cands[(n.z - job.z0) * sx + n.x - job.x0] |= 1 << n.y


## Making the meshes takes longer than a column, so ChunkStreamer makes them one a
## frame: part 0 is the solid mesh, part 1 the water.
const FINISH_PARTS := 2


## The job of a whole chunk built before (`old`, its columns and plain tops kept) with
## the columns of `part` (start_rect with `part`, its columns built since the cells
## changed) put in place of its own: what building the whole chunk again would make,
## in the same order, for a few columns' work. The columns are copied over in runs,
## their indices moved by where the run lands; the plain tops are merged again.
static func patch(old: Job, part: Job) -> Job:
	var job := Job.new()
	job.w = old.w
	job.x0 = old.x0
	job.z0 = old.z0
	job.x1 = old.x1
	job.z1 = old.z1
	job.x = old.x0
	job.z = old.z1
	job.prep = 0
	job.solid = MeshBuffers.new()
	job.water = MeshBuffers.new()
	job.ends.resize(old.ends.size())
	var sx := old.x1 - old.x0
	var px := part.x1 - part.x0
	var n := old.ends.size() / 4
	# Runs of columns that lie one after another in the job they come from: [from part,
	# first column there, last column there, first column in the chunk].
	var runs := []
	var j := 0
	while j < n:
		var x := old.x0 + j % sx
		var z := old.z0 + j / sx
		var inside := x >= part.x0 and x < part.x1 and z >= part.z0 and z < part.z1
		var at := (z - part.z0) * px + x - part.x0 if inside else j
		if not runs.is_empty() and runs[-1][0] == inside and runs[-1][2] == at - 1:
			runs[-1][2] = at
		else:
			runs.append([inside, at, at, j])
		j += 1
	for k in [0, 2]:
		var out = job.solid if k == 0 else job.water
		for run: Array in runs:
			var from: Job = part if run[0] else old
			var buf = from.solid if k == 0 else from.water
			var e := from.ends
			var a: int = run[1]
			var b: int = run[2]
			var va := e[(a - 1) * 4 + k] if a > 0 else 0
			var ia := e[(a - 1) * 4 + k + 1] if a > 0 else 0
			var vb := e[b * 4 + k]
			var ib := e[b * 4 + k + 1]
			var shift: int = out.verts.size() - va
			var ishift: int = out.indices.size() - ia
			if vb > va:
				out.verts.append_array(buf.verts.slice(va, vb))
				out.normals.append_array(buf.normals.slice(va, vb))
				out.uvs.append_array(buf.uvs.slice(va, vb))
				out.uv2s.append_array(buf.uv2s.slice(va, vb))
				out.colors.append_array(buf.colors.slice(va, vb))
				var idx: PackedInt32Array = buf.indices.slice(ia, ib)
				if shift != 0:
					for q in idx.size():
						idx[q] += shift
				out.indices.append_array(idx)
			for c in range(a, b + 1):
				var to: int = run[3] + c - a
				job.ends[to * 4 + k] = e[c * 4 + k] + shift
				job.ends[to * 4 + k + 1] = e[c * 4 + k + 1] + ishift
	job.plain = _merged_keys(old.plain, part.plain, old, part)
	job.water_plain = _merged_keys(old.water_plain, part.water_plain, old, part)
	job.smooth = part.smooth
	job.outlines = part.outlines
	job.shift = part.shift
	_plain_rows(job.solid, job.plain, job.x0, job.z0, false, 0, 1 << 30, job.shift)
	_plain_rows(job.water, job.water_plain, job.x0, job.z0, true, 0, 1 << 30, job.shift)
	job.water_falls = _merged_keys(old.water_falls, part.water_falls, old, part)
	Water.fall_faces(job.water, face_table(), job.water_falls, job.x0, job.z0, 0, 1 << 30, job.w)
	job.plain_j = job.plain.size()
	job.water_j = job.water_plain.size()
	job.falls_j = job.water_falls.size()
	job.water_banks = _merged_keys(old.water_banks, part.water_banks, old, part)
	for key: int in old.bank_patches:
		job.bank_patches[key] = old.bank_patches[key]
	for key: int in part.bank_patches:
		var lx: int = (key & 63) + part.x0 - old.x0
		var lz: int = (key >> 6 & 63) + part.z0 - old.z0
		job.bank_patches[(key & ~4095) | lz << 6 | lx] = part.bank_patches[key]
	Water.bank_faces(job.water, job.water_banks, job.bank_patches, job.x0, job.z0)
	job.banks_j = job.water_banks.size()
	# The lit cells of the old columns outside the part, then the part's.
	for g in old.glows.size():
		var p := old.glows[g] / CELL
		if p.x < part.x0 or p.x >= part.x1 or p.z < part.z0 or p.z >= part.z1:
			job.glows.append(old.glows[g])
			job.glow_mats.append(old.glow_mats[g])
	job.glows.append_array(part.glows)
	job.glow_mats.append_array(part.glow_mats)
	# The same of the logs and trunks lying there.
	job.lying = part.lying.duplicate()
	for col: Vector2i in old.lying:
		if col.x < part.x0 or col.x >= part.x1 or col.y < part.z0 or col.y >= part.z1:
			job.lying[col] = old.lying[col]
	return job


## The plain tops (or plain water) of `old` outside the columns of `part`, with those
## of `part`, as keys of `old`'s corner, sorted (see _plain_rows).
static func _merged_keys(keys: PackedInt32Array, more: PackedInt32Array, old: Job, part: Job) -> PackedInt32Array:
	var out := PackedInt32Array()
	var lx0 := part.x0 - old.x0
	var lz0 := part.z0 - old.z0
	var lx1 := part.x1 - old.x0
	var lz1 := part.z1 - old.z0
	for key in keys:
		var lx := key & 63
		var lz := key >> 6 & 63
		if lx < lx0 or lx >= lx1 or lz < lz0 or lz >= lz1:
			out.append(key)
	for key in more:
		out.append((key & ~4095) | ((key >> 6 & 63) + lz0) << 6 | ((key & 63) + lx0))
	out.sort()
	return out


## How many columns around a changed `cell` the meshes and plants may change: three
## where ground is near it (shapes of ground follow their neighbours, slopes the shapes
## beside them), one for a cell up in the air (leaves and logs of a crown): its faces
## and the edges and tops beside it. But a column that lost its last leaf (a felled
## crown) or got its first one changes the plants of the woods WOODS_EDGE columns round
## it (Grass._near_crown), also in the chunk beside: Foliage.part_columns takes them
## from a rect that reaches into the chunk. And a cell of a trunk may change which one stands
## there, whose bark shades the ground round it (WoodShade.REACH).
static func reach(w: WorldData, cell: Vector3i) -> int:
	for dy in range(-1, 2):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var m: int = w.get_cell(cell.x + dx, cell.y + dy, cell.z + dz)
				if m != AIR and m != WATER and m != LEAVES and m != Mat.LOG:
					return 3
	if (w.leaf_col(cell.x, cell.z) & ~(1 << cell.y)) == 0:
		return Grass.WOODS_EDGE
	return WoodShade.REACH if w.trees.has(Vector2i(cell.x, cell.z)) else 1


## The columns to build again round a changed `cell`: those within `reach`, and all the ground in the shadow of a log or a
## fallen trunk lying from its column, now or as `was`, the job kept of the cell's chunk (null for none), was built.
static func around(w: WorldData, cell: Vector3i, was: Job = null) -> Rect2i:
	var r := reach(w, cell)
	var rect := Rect2i(cell.x - r, cell.z - r, 2 * r + 1, 2 * r + 1)
	var col := Vector2i(cell.x, cell.z)
	var now := WoodShade.lying_rect(w, col)
	if now.has_area():
		rect = rect.merge(now)
	return rect.merge(was.lying[col]) if was != null and was.lying.has(col) else rect


## Lets go of what a finished job no longer needs once its meshes are made, keeping
## what `patch` takes from it.
static func keep(job: Job) -> void:
	job.c = PackedByteArray()
	job.sh = PackedByteArray()
	job.lean = PackedByteArray()
	job.cands = PackedInt64Array()
	job.open_cols = PackedInt64Array()
	job.whole_cols = PackedInt64Array()
	job.forms = {}
	job.grids = {}
	job.patches = {}
	job.picked = {}
	job.cracked = {}
	job.built = {}
	job.natural = PackedByteArray()
	job.woods = []
	job.near = {}
	job.own_wood = {}
	job.open = PackedByteArray()


## The meshes once every column is built: [solid, water], null where empty.
static func finish(job: Job) -> Array:
	var out := []
	for i in FINISH_PARTS:
		out.append(finish_part(job, i))
	return out


static func finish_part(job: Job, i: int) -> ArrayMesh:
	var b = job.solid if i == 0 else job.water
	return null if b.is_empty() else b.to_mesh(CELL)


## Finds the cells of each column of the job (row by row) that may show a face (Job.cands), as bit
## masks of levels: those that hide what is behind them next to an open or sloping
## cell, under a cut corner or a trunk, beside a log (a trunk's foot against a bank); water next to air; open cells with filled
## corners. Where no chunk is kept beside, the cells count as next to open air. Keeps the masks its contact shadow is told
## by (Job.open_cols, whole_cols).
static func _candidates(job: Job) -> void:
	var w := job.w
	var x0 := job.x0
	var z0 := job.z0
	var x1 := job.x1
	var z1 := job.z1
	var all: int = w.all_bits
	var top_bit: int = w.top_bit
	# The masks of the columns and a ring of one around them.
	var cols: Dictionary = w.column_masks(x0 - 1, z0 - 1, x1 + 1, z1 + 1)
	var sx := x1 - x0 + 2
	var air_cols: PackedInt64Array = cols.air
	var water_cols: PackedInt64Array = cols.water
	var leaf_cols: PackedInt64Array = cols.leaf
	var sloped_cols: PackedInt64Array = cols.sloped
	var corner_cols: PackedInt64Array = cols.corner
	var log_cols: PackedInt64Array = cols.logs
	# What does not cover (air, water, leaves).
	var open_cols := PackedInt64Array()
	open_cols.resize(air_cols.size())
	var whole := PackedInt64Array()
	whole.resize(air_cols.size())
	# The slopes and the covered cells they go on down into (WorldData._update_deep): what stands beside shows over them.
	var leans := PackedInt64Array()
	leans.resize(air_cols.size())
	for col in air_cols.size():
		var open := air_cols[col] | water_cols[col] | leaf_cols[col]
		var sloped := sloped_cols[col]
		open_cols[col] = open
		whole[col] = ~(open | sloped) & all
		leans[col] = sloped | (corner_cols[col] & (sloped >> 1))
	var out := PackedInt64Array()
	out.resize((x1 - x0) * (z1 - z0))
	var j := 0
	for z in range(z0, z1):
		for x in range(x0, x1):
			var col := (z - z0 + 1) * sx + x - x0 + 1
			var air := air_cols[col]
			var water := water_cols[col]
			var open := open_cols[col]
			var sloped := sloped_cols[col]
			var corners := corner_cols[col]
			var cover := ~open & all
			var open_w := open_cols[col - 1]
			var open_e := open_cols[col + 1]
			var open_n := open_cols[col - sx]
			var open_s := open_cols[col + sx]
			var near := (open >> 1) | top_bit | (open << 1) & all | sloped | (sloped >> 1) | (sloped << 1) & all \
				| (corners & cover) >> 1 | log_cols[col] >> 1 \
				| log_cols[col - 1] | log_cols[col + 1] | log_cols[col - sx] | log_cols[col + sx] \
				| open_w | open_e | open_n | open_s \
				| leans[col - 1] | leans[col + 1] | leans[col - sx] | leans[col + sx]
			# Leaves over water leave its top open (see _column).
			var air_near := ((air | leaf_cols[col]) >> 1) | top_bit | air_cols[col - 1] | air_cols[col + 1] | air_cols[col - sx] | air_cols[col + sx]
			# Air beside water on its level: the lip of a step, whose corners water may fill
			# (WaterMesher.lip_fills).
			var wet_near := water_cols[col - 1] | water_cols[col + 1] | water_cols[col - sx] | water_cols[col + sx]
			out[j] = cover & near | water & air_near | corners & open | air & wet_near
			j += 1
	job.cands = out
	job.open_cols = open_cols
	job.whole_cols = whole


## The levels at which something stands beside column `col` of the masks `open` (Job.open_cols, rows `sx` wide) or at a
## corner of it (and the bits over the world's top).
static func _risen(open: PackedInt64Array, col: int, sx: int) -> int:
	return ~(open[col - 1] & open[col + 1] & open[col - sx] & open[col + sx] \
		& open[col - sx - 1] & open[col - sx + 1] & open[col + sx - 1] & open[col + sx + 1])


## Top materials of the neighbours N, S, W, E of padded cell `i`, packed for UV2.y
## (material transitions, see world.gdshader): the top at this level, or where a
## slope goes on from it a level up or down, the slope's or the one it goes
## down to, so two materials meeting on a slope spill over each other's edges in a
## ragged line as on flat ground, not straight along the cells.
static func _around_tiles(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dy: int, dz: int) -> int:
	var sloped := sh[i] & 15 != 0
	return _tile_beside(c, cov, sh, i - dz, dy, sloped) | _tile_beside(c, cov, sh, i + dz, dy, sloped) << 6 \
		| _tile_beside(c, cov, sh, i - 1, dy, sloped) << 12 | _tile_beside(c, cov, sh, i + 1, dy, sloped) << 18


## The corners of the top of padded cell `i` across which its own material goes on (OWN_CORNERS), `a` being what lies beside
## it (_around_tiles): of those with another material along a side.
static func _own_corners(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dy: int, dz: int, a: int) -> int:
	var m := c[i]
	if a == m * ALL_ROUND:
		return 0
	var out := 0
	for k in 4:
		var row := a >> (6 if k > 1 else 0) & 63
		var side := a >> (18 if k & 1 else 12) & 63
		if (row != m and row != NO_MATERIAL or side != m and side != NO_MATERIAL) \
				and _tile_beside(c, cov, sh, i + (dz if k > 1 else -dz) + (1 if k & 1 else -1), dy, sh[i] & 15 != 0) == m:
			out |= OWN_CORNERS << k
	return out


## The top material beside a top at padded cell `j` (see _around_tiles): its own when open
## above, the slope's over it, or for a `sloped` top the one under it it goes down to.
static func _tile_beside(c: PackedByteArray, cov: PackedByteArray, sh: PackedByteArray, j: int, dy: int,
		sloped: bool) -> int:
	if cov[c[j]]:
		if not cov[c[j + dy]]:
			return c[j] if c[j] < Mat.TILED else NO_MATERIAL
		if j + 2 * dy < c.size() and sh[j + dy] & 15 != 0 and not cov[c[j + 2 * dy]]:
			return c[j + dy]
	elif sloped and j - dy >= 0 and cov[c[j - dy]]:
		return c[j - dy]
	return NO_MATERIAL


## True when no neighbour's top material differs from material `m`, so the top has no
## transitions.
static func _plain_around(a: int, m: int) -> bool:
	for e in 4:
		var t := a >> (6 * e) & 63
		if t != NO_MATERIAL and t != m:
			return false
	return true


## The vertex colour's blue of the faces of a built cell (one the generator did not leave in
## place, WorldData.WILD): the build mode's cut of the floors hides them above it and keeps
## natural ground (world.gdshader, ChunkStreamer.build_cut). The shader takes the blue as
## the red for its colour. The faces of the ground are white or grey, a trunk's a little
## warm: their blue is never this low.
const BUILT_BLUE := 0.0
const BUILT_WHITE := Color(1, 1, BUILT_BLUE)
## A plain top's key (see _plain_rows) of a built cell: built and natural tops are never
## merged into one quad. Its wear step (WorldData.wear_step) is in the 4 bits under it from
## PLAIN_WEAR_SHIFT, the levels under those.
const PLAIN_BUILT := 1 << 29
const PLAIN_WEAR_SHIFT := 25
const PLAIN_LEVELS := (1 << 7) - 1


## Marks the colours of `buf` from vertex `from` on as a built cell's (their blue counted up from BUILT_BLUE instead of
## down from 1, see MeshFaces.shaded), their alpha its wear step `wear` (wear_alpha). Not `coded`: a trunk's, whose blue is
## the tone of its bark.
static func mark_built(buf: MeshBuffers, from: int, wear := 0, coded := true) -> void:
	buf.mark_built(from, wear_alpha(wear), coded)


## The vertex alpha of a built cell's faces at wear step `wear` (WorldData.wear_step):
## 1 new, down in 16ths to 0.5 fully worn (world.gdshader reads it on built faces only).
static func wear_alpha(wear: int) -> float:
	return 1.0 - wear / 16.0


## The vertex colour of a cracked built cell's faces, `v` its crack (a value of WorldData.cracks).
static func cracked_color(v: int) -> Color:
	return Color(1, CRACKED_GREEN[WorldData.crack_step_of(v) - 1], 1)


## Draws the plain tops (sorted keys from build_chunk: level, top material or water depth, z
## and x in the chunk) as one quad per row of neighbours with the same tile, up to
## `runs` quads from key `from` on; returns the key to go on from. The shaders texture
## tops by their world position, so a long quad looks the same as the cells it covers. A cell with a corner that
## `shift` moves (GroundShift) is a quad of its own: a long one cannot bend with the cells beside it.
static func _plain_rows(buf: MeshBuffers, keys: PackedInt32Array, x0: int, z0: int, water := false, from := 0,
		runs := 1 << 30, shift := PackedByteArray()) -> int:
	var corners: Array = face_table()[FACE_TOP].corners
	var white := Color(1, 1, 1)
	var no_tiles := float(NO_TILES)
	var n := keys.size()
	var j := from
	while j < n and runs > 0:
		runs -= 1
		var first := keys[j]
		var end := j + 1
		var bends := not shift.is_empty()
		if not bends or not GroundShift.cell_moves(shift, first & 63, first >> 6 & 63):
			while end < n and keys[end] == first + (end - j) and (first & 63) + (end - j) < 64 \
					and not (bends and GroundShift.cell_moves(shift, (first & 63) + end - j, first >> 6 & 63)):
				end += 1
		var length := end - j
		var lx := first & 63
		var lz := first >> 6 & 63
		# The top's material, or the water's depth (plus SEA_TILE on the sea).
		var tile := first >> 12 & 63
		var sea := water and tile >= SEA_TILE
		if sea:
			tile -= SEA_TILE
		var y := first >> 18 & PLAIN_LEVELS
		var height := water_top(y) if water else 1.0
		var base := Vector3(x0 + lx, y, z0 + lz)
		var pts := []
		var uvs := []
		for v: Vector3 in corners:
			pts.append(base + Vector3(v.x * length, v.y * height, v.z))
			uvs.append(Vector2(v.x * length, v.z))
		var built := Color(BUILT_WHITE, wear_alpha(first >> PLAIN_WEAR_SHIFT & 15)) if first & PLAIN_BUILT else white
		buf.quad(pts, Vector3.UP, uvs, Water.water_color(tile - 1.0 + height, 1.0, 0.0, sea) if water
			else built,
			Vector2(0.0, tile) if water else Vector2(pack(tile * 3, 0, 0), no_tiles))
		j = end
	return j


## How the contact shadow goes round the corners of a top whose open cell is padded cell `a`, its edges `edges`
## (_top_edges): 3 bits a corner (NW lowest), 0 nothing of its own, 1 a cell standing at the corner alone (square), 2..4 a
## corner of shape 0..2 (CORNER_P) that is filled (walls on both sides), cut back (the end of a wall on one) or cut (a
## cell at the corner alone). See SHADE_SHAPE, shade_code.
static func _top_corners(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, a: int, dy: int, dz: int,
		edges: int) -> int:
	# A bit per CONTACT edge, at its place in the codes.
	var walls := edges & edges >> 1 & 0x55
	var out := 0
	# What stands at a corner alone.
	if walls & 0x11 == 0 and cov[c[a - 1 - dz]] and sh[a - 1 - dz] & 15 == 0:
		out |= _lone_corner(c, sh, cov, a, dz, a - 1, a - dz, 0)
	if walls & 0x41 == 0 and cov[c[a + 1 - dz]] and sh[a + 1 - dz] & 15 == 0:
		out |= _lone_corner(c, sh, cov, a, dz, a + 1, a - dz, 1) << 3
	if walls & 0x44 == 0 and cov[c[a + 1 + dz]] and sh[a + 1 + dz] & 15 == 0:
		out |= _lone_corner(c, sh, cov, a, dz, a + 1, a + dz, 2) << 6
	if walls & 0x14 == 0 and cov[c[a - 1 + dz]] and sh[a - 1 + dz] & 15 == 0:
		out |= _lone_corner(c, sh, cov, a, dz, a - 1, a + dz, 3) << 9
	if walls == 0 or sh[a] | sh[a - 1] | sh[a + 1] | sh[a - dz] | sh[a + dz] < 16:
		return out
	# The cut and the filled corners of the walls.
	for k in 4:
		var by_x := walls & (0x40 if k == 1 or k == 2 else 0x10) != 0
		var by_z := walls & (4 if k >= 2 else 1) != 0
		if by_x and by_z:
			if sh[a] & 16 << k:
				out |= 2 + _diag_shape(c, sh, cov, a, dz, k, _fill_shape(c, cov, a, dy, k)) << 3 * k
		elif by_x:
			out |= _cut_code(c, sh, cov, a + 1 if k == 1 or k == 2 else a - 1, dz, k ^ 1) << 3 * k
		elif by_z:
			out |= _cut_code(c, sh, cov, a + dz if k >= 2 else a - dz, dz, 3 - k) << 3 * k
	return out


## The code (_top_corners) of the covering cell that stands beyond corner k of cell `a` alone, 0 where it casts nothing.
static func _lone_corner(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, a: int, dz: int, x: int, z: int,
		k: int) -> int:
	return maxi(1, _cut_code(c, sh, cov, x + z - a, dz, (k + 2) & 3)) if _at_corner(c, sh, cov, a, x, z, k) else 0


## Whether a cell stands beyond corner k of cell `a` with no wall along its sides there (`x`, `z` the cells beside it): it
## stands alone or its wall ends there. Not between two slopes that come up to it: their sides cast nothing.
static func _at_corner(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, a: int, x: int, z: int, k: int) -> bool:
	var o := x + z - a
	return cov[c[o]] and sh[o] & 15 == 0 \
		and (not cov[c[x]] or not cov[c[z]] or sh[x] & 1 << (k ^ 1) != 0 and sh[z] & 1 << (3 - k) != 0)


## The built ramps beside the open cell `a` over a top whose triangular sides stand on it: CONTACT edges and, from bit 8,
## the corners (3 bits each, as _top_corners) by the low end of each: its shadow runs out with it.
static func _ramp_sides(forms: Dictionary, lean: PackedByteArray, a: int, dz: int) -> int:
	var edges := 0
	var corners := 0
	for e in 4:
		var n: int = a + (-dz if e == 0 else (dz if e == 1 else (-1 if e == 2 else 1)))
		if not forms.has(n):
			continue
		# The low corners of its side toward the top, and the top's corner by each.
		var side: int = SIDE_LOW[[4, 5, 0, 1][e]]
		var lows := lean[n] & side
		if lows != 0 and lows != side:
			edges |= CONTACT << 2 * e
			for k in 4:
				if lows & 1 << k:
					corners |= 1 << 3 * (3 - k if e < 2 else k ^ 1)
	return edges | corners << 8


## 2 + the corner shape of the cut at corner k of padded ground cell `n`, 0 where it is whole there.
static func _cut_code(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, n: int, dz: int, k: int) -> int:
	return 2 + _diag_shape(c, sh, cov, n, dz, k, Mat.corner_shape[c[n]]) if sh[n] & 16 << k else 0


## The contact shadow's code (SHADE_SHAPE) of corners `corners` (_top_corners), or -1 where they are of more than one
## shape: such a top is drawn in quarters, each by the shape of its own corner (quarter `q`).
static func shade_code(corners: int, q := -1) -> int:
	var bits := 0
	var shape := 0
	for k in 4:
		var code := corners >> 3 * k & 7
		if code == 0:
			continue
		bits |= 1 << k
		if q < 0:
			if shape != 0 and shape != code:
				return -1
			shape = code
		elif shape == 0 or k == q:
			shape = code
	return bits | maxi(shape - 1, 0) << SHADE_SHAPE


## The levels at which a slope of column `col` of the masks `whole` (Job.whole_cols, rows `sx` wide), low at the corners
## `low`, has a wall beside it: a whole cell on the level over it, or on its own beyond a low corner.
static func _wall_beside(whole: PackedInt64Array, col: int, sx: int, low: int) -> int:
	return (whole[col - 1] | whole[col + 1] | whole[col - sx] | whole[col + sx] \
		| whole[col - sx - 1] | whole[col - sx + 1] | whole[col + sx - 1] | whole[col + sx + 1]) >> 1 \
		| (whole[col - 1] if low & 9 else 0) | (whole[col + 1] if low & 6 else 0) \
		| (whole[col - sx] if low & 3 else 0) | (whole[col + sx] if low & 12 else 0) \
		| (whole[col - sx - 1] if low & 1 else 0) | (whole[col - sx + 1] if low & 2 else 0) \
		| (whole[col + sx + 1] if low & 4 else 0) | (whole[col + sx - 1] if low & 8 else 0)


## The contact shadow of the sloping top of padded cell `i` by the walls that rise beside it: its CONTACT edges and, from
## bit 8, its code (SHADE_SHAPE). By a low corner a wall stands on the top's own level, by a high one on the next; one
## that stands at the low end of a side only ends level with the slope's high side: its shadow runs out toward it.
static func _slope_shade(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dy: int, dz: int) -> int:
	# Per corner k: bit k a wall beside it E or W, bit 4 + k one N or S.
	var walls := 0
	var low := sh[i] & 15
	for k in 4:
		var l := i if low & 1 << k else i + dy
		var x := l + 1 if k == 1 or k == 2 else l - 1
		var z := l + dz if k >= 2 else l - dz
		if cov[c[x]] and sh[x] & 15 == 0:
			walls |= 1 << k
		if cov[c[z]] and sh[z] & 15 == 0:
			walls |= 16 << k
	var edges := (CONTACT << EDGE_N if walls & 0x30 else 0) | (CONTACT << EDGE_S if walls & 0xc0 else 0) \
		| (CONTACT << EDGE_W if walls & 9 else 0) | (CONTACT << EDGE_E if walls & 6 else 0)
	var bits := 0
	var shape := 0
	for k in 4:
		var by_x := walls & (6 if k == 1 or k == 2 else 9) != 0
		var by_z := walls & (0xc0 if k >= 2 else 0x30) != 0
		if by_x and by_z:
			if sh[i + dy] & 16 << k and not cov[c[i + dy]]:
				bits |= 1 << k
				shape = 1 + _diag_shape(c, sh, cov, i + dy, dz, k, _fill_shape(c, cov, i + dy, dy, k))
		elif by_x or by_z:
			if walls & (1 << k if by_x else 16 << k) == 0:
				bits |= 1 << k
		else:
			var l := i if low & 1 << k else i + dy
			var x := l + 1 if k == 1 or k == 2 else l - 1
			var z := l + dz if k >= 2 else l - dz
			if _at_corner(c, sh, cov, l, x, z, k):
				bits |= 1 << k
				shape = maxi(shape, _cut_code(c, sh, cov, x + z - l, dz, (k + 2) & 3) - 1)
	return edges | (bits | shape << SHADE_SHAPE) << 8


## Edge codes of the top of padded cell `i`: a wall rising from an edge (contact
## shadow) or open ground lower beside it (DARK: the shader draws a light rim where the
## wall below faces the camera and an outline where it faces away, see world.gdshader).
## `sea`: the top is at the sea's level, where the water beside stands flush with it
## (water_top), so no rim shows toward it: the sea's foam and surf outline it there.
## A curved slope rising beside (WorldData shapes) casts no contact shadow: it meets the
## top softly (the user's pick, 2026-12-18); only where its side toward the top is a whole wall (SIDE_LOW) it does.
## `over`: something may rise beside it (_risen).
static func _top_edges(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dy: int, dz: int,
		sea := false, over := true) -> int:
	var edges := 0
	if not over:
		if not cov[c[i - dz]] and not (sea and c[i - dz] == WATER and c[i - dz + dy] == AIR):
			edges |= DARK << EDGE_N
		if not cov[c[i + dz]] and not (sea and c[i + dz] == WATER and c[i + dz + dy] == AIR):
			edges |= DARK << EDGE_S
		if not cov[c[i - 1]] and not (sea and c[i - 1] == WATER and c[i - 1 + dy] == AIR):
			edges |= DARK << EDGE_W
		if not cov[c[i + 1]] and not (sea and c[i + 1] == WATER and c[i + 1 + dy] == AIR):
			edges |= DARK << EDGE_E
		return edges
	if cov[c[i + dy - dz]]:
		edges |= CONTACT << EDGE_N if sh[i + dy - dz] & 12 == 0 else 0
	elif not cov[c[i - dz]] and not (sea and c[i - dz] == WATER and c[i - dz + dy] == AIR):
		edges |= DARK << EDGE_N
	if cov[c[i + dy + dz]]:
		edges |= CONTACT << EDGE_S if sh[i + dy + dz] & 3 == 0 else 0
	elif not cov[c[i + dz]] and not (sea and c[i + dz] == WATER and c[i + dz + dy] == AIR):
		edges |= DARK << EDGE_S
	if cov[c[i + dy - 1]]:
		edges |= CONTACT << EDGE_W if sh[i + dy - 1] & 6 == 0 else 0
	elif not cov[c[i - 1]] and not (sea and c[i - 1] == WATER and c[i - 1 + dy] == AIR):
		edges |= DARK << EDGE_W
	if cov[c[i + dy + 1]]:
		edges |= CONTACT << EDGE_E if sh[i + dy + 1] & 9 == 0 else 0
	elif not cov[c[i + 1]] and not (sea and c[i + 1] == WATER and c[i + 1 + dy] == AIR):
		edges |= DARK << EDGE_E
	return edges


## Half edges (bits, see HALF_CORNER) of the top of padded cell `i` where a filled corner of the open cell beside goes on
## at the same height, so the edge's line (DARK) must not show.
static func _covered_halves(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dz: int) -> int:
	# Mostly there are no corners around at all.
	if sh[i - dz] | sh[i + dz] | sh[i - 1] | sh[i + 1] < 16:
		return 0
	var halves := 0
	for h in 8:
		var e := h >> 1
		var n: int = i + (-dz if e == 0 else (dz if e == 1 else (-1 if e == 2 else 1)))
		if not cov[c[n]] and sh[n] >> 4 & 1 << HALF_CORNER[h]:
			halves |= 1 << h
	return halves


## Edge codes of quarter `q` of a top: its contact shadow is the whole top's, of the lines of the open edges it has those
## of its two outer half edges that show.
static func _quarter_edges(q: int, edges: int, halves: int) -> int:
	var out := edges & (edges & 0x55) * 3
	for h: int in QUARTER_HALVES[q]:
		if halves & (1 << h) == 0:
			out |= edges & (3 << (2 * (h >> 1)))
	return out


## The top of a cell drawn in quarters: cut corners leave their diagonal, half edges where the ground goes on lose their
## line, and corners of several shapes (`corners`, see _top_corners) cast their contact shadow each by its own. `own`: its
## OWN_CORNERS.
static func _top_pieces(buf: MeshBuffers, base: Vector3, m: int, cuts: int, edges: int, halves: int, around: float,
		shapes: int, corners: int, color: Color, own: int) -> void:
	for q in 4:
		var e := _quarter_edges(q, edges, halves)
		var cut := cuts & (1 << q) != 0
		var shape := shapes >> (2 * q) & 3
		var packed := Vector2(pack(m * 3, e, _diag(q, false, DARK, shape) if cut else own), around)
		_piece(buf, base, 1.0, q, OLD_CUT if cut else QUARTER, Vector3.UP,
			shaded(color, shade_code(corners, q)) if corners != 0 else color, packed, shape)


## Side `d` of a cell with cut corners: the half of a side by a cut corner is gone with
## the corner's triangle; the bottom in pieces.
static func _cut_side(buf: MeshBuffers, faces: Array, d: int, base: Vector3, cuts: int, color: Color, packed: Vector2,
		shapes := 0, inside := 0, wall := Vector2.ZERO) -> void:
	if d == FACE_BOTTOM:
		for q in 4:
			_piece(buf, base, 0.0, q, quarter_kind(cuts, q), Vector3.DOWN, color, packed, shapes >> (2 * q) & 3)
		return
	var ks: Array = SIDE_CORNERS[d]
	var along_z := d < 2
	var size := Vector3(1.0, 1.0, 0.5) if along_z else Vector3(0.5, 1.0, 1.0)
	# Halves of the side next to an uncut corner.
	for j in 2:
		if cuts & (1 << ks[j]) != 0:
			continue
		var offset := Vector3(0.0, 0.0, 0.5 * j) if along_z else Vector3(0.5 * j, 0.0, 0.0)
		var k: int = ks[1 - j]
		if inside & (1 << j) != 0 and cuts & (1 << k) != 0:
			# A step of a diagonal cliff: this half lies between the ground of the cell and
			# the ground filling the corner of the open cell beside (`inside`, see
			# _filled_halves), and ends where the wall of cut corner k meets the wall of
			# that fill. Those walls stand EPS inside the ground, so the half's end stands
			# out past them, a sliver 2 EPS wide; drawn as a side it showed as a line of
			# pixels down the cliff that came and went as the camera turned. It is drawn
			# as the wall (its normal and its tile, `wall`), so the sliver shows the wall's
			# pixels; left out, the ground at the cliff's foot showed a hole there.
			var o: Vector2i = CORNER_DIRS[k]
			var face: Dictionary = faces[d]
			_add(buf, {"corners": face.corners, "normal": Vector3(o.x, 0.0, o.y).normalized()}, d, base, size, offset,
				Color(1, 1, 1), wall)
		else:
			_add(buf, faces[d], d, base, size, offset, color, packed)


## Halves of side `d` of a cell (bit j: the half next to its corner SIDE_CORNERS[d][j])
## that the ground filling a corner of open padded cell `n` beside it covers (see
## _fill_faces).
static func _filled_halves(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, n: int, d: int) -> int:
	if cov[c[n]] or sh[n] < 16:
		return 0
	var fills := sh[n] >> 4
	var ks: Array = SIDE_CORNERS[d]
	var out := 0
	for j in 2:
		var k: int = ks[j]
		if fills & (1 << (k ^ 1 if d < 2 else 3 - k)):
			out |= 1 << j
	return out


## Whether the ground under a cut corner k of the cell above padded cell `i` is a ledge of its own amid a cliff, a few
## texels wide: on neither side the ground goes on level with it (it is open there, or a slope goes down).
static func _ledge(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dz: int, k: int) -> bool:
	var o: Vector2i = CORNER_DIRS[k]
	var x := i + o.x
	var z := i + o.y * dz
	return (not cov[c[x]] or sh[x] & 17 << (k ^ 1) != 0) and (not cov[c[z]] or sh[z] & 17 << (3 - k) != 0)


## The bottom edge's code of a diagonal wall across corner k standing on padded cell `under`: a contact shadow on level
## ground, an outline over open air, none where a slope goes on down under it or the wall itself does (the cell under
## is cut at that corner too).
static func _foot(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, under: int, k: int) -> int:
	if not cov[c[under]]:
		return DARK << EDGE_S
	return CONTACT << EDGE_S if sh[under] & (15 | 16 << k) == 0 else 0


## Diagonal walls of the cut corners of padded cell `i`, and water standing in them
## where the cell is beside water.
static func _cut_walls(w: WorldData, buf: MeshBuffers, water, c: PackedByteArray, sh: PackedByteArray,
		cov: PackedByteArray, i: int, dy: int, dz: int, base: Vector3, m: int, cuts: int, shapes: int) -> void:
	var white := Color(1, 1, 1)
	var no_tiles := float(NO_TILES)
	# Over a slope going on down under the cut (WorldData._update_deep) the wall reaches a
	# little into the ground below, so no crack shows between it and the slope.
	var skirt := CUT_SKIRT if sh[i - dy] & 15 != 0 and cov[c[i - dy]] else 0.0
	# A sloping top over it is cut along a straight line (Slopes.slope_faces): so are its own corners.
	if cov[c[i + dy]] and sh[i + dy] & 15 != 0 and not cov[c[i + 2 * dy]]:
		shapes = 0
	for k in 4:
		if cuts & (1 << k) == 0:
			continue
		var shape := shapes >> (2 * k) & 3
		var flag := SLOPE | (0 if cov[c[i + dy]] else OPEN_TOP)
		var foot := _foot(c, sh, cov, i - dy, k)
		_diag_wall(buf, base - Vector3(0.0, skirt, 0.0), k, true,
			shaded(white, FOOT_LEDGE) if foot == CONTACT << EDGE_S and _ledge(c, sh, cov, i - dy, dz, k) else white,
			Vector2(pack(m * 3 + 1, foot, flag), no_tiles), shape, _shape_below(c, sh, cov, i, dy, dz, k, shape))
	Water.cut_water(w, water, c, i, dy, base, cuts, shapes)


## Ground filling the corners of open padded cell `i`: a diagonal wall, and its top
## where nothing lies on it. `open`: the cells without the wood that draws itself (Job.open), for the shadow on that top.
static func _fill_faces(buf: MeshBuffers, c: PackedByteArray, open: PackedByteArray, sh: PackedByteArray,
		cov: PackedByteArray, i: int, dy: int, dz: int, base: Vector3) -> void:
	var white := Color(1, 1, 1)
	var no_tiles := float(NO_TILES)
	var fills := sh[i] >> 4
	for k in 4:
		if fills & (1 << k) == 0:
			continue
		var o: Vector2i = CORNER_DIRS[k]
		var mf := c[i + o.x]
		var open_top: bool = not cov[c[i + dy]] and sh[i + dy] >> 4 & (1 << k) == 0
		var shape := _diag_shape(c, sh, cov, i, dz, k, _fill_shape(c, cov, i, dy, k))
		var foot := _foot(c, sh, cov, i - dy, k) if cov[c[i - dy]] else 0
		_diag_wall(buf, base, k, false, white, Vector2(pack(mf * 3 + 1, foot, SLOPE | (OPEN_TOP if open_top else 0)), no_tiles),
			shape, _shape_below(c, sh, cov, i, dy, dz, k, shape))
		# Where a slope above goes on down into a cell beside, the half of its side by the corner stands out over it.
		if sh[i + o.x] & 15 != 0:
			_add(buf, face_table()[0 if o.x > 0 else 1], 0 if o.x > 0 else 1, base, Vector3(1.0, 1.0, 0.5),
				Vector3(0.0, 0.0, 0.5 if o.y > 0 else 0.0), white, Vector2(pack(mf * 3 + 1, 0, 0), no_tiles))
		if sh[i + o.y * dz] & 15 != 0:
			_add(buf, face_table()[4 if o.y > 0 else 5], 4 if o.y > 0 else 5, base, Vector3(0.5, 1.0, 1.0),
				Vector3(0.5 if o.x > 0 else 0.0, 0.0, 0.0), white, Vector2(pack(mf * 3 + 1, 0, 0), no_tiles))
		# The top continues the ground around it: under a slope beside, the slope's.
		if cov[c[i + o.x + dy]]:
			mf = c[i + o.x + dy]
		if open_top:
			# The walls round it on the level above shade it; ground at the same height goes on.
			var edges := _top_edges(open, sh, cov, i, dy, dz)
			edges &= (edges & 0x55) * 3
			var corners := _top_corners(open, sh, cov, i + dy, dy, dz, edges)
			# Open across its diagonal: a rim or an outline by the view, but for a ledge of a few texels in the corner of
			# what goes up on both sides.
			var flag := _diag(k, true, 0 if cov[c[i + o.x + dy]] and cov[c[i + o.y * dz + dy]] else DARK, shape)
			_piece(buf, base, 1.0, k, CORNER, Vector3.UP, shaded(white, shade_code(corners, k)),
				Vector2(pack(mf * 3, edges, flag), no_tiles), shape)


## Corner shape `shape` of the cut (ground cell) or fill (open cell) at
## corner k of padded cell `i`, or 0 (straight) where the diagonal goes on into a cell
## beside it: a cut beside a fill, a fill beside a cut. A diagonal wall so runs straight
## from cell to cell instead of bulging at each cut and sinking at each fill; the
## material's rounding stays where the outline turns (the ends of a wall).
static func _diag_shape(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dz: int, k: int,
		shape: int) -> int:
	if shape == 0:
		return 0
	var bit := 16 << ((k + 2) & 3)
	var o: Vector2i = CORNER_DIRS[k]
	var x := i + o.x
	var z := i + o.y * dz
	if sh[x] & bit and cov[c[x]] != cov[c[i]] or sh[z] & bit and cov[c[z]] != cov[c[i]]:
		return 0
	return shape


## The corner shape of the diagonal wall that the one across corner k of padded cell `i` (a cut, or a fill of an open
## cell) stands on, its own `shape` where none goes on below: the foot of the wall goes along that curve (_diag_wall).
static func _shape_below(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dy: int, dz: int,
		k: int, shape: int) -> int:
	var n := i - dy
	if sh[n] & 16 << k == 0 or cov[c[n]] != cov[c[i]]:
		return shape
	return _diag_shape(c, sh, cov, n, dz, k, Mat.corner_shape[c[n]] if cov[c[n]] else _fill_shape(c, cov, n, dy, k))


## The corner shapes (see _diag_shape) of the corners `corners` of padded cell `i` of
## corner shape `shape`, 2 bits a corner (NW lowest).
static func _diag_shapes(c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dz: int,
		corners: int, shape: int) -> int:
	var out := 0
	for k in 4:
		if corners & (1 << k):
			out |= _diag_shape(c, sh, cov, i, dz, k, shape) << (2 * k)
	return out


## Corner shape of the ground filling corner k of open padded cell `i`: that of the
## material its top is drawn with (see _fill_faces), which the shader rounds its edge by.
static func _fill_shape(c: PackedByteArray, cov: PackedByteArray, i: int, dy: int, k: int) -> int:
	var o: Vector2i = CORNER_DIRS[k]
	var mf := c[i + o.x + dy] if cov[c[i + o.x + dy]] else c[i + o.x]
	return Mat.corner_shape[mf]


## Tops of padded cell `i` under the cut corners of the cell above (of material `over`, the shapes of its cuts `shapes`,
## 2 bits a corner): the ground beside goes on into them, and a wall above (not a slope) shades their diagonal. A ledge
## (_ledge) has no lines along its edges: with them its few texels were nothing but outline.
static func _exposed_tops(buf: MeshBuffers, c: PackedByteArray, sh: PackedByteArray, cov: PackedByteArray, i: int, dz: int,
		base: Vector3, m: int, exposed: int, edges: int, halves: int, under_wall: bool, over: int, shapes: int) -> void:
	for k in 4:
		if exposed & (1 << k) != 0:
			_piece(buf, base, 1.0, k, CORNER, Vector3.UP,
				shaded(Color(1, 1, 1), (shapes >> 2 * k & 3) + 1 << SHADE_SHAPE if under_wall else 0),
				_exposed_tile(c, cov, i, dz, m, k, 0 if under_wall and _ledge(c, sh, cov, i, dz, k) else edges, halves,
					under_wall, over))


## The packed tile of the top of padded cell `i` under cut corner k of the cell above
## (see _exposed_tops).
static func _exposed_tile(c: PackedByteArray, cov: PackedByteArray, i: int, dz: int, m: int, k: int, edges: int,
		halves: int, under_wall: bool, over: int) -> Vector2:
	var o: Vector2i = CORNER_DIRS[k]
	var me := c[i + o.x]
	if not cov[me]:
		me = c[i + o.y * dz]
	if not cov[me]:
		me = m
	# Under a slope the corner lies at its foot: the slope's ground goes on into it
	# when it grows over the ground beside (grass over sand), or a triangle of sand
	# shows amid the grass.
	if not under_wall and Mat.shader_bits[over] & Mat.PRIORITY_MASK > Mat.shader_bits[me] & Mat.PRIORITY_MASK:
		me = over
	var flag := _diag(k, true, CONTACT if under_wall else 0)
	return Vector2(pack(me * 3, _quarter_edges(k, edges & 0xaa & ~((edges & 0x55) << 1), halves), flag), float(NO_TILES))


## The colour of the caps: dark, a cross-section (world.gdshader). The blueprint's ghost
## blocks have white ones, their tops at the cut (PlanBlocks).
const CAP_SHADE := Color(0.4, 0.4, 0.4)
## How far under the cut the caps lie, in cells: a slope going down beside a cap meets
## it at its edge, and a cap at the very height pokes through the slope there in dark
## lines a pixel wide, along a diagonal corner most of all.
const CAP_SINK := 0.01


## Dark tops of solid cells on `level` that are covered by solid cells above:
## what you see in the cut when looking into a mountain. Cut and deep corners stay open, and
## fills sliced by the cut show as dark triangles. Rows of whole tops of the same
## material are merged. Covers the cells x0..x0+size, z0..z0+size (a chunk from the
## origin by default), so the game can rebuild the cap chunk by chunk. The caps sit
## CAP_SINK under the cells' tops. `built`: only under built cells (not WorldData.WILD), the
## build mode's cut of the floors, which leaves natural ground whole, and the natural ground
## that built cells above the cut covered (_uncovered); `shade` their colour.
static func build_cap(w: WorldData, level: int, x0 := 0, z0 := 0, size := WorldData.CHUNK, built := false,
		shade := CAP_SHADE) -> ArrayMesh:
	if level < 0 or level >= w.size_y - 1:
		return null
	w.refresh_shapes()
	if sea_level != w.sea_level:
		sea_level = w.sea_level
	var buf := MeshBuffers.new()
	var x1: int = x0 + size
	var z1: int = z0 + size
	var layer := WorldData.LAYER
	var row: int = level * layer
	var bit := 1 << level
	var both := bit | bit << 1
	var dark := shade
	var no_tiles := float(NO_TILES)
	var corners: Array = face_table()[FACE_TOP].corners
	var cells := PackedByteArray()
	var shapes := PackedByteArray()
	for z in range(z0, z1):
		# A run of whole tops waiting to be drawn: first x and tile (-1 for none).
		var run_x := 0
		var run_tile := -1
		for x in range(x0, x1 + 1):
			var tile := -1
			var c: WorldData.Chunk = w.chunk_at(x, z) if x < x1 else null
			var i := 0
			var open := 0
			if c != null:
				var col := WorldData.col_of(x, z)
				i = row + col
				cells = c.cells
				shapes = c.shapes
				open = c.air[col] | c.water[col] | c.leaf[col]
				if open & both == 0 and (shapes[i] | shapes[i + layer]) < 16 and shapes[i] & 15 == 0 \
						and not (built and c.natural[i + layer] & WorldData.WILD != 0):
					tile = cells[i] * 3
			# (A run is marked by its tile: x may be negative.)
			# (Where the ground's outline is drawn smooth a cell is a quad of its own, as in _plain_rows.)
			var bends := run_tile >= 0 and tile == run_tile and (GroundShift.moves(x, z) or GroundShift.moves(x - 1, z))
			if run_tile >= 0 and (tile != run_tile or bends):
				var base := Vector3(run_x, level - CAP_SINK, z)
				var pts := []
				var uvs := []
				for v: Vector3 in corners:
					pts.append(base + Vector3(v.x * (x - run_x), v.y, v.z))
					uvs.append(Vector2(v.x * (x - run_x), v.z))
				buf.quad(pts, Vector3.UP, uvs, dark, Vector2(pack(run_tile, 0, 0), no_tiles))
				run_tile = -1
			if tile >= 0:
				if run_tile < 0:
					run_x = x
					run_tile = tile
				continue
			run_tile = -1
			# Built cells are whole cubes: their cuts and fills are natural ground's.
			if c == null or built:
				continue
			var base := Vector3(x, level - CAP_SINK, z)
			var packed := Vector2(pack(cells[i] * 3, 0, 0), no_tiles)
			if open & both == 0:
				var cuts: int = (shapes[i] | shapes[i + layer]) >> 4
				# A sloping top under the cap's height: no cap, or it shows over the
				# slope as dark triangles.
				if shapes[i] & 15 != 0:
					continue
				for q in 4:
					_piece(buf, base, 1.0, q, quarter_kind(cuts, q), Vector3.UP, dark, packed,
						_cap_shape(w, x, level, z, q, Mat.corner_shape[cells[i]]) if cuts & (1 << q) else 0)
			elif open & bit and shapes[i] >= 16 and cells[i] != LEAVES:
				var fills: int = shapes[i] >> 4
				if open & bit << 1:
					# Open above: only where the same corner is filled there too.
					fills &= shapes[i + layer] >> 4 if cells[i + layer] != LEAVES else 0
				for k in 4:
					if fills & (1 << k):
						var o: Vector2i = CORNER_DIRS[k]
						var mf: int = w.get_cell(x + o.x, level, z)
						# Rounded as the wall under it (_fill_shape), or a slit is left between them.
						var over: int = w.get_cell(x + o.x, level + 1, z)
						_piece(buf, base, 1.0, k, CORNER, Vector3.UP, dark, Vector2(pack(mf * 3, 0, 0), no_tiles),
							_cap_shape(w, x, level, z, k, Mat.corner_shape[over if _covers(over) else mf]))
	if built:
		_uncovered(buf, w, level, x0, z0, size, dark)
	return null if buf.is_empty() else buf.to_mesh(CELL)


## The sides of a cell as DIRS: east, west, south, north.
const SIDE_DIRS := [0, 1, 4, 5]


## The faces of natural ground that built cells left out by the build mode's cut of the
## floors at `level` uncover, dark as the caps (the user's ask, 2026-11-27: no hole where a
## building stood): the tops of natural cells over the cut under such a built cell, and
## their sides toward one beside them. The mesher leaves out a face between two solid
## cells, so without these the ground under a floor laid on it or in it showed the sky.
## Whole natural cubes only, CAP_SINK inside them; the cells x0..x0+size, z0..z0+size.
static func _uncovered(buf: MeshBuffers, w: WorldData, level: int, x0: int, z0: int, size: int, shade: Color) -> void:
	# The built cells over the cut by column, of the chunk and a ring of columns round it.
	var over: int = w.all_bits & ~((1 << (level + 1)) - 1)
	var span := size + 2
	var gone := PackedInt64Array()
	gone.resize(span * span)
	var any := false
	for dz in span:
		for dx in span:
			var c: WorldData.Chunk = w.chunk_at(x0 - 1 + dx, z0 - 1 + dz)
			if c != null:
				var col := WorldData.col_of(x0 - 1 + dx, z0 - 1 + dz)
				var built: int = ~(c.air[col] | c.water[col] | c.leaf[col] | c.wild[col]) & over
				gone[dz * span + dx] = built
				any = any or built != 0
	if not any:
		return
	var faces: Array = face_table()
	var no_tiles := float(NO_TILES)
	# The column beside, as SIDE_DIRS; the fifth way is the top.
	var steps := [1, -1, span, -span]
	for z in range(z0, z0 + size):
		for x in range(x0, x0 + size):
			var at := (z - z0 + 1) * span + x - x0 + 1
			var c: WorldData.Chunk = w.chunk_at(x, z)
			if c == null:
				continue
			var col := WorldData.col_of(x, z)
			# Trunks are drawn as trunks (TrunkMesher), not cubes.
			var ground: int = ~(c.air[col] | c.water[col] | c.leaf[col] | c.logs[col]) & c.wild[col] & over
			if ground == 0:
				continue
			for k in 5:
				var y := level + 1
				var open: int = (ground & (gone[at] >> 1 if k == 4 else gone[at + steps[k]])) >> y
				while open != 0:
					var i := y * WorldData.LAYER + col
					if open & 1 and c.shapes[i] == 0:
						var tile: int = c.cells[i] * 3
						if k == 4:
							_add(buf, faces[FACE_TOP], FACE_TOP, Vector3(x, y - CAP_SINK, z), Vector3.ONE,
								Vector3.ZERO, shade, Vector2(pack(tile, 0, 0), no_tiles))
						else:
							var d: int = SIDE_DIRS[k]
							var n: Vector3 = faces[d].normal
							_add(buf, faces[d], d, Vector3(x, y, z) - n * CAP_SINK, Vector3.ONE, Vector3.ZERO,
								shade, Vector2(pack(tile + 1, 0, 0), no_tiles))
					open >>= 1
					y += 1


## The corner shape of a cap's cut or filled corner k at (x, level, z) as the cells are
## drawn (see _diag_shape): straight where a cell beside has the corner that goes on with
## the diagonal.
static func _cap_shape(w: WorldData, x: int, level: int, z: int, k: int, shape: int) -> int:
	var bit := 16 << ((k + 2) & 3)
	var o: Vector2i = CORNER_DIRS[k]
	if shape == 0 or w.shape_now(x + o.x, level, z) & bit or w.shape_now(x, level, z + o.y) & bit:
		return 0
	return shape


## Which of the stone tops beside (x, y, z) had their moss picked too: bits N, S, W, E
## (1, 2, 4, 8), for the ragged edge of the moss left along the others (world.gdshader).
static func _picked_around(w: WorldData, x: int, y: int, z: int) -> int:
	var out := 0
	var k := 0
	for o: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var nx := x + o.x
		var nz := z + o.y
		if w.turf.get(WorldData.chunk_key(nx, nz), {}).get(Vector3i(nx, y, nz), null) == "":
			out |= 1 << k
		k += 1
	return out


## Adds the whole face `d` of the cell at `base`.
## Mask (1 << d) of the sides d of cell x, y, z where a tree's trunk stands beside it: a
## trunk is thinner than its cell, so the side of a slope against it shows (left out, it was
## a hole in the hillside round every trunk on a slope, 2026-12-02).
static func _trunk_sides(w: WorldData, nb: PackedByteArray, x: int, y: int, z: int) -> int:
	var sides := 0
	for d in [0, 1, 4, 5]:
		if nb[d] == Mat.LOG:
			var o: Vector3i = DIRS[d]
			if Trunks.trunk_at(w, x + o.x, y + o.y, z + o.z):
				sides |= 1 << d
	return sides


static func _add_cell_face(buf: MeshBuffers, d: int, base: Vector3, color: Color, packed: Vector2) -> void:
	if _cell_faces.is_empty():
		var faces := face_table()
		for k in 6:
			var uvs := []
			for v in faces[k].corners:
				uvs.append(face_uv(k, v))
			_cell_faces.append([faces[k].corners, uvs, faces[k].normal])
	var f: Array = _cell_faces[d]
	var corners: Array = f[0]
	var uvs: Array = f[1]
	buf.quad4(base + corners[0], base + corners[1], base + corners[2], base + corners[3], f[2], uvs[0], uvs[1],
		uvs[2], uvs[3], color, packed)
