// The fog on the ground parted where someone went through it or came down from a jump (fog_ways.gd), for fog_at.
//
// The map lies in the trodden grass's picture (trample_map, Trample.image), under it, from row TRAMPLE_MAP on, so no
// shader takes a sampler more for it, and keeps its clock (trample_now, TRAMPLE_TICKS a second, wrapping at 256):
// WAYS_TEXELS texels a world unit, repeating every WAYS_MAP, laid over the fog (its banks drift, fog_drift), not over
// the ground: r the clock's byte when the fog there was parted, g how hard (the most in the middle of the way, none at
// its edge), b the level it was parted at modulo 256, a 1 where it was.
global uniform sampler2D trample_map : filter_nearest;
global uniform float trample_now;
const float TRAMPLE_TICKS = 16.0;
const float TRAMPLE_MAP = 192.0;
// 1 while the fog is parted anywhere (0: nothing is read).
global uniform float fog_ways;
const float WAYS_TEXELS = 3.0;
const int WAYS_MAP = 128;
// Seconds in which the fog opens from the middle of the way out, how long it stays open, and when it has closed again
// from the sides in.
const float WAYS_OPEN = 0.55;
const float WAYS_HOLD = 1.0;
const float WAYS_LIFE = 8.0;
// How far from the player, each way, a parted way fades out before the map's end, in world units.
const vec2 WAYS_FAR = vec2(16.0, 20.0);
// How soft its edges are, as a share of the way's half width, and how far a noise tears them: open, and closing.
const float WAYS_SOFT = 0.55;
const vec2 WAYS_TORN = vec2(0.6, 1.8);

// How far the fog at `q` (over the fog, so with fog_drift in it) has parted, 0..1 (x), for a point `y` high, and how
// much of the light from `side` the sides of the parted way take (y, -1..1); `torn` (0..1) is a noise that tears its edges.
vec2 fog_parted(vec2 q, float y, float torn, vec2 side) {
	vec2 at = q * WAYS_TEXELS - 0.5;
	ivec2 a = ivec2(floor(at));
	at = fract(at);
	ivec2 last = ivec2(WAYS_MAP - 1);
	ivec2 o = ivec2(0, int(TRAMPLE_MAP));
	vec4 c00 = texelFetch(trample_map, (a & last) + o, 0);
	vec4 c10 = texelFetch(trample_map, ((a + ivec2(1, 0)) & last) + o, 0);
	vec4 c01 = texelFetch(trample_map, ((a + ivec2(0, 1)) & last) + o, 0);
	vec4 c11 = texelFetch(trample_map, ((a + 1) & last) + o, 0);
	vec4 w = vec4((1.0 - at.x) * (1.0 - at.y), at.x * (1.0 - at.y), (1.0 - at.x) * at.y, at.x * at.y) * vec4(c00.a, c10.a, c01.a, c11.a);
	float some = w.x + w.y + w.z + w.w;
	if (some <= 0.0) {
		return vec2(0.0);
	}
	vec4 age = mod(trample_now - vec4(c00.r, c10.r, c01.r, c11.r) * 255.0 + 256.0, 256.0) / TRAMPLE_TICKS;
	// A stamp of the moments to come (nearest the one going the way opens a little later) has not opened yet.
	age *= step(age, vec4(14.0));
	vec4 shut = max(1.0 - smoothstep(vec4(0.0), vec4(WAYS_OPEN), age), smoothstep(vec4(WAYS_OPEN + WAYS_HOLD), vec4(WAYS_LIFE), age));
	// How far inside the way's edge each of the four is by now, 1 where it is wholly open.
	vec4 inside = max(vec4(c00.g, c10.g, c01.g, c11.g) - shut, 0.0) / WAYS_SOFT;
	float open = dot(w, inside) * (1.0 + (torn - 0.5) * mix(WAYS_TORN.x, WAYS_TORN.y, dot(w, shut) / some));
	float above = mod(y / CELL - dot(w, vec4(c00.b, c10.b, c01.b, c11.b)) / some * 255.0 + 128.0, 256.0) - 128.0;
	open = smoothstep(0.0, 1.0, open) * (1.0 - smoothstep(2.0, 5.0, above)) * smoothstep(-4.0, -2.0, above);
	inside = min(inside, 1.0) * vec4(c00.a, c10.a, c01.a, c11.a);
	vec2 slope = vec2(mix(inside.y - inside.x, inside.w - inside.z, at.y), mix(inside.z - inside.x, inside.w - inside.y, at.x));
	return vec2(open, clamp(dot(slope, side) * 7.0, -1.0, 1.0) * open * (1.0 - open));
}
