// A bird high in the air (Creatures, Wings): out of focus, as what is close before the lens while the eye rests on the ground
// (the user's ask, 2026-12-23). Lit as its sharp picture (sprite.gdshader), see-through at its edges; its shadow is drawn
// apart (flock_shade.gdshader). And the web of a cave spider (Props), in focus.
shader_type spatial;
render_mode world_vertex_coords, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/soft.gdshaderinc"

uniform sampler2D sprite_texture : filter_linear SRGB_HINT;
// The frame of the picture shown and how much nearer the camera it is drawn, as in sprite.gdshader.
uniform vec4 frame_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform float depth_lift = 0.0;
// How far out of focus it is, pixels.
uniform float blur = 0.0;
// 1: it goes with its foot's level under the layer cut, whole or not at all (a web in a cave, Props).
uniform float by_foot = 0.0;

varying vec3 world_pos;
varying float clouds;
// Where the point is in the picture, for the dither of the light rings (light_texel).
varying vec2 light_xz;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	// The quad grown about the frame's middle.
	vec2 size = abs(frame_uv.zw) * vec2(textureSize(sprite_texture, 0));
	vec2 grow = 1.0 + 2.0 * SOFT_REACH / size;
	float mid = 0.5 * size.y / TEXELS;
	VERTEX.xy = foot.xy + vec2((VERTEX.x - foot.x) * grow.x, (VERTEX.y - foot.y - mid) * grow.y + mid);
	UV = (UV - 0.5) * grow + 0.5;
	VERTEX = face_view(VERTEX, foot);
	world_pos = VERTEX;
	VERTEX = shear(stand_tall(VERTEX, foot));
	if (view_slope > 0.01) {
		VERTEX.y += depth_lift;
	}
	light_xz = VERTEX.xz;
}

void fragment() {
	// On the always-on screen only a little: its outline would lose the wings.
	vec4 c = soft_frame(sprite_texture, frame_uv, abs(frame_uv.zw) * vec2(textureSize(sprite_texture, 0)), UV,
		aod_flat > 0.0 ? min(blur, 1.5) : blur);
	if (c.a < 0.02 || above_cut(vec3(world_pos.x, by_foot > 0.5 ? MODEL_MATRIX[3].y : world_pos.y, world_pos.z))) {
		discard;
	}
	vec4 veiled = veil(world_pos, depth_fade(world_pos.y));
	ALBEDO = c.rgb * (1.0 - veiled.a);
	EMISSION = veiled.rgb;
	ALPHA = c.a;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.6, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	clouds = cloud_light(world_pos);
	// The always-on screen: in one flat colour, its own (by its foot), with an edge to draw the outline of.
	if (aod_flat > 0.0) {
		vec3 shone = EMISSION;
		ALBEDO = vec3(0.0);
		EMISSION = aod_flat_look(hash13(floor(MODEL_MATRIX[3].xyz * 4.0)) * 977.0 + 500.0, vec3(0.0, 1.0, 0.0));
		if (aod_flat > 1.5) {
			bool dark = dot(c.rgb, vec3(0.299, 0.587, 0.114)) < 0.34;
			ALBEDO = vec3((dark ? 0.1 : 1.0) * (1.0 - veiled.a), 0.0, 0.0);
			EMISSION = lcd_look(hash13(floor(MODEL_MATRIX[3].xyz * 4.0)) * 977.0 + 500.0, vec3(0.0, 1.0, 0.0), shone);
		}
		ALPHA = step(0.5, c.a);
	}
	COMPAT_COLORS
}

void light() {
	if (LIGHT_IS_DIRECTIONAL || dot(LIGHT_COLOR, LIGHT_COLOR) > 0.0) {
		vec3 lit = toon_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, SPECULAR_AMOUNT, LIGHT_IS_DIRECTIONAL, clouds, light_texel(light_xz),
			light_reach);
		DIFFUSE_LIGHT += LIGHT_IS_DIRECTIONAL ? compat_sun(lit, ALBEDO) : lit;
	}
}
