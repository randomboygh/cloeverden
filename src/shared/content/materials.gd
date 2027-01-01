extends RefCounted
## Cell materials, read from `content/*/data/materials.yaml` (see Content). A cell
## holds a material's index: the order of the records, with `core:air` first so an
## empty cell is 0. The engine names only the five materials of the core mod (Mat.AIR,
## GRASS, DIRT, STONE, WATER); the rest it asks for by `role`: the material of the
## beaches and deserts (BEACH), of river banks and bogs (BANK), of mountain slopes
## (SCREE), the ore in the rock (ORE: the first loaded, every ore in ORES), a tree's trunk
## (LOG) and crown (LEAVES), each the last loaded material of that role or -1 when no mod gives one (the generator
## then lays dirt or stone, and no tree can stand). `index(id)` finds any other.

const Content := preload("res://src/shared/content/content.gd")

## Flag bits of `flags`.
const SOLID := 1
const ROOF := 2
const SLOPE := 4

## Materials the engine itself refers to; the validator demands them.
const KNOWN := {
	"AIR": "core:air", "GRASS": "core:grass", "DIRT": "core:dirt", "STONE": "core:stone",
	"WATER": "core:water",
}
## The roles the engine asks materials for (the `role` field), and the static var each
## fills.
const ROLES := {
	"beach": "BEACH", "bank": "BANK", "scree": "SCREE", "snow": "SNOW", "peat": "PEAT", "salt": "SALT", "ice": "ICE", "ore": "ORE", "trunk": "LOG", "crown": "LEAVES",
	"bed": "BED", "bed_wet": "BED_WET", "mycelium": "MYCELIUM", "moss": "MOSS_GROUND",
}
## Bits of `shader_bits`, one word per material for world.gdshader: the priority at a
## boundary (low 4 bits), DRAINS (no puddles), and the kind of patches on open ground
## (`ground`: none, soil, sand, rock) in bits 5 and 6, from bit 8 the look of its
## borders (BORDERS), from bit 11 whether they are ragged on the sides of cells too
## (`side_fray`, 0..7: over 0), from bit 14 how brightly it shines by itself (`glow` × 15).
const PRIORITY_MASK := 15
const DRAINS := 16
const GROUND_SHIFT := 5
const SIDE_FRAY_SHIFT := 11
## The material shines by itself (`glow` over zero): bits 14..17 hold glow × 15.
const GLOW_SHIFT := 14
## The look of a ground's borders with the ground beside, bits 8..10 and, its fourth bit, 18: BORDERS is the order of the
## table of world.gdshader, the looser ground later: of two that meet the later gives the look. `laid`, what is laid by hand
## and any other material of a `priority`, only ever lies over the ground beside.
const BORDER_SHIFT := 8
const BORDER_HIGH := 15
const BORDERS := ["chips", "lobes", "crumbs", "pebbles", "grains", "tufts", "dust", "waves", "laid"]
## Which ground has which, by its `marks`; `fray` makes it dust, `wavy` waves.
const BORDER_OF := {
	"rock": "chips", "basalt": "chips", "ice": "chips", "reef": "chips", "moss": "lobes", "snow": "lobes", "clay": "lobes", "soil": "crumbs", "peat": "crumbs",
	"mycelium": "crumbs", "bed": "crumbs", "scree": "pebbles", "sand": "grains", "turf": "tufts", "salt": "dust", "ash": "dust",
}
## Under snow the lines of its top's texture darker than `snow_relief` show through as blue
## shades: bits 19..21 hold (snow_relief - 0.2) / 0.02, 1..7, 0 for none.
const SNOW_RELIEF_SHIFT := 19
## The material is molten rock, drawn flowing (`molten`: lava).
const MOLTEN := 1 << 22
## The kind of marks of wear drawn over a laid pattern (`wear`, WEARS), bits 23..24 and, its third bit, 30; its tops
## are never mirrored.
const WEAR_SHIFT := 23
const WEAR_HIGH := 28
const WEARS := ["none", "wood", "tile", "stone", "lime", "metal", "block"]
## The kind of marks strewn over natural ground (`marks`), so that its tiles do not repeat, bits 25..29. MARKS is the order
## of their rows in PixelTextures.MARKS_PICTURE (tools/art/ground_marks reads it here): the grounds, the ores, whose face they
## draw whole, and a tilled bed. The last number five bits hold, 31, is no kind here: the shader's for the season's snow.
const MARKS_SHIFT := 25
const MARKS := ["none", "soil", "turf", "moss", "sand", "clay", "rock", "basalt", "ice", "snow", "salt", "peat", "ash", "scree", "mycelium", "reef",
	"copper", "tin", "iron", "silver", "gold", "platinum", "bed"]
