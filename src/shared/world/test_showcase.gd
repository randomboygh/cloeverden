extends "res://src/shared/world/test_ground.gd"
## The test world's grounds of what came with v0.3 and later, and the way to every ground:
## the last part of the test world (callers preload this one). Each ground stands on meadow
## TestGround leaves free, so the older grounds keep their places; scree paths two cells wide
## run from the spawn to every ground, a board on a wall beside the start camp tells what lies
## where, and a signpost stands at each fork and at each ground's way in.
##
## The grounds, x east and z south of the spawn, in cells:
##   felling    x -100..-81, z -12..10  rows of oaks and spruces, their stumps, and the lying
##                                      pieces (a log, a fallen trunk, a broken one) of each
##   dpond      x -100..-72, z 14..42   a pond turned 45°: its banks and its stepped bed run
##                                      along the diagonals, the north banks a cell over the water
##   sealake    x -108..-77, z 96..129  a hollow down to the sea's level and a lake in it, its
##                                      water flush with the bank (water at the sea's level)
##   caves      x -100..-55, z -92..-61  a stone hill for each kind of cave (biomes where: cave),
##                                      a hall in it dressed as the generator dresses that kind
##   volcano    x 177..233, z 36..92    a cone of basalt and ash with a crater of lava, hot
##                                      springs at its foot (water in volcanic land)
##   oasis      x 80..130,  z 96..136   desert sand round a pond, a ring of oasis grass and palms,
##                                      clumps of cacti; tumbleweeds roll where the biome has them
##   curios     x 100..144, z -44..-27  plots of the rarer plants alone (tall grass, clover, sedge,
##                                      sundew, mimosa, puffball...), one a fairy ring
##   furnish    x 100..144, z -66..-48  a plank floor: every piece of furniture, the lights, the
##                                      fires, the stations of the workshop; a wall at its north
##                                      with a wreathed door and the things that hang on a wall
##   ruins      x 102..134, z -84..-77  one brick hut three times: whole, cracked, a ruin
##   zoo        x 186..337, z 0..22     walled pens, a tamed animal of each kind staying in each
##
## The paths are PATHS; what the board and the signposts say is in BOARD and POSTS (keys of
## content/core/lang, one key a line, short enough for the sign's width).

const AiRules := preload("res://src/shared/content/ai_rules.gd")

## Order of the new grounds (the older ones are TestGround.GROUNDS).
const SHOWCASE := ["[tg.felling]", "[tg.dpond]", "[tg.sealake]", "[tg.caves]", "[tg.volcano]", "[tg.oasis]",
	"[tg.curios]", "[tg.furnish]", "[tg.workshop]", "[tg.ruins]", "[tg.zoo]", "[tg.pond]"]
## The paths: scree over the meadow, nowhere else.
const PATHS := [Rect2i(-102, 12, 101, 2), Rect2i(-3, -23, 2, 37), Rect2i(-102, -23, 101, 2),
	Rect2i(-102, -96, 2, 110), Rect2i(-72, 12, 2, 129), Rect2i(-3, 12, 187, 2), Rect2i(97, -96, 2, 110),
	Rect2i(92, 12, 2, 84), Rect2i(145, -9, 2, 23), Rect2i(182, -2, 2, 45), Rect2i(182, -2, 156, 2)]
## The board beside the start camp: a wall of planks along x at BOARD_Z, its boards on its
## south face, each [x, its lines].
const BOARD_WALL := Rect2i(3, -6, 9, 1)
const BOARD := [[4, ["[tg.b1.1]", "[tg.b1.2]", "[tg.b1.3]", "[tg.b1.4]", "[tg.b1.5]", "[tg.b1.6]"]],
	[7, ["[tg.b2.1]", "[tg.b2.2]", "[tg.b2.3]", "[tg.b2.4]", "[tg.b2.5]", "[tg.b2.6]"]],
	[10, ["[tg.b3.1]", "[tg.b3.2]", "[tg.b3.3]", "[tg.b3.4]", "[tg.b3.5]", "[tg.b3.6]"]]]
