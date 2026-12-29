// Water: see-through over shallows and darker in the deep, foam that laps at the
// shore, drifting ripple lines and sparkles, rain rings, the sun's path at sunrise and
// sunset, ice in winter (footprints
// on the ice are tracks.gd's).
// UV2.x: foam bits for the half edges that touch land (2 per edge N, S, W, E: the
// west or north half, then the other), then for the diagonals of corners NW, NE, SE,
// SW filled with land, then for those of cut-off corners of the land beside, then
// the shape of each of those four corners' curves (2 bits each, see corner_distance;
// 3, a straight diagonal half a cell further toward the land, see the foam loop);
// UV2.y: depth of the water column in cells (half a world unit each); below 0 on the
// strips of foam along a bank rising from under the water to a level up or two
// (WaterMesher.bank_faces): -1 less how high over the water's surface the contour of
// the bank they start from lies, in cells, COLOR.g how far out from it, in cells.
// COLOR.r: depth of the water over the ground at the vertex, in cells / 8, blended
// across a top so the water darkens smoothly over a sloping bed; COLOR.g: on water
// lying over the slope of a shore, how far under the surface the ground is there in
// cells (foam where it comes up to it), 1 elsewhere; COLOR.b: 0.5 and over for water
// over a shore (ice does not lift it), plus how murky the water is times 0.45 (0 clear,
// 0.5 a swamp's, 1 a bog's), blended across the cells (ChunkMesher._kind).
// Waterfalls (WaterMesher.fall_faces): vertex alpha FALL_SHEET marks the sheet of water
// falling over a step of a river, whose UV2 is then the levels of its lip and its foot;
// FALL_FOAM the foam on the water where it lands (UV: cells along the fall from its step
// and across it; UV2.x where the patch ends along it, UV2.y which sides spill over open
// water, 1 left, 2 right); FALL_SPRAY the spray and mist over its foot, an upright quad
// turned to the camera (its corners at its root, UV their offsets in cells, UV2 its
// height in cells and a number of its own); SEA_ALPHA the sea's water
// (WorldData.SEA_WATER), the only water the plankton glows in, SURF_ALPHA the sea's
// water in its top level, where the surf is its shore's outline; SWASH_ALPHA the surf
// washing over the land level with the sea (WaterMesher.swash: COLOR.r is how far from
// the waterline, in cells + 0.5, / 8); DEEP_ALPHA the water over a bank a level up
// going on down under it (WaterMesher.DEEP_ALPHA, `kind` 3), which the bank does not
// roof.
shader_type spatial;
render_mode world_vertex_coords, blend_mix, cull_back, depth_draw_opaque;

#define FOG_WAYS
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"
#include "res://shaders/ice.gdshaderinc"
#include "res://shaders/trample.gdshaderinc"

uniform float ice_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 shallow SRGB = vec3(0.36, 0.62, 0.6);
uniform vec3 deep SRGB = vec3(0.13, 0.29, 0.42);
uniform vec3 foam_color SRGB = vec3(0.85, 0.93, 0.92);
// The murky water of a swamp, shallow and deep, and the murkier water of a bog.
uniform vec3 swamp_shallow SRGB = vec3(0.37, 0.43, 0.25);
uniform vec3 swamp_deep SRGB = vec3(0.2, 0.26, 0.16);
uniform vec3 bog_color SRGB = vec3(0.33, 0.31, 0.19);
uniform vec3 swamp_foam SRGB = vec3(0.62, 0.65, 0.5);
// The leaves of the duckweed, a tone each.
uniform vec3 weed_dark SRGB = vec3(0.29, 0.38, 0.19);
uniform vec3 weed_green SRGB = vec3(0.41, 0.5, 0.24);
uniform vec3 weed_light SRGB = vec3(0.5, 0.58, 0.31);
// How bright the foam is without clear sun (overcast, rain, dusk, night), of its colour in it.
const float FOAM_DULL = 0.72;
// 0 by day, up to 1 on the rare warm nights it glows (sky.gd glowing_night): how much the
// surf and a swimmer's wake glow blue where the plankton is (bays of it, by a slow noise).
global uniform float sea_glow;
// The way the player swam (WaterEffects): points left behind, newest first (x, y along
// the ground, z how bright the plankton still glows there, 0..1, w the water's height);
// the wake glows along the path from the player through them and fades where it is old.
uniform vec4 wake_trail[8];
uniform float wake_now = 0.0;
// The ways the bows of the boats and rafts going nearest the player went (WaterEffects
// boat_wakes, Boats): two of 8 points each, newest (the bow now) first, x, y along the
// ground, z how strong the wake there still is (0..1), w the water's height (-1000 past
// the last). Waves spread from each bow in a wedge along it (boat_waves).
uniform vec4 boat_wake[16];
const vec3 PLANKTON = vec3(0.2, 0.62, 1.0);
// The sun's path on the water while the sun is low (AirEffects): xy the way to the sun
// along the ground, z how strong (0 none), w how steeply the light comes down (rise per
// unit along the ground); glints thick on a band from the player towards it, widening
// as it goes, in sun_path_color, only where the light reaches the water (sun_reaches).
uniform vec4 sun_path = vec4(0.0);
uniform vec3 sun_path_color SRGB = vec3(1.0, 0.8, 0.5);
// Fires, torches and lamps glittering on the water (WaterEffects): each x, z, height and
// how strongly (0 none), and the colour it shines in (FIRE_GLINT in a loop over them by
// `i`); the glitter runs from under the light towards the viewer (glint_toward, along the
// ground), flickering.
uniform vec4 fire_glints[4];
uniform vec3 fire_glint_colors[4];
uniform vec2 glint_toward = vec2(0.0, 1.0);
#define FIRE_GLINT fire_glint_colors[i]

// The waves the wind raises on open water (WaterEffects._waves): x the way they ran
// before, y the way they run now (one of 8, 0 to the east, 2 to the south), z how far
// they have turned from the one to the other (0..1, dithered texel by texel), w 0 when
// they are hidden. The ways are fixed so the crests never swing round the world's
// origin as the wind turns; how rough they are: wind_rough.
uniform vec4 waves = vec4(0.0, 0.0, 1.0, 1.0);
// How a wave comes and goes (the user 2026-12-23: none goes out at once). The bows of the
// crests: the share of them growing or going down at a time, how far each swells and sinks
// by itself while the wind holds and how fast (radians a second), and the share of its
// length one loses going down. The whitecaps: the seconds one takes to break and fizz away,
// and how slowly they thin out as the water calms (of the chance of one, `caps`).
const float BOW_SOFT = 0.4;
const float BOW_SWELL = 0.35;
const float BOW_PACE = 0.4;
const float BOW_SHORT = 0.6;
const float CAP_LIFE = 4.0;
const float CAP_SOFT = 0.1;

// Steam lying on open water in a frost (WaterEffects._steam): how thick, 0 none .. 1 a
// hard frost's sea smoke. Wisps of it drift downwind (the waves' way) over the open water
// and the holes in the ice, none on the ice itself (steam_wisps).
uniform float steam_haze = 0.0;
const vec3 STEAM_COLOR = vec3(0.9, 0.93, 0.97);

