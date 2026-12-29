extends "res://tests/unit/test_case.gd"
## The numbers the GDScript side and the shaders both hold (REND-5): the code of a shader is read as
## text and each constant is compared with the GDScript one it mirrors, so changing one side alone
## fails here, not in the picture. Only pairs that are written as `const type NAME = value;`.

const ContentSchema := preload("res://src/shared/content/content_schema.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const WaterMesher := preload("res://src/client/world/water_mesher.gd")
const Tracks := preload("res://src/client/world/tracks.gd")
const Trample := preload("res://src/client/world/trample.gd")
const FogWays := preload("res://src/client/world/fog_ways.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const FireShadows := preload("res://src/client/view/light/fire_shadows.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const WoodShade := preload("res://src/client/world/wood_shade.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")
const VoxelBoards := preload("res://src/client/view/models/voxel_boards.gd")
const Props := preload("res://src/client/game/props.gd")
const SkyView := preload("res://src/client/view/light/sky.gd")
const MainScene := preload("res://src/client/main_scene.gd")
const PlanBlocks := preload("res://src/client/view/marks/plan_blocks.gd")
const FloorShadeMesh := preload("res://src/client/view/light/floor_shade_mesh.gd")
const VoxelShade := preload("res://src/client/view/models/voxel_shade.gd")

const COMMON := "res://shaders/common.gdshaderinc"
const GROUND := "res://shaders/ground.gdshaderinc"
const TREE := "res://shaders/tree_volume.gdshader"
const WORLD := "res://shaders/world.gdshader"
const FLOOR_SHADE := "res://shaders/floor_shade.gdshader"
const GRASS := "res://shaders/grass.gdshader"
const LEAVES := "res://shaders/leaves.gdshader"
const WATER := "res://shaders/water.gdshader"
const FOUND := "res://shaders/found_glow.gdshader"
const TRODDEN := "res://shaders/trample.gdshaderinc"
const WAYS := "res://shaders/fog_ways.gdshaderinc"


func run() -> void:
	var common := FileAccess.get_file_as_string(COMMON)
	var ground := FileAccess.get_file_as_string(GROUND)
	var tree := FileAccess.get_file_as_string(TREE)
	var land := FileAccess.get_file_as_string(WORLD)
	_check(common != "" and ground != "" and tree != "" and land != "", "the shader files are read")
	_pair(common, "ATLAS_COLUMNS", PixelTextures.TILES, "the terrain atlas's columns")
	_pair(common, "ATLAS_ROWS", PixelTextures.ROWS, "the terrain atlas's rows")
	_marks(common, land)
	_borders(land)
	_pair(common, "SWASH_REACH", WaterMesher.SWASH_REACH, "the surf's reach")
	_pair(ground, "PRINT_MAP", Tracks.MAP, "the prints' map size")
	_pair(ground, "PRINT_SHORT", Tracks.SHORT, "the b of a print on a house's floor")
	_pair(ground, "PRINT_SHORT_LIFE", Tracks.SHORT_LIFE, "the life of a print on a house's floor")
	_pair(ground, "PRINT_KEPT", Tracks.KEPT, "the b of a print of a trail")
	_pair(ground, "PRINT_LAND", Tracks.LAND, "the b of the mark of a landing")
	_pair(tree, "WOOD_AT", TreeVolumes.WOOD_AT, "the wood's row in a tree's ramp")
	_pair(land, "WOOD_REACH", WoodShade.REACH, "the columns a trunk's shadow reaches")
	_pair(land, "WOOD_LONG", WoodShade.LONG, "the first code of a lying log's mark")
	_pair(land, "WOOD_OUT", WoodShade.OUT, "how far the thickest trunk's shadow goes")
	_pair(land, "WOOD_OUT_MIN", WoodShade.OUT_MIN, "how far the thinnest trunk's shadow goes")
	_pair(land, "WOOD_OUT_BY", WoodShade.OUT_BY, "how much farther a thicker trunk's shadow goes")
	_pair(land, "WOOD_PALE", WoodShade.PALE, "how pale the thinnest trunk's shadow is")
	_pair(land, "WOOD_PALE_BY", WoodShade.PALE_BY, "how much darker a thicker trunk's shadow is")
	_pair(land, "CONTACT_REACH", WoodShade.WALL, "how far a wall's contact shadow goes")
	var life := _list(ground, "PRINT_LIFE")
	_check(life.size() == Tracks.LIFE.size() and _same_list(life, Tracks.LIFE), "the prints' lifetimes: %s" % [life])
	_pair(common, "LIGHT_FALLOFF", FireShadows.FALLOFF, "the fire light's falloff")
	_pair(common, "LIGHT_RANGE_CODE", PixelView.RANGE_CODE, "the range a light's specular carries")
	_pair(land, "SHADED_VOXEL", ChunkMesher.SHADED_VOXEL, "the flag of a voxel its model shades")
	_pair(land, "ROOM_VOXEL", ChunkMesher.ROOM_VOXEL, "the flag of a thing in a room")
	_pair(land, "LIGHT_VOXEL", ChunkMesher.LIGHT_VOXEL, "the flag of a light set down or hung")
	_pair(land, "CONTOUR", ChunkMesher.CONTOUR, "the flag of a strip of a thing's contour")
	_pair(land, "CONTOUR_DOWN", VoxelContour.DOWN, "a strip's way down")
	_pair(land, "CONTOUR_LOOKS", VoxelContour.LOOKS, "the first bit of the views a strip is shown in")
	_pair(land, "CONTOUR_STEPPED", VoxelContour.STEPPED, "a strip over another a step out")
	_found_glow(land)
	_pair(land, "SHADE_SHAPE", ChunkMesher.SHADE_SHAPE, "the bits of a contact shadow's shape")
	# The shade of what is set down falls off as the walls' own, so that a chest's and a wall's meet without a seam.
	var laid := FileAccess.get_file_as_string(FLOOR_SHADE)
	_pair(laid, "CONTACT_REACH", VoxelShade.STEPS, "the steps of the shade on the floor")
	for name: String in ["CONTACT_REACH", "CONTACT_DARK", "CONTACT_SKY"]:
		_pair(laid, name, _number(land, name), "the walls' contact shadow (world.gdshader)")
	_pair(laid, "WILD_UV", FloorShadeMesh.WILD_UV, "the mark of natural ground")
	var water := FileAccess.get_file_as_string(WATER)
	_pair(water, "WEED_WINTER", SkyView.LEAF_AMOUNT[Clock.WINTER], "the trees' leaves with no duckweed left")
	var grass := FileAccess.get_file_as_string(GRASS)
	_pair(grass, "PLANT_ROW", PixelTextures.PLANT_ROW, "the plants in a row of their texture")
	var trodden := FileAccess.get_file_as_string(TRODDEN)
	var ways := FileAccess.get_file_as_string(WAYS)
	_pair(ways, "TRAMPLE_MAP", Trample.MAP, "the trodden grass's map size")
	_pair(ways, "TRAMPLE_TICKS", Trample.TICKS, "the ticks a second of the trodden grass's clock")
	_pair(ways, "WAYS_TEXELS", FogWays.TEXELS, "the texels a unit of the map of the fog's parted ways")
	_pair(ways, "WAYS_MAP", FogWays.MAP, "that map's size")
	_pair(ways, "WAYS_OPEN", FogWays.OPEN, "how long the fog takes to part")
	_pair(ways, "WAYS_HOLD", FogWays.HOLD, "how long it stays parted")
	_pair(ways, "WAYS_LIFE", FogWays.LIFE, "when it has closed again")
	_pair(trodden, "TRAMPLE_DIRS", Trample.DIRS, "the ways trodden grass is pushed")
	_pair(trodden, "TRAMPLE_LIFE", Trample.LIFE, "how long trodden grass takes to stand up")
	# The turn of a column in a rare phenomenon's bloom (Clock.bloom_place): the numbers of the shader's hash are those
	# of the clock's, or the flowers drawn are not the ones that can be picked.
	var shown := _numbers(_body(grass, "float bloom_place("))
	var ruled := _numbers(_body(FileAccess.get_file_as_string("res://src/shared/game/nature/clock.gd"), "static func bloom_place("))
	_check(shown.size() == 7 and shown.all(func(n: String) -> bool: return n in ruled), "the bloom's hash: the shader's %s, the clock's %s" % [shown, ruled])
	_pair(grass, "SUN_VIEWS", Plants.SUN_VIEWS, "the ways round a sunflower's head is drawn")
	_copies(land)
	_late(land)


## The copies the game makes of the ground's and the leaves' shaders by changing lines of their text: each change finds its
## place (the blueprint's ghost stood solid and untinted from #1758 on: the line it is laid before had another one after it).
func _copies(land: String) -> void:
	var ghost: String = PlanBlocks.ghost_shader().code
	_check(PlanBlocks.ghost_shader() == PlanBlocks.ghost_shader(), "the ghosts share one shader: a copy is built anew, 7 s on a Mali phone")
	for put: String in ["cull_back, blend_mix, depth_draw_always;", "uniform vec4 ghost_tint;", "gt.rgb * 0.6, gt.a);", "\tALPHA = ghost_alpha;"]:
		_check(ghost.contains(put), "the blueprint's ghost is drawn with `%s`" % put)
	_check(land.contains("\nstencil_mode write") and not ghost.contains("\nstencil_mode write"), "the blueprint's ghost marks no stencil")
	var low: String = MainScene.low_variant(load(WORLD)).code
	_check(low.contains("\nstencil_mode write, compare_always, 2;"), "low things are marked low")
	var bush: String = MainScene.bush_variant(load(LEAVES)).code
	_check(bush.contains("\nstencil_mode write, compare_always, 2;") and bush.contains("const bool LOW_PLANT = true;")
		and not bush.contains("shadows_disabled"), "bushes are marked low and take their shadow")


## What the ground's fragment() asks after its loops about snow and puddles is a number asked anew: a yes or no held through
## the loops is lost on a phone's Adreno 840, and no renderer here draws that wrong (rendering/pitfalls.md).
func _late(land: String) -> void:
	var from := land.find("\tsnow = anew(snow);", land.find("void fragment() {"))
	var late := land.substr(from, land.find("\n}\n", from) - from)
	_check(land.contains("if (anew(leafy) > 0) {"), "whether leaves may lie is asked anew")
	_check(from > 0 and late.contains("if (puddles.x > 0.0 && anew(floods) > 0) {"), "the puddles' place is asked anew")
	var held := RegEx.create_from_string("\\b(snowed|snowy|lined)\\b").search(late)
	_check(held == null, "after its loops the ground asks for `%s`, found out before them" % [held.get_string() if held != null else ""])


## The marks of the ground, of ores, beds, winter's snow, lands and a thing's boards, and those of wear on what is laid: the
## kinds by name in the data, by number in the shader, by rows in their picture.
func _marks(common: String, land: String) -> void:
	_pair(common, "ATLAS_MARKS", PixelTextures.MARKS_ROWS, "the rows of the marks under the atlas's tiles")
	_pair(land, "MARKS_SHIFT", Mat.MARKS_SHIFT, "the bits of a material's kind of marks")
	for kind: String in ["soil", "turf", "moss", "basalt", "bed"]:
		_pair(land, "MARKS_" + kind.to_upper(), Mat.MARKS.find(kind), "the marks of %s" % kind)
	_pair(land, "MARKS_ORES", Mat.MARKS.find("copper"), "the first kind of ore")
	_pair(land, "ORES", Mat.MARKS.find("bed") - Mat.MARKS.find("copper"), "the kinds of ore")
	var capped := 0
	for kind: String in ["soil", "turf", "moss", "snow", "salt", "mycelium"]:
		capped |= 1 << Mat.MARKS.find(kind)
	_pair(land, "MARKS_CAPPED", capped, "the kinds whose sides keep the top's colour along their upper edge")
	_check(ContentSchema.SCHEMAS.materials.marks.values == Mat.MARKS and Mat.MARKS.size() <= roundi(_number(land, "MARKS_SNOWFALL")),
		"the kinds of marks a material may name")
	_check(ContentSchema.SCHEMAS.biomes.marks.values == Biomes.MARKS, "the kinds of marks a land may strew")
	# The picture: the walls' layers, the kinds of ground, the ores, the snowfall and the beds, the boards, the lands, the slabs' tops.
	var tall := roundi(_number(land, "MARKS_TALL"))
	var ores := Mat.MARKS.find("copper")
	var drawn := Vector2i(PixelTextures.TILE * PixelTextures.TILES, 16 + tall * (ores - 1)
		+ roundi(_number(land, "ORES") * _number(land, "ORE_TALL")) + tall * 2 + 16 + tall * (Biomes.MARKS.size() - 1) + 32)
	var picture := Content.picture(PixelTextures.MARKS_PICTURE)
	_check(picture != null and picture.get_size() == drawn and drawn.y == PixelTextures.TILE * PixelTextures.MARKS_ROWS,
		"the picture of the marks has rows for every kind: %s" % drawn)
	_check(ContentSchema.SCHEMAS.materials.wear.values == Mat.WEARS, "the kinds of wear a material may name")
	for kind: String in ["wood", "tile", "stone", "lime", "metal", "block"]:
		_pair(land, "WEAR_" + kind.to_upper(), Mat.WEARS.find(kind), "the wear of %s" % kind)
	_pair(land, "WEAR_SHIFT", Mat.WEAR_SHIFT, "the bits of a material's kind of wear")
	_pair(land, "WEAR_HIGH", Mat.WEAR_HIGH, "the third bit of its kind of wear")
	for kind in range(1, Mat.WEARS.size()):
		_pair(land, "WEAR_" + Mat.WEARS[kind].to_upper(), kind, "the wear of %s" % Mat.WEARS[kind])
		_check((Mat._wear_bits(kind) >> Mat.WEAR_SHIFT & 3 | Mat._wear_bits(kind) >> Mat.WEAR_HIGH & 4) == kind
			and Mat._wear_bits(kind) & (31 << Mat.MARKS_SHIFT) == 0, "the wear of %s is read as it was put, beside the marks" % Mat.WEARS[kind])
	_pair(land, "BOARD_ROWS", VoxelBoards.FIRST_ROWS, "the rows a board is told by")
	_pair(land, "THING_NUMBER", 1.0 / Props.WEAR_SCALE, "how a thing's age is told by its scale")
	_pair(land, "WEAR_STEPS", WorldData.WEAR_STEPS, "the steps a thing wears in")


## The glow round a storage found (FoundGlow, found_glow.gdshader) goes out of the thing by the strips of its contour, as
## the ground's shader takes them (`land`).
func _found_glow(land: String) -> void:
	var glow := FileAccess.get_file_as_string(FOUND)
	_pair(glow, "CONTOUR_DOWN", VoxelContour.DOWN, "a strip's way down in the glow")
	_pair(glow, "CONTOUR_LOOKS", VoxelContour.LOOKS, "the first bit of the views in the glow")
	_pair(glow, "CONTOUR_STEPPED", VoxelContour.STEPPED, "a strip over another in the glow")
	var way := "vec2 contour_way("
	_check(_body(glow, way) != "" and _body(glow, way) == _body(land, way), "the glow goes out of a thing the way its contour does")
	var from := glow.find("	int word")
	var lines := Array(glow.substr(from, glow.find("	// COLOR.g 1") - from).split("\n", false))
	var theirs := land.replace("!IN_SHADOW_PASS && ", "")
	var apart := lines.filter(func(line: String) -> bool: return not theirs.contains(line.strip_edges()))
	_check(lines.size() > 12 and apart.is_empty(), "and is shown where its contour is: %s" % [apart])


## The looks of the borders between two grounds: by name in the data, by their place in the shader's table; every natural
## ground has one of its own, so that no two of them meet along the cells.
func _borders(land: String) -> void:
	_pair(land, "BORDER_SHIFT", Mat.BORDER_SHIFT, "the bits of a ground's look of borders")
	_pair(land, "BORDER_HIGH", Mat.BORDER_HIGH, "the fourth bit of its look of borders")
	_pair(land, "BORDER_WAVES", Mat.BORDERS.find("waves"), "the borders of a path")
	_pair(land, "BORDER_LAID", Mat.BORDERS.find("laid"), "the borders of what is laid by hand")
	_check(land.contains("const int BORDERS[%d] = " % Mat.BORDERS.size()), "the shader's table has every look of borders")
	_check(_number(land, "BORDER_STEP") > _number(land, "NO_MATERIAL"), "a step of priority is over every material's number")
	for look in Mat.BORDERS.size():
		var bits := Mat._border_bits(look)
		_check((bits >> Mat.BORDER_SHIFT & 7 | bits >> Mat.BORDER_HIGH & 8) == look and bits & ~(7 << Mat.BORDER_SHIFT | 1 << 18) == 0,
			"the look %s is read as it was put" % Mat.BORDERS[look])
	var straight := []
	for r: Dictionary in Mat.RECORDS:
		if r.marks != "none" and r.role != "ore" and Mat.border_of(r) == Mat.BORDERS.find("laid"):
			straight.append(r.id)
	_check(straight.is_empty(), "every natural ground's borders have a look of their own: %s" % [straight])


## The text of the function of `code` whose head begins with `head`, up to its first empty line.
func _body(code: String, head: String) -> String:
	var from := code.find(head)
	var to := code.find("\n\n", from)
	return code.substr(code.find("\n", from), to - code.find("\n", from)) if from >= 0 else ""


## The whole numbers in `code`, as texts, without a shader's `u`.
func _numbers(code: String) -> Array:
	var re := RegEx.new()
	re.compile("\\b(\\d+)u?\\b(?!\\.)")
	return re.search_all(code).map(func(m: RegExMatch) -> String: return m.get_string(1))


## `const <type> NAME = <number>;` of shader `code`: the number, or NAN when it is not there.
func _number(code: String, name: String) -> float:
	var re := RegEx.new()
	re.compile("const\\s+(?:int|float)\\s+%s\\s*=\\s*(-?[0-9.]+)\\s*;" % name)
	var m := re.search(code)
	return float(m.get_string(1)) if m != null else NAN


## `const <type>[n] NAME = <type>[](a, b, ...)` or `vec4(a, b, ...)`: the numbers.
func _list(code: String, name: String, kind := "float") -> Array:
	var re := RegEx.new()
	re.compile("const\\s+\\w+\\s+%s(?:\\[\\d+\\])?\\s*=\\s*(?:%s)(?:\\[\\])?\\(([^)]*)\\)" % [name, kind])
	var m := re.search(code)
	var out := []
	if m != null:
		for part in m.get_string(1).split(","):
			out.append(float(part.strip_edges()))
	return out


func _same_list(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if not is_equal_approx(float(a[i]), float(b[i])):
			return false
	return true


func _pair(code: String, name: String, value: float, what: String) -> void:
	var got := _number(code, name)
	_check(not is_nan(got) and is_equal_approx(got, value), "%s: the shader's %s is %s, the code's %s" % [what, name, got, value])
