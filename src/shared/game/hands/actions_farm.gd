extends "res://src/shared/game/hands/actions_build.gd"
## The rules of the hands, part seven (world_actions.gd): farming (thread «Сделать режим
## земледелия», 2026-11-06). A hoe tills grass or bare ground into a bed (Mat.BED); seeds
## of a crop (an item with `crop`, a plant of kind crop) are sown on a bed; a watering
## can wets it (Mat.BED_WET) for WET_DAYS, and so does rain on a bed under the open sky;
## a crop grows only in the warm seasons on a wet bed, its `grow_days` until it is ripe,
## and dies in winter unripe (grow_fields, a step of the session); a ripe one waits out the
## winter and is reaped then or in spring (backlog 2и item 5). Clock.FROST_WARN_DAYS before winter
## every player is told to bring the harvest in (warn_frost). A ripe crop is reaped by bare
## hands and a sickle, by a scythe when it is cut by one (`mown`), and gives what its
## `gives` says. The bed's crop, growth and wetness are WorldData.fields; the work
## teaches the skill of farming (role "farm"). A tree's seed (an item whose `crop` is a
## plant of kind sapling) is planted on open ground on the trees' lattice (odd x and z,
## away from other trees); the sapling grows in the warm seasons, wet or dry, and grown
## becomes its tree (Growth.place) where there is room for one. A crop's seeds may be
## sown on grass or bare ground without tilling (a wild sowing, thread «Улучшить посадку
## и кнопку в земледелии», 2026-11-25): it is watered and grows like one on a bed, but
## only WILD_SPROUTS of them come up and its crop is of WILD_QUALITY of its seed's. A
## fertiliser (an item with `fertilises`, compost) is put on a bed like seeds: the bed's
## crop grows that many times faster until it is reaped, or for the `feeds_for` harvests of a lasting one (volcanic
## ash; fertilise, fed_of, lasts_of); a crop with `leaves_fed` (peas) leaves its bed so fertilised. Pumice (an item with
## `keeps_wet`) put in a bed the same way stays there and keeps it wet that many times longer (keeps_of). A crop's
## `grows` says where its seeds go (sown_on, thread «Сделать, чтобы все растения давали
## семена», 2026-12-16): `water` on the surface of still water (a water lily), `bare` on open
## ground other than grass (a cactus on sand or stone), both growing without watering;
## `shade` on a bed or untilled ground under the crowns or by them (mushrooms, moss); else
## on a bed or untilled ground anywhere. Now and then four ripe beds of one crop side by side
## (a square of 2x2 in one chunk) grow together into its giant (ideas 2г item 20, try_giant),
## reaped at once for the giant's own `gives`. A ripe crop watered beside another it crosses with
## (a plant's `crosses`: flowers, ideas 2г item 32) now and then makes a third (cross). Birds that peck (a creature's `pecks`, crows) come
## down on a ripe crop and take a share of its harvest (peck, pecked_of: the record's eighth
## field), unless a scarecrow keeps that bed (Wildlife; backlog 2г item 19).
## Under a greenhouse (a thing set down whose item has `greenhouse`, Placed.greenhouse_over;
## backlog 2g item 21) the crops are sown and grow in winter too, at that share of their pace,
## in the warm seasons at its `greenhouse_warm` (faster), and no rain wets those beds.
## Weeds (the plant of kind weed, Plants.WEED; ideas 2г item 33) come up by themselves on a bed,
## sown or not, at their `sprouts` a day in the warm seasons (`under_glass` of it under a greenhouse),
## grow through their frames in `grow_days` and slow the crop to `slows` of its pace as they grow
## (weed_pace); winter takes them. Bare hands or a hoe weed them (weed; a ripe crop is reaped first): grown, they give their
## `gives` (pulled weeds). The days they have grown are the record's ninth field (weeds_of).
## A bed waters itself (auto_water, thread «Придумать автополив грядок», 2026-12-18): one within
## DITCH_REACH cells of fresh water a little below it (a ditch dug to a lake or a river, a pond,
## their shores; not the sea) is never dry, and a drip barrel (a rain catcher with `drips`) wets
## the dry beds with a crop round it once a day, `drip_water` of its water each. Neither teaches farming.

const Sweep := preload("res://src/shared/game/sweep.gd")
const HeatLightning := preload("res://src/shared/game/nature/heat_lightning.gd")
## How long a bed stays wet after watering or rain, in days (2: a watering lasts two game days, 2026-12-19).

const WET_DAYS := 2.0
## The fields of a bed's record (WorldData.fields) past its first three, and what each is on a bed nothing was done to
## (the last ones are left out of the record while they are so, _put).
const F_TREE := 3
const F_GRADE := 4
const F_FED := 5
const F_PART := 6
const F_PECKED := 7
const F_WEEDS := 8
const F_LASTS := 9
const F_KEEPS := 10
const PLAIN := {F_TREE: "", F_GRADE: Quality.NORMAL, F_FED: 1.0, F_PART: 0, F_PECKED: 0.0, F_WEEDS: 0.0, F_LASTS: 0, F_KEEPS: 1.0}
## Rain at least this strong (Clock.WEATHERS `rain`) wets the beds under the open sky.
const RAIN_WETS := 0.3
## How often the beds are looked at (grow_fields), in seconds of play.
const FIELD_TICK := 1.0
## A sapling is planted no nearer than this to another tree or sapling, in cells (the
## crowns' lattice: trunks on odd columns).
const SAPLING_GAP := 2
## The roles of the materials a tree's `roots_on` names (the rest are roles of their own name, but stone).
const ROOTS_ON_ROLES := {"sand": "beach", "clay": "bank"}
## Cells of air a young tree (Growth.place_young) needs over its ground.
const YOUNG_HEIGHT := 8
## A crop sown on ground not tilled (grass, bare ground: a wild sowing, `wild_crop`):
## the share of the seeds that come up (rolled when the sprout first grows on, the
## others are lost), and its quality against its seed's.
const WILD_SPROUTS := 0.3
const WILD_QUALITY := 0.5
## The beds near a player (within NEAR_FIELDS chunks of the one they stand in, each way)
## are looked at every FIELD_TICK; the others a share at a time, all of them once in
## FAR_FIELDS seconds, each catching up the days gone by since its last look (GAME-10).
const NEAR_FIELDS := 3
const FAR_FIELDS := 30.0
## A bed or a wild crop this near fresh water (cells each way) is wet by itself, the water's top
## at most DITCH_BELOW levels under the bed's (auto_water).
const DITCH_REACH := 3
const DITCH_BELOW := 2
## How often a dry bed with no ditch or drip barrel by it is looked at again for one, in days;
## a bed not looked at yet waits a share of it, so a world's beds are not all looked at at once.
const AUTO_RECHECK := 0.1
## The days weeds that have just come up count as grown (more than none: weeds_of).
const WEED_START := 0.01

## The four sides of a bed a crop crosses with the crop beside it (cross).
const SIDES: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
## How much more often a cross comes with the whole farming skill (1: twice as often).
const CROSS_SKILL := 1.0

var _field_clock := 0.0
## The beds whose ripe crop crossed, bed -> Clock.day it did: one cross a bed a day (cross).
var _crossed := {}
## The days the beds' looks have gone through in all, the count each chunk of beds
## was last looked at (chunk key -> it), and the count and Clock.now of the last look
## in a rain that wets (RAIN_WETS; -1 none since the start).
var _field_days := 0.0
var _field_step := 0.0
var _field_seen := {}
## The days the crops have grown over those in all by heat lightning (HeatLightning.RIPENS), and that count as each chunk
## of beds was last looked at.
var _ripened := 0.0
var _ripened_seen := {}
var _rained_count := -1.0
var _rained_at := 0.0
var _field_walk := Sweep.new(FAR_FIELDS)
## The dry beds looked at for a ditch or a drip barrel by them: bed -> Clock.now of the next look (auto_water).
var _auto_next := {}
## Whether any greenhouse stands (the beds' look asks for one only then).
var _glass_on: bool:
	get:
		return placed != null and placed.has_greenhouses()


## A tap on `cell` with the hand in use, when it is farming work: a hoe tills, a can
## waters a bed, a ripe crop on a bed is reaped by what can reap it; else the work of
## the earlier parts (dig_at: a shovel digs a bed out, its crop lost).
func dig_at(who, cell: Vector3i, normal: Vector3i) -> Dictionary:
	var done: Variant = farm_at(who, cell)
	if done != null:
		return done
	return super(who, cell, normal)


## The farming work a tap on `cell` does with the hand in use of `who` (see dig_at), null
## when it is none.
func farm_at(who, cell: Vector3i) -> Variant:
	if not world.in_bounds(cell.x, cell.y, cell.z):
		return null
	var t: Dictionary = who.tool()
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	if Mat.is_bed(m) or wild_crop(cell):
		if too_far(who, cell, t.reach):
			who.nag("far", "[too_far]")
			return {}
		if Tools.can_water(t):
			return water(who, farm_cells(who, cell, t, func(c: Vector3i) -> bool: return can_water(c)))
		# A ripe crop is reaped first (the weeds stay), else weeds are weeded before the nag on a green crop.
		if weeds_with(t) and can_weed(cell) and not can_reap(cell, t):
			return weed(who, farm_cells(who, cell, t, func(c: Vector3i) -> bool: return can_weed(c) and not can_reap(c, t)))
		var crop := crop_on(cell)
		if crop != "":
			var c: Dictionary = Plants.BY_ID.get(crop, {})
			if ripe_at(cell):
				if Tools.can_reap(t, c):
					return reap(who, farm_cells(who, cell, t, func(at: Vector3i) -> bool: return can_reap(at, t)))
				if t.tool == "scythe":
					who.nag("reap", Lang.line("[cant_be_cut_with_a]", [c.title]))
					return {}
			elif t.tool in ["hand", "sickle", "scythe", "hoe"]:
				who.nag("ripe", Lang.line("[not_ripe_yet_fertilised]" if fed_at(cell) else "[not_ripe_yet]", [c.title, roundi(growth(cell) * 100.0)]))
				return {}
		if Tools.can_till(t):
			who.nag("tilled", "[there_is_a_bed_here]" if Mat.is_bed(m) else "[something_is_sown_here]")
			return {}
		if t.tool == "hand" and Mat.is_bed(m):
			# Hands do not scrape a bed away by a slip of a tap: a shovel digs it.
			who.nag("bed", "[a_bed_is_removed_with]")
			return {}
		return null
	if Tools.can_till(t):
		if too_far(who, cell, t.reach):
			who.nag("far", "[too_far]")
			return {}
		var cells := farm_cells(who, cell, t, func(c: Vector3i) -> bool: return can_till(c))
		if cells.is_empty():
			who.nag("till", "[a_bed_can_be_tilled]")
			return {}
		return till(who, cells)
	if Tools.can_water(t):
		who.nag("water", "[water_the_beds]")
		return {}
	return null


