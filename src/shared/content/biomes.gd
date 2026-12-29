extends RefCounted
## Biomes from `content/*/data/biomes.yaml` (see Content): where a biome lies and what grows
## there. The layout decides a column's relief itself (the sea, a beach, bare rock, a
## plateau, a swamp) and takes the record of that `where` for it; the rest of the land
## goes by climate: the climate biome whose `warmth` and `moisture` windows hold the
## column's, the most specific (the smallest window) first, the first loaded on a tie.
## No record fits: the column is NONE, bare grass with nothing growing. A biome's `trees`
## and `bushes` are shares of the loaded species (soft: a species of a bundle left out is
## dropped and its share grows nothing).

const Content := preload("res://src/shared/content/content.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")

## The biome byte of a column no record fits.
const NONE := 255
## How hard the start in a biome is on a newcomer (the biomes' `start`), the easiest first.
const STARTS := ["mild", "cold", "hot", "frost"]

## The kinds of marks a land strews over its turf and moss (`marks`), in the order of their pictures in the atlas.
const MARKS := ["none", "needles", "leaves", "dry", "lichen"]

## Index -> record, in load order; the `trees` and `bushes` shares are rewritten as
## [[species index, share], ...] in `tree_shares` and `bush_shares`.
static var RECORDS: Array = []
static var IDS: PackedStringArray = []
## The biome of each relief the layout decides itself (the last loaded record of that
## `where`), -1 when no loaded bundle gives one.
static var SEA := -1
static var BEACH := -1
static var ROCK := -1
static var PLATEAU := -1
static var SWAMP := -1
## The upper slopes of mountains under the rock and their rock in the cold, with climate 1
## (see LandLayout): the record's warmth window says where.
static var ALPINE := -1
static var GLACIER := -1
## The volcanic land of new worlds (where: volcanic, see LandLayout._volcanic), -1 when no
## loaded bundle gives it.
static var VOLCANIC := -1
## The biomes with hot springs (`water_heat`).
static var HOT: Array = []
## The land of the far islands of new worlds (where: island, islands 1); its variants (a
## tropical island, a rocky one) by the column's climate, as a beach's. -1 when no bundle gives it.
static var ISLAND := -1
## The climate biomes, most specific first (see pick).
static var CLIMATE: Array = []
## Biomes of a relief with a warmth or moisture window of their own (a tropical beach,
## a mangrove swamp): `where` -> their indices, most specific first. With climate 1 they
## stand for the relief where their windows hold the column's climate (see relief).
static var VARIANTS: Dictionary = {}
## The kinds of caves (where: cave) of the upper and of the lower tier of halls, in load
## order, and the sum of their `cave_share` (see cave).
static var CAVES: Array = [[], []]
static var CAVE_SHARES := PackedFloat32Array([0.0, 0.0])
## The kinds of caves that take the place of another (`instead_of`): that one's index -> theirs, in load order (see
## cave_instead).
static var CAVES_INSTEAD: Dictionary = {}
## The warmth (of a column's climate at the sea, see LandLayout) from which no snow lies
## on the heights all year: the lowest warmth of a biome that says `snowless_peaks` (a
## desert), above 1 when none does.
static var SNOWLESS_FROM := 2.0


static func _static_init() -> void:
	refresh()


