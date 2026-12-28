// The spiders' webs between the bushes on a dewy morning (Dew): upright cards standing in the world, each from one bush
// to the other, their threads strung with drops that catch the sun. The picture's alpha says what a texel is: a thread
// (as dense as it is drawn) or a drop on one (whole).
// INSTANCE_CUSTOM: x the web's picture (its row), y its own chance, z how far it has parted (torn: 0 whole .. 1 gone),
// w its width in texels.
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, blend_mix, shadows_disabled, depth_draw_never;

#include "res://shaders/common.gdshaderinc"

uniform sampler2D webs : filter_nearest;
uniform vec2 size = vec2(80.0, 20.0);
global uniform vec2 dew;

varying vec3 world_pos;
varying flat vec4 one;

void vertex() {
	one = INSTANCE_CUSTOM;
	vec3 foot = MODEL_MATRIX[3].xyz;
	world_pos = VERTEX;
	VERTEX = shear(stand_tall(VERTEX, foot));
}

void fragment() {
	if (gone_above(world_pos)) {
		discard;
	}
	// The middle of the picture is the middle of the web; its ends run on into the bushes.
	// The wind sways it, its middle most, by whole texels.
	vec2 at = vec2((UV.x - 0.5) * one.w + size.x * 0.5, UV.y * size.y);
	float strength = length(wind);
	float sway = sin(game_time * 1.7 + one.y * 40.0) * (0.45 + 0.4 * strength);
	at.y += round(sway * (1.0 - min(abs(at.x - size.x * 0.5) / 14.0, 1.0)));
	if (one.z > 0.0) {
		// Torn: its halves draw apart from the middle, fast at first, and swing down to hang from their bushes.
		float off = at.x - size.x * 0.5;
		float gone = 1.0 - (1.0 - one.z) * (1.0 - one.z);
		float gap = gone * 9.0;
		if (abs(off) < gap) {
			discard;
		}
		at.x -= sign(off) * gap;
		at.y -= gone * 11.0 * (1.0 - min(abs(off) / 26.0, 1.0));
	}
	ivec2 px = ivec2(floor(at + 0.002));
	if (px.y < 0 || px.y >= int(size.y) || px.x < 0 || px.x >= int(size.x)) {
		discard;
	}
	vec4 t = texelFetch(webs, px + ivec2(0, int(one.x + 0.5) * int(size.y)), 0);
	// The last of it goes texel by texel.
	if (t.a < 0.05 || hash12(vec2(px) + one.y * 31.0) < smoothstep(0.35, 1.0, one.z) || dew.x < 0.02) {
		discard;
	}
	bool drop = t.a > 0.8;
	float h = hash12(vec2(px) + one.y * 71.0);
	float flash = drop ? smoothstep(0.75, 1.0, sin(game_time * (0.6 + 1.2 * h) + h * 40.0 + dot(world_pos.xz - player_pos.xz, vec2(1.1, 0.7)))) : 0.0;
	vec3 col = mix(vec3(0.72, 0.82, 0.92), vec3(0.93, 0.98, 1.0), drop ? 1.0 : 0.0) * (0.12 + 0.88 * dew.y);
	col += mix(vec3(1.0, 0.9, 0.7), vec3(0.75, 0.9, 1.0), step(0.5, fract(h * 17.0))) * flash * dew.y;
	vec4 veiled = veil(world_pos, depth_fade(world_pos.y));
	ALBEDO = col * (1.0 - veiled.a) + veiled.rgb;
	ALPHA = (drop ? 0.95 : t.a) * smoothstep(0.0, 0.6, dew.x);
	COMPAT_ALBEDO
}
