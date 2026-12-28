// What lies on the ground and warms it: the fires' warmth (heat_map), the biomes' tints
// (biome_map, biome_tint_of) and the footprints and wood chips (print_map). Split off
// common.gdshaderinc (REND-7) so a shader that draws none of it does not pay for its three
// samplers (MAX_SAMPLERS in tools/lint.py): include it after common.gdshaderinc.

// Warmth around fires, one texel per world unit: r = heat 0..1, g = height of the
// fire's unit / 64, b = the same heat of a fire burning under a roof (fire_warmth,
// Effects.heat_map).
global uniform sampler2D heat_map : filter_nearest;
// One texel per column like the roof map: r = the column's biome (an index of Biomes,
// 255 not known), g = how much of the snow of the heights lies on it (Chunk.frost: none
// in a desert's hills), see roof_map.gd.
global uniform sampler2D biome_map : filter_nearest;
// What each biome does to the colour of each material: texel (material, biome) holds
// the factor over 4, 0.25 none (see roof_map.gd, Biomes.tints), in the last layers of common's array (GroundShift.prepare).
vec4 biome_tint_of(int m, int b) {
	return texelFetch(land_layers, ivec3(m, b & 127, 64 + (b >> 7)), 0);
}

// heat_map where the ground's texel at `xz` begins, blended between its own texels.
vec4 heat_texel(vec2 xz) {
	vec2 q = floor(xz * TEXELS) / TEXELS - 0.5;
	ivec2 a = ivec2(floor(q));
	ivec2 last = ivec2(wrap_size) - 1;
	q = fract(q);
	return mix(mix(texelFetch(heat_map, a & last, 0), texelFetch(heat_map, (a + ivec2(1, 0)) & last, 0), q.x),
		mix(texelFetch(heat_map, (a + ivec2(0, 1)) & last, 0), texelFetch(heat_map, (a + 1) & last, 0), q.x), q.y);
}

// biome_map of the column `col` (whole cells x, z).
vec4 land_of(vec2 col) {
	return texelFetch(biome_map, ivec2(col) & ivec2(wrap_size / CELL) - 1, 0);
}

// Warmth of the nearest fire, 0 far away, up to 1 next to it, at a height `above` the fire's unit where heat_map holds `h`.
float heat_of(vec4 h, float above) {
	return h.r * step(abs(above - 0.5), 2.5);
}

// 1 where a fire's warmth `heat` melts snow and dries rain: a circle around it with a
// dithered rim (`jitter` is a per-texel random number).
float warm_rim(float heat, float jitter) {
	return step(0.45 + (jitter - 0.5) * 0.2, heat);
}

// 1 in the warm circle around a fire at p (warm_rim).
float warm_spot(vec3 p, float jitter) {
	vec4 h = heat_texel(p.xz);
	return warm_rim(heat_of(h, p.y - h.g * 64.0), jitter);
}

// Where the warmth of a fire under a roof comes through it (heat_map's b, Effects.heat_map): small bare spots,
// one to two and a half cells across, with ragged edges, as the spots the wind sweeps bare; more of them
// nearer the fire. One may lie in each square of ROOF_SPOT_GRID units, at a place of its own
// in it, if its middle is warm and its die says so. Measured as the picture
// shows the face (normal n) in the view the camera rests at nearest (rest_view), so a spot on
// a roof's slope is as round as on a flat top, not drawn twice as tall.
const float ROOF_SPOT_GRID = 1.5;

