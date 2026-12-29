// The outline of a figure (SpriteOutline): the beast or the player a weapon is aimed at (AimMarks, the user's ask
// 2026-12-21), a player nobody may hit now (Others, 2026-12-22): a line of the picture's pixels round the figure's own,
// drawn by a twin of its sprite (its mesh, frame and place) where the sprite is see-through and a pixel beside it is not.
shader_type spatial;
render_mode world_vertex_coords, unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/sprite_incline.gdshaderinc"

uniform sampler2D sprite_texture : filter_nearest SRGB_HINT;
// As the sprite's: the frame shown (a negative width mirrors it) and how much nearer the camera it is drawn.
uniform vec4 frame_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform float depth_lift = 0.0;
// The surface of the water the figure stands in, as the sprite's: none of the line is under it.
uniform float water_line = -1000.0;
uniform vec4 outline SRGB = vec4(1.0, 0.94, 0.7, 1.0);

varying vec3 world_pos;

void vertex() {
	float across = VERTEX.x - MODEL_MATRIX[3].x;
	// Upright: turned to the camera about its origin, as the sprite (sprite_xray.gdshader).
	VERTEX = face_view(VERTEX, MODEL_MATRIX[3].xyz);
	world_pos = VERTEX;
	VERTEX = shear(stand_tall(VERTEX, MODEL_MATRIX[3].xyz));
	if (view_slope > 0.01) {
		VERTEX.y += depth_lift + incline_lift(MODEL_MATRIX, across) + 0.02;
	}
	if (PROJECTION_MATRIX[3][3] < 0.5) {
		vec3 ft = MODEL_MATRIX[3].xyz;
		VERTEX = vec3(VERTEX.x, ft.y, VERTEX.z) + normalize(INV_VIEW_MATRIX[1].xyz) * (VERTEX.y - ft.y);
	}
}

// The picture's alpha at texel `t` of the frame (0 outside it).
float alpha_at(ivec2 t, ivec2 size, vec2 tex) {
	if (t.x < 0 || t.y < 0 || t.x >= size.x || t.y >= size.y) {
		return 0.0;
	}
	vec2 uv = frame_uv.xy + (vec2(t) + 0.5) / vec2(size) * frame_uv.zw;
	return texture(sprite_texture, uv).a;
}

void fragment() {
	vec2 tex = vec2(textureSize(sprite_texture, 0));
	ivec2 size = ivec2(round(abs(frame_uv.zw) * tex));
	ivec2 t = ivec2(floor(UV * vec2(size)));
	if (world_pos.y < water_line || above_cut(world_pos) || alpha_at(t, size, tex) >= 0.5) {
		discard;
	}
	float n = max(max(alpha_at(t + ivec2(1, 0), size, tex), alpha_at(t - ivec2(1, 0), size, tex)),
		max(alpha_at(t + ivec2(0, 1), size, tex), alpha_at(t - ivec2(0, 1), size, tex)));
	if (n < 0.5) {
		discard;
	}
	ALBEDO = outline.rgb;
	ALPHA = outline.a;
	COMPAT_ALBEDO
}