## Reads the biomes of the loaded bundles; with `only`, of those of its bundles alone (the
## map of «New world» for the mods chosen there, see tables).
static func refresh(only: Variant = null) -> void:
	RECORDS = []
	IDS = []
	SEA = -1
	BEACH = -1
	ROCK = -1
	PLATEAU = -1
	SWAMP = -1
	ALPINE = -1
	GLACIER = -1
	VOLCANIC = -1
	HOT = []
	ISLAND = -1
	CLIMATE = []
	VARIANTS = {}
	CAVES = [[], []]
	CAVE_SHARES = PackedFloat32Array([0.0, 0.0])
	CAVES_INSTEAD = {}
	SNOWLESS_FROM = 2.0
	for r in Content.records_of("biomes", only) if only is Array else Content.records("biomes"):
		var b: Dictionary = r.duplicate()
		b.tree_shares = _shares(b.trees, Trees.SPECIES)
		b.bush_shares = _shares(b.bushes, Bushes.TYPES)
		b.area = (b.warmth[1] - b.warmth[0]) * (b.moisture[1] - b.moisture[0])
		# The windows with the setting drylands 1 (see dry_warmth), and their area.
		b.dry_w = b.dry_warmth if b.dry_warmth.size() == 2 else b.warmth
		b.dry_m = b.dry_moisture if b.dry_moisture.size() == 2 else b.moisture
		b.dry_area = (b.dry_w[1] - b.dry_w[0]) * (b.dry_m[1] - b.dry_m[0])
		# The mods' grounds by index (-1 where the field is empty or its bundle not loaded).
		for f: String in ["ground", "ground_below", "ground_above", "crater", "moss"]:
			b[f + "_mat"] = Mat.index(b[f]) if b[f] != "" else -1
		if b.snowless_peaks:
			SNOWLESS_FROM = minf(SNOWLESS_FROM, b.warmth[0])
		var i := RECORDS.size()
		RECORDS.append(b)
		IDS.append(b.id)
		if b.water_heat > 0.0:
			HOT.append(i)
		if b.where == "by_water":
			b.variant = false
			continue
		if b.where == "cave":
			b.variant = false
			if b.instead_of == "":
				var tier := 1 if b.tier == "lower" else 0
				CAVES[tier].append(i)
				CAVE_SHARES[tier] += b.cave_share
			continue
		if b.where == "volcanic":
			VOLCANIC = i
			b.variant = false
			continue
		b.variant = b.where != "climate" and b.where != "alpine" and b.where != "glacier" and b.area < 1.0
		if b.variant:
			if not VARIANTS.has(b.where):
				VARIANTS[b.where] = []
			VARIANTS[b.where].append(i)
			continue
		match b.where:
			"sea":
				SEA = i
			"beach":
				BEACH = i
			"rock":
				ROCK = i
			"plateau":
				PLATEAU = i
			"swamp":
				SWAMP = i
			"island":
				ISLAND = i
			"alpine":
				ALPINE = i
			"glacier":
				GLACIER = i
			_:
				CLIMATE.append(i)
	CLIMATE.sort_custom(_specific)
	_pick_tables()
	for i in RECORDS.size():
		var b: Dictionary = RECORDS[i]
		b.by_water_index = index(b.by_water) if b.by_water != "" else -1
		if b.where == "cave" and index(b.instead_of) >= 0:
			b.under_lands = b.under.map(index)
			CAVES_INSTEAD.get_or_add(index(b.instead_of), []).append(i)
	for w in VARIANTS:
		VARIANTS[w].sort_custom(_specific)


## The tables of the biomes as they are now, for `use`: the map of «New world» lays out
## the land of the bundles chosen there (refresh with `only`) while the world behind it
## plays with its own, swapping the tables round the layout of each frame.
static func tables() -> Array:
	return [RECORDS, IDS, SEA, BEACH, ROCK, PLATEAU, SWAMP, ALPINE, GLACIER, CLIMATE, VARIANTS, CAVES, CAVE_SHARES, VOLCANIC, SNOWLESS_FROM,
		_pick_ids, _pick_win, ISLAND, _dry_ids, _dry_win, CAVES_INSTEAD, HOT]


## Puts back tables `t` (see tables).
static func use(t: Array) -> void:
	RECORDS = t[0]
	IDS = t[1]
	SEA = t[2]
	BEACH = t[3]
	ROCK = t[4]
	PLATEAU = t[5]
	SWAMP = t[6]
	ALPINE = t[7]
	GLACIER = t[8]
	CLIMATE = t[9]
	VARIANTS = t[10]
	CAVES = t[11]
	CAVE_SHARES = t[12]
	VOLCANIC = t[13]
	SNOWLESS_FROM = t[14]
	_pick_ids = t[15]
	_pick_win = t[16]
	ISLAND = t[17]
	_dry_ids = t[18]
	_dry_win = t[19]
	CAVES_INSTEAD = t[20]
	HOT = t[21]


