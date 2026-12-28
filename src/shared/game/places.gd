extends RefCounted
## The special places a player discovers by seeing them (backlog 2к item 5): grottos and
## sinkholes and springs (the generator's own, FEATURES), the caves of a kind and the lands of a biome
## whose record names a `landmark` picture (a far island, an oasis, the volcanic land, a
## glacier, a salt flat, red rocks, a crystal, lava, mushroom or flooded cave). Looked at by Notice once a second round each
## player (look): the biomes of a few columns round them, the cave kind of the hall they
## stand in, the grotto and sinkhole of the squares near them; a place seen is noted in
## their Knowledge (Knowledge.find_place) and drawn on their map (the client's Minimap). The lands of the biomes
## a rare phenomenon comes to (Phenomena.LANDS: the steppes) are noted beside them, untold (Knowledge.find_land).
## A home of the wild beasts (an item with `lair`, WildlifeHomes) come near to is such a place too, till it is seen that it
## is there no more (Knowledge.forget_place; the user's pick of 2026-12-28).

const Items := preload("res://src/shared/content/items.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL

## How near a place is seen, in cells.
const SEE := 24
## The columns of the biomes looked at round a player are this many cells apart.
const STEP := 4
## A grotto or a sinkhole within this many cells of one known is the same place; a cave or
## a land of a biome within LAND_SAME (lands and caves are wide: a glacier, red rocks).
const SAME := 96
const LAND_SAME := 256
## The generator's places that are not biomes: kind -> [title, landmark picture].
const FEATURES := {
	"grotto": ["[place_grotto]", "grotto"],
	"sinkhole": ["[place_sinkhole]", "sinkhole"],
	"spring": ["[place_spring]", "spring"],
}
## A spring within this many cells of one known is the same (springs lie a SPRING_GRID square apart).
const SPRING_SAME := 8
## A beast's home is found from this near (cells); one within LAIR_SAME cells of one known is the same.
const LAIR_SEE := 9
const LAIR_SAME := 2
## How many grotto or sinkhole squares a look may work out that the generator has not
## (each lays out a few windows of land, see LandLayout._grotto): the rest wait a second.
const SQUARES_A_LOOK := 1


## How near a place of kind `kind` to one known is the same place, in cells.
static func same(kind: String) -> int:
	if kind == "spring":
		return SPRING_SAME
	if lair(kind):
		return LAIR_SAME
	return SAME if FEATURES.has(kind) else LAND_SAME


## Whether `kind` is a beast's home, an item with `lair`.
static func lair(kind: String) -> bool:
	return Items.has(kind) and Items.get_item(kind).get("lair", false)


## Whether `kind` is a place: a key of FEATURES, a beast's home or a loaded biome with a landmark.
static func known(kind: String) -> bool:
	return FEATURES.has(kind) or landmark(kind) != ""


## Whether `biome` (an id) is one a rare phenomenon comes to (Phenomena.LANDS).
static func rare_land(biome: String) -> bool:
	return Phenomena.LANDS.has(Biomes.index(biome))


## The name of place kind `kind` (a key).
static func title(kind: String) -> String:
	if FEATURES.has(kind):
		return FEATURES[kind][0]
	if lair(kind):
		return Items.title(kind)
	var b := Biomes.index(kind)
	return Biomes.title(b) if b >= 0 else ""


## The picture of place kind `kind` on the map (an id of the client's PlaceMarks), "" for none.
static func landmark(kind: String) -> String:
	if FEATURES.has(kind):
		return FEATURES[kind][1]
	if lair(kind):
		return Items.get_item(kind).prop
	var b := Biomes.index(kind)
	return str(Biomes.of(b).get("landmark", "")) if b >= 0 else ""


## Looks round `who` (see the top): the places seen are noted in `knows` (Knowledge).
## `world` gives the biomes and the cells, `gen` (WorldGen, null in a made world) the caves,
## the grottos and the sinkholes, `placed` (Placed, may be null) the beasts' homes.
static func look(who, knows, world, gen, placed = null) -> void:
	var p: Vector3 = who.position / CELL
	var cell := Vector2i(floori(p.x), floori(p.z))
	var under := roofed(world, Vector3i(floori(p.x), floori(p.y), floori(p.z)))
	if not under:
		_biomes(cell, knows, world)
		if placed != null:
			_lairs(cell, p, knows, placed)
	if gen == null:
		return
	if under:
		var kind: int = gen.cave_kind_at(cell.x, floori(p.y), cell.y)
		if kind != Biomes.NONE and str(Biomes.of(kind).get("landmark", "")) != "":
			knows.find_place(Biomes.IDS[kind], cell)
	_features(cell, knows, gen)


## The beasts' homes within LAIR_SEE of `cell` (`p`: the player's feet, in cells); one known there that is gone is forgotten.
static func _lairs(cell: Vector2i, p: Vector3, knows, placed) -> void:
	var here: Array = placed.role_round("lairs", p, LAIR_SEE) if not placed.lairs.is_empty() else []
	for e: Dictionary in here:
		knows.find_place(e.item, Vector2i(e.cell.x, e.cell.z))
	for i in range(knows.places.size() - 1, -1, -1):
		var one: Array = knows.places[i]
		var at := Vector2i(one[1], one[2])
		if lair(one[0]) and (at - cell).length_squared() < (LAIR_SEE - 2) * (LAIR_SEE - 2) \
				and not here.any(func(e: Dictionary) -> bool: return e.item == one[0] and (Vector2i(e.cell.x, e.cell.z) - at).length_squared() <= LAIR_SAME * LAIR_SAME):
			knows.forget_place(i)


## The biomes with a landmark, or that a rare phenomenon comes to, among the columns within SEE of `cell`, each at the
## middle of those of it seen.
static func _biomes(cell: Vector2i, knows, world) -> void:
	var sums := {}
	for dz in range(-SEE, SEE + 1, STEP):
		for dx in range(-SEE, SEE + 1, STEP):
			if dx * dx + dz * dz > SEE * SEE:
				continue
			var b: int = world.biome_at(cell.x + dx, cell.y + dz)
			if b == WorldData.NO_BIOME or b >= Biomes.RECORDS.size() \
					or (str(Biomes.of(b).get("landmark", "")) == "" and not Phenomena.LANDS.has(b)):
				continue
			var s: Array = sums.get(b, [Vector2i.ZERO, 0])
			sums[b] = [s[0] + Vector2i(dx, dz), s[1] + 1]
	for b: int in sums:
		var s: Array = sums[b]
		var at := cell + (s[0] as Vector2i) / int(s[1])
		knows.find_place(Biomes.IDS[b], at)
		knows.find_land(Biomes.IDS[b], at)


## The grottos' mouths, the sinkholes' and the springs' middles within SEE of `cell`.
static func _features(cell: Vector2i, knows, gen) -> void:
	var left := SQUARES_A_LOOK
	left = _springs(cell, knows, gen, left)
	for kind: String in ["grotto", "sinkhole"]:
		var grid: int = gen.GROTTO_GRID if kind == "grotto" else gen.SINKHOLE_GRID
		var known: Dictionary = gen.grottos if kind == "grotto" else gen.sinkholes
		for gz in range(floori((cell.y - SEE) / float(grid)), floori((cell.y + SEE) / float(grid)) + 1):
			for gx in range(floori((cell.x - SEE) / float(grid)), floori((cell.x + SEE) / float(grid)) + 1):
				if not known.has(Vector2i(gx, gz)):
					if left <= 0:
						continue
					left -= 1
				var g: Array = gen._grotto(gx, gz) if kind == "grotto" else gen._sinkhole(gx, gz)
				if g.is_empty():
					continue
				var at := Vector2i(floori(g[0]), floori(g[1]))
				if (at - cell).length_squared() <= SEE * SEE:
					knows.find_place(kind, at)


## The springs (LandLayout.spring_rises, the world setting springs 1) within SEE of `cell`, at
## their pools' spots; `left` squares the generator has not judged yet may be judged now (each
## lays out two small windows), the rest wait. What of `left` is left.
static func _springs(cell: Vector2i, knows, gen, left: int) -> int:
	if gen.settings.get("springs", 0) < 1:
		return left
	var grid: int = gen.SPRING_GRID
	for gz in range(floori((cell.y - SEE) / float(grid)), floori((cell.y + SEE) / float(grid)) + 1):
		for gx in range(floori((cell.x - SEE) / float(grid)), floori((cell.x + SEE) / float(grid)) + 1):
			var at: Vector2i = gen.spring_spot(gx * grid, gz * grid)
			if (at - cell).length_squared() > SEE * SEE:
				continue
			if not gen.spring_known(at):
				if left <= 0:
					continue
				left -= 1
			if gen.spring_rises(at):
				knows.find_place("spring", at)
	return left


## Whether the ground the generator left stands over `at` (the player's feet; not a roof, a
## crown or water): under it the surface is not seen, a cave hall may be.
static func roofed(world, at: Vector3i) -> bool:
	return world.earth_above(at.x, at.z, at.y + 1, SEE) >= ROOF


## How many cells of ground over the head make a cave's roof.
const ROOF := 2
