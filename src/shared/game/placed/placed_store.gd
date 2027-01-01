extends "res://src/shared/game/placed/placed_kinds.gd"
## Placed things, part 2 (see placed.gd): the things and lights set down and the cells they block,
## the index of them by cell and by chunk (at, near: the rules look only at the things near a
## point, not over every thing of the world), saving them (to_list, from_list), the camp of a new
## world and the free ground near a point.

const Content := preload("res://src/shared/content/content.gd")
const ZipLine := preload("res://src/shared/game/placed/zip_line.gd")
const Starts := preload("res://src/shared/content/starts.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
## How far (cells) from its own spot a thing of the start's camp is set down when that
## spot is taken, and how many levels above or below the spawn it may stand (see camp_spot).
const CAMP_REACH := 12
## How far (cells, east or south) from its campfire a thing may be of the start's camp (of_start_camp).
const CAMP_ACROSS := 32
const CAMP_RISE := 3
## How many levels over the camp's spot must be open (_open_above).
const CAMP_SKY := 24
## The steps to the sides a fence joins, by the bit of `join` (1 << i): north, east,
## south, west, as Placed.turn_voxels turns the north rail of its model.
const SIDES: Array[Vector3i] = [Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0)]
var world
## The rules of ivy (Ivy), told when one is taken up; null on a client's copy.
var ivy
## The land claimed (Territory): what it lets a player do with a thing (lets); a thing that
## `claims` set down from a bag is a claim's centre; null where nobody claims (a client's copy).
var territory
## The world's clock (Session): a desert feels its own dry weather (Clock.dry_in), so no
## rain falls on its fires and catchers; null: the rain falls everywhere.
var clock
## Each light set down: {"item": id, "cell": Vector3i (the cell it stands in), "burnt":
## seconds it has burned, "light": true, "items": null, "lit": true, "turn" when turned,
## "hang" when it hangs on a wall or from a ceiling (HANG_NONE ... HANG_CEILING)}. Saved with the
## things (to_list).
var lights: Array = []
## Each thing placed: {"item": id, "cell": Vector3i (the north-west of its square of
## cells), "turn": quarters it is turned (see sizes), "items": what a thing that stores holds (an Inventory, else null), "lit": false
## for a fire put out, and for a fire "fuel": the seconds it has left to burn, "wet": the
## seconds it has stood in the rain, "lit_at" and "out_at": when it was last lit and when it went out, by the
## seconds the world has run (Clock.ran; see burned)}, for a rain catcher "water": what it holds, and "by": the number of the player who put it
## from their bag (Player.id, 0 in a single game; none for the start's camp), "text": what a
## sign says (see write), for an opening (is_opening) "cut": the blocks it took out (offset
## from "cell" -> material id, see cut_of); a fire is a
## place its maker and their team come back to after death (Character.find_respawns).
## Saved with the world (to_list).
var things: Array = []
## The things and lights of `things` and `lights` whose item keeps the animals off while
## it burns (its `scares`; Wildlife._find_fires) and the scarecrows (`scares_birds`), kept
## as they come and go, so the animals' look for fires does not go over every thing set down.
var scarers: Array = []
## The lights of `lights` that warm a little (their item's `heats`: Warmth.lamp_heat), kept the same way: a body's
## warmth is asked several times a second, and a home has a hundred lights.
var heaters: Array = []
## Those that smell (their item's `scents`: Warmth.scented).
var scents: Array = []
## What the chest by the spawn holds (the first thing that stores placed).
var chest_items = null
## The solid boxes of a thing of a prop kind, not turned, in each of its cells (see
## WorldData.blockers): kind -> one per cell of its square, row by row from the
## north-west ([north-west, north-east, south-west, south-east] for two by two), each in
## cell units from that cell's corner, with no size where the cell stays empty, or for a
## thing with `steps` an Array of the boxes of its steps. The shapes are the models'
## (read_footprints); a kind not given fills its four cells.
var footprints := {}
## The same for each turn: kind -> [turn 0, 1, 2, 3].
var turned := {}
## footprints, turned and opened_boxes as read_footprints last worked them out, and the
## items they were worked out of (Items.BY_ID, a new dictionary when the items are read anew).
static var _shapes: Array = []
static var _shapes_of: Dictionary = {}
## The shapes while they are worked out a part at a time (read_shapes): the items they are of, the next of them and what
## came of those before it; {} for none.
static var _reading := {}
## The boxes of a door open, for each turn: kind -> [turn 0, 1, 2, 3]: none, an open door
## is drawn swung back (open_voxels) but bodies pass it.
var opened_boxes := {}
## The fences, wickets and gates by each cell they fill: what a fence joins (joins).
var _fences := {}
## The items that are seats (`seat` over 1) by id, with their `seat`: seat_near looks no
## further when there are none, every body every step.
static var seats := {}
## Where a body sits on a seat, for each turn: kind -> [turn 0, 1, 2, 3], each one per cell
## of its square as seat_spots gives them. A seat's boxes are as high as its seat
## (_seat_boxes): the body sits on their top.
static var sit_spots := {}
## How many cells high a kind is that stands higher than its boxes say (a bed's posts, _mattress): kind -> cells. Setting
## it down asks for that much room (PlacedSpots._shape_of).
static var highs := {}
## The index of the things and lights set down, kept as they come and go (put, put_light,
## _forget; anew in read_footprints), so the rules that ask what stands at a cell or near a
## point look only there and not over every thing of the world each tick (GAME-2): the
## north-west cell of a thing -> the things there, in the order of `things` (`_at`), the
## same for the lights (`_light_cells`), and the chunk of INDEX_CHUNK by INDEX_CHUNK cells
## a thing's north-west cell is in -> its things (`_chunks`, see near), its lights (`_light_chunks`, in_chunk).
const INDEX_CHUNK := 8
var _at := {}
## What names each thing (`key`, key_at) -> the things of that name: one, but for a ball rolled into an open doorway.
var _keys := {}
var _light_cells := {}
var _chunks := {}
var _light_chunks := {}
## The fires (is_fire), beds (is_bed) and seats (is_seat) set down, in the order of `things`;
## the same for the things that store (`items`), the rain catchers (is_catcher) and the
## things of snow (`melt`), which the session's steps go over (GAME-10).
var fires: Array = []
var beds: Array = []
var seated: Array = []
var stores: Array = []
var catchers: Array = []
var snows: Array = []
## The traps set down (an item's `trap`, `fish_trap.chance` or `night_catch.item`), which the traps' step goes over
## (2026-12-03 audit GAME-109).
var traps: Array = []
## The beehives set down (an item's `hive`, Hives), which the hives' step goes over.
var hives: Array = []
## The homes of wild beasts (an item's `lair`, WildlifeHomes).
var lairs: Array = []
## The sunken boats (an item's `wreck`, Wrecks).
var wrecks: Array = []
## The traps for large beasts (an item's `big_trap`, WildlifeTraps), and those of them that are set by the columns of cells
## they lie over: each step of a large beast looks there.
var big_traps: Array = []
var set_traps := {}
## The feeders of the yards (an item's `feeder`), out of which the kept animals eat (Yard).
var feeders: Array = []
## The nests and the coops of the yards (an item's `nest` or `coop`), in which the kept animals lay (Yard).
var nests: Array = []
## The tables that bear things (an item's `tabletop`), which Placed.wilt goes over.
var tables: Array = []
## The ropes left hanging (Ropes), whose hooks may lose their edge.
var ropes: Array = []
## The posts of zip lines and the rope arrows holding one (an item's `zip_high`), by the point their rope is tied at (ZipLine.tip).
var posts := {}
## The cups for sap hung on trunks (an item's `taps`), which their step goes over (Taps).
var cups: Array = []
## The ivies on walls (an item's `climbs`), which their step goes over (Ivy).
var ivies: Array = []
## The tubs for little fruit trees (an item's `tub`), which their step goes over (TubTrees).
var tubs: Array = []
## The tiles laid into floors (is_tile), and by the cell of the floor each fills.
var tiles: Array = []
var tile_cells := {}
## The balls (an item's `ball`) by their cells: those a walker comes upon are looked up there (Balls).
var balls := {}
## The same chunks as `_chunks` for the fires, beds, seats, traps, greenhouses, tables and openings (is_opening) alone: role -> chunk
## -> its things of that role, so the per-frame looks round a body (bed_under, seat_near,
## burning) go over the few near it and not over every one of the world (audit GAME-103).
var _role_chunks := {"fires": {}, "beds": {}, "seated": {}, "traps": {}, "greenhouses": {}, "tables": {}, "openings": {}, "lairs": {}, "wrecks": {}, "ivies": {}}
## The widest square (cells a side, see sizes) a kind of thing takes: how far west and north
## of a cell the north-west cell of a thing filling it may lie (near).
static var widest := 2
## How far from a station's centre the centre of bellows blowing into it stands, in world units
## (blower_of): beside it, a side or a corner touching, or a cell between.
const BLOW_REACH := 1.6
## The cells a side of a pit's cover, and what is left of a broken one: its cells taken, nothing in them.
const PIT_WIDE := 3
## How many cells across a web takes (`web`).
const WEB_WIDE := 3
const BROKEN_COVER := [[], [], [], [], [], [], [], [], []]
## What a station at work goes before one gone cold by among those with a slot free (alone_station), in slots.
const WARM_FIRST := 1000
## The boxes of a kind whose item has no model: the plain crate VoxelProps draws for
## it, its walls a voxel in from the edges of its cells.
## What a thing drawn as a picture (an item's `picture`) takes of its one cell.
## The voxels of a shelter (a tent, an item's `shelter`) this low are solid: its floor.
const SHELTER_FLOOR := 3
## The voxels of a greenhouse (an item's `greenhouse`) this low are solid: its walls up to the
## eaves, not its roof over the beds, so bodies walk in at its doorway and farm inside. Only
## the voxels over the ground's of the same column count: the lintel over the doorway, standing
## on nothing, filled the doorway's cells as a wall from the ground (a cell's box starts there).
## An arch (an item's `arch`: two tusks tied over a way) is walked under the same way.
const GREENHOUSE_SOLID := 16
const SPRITE_BOX := AABB(Vector3(0.125, 0.0, 0.125), Vector3(0.75, 2.0, 0.75))
const CRATE_BOX := AABB(Vector3(0.125, 0.0, 0.125), Vector3(0.75, 1.0, 0.75))
## The boxes of a fire: only the logs in its middle, a cell square across its four
## cells, a cell high so no step climbs it; the ring of stones round them is walked
## over, so a body comes right up to the flames to warm and cook.
const FIRE_BOXES := [
	AABB(Vector3(0.5, 0.0, 0.5), Vector3(0.5, 1.0, 0.5)),
	AABB(Vector3(0.0, 0.0, 0.5), Vector3(0.5, 1.0, 0.5)),
	AABB(Vector3(0.5, 0.0, 0.0), Vector3(0.5, 1.0, 0.5)),
	AABB(Vector3(0.0, 0.0, 0.0), Vector3(0.5, 1.0, 0.5)),
]


