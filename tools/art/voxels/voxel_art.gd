extends RefCounted
## The voxel models of the prototype's things, drawn in code: `tools/art/make_models.gd` writes
## them as PNG slices into `content/<mod>/models/`, where the game reads them and where they
## can be painted over by hand. Not loaded by the game.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const FurnitureArt := preload("res://tools/art/voxels/voxel_furniture_art.gd")
const ShieldArt := preload("res://tools/art/things/shield_art.gd")
const DenArt := preload("res://tools/art/voxels/voxel_den_art.gd")
const DryArt := preload("res://tools/art/voxels/voxel_dry_art.gd")
const WreckArt := preload("res://tools/art/voxels/voxel_wreck_art.gd")
const BogArt := preload("res://tools/art/voxels/voxel_bog_art.gd")
const HuntArt := preload("res://tools/art/voxels/voxel_hunt_art.gd")
const YardArt := preload("res://tools/art/voxels/voxel_yard_art.gd")
const WoolArt := preload("res://tools/art/voxels/voxel_wool_art.gd")
const MilkArt := preload("res://tools/art/voxels/voxel_milk_art.gd")
const PieArt := preload("res://tools/art/voxels/voxel_pie_art.gd")
const HorseArt := preload("res://tools/art/voxels/voxel_horse_art.gd")
const CartArt := preload("res://tools/art/voxels/voxel_cart_art.gd")
const FlockArt := preload("res://tools/art/voxels/voxel_flock_art.gd")
const GardenArt := preload("res://tools/art/voxels/voxel_garden_art.gd")
const SeasonalArt := preload("res://tools/art/voxels/voxel_seasonal_art.gd")
const InsectArt := preload("res://tools/art/voxels/voxel_insect_art.gd")
const ZipArt := preload("res://tools/art/voxels/voxel_zip_art.gd")
const TrainingArt := preload("res://tools/art/voxels/voxel_training_art.gd")
const FigurineArt := preload("res://tools/art/voxels/voxel_figurine_art.gd")
const BasketArt := preload("res://tools/art/voxels/voxel_basket_art.gd")
const NorthArt := preload("res://tools/art/voxels/voxel_north_art.gd")
const BoardArt := preload("res://tools/art/voxels/voxel_board_art.gd")
const MusicBoxArt := preload("res://tools/art/voxels/voxel_music_box_art.gd")
const WickerArt := preload("res://tools/art/voxels/voxel_wicker_art.gd")
const CarvedArt := preload("res://tools/art/voxels/voxel_carved_art.gd")
const StatueModel := preload("res://src/client/view/models/statue_model.gd")
const PoleArt := preload("res://tools/art/voxels/voxel_pole_art.gd")
const GrapeArt := preload("res://tools/art/voxels/voxel_grape_art.gd")
const HedgeArt := preload("res://tools/art/voxels/voxel_hedge_art.gd")
const TubArt := preload("res://tools/art/voxels/voxel_tub_art.gd")
const TankArt := preload("res://tools/art/voxels/voxel_tank_art.gd")
const JungleArt := preload("res://tools/art/voxels/voxel_jungle_art.gd")
const ScarecrowArt := preload("res://tools/art/voxels/voxel_scarecrow_art.gd")
const BottleArt := preload("res://tools/art/voxels/voxel_bottle_art.gd")
const NoteArt := preload("res://tools/art/voxels/voxel_note_art.gd")
const CrystalArt := preload("res://tools/art/voxels/voxel_crystal_art.gd")
const GemArt := preload("res://tools/art/voxels/voxel_gem_art.gd")
const MeteorArt := preload("res://tools/art/voxels/voxel_meteor_art.gd")
const SteppeArt := preload("res://tools/art/voxels/voxel_steppe_art.gd")
const RunArt := preload("res://tools/art/voxels/voxel_run_art.gd")
const HighArt := preload("res://tools/art/voxels/voxel_high_art.gd")
const DishArt := preload("res://tools/art/things/dish_art.gd")
const TrophyArt := preload("res://tools/art/voxels/voxel_trophy_art.gd")
const CaveArt := preload("res://tools/art/voxels/voxel_cave_art.gd")
const Items := preload("res://src/shared/content/items.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")

## The colour of copper heads, blades and bars.
const COPPER := Color(0.78, 0.46, 0.25)
## Bronze and tin.
const BRONZE := Color(0.55, 0.42, 0.29)
const TIN := Color(0.72, 0.74, 0.76)
## Iron (dark, bluish) and steel (pale, cold).
const IRON := Color(0.32, 0.34, 0.38)
const STEEL := Color(0.66, 0.72, 0.8)
## The precious metals.
const SILVER := Color(0.8, 0.82, 0.85)
const GOLD := Color(0.92, 0.72, 0.22)
const PLATINUM := Color(0.66, 0.68, 0.71)


## The furniture is drawn this much darker than its wood: in its own colours a plank table
## on a plank floor was hardly told apart from it (user's pick, 2026-11-23).
const FURNITURE := ["table", "stool", "wooden_bed", "cupboard", "wide_cupboard", "barrel"]
const FURNITURE_SHADE := 0.9


## The model of a thing placed on two by two cells by its item's `prop` (16 voxels a
## world unit, the front to the south), null for none; `model` (the item's) tells apart
## the things of one kind (the beds).
static func prop(kind: String, model := "") -> VoxelModel:
	var m := _prop(kind, model)
	if m != null and kind in FURNITURE:
		for p: Vector3i in m.voxels:
			var c: Color = m.voxels[p]
			m.voxels[p] = Color(c.r * FURNITURE_SHADE, c.g * FURNITURE_SHADE, c.b * FURNITURE_SHADE, c.a)
	return m


static func _prop(kind: String, model := "") -> VoxelModel:
	# Doors and windows of other sizes: `door_2x3` is two cells wide, three tall.
	var sized := kind.split("_")
	if sized.size() == 2 and sized[0] in ["door", "window", "hatch"] and sized[1].contains("x"):
		var w := sized[1].get_slice("x", 0).to_int()
		var h := sized[1].get_slice("x", 1).to_int()
		if sized[0] == "hatch":
			return hatch(w)
		return door(w, h) if sized[0] == "door" else window(w, h)
	if kind == "banner":
		return GardenArt.banner()
	if kind == "banner_large":
		return GardenArt.banner(GardenArt.BANNER_LARGE_TOP)
	if kind == "banner_small":
		return GardenArt.wall_flag()
	if Picture.is_canvas(Items.with_prop(kind)):
		return canvas(Items.with_prop(kind))
	if kind.begins_with("carved_door_"):
		return CarvedArt.prop(kind)
	if kind.begins_with("stone_statue"):
		return StatueModel.block(Items.get_item(Items.with_prop(kind)).statue)
	if kind == PoleArt.POLE:
		return PoleArt.prop()
	if kind.begins_with("game_") or kind == "card_table":
		return BoardArt.prop(kind)
	if kind.ends_with("_hedge"):
		return HedgeArt.piece(kind)
	if kind.begins_with("grape_"):
		return GrapeArt.prop(model if model != "" else kind)
	if kind.begins_with("fruit_tub"):
		return TubArt.prop(kind)
	if kind.begins_with("wicker_"):
		return WickerArt.prop(kind)
	if kind in ["aquarium", "fish_bowl", "large_aquarium"]:
		return TankArt.prop(kind)
	match kind:
		"obsidian":
			return _obsidian()
		"bed", "bedroll":
			return bed(model)
		"wooden_bed":
			return wooden_bed()
		"tent", "hide_tent":
			return tent(model)
		"workbench":
			return workbench()
		"kiln":
			return kiln()
		"chest":
			return chest()
		"travel_box":
			return travel_box()
		"note":
			return NoteArt.note_hung()
		"card":
			return NoteArt.card_hung()
		"cellar_bin":
			return cellar_bin()
		"treasure_box":
			return BottleArt.treasure_box()
		"cache_box":
			return BottleArt.treasure_box(Color(0.74, 0.54, 0.32), Color(0.5, 0.33, 0.18))
		"greenhouse":
			return greenhouse()
		"forge":
			return forge()
		"loom":
			return loom()
		"potters_wheel":
			return potters_wheel()
		"bloomery":
			return bloomery()
		"anvil":
			return anvil()
		"bellows":
			return bellows()
		"bell":
			return bell()
		"smokehouse":
			return smokehouse()
		"drying_rack":
			return drying_rack()
		"rain_catcher":
			return rain_catcher()
		"vane":
			return vane()
		"chime":
			return GardenArt.chime()
		"sundial":
			return GardenArt.sundial()
		"zip_post", "zip_trestle", "zip_gate", "rope_arrow_stuck":
			return ZipArt.prop(kind)
		"target":
			return TrainingArt.target()
		"dummy":
			return TrainingArt.dummy()
		"spruce_wreath":
			return SeasonalArt.spruce_wreath()
		"spruce_garland":
			return SeasonalArt.spruce_garland()
		"figurine_shelf":
			return FigurineArt.shelf()
		"tusk_arch":
			return NorthArt.arch()
		"ice_swan", "ice_mammoth", "ice_deer":
			return NorthArt.sculpture(kind)
		"soapstone_stove":
			return NorthArt.stove()
		"rocking_chair", "canopy_bed", "tall_clock", "feather_bed", "latex_cup", "rubber_ball":
			return JungleArt.prop(kind, model)
		"scarecrow":
			return ScarecrowArt.scarecrow()
		"pumpkin_scarecrow":
			return ScarecrowArt.scarecrow(true)
		"rain_barrel":
			return rain_barrel()
		"drip_barrel":
			return drip_barrel()
		"well":
			return well()
		"dye_vat":
			return dye_vat()
		"post":
			return post()
		"stairs":
			return stairs()
		"door":
			return door()
		"fence":
			return fence()
		"wicket":
			return wicket(1)
		"gate":
			return wicket(2)
		"hatch":
			return hatch()
		"ladder":
			return ladder()
		"window":
			return window()
		"table":
			return table()
		"stool":
			return stool()
		"cupboard":
			return cupboard()
		"wide_cupboard":
			return wide_cupboard()
		"fireplace":
			return fireplace()
		"barrel":
			return barrel()
		"trap":
			return trap()
		"snare":
			return snare()
		"insect_case", "insect_frame":
			return InsectArt.insect_case(Items.get_item(Items.with_prop(kind)))
		"fish_trap":
			return fish_trap()
		"trophy_board":
			return trophy_board()
		"crayfish_trap":
			return crayfish_trap()
		"sign":
			return sign_board()
		"signpost":
			return signpost()
		"notice_board":
			return notice_board()
		"grave", "grave_stone_cross", "grave_headstone", "grave_cairn":
			return grave(model)
	# By its model first: a nest has one for each number of eggs in it.
	var hunt = HuntArt.prop(model)
	if hunt != null:
		return hunt
	var yard = YardArt.prop(model)
	if yard == null:
		yard = YardArt.prop(kind)
	if yard != null:
		return yard
	var den = DenArt.prop(model)
	if den != null:
		return den
	var dry = DryArt.prop(model)
	if dry != null:
		return dry
	var wreck = WreckArt.prop(model)
	if wreck != null:
		return wreck
	var bog = BogArt.prop(model)
	if bog != null:
		return bog
	var cave = CaveArt.prop(model)
	if cave != null:
		return cave
	var high = HighArt.prop(model)
	if high != null:
		return high
	var wool = WoolArt.prop(model)
	if wool != null:
		return wool
	var dairy = MilkArt.prop(model)
	if dairy != null:
		return dairy
	return FurnitureArt.prop(kind)


## The models a material's cells are drawn as in place of cubes (its `models`, ModelCells),
## centred on the middle of the cell, the floor at 0; null for a name not drawn here.
static func cell_model(model: String) -> VoxelModel:
	for art in [GemArt.druse(model), MeteorArt.lump(model)]:
		if art != null:
			return art
	return CrystalArt.druse(model)


## Things lying on the ground (see WorldData.drops), centred on the origin and lying
## on it, by model name (an item's `model`), null for a name not drawn here.
static func drop(model: String) -> VoxelModel:
	if InsectArt.INSECTS.has(model):
		return InsectArt.insect(model)
	var dish := DishArt.colours(model)
	if not dish.is_empty():
		return _stew(dish[0], dish[1], dish[2])
	if model.trim_prefix("carved_shutters_") in CarvedArt.SHUTTER:
		return CarvedArt.drop(model)
	var pole = PoleArt.drop(model)
	if pole != null:
		return pole
	if model.ends_with("_hedge"):
		return HedgeArt.piece(model)
	var grapes = GrapeArt.drop(model)
	if grapes != null:
		return grapes
	var lemon = TubArt.drop(model)
	if lemon != null:
		return lemon
	var basket = BasketArt.of_name(model)
	if basket != null:
		return basket
	var zip = ZipArt.drop(model)
	if zip != null:
		return zip
	var trophy = TrophyArt.drop(model)
	if trophy != null:
		return trophy
	var wool = WoolArt.drop(model)
	if wool != null:
		return wool
	var dairy = MilkArt.drop(model)
	if dairy != null:
		return dairy
	var pie = PieArt.thing(model)
	if pie != null:
		return pie
	var tack = HorseArt.drop(model)
	if tack != null:
		return tack
	var cart = CartArt.drop(model)
	if cart != null:
		return cart
	var flock = FlockArt.drop(model)
	if flock != null:
		return flock
	var dry = DryArt.drop(model)
	if dry != null:
		return dry
	var bog = BogArt.drop(model)
	if bog != null:
		return bog
	if ShieldArt.FACES.has(model):
		return ShieldArt.lying(model)
	var yard = YardArt.drop(model)
	if yard != null:
		return yard
	if GemArt.PIECES.has(model):
		return GemArt.piece(model)
	var fallen = MeteorArt.thing(model)
	if fallen != null:
		return fallen
	match model:
		"fishing_net":
			return fishing_net(7, Color(0.93, 0.91, 0.85), Color(0.66, 0.63, 0.57))
		"small_fishing_net":
			return fishing_net(5, Color(0.81, 0.68, 0.44), Color(0.52, 0.41, 0.24))
		"big_fishing_net":
			return fishing_net(8, Color(0.54, 0.4, 0.26), Color(0.32, 0.23, 0.16))
		"net":
			return InsectArt.net()
		"vane_arrow":
			return vane_arrow()
		"message_bottle":
			return BottleArt.message_bottle()
		"note":
			return NoteArt.note()
		"card":
			return NoteArt.card()
		"blank_note":
			return NoteArt.blank_note()
		"chime_swing":
			return GardenArt.chime_swing()
		"sundial_shadow":
			return GardenArt.sundial_shadow()
		"door_wreath":
			return FurnitureArt.door_wreath()
		"compost":
			return FurnitureArt.compost_heap()
		"compost_bed":
			return FurnitureArt.compost_crumbs()
		"volcanic_ash_bed":
			return FurnitureArt.ash_crumbs()
		"pumice_bed":
			return FurnitureArt.pumice_crumbs()
		"table_jug", "table_cups", "table_bread", "table_vase", "wilted_vase", "table_candle", "table_coral", "gold_goblet", "silver_goblet":
			return FurnitureArt.table_thing(model)
		"feather_grass", "dry_bouquet", "tulip_bulb_red", "tulip_bulb_yellow", "tulip_bulb_white", "tulip_bulb_pink", "poppy_seeds", \
				"poppy_bun":
			return SteppeArt.thing(model)
		"spawning_sockeye", "roe_sockeye", "spawning_atlantic", "roe_atlantic", "spawning_pink", "roe_pink", "salmon_roe", "salted_roe", \
				"roe_flatbread":
			return RunArt.thing(model)
		"wild_flowers":
			return _wild_flowers()
		"weeds":
			return _weeds()
		"bouquet":
			return _bouquet()
		"game_board", "card_deck":
			return BoardArt.prop(model)
		"music_box", "music_box_open", "music_box_turns":
			return MusicBoxArt.drop(model)
		"figurine_hare", "figurine_duck", "figurine_horse", "figurine_person", "figurine_fox", "figurine_deer", \
				"figurine_bear":
			return FigurineArt.figurine(model)
		"canoe", "tall_clock_swing", "rubber_ball", "latex_cup", "latex", "hevea_seed", "mahogany_seed", "mahogany_planks", "cocoa_pod", \
				"cocoa_beans", "hot_cocoa", "milk_cocoa", "chocolate", "rubber":
			return JungleArt.drop(model)
		"mahogany_log":
			return _log(Color(0.3, 0.19, 0.15), Color(0.62, 0.28, 0.18))
		"kapok":
			return _fluff(Color(0.97, 0.95, 0.88))
		"mammoth_tusk":
			return NorthArt.tusk()
		"ivory_axe", "ivory_pickaxe", "ivory_shovel", "ivory_knife", "ivory_sword":
			return NorthArt.with_ivory(drop(model.replace("ivory_", "steel_")))
		"ivory_mammoth", "ivory_seal", "ivory_owl":
			return NorthArt.figurine(model)
		"ice_lantern", "ice_lantern_empty":
			return NorthArt.lantern(model == "ice_lantern_empty")
		"soapstone_lamp", "soapstone_lamp_empty":
			return NorthArt.lamp(model == "soapstone_lamp_empty")
		"soapstone":
			return NorthArt.soapstone()
		"berry_ice":
			return NorthArt.berry_ice()
		"cloudberry":
			return NorthArt.cloudberries()
		"golden_root":
			return NorthArt.golden_root()
		"golden_root_tea":
			return _mug(Color(0.88, 0.62, 0.2), false)
		"log":
			return _log()
		"branch":
			return _branch()
		"acorn":
			return _acorn()
		"cone":
			return _cone()
		"pine_cone", "larch_cone", "fir_cone", "birch_catkin", "willow_catkin", "acacia_pod", "mangrove_propagule", \
				"maple_samara", "red_samara", "poplar_fluff", "ceiba_pod", "linden_nut", "fan_palm_fruit", "bird_cherry", \
				"apple_seeds", "cherry_pit", "rowan_seeds", "sprouted_coconut", "pear_seeds", "plum_pit", "lemon_seeds":
			return _tree_seed(model)
		"axe":
			return _tool(Color(0.42, 0.44, 0.46), [Vector3i(3, 0, -2), Vector3i(3, 0, -1), Vector3i(4, 0, -2), Vector3i(4, 0, -1), Vector3i(3, 0, 1), Vector3i(4, 0, 1), Vector3i(5, 0, -1), Vector3i(3, 1, -1), Vector3i(4, 1, -1)])
		"copper_axe", "bronze_axe", "iron_axe", "steel_axe":
			return _tool(_head(model), [Vector3i(3, 0, -2), Vector3i(3, 0, -1), Vector3i(4, 0, -2), Vector3i(4, 0, -1), Vector3i(3, 0, 1), Vector3i(4, 0, 1), Vector3i(5, 0, -1), Vector3i(3, 1, -1), Vector3i(4, 1, -1)])
		"pickaxe", "wooden_pickaxe", "copper_pickaxe", "bronze_pickaxe", "iron_pickaxe", "steel_pickaxe":
			return _tool(_head(model), [Vector3i(4, 0, -3), Vector3i(4, 0, -2), Vector3i(4, 0, -1), Vector3i(4, 0, 1), Vector3i(4, 0, 2), Vector3i(4, 0, 3), Vector3i(5, 0, -3), Vector3i(5, 0, 3), Vector3i(4, 1, 0)])
		"shovel", "copper_shovel", "bronze_shovel", "iron_shovel", "steel_shovel":
			return _tool(Color(0.42, 0.29, 0.18) if model == "shovel" else _head(model), [Vector3i(5, 0, -1), Vector3i(5, 0, 1), Vector3i(6, 0, -1), Vector3i(6, 0, 0), Vector3i(6, 0, 1), Vector3i(7, 0, -1), Vector3i(7, 0, 0), Vector3i(7, 0, 1), Vector3i(8, 0, 0)])
		"sword", "stone_sword", "copper_sword", "bronze_sword", "iron_sword", "steel_sword":
			return _sword(Color(0.5, 0.37, 0.22) if model == "sword" else (Color(0.55, 0.57, 0.6) if model == "stone_sword" else _head(model)))
		"scythe", "wooden_scythe", "copper_scythe", "bronze_scythe", "iron_scythe", "steel_scythe":
			return _tool(_head(model), [Vector3i(4, 0, 2), Vector3i(4, 0, 3), Vector3i(3, 0, 4), Vector3i(2, 0, 5), Vector3i(1, 0, 5), Vector3i(0, 0, 6), Vector3i(-1, 0, 6), Vector3i(3, 1, 3)])
		"torch":
			return _torch()
		"tar_torch":
			return _torch(Color(0.12, 0.1, 0.08))
		"sulfur_torch":
			return _torch(Color(0.82, 0.68, 0.2))
		"copper_bar":
			return _bar()
		"bronze_bar":
			return _bar(BRONZE)
		"tin_bar":
			return _bar(TIN)
		"iron_bar":
			return _bar(IRON)
		"steel_bar":
			return _bar(STEEL)
		"silver_bar":
			return _bar(SILVER)
		"gold_bar":
			return _bar(GOLD)
		"platinum_bar":
			return _bar(PLATINUM)
		"iron_bloom":
			return _bloom()
		"flint_knife", "copper_knife", "bronze_knife", "iron_knife", "steel_knife":
			return _knife(Color(0.3, 0.31, 0.34) if model == "flint_knife" else _head(model))
		"obsidian_knife":
			return _knife(OBSIDIAN)
		"obsidian_sword":
			return _obsidian_sword()
		"flint_spear", "bronze_spear", "iron_spear":
			return _spear(Color(0.3, 0.31, 0.34) if model == "flint_spear" else _head(model))
		"cord_sling":
			return _sling(Color(0.5, 0.36, 0.22), Color(0.8, 0.74, 0.6))
		"wicker_bag":
			return _bag(Color(0.77, 0.67, 0.45), Color(0.58, 0.47, 0.24), 4)
		"leather_bag":
			return _bag(Color(0.66, 0.45, 0.27), Color(0.42, 0.27, 0.16), 4)
		"canvas_backpack":
			return _bag(Color(0.85, 0.79, 0.66), Color(0.66, 0.64, 0.56), 5)
		"wicker_quiver":
			return _quiver(Color(0.77, 0.64, 0.32), Color(0.58, 0.47, 0.24), Color(0.9, 0.8, 0.52))
		"hide_quiver":
			return _quiver(Color(0.58, 0.44, 0.29), Color(0.42, 0.29, 0.18), Color(0.94, 0.89, 0.76))
		"leather_quiver":
			return _quiver(Color(0.59, 0.35, 0.19), Color(0.43, 0.24, 0.13), Color(0.86, 0.67, 0.3))
		"leather_sling":
			return _sling(Color(0.42, 0.27, 0.16), Color(0.62, 0.44, 0.28))
		"sling_stone":
			return _pebbles()
		"snowball":
			return _snowball()
		"wooden_bow":
			return _bow(Color(0.55, 0.38, 0.2), Color(0.55, 0.38, 0.2))
		"composite_bow":
			return _bow(Color(0.45, 0.3, 0.16), Color(0.92, 0.9, 0.82))
		"arrow":
			return _arrow()
		"fire_arrow":
			return _fire_arrow()
		"small_carcass":
			return _carcass(Color(0.55, 0.45, 0.36), Vector3i(3, 2, 1))
		"carcass":
			return _carcass(Color(0.5, 0.36, 0.24), Vector3i(6, 3, 3))
		"bear_carcass":
			return _carcass(Color(0.38, 0.23, 0.14), Vector3i(7, 4, 4))
		"raw_meat":
			return _meat(Color(0.72, 0.2, 0.2), Color(0.92, 0.84, 0.8))
		"roasted_meat":
			return _meat(Color(0.48, 0.26, 0.12), Color(0.66, 0.42, 0.2))
		"bear_hide":
			return _hide(Color(0.42, 0.27, 0.16), true)
		"hide":
			return _hide(Color(0.56, 0.4, 0.26), true)
		"leather":
			return _hide(Color(0.66, 0.45, 0.27), false)
		"jerky":
			return _meat(Color(0.4, 0.16, 0.12), Color(0.55, 0.3, 0.2))
		"smoked_meat":
			return _meat(Color(0.56, 0.3, 0.12), Color(0.78, 0.52, 0.22))
		"salted_meat":
			return _salted(_meat(Color(0.52, 0.14, 0.14), Color(0.42, 0.1, 0.1)),
				[Vector3i(-2, 1, -1), Vector3i(0, 1, -2), Vector3i(1, 1, 0), Vector3i(-1, 1, 1)])
		"bone_needle":
			return _needle()
		"copper_needle", "bronze_needle", "iron_needle", "steel_needle":
			return _metal_needle(_head(model))
		"bone_glue":
			return _heap(Color(0.82, 0.62, 0.3))
		"ambergris":
			return _ambergris()
		"incense":
			return _incense()
		"ambergris_perfume":
			return _perfume()
		"tallow_candle":
			return _candle()
		"wax_candle":
			return _candle(Color(0.96, 0.84, 0.46))
		"bee_colony":
			return _swarm()
		"honeycomb":
			return _honeycomb()
		"wasp_nest":
			return _wasp_nest()
		"honey":
			return _honey_pot()
		"beeswax":
			return _wax_cake()
		"smoker":
			return _smoker()
		"blueberry_jam", "raspberry_jam", "currant_jam", "cranberry_jam", "rosehip_jam", "rowan_jam", "cherry_jam", "apple_jam", \
				"pear_jam", "plum_jam", "cloudberry_jam":
			return _jam(JAMS[model])
		"mead_wort":
			return _jug(Color(0.9, 0.68, 0.28))
		"mead":
			return _mug(Color(0.9, 0.68, 0.28), false)
		"honey_gingerbread":
			return _gingerbread()
		"bone":
			return _bone()
		"fat":
			return _heap(Color(0.95, 0.9, 0.74))
		"raw_crucible":
			return _crucible(Color(0.7, 0.64, 0.56))
		"crucible":
			return _crucible(Color(0.62, 0.36, 0.22))
		"charcoal":
			return _charcoal()
		"grain":
			return _heap(Color(0.82, 0.66, 0.32))
		"flour":
			return _heap(Color(0.92, 0.9, 0.84))
		"flatbread":
			return _flatbread()
		"seeds":
			return _seeds()
		"bush":
			return _bush()
		"fiber":
			return _fiber()
		"flint":
			return _flint()
		"obsidian":
			return _obsidian()
		"whetstone":
			return _whetstone()
		"volcanic_ash":
			return _heap(Color(0.56, 0.54, 0.52))
		"sulfur":
			return _heap(Color(0.88, 0.76, 0.2))
		"pumice":
			return _heap(Color(0.8, 0.77, 0.73))
		"cord":
			return _cord()
		"mushroom":
			return _mushroom(Color(0.48, 0.28, 0.15))
		"glow_mushroom":
			return _mushroom(Color(0.42, 0.95, 0.82))
		"fried_mushrooms":
			return _heap(Color(0.45, 0.3, 0.16))
		"dried_berries":
			return _heap(Color(0.42, 0.14, 0.2))
		"dried_mushrooms":
			return _heap(Color(0.5, 0.34, 0.2))
		"prunes":
			return _heap(Color(0.2, 0.11, 0.2))
		"dried_pears":
			return _heap(Color(0.66, 0.48, 0.22))
		"pastila":
			return _pastila()
		"moss":
			return _moss()
		"bandage":
			return _bandage()
		"poultice":
			return _poultice()
		"puffball_powder":
			return _heap(Color(0.5, 0.36, 0.22))
		"nettle_salve":
			return _salve(Color(0.62, 0.4, 0.24), Color(0.36, 0.56, 0.24))
		"healing_balm":
			return _salve(Color(0.55, 0.66, 0.68), Color(0.8, 0.56, 0.26))
		"coconut":
			return _coconut()
		"crayfish":
			return _crayfish(Color(0.34, 0.34, 0.22), Color(0.5, 0.48, 0.3))
		"boiled_crayfish":
			return _crayfish(Color(0.74, 0.24, 0.14), Color(0.92, 0.46, 0.26))
		"guano":
			return _heap(Color(0.31, 0.24, 0.19))
		"cave_fish":
			return _fish(Color(0.8, 0.68, 0.66), Color(0.9, 0.82, 0.78), Color(0.78, 0.5, 0.5))
		"roach":
			return _fish(Color(0.55, 0.58, 0.6), Color(0.78, 0.8, 0.8), Color(0.6, 0.25, 0.18))
		"perch":
			return _fish(Color(0.42, 0.52, 0.26), Color(0.78, 0.74, 0.36), Color(0.82, 0.4, 0.22))
		"pike":
			return _fish(Color(0.34, 0.46, 0.24), Color(0.62, 0.68, 0.42), Color(0.3, 0.38, 0.2))
		"salmon":
			return _fish(Color(0.72, 0.45, 0.33), Color(0.92, 0.72, 0.56), Color(0.5, 0.52, 0.56))
		"cod":
			return _fish(Color(0.55, 0.47, 0.25), Color(0.76, 0.67, 0.45), Color(0.48, 0.4, 0.22))
		"parrotfish":
			return _fish(Color(0.25, 0.72, 0.62), Color(0.68, 0.96, 0.88), Color(0.25, 0.6, 0.4))
		"catfish":
			return _fish(Color(0.26, 0.24, 0.22), Color(0.4, 0.42, 0.44), Color(0.18, 0.19, 0.21))
		"burbot":
			return _fish(Color(0.4, 0.33, 0.2), Color(0.72, 0.64, 0.46), Color(0.3, 0.24, 0.15))
		"tench":
			return _fish(Color(0.42, 0.44, 0.2), Color(0.78, 0.74, 0.42), Color(0.24, 0.26, 0.13))
		"roasted_fish":
			return _fish(Color(0.42, 0.26, 0.15), Color(0.7, 0.44, 0.24), Color(0.32, 0.2, 0.12))
		"smoked_fish":
			return _fish(Color(0.6, 0.36, 0.14), Color(0.86, 0.6, 0.26), Color(0.4, 0.22, 0.1))
		"salted_fish":
			return _salted(_fish(Color(0.7, 0.66, 0.54), Color(0.86, 0.84, 0.76), Color(0.45, 0.32, 0.2)),
				[Vector3i(-2, 0, -1), Vector3i(0, 0, 1), Vector3i(2, 0, 0), Vector3i(1, 0, -1), Vector3i(0, 1, 0)])
		"bone_leister":
			return _leister(Color(0.88, 0.82, 0.68))
		"fishing_rod":
			return _rod()
		"winter_rod":
			return _winter_rod()
		"ice_pick":
			return _tool(Color(0.55, 0.57, 0.6), [Vector3i(5, 0, 0), Vector3i(6, 0, 0), Vector3i(7, 0, 0), Vector3i(8, 0, 0), Vector3i(5, 1, 0)])
		"ice_auger":
			return _auger()
		"banana":
			return _banana()
		"raspberry":
			return _berries(Color(0.78, 0.13, 0.2))
		"blueberry":
			return _berries(Color(0.2, 0.24, 0.52))
		"flax_stalks":
			return _flax()
		"linen_thread":
			return _skein(Color(0.88, 0.84, 0.72))
		"wool_yarn":
			return _skein(Color(0.82, 0.83, 0.86))
		"rabbit_fluff":
			return _fluff(Color(0.86, 0.85, 0.82))
		"raft":
			return _raft()
		"live_rabbit":
			return _live_rabbit()
		"boat":
			return _boat()
		"cloth":
			return _cloth()
		"paper":
			return _paper()
		"blank_book":
			return _book(false)
		"book":
			return _book(true)
		"tar":
			return _tar()
		"glass":
			return _glass()
		"raw_pot":
			return _pot(Color(0.66, 0.6, 0.52))
		"pot":
			return _pot(Color(0.7, 0.4, 0.24))
		"roasted_acorns":
			return _roasted_acorns()
		"vegetable_stew":
			return _stew(Color(0.8, 0.62, 0.26), Color(0.9, 0.5, 0.2), Color(0.42, 0.66, 0.24))
		"shchi":
			return _stew(Color(0.84, 0.74, 0.44), Color(0.82, 0.9, 0.66), Color(0.9, 0.8, 0.56))
		"borscht":
			return _stew(Color(0.7, 0.14, 0.2), Color(0.82, 0.9, 0.66), Color(0.9, 0.8, 0.56))
		"mushroom_stew":
			return _stew(Color(0.6, 0.4, 0.22), Color(0.62, 0.38, 0.2), Color(0.86, 0.8, 0.66))
		"meat_stew":
			return _stew(Color(0.66, 0.4, 0.2), Color(0.44, 0.24, 0.14), Color(0.9, 0.5, 0.2))
		"fish_soup":
			return _stew(Color(0.86, 0.72, 0.36), Color(0.9, 0.86, 0.74), Color(0.9, 0.5, 0.2))
		"clam_chowder":
			return _stew(Color(0.9, 0.84, 0.68), Color(0.86, 0.7, 0.5), Color(0.9, 0.5, 0.2))
		"clam":
			return _clam(Color(0.8, 0.72, 0.56), Color(0.6, 0.46, 0.32))
		"mussel":
			return _mussel()
		"gold_pan":
			return _gold_pan()
		"copper_gold_pan":
			return _gold_pan(Color(0.74, 0.42, 0.26), Color(0.88, 0.58, 0.38))
		"gold_grain":
			return _gold_grain()
		"pearl":
			return _pearl()
		"baked_clams":
			return _baked_clams()
		"crayfish_soup":
			return _stew(Color(0.84, 0.44, 0.24), Color(0.78, 0.24, 0.14), Color(0.9, 0.5, 0.2))
		"kvass":
			return _mug(Color(0.42, 0.24, 0.14), false)
		"cider":
			return _mug(Color(0.86, 0.68, 0.3), false)
		"beer":
			return _mug(Color(0.78, 0.5, 0.2), true)
		"kvass_wort":
			return _jug(Color(0.42, 0.24, 0.14))
		"apple_juice":
			return _jug(Color(0.86, 0.68, 0.3))
		"lemonade":
			return _jug(Color(0.97, 0.88, 0.4))
		"grape_juice":
			return _jug(Color(0.44, 0.2, 0.44))
		"white_grape_juice":
			return _jug(Color(0.8, 0.84, 0.44))
		"grape_wine":
			return _bottle(Color(0.3, 0.44, 0.34), Color(0.5, 0.12, 0.24))
		"white_wine":
			return _bottle(Color(0.4, 0.54, 0.38), Color(0.86, 0.82, 0.46))
		"aged_wine":
			return _bottle(Color(0.24, 0.32, 0.26), Color(0.36, 0.07, 0.16))
		"aged_white_wine":
			return _bottle(Color(0.32, 0.4, 0.28), Color(0.8, 0.6, 0.24))
		"raisins":
			return _heap(Color(0.42, 0.18, 0.2))
		"milk":
			return _jug(Color(0.95, 0.94, 0.9))
		"sour_milk":
			return _stew(Color(0.95, 0.94, 0.9), Color(0.86, 0.84, 0.78), Color(0.9, 0.88, 0.82))
		"cottage_cheese":
			return _stew(Color(0.9, 0.88, 0.82), Color(0.97, 0.96, 0.92), Color(0.84, 0.82, 0.76))
		"milk_porridge":
			return _stew(Color(0.93, 0.88, 0.72), Color(0.86, 0.76, 0.52), Color(0.74, 0.26, 0.34))
		"beer_wort":
			return _jug(Color(0.8, 0.62, 0.3))
		"brined_turnip":
			return _stew(Color(0.4, 0.56, 0.7), Color(0.9, 0.88, 0.84), Color(0.56, 0.3, 0.56))
		"brined_carrot":
			return _stew(Color(0.4, 0.56, 0.7), Color(0.9, 0.5, 0.2), Color(0.42, 0.66, 0.24))
		"sour_turnip":
			return _stew(Color(0.86, 0.84, 0.74), Color(0.96, 0.94, 0.88), Color(0.6, 0.36, 0.58))
		"sour_carrot":
			return _stew(Color(0.9, 0.56, 0.26), Color(0.96, 0.7, 0.36), Color(0.8, 0.42, 0.18))
		"brined_cabbage":
			return _stew(Color(0.4, 0.56, 0.7), Color(0.84, 0.92, 0.7), Color(0.56, 0.74, 0.46))
		"brined_beet":
			return _stew(Color(0.4, 0.56, 0.7), Color(0.58, 0.12, 0.26), Color(0.36, 0.6, 0.3))
		"sauerkraut":
			return _stew(Color(0.86, 0.86, 0.66), Color(0.94, 0.94, 0.78), Color(0.76, 0.8, 0.54))
		"sour_beet":
			return _stew(Color(0.62, 0.14, 0.3), Color(0.76, 0.24, 0.4), Color(0.48, 0.1, 0.22))
		"vinegar":
			return _bottle(Color(0.36, 0.66, 0.62), Color(0.8, 0.56, 0.24))
		"pickled_mushrooms":
			return _bottle(Color(0.36, 0.66, 0.62), Color(0.6, 0.4, 0.22), true)
		"lantern":
			return _lantern()
		"lantern_empty":
			return _lantern(true)
		"sulfur_lantern":
			return _lantern(false, true)
		"sulfur_lantern_empty":
			return _lantern(true, true)
		"oil_lamp":
			return _oil_lamp(Color(0.7, 0.4, 0.24), 2)
		"oil_lamp_empty":
			return _oil_lamp(Color(0.7, 0.4, 0.24), 1)
		"raw_oil_lamp":
			return _oil_lamp(Color(0.66, 0.6, 0.52), 0)
		"glow_lamp":
			return _glow_lamp(true)
		"glow_lamp_empty":
			return _glow_lamp(false)
		"pumpkin_lantern":
			return SeasonalArt.pumpkin_lantern()
		"pumpkin_lantern_empty":
			return SeasonalArt.pumpkin_lantern(false)
		"floating_lantern":
			return SeasonalArt.floating_lantern()
		"firefly_jar":
			return _firefly_jar()
	return null


