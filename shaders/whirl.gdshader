// A dust devil (DustDevil): one MultiMesh of upright pixel specks that wind round a leaning, swaying axis, all of it worked
// out here from the time, so a whirl costs the game's code nothing but its place. Each speck climbs from the ground to the
// top and starts anew at the foot. INSTANCE_CUSTOM: where on its way up it starts (0..1), its angle (0..1), its own random,
// its kind (0 a puff of dust, 1 a grain, 2 a leaf, 3 a puff that runs round the foot, 4 a speck of its shade on the ground).
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/layers.gdshaderinc"

// Seconds of its own clock.
uniform float seconds = 0.0;
// How far it has come up, 0..1: first the dust on the ground stirs, then the column climbs out of it; how far it has died
// away, 0..1: it spreads and thins out from the ground up; and how strong it is, 0..1 (the weather, the ground under it).
uniform float grown = 1.0;
uniform float gone = 0.0;
uniform float power = 1.0;
// World units: how high it stands, how wide it is at the top.
uniform float high = 5.0;
uniform float girth = 0.9;
// How far its top hangs behind its foot as it walks (world units, x and z).
uniform vec2 lag = vec2(0.0);
// Turns a second round the axis.
uniform float spin = 0.9;
// The dust's colour in the light and in the shade of the column, and how lit the open sky is.
uniform vec3 dust SRGB = vec3(0.93, 0.80, 0.56);
uniform vec3 shade SRGB = vec3(0.72, 0.56, 0.38);
uniform float light = 1.0;
// How thick the dust is, 0..1.
uniform float dense = 1.0;
// The falling leaves' pictures (TreeHits.leaf_shapes): 4 frames side by side, the broad leaf's row the first of 2.
uniform sampler2D leaf : filter_nearest, hint_default_white SRGB_HINT;

const float ARMS = 3.0;

varying vec3 world_pos;
varying flat vec4 kind;
varying flat vec4 tone;
varying flat float size;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec2 corner = UV - 0.5;
	float dice = INSTANCE_CUSTOM.z;
	float k = INSTANCE_CUSTOM.w;
	bool under = k > 3.5;
	bool low = k > 2.5;
	bool leafy = k > 1.5 && !low;
	// A leaf climbs slower, some of them only half the way.
	float pace = leafy ? 0.10 + 0.10 * dice : 0.16 + 0.14 * dice;
	if (k < 0.5) {
		// The puffs climb all alike: their strands stay whole.
		pace = 0.2;
	}
	float climb = fract(INSTANCE_CUSTOM.x + seconds * pace);
	float h = low ? 0.02 + 0.05 * dice : climb * (leafy ? 0.45 + 0.55 * fract(dice * 7.3) : 1.0);
	float up = smoothstep(0.15, 1.0, grown);
	float tall = high * (0.12 + 0.88 * up);
	// Narrow over the ground, opening upward, ragged by each speck's own share.
	float r = girth * (0.18 + 0.82 * h) * (0.7 + 0.42 * fract(dice * 13.7));
	if (leafy) {
		r = girth * (0.45 + 0.75 * h) * (0.7 + 0.7 * fract(dice * 13.7));
	} else if (low) {
		// The dust it kicks up round its foot: flung out wide, higher the farther it gets.
		climb = fract(INSTANCE_CUSTOM.x + seconds * 0.45);
		r = girth * (0.12 + (0.45 + 0.5 * fract(dice * 5.1)) * sqrt(climb));
		h = (0.02 + 0.16 * climb * fract(dice * 9.7)) * min(1.0, 7.0 / high);
	}
	r *= (0.45 + 0.55 * up) * (1.0 + 0.7 * gone);
	// Most puffs keep to ARMS strands that wind up the column, the rest are anywhere round it.
	float start = k < 0.5 && dice > 0.4 ? (floor(INSTANCE_CUSTOM.y * ARMS) + 0.46 * (fract(INSTANCE_CUSTOM.y * ARMS) - 0.5)) / ARMS : INSTANCE_CUSTOM.y;
	float turn = 6.2832 * (start + seconds * spin * (leafy ? 0.62 : 1.0) * (low ? 0.6 : 1.0) - h * 0.9);
	vec2 axis = -lag * h * h + vec2(sin(h * 5.0 - seconds * 1.9), cos(h * 4.1 - seconds * 1.5)) * 0.22 * girth * h;
	vec2 round_it = vec2(cos(turn), sin(turn));
	vec3 at = foot + vec3(axis.x + round_it.x * r, h * tall + 0.06, axis.y + round_it.y * r);
	if (leafy) {
		at.y += 0.18 * sin(seconds * 3.0 + dice * 40.0) * h;
	}
	if (under) {
		// Its shade: on the ground, spread away from the sun.
		at = foot + vec3(round_it.x * girth * 0.7 * sqrt(dice), 0.03, round_it.y * girth * 0.5 * sqrt(dice));
	}
	float px = under ? 5.0 : k < 0.5 ? floor(5.0 + 8.0 * h + 4.0 * dice) : (low ? 6.0 + floor(10.0 * climb * (0.4 + 0.6 * dice)) : (leafy ? 5.0 : (dice > 0.7 ? 2.0 : 1.0)));
	size = px;
	VERTEX = face_view(at + vec3(corner.x, -corner.y, 0.0) * px / TEXELS, at);
	world_pos = at;
	VERTEX = shear(stand_tall(VERTEX, at));
	// Fades in as it leaves the ground and out at the top.
	float a = smoothstep(0.0, 0.08, climb) * (1.0 - smoothstep(0.62, 1.0, climb));
	if (low) {
		a = smoothstep(0.0, 0.12, climb) * (1.0 - climb * climb) * smoothstep(0.0, 0.35, grown);
	} else {
		a *= smoothstep(0.1, 0.6, grown);
	}
	if (under) {
		a = 0.7 * grown;
	}
	// It lets go of the ground first.
	a *= 1.0 - smoothstep(0.35 * h, 0.55 + 0.45 * h, gone);
	// Which side of the column it is on: lit on the sun's side, dark on the other.
	float lit = 0.5 + 0.5 * dot(round_it, normalize(light_side + vec2(0.0001)));
	tone = vec4(lit, a * power, dice, floor(mod(dice * 40.0 + seconds * (5.0 + 5.0 * dice), 4.0)));
	kind = vec4(COLOR.rgb, k);
}

