// Steam off the wet land in the sun after a summer rain (Steam, a MultiMesh of upright quads): as over a cup of coffee, a
// veil stands on the edge of a roof, a step of the land or a path, thickest at its foot and clear at its top; it sways and
// its height swells and sinks. All of it is worked out here from game_time by the place along the picture, so the quads
// side by side make one veil.
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/layers.gdshaderinc"

// How much of it rises, 0..1: how thick and how high it is.
uniform float share = 0.0;
// How thick it is at its foot.
uniform float thick = 0.62;
// The steam in the sun, by the sky's light.
uniform vec3 tone = vec3(1.0);
// How far its top is carried by the wind (world units a unit of height).
uniform vec2 lean = vec2(0.0);

varying flat vec3 foot;
// Along the picture and up from the foot (world units), how thick here, across the quad (-1..1).
varying vec4 at;
// How high it reaches at most (world units), 1 for a veil that stands by itself on open ground.
varying flat vec2 own;

void vertex() {
	// INSTANCE_CUSTOM: x, y how thick at its left and its right end, z 1 for one by itself.
	vec3 origin = MODEL_MATRIX[3].xyz;
	foot = origin;
	float high = length(MODEL_MATRIX[1].xyz);
	// It stands upright along its edge, so on a slanting one its foot goes along with the edge.
	vec3 p = VERTEX;
	vec3 under = origin + MODEL_MATRIX[0].xyz * (UV.x - 0.5);
	at = vec4(dot(p.xz, vec2(-view_up.y, view_up.x)), (1.0 - UV.y) * high, mix(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, UV.x), UV.x * 2.0 - 1.0);
	at.z *= mix(0.55, 1.0, cloud_light(origin));
	own = vec2(high, INSTANCE_CUSTOM.z);
	p.xz += lean * (p.y - under.y);
	VERTEX = shear(stand_tall(p, under));
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
	if (share <= 0.01) {
		POSITION = vec4(0.0, 0.0, 2.0, 1.0);
	}
}

void fragment() {
	if (gone_above(foot)) {
		discard;
	}
	float t = game_time;
	float h = at.y;
	float salt = own.y * (foot.x * 0.37 + foot.z * 0.73);
	// It sways, the more the higher.
	float u = at.x + (sin(t * 0.8 + h * 1.3 + at.x * 0.35 + salt) * 0.3 + sin(t * 1.3 - h * 2.1 + at.x * 0.8) * 0.12) * h;
	// How high it stands here now: slow swells that run along it, tongues on them.
	float tall = 0.52 + 0.17 * sin(u * 0.75 + t * 0.55 + salt) + 0.2 * sin(u * 2.3 - t * 0.85 + salt)
			+ 0.6 * (noise_at(vec2(u * 0.05 + t * 0.004 + salt, t * 0.009)) - 0.5);
	tall = clamp(tall, 0.25, 1.0) * own.x * mix(0.45, 1.0, share);
	float up = clamp(1.0 - h / tall, 0.0, 1.0);
	float a = up * mix(up, 1.0, 0.35);
	// Thinner and thicker places that go up with it.
	a *= 0.72 + 0.56 * noise_at(vec2(u * 0.07 + salt, h * 0.045 - t * 0.012));
	a *= at.z * share * thick;
	if (own.y > 0.5) {
		// By itself: its ends and its foot melt into the grass.
		a *= (1.0 - at.w * at.w) * smoothstep(-0.1, 0.8, h);
	}
	if (a < 0.008) {
		discard;
	}
	ALBEDO = tone;
	ALPHA = min(a, 1.0);
	COMPAT_ALBEDO
}