## The farming work the action button does in front of `who` (see act_in_front) at the
## nearest ground cell round the body it applies to (front_farm), {} for none.
func farm_in_front(who) -> Dictionary:
	var spot: Variant = front_farm(who)
	if spot == null:
		return {}
	var done: Variant = farm_at(who, spot[1])
	return done if done is Dictionary else {}


## The farming work tool `t` has at `cell`, "" for none: "till" (a hoe, ground it tills), "water" (a can with water, a dry
## bed), "weed" (a bed with weeds, bare hands or a hoe), "reap" (a ripe crop the tool reaps).
func farm_kind(t: Dictionary, cell: Vector3i) -> String:
	if Tools.can_till(t):
		if can_till(cell):
			return "till"
		return "weed" if can_weed(cell) else ""
	if Tools.can_water(t):
		var dry: bool = world.get_cell(cell.x, cell.y, cell.z) == Mat.BED or wild_crop(cell) and not wet_at(cell)
		return "water" if dry else ""
	if can_reap(cell, t):
		return "reap"
	return "weed" if weeds_with(t) and can_weed(cell) else ""


## The farming work in front of `who` and its cell, [kind (farm_kind), cell], null for none; in the order of Tools.sector,
## the ground under each column.
func front_farm(who) -> Variant:
	var t: Dictionary = who.tool()
	var till := Tools.can_till(t)
	var waters := Tools.can_water(t)
	var feet: Vector3i = who.feet()
	if not till and not waters and not _fields_round(feet):
		# Only a crop on a bed or a wild one is reaped: with no field in the chunks round
		# the body there is nothing to look over (the action button's label asks this four
		# times a second, ~0.15 ms on a PC for the 72 cells).
		return null
	for o in Tools.sector(who.facing_step()):
		for dy in [-1, 0, -2]:
			var c: Vector3i = feet + Vector3i(o.x, dy, o.y)
			if too_far(who, c, t.reach):
				continue
			var kind := farm_kind(t, c)
			if kind != "":
				return [kind, c]
	return null


## Whether any chunk that Tools.sector round `feet` reaches into has a field (a bed or a
## wild crop, WorldCells.fields).
func _fields_round(feet: Vector3i) -> bool:
	if world.fields.is_empty():
		return false
	var r := Tools.RINGS
	var shift: int = WorldData.SHIFT
	for kz in range((feet.z - r) >> shift, ((feet.z + r) >> shift) + 1):
		for kx in range((feet.x - r) >> shift, ((feet.x + r) >> shift) + 1):
			if world.fields.has(Vector2i(kx, kz)):
				return true
	return false


## The cells round `cell` (it first, then the ones beside it on its level, Tools.area_cells;
## for a tool with `area_row`, row_cells) that pass `fits` and lie within reach of the tool
## `t` of `who`, as many as it works in a swing (`area`).
func farm_cells(who, cell: Vector3i, t: Dictionary, fits: Callable) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var round_it := row_cells(who, cell, t.get("area", 1)) if t.get("area_row", false) else Tools.area_cells(cell, Vector3i.UP)
	for c in round_it:
		if out.size() >= maxi(1, t.get("area", 1)):
			break
		if fits.call(c) and not too_far(who, c, t.reach):
			out.append(c)
	return out


## `cell` and `n` - 1 more on its level in a row across the way from the feet of `who` to it
## (the nearer of the four ways; the way they face when it is under the feet), nearest first,
## each side by turns.
static func row_cells(who, cell: Vector3i, n: int) -> Array[Vector3i]:
	var feet: Vector3i = who.feet()
	var dx := cell.x - feet.x
	var dz := cell.z - feet.z
	var way := Vector2i(signi(dx), 0) if absi(dx) >= absi(dz) else Vector2i(0, signi(dz))
	if way == Vector2i.ZERO:
		way = who.facing_step()
	var across := Vector3i(-way.y, 0, way.x) if way != Vector2i.ZERO else Vector3i.RIGHT
	var out: Array[Vector3i] = [cell]
	var k := 1
	while out.size() < n:
		out.append(cell + across * k)
		if out.size() < n:
			out.append(cell - across * k)
		k += 1
	return out


# --- Tilling ------------------------------------------------------------------------------


## Whether `cell` can be tilled: grass or bare ground with air over it and nothing
## standing there (a bush, a thing set down, a tusk or a stone to be broken off with
## its tool first: deposit_at), when a mod gives beds.
func can_till(cell: Vector3i) -> bool:
	if Mat.BED < 0 or not world.in_bounds(cell.x, cell.y, cell.z):
		return false
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	var up := cell + Vector3i.UP
	return (m == Mat.GRASS or m == Mat.DIRT) and world.get_cell(up.x, up.y, up.z) == Mat.AIR \
		and not world.bushes.has(up) and world.blocker_top(up.x, up.y, up.z) <= 0.0 \
		and world.blocker_top(cell.x, cell.y, cell.z) <= 0.0 and tree_of(cell) == null and world.field_at(cell) == null \
		and deposit_at(cell) == ""


## Tills `cells` into beds in one swing of the hoe in hand (or hoe item `tool` of the
## bag: the farming mode's marks, FarmMarks): grass gives its fibre (its `mow_gives`) as
## when it is cut.
func till(who, cells: Array[Vector3i], tool: Variant = null) -> Dictionary:
	cells = _allowed(who, cells, "build")
	if cells.is_empty() or not who.act("dig", "farm"):
		return {}
	var keys := {}
	for c in cells:
		var was: int = world.get_cell(c.x, c.y, c.z)
		world.set_cell(c.x, c.y, c.z, Mat.BED)
		world.set_field(c, ["", 0.0, 0.0])
		_changed(c)
		var own: Dictionary = Mat.RECORDS[was].mow_gives
		for id in own:
			world.heap_drop(Items.get_item(id).get("id", id), floor_under(c + Vector3i.UP), own[id], Dice.angle())
			keys[WorldData.chunk_key(c.x, c.z)] = true
	for key in keys:
		drops_changed.emit(key)
	var t: Dictionary = who.tool() if tool == null else Tools.of(tool)
	var done := _work(skilled(who, "farm", t.swing), "", (Vector3(cells[0]) + Vector3(0.5, 1.0, 0.5)) * CELL, Mat.DIRT)
	_wear(who, tool)
	return done


## Wears the hand's tool (`tool` null) or tool item `tool` of the bag by one swing.
func _wear(who, tool: Variant) -> void:
	if tool == null:
		who.use_tool()
	elif tool is String and tool != "" and rules.tool_wear \
			and who.inventory.wear_tool(tool, Items.get_item(tool).get("durability", 0)):
		who.say(Lang.line("[broke]", [Items.title(tool)]))


# --- Sowing -------------------------------------------------------------------------------


## The crop growing on bed `cell` (a plant id), "" for none or no bed.
func crop_on(cell: Vector3i) -> String:
	var f: Variant = world.field_at(cell)
	return f[0] if f != null else ""


## Whether a crop sown without tilling grows on `cell` (on grass or bare ground, on water,
## not a bed; not a sapling).
func wild_crop(cell: Vector3i) -> bool:
	var f: Variant = world.field_at(cell)
	return f != null and f[0] != "" and not Plants.is_sapling(f[0]) \
		and not Mat.is_bed(world.get_cell(cell.x, cell.y, cell.z))


## Whether the bed or wild crop on `cell` is wet now (always, for a crop that grows
## without watering: dry_crop).
func wet_at(cell: Vector3i) -> bool:
	var f: Variant = world.field_at(cell)
	return f != null and (f[2] > clock.now() or dry_crop(f[0]))


## Where the seeds of crop `id` are sown (its `grows`, see the head of this part): "water",
## "bare", "shade", or "field" (a bed or untilled ground anywhere).
static func sown_on(id: String) -> String:
	var grows: String = Plants.BY_ID.get(id, {}).get("grows", "field")
	return grows if grows in ["water", "bare", "shade"] else "field"


## Whether crop `id` grows without watering (sown on water or bare ground).
static func dry_crop(id: String) -> bool:
	return id != "" and sown_on(id) in ["water", "bare"]


## Whether the seeds of crop `id` can be sown on `cell` whatever the season (see can_sow):
## by its sown_on, on water still and shallow enough (float_spot), on bare ground
## (bare_spot), under the crowns (Grass.shaded) or anywhere, on an empty bed or ground a
## hoe tills.
func _sow_fits(id: String, cell: Vector3i) -> bool:
	match sown_on(id):
		"water":
			return float_spot(cell, Plants.BY_ID[id].get("water_depth", 4))
		"bare":
			return bare_spot(cell)
		"shade":
			if not Grass.shaded(world, cell.x, cell.z):
				return false
	if not Mat.is_bed(world.get_cell(cell.x, cell.y, cell.z)):
		return can_till(cell)
	var up := cell + Vector3i.UP
	return crop_on(cell) == "" and world.field_at(cell) != null and world.get_cell(up.x, up.y, up.z) == Mat.AIR


