extends RefCounted
## Plants on grass: what each gives when the layer of grass it grows on is cut (see the
## material's `mow`). Which plants grow where is Grass.plants_on, the same for the
## client that draws them and the server that hands out what they give.

const Content := preload("res://src/shared/content/content.gd")

## The kinds of plant the world grows (a record's `kind`, see Grass for where each
## grows): the id of the loaded plant of each kind, "" when no mod gives one, so that
## kind does not grow. A plant of kind `custom` brings its own picture (`sprite`, a row
## of `frames` frames of PixelTextures.PLANT_W x PLANT_H px in the bundle's
## sprites/plants/) and says where it grows (`grows`: on open grass, in the shade of
## crowns, in the woods (that shade and the open ground round it) or on the banks), how much of that ground it covers and whether in clumps;
## any number of those grow side by side (CUSTOM, each with its frames after the last).
## A crop (kind `crop`, grows `field`) is drawn the same way, a frame a stage of its
## growth, the last one ripe; it grows only where it was sown on a bed (WorldData.fields).
## A sapling (kind `sapling`) is planted from a tree's seed on open ground, drawn a frame a
## stage the same way, and grown it becomes its `tree` (a species of Trees). A frame may be
## `across` columns wide, drawn as that many cards side by side. A giant (kind `giant`) is
## the one frame four ripe beds of a crop grown together are drawn with (the crop's `giant`).
## Weeds (kind `weed`, one record, WEED) come up by themselves on beds, drawn a frame a stage
## between the crop's rows (ActionsFarm.weeds_of).
const KINDS := {"TUFT": "tuft", "TALL": "tall_grass", "FLOWERS": "flowers", "HERBS": "herbs",
	"EARS": "ears", "REEDS": "reeds", "MOSS": "moss", "MUSHROOMS": "mushrooms", "GLOW": "glow_mushrooms",
	"CUSTOM": "custom", "CROP": "crop", "SAPLING": "sapling", "GIANT": "giant", "WEED": "weed"}

static var TUFT := ""
static var TALL := ""
static var FLOWERS := ""
static var HERBS := ""
static var EARS := ""
static var REEDS := ""
static var MOSS := ""
static var MUSHROOMS := ""
static var GLOW := ""
static var WEED := ""

