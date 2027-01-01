extends RefCounted
## Placed things, part 1 of a chain (placed_kinds ← placed_store ← placed_spots ← placed_build ←
## placed_fires ← placed; callers preload placed.gd, see it for the whole): what a kind of thing
## is by its item (is_fire, is_door, is_opening, ...), the shapes of the models (footprints,
## voxels turned, opened, shut) and the records saved. Static, read from the content; a part calls
## only itself and the parts before it.

const Mat := preload("res://src/shared/content/materials.gd")
const Items := preload("res://src/shared/content/items.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Eaves := preload("res://src/shared/world/eaves.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const Carvings := preload("res://src/shared/game/people/carvings.gd")
const Statues := preload("res://src/shared/game/people/statues.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const BoardParty := preload("res://src/shared/game/people/board_party.gd")
const CardParty := preload("res://src/shared/game/people/card_party.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const Ivy := preload("res://src/shared/game/placed/ivy.gd")
const Vines := preload("res://src/shared/game/placed/vines.gd")
const Hedges := preload("res://src/shared/game/placed/hedges.gd")
const TubTrees := preload("res://src/shared/game/placed/tub_trees.gd")
const CELL := WorldData.CELL
## The campfire of the camp by the spawn of a new world (see Starts), the place to come
## back to after death.
const CAMPFIRE := "core:campfire"
const MELT_STAGES := 4
## How high a fence, a wicket or a gate is solid, in cells over its floor: over the
## jump of a body (Body.JUMP_SPEED, about 1.45 cells), so nothing jumps it.
const FENCE_TOP := 2.0
## The longest key a sign's line keeps whole (see sign_text).
const SIGN_KEY_MOST := 40
## How a thing set down rests (see _fits): on solid ground; anywhere, over air too, as
## blocks are laid (stairs); on the ground or on a ladder under it (a ladder); in a floor,
## a solid cell beside it (a hatch); against a wall, a solid cell beside it at its level
## (a sign hung on a wall, turned its back to it, see wall_turn); on the bottom of water a
## cell deep, air over it (a fish trap, an item's `in_water`); on the trunk of a grown tree that
## gives sap, its back to it, a thing a tree (a cup, an item's `taps`; PlacedSpots.sap_beside, Taps); over a pit as wide
## as itself and PIT_DEEP cells deep, solid ground round it (the cover of a pit, an item's `big_trap`; PlacedSpots._over_pit); in soil at
## the foot of a wall, its back to it (an ivy, an item's `climbs`; Ivy.earth); in the top of a floor, flush with it, its cells the
## solid cells of the floor themselves (a mosaic tile, an item's `mosaic`; PlacedSpots._floor_spot): what stands there stands on it.
const ON_GROUND := 0
const ANYWHERE := 1
const ON_LADDER := 2
const IN_FLOOR := 3
const ON_WALL := 4
const IN_WATER := 5
const ON_TRUNK := 6
const OVER_PIT := 7
const AT_FOOT := 8
const ON_FLOOR := 9
## How a light set down hangs (its record's `hang`, backlog 2з item 4): HANG_NONE stands on
## the ground; 1 to 4 hangs on the wall on side SIDES[hang - 1] of its cell (an iron bracket);
## HANG_CEILING hangs on a chain from the ceiling over its cell. Which an item may: its
## `light_hangs` (hangs_on).
const HANG_NONE := 0
const HANG_CEILING := 5
## How near (cells, from the sign's middle) the text of a sign is shown over it.
const SIGN_READ := 3.0
## The longest name a cross keeps, and the most counts of a life (Character.grave_of).
const GRAVE_NAME := 32
const GRAVE_COUNTS := 16
## How far from its north-west cell (cells, each way) the blocks an opening remembers it
## cut may lie (cut_from_list): the biggest door or window is three cells across.
const CUT_REACH := 4
## Thing `e` (see things) was placed, as the save had it or anew.
signal added(e: Dictionary)
## Thing `e` was taken out of the world.
signal removed(e: Dictionary)
## Campfire `e` was put out or lit again (its `lit`).
signal lit_changed(e: Dictionary)
## What campfire `e` has left to burn (its `fuel`) changed: it was fed, or another
## FUEL_TELL seconds of it burned.
signal fuel_changed(e: Dictionary)
## The water rain catcher `e` holds (its `water`) changed: it was drawn from, or another
## WATER_TELL of rain ran in.
signal water_changed(e: Dictionary)
## Thing of snow `e` melted down to a new stage (melt_stage; see melt).
signal melt_changed(e: Dictionary)
## Thing of snow `e` melted away: gone (removed), its item's `melts_to` left on its cell
## (WorldActions.leave_melted).
signal melted(e: Dictionary)
## Campfire `e` burnt down to its end (not put out): it leaves its `ashes`
## (WorldActions.leave_ashes).
signal burnt_down(e: Dictionary)
## Door `e` was opened or shut (its `open`).
signal opened(e: Dictionary)
## Bell `item` was rung by player `by` (their Player.id, 0 for none): `e` itself or a thing on table `e`; the server tells
## the players within its `bell.reach` (PlayerLink._on_rang).
signal rang(e: Dictionary, by: int, item: String)
## Ball `e` was kicked where it is, at `at` (world units), and rolls at `way` (cells a second) (Balls).
signal kicked(e: Dictionary, at: Vector3, way: Vector2)
## A cell under a thing was levelled or a bush there taken away: its chunks change.
signal cell_changed(cell: Vector3i)
## Blocks cut out of a wall by a door or a window, or spare ones of an opening moved, were
## laid on the ground in chunk `key` (WorldData.drops): told on as
## WorldActions.drops_changed (Session; 2026-12-03 audit GAME-107).
signal drops_changed(key: Vector2i)
## Works are done in station `e` whose makers have not had their points (Inventory.finished): said again at each step of
## the stores (Placed.step_spoil) until they have, as a maker may be away (Session._pay_makers).
signal worked(e: Dictionary)
## Fence `e` joins its neighbours anew (its `join` changed): drawn again.
signal joined(e: Dictionary)
## Thing `e` of a client's copy, known from afar (far_record) till now, was told in full, or whose it is (`whose`: its
## `by` came) (RemotePlaced): what draws it and tells of it looks at it again.
signal renewed(e: Dictionary, whose: bool)
## The cells a side of the square a thing of a prop kind takes (see read_footprints):
## kind -> n; 2 for a kind not read.
static var sizes := {}
## The middle of the cells a thing of a prop kind fills, shut, for each turn, in cells from
## the north-west corner of its square across the ground: kind -> [Vector2 for turn 0, 1,
## 2, 3] (see center: a window three cells wide in the north row of its square is tapped
## and heard there, not in the square's middle); the square's middle for a kind not read.
static var middles := {}
## Voxels a door's leaf is moved south shut (shut_voxels), from the north edge of its cells
## to the middle of their depth.
const DOOR_SHUT := 3
const Dice := preload("res://src/shared/game/dice.gd")


## Boxes `boxes` (one per cell, see footprint) raised to FENCE_TOP: a fence's or a gate's.
static func _fenced(boxes: Array) -> Array:
	var out := []
	for b in boxes:
		if b is AABB and b.has_volume():
			b = AABB(b.position, Vector3(b.size.x, FENCE_TOP, b.size.z))
		out.append(b)
	return out


## The solid boxes of a fence joining the sides of bits `join` (see SIDES): its post in
## the middle and a rail to each side joined, FENCE_TOP high, in cell units.
static func fence_boxes(join: int) -> Array:
	var lo := 3.0 / 8.0
	var hi := 5.0 / 8.0
	var out: Array[AABB] = [AABB(Vector3(lo, 0.0, lo), Vector3(hi - lo, FENCE_TOP, hi - lo))]
	if join & 1:
		out.append(AABB(Vector3(lo, 0.0, 0.0), Vector3(hi - lo, FENCE_TOP, hi)))
	if join & 2:
		out.append(AABB(Vector3(lo, 0.0, lo), Vector3(1.0 - lo, FENCE_TOP, hi - lo)))
	if join & 4:
		out.append(AABB(Vector3(lo, 0.0, lo), Vector3(hi - lo, FENCE_TOP, 1.0 - lo)))
	if join & 8:
		out.append(AABB(Vector3(0.0, 0.0, lo), Vector3(hi, FENCE_TOP, hi - lo)))
	return out


## True for a fence (an item with `fence` that is no door): it joins those beside it.
static func is_fence(e: Dictionary) -> bool:
	if is_light(e):
		return false
	var item := Items.get_item(e.item)
	return item.get("fence", false) and not item.get("door", false)


## True for a ladder (an item with `ladder`): not solid, climbed (WorldData.ladders).
static func is_ladder(e: Dictionary) -> bool:
	return not is_light(e) and (Items.get_item(e.item).get("ladder", false) or e.has("rope"))


## True for a rope with a grappling hook left hanging (Ropes): an item with `rope`, its record's `rope` the
## cells it hangs, from its hook down to its own cell (the lowest); those cells are climbed as a ladder's.
static func is_rope(e: Dictionary) -> bool:
	return not is_light(e) and e.has("rope")


## The cells rope `e` hangs in, from its own (the lowest) up; a ladder's its own one.
static func ladder_cells(e: Dictionary) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for y in maxi(1, int(e.get("rope", 1))):
		out.append(e.cell + Vector3i(0, y, 0))
	return out


## How item `id` rests when set down (ON_GROUND, ANYWHERE, ON_LADDER, IN_FLOOR, ON_WALL, IN_WATER, ON_TRUNK, OVER_PIT, AT_FOOT, ON_FLOOR).
static func rest_of(id: String) -> int:
	var item := Items.get_item(id)
	if item.get("steps", false):
		return ANYWHERE
	if item.get("ladder", false):
		return ON_LADDER
	if item.get("hatch", false):
		return IN_FLOOR
	if item.get("mosaic", false):
		return ON_FLOOR
	if float(item.get("climbs", 0.0)) > 0.0:
		return AT_FOOT
	if item.get("wall", false):
		return ON_WALL
	if item.get("in_water", false):
		return IN_WATER
	if int(item.get("taps", 0)) > 0:
		return ON_TRUNK
	if item.get("big_trap", "") == "pit":
		return OVER_PIT
	return ON_GROUND


## Whether thing `e` is a tile laid into the floor (ON_FLOOR): its cells are the floor's, it takes no room.
static func is_tile(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.item).get("mosaic", false)


## Whether thing `id` hangs with its back to what holds it: a wall (ON_WALL, AT_FOOT) or a trunk (ON_TRUNK).
static func hangs_back(id: String) -> bool:
	return rest_of(id) in [ON_WALL, ON_TRUNK, AT_FOOT]


## Whether thing `item` (an item's record) takes its cell but stops no body: a cup on a trunk, a ball on the ground
## (its cell holds no boxes, WorldData.blockers: nothing else is set down or built there), an ivy's root.
static func is_soft(item: Dictionary) -> bool:
	return float(item.get("climbs", 0.0)) > 0.0 or int(item.get("taps", 0)) > 0 or float(item.get("ball", 0.0)) > 0.0


## Whether thing `e` is a trap for large beasts (an item's `big_trap`: the cover of a pit, a noose), and whether it is a pit's.
static func is_big_trap(e: Dictionary) -> bool:
	return e.has("sprung")


static func is_pit(e: Dictionary) -> bool:
	return is_big_trap(e) and Items.get_item(e.item).big_trap == "pit"


## Where the rope of the big snare `e` goes from once it went off, in world units: the top of its stem.
static func rope_from(e: Dictionary) -> Vector3:
	var v := Vector3(turn_voxels([SNARE_TIP], size_of(e.item) * 8, int(e.get("turn", 0)))[0]) + Vector3(0.5, 0.5, 0.5)
	return (Vector3(e.cell) + v / 8.0) * CELL


## The voxel levels item `item` bears things at, lowest first: its `tabletop` and its `shelves`; [] for none.
static func top_levels(item: String) -> Array:
	var rec := Items.get_item(item)
	var top: int = rec.get("tabletop", 0)
	if top <= 0:
		return []
	var levels: Array = [top]
	for y in rec.get("shelves", []):
		levels.append(int(y))
	return levels


## The cells a side of the square thing `item` (an item id with a `prop`) takes.
static func size_of(item: String) -> int:
	return sizes.get(Items.get_item(item).get("prop", "none"), 2)


## Voxels `voxels` of a model on a square `side` voxels across turned `turn` quarters
## clockwise seen from above (see sizes), in the same square.
static func turn_voxels(voxels, side: int, turn: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for p: Vector3i in voxels:
		var q := p
		for i in posmod(turn, 4):
			q = Vector3i(side - 1 - q.z, q.y, q.x)
		out.append(q)
	return out


## Voxels `voxels` of a door's model on a square `side` voxels across swung open: its
## leaf, standing along the north edge of its square when shut, turned on the hinge at
## its north-west corner to stand along the west edge (x and z swap). A door two cells
## wide or more has two leaves, each half its width: the west one swings so, the east one
## on the hinge at the north-east corner to stand along the east edge.
static func open_voxels(voxels, side := 8) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for p: Vector3i in voxels:
		if side >= 16 and p.x >= side / 2:
			out.append(Vector3i(side - 1 - p.z, p.y, side - 1 - p.x))
		else:
			out.append(Vector3i(p.z, p.y, p.x))
	return out


## Voxels `voxels` of the model of a door of item `id` on a square `side` voxels across
## swung open (see open_voxels): a wicket's or a gate's leaf (`fence`), shut in the middle
## of the depth of its cells, turned on the hinge at its outer end out to the south, into
## the cell before it (open, it is solid nowhere); a hatch's lid (`hatch`), lying at the
## top of its cell, stood up on the hinge at its north edge into the cell over it.
static func swung_voxels(id: String, voxels, side := 8) -> Array[Vector3i]:
	var item := Items.get_item(id)
	if not item.get("fence", false) and not item.get("hatch", false):
		return open_voxels(voxels, side)
	var out: Array[Vector3i] = []
	for p: Vector3i in voxels:
		if item.get("hatch", false):
			out.append(Vector3i(p.x, 8 + p.z, 7 - p.y))
		elif side >= 16 and p.x >= side / 2:
			out.append(Vector3i(side - 1 - (p.z - 3), p.y, 4 + (side - 1 - p.x)))
		else:
			out.append(Vector3i(p.z - 3, p.y, 4 + p.x))
	return out


## The middle of the cells boxes `boxes` (one per cell of a square `n` across, see
## footprint) fill, in cells from the square's north-west corner across the ground.
static func _middle(boxes: Array, n: int) -> Vector2:
	var sum := Vector2.ZERO
	var count := 0
	for i in boxes.size():
		if boxes[i] is Array or boxes[i].has_volume():
			sum += Vector2(i % n, i / n) + Vector2(0.5, 0.5)
			count += 1
	return sum / count if count > 0 else Vector2(n, n) * 0.5


## Where a body sits on a seat of the voxels `voxels` (a square `n` cells across, see
## footprint), in each of its cells: the middle of the columns there as high as the seat's
## most columns stand (its seat, not a chair's back or legs) across the ground, and that
## height (y), in cells from the cell's corner; Vector3.INF where the cell has none.
static func seat_spots(voxels, n: int) -> Array:
	var tops := {}
	for p: Vector3i in voxels:
		var key := Vector2i(p.x, p.z)
		tops[key] = maxi(tops.get(key, 0), p.y + 1)
	var counts := {}
	for top: int in tops.values():
		counts[top] = counts.get(top, 0) + 1
	var seat := 0
	for top: int in counts:
		if counts[top] > counts.get(seat, 0) or counts[top] == counts.get(seat, 0) and top < seat:
			seat = top
	var sums := []
	sums.resize(n * n)
	sums.fill(Vector3.ZERO)
	for key: Vector2i in tops:
		if tops[key] != seat or key.x < 0 or key.y < 0 or key.x >= n * 8 or key.y >= n * 8:
			continue
		var i := (key.y >> 3) * n + (key.x >> 3)
		sums[i] += Vector3(key.x & 7, 1.0, key.y & 7)
	var out := []
	for i in n * n:
		var s: Vector3 = sums[i]
		out.append(Vector3((s.x / s.y + 0.5) / 8.0, seat / 8.0, (s.z / s.y + 0.5) / 8.0) if s.y > 0.0 else Vector3.INF)
	return out


## The turn of a thing set down by one looking along `step` (a facing step): its front
## to them.
static func turn_facing(step: Vector2i) -> int:
	if absi(step.x) > absi(step.y):
		return 1 if step.x > 0 else 3
	return 2 if step.y > 0 else 0


## The voxels of the model in `img` (see footprint_of_image).
## Voxels `voxels` of the model of item `rec` as it stands shut: a door's leaf, drawn at the
## north edge of its row of cells (z 0, 1; open_voxels swings it from there against the
## jamb), moves DOOR_SHUT voxels south, to the middle between the faces of the wall it stands
## in, as a window's is drawn (user 2026-11-27). A hatch, a wicket and a gate as drawn.
static func shut_voxels(rec: Dictionary, voxels: Array[Vector3i]) -> Array[Vector3i]:
	if not is_wall_door(rec):
		return voxels
	var out: Array[Vector3i] = []
	for p: Vector3i in voxels:
		out.append(p + Vector3i(0, 0, DOOR_SHUT))
	return out


## Whether item `rec` is a door set into a wall (not a hatch, a wicket or a gate).
static func is_wall_door(rec: Dictionary) -> bool:
	return rec.get("door", false) and not rec.get("hatch", false) and not rec.get("fence", false)


static func voxels_of_image(img: Image) -> Array[Vector3i]:
	var voxels: Array[Vector3i] = []
	var size := img.get_height()
	if size > 0 and img.get_width() % size == 0:
		for y in img.get_width() / size:
			for z in size:
				for x in size:
					if img.get_pixel(y * size + x, z).a > 0.0:
						voxels.append(Vector3i(x, y, z))
	return voxels


## The boxes a thing on `n` by `n` cells of the voxels `voxels` (Vector3i each, an Array
## or the keys of a Dictionary, 8 voxels a cell, from the north-west cell's corner) takes
## in each of its cells, for WorldData.blockers: row by row from the north-west
## ([north-west, north-east, south-west, south-east] for two by two), each in cell units
## from that cell's corner, with no size where it leaves the cell empty. A layer much
## smaller than the one under it (a flint lying on a workbench) is left out of the box's
## top, so it does not lift the player off the planks. With `steps` a cell's box is an
## Array of a box for each quarter of it the voxels fill, as high as they stand there:
## the steps of stairs that a body walks up.
static func footprint(voxels, n := 2, steps := false) -> Array:
	var per := 4 if steps else 1
	var parts := []
	for i in n * n * per:
		parts.append([])
	for p: Vector3i in voxels:
		if p.x < 0 or p.z < 0 or p.x >= n * 8 or p.z >= n * 8:
			continue
		var i := ((p.z >> 3) * n + (p.x >> 3)) * per
		if steps:
			i += ((p.z >> 2) & 1) * 2 + ((p.x >> 2) & 1)
		parts[i].append(p)
	var out := []
	for i in n * n:
		if not steps:
			out.append(_box_of(parts[i]))
			continue
		var boxes: Array[AABB] = []
		for k in 4:
			var box := _box_of(parts[i * 4 + k])
			if box.has_volume():
				boxes.append(box)
		out.append(boxes if not boxes.is_empty() else AABB())
	return out


## The box of voxels `voxels` all in one cell, in cell units from its corner (see
## footprint); no size for none.
static func _box_of(voxels: Array) -> AABB:
	if voxels.is_empty():
		return AABB()
	var lo := Vector3i(8, 0, 8)
	var hi := Vector3i.ZERO
	var layers := {}
	for p: Vector3i in voxels:
		var q := Vector3i(p.x & 7, 0, p.z & 7)
		lo = lo.min(q)
		hi = hi.max(q + Vector3i(1, 0, 1))
		layers[p.y] = layers.get(p.y, 0) + 1
	var size := (hi - lo).max(Vector3i.ZERO)
	var top := 0
	for y: int in layers:
		if y + 1 > top and layers[y] * 4 >= layers.get(y - 1, 0):
			top = y + 1
	return AABB(Vector3(lo.x, 0, lo.z) / 8.0, Vector3(size.x, top, size.z) / 8.0)


## True for a fire (its item's `fire`: what burns, see put_out and light).
static func is_fire(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("fire", {}).get("here", false)


## True for a fire in a hearth of its own (a fire whose item has a `model`: a fireplace):
## solid by its model, its flames inside it burn nobody, and put out it is taken up
## whole as the other things are (see take_up); a campfire is drawn by the client and
## only destroyed.
static func is_hearth(e: Dictionary) -> bool:
	var item := Items.get_item(e.item)
	return item.get("fire", {}).get("here", false) and item.get("model", "") != ""


## The cells round a thing's square of `n` by `n` cells, from its north-west one, where
## a body coming back to it is set: east first, as by the start's campfire.
static func beside(n: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for z in n:
		out.append(Vector3i(n, 0, z))
	for x in n:
		out.append(Vector3i(x, 0, n))
	for z in n:
		out.append(Vector3i(-1, 0, z))
	for x in n:
		out.append(Vector3i(x, 0, -1))
	return out


## Thing `e` as plain data (a client is told it so, the save adds to it: saved): {"item", "cell": [x, y, z], "items" what it
## holds (Inventory.to_dict) if it stores, "out" true for a fire put out, "fuel" the
## seconds a fire has left, "warm" those its stone warms on (stone_warmth), "water" a rain catcher holds, "sap" the portions run into a cup (Taps), "honey" and "bloom" a beehive's (Hives), "melt" how far a thing of snow has melted (0..1), "by" who put it from their bag, "turn" when it is turned,
## "open" for a door open, "wreath" the wreath hung on a door, "shutters" those of a window (shutters_of), "top" and "top_lit" a table's things (Placed.tap_top), "top_since" the game day each that wilts was set there (Placed.wilt), "stuck" what sticks in a target (Placed.stick), "books" the books on a bookcase (Placed.shelve), "guest" which of them are guest books (a bit each, Placed.guest_book), "notes" the notes on a board ("" an empty place, Placed.pin_note), "parties" the board and card games on it (BoardParty, CardParty), "text" for a sign written or a thing dyed, "mark" the signature of whoever made it (Marks), "quality" how good such a thing came out when not plain, "grave" for a cross,
## "cut" for an opening: the blocks it took out, see cut_from_list, "set_day" the game day it was set down on (Placed.put), "empty" the days a beast's home has stood with nobody in it, "laid" the game day the last egg was laid in it}.
## The numbers of a thing's record a save keeps (record, more_of): field -> the step it is
## rounded to, 0 for a whole number. Each is kept when the thing has it, `turn` and `top_lit` when not 0.
const SAVED_NUMBERS := {"fuel": 0.1, "water": 0.1, "melt": 0.001, "by": 0.0, "turn": 0.0, "top_lit": 0.0, "guest": 0.0, "honey": 0.01, "bloom": 0.01, "rope": 0.0, "warm": 1.0, "set_day": 0.0, "quality": 0.0,
	"sap": 0.001, "empty": 0.01, "laid": 0.01}
## When a fire was last lit and when it went out, by the seconds its world has run (Placed.burned). Only the save keeps
## them (saved, more_of): they say nothing to a client nor in another world, so a thing's record is without them.
const FIRE_TIMES := ["lit_at", "out_at"]
## How deep (cells) the pit under a trap's cover is at least: no beast steps up two (Wildlife.MAX_STEP).
const PIT_DEEP := 2
## The longest way a zip line's rope may have along each axis, in voxels (`zip` of a post's record).
const ZIP_MOST := 1024.0
## The voxel of the big snare's model (sprung) its rope goes from (tools/art/voxels/voxel_hunt_art.gd).
const SNARE_TIP := Vector3i(5, 13, 5)


## What thing `id` from the bag is set down as at a tap on the face `face` (Placed.SIDES' index of the
## side tapped, -1 the top or none): a rug tapped onto the side of a wall hangs there as its
## `hangs_as` (user's pick 2026-12-17, 6Б), a statue that shows `text` as the twin its beast fits on (Statues), else itself.
static func put_as(id: String, face: int, text := "") -> String:
	if text != "" and Statues.is_statue(id):
		return Statues.item_for(id, text)
	var to: String = Items.get_item(id).get("hangs_as", "")
	return Items.get_item(to).id if face >= 0 and to != "" and Items.has(to) else Items.get_item(id).id


## What the first thing `id` in bag `inv` says (its slot's text), the one the build mode sets down.
static func first_text(inv, id: String) -> String:
	for s in inv.slots:
		if s != null and s[0] == id:
			return Marks.own(inv.text_of(s))
	return ""


## What thing `id` set down goes back into the bag as: a rug hung on a wall as its `lies_as` (put_as), else
## itself.
static func taken_down_as(id: String) -> String:
	var to: String = Items.get_item(id).get("lies_as", "")
	return Items.get_item(to).id if to != "" and Items.has(to) else id


## What thing `id` on a table goes back into the bag as: its `cleared_to` (a wilted vase emptied, its pot), else
## itself.
static func taken_as(id: String) -> String:
	var to: String = Items.get_item(id).get("cleared_to", "")
	return Items.get_item(to).id if to != "" else id


## The day of the game the plate of thing `id` (an item with `day_plate`) says, its slot's text being `text`; -1 for none.
static func plate_day(id: String, text: String) -> float:
	var day := Marks.own(text)
	return float(day.to_int()) if Items.get_item(id).get("day_plate", false) and day.is_valid_int() else -1.0


## What the plate of the thing on slot `slot` of table `e` says, as a slot of a bag keeps it: the table holds its day as its
## `top_since`; "" for none.
static func plate_text(e: Dictionary, slot: int) -> String:
	var top: Array = e.get("top", [])
	var since: Array = e.get("top_since", [])
	if slot < 0 or slot >= mini(top.size(), since.size()) or not Items.get_item(str(top[slot])).get("day_plate", false) or float(since[slot]) < 0.0:
		return ""
	return str(int(since[slot]))


## The words the thing on slot `slot` of table `e` goes into a bag with: its plate (plate_text), or a music box's melody.
static func top_text(e: Dictionary, slot: int) -> String:
	return tune_at(e, slot).get("t", "") if is_music_box(e, slot) else plate_text(e, slot)


static func record(e: Dictionary) -> Dictionary:
	var c: Vector3i = e.cell
	var d := {"item": e.item, "cell": [c.x, c.y, c.z]}
	if is_light(e):
		d.burnt = e.burnt
		if e.get("turn", 0) != 0:
			d.turn = e.turn
		if hang_of(e) != HANG_NONE:
			d.hang = hang_of(e)
		return d
	if e.items != null:
		d.items = e.items.to_dict()
	if not e.lit:
		d.out = true
	for k: String in SAVED_NUMBERS:
		if e.has(k) and (not k in ["turn", "top_lit", "guest"] or e[k] != 0):
			d[k] = e[k] if SAVED_NUMBERS[k] == 0.0 else snappedf(e[k], SAVED_NUMBERS[k])
	if e.get("open", false):
		d.open = true
	if e.get("sprung", false):
		d.sprung = true
	if e.get("wreath", "") != "":
		d.wreath = e.wreath
	if e.has("shutters"):
		d.shutters = e.shutters.duplicate()
	if e.has("top") and e.top.any(func(id: String) -> bool: return id != ""):
		d.top = e.top.duplicate()
		if e.get("top_since", []).any(func(t: float) -> bool: return t >= 0.0):
			d.top_since = e.top_since.map(func(t: float) -> float: return snappedf(t, 0.001))
	else:
		d.erase("top_lit")
	if not e.get("stuck", []).is_empty():
		d.stuck = e.stuck.duplicate()
	if not e.get("books", []).is_empty():
		d.books = e.books.duplicate()
	if e.get("notes", []).any(func(t: String) -> bool: return t != ""):
		d.notes = e.notes.duplicate()
	if e.get("parties", []).any(func(p: Dictionary) -> bool: return not p.is_empty()):
		d.parties = e.parties.duplicate(true)
	if e.get("tunes", []).any(func(t: Dictionary) -> bool: return not t.is_empty()):
		d.tunes = e.tunes.duplicate(true)
	if e.get("text", "") != "":
		d.text = e.text
	if e.get("mark", "") != "":
		d.mark = e.mark
	if e.has("zip"):
		d.zip = [e.zip.x, e.zip.y, e.zip.z]
	if e.has("grave"):
		d.grave = e.grave.duplicate(true)
	if e.has("cut"):
		var cut: Array = []
		for o: Vector3i in e.cut:
			cut.append([o.x, o.y, o.z, e.cut[o]])
		d.cut = cut
	return d


## Thing `e` as the save keeps it (one of to_list): its record, a fire's times (FIRE_TIMES) and the beast in a trap.
static func saved(e: Dictionary) -> Dictionary:
	var d := record(e)
	for k: String in FIRE_TIMES:
		if e.has(k):
			d[k] = snappedf(e[k], 0.1)
	if not e.get("held", {}).is_empty():
		# The beast in a trap (WildlifeTraps): nobody is told of it, they see it.
		d.held = e.held.duplicate()
	return d


## Thing `e` as a player is told of it from afar, out of the chunks their client holds (PlayerLink): what stands
## where, which way and since what day, the words of a sign and a thing's dye, as much as the map shows and as makes it
## drawn once.
## What it holds, whether it burns or stands open, what lies, hangs or is written on it and who made it are told with
## its chunk (record); who set it down (`by`) only when `own`, theirs or their team's (a compass marks those).
## A light is on no map and has no such record. A fire is always told put out: a cold one costs the client less.
static func far_record(e: Dictionary, own: bool) -> Dictionary:
	var c: Vector3i = e.cell
	var d := {"far": true, "item": e.item, "cell": [c.x, c.y, c.z]}
	for k: String in ["turn", "rope"]:
		if e.get(k, 0) != 0:
			d[k] = e[k]
	if e.has("set_day"):
		d.set_day = e.set_day
	if e.has("zip"):
		d.zip = [e.zip.x, e.zip.y, e.zip.z]
	if is_fire(e):
		d.out = true
	if own and e.has("by"):
		d.by = e.by
	if e.get("text", "") != "" and (is_sign(e) or is_carved(e) or Items.dyeable(e.item) and not Picture.is_canvas(e.item)):
		d.text = e.text
	return d


## The blocks an opening took out (`cut`, see record: [[x, y, z, material id], …]) as a
## save or a copy keeps them: offset -> material id; those of materials no longer known,
## or out of its cells' reach, left out.
static func cut_from_list(list: Array) -> Dictionary:
	var out := {}
	for c in list:
		if not (c is Array and c.size() == 4 and c[3] is String and Mat.index(c[3]) >= 0):
			continue
		var o := Vector3i.ZERO
		var ok := true
		for k in 3:
			if (c[k] is int or c[k] is float and is_finite(c[k])) and absf(c[k]) <= CUT_REACH:
				o[k] = int(c[k])
			else:
				ok = false
		if ok:
			out[o] = c[3]
	return out


## The middle of placed thing `e` in world units: of the cells it fills (see middles), half
## a cell up; for a fire, where its flames burn.
static func center(e: Dictionary) -> Vector3:
	if is_light(e):
		return (Vector3(e.cell) + Vector3(0.5, 0.5, 0.5)) * CELL
	if is_rope(e):
		# The middle of the rope's hang, by the face it hangs on.
		return (Vector3(e.cell) + Vector3(0.5, int(e.rope) * 0.5, 0.5)) * CELL
	var kind: String = Items.get_item(e.item).get("prop", "none")
	var mid: Vector2 = Vector2.ONE * size_of(e.item) * 0.5
	if middles.has(kind):
		mid = middles[kind][e.get("turn", 0)]
	return (Vector3(e.cell) + Vector3(mid.x, 0.5, mid.y)) * CELL


## True for a door (an item with `door`): a tap opens and shuts it (see swing).
static func is_bell(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.item).get("bell", {}).get("reach", 0.0) > 0.0


static func is_door(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.item).get("door", false)


## True for a thing the light of the sun, the moon and the fires shines through: a window
## (an item with `window`), glass in a frame. A shut door, like a wall, keeps it out.
## Not one with its shutters shut.
static func lets_light(e: Dictionary) -> bool:
	return is_window(e) and not e.get("shutters", {}).get("shut", false)


## True for a window (an item with `window`), its shutters shut or not.
static func is_window(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.item).get("window", false)


## The shutters of a window as told or saved (`d`: {"id" their item, "dye" the dye they are dyed with, "back" true for
## those on the north side of the window's unturned model, "shut"}), each field made sure of; {} for none.
static func shutters_of(d: Variant) -> Dictionary:
	if not (d is Dictionary and d.get("id") is String and Items.has(Items.canon(d.id))):
		return {}
	var rec := Items.get_item(Items.canon(d.id))
	if not rec.get("shutters", false):
		return {}
	var dye := str(d.get("dye", ""))
	return {"id": rec.id, "dye": dye if Items.is_dye(dye) and Items.dyeable(rec.id) else "",
		"back": d.get("back", false) is bool and d.get("back", false), "shut": d.get("shut", false) is bool and d.get("shut", false)}


## True for a part of a building taken up at a tap (in the build mode): stairs, a window,
## a fence, a ladder, furniture that stores nothing (a table, a stool, a rug).
static func is_part(e: Dictionary) -> bool:
	var item := Items.get_item(e.item)
	return not is_light(e) and (item.get("steps", false) or item.get("window", false)
		or item.get("ladder", false) or item.get("fence", false) and not item.get("door", false)
		or item.get("furniture", false) and item.get("storage", 0) == 0)


## True for a canvas hung on a wall (an item with `canvas.width`, Picture): painted at a tap
## (paint), its picture kept as its text.
static func is_canvas(e: Dictionary) -> bool:
	return not is_light(e) and Picture.is_canvas(e.item)


## True for a carved pole (an item with `carvings`, Carvings): its beasts are picked at a tap (carve), kept as its text.
static func is_carved(e: Dictionary) -> bool:
	return not is_light(e) and Carvings.is_carved(e.get("item", ""))


## True for a bookcase (an item with `book_spots`): written books stand on it (Placed.shelve), read by anyone near.
static func is_bookcase(e: Dictionary) -> bool:
	return not is_light(e) and book_room(e.get("item", "")) > 0


## How many books bookcase `item` holds: a spot for each four numbers of its `book_spots` (x, y, front, tall).
static func book_room(item: String) -> int:
	return Items.get_item(item).get("book_spots", []).size() / 4


## Whether draughts and chess are played at place `slot` of thing `e` (an item with `board_game`): on a table of its own
## at 0, on a common table where a board stands (BoardGames).
static func is_board(e: Dictionary, slot: int) -> bool:
	return _played_at(e, slot, "board_game")


## Whether cards are played at place `slot` of thing `e` (an item with `card_game`): at a table for them at 0, on a common
## table where a pack lies (CardGames).
static func is_card_place(e: Dictionary, slot: int) -> bool:
	return _played_at(e, slot, "card_game")


## Whether any game is played there.
static func is_played(e: Dictionary, slot: int) -> bool:
	return is_board(e, slot) or is_card_place(e, slot)


static func _played_at(e: Dictionary, slot: int, field: String) -> bool:
	if is_light(e) or slot < 0:
		return false
	if Items.get_item(e.get("item", "")).get(field, false):
		return slot == 0
	var top: Array = e.get("top", [])
	return slot < top.size() and top[slot] != "" and Items.get_item(str(top[slot])).get(field, false)


## How many places of thing `e` have a party: 0 for a thing with no board and no cards.
static func party_room(e: Dictionary) -> int:
	var most: int = maxi(e.get("top", []).size(), 1)
	for slot in most:
		if is_played(e, slot):
			return most
	return 0


## Whether a music box (an item with `music_box`, MusicBoxes) stands on place `slot` of thing `e`.
static func is_music_box(e: Dictionary, slot: int) -> bool:
	var top: Array = e.get("top", [])
	return slot >= 0 and slot < top.size() and top[slot] != "" and Items.get_item(str(top[slot])).get("music_box", "") != ""


## What the music box on place `slot` of `e` keeps (its `tunes`, MusicBoxes), {} for nothing of its own.
static func tune_at(e: Dictionary, slot: int) -> Dictionary:
	var tunes: Array = e.get("tunes", [])
	return tunes[slot] if slot >= 0 and slot < tunes.size() else {}


## True for a board for notes (an item with `note.spots`): anyone near pins written notes on it (Placed.pin_note).
static func is_note_board(e: Dictionary) -> bool:
	return not is_light(e) and note_room(e.get("item", "")) > 0


## How many notes board `item` holds: a place for each four numbers of its `note.spots`.
static func note_room(item: String) -> int:
	return Items.get_item(item).get("note", {}).get("spots", []).size() / 4


## True for a player's note hung on a wall or a trunk (an item with `note`, Notes): read at a tap by anyone.
static func is_note(e: Dictionary) -> bool:
	return not is_light(e) and Notes.is_note(e.get("item", ""))


## True for a collectible card hung on a wall (an item with `card`, CardThings): it is looked at from near by a tap.
static func is_card(e: Dictionary) -> bool:
	return not is_light(e) and CardThings.is_card(e.get("item", ""))


## True for a sign (an item with `sign_lines`): its text is written at a tap (write).
static func is_sign(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.item).get("sign_lines", 0) > 0


## Text `text` as sign `item` holds it (a canvas: its picture, Picture.clean; a thing that can be dyed, Items.dyeable:
## its dye's id): each line a player typed made safe
## (Protocol.clean_text's rules: no control or hiding marks) and cut to its `sign_width`
## letters, at most `sign_lines` lines, the empty lines at the end dropped. A line that
## is a whole key (Lang.is_key, the test world's signs, a bot's) of up to SIGN_KEY_MOST
## letters stays whole: cut, it would show as a broken key. One cut at the sign's width already (a test world saved
## before keys were kept whole, a map that remembers its signs) gets its end back (Lang.mended).
static func sign_text(item: String, text: String) -> String:
	if Picture.is_canvas(item):
		# A canvas's text is its picture (Picture.clean).
		return Picture.clean(item, text)
	if Carvings.is_carved(item):
		# A carved pole's text is its beasts (Carvings.clean).
		return Carvings.clean(item, text)
	if Ivy.climbs(item) > 0.0:
		# An ivy's text is the cells of its wall it was cut from.
		return Ivy.clean(text)
	if int(Items.get_item(item).get("trellis", 0)) > 0:
		# A trellis's text is its vine.
		return Vines.clean(text)
	if Hedges.bush_of(item) != "":
		# A hedge's text is what it is trimmed to and when.
		return Hedges.clean(text)
	if Items.get_item(item).get("tub", {}).get("here", false):
		# A tub's text is its tree.
		return TubTrees.clean(text)
	if Notes.is_note(item):
		# A note's text is its writer and words (Notes.clean_text).
		return Notes.clean_text(item, text)
	if CardThings.is_card(item):
		# A collectible card's text is the card and its grade.
		return CardThings.clean_text(text)
	if Items.get_item(item).get("trophy_board", false):
		# A trophy board's text is its fish: "<fish id>|<grams>|<angler>" (trophy_of), "" empty; or a beast's trophy, its size
		# and who got it, "<item id>|0|" an ordinary one.
		var cut := text.find("|")
		var fish := Items.canon(text.left(cut)) if cut > 0 else ""
		if Items.has(fish) and Specimens.of_beast(fish):
			var fine := Specimens.clean(fish, text.substr(cut + 1))
			return Items.get_item(fish).id + "|" + (fine if fine != "" else "0|")
		var kept := Fishing.clean_trophy(fish, text.substr(cut + 1)) if Items.has(fish) else ""
		return Items.get_item(fish).id + "|" + kept if kept != "" else ""
	if not Specimens.sizes(item).is_empty():
		# A find set down (a fossil) keeps its size and its finder.
		return Specimens.clean(item, text)
	if Items.dyeable(item):
		# A thing dyed keeps its dye's id ("" its own colours; a dye gone from the game too).
		return Items.get_item(Items.canon(text)).id if text != "" and Items.is_dye(Items.canon(text)) else ""
	var rec := Items.get_item(item)
	var most: int = rec.get("sign_lines", 0)
	var width: int = rec.get("sign_width", 20)
	var lines: Array[String] = []
	for line in text.left(most * (maxi(width, SIGN_KEY_MOST) * 4 + 1)).split("\n"):
		if lines.size() >= most:
			break
		var clean := Protocol.clean_text(line, maxi(width, SIGN_KEY_MOST))
		lines.append(clean if Lang.is_key(clean) else Lang.mended(clean) if clean.length() == width else clean.left(width))
	while not lines.is_empty() and lines[-1] == "":
		lines.pop_back()
	return "\n".join(lines)


## True for a trophy board (an item with `trophy_board`, backlog 2г item 16): it holds one trophy fish or a beast's trophy
## (Specimens.of_beast), kept as its text (sign_text, Placed.tap_trophy).
static func is_trophy_board(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.get("item", "")).get("trophy_board", false)


## True for an aquarium (an item with `tank`, backlog 2ад item 9): live fish swim in it, kept as its `top` (Placed.tap_tank).
static func is_tank(e: Dictionary) -> bool:
	return not is_light(e) and int(Items.get_item(e.get("item", "")).get("tank", {}).get("holds", 0)) > 0


## Whether thing `id` is a fish an aquarium may hold: a swimming catch of the group `fish` (a crayfish is none).
static func is_tank_fish(id: String) -> bool:
	return Items.has(id) and Items.get_item(id).id in Items.in_group("fish") and Fishing.fish_kind(Items.get_item(id).id) != ""


## Whether thing `fish` is a fish that aquarium `item` is large enough for (`tank.most`).
static func goes_in_tank(item: String, fish: String) -> bool:
	var most: float = Items.get_item(item).get("tank", {}).get("most", 0.0)
	return is_tank_fish(fish) and (most <= 0.0 or Items.weight(fish) <= most)


## True for a mirror hung on a wall (an item with `mirror`, the "Mirrors" bundle): a tap opens its window, where
## the hair and the face are changed (Placed.at_mirror); a figure in front of it is seen in it (WallMirrors).
static func is_mirror(e: Dictionary) -> bool:
	return not is_light(e) and (Items.get_item(e.get("item", "")).get("mirror", {}).get("frame", []) as Array).size() == 4


## The fish on trophy board `e`: {"fish": its item id, "grams", "angler"}, {} for none. Of a beast's trophy `grams` is its
## size (Specimens), 0 for an ordinary one.
static func trophy_of(e: Dictionary) -> Dictionary:
	var text: String = e.get("text", "")
	var cut := text.find("|")
	if not is_trophy_board(e) or cut <= 0:
		return {}
	var trophy := text.substr(cut + 1)
	return {"fish": text.left(cut), "grams": Fishing.trophy_grams(trophy), "angler": Fishing.trophy_angler(trophy)}


## The text the trophy `on` (trophy_of) has in the bag; "" for an ordinary one of a beast.
static func trophy_line(on: Dictionary) -> String:
	return Fishing.trophy_text(on.grams, on.angler) if int(on.grams) > 0 else ""


## The slot of bag `inv` with the largest beast's trophy `fish` or the heaviest trophy of fish `fish` (Fishing.trophy_text), -1 for none.
static func best_trophy(inv, fish: String) -> int:
	var best := -1
	var most := 0
	if fish != "" and Items.has(fish) and Specimens.of_beast(fish):
		return Specimens.finest(inv.slots, Items.get_item(fish).id)
	if fish == "" or not Items.has(fish) or Items.get_item(fish).get("trophy", 0.0) <= 0.0:
		return -1
	for i in inv.slots.size():
		var s = inv.slots[i]
		if s == null or s[0] != Items.get_item(fish).id:
			continue
		var g := Fishing.trophy_grams(Fishing.clean_trophy(s[0], _slot_text(s)))
		if g > most:
			most = g
			best = i
	return best


## A bag slot's text (Inventory.text_of).
static func _slot_text(s) -> String:
	return s[5] if s != null and s.size() > 5 and s[5] is String else ""


## What a tap holding `held` with bag `inv` does on trophy board `e`: "hang" (the heaviest trophy of the fish in
## the hand onto it, the one there back into the bag), "lighter" (that trophy is no heavier than the one there; a beast's is weighed only
## against another of its kind),
## "look" (at the card of the one there: no trophy in the hand) or "" (nothing: an empty board).
static func trophy_action(e: Dictionary, held: String, inv) -> String:
	var on := trophy_of(e)
	var i := best_trophy(inv, held) if held != "" and inv != null else -1
	if i >= 0:
		var g := Fishing.trophy_grams(_slot_text(inv.slots[i]))
		var other: bool = not on.is_empty() and on.fish != inv.slots[i][0] and (Specimens.of_beast(on.fish) or Specimens.of_beast(held))
		return "hang" if on.is_empty() or other or g > int(on.grams) else "lighter"
	return "" if on.is_empty() else "look"


## True for a cross (an item with `grave`): it tells who died there (see put_grave).
static func is_grave(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.item).get("grave", false)


## True for a boat that sank long ago (its item's `wreck`, Wrecks).
static func is_wreck(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.item).get("wreck", false)


## True for the home of a wild beast (its item's `lair`, WildlifeHomes).
static func is_lair(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.item).get("lair", false)


## Who died at a cross as the cross keeps it (Character.grave_of), whatever a save or the
## server gave: a name of at most GRAVE_NAME letters made safe, a cause, the day, the days
## lived and at most GRAVE_COUNTS counts of that life, numbers only.
static func grave_record(g: Dictionary) -> Dictionary:
	var counts := {}
	var life: Variant = g.get("life")
	if life is Dictionary:
		for k: Variant in life:
			if counts.size() < GRAVE_COUNTS and k is String and (life[k] is float or life[k] is int):
				counts[k.left(GRAVE_NAME)] = maxf(0.0, float(life[k]))
	var day: Variant = g.get("day", 0)
	var days: Variant = g.get("days", 0.0)
	return {"name": Protocol.clean_text(str(g.get("name", "")), GRAVE_NAME), "cause": str(g.get("cause", "")).left(64),
		"day": maxi(0, int(day)) if day is float or day is int else 0,
		"days": maxf(0.0, float(days)) if days is float or days is int else 0.0, "life": counts}


## True for a greenhouse (its item's `greenhouse`): the beds in its square grow in winter.
static func is_greenhouse(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.item).get("greenhouse", 0.0) > 0.0


## True for a shelter (its item's `shelter`: a tent): a roof over the body in it.
static func is_shelter(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.item).get("shelter", false)


## True for a bed (its item's `bedding`: a mat, a bedroll, slept in, see Character.sleep_rate).
static func is_bed(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.item).get("bedding", 1.0) > 1.0


## True for a seat (its item's `seat` over 1: a stool, sat on at a tap, Character.sit_on).
static func is_seat(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.item).get("seat", 1.0) > 1.0


## The way thing `e` faces across the ground (a column step): its front, towards the
## one who set it down (turn_facing); a seat is sat on facing so, its back behind.
static func front_of(e: Dictionary) -> Vector2i:
	return _turned(Vector2i(0, 1), e.get("turn", 0))


## The way the head of bed `e` lies across the ground (a column step): west as its
## model is drawn (turn 0), turned with it.
static func head_of(e: Dictionary) -> Vector2i:
	return _turned(Vector2i(-1, 0), e.get("turn", 0))


## Step `v` turned `turn` quarters clockwise seen from above, as turn_voxels turns.
static func _turned(v: Vector2i, turn: int) -> Vector2i:
	for i in posmod(turn, 4):
		v = Vector2i(-v.y, v.x)
	return v


## Whether cell `aim` is within the reach of placing of `who` (Tools.PLACE_REACH): a thing
## is set down there or an opening moved there (put_at, _move_opening); the build mode shows
## none held up farther.
static func in_reach(who, aim: Vector3i) -> bool:
	var p: Vector3 = who.position / CELL
	return Vector2(aim.x + 0.5 - p.x, aim.z + 0.5 - p.z).length() <= Tools.PLACE_REACH and absf(aim.y - p.y) <= Tools.PLACE_REACH


## True for a thing moved and turned where it stands in the build mode (move): a station,
## a chest, furniture, a sign, a fireplace, a light set down, and a door, a window or a
## hatch along its wall (is_opening); not stairs, a fence, a wicket, a gate, a ladder, a
## campfire, a cross, a ball, an ivy, a trellis with a vine rooted at it, a boundary post or a trap that went off.
static func movable(e: Dictionary) -> bool:
	if e.is_empty() or e.get("sprung", false) or is_grave(e) or is_lair(e) or is_wreck(e) or is_ball(e) or Ivy.is_ivy(e) or Vines.grape_on(e) != "" and Vines.is_trellis(e) or is_fire(e) and not is_hearth(e):
		return false
	if is_light(e) or is_opening(e.item):
		return true
	var item := Items.get_item(e.item)
	for flag in ["door", "window", "steps", "fence", "ladder", "claims"]:
		if item.get(flag, false):
			return false
	return true


## True for a thing set down that goes into the bag as it is (take_up): not a campfire, only taken apart where it burned, nor
## a cross, which nobody keeps, nor the home of a beast, nor a sunken boat.
static func goes_into_bag(e: Dictionary) -> bool:
	return not e.is_empty() and not is_grave(e) and not is_lair(e) and not is_wreck(e) and (not is_fire(e) or is_hearth(e))


## True for thing `id` set down facing the camera when the client names the view's turn
## (put_from_bag, put_at; the user, 2026-11-13): a station, a chest, furniture, a sign;
## not what is set into a building or against a wall by where the player stands (a door,
## a window, a hatch, stairs, a fence, a ladder, a board on a wall).
static func faces_view(id: String) -> bool:
	var item := Items.get_item(id)
	for flag in ["door", "window", "steps", "fence", "ladder", "wall"]:
		if item.get(flag, false):
			return false
	return item.get("prop", "none") != "none"


## True for item `id` set into the blocks of a building, which cuts its opening out of
## them (put_at) and remembers what it cut (`cut`, cut_of): a door, a window, a hatch; not
## a wicket or a gate (set into a fence).
static func is_opening(id: String) -> bool:
	var item := Items.get_item(id)
	return Items.cuts_wall(item) and not item.get("fence", false)


## The item that builds material `id` (the material's `item`, when that places it), ""
## for none.
static func _placer(id: String) -> String:
	var m := Mat.index(id)
	if m < 0:
		return ""
	var item: String = Mat.RECORDS[m].item
	return item if item != "" and Mat.index(Items.get_item(item).get("place", "")) == m else ""


## The fuel in bag `inv` (or a Stock) to put on a fire: the shortest burning (a branch before a log,
## which is worth more as timber) that fire `fire` burns (an item id, "" any; Items.feeds:
## a forge only charcoal); "" when the bag holds none.
static func fuel_for(inv, fire := "") -> String:
	var shortest := ""
	for id: String in Items.IDS:
		var t := Items.fuel_time(id)
		if t > 0.0 and inv.count(id) > 0 and Items.feeds(id, fire) and (shortest == "" or t < Items.fuel_time(shortest)):
			shortest = id
	return shortest


## The share of what fire `e` holds that it has left to burn, 0..1 (1 for one that burns
## for ever).
static func fuel_share(e: Dictionary) -> float:
	var most: float = Items.get_item(e.item).get("fire", {}).get("most", 0.0)
	return 1.0 if most <= 0.0 else clampf(float(e.get("fuel", 0.0)) / most, 0.0, 1.0)


## How warm the stone of hearth `e` is that takes the heat of its fire in (its item's `fire.keeps_heat`: a soapstone stove),
## 0..1: how much of it it has gathered while burning and not yet given back (its `warm`, _burn_fire, _cool_stone).
static func stone_warmth(e: Dictionary) -> float:
	var most: float = Items.get_item(e.item).get("fire", {}).get("keeps_heat", 0.0)
	return 0.0 if most <= 0.0 else clampf(float(e.get("warm", 0.0)) / most, 0.0, 1.0)


## The liveliness of a fire about to go out (fire_strength), and how far a fire's light reaches at a strength of 0 and
## of 1 (fire_light), world units.
const FIRE_LOW := 0.2
const FIRE_LIGHT := Vector2(3.6, 8.8)


## How strongly a fire burns with `share` of its fuel left (fuel_share), FIRE_LOW..1. It grows fast with the first fuel
## (the root of the share): one just lit or fed a little is already lively, and only the last minutes are dim.
static func fire_strength(share: float) -> float:
	return lerpf(FIRE_LOW, 1.0, sqrt(clampf(share, 0.0, 1.0)))


## How far (world units) the light of a fire with `share` of its fuel left reaches: so it is drawn (Effects.fire_strength),
## and so it shows who stands by it at night (Sight).
static func fire_light(share: float) -> float:
	return lerpf(FIRE_LIGHT.x, FIRE_LIGHT.y, fire_strength(share))


## True for item `id` that is set down as a light on a cell of its own: it gives light
## (`light`), or is an empty one refilled into one (`refills_to`: an empty lantern stands
## where its full one burned down), or hangs as lights do (`light_hangs`: a basket of flowers, hangs_only), and is no
## thing placed on cells (`prop`).
static func is_light_item(id: String) -> bool:
	var item := Items.get_item(id)
	var full := Items.refills_to(id)
	return (item.get("light", 0.0) > 0.0 or item.get("light_hangs", "none") != "none" or full != "" and Items.get_item(full).get("light", 0.0) > 0.0) \
			and item.get("prop", "none") == "none"


## Whether item `id` only hangs, on a wall or from a ceiling, and never stands: it hangs as a light does
## (`light_hangs`) and gives none (a basket of flowers).
static func hangs_only(id: String) -> bool:
	var item := Items.get_item(id)
	return item.get("light_hangs", "none") != "none" and item.get("light", 0.0) <= 0.0 and Items.refills_to(id) == ""


## Whether light item `id` may hang so (`hang`, HANG_NONE ... HANG_CEILING): any but one that
## only hangs (hangs_only) stands on the ground; on a wall as its `light_hangs` says "wall" or "both", from a ceiling "ceiling" or "both".
static func hangs_on(id: String, hang: int) -> bool:
	if hang == HANG_NONE:
		return not hangs_only(id)
	var how: String = Items.get_item(id).get("light_hangs", "none")
	if hang == HANG_CEILING:
		return how == "ceiling" or how == "both"
	return hang >= 1 and hang <= 4 and (how == "wall" or how == "both")


## How light `e` hangs (HANG_NONE standing).
static func hang_of(e: Dictionary) -> int:
	return int(e.get("hang", HANG_NONE))


## True for a light set down (see lights).
static func is_light(e: Dictionary) -> bool:
	return e.get("light", false)


## True for light `e` set down that floats on water (its item's `floats`: a floating lantern).
static func floats_light(e: Dictionary) -> bool:
	return is_light(e) and Items.get_item(e.item).get("floats", false)


## The stage thing of snow `e` is drawn in, 0 (whole) to MELT_STAGES - 1; 0 for a thing
## that does not melt.
static func melt_stage(e: Dictionary) -> int:
	return mini(MELT_STAGES - 1, floori(clampf(float(e.get("melt", 0.0)), 0.0, 1.0) * MELT_STAGES))


## Whether `e` is a rain catcher (its item's `rain_water`).
static func is_catcher(e: Dictionary) -> bool:
	return e.has("water")


## Whether `e` is a drip barrel: a rain catcher that waters the beds round it (its item's `drips`).
static func is_drip(e: Dictionary) -> bool:
	return e.has("water") and Items.get_item(e.item).get("drips", 0) > 0


## Whether a vessel's water is poured into rain catcher `e` by a tap with it (Placed.draw_water): a drip
## barrel (is_drip) or a waterer of the yard (its item's `waterer`).
static func takes_water(e: Dictionary) -> bool:
	return is_drip(e) or (e.has("water") and Items.get_item(e.item).get("waterer", false))


## Whether `e` is a weather vane (its item's `vane`).
static func is_vane(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("vane", false)


## Whether `e` is a banner (its item's `banner`): a canvas whose cloth the wind blows out from its pole.
static func is_banner(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("banner", false)


## Whether `e` is a wind chime (its item's `chime`: heard within that many cells).
static func is_chime(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("chime", {}).get("rate", 0.0) > 0.0


## Whether `e` teaches a skill by blows or shots at it (its item's `trains`: a straw dummy, a straw target).
static func trains(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("train", {}).get("kind", "") != ""


## Whether `e` is a target: shots hit it and stick in it (its item's `target`, how many).
static func is_target(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("target", 0) > 0


## Whether `e` is a sundial (its item's `sundial`).
static func is_sundial(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("sundial", false)


## Whether `e` is a ball (its item's `ball`, Balls).
static func is_ball(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("ball", 0.0) > 0.0


## Whether `e` is a clock that strikes the hours (its item's `strikes`: heard within that many cells).
static func is_clock(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("strikes", 0.0) > 0.0


## Whether `e` is a cup for a tree's sap (its item's `taps`, Taps): it hangs on a trunk (ON_TRUNK).
static func is_cup(e: Dictionary) -> bool:
	return e.has("sap")


## How many whole portions of sap cup `e` holds, 0 for any other thing.
static func sap_in(e: Dictionary) -> int:
	return floori(float(e.get("sap", 0.0)) + 0.001)


## Whether `e` is a well (its item's `draws_with`).
static func is_well(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("draws_with", "") != ""


## The share of its `rain_water` rain catcher `e` holds, 0..1.
static func water_share(e: Dictionary) -> float:
	var most: float = Items.get_item(e.item).get("rain_water", 0.0)
	return 0.0 if most <= 0.0 else clampf(float(e.get("water", 0.0)) / most, 0.0, 1.0)
