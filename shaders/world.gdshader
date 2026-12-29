// Terrain and voxel props. One 16x16 texture per material side; edges, material
// transitions, snow, wetness and season tints are drawn on top, so weather and
// seasons need no extra textures.
//
// Vertex data (see chunk_mesher.gd):
//   UV   = position on the cell's face, 0..1 (v = 0 at the north edge of a top face
//          and at the top of a wall), for edges; merged plain tops run past 1. The
//          texture itself is laid by world position, a 16x16 tile over two cells.
//          On a top by a trunk or a log 0.5 + 2 * the code of where its bark is lies
//          over it (y over 3: see wood_gap and wood_shade.gd).
//   UV2.x = material + 64 * edges + 16384 * flag; material 63 means "colour from COLOR
//          only" (voxels); the tile drawn is material * 3 + kind: kind 1 (the sides'
//          tile) where flag bit 1 is set, else 2 (the underside's) on a face looking
//          down, else 0 (the top's); edges hold 2 bits per edge N, S, W, E: 1 light rim, 2 dark
//          outline, 3 contact shadow (on tops 1 and 2 both mean open ground lower
//          beside, drawn as a rim toward the sun or the moon, else an outline); flag bits: 1 = season-tinted foliage voxel
//          (material 63) or the sides' tile (any other),
//          2 = wall with open sky above (gets a snow fringe), 4 = sloping top or
//          diagonal wall (textured in screen texels so it is not stretched), 8 = an
//          edge along the diagonal of corner k (bits 16..32: NW, NE, SE, SW), the face
//          lying on the corner's side of it if bit 64, with the edge code in bits
//          128..256, drawn straight whatever the material's corner shape if bit 512; without bit 8 bits 16..128 are the
//          corners (NW, NE, SW, SE) its own material goes on across, where another lies beside (MeshFaces.OWN_CORNERS); on a voxel
//          (material 63) bit 16 is a voxel that shines by itself (VoxelModel.glowing: a forge's coals, glowing mushrooms),
//          bit 64 one of a thing in a room, bit 256 one of a light set down or hung (ROOM_VOXEL, LIGHT_VOXEL),
//          both one of a druse: its UV is the vertex's place in its cell (ModelCells.ways)
//   UV2.y = top materials of the 4 neighbours N, S, W, E, 6 bits each (63 = none), for
//          material transitions on top faces; on a wall the materials of the cells
//          beside it on its plane, above, below, W and E (see ChunkMesher._side_tiles)
//   COLOR.r = shade (dark caps of the cut); COLOR.b the code of the contact shadow (MeshFaces.SHADE_SHAPE) in bytes
//          down from 255, on a built cell's faces (one the generator did not leave in place: ChunkMesher.BUILT_BLUE)
//          up from 0: the colour is drawn as COLOR.rgg, but on a tree's bark, whose blue is its tone; a built cell's
//          COLOR.a 1 - the block's wear step / 16 (ChunkMesher.wear_alpha, 0.5 fully worn), its
//          COLOR.g 0.35, 0.5, 0.65 with COLOR.r 1 a crack of steps 1..3 (ChunkMesher.cracked_color); COLOR.a = half the relief shade of a
//          snowdrift (tile 63; 8-bit vertex alpha cannot hold a shade above 1); below
//          1 on a stone top whose moss was picked, 16ths naming which tops beside,
//          bits N, S, W, E, were picked too; on a tree's trunk which cell of it this
//          is, in eighths (1 the foot, 2 the next, up to 5)
//          On a voxel (tile 63) COLOR.rgb is its colour and COLOR.a a half, but on the wood and the iron of a thing set
//          down: there its byte says which board the face lies on (VoxelBoards, board_look)
//   A snowdrift has tile 63 and UV = 4 + the vertex's place on the mound's round
//          base, -0.5..0.5 (see drifts.gd)
shader_type spatial;
render_mode world_vertex_coords, cull_back;
// Marks the pixels it wins as solid for the player's silhouette (1, see sprite_xray);
// low props and snow drifts use a copy that marks them low (see main.low_variant).
stencil_mode write, compare_always, 1;

#define FOG_WAYS
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/layers.gdshaderinc"
#include "res://shaders/lamp_shadows.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"

global uniform sampler2D terrain_atlas : filter_nearest SRGB_HINT;
// Corner shape of each material (Mat.corner_shape): 0 a straight cut, 1 a little
// rounded, 2 a quarter circle; the exponent p of the curve is 1, 1.5 or 2.
uniform int corner_shapes[63];
// A word per material from its data (Mat.shader_bits): bits 0..3 the priority (which
// material grows over which at a boundary, 0 never blends), bit 4 DRAINS (no puddles),
// bits 5..6 the kind of patches on open ground (GROUND_*), bit 7 TRUNK (a log or a
// bark: a tree's trunk clears round the player). One entry for every material, filled
// by main.gd: reading past the end draws garbage on some GPUs.
uniform int material_bits[63];

// The colour of the rock's section the layers fill in (see the end of fragment()): dark
// stone by the player, fading to black away from them, so the lit halls stand out of the
// dark as islands (the user's pick 2026-12-08; a warm brown before).
const vec3 SECTION = vec3(0.115, 0.112, 0.108);
// The stone's grain: blocks of SECTION_GRAIN texels, each a tone of SECTION_TONES.
const float SECTION_GRAIN = 3.0;
// The share of a pane's texels drawn (see the glass in fragment): the rest show what is behind.
const float GLASS_SHOWN = 0.25;
const vec3 SECTION_TONES = vec3(0.78, 1.0, 1.16);
// Where the section starts to darken and where it is black, as shares of the way from
// the middle of the screen (where the camera keeps the player) to its corners; in
// SECTION_STEPS dithered steps.
const float SECTION_NEAR = 0.2;
const float SECTION_FAR = 0.9;
const float SECTION_STEPS = 4.0;
// How many texels in from its edges the section shows the material of the cell it
// cuts, thinning out in a dither into SECTION (see section_rim).
const float SECTION_RIM = 6.0;
// How bright that material is there: the section is unlit.
const float SECTION_RIM_BRIGHT = 0.65;

// A face drawn in its vertex colour only (a voxel, a drift): material code NO_MATERIAL
// in UV2, tile NONE.
const int NO_MATERIAL = 63;
const int NONE = -1;
// A voxel's face its own model keeps from the sun or the moon (flag bit 128 on material 63, MeshFaces.SHADED_VOXEL,
// HullShade: a boat's seats and sides over its floor): light() takes it as in the sun's shadow.
const int SHADED_VOXEL = 128;
// A voxel of a thing in a room, on its floor or its wall, no part of the building (flag bit 64 on material 63,
// MeshFaces.ROOM_VOXEL): the view in layers leaves it whole behind the player (layer_keeps_thing).
const int ROOM_VOXEL = 64;
// A voxel of a light set down or hung (flag bit 256 on material 63, MeshFaces.LIGHT_VOXEL): the view in layers draws
// the whole light or none of it (layer_keeps_light, asked once for the light in vertex()).
const int LIGHT_VOXEL = 256;
// A glowing voxel that glints like a gem now and then (MeshFaces.GLINT_VOXEL): the bits of a glowing one and of one tinted
// by the season, which no voxel is at once.
const int GLINT_VOXEL = 17;
// The build mode's shade of the blocks (x) and the things (y) the hand leaves alone
// (BuildMode._show_dim), 1 for none.
global uniform vec2 build_dim;
// The core's materials come first in a fixed order; the rest are known by their bits.
const int GRASS = 1;
const int DIRT = 2;
const int STONE = 3;
const int PRIORITY_MASK = 15;
const int DRAINS = 16;
const int GROUND_SHIFT = 5;
const int TRUNK = 128;
// The look of a ground's borders with the ground beside (Mat.BORDERS, border_way; four bits, the fourth apart). The looser
// of two grounds, the later look, gives that of their border.
const int BORDER_SHIFT = 8;
const int BORDER_HIGH = 15;
const int BORDER_WAVES = 7;
const int BORDER_LAID = 8;
// Of two grounds the one of the higher priority lies over the other, of two alike the later one (border_rank): a step of
// priority is more than there are materials.
const int BORDER_STEP = 64;
// How far over the cells' edge the ground that lies over the other reaches by itself, and the most a border strays from it.
const float BORDER_OVER = 0.9;
const float BORDER_MOST = 3.7;
// Along the diagonal it strays as much more, as a texel along the cells is less across it.
const float BORDER_SLANT = 1.3;
// The share of all that where the other ground lies on two sides across, and how many texels less it reaches in where it lies
// all round: a cell on its own keeps its shape.
const float BORDER_NARROW = 0.5;
const float BORDER_LONE = 1.3;
// The materials whose borders are ragged on the sides of cells too (3 bits, Mat.SIDE_FRAY_SHIFT: over 0).
const int SIDE_FRAY_SHIFT = 11;
// How brightly the material shines by itself, 0..15 (Mat.GLOW_SHIFT), and how much light
// that is at full glow.
const int GLOW_SHIFT = 14;
const float GLOW_GAIN = 1.3;
// How much light a voxel of a model that shines by itself gives (flag bit 16 on material 63).
const float VOXEL_GLOW = 0.8;
// A druse shines by its own light whatever falls on it (the moon's, its own lamp's on top of it ran to white): how
// much of that it takes and how much it shines.
const float GEM_LIT = 0.3;
const float GEM_GLOW = 0.95;
// Rock crystal now and then glints (ModelCells' druses): a little four-pointed star, a voxel and its arms
// of SPARKLE_ARM voxels along the face, flashing up and fading. Only the glowing voxels of a druse
// (GLINT_VOXEL; a forge's coals, a jar's mushrooms are not); each voxel may be a star's middle
// once a SPARKLE_PERIOD seconds for SPARKLE_SHARE of it, and only SPARKLE_FEW of them ever are.
const float SPARKLE_PERIOD = 5.0;
const float SPARKLE_SHARE = 0.05;
const float SPARKLE_FEW = 0.03;
const int SPARKLE_ARM = 2;
const vec3 SPARKLE_COLOR = vec3(1.0, 1.0, 1.1);
// Under snow the dark lines of its top's texture show through as the snow's shades (Mat.SNOW_RELIEF_SHIFT):
// roof tiles keep their courses under snow. A texel of the texture darker than the material's
// threshold (relief_deep) is a line; the snow breaks it in ragged gaps, now and then sags it a texel lower, and shades its
// pieces from RELIEF_DARK to RELIEF_LIGHT, some greyer, some bluer (the user's pick 2026-12-16).
const int SNOW_RELIEF_SHIFT = 19;
const float RELIEF_DARK = 0.72;
const float RELIEF_LIGHT = 0.9;
// The brightness below which a texel of material `m`'s top is a line under snow, 0 for none.
float relief_deep(int bits) {
	int n = (bits >> SNOW_RELIEF_SHIFT) & 7;
	return n == 0 ? 0.0 : 0.2 + 0.02 * float(n);
}
// A laid pattern (Mat.WEAR_SHIFT, `wear`: boards, roof tiles, setts, bricks, whitewash, metal) keeps its tiles
// unmirrored, so its courses run on unbroken, and marks of wear lie over them (wear_mark). Its kind is in bits 23, 24 and 30.
const int WEAR_SHIFT = 23;
const int WEAR_HIGH = 28;
const int WEAR_WOOD = 1;
const int WEAR_TILE = 2;
const int WEAR_STONE = 3;
const int WEAR_LIME = 4;
const int WEAR_METAL = 5;
// Stone in blocks a cell large each way, six-sided on top (bond, tools/art/ground_marks/slabs.py); worn as WEAR_STONE.
const int WEAR_BLOCK = 6;
// Bits 25..29: the kind of marks strewn over natural ground so that its tiles do not repeat (Mat.MARKS, ground_marks).
// They lie in the terrain atlas under the tiles, in texels: from row MARKS_LAYERS a row of 256 heights a kind, the
// layers of its walls; from row MARKS_PICTURES MARKS_TALL rows a kind, four pictures of 32 texels for tops and four for
// walls, under them eight of 16 for tops and eight for walls (tools/art/ground_marks).
const int MARKS_SHIFT = 25;
const int MARKS_LAYERS = ATLAS_ROWS * int(TEXELS);
const int MARKS_PICTURES = MARKS_LAYERS + 16;
const int MARKS_TALL = 48;
// The grid the large pictures are strewn by and that of the small ones: a square's side in texels, the share of the
// squares with a picture where there are fewest and where most. How many there are is by chance for each stretch of
// ground MARKS_STRETCH texels wide.
const vec3 MARKS_LARGE = vec3(47.0, 0.3, 0.56);
const vec3 MARKS_SMALL = vec3(23.0, 0.26, 0.52);
const float MARKS_STRETCH = 141.0;
const int MARKS_SOIL = 1;
const int MARKS_TURF = 2;
const int MARKS_MOSS = 3;
const int MARKS_BASALT = 7;
// The kinds, a bit each, whose tile of the sides has the colour of the top along a cell's upper edge, where it stays:
// soil (a path and a burn), turf, moss, snow, salt and mycelium.
const int MARKS_CAPPED = 17934;
// From this kind on an ore: rock, its cracks and layers the same as the stone's round it, and over it the metal
// (tools/art/ground_marks/ores.py): a piece ORE_WIDE by ORE_TALL texels that goes on into itself, under the pictures, one
// for tops and beside it one for walls. A texel's alpha says how rich the ore must be there to show it (ore_over).
const int MARKS_ORES = 16;
const int ORES = 6;
const int MARKS_METAL = MARKS_PICTURES + (MARKS_ORES - 1) * MARKS_TALL;
const int ORE_WIDE = 128;
const int ORE_TALL = 64;
// How far, in texels, the ore of a deposit reaches into the rock beside, poorer and poorer.
const int ORE_REACH = 6;
// Under the ores the kinds of tops only, twice as many pictures each: the marks on winter's snow, whatever ground it lies on
// (no material's), and those of beds, dug earth in furrows, whose sides are the soil's.
const int MARKS_LATER = MARKS_METAL + ORES * ORE_TALL;
const int MARKS_SNOWFALL = 31;
const int MARKS_BED = 22;
// How many texels wide a furrow is, and how long the stretches are that lie a texel off its line.
const float FURROW = 4.0;
const float FURROW_BEND = 19.0;
// Under those the marks on the boards of a wooden thing set down, BOARD_WIDE texels along the grain by BOARD_TALL across it
// (board_look). A voxel's alpha says which board of its thing its face lies on, by BOARD_ROWS (VoxelBoards).
const int MARKS_BOARDS = MARKS_LATER + 2 * MARKS_TALL;
const int BOARD_WIDE = 8;
const int BOARD_TALL = 4;
const int BOARD_ROWS = 62;
// The share of a board's stretches of BOARD_WIDE texels with a mark on them, on the plainest thing and on the most marked.
const vec2 BOARD_MARKS = vec2(0.06, 0.42);
// Two numbers of the thing come in the scale of its node, over a sixteenth by so many parts in THING_NUMBER (Props.WEAR_SCALE):
// up, how old it is, 1 for one as new and 1 more for every step of wear, WEAR_STEPS in all (0: no thing set down, drawn as its
// model is); along z the level it stands at, which its place does not tell while it drops down or hops.
const float THING_NUMBER = 8192.0;
const float WEAR_STEPS = 8.0;
// Last what a land strews over its turf and moss (a biome's `marks`, Biomes.MARKS: the alpha of biome_tints at grass), as
// many pictures as a kind of tops only has; this share of the marks there are its own.
const int MARKS_LANDS = MARKS_BOARDS + 16;
const float LAND_SHARE = 0.75;
// Molten rock (Mat.MOLTEN: lava) is drawn flowing instead of by its texture: plates of dark
// crust drift and turn on it with glowing cracks round them, bright waves roll over the
// melt as over water, now and then a bubble swells and bursts, and on a wall it all runs
// down. Its tones, from the coolest crust to the hottest melt.
const int MOLTEN = 4194304;
const vec3 LAVA_CRUST = vec3(0.2, 0.07, 0.05);
const vec3 LAVA_CRUST_LIT = vec3(0.38, 0.11, 0.06);
const vec3 LAVA_RED = vec3(0.82, 0.22, 0.06);
const vec3 LAVA_ORANGE = vec3(0.98, 0.48, 0.1);
const vec3 LAVA_YELLOW = vec3(1.0, 0.78, 0.28);
const vec3 LAVA_WHITE = vec3(1.0, 0.95, 0.68);
// The middles of the two craters' lava nearest the view (LavaVents: xz world units, w 1 when
// there is one): the melt wells up there and flows out to the rim, its waves running outward.
global uniform vec4 lava_flow_a;
global uniform vec4 lava_flow_b;
// How fast the melt flows (world units a second); how long one look of the flow lasts before
// the next fades in over it (seconds: the pattern is carried along that far and no farther,
// so it never stretches out); how fast its waves roll; how fast it runs down a wall.
const float LAVA_SPEED = 0.07;
const float LAVA_PHASE = 7.0;
const float LAVA_WAVE_PACE = 0.9;
const float LAVA_FALL = 0.35;
// A crater's middle farther than this (world units) does not steer the melt: it drifts.
const float LAVA_REACH = 40.0;
const vec2 LAVA_DRIFT = vec2(0.8, 0.55);