## Id -> record from `content/*/data/plants.yaml` (see Content): id, title, kind, gives
## (item id -> how many), chance, finds (item id -> the chance of one besides), pick (picked by hand rather than cut, for the hint).
static var BY_ID := {}
## kind -> the id of the last loaded plant of that kind.
static var BY_KIND := {}
## The custom plants in load order, each the record with `first`: the index of its
## first frame among all custom frames (see Grass.CUSTOM).
static var CUSTOM: Array = []
## By custom frame column (Grass.CUSTOM + column): how many cards side by side draw the
## frame starting at that column (its plant's `across`), 0 for the other columns of a
## wide frame.
static var ACROSS := PackedByteArray()
## By custom frame column: the id of the plant it is of (custom_of; every plant of every cell asks).
static var OWNER := PackedStringArray()
## The plant that grows in fairy rings (its `rings` above 0; the last loaded such), ""
## none, its index in BY_ID and the share of the places that hold a ring (Grass.fairy_ring).
static var RING := ""
static var RING_INDEX := -1
static var RING_SHARE := 0.0
## The share of the forest cells with a high glow noise that grow glowing mushrooms (`forest_chance`).
static var GLOW_WOOD := 0.55
## The share of the ground cells beside a trunk where mushrooms come up against its bark (the mushrooms' `trunks`,
## Grass.at_trunk).
static var TRUNK_SHARE := 0.0
## The wild custom plants that come up against trunks too (their `trunks` or `stumps` above 0: honey fungus),
## each [its first frame, its frames, the share by a standing trunk, by a stump or a lying one, its biomes (none:
## anywhere)] (Grass._by_trunk).
static var AT_TRUNKS: Array = []
## The wild custom plants that grow only over ore (their `over_ore`: copperwort, rustwort), each [its first frame,
## its frames, its `cover`, the ores' material ids, its `ore_depth`, its biomes (none: anywhere)]
## (Grass._over_ore); they keep out of the other custom plants' rules.
static var OVER_ORE: Array = []
## The custom plants that stop a body (`solid`: a cactus), id -> record; empty when no
## loaded plant does (Grass.solid_plant, Body), and whether all of them grow on `bare`
## ground (then none stands on grass).
static var SOLID := {}
static var SOLID_BARE := true
## The items a crop or a sapling gives (its seeds among them): a plant's `finds` of one of
## them is a seed, found `luck` times as often (harvest).
static var SEED_ITEMS := {}
## What two ripe crops side by side cross into (their `crosses`, backlog 2г item 32), both ways:
## crop id -> {the other crop's id -> [the crop they make, the chance a day]}.
static var CROSSES := {}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	BY_ID = {}
	BY_KIND = {}
	CUSTOM = []
	ACROSS = PackedByteArray()
	OWNER = PackedStringArray()
	RING = ""
	RING_INDEX = -1
	RING_SHARE = 0.0
	SOLID = {}
	SOLID_BARE = true
	SEED_ITEMS = {}
	CROSSES = {}
	AT_TRUNKS = []
	OVER_ORE = []
	var frames := 0
	for r in Content.records("plants"):
		if r.get("rings", 0.0) > 0.0:
			RING = r.id
			RING_INDEX = BY_ID.size()
			RING_SHARE = r.rings
		BY_ID[r.id] = r
		BY_KIND[r.kind] = r.id
		if r.kind in [KINDS.CROP, KINDS.SAPLING]:
			for item: String in r.get("gives", {}):
				SEED_ITEMS[item] = true
		for e: Dictionary in r.get("crosses", []):
			for pair: Array in [[r.id, e.with], [e.with, r.id]]:
				if not CROSSES.has(pair[0]):
					CROSSES[pair[0]] = {}
				CROSSES[pair[0]][pair[1]] = [e.makes, float(e.get("chance", 0.1))]
		if r.kind in [KINDS.CUSTOM, KINDS.CROP, KINDS.SAPLING, KINDS.GIANT, KINDS.WEED]:
			var c: Dictionary = r.duplicate()
			c.first = frames
			frames += columns(r)
			CUSTOM.append(c)
			var stumps: float = r.get("stumps", -1.0)
			if r.kind == KINDS.CUSTOM and (r.get("trunks", 0.0) > 0.0 or stumps > 0.0):
				AT_TRUNKS.append([c.first, int(r.get("frames", 1)), float(r.get("trunks", 0.0)),
					stumps if stumps >= 0.0 else float(r.get("trunks", 0.0)), r.get("biomes", [])])
			if r.kind == KINDS.CUSTOM and not r.get("over_ore", []).is_empty():
				OVER_ORE.append([c.first, int(r.get("frames", 1)), float(r.get("cover", 0.3)), r.over_ore,
					int(r.get("ore_depth", 8)), r.get("biomes", [])])
			if r.get("solid", false) and r.kind == KINDS.CUSTOM:
				SOLID[r.id] = r
				SOLID_BARE = SOLID_BARE and r.get("grows", "") == "bare"
			var across: int = r.get("across", 1)
			for k in columns(r):
				ACROSS.append(across if k % across == 0 else 0)
				OWNER.append(r.id)
	TUFT = of_kind(KINDS.TUFT)
	TALL = of_kind(KINDS.TALL)
	FLOWERS = of_kind(KINDS.FLOWERS)
	HERBS = of_kind(KINDS.HERBS)
	EARS = of_kind(KINDS.EARS)
	REEDS = of_kind(KINDS.REEDS)
	MOSS = of_kind(KINDS.MOSS)
	MUSHROOMS = of_kind(KINDS.MUSHROOMS)
	GLOW = of_kind(KINDS.GLOW)
	WEED = of_kind(KINDS.WEED)
	GLOW_WOOD = BY_ID.get(GLOW, {}).get("forest_chance", 0.55)
	TRUNK_SHARE = BY_ID.get(MUSHROOMS, {}).get("trunks", 0.0)


## The id of the plant of `kind`, "" when none is loaded.
static func of_kind(kind: String) -> String:
	return BY_KIND.get(kind, "")


## The kind of plant `id`, "" for none.
static func kind_of(id: String) -> String:
	return BY_ID.get(id, {}).get("kind", "")


## How many frames the custom plants have together (the columns after the engine's
## own in the plant texture).
static func custom_frames() -> int:
	return 0 if CUSTOM.is_empty() else CUSTOM[-1].first + columns(CUSTOM[-1])


## How many ways round a plant whose head turns after the sun (`looks: sun`) is drawn: its frames once for each, turned
## to the right by that part of a circle more each time (grass.gdshader has the same).
const SUN_VIEWS := 16


## How many columns of PixelTextures.PLANT_W px the sprite of custom plant `c` has: its
## frames, each `across` wide, twice over for one that `looks` some other way at times
## (folded, open at night: the second half), SUN_VIEWS times for one that turns after the sun.
static func columns(c: Dictionary) -> int:
	var looks: String = c.get("looks", "")
	return c.frames * c.get("across", 1) * (1 if looks == "" else (SUN_VIEWS if looks == "sun" else 2))