## The signposts: [x, z, first line, second line]; at the forks the ways, at a ground's way in
## its name and what it shows.
const POSTS := [[3, 15, "[tg.j.w]", "[tg.j.e]"], [-74, 15, "[tg.j.s]", "[tg.j.n]"],
	[-99, -21, "[tg.j.caves]", "[tg.j.home]"], [95, 15, "[tg.j.oasis]", "[tg.j.ne]"],
	[180, 15, "[tg.j.volcano]", "[tg.j.zoo]"],
	[-80, 11, "[tg.felling]", "[tg.felling.what]"], [-86, 11, "[tg.dpond]", "[tg.dpond.what]"],
	[-74, 110, "[tg.sealake]", "[tg.sealake.what]"], [-100, -66, "[tg.caves]", "[tg.caves.what]"],
	[184, 41, "[tg.volcano]", "[tg.volcano.what]"], [94, 94, "[tg.oasis]", "[tg.oasis.what]"],
	[99, -30, "[tg.curios]", "[tg.curios.what]"], [99, -60, "[tg.furnish]", "[tg.furnish.what]"],
	[99, -52, "[tg.workshop]", "[tg.workshop.what]"], [99, -80, "[tg.ruins]", "[tg.ruins.what]"],
	[184, 10, "[tg.zoo]", "[tg.zoo.what]"], [-30, 11, "[tg.pond]", "[tg.pond.what]"]]

const FELLING := Rect2i(-100, -12, 20, 23)
## A plan tree's fifth field: a stump (the lying pieces are Growth.PIECE_*).
const STUMP := -1
const DPOND := Vector2i(-86, 28)
const DPOND_REACH := 11
const DPOND_BANK := 3
const SEALAKE := Rect2i(-108, 96, 32, 34)
const SEALAKE_MID := Vector2i(-92, 113)
const SEALAKE_REACH := 9.0
## The cave hills: CAVE_SIDE square, CAVE_HIGH over the meadow, at these north-west corners in
## the order of the kinds.
const CAVE_HILLS := [Vector2i(-100, -92), Vector2i(-84, -92), Vector2i(-68, -92),
	Vector2i(-100, -74), Vector2i(-84, -74), Vector2i(-68, -74)]
const CAVE_SIDE := 14
const CAVE_HIGH := 8
const VOLCANO := Vector2i(205, 64)
const VOLCANO_REACH := 22.0
const VOLCANO_RISE := 14
const VOLCANO_CRATER := 4.0
const VOLCANO_LAND := 28.0
const SPRINGS := [Vector2i(205, 89), Vector2i(229, 64), Vector2i(182, 70)]
const OASIS := Rect2i(80, 96, 51, 41)
const OASIS_MID := Vector2i(105, 116)
const CACTI := [Vector2i(84, 100), Vector2i(85, 101), Vector2i(84, 102), Vector2i(125, 130), Vector2i(126, 131),
	Vector2i(124, 132), Vector2i(88, 131), Vector2i(122, 100), Vector2i(123, 102), Vector2i(127, 112)]
## The plots of the curiosities: 8 cells square, a cell apart, five in a row; a plot of
## a plant by the water has a pool in its middle. "ring" is a ring of fairy-ring mushrooms.
const CURIOS := Vector2i(100, -44)
const CURIOS_PLANTS := ["plants:tall_grass", "plants:clover", "plants:fern", "plants:sedge", "plants:sundew",
	"plants:mimosa", "plants:puffball", "plants:evening_primrose", "plants:nettle", "ring"]
const CURIOS_WET := ["plants:sedge", "plants:sundew"]
const FURNISH := Rect2i(100, -66, 45, 19)
const FURNISH_DOOR := 103
## The stations of the workshop row (those of the camp are there already).
const WORKSHOP := ["plants:dye_vat", "tools:rain_barrel", "tools:rain_catcher", "tools:drying_rack", "tools:loom",
	"tools:potters_wheel", "tools:anvil", "tools:bloomery", "tools:big_chest", "tools:trap", "tools:grass_mat",
	"tools:fur_bedroll"]