## A bloomery: a tall round clay furnace on a stone ring, a glowing mouth at the front
## (south) and a smoking top, a pile of charcoal beside it.
static func bloomery() -> VoxelModel:
	var m := VoxelModel.new()
	var clay := Color(0.66, 0.46, 0.32)
	var dark := Color(0.5, 0.33, 0.22)
	var stone := Color(0.5, 0.49, 0.47)
	var soot := Color(0.12, 0.1, 0.09)
	var glow := Color(0.98, 0.55, 0.16)
	for y in range(0, 22):
		var r := 5.6 - y * 0.12
		for z in range(1, 15):
			for x in range(1, 15):
				var d := Vector2(x - 7.5, z - 7.5).length()
				if y < 2:
					if d < 6.6:
						m.set_voxel(Vector3i(x, y, z), stone * (0.9 if (x + z) % 3 == 0 else 1.0))
					continue
				if d > r:
					continue
				var hollow := d < r - 1.6
				if hollow and y > 2:
					if y == 21:
						m.set_voxel(Vector3i(x, y, z), soot)
					continue
				# The mouth at the front, glowing, low down.
				if y >= 2 and y <= 5 and z > 11 and x >= 6 and x <= 9:
					m.set_voxel(Vector3i(x, y, z), glow if y <= 3 else glow * 0.7, false, true)
					continue
				m.set_voxel(Vector3i(x, y, z), dark if (y % 5 == 0 or (x * 3 + z + y) % 11 == 0) else clay)
	return m


## An anvil: a dark iron body with a horn to the east on a log stump.
static func anvil() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.45, 0.3, 0.17)
	var ring := Color(0.62, 0.48, 0.3)
	for y in range(0, 6):
		for z in range(3, 13):
			for x in range(3, 13):
				var d := Vector2(x - 7.5, z - 7.5).length()
				if d < 4.6:
					m.set_voxel(Vector3i(x, y, z), ring if y == 5 and d < 3.2 else wood * (0.85 if (x + y) % 3 == 0 else 1.0))
	# The waist, then the face and the horn.
	for y in range(6, 9):
		for z in range(6, 10):
			for x in range(5, 11):
				m.set_voxel(Vector3i(x, y, z), IRON * 0.8)
	for y in range(9, 12):
		for z in range(5, 11):
			for x in range(2, 13):
				m.set_voxel(Vector3i(x, y, z), IRON * (1.35 if y == 11 else 1.0))
		for x in range(13, 16):
			var w := 15 - x
			for z in range(8 - w, 8 + w):
				if y >= 10:
					m.set_voxel(Vector3i(x, y, z), IRON * (1.35 if y == 11 else 1.0))
	return m


## Forge bellows: a pear-shaped pair of boards with pleated leather between them on a low
## trestle, an iron nozzle at the narrow west end (at the height of the forge's own nozzle,
## so set east of a forge it blows into it) and two handles at the wide east end.
static func bellows() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.66, 0.46, 0.27)
	var light := Color(0.76, 0.56, 0.34)
	var dark := Color(0.36, 0.24, 0.13)
	var leather := Color(0.46, 0.27, 0.16)
	var fold := Color(0.28, 0.15, 0.09)
	var soot := Color(0.14, 0.12, 0.11)
	var iron := Color(0.34, 0.35, 0.38)
	# The trestle: two cross pieces on short legs.
	for x in [5, 10]:
		for z in range(4, 12):
			m.set_voxel(Vector3i(x, 2, z), dark)
		for z in [4, 11]:
			for y in range(0, 2):
				m.set_voxel(Vector3i(x, y, z), dark)
	# The boards and the pleated leather between them, narrow at the west, wide and round at
	# the east; the top board's grain runs along it, its rim darker.
	for x in range(3, 15):
		var half := 1.0 + (x - 3) * 0.5
		if x > 11:
			half -= (x - 11) * (x - 11) * 0.45
		for z in range(0, 16):
			var d := absf(z - 7.5)
			if d > half:
				continue
			var rim := d > half - 1.0 or x == 3 or x == 14
			m.set_voxel(Vector3i(x, 3, z), dark)
			m.set_voxel(Vector3i(x, 8, z), dark if rim else (light if int(z) % 3 == 1 else wood))
			if rim:
				for y in range(4, 8):
					m.set_voxel(Vector3i(x, y, z), fold if y % 2 == 1 else leather)
	# An iron plate on the top board and the valve hole in it.
	for x in range(7, 10):
		for z in range(6, 10):
			m.set_voxel(Vector3i(x, 9, z), iron)
	m.set_voxel(Vector3i(8, 9, 7), soot)
	m.set_voxel(Vector3i(8, 9, 8), soot)
	# The iron nozzle, narrowing to the west.
	for x in range(0, 3):
		for z in range(7, 9):
			m.set_voxel(Vector3i(x, 5, z), soot)
			if x == 2:
				m.set_voxel(Vector3i(x, 6, z), soot)
				m.set_voxel(Vector3i(x, 4, z), soot)
	# The two handles out of the wide end, the top one tilted up.
	for x in range(14, 16):
		for z in range(6, 10):
			if z == 6 or z == 9:
				m.set_voxel(Vector3i(x, 3, z), dark)
				m.set_voxel(Vector3i(x, 9 if x == 15 else 8, z), dark)
	for z in range(6, 10):
		m.set_voxel(Vector3i(15, 3, z), dark)
		m.set_voxel(Vector3i(15, 9, z), wood)
	return m


## A bell drawn as pixel art in voxels: a bronze bell of square layers with cut corners (a waist, a
## flared lip) in flat tones, lit on its west side and shaded on its east, a dark band at the shoulder
## and a bright lip, hung from the crossbeam of a wooden frame (two posts on feet), a pull rope hanging
## from its clapper; the frame runs east to west, so it is seen side on from the south.
static func bell() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.42, 0.25)
	var light := Color(0.74, 0.55, 0.33)
	var dark := Color(0.38, 0.25, 0.14)
	var bronze := Color(0.56, 0.36, 0.14)
	var shine := Color(0.76, 0.54, 0.24)
	var shade := Color(0.36, 0.22, 0.09)
	var band := Color(0.26, 0.15, 0.06)
	var mouth := Color(0.16, 0.1, 0.06)
	var rope := Color(0.78, 0.68, 0.46)
	# The feet: a beam under each post across the frame, the posts on them.
	for x in [1, 2, 13, 14]:
		for z in range(4, 12):
			m.set_voxel(Vector3i(x, 0, z), dark)
		for z in [7, 8]:
			for y in range(1, 25):
				m.set_voxel(Vector3i(x, y, z), light if x in [1, 13] else wood)
	# The crossbeam over the posts, a little longer than the frame, its top lighter.
	for x in range(0, 16):
		for z in [7, 8]:
			m.set_voxel(Vector3i(x, 25, z), wood)
			m.set_voxel(Vector3i(x, 26, z), light)
	# The bell's crown hung on the beam.
	for y in range(22, 25):
		for x in [7, 8]:
			for z in [7, 8]:
				m.set_voxel(Vector3i(x, y, z), band)
	# The bell, layer by layer: its half width in voxels from the middle.
	var half := {21: 2, 20: 3, 19: 3, 18: 3, 17: 3, 16: 3, 15: 3, 14: 4, 13: 5, 12: 5}
	for y: int in half:
		var h: int = half[y]
		for x in range(8 - h, 8 + h):
			for z in range(8 - h, 8 + h):
				var ex := x == 8 - h or x == 7 + h
				var ez := z == 8 - h or z == 7 + h
				if ex and ez and h >= 3:
					continue
				var c := bronze
				if x == 8 - h or x == 9 - h and ez:
					c = shine
				elif x == 7 + h or x == 6 + h and ez:
					c = shade
				if y == 19:
					c = band
				elif y == 13:
					c = shine if x < 7 + h else bronze
				elif y == 12:
					c = mouth if not ex and not ez else shade
				m.set_voxel(Vector3i(x, y, z), c)
	# The clapper's end under the mouth and the pull rope down to a hand's height.
	m.set_voxel(Vector3i(7, 11, 8), band)
	for y in range(3, 11):
		m.set_voxel(Vector3i(7, y, 8), rope)
	return m


## A smokehouse drawn as pixel art in voxels, in flat tones lit from the west: a stone firebox a
## few courses high with a low glowing mouth to the south, on it a hut of upright boards (the west
## wall lit, the east one shaded, dark seams), a plank door with a wooden bar, a smoke-dark vent
## slit under the eaves, a gable roof of boards running east to west with a gap at its ridge where
## the smoke comes out (the item's `smoke`).
static func smokehouse() -> VoxelModel:
	var m := VoxelModel.new()
	var stone := Color(0.55, 0.54, 0.52)
	var stone_lit := Color(0.66, 0.65, 0.62)
	var stone_dark := Color(0.4, 0.39, 0.38)
	var seam := Color(0.33, 0.32, 0.31)
	var wood := Color(0.6, 0.42, 0.25)
	var lit := Color(0.72, 0.53, 0.32)
	var shade := Color(0.42, 0.28, 0.16)
	var dark := Color(0.3, 0.19, 0.1)
	var roof := Color(0.46, 0.31, 0.2)
	var roof_lit := Color(0.56, 0.39, 0.25)
	var soot := Color(0.14, 0.11, 0.09)
	var glow := Color(0.98, 0.55, 0.16)
	var ember := Color(0.8, 0.24, 0.08)
	# The stone firebox: courses of blocks with seams offset each course.
	for y in range(0, 5):
		for z in range(1, 15):
			for x in range(0, 16):
				var c := stone
				if x == 0:
					c = stone_lit
				elif x == 15 or z == 1:
					c = stone_dark
				if y == 4 or (x + z + (2 if y % 2 == 1 else 0)) % 4 == 0:
					c = seam if y < 4 else c
				m.set_voxel(Vector3i(x, y, z), c)
	# Its mouth to the south: embers glowing low, soot over them, stone over the mouth.
	for x in range(6, 10):
		for z in range(12, 15):
			m.set_voxel(Vector3i(x, 1, z), glow if x in [7, 8] and z > 12 else ember, false, true)
			for y in range(2, 4):
				m.set_voxel(Vector3i(x, y, z), soot)
	# The hut of upright boards on it, hollow.
	for y in range(5, 19):
		for z in range(2, 14):
			for x in range(1, 15):
				if x > 1 and x < 14 and z > 2 and z < 13:
					continue
				var c := wood
				if x == 1:
					c = lit if z % 3 != 0 else wood
				elif x == 14:
					c = shade if z % 3 != 0 else dark
				elif z == 13:
					c = dark if x % 3 == 1 else wood
				if (x == 1 or x == 14) and (z == 2 or z == 13):
					c = dark
				m.set_voxel(Vector3i(x, y, z), c)
	# The plank door: a frame, boards a shade lighter, a wooden bar across.
	for y in range(5, 16):
		for x in range(5, 11):
			var c := lit if x % 2 == 0 else wood
			if x == 5 or x == 10 or y == 15:
				c = dark
			m.set_voxel(Vector3i(x, y, 13), c)
	for x in range(4, 12):
		m.set_voxel(Vector3i(x, 10, 14), shade)
	m.set_voxel(Vector3i(11, 10, 14), dark)
	# The vent slit under the eaves and the soot stain over it.
	for x in range(4, 12):
		m.set_voxel(Vector3i(x, 17, 13), soot)
	for x in range(5, 11):
		m.set_voxel(Vector3i(x, 18, 13), dark)
	# The gable roof: a board ridge east to west, the south slope lit, the north one shaded, the
	# gables filled with boards, a smoke gap at the middle of the ridge.
	for z in range(0, 16):
		var top := 19 + int(minf(z, 15 - z) * 0.6)
		for x in range(0, 16):
			var gap := x in [7, 8] and z in [7, 8]
			if not gap:
				var c := roof_lit if z > 7 else roof
				if top == 23 or z in [0, 15]:
					c = dark
				elif (z + (x / 4)) % 3 == 0:
					c = shade if z <= 7 else roof
				m.set_voxel(Vector3i(x, top, z), c)
			if x in [1, 14] and z > 1 and z < 14:
				for y in range(19, top):
					m.set_voxel(Vector3i(x, y, z), lit if x == 1 else shade)
	for x in [6, 9]:
		for z in [7, 8]:
			m.set_voxel(Vector3i(x, 23, z), soot)
	return m


## A boundary post: a peeled pole on a heap of stones, a strip of red cloth tied near its top.
static func post() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.62, 0.47, 0.3)
	var dark := Color(0.42, 0.3, 0.18)
	var stone := Color(0.52, 0.53, 0.55)
	var cloth := Color(0.78, 0.2, 0.18)
	for p: Vector3i in [Vector3i(5, 0, 6), Vector3i(6, 0, 9), Vector3i(9, 0, 5), Vector3i(10, 0, 9), Vector3i(8, 0, 10),
			Vector3i(6, 1, 7), Vector3i(9, 1, 9), Vector3i(5, 0, 8), Vector3i(10, 0, 6)]:
		m.set_voxel(p, stone if (p.x + p.z) % 3 != 0 else stone * 0.85)
	for y in range(0, 26):
		for x in range(7, 9):
			for z in range(7, 9):
				m.set_voxel(Vector3i(x, y, z), wood if (x + z + y / 4) % 2 == 0 else dark)
	m.set_voxel(Vector3i(7, 26, 7), dark)
	m.set_voxel(Vector3i(8, 26, 8), dark)
	for i in 5:
		m.set_voxel(Vector3i(9 + i, 22 - i / 2, 8), cloth if i % 2 == 0 else cloth * 0.85)
		m.set_voxel(Vector3i(9 + i, 21 - i / 2, 8), cloth * 0.9)
	return m