## Whether water cell `cell` is the surface of still water (a lake's, a pond's: not the
## sea's or a river's, as Grass.on_water) at most `depth` cells deep, with nothing sown on it.
func float_spot(cell: Vector3i, depth: int) -> bool:
	if not world.in_bounds(cell.x, cell.y + 1, cell.z) or world.get_cell(cell.x, cell.y, cell.z) != Mat.WATER \
			or world.get_cell(cell.x, cell.y + 1, cell.z) != Mat.AIR or world.field_at(cell) != null:
		return false
	var ch = world.chunk_at(cell.x, cell.z)
	if ch == null or ch.natural[cell.y * WorldData.LAYER + WorldData.col_of(cell.x, cell.z)] \
			& (WorldData.SEA_WATER | WorldData.RIVER_WATER):
		return false
	var deep := 1
	while deep <= depth and cell.y - deep >= 0 and world.get_cell(cell.x, cell.y - deep, cell.z) == Mat.WATER:
		deep += 1
	return deep <= depth


## Whether `cell` is open ground other than grass and a bed (sand, stone, bare earth) with
## air over it and nothing on it (nor a deposit): where a crop that grows `bare` is sown.
func bare_spot(cell: Vector3i) -> bool:
	if not world.in_bounds(cell.x, cell.y + 1, cell.z):
		return false
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	var up := cell + Vector3i.UP
	return _bare_ground(m) and world.get_cell(up.x, up.y, up.z) == Mat.AIR \
		and not world.bushes.has(up) and world.blocker_top(up.x, up.y, up.z) <= 0.0 \
		and world.blocker_top(cell.x, cell.y, cell.z) <= 0.0 and tree_of(cell) == null and world.field_at(cell) == null \
		and deposit_at(cell) == ""


## Whether material `m` is bare ground a `bare` crop grows on (bare_spot).
static func _bare_ground(m: int) -> bool:
	return m >= 0 and m != Mat.GRASS and not Mat.is_bed(m) and (Mat.can_slope(m) or m == Mat.STONE)


## Whether a crop sown on `cell` (a wild sowing, not on a bed) still has its ground there:
## the water, the bare ground or the grass and earth it was sown on.
func _holds_crop(id: String, m: int) -> bool:
	match sown_on(id):
		"water":
			return m == Mat.WATER
		"bare":
			return _bare_ground(m)
	return m == Mat.GRASS or m == Mat.DIRT


## How far the crop on bed `cell` has grown, 0..1 (1 ripe).
func growth(cell: Vector3i) -> float:
	var f: Variant = world.field_at(cell)
	if f == null or f[0] == "":
		return 0.0
	var days: float = Plants.BY_ID.get(f[0], {}).get("grow_days", 0.0)
	return 1.0 if days <= 0.0 else clampf(f[1] / days, 0.0, 1.0)


## Whether the crop on bed `cell` is ripe.
func ripe_at(cell: Vector3i) -> bool:
	var f: Variant = world.field_at(cell)
	return f != null and f[0] != "" and Plants.ripe(f[0], f[1])


## Whether crop item `item` (a record with `crop`) can be sown on `cell`: a bed with no
## crop and air over it, or ground a hoe would till (a wild sowing), not in winter.
func can_sow(item: Dictionary, cell: Vector3i) -> bool:
	if feeds(item):
		return can_feed(cell, item)
	if Plants.is_sapling(item.get("crop", "")):
		return can_root(cell, _seed_tree(item)) and clock.season != WINTER
	if not Plants.is_crop(item.get("crop", "")):
		return false
	return (clock.season != WINTER or under_glass(cell) > 0.0) and _sow_fits(item.crop, cell)


## The share of its pace the crop on bed `cell` grows at under a greenhouse (Placed.greenhouse_over),
## in winter or (`winter` false) in the warm seasons; 0 for none over it.
func under_glass(cell: Vector3i, winter := true) -> float:
	return placed.greenhouse_over(cell, winter) if placed != null else 0.0


## Plants item `id` on `cell` (see ActionsBuild.plant_at): a crop's seeds go on a bed (sow).
func plant_at(who, id: String, cell: Vector3i) -> bool:
	var item := Items.get_item(id)
	if feeds(item):
		return _feed_at(who, item, cell)
	if not Plants.is_sown(item.get("crop", "")):
		return super(who, id, cell)
	var sapling := Plants.is_sapling(item.crop)
	if sapling:
		var spot: Variant = sapling_spot(cell, _seed_tree(item))
		if spot != null:
			cell = spot
	if who.inventory.count(item.id) == 0:
		who.nag("no_seed", Lang.line("[not_in_the_bag]", [Items.title(id)]))
		return false
	if clock.season == WINTER and (sapling or under_glass(cell) <= 0.0):
		who.nag("winter", "[no_sowing_in_winter_wait]")
		return false
	if too_far(who, cell, Tools.PLACE_REACH) or not can_sow(item, cell):
		if sapling:
			who.nag("plant", "[cant_plant_here_a_tree]")
		else:
			who.nag("plant", "[sow_on_a_bed_or_ground]")
		return false
	if not _may(who, cell, "build") or not who.act("gather", "farm"):
		return false
	sow(who, item, cell)
	return true


## Sows crop item `item` from the bag of `who` on bed `cell` (can_sow holds): the bed
## keeps the seed's quality, the crop's comes of it (Quality.crop); sown on ground not
## tilled it keeps WILD_QUALITY of it.
func sow(who, item: Dictionary, cell: Vector3i) -> void:
	var took := []
	who.inventory.remove(item.id, 1, took)
	var q := Quality.of_materials(took)
	if not Plants.is_sapling(item.crop) and not Mat.is_bed(world.get_cell(cell.x, cell.y, cell.z)) \
			and not dry_crop(item.crop):
		q = maxi(Quality.MIN, roundi(q * WILD_QUALITY))
	_sow_record(item, cell, q)
	skilled(who, "farm", item.sow_swing)
	looks_changed.emit(WorldData.chunk_key(cell.x, cell.z))


## Puts the record of crop item `item` sown at quality `q` on `cell` (see sow): the fertiliser
## and the weeds of the bed stay.
func _sow_record(item: Dictionary, cell: Vector3i, q: int) -> void:
	var f: Variant = world.field_at(cell)
	var record := [item.crop, 0.0, f[2] if f != null else 0.0]
	if Plants.is_sapling(item.crop) and item.get("tree", "") != "":
		record.append(item.tree)
	if q != Quality.NORMAL and not Plants.is_sapling(item.crop):
		record.append_array(["", q])
	if f != null and not Plants.is_sapling(item.crop):
		_set_fed(record, fed_of(f), lasts_of(f))
		_put(record, F_WEEDS, weeds_of(f))
		_put(record, F_KEEPS, keeps_of(f))
	world.set_field(cell, record)


## The ground in front of `who` that item `id` is planted on (see ActionsBuild.plant_spot):
## a crop's seeds go on a bed there first, on ground not tilled only when no bed is free.
func plant_spot(who, id: String) -> Variant:
	if not Plants.is_crop(Items.get_item(id).get("crop", "")) or feeds(Items.get_item(id)):
		return super(who, id)
	var feet: Vector3i = who.feet()
	var wild: Variant = null
	for o in Tools.sector(who.facing_step()):
		for dy in [-1, 0, -2]:
			var cell: Vector3i = feet + Vector3i(o.x, dy, o.y)
			if _can_plant(who, id, cell):
				if Mat.is_bed(world.get_cell(cell.x, cell.y, cell.z)):
					return cell
				if wild == null:
					wild = cell
	return wild


## Whether a crop of `id` sown in front of `who` would go on `cell` (a bed, or ground
## not tilled: see plant_spot).
func _can_plant(who, id: String, cell: Vector3i) -> bool:
	var item := Items.get_item(id)
	if feeds(item):
		return not too_far(who, cell, Tools.PLACE_REACH) and can_feed(cell, item)
	if Plants.is_sapling(item.get("crop", "")):
		var spot: Variant = sapling_spot(cell, _seed_tree(item))
		return spot != null and not too_far(who, spot, Tools.PLACE_REACH) and can_sow(item, spot)
	if Plants.is_crop(item.get("crop", "")):
		return not too_far(who, cell, Tools.PLACE_REACH) and can_sow(item, cell)
	return super(who, id, cell)


## Whether item `id` could be planted on ground cell `cell` some day, wherever the one
## planting stands (the farming mode's marks): a crop's seeds on an empty bed or on
## ground a hoe tills (tilled first, or sown wild), a bush on ground it fits, seeds of
## grass on the bare ground they grow on.
func plantable(id: String, cell: Vector3i) -> bool:
	var item := Items.get_item(id)
	if item.is_empty() or not world.in_bounds(cell.x, cell.y, cell.z):
		return false
	var up := cell + Vector3i.UP
	if feeds(item):
		return can_feed(cell, item)
	if Plants.is_sapling(item.get("crop", "")):
		return cell.x & 1 == 1 and cell.z & 1 == 1 and can_root(cell, _seed_tree(item))
	if Plants.is_crop(item.get("crop", "")):
		return _sow_fits(item.crop, cell)
	if item.get("plant", "") != "":
		return Bushes.index(item.plant) >= 0 and Growth.bush_fits(world, up.x, up.y, up.z) and not world.bushes.has(up)
	if item.get("sow", "") == "":
		return false
	var grows := Mat.index(item.sow)
	return grows >= 0 and Tools.mown(grows) == world.get_cell(cell.x, cell.y, cell.z) \
		and world.get_cell(up.x, up.y, up.z) == Mat.AIR and not world.bushes.has(up)