## The lights (the lanterns are in the house).
const LIGHTS := ["tools:torch", "tools:tar_torch", "tools:candle"]
const FIRES := ["tools:fireplace", "tools:brick_stove"]
const RUINS_X := 102
const RUINS_Z := -84
const RUIN_SIDE := 8
const RUIN_HIGH := 3
## Nothing grows round the ruins, so their walls show.
const RUINS := Rect2i(100, -86, 37, 12)
## The zoo: pens [kind, x, z of the north-west corner] of ZOO_PEN cells from wall to wall
## (10 inside), walls of brick 2 high (an animal hops a cell, not two); a pool in the middle for
## those that swim. Tamed animals still hunt and flee, so the hunters (the bear, the fox, the
## cat) stand apart, each farther from what it eats than it sees.
const ZOO_PEN := 11
const ZOO_PENS := [["animals:boar", 186, 0], ["animals:deer", 197, 0], ["animals:rabbit", 208, 0],
	["animals:grouse", 219, 0], ["animals:squirrel", 186, 11], ["animals:frog", 197, 11], ["animals:duck", 208, 11],
	["animals:hedgehog", 219, 11], ["animals:bear", 262, 0], ["animals:fox", 294, 0], ["animals:cat", 326, 0]]
const ZOO_WET := ["animals:frog", "animals:duck"]

## The cave kinds of the hills (biome records where: cave, in load order).
var cave_kinds: Array = []
var volcanic := Biomes.NONE
var desert := Biomes.NONE
var oasis := Biomes.NONE
var basalt := -1
var ash := -1
var black_sand := -1
var lava := -1
var planks := Mat.STONE
var brick := Mat.STONE


func _init(_seed_value := SEED, sy := 48, _options := {}) -> void:
	super(_seed_value, sy, _options)
	for i in Biomes.RECORDS.size():
		if Biomes.RECORDS[i].where == "cave" and cave_kinds.size() < CAVE_HILLS.size():
			cave_kinds.append(Biomes.RECORDS[i])
	volcanic = Biomes.VOLCANIC
	desert = Biomes.named("desert")
	oasis = Biomes.named("oasis")
	basalt = Mat.index("resources:basalt")
	ash = Mat.index("resources:ash")
	black_sand = Mat.index("resources:black_sand")
	lava = Mat.index("resources:lava")
	planks = _block("planks")
	brick = _block("brick")
	# The cracks of the ruins, laid before their chunks are made (the fill leaves them).
	for c: Vector3i in ruin_cracks():
		world.crack(c, brick)


# --- The plan -----------------------------------------------------------------------

func column(x: int, z: int) -> Array:
	var g := ground
	var own := _showcase(x, z)
	if not own.is_empty():
		return own
	var c := super(x, z)
	if c[0] == g and c[1] < 0 and c[2] == Mat.GRASS and on_path(x, z):
		return [g, -1, scree if scree >= 0 else Mat.DIRT, c[3], false]
	return c


## Whether column x, z is on a path.
static func on_path(x: int, z: int) -> bool:
	for r: Rect2i in PATHS:
		if r.has_point(Vector2i(x, z)):
			return true
	return false


