// The sky lanterns on their way (SkyLanternView, a MultiMesh): each a picture of a paper lantern lit from inside and the
// glow of it in the air round it, in one square turned to the camera. The picture is laid over the world, the glow added
// to it, so that it lights the dark leaves and the fog behind it and never greys them. Nothing of it flickers (the user's
// ask, 2026-12-30).
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/layers.gdshaderinc"

// The pictures (SkyLanternView.atlas): a column a lean, a row a shape. Alpha 1: the paper, red its tone, 0 the brightest .. 1
// the darkest; less: how strong the glow is there.
uniform sampler2D shape : filter_nearest, hint_default_black;
uniform vec2 grid = vec2(5.0, 3.0);
// The tones of a paper of colour c are made of it: the fire's white, then lighter than c, c, and darker.
const float TONES = 5.0;
const vec3 FIRE = vec3(1.0, 0.965, 0.8);

varying vec3 world_pos;
varying flat vec4 own;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	// x: its column, y: its row, z: how much of it is gone, w: how strong its glow is.
	own = INSTANCE_CUSTOM;
	VERTEX = face_view(VERTEX, origin);
	world_pos = origin;
	VERTEX = shear(stand_tall(VERTEX, origin));
}

void fragment() {
	vec4 s = texture(shape, (UV + own.xy) / grid);
	if (s.a < 0.004 || gone_above(world_pos)) {
		discard;
	}
	// COLOR: the colour of the paper, and in alpha how far its fire has died down.
	vec3 paper = COLOR.rgb;
	float out_now = COLOR.a;
	if (s.a > 0.9) {
		if (bayer4(floor(UV * vec2(textureSize(shape, 0)) / grid)) < own.z) {
			discard;
		}
		float tone = min(floor(s.r * TONES + 0.5) + floor(out_now * 3.0 + 0.5), TONES);
		vec3 c = tone < 0.5 ? FIRE : tone < 1.5 ? mix(FIRE, paper, 0.4) : tone < 2.5 ? mix(FIRE, paper, 0.72)
			: tone < 3.5 ? paper : paper * (tone < 4.5 ? 0.78 : 0.52);
		ALBEDO = c * (1.0 - 0.5 * out_now);
		COMPAT_ALBEDO
		ALPHA = 1.0;
	} else {
		ALBEDO = mix(paper, FIRE, 0.25) * s.a * own.w;
		ALPHA = 0.0;
	}
}