// Half the width of a fall's spray and how far its foam spills to each side, in cells
// (MeshFaces.SPRAY_HALF, WaterMesher.FOAM_SIDE).
const float SPRAY_HALF = 0.75;
const float FOAM_SIDE = 0.5;
// How far back over the upper water a fall's tongue runs from its lip, in cells
// (WaterMesher.FALL_TONGUE).
const float FALL_TONGUE = 1.5;
// How far under the water's surface the strips of foam along a bank lie (see the top):
// drawn over the water all the same, which writes no depth, but under any land, also land
// flush with it (a hair over the surface, they ran across that land).
const float BANK_SINK = 0.004;
// The stretches of a crest that hold one whitecap or none, in texels (3.25 cells).
const float CAP_RUN = 26.0;
// Steps of the depth's shading, and the 4x4 ordered dither between them.
const float DEPTH_STEPS = 6.0;
int bayer16(int i) {
	// Local, not global: Godot 4.5 leaks a global const array's initializer on each parse.
	const int BAYER[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return BAYER[i];
}

varying vec3 world_pos;
varying vec3 world_normal;
// Phone GPUs have few varyings (MAX_VARYINGS in tools/lint.py: the water stayed grey on
// Android with one more), and each takes a slot however small, so the water's own share
// a few vec4s, named by the defines below (REND-106).
// What changes across a face: depth over the ground and of the ground of a shore, in cells
// (see COLOR above); murk; 1 on the sea's water, blended to 0 on other water (see SEA_ALPHA
// above).
varying vec4 water_here;
#define depth_here water_here.x
#define shore_under water_here.y
#define murk_here water_here.z
#define sea_here water_here.w
// What holds for a whole face: its UV2 (data); 2 on a waterfall's sheet, 3 on its spray, 1
// on the foam where it lands, 0 elsewhere (falls); 1 on the surf's sheet (SWASH_ALPHA
// above), 2 on the sea's water where the surf runs on over the shore (MeshFaces.SURF_ALPHA:
// it draws no foam along the shore, the surf's front is its outline), 0 elsewhere (swash).
varying flat vec4 water_face;
#define data water_face.xy
#define falls water_face.z
#define swash water_face.w
varying flat int kind;
const int HOT_FACE = 8;
// From fragment() to light(): the clouds' shade, and 1 under the open sky, where nothing
// casts a shadow on the surface (see light()).
varying vec2 water_sky;
#define clouds water_sky.x
#define open_sky water_sky.y
// How much brighter a torch or a fire lights this than sea_bright left its colour (sea_undo).
varying vec3 lamp_gain;

// Ice: clear blue-green over the shallows and darker over the deep, milky frost
// patches, straight white cracks and glints that do not move, and a dusting of snow
// in the hollows of the patch noise while snow lies. Clear ice (ice_clear: its patches,
// thawed round a fire) is the ice a little darker, the fish under it seen whole, no frost or snow on it, a
// few white bubbles in it; the crust over a hole is thin and grey, its rim broken white
// (`hole` of ice_hole).
vec3 ice_color(vec2 tex, float depth, bool side, float clear, float hole, float thin) {
	vec2 xz = tex / TEXELS;
	// The white of the cracks fades by night: at night they stood out bright on the dark
	// ice (the user 2026-12-04). By the sky's ambient light: day 1, night 0 (Sky).
	float day = smoothstep(0.1, 0.22, ambient_light.b);
	vec3 crack_c = vec3(0.8, 0.88, 0.93);
	vec3 c = mix(vec3(0.46, 0.64, 0.72), vec3(0.28, 0.43, 0.58), depth);
	if (side) {
		return c * 0.85;
	}
	if (thin > 0.0 && hole <= 0.1) {
		// Thin ice by the freezing's edge (WorldCells.thin_ice): the dark water showing
		// through, no frost or snow, and a web of white cracks, denser towards the edge.
		c = mix(c, vec3(0.14, 0.23, 0.32), 0.55 + 0.35 * thin);
		// Long cracks along the contours of two slow noises, a texel wide; the second set
		// only nearer the edge.
		float a = noise_at(xz / 4.5 + 0.41);
		float b = noise_at(xz / 2.6 + 0.13);
		float web = step(abs(a - 0.5), 0.018) + step(abs(b - 0.47), 0.014) * step(0.4, thin);
		c = mix(c, crack_c, clamp(web, 0.0, 1.0) * (0.7 + 0.3 * thin) * mix(0.3, 1.0, day));
		return c;
	}
	if (hole > 0.4) {
		// The crust over a hole: thin, grey, a few bubbles.
		return mix(vec3(0.36, 0.48, 0.56), vec3(0.62, 0.7, 0.74), step(0.97, hash12(tex + 5.0)));
	}
	if (hole > 0.1) {
		// The rim of broken ice round a hole.
		return mix(vec3(0.82, 0.9, 0.94), vec3(0.6, 0.72, 0.8), step(0.6, hash12(tex + 9.0)));
	}
	if (clear > 0.5) {
		// Nearly the ice's own colour, a little darker: no frost or snow on it.
		c *= vec3(0.88, 0.91, 0.94);
		return mix(c, vec3(0.7, 0.8, 0.86), step(0.99, hash12(tex + 23.0)));
	}
	float frost = ground_patch(xz, 17.0);
	c = frost > 0.6 ? mix(c, vec3(0.68, 0.78, 0.84), 0.55) : (frost < 0.36 ? c * vec3(0.92, 0.96, 1.0) : c);
	// Cracks: thin bands of two still noises, on a texel grid.
	float n = noise_at(xz / 5.0 + 0.3);
	float n2 = noise_at(xz / 3.0 + 0.7);
	float crack = step(abs(n - 0.5), 0.008) + step(abs(n2 - 0.52), 0.006) * step(0.55, frost);
	c = mix(c, crack_c, clamp(crack, 0.0, 1.0) * 0.85 * mix(0.5, 1.0, day));
	float h = hash12(tex + 61.0);
	if (h > 0.994) {
		c = vec3(0.95, 0.98, 1.0);
	}
	if (ground_patch(xz, 9.0) + (h - 0.5) * 0.08 < snow_amount * 0.4 - 0.1) {
		c = mix(c, vec3(0.73, 0.76, 0.82), 0.9);
	}
	return c;
}

// A frozen waterfall's sheet (the user 2026-12-04: not a flat plane of one colour): the
// fall caught as it ran, in still columns a texel or two wide of clear blue ice, paler
// and darker by turns, long white streaks of frozen foam down some, frozen ripples across
// them, a frosted lip with icicles hanging from it and a white swollen foot. `p` the world
// position, `lip` and `foot` the levels of the fall's lip and foot (UV2 of its sheet).
vec3 frozen_fall(vec3 p, vec3 n, float lip, float foot) {
	vec3 across = abs(n.x) > abs(n.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	float tx = floor(dot(p, across) * TEXELS);
	float ty = floor(p.y * TEXELS);
	// Columns: a slow noise across the fall with a texel's jitter.
	float band = noise_at(vec2(tx / 11.0 + 0.37, 0.21)) + (hash12(vec2(tx, 5.0)) - 0.5) * 0.25;
	vec3 c = band > 0.58 ? vec3(0.62, 0.78, 0.86) : (band < 0.42 ? vec3(0.3, 0.47, 0.6) : vec3(0.45, 0.63, 0.74));
	// Frozen ripples: a lighter row now and then, at its own height in each column.
	float row = fract((ty + floor(hash12(vec2(tx, 17.0)) * 9.0)) / 9.0);
	if (row < 0.12) {
		c = c * 1.12 + 0.03;
	}
	// Streaks of frozen foam down some columns, broken into long runs.
	if (hash12(vec2(tx, floor((ty + hash12(vec2(tx, 2.0)) * 20.0) / 14.0))) > 0.86) {
		c = mix(c, vec3(0.82, 0.9, 0.95), 0.7);
	}
	// Dark gaps between the columns where the ice is clear and deep.
	if (hash12(vec2(tx, 31.0)) > 0.92) {
		c *= 0.78;
	}
	// The lip frosted white, icicles hanging from it to their own lengths.
	float below_lip = (lip * CELL - p.y) * TEXELS;
	float icicle = 1.0 + floor(hash12(vec2(tx, 41.0)) * hash12(vec2(floor(tx / 2.0), 43.0)) * 7.0);
	if (below_lip < 2.0) {
		c = vec3(0.86, 0.92, 0.96);
	} else if (below_lip < 2.0 + icicle) {
		c = mix(c, vec3(0.78, 0.88, 0.94), 0.75);
	}
	// The foot swollen white with the ice that built up where the water landed.
	float above_foot = (p.y - foot * CELL) * TEXELS;
	if (above_foot < 2.0 + floor(hash12(vec2(floor(tx / 3.0), 47.0)) * 3.0)) {
		c = mix(c, vec3(0.8, 0.87, 0.92), 0.8);
	}
	return c;
}

// While the water freezes (ice_amount under ICE_WHOLE): the ice creeps out from the
// shore over the shallows towards the deep and comes in patches on deeper water, as
// WorldCells.ice_margin decides per column for walking on it (keep the two alike; the
// constants are its ICE_*). Here it is per texel, from the depth at the vertices and with
// a ragged edge, so a column's middle is ice where it holds a walker and its edge wanders
// a few texels about.
const float ICE_WHOLE = 0.8;
const float ICE_REACH = 9.0;
const vec2 ICE_SPOTS = vec2(1.3, 4.0);
const vec2 ICE_LATTICE = vec2(10.0, 4.0);
const float ICE_RAG = 2.5;
float ice_hash(int x, int z) {
	uint h = (uint(x) * 1597334677u) ^ (uint(z) * 1640531513u);
	h ^= h >> 16u;
	h *= 1103515245u;
	h ^= h >> 15u;
	return float(h & 1023u) / 1023.0;
}
float ice_value_noise(vec2 q, int salt) {
	vec2 i = floor(q);
	vec2 f = q - i;
	f = f * f * (3.0 - 2.0 * f);
	int ix = int(i.x) + salt;
	int iz = int(i.y);
	float a = mix(ice_hash(ix, iz), ice_hash(ix + 1, iz), f.x);
	float b = mix(ice_hash(ix, iz + 1), ice_hash(ix + 1, iz + 1), f.x);
	return mix(a, b, f.y);
}
// How far into the ice the texel is (ice_margin's value with the ragged edge): over 0 is
// ice, under ICE_THIN of it thin ice (WorldCells.ICE_THIN, thin_ice). Large when all is ice.
const float ICE_THIN = 1.2;
float ice_here(vec2 tex, vec2 xz, float depth_cells) {
	float t = ice_amount / ICE_WHOLE;
	if (t >= 1.0) {
		return 100.0;
	}
	vec2 p = xz / CELL;
	float n = 0.65 * ice_value_noise(p / ICE_LATTICE.x, 0) + 0.35 * ice_value_noise(p / ICE_LATTICE.y, 7919);
	float shore = t * ICE_REACH - depth_cells + (ice_value_noise(p / 3.0, 3571) - 0.5) * ICE_RAG;
	float spot = (n - 1.0 + t * ICE_SPOTS.x) * ICE_SPOTS.y;
	// The ragged edge: a small noise of a cell or two and a dither of single texels.
	float rag = (noise_at(xz / 1.3 + 0.17) - 0.5) * 0.8 + (hash12(tex + 71.0) - 0.5) * 0.08;
	rag *= 0.6;
	return max(shore, spot) + rag;
}

// Murky water, `murk` from 0.5 (a swamp's) to 1 (a bog's): green-brown, darker in
// the deep; a bog's in patches of scum and darker mud and a few bubbles.
vec3 murky_color(vec2 tex, float depth, float murk) {
	vec3 c = mix(swamp_shallow, swamp_deep, depth);
	float b = clamp(murk * 2.0 - 1.0, 0.0, 1.0);
	if (b > 0.0) {
		float p = ground_patch(tex / TEXELS, 23.0);
		vec3 m = p > 0.62 ? mix(bog_color, swamp_shallow, 0.5) : (p < 0.3 ? bog_color * 0.85 : bog_color);
		if (hash12(tex + 13.0) > 0.988) {
			m = swamp_foam;
		}
		c = mix(c, m, b);
	}
	return c;
}

// Duckweed: pale round leaves a texel each, lying together in rafts with ragged edges and single ones strewn round them,
// on the pools of swamps and, thinner, of bogs alone (`murk`: 0.5 a swamp's, 1 a bog's). How much of it grows is by chance
// for each stretch of water (none on many), it comes with the trees' leaves in spring and thins out in autumn. A raft lies a
// texel to and fro, each at its own time, as the water lilies do, and parts before a swimmer or a boat (Trample.part). 0 no
// leaf at world texel `tex` of water with its top at `y`, else its tone, 1 dark to 3 light.
const float WEED_WINTER = 0.55;
int duckweed(vec2 tex, float murk, float y) {
	float season = clamp((leaf_amount - WEED_WINTER) / (1.0 - WEED_WINTER), 0.0, 1.0);
	float much = smoothstep(0.42, 0.72, ground_patch(tex / TEXELS / 2.2, 61.0));
	float grown = season * much * (murk < 0.5 ? murk * 2.0 : mix(1.0, 0.6, murk * 2.0 - 1.0));
	if (grown <= 0.02) {
		return 0;
	}
	vec2 at = tex;
	float own = floor(noise_at(tex / TEXELS / 13.0 + 0.43) * 5.0) / 5.0;
	at.x += round(sin(game_time * 0.35 + own * 31.4) * 0.7);
	at.y += round(sin(game_time * 0.23 + own * 57.1) * 0.6);
	float big = noise_at(at / TEXELS / 5.3 + 0.21);
	float fine = noise_at(at / TEXELS / 1.4 + 0.67);
	float own_leaf = hash12(at + 7.0);
	float over = big * 0.7 + fine * 0.3 + (own_leaf - 0.5) * 0.05 - mix(0.74, 0.46, grown);
	// Pushed apart, the raft opens over the path, its rim ragged, and closes as the stamps age.
	over -= length(trodden(vec3(tex.x + 0.5, y * TEXELS, tex.y + 0.5) / TEXELS, true).xy) * 0.6;
	if (over < 0.0) {
		// Single leaves off the raft's edge.
		return over > -0.08 && own_leaf > 0.94 ? 2 : 0;
	}
	// Darker along its rim, light leaves here and there.
	float tone = hash12(at + 29.0);
	return over < 0.022 || tone < 0.16 ? 1 : (tone > 0.8 ? 3 : 2);
}

// The wind on open water at world texel `tex`, `rough` 0..1 (wind_rough), `sea` true on
// the sea, `bayer` the texel's dither. A breeze ruffles patches of it into fine ripples,
// short lines across the wind sweeping along with the gusts (`ripple`); a stronger wind
// raises rows of waves across it running with the wind, each crest broken into short
// bows of a texel or two of light, their middles ahead of their ends, with a darker
// trough behind, more of them the stronger it blows (`lit`, `dark`); a gale breaks
// stretches of the crests two or three cells long white now and then, the foam left
// behind each cap fizzing away (`cap`); a storm draws short dashes of foam along the wind
// (`streak`). Longer, faster waves on the sea than on a lake. The bows, the caps and the
// streaks go with the waves. None of them comes or goes at once: `ripple`, `lit` and `dark`
// are 0..1, the caps and the streaks thin out texel by texel.
void wind_waves(vec2 tex, float rough, bool sea, float bayer, out float ripple, out float lit, out float dark, out float cap, out float streak) {
	float way = bayer < waves.z ? waves.y : waves.x;
	vec2 d = round(vec2(cos(way * PI / 4.0), sin(way * PI / 4.0)));
	float dl = length(d);
	// Texels along the wind and across it.
	float u = dot(tex, d) / dl;
	float v = dot(tex, vec2(-d.y, d.x)) / dl;
	float len = sea ? 16.0 : 10.0;
	float speed = sea ? 12.0 : 8.0;
	// Ripples: patches of the gusts' noise sweeping downwind, fading out at their edges,
	// lines a texel thin and a few long in them.
	float paw = noise_at(tex / TEXELS / 8.0 - d / dl * game_time * 0.12) + 0.35 * rough;
	float ruffled = smoothstep(0.57, 0.69, paw) * min(rough * 5.0, 1.0);
	float ru = u - game_time * speed * 0.5;
	ripple = ruffled * step(mod(ru, 2.0), 1.0) * step(0.78, hash12(vec2(floor(v / 3.0), floor(ru / 2.0))));
	// The rows of waves, bent a little along their length by a slow noise.
	float bend = noise_at(vec2(v / 400.0, u / 800.0) + 0.31);
	float ph = (u - game_time * speed) / len + bend * 1.5;
	float k = floor(ph);
	float f = fract(ph) * len;
	// Each crest cut into stretches of `run` texels, shifted row by row; a stretch holds
	// one bow or none, more of them the stronger the wind. A bow grows out from its middle
	// and brightens, and goes down the same way back (`on`, its share of light): as the
	// water gets rough and calms, each in its turn, and slowly to and fro by itself. `n` is
	// 1 at a bow's middle and 0 at its ends, which lie `back` texels behind it.
	float run = sea ? 10.0 : 7.0;
	float sv = v / run + k * 0.37;
	float which = hash12(vec2(floor(sv), k));
	float on = clamp((1.0 - which / min(rough * 1.22, 0.87) - BOW_SWELL * sin(game_time * BOW_PACE + which * 97.0)) / BOW_SOFT, 0.0, 1.0);
	float t = fract(sv) / mix(0.55, 0.9, hash12(vec2(floor(sv), k + 0.5)));
	on *= step(abs(2.0 * t - 1.0), 1.0 - BOW_SHORT * (1.0 - on)) * smoothstep(0.0, 0.1, rough);
	float n = 1.0 - (2.0 * t - 1.0) * (2.0 * t - 1.0);
	float back = floor((1.0 - n) * (sea ? 2.5 : 1.5) + 0.5);
	// A texel thick, with a second one in the middle of a bow as the wind gets stronger.
	float second = step(0.5, n) * smoothstep(0.2, 0.5, rough);
	lit = on * step(f, len - back) * max(step(len - 1.0 - back, f), step(len - 2.0 - back, f) * second);
	float trough = len * 0.4 - back;
	dark = on * step(trough, f) * step(f, trough + 1.0 + rough);
	// The whitecaps (user 2026-11-20: 2 to 3 cells wide, a little rarer): stretches of
	// `CAP_RUN` texels along a crest, a few of them holding a cap two thirds to all of it
	// long, a bow white along the crest's front, three texels thick in its middle and one
	// at its ends, with foam fizzing behind it. Each breaks fast on a clock of its own and
	// thins away to nothing over CAP_LIFE; whether the next one breaks there is its own chance
	// (`which_cap`). `left` is how much of it is there.
	float caps = clamp((rough - (sea ? 0.42 : 0.62)) * 2.5, 0.0, 1.0) * 0.36;
	cap = 0.0;
	if (caps > 0.0) {
		float cv = v / CAP_RUN + k * 0.61;
		float turn = game_time / CAP_LIFE + hash12(vec2(floor(cv), k + 3.7)) * 13.0;
		float life = fract(turn);
		float which_cap = hash12(vec2(floor(cv) + floor(turn) * 17.0, k + 5.3));
		float left = clamp((caps - which_cap) / CAP_SOFT, 0.0, 1.0) * smoothstep(0.0, 0.07, life) * (1.0 - life * life);
		float ct = fract(cv) / mix(0.62, 0.92, hash12(vec2(floor(cv), k + 9.1)));
		if (left > 0.0 && ct <= 1.0) {
			float cn = 1.0 - (2.0 * ct - 1.0) * (2.0 * ct - 1.0);
			float cback = floor((1.0 - cn) * (sea ? 3.0 : 2.0) + 0.5);
			float thick = 1.0 + step(0.3, cn) + step(0.75, cn);
			float fizz = hash12(tex + k * 7.0);
			float lip = len - cback;
			float edge = step(lip - thick, f) * step(f, lip);
			float behind = step(lip - thick - 1.0 - 4.0 * cn, f) * step(f, lip - thick);
			cap = edge * step(fizz, (0.6 + 1.3 * cn) * left) + behind * step(fizz, 0.4 * cn * left);
		}
	}
	// Foam blown into streaks along the wind in a storm: short broken dashes of a noise
	// stretched far downwind, running with the waves.
	streak = 0.0;
	float storm = clamp((rough - 0.85) * 6.67, 0.0, 1.0);
	if (storm > 0.0) {
		float su = u - game_time * speed;
		float sn = noise_at(vec2(v / 70.0, su / 1400.0) + 0.7);
		float dash = step(fract(su / 40.0 + hash12(vec2(floor(v / 6.0), 5.3))), 0.3);
		streak = step(abs(sn - 0.5), 0.006) * dash * step(hash12(vec2(floor(v), floor(su / 3.0))), 0.65 * storm);
	}
}

// The waves a boat or a raft leaves (user 2026-11-30: in a wedge from the bow, drawn like
// the wind's waves; 2026-12-20: soft, short and fading, no long bright lines), at world
// texel `tex` on water at height `y`: x the crests' light, y the troughs' dark behind
// them, z the churned water right behind it. Measured from the way the bow went
// (boat_wake): `s` how far back along it, `d` how far to its side. The wedge's arms open
// at WAKE_SPREAD a unit back; along each arm short feathers of crest (the diverging
// waves) slant inward at WAKE_SLANT to the way over WAKE_BAND inside it, WAKE_LEN apart,
// some left out and each fainter inward, and faint arcs bow across the way between the
// arms close behind (the transverse waves). All go with the bow, fade as the way ages and
// are gone WAKE_FAR back, dithered away rather than cut.
const float WAKE_SPREAD = 0.36;
const float WAKE_BAND = 0.45;
const float WAKE_LEN = 0.19;
const float WAKE_ACROSS = 0.42;
const float WAKE_SLANT = 0.95;
const float WAKE_CHURN = 0.16;
const float WAKE_FAR = 4.8;

// How much of the steam lying on the water covers texel `tex`, 0..1 in dithered steps:
// a slow noise stretched along the waves' way (one of 8, see wind_waves) drifting
// downwind, its banks thicker and wider the harder the frost (steam_haze).
float steam_wisps(vec2 tex, float bayer) {
	float way = bayer < waves.z ? waves.y : waves.x;
	vec2 d = round(vec2(cos(way * PI / 4.0), sin(way * PI / 4.0)));
	d /= length(d);
	float u = dot(tex, d) - game_time * 3.0;
	float v = dot(tex, vec2(-d.y, d.x));
	float a = noise_at(vec2(u / 220.0, v / 36.0));
	float b = noise_at(vec2((u - game_time * 2.0) / 70.0, v / 14.0) + 0.43);
	float n = a * 0.75 + b * 0.25;
	float k = smoothstep(0.56 - 0.12 * steam_haze, 0.78 - 0.1 * steam_haze, n);
	return floor(k * 2.0 + bayer * 0.99) / 2.0 * (0.18 + 0.2 * steam_haze);
}

vec3 boat_waves(vec2 tex, float y) {
	vec2 q = (tex + 0.5) / TEXELS;
	vec3 out_w = vec3(0.0);
	for (int v = 0; v < 2; v++) {
		int b0 = v * 8;
		if (boat_wake[b0].w < -999.0 || abs(y - boat_wake[b0].w) > 0.8) {
			continue;
		}
		float run = 0.0;
		for (int i = 0; i < 7; i++) {
			vec4 a = boat_wake[b0 + i];
			vec4 b = boat_wake[b0 + i + 1];
			if (b.w < -999.0) {
				break;
			}
			vec2 ab = b.xy - a.xy;
			float len = length(ab);
			if (len < 0.001) {
				continue;
			}
			vec2 dir = ab / len;
			vec2 off = q - a.xy;
			float t = dot(off, dir);
			// The last stretch also takes what lies a little past its end.
			if (t >= 0.0 && (t < len || (i == 6 || boat_wake[min(b0 + i + 2, 15)].w < -999.0) && t < len + 0.3)) {
				float s = run + t;
				float d = abs(dir.x * off.y - dir.y * off.x);
				float k = mix(a.z, b.z, clamp(t / len, 0.0, 1.0));
				float arm = WAKE_SPREAD * s;
				float inside = arm - d;
				if (k > 0.0 && inside > -0.5 / TEXELS && d < arm + 0.1) {
					float fade = k * (1.0 - smoothstep(1.4, WAKE_FAR, s)) * smoothstep(0.0, 0.35, s);
					float grain = hash12(tex + float(v) * 31.0);
					// The diverging waves: a feather of crest per WAKE_LEN, brightest at the arm.
					if (inside < WAKE_BAND) {
						float ph = (d * cos(WAKE_SLANT) - s * sin(WAKE_SLANT)) / WAKE_LEN;
						float f = fract(ph) * WAKE_LEN * TEXELS;
						float keep = step(0.15, hash12(vec2(floor(ph), float(v) * 7.0 + step(0.0, dir.x * off.y - dir.y * off.x))));
						float edge = 1.0 - smoothstep(0.0, WAKE_BAND, inside) * 0.9;
						float w = min(fade * edge * keep * 2.0, 1.0);
						float on = step(grain, w * 1.4);
						out_w.x = max(out_w.x, on * step(f, 1.0) * w);
						out_w.y = max(out_w.y, on * step(1.0, f) * step(f, 2.0) * w * 0.7);
					}
					// The transverse waves: faint arcs across the way, bowing forward at the sides.
					float across = (s + 1.4 * d * d) / WAKE_ACROSS;
					float g = fract(across) * WAKE_ACROSS * TEXELS;
					float tw = fade * 0.8 * (1.0 - smoothstep(0.3, 0.75, d / max(arm, 0.001)))
						* smoothstep(0.5, 0.8, s) * (1.0 - smoothstep(1.4, 2.4, s));
					float ton = step(grain, tw * 1.6);
					out_w.x = max(out_w.x, ton * step(g, 1.0) * tw);
					out_w.y = max(out_w.y, ton * step(1.0, g) * step(g, 2.0) * tw * 0.7);
					// Churned water close behind: pale texels fizzing on a narrow strip, thinning out.
					float churn = fade * (1.0 - smoothstep(0.4, 1.4, s)) * (1.0 - smoothstep(0.0, WAKE_CHURN, d)) * step(0.45, s);
					out_w.z = max(out_w.z, churn * step(1.0 - 0.3 * churn, hash12(tex + floor(game_time * 8.0) * 13.0)));
				}
			}
			run += len;
		}
	}
	return out_w;
}

// Where the point is in the picture, for the dither of the light rings (light_texel).
varying vec2 light_xz;

// The colour of the water at xz as a factor of its own: its biome's tint, its body's
// (the sea, a river, a lake) and the slow shading of the place, kept a texel per few
// columns in ground_low's g, b, a by RoofMap and filtered between them, so two waters
// run into each other over a few cells. Looked up from the pixel's texel nudged a random
// way by up to half a cell, so the blend keeps to the pixel grid and is dithered a little.
vec3 water_tint(vec2 xz) {
	vec2 t = floor(xz * TEXELS);
	vec2 off = vec2(hash12(t + 5.3), hash12(t + 11.7)) - 0.5;
	vec3 f = low_land((t + 0.5) / TEXELS + off * CELL).gba;
	// Nothing filled there yet (a texture not set reads black): the colour as it is.
	return f.r + f.g + f.b > 0.0 ? f * 2.0 : vec3(1.0);
}

void vertex() {
	// Ice lies where the water stood, so it is never above the shore it is walked on
	// from (see WorldData.ice_top).
	// 3 over a bank a level up going on down under the water (DEEP_ALPHA, see the top).
	kind = COLOR.b > 0.48 ? (COLOR.a > 0.97 && COLOR.a < 0.99 ? 3 : 2) : 0;
	murk_here = (COLOR.b - (kind >= 2 ? 0.5 : 0.0)) / 0.45;
	// A hot spring's water (WaterMesher.HOT_KIND): clear, and no ice on it. The flag goes with `kind`, HOT_FACE more.
	if (murk_here > 1.02) {
		murk_here = 0.0;
		kind += HOT_FACE;
	}
	world_pos = VERTEX;
	vec3 place = VERTEX;
	world_normal = NORMAL;
	data = UV2;
	falls = COLOR.a < 0.15 ? 2.0 : (COLOR.a < 0.4 ? 3.0 : (COLOR.a < 0.6 ? 1.0 : 0.0));
	swash = COLOR.a > 0.6 && COLOR.a < 0.75 ? 1.0 : (COLOR.a > 0.875 && COLOR.a < 0.95 ? 2.0 : 0.0);
	sea_here = COLOR.a > 0.6 && COLOR.a < 0.95 ? 1.0 : 0.0;
	depth_here = COLOR.r * 8.0;
	shore_under = COLOR.g;
	if (falls < 0.5 && UV2.y < 0.0) {
		// A strip of foam along a bank (WaterMesher.bank_faces): from where the contour of
		// the bank it starts from is drawn, down the view to the water's surface, so the
		// land in front hides it but where it shows past the land's edge.
		float over = (-UV2.y - 1.0) * CELL;
		VERTEX.xz += view_up * (view_slope * over / view_squash);
		VERTEX.y -= over + BANK_SINK;
		world_pos = VERTEX;
	}
	if (falls > 2.5) {
		// The spray stands up from its root facing the camera, as the plants do.
		vec3 root = VERTEX;
		world_pos = face_view(root + vec3(UV.x, UV.y, 0.0) * CELL, root);
		VERTEX = stand_tall(world_pos, root);
		NORMAL = vec3(0.0, 1.0, 0.0);
		world_normal = NORMAL;
	}
	VERTEX = shear(VERTEX + ground_way(place));
	light_xz = VERTEX.xz;
}

// How wide the foam of a shore is, in texels, by the texel `along` it: washing in and out
// by a texel or two, and `blown` more in a strong wind.
float foam_width(float along, float blown) {
	return 1.0 + blown + step(0.0, sin(game_time * 1.7 + along * 0.6)) + step(0.75, hash12(vec2(along, floor(game_time * 1.5))));
}

// The texel along a shore that may run any of the eight ways: never one number all along
// it (x + y was, from north-east to south-west: the foam there blinked in whole lines, now
// and then two with the water between).
float any_way(vec2 tex) {
	return tex.x + tex.y * 0.5;
}

// Whether the low sun (or moon) reaches the water at `p`: no cloud's shadow on it, and
// nothing standing in the way toward the light for SUN_LOOK steps along the ground: the
// ground rising over the line or a tree's crown it passes under (the roof map's columns;
// a crown taken as CROWN_HIGH tall over its ground). 0 hidden, 1 in the light.
const int SUN_LOOK = 8;
const float CROWN_HIGH = 4.0;
float sun_reaches(vec3 p) {
	float lit = clamp((cloud_light(p) - 0.6) / 0.4, 0.0, 1.0);
	if (lit <= 0.0) {
		return 0.0;
	}
	for (int i = 1; i <= SUN_LOOK; i++) {
		float d = float(i) * CELL * 2.0;
		vec2 xz = p.xz + sun_path.xy * d;
		float y = p.y + d * sun_path.w;
		vec4 col = column(floor(xz / CELL));
		float ground = floor(col.b * 255.0 + 0.5) * CELL;
		if (ground > y + 0.05 || (col.g > 0.5 && ground + CROWN_HIGH > y)) {
			return 0.0;
		}
	}
	return lit;
}

// The light lying on the film of water a wave of the surf leaves on the sand, `s` 0..1 how near
// the middle of its trail: a soft sheen in dithered steps, and on it the fine ripples (the noise
// `ripple`), closer together there, their ends fading.
float film_light(float ripple, float s, float bayer) {
	return floor(s * s * 1.92 + bayer) / 8.0 + 0.18 * floor(clamp((ripple - 0.78 + 0.32 * s) * 15.0, 0.0, 3.0) + 0.5);
}

// The trails the low sun or the moon (sun_path) and the fires, torches and lamps (fire_glints)
// lay on the surface at `tex`, added to `shine` and `alpha`. On water they are texels flaring and
// fading, as its ripples break the light up, and the lines and crests of its waves (`line`) catch
// it. On the film of water a wave of the surf leaves on the sand (`film`, 0 on water, 1 just left)
// they lie calm (film_light) and grow thinner as it drains.
void light_trails(vec2 tex, float film, float line, float murk, float bayer, inout float alpha, inout vec3 shine) {
	vec3 gleam = vec3(0.0);
	// The film's ripples lie level on the picture, a texel high and a few long: longer and thicker
	// ones read as coarse stripes (user 2026-12-25).
	float ripple = 0.0;
	if (film > 0.0) {
		vec2 q = floor(vec2(dot(tex, vec2(-glint_toward.y, glint_toward.x)), dot(tex, glint_toward)) + 0.5);
		float row = hash12(vec2(q.y, 7.0));
		ripple = noise_at(vec2(q.x / 18.0 + row * 9.0 + game_time * 0.05 * (row - 0.5), row));
	}
	if (sun_path.z > 0.0 && murk < 0.75) {
		vec2 off = world_pos.xz - player_pos.xz;
		float along = dot(off, sun_path.xy);
		float across = abs(dot(off, vec2(-sun_path.y, sun_path.x)));
		float width = 0.5 + max(along, 0.0) * 0.2;
		float path = step(-0.5, along) * (1.0 - smoothstep(width * 0.3, width, across))
			* (1.0 - smoothstep(6.0, 18.0, along));
		if (path > 0.0) {
			float lit = sun_path.z * sun_reaches(world_pos);
			if (film > 0.0) {
				gleam = mix(sun_path_color, vec3(1.0), 0.3) * sqrt(lit) * film_light(ripple, path * film, bayer);
			} else {
				// Glints flaring and fading a texel at a time, each on a clock of its own
				// so they come and go smoothly rather than all at once, thickest down the
				// middle, and the ripple lines catching the light.
				path *= lit;
				float t = game_time * 1.6 + hash12(tex + 41.0) * 9.0;
				float g = step(1.0 - 0.2 * path, hash12(tex + floor(t) * 23.0)) * sin(fract(t) * 3.14159);
				shine += sun_path_color * (g * 0.9 + (line * 0.4 + 0.06) * path);
				alpha = max(alpha, 0.85 * g);
			}
		}
	}
	for (int i = 0; i < 4; i++) {
		vec4 f = fire_glints[i];
		if (f.w <= 0.0 || abs(world_pos.y - f.z) > 1.6) {
			continue;
		}
		vec2 off = world_pos.xz - f.xy;
		float along = dot(off, glint_toward);
		float side = dot(off, vec2(-glint_toward.y, glint_toward.x)) / (0.2 + along * 0.08);
		if (along < -0.3 || along > 5.0 || abs(side) > 1.0) {
			continue;
		}
		// Thicker near the light and down the middle, broken into texels that flicker.
		float k = f.w * (1.0 - along / 5.0) * (1.0 - abs(side));
		if (film > 0.0) {
			gleam += FIRE_GLINT * (1.4 - along * 0.22) * film_light(ripple, min(k * 3.0, 1.0) * film, bayer);
		} else {
			float g = step(1.0 - 0.6 * k, hash12(tex + floor(game_time * 7.0 + float(i) * 0.37) * 19.0));
			shine += FIRE_GLINT * (g * 0.9 + line * 0.5 * k);
			alpha = max(alpha, 0.9 * g);
		}
	}
	if (film > 0.0) {
		// Laid over the wet sand half clear (user 2026-12-25).
		gleam *= min(film, 0.5);
		alpha = max(alpha, max(gleam.r, max(gleam.g, gleam.b)));
		shine += gleam / max(alpha, 0.01);
	}
}

// The waves coming in to the surf at `s` cells from the waterline (surf_crest), over the
// colour `col` and clearness `alpha` of the water here (`clear` 1 over clear shallows,
// where the crests show only just before they break); `surf` how much of the surf's
// foam is on it (the plankton lights it).
void surf_crests(vec2 tex, float s, float time, float bayer, float clear, vec3 foam_c, inout vec3 col, inout float alpha,
		inout float surf, inout float line) {
	float white, lift;
	surf_crest(tex, s, time, bayer, clear, white, lift);
	col = lift > 0.0 ? mix(col, col * 1.35 + 0.07, lift) : mix(col, col * 0.78, -lift);
	line = max(line, lift * 1.5);
	if (white > 0.9) {
		col = foam_c;
		alpha = 0.95;
		surf = 1.0;
	} else if (white > 0.0) {
		col = mix(col, foam_c, white);
		alpha = max(alpha, 0.85);
		surf = max(surf, 0.6);
	}
}

// What keeps one stretch of open water from being like the next, by slow noises of the place, so that it stands still:
// `calm`, 0..1, where the water lies glassy, with next to no ripple lines (much of a lake, little of the sea); and `col`
// toned by a step or two in long soft bands, currents of the sea or hollows of a lake's bed, and, over a bed a cell to
// WEED_DEEP down, darkened by meadows of water weed, their blades leaning with the swell. None of it in murky water.
const float WEED_DEEP = 7.0;
float water_stretch(vec2 tex, float clear, float sea, float bayer, inout vec3 col, inout float alpha) {
	vec2 xz = tex / TEXELS;
	// Bands: long from west to east at sea, round on a lake.
	float band = noise_at(xz / mix(vec2(120.0, 120.0), vec2(330.0, 95.0), sea) + 0.17) - 0.5
		+ (noise_at(xz / 37.0 + 0.61) - 0.5) * 0.3;
	float tone = floor(clamp(band * 9.0, -1.5, 1.5) + bayer) * clear;
	col *= 1.0 + tone * vec3(0.035, 0.045, 0.04);
	// Meadows of weed: blades a texel wide and three or four long, light tips over a dark foot.
	float much = smoothstep(0.42, 0.62, noise_at(xz / 170.0 + 0.39));
	float over = much * smoothstep(0.3, 1.2, depth_here) * (1.0 - smoothstep(WEED_DEEP * 0.5, WEED_DEEP, depth_here)) * clear;
	if (over > 0.0) {
		vec2 at = tex;
		at.x += round(sin(game_time * 0.6 + tex.y * 0.19 + noise_at(xz / 40.0) * 20.0) * 0.8);
		float patches = ground_patch(xz * 1.7, 83.0) + (noise_at(at / TEXELS / 9.0 + 0.31) - 0.5) * 0.35;
		float in_it = patches - mix(0.93, 0.77, over);
		float blade = hash12(vec2(at.x, floor((at.y + hash12(vec2(at.x, 3.0)) * 4.0) / 4.0)));
		if (in_it > 0.0 && blade < 0.35 + in_it * 6.0) {
			float tip = mod(at.y + floor(hash12(vec2(at.x, 3.0)) * 4.0), 4.0);
			col = mix(col, col * (tip < 1.0 ? vec3(0.9, 0.98, 0.84) : vec3(0.68, 0.8, 0.7)), 0.8);
			alpha = min(alpha + 0.12, 1.0);
		}
	}
	return clear * smoothstep(mix(0.5, 0.58, sea), mix(0.64, 0.72, sea), noise_at(xz / 210.0 + 0.77) + (noise_at(xz / 33.0 + 0.29) - 0.5) * 0.3);
}

void fragment() {
	if (above_cut(world_pos)) {
		discard;
	}
	vec2 tex = floor(world_pos.xz * TEXELS);
	// The sea trembles in the heat (heat_wobble).
	if (heat_ground > 0.0 && sea_here > 0.5 && world_normal.y > 0.5) {
		tex.x += heat_wobble(tex, game_time);
	}
	int last = int(CELL_TEXELS) - 1;
	ivec2 t = clamp(ivec2(floor(UV * CELL_TEXELS)), ivec2(0), ivec2(last));
	int dist[4] = int[](t.y, last - t.y, t.x, last - t.x);
	// The depth in steps, dithered between them on the texel grid so the shading
	// follows the bed smoothly and stays pixel art.
	float depth = clamp(((depth_here + 0.5) * CELL - 1.0) / 3.0, 0.0, 1.0);
	ivec2 bt = ivec2(mod(tex, 4.0));
	float bayer = float(bayer16(bt.y * 4 + bt.x)) / 16.0;
	depth = clamp(floor(depth * DEPTH_STEPS + bayer) / DEPTH_STEPS, 0.0, 1.0);
	vec3 tint = water_tint(world_pos.xz);
	vec3 col = mix(shallow, deep, depth) * tint;
	float alpha = mix(0.45, 1.0, depth);
	// The ice here (none in an open hole), what of a hole is here, and whether it is clear.
	float ice = kind >= HOT_FACE ? 0.0 : ice_amount;
	float hole = 0.0;
	float clear_ice = 0.0;
	float thin_ice = 0.0;
	if (ice > 0.0) {
		hole = ice_hole(world_pos.xz);
		float into = ice_here(tex, world_pos.xz, depth_here);
		ice = hole >= 1.0 ? 0.0 : step(0.0, into);
		thin_ice = into < ICE_THIN ? 1.0 - clamp(into / ICE_THIN, 0.0, 1.0) : 0.0;
		clear_ice = ice_clear(world_pos.xz);
	}
	// Murky water: the murk blended over the cells, broken up by a still patch noise
	// between its levels (clear, swamp, bog) and dithered in steps, so a swamp runs
	// into a bog (or clear water) unevenly.
	float between = abs(murk_here * 2.0 - round(murk_here * 2.0)) * 2.0;
	float murk = murk_here + (ground_patch(tex / TEXELS, 31.0) - 0.5) * between;
	murk = clamp(floor(murk * 4.0 + bayer) / 4.0, 0.0, 1.0);
	if (murk > 0.0) {
		vec3 m = murky_color(tex, depth, max(murk, 0.5));
		col = mix(col, m, min(murk * 2.0, 1.0));
		alpha = mix(alpha, mix(0.75, 1.0, depth) + 0.2 * clamp(murk * 2.0 - 1.0, 0.0, 1.0), min(murk * 2.0, 1.0));
	}
	// Foam is near white: in clear sun it shows as white as it can, and under clouds, in
	// rain, at dusk and at night it kept that lead over the ground round it, the shore's
	// line staying bright while all else went dim (the user 2026-12-05). It dulls as the
	// clear sun goes (snow_sun), as wet ground darkens in the rain.
	float foam_k = mix(FOAM_DULL, 1.0, snow_sun);
	vec3 foam_w = foam_color * foam_k;
	vec3 foam_c = mix(foam_w, swamp_foam * foam_k, min(murk * 2.0, 1.0));
	// How much of the surf is on this texel, for the plankton's glow.
	float surf = 0.0;
	// The sun's path and the lights glittering on the surface: light of their own (light_trails),
	// where it mirrors them (`mirror`: 1 water, below it a film of it on the wet sand), the lines
	// and crests of its waves (`caught`) catching more of them.
	vec3 shine = vec3(0.0);
	float mirror = 0.0;
	float caught = 0.0;
	// The surf's sheet over a beach's slope under the sea (WaterMesher._swash_under, green
	// SWASH_UNDER_G): behind the waterline it is the sea's water, drawn as the water.
	float sw = swash;
	if (swash > 0.5 && swash < 1.5 && shore_under < 0.75 && depth_here < 0.5) {
		sw = 2.0;
	}
	if (kind % HOT_FACE == 3 && data.y < 0.0) {
		// A strip of foam along a bank (WaterMesher.bank_faces, see the vertex shader): the
		// foam of every shore, washing in and out by a texel or two from the land's edge as
		// drawn, a couple more in a strong wind; the water under it is drawn already.
		float shore_wind = floor(wind_rough() * 2.5 + bayer * 0.99);
		float wash = foam_width(any_way(tex), shore_wind);
		if (ice > 0.0 || shore_under * CELL_TEXELS >= wash) {
			discard;
		}
		col = foam_c;
		alpha = 0.95;
		surf = 1.0;
	} else if (sw > 0.5 && sw < 1.5) {
		// The surf: the sea itself running on up over the level sand. Each wave goes on
		// from the water's edge in a thin sheet of the shallows' colour, clearer towards
		// its front, outlined by the same line of foam the water has along every other
		// shore (that water leaves it out here, see ChunkMesher), so the line runs up and
		// back with the waves and lies at the waterline while the sea is still. Going back
		// slower, the wave leaves its foam behind: a white line where it reached and lace
		// between, dissolving over the rest of its time; and the sand dark and wet as far
		// as the waves ran, drying from the top down. Along the shore the waves come in at
		// their own times and reach as far as a slow noise says, on the texel grid. None
		// under ice.
		if (ice > 0.0) {
			discard;
		}
		// A texel of slack at the waterline, so no gap a pixel wide shows between the
		// water and the sheet.
		float far = floor((depth_here - 0.5) * CELL_TEXELS) / CELL_TEXELS;
		if (far < -1.0 / CELL_TEXELS) {
			discard;
		}
		far = max(far, 0.0);
		float front, peak, base, p, left, lace, fizz, wave;
		surf_wave(tex, game_time, front, peak, base, p, left, lace, fizz, wave);
		float edge = front - far;
		if (edge >= 0.0) {
			// The sheet: the shallows' colour at the waterline, thinning to clear water.
			float on = clamp(far / max(front, 0.1), 0.0, 1.0);
			col = mix(shallow, mix(shallow, foam_w, 0.2), on) * tint;
			alpha = mix(0.45, 0.25, on);
			// The waves coming in over the band of the sand the sea always covers.
			surf_crests(tex, far, game_time, bayer, 0.0, foam_c, col, alpha, surf, caught);
			if (edge < (3.5 + 2.5 * surf_sea.y) / CELL_TEXELS) {
				// The foam line round the water's edge (a few texels wide, user 2026-11-18).
				col = foam_c;
				alpha = 0.95;
				surf = 1.0;
			} else if (edge < 7.0 / CELL_TEXELS && hash12(tex + wave * 7.0) > 0.35 + 0.08 * (edge * CELL_TEXELS - 3.5)) {
				col = mix(col, foam_c, 0.6);
				alpha = 0.8;
				surf = 0.5;
			} else if (left > 0.0 && abs(lace - 0.5) < 0.09 * left * smoothstep(0.5, SWASH_BASE + 0.5, far)) {
				// The left foam the water slides back over, thinning out toward the
				// sea's own water (none along the waterline itself).
				col = mix(col, foam_c, 0.8);
				alpha = 0.85;
				surf = 0.6 * left;
			}
			// Sparkles.
			col += vec3(0.3) * step(0.992, hash12(tex + floor(game_time * 3.0) * 17.0));
			// The light's trails run on over the sheet, up to its foam line.
			mirror = step((3.5 + 2.5 * surf_sea.y) / CELL_TEXELS, edge);
		} else if (far < peak && left > 0.0 && surf_left_foam(far, peak, left, lace, fizz)) {
			// The foam the wave left on the sand, a line along where it reached and lace
			// between, breaking up into fewer and fewer bubbles as it dissolves.
			col = foam_c;
			alpha = 0.6 + 0.35 * left;
			surf = 0.7 * left;
		} else {
			// The sand the waves ran over: dark and wet, drying from the top down
			// (surf_wet), in dithered steps.
			float damp = surf_wet(tex, far, wave, p, base, game_time);
			float wet = floor(damp * 3.0 + bayer) / 3.0;
			if (wet <= 0.0) {
				discard;
			}
			col = vec3(0.12, 0.09, 0.05);
			alpha = 0.3 * wet;
			// The film of water left on it mirrors the lights, less and less as it drains.
			mirror = -damp;
		}
	} else if (falls > 2.5) {
		// Spray and mist over a fall's foot, on the texels of the quad (x across from its
		// middle, y up from the water): drops thrown up and falling back, three to a column
		// each on a clock of its own; a churning white crown where the water lands; mist
		// rising and thinning, dithered, drifting up through a slow noise. None under ice.
		if (ice > 0.0) {
			discard;
		}
		vec2 q = floor(UV * CELL_TEXELS);
		float tall = data.x * CELL_TEXELS;
		float up = q.y / tall;
		float half_w = SPRAY_HALF * CELL_TEXELS;
		float side = 1.0 - smoothstep(0.4, 1.0, abs(q.x + 0.5) / half_w);
		bool drop = false;
		for (int j = 0; j < 3; j++) {
			float seed = hash12(vec2(q.x + data.y * 13.0, float(j) * 7.0));
			float t = game_time * (0.8 + 0.7 * seed) + seed * 5.0;
			float ph = fract(t);
			float top = tall * side * (0.25 + 0.35 * hash12(vec2(q.x + data.y, floor(t))));
			drop = drop || q.y == floor(top * 4.0 * ph * (1.0 - ph));
		}
		float bayer_s = float(bayer16(int(mod(q.y, 4.0)) * 4 + int(mod(q.x, 4.0)))) / 16.0;
		float n = noise_at(vec2(q.x / 20.0 + data.y * 0.37, q.y / 20.0 - game_time * 0.18));
		float mist = (1.0 - up) * side * smoothstep(0.2, 0.65, n);
		if (drop && up < 0.85) {
			col = foam_w;
			alpha = 0.9;
		} else if (q.y < 3.0 && hash12(q + data.y + floor(game_time * 7.0) * 5.0) < side * (0.9 - q.y / 3.0)) {
			col = foam_w;
			alpha = 0.85;
		} else if (bayer_s < mist * 0.9) {
			col = mix(foam_w, shallow, 0.15);
			alpha = 0.6;
		} else {
			discard;
		}
	} else if (falls > 1.5 && data.y > data.x) {
		// The tongue of a fall (WaterMesher._fall_tongue): the river speeding up over the
		// lip, streaks running to the edge and thinning out back over the upper water, a
		// white line along the lip (UV: cells back from the lip, cells along it). None
		// under ice: the frozen sheet's lip is frosted already.
		if (ice > 0.0) {
			discard;
		}
		float back = floor(UV.x * CELL_TEXELS);
		float tx = floor(UV.y * CELL_TEXELS);
		float fade = 1.0 - back / (FALL_TONGUE * CELL_TEXELS);
		float speed = 7.0 + 5.0 * hash12(vec2(tx, 9.0));
		float run = hash12(vec2(tx, floor((back + game_time * speed) / 4.0)));
		float bayer_t = float(bayer16(int(mod(back, 4.0)) * 4 + int(mod(tx, 4.0)))) / 16.0;
		vec3 water = mix(shallow, deep, 0.1) * tint;
		if (back < 1.0) {
			col = mix(water, foam_w, 0.8);
			alpha = 0.9;
		} else if (run > 0.6 && bayer_t < fade * 1.4) {
			col = mix(water, foam_w, run > 0.85 ? 0.8 : 0.5);
			alpha = 0.85;
		} else if (bayer_t < fade * 0.8) {
			col = water * 1.2 + 0.05;
			alpha = 0.55;
		} else {
			discard;
		}
	} else if (falls > 1.5) {
		// The falling sheet: white water, streaks a texel wide running down at their own
		// speeds, whiter and darker by turns, a white lip and white water at the foot, so
		// it reads as falling water from above too and not as the river's own surface.
		vec3 across = abs(world_normal.x) > abs(world_normal.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		float tx = floor(dot(world_pos, across) * TEXELS);
		float ty = floor(world_pos.y * TEXELS);
		float speed = 10.0 + 6.0 * hash12(vec2(tx, 3.0));
		float run = hash12(vec2(tx, floor((ty + game_time * speed) / 3.0)));
		float above_foot = world_pos.y / CELL - data.y;
		float below_lip = data.x - world_pos.y / CELL;
		vec3 water = mix(shallow, deep, 0.15) * tint;
		col = mix(water, foam_w, 0.35);
		alpha = 0.8;
		if (run > 0.88) {
			col = foam_w;
			alpha = 0.92;
		} else if (run > 0.6) {
			col = mix(water, foam_w, 0.6);
			alpha = 0.86;
		} else if (run < 0.18) {
			col = water * 1.1;
			alpha = 0.65;
		}
		if (below_lip < 1.5 / CELL_TEXELS) {
			col = mix(col, foam_w, 0.7);
			alpha = 0.9;
		}
		if (above_foot < 0.25 + 0.2 * hash12(vec2(tx, floor(game_time * 6.0)))) {
			col = foam_w;
			alpha = 0.95;
		}
	} else if (falls > 0.5) {
		// Foam where the fall lands: thick and boiling at the foot, thinning out along the
		// fall and over the open water beside into a ragged edge that tears and mends,
		// with torn bubbles beyond it (UV and data: see the top).
		vec2 q = (floor(UV * CELL_TEXELS) + 0.5) / CELL_TEXELS;
		int spill = int(data.y + 0.5);
		float edge = data.x - q.x;
		if ((spill & 1) != 0) {
			edge = min(edge, q.y + FOAM_SIDE);
		}
		if ((spill & 2) != 0) {
			edge = min(edge, 1.0 + FOAM_SIDE - q.y);
		}
		float churn = noise_at(tex / TEXELS / 1.5 + vec2(game_time * 0.06, -game_time * 0.045));
		float boil = hash12(tex + floor(game_time * 5.0) * 13.0);
		float f = clamp(edge / 0.7, 0.0, 1.0) + (churn - 0.5) * 1.4 + (hash12(tex + 71.0) - 0.5) * 0.3;
		if (f > 0.32) {
			// Bubbles in it: a few texels a shade darker, and the water showing through
			// where it is thinnest.
			col = foam_w * (boil < 0.25 ? 0.86 : 1.0);
			alpha = 0.95;
			if (f < 0.5 && boil > 0.8) {
				col = mix(col, shallow, 0.4);
				alpha = 0.7;
			}
		} else if (f > 0.12 && boil > 0.72) {
			col = mix(col, foam_w, 0.75);
			alpha = 0.8;
		} else {
			discard;
		}
	} else if (world_normal.y < 0.5) {
		// A side of water open to the air (under a fall's lip, or cut by the layers): as
		// clear as the surface over shallows, a little darker than it.
		col = mix(col, shallow * tint, 0.7 * (1.0 - min(murk * 2.0, 1.0))) * 0.92;
		alpha = 0.55;
	} else {
		// Drifting ripple lines: thin bands of a slowly moving noise.
		float n = noise_at((tex / TEXELS + vec2(game_time * 0.05, game_time * 0.02)) / 6.0);
		float n2 = noise_at((tex / TEXELS - vec2(game_time * 0.03, -game_time * 0.04)) / 9.0 + 0.5);
		// The wind's ripples and waves take their place as it gets up (wind_waves; none
		// under ice, few on a bog), the crests catching the sun's path like the lines.
		float rough = waves.w > 0.5 && ice <= 0.0 && murk < 0.9 ? wind_rough() : 0.0;
		float calm = ice <= 0.0 ? water_stretch(tex, 1.0 - min(murk * 2.0, 1.0), sea_here, bayer, col, alpha) : 0.0;
		float line = (step(abs(n - 0.55), 0.012 * (1.0 - calm)) + step(abs(n2 - 0.45), 0.01 * (1.0 - calm))) * max(0.0, 1.0 - rough * 1.5) * (1.0 - 0.6 * calm);
		col = mix(col, col * 1.35 + 0.05, clamp(line, 0.0, 1.0) * 0.8 * (1.0 - 0.6 * murk));
		if (rough > 0.01) {
			float ripple, lit, dark, cap, streak;
			wind_waves(tex, rough, sea_here > 0.5, bayer, ripple, lit, dark, cap, streak);
			float amp = (0.6 + 0.4 * rough) * (0.6 + 0.4 * depth) * (1.0 - 0.6 * murk);
			col = mix(col, col * 0.82, dark * amp);
			col = mix(col, col * 1.4 + 0.07, max(lit, ripple * 0.8) * amp);
			line = max(line, lit);
			if (cap > 0.0 && murk < 0.5) {
				col = foam_c;
				alpha = max(alpha, 0.9);
			} else if (streak > 0.0 && murk < 0.5) {
				col = mix(col, foam_c, 0.3);
			}
		}
		// The waves coming in to the surf: over the sea's water near it, which carries how
		// far out it lies in its green (WaterMesher.surf_corners), and over the sheet of a
		// slope under the water behind the waterline (from its distance, see the top).
		float out_s = swash > 1.5 && shore_under < 0.99 ? -shore_under * SURF_OUT
			: (sw > 1.5 && swash < 1.5 ? depth_here - 0.5 : 1.0);
		if (out_s < 0.0 && ice <= 0.0 && murk < 0.5) {
			surf_crests(tex, out_s, game_time, bayer, 1.0 - smoothstep(0.3, 0.7, depth), foam_c, col, alpha, surf, line);
		}
		// The waves the boats and rafts leave (boat_waves).
		if ((boat_wake[0].w > -999.0 || boat_wake[8].w > -999.0) && ice <= 0.0) {
			vec3 bw = boat_waves(tex, world_pos.y);
			float amp = 1.0 - 0.6 * murk;
			col = mix(col, col * 0.72, bw.y * amp);
			col = mix(col, col * 1.35 + 0.07, bw.x * amp);
			col = mix(col, foam_c, bw.z * 0.6);
			line = max(line, bw.x);
		}
		// Sparkles, none on a bog.
		float s = step(0.993 + 0.005 * calm, hash12(tex + floor(game_time * 3.0) * 17.0)) * step(murk, 0.75);
		col += vec3(0.35) * s * (1.0 - ice);
		mirror = 1.0;
		caught = line;
		// The shore's foam; on the sea's water where the surf runs on over the shore only
		// along walls (ChunkMesher keeps only their sides' bits there).
		{
			// Foam along the shore, washing in and out by a texel or two, a couple more in a
			// strong wind.
			float shore_wind = floor(wind_rough() * 2.5 + bayer * 0.99);
			// An exact whole number in a flat varying: its corner fills reach bit 23, where
			// `+ 0.5` would round an odd word to even.
			int foam = int(data.x);
			int mid = int(CELL_TEXELS) / 2;
			for (int e = 0; e < 4; e++) {
				int half = (e < 2 ? t.x : t.y) / mid;
				if (((foam >> (2 * e + half)) & 1) == 0) {
					continue;
				}
				float wash = foam_width(e < 2 ? tex.x : tex.y, shore_wind);
				if (float(dist[e]) < wash) {
					col = foam_c;
					alpha = 0.95;
					surf = 1.0;
				} else if (float(dist[e]) < wash + 2.0) {
					col = mix(col, foam_c, 0.25);
					surf = max(surf, 0.3);
				}
			}
			// Over the slope of a shore: foam where the ground comes up to the surface, a
			// texel of shore for each eighth of a cell it lies under it.
			if (shore_under < 1.0 && sw < 1.5) {
				float wash = foam_width(any_way(tex), shore_wind);
				float d = shore_under * CELL_TEXELS;
				if (d < wash) {
					col = foam_c;
					alpha = 0.95;
					surf = 1.0;
				} else if (d < wash + 2.0) {
					col = mix(col, foam_c, 0.25);
					surf = max(surf, 0.3);
				}
			}
			// Along diagonals: the water lies away from a filled corner and on the corner's
			// side of a cut one. Shape 3: a straight line half a cell on toward the land,
			// the corner itself (filled) or the diagonal through the corners beside (cut),
			// where water flush with the land meets a shore's corner on the diagonal
			// (WaterMesher.shore_water).
			for (int k = 0; k < 4 && sw < 1.5; k++) {
				bool filled = ((foam >> (8 + k)) & 1) != 0;
				bool cut = ((foam >> (12 + k)) & 1) != 0;
				if (!filled && !cut) {
					continue;
				}
				int shape = (foam >> (16 + 2 * k)) & 3;
				int sd = shape == 3 ? corner_distance(t, k, 0) + (filled ? mid : -mid) : corner_distance(t, k, shape);
				float d = float(filled ? sd : -sd);
				float wash = foam_width(tex.x, shore_wind);
				if (d < wash) {
					col = foam_c;
					alpha = 0.95;
					surf = 1.0;
				} else if (d < wash + 2.0) {
					col = mix(col, foam_c, 0.25);
					surf = max(surf, 0.3);
				}
			}
		}
		// Rain rings: each square of two by two cells gets a ring now and then while it
		// rains.
		if (wetness > 0.05) {
			vec2 cell = floor(world_pos.xz);
			float phase = fract(game_time * 0.8 + hash12(cell) * 7.0);
			vec2 c = vec2(hash12(cell + 3.0), hash12(cell + 5.0)) * 10.0 + 3.0;
			float r = length(floor(fract(world_pos.xz) * TEXELS) + 0.5 - c);
			float ring = step(abs(r - phase * 3.0), 0.5) * step(phase, 0.7) * step(hash12(cell + floor(game_time * 0.8 + hash12(cell) * 7.0)), wetness * 0.45);
			col = mix(col, col * 1.4 + 0.08, ring);
		}
		if (murk_here > 0.0 && ice <= 0.0) {
			int leaf = duckweed(tex, murk_here, world_pos.y);
			if (leaf > 0) {
				col = leaf == 1 ? weed_dark : (leaf == 2 ? weed_green : weed_light);
				alpha = 1.0;
				mirror = 0.0;
			}
		}
	}
	if (mirror != 0.0) {
		light_trails(tex, max(-mirror, 0.0), caught, murk, bayer, alpha, shine);
	}
	float plankton = 0.0;
	// Only in the sea (not lakes, ponds or rivers).
	if (sea_glow > 0.0 && world_normal.y > 0.5 && murk < 0.5 && sea_here > 0.5) {
		// Plankton lights up blue where the surf breaks and round one swimming, flickering
		// texel by texel, in bays of it here and there.
		float bay = smoothstep(0.42, 0.6, ground_patch(world_pos.xz / 5.0, 47.0));
		// Along the way the player swam: a band glowing on the path left behind, widening
		// and fading as it ages (wake_trail).
		float wake = 0.0;
		if (wake_trail[0].z > 0.0 || wake_now > 0.0) {
			vec2 a = player_pos.xz;
			float ka = wake_now;
			for (int i = 0; i < 8; i++) {
				vec4 b = wake_trail[i];
				if (ka <= 0.0 && b.z <= 0.0) {
					break;
				}
				if (abs(world_pos.y - b.w) < 0.8) {
					vec2 ab = b.xy - a;
					float t = clamp(dot(world_pos.xz - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
					float d = length(world_pos.xz - a - ab * t);
					float k = mix(ka, b.z, t);
					// Close to the swimmer the band is narrow and parts round them.
					float half_w = 0.45 + (1.0 - k) * 0.68;
					float near = length(world_pos.xz - player_pos.xz);
					// Dimming fast just behind the swimmer and ever slower towards the end (k squared).
					wake = max(wake, smoothstep(half_w, half_w * 0.3, d) * k * k * smoothstep(0.15, 0.45, near));
				}
				a = b.xy;
				ka = b.z;
			}
		}
		float twinkle = 0.45 + 0.55 * step(0.55, hash12(tex + floor(game_time * 4.0) * 7.0));
		plankton = max(surf * bay, min(wake * 1.6, 1.0) * (0.75 + 0.25 * step(0.3, hash12(tex + floor(game_time * 6.0) * 3.0)))) * twinkle * sea_glow;
	}
	vec3 ice_c = falls > 1.5 && falls < 2.5 ? frozen_fall(world_pos, world_normal, data.x, data.y)
		: ice_color(tex, depth, world_normal.y < 0.5, clear_ice, hole, thin_ice);
	col = mix(col, ice_c * mix(vec3(1.0), vec3(0.8, 0.78, 0.7), murk), ice);
	if (ice > 0.0 && world_normal.y > 0.5 && (falls < 1.5 || falls > 2.5)) {
		// Scuffs of frost on the ice, under the fog like the ground's footprints.
		col *= mix(vec3(1.0), footprint(world_pos), ice);
	}
	if (steam_haze > 0.0 && ice < 1.0 && world_normal.y > 0.5) {
		float s = steam_wisps(tex, bayer);
		col = mix(col, STEAM_COLOR, s);
		alpha = mix(alpha, 1.0, s);
	}
	vec4 veiled = veil(world_pos, depth_fade(world_pos.y));
	// The share of the sun's and the sky's light that comes down this deep; light()
	// undoes it for torches and fires (lamp_gain).
	float sun_part = sea_bright(world_pos.y);
	vec3 lit_col = col * (1.0 - veiled.a);
	ALBEDO = lit_col * sun_part;
	lamp_gain = sea_undo(lit_col, sun_part);
	EMISSION = veiled.rgb + (PLANKTON * plankton * 1.6 + shine * (1.0 - ice)) * (1.0 - veiled.a);
	// The plankton's light is not thinned by clear water: it glows as bright in the open
	// sea as in the surf.
	ALPHA = mix(mix(alpha, 1.0, min(plankton, 1.0)), 1.0, ice);
	if (dive.x > 0.0) {
		// Seen from under it the water is clear, with a net of the sun's light running over the bed.
		vec2 q = tex / 26.0;
		vec2 bend = vec2(ice_value_noise(q + game_time * 0.35, 0), ice_value_noise(q + 7.0 - game_time * 0.3, 0));
		float net = smoothstep(0.055, 0.0, abs(ice_value_noise(q * 1.3 + bend * 1.6 + vec2(game_time * 0.22, 0.0), 0) - 0.5) + bayer * 0.02);
		ALBEDO = mix(ALBEDO, vec3(0.62, 0.86, 0.8), net * dive.x);
		ALPHA = mix(ALPHA, max(ALPHA * 0.16, net * 0.4 * snow_sun), dive.x * (1.0 - ice));
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	clouds = cloud_light(world_pos);
	// The bank a level up over the water going on down under it is no roof: under it the
	// water lay in its shadow (grey triangles along a bank, the user 2026-12-02).
	open_sky = roofed(world_pos.xz, world_pos.y + (kind % HOT_FACE == 3 ? CELL : 0.0)) ? 0.0 : 1.0;
	// The always-on screen: water in one flat colour, whole (aod_flat_look).
	if (aod_flat > 0.0) {
		vec3 shone = EMISSION;
		ALBEDO = vec3(0.0);
		EMISSION = aod_flat_look(600.0, vec3(0.0, 1.0, 0.0));
		if (aod_flat > 1.5) {
			// Its waves and foam lighter than the water, so it reads as water and not as ground.
			float tone = (0.36 + 0.64 * smoothstep(0.42, 0.55, dot(col, vec3(0.299, 0.587, 0.114)))) * (1.0 - veiled.a);
			ALBEDO = vec3(tone * sun_part, 0.0, 0.0);
			lamp_gain = sea_undo(vec3(tone), sun_part);
			EMISSION = lcd_look(600.0, vec3(0.0, 1.0, 0.0), shone);
		}
		ALPHA = 1.0;
	}
	COMPAT_COLORS
}

void light() {
	// A light without colour (Sky.ever_light: no energy, always there on Compatibility) gives nothing: skipped as if
	// it were not there (light() may not return early).
	if (LIGHT_IS_DIRECTIONAL || dot(LIGHT_COLOR, LIGHT_COLOR) > 0.0) {
		// Trees, cliffs and the player cast no shadow on the surface under the open sky:
		// it falls on the bed and shows through the water. Water under a roof or in a
		// cave stays in the dark of what covers it; clouds shade it anyway.
		float shade = LIGHT_IS_DIRECTIONAL && open_sky > 0.5 ? 1.0 : ATTENUATION;
		vec3 lit = toon_light(NORMAL, LIGHT, LIGHT_COLOR, shade, SPECULAR_AMOUNT, LIGHT_IS_DIRECTIONAL, clouds, light_texel(light_xz),
			light_stretch(INV_VIEW_MATRIX, LIGHT));
		DIFFUSE_LIGHT += LIGHT_IS_DIRECTIONAL ? compat_sun(lit, ALBEDO) : lit * lamp_gain;
	}
}