## The column of a new ground at x, z, [] outside them.
func _showcase(x: int, z: int) -> Array:
	var g := ground
	var at := Vector2i(x, z)
	# The diagonal pond: deeper a cell every 4 in, the north banks a cell high.
	var dd := absi(x - DPOND.x) + absi(z - DPOND.y)
	if dd <= DPOND_REACH:
		return [g - (1 + (DPOND_REACH - dd) / 4), g, beach, water, false]
	if dd <= DPOND_REACH + DPOND_BANK and z < DPOND.y:
		return [g + 1, -1, Mat.GRASS, meadow, false]
	# The lake at the sea's level in its hollow: a cell down at the rim, then the sea's level.
	if SEALAKE.has_point(at):
		var e := mini(mini(x - SEALAKE.position.x, SEALAKE.end.x - 1 - x), mini(z - SEALAKE.position.y, SEALAKE.end.y - 1 - z))
		var r := Vector2(x - SEALAKE_MID.x, z - SEALAKE_MID.y).length()
		if r <= SEALAKE_REACH:
			return [sea - 1 - int((SEALAKE_REACH - r) / 3.0), sea, beach, water, false]
		if e == 0:
			return [g - 1, -1, Mat.GRASS, meadow, false]
		return [sea, -1, beach if r <= SEALAKE_REACH + 2.0 else Mat.GRASS, meadow, false]
	# The cave hills.
	for i in cave_kinds.size():
		var o: Vector2i = CAVE_HILLS[i]
		if Rect2i(o, Vector2i(CAVE_SIDE, CAVE_SIDE)).has_point(at):
			return [g + CAVE_HIGH, -1, Mat.STONE, rock, true]
	# The volcano: its hot springs, its cone and crater, the land round it.
	if volcanic != Biomes.NONE and basalt >= 0:
		for s: Vector2i in SPRINGS:
			if (at - s).length_squared() <= 5:
				return [g - 2, g, basalt, volcanic, false]
		var d := Vector2(x - VOLCANO.x, z - VOLCANO.y).length()
		if d < VOLCANO_CRATER and lava >= 0:
			return [g + VOLCANO_RISE - 4, -1, lava, volcanic, false]
		if d < VOLCANO_REACH:
			var rise := clampi(int(VOLCANO_RISE * (1.0 - d / VOLCANO_REACH) + 0.5), 0, VOLCANO_RISE)
			var top := ash if rise > 8 and ash >= 0 else (black_sand if rise < 2 and black_sand >= 0 else basalt)
			return [g + rise, -1, top, volcanic, rise > 10]
		if d < VOLCANO_LAND:
			return [g, -1, basalt, volcanic, false]
	# The oasis: a pond, sand, oasis grass, the desert.
	if OASIS.has_point(at) and desert != Biomes.NONE:
		var r := Vector2(x - OASIS_MID.x, z - OASIS_MID.y).length()
		var here := oasis if oasis != Biomes.NONE else desert
		if r <= 5.0:
			return [g - 2, g, beach, here, false]
		if r <= 8.0:
			return [g, -1, beach, here, false]
		if r <= 12.0:
			return [g, -1, Mat.GRASS, here, false]
		return [g, -1, beach, desert, false]
	# The pools of the curiosities by the water.
	var plot := curio_at(x, z)
	if not plot.is_empty() and CURIOS_PLANTS[plot[0]] in CURIOS_WET and plot[1].x >= 3 and plot[1].x < 5 \
			and plot[1].y >= 3 and plot[1].y < 5:
		return [g - 1, g, bank, meadow, false]
	# The floor of the furniture, the pools of the zoo.
	if FURNISH.has_point(at) and z > FURNISH.position.y:
		return [g, -1, planks, meadow, false]
	var pen := zoo_at(x, z)
	if not pen.is_empty() and pen[1] == 2 and ZOO_PENS[pen[0]][0] in ZOO_WET:
		return [g - 1, g, bank, meadow, false]
	return []


## The plot of the curiosities x, z lies in: [index in CURIOS_PLANTS, cell in it], [] outside.
static func curio_at(x: int, z: int) -> Array:
	var px := x - CURIOS.x
	var pz := z - CURIOS.y
	if px < 0 or pz < 0 or px % 9 == 8 or pz % 9 == 8:
		return []
	var i := (pz / 9) * 5 + px / 9
	if px / 9 >= 5 or i >= CURIOS_PLANTS.size():
		return []
	return [i, Vector2i(px % 9, pz % 9)]


