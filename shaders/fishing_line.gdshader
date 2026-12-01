// A fishing line and its float (see fishing_line.gd): one-pixel lines in the colours of
// their vertices, hidden behind what stands in front and above the level cut like the
// cells.
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/common.gdshaderinc"

varying vec3 world_pos;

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
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a;
	COMPAT_ALBEDO
}