## The bit main.gd adds for the log and the barks: they clear round the player.
const TRUNK := 128
const GROUNDS := ["none", "soil", "sand", "rock"]

static var AIR := 0
static var GRASS := 0
static var DIRT := 0
static var STONE := 0
static var WATER := 0
## The materials of the roles (see ROLES), -1 when no mod gives one.
static var BEACH := -1
static var BANK := -1
static var SCREE := -1
static var SNOW := -1
static var PEAT := -1
static var SALT := -1
static var ICE := -1
static var ORE := -1
static var LOG := -1
static var LEAVES := -1
## Tilled ground (a bed, WorldData.fields), dry and wet.
static var BED := -1
static var BED_WET := -1
## The floor of a mushroom cave: moss and mushrooms grow on it (Grass.kinds).
static var MYCELIUM := -1
## A carpet of moss on the ground of the woods: a dense low carpet grows on it (Grass.kinds).
static var MOSS_GROUND := -1
static var COUNT := 0
## How many of them have a place in the atlas of textures: those drawn as models of voxels (`models`: a crystal's druses)
## have none and come after the rest (Content._put_models_last).
static var TILED := 0
## What each material becomes mown (its `mow`, an index), -1 for none (Tools.mown).
static var mow_to: PackedInt32Array = []
## What the top of each material becomes walked over often (its `tread`, an index: grass
## into a trodden path), -1 for none (ActionsDig.wear).
static var tread_to: PackedInt32Array = []
## What the top of each material becomes where a forest fire went over it (its `scorch`,
## an index: grass into scorched ground), -1 for none (Wildfire).
static var scorch_to: PackedInt32Array = []
## The next stage of each stage of a burn (its `regrow`, an index: scorched ground into an
## old burn), -1 for the last (ActionsNature._scorch_back).
static var regrow_to: PackedInt32Array = []
## 1 for each material that is a stage of a burn (one some `scorch` leads to, or its `regrow`s).
static var burn_stage := PackedByteArray()
## How fast a body walks on top of each material (its `pace`, 1 for most: a path is
## quicker; Body.speed_at).
static var paces: PackedFloat32Array = []
## 1 for each material laid into the top of natural ground in place of it, a road (its
## `laid`: paving, a boardwalk; ActionsBuild.lay_spot), 0 for the others.
static var laid := PackedByteArray()
## 1 for each material chalk draws on (its `draws`; Drawings).
static var drawable := PackedByteArray()
## role -> the last material of that role (of_role), filled by refresh.
static var BY_ROLE := {}
## Every material of role ore, and the running sum of their `veins` (see vein_at).
static var ORES: PackedInt32Array = []
static var ORE_SUMS: PackedFloat32Array = []
## The running sum of the ores' `island_veins` (as ORES), for the rock of far islands (see island_vein_at).
static var ISLAND_SUMS: PackedFloat32Array = []
## Every material of role coral: the reefs round far islands (LandLayout, islands 1).
static var CORALS: PackedInt32Array = []

