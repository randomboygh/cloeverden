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
// MeshFaces.ROOM_VOXEL): the view in layers leaves it whole behind the player (layer_keeps).
const int ROOM_VOXEL = 64;
// A voxel of a light set down or hung (flag bit 256 on material 63, MeshFaces.LIGHT_VOXEL): the view in layers draws
// the whole light or none of it (layer_keeps, asked once for the light in vertex()).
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
float relief_deep(int m) {
	int n = (material_bits[m] >> SNOW_RELIEF_SHIFT) & 7;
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

// The plates' noise and the heat's of the melt at `p` (see molten_color).
vec2 lava_fields(vec2 p, float salt) {
	vec2 warp = vec2(noise_at(p / 15.0 + salt),
		noise_at(p / 15.0 + vec2(0.37, 0.61) + salt)) - 0.5;
	vec2 w = p + warp * 2.2;
	return vec2(noise_at(w / 7.0 + salt * 1.7),
		noise_at(w / 5.5 + vec2(0.53, 0.19) - salt));
}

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
	// out as the other, half a phase behind, fades in (a flow map's two phases).
	float ph = t / LAVA_PHASE;
	float pa = fract(ph);
	float pb = fract(ph + 0.5);
	float wa = 1.0 - abs(2.0 * pa - 1.0);
	vec2 fa = lava_fields(q - way * speed * LAVA_PHASE * pa, floor(ph) * 0.137);
	vec2 fb = lava_fields(q - way * speed * LAVA_PHASE * pb, floor(ph + 0.5) * 0.137 + 0.5);
	vec2 f = mix(fb, fa, wa);
	// Blending two looks flattens the noise toward its mean: stretch it back.
	f = (f - 0.5) / mix(0.8, 1.0, abs(2.0 * wa - 1.0)) + 0.5;
	float plates = f.x;
	float heat = f.y;
	// Waves: rings running out from the middle of a crater, else two ways as over water.
	float wave = radial ? sin(from_mid * 3.2 - t * LAVA_WAVE_PACE * 2.2)
		: sin(dot(q, vec2(2.4, 1.5)) - t * LAVA_WAVE_PACE * 2.0) * 0.5
			+ sin(dot(q, vec2(-1.2, 2.7)) - t * LAVA_WAVE_PACE * 1.3) * 0.5;
	float d = hash12(floor(q * TEXELS) + 17.0);
	// The crust: where the plates' noise is high; none right over the vent, where it wells up hot.
	float crust = plates - 0.53 + (d - 0.5) * 0.015 - (radial ? 0.25 * (1.0 - smoothstep(0.5, 2.0, from_mid)) : 0.0);
	if (!wall && crust > 0.0) {
		return crust < 0.02 ? LAVA_YELLOW : (crust < 0.045 ? LAVA_CRUST_LIT : LAVA_CRUST);
	}
	float v = heat * 0.75 + wave * 0.08 + (d - 0.5) * 0.08 + (wall ? 0.08 : 0.0);
	if (radial) {
		// Hottest where it wells up.
		v += 0.18 * (1.0 - smoothstep(0.4, 2.0, from_mid));
	}
	// Near a plate's edge the melt is cooler, red.
	v -= smoothstep(-0.1, 0.0, crust) * 0.2;
	// A bubble now and then: a ring that swells and bursts, white-hot.
	vec2 g = floor(q / 1.5);
	float own = hash12(g + 5.0);
	if (!wall && own < 0.3) {
		float bp = fract(t * 0.2 + own * 13.0);
		vec2 mid = (g + 0.3 + 0.4 * vec2(hash12(g + 9.0), hash12(g + 23.0))) * 1.5;
		float r = bp * 0.32;
		float far = length(floor(q * TEXELS) / TEXELS - mid);
		if (bp < 0.5 && abs(far - r) < 0.7 / TEXELS) {
			return LAVA_WHITE;
		}
		if (bp < 0.5 && far < r) {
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

// Where the point is in the picture, for the dither of the light rings (light_texel).
varying vec2 light_xz;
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

// Whether the rock's section ends at the cell beside, `q` the same point of its face a
// hair inside it: the cell is open, or the layers keep it (its own face shows), or the
// line of sight from there comes to an open cell (layer_fills: a hollow shows there).
bool section_ends(vec3 q, vec2 texel) {
	return !solid_at(q) || layer_alpha(floor(q / CELL)) >= 1.0 || !layer_fills(q, texel);
}

// Texels from the point `p` of a face looking along `n` that the layers fill in as the
// rock's section to the nearest edge of its cell where the section ends (section_ends),
// 99 for none or a face not along an axis (a slope, a diagonal wall). Edges farther
// than SECTION_RIM are not looked at (each look follows a line of sight).
float section_rim(vec3 p, vec3 n, vec2 texel) {
	vec3 an = abs(n);
	if (max(an.x, max(an.y, an.z)) < 0.9) {
		return 99.0;
	}
	vec3 u = an.x > 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 v = an.y > 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	vec3 inside = p / CELL - n * 0.01;
	vec3 cell = floor(inside);
	vec2 t = floor(vec2(dot(inside - cell, u), dot(inside - cell, v)) * CELL_TEXELS);
	vec3 q = p - n * 0.01;
	float best = 99.0;
	// The nearer edge of each pair first: once one is found the farther needs no look.
	for (int k = 0; k < 4; k++) {
		float low = k < 2 ? t.x : t.y;
		float high = CELL_TEXELS - 1.0 - low;
		bool at_low = (low < high) == ((k & 1) == 0);
		float d = at_low ? low : high;
		if (d < min(best, SECTION_RIM) && section_ends(q + (k < 2 ? u : v) * (at_low ? -CELL : CELL), texel)) {
			best = d;
		}
	}
	return best;
}

// How bright the rock's section is at texel `st` of the screen's plane, `frag` the pixel
// of a screen `size`: 1 round the middle, down to 0 toward the corners (SECTION_NEAR,
// SECTION_FAR), in dithered steps fixed to the world.
float section_fade(vec2 st, vec2 frag, vec2 size) {
	float d = length(frag - size * 0.5) / max(length(size * 0.5), 1.0);
	float v = (1.0 - clamp((d - SECTION_NEAR) / (SECTION_FAR - SECTION_NEAR), 0.0, 1.0)) * SECTION_STEPS;
	return (floor(v) + (bayer4(st) < fract(v) ? 1.0 : 0.0)) / SECTION_STEPS;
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
	float block = hash12(floor(st / SECTION_GRAIN));
	float speck = hash12(st + 17.0);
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
		float s = hash12(vec2(seed * 131.0, float(k) * 17.0 + 3.0));
		ivec2 p = k == 0 ? t : (k == 1 ? ivec2(t.y, t.x) : ivec2(t.x, 7 - t.y));
		int x = 1 + int(s * 6.0);
		int len = k == 0 ? 4 + int(hash12(vec2(seed, 5.0)) * 5.0)
			: (k == 1 ? 2 + int(hash12(vec2(seed, 9.0)) * 3.0) : 3 + int(hash12(vec2(seed, 13.0)) * 3.0));
		for (int y = 0; y < 8; y++) {
			if (y > 0) {
				float r = hash12(vec2(s * 57.0 + float(y), float(k) + 1.0));
				x = clamp(x + (r < 0.3 ? -1 : (r > 0.7 ? 1 : 0)), 0, 7);
			}
			if (y == p.y && y < len) {
				shade = min(shade, p.x == x ? 0.42 : (abs(p.x - x) == 1 ? 0.88 : 1.0));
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
// A factor of colour `f` made `g` times as far from white (a mark grown deeper with age).
vec3 deeper(vec3 f, float g) {
	return vec3(1.0) - (vec3(1.0) - f) * g;
}

// How far the lime has come off at texel `f` of a face, above 0 where the stone shows.
float lime_off(vec2 f, float salt, float age) {
	return noise_at(f / (TEXELS * 2.7) + salt * 0.53) + 0.9 * noise_at(f / (TEXELS * 7.3) + salt * 0.29 + 0.4)
		+ 0.04 * hash12(floor(f / 2.0) + salt) - 1.34 + 0.12 * age;
}

vec3 wear_mark(int kind, vec2 f, float salt, bool wall, bool joint, bool below_joint, float age) {
	vec3 k = vec3(1.0);
	// Past the age of a road (0) the marks grow deeper as well as more.
	float g = 1.0 + 0.9 * max(age, 0.0);
	float s = hash12(f + salt * 13.0 + 3.0);
	k *= s < 0.03 + 0.05 * age ? 0.93 : (s > 0.98 ? 1.05 : 1.0);
	float dither = (bayer4(f) - 0.5) * 0.06;
	vec2 at = f / (TEXELS * 4.0) + salt * 0.37;
	float stain = noise_at(at) + dither;
	float worn = noise_at(at * 1.7 + vec2(0.43, 0.19)) + dither;
	if (kind == WEAR_WOOD) {
		// Dark wet or weathered patches, greyed sun-bleached ones; streaks of grain along the
		// boards, now and then a knot.
		k *= stain > 0.74 - 0.2 * age ? deeper(vec3(0.91, 0.89, 0.87), g) : vec3(1.0);
		k *= worn > 0.76 - 0.14 * age ? deeper(vec3(1.05, 1.04, 1.06), g) : vec3(1.0);
		if (!joint) {
			k *= hash12(vec2(floor(f.x / 5.0), f.y) + salt) < 0.05 + 0.04 * max(age, 0.0) ? 0.94 : 1.0;
			k *= hash12(f + salt + 77.0) > 0.997 ? 0.7 : 1.0;
		}
	} else if (kind == WEAR_TILE) {
		// Lichen in pale green-yellow patches, faded tiles, soot-dark ones.
		k *= stain > 0.76 - 0.2 * age ? deeper(joint ? vec3(0.9, 1.04, 0.78) : vec3(0.97, 1.02, 0.88), g) : vec3(1.0);
		k *= worn > 0.77 - 0.14 * age ? deeper(vec3(1.05, 1.04, 1.02), g) : (worn < 0.2 + 0.08 * max(age, 0.0) ? deeper(vec3(0.93), g) : vec3(1.0));
	} else if (kind == WEAR_LIME) {
		// Lime yellowed in broad patches and greyed in others.
		k *= stain > 0.7 - 0.2 * age ? deeper(vec3(0.95, 0.93, 0.87), g) : vec3(1.0);
		k *= worn > 0.72 - 0.14 * age ? deeper(vec3(0.94, 0.95, 0.97), g) : vec3(1.0);
		// On a wall runs of rain, from a joint down, broken toward their ends.
		vec2 grid = vec2(7.0, 40.0);
		vec2 sq = floor(f / grid);
		float h = hash12(sq + salt * 3.0 + 61.0);
		float share = 0.12 + 0.14 * age;
		if (wall && h < share) {
			h /= share;
			vec2 q = f - sq * grid - vec2(1.0 + floor(fract(h * 37.0) * 4.0), 8.0 * floor(fract(h * 91.0) * 2.0));
			float long = 9.0 + floor(fract(h * 53.0) * 20.0);
			if (q.y >= 0.0 && q.y < long && (q.x == 0.0 || (q.x == 1.0 && q.y < 0.6 * long)) && (q.y < 0.65 * long || mod(f.x + f.y, 2.0) < 0.5)) {
				k *= deeper(vec3(0.89, 0.89, 0.83), g);
			}
		}
		// Come off down to the grey stone, the coat's edge in shade above, lit below.
		bool above = lime_off(f - vec2(0.0, 1.0), salt, age) > 0.0;
		if (lime_off(f, salt, age) > 0.0) {
			return vec3(0.8, 0.79, 0.77) * (above ? 1.0 : 0.84) * (s > 0.8 ? 0.95 : 1.0);
		}
		k *= above ? 1.06 : 1.0;
		return k;
	} else if (kind == WEAR_METAL) {
		// Each plate of its own tone, a dent or a scratch on some; tarnish in patches.
		vec2 plate = floor(f / 8.0);
		vec2 q = f - plate * 8.0;
		float h = hash12(plate + salt * 5.0 + 19.0);
		k *= mix(0.92, 1.05, h);
		k *= stain > 0.7 - 0.2 * age ? deeper(vec3(0.89, 0.87, 0.87), g) : vec3(1.0);
		k *= worn > 0.76 - 0.14 * age ? deeper(vec3(0.94, 0.93, 0.95), g) : vec3(1.0);
		float n = fract(h * 113.0);
		vec2 c = vec2(3.0) + floor(2.0 * fract(h * vec2(37.0, 71.0)));
		if (n < 0.1 + 0.08 * age) {
			vec2 d = q - c;
			float lit = d.x + d.y;
			k *= dot(abs(d), vec2(1.0)) > 2.5 || max(abs(d.x), abs(d.y)) > 1.5 ? 1.0 : (lit < 0.0 ? 0.76 : (lit > 0.0 ? 1.13 : 0.92));
		} else if (n < 0.2 + 0.1 * age) {
			float d = q.x - c.x + (q.y - c.y) * (n < 0.15 ? 1.0 : 2.0);
			k *= q.y < 1.0 || q.y > 6.0 || q.x < 1.0 || q.x > 6.0 ? 1.0 : (d == 0.0 ? 1.12 : (d == 1.0 ? 0.88 : 1.0));
		}
		return k;
	} else {
		// Damp dark patches, worn pale spots, moss in the joints.
		k *= stain > 0.76 - 0.2 * age ? deeper(vec3(0.92, 0.93, 0.95), g) : vec3(1.0);
		k *= worn > 0.77 - 0.14 * age ? deeper(vec3(1.05), g) : vec3(1.0);
		if (joint && noise_at(at * 2.3 + 0.7) + dither > 0.7 - 0.14 * age) {
			k *= vec3(0.86, 1.0, 0.72);
		}
	}
	// Chips off an element's edge: a texel or two under a joint gone dark.
	if (below_joint && hash12(floor(vec2(f.x / 2.0, f.y)) + salt + 41.0) < (kind == WEAR_TILE ? 0.03 : 0.04) + 0.14 * age) {
		k *= 0.7;
	}
	return k;
}

// The colour `col` of a wooden thing's voxel on board `board` of it (its colour's alpha in bytes, VoxelBoards), `m` its place
// on the model in voxels, `n` its face's way out, `own` a number of the thing's own from 0 to 1, by the place it stands at,
// `worn` how old it is (0 new, 1 fully worn), `open` whether it stands under the open sky.
vec3 board_look(vec3 col, int board, vec3 m, vec3 n, float own, float worn, bool open) {
	int way = board / 64;
	int first = board % 64 - 1;
	vec3 an = abs(n);
	ivec3 v = ivec3(floor(m - n * 0.5 + 0.02));
	ivec2 f = an.x > 0.5 ? v.yz : (an.y > 0.5 ? v.xz : v.xy);
	int plane = an.x > 0.5 ? v.x : (an.y > 0.5 ? v.y : v.z);
	if (way == 0) {
		// Iron: a tone of the thing's own, rust in specks and patches as it ages.
		float rust = hash13(vec3(v) + own * 31.0) * 0.6 + hash13(vec3(v / 2) + own * 47.0) * 0.4;
		return rust < worn * (open ? 0.62 : 0.4) - 0.08 ? col * mix(vec3(1.25, 0.82, 0.6), vec3(1.02, 0.66, 0.48), hash12(vec2(f) + own)) + vec3(0.03, 0.0, 0.0)
			: col * mix(0.9, 1.1, hash12(vec2(own * 137.0, 5.0)));
	}
	int along = way == 2 ? f.y : f.x;
	int across = ((way == 2 ? f.x : f.y) - first + 4 * BOARD_ROWS) % BOARD_ROWS;
	// The thing's own tone: lighter or darker, warmer or greyer; fresh wood is light and yellow, old wood grey, most of
	// all where the rain falls on it.
	vec3 k = mix(vec3(0.86), vec3(1.08), hash12(vec2(own * 173.0, 3.0)));
	k *= mix(vec3(1.04, 1.0, 0.92), vec3(0.95, 1.0, 1.09), hash12(vec2(own * 311.0, 11.0)));
	k *= mix(vec3(1.07, 1.05, 0.98), vec3(1.0), smoothstep(0.0, 0.3, worn));
	float grey = worn * (open ? 0.34 : 0.12);
	col = mix(col, vec3(dot(col, vec3(0.36, 0.4, 0.24))), grey) * (1.0 - 0.08 * worn);
	if (open && m.y < 3.0 && an.y < 0.5) {
		// Damp by the ground, the more the older.
		float damp = hash12(vec2(float(an.x > 0.5 ? v.z : v.x), own * 57.0));
		k *= m.y < 1.0 + 2.0 * damp && damp < worn * 1.2 ? vec3(0.8, 0.88, 0.74) : vec3(1.0);
	}
	// The board's.
	float salt = hash13(vec3(float(first) + 0.5, float(plane) * 1.7 + dot(n, vec3(3.0, 5.0, 7.0)), own * 97.0));
	k *= salt < 0.1 ? 0.86 : (salt < 0.38 ? 0.94 : (salt < 0.82 ? 1.0 : (salt < 0.95 ? 1.06 : 1.13)));
	if (way == 3 || across >= BOARD_TALL) {
		return col * k;
	}
	along += 256 + int(fract(salt * 53.0) * float(BOARD_WIDE));
	float share = mix(BOARD_MARKS.x, BOARD_MARKS.y, hash12(vec2(own * 71.0, 29.0))) * mix(0.55, 1.6, worn);
	float h = hash12(vec2(float(along / BOARD_WIDE), salt * 211.0));
	if (h >= share) {
		return col * k;
	}
	h /= share;
	int x = along % BOARD_WIDE;
	x = fract(h * 77.0) < 0.5 ? x : BOARD_WIDE - 1 - x;
	vec4 mark = texelFetch(terrain_atlas, ivec2(int(h * 32.0) * BOARD_WIDE + x, MARKS_BOARDS + across), 0);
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
	// A light the view in layers does not keep (layer_keeps, by the cell it is in) loses its flag and is thinned out as
	// the building is; one that keeps it is drawn whole. A druse (both flags) is a part of its chunk's mesh, so where in
	// its cell the vertex lies is in UV (ModelCells.ways).
	if (layer_view.x > 0.5) {
		int word = int(round(UV2.x));
		int marks = word % 64 == NO_MATERIAL ? (word / 16384) & (ROOM_VOXEL | LIGHT_VOXEL) : 0;
		if ((marks & LIGHT_VOXEL) != 0) {
			float high = round(UV.y / 8.0);
			vec3 place = marks == LIGHT_VOXEL ? MODEL_MATRIX[3].xyz + vec3(0.0, 0.5 * CELL, 0.0)
				: world_pos - vec3(UV.x, high / 8.0 - 0.5, UV.y - high * 8.0) * CELL;
			if (!layer_keeps(place, true)) {
				packed.x -= float(16384 * marks);
			}
		}
	}
	VERTEX = shear(VERTEX);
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
		vec2 o = contour_way(along, unseen, right);
		// Where the thing ends too, its outline turns a corner: on along the seen face if the face at the end is seen,
		// else along the unseen one. If the line goes out another way from there, the strip goes a little past its
		// end, or in a view aslant the corner is left open.
		vec3 end = along * UV.y;
		vec2 next = dot(end, to_eye) > 0.02 ? contour_way(seen, unseen, right) : contour_way(unseen, end, right);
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

// How much of the land round `xz` lies under crowns, 0..1: the roof map's g blended between the columns' middles, for the
// leaves fallen there.
float crown_cover(vec2 xz) {
	vec2 q = xz / CELL - 0.5;
	vec2 a = floor(q);
	q -= a;
	return mix(mix(column(a).g, column(a + vec2(1.0, 0.0)).g, q.x), mix(column(a + vec2(0.0, 1.0)).g, column(a + 1.0).g, q.x), q.y);
}

vec3 tile_texel(int tile, ivec2 t) {
	return texture(terrain_atlas, atlas_uv(tile, vec2(t))).rgb;
}

// Patches on bare ground by the material's `ground` kind: damp and dry soil with
// pebbles, dunes on sand, moss and lichen on rock. Multiplies the tile colour.
vec3 ground_variety(int mat, vec2 xz, vec2 wt) {
	int ground = (material_bits[mat] >> GROUND_SHIFT) & 3;
	float p = ground_patch(xz, float(mat));
	float q = ground_patch(xz, float(mat) + 7.0);
	float speck = hash12(wt + 13.0);
	vec3 k = vec3(1.0);
	if (ground == GROUND_SOIL) {
		k *= p > 0.66 ? vec3(0.84, 0.82, 0.8) : (p < 0.3 ? vec3(1.08, 1.06, 1.02) : vec3(1.0));
		if (speck > 1.0 - 0.05 * q) {
			k *= vec3(1.3, 1.3, 1.36);
		}
	} else if (ground == GROUND_SAND) {
		k *= p > 0.64 ? vec3(1.05, 1.04, 1.02) : (p < 0.34 ? vec3(0.93, 0.92, 0.9) : vec3(1.0));
		if (speck > 0.992) {
			k *= vec3(0.78, 0.76, 0.74);
		}
	} else if (ground == GROUND_ROCK) {
		k *= p > 0.65 ? vec3(0.9, 1.0, 0.82) : (p < 0.3 ? vec3(1.06) : vec3(1.0));
		if (q > 0.72 && speck > 0.55) {
			k *= vec3(0.84, 0.98, 0.72);
		}
	}
	return k;
}

// Moves the texel `tm` of the tile of a wall of natural ground of `kind`, so that the tile does not repeat, and gives the
// factor of its colour for the layer of ground it lies in. Layers go by height and bend along the wall, the same on both
// sides of a valley, and the tile with them; one tile in two is mirrored. `p` is the texel's place in the world, `face`
// that on the face in texels.
vec3 wall_layer(int kind, vec3 p, vec2 face, inout ivec2 tm) {
	float bend = floor((noise_at(vec2(floor((p.x + p.z) * TEXELS) / (TEXELS * 30.0), 0.37)) - 0.5) * 20.0);
	if (kind == MARKS_BASALT) {
		// Each of the tile's three columns (joints at 4, 9 and 14) is moved by its own.
		float x = face.x + 2.0;
		float column = floor(x / TEXELS) * 3.0 + floor(mod(x, TEXELS) / 5.4);
		tm.y = int(mod(face.y + floor(hash12(vec2(column, 7.0)) * TEXELS), TEXELS));
	} else {
		if (hash12(floor(face / TEXELS) + 3.0) < 0.5) {
			tm.x = int(TEXELS) - 1 - tm.x;
		}
		if (((1 << kind) & MARKS_CAPPED) == 0) {
			tm.y = int(mod(face.y + bend, TEXELS));
		}
	}
	ivec2 at = ivec2(int(floor(p.y * TEXELS) + bend) & 255, MARKS_LAYERS + kind);
	return texelFetch(terrain_atlas, at, 0).rgb * (255.0 / 128.0);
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
	for (int size = 32; size > 8; size /= 2) {
		vec3 m = mark_near(w, size == 32 ? MARKS_LARGE : MARKS_SMALL, float(size), size == 32 ? salt + 57.0 : salt);
		m.y = floor(m.y / row) * row;
		if (m.z < 0.0) {
			continue;
		}
		if (size < 32) {
			vec3 large = mark_near(m.xy, MARKS_LARGE, 32.0, salt + 57.0);
			vec2 off = abs(large.xy - m.xy);
			if (large.z >= 0.0 && max(off.x, off.y) <= 20.0) {
				continue;
			}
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
			int land = int(texelFetch(biome_tints, ivec2(GRASS, b), 0).a * 255.0 + 0.5);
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

// The kind of ore material `m` is, from 1, or 0 for none.
int ore_kind(int m) {
	int k = ((material_bits[m] >> MARKS_SHIFT) & 31) - MARKS_ORES;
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
	const vec4 BORDERS[9] = vec4[](vec4(14.0, 3.0, 10.0, 0.0), vec4(13.0, 1.0, 3.2, 0.4), vec4(14.0, 2.0, 8.8, 1.5),
		vec4(14.0, 2.0, 14.0, 1.5), vec4(13.0, 1.0, 4.4, 3.5), vec4(12.0, 1.0, 6.0, 2.5), vec4(10.0, 1.0, 4.4, 8.0),
		vec4(14.0, 1.0, 1.7, 3.5), vec4(2.0, 1.0, 9.0, 1.0));
	return BORDERS[look];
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
// light (a soft blue grey, the tone round the trees' balls of snow), the line toward it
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

// The share of the texels of snow on tops that glitter at a time (snow_glint), and of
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
vec3 snow_color(vec2 xz, vec2 wt) {
	float drift = ground_patch(xz, 9.0);
	// Kept under 1 because the noon light adds up to more than 1 and the screen
	// encoding lifts bright tones further: 0.73 here is a near white on screen, the
	// hollows stay a light blue grey.
	vec3 c = drift > 0.62 ? vec3(0.73, 0.76, 0.82) : (drift < 0.36 ? vec3(0.64, 0.68, 0.77) : vec3(0.69, 0.72, 0.8));
	float ripple = ground_patch(vec2(xz.x * 1.5, xz.y * 6.0) + 50.0, 13.0);
	if (ripple > 0.6) {
		c *= vec3(1.06, 1.05, 1.03);
	} else if (ripple < 0.4) {
		c *= vec3(0.94, 0.95, 0.98);
	}
	float n = hash12(wt + 29.0);
	// The pale blue specks come and go as the player walks or the camera turns, each along a way
	// of its own (as the glints, snow_glint), and slowly with both still; the darker ones stay.
	vec2 way = vec2(hash12(wt + 101.0), hash12(wt + 113.0)) * 2.4 - 1.2;
	float t = game_time * GLINT_PACE * 0.5 + hash12(wt + 127.0) * 9.0 + dot(player_pos.xz, way) + atan(view_up.x, view_up.y) * 2.5;
	if (hash12(wt + floor(t) * 37.0 + 139.0) > 0.985) {
		c = vec3(0.86, 0.9, 0.96);
	} else if (n < 0.05) {
		c *= vec3(0.9, 0.92, 0.97);
	}
	// In clear sun the tones draw together and toward white, less blue: a sunny field
	// reads light and soft rather than blue grey.
	return mix(c, c * SUN_SNOW_SPREAD + SUN_SNOW_WHITE, snow_sun);
}

// The ridges the wind cut in the snow, a factor of its shade: in some stretches it lies in long low steps, each with a
// line of shade in its lee, a soft one under the bolder of them; in others it is smooth. `wt` is the place in texels.
float snow_ridges(vec2 wt) {
	vec2 xz = (wt + 0.5) / TEXELS;
	float blown = ground_patch(xz * 0.7, 27.0) + (hash12(floor(wt / 3.0) + 7.0) - 0.5) * 0.1;
	if (blown < 0.55) {
		return 1.0;
	}
	vec2 at = vec2(xz.x * 1.25, xz.y * 3.5) + 50.0;
	vec2 step_up = vec2(0.0, 3.5 / TEXELS);
	float here = ground_patch(at, 31.0);
	float above = ground_patch(at - step_up, 31.0);
	// The steps go down by the wind's way: from a level of the pattern to the one under it.
	float level = floor(above * 4.6);
	if (floor(here * 4.6) < level) {
		return mod(level, 2.0) < 0.5 ? 0.82 : 0.88;
	}
	return blown > 0.6 && floor(ground_patch(at - step_up * 2.0, 31.0) * 4.6) > floor(here * 4.6) ? 0.93 : 1.0;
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

// The line `line` taken into a colour's multiplier m and addend a, and into sm, sa for snow lying on the face: snow keeps
// the edges of the face it covers all round, as the balls of snow on the trees keep their soft outline: a blue grey
// line away from the light, a lighter one toward it (white on white a light rim would not show), a cool lift inside.
void edge_tone(int line, bool top, inout vec3 m, inout vec3 a, inout vec3 sm, inout vec3 sa) {
	if (line == LINE_RIM) {
		m = vec3(1.22, 1.2, 1.1);
		a = vec3(0.025);
		sm = SNOW_LIT_LINE;
	} else if (line == LINE_DARK) {
		m = vec3(top ? 0.45 : 0.6);
		sm = top ? SNOW_OUTLINE : mix(SNOW_OUTLINE, vec3(1.0), 0.3);
	} else if (line == LINE_BEVEL) {
		m = vec3(1.16, 1.14, 1.06);
		a = vec3(0.02);
		sm = SNOW_RIM;
		sa = vec3(0.02);
	}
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
// cell above this top that is cut (the top shows under it), -1 for none.
vec2 contact_shadow(vec2 p, int walls, int shade, bool top, int under) {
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
	if (under >= 0) {
		vec2 q = vec2(under == 1 || under == 2 ? CELL_TEXELS - p.x : p.x, under >= 2 ? CELL_TEXELS - p.y : p.y);
		near = max(curve_gap(vec2(mid) - q, bulge), 0.0);
		tone = contact_tone(vec4(near)).x;
	}
	int fills = 0;
	for (int k = 0; k < 4; k++) {
		if (((shade >> k) & 1) != 0) {
			bool e = k == 1 || k == 2;
			bool s = k >= 2;
			bool by_x = (walls & (e ? 64 : 16)) != 0;
			bool by_y = (walls & (s ? 4 : 1)) != 0;
			vec2 q = vec2(e ? CELL_TEXELS - p.x : p.x, s ? CELL_TEXELS - p.y : p.y);
			if (by_x && by_y) {
				fills |= shape != 0 ? 1 << k : 0;
			} else if ((by_x || by_y) && top && shape == 0) {
				// Beside a slope the wall gets lower here, down to nothing: its shadow runs out with it.
				float high = 1.0 / max(slope_rise((by_x ? q.y : q.x) / CELL_TEXELS), 0.02);
				gap *= vec4(by_y && !s ? high : 1.0, by_y && s ? high : 1.0, by_x && !e ? high : 1.0, by_x && e ? high : 1.0);
			} else if (by_x) {
				// The wall W or E is cut back here.
				if (q.y < mid) {
					float d = curve_gap(vec2(q.x + mid, mid - q.y), bulge);
					gap = e ? vec4(gap.xyz, d) : vec4(gap.xy, d, gap.w);
				}
			} else if (by_y) {
				if (q.x < mid) {
					float d = curve_gap(vec2(mid - q.x, q.y + mid), bulge);
					gap = s ? vec4(gap.x, d, gap.zw) : vec4(d, gap.yzw);
				}
			} else {
				float d = shape == 0 || !top ? length(q) : curve_gap(q + mid, bulge);
				near = min(near, d);
				tone *= contact_tone(vec4(d)).x;
			}
		}
	}
	vec4 sides = contact_tone(gap);
	tone *= sides.x * sides.y * sides.z * sides.w;
	near = min(near, min(min(gap.x, gap.y), min(gap.z, gap.w)));
	for (int k = 0; k < 4; k++) {
		if (((fills >> k) & 1) != 0) {
			bool e = k == 1 || k == 2;
			bool s = k >= 2;
			vec2 q = vec2(e ? gap.w : gap.z, s ? gap.y : gap.x);
			float d = min(q.x, q.y);
			if (q.x < mid && q.y < mid) {
				d = clamp(-curve_gap(vec2(mid) - q, bulge), 0.0, d);
			}
			near = min(near, d);
			tone *= contact_tone(vec4(d)).x / ((e ? sides.w : sides.z) * (s ? sides.y : sides.x));
		}
	}
	return vec2(tone, near);
}

// The codes of the marks on the tops by a trunk or a log (src/client/world/wood_shade.gd has them all): the columns
// each way a standing one's column is told in, and the first code of a lying one.
const int WOOD_REACH = 3;
const int WOOD_LONG = 4096;

// Texels from point `p` of a cell's top (texels from its corner) to the bark of the standing wood of code `k`, 0 for
// none, under 0 inside it.
float round_gap(int k, vec2 p) {
	if (k == 0) {
		return 1000.0;
	}
	int side = 2 * WOOD_REACH + 1;
	int c = (k - 1) % (side * side);
	vec2 v = p - (vec2(float(c % side - WOOD_REACH), float(c / side - WOOD_REACH)) + 0.5) * CELL_TEXELS;
	int r = (k - 1) / (side * side);
	// A pillar of logs has no radius: a square of 6 texels.
	return r == 0 ? length(max(abs(v) - 3.0, vec2(0.0))) : length(v) - float(r) * 0.25;
}

// The same to the nearer of the woods whose codes a top carries: two standing ones, or one lying.
float wood_gap(ivec2 wood, vec2 p) {
	int ky = wood.y - 2;
	if (wood.x < WOOD_LONG) {
		return min(round_gap(wood.x, p), round_gap(ky, p));
	}
	int kx = wood.x - WOOD_LONG;
	float a = float(kx % 64) * TAU / 64.0;
	vec2 way = vec2(cos(a), sin(a));
	vec2 v = p - 0.5 * CELL_TEXELS;
	int end = kx / 64;
	float along = end == 63 ? -1000.0 : dot(v, way) - float(end - 40) * 0.5;
	float side = abs(dot(v, vec2(way.y, -way.x)) - float(ky % 128 - 64) * 0.5) - float(ky / 128) * 0.5;
	return length(max(vec2(along, side), vec2(0.0)));
}

// Where on the roof map a face at `p` (normal `n`, flags `flag`, a top or not) looks for
// what covers it, x and z the column and y the height: a wall the column it faces (a
// diagonal one too, whose middle lies in its own column), a top its own column, a
// sloping top from the top of its cell (it may go down into the cell below, a deep
// corner), and ground in the cut corner of a wall, which lies in the wall's column, the
// column beyond the corner, open to the sky like it.
vec3 open_probe(vec3 p, vec3 n, int flag, bool top) {
	if (!top) {
		vec2 xz = p.xz + n.xz * CELL * 0.75;
		return vec3(xz.x, p.y, xz.y);
	}
	if ((flag & 72) == 72) {
		int k = (flag >> 4) & 3;
		vec2 out_dir = vec2(k == 1 || k == 2 ? 1.0 : -1.0, k >= 2 ? 1.0 : -1.0);
		vec2 xz = (floor(p.xz / CELL) + 0.5 + out_dir) * CELL;
		return vec3(xz.x, p.y, xz.y);
	}
	return vec3(p.x, p.y + ((flag & 4) != 0 ? CELL : 0.0), p.z);
}


// How brightly the texel `wt` of snow on a top glitters now, 0..1 (glint): GLINT_SHARE of
// them, each flaring and fading along a way of its own as the camera moves or turns, and
// slowly with it still. Over GLINT_STAR it is a star: its four neighbours glitter too
// (by what is over GLINT_STAR).
// `cam` is the camera's place over the ground (xz) and its turn (z, view_up's angle).
float snow_glint(vec2 wt, vec3 cam) {
	vec2 way = vec2(hash12(wt + 11.0), hash12(wt + 29.0)) * 2.4 - 1.2;
	float t = game_time * GLINT_PACE + hash12(wt + 67.0) * 9.0 + dot(cam.xy, way) + cam.z * 2.5;
	float h = hash12(wt + floor(t) * 31.0 + 53.0);
	float flare = sin(fract(t) * 3.14159);
	return h > 1.0 - GLINT_SHARE ? flare * (h > 1.0 - GLINT_SHARE * GLINT_STARS ? 2.0 : 1.0) : 0.0;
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
			if (hash13(mid + 17.0) >= SPARKLE_FEW) {
				continue;
			}
			float phase = fract(time / SPARKLE_PERIOD + hash13(mid) * 7.31);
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
	int tile = code == NO_MATERIAL ? NONE
		: code * 3 + ((flag & 1) != 0 ? 1 : (world_normal.y < -0.5 ? 2 : 0));
	// Cut levels still cast their shadows, so caves and rooms stay in the dark.
	// A face counts as the cell it closes (see layer_alpha): a hair inside it.
	bool layers = layer_view.x > 0.5;
	vec3 own = layers ? world_pos - world_normal * 0.01 : world_pos;
	bool cut = !IN_SHADOW_PASS && cut_hides(own, floor(grid_plane(world_pos) * TEXELS));
	// What stands or hangs in the player's room is no part of what the layers open (layer_keeps); a light was asked
	// for as a whole in vertex().
	if (cut && layers && tile == NONE && (flag & (ROOM_VOXEL | LIGHT_VOXEL)) != 0) {
		cut = (flag & LIGHT_VOXEL) == 0 && !layer_keeps(own, false);
	}
	// Where the layers leave out a face with rock behind it, the rock's section shows: the rock's own faces alone, a
	// thing stands in an open cell (its texels left out were painted black over the wall kept behind it).
	bool fill = false;
	if (cut) {
		fill = layers && tile != NONE && layer_fills(own, floor(grid_plane(world_pos) * TEXELS));
		if (!fill) {
			discard;
		}
	}
	if (is_drift(packed.x, UV)) {
		// The shrinking footprint of a melting drift, with a dithered rim.
		float r = length(UV - 4.0) * 2.0;
		if (r > drift_size() + (bayer4(floor(world_pos.xz * TEXELS)) - 0.5) * 0.15) {
			discard;
		}
	}
	// Glass (a voxel with flag 32, VoxelModel.glass: a greenhouse's panes) keeps only GLASS_SHOWN
	// of its texels, in a fixed pattern of the picture's pixels, so every pane before and behind
	// leaves out the same ones and what it covers shows through; the sun's light passes.
	if (tile == NONE && (flag & 32) != 0 && (IN_SHADOW_PASS || bayer4(floor(grid_plane(world_pos) * TEXELS)) >= GLASS_SHOWN)) {
		discard;
	}
	// A built cell's faces (ChunkMesher.BUILT_BLUE) and the things of voxels (placed, dropped)
	// go above the build mode's cut of the floors; natural ground and snow drifts stay.
	bool built = tile != NONE ? COLOR.b < 0.3 : !is_drift(packed.x, UV);
	bool bark = tile != NONE && !built && (material_bits[tile / 3] & TRUNK) != 0;
	if (!IN_SHADOW_PASS && built && above_build_cut(own)) {
		discard;
	}
	// The trunk of a tree nearer the viewer than the player clears round them (see
	// trunk_through), but for its foot: its first cell stays whole and the
	// TRUNK_RISE cells above it clear more and more from the bottom up. The vertex
	// alpha of a trunk's faces says which cell of it they are, in eighths (see
	// TrunkMesher.trunk_faces): 1 the foot, 2 the next, up to 5.
	if (!IN_SHADOW_PASS && tile != NONE && !built && COLOR.a < 0.9 && (material_bits[tile / 3] & TRUNK) != 0) {
		float level = floor(COLOR.a * 8.0 + 0.5) - 1.0;
		float rise = clamp((level - 1.0 + fract(world_pos.y / CELL)) / TRUNK_RISE, 0.0, 1.0);
		vec2 lt = light_texel(light_xz);
		if (bayer4(lt) < trunk_through(lt, world_pos) * rise) {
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
	bool top = world_normal.y > 0.5 || (slanted && tile % 3 == 0);
	// The dark caps of the cut (see ChunkMesher.build_cap) are cross-sections, not
	// ground: nothing grows on them.
	bool cap = tile != NONE && COLOR.r < 0.5;
	// Texels are looked up a 32nd of a texel off the world position: on a diagonal wall
	// the middles of the pixels fall right on the texels' edges, and the least rounding
	// error (a phone's GPU) flips them from one texel to the next as the view moves.
	// The ground's patterns (patches, specks, tints, snow) are laid by `gp`: the world
	// position, on a slope moved up the picture by its height over the level line
	// below it (`band`). A slope turned to the camera covers 2-3 times the screen rows
	// of its footprint: laid by x and z its patterns stretched into streaks; laid this
	// way they keep a pixel a texel like a flat top, and jump back at each level line,
	// where the shade at the foot of the level (below) hides the seam. "Up the picture"
	// is that of the view the camera rests at nearest (rest_view): by the view shown the
	// patterns crawled over the slope while the camera turned.
	float band = world_pos.y - floor(world_pos.y / CELL + 0.002) * CELL;
	vec3 gp = world_pos;
	if (slanted) {
		gp.xz += rest_view.xy * (rest_view.z * band);
	}
	vec3 tp = gp + vec3(1.0 / (32.0 * TEXELS));
	// Sand trembles in the heat (heat_wobble); what stands on it does not.
	if (heat_ground > 0.0 && top && tile != NONE && ((material_bits[tile / 3] >> GROUND_SHIFT) & 3) == 2) {
		tp.x += heat_wobble(floor(tp.xz * TEXELS), game_time) / TEXELS;
	}
	vec2 wt = floor(tp.xz * TEXELS);
	// The tile drawn here: this face's, or a neighbour's spilling over the edge.
	int pick = tile;
	// The brightness of the material's texel drawn here and of the one above it in its
	// texture, for relief_deep.
	float tex_lum = 1.0;
	float tex_up = 1.0;
	// A cracked block's cracks (crack_mark), drawn over its edges' lines as well.
	float cracks = 1.0;
	if (tile != NONE) {
		// The tile's texel at this spot of the world: x and z on tops, across and down
		// on walls.
		vec2 across = abs(world_normal.y) > 0.5 ? tp.xz
			: vec2(abs(world_normal.x) > 0.5 ? tp.z : tp.x, -tp.y);
		vec2 face = floor(across * TEXELS);
		// The ore here (ore_kind), and how far in from the edge of its deposit, in texels (below 0: that of the cell beside).
		int ore = ore_kind(code);
		float ore_deep = 9.0;
		// The cells beside: on a top the tops, on a wall (`aside`) those on its plane (above, below, along). Where the ground
		// changes, its border strays from the cells' edge as the looser of the two grounds does (border_way), so that none runs
		// along the cells. With a built block (no priority, no side_fray) it stays straight.
		bool aside = !top && (flag & 12) == 0 && world_normal.y > -0.5 && ((material_bits[code] >> SIDE_FRAY_SHIFT) & 7) > 0;
		int hung = 0;
		if (top || aside) {
			// The word runs up to 2^24, where a float holds whole numbers only: adding a
			// half to an odd one rounds it up to the even one past it, which read the
			// north neighbour as the next material (clay's as a bed's, whose furrows
			// spilled over clay in dashes). It is whole already: round() keeps it.
			// (A wall's is ChunkMesher._side_tiles; NO_TILES rounds to 2^24, whose lanes read 0, air, never beside: skipped.)
			int n = int(round(packed.y));
			// (An ore lies in the rock: its ground is the stone's.)
			int ground = ore != 0 ? STONE : code;
			int own = border_rank(ground);
			int look = border_look(ground);
			// Whether the ground goes on across the corner of the cell the texel is by (MeshFaces.OWN_CORNERS).
			bool turns = (flag & 8) == 0 && ((flag >> (4 + (t.x > 3 ? 1 : 0) + (t.y > 3 ? 2 : 0))) & 1) != 0;
			// How deep in the ground beside the texel lies, in texels: past half a one it is drawn as that ground.
			float most = 0.5;
			// (Most faces have their own material all round, and a wall often none beside: nothing to do.)
			for (int e = n == code * 0x41041 || (aside && (n & 0xffffff) == 0) ? 4 : 0; e < 4; e++) {
				// (Air is never a neighbour's top.)
				int nc = (n >> (6 * e)) & 63;
				if (nc != NO_MATERIAL && nc != 0 && nc != code) {
					int there = material_bits[nc];
					int dist = edge_distance(t, e);
					// An ore thins out toward the edge of its deposit and past it into the rock beside (ore_over).
					int near_ore = ore_kind(nc);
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
							pick = beyond * 3 + (aside ? 1 : 0);
							// (What comes down a wall is drawn as the texels above the edge, mirrored: not with the turf or the snow that
							// hangs from the top of that ground's tile.)
							hung = aside && e == 0 ? 2 * t.y + 1 : 0;
						}
					}
				}
			}
		}
		// Another ground over an ore hides it; an ore's own texels are the stone's, its metal comes over them.
		ore = pick == tile && !cap ? ore : 0;
		if (ore_kind(pick / 3) != 0) {
			pick = STONE * 3 + pick % 3;
		}
		// A laid pattern (wear) keeps its tiles as drawn; the face's texel unwrapped (`face`)
		// lays its marks of wear.
		int wear = ((material_bits[pick / 3] >> WEAR_SHIFT) & 3) | ((material_bits[pick / 3] >> WEAR_HIGH) & 4);
		ivec2 tm = ivec2(mod(face, TEXELS));
		int marks = cap ? 0 : (material_bits[pick / 3] >> MARKS_SHIFT) & 31;
		if (top && marks == MARKS_BED) {
			// A bed's furrows run on from tile to tile, a stretch of one now and then a texel off its line.
			vec2 f = vec2(0.0, floor(face.y / FURROW));
			f.x = floor((face.x + f.y * 7.0) / FURROW_BEND);
			float bend = hash12(f + 211.0);
			face.y += bend < 0.09 ? 1.0 : (bend > 0.91 ? -1.0 : 0.0);
			tm.y = int(mod(face.y, TEXELS));
			tm.x = hash12(floor(world_pos.xz) + 71.0) < 0.5 ? int(TEXELS) - 1 - tm.x : tm.x;
		} else if (top && wear == 0) {
			tm = tile_mirror(tm, floor(world_pos.xz));
		}
		// The cut of a tree's trunk (its end grain, TrunkMesher: vertex alpha under 1) is
		// laid by UV, cells from its middle at 1 (the middle of the tile, two cells across),
		// so the rings centre on the stump; a cut wider than the tile goes on in it
		// mirrored at its edge.
		if (top && tile % 3 == 0 && !built && COLOR.a < 0.9 && (material_bits[tile / 3] & TRUNK) != 0) {
			ivec2 o = ivec2(mod(floor(UV * CELL_TEXELS), 2.0 * TEXELS));
			tm = min(o, ivec2(int(2.0 * TEXELS) - 1) - o);
		}
		if (slanted) {
			// A slope covers more or fewer screen rows than a flat top: take texels
			// where they show on screen, one texel per pixel, in the view the camera
			// rests at, so they hold still on the slope while it turns; along the
			// world's sides (rest_ground), so a turned camera sees the planks of a slope
			// run as those of the tops beside it.
			face = floor(rest_ground(world_pos) * TEXELS);
			tm = ivec2(mod(face, TEXELS));
			// A built slope (a roof's pitch, a ramp of bricks or stone) and an upright
			// slanted wall are drawn in their own plane instead: their courses run along
			// the slope, as a roof's tiles lie on it (plane_uv).
			vec3 sn = normalize(world_normal);
			if (built || abs(sn.y) < 0.1) {
				face = plane_uv(world_pos + vec3(1.0 / (32.0 * TEXELS)), sn);
				tm = ivec2(mod(face, TEXELS));
			}
		}
		// A cap of the cut shows the inside of the cells it cuts: soil, not turf.
		if (top && pick == GRASS * 3 && (cap || bare_ground(gp.xz) > 0.5)) {
			pick = DIRT * 3;
			marks = cap ? 0 : (material_bits[DIRT] >> MARKS_SHIFT) & 31;
		}
		// Natural ground: layers on its walls, marks on walls and tops.
		bool wall = pick % 3 == 1 && !top;
		marks = wall && marks == MARKS_BED ? MARKS_SOIL : marks;
		// What lies over the ground's own texel (ground_marks, ore_over), looked up before it: a colour or a factor.
		vec4 over = vec4(1.0, 1.0, 1.0, 0.0);
		bool strewn = marks != 0 && (wall || (top && pick % 3 == 0));
		if (strewn || ore != 0) {
			// The place they lie by, in texels: on the face of a wall, on a top on the level under it (a slope's patterns go by
			// its bands), a bed's with its furrows.
			vec2 w = !top || marks == MARKS_BED ? face + 0.5 : (slanted ? world_pos.xz + 1.0 / (32.0 * TEXELS) : tp.xz) * TEXELS;
			if (strewn) {
				over = ground_marks(marks, wall, w, world_pos, world_normal);
			}
			if (ore != 0 && pick % 3 != 2) {
				over = ore_over(over, ore, !top, w, ore_deep, world_pos.xz);
			}
		}
		if (strewn && wall) {
			vec3 layer = wall_layer(marks, tp, face, tm);
			over.rgb *= over.a > 0.5 ? vec3(1.0) : layer;
		}
		tm.y = (tm.y - hung) & (int(TEXELS) - 1);
		vec3 texel_col = tile_texel(pick, tm);
		tex_lum = dot(texel_col, vec3(1.0 / 3.0));
		// (Also for hoarfrost on bare ground: it whitens the texels lighter than the one behind, a bed's ridges.)
		if (relief_deep(pick / 3) > 0.0 || (hoarfrost > 0.0 && top && pick % 3 == 0)) {
			tex_up = dot(tile_texel(pick, ivec2(tm.x, (tm.y + int(TEXELS) - 1) % int(TEXELS))), vec3(1.0 / 3.0));
		}
		if ((material_bits[pick / 3] & MOLTEN) != 0 && !cap) {
			// (In place of its texture and all that lies on other ground.)
			col = (cracked ? vec3(1.0) : COLOR.rgg) * molten_color(floor(across * TEXELS) / TEXELS, game_time, !top);
		} else {
			// (Nothing over the turf hanging down a wall.)
			if (wall && (marks == MARKS_TURF || marks == MARKS_MOSS) && texel_col.g >= texel_col.r) {
				over = vec4(1.0, 1.0, 1.0, 0.0);
			}
			bool own_color = over.a > 0.5;
			bool metal = over.a > ORE_METAL - 0.5;
			texel_col = own_color ? over.rgb : texel_col * over.rgb;
			col = (cracked ? vec3(1.0) : (bark ? COLOR.rgb : COLOR.rgg)) * texel_col;
			if (built && (material_bits[pick / 3] & TRUNK) != 0) {
				// Each log its own tone: a round of rings, a stretch of bark two cells wide.
				col *= mix(0.89, 1.06, hash12(floor(vec2(face.x, top ? face.y : 0.0) / TEXELS) + floor(top ? world_pos.y : dot(world_pos.xz, abs(world_normal.xz))) * 7.3 + 5.0));
			}
			if ((wear != 0 || cracked) && !cap) {
				// A built block's wear, 0 new .. 1 fully worn (ChunkMesher.wear_alpha), and the age its marks
				// of wear are drawn at (wear_mark): a crack's steps wear it more; a road laid into the
				// ground (not built) keeps no day and the age of a third worn.
				float worn = built ? clamp((1.0 - COLOR.a) * 2.0, 0.0, 1.0) : 1.0 / 3.0;
				float age = max(worn * 1.5 - 0.5, cracked ? 0.55 + 0.15 * float(crack_level(COLOR.g)) : -1.0);
				// The face's plane: its normal's axis and how far along it, so each face of a
				// house has marks of its own and they run on across its cells.
				vec3 an = abs(world_normal);
				float plane = an.y > 0.5 ? floor(world_pos.y / CELL + 0.5) : floor(dot(world_pos, sign(world_normal) * step(0.5, an)) / CELL + 0.5);
				float salt = plane * 1.37 + dot(sign(world_normal), vec3(3.1, 5.3, 7.7));
				float deep = max(relief_deep(pick / 3), 0.3);
				bool joint = tex_lum < deep;
				bool under = !joint && dot(tile_texel(pick, ivec2(tm.x, (tm.y + int(TEXELS) - 1) % int(TEXELS))), vec3(1.0 / 3.0)) < deep;
				col *= wear_mark(wear != 0 ? wear : WEAR_STONE, face, salt, !top, joint, under, age);
				// An old block is weathered: greyer and a shade darker.
				float weathered = built ? max(worn, cracked ? 1.0 : 0.0) : 0.0;
				col = mix(col, vec3(dot(col, vec3(1.0 / 3.0))), 0.22 * weathered) * (1.0 - 0.07 * weathered);
				// A cracked block's cracks; now and then a cell's face of a laid pattern has a crack of
				// building decay's too (fewer in wood), more of them as it wears.
				float split = hash13(floor(world_pos / CELL - world_normal * 0.1) + world_normal * 5.3 + 19.0);
				if (cracked || wear != WEAR_METAL && split < (wear == WEAR_WOOD ? 0.03 : 0.06) * (built ? worn : 1.0)) {
					cracks = crack_mark(t, world_pos, world_normal, cracked ? crack_level(COLOR.g) : 1);
					col *= cracked ? 1.0 : mix(cracks, 1.0, 0.3);
				}
			}
			// The biome's colour of the ground (see biome_tint); the sides of turf are mostly
			// the soil under it and keep their colour, and so does a stone lying on turf.
			bool turf = pick == GRASS * 3;
			if ((pick % 3 == 0 || pick / 3 != GRASS) && !(turf && own_color) && !metal) {
				col *= biome_tint(pick / 3, gp.xz);
			}
			if (turf) {
				if (!own_color) {
					col = wither(col * grass_tint * grass_variation(gp.xz));
				}
			} else if (top && pick % 3 == 0 && !cap && !metal) {
				col *= ground_variety(pick / 3, gp.xz, wt);
			}
			// (No moss grows on an ore.)
			pick = over.a < -0.5 || over.a > 1.5 ? tile : pick;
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
				min((number.x - 1.0) / WEAR_STEPS, 1.0), !roofed(world_pos.xz, ceil(world_pos.y / CELL - 0.01) * CELL));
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
	vec2 nh = world_normal.xz;
	bool square = abs(nh.x) > 0.9 || abs(nh.y) > 0.9;
	vec2 east = square ? (abs(nh.y) > 0.9 ? vec2(1.0, 0.0) : vec2(0.0, 1.0)) : vec2(nh.y, -nh.x);
	// The edges' lines as a multiplier and an addend of the colour, and the same for snow
	// over the face (applied with it below).
	vec3 em = vec3(1.0);
	vec3 ea = vec3(0.0);
	vec3 sm = vec3(1.0);
	vec3 sa = vec3(0.0);
	int line = 0;
	for (int e = 0; e < 4; e++) {
		int code = (edges >> (2 * e)) & 3;
		if (top && (code == 1 || code == 2)) {
			code = dot(edge_out(e), light_side) > 0.1 ? 1 : 2;
		} else if (!top && code == 2 && e >= 2) {
			vec2 side = e == 3 ? east : -east;
			vec2 beyond = square ? side : normalize(nh + side);
			code = dot(beyond, view_up) > -0.05 ? (dot(beyond, light_side) > 0.1 ? 1 : 2) : 0;
		}
		line = max(line, edge_line(code, edge_distance(t, e), top));
	}
	int under = -1;
	if ((flag & 8) != 0) {
		// Texel distance to the diagonal across corner k (see MeshFaces.corner_curve),
		// counted on the face, positive away from the corner.
		int k = (flag >> 4) & 3;
		int code = (flag >> 7) & 3;
		if (code == 3) {
			under = k;
		} else {
			// Flag 512: straight whatever the material (a diagonal going on, see
			// MeshFaces.DIAG_STRAIGHT).
			int dd = corner_distance(t, k, (flag & 512) != 0 ? 0 : corner_shapes[tile / 3]);
			dd = (flag & 64) != 0 ? -dd : dd;
			if (top && code != 0) {
				vec2 across = corner_out(k) * ((flag & 64) != 0 ? -1.0 : 1.0);
				code = dot(across, light_side) > 0.1 ? 1 : 2;
			}
			line = max(line, edge_line(code, dd, top));
		}
	}
	edge_tone(line, top, em, ea, sm, sa);
	// The contact shadow, by the code the face carries in its colour's blue (MeshFaces.shaded).
	float ao = 1.0;
	int walls = edges & (edges >> 1) & 0x55;
	int shade = tile == NONE || bark || cap ? 0 : int((built ? COLOR.b : 1.0 - COLOR.b) * 255.0 + 0.5) & 63;
	vec2 contact = vec2(1.0, NO_CREASE);
	if (walls != 0 || shade != 0 || under >= 0) {
		contact = contact_shadow(vec2(t) + 0.5, walls, shade, top, under);
	}
	// ...and round a trunk's bark, along a log's (WoodShade).
	if (by_wood) {
		float gap = max(wood_gap(wood, vec2(t) + 0.5), 0.0);
		contact = vec2(contact.x * contact_tone(vec4(gap)).x, min(contact.y, gap));
	}
	if (contact.x < 1.0) {
		ao = 1.0 - CONTACT_SKY * pow(clamp(1.0 - floor(contact.y) / CONTACT_REACH, 0.0, 1.0), 1.7);
		if (line == LINE_DARK) {
			// An outline goes on through it as dark as it is, not darker (near black), nor lighter than what is beside it.
			vec3 own = min(em, vec3(contact.x));
			ao = min(ao * contact.x / own.x, 1.0);
			em = own;
		} else {
			em *= contact.x;
			ea *= contact.x;
		}
	}
	col = col * em + ea;
	// Snow covers whole texels on upward faces and a fringe on top of walls, all year
	// on the high mountains (two levels to thicken above the snow line: on natural
	// ground only, a building up there wears snow only in winter). The wind
	// leaves a few spots bare, it melts away around fires, and none falls on the faces
	// of a cell under a roof, an overhang or a cave ceiling.
	// A slope's top may go down into the cell below its own (a deep corner): that is
	// still its own open surface, not ground under it.
	// Ground in a cut corner of a wall lies in the wall's column, under it on the roof
	// map, but open to the sky like the column beyond the corner (open_probe).
	vec3 probe = top ? open_probe(world_pos, world_normal, flag, true) : world_pos;
	bool roof = roofed(probe.xz, probe.y);
	float peak = built ? 0.0 : clamp((world_pos.y - snow_line) / (2.0 * CELL), 0.0, 1.0);
	if (peak > 0.0) {
		// None in a hot land, thinning out towards it (Chunk.frost).
		peak *= land_of(floor(world_pos.xz / CELL)).g;
	}
	// No snow on the top of a trunk inside its crown (a dark cap, see TrunkMesher).
	bool crowned = cap && (material_bits[tile / 3] & TRUNK) != 0;
	// Nor on a material that shines by itself (lava, crystals: Mat.GLOW_SHIFT), nor round
	// it, thinning out over a few cells with a dithered edge (b of the biome map,
	// RoofMap.HOT_REACH): a crater's lava above the snow line lies bare in a bare rim.
	// Looked up only where snow or hoarfrost could lie at all.
	bool hot = tile != NONE && ((material_bits[tile / 3] >> GLOW_SHIFT) & 15) != 0;
	if (!hot && (peak > 0.0 || snow_amount > 0.0 || hoarfrost > 0.0)) {
		float hot_near = land_of(floor(world_pos.xz / CELL)).b;
		hot = hot_near > 0.0 && hash12(floor(tp.xz * TEXELS) + 83.0) * 0.9 + 0.05 < hot_near;
	}
	// Snow stops at the edge of a roof in a dithered rim (roof_rim), not along the
	// straight line between its columns.
	bool snow_roof = roof;
	if (!roof && top && (snow_amount > 0.0 || peak > 0.0)) {
		snow_roof = roof_rim(probe.xz, probe.y, hash12(floor(probe.xz * TEXELS) + 67.0));
	}
	// The roof over a fire burning under it (roof_fire) shows small bare spots where its
	// warmth comes through (roof_thaw), the snow and the hoarfrost gone, instead of the
	// circle a fire melts round it.
	float warm = warm_spot(world_pos, hash12(wt + 41.0));
	float melt = warm;
	bool thawed = false;
	if (built && top && (snow_amount > 0.0 || hoarfrost > 0.0)) {
		if (roof_fire(world_pos) > 0.0) {
			melt = 0.0;
			thawed = roof_thaw(world_pos, normalize(world_normal));
		}
	}
	// The season's snow lies in patches that grow with the cover (snow_cover).
	float snow_here = snow_roof || crowned || hot ? 0.0 : max(snow_cover(gp.xz, snow_amount), peak) * (1.0 - melt);
	vec3 texel = floor(tp * TEXELS - world_normal * 0.5);
	if (slanted) {
		// On a slope the specks go by the texels of its patterns (gp) and its level.
		texel = vec3(wt.x, floor(world_pos.y / CELL + 0.002), wt.y);
	}
	float h = hash12(texel.xz + texel.y * 17.0);
	// Moss on the tops of stone in damp patches, not by a fire nor where it was
	// picked (see Grass.stone_moss); a picked top keeps a ragged edge of it, 0..2
	// texels, along the tops beside that were not picked, so a picked patch is not cut
	// out in squares.
	if (cracked) {
		col *= cracks;
	}
	bool moss = built || COLOR.a > 0.97;
	if (!moss && top && tile == 3 * 3) {
		int around = int(COLOR.a * 16.0 + 0.5);
		ivec2 lt = ivec2(mod(wt, CELL_TEXELS));
		for (int e = 0; e < 4; e++) {
			float along = e < 2 ? wt.x : wt.y;
			float reach = floor(hash12(vec2(along, float(e) + 23.0)) * 1.6) + floor(hash12(vec2(floor(along / 2.0), float(e) + 29.0)) * 2.4);
			moss = moss || ((around >> e) & 1) == 0 && float(edge_distance(lt, e)) < reach;
		}
	}
	if (top && pick == 3 * 3 && !cap && moss && warm < 0.5 && ground_patch(gp.xz + 7.0, 21.0) > 0.66 + (h - 0.5) * 0.1) {
		col = mix(col, vec3(0.3, 0.44, 0.2) * (0.88 + 0.24 * h), 0.9);
	}
	// Leaves fallen under the crowns as the trees lose them: single texels of brown,
	// rust and yellow, thicker in patches. The filtered map goes from 1 under a crown to
	// 0 a column away: with some noise on it the leaves thin out to a ragged edge round
	// the crown rather than fill the squares of the columns it covers. None lie under a
	// roof, an overhang or a cave ceiling: not on the floor of a house under a tree.
	if (top && !cap && !roof && tile != NONE && leaf_litter > 0.0) {
		float l = hash12(texel.xz + 41.0);
		float heap = ground_patch(gp.xz, 11.0);
		float cover = crown_cover((texel.xz + 0.5) / TEXELS);
		float edge = smoothstep(0.2, 0.7, cover + (hash12(texel.xz + 59.0) - 0.5) * 0.35 + (heap - 0.5) * 0.4);
		if (l < leaf_litter * (0.15 + 0.5 * heap) * edge) {
			float tone = fract(l * 37.1);
			vec3 leaf = tone < 0.4 ? vec3(0.62, 0.34, 0.13) : (tone < 0.75 ? vec3(0.74, 0.52, 0.16) : vec3(0.46, 0.3, 0.17));
			col = leaf * (0.9 + 0.2 * h);
		}
	}
	// Hoarfrost on a clear frosty morning (hoarfrost): a white rim along the open edges of tops
	// (the eaves of a roof, the top of a wall, a fence's rails) and the courses of roof tiles, the top texels of a wall under
	// the open sky and the tops of things of voxels; none under a roof, an overhang or by a fire. Snow lies over it.
	if (hoarfrost > 0.0 && !crowned && !hot && melt < 0.5 && !thawed && !is_drift(packed.x, UV)) {
		float hf = hash12(texel.xz * 1.37 + texel.y * 7.1 + 91.0);
		float frost = 0.0;
		if (roof && tile != NONE) {
			// Under a roof: none.
		} else if (tile == NONE) {
			// A thing of voxels stands in its own cell on the roof map: it is roofed by what is over that cell.
			frost = normalize(world_normal).y > 0.5 && !roofed(world_pos.xz, ceil(world_pos.y / CELL - 0.01) * CELL) ? 0.8 : 0.0;
		} else if (top) {
			int rim = 99;
			for (int e = 0; e < 4; e++) {
				int c = (edges >> (2 * e)) & 3;
				rim = c == 1 || c == 2 ? min(rim, edge_distance(t, e)) : rim;
			}
			frost = rim == 0 ? 1.25 : (rim == 1 ? 0.45 : 0.0);
			// On built tops with courses (roof tiles, paving) along the edge of each course.
			float deep_line = built && pick != NONE && pick % 3 == 0 ? relief_deep(pick / 3) : 0.0;
			frost = tex_up < deep_line && tex_lum >= deep_line ? max(frost, 0.6) : frost;
		} else if ((flag & 2) != 0) {
			frost = fract(world_pos.y / CELL) > 1.0 - 1.0 / CELL_TEXELS ? 1.1 : 0.0;
		}
		if (top && !built && !roof && pick % 3 == 0 && pick != GRASS * 3) {
			// Bare ground and the beds tilled on it: frost on the texels lighter than the one behind
			// (the crests of a bed's ridges, the lumps of the soil), a few specks between, the ground
			// paled toward a cold blue.
			frost = max(frost, tex_lum > tex_up + 0.08 ? 0.8 : 0.05);
			col = mix(col, vec3(dot(col, vec3(0.3, 0.55, 0.15))) * HOAR_TINT, hoarfrost * 0.25);
		}
		if (top && pick == GRASS * 3 && !roof) {
			// The turf under the frosted grass is drained of its green toward a pale cold blue.
			col = mix(col, vec3(dot(col, vec3(0.3, 0.55, 0.15))) * HOAR_TINT, hoarfrost * 0.385);
		}
		if (hf < hoarfrost * frost) {
			col = mix(col, HOAR_COLOR * (0.94 + 0.12 * hf), 0.85);
		}
	}
	float snow = 0.0;
	if (snow_here <= 0.0) {
		// No snow: skip the snow patterns.
	} else if (top) {
		float swept = step(ground_patch(gp.xz, 5.0) + (h - 0.5) * 0.05, 0.07);
		snow = thawed ? 0.0 : step(h, snow_here * 1.15 - 0.05) * (1.0 - swept);
	} else if ((flag & 2) != 0 && snow_here >= 0.3) {
		float fringe = snow_here * (0.24 + 0.24 * h);
		snow = step(1.0 - fringe, fract(world_pos.y / CELL));
		// The texel of the wall right under the fringe's ragged foot is the snow's soft
		// outline against it, as a cap of snow on a log is against the bark.
		float above = world_pos.y + CELL / CELL_TEXELS;
		float hu = hash12(texel.xz + (texel.y + 1.0) * 17.0);
		if (snow <= 0.0 && floor(above / CELL) == floor(world_pos.y / CELL)
				&& fract(above / CELL) > 1.0 - snow_here * (0.24 + 0.24 * hu)) {
			col = mix(col, snow_color(gp.xz, wt) * SNOW_OUTLINE, SNOW_FOOT);
		}
	}
	// What lies on the snow of open ground or shows through it: the wind's ripples, hollows, tips of grass.
	vec4 snow_mark = vec4(1.0, 1.0, 1.0, 0.0);
	if (snow > 0.0 && top && tile != NONE && !built && !cap) {
		snow_mark = ground_marks(MARKS_SNOWFALL, false, (slanted ? world_pos.xz + 1.0 / (32.0 * TEXELS) : tp.xz) * TEXELS, world_pos, world_normal);
		snow_mark.rgb *= snow_mark.a > 0.5 ? 1.0 : snow_ridges(wt);
	}
	glint = 0.0;
	snow_lit = snow_mark.a > 0.5 ? 0.0 : snow * snow_sun;
	if (snow_mark.a > 0.5) {
		col = snow_mark.rgb;
	} else if (snow > 0.0) {
		col = mix(col, snow_color(gp.xz, wt) * sm + sa, snow) * (snow_mark.g < 1.0 ? snow_shade(snow_mark.g, snow_sun) : snow_mark.rgb);
		float deep_line = top && pick != NONE && pick % 3 == 0 ? relief_deep(pick / 3) : 0.0;
		if (tex_lum < deep_line || tex_up < deep_line) {
			// Deep snow (a patch) fills a line in long gaps, single texels drop out too;
			// in pieces of four texels the line sags into the texel below it.
			// By the texel's level too: a slope's patterns (gp) repeat from level to level.
			vec2 rt = wt + texel.y * 37.0;
			float deep = ground_patch(gp.xz + texel.y * 2.3, 17.0);
			vec2 piece = floor(rt * 0.25);
			bool sag = hash12(piece + 83.0) < 0.14;
			bool line = tex_lum < deep_line ? !sag : sag;
			if (line && deep < 0.66 && hash12(rt + 71.0) > 0.08) {
				float tone = hash12(piece + 13.0);
				float k = mix(RELIEF_DARK, RELIEF_LIGHT, floor(fract(tone + deep * 1.7) * 3.0) / 2.0);
				vec3 shade = snow_shade(k, snow_sun * (0.5 + 0.5 * hash12(piece + 47.0)));
				shade *= mix(vec3(1.0), vec3(0.96, 0.98, 1.03), step(0.5, tone));
				col *= shade * snow + (1.0 - snow);
			}
		}
		// A few texels of snow on a top flare and fade as the camera moves or turns, each
		// along a way of its own; with the camera still they twinkle slowly. A few of the
		// brightest are small stars, their four arms lit half as much (snow_glint).
		if (top) {
			vec3 cam = vec3(CAMERA_POSITION_WORLD.xz, atan(view_up.x, view_up.y));
			glint = snow_glint(wt, cam) * snow;
			if (glint <= 0.0) {
				float arms = max(max(snow_glint(wt + vec2(1.0, 0.0), cam), snow_glint(wt - vec2(1.0, 0.0), cam)),
					max(snow_glint(wt + vec2(0.0, 1.0), cam), snow_glint(wt - vec2(0.0, 1.0), cam)));
				glint = (arms > 1.0 ? arms * GLINT_ARM : 0.0) * snow;
			}
			// Its colour (light() splits the light into it): mostly icy blue, some gold, some lilac.
			float hue = hash12(wt + 151.0);
			glint = glint <= 0.0 ? 0.0 : min(glint, 1.0) + 2.0 * (hue < 0.6 ? 0.0 : (hue < 0.8 ? 1.0 : 2.0));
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
	if (is_drift(packed.x, UV)) {
		// A snowdrift's relief is a soft shade baked into its vertex alpha, halved.
		// In clear sun its shaded side goes turquoise blue like the snow's other shades.
		// In clear sun its foot is shaded a little on its east and west sides, so white on
		// white the mound still shows its round edge (DRIFT_FOOT); toward the viewer and
		// behind it the mound runs smoothly into the snow.
		vec2 from_mid = UV - 4.0;
		float foot_r = length(from_mid) * 2.0 / max(drift_size(), 0.01);
		float side = smoothstep(0.55, 0.9, abs(from_mid.x) / max(length(from_mid), 0.001));
		float foot = bayer4(floor(world_pos.xz * TEXELS)) < (foot_r - 0.62) * 4.0 * side ? mix(1.0, DRIFT_FOOT, snow_sun) : 1.0;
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
	float wet = roof ? 0.0 : wetness * (1.0 - snow) * (1.0 - 0.7 * warm);
	col *= 1.0 - 0.3 * wet;
	// Footprints darken the ground itself and wood chips lie on it (Tracks), so the light
	// and the fog fall on them as on the ground round them.
	if (top && !cap) {
		col = ground_print(col, world_pos);
	}
	// Puddles after rain on level open ground, not on sand, not by a fire: in patches
	// and in the low cells, shrinking from their edges as they dry, a damp rim round
	// them, and rings of drops on them while it rains.
	if (puddles.x > 0.0 && top && !cap && !roof && !slanted && world_normal.y > 0.95 && tile != NONE
			&& (material_bits[tile / 3] & DRAINS) == 0 && snow <= 0.0 && warm < 0.5) {
		vec2 at = world_pos.xz * 2.2;
		float n = ground_patch(at, 17.0) + (h - 0.5) * 0.02;
		float here = ground_top(world_pos.xz, vec2(0.0));
		float around = (ground_top(world_pos.xz, vec2(1.0, 0.0)) + ground_top(world_pos.xz, vec2(-1.0, 0.0))
			+ ground_top(world_pos.xz, vec2(0.0, 1.0)) + ground_top(world_pos.xz, vec2(0.0, -1.0))) * 0.25;
		n += clamp((around - here) / CELL, 0.0, 1.0) * 0.1;
		float edge = 1.0 - 0.24 * sqrt(puddles.x);
		// On a frosty night a crust of ice creeps in from the shallow rims (puddles.z:
		// how far it has grown, Sky.puddle_ice) and melts back to them in the morning.
		bool ice = n - edge < puddles.z * PUDDLE_ICE_REACH;
		if (n > edge && ice) {
			// Thin ice: a pale milky blue over the dark water, white rime along its
			// shallow edge and at the front where it meets open water, fine cracks
			// and a few white air bubbles frozen in.
			vec3 sky = vec3(0.42, 0.5, 0.6) * (0.96 + 0.08 * h);
			col = mix(mix(col * 0.6, sky, 0.55), vec3(0.62, 0.72, 0.8) * (0.97 + 0.06 * h), 0.4);
			float crack = abs(ground_patch(at * 1.6, 29.0) - 0.5);
			float frost = ground_patch(at * 3.1, 43.0);
			if (n < edge + 0.014 || n - edge > puddles.z * PUDDLE_ICE_REACH - 0.008 || h > 0.985) {
				col = mix(col, vec3(0.9, 0.94, 0.97), 0.7);
			} else if (crack < 0.022) {
				col = mix(col, vec3(0.9, 0.94, 0.97), 0.6);
			} else if (frost > 0.6) {
				col = mix(col, vec3(0.8, 0.86, 0.91), 0.4);
			}
		} else if (n > edge) {
			// Still water shows the sky: a light cool grey over the darkened ground.
			vec3 sky = vec3(0.42, 0.5, 0.6) * (0.96 + 0.08 * h);
			col = mix(col * 0.6, sky, 0.55);
			if (n < edge + 0.01) {
				// A darker line where the water meets the ground.
				col *= 0.8;
			}
			float drop = hash13(vec3(wt, floor(game_time * 5.0 + h * 7.0)));
			if (drop > 1.0 - 0.05 * puddles.y) {
				col += vec3(0.16, 0.18, 0.2);
			}
		} else if (n > edge - 0.03) {
			col *= 0.78;
		}
	}
	vec4 veiled = veil(world_pos, depth_fade(world_pos.y));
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
		float glow = float((material_bits[tile / 3] >> GLOW_SHIFT) & 15) / 15.0;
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
	if (fill) {
		vec2 st = floor(grid_plane(world_pos) * TEXELS);
		float share = 1.0 - (section_rim(world_pos, world_normal, st) + 0.5) / (SECTION_RIM + 0.5);
		ALBEDO = vec3(0.0);
		float fade = section_fade(st, FRAGCOORD.xy, VIEWPORT_SIZE);
		EMISSION = bayer4(st) < share ? col * SECTION_RIM_BRIGHT * fade : section_stone(st, fade);
		clouds = 0.0;
	}
	// The always-on screen: natural ground all one, so its levels and patches of soil draw no lines; a block built by
	// its material, a thing of voxels by how light its voxel is (its parts: wood, cloth, metal), each face of them by
	// its way (aod_flat_look).
	if (aod_flat > 0.0) {
		ALBEDO = vec3(0.0);
		bool wild = tile != NONE && !built;
		float id = tile == NONE ? 100.0 + floor(dot(col, vec3(0.299, 0.587, 0.114)) * 3.0) : (wild ? 0.0 : float(tile / 3));
		EMISSION = aod_flat_look(id, wild ? vec3(0.0, 1.0, 0.0) : world_normal);
		if (aod_flat > 1.5) {
			float up = abs(world_normal.y);
			float tone = tile == NONE ? 0.35 + 0.3 * floor(dot(col, vec3(0.299, 0.587, 0.114)) * 3.0) : (up > 0.7 ? 1.0 : 0.62);
			ALBEDO = vec3(tone, 0.0, 0.0);
			EMISSION = lcd_look(tile == NONE ? 100.0 : (wild ? (up > 0.7 ? lcd_ground(world_pos.y) : 2999.0) + 1000.0 * float(tile / 3) : id), up > 0.7 ? vec3(0.0, 1.0, 0.0) : world_normal);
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

void light() {
	// A light without colour (Sky.ever_light: no energy, always there on Compatibility) gives nothing: skipped as if
	// it were not there (light() may not return early).
	if (LIGHT_IS_DIRECTIONAL || dot(LIGHT_COLOR, LIGHT_COLOR) > 0.0) {
		// A torch or a fire lights the faces turned to where it stands in the world, not
		// to its sheared place (see unshear_dir): the foot of a wall beside it too.
		vec3 to_light = LIGHT_IS_DIRECTIONAL ? LIGHT
			: normalize((VIEW_MATRIX * vec4(unshear_dir((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz), 0.0)).xyz);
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
		vec3 lit = toon_light(n, to_light, LIGHT_COLOR, sun_att, SPECULAR_AMOUNT, LIGHT_IS_DIRECTIONAL, clouds, light_texel(light_xz),
			light_stretch(INV_VIEW_MATRIX, LIGHT));
		// Nor what a block stands between it and the light.
		if (!LIGHT_IS_DIRECTIONAL && lit != vec3(0.0) && light_hidden(shear(world_pos),
				normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz), world_pos, world_normal)) {
			lit = vec3(0.0);
		}
		// A snowdrift's side turned from a torch or a fire in shade, the side toward it
		// lit a little more (drift_lean; the user 2026-12-04).
		if (!LIGHT_IS_DIRECTIONAL && drift_lean.y > 0.5 && drift_lean.y < 1.5 && lit != vec3(0.0)) {
			vec2 way = (INV_VIEW_MATRIX * vec4(to_light, 0.0)).xz;
			float toward = dot(drift_lean.xz, way / max(length(way), 0.001));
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