void fragment() {
	if (gone_above(world_pos) || roofed(world_pos.xz, world_pos.y)) {
		discard;
	}
	if (kind.a > 3.5) {
		// Every other pixel, so that one over another stays as dark.
		if (mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0) > 0.5) {
			discard;
		}
	}
	vec2 p = floor(UV * size);
	float a = tone.y;
	if (kind.a > 3.5) {
		ALBEDO = shade * 0.35 * light;
		ALPHA = 0.16 * tone.y;
	} else if (kind.a > 1.5 && kind.a < 2.5) {
		vec4 s = texture(leaf, vec2((UV.x + tone.w) / 4.0, UV.y / 2.0));
		if (s.a < 0.5 || a < 0.04 + 0.5 * fract(tone.z * 29.0)) {
			discard;
		}
		ALBEDO = kind.rgb * s.rgb * mix(0.82, 1.12, tone.x) * light;
		ALPHA = 1.0;
	} else {
		// Four flat tones of the dust, as the game's smoke has flat ones.
		vec3 c = mix(shade, dust, floor(tone.x * 3.99) / 3.0);
		if (kind.a > 0.5 && kind.a < 1.5) {
			ALBEDO = mix(c, dust, 0.5) * 1.06 * light;
			ALPHA = min(1.0, a * 2.5) * 0.85 * dense;
		} else {
			// A round puff, its rim ragged pixel by pixel.
			float d = length(p + 0.5 - size * 0.5) / (size * 0.5);
			float rag = hash12(p + floor(tone.z * 97.0));
			if (d > 0.72 + 0.35 * rag) {
				discard;
			}
			ALBEDO = c * light;
			ALPHA = floor(a * 8.0 + 0.5) / 8.0 * (d > 0.6 ? 0.38 : 0.62) * dense * (kind.a > 2.5 ? 1.25 : 1.0);
		}
	}
	vec4 veiled = veil(world_pos, depth_fade(world_pos.y));
	ALBEDO = ALBEDO * (1.0 - veiled.a) + veiled.rgb;
	COMPAT_ALBEDO
}
