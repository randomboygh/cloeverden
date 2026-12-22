// The border of the peaceful circle round the start (peace_view.gd): a line over the ground in the
// colour of each vertex, clear near the player and gone far from them, dimmer at night, under the figures and
// trees standing on it, hidden above the level cut.
shader_type spatial;
render_mode world_vertex_coords, unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;

#include "res://shaders/common.gdshaderinc"

global uniform float night_glow;

// The player's feet (x, z of the world), and how far from them the line is whole and is gone.
uniform vec2 seen_from;
uniform vec2 seen = vec2(4.0, 8.0);

// How far toward the camera the line is drawn (world units), as the wedge of a drawn weapon is (aim_wedge): short
// grass and the ground's small steps do not hide it, a figure or a tree standing on it does.
const float LIFT = 0.35;

varying vec3 world_pos;

void vertex() {
	world_pos = VERTEX;
	VERTEX = shear(VERTEX) + normalize(INV_VIEW_MATRIX[2].xyz) * LIFT;
}

void fragment() {
	if (above_cut(world_pos)) {
		discard;
	}
	ALBEDO = COLOR.rgb * mix(1.0, 0.42, night_glow);
	ALPHA = COLOR.a * (1.0 - smoothstep(seen.x, seen.y, distance(world_pos.xz, seen_from)));
	COMPAT_ALBEDO
}