# --- Fertilising --------------------------------------------------------------------------


## Sets field `i` (F_TREE and on) of bed record `record` to `v`; the fields before it a record lacks are filled in as a
## bed nothing was done to has them (PLAIN), and those at its end that say only that are left out.
static func _put(record: Array, i: int, v: Variant) -> void:
	while record.size() <= i:
		record.append(PLAIN[record.size()])
	record[i] = v
	while record.size() > F_TREE and record[-1] == PLAIN[record.size() - 1]:
		record.pop_back()


## How many times faster the crop on bed record `f` grows (its sixth field, put there by a
## fertiliser until the crop is reaped), 1 when not fertilised.
static func fed_of(f: Array) -> float:
	return float(f[F_FED]) if f.size() > F_FED else 1.0


## How many harvests more the fertiliser on bed record `f` lasts, the crop on it counted (its tenth field: a lasting
## one, an item with `feeds_for`), 0 for one that goes with the crop, or none.
static func lasts_of(f: Array) -> int:
	return int(f[F_LASTS]) if f.size() > F_LASTS else 0


## How many times longer the bed of record `f` stays wet (its eleventh field: pumice in it, an item with `keeps_wet`), 1
## for none.
static func keeps_of(f: Array) -> float:
	return float(f[F_KEEPS]) if f.size() > F_KEEPS else 1.0


## Sets the pace `fed` (fed_of) on bed record `record` for `harvests` harvests (lasts_of); a pace of 1 takes it off.
static func _set_fed(record: Array, fed: float, harvests := 0) -> void:
	_put(record, F_FED, maxf(fed, 1.0))
	_put(record, F_LASTS, harvests if fed > 1.0 else 0)


## Whether `item` is put in a bed for the sake of what grows there: a fertiliser, or pumice.
static func feeds(item: Dictionary) -> bool:
	return item.get("fertilises", 0.0) > 0.0 or item.get("keeps_wet", 0.0) > 1.0


## Whether `item` (feeds) can be put on `cell`: a bed not fertilised yet, or by a weaker one that goes with the crop
## (compost over manure; a lasting one, ash, is not spoiled so), or with no pumice in it, whatever grows on
## it but a sapling, in any season (it waits for the crop sown in spring).
func can_feed(cell: Vector3i, item: Dictionary) -> bool:
	var f: Variant = world.field_at(cell)
	if f == null or not Mat.is_bed(world.get_cell(cell.x, cell.y, cell.z)) or f[0] != "" and Plants.is_sapling(f[0]):
		return false
	if item.get("fertilises", 0.0) > 0.0:
		return fed_of(f) <= 1.0 or lasts_of(f) == 0 and fed_of(f) < float(item.fertilises)
	return keeps_of(f) <= 1.0


## Whether bed `cell` is fertilised now.
func fed_at(cell: Vector3i) -> bool:
	var f: Variant = world.field_at(cell)
	return f != null and fed_of(f) > 1.0


## Puts `item` (feeds) from the bag of `who` on bed `cell`; true if
## it was put (see plant_at).
func _feed_at(who, item: Dictionary, cell: Vector3i) -> bool:
	if who.inventory.count(item.id) == 0:
		who.nag("no_seed", Lang.line("[not_in_the_bag]", [Items.title(item.id)]))
		return false
	if too_far(who, cell, Tools.PLACE_REACH) or not can_feed(cell, item):
		var f: Variant = world.field_at(cell)
		var fertiliser: bool = item.get("fertilises", 0.0) > 0.0
		if f != null and (fed_of(f) > 1.0 if fertiliser else keeps_of(f) > 1.0):
			who.nag("plant", "[this_bed_is_fertilised]" if fertiliser else Lang.line("[lies_in_this_bed_already]", [Items.title(item.id)]))
		else:
			who.nag("plant", "[put_fertiliser_on_a_bed]" if fertiliser else Lang.line("[put_it_in_a_bed]", [Items.title(item.id)]))
		return false
	if not _may(who, cell, "build") or not who.act("gather", "farm"):
		return false
	fertilise(who, item, cell)
	return true


## Puts `item` (a fertiliser, pumice: feeds) from the bag of `who` on bed `cell` (can_feed holds).
func fertilise(who, item: Dictionary, cell: Vector3i) -> void:
	who.inventory.remove(item.id, 1)
	var f: Array = (world.field_at(cell) as Array).duplicate()
	if item.get("fertilises", 0.0) > 0.0:
		_set_fed(f, item.fertilises, item.feeds_for if item.feeds_for > 1 else 0)
	else:
		_put(f, F_KEEPS, item.keeps_wet)
		# The water in it now lasts so much longer too.
		if f[2] > clock.now():
			f[2] = clock.now() + (f[2] - clock.now()) * item.keeps_wet
	world.set_field(cell, f)
	skilled(who, "farm", item.sow_swing)
	looks_changed.emit(WorldData.chunk_key(cell.x, cell.z))


# --- Saplings -----------------------------------------------------------------------------


## The ground cell a tree's seed planted on `cell` takes root on: the cell of the trees'
## lattice (odd x and z) in the 2x2 cells round it, on its ground within a cell up or
## down; null for none. `species` (Trees) adds the grounds its `roots_on` names.
func sapling_spot(cell: Vector3i, species := -1) -> Variant:
	for dy in [0, -1, 1]:
		var c := Vector3i(cell.x | 1, cell.y + dy, cell.z | 1)
		if world.in_bounds(c.x, c.y, c.z) and world.in_bounds(c.x, c.y + 1, c.z) \
				and _ground_roots(world.get_cell(c.x, c.y, c.z), species) and world.get_cell(c.x, c.y + 1, c.z) == Mat.AIR:
			return c
	return null


## The species (Trees) the tree's seed `item` grows into: its `tree`, else its sapling plant's; -1 for none.
static func _seed_tree(item: Dictionary) -> int:
	if item.get("tree", "") != "":
		return Trees.index(item.tree)
	return Trees.index(Plants.BY_ID.get(item.get("crop", ""), {}).get("tree", ""))


## Whether a sapling can take root on ground cell `cell`: on the trees' lattice, grass,
## bare ground or an empty bed with air over it, no bush, thing set down or deposit, and no
## tree or sapling near. `species` (Trees) adds the grounds its `roots_on` names (a palm on sand).
func can_root(cell: Vector3i, species := -1) -> bool:
	if cell.x & 1 == 0 or cell.z & 1 == 0 or not world.in_bounds(cell.x, cell.y + 1, cell.z):
		return false
	var up := cell + Vector3i.UP
	# A thing set down there stands in an air cell (2026-12-03 audit SIM-105: a tree grew
	# through a chest).
	if not _ground_roots(world.get_cell(cell.x, cell.y, cell.z), species) or world.get_cell(up.x, up.y, up.z) != Mat.AIR \
			or world.blocker_top(up.x, up.y, up.z) > 0.0 or world.bushes.has(up) or crop_on(cell) != "" \
			or deposit_at(cell) != "":
		return false
	for dz in range(-SAPLING_GAP, SAPLING_GAP + 1):
		for dx in range(-SAPLING_GAP, SAPLING_GAP + 1):
			if world.trees.has(Vector2i(cell.x + dx, cell.z + dz)):
				return false
	return not _sapling_near(cell)


## Whether ground of material `m` lets a sapling root: grass, bare ground, a bed, a burn; for
## `species` (Trees) also the grounds of its `roots_on`.
func _ground_roots(m: int, species := -1) -> bool:
	if m == Mat.GRASS or m == Mat.DIRT or Mat.is_bed(m) or m >= 0 and m < Mat.burn_stage.size() and Mat.burn_stage[m] != 0:
		return true
	if species < 0 or species >= Trees.SPECIES.size() or m < 0:
		return false
	for g: String in Trees.SPECIES[species].get("roots_on", []):
		if m == (Mat.STONE if g == "stone" else Mat.of_role(ROOTS_ON_ROLES.get(g, g), -1)):
			return true
	return false


## Whether a sapling grows within SAPLING_GAP columns of `cell`.
func _sapling_near(cell: Vector3i) -> bool:
	var keys := {}
	for dz in [-SAPLING_GAP, SAPLING_GAP]:
		for dx in [-SAPLING_GAP, SAPLING_GAP]:
			keys[WorldData.chunk_key(cell.x + dx, cell.z + dz)] = true
	for key: Vector2i in keys:
		for c: Vector3i in world.fields.get(key, {}):
			if absi(c.x - cell.x) <= SAPLING_GAP and absi(c.z - cell.z) <= SAPLING_GAP and absi(c.y - cell.y) <= 4 \
					and Plants.is_sapling(world.fields[key][c][0]):
				return true
	return false


## The sapling on ground cell `cell` grown its `young` share (Plants.young) becomes a
## young tree, the smallest of its species (Growth.place_young) that can be felled for
## branches, where there is room for it; true when it did, else it waits.
func grow_young(cell: Vector3i) -> bool:
	var f: Variant = world.field_at(cell)
	if f == null or not Plants.is_sapling(f[0]):
		return false
	var species := sapling_tree(f)
	if species < 0 or _room(cell) < YOUNG_HEIGHT:
		return false
	_place_tree(cell, species, 0.0)
	var young: Array = f.duplicate()
	young[2] = 1.0
	world.set_field(cell, young)
	return true


## The species (Trees) sapling record `f` grows into (Growth.sapling_tree).
static func sapling_tree(f: Array) -> int:
	return Growth.sapling_tree(f)


