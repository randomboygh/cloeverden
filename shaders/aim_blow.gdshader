// The arc of a blow held on (AimMarks.show_arc, the user's pick 2026-12-21): a fan before the striker as far as a
// blow reaches, drawn see-through over whatever stands in it (the beast struck at too), filled across as a dial
// from one edge to the other as the blow gathers (`fill` 0..1); the part still to fill shows faint. Its colour goes
// from red to pale blue (AimMarks), its rim is the strongest. Hidden above the level cut.
shader_type spatial;
render_mode world_vertex_coords, unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, blend_mix;

#include "res://shaders/common.gdshaderinc"

uniform vec4 color SRGB = vec4(1.0, 0.94, 0.7, 0.5);
// Where the arc starts (world units), the way it points (x east, y south, a unit), how far, its half angle (radians)
// and how much of it is filled.
uniform vec3 apex = vec3(0.0);
uniform vec2 way = vec2(0.0, -1.0);
uniform float reach = 1.0;
uniform float half_angle = 0.9;
uniform float fill = 0.0;

// The fan's UV.y runs over ±ACROSS (AimMarks); the arc is all of it.
const float ACROSS = 4.0;
// How see-through the part still to fill is beside the filled one, and the steps of the see-through.
const float EMPTY = 0.25;
const float STEPS = 12.0;

varying vec3 world_pos;
varying vec2 at;

void vertex() {
	float a = UV.y / ACROSS * half_angle;
	vec2 d = vec2(way.x * cos(a) - way.y * sin(a), way.x * sin(a) + way.y * cos(a));
	vec3 p = apex + vec3(d.x, 0.0, d.y) * (reach * UV.x);
	world_pos = p;
	at = vec2(UV.x, UV.y / ACROSS);
	VERTEX = shear(p);
}

void fragment() {
	if (above_cut(world_pos)) {
		discard;
	}
	// Across from the left edge (0) to the right one (1); filled up to `fill`, with a soft front.
	float u = at.y * 0.5 + 0.5;
	float filled = 1.0 - smoothstep(fill - 0.03, fill + 0.03, u);
	// Strongest at the rim, faint near the feet, and the edges of the fan drawn.
	float ring = 0.25 + 0.75 * at.x * at.x;
	float rim = smoothstep(0.88, 0.97, at.x) * (1.0 - smoothstep(0.97, 1.0, at.x));
	float a = color.a * mix(EMPTY, 1.0, filled) * max(ring, rim * 1.6);
	a = floor(a * STEPS + 0.5) / STEPS;
	if (a <= 0.0) {
		discard;
	}
	ALBEDO = color.rgb;
	ALPHA = min(a, 0.85);
	COMPAT_ALBEDO
}