// The colour of molten rock at `q` (world units on its plane, whole texels; on a wall x
// along it and y down it) at time `t`.
vec3 molten_color(vec2 q, float t, bool wall) {
	// Which way the melt flows here: out from the nearest crater's middle, down a wall.
	vec2 way = normalize(LAVA_DRIFT);
	float from_mid = 0.0;
	bool radial = false;
	if (wall) {
		way = vec2(0.0, 1.0);
		q.y *= 0.45;
	} else {
		vec2 da = q - lava_flow_a.xz;
		vec2 db = q - lava_flow_b.xz;
		float la = lava_flow_a.w > 0.5 ? length(da) : 1e9;
		float lb = lava_flow_b.w > 0.5 ? length(db) : 1e9;
		vec2 d = la < lb ? da : db;
		from_mid = min(la, lb);
		if (from_mid < LAVA_REACH) {
			radial = true;
			way = d / max(from_mid, 0.05);
		}
	}
	float speed = wall ? LAVA_FALL : LAVA_SPEED;
	// Two looks of the pattern, each carried along `way` for LAVA_PHASE seconds and faded
	// out as the other, half a phase behind, fades in (a flow map's two phases): the plates'
	// noise (x) and the heat's (y), both over a noise that warps them.
	vec2 f = vec2(0.0);
	float wa = 0.0;
	for (int look = 0; look < 2; look++) {
		float ph = t / LAVA_PHASE + 0.5 * float(look);
		vec2 p = q - way * speed * LAVA_PHASE * fract(ph);
		float salt = floor(ph) * 0.137 + 0.5 * float(look);
		vec2 w = p;
		vec2 n = vec2(0.0);
		for (int k = 0; k < 4; k++) {
			vec2 at = k < 2 ? p / 15.0 + vec2(0.37, 0.61) * float(k) + salt
				: (k == 2 ? w / 7.0 + salt * 1.7 : w / 5.5 + vec2(0.53, 0.19) - salt);
			n = vec2(n.y, noise_at(at));
			w = k == 1 ? p + (n - 0.5) * 2.2 : w;
		}
		wa = look == 0 ? 1.0 - abs(2.0 * fract(ph) - 1.0) : wa;
		f = look == 0 ? n : mix(n, f, wa);
	}
	// Blending two looks flattens the noise toward its mean: stretch it back.
	f = (f - 0.5) / mix(0.8, 1.0, abs(2.0 * wa - 1.0)) + 0.5;
	// Waves: rings running out from the middle of a crater, else two ways as over water.
	float wave = radial ? sin(from_mid * 3.2 - t * LAVA_WAVE_PACE * 2.2)
		: sin(dot(q, vec2(2.4, 1.5)) - t * LAVA_WAVE_PACE * 2.0) * 0.5
			+ sin(dot(q, vec2(-1.2, 2.7)) - t * LAVA_WAVE_PACE * 1.3) * 0.5;
	// A random number of the texel (x) and of the square a bubble may come up in (y), and where in it that is (z, w).
	vec2 g = floor(q / 1.5);
	vec4 r = vec4(0.0);
	for (int k = 0; k < 4; k++) {
		r = vec4(r.yzw, hash12(k == 0 ? floor(q * TEXELS) + 17.0 : g + (k == 1 ? 5.0 : (k == 2 ? 9.0 : 23.0))));
	}
	float d = r.x;
	// The crust: where the plates' noise is high; none right over the vent, where it wells up hot.
	float crust = f.x - 0.53 + (d - 0.5) * 0.015 - (radial ? 0.25 * (1.0 - smoothstep(0.5, 2.0, from_mid)) : 0.0);
	if (!wall && crust > 0.0) {
		return crust < 0.02 ? LAVA_YELLOW : (crust < 0.045 ? LAVA_CRUST_LIT : LAVA_CRUST);
	}
	float v = f.y * 0.75 + wave * 0.08 + (d - 0.5) * 0.08 + (wall ? 0.08 : 0.0);
	if (radial) {
		// Hottest where it wells up.
		v += 0.18 * (1.0 - smoothstep(0.4, 2.0, from_mid));
	}
	// Near a plate's edge the melt is cooler, red.
	v -= smoothstep(-0.1, 0.0, crust) * 0.2;
	// A bubble now and then: a ring that swells and bursts, white-hot.
	if (!wall && r.y < 0.3) {
		float bp = fract(t * 0.2 + r.y * 13.0);
		float wide = bp * 0.32;
		float far = length(floor(q * TEXELS) / TEXELS - (g + 0.3 + 0.4 * r.zw) * 1.5);
		if (bp < 0.5 && abs(far - wide) < 0.7 / TEXELS) {
			return LAVA_WHITE;
		}
		if (bp < 0.5 && far < wide) {
			v += 0.2;
		}
	}
	return v < 0.4 ? LAVA_RED : (v < 0.56 ? LAVA_ORANGE : (v < 0.76 ? LAVA_YELLOW : LAVA_WHITE));
}
// Cells of a trunk over its foot it takes to clear in full round the player.
const float TRUNK_RISE = 3.0;
const int GROUND_SOIL = 1;
const int GROUND_SAND = 2;
const int GROUND_ROCK = 3;
// Outward directions of the N, S, W, E edges of a face, and of the diagonals of
// corners NW, NE, SE, SW (seen from the rest of the cell).
vec2 edge_out(int i) {
	// Local, not global: Godot 4.5 leaks a global const array's initializer on each parse.
	const vec2 EDGE_OUT[4] = vec2[](vec2(0.0, -1.0), vec2(0.0, 1.0), vec2(-1.0, 0.0), vec2(1.0, 0.0));
	return EDGE_OUT[i];
}

// The four bytes of a word, the lowest first.
vec4 bytes_of(int word) {
	return vec4(ivec4(word, word >> 8, word >> 16, word >> 24) & ivec4(255));
}

// Texels from texel `t` of a cell's face to its N, S, W or E edge (`e` 0 to 3).
int edge_distance(ivec2 t, int e) {
	int d = e < 2 ? t.y : t.x;
	return (e & 1) == 0 ? d : int(CELL_TEXELS) - 1 - d;
}
vec2 corner_out(int i) {
	// Local, not global: Godot 4.5 leaks a global const array's initializer on each parse.
	const vec2 CORNER_OUT[4] = vec2[](vec2(-0.7071, -0.7071), vec2(0.7071, -0.7071), vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071));
	return CORNER_OUT[i];
}

// The contour round the things of voxels (VoxelContour): a strip along a sharp edge has flag bit CONTOUR
// (MeshFaces.CONTOUR) on material 63; its UV2.y holds the way the unseen face looks, the views it is shown in from
// bit CONTOUR_LOOKS up and bit CONTOUR_STEPPED (VoxelContour.DOWN, LOOKS, STEPPED).
const int CONTOUR = 512;
const int CONTOUR_DOWN = 8;
const int CONTOUR_LOOKS = 16;
const int CONTOUR_STEPPED = 512;
// How bright the line is against the voxels it runs along, and where its edge is turned to the sun or the moon (the
// user's pick, 2026-12-22).
const float CONTOUR_DARK = 0.57;
const float CONTOUR_LIT = 0.78;
// Toward a torch, a fire or a lamp the line gleams in its light: the thing's own colour and this much more (linear),
// so a dark thing shows its shape at night and a pale one hardly gets brighter.
const float CONTOUR_OWN = 1.6;
const float CONTOUR_GLEAM = 0.22;

varying vec3 world_pos;
varying vec3 world_normal;
varying flat vec2 packed;
varying float clouds;
// How much brighter a torch or a fire lights this than sea_bright left its colour (sea_undo).
varying vec3 lamp_gain;

bool is_drift(float packed_tile, vec2 uv) {
	return int(round(packed_tile)) % 64 == NO_MATERIAL && uv.x > 2.5;
}

bool is_contour(float packed_tile) {
	int word = int(round(packed_tile));
	return word % 64 == NO_MATERIAL && ((word / 16384) & CONTOUR) != 0;
}

// Where the point is drawn (its sheared x and z), and the pixel of the picture it is on, for the dither of the light
// rings (as light_texel's, fragment to light).
varying vec2 light_xz;
varying vec2 light_at;
// How much this texel of snow glitters now, 0..1: lit by the sun or the moon in light()
// (fragment to light), none in shadow.
varying float glint;
// How much this texel is snow in clear sun (snow_sun), 0..1: light() lifts its shades.
varying float snow_lit;
// On a snowdrift: xz the way its facet leans (world, the length its steepness, see the
// fragment's drifts), y 1; zero elsewhere. light() shades the side turned from a torch or
// a fire by it (the mesh's normals point up). On a strip of the contour: xz the way out of
// the thing over its edge, y 2 along a side, 3 along a top; light() makes it gleam by it.
varying vec3 drift_lean;

// Texels from the point `p` of a face looking along `n` that the layers leave out to the
// nearest edge of its cell where the rock's section they fill it with ends, 99 for none or
// a face not along an axis (a slope, a diagonal wall); below 0 where no section shows at
// the point itself: the line of sight from there comes to an open cell (layer_fills).
// The section ends at a cell beside that is open, or that the layers keep (its own face
// shows), or whose line of sight comes to an open cell (a hollow shows there). Edges
// farther than SECTION_RIM are not looked at (each look follows a line of sight), none at
// all when only the section itself is asked for (`alone`).
float section_rim(vec3 p, vec3 n, float dither, bool alone) {
	vec3 an = abs(n);
	vec3 u = an.x > 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 v = an.y > 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	vec3 inside = p / CELL - n * 0.01;
	vec3 cell = floor(inside);
	vec2 t = floor(vec2(dot(inside - cell, u), dot(inside - cell, v)) * CELL_TEXELS);
	float best = 99.0;
	// The point itself (0), then the four edges, the nearer of each pair first: once one is found the farther needs
	// no look.
	bool edges = !alone && max(an.x, max(an.y, an.z)) >= 0.9;
	for (int k = 0; k < 5; k++) {
		float low = k < 3 ? t.x : t.y;
		float high = CELL_TEXELS - 1.0 - low;
		bool at_low = (low < high) == ((k & 1) == 1);
		float d = at_low ? low : high;
		if (k > 0 && (!edges || d >= min(best, SECTION_RIM))) {
			continue;
		}
		vec3 q = p - n * 0.01 + (k < 3 ? u : v) * (k == 0 ? 0.0 : (at_low ? -CELL : CELL));
		if (!layer_fills(q, dither, k > 0)) {
			if (k == 0) {
				return -1.0;
			}
			best = d;
		}
	}
	return best;
}

// How bright the rock's section is at a texel of the screen's plane with this `dither` (bayer4), `frag` the pixel
// of a screen `size`: 1 round the middle, down to 0 toward the corners (SECTION_NEAR,
// SECTION_FAR), in dithered steps fixed to the world.
float section_fade(float dither, vec2 frag, vec2 size) {
	float d = length(frag - size * 0.5) / max(length(size * 0.5), 1.0);
	float v = (1.0 - clamp((d - SECTION_NEAR) / (SECTION_FAR - SECTION_NEAR), 0.0, 1.0)) * SECTION_STEPS;
	return (floor(v) + (dither < fract(v) ? 1.0 : 0.0)) / SECTION_STEPS;
}

// The texel at `p` of a slanted face with normal `n` laid in its own plane (not wrapped to the tile): x along its
// level line, to the right seen from outside; y down it (on an upright face, down the
// height, as on a straight wall). Its texels keep their size on screen, as a flat top's
// (one a pixel in the view the camera rests at, rest_ground), not stretched to the slope's
// true length: a slope is unrolled cell by cell, a cell's run down it taking the whole
// number of texels nearest to the rows it covers on screen, so the courses of a roof's
// tiles or a ramp's bricks run along it and start at a cell's edge the same way in each.
vec2 plane_uv(vec3 p, vec3 n) {
	float hl = length(n.xz);
	vec2 hn = hl > 0.001 ? n.xz / hl : vec2(0.0, 1.0);
	float u = dot(p.xz, vec2(hn.y, -hn.x)) * TEXELS;
	float v = -p.y * TEXELS;
	if (abs(n.y) >= 0.1) {
		// Down the slope, and what a unit of it covers on the ground of the rest view.
		vec3 down = vec3(hn.x * abs(n.y), -hl, hn.y * abs(n.y));
		float shown = length(down.xz + rest_view.xy * (rest_view.z * down.y));
		float course = max(1.0, round(CELL_TEXELS / abs(n.y) * shown));
		v = dot(p.xz, hn) / CELL * course;
	}
	return floor(vec2(u, v));
}

// The rock's section at texel `st`: stone in blocks of tones, a texel here and there a
// tone off, darkened by `fade` (section_fade).
vec3 section_stone(vec2 st, float fade) {
	float block = 0.0;
	float speck = 0.0;
	for (int k = 0; k < 2; k++) {
		block = speck;
		speck = hash12(k == 0 ? floor(st / SECTION_GRAIN) : st + 17.0);
	}
	float k = floor(block * 3.0);
	k = clamp(k + (speck < 0.08 ? -1.0 : (speck > 0.94 ? 1.0 : 0.0)), 0.0, 2.0);
	float tone = k < 0.5 ? SECTION_TONES.x : (k < 1.5 ? SECTION_TONES.y : SECTION_TONES.z);
	return SECTION * tone * fade;
}

// The cracks of a decayed block's face (building decay; `t` its texel, 8 by 8): one
// down from a texel of its top edge, a step aside now and then, 4 to 8 texels long, then
// a shorter one in from its left edge, then one up from its bottom edge (`count` 1..3, the
// crack's step; 1 also a laid pattern's crack of wear, see wear_mark); dark in the crack, a
// shade darker beside it. Each face of each cell its own (`pos` on the face, `n` its normal).
float crack_mark(ivec2 t, vec3 pos, vec3 n, int count) {
	float seed = hash13(floor(pos / CELL - n * 0.1) + n * 3.7);
	float shade = 1.0;
	for (int k = 0; k < count; k++) {
		ivec2 p = k == 0 ? t : (k == 1 ? ivec2(t.y, t.x) : ivec2(t.x, 7 - t.y));
		float s = 0.0;
		int x = 0;
		int len = 0;
		// Where it starts (-2), how long it is (-1), then its texels.
		for (int y = -2; y < 8; y++) {
			float r = hash12(y == -2 ? vec2(seed * 131.0, float(k) * 17.0 + 3.0) : (y < 0 ? vec2(seed, 5.0 + 4.0 * float(k))
				: vec2(s * 57.0 + float(y), float(k) + 1.0)));
			if (y == -2) {
				s = r;
				x = 1 + int(s * 6.0);
			} else if (y < 0) {
				len = (k == 0 ? 4 : 1 + k) + int(r * (k == 0 ? 5.0 : 3.0));
			} else if (y > 0) {
				x = clamp(x + (r < 0.3 ? -1 : (r > 0.7 ? 1 : 0)), 0, 7);
			}
			if (y == p.y && y < len) {
				int off = abs(p.x - x);
				shade = min(shade, off == 0 ? 0.42 : (off == 1 ? 0.88 : 1.0));
			}
		}
	}
	return shade;
}

// The marks of wear over texel `f` of a laid pattern's face (`f` counts the face's texels,
// not wrapped to its tile; `salt` tells the faces apart), as a factor of its colour, by the
// kind of wear (WEAR_WOOD, WEAR_TILE, WEAR_STONE). `joint`: the texel is one of the
// pattern's dark lines (a gap of boards, a joint of setts, a course of tiles), `below_joint`
// the texel under such a line (an edge of a board, a tile, a stone). Every mark is in whole
// texels: a texel here and there a shade off, broad patches dithered at their edges (stains,
// faded or worn spots, lichen), chips off an element's edge, and by kind knots and grain in
// wood, moss in the joints of stone and tiles; its cracks are building decay's (crack_mark,
// one now and then). `age` the block's age: -0.5 new (hardly a mark), 1 fully worn (far more of
// every mark), more on a block cracked by building decay.
vec3 wear_mark(int kind, vec2 f, float salt, bool wall, bool joint, bool below_joint, float age) {
	bool wood = kind == WEAR_WOOD;
	bool roof_tile = kind == WEAR_TILE;
	bool lime = kind == WEAR_LIME;
	bool metal = kind == WEAR_METAL;
	float old = max(age, 0.0);
	// A random number of the texel.
	float r = hash12(f + salt * 13.0 + 3.0);
	vec3 k = vec3(r < 0.03 + 0.05 * age ? 0.93 : (r > 0.98 ? 1.05 : 1.0));
	// Broad patches, dithered at their edges: first dark ones, then pale or worn ones, and moss in the joints of stone.
	// Past the age of a road (0) their colour goes farther from white as well. That and past how much of a noise they lie,
	// in hundredths, four to a word (as BORDERS): two for each kind of wear, then the moss and the lichen in tiles' joints.
	const int PATCHES[12] = int[](
		// Dark wet or weathered wood, greyed sun-bleached one; lichen on tiles in pale green-yellow patches, faded ones.
		91 | 89 << 8 | 87 << 16 | 74 << 24, 105 | 104 << 8 | 106 << 16 | 76 << 24,
		97 | 102 << 8 | 88 << 16 | 76 << 24, 105 | 104 << 8 | 102 << 16 | 77 << 24,
		// Damp dark stone, worn pale spots; lime yellowed, greyed; tarnish.
		92 | 93 << 8 | 95 << 16 | 76 << 24, 105 | 105 << 8 | 105 << 16 | 77 << 24,
		95 | 93 << 8 | 87 << 16 | 70 << 24, 94 | 95 << 8 | 97 << 16 | 72 << 24,
		89 | 87 << 8 | 87 << 16 | 70 << 24, 94 | 93 << 8 | 95 << 16 | 76 << 24,
		86 | 100 << 8 | 72 << 16 | 70 << 24, 90 | 104 << 8 | 78 << 16 | 76 << 24);
	for (int i = 0; i < 3; i++) {
		if (i == 2 && !(joint && kind == WEAR_STONE)) {
			continue;
		}
		vec2 at = f / (TEXELS * 4.0) + salt * 0.37;
		float spot = noise_at(at * (i == 0 ? 1.0 : (i == 1 ? 1.7 : 2.3)) + (i == 0 ? vec2(0.0) : (i == 1 ? vec2(0.43, 0.19) : vec2(0.7)))) + (bayer4(f) - 0.5) * 0.06;
		vec4 patch = bytes_of(PATCHES[i == 2 ? 10 : (i == 0 && roof_tile && joint ? 11 : 2 * (kind - WEAR_WOOD) + i)]) * 0.01;
		if (i == 1 && roof_tile && spot < 0.2 + 0.08 * old) {
			// Soot-dark tiles.
			patch = vec4(0.93, 0.93, 0.93, -9.0);
		}
		if (spot > patch.w - (i == 0 ? 0.2 : 0.14) * age) {
			k *= i == 2 ? patch.rgb : 1.0 - (1.0 - patch.rgb) * (1.0 + 0.9 * old);
		}
	}
	// That of the lime's run of rain, the metal's plate or the chip under a joint.
	float part = hash12(floor(f / (lime ? vec2(7.0, 40.0) : (metal ? vec2(8.0) : vec2(2.0, 1.0)))) + (lime ? salt * 3.0 + 61.0 : (metal ? salt * 5.0 + 19.0 : salt + 41.0)));
	if (lime) {
		// On a wall runs of rain, from a joint down, broken toward their ends.
		vec2 grid = vec2(7.0, 40.0);
		float share = 0.12 + 0.14 * age;
		if (wall && part < share) {
			float h = part / share;
			vec2 q = f - floor(f / grid) * grid - vec2(1.0 + floor(fract(h * 37.0) * 4.0), 8.0 * floor(fract(h * 91.0) * 2.0));
			float long = 9.0 + floor(fract(h * 53.0) * 20.0);
			if (q.y >= 0.0 && q.y < long && (q.x == 0.0 || (q.x == 1.0 && q.y < 0.6 * long)) && (q.y < 0.65 * long || mod(f.x + f.y, 2.0) < 0.5)) {
				k *= 1.0 - vec3(0.11, 0.11, 0.17) * (1.0 + 0.9 * old);
			}
		}
		// Come off down to the grey stone, the coat's edge in shade above, lit below: how far off it is a texel above and
		// here, over 0 where the stone shows.
		vec2 off = vec2(0.0);
		for (int i = 0; i < 4; i++) {
			vec2 at = f - vec2(0.0, i < 2 ? 1.0 : 0.0);
			bool fine = (i & 1) == 0;
			float n = noise_at(at / (TEXELS * (fine ? 2.7 : 7.3)) + salt * (fine ? 0.53 : 0.29) + (fine ? 0.0 : 0.4));
			off = fine ? vec2(off.y, n) : vec2(off.x, off.y + 0.9 * n + 0.04 * hash12(floor(at / 2.0) + salt) - 1.34 + 0.12 * age);
		}
		bool above = off.x > 0.0;
		return off.y > 0.0 ? vec3(0.8, 0.79, 0.77) * (above ? 1.0 : 0.84) * (r > 0.8 ? 0.95 : 1.0) : k * (above ? 1.06 : 1.0);
	}
	if (metal) {
		// Each plate of its own tone, a dent or a scratch on some.
		k *= mix(0.92, 1.05, part);
		vec2 q = f - floor(f / 8.0) * 8.0;
		float n = fract(part * 113.0);
		vec2 d = q - (vec2(3.0) + floor(2.0 * fract(part * vec2(37.0, 71.0))));
		if (n < 0.1 + 0.08 * age) {
			float lit = d.x + d.y;
			return k * (dot(abs(d), vec2(1.0)) > 2.5 || max(abs(d.x), abs(d.y)) > 1.5 ? 1.0 : (lit < 0.0 ? 0.76 : (lit > 0.0 ? 1.13 : 0.92)));
		}
		float along = d.x + d.y * (n < 0.15 ? 1.0 : 2.0);
		return n < 0.2 + 0.1 * age && q.y >= 1.0 && q.y <= 6.0 && q.x >= 1.0 && q.x <= 6.0 ? k * (along == 0.0 ? 1.12 : (along == 1.0 ? 0.88 : 1.0)) : k;
	}
	if (wood && !joint) {
		// Streaks of grain along the boards, now and then a knot.
		k *= hash12(vec2(floor(f.x / 5.0), f.y) + salt) < 0.05 + 0.04 * old ? 0.94 : 1.0;
		k *= hash12(f + salt + 77.0) > 0.997 ? 0.7 : 1.0;
	}
	// Chips off an element's edge: a texel or two under a joint gone dark.
	return below_joint && part < (roof_tile ? 0.03 : 0.04) + 0.14 * age ? k * 0.7 : k;
}

