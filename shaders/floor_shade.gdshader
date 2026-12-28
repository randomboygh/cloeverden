// The contact shadow of the things set down on the floor round them (FloorShade), multiplied into the ground: a quad a cell,
// whose 8 x 8 texels of shade its corners carry in CUSTOM0 (rows 0 to 3) and CUSTOM1 (4 to 7), a step of 0 to 7 a texel
// (FloorShadeMesh.rows_of). The steps darken as those of the ground's own contact shadow by a wall do (world.gdshader).
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled;

#define FOG_WAYS
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"

// The ground's own (CONTACT_DARK, CONTACT_SKY, CONTACT_REACH of world.gdshader).
const float CONTACT_REACH = 7.0;
const float CONTACT_DARK = 0.29;
const float CONTACT_SKY = 0.58;
// How much of the light on a floor is the sky's, which a crease takes more of: this shade darkens all of it alike.
const float SKY_SHARE = 0.35;
// How strong it is beside a wall's (the user's pick, 2026-12-25).
const float STRENGTH = 0.8;
// How far over the floor it is taken in depth (world units).
const float LIFT = 0.004;
// UV.x is this much more over natural ground (FloorShadeMesh.WILD_UV).
const float WILD_UV = 16.0;

varying vec3 world_pos;
varying flat vec4 rows_near;
varying flat vec4 rows_far;

void vertex() {
	world_pos = VERTEX;
	rows_near = CUSTOM0;
	rows_far = CUSTOM1;
	VERTEX = shear(VERTEX + ground_way(VERTEX));
	// After the shear the height changes only the depth: the same place on the screen.
	VERTEX.y += LIFT;
}

void fragment() {
	// Left out with the floor it lies on, texel by texel, and with the thing over the build mode's cut.
	vec2 pixel = floor(grid_plane(world_pos) * TEXELS);
	if (cut_hides(world_pos - vec3(0.0, 0.01, 0.0), pixel, bayer4(pixel)) || above_build_cut(world_pos + vec3(0.0, 0.02, 0.0))) {
		discard;
	}
	bool wild = UV.x >= WILD_UV;
	ivec2 t = clamp(ivec2(floor(UV)) - ivec2(wild ? int(WILD_UV) : 0, 0), ivec2(0), ivec2(7));
	int row = int((t.y < 4 ? rows_near[t.y] : rows_far[t.y - 4]) + 0.5) >> t.x;
	int step_deep = (row & 1) | ((row >> 7) & 2) | ((row >> 14) & 4);
	if (step_deep == 0 || aod_flat > 0.0) {
		discard;
	}
	float deep = float(step_deep) / CONTACT_REACH;
	// Snow lies over the darker floor, so on it only the sky's light is less, as by a wall: the winter's, and that of the high
	// mountains on natural ground; none under a roof nor round a fire (world.gdshader).
	vec2 texel = floor(world_pos.xz * TEXELS);
	float snow = snow_amount > 0.0 ? snow_cover((texel + 0.5) / TEXELS, snow_amount) : 0.0;
	if (wild && world_pos.y > snow_line) {
		snow = max(snow, clamp((world_pos.y - snow_line) / (2.0 * CELL), 0.0, 1.0) * land_of(floor(world_pos.xz / CELL)).g);
	}
	if (snow > 0.0) {
		snow = roofed(world_pos.xz, world_pos.y) ? 0.0 : snow * (1.0 - warm_spot(world_pos, hash12(texel + 41.0)));
	}
	float tone = (1.0 - CONTACT_DARK * pow(deep, 1.4) * (1.0 - snow)) * mix(1.0, 1.0 - CONTACT_SKY * pow(deep, 1.7), SKY_SHARE);
	// Under fog and on the levels deep below, whose floors are veiled (veil), as much fainter.
	float veiled = veil(world_pos, depth_fade(world_pos.y)).a;
	ALBEDO = vec3(mix(1.0, tone, STRENGTH * (1.0 - veiled)));
	COMPAT_MUL
}