## Whether biome `a` comes before `c`: the smaller window first, the first loaded on a tie.
static func _specific(a: int, c: int) -> bool:
	return RECORDS[a].area < RECORDS[c].area if RECORDS[a].area != RECORDS[c].area else a < c


## `shares` (id -> share) as [[index in `list`, share], ...], the ids not in the list left out.
static func _shares(shares: Dictionary, list: Array) -> Array:
	var out := []
	for id in shares:
		for i in list.size():
			if list[i].id == id:
				out.append([i, shares[id]])
				break
	return out


## Index of the biome with `id`, or -1.
static func index(id: String) -> int:
	for i in RECORDS.size():
		if RECORDS[i].id == id:
			return i
	return -1


## Index of the loaded biome named `name` (the id without its mod), or -1: what the
## places of the playtest page and the shots ask for ("forest", "desert").
static func named(name: String) -> int:
	for i in RECORDS.size():
		if RECORDS[i].id.get_slice(":", 1) == name:
			return i
	return -1


## The climate biome of a column of warmth `t` and moisture `m` (0..1 each), NONE when no
## loaded biome holds them; with `dry` (the world setting drylands 1) by the windows
## dry_warmth and dry_moisture where a biome has them.
static func pick(t: float, m: float, dry := false) -> int:
	# The windows as packed numbers (_pick_win): through the records' dictionaries a pick
	# took 4.6 us, a sixth of laying out a column (2026-12-10).
	var w := _dry_win if dry else _pick_win
	if dry:
		# Cold mountains of the polar zone cool below 0, beyond every window: with drylands 1
		# they take the coldest biome, not none.
		t = clampf(t, 0.0, 1.0)
	var o := 0
	for i: int in (_dry_ids if dry else _pick_ids):
		if t >= w[o] and t <= w[o + 1] and m >= w[o + 2] and m <= w[o + 3]:
			return i
		o += 4
	return NONE


## The climate biomes in CLIMATE's order and their windows, four numbers each (warmth
## from and to, moisture from and to), for pick.
static var _pick_ids := PackedInt32Array()
static var _pick_win := PackedFloat64Array()
## The same with the setting drylands 1: by the windows dry_warmth and dry_moisture, the
## smaller of those first.
static var _dry_ids := PackedInt32Array()
static var _dry_win := PackedFloat64Array()


static func _pick_tables() -> void:
	_pick_ids = PackedInt32Array(CLIMATE)
	_pick_win = PackedFloat64Array()
	for i: int in CLIMATE:
		var b: Dictionary = RECORDS[i]
		_pick_win.append_array([float(b.warmth[0]), float(b.warmth[1]), float(b.moisture[0]), float(b.moisture[1])])
	var dry: Array = CLIMATE.duplicate()
	dry.sort_custom(_dry_specific)
	_dry_ids = PackedInt32Array(dry)
	_dry_win = PackedFloat64Array()
	for i: int in dry:
		var b: Dictionary = RECORDS[i]
		_dry_win.append_array([float(b.dry_w[0]), float(b.dry_w[1]), float(b.dry_m[0]), float(b.dry_m[1])])


## Whether biome `a` comes before `c` with the setting drylands 1 (see _specific).
static func _dry_specific(a: int, c: int) -> bool:
	return RECORDS[a].dry_area < RECORDS[c].dry_area if RECORDS[a].dry_area != RECORDS[c].dry_area else a < c


## The biome of the relief biome `b` (BEACH, SWAMP...) for a column of warmth `t` and
## moisture `m`: its variant whose windows hold them (see VARIANTS), else `b` itself.
static func relief(b: int, t: float, m: float) -> int:
	if b < 0 or b >= RECORDS.size():
		return b
	for i in VARIANTS.get(RECORDS[b].where, []):
		var r: Dictionary = RECORDS[i]
		if t >= r.warmth[0] and t <= r.warmth[1] and m >= r.moisture[0] and m <= r.moisture[1]:
			return i
	return b


## The kind of cave of tier `tier` (0 upper, 1 lower) for the roll `roll` (0..1): each
## kind takes its `cave_share` of the roll in turn; NONE when no bundle gives one.
static func cave(tier: int, roll: float) -> int:
	var left := roll * CAVE_SHARES[tier]
	for i: int in CAVES[tier]:
		left -= RECORDS[i].cave_share
		if left < 0.0:
			return i
	return NONE if CAVES[tier].is_empty() else CAVES[tier][-1]