## The grown sapling on ground cell `cell` becomes its tree (the young one it was, if
## any, gone first) where there is room for one over it (Growth.fit), true when it did;
## else it waits.
func grow_tree(cell: Vector3i) -> bool:
	var f: Variant = world.field_at(cell)
	if f == null or not Plants.is_sapling(f[0]):
		return false
	var species := sapling_tree(f)
	if species < 0:
		return false
	var young: Array[Vector3i] = []
	if f[2] >= 1.0:
		young = Felling.clear(world, cell + Vector3i.UP)
	var room := _room(cell)
	var scale := Growth.fit(species, room, cell.y + 1 + room >= world.size_y)
	if scale <= 0.0:
		if not young.is_empty():
			_place_tree(cell, species, 0.0)
		return false
	world.set_field(cell, null)
	if Mat.is_bed(world.get_cell(cell.x, cell.y, cell.z)):
		world.set_material(cell.x, cell.y, cell.z, Mat.DIRT)
		cell_changed.emit(cell)
	_place_tree(cell, species, scale)
	# From here it counts its years to a great tree (ActionsNature.grow_great).
	world.tree_age[Vector2i(cell.x, cell.z)] = clock.warm_days
	return true


## How many cells of air with nothing set down in them stand over ground cell `cell`.
func _room(cell: Vector3i) -> int:
	var room := 0
	var y := cell.y + 1
	while y < world.size_y and world.get_cell(cell.x, y, cell.z) == Mat.AIR and world.blocker_top(cell.x, y, cell.z) <= 0.0:
		room += 1
		y += 1
	return room


## Grows a tree of `species` at `scale` on ground cell `cell` (Growth.place, the same
## shape each time for the cell; a young one at scale 0, Growth.place_young) and sends
## the chunks round it again.
func _place_tree(cell: Vector3i, species: int, scale: float) -> void:
	if scale <= 0.0:
		Growth.place_young(world, cell.x, cell.y + 1, cell.z, species)
	else:
		Growth.place(world, cell.x, cell.y + 1, cell.z, species, scale)
	var reach := Growth.TREE_REACH
	for kz in range((cell.z - reach) >> WorldData.SHIFT, ((cell.z + reach) >> WorldData.SHIFT) + 1):
		for kx in range((cell.x - reach) >> WorldData.SHIFT, ((cell.x + reach) >> WorldData.SHIFT) + 1):
			world.note_edit(kx << WorldData.SHIFT, kz << WorldData.SHIFT)
			looks_changed.emit(Vector2i(kx, kz))


## The ground cell under the young tree whose trunk is in column x, z (a sapling's record
## with its third field 1), null for none.
func _young_ground(x: int, z: int) -> Variant:
	for c: Vector3i in world.fields.get(WorldData.chunk_key(x, z), {}):
		if c.x == x and c.z == z:
			var f: Array = world.fields[WorldData.chunk_key(x, z)][c]
			if Plants.is_sapling(f[0]) and f[2] >= 1.0:
				return c
	return null


## A young tree (see grow_young) is felled for branches, not logs.
func young_tree(cell: Vector3i) -> bool:
	return _young_ground(cell.x, cell.z) != null


## A felled young tree is gone: its sapling's record with it.
func felled_young(cell: Vector3i) -> void:
	var at: Variant = _young_ground(cell.x, cell.z)
	if at != null:
		world.set_field(at, null)
		looks_changed.emit(WorldData.chunk_key(cell.x, cell.z))


# --- Watering -----------------------------------------------------------------------------


## Whether bed `cell` can be watered: any bed but one a sapling grows on (a sapling needs
## no water, and the third field of its record is the young tree's flag, not wetness).
func can_water(cell: Vector3i) -> bool:
	return Mat.is_bed(world.get_cell(cell.x, cell.y, cell.z)) and not Plants.is_sapling(crop_on(cell)) \
		or wild_crop(cell) and not dry_crop(crop_on(cell))


## Waters beds `cells` with the can in hand (or can item `with` of the bag): each stays
## wet WET_DAYS (longer with pumice in it, wet_days); each takes one of the can's uses (its wear), and an emptied can becomes
## its `empties_to`.
func water(who, cells: Array[Vector3i], with := "") -> Dictionary:
	cells = _allowed(who, cells, "build")
	if cells.is_empty() or not who.act("gather", "farm"):
		return {}
	var can: String = who.held() if with == "" else with
	var item := Items.get_item(can)
	if who.inventory.count(can) == 0:
		return {}
	for c in cells:
		wet(c, clock.now() + wet_days(c))
		cross(who, c)
		if item.durability > 0 and who.inventory.wear_tool(can, item.durability):
			var empty: String = item.get("empties_to", "")
			if empty != "":
				Inventory.give_or_lay(who, empty, 1)
			who.say("[the_watering_can_is_empty]")
			break
	return _work(skilled(who, "farm", item.water_swing), "", (Vector3(cells[0]) + Vector3(0.5, 1.0, 0.5)) * CELL, Mat.WATER)


## How many days water keeps bed `cell` wet: WET_DAYS, longer with pumice in it (keeps_of).
func wet_days(cell: Vector3i) -> float:
	var f: Variant = world.field_at(cell)
	return WET_DAYS * (keeps_of(f) if f != null else 1.0)


## Makes bed `cell` wet until time `until` (Clock.now), wet to look at (Mat.BED_WET); a
## wild crop's ground keeps its look, its record goes to the clients again (looks_changed).
func wet(cell: Vector3i, until: float) -> void:
	var f: Variant = world.field_at(cell)
	if f == null:
		f = ["", 0.0, 0.0]
	elif Plants.is_sapling(f[0]):
		return
	var g: Array = f.duplicate()
	g[2] = maxf(f[2], until)
	world.set_field(cell, g)
	if Mat.is_bed(world.get_cell(cell.x, cell.y, cell.z)):
		_look_wet(cell, true)
	elif g[0] != "" and g[2] != f[2]:
		# A wild crop shows its wetness by its record alone (BedMarks): sent again.
		looks_changed.emit(WorldData.chunk_key(cell.x, cell.z))


## Gives bed `cell` the material of its wetness.
func _look_wet(cell: Vector3i, wet_now: bool) -> void:
	var want := Mat.BED_WET if wet_now and Mat.BED_WET >= 0 else Mat.BED
	if want >= 0 and world.get_cell(cell.x, cell.y, cell.z) != want:
		world.set_material(cell.x, cell.y, cell.z, want)
		cell_changed.emit(cell)


# --- Watering by itself ------------------------------------------------------------------


## Dry bed `cell` (its record `f`) waters itself, if it can (see the head of this part): by a
## ditch, or by a drip barrel near that holds the water. True, the record wet for WET_DAYS (wet_days),
## when it did. A bed that cannot is looked at again only after AUTO_RECHECK.
func auto_water(cell: Vector3i, f: Array, now: float) -> bool:
	if not _auto_next.has(cell):
		_auto_next[cell] = now + AUTO_RECHECK * fposmod(cell.x * 0.618 + cell.z * 0.382, 1.0)
	if _auto_next[cell] > now:
		return false
	if not by_ditch(cell) and not (f[0] != "" and not Plants.ripe(f[0], f[1]) and _drip(cell)):
		_auto_next[cell] = now + AUTO_RECHECK
		return false
	f[2] = now + WET_DAYS * keeps_of(f)
	_auto_next[cell] = f[2]
	return true


## Whether bed `cell` is by fresh water (DITCH_REACH, DITCH_BELOW): a ditch, a pond, a lake's
## or a river's shore.
func by_ditch(cell: Vector3i) -> bool:
	for dy in range(0, -DITCH_BELOW - 1, -1):
		var y := cell.y + dy
		if y < 0:
			break
		for dz in range(-DITCH_REACH, DITCH_REACH + 1):
			for dx in range(-DITCH_REACH, DITCH_REACH + 1):
				if world.get_cell(cell.x + dx, y, cell.z + dz) == Mat.WATER and _fresh_cell(Vector3i(cell.x + dx, y, cell.z + dz)):
					return true
	return false


## Whether water cell `c` is fresh: not the sea's, nor dug from the sea. Water a player dug before it kept the kind of
## the water it came from (an old save's) lies at the sea's level in a ditch from the sea, and is asked by what it joins.
func _fresh_cell(c: Vector3i) -> bool:
	if world.sea(c.x, c.y, c.z):
		return false
	var top := c.y
	while world.get_cell(c.x, top + 1, c.z) == Mat.WATER:
		top += 1
	var at := Vector3i(c.x, top, c.z)
	return top != world.sea_level or world.water_kind(c.x, top, c.z) != 0 or not _made(at) or _made_fresh(at)


## A drip barrel that reaches bed `cell` (its item's `drips`, at its ground's level or one up
## or down) and holds its `drip_water` gives it that much: true when one did.
func _drip(cell: Vector3i) -> bool:
	if placed == null:
		return false
	for e: Dictionary in placed.catchers:
		var item := Items.get_item(e.item)
		var reach: int = item.get("drips", 0)
		var c: Vector3i = e.cell
		if reach <= 0 or absi(cell.x - c.x) > reach or absi(cell.z - c.z) > reach or absi(cell.y - (c.y - 1)) > 1:
			continue
		var cost: float = item.get("drip_water", 0.0)
		if float(e.water) < cost:
			continue
		e.water = maxf(0.0, e.water - cost)
		placed.water_changed.emit(e)
		return true
	return false


# --- Crossing ---------------------------------------------------------------------------


