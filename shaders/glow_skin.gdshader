// The light that lava and crystals cast on the ground and the walls round them, added over what is drawn there (GlowSkin):
// the ground's own faces near them once more, each corner with the light that comes to it. No lamp is asked for it.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

#include "res://shaders/common.gdshaderinc"

global uniform sampler2D terrain_atlas : filter_nearest SRGB_HINT;
// How far over the face it is taken in depth (world units).
const int STONE = 3;
const float LIFT = 0.004;
// How bright the light is at full, and how much of it a dark rock gives back whatever its colour.
global uniform float glow_lands;
const float ROCK = 0.25;
const vec3 ROCK_TONE = vec3(0.45);
// The light fades in this many dithered steps.
const float STEPS = 7.0;

varying vec3 world_pos;
varying flat vec3 world_normal;
varying flat int tile;

void vertex() {
	world_pos = VERTEX;
	world_normal = NORMAL;
	tile = int(UV2.x + 0.5);
	VERTEX = shear(VERTEX);
	VERTEX.y += LIFT;
}

void fragment() {
	vec2 pixel = floor(grid_plane(world_pos) * TEXELS);
	float dither = bayer4(pixel);
	if (aod_flat > 0.0 || cut_hides(world_pos - world_normal * 0.01, pixel, dither)) {
		discard;
	}
	float most = max(COLOR.r, max(COLOR.g, COLOR.b));
	float v = most * STEPS;
	float low = floor(v);
	float shown = (low + step(dither, v - low)) / STEPS;
	if (shown <= 0.0) {
		discard;
	}
	vec3 p = world_pos + 1.0 / (32.0 * TEXELS);
	ivec2 t = ivec2(floor(TEXELS * (abs(world_normal.y) > 0.5 ? p.xz : vec2(abs(world_normal.x) > 0.5 ? p.z : p.x, -p.y)))) & ivec2(int(TEXELS) - 1);
	vec3 col = texelFetch(terrain_atlas, ivec2(tile % ATLAS_COLUMNS, tile / ATLAS_COLUMNS) * int(TEXELS) + t, 0).rgb;
	// The moss of a stone top, as world.gdshader lays it (mossy).
	if (tile == STONE * 3 && world_normal.y > 0.5 && COLOR.a > 0.97) {
		float h = hash12(floor(p.xz * TEXELS) + floor(p.y * TEXELS - 0.5) * 17.0);
		if (ground_patch(p.xz + 7.0, 21.0) > 0.66 + (h - 0.5) * 0.1) {
			col = mix(col, vec3(0.3, 0.44, 0.2) * (0.88 + 0.24 * h), 0.9);
		}
	}
	float veiled = veil(world_pos, depth_fade(world_pos.y)).a;
	ALBEDO = mix(col, ROCK_TONE, ROCK) * COLOR.rgb * (glow_lands * shown / most) * (1.0 - veiled);
	COMPAT_ALBEDO
}