## The kind of cave of a region that is kind `kind`'s, for the roll `roll` (0..1) under land `land`: one of those that take
## its place there (CAVES_INSTEAD), each with its `cave_share` of the roll in turn, or `kind` itself.
static func cave_instead(kind: int, land: int, roll: float) -> int:
	for i: int in CAVES_INSTEAD.get(kind, []):
		if RECORDS[i].under_lands.is_empty() or land in RECORDS[i].under_lands:
			roll -= RECORDS[i].cave_share
			if roll < 0.0:
				return i
	return kind


## The relief biome `b` stands for ("climate" for a climate biome, "" for NONE).
static func where(b: int) -> String:
	return of(b).get("where", "")


## The grounds of `ground` (see top) trees grow on in biome `b`: grass and its `trees_on`.
static func tree_grounds(b: int, ground: Dictionary) -> Array:
	var out := [Mat.GRASS]
	for g in of(b).get("trees_on", []):
		if ground.has(g):
			out.append(ground[g])
	return out


## The record of biome `b`, {} for NONE.
static func of(b: int) -> Dictionary:
	return RECORDS[b] if b >= 0 and b < RECORDS.size() else {}


## The species of the tree biome `b` grows for the roll `roll` (0..1): each species takes
## its share of the roll in turn; what is left grows nothing (-1).
static func tree(b: int, roll: float) -> int:
	return _roll(of(b).get("tree_shares", []), roll)


## The type of the bush biome `b` grows for the roll `roll`, -1 for none (see tree).
static func bush(b: int, roll: float) -> int:
	return _roll(of(b).get("bush_shares", []), roll)


static func _roll(shares: Array, roll: float) -> int:
	for s in shares:
		if roll < s[1]:
			return s[0]
		roll -= s[1]
	return -1


## The chance of a tree on a lattice column of biome `b`, and the chance in its groves
## (where the forest noise is high).
static func tree_chance(b: int) -> float:
	return of(b).get("tree_chance", 0.0)


static func groves(b: int) -> float:
	return of(b).get("groves", 0.0)


## One bush try per this many cells of biome `b`; 0 for none.
static func sparsity(b: int) -> int:
	return of(b).get("bush_sparsity", 0)


## The material biome `b` lays on top, of `ground` (the generator's grounds by the names
## of the `top` field: grass, dirt, stone, and the loaded mods' materials of the roles
## beach as sand, bank as clay, snow, peat, salt, ice); its `ground` (a material of a mod) when
## that is loaded; grass unless its record says otherwise.
static func top(b: int, ground: Dictionary) -> int:
	var own: int = of(b).get("ground_mat", -1)
	return own if own >= 0 else ground.get(of(b).get("top", "grass"), Mat.GRASS)


## The material that shows in patches of biome `b` where the soil noise is above its
## `clay_above` (clay unless its record says otherwise), of `ground` (see top).
static func clay_as(b: int, ground: Dictionary) -> int:
	var own: int = of(b).get("ground_above_mat", -1)
	return own if own >= 0 else ground.get(of(b).get("clay_as", "clay"), Mat.GRASS)


## The material that shows in patches of biome `b`'s grass where the soil noise is above its
## `moss_above` (with the setting grounds 1): its `moss`, -1 for none.
static func moss_as(b: int) -> int:
	return of(b).get("moss_mat", -1)


## The material that shows in patches of biome `b` where the soil noise is below its
## `stone_below`: its `ground_below`, else stone.
static func stone_as(b: int) -> int:
	var own: int = of(b).get("ground_below_mat", -1)
	return own if own >= 0 else Mat.STONE


