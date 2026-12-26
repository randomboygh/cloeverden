// Steam off the wet land in the sun after a summer rain (Steam, a MultiMesh of upright quads): each wisp grows out of the
// ground or a roof, is torn as it rises and leans with the wind, and is gone; then another one a little aside. All of it
// is worked out here from game_time, nothing by the CPU.
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/layers.gdshaderinc"

// How much of it rises, 0..1: the share of the wisps shown and how thick they are.
uniform float share = 0.0;
// How thick the thickest place of a wisp is.
uniform float thick = 0.5;
// The steam in the sun, by the sky's light.
uniform vec3 tone = vec3(1.0);
// How far a wisp's top is carried by the wind (world units a unit of height).
uniform vec2 lean = vec2(0.0);
// Steps from clear to the thickest: the picture's flat pixels.
uniform float steps = 7.0;

varying flat vec3 foot;
// The number of this wisp, how far through its life it is, how thick it is as a whole.
varying flat vec3 own;
varying vec2 at;

void vertex() {
	// INSTANCE_CUSTOM: x the seconds of a life, y where in it the wisp begins, z its rank (`share`), w how thick.
	vec3 origin = MODEL_MATRIX[3].xyz;
	float turn = game_time / INSTANCE_CUSTOM.x + INSTANCE_CUSTOM.y;
	float life = fract(turn);
	float number = floor(turn);
	vec2 aside = (fract(vec2(number * 0.7548, number * 0.5698) + INSTANCE_CUSTOM.yz * 7.0) - 0.5) * 0.9;
	VERTEX.x += aside.x;
	foot = origin;
	vec3 p = face_view(VERTEX, origin);
	at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	// It lets go of the ground late in its life.
	float up = smoothstep(0.35, 1.0, life) * 0.7;
	p.y += up;
	p.xz += lean * (p.y - origin.y);
	VERTEX = shear(stand_tall(p, origin));
	float left = 1.0 - INSTANCE_CUSTOM.z / max(share, 0.001);
	own = vec3(fract(number * 0.618 + INSTANCE_CUSTOM.y * 13.0), life,
			INSTANCE_CUSTOM.w * smoothstep(0.0, 0.25, left) * smoothstep(0.0, 0.25, life) * (1.0 - smoothstep(0.55, 1.0, life)));
	own.z *= mix(0.45, 1.0, cloud_light(origin));
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
	if (own.z <= 0.01) {
		POSITION = vec4(0.0, 0.0, 2.0, 1.0);
	}
}

void fragment() {
	if (gone_above(foot)) {
		discard;
	}
	float h = at.y;
	// Strands that wind as they rise: each about a line of its own that runs up with the air, wider and thinner the higher.
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float r = fract(own.x * 7.0 + k * 0.618);
		float t = game_time * (0.9 + 0.5 * r);
		float line = (k - 1.0) * 0.3 * (0.35 + h) + sin(h * (6.0 + 4.0 * r) - t + r * 40.0) * 0.27 * smoothstep(0.0, 0.6, h)
				+ sin(h * 14.0 - t * 1.7 + r * 90.0) * 0.09 * h;
		float wide = mix(0.12, 0.42, h) * (0.7 + 0.6 * r);
		float d = abs(at.x - line) / wide;
		float cut = smoothstep(0.3, 0.65, noise_at(vec2(at.x * 0.035 + r * 3.0, h * 0.11 - game_time * 0.022)) + 0.22 * (1.0 - own.y));
		a = max(a, max(1.0 - d * d, 0.0) * cut * (1.0 - 0.25 * k));
	}
	// A thin veil round them.
	a = a * 0.85 + 0.16 * max(1.0 - at.x * at.x * 1.6, 0.0);
	a *= smoothstep(0.0, 0.12, h) * (1.0 - smoothstep(0.35, 1.0, h)) * smoothstep(1.0, 0.8, abs(at.x)) * own.z;
	a = floor(a * steps + 0.5) / steps * thick;
	if (a < 0.01) {
		discard;
	}
	ALBEDO = tone;
	ALPHA = a;
	COMPAT_ALBEDO
}