## The pen of the zoo x, z lies in: [index in ZOO_PENS, 0 inside, 1 on a wall, 2 in the
## middle (a pool for a swimmer)], [] outside.
static func zoo_at(x: int, z: int) -> Array:
	for i in ZOO_PENS.size():
		var px: int = x - ZOO_PENS[i][1]
		var pz: int = z - ZOO_PENS[i][2]
		if px < 0 or pz < 0 or px > ZOO_PEN or pz > ZOO_PEN:
			continue
		if px == 0 or pz == 0 or px == ZOO_PEN or pz == ZOO_PEN:
			return [i, 1]
		if px >= 5 and px < 7 and pz >= 5 and pz < 7:
			return [i, 2]
		return [i, 0]
	return []


## Where the animal of pen i stays: west of the pen's middle.
static func zoo_middle(i: int) -> Vector2i:
	return Vector2i(ZOO_PENS[i][1] + 3, ZOO_PENS[i][2] + 6)


func extras(x: int, z: int) -> Array:
	var g := ground
	var out := super(x, z)
	# The cave halls, dressed by their kind.
	for i in cave_kinds.size():
		var o: Vector2i = CAVE_HILLS[i]
		var px := x - o.x
		var pz := z - o.y
		if px < 0 or pz < 0 or px >= CAVE_SIDE or pz >= CAVE_SIDE:
			continue
		var rec: Dictionary = cave_kinds[i]
		var hall := px >= 2 and px < CAVE_SIDE - 2 and pz >= 2 and pz < CAVE_SIDE - 3
		var tunnel := px >= 5 and px < 8 and pz >= CAVE_SIDE - 3
		var walls := _cave_mat(rec, "cave_walls")
		if walls >= 0 and px >= 1 and px < CAVE_SIDE - 1 and pz >= 1 and pz < CAVE_SIDE - 2:
			out.append([g - 2, g + 5, walls, WorldData.WILD])
		if not hall and not tunnel:
			continue
		var floor := _cave_mat(rec, "cave_floor")
		var pool := _cave_mat(rec, "pools")
		var crystal := _cave_mat(rec, "crystals")
		var flood: float = rec.get("flood", 0.0)
		if flood > 0.0 and hall:
			out.append([g - 2, g - 2, Mat.STONE, WorldData.WILD])
			out.append([g - 1, g, Mat.WATER, WorldData.WILD])
		elif pool >= 0 and hall and px >= 5 and px < 9 and pz >= 4 and pz < 8:
			out.append([g, g, pool, WorldData.WILD])
		else:
			out.append([g, g, floor if floor >= 0 else Mat.DIRT, WorldData.WILD])
		out.append([g + 1, g + (4 if hall else 3), Mat.AIR, WorldData.WILD])
		if crystal >= 0 and hall:
			var roll := posmod(x * 73 + z * 151, 100)
			var share := maxi(4, int(float(rec.get("crystal_chance", 0.05)) * 300.0))
			if roll < share:
				out.append([g + 1, g + 1, crystal, WorldData.WILD])
			elif roll >= 100 - share:
				out.append([g + 4, g + 4, crystal, WorldData.WILD])
	# The board's wall beside the start camp.
	if BOARD_WALL.has_point(Vector2i(x, z)):
		out.append([g + 1, g + 3, planks, WorldData.WILD])
	# The wall of the furniture's floor, a door in it.
	if z == FURNISH.position.y and x >= FURNISH.position.x and x < FURNISH.end.x:
		if x == FURNISH_DOOR:
			out.append([g + 3, g + 3, planks, WorldData.WILD])
		else:
			out.append([g + 1, g + 3, planks, WorldData.WILD])
	# The ruins: whole, cracked, a ruin of the lowest row with a few corners standing.
	var ruin := ruin_at(x, z)
	if ruin >= 0:
		var top := g + RUIN_HIGH
		if ruin == 2:
			var corner := (x - RUINS_X) % (RUIN_SIDE + 3) in [0, RUIN_SIDE - 1] and (z - RUINS_Z) in [0, RUIN_SIDE - 1]
			top = g + (2 if corner else 1)
		out.append([g + 1, top, brick, 0])
	# The walls of the zoo's pens.
	var pen := zoo_at(x, z)
	if not pen.is_empty() and pen[1] == 1:
		out.append([g + 1, g + 2, brick, WorldData.WILD])
	return out