## A weather vane on one cell (prop `vane`): a pole three cells high on a few stones, a
## cross of arms a little under its top (the north arm's knob red, so the sides are told
## apart), a cap the arrow (vane_arrow, drawn apart and turned by Props to the wind) turns on.
static func vane() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.44, 0.27)
	var dark := Color(0.4, 0.28, 0.16)
	var stone := Color(0.52, 0.53, 0.55)
	var red := Color(0.72, 0.2, 0.16)
	for p: Vector3i in [Vector3i(1, 0, 2), Vector3i(2, 0, 5), Vector3i(5, 0, 1), Vector3i(6, 0, 5), Vector3i(4, 0, 6),
			Vector3i(2, 1, 3), Vector3i(5, 1, 5), Vector3i(1, 0, 4), Vector3i(6, 0, 2)]:
		m.set_voxel(p, stone if (p.x + p.z) % 3 != 0 else stone * 0.85)
	for y in range(0, 22):
		for x in range(3, 5):
			for z in range(3, 5):
				m.set_voxel(Vector3i(x, y, z), wood if (x + z + y / 4) % 2 == 0 else dark)
	# The arms of the four sides, a voxel thin, with a knob at each end.
	for i in range(0, 8):
		m.set_voxel(Vector3i(i, 18, 4), dark)
		m.set_voxel(Vector3i(3, 18, i), dark)
	for k: Vector3i in [Vector3i(0, 19, 4), Vector3i(7, 19, 4), Vector3i(3, 19, 7)]:
		m.set_voxel(k, dark * 0.8)
	m.set_voxel(Vector3i(3, 19, 0), red)
	m.set_voxel(Vector3i(3, 20, 0), red)
	# The cap the arrow turns on.
	for x in range(3, 5):
		for z in range(3, 5):
			m.set_voxel(Vector3i(x, 22, z), dark * 0.8)
	return m


## The arrow of a weather vane, centred on its pivot (the origin, the shaft a voxel over it): along +x, the head
## (+x) pointing where the wind comes from, a feather of boards upright at the tail.
static func vane_arrow() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.66, 0.5, 0.31)
	var dark := Color(0.38, 0.26, 0.15)
	var red := Color(0.72, 0.2, 0.16)
	for x in range(-7, 6):
		m.set_voxel(Vector3i(x, 1, 0), dark)
	# The head: a flat red point.
	for p: Vector3i in [Vector3i(6, 1, 0), Vector3i(7, 1, 0), Vector3i(5, 1, -1), Vector3i(5, 1, 1), Vector3i(4, 1, -1),
			Vector3i(4, 1, 1), Vector3i(4, 1, -2), Vector3i(4, 1, 2), Vector3i(6, 1, -1), Vector3i(6, 1, 1)]:
		m.set_voxel(p, red if p.x > 4 or p.z == 0 else red * 0.8)
	# The feather: a board standing up on the shaft and one lying across it.
	for x in range(-8, -3):
		for y in range(1, 5 - (x + 8) / 2):
			m.set_voxel(Vector3i(x, y + 1, 0), wood if (x + y) % 3 != 0 else wood * 0.88)
		for z in [-2, -1, 1, 2]:
			if x <= -6:
				m.set_voxel(Vector3i(x, 1, z), wood * 0.92)
	# The pivot.
	m.set_voxel(Vector3i(0, 0, 0), dark * 0.8)
	return m


## A bed lying east to west, the head to the west, low enough to step on: a mat of
## dry grass tied with cord (grass_mat) or a bedroll of furs with a rolled-up head
## (fur_bedroll).
static func bed(model: String) -> VoxelModel:
	var m := VoxelModel.new()
	var fur := model == "fur_bedroll"
	var main := Color(0.55, 0.4, 0.26) if fur else Color(0.74, 0.66, 0.36)
	var dark := Color(0.38, 0.26, 0.16) if fur else Color(0.55, 0.47, 0.22)
	var tie := Color(0.42, 0.33, 0.2)
	for z in range(4, 12):
		for x in range(1, 15):
			var c := main if (x * 3 + z * 5) % 7 != 0 else dark
			if not fur and (x == 4 or x == 11):
				c = tie
			if fur and (z == 4 or z == 11):
				c = dark
			m.set_voxel(Vector3i(x, 0, z), c)
			if x > 1 and x < 14 and z > 4 and z < 11:
				m.set_voxel(Vector3i(x, 1, z), c * (1.05 if (x + z) % 2 == 0 else 1.0))
	# The head end: a pillow of grass, a roll of fur.
	for z in range(5, 11):
		for x in range(2, 5):
			m.set_voxel(Vector3i(x, 2, z), (main * 1.12 if fur else main * 1.08) if (x + z) % 3 != 0 else main)
	return m


## A tent on two by two cells: a sheet over a ridge pole running north to south between
## two upright poles, its sides down to the ground at the east and west edges, the back
## (north) end shut, the front (south) end open with its flaps tied back, hay on the floor
## inside. Canvas (tent) or hides sewn in patches (hide_tent). A body sleeps in it across
## the doorway (Placed.lying_spot of a shelter), so the canvas hides nothing of it.
static func tent(model := "tent") -> VoxelModel:
	var m := VoxelModel.new()
	var hide := model == "hide_tent"
	var sheet := Color(0.6, 0.43, 0.29) if hide else Color(0.74, 0.68, 0.54)
	var seam := Color(0.42, 0.29, 0.18) if hide else Color(0.62, 0.56, 0.43)
	var pole := Color(0.5, 0.36, 0.22)
	var hay := Color(0.74, 0.66, 0.36)
	var hay_dark := Color(0.58, 0.5, 0.25)
	var n := 16
	var ridge := 11
	var mid := (n - 1) * 0.5
	# The height of the sheet over column x: the ridge in the middle, the ground at the edges.
	var roof := func(x: int) -> int:
		return clampi(roundi(ridge - absf(x - mid) * float(ridge) / (mid - 0.5)), 0, ridge)
	# The colour of the sheet at (x, y, z): hides in patches of two shades with dark stitches.
	var cloth := func(x: int, y: int, z: int) -> Color:
		if hide:
			if z == 5 or z == 10 or y == 4:
				return seam
			return sheet * (1.1 if (z / 5 + y / 4) % 2 == 0 else 0.94)
		if z == 6 or z == 11:
			return seam
		return sheet * (1.03 if (x * 7 + z * 3) % 11 == 0 else 1.0)
	for z in range(1, n - 1):
		for x in n:
			var y0: int = roof.call(x)
			var y1: int = roof.call(x + 1) if x < mid else roof.call(x - 1)
			for y in range(mini(y0, y1), maxi(y0, y1) + 1):
				var c: Color = seam * 0.95 if z == n - 2 else cloth.call(x, y, z)
				m.set_voxel(Vector3i(x, y, z), c)
	# The back end shut: the sheet over the whole triangle.
	for x in n:
		for y in roof.call(x):
			m.set_voxel(Vector3i(x, y, 1), cloth.call(x, y, 1) * 0.95)
	# The front flaps tied back against the sides: a fold at each corner, a cord over it.
	for side in [0, 1]:
		for y in range(0, 6):
			for k in 2:
				var x := (1 + k + y / 3) if side == 0 else (n - 2 - k - y / 3)
				m.set_voxel(Vector3i(x, y, n - 2), seam * (1.1 if k == 1 else 0.98))
		m.set_voxel(Vector3i(3 if side == 0 else n - 4, 3, n - 1), Color(0.42, 0.33, 0.2))
	# The poles: upright at the back, a little over the ridge; at the front two crossed along
	# the edges of the sheet, the doorway between them clear; the ridge pole over them.
	for y in ridge + 2:
		m.set_voxel(Vector3i(7, y, 0), pole * (0.9 if y % 4 == 0 else 1.0))
	for x in n:
		var y: int = roof.call(x)
		m.set_voxel(Vector3i(x, y, n - 1), pole * (0.9 if x % 4 == 0 else 1.0))
		if y < ridge:
			m.set_voxel(Vector3i(x, y + 1 if x < mid else y, n - 1), pole * 0.95)
	for k in 2:
		m.set_voxel(Vector3i(6 - k, ridge + 1 + k, n - 1), pole)
		m.set_voxel(Vector3i(9 + k, ridge + 1 + k, n - 1), pole)
	for z in n:
		m.set_voxel(Vector3i(7, ridge + 1, z), pole * 0.95)
	# The pegs at the foot of the sides.
	for z in [2, 8, 13]:
		m.set_voxel(Vector3i(0, 0, z), pole * 0.8)
		m.set_voxel(Vector3i(n - 1, 0, z), pole * 0.8)
	# The hay inside.
	for z in range(2, n - 1):
		for x in range(3, n - 3):
			var c := hay if (x * 3 + z * 5) % 7 != 0 else hay_dark
			m.set_voxel(Vector3i(x, 0, z), c * 0.9)
			if x > 3 and x < n - 4:
				m.set_voxel(Vector3i(x, 1, z), c)
	return m


## Stairs on one cell: two steps of planks, the low one to the front (south) half a
## cell high, the high one behind it a whole cell, each tread a lighter nosing at its
## front edge and plank seams along it, dark risers.
static func stairs() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.64, 0.48, 0.31)
	var riser := Color(0.46, 0.33, 0.2)
	for z in 8:
		var h := 8 if z < 4 else 4
		for y in h:
			for x in 8:
				var c := riser
				if y == h - 1:
					c = wood * (1.12 if z == 0 or z == 4 else (0.9 if x % 4 == 3 else 1.0))
				elif x == 0 or x == 7:
					c = riser * 0.9
				elif y % 2 == 1:
					c = riser * 1.08
				m.set_voxel(Vector3i(x, y, z), c)
	return m


## A door `w` cells wide (one leaf a cell wide, or two leaves of half its width each), `h` cells tall: leaves of upright
## planks shut along the north edge of its cells (Placed.open_voxels swings the west one
## on the hinge at the north-west corner, the east one at the north-east), dark ledges
## across them near the top and the bottom (and in the middle of a tall one), a handle on
## the front (south) face of each by the middle.
static func door(w := 1, h := 2) -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.43, 0.27)
	var dark := Color(0.38, 0.26, 0.15)
	var top := 8 * h
	var ledges := [3, top - 4]
	if h >= 3:
		ledges.append(top / 2 - 1)
	var leaf := 8 if w == 1 else 4 * w
	for i in (1 if w == 1 else 2):
		for y in top:
			for lx in leaf:
				var x := i * leaf + lx
				var c := wood * (0.88 if lx % 3 == 2 else 1.0)
				if lx == 0 or lx == leaf - 1 or y == top - 1:
					c = wood * 0.8
				m.set_voxel(Vector3i(x, y, 0), c * 0.92)
				m.set_voxel(Vector3i(x, y, 1), dark if y in ledges else c)
		# The handle by the middle of the doorway: the single leaf's on its east side.
		var hx := i * leaf + (1 if w > 1 and i == 1 else leaf - 2)
		m.set_voxel(Vector3i(hx, 7, 2), Color(0.25, 0.22, 0.2))
	return m


## A fence segment on one cell: a post of a pole in the middle, a cell and a half high
## with a darker cut top, and two rails of poles from it to the north edge (the model of
## one side; Props draws a rail to each side it joins, Placed.joins), lighter on top.
static func fence() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.55, 0.41, 0.27)
	var bark := Color(0.4, 0.29, 0.19)
	for y in 12:
		for dx in 2:
			for dz in 2:
				var c := (wood if dx == 1 else bark) * (0.92 if y % 4 == 1 else 1.0)
				if y == 11:
					c = Color(0.72, 0.58, 0.4)
				m.set_voxel(Vector3i(3 + dx, y, 3 + dz), c)
	for y in [4, 9]:
		for z in 3:
			for dx in 2:
				m.set_voxel(Vector3i(3 + dx, y, z), wood * (1.1 if dx == 1 else 0.9) * (0.94 if z == 1 else 1.0))
	return m


## A wicket (`w` 1) or a gate (`w` 2: two leaves, a cell wide each) of poles in the
## middle of the depth of its cells, a cell and a half high, as the fence's rails: in
## each leaf two upright stiles, three rails across and a brace from the lower corner by
## the hinge up to the other (Placed.open_voxels swings the west leaf on the hinge at its
## west end, the east one at its east end).
static func wicket(w := 1) -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.57, 0.43, 0.28)
	var dark := Color(0.4, 0.29, 0.19)
	for i in w:
		for y in 11:
			for lx in 8:
				var x := i * 8 + lx
				var stile := lx == 0 or lx == 7
				var rail := y == 1 or y == 5 or y == 9
				# The brace climbs from the hinge's foot to the far top.
				var hinge_side := lx if i == 0 else 7 - lx
				var brace := absi(y - 1 - hinge_side) == 0 and y >= 1 and y <= 9
				if not (stile or rail or brace):
					continue
				var c := dark if stile else wood
				if brace and not stile and not rail:
					c = wood * 0.85
				if y == 10 and stile:
					c = Color(0.72, 0.58, 0.4)
				for z in [3, 4]:
					m.set_voxel(Vector3i(x, y, z), c * (0.92 if z == 3 else 1.0))
	return m


## A hatch on one cell: a lid of planks two voxels thick at the top of its cell (the
## floor's top), seams running north to south, a darker frame, an iron ring by the
## south edge (Placed.open_voxels swings it up on the hinge at its north edge).
static func hatch(w := 1) -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.44, 0.28)
	var dark := Color(0.4, 0.28, 0.17)
	var side := 8 * w
	for z in side:
		for x in side:
			var c := wood * (0.86 if x % 3 == 2 else 1.0)
			if x == 0 or x == side - 1 or z == 0 or z == side - 1 or w > 1 and z == side / 2:
				c = dark
			m.set_voxel(Vector3i(x, 7, z), c)
			m.set_voxel(Vector3i(x, 6, z), dark * 0.9)
	m.set_voxel(Vector3i(side / 2 - 1, 7, side - 3), Color(0.22, 0.21, 0.2))
	m.set_voxel(Vector3i(side / 2, 7, side - 3), Color(0.3, 0.29, 0.28))
	return m


## A ladder segment a cell high against the back (north) of its cell: two poles by its
## sides and two rungs across, every four voxels, so segments stacked make one ladder.
static func ladder() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.45, 0.29)
	var dark := Color(0.42, 0.3, 0.19)
	for y in 8:
		for x in [1, 6]:
			m.set_voxel(Vector3i(x, y, 1), dark if x == 1 else wood)
	for y in [2, 6]:
		for x in range(2, 6):
			m.set_voxel(Vector3i(x, y, 1), wood * (1.12 if x % 2 == 0 else 1.0))
	return m


## A window `w` cells wide, `h` tall: in each cell a plank frame in the middle of the
## cell's depth with a cross between four panes of pale greenish glass, a highlight in the
## upper corner of each; the sill of the lowest row darker.
static func window(w := 1, h := 1) -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.43, 0.27)
	var glass := Color(0.62, 0.74, 0.74)
	for y in 8 * h:
		for x in 8 * w:
			var lx := x % 8
			var ly := y % 8
			var frame := lx == 0 or lx == 7 or ly == 0 or ly == 7 or lx == 4 or ly == 4
			var c := wood * (0.85 if y == 0 else 1.0) if frame else glass
			if not frame and (lx == 1 or lx == 5) and (ly == 6 or ly == 3):
				c = glass * 1.25
			for z in [3, 4]:
				m.set_voxel(Vector3i(x, y, z), c if frame or z == 4 else glass * 0.9)
	return m


## A table on two by two cells: a top of planks running east to west with dark seams
## and a lighter edge, on four square legs, three quarters of a cell high.
static func table() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.64, 0.47, 0.29)
	var dark := Color(0.42, 0.29, 0.17)
	for z in range(1, 15):
		for x in range(1, 15):
			var c := wood * (0.88 if z % 4 == 0 else 1.0)
			if x == 1 or x == 14 or z == 1 or z == 14:
				c = wood * 1.1
			m.set_voxel(Vector3i(x, 5, z), c)
			if x == 1 or x == 14 or z == 1 or z == 14:
				m.set_voxel(Vector3i(x, 4, z), dark)
	for p: Vector2i in [Vector2i(2, 2), Vector2i(12, 2), Vector2i(2, 12), Vector2i(12, 12)]:
		for y in 4:
			for dx in 2:
				for dz in 2:
					m.set_voxel(Vector3i(p.x + dx, y, p.y + dz), dark if dx == 0 else wood * 0.8)
	return m


## A stool on one cell: a square seat of planks half a cell high on four legs, a rung
## between the front ones.
static func stool() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.66, 0.49, 0.3)
	var dark := Color(0.42, 0.29, 0.17)
	for z in range(1, 7):
		for x in range(1, 7):
			m.set_voxel(Vector3i(x, 3, z), wood * (1.1 if x == 1 or z == 6 else (0.9 if x == 4 else 1.0)))
	for p: Vector2i in [Vector2i(1, 1), Vector2i(6, 1), Vector2i(1, 6), Vector2i(6, 6)]:
		for y in 3:
			m.set_voxel(Vector3i(p.x, y, p.y), dark)
	for x in range(2, 6):
		m.set_voxel(Vector3i(x, 1, 6), dark * 1.1)
	return m


## A sign on one cell: a board of two planks across the cell, facing south, on a short
## stake in the middle, a darker rim round the board.
static func sign_board() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.7, 0.53, 0.33)
	var dark := Color(0.42, 0.29, 0.17)
	for y in 4:
		for x in [3, 4]:
			m.set_voxel(Vector3i(x, y, 4), dark if x == 3 else dark * 1.15)
	for y in range(3, 8):
		for x in 8:
			var rim := x == 0 or x == 7 or y == 3 or y == 7
			m.set_voxel(Vector3i(x, y, 5), dark * 1.2 if rim else wood * (0.92 if y == 5 else 1.0))
	return m


## A trophy board hung on a wall (backlog 2г item 16): an oval shield of dark varnished wood two cells wide, two
## voxels thick against the wall (north, z 0), a lighter bevel round its face and a brass plate low in its middle;
## the trophy fish is mounted on it in the game (TrophyBoard, src/client/view/models/trophy_board.gd).
static func trophy_board() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.44, 0.26, 0.14)
	var rim := Color(0.6, 0.39, 0.2)
	var brass := Color(0.86, 0.68, 0.3)
	for y in range(2, 12):
		var cut := 2 if y == 2 or y == 11 else 1 if y == 3 or y == 10 else 0
		for x in range(cut, 16 - cut):
			var edge := x == cut or x == 15 - cut or y == 2 or y == 11 \
				or (y == 3 or y == 10) and (x <= 1 or x >= 14)
			m.set_voxel(Vector3i(x, y, 0), wood * 0.8)
			m.set_voxel(Vector3i(x, y, 1), rim if edge else wood * (1.06 if (x * 5 + y * 3) % 7 == 0 else 1.0))
	for x in range(5, 11):
		m.set_voxel(Vector3i(x, 3, 2), brass * (1.12 if x == 5 else 1.0))
	return m


## A signpost on one cell: a pole a cell and a half high in the middle with a board
## shaped as an arrow pointing east (to the right seen from the south, its front), a
## tip of two steps.
static func signpost() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.72, 0.55, 0.34)
	var dark := Color(0.42, 0.29, 0.17)
	for y in 12:
		for x in [3, 4]:
			for z in [3, 4]:
				m.set_voxel(Vector3i(x, y, z), dark if (x + z) % 2 == 0 else dark * 1.15)
	for y in range(7, 11):
		for x in range(0, 6):
			var rim := y == 7 or y == 10 or x == 0
			m.set_voxel(Vector3i(x, y, 5), dark * 1.2 if rim else wood)
	# The arrow's tip: the board's two middle rows a voxel on, then one.
	for y in [8, 9]:
		m.set_voxel(Vector3i(6, y, 5), dark * 1.2)
	for y in [7, 10]:
		m.set_voxel(Vector3i(5, y, 5), dark * 1.2)
	m.set_voxel(Vector3i(7, 8, 5), dark * 1.2)
	m.set_voxel(Vector3i(7, 9, 5), dark * 1.2)
	m.set_voxel(Vector3i(6, 8, 5), wood)
	m.set_voxel(Vector3i(6, 9, 5), wood)
	return m


## A cross where someone died (Placed.put_grave) on one cell: weathered grey wood, a post
## a cell and a half high in the middle with a crossbar near its top, facing south, on a
## low mound of earth with a few stones.
static func grave_cross() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.56, 0.5, 0.43)
	var dark := Color(0.36, 0.31, 0.26)
	var earth := Color(0.38, 0.29, 0.2)
	var stone := Color(0.55, 0.56, 0.56)
	for z in range(1, 7):
		for x in range(2, 6):
			m.set_voxel(Vector3i(x, 0, z), earth * (0.9 if (x + z) % 3 == 0 else 1.0))
	for p: Vector3i in [Vector3i(1, 0, 2), Vector3i(6, 0, 5), Vector3i(2, 0, 6), Vector3i(5, 0, 1)]:
		m.set_voxel(p, stone * (0.9 if p.x % 2 == 0 else 1.05))
	for y in range(1, 12):
		for x in [3, 4]:
			m.set_voxel(Vector3i(x, y, 4), wood * (1.08 if x == 3 else 0.95))
			m.set_voxel(Vector3i(x, y, 3), dark)
	for x in range(1, 7):
		if x == 3 or x == 4:
			continue
		for y in [8, 9]:
			m.set_voxel(Vector3i(x, y, 4), wood * (1.08 if y == 9 else 0.92))
			m.set_voxel(Vector3i(x, y, 3), dark)
	return m


## The marks the world sets where someone died (Placed.put_grave), by the item's `model`: the
## wooden cross (`grave`), the stone cross, the headstone, the cairn; the wooden cross for
## another name.
## Each is closed by a thin dark outline, as their icons are (user 2026-12-01; the wooden
## cross's hand-painted file was given the same once, by grave_outline over it).
static func grave(model: String) -> VoxelModel:
	match model:
		"grave_stone_cross":
			return grave_outline(grave_stone_cross())
		"grave_headstone":
			return grave_outline(grave_headstone())
		"grave_cairn":
			return grave_outline(grave_cairn())
	return grave_outline(grave_cross())


## How dark a grave's outline is against its own colour.
const GRAVE_OUTLINE := 0.45


## Model `m` closed by a dark outline a voxel thick as seen from the front, as an icon is:
## beside every voxel above the ground's layer whose neighbour across, above or below in
## the front view (x, y) is empty in every row, a voxel of its colour times GRAVE_OUTLINE
## there, at its depth (within the cell's 8 voxels across, above the ground's layer).
static func grave_outline(m: VoxelModel) -> VoxelModel:
	var front := {}
	for p: Vector3i in m.voxels:
		front[Vector2i(p.x, p.y)] = true
	var add := {}
	for p: Vector3i in m.voxels:
		if p.y == 0:
			continue
		var c: Color = m.voxels[p]
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := Vector2i(p.x, p.y) + d
			if q.x < 0 or q.x > 7 or q.y < 1 or front.has(q):
				continue
			add[Vector3i(q.x, q.y, p.z)] = Color(c.r * GRAVE_OUTLINE, c.g * GRAVE_OUTLINE, c.b * GRAVE_OUTLINE, c.a)
	for p: Vector3i in add:
		m.set_voxel(p, add[p])
	return m


## The grey of a grave's stones, a little different voxel by voxel (`p`), lighter at
## `lift` and with a voxel of moss now and then where `moss` is true.
static func _grave_stone(p: Vector3i, lift := 1.0, moss := false) -> Color:
	var stone := Color(0.47, 0.47, 0.46)
	var h := (p.x * 7 + p.y * 13 + p.z * 5) % 11
	if moss and h == 3:
		return Color(0.42, 0.5, 0.3)
	return stone * lift * (0.92 if h % 3 == 0 else (1.05 if h % 3 == 1 else 1.0))


## A stone cross on one cell, facing south: a two-step plinth, a square shaft a cell and a
## quarter high, thick arms near its top, a little moss low down.
static func grave_stone_cross() -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(1, 7):
		for x in range(1, 7):
			m.set_voxel(Vector3i(x, 0, z), _grave_stone(Vector3i(x, 0, z), 0.85, true))
	for z in range(2, 6):
		for x in range(2, 6):
			m.set_voxel(Vector3i(x, 1, z), _grave_stone(Vector3i(x, 1, z), 0.95, true))
	for y in range(2, 11):
		for z in [3, 4]:
			for x in [3, 4]:
				var p := Vector3i(x, y, z)
				m.set_voxel(p, _grave_stone(p, 1.08 if z == 4 else 0.9, y < 4))
	for x in [1, 2, 5, 6]:
		for y in [7, 8]:
			for z in [3, 4]:
				var p := Vector3i(x, y, z)
				m.set_voxel(p, _grave_stone(p, (1.12 if y == 8 else 1.0) * (1.0 if z == 4 else 0.85)))
	return m


## A headstone on one cell, facing south: a rounded slab two voxels thick at the back of
## the cell with a cross cut into its face, a low mound of earth before it.
static func grave_headstone() -> VoxelModel:
	var m := VoxelModel.new()
	var earth := Color(0.38, 0.29, 0.2)
	var cut := Color(0.24, 0.24, 0.26)
	for z in range(4, 8):
		for x in range(2, 6):
			m.set_voxel(Vector3i(x, 0, z), earth * (0.9 if (x + z) % 3 == 0 else 1.0))
	for y in range(0, 10):
		for x in range(1, 7):
			# The top rounded: the corners cut away on the last row.
			if y == 9 and (x == 1 or x == 6):
				continue
			for z in [2, 3]:
				var p := Vector3i(x, y, z)
				m.set_voxel(p, _grave_stone(p, (1.08 if z == 3 else 0.88) * (1.06 if y >= 8 else 1.0), y < 2))
	# The cross cut into the face.
	for y in range(3, 8):
		m.set_voxel(Vector3i(3, y, 3), cut)
		m.set_voxel(Vector3i(4, y, 3), cut)
	m.set_voxel(Vector3i(2, 6, 3), cut)
	m.set_voxel(Vector3i(5, 6, 3), cut)
	return m


