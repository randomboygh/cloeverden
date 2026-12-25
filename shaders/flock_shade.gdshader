// The shadow on the ground of a bird high in the air (FlockShades): its picture from above lying flat where the light throws it,
// the softer the farther it falls (the user's ask, 2026-12-23), multiplied into what is there. All of a kind's are one MultiMesh.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/soft.gdshaderinc"

uniform sampler2D sprite_texture : filter_linear SRGB_HINT;
// How many frames the picture has across and rows down.
uniform vec2 frames = vec2(1.0);
// What the darkest shadow leaves of the light, a little cool, as the sun's are.
uniform vec3 dark = vec3(0.55, 0.6, 0.58);
// How high over the ground it is taken in depth (world units): over the grass, the steps of the land and the feet of what stands
// there, whose own height would hide it.
uniform float lift = 1.2;

varying vec3 world_pos;
varying flat vec4 frame;
// How far out of focus it is (pixels) and how dark, 0..1.
varying flat vec2 soft;

void vertex() {
	// Which frame it is (its column and row), its blur, and how dark it is, under 0 for a mirrored one.
	vec4 told = INSTANCE_CUSTOM;
	frame = vec4((told.x + (told.w < 0.0 ? 1.0 : 0.0)) / frames.x, told.y / frames.y, (told.w < 0.0 ? -1.0 : 1.0) / frames.x, 1.0 / frames.y);
	soft = vec2(told.z, abs(told.w));
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(textureSize(sprite_texture, 0)) / frames;
	vec2 px = (UV - 0.5) * (size + 2.0 * SOFT_REACH) / TEXELS;
	UV = (UV - 0.5) * (1.0 + 2.0 * SOFT_REACH / size) + 0.5;
	vec2 right = vec2(-view_up.y, view_up.x);
	world_pos = vec3(mid.x, mid.y, mid.z) + vec3(right.x * px.x - view_up.x * px.y, 0.0, right.y * px.x - view_up.y * px.y);
	VERTEX = shear(world_pos);
	// After the shear the height changes only the depth: the same place on the screen.
	VERTEX.y += lift;
}

void fragment() {
	// On the always-on screen nothing has a shadow: only the outlines of things are drawn.
	if (aod_flat > 0.0 || above_cut(world_pos)) {
		discard;
	}
	float a = soft_frame(sprite_texture, frame, vec2(textureSize(sprite_texture, 0)) / frames, UV, soft.x).a;
	ALBEDO = mix(vec3(1.0), dark, a * soft.y);
	COMPAT_MUL
}
