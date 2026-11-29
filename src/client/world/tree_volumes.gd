extends RefCounted
## The trees drawn in 3D (the pseudo-3D trees, plan step 2: the library's planning/trees-pseudo-3d/plan.md): a species
## whose look.yaml names a `volume` file (tools/art/trees/src/export_p3d.py, from its approved mockup) is drawn, while
## the «Отладка» switch is on (`on`, Settings.volume_trees), as its tree laid out in 3D instead of its pictures
## (TreeSprites): its crown's leaf clumps or fronds as cards, the dark core inside the crown and the trunk, the limbs
## and the roots as meshes, all of a chunk's trees one mesh (build) of two surfaces, the crowns' and the wood's, drawn
## by tree_volume.gdshader (its light, the sun's shadow, the wind, the window round the player, the fog): the crowns by
## the shader as it is, the wood by its TUBES copy, whose next pass (TUBES and OUTLINE) draws the outline round all
## the wood together, and their shadows by its CASTER copy into the sun's shadow map (variant). A species without the
## file, a stump, a piece of wood and a falling tree stay pictures.
##
## Each look's mesh comes ready from the file (its corners in the tree's own frame, see export_p3d.py): a tree is it
## turned by its turn (Growth.turn_of) and moved to its foot, and the trees of a chunk are those appended, with no loop
## over the corners here (the arrays are turned and joined by the engine). A corner takes 68 bytes: its position,
## normal, uv and foot (UV2) as the engine keeps them, its tree's (COLOR: its species' ramp row, drawing, bark map and
## its turn, which a broadleaf's leaves undo to look their lump's normal up in its map) a byte each, its own (CUSTOM0)
## and its crown's spheroid (CUSTOM1) as floats (as halves the Compatibility renderer reads only their first two, see
## docs/systems/rendering/pitfalls.md).
##
## The files are read the first time the switch is on (switch, use_materials): a player who never turns it on pays
## nothing for them.