## Reads the solid boxes of every kind of thing placed from its model, so bodies go
## round the things as they are drawn: the model of the first item with that `prop`
## (its `model` PNG in its bundle, read as VoxelModel.from_image reads it, the slice's
## corner at the cell's). A fire takes only its middle (FIRE_BOXES); a kind without a
## model gets the crate's boxes. Called once the mods are loaded, and again when they
## are read anew (`anew`). The boxes worked out are kept for every Placed of this start
## of the game until the items are read anew (the client's copy and the server's each
## worked them out, 0.3 s in a browser each at 0 % of the loading, 2026-12-10).
func read_footprints(anew := false) -> void:
	# The items read anew may scare or warm otherwise.
	scarers = []
	heaters = []
	scents = []
	for e: Dictionary in things + lights:
		_note_scarer(e)
	if anew:
		_shapes = []
		_reading = {}
	read_shapes()
	footprints = _shapes[0]
	turned = _shapes[1]
	opened_boxes = _shapes[2]
	_reindex()


## Works out the shapes of every kind of thing placed (read_footprints): for `us` microseconds, an item at least, going
## on from where the last call stopped, or all that is left (0). Whether they are all there now. Behind the main menu
## they are made ready a little a frame (Main.build_step): half a second of a browser's time.
static func read_shapes(us := 0) -> bool:
	if not _shapes.is_empty() and is_same(_shapes_of, Items.BY_ID):
		return true
	if _reading.is_empty() or not is_same(_reading.items, Items.BY_ID):
		_reading = {"items": Items.BY_ID, "next": 0, "footprints": {}, "turned": {}, "opened": {}, "sizes": {},
			"middles": {}, "seats": {}, "spots": {}, "highs": {}}
	var from := Time.get_ticks_usec()
	while _reading.next < Items.IDS.size():
		_read_shape(Items.IDS[_reading.next], _reading)
		_reading.next += 1
		if us > 0 and Time.get_ticks_usec() - from >= us:
			return false
	sizes = _reading.sizes
	middles = _reading.middles
	seats = _reading.seats
	sit_spots = _reading.spots
	highs = _reading.highs
	widest = 2
	for n: int in sizes.values():
		widest = maxi(widest, n)
	_shapes = [_reading.footprints, _reading.turned, _reading.opened]
	_shapes_of = Items.BY_ID
	_reading = {}
	return true


## The voxels of a bed a body lies on: a bed higher than a cell (posts with a cloth between them) only up to its mattress,
## the highest layer at least half as wide as its widest. Its boxes as high as the posts laid the sleeper on top of the
## cloth, their head in the ceiling.
static func _mattress(voxels: Array[Vector3i]) -> Array[Vector3i]:
	var layers := {}
	for v in voxels:
		layers[v.y] = layers.get(v.y, 0) + 1
	if layers.is_empty() or layers.keys().max() < 8:
		return voxels
	var most: int = layers.values().max()
	var top := 0
	for y: int in layers:
		if layers[y] * 2 >= most:
			top = maxi(top, y)
	return voxels.filter(func(v: Vector3i) -> bool: return v.y <= top)


## The shapes of the kind item `id` stands as go into `to` (read_shapes), unless an item before it brought them.
static func _read_shape(id: String, to: Dictionary) -> void:
	var rec := Items.get_item(id)
	var kind: String = rec.get("prop", "none")
	if rec.get("seat", 1.0) > 1.0:
		to.seats[id] = rec.seat
	if kind == "none" or to.footprints.has(kind):
		return
	if rec.get("fire", {}).get("here", false) and rec.get("model", "") == "":
		to.footprints[kind] = FIRE_BOXES
		to.turned[kind] = [FIRE_BOXES, FIRE_BOXES, FIRE_BOXES, FIRE_BOXES]
		to.sizes[kind] = 2
		return
	if rec.get("big_trap", "") == "pit":
		# The cover of a pit is walked over: as high everywhere as the ground round it.
		var cover: Array = []
		for i in PIT_WIDE * PIT_WIDE:
			cover.append(AABB(Vector3(0.0, 0.625, 0.0), Vector3(1.0, 0.375, 1.0)))
		to.footprints[kind] = cover
		to.turned[kind] = [cover, cover, cover, cover]
		to.sizes[kind] = PIT_WIDE
		return
	if is_soft(rec):
		# It takes its cell and stops nothing (is_soft); a cup's middle is by the trunk at its back, an ivy's by its wall.
		var by: float = 0.2 if rest_of(id) == ON_TRUNK else 0.4 if rest_of(id) == AT_FOOT else 0.0
		to.footprints[kind] = [[]]
		to.turned[kind] = [[[]], [[]], [[]], [[]]]
		to.sizes[kind] = 1
		to.middles[kind] = SIDES.map(func(d: Vector3i) -> Vector2: return Vector2(0.5 + d.x * by, 0.5 + d.z * by))
		return
	if float(rec.get("web", {}).get("share", 0.0)) > 0.0:
		# A web, a picture across WEB_WIDE by WEB_WIDE cells: it takes them and stops nobody (Placed.web_at).
		var open := []
		for i in WEB_WIDE * WEB_WIDE:
			open.append([])
		var across := Vector2(WEB_WIDE, WEB_WIDE) * 0.5
		to.footprints[kind] = open
		to.turned[kind] = [open, open, open, open]
		to.sizes[kind] = WEB_WIDE
		to.middles[kind] = [across, across, across, across]
		return
	if rec.get("picture", "") != "":
		# Drawn as a picture standing on one cell (Props._add_sprite): solid as a post.
		to.footprints[kind] = [SPRITE_BOX]
		to.turned[kind] = [[SPRITE_BOX], [SPRITE_BOX], [SPRITE_BOX], [SPRITE_BOX]]
		to.sizes[kind] = 1
		to.middles[kind] = [Vector2(0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.5)]
		return
	var name: String = rec.get("placed_model", "") if rec.get("placed_model", "") != "" else rec.get("model", "")
	var path := Content.asset(rec, "models/%s.png" % name) if name != "" else ""
	var img: Image = Content.picture(path) if path != "" else null
	if img == null:
		to.footprints[kind] = [CRATE_BOX, CRATE_BOX, CRATE_BOX, CRATE_BOX]
		to.turned[kind] = [to.footprints[kind], to.footprints[kind], to.footprints[kind], to.footprints[kind]]
		to.sizes[kind] = 2
		return
	var n := maxi(1, ceili(img.get_height() / 8.0))
	var voxels := shut_voxels(rec, voxels_of_image(img))
	if rec.get("shelter", false):
		# A tent is walked into: only its floor (the hay, the pegs) is solid, lain on.
		var floor_only: Array[Vector3i] = []
		for v: Vector3i in voxels:
			if v.y < SHELTER_FLOOR:
				floor_only.append(v)
		voxels = floor_only
	elif rec.get("greenhouse", 0.0) > 0.0 or rec.get("arch", false):
		var grounded := {}
		for v: Vector3i in voxels:
			if v.y == 0:
				grounded[Vector2i(v.x, v.z)] = true
		var walls: Array[Vector3i] = []
		for v: Vector3i in voxels:
			if v.y < GREENHOUSE_SOLID and grounded.has(Vector2i(v.x, v.z)):
				walls.append(v)
		voxels = walls
	elif rec.get("bedding", 1.0) > 1.0:
		var whole := voxels
		voxels = _mattress(whole)
		if voxels.size() < whole.size():
			to.highs[kind] = ceili((whole.map(func(v: Vector3i) -> int: return v.y).max() + 1) / 8.0)
	to.sizes[kind] = n
	var all := []
	var spots := []
	for t in 4:
		var turned_voxels := turn_voxels(voxels, n * 8, t)
		var boxes := footprint(turned_voxels, n, rec.get("steps", false))
		if rec.get("fence", false):
			boxes = _fenced(boxes)
		if rec.get("seat", 1.0) > 1.0:
			spots.append(seat_spots(turned_voxels, n))
			boxes = _seat_boxes(boxes, spots[-1])
		all.append(boxes)
	if not spots.is_empty():
		to.spots[kind] = spots
	to.footprints[kind] = all[0]
	to.turned[kind] = all
	var mids := []
	for t in 4:
		mids.append(_middle(all[t], n))
	to.middles[kind] = mids
	if rec.get("door", false):
		# An open door is solid nowhere: its leaf, swung back, would take a quarter of
		# a doorway a body only just fits through, and swing into the body opening it.
		var none := []
		for i in n * n:
			none.append(AABB())
		to.opened[kind] = [none, none, none, none]