## A cairn on one cell: a heap of stones of a few greys and browns, wide at the foot,
## each stone two voxels square, a long flat one on top.
static func grave_cairn() -> VoxelModel:
	var m := VoxelModel.new()
	var greys := [Color(0.5, 0.5, 0.48), Color(0.41, 0.41, 0.41), Color(0.52, 0.47, 0.41), Color(0.37, 0.36, 0.35),
			Color(0.46, 0.44, 0.4)]
	# Each layer: [height, the first and last voxel across both ways, the offset of its stones].
	var layers := [[0, 0, 7, 0], [1, 1, 6, 1], [2, 1, 6, 0], [3, 2, 5, 1], [4, 2, 5, 0], [5, 3, 4, 1]]
	for l: Array in layers:
		var y: int = l[0]
		var lo: int = l[1]
		var hi: int = l[2]
		var off: int = l[3]
		for z in range(lo, hi + 1):
			for x in range(lo, hi + 1):
				# The corners of the lowest layers left out: a round heap.
				if y < 2 and (x == lo or x == hi) and (z == lo or z == hi):
					continue
				var i := ((x + off) / 2 * 3 + (z + off) / 2 * 7 + y * 2) % greys.size()
				var edge := (x + off) % 2 == 0 and (z + off) % 2 == 0
				var grey: Color = greys[i]
				m.set_voxel(Vector3i(x, y, z), grey * (0.9 if edge else 1.0) * (1.0 + y * 0.03))
	for x in range(2, 6):
		m.set_voxel(Vector3i(x, 6, 4), Color(0.5, 0.49, 0.47) * (1.05 if x % 2 == 0 else 1.0))
		m.set_voxel(Vector3i(x, 6, 3), Color(0.5, 0.49, 0.47) * 0.95)
	return m


## A board hung on a wall: against the back (north) of its cell, a plank frame round a
## pale board with three notes pinned on it, from a voxel over the floor to the top.
static func notice_board() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.62, 0.45, 0.27)
	var dark := Color(0.4, 0.27, 0.15)
	var board := Color(0.78, 0.66, 0.46)
	var paper := Color(0.92, 0.9, 0.82)
	for y in range(1, 8):
		for x in 8:
			var frame := x == 0 or x == 7 or y == 1 or y == 7
			m.set_voxel(Vector3i(x, y, 0), dark)
			m.set_voxel(Vector3i(x, y, 1), wood * (1.1 if y == 7 else 1.0) if frame else board)
	for p: Vector2i in [Vector2i(1, 5), Vector2i(2, 5), Vector2i(1, 4), Vector2i(2, 4), Vector2i(4, 6), Vector2i(5, 6),
			Vector2i(4, 5), Vector2i(5, 5), Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2)]:
		m.set_voxel(Vector3i(p.x, p.y, 2), paper * (0.94 if p.y % 2 == 0 else 1.0))
	m.set_voxel(Vector3i(1, 5, 2), Color(0.75, 0.22, 0.2))
	m.set_voxel(Vector3i(4, 6, 2), Color(0.25, 0.4, 0.7))
	m.set_voxel(Vector3i(4, 3, 2), Color(0.75, 0.22, 0.2))
	return m


## A canvas hung on a wall (item `id`, Picture.size_of points at Picture.bottom_of): the bare
## linen a voxel thick against the back (north) of its cells; the frame round it and the picture
## are put on in the game (PaintingModel). A canvas that lies (Picture.lies, a woven rug) is the
## linen flat on the floor of its cells; a mosaic tile is its mortar.
static func canvas(id: String) -> VoxelModel:
	var m := VoxelModel.new()
	var size := Picture.size_of(id)
	var at := Picture.bottom_of(id)
	if Picture.lies(id):
		# A woven rug (backlog 2г item 25): flat on the floor, a voxel thick.
		for z in size.y:
			for x in size.x:
				m.set_voxel(Vector3i(x, 0, z), Picture.MORTAR[1] if Picture.is_mosaic(id) else CANVAS)
		return m
	for y in size.y:
		for x in size.x:
			m.set_voxel(Vector3i(x, at + y, 0), CANVAS)
	return m


## The colour of bare linen on a canvas (PaintingModel.BARE draws it the same).
const CANVAS := Color(0.86, 0.82, 0.72)


## A wooden bed on two by two cells, the head to the west: a plank frame with a high
## headboard, a pale canvas mattress, a pillow and a blanket over the foot half; low
## enough at the sides to lie down on.
static func wooden_bed() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.43, 0.26)
	var dark := Color(0.4, 0.27, 0.15)
	var canvas := Color(0.86, 0.82, 0.7)
	var blanket := Color(0.62, 0.25, 0.2)
	for z in range(2, 14):
		for x in range(0, 16):
			var edge := x == 0 or x == 15 or z == 2 or z == 13
			m.set_voxel(Vector3i(x, 0, z), dark if edge else wood * 0.8)
			m.set_voxel(Vector3i(x, 1, z), wood if edge else canvas * 0.92)
			if not edge:
				var top := canvas
				if x >= 8:
					top = blanket * (0.85 if z == 3 or z == 12 else (1.08 if (x + z) % 5 == 0 else 1.0))
				m.set_voxel(Vector3i(x, 2, z), top)
	for z in range(4, 12):
		for x in range(2, 5):
			m.set_voxel(Vector3i(x, 3, z), canvas * (1.08 if (x + z) % 3 else 1.0))
	for z in range(2, 14):
		for y in range(2, 6):
			m.set_voxel(Vector3i(0, y, z), wood * (1.1 if y == 5 else (0.9 if z % 3 == 0 else 1.0)))
	return m


## A cupboard on one cell, two cells tall: a plank case with two doors on its front
## (south), a dark gap between them, two knobs, a cornice on top.
static func cupboard() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.58, 0.41, 0.25)
	var dark := Color(0.36, 0.24, 0.14)
	for y in 15:
		for z in range(1, 7):
			for x in range(0, 8):
				var c := wood * 0.85
				if z == 6:
					c = wood * (0.92 if y % 5 == 4 else 1.0)
					if x == 0 or x == 7 or y == 0 or y == 14:
						c = dark
					elif x == 3 or x == 4:
						c = dark * 1.2 if x == 3 else wood * 0.95
				m.set_voxel(Vector3i(x, y, z), c)
	for x in range(0, 8):
		for z in range(0, 8):
			m.set_voxel(Vector3i(x, 15, z), wood * 1.12 if z >= 1 else dark)
	m.set_voxel(Vector3i(2, 7, 7), Color(0.25, 0.22, 0.2))
	m.set_voxel(Vector3i(5, 7, 7), Color(0.25, 0.22, 0.2))
	return m


## A wide cupboard on two cells, two cells tall: a plank case with four doors on its
## front (south), two above a shelf and two below it, dark gaps between them, a knob on
## each by the middle, a cornice on top.
static func wide_cupboard() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.58, 0.41, 0.25)
	var dark := Color(0.36, 0.24, 0.14)
	var knob := Color(0.25, 0.22, 0.2)
	for y in 15:
		for z in range(1, 7):
			for x in 16:
				var c := wood * 0.85
				if z == 6:
					c = wood * (0.92 if y % 5 == 4 else 1.0)
					if x == 0 or x == 15 or y == 0 or y == 14 or y == 7:
						c = dark
					elif x == 7 or x == 8 or x == 3 or x == 12:
						c = dark * 1.2 if x == 7 or x == 3 else wood * 0.95
				m.set_voxel(Vector3i(x, y, z), c)
	for x in 16:
		for z in 8:
			m.set_voxel(Vector3i(x, 15, z), wood * 1.12 if z >= 1 else dark)
	for x in [2, 5, 10, 13]:
		m.set_voxel(Vector3i(x, 4, 7), knob)
		m.set_voxel(Vector3i(x, 10, 7), knob)
	return m


## A fireplace on two cells, a cell tall and deep: a hearth of brick walls on the west, the
## east and the back (north), a mantel shelf of stone over its mouth, a floor of dark
## stone with two logs on it; Effects draws its flames (Placed.is_hearth).
static func fireplace() -> VoxelModel:
	var m := VoxelModel.new()
	var brick := Color(0.66, 0.33, 0.24)
	var mortar := Color(0.74, 0.68, 0.6)
	var stone := Color(0.6, 0.6, 0.62)
	var soot := Color(0.16, 0.13, 0.12)
	var log_color := Color(0.4, 0.27, 0.17)
	for y in 8:
		for z in 8:
			for x in 16:
				var mouth := x >= 3 and x <= 12 and z >= 2 and y <= 5
				if mouth and y > 0:
					continue
				var c := brick * (0.9 if (x + z) % 3 == 0 else 1.0)
				# Courses of brick, the joints staggered a course to a course.
				if y % 2 == 1 or (x + (y / 2) * 2) % 4 == 0 and z == 7:
					c = mortar if z == 7 or x == 0 or x == 15 else brick * 0.85
				if y >= 6:
					c = stone * (1.1 if y == 7 and z == 7 else (0.9 if x % 4 == 0 else 1.0))
				if mouth:
					c = soot * (1.3 if (x + z) % 2 == 0 else 1.0)
				elif x >= 3 and x <= 12 and z == 1 and y <= 5:
					c = soot
				m.set_voxel(Vector3i(x, y, z), c)
	for x in range(4, 12):
		m.set_voxel(Vector3i(x, 1, 4), log_color * (0.8 if x % 3 == 0 else 1.0))
		m.set_voxel(Vector3i(x, 1, 5), log_color * 0.9)
	for x in range(5, 11):
		m.set_voxel(Vector3i(x, 2, 4), log_color * (1.1 if x % 2 == 0 else 0.95))
	return m


## A barrel on one cell: round staves, wider in the middle, two dark hoops, a lid of
## planks on top.
static func barrel() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.42, 0.24)
	var hoop := Color(0.3, 0.26, 0.22)
	for y in 7:
		var r := 3.4 if y >= 2 and y <= 4 else 3.0
		for z in 8:
			for x in 8:
				var d := Vector2(x + 0.5 - 4.0, z + 0.5 - 4.0).length()
				if d > r:
					continue
				var c := wood * (0.86 if (x + z * 3) % 4 == 0 else 1.0)
				if y == 1 or y == 5:
					c = hoop
				if y == 6:
					c = wood * (1.12 if x % 3 != 0 else 0.9)
				m.set_voxel(Vector3i(x, y, z), c)
	return m


## A trap on one cell: a cage of peeled sticks on a frame of darker poles, its door at the
## front (south) raised on a trigger, a carrot inside for bait.
static func trap() -> VoxelModel:
	var m := VoxelModel.new()
	var pole := Color(0.4, 0.28, 0.17)
	var stick := Color(0.66, 0.52, 0.33)
	for y in 5:
		for z in range(1, 7):
			for x in range(1, 7):
				var edge_x := x == 1 or x == 6
				var edge_z := z == 1 or z == 6
				var corner := edge_x and edge_z
				if y == 0:
					# The floor: sticks across, a pole round the edge.
					m.set_voxel(Vector3i(x, y, z), pole if edge_x or edge_z else stick * (0.9 if x % 2 == 0 else 1.0))
				elif y == 4:
					# The roof: a pole round the edge, sticks across with gaps to see the bait.
					if edge_x or edge_z:
						m.set_voxel(Vector3i(x, y, z), pole)
					elif x % 2 == 1:
						m.set_voxel(Vector3i(x, y, z), stick)
				elif corner:
					m.set_voxel(Vector3i(x, y, z), pole)
				elif (edge_x and z % 2 == 1) or (z == 1 and x % 2 == 1):
					# The walls: a stick every other voxel, the front left open for the door.
					m.set_voxel(Vector3i(x, y, z), stick)
	# The door raised over the front opening, held up on its trigger stick.
	for x in range(2, 6):
		m.set_voxel(Vector3i(x, 5, 6), stick)
	m.set_voxel(Vector3i(3, 5, 5), pole)
	# The bait: a carrot lying inside.
	m.set_voxel(Vector3i(3, 1, 3), Color(0.92, 0.5, 0.16))
	m.set_voxel(Vector3i(4, 1, 3), Color(0.92, 0.5, 0.16))
	m.set_voxel(Vector3i(5, 1, 3), Color(0.35, 0.62, 0.25))
	return m


## A bird snare on one cell: a low pen of twigs stuck in the ground, open to the south, two
## forked stakes across its mouth holding a crossbar, a noose of pale cord hanging from the bar
## in the mouth, and red berries for bait lying inside behind it.
static func snare() -> VoxelModel:
	var m := VoxelModel.new()
	var pole := Color(0.4, 0.28, 0.17)
	var pole_lit := Color(0.52, 0.37, 0.22)
	var twig := Color(0.6, 0.47, 0.3)
	var twig_lit := Color(0.7, 0.56, 0.36)
	var cord := Color(0.86, 0.82, 0.7)
	var berry := Color(0.78, 0.13, 0.15)
	var berry_lit := Color(0.94, 0.3, 0.26)
	# The pen: twigs two or three high round the west, north and east, every other voxel.
	for z in range(1, 5):
		var h := 3 if z % 2 == 1 else 2
		for y in h:
			m.set_voxel(Vector3i(1, y, z), twig_lit)
			m.set_voxel(Vector3i(6, y, z), twig)
	for x in range(2, 6):
		for y in (3 if x % 2 == 0 else 2):
			m.set_voxel(Vector3i(x, y, 1), twig if x % 2 == 0 else twig_lit)
	# The stakes at the mouth, forked at the top, the crossbar laid in the forks.
	for y in 5:
		m.set_voxel(Vector3i(1, y, 5), pole_lit)
		m.set_voxel(Vector3i(6, y, 5), pole)
	m.set_voxel(Vector3i(0, 5, 5), pole_lit)
	m.set_voxel(Vector3i(7, 5, 5), pole)
	for x in range(1, 7):
		m.set_voxel(Vector3i(x, 5, 5), pole_lit if x < 4 else pole)
	# The noose hanging from the bar, a ring over the ground in the mouth.
	for p: Vector3i in [Vector3i(3, 4, 5), Vector3i(4, 4, 5), Vector3i(2, 3, 5), Vector3i(5, 3, 5),
			Vector3i(2, 2, 5), Vector3i(5, 2, 5), Vector3i(3, 1, 5), Vector3i(4, 1, 5)]:
		m.set_voxel(p, cord)
	# The bait inside behind the noose.
	for p: Vector3i in [Vector3i(3, 0, 3), Vector3i(4, 0, 3), Vector3i(3, 0, 2)]:
		m.set_voxel(p, berry)
	m.set_voxel(Vector3i(4, 0, 2), berry_lit)
	return m


## A fish trap on two by two cells drawn as pixel art in voxels, in flat tones lit from the west: a
## basket of willow rods woven round darker hoops, lying on the bottom along north and south, wide at
## its mouth to the south (a dark funnel going in) and narrowing to a tail tied off with cord to the
## north; its back rises out of shallow water, and a stake by its tail stands up over the water, the
## cord tied round it, to find it by.
static func fish_trap() -> VoxelModel:
	var m := VoxelModel.new()
	var rod := Color(0.74, 0.62, 0.4)
	var rod_lit := Color(0.86, 0.76, 0.52)
	var rod_shade := Color(0.56, 0.45, 0.28)
	var hoop := Color(0.4, 0.28, 0.16)
	var hoop_lit := Color(0.52, 0.37, 0.21)
	var inside := Color(0.22, 0.16, 0.1)
	var cord := Color(0.84, 0.8, 0.68)
	var stake := Color(0.36, 0.25, 0.15)
	var stake_lit := Color(0.5, 0.36, 0.21)
	# The basket: a ring of rods for each z, its radius from the tail (z 1) to the mouth (z 14).
	var mid := Vector2(7.5, 6.0)
	for z in range(1, 15):
		var r := 2.6 + (z - 1) * 0.22
		var is_hoop := z in [3, 7, 11, 14]
		for y in range(0, 12):
			for x in range(0, 16):
				var d := Vector2(x + 0.5 - mid.x, y + 0.5 - mid.y)
				var l := d.length()
				if l > r or l < r - 1.0:
					continue
				var c := rod
				if is_hoop:
					c = hoop_lit if d.x < 0.0 else hoop
				elif d.x < -1.0:
					c = rod_lit
				elif d.x > 1.0:
					c = rod_shade
				# The weave: rods a shade darker in a twill, shifted each course.
				if not is_hoop and (x + y + z) % 3 == 0:
					c = c * 0.86
				m.set_voxel(Vector3i(x, y, z), c)
	# The mouth: a funnel going in, dark inside, its lip a shade darker than the rods.
	for y in range(0, 12):
		for x in range(0, 16):
			var l := Vector2(x + 0.5 - mid.x, y + 0.5 - mid.y).length()
			if l < 3.6:
				m.voxels.erase(Vector3i(x, y, 14))
			if l < 3.6 and l >= 2.6:
				m.set_voxel(Vector3i(x, y, 13), rod_shade)
			elif l < 2.6:
				m.voxels.erase(Vector3i(x, y, 13))
				m.set_voxel(Vector3i(x, y, 12), inside)
	# The tail tied off with cord, a knot of rod ends.
	for y in range(5, 8):
		for x in range(6, 9):
			m.set_voxel(Vector3i(x, y, 0), cord if (x + y) % 2 == 0 else rod_shade)
	# The stake east of the tail, out over the water, the cord from the tail tied round it low and high.
	for y in range(0, 19):
		m.set_voxel(Vector3i(12, y, 1), stake_lit if y % 6 != 5 else stake)
		m.set_voxel(Vector3i(13, y, 1), stake)
		m.set_voxel(Vector3i(12, y, 2), stake)
	for x in range(9, 12):
		m.set_voxel(Vector3i(x, 6, 0), cord)
	for y in [6, 13, 14]:
		for p: Vector3i in [Vector3i(11, y, 1), Vector3i(12, y, 0), Vector3i(13, y, 0), Vector3i(14, y, 1), Vector3i(13, y, 2)]:
			m.set_voxel(p, cord if y != 13 else cord * 0.86)
	m.set_voxel(Vector3i(11, 12, 1), cord * 0.86)
	m.set_voxel(Vector3i(11, 11, 0), cord * 0.86)
	return m


## A crayfish trap on two by two cells drawn as pixel art in voxels, lit from the west: a drum of
## net (a cord mesh with holes) on three wooden hoops, lying on the bottom along north and south,
## a net funnel going in at each end to a dark mouth; in water a cell deep the top of its hoops
## rises out, and a cord from its middle hoop goes up to a red and white float, to find it by.
static func crayfish_trap() -> VoxelModel:
	var m := VoxelModel.new()
	var net := Color(0.42, 0.4, 0.3)
	var net_lit := Color(0.56, 0.53, 0.4)
	var net_shade := Color(0.3, 0.28, 0.21)
	var hoop := Color(0.3, 0.2, 0.11)
	var hoop_lit := Color(0.46, 0.31, 0.17)
	var inside := Color(0.16, 0.14, 0.1)
	var cord := Color(0.84, 0.8, 0.68)
	var red := Color(0.8, 0.22, 0.16)
	var white := Color(0.92, 0.9, 0.84)
	var mid := Vector2(8.0, 4.6)
	var r := 4.8
	for z in range(1, 15):
		var is_hoop := z in [1, 8, 14]
		for y in range(0, 10):
			for x in range(3, 13):
				var d := Vector2(x + 0.5 - mid.x, y + 0.5 - mid.y)
				var l := d.length()
				if l > r or l < r - 1.0:
					continue
				if is_hoop:
					m.set_voxel(Vector3i(x, y, z), hoop_lit if d.x < 0.0 else hoop)
				elif (x + y + z) % 2 == 0:
					m.set_voxel(Vector3i(x, y, z), net_lit if d.x < -1.0 else (net_shade if d.x > 1.0 else net))
	# The funnels: a ring of net a step inside each end hoop, closing in to a dark mouth.
	for z: int in [2, 13]:
		for y in range(0, 10):
			for x in range(3, 13):
				var l := Vector2(x + 0.5 - mid.x, y + 0.5 - mid.y).length()
				if l < r - 1.0 and l >= 1.6:
					m.set_voxel(Vector3i(x, y, z), net_shade)
				elif l < 1.6:
					m.set_voxel(Vector3i(x, y, z + (1 if z == 2 else -1)), inside)
	# The cord from the top of the middle hoop up to the float lying on the water.
	m.set_voxel(Vector3i(8, 10, 8), cord)
	for x in range(7, 10):
		for z in range(7, 10):
			if x == 8 or z == 8:
				m.set_voxel(Vector3i(x, 11, z), white if z == 8 and x == 8 else red)
	m.set_voxel(Vector3i(8, 12, 8), red)
	return m


## A workbench: a plank top on four legs, a log for a stool's worth of work on it.
static func workbench() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.62, 0.45, 0.27)
	var dark := Color(0.4, 0.27, 0.15)
	var stone := Color(0.5, 0.52, 0.54)
	for y in range(0, 7):
		for p in [Vector2i(2, 4), Vector2i(13, 4), Vector2i(2, 11), Vector2i(13, 11)]:
			m.set_voxel(Vector3i(p.x, y, p.y), dark)
	for z in range(3, 13):
		for x in range(1, 15):
			var c := wood if z % 3 != 0 else wood * 0.88
			m.set_voxel(Vector3i(x, 7, z), c)
			if x == 1 or x == 14 or z == 3 or z == 12:
				m.set_voxel(Vector3i(x, 6, z), dark)
	# A flint and a cut branch lying on top.
	for x in range(4, 7):
		m.set_voxel(Vector3i(x, 8, 6), stone)
	for x in range(8, 13):
		m.set_voxel(Vector3i(x, 8, 9), dark)
	return m


## A kiln: a squat dome of clay-daubed stone with a dark mouth to the south and a glow in it.
static func kiln() -> VoxelModel:
	var m := VoxelModel.new()
	var clay := Color(0.66, 0.42, 0.3)
	var stone := Color(0.52, 0.5, 0.48)
	var soot := Color(0.12, 0.1, 0.09)
	var glow := Color(0.95, 0.5, 0.18)
	for y in range(0, 12):
		var r := 6.5 - maxf(0.0, y - 5.0) * 0.75
		for z in range(1, 15):
			for x in range(1, 15):
				var d := Vector2(x - 7.5, z - 7.5).length()
				if d > r:
					continue
				var c := clay if (x * 7 + y * 3 + z * 5) % 4 != 0 else stone
				if y == 0 or (d > r - 1.2 and (x + y) % 5 == 0):
					c = stone
				m.set_voxel(Vector3i(x, y, z), c * (1.08 if y >= 9 else 1.0))
	for y in range(1, 5):
		for x in range(6, 10):
			m.set_voxel(Vector3i(x, y, 13), soot if y > 1 else glow, false, y <= 1)
			m.set_voxel(Vector3i(x, y, 14), soot if y > 1 else glow, false, y <= 1)
	for y in range(12, 14):
		for x in range(7, 9):
			for z in range(7, 9):
				m.set_voxel(Vector3i(x, y, z), soot)
	return m


## A forge: a waist-high brick hearth on a stone base, a bed of glowing coals in it, a
## short chimney at the back and a bellows' nozzle at the side.
static func forge() -> VoxelModel:
	var m := VoxelModel.new()
	var stone := Color(0.5, 0.49, 0.47)
	var brick := Color(0.72, 0.4, 0.3)
	var mortar := Color(0.82, 0.74, 0.62)
	var soot := Color(0.12, 0.1, 0.09)
	var glow := Color(0.98, 0.55, 0.16)
	var ember := Color(0.8, 0.22, 0.08)
	var wood := Color(0.45, 0.3, 0.17)
	# The stone base, a cell high.
	for y in range(0, 3):
		for z in range(1, 15):
			for x in range(1, 15):
				m.set_voxel(Vector3i(x, y, z), stone * (0.9 if (x + z + y) % 5 == 0 else 1.0))
	# The brick walls of the hearth, courses offset by a half brick, mortar between.
	for y in range(3, 8):
		for z in range(1, 15):
			for x in range(1, 15):
				var inside := x > 3 and x < 12 and z > 3 and z < 12
				if inside and y > 4:
					continue
				var seam := (y % 2 == 0) or ((x + (2 if y % 4 == 1 else 0)) % 4 == 0)
				m.set_voxel(Vector3i(x, y, z), mortar if seam else brick * (0.92 if (x * 3 + z) % 7 == 0 else 1.0))
	# The bed of coals: dark at the edge, glowing in the middle.
	for z in range(4, 12):
		for x in range(4, 12):
			var d := Vector2(x - 7.5, z - 7.5).length()
			m.set_voxel(Vector3i(x, 5, z), glow if d < 2.0 else (ember if d < 3.2 else soot), false, d < 3.2)
	# The chimney at the north, brick with a sooty mouth.
	for y in range(8, 15):
		for z in range(1, 5):
			for x in range(5, 11):
				if x > 6 and x < 9 and z > 1 and z < 4 and y > 8:
					m.set_voxel(Vector3i(x, y, z), soot if y > 12 else glow * 0.6, false, y <= 12)
				else:
					m.set_voxel(Vector3i(x, y, z), mortar if y % 2 == 0 and (x + z) % 4 == 0 else brick)
	# The bellows' nozzle and its wooden boards at the east side.
	for x in range(14, 16):
		m.set_voxel(Vector3i(x, 5, 7), soot)
		m.set_voxel(Vector3i(x, 5, 8), soot)
	for y in range(3, 7):
		for z in range(5, 11):
			m.set_voxel(Vector3i(15, y, z), wood * (0.85 if z % 2 == 0 else 1.0))
	return m


