extends RefCounted
## World grid: x and z are horizontal, y is the level. A cell is CELL world units on
## each side, 8 px on screen. The world has no edge: it is kept in chunks of CHUNK by
## CHUNK columns, made by the generator as the player comes near and dropped again far
## away unless the player changed them (see WorldGen). Where no chunk is kept, every
## cell reads as air and nothing walks. One byte per cell, plus flags for what the
## generator made: natural ground lies as slopes and turns its corners diagonally.
## Those shapes follow from the cells around and are kept per cell (see update_shapes).
## Per column, bit masks of the materials let a whole column be tested at once, which
## keeps shapes and meshes fast on a fine grid.
## This script keeps the cells and what stands and lies on them (chunks, trees, bushes,
## drops, turf, trails, blockers) and saves and restores a chunk; WorldData extends it with
## the shapes of natural ground and what a body meets.


const Mat := preload("res://src/shared/content/materials.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Items := preload("res://src/shared/content/items.gd")
const Content := preload("res://src/shared/content/content.gd")
## Size of a cell in world units; a world unit is 16 px on screen.
const CELL := 0.5
## The trees' looks a packed chunk's trees are grown at: a saved chunk of an earlier one
## grows its trees of the species drawn as pictures since a later one again (WorldGen,
## Growth.outgrown, regrow). One up with each group of species brought to pictures, whose
## look.yaml then says `since` (TreeLooks): 1 the broadleaf trees, 2 the conifers, 3 the
## willow and the palms, 4 every species' crown cells and trunks fitted to its 3D looks and
## grown its own height (tools/tree_fit.gd, Growth.own_scale), 5 every tree turned any of
## TreeLooks.TURNS ways (Growth.turn_of), 6 every species grown anew (tools/art/trees/src/grow.py).
const TREE_LOOKS := 6
## Chunk size in cells: the unit the world is generated, kept, meshed and streamed in.
const CHUNK := 16
const SHIFT := 4
const MASK := CHUNK - 1
## Columns in a chunk: a level of a chunk is this many cells.
const LAYER := CHUNK * CHUNK
## log2 of LAYER: the level `y` of a cell's index is `y << LAYER_SHIFT`, then the column `(z & MASK) << SHIFT | (x & MASK)`.
const LAYER_SHIFT := SHIFT * 2
## Level of a single-bit mask, by the bit's remainder modulo 67 (distinct for 2^0..2^63).
static var _bit_levels := _levels_by_bit()
## A column's biome not known (Biomes.NONE; world/ loads no content but materials and
## trees, so the number is kept here too).
const NO_BIOME := 255
## Open water lies this far up its top cell (4 px under the ground beside it), but in
## the sea's top level (sea_level) it fills the cell, flush with a beach at the sea's
## level (see water_top). Ice fills the cell to the top.
const WATER_TOP := 0.5

var size_y: int
## The top cell of the sea, about five twelfths of the way up (12 of 40, 20 of 48).
var sea_level := 12
## Levels above the sea from which snow lies all year, on the high mountains (see
## peak_snow); the world shader draws it from the same line (`snow_line`).
const SNOW_LINE := 18

## In winter water freezes and is walked on like ground; otherwise it is waded and
## swum through. True once all of it is ice (Clock.ice() from ICE_WHOLE).
var water_frozen := false
## How far the freezing has come while the water is not all ice yet, 0..1 (Clock sets it
## from Clock.ice() / ICE_WHOLE): the ice creeps out from the shallows towards the deep
## and comes in patches on deep water (ice_margin); 0 none, 1 all (water_frozen).
var ice_spread := 0.0
## Clock.ice() from which all the water is ice.
const ICE_WHOLE := 0.8
## The depth of water (cells) the ice from the shore has reached when all is frozen.
const ICE_REACH := 9.0
## How fast the patches of ice on deep water spread with ice_spread, and how sharp they are.
const ICE_SPOTS := Vector2(1.3, 4.0)
## How far (cells of depth) the edge of the ice from the shore wanders, by a noise of
## 3 cells, so it is not the shape of the shore's steps.
const ICE_RAG := 2.5
## The two sizes (cells) of the patch noise of the ice (ice_noise).
const ICE_LATTICE := Vector2i(10, 4)
## The ice at the edge of the freezing is thin (thin_ice): this far into it (ice_margin,
## cells of depth from the edge) it cracks under a body and gives way (Ice.step_thin).
## water.gdshader draws the same rim cracked (ICE_THIN): keep the two alike.
const ICE_THIN := 1.2
## Holes cut in the ice (Ice): column (Vector2i x, z) -> the day (Clock.now) it was cut
## while it is open, -1 once a crust has grown over it. An open hole is open water
## (frozen_at), in a frozen world. Saved with the world (Ice.to_saved, world.json
## `ice_holes`).
var ice_holes := {}
## Cracked built cells (Decay, building decay) by chunk: Vector2i(cx, cz) -> {Vector3i:
## the material that cracked (-1 not known: a save's, a server's copy) in the low 16 bits and
## the crack's step (1..CRACK_STEPS, the number of cracks drawn) from bit 16 (crack, crack_material,
## crack_step)}. A cell set anew (set_cell) is whole. The server's Decay writes them; a
## client's copy over a socket takes them by Protocol.CRACKS; the mesher draws them
## (ChunkMesher.cracked_color).
var cracks := {}
## The steps of a crack before the cell falls (decision 3А of 2026-12-22: one hairline crack,
## then two, then three).
const CRACK_STEPS := 3
## The game day each built cell was set, by chunk: Vector2i(cx, cz) -> {Vector3i: the day
## (Clock.day)}, for the marks of wear that grow with a block's age (wear_step). Only cells of a
## material that decays or wears (Mat.ages), set while `build_day` is known (the session's
## clock day, the client's copy's); a cell set anew takes the day of now, one changed to
## something else loses it. Saved with the decay (Decay.to_dict "built"), sent with a chunk's
## cracks (Protocol.CRACKS).
var built := {}
## The game day of now for the cells set (`built`), -1 not known: no day is kept.
var build_day := -1
## The rare phenomena that run and bring plants (the steppe in bloom), as places in Phenomena.ALL (Calendar.planted):
## their plants grow among the others (Grass._bloom). Replaced whole at a change, never written to.
var phenomena := PackedInt32Array()
## The game days a block takes to be fully worn (decision 2В), its wear in WEAR_STEPS steps
## (the mesher draws a step, so a chunk is drawn again only when a step goes by).
const WEAR_DAYS := 60.0
const WEAR_STEPS := 8
## The wear step of a built cell whose day is not known (an old save's, decision 4А: slightly worn).
const OLD_WEAR := 2
## The chunks kept, by Vector2i(cx, cz) (chunk cx holds the columns cx * CHUNK and on).
var chunks := {}
## WILD for every cell the generator left in place, SHEER besides on loose ground that
## keeps a sheer wall instead of a slope. Any edit clears the flags, so placed blocks
## always stay whole cubes and dug spaces keep square corners.
const WILD := 1
const SHEER := 2
## On a water cell: the murky water of a swamp, and the murkier water of a bog, which
## is waded slower (see Body); both lie like water in every other way.
const BOG := 4
const SWAMP := 8
## On a water cell: the water of the sea, where the plankton glows on warm nights
## (water.gdshader).
const SEA_WATER := 16
## On a water cell: the water of a river (or a canyon's floor), a shade apart from a
## lake's and the sea's (RoofMap.water_tint).
const RIVER_WATER := 32
## The flags above that say whose water a cell is (water_kind). A dug cell water runs into takes those of the
## water it came from (ActionsDig._flood); a lake's and a poured pond's water has none.
const WATER_KINDS := BOG | SWAMP | SEA_WATER | RIVER_WATER

## The forms of built blocks that are not whole cubes (the build mode's slopes and
## stairs, thread «Сделать отдельный режим строительства»), by cell: FORM_* in bits 0..1
## and 4 (form_kind), the side the block rises toward (0 north -z, 1 east +x, 2 south +z,
## 3 west -x) in bits 2..3. A cube has no entry; any change of the cell (set_cell) makes it a cube
## again. Kept by chunk in `form_chunks` too, so a dropped chunk forgets its own.
var forms := {}
var form_chunks := {}
## A whole cube; a ramp rising toward its side (solid under the diagonal); the same
## upside down (solid over it: the underside of a roof); two steps rising toward it.
const FORM_CUBE := 0
const FORM_RAMP := 1
const FORM_UPPER := 2
const FORM_STAIRS := 3
## The quarter under a step of a band of stairs (Plans.BAND): the upper half of the half
## of the cell away from the side it faces, so the band's underside steps as its top does.
const FORM_NOTCH := 16
## The outer corner of a hipped roof (Plans.roof, backlog 2з item 6): a ramp rising toward two
## sides at once, the side it faces (bits 2..3) and the next one clockwise, so its top is
## two slopes meeting on the diagonal up to that corner: the hip line.
const FORM_HIP := FORM_NOTCH | FORM_RAMP


## The kind of form `f` (see forms): FORM_CUBE, FORM_RAMP, FORM_UPPER, FORM_STAIRS,
## FORM_NOTCH or FORM_HIP.
static func form_kind(f: int) -> int:
	return f & 3 | f & FORM_NOTCH

## Trees grown in the world: species (see Trees) by the trunk's column, Vector2i(x, z),
## and the trunks by chunk, so a dropped chunk forgets its trees without a search.
var trees := {}
var tree_chunks := {}
## Counts every change of the trees noted (one added or taken away, a chunk's forgotten): what
## keeps something worked out of the trees near (SunRays) looks at them again only when it moved.
var trees_changed := 0
## Bushes grown in the world: type (see Bushes) by the cell they stand in, and the
## cells with a bush by chunk (Vector2i), for the chunk that draws them.
var bushes := {}
var bush_chunks := {}
## What has been gathered from bushes this year, by the bush's cell: berries picked
## (true) and branches broken off (how many). Spring clears both (see Gathering, Chunk.
## spring); they are light marks (note_light): a chunk with only these is not kept, they
## wait in the light layer (nature) while it is away.
var bush_picked := {}
var bush_twigs := {}
## The spiders' webs torn, by the cell of the bush each is told by: the morning it was torn (Dew.morning; whole again on
## another). A light mark kept and cleared with the two above.
var web_torn := {}
## What has been gathered by hand from standing trees this year, by the trunk's column:
## branches broken off, seeds and fruit picked (how many). Spring clears them (see
## Gathering, Chunk.spring); light marks like the bushes' (note_light).
var tree_twigs := {}
var tree_seeds := {}
var tree_fruits := {}
## The pieces of wood lying in the woods (Growth.place_piece), by the column of their one
## log cell: which piece (Growth.PIECE_LOG, PIECE_FALLEN, PIECE_BROKEN). The generator lays
## them, the axe takes them (Felling.fell).
var tree_pieces := {}
## The stumps nature counts the warm days of (ActionsNature.sprout_stumps), by the column of
## the stump: the warm day (Clock.warm_days) it was first seen a stump. Saved with its tree.
var tree_cut := {}
## The trees grown from saplings (ActionsFarm.grow_tree), by the column of the trunk: the warm day (Clock.warm_days) each
## became a tree, by which it grows great in time (ActionsNature.grow_great); Growth.GREAT_AGE of a great tree, wherever
## it came from, and of its stump.
var tree_age := {}
## What grows on grass cells the player changed, by chunk (Vector2i) and then by cell:
## "" for grass cut short (its tall plants gone until spring, see Gathering.mow), or the
## id of the crop sown there (see Plants; Foliage draws it). Saved with the chunk.
var turf := {}
## The columns (Vector2i) whose grass is drawn low though nobody cut it (true), or not at all (false): round and under
## the stones of a server's peaceful circle (PeaceView), so they are seen in a meadow. Replaced whole, never written to:
## a snapshot shares it.
var low_grass := {}
## The beds (tilled ground, Mat.BED and Mat.BED_WET) by chunk (Vector2i) and then by
## the bed's cell: [crop, grown, wet_until]: the id of the crop growing on it (Plants of
## kind crop, "" for none), the days it has grown, and the time (Clock.now) until which
## it stays wet; a sapling's has a fourth, its tree species, and a crop of a quality
## other than the normal a fifth, the quality of its seed ("" in the fourth), and a
## fertilised one a sixth, how many times faster it grows (ActionsFarm.fed_of), and a bed
## of a giant crop a seventh, its part of the giant (giant_root), an eighth the share the birds pecked off
## (ActionsFarm.pecked_of) and a ninth the days its weeds have grown, 0 none (ActionsFarm.weeds_of), a tenth the harvests a
## lasting fertiliser has left (ActionsFarm.lasts_of) and an eleventh how many times longer it stays wet with pumice in it
## (ActionsFarm.keeps_of). Saved with the chunk; a bed dug or filled loses its record (set_cell).
var fields := {}
## A world laid out by hand can set what grows on its grass in place of the noises: a
## static func (x, z) -> one of Grass.GROW_* or 0 (the noises decide), see TestGround.
var grows := Callable()
## Things standing on cells that bodies do not pass (placed chests and stations, see
## Props): cell -> the box (AABB) the thing takes in it, in cell units from the cell's
## corner, or an Array of boxes for the steps of stairs (Placed.footprint); a box higher
## than 1 fills the same part of the cell over it too.
var blockers := {}
## Ladders set down (Placed): cell -> the ladder's turn (Placed.turn_facing: its back, the
## side it leans on, away from its front). Not solid: a body in a ladder's cell climbs
## (Body.climbing).
var ladders := {}
## Those of them that are ropes (Ropes): a body slides down them, faster than it climbs (Body).
var slides := {}
## Things lying on the ground (the logs, branches and seeds of a felled tree, what was
## thrown away, a sack left by a death), by chunk (Vector2i): [kind, position in world
## units, angle about y, data] each. `kind` is an item id (a bare name is a core item,
## see Items) or Items.SACK; `data` is how many items for an item ({"n", "worn", "q", "text"} for a
## worn tool or things of a quality other than the normal, see Inventory.drop_data), the stacks ([[id, count]...]) for a sack. A sack of a death
## has a fifth: the game day (Clock.now) it is gone (WorldActions.expire_sacks), and a
## sixth: who died there (Character.grave_of), for the cross set where it was
## (Placed.put_grave). A thing that lies its time (a fifth, not a sack: what nature dropped,
## a body, what a storm washed up; lies_light) is a light mark (note_light); a chunk with
## any other is kept as an edited one.
var drops := {}
## The chunks that may hold a thing lying with the day it goes (a fifth: a sack, a body,
## what nature dropped or the sea washed up), by key: put in as such a thing comes
## (add_drop, unpack_chunk, nature's marks back), taken out by the one who looks at them
## and finds none (ActionsGather.expire_sacks), so the look every 2 s is not over every
## thing lying in the world (2026-12-03 audit SIM-102).
var timed := {}
## Columns walked over in the snow: the time (Clock.now) a body last left each one,
## by Vector2i(x, z), so a trail is easier to walk (see Body). Not saved: snow
## covers trails within half a day anyway.
var trodden := {}
## Trails are forgotten once there are this many (the old ones first).
const TRAILS := 4096
## How worn the ground on top of each column walked over is, by chunk (Vector2i) and then
## by column (Vector2i(x, z)): [steps, when last walked (Clock.now), the id of the
## material it was before it became a path ("" while it is not one yet)]. The steps fade
## over days (ActionsDig.wear); a path nobody walks grows over (ActionsNature). Saved with
## the chunk, but only steps do not make a chunk an edited one: the path itself does.
var wear := {}
## Where a forest fire scorched the ground on top of a column (Wildfire), by chunk (Vector2i)
## and then by column (Vector2i(x, z)): [when it burnt (Clock.now), the id of the material
## it was]. It grows back into that its scorched material's `overgrow_days` later
## (ActionsNature.overgrow). Saved with the chunk.
var scorch := {}
## Things of one kind laid this close to a heap (world units) join it (see heap_drop).
const HEAP := 0.35

## Chunks the player changed since they were last saved (see note_edit, WorldGen.pack).
var unsaved := {}
## How many springs have begun since the world began (Clock.springs, set by the session):
## what was gathered (GATHERED) and grass cut short belong to the spring a chunk counts
## (Chunk.spring), and a chunk behind is cleared (spring_reset).
var spring := 0
## Nature's light layer (audit DATA-102): the light marks (note_light) of the chunks
## forgotten (WorldGen.forget) that the player never changed, by chunk key: {"drops": the
## things lying their time, "trees": {map name: [[trunk's column, value], …]}, "bushes":
## {map name: [[bush's cell, value], …]}, "spring": the spring of those records}. A chunk
## made again takes its marks back (put_light); the save keeps them (lights_to_list).
var nature := {}
## The per-tree and per-bush records of what was gathered this year, which spring clears.
const GATHERED_TREE := ["tree_twigs", "tree_seeds", "tree_fruits"]
const GATHERED_BUSH := ["bush_picked", "bush_twigs", "web_torn"]
## Per-cell records of the bushes (by the bush's cell, Vector3i), kept and saved with
## the chunk the bush stands in. Each name is a Dictionary var of this class.
const BUSH_MAPS := ["bushes", "bush_picked", "bush_twigs", "web_torn"]
## Per-tree records (by the trunk's column, Vector2i), kept and saved with the chunk of
## the trunk.
const TREE_MAPS := ["tree_twigs", "tree_seeds", "tree_fruits", "tree_pieces", "tree_cut", "tree_age"]

## What the bodies stand on of the snowdrifts (src/shared/world/drifts.gd): empty until a
## body first needs it. An edit marks the mounds of the chunks it may change stale
## (_drifts_stale); a chunk forgotten takes its mounds and grid along.
var drift_state := {}
## How far an edit may change the drifts round it, in columns (a mound looks this far
## round its middle for level ground).
const DRIFT_REACH := 12

## While the generator writes cells, edits are not tracked: it works out the shapes
## of each chunk itself once the chunks around are final (see WorldGen).
var track_edits := true
## Bits of all levels, and of the top level.
var all_bits: int
var top_bit: int
## Columns whose shapes are out of date: x0, z0, x1, z1 (ends exclusive), empty if x0 >= x1.
var _dirty := PackedInt32Array([0, 0, 0, 0])
## In a copy of a part of a world (WorldData.snapshot): the biomes of the chunks round the
## ones copied, by chunk key (Chunk.biome), for what looks farther than a chunk (the shore
## a water plant grows by, Grass.shore_biome).
var far_biome := {}
## The chunk looked up last, which the next lookup most often wants again.
var _last_key := Vector2i(1 << 30, 0)
var _last: Chunk


## The cells of a chunk, level by level: cell (lx, y, lz) of the chunk is index
## (y * CHUNK + lz) * CHUNK + lx, column lx + lz * CHUNK. Per column, bit masks with
## bit y for the cell on level y: air, water, leaves, logs, wild cells, and cells with
## a slope or with corners in `shapes`.
class Chunk extends RefCounted:
	var key: Vector2i
	var cells := PackedByteArray()
	var natural := PackedByteArray()
	## Shape of each cell, worked out from the cells and flags by update_shapes: the
	## corners of a sloping top that are low (bits 0..3, none for a whole cube; in the
	## covered cell under it, those where it goes on down into that cell), and the
	## corners cut off a ground cell or filled in an open one (bits 4..7). Corner k is
	## bit 1 << k.
	var shapes := PackedByteArray()
	var air := PackedInt64Array()
	var water := PackedInt64Array()
	var leaf := PackedInt64Array()
	var logs := PackedInt64Array()
	var wild := PackedInt64Array()
	var sloped := PackedInt64Array()
	var corner := PackedInt64Array()
	## The biome of each column (an index of Biomes, Biomes.NONE where it is not known:
	## a chunk of the test world, or one saved before biomes were kept), written by the
	## generator: what tints its ground and water and which plants grow on it.
	var biome := PackedByteArray()
	## How much of the snow lying all year over SNOW_LINE lies on each column, 0..255
	## (see peak_snow): by its climate, none where the land is as warm as a desert
	## (Biomes.SNOWLESS_FROM); 255 where it is not known (the test world, a chunk saved
	## before it was kept, till the generator lays it out again).
	var frost := PackedByteArray()
	## Changed by the player: kept when the player goes far away.
	var edited := false
	## Done by the generator: its later stages of the chunks around write nothing here
	## (see WorldGen).
	var final := false
	## The days out of winter of the clock (Clock.warm_days) it has grown for
	## (ActionsNature), -1 not known yet.
	var grown := -1
	## The spring (WorldData.spring) its records of what was gathered belong to.
	var spring := 0


## A world of `sy` levels. For tests and tools, `area` makes empty chunks over the
## columns 0..area.x, 0..area.y at once.
func _init(sy: int, area := Vector2i.ZERO) -> void:
	assert(sy <= 62, "a column's levels must fit in a 64-bit mask")
	size_y = sy
	sea_level = maxi(4, sy * 5 / 12)
	all_bits = (1 << sy) - 1
	top_bit = 1 << (sy - 1)
	for cz in ceili(area.y / float(CHUNK)):
		for cx in ceili(area.x / float(CHUNK)):
			add_chunk(Vector2i(cx, cz))


## The key of the chunk holding column (x, z).
static func chunk_key(x: int, z: int) -> Vector2i:
	return Vector2i(x >> SHIFT, z >> SHIFT)


## The chunk holding column (x, z), null when it is not kept.
func chunk_at(x: int, z: int) -> Chunk:
	var key := Vector2i(x >> SHIFT, z >> SHIFT)
	if key != _last_key:
		_last_key = key
		_last = chunks.get(key)
	return _last


## Index of column (x, z) in its chunk.
static func col_of(x: int, z: int) -> int:
	return ((z & MASK) << SHIFT) | (x & MASK)


## The biome of column x, z (an index of Biomes), NO_BIOME when its chunk is not kept
## or did not know it (see Chunk.biome).
func biome_at(x: int, z: int) -> int:
	var c: Chunk = chunk_at(x, z)
	if c == null:
		if far_biome.is_empty():
			return NO_BIOME
		var far: Variant = far_biome.get(Vector2i(x >> SHIFT, z >> SHIFT))
		return NO_BIOME if far == null else far[col_of(x, z)]
	return c.biome[col_of(x, z)]


## A new empty chunk (all air), replacing what was kept there.
func add_chunk(key: Vector2i) -> Chunk:
	var c := Chunk.new()
	c.key = key
	c.cells.resize(LAYER * size_y)
	c.natural.resize(LAYER * size_y)
	c.shapes.resize(LAYER * size_y)
	for a: PackedInt64Array in [c.air, c.water, c.leaf, c.logs, c.wild, c.sloped, c.corner]:
		a.resize(LAYER)
	c.air.fill(all_bits)
	c.biome.resize(LAYER)
	c.biome.fill(NO_BIOME)
	c.frost.resize(LAYER)
	c.frost.fill(255)
	c.spring = spring
	chunks[key] = c
	if key == _last_key:
		_last = c
	return c


## Takes chunk `c`, made apart (a generator's worker fills a new chunk in a world of its own,
## WorldGen.Away), in place of what was kept at its key.
func put_chunk(c: Chunk) -> void:
	c.spring = spring
	chunks[c.key] = c
	if c.key == _last_key:
		_last = c


## Lets go of chunk `key` alone (nothing was put on it yet) and gives it; null for none.
func take_chunk(key: Vector2i) -> Chunk:
	var c: Chunk = chunks.get(key)
	chunks.erase(key)
	if key == _last_key:
		_last = null
	return c


## Forgets a chunk with its trees and bushes.
func remove_chunk(key: Vector2i) -> void:
	chunks.erase(key)
	if key == _last_key:
		_last = null
	for cell: Vector3i in bush_chunks.get(key, {}):
		bushes.erase(cell)
		bush_picked.erase(cell)
		bush_twigs.erase(cell)
		web_torn.erase(cell)
	bush_chunks.erase(key)
	if tree_chunks.has(key):
		trees_changed += 1
	for t: Vector2i in tree_chunks.get(key, {}):
		trees.erase(t)
		tree_twigs.erase(t)
		tree_seeds.erase(t)
		tree_fruits.erase(t)
		tree_pieces.erase(t)
		tree_cut.erase(t)
		tree_age.erase(t)
	tree_chunks.erase(key)
	for cell: Vector3i in form_chunks.get(key, {}):
		forms.erase(cell)
	form_chunks.erase(key)
	drops.erase(key)
	timed.erase(key)
	turf.erase(key)
	wear.erase(key)
	scorch.erase(key)
	fields.erase(key)
	if not drift_state.is_empty():
		for part in ["mounds", "band_ends", "bands", "grids", "grid_parts", "stale", "grid_stale", "used"]:
			drift_state[part].erase(key)
	unsaved.erase(key)


func has_chunk(key: Vector2i) -> bool:
	return chunks.has(key)


## Level of the single bit set in `bit`.
static func level_of(bit: int) -> int:
	return _bit_levels[bit % 67]


static func _levels_by_bit() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(67)
	for k in 63:
		out[(1 << k) % 67] = k
	return out


## True when the cell is in a chunk that is kept, on a level of the world.
func in_bounds(x: int, y: int, z: int) -> bool:
	return y >= 0 and y < size_y and chunk_at(x, z) != null


## Cells below the world are bedrock; cells above it or where no chunk is kept are air.
func get_cell(x: int, y: int, z: int) -> int:
	if y < 0:
		return Mat.STONE
	if y >= size_y:
		return Mat.AIR
	var c := chunk_at(x, z)
	if c == null:
		return Mat.AIR
	return c.cells[(y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)]


func set_cell(x: int, y: int, z: int, m: int) -> void:
	if y < 0 or y >= size_y:
		return
	var c := chunk_at(x, z)
	if c == null or c.final and not track_edits:
		return
	var col := ((z & MASK) << SHIFT) | (x & MASK)
	var i := (y << LAYER_SHIFT) | col
	c.cells[i] = m
	c.natural[i] = 0
	var bit := 1 << y
	c.air[col] = c.air[col] & ~bit | (bit if m == Mat.AIR else 0)
	c.water[col] = c.water[col] & ~bit | (bit if m == Mat.WATER else 0)
	c.leaf[col] = c.leaf[col] & ~bit | (bit if m == Mat.LEAVES else 0)
	c.logs[col] = c.logs[col] & ~bit | (bit if m == Mat.LOG else 0)
	c.wild[col] &= ~bit
	if not cracks.is_empty() and cracks.has(c.key) and cracks[c.key].erase(Vector3i(x, y, z)) and cracks[c.key].is_empty():
		cracks.erase(c.key)
	if build_day >= 0 and track_edits and m < Mat.ages.size() and Mat.ages[m] != 0:
		if not built.has(c.key):
			built[c.key] = {}
		built[c.key][Vector3i(x, y, z)] = build_day
	elif not built.is_empty() and built.has(c.key) and built[c.key].erase(Vector3i(x, y, z)) and built[c.key].is_empty():
		built.erase(c.key)
	if not forms.is_empty() and forms.has(Vector3i(x, y, z)):
		_drop_form(c.key, Vector3i(x, y, z))
	if turf.has(c.key):
		turf[c.key].erase(Vector3i(x, y, z))
	if fields.has(c.key):
		fields[c.key].erase(Vector3i(x, y, z))
		if fields[c.key].is_empty():
			fields.erase(c.key)
	_touch(c, x, z)


## Puts leaves into the cells of air of column x, z at `levels` (a bit each): what set_cell does with each of them, at
## once. A cell of air has no crack, day, form, turf or bed to take away.
func fill_leaves(x: int, z: int, levels: int) -> void:
	var c := chunk_at(x, z)
	if c == null or c.final and not track_edits:
		return
	var col := ((z & MASK) << SHIFT) | (x & MASK)
	var free := levels & c.air[col]
	if free == 0:
		return
	c.air[col] ^= free
	c.leaf[col] |= free
	c.wild[col] &= ~free
	var cells := c.cells
	var natural := c.natural
	var y := level_of(free & -free)
	var i := (y << LAYER_SHIFT) | col
	free >>= y
	while free != 0:
		if free & 1:
			cells[i] = Mat.LEAVES
			natural[i] = 0
		free >>= 1
		i += LAYER
	_touch(c, x, z)


## Takes the leaves at `levels` (a bit each) out of column x, z, air in their place: what set_cell does with each of them, at
## once. Leaves have no crack, day, form, turf or bed to take away.
func drop_leaves(x: int, z: int, levels: int) -> void:
	var c := chunk_at(x, z)
	if c == null or c.final and not track_edits:
		return
	var col := ((z & MASK) << SHIFT) | (x & MASK)
	var going := levels & c.leaf[col]
	if going == 0:
		return
	c.leaf[col] ^= going
	c.air[col] |= going
	c.wild[col] &= ~going
	var cells := c.cells
	var natural := c.natural
	var y := level_of(going & -going)
	var i := (y << LAYER_SHIFT) | col
	going >>= y
	while going != 0:
		if going & 1:
			cells[i] = Mat.AIR
			natural[i] = 0
		going >>= 1
		i += LAYER
	_touch(c, x, z)


## Makes cell x, y, z of material `m` and keeps its shape: the grass cut off the top of
## natural ground leaves the slope it lay on. For loose ground into loose ground only
## (see Mat.can_slope); set_cell is for anything else.
func set_material(x: int, y: int, z: int, m: int) -> void:
	if y < 0 or y >= size_y:
		return
	var c := chunk_at(x, z)
	if c == null:
		return
	c.cells[(y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)] = m
	_touch(c, x, z)


## The form of the block in cell x, y, z (see forms), FORM_CUBE for a cube or no block.
func form_at(x: int, y: int, z: int) -> int:
	if forms.is_empty():
		return FORM_CUBE
	return forms.get(Vector3i(x, y, z), FORM_CUBE)


## Gives the block in cell x, y, z form `f` (see forms); only a block that hides what is
## behind it takes one.
func set_form(x: int, y: int, z: int, f: int) -> void:
	var c := chunk_at(x, z)
	if c == null or y < 0 or y >= size_y:
		return
	var cell := Vector3i(x, y, z)
	f &= 15 | FORM_NOTCH
	var m := get_cell(x, y, z)
	if form_kind(f) == FORM_CUBE or m == Mat.AIR or m == Mat.WATER or m == Mat.LEAVES:
		if forms.has(cell):
			_drop_form(c.key, cell)
			_touch(c, x, z)
		return
	forms[cell] = f
	if not form_chunks.has(c.key):
		form_chunks[c.key] = {}
	form_chunks[c.key][cell] = true
	_touch(c, x, z)


func _drop_form(key: Vector2i, cell: Vector3i) -> void:
	forms.erase(cell)
	var of: Dictionary = form_chunks.get(key, {})
	of.erase(cell)
	if of.is_empty():
		form_chunks.erase(key)


func set_natural(x: int, y: int, z: int, on: bool) -> void:
	if y < 0 or y >= size_y:
		return
	var c := chunk_at(x, z)
	if c == null:
		return
	var col := ((z & MASK) << SHIFT) | (x & MASK)
	c.natural[(y << LAYER_SHIFT) | col] = WILD if on else 0
	c.wild[col] = c.wild[col] & ~(1 << y) | ((1 << y) if on else 0)
	_touch(c, x, z)


func is_natural(x: int, y: int, z: int) -> bool:
	if y < 0 or y >= size_y:
		return false
	var c := chunk_at(x, z)
	return c != null and c.natural[(y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)] & WILD != 0


## True when cell x, y, z is the water of a bog (see BOG).
func is_bog(x: int, y: int, z: int) -> bool:
	return murk(x, y, z) == 2


## How murky the water of cell x, y, z is: 0 clear, 1 a swamp's, 2 a bog's (see BOG).
func murk(x: int, y: int, z: int) -> int:
	if y < 0 or y >= size_y:
		return 0
	var c := chunk_at(x, z)
	if c == null:
		return 0
	var n := c.natural[(y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)]
	return 2 if n & BOG else (1 if n & SWAMP else 0)


## How far up its cell open water stands when level `y` is the top of its water: to the
## top in the sea's level, so the sea lies flush with the sand at its level (thread «Сделать
## воду вровень с песком»), WATER_TOP elsewhere, so lakes and rivers keep a bank. By level
## rather than by SEA_WATER, so a river's mouth at the sea's level meets the sea without a
## step.
func water_top(y: int) -> float:
	return 1.0 if y == sea_level else WATER_TOP


## Whether the water cell x, y, z is the sea's (SEA_WATER).
func sea(x: int, y: int, z: int) -> bool:
	if y < 0 or y >= size_y:
		return false
	var c := chunk_at(x, z)
	if c == null:
		return false
	return c.natural[(y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)] & SEA_WATER != 0


## Whose water cell x, y, z is: its flags of WATER_KINDS, 0 for a lake's, a poured pond's and no water.
func water_kind(x: int, y: int, z: int) -> int:
	var c := chunk_at(x, z)
	if c == null or y < 0 or y >= size_y:
		return 0
	return c.natural[(y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)] & WATER_KINDS


## Makes water cell x, y, z, just set (set_cell), water of `kind` (flags of WATER_KINDS); nothing on any other cell.
func set_water_kind(x: int, y: int, z: int, kind: int) -> void:
	var c := chunk_at(x, z)
	if kind == 0 or c == null or get_cell(x, y, z) != Mat.WATER:
		return
	c.natural[(y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)] |= kind & WATER_KINDS


## The masks of column (x, z): air (all levels where no chunk is kept), water, leaves
## and logs.
func air_col(x: int, z: int) -> int:
	var c := chunk_at(x, z)
	return all_bits if c == null else c.air[((z & MASK) << SHIFT) | (x & MASK)]


func water_col(x: int, z: int) -> int:
	var c := chunk_at(x, z)
	return 0 if c == null else c.water[((z & MASK) << SHIFT) | (x & MASK)]


## Whether column (x, z) has water that lies open to a body whose feet are in level `feet` (open_water).
func water_open(x: int, z: int, feet: int) -> bool:
	return open_water(x, z, feet) >= 0


## The top level of the water of column (x, z) that lies open to a body whose feet are in level `feet`, -1 for none: air
## over it up to them, not the roof of a cave under the ground in front (the user's report 2026-11-20: the button drank
## "sea water" in a forest over a cave lake), and its bed no higher than their head. A lake over the tunnel they stand in is
## passed over (the user's report 2026-12-23: its water was drunk through the tunnel's roof), to a water lower down, a cave's.
func open_water(x: int, z: int, feet: int) -> int:
	var bits := water_col(x, z)
	while bits != 0:
		var top := top_level(bits)
		var bed := top_level(~bits & ((1 << top) - 1))
		if bed <= feet:
			for y in range(top + 1, maxi(top + 2, feet + 1)):
				if get_cell(x, y, z) != Mat.AIR:
					return -1
			return top
		bits &= (1 << bed) - 1
	return -1


## Whether a roof (Mat.is_roof: ground, a floor, no trunk or crown) stands over the feet of a body in column (x, z), in
## level `feet`, no higher than right over water level `top`: from a tunnel under a lake or beside it, and in a
## passage flooded to its ceiling, that water's surface is out of reach.
func roof_under_water(x: int, z: int, feet: int, top: int) -> bool:
	for y in range(feet + 1, top + 2):
		if Mat.is_roof(get_cell(x, y, z)):
			return true
	return false


## Whether fireflies fly over column (x, z) on a warm night: grass on top, a bush or a tree's crown over it; not
## over water, sand or stone (Effects._place_fireflies draws them there, an empty jar catches them there:
## WorldActions.fireflies_near).
func firefly_ground(x: int, z: int) -> bool:
	var y := surface_y(x, z)
	if y <= 0:
		return false
	return get_cell(x, y - 1, z) == Mat.GRASS or bushes.has(Vector3i(x, y, z)) or leaf_col(x, z) != 0


## Whether a tree crown (leaves) stands over the cell at level `y` of the column x, z.
func crown_over(x: int, y: int, z: int) -> bool:
	return leaf_col(x, z) >> (y + 1) != 0


func leaf_col(x: int, z: int) -> int:
	var c := chunk_at(x, z)
	return 0 if c == null else c.leaf[((z & MASK) << SHIFT) | (x & MASK)]


func log_col(x: int, z: int) -> int:
	var c := chunk_at(x, z)
	return 0 if c == null else c.logs[((z & MASK) << SHIFT) | (x & MASK)]


## The column masks of x0..x1, z0..z1 (ends exclusive), row by row: a Dictionary of
## PackedInt64Array air, water, leaf, logs, wild, sloped, corner, and kept (all bits
## where a chunk is kept, else 0). Where no chunk is kept every cell is air.
func column_masks(x0: int, z0: int, x1: int, z1: int) -> Dictionary:
	var names := ["air", "water", "leaf", "logs", "wild", "sloped", "corner", "kept"]
	var out := {}
	for n: String in names:
		out[n] = PackedInt64Array()
	var empty := PackedInt64Array()
	empty.resize(CHUNK)
	var open := empty.duplicate()
	open.fill(all_bits)
	for z in range(z0, z1):
		var lz := (z & MASK) << SHIFT
		var x := x0
		while x < x1:
			var c := chunk_at(x, z)
			var b := mini(x1, (x | MASK) + 1)
			var a := lz | (x & MASK)
			var e := a + b - x
			if c == null:
				for n: String in names:
					var arr: PackedInt64Array = out[n]
					arr.append_array((open if n == "air" else empty).slice(0, b - x))
			else:
				out.air.append_array(c.air.slice(a, e))
				out.water.append_array(c.water.slice(a, e))
				out.leaf.append_array(c.leaf.slice(a, e))
				out.logs.append_array(c.logs.slice(a, e))
				out.wild.append_array(c.wild.slice(a, e))
				out.sloped.append_array(c.sloped.slice(a, e))
				out.corner.append_array(c.corner.slice(a, e))
				out.kept.append_array(open.slice(0, b - x))
			x = b
	return out


## Copy of the cells (`shapes` false) or shapes of x0..x1, z0..z1 (exclusive ends) and
## levels -1..size_y, in that order (x fastest). Where no chunk is kept and above the
## world the value is 0 (air, no shape), below it `below`.
func padded(shapes: bool, below: int, x0: int, z0: int, x1: int, z1: int) -> PackedByteArray:
	var width := x1 - x0
	var layer := width * (z1 - z0)
	# Copied as pictures a pixel a cell, a level a row: the engine copies a run of cells at all its levels at once (a
	# slice of an array for each level of each run took a sixth of a chunk's mesh, 2026-12-25).
	var levels := Image.create_empty(layer, size_y, false, Image.FORMAT_R8)
	var from := {}
	for z in range(z0, z1):
		var x := x0
		while x < x1:
			var c := chunk_at(x, z)
			var b := mini(x1, (x | MASK) + 1)
			if c != null:
				if not from.has(c.key):
					from[c.key] = Image.create_from_data(LAYER, size_y, false, Image.FORMAT_R8, c.shapes if shapes else c.cells)
				levels.blit_rect(from[c.key], Rect2i(((z & MASK) << SHIFT) | (x & MASK), 0, b - x, size_y),
					Vector2i((z - z0) * width + x - x0, 0))
			x = b
	var out := PackedByteArray()
	out.resize(layer)
	out.fill(below)
	out.append_array(levels.get_data())
	out.resize(out.size() + layer)
	return out


## Rebuilds the column masks of every chunk after cells or flags were written straight
## into its arrays, and marks all shapes out of date.
func rebuild_columns() -> void:
	for c: Chunk in chunks.values():
		for col in LAYER:
			var a := 0
			var wt := 0
			var lf := 0
			var lg := 0
			var wd := 0
			for y in size_y:
				var i := (y << LAYER_SHIFT) | col
				var m := c.cells[i]
				var bit := 1 << y
				a |= bit if m == Mat.AIR else 0
				wt |= bit if m == Mat.WATER else 0
				lf |= bit if m == Mat.LEAVES else 0
				lg |= bit if m == Mat.LOG else 0
				wd |= bit if c.natural[i] & WILD else 0
			c.air[col] = a
			c.water[col] = wt
			c.leaf[col] = lf
			c.logs[col] = lg
			c.wild[col] = wd
	mark_all_dirty()


## Marks the shapes of every kept chunk out of date.
func mark_all_dirty() -> void:
	if chunks.is_empty():
		return
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := -lo
	for k: Vector2i in chunks:
		lo = lo.min(k)
		hi = hi.max(k)
	_dirty = PackedInt32Array([lo.x * CHUNK, lo.y * CHUNK, (hi.x + 1) * CHUNK, (hi.y + 1) * CHUNK])


## A change at column (x, z) can reshape the cells up to two columns away: slopes look
## at their neighbours, corners at the slopes beside them. The chunk is now the
## player's and is kept from then on.
func _touch(c: Chunk, x: int, z: int) -> void:
	if not track_edits:
		return
	c.edited = true
	unsaved[c.key] = true
	if not drift_state.is_empty():
		_drifts_stale(x, z)
	var d := _dirty
	if d[0] >= d[2]:
		_dirty = PackedInt32Array([x - 2, z - 2, x + 3, z + 3])
	else:
		_dirty = PackedInt32Array([mini(d[0], x - 2), mini(d[1], z - 2), maxi(d[2], x + 3), maxi(d[3], z + 3)])


## Marks stale the drifts' mounds of the chunks an edit at column (x, z) may change (see
## drift_state), dropping the bands built of them so far: they are made again, the old
## ones serving till then.
func _drifts_stale(x: int, z: int) -> void:
	var stale: Dictionary = drift_state.stale
	for cz in range((z - DRIFT_REACH) >> SHIFT, ((z + DRIFT_REACH) >> SHIFT) + 1):
		for cx in range((x - DRIFT_REACH) >> SHIFT, ((x + DRIFT_REACH) >> SHIFT) + 1):
			var key := Vector2i(cx, cz)
			drift_state.bands.erase(key)
			if drift_state.mounds.has(key):
				stale[key] = true


# --- What stands and lies on the cells -------------------------------------------


## Notes a tree of `species` (see Trees) with its trunk in column x, z.
func add_tree(x: int, z: int, species: int) -> void:
	var at := Vector2i(x, z)
	trees[at] = species
	tree_pieces.erase(at)
	tree_cut.erase(at)
	tree_age.erase(at)
	if track_edits and not drift_state.is_empty():
		_drifts_stale(x, z)
	var key := Vector2i(x >> SHIFT, z >> SHIFT)
	if not tree_chunks.has(key):
		tree_chunks[key] = {}
	tree_chunks[key][at] = true
	trees_changed += 1


func remove_tree(x: int, z: int) -> void:
	note_edit(x, z)
	var at := Vector2i(x, z)
	trees.erase(at)
	tree_twigs.erase(at)
	tree_seeds.erase(at)
	tree_fruits.erase(at)
	tree_pieces.erase(at)
	tree_cut.erase(at)
	tree_age.erase(at)
	var key := Vector2i(x >> SHIFT, z >> SHIFT)
	if tree_chunks.has(key):
		tree_chunks[key].erase(at)
	trees_changed += 1


## Notes a bush of `type` (see Bushes) in `cell`.
func add_bush(cell: Vector3i, type: int) -> void:
	bushes[cell] = type
	var key := Vector2i(cell.x >> SHIFT, cell.z >> SHIFT)
	if not bush_chunks.has(key):
		bush_chunks[key] = {}
	bush_chunks[key][cell] = true


## Lays a thing of `kind` on the ground at `pos` (world units), turned by `angle`;
## `data` is how many (see drops); `until`, when not below 0, the day it is gone; `grave`,
## when not empty, who died there (a death's sack, see drops). A thing laid on ground that
## burns (Mat.burns: lava) burns up; a death's sack stays. Returns the drop laid ([] for
## none: no ground held there, or it burnt up).
func add_drop(kind: String, pos: Vector3, angle: float, data: Variant = 1, until := -1.0, grave := {}) -> Array:
	var x := floori(pos.x / CELL)
	var z := floori(pos.z / CELL)
	var c := chunk_at(x, z)
	if c == null:
		return []
	if grave.is_empty():
		var under := get_cell(x, floori(pos.y / CELL - 0.01), z)
		if under >= 0 and under < Mat.burns.size() and Mat.burns[under] > 0.0:
			return []
	var key := Vector2i(x >> SHIFT, z >> SHIFT)
	if not drops.has(key):
		drops[key] = []
	var d := [kind, pos, angle, data] if until < 0.0 else [kind, pos, angle, data, until]
	if not grave.is_empty():
		d.append(grave)
	note_drop(x, z, d)
	drops[key].append(d)
	if until >= 0.0:
		timed[key] = true
	return d


## Lays `n` items `kind` of quality `q` at `pos` like add_drop, onto a heap of the same
## kind lying within HEAP of it if there is one (what a swing digs out piles up, not one
## per cell), at the quality of the two together; a beast's body (a carcass that names
## it, ActionsFight._wound) is no heap. With `until` (not below 0: what nature dropped,
## lying its time, see lies_light) it joins only a heap lying its time, which then lies
## till the later of the two.
func heap_drop(kind: String, pos: Vector3, n: int, angle := 0.0, q := Items.NORMAL_QUALITY, until := -1.0) -> void:
	var key := Vector2i(floori(pos.x / CELL) >> SHIFT, floori(pos.z / CELL) >> SHIFT)
	var size := 4 if until < 0.0 else 5
	for d: Array in drops.get(key, []):
		if d[0] == kind and d.size() == size and d[1].distance_to(pos) <= HEAP \
				and (d[3] is int or d[3] is Dictionary and int(d[3].get("worn", 0)) == 0 and not d[3].has("text") \
					and not d[3].has("body")):
			var had: int = d[3] if d[3] is int else int(d[3].get("n", 1))
			var was: int = Items.NORMAL_QUALITY if d[3] is int else int(d[3].get("q", Items.NORMAL_QUALITY))
			d[3] = heap_data(had + n, roundi(float(was * had + q * n) / float(had + n)))
			if size == 5:
				d[4] = maxf(float(d[4]), until)
			note_drop(floori(pos.x / CELL), floori(pos.z / CELL), d)
			return
	add_drop(kind, pos, angle, heap_data(n, q), until)


## The data of `n` things of quality `q` lying on the ground (see drops).
static func heap_data(n: int, q: int) -> Variant:
	return n if q == Items.NORMAL_QUALITY else {"n": n, "q": q}


## Takes thing `i` of chunk `key` off the ground and returns it (see drops).
func take_drop(key: Vector2i, i: int) -> Array:
	var list: Array = drops[key]
	var d: Array = list[i]
	list.remove_at(i)
	note_drop(key.x << SHIFT, key.y << SHIFT, d)
	if list.is_empty():
		drops.erase(key)
	return d


## Notes that a body walked off column (x, z) in the snow at time `now` (days).
## The columns stay in the order they were last walked (a dictionary keeps the order keys
## came in), so at TRAILS the oldest quarter goes, not every trail at once (audit SIM-111).
func tread(x: int, z: int, now: float) -> void:
	var col := Vector2i(x, z)
	trodden.erase(col)
	if trodden.size() >= TRAILS:
		var keys := trodden.keys()
		for i in TRAILS / 4:
			trodden.erase(keys[i])
	trodden[col] = now


## How fresh the trail in column (x, z) is at time `now`: 1 just walked, 0 after
## `life` days or never.
func trail(x: int, z: int, now: float, life: float) -> float:
	var t: float = trodden.get(Vector2i(x, z), -INF)
	return clampf(1.0 - (now - t) / life, 0.0, 1.0)


## Notes something gathered from the bush in `cell`: its chunk is kept as edited.
func note_bush(cell: Vector3i) -> void:
	note_edit(cell.x, cell.z)


## What grows on grass cell `cell` (see turf): "" cut short, a crop's id, null for what
## the world grew there.
func turf_at(cell: Vector3i) -> Variant:
	var key := Vector2i(cell.x >> SHIFT, cell.z >> SHIFT)
	return turf[key].get(cell) if turf.has(key) else null


## Notes what grows on grass cell `cell` (see turf_at; null for what the world grew).
func set_turf(cell: Vector3i, what: Variant) -> void:
	var key := Vector2i(cell.x >> SHIFT, cell.z >> SHIFT)
	if what == null:
		if turf.has(key):
			turf[key].erase(cell)
			if turf[key].is_empty():
				turf.erase(key)
	else:
		if not turf.has(key):
			turf[key] = {}
		turf[key][cell] = what
	note_edit(cell.x, cell.z)


## How worn the ground on top of column `col` is (see wear): [steps, last walked, the
## material it was before the path], null for never walked.
func wear_at(col: Vector2i) -> Variant:
	var key := Vector2i(col.x >> SHIFT, col.y >> SHIFT)
	return wear[key].get(col) if wear.has(key) else null


## Notes how worn the ground on top of column `col` is (see wear_at; null forgets it).
func set_wear(col: Vector2i, r: Variant) -> void:
	var key := Vector2i(col.x >> SHIFT, col.y >> SHIFT)
	if r == null:
		if wear.has(key):
			wear[key].erase(col)
			if wear[key].is_empty():
				wear.erase(key)
		return
	if not wear.has(key):
		wear[key] = {}
	wear[key][col] = r
	note_light(col.x, col.y)


## When and from what the ground on top of column `col` was scorched (see scorch): [when,
## the material's id], null for never.
func scorch_at(col: Vector2i) -> Variant:
	var key := Vector2i(col.x >> SHIFT, col.y >> SHIFT)
	return scorch[key].get(col) if scorch.has(key) else null


## Notes the ground on top of column `col` scorched (see scorch_at; null forgets it).
func set_scorch(col: Vector2i, r: Variant) -> void:
	var key := Vector2i(col.x >> SHIFT, col.y >> SHIFT)
	if r == null:
		if scorch.has(key):
			scorch[key].erase(col)
			if scorch[key].is_empty():
				scorch.erase(key)
		return
	if not scorch.has(key):
		scorch[key] = {}
	scorch[key][col] = r
	note_edit(col.x, col.y)


## The record of bed `cell` (see fields), null for none.
func field_at(cell: Vector3i) -> Variant:
	var key := Vector2i(cell.x >> SHIFT, cell.z >> SHIFT)
	return fields[key].get(cell) if fields.has(key) else null


## The four beds a giant crop (ActionsFarm.try_giant) stands on, from its root (the corner
## of least x and z): a bed's record holds its part as one more than its place here (its
## seventh field; 0 none).
const GIANT_PARTS: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1)]


