// The light that lava and crystals throw on the ground and the walls round them, added to what is drawn there (GlowSkin): the
// ground's own faces near them once more, each corner with the light that comes to it. No lamp is asked for it, so it costs
// only the points it lights, however many cells shine.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

#define FOG_WAYS
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"

global uniform sampler2D terrain_atlas : filter_nearest SRGB_HINT;
// What is left of the light under the open sky: all of it by night, less by day.
global uniform float glow_open;
// How bright the vertex colour's 1 is (GlowSkin.FULL).
const float GLOW_FULL = 2.1;
// A dark rock (basalt) gives back this much of the light as if it were of a middle grey, or lava would hardly light it.
const float ROCK_SHARE = 0.25;
const vec3 ROCK_TONE = vec3(0.45);
// The colour the snow gives it back with.
const vec3 SNOW_TONE = vec3(0.8);
// The light fades in this many dithered steps.
const float FADE_STEPS = 9.0;
// How far over the face it is taken in depth (world units).
const float LIFT = 0.004;
// The stone whose tops the moss lies on (world.gdshader).
const int STONE = 3;

varying vec3 world_pos;
varying flat vec3 world_normal;
// The tile, and 1 on a built cell.
varying flat vec2 face;

void vertex() {
	world_pos = VERTEX;
	world_normal = NORMAL;
	face = UV2;
	VERTEX = shear(VERTEX + ground_way(VERTEX));
	// After the shear the height changes only the depth: the same place on the screen.
	VERTEX.y += LIFT;
}

void fragment() {
	// Left out with the ground it lies on, texel by texel.
	vec2 pixel = floor(grid_plane(world_pos) * TEXELS);
	float dither = bayer4(pixel);
	vec3 own = world_pos - world_normal * 0.01;
	if (aod_flat > 0.0 || cut_hides(own, pixel, dither) || (face.y > 0.5 && above_build_cut(own))) {
		discard;
	}
	float most = max(COLOR.r, max(COLOR.g, COLOR.b));
	float v = most * FADE_STEPS;
	float shown = (floor(v) + step(dither, fract(v))) / FADE_STEPS;
	if (shown <= 0.0) {
		discard;
	}
	// The texel of the ground there, as world.gdshader looks it up, and what lies on it.
	int tile = int(face.x + 0.5);
	bool top = world_normal.y > 0.5;
	vec3 p = world_pos + 1.0 / (32.0 * TEXELS);
	vec2 at = floor(TEXELS * (top ? p.xz : vec2(abs(world_normal.x) > 0.5 ? p.z : p.x, -p.y)));
	vec3 col = texelFetch(terrain_atlas, ivec2(tile % ATLAS_COLUMNS, tile / ATLAS_COLUMNS) * int(TEXELS) + (ivec2(at) & (ivec2(int(TEXELS) - 1))), 0).rgb;
	float h = hash12(at + 41.0);
	if (tile == STONE * 3 && top && COLOR.a > 0.97 && ground_patch(p.xz + 7.0, 21.0) > 0.66 + (h - 0.5) * 0.1) {
		col = mix(col, vec3(0.3, 0.44, 0.2) * (0.88 + 0.24 * h), 0.9);
	}
	col = mix(col, ROCK_TONE, ROCK_SHARE);
	bool roof = roofed(world_pos.xz, world_pos.y);
	if (top && !roof && (snow_amount > 0.0 || world_pos.y > snow_line)) {
		// The winter's snow and that of the high mountains on natural ground; none right by a cell that glows.
		vec4 land = land_of(floor(world_pos.xz / CELL));
		float snow = snow_amount > 0.0 ? snow_cover((at + 0.5) / TEXELS, snow_amount) : 0.0;
		if (face.y < 0.5) {
			snow = max(snow, clamp((world_pos.y - snow_line) / (2.0 * CELL), 0.0, 1.0) * land.g);
		}
		col = mix(col, SNOW_TONE, h * 0.9 + 0.05 < land.b ? 0.0 : snow);
	}
	float veiled = veil(world_pos, depth_fade(world_pos.y)).a;
	ALBEDO = col * COLOR.rgb * (shown / most * GLOW_FULL * (roof ? 1.0 : glow_open) * (1.0 - veiled));
	COMPAT_ALBEDO
}