## Bed `cell` has just been watered, by `who` with a can or by the rain (`who` null): a ripe crop on it that
## crosses with a ripe crop on a bed beside it (side by side at its level, Plants.cross) rolls the pair's chance
## once a bed a day (by the cell, the other's and the day; CROSS_SKILL more with the whole farming skill of
## `who`, and more where butterflies live, Gardens.crossing), and the first that wins makes their cross: a sprout of it on a free bed round the two (cross_spot),
## else one of its seeds on the ground between them; `who` is told. The crop it made, "" for none.
func cross(who, cell: Vector3i) -> String:
	var crop := crop_on(cell)
	if not Plants.CROSSES.has(crop) or not Mat.is_bed(world.get_cell(cell.x, cell.y, cell.z)) \
			or not ripe_at(cell) or _crossed.get(cell, -1) == clock.day:
		return ""
	var sk = null if who == null else who.get("skills")
	var more: float = 1.0 + (0.0 if sk == null else CROSS_SKILL * sk.share_of("farm"))
	if gardens != null:
		more *= gardens.crossing(cell)
	for side: Vector3i in SIDES:
		var other := cell + side
		var made := Plants.cross(crop, crop_on(other))
		if made.is_empty() or not Mat.is_bed(world.get_cell(other.x, other.y, other.z)) or not ripe_at(other):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([cell, other, clock.day, "cross"])
		if rng.randf() >= minf(1.0, made[1] * more):
			continue
		_crossed[cell] = clock.day
		var spot: Variant = cross_spot(made[0], cell, other, rng)
		if spot != null:
			world.set_field(spot, [made[0], 0.0, world.field_at(spot)[2]])
			looks_changed.emit(WorldData.chunk_key(spot.x, spot.z))
			if who != null:
				who.say("[flowers_crossed_sprout]")
				did.emit(who, "crossing", made[0])
			return made[0]
		var seed := cross_seed(made[0])
		if seed == "":
			return ""
		world.heap_drop(seed, floor_under(cell + Vector3i.UP), 1, rng.randf() * TAU)
		if who != null:
			who.say("[flowers_crossed_seed]")
			did.emit(who, "crossing", made[0])
		return made[0]
	return ""


## A free bed round beds `a` and `b` (the eight round each, at their level) crop `crop` may be sown on
## (_sow_fits), picked by `rng`; null for none.
func cross_spot(crop: String, a: Vector3i, b: Vector3i, rng: RandomNumberGenerator) -> Variant:
	var free: Array[Vector3i] = []
	for at: Vector3i in [a, b]:
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var c := at + Vector3i(dx, 0, dz)
				if not c in free and Mat.is_bed(world.get_cell(c.x, c.y, c.z)) and _sow_fits(crop, c):
					free.append(c)
	return null if free.is_empty() else free[rng.randi() % free.size()]


## The seeds crop `crop` is sown from (an item of its `gives` whose `crop` it is), "" for none.
static func cross_seed(crop: String) -> String:
	for id: String in Plants.BY_ID.get(crop, {}).get("gives", {}):
		if Items.get_item(id).get("crop", "") == crop:
			return id
	return ""


## Whether the wild sowing of crop `crop` on `cell` comes up (WILD_SPROUTS of them, by
## the cell, the crop and the day).
func wild_sprouts(cell: Vector3i, crop: String) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([cell, crop, clock.day, "sprout"])
	return rng.randf() < WILD_SPROUTS


# --- Giant crops -------------------------------------------------------------------------


## Bed `cell` has just ripened: the squares of four ripe beds of its crop round it (all in
## its chunk, at its level, none a part of a giant yet) each roll the crop's `giant_chance`
## (by the square and the day), and the first that wins grows into the crop's giant
## (WorldData.giant_root: its records get their parts); whether one did.
func try_giant(cell: Vector3i) -> bool:
	var f: Variant = world.field_at(cell)
	if f == null:
		return false
	var c: Dictionary = Plants.BY_ID.get(f[0], {})
	var chance: float = c.get("giant_chance", 0.0)
	if chance <= 0.0 or not Plants.BY_ID.has(c.get("giant", "")):
		return false
	var key := WorldData.chunk_key(cell.x, cell.z)
	for part: Vector3i in WorldData.GIANT_PARTS:
		var root := cell - part
		if not _giant_fits(root, f[0], key):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([root, f[0], clock.day, "giant"])
		if rng.randf() >= chance:
			continue
		for i in WorldData.GIANT_PARTS.size():
			var at: Vector3i = root + WorldData.GIANT_PARTS[i]
			_put(world.field_at(at), F_PART, i + 1)
			world.note_edit(at.x, at.z)
		looks_changed.emit(key)
		return true
	return false


## Whether the four beds from `root` (WorldData.GIANT_PARTS) are beds of ripe crop `crop`
## in chunk `key` at one level, none a part of a giant.
func _giant_fits(root: Vector3i, crop: String, key: Vector2i) -> bool:
	for part: Vector3i in WorldData.GIANT_PARTS:
		var at := root + part
		if WorldData.chunk_key(at.x, at.z) != key or not Mat.is_bed(world.get_cell(at.x, at.y, at.z)):
			return false
		var g: Variant = world.field_at(at)
		if g == null or g[0] != crop or not Plants.ripe(crop, g[1]) or g.size() > 6 and int(g[6]) > 0:
			return false
	return true


## The giant crop bed `cell` is a part of (its plant id), "" for none (WorldData.giant_root).
func giant_on(cell: Vector3i) -> String:
	if world.giant_root(cell) == null:
		return ""
	return Plants.BY_ID.get(crop_on(cell), {}).get("giant", "")


# --- Reaping ------------------------------------------------------------------------------


## The quality of what bed record `f` gives reaped by `who`: about its seed's (`roll`
## -1..1 puts it off, Quality.crop), a little better by the farmer's skill, so the best
## seeds kept and sown again make better crops.
static func crop_quality(who, f: Array, roll: float) -> int:
	var seed_q: int = int(f[4]) if f.size() > 4 else Quality.NORMAL
	var sk = who.get("skills")
	var nudge: float = 0.0 if sk == null else Quality.FARM_NUDGE * sk.share_of("farm")
	return Quality.crop(roundi(seed_q + nudge), roll)


## Whether tool `t` can reap the crop on bed `cell`: one is there, ripe, and `t` cuts it.
func can_reap(cell: Vector3i, t: Dictionary) -> bool:
	return ripe_at(cell) and Tools.can_reap(t, Plants.BY_ID.get(crop_on(cell), {}))


## Reaps the ripe crops on beds `cells` in one swing of the hand in use (or tool item
## `tool` of the bag, "" bare hands): each gives its `gives` (now and then one more with
## the skill), lying on the bed; the bed stays, empty.
func reap(who, cells: Array[Vector3i], tool: Variant = null) -> Dictionary:
	cells = _allowed(who, cells, "harvest")
	if cells.is_empty() or not who.act("cut", "farm"):
		return {}
	var keys := {}
	var gave := false
	for c in cells:
		var f: Variant = world.field_at(c)
		if f == null or f[0] == "":
			# A bed of a giant reaped with another of its beds in this swing.
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([c, clock.day])
		var giant := giant_on(c)
		var gives := Plants.harvest([giant if giant != "" else f[0]], rng)
		var keep := 1.0 - pecked_of(f)
		if keep < 1.0:
			# What the birds pecked off (peck) is not there to reap.
			for id: String in gives.keys():
				gives[id] = floori(gives[id] * keep + rng.randf())
				if gives[id] <= 0:
					gives.erase(id)
		var more := pollen_at(Vector2i(c.x, c.z)).x
		if more > 0.0:
			# The bees of a hive near pollinated it: so much more of each it gives.
			for id: String in gives.keys():
				gives[id] = floori(gives[id] * (1.0 + more) + rng.randf())
		var q := crop_quality(who, f, rng.randf_range(-1.0, 1.0))
		var lies := c
		if giant != "":
			# The whole giant comes in at once, lying at its root.
			lies = world.giant_root(c)
			var beds: Array[Vector3i] = []
			for part: Vector3i in WorldData.GIANT_PARTS:
				var at: Vector3i = lies + part
				world.set_field(at, _left_by(world.field_at(at), 0.0))
				beds.append(at)
			resow(who, beds, f[0], gives, q)
		else:
			var left: Variant = null
			if Mat.is_bed(world.get_cell(c.x, c.y, c.z)):
				# The weeds stay on the bed reaped (weed takes them). A crop that feeds the soil (peas) leaves the bed
				# fertilised for the next sowing.
				left = _left_by(f, float(Plants.BY_ID.get(f[0], {}).get("leaves_fed", 0.0)))
				_put(left, F_WEEDS, weeds_of(f))
			world.set_field(c, left)
			if left != null:
				var bed: Array[Vector3i] = [c]
				resow(who, bed, f[0], gives, q)
		keys[WorldData.chunk_key(c.x, c.z)] = true
		if gives.is_empty():
			continue
		gave = true
		did.emit(who, "harvest" if giant == "" else "giant", giant if giant != "" else f[0])
		if _extra(who, "farm"):
			var first: String = gives.keys()[0]
			gives[first] += 1
		for id in gives:
			world.heap_drop(Items.get_item(id).get("id", id), floor_under(c + Vector3i.UP), gives[id], rng.randf() * TAU, q)
	for key in keys:
		looks_changed.emit(key)
		drops_changed.emit(key)
	var t: Dictionary = who.tool() if tool == null else Tools.of(tool)
	var done := _work(skilled(who, "farm", t.swing), "", (Vector3(cells[0]) + Vector3(0.5, 1.0, 0.5)) * CELL, Mat.GRASS)
	# The client feels a crop come in (Vibration "catch").
	done.reaped = gave
	if t.tool != "hand":
		_wear(who, tool)
	return done


## The record of the bed of record `f` once its crop is reaped: wet as it was, the pumice in it, and what a lasting
## fertiliser has left (lasts_of), else the pace `leaves` the crop itself leaves in the soil (0 none).
static func _left_by(f: Array, leaves: float) -> Array:
	var left := ["", 0.0, f[2]]
	if lasts_of(f) > 1:
		_set_fed(left, fed_of(f), lasts_of(f) - 1)
	else:
		_set_fed(left, leaves)
	_put(left, F_KEEPS, keeps_of(f))
	return left


