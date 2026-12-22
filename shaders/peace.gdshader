// The border of the peaceful circle round the start (peace_view.gd): a strip over the ground, a light line between two
// dark edges, clear near the player and gone far from them, dimmer at night, under the figures and trees standing on
// it, hidden above the level cut. UV.x goes across the strip (-1 its inner edge, 1 its outer one), UV.y along an arc.
shader_type spatial;
render_mode world_vertex_coords, unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;

#include "res://shaders/common.gdshaderinc"

global uniform float night_glow;

// The player's feet (x, z of the world).
uniform vec2 seen_from;
uniform bool dashed = false;

// How far from the player the strip is whole and is gone (world units: PeaceView.WHOLE and SEEN).
const vec2 SEEN = vec2(3.5, 8.0);
// The line's share of the strip's width, its colour and its edges' with how far they cover the ground.
const float LINE = 0.49;
const vec4 PALE = vec4(0.953, 0.906, 0.8, 0.95);
const vec4 EDGE = vec4(0.165, 0.114, 0.071, 0.45);
// How far toward the camera the strip is drawn (world units), as the wedge of a drawn weapon is (aim_wedge): short
// grass and the ground's small steps do not hide it, a tree standing on it does. By the player's feet, nearer than
// FEET, it lies on the ground, else a line just behind them would run over their legs.
const float LIFT = 0.35;
const float LAID = 0.05;
const vec2 FEET = vec2(0.45, 0.8);

varying vec3 world_pos;

void vertex() {
	world_pos = VERTEX;
	float lift = mix(LAID, LIFT, smoothstep(FEET.x, FEET.y, distance(VERTEX.xz, seen_from)));
	VERTEX = shear(VERTEX) + normalize(INV_VIEW_MATRIX[2].xyz) * lift;
}

void fragment() {
	if (above_cut(world_pos) || dashed && fract(UV.y * 2.0) > 0.5) {
		discard;
	}
	vec4 paint = abs(UV.x) < LINE ? PALE : EDGE;
	ALBEDO = paint.rgb * mix(1.0, 0.42, night_glow);
	ALPHA = paint.a * (1.0 - smoothstep(SEEN.x, SEEN.y, distance(world_pos.xz, seen_from)));
	COMPAT_ALBEDO
}
