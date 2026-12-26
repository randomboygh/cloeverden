// The noise of the clouds' shadows, the ground's patches, the water's ripples and the grade's rays (Grass.cloud_noise): a
// picture NOISE_SIZE texels wide that repeats for ever. A texel holds its own value (r) and those of the next one across
// (g), the next one down (b) and the one across and down (a, PixelTextures.build_cloud_noise), so one texel is all that
// noise_at needs to blend between four.
//
// It takes the texel itself (texelFetch), as every picture that repeats is read here: on Qualcomm's Adreno 8xx chips
// texture() reads by another picture's settings in some groups of points, in one frame and not in the next, and a noise
// that did not repeat laid a cloud's shadow on blocks of sunny ground (docs/systems/rendering/pitfalls.md).
global uniform sampler2D cloud_noise : filter_nearest;
const int NOISE_SIZE = 128;

// The noise at `uv` (the whole picture is 1 wide), 0..1, blended between its texels.
float noise_at(vec2 uv) {
	vec2 p = uv * float(NOISE_SIZE) - 0.5;
	vec4 v = texelFetch(cloud_noise, ivec2(floor(p)) & ivec2(NOISE_SIZE - 1), 0);
	p = fract(p);
	vec2 across = mix(v.rb, v.ga, p.x);
	return mix(across.x, across.y, p.y);
}

// The same (x) and how it rises toward `way`, over a texel of the noise (y).
vec2 noise_slope(vec2 uv, vec2 way) {
	vec2 p = uv * float(NOISE_SIZE) - 0.5;
	vec4 v = texelFetch(cloud_noise, ivec2(floor(p)) & ivec2(NOISE_SIZE - 1), 0);
	p = fract(p);
	vec2 across = mix(v.rb, v.ga, p.x);
	return vec2(mix(across.x, across.y, p.y), dot(vec2(mix(v.g - v.r, v.a - v.b, p.y), across.y - across.x), way));
}