// The colour `col` of a wooden thing's voxel on board `board` of it (its colour's alpha in bytes, VoxelBoards), `m` its place
// on the model in voxels, `n` its face's way out, `own` a number of the thing's own from 0 to 1, by the place it stands at,
// `worn` how old it is (0 new, 1 fully worn), `open` whether it stands under the open sky.
vec3 board_look(vec3 col, int board, vec3 m, vec3 n, float own, float worn, bool open) {
	int way = board / 64;
	bool iron = way == 0;
	vec3 an = abs(n);
	ivec3 v = ivec3(floor(m - n * 0.5 + 0.02));
	ivec2 f = an.x > 0.5 ? v.yz : (an.y > 0.5 ? v.xz : v.xy);
	int plane = an.x > 0.5 ? v.x : (an.y > 0.5 ? v.y : v.z);
	int first = board % 64 - 1;
	// Random numbers of the thing's own: how light, how warm and how marked its wood is, or (z) how light its iron.
	vec3 mine = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		vec2 by = i == 0 ? vec2(173.0, 3.0) : (i == 1 ? vec2(311.0, 11.0) : (iron ? vec2(137.0, 5.0) : vec2(71.0, 29.0)));
		mine = vec3(mine.yz, hash12(vec2(own * by.x, by.y)));
	}
	// Those of the iron's voxel and of the two by two round it, or (y) of the board.
	vec2 r = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		r = vec2(r.y, hash13(i == 0 ? vec3(v) + own * 31.0 : (iron ? vec3(v / 2) + own * 47.0
			: vec3(float(first) + 0.5, float(plane) * 1.7 + dot(n, vec3(3.0, 5.0, 7.0)), own * 97.0))));
	}
	// A board's marks lie each on its own stretch of it.
	int along = (way == 2 ? f.y : f.x) + 256 + int(fract(r.y * 53.0) * float(BOARD_WIDE));
	// That of the iron's texel, or of the damp at the foot of the wood; then of the mark on the board.
	vec2 h = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		h = vec2(h.y, hash12(i == 1 ? vec2(float(along / BOARD_WIDE), r.y * 211.0)
			: (iron ? vec2(f) + own : vec2(float(an.x > 0.5 ? v.z : v.x), own * 57.0))));
	}
	if (iron) {
		// A tone of the thing's own, rust in specks and patches as it ages.
		return r.x * 0.6 + r.y * 0.4 < worn * (open ? 0.62 : 0.4) - 0.08 ? col * mix(vec3(1.25, 0.82, 0.6), vec3(1.02, 0.66, 0.48), h.x) + vec3(0.03, 0.0, 0.0)
			: col * mix(0.9, 1.1, mine.z);
	}
	int across = ((way == 2 ? f.x : f.y) - first + 4 * BOARD_ROWS) % BOARD_ROWS;
	// The thing's own tone: lighter or darker, warmer or greyer; fresh wood is light and yellow, old wood grey, most of
	// all where the rain falls on it.
	vec3 k = mix(vec3(0.86), vec3(1.08), mine.x) * mix(vec3(1.04, 1.0, 0.92), vec3(0.95, 1.0, 1.09), mine.y)
		* mix(vec3(1.07, 1.05, 0.98), vec3(1.0), smoothstep(0.0, 0.3, worn));
	float grey = worn * (open ? 0.34 : 0.12);
	col = mix(col, vec3(dot(col, vec3(0.36, 0.4, 0.24))), grey) * (1.0 - 0.08 * worn);
	// Damp by the ground, the more the older.
	k *= open && an.y < 0.5 && m.y < min(1.0 + 2.0 * h.x, 3.0) && h.x < worn * 1.2 ? vec3(0.8, 0.88, 0.74) : vec3(1.0);
	// The board's.
	k *= r.y < 0.1 ? 0.86 : (r.y < 0.38 ? 0.94 : (r.y < 0.82 ? 1.0 : (r.y < 0.95 ? 1.06 : 1.13)));
	float share = mix(BOARD_MARKS.x, BOARD_MARKS.y, mine.z) * mix(0.55, 1.6, worn);
	if (way == 3 || across >= BOARD_TALL || h.y >= share) {
		return col * k;
	}
	float mark_at = h.y / share;
	int x = along % BOARD_WIDE;
	x = fract(mark_at * 77.0) < 0.5 ? x : BOARD_WIDE - 1 - x;
	vec4 mark = texelFetch(terrain_atlas, ivec2(int(mark_at * 32.0) * BOARD_WIDE + x, MARKS_BOARDS + across), 0);
	return mark.a > 0.9 ? mark.rgb : col * k * mark.rgb * (255.0 / 128.0);
}

// The way a line of the contour a pixel wide goes out of the thing on the picture (x right, y up), for an edge along
// `along` with the face `unseen` beside it: a pixel aside, or up or down where the line is flatter than steep.
vec2 contour_way(vec3 along, vec3 unseen, vec2 right) {
	vec2 run = shear(along).xz;
	vec2 away = shear(unseen).xz;
	vec2 o = vec2(dot(run, view_up), -dot(run, right));
	o *= o.x * dot(away, right) + o.y * dot(away, view_up) < 0.0 ? -1.0 : 1.0;
	return abs(o.y) > abs(o.x) * 0.99 ? vec2(0.0, sign(o.y)) : vec2(sign(o.x), 0.0);
}