## The colours biome `b`'s grounds and water take (its `tints`): material -> colour, by
## the materials the names of the `top` field stand for in the loaded mods (see top) and
## water; empty for NONE.
static func tints(b: int) -> Dictionary:
	var out := {}
	var named: Dictionary = of(b).get("tints", {})
	if named.is_empty():
		return out
	var grounds := {"grass": Mat.GRASS, "dirt": Mat.DIRT, "sand": Mat.of_role("beach", -1),
		"clay": Mat.of_role("bank", -1), "snow": Mat.of_role("snow", -1), "peat": Mat.of_role("peat", -1),
		"salt": Mat.of_role("salt", -1), "water": Mat.WATER}
	for name: String in named:
		var m: int = grounds.get(name, -1)
		if m >= 0:
			out[m] = named[name]
	return out


## The kind of marks biome `b` strews over its turf and moss (an index of MARKS).
static func marks(b: int) -> int:
	return maxi(MARKS.find(of(b).get("marks", "none")), 0)


## The colour of biome `b` on the map; a dull green for NONE.
static func color(b: int) -> Color:
	return of(b).get("color", Color(0.45, 0.5, 0.35))


## How thick a fog lies over biome `b`'s ground (its `mist`, 0..1).
static func mist(b: int) -> float:
	return of(b).get("mist", 0.0)


## How warm (degrees) the water in the land of biome `b` feels to a body: hot springs (its `water_heat`), 0 for plain water.
static func water_heat(b: int) -> float:
	return RECORDS[b].get("water_heat", 0.0) if b >= 0 and b < RECORDS.size() else 0.0


## How strong the northern lights are over biome `b` on a clear winter night (its `aurora`,
## 0..1; the client's AirEffects).
static func aurora(b: int) -> float:
	return of(b).get("aurora", 0.0)


## The biome land of biome `b` takes within its `by_water_reach` cells of a lake or a
## river (an oasis), -1 for none.
static func by_water(b: int) -> int:
	return of(b).get("by_water_index", -1)


static func sandstorms(b: int) -> bool:
	return of(b).get("sandstorms", false)


## What the whirls of wind of biome `b` are of (Whirls): "dust", "leaves" or "" where there are none.
static func whirl(b: int) -> String:
	return of(b).get("whirl", "")


## Whether the player may start in biome `b`: a biome that says `spawn`, or any climate
## biome when none does.
static func spawn_ok(b: int) -> bool:
	if b < 0 or b >= RECORDS.size() or not b in CLIMATE:
		return false
	for i in CLIMATE:
		if RECORDS[i].spawn:
			return RECORDS[b].spawn
	return true


## The number the world setting `start` keeps for biome `b` (LandBase.DEFAULT_SETTINGS), made of its id,
## so it is the same whatever mods are loaded; 0 for the one a world starts in without a choice (`spawn`).
static func start_number(b: int) -> int:
	var r := of(b)
	return 0 if r.is_empty() or r.spawn else number_of(r.id)


## The start number of the biome with id `id`.
static func number_of(id: String) -> int:
	return maxi(1, id.hash() & 0x7fffffff)


## The biome a world of the setting `start` starts in: -1 when no loaded bundle gives it (any longer).
static func start_of(number: int) -> int:
	for b in RECORDS.size():
		if RECORDS[b].start != "" and start_number(b) == number:
			return b
	return -1


## Whether a biome of bundles `bundles`, loaded or not, gives start number `number`.
static func may_start(number: int, bundles: Array) -> bool:
	return Content.records_of("biomes", bundles).any(func(r: Dictionary) -> bool:
		return r.start != "" and (0 if r.spawn else number_of(r.id)) == number)


## The title of biome `b` for the player, "" for NONE.
static func title(b: int) -> String:
	return of(b).get("title", "")


## What is wrong with the loaded biomes for the engine, if anything: a window must not
## be empty, and a relief may have one biome without a window of its own (the kinds of
## caves are many by design).
static func check() -> PackedStringArray:
	var out: PackedStringArray = []
	var seen := {}
	for b in RECORDS:
		if b.warmth[0] > b.warmth[1] or b.moisture[0] > b.moisture[1]:
			out.append("biomes: `%s`: an empty warmth or moisture window" % b.id)
		if b.where != "climate" and b.where != "cave" and not b.variant:
			if seen.has(b.where):
				out.append("biomes: `%s` and `%s` both stand for the %s" % [seen[b.where], b.id, b.where])
			seen[b.where] = b.id
	return out