## The boxes of a seat `boxes` (footprint) as high as its seat in each cell (`spots`, as
## seat_spots gives them): a chair's back is not solid, the body sits on the seat's top.
static func _seat_boxes(boxes: Array, spots: Array) -> Array:
	var out := []
	for i in boxes.size():
		var box = boxes[i]
		if box is AABB and box.has_volume() and i < spots.size() and spots[i] != Vector3.INF:
			box = AABB(Vector3(box.position.x, 0.0, box.position.z), Vector3(box.size.x, spots[i].y, box.size.z))
		out.append(box)
	return out


## The sides fence `e` joins (bits of SIDES): each beside it on its level where a fence, a
## wicket or a gate stands; one alone has rails both ways across its front (along the
## line it was set down in).
func joins(e: Dictionary) -> int:
	var join := 0
	for i in 4:
		if _fences.has(e.cell + SIDES[i]):
			join |= 1 << i
	if join == 0:
		join = 10 if e.get("turn", 0) % 2 == 0 else 5
	return join


## The fences beside `cell` join their sides anew (one came or went there).
func _rejoin_around(cell: Vector3i) -> void:
	for d: Vector3i in SIDES:
		var n: Dictionary = _fences.get(cell + d, {})
		if n.is_empty() or not is_fence(n) or n.cell != cell + d:
			continue
		var join := joins(n)
		if join == n.get("join", -1):
			continue
		n.join = join
		world.blockers[n.cell] = boxes_of(n)[0]
		joined.emit(n)


## The fence, the wicket or the gate that fills `cell`, {} for none.
func fence_at(cell: Vector3i) -> Dictionary:
	return _fences.get(cell, {})


## The day the hedges were last made as solid as they have grown (grow_hedges).
var _hedge_day := -1


## A day has gone by (WorldCells.build_day): the hedges that are growing stand higher (Hedges.high).
func grow_hedges() -> void:
	if world == null or world.build_day == _hedge_day:
		return
	for e: Dictionary in _fences.values():
		if Hedges.is_hedge(e):
			world.blockers[e.cell] = boxes_of(e)[0]
	_hedge_day = world.build_day


## The boxes of thing `e` in each cell of its square (see footprints), by its turn, a
## door's by whether it is open.
func boxes_of(e: Dictionary) -> Array:
	var kind: String = Items.get_item(e.item).prop
	if e.has("join") and Hedges.is_hedge(e):
		return [Hedges.boxes(e, e.join, world.build_day)]
	if e.has("join"):
		return [fence_boxes(e.join)]
	if e.get("open", false) and opened_boxes.has(kind):
		return opened_boxes[kind][e.get("turn", 0)]
	if e.get("sprung", false) and is_pit(e):
		# What is left of the cover takes its cells and stops nobody: one falls in.
		return BROKEN_COVER
	if is_carved(e) and turned.has(kind):
		# As high as its beasts are many, or as the beast of a statue is tall.
		var high := Carvings.height(e.item, e.get("text", ""))
		if high <= 0.0:
			return turned[kind][e.get("turn", 0)]
		return turned[kind][e.get("turn", 0)].map(func(b: AABB) -> AABB:
			return AABB(b.position, Vector3(b.size.x, high, b.size.z)) if b.has_volume() else b)
	if turned.has(kind):
		return turned[kind][e.get("turn", 0)]
	var whole := AABB(Vector3.ZERO, Vector3.ONE)
	return [whole, whole, whole, whole]


## Makes the cells thing `e` fills solid by its boxes (WorldData.blockers); a ladder's
## are climbed instead (WorldData.ladders: its turn by cell), a fence's join those beside.
func _block(e: Dictionary) -> void:
	if is_ladder(e):
		for c: Vector3i in ladder_cells(e):
			world.ladders[c] = e.get("turn", 0)
			if is_rope(e):
				world.slides[c] = true
		return
	if is_tile(e):
		for c: Vector3i in cells_of(e):
			tile_cells[c] = e
		return
	if is_fence(e):
		e.join = joins(e)
	var boxes := boxes_of(e)
	var n := size_of(e.item)
	for i in boxes.size():
		if boxes[i] is Array or boxes[i].has_volume():
			world.blockers[e.cell + Vector3i(i % n, 0, i / n)] = boxes[i]


## Lets go of the cells thing `e` fills.
func _unblock(e: Dictionary) -> void:
	if is_ladder(e):
		for c: Vector3i in ladder_cells(e):
			world.ladders.erase(c)
			world.slides.erase(c)
		return
	if is_tile(e):
		for c: Vector3i in cells_of(e):
			if is_same(tile_cells.get(c), e):
				tile_cells.erase(c)
		return
	for c: Vector3i in cells_of(e):
		world.blockers.erase(c)


## The cells thing `e` fills (its boxes there), from its north-west cell.
func cells_of(e: Dictionary) -> Array[Vector3i]:
	if is_rope(e):
		return ladder_cells(e)
	var n := size_of(e.item)
	var boxes := boxes_of(e)
	var out: Array[Vector3i] = []
	for i in boxes.size():
		if boxes[i] is Array or boxes[i].has_volume():
			out.append(e.cell + Vector3i(i % n, 0, i / n))
	return out


## The cells by which the land is asked about thing `e` (Territory.cell_of): those it fills, a door as when shut,
## then its north-west corner. Not the corner alone: a thing wider than deep (a door, a window, a bench) stands on
## the east or the south side of its square in two of its turns, so one in a wall on the west or the north border
## of a claim had its corner outside, and anyone opened it and took it away (request_fuzz_test, 2026-12-22).
func stands_on(e: Dictionary) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	if not is_light(e) and not is_rope(e) and size_of(e.item) > 1:
		out = cells_of({"item": e.item, "cell": e.cell, "turn": e.get("turn", 0)})
	out.append(e.cell)
	return out


## Whether the land lets `who` do `action` (Territory.ACTIONS) with thing `e`: every rule of a thing set down asks
## it here. A word to them if not, none when `silent`. The camp of a server's start is everyone's, so nobody takes it
## away, moves it or puts its fire out (Peace.is_camp); what a player set down by it before is still theirs to take.
func lets(who, e: Dictionary, action: String, silent := false) -> bool:
	if territory == null:
		return true
	if action == "build" and territory.peace != null and territory.peace.is_camp(e):
		if not silent:
			who.nag("claim", "[the_start_camp_is_everyones]")
		return false
	if territory.squares.is_empty():
		return true
	var cell: Vector3i = territory.cell_of(stands_on(e), e.get("by", 0))
	if not silent:
		return territory.owner_lets(who, cell, action)
	var id: Variant = who.get("id")
	return territory.allowed(territory.claim_at(cell), id if id is int else 0, action)


## Whether thing `e` is another's (`by`, neither `who` nor their team) on land nobody claimed: whoever comes up to it
## may take it, the eraser from afar may not (Requests._take_things_in).
func strangers(who, e: Dictionary) -> bool:
	var by: int = int(e.get("by", 0))
	var id: Variant = who.get("id")
	if territory == null or by == 0 or not id is int or by == id:
		return false
	if territory.teams != null and territory.teams.together(by, id):
		return false
	return territory.claim_at(territory.cell_of(stands_on(e), by)).is_empty()


## Where a body stands beside thing `e` (world units): the first cell of `beside` with air
## for a body two cells tall on solid ground, else the first of them (the body climbs out).
func stand_by(e: Dictionary) -> Vector3:
	var c: Vector3i = e.cell
	var around := beside(size_of(e.item))
	var spot: Vector3i = c + around[0]
	for d: Vector3i in around:
		var p: Vector3i = c + d
		if world.get_cell(p.x, p.y, p.z) == Mat.AIR and world.get_cell(p.x, p.y + 1, p.z) == Mat.AIR \
				and world.is_solid(p.x, p.y - 1, p.z) and not world.blockers.has(p):
			spot = p
			break
	return (Vector3(spot) + Vector3(0.5, 0.0, 0.5)) * CELL


