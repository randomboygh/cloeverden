// A fishing line (fishing_line.gd) and a kite's string with its tail (kite_view.gd): one-pixel lines in the colours of
// their vertices, lit by the sky and by the lamps near, hidden behind what stands in front and above the level cut like
// the cells.
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/common.gdshaderinc"

// What the sky's light leaves of the colours: all of them by day, less at night (given as a Vector3).
uniform vec3 sky = vec3(1.0);
// What a torch or a fire near leaves of them: LAMP, tinged with its own light by LAMP_TINT; in full where the lamp's glow
// (fog_glow) is 1 / LAMP_NEAR, less farther off.
const float LAMP = 0.8;
const float LAMP_NEAR = 2.5;
const float LAMP_TINT = 0.4;

varying vec3 world_pos;

vec3 lit() {
	vec3 glow = fog_glow(world_pos);
	float most = max(glow.r, max(glow.g, glow.b));
	if (most <= 0.0) {
		return sky;
	}
	vec3 lamp = LAMP * mix(vec3(1.0), pow(glow / most, vec3(0.4545)), LAMP_TINT);
	return mix(sky, max(sky, lamp), min(most * LAMP_NEAR, 1.0));
}

void vertex() {
	world_pos = VERTEX;
	VERTEX = shear(VERTEX);
	// The dark edge (alpha under 1 in the vertex colour, which is also how see-through it is) lies a little behind, so the line is drawn
	// over it where they meet (the clip depth of a point farther along the view, as
	// particle.gdshader; an orthogonal view only). POSITION is written in every case.
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
	if (COLOR.a < 0.99 && PROJECTION_MATRIX[3][3] > 0.5) {
		POSITION.z -= PROJECTION_MATRIX[2][2] * 0.05 * POSITION.w;
	}
}

void fragment() {
	if (above_cut(world_pos)) {
		discard;
	}
	ALBEDO = COLOR.rgb * lit();
	ALPHA = COLOR.a;
	COMPAT_ALBEDO
}
