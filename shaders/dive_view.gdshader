// The picture under the water (DiveView): the blue thicker to the edges, shafts of light from the surface and the bubbles
// from the diver's mouth. One rectangle over the 3D view, in the view's own pixels, drawn only while one dives.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform float amount = 0.0;
uniform float time = 0.0;
// How lit the sky is.
uniform float light = 1.0;
uniform vec2 size = vec2(640.0, 360.0);
// The diver's mouth, in pixels, and how much breath is left for bubbles, 0..1.
uniform vec2 mouth = vec2(0.0);
uniform float breath = 1.0;

const int BUBBLES = 9;

float dive_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float dive_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dive_hash(i), dive_hash(i + vec2(1.0, 0.0)), f.x), mix(dive_hash(i + vec2(0.0, 1.0)), dive_hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = floor(FRAGCOORD.xy);
	ivec2 b = ivec2(mod(px, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	float dither = (float(m[b.y * 4 + b.x]) + 0.5) / 16.0 - 0.5;
	// The water's blue: a little all over, more far from the diver, in dithered steps.
	float far = length(px - mouth) / min(size.x, size.y);
	far += (dive_noise(px / 40.0 + time * 0.15) - 0.5) * 0.12;
	float blue = 0.2 + 0.5 * smoothstep(0.3, 1.0, far);
	blue = clamp(floor(blue * 10.0 + dither + 0.5) / 10.0, 0.0, 1.0);
	// The diver keeps their own colours.
	blue *= smoothstep(6.0, 22.0, length((px - mouth - vec2(0.0, 4.0)) * vec2(1.3, 1.0)));
	vec3 rgb = vec3(0.07, 0.30, 0.42) * mix(0.35, 1.0, light) * blue;
	float a = blue;
	// Shafts of light from the surface, fading down the picture.
	float s = px.x + px.y * 0.42;
	float ray = dive_noise(vec2(s / 34.0 + time * 0.12, time * 0.16)) * dive_noise(vec2(s / 11.0 - time * 0.2, 4.0 + time * 0.1));
	ray = smoothstep(0.30, 0.62, ray) * (1.0 - smoothstep(0.1, 0.95, px.y / size.y));
	ray = floor(ray * 4.0 + dither + 0.5) / 4.0;
	rgb += ray * vec3(0.14, 0.22, 0.21) * light;
	// Bubbles going up from the mouth, fewer as the breath goes.
	for (int i = 0; i < BUBBLES; i++) {
		float fi = float(i);
		if (fi >= ceil(breath * float(BUBBLES))) {
			break;
		}
		float life = fract(time * 0.32 + fi * 0.137 + dive_hash(vec2(fi, 3.0)) * 0.08);
		float big = i % 3 == 0 ? 3.0 : (i % 3 == 1 ? 2.0 : 1.0);
		vec2 at = mouth + vec2(3.0 + sin(life * 11.0 + fi * 2.0) * (2.0 + life * 6.0) + (dive_hash(vec2(fi, 9.0)) - 0.5) * 8.0, -3.0 - life * 78.0);
		vec2 d = px - floor(at);
		float r = length(d);
		if (r < big + 0.5 && life < 0.93) {
			bool rim = r > big - 0.6 || big < 1.5;
			float k = rim ? 1.0 : 0.35;
			vec3 c = (rim ? vec3(0.72, 0.93, 0.96) : vec3(0.45, 0.72, 0.8)) * mix(0.45, 1.0, light);
			if (big > 2.5 && d.x == -1.0 && d.y == -1.0) {
				c = vec3(1.0);
				k = 1.0;
			}
			rgb = mix(rgb, c, k);
			a = mix(a, 1.0, k);
		}
	}
	COLOR = vec4(rgb, a) * amount;
}