## Places thing `item` (an item with a `prop`) with its north-west cell at `cell`; `more`
## holds what else it is set down with, by the keys of the thing's own record (audit GAME-9,
## one set of names for put, record and from_list), each left out for its default:
## `items` what a thing that stores holds (Inventory.to_dict), `lit` false a fire put
## there cold, `fuel` the seconds a fire has left (a new one's `fire.start` when left out),
## `by` who put it from their bag (an int), `turn`, `open` a door, `text` a sign's words,
## `mark` the name of whoever made it (Marks), `grave` who died there for a cross (see put_grave), `wreath` a door's, `shutters` a window's (shutters_of), `cut` the blocks
## an opening took out of a wall (offset -> material id, see cut_of; null: not known, an
## old save's), `top` and `top_lit` the things a table bears and which of them are lit
## (see Placed.tap_top), `stuck` the arrows or stones stuck in a target (Placed.stick), `books` the
## books' texts on a bookcase (Placed.shelve), `guest` which of them are guest books (Placed.guest_book), `water` a rain catcher holds, `sap` the
## portions run into a cup hung on a trunk (Taps), `melt` how far snow has melted, `honey` and `bloom` a beehive's (Hives), `empty` the days a beast's home has stood empty (WildlifeHomes), `set_day` the game day it was set down on, by which it grows old
## (WorldData.wear_step_of, as a built cell): today when left out, -1 not known (a save from before it was kept), `sprung` a
## trap for large beasts that went off and `held` the beast in it (held_of).
func put(item: String, cell: Vector3i, more := {}) -> Dictionary:
	var rec := Items.get_item(item)
	var e := _made(item, cell, more)
	if not more.has("set_day") and world != null and world.build_day >= 0:
		e.set_day = world.build_day
	_block(e)
	if chest_items == null and Items.is_chest(item):
		chest_items = e.items
	things.append(e)
	_index(e)
	_note_scarer(e)
	if rec.get("fence", false):
		for c: Vector3i in cells_of(e):
			_fences[c] = e
		_rejoin_around(e.cell)
		for c: Vector3i in cells_of(e):
			_rejoin_around(c)
	added.emit(e)
	return e


## The record of thing `item` standing at `cell` with `more` (see put), not in the world yet.
func _made(item: String, cell: Vector3i, more := {}) -> Dictionary:
	var rec := Items.get_item(item)
	var e := {"item": item, "cell": cell, "items": null, "lit": more.get("lit", true) != false or not rec.fire.here,
		"turn": posmod(int(more.get("turn", 0)), 4)}
	if rec.get("tabletop", 0) > 0 or int(rec.get("pins", 0)) > 0 or int(rec.get("tank", {}).get("holds", 0)) > 0:
		_set_top(e, more.get("top", []), int(more.get("top_lit", 0)), more.get("top_since", []))
	if rec.get("target", 0) > 0:
		e.stuck = _stuck_list(more.get("stuck", []), rec.target)
	if not rec.get("book_spots", []).is_empty():
		e.books = _book_list(more.get("books", []), book_room(item))
		e.guest = int(more.get("guest", 0)) & ((1 << e.books.size()) - 1)
	if note_room(item) > 0:
		e.notes = _note_list(more.get("notes", []), note_room(item))
	if party_room(e) > 0:
		e.parties = _party_list(more.get("parties", []), e)
	if range(e.get("top", []).size()).any(func(slot: int) -> bool: return is_music_box(e, slot)):
		e.tunes = _tune_list(more.get("tunes", []), e)
	if rec.get("sign_lines", 0) > 0 or Carvings.is_carved(item) or Picture.is_canvas(item) or Items.dyeable(item) or rec.get("trophy_board", false) \
			or rec.get("note", {}).get("here", false) or rec.get("card", false) or Ivy.climbs(item) > 0.0 or int(rec.get("trellis", 0)) > 0 or rec.get("tub", {}).get("here", false) or Hedges.bush_of(item) != "" or not Specimens.sizes(item).is_empty():
		e.text = sign_text(item, str(more.get("text", "")))
	var mark := Marks.maker(Marks.join(item, "", str(more.get("mark", ""))))
	if mark != "":
		e.mark = mark
	if Marks.marked(item):
		# What carries its maker's name keeps how good it came out as well (Mastery), a plain one says nothing.
		var quality := clampi(int(more.get("quality", Inventory.NORMAL)), Inventory.MIN_QUALITY, Inventory.MAX_QUALITY)
		if quality != Inventory.NORMAL:
			e.quality = quality
	if rec.get("grave", false):
		e.grave = grave_record(more.get("grave") if more.get("grave") is Dictionary else {})
	if rec.get("door", false):
		e.open = more.get("open", false) == true
		var wreath := str(more.get("wreath", ""))
		if wreath != "" and Items.has(wreath) and Items.get_item(wreath).get("wreath", false):
			e.wreath = Items.get_item(wreath).id
	if rec.get("window", false):
		var shutters := shutters_of(more.get("shutters"))
		if not shutters.is_empty():
			e.shutters = shutters
	var cut: Variant = more.get("cut", {})
	if is_opening(item) and cut is Dictionary:
		# What it cut out of a wall (put_at, _move_opening): none where it went into a gap;
		# null for one of an old save, which takes the wall's blocks round it (cut_of).
		e.cut = cut.duplicate()
	if more.get("by") is int:
		e.by = more.by
	if more.get("set_day") is int and more.set_day >= 0:
		e.set_day = more.set_day
	if rec.get("rain_water", 0.0) > 0.0:
		e.water = clampf(float(more.get("water", 0.0)), 0.0, rec.rain_water)
	if int(rec.get("taps", 0)) > 0:
		e.sap = clampf(float(more.get("sap", 0.0)), 0.0, rec.taps)
	if rec.get("hive", {}).get("days", 0.0) > 0.0:
		# A beehive's honey not yet a comb and the bloom round it (Hives).
		e.honey = clampf(float(more.get("honey", 0.0)), 0.0, 1.0)
		e.bloom = clampf(float(more.get("bloom", 0.0)), 0.0, 1.0)
	if rec.get("big_trap", "") != "":
		e.sprung = more.get("sprung", false) == true
		e.held = more.held.duplicate() if e.sprung and more.get("held") is Dictionary else {}
	if rec.get("lair", false):
		e.empty = maxf(0.0, float(more.get("empty", 0.0)))
		if more.has("laid"):
			e.laid = float(more.laid)
	if rec.get("rope", {}).get("length", 0) > 0:
		# A rope left hanging (Ropes): the cells it hangs, as many as its item's `rope` at most.
		e.rope = clampi(int(more.get("rope", 1)), 1, int(rec.rope.length))
	if int(rec.get("zip_high", 0)) > 0 and more.get("zip") is Array and _way_of(more.zip) != Vector3i.ZERO:
		# A zip line's rope on it: the way to its other end (ZipLine).
		e.zip = _way_of(more.zip)
	if rec.get("melts", 0.0) > 0.0:
		e.melt = clampf(float(more.get("melt", 0.0)), 0.0, 1.0)
	if rec.fire.here:
		var fuel := float(more.get("fuel", -1.0))
		e.fuel = clampf(fuel, 0.0, rec.fire.most) if fuel >= 0.0 else rec.fire.start
		e.wet = 0.0
		# One with nothing to burn (a fireplace set down, its `fire.start` 0) stands cold.
		if e.fuel <= 0.0 and rec.fire.most > 0.0:
			e.lit = false
		# When it burned last (burned), never later than now; a client's copy, which has no clock, keeps none.
		if clock != null:
			for k: String in FIRE_TIMES:
				if more.has(k):
					e[k] = clampf(float(more[k]), 0.0, _ran())
			if e.lit:
				e.erase("out_at")
				e.get_or_add("lit_at", _ran())
		if rec.get("fire", {}).get("keeps_heat", 0.0) > 0.0:
			# The seconds its stone would warm on with no fire (stone_warmth).
			e.warm = clampf(float(more.get("warm", 0.0)), 0.0, rec.fire.keeps_heat)
	if rec.storage > 0:
		e.items = Inventory.new(rec.storage)
		e.items.nests = false
		e.items.brews = rec.id if rec.get("brews", false) else ""
		if more.get("items") is Dictionary:
			e.items.from_dict(more.items)
	return e


## The way of a zip line's rope as a record keeps it (`zip`: three whole numbers of voxels), ZERO for none or a wrong one.
static func _way_of(list: Array) -> Vector3i:
	var out := Vector3i.ZERO
	if list.size() != 3:
		return out
	for i in 3:
		if not (list[i] is int or list[i] is float and is_finite(list[i])) or absf(list[i]) > ZIP_MOST:
			return Vector3i.ZERO
		out[i] = int(list[i])
	return out


## What sticks in a target holding `most` (Placed.stick): the ids of `list` that are items, canon, `most` at most.
static func _stuck_list(list: Variant, most: int) -> Array:
	var out: Array = []
	if list is Array:
		for id: Variant in list:
			if out.size() < most and id is String and Items.has(Items.canon(id)):
				out.append(Items.get_item(Items.canon(id)).id)
	return out


## The books on a bookcase holding `most` (Placed.shelve): the texts of `list` that are written books'
## (Books.read), `most` at most, each as long as a book may be.
static func _book_list(list: Variant, most: int) -> Array:
	var out: Array = []
	if list is Array:
		for t: Variant in list:
			if out.size() < most and t is String and t != "":
				out.append(t.left(Books.MOST_TEXT))
	return out


## The parties `list` of the board and card games on thing `e` (BoardParty, CardParty), one a place, {} where there is none.
static func _party_list(list: Variant, e: Dictionary) -> Array:
	var out: Array = []
	for slot in party_room(e):
		var one: Variant = list[slot] if list is Array and slot < list.size() else null
		out.append(BoardParty.clean(one) if is_board(e, slot) else CardParty.clean(one) if is_card_place(e, slot) else {})
	return out


## What the music boxes on table `e` keep, of the list `list` (MusicBoxes), one a place, {} where there is none or nothing of its own.
static func _tune_list(list: Variant, e: Dictionary) -> Array:
	var out: Array = []
	for slot in e.top.size():
		var tune := {}
		var t: Variant = list[slot] if list is Array and slot < list.size() else null
		if t is Dictionary and is_music_box(e, slot):
			if t.get("t") is String and t.t != "" and t.t.length() <= Inventory.TEXT_MOST:
				tune.t = t.t
			if (t.get("at") is float or t.get("at") is int) and is_finite(t.at) and (t.get("run") is int or t.get("run") is float):
				tune.at = float(t.at)
				tune.run = int(t.run)
		out.append(tune)
	return out


