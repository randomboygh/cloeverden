extends SceneTree
## Look-dev of the voxel man (tools/art/voxel_man/README.md): draws the fitted voxel figure with its two shaders
## and saves the pictures. Pass 1, a spatial shader in a SubViewport the size of the sprite: the cubes of the
## voxels under an orthographic camera tilted the way the sprite is drawn (each point moved down the picture by
## K times its nearness, as the game's view moves it by its height), each voxel lit by the light through its own
## normal and given a step of its material's tones; it writes the palette index and the outline class. Pass 2, a
## canvas shader: the silhouette cleaned of the corners a turned voxel shows, the outline around it (dark beside
## a voxel of the dark class) and the palette's exact colours.
## godot --path . --rendering-driver opengl3 --script res://tools/voxel_man_view.gd -- <voxel_man.json> <out dir> [turns]
## writes <out dir>/turn-NNN.png for each turn in degrees (default 0 90 180 -90) or, with a number N, N even turns.

var _json: Dictionary
var _out: String
var _turns: Array = []
var _fig: MeshInstance3D
var _pass1: SubViewport
var _pass2: SubViewport

const SPATIAL := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform float k;
uniform vec3 light;
uniform float ao;
uniform vec4 th_head;
uniform vec2 th_body;
uniform ivec4 ramp_head_a;   // the head's five steps (palette indices): four here, the fifth below
uniform int ramp_head_b;
uniform ivec3 ramp_body;
uniform ivec4 flat_idx;      // the palette index of materials 1..4 (eye white, eye dark, highlight, line)
varying vec3 n_world;
varying vec4 info;           // openness, material, the head's steps (1) or the body's (0), outline class
varying float face_up;       // 1 on a voxel's top face

void vertex() {
	vec4 w = MODEL_MATRIX * vec4(VERTEX, 1.0);
	w.y -= k * w.z;            // the tilt: nearer points lower in the picture, as the sprite is drawn
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * w;
	n_world = mat3(MODEL_MATRIX) * CUSTOM0.xyz;
	info = vec4(CUSTOM0.w, CUSTOM1.xyz);
	face_up = NORMAL.y;
}

void fragment() {
	float v = dot(normalize(n_world), light) + ao * (info.x - 0.5);
	int mat = int(round(info.y));
	int idx;
	if (mat > 0 && face_up < 0.5) {
		idx = flat_idx[mat - 1];   // a flat colour on the sides; the top keeps the skin's light (an eye seen from above)
	} else if (info.z > 0.5) {
		int s = int(v > th_head.x) + int(v > th_head.y) + int(v > th_head.z) + int(v > th_head.w);
		idx = s < 4 ? ramp_head_a[s] : ramp_head_b;
	} else {
		int s = int(v > th_body.x) + int(v > th_body.y);
		idx = ramp_body[s];
	}
	// the 8-bit picture holds index / 15 and the class (an unshaded SubViewport of the Compatibility renderer
	// keeps the values as written)
	ALBEDO = vec3(float(idx) / 15.0, info.w, 0.0);
}
"""

const CANVAS := """
shader_type canvas_item;
uniform sampler2D idx_tex : filter_nearest;
uniform vec2 size;
uniform vec3 palette[11];
uniform int line_light;
uniform int line_dark;

vec4 at(ivec2 p) {
	if (p.x < 0 || p.y < 0 || p.x >= int(size.x) || p.y >= int(size.y)) return vec4(0.0);
	return texture(idx_tex, (vec2(p) + 0.5) / size);
}
bool fig(ivec2 p) { return at(p).a > 0.5; }
// fewer than two of four neighbours: a lone voxel corner
bool f1(ivec2 p) {
	if (!fig(p)) return false;
	int n = int(fig(p + ivec2(1, 0))) + int(fig(p + ivec2(-1, 0))) + int(fig(p + ivec2(0, 1))) + int(fig(p + ivec2(0, -1)));
	return n >= 2;
}
// an edge pixel: the row above (e = -1) or below (e = 1) has no figure there
bool edge(ivec2 p, int e) { return f1(p) && !f1(p + ivec2(0, e)); }
// a nub of one or two pixels on a top (bottom) edge over (under) a row two pixels wider each way
bool nub(ivec2 p, int e) {
	if (!edge(p, e)) return false;
	if (!(f1(p + ivec2(0, -e)) && f1(p + ivec2(-2, -e)) && f1(p + ivec2(2, -e)))) return false;
	bool first = !f1(p + ivec2(-1, 0)) && (!f1(p + ivec2(1, 0)) || (edge(p + ivec2(1, 0), e) && !f1(p + ivec2(2, 0))));
	bool second = edge(p + ivec2(-1, 0), e) && !f1(p + ivec2(-2, 0)) && !f1(p + ivec2(1, 0));
	return first || second;
}
// the silhouette less what a voxel's corner turned to the camera adds (lookdev.clean does the same)
bool fin(ivec2 p) {
	return f1(p) && !nub(p, -1) && !nub(p, 1);
}