void vertex() {
	if (is_drift(UV2.x, UV)) {
		// The mound stands on the top of its cell and is lower than a cell.
		float base = floor(VERTEX.y / CELL + 0.01) * CELL;
		VERTEX.y = base + (VERTEX.y - base) * drift_size();
		// Its normals point straight up, but the mound's flattening scale (MultiMesh)
		// squashed them to a short, tilted vector: it took no snow (not a top) and the
		// sun's light as on a slope turned away, a grey violet unlike the snow round it.
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
	world_pos = VERTEX;
	world_normal = NORMAL;
	packed = UV2;
	// A thing of voxels (a placed thing, a dropped one: no material, not a drift) sways
	// aside in the heat over sand and the sea, row by row of the picture, its foot most
	// (heat_sway); the ground itself trembles by its texels (see fragment).
	if (heat_ground > 0.0 && int(round(UV2.x)) % 64 == NO_MATERIAL && !is_drift(UV2.x, UV)) {
		vec3 foot = MODEL_MATRIX[3].xyz;
		float s = heat_sway(VERTEX, foot, VERTEX.y - foot.y, game_time) / TEXELS;
		VERTEX.xz += vec2(-view_up.y, view_up.x) * s;
	}
	// A light the view in layers does not keep (layer_keeps_light, by the cell it is in) loses its flag and is thinned out as
	// the building is; one that keeps it is drawn whole. A druse (both flags) is a part of its chunk's mesh, so where in
	// its cell the vertex lies is in UV (ModelCells.ways).
	if (layer_view.x > 0.5) {
		int word = int(round(UV2.x));
		int marks = word % 64 == NO_MATERIAL ? (word / 16384) & (ROOM_VOXEL | LIGHT_VOXEL) : 0;
		if ((marks & LIGHT_VOXEL) != 0) {
			float high = round(UV.y / 8.0);
			vec3 place = marks == LIGHT_VOXEL ? MODEL_MATRIX[3].xyz + vec3(0.0, 0.5 * CELL, 0.0)
				: world_pos - vec3(UV.x, high / 8.0 - 0.5, UV.y - high * 8.0) * CELL;
			if (!layer_keeps_light(place)) {
				packed.x -= float(16384 * marks);
			}
		}
	}
	// The ground is drawn aside for its smooth outlines, corner by corner (a chunk's meshes lie at the world's origin), a
	// thing whole with the ground under it. Everything told of the place goes by world_pos, the cells as they are.
	vec3 aside = ground_way(MODEL_MATRIX[3].xyz == vec3(0.0) ? VERTEX : MODEL_MATRIX[3].xyz);
	VERTEX = shear(VERTEX + aside);
	light_xz = VERTEX.xz;
	if (is_contour(UV2.x)) {
		// A strip of a thing's contour (VoxelContour): its outer corners go a pixel out of the thing on the screen
		// where the view sees the one face at its edge and not the other; else it keeps no width. None on the
		// always-on screen, which draws outlines of its own.
		int word = int(UV2.y + 0.5);
		bool foot = (word & CONTOUR_DOWN) != 0;
		float way = float(word & 7) * PI * 0.25;
		vec3 seen = normalize(NORMAL);
		vec3 unseen = normalize(mat3(MODEL_MATRIX) * (foot ? vec3(0.0, -1.0, 0.0) : vec3(sin(way), 0.0, -cos(way))));
		vec2 right = vec2(-view_up.y, view_up.x);
		vec3 to_eye = vec3(0.0, 1.0, 0.0) - vec3(view_up.x, 0.0, view_up.y) * (view_slope / view_squash);
		// How the view looks past the edge, in eighths of a turn off straight over it: the bit of VoxelContour.LOOKS.
		bool top = seen.y > 0.5;
		vec2 over = top ? unseen.xz : -seen.xz;
		float look = clamp(round(atan(dot(over, right), dot(over, view_up)) / (PI * 0.25)), top ? -2.0 : -1.0, top ? 2.0 : 1.0);
		bool shown = !IN_SHADOW_PASS && view_slope > 0.01 && aod_flat <= 0.0 && (word & (CONTOUR_LOOKS << int(look + 2.5))) != 0
			&& dot(seen, to_eye) > 0.02 && dot(unseen, to_eye) < 0.02;
		// Of two strips a step apart (VoxelContour.STEPPED) one only at another tilt than the usual.
		shown = shown && ((word & CONTOUR_STEPPED) == 0 || (foot ? view_slope < 1.01 : view_slope > 0.99));
		float px = shown ? 1.0 / TEXELS : 0.0;
		vec3 along = cross(seen, unseen);
		// Where the thing ends too, its outline turns a corner: on along the seen face if the face at the end is seen,
		// else along the unseen one. If the line goes out another way from there, the strip goes a little past its
		// end, or in a view aslant the corner is left open.
		vec3 end = along * UV.y;
		bool on = dot(end, to_eye) > 0.02;
		vec2 o = vec2(0.0);
		vec2 next = vec2(0.0);
		for (int k = 0; k < 2; k++) {
			o = next;
			next = contour_way(k == 0 ? along : (on ? seen : unseen), k == 0 || on ? unseen : end, right);
		}
		VERTEX.xz += (right * o.x + view_up * o.y) * (UV.x * px);
		if (next != o) {
			VERTEX.xz += normalize(shear(along).xz) * (UV.y * 0.45 * px);
		}
		// Behind it, over the wall it stands against; under it, on the ground before its foot; beside it, a little
		// under its own height, so what stands flush with it covers the line.
		VERTEX.y += (o.y > 0.5 ? 0.5 / max(view_slope, 0.3) + 0.15 : (foot ? 0.25 : -0.25)) * px;
		// Softer on the side of the sun or the moon (sun_view, on the ground).
		vec2 light_way = right * sun_view.x + view_up * sun_view.y;
		COLOR.rgb *= mix(CONTOUR_DARK, CONTOUR_LIT, smoothstep(0.0, 0.2, dot(unseen.xz, light_way) / max(length(light_way), 0.001)));
		// For the lamps' light (drift_lean).
		UV = unseen.xz;
		packed.y = top ? 3.0 : 2.0;
		// No top, so no snow, hoarfrost or fallen leaves lie on it; and it is cut away with the voxels it runs along,
		// not with the cell past their edge.
		world_normal = vec3(-view_up.x, 0.0, -view_up.y);
		world_pos -= (seen + unseen) * 0.02;
	}
}

// The leaves fallen round `xz`: x how much of the land there lies under crowns that shed them, 0..1 (the roof map's g over 0,
// blended between the columns' middles), y their kind, from red (0) to yellow (1; RoofMap.KINDS).
vec2 fallen_there(vec2 xz) {
	vec2 q = xz / CELL - 0.5;
	vec2 a = floor(q);
	q -= a;
	vec2 found = vec2(0.0);
	for (int k = 0; k < 4; k++) {
		vec2 o = vec2(float(k >> 1), float(k & 1));
		float kind = floor(column(a + o).g * 63.75 + 0.01);
		vec2 near = mix(1.0 - q, q, o);
		found = vec2(found.x + near.x * near.y * min(kind, 1.0), max(found.y, kind));
	}
	return vec2(found.x, (found.y - 1.0) / 62.0);
}

vec3 tile_texel(int tile, ivec2 t) {
	return texelFetch(terrain_atlas, ivec2(tile % ATLAS_COLUMNS, tile / ATLAS_COLUMNS) * int(TEXELS) + t, 0).rgb;
}

// The texel of a face at `p`, normal `n`: x and z on tops, across and down on walls.
vec2 face_texel(vec3 p, vec3 n) {
	return floor(TEXELS * (abs(n.y) > 0.5 ? p.xz : vec2(abs(n.x) > 0.5 ? p.z : p.x, -p.y)));
}

// Lays the courses of a wall (bricks, blocks, boards) round the edges of its cells: moves the texel `tm` of the tile `drawn`
// (the material's three, its top's, its sides' and its underside's). Walls to the east and the west (`aside`) go half a
// brick on (but not `blocks`, WEAR_BLOCK, whose tops have pictures of their own), so that round a corner a whole brick of one shows its end on the other. Along an open edge of a top (`edges`, as
// in UV2.x) lies the first course of the wall under it, folded over; `level`: how high the top is, in texels. The course to
// the north or the south goes through at a corner. The joint at the end of a course is left out where the wall ends.
void bond(inout ivec2 tm, inout int drawn, int edges, bool blocks, bool aside, int level) {
	ivec2 at = tm & ivec2(7);
	// The open edges, a bit each: N, S, W, E.
	int open = (edges ^ (edges >> 1)) & 0x55;
	open = (open | (open >> 1)) & 0x33;
	open = (open | (open >> 2)) & 15;
	if (blocks) {
		if (drawn % 3 == 1) {
			tm.x -= at.x == 7 && open > 7 ? 1 : 0;
		} else if (drawn % 3 == 0) {
			// One of the pictures of slabs whose joints meet those of the walls at these edges (as a tile of the atlas).
			ivec2 slab = ivec2(open + ((tm.x & 8) << 1), ((tm.y >> 3) & 1) + ((-level >> 2) & 2)) * 8 + at;
			drawn = (ATLAS_ROWS + ATLAS_MARKS - 2 + (slab.y >> 4)) * ATLAS_COLUMNS + (slab.x >> 4);
			tm = slab & ivec2(15);
		}
		return;
	}
	if (drawn % 3 == 1) {
		tm.x = (tm.x + (aside ? 4 : 0) - (at.x == 7 && open > 7 ? 1 : 0)) & 15;
	} else if (drawn % 3 == 0) {
		// The open edge whose course the texel is in, north and south first.
		int e = at.y < 4 && (open & 1) != 0 ? 0 : (at.y > 2 && (open & 2) != 0 ? 1
				: (at.x < 4 && (open & 4) != 0 ? 2 : (at.x > 2 && open > 7 ? 3 : 4)));
		if (e < 4) {
			int deep = e < 2 ? at.y : at.x;
			// To the south and the east the joint inside is the last one of the course beside, a texel farther in.
			deep = (e & 1) == 0 ? deep : (deep == 3 ? 3 : min(7 - deep, 2));
			int along = e < 2 ? tm.x : tm.y + 4;
			bool ends = e < 2 && at.x == 7 && open > 7;
			tm = ivec2(along - (ends ? 1 : 0), deep - level) & ivec2(15);
			drawn++;
		}
	}
}

// Patches on bare ground by the material's `ground` kind: damp and dry soil with
// pebbles, dunes on sand, moss and lichen on rock. Multiplies the tile colour. `spots` are two of its patches
// (ground_patch by the material's number and by that and 7).
vec3 ground_tones(int kind, vec2 spots, vec2 wt) {
	float speck = hash12(wt + 13.0);
	// Over the first and under the second its patches are of these colours, and its specks where there are any.
	vec2 ends = vec2(0.66, 0.3);
	vec3 high = vec3(0.84, 0.82, 0.8);
	vec3 low = vec3(1.08, 1.06, 1.02);
	vec3 specks = vec3(1.3, 1.3, 1.36);
	bool speckled = speck > 1.0 - 0.05 * spots.y;
	if (kind == GROUND_SAND) {
		ends = vec2(0.64, 0.34);
		high = vec3(1.05, 1.04, 1.02);
		low = vec3(0.93, 0.92, 0.9);
		specks = vec3(0.78, 0.76, 0.74);
		speckled = speck > 0.992;
	} else if (kind == GROUND_ROCK) {
		ends = vec2(0.65, 0.3);
		high = vec3(0.9, 1.0, 0.82);
		low = vec3(1.06);
		specks = vec3(0.84, 0.98, 0.72);
		speckled = spots.y > 0.72 && speck > 0.55;
	}
	vec3 k = spots.x > ends.x ? high : (spots.x < ends.y ? low : vec3(1.0));
	return speckled ? k * specks : k;
}

// Moves the texel `tm` of the tile of a wall of natural ground of `kind`, so that the tile does not repeat, and gives the
// factor of its colour for the layer of ground it lies in. Layers go by height and bend along the wall, the same on both
// sides of a valley, and the tile with them; one tile in two is mirrored. `p` is the texel's place in the world, `face`
// that on the face in texels.
vec3 wall_layer(int kind, vec3 p, vec2 face, inout ivec2 tm) {
	float bend = floor((noise_at(vec2(floor((p.x + p.z) * TEXELS) / (TEXELS * 30.0), 0.37)) - 0.5) * 20.0);
	bool basalt = kind == MARKS_BASALT;
	vec2 at = floor(face / TEXELS) + 3.0;
	if (basalt) {
		// Each of the tile's three columns (joints at 4, 9 and 14) is moved by its own.
		float x = face.x + 2.0;
		at = vec2(floor(x / TEXELS) * 3.0 + floor(mod(x, TEXELS) / 5.4), 7.0);
	}
	float own = hash12(at);
	if (basalt) {
		face.y += floor(own * TEXELS);
	} else {
		tm.x = own < 0.5 ? int(TEXELS) - 1 - tm.x : tm.x;
		face.y += ((1 << kind) & MARKS_CAPPED) == 0 ? bend : 0.0;
	}
	tm.y = int(face.y) & (int(TEXELS) - 1);
	return texelFetch(terrain_atlas, ivec2(int(floor(p.y * TEXELS) + bend) & 255, MARKS_LAYERS + kind), 0).rgb * (255.0 / 128.0);
}

// The mark in the square of `grid` (MARKS_LARGE, MARKS_SMALL) round `w`, its picture `size` texels a side: its middle
// and a number of its own from 0 to 1, or -1 where the square has none.
vec3 mark_near(vec2 w, vec3 grid, float size, float salt) {
	vec2 sq = floor(w / grid.x);
	float share = mix(grid.y, grid.z, hash12(floor((sq + 0.5) * grid.x / MARKS_STRETCH) + 41.0));
	float h = hash13(vec3(sq, salt));
	if (h >= share) {
		return vec3(0.0, 0.0, -1.0);
	}
	h /= share;
	return vec3(sq * grid.x + floor((grid.x - size + 1.0) * vec2(fract(h * 37.0), fract(h * 91.0))) + size * 0.5, h);
}

// The mark of natural ground of `kind` over the texel at `w` (its place on its face in texels), a small one only where no
// large one lies: where its alpha is 1 it has a colour of its own (a stone, a root), else it is a factor of the ground's (a
// crack, a stain). `p` is the texel's place in the world, `n` its normal. (One loop, and no colour held meanwhile: here the
// shader holds the most at once, and an Adreno has few registers: docs/systems/rendering/pitfalls.md.)
vec4 ground_marks(int kind, bool wall, vec2 w, vec3 p, vec3 n) {
	// Each plane of walls, each level of ground and the slopes of each way have marks of their own: none goes on over a
	// corner, a step or a crease, where it would break.
	float salt = float(kind) * 3.0;
	// What the ground falls over a step to the east and to the south.
	vec2 fall = vec2(0.0);
	if (wall) {
		vec3 an = abs(n);
		salt += 1.37 * floor(0.5 + (max(an.x, an.z) > 0.9 ? dot(p, sign(n) * step(0.9, an)) / CELL
				: dot(p.xz, normalize(n.xz)) / (CELL * 0.7071)));
		salt += dot(sign(floor(n * 4.0 + 0.5)), vec3(3.1, 5.3, 7.7));
	} else {
		vec3 sn = normalize(n);
		vec2 way = floor(sn.xz * 2.0 + 0.5);
		salt += way == vec2(0.0) ? 1.37 * ceil(p.y / CELL - 0.02) : dot(way, vec2(31.7, 57.3));
		fall = -sn.xz / max(sn.y, 0.2);
	}
	// A bed's pictures lie with their middle on a ridge, as they are drawn.
	float row = kind == MARKS_BED ? FURROW : 1.0;
	vec3 m = vec3(0.0);
	// The large mark over the texel (0), the small one there (1), and whether a large one lies where that is (2).
	for (int k = 0; k < 3; k++) {
		bool little = k == 1;
		int size = k == 0 ? 32 : 16;
		vec3 found = mark_near(k == 2 ? m.xy : w, little ? MARKS_SMALL : MARKS_LARGE, little ? 16.0 : 32.0, little ? salt : salt + 57.0);
		if (k < 2) {
			m = vec3(found.x, floor(found.y / row) * row, found.z);
			if (little && m.z < 0.0) {
				break;
			}
			if (little || m.z < 0.0) {
				continue;
			}
		} else if (found.z >= 0.0 && max(abs(found.x - m.x), abs(found.y - m.y)) <= 20.0) {
			break;
		}
		// The first texel of the row of its pictures, and how many large ones are in it.
		ivec2 at = ivec2(wall ? 128 : 0, MARKS_PICTURES + (kind - 1) * MARKS_TALL);
		int many = 4;
		if (kind >= MARKS_BED) {
			at.y = MARKS_LATER + (kind == MARKS_BED ? MARKS_TALL : 0);
			many = 8;
		} else if (!wall && (kind == MARKS_TURF || kind == MARKS_MOSS) && fract(m.z * 57.0) <= LAND_SHARE) {
			// One of the land's own, by the biome at its middle, if that has any.
			int b = int(land_of(floor(m.xy / CELL_TEXELS)).r * 255.0 + 0.5);
			int land = int(biome_tint_of(GRASS, b).a * 255.0 + 0.5);
			if (land > 0) {
				at.y = MARKS_LANDS + (land - 1) * MARKS_TALL;
				many = 8;
			}
		}
		at.y += size < 32 ? 32 : 0;
		at.x += int(fract(m.z * 7.0) * float(size < 32 ? many * 2 : many)) * size;
		// The texel's place from the mark's middle. On a slope the pictures keep their size on the screen (in the view the
		// camera rests at): what the ground falls over a step aside is as much farther down the picture.
		vec2 s = w - m.xy;
		s += rest_view.xy * (rest_view.z * dot(fall, s));
		// What is lit from above (its first texel says so) stands upright on the screen whichever way the camera looks.
		if (!wall && texelFetch(terrain_atlas, at, 0).a < 0.45) {
			s = vec2(dot(s, vec2(-rest_view.y, rest_view.x)), -dot(s, rest_view.xy));
		}
		ivec2 q = ivec2(floor(s + 1.0 / 64.0)) + size / 2;
		if (min(q.x, q.y) >= 0 && max(q.x, q.y) < size) {
			// One in two is mirrored. (Never by a ?: inside the fetch: tools/lint.py shader_branches.)
			q.x = fract(m.z * 513.0) < 0.5 ? size - 1 - q.x : q.x;
			vec4 c = texelFetch(terrain_atlas, at + q, 0);
			return c.a > 0.75 ? vec4(c.rgb, 1.0) : vec4(c.rgb * (255.0 / 128.0), 0.0);
		}
	}
	return vec4(1.0, 1.0, 1.0, 0.0);
}

// The kind of ore a material is by its `bits` (material_bits), from 1, or 0 for none.
int ore_kind(int bits) {
	int k = ((bits >> MARKS_SHIFT) & 31) - MARKS_ORES;
	return k >= 0 && k < ORES ? k + 1 : 0;
}

// Which of two grounds lies over the other at their border: the one of the higher number.
int border_rank(int m) {
	return (material_bits[m] & PRIORITY_MASK) * BORDER_STEP + m;
}

// The look of the borders of ground `m`.
int border_look(int m) {
	return ((material_bits[m] >> BORDER_SHIFT) & 7) | ((material_bits[m] >> BORDER_HIGH) & 8);
}

// How a border of a look strays: how far, in texels, its waves stray in all, how many texels a side its lumps are, how far on
// in the noise the next lump is looked up (little: long waves), and how far its single grains stray in all.
vec4 border_way(int look) {
	// (In tenths, four to a word: as numbers of their own they fill the phone's registers.)
	const int BORDERS[9] = int[](140 | 30 << 8 | 100 << 16, 130 | 10 << 8 | 32 << 16 | 4 << 24, 140 | 20 << 8 | 88 << 16 | 15 << 24,
		140 | 20 << 8 | 140 << 16 | 15 << 24, 130 | 10 << 8 | 44 << 16 | 35 << 24, 120 | 10 << 8 | 60 << 16 | 25 << 24,
		100 | 10 << 8 | 44 << 16 | 80 << 24, 140 | 10 << 8 | 17 << 16 | 35 << 24, 20 | 10 << 8 | 90 << 16 | 10 << 24);
	return bytes_of(BORDERS[look]) * 0.1;
}

// The metal of ore `kind` over the mark `c` of the rock (ground_marks). Its alpha is then ORE_METAL where the metal's own
// colour shows, which no tint is for; where the ore only stains the rock 2 over a colour of its own, -1 over a factor. `w` is
// the texel's place on its face in texels, `deep` how many texels in from the edge of its deposit it is (below 0 in the rock
// beside), `place` where it is on the land: some deposits are richer than others.
const float ORE_METAL = 3.0;
vec4 ore_over(vec4 c, int kind, bool wall, vec2 w, float deep, vec2 place) {
	ivec2 at = ivec2(floor(w)) & ivec2(ORE_WIDE - 1, ORE_TALL - 1);
	at += ivec2(wall ? ORE_WIDE : 0, MARKS_METAL + (kind - 1) * ORE_TALL);
	vec4 m = texelFetch(terrain_atlas, at, 0);
	float a = floor(m.a * 255.0 + 0.5);
	float rich = min(0.5 + (deep < 0.0 ? 0.08 : 0.1) * deep, 1.0);
	rich *= mix(0.6, 1.1, smoothstep(0.35, 0.65, ground_patch(place * 0.7, 61.0)));
	if (a >= 128.0) {
		return (a - 128.0) / 127.0 < rich ? vec4(m.rgb, ORE_METAL) : c;
	}
	return a > 0.0 && (a - 1.0) / 119.0 < rich ? vec4(c.rgb * m.rgb * (255.0 / 128.0), c.a > 0.5 ? 2.0 : -1.0) : c;
}

// Snow is not flat white: drifts in three soft tones, none of them pure white so the
// noon sun does not wash the field out, wind ripples a shade apart stretched along
// the wind, bluish hollows and a few glints.
// In clear sun (snow_sun) the snow's tones keep this share of their differences and
// move up to that plus SUN_SNOW_WHITE.
const float SUN_SNOW_SPREAD = 0.6;
const vec3 SUN_SNOW_WHITE = vec3(0.33, 0.32, 0.3);
// How a shade on snow in clear sun darkens each channel, for a shade that darkens by
// 1 - k: red most, blue least, so the snow's dark places go turquoise blue.
const vec3 SNOW_SHADE = vec3(1.45, 0.85, 0.7);
// Snow's lines on an open edge, multipliers of its colour: the outline away from the
// light (a soft blue grey), the line toward it
// (lighter: a rim lighter than the snow would not show), and the lift inside an outline
// (cool, not the warm one of other ground).
const vec3 SNOW_OUTLINE = vec3(0.56, 0.66, 0.76);
const vec3 SNOW_RIM = vec3(1.1, 1.11, 1.12);
const vec3 SNOW_LIT_LINE = vec3(0.8, 0.86, 0.92);
// How much the texel under a wall's fringe of snow takes the snow's outline.
const float SNOW_FOOT = 0.85;
// The shade of a snowdrift's foot (see the fragment's drifts).
const float DRIFT_FOOT = 0.76;
// How much lighter a drift's side toward the light is, and how much darker the side
// turned from it (see the fragment's drifts).
const float DRIFT_LIT = 0.1;
const float DRIFT_UNLIT = 0.3;
// The same for a torch's or a fire's light (light()).
const float DRIFT_LAMP_LIT = 0.25;
const float DRIFT_LAMP_UNLIT = 0.75;

// The share of the texels of snow on tops that glitter at a time (snow_color), and of
// those the share that are small stars.
const float GLINT_SHARE = 0.02;
const float GLINT_STARS = 0.12;
// How fast a glittering texel flares and fades with the camera still (per second).
const float GLINT_PACE = 0.2;
// How bright a star's arms are against its middle.
const float GLINT_ARM = 0.4;

// A shade `k` (below 1 darker) on snow, turned turquoise blue by how much the snow is
// in clear sun (`sun`).
vec3 snow_shade(float k, float sun) {
	return mix(vec3(k), clamp(1.0 - (1.0 - k) * SNOW_SHADE, 0.0, 1.5), sun);
}

// The colour of the snow at texel `wt`, by its drifts and its ripples there (`spots`, ground_patch), and in `gleam` how it
// glints, where it `shines` (on a top; the varying glint): a few of its texels flare and fade as the camera moves or turns,
// each along a way of its own, and slowly with it still; a few of the brightest are small stars, their four arms lit half as
// much. `eye` is the camera's place over the ground.
vec3 snow_color(vec2 wt, vec2 spots, vec2 eye, bool shines, out float gleam) {
	// Kept under 1 because the noon light adds up to more than 1 and the screen
	// encoding lifts bright tones further: 0.73 here is a near white on screen, the
	// hollows stay a light blue grey.
	vec3 c = spots.x > 0.62 ? vec3(0.73, 0.76, 0.82) : (spots.x < 0.36 ? vec3(0.64, 0.68, 0.77) : vec3(0.69, 0.72, 0.8));
	c *= spots.y > 0.6 ? vec3(1.06, 1.05, 1.03) : (spots.y < 0.4 ? vec3(0.94, 0.95, 0.98) : vec3(1.0));
	// The pale blue specks (0) come and go as the player walks or the camera turns, as the glints do: that of the texel
	// itself (1), then those of the four beside it.
	bool pale = false;
	float arms = 0.0;
	gleam = 0.0;
	float turn = atan(view_up.x, view_up.y) * 2.5;
	// What the numbers of the pale specks are told from those of the glints by, and the point and the pace they go by.
	vec3 seeds = vec3(101.0, 113.0, 127.0);
	vec2 seed = vec2(37.0, 139.0);
	vec2 from = player_pos.xz;
	float pace = GLINT_PACE * 0.5;
	for (int k = 0; k < 6; k++) {
		vec2 at = k < 2 ? wt : wt + edge_out((k + 2) & 3);
		// Three random numbers of the texel say when it flares and by which way of the camera, and one more of it and of that
		// time whether it does.
		vec2 along = vec2(hash12(at + seeds.x), hash12(at + seeds.y)) * 2.4 - 1.2;
		float t = game_time * pace + hash12(at + seeds.z) * 9.0 + dot(from, along) + turn;
		float n = hash12(at + floor(t) * seed.x + seed.y);
		if (k == 0) {
			pale = n > 0.985;
			if (!shines) {
				break;
			}
			seeds = vec3(11.0, 29.0, 67.0);
			seed = vec2(31.0, 53.0);
			from = eye;
			pace = GLINT_PACE;
			continue;
		}
		float flare = n > 1.0 - GLINT_SHARE ? sin(fract(t) * 3.14159) * (n > 1.0 - GLINT_SHARE * GLINT_STARS ? 2.0 : 1.0) : 0.0;
		if (k == 1 && flare > 0.0) {
			gleam = flare;
			break;
		}
		arms = max(arms, flare);
	}
	gleam = arms > 1.0 ? arms * GLINT_ARM : gleam;
	if (gleam > 0.0) {
		// Its colour (light() splits the light into it): mostly icy blue, some gold, some lilac.
		float hue = hash12(wt + 151.0);
		gleam = min(gleam, 1.0) + 2.0 * (hue < 0.6 ? 0.0 : (hue < 0.8 ? 1.0 : 2.0));
	}
	// (The darker specks stay.)
	c = pale ? vec3(0.86, 0.9, 0.96) : (hash12(wt + 29.0) < 0.05 ? c * vec3(0.9, 0.92, 0.97) : c);
	// In clear sun the tones draw together and toward white, less blue: a sunny field
	// reads light and soft rather than blue grey.
	return mix(c, c * SUN_SNOW_SPREAD + SUN_SNOW_WHITE, snow_sun);
}

// The ridges the wind cut in the snow, a factor of its shade: in some stretches it lies in long low steps, each with a
// line of shade in its lee, a soft one under the bolder of them; in others it is smooth. `wt` is the place in texels.
float snow_ridges(vec2 wt) {
	vec2 xz = (wt + 0.5) / TEXELS;
	float blown = 0.0;
	float here = 0.0;
	// How the wind blew here (0), then the pattern at the texel, one up and two up from it.
	for (int k = 0; k < 4; k++) {
		vec2 at = vec2(xz.x * 1.25, xz.y * 3.5) + 50.0 - vec2(0.0, 3.5 / TEXELS) * float(k - 1);
		float spot = ground_patch(k == 0 ? xz * 0.7 : at, k == 0 ? 27.0 : 31.0);
		if (k == 0) {
			blown = spot + (hash12(floor(wt / 3.0) + 7.0) - 0.5) * 0.1;
			if (blown < 0.55) {
				break;
			}
			continue;
		}
		// The steps go down by the wind's way: from a level of the pattern to the one under it.
		float level = floor(spot * 4.6);
		here = k == 1 ? level : here;
		if (here < level) {
			return k == 3 ? (blown > 0.6 ? 0.93 : 1.0) : (mod(level, 2.0) < 0.5 ? 0.82 : 0.88);
		}
	}
	return 1.0;
}

// Lines along the edges of a face, a later one over an earlier: LINE_BEVEL the lit texels inside a top's outline,
// LINE_RIM a light rim, LINE_DARK an outline.
const int LINE_BEVEL = 1;
const int LINE_RIM = 2;
const int LINE_DARK = 3;

// The line an edge of code `code` (1 light rim, 2 outline) draws `d` texels in from it, 0 for none.
int edge_line(int code, int d, bool top) {
	return code == 1 && d == 0 ? LINE_RIM : (code != 2 || d > 1 || d < 0 ? 0 : (d == 0 ? LINE_DARK : (top ? LINE_BEVEL : 0)));
}

// How much of its colour an outline leaves, on a top and on a wall.
const float LINE_TOP = 0.45;
const float LINE_WALL = 0.6;

// The line `line` as a factor of a face's colour (rgb) and what it adds to it (a), or of the snow's lying on the face: snow
// keeps the edges of the face it covers all round: a blue grey
// line away from the light, a lighter one toward it (white on white a light rim would not show), a cool lift inside.
vec4 edge_tone(int line, bool top, bool snow) {
	if (line == LINE_RIM) {
		return snow ? vec4(SNOW_LIT_LINE, 0.0) : vec4(1.22, 1.2, 1.1, 0.025);
	}
	if (line == LINE_DARK) {
		return vec4(snow ? (top ? SNOW_OUTLINE : mix(SNOW_OUTLINE, vec3(1.0), 0.3)) : vec3(top ? LINE_TOP : LINE_WALL), 0.0);
	}
	if (line == LINE_BEVEL) {
		return vec4(snow ? SNOW_RIM : vec3(1.16, 1.14, 1.06), 0.02);
	}
	return vec4(1.0, 1.0, 1.0, 0.0);
}

// The contact shadow (ambient occlusion): the ground, a wall or a roof is darker toward the creases where something
// stands out before it, in whole texels (pixel art, no blur). How far out it reaches, and how much of the colour and
// of the sky's light it takes at the crease itself: less sky light alone does not show in full sun (the user's picks
// 2026-12-22: much stronger than that, then 1.5 times lighter than the first try).
const float CONTACT_REACH = 7.0;
const float CONTACT_DARK = 0.29;
const float CONTACT_SKY = 0.58;
// Farther than any crease.
const float NO_CREASE = 100.0;
// The code of a contact shadow holds the shape of its corners or of its foot from this bit on (MeshFaces.SHADE_SHAPE).
const int SHADE_SHAPE = 4;

// The share of the colour left `gap` texels out from a crease: 0.71, 0.77, 0.82, 0.87, 0.91, 0.95, 0.98.
vec4 contact_tone(vec4 gap) {
	return 1.0 - CONTACT_DARK * pow(clamp(1.0 - floor(gap) / CONTACT_REACH, 0.0, 1.0), vec4(1.4));
}

// Texels from the curve of a corner's cut or fill (MeshFaces.corner_curve) to the point `o` texels from the curve's
// middle toward the corner: it runs from (half a cell, 0) to (0, half a cell), straight at `bulge` 0, a quarter circle
// at 1; under 0 on its middle's side.
float curve_gap(vec2 o, float bulge) {
	float mid = 0.5 * CELL_TEXELS;
	float m = max(o.x, o.y);
	float n = min(o.x, o.y);
	float line = m - n < mid ? (m + n - mid) * 0.7071 : length(vec2(m - mid, n));
	return mix(line, length(o) - mid, bulge);
}

// How high a slope's side stands, in cells, `u` cells along from its low end: level at both ends (WorldData.make_patch).
float slope_rise(float u) {
	return u * u * (3.0 - 2.0 * u);
}

// The contact shadow at point `p` (texels) of a cell's face with contact shadow edges `walls` (bit 2 * e, N, S, W, E)
// and code `shade` (MeshFaces.SHADE_SHAPE): the share of the colour left, and the texels to the nearest crease. The
// shadows of several creases multiply; round a filled corner there is but one crease. `under` is the corner of the
// cell above this top that is cut (the top shows under it), -1 for none; `wood` the texels to the bark of a trunk or a log
// beside (wood_gap), NO_CREASE for none.
vec2 contact_shadow(vec2 p, int walls, int shade, bool top, int under, float wood) {
	float mid = 0.5 * CELL_TEXELS;
	vec4 gap = vec4((walls & 1) != 0 ? p.y : NO_CREASE, (walls & 4) != 0 ? CELL_TEXELS - p.y : NO_CREASE,
		(walls & 16) != 0 ? p.x : NO_CREASE, (walls & 64) != 0 ? CELL_TEXELS - p.x : NO_CREASE);
	int shape = shade >> SHADE_SHAPE;
	// How far the curves of corner shapes 0, 1, 2 (soil's u^1.5 + v^1.5) bulge from a straight cut.
	float bulge = top ? (shape == 3 ? 1.0 : (shape == 2 ? 0.62 : 0.0)) : 0.0;
	if (!top && shape == 3 && (shade & 12) == 0) {
		// Over a ledge of a few texels amid a cliff.
		gap.y *= 2.0;
	} else if (!top && shape != 0) {
		// A slope or a built ramp before the wall, here or a cell lower: its foot goes up along the slope's side.
		float u = p.x / CELL_TEXELS;
		u = shape == 1 || (shape == 3 && (shade & 8) != 0) ? 1.0 - u : u;
		float steep = shape == 3 ? 1.0 : 6.0 * u * (1.0 - u);
		float foot = CELL_TEXELS * (shape == 3 ? u : slope_rise(u)) - ((walls & 4) != 0 ? 0.0 : CELL_TEXELS);
		gap.y = max(CELL_TEXELS - p.y - foot, 0.0) / sqrt(1.0 + steep * steep);
		// A slope a cell lower goes level over the foot of this cell at its high end.
		gap.y = shape != 3 && foot < 0.0 ? max(gap.y, CELL_TEXELS - p.y) : gap.y;
		shade = shape == 3 ? shade & 3 : shade;
	}
	float tone = 1.0;
	float near = NO_CREASE;
	vec4 sides = vec4(1.0);
	// One crease after another: the cut corner of the cell above (0), the corners of this one (1..4), its four sides (5),
	// its corners filled in between two of them (6..9), the wood (10). Most faces have their sides alone.
	for (int i = 0; i < 11; i++) {
		int k = i == 0 ? under : (i < 5 ? i - 1 : i - 6);
		bool corner = i != 5 && i != 10;
		if (corner ? (i == 0 ? under < 0 : ((shade >> k) & 1) == 0) : i == 10 && wood >= NO_CREASE) {
			continue;
		}
		// How far each of up to four creases is, and what share of the tone they have had already.
		vec4 d = i == 5 ? gap : vec4(wood);
		float had = 1.0;
		if (corner) {
			bool e = k == 1 || k == 2;
			bool s = k >= 2;
			bool by_x = i > 0 && (walls & (e ? 64 : 16)) != 0;
			bool by_y = i > 0 && (walls & (s ? 4 : 1)) != 0;
			bool filled = i > 5;
			if (filled ? !(by_x && by_y) || shape == 0 : by_x && by_y) {
				continue;
			}
			vec2 q = vec2(e ? CELL_TEXELS - p.x : p.x, s ? CELL_TEXELS - p.y : p.y);
			if (filled) {
				q = vec2(e ? gap.w : gap.z, s ? gap.y : gap.x);
				had = (e ? sides.w : sides.z) * (s ? sides.y : sides.x);
			}
			// A corner with a wall along one of its sides changes that side's gap.
			bool one_wall = !filled && (by_x || by_y);
			bvec4 side = equal(ivec4(0, 1, 2, 3), ivec4(by_x ? (e ? 3 : 2) : (s ? 1 : 0)));
			if (one_wall && top && shape == 0) {
				// Beside a slope the wall gets lower here, down to nothing: its shadow runs out with it.
				gap *= mix(vec4(1.0), vec4(1.0 / max(slope_rise((by_x ? q.y : q.x) / CELL_TEXELS), 0.02)), side);
				continue;
			}
			bool inward = filled || i == 0;
			float curve = curve_gap(mid + q * vec2(inward || by_y ? -1.0 : 1.0, inward || by_x ? -1.0 : 1.0), bulge);
			if (one_wall) {
				// The wall is cut back here.
				gap = (by_x ? q.y : q.x) < mid ? mix(gap, vec4(curve), side) : gap;
				continue;
			}
			float near_side = min(q.x, q.y);
			d = vec4(i == 0 ? max(curve, 0.0) : (filled ? (max(q.x, q.y) < mid ? clamp(-curve, 0.0, near_side) : near_side)
				: (shape == 0 || !top ? length(q) : curve)));
		}
		vec4 left = contact_tone(d);
		tone *= corner || i > 5 ? left.x / had : left.x * left.y * left.z * left.w;
		sides = i == 5 ? left : sides;
		near = min(near, min(min(d.x, d.y), min(d.z, d.w)));
	}
	return vec2(tone, near);
}

// The codes of the marks on the tops by a trunk or a log (src/client/world/wood_shade.gd has them all): the columns
// each way a standing one's column is told in, and the first code of a lying one.
const int WOOD_REACH = 3;
const int WOOD_LONG = 4096;
// How far out from the bark the shadow of wood goes, texels: WOOD_OUT_MIN and WOOD_OUT_BY more for each texel of its
// radius, WOOD_OUT at most, so a thick trunk's is wide and a twig's a narrow rim. A thin one's is paler too: it starts as
// a wall's does WOOD_PALE texels out, WOOD_PALE_BY fewer for each texel of its radius (the user's pick 2026-12-28).
const float WOOD_OUT = 10.5;
const float WOOD_OUT_MIN = 2.2;
const float WOOD_OUT_BY = 0.6;
const float WOOD_PALE = 2.4;
const float WOOD_PALE_BY = 0.4;

// The texels from a wall where its shadow is as dark as that of wood `r` texels in radius is `gap` texels from its bark.
float wood_tone_gap(float gap, float r) {
	float pale = clamp(WOOD_PALE - WOOD_PALE_BY * r, 0.0, 2.0);
	return pale + max(gap, 0.0) * (CONTACT_REACH - pale) / min(WOOD_OUT_MIN + WOOD_OUT_BY * r, WOOD_OUT);
}

// How far point `p` of a cell's top (texels from its corner) is from the bark of the standing wood of code `k` (0 for
// none), as wood_tone_gap counts it.
float round_gap(int k, vec2 p) {
	if (k == 0) {
		return 1000.0;
	}
	int side = 2 * WOOD_REACH + 1;
	int c = (k - 1) % (side * side);
	vec2 v = p - (vec2(float(c % side - WOOD_REACH), float(c / side - WOOD_REACH)) + 0.5) * CELL_TEXELS;
	int r = (k - 1) / (side * side);
	// A pillar of logs has no radius: a square of 6 texels.
	float thick = float(r) * 0.25;
	return r == 0 ? length(max(abs(v) - 3.0, vec2(0.0))) : wood_tone_gap(length(v) - thick, thick);
}

// The same to the nearer of the woods whose codes a top carries: two standing ones, or one lying.
float wood_gap(ivec2 wood, vec2 p) {
	int ky = wood.y - 2;
	if (wood.x < WOOD_LONG) {
		float near = NO_CREASE;
		for (int i = 0; i < 2; i++) {
			near = min(near, round_gap(i == 0 ? wood.x : ky, p));
		}
		return near;
	}
	int kx = wood.x - WOOD_LONG;
	float a = float(kx % 64) * TAU / 64.0;
	vec2 way = vec2(cos(a), sin(a));
	vec2 v = p - 0.5 * CELL_TEXELS;
	int end = kx / 64;
	float along = end == 63 ? -1000.0 : dot(v, way) - float(end - 40) * 0.5;
	float thick = float(ky / 128) * 0.5;
	float side = abs(dot(v, vec2(way.y, -way.x)) - float(ky % 128 - 64) * 0.5) - thick;
	return wood_tone_gap(length(max(vec2(along, side), vec2(0.0))), thick);
}

// Where on the roof map a top at `p` (flags `flag`) looks for
// what covers it, x and z the column and y the height: its own column, a
// sloping top from the top of its cell (it may go down into the cell below, a deep
// corner), and ground in the cut corner of a wall, which lies in the wall's column, the
// column beyond the corner, open to the sky like it.
vec3 open_probe(vec3 p, int flag) {
	if ((flag & 72) == 72) {
		int k = (flag >> 4) & 3;
		vec2 out_dir = vec2(k == 1 || k == 2 ? 1.0 : -1.0, k >= 2 ? 1.0 : -1.0);
		vec2 xz = (floor(p.xz / CELL) + 0.5 + out_dir) * CELL;
		return vec3(xz.x, p.y, xz.y);
	}
	return vec3(p.x, p.y + ((flag & 4) != 0 ? CELL : 0.0), p.z);
}

// How bright a crystal's glint is at `pos` (world units) on a face of normal `n` at `time`: the
// stars whose middles lie on the voxel or along its arms on the face (see SPARKLE_*), 0 for none.
float sparkle(vec3 pos, vec3 n, float time) {
	vec3 v = floor(pos * 16.0 - n * 0.25);
	// The face's two axes.
	vec3 a = abs(n.x) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	vec3 b = abs(n.z) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
	float most = 0.0;
	for (int k = -SPARKLE_ARM; k <= SPARKLE_ARM; k++) {
		for (int side = 0; side < 2; side++) {
			if (k == 0 && side == 1) {
				continue;
			}
			vec3 mid = v + (side == 0 ? a : b) * float(k);
			vec2 dice = vec2(0.0);
			for (int i = 0; i < 2; i++) {
				dice = vec2(dice.y, hash13(mid + (i == 0 ? 17.0 : 0.0)));
			}
			if (dice.x >= SPARKLE_FEW) {
				continue;
			}
			float phase = fract(time / SPARKLE_PERIOD + dice.y * 7.31);
			if (phase < SPARKLE_SHARE) {
				float t = phase / SPARKLE_SHARE;
				// Up sharply, then fading; the arms shorter as it fades.
				float up = min(t * 4.0, 1.0) * (1.0 - t);
				float reach = 1.0 - float(abs(k)) / float(SPARKLE_ARM + 1) - t * 0.5;
				most = max(most, up * max(reach, 0.0) * 2.0);
			}
		}
	}
	return most;
}


// How far a cracked block's cracks are (1 to 3), by the green of its faces (ChunkMesher.CRACKED).
int crack_level(float green) {
	return green < 0.42 ? 1 : (green < 0.58 ? 2 : 3);
}

// What snow does to a texel: 0 nothing, or it is its soft outline against the wall under it, lies on it, lies there over a
// line of a laid pattern, or lies there under a mark with a colour of its own (a stone, a stalk).
const int SNOW_AT_FOOT = 1;
const int SNOW_LIES = 2;
const int SNOW_LINED = 3;
const int SNOW_MARKED = 4;

// The number `n` with nothing added, which the compiler cannot know: what is asked of it is then worked out where it is asked.
// A yes or no found out before the loops over the marks and the edges and asked for by an `if` after them came out wrong on a
// phone's Adreno 840: grey land, no puddles (docs/systems/rendering/pitfalls.md; shader_pairs_test holds the ones that did).
int anew(int n) {
	return n + int(min(game_time, 0.0));
}

void fragment() {
	// A pass that asks only how deep each point lies, for a shadow or, in the browser, before the picture is drawn
	// (tools/web_programs.js puts true here), is done once it knows which points are left out. The colour is four fifths
	// of the time such a program takes to build (620 ms, 134 without it, Adreno 840 in Chrome, 2026-12-23): the driver
	// drops none of it by itself.
	const bool no_picture = IN_SHADOW_PASS;
	// Whole already, up to 2^24 (flag 512 is over 2^23, where adding a half rounds an odd
	// word up to the next even one, the next material: see packed.y below).
	int a = int(round(packed.x));
	int code = a % 64;
	int flag = a / 16384;
	// Which of its material's textures it has: 0 the top's, 1 the sides', 2 the underside's.
	int way = (flag & 1) != 0 ? 1 : (world_normal.y < -0.5 ? 2 : 0);
	int tile = code == NO_MATERIAL ? NONE : code * 3 + way;
	int bits = tile == NONE ? 0 : material_bits[code];
	bool drift = code == NO_MATERIAL && UV.x > 2.5;
	// The pixel of the picture this is, counted on the world (grid_plane).
	vec2 pixel = floor(grid_plane(world_pos) * TEXELS);
	float dither = bayer4(pixel);
	// (Not `pixel` of a thing's contour, whose strips are drawn aside of where they stand.)
	light_at = light_texel(light_xz);
	// Cut levels still cast their shadows, so caves and rooms stay in the dark.
	// A face counts as the cell it closes (see layer_alpha): a hair inside it.
	bool layers = layer_view.x > 0.5;
	vec3 own = layers ? world_pos - world_normal * 0.01 : world_pos;
	bool cut = !IN_SHADOW_PASS && cut_hides(own, pixel, dither);
	// What stands or hangs in the player's room is no part of what the layers open (layer_keeps_thing); a light was asked
	// for as a whole in vertex().
	if (cut && layers && tile == NONE && (flag & (ROOM_VOXEL | LIGHT_VOXEL)) != 0) {
		cut = (flag & LIGHT_VOXEL) == 0 && !layer_keeps_thing(floor(own / CELL));
	}
	// Where the layers leave out a face with rock behind it, the rock's section shows: the rock's own faces alone, a
	// thing stands in an open cell (its texels left out were painted black over the wall kept behind it). How far the
	// section's edge is, for the material along it.
	float rim = cut && layers && tile != NONE ? section_rim(world_pos, world_normal, dither, no_picture) : -1.0;
	if (cut && rim < 0.0) {
		discard;
	}
	float drift_dither = 0.0;
	if (drift) {
		// The shrinking footprint of a melting drift, with a dithered rim.
		float r = length(UV - 4.0) * 2.0;
		drift_dither = bayer4(floor(world_pos.xz * TEXELS));
		if (r > drift_size() + (drift_dither - 0.5) * 0.15) {
			discard;
		}
	}
	// Glass (a voxel with flag 32, VoxelModel.glass: a greenhouse's panes) keeps only GLASS_SHOWN
	// of its texels, in a fixed pattern of the picture's pixels, so every pane before and behind
	// leaves out the same ones and what it covers shows through; the sun's light passes.
	if (tile == NONE && (flag & 32) != 0 && (IN_SHADOW_PASS || dither >= GLASS_SHOWN)) {
		discard;
	}
	// A built cell's faces (ChunkMesher.BUILT_BLUE) and the things of voxels (placed, dropped)
	// go above the build mode's cut of the floors; natural ground and snow drifts stay.
	bool built = tile != NONE ? COLOR.b < 0.3 : !drift;
	bool bark = !built && (bits & TRUNK) != 0;
	if (!IN_SHADOW_PASS && built && above_build_cut(own)) {
		discard;
	}
	// The trunk of a tree nearer the viewer than the player clears round them (see
	// see_through), but for its foot: its first cell stays whole and the
	// TRUNK_RISE cells above it clear more and more from the bottom up. The vertex
	// alpha of a trunk's faces says which cell of it they are, in eighths (see
	// TrunkMesher.trunk_faces): 1 the foot, 2 the next, up to 5.
	if (!IN_SHADOW_PASS && bark && COLOR.a < 0.9) {
		float level = floor(COLOR.a * 8.0 + 0.5) - 1.0;
		float rise = clamp((level - 1.0 + fract(world_pos.y / CELL)) / TRUNK_RISE, 0.0, 1.0);
		if (dither < see_through(pixel, world_pos) * rise) {
			discard;
		}
	}
	// What follows is the colour and is not set in, so that its lines keep their history.
	if (!no_picture) {
	int edges = (a / 64) % 256;
	// A top by a trunk or a log carries where its bark is over its place on the cell (WoodShade).
	bool by_wood = tile != NONE && UV.y > 3.0;
	ivec2 wood = by_wood ? ivec2(floor(UV * 0.5)) : ivec2(0);
	vec2 uv = by_wood ? UV - 2.0 * vec2(wood) - 0.5 : UV;
	ivec2 t = clamp(ivec2(floor(uv * CELL_TEXELS)), ivec2(0), ivec2(int(CELL_TEXELS) - 1));
	// A cracked built block (building decay, ChunkMesher.CRACKED: green at half on a tile
	// face) keeps its tile's colours; its cracks are drawn over them (crack_mark).
	bool cracked = tile != NONE && COLOR.r > 0.9 && COLOR.g > 0.2 && COLOR.g < 0.8;
	vec3 col = tile == NONE ? COLOR.rgb : vec3(1.0);
	// A curved slope, whose steep middle still counts as its top.
	bool slanted = (flag & 14) == 4 && tile != NONE;
	bool top = world_normal.y > 0.5 || (slanted && way == 0);
	// The dark caps of the cut (see ChunkMesher.build_cap) are cross-sections, not
	// ground: nothing grows on them.
	bool cap = tile != NONE && COLOR.r < 0.5;
	// Texels are looked up a 32nd of a texel off the world position: on a diagonal wall
	// the middles of the pixels fall right on the texels' edges, and the least rounding
	// error (a phone's GPU) flips them from one texel to the next as the view moves.
	// The ground's patterns (patches, specks, tints, snow) are laid by `gp`: the world
	// position, on a slope moved up the picture by its height over the level line
	// below it. A slope turned to the camera covers 2-3 times the screen rows
	// of its footprint: laid by x and z its patterns stretched into streaks; laid this
	// way they keep a pixel a texel like a flat top, and jump back at each level line,
	// where the shade at the foot of the level (below) hides the seam. "Up the picture"
	// is that of the view the camera rests at nearest (rest_view): by the view shown the
	// patterns crawled over the slope while the camera turned.
	float level = floor(world_pos.y / CELL + 0.002);
	vec3 gp = world_pos;
	if (slanted) {
		gp.xz += rest_view.xy * (rest_view.z * (world_pos.y - level * CELL));
	}
	vec3 tp = gp + vec3(1.0 / (32.0 * TEXELS));
	// Sand trembles in the heat (heat_wobble); what stands on it does not.
	if (heat_ground > 0.0 && top && ((bits >> GROUND_SHIFT) & 3) == GROUND_SAND) {
		tp.x += heat_wobble(floor(tp.xz * TEXELS), game_time) / TEXELS;
	}
	vec2 wt = floor(tp.xz * TEXELS);
	// Whether snow lies here comes first: what it covers is not worked out, and the snow and the ground under it are looked
	// up by the same lines, not each by its own, as a phone's browser builds a program the longer the more of them there
	// are (docs/systems/rendering/pitfalls.md).
	// Snow covers whole texels on upward faces and a fringe on top of walls, all year
	// on the high mountains (two levels to thicken above the snow line: on natural
	// ground only, a building up there wears snow only in winter). The wind
	// leaves a few spots bare, it melts away around fires, and none falls on the faces
	// of a cell under a roof, an overhang or a cave ceiling.
	// A slope's top may go down into the cell below its own (a deep corner): that is
	// still its own open surface, not ground under it.
	// Ground in a cut corner of a wall lies in the wall's column, under it on the roof
	// map, but open to the sky like the column beyond the corner (open_probe).
	vec3 probe = top ? open_probe(world_pos, flag) : world_pos;
	bool roof = roofed(probe.xz, probe.y);
	// A thing of voxels stands in its own cell on the roof map: it is roofed by what is over that cell.
	bool covered = tile == NONE && built && roofed(world_pos.xz, ceil(world_pos.y / CELL - 0.01) * CELL);
	bool cold = snow_amount > 0.0 || hoarfrost > 0.0;
	float peak = built ? 0.0 : clamp((world_pos.y - snow_line) / (2.0 * CELL), 0.0, 1.0);
	// No snow on the top of a trunk inside its crown (a dark cap, see TrunkMesher).
	bool snowless = cap && (bits & TRUNK) != 0;
	// Nor on a material that shines by itself (lava, crystals: Mat.GLOW_SHIFT), nor round
	// it, thinning out over a few cells with a dithered edge (b of the biome map,
	// RoofMap.HOT_REACH): a crater's lava above the snow line lies bare in a bare rim.
	// Looked up only where snow or hoarfrost could lie at all.
	snowless = snowless || ((bits >> GLOW_SHIFT) & 15) != 0;
	bool wintry = !snowless && (cold || peak > 0.0);
	// (On a slope the specks go by the texels of its patterns (gp) and its level.)
	vec3 texel = slanted ? vec3(wt.x, level, wt.y) : floor(tp * TEXELS - world_normal * 0.5);
	// The random number of the texel that most specks go by.
	float h = hash12(texel.xz + texel.y * 17.0);
	if (wintry) {
		vec4 land = land_of(floor(world_pos.xz / CELL));
		// None on the heights of a hot land, thinning out towards it (Chunk.frost).
		peak *= land.g;
		if (land.b > 0.0) {
			snowless = hash12(wt + 83.0) * 0.9 + 0.05 < land.b;
		}
	}
	// The roof over a fire burning under it shows small bare spots where its warmth comes
	// through (fire_warmth), the snow and the hoarfrost gone, instead of the circle a fire
	// melts round it.
	vec2 warmth = fire_warmth(world_pos, world_normal, wt, built && top && cold);
	float warm = warmth.x;
	bool melted = warmth.y > 0.5 ? warmth.y > 1.5 : warm > 0.5;
	// Snow stops at the edge of a roof in a dithered rim (roof_rim), not along the
	// straight line between its columns.
	float snow_here = 0.0;
	bool swept = false;
	bool lies = (snow_amount > 0.0 || peak > 0.0) && !roof && !snowless && !melted;
	if (lies && top) {
		float eave = roof_cover(probe.xz, probe.y);
		lies = eave <= 0.05 || eave <= 0.05 + 0.45 * hash12(floor(probe.xz * TEXELS) + 67.0);
	}
	if (lies) {
		// The season's snow lies in patches that grow with the cover (snow_cover); the wind sweeps a few spots of a top bare.
		snow_here = peak;
		for (int k = 0; k < 2; k++) {
			if (k == 0 ? snow_amount <= 0.0 : !top) {
				continue;
			}
			float spot = ground_patch(gp.xz, k == 0 ? 17.0 : 5.0);
			snow_here = k == 0 ? max(snow_lies(spot, snow_amount), peak) : snow_here;
			swept = k == 1 && spot + (h - 0.5) * 0.05 <= 0.07;
		}
	}
	bool snowed = false;
	// The texel of a wall right under the fringe's ragged foot is the snow's soft outline against it, as a cap of snow on
	// a log is against the bark.
	bool under_snow = false;
	if (top && snow_here > 0.0) {
		snowed = h <= snow_here * 1.15 - 0.05 && !swept;
	} else if (!top && (flag & 2) != 0 && snow_here >= 0.3) {
		float above = world_pos.y + CELL / CELL_TEXELS;
		snowed = fract(world_pos.y / CELL) >= 1.0 - snow_here * (0.24 + 0.24 * h);
		if (!snowed && floor(above / CELL) == floor(world_pos.y / CELL)) {
			under_snow = fract(above / CELL) > 1.0 - snow_here * (0.24 + 0.24 * hash12(texel.xz + (texel.y + 1.0) * 17.0));
		}
	}
	// The material drawn here, this face's or a neighbour's spilling over the edge, and which of its textures: 0 its top's,
	// 1 its sides', 2 its underside's.
	int mat = code;
	int side = way;
	// The face's texel unwrapped, which its tile and what lies on it go by.
	vec2 face = face_texel(tp, world_normal);
	// The ore here (ore_kind), and how far in from the edge of its deposit, in texels (below 0: that of the cell beside).
	int ore = ore_kind(bits);
	float ore_deep = 9.0;
	// The cells beside: on a top the tops, on a wall (`aside`) those on its plane (above, below, along). Where the ground
	// changes, its border strays from the cells' edge as the looser of the two grounds does (border_way), so that none runs
	// along the cells. With a built block (no priority, no side_fray) it stays straight.
	bool aside = !top && (flag & 12) == 0 && world_normal.y > -0.5 && ((bits >> SIDE_FRAY_SHIFT) & 7) > 0;
	int hung = 0;
	// The word runs up to 2^24, where a float holds whole numbers only: adding a
	// half to an odd one rounds it up to the even one past it, which read the
	// north neighbour as the next material (clay's as a bed's, whose furrows
	// spilled over clay in dashes). It is whole already: round() keeps it.
	// (A wall's is ChunkMesher._side_tiles; NO_TILES rounds to 2^24, whose lanes read 0, air, never beside: skipped.)
	int n = int(round(packed.y));
	// (Most faces have their own material all round, and a wall often none beside: nothing to do.)
	if (tile != NONE && (top || aside) && n != code * 0x41041 && !(aside && (n & 0xffffff) == 0)) {
		// (An ore lies in the rock: its ground is the stone's.)
		int ground = ore != 0 ? STONE : code;
		int own = border_rank(ground);
		int look = border_look(ground);
		// Whether the ground goes on across the corner of the cell the texel is by (MeshFaces.OWN_CORNERS).
		bool turns = (flag & 8) == 0 && ((flag >> (4 + (t.x > 3 ? 1 : 0) + (t.y > 3 ? 2 : 0))) & 1) != 0;
		// How deep in the ground beside the texel lies, in texels: past half a one it is drawn as that ground.
		float most = 0.5;
		for (int e = 0; e < 4; e++) {
			// (Air is never a neighbour's top.)
			int nc = (n >> (6 * e)) & 63;
			if (nc != NO_MATERIAL && nc != 0 && nc != code) {
				int there = material_bits[nc];
				int dist = edge_distance(t, e);
				// An ore thins out toward the edge of its deposit and past it into the rock beside (ore_over).
				int near_ore = ore_kind(there);
				if (ore != 0 && ore_deep >= 0.0 && (aside || near_ore != ore)) {
					ore_deep = min(ore_deep, float(dist));
				}
				if (near_ore != 0 && (aside || (own >= BORDER_STEP && own / BORDER_STEP < (there & PRIORITY_MASK)))
						&& dist < ORE_REACH && (ore == 0 || ore_deep < -1.0 - float(dist))) {
					ore = near_ore;
					ore_deep = -1.0 - float(dist);
				}
				int beyond = near_ore != 0 ? STONE : nc;
				int its = border_rank(beyond);
				int kind = border_look(beyond);
				// (Only from the middle of the cell on, 4 texels: a side farther off is no matter of this texel's.)
				if (dist < 4 && beyond != ground && min(own, its) >= BORDER_STEP && min(look, kind) < BORDER_LAID
						&& !cap && (top || ((there >> SIDE_FRAY_SHIFT) & 7) > 0)) {
					kind = max(look, kind);
					// The other side the texel is by, and whether the same ground lies there too. If so the border cuts the corner
					// between the two; if not, and the cell's own ground goes on across it, it turns away round it: along the diagonal
					// both, by what lies on either side together, so without steps. Else it runs on along the side. (Where both are
					// so, the two grounds only touch at the corner.)
					int other = e < 2 ? (t.x < 4 ? 2 : 3) : (t.y < 4 ? 0 : 1);
					bool both = ((n >> (6 * other)) & 63) == nc;
					bool slant = both != turns;
					int in_by = slant ? 4 - edge_distance(t, other) : 0;
					// How deep in the ground beside the texel lies before the border strays.
					float deep = float(both == turns && both ? -4 : (both ? in_by : -in_by) - dist);
					// Less where the same ground lies on two sides across, least where it lies all round.
					bool facing = ((n >> (6 * (e ^ 1))) & 63) == nc;
					bool round_it = both && ((n >> (6 * (other ^ 1))) & 63) == nc;
					deep -= facing && round_it ? BORDER_LONE : 0.0;
					float share = (its > own ? 1.0 : -1.0) * ((facing || round_it) && kind != BORDER_WAVES ? BORDER_NARROW : 1.0);
					// The noise is looked up on the border itself, so that what strays over it stays in one piece: on the cells'
					// edge or on that diagonal. (By the place, not `wt`: a slope's is moved up the picture, away from the cells beside.)
					vec2 at = aside ? face : floor(world_pos.xz * TEXELS + 1.0 / 32.0);
					vec2 lump = floor(at / CELL_TEXELS + 0.5) * CELL_TEXELS;
					if (slant) {
						vec2 from = at + 0.5 - lump;
						float way_on = (from.x * from.y > 0.0) == turns ? 1.0 : -1.0;
						lump += vec2(1.0, way_on) * (0.5 * (from.x + way_on * from.y));
					} else {
						lump = e < 2 ? vec2(at.x, lump.y) : vec2(lump.x, at.y);
					}
					// How far the ground that lies over the other strays over it here (below 0: the other over it): the same from
					// both sides, with the other sign.
					vec4 how = border_way(kind);
					lump = floor(lump / how.y) * how.z;
					float off = share * ((noise_at(vec2(lump.x + 0.33 * lump.y, lump.y - 0.33 * lump.x) / float(NOISE_SIZE)) - 0.5) * how.x
						+ (hash12(at + 97.0) - 0.5) * how.w + (kind == BORDER_LAID ? 2.0 : BORDER_OVER));
					// (What is past the most turns back: held at it, the border would run straight.)
					off = (BORDER_MOST - abs(BORDER_MOST - off)) * (slant ? BORDER_SLANT : 1.0) + deep;
					if (off > most) {
						most = off;
						mat = beyond;
						// (What comes down a wall is drawn as the texels above the edge, mirrored: not with the turf or the snow that
						// hangs from the top of that ground's tile.)
						hung = aside && e == 0 ? 2 * t.y + 1 : 0;
					}
				}
			}
		}
		side = mat == code ? side : (aside ? 1 : 0);
	}
	// How lush the turf is here (grass_tones), where that is known.
	float lush = -1.0;
	// The brightness of the material's texel drawn here and of the one above it in its texture, and how dark a line of
	// its laid pattern is (relief_deep).
	float tex_lum = 1.0;
	float tex_up = 1.0;
	float relief = 0.0;
	// What lies over the ground's own texel (ground_marks, ore_over), or on the snow of open ground or shows through it
	// (the wind's ripples, hollows, tips of grass), looked up before it: a colour (a over 0.5) or a factor.
	vec4 over = vec4(1.0, 1.0, 1.0, 0.0);
	bool fallen = false;
	// A random number of the log or the furrow drawn here.
	float own = 0.0;
	// The bits of the material drawn, and how its laid pattern wears (WEAR_*, 0 for one that is not laid).
	int look = 0;
	int wear = 0;
	if (tile != NONE) {
		// Another ground over an ore hides it; an ore's own texels are the stone's, its metal comes over them.
		ore = mat == code && !cap ? ore : 0;
		mat = ore_kind(material_bits[mat]) != 0 ? STONE : mat;
		// A cap of the cut shows the inside of the cells it cuts: soil, not turf.
		if (top && side == 0 && mat == GRASS && !snowed) {
			lush = ground_patch(gp.xz, 0.0);
			mat = cap || bare_at(gp.xz, lush) ? DIRT : mat;
		}
		look = material_bits[mat];
		wear = ((look >> WEAR_SHIFT) & 3) | ((look >> WEAR_HIGH) & 4);
		int marks = cap ? 0 : (look >> MARKS_SHIFT) & 31;
		bool bed = marks == MARKS_BED;
		if (slanted) {
			// A slope covers more or fewer screen rows than a flat top: take texels
			// where they show on screen, one texel per pixel, in the view the camera
			// rests at, so they hold still on the slope while it turns; along the
			// world's sides (rest_ground), so a turned camera sees the planks of a slope
			// run as those of the tops beside it.
			face = floor(rest_ground(world_pos) * TEXELS);
			// A built slope (a roof's pitch, a ramp of bricks or stone) and an upright
			// slanted wall are drawn in their own plane instead: their courses run along
			// the slope, as a roof's tiles lie on it (plane_uv).
			vec3 sn = normalize(world_normal);
			if (built || abs(sn.y) < 0.1) {
				face = plane_uv(world_pos + vec3(1.0 / (32.0 * TEXELS)), sn);
			}
		}
		// A bed's furrows run on from tile to tile, a stretch of one now and then a texel off its line; each log of a built
		// wall has its own tone: a round of rings, a stretch of bark two cells wide.
		bool furrows = top && bed && !slanted;
		if (furrows || (built && (look & TRUNK) != 0)) {
			float row = floor(face.y / FURROW);
			own = hash12(furrows ? vec2(floor((face.x + row * 7.0) / FURROW_BEND), row) + 211.0
				: floor(vec2(face.x, top ? face.y : 0.0) / TEXELS) + floor(top ? world_pos.y : dot(world_pos.xz, abs(world_normal.xz))) * 7.3 + 5.0);
			face.y += furrows ? (own < 0.09 ? 1.0 : (own > 0.91 ? -1.0 : 0.0)) : 0.0;
		}
		ivec2 tm = ivec2(face) & ivec2(int(TEXELS) - 1);
		if (top && !slanted) {
			// A laid pattern (wear) keeps its tiles as drawn, a bed's furrows their way.
			ivec2 turned = tile_mirror(tm, floor(world_pos.xz));
			tm = bed ? ivec2(turned.x, tm.y) : (wear == 0 ? turned : tm);
			// The cut of a tree's trunk (its end grain, TrunkMesher: vertex alpha under 1) is
			// laid by UV, cells from its middle at 1 (the middle of the tile, two cells across),
			// so the rings centre on the stump; a cut wider than the tile goes on in it
			// mirrored at its edge.
			if (bark && way == 0 && COLOR.a < 0.9) {
				ivec2 o = ivec2(floor(UV * CELL_TEXELS)) & ivec2(int(2.0 * TEXELS) - 1);
				tm = min(o, ivec2(int(2.0 * TEXELS) - 1) - o);
			}
		}
		// Natural ground: layers on its walls, marks on walls and tops; on the snow over open ground marks of its own.
		bool wall = side == 1 && !top;
		fallen = snowed && top && !built && !cap;
		if (snowed) {
			marks = fallen ? MARKS_SNOWFALL : 0;
			ore = 0;
		} else if (!wall && (!top || side != 0)) {
			marks = 0;
		} else if (wall && bed) {
			marks = MARKS_SOIL;
		}
		if (marks != 0 || ore != 0) {
			// The place they lie by, in texels: on the face of a wall, on a top on the level under it (a slope's patterns go by
			// its bands), a bed's with its furrows.
			vec2 w = !top || marks == MARKS_BED ? face + 0.5 : (slanted ? world_pos.xz + 1.0 / (32.0 * TEXELS) : tp.xz) * TEXELS;
			if (marks != 0) {
				over = ground_marks(marks, wall, w, world_pos, world_normal);
			}
			if (ore != 0 && side != 2) {
				over = ore_over(over, ore, !top, w, ore_deep, world_pos.xz);
			}
		}
		if (marks != 0 && wall) {
			vec3 layer = wall_layer(marks, tp, face, tm);
			over.rgb *= over.a > 0.5 ? vec3(1.0) : layer;
		}
		tm.y = (tm.y - hung) & (int(TEXELS) - 1);
		// Which of its textures the texel is of.
		int drawn = mat * 3 + side;
		if (wear != 0 && wear != WEAR_METAL && !slanted && !cap && (look & (TRUNK | PRIORITY_MASK)) == 0) {
			bond(tm, drawn, edges, wear == WEAR_BLOCK, abs(world_normal.x) > 0.5, int(floor(world_pos.y * TEXELS + 0.5)));
		}
		wear = wear == WEAR_BLOCK ? WEAR_STONE : wear;
		col = tile_texel(drawn, tm);
		tex_lum = dot(col, vec3(1.0 / 3.0));
		// (Nothing over the turf hanging down a wall.)
		if (wall && (marks == MARKS_TURF || marks == MARKS_MOSS) && col.g >= col.r) {
			over = vec4(1.0, 1.0, 1.0, 0.0);
		}
		relief = relief_deep(look);
		// (Also for hoarfrost on bare ground: it whitens the texels lighter than the one behind, a bed's ridges.)
		if (relief > 0.0 || wear != 0 || cracked || (hoarfrost > 0.0 && top && side == 0)) {
			tex_up = dot(tile_texel(drawn, ivec2(tm.x, (tm.y + int(TEXELS) - 1) & (int(TEXELS) - 1))), vec3(1.0 / 3.0));
		}
	}
	// A cracked block's cracks (crack_mark), drawn over its edges' lines as well.
	float cracks = 1.0;
	bool own_color = over.a > 0.5;
	bool molten = (look & MOLTEN) != 0 && !cap;
	// The marks of wear are the longest work here, so what is only asked for after them is found out after them: a phone's
	// chip holds all that is known through them, and has no more than 48 registers for it (docs/systems/rendering/pitfalls.md).
	if (snowed) {
		// Nothing of what is under it shows.
	} else if (tile != NONE) {
		vec3 own_tone = cracked ? vec3(1.0) : (bark ? COLOR.rgb : COLOR.rgg);
		if (molten) {
			// (In place of its texture and all that lies on other ground.)
			col = own_tone * molten_color(face_texel(tp, world_normal) / TEXELS, game_time, !top);
		} else {
			col = own_tone * (own_color ? over.rgb : col * over.rgb);
			// (Done with, so that it is not held either.)
			over.rgb = vec3(1.0);
			if (built && (look & TRUNK) != 0) {
				col *= mix(0.89, 1.06, own);
			}
			if ((wear != 0 || cracked) && !cap) {
				// A built block's wear, 0 new .. 1 fully worn (ChunkMesher.wear_alpha), and the age its marks
				// of wear are drawn at (wear_mark): a crack's steps wear it more; a road laid into the
				// ground (not built) keeps no day and the age of a third worn.
				float worn = built ? clamp((1.0 - COLOR.a) * 2.0, 0.0, 1.0) : 1.0 / 3.0;
				int crack = cracked ? crack_level(COLOR.g) : 1;
				float age = max(worn * 1.5 - 0.5, cracked ? 0.55 + 0.15 * float(crack) : -1.0);
				// The face's plane: its normal's axis and how far along it, so each face of a
				// house has marks of its own and they run on across its cells.
				vec3 an = abs(world_normal);
				float plane = floor((an.y > 0.5 ? world_pos.y : dot(world_pos, sign(world_normal) * step(0.5, an))) / CELL + 0.5);
				float salt = plane * 1.37 + dot(sign(world_normal), vec3(3.1, 5.3, 7.7));
				float deep = max(relief, 0.3);
				bool joint = tex_lum < deep;
				col *= wear_mark(wear != 0 ? wear : WEAR_STONE, face, salt, !top, joint, !joint && tex_up < deep, age);
				// An old block is weathered: greyer and a shade darker.
				float weathered = built ? max(worn, cracked ? 1.0 : 0.0) : 0.0;
				col = mix(col, vec3(dot(col, vec3(1.0 / 3.0))), 0.22 * weathered) * (1.0 - 0.07 * weathered);
				// A cracked block's cracks (they go over its edges' lines as well); now and then a cell's face of a laid
				// pattern has a crack of building decay's too (fewer in wood), more of them as it wears.
				float split = hash13(floor(world_pos / CELL - world_normal * 0.1) + world_normal * 5.3 + 19.0);
				if (cracked || wear != WEAR_METAL && split < (wear == WEAR_WOOD ? 0.03 : 0.06) * (built ? worn : 1.0)) {
					cracks = crack_mark(t, world_pos, world_normal, crack);
					col *= cracked ? 1.0 : mix(cracks, 1.0, 0.3);
				}
			}
		}
	} else if ((flag & GLINT_VOXEL) == 1) {
		col *= foliage_tint;
	} else if (built) {
		// A voxel of wood or iron of a thing set down (VoxelBoards): the half every other has is no board.
		int board = int(COLOR.a * 255.0 + 0.5);
		vec2 number = floor((vec2(length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) * TEXELS - 1.0) * THING_NUMBER + 0.5);
		if ((board == 1 || board > 64 && board != 127 && board != 128) && number.x > 0.5) {
			vec3 foot = MODEL_MATRIX[3].xyz;
			col = board_look(col, board, (world_pos - foot) * TEXELS, normalize(world_normal), hash13(vec3(floor(foot.xz * 8.0 + 0.5), number.y) + 17.0),
				min((number.x - 1.0) / WEAR_STEPS, 1.0), !covered);
		}
	}
	bool metal = over.a > ORE_METAL - 0.5;
	bool turf = mat == GRASS && side == 0;
	bool snowy = snowed || under_snow;
	// The lines of a laid pattern, sunk in the snow over it.
	bool lined = snowed && top && side == 0 && (tex_lum < relief || tex_up < relief);
	// All that is asked about the snow past the loops further down, each time by `anew`.
	int snow = snowed ? (own_color ? SNOW_MARKED : (lined ? SNOW_LINED : SNOW_LIES)) : (under_snow ? SNOW_AT_FOOT : 0);
	// Where water may stand after rain: on level open ground, not on sand, not by a fire.
	int floods = top && !cap && !roof && !slanted && !snowed && world_normal.y > 0.95 && tile != NONE && (bits & DRAINS) == 0
			&& warm < 0.5 ? 1 : 0;
	// Turf where nothing with a colour of its own lies on it (grass_tones), and bare ground with patches of a kind of its
	// own (ground_tones).
	int kind = (look >> GROUND_SHIFT) & 3;
	bool plain = turf ? !own_color : top && side == 0 && kind != 0 && !cap && !metal;
	// (Under an ore's metal and its stains it is the cell's own material that counts: no moss grows on an ore.)
	int under_ore = over.a < -0.5 || over.a > 1.5 ? code : mat;
	// Moss on the tops of stone in damp patches, not by a fire.
	bool mossy = top && side == 0 && under_ore == STONE && !cap && warm < 0.5;
	// Leaves fallen under the crowns as the trees lose them. None lie under a
	// roof, an overhang or a cave ceiling: not on the floor of a house under a tree.
	// (A number, asked anew after the loops: `anew`.)
	int leafy = top && !cap && !roof && tile != NONE && leaf_litter > 0.0 ? 1 : 0;
	// The patches of ground (ground_patch) the look goes by, all looked up here: for snow its drifts, its ripples and how
	// deep it lies on a laid pattern; for the ground two of its kind, then the moss's and the leaves'.
	// From the last one asked for down to the first, nothing is done for those after it.
	vec4 spots = vec4(0.5);
	int asked = snowy ? (lined ? 2 : 1) : (leafy > 0 ? 3 : (mossy ? 2 : (plain ? 1 : -1)));
	for (int k = 3; k >= 0; k--) {
		if (k > asked) {
			continue;
		}
		vec2 at = gp.xz;
		float salt = -1.0;
		if (snowy) {
			at = k == 1 ? vec2(gp.x * 1.5, gp.z * 6.0) + 50.0 : (k == 2 ? at + texel.y * 2.3 : at);
			salt = k == 0 ? 9.0 : (k == 1 ? 13.0 : 17.0);
		} else if (k == 3) {
			salt = 11.0;
		} else if (k == 2) {
			at += 7.0;
			salt = mossy ? 21.0 : -1.0;
		} else if (plain && (!turf || k > 0 || lush < 0.0)) {
			salt = turf ? float(3 * k) : float(mat + 7 * k);
		}
		float spot = lush;
		if (salt >= 0.0) {
			spot = ground_patch(at, salt);
		}
		spots = vec4(spot, spots.xyz);
	}
	if (!snowed && tile != NONE && !molten) {
		// The biome's colour of the ground (see biome_tint); the sides of turf are mostly
		// the soil under it and keep their colour, and so does a stone lying on turf.
		if ((side == 0 || mat != GRASS) && !(turf && own_color) && !metal) {
			col *= biome_tint(mat, gp.xz);
		}
		if (plain && turf) {
			col = wither(col * grass_tint * grass_tones(spots.x, spots.y));
		} else if (plain) {
			col *= ground_tones(kind, spots.xy, wt);
		}
	}
	// Edge shading: a light rim on convex edges, a dark outline where the face meets
	// something farther away, a soft contact shadow in inner corners. On tops the
	// outline gets a lit bevel inside it, so the far edge of a raised block reads
	// clearly against the same ground behind it.
	// An open edge of a top (1 or 2) is a light rim where it faces the sun or the moon
	// (light_side) and a dark outline where it faces away or aside. A side of a wall
	// shows its line only where the face beyond that side turns away from the camera
	// (the side wall of the cell, or on a trunk's cut corner the side of the trunk
	// beyond), light or dark the same way.
	// Texture x runs east on north and south walls, south on east and west ones, and to
	// the right seen from outside on slanted ones (ChunkMesher._bark).
	int line = 0;
	int under = -1;
	// How far in from an open edge, in texels (for the hoarfrost along it).
	int open_edge = 99;
	// The four edges, where one of them has a line, then the diagonal across a cut corner (flag 8).
	for (int e = 0; e < 5; e++) {
		if (e < 4 ? edges == 0 : (flag & 8) == 0) {
			continue;
		}
		int edge = (edges >> (2 * e)) & 3;
		int dist = edge_distance(t, e);
		vec2 beyond = edge_out(e & 3);
		if (e == 4) {
			// Texel distance to the diagonal across corner k (see MeshFaces.corner_curve),
			// counted on the face, positive away from the corner.
			// Flag 512: straight whatever the material (a diagonal going on, see
			// MeshFaces.DIAG_STRAIGHT).
			int k = (flag >> 4) & 3;
			bool inner = (flag & 64) != 0;
			edge = (flag >> 7) & 3;
			under = edge == 3 ? k : -1;
			dist = corner_distance(t, k, (flag & 512) != 0 ? 0 : corner_shapes[tile / 3]) * (inner ? -1 : 1);
			beyond = corner_out(k) * (inner ? -1.0 : 1.0);
		} else if (edge == 1 || edge == 2) {
			open_edge = min(open_edge, dist);
		}
		bool wall_side = !top && edge == 2 && (e == 2 || e == 3);
		if (wall_side) {
			vec2 nh = world_normal.xz;
			bool square = abs(nh.x) > 0.9 || abs(nh.y) > 0.9;
			vec2 east = square ? (abs(nh.y) > 0.9 ? vec2(1.0, 0.0) : vec2(0.0, 1.0)) : vec2(nh.y, -nh.x);
			beyond = e == 3 ? east : -east;
			beyond = square ? beyond : normalize(nh + beyond);
		}
		if (wall_side || top && (edge == 1 || edge == 2)) {
			edge = wall_side && dot(beyond, view_up) <= -0.05 ? 0 : (dot(beyond, light_side) > 0.1 ? 1 : 2);
		}
		line = max(line, edge_line(edge, dist, top));
	}
	// Those lines and the contact shadow as a factor of the colour (rgb) and what is added to it (a), or of the snow's on
	// the face where it lies.
	vec4 lines = edge_tone(line, top, snowed);
	// The contact shadow, by the code the face carries in its colour's blue (MeshFaces.shaded).
	float ao = 1.0;
	int walls = edges & (edges >> 1) & 0x55;
	if (shift_strength > 0.0 && !top && !built && tile != NONE && abs(world_normal.y) < 0.5) {
		// A wall that turned with its smooth outline is lit by the way it is drawn, and has no corner beside it to be in the
		// shade of. The way is the drawn face's own: a vertex between two walls knows neither, and what it told for both stood
		// in the smooth cliff as dark stripes. The shear leaves the way of a normal along the ground.
		vec2 drawn_way = (INV_VIEW_MATRIX * vec4(cross(dFdx(VERTEX), dFdy(VERTEX)), 0.0)).xz;
		float turn = dot(drawn_way, world_normal.xz);
		if (abs(turn) < 0.9995 * length(drawn_way) * length(world_normal.xz)) {
			drawn_way = normalize(drawn_way) * (turn < 0.0 ? -1.0 : 1.0);
			NORMAL = (VIEW_MATRIX * vec4(drawn_way.x, 0.0, drawn_way.y, 0.0)).xyz;
			drawn_way = abs(drawn_way);
			walls = min(drawn_way.x, drawn_way.y) > 0.12 * max(drawn_way.x, drawn_way.y) ? walls & 5 : walls;
		}
	}
	int shade = tile == NONE || bark || cap ? 0 : int((built ? COLOR.b : 1.0 - COLOR.b) * 255.0 + 0.5) & 63;
	vec2 contact = vec2(1.0, NO_CREASE);
	if (walls != 0 || shade != 0 || under >= 0 || by_wood) {
		// (Round a trunk's bark too, along a log's: WoodShade.)
		contact = contact_shadow(vec2(t) + 0.5, walls, shade, top, under, by_wood ? wood_gap(wood, vec2(t) + 0.5) : NO_CREASE);
	}
	if (contact.x < 1.0) {
		ao = 1.0 - CONTACT_SKY * pow(clamp(1.0 - floor(contact.y) / CONTACT_REACH, 0.0, 1.0), 1.7);
		// An outline goes on through it as dark as it is, not darker (near black), nor lighter than what is beside it.
		ao = line == LINE_DARK ? min(ao * contact.x / min(top ? LINE_TOP : LINE_WALL, contact.x), 1.0) : ao;
		// (Snow lies on it as light as elsewhere.)
		if (!snowed) {
			lines = line == LINE_DARK ? min(lines, vec4(contact.x)) : lines * contact.x;
		}
	}
	if (!snowed) {
		col = (col * lines.rgb + lines.a) * (cracked ? cracks : 1.0);
	}
	if (mossy && !snowed && spots.z > 0.66 + (h - 0.5) * 0.1) {
		// Where moss was picked (Grass.stone_moss) the top keeps a ragged edge of it, 0..2
		// texels, along the tops beside that were not picked, so a picked patch is not cut
		// out in squares.
		bool grown = built || COLOR.a > 0.97;
		if (!grown && code == STONE && way == 0) {
			int around = int(COLOR.a * 16.0 + 0.5);
			ivec2 lt = ivec2(wt) & ivec2(int(CELL_TEXELS) - 1);
			for (int e = 0; e < 4; e++) {
				float along = e < 2 ? wt.x : wt.y;
				float reach = 0.0;
				for (int k = 0; k < 2; k++) {
					reach += floor(hash12(vec2(floor(along / (k == 0 ? 1.0 : 2.0)), float(e) + (k == 0 ? 23.0 : 29.0))) * (k == 0 ? 1.6 : 2.4));
				}
				grown = grown || ((around >> e) & 1) == 0 && float(edge_distance(lt, e)) < reach;
			}
		}
		col = grown ? mix(col, vec3(0.3, 0.44, 0.2) * (0.88 + 0.24 * h), 0.9) : col;
	}
	// More random numbers of the texel: whether a leaf lies here (x), how far the leaves go (y); on a laid pattern under snow
	// whether its line sags and shows (x, z, w by pieces of four texels, y).
	// (By the texel's level too: a slope's patterns (gp) repeat from level to level.)
	vec4 dice = vec4(0.0);
	// A fallen leaf lies somewhere in a square of four texels, the rows of squares shifted one against another; the texel's
	// place in it.
	vec2 patch_at = vec2(texel.x + floor(fract(sin(floor(texel.z * 0.25) * 12.9898) * 437.585) * 4.0), texel.z);
	vec2 leaf_at = floor(patch_at * 0.25);
	patch_at -= leaf_at * 4.0;
	leafy = snowed ? 0 : anew(leafy);
	if (lined || leafy > 0) {
		vec2 rt = wt + texel.y * 37.0;
		for (int k = 3; k >= 0; k--) {
			if (k > 1 && !lined) {
				continue;
			}
			vec2 at = leaf_at + texel.y * 37.0 + (k == 0 ? 41.0 : 59.0);
			if (lined) {
				at = k == 1 ? rt + 71.0 : floor(rt * 0.25) + (k == 0 ? 83.0 : (k == 2 ? 13.0 : 47.0));
			}
			dice = vec4(hash12(at), dice.xyz);
		}
	}
	// Fallen leaves, whole ones of 3 by 3 texels as those that fall (LeafFall, TreeHits.LEAF_SHAPES): in the colours of the
	// tree over them, some dried brown, thicker in patches. The cover goes from 1 under a crown to 0 a column away: with
	// some noise on it the leaves thin out to a ragged edge round the crown rather than fill the squares of the
	// columns it covers.
	if (anew(leafy) > 0) {
		// The leaf's halves lie along one diagonal or the other: 1 its lit edge, 2 its midrib, 3 its shaded half.
		vec2 on = patch_at - floor(fract(dice.xy * vec2(91.7, 53.3)) * 2.0);
		float part = (dice.y < 0.5 ? on.x : 2.0 - on.x) + on.y;
		vec2 fallen = fallen_there((texel.xz - patch_at + 2.0) / TEXELS);
		float edge = smoothstep(0.2, 0.7, fallen.x + (dice.y - 0.5) * 0.35 + (spots.w - 0.5) * 0.4);
		if (dice.x < leaf_litter * (0.25 + 0.65 * spots.w) * edge && abs(part - 2.0) < 1.5 && max(abs(on.x - 1.0), abs(on.y - 1.0)) < 1.5) {
			float dry = fract(dice.x * 37.1);
			vec3 leaf = dry < 0.3 ? vec3(0.46, 0.3, 0.17) : mix(vec3(0.56, 0.2, 0.12), vec3(0.76, 0.6, 0.2), clamp(fallen.y + (dry - 0.65) * 0.3, 0.0, 1.0));
			col = leaf * (1.2 - 0.15 * part + 0.1 * (h - 0.5));
		}
	}
	// Hoarfrost on a clear frosty morning (hoarfrost): a white rim along the open edges of tops
	// (the eaves of a roof, the top of a wall, a fence's rails) and the courses of roof tiles, the top texels of a wall under
	// the open sky and the tops of things of voxels; none under a roof, an overhang or by a fire. Snow lies over it.
	if (hoarfrost > 0.0 && !snowed && !snowless && !melted && !drift) {
		float hf = hash12(texel.xz * 1.37 + texel.y * 7.1 + 91.0);
		float frost = 0.0;
		// How far the colour under it is drained toward a pale cold blue.
		float pale = 0.0;
		if (tile == NONE) {
			frost = normalize(world_normal).y > 0.5 && !covered ? 0.8 : 0.0;
		} else if (roof) {
			// Under a roof: none.
		} else if (top) {
			frost = open_edge == 0 ? 1.25 : (open_edge == 1 ? 0.45 : 0.0);
			if (side == 0 && under_ore == GRASS) {
				// The turf under the frosted grass is drained of its green.
				pale = 0.385;
			} else if (side == 0 && !built) {
				// Bare ground and the beds tilled on it: frost on the texels lighter than the one behind
				// (the crests of a bed's ridges, the lumps of the soil), a few specks between.
				frost = max(frost, tex_lum > tex_up + 0.08 ? 0.8 : 0.05);
				pale = 0.25;
			} else if (side == 0 && tex_up < relief && tex_lum >= relief) {
				// On built tops with courses (roof tiles, paving) along the edge of each course.
				frost = max(frost, 0.6);
			}
		} else if ((flag & 2) != 0) {
			frost = fract(world_pos.y / CELL) > 1.0 - 1.0 / CELL_TEXELS ? 1.1 : 0.0;
		}
		col = mix(col, vec3(dot(col, vec3(0.3, 0.55, 0.15))) * HOAR_TINT, hoarfrost * pale);
		if (hf < hoarfrost * frost) {
			col = mix(col, HOAR_COLOR * (0.94 + 0.12 * hf), 0.85);
		}
	}
	glint = 0.0;
	snow_lit = 0.0;
	snow = anew(snow);
	if (snow == SNOW_MARKED) {
		col = over.rgb;
	} else if (snow > 0) {
		float gleam;
		vec3 white = snow_color(wt, spots.xy, CAMERA_POSITION_WORLD.xz, snow > SNOW_AT_FOOT && top, gleam);
		if (anew(snow) > SNOW_AT_FOOT) {
			col = white * lines.rgb + lines.a;
			over.rgb *= fallen ? snow_ridges(wt) : 1.0;
			col *= over.g < 1.0 ? snow_shade(over.g, snow_sun) : over.rgb;
			glint = gleam;
			snow_lit = snow_sun;
		} else {
			col = mix(col, white * SNOW_OUTLINE, SNOW_FOOT);
		}
	}
	snow = anew(snow);
	if (snow == SNOW_LINED) {
		// Deep snow (a patch) fills a line in long gaps, single texels drop out too;
		// in pieces of four texels the line sags into the texel below it.
		bool sag = dice.x < 0.14;
		if ((tex_lum < relief ? !sag : sag) && spots.z < 0.66 && dice.y > 0.08) {
			float k = mix(RELIEF_DARK, RELIEF_LIGHT, floor(fract(dice.z + spots.z * 1.7) * 3.0) / 2.0);
			col *= snow_shade(k, snow_sun * (0.5 + 0.5 * dice.w)) * (dice.z >= 0.5 ? vec3(0.96, 0.98, 1.03) : vec3(1.0));
		}
	}
	if (slanted) {
		// The height of a slope shows as levels: each one shades darker toward its foot
		// in an ordered dither, so a tall slope reads as steps, not one smooth smear.
		// Ground on a level line is the top of the level under it, not the foot of the
		// next: the level half of a shore's inner corner on the diagonal (WorldData.
		// PATCH_DIAG) lies there, and took the darkest dither, dark corners all along a
		// diagonal shore (thread «Исправить диагональный берег»).
		float rise = world_pos.y - (ceil(world_pos.y / CELL - 0.002) - 1.0) * CELL;
		float foot = 1.0 - rise / CELL;
		col *= bayer4(floor(rest_plane(world_pos) * TEXELS)) < foot * 0.9 - 0.15 ? snow_shade(0.88 + 0.06 * snow_lit, snow_lit) : vec3(1.0);
	}
	// Only a drift: the foot's shade below fell on every thing of voxels too (their UV is
	// zero, far off a drift's middle), dithering a placed or held thing turquoise in sun.
	drift_lean = tile == NONE && (flag & CONTOUR) != 0 ? vec3(UV.x, packed.y, UV.y) : vec3(0.0);
	if (drift) {
		// A snowdrift's relief is a soft shade baked into its vertex alpha, halved.
		// In clear sun its shaded side goes turquoise blue like the snow's other shades.
		// In clear sun its foot is shaded a little on its east and west sides, so white on
		// white the mound still shows its round edge (DRIFT_FOOT); toward the viewer and
		// behind it the mound runs smoothly into the snow.
		vec2 from_mid = UV - 4.0;
		float foot_r = length(from_mid) * 2.0 / max(drift_size(), 0.01);
		float side = smoothstep(0.55, 0.9, abs(from_mid.x) / max(length(from_mid), 0.001));
		float foot = drift_dither < (foot_r - 0.62) * 4.0 * side ? mix(1.0, DRIFT_FOOT, snow_sun) : 1.0;
		// The side turned from the sun or the moon (Sky.light_side) in shade, the side
		// toward it a little lighter, by the facet's own slope (its normal from the
		// position's derivatives: the mesh's normals point up). The user 2026-12-04.
		vec3 facet = cross(dFdy(world_pos), dFdx(world_pos));
		facet = normalize(facet.y < 0.0 ? -facet : facet);
		float steep = length(facet.xz);
		float toward = steep > 0.001 ? dot(facet.xz / steep, light_side) : 0.0;
		float slope_k = min(steep * 2.5, 1.0);
		float relief = 1.0 + (toward > 0.0 ? DRIFT_LIT * toward : DRIFT_UNLIT * toward) * slope_k;
		drift_lean = vec3(steep > 0.001 ? facet.x / steep * slope_k : 0.0, 1.0, steep > 0.001 ? facet.z / steep * slope_k : 0.0);
		col *= snow_shade(COLOR.a * 2.0 * foot * relief, snow_sun);
	}
	// The rain comes in a little under the edge of a roof, so the dry ground ends there raggedly (wet_edge), not along the
	// line between the columns.
	float dry = float(roof);
	if (top && wetness > 0.0) {
		dry = step(wet_edge(world_pos.xz, h), roof_cover(probe.xz, probe.y));
	}
	col *= 1.0 - 0.3 * (snow > SNOW_AT_FOOT ? 0.0 : (1.0 - dry) * wetness * (1.0 - 0.7 * warm));
	// Footprints darken the ground itself and wood chips lie on it (Tracks), so the light
	// and the fog fall on them as on the ground round them.
	if (top && !cap) {
		col = ground_print(col, world_pos);
	}
	// Puddles after rain: in patches and in the low cells, shrinking from their edges as
	// they dry, a damp rim round them, and rings of drops on them while it rains.
	if (puddles.x > 0.0 && anew(floods) > 0) {
		// How far the ground lies under the columns beside it.
		float low = 0.0;
		for (int k = 0; k < 5; k++) {
			float high = ground_top(world_pos.xz, edge_out(k & 3) * (k < 4 ? 1.0 : 0.0));
			low += k < 4 ? high * 0.25 : -high;
		}
		float edge = 1.0 - 0.24 * sqrt(puddles.x);
		// How deep it stands here, and on ice the cracks in it and the rime on it, each a patch of its own.
		float deep = 0.0;
		float crack = 0.0;
		float rime = 0.0;
		bool ice = false;
		for (int k = 0; k < 3; k++) {
			float spot = ground_patch(world_pos.xz * 2.2 * (k == 0 ? 1.0 : (k == 1 ? 1.6 : 3.1)), k == 0 ? 17.0 : (k == 1 ? 29.0 : 43.0));
			if (k == 0) {
				deep = spot + (h - 0.5) * 0.02 + clamp(low / CELL, 0.0, 1.0) * 0.1;
				// On a frosty night a crust of ice creeps in from the shallow rims (puddles.z:
				// how far it has grown, Sky.puddle_ice) and melts back to them in the morning.
				ice = deep > edge && deep - edge < puddles.z * PUDDLE_ICE_REACH;
				if (!ice) {
					break;
				}
			} else if (k == 1) {
				crack = abs(spot - 0.5);
			} else {
				rime = spot;
			}
		}
		if (deep > edge) {
			// Still water shows the sky: a light cool grey over the darkened ground.
			col = mix(col * 0.6, vec3(0.42, 0.5, 0.6) * (0.96 + 0.08 * h), 0.55);
		} else if (deep > edge - 0.03) {
			col *= 0.78;
		}
		if (ice) {
			// Thin ice: a pale milky blue over the dark water, white rime along its
			// shallow edge and at the front where it meets open water, fine cracks
			// and a few white air bubbles frozen in.
			col = mix(col, vec3(0.62, 0.72, 0.8) * (0.97 + 0.06 * h), 0.4);
			bool rim = deep < edge + 0.014 || deep - edge > puddles.z * PUDDLE_ICE_REACH - 0.008 || h > 0.985;
			vec4 white = rim ? vec4(0.9, 0.94, 0.97, 0.7) : (crack < 0.022 ? vec4(0.9, 0.94, 0.97, 0.6) : vec4(0.8, 0.86, 0.91, rime > 0.6 ? 0.4 : 0.0));
			col = mix(col, white.rgb, white.a);
		} else if (deep > edge) {
			// A darker line where the water meets the ground.
			col *= deep < edge + 0.01 ? 0.8 : 1.0;
			float drop = hash13(vec3(wt, floor(game_time * 5.0 + h * 7.0)));
			col += drop > 1.0 - 0.05 * puddles.y ? vec3(0.16, 0.18, 0.2) : vec3(0.0);
		}
	}
	// A thing has the fog of the side its face looks to: a window or a shut door, in the middle of its wall, the
	// yard's outside and none in the room.
	vec2 aside_fog = tile == NONE ? normalize(world_normal).xz * CELL * 0.3 : vec2(0.0);
	vec4 veiled = veil_ahead(world_pos + vec3(aside_fog.x, 0.0, aside_fog.y), world_pos.xz, depth_fade(world_pos.y));
	// The share of the sun's and the sky's light that comes down this deep; light()
	// undoes it for torches and fires (lamp_gain).
	float sun_part = sea_bright(world_pos.y);
	vec3 lit_col = col * (1.0 - veiled.a);
	ALBEDO = lit_col * sun_part;
	// The build mode shades what the hand leaves alone (BuildMode.only): x the blocks built,
	// y the things set down (voxel models: no tile, not a drift). Natural ground is never
	// shaded: with a thing chosen the whole land went dark round its grass (2026-12-18).
	if (built) {
		ALBEDO *= tile == NONE ? build_dim.y : build_dim.x;
	}
	lamp_gain = sea_undo(lit_col, sun_part);
	EMISSION = veiled.rgb;
	// A material that shines by itself (lava, crystals: Mat.GLOW_SHIFT) is lit however
	// dark it is round it.
	if (tile != NONE) {
		float glow = float((bits >> GLOW_SHIFT) & 15) / 15.0;
		EMISSION += lit_col * glow * GLOW_GAIN;
	} else if ((flag & 16) != 0) {
		// A voxel of a model that shines by itself (VoxelModel.glowing): a forge's coals, glowing mushrooms in a jar.
		bool gem = (flag & GLINT_VOXEL) == GLINT_VOXEL;
		EMISSION += lit_col * (gem ? GEM_GLOW : VOXEL_GLOW);
		if (gem) {
			ALBEDO *= GEM_LIT;
			EMISSION += SPARKLE_COLOR * sparkle(world_pos, world_normal, game_time);
		}
	}
	// Walls get less sky light than tops.
	AO = ao * (top ? 1.0 : 0.8);
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	clouds = cloud_light(world_pos);
	// The rock's section the layers fill in: dark stone whatever the rock, unlit, fading
	// to black away from the player (section_stone). Along the edges where it ends the
	// cut cell's own material shows, thinning out in a dither over SECTION_RIM texels.
	if (cut) {
		float share = 1.0 - (rim + 0.5) / (SECTION_RIM + 0.5);
		ALBEDO = vec3(0.0);
		float fade = section_fade(dither, FRAGCOORD.xy, VIEWPORT_SIZE);
		EMISSION = dither < share ? col * SECTION_RIM_BRIGHT * fade : section_stone(pixel, fade);
		clouds = 0.0;
	}
	// The always-on screen: natural ground all one, so its levels and patches of soil draw no lines; a block built by
	// its material, a thing of voxels by how light its voxel is (its parts: wood, cloth, metal), each face of them by
	// its way (aod_flat_look).
	if (aod_flat > 0.0) {
		vec3 shone = EMISSION;
		ALBEDO = vec3(0.0);
		bool wild = tile != NONE && !built;
		float id = tile == NONE ? 100.0 + floor(dot(col, vec3(0.299, 0.587, 0.114)) * 3.0) : (wild ? 0.0 : float(code));
		EMISSION = aod_flat_look(id, wild ? vec3(0.0, 1.0, 0.0) : world_normal);
		if (aod_flat > 1.5) {
			bool level = abs(world_normal.y) > 0.7;
			float tone = tile == NONE ? 0.35 + 0.3 * floor(dot(col, vec3(0.299, 0.587, 0.114)) * 3.0) : (level ? 1.0 : 0.62);
			bool section = cut && wild;
			tone = section ? 0.0 : tone * (1.0 - veiled.a);
			ALBEDO = vec3(tone * sun_part, 0.0, 0.0);
			lamp_gain = sea_undo(vec3(tone), sun_part);
			id = section ? 2998.0 : tile == NONE ? 100.0 : wild ? (level ? lcd_ground(world_pos.y, float(code)) : 2999.0 + 1000.0 * float(code)) : id;
			EMISSION = lcd_look(id, level ? vec3(0.0, 1.0, 0.0) : world_normal, shone);
		} else {
			clouds = 0.0;
		}
	}
	COMPAT_COLORS
	}
}

// How much brighter a glittering texel of snow is in the sun's or the moon's light than
// the snow round it, and its colours (linear; glint): on white sunlit snow a white glint
// would not show, a coloured one does.
const float GLINT = 0.6;
// How far past the snow's own white a glint's colour goes on sunlit snow (its strongest
// channel clips, the colour stays: further, gold goes lemon).
const float GLINT_TOP = 1.2;
const vec3 GLINT_ICE = vec3(0.38, 0.7, 1.0);
const vec3 GLINT_GOLD = vec3(1.0, 0.78, 0.36);
const vec3 GLINT_LILAC = vec3(0.67, 0.48, 1.0);
// How much brighter it is in a torch's or a fire's light, warm white.
const float GLINT_LAMP = 2.5;
// How much of the way from shade to sunlit flat ground snow in clear sun is lifted.
const float SNOW_BOUNCE = 0.35;
// The colour of that light against the sun's: the sky's turquoise blue a snow field
// gives back, so its shadows go turquoise rather than grey violet.
const vec3 SNOW_BOUNCE_TINT = vec3(0.62, 0.97, 1.04);
// What of a lamp's light the side of a set-down thing turned away from it gets back from the room round it, and the
// slant (the dot of its normal and the way to the light) from which it is lit in full.
const float THING_BOUNCE = 0.4;
const float THING_FULL = 0.3;
// How far over such a side the way to the lamp is looked along, in world units: over a chest, under a ceiling.
const float THING_OVER = 1.0;

void light() {
	// A light without colour (Sky.ever_light: no energy, always there on Compatibility) gives nothing: skipped as if
	// it were not there (light() may not return early).
	if (LIGHT_IS_DIRECTIONAL || dot(LIGHT_COLOR, LIGHT_COLOR) > 0.0) {
		// A torch or a fire lights the faces turned to where it stands in the world, not
		// to its sheared place (see unshear_dir): the foot of a wall beside it too.
		vec3 way = (INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz;
		vec3 drawn = normalize(way);
		vec3 to_light = LIGHT_IS_DIRECTIONAL ? LIGHT : normalize((VIEW_MATRIX * vec4(unshear_dir(way), 0.0)).xyz);
		// A face its own model keeps from the sun (SHADED_VOXEL) is in its shadow whatever the shadow map says: a
		// boat's shadows on itself, worked out a voxel at a time, move with it (the map's flickered, HullShade).
		float sun_att = ATTENUATION;
		if (LIGHT_IS_DIRECTIONAL) {
			int pa = int(round(packed.x));
			if (pa % 64 == NO_MATERIAL && ((pa / 16384) & SHADED_VOXEL) != 0) {
				sun_att = 0.0;
			}
		}
		// The contour takes a torch's or a fire's light as the better lit of the two faces at its edge; `gleam`: how far
		// the unseen one is turned to it.
		vec3 n = NORMAL;
		float gleam = 0.0;
		if (!LIGHT_IS_DIRECTIONAL && drift_lean.y > 1.5) {
			vec3 back = (VIEW_MATRIX * vec4(drift_lean.x, 0.0, drift_lean.z, 0.0)).xyz;
			n = drift_lean.y > 2.5 ? (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz : NORMAL;
			gleam = dot(back, to_light);
			n = gleam > dot(n, to_light) ? back : n;
		}
		// A side of a thing turned away from the fire is not black in a lit room: it takes a part of the light as if it
		// looked at the fire, more the less it is turned away. Not the outer side of a door: a lamp in the
		// room would have it glow in the street. (A thing's normal comes short, by its voxels' scale.)
		float bounce = 1.0;
		if (!LIGHT_IS_DIRECTIONAL && int(round(packed.x)) % 64 == NO_MATERIAL && (drift_lean.y < 0.5 || drift_lean.y > 1.5)) {
			bounce = smoothstep(0.0, THING_FULL, dot(n, to_light));
			bounce = mix(bounce < 1.0 && outer_side(world_pos, normalize(world_normal)) ? 0.0 : THING_BOUNCE, 1.0, bounce);
			n = to_light;
		}
		vec3 lit = toon_light(n, to_light, LIGHT_COLOR, sun_att, SPECULAR_AMOUNT, LIGHT_IS_DIRECTIONAL, clouds, light_at,
			light_reach * length(unshear_dir(drawn))) * bounce;
		// Nor what a block stands between it and the light. The side a thing turns away is asked for from above the thing:
		// what the room gives back comes round the thing itself, not through a wall.
		vec3 asked = bounce < 1.0 ? vec3(world_pos.x, world_pos.y + THING_OVER, world_pos.z) : world_pos;
		if (!LIGHT_IS_DIRECTIONAL && lit != vec3(0.0) && light_hidden(shear(world_pos), drawn, asked, world_normal)) {
			lit = vec3(0.0);
		}
		if (!LIGHT_IS_DIRECTIONAL && lit != vec3(0.0)) {
			lit *= lamp_seen(world_pos, normalize(world_normal));
		}
		// A snowdrift's side turned from a torch or a fire in shade, the side toward it
		// lit a little more (drift_lean; the user 2026-12-04).
		if (!LIGHT_IS_DIRECTIONAL && drift_lean.y > 0.5 && drift_lean.y < 1.5 && lit != vec3(0.0)) {
			vec2 on_ground = (INV_VIEW_MATRIX * vec4(to_light, 0.0)).xz;
			float toward = dot(drift_lean.xz, on_ground / max(length(on_ground), 0.001));
			lit *= 1.0 + (toward > 0.0 ? DRIFT_LAMP_LIT * toward : DRIFT_LAMP_UNLIT * toward);
		}
		if (gleam > 0.0) {
			lit *= mix(vec3(1.0), CONTOUR_OWN + CONTOUR_GLEAM / max(ALBEDO, vec3(0.002)), smoothstep(0.0, 0.5, gleam));
		}
		// Snow in clear sun: its shadows and the slopes turned from the sun get part of the
		// way to the light of open flat ground (clouds' shadows still pass over it), the
		// light a sunny snow field throws back.
		if (LIGHT_IS_DIRECTIONAL && snow_lit > 0.0) {
			lit = mix(lit, max(lit, LIGHT_COLOR * clouds / PI * SNOW_BOUNCE_TINT), SNOW_BOUNCE * snow_lit);
		}
		// A glittering texel of snow (glint: its colour in the twos, its brightness in the rest).
		float glint_hue = floor(glint * 0.5);
		float g = glint - glint_hue * 2.0;
		if (LIGHT_IS_DIRECTIONAL) {
			vec3 sun = compat_sun(lit, ALBEDO);
			if (g > 0.0) {
				// White on sunlit white snow would not show: the texel takes its colour as bright as the
				// snow round it shows (brighter under the moon or a thin sun, a little past white,
				// GLINT_TOP), where the light reaches it (none in shadow).
				vec3 tint = glint_hue < 0.5 ? GLINT_ICE : (glint_hue < 1.5 ? GLINT_GOLD : GLINT_LILAC);
				vec3 shown = ALBEDO * (ambient_light + sun);
				float bright = max(max(shown.r, shown.g), shown.b);
				vec3 want = tint * min(bright * (1.0 + GLINT), max(bright, 1.0) * GLINT_TOP);
				float reach = smoothstep(0.12, 0.25, max(max(lit.r, lit.g), lit.b) / max(max(max(LIGHT_COLOR.r, LIGHT_COLOR.g), LIGHT_COLOR.b), 1e-4));
				sun = mix(sun, want / max(ALBEDO, vec3(0.05)) - ambient_light, g * reach);
			}
			DIFFUSE_LIGHT += sun;
		} else {
			DIFFUSE_LIGHT += lit * lamp_gain * (1.0 + g * GLINT_LAMP);
		}
	}
}