## The hut of the ruins wall cell x, z belongs to (0 whole, 1 cracked, 2 a ruin), -1 for
## none; the door is a gap of 2 in the middle of the south wall.
static func ruin_at(x: int, z: int) -> int:
	var px := x - RUINS_X
	var pz := z - RUINS_Z
	var stride := RUIN_SIDE + 3
	if px < 0 or pz < 0 or pz >= RUIN_SIDE or px >= 3 * stride:
		return -1
	var hx := px % stride
	if hx >= RUIN_SIDE:
		return -1
	var wall := hx == 0 or hx == RUIN_SIDE - 1 or pz == 0 or pz == RUIN_SIDE - 1
	var door := pz == RUIN_SIDE - 1 and (hx == 3 or hx == 4)
	return px / stride if wall and not door else -1


## The cracked cells of the ruins: half the second hut's, all that is left of the third.
func ruin_cracks() -> Array:
	var out := []
	var g := ground
	for x in range(RUINS_X, RUINS_X + 3 * (RUIN_SIDE + 3)):
		for z in range(RUINS_Z, RUINS_Z + RUIN_SIDE):
			var hut := ruin_at(x, z)
			if hut < 1:
				continue
			for y in range(g + 1, g + RUIN_HIGH + 1):
				if hut == 2 or posmod(x * 3 + y * 5 + z * 7, 2) == 0:
					out.append(Vector3i(x, y, z))
	return out


func plan_trees() -> Array:
	var out := super()
	var oak := Trees.first(Trees.BROAD)
	var spruce := Trees.first(Trees.NEEDLES)
	if oak < 0:
		oak = spruce
	if spruce < 0:
		spruce = oak
	if oak < 0:
		return out
	# The felling: oaks, spruces, their stumps, then each lying piece of each.
	# West of the chunks the body test makes round the spawn (x -64..).
	for x in range(-99, -80, 8):
		out.append([x, -11, oak])
		out.append([x, -5, spruce])
	for k in 4:
		out.append([-99 + k * 6, 1, oak if k % 2 == 0 else spruce, STUMP])
	for k in 3:
		out.append([-99 + k * 6, 5, oak, k])
		out.append([-99 + k * 6, 9, spruce, k])
	# Palms round the oasis's pond, on the sand.
	if desert != Biomes.NONE and oasis != Biomes.NONE:
		for p: Vector2i in [Vector2i(99, 111), Vector2i(111, 111), Vector2i(99, 121), Vector2i(111, 121), Vector2i(105, 109)]:
			var species := Biomes.tree(oasis, 0.05 if p.x < OASIS_MID.x else 0.45)
			if species >= 0:
				out.append([p.x, p.y, species])
	# A tree for the squirrel to climb.
	for p: Array in ZOO_PENS:
		if p[0] == "animals:squirrel" and AiRules.SPECIES.has(p[0]):
			out.append([(p[1] + 8) | 1, (p[2] + 3) | 1, oak])
	return out


## A plan tree's stump: the tree noted, one log at its foot.
func _plant(job: Job, t: Array, again := false) -> void:
	if t.size() > 4 and t[4] == STUMP:
		var x: int = t[0]
		var z: int = t[1]
		var hh: int = t[3]
		if world.get_cell(x, hh + 1, z) == Mat.AIR:
			world.add_tree(x, z, t[2])
			world.set_cell(x, hh + 1, z, Mat.LOG)
		return
	super(job, t, again)