## The notes on a board of `most` places (Placed.pin_note): a note's text a place (Notes.clean_text), "" an empty one.
static func _note_list(list: Variant, most: int) -> Array:
	var out: Array = []
	var note := Notes.written_item()
	for i in most:
		var t: Variant = list[i] if list is Array and i < list.size() else ""
		out.append(Notes.clean_text(note, t) if t is String and t != "" and note != "" else "")
	return out


## Gives table `e` the things `top` (an item id or "" a slot; ids not of things for a table are dropped) and
## the lit ones `top_lit` (a bit a slot, only those with `top_light`), and `top_since` the game day each was set
## there (-1 not known yet; Placed.wilt); a case for insects its insects, an aquarium its fish.
func _set_top(e: Dictionary, top: Variant, top_lit: int, since: Variant = []) -> void:
	var n := size_of(e.item)
	# A case for insects (`pins`) holds insects in its places instead (Placed.tap_pin).
	var pins := int(Items.get_item(e.item).get("pins", 0))
	# An aquarium (`tank`) holds fish (Placed.tap_tank).
	var tank := int(Items.get_item(e.item).get("tank", {}).get("holds", 0))
	var places := pins if pins > 0 else (tank if tank > 0 else n * n * top_levels(e.item).size())
	var things: Array = []
	var stamps: Array = []
	var lit := 0
	for slot in places:
		var id := ""
		# (A fine insect is pinned with its size and its finder: Specimens.joined.)
		var asked := Specimens.parted(top[slot] if top is Array and slot < top.size() and top[slot] is String else "")
		if asked[0] != "" and Items.has(Items.canon(asked[0])):
			var rec := Items.get_item(Items.canon(asked[0]))
			if pins > 0:
				id = Specimens.joined(rec.id, Specimens.clean(rec.id, asked[1])) if Specimens.pinned(rec.id) else ""
			elif tank > 0:
				id = rec.id if goes_in_tank(e.item, rec.id) else ""
			elif rec.get("on_table", false):
				id = rec.id
				if top_lit & (1 << slot) != 0 and rec.get("top_light", 0.0) > 0.0:
					lit |= 1 << slot
		things.append(id)
		var at: Variant = since[slot] if since is Array and slot < since.size() else -1.0
		stamps.append(float(at) if id != "" and (at is float or at is int) and float(at) >= 0.0 else -1.0)
	e.top = things
	e.top_lit = lit
	e.top_since = stamps


## Places what a world's plan sets down (TestGround.plan_things): [item, north-west cell,
## turn (0 when left out), the seconds a fire has to burn (its `fire.start` when left
## out, -1), {text: a sign's words, wreath: a door's wreath, shutters: a window's, items: [[id, count]...] a
## store's contents, top: a table's things, top_lit}], a light on its cell (see
## put_light); a thing hung on a wall (`wall`) is turned with its back to the wall.
func put_plan(t: Array) -> void:
	if is_light_item(t[0]):
		# `hang` in `more`: hung on a wall or under the ceiling (HANG_*) where the light hangs so.
		var hang := int(t[4].get("hang", HANG_NONE)) if t.size() > 4 and t[4] is Dictionary else HANG_NONE
		put_light(t[0], t[1], 0.0, int(t[2]) if t.size() > 2 else 0, hang if hangs_on(t[0], hang) else HANG_NONE)
		return
	var turn: int = t[2] if t.size() > 2 else 0
	if Items.get_item(t[0]).get("wall", false):
		turn = wall_turn(t[0], t[1], turn)
	var more: Dictionary = t[4] if t.size() > 4 and t[4] is Dictionary else {}
	# A canvas or a woven rug comes painted as the workbench makes it (Picture.made).
	var text := str(more.get("text", ""))
	if text == "" and Items.get_item(t[0]).get("canvas", {}).get("picture", "") != "":
		text = Picture.made(t[0])
	var e := put(t[0], t[1], {"fuel": float(t[3]) if t.size() > 3 else -1.0, "turn": turn, "text": text,
		"wreath": str(more.get("wreath", "")), "shutters": more.get("shutters"), "top": more.get("top", []), "top_lit": int(more.get("top_lit", 0)),
		"top_since": more.get("top_since", []), "books": _plan_books(t[0], more.get("books", [])),
		"notes": _plan_notes(t[0], int(more.get("notes", 0))), "tunes": more.get("tunes", [])})
	if e.items != null:
		for s: Array in more.get("items", []):
			if Items.has(s[0]):
				e.items.add(Items.get_item(s[0]).id, int(s[1]))


## A planned bookcase's books (`books`: their covers' dyes, BenchLand's rows) as book texts, titled by number.
static func _plan_books(item: String, dyes: Variant) -> Array:
	var out := []
	if not dyes is Array or Items.get_item(item).get("book_spots", []).is_empty() or Books.written_item() == "":
		return out
	for d: Variant in dyes:
		out.append(Books.make(Books.written_item(), str(d), 0, "", str(out.size() + 1), "", ""))
	return out


## The notes on a planned board: `n` of them (BenchLand's rows), numbered.
static func _plan_notes(item: String, n: int) -> Array:
	var out := []
	for i in mini(n, note_room(item)):
		out.append(Notes.make(Notes.written_item(), 0, "", str(i + 1)))
	return out


## Puts back the things of a save (see to_list).
func from_list(list: Array) -> void:
	for d in list:
		if d is Dictionary and Items.has(Items.canon(d.get("item", ""))) and d.get("cell") is Array and d.cell.size() == 3:
			var id: String = Items.get_item(Items.canon(d.item)).id
			if is_light_item(id):
				var hang := int(d.get("hang", HANG_NONE))
				put_light(id, Vector3i(int(d.cell[0]), int(d.cell[1]), int(d.cell[2])), float(d.get("burnt", 0.0)), posmod(int(d.get("turn", 0)), 4),
					hang if hangs_on(id, hang) else HANG_NONE)
				continue
			put(id, Vector3i(int(d.cell[0]), int(d.cell[1]), int(d.cell[2])), more_of(d))


## What saved thing record `d` (saved) is put back with (see put): its fields of the
## types they ought to be, the others left out (a save is read as JSON: numbers are floats).
static func more_of(d: Dictionary) -> Dictionary:
	var more := {}
	for k: String in SAVED_NUMBERS:
		if d.get(k) is float or d.get(k) is int:
			more[k] = int(d[k]) if SAVED_NUMBERS[k] == 0.0 else float(d[k])
	for k: String in FIRE_TIMES:
		if d.get(k) is float or d.get(k) is int:
			more[k] = float(d[k])
	for k: String in ["text", "wreath", "mark"]:
		if d.get(k) is String:
			more[k] = d[k]
	if d.get("open") is bool:
		more.open = d.open
	if d.get("shutters") is Dictionary:
		more.shutters = d.shutters
	if d.get("sprung") is bool:
		more.sprung = d.sprung
	if d.get("zip") is Array:
		more.zip = d.zip
	if d.get("held") is Dictionary:
		more.held = held_of(d.held)
	more.lit = d.get("out", false) != true
	if d.get("items") is Dictionary:
		more.items = d.items
	if d.get("grave") is Dictionary:
		more.grave = d.grave
	if d.get("top") is Array:
		more.top = d.top
	if d.get("top_since") is Array:
		more.top_since = d.top_since
	if d.get("stuck") is Array:
		more.stuck = d.stuck
	if d.get("books") is Array:
		more.books = d.books
	if d.get("notes") is Array:
		more.notes = d.notes
	if d.get("parties") is Array:
		more.parties = d.parties
	if d.get("tunes") is Array:
		more.tunes = d.tunes
	# An opening of a save from before it remembered its blocks has no `cut` (cut_of).
	more.cut = cut_from_list(d.cut) if d.get("cut") is Array else null
	if not more.has("set_day"):
		more.set_day = -1
	return more


## The beast in a trap as saved (`d`): {"kind", "tint", "health", "until": the day of the clock it gets free on, -1 before
## anybody came near it}; {} for none.
static func held_of(d: Dictionary) -> Dictionary:
	if not d.get("kind") is String or d.kind == "":
		return {}
	var out := {"kind": d.kind, "tint": 0, "health": 1, "until": -1.0}
	for k: String in ["tint", "health"]:
		if d.get(k) is int or d.get(k) is float and is_finite(d[k]):
			out[k] = maxi(int(d[k]), out[k])
	if (d.get("until") is int or d.get("until") is float) and is_finite(d.until):
		out.until = float(d.until)
	return out


## The placed things as plain data for the save.
func to_list() -> Array:
	var out := []
	for e in things:
		out.append(saved(e))
	for e in lights:
		out.append(saved(e))
	return out


## Thing `e` as the players whose client holds its chunk are told of it: its record, but what it holds as told_items says,
## and of a party of cards nothing that lies hidden (CardParty.open).
static func told(e: Dictionary) -> Dictionary:
	var d := record(e)
	if d.has("items"):
		Inventory.nameless(d.items)
	if d.has("parties"):
		d.parties = d.parties.map(CardParty.open)
	return d


## What thing `e` holds as those players are told it: not whose the works in a station are (Inventory.nameless).
static func told_items(e: Dictionary) -> Dictionary:
	return Inventory.nameless(e.items.to_dict())