## How many columns past its own the other look of the column of custom plant `c` is (see
## columns; the next way round for one that turns after the sun), 0 for a plant with one look.
static func looks_shift(c: Dictionary) -> int:
	return c.frames * c.get("across", 1) if c.get("looks", "") != "" else 0


## The custom plant whose frame `frame` (among all custom frames) is, "" past the end.
static func custom_of(frame: int) -> String:
	return OWNER[frame] if frame < OWNER.size() else ""


## Whether plant `id` is a crop (sown on a bed, see WorldData.fields).
static func is_crop(id: String) -> bool:
	return kind_of(id) == KINDS.CROP


## Whether plant `id` is a sapling (planted from a tree's seed, grows into its `tree`).
static func is_sapling(id: String) -> bool:
	return kind_of(id) == KINDS.SAPLING


## Whether plant `id` grows from what is sown or planted (a crop or a sapling: an item's `crop`).
static func is_sown(id: String) -> bool:
	return is_crop(id) or is_sapling(id)


## The custom record (CUSTOM, with its `first` frame) of plant `id`, {} for none.
static func custom(id: String) -> Dictionary:
	for c in CUSTOM:
		if c.id == id:
			return c
	return {}


## The stage (frame, 0 a sprout .. frames - 1 ripe) of crop `id` that has grown `grown`
## days; a sapling shows its last frame before it is grown (grown, it is a tree).
static func stage(id: String, grown: float) -> int:
	var c: Dictionary = BY_ID.get(id, {})
	if c.is_empty():
		return 0
	var last: int = c.frames - 1
	if last <= 0:
		return 0
	if c.grow_days <= 0.0 or grown >= c.grow_days:
		return last
	if c.kind == KINDS.SAPLING:
		var span: float = c.grow_days * (c.young if c.young > 0.0 else 1.0)
		return mini(last, floori(grown / span * c.frames))
	return mini(last - 1, floori(grown / c.grow_days * last))


## Whether sapling `id` grown `grown` days is a young tree by now (its `young` share of
## its `grow_days`; never when it has no young stage).
static func young(id: String, grown: float) -> bool:
	var c: Dictionary = BY_ID.get(id, {})
	return not c.is_empty() and c.get("young", 0.0) > 0.0 and grown >= c.grow_days * c.young


## How many days sapling `id` has grown in the middle of its stage `at` (stage).
static func days_at(id: String, at: int) -> float:
	var c: Dictionary = BY_ID.get(id, {})
	var span: float = float(c.get("grow_days", 1.0)) * (c.young if c.get("young", 0.0) > 0.0 else 1.0)
	return span * (at + 0.5) / maxf(float(c.get("frames", 1)), 1.0)


## What ripe crops `a` and `b` side by side cross into: [the crop, the chance a day], [] for nothing
## (CROSSES; a crop the loaded content lacks makes nothing).
static func cross(a: String, b: String) -> Array:
	var c: Array = CROSSES.get(a, {}).get(b, [])
	return c if not c.is_empty() and is_crop(c[0]) else []


## Whether crop `id` grown `grown` days is ripe.
static func ripe(id: String, grown: float) -> bool:
	var c: Dictionary = BY_ID.get(id, {})
	return not c.is_empty() and grown >= c.grow_days


## The path of the picture of custom plant `c` (a record of CUSTOM).
static func sprite_path(c: Dictionary) -> String:
	return Content.asset(c, "sprites/plants/%s.png" % c.sprite)


## What is wrong with the loaded plants for the engine, if anything.
static func check() -> PackedStringArray:
	var out: PackedStringArray = []
	for c in CUSTOM:
		if c.sprite == "":
			out.append("plants: `%s`: a custom plant needs a `sprite`" % c.id)
	return out


## What cutting plants `ids` (one id per plant) gives, item id -> how many, rolled with
## `rng`: its `gives` by its `chance`, and one of each item it `finds` by that item's own,
## `luck` times as often for seeds (SEED_ITEMS; SkillSet.seed_luck, the herbalism skill).
## `found` (item, chance) -> bool says whether a find comes in place of `rng` (the player's Finds).
static func harvest(ids: Array, rng: RandomNumberGenerator, luck := 1.0, found := Callable()) -> Dictionary:
	var out := {}
	for id in ids:
		var p: Dictionary = BY_ID.get(id, {})
		if p.is_empty():
			continue
		if rng.randf() < p.chance:
			for item in p.gives:
				out[item] = out.get(item, 0) + p.gives[item]
		for item in p.get("finds", {}):
			var chance: float = p.finds[item] * (luck if SEED_ITEMS.has(item) else 1.0)
			if (found.call(item, chance) if found.is_valid() else rng.randf() < chance):
				out[item] = out.get(item, 0) + 1
	return out