## A chest: a plank box with a rounded lid, iron bands over it and an iron lock plate
## with a keyhole on the front (to the south).
static func chest() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.4, 0.22)
	var seam := Color(0.36, 0.23, 0.12)
	var iron := Color(0.38, 0.38, 0.4)
	var rivet := Color(0.62, 0.62, 0.64)
	var brass := Color(0.86, 0.7, 0.32)
	# The body: planks lying along x, a dark seam between them every three voxels, each
	# plank its own shade so the wood reads as boards.
	for y in range(0, 7):
		for z in range(3, 13):
			for x in range(1, 15):
				var inside: bool = x > 1 and x < 14 and z > 3 and z < 12 and y > 0
				if inside:
					continue
				var c := wood * (0.92 + 0.08 * float((floori(y / 3.0) * 5 + 3) % 3))
				if y % 3 == 2:
					c = seam
				if (x * 7 + y * 13 + z * 3) % 11 == 0:
					c = c * 0.9
				m.set_voxel(Vector3i(x, y, z), c)
	# The lid: a half round over the box, planks along x again.
	for z in range(3, 13):
		var t := (z - 7.5) / 5.0
		var top := 7 + int(round(2.0 * sqrt(maxf(0.0, 1.0 - t * t))))
		for y in range(7, top + 1):
			for x in range(1, 15):
				var shell: bool = x == 1 or x == 14 or y == top or z == 3 or z == 12
				if not shell:
					continue
				var c := wood * (1.06 if (z + y) % 2 == 0 else 1.0)
				if (z - 3) % 3 == 0 and y == top:
					c = seam
				m.set_voxel(Vector3i(x, y, z), c)
	# Iron bands over the lid and down the front and the back, and on the corners.
	for x in [3, 12]:
		for z in range(3, 13):
			var t := (z - 7.5) / 5.0
			var top := 7 + int(round(2.0 * sqrt(maxf(0.0, 1.0 - t * t))))
			m.set_voxel(Vector3i(x, top, z), iron)
		for y in range(0, 10):
			for z in [3, 12]:
				if m.voxels.has(Vector3i(x, y, z)):
					m.set_voxel(Vector3i(x, y, z), rivet if y % 3 == 1 else iron)
	for y in range(0, 7):
		for c in [Vector3i(1, y, 3), Vector3i(14, y, 3), Vector3i(1, y, 12), Vector3i(14, y, 12)]:
			m.set_voxel(c, iron)
	# The lid's rim and the lock plate with its keyhole.
	for x in range(1, 15):
		m.set_voxel(Vector3i(x, 7, 12), iron if x % 4 != 2 else rivet)
	for y in range(4, 9):
		for x in range(6, 10):
			m.set_voxel(Vector3i(x, y, 13), brass)
	m.set_voxel(Vector3i(7, 5, 13), seam * 0.5)
	m.set_voxel(Vector3i(8, 5, 13), seam * 0.5)
	m.set_voxel(Vector3i(7, 6, 13), seam * 0.5)
	return m


## A box «для путников» (backlog 2о item 1), anyone may open it: not a chest but a plain crate
## of pale fresh planks, slats along x with dark gaps between them, darker corner posts, a
## diagonal brace across the front and the back, a flat lid of planks front to back with
## two battens, rope handles on the east and west sides and a traveller's mark painted on
## the lid in ochre (a staff over a path), no iron and no lock.
static func travel_box() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.78, 0.62, 0.4)
	var post := Color(0.56, 0.4, 0.24)
	var gap := Color(0.2, 0.13, 0.08)
	var rope := Color(0.74, 0.66, 0.46)
	var paint := Color(0.86, 0.36, 0.18)
	# The body: slats two voxels high with a dark voxel of gap over each, hollow but dark inside.
	for y in range(0, 8):
		for z in range(3, 13):
			for x in range(1, 15):
				var edge_x: bool = x == 1 or x == 14
				var edge_z: bool = z == 3 or z == 12
				if not (edge_x or edge_z or y == 0):
					m.set_voxel(Vector3i(x, y, z), gap)
					continue
				var c := wood * (0.94 + 0.06 * float((y / 3 + x / 5 + z / 5) % 2))
				if y % 3 == 2:
					c = gap
				if (x * 7 + y * 13 + z * 3) % 13 == 0:
					c = c * 0.92
				if edge_x and edge_z:
					c = post
				m.set_voxel(Vector3i(x, y, z), c)
	# The braces: a darker plank from a bottom corner to the other top corner, front and back.
	for x in range(2, 14):
		var y := clampi(int(round((x - 2) * 7.0 / 11.0)), 0, 7)
		for z in [3, 12]:
			m.set_voxel(Vector3i(x, y, z), post * 1.15)
	# The lid: planks front to back, a voxel of seam between them, two battens along x.
	for z in range(3, 13):
		for x in range(1, 15):
			var c := wood * (1.08 if (x / 3) % 2 == 0 else 1.0)
			if x % 3 == 0:
				c = wood * 0.8
			m.set_voxel(Vector3i(x, 8, z), c)
	for x in range(1, 15):
		for z in [4, 11]:
			m.set_voxel(Vector3i(x, 9, z), post * 1.1)
	# The mark on the lid between the battens: a staff leaning over a path of three steps.
	for p: Vector2i in [Vector2i(9, 5), Vector2i(8, 6), Vector2i(8, 7), Vector2i(7, 8), Vector2i(7, 9), Vector2i(10, 5),
			Vector2i(4, 9), Vector2i(5, 9), Vector2i(10, 9), Vector2i(11, 9)]:
		m.set_voxel(Vector3i(p.x, 8, p.y + 0), paint)
	# The rope handles: a loop on each side, out a voxel from the slats.
	for x in [0, 15]:
		for z in range(6, 10):
			m.set_voxel(Vector3i(x, 5, z), rope)
		for z in [6, 9]:
			m.set_voxel(Vector3i(x, 4, z), rope * 0.85)
	return m


## A cellar bin (backlog 2g item 8): a low box plastered with raw clay, grey and mottled,
## on a plank plinth with wooden corner posts and a rim, under a flat lid of planks running
## front to back with a wooden grip on top.
static func cellar_bin() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.56, 0.38, 0.22)
	var seam := Color(0.34, 0.22, 0.12)
	var clay := Color(0.6, 0.56, 0.47)
	for y in range(0, 7):
		for z in range(3, 13):
			for x in range(1, 15):
				if x > 1 and x < 14 and z > 3 and z < 12 and y > 0:
					continue
				var post: bool = (x == 1 or x == 14) and (z == 3 or z == 12)
				var c := clay * (0.9 + 0.1 * float((x * 5 + y * 3 + z * 7) % 3))
				if (x * 11 + y * 7 + z * 13) % 17 == 0:
					c = clay * 0.8
				if post or y == 0 or y == 6:
					c = wood * (0.9 if y == 0 else 1.0)
				m.set_voxel(Vector3i(x, y, z), c)
	# The lid, a voxel wider than the box all round, its planks front to back.
	for z in range(2, 14):
		for x in range(0, 16):
			var c := wood * (1.08 if (x / 3) % 2 == 0 else 1.0)
			if x % 3 == 2:
				c = seam
			m.set_voxel(Vector3i(x, 7, z), c)
	# The grip: a bar along x on two blocks.
	for x in range(5, 11):
		m.set_voxel(Vector3i(x, 9, 8), wood * 1.15)
	for x in [5, 10]:
		m.set_voxel(Vector3i(x, 8, 8), wood * 0.85)
	return m


## A greenhouse on four by four cells (backlog 2g item 21): panes of glass (VoxelModel.glass,
## mostly see-through in the game) in a frame of planks, walls two cells high on a low
## plank sill, a gable roof of glass with its ridge east to west, a doorway two cells wide
## in the middle of the front (south) wall, on whole cells: a body lines up with a gap of
## whole cells (Body's ASSIST), and a doorway astride two cells let nobody in. Only its frame up to the eaves is solid (Placed's
## GREENHOUSE_SOLID), so bodies walk in and the beds inside are farmed.
static func greenhouse() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.43, 0.27)
	var dark := Color(0.44, 0.3, 0.18)
	var pane := Color(0.58, 0.72, 0.74)
	var n := 32
	var eaves := 16
	var ridge := 9
	var mid := (n - 1) * 0.5
	var door := [8, 23]
	var door_top := 14
	# The roof's height over row z: the ridge in the middle, the eaves at the north and south edges.
	var roof := func(z: int) -> int:
		return eaves + clampi(roundi(ridge - absf(z - mid) * float(ridge) / mid), 0, ridge)
	# A pane's colour: pale, a glint along a diagonal now and then.
	var glass := func(a: int, b: int) -> Color:
		return pane * (1.22 if posmod(a - b, 11) == 0 else (1.08 if posmod(a - b, 11) == 1 else 1.0))
	# The walls: the sill of planks, posts at the corners and every cell, a rail halfway, glass between.
	for y in eaves:
		for k in n:
			for side in 4:
				var p := Vector3i(k, y, 0) if side == 0 else (Vector3i(k, y, n - 1) if side == 1 \
					else (Vector3i(0, y, k) if side == 2 else Vector3i(n - 1, y, k)))
				if side == 1 and k >= door[0] and k <= door[1] and y < door_top:
					continue
				var post: bool = k % 8 == 0 or k == n - 1 or (side == 1 and (k == door[0] - 1 or k == door[1] + 1))
				if y < 2 or y == eaves - 1 or y == 8 or post:
					m.set_voxel(p, dark if y == 0 else wood * (0.92 if post else 1.0))
				else:
					m.set_voxel(p, glass.call(k, y), false, false, true)
	# The lintel over the doorway.
	for x in range(door[0], door[1] + 1):
		m.set_voxel(Vector3i(x, door_top, n - 1), wood)
		m.set_voxel(Vector3i(x, door_top + 1, n - 1), wood)
	# The roof: glass on rafters every cell, the ridge beam and the eaves of planks.
	for z in n:
		var y0: int = roof.call(z)
		var y1: int = roof.call(z + 1) if z < mid else roof.call(z - 1)
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for x in n:
				var p := Vector3i(x, y, z)
				var top := (z == n / 2 - 1 or z == n / 2) and y >= eaves + ridge
				var frame := x % 8 == 0 or x == n - 1 or top or z == 0 or z == n - 1
				if frame:
					m.set_voxel(p, wood * (1.06 if top else 0.96))
				else:
					m.set_voxel(p, glass.call(x, z) * 1.04, false, false, true)
	# The gable ends east and west: glass under the roof, framed.
	for z in n:
		for y in range(eaves, roof.call(z)):
			for x in [0, n - 1]:
				if z % 8 == 0 or z == n - 1 or y == eaves:
					m.set_voxel(Vector3i(x, y, z), wood)
				else:
					m.set_voxel(Vector3i(x, y, z), glass.call(z, y), false, false, true)
	return m


## A log almost two cells long along x and thick (6 voxels across, rounded), its cut ends
## light with darker rings.
static func _log(bark := Color(0.27, 0.19, 0.13), wood := Color(0.6, 0.46, 0.3)) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-7, 7):
		for y in range(0, 6):
			for z in range(-3, 3):
				# Rounded: the corners of the cross-section are left out.
				var dy := absf(y - 2.5)
				var dz := absf(z + 0.5)
				if dy + dz > 3.5:
					continue
				var c := bark * (0.85 if (x * 3 + z + y) % 5 == 0 else 1.0) * (1.1 if y >= 4 else 1.0)
				if x == -7 or x == 6:
					# The cut: light heartwood, a darker ring, bark round it.
					var r := maxf(dy, dz)
					c = wood if r < 1.0 else (wood * 0.8 if r < 2.0 else wood * 0.9)
				m.set_voxel(Vector3i(x, y, z), c)
	return m


## A branch with three twigs, leaves at their ends.
## The colours of wild flowers' heads (a picked handful, a bouquet).
const FLOWER_HEADS := [Color(0.86, 0.3, 0.26), Color(0.95, 0.85, 0.32), Color(0.96, 0.95, 0.9), Color(0.6, 0.45, 0.82),
	Color(0.9, 0.5, 0.7)]


## A loose handful of picked wild flowers lying on the ground: a few green stems, heads of many colours.
static func _wild_flowers() -> VoxelModel:
	var m := VoxelModel.new()
	var stem := Color(0.32, 0.52, 0.24)
	for s: Array in [[Vector3i(-3, 0, 1), Vector3i(1, 0, 0)], [Vector3i(-2, 0, -2), Vector3i(1, 0, 1)],
			[Vector3i(-3, 0, 3), Vector3i(1, 0, -1)]]:
		var p: Vector3i = s[0]
		for i in 5:
			m.set_voxel(p + s[1] * i, stem * (0.9 if i % 2 == 0 else 1.0))
	var heads := [Vector3i(2, 1, 1), Vector3i(2, 1, 3), Vector3i(1, 1, -1), Vector3i(3, 0, 2), Vector3i(2, 0, -1)]
	for i in heads.size():
		m.set_voxel(heads[i], FLOWER_HEADS[i % FLOWER_HEADS.size()])
	return m


## A handful of weeds pulled from a bed (plants/weeds) lying on the ground: yellowish green stalks with
## leaves sticking out, two yellow heads at one end, the roots in a clod of earth at the other.
static func _weeds() -> VoxelModel:
	var m := VoxelModel.new()
	var stalk := Color(0.42, 0.55, 0.2)
	var leaf := Color(0.5, 0.64, 0.24)
	for s: Array in [[Vector3i(-2, 0, 0), Vector3i(1, 0, 0)], [Vector3i(-2, 0, 1), Vector3i(1, 0, 1)],
			[Vector3i(-2, 0, -1), Vector3i(1, 0, -1)]]:
		var p: Vector3i = s[0]
		for i in 5:
			m.set_voxel(p + s[1] * i, stalk * (0.9 if i % 2 == 0 else 1.0))
	for at: Vector3i in [Vector3i(0, 0, 2), Vector3i(1, 0, -2), Vector3i(-1, 1, 0), Vector3i(1, 1, 1), Vector3i(0, 0, -2)]:
		m.set_voxel(at, leaf * (0.85 if at.z > 0 else 1.0))
	m.set_voxel(Vector3i(3, 1, 0), Color(0.93, 0.79, 0.2))
	m.set_voxel(Vector3i(3, 0, 3), Color(0.98, 0.86, 0.3))
	var soil := Color(0.36, 0.25, 0.16)
	for at: Vector3i in [Vector3i(-3, 0, 0), Vector3i(-4, 0, 0), Vector3i(-3, 0, 1), Vector3i(-4, 0, -1), Vector3i(-3, 1, 0)]:
		m.set_voxel(at, soil * (0.85 if at.z > 0 else 1.0))
	return m


## A bouquet lying on its side: stems gathered and tied with a band of fibre, a round fan of heads of many
## colours among leaves at its top end (east).
static func _bouquet() -> VoxelModel:
	var m := VoxelModel.new()
	var stem := Color(0.3, 0.5, 0.22)
	var band := Color(0.72, 0.62, 0.36)
	for x in range(-6, 1):
		for z in range(-1, 1):
			m.set_voxel(Vector3i(x, 0, z), stem * (0.88 if z < 0 else 1.0))
	for z in range(-1, 1):
		m.set_voxel(Vector3i(-3, 0, z), band)
		m.set_voxel(Vector3i(-3, 1, z), band * 1.08)
	var leaf := Color(0.36, 0.58, 0.26)
	var i := 0
	for z in range(-4, 4):
		for x in range(1, 6):
			var d := Vector2(x - 2.5, z + 0.5).length()
			if d > 3.2:
				continue
			var y := 1 if d < 1.8 else 0
			if (x * 3 + z * 5) % 4 == 0:
				m.set_voxel(Vector3i(x, y, z), leaf * (0.85 if z > 0 else 1.0), true)
			else:
				m.set_voxel(Vector3i(x, y, z), FLOWER_HEADS[i % FLOWER_HEADS.size()] * (0.88 if z > 1 else 1.0))
				i += 1
	return m


static func _branch() -> VoxelModel:
	var m := VoxelModel.new()
	var twig := Color(0.3, 0.21, 0.14)
	var leaf := Color(0.3, 0.45, 0.22)
	for x in range(-7, 8):
		m.set_voxel(Vector3i(x, 0, 0), twig)
		if x < -3:
			m.set_voxel(Vector3i(x, 0, 1), twig)
	for i in 4:
		m.set_voxel(Vector3i(-2 + i, 0, -1 - i), twig)
		m.set_voxel(Vector3i(1 + i, 0, 1 + i), twig)
		m.set_voxel(Vector3i(4 + i, 0, -1 - i / 2), twig)
	for p in [Vector3i(7, 0, 0), Vector3i(1, 0, -4), Vector3i(4, 0, 4), Vector3i(7, 0, -2)]:
		for d in [Vector3i(0, 1, 0), Vector3i(1, 1, 0), Vector3i(0, 1, 1), Vector3i(-1, 0, 0), Vector3i(0, 0, -1)]:
			m.set_voxel(p + d, leaf, true)
	return m


static func _acorn() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 2:
		for z in 2:
			m.set_voxel(Vector3i(x - 1, 0, z - 1), Color(0.62, 0.45, 0.22))
			m.set_voxel(Vector3i(x - 1, 1, z - 1), Color(0.42, 0.32, 0.2))
	return m


static func _cone() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-1, 3):
		for z in 2:
			var c := Color(0.45, 0.3, 0.18) * (0.8 if (x + z) % 2 == 0 else 1.0)
			m.set_voxel(Vector3i(x, 0, z - 1), c)
			if x >= 0 and x <= 1:
				m.set_voxel(Vector3i(x, 1, z - 1), c * 1.1)
	return m


## A tree's seed lying on the ground (the trees' bundles, `tree` items): cones, catkins and pods along x, a maple's
## two wings, fluff, small nuts and fruit in a heap.
static func _tree_seed(model: String) -> VoxelModel:
	var m := VoxelModel.new()
	match model:
		"pine_cone", "fir_cone", "larch_cone":
			var c: Color = {"pine_cone": Color(0.55, 0.4, 0.27), "fir_cone": Color(0.42, 0.3, 0.5),
				"larch_cone": Color(0.55, 0.36, 0.26)}[model]
			var long := 2 if model == "larch_cone" else 3
			for x in range(-1, long - 1):
				for z in 2:
					var k := c * (0.8 if (x + z) % 2 == 0 else 1.0)
					m.set_voxel(Vector3i(x, 0, z - 1), k)
					m.set_voxel(Vector3i(x, 1, z - 1), k * 1.1)
		"birch_catkin", "willow_catkin":
			var c := Color(0.66, 0.58, 0.32) if model == "birch_catkin" else Color(0.86, 0.86, 0.84)
			for x in range(-2, 2):
				m.set_voxel(Vector3i(x, 0, 0), c * (0.85 if x % 2 == 0 else 1.0))
			m.set_voxel(Vector3i(2, 0, 0), Color(0.36, 0.24, 0.16))
		"acacia_pod", "mangrove_propagule":
			var c := Color(0.6, 0.38, 0.22) if model == "acacia_pod" else Color(0.38, 0.56, 0.26)
			for x in range(-3, 3):
				m.set_voxel(Vector3i(x, 0, x / 3), c * (0.9 if x % 2 == 0 else 1.0))
			if model == "mangrove_propagule":
				m.set_voxel(Vector3i(3, 0, 1), Color(0.4, 0.27, 0.18))
		"maple_samara", "red_samara":
			var wing := Color(0.72, 0.74, 0.42) if model == "maple_samara" else Color(0.78, 0.36, 0.3)
			m.set_voxel(Vector3i(0, 0, 0), Color(0.58, 0.4, 0.22))
			for i in range(1, 3):
				m.set_voxel(Vector3i(-i, 0, -i), wing)
				m.set_voxel(Vector3i(i, 0, -i), wing)
		"poplar_fluff":
			for p: Vector3i in [Vector3i(0, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(1, 0, 0)]:
				m.set_voxel(p, Color(0.94, 0.94, 0.92))
		"sprouted_coconut":
			for x in range(-1, 2):
				for z in range(-1, 2):
					m.set_voxel(Vector3i(x, 0, z), Color(0.46, 0.31, 0.2) * (0.85 if (x + z) % 2 == 0 else 1.0))
					if absi(x) + absi(z) <= 1:
						m.set_voxel(Vector3i(x, 1, z), Color(0.5, 0.34, 0.22))
			m.set_voxel(Vector3i(0, 2, 0), Color(0.36, 0.6, 0.26))
			m.set_voxel(Vector3i(1, 3, 0), Color(0.42, 0.68, 0.3))
		"ceiba_pod":
			for x in range(-1, 2):
				m.set_voxel(Vector3i(x, 0, 0), Color(0.42, 0.6, 0.28))
				m.set_voxel(Vector3i(x, 0, -1), Color(0.42, 0.6, 0.28) * 0.85)
			m.set_voxel(Vector3i(0, 1, 0), Color(0.95, 0.95, 0.93))
			m.set_voxel(Vector3i(1, 1, 0), Color(0.95, 0.95, 0.93))
		_:
			# A few small round nuts or fruit in a heap.
			var c: Color = {"linden_nut": Color(0.6, 0.44, 0.26), "fan_palm_fruit": Color(0.86, 0.5, 0.25),
				"bird_cherry": Color(0.24, 0.16, 0.3),
				"apple_seeds": Color(0.42, 0.26, 0.14), "cherry_pit": Color(0.86, 0.78, 0.62),
				"rowan_seeds": Color(0.72, 0.42, 0.22), "pear_seeds": Color(0.3, 0.18, 0.1),
				"plum_pit": Color(0.62, 0.44, 0.3), "lemon_seeds": Color(0.9, 0.84, 0.62)}.get(model, Color(0.5, 0.4, 0.3))
			for p: Vector3i in [Vector3i(0, 0, 0), Vector3i(-1, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 0, -1)]:
				m.set_voxel(p, c * (0.85 if p.z != 0 else 1.0))
	return m


## A tool lying flat: a wooden handle along x and a head of `head` colour in `cells`
## (voxels about its far end).
## The colour of the head of a tool by its model name: stone, wooden or copper.
static func _head(model: String) -> Color:
	if model.begins_with("wooden_"):
		return Color(0.55, 0.4, 0.24)
	if model.begins_with("bronze_"):
		return BRONZE
	if model.begins_with("iron_"):
		return IRON
	if model.begins_with("steel_"):
		return STEEL
	return COPPER if model.begins_with("copper_") else Color(0.42, 0.44, 0.46)


## Black glass out of a volcano, and its edges in the light.
const OBSIDIAN := Color(0.13, 0.12, 0.19)
const OBSIDIAN_EDGE := Color(0.42, 0.4, 0.6)


## A lump of obsidian standing on its broken side: three smooth faces going to a slanting ridge, its edges lit.
static func _obsidian() -> VoxelModel:
	var m := VoxelModel.new()
	# How high it stands by column (z down, x across).
	var rows := ["01210", "13431", "24542", "13321", "01110"]
	for z in rows.size():
		for x in rows[z].length():
			var high := int(rows[z][x])
			for y in high:
				var top := y == high - 1
				var c := OBSIDIAN
				if top and (x + z * 2) % 5 == 2:
					c = OBSIDIAN_EDGE
				elif top and x < 3:
					c = OBSIDIAN.lerp(OBSIDIAN_EDGE, 0.45)
				elif (x + y) % 3 == 0:
					c = OBSIDIAN * 1.35
				m.set_voxel(Vector3i(x - 2, y, z - 2), c)
	return m


## A whetstone lying flat: a slab of sandstone along x, two voxels thick, its top hollowed and paler along the
## middle, where the blades are drawn.
static func _whetstone() -> VoxelModel:
	var m := VoxelModel.new()
	var sand := Color(0.66, 0.59, 0.48)
	for x in range(-4, 4):
		for z in range(-1, 2):
			m.set_voxel(Vector3i(x, 0, z), sand * (0.86 if (x + z) % 3 == 0 else 0.92))
			if z != 0 or x == -4 or x == 3:
				m.set_voxel(Vector3i(x, 1, z), sand * (1.12 if (x * 2 + z) % 5 == 0 else 1.04))
	for x in range(-3, 3):
		m.set_voxel(Vector3i(x, 0, 0), sand * 1.25)
	return m


## A wooden sword edged with obsidian lying flat: a broad flat club of wood along x, flakes of black glass set along
## both its edges with a gap between them, a grip wound with cord.
static func _obsidian_sword() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.52, 0.36, 0.22)
	for x in range(-3, 9):
		for z in 2:
			m.set_voxel(Vector3i(x, 0, z), wood * (1.1 if (x + z) % 3 == 0 else 1.0))
		if posmod(x, 4) != 0:
			m.set_voxel(Vector3i(x, 0, -1), OBSIDIAN_EDGE if posmod(x, 4) == 2 else OBSIDIAN)
			m.set_voxel(Vector3i(x, 0, 2), OBSIDIAN)
	for x in range(-7, -3):
		m.set_voxel(Vector3i(x, 0, 0), Color(0.72, 0.6, 0.4) if x % 2 == 0 else Color(0.42, 0.3, 0.18))
		m.set_voxel(Vector3i(x, 0, 1), Color(0.62, 0.5, 0.32) if x % 2 == 0 else Color(0.36, 0.25, 0.15))
	return m


