// The drawn shadow of a flown kite (KiteView): its diamond lying flat on the ground right under it, multiplied into
// the ground and the grass there. The sun's own shadow of a kite high up falls far from it, often off the screen, so
// the kite seemed to hang in the air with nothing under it. Counted in the picture's pixels from the kite's point
// on the ground (grid_plane), the diamond squashed as the ground is seen (view_squash).
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled;
// Not over what is drawn low (stencil 2: the snowdrifts, the grass, the boats): the next pass, its copy that reads only
// that (KiteView._over_low), lies over them (`lift`), as FireShadows' wedges do.
stencil_mode read, compare_not_equal, 2;

#include "res://shaders/common.gdshaderinc"

// The kite's point on the ground (world units, unsheared).
uniform vec3 center;
// How dark it is, 0 none .. 1 as dark as DARK.
uniform float strength = 1.0;
// The kite's picture (KiteView.WIDE, TALL, CROSS): its size in pixels and the row of its cross-stick.
uniform vec3 size = vec3(11.0, 15.0, 5.0);
// How the kite leans: the cosine and the sine of its angle to the right, and the share of its width shown.
uniform vec3 lean = vec3(1.0, 0.0, 1.0);
// What the shadow leaves of the light at its darkest, a little cool, as the sun's shadows are.
const vec3 DARK = vec3(0.52, 0.58, 0.58);
// How high over the ground it is taken in depth (world units), only in the pass over the low things (stencil 2): over
// the short grass and the tall blades' lower half, as FireShadows' GRASS_OVER, so in a meadow it does not vanish.
uniform float lift = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = VERTEX;
	VERTEX = shear(VERTEX);
	// After the shear the height changes only the depth: the same place on the screen.
	VERTEX.y += lift;
}

void fragment() {
	if (above_cut(world_pos)) {
		discard;
	}
	// The pixel from the kite's point, x right, y up the screen; rows of the picture counted down from its top.
	vec2 t = floor(grid_plane(world_pos) * TEXELS) - floor(grid_plane(center) * TEXELS);
	t.y /= max(view_squash, 0.3);
	t = vec2((t.x * lean.x - t.y * lean.y) / lean.z, t.y * lean.x + t.x * lean.y);
	float row = (size.y - 1.0) * 0.5 - t.y;
	float mid = (size.x - 1.0) * 0.5;
	if (row < -0.5 || row > size.y - 0.5) {
		discard;
	}
	float half_width = row <= size.z ? mid * max(row, 0.0) / size.z : mid * (size.y - 1.0 - row) / (size.y - 1.0 - size.z);
	if (abs(t.x) > half_width + 0.35) {
		discard;
	}
	ALBEDO = mix(vec3(1.0), DARK, clamp(strength, 0.0, 1.0));
	// On the LCD looks only the tone darkens (red), not what the outlines are found by (lcd_look).
	if (aod_flat > 1.5) {
		ALBEDO.gb = vec2(1.0);
	}
	COMPAT_MUL
}
