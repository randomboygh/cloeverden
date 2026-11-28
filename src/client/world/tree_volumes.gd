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
## normal, uv and foot (UV2) as the engine keeps them, its tree's (COLOR) a byte each, its own (CUSTOM0) and its
## crown's spheroid (CUSTOM1) as floats (as halves the Compatibility renderer reads only their first two, see
## docs/systems/rendering/pitfalls.md).
##
## The files are read the first time the switch is on (switch, use_materials): a player who never turns it on pays
## nothing for them.

const Content := preload("res://src/shared/content/content.gd")
const Yaml := preload("res://src/shared/content/yaml.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const WorldCells := preload("res://src/shared/world/world_cells.gd")
const TreeSprites := preload("res://src/client/world/tree_sprites.gd")

const CELL := WorldCells.CELL
## How many frond drawings and sets of leaf modules the shader takes (its uniform arrays).
const DRAWINGS := 4
## The most quads a chunk's mesh may have (its index array is cut from one made once).
const MAX_QUADS := 1 << 16
## World units the shader lays a card out past its place (a clump's half side and LIFT, the wind): the margin
## of a chunk's culling box.
const CARD_ROOM := 1.2

## The «Отладка» switch: species with a 3D look are drawn so (Settings.volume_trees).
static var on := false
## Species index -> its looks (as look.yaml's): {quads, reach: Vector3 (y of the middle, half height, radius: a
## spheroid about the trunk holding the crown, world units), parts: the crown's (cards and core) and the wood's
## (tubes), each {quads, pos, nrm, uv, custom, col and spheroid (its corners' COLOR and CUSTOM1, the same for every
## tree of the look)}}.
static var looks := {}
## Species index -> the drawing its looks use (an index of the shader's arrays: a frond's or a set of modules').
static var drawing := {}
## Species index -> its bark map (an index of the shader's bark_cells).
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
	var fronds := []
	var barks := []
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
					or wood >= quads or int(custom[cut * 4]) % 8 != 4 or int(custom[cut * 4 - 4]) % 8 == 4:
				mine.clear()
				break
			var parts := []
			for b: Vector3i in [Vector3i(0, cut, quads - wood), Vector3i(cut, n, wood)]:
				parts.append({"quads": b.z, "pos": pos.slice(b.x, b.y), "nrm": nrm.slice(b.x, b.y),
					"uv": uv.slice(b.x, b.y), "custom": custom.slice(b.x * 4, b.y * 4)})
			mine.append({"quads": quads, "reach": Vector3(float(r[0]), float(r[1]), float(r[2])), "parts": parts})
		if mine.is_empty():
			push_warning("tree volumes: the looks of %s do not match their quads" % p.volume)
			continue
		if data.has("modules") and modules.size() < DRAWINGS:
			drawing[i] = modules.size()
			modules.append([pics.size(), data.modules])
		elif data.has("frond") and fronds.size() < DRAWINGS:
			drawing[i] = fronds.size()
			fronds.append([pics.size(), data.frond])
		else:
			continue
		looks[i] = mine
		bark[i] = pics.size()
		barks.append(data.bark)
		pics.append(img)
		# The look's own, the same for each of its trees: its species' ramp row, drawing and bark map (COLOR), its
		# crown's spheroid (CUSTOM1: its middle's height over the foot, half height, radius).
		var tone := Color(TreeSprites.ramp_rows.get(i, 0) / 255.0, drawing[i] / 255.0, bark[i] / 255.0, 0.0)
		for lk: Dictionary in mine:
			var r: Vector3 = lk.reach
			var one := PackedFloat32Array([r.x, r.y, r.z, 0.0]).to_byte_array()
			for part: Dictionary in lk.parts:
				var n: int = part.pos.size()
				var col := PackedColorArray()
				col.resize(n)
				col.fill(tone)
				part.col = col
				part.spheroid = _repeat(one, n).to_float32_array()
	if pics.is_empty():
		return false
	# The atlas: the drawings one under the other.
	var w := 1
	var h := 0
	var at := []
	for img: Image in pics:
		at.append(h)
		w = maxi(w, img.get_width())
		h += img.get_height()
	var a := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for k in pics.size():
		a.blit_rect(pics[k], Rect2i(Vector2i.ZERO, pics[k].get_size()), Vector2i(0, at[k]))
	codes = ImageTexture.create_from_image(a)
	var cells := PackedVector4Array()
	var axes := PackedVector4Array()
	var sizes := PackedVector4Array()
	var mods := PackedVector4Array()
	var bks := PackedVector4Array()
	for v in [cells, axes, sizes, mods]:
		v.resize(DRAWINGS)
	bks.resize(DRAWINGS * 2)
	for k in barks.size():
		var b: Array = barks[k]
		bks[k] = Vector4(float(b[0]), float(b[1]) + float(at[k]), float(b[2]), float(b[3]))
	for k in fronds.size():
		var f: Array = fronds[k][1]
		var y0 := float(at[fronds[k][0]])
		cells[k] = Vector4(float(f[0]), float(f[1]) + y0, float(f[2]), float(f[3]))
		axes[k] = Vector4(float(f[4]), float(f[5]), float(f[6]), float(f[7]))
		sizes[k] = Vector4(float(f[8]), float(f[9]), float(f[10]), float(f[11]))
	for k in modules.size():
		var m: Array = modules[k][1]
		mods[k] = Vector4(float(m[0]), float(m[1]) + float(at[modules[k][0]]), float(m[3]), float(m[4]))
	_uniforms = {"codes": codes, "frond_cells": cells, "frond_axes": axes, "frond_sizes": sizes, "module_cells": mods,
		"bark_cells": bks}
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
		if quads + lk.quads > MAX_QUADS:
			break
		var p := Vector3(c.x + 0.5, foot[0], c.y + 0.5) * CELL
		var t := Transform3D(Basis(Vector3.UP, -Growth.turn_of(c) * PI / 4.0), p)
		for k in surfaces.size():
			surfaces[k].add(lk.parts[k], t, Vector2(p.x, p.z))
		var r: Vector3 = lk.reach
		quads += lk.quads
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


## A surface of a chunk's mesh as its trees' parts are appended to it (build): the part of a look turned and moved
## to its tree's foot by `t`, the foot (UV2) its own.
class _Surface:
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var custom := PackedFloat32Array()
	var spheroid := PackedFloat32Array()
	var quads := 0

	func add(part: Dictionary, t: Transform3D, foot: Vector2) -> void:
		pos.append_array(t * (part.pos as PackedVector3Array))
		nrm.append_array(Transform3D(t.basis, Vector3.ZERO) * (part.nrm as PackedVector3Array))
		uv.append_array(part.uv)
		custom.append_array(part.custom)
		col.append_array(part.col)
		spheroid.append_array(part.spheroid)
		var f := PackedVector2Array()
		f.resize(part.pos.size())
		f.fill(foot)
		uv2.append_array(f)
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
