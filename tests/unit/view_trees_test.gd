extends "res://tests/unit/test_case.gd"
## The trees' view: tree, bush and sapling volumes, their seasons and regrowth, the fitted looks.

const SunRays := preload("res://src/client/view/sun_rays.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const TreeVolumeShader := preload("res://shaders/tree_volume.gdshader")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const TreeFit := preload("res://tools/tree_fit.gd")
const Trunks := preload("res://src/client/world/trunk_mesher.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const CrownSnow := preload("res://src/client/view/crown_snow.gd")
const BarkHang := preload("res://src/client/view/bark_hang.gd")


func run() -> void:
	_test_tree_volumes()
	_test_conifer_volumes()
	_test_broadleaf_volumes()
	_test_willow_palm_volumes()
	_test_bush_volumes()
	_test_young_volumes()
	_test_sapling_volumes()
	_test_volume_seasons()
	_test_fruit_cards()
	_test_volume_regrow()
	_test_tree_fit()
	_test_sun_spots()
	_test_crown_snow()
	_test_crowns_ordered()
	_test_crowns_shaded()
	_test_hung_on_trunks()


## The trees drawn in 3D (TreeVolumes): their files are read when the materials are given; a
## chunk's oak is one mesh of its look's quads and stands among the chunk's standing trees (a
## felled one falls, TreeHits.fall); the species' ramps lie in the drawings' atlas; the shadows'
## copy defines CASTER; the custom channels are floats (as halves the Compatibility renderer reads
## two values of four: the spruce went dark, 2026-11-28).
func _test_tree_volumes() -> void:
	var oak := -1
	for i in Trees.SPECIES.size():
		if Trees.SPECIES[i].id == "plants:oak":
			oak = i
	_check(oak >= 0, "the oak is a species")
	if oak < 0:
		return
	var mat := ShaderMaterial.new()
	mat.shader = TreeVolumeShader
	var wood := ShaderMaterial.new()
	wood.shader = TreeVolumes.variant(TreeVolumeShader, ["TUBES"])
	var outline := ShaderMaterial.new()
	outline.shader = TreeVolumes.variant(TreeVolumeShader, ["TUBES", "OUTLINE"])
	wood.next_pass = outline
	TreeVolumes.looks.clear()
	TreeVolumes.use_materials([mat, wood])
	var ms := TreeVolumes.materials()
	_check(ms.size() == 3 and ms[0] == mat and ms[1] == wood and ms[2] == outline,
		"the 3D trees' materials are theirs and the next passes")
	_check(TreeVolumes.takes(oak), "the materials given, the oak's 3D looks are read")
	_check(mat.get_shader_parameter("codes") != null and outline.get_shader_parameter("codes") != null,
		"the materials, next passes too, are given the drawings")
	# Every species with 3D looks has its ramp row in the drawings' atlas under them (no other texture: the
	# pictures' atlas, which held them, is gone): its leaves' steps, its bark's, its cut wood's from WOOD_AT.
	var codes: Image = (mat.get_shader_parameter("codes") as Texture2D).get_image() \
		if mat.get_shader_parameter("codes") != null else null
	var ramps_y := int(mat.get_shader_parameter("ramps_y"))
	var p: Dictionary = Trees.SPECIES[oak].pictures
	_check(codes != null and TreeVolumes.ramp_rows.size() == TreeVolumes.looks.size()
		and int(mat.get_shader_parameter("bush_ramps_y")) == ramps_y + TreeVolumes.ramp_rows.size()
		and codes.get_height() >= ramps_y + TreeVolumes.ramp_rows.size(),
		"each 3D species has a ramp row under the drawings, the bushes' after them")
	if codes != null and TreeVolumes.ramp_rows.has(oak):
		var row := ramps_y + int(TreeVolumes.ramp_rows[oak])
		_check(codes.get_pixel(0, row).is_equal_approx(p.leaves[0]) and codes.get_pixel(7, row).is_equal_approx(p.bark[0])
			and codes.get_pixel(TreeVolumes.WOOD_AT, row).is_equal_approx(p.wood[0])
			and codes.get_pixel(TreeVolumes.BLOSSOM_AT, row).a == 0.0,
			"the oak's ramp row: its leaves, its bark, its cut wood, no blossom")
	# A species with its own autumn colour (look.yaml `autumn`) keeps it at AUTUMN_AT; one without (the spruce) none.
	var maple: int = Trees.SPECIES.map(func(s: Dictionary) -> String: return s.id).find("plants:maple")
	var spruce: int = Trees.SPECIES.map(func(s: Dictionary) -> String: return s.id).find("plants:spruce")
	if codes != null and TreeVolumes.ramp_rows.has(maple) and TreeVolumes.ramp_rows.has(spruce):
		var mp: Dictionary = Trees.SPECIES[maple].pictures
		_check(not (mp.autumn as Array).is_empty() and codes.get_pixel(TreeVolumes.AUTUMN_AT,
			ramps_y + int(TreeVolumes.ramp_rows[maple])).is_equal_approx(mp.autumn[0])
			and codes.get_pixel(TreeVolumes.AUTUMN_AT, ramps_y + int(TreeVolumes.ramp_rows[spruce])).a == 0.0,
			"the maple's ramp row keeps its own autumn colour, the spruce's none")
	else:
		_check(false, "the maple and the spruce are drawn in 3D")
	_check(not TreeVolumeShader.code.contains("uniform sampler2D frames"), "the 3D trees' shader takes no pictures' atlas")
	_check(codes != null and codes.get_width() <= TreeVolumes.ATLAS_W and codes.get_height() <= TreeVolumes.ATLAS_W,
		"the 3D trees' atlas fits ATLAS_W both ways (a phone's GPU takes it)")
	# A look's crown (cards, core) and wood (tubes) apart, as the file has them: the wood is drawn by its own
	# material, its outline round all of it.
	var apart := true
	for lk: Dictionary in TreeVolumes.looks[oak]:
		for k in 2:
			var cu: PackedFloat32Array = lk.parts[k].custom
			for c in range(0, cu.size(), 4):
				apart = apart and (int(cu[c]) % 8 in [4, 5]) == (k == 1)
		apart = apart and lk.parts[0].quads + TreeVolumes.wood_quads(lk) == lk.quads
	_check(apart, "the 3D trees' looks are their crowns' quads and their wood's apart")
	# Its stumps (one a look, each cut over its foot, its wood ending with the cut's face and the cushion of snow on
	# it) and its pieces of wood (p3d_wood.py), and a look's wood ends with the face of its cut, drawn while the tree
	# falls.
	var cuts := TreeVolumes.stumps.get(oak, []) as Array
	var stumped: bool = cuts.size() == TreeVolumes.looks[oak].size()
	for lk: Dictionary in TreeVolumes.looks[oak]:
		var wcu: PackedFloat32Array = lk.parts[1].custom
		stumped = stumped and wcu.size() >= 4 and int(wcu[wcu.size() - 4]) % 8 == 5
	for st: Dictionary in cuts:
		var wcu: PackedFloat32Array = st.parts[1].custom
		stumped = stumped and wcu.size() >= 20 and int(wcu[wcu.size() - 20]) % 8 == 5
		stumped = stumped and int(wcu[wcu.size() - 4]) == 8 * TreeVolumes.CUSHION_BIT
		stumped = stumped and float(st.get("cut", 0.0)) > 0.0 and st.parts[0].quads == 0
	_check(stumped, "the oak's 3D stumps are cut over their feet, each look's wood ends with its cut's face")
	_check((TreeVolumes.pieces.get(oak, {}) as Dictionary).size() == 3, "the oak's 3D pieces: a log, a fallen and a broken trunk")
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	Growth.place(w, 8, 1, 8, oak, 1.0)
	var col := Vector2i(8, 8)
	var i := Growth.standing_look(w, col)
	_check(i >= 0, "the oak stands")
	var mesh := TreeVolumes.build(w, 0, 0)
	_check(mesh != null and i >= 0 and mesh.get_surface_count() == 2
		and mesh.surface_get_array_len(0) == TreeVolumes.looks[oak][i].parts[0].quads * 4
		and mesh.surface_get_array_len(1) == TreeVolumes.wood_quads(TreeVolumes.looks[oak][i]) * 4,
		"a chunk's oak is its look's quads, its crown's and its wood's, 4 corners a quad")
	if mesh != null and mesh.get_surface_count() == 2:
		_check(mesh.surface_get_material(0) == mat and mesh.surface_get_material(1) == wood,
			"the 3D trees' crowns and wood are drawn by their materials")
		for k in 2:
			var fmt := mesh.surface_get_format(k)
			_check((fmt >> Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) & Mesh.ARRAY_FORMAT_CUSTOM_MASK == Mesh.ARRAY_CUSTOM_RGBA_FLOAT
				and (fmt >> Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) & Mesh.ARRAY_FORMAT_CUSTOM_MASK == Mesh.ARRAY_CUSTOM_RGBA_FLOAT,
				"the 3D trees' custom channels are floats")
		var foot := Vector3(col.x + 0.5, 1.0, col.y + 0.5) * TreeVolumes.CELL
		_check(mesh.custom_aabb.grow(0.01).has_point(foot), "the chunk's 3D trees' box holds the oak's foot")
	var standing := TreeVolumes.standing(w, 0, 0)
	_check(standing.size() == 1 and standing.has(col) and int(standing[col][0]) == i
		and (standing[col][1] as Vector3).is_equal_approx(Vector3(col.x + 0.5, 1.0, col.y + 0.5) * TreeVolumes.CELL),
		"the oak is among the chunk's standing trees, its look and foot as drawn")
	# Its shadow from its look's lighter copy (tools/art/trees/src/export_shade.py): one surface, fewer quads.
	var pair := TreeVolumes.build_pair(w, 0, 0)
	var lk: Dictionary = TreeVolumes.looks[oak][maxi(i, 0)]
	var shade_quads: int = lk.shade[0].quads + lk.shade[1].quads
	_check(pair[1] != null and pair[1].get_surface_count() == 1
		and pair[1].surface_get_array_len(0) == shade_quads * 4 and shade_quads < lk.quads / 2,
		"a chunk's oak casts its shadow from its look's lighter copy, under half its quads")
	# The lights' shadow from its low part (TreeVolumes.LOW_CUT): its quads that reach under the cut, fewer still.
	var low_quads: int = lk.low[0].quads + lk.low[1].quads
	var under := true
	for part: Dictionary in lk.low:
		var pos: PackedVector3Array = part.pos
		under = under and pos.size() == part.quads * 4 and (part.custom as PackedFloat32Array).size() == pos.size() * 4 \
			and (part.spheroid as PackedFloat32Array).size() == pos.size() * 4
		for q in part.quads:
			var lo := minf(minf(pos[q * 4].y, pos[q * 4 + 1].y), minf(pos[q * 4 + 2].y, pos[q * 4 + 3].y))
			under = under and lo < TreeVolumes.LOW_CUT
	_check(pair.size() == 3 and pair[2] != null and pair[2].surface_get_array_len(0) == low_quads * 4
		and low_quads > 0 and low_quads < shade_quads and under,
		"the lights' shadow of the oak is its shadow's low part alone: %d of %d quads" % [low_quads, shade_quads])
	# REND-103: drawn a step at a time (a fir_sp beside it), the same meshes as at once.
	var fir_sp := -1
	for k in Trees.SPECIES.size():
		if Trees.SPECIES[k].id == "plants:fir_sp":
			fir_sp = k
	if TreeVolumes.takes(fir_sp):
		Growth.place(w, 20, 1, 20, fir_sp, 1.0)
	var whole := TreeVolumes.build_pair(w, 0, 0)
	var job := TreeVolumes.start_pair(w, 0, 0)
	var steps := 0
	while not TreeVolumes.step_pair(job, 0):
		steps += 1
	var stepped := TreeVolumes.finish_pair(job)
	_check(steps >= 1 and stepped[0] != null and whole[0] != null
		and stepped[0].surface_get_array_len(0) == whole[0].surface_get_array_len(0)
		and stepped[1].surface_get_array_len(0) == whole[1].surface_get_array_len(0),
		"a chunk's trees laid a tree a step make the same meshes as laid at once (%d steps)" % steps)
	# Drawn again for the leaves exactly when its trees look otherwise bare (an oak may keep its dry leaves).
	var was_stage := TreeVolumes.stage
	TreeVolumes.stage = TreeVolumes.LEAVES_GONE
	var bare := TreeVolumes.build_pair(w, 0, 0)
	TreeVolumes.stage = was_stage
	var differs: bool = bare[0] == null or bare[0].get_surface_count() != whole[0].get_surface_count() \
		or bare[0].surface_get_array_len(bare[0].get_surface_count() - 1) != whole[0].surface_get_array_len(whole[0].get_surface_count() - 1) \
		or bare[0].surface_get_array_len(0) != whole[0].surface_get_array_len(0)
	_check(TreeVolumes.changes_with_leaves(w, 0, 0) == differs,
		"a chunk is drawn again for the leaves when they change how it looks (%s)" % differs)
	var conifers := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			conifers.set_cell(x, 0, z, Mat.STONE)
	if TreeVolumes.takes(fir_sp):
		Growth.place(conifers, 8, 1, 8, fir_sp, 1.0)
	_check(not TreeVolumes.changes_with_leaves(conifers, 0, 0) and not TreeVolumes.has_picked_fruit(w, 0, 0),
		"a chunk of spruces is not drawn again for the leaves, nor one with no tree picked for the fruit")
	var light := true
	for sp: int in TreeVolumes.looks:
		for one: Dictionary in TreeVolumes.looks[sp]:
			light = light and one.shade != one.parts \
				and one.shade[0].quads + one.shade[1].quads \
				< one.quads + (one.core.quads if one.has("core") else 0)
			light = light and (one.shade[0].spheroid as PackedFloat32Array).size() == one.shade[0].pos.size() * 4
	_check(light, "every grown 3D tree's look has its shadow's lighter copy (export_shade.py run after the exports)")
	# The light trees (Settings `light_trees`, weak phones): a tree in leaf draws its wood from its shadow's copy and
	# without the outline pass, its crown as it is; all back as it was when the setting goes.
	var wood_len := func(m: ArrayMesh) -> int: return m.surface_get_array_len(m.get_surface_count() - 1)
	_check(TreeVolumes.set_light(true) and wood.next_pass == null and TreeVolumes.materials().has(outline)
		and wood.get_shader_parameter("whole_wood") == true,
		"the light trees leave the wood's outline pass out, its material kept for its values, the wood drawn whole")
	var lit := TreeVolumes.build_pair(w, 0, 0)
	_check(lit[0] != null and lit[0].get_surface_count() == whole[0].get_surface_count()
		and lit[0].surface_get_array_len(0) == whole[0].surface_get_array_len(0)
		and wood_len.call(lit[0]) < wood_len.call(whole[0]) * 0.7
		and lit[1].surface_get_array_len(0) == whole[1].surface_get_array_len(0),
		"the light trees draw the wood lighter (%d of %d corners), the crowns and the shadow as they were" % [
			wood_len.call(lit[0]), wood_len.call(whole[0])])
	TreeVolumes.use_materials([mat, wood])
	_check(wood.next_pass == null and TreeVolumes.light_wood and wood.get_shader_parameter("whole_wood") == true,
		"the materials given again keep the light trees")
	var again := not TreeVolumes.set_light(true)
	var off := TreeVolumes.set_light(false)
	var back := TreeVolumes.build_pair(w, 0, 0)
	_check(again and off and wood.next_pass == outline and wood_len.call(back[0]) == wood_len.call(whole[0])
		and wood.get_shader_parameter("whole_wood") == false,
		"the light trees off: the outline and the whole wood back (%s %s %s %d of %d)" % [again, off,
			wood.next_pass == outline, wood_len.call(back[0]), wood_len.call(whole[0])])
	var caster := TreeVolumes.caster(TreeVolumeShader)
	_check(caster.code.contains("shader_type spatial;\n#define CASTER") and caster.code.count("#define CASTER") == 1,
		"the 3D trees' shadows' copy defines CASTER")
	_check(outline.shader.code.contains("shader_type spatial;\n#define TUBES\n#define OUTLINE"),
		"the 3D trees' wood's outline copy defines TUBES and OUTLINE")
	TreeVolumes.use_materials([])


## The young trees drawn in 3D (step 5 of the pseudo-3D trees, export_p3d.py --young): every species with 3D looks
## that grows from a sapling has its young looks, one a variant, each with its stem (tubes: the young acacia's thinned
## under TUBE_MIN_R and was lost, 2026-11-29); a young tree (Growth.place_young over its sapling's record) is drawn by
## its variant's young look, its stem and crown left out of the trunk mesher and Foliage (Trunks.young_drawn),
## which draw those of a species without young looks (a mod's). Each tree grows its own height (Growth.own_scale, the user's
## pick 3Б): its corners that much farther from its foot, its normals only turned, the step told the shader in COLOR's
## alpha beside its turn, the shader's numbers Growth's.
func _test_young_volumes() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = TreeVolumeShader
	var wood := ShaderMaterial.new()
	wood.shader = TreeVolumes.variant(TreeVolumeShader, ["TUBES"])
	TreeVolumes.use_materials([mat, wood])
	var oak := Trees.index("plants:oak")
	_check(oak >= 0 and TreeVolumes.takes(oak), "the oak is drawn in 3D")
	if oak < 0 or not TreeVolumes.takes(oak):
		TreeVolumes.use_materials([])
		return
	for sp: int in TreeVolumes.looks:
		var s: Dictionary = Trees.SPECIES[sp]
		if s.get("dead", false):
			_check(not TreeVolumes.young.has(sp), "%s grows from no sapling: no young look" % s.id)
			continue
		var stems := TreeVolumes.young.has(sp) and (TreeVolumes.young[sp] as Array).size() == TreeLooks.YOUNG_VARIANTS
		var palm: bool = s.shape == "palm"
		var width := true
		for lk: Dictionary in TreeVolumes.young.get(sp, []):
			stems = stems and lk.parts[0].quads > 0 and lk.parts[1].quads > 0
			# Its trunk drawn twice as wide as the mockup draws it (export_p3d.YOUNG_STEM, the user's ask of
			# 2026-11-29); a palm's, a thick tube lit and outlined by its own radius, as the mockup draws it (the
			# user's pick: as it was; its faces' chords 0.88-0.97 of the round tube's).
			width = width and stems and (_stem_grow(lk.parts[1], true) < 1.1 if palm else _stem_grow(lk.parts[1]) > 1.9)
		_check(stems, "%s has a young look a variant, each a crown and a stem" % s.id)
		_check(width, "%s's young trunk is drawn %s the mockup's" % [s.id, "as wide as" if palm else "twice as wide as"])
		_check(Trunks.young_3d.has(sp) == TreeVolumes.young.has(sp), "%s's young trees are left to the 3D view" % s.id)
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	var col := Vector2i(9, 9)
	w.set_field(Vector3i(col.x, 0, col.y), ["plants:oak_sapling", 0.0, 1.0, "plants:oak"])
	Growth.place_young(w, col.x, 1, col.y, oak)
	var v := Growth.young_look(w, col)
	_check(v == Growth.variant_of(col, TreeLooks.YOUNG_VARIANTS) and Growth.standing_look(w, col) < 0,
		"a young oak takes its variant's young look")
	_check(Trunks.young_drawn(w, col), "the young oak is the 3D view's, not the trunk mesher's and Foliage's")
	var mesh := TreeVolumes.build(w, 0, 0)
	var lk: Dictionary = TreeVolumes.young[oak][maxi(v, 0)]
	_check(mesh != null and mesh.get_surface_count() == 2
		and mesh.surface_get_array_len(0) == lk.parts[0].quads * 4
		and mesh.surface_get_array_len(1) == lk.parts[1].quads * 4, "a chunk's young oak is its young look's quads")
	if mesh != null and mesh.get_surface_count() == 2:
		# Its stem grown its own height off the foot, its normals not; its turn and step in COLOR (_turn_step).
		var a := mesh.surface_get_arrays(1)
		var foot := Vector3(col.x + 0.5, 1.0, col.y + 0.5) * TreeVolumes.CELL
		var grown := Growth.own_scale(col)
		var turned := Basis(Vector3.UP, -TreeLooks.turn_angle(Growth.turn_of(col)))
		var src: PackedVector3Array = lk.parts[1].pos
		var srn: PackedVector3Array = lk.parts[1].nrm
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var off := 0.0
		for i in src.size():
			off = maxf(off, (foot + turned * src[i] * grown).distance_to(pos[i]) + (turned * srn[i]).distance_to(nrm[i]))
		# (normals come back from the mesh packed to 16 bits a component)
		_check(off < 0.01, "the young oak's stem grew its own height off its foot, its normals only turned")
		_check(_turn_step(a[Mesh.ARRAY_COLOR][0]) == Vector2i(Growth.turn_of(col), Growth.own_step(col)),
			"the shader is told the tree's turn and step")
		_check(mesh.custom_aabb.grow(0.01).has_point(foot), "the chunk's 3D trees' box holds the young oak's foot")
	var steps := {}
	for z in range(1, 400, 2):
		var k := Growth.own_scale(Vector2i(7, z))
		_check(k >= 1.0 - Growth.OWN_SPREAD - 0.0001 and k <= 1.0 + Growth.OWN_SPREAD + 0.0001,
			"a tree's own height is within its spread")
		steps[Growth.own_step(Vector2i(7, z))] = true
	_check(steps.size() > Growth.OWN_LOOK and is_equal_approx(Growth.own_of(Growth.OWN_LOOK), 1.0),
		"the trees' own heights spread over the steps, the middle one the look's")
	_check(TreeVolumeShader.code.contains("const float OWN_SPREAD = %s;" % str(Growth.OWN_SPREAD))
		and TreeVolumeShader.code.contains("const float OWN_STEPS = %s.0;" % str(Growth.OWN_STEPS))
		and Growth.OWN_STEPS * 8 + 7 < 128, "the shader reads the own height as Growth gives it, under a byte's top bit")
	_check(TreeVolumeShader.code.contains("const float TURNS = %d.0;" % TreeLooks.TURNS)
		and TreeVolumeShader.code.contains("const float TURN_HIGH = %d.0;" % TreeVolumes.TURN_HIGH)
		and TreeLooks.TURNS <= 8 * (256 / TreeVolumes.TURN_HIGH) and TreeVolumes.BARKS <= TreeVolumes.TURN_HIGH
		and TreeVolumes.BUSH_BARKS <= TreeVolumes.TURN_HIGH,
		"the shader reads a tree's turn as TreeLooks gives it, its high bits in blue over the bark maps")
	_check(TreeVolumeShader.code.contains("const float BUSH_BARKS = %d.0;" % TreeVolumes.BARKS)
		and TreeVolumeShader.code.contains("bark_cells[%d];" % (TreeVolumes.BARKS + TreeVolumes.BUSH_BARKS))
		and TreeVolumeShader.code.contains("map_cells[%d];" % (TreeVolumes.BARKS + TreeVolumes.BUSH_BARKS)),
		"the shader has room for the species' bark maps and the bushes' behind them")
	var stem: float = Trunks.young_3d[oak]
	_check(stem > 1.0 and stem < 4.0, "the young oak's stem has its thickness on the ground (%.2f texels)" % stem)
	Trunks.young_3d.erase(oak)
	_check(not Trunks.young_drawn(w, col), "a species without 3D young looks leaves its young tree to the trunk mesher and Foliage")
	Trunks.young_3d[oak] = stem
	TreeVolumes.use_materials([])


## A 3D tree's turn and own height's step as a corner's COLOR tells them to the shader (TreeVolumes._Surface.add):
## the turn's low 3 bits and 8 x the step in alpha (under FALLING), its high bits in blue over the bark map (TURN_HIGH).
func _turn_step(c: Color) -> Vector2i:
	var word := roundi(c.a * 255.0) % TreeVolumes.FALLING
	return Vector2i(word % 8 + 8 * (roundi(c.b * 255.0) / TreeVolumes.TURN_HIGH), word / 8)


## How many times as wide as the mockup draws it (export_p3d.wide_r: a round tube sqrt(r^2 + TWIG_KEEP 0.3) px in
## radius) a look's wood draws its lowest ring, its trunk's foot or a root's (the pine's limbs are as thick as its
## trunk), or with `thickest` its thickest (a palm's trunk, its root nubs under it); 0 for no tube.
func _stem_grow(wood: Dictionary, thickest := false) -> float:
	var ring := _lowest_ring(wood, thickest)
	return 0.0 if ring.x <= 0.0 else ring.y / (TAU * sqrt(ring.x * ring.x + 0.3))


## A look's wood's lowest ring (or with `thickest` its thickest) as (its radius, px; the chords of the quads round it,
## px: each quad's corners 0 and 3 lie on one ring, the same radius and place along); zero for no tube.
func _lowest_ring(wood: Dictionary, thickest := false) -> Vector2:
	var pos: PackedVector3Array = wood.pos
	var uv: PackedVector2Array = wood.uv
	var cu: PackedFloat32Array = wood.custom
	var rings := {}
	var low := {}
	for q in int(wood.quads):
		var c := q * 4
		if int(cu[c * 4]) % 8 != 4:
			continue
		var at := Vector2(cu[c * 4 + 1], uv[c].y)
		rings[at] = float(rings.get(at, 0.0)) + (pos[c] - pos[c + 3]).length() * TreeVolumes.TEXELS
		low[at] = minf(float(low.get(at, INF)), pos[c].y)
	var best := Vector2(-1.0, 0.0)
	for at: Vector2 in rings:
		if best.x < 0.0 or (at.x > best.x if thickest else float(low[at]) < float(low[best])):
			best = at
	return Vector2.ZERO if best.x <= 0.0 else Vector2(best.x, float(rings[best]))


## The saplings drawn in 3D (step 5 of the pseudo-3D trees, export_p3d.py --sapling): every species whose young trees
## are drawn in 3D (and no other) has a sapling look a stage (Plants.stage: the sprout, the shoot) and a variant, each
## with its leaves (or fronds) and its stem; a broadleaf's leaves are cards of one leaf each, modules of its codes' leaf rows
## (a clump of the shader's LEAF_BIT x (1 + its row) + its place: the module 8 + 8 x the row + the place), each drawn there. A bed's sapling not grown a young tree yet (its record's third
## field) is the 3D view's: its species' (the record's fourth field, a wild seed's tree), its
## stage's look of its column's variant, standing on the bed's top as its column turns and grows it, Foliage drawing no
## card for it; Foliage draws the sapling of a species without 3D saplings (a mod's).
func _test_sapling_volumes() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = TreeVolumeShader
	var wood := ShaderMaterial.new()
	wood.shader = TreeVolumes.variant(TreeVolumeShader, ["TUBES"])
	TreeVolumes.use_materials([mat, wood])
	var birch := Trees.index("plants:birch")
	_check(birch >= 0 and TreeVolumes.sapling.has(birch), "the birch's saplings are drawn in 3D")
	if birch < 0 or not TreeVolumes.sapling.has(birch):
		TreeVolumes.use_materials([])
		return
	_check(TreeVolumeShader.code.contains("const float LEAF_BIT = 256.0;"),
		"the shader reads a sapling's leaf from the leaf rows under a style's 8 modules")
	for sp: int in TreeVolumes.looks:
		var s: Dictionary = Trees.SPECIES[sp]
		if not TreeVolumes.young.has(sp):
			_check(not TreeVolumes.sapling.has(sp), "%s's saplings are pictures as its young trees are" % s.id)
			continue
		# A palm's sapling is its young leaves from the ground alone, no stem.
		var palm: bool = s.id in ["plants:palm", "plants:fan_palm"]
		var mine: Array = TreeVolumes.sapling.get(sp, [])
		var whole := mine.size() == TreeVolumes.SAPLING_STAGES * TreeLooks.YOUNG_VARIANTS
		for lk: Dictionary in mine:
			whole = whole and lk.parts[0].quads > 0 and (lk.parts[1].quads > 0) != palm
		_check(whole, "%s has a sapling look a stage and a variant, each its leaves and its stem (a palm's no stem)" % s.id)
		_check(Trunks.sapling_3d.has(sp) == TreeVolumes.sapling.has(sp), "%s's saplings are left to the 3D view" % s.id)
		var yaml := Yaml.new()
		var data: Variant = yaml.parse(Content.text(s.pictures.volume), s.pictures.volume)
		if data is Dictionary and (palm or data.has("bunches")):
			# The willow's bunches are cards of its own drawings (its small ones: export_p3d.WILLOW_SMALL), a palm's
			# leaves strips as its grown leaves'.
			var own := true
			for lk: Dictionary in mine:
				var cu: PackedFloat32Array = lk.parts[0].custom
				for i in range(0, cu.size(), 4):
					var k := int(cu[i])
					own = own and k % 8 == (7 if palm else 6) and (palm or (k >> 3) < int(data.bunches[6]))
			_check(own, "%s's sapling leaves are cards of its own kind, drawn in its codes" % s.id)
			continue
		if not data is Dictionary or not data.has("modules"):
			continue
		var m: Array = data.modules
		var c: Array = data.codes
		var img := Image.create_from_data(int(c[0]), int(c[1]), false, Image.FORMAT_RGBA8,
			Marshalls.base64_to_raw(str(c[2])))
		var seen := {}
		var leaves := true
		for lk: Dictionary in mine:
			var cu: PackedFloat32Array = lk.parts[0].custom
			for i in range(0, cu.size(), 16):
				var k := int(cu[i])
				if not seen.has(k):
					var bits := k >> 3
					var mod_k := 8 * (bits >> 8) + (bits & 7)
					seen[k] = (k % 8 == 0 and bits >= 256 and (bits & 248) == 0 and mod_k < int(m[5])
						and _module_drawn(img, m, mod_k))
				leaves = leaves and seen[k]
		_check(leaves, "%s's sapling leaves are cards of one leaf each, drawn in its codes' leaf rows" % s.id)
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	var col := Vector2i(9, 9)
	var plant := Plants.custom("plants:oak_sapling")
	var span: float = plant.grow_days * plant.young
	# A wild birch seed's shoot (its record names its tree) on a bed.
	var f := ["plants:oak_sapling", span * 0.75, 0.0, "plants:birch"]
	w.set_field(Vector3i(col.x, 0, col.y), f)
	var v := Growth.variant_of(col, TreeLooks.YOUNG_VARIANTS)
	var lk := TreeVolumes.sapling_look(f, col)
	_check(Growth.sapling_tree(f) == birch and Growth.sapling_tree(["plants:oak_sapling", 0.0, 0.0]) == Trees.index(
		"plants:oak") and Trunks.sapling_drawn(f), "a sapling grows the tree its record names, else its plant's")
	_check(is_same(lk, TreeVolumes.sapling[birch][TreeLooks.YOUNG_VARIANTS + v])
		and is_same(TreeVolumes.sapling_look(["plants:oak_sapling", span * 0.25, 0.0, "plants:birch"], col),
			TreeVolumes.sapling[birch][v]), "a shoot and a sprout take their stage's look of their column's variant")
	_check(TreeVolumes.sapling_look(["plants:oak_sapling", span, 1.0, "plants:birch"], col).is_empty(),
		"a sapling grown a young tree is drawn as the young tree")
	var mesh := TreeVolumes.build(w, 0, 0)
	_check(mesh != null and mesh.get_surface_count() == 2 and not lk.is_empty()
		and mesh.surface_get_array_len(0) == lk.parts[0].quads * 4
		and mesh.surface_get_array_len(1) == lk.parts[1].quads * 4, "a chunk's sapling is its look's quads")
	if mesh != null and mesh.get_surface_count() == 2 and not lk.is_empty():
		var foot := Vector3(col.x + 0.5, 1.0, col.y + 0.5) * TreeVolumes.CELL
		var grown := Growth.own_scale(col)
		var turned := Basis(Vector3.UP, -TreeLooks.turn_angle(Growth.turn_of(col)))
		var off := 0.0
		for k in 2:
			var src: PackedVector3Array = lk.parts[k].pos
			var pos: PackedVector3Array = mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
			for i in src.size():
				off = maxf(off, (foot + turned * src[i] * grown).distance_to(pos[i]))
		_check(off < 0.01, "the sapling stands on its bed's top, turned and grown as its column")
		_check(mesh.custom_aabb.grow(0.01).has_point(foot), "the chunk's 3D trees' box holds the sapling's foot")
	var cards := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	_check(Foliage._crop(cards, col.x, 0, col.y, f, rng) == 0 and cards.is_empty(),
		"Foliage draws no card for a sapling drawn in 3D")
	Trunks.sapling_3d.erase(birch)
	_check(not Trunks.sapling_drawn(f) and Foliage._crop(cards, col.x, 0, col.y, f, rng) == int(plant.get("across", 1)),
		"Foliage draws the sapling of a species without 3D saplings")
	Trunks.sapling_3d[birch] = true
	TreeVolumes.use_materials([])


## Whether leaf module `k` of a species' modules `m` (volume.yaml `modules`: x, y, a module's size, ...) holds a leaf's
## texels in its codes `img` (alpha bit 16; a module k & 7 across, k >> 3 down, as the shader reads it).
func _module_drawn(img: Image, m: Array, k: int) -> bool:
	var size := int(m[2])
	var o := Vector2i(int(m[0]) + (k & 7) * size, int(m[1]) + (k >> 3) * size)
	if o.x + size > img.get_width() or o.y + size > img.get_height():
		return false
	for y in size:
		for x in size:
			if (img.get_pixel(o.x + x, o.y + y).a8 & 16) != 0:
				return true
	return false


## The conifers drawn in 3D (step 4 of the pseudo-3D trees, export_p3d.py): the fir, the larch and the pine read their
## 3D looks, each with a frond drawing of its own; a pine's tufts carry their umbrella's ball (its scale and ellipse
## packed whole) and its wood its flags (the trunk's bark relief, the crown's shade), no other conifer's; and every
## look's spheroid holds its fronds' roots (the shadow's casters sink to its far side: a frond outside it took its
## own crown's shadow and went dark).
func _test_conifer_volumes() -> void:
	var ids := {}
	for i in Trees.SPECIES.size():
		ids[Trees.SPECIES[i].id] = i
	var mat := ShaderMaterial.new()
	mat.shader = TreeVolumeShader
	var wood := ShaderMaterial.new()
	wood.shader = TreeVolumes.variant(TreeVolumeShader, ["TUBES"])
	TreeVolumes.use_materials([mat, wood])
	var drawings := {}
	for id: String in ["plants:spruce", "plants:fir", "plants:larch", "plants:pine"]:
		var sp: int = ids.get(id, -1)
		_check(sp >= 0 and TreeVolumes.takes(sp), "%s is drawn in 3D" % id)
		if sp < 0 or not TreeVolumes.takes(sp):
			continue
		drawings[TreeVolumes.drawing[sp]] = id
		var pine := id == "plants:pine"
		var balls := true
		var flags := true
		var held := true
		for lk: Dictionary in TreeVolumes.looks[sp]:
			var r: Vector3 = lk.reach
			var crown: Dictionary = lk.parts[0]
			var cu: PackedFloat32Array = crown.custom
			for c in range(0, cu.size(), 4):
				var kind := int(cu[c]) % 8
				var bits := int(cu[c]) >> 3
				if kind != 1:
					continue
				balls = balls and (bits & 4 != 0) == pine
				if pine:
					var pk := int(cu[c + 1])
					var sc := float(pk & 255) / 64.0
					balls = balls and sc > 0.2 and sc < 3.99 and (pk >> 8) & 255 >= 2 and (pk >> 16) & 255 >= 2
				var at: Vector3 = crown.pos[c >> 2]
				held = held and (at.x * at.x + at.z * at.z) / (r.z * r.z) + pow((at.y - r.x) / r.y, 2.0) <= 1.0
			var wcu: PackedFloat32Array = lk.parts[1].custom
			var relief := 0
			for c in range(0, wcu.size(), 4):
				var bits := int(wcu[c]) >> 3
				if int(wcu[c]) % 8 == 5:
					continue
				flags = flags and (bits & 2 != 0) == pine and (bits & 1 == 0 or pine)
				relief += 1 if bits & 1 != 0 else 0
			flags = flags and (relief > 0) == pine
		_check(balls, "%s: its fronds are lit by their umbrella's ball only if a pine's, packed in range" % id)
		_check(flags, "%s: its wood flagged for the relief and the crown's shade only if a pine's" % id)
		_check(held, "%s: every look's spheroid holds its fronds' roots" % id)
	_check(drawings.size() == 4 and drawings.keys().max() < TreeVolumes.DRAWINGS,
		"the four conifers draw their fronds each from a drawing of its own, within the shader's")
	TreeVolumes.use_materials([])


## The broadleaf species drawn in 3D (step 4 of the pseudo-3D trees, export_p3d.py): each reads its 3D looks, its crown
## its clumps and its dark core, its wood its tubes; its clumps drawn from its leaf style's set of modules (one set a
## style, the oak's its own, all within the shader's); the acacia's leaves three quarters of a step under the oak's
## rule and the smaller leaves' clumps lifted less (the leaves' word, CUSTOM1.w); every look's spheroid holds its
## clumps; the dead tree has no crown, its wood outlined down to its twigs (bits 4), one surface in a chunk's mesh; and
## the codes atlas stays within what a phone takes.
func _test_broadleaf_volumes() -> void:
	var ids := {}
	for i in Trees.SPECIES.size():
		ids[Trees.SPECIES[i].id] = i
	var mat := ShaderMaterial.new()
	mat.shader = TreeVolumeShader
	var wood := ShaderMaterial.new()
	wood.shader = TreeVolumes.variant(TreeVolumeShader, ["TUBES"])
	TreeVolumes.use_materials([mat, wood])
	var styles := {"plants:linden": "dots", "plants:birch": "dots", "plants:acacia": "dots", "plants:mangrove": "dots",
		"plants:poplar": "round", "plants:apple": "round", "plants:cherry": "round", "plants:ceiba": "round",
		"plants:pear": "round", "plants:plum": "round",
		"plants:hevea": "blades", "plants:mahogany": "round",
		"plants:bird_cherry": "blades", "plants:rowan": "blades", "plants:maple": "maple", "plants:red_maple": "maple"}
	var sets := {}
	var oak: int = ids.get("plants:oak", -1)
	for id: String in styles:
		var sp: int = ids.get(id, -1)
		_check(sp >= 0 and TreeVolumes.takes(sp), "%s is drawn in 3D" % id)
		if sp < 0 or not TreeVolumes.takes(sp):
			continue
		var d: int = TreeVolumes.drawing[sp]
		_check(sets.get(styles[id], d) == d and d != TreeVolumes.drawing.get(oak, -1),
			"%s draws its clumps from its style's modules, not the oak's" % id)
		sets[styles[id]] = d
		var parts := true
		var held := true
		var word := true
		for lk: Dictionary in TreeVolumes.looks[sp]:
			var r: Vector3 = lk.reach
			var crown: Dictionary = lk.parts[0]
			var cu: PackedFloat32Array = crown.custom
			var kinds := {}
			for c in range(0, cu.size(), 4):
				var kind := int(cu[c]) % 8
				kinds[kind] = true
				if kind == 0:
					var at: Vector3 = crown.pos[c >> 2]
					held = held and (at.x * at.x + at.z * at.z) / (r.z * r.z) + pow((at.y - r.x) / r.y, 2.0) <= 1.0
			parts = parts and kinds.keys() == [0] and _core_left(lk)
			var wcu: PackedFloat32Array = lk.parts[1].custom
			for c in range(0, wcu.size(), 4):
				parts = parts and (int(wcu[c]) % 8 == 5 or (int(wcu[c]) % 8 == 4 and (int(wcu[c]) >> 3) & 4 == 0))
			# The leaf word, its card's quarter in autumn (RANK_UNIT x it, TreeVolumes.ranked) left out.
			var w: float = fmod((crown.spheroid as PackedFloat32Array)[3], TreeVolumes.RANK_UNIT)
			var light := floorf(w / 4096.0) / 4.0 - 4.0
			var lift := (w - floorf(w / 4096.0) * 4096.0) / 1000.0
			word = word and is_equal_approx(light, -0.75 if id == "plants:acacia" else 0.0)
			word = word and lift > 0.8 and lift < (0.9 if styles[id] == "dots" else 1.0)
		_check(parts, "%s: its crown its clumps, its core undrawn and limbs in its place, its wood plain tubes" % id)
		_check(held, "%s: every look's spheroid holds its clumps" % id)
		_check(word, "%s: its leaves' light and lift as the mockup's" % id)
		# Its leaves lit by their lumps' true normals (export_p3d.lump_maps): each clump's word names one of its maps
		# and how far it is from its lump's middle, its normal the way from there.
		var mc: Vector4 = (mat.get_shader_parameter("map_cells") as PackedVector4Array)[TreeVolumes.bark[sp]]
		var mapped := mc.z > 0.0 and mc.w >= 2.0
		for lk: Dictionary in TreeVolumes.looks[sp]:
			var crown: Dictionary = lk.parts[0]
			var cu: PackedFloat32Array = crown.custom
			for c in range(0, cu.size(), 4):
				if int(cu[c]) % 8 == 0:
					var tile := floorf(cu[c + 1] / 4096.0)
					var dist := (cu[c + 1] - tile * 4096.0) / 16.0
					var way: Vector3 = crown.nrm[c >> 2]
					mapped = mapped and tile < mc.w and dist > 1.0 and absf(way.length() - 1.0) < 0.01
		_check(mapped, "%s: its clumps light their leaves by their lumps' normal maps" % id)
	_check(sets.size() == 4 and sets.values().max() < TreeVolumes.DRAWINGS,
		"the broadleaf species draw from four sets of modules, one a style, within the shader's")
	_check(oak >= 0 and TreeVolumes.takes(oak)
		and (mat.get_shader_parameter("map_cells") as PackedVector4Array)[TreeVolumes.bark[oak]].z == 0.0,
		"the oak keeps its own rule for its leaves' light (no normal maps)")
	var lin: int = ids.get("plants:linden", -1)
	if lin >= 0 and TreeVolumes.takes(lin):
		# The shader undoes a tree's turn to look its leaves' normals up (COLOR's alpha and blue: _turn_step).
		var w := WorldData.new(40, Vector2i(32, 32))
		for z in 32:
			for x in 32:
				w.set_cell(x, 0, z, Mat.STONE)
		var cols: Array[Vector2i] = [Vector2i(3, 12), Vector2i(12, 3)]
		for col in cols:
			Growth.place(w, col.x, 1, col.y, lin, 1.0)
		var mesh := TreeVolumes.build(w, 0, 0)
		var turned := mesh != null and mesh.get_surface_count() == 2
		if turned:
			var want := {}
			for col in cols:
				want[Vector2i(Growth.turn_of(col), Growth.own_step(col))] = true
			var got := {}
			for c: Color in mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
				got[_turn_step(c)] = true
			turned = got.keys().all(func(t: Vector2i) -> bool: return want.has(t)) and got.size() == want.size()
		_check(turned, "a chunk's broadleaf trees carry their turns (and own heights' steps) to the shader")
	var dead: int = ids.get("plants:deadwood", -1)
	_check(dead >= 0 and TreeVolumes.takes(dead), "the dead tree is drawn in 3D")
	if dead >= 0 and TreeVolumes.takes(dead):
		var bare := true
		for lk: Dictionary in TreeVolumes.looks[dead]:
			bare = bare and lk.parts[0].quads == 0 and lk.parts[1].quads == lk.quads
			var wcu: PackedFloat32Array = lk.parts[1].custom
			for c in range(0, wcu.size(), 4):
				bare = bare and (int(wcu[c]) % 8 == 5 or (int(wcu[c]) % 8 == 4 and (int(wcu[c]) >> 3) & 4 != 0))
		_check(bare, "the dead tree has no crown, its wood outlined down to its twigs")
		var w := WorldData.new(40, Vector2i(32, 32))
		for z in 32:
			for x in 32:
				w.set_cell(x, 0, z, Mat.STONE)
		Growth.place(w, 8, 1, 8, dead, 1.0)
		var mesh := TreeVolumes.build(w, 0, 0)
		_check(mesh != null and mesh.get_surface_count() == 1 and mesh.surface_get_material(0) == wood,
			"a chunk's dead tree is its wood alone, drawn by the wood's material")
	var tex: Texture2D = mat.get_shader_parameter("codes")
	_check(tex != null and tex.get_width() <= TreeVolumes.ATLAS_W and tex.get_height() <= 2048,
		"the drawings' atlas stays within what a phone takes")
	TreeVolumes.use_materials([])


## The willow and the palms drawn in 3D (the last family of step 4, export_p3d.py): each reads its 3D looks; the
## willow's crown its hanging bunches (kind 6, a drawing each of its set, within the shader's) and its dark mass one flat
## step (the core's bit 1), its wood in the bell's shade (bit 2); a palm's crown its leaves (kind 7, a fan palm's with
## bit 2) and its heart (a flat core that keeps its colours through the seasons: bits 1 and 2), its wood its scaled
## trunk in the crown's shade (bits 16 and 2) and its spikes (bits 16 and 4); every look's spheroid holds its leaves or
## its bunches' anchors; and the willow's crown rings (the sun's shafts', crown_rings) reach down as its bunches hang.
func _test_willow_palm_volumes() -> void:
	var ids := {}
	for i in Trees.SPECIES.size():
		ids[Trees.SPECIES[i].id] = i
	var mat := ShaderMaterial.new()
	mat.shader = TreeVolumeShader
	var wood := ShaderMaterial.new()
	wood.shader = TreeVolumes.variant(TreeVolumeShader, ["TUBES"])
	TreeVolumes.use_materials([mat, wood])
	for id: String in ["plants:willow", "plants:palm", "plants:fan_palm"]:
		var sp: int = ids.get(id, -1)
		_check(sp >= 0 and TreeVolumes.takes(sp), "%s is drawn in 3D" % id)
		if sp < 0 or not TreeVolumes.takes(sp):
			continue
		var willow := id == "plants:willow"
		var leaf := 6 if willow else 7
		var parts := true
		var held := true
		var spikes := 0
		for lk: Dictionary in TreeVolumes.looks[sp]:
			var r: Vector3 = lk.reach
			var crown: Dictionary = lk.parts[0]
			var cu: PackedFloat32Array = crown.custom
			var kinds := {}
			for c in range(0, cu.size(), 4):
				var kind := int(cu[c]) % 8
				var bits := int(cu[c]) >> 3
				kinds[kind] = true
				if kind == 2:
					parts = parts and bits == (1 if willow else 3)
				elif kind == 7:
					parts = parts and (bits & 2 != 0) == (id == "plants:fan_palm")
				var at: Vector3 = crown.pos[c >> 2]
				if kind == leaf:
					held = held and (at.x * at.x + at.z * at.z) / (r.z * r.z) + pow((at.y - r.x) / r.y, 2.0) <= 1.0
			parts = parts and kinds.keys().size() == 2 and kinds.has(leaf) and kinds.has(2)
			var wcu: PackedFloat32Array = lk.parts[1].custom
			for c in range(0, wcu.size(), 4):
				# A root's bit 8 (a falling tree leaves it in the ground) aside; the cut's face last (kind 5, bit 1:
				# drawn while the tree falls).
				var bits := (int(wcu[c]) >> 3) & ~8
				if int(wcu[c]) % 8 == 5:
					parts = parts and bits == 1
					continue
				parts = parts and int(wcu[c]) % 8 == 4
				if willow:
					parts = parts and bits == 2
				else:
					parts = parts and (bits == 18 or bits == 20)
					spikes += 1 if bits == 20 else 0
		_check(parts and (spikes > 0) != willow, "%s: its crown its leaves and core, its wood flagged as the mockup's" % id)
		_check(held, "%s: every look's spheroid holds its leaves" % id)
		# Its stumps (one a look) and its pieces of wood (a log, a fallen and a broken trunk): a palm's wood its scales
		# (bit 16) all through, the broken trunk's sprout its own leaves (the willow's small bunches, a palm's seedling
		# of young leaves), nothing over a stump, a log or a fallen trunk but its wood.
		var cuts := TreeVolumes.stumps.get(sp, []) as Array
		var lying := TreeVolumes.pieces.get(sp, {}) as Dictionary
		var cut_ok: bool = cuts.size() == TreeVolumes.looks[sp].size() and lying.size() == 3
		for k: int in lying:
			var broken: bool = TreeLooks.PIECES[k] == "broken"
			var sprout: Dictionary = lying[k].parts[0]
			cut_ok = cut_ok and (sprout.quads > 0) == broken
			for c in range(0, (sprout.custom as PackedFloat32Array).size(), 4):
				cut_ok = cut_ok and int(sprout.custom[c]) % 8 == leaf
		for lk: Dictionary in cuts + lying.values():
			var wc: PackedFloat32Array = lk.parts[1].custom
			for c in range(0, wc.size(), 4):
				if int(wc[c]) % 8 == 4 and not willow:
					cut_ok = cut_ok and (int(wc[c]) >> 3) & 16 != 0
		_check(cut_ok, "%s: its 3D stumps and pieces of wood, its own wood and sprout" % id)
		if willow:
			_check(TreeVolumes.drawing[sp] < TreeVolumes.BUNCHES, "the willow draws its bunches from a set within the shader's")
			var lk: Dictionary = TreeVolumes.looks[sp][TreeVolumes.looks[sp].size() - 1]
			var bunch: Vector3 = lk.bunch
			var rings: PackedFloat32Array = TreeVolumes._rings(lk.parts[0], lk.frond, bunch)
			var low := INF
			var cu: PackedFloat32Array = lk.parts[0].custom
			for c in range(0, cu.size(), 4):
				if int(cu[c]) % 8 == 6:
					low = minf(low, (lk.parts[0].pos[c >> 2] as Vector3).y)
			_check(bunch.y > bunch.z and rings.size() > 2
				and rings[0] <= low - (bunch.y - bunch.z) / TreeVolumes.TEXELS + 0.01,
				"the willow's crown rings reach down to where its lowest bunches hang")
	TreeVolumes.use_materials([])


## The bushes drawn in 3D (TreeVolumes._bushes: tools/art/trees/src/export_bush.py's looks of the approved mockup): every
## bush type with a `volume` has its two looks, a leafy one's crown its clumps of its own drawings (LEAF_BIT x (1 + a
## row of 2) + a place, BERRY_BIT on some of a bush with berries) and its core, the juniper's its fronds as tufts (bit 4,
## berries on some) and its core, all of them their wood as tubes; its ramp row (COLOR.r 128 and on) in the codes atlas
## under the tops; a chunk draws each bush in 3D, a picked one's year + PICKED (its berries gone), Foliage leaves its
## leaf cards and shadow disc out; once the leaves are gone a leafy bush keeps only its wood (its snow is the
## shader's), the juniper all of it.
func _test_bush_volumes() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = TreeVolumeShader
	var wood := ShaderMaterial.new()
	wood.shader = TreeVolumes.variant(TreeVolumeShader, ["TUBES"])
	TreeVolumes.use_materials([mat, wood])
	var bad := []
	var types := []
	for i in Bushes.TYPES.size():
		var b: Dictionary = Bushes.TYPES[i]
		if str(b.get("volume", "")) == "":
			continue
		types.append(i)
		var looks: Array = TreeVolumes.bush_looks.get(i, [])
		if looks.size() < 2:
			bad.append("%s: %d looks" % [b.id, looks.size()])
			continue
		var juniper: bool = TreeVolumes.bush_years[i] == TreeVolumes.YEAR_EVERGREEN
		var berries := 0
		for lk: Dictionary in looks:
			var cu: PackedFloat32Array = lk.parts[0].custom
			var kinds := {}
			for c in range(0, cu.size(), 4):
				var kind := int(cu[c]) % 8
				var bits := int(cu[c]) >> 3
				kinds[kind] = true
				if kind == 0 and (bits < 256 or bits >= 256 * 3 or bits & 120 != 0):
					bad.append("%s: a clump of bits %d" % [b.id, bits])
				elif kind == 1 and bits & ~128 != 4:
					bad.append("%s: a frond of bits %d" % [b.id, bits])
				berries += 1 if kind < 2 and bits & 128 != 0 else 0
			if kinds.keys().size() != 2 or not kinds.has(2) or not kinds.has(1 if juniper else 0):
				bad.append("%s: its crown of kinds %s" % [b.id, kinds.keys()])
			var wc: PackedFloat32Array = lk.parts[1].custom
			for c in range(0, wc.size(), 4):
				if int(wc[c]) % 8 != 4:
					bad.append("%s: its wood not tubes" % b.id)
					break
			if lk.parts[1].quads == 0:
				bad.append("%s: no wood" % b.id)
		if (berries > 0) != (b.berries != Color.BLACK):
			bad.append("%s: %d berried cards" % [b.id, berries])
	_check(types.size() >= 8 and bad.is_empty(), "every bush with a 3D look has its two looks as the mockup's: %s" % [bad])
	# A chunk with one of each: drawn in 3D (its corners' ramp rows 128 and on), its leaf cards and shadow disc left
	# out of Foliage's; picked, its year + PICKED.
	var w := WorldData.new(48, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.GRASS)
	var cells: Array[Vector3i] = []
	for j in types.size():
		# All in chunk (0, 0): WorldData.CHUNK cells square.
		var cell := Vector3i(2 + 4 * (j % 3), 1, 2 + 4 * (j / 3))
		w.add_bush(cell, types[j])
		cells.append(cell)
	var rows := func(mesh: ArrayMesh) -> Dictionary:
		var out := {}
		for k in (mesh.get_surface_count() if mesh != null else 0):
			for c: Color in mesh.surface_get_arrays(k)[Mesh.ARRAY_COLOR]:
				var row := roundi(c.r * 255.0)
				if row >= 128:
					out[row] = maxi(out.get(row, 0), roundi(c.g * 255.0) & 128)
		return out
	var drawn: Dictionary = rows.call(TreeVolumes.build(w, 0, 0))
	_check(drawn.size() == types.size() and not drawn.values().has(128), "a chunk draws each bush in 3D, berries on")
	_check(int(Foliage.bushes(cells, w.bushes, {}, w)[0]) == 0, "Foliage draws no leaf cards of a bush drawn in 3D")
	w.bush_picked[cells[0]] = true
	var picked: Dictionary = rows.call(TreeVolumes.build(w, 0, 0))
	_check(picked.values().count(128) == 1, "a picked bush is drawn with its berries gone (PICKED)")
	w.bush_picked.clear()
	# Its leaves gone: a leafy bush its wood, the juniper all of it.
	var quads := func(mesh: ArrayMesh) -> int:
		var n := 0
		for k in (mesh.get_surface_count() if mesh != null else 0):
			n += mesh.surface_get_array_len(k) / 4
		return n
	var all := 0
	var bare := 0
	var no_snow_quads := true
	for j in types.size():
		var mine: Array = TreeVolumes.bush_looks[types[j]]
		var lk: Dictionary = mine[Growth.variant_of(Vector2i(cells[j].x, cells[j].z), mine.size())]
		all += lk.quads
		var evergreen: bool = TreeVolumes.bush_years[types[j]] != TreeVolumes.YEAR_BARE
		# (and the berries it keeps on its twigs in winter: winter_berries, backlog 2д.4)
		bare += lk.quads if evergreen else lk.parts[1].quads \
			+ (int(lk.winter_berries.quads) if lk.has("winter_berries") else 0)
		no_snow_quads = no_snow_quads and not lk.has("winter")
	_check(no_snow_quads, "no bush has geometry for its snow: the shader lays it")
	var full: int = quads.call(TreeVolumes.build(w, 0, 0))
	TreeVolumes.set_leaves(0.0)
	var winter: int = quads.call(TreeVolumes.build(w, 0, 0))
	TreeVolumes.set_leaves(1.0)
	_check(full == all and winter == bare, "the bushes' crowns go with their leaves, the juniper's and the cocoa's stay: %d / %d, %d / %d"
		% [full, all, winter, bare])
	TreeVolumes.use_materials([])


## What the parts of _test_volume_seasons() share, set as they run.
var ids: Dictionary


## The seasons of the 3D trees (tree_seasons.gdshaderinc; the library's plan/design/trees-requirements.md): a tree
## does over the year as its pictures do (TreeVolumes.year_of: Foliage.year_kind), told the shader in COLOR's green;
## every look of a species going bare has its winter (p3d_seasons.py: its wood alone, tubes flagged WINTER_BIT, the snow
## on it the shader's), an evergreen's and the dead tree's none; a chunk draws a bare tree's winter
## with its wood while the leaves go (Sky.leaf_amount under BARE_UNDER) and leaves its crown out once they are gone
## (under GONE_UNDER), when no sun's shaft comes out of it; a tree keeping its dry leaves keeps its crown and has no
## winter; the crown's cards that fall in autumn are ranked in four quarters as many each. The shader's numbers are
## TreeVolumes'.
func _test_volume_seasons() -> void:
	_test_volume_seasons_bare()
	_test_volume_seasons_dry_oak()
	_test_volume_seasons_cards()
	_test_volume_seasons_snow_bits()
	_test_volume_seasons_stump_snow()
	# The parts' state let go, as a local would be (lambdas on signals hold this file).


## A fruit tree's fruit (TreeVolumes._fruits): a card for each (a cherries' pair: one) on its crown's clumps of leaves,
## its corners at its clump's root with its normal, its places FRUIT_APART / sqrt(fruit_share) px apart at least, so it
## hangs evenly and stays put on the crown as the camera turns (a pattern on the screen round the tree's foot slid over
## the turning crown and flickered, 2026-12-15); none on the oak; a chunk's apple tree lays its fruit with its crown,
## none once it is picked.
func _test_fruit_cards() -> void:
	var by_id := {}
	for i in Trees.SPECIES.size():
		by_id[Trees.SPECIES[i].id] = i
	var apple: int = by_id.get("plants:apple", -1)
	_check(TreeVolumes.takes(apple), "the apple tree is drawn in 3D")
	if not TreeVolumes.takes(apple):
		return
	for id: String in ["plants:apple", "plants:cherry", "plants:pear", "plants:plum"]:
		var sp: int = by_id.get(id, -1)
		if not TreeVolumes.takes(sp):
			continue
		var p: Dictionary = Trees.SPECIES[sp].pictures
		var apart := TreeVolumes.FRUIT_APART / sqrt(float(p.fruit_share))
		var kind := (int(p.fruit_size) - 2) * 256 + (1024 if p.fruit_pairs else 0)
		var hung := true
		var fine := true
		for lk: Dictionary in TreeVolumes.looks[sp] + (TreeVolumes.young.get(sp, []) as Array):
			hung = hung and lk.has("fruit") and int(lk.fruit.quads) > 0
			if not lk.has("fruit"):
				continue
			var crown: Dictionary = lk.parts[0]
			var clumps := {}
			for q: int in crown.quads:
				var kb := roundi(crown.custom[q * 16])
				if kb % 8 == 0 and kb >> 3 < 8:
					clumps[crown.pos[q * 4]] = (clumps.get(crown.pos[q * 4], []) as Array) + [crown.nrm[q * 4]]
			var f: Dictionary = lk.fruit
			var fcu: PackedFloat32Array = f.custom
			var places := PackedVector3Array()
			for q: int in f.quads:
				var root: Vector3 = f.pos[q * 4]
				var n: Vector3 = f.nrm[q * 4]
				var word := int(fcu[q * 16 + 1])
				var ab := Vector2(word & 15, (word >> 4) & 15) - Vector2(8, 8)
				fine = fine and int(fcu[q * 16]) == 8 * TreeVolumes.FRUIT_BIT and word & (3 * 256 + 1024) == kind
				fine = fine and (clumps.get(root, []) as Array).has(n) and ab.length() <= TreeVolumes.FRUIT_REACH + 0.75
				for k in 4:
					fine = fine and f.pos[q * 4 + k] == root and f.nrm[q * 4 + k] == n
				places.append(root * TreeVolumes.TEXELS + TreeVolumes.fruit_off(n, ab))
			for a in places.size():
				for b in a:
					fine = fine and places[a].distance_to(places[b]) > apart - 0.001
		_check(hung and fine, "each look of %s hangs fruit on its crown's clumps, %.1f px apart at least" % [id, apart])
	var oak: int = by_id.get("plants:oak", -1)
	var none := TreeVolumes.takes(oak)
	for lk: Dictionary in TreeVolumes.looks.get(oak, []):
		none = none and not lk.has("fruit")
	_check(none, "the oak hangs no fruit")
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	Growth.place(w, 8, 1, 8, apple, 1.0)
	var col := Vector2i(8, 8)
	var i := Growth.standing_look(w, col)
	var was := TreeVolumes.fruit_season
	TreeVolumes.set_fruit(1)
	var hanging := TreeVolumes.build(w, 0, 0)
	w.tree_fruits[col] = 1000
	var picked := TreeVolumes.build(w, 0, 0)
	w.tree_fruits.erase(col)
	TreeVolumes.set_fruit(was)
	var lk: Dictionary = TreeVolumes.looks[apple][maxi(i, 0)]
	_check(i >= 0 and hanging != null and picked != null and lk.has("fruit")
		and hanging.surface_get_array_len(0) == (lk.parts[0].quads + lk.fruit.quads) * 4
		and picked.surface_get_array_len(0) == lk.parts[0].quads * 4,
		"a chunk's apple tree lays its fruit with its crown, none once it is picked")


func _test_volume_seasons_bare() -> void:
	ids = {}
	for i in Trees.SPECIES.size():
		ids[Trees.SPECIES[i].id] = i
	var mat := ShaderMaterial.new()
	mat.shader = TreeVolumeShader
	var wood := ShaderMaterial.new()
	wood.shader = TreeVolumes.variant(TreeVolumeShader, ["TUBES"])
	TreeVolumes.use_materials([mat, wood])
	TreeVolumes.set_leaves(1.0)
	for id: String in ["plants:oak", "plants:linden", "plants:larch", "plants:willow", "plants:deadwood", "plants:spruce",
			"plants:acacia"]:
		var sp: int = ids.get(id, -1)
		if not TreeVolumes.takes(sp):
			_check(false, "%s is drawn in 3D" % id)
			continue
		var wants := not id in ["plants:spruce", "plants:acacia", "plants:deadwood"]
		var ok := true
		for lk: Dictionary in TreeVolumes.looks[sp] + TreeVolumes.young.get(sp, []):
			if not wants or not lk.has("winter"):
				ok = ok and not wants and not lk.has("winter")
				continue
			var tubes: Dictionary = lk.winter[0]
			ok = ok and lk.winter.size() == 1 and lk.winter_quads == tubes.quads and tubes.quads > 0
			var tc: PackedFloat32Array = tubes.custom
			for c in range(0, tc.size(), 4):
				ok = ok and int(tc[c]) % 8 == 4 and (int(tc[c]) >> 3) & 128 != 0
		_check(ok, "%s: %s" % [id, "each look's winter its wood alone" if wants else "no winter"])
	_check(not TreeVolumes.set_leaves(1.0) and TreeVolumes.stage == TreeVolumes.LEAVES_WHOLE
		and TreeVolumes.set_leaves(0.9) and TreeVolumes.stage == TreeVolumes.LEAVES_GOING
		and not TreeVolumes.set_leaves(0.8) and TreeVolumes.set_leaves(0.5)
		and TreeVolumes.stage == TreeVolumes.LEAVES_GONE,
		"the 3D trees follow the leaves of the year by stages, drawn again on a change")


func _test_volume_seasons_dry_oak() -> void:
	# An oak going bare and one keeping its dry leaves (as the pictures pick them by its column), each alone in a chunk.
	var oak: int = ids.get("plants:oak", -1)
	var cols := {}
	for z in range(4, 13):
		for x in range(4, 13):
			var y := TreeVolumes.year_of(oak, Vector2i(x, z)) if oak >= 0 else -1
			if not cols.has(y):
				cols[y] = Vector2i(x, z)
	_check(cols.has(TreeVolumes.YEAR_BARE) and cols.has(TreeVolumes.YEAR_DRY), "oaks go bare or keep dry leaves")
	for y: int in [TreeVolumes.YEAR_BARE, TreeVolumes.YEAR_DRY]:
		if not cols.has(y):
			continue
		var col: Vector2i = cols[y]
		var w := WorldData.new(40, Vector2i(32, 32))
		for z in 32:
			for x in 32:
				w.set_cell(x, 0, z, Mat.STONE)
		Growth.place(w, col.x, 1, col.y, oak, 1.0)
		var i := Growth.standing_look(w, col)
		if i < 0:
			_check(false, "the oak stands")
			continue
		var lk: Dictionary = TreeVolumes.looks[oak][i]
		var bare := y == TreeVolumes.YEAR_BARE
		var want := {TreeVolumes.LEAVES_WHOLE: [lk.parts[0].quads, TreeVolumes.wood_quads(lk)],
			TreeVolumes.LEAVES_GOING: [lk.parts[0].quads, TreeVolumes.wood_quads(lk) + (lk.winter_quads if bare else 0)],
			TreeVolumes.LEAVES_GONE: [0 if bare else lk.parts[0].quads,
				TreeVolumes.wood_quads(lk) + (lk.winter_quads if bare else 0)]}
		var ok := true
		for amount: float in [1.0, 0.9, 0.5]:
			TreeVolumes.set_leaves(amount)
			var mesh := TreeVolumes.build(w, 0, 0)
			var got := []
			var year_ok := true
			for k in mesh.get_surface_count():
				got.append(mesh.surface_get_array_len(k) / 4)
				var cs: PackedColorArray = mesh.surface_get_arrays(k)[Mesh.ARRAY_COLOR]
				year_ok = year_ok and roundi(cs[0].g * 255.0) >> 4 == y
			if got.size() == 1:
				got.push_front(0)
			ok = ok and got == want[TreeVolumes.stage] and year_ok
			if TreeVolumes.stage == TreeVolumes.LEAVES_GONE:
				ok = ok and TreeVolumes.crown_rings(w, col).is_empty() == bare
			# Felled, its own falling copy is of the same year and stage.
			var fm := TreeVolumes.falling_mesh(oak, i, Vector3.ZERO, 0, Growth.OWN_LOOK, y)
			var fell := []
			for k in fm.get_surface_count():
				fell.append(fm.surface_get_array_len(k) / 4)
				var fc: PackedColorArray = fm.surface_get_arrays(k)[Mesh.ARRAY_COLOR]
				ok = ok and roundi(fc[0].g * 255.0) >> 4 == y and roundi(fc[0].a * 255.0) >= TreeVolumes.FALLING
			if fell.size() == 1:
				fell.push_front(0)
			ok = ok and fell == want[TreeVolumes.stage]
		_check(ok, "an oak %s: its crown, its wood and its winter by the stage (falling too), its year told the shader"
			% ("going bare" if bare else "keeping dry leaves"))
	TreeVolumes.set_leaves(1.0)


## Whether look `lk` of a broadleaf is laid open (TreeVolumes._opened): its core kept undrawn, the limbs its gaps show
## (a small tree's leaves may hide none) tubes out of its winter's wood, no more quads than the core had, no twig among
## them and none left to the winter alone that is thicker.
func _core_left(lk: Dictionary) -> bool:
	if not lk.has("core") or lk.core.quads == 0:
		return false
	var limbs: Dictionary = lk.get("limbs", {"quads": 0, "custom": PackedFloat32Array()})
	var ok: bool = limbs.quads <= lk.core.quads
	var least := 0.0 if limbs.quads == 0 else INF
	var lu: PackedFloat32Array = limbs.custom
	for q: int in limbs.quads:
		ok = ok and int(lu[q * 16]) % 8 == 4 and (int(lu[q * 16]) >> 3) & 64 == 0
		least = minf(least, lu[q * 16 + 1])
	if not lk.has("winter"):
		return ok and limbs.quads == 0
	var wu: PackedFloat32Array = lk.winter[0].custom
	for q: int in lk.winter[0].quads:
		if (int(wu[q * 16]) >> 3) & 64 == 0:
			ok = ok and wu[q * 16 + 1] <= least + 0.001
	return ok


## The spots of sun in the trees' shade: each inside its own cell (the shader looks at one alone), the same again every
## SPOT_SIDE cells, kept by the atlas, the nearest found for a shaft to end in.
func _test_sun_spots() -> void:
	var inside := true
	var some := 0
	for z in range(-3, TreeVolumes.SPOT_SIDE):
		for x in range(-3, TreeVolumes.SPOT_SIDE):
			var s := TreeVolumes.spot(Vector2i(x, z))
			if s.z > 0.0:
				some += 1
				inside = inside and minf(s.x, s.y) >= s.z and maxf(s.x, s.y) + s.z <= 1.0
			inside = inside and s == TreeVolumes.spot(Vector2i(x + TreeVolumes.SPOT_SIDE, z - TreeVolumes.SPOT_SIDE))
	_check(inside and some > 300, "the spots of sun lie each in its cell, over and over (%d)" % some)
	var near := true
	var found := 0
	for k in 200:
		var at := Vector2(k * 1.37 - 90.0, k * -0.83 + 20.0)
		var s := TreeVolumes.spot_near(at)
		if s.z > 0.0:
			found += 1
			var c := Vector2i((Vector2(s.x, s.y) / TreeVolumes.SPOT_CELL).floor())
			near = near and Vector2(s.x, s.y).distance_to(at) <= TreeVolumes.SPOT_CELL \
				and is_equal_approx(TreeVolumes.spot(c).z * TreeVolumes.SPOT_CELL, s.z)
	_check(near and found > 150, "a shaft finds the spot of sun beside it (%d of 200)" % found)
	var codes: Texture2D = TreeVolumes._uniforms.codes
	var row: int = TreeVolumes._uniforms.spots_y
	var c := Vector2i(5, 9)
	while TreeVolumes.spot(c).z == 0.0:
		c.x += 1
	var kept := codes.get_image().get_pixel(c.x + c.y * TreeVolumes.SPOT_SIDE, row)
	_check(Vector3(kept.r, kept.g, kept.b).is_equal_approx(TreeVolumes.spot(c)), "the atlas keeps the spots of sun")
	var caster := TreeVolumeShader.code
	_check(caster.contains("const float SPOT_CELL = %s;" % TreeVolumes.SPOT_CELL)
		and caster.contains("const float SPOT_SIDE = %d.0;" % TreeVolumes.SPOT_SIDE), "the shader's cells of spots are the client's")


func _test_volume_seasons_cards() -> void:
	# The cards that fall, in four quarters as many each.
	var ranks_ok := true
	for id: String in ["plants:oak", "plants:spruce", "plants:willow"]:
		var sp: int = ids.get(id, -1)
		for lk: Dictionary in TreeVolumes.looks.get(sp, []):
			var counts := [0, 0, 0, 0]
			var cu: PackedFloat32Array = lk.parts[0].custom
			var sph: PackedFloat32Array = lk.parts[0].spheroid
			for c in range(0, cu.size(), 16):
				var kind := int(cu[c]) % 8
				if kind == 0 or kind == 1 or kind == 6:
					counts[clampi(int(fmod(sph[c + 3], TreeVolumes.AO_UNIT) / TreeVolumes.RANK_UNIT), 0, 3)] += 1
			var n: int = counts[0] + counts[1] + counts[2] + counts[3]
			ranks_ok = ranks_ok and n > 0 and counts.max() - counts.min() <= 1
	_check(ranks_ok, "the 3D trees' falling cards in four quarters as many each")


func _test_volume_seasons_snow_bits() -> void:
	# The seasons' bits only on a look's winter: the winter's wood a tube
	# of 128 and a ribbon of 64 (a piece's wood is 32, p3d_wood.PIECE_TUBE_BITS), never on what is drawn all the year.
	var plain := true
	for sp: int in TreeVolumes.looks:
		var all: Array = TreeVolumes.looks[sp] + TreeVolumes.young.get(sp, []) + TreeVolumes.stumps.get(sp, [])
		all.append_array(TreeVolumes.pieces.get(sp, {}).values())
		all.append_array(TreeVolumes.sapling.get(sp, []))
		for lk: Dictionary in all:
			for part: Dictionary in lk.parts:
				var pc: PackedFloat32Array = part.custom
				for c in range(0, pc.size(), 16):
					var kb := int(pc[c])
					plain = plain and (kb % 8 != 4 or (kb >> 3) & 192 == 0)
	_check(plain, "the seasons' bits (the winter's wood, a ribbon) only on the looks' winters")


func _test_volume_seasons_stump_snow() -> void:
	# A stump's cushions of snow (TreeVolumes._cushions, stump23.snow_layer): one a face of its wood's cuts facing up,
	# after its wood, a clump of CUSHION_BIT (with BREAK_BIT on a broken trunk's break), its corners at the face's middle,
	# the face's normal and radius; a log and a fallen trunk have none (their wood's layer of snow is the shader's).
	var cushioned := true
	var stumps := 0
	for sp: int in TreeVolumes.stumps:
		for st: Dictionary in TreeVolumes.stumps[sp]:
			cushioned = cushioned and _cushions_on(st, TreeVolumes.CUSHION_BIT) == 1
			stumps += 1
	for sp: int in TreeVolumes.pieces:
		var lying: Dictionary = TreeVolumes.pieces[sp]
		for kind: int in lying:
			var broken: bool = TreeLooks.PIECES[kind] == "broken"
			cushioned = cushioned and _cushions_on(lying[kind],
				TreeVolumes.CUSHION_BIT + TreeVolumes.BREAK_BIT if broken else -1) == (1 if broken else 0)
	_check(cushioned and stumps > 0, "a 3D stump's cut and a broken trunk's break hold a cushion of snow, a log none")
	var code := TreeVolumeShader.code + FileAccess.get_file_as_string("res://shaders/tree_seasons.gdshaderinc")
	var same := code.contains("const float RANK_UNIT = %.1f;" % TreeVolumes.RANK_UNIT)
	same = same and code.contains("const float AO_UNIT = %.1f;" % TreeVolumes.AO_UNIT)
	for kv: Array in [["EVERGREEN", TreeVolumes.YEAR_EVERGREEN], ["BARE", TreeVolumes.YEAR_BARE],
			["DRY", TreeVolumes.YEAR_DRY], ["DEAD", TreeVolumes.YEAR_DEAD], ["HOT", TreeVolumes.YEAR_HOT]]:
		same = same and code.contains("const int YEAR_%s = %d;" % kv)
	same = same and code.contains("const float WINTER_BIT = 128.0;") \
		and code.contains("const float RIBBON_BIT = 64.0;") \
		and code.contains("const float CUSHION_BIT = %.1f;" % TreeVolumes.CUSHION_BIT) \
		and code.contains("const float BREAK_BIT = %.1f;" % TreeVolumes.BREAK_BIT)
	_check(same, "the seasons' shader takes TreeVolumes' years and ranks, the winters' bits")
	TreeVolumes.use_materials([])


## How many cushions of snow look `lk` holds after its wood's other quads, each a clump of `bits` on a face of its
## wood's cuts facing up (but a standing look's cut), at its middle, with its normal and radius, one a face; -1 for
## one that is not so. `bits` -1: none wanted (0 for none).
func _cushions_on(lk: Dictionary, bits: int) -> int:
	var wood: Dictionary = lk.parts[1]
	var cu: PackedFloat32Array = wood.custom
	var pos: PackedVector3Array = wood.pos
	var nrm: PackedVector3Array = wood.nrm
	var faces := []
	var count := 0
	var seen_cushion := false
	for q: int in wood.quads:
		var kb := int(cu[q * 16])
		if kb % 8 == 5 and (kb >> 3) & 1 == 0 and nrm[q * 4].normalized().y >= TreeVolumes.CUSHION_UP:
			if seen_cushion:
				return -1
			faces.append(q)
		elif kb % 8 == 0 and (kb >> 3) & TreeVolumes.CUSHION_BIT != 0:
			seen_cushion = true
			if bits < 0 or kb != 8 * bits or count >= faces.size():
				return -1
			var f: int = faces[count]
			var mid := (pos[f * 4] + pos[f * 4 + 1] + pos[f * 4 + 2] + pos[f * 4 + 3]) / 4.0
			for c in 4:
				if not pos[q * 4 + c].is_equal_approx(mid) or not nrm[q * 4 + c].is_equal_approx(nrm[f * 4].normalized()) \
						or not is_equal_approx(cu[q * 16 + c * 4 + 1], cu[f * 16 + 1]):
					return -1
			count += 1
		elif seen_cushion:
			return -1
	if bits < 0:
		return 0
	return count if count == faces.size() else -1


## Every species' look.yaml is as tools/tree_fit.gd fits it to its looks in 3D (the crown cells the server grows its
## trees by and the rings and axes it holds a body off by: run it after export_p3d.py). A tree of each look grown its
## own height, turned as it stands, has leaves in the cells its 3D crown's cards hang from (clumps, fronds' roots,
## bunches' anchors over the crown's lowest cells); grown any own height, turned any way, on a foot of either parity,
## each look has crown points over its trunk's top, by which Growth.standing_look tells it from a stump cut as high,
## and takes no more cells than Growth.height gives (the room a tree is grown in); each variant's looks have trunks of
## heights of their own (a look is told by its trunk's).
func _test_tree_fit() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = TreeVolumeShader
	var wood := ShaderMaterial.new()
	wood.shader = TreeVolumes.variant(TreeVolumeShader, ["TUBES"])
	TreeVolumes.use_materials([mat, wood])
	var stale := []
	var bare := []
	var alike := []
	var tall := []
	var missed := []
	var cards := 0
	for sp: int in TreeVolumes.looks:
		var s: Dictionary = Trees.SPECIES[sp]
		var text := TreeFit.fit_text(sp)
		if text == "" or text != Content.text(Content.asset(s, str(s.picture))):
			stale.append(s.id)
		var looks: Array = s.pictures.looks
		var variants: int = s.pictures.variants
		for i in looks.size():
			var look: Dictionary = looks[i]
			var ways := 0
			if look.crown[2] > 0:
				for step in Growth.OWN_STEPS + 1:
					for turn in TreeLooks.TURNS:
						for odd in 2:
							if Growth._probes(look, turn, odd, step).is_empty():
								ways += 1
			if ways > 0:
				bare.append("%s %d (%d ways)" % [s.id, i, ways])
			# Grown its tallest, it takes no more cells than a tree of its size may (Growth.height: the room it needs).
			var most: int = look.trunk + 2
			for turn in TreeLooks.TURNS:
				for odd in 2:
					for p in Growth._offsets(look, turn, odd, Growth.OWN_STEPS):
						most = maxi(most, p.y + 2)
			if most > Growth.height(sp, [0.7, 0.9, 1.0][i / variants]):
				tall.append("%s %d (%d cells)" % [s.id, i, most])
			for j in range(i + 1, looks.size()):
				if looks[j].variant == look.variant and looks[j].trunk <= look.trunk:
					alike.append("%s %d, %d" % [s.id, i, j])
			# Grown in a world, turned off every eighth (an odd TreeLooks.TURNS-th), not its look's height.
			var col := Vector2i(15, 15)
			while Growth.turn_of(col) % 2 == 0 or Growth.own_step(col) == Growth.OWN_LOOK:
				col.x += 2
			var w := WorldData.new(60, Vector2i(col.x + 12, 28))
			var foot := 2
			var turn := Growth.turn_of(col)
			var points: Array[Vector3i] = []
			for p in Growth._offsets(look, turn, foot & 1, Growth.own_step(col)):
				points.append(Vector3i(col.x + p.x, foot + p.y, col.y + p.z))
			Growth.fill(w, points, 0, points.size())
			var grown := Growth.own_scale(col)
			var crown: Dictionary = TreeVolumes.looks[sp][i].parts[0]
			var pos: PackedVector3Array = crown.pos
			var custom: PackedFloat32Array = crown.custom
			for q in int(crown.quads):
				if not int(custom[q * 16]) % 8 in [0, 1, 6]:
					continue
				var at: Vector3 = pos[q * 4] * TreeFit.TEX / TreeFit.CELL
				if at.y < TreeFit.CROWN_LOW + 1:
					continue
				var off := TreeLooks.to_world(Vector2(at.x, at.z) * grown, turn)
				var p := Vector3(col.x + 0.5 + off.x, foot + at.y * grown, col.y + 0.5 + off.y)
				cards += 1
				# Within half a cell (the cells grown are the look's, resampled).
				var leafy := false
				for k in 8:
					var c := Vector3i((p + Vector3(k & 1, (k >> 1) & 1, k >> 2) - Vector3(0.5, 0.5, 0.5)).floor())
					leafy = leafy or w.get_cell(c.x, c.y, c.z) == Mat.LEAVES
				if not leafy:
					missed.append("%s %d %s" % [s.id, i, p - Vector3(col.x, foot, col.y)])
	TreeVolumes.use_materials([])
	_check(not TreeVolumes.looks.is_empty() and stale.is_empty(),
		"every look.yaml is as tools/tree_fit.gd fits it to its 3D looks: %s" % [stale])
	_check(bare.is_empty(), "every look has crown points over its trunk's top, grown and turned any way: %s" % [bare])
	_check(alike.is_empty(), "each variant's looks have trunks of their own heights: %s" % [alike])
	_check(tall.is_empty(), "a tree grown its tallest takes no more cells than Growth.height gives: %s" % [tall])
	_check(cards > 0 and missed.is_empty(), "a tree grown of a look has leaves where its 3D crown's cards hang from, "
		+ "within half a cell (%d of %d missed): %s" % [missed.size(), cards, missed.slice(0, 12)])


## An old world's trees of every species drawn in 3D (grown before their species' pictures, a chunk saved at an
## earlier WorldCells.TREE_LOOKS than its look.yaml's `since`) are grown again as their looks and drawn so: each is
## found among its looks (standing_look) and its chunk is that look's quads. The 3D trees stand on their pictures'
## cells; a change of those cells raises `since` with TREE_LOOKS, and the old worlds' trees grow again so.
func _test_volume_regrow() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = TreeVolumeShader
	var wood := ShaderMaterial.new()
	wood.shader = TreeVolumes.variant(TreeVolumeShader, ["TUBES"])
	TreeVolumes.use_materials([mat, wood])
	var bad := []
	var inside := []
	var unscaled := []
	var rays = SunRays.new()
	rays._down = Vector3(0.5, -1.0, 0.3).normalized()
	rays._across = Vector2(-0.3, 0.5).normalized()
	for sp: int in TreeVolumes.looks:
		var s: Dictionary = Trees.SPECIES[sp]
		var w := WorldData.new(48, Vector2i(32, 32))
		for z in 32:
			for x in 32:
				w.set_cell(x, 0, z, Mat.GRASS)
		var col := Vector2i(8, 8)
		w.add_tree(col.x, col.y, sp)
		var old: Array[Vector3i] = old_tree(w, col.x, 1, col.y, s)
		Growth.fill(w, old, 0, old.size())
		var crown := Growth.regrow(w, col, sp, 48)
		Growth.fill(w, crown, 0, crown.size())
		var i := Growth.standing_look(w, col)
		var mesh := TreeVolumes.build(w, 0, 0)
		var quads := 0
		if mesh != null:
			for k in mesh.get_surface_count():
				quads += mesh.surface_get_array_len(k) / 4
		var since: int = s.pictures.since
		# (Its look's quads and its fruit's: TreeVolumes._fruits.)
		var laid: int = TreeVolumes.looks[sp][i].quads + int(TreeVolumes.looks[sp][i].get("fruit", {}).get("quads", 0)) \
			if i >= 0 else 0
		if i < 0 or Growth.outgrown([[col, sp]], since - 1).size() != 1 or quads != laid:
			bad.append("%s (look %d, %d quads)" % [s.id, i, quads])
			continue
		# Its sun's shafts start where they come out of its crown drawn in 3D (its rings), not inside it.
		var rings := TreeVolumes.crown_rings(w, col)
		# The rings grow with the tree's own height (Growth.own_scale), as its corners do.
		var own: PackedFloat32Array = TreeVolumes.looks[sp][i].get("rings", PackedFloat32Array())
		var grown := Growth.own_scale(col) if TreeVolumes.own_heights else 1.0
		if own.size() != rings.size():
			unscaled.append(s.id)
		else:
			for j in own.size():
				if absf(rings[j] - own[j] * grown) > 0.0001:
					unscaled.append(s.id)
					break
		if TreeVolumes.looks[sp][i].parts[0].quads > 0 and rings.is_empty():
			inside.append("%s: no rings" % s.id)
			continue
		if rings.is_empty():
			continue
		# From all over the crown's outline on its middle plane (where _plan starts them).
		var job = SunRays.TreeJob.new()
		job.col = col
		rays._crowns.clear()
		job.foot = rays._crown(w, col).x
		job.rings = rings
		var mid := Vector2(col.x + 0.5, col.y + 0.5) * WorldData.CELL
		var across: Vector2 = rays._across
		var down: Vector3 = rays._down
		for o in SunRays._ring_outline(rings):
			for side in [-0.9, 0.0, 0.9]:
				var x: float = o.z * side
				var top: Vector3 = rays._out_of_crown(w, job, Vector3(mid.x + across.x * x, job.foot + o.x,
					mid.y + across.y * x))
				var below := top + down * SunRays.OUT_STEP
				if Vector2(below.x, below.z).distance_to(mid) < SunRays._ring_reach(rings, below.y - job.foot) \
						and not rays._under(w, below):
					inside.append("%s: from %.2f, %.2f" % [s.id, o.x, x])
	_check(not TreeVolumes.looks.is_empty() and bad.is_empty(),
		"an old world's trees of the species drawn in 3D grow again as their looks and are drawn in 3D: %s" % [bad])
	_check(inside.is_empty(), "the sun's shafts of a tree drawn in 3D start where they come out of its crown: %s" % [inside])
	_check(unscaled.is_empty(), "a tree's crown rings grow with its own height: %s" % [unscaled])
	rays.free()
	TreeVolumes.use_materials([])


## Snow off the crowns (CrownSnow): the trees hold it as tree_seasons.gdshaderinc grows it (the
## same SNOW_FIRST, SNOW_FULL), none before the first of it, all at the full; a spruce holds it, a
## palm of the hot zones none.
func _test_crown_snow() -> void:
	var src := FileAccess.get_file_as_string("res://shaders/tree_seasons.gdshaderinc")
	_check(src.contains("SEASON_SNOW_FIRST = %s;" % str(CrownSnow.SNOW_FIRST)), "crown snow: SNOW_FIRST as the trees' shader")
	_check(src.contains("SEASON_SNOW_FULL = %s;" % str(CrownSnow.SNOW_FULL)), "crown snow: SNOW_FULL as the trees' shader")
	var game := {"clock": {"snow": 0.0}}
	var snow = CrownSnow.new(game, null)
	_check(snow.held() == 0.0, "crown snow: none on bare ground")
	game.clock.snow = CrownSnow.SNOW_FULL
	_check(is_equal_approx(snow.held(), 1.0), "crown snow: all of it at the full cover")
	snow.free()
	var ids: Array = Trees.SPECIES.map(func(s: Dictionary) -> String: return s.id)
	var spruce: int = ids.find("plants:spruce")
	_check(spruce >= 0 and CrownSnow.holds(spruce, Vector2i(3, 4)), "crown snow: a spruce holds snow")
	for i in Trees.SPECIES.size():
		if TreeVolumes.year_of(i, Vector2i(3, 4)) == TreeVolumes.YEAR_HOT:
			_check(not CrownSnow.holds(i, Vector2i(3, 4)), "crown snow: none on %s" % Trees.SPECIES[i].id)
	_check(not CrownSnow.holds(-1, Vector2i.ZERO), "crown snow: none off no tree")


## The crowns' baked shade (tools/art/trees/src/crown_shade.py, run after the exports): every grown and young tree's
## crown has it, from open cards to dark ones, whole numbers 0..15 beside the leaf word; the saplings and the bushes none.
func _test_crowns_shaded() -> void:
	var bare := []
	var whole := true
	var none := true
	for looks: Dictionary in [TreeVolumes.looks, TreeVolumes.young, TreeVolumes.sapling, TreeVolumes.bush_looks]:
		var shaded := looks == TreeVolumes.looks or looks == TreeVolumes.young
		for sp: int in looks:
			for lk: Dictionary in looks[sp]:
				if lk.parts[0].quads == 0:
					continue
				var sph: PackedFloat32Array = lk.parts[0].spheroid
				var lo := INF
				var hi := 0.0
				for c in range(3, sph.size(), 4):
					var level := floorf(sph[c] / TreeVolumes.AO_UNIT)
					lo = minf(lo, level)
					hi = maxf(hi, level)
					whole = whole and sph[c] == floorf(sph[c]) and level <= 15.0
				if shaded and (lo > 2.0 or hi < 8.0) and not bare.has(sp):
					bare.append(sp)
				none = none and (shaded or hi == 0.0)
	_check(bare.is_empty(), "every tree's crown has its baked shade (crown_shade.py run after the export), but %s" % str(bare))
	_check(whole and none, "the baked shade is whole beside the leaf word, none on saplings and bushes")


## The crowns as tools/art/trees/src/order_crowns.py lays them out (SHADERS-3B; run after the exports): in every
## look of a tree, a young tree, a sapling and a bush the crown's cards from the highest down (a GPU that tests depth
## first then shades few of the hidden ones' pixels), and each leaf clump's card inside its module and over all of
## its module's leaves (the shader's corner = UV x MODULE: a card cut too far would lose leaves; a sapling's leaf
## over its mirror's too, a bush's clump with berries over its berried copy's).
func _test_crowns_ordered() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = TreeVolumeShader
	TreeVolumes.dress(mat)
	var atlas: Texture2D = mat.get_shader_parameter("codes")
	var sets: PackedVector4Array = mat.get_shader_parameter("module_cells")
	_check(atlas != null and sets.size() > 0, "the drawings' atlas and its leaf modules are given")
	if atlas == null or sets.is_empty():
		return
	var img := atlas.get_image()
	var boxes := {}
	var unordered := []
	var cut := []
	for looks: Dictionary in [TreeVolumes.looks, TreeVolumes.young, TreeVolumes.sapling, TreeVolumes.bush_looks]:
		for sp: int in looks:
			for lk: Dictionary in looks[sp]:
				var part: Dictionary = lk.parts[0]
				var pos: PackedVector3Array = part.pos
				var uv: PackedVector2Array = part.uv
				var cu: PackedFloat32Array = part.custom
				var tone: Color = part.tone
				var bush := roundi(tone.r * 255.0) >= 128
				var at: Vector4 = sets[roundi(tone.g * 255.0)]
				var high := INF
				for q: int in part.quads:
					var word := roundi(cu[q * 16])
					if word % 8 in [2, 3]:
						continue
					var y := (pos[q * 4].y + pos[q * 4 + 1].y + pos[q * 4 + 2].y + pos[q * 4 + 3].y) * 0.25
					if y > high + 1e-4 and not unordered.has(sp):
						unordered.append(sp)
					high = minf(high, y)
					var bits := word >> 3
					if word % 8 != 0 or (bits & 112 != 0 and bits < 256):
						continue
					var ms := [bits % 8]
					if bits >= 256:
						ms = [8 * (bits / 256 - 1) + bits % 8] if bush else [8 * (bits / 256) + bits % 8]
						ms.append(ms[0] + 16 if bush else ms[0] ^ 4)
						if bush and bits & 128 == 0:
							ms.pop_back()
					var lo := Vector2(INF, INF)
					var hi := -lo
					for c in 4:
						lo = lo.min(uv[q * 4 + c] * TreeVolumes.MODULE)
						hi = hi.max(uv[q * 4 + c] * TreeVolumes.MODULE)
					for m: int in ms:
						var key := Vector3i(int(at.x), int(at.y), m)
						if not boxes.has(key):
							boxes[key] = _leaves_box(img, Vector2i(int(at.x) + (m % 8) * TreeVolumes.MODULE,
								int(at.y) + (m / 8) * TreeVolumes.MODULE))
						var b: Rect2i = boxes[key]
						if b.has_area() and (lo.x > b.position.x + 0.01 or lo.y > b.position.y + 0.01
								or hi.x < b.end.x - 0.01 or hi.y < b.end.y - 0.01 or lo.x < -0.01 or lo.y < -0.01
								or hi.x > TreeVolumes.MODULE + 0.01 or hi.y > TreeVolumes.MODULE + 0.01) \
								and not cut.has(sp):
							cut.append(sp)
	_check(unordered.is_empty(), "every 3D crown's cards are laid from the highest down (order_crowns.py run after "
		+ "the exports): %s" % str(unordered))
	_check(cut.is_empty(), "every leaf clump's card covers its module's leaves and no more than its module: %s" % str(cut))


## The box of the leaves (or the dark disc under them: alpha 16 or 32) of the module at `at` in the atlas `img`.
static func _leaves_box(img: Image, at: Vector2i) -> Rect2i:
	var out := Rect2i()
	for y in TreeVolumes.MODULE:
		for x in TreeVolumes.MODULE:
			var c := at + Vector2i(x, y)
			if c.x < img.get_width() and c.y < img.get_height() and int(round(img.get_pixelv(c).a * 255.0)) & 48 != 0:
				out = Rect2i(c - at, Vector2i.ONE) if not out.has_area() else out.expand(c - at).expand(c - at + Vector2i.ONE)
	return out


## What hangs on a trunk is drawn against its bark, not in it (BarkHang.off, WorldData.bark_at): each species' thin and
## thick trunks, whichever way they stand turned, on their four sides at three levels; the stump a tree leaves; a trunk
## drawn by its cells (TrunkMesher). A light hung there as a note does. A young tree's stem, a wall and a trunk gone move
## nothing.
func _test_hung_on_trunks() -> void:
	var wrong: Array[String] = []
	var farthest := 0.0
	var kept := 0
	for kind in Trees.SPECIES.size():
		if Trees.SPECIES[kind].pictures.is_empty():
			continue
		for i in 4:
			var w := _flat(32)
			var placed := _placed(w)
			var col := _sized(kind, i / 2 * 2, 9 + i % 2 * 6)
			Growth.place(w, col.x, 1, col.y, kind, 1.0)
			var foot := [0]
			var rings := Growth.rings_at(w.trunk_look(col, foot), col, foot[0])
			for side in 4:
				for y in [1, 2, 3]:
					if w.get_cell(col.x, y, col.y) == Mat.LOG:
						var out := _hung_out(placed, col, y, side, rings, "%s %d" % [Trees.SPECIES[kind].id, i], wrong)
						farthest = maxf(farthest, out)
						kept += 1 if out == 0.0 else 0
	_check(wrong.is_empty(), "a note on a trunk is drawn against its bark: %d not, %s" % [wrong.size(), wrong.slice(0, 4)])
	_check(farthest > 1.0 and kept > 100, "the thickest trunk holds it over a cell farther out than its cell, the thin ones"
		+ " where its cell is: %.2f, %d" % [farthest, kept])
	# The thickest oak: a lantern, a wide canvas half on a wall beside the trunk, its stump, no trunk.
	var oak := Trees.index("plants:oak")
	var w := _flat(48)
	var placed := _placed(w)
	var col := _sized(oak, 2, 21)
	Growth.place(w, col.x, 1, col.y, oak, 1.0)
	var south := Vector3i(col.x, 1, col.y + 1)
	var out := BarkHang.off(placed, "tools:note", south, 0)
	placed.put_light("tools:lantern", south, 0.0, 0, 1)
	var lamp: Dictionary = placed.light_at(south)
	_check(out.z > WorldData.CELL * 0.5 and not lamp.is_empty() and BarkHang.off_of(placed, lamp).is_equal_approx(out),
		"a lantern hung on the trunk is drawn as far out as a note: %s" % out)
	_check(BarkHang.off(placed, "tools:lantern", south, 0, Placed.HANG_NONE) == Vector3.ZERO,
		"a lantern standing by the trunk stays in its cell")
	w.set_cell(col.x + 1, 1, col.y, Mat.STONE)
	var wide := BarkHang.off(placed, "tools:canvas_wide", south, 0)
	_check(is_equal_approx(wide.z, out.z) and wide.x == 0.0, "a wide canvas on it and a wall beside it only comes out: %s" % wide)
	w.set_cell(col.x + 1, 1, col.y, Mat.AIR)
	Felling.clear(w, Vector3i(col.x, 2, col.y))
	var wrong_stump: Array[String] = []
	var foot := [0]
	var stump := w.trunk_look(col, foot)
	var cut := _hung_out(placed, col, 1, 2, Growth.rings_at(stump, col, foot[0]), "stump", wrong_stump)
	_check(Growth.stump_look(w, col) >= 0 and wrong_stump.is_empty() and cut > 0.0, "on its stump a note is drawn against"
		+ " the stump's bark: %s" % [wrong_stump])
	w.set_cell(col.x, 1, col.y, Mat.AIR)
	w.remove_tree(col.x, col.y)
	_check(BarkHang.off(placed, "tools:note", south, 0) == Vector3.ZERO, "the trunk gone, the note is in its cell")
	# A trunk drawn by its cells: its box, wider at the foot.
	for y in range(1, 5):
		w.set_cell(col.x, y, col.y, Mat.LOG)
	w.add_tree(col.x, col.y, oak)
	var by_cells: Array[String] = []
	for y in [1, 2]:
		var box := Growth.trunk_box(oak, col, y - 1)
		var flare := Growth.FOOT_FLARE if y == 1 else 0
		var off := BarkHang.off(placed, "tools:note", Vector3i(col.x, y, col.y + 1), 0) / WorldData.CELL
		if absf(off.z - maxf(0.0, (box.end.y + flare - 8 + BarkHang.GAP) / 8.0)) > 0.001:
			by_cells.append("%d: %s" % [y, off])
	_check(w.trunk_look(col).is_empty() and by_cells.is_empty(), "on a trunk drawn by its cells it is drawn against its box: %s"
		% [by_cells])
	# A young tree's stem is thinner than its cell; a stone wall is no trunk.
	var young := _flat(32)
	young.set_field(Vector3i(9, 0, 9), ["plants:oak_sapling", 0.0, 1.0, "plants:oak"])
	Growth.place_young(young, 9, 1, 9, oak)
	young.set_cell(15, 1, 9, Mat.STONE)
	var by := _placed(young)
	_check(young.get_cell(9, 1, 9) == Mat.LOG and BarkHang.off(by, "tools:note", Vector3i(9, 1, 10), 0) == Vector3.ZERO
		and BarkHang.off(by, "tools:note", Vector3i(15, 1, 10), 0) == Vector3.ZERO,
		"by a young tree's stem and on a stone wall a note is where its cell is")


## The first column from `from` on (both ways, on the trees' lattice) where species `kind` grows to look size `size` (0
## thin .. 2 thick).
func _sized(kind: int, size: int, from: int) -> Vector2i:
	var s: Dictionary = Trees.SPECIES[kind]
	for i in 64:
		var c := Vector2i(from + 2 * (i % 4), from + 2 * (i / 4))
		if Growth.look_index(s, c, 1.0) / int(s.pictures.get("variants", TreeLooks.VARIANTS)) == size:
			return c
	return Vector2i(from, from)


## How far out of its cell (cells) a note on side `side` (Placed.SIDES) of the trunk in column `col` of `placed`'s world
## at level `y` is drawn; into `wrong`, named `what`, one whose back is in the bark `rings` (Growth.rings_at) at its
## level, or farther off it than BarkHang.GAP and its cell's face both, or beside the trunk's axis at its middle.
func _hung_out(placed: Placed, col: Vector2i, y: int, side: int, rings: PackedFloat32Array, what: String,
		wrong: Array[String]) -> float:
	var way := Vector2(Placed.SIDES[side].x, Placed.SIDES[side].z)
	var cell := Vector3i(col.x, y, col.y) + Placed.SIDES[side]
	var off := BarkHang.off(placed, "tools:note", cell, (side + 2) % 4) / WorldData.CELL
	var out := Vector2(off.x, off.z).dot(way)
	var aside := Vector2(off.x, off.z).dot(way.orthogonal())
	var mid := Vector2(col.x + 0.5, col.y + 0.5)
	var bark := -INF
	for i in 41:
		var ring := TreeLooks.ring_at(rings, y + i / 40.0)
		bark = maxf(bark, ring.z + (Vector2(ring.x, ring.y) - mid).dot(way))
	var axis := TreeLooks.ring_at(rings, y + 0.5)
	var lean := (Vector2(axis.x, axis.y) - mid).dot(way.orthogonal())
	if 0.5 + out < bark or 0.5 + out > maxf(bark + BarkHang.GAP / TreeLooks.TEXELS_CELL, 0.5) + 0.02 \
			or absf(aside - lean) > 0.001 or off.y != 0.0:
		wrong.append("%s, side %d, level %d: its back at %.3f, the bark at %.3f" % [what, side, y, 0.5 + out, bark])
	return out
