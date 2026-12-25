// What was trodden down on the ground and parted on the water round the player (trample.gd), for what grows there:
// grass.gdshader bends and parts its plants by it, water.gdshader opens the duckweed.

// Grass trodden down (trample.gd): a map of the ground round the player, TRAMPLE_TEXELS
// texels a world unit, repeating every TRAMPLE_MAP: r the clock's byte (trample_now)
// when it was trodden, g the way its tufts were pushed (one of TRAMPLE_DIRS) plus
// TRAMPLE_DIRS times the strength (1..3), b its level modulo 256, a 1 where trodden.
// The clock (trample_now, r) counts TRAMPLE_TICKS a second and wraps at 256.
// Where a is under a half (Trample.LANE) the texel is of the lane of a trail a hunter reads (Trample.lay): it keeps no
// clock, its r is how low the grass lies there (0..1).
global uniform sampler2D trample_map : filter_nearest;
global uniform float trample_now;
const float TRAMPLE_TICKS = 16.0;
const float TRAMPLE_TEXELS = 4.0;
const float TRAMPLE_MAP = 192.0;
const float TRAMPLE_LIFE = 9.0;
const int TRAMPLE_DIRS = 16;
// How far a floating plant drifts aside where it was parted at full strength, in texels.
const float PART_TEXELS = 12.0;
// Seconds a floating plant takes to drift aside, easing out and in (PART_IN in trample.gd).
const float PART_IN = 0.8;
// How long trodden grass lies flat before it starts to stand up, in seconds.
const float TRAMPLE_HOLD = 1.0;
// How far over the grass of a trail's lane lies where it lies lowest, times a fresh step's.
const float LANE_BENT = 1.25;

// Which way and how far (0..1) the plant standing at `p` is trodden down: flat for
// TRAMPLE_HOLD, then standing up again, slowly at first, until TRAMPLE_LIFE. A `floating`
// plant (parted, Trample.part) glides aside over PART_IN instead, stays TRAMPLE_HOLD and
// glides back, easing at both ends, until TRAMPLE_LIFE (Trample.parted, the same curve).
// In the lane of a trail it lies as long as the trail shows: z is how low there (0..1), 0 out of one.
vec3 trodden(vec3 p, bool floating) {
	vec4 v = texelFetch(trample_map, ivec2(mod(floor(p.xz * TRAMPLE_TEXELS), TRAMPLE_MAP)), 0);
	float d = mod(p.y / CELL - round(v.b * 255.0) + 128.0, 256.0) - 128.0;
	if (v.a <= 0.0 || abs(d) > 0.6) {
		return vec3(0.0);
	}
	int g = int(round(v.g * 255.0));
	float angle = float(g % TRAMPLE_DIRS) * 6.2831853 / float(TRAMPLE_DIRS);
	vec2 push = vec2(cos(angle), sin(angle)) * float(g / TRAMPLE_DIRS) / 3.0;
	if (v.a < 0.5) {
		return floating ? vec3(0.0) : vec3(push * LANE_BENT, 1.0) * v.r;
	}
	float age = mod(trample_now - round(v.r * 255.0), 256.0) / TRAMPLE_TICKS;
	if (age >= TRAMPLE_LIFE) {
		return vec3(0.0);
	}
	float up = clamp((age - TRAMPLE_HOLD) / (TRAMPLE_LIFE - TRAMPLE_HOLD), 0.0, 1.0);
	float bent = floating ? smoothstep(0.0, PART_IN, age) * (1.0 - smoothstep(PART_IN + TRAMPLE_HOLD, TRAMPLE_LIFE, age))
		: 1.0 - up * up;
	return vec3(push * bent, 0.0);
}