static func growth(x: int, z: int) -> int:
	if on_path(x, z):
		return Grass.GROW_NONE
	var plot := curio_at(x, z)
	if not plot.is_empty():
		var id: String = CURIOS_PLANTS[plot[0]]
		var cell: Vector2i = plot[1]
		if id == "ring":
			var r := Vector2(cell.x - 3.5, cell.y - 3.5).length()
			return Grass.GROW_PLANT + Plants.RING_INDEX if Plants.RING_INDEX >= 0 and absf(r - 2.8) < 0.7 else Grass.GROW_NONE
		var i := Plants.BY_ID.keys().find(id)
		return Grass.GROW_PLANT + i if i >= 0 else Grass.GROW_NONE
	for c: Vector2i in CACTI:
		if c.x == x and c.y == z:
			var i := Plants.BY_ID.keys().find("plants:cactus")
			return Grass.GROW_PLANT + i if i >= 0 else 0
	if FURNISH.has_point(Vector2i(x, z)) or RUINS.has_point(Vector2i(x, z)) or not zoo_at(x, z).is_empty():
		return Grass.GROW_NONE
	return super(x, z)


func plan_things() -> Array:
	var out := super()
	var g := ground
	# The board beside the start camp and the signposts.
	for b: Array in BOARD:
		out.append(["tools:notice_board", Vector3i(b[0], g + 2, BOARD_WALL.position.y + 1), 2, -1.0,
			{"text": "\n".join(b[1])}])
	for p: Array in POSTS:
		out.append(["tools:signpost", Vector3i(p[0], g + 1, p[1]), 0, -1.0, {"text": p[2] + "\n" + p[3]}])
	# The furniture: its door with a wreath, what hangs on its wall, every piece of furniture
	# in rows, the lights and fires, the workshop's stations.
	var wreath := ""
	var hung := []
	var stood := []
	for id: String in Items.IDS:
		var rec := Items.get_item(id)
		if rec.get("wreath", false) and wreath == "":
			wreath = id
		if not rec.get("furniture", false) or rec.get("sign_lines", 0) > 0 or rec.get("grave", false):
			continue
		if rec.get("wall", false):
			hung.append(id)
		else:
			stood.append(id)
	var wall_z := FURNISH.position.y
	out.append(["tools:door", Vector3i(FURNISH_DOOR, g + 1, wall_z), 0, -1.0, {"wreath": wreath}])
	for i in hung.size():
		out.append([hung[i], Vector3i(FURNISH_DOOR + 4 + i * 4, g + 2, wall_z + 1), 2])
	var per_row := (FURNISH.size.x - 4) / 4
	for i in stood.size():
		out.append([stood[i], Vector3i(FURNISH.position.x + 2 + (i % per_row) * 4, g + 1, wall_z + 4 + (i / per_row) * 4), 0])
	var row_z := wall_z + 4 + ((stood.size() + per_row - 1) / per_row) * 4
	var x := FURNISH.position.x + 2
	for id: String in LIGHTS + FIRES:
		var fuel: float = Items.get_item(id).get("fuel_max", 0.0) if Items.has(id) else 0.0
		out.append([id, Vector3i(x, g + 1, row_z), 0] + ([fuel] if fuel > 0.0 else []))
		x += 4
	x = FURNISH.position.x + 2
	for id: String in WORKSHOP:
		out.append([id, Vector3i(x, g + 1, FURNISH.end.y - 3), 0])
		x += 4
	return out.filter(func(t: Array) -> bool: return Items.has(t[0]))


## The tamed animals of the zoo (Wildlife.add_tamed), each staying in the middle of its pen.
func plan_animals() -> Array:
	var out := []
	for i in ZOO_PENS.size():
		var kind: String = ZOO_PENS[i][0]
		if not AiRules.SPECIES.has(kind):
			continue
		var m := zoo_middle(i)
		var at := [(m.x + 0.5) * WorldData.CELL, (ground + 1) * WorldData.CELL, (m.y + 0.5) * WorldData.CELL]
		out.append({"kind": kind, "at": at, "owner": 0, "stay": at})
	return out
