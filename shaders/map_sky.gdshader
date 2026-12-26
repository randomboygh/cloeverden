shader_type canvas_item;
// The starry sky round the explored land of the maps (MapFrame.Stars, laid over the ground of map_ground.gdshader): stars
// where no chunk is explored, a ragged edge that bites into the land, and a faint glow along it. By night the sky is
// darker; the whole map (`wide`) has frost along its frame while snow lies, and by night its land is seen as by a
// candle. Clipped as the ground is (`clip`, `radius`, `turn`, `pivot`).

// Map pixels along a chunk (Minimap.CHUNK_PX).
const float CHUNK = 8.0;
// How far into the explored land the edge bites, in map pixels: at least, and more by the noise.
const float BITE = 1.5;
const float RAGGED = 6.0;
// The glow: its colour, how strong it is on the sky and on the land, and how far it reaches there, in map pixels.
const vec3 GLOW = vec3(0.45, 0.70, 0.98);
const float GLOW_SKY = 0.42;
const float GLOW_LAND = 0.26;
const float REACH_SKY = 8.0;
const float REACH_LAND = 4.0;
// So many map pixels away a chunk of the other kind no longer shows (the bite and the glow's reach).
const float AWAY = 12.0;
// The sky, from its darkest to its lightest, and how much of it is left by night.
const vec3 SKY_DEEP = vec3(0.045, 0.06, 0.13);
const vec3 SKY_PALE = vec3(0.15, 0.15, 0.31);
const float SKY_NIGHT = 0.4;
// The side of the squares with a larger star each, in UI pixels.
const float STARS = 34.0;
// The candle: the land's shade far from it and under it, and how strong it is.
const vec3 CANDLE_FAR = vec3(0.34, 0.27, 0.27);
const vec3 CANDLE_NEAR = vec3(0.98, 0.84, 0.62);
const float CANDLE = 0.62;
// The patterns repeat after so many pixels (WRAP of MapFrame.Stars), half of them each way from the world's start.
const float WRAP = 65536.0;

uniform vec4 clip = vec4(0.0, 0.0, 100000.0, 100000.0);
uniform float radius = 0.0;
uniform float turn = 0.0;
uniform vec2 pivot = vec2(0.0);
// The chunks explored, a pixel each: alpha 1, and from 0 up while one just explored comes up out of the stars.
uniform sampler2D explored : filter_nearest, repeat_disable;
// The layer's corner counted from the corner of `explored`, in UI pixels, and the UI pixels per map pixel.
uniform vec2 start = vec2(0.0);
uniform float zoom = 1.0;
// The corner of `explored` in the world, in map and in UI pixels, wrapped by WRAP.
uniform vec2 world_corner = vec2(0.0);
uniform vec2 fine_corner = vec2(0.0);
uniform float night = 0.0;
uniform bool wide = false;
global uniform float snow_amount;

varying vec2 local;
// How much of the layer shows (map_ground.gdshader).
varying float shown;

void vertex() {
	local = VERTEX;
	shown = COLOR.a;
}

