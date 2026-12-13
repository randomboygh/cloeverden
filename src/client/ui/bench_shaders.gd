extends RefCounted
## The benchmark's cases that draw the world with its shaders changed for the time a case is timed
## (Benchmark, `recode`), each what an option of the optimization audit would give at most
## (plan/optimization_audit.md, queue row 2):
## - `stencil`: no opaque shader marks the stencil buffer (DRAW-1A). On GL (PC, browser) a mark written by an
##   opaque shader makes the engine draw the whole opaque scene once more, depth only, before the picture
##   (rasterizer_scene_gles3.cpp:2513 in Godot 4.5.1), so this case times that prepass; on the APK (Mobile)
##   there is no such pass and it must come out at nothing. The player's silhouette behind things and the
##   campfires' drawn shadows are wrong meanwhile.
##   On the Huawei's Mali-G76 (Vulkan, 2026-12-13) it came out at -10.6 ms all the same (optimization row 13 opened
##   again for the APK), so two more cases say whose marks those are and whether the gain is real:
## - `stencil_trees`: only the trees' shader (crowns 3, wood 4, its copies, TreeVolumes.variant) marks nothing;
##   `stencil_crowns` and `stencil_wood` its crowns' mark (3) alone, its wood's (4) alone: whose of the two the cost
##   is (the Huawei: the trees' marks -9.0 of the -10.4 ms, 2026-12-13, row 13 step 2);
## - `same`: the shaders the `stencil` case changes built again unchanged (a comment added): what rebuilding a shader in
##   place does by itself, the control of the two above; the same picture.
## - `alpha_late`: the trees' crowns work out the rest of their light before they throw their empty texels away,
##   as they did before SHADERS-3A (tree_volume.gdshader `ALPHA_LATE`): what the early test saves; the same picture.
## The shaders are found on what the world draws (shaders_in), changed in place and put back after: the
## materials keep them, so whatever uses one changes with it.

## A mark the opaque shaders write ("stencil_mode write, compare_always, 1;").
const STENCIL_WRITE := "stencil_mode write"
## What only the trees' shader (and its copies, TreeVolumes.variant) has.
const TREE_MARK := "const int KIND_CLUMP"
const DEFINES := {"alpha_late": "ALPHA_LATE"}
## The one mark of the trees' shader each case of its own takes out.
const TREE_MARKS := {"stencil_crowns": "stencil_mode write, compare_always, 3;",
	"stencil_wood": "stencil_mode write, compare_always, 4;"}
## What the `same` case adds to a shader to have it built again as it is.
const SAME_MARK := "\n// Built again unchanged for a benchmark case (BenchShaders `same`).\n"


## The shaders of every material drawn under `root` (the 3D view): the instances' own, their meshes', their
## next passes'.
static func shaders_in(root: Node) -> Array:
	var found := {}
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if not n is GeometryInstance3D:
			continue
		var mats: Array = [n.material_override, n.material_overlay]
		var mesh: Mesh = null
		if n is MeshInstance3D:
			mesh = n.mesh
			for i in n.get_surface_override_material_count():
				mats.append(n.get_surface_override_material(i))
		elif n is MultiMeshInstance3D and n.multimesh != null:
			mesh = n.multimesh.mesh
		if mesh != null:
			for i in mesh.get_surface_count():
				mats.append(mesh.surface_get_material(i))
		for m in mats:
			while m is Material:
				if m is ShaderMaterial and m.shader != null:
					found[m.shader] = true
				m = m.next_pass
	return found.keys()


## Changes the shaders of `shaders` as case `what` wants (see the top); what each was, to put back (restore).
static func recode(shaders: Array, what: String) -> Dictionary:
	var saved := {}
	for s: Shader in shaders:
		var code := s.code
		var changed := code
		if what == "stencil" or what == "stencil_trees" and code.contains(TREE_MARK):
			changed = _without_marks(code)
		elif TREE_MARKS.has(what) and code.contains(TREE_MARK):
			changed = _without_marks(code, TREE_MARKS[what])
		elif what == "same" and _without_marks(code) != code:
			changed = code + SAME_MARK
		elif DEFINES.has(what) and code.contains(TREE_MARK):
			changed = code.replace("shader_type spatial;", "shader_type spatial;\n#define " + DEFINES[what])
		if changed != code:
			saved[s] = code
			s.code = changed
	return saved


## Puts back the shaders `saved` (recode) as they were.
static func restore(saved: Dictionary) -> void:
	for s: Shader in saved:
		s.code = saved[s]


## `code` without its lines that write the stencil buffer (those that begin with `mark`).
static func _without_marks(code: String, mark := STENCIL_WRITE) -> String:
	var lines := code.split("\n")
	var out := PackedStringArray()
	for l: String in lines:
		if not l.strip_edges().begins_with(mark):
			out.append(l)
	return "\n".join(out)
