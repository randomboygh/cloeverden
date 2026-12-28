// The cursor frame round the cells a tap or the action button works on: one-pixel lines
// over everything (see cursor.gd), hidden above the level cut like the cells.
shader_type spatial;
render_mode world_vertex_coords, unshaded, depth_test_disabled, cull_disabled, shadows_disabled;

#include "res://shaders/common.gdshaderinc"

uniform vec4 color SRGB = vec4(1.0);
// The frame's sides as strips (cursor.gd): each vertex a corner, NORMAL the side's way, UV
// which end (x) and edge (y) of the strip it is. The corner goes to the middle of its pixel
// of the picture (one on a pixel's edge, as the corners lie across in the GL picture, to the
// pixel past it: the frame sits on the cell's border pixels; a quarter pixel either way of
// noise keeps the same one), the strip on PAST px past it and HALF px to each side, so the triangles
// cover the pixels from corner to corner and nothing past them, on any GPU. Off (the shot
// tools' boxes): the mesh drawn as it is.
uniform bool strips = false;
const float PAST = 0.4;
const float HALF = 0.5;

varying vec3 world_pos;

void vertex() {
	world_pos = VERTEX;
	vec3 aside = ground_way(VERTEX);
	VERTEX = shear(VERTEX + aside);
	if (strips) {
		mat4 to_clip = PROJECTION_MATRIX * VIEW_MATRIX;
		vec4 c = to_clip * vec4(VERTEX, 1.0);
		vec4 on = to_clip * vec4(shear(world_pos + aside + NORMAL * 0.05), 1.0);
		vec2 px = (c.xy / c.w * 0.5 + 0.5) * VIEWPORT_SIZE;
		vec2 way = (on.xy / on.w * 0.5 + 0.5) * VIEWPORT_SIZE - px;
		// An upright side seen end on (no shear in the first-person view): any way will do.
		way = length(way) > 1e-4 ? normalize(way) : vec2(1.0, 0.0);
		px = ceil(px + 0.25) - 0.5 + way * UV.x * PAST + vec2(-way.y, way.x) * UV.y * HALF;
		POSITION = vec4((px / VIEWPORT_SIZE * 2.0 - 1.0) * c.w, c.z, c.w);
	}
}

void fragment() {
	if (above_cut(world_pos)) {
		discard;
	}
	// The lines' own colour (the cursor's light and red ones), white where none is given.
	ALBEDO = color.rgb * COLOR.rgb;
	ALPHA = color.a * COLOR.a;
	COMPAT_ALBEDO
}
