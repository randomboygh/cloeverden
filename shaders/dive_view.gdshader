// The picture under the water (DiveView): the blue thicker to the edges, shafts of light from the surface. One rectangle over the 3D view, in the view's own pixels, drawn only while one dives.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform float amount = 0.0;
uniform float time = 0.0;
// How lit the sky is.
uniform float light = 1.0;
uniform vec2 size = vec2(640.0, 360.0);
// The diver's mouth, in pixels.
uniform vec2 mouth = vec2(0.0);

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
	COLOR = vec4(rgb, a) * amount;
}