## The root (see GIANT_PARTS) of the giant crop bed `cell` is a part of, null when it is
## none or the four beds no longer hold it together (one dug, reaped, its crop lost).
func giant_root(cell: Vector3i) -> Variant:
	var f: Variant = field_at(cell)
	if f == null or f.size() < 7 or f[0] == "" or int(f[6]) < 1:
		return null
	var root: Vector3i = cell - GIANT_PARTS[clampi(int(f[6]) - 1, 0, 3)]
	for i in GIANT_PARTS.size():
		var g: Variant = field_at(root + GIANT_PARTS[i])
		if g == null or g.size() < 7 or int(g[6]) != i + 1 or g[0] != f[0]:
			return null
	return root


## The beds of chunk `key` (see fields): cell -> record, {} for none.
func fields_in(key: Vector2i) -> Dictionary:
	return fields.get(key, {})


## Sets the record of bed `cell` (see fields; null takes it off).
func set_field(cell: Vector3i, record: Variant) -> void:
	var key := Vector2i(cell.x >> SHIFT, cell.z >> SHIFT)
	if record == null:
		if fields.has(key):
			fields[key].erase(cell)
			if fields[key].is_empty():
				fields.erase(key)
	else:
		if not fields.has(key):
			fields[key] = {}
		fields[key][cell] = record
	note_edit(cell.x, cell.z)