## Index -> id (`core:grass`), title shown to players, record from the data file.
static var IDS: PackedStringArray = []
static var NAMES: PackedStringArray = []
static var RECORDS: Array = []
## Blocks the player can place, in hotbar order.
static var PLACEABLE: Array = []
static var flags: PackedByteArray = []
## How round the cut corners of natural ground are, by material: 0 a straight cut at
## 45 degrees, 1 a little rounded, 2 a quarter circle (see ChunkMesher.CORNER_P).
static var corner_shape: PackedByteArray = []
## How many cells of the material lie under it where the generator lays it as the top,
## in place of the dirt (the `layers` field).
static var layers: PackedByteArray = []
## The word of each material for the world shader (see DRAINS).
static var shader_bits: PackedInt32Array = []
## Health a touch of each material takes (the `burns` field; 0 for most).
static var burns: PackedFloat32Array = []
## How fast a built cell of each material decays (the `decay` field; 0 never, see Decay).
static var decays: PackedFloat32Array = []
## 1 for a material whose built cells keep the day they were set (WorldData.built): one that
## decays or wears (`decay`, `wear`).
static var ages := PackedByteArray()
## The colour of the light each material casts where it shows to the air (the `light`
## field), and 1 in `lit` for those that cast one (ChunkMesher notes where they show).
static var lights: Array = []
static var lit: PackedByteArray = []
## The colour of the flames that burn on each material round a crater by night (the `rim_flame` field: CraterFires), null
## for none.
static var rim_flames: Array = []
## How far (world units) the light of such a cell reaches.
const LIGHT_REACH := 3.2


static func _static_init() -> void:
	refresh()


## The most materials a cell (a byte) can tell apart, and how many past it the last
## refresh left out.
const MOST := 255
## How many materials with a texture, and barks of trees beside them, the atlas and the mesh hold (6 bits, 63 none:
## PixelTextures, MeshFaces.pack).
const MOST_TILED := 63
static var left_out := 0