## Puts the camp of the start (Starts.START: the campfire, the chest when its bundle is
## loaded) next to world point `at` (the spawn), each thing its cells east and south of
## it, or at the nearest free level spot round there when that one is taken (a tree, a
## slope, water, the other thing): every thing of the camp stands by the spawn, under the
## open sky where there is such a spot (not under a crown or behind one, where the player
## would not see it: _open_above). The chunks there are made by then, so the ground under them is known.
func start_camp(at: Vector3) -> void:
	var home := Vector3i((at / CELL).floor())
	for e: Dictionary in Starts.START.camp:
		var spot := camp_spot(home, Vector2i(home.x + int(e.at[0]), home.z + int(e.at[1])))
		if spot.y >= 0:
			put(e.item, spot)


## Whether thing `e` is of the camp of the start (start_camp), which nobody set down, by `home` (world units): where
## every player comes back to beside its campfire (Character.find_home), at most `across` cells east or south of it.
static func of_start_camp(e: Dictionary, home: Vector3, across := CAMP_ACROSS) -> bool:
	return not e.has("by") and home.is_finite() \
		and maxf(absf(e.cell.x - home.x / CELL), absf(e.cell.z - home.z / CELL)) <= across \
		and Starts.START.camp.any(func(c: Dictionary) -> bool: return c.item == e.item)


## The things of the camp of the start still standing round column `at` (cells), where newcomers come in: no farther than
## start_camp puts them, so another fire nobody set down (a travellers' camp) is none of it.
func camp_things(at: Vector2) -> Array[Dictionary]:
	var far := 0
	for c: Dictionary in Starts.START.camp:
		far = maxi(far, maxi(absi(int(c.at[0])), absi(int(c.at[1]))))
	var out: Array[Dictionary] = []
	for e: Dictionary in things:
		if of_start_camp(e, Vector3(at.x, 0.0, at.y) * CELL, far + CAMP_REACH + 1):
			out.append(e)
	return out


## The north-west cell of the free level two by two cells nearest to column `want`
## within CAMP_REACH of it and off the spawn `home`: at the spawn's level if
## there is one, else within CAMP_RISE levels, else at any level; the ground under them
## levelled. y = -1 when there is none.
func camp_spot(home: Vector3i, want: Vector2i) -> Vector3i:
	for open in [true, false]:
		var spot := _camp_spot(home, want, open)
		if spot.y >= 0:
			return spot
	return Vector3i(0, -1, 0)


## camp_spot's search, with `open`: only where nothing hangs over the spot (_open_above).
func _camp_spot(home: Vector3i, want: Vector2i, open: bool) -> Vector3i:
	for rise in [0, CAMP_RISE, -1]:
		for r in CAMP_REACH + 1:
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if maxi(absi(dx), absi(dz)) != r:
						continue
					var x := want.x + dx
					var z := want.y + dz
					# The spawn's cell and those round it stay free for the body.
					if x <= home.x + 1 and x + 1 >= home.x - 1 and z <= home.z + 1 and z + 1 >= home.z - 1:
						continue
					var y := _free_at(x, z)
					if y >= 0 and (rise < 0 or absi(y - home.y) <= rise) and (not open or _open_above(x, y, z)):
						_clear(Vector3i(x, y, z))
						return Vector3i(x, y, z)
	return Vector3i(0, -1, 0)


## The cell of the first thing placed of `item`, or null.
func cell_of(item: String) -> Variant:
	for e in things:
		if e.item == item:
			return e.cell
	return null


## The first cell thing `item` with its north-west cell at `cell` turned `turn` fills, as when shut: what a request, an
## event and a window name it by (its record's `key`, set by _index). No two things fill one cell, while two may share
## a north-west cell (a mat by a double door: one wider than deep stands on the far side of its square in two turns).
func key_at(item: String, cell: Vector3i, turn: int) -> Vector3i:
	var n := size_of(item)
	if n < 2:
		return cell
	var filled := cells_of({"item": item, "cell": cell, "turn": posmod(turn, 4)})
	return filled[0] if not filled.is_empty() else cell


## What names thing `e` (key_at): of a store that is not set down (a boat's cargo, a bag in the bag) its own `cell`.
static func key_of(e: Dictionary) -> Variant:
	return e.get("key", e.get("cell"))


## The thing or the light named `key` (key_at), or {}: how a request names a thing (Requests). Never another that only
## has its north-west cell there. With `item`, only one of that item.
func by_key(key: Vector3i, item := "") -> Dictionary:
	for index: Dictionary in [_keys, _light_cells]:
		for e: Dictionary in index.get(key, []):
			if item == "" or e.item == item:
				return e
	return {}


## The thing or the light named `cell` (by_key), else the first with its north-west cell there, or {}.
func at(cell: Vector3i) -> Dictionary:
	var e := by_key(cell)
	if not e.is_empty():
		return e
	var here: Array = _at.get(cell, [])
	return here[0] if not here.is_empty() else {}


## All the things with their north-west cell at `cell`.
func cornered(cell: Vector3i) -> Array:
	return _at.get(cell, [])


## The first thing or light of item `item` with its north-west cell at `cell`, or {}.
func named(item: String, cell: Vector3i) -> Dictionary:
	for index: Dictionary in [_at, _light_cells]:
		for e: Dictionary in index.get(cell, []):
			if e.item == item:
				return e
	return {}


## Whether thing `e` set down is worked at as a station where it stands: it stores nothing, or only what is
## laid in to be made by itself (Items.alone), or what a recipe lays into it (Crafting.put_store); a
## fire only while it burns.
static func works_at(e: Dictionary) -> bool:
	return e.lit and _is_station(e)


static func _is_station(e: Dictionary) -> bool:
	return e.items == null or Items.alone(e.item) > 0.0 or Crafting.put_store(e.item)


## The stations (works_at) within `reach` world units of world point `p`, and those they
## serve: item id -> true. With `who`, only those it may use: a station in a claim serves
## those with the right to its chests (Territory "chests"; the owner's pick, 2026-12-03
## audit GAME-114).
func stations_near(p: Vector3, reach: float, who = null) -> Dictionary:
	var out := {}
	var c := p / CELL
	var r := reach / CELL
	var lo := Vector2i(floori(c.x - r) - 1, floori(c.z - r) - 1)
	var hi := Vector2i(floori(c.x + r), floori(c.z + r))
	for e: Dictionary in near(lo, hi):
		if works_at(e) and center(e).distance_to(p) <= reach and (who == null or lets(who, e, "chests", true)):
			out[e.item] = true
			for s: String in Items.get_item(e.item).serves:
				out[s] = true
	return out


## The stations that work by themselves (Items.alone) and the stores a recipe lays things into
## (Crafting.put_store) within `reach` world units of world point `p` that `who` may use, working what
## station `id` works (`id` or one serving it), nearest first; a fire cold or burning.
func left_at(p: Vector3, reach: float, id: String, who = null) -> Array:
	return stores_near(p, reach, who).filter(func(e: Dictionary) -> bool:
		return (Items.alone(e.item) > 0.0 or Crafting.put_store(e.item)) and (e.item == id or id in Items.get_item(e.item).serves))


## The one of them (left_at) that work is left at now: with a slot free, at work (a fire burning) before
## one gone cold, then with the most free slots, nearest first among those; {} for none.
func alone_station(p: Vector3, reach: float, id: String, who = null) -> Dictionary:
	var best := {}
	var best_free := -1
	for e: Dictionary in left_at(p, reach, id, who):
		var free: int = e.items.slots.count(null)
		if free > 0 and e.lit:
			free += WARM_FIRST
		if free > best_free:
			best = e
			best_free = free
	return best


## The record of the bellows (an item's `blows`) set down beside placed thing `e` that blow
## into it, the one blowing hardest ({} for none): within BLOW_REACH world units of its centre.
func blower_of(e: Dictionary) -> Dictionary:
	var c := center(e) / CELL
	var r := BLOW_REACH / CELL
	var best := {}
	for b: Dictionary in near(Vector2i(floori(c.x - r) - 1, floori(c.z - r) - 1), Vector2i(floori(c.x + r), floori(c.z + r))):
		if b == e or b.items != null:
			continue
		var it := Items.get_item(b.item)
		if e.item in it.get("bellows", {}).get("stations", []) and center(b).distance_to(center(e)) <= BLOW_REACH \
				and float(it.bellows.pace) > float(best.get("bellows", {}).get("pace", 0.0)):
			best = it
	return best


## The stations within `reach` world units of world point `p` that do the work of station `id` for `who` (as
## stations_near finds them), their fires cold or burning.
func stations_of(p: Vector3, reach: float, id: String, who = null) -> Array:
	var c := p / CELL
	var r := reach / CELL
	return near(Vector2i(floori(c.x - r) - 1, floori(c.z - r) - 1), Vector2i(floori(c.x + r), floori(c.z + r))).filter(
		func(e: Dictionary) -> bool:
			return _is_station(e) and (e.item == id or id in Items.get_item(e.item).serves) \
				and center(e).distance_to(p) <= reach and (who == null or lets(who, e, "chests", true)))


## How many times faster what is made at station `id` goes for `who` at world point `p`: the
## best of the stations within `reach` that do its work (stations_of) with
## bellows blowing into them (blower_of); 1 for none.
func blow_pace(p: Vector3, reach: float, id: String, who = null) -> float:
	var best := 1.0
	for e: Dictionary in stations_of(p, reach, id, who):
		if e.lit:
			best = maxf(best, blown(e))
	return best


