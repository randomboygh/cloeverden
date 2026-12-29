// The sun's own pictures on the ground in the shade of the trees while the moon goes over it (EclipseSuns): each gap in the
// leaves draws one, a disc with the moon's edge over it. INSTANCE colour (COLOR): how wide it is, -, phase, strength.
// Light added to the picture. Only what of one lies in the drawn shadow shows, asked of the sun's own shadow (light()):
// a place the sun lights is as bright as it gets, and a crescent over it read as a thing lying there (the user, 2026-12-28).
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, blend_add, depth_draw_never, ambient_light_disabled, specular_disabled, fog_disabled;

#include "res://shaders/common.gdshaderinc"

uniform float amount = 0.0;
uniform vec3 light_color SRGB = vec3(1.0, 0.95, 0.8);
// The way the light runs, down to the ground.
uniform vec3 light_down = vec3(0.0, -1.0, 0.0);
// How much of the sun the moon covers, 0..1.
uniform float eclipse = 0.0;
// The side the moon stands on: 1 as it comes, -1 as it goes.
uniform float moon_side = 1.0;

// How far over its place it lies, in world units: the place is found a 16th of a unit under the ground.
const float OVER = 0.09;
const float STEPS = 8.0;
// The colour of ground in the shade, grass mostly (sRGB).
const vec3 SHADED = vec3(0.22, 0.35, 0.19);

varying vec2 band;
varying float phase;
varying float strength;
varying vec3 world_pos;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 q = (VERTEX - o).xy;
	phase = COLOR.b;
	strength = COLOR.a;
	band = vec2(q.x + 0.5, q.y);
	// Longer along the light the lower the sun, and shifting a little with the leaves.
	vec2 level_way = vec2(light_down.x, light_down.z);
	vec2 run = length(level_way) > 0.01 ? normalize(level_way) : vec2(0.0, 1.0);
	vec2 side_way = vec2(-run.y, run.x);
	float stretch = 1.0 / max(sqrt(1.0 - dot(level_way, level_way)), 0.4);
	float t = game_time + phase * 37.0;
	float shift = 0.03 * sin(t * 0.29 + 0.6) + 0.015 * sin(t * 0.53);
	vec2 at = side_way * (q.x * COLOR.r + shift) + run * ((q.y - 0.5) * COLOR.r * stretch);
	world_pos = o + vec3(at.x, OVER, at.y);
	VERTEX = shear(world_pos);
}

void fragment() {
	// Not on the LCD looks: blended over, it would mix the colours their outlines are found by (lcd_look).
	if (aod_flat > 1.5 || gone_above(world_pos)) {
		discard;
	}
	vec2 v = band * 2.0 - vec2(1.0);
	float moon = length(v - vec2(0.94, 0.34) * moon_side * 1.9 * (1.0 - eclipse));
	float t = game_time + phase * 37.0;
	float k = step(length(v), 0.95) * step(0.95, moon) * (0.8 + 0.2 * sin(t * 0.6)) * strength * amount * smoothstep(0.02, 0.2, eclipse) * 0.55;
	k = floor(k * STEPS + 0.5) / STEPS;
	if (k <= 0.0) {
		discard;
	}
	ALBEDO = light_color * k * vec3(1.0, 0.92, 0.7);
#if CURRENT_RENDERER == RENDERER_MOBILE
	// Added to the picture in sRGB on Compatibility, in linear light on Mobile: there as much as makes ground in the shade
	// as bright as on a PC (the colour as it is came out pale and grey, 2026-12-29).
	ALBEDO += SHADED;
	COMPAT_ALBEDO
	ALBEDO -= SHADED * (SHADED * (SHADED * 0.305306011 + 0.682171111) + 0.012522878);
#endif
}

void light() {
	// Where the sun casts no shadows, all of it.
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += vec3(max(1.0 - step(0.5, ATTENUATION), 1.0 - sun_shadowed));
	}
}