static func refresh() -> void:
	RECORDS = Content.records("materials")
	# A cell is a byte: a material past MOST would be another one in every cell (a
	# server's mods, an import), so it is left out and said (engine_problems, 2026-11-27
	# audit DATA-7).
	left_out = maxi(0, RECORDS.size() - MOST)
	if left_out > 0:
		RECORDS = RECORDS.slice(0, MOST)
	COUNT = RECORDS.size()
	TILED = RECORDS.find_custom(func(r: Dictionary) -> bool: return not r.models.is_empty())
	if TILED < 0:
		TILED = COUNT
	IDS = []
	NAMES = []
	flags = []
	corner_shape = []
	layers = []
	shader_bits = []
	burns = []
	decays = []
	ages = PackedByteArray()
	lights = []
	lit = []
	rim_flames = []
	var hotbar := []
	for i in COUNT:
		var r: Dictionary = RECORDS[i]
		IDS.append(r.id)
		NAMES.append(r.title)
		flags.append((SOLID if r.solid else 0) | (ROOF if r.roof else 0) | (SLOPE if r.slope else 0))
		corner_shape.append(["sharp", "soft", "round"].find(r.corners))
		layers.append(r.layers)
		shader_bits.append(r.priority | (DRAINS if r.drains else 0) | (GROUNDS.find(r.ground) << GROUND_SHIFT) | _border_bits(border_of(r)) | (r.side_fray << SIDE_FRAY_SHIFT) | (roundi(r.glow * 15.0) << GLOW_SHIFT) | (MOLTEN if r.molten else 0) | _wear_bits(WEARS.find(r.wear)) | (MARKS.find(r.marks) << MARKS_SHIFT) | (_relief_step(r.snow_relief) << SNOW_RELIEF_SHIFT))
		burns.append(r.burns)
		decays.append(r.decay)
		ages.append(1 if r.decay > 0.0 or WEARS.find(r.wear) > 0 else 0)
		lights.append(r.light)
		lit.append(1 if r.light != null else 0)
		rim_flames.append(r.rim_flame)
		if r.hotbar > 0:
			hotbar.append([r.hotbar, i])
	hotbar.sort()
	PLACEABLE = []
	for h in hotbar:
		PLACEABLE.append(h[1])
	mow_to = PackedInt32Array()
	tread_to = PackedInt32Array()
	scorch_to = PackedInt32Array()
	regrow_to = PackedInt32Array()
	paces = PackedFloat32Array()
	laid = PackedByteArray()
	drawable = PackedByteArray()
	for r: Dictionary in RECORDS:
		mow_to.append(index(r.mow) if r.mow != "" else -1)
		tread_to.append(index(r.tread) if r.tread != "" else -1)
		scorch_to.append(index(r.scorch) if r.scorch != "" else -1)
		regrow_to.append(index(r.regrow) if r.regrow != "" else -1)
		paces.append(r.pace)
		laid.append(1 if r.laid else 0)
		drawable.append(1 if r.draws else 0)
	burn_stage = PackedByteArray()
	burn_stage.resize(RECORDS.size())
	for first in scorch_to:
		var at := first
		for i in 8:
			if at < 0 or burn_stage[at] != 0:
				break
			burn_stage[at] = 1
			at = regrow_to[at]
	AIR = index(KNOWN.AIR)
	GRASS = index(KNOWN.GRASS)
	DIRT = index(KNOWN.DIRT)
	STONE = index(KNOWN.STONE)
	WATER = index(KNOWN.WATER)
	# The roles: the last loaded material of each (a mod replaces an earlier mod's).
	BEACH = -1
	BANK = -1
	SCREE = -1
	SNOW = -1
	PEAT = -1
	SALT = -1
	ICE = -1
	ORE = -1
	LOG = -1
	LEAVES = -1
	BED = -1
	BED_WET = -1
	MYCELIUM = -1
	MOSS_GROUND = -1
	ORES = []
	ORE_SUMS = []
	ISLAND_SUMS = []
	CORALS = []
	for i in COUNT:
		if RECORDS[i].role == "ore" and RECORDS[i].veins > 0.0:
			ORES.append(i)
			ORE_SUMS.append((ORE_SUMS[-1] if not ORE_SUMS.is_empty() else 0.0) + RECORDS[i].veins)
			var isle: float = RECORDS[i].island_veins if RECORDS[i].island_veins >= 0.0 else RECORDS[i].veins
			ISLAND_SUMS.append((ISLAND_SUMS[-1] if not ISLAND_SUMS.is_empty() else 0.0) + isle)
		if RECORDS[i].role == "coral":
			CORALS.append(i)
	BY_ROLE = {}
	for i in COUNT:
		var role: String = RECORDS[i].role
		if role != "none":
			BY_ROLE[role] = i
			BEACH = i if role == "beach" else BEACH
			BANK = i if role == "bank" else BANK
			SCREE = i if role == "scree" else SCREE
			SNOW = i if role == "snow" else SNOW
			PEAT = i if role == "peat" else PEAT
			SALT = i if role == "salt" else SALT
			ICE = i if role == "ice" else ICE
			ORE = i if role == "ore" and ORE < 0 else ORE
			LOG = i if role == "trunk" else LOG
			LEAVES = i if role == "crown" else LEAVES
			BED = i if role == "bed" else BED
			BED_WET = i if role == "bed_wet" else BED_WET
			MYCELIUM = i if role == "mycelium" else MYCELIUM
			MOSS_GROUND = i if role == "moss" else MOSS_GROUND


## The look of the borders of the ground of record `r`, its place in BORDERS.
static func border_of(r: Dictionary) -> int:
	return BORDERS.find("waves" if r.wavy else ("dust" if r.fray > 0 else BORDER_OF.get(r.marks, "laid")))


## The bits of the look of borders `look` in shader_bits.
static func _border_bits(look: int) -> int:
	return (look & 7) << BORDER_SHIFT | (look & 8) << BORDER_HIGH


## The bits of the kind of wear `kind` (an index of WEARS) in shader_bits.
static func _wear_bits(kind: int) -> int:
	return (kind & 3) << WEAR_SHIFT | (kind & 4) << WEAR_HIGH


## The ore of the vein a share `pick` (0..1) of the way through the ores' `veins`, or
## `fallback` when no mod gives an ore.
## The step of `snow_relief` kept in shader_bits (SNOW_RELIEF_SHIFT): 0 for none, else 1..7.
static func _relief_step(v: float) -> int:
	return 0 if v <= 0.0 else clampi(roundi((v - 0.2) / 0.02), 1, 7)


static func vein_at(pick: float, fallback: int) -> int:
	if ORES.is_empty():
		return fallback
	var at := pick * ORE_SUMS[-1]
	for k in ORES.size():
		if at < ORE_SUMS[k]:
			return ORES[k]
	return ORES[-1]