## A knife lying flat: a short blade of `blade` along x, a dark wooden grip.
static func _knife(blade: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(0, 5):
		m.set_voxel(Vector3i(x, 0, 0), blade * (1.15 if x % 2 == 0 else 1.0))
		if x < 3:
			m.set_voxel(Vector3i(x, 0, 1), blade * 0.85)
	for x in range(-4, 0):
		m.set_voxel(Vector3i(x, 0, 0), Color(0.3, 0.2, 0.12))
		m.set_voxel(Vector3i(x, 0, 1), Color(0.36, 0.24, 0.14))
	return m


## A spear lying flat: a long shaft along x, a head of `tip` at the east end.
static func _spear(tip: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-10, 7):
		m.set_voxel(Vector3i(x, 0, 0), Color(0.5, 0.35, 0.2) * (0.9 if x % 3 == 0 else 1.0))
	for x in range(7, 10):
		m.set_voxel(Vector3i(x, 0, 0), tip * (1.15 if x == 8 else 1.0))
	m.set_voxel(Vector3i(7, 0, -1), tip)
	m.set_voxel(Vector3i(7, 0, 1), tip)
	m.set_voxel(Vector3i(6, 0, 0), Color(0.8, 0.74, 0.6))
	return m


## A cast net lying in a heap (tools/fishing_net): `wide` voxels from its middle, folds of `cord` and
## `dark` in the middle, its rim with the pebbles round them.
static func fishing_net(wide: int, cord: Color, dark: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-wide, wide + 1):
		for z in range(-wide, wide + 1):
			var r := Vector2(x, z).length()
			if r > wide + 0.2:
				continue
			if r > wide - 0.7:
				m.set_voxel(Vector3i(x, 0, z), Color(0.6, 0.6, 0.64) if (x * 5 + z * 3) % 4 == 0 else dark)
			elif (x + z) % 3 == 0 or (x - z) % 3 == 0:
				m.set_voxel(Vector3i(x, 0, z), cord)
			var high := int(0.5 * wide - r * 0.9 + 0.7 * sin(x * 2.1 + z * 1.3))
			for y in range(1, high + 1):
				m.set_voxel(Vector3i(x, y, z), cord if (x + z + y) % 2 == 0 else dark)
	return m


## A fish spear lying flat: a long shaft along x, three points of `tip` side by side at the east end, tied with cord.
static func _leister(tip: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-10, 5):
		m.set_voxel(Vector3i(x, 0, 0), Color(0.5, 0.35, 0.2) * (0.9 if x % 3 == 0 else 1.0))
	for z in range(-2, 3):
		m.set_voxel(Vector3i(5, 0, z), tip * 0.8 if z != 0 else Color(0.66, 0.52, 0.28))
	for z: int in [-2, 0, 2]:
		for x in range(6, 10):
			m.set_voxel(Vector3i(x, 0, z), tip * (0.86 if x == 6 else 1.0))
	m.set_voxel(Vector3i(10, 0, 0), tip * 1.1)
	return m


## A sling lying: two cords of `cord` and the pouch of `pouch` between them.
static func _sling(pouch: Color, cord: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-6, 7):
		m.set_voxel(Vector3i(x, 0, 1 if x < 0 else -1), cord * (0.9 if x % 2 == 0 else 1.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			m.set_voxel(Vector3i(x, 0, z), pouch)
	return m


## A few round pebbles.
static func _pebbles() -> VoxelModel:
	var m := VoxelModel.new()
	var grey := Color(0.6, 0.6, 0.58)
	for o in [Vector3i(-2, 0, -1), Vector3i(1, 0, 0), Vector3i(-1, 0, 2), Vector3i(2, 0, -2)]:
		m.set_voxel(o, grey)
		m.set_voxel(o + Vector3i(1, 0, 0), grey * 0.85)
		m.set_voxel(o + Vector3i(0, 0, 1), grey * 0.9)
	return m


## A ball of snow: 3 voxels wide without its corners, a higher one in its middle, so that it is round as the world is seen.
static func _snowball() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 3:
		for z in 3:
			if x == 1 or z == 1:
				m.set_voxel(Vector3i(x - 1, 0, z - 1), Color(0.88, 0.92, 0.98))
	m.set_voxel(Vector3i(0, 1, 0), Color(0.98, 0.99, 1.0))
	return m


## A bow lying flat: its curved limb of `wood`, `tips` at both ends and the grip (bone on a
## composite bow), and the string straight across.
static func _bow(wood: Color, tips: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-6, 7):
		var bend := 3 - int(round(x * x / 12.0))
		var c := tips if tips != wood and (abs(x) >= 5 or x == 0) else wood * (1.1 if x % 2 == 0 else 1.0)
		m.set_voxel(Vector3i(x, 0, bend), c)
		m.set_voxel(Vector3i(x, 0, 0), Color(0.86, 0.82, 0.72))
	return m


## An arrow lying flat: a thin shaft, a flint head, fletching at the tail.
static func _arrow() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-5, 4):
		m.set_voxel(Vector3i(x, 0, 0), Color(0.6, 0.45, 0.28))
	m.set_voxel(Vector3i(4, 0, 0), Color(0.3, 0.31, 0.34))
	m.set_voxel(Vector3i(5, 0, 0), Color(0.4, 0.41, 0.44))
	for x in [-5, -4]:
		m.set_voxel(Vector3i(x, 0, -1), Color(0.85, 0.82, 0.76))
		m.set_voxel(Vector3i(x, 0, 1), Color(0.85, 0.82, 0.76))
	return m


## A fire arrow lying flat: an arrow whose head is wrapped in a tarred rag, two voxels thick.
static func _fire_arrow() -> VoxelModel:
	var m := _arrow()
	for x in range(2, 5):
		for z in [-1, 0]:
			for y in 2:
				m.set_voxel(Vector3i(x, y, z), Color(0.2, 0.15, 0.1) if (x + y + z) % 2 == 0 else Color(0.32, 0.25, 0.16))
	return m


## A dead animal on its side: a body of fur `c` with half sizes `half` (x long, y high,
## z wide), its legs out to the south, a darker back.
static func _carcass(c: Color, half: Vector3i) -> VoxelModel:
	var m := VoxelModel.new()
	for y in range(0, half.y * 2):
		for z in range(-half.z, half.z):
			for x in range(-half.x, half.x):
				var d := Vector3((x + 0.5) / half.x, (y + 0.5 - half.y) / half.y, (z + 0.5) / half.z)
				if d.length() > 1.05:
					continue
				m.set_voxel(Vector3i(x, y, z), c * (0.8 if z < 0 else (1.1 if y >= half.y else 1.0)))
	for x in [-half.x + 1, -half.x + 2, half.x - 3, half.x - 2]:
		for z in range(half.z, half.z + maxi(2, half.z)):
			m.set_voxel(Vector3i(x, 0, z), c * 0.7)
	# The head at the east end.
	for y in range(0, maxi(2, half.y)):
		for z in range(-1, 1):
			m.set_voxel(Vector3i(half.x, y, z), c * 0.9)
			m.set_voxel(Vector3i(half.x + 1, y, z), c * 0.9)
	return m


## A slab of meat `c` with a streak of fat `streak` across it.
static func _meat(c: Color, streak: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for y in range(0, 2):
		for z in range(-2, 2):
			for x in range(-3, 3):
				if (abs(x + 0.5) > 2.0 and abs(z + 0.5) > 1.0) or (y == 1 and (x == -3 or x == 2)):
					continue
				m.set_voxel(Vector3i(x, y, z), streak if x == z or x == z + 1 else c * (1.1 if y == 1 else 1.0))
	return m


## Model `m` crusted with salt: white grains at `spots` (its voxels; others are left).
static func _salted(m: VoxelModel, spots: Array) -> VoxelModel:
	for at: Vector3i in spots:
		if m.voxels.has(at):
			m.set_voxel(at, Color(0.96, 0.96, 0.94))
	return m


## A hide spread flat: a skin of `skin`, rough with the legs' flaps at its corners when
## `raw`, smooth and square when tanned into leather.
static func _hide(skin: Color, raw: bool) -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(-3, 3):
		for x in range(-4, 4):
			if (abs(x + 0.5) > 3.0 and abs(z + 0.5) > 1.5):
				continue
			m.set_voxel(Vector3i(x, 0, z), skin * (0.85 if raw and (x * 3 + z * 5) % 4 == 0 else 1.0))
	if not raw:
		for x in range(-4, 4):
			m.set_voxel(Vector3i(x, 1, -3), skin * 0.9)
		return m
	for o in [Vector3i(-5, 0, -3), Vector3i(4, 0, -3), Vector3i(-5, 0, 2), Vector3i(4, 0, 2)]:
		m.set_voxel(o, skin * 0.8)
	return m


## A bag lying on the ground: a box of `body` `h` voxels high with a flap of `flap`
## over its top and down its front, a strap looped beside it.
static func _bag(body: Color, flap: Color, h: int) -> VoxelModel:
	var m := VoxelModel.new()
	for y in h:
		for z in range(-2, 2):
			for x in range(-3, 3):
				var edge := x == -3 or x == 2 or z == 1
				m.set_voxel(Vector3i(x, y, z), body * (0.88 if edge and (x + y) % 2 == 0 else 1.0))
	for z in range(-2, 2):
		for x in range(-3, 3):
			m.set_voxel(Vector3i(x, h, z), flap)
	for x in range(-3, 3):
		for y in range(h - 2, h):
			m.set_voxel(Vector3i(x, y, 2), flap * (1.2 if x in [-1, 0] and y == h - 2 else 1.0))
	for z in range(-2, 2):
		m.set_voxel(Vector3i(3, 0, z), flap * 0.8)
	return m


## A quiver lying on its side: a round case `body` with its seam `dark` and a rim `trim`, three arrows' feathers out of it.
static func _quiver(body: Color, dark: Color, trim: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-6, 4):
		for y in 3:
			for z in range(-1, 2):
				m.set_voxel(Vector3i(x, y, z), trim if x in [-6, 2, 3] else (dark if z == 1 and y == 0 or x == -2 else body))
	for f: Array in [[1, 0, Color(0.82, 0.22, 0.24)], [2, 1, Color(0.94, 0.89, 0.82)], [2, -1, Color(0.82, 0.22, 0.24)]]:
		for x in range(4, 6 + int(f[0]) % 2):
			m.set_voxel(Vector3i(x, f[0], f[1]), f[2] * (0.85 if x == 4 else 1.0))
	return m


## A bone needle: a thin white sliver with an eye at its blunt end.
static func _needle() -> VoxelModel:
	var m := VoxelModel.new()
	var white := Color(0.92, 0.9, 0.82)
	for x in range(-3, 4):
		m.set_voxel(Vector3i(x, 0, 0), white * (0.85 if x == 3 else 1.0))
	m.set_voxel(Vector3i(-4, 0, -1), white * 0.9)
	m.set_voxel(Vector3i(-4, 0, 1), white * 0.9)
	m.set_voxel(Vector3i(-5, 0, 0), white * 0.9)
	return m


## A metal needle: a thin shaft of `metal` along x, sharp at one end, with an open eye
## (a ring round an empty voxel) at its blunt end.
static func _metal_needle(metal: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-3, 5):
		m.set_voxel(Vector3i(x, 0, 0), metal * (0.8 if x == 4 else 1.0))
	for v in [Vector3i(-4, 0, -1), Vector3i(-4, 0, 1), Vector3i(-5, 0, -1), Vector3i(-5, 0, 1), Vector3i(-6, 0, 0)]:
		m.set_voxel(v, metal * 0.9)
	return m


## A tallow candle standing: a pale yellow stick with a dark wick on top.
static func _candle(tallow := Color(0.94, 0.88, 0.66)) -> VoxelModel:
	var m := VoxelModel.new()
	for y in range(0, 5):
		for z in range(-1, 1):
			for x in range(-1, 1):
				m.set_voxel(Vector3i(x, y, z), tallow * (0.9 if x + z == -1 else 1.0))
	m.set_voxel(Vector3i(0, 5, 0), Color(0.2, 0.16, 0.12))
	return m


## A bone: a white shaft with knobs at both ends.
static func _bone() -> VoxelModel:
	var m := VoxelModel.new()
	var white := Color(0.92, 0.9, 0.82)
	for x in range(-3, 3):
		m.set_voxel(Vector3i(x, 0, 0), white)
	for x in [-4, 3]:
		m.set_voxel(Vector3i(x, 0, -1), white * 0.92)
		m.set_voxel(Vector3i(x, 0, 1), white * 0.92)
		m.set_voxel(Vector3i(x, 1, 0), white)
	return m


## An iron bloom: a porous lump, dark slag in its pits, rusty here and there.
static func _bloom() -> VoxelModel:
	var m := VoxelModel.new()
	for y in range(0, 4):
		for z in range(-3, 3):
			for x in range(-3, 3):
				var d := Vector3(x + 0.5, y * 1.3, z + 0.5).length()
				if d > 3.3 - (0.6 if (x * 7 + z * 3 + y * 5) % 4 == 0 else 0.0):
					continue
				var pit := (x * 5 + z * 11 + y * 3) % 7 == 0
				var rust := (x * 3 + z * 7 + y) % 9 == 0
				m.set_voxel(Vector3i(x, y, z), Color(0.12, 0.11, 0.1) if pit else (Color(0.48, 0.3, 0.2) if rust else IRON * (1.1 if y == 3 else 1.0)))
	return m


## A bar of metal `c` (copper by default): a flat ingot with sloped sides, a bright top edge.
static func _bar(c := COPPER) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-3, 4):
		for z in range(-1, 2):
			m.set_voxel(Vector3i(x, 0, z), c * (0.85 if abs(x) == 3 or abs(z) == 1 else 1.0))
	for x in range(-2, 3):
		m.set_voxel(Vector3i(x, 1, 0), c * (1.2 if x % 2 == 0 else 1.1))
	return m


## A crucible of clay `c`: a thick squat cup, dark inside.
static func _crucible(c: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for y in range(0, 4):
		for z in range(-2, 2):
			for x in range(-2, 2):
				var inside := y > 0 and x >= -1 and x <= 0 and z >= -1 and z <= 0
				if inside and y == 3:
					continue
				m.set_voxel(Vector3i(x, y, z), c * 0.4 if inside else c * (0.85 if x == -2 or z == 1 else 1.0))
	return m


## Charcoal: a few black lumps with an ashen edge.
static func _charcoal() -> VoxelModel:
	var m := VoxelModel.new()
	var coal := Color(0.13, 0.12, 0.12)
	var ash := Color(0.3, 0.29, 0.28)
	for p in [Vector3i(-2, 0, -1), Vector3i(-1, 0, -1), Vector3i(-2, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(1, 0, 0),
			Vector3i(2, 0, -1), Vector3i(-1, 0, 1), Vector3i(0, 0, -1)]:
		m.set_voxel(p, coal if (p.x + p.z) % 2 == 0 else ash)
	m.set_voxel(Vector3i(-1, 1, 0), coal)
	m.set_voxel(Vector3i(1, 1, 0), coal)
	return m


static func _tool(head: Color, cells: Array) -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.4, 0.28, 0.16)
	for x in range(-6, 5):
		for z in 2:
			m.set_voxel(Vector3i(x, 0, z), wood * (0.8 if (x + z) % 3 == 0 else 1.0))
	for c: Vector3i in cells:
		for z in 2:
			m.set_voxel(c + Vector3i(0, 0, z if c.z >= 0 else -z), head * (1.15 if c.y > 0 else 1.0))
	return m


## A wooden sword lying flat: the blade along x, a cross guard and a grip.
static func _sword(blade: Color) -> VoxelModel:
	var m := VoxelModel.new()
	var wood := blade
	var dark := Color(0.3, 0.2, 0.12)
	for x in range(-2, 8):
		for z in 2:
			m.set_voxel(Vector3i(x, 0, z), wood * (1.1 if (x + z) % 2 == 0 else 1.0))
	for z in range(-2, 4):
		m.set_voxel(Vector3i(-3, 0, z), dark)
		m.set_voxel(Vector3i(-3, 1, z), dark)
	for x in range(-6, -3):
		m.set_voxel(Vector3i(x, 0, 0), dark)
		m.set_voxel(Vector3i(x, 0, 1), dark)
	return m


## A torch lying on the ground: a stick, its head wrapped and charred (`wrap`: tarred cloth
## on a tar torch), an ember on it.
static func _torch(wrap := Color(0.28, 0.2, 0.13)) -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.5, 0.35, 0.2)
	for x in range(-5, 3):
		m.set_voxel(Vector3i(x, 0, 0), wood * (0.85 if x % 3 == 0 else 1.0))
	for x in range(3, 6):
		for z in range(-1, 2):
			m.set_voxel(Vector3i(x, 0, z), wrap)
		m.set_voxel(Vector3i(x, 1, 0), wrap * 1.2)
	m.set_voxel(Vector3i(4, 1, 0), Color(0.85, 0.4, 0.15))
	return m


## A bush dug out whole: a clump of leaves on a ball of earth.
static func _bush() -> VoxelModel:
	var m := VoxelModel.new()
	var earth := Color(0.4, 0.28, 0.17)
	var leaf := Color(0.3, 0.46, 0.22)
	for z in range(-2, 2):
		for x in range(-2, 2):
			m.set_voxel(Vector3i(x, 0, z), earth)
	for y in range(1, 5):
		var r := 3 if y < 4 else 2
		for z in range(-r, r):
			for x in range(-r, r):
				if (x == -r or x == r - 1) and (z == -r or z == r - 1):
					continue
				if (x * 7 + z * 3 + y * 5) % 6 == 0:
					continue
				m.set_voxel(Vector3i(x, y, z), leaf * (1.15 if (x + y + z) % 3 == 0 else 1.0), true)
	return m


## A twist of grass fibre lying flat.
static func _fiber() -> VoxelModel:
	var m := VoxelModel.new()
	var light := Color(0.62, 0.6, 0.36)
	var green := Color(0.38, 0.5, 0.25)
	for x in range(-4, 5):
		m.set_voxel(Vector3i(x, 0, 0), light if x % 2 == 0 else green)
		m.set_voxel(Vector3i(x, 0, 1 if x % 3 == 0 else -1), green)
	m.set_voxel(Vector3i(0, 1, 0), light)
	return m


## A small heap of something loose (grain, flour) of colour `c`.
static func _heap(c: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(-2, 2):
		for x in range(-2, 2):
			m.set_voxel(Vector3i(x, 0, z), c * (0.88 if (x + z) % 2 == 0 else 1.0))
	for p in [Vector3i(-1, 1, -1), Vector3i(0, 1, -1), Vector3i(-1, 1, 0), Vector3i(0, 1, 0)]:
		m.set_voxel(p, c * 1.1)
	return m


## Pastila: a small stack of pale sheets of dried apple mash, a darker layer between them.
static func _pastila() -> VoxelModel:
	var m := VoxelModel.new()
	var sheet := Color(0.9, 0.7, 0.6)
	var layer := Color(0.66, 0.3, 0.28)
	for y in 3:
		for z in range(-1, 2):
			for x in range(-2, 2):
				m.set_voxel(Vector3i(x, y, z), layer if y == 1 else sheet * (0.94 if (x + z) % 2 == 0 else 1.0))
	return m


## A round flatbread lying flat.
static func _flatbread() -> VoxelModel:
	var m := VoxelModel.new()
	var crust := Color(0.72, 0.5, 0.26)
	var top := Color(0.84, 0.66, 0.38)
	for z in range(-3, 3):
		for x in range(-3, 3):
			if (x == -3 or x == 2) and (z == -3 or z == 2):
				continue
			m.set_voxel(Vector3i(x, 0, z), crust)
			if absi(x * 2 + 1) < 5 and absi(z * 2 + 1) < 5:
				m.set_voxel(Vector3i(x, 1, z), top * (0.9 if (x * 3 + z) % 4 == 0 else 1.0))
	return m


## A small heap of seeds.
static func _seeds() -> VoxelModel:
	var m := VoxelModel.new()
	var seed := Color(0.6, 0.45, 0.25)
	for p in [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 1),
			Vector3i(-1, 0, -1), Vector3i(0, 1, 0), Vector3i(2, 0, -1), Vector3i(-2, 0, 1)]:
		m.set_voxel(p, seed * (1.2 if p.y > 0 else (0.85 if (p.x + p.z) % 2 == 0 else 1.0)))
	return m


## A handful of berries of colour `c` with a leaf.
static func _berries(c: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for p in [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 1), Vector3i(1, 0, -1), Vector3i(0, 1, 0), Vector3i(-1, 0, -1)]:
		m.set_voxel(p, c * (1.2 if p.y > 0 else 1.0))
	m.set_voxel(Vector3i(2, 0, 1), Color(0.3, 0.46, 0.22), true)
	return m


## A fish lying on its side: a back of `back`, a belly of `belly`, the tail and fins `fin`.
static func _fish(back: Color, belly: Color, fin: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-3, 4):
		var wide := 1 if absi(x) < 3 else 0
		for z in range(-wide, wide + 1):
			m.set_voxel(Vector3i(x, 0, z), belly if z > 0 else back)
		if absi(x) < 2:
			m.set_voxel(Vector3i(x, 1, 0), back * 0.9)
	m.set_voxel(Vector3i(3, 1, 0), Color(0.08, 0.08, 0.08))
	for z in range(-1, 2):
		m.set_voxel(Vector3i(-4, 0, z), fin)
	m.set_voxel(Vector3i(-5, 0, -2), fin)
	m.set_voxel(Vector3i(-5, 0, 2), fin)
	m.set_voxel(Vector3i(0, 0, -2), fin)
	return m


## A crayfish lying, head to +x: a shell of segments, the tail ending in a fan, two claws held
## forward on their arms, four legs a side, feelers and black eyes.
static func _crayfish(body: Color, light: Color) -> VoxelModel:
	var m := VoxelModel.new()
	var dark := body * 0.78
	for x in range(-4, 3):
		var wide := 1 if x >= 0 else 0
		for z in range(-wide, wide + 1):
			m.set_voxel(Vector3i(x, 0, z), light if z == 0 and x % 2 == 0 else body)
		if x >= -1 and x <= 1:
			m.set_voxel(Vector3i(x, 1, 0), body)
	for z in range(-1, 2):
		m.set_voxel(Vector3i(-5, 0, z), dark)
	m.set_voxel(Vector3i(-6, 0, -1), dark)
	m.set_voxel(Vector3i(-6, 0, 1), dark)
	for side: int in [-1, 1]:
		for x in [-1, 0, 1]:
			m.set_voxel(Vector3i(x, 0, side * 2), dark)
		m.set_voxel(Vector3i(3, 0, side), body)
		m.set_voxel(Vector3i(4, 0, side * 2), body)
		m.set_voxel(Vector3i(5, 0, side * 2), light)
		m.set_voxel(Vector3i(6, 0, side * 2), light)
		m.set_voxel(Vector3i(6, 0, side * 3), body)
		m.set_voxel(Vector3i(7, 0, side * 3), body)
		m.set_voxel(Vector3i(7, 0, side), dark)
		m.set_voxel(Vector3i(2, 1, side), Color(0.06, 0.06, 0.06))
	m.set_voxel(Vector3i(3, 0, 0), body)
	m.set_voxel(Vector3i(4, 0, 0), dark)
	m.set_voxel(Vector3i(5, 0, 0), dark)
	return m


## A fishing rod lying: a long thin rod, the line coiled at its tip and the hook.
static func _rod() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-10, 9):
		m.set_voxel(Vector3i(x, 0, 0), Color(0.55, 0.4, 0.24) * (0.88 if x % 3 == 0 else 1.0))
	for z in range(1, 4):
		m.set_voxel(Vector3i(8, 0, z), Color(0.84, 0.8, 0.7))
	m.set_voxel(Vector3i(7, 0, 3), Color(0.5, 0.52, 0.56))
	return m


## A short winter rod lying flat: a stick, a little reel by the grip, the line wound on it
## and hanging from the rod's end to a float.
static func _winter_rod() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-5, 5):
		m.set_voxel(Vector3i(x, 0, 0), Color(0.55, 0.4, 0.24) * (0.88 if x % 3 == 0 else 1.0))
	for z in range(-1, 2):
		m.set_voxel(Vector3i(-3, 0, z), Color(0.3, 0.22, 0.14))
	m.set_voxel(Vector3i(-3, 1, 0), Color(0.84, 0.8, 0.7))
	for z in range(1, 4):
		m.set_voxel(Vector3i(5, 0, z), Color(0.84, 0.8, 0.7))
	m.set_voxel(Vector3i(5, 0, 4), Color(0.85, 0.2, 0.15))
	return m


## An ice auger lying flat: a T-handle across the end of a wooden shaft, a copper collar
## and a copper screw winding round the shaft's end.
static func _auger() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.4, 0.28, 0.16)
	var copper := Color(0.78, 0.45, 0.24)
	for x in range(-7, 9):
		m.set_voxel(Vector3i(x, 2, 0), wood * (0.85 if x % 3 == 0 else 1.0) if x < 2 else copper * 0.85)
	for z in range(-3, 4):
		m.set_voxel(Vector3i(-7, 2, z), wood * (0.8 if absi(z) == 3 else 0.9))
	for z in range(-1, 2):
		for y in range(1, 4):
			m.set_voxel(Vector3i(2, y, z), copper * 0.9)
	# The screw: a flight a turn per four voxels, two out from the shaft.
	var way: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
		Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1)]
	for x in range(3, 9):
		for k in 2:
			var d: Vector2i = way[(x * 2 + k) % 8]
			m.set_voxel(Vector3i(x, 2 + d.y, d.x), copper * (1.15 if d.y > 0 else 1.0))
			m.set_voxel(Vector3i(x, 2 + d.y * 2, d.x * 2) if d.x == 0 or d.y == 0 else Vector3i(x, 2 + d.y, d.x * 2),
				copper * (1.2 if d.y > 0 else 0.95))
	return m


## A coconut: a brown husk, a little lighter on top, with fibres in a darker check.
static func _coconut() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 3:
		for z in range(-1, 2):
			for x in range(-1, 2):
				if y == 2 and absi(x) + absi(z) > 1:
					continue
				var c := Color(0.42, 0.29, 0.17) * (1.15 if y == 2 else (0.85 if (x + z + y) % 2 == 0 else 1.0))
				m.set_voxel(Vector3i(x, y, z), c)
	return m