func remove_bush(cell: Vector3i) -> void:
	note_edit(cell.x, cell.z)
	bushes.erase(cell)
	bush_picked.erase(cell)
	bush_twigs.erase(cell)
	web_torn.erase(cell)
	var key := Vector2i(cell.x >> SHIFT, cell.z >> SHIFT)
	if bush_chunks.has(key):
		bush_chunks[key].erase(cell)


## Cells with a bush in the chunk whose first column is x0, z0.
func bushes_in(x0: int, z0: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var found: Dictionary = bush_chunks.get(Vector2i(x0 >> SHIFT, z0 >> SHIFT), {})
	for cell: Vector3i in found:
		out.append(cell)
	return out


## Level of the highest cell in the column that keeps rain and snow off what lies
## below (anything but air, water and leaves), -1 when there is none.
func roof_level(x: int, z: int) -> int:
	var c := chunk_at(x, z)
	if c == null:
		return -1
	var col := ((z & MASK) << SHIFT) | (x & MASK)
	var solid := ~(c.air[col] | c.water[col] | c.leaf[col]) & all_bits
	return top_level(solid)


## The levels of the column with a floor, two cells of air over it and something farther up that keeps the rain off: the
## floors of its rooms, sheds and caves, as bits (bit 0 is level 0).
func roofed_floors(x: int, z: int) -> int:
	var c := chunk_at(x, z)
	if c == null:
		return 0
	var col := ((z & MASK) << SHIFT) | (x & MASK)
	var air: int = c.air[col]
	var solid := ~(air | c.water[col] | c.leaf[col]) & all_bits
	var top := top_level(solid)
	return 0 if top < 2 else (solid << 1) & air & (air >> 1) & ((1 << top) - 1)


## Level of the highest set bit, -1 for none.
static func top_level(bits: int) -> int:
	if bits == 0:
		return -1
	var level := 0
	if bits >> 32 != 0:
		bits >>= 32
		level = 32
	if bits >> 16 != 0:
		bits >>= 16
		level += 16
	if bits >> 8 != 0:
		bits >>= 8
		level += 8
	if bits >> 4 != 0:
		bits >>= 4
		level += 4
	if bits >> 2 != 0:
		bits >>= 2
		level += 2
	if bits >> 1 != 0:
		level += 1
	return level


## How much snow lies all year at height `y` (in cells, a top or the feet on it) in
## column x, z, 0..1: none below the snow line, full two levels above it, as much as the
## column's climate lets lie (Chunk.frost: none in a desert's hills). None on a built
## cell (a floor, a roof, a wall's top): only the season's snow lies on a building up there,
## as the world shader draws it.
func peak_snow(y: float, x: int, z: int) -> float:
	var high := clampf((y - sea_level - SNOW_LINE) / 2.0, 0.0, 1.0)
	if high <= 0.0:
		return 0.0
	var c: Chunk = chunk_at(x, z)
	if c == null:
		return high
	var under := floori(y + 0.5) - 1
	if under >= 0 and under < size_y:
		var i := (under << LAYER_SHIFT) | col_of(x, z)
		if c.cells[i] != Mat.AIR and c.natural[i] & WILD == 0:
			return 0.0
	return high * c.frost[col_of(x, z)] / 255.0


## The level just above the highest cell of column (x, z) that is not air or leaves, 0
## where no chunk is kept, -1 when that cell is open (unfrozen) water.
func surface_y(x: int, z: int) -> int:
	var c := chunk_at(x, z)
	if c == null:
		return 0
	var col := ((z & MASK) << SHIFT) | (x & MASK)
	var y := top_level(~(c.air[col] | c.leaf[col]) & all_bits)
	if y < 0:
		return 0
	if c.water[col] & (1 << y) and not frozen_at(x, z):
		return -1
	return y + 1


## How many of the `most` cells over level y of column (x, z) are solid ground the
## generator left (wild_top's kind: earth and rock, not built, dug or water): the cover of
## a cellar, a pit or a cave (PlacedFires.cellar_depth). 0 for no chunk kept.
func earth_above(x: int, z: int, y: int, most: int) -> int:
	var c := chunk_at(x, z)
	if c == null or y + 1 >= size_y:
		return 0
	var col := ((z & MASK) << SHIFT) | (x & MASK)
	var top := mini(size_y, y + 1 + most)
	var band := ((1 << top) - 1) & ~((1 << (y + 1)) - 1) if top < 64 else ~((1 << (y + 1)) - 1)
	var bits := c.wild[col] & ~(c.air[col] | c.water[col] | c.leaf[col] | c.logs[col]) & all_bits & band
	var n := 0
	while bits != 0:
		bits &= bits - 1
		n += 1
	return n


## The highest level of column (x, z) the generator left solid ground in (no air, water,
## leaves or logs, nothing dug or built there since), -1 for none or no chunk kept.
func wild_top(x: int, z: int) -> int:
	var c := chunk_at(x, z)
	if c == null:
		return -1
	var col := ((z & MASK) << SHIFT) | (x & MASK)
	return top_level(c.wild[col] & ~(c.air[col] | c.water[col] | c.leaf[col] | c.logs[col]) & all_bits)


## How warm (degrees) the water of column (x, z) feels to a body in it: a hot spring's, by the `water_heat` of the
## biome the column lies in; 0 for any other water, for the sea by a volcano and for a dry column. It never freezes.
func water_heat(x: int, z: int) -> float:
	var heat := Biomes.water_heat(biome_at(x, z))
	if heat <= 0.0:
		return 0.0
	var top := top_level(water_col(x, z))
	return heat if top >= 0 and not sea(x, top, z) else 0.0


## Whether the water of column (x, z) is ice: all water is in a frozen world, while it
## freezes the columns ice_margin says, but for the open holes cut in it (ice_holes).
func frozen_at(x: int, z: int) -> bool:
	if not water_frozen and (ice_spread <= 0.0 or ice_margin(x, z) <= 0.0) or water_heat(x, z) > 0.0:
		return false
	return ice_holes.is_empty() or ice_holes.get(Vector2i(x, z), -1.0) < 0.0


## Whether column (x, z) is thin ice: the water still freezing (not all of it ice yet),
## the column ice and within ICE_THIN of the ice's edge, no hole cut in it.
func thin_ice(x: int, z: int) -> bool:
	if water_frozen or ice_spread <= 0.0:
		return false
	var m := ice_margin(x, z)
	return m > 0.0 and m < ICE_THIN and not holed(x, z)


## Whether column (x, z) has a hole in the ice (ice_holes), open or crusted over.
func holed(x: int, z: int) -> bool:
	return ice_holes.has(Vector2i(x, z))


## Whether any water is ice now (all of it or the freezing begun).
func icy() -> bool:
	return water_frozen or ice_spread > 0.0


## How far into the ice column (x, z) is while the water freezes: over 0 is ice. The ice
## comes out from the shore over water shallower than ice_spread × ICE_REACH cells and in
## patches of ice_noise on deeper water. water.gdshader (ice_here) draws the same rule
## per texel from the depth at the vertices, with a ragged edge: keep the two alike.
func ice_margin(x: int, z: int) -> float:
	var bits := water_col(x, z)
	if bits == 0 or water_heat(x, z) > 0.0:
		return -1.0
	var top := top_level(bits)
	var depth := 0
	# As deep as the water's mesh tells the shader, 8 cells at most (WaterMesher.water_color).
	while depth < 8 and top - depth >= 0 and bits & (1 << (top - depth)):
		depth += 1
	# The ice's edge from the shore wanders by a noise of a few cells, ICE_RAG cells of depth.
	var shore := ice_spread * ICE_REACH - depth + (_value_noise((x + 0.5) / 3.0, (z + 0.5) / 3.0, 3571) - 0.5) * ICE_RAG
	var spot := (ice_noise(x + 0.5, z + 0.5) - 1.0 + ice_spread * ICE_SPOTS.x) * ICE_SPOTS.y
	return maxf(shore, spot)


## A smooth noise 0..1 at a point (cells), the same in water.gdshader: two value noises on
## lattices of ICE_LATTICE cells over a hash of the lattice's corners (ice_hash).
static func ice_noise(px: float, pz: float) -> float:
	return 0.65 * _value_noise(px / ICE_LATTICE.x, pz / ICE_LATTICE.x, 0) \
		+ 0.35 * _value_noise(px / ICE_LATTICE.y, pz / ICE_LATTICE.y, 7919)


static func _value_noise(qx: float, qz: float, salt: int) -> float:
	var ix := floori(qx)
	var iz := floori(qz)
	var fx := qx - ix
	var fz := qz - iz
	fx = fx * fx * (3.0 - 2.0 * fx)
	fz = fz * fz * (3.0 - 2.0 * fz)
	var a := lerpf(ice_hash(ix + salt, iz), ice_hash(ix + 1 + salt, iz), fx)
	var b := lerpf(ice_hash(ix + salt, iz + 1), ice_hash(ix + 1 + salt, iz + 1), fx)
	return lerpf(a, b, fz)


## A hash of a lattice point, 0..1, in 32-bit unsigned maths like the shader's.
static func ice_hash(x: int, z: int) -> float:
	const M := 0xFFFFFFFF
	var h := (((x & M) * 1597334677) & M) ^ (((z & M) * 1640531513) & M)
	h ^= h >> 16
	h = (h * 1103515245) & M
	h ^= h >> 15
	return (h & 1023) / 1023.0


## Notes a change by the player to the chunk of column (x, z) that is not a cell (a
## drop, a tree or bush gone, a bush's records): the chunk is kept from then on and
## saved. The generator's writes are not changes.
func note_edit(x: int, z: int) -> void:
	if not track_edits:
		return
	if not drift_state.is_empty():
		_drifts_stale(x, z)
	var c := chunk_at(x, z)
	if c != null:
		c.edited = true
		unsaved[c.key] = true


## Notes a light mark in the chunk of column (x, z) (audit DATA-102): something nature did
## or that goes by itself (a thing lying its time, lies_light; what was gathered from a
## bush or tree, which spring clears). A chunk the player changed is saved again; one
## they did not is not kept for it: forgotten, its marks wait in the light layer (nature).
func note_light(x: int, z: int) -> void:
	if not track_edits:
		return
	var c := chunk_at(x, z)
	if c != null and c.edited:
		unsaved[c.key] = true


## Notes a change of thing `d` lying in the chunk of column (x, z): light (note_light) for
## one lying its time, else the player's (note_edit).
func note_drop(x: int, z: int, d: Array) -> void:
	if lies_light(d):
		note_light(x, z)
	else:
		note_edit(x, z)


## Puts chunk `key` among the `timed` if any thing lying there has the day it goes.
func note_timed(key: Vector2i) -> void:
	for d: Array in drops.get(key, []):
		if d.size() > 4 and (d[4] is float or d[4] is int):
			timed[key] = true
			return


## Whether thing `d` lying on the ground (see drops) goes by itself in its time: it has the
## day it is gone and is not a death's sack.
static func lies_light(d: Array) -> bool:
	return d.size() == 5 and d[0] != Items.SACK and (d[4] is float or d[4] is int)


# --- Saving ----------------------------------------------------------------------


## Everything kept for chunk `key`, for a save (see WorldStore): the cells, flags,
## shapes and column masks as they are, the trees with their trunk in it and their
## records (TREE_MAPS), what grows on its changed grass (turf), its bushes
## with their records (BUSH_MAPS) and what lies on its ground.
func pack_chunk(key: Vector2i) -> Dictionary:
	var c: Chunk = chunks[key]
	var tree_list := []
	var tree_lists := {}
	for name: String in TREE_MAPS:
		tree_lists[name] = []
	for at: Vector2i in tree_chunks.get(key, {}):
		tree_list.append([at, trees[at]])
		for name: String in TREE_MAPS:
			var map: Dictionary = get(name)
			if map.has(at):
				tree_lists[name].append([at, map[at]])
	var bush_lists := {}
	var cells: Dictionary = bush_chunks.get(key, {})
	for name: String in BUSH_MAPS:
		var map: Dictionary = get(name)
		var list := []
		for cell: Vector3i in cells:
			if map.has(cell):
				list.append([cell, map[cell]])
		bush_lists[name] = list
	return {"key": key, "levels": size_y, "cells": c.cells, "natural": c.natural, "shapes": c.shapes,
		"air": c.air, "water": c.water, "leaf": c.leaf, "logs": c.logs, "wild": c.wild, "sloped": c.sloped,
		"corner": c.corner, "biome": c.biome, "frost": c.frost, "trees": tree_list, "tree_records": tree_lists, "bushes": bush_lists, "turf": turf.get(key, {}).duplicate(), "wear": wear.get(key, {}).duplicate(true), "scorch": scorch.get(key, {}).duplicate(true),
		"fields": fields.get(key, {}).duplicate(true), "drops": drops.get(key, []).duplicate(true),
		"forms": _forms_of(key), "grown": c.grown, "spring": c.spring, "looks": TREE_LOOKS}


## The forms of the blocks of chunk `key` (see forms): [[cell, form], …].
func _forms_of(key: Vector2i) -> Array:
	var out := []
	for cell: Vector3i in form_chunks.get(key, {}):
		out.append([cell, forms[cell]])
	return out


## True when `d` is a chunk packed by pack_chunk for a world of this height.
func can_unpack(d: Dictionary) -> bool:
	if not d.get("key") is Vector2i or d.get("levels") != size_y:
		return false
	for name in ["cells", "natural", "shapes"]:
		if not d.get(name) is PackedByteArray or d[name].size() != LAYER * size_y:
			return false
	for name in ["air", "water", "leaf", "logs", "wild", "sloped", "corner"]:
		if not d.get(name) is PackedInt64Array or d[name].size() != LAYER:
			return false
	return true


## Puts a chunk packed by pack_chunk back, final and edited, in place of what is kept
## there; false (and nothing changed) when it does not fit (see can_unpack).
func unpack_chunk(d: Dictionary) -> bool:
	if not can_unpack(d):
		return false
	var key: Vector2i = d.key
	remove_chunk(key)
	var c := Chunk.new()
	c.key = key
	for name in ["cells", "natural", "shapes", "air", "water", "leaf", "logs", "wild", "sloped", "corner"]:
		c.set(name, d[name])
	var biomes: Variant = d.get("biome")
	if biomes is PackedByteArray and biomes.size() == LAYER:
		c.biome = biomes
	else:
		c.biome.resize(LAYER)
		c.biome.fill(NO_BIOME)
	var frost: Variant = d.get("frost")
	if frost is PackedByteArray and frost.size() == LAYER:
		c.frost = frost
	else:
		c.frost.resize(LAYER)
		c.frost.fill(255)
	c.edited = true
	c.final = true
	var warm: Variant = d.get("grown", -1)
	c.grown = int(warm) if warm is int or warm is float else -1
	# Saved before chunks kept their spring: as of the spring before (audit DATA-101).
	var sprung: Variant = d.get("spring", -1)
	c.spring = int(sprung) if sprung is int or sprung is float else -1
	chunks[key] = c
	if key == _last_key:
		_last = c
	for t: Array in d.get("trees", []):
		add_tree(t[0].x, t[0].y, t[1])
	var built: Variant = d.get("forms")
	if built is Array:
		for f in built:
			if f is Array and f.size() == 2 and f[0] is Vector3i and f[1] is int \
					and chunk_key(f[0].x, f[0].z) == key:
				set_form(f[0].x, f[0].y, f[0].z, f[1])
	var records: Dictionary = d.get("tree_records", {})
	for name: String in TREE_MAPS:
		var map: Dictionary = get(name)
		for t: Array in records.get(name, []):
			map[t[0]] = t[1]
	var lists: Dictionary = d.get("bushes", {})
	for name: String in BUSH_MAPS:
		var map: Dictionary = get(name)
		for b: Array in lists.get(name, []):
			if name == "bushes":
				add_bush(b[0], b[1])
			else:
				map[b[0]] = b[1]
	# Ids saved before a record was renamed (its `was`) are read as the record's id now:
	# the crops sown, the drops and the stacks in a sack.
	var grown: Dictionary = d.get("turf", {})
	if not grown.is_empty():
		var sown := {}
		for cell in grown:
			var what: Variant = grown[cell]
			sown[cell] = Content.canon("plants", what) if what is String and what != "" else what
		turf[key] = sown
	var worn: Variant = d.get("wear")
	if worn is Dictionary and not worn.is_empty():
		var kept := {}
		for col in worn:
			var r: Variant = worn[col]
			if col is Vector2i and chunk_key(col.x, col.y) == key and r is Array and r.size() == 3 \
					and (r[0] is float or r[0] is int) and (r[1] is float or r[1] is int) and r[2] is String:
				kept[col] = [float(r[0]), float(r[1]), Content.canon("materials", r[2]) if r[2] != "" else ""]
		if not kept.is_empty():
			wear[key] = kept
	var burnt: Variant = d.get("scorch")
	if burnt is Dictionary and not burnt.is_empty():
		var kept := {}
		for col in burnt:
			var r: Variant = burnt[col]
			if col is Vector2i and chunk_key(col.x, col.y) == key and r is Array and r.size() == 2 \
					and (r[0] is float or r[0] is int) and r[1] is String and r[1] != "":
				kept[col] = [float(r[0]), Content.canon("materials", r[1])]
		if not kept.is_empty():
			scorch[key] = kept
	var beds: Variant = d.get("fields")
	if beds is Dictionary and not beds.is_empty():
		var kept := {}
		for cell in beds:
			var f: Variant = beds[cell]
			if cell is Vector3i and chunk_key(cell.x, cell.z) == key and f is Array and (f.size() == 3 or f.size() >= 4 and f[3] is String) \
					and (f.size() < 5 or f.size() <= 11 and (f[4] is int or f[4] is float)) \
					and (f.size() < 6 or f[5] is int or f[5] is float) and (f.size() < 7 or f[6] is int or f[6] is float) \
					and (f.size() < 8 or f[7] is int or f[7] is float) and (f.size() < 9 or f[8] is int or f[8] is float) \
					and (f.size() < 10 or f[9] is int or f[9] is float) and (f.size() < 11 or f[10] is int or f[10] is float) \
					and f[0] is String:
				kept[cell] = [Content.canon("plants", f[0]) if f[0] != "" else "", float(f[1]), float(f[2])]
				if f.size() >= 4:
					kept[cell].append(f[3])
				if f.size() >= 5:
					kept[cell].append(clampi(int(f[4]), 1, 100))
				if f.size() >= 6:
					# A fertilised bed's pace (ActionsFarm.fed_of).
					kept[cell].append(clampf(float(f[5]), 1.0, 4.0))
				if f.size() >= 7:
					# Its part of a giant crop (giant_root).
					kept[cell].append(clampi(int(f[6]), 0, GIANT_PARTS.size()))
				if f.size() >= 8:
					# The share of its harvest the birds pecked off (ActionsFarm.pecked_of).
					kept[cell].append(clampf(float(f[7]), 0.0, 1.0))
				if f.size() >= 9:
					# The days its weeds have grown, 0 none (ActionsFarm.weeds_of).
					kept[cell].append(clampf(float(f[8]), 0.0, 1000.0))
				if f.size() >= 10:
					# The harvests a lasting fertiliser has left (ActionsFarm.lasts_of).
					kept[cell].append(clampi(int(f[9]), 0, 100))
				if f.size() >= 11:
					# How many times longer it stays wet, pumice in it (ActionsFarm.keeps_of).
					kept[cell].append(clampf(float(f[10]), 1.0, 10.0))
		if not kept.is_empty():
			fields[key] = kept
	var on_ground: Array = d.get("drops", [])
	if not on_ground.is_empty():
		for drop in on_ground:
			if drop is Array and not drop.is_empty() and drop[0] is String:
				# A heap of a thing the game no longer has, paid back (Items.canon_count).
				if drop.size() > 3 and (drop[3] is int or drop[3] is float):
					drop[3] = Items.canon_count(drop[0], int(drop[3]))
				drop[0] = Items.canon(drop[0])
				if drop.size() > 3 and drop[3] is Array:
					for s in drop[3]:
						if s is Array and not s.is_empty() and s[0] is String:
							if s.size() > 1 and (s[1] is int or s[1] is float):
								s[1] = Items.canon_count(s[0], int(s[1]))
							s[0] = Items.canon(s[0])
		drops[key] = on_ground
		note_timed(key)
	# A chunk saved before this spring began has its berries, branches and cut grass back.
	if c.spring < spring and spring_reset(key):
		unsaved[key] = true
	return true


# --- Spring and the light layer (audit DATA-101, DATA-102) --------------------------


## Clears what was gathered from the bushes and trees of chunk `key` (GATHERED_BUSH,
## GATHERED_TREE) and lets its grass cut short grow tall, when the chunk is behind the
## spring (Chunk.spring < spring): the spring's reset, a chunk at a time (WorldActions.
## step_spring, unpack_chunk). True if anything was cleared.
func spring_reset(key: Vector2i) -> bool:
	var c: Chunk = chunks.get(key)
	if c == null or c.spring >= spring:
		return false
	c.spring = spring
	var any := false
	for name: String in GATHERED_TREE:
		var map: Dictionary = get(name)
		if map.is_empty():
			continue
		for at: Vector2i in tree_chunks.get(key, {}):
			any = map.erase(at) or any
	for name: String in GATHERED_BUSH:
		var map: Dictionary = get(name)
		if map.is_empty():
			continue
		for cell: Vector3i in bush_chunks.get(key, {}):
			any = map.erase(cell) or any
	# Grass cut short grows tall again; what was sown stays.
	var grown: Dictionary = turf.get(key, {})
	for cell: Vector3i in grown.keys():
		if grown[cell] == "":
			grown.erase(cell)
			any = true
	if turf.has(key) and grown.is_empty():
		turf.erase(key)
	return any


## The light marks (note_light) of chunk `key`: the things lying their time on it and what
## was gathered from its trees and bushes, as the light layer keeps them (see nature); {}
## for none.
func light_of(key: Vector2i) -> Dictionary:
	var out := {}
	var lying := []
	for d: Array in drops.get(key, []):
		if lies_light(d):
			lying.append(d.duplicate(true))
	if not lying.is_empty():
		out.drops = lying
	var of_trees := {}
	for name: String in GATHERED_TREE:
		var map: Dictionary = get(name)
		var list := []
		if not map.is_empty():
			for at: Vector2i in tree_chunks.get(key, {}):
				if map.has(at):
					list.append([at, map[at]])
		if not list.is_empty():
			of_trees[name] = list
	var of_bushes := {}
	for name: String in GATHERED_BUSH:
		var map: Dictionary = get(name)
		var list := []
		if not map.is_empty():
			for cell: Vector3i in bush_chunks.get(key, {}):
				if map.has(cell):
					list.append([cell, map[cell]])
		if not list.is_empty():
			of_bushes[name] = list
	if not of_trees.is_empty() or not of_bushes.is_empty():
		out.trees = of_trees
		out.bushes = of_bushes
		var c: Chunk = chunks.get(key)
		out.spring = c.spring if c != null else spring
	return out


## Keeps the light marks of chunk `key` in the light layer before it is forgotten (only a
## chunk the player never changed is: WorldGen.forget).
func keep_light(key: Vector2i) -> void:
	var marks := light_of(key)
	if not marks.is_empty():
		nature[key] = marks


## Gives chunk `key`, made again, its light marks back from the light layer: the things
## lying their time, and what was gathered this spring (not an earlier one's) from the
## trees and bushes it has.
func put_light(key: Vector2i) -> void:
	var marks: Variant = nature.get(key)
	if marks == null or not chunks.has(key):
		return
	nature.erase(key)
	var lying: Array = marks.get("drops", [])
	if not lying.is_empty():
		if not drops.has(key):
			drops[key] = []
		drops[key].append_array(lying)
		note_timed(key)
	if int(marks.get("spring", -1)) != spring:
		return
	var of_trees: Dictionary = marks.get("trees", {})
	for name: String in GATHERED_TREE:
		var map: Dictionary = get(name)
		for t: Array in of_trees.get(name, []):
			if tree_chunks.get(key, {}).has(t[0]):
				map[t[0]] = t[1]
	var of_bushes: Dictionary = marks.get("bushes", {})
	for name: String in GATHERED_BUSH:
		var map: Dictionary = get(name)
		for b: Array in of_bushes.get(name, []):
			if bushes.has(b[0]) and chunk_key(b[0].x, b[0].z) == key:
				map[b[0]] = b[1]


## The light layer for world.json (audit DATA-102): the marks of the chunks away (nature)
## and of those held that the player never changed, as plain data, without the things
## whose day is past `now` (Clock.now) and the records of an earlier spring; a chunk with
## nothing left is left out, and dropped from `nature` too (so the layer of a long game holds
## only the last few days' things and this year's records). [{"at": [kx, kz], "drops": [[kind, x, y, z, angle, data,
## until], …], "trees": [[name, x, z, value], …], "bushes": [[name, x, y, z, value], …]}, …]
func lights_to_list(now: float) -> Array:
	var all := nature.duplicate()
	for key: Vector2i in drops:
		var c: Chunk = chunks.get(key)
		if c != null and not c.edited and not all.has(key):
			all[key] = {}
	for name: String in GATHERED_TREE + GATHERED_BUSH:
		for at in get(name):
			var key := chunk_key(at.x, at.y) if at is Vector2i else chunk_key(at.x, at.z)
			var c: Chunk = chunks.get(key)
			if c != null and not c.edited and not all.has(key):
				all[key] = {}
	var out := []
	for key: Vector2i in all:
		var marks: Dictionary = all[key] if not all[key].is_empty() else light_of(key)
		var entry := {"at": [key.x, key.y]}
		var lying := []
		for d: Array in marks.get("drops", []):
			if float(d[4]) > now:
				var p: Vector3 = d[1]
				lying.append([d[0], p.x, p.y, p.z, d[2], d[3], d[4]])
		if not lying.is_empty():
			entry.drops = lying
		if int(marks.get("spring", -1)) == spring:
			var of_trees := []
			for name: String in marks.get("trees", {}):
				for t: Array in marks.trees[name]:
					of_trees.append([name, t[0].x, t[0].y, t[1]])
			var of_bushes := []
			for name: String in marks.get("bushes", {}):
				for b: Array in marks.bushes[name]:
					of_bushes.append([name, b[0].x, b[0].y, b[0].z, b[1]])
			if not of_trees.is_empty():
				entry.trees = of_trees
			if not of_bushes.is_empty():
				entry.bushes = of_bushes
		if entry.size() > 1:
			out.append(entry)
		elif nature.has(key):
			nature.erase(key)
		if nature.has(key) and lying.size() < marks.get("drops", []).size():
			var kept := []
			for d: Array in marks.drops:
				if float(d[4]) > now:
					kept.append(d)
			marks.drops = kept
	return out


## Puts back the light layer of world.json (lights_to_list) into `nature`, checking each
## value (a broken or foreign one is left out): the marks of chunks held now go back onto
## them, the rest wait for their chunk.
func lights_from_list(list: Variant) -> void:
	if not list is Array:
		return
	for e: Variant in list:
		if not e is Dictionary or not _ints(e.get("at"), 2):
			continue
		var key := Vector2i(int(e.at[0]), int(e.at[1]))
		var marks := {"spring": spring}
		var lying := []
		for d: Variant in e.get("drops", []):
			if not d is Array or d.size() != 7 or not d[0] is String or not _numbers(d.slice(1, 5)) \
					or not (d[6] is float or d[6] is int) or not _drop_data(d[5]):
				continue
			var pos := Vector3(d[1], d[2], d[3])
			if chunk_key(floori(pos.x / CELL), floori(pos.z / CELL)) != key or d[0] == Items.SACK:
				continue
			lying.append([Items.canon(d[0]), pos, float(d[4]), _plain_data(d[5]), float(d[6])])
		if not lying.is_empty():
			marks.drops = lying
		var of_trees := {}
		for t: Variant in e.get("trees", []):
			if t is Array and t.size() == 4 and t[0] in GATHERED_TREE and _ints(t.slice(1), 3):
				var at := Vector2i(int(t[1]), int(t[2]))
				if chunk_key(at.x, at.y) == key:
					if not of_trees.has(t[0]):
						of_trees[t[0]] = []
					of_trees[t[0]].append([at, int(t[3])])
		var of_bushes := {}
		for b: Variant in e.get("bushes", []):
			if b is Array and b.size() == 5 and b[0] in GATHERED_BUSH and _ints(b.slice(1, 4), 3) \
					and (b[4] is bool or b[4] is int or b[4] is float):
				var cell := Vector3i(int(b[1]), int(b[2]), int(b[3]))
				if chunk_key(cell.x, cell.z) == key:
					if not of_bushes.has(b[0]):
						of_bushes[b[0]] = []
					of_bushes[b[0]].append([cell, b[4] if b[4] is bool else int(b[4])])
		if not of_trees.is_empty() or not of_bushes.is_empty():
			marks.trees = of_trees
			marks.bushes = of_bushes
		if marks.size() > 1:
			nature[key] = marks
			if chunks.has(key):
				put_light(key)


## Whether `a` is an Array of `n` whole numbers (as JSON reads them: floats too).
static func _ints(a: Variant, n: int) -> bool:
	if not a is Array or a.size() != n:
		return false
	for v: Variant in a:
		if not (v is int or v is float) or float(v) != floorf(float(v)) or absf(float(v)) > float(1 << 30):
			return false
	return true


## Whether `a` is an Array of finite numbers.
static func _numbers(a: Array) -> bool:
	for v: Variant in a:
		if not (v is int or v is float) or not is_finite(float(v)):
			return false
	return true


## Whether `v` is the data of a thing lying its time (see drops): how many, or a
## Dictionary of plain values (a heap of a quality, a body).
static func _drop_data(v: Variant) -> bool:
	if v is int or v is float:
		return float(v) >= 1.0
	if not v is Dictionary:
		return false
	for k: Variant in v:
		if not k is String or not (v[k] is int or v[k] is float or v[k] is String):
			return false
	return true


## The data `v` (see _drop_data) with its counts whole again (JSON reads numbers as floats).
static func _plain_data(v: Variant) -> Variant:
	if not v is Dictionary:
		return int(v)
	var out := {}
	for k: String in v:
		out[k] = int(v[k]) if k in ["n", "q", "tint", "wool", "worn"] and not v[k] is String else v[k]
	return out


## Whether cell x, y, z is cracked (cracks: building decay).
func is_cracked(x: int, y: int, z: int) -> bool:
	if cracks.is_empty():
		return false
	var in_chunk: Dictionary = cracks.get(chunk_key(x, z), {})
	return not in_chunk.is_empty() and in_chunk.has(Vector3i(x, y, z))


## Cell `cell` of material `m` (-1 not known) is cracked, its crack at step `step`
## (1..CRACK_STEPS).
func crack(cell: Vector3i, m: int, step := 1) -> void:
	var key := chunk_key(cell.x, cell.z)
	if not cracks.has(key):
		cracks[key] = {}
	cracks[key][cell] = (clampi(step, 1, CRACK_STEPS) << 16) | (m & 0xFFFF)


## The material cell `cell` cracked as, -1 not known, -2 not cracked.
func crack_material(cell: Vector3i) -> int:
	var v: int = cracks.get(chunk_key(cell.x, cell.z), {}).get(cell, -1)
	if v < 0:
		return -2
	var m := v & 0xFFFF
	return -1 if m == 0xFFFF else m


## The step of cell `cell`'s crack (1..CRACK_STEPS), 0 not cracked.
func crack_step(cell: Vector3i) -> int:
	return crack_step_of(cracks.get(chunk_key(cell.x, cell.z), {}).get(cell, -1))


## The step of a crack kept as `v` (a value of `cracks`), 0 for none (-1).
static func crack_step_of(v: int) -> int:
	return 0 if v < 0 else clampi(v >> 16, 1, CRACK_STEPS)


## Cell `cell` is mended (its crack gone); whether it was cracked.
func mend(cell: Vector3i) -> bool:
	var key := chunk_key(cell.x, cell.z)
	if not cracks.has(key) or not cracks[key].erase(cell):
		return false
	if cracks[key].is_empty():
		cracks.erase(key)
	return true


## The cracked cells of chunk `key` as a flat list x, y, z, step, ... (Protocol.CRACKS).
func cracks_of(key: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	var in_chunk: Dictionary = cracks.get(key, {})
	for cell: Vector3i in in_chunk:
		out.append_array([cell.x, cell.y, cell.z, crack_step_of(in_chunk[cell])])
	return out


## Chunk `key`'s cracked cells are `flat` (cracks_of), materials not known.
func take_cracks(key: Vector2i, flat: PackedInt32Array) -> void:
	cracks.erase(key)
	for i in range(0, flat.size() - 3, 4):
		var cell := Vector3i(flat[i], flat[i + 1], flat[i + 2])
		if chunk_key(cell.x, cell.z) == key:
			crack(cell, -1, flat[i + 3])


## The days the built cells of chunk `key` were set (`built`), each cell one number: its day
## from bit 15, its level from bit 8, z and x in the chunk under it, 4 bits each (Protocol.CRACKS).
func built_of(key: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	var in_chunk: Dictionary = built.get(key, {})
	for cell: Vector3i in in_chunk:
		out.append((clampi(int(in_chunk[cell]), 0, (1 << 16) - 1) << 15) | (cell.y << 8) | ((cell.z & MASK) << 4) | (cell.x & MASK))
	return out


## Chunk `key`'s built cells were set on the days of `packed` (built_of).
func take_built(key: Vector2i, packed: PackedInt32Array) -> void:
	built.erase(key)
	if packed.is_empty():
		return
	var in_chunk := {}
	for v in packed:
		var y := (v >> 8) & 127
		if v >= 0 and y < size_y:
			in_chunk[Vector3i(key.x * CHUNK + (v & MASK), y, key.y * CHUNK + ((v >> 4) & MASK))] = v >> 15
	built[key] = in_chunk


## The wear step (0 new .. WEAR_STEPS fully worn) of a cell set on day `day` (-1 not known:
## OLD_WEAR) on day `today` (-1 not known: as new).
static func wear_step_of(day: int, today: int) -> int:
	if day < 0:
		return OLD_WEAR
	if today < 0:
		return 0
	return clampi(floori((today - day) * WEAR_STEPS / WEAR_DAYS), 0, WEAR_STEPS)


## The wear step of built cell `cell` now (wear_step_of).
func wear_step(cell: Vector3i) -> int:
	return wear_step_of(built.get(chunk_key(cell.x, cell.z), {}).get(cell, -1), build_day)


# --- Lookups for the client's modules (UI-4: one step, not the dictionaries) --------------

## The tree species whose trunk stands in column `col` (Vector2i(x, z)), -1 for none.
func tree_at(col: Vector2i) -> int:
	return trees.get(col, -1)


## The trunks' columns in chunk `key` (`tree_chunks`), empty for none.
func trees_in(key: Vector2i) -> Dictionary:
	return tree_chunks.get(key, {})


## The things lying on the ground in chunk `key` (`drops`), empty for none.
func drops_at(key: Vector2i) -> Array:
	return drops.get(key, [])


## Whether a ladder stands in cell `c`.
func has_ladder(c: Vector3i) -> bool:
	return ladders.has(c)


## Forgets the cracks and the build days of chunk `key` (whole and of no known day until the
## server sends them after it).
func forget_cracks(key: Vector2i) -> void:
	cracks.erase(key)
	built.erase(key)