const Content := preload("res://src/shared/content/content.gd")
const Yaml := preload("res://src/shared/content/yaml.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const WorldCells := preload("res://src/shared/world/world_cells.gd")
const TreeSprites := preload("res://src/client/world/tree_sprites.gd")

const CELL := WorldCells.CELL
## How many frond drawings and sets of leaf modules the shader takes (its uniform arrays; the broadleaf species of
## one leaf style share its set), and how many bark maps (one a species).
const DRAWINGS := 8
const BARKS := 32
## The codes atlas's width at most (px): the species' drawings side by side in rows.
const ATLAS_W := 1024
## The most quads a chunk's mesh may have (its index array is cut from one made once).
const MAX_QUADS := 1 << 16
## What a tree does over the year, as the shader's seasons take it (tree_seasons.gdshaderinc: COLOR.g's high bits, the
## drawing + 16 x this): an evergreen (snow lies on it), one going bare, one keeping its dry leaves under the snow, a
## dead tree, a tree of the hot zones (no snow, no dry leaves; TreeSprites._year_kind picks them as for the pictures).
const YEAR_EVERGREEN := 0
const YEAR_BARE := 1
const YEAR_DRY := 2
const YEAR_DEAD := 3
const YEAR_HOT := 4
## World units the shader lays a card out past its place (a clump's half side and LIFT, the wind): the margin
## of a chunk's culling box.
const CARD_ROOM := 1.2
## The leaves of the year as the 3D trees' meshes follow them (stage, set_leaves: Sky.leaf_amount): whole (summer, a
## spring come), going (under BARE_UNDER: the trees going bare, and the dead ones, add their winter, a look's
## `winter_*`: the wood their crown hid, the twigs, the balls of snow, p3d_seasons.py), gone (under GONE_UNDER: the
## trees going bare leave their crown out, none of its cards left: tree_seasons.gdshaderinc's year_leaves).
const LEAVES_WHOLE := 0
const LEAVES_GOING := 1
const LEAVES_GONE := 2
const BARE_UNDER := 0.995
const GONE_UNDER := 0.551

## The «Отладка» switch: species with a 3D look are drawn so (Settings.volume_trees).
static var on := false
## Species index -> its looks (as look.yaml's): {quads, reach: Vector3 (y of the middle, half height, radius: a
## spheroid about the trunk holding the crown, world units), parts: the crown's (cards and core) and the wood's
## (tubes), each {quads, pos, nrm, uv, custom, tone and spheroid (its corners' COLOR but the turn and CUSTOM1, the
## same for every tree of the look)}; a look with a winter also winter_quads and winter: its parts as `parts` (its
## balls of snow, its wood)}.
static var looks := {}
## The leaves of the year as the meshes are built now (LEAVES_*, set_leaves).
static var stage := LEAVES_WHOLE
## Species index -> the drawing its looks use (an index of the shader's arrays: a frond's or a set of modules'; 0 for
## a bare tree, which has none).
static var drawing := {}
## Species index -> its bark map (an index of the shader's bark_cells, and of map_cells: a broadleaf's crown lumps'
## normal maps).
static var bark := {}
## The drawings of all the species as codes (see export_p3d.py), one atlas.
static var codes: ImageTexture
## The shader's uniforms for the drawings (dress).
static var _uniforms := {}
## Six indices a quad, made once (build cuts each chunk's from it).
static var _quads := PackedInt32Array()
## The materials given the drawings once the files are read (main.gd: the crowns', the wood's with its outline as its
## next pass, the shadows'), and whether they were (setup, waiting for the switch). A chunk's mesh takes the first two
## as its surfaces' (build).
static var _mats: Array[ShaderMaterial] = []
static var _read := false


## Turns the «Отладка» switch (Settings.volume_trees); the first time on, the files are read.
static func switch(value: bool) -> void:
	on = value
	_read_once()


## The materials of tree_volume.gdshader to give the drawings (the crowns', the wood's, the shadows', see _mats), the
## files read again (now, if the switch is on): the mods may have changed.
static func use_materials(mats: Array) -> void:
	_mats.assign(mats)
	_read = false
	_read_once()


## Every material the 3D trees are drawn with, the next passes too (TreeHits sets them the trees shaken and falling).
static func materials() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for m in _mats:
		var pass_: Material = m
		while pass_ is ShaderMaterial and not out.has(pass_):
			out.append(pass_)
			pass_ = pass_.next_pass
	return out


static func _read_once() -> void:
	if not on or _read or _mats.is_empty():
		return
	_read = true
	setup()
	for m in materials():
		dress(m)


## Reads the 3D looks of every species that has them; false when none has.
static func setup() -> bool:
	looks.clear()
	drawing.clear()
	bark.clear()
	_uniforms.clear()
	codes = null
	var pics := []
	var modules := []
	var styles := {}
	var fronds := []
	var barks := []
	var maps := []
	for i in Trees.SPECIES.size():
		var p: Dictionary = Trees.SPECIES[i].pictures
		if p.is_empty() or str(p.get("volume", "")) == "":
			continue
		var yaml := Yaml.new()
		var data: Variant = yaml.parse(Content.text(p.volume), p.volume)
		if yaml.error != "" or not data is Dictionary or not data.get("looks") is Array \
				or data.looks.size() != p.looks.size() or not data.get("codes") is Array or not data.get("bark") is Array:
			push_warning("tree volumes: cannot read %s %s" % [p.volume, yaml.error])
			continue
		var c: Array = data.codes
		var img := Image.create_from_data(int(c[0]), int(c[1]), false, Image.FORMAT_RGBA8,
			Marshalls.base64_to_raw(str(c[2])))
		var mine := []
		for l: Dictionary in data.looks:
			var r: Array = l.reach
			var quads := int(l.quads)
			var wood := int(l.get("tubes", -1))
			var pos := Marshalls.base64_to_raw(str(l.pos)).to_vector3_array()
			var nrm := Marshalls.base64_to_raw(str(l.nrm)).to_vector3_array()
			var uv := Marshalls.base64_to_raw(str(l.uv)).to_vector2_array()
			var custom := Marshalls.base64_to_raw(str(l.custom)).to_float32_array()
			var n := pos.size()
			# The wood's quads last (export_p3d.py): a tube's kind (CUSTOM0.x) is 4.
			var cut := (quads - wood) * 4
			if n != quads * 4 or nrm.size() != n or uv.size() != n or custom.size() != n * 4 or wood <= 0 \
					or wood > quads or int(custom[cut * 4]) % 8 != 4 or (cut > 0 and int(custom[cut * 4 - 4]) % 8 == 4):
				mine.clear()
				break
			var parts := []
			for b: Vector3i in [Vector3i(0, cut, quads - wood), Vector3i(cut, n, wood)]:
				parts.append({"quads": b.z, "pos": pos.slice(b.x, b.y), "nrm": nrm.slice(b.x, b.y),
					"uv": uv.slice(b.x, b.y), "custom": custom.slice(b.x * 4, b.y * 4)})
			var lk := {"quads": quads, "reach": Vector3(float(r[0]), float(r[1]), float(r[2])), "parts": parts}
			var winter := _winter_of(l)
			if not winter.is_empty():
				lk.winter = winter
				lk.winter_quads = winter[0].quads + winter[1].quads
			mine.append(lk)
		if mine.is_empty():
			push_warning("tree volumes: the looks of %s do not match their quads" % p.volume)
			continue
		if barks.size() >= BARKS:
			push_warning("tree volumes: no room for the bark of %s" % p.volume)
			continue
		# A broadleaf species' modules are its leaf style's (export_p3d.style_codes): one set a style; the oak's own.
		var style := str(data.get("style", ""))
		if data.has("modules") and styles.has(style):
			drawing[i] = styles[style]
		elif data.has("modules") and modules.size() < DRAWINGS:
			drawing[i] = modules.size()
			styles[style] = drawing[i]
			modules.append([pics.size(), data.modules])
		elif data.has("frond") and fronds.size() < DRAWINGS:
			drawing[i] = fronds.size()
			fronds.append([pics.size(), data.frond])
		elif not data.has("modules") and not data.has("frond"):
			drawing[i] = 0
		else:
			continue
		looks[i] = mine
		bark[i] = pics.size()
		barks.append(data.bark)
		# A broadleaf's crown lumps' normal maps: where in its codes, how many a row (none: 0, the oak's rule), how
		# many, and its lumps' heights over their middles and under them (the frame the maps are by).
		var m: Variant = data.get("maps")
		maps.append(m if m is Array and m.size() == 6 and int(m[2]) > 0 and float(m[4]) > 0.0 and float(m[5]) > 0.0
			else [0, 0, 0, 0, 1, 1])
		pics.append(img)
		# The look's own, the same for each of its trees: its species' ramp row, drawing and bark map (COLOR, the
		# tree's turn added by build), its crown's spheroid (CUSTOM1: its middle's height over the foot, half height,
		# radius) and its leaves, the crown's cards' quarters in autumn with them (ranked).
		var tone := Color(TreeSprites.ramp_rows.get(i, 0) / 255.0, drawing[i] / 255.0, bark[i] / 255.0, 0.0)
		var leaves := leaf_word(data)
		var half := float(data.frond[11]) * 0.5 / TEXELS if data.get("frond") is Array and data.frond.size() == 12 \
			else 0.0
		for lk: Dictionary in mine:
			var r: Vector3 = lk.reach
			var one := PackedFloat32Array([r.x, r.y, r.z, leaves]).to_byte_array()
			for part: Dictionary in lk.parts + lk.get("winter", []):
				part.tone = tone
				part.spheroid = _repeat(one, part.pos.size()).to_float32_array()
			lk.parts[0].spheroid = ranked(lk.parts[0], r, leaves, half)
	if pics.is_empty():
		return false
	# The atlas: the drawings side by side in rows at most ATLAS_W wide (one under the other, it outgrew what a phone
	# takes).
	var w := 1
	var x := 0
	var y := 0
	var row_h := 0
	var at: Array[Vector2i] = []
	for img: Image in pics:
		if x > 0 and x + img.get_width() > ATLAS_W:
			x = 0
			y += row_h
			row_h = 0
		at.append(Vector2i(x, y))
		x += img.get_width()
		w = maxi(w, x)
		row_h = maxi(row_h, img.get_height())
	# Under the drawings a row a set of leaf modules: each module's columns' tops (a dry crown's cap of snow, tops).
	var tops_y := y + row_h
	w = maxi(w, 8 * MODULE)
	var a := Image.create_empty(w, tops_y + DRAWINGS, false, Image.FORMAT_RGBA8)
	for k in pics.size():
		a.blit_rect(pics[k], Rect2i(Vector2i.ZERO, pics[k].get_size()), at[k])
	for k in modules.size():
		var m: Array = modules[k][1]
		tops(a, Vector2i(int(m[0]), int(m[1])) + at[modules[k][0]], tops_y + k)
	codes = ImageTexture.create_from_image(a)
	var cells := PackedVector4Array()
	var axes := PackedVector4Array()
	var sizes := PackedVector4Array()
	var mods := PackedVector4Array()
	var bks := PackedVector4Array()
	var lumps := PackedVector4Array()
	var heights := PackedVector2Array()
	for v in [cells, axes, sizes, mods]:
		v.resize(DRAWINGS)
	bks.resize(BARKS)
	lumps.resize(BARKS)
	heights.resize(BARKS)
	heights.fill(Vector2.ONE)
	for k in barks.size():
		var b: Array = barks[k]
		bks[k] = Vector4(float(b[0]) + at[k].x, float(b[1]) + at[k].y, float(b[2]), float(b[3]))
		var mp: Array = maps[k]
		if int(mp[2]) > 0:
			lumps[k] = Vector4(float(mp[0]) + at[k].x, float(mp[1]) + at[k].y, float(mp[2]), float(mp[3]))
			heights[k] = Vector2(float(mp[4]), float(mp[5]))
	for k in fronds.size():
		var f: Array = fronds[k][1]
		var o: Vector2i = at[fronds[k][0]]
		cells[k] = Vector4(float(f[0]) + o.x, float(f[1]) + o.y, float(f[2]), float(f[3]))
		axes[k] = Vector4(float(f[4]), float(f[5]), float(f[6]), float(f[7]))
		sizes[k] = Vector4(float(f[8]), float(f[9]), float(f[10]), float(f[11]))
	for k in modules.size():
		var m: Array = modules[k][1]
		var o: Vector2i = at[modules[k][0]]
		mods[k] = Vector4(float(m[0]) + o.x, float(m[1]) + o.y, float(m[3]), float(m[4]))
	_uniforms = {"codes": codes, "frond_cells": cells, "frond_axes": axes, "frond_sizes": sizes, "module_cells": mods,
		"bark_cells": bks, "map_cells": lumps, "map_heights": heights, "tops_at": tops_y}
	if _quads.is_empty():
		_quads.resize(MAX_QUADS * 6)
		for q in MAX_QUADS:
			var b := q * 4
			_quads[q * 6] = b
			_quads[q * 6 + 1] = b + 1
			_quads[q * 6 + 2] = b + 2
			_quads[q * 6 + 3] = b
			_quads[q * 6 + 4] = b + 2
			_quads[q * 6 + 5] = b + 3
	return true


## A leaf module's side (px; export_p3d.py's modules, the shader's MODULE).
const MODULE := 30


## Writes into row `y` of the atlas `a` the tops of the columns of the 8 leaf modules at `at` (a module after another
## in a row, MODULE square): in a texel a column, red the first row with a leaf or the dark disc under them (the code's
## alpha 16 or 32), 255 none, green how many of the module's columns have one (its width: winter23.cap2 makes a cap
## as deep as a part of it); the shader lays a dry crown's cap of snow over them.
static func tops(a: Image, at: Vector2i, y: int) -> void:
	for m in 8:
		var top := PackedInt32Array()
		var wide := 0
		for x in MODULE:
			top.append(255)
			for r in MODULE:
				var c := at + Vector2i(m * MODULE + x, r)
				if c.x < a.get_width() and c.y < a.get_height() and int(round(a.get_pixelv(c).a * 255.0)) & 48 != 0:
					top[x] = r
					wide += 1
					break
		for x in MODULE:
			a.set_pixel(m * MODULE + x, y, Color(top[x] / 255.0, wide / 255.0, 0.0, 1.0))


## A look's leaves for the shader (CUSTOM1.w, tree_volume.gdshader's leaf_lift and leaf_light): its clumps' lift as a
## part of the oak's (volume.yaml's `lift`), in thousandths, + 4096 x (its leaves' light off the oak's rule, `light`,
## in quarter steps + 16).
static func leaf_word(data: Dictionary) -> float:
	var lift := clampf(float(data.get("lift", 1.0)), 0.0, 4.0)
	var light := clampf(float(data.get("light", 0.0)), -4.0, 3.75)
	return roundf(lift * 1000.0) + 4096.0 * (roundf(light * 4.0) + 16.0)


## A look's winter (volume.yaml's `winter_*`: its quads, the first `winter_cards` its balls of snow, the rest its wood)
## as two parts, its balls' and its wood's (as a look's `parts`); [] for none or one that does not match its quads.
static func _winter_of(l: Dictionary) -> Array:
	if not l.has("winter_quads"):
		return []
	var quads := int(l.winter_quads)
	var cards := int(l.get("winter_cards", 0))
	var pos := Marshalls.base64_to_raw(str(l.get("winter_pos", ""))).to_vector3_array()
	var nrm := Marshalls.base64_to_raw(str(l.get("winter_nrm", ""))).to_vector3_array()
	var uv := Marshalls.base64_to_raw(str(l.get("winter_uv", ""))).to_vector2_array()
	var custom := Marshalls.base64_to_raw(str(l.get("winter_custom", ""))).to_float32_array()
	var n := pos.size()
	if n != quads * 4 or nrm.size() != n or uv.size() != n or custom.size() != n * 4 or cards < 0 or cards > quads:
		push_warning("tree volumes: a look's winter does not match its quads")
		return []
	var out := []
	for b: Vector3i in [Vector3i(0, cards * 4, cards), Vector3i(cards * 4, n, quads - cards)]:
		out.append({"quads": b.z, "pos": pos.slice(b.x, b.y), "nrm": nrm.slice(b.x, b.y), "uv": uv.slice(b.x, b.y),
			"custom": custom.slice(b.x * 4, b.y * 4)})
	return out


## Follows the trees' leaves (Sky.leaf_amount: the stage). True when the stage changed with the switch on: the chunks'
## trees are to be drawn again.
static func set_leaves(amount: float) -> bool:
	var now := LEAVES_WHOLE if amount >= BARE_UNDER else (LEAVES_GONE if amount < GONE_UNDER else LEAVES_GOING)
	if now == stage:
		return false
	stage = now
	return on


## A crown card's quarter in autumn adds this to its leaf word (CUSTOM1.w: tree_volume.gdshader's RANK_UNIT, a
## multiple of the word's 4096 over it all).
const RANK_UNIT := 262144.0
## The shader's pixels a world unit (common.gdshaderinc).
const TEXELS := 16.0


## A look's crown part's spheroid (CUSTOM1) at each corner, its leaf word + RANK_UNIT x its card's quarter in autumn:
## the cards that fall (the clumps but the snow's, the fronds) in four quarters as many each, by how far out in the
## crown their middles are (over the spheroid's radii; a frond's `half` x its scale out from its root along its way),
## 3 the outer, which go first (tree_seasons.gdshaderinc's card_rank).
static func ranked(part: Dictionary, r: Vector3, leaves: float, half: float) -> PackedFloat32Array:
	var pos: PackedVector3Array = part.pos
	var nrm: PackedVector3Array = part.nrm
	var custom: PackedFloat32Array = part.custom
	var cards := pos.size() / 4
	var far: Array[Vector2] = []
	for c in cards:
		var kb := roundi(custom[c * 16])
		var bits := kb >> 3
		var k := kb & 7
		if (k == 0 and (bits & 16) == 0) or k == 1:
			var p := pos[c * 4]
			if k == 1 and (bits & 4) == 0:
				p += nrm[c * 4].normalized() * (half * custom[c * 16 + 1])
			far.append(Vector2(Vector3(p.x / r.z, (p.y - r.x) / r.y, p.z / r.z).length_squared(), c))
	far.sort()
	var quarter := PackedFloat32Array()
	quarter.resize(cards)
	for j in far.size():
		quarter[int(far[j].y)] = floorf(4.0 * j / far.size())
	var out := PackedFloat32Array()
	out.resize(cards * 16)
	for c in cards:
		for j in 4:
			var o := c * 16 + j * 4
			out[o] = r.x
			out[o + 1] = r.y
			out[o + 2] = r.z
			out[o + 3] = leaves + RANK_UNIT * quarter[c]
	return out


## `one` repeated `n` times.
static func _repeat(one: PackedByteArray, n: int) -> PackedByteArray:
	var out := one.duplicate()
	while out.size() < one.size() * n:
		out.append_array(out.duplicate())
	out.resize(one.size() * n)
	return out


## Gives a material of tree_volume.gdshader (or its CASTER copy) the drawings and the
## ramps (TreeSprites' atlas).
static func dress(mat: ShaderMaterial) -> void:
	for k in _uniforms:
		mat.set_shader_parameter(k, _uniforms[k])
	mat.set_shader_parameter("frames", TreeSprites.frames)
	mat.set_shader_parameter("ramps_at", TreeSprites.ramps_at)


## The shader's copy that draws the trees' shadows into the sun's shadow map.
static func caster(shader: Shader) -> Shader:
	return variant(shader, ["CASTER"])


## The shader's copy with `names` defined: TUBES (the wood), TUBES and OUTLINE (its outline), CASTER (the shadows).
static func variant(shader: Shader, names: Array) -> Shader:
	var s := Shader.new()
	var defines := ""
	for d: String in names:
		defines += "\n#define " + d
	s.code = shader.code.replace("shader_type spatial;", "shader_type spatial;" + defines)
	return s


## Whether the trees of `species` are drawn in 3D now (TreeSprites leaves them out).
static func takes(species: int) -> bool:
	return on and looks.has(species)


## The trees of the chunk at x0, z0 drawn in 3D, as one mesh: its crowns a surface, its wood the next (each with its
## material, _mats); null for none.
static func build(w, x0: int, z0: int) -> ArrayMesh:
	if not on or looks.is_empty():
		return null
	var surfaces: Array[_Surface] = [_Surface.new(), _Surface.new()]
	var quads := 0
	var foot := [0]
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for c: Vector2i in w.tree_chunks.get(WorldCells.chunk_key(x0, z0), {}):
		var species: int = w.trees.get(c, -1)
		if not looks.has(species):
			continue
		var i := Growth.standing_look(w, c, foot)
		if i < 0:
			continue
		var lk: Dictionary = looks[species][i]
		var year := year_of(species, c)
		# A tree going bare (or a dead one) adds its winter while the leaves go, and once they are gone leaves its
		# crown out (stage).
		var winter: Array = lk.get("winter", []) if stage != LEAVES_WHOLE and (year == YEAR_BARE or year == YEAR_DEAD) \
			else []
		var crown := not (stage == LEAVES_GONE and year == YEAR_BARE)
		var more: int = (lk.quads if crown else lk.parts[1].quads) + (lk.winter_quads if not winter.is_empty() else 0)
		if quads + more > MAX_QUADS:
			break
		var p := Vector3(c.x + 0.5, foot[0], c.y + 0.5) * CELL
		var turn := Growth.turn_of(c)
		var t := Transform3D(Basis(Vector3.UP, -turn * PI / 4.0), p)
		for k in surfaces.size():
			if k > 0 or crown:
				surfaces[k].add(lk.parts[k], t, Vector2(p.x, p.z), turn, year)
		# The winter's balls of snow go with its wood: the wood's outline pass rings them (balls that touch as one).
		for part: Dictionary in winter:
			surfaces[1].add(part, t, Vector2(p.x, p.z), turn, year)
		var r: Vector3 = lk.reach
		quads += more
		lo = lo.min(p + Vector3(-r.z, 0.0, -r.z))
		hi = hi.max(p + Vector3(r.z, r.x + r.y, r.z))
	if quads == 0:
		return null
	var mesh := ArrayMesh.new()
	for k in surfaces.size():
		if surfaces[k].quads == 0:
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surfaces[k].arrays(_quads), [], {},
			(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		if k < _mats.size():
			mesh.surface_set_material(mesh.get_surface_count() - 1, _mats[k])
	# What the shader lays round the corners (the cards, the wind) stays inside the crowns' spheroids.
	mesh.custom_aabb = AABB(lo, hi - lo)
	return mesh


## What the tree of `species` on column `col` does over the year (YEAR_*), as its pictures do (TreeSprites).
static func year_of(species: int, col: Vector2i) -> int:
	var s: Dictionary = Trees.SPECIES[species]
	if s.pictures.get("evergreen", false) and not s.dead:
		return YEAR_HOT
	var kind := Foliage.year_kind(s, hash(col), species)
	if kind == Foliage.KEEPS_LEAVES:
		return YEAR_DRY
	if kind == Foliage.GOES_BARE:
		return YEAR_BARE
	return YEAR_EVERGREEN if kind == Foliage.EVERGREEN else YEAR_DEAD


## A surface of a chunk's mesh as its trees' parts are appended to it (build): the part of a look turned and moved
## to its tree's foot by `t`, the foot (UV2) and the turn (COLOR's alpha, in eighths: Growth.turn_of) its own.
class _Surface:
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var custom := PackedFloat32Array()
	var spheroid := PackedFloat32Array()
	var quads := 0
	var _foot := PackedVector2Array()
	var _tone := PackedColorArray()

	func add(part: Dictionary, t: Transform3D, foot: Vector2, turn: int, year: int) -> void:
		var n: int = part.pos.size()
		pos.append_array(t * (part.pos as PackedVector3Array))
		nrm.append_array(Transform3D(t.basis, Vector3.ZERO) * (part.nrm as PackedVector3Array))
		uv.append_array(part.uv)
		custom.append_array(part.custom)
		spheroid.append_array(part.spheroid)
		var tone: Color = part.tone
		_tone.resize(n)
		_tone.fill(Color(tone.r, (roundf(tone.g * 255.0) + 16.0 * year) / 255.0, tone.b, turn / 255.0))
		col.append_array(_tone)
		_foot.resize(n)
		_foot.fill(foot)
		uv2.append_array(_foot)
		quads += part.quads

	## Its arrays as a mesh takes them, its indices cut from `quads6` (six a quad).
	func arrays(quads6: PackedInt32Array) -> Array:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = pos
		a[Mesh.ARRAY_NORMAL] = nrm
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_COLOR] = col
		a[Mesh.ARRAY_CUSTOM0] = custom
		a[Mesh.ARRAY_CUSTOM1] = spheroid
		a[Mesh.ARRAY_INDEX] = quads6.slice(0, quads * 6)
		return a