// How a fire warms the point p (texel `wt` of the ground) of a face with normal n: x is 1 in its warm circle (warm_rim),
// y tells of a roof (`on_roof`) over a fire: 0 no fire burns under it here, 1 one does, 2 and its warmth has thawed this
// texel.
vec2 fire_warmth(vec3 p, vec3 n, vec2 wt, bool on_roof) {
	float warm = 0.0;
	// The point itself (-1), then the middle of the spot of each square round it.
	for (int k = -1; k < 9; k++) {
		vec2 mid = p.xz;
		// Random numbers of a square: where its spot is (xy), whether it is there (z) and how wide; one of the texel.
		vec4 dice = vec4(0.0);
		float jit = 0.0;
		if (k >= 0) {
			vec2 q = floor(p.xz / ROOF_SPOT_GRID) + vec2(float(k % 3), float(k / 3)) - 1.0;
			for (int i = 0; i < 5; i++) {
				float r = hash12(i == 0 ? floor(p.xz * TEXELS) + 47.0 : q + (i < 3 ? 219.0 + 4.0 * float(i) : (i == 3 ? 211.0 : 229.0)));
				jit = i == 0 ? r - 0.5 : jit;
				dice = vec4(dice.yzw, r);
			}
			mid = (q + 0.2 + 0.6 * dice.xy) * ROOF_SPOT_GRID;
		}
		vec4 h = heat_texel(mid);
		float above = p.y - h.g * 64.0;
		if (k < 0) {
			float heat = heat_of(h, above);
			if (heat > 0.0) {
				warm = warm_rim(heat, hash12(wt + 41.0));
			}
			if (!on_roof) {
				return vec2(warm, 0.0);
			}
		}
		// How warm the roof over a fire burning under it is there: from 1 over the fire down to 0 a cell further out than
		// the circle of warm_rim on the ground (heat 0.45, and half a unit further is 1/6 less). 0 at the fire's own room
		// (under its unit + 1) and over 6 units above it.
		float warmth = above < 1.0 || above > 6.0 ? 0.0 : clamp((h.b - (0.45 - 1.0 / 6.0)) / (1.0 - (0.45 - 1.0 / 6.0)), 0.0, 1.0);
		if (k < 0) {
			if (warmth <= 0.0) {
				return vec2(warm, 0.0);
			}
		} else if (warmth > 0.0 && dice.z <= 0.3 + 0.5 * warmth) {
			vec2 up = rest_view.xy;
			// How far up the picture a step over the face goes: up the view, and up the face's rise.
			n = normalize(n);
			vec2 along = up + rest_view.z * (-n.xz / max(n.y, 0.3));
			// The shape: a wobble of the edge over about a cell, and a ragged texel or two.
			float wob = noise_at(p.xz / 1.3 + vec2(0.31, 0.77)) - 0.5;
			float r = (0.2 + 0.15 * dice.w) * (0.75 + 0.25 * warmth) + 0.25;
			vec2 d = p.xz - mid;
			if (length(vec2(dot(d, vec2(-up.y, up.x)), dot(d, along))) + wob * 0.25 + jit * 0.1 < r) {
				return vec2(warm, 2.0);
			}
		}
	}
	return vec2(warm, 1.0);
}

// The factor biome tints multiply material `mat` by at `xz` (white sand by a tropical
// sea, yellow grass in a savanna): the biome of the column, looked up a texel's random
// way up to most of a cell off, so the colours of two biomes are dithered into each
// other along their border instead of meeting in a straight line.
vec3 biome_tint(int mat, vec2 xz) {
	vec2 t = floor(xz * TEXELS);
	vec2 off = vec2(hash12(t + 3.7), hash12(t + 19.1)) - 0.5;
	vec2 col = floor(xz / CELL + off * 1.5);
	int b = int(land_of(col).r * 255.0 + 0.5);
	vec3 f = biome_tint_of(mat, b).rgb;
	// No tints given yet (a texture not set reads black): the colour as it is.
	return f.r + f.g + f.b > 0.0 ? f * 4.0 : vec3(1.0);
}

// Footprints (tracks.gd): a map of the ground round the player, a texel for each of the
// ground's, repeating every PRINT_MAP texels: r the kind of print (top 3 bits, 0 none)
// and its level modulo 32, g the clock's byte (print_now) when it was made, b 1 on the
// rim of snow pushed up round a print in snow: 1 its lit lip south of the print, 0.5 the
// soft blue line of its other sides (PRINT_RIM, Tracks.RIM_LIT and RIM_SHADE). The ground's
// shaders darken their colour by footprint() before the light and the fog, so a fog
// hides a print as it hides the ground. The kinds' colours and lives in seconds
// (Tracks.LIFE the same): snow, ice, dry and wet grass, dry and wet soil, a cave's dust.
// Prints in snow and on ice age on print_snow_now, which runs faster while snow falls.
// Wood chips round a stump and wherever an axe struck (Tracks.chips) are texels whose b
// is 1..5 sixteenths (PRINT_CHIP): 1 a texel of the patch left bare (the grass gone, the
// ground as it is), 2..5 a chip in one of CHIP_TONES; their g is the byte of
// print_chip_now, a clock of the game's days (Tracks.CHIP_STEPS a day), and they darken
// and fade out over CHIP_LIFE of its steps (two days).
// A print on a house's floor (Tracks.SHORT, SHORT_LIFE) has b PRINT_SHORT and lives
// PRINT_SHORT_LIFE seconds, whatever its kind.
const float PRINT_SHORT = 112.0;
const float PRINT_SHORT_LIFE = 2.5;
// A print in the sand of a beach the surf runs over (Tracks.WASH): its b is PRINT_WASH and
// PRINT_WASH_STEP more for each cell it lies up the sand from the waterline (the surf's
// `far`, WaterMesher.swash). Each wave that runs up over it after it was made washes
// PRINT_WASH_BITE of what is left of it away, over PRINT_WASH_TIME of a wave's time from
// when its front passed the print (print_washed), so a print fades a wave at a time.
const float PRINT_WASH = 160.0;
const float PRINT_WASH_STEP = 10.0;
const float PRINT_WASH_BITE = 0.6;
const float PRINT_WASH_TIME = 0.3;
// A print of a trail a hunter reads (Trails, Tracks.KEPT): its b is PRINT_KEPT on the floor of the hollow, one more on its
// far wall, which the sun in the south leaves in shade, two on the lit lip south of it, three on the soft line round the
// rest of it (in snow alone, as a person's print has). It keeps no clock: its g is how plain it is (0..1), the paler the
// farther back from the beast.
const float PRINT_KEPT = 97.0;
// Where someone came down out of a jump or a fall (Tracks.land, LandingMark): under the soles a print as any other; on a
// sole's far wall its b is PRINT_LAND, one more on the lit lip, two on the line round the bowl and under a clod, three
// on the bowl's floor. In snow the lip and the line are a rim's.
const float PRINT_LAND = 101.0;
global uniform sampler2D print_map : filter_nearest;
global uniform float print_now;
global uniform float print_snow_now;
global uniform float print_chip_now;
const float PRINT_MAP = 768.0;

