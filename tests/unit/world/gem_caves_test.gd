extends "res://tests/unit/test_case.gd"
## The caves of the coloured gems (docs/systems/world-generation.md): each kind takes the place of a plain cave of its tier
## under its own lands and leaves the regions of the other kinds as they were, its druses stand on the floors of its
## halls alone; a druse is drawn as a model with no place in the textures' atlas (Mat.TILED), each face telling the view in
## layers which cell it is of; the tools that break them; the ornaments made of them, glowing in their gem's colour.

const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const ModelCells := preload("res://src/client/view/models/model_cells.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const MeshFaces := preload("res://src/client/world/mesh_faces.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")

## Each gem and the weakest tool that breaks its druse (the user's pick 3А, 2026-12-23).
const LEAST := {"turquoise": "tools:iron_pickaxe", "emerald": "tools:iron_pickaxe", "amethyst": "tools:iron_pickaxe",
	"topaz": "tools:iron_pickaxe", "ruby": "tools:steel_pickaxe"}
## The ornament made of each.
const WORN := {"turquoise": "tools:turquoise_beads", "emerald": "tools:emerald_ring", "amethyst": "tools:amethyst_pendant",
	"topaz": "tools:topaz_bracelet", "ruby": "tools:ruby_diadem", "crystal": "tools:crystal_pendant"}
const VOXEL := ChunkMesher.NO_MATERIAL
## How many regions each way from the middle of the world are looked over.
const REGIONS := 14


func run() -> void:
	_test_kinds()
	_test_atlas()
	_test_mesh()
	_test_tools()
	_test_ornaments()


## The kinds of the regions of a new world: without the gems' caves each would be what its roll gives (so the caves of a
## world begun before them stay), with them some of the plain caves under their lands are theirs. The halls of each have
## its druses, every one on the floor.
func _test_kinds() -> void:
	var gems := {}
	for gem: String in LEAST:
		var kind := Biomes.named(gem + "_cave")
		var rec: Dictionary = Biomes.of(kind)
		gems[kind] = Mat.index(rec.crystals)
		_check(Mat.IDS[gems[kind]] == "resources:" + gem and kind in Biomes.CAVES_INSTEAD[Biomes.index(rec.instead_of)]
			and not kind in Biomes.CAVES[0] and not kind in Biomes.CAVES[1] and Biomes.of(Biomes.index(rec.instead_of)).tier == rec.tier,
			"a %s cave takes the place of a %s and changes no share of the others" % [gem, rec.instead_of])
	# The settings of a new world; in this one every kind lies within a dozen regions of the middle.
	var settings := {}
	for k: String in WorldGen.DEFAULT_SETTINGS:
		settings[k] = 1
	settings.merge({"caves": 0, "cave_shape": 2, "start": 0}, true)
	var gen := WorldGen.new(160866, 48, settings, false)
	var other := []
	var wrong := []
	var found := {}
	var cell := int(WorldGen.CAVE_REGION)
	for tier in 2:
		for r in REGIONS:
			for rx in range(-r, r + 1):
				for rz in range(-r, r + 1):
					if maxi(absi(rx), absi(rz)) != r:
						continue
					var mid := Vector2i(rx, rz) * cell + Vector2i(cell, cell) / 2
					var was := Biomes.cave(tier, gen._chance(rx, rz, 41 + tier))
					var kind := gen.cave_kind(mid.x, mid.y, tier)
					if not gems.has(kind):
						if kind != was:
							other.append([rx, rz, tier])
						continue
					var rec: Dictionary = Biomes.of(kind)
					var land: String = Biomes.IDS[gen.lay_out(mid.x, mid.y, 1, 1).biome[0]]
					if Biomes.index(rec.instead_of) != was or not rec.under.is_empty() and not land in rec.under:
						wrong.append([rx, rz, tier, land])
					found.get_or_add(kind, []).append(mid)
	_check(other.is_empty(), "the regions of the other kinds are as without the gems' caves: %s" % [other.slice(0, 5)])
	_check(wrong.is_empty(), "a gem's cave lies in place of a plain one, under its own lands: %s" % [wrong.slice(0, 5)])
	for kind: int in gems:
		var druses := 0
		var hanging := 0
		for mid: Vector2i in found.get(kind, []).slice(0, 4):
			if druses > 0:
				break
			var key := WorldData.chunk_key(mid.x, mid.y)
			# The caves are cut with the ground, before anything grows.
			for dx in range(-3, 4):
				for dz in range(-3, 4):
					gen.run(key + Vector2i(dx, dz), WorldGen.TERRAIN)
			for x in range((key.x - 3) * WorldData.CHUNK, (key.x + 4) * WorldData.CHUNK):
				for z in range((key.y - 3) * WorldData.CHUNK, (key.y + 4) * WorldData.CHUNK):
					for y in range(1, gen.sea + 8):
						if gen.world.get_cell(x, y, z) == gems[kind]:
							druses += 1
							var under := gen.world.get_cell(x, y - 1, z)
							hanging += int(not Mat.is_solid(under) or under == gems[kind])
		_check(druses > 0 and hanging == 0, "the halls of a %s have druses, all on the floor (%d, %d not; %d such regions)"
			% [Biomes.IDS[kind], druses, hanging, found.get(kind, []).size()])


## The materials drawn as models (the druses and what falls from the sky) come after the others and take no place in the atlas
## (it holds MOST_MATERIALS, the barks of the trees too); each is told by the colour of what shines in it.
func _test_atlas() -> void:
	var drawn := []
	for m in Mat.COUNT:
		if not Mat.RECORDS[m].models.is_empty():
			drawn.append(m)
	_check(drawn == range(Mat.TILED, Mat.COUNT) and drawn.size() == LEAST.size() + 1 + Phenomena.FALLEN.size(), "the materials drawn as models are the last: %s" % [drawn])
	_check(PixelTextures.tint(Mat.STONE) != Color() and PixelTextures.material_count() < PixelTextures.MOST_MATERIALS
		and Array(PixelTextures.bark_material).filter(func(b: int) -> bool: return b >= 0).min() == Mat.TILED, "the barks follow the textures: %d places of %d taken"
			% [PixelTextures.material_count(), PixelTextures.MOST_MATERIALS])
	for m: int in drawn:
		var tint := PixelTextures.tint(m)
		_check(PixelTextures.texture_of(m) == null and tint != Color(), "%s has no texture but a colour on the map" % Mat.IDS[m])
		if Mat.RECORDS[m].role in Phenomena.FALLEN:
			continue
		var light: Color = Mat.RECORDS[m].light
		_check(absf(angle_difference(tint.h * TAU, light.h * TAU)) < 0.6 or light.s < 0.3,
			"the colour of %s on the map is its light's (%s, %s)" % [Mat.IDS[m], tint.to_html(false), light.to_html(false)])
		var item := Items.get_item(Mat.RECORDS[m].item)
		_check(Mat.index(item.place) == m and VoxelProps.of_item(item, true) != null, "%s broken off lies as a stone of its own and is set down again" % Mat.IDS[m])


## A druse of each gem and a lump of what falls from the sky on a stone floor by a wall, one hanging: every face of a druse knows the middle of its cell, as
## world.gdshader reads it (vertex(), `place`), whatever way it is turned, its crystals glint and its rubble does not; no
## face of the ground round it names a material the atlas does not hold.
func _test_mesh() -> void:
	var kept := MeshFaces.model_cells
	ModelCells.prepare()
	var gems: Array = range(Mat.TILED, Mat.COUNT)
	_check(gems.all(func(m: int) -> bool: return Mat.RECORDS[m].models.size() >= 3 and MeshFaces.model_cells[m].size() == Mat.RECORDS[m].models.size() * 8),
		"each gem has three models or more, eight ways each")
	var w := WorldData.new(8, Vector2i(16, 16))
	var at: Array[Vector3i] = []
	for x in 16:
		for z in 16:
			w.set_cell(x, 0, z, Mat.STONE)
			if z == 0:
				w.set_cell(x, 1, z, Mat.DIRT)
	for k in gems.size():
		for z: int in [1, 4, 5, 9]:
			at.append(Vector3i(k * 2 + 1, 1, z))
			w.set_cell(k * 2 + 1, 1, z, gems[k])
	# In the row of the wall, on top of it, and hanging.
	w.set_cell(14, 5, 12, Mat.STONE)
	for c: Vector3i in [Vector3i(13, 1, 0), Vector3i(8, 2, 0), Vector3i(14, 4, 12)]:
		w.set_cell(c.x, c.y, c.z, gems[0])
		at.append(c)
	var arrays := (ChunkMesher.build_chunk(w, 0, 0, WorldData.CHUNK)[0] as ArrayMesh).surface_get_arrays(0)
	MeshFaces.model_cells = kept
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var uv2s: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var told := {}
	var astray := 0
	var glints := 0
	var dull := 0
	var foreign := {}
	for v in verts.size():
		var word := int(uv2s[v].x)
		if word % 64 != VOXEL:
			for m: int in [word % 64, int(uv2s[v].y) & 63, int(uv2s[v].y) >> 6 & 63, int(uv2s[v].y) >> 12 & 63, int(uv2s[v].y) >> 18 & 63]:
				if m != VOXEL and m >= Mat.TILED:
					foreign[m] = foreign.get(m, 0) + 1
			continue
		var flag := word >> 14
		if flag & (ChunkMesher.ROOM_VOXEL | ChunkMesher.LIGHT_VOXEL) != ChunkMesher.ROOM_VOXEL | ChunkMesher.LIGHT_VOXEL:
			astray += 1
		var high := roundf(uvs[v].y / 8.0)
		var cell := (verts[v] / WorldData.CELL - Vector3(uvs[v].x, high / 8.0 - 0.5, uvs[v].y - high * 8.0))
		var c := Vector3i(cell.floor())
		if (cell - Vector3(c) - Vector3(0.5, 0.5, 0.5)).length() > 0.01 or not c in at:
			astray += 1
		told[c] = true
		glints += int(flag & ChunkMesher.GLINT_VOXEL == ChunkMesher.GLINT_VOXEL)
		dull += int(flag & ChunkMesher.GLINT_VOXEL == 0)
	_check(astray == 0 and told.size() == at.size(), "each face of a druse knows its cell (%d do not, %d druses of %d)" % [astray, told.size(), at.size()])
	_check(glints > 0 and dull > 0, "its crystals glint, its rubble does not (%d, %d)" % [glints, dull])
	_check(foreign.is_empty(), "no face beside a druse names it, for the atlas has no tile of it: %s" % [foreign])


func _test_tools() -> void:
	for gem: String in LEAST:
		var m := Mat.index("resources:" + gem)
		var least := Items.get_item(LEAST[gem])
		var wrong := []
		for id: String in Array(Items.IDS) + [""]:
			var t := Tools.of(id)
			if Tools.can_dig(t, m) != (t.tool == least.tool and t.power >= least.power):
				wrong.append(id)
		_check(wrong.is_empty(), "%s comes to %s and better ones, to nothing else: %s" % [gem, least.id, wrong])
		_check(Lang.t(Tools.lacking(Tools.of("tools:stone_pickaxe"), Mat.RECORDS[m])).contains(Lang.t(Items.title(least.id))),
			"a weaker tool is told which one takes %s" % gem)


## Each ornament glows faintly on the one wearing it, in the colour its gem's druse shines in; it is made of its gem, and
## nothing else in the game is but the pebbles of a mosaic floor: the stones of the far caves are for looks (land-loot rule:
## no step of progress asks for one).
func _test_ornaments() -> void:
	for gem: String in WORN:
		var item := Items.get_item(WORN[gem])
		var light: Color = Mat.RECORDS[Mat.index("resources:" + gem)].light
		_check(Items.worn_glow({item.wear_on: item.id}) == item.id and (Items.cold_light(item.id) as Color).is_equal_approx(light),
			"%s glows worn in the colour of %s" % [item.id, gem])
		var takes := Crafting.RECIPES.filter(func(r: Dictionary) -> bool: return r.needs.has("resources:" + gem)).map(func(r: Dictionary) -> String: return r.makes)
		_check(item.id in takes and takes.all(func(id: String) -> bool: return Items.get_item(id).wear_on != "" or Items.is_pebbles(id)),
			"%s is made into what is worn or laid into a mosaic alone: %s" % [gem, takes])