## When thing `e` could last be worked at, by the seconds the world has run (Clock.ran): [from, till]. A fire from when
## it was last lit till it went out, INF while it burns ([0, 0] for one never lit); any other all along. What a fire
## burned before that is not kept.
static func burned(e: Dictionary) -> Array:
	if not is_fire(e):
		return [0.0, INF]
	return [e.get("lit_at", 0.0), INF if e.lit else e.get("out_at", 0.0)]


## The seconds the world has run (Clock.ran); none without a clock.
func _ran() -> float:
	return clock.ran if clock != null else 0.0


## How many times faster what is made at placed thing `e` goes for the bellows blowing into it
## (blower_of); 1 for none.
func blown(e: Dictionary) -> float:
	var b := blower_of(e)
	return 1.0 if b.is_empty() else float(b.bellows.pace)


## The things that store (chests, baskets) within `reach` world units of world point `p`,
## nearest first. With `who`, only those it may open: a claim's with the right to its chests
## (Territory "chests", as Requests open one) or one anyone may open (its item's
## `open_to_all`, see Placed.may_open). With `plain` only the ordinary chests among them
## (Items.is_chest).
func stores_near(p: Vector3, reach: float, who = null, plain := false) -> Array:
	var c := p / CELL
	var r := reach / CELL
	var lo := Vector2i(floori(c.x - r) - 1, floori(c.z - r) - 1)
	var hi := Vector2i(floori(c.x + r), floori(c.z + r))
	var found := []
	for e: Dictionary in near(lo, hi):
		if e.items == null or plain and not Items.is_chest(e.item):
			continue
		var d := center(e).distance_to(p)
		if d <= reach and (who == null or Items.get_item(e.item).open_to_all or lets(who, e, "chests", true)):
			found.append([d, e])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found.map(func(f: Array) -> Dictionary: return f[1])


## What the things that store near hold (stores_near), nearest first (their Inventory each).
func chests_near(p: Vector3, reach: float, who = null) -> Array:
	return stores_near(p, reach, who).map(func(e: Dictionary) -> Variant: return e.items)


## The turn of thing `id` hung on a wall with its north-west cell at `cell` (ON_WALL): `turn`
## (facing who set it down) when a cell behind it is solid, else the first turn with a solid
## cell behind (SIDES, the back of turn `t` toward SIDES[t]: its front faces away from the
## wall); of a cup on a trunk (ON_TRUNK) the first with a trunk that gives sap behind.
func wall_turn(id: String, cell: Vector3i, turn: int) -> int:
	var on_trunk := rest_of(id) == ON_TRUNK
	var climbs := rest_of(id) == AT_FOOT
	for k in 4:
		var t := posmod(turn + k, 4)
		if on_trunk:
			if sap_beside(cell, t) != "":
				return t
		elif _behind(id, cell, t).any(func(c: Vector3i) -> bool: return Ivy.wall(world, c) if climbs else world.is_solid(c.x, c.y, c.z)):
			return t
	return turn


## The sap of the trunk beside cell `c` on side `side` (PlacedSpots.sap_beside); none in this part.
func sap_beside(_c: Vector3i, _side: int) -> String:
	return ""


## The cells right behind the back of thing `id` turned `turn` with its north-west cell at
## `cell`: behind the cells it fills, as one wider than deep turned east or south stands
## along the far side of its square, off `cell` (a painting in a corner went over to the
## wall behind `cell`).
func _behind(id: String, cell: Vector3i, turn: int) -> Array[Vector3i]:
	var own := cells_of({"item": id, "cell": cell, "turn": turn})
	var out: Array[Vector3i] = []
	for c in own:
		if not own.has(c + SIDES[turn]):
			out.append(c + SIDES[turn])
	return out


## Thing `e` falls apart of neglect (building decay, Decay): gone, nothing left of it.
func fall_apart(e: Dictionary) -> void:
	_remove(e)


## Takes placed thing or light `e` out of the world with what it holds (a playtest's move to another world,
## Relocation.take_out).
func take_away(e: Dictionary) -> void:
	_remove(e)


## Takes placed thing `e` out of the world.
func _remove(e: Dictionary) -> void:
	_forget(e)
	world.note_edit(e.cell.x, e.cell.z)


## Lets go of thing `e`: its cells are free again, it is told gone (removed).
func _forget(e: Dictionary) -> void:
	scarers.erase(e)
	heaters.erase(e)
	scents.erase(e)
	_unindex(e)
	if is_light(e):
		lights.erase(e)
		removed.emit(e)
		return
	_unblock(e)
	if e.items == chest_items:
		chest_items = null
	things.erase(e)
	var fenced: Array[Vector3i] = []
	if Items.get_item(e.item).get("fence", false):
		for c: Vector3i in _fences.keys():
			if _fences[c] == e:
				_fences.erase(c)
				fenced.append(c)
	removed.emit(e)
	for c in fenced:
		_rejoin_around(c)


## The north-west cell of two by two free cells on ground at one level near the world
## point `p`, the ground under them levelled; y = -1 when there is no such spot.
func spot_near(p: Vector3) -> Vector3i:
	var x := floori(p.x / CELL)
	var z := floori(p.z / CELL)
	var y := _free_at(x, z)
	if y < 0:
		return Vector3i(0, -1, 0)
	_clear(Vector3i(x, y, z))
	return Vector3i(x, y, z)


## The level of the ground of the two by two cells from column x, z when they are free
## (air on solid ground at one level, no other thing there), else -1.
func _free_at(x: int, z: int) -> int:
	var y: int = world.surface_y(x, z)
	if y <= 0:
		return -1
	for dz in 2:
		for dx in 2:
			if world.get_cell(x + dx, y, z + dz) != Mat.AIR or not world.is_solid(x + dx, y - 1, z + dz) \
					or world.blockers.has(Vector3i(x + dx, y, z + dz)):
				return -1
	return y


## Whether nothing hangs over the two by two cells at (x, y, z) or stands between them
## and the camera: no leaves, trunk or rock CAMP_SKY levels up, with a cell round them,
## straight over them (from two levels up) and along the line the view looks down by at
## 3/4 (a level up is a cell south, PixelView, the turn at the start). A thing
## there is seen from the start.
func _open_above(x: int, y: int, z: int) -> bool:
	for dy in range(1, CAMP_SKY + 1):
		var yy := y + dy
		if yy >= world.size_y:
			break
		for dx in range(-1, 3):
			for dz in range(-1, 3):
				if world.get_cell(x + dx, yy, z + dz + dy) != Mat.AIR:
					return false
				if dy >= 2 and world.get_cell(x + dx, yy, z + dz) != Mat.AIR:
					return false
	return true


## Levels the ground under the two by two cells from `corner` and takes the bushes off them.
func _clear(corner: Vector3i) -> void:
	for dz in 2:
		for dx in 2:
			_level_ground(corner + Vector3i(dx, -1, dz))
			_remove_bush(corner + Vector3i(dx, 0, dz))


## Ground cell `cell` made level for what the world itself sets down there (WildlifeHomes).
func level_ground(cell: Vector3i) -> void:
	_level_ground(cell)


## Makes the ground ready for thing `item` whose cells are `cells`: level under it, no bush in it (for a tile of the floor:
## over it).
func _ready_ground(item: String, cells: Array) -> void:
	var tile := rest_of(item) == ON_FLOOR
	for c: Vector3i in cells:
		var floor_cell := c if tile else c + Vector3i.DOWN
		# What only takes its cell (a cup on a trunk, a ball) needs no level ground.
		if not is_soft(Items.get_item(item)) and world.is_solid(floor_cell.x, floor_cell.y, floor_cell.z):
			_level_ground(floor_cell)
		if tile and world.get_cell(c.x, c.y, c.z) == Mat.GRASS:
			# Grass would grow through it: it lies on bare earth, no more the land's own, which does not green over again.
			world.set_material(c.x, c.y, c.z, Mat.DIRT)
			world.set_natural(c.x, c.y, c.z, false)
			world.note_edit(c.x, c.z)
			cell_changed.emit(c)
		_remove_bush(floor_cell + Vector3i.UP)


## Things stand on level ground: a slope under them becomes a whole cube.
func _level_ground(cell: Vector3i) -> void:
	if world.slope_mask(cell.x, cell.y, cell.z) != WorldData.FULL:
		world.set_natural(cell.x, cell.y, cell.z, false)
		cell_changed.emit(cell)


## Takes the bush on `cell` out of the world.
func _remove_bush(cell: Vector3i) -> void:
	if not world.bushes.has(cell):
		return
	world.remove_bush(cell)
	cell_changed.emit(cell)


## Sets light `item` down on `cell`, burned `burnt` seconds already, turned `turn` quarters, hanging
## as `hang` says (HANG_NONE standing).
func put_light(item: String, cell: Vector3i, burnt := 0.0, turn := 0, hang := HANG_NONE) -> Dictionary:
	var e := {"item": item, "cell": cell, "burnt": burnt, "light": true, "items": null, "lit": true}
	if turn != 0:
		e.turn = turn
	if hang != HANG_NONE:
		e.hang = hang
	lights.append(e)
	_index(e)
	_note_scarer(e)
	added.emit(e)
	return e


func _note_scarer(e: Dictionary) -> void:
	var item := Items.get_item(e.item)
	if item.get("scares", 0.0) > 0.0 or item.get("scares_birds", 0.0) > 0.0:
		scarers.append(e)
	if item.get("heats", 0.0) > 0.0 and is_light(e):
		heaters.append(e)
	if item.get("scents", 0.0) > 0.0 and is_light(e):
		scents.append(e)


