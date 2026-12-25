// The fog on the ground parted where someone went through it or came down from a jump (fog_ways.gd), for fog_at.
//
// The map lies in the trodden grass's picture (trample_map, Trample.image), under it, from row TRAMPLE_MAP on, so no
// shader takes a sampler more for it, and keeps its clock (trample_now, TRAMPLE_TICKS a second, wrapping at 256):
// WAYS_TEXELS texels a world unit, repeating every WAYS_MAP, laid over the fog (its banks drift, fog_drift), not over
// the ground: r the clock's byte when the fog there was parted, g how hard (1 in the middle of the way, less towards its
// edge, 0 where the fog is whole), b the level it was parted at, a how much its slope there faces the light: 0.5 not at
// all, up to 1 on the side across from it, down to 0 on the near one.
global uniform sampler2D trample_map : filter_nearest;
global uniform float trample_now;
const float TRAMPLE_TICKS = 16.0;
const float TRAMPLE_MAP = 192.0;
// 1 while the fog is parted anywhere (0: nothing is read).
global uniform float fog_ways;
const float WAYS_TEXELS = 2.0;
const int WAYS_MAP = 128;
// Seconds in which the fog opens from the middle of the way out, how long it stays open, and when it has closed again
// from the sides in.
const float WAYS_OPEN = 0.8;
const float WAYS_HOLD = 1.0;
const float WAYS_LIFE = 9.5;
// How far from the player, each way, the map reaches, in world units (a little less: past it another place's would show).
const float WAYS_FAR = 31.0;
// How much of the light its sides take.
const float WAYS_LIT = 4.0;

// The map's texel `t`.
vec4 way_texel(ivec2 t) {
	return texelFetch(trample_map, (t & ivec2(WAYS_MAP - 1)) + ivec2(0, int(TRAMPLE_MAP)), 0);
}

// How far the fog at `q` (over the fog, so with fog_drift in it) has parted, 0..1 (x), for a point `y` high, and how
// much of the light the sides of the parted way take (y, -1..1); `torn` (0..1) is a noise that makes its edges uneven.
vec2 fog_parted(vec2 q, float y, float torn) {
	q = q * WAYS_TEXELS - 0.5;
	ivec2 a = ivec2(floor(q));
	vec4 f = vec4(1.0 - fract(q), fract(q));
	f = f.xzxz * f.yyww;
	vec4 c00 = way_texel(a);
	vec4 c10 = way_texel(a + ivec2(1, 0));
	vec4 c01 = way_texel(a + ivec2(0, 1));
	vec4 c11 = way_texel(a + 1);
	// How far open each of the four is by now: from nothing at the way's edge to wholly in its middle, so the edge is
	// soft; the edge moves out as the fog opens and in as it closes.
	vec4 age = mod(trample_now - vec4(c00.r, c10.r, c01.r, c11.r) * 255.0, 256.0) / TRAMPLE_TICKS;
	age = max(1.0 - age / WAYS_OPEN, (age - WAYS_OPEN - WAYS_HOLD) / (WAYS_LIFE - WAYS_OPEN - WAYS_HOLD));
	float open = dot(max(vec4(c00.g, c10.g, c01.g, c11.g) - clamp(age, 0.0, 1.0), 0.0), f);
	float above = y / CELL - max(max(c00.b, c10.b), max(c01.b, c11.b)) * 255.0;
	open = smoothstep(0.0, 1.0, open * (0.7 + 0.6 * torn)) * clamp(min(above + 4.0, 5.0 - above) * 0.4, 0.0, 1.0);
	return vec2(open, (dot(vec4(c00.a, c10.a, c01.a, c11.a), f) - 0.5) * WAYS_LIT * open * (1.0 - open));
}
