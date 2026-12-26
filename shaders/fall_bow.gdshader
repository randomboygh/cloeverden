// The small rainbow in the spray of a waterfall (FallBow): an upright picture turned to the camera, an arc of six bands a
// pixel wide each, red outside, its feet in the foam. It shows only where there is spray to show it: drifts of mist run
// through it, so it breathes, thickens and thins by places, and now and then a drop flashes in its colours.
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/layers.gdshaderinc"

// How strong it is, 0..1, and how lit the open sky is.
uniform float strength = 0.0;
uniform float light = 1.0;
// The outer edge's radius and how deep under the water its middle lies, in pixels.
uniform float radius = 50.0;
uniform float sunk = 14.0;
// How wide each of its bands is, in pixels.
uniform float band = 1.0;

varying vec3 world_pos;
// Pixels from the middle of its foot: across and up.
varying vec2 px;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	px = (VERTEX - root).xy * 2.0 * CELL_TEXELS;
	VERTEX = face_view(VERTEX, root);
	world_pos = VERTEX;
	VERTEX = shear(stand_tall(VERTEX, root));
}

void fragment() {
	if (gone_above(world_pos)) {
		discard;
	}
	vec2 q = floor(px);
	float far = length(q + vec2(0.5, 0.5 + sunk));
	float t = radius - far;
	float bands = 6.0 * band;
	if (t < 0.0) {
		discard;
	}
	// Mist drifting up and aside through it, thicker by the water.
	float up = q.y / (radius - sunk);
	float mist = noise_at(vec2(q.x / 26.0 + game_time * 0.05, q.y / 22.0 - game_time * 0.13)) * 0.65
		+ noise_at(vec2(q.x / 9.0 - game_time * 0.07, q.y / 9.0 - game_time * 0.3)) * 0.35;
	mist = smoothstep(0.3, 0.6, mist);
	vec3 col = vec3(1.0);
	float a;
	if (t < bands) {
		vec3 tones[6] = vec3[](vec3(0.98, 0.25, 0.27), vec3(1.0, 0.58, 0.18), vec3(1.0, 0.93, 0.32),
			vec3(0.32, 0.88, 0.38), vec3(0.25, 0.55, 1.0), vec3(0.62, 0.36, 0.95));
		col = tones[int(t / band)];
		a = (0.1 + 0.32 * mist) * (1.0 - 0.2 * up) * smoothstep(-1.0, 7.0, q.y);
		// A drop flashing: a pixel for a fifth of a second.
		float flash = hash12(q + floor(game_time * 5.0 + hash12(q) * 5.0) * 7.0);
		if (flash > 0.985) {
			col = mix(col, vec3(1.0), 0.45);
			a = 0.7;
		}
	} else {
		// The spray inside the bow, a little lighter than outside it.
		a = 0.2 * mist * (1.0 - smoothstep(bands, bands + 16.0, t));
	}
	a *= strength;
	// In steps of an eighth, dithered by whole pixels.
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	float b = float(m[int(mod(q.y, 4.0)) * 4 + int(mod(q.x, 4.0))]);
	a = floor(a * 8.0 + (b + 0.5) / 16.0) / 8.0;
	if (a <= 0.0) {
		discard;
	}
	ALBEDO = col * light;
	vec4 veiled = veil(world_pos, depth_fade(world_pos.y));
	ALBEDO = ALBEDO * (1.0 - veiled.a) + veiled.rgb;
	ALPHA = a;
	COMPAT_ALBEDO
}