## Sows crop `crop` again on beds `cells` just reaped (backlog 2и item 4), unless `who` turned
## it off (their `resow` false, the setting «Пересевать при сборе», Protocol.RESOW): a seed of
## it from the bag, else one of the harvest `gives` (taken off it; of the crop's quality `q`).
## Only on tilled beds `who` may build on and where it may be sown now (no winter outside a
## greenhouse); no swing of its own, the farming points of a sowing. True if any was sown.
func resow(who, cells: Array[Vector3i], crop: String, gives: Dictionary, q: int) -> bool:
	if who.get("resow") == false or not Plants.is_crop(crop):
		return false
	var sown := false
	for c in cells:
		if not Mat.is_bed(world.get_cell(c.x, c.y, c.z)) or not _may(who, c, "build"):
			continue
		var id := _seed_in_bag(who, crop)
		var from_bag := id != ""
		if not from_bag:
			id = _seed_in(gives.keys(), crop)
			if id == "":
				break
		var item := Items.get_item(id)
		if not can_sow(item, c):
			continue
		var seed_q := q
		if from_bag:
			var took := []
			who.inventory.remove(item.id, 1, took)
			seed_q = Quality.of_materials(took)
		else:
			gives[id] -= 1
			if gives[id] <= 0:
				gives.erase(id)
		_sow_record(item, c, seed_q)
		skilled(who, "farm", item.sow_swing)
		sown = true
	return sown


## The first seed of crop `crop` in the bag of `who` (an item whose `crop` it is), "" for none.
func _seed_in_bag(who, crop: String) -> String:
	for s: Variant in who.inventory.slots:
		if s != null and who.inventory.count(s[0]) > 0 and _seed_in([s[0]], crop) != "":
			return s[0]
	return ""


## The first of item ids `ids` that is a seed of crop `crop` (not a fertiliser), "" for none.
static func _seed_in(ids: Array, crop: String) -> String:
	for id: String in ids:
		var item := Items.get_item(id)
		if item.get("crop", "") == crop and not feeds(item):
			return id
	return ""


# --- Weeds (ideas 2г item 33) -------------------------------------------------------------


## The days the weeds on bed record `f` have grown (its ninth field), 0 for none.
static func weeds_of(f: Array) -> float:
	return float(f[8]) if f.size() > 8 else 0.0


## The share of its pace a crop keeps under the weeds of bed record `f`: 1 with none or a sprout,
## down to the weeds' `slows` once they are grown, by their stage (frame) between.
static func weed_pace(f: Array) -> float:
	var days := weeds_of(f)
	if days <= 0.0 or Plants.WEED == "":
		return 1.0
	var w: Dictionary = Plants.BY_ID[Plants.WEED]
	var last: int = w.frames - 1
	var grown: float = 1.0 if last <= 0 else float(Plants.stage(Plants.WEED, days)) / last
	return lerpf(1.0, w.get("slows", 1.0), grown)


## Whether the hand `t` weeds (bare hands, a hoe).
static func weeds_with(t: Dictionary) -> bool:
	return t.tool == "hand" or Tools.can_till(t)


## Whether bed `cell` has weeds to weed.
func can_weed(cell: Vector3i) -> bool:
	if not world.in_bounds(cell.x, cell.y, cell.z) or not Mat.is_bed(world.get_cell(cell.x, cell.y, cell.z)):
		return false
	var f: Variant = world.field_at(cell)
	return f != null and weeds_of(f) > 0.0


## The weeds of bed `cell` (record `f`) over `days`: in `cold` (winter, not under glass) they die;
## those there grow on; a bed with none rolls the weeds' `sprouts` a day for them to come up
## (`glass`: under a greenhouse, `under_glass` of it). Whether their look changed.
func _grow_weeds(cell: Vector3i, f: Array, days: float, now: float, cold: bool, glass: bool) -> bool:
	var had := weeds_of(f)
	if Plants.WEED == "" or days <= 0.0 or rules != null and not rules.weeds and had <= 0.0:
		return false
	if cold:
		_put(f, F_WEEDS, 0.0)
		return had > 0.0
	if had > 0.0:
		_put(f, F_WEEDS, had + days)
		return Plants.stage(Plants.WEED, had) != Plants.stage(Plants.WEED, had + days)
	var w: Dictionary = Plants.BY_ID[Plants.WEED]
	var chance: float = w.get("sprouts", 0.0) * (w.get("under_glass", 1.0) if glass else 1.0)
	if chance <= 0.0:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([cell, now, "weeds"])
	if rng.randf() >= 1.0 - pow(1.0 - minf(chance, 1.0), days):
		return false
	_put(f, F_WEEDS, WEED_START)
	return true


## Weeds beds `cells` in one swing of the hand in use (or tool item `tool` of the bag): the grown
## weeds give their `gives`, lying on the bed, the young ones nothing; the crop stays.
func weed(who, cells: Array[Vector3i], tool: Variant = null) -> Dictionary:
	cells = _allowed(who, cells, "harvest")
	if cells.is_empty() or not who.act("gather", "farm"):
		return {}
	var keys := {}
	for c in cells:
		var f: Variant = world.field_at(c)
		if f == null or weeds_of(f) <= 0.0:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([c, clock.now(), "weed"])
		var gives := Plants.harvest([Plants.WEED], rng) if Plants.ripe(Plants.WEED, weeds_of(f)) else {}
		_put(f, F_WEEDS, 0.0)
		world.note_edit(c.x, c.z)
		var key := WorldData.chunk_key(c.x, c.z)
		keys[key] = true
		for id in gives:
			world.heap_drop(Items.get_item(id).get("id", id), floor_under(c + Vector3i.UP), gives[id], rng.randf() * TAU)
	for key in keys:
		looks_changed.emit(key)
		drops_changed.emit(key)
	var t: Dictionary = who.tool() if tool == null else Tools.of(tool)
	var done := _work(skilled(who, "farm", t.swing), "", (Vector3(cells[0]) + Vector3(0.5, 1.0, 0.5)) * CELL, Mat.DIRT)
	if t.tool != "hand":
		_wear(who, tool)
	return done


# --- The birds at the ripe beds (backlog 2г item 19) ------------------------------------


## The share of bed record `f`'s harvest the birds pecked off (its eighth field; peck), 0 for none.
static func pecked_of(f: Array) -> float:
	return float(f[7]) if f.size() > 7 else 0.0


## Whether a bird can peck at `cell`: a ripe crop there (on a bed or sown wild), not pecked yet, open to the sky
## over it.
func peckable(cell: Vector3i) -> bool:
	var f: Variant = world.field_at(cell)
	if f == null or f[0] == "" or Plants.is_sapling(f[0]) or pecked_of(f) > 0.0 or not Plants.ripe(f[0], f[1]):
		return false
	return world.roof_level(cell.x, cell.z) <= cell.y


## The nearest bed within `reach` world units of `at` that a bird can peck (peckable) and `kept` (a Callable of
## the cell) does not keep it off, null for none.
func bird_bed(at: Vector3, reach: float, kept: Callable) -> Variant:
	var lo := Vector2i(floori((at.x - reach) / CELL) >> WorldData.SHIFT, floori((at.z - reach) / CELL) >> WorldData.SHIFT)
	var hi := Vector2i(floori((at.x + reach) / CELL) >> WorldData.SHIFT, floori((at.z + reach) / CELL) >> WorldData.SHIFT)
	var best: Variant = null
	var best_d := reach * reach
	for kz in range(lo.y, hi.y + 1):
		for kx in range(lo.x, hi.x + 1):
			for cell: Vector3i in world.fields_in(Vector2i(kx, kz)):
				var d := Vector2((cell.x + 0.5) * CELL - at.x, (cell.z + 0.5) * CELL - at.z).length_squared()
				if d < best_d and peckable(cell) and not kept.call(cell):
					best = cell
					best_d = d
	return best


## A bird or a beast has eaten at ripe bed `cell`: `share` of its harvest is gone (pecked_of), all of it (1) with the crop
## itself; of a giant half at most.
func peck(cell: Vector3i, share: float) -> void:
	var f: Variant = world.field_at(cell)
	if f == null or share <= 0.0:
		return
	if share >= 1.0 and giant_on(cell) == "":
		# Eaten up: the bed lies empty, as after a reaping.
		world.set_field(cell, _left_by(f, 0.0) if Mat.is_bed(world.get_cell(cell.x, cell.y, cell.z)) else null)
		looks_changed.emit(WorldData.chunk_key(cell.x, cell.z))
		return
	_put(f, F_PECKED, minf(share, 0.5) if share >= 1.0 else share)
	world.note_edit(cell.x, cell.z)


# --- The year of the beds -----------------------------------------------------------------