const float CHIP_LIFE = 192.0;
// What chips darken to at the end of their life, times their fresh colour.
const vec3 CHIP_OLD = vec3(0.56, 0.54, 0.52);

// The print map's texel under `p` on the ground and its place in texels (xy), its level's
// distance from p (z), its kind (w); w 0 where there is none.
vec4 print_texel(vec3 p, out vec4 v) {
	vec2 t = floor((p.xz + 1.0 / (32.0 * TEXELS)) * TEXELS);
	v = texelFetch(print_map, ivec2(mod(t, PRINT_MAP)), 0);
	int r = int(round(v.r * 255.0));
	float d = mod(p.y / CELL - float(r & 31) + 16.0, 32.0) - 16.0;
	return vec4(t, d, float(r >> 5));
}

// The chip of a texel `v` of the map (print_texel) at `t`: 0 none, 1 a bare texel of a chips'
// patch, 2..5 a chip of CHIP_TONES, still alive; `age` its share of CHIP_LIFE.
int chip_of(vec4 v, vec2 t, out float age) {
	int b = int(round(v.b * 255.0 / 16.0));
	age = 0.0;
	if (b < 1 || b > 5) {
		return 0;
	}
	float steps = mod(print_chip_now - round(v.g * 255.0), 256.0);
	float left = clamp((CHIP_LIFE - steps) / (CHIP_LIFE * 0.4), 0.0, 1.0);
	age = clamp(steps / CHIP_LIFE, 0.0, 1.0);
	return left <= 0.0 || bayer4(t + 2.0) > left ? 0 : b;
}

// Whether a chips' patch lies on the ground at `p` (a tuft rooted there is gone: grass.gdshader).
bool chipped(vec3 p) {
	vec4 v;
	vec4 at = print_texel(p, v);
	float age;
	return at.w > 0.0 && abs(at.z) <= 0.6 && chip_of(v, at.xy, age) > 0;
}

// How much of a print in the surf's sand (PRINT_WASH) at world texel `t`, `age` seconds old
// (on print_now), the waves have left, 1 all .. 0 none: the waves of surf_wave that came
// since it was made and ran up past it (surf_peak), each taking PRINT_WASH_BITE of what was
// left as its front goes over it, the way water.gdshader draws them.
float print_washed(float b, vec2 t, float age) {
	float far = (b * 255.0 - PRINT_WASH) / PRINT_WASH_STEP;
	vec2 xz = t / TEXELS;
	vec2 place = surf_place(xz, game_time);
	float now = surf_sea.x + place.x;
	float made = now - age / surf_period();
	float base = place.y;
	float keep = 1.0;
	// A print lives at most 60 s, ten waves of the calm sea's: none older is looked at.
	for (int k = 0; k < 14; k++) {
		float w = floor(now) - float(k);
		if (w + 1.0 <= made || keep < 0.04) {
			break;
		}
		float peak = surf_peak(t, w, base, game_time);
		if (far < peak) {
			// When the front got here: its run up (surf_wave's `run`) reached `far`.
			float r = clamp((far - base) / max(peak - base, 0.01), 0.0, 1.0);
			float at = w + 0.25 * (1.0 - sqrt(1.0 - r));
			if (at >= made) {
				keep *= 1.0 - PRINT_WASH_BITE * clamp((now - at) / PRINT_WASH_TIME, 0.0, 1.0);
			}
		}
	}
	return keep;
}