## The light standing in `cell`, {} for none.
func light_at(cell: Vector3i) -> Dictionary:
	var here: Array = _light_cells.get(cell, [])
	return here[0] if not here.is_empty() else {}


## The things that may fill a cell of the columns from `lo` to `hi` (x and z of cells, both
## ends in): those whose north-west cell lies within `widest` cells west and north of them,
## from the index's chunks (the order of `things` within a chunk, chunk by chunk).
func near(lo: Vector2i, hi: Vector2i) -> Array:
	var from := Vector2i(lo.x - widest + 1, lo.y - widest + 1)
	var c0 := _chunk_of(from.x, from.y)
	var c1 := _chunk_of(hi.x, hi.y)
	var out := []
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			for e: Dictionary in _chunks.get(Vector2i(cx, cz), []):
				var at: Vector3i = e.cell
				if at.x >= from.x and at.x <= hi.x and at.z >= from.y and at.z <= hi.y:
					out.append(e)
	return out


## The things of `role` ("fires", "beds", "seated", "traps", "greenhouses", "tables", "openings", "lairs", "wrecks") whose north-west cell lies
## from `widest` cells west and north of `lo` to `hi` (as near, by the role's own chunks).
func near_role(role: String, lo: Vector2i, hi: Vector2i) -> Array:
	var chunks: Dictionary = _role_chunks[role]
	var out := []
	if chunks.is_empty():
		return out
	var from := Vector2i(lo.x - widest + 1, lo.y - widest + 1)
	var c0 := _chunk_of(from.x, from.y)
	var c1 := _chunk_of(hi.x, hi.y)
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			for e: Dictionary in chunks.get(Vector2i(cx, cz), []):
				var at: Vector3i = e.cell
				if at.x >= from.x and at.x <= hi.x and at.z >= from.y and at.z <= hi.y:
					out.append(e)
	return out


## The things of `role` (see near_role) round world point `c` in cells: their north-west
## cell within `reach` cells of it (and a thing's square more west and north).
func role_round(role: String, c: Vector3, reach: float) -> Array:
	return near_role(role, Vector2i(floori(c.x - reach) - 1, floori(c.z - reach) - 1),
		Vector2i(ceili(c.x + reach), ceili(c.z + reach)))


## The lights set down in the chunks of the index that reach within `reach` cells of cell point `c`, each way.
func lights_round(c: Vector3, reach: float) -> Array:
	var out := []
	if _light_chunks.is_empty():
		return out
	var lo := _chunk_of(floori(c.x - reach), floori(c.z - reach))
	var hi := _chunk_of(floori(c.x + reach), floori(c.z + reach))
	for cz in range(lo.y, hi.y + 1):
		for cx in range(lo.x, hi.x + 1):
			out.append_array(_light_chunks.get(Vector2i(cx, cz), []))
	return out


## The things and the lights whose north-west cell lies in chunk `key` of the world (WorldData.chunk_key): told to a
## client with the chunk (PlayerLink), let go with it (RemotePlaced).
func in_chunk(key: Vector2i) -> Array:
	var side := WorldData.CHUNK / INDEX_CHUNK
	var out := []
	for index: Dictionary in [_chunks, _light_chunks]:
		for z in side:
			for x in side:
				out.append_array(index.get(key * side + Vector2i(x, z), []))
	return out


## The chunk of the index (INDEX_CHUNK cells a side) cell column `x`, `z` is in.
static func _chunk_of(x: int, z: int) -> Vector2i:
	return Vector2i(floori(x / float(INDEX_CHUNK)), floori(z / float(INDEX_CHUNK)))


## Puts thing or light `e` into the index (see _at).
func _index(e: Dictionary) -> void:
	e.key = e.cell if is_light(e) or is_rope(e) else key_at(e.item, e.cell, int(e.get("turn", 0)))
	if is_light(e):
		_add_to(_light_cells, e.cell, e)
		_add_to(_light_chunks, _chunk_of(e.cell.x, e.cell.z), e)
		return
	_add_to(_at, e.cell, e)
	_add_to(_keys, e.key, e)
	var chunk := _chunk_of(e.cell.x, e.cell.z)
	_add_to(_chunks, chunk, e)
	if is_fire(e):
		fires.append(e)
		_add_to(_role_chunks.fires, chunk, e)
	if is_bed(e):
		beds.append(e)
		_add_to(_role_chunks.beds, chunk, e)
	if is_seat(e):
		seated.append(e)
		_add_to(_role_chunks.seated, chunk, e)
	if is_opening(e.item):
		_add_to(_role_chunks.openings, chunk, e)
	if is_greenhouse(e):
		_add_to(_role_chunks.greenhouses, chunk, e)
	var rec := Items.get_item(e.item)
	if e.items != null and (float(rec.get("trap", 0.0)) > 0.0 or float(rec.get("fish_trap", {}).get("chance", 0.0)) > 0.0 or rec.get("night_catch", {}).get("item", "") != ""):
		traps.append(e)
		_add_to(_role_chunks.traps, chunk, e)
	if e.items != null:
		stores.append(e)
		if float(Items.get_item(e.item).get("hive", {}).get("days", 0.0)) > 0.0:
			hives.append(e)
		if rec.get("feeder", false):
			feeders.append(e)
		if rec.get("nest", false) or int(rec.get("coop", 0)) > 0:
			nests.append(e)
	if rec.get("lair", false):
		lairs.append(e)
		_add_to(_role_chunks.lairs, chunk, e)
	if rec.get("wreck", false):
		wrecks.append(e)
		_add_to(_role_chunks.wrecks, chunk, e)
	if is_big_trap(e):
		big_traps.append(e)
		if not e.sprung:
			for c: Vector3i in cells_of(e):
				set_traps[Vector2i(c.x, c.z)] = e
	if is_catcher(e):
		catchers.append(e)
	if e.has("top"):
		tables.append(e)
		_add_to(_role_chunks.tables, chunk, e)
	if e.has("melt"):
		snows.append(e)
	if e.has("rope"):
		ropes.append(e)
	if ZipLine.is_post(e):
		posts[ZipLine.tip(e)] = e
	if is_cup(e):
		cups.append(e)
	if Ivy.is_ivy(e):
		ivies.append(e)
		_add_to(_role_chunks.ivies, chunk, e)
	if TubTrees.is_tub(e):
		tubs.append(e)
	if is_ball(e):
		balls[e.cell] = e
	if is_tile(e):
		tiles.append(e)


## Takes thing or light `e` out of the index.
func _unindex(e: Dictionary) -> void:
	if is_light(e):
		_take_from(_light_cells, e.cell, e)
		_take_from(_light_chunks, _chunk_of(e.cell.x, e.cell.z), e)
		return
	_take_from(_at, e.cell, e)
	_take_from(_keys, e.key, e)
	var chunk := _chunk_of(e.cell.x, e.cell.z)
	_take_from(_chunks, chunk, e)
	for list: Array in [fires, beds, seated, stores, catchers, snows, traps, hives, feeders, nests, tables, ropes, cups, ivies, tubs, tiles, lairs, wrecks, big_traps]:
		_drop(list, e)
	if is_big_trap(e):
		for c: Vector3i in cells_of(e):
			if is_same(set_traps.get(Vector2i(c.x, c.z)), e):
				set_traps.erase(Vector2i(c.x, c.z))
	if not posts.is_empty() and is_same(posts.get(ZipLine.tip(e)), e):
		posts.erase(ZipLine.tip(e))
	if is_same(balls.get(e.cell), e):
		balls.erase(e.cell)
	for role: String in _role_chunks:
		if _role_chunks[role].has(chunk):
			_take_from(_role_chunks[role], chunk, e)


## Builds the index anew from `things` and `lights` (the items read anew may be fires,
## beds or seats otherwise, their squares wider).
func _reindex() -> void:
	_at = {}
	_keys = {}
	_light_cells = {}
	_chunks = {}
	_light_chunks = {}
	fires = []
	beds = []
	seated = []
	stores = []
	catchers = []
	snows = []
	traps = []
	hives = []
	feeders = []
	nests = []
	tables = []
	ropes = []
	posts = {}
	cups = []
	ivies = []
	tubs = []
	tiles = []
	lairs = []
	wrecks = []
	big_traps = []
	set_traps = {}
	balls = {}
	_role_chunks = {"fires": {}, "beds": {}, "seated": {}, "traps": {}, "greenhouses": {}, "tables": {}, "openings": {}, "lairs": {}, "wrecks": {}, "ivies": {}}
	for e: Dictionary in things + lights:
		_index(e)


static func _add_to(index: Dictionary, key: Variant, e: Dictionary) -> void:
	if not index.has(key):
		index[key] = []
	index[key].append(e)


static func _take_from(index: Dictionary, key: Variant, e: Dictionary) -> void:
	var list: Array = index.get(key, [])
	_drop(list, e)
	if list.is_empty():
		index.erase(key)


## Takes `e` itself (not one equal to it) out of `list`.
static func _drop(list: Array, e: Dictionary) -> void:
	for i in list.size():
		if is_same(list[i], e):
			list.remove_at(i)
			return


## Whether thing record `t` is still among the placed things.
func has_thing(t: Dictionary) -> bool:
	return things.has(t)


## Whether thing or light `e` itself still stands (the index at its cell holds it; has_thing goes
## over every thing and takes an equal one).
func stands(e: Dictionary) -> bool:
	for index: Dictionary in [_at, _light_cells]:
		for t: Dictionary in index.get(e.cell, []):
			if is_same(t, e):
				return true
	return false