void fragment() {
	ivec2 p = ivec2(floor(UV * size));
	int idx = 0;
	if (fin(p)) {
		idx = int(round(at(p).r * 15.0));
	} else {
		bool ring = false;
		bool dark = false;
		ivec2 d[4] = ivec2[4](ivec2(1, 0), ivec2(-1, 0), ivec2(0, 1), ivec2(0, -1));
		for (int i = 0; i < 4; i++) {
			if (fin(p + d[i])) {
				ring = true;
				dark = dark || at(p + d[i]).g > 0.5;
			}
		}
		if (ring) idx = dark ? line_dark : line_light;
	}
	COLOR = vec4(palette[idx], 1.0);
}
"""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_json = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	_out = args[1]
	DirAccess.make_dir_recursive_absolute(_out)
	if args.size() > 2 and args.size() == 3 and not args[2].begins_with("-") and int(args[2]) > 4:
		for i in int(args[2]):
			_turns.append(360.0 * i / int(args[2]))
	elif args.size() > 2:
		for a in args.slice(2):
			_turns.append(float(a))
	else:
		_turns = [0.0, 90.0, 180.0, -90.0]
	_build()
	_run.call_deferred()


func _build() -> void:
	var w := int(_json.w)
	var h := int(_json.h)
	_pass1 = SubViewport.new()
	_pass1.size = Vector2i(w, h)
	_pass1.transparent_bg = true
	_pass1.own_world_3d = true
	_pass1.msaa_3d = Viewport.MSAA_DISABLED
	_pass1.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_pass1)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = h
	cam.near = 0.1
	cam.far = 200.0
	# the picture's rows show y - k z from -2 (the bottom row's lower edge) to h - 2; centres moved by eps
	var eps := float(_json.eps)
	cam.position = Vector3(eps, (h - 4) / 2.0 - eps, 80.0)
	_pass1.add_child(cam)
	_fig = MeshInstance3D.new()
	_fig.mesh = _mesh()
	_fig.custom_aabb = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100))
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SPATIAL
	mat.shader = sh
	var th_h: Array = _json.th_head
	var th_b: Array = _json.th_body
	var rh: Array = _json.ramp_head
	var rb: Array = _json.ramp_body
	var fl: Dictionary = _json.flat
	mat.set_shader_parameter("k", float(_json.k))
	var l: Array = _json.light
	mat.set_shader_parameter("light", Vector3(l[0], l[1], l[2]))
	mat.set_shader_parameter("ao", float(_json.ao))
	mat.set_shader_parameter("th_head", Vector4(th_h[0], th_h[1], th_h[2], th_h[3]))
	mat.set_shader_parameter("th_body", Vector2(th_b[0], th_b[1]))
	mat.set_shader_parameter("ramp_head_a", Vector4i(rh[0], rh[1], rh[2], rh[3]))
	mat.set_shader_parameter("ramp_head_b", int(rh[4]))
	mat.set_shader_parameter("ramp_body", Vector3i(rb[0], rb[1], rb[2]))
	mat.set_shader_parameter("flat_idx", Vector4i(int(fl["1"]), int(fl["2"]), int(fl["3"]), int(fl["4"])))
	_fig.material_override = mat
	_pass1.add_child(_fig)

	_pass2 = SubViewport.new()
	_pass2.size = Vector2i(w, h)
	_pass2.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_pass2)
	var rect := ColorRect.new()
	rect.size = Vector2(w, h)
	var cmat := ShaderMaterial.new()
	var csh := Shader.new()
	csh.code = CANVAS
	cmat.shader = csh
	cmat.set_shader_parameter("idx_tex", _pass1.get_texture())
	cmat.set_shader_parameter("size", Vector2(w, h))
	var pal := PackedVector3Array()
	for c: Array in _json.palette:
		pal.append(Vector3(c[0], c[1], c[2]) / 255.0)
	cmat.set_shader_parameter("palette", pal)
	cmat.set_shader_parameter("line_light", int(_json.outline[0]))
	cmat.set_shader_parameter("line_dark", int(_json.outline[1]))
	rect.material = cmat
	_pass2.add_child(rect)


## The voxels' cubes, only the faces with no voxel beside them; every vertex carries its voxel's normal and
## openness (CUSTOM0) and material, steps and outline class (CUSTOM1).
func _mesh() -> ArrayMesh:
	var filled := {}
	for v: Array in _json.voxels:
		filled[Vector3(v[0], v[1], v[2])] = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var dirs := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
	for v: Array in _json.voxels:
		var c := Vector3(v[0], v[1], v[2])
		for d: Vector3 in dirs:
			if filled.has(c + d):
				continue
			var u := Vector3(d.y, d.z, d.x)
			var t := d.cross(u)
			var corners := [c + (d - u - t) * 0.5, c + (d + u - t) * 0.5, c + (d + u + t) * 0.5, c + (d - u + t) * 0.5]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_custom(0, Color(v[3], v[4], v[5], v[6]))
				st.set_custom(1, Color(v[7], v[8], v[9], 0.0))
				st.set_normal(d)
				st.add_vertex(corners[i])
	return st.commit()


func _run() -> void:
	for a: float in _turns:
		_fig.rotation = Vector3(0.0, deg_to_rad(a), 0.0)
		for i in 4:
			await RenderingServer.frame_post_draw
		var name := "turn-%03d" % int(round(fposmod(a, 360.0)))
		_pass2.get_texture().get_image().save_png(_out.path_join(name + ".png"))
		_pass1.get_texture().get_image().save_png(_out.path_join(name + "-pass1.png"))
	quit()