// Outside the circle of radius r touching both edges, `d` pixels from each.
bool outside(vec2 d, float r) {
	vec2 q = r - d - 0.5;
	return d.x < r && d.y < r && dot(q, q) > r * r;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// `v` in six steps, their borders frayed by `dither` (-0.5 to 0.5), as pixel art is shaded.
float steps(float v, float dither) {
	return clamp(floor(v * 6.0 + 0.5 + dither * 0.8) / 6.0, 0.0, 1.0);
}

float seen(ivec2 c, ivec2 size) {
	return c.x >= 0 && c.y >= 0 && c.x < size.x && c.y < size.y ? texelFetch(explored, c, 0).a : 0.0;
}

vec3 sky(vec2 fine, float dither) {
	float n = noise(fine * 0.012) * 0.6 + noise(fine * 0.035 + 7.0) * 0.4;
	vec3 c = mix(SKY_DEEP, SKY_PALE, steps(smoothstep(0.35, 0.8, n), dither)) * mix(1.0, SKY_NIGHT, night);
	// Dust of small stars, thicker in some places.
	float dust = noise(fine * 0.03 + 90.0);
	if (hash(fine + 0.5) > 0.9975 - 0.006 * dust * dust) {
		c = mix(c, vec3(0.8, 0.85, 1.0), 0.25 + 0.55 * hash(fine + 9.0));
	}
	// A larger star in some squares, the largest a cross; none reaches out of its square.
	vec2 square = floor(fine / STARS);
	float big = hash(square + 5.0);
	vec2 at = floor((square + 0.15 + 0.7 * vec2(hash(square + 3.0), hash(square + 57.0))) * STARS);
	vec2 d = abs(fine - at);
	if (big > 0.45 && d.x + d.y < 0.5) {
		c = hash(square + 2.0) > 0.5 ? vec3(0.75, 0.86, 1.0) : vec3(0.97, 0.94, 0.8);
	} else if (big > 0.8 && min(d.x, d.y) < 0.5 && d.x + d.y < 2.5) {
		c = mix(c, vec3(0.9, 0.92, 0.95), 0.6);
	}
	return c;
}

// Frost over the sky, thick along the frame: `at` the pixel on the map, `edge` how far its sides are.
vec3 frosted(vec3 c, vec2 at, vec2 edge, float dither) {
	float ice = steps(1.0 - smoothstep(0.0, 60.0, min(edge.x, edge.y) + noise(at * 0.06) * 46.0 - 16.0), dither);
	vec2 q = vec2(at.x + at.y, at.x - at.y);
	float needles = min(step(0.72, noise(q * vec2(0.09, 0.5))) + step(0.72, noise(q * vec2(0.5, 0.09) + 7.0)), 1.0);
	float lies = clamp(snow_amount * 1.5, 0.0, 1.0);
	c = mix(c, vec3(0.72, 0.80, 0.88), 0.18 * lies);
	return mix(c, vec3(0.93, 0.97, 1.0), (ice * 0.55 + needles * ice * ice * 0.3) * lies);
}

// How far away what gave the sum `s` is, in map pixels (fragment()).
float far(float s) {
	return s > 0.0 ? max(-log(s) / 0.7, 0.0) : 100.0;
}

// What lies over the ground `past` map pixels past the ragged edge, on the land over 0, on the sky under it: its colour
// times its alpha, and the alpha.
vec4 over(float past, vec2 fine, vec2 at, vec2 edge) {
	float dither = hash(fine + 5.0) - 0.5;
	if (past < 0.0) {
		float near = clamp(1.0 + past / REACH_SKY, 0.0, 1.0);
		vec3 c = mix(sky(fine, dither), GLOW * mix(1.0, 0.7, night), near * near * GLOW_SKY);
		if (wide && snow_amount > 0.0) {
			c = mix(c, frosted(c, at, edge, dither), mix(1.0, 0.55, night));
		}
		return vec4(c, 1.0);
	}
	float glow = (1.0 - smoothstep(0.0, REACH_LAND, past)) * GLOW_LAND;
	if (!wide || night <= 0.0) {
		return vec4(GLOW * glow, glow);
	}
	vec2 d = (at - clip.zw * vec2(0.5, 0.52)) / (0.62 * max(clip.z, clip.w * 0.62));
	vec3 warm = mix(CANDLE_FAR, CANDLE_NEAR, steps(1.0 - smoothstep(0.15, 1.15, length(d)), dither));
	float dim = (1.0 - dot(warm, vec3(0.4, 0.4, 0.2))) * CANDLE * night;
	float a = 1.0 - (1.0 - glow) * (1.0 - dim);
	return vec4(mix(vec3(0.10, 0.06, 0.05), GLOW * warm, glow / max(a, 0.001)) * a, a);
}

void fragment() {
	vec2 upright = local;
	if (turn != 0.0) {
		vec2 d = local - pivot;
		upright = pivot + vec2(d.x * cos(turn) - d.y * sin(turn), d.x * sin(turn) + d.y * cos(turn));
	}
	vec2 at = floor(upright) - clip.xy;
	vec2 edge = min(at, clip.zw - 1.0 - at);
	if (at.x < 0.0 || at.y < 0.0 || edge.x < 0.0 || edge.y < 0.0 || outside(edge, radius)) {
		discard;
	}
	// The UI pixel and the map pixel here, from the corner of `explored`.
	vec2 here = floor(local) + start;
	vec2 px = floor((here + 0.5) / zoom) + 0.5;
	// How far the nearest land and the nearest sky round this chunk are, corners rounded (a smooth least); a chunk that
	// comes up counts as both, the land coming nearer and the sky going away, so the edges beside it move as it does.
	ivec2 size = textureSize(explored, 0);
	ivec2 mine = ivec2(floor(px / CHUNK));
	float up = seen(mine, size);
	float to_land = 0.0;
	float to_sky = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			if (i != 0 || j != 0) {
				ivec2 c = mine + ivec2(i, j);
				vec2 low = vec2(c) * CHUNK;
				float by = exp(-0.7 * length(max(max(low - px, px - low - CHUNK), 0.0)));
				float share = seen(c, size);
				to_land += share > 0.0 ? by * exp(-0.7 * AWAY * (1.0 - share)) : 0.0;
				to_sky += share < 1.0 ? by * exp(-0.7 * AWAY * share) : 0.0;
			}
		}
	}
	bool candle = wide && night > 0.0;
	if (up == 1.0 && to_sky == 0.0 && !candle) {
		discard;
	}
	// How far in the land's edge is moved here.
	vec2 world = mod(px + world_corner, WRAP);
	float rag = noise(world * 0.07) * 0.5 + noise(world * 0.19 + 23.0) * 0.32 + noise(world * 0.6 + 40.0) * 0.18;
	float bite = BITE + RAGGED * smoothstep(0.2, 0.8, rag);
	vec2 fine = mod(here + fine_corner, WRAP);
	// The picture of a chunk not explored and of one that is, mixed for one that comes up; colours times their alpha.
	vec4 c = vec4(0.0);
	if (up < 1.0) {
		c = over(-far(to_land) - bite, fine, at, edge) * (1.0 - up);
	}
	if (up > 0.0) {
		c += over(far(to_sky) - bite, fine, at, edge) * up;
	}
	COLOR = vec4(c.rgb / max(c.a, 0.001), c.a * shown);
}