## The beds over `seconds` of play, with rain of strength `rain` falling (Clock.WEATHERS),
## looked at every FIELD_TICK: rain wets those under the open sky, a wet one dries after
## its time, a crop on a wet bed grows in the warm seasons and dies in winter unless ripe, a crop
## something was put over is lost; Clock.FROST_WARN_DAYS before winter the players are warned (warn_frost). Chunks whose crops changed how they look are told
## (looks_changed); a bed's wetness changes its material (cell_changed). Only the chunks
## of beds near `players` are looked at each time, the rest a share at a time, each with
## the days gone by since its last look and wet by a rain that fell since (GAME-10).
func step_fields(seconds: float, rain: float, players: Array = []) -> void:
	_field_clock += seconds
	if _field_clock < FIELD_TICK:
		return
	var tick := _field_clock
	var days: float = clock.days(tick)
	_field_clock = 0.0
	_field_days += days
	_field_step = days
	if HeatLightning.plays(clock):
		_ripened += days * (HeatLightning.RIPENS - 1.0)
	warn_frost(players)
	var now: float = clock.now()
	if rain >= RAIN_WETS:
		_rained_count = _field_days
		_rained_at = now
	var winter: bool = clock.season == WINTER
	var grown: Array[Vector3i] = []
	var done := {}
	for who in players:
		var p: Vector3 = who.position / CELL
		var at := Vector2i(floori(p.x) >> WorldData.SHIFT, floori(p.z) >> WorldData.SHIFT)
		for dz in range(-NEAR_FIELDS, NEAR_FIELDS + 1):
			for dx in range(-NEAR_FIELDS, NEAR_FIELDS + 1):
				var key := at + Vector2i(dx, dz)
				if world.fields.has(key) and not done.has(key):
					done[key] = true
					_catch_up_beds(key, days, now, winter, grown)
	for key: Vector2i in _field_walk.take(_field_keys, tick):
		if world.fields.has(key) and not done.has(key):
			done[key] = true
			_catch_up_beds(key, days, now, winter, grown)
	_grow_up(grown)


## The day each player was last told the frosts are coming (warn_frost), by the character.
var _frost_told := {}


## In the last days of autumn (Clock.frost_soon), by day, each of `players` is told once a day to
## bring the harvest in before the frosts take the unripe crops.
func warn_frost(players: Array) -> void:
	if not clock.frost_soon() or clock.daylight() < 0.5:
		return
	for who in players:
		if _frost_told.get(who, -1) != clock.day:
			_frost_told[who] = clock.day
			who.say("[frost_soon_reap]")
	for who in _frost_told.keys():
		if not players.has(who):
			_frost_told.erase(who)


## The chunks of beds for a walk of the far ones (_field_walk): those not looked at yet
## count from the step before this one (the beds of a world just read, from its start);
## the chunks with no beds left are forgotten.
func _field_keys() -> Array:
	for key: Vector2i in _field_seen.keys():
		if not world.fields.has(key):
			_field_seen.erase(key)
			_ripened_seen.erase(key)
	var keys: Array = world.fields.keys()
	for key: Vector2i in keys:
		if not _field_seen.has(key):
			_field_seen[key] = _field_days - _field_step
			_ripened_seen[key] = _ripened
	return keys


## The look at the beds of chunk `key` (see step_fields): the days since its last look
## (`days`, one step's, for one not looked at yet), wet by the last rain if it fell since.
func _catch_up_beds(key: Vector2i, days: float, now: float, winter: bool, grown: Array[Vector3i]) -> void:
	var since: float = _field_seen.get(key, _field_days - days)
	_field_seen[key] = _field_days
	var ripened: float = _ripened - _ripened_seen.get(key, _ripened)
	_ripened_seen[key] = _ripened
	_grow_beds(key, _field_days - since, _rained_at if _rained_count > since else -1.0, now, winter, grown, ripened)


## One look at every bed at once, `days` of growth since the last one, in a rain of
## strength `rain`.
func grow_fields(days: float, rain: float) -> void:
	var now: float = clock.now()
	var grown: Array[Vector3i] = []
	for key: Vector2i in world.fields.keys():
		_grow_beds(key, days, now if rain >= RAIN_WETS else -1.0, now, clock.season == WINTER, grown)
	_grow_up(grown)


## The beds of chunk `key` grow `days` (see step_fields); those under the open sky are wet
## by a rain that fell at Clock.now `rained` (-1 none); the saplings grown to their next
## step are put in `grown` (_grow_up); `ripened`: the days the crops grow over that by heat lightning.
func _grow_beds(key: Vector2i, days: float, rained: float, now: float, winter: bool, grown: Array[Vector3i],
		ripened := 0.0) -> void:
	if not world.fields.has(key):
		return
	var beds: Dictionary = world.fields[key]
	var looks := false
	# A record or a cell changed: the chunk is saved again, not on every look
	# (2026-12-03 audit GAME-104: an idle bed or a sapling waiting out the winter).
	var changed := false
	var rain_crossed: Array[Vector3i] = []
	for cell: Vector3i in beds.keys():
		var f: Array = beds[cell]
		if f[0] != "" and Plants.is_sapling(f[0]):
			# A sapling: in the warm seasons it grows, wet or dry; it waits out the
			# winter. A sprout, a shoot and two small trees (its frames), then a young tree
			# (its third field 1), then grown its tree. Undergrowth waits in the shade.
			var above := cell + Vector3i.UP
			var young: bool = f[2] >= 1.0
			if Mat.is_bed(world.get_cell(cell.x, cell.y, cell.z)):
				_look_wet(cell, false)
			var over: int = world.get_cell(above.x, above.y, above.z)
			var lost: bool = over != Mat.LOG if young else over != Mat.AIR and over != Mat.LEAVES
			var ground: int = world.get_cell(cell.x, cell.y, cell.z)
			# Undergrowth stands on whatever its biome's trees do.
			if lost or not (_ground_roots(ground) or f[2] == Growth.UNDERGROWTH and Mat.is_solid(ground)):
				world.set_field(cell, null)
				looks = true
				changed = true
			elif f[2] == Growth.UNDERGROWTH and _in_shade(cell.x, cell.z):
				pass
			elif Plants.ripe(f[0], f[1]):
				grown.append(cell)
			elif not young and Plants.young(f[0], f[1]):
				grown.append(cell)
			elif not winter:
				var was := Plants.stage(f[0], f[1])
				f[1] += days
				changed = changed or days > 0.0
				looks = looks or (not young and Plants.stage(f[0], f[1]) != was)
			continue
		var m: int = world.get_cell(cell.x, cell.y, cell.z)
		var bed := Mat.is_bed(m)
		# A wild sowing lives on its ground (_holds_crop); a bed's record goes with the bed.
		if not bed and (f[0] == "" or not _holds_crop(f[0], m)):
			world.set_field(cell, null)
			looks = looks or f[0] != ""
			changed = true
			continue
		# Under glass a crop lives through the winter, slower; no rain reaches it.
		var glass := under_glass(cell, winter) if winter or rained >= 0.0 or _glass_on else 0.0
		var wet_until: float = f[2]
		if rained >= 0.0 and glass <= 0.0 and world.roof_level(cell.x, cell.z) <= cell.y and rained + WET_DAYS * keeps_of(f) > f[2]:
			f[2] = rained + WET_DAYS * keeps_of(f)
			changed = true
			if bed and Plants.CROSSES.has(f[0]):
				rain_crossed.append(cell)
		var is_wet: bool = f[2] > now or dry_crop(f[0])
		if not is_wet and auto_water(cell, f, now):
			is_wet = true
			changed = true
			if bed and Plants.CROSSES.has(f[0]):
				rain_crossed.append(cell)
		# A wild crop's wetness shows in no cell of its own: its record goes again to the clients
		# (the drops over the dry crops of the farming mode, BedMarks).
		if not bed and f[2] != wet_until:
			looks = true
		if bed:
			_look_wet(cell, is_wet)
			if _grow_weeds(cell, f, days, now, winter and glass <= 0.0, glass > 0.0):
				looks = true
				changed = true
			elif weeds_of(f) > 0.0:
				changed = changed or days > 0.0
		if f[0] == "":
			continue
		var up := cell + Vector3i.UP
		# Winter takes an unripe crop under the open sky; a ripe one waits for the harvest till spring.
		var frozen := winter and glass <= 0.0 and not (Plants.BY_ID.has(f[0]) and Plants.ripe(f[0], f[1]))
		if frozen or world.get_cell(up.x, up.y, up.z) != Mat.AIR or not Plants.BY_ID.has(f[0]):
			if bed:
				f[0] = ""
				f[1] = 0.0
			else:
				world.set_field(cell, null)
			looks = true
			changed = true
			continue
		if not is_wet or Plants.ripe(f[0], f[1]):
			continue
		var before := Plants.stage(f[0], f[1])
		f[1] += (days + ripened) * fed_of(f) * (glass if glass > 0.0 else 1.0) * weed_pace(f)
		changed = changed or days > 0.0
		if bed and Plants.ripe(f[0], f[1]):
			try_giant(cell)
		if Plants.stage(f[0], f[1]) != before:
			looks = true
			# A wild sowing comes up or is lost when its sprout first grows on.
			if not bed and before == 0 and not dry_crop(f[0]) and not wild_sprouts(cell, f[0]):
				world.set_field(cell, null)
	# The rain waters the ripe crops that cross too (cross), once all are looked at.
	for cell: Vector3i in rain_crossed:
		cross(null, cell)
	if changed:
		world.note_edit(key.x << WorldData.SHIFT, key.y << WorldData.SHIFT)
	if looks:
		looks_changed.emit(key)


## How near (columns) a standing trunk keeps undergrowth (Growth.UNDERGROWTH) in its shade.
const SHADE := 6


## Whether a tree stands within SHADE columns of column x, z (on the trees' lattice); a stump or a log lying there gives
## no shade.
func _in_shade(x: int, z: int) -> bool:
	for tz in range((z - SHADE) | 1, z + SHADE + 1, 2):
		for tx in range((x - SHADE) | 1, x + SHADE + 1, 2):
			if world.trees.has(Vector2i(tx, tz)):
				var logs: int = world.log_col(tx, tz)
				if logs & (logs - 1) != 0:
					return true
	return false


## The saplings of `grown` (_grow_beds) grow on: into a young tree, or a young one into
## its tree.
func _grow_up(grown: Array[Vector3i]) -> void:
	for cell in grown:
		var f: Array = world.field_at(cell)
		if f[2] < 1.0 and not Plants.ripe(f[0], f[1]):
			grow_young(cell)
		else:
			grow_tree(cell)