## A banana lying on its side: a yellow crescent with dark tips.
static func _banana() -> VoxelModel:
	var m := VoxelModel.new()
	var yellow := Color(0.9, 0.78, 0.26)
	for p in [Vector3i(-3, 0, -1), Vector3i(-2, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(2, 0, 0), Vector3i(3, 0, -1)]:
		m.set_voxel(p, yellow * (0.9 if p.x % 2 == 0 else 1.0))
		if absi(p.x) < 3:
			m.set_voxel(p + Vector3i(0, 1, 0), yellow * 1.08)
	m.set_voxel(Vector3i(-4, 0, -1), Color(0.3, 0.24, 0.12))
	m.set_voxel(Vector3i(4, 0, -2), Color(0.3, 0.24, 0.12))
	return m


## A mushroom with a cap of colour `c`, lying on its side.
static func _mushroom(c: Color) -> VoxelModel:
	var m := VoxelModel.new()
	var stem := Color(0.86, 0.82, 0.7)
	for x in range(-2, 1):
		m.set_voxel(Vector3i(x, 0, 0), stem)
	for z in range(-1, 2):
		for y in range(0, 2):
			m.set_voxel(Vector3i(1, y, z), c * (1.15 if y == 1 else 1.0))
	m.set_voxel(Vector3i(2, 0, 0), c * 0.85)
	return m


## A clump of moss: a low green cushion.
static func _moss() -> VoxelModel:
	var m := VoxelModel.new()
	var moss := Color(0.26, 0.42, 0.16)
	for z in range(-2, 2):
		for x in range(-2, 2):
			if absi(x * 2 + 1) + absi(z * 2 + 1) < 7:
				m.set_voxel(Vector3i(x, 0, z), moss * (1.2 if (x * 3 + z) % 3 == 0 else 1.0), true)
	m.set_voxel(Vector3i(0, 1, -1), moss * 1.3, true)
	m.set_voxel(Vector3i(-1, 1, 0), moss * 1.3, true)
	return m


## A rolled bandage.
static func _bandage() -> VoxelModel:
	var m := VoxelModel.new()
	var cloth := Color(0.9, 0.87, 0.78)
	for x in range(-2, 2):
		for y in range(0, 3):
			for z in range(-1, 2):
				if (y == 0 or y == 2) and z != 0:
					continue
				m.set_voxel(Vector3i(x, y, z), cloth * (0.85 if x == -2 or x == 1 else 1.0))
	m.set_voxel(Vector3i(2, 0, 0), cloth * 0.9)
	m.set_voxel(Vector3i(3, 0, 0), cloth * 0.9)
	return m


## A poultice: a flat pad of cloth with green moss showing on top.
static func _poultice() -> VoxelModel:
	var m := VoxelModel.new()
	var cloth := Color(0.9, 0.87, 0.78)
	var moss := Color(0.3, 0.46, 0.18)
	for x in range(-2, 2):
		for z in range(-2, 2):
			m.set_voxel(Vector3i(x, 0, z), cloth * (0.85 if (x + z) % 2 == 0 else 1.0))
			var edge := x == -2 or x == 1 or z == -2 or z == 1
			m.set_voxel(Vector3i(x, 1, z), cloth * 0.92 if edge else moss * (1.2 if (x * 3 + z) % 2 == 0 else 1.0))
	return m


## A salve or a balm: a small squat jar of `jar` filled to the brim with `fill`.
static func _salve(jar: Color, fill: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for y in range(0, 3):
		for z in range(-2, 2):
			for x in range(-2, 2):
				var inside := x >= -1 and x <= 0 and z >= -1 and z <= 0
				if y == 2 and inside:
					m.set_voxel(Vector3i(x, y, z), fill * (1.12 if x == -1 and z == -1 else 1.0))
				else:
					m.set_voxel(Vector3i(x, y, z), jar * (0.82 if x == -2 or z == 1 else 1.0))
	return m


## A knapped flint: a dark grey lump with a pale edge.
static func _flint() -> VoxelModel:
	var m := VoxelModel.new()
	var dark := Color(0.3, 0.31, 0.34)
	var edge := Color(0.62, 0.62, 0.6)
	for x in range(-2, 2):
		for z in range(-1, 2):
			m.set_voxel(Vector3i(x, 0, z), dark)
	for x in range(-1, 1):
		m.set_voxel(Vector3i(x, 1, 0), dark)
	m.set_voxel(Vector3i(1, 0, -1), edge)
	m.set_voxel(Vector3i(1, 0, 0), edge)
	return m


## A coil of cord.
static func _cord() -> VoxelModel:
	var m := VoxelModel.new()
	var cord := Color(0.72, 0.6, 0.38)
	for x in range(-2, 3):
		for z in range(-2, 3):
			var d := Vector2(x, z).length()
			if d > 1.2 and d < 2.6:
				m.set_voxel(Vector3i(x, 0, z), cord * (0.85 if (x + z) % 2 == 0 else 1.0))
	m.set_voxel(Vector3i(2, 0, 0), cord * 0.8)
	m.set_voxel(Vector3i(3, 0, 1), cord * 0.8)
	return m


## A loom: two wooden uprights joined by beams, warp threads strung between them and a band
## of woven cloth across the middle; it stands along x, its face to the south.
static func loom() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.58, 0.4, 0.23)
	var dark := Color(0.38, 0.25, 0.14)
	var thread := Color(0.88, 0.84, 0.72)
	var cloth := Color(0.8, 0.74, 0.6)
	for y in range(0, 15):
		for p in [Vector2i(1, 7), Vector2i(14, 7), Vector2i(1, 8), Vector2i(14, 8)]:
			m.set_voxel(Vector3i(p.x, y, p.y), dark)
	for x in range(1, 15):
		for z in range(7, 9):
			m.set_voxel(Vector3i(x, 14, z), wood)
			m.set_voxel(Vector3i(x, 3, z), wood)
	for x in range(3, 13):
		for y in range(4, 14):
			if y >= 7 and y <= 9:
				m.set_voxel(Vector3i(x, y, 8), cloth * (0.9 if (x + y) % 2 == 0 else 1.0))
			elif x % 2 == 0:
				m.set_voxel(Vector3i(x, y, 8), thread)
	# The feet, a bench in front for the weaver.
	for x in range(0, 16):
		if x < 3 or x > 12:
			for z in range(4, 12):
				m.set_voxel(Vector3i(x, 0, z), dark)
	for x in range(5, 11):
		for z in range(12, 14):
			m.set_voxel(Vector3i(x, 4, z), wood)
		m.set_voxel(Vector3i(x, 3, 12), dark)
	for y in range(0, 4):
		m.set_voxel(Vector3i(5, y, 13), dark)
		m.set_voxel(Vector3i(10, y, 13), dark)
	return m


## A drying rack: two A-shaped frames of branches tied with cord, a pole across them,
## a hide hanging over the pole and strips of meat drying beside it.
static func drying_rack() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.5, 0.35, 0.2)
	var dark := Color(0.36, 0.24, 0.13)
	var cord := Color(0.8, 0.74, 0.6)
	var skin := Color(0.62, 0.43, 0.26)
	var meat := Color(0.48, 0.18, 0.14)
	# The frames at the west and east ends: two legs leaning together.
	for x in [1, 14]:
		for y in range(0, 15):
			var lean := int(y / 3.0)
			m.set_voxel(Vector3i(x, y, 3 + lean), dark if y % 4 == 0 else wood)
			m.set_voxel(Vector3i(x, y, 12 - lean), dark if y % 4 == 0 else wood)
		m.set_voxel(Vector3i(x, 13, 7), cord)
		m.set_voxel(Vector3i(x, 13, 8), cord)
	# The pole on top, a lower bar on each side.
	for x in range(0, 16):
		m.set_voxel(Vector3i(x, 14, 7), wood * (1.1 if x % 3 == 0 else 1.0))
		m.set_voxel(Vector3i(x, 14, 8), wood)
	# A hide hung over the pole, its two halves down the sides.
	for x in range(3, 9):
		for y in range(7, 14):
			var side := int((14 - y) / 3.0)
			m.set_voxel(Vector3i(x, y, 6 - side), skin * (0.88 if (x + y) % 3 == 0 else 1.0))
			m.set_voxel(Vector3i(x, y, 9 + side), skin * 0.85)
	# Strips of meat hanging from the pole.
	for x in [10, 12]:
		for y in range(9, 14):
			m.set_voxel(Vector3i(x, y, 7), meat * (1.15 if y == 13 else 1.0))
	return m


## A rain barrel on one cell: staves round a floor, two hoops, open at the top, so the
## rain stands in it (Props._with_water draws the water in the hollow).
static func rain_barrel() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.42, 0.24)
	var hoop := Color(0.3, 0.26, 0.22)
	for y in 8:
		var r := 3.5 if y >= 2 and y <= 5 else 3.2
		for z in 8:
			for x in 8:
				var d := Vector2(x + 0.5 - 4.0, z + 0.5 - 4.0).length()
				if d > r or y > 0 and d < r - 1.0:
					continue
				var c := wood * (0.86 if (x + z * 3) % 4 == 0 else 1.0)
				if y == 1 or y == 6:
					c = hoop
				if y == 7:
					c = wood * (1.12 if (x + z) % 3 != 0 else 0.9)
				m.set_voxel(Vector3i(x, y, z), c)
	return m


## A drip barrel on one cell (thread «Придумать автополив грядок»): an open barrel on a low stand
## of four legs and boards, so its water runs down by itself, and four tarred pipes from the stand
## down to the ground in the middle of each side, a drop of water at each pipe's end
## (Props._with_water draws the water in the barrel).
static func drip_barrel() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.42, 0.24)
	var dark := Color(0.42, 0.29, 0.17)
	var hoop := Color(0.3, 0.26, 0.22)
	var pipe := Color(0.24, 0.2, 0.16)
	var drop := Color(0.32, 0.5, 0.66)
	# The legs and the boards of the stand, wider than the barrel.
	for y in 2:
		for p: Vector2i in [Vector2i(0, 0), Vector2i(7, 0), Vector2i(0, 7), Vector2i(7, 7)]:
			m.set_voxel(Vector3i(p.x, y, p.y), pipe)
	for z in 8:
		for x in 8:
			m.set_voxel(Vector3i(x, 2, z), dark * (0.82 if z % 3 == 0 else 1.0))
	# The barrel: staves round a floor, two hoops, open at the top.
	for y in range(3, 10):
		var r := 3.5 if y >= 5 and y <= 7 else 3.2
		for z in 8:
			for x in 8:
				var d := Vector2(x + 0.5 - 4.0, z + 0.5 - 4.0).length()
				if d > r or y > 3 and d < r - 1.0:
					continue
				var c := wood * (0.86 if (x + z * 3) % 4 == 0 else 1.0)
				if y == 4 or y == 8:
					c = hoop
				if y == 9:
					c = wood * (1.05 if (x + z) % 3 != 0 else 0.9)
				m.set_voxel(Vector3i(x, y, z), c)
	# The pipes from under the stand down to the ground in the middle of each side, a drop at each end.
	for side: Vector2i in [Vector2i(0, 4), Vector2i(7, 3), Vector2i(3, 0), Vector2i(4, 7)]:
		m.set_voxel(Vector3i(side.x, 1, side.y), pipe)
		m.set_voxel(Vector3i(side.x, 0, side.y), drop)
	return m


## A well on two by two cells: a ring of stones in courses with dark water deep in it, two
## posts with a windlass between them (a crank to the east, rope wound round it), the
## rope hanging down to a hook over the water and a gable roof of planks along the windlass.
static func well() -> VoxelModel:
	var m := VoxelModel.new()
	var stone := Color(0.55, 0.54, 0.52)
	var joint := Color(0.38, 0.37, 0.36)
	var cap := Color(0.66, 0.65, 0.62)
	var water := Color(0.12, 0.22, 0.34)
	var shine := Color(0.3, 0.45, 0.6)
	var wood := Color(0.6, 0.42, 0.24)
	var dark := Color(0.42, 0.29, 0.17)
	var roof := Color(0.5, 0.34, 0.2)
	var cord := Color(0.78, 0.7, 0.52)
	var hoop := Color(0.3, 0.3, 0.32)
	# The ring: courses of stones two voxels high, their joints offset course by course.
	for y in range(0, 7):
		for z in 16:
			for x in 16:
				var v := Vector2(x + 0.5 - 8.0, z + 0.5 - 8.0)
				var d := v.length()
				if d > 7.6 or d < 5.0:
					continue
				var course := y / 2
				var a := int(floor((v.angle() + PI) / TAU * 18.0 + course * 0.5))
				var c := stone * (0.92 if (a + course) % 3 == 0 else (1.06 if (a + course) % 3 == 1 else 1.0))
				if y == 6:
					c = cap * (0.94 if a % 2 == 0 else 1.0)
				elif y % 2 == 1:
					c = joint
				elif int(floor((v.angle() + PI) / TAU * 18.0 + course * 0.5 + 0.08)) != a:
					c = joint
				m.set_voxel(Vector3i(x, y, z), c)
	# The water, a few voxels down.
	for z in 16:
		for x in 16:
			var d := Vector2(x + 0.5 - 8.0, z + 0.5 - 8.0).length()
			if d < 5.0:
				m.set_voxel(Vector3i(x, 2, z), shine if (x == 5 and z == 6) or (x == 6 and z == 5) else water)
	# The posts, set in the ring on the east and the west, and the ridge beam on them.
	for y in range(3, 24):
		for x: int in [1, 2, 13, 14]:
			for z in range(7, 9):
				m.set_voxel(Vector3i(x, y, z), wood if (x + z + y / 3) % 2 == 0 else wood * 0.9)
	# The windlass: a log between the posts, rope wound on its middle, a crank to the east.
	for x in range(3, 13):
		for y in range(16, 18):
			for z in range(7, 9):
				var rope := x >= 6 and x <= 9
				m.set_voxel(Vector3i(x, y, z), cord * (0.9 if (x + y) % 2 == 0 else 1.0) if rope else dark)
	for y in range(14, 18):
		m.set_voxel(Vector3i(15, y, 8), dark)
	m.set_voxel(Vector3i(15, 14, 9), wood)
	m.set_voxel(Vector3i(15, 14, 10), wood)
	# The rope down from the windlass, an iron hook at its end (the bucket is the drawer's own).
	for y in range(11, 16):
		m.set_voxel(Vector3i(8, y, 8), cord * (0.85 if y % 2 == 0 else 1.0))
	m.set_voxel(Vector3i(8, 10, 8), hoop)
	m.set_voxel(Vector3i(8, 9, 8), hoop)
	m.set_voxel(Vector3i(9, 9, 8), hoop)
	m.set_voxel(Vector3i(9, 10, 8), hoop)
	# The roof: planks two voxels thick falling from the ridge to the north and the south.
	for x in range(0, 16):
		for z in range(2, 14):
			var off := absi(z * 2 - 15) / 2
			var top := 25 - int(off * 1.2)
			for y in range(top - 1, top + 1):
				var plank := (x / 2) % 2 == 0
				var c := roof * (1.08 if plank else 0.92)
				if y == top - 1:
					c = roof * 0.7
				if x == 0 or x == 15:
					c = dark
				m.set_voxel(Vector3i(x, y, z), c)
	for x in range(0, 16):
		for z in range(7, 9):
			m.set_voxel(Vector3i(x, 26, z), dark)
	return m


## A dye vat: a wide tub of staves on one cell, two cord hoops, indigo dye in it a voxel
## under the rim and a stirring stick leaning out of it.
static func dye_vat() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.42, 0.24)
	var hoop := Color(0.8, 0.74, 0.6)
	var dye := Color(0.25, 0.3, 0.62)
	var stick := Color(0.72, 0.6, 0.42)
	for y in 6:
		for z in 8:
			for x in 8:
				var d := Vector2(x + 0.5 - 4.0, z + 0.5 - 4.0).length()
				if d > 3.9:
					continue
				var wall := d >= 2.9
				if y == 4 and not wall:
					m.set_voxel(Vector3i(x, y, z), dye * (1.15 if (x + z) % 3 == 0 else 1.0))
				if y > 0 and not wall:
					continue
				var c := wood * (0.86 if (x + z * 3) % 4 == 0 else 1.0)
				if wall and (y == 1 or y == 4):
					c = hoop
				m.set_voxel(Vector3i(x, y, z), c)
	for k in 5:
		m.set_voxel(Vector3i(5 + k / 2, 4 + k, 4), stick)
	return m


## A rain catcher: four branch posts at the corners and a hide stretched between them,
## sagging into a basin (stepped in, one voxel a layer) that holds the rain; cords tie its
## rim to the posts. The water drawn in it is the game's (Props._with_water fills the
## voxels the basin shuts in), so none is drawn here.
static func rain_catcher() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.5, 0.35, 0.2)
	var dark := Color(0.36, 0.24, 0.13)
	var cord := Color(0.8, 0.74, 0.6)
	var skin := Color(0.62, 0.43, 0.26)
	# The posts, a little higher than the rim.
	for x in [1, 14]:
		for z in [1, 14]:
			for y in range(0, 10):
				m.set_voxel(Vector3i(x, y, z), dark if y % 4 == 0 else wood)
	# The basin: its floor at y 3 (x, z 6..9), each layer up a ring one wider round it.
	for x in range(6, 10):
		for z in range(6, 10):
			m.set_voxel(Vector3i(x, 3, z), skin * 0.8)
	for k in range(1, 5):
		var y := 3 + k
		var a := 6 - k
		var b := 9 + k
		for i in range(a, b + 1):
			for p: Vector3i in [Vector3i(i, y, a), Vector3i(i, y, b), Vector3i(a, y, i), Vector3i(b, y, i)]:
				m.set_voxel(p, skin * (0.86 if (p.x + p.z + y) % 4 == 0 else 1.0) * (0.9 + 0.025 * k))
	# The rim tied to the posts at its corners with cord.
	for c: Vector3i in [Vector3i(2, 8, 2), Vector3i(13, 8, 2), Vector3i(2, 8, 13), Vector3i(13, 8, 13)]:
		m.set_voxel(c, cord)
	return m


## A potter's wheel: a stone kick wheel at the foot, a wooden shaft, a round head with a
## lump of clay turning on it, and a low bench to the south.
static func potters_wheel() -> VoxelModel:
	var m := VoxelModel.new()
	var stone := Color(0.52, 0.51, 0.5)
	var wood := Color(0.58, 0.4, 0.23)
	var dark := Color(0.38, 0.25, 0.14)
	var clay := Color(0.7, 0.44, 0.3)
	for z in range(1, 15):
		for x in range(1, 15):
			var d := Vector2(x - 7.5, z - 7.5).length()
			if d < 6.0:
				m.set_voxel(Vector3i(x, 0, z), stone * (0.9 if (x + z) % 3 == 0 else 1.0))
				m.set_voxel(Vector3i(x, 1, z), stone * (1.05 if d < 5.0 else 0.85))
	for y in range(2, 8):
		for x in range(7, 9):
			for z in range(7, 9):
				m.set_voxel(Vector3i(x, y, z), dark)
	for z in range(3, 13):
		for x in range(3, 13):
			if Vector2(x - 7.5, z - 7.5).length() < 4.8:
				m.set_voxel(Vector3i(x, 8, z), wood * (0.9 if (x * 3 + z) % 5 == 0 else 1.0))
	for y in range(9, 12):
		for z in range(6, 10):
			for x in range(6, 10):
				if y < 11 or (x > 6 and x < 9 and z > 6 and z < 9):
					m.set_voxel(Vector3i(x, y, z), clay * (1.1 if y == 11 else 1.0))
	return m


## Flax stalks in a bundle, blue flowers at one end.
static func _flax() -> VoxelModel:
	var m := VoxelModel.new()
	var stalk := Color(0.45, 0.58, 0.28)
	var flower := Color(0.42, 0.5, 0.88)
	for z in range(-1, 2):
		for x in range(-4, 3):
			m.set_voxel(Vector3i(x, 0, z), stalk * (0.85 if (x + z) % 2 == 0 else 1.0))
		m.set_voxel(Vector3i(3, 0, z), flower)
	m.set_voxel(Vector3i(4, 0, 0), flower * 1.15)
	m.set_voxel(Vector3i(-1, 1, 0), Color(0.72, 0.6, 0.38))
	return m


## A skein of thread of colour `c`.
static func _skein(c: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-2, 3):
		for z in range(-1, 2):
			m.set_voxel(Vector3i(x, 0, z), c * (0.85 if x % 2 == 0 else 1.0))
	for x in range(-1, 2):
		m.set_voxel(Vector3i(x, 1, 0), c * 1.05)
	return m


