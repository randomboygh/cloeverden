// Sunlight among the trees (sun_rays.gd): mode 0 a god ray, a wide soft beam that comes down the picture (`beam_way`)
// through the crowns to its foot on the ground, the instance's origin (COLOR: width, length in the picture, phase,
// strength), many rays side by side in it, drifting as the leaves move; mode 1 a patch of sun at its foot on the ground
// (COLOR: width, -, phase, strength), pale, of an uneven shape of its own, melting away to its edge. A beam is laid half over the picture
// and half added to it, so a few of them one over another stay light and never burn out; a patch is added. Both in
// dithered steps like the rest of the light, the dither held to the world's texels (light_texel) so it does not crawl as
// the camera moves. New light dissolves in texel by texel while the old dissolves out (`fade`, `fade_out`).
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled;

#include "res://shaders/common.gdshaderinc"

uniform int mode = 0;
uniform float amount = 0.0;
uniform vec3 light_color SRGB = vec3(1.0, 0.95, 0.8);
// Which way the beams run on the screen plane (world x, z), down the picture (SunRays._beam_way).
uniform vec2 beam_way = vec2(0.0, 1.0);
// How far the new light has dissolved in, 0..1: drawn where a texel's dither is under it,
// or, for the old light going (`fade_out`), where it is not.
uniform float fade = 1.0;
uniform bool fade_out = false;
// How much of the sun the moon covers, 0..1: beams and patches go out, the sun's own pictures are drawn there then (EclipseSuns).
uniform float eclipse = 0.0;

// How much wider a beam is at its foot than at its top.
const float SPREAD = 0.3;
// How high over its foot its top is, for what hides it: over all the crowns (SunRays.OVER_CROWNS); its foot a little over
// the ground, so the ground does not cut it.
const float OVER_CROWNS = 24.0;
const float DEPTH_LIFT = 0.4;
// The highest it goes on a mountain: under the camera (PixelView.CAMERA_HEIGHT).
const float HIGHEST = 46.0;
// How bright a beam is, how much of the picture under it it covers for that, and its own gold.
const float GLOW = 0.95;
const float COVER = 0.55;
const vec3 GOLD = vec3(1.0, 0.93, 0.72);
// How high over the ground a patch lies and how much higher as far as what hides it goes, in world units, how bright
// its middle is, and its colour.
const float PATCH_OVER = 0.09;
const float OVER_GRASS = 0.7;
const float PATCH_GLOW = 0.3;
const vec3 PATCH_GOLD = vec3(1.0, 0.92, 0.7);

varying vec2 band;
varying float phase;
varying float strength;
// How far to the side of the beam's middle, in world units at its top's width.
varying float lane;
varying vec3 world_pos;
// Where it is in the picture, sheared (see light_texel).
varying vec2 sheared_xz;

// Soft bright and dark stripes, one a unit of `x`, 0..1.
float stripes(float x) {
	float c = floor(x);
	float f = x - c;
	return mix(fract(sin(c * 12.9898) * 43758.5453), fract(sin((c + 1.0) * 12.9898) * 43758.5453), f * f * (3.0 - 2.0 * f));
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 q = (VERTEX - o).xy;
	phase = COLOR.b;
	strength = COLOR.a;
	band = vec2(q.x + 0.5, q.y);
	lane = q.x * COLOR.r;
	vec2 side_way = vec2(-beam_way.y, beam_way.x);
	if (mode == 0) {
		world_pos = o;
		VERTEX = shear(o);
		VERTEX.xz += side_way * (lane * (1.0 + SPREAD * (q.y - 0.5))) - beam_way * (COLOR.g * (1.0 - q.y));
		// Only depth: the camera looks straight down.
		VERTEX.y = min(VERTEX.y + DEPTH_LIFT + OVER_CROWNS * (1.0 - q.y), HIGHEST);
	} else {
		// Wider and narrower as the leaves over it move.
		float t = game_time + phase * 37.0;
		float widen = 0.9 + 0.1 * sin(t * 0.37) + 0.05 * sin(t * 0.61 + 1.7);
		vec2 at = side_way * (lane * widen) + beam_way * ((q.y - 0.5) * COLOR.r * widen);
		world_pos = o + vec3(at.x, PATCH_OVER, at.y);
		VERTEX = shear(world_pos);
		// Only depth: over the grass and the flowers too, which would cut them to pieces.
		VERTEX.y += OVER_GRASS;
	}
	sheared_xz = VERTEX.xz;
}

void fragment() {
	// Not on the LCD looks: blended over, it would mix the colours their outlines are found by (lcd_look).
	if (aod_flat > 1.5) {
		discard;
	}
	if (gone_above(world_pos)) {
		discard;
	}
	vec2 texel = light_texel(sheared_xz);
	if (fade < 1.0 && (bayer4(texel + vec2(1.0, 3.0)) < fade) == fade_out) {
		discard;
	}
	float dither = bayer4(texel);
	// Paler and brighter, slowly, as the leaves move.
	float t = game_time + phase * 37.0;
	float breathe = 0.65 + 0.25 * sin(t * 0.41 + 0.9) + 0.1 * sin(t * 0.73 + 2.3);
	float lit = amount * (1.0 - smoothstep(0.02, 0.2, eclipse));
	float k;
	if (mode == 0) {
		// Broad rays with narrow ones in them.
		float rays = smoothstep(0.3, 0.85, stripes(lane * 1.5 + phase * 91.0 + t * 0.12) * 0.65
			+ stripes(lane * 4.5 + phase * 57.0 - t * 0.2) * 0.35);
		float side = 1.0 - abs(band.x * 2.0 - 1.0);
		// Out of nothing at the top, paler at the ground, gone at its patch, the sides before the middle.
		float along = smoothstep(0.0, 0.4, band.y) * (1.0 - 0.45 * smoothstep(0.5, 0.95, band.y))
			* (1.0 - smoothstep(0.95, 1.0, band.y + 0.03 * (1.0 - side)));
		k = (0.3 + 0.7 * rays) * smoothstep(0.0, 0.5, side) * along * (0.8 + 0.2 * breathe) * strength * lit * GLOW;
		k = floor(k * 24.0 + dither) / 24.0;
		ALPHA = k * COVER;
		ALBEDO = light_color * GOLD * k;
	} else {
		// Each of a shape of its own: drawn out one way, its edge in uneven bays and tongues.
		vec2 v = band * 2.0 - vec2(1.0);
		float turn = phase * 6.283;
		v = vec2(v.x * cos(turn) - v.y * sin(turn), v.x * sin(turn) + v.y * cos(turn));
		v.y *= 1.1 + 0.5 * fract(phase * 13.7);
		float a = atan(v.y, v.x);
		float edge = 0.7 + 0.14 * sin(2.0 * a + phase * 51.0) + 0.11 * sin(3.0 * a + phase * 87.0) + 0.07 * sin(5.0 * a + phase * 133.0);
		// (Round in the middle: bays running up to it would draw thin bright worms.)
		float d = length(v);
		d /= mix(0.7, edge, smoothstep(0.1, 0.6, d));
		k = PATCH_GLOW * (1.0 - smoothstep(0.0, 1.0, d))
			* (0.4 + 0.6 * breathe) * strength * lit;
		k = floor(k * 48.0 + dither) / 48.0;
		ALPHA = 0.0;
		ALBEDO = light_color * PATCH_GOLD * k;
	}
	if (k <= 0.0) {
		discard;
	}
	// No COMPAT_ALBEDO: added to the picture in sRGB on Compatibility, in linear light on Mobile,
	// where the colour as it is adds about as much over the ground's middle tones.
}