// What the print of texel `v` (print_texel's `at`) multiplies the ground's colour by (1 where
// there is none): fading out by a dither over the last 40% of its life. Chips are not prints.
vec3 print_tint(vec4 v, vec4 at) {
	// Local, not global: Godot 4.5 leaks a global const array's initializer on each parse.
	const vec3 PRINT_TINT[8] = vec3[](vec3(1.0), vec3(0.62, 0.68, 0.84), vec3(0.78, 0.86, 0.9),
		vec3(0.72, 0.68, 0.58), vec3(0.6, 0.56, 0.5), vec3(0.7, 0.65, 0.58), vec3(0.58, 0.53, 0.48),
		vec3(0.66, 0.64, 0.62));
	const float PRINT_LIFE[8] = float[](0.0, 120.0, 90.0, 20.0, 40.0, 45.0, 45.0, 60.0);
	int kind = int(at.w);
	if (kind == 0 || (v.b > 0.0 && v.b * 255.0 < 96.0)) {
		return vec3(1.0);
	}
	float part = round(v.b * 255.0) - PRINT_KEPT;
	if (part >= 0.0 && part <= 3.0) {
		bool in_snow = kind <= 2;
		vec3 tone = part < 0.5 ? (in_snow ? vec3(0.7, 0.77, 0.92) : vec3(0.72, 0.68, 0.58))
			: part < 1.5 ? (in_snow ? vec3(0.54, 0.62, 0.82) : vec3(0.55, 0.51, 0.43))
			: part < 2.5 ? (in_snow ? vec3(1.14, 1.13, 1.1) : vec3(1.32, 1.28, 1.14))
			: vec3(0.82, 0.88, 0.98);
		return abs(at.z) > 0.6 ? vec3(1.0) : mix(vec3(1.0), tone, v.g);
	}
	bool short_print = abs(v.b * 255.0 - PRINT_SHORT) < 1.0;
	bool washed = kind >= 5 && kind <= 6 && v.b * 255.0 > PRINT_WASH - 0.5;
	float life = short_print ? PRINT_SHORT_LIFE : PRINT_LIFE[kind];
	float age = mod((kind <= 2 ? print_snow_now : print_now) - round(v.g * 255.0), 256.0);
	float left = clamp((life - age) / (life * 0.4), 0.0, 1.0);
	if (washed && left > 0.0) {
		left *= print_washed(v.b, at.xy, age);
	}
	if (abs(at.z) > 0.6 || left <= 0.0 || bayer4(at.xy) > left) {
		return vec3(1.0);
	}
	part += PRINT_KEPT - PRINT_LAND;
	if (part >= 0.0 && part <= 3.0) {
		bool in_snow = kind <= 2;
		return part < 0.5 ? (in_snow ? vec3(0.5, 0.57, 0.77) : vec3(0.58, 0.53, 0.46))
			: part < 1.5 ? vec3(1.18, 1.15, 1.06)
			: part < 2.5 ? vec3(0.74, 0.7, 0.63)
			: in_snow ? vec3(0.84, 0.895, 1.0) : vec3(0.88, 0.86, 0.82);
	}
	return v.b > 0.25 && !short_print && !washed ? (v.b > 0.75 ? vec3(1.14, 1.13, 1.1) : vec3(0.74, 0.82, 0.96)) : PRINT_TINT[kind];
}

// What a print at `p` on the ground multiplies the ground's colour by (print_tint).
vec3 footprint(vec3 p) {
	vec4 v;
	vec4 at = print_texel(p, v);
	return print_tint(v, at);
}

// The ground's colour `col` at `p` with what lies on it: a print darkens it (footprint), a
// wood chip stands in its place, fresh and pale, darker as it ages.
vec3 ground_print(vec3 col, vec3 p) {
	vec4 v;
	vec4 at = print_texel(p, v);
	if (at.w == 0.0 || abs(at.z) > 0.6) {
		return col;
	}
	float age;
	int chip = chip_of(v, at.xy, age);
	if (chip >= 2) {
		const vec3 CHIP_TONES[4] = vec3[](vec3(0.88, 0.76, 0.54), vec3(0.8, 0.66, 0.45), vec3(0.93, 0.84, 0.65),
			vec3(0.7, 0.56, 0.38));
		return CHIP_TONES[chip - 2] * mix(vec3(1.0), CHIP_OLD, age);
	}
	return col * print_tint(v, at);
}