## A soft tuft of fur, round and low.
static func _fluff(c: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-2, 3):
		for z in range(-2, 3):
			if absi(x) + absi(z) <= 3:
				m.set_voxel(Vector3i(x, 0, z), c * (0.9 if (x + z) % 2 == 0 else 1.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			if absi(x) + absi(z) <= 1:
				m.set_voxel(Vector3i(x, 1, z), c * 1.05)
	return m


## A raft of logs side by side along its length (z, front to the south), tied across
## with cord: a cell and a quarter wide, two cells long, two voxels thick.
static func _raft() -> VoxelModel:
	var m := VoxelModel.new()
	var bark := Color(0.42, 0.29, 0.18)
	var wood := Color(0.6, 0.45, 0.28)
	var cord := Color(0.8, 0.72, 0.52)
	for x in range(-5, 5):
		var log_i := floori((x + 5) / 2.0)
		for z in range(-8, 8):
			var c := wood if (x + 5) % 2 == 0 else bark
			if z == -8 or z == 7:
				c = Color(0.72, 0.58, 0.38)
			if absi(z) == 4 or z == -5 or z == 4:
				c = cord
			m.set_voxel(Vector3i(x, 0, z), bark * 0.8)
			m.set_voxel(Vector3i(x, 1, z), c * (0.92 if log_i % 2 == 0 else 1.0))
	return m


## A plank boat along its length (z, front to the south): a pointed bow and stern, sides
## four voxels high round a dark floor of planks, a cell wide and over two cells long,
## a pointed bow and a square stern (its corners cut), two seats across (the rower's in the middle, the one carried behind)
## and an oarlock on each side by the rower.
static func _boat() -> VoxelModel:
	var m := VoxelModel.new()
	var hull := Color(0.45, 0.31, 0.19)
	var side := Color(0.58, 0.42, 0.26)
	var plank := Color(0.52, 0.37, 0.22)
	var inside := Color(0.3, 0.21, 0.14)
	var rim := Color(0.68, 0.52, 0.32)
	for z in range(-18, 18):
		# Half its width at this z: full from the stern, narrowing to the bow.
		var bow := 17 - z
		var w := 8 if bow >= 8 else bow + 1
		if z == -18:
			w = 7
		for x in range(-w, w):
			var edge := x == -w or x == w - 1 or bow == 0 or z == -18
			for y in 5:
				if y == 0:
					m.set_voxel(Vector3i(x, y, z), hull)
				elif edge:
					m.set_voxel(Vector3i(x, y, z), rim if y == 4 else side * (0.92 if y % 2 == 0 else 1.0))
				elif y == 1:
					m.set_voxel(Vector3i(x, y, z), inside if (z + 18) % 3 != 0 else plank)
	# The seats across: the rower's in the middle, the one carried behind (to the north).
	for z: int in [0, 1, -10, -9]:
		for x in range(-7, 7):
			m.set_voxel(Vector3i(x, 3, z), rim * 0.95)
	# The oarlocks on the rims by the rower.
	for x: int in [-8, 7]:
		m.set_voxel(Vector3i(x, 5, 1), Color(0.25, 0.22, 0.2))
	return m


## A rabbit sitting, its ears up, a white tail: a live one caught in a trap.
static func _live_rabbit() -> VoxelModel:
	var m := VoxelModel.new()
	var fur := Color(0.62, 0.55, 0.46)
	for y in 3:
		for z in range(-3, 3):
			for x in range(-2, 2):
				if y == 2 and (z < -1 or absi(x * 2 + 1) > 1):
					continue
				m.set_voxel(Vector3i(x, y, z), fur * (0.9 if y == 0 else 1.0))
	# The head at the front, its ears and eyes.
	for x in range(-1, 1):
		m.set_voxel(Vector3i(x, 2, 2), fur)
		m.set_voxel(Vector3i(x, 3, 2), fur)
		m.set_voxel(Vector3i(x, 4, 1), fur * 1.1)
		m.set_voxel(Vector3i(x, 5, 1), fur * 1.1)
	m.set_voxel(Vector3i(-1, 3, 3), Color(0.1, 0.08, 0.07))
	m.set_voxel(Vector3i(0, 3, 3), Color(0.1, 0.08, 0.07))
	m.set_voxel(Vector3i(0, 1, -4), Color(0.92, 0.92, 0.9))
	return m


## A folded piece of cloth, a few layers high.
static func _cloth() -> VoxelModel:
	var m := VoxelModel.new()
	var cloth := Color(0.86, 0.8, 0.66)
	for y in range(0, 2):
		for z in range(-2, 3):
			for x in range(-3, 3):
				m.set_voxel(Vector3i(x, y, z), cloth * (0.82 if z == 2 or (y == 0 and x == -3) else 1.0))
	return m


## A few sheets of paper lying flat, the top one a little askew (backlog 2г item 27).
static func _paper() -> VoxelModel:
	var m := VoxelModel.new()
	var sheet := Color(0.92, 0.88, 0.78)
	for z in range(-2, 3):
		for x in range(-3, 3):
			m.set_voxel(Vector3i(x, 0, z), sheet * (0.84 if z == 2 or x == -3 else 0.92))
	for z in range(-3, 2):
		for x in range(-2, 4):
			m.set_voxel(Vector3i(x, 1, z), sheet)
	return m


## A book lying shut (backlog 2г item 27): a leather cover over the pages' cream edge, its spine to the west;
## `written`: a pale label on the cover and a red ribbon out at the bottom.
static func _book(written: bool) -> VoxelModel:
	var m := VoxelModel.new()
	var cover := Color(0.59, 0.35, 0.19)
	var pages := Color(0.9, 0.85, 0.72)
	for z in range(-3, 3):
		for x in range(-2, 3):
			m.set_voxel(Vector3i(x, 0, z), cover * 0.8)
			m.set_voxel(Vector3i(x, 1, z), pages if x > -2 and z > -3 and z < 2 else cover * 0.9)
			m.set_voxel(Vector3i(x, 2, z), cover * (0.85 if x == -2 else 1.0))
	if written:
		for z in range(-2, 0):
			for x in range(-1, 2):
				m.set_voxel(Vector3i(x, 2, z), pages)
		m.set_voxel(Vector3i(1, 1, 3), Color(0.72, 0.16, 0.16))
		m.set_voxel(Vector3i(1, 0, 3), Color(0.72, 0.16, 0.16))
	return m


## A lump of tar: a black blob with a shine on top.
static func _tar() -> VoxelModel:
	var m := VoxelModel.new()
	var tar := Color(0.1, 0.08, 0.07)
	for z in range(-2, 2):
		for x in range(-2, 2):
			if absi(x * 2 + 1) + absi(z * 2 + 1) < 7:
				m.set_voxel(Vector3i(x, 0, z), tar)
	m.set_voxel(Vector3i(0, 1, 0), tar)
	m.set_voxel(Vector3i(-1, 1, -1), Color(0.35, 0.3, 0.26))
	return m


## A pane of greenish glass lying flat, a pale edge.
static func _glass() -> VoxelModel:
	var m := VoxelModel.new()
	var glass := Color(0.55, 0.78, 0.7)
	for z in range(-2, 2):
		for x in range(-3, 3):
			var edge := x == -3 or x == 2 or z == -2 or z == 1
			m.set_voxel(Vector3i(x, 0, z), glass * (1.25 if edge else 1.0))
	return m


## A clay pot of colour `c` standing on the ground.
static func _pot(c: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for y in range(0, 5):
		var r := 1.6 if y == 0 or y == 4 else 2.4
		for z in range(-3, 3):
			for x in range(-3, 3):
				var d := Vector2(x + 0.5, z + 0.5).length()
				if d > r:
					continue
				if y == 4 and d < 1.0:
					continue
				m.set_voxel(Vector3i(x, y, z), c * (0.85 if x == -3 or z == 2 else 1.0))
	return m


## A mug of staves standing on the ground, full of `drink`, with foam over it for beer.
static func _mug(drink: Color, foam: bool) -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.72, 0.52, 0.32)
	for y in range(0, 4):
		for z in range(-2, 2):
			for x in range(-2, 2):
				var top := y == 3 and x > -2 and x < 1 and z > -2 and z < 1
				var c := drink if top else wood * (0.85 if x == -2 or z == 1 else (0.92 if (x + z) % 2 == 0 else 1.0))
				m.set_voxel(Vector3i(x, y, z), c)
	m.set_voxel(Vector3i(2, 1, -1), wood * 0.85)
	m.set_voxel(Vector3i(2, 2, -1), wood * 0.85)
	if foam:
		for z in range(-1, 1):
			for x in range(-2, 1):
				m.set_voxel(Vector3i(x, 4, z), Color(0.94, 0.92, 0.86) * (0.92 if x == -2 else 1.0))
	return m


## A clay jug: a round belly, a narrow neck with `drink` showing in its mouth.
static func _jug(drink: Color) -> VoxelModel:
	var m := _pot(Color(0.7, 0.4, 0.24))
	for y in range(5, 7):
		for z in range(-1, 1):
			for x in range(-1, 1):
				m.set_voxel(Vector3i(x, y, z), drink if y == 6 and x == -1 and z == -1 else Color(0.7, 0.4, 0.24))
	return m


## A glass bottle (or a wide jar, `jar`) holding `inside`, stoppered with a cork.
static func _bottle(glass: Color, inside: Color, jar := false) -> VoxelModel:
	var m := VoxelModel.new()
	var w := 2 if jar else 1
	for y in range(0, 5 if jar else 4):
		for z in range(-w, w):
			for x in range(-w, w):
				var edge := x == -w or z == w - 1
				m.set_voxel(Vector3i(x, y, z), glass if edge or y == 0 else inside)
	if not jar:
		for y in range(4, 6):
			m.set_voxel(Vector3i(-1, y, 0), glass)
	var cork := Color(0.66, 0.5, 0.3)
	if jar:
		for z in range(-w, w):
			for x in range(-w, w):
				m.set_voxel(Vector3i(x, 5, z), cork)
	else:
		m.set_voxel(Vector3i(-1, 6, 0), cork)
	return m


## A bowl of stew: a low clay bowl (narrow foot, wide rim) full of `broth` with pieces of
## `a` and `b` showing on top.
static func _stew(broth: Color, a: Color, b: Color) -> VoxelModel:
	var m := VoxelModel.new()
	var clay := Color(0.62, 0.34, 0.2)
	for y in range(0, 3):
		var r := 1.6 if y == 0 else 2.6
		for z in range(-3, 3):
			for x in range(-3, 3):
				var d := Vector2(x + 0.5, z + 0.5).length()
				if d > r:
					continue
				var inside := y == 2 and d < 1.9
				var c := broth if inside else clay * (0.85 if x == -3 or z == 2 else 1.0)
				m.set_voxel(Vector3i(x, y, z), c)
	for p in [Vector3i(-1, 2, -1), Vector3i(1, 2, 0)]:
		m.set_voxel(p, a)
	for p in [Vector3i(0, 2, 1), Vector3i(-2, 2, 0)]:
		m.set_voxel(p, b)
	return m


## A few roasted acorns, dark caps.
static func _roasted_acorns() -> VoxelModel:
	var m := VoxelModel.new()
	for p in [Vector2i(-2, -1), Vector2i(1, 0), Vector2i(-1, 1)]:
		for x in 2:
			for z in 2:
				m.set_voxel(Vector3i(p.x + x, 0, p.y + z), Color(0.5, 0.32, 0.16))
				m.set_voxel(Vector3i(p.x + x, 1, p.y + z), Color(0.28, 0.2, 0.13))
	return m


## An oil lamp: a clay bowl of colour `c` on a short foot, as tall as it is wide so that it
## stands set down as it is drawn (VoxelProps.standing), its flame over the middle (Props._add_lamp);
## `fill` 2: dark fat round a glowing wick, 1 (burned out): a black wick in the empty bowl, 0 (raw):
## a bare hollow.
static func _oil_lamp(c: Color, fill: int) -> VoxelModel:
	var m := VoxelModel.new()
	var fat := Color(0.42, 0.3, 0.16)
	var hollow := c * 0.55
	for y in range(0, 6):
		var r := 1.6 if y == 0 else (0.8 if y <= 2 else (2.4 if y == 3 else 3.0))
		for z in range(-3, 3):
			for x in range(-3, 3):
				var d := Vector2(x + 0.5, z + 0.5).length()
				if d > r or (y >= 1 and y <= 2 and (x < -1 or x > 0 or z < -1 or z > 0)):
					continue
				var col := c * (0.85 if x <= -2 or z >= 1 else 1.0)
				if y == 5 and d < 2.0:
					col = fat if fill > 0 else hollow
				m.set_voxel(Vector3i(x, y, z), col)
	if fill == 2:
		m.set_voxel(Vector3i(0, 6, 0), Color(1.0, 0.75, 0.3), false, true)
	elif fill == 1:
		m.set_voxel(Vector3i(0, 6, 0), Color(0.16, 0.13, 0.12))
	return m


## A mushroom lamp: a round glass jar stopped with a cork, a cord loop on top to carry it by, and,
## when `full`, glowing mushrooms crowded inside, their pale stems and bright caps showing through the
## glass; empty, the jar is clear but for a few dark dead bits on its bottom.
static func _glow_lamp(full: bool) -> VoxelModel:
	var m := VoxelModel.new()
	var glass := Color(0.6, 0.76, 0.76)
	var glow := Color(0.42, 0.95, 0.82)
	var stem := Color(0.78, 0.92, 0.84)
	var cork := Color(0.62, 0.44, 0.26)
	var cord := Color(0.74, 0.62, 0.42)
	for y in range(0, 7):
		var r := 2.2 if y == 0 or y == 6 else 2.9
		for z in range(-3, 3):
			for x in range(-3, 3):
				var d := Vector2(x + 0.5, z + 0.5).length()
				if d > r:
					continue
				var col := glass * (0.85 if x <= -2 or z >= 1 else 1.0)
				var shines := false
				# The mushrooms inside show through: caps at two heights, stems under them.
				var cap := (y == 4 and (x + z) % 2 == 0) or (y == 3 and (x + z) % 2 != 0) or (y == 2 and x == 0 and z == 0)
				if full and y >= 1 and y <= 5 and d > r - 1.0:
					# They shine by themselves (VoxelModel.glowing), the caps brightest.
					shines = true
					if cap:
						col = glow * (1.12 if y == 4 else 1.0)
					elif y <= 2:
						col = glass.lerp(stem, 0.7)
					else:
						col = glass.lerp(glow, 0.35)
				elif not full and y == 1 and (x + 2 * z) % 3 == 0:
					col = glass.lerp(Color(0.24, 0.26, 0.22), 0.6)
				m.set_voxel(Vector3i(x, y, z), col, false, shines)
	for z in range(-2, 2):
		for x in range(-2, 2):
			if Vector2(x + 0.5, z + 0.5).length() <= 1.6:
				m.set_voxel(Vector3i(x, 7, z), cork * (0.85 if x <= -2 or z >= 1 else 1.0))
	m.set_voxel(Vector3i(-2, 8, 0), cord)
	m.set_voxel(Vector3i(1, 8, -1), cord)
	m.set_voxel(Vector3i(-1, 9, 0), cord)
	m.set_voxel(Vector3i(0, 9, -1), cord)
	return m


## Fireflies in a jar: the mushroom lamp's glass jar (_glow_lamp) lit faintly yellow-green from inside, a few
## blades of grass on its bottom and the fireflies, bright specks here and there on the glass, shining by themselves.
static func _firefly_jar() -> VoxelModel:
	var m := _glow_lamp(false)
	var glass := Color(0.6, 0.76, 0.76)
	var lit := Color(0.78, 0.88, 0.38)
	var grass := Color(0.36, 0.56, 0.24)
	var bug := Color(0.95, 1.0, 0.55)
	for y in range(1, 7):
		var r := 2.2 if y == 6 else 2.9
		for z in range(-3, 3):
			for x in range(-3, 3):
				var d := Vector2(x + 0.5, z + 0.5).length()
				if d > r:
					continue
				var shade := 0.85 if x <= -2 or z >= 1 else 1.0
				var col := glass.lerp(lit, 0.7) * shade
				if y <= 2 and (x * 3 + z * 5 + y) % 3 == 0:
					col = glass.lerp(grass, 0.75 if y == 1 else 0.55) * shade
				# The specks: on the glass shell, two or three at each height, here and there round it.
				elif d > 1.9 and y <= 5 and (x * 7 + y * 11 + z * 3 + 3) % 5 == 0:
					col = bug
				m.set_voxel(Vector3i(x, y, z), col, false, y <= 5)
	return m


## The fire behind a burning lantern's glass, from its foot up (_lantern): the colours of the icon's.
const LANTERN_FIRE := [Color(0.95, 0.46, 0.1), Color(1.0, 0.72, 0.22), Color(1.0, 0.95, 0.68), Color(1.0, 0.72, 0.22), Color(0.95, 0.5, 0.14)]
## Its frame's posts beside the glass, lit by the fire: they shine too, a dull copper.
const LANTERN_POST := Color(0.5, 0.24, 0.1)
## The blue fire of a sulphur lantern and its posts by that light.
const SULFUR_FIRE := [Color(0.18, 0.34, 0.92), Color(0.36, 0.64, 1.0), Color(0.88, 0.95, 1.0), Color(0.36, 0.64, 1.0), Color(0.22, 0.42, 0.95)]
const SULFUR_POST := Color(0.2, 0.24, 0.44)


## A lantern: a copper frame round glass with a fire behind it (`glow_inside`), a ring on top. The glass shines by
## itself (VoxelModel.glowing: a light set down does not light its own model, and plain green glass read as put out),
## the frame's posts beside it dimly; `empty` (burned out): sooty glass round a black wick. One burning `sulfur` has a blue
## fire, and burned out a yellow crust in its glass.
static func _lantern(empty := false, sulfur := false) -> VoxelModel:
	var m := VoxelModel.new()
	var frame := COPPER
	for y in range(0, 7):
		for z in range(-1, 2):
			for x in range(-1, 2):
				var rim := y == 0 or y == 6
				var corner := absi(x) == 1 and absi(z) == 1
				if corner and not rim and not empty:
					m.set_voxel(Vector3i(x, y, z), SULFUR_POST if sulfur else LANTERN_POST, false, true)
				elif rim or corner:
					m.set_voxel(Vector3i(x, y, z), frame * (0.85 if y == 0 else 1.0))
				elif not empty:
					m.set_voxel(Vector3i(x, y, z), (SULFUR_FIRE if sulfur else LANTERN_FIRE)[y - 1], false, true)
				elif sulfur and y == 1:
					m.set_voxel(Vector3i(x, y, z), Color(0.8, 0.68, 0.22))
				elif x == 0 and z == 0 and y >= 2 and y <= 4:
					m.set_voxel(Vector3i(x, y, z), Color(0.16, 0.13, 0.12))
				else:
					m.set_voxel(Vector3i(x, y, z), Color(0.4, 0.4, 0.42))
	m.set_voxel(Vector3i(0, 7, 0), frame)
	m.set_voxel(Vector3i(0, 8, -1), frame)
	m.set_voxel(Vector3i(0, 8, 1), frame)
	m.set_voxel(Vector3i(0, 9, 0), frame)
	return m


## The jams of the "Beekeeping" and the "Northern fare" bundles: the colour of each, as its berry's.
const JAMS := {"blueberry_jam": Color(0.24, 0.26, 0.5), "raspberry_jam": Color(0.72, 0.18, 0.3),
	"currant_jam": Color(0.22, 0.12, 0.24), "cranberry_jam": Color(0.7, 0.16, 0.16), "rosehip_jam": Color(0.76, 0.3, 0.16),
	"rowan_jam": Color(0.86, 0.42, 0.14), "cherry_jam": Color(0.5, 0.1, 0.14), "apple_jam": Color(0.86, 0.7, 0.3),
	"pear_jam": Color(0.78, 0.52, 0.2), "plum_jam": Color(0.36, 0.14, 0.34), "cloudberry_jam": Color(0.94, 0.58, 0.16)}


## A swarm of bees, a clump hanging together: dark bodies with yellow bands.
static func _swarm() -> VoxelModel:
	var m := VoxelModel.new()
	var dark := Color(0.16, 0.12, 0.08)
	var band := Color(0.88, 0.66, 0.16)
	for y in range(0, 4):
		var r := 1.6 if y == 0 else (2.4 if y < 3 else 1.8)
		for z in range(-3, 3):
			for x in range(-3, 3):
				if Vector2(x + 0.5, z + 0.5).length() > r:
					continue
				m.set_voxel(Vector3i(x, y, z), band if (x + y + z) % 2 == 0 else dark)
	return m


## A wasp nest: a squat grey paper ball in bands of lighter and darker paper, the dark way in low at its front.
static func _wasp_nest() -> VoxelModel:
	var m := VoxelModel.new()
	var paper := Color(0.7, 0.66, 0.58)
	# A squat ball 6 wide, 4 high, 5 deep, its layers in bands up its sides.
	for y in range(0, 4):
		for z in range(-3, 2):
			for x in range(-3, 3):
				var d := Vector3((x + 0.5) / 3.0, (y - 1.6) / 2.2, (z + 1.0) / 2.6)
				if d.length() <= 1.0:
					m.set_voxel(Vector3i(x, y, z), paper * (1.0 if y % 2 == 0 else 0.84))
	# The dark way in, low at the front.
	m.set_voxel(Vector3i(-1, 0, 1), Color(0.16, 0.14, 0.16))
	m.set_voxel(Vector3i(0, 0, 1), Color(0.2, 0.17, 0.18))
	return m


## A honeycomb: a flat slab of wax, its cells dark dots of honey on top.
static func _honeycomb() -> VoxelModel:
	var m := VoxelModel.new()
	var wax := Color(0.9, 0.7, 0.26)
	for z in range(-2, 2):
		for x in range(-3, 3):
			m.set_voxel(Vector3i(x, 0, z), wax * 0.85)
			var cell := (x + (z & 1)) % 2 == 0
			m.set_voxel(Vector3i(x, 1, z), Color(0.72, 0.44, 0.12) if cell else wax)
	return m


## A clay pot of honey, its golden honey heaped in the mouth and run over the rim at the front.
static func _honey_pot() -> VoxelModel:
	var m := _pot(Color(0.7, 0.4, 0.24))
	var honey := Color(0.92, 0.66, 0.18)
	for z in range(-1, 1):
		for x in range(-1, 1):
			m.set_voxel(Vector3i(x, 4, z), honey)
	m.set_voxel(Vector3i(-1, 5, -1), honey * 1.08)
	m.set_voxel(Vector3i(0, 4, 1), honey)
	m.set_voxel(Vector3i(0, 3, 2), honey * 0.92)
	return m


## A lump of ambergris (animals/whale): grey and waxy, with yellow veins.
static func _ambergris() -> VoxelModel:
	var m := VoxelModel.new()
	var grey := Color(0.56, 0.54, 0.54)
	for y in range(0, 4):
		for z in range(-3, 3):
			for x in range(-4, 4):
				var p := Vector3((x + 0.5) / 3.7, (y + 0.2) / 3.6, (z + 0.5) / 2.9)
				if p.length() > 1.0 + 0.1 * sin(x * 2.1 + z * 1.7):
					continue
				var vein := posmod(x * 2 + z * 3 + y, 7) == 0
				m.set_voxel(Vector3i(x, y, z), Color(0.86, 0.74, 0.44) if vein else grey * (0.82 + 0.09 * y))
	return m


## An incense cake of ambergris and wax in a clay dish, its tip aglow.
static func _incense() -> VoxelModel:
	var m := VoxelModel.new()
	var clay := Color(0.68, 0.38, 0.24)
	for z in range(-3, 3):
		for x in range(-3, 3):
			var r := Vector2(x + 0.5, z + 0.5).length()
			if r > 3.2:
				continue
			m.set_voxel(Vector3i(x, 0, z), clay * 0.86)
			if r > 2.2:
				m.set_voxel(Vector3i(x, 1, z), clay * 1.08)
	var cake := Color(0.86, 0.74, 0.46)
	for y in range(1, 4):
		for z in range(-1, 1):
			for x in range(-1, 1):
				m.set_voxel(Vector3i(x, y, z), cake * (0.88 + 0.06 * y))
	m.set_voxel(Vector3i(0, 4, 0), Color(0.5, 0.42, 0.34))
	return m


## A perfume in a little round pot stoppered with a plug of cord.
static func _perfume() -> VoxelModel:
	var m := VoxelModel.new()
	var clay := Color(0.72, 0.42, 0.28)
	for y in range(0, 4):
		for z in range(-2, 2):
			for x in range(-2, 2):
				if absf(x + 0.5) + absf(z + 0.5) > 2.6 or y in [0, 3] and absf(x + 0.5) + absf(z + 0.5) > 2.2:
					continue
				m.set_voxel(Vector3i(x, y, z), Color(0.62, 0.36, 0.7) if y == 2 else clay * (0.86 + 0.06 * y))
	for z in range(-1, 1):
		for x in range(-1, 1):
			m.set_voxel(Vector3i(x, 4, z), clay * 1.1)
	m.set_voxel(Vector3i(0, 5, 0), Color(0.84, 0.72, 0.5))
	m.set_voxel(Vector3i(-1, 5, -1), Color(0.76, 0.64, 0.42))
	return m


## A round cake of beeswax.
static func _wax_cake() -> VoxelModel:
	var m := VoxelModel.new()
	var wax := Color(0.94, 0.82, 0.44)
	for y in range(0, 2):
		for z in range(-3, 3):
			for x in range(-3, 3):
				if Vector2(x + 0.5, z + 0.5).length() > 2.4:
					continue
				m.set_voxel(Vector3i(x, y, z), wax * (1.06 if y == 1 else 0.9))
	return m


## A smoker: a clay pot with a narrow spout, a wisp of grey smoke over it.
static func _smoker() -> VoxelModel:
	var m := _pot(Color(0.62, 0.36, 0.22))
	for y in range(5, 7):
		m.set_voxel(Vector3i(0, y, 0), Color(0.56, 0.32, 0.2))
	m.set_voxel(Vector3i(0, 7, -1), Color(0.7, 0.7, 0.72))
	m.set_voxel(Vector3i(1, 8, -1), Color(0.78, 0.78, 0.8))
	m.set_voxel(Vector3i(-2, 1, 2), Color(0.95, 0.5, 0.16))
	return m


## A glass jar of jam of colour `c` under a linen cloth tied with cord.
static func _jam(c: Color) -> VoxelModel:
	var m := _bottle(Color(0.55, 0.78, 0.7), c, true)
	for z in range(-2, 2):
		for x in range(-2, 2):
			m.set_voxel(Vector3i(x, 5, z), Color(0.9, 0.86, 0.76))
			if x == -2 or z == 1 or x == 1 or z == -2:
				m.set_voxel(Vector3i(x, 4, z), Color(0.66, 0.5, 0.3))
	return m


## A round honey gingerbread with a white glaze in dots.
static func _gingerbread() -> VoxelModel:
	var m := VoxelModel.new()
	var dough := Color(0.6, 0.36, 0.18)
	for z in range(-3, 3):
		for x in range(-3, 3):
			if Vector2(x + 0.5, z + 0.5).length() > 2.6:
				continue
			m.set_voxel(Vector3i(x, 0, z), dough * 0.85)
			var glaze := (x + z) % 2 == 0 and absi(x) + absi(z) < 4
			m.set_voxel(Vector3i(x, 1, z), Color(0.94, 0.92, 0.86) if glaze else dough)
	return m


## A sea clam lying shut (animals/shellfish): a low rounded shell of `shell`, banded with
## `band` across, its hinge's hump at the back.
static func _clam(shell: Color, band: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(-2, 2):
		for x in range(-2, 3):
			if (absi(x) == 2 and (z == -2 or z == 1)):
				continue
			m.set_voxel(Vector3i(x, 0, z), (band if z == 0 else shell) * 0.85)
			if absi(x) < 2 and z > -2:
				m.set_voxel(Vector3i(x, 1, z), band if z == 0 else shell)
	m.set_voxel(Vector3i(0, 1, -2), shell * 0.9)
	return m


## A freshwater pearl mussel lying long (animals/shellfish): dark brown-black, a little
## sheen of mother-of-pearl at its open lip.
static func _mussel() -> VoxelModel:
	var m := VoxelModel.new()
	var dark := Color(0.24, 0.22, 0.2)
	var lit := Color(0.36, 0.32, 0.27)
	for x in range(-3, 4):
		for z in range(-1, 1):
			if absi(x) == 3 and z == -1:
				continue
			m.set_voxel(Vector3i(x, 0, z), dark)
			if absi(x) < 3:
				m.set_voxel(Vector3i(x, 1, z), lit if z == -1 else dark)
	m.set_voxel(Vector3i(-3, 0, -1), Color(0.86, 0.84, 0.88))
	return m


## A pearl: a little white ball with a pink glimmer.
static func _pearl() -> VoxelModel:
	var m := VoxelModel.new()
	m.set_voxel(Vector3i(0, 0, 0), Color(0.86, 0.82, 0.86))
	m.set_voxel(Vector3i(-1, 0, 0), Color(0.8, 0.76, 0.82))
	m.set_voxel(Vector3i(0, 0, -1), Color(0.8, 0.76, 0.82))
	m.set_voxel(Vector3i(-1, 0, -1), Color(0.74, 0.7, 0.76))
	m.set_voxel(Vector3i(0, 1, 0), Color(0.98, 0.95, 0.96))
	m.set_voxel(Vector3i(-1, 1, -1), Color(0.9, 0.86, 0.9))
	return m


## Shellfish baked open (animals/shellfish): three half shells, each with its orange meat.
static func _baked_clams() -> VoxelModel:
	var m := VoxelModel.new()
	var shell := Color(0.72, 0.62, 0.46)
	var meat := Color(0.9, 0.56, 0.3)
	for at: Vector2i in [Vector2i(-2, -1), Vector2i(2, -2), Vector2i(0, 2)]:
		for z in range(-1, 1):
			for x in range(-1, 1):
				m.set_voxel(Vector3i(at.x + x, 0, at.y + z), shell * 0.85)
		m.set_voxel(Vector3i(at.x, 1, at.y - 1), shell)
		m.set_voxel(Vector3i(at.x - 1, 1, at.y), shell)
		m.set_voxel(Vector3i(at.x, 1, at.y), meat)
		m.set_voxel(Vector3i(at.x - 1, 1, at.y - 1), meat * 0.9)
	return m



## A gold pan lying (tools/gold_pan): a wide shallow round bowl of `wood` (wooden; copper for the
## copper pan), its rim of `rim` a voxel higher, wet grey river sand in its hollow with two flecks of gold.
static func _gold_pan(wood := Color(0.62, 0.42, 0.25), rim := Color(0.74, 0.53, 0.32)) -> VoxelModel:
	var m := VoxelModel.new()
	var sand := Color(0.56, 0.51, 0.41)
	for z in range(-4, 5):
		for x in range(-4, 5):
			var r := Vector2(x, z).length()
			if r > 4.4:
				continue
			m.set_voxel(Vector3i(x, 0, z), wood * 0.85)
			if r > 3.3:
				m.set_voxel(Vector3i(x, 1, z), rim)
			elif r < 2.6:
				m.set_voxel(Vector3i(x, 1, z), sand * (0.92 if (x + z) % 3 == 0 else 1.0))
	m.set_voxel(Vector3i(1, 1, -1), Color(0.98, 0.82, 0.36))
	m.set_voxel(Vector3i(-1, 1, 1), Color(0.9, 0.7, 0.28))
	return m


## Grains of gold (tools/gold_pan): three little yellow lumps.
static func _gold_grain() -> VoxelModel:
	var m := VoxelModel.new()
	var gold := Color(0.95, 0.76, 0.3)
	var lit := Color(1.0, 0.9, 0.5)
	m.set_voxel(Vector3i(0, 0, 0), gold)
	m.set_voxel(Vector3i(0, 1, 0), lit)
	m.set_voxel(Vector3i(-2, 0, 1), gold * 0.9)
	m.set_voxel(Vector3i(1, 0, 2), gold)
	m.set_voxel(Vector3i(2, 0, -1), gold * 0.85)
	return m