## The ore of a vein in the rock of a far island: as vein_at, by the ores' `island_veins`.
static func island_vein_at(pick: float, fallback: int) -> int:
	if ORES.is_empty() or ISLAND_SUMS[-1] <= 0.0:
		return vein_at(pick, fallback)
	var at := pick * ISLAND_SUMS[-1]
	for k in ORES.size():
		if at < ISLAND_SUMS[k]:
			return ORES[k]
	return ORES[-1]


## Index of the material with `id`, or -1.
static func index(id: String) -> int:
	return IDS.find(id)


## The material of `role` (one of ROLES), `fallback` when no loaded mod gives one.
static func of_role(role: String, fallback: int) -> int:
	return BY_ROLE.get(role, fallback)


## The texture of material `m`: textures/<texture>.png of its bundle (see Content.asset),
## three tiles of PixelTextures.TILE px side by side (the top, the sides and the underside).
static func texture_path(m: int) -> String:
	var r: Dictionary = RECORDS[m]
	var name: String = r.texture if r.texture != "" else r.id.get_slice(":", 1)
	return Content.asset(r, "textures/%s.png" % name)


## Remaps cell values from a world saved with materials in the order `saved` (ids)
## to the materials loaded now: index -> index, as a table, or an empty one when the
## order is the same. A renamed material is found by its `was` (see Content.canon); a saved material no loaded mod has becomes stone.
static func remap(saved: PackedStringArray) -> PackedByteArray:
	if saved == IDS:
		return PackedByteArray()
	var out := PackedByteArray()
	for id in saved:
		var m := index(Content.canon("materials", id))
		out.append(m if m >= 0 else STONE)
	return out


## Whether the materials no land is made without (KNOWN) are loaded, air the first.
static func has_known() -> bool:
	return COUNT > 0 and IDS[0] == KNOWN.AIR and KNOWN.values().all(func(id: String) -> bool: return index(id) >= 0)


## What is wrong with the loaded materials for the engine, if anything.
static func check() -> PackedStringArray:
	var out := engine_problems()
	var places := {}
	for i in COUNT:
		var h: int = RECORDS[i].hotbar
		if h > 0 and places.has(h):
			out.append("materials: `%s` and `%s` share hotbar slot %d" % [IDS[places[h]], IDS[i], h])
		places[h] = i
	return out


## What makes the loaded materials unfit for the cells: air not first, a material the
## engine needs missing, more than MOST (those were left out). Mods.activate and rescan
## say them at run time, not only the validator (2026-11-27 audit DATA-7).
static func engine_problems() -> PackedStringArray:
	var out: PackedStringArray = []
	if COUNT == 0 or IDS[0] != KNOWN.AIR:
		out.append("materials: `%s` must be the first material (an empty cell is 0)" % KNOWN.AIR)
	for name in KNOWN:
		if index(KNOWN[name]) < 0:
			out.append("materials: the engine needs `%s`" % KNOWN[name])
	if left_out > 0:
		out.append("materials: at most %d materials fit in a cell; %d more were left out" % [MOST, left_out])
	if TILED > MOST_TILED:
		out.append("materials: %d materials with a texture, the atlas holds %d; the last are drawn wrong" % [TILED, MOST_TILED])
	return out


static func is_solid(m: int) -> bool:
	return flags[m] & SOLID != 0


## Solid cells that count as a roof for the level cutaway (tree trunks and crowns do not).
static func is_roof(m: int) -> bool:
	return flags[m] & ROOF != 0


## Whether `m` is a bed, dry or wet (see BED).
static func is_bed(m: int) -> bool:
	return m >= 0 and (m == BED or m == BED_WET)


## Whether chalk draws on material `m` (see drawable).
static func draws(m: int) -> bool:
	return m >= 0 and m < drawable.size() and drawable[m] != 0


## Whether `m` is laid into the top of natural ground, a road (see laid).
static func is_laid(m: int) -> bool:
	return m >= 0 and m < laid.size() and laid[m] != 0


## Loose ground that lies as a slope where it steps down one level (see WorldData.slope_mask).
static func can_slope(m: int) -> bool:
	return flags[m] & SLOPE != 0
