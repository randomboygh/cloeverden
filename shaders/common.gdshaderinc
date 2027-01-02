// Shared by every 3D shader of the world.
//
// Oblique 3/4 view: the camera looks straight down, and each vertex is moved north by
// its height (z -= y). On screen a cell's top and its south wall are then both exactly
// 8x8 pixels, like a classic 2D 3/4 tile, while depth, shadows and lights still work
// on real 3D geometry. A turned or tilted camera moves it up the image instead, by
// view_slope, and stretches the tops along it (shear, PixelView.set_view). Shaders keep the unsheared position in `world_pos` for the
// cutaway, snow and texel maths. Godot renders shadow maps with the same vertex
// function, so casters and receivers are sheared alike.

// Colours under either renderer (2026-11-13). GL Compatibility (web, PC) takes every colour
// a shader gives (ALBEDO, EMISSION) as sRGB and makes it linear (Godot's srgb_to_linear,
// this polynomial), and reads source_color textures and uniforms as they are; the Mobile
// renderer (Vulkan, the Android app: the Adreno 840's GL driver crashed building our
// shaders) takes them as linear and makes the source_color ones linear when read. So the
// colours are written once, as Compatibility sees them: a source_color hint is SRGB (or
// SRGB_HINT after other hints), and on Mobile it is dropped and fragment() ends with
// COMPAT_ALBEDO (COMPAT_COLORS where it sets EMISSION) to make them linear the same way.
// Left different: blend_mix mixes in linear light on Mobile (sun_rays, blend_add, skips
// COMPAT_ALBEDO, which comes closer there). A blend_mul shader ends with COMPAT_MUL: Mobile
// keeps the picture at half its brightness (a luminance multiplier, room for light over 1)
// and halves what a shader gives with it, which a multiply then took as a factor, so every
// fire shadow was at least half dark there (2026-11-14).
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define SRGB : source_color
#define SRGB_HINT , source_color
#define COMPAT_ALBEDO
#define COMPAT_COLORS
#define COMPAT_MUL
#else
#define SRGB
#define SRGB_HINT
#define COMPAT_ALBEDO ALBEDO = ALBEDO * (ALBEDO * (ALBEDO * 0.305306011 + 0.682171111) + 0.012522878);
#define COMPAT_COLORS COMPAT_ALBEDO EMISSION = EMISSION * (EMISSION * (EMISSION * 0.305306011 + 0.682171111) + 0.012522878);
#define COMPAT_MUL COMPAT_ALBEDO ALBEDO *= 2.0;
#endif
// The sun's (or the moon's) light with a shadow: Compatibility draws it in a pass of its
// own and adds it to the picture in sRGB, brighter than the sum in linear light; the look
// is made for that. A light() passes the sun's light through compat_sun, which gives what
// ends as bright over the ambient light where it is added in the base pass, in linear
// light: always on Mobile, and in Compatibility while the sun casts no shadow («Качество
// теней» «выкл», which drew the day a quarter darker before). Sky sets both globals: the
// ambient light in linear, and 1 while the sun casts a shadow. Other light added in the
// base pass (torches) is left out.
global uniform vec3 ambient_light;
global uniform float sun_shadowed;

vec3 compat_sun(vec3 lit, vec3 albedo) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	if (sun_shadowed > 0.5) {
		return lit;
	}
#endif
	vec3 a = albedo * ambient_light;
	vec3 s = albedo * lit;
	vec3 sum = min(max(1.055 * pow(a, vec3(0.416666667)) - 0.055, vec3(0.0))
		+ max(1.055 * pow(s, vec3(0.416666667)) - 0.055, vec3(0.0)), vec3(1.0));
	vec3 t = sum * (sum * (sum * 0.305306011 + 0.682171111) + 0.012522878);
	return mix(lit, max(t - a, vec3(0.0)) / max(albedo, vec3(1e-4)), step(vec3(1e-4), albedo));
}

// Under the water (DiveView): x how far the picture is there, 0..1, y the height of the surface.
global uniform vec2 dive;

// The cut of the levels the player picked by hand to look at those below (the level
// buttons); 1000 for none. Under a roof the view opens in layers instead (layer_view).
global uniform float cut_height;
// The build mode's cut of the floors (ChunkStreamer.build_cut): what is built above it is
// left out, natural ground, plants and creatures stay; 1000 for none.
global uniform float build_cut;
// How much darker each level under the sea's surface gets (see sea_bright): x a level
// (the test setting «Затемнение за уровень», 12 %); y, z, w unused.
global uniform vec4 depth_steps;
// The height of the sea's surface: the top of its highest water cells.
global uniform float sea_top;
// The view in layers (see ChunkStreamer.update_cut):
// x 1 while it is on (under a roof, in a ravine, behind a hill), yzw the cell of the
// player's feet in whole cells.
global uniform vec4 layer_view;
// How the layers fade: x how many slices in front of the player count as the first,
// y over how many slices after them the rest fades out; z, w the same for the levels
// over the player's head.
global uniform vec4 layer_fade;
// How much of a first layer is drawn, 0..1 (the rest is dithered away).
global uniform float layer_density;
// The level, from the player's feet, the quarter that thins out starts at (0 the feet,
// 1 the waist, 2 the head, negative below the feet); the levels over it count from it.
global uniform float layer_line;
// How many slices behind the player thin out too (the cut moved back, CaveLayers.BACKS).
global uniform float layer_back;
global uniform float snow_amount;
// Height (world units) above which snow lies all year: the tops of high mountains (see
// WorldData.SNOW_LINE and peak_snow).
global uniform float snow_line;

// How big the snowdrifts are (drifts.gd): full in deep snow, sinking and shrinking to nothing as
// the snow cover thins, so they melt away in spring instead of vanishing at once.
float drift_size() {
	return clamp((snow_amount - 0.3) / 0.5, 0.0, 1.0);
}
// How much clear sun there is, 0 at night or under an overcast sky .. 1 on a clear day
// (Sky._update_light): snow in it is lighter and its shades softer, as a sunny snow field
// throws its light back into its own hollows and shadows.
global uniform float snow_sun;
// What of a lamp's or a fire's light shows on what lies under the open sky (Sky.lamp_open): all of it from dusk on, little
// by day, however bright it burns in the dark room its light comes out of (see lamp_seen).
global uniform float lamp_open;
// How thick the morning's hoarfrost is, 0 none .. 1 a white morning after a clear frosty night,
// gone by late morning (Sky.hoarfrost_target): a white rim on the tips of grass, the rims of
// leaves, the tops of fences and the edges of roofs, never under a roof nor by a fire.
global uniform float hoarfrost;
// The colour of hoarfrost, a cold white.
const vec3 HOAR_COLOR = vec3(0.8, 0.86, 0.93);
// The cold pale blue the frosted turf's colour, drained to grey, is tinted to.
const vec3 HOAR_TINT = vec3(0.9, 0.98, 1.12);
// The air trembling over hot sand and the sea at a clear noon (AirEffects), 0..1: see
// heat_wobble.
global uniform float heat_ground;
global uniform float wetness;
global uniform vec3 foliage_tint;
global uniform vec3 grass_tint;
// How withered the grass is by the season, 0 green .. 1 pale straw (Sky.wither_target).
global uniform float grass_wither;
global uniform vec2 wind;
// The shaders' clock in seconds (PixelView.tick_time), in place of TIME: Godot redraws a light's
// cube shadow every frame while any caster's shader reads TIME, so the world's shaders read this,
// and the real shadows of fires and torches are kept between refreshes (ShadowRefresh).
global uniform float game_time;
// The surf's waves (Sky.update_surf, surf_wave): x their clock, in waves since the game
// began (it goes faster the rougher the sea), y how rough the sea is, 0 calm .. 1 a storm
// (from the weather's wind, without its gusts, slowly).
global uniform vec2 surf_sea;
global uniform float wave_rough;
global uniform vec2 cloud_offset;
global uniform float cloud_cover;
// How far a cloud's shadow moves across the land for each unit of height: along the
// light, so it slants down a wall (see Sky._aim_sun).
global uniform vec2 cloud_slant;
global uniform vec3 player_pos;
// 1 in leaf, falls to a few leaves in winter.
global uniform float leaf_amount;
// How many fallen leaves lie under the crowns, 0..1 (see sky.gd).
global uniform float leaf_litter;
#include "res://shaders/noise.gdshaderinc"
// One texel per column: r = the level of the highest cell that keeps the weather off,
// plus one, over 255; g = the kind of leaves that fall there in autumn (see roof_map.gd).
global uniform sampler2D roof_map : filter_nearest;
// (Every sampler here takes a texture unit in each shader including this, see
// MAX_SAMPLERS in tools/lint.py. So the samplers only a few shaders read live in
// includes of their own, each included after this one: ground.gdshaderinc (heat_map,
// biome_map, print_map), lamp_shadows.gdshaderinc (light_blocks) and
// layers.gdshaderinc (solid_map).)
// The mean height of the ground over LOW by LOW columns, a texel each (r = the tops'
// mean plus one, over 255), read by low_land: where the fog lies low (see
// RoofMap.LOW, fog_at).
global uniform sampler2D ground_low : filter_nearest;
// The world has no edge: the heat and roof maps repeat every wrap_size world units, a power
// of two. They are read by their texels, never with texture(), as the noise is (noise.gdshaderinc).
global uniform vec2 wrap_size;
// What the ghost of the levels over the cut fades into, see depth_fade.
global uniform vec3 depth_haze;
// Fog lying on the ground (see Sky._update_fog): how thick it is (0 none), how deep
// above the ground in the low places, its colour, how far its banks have drifted with
// the wind, and the height of the sea's surface (the lowest land).
global uniform float fog;
global uniform float fog_depth;
global uniform vec3 fog_color;
global uniform vec2 fog_drift;
global uniform float fog_sea;
// The sea of fog in the low land, seen from a height: x how high its top lies, y how much of it there is (0 none).
global uniform vec2 fog_fill;
// Puddles after rain: x how much water stands (0 dry .. 1 after a long rain), y how
// hard it rains on them now, z how far a frosty night's ice has grown over them (0 none
// .. 1 frozen through, Sky.puddle_ice).
global uniform vec3 puddles;
// How deep into a puddle (in its patch noise past the edge) the ice reaches at z = 1:
// past the deepest middle.
const float PUDDLE_ICE_REACH = 0.3;

// Texels per world unit, and per cell (a cell is half a unit, see WorldData.CELL).
// Texture tiles are 16x16 and span two cells.
const float TEXELS = 16.0;
const float CELL = 0.5;
const float CELL_TEXELS = 8.0;
// The terrain atlas (PixelTextures.build_atlas): ATLAS_COLUMNS by ATLAS_ROWS tiles of
// TEXELS px, three per material (top, sides, underside), tile m * 3 + kind; under them ATLAS_MARKS
// rows of the marks of natural ground (ground_marks in world.gdshader).
const int ATLAS_COLUMNS = 16;
const int ATLAS_ROWS = 12;
const int ATLAS_MARKS = 91;

// Where texel `t` of atlas tile `tile` is in the terrain atlas, as a UV.
vec2 atlas_uv(int tile, vec2 t) {
	vec2 origin = vec2(float(tile % ATLAS_COLUMNS), float(tile / ATLAS_COLUMNS)) * TEXELS;
	return (origin + t + 0.5) / (vec2(float(ATLAS_COLUMNS), float(ATLAS_ROWS + ATLAS_MARKS)) * TEXELS);
}
// The light round a torch or a fire falls off from its middle to the edge of its range
// as (1 - d) ^ LIGHT_FALLOFF (d the distance as a share of the range; a parabola's
// steepness, bright near the flame, long and faint far off), in LIGHT_STEPS steps of
// brightness dithered into each other on the picture's texels: a smooth gradient in
// whole pixels, no rings with edges of their own (the user's pick, 2026-12-04, over flat
// rings whose edges read hard however they were dithered).
const float LIGHT_FALLOFF = 1.7;
const float LIGHT_STEPS = 5.0;
// Below this cosine between a face and the way to a torch or a fire the light falls so
// flat that its light closes in on it (see toon_light).
const float LIGHT_GRAZE = 0.05;
// A torch's or a fire's light carries its range in the drawn world to the shaders in its
// specular, as range / LIGHT_RANGE_CODE (PixelView.RANGE_CODE, set_light_range): Godot hands
// light() twice the light's light_specular as SPECULAR_AMOUNT (see light_share).
const float LIGHT_RANGE_CODE = 32.0;
// The least a face gets of the sun or the moon: what level ground gets in a shadow.
const float SHADOW_FLOOR = 0.14;
// What of the sun a shadow lets through under a clear sky and under an overcast one (see toon_light).
const float SHADOW_DEEP = 0.2;
const float SHADOW_DEEP_OVERCAST = 0.45;
// The light of the sun or the moon goes over a face in bands, by the cosine between them: the edges of the bands,
// what each adds past its edge, and how much of the cosine it comes in over. A hard edge had all the flat ground
// brighten in one frame as the sun climbed past it, each morning and evening; over this width it takes minutes.
const vec4 SUN_EDGES = vec4(0.02, 0.2, 0.55, 0.9);
const vec4 SUN_BANDS = vec4(0.4, 0.3, 0.3, 0.12);
const float SUN_BLEND = 0.12;
// How much of the shadow map's soft rim an overcast sky dithers the shadow's edge over (see sun_reach).
const float SHADOW_SOFT = 0.9;

// The view (see PixelView.set_view): the way of the world (x, z) that is up on the
// image, how much the tops stretch along it and how long a wall of one unit is drawn.
// The default view looks north 45 degrees down: (0, -1), 1 and 1.
global uniform vec2 view_up;
global uniform float view_squash;
global uniform float view_slope;
// The view the camera rests at nearest the one shown (PixelView.set_view): view_up in
// xy, view_slope in z. What is laid by texels of the picture on the world (the tiles
// and patterns of slopes) goes by it, so while the camera turns or tilts between its
// steps the pattern stays on the ground instead of crawling over it.
global uniform vec3 rest_view;
// The world point the picture's pixel grid runs through (PixelView.grid_origin): the world's origin while the view
// rests, a point by the player while it turns or tilts. What snaps to the picture's pixels or counts its texels on
// the screen plane counts from it (grid_plane, light_texel): the plane turns about the world's origin, so counted
// from there every snap was a new fraction of a pixel each frame of a turn and the trees jumped to and fro.
global uniform vec3 grid_origin;
// The direction to the sun or the moon in view space as the default view lights it;
// the light itself is aimed so the shadows fall in place (PixelView.light_dir).
global uniform vec3 sun_view;
// The side of the sky the sun or the moon is on (x, z), one of eight, kept while it
// moves within its side (Sky.light_side): open edges of the cells toward it get a
// light rim, the others a dark outline.
global uniform vec2 light_side;
// Torches and fires reach this many times their range in the drawn world, the most the
// shear stretches a way (PixelView.light_range): the shaders ring them by the way in
// the world (light_stretch), so their light stays round them however the view tilts.
global uniform float light_reach;

// How far the corners of the ground's cells are drawn aside so that its outlines run smooth, and how much of it is drawn
// (GroundShift; the setting «Smooth shores and cliffs», 0 none). The array's last two layers are the biomes' tints
// (biome_tint_of in ground.gdshaderinc): the grass has no texture unit left for a map more.
global uniform sampler2DArray land_layers : filter_nearest;
global uniform float shift_strength;

// The move (cells) of the corner before column `c` at the height `y` (cells): that of the lower outline through it, a cell
// over the level its second texel tells that of the upper one; under the lowest ground round it none.
vec2 corner_way(ivec2 c, float y) {
	ivec2 at = c & ivec2(511);
	ivec3 texel = ivec3(at & ivec2(63), (at.y >> 6) * 8 + (at.x >> 6));
	vec4 d = floor(texelFetch(land_layers, texel, 0) * 255.0 + 0.5) - 128.0;
	if (d == vec4(0.0)) {
		return vec2(0.0);
	}
	vec2 level = floor(texelFetch(land_layers, texel + ivec3(0, 64, 0), 0).rg * 255.0 + 0.5);
	return mix(d.xy, d.zw, clamp(y - level.x, 0.0, 1.0)) * (clamp(y - level.y + 1.0, 0.0, 1.0) / 224.0);
}

// How far the ground at world point `p` is drawn from its place, and what stands there with it (GroundShift.way).
vec3 ground_way(vec3 p) {
	if (shift_strength <= 0.0) {
		return vec3(0.0);
	}
	vec3 q = p / CELL;
	vec2 a = floor(q.xz);
	vec2 f = q.xz - a;
	ivec2 c = ivec2(a);
	vec2 d = mix(mix(corner_way(c, q.y), corner_way(c + ivec2(1, 0), q.y), f.x),
		mix(corner_way(c + ivec2(0, 1), q.y), corner_way(c + 1, q.y), f.x), f.y);
	return vec3(d.x, 0.0, d.y) * (CELL * shift_strength);
}

// Where the world point p is drawn: moved up the image by its height (PixelView.shear). The tops are never stretched
// along it: PixelView.view_of gives a view_squash of 1 at any tilt.
vec3 shear(vec3 p) {
	vec2 s = p.xz + view_up * (view_slope * p.y);
	return vec3(s.x, p.y, s.y);
}

// The way from a drawn (sheared) point to another, d, as the way between the world
// points they were: shear undone. A light stands at its sheared place (PixelView.shear),
// so a light above the ground seems to stand behind a wall close in front of it; the
// faces the light reaches are found along the way undone.
vec3 unshear_dir(vec3 d) {
	vec2 s = d.xz - view_up * (view_slope * d.y);
	return vec3(s.x, d.y, s.y);
}

// Where world point p is on the image plane, in world units (x right, y down), so
// texels counted on it are pixels on the screen.
vec2 screen_plane(vec3 p) {
	vec2 s = shear(p).xz;
	return vec2(dot(s, vec2(-view_up.y, view_up.x)), -dot(s, view_up));
}

// As screen_plane, counted from the point the picture's pixel grid runs through (grid_origin): whole texels of it
// (in TEXELS) are the picture's pixels.
vec2 grid_plane(vec3 p) {
	return screen_plane(p - grid_origin);
}

// Where world point p is on the image plane of the view the camera rests at nearest
// (rest_view), as screen_plane: the same as it at rest, fixed to the world in between.
vec2 rest_plane(vec3 p) {
	vec2 up = rest_view.xy;
	vec2 s = p.xz + up * (rest_view.z * p.y);
	return vec2(dot(s, vec2(-up.y, up.x)), -dot(s, up));
}

// World point p carried down along the view the camera rests at nearest (rest_view) to
// the ground's plane, in world x and z: rest_plane turned back to the world's axes, so
// texels counted on it are pixels on the screen and lie along the world's sides, as on
// a flat top, whichever way the camera looks.
vec2 rest_ground(vec3 p) {
	return p.xz + rest_view.xy * (rest_view.z * p.y);
}

// A figure's card with its foot at `o` rolled by `quarters` of a turn, clockwise, about the middle of the body: a
// diver goes head first (Player.place_sprite). By quarters its texels stay whole.
vec3 roll_card(vec3 v, vec3 o, float quarters) {
	if (quarters < 0.5) {
		return v;
	}
	vec2 mid = o.xy + vec2(0.0, 9.0 / TEXELS);
	vec2 d = v.xy - mid;
	d = quarters > 2.5 ? vec2(-d.y, d.x) : (quarters > 1.5 ? -d : vec2(d.y, -d.x));
	return vec3(mid + d, v.z);
}

// An upright quad drawn at origin o turned to face the camera, which looks along -z
// in the default view.
vec3 face_view(vec3 p, vec3 o) {
	vec3 d = p - o;
	vec2 r = vec2(-view_up.y, view_up.x);
	return o + vec3(r.x * d.x - view_up.x * d.z, d.y, r.y * d.x - view_up.y * d.z);
}

// An upright quad at origin o made 1 / view_slope taller, so once the shear draws a
// unit of height view_slope tall it keeps its height in pixels at any tilt. Only for
// what is drawn: tests of where the point is (the cut, roofs, water) take it as it is.
vec3 stand_tall(vec3 p, vec3 o) {
	// The first-person view draws no shear (slope 0): the quad as it is.
	return vec3(p.x, o.y + (p.y - o.y) / (view_slope > 0.01 ? view_slope : 1.0), p.z);
}

// A random number 0..1 of a place on a plane. The third number of the usual three is the first again, so two do; the
// product is written out as it is so that every place keeps the number it had. It and noise_at are the most of a big
// shader's instructions, and a phone's browser builds a program over a millisecond longer for each place that asks for
// one: several are asked for by one line in a loop (docs/systems/rendering/pitfalls.md).
float hash12(vec2 p) {
	p = fract(p * 0.1031);
	p += dot(vec3(p, p.x), p.yxx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

// The «always on display» screen (HudFade): 1 while the world is drawn in flat colours, one per thing and way of a
// face, unlit and without texture, so that grade.gdshader finds the things' outlines between them (aod_line) and not
// the patterns of their textures. A shader under it ends with aod_flat_look's colour in EMISSION and no ALBEDO.
global uniform float aod_flat;

// The flat colour of thing `id` (any number that parts it from what is round it: a material, a tree's foot) on a face
// turned `n` (world): red and green from the id, in steps of a sixteenth so that two neighbours part clearly; blue by
// the way the face looks (up, down, the four sides), so a block's edges show where its faces meet.
vec3 aod_flat_look(float id, vec3 n) {
	vec3 a = abs(n);
	float way = a.y >= a.x && a.y >= a.z ? (n.y > 0.0 ? 0.0 : 1.0) : (a.x >= a.z ? (n.x > 0.0 ? 2.0 : 3.0) : (n.z > 0.0 ? 4.0 : 5.0));
	vec2 own = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		own = vec2(own.y, floor(hash12(vec2(id, k == 0 ? 1.7 : 5.3)) * 16.0) / 15.0);
	}
	return vec3(own, way / 5.0);
}

// The LCD looks (Crt.LCD, aod_flat 2, played and not only looked at): the light goes on, but on one flat tone a thing,
// in red alone (ALBEDO), and green and blue tell the things and their faces apart. lcd_ink.gdshader makes
// two colours of it: lines where the green or blue changes, dots by the red.
// The outline's colour of thing `id` on a face turned `n`, with `shone` (fog, embers: the EMISSION as it was) in red.
vec3 lcd_look(float id, vec3 n, vec3 shone) {
	vec3 a = abs(n);
	float way = a.y >= a.x && a.y >= a.z ? (n.y > 0.0 ? 0.0 : 1.0) : (a.x >= a.z ? (n.x > 0.0 ? 2.0 : 3.0) : (n.z > 0.0 ? 4.0 : 5.0));
	float k = id * 6.0 + way;
	// Green never reaches 1: that is the player's own (LCD_ME).
	return vec3(dot(shone, vec3(0.299, 0.587, 0.114)), floor(hash12(vec2(k, 1.7)) * 15.0) / 15.0,
		floor(hash12(vec2(k, 5.3)) * 16.0) / 15.0);
}

// The player's own figure: its light parts and its dark ones, seen in any light.
const vec3 LCD_ME = vec3(0.0, 1.0, 1.0);
const vec3 LCD_ME_DARK = vec3(0.0, 1.0, 0.6);

// The number of natural ground of material `m` at height `y`: each level its own, so a step of the land shows a line.
float lcd_ground(float y, float m) {
	return 3000.0 + floor(y / CELL + 0.01) + 1000.0 * m;
}

// How light a side turned `n` is drawn (0..1), as if the light always came from the picture's top left.
float lcd_side(vec3 n) {
	return clamp(dot(n, vec3(-0.549, 0.768, -0.329)), 0.0, 1.0);
}

// Share of its leaves a tree still has, by what it does over the year (the alpha of
// its leaf cards' colour, see Foliage): a bare one (0.8) drops them all once winter
// comes, one that keeps them (1) holds most of its dry leaves, evergreens (0.6) keep
// their needles, bushes (below 0.5) go bare like the bare ones, a dead tree (0.9) has none.
float leaves_left(float kind) {
	if (kind > 0.5 && kind < 0.7) {
		return 1.0;
	}
	// A dead tree (0.9) has none.
	if (kind > 0.85 && kind < 0.95) {
		return 0.0;
	}
	if (kind > 0.7 && kind < 0.9 || kind < 0.5) {
		// The last leaves go between 0.7 and the 0.55 of winter (sooner in a windy
		// autumn, see Clock.leaf_fall).
		return leaf_amount < 0.7 ? max(0.0, leaf_amount - 0.55) / 0.15 * 0.7 : leaf_amount;
	}
	return 0.35 + 0.65 * leaf_amount;
}

// Ordered 4x4 dither: the threshold (0..1) of texel `t`.
// Its rows (0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5), sixteenths, are the bits of x ^ y and of y, mixed.
float bayer4(vec2 t) {
	ivec2 i = ivec2(floor(t));
	i.x ^= i.y;
	return dot(vec4(i.xyxy & ivec4(1, 1, 2, 2)), vec4(0.5, 0.25, 0.0625, 0.03125)) + 0.03125;
}

// How bright the light of a torch or a fire is at `d`, the distance as a share of its
// range, on `texel` of the picture (see light_texel): the falloff (LIGHT_FALLOFF) in
// steps of 1 / LIGHT_STEPS, each texel the step below or above by an ordered dither;
// `face` scales it before the steps (how squarely a face meets the light). light_step takes the texel's `dither`.
float light_step(float d, float dither, float face) {
	float f = pow(clamp(1.0 - d, 0.0, 1.0), LIGHT_FALLOFF) * face;
	float v = f * LIGHT_STEPS;
	float low = floor(v);
	return (low + step(dither, v - low)) / LIGHT_STEPS;
}

float light_ring(float d, vec2 texel, float face) {
	return light_step(d, bayer4(texel), face);
}

// The texel of the picture a point is on, from its sheared x and z (VERTEX.xz after
// shear(), kept for light() in a varying): x and z - y of the world in texels in the
// default view, turned with the camera, counted from the pixel grid's point (grid_plane).
vec2 light_texel(vec2 sheared_xz) {
	vec2 s = sheared_xz - shear(grid_origin).xz;
	return floor(vec2(dot(s, vec2(-view_up.y, view_up.x)), -dot(s, view_up)) * TEXELS);
}

// How wide the soft rim of a cloud shadow is, in noise values on each side of its edge.
const float CLOUD_RIM = 0.035;

// Moving cloud shadows: 1 in the sun, lower under a cloud. The clouds are looked up
// where the light comes from: the point moves along the light (cloud_slant) by its
// height over the sea, so the shadow's edge goes down a wall at a slant, as the sun
// casts it, instead of a straight upright stripe, and its soft rim shows on walls too.
// Sampled per world texel, so cloud edges are pixel steps like everything else; the
// shadow is solid and thins out only over a narrow rim by an ordered dither in the
// clouds' own texels, which slant down a wall too, so its edge reads soft there as well
// (the picture's texels cost a shear more for every fragment drawn). None while the sun casts
// no shadow («Качество теней» «выкл», sun_shadowed 0), the texture not read either.
float cloud_light(vec3 p) {
	if (sun_shadowed < 0.5) {
		return 1.0;
	}
	vec2 t = floor((p.xz - cloud_slant * (p.y - sea_top)) * TEXELS);
	float n = noise_at((t / TEXELS + cloud_offset) / 96.0);
	float edge = 1.0 - cloud_cover;
	float k = clamp((n - edge) / (2.0 * CLOUD_RIM) + 0.5, 0.0, 1.0);
	return mix(1.0, 0.6, step(bayer4(t), k));
}

// Large soft patches of the ground (0..1), the same everywhere a shader asks: bare
// spots and lush islands of grass, damp dirt, dunes, moss, snow drifts. `salt` picks
// an independent pattern. Sampled per world texel so patch edges are pixel steps.
float ground_patch(vec2 xz, float salt) {
	vec2 t = floor(xz * TEXELS) / TEXELS;
	// Written out, not in a loop: nearly every point of the ground asks for two or three patches.
	float a = noise_at(t / 23.0 + vec2(salt * 0.37, salt * 0.61));
	float b = noise_at(t / 7.0 + vec2(salt * 0.71, 0.5 + salt * 0.13));
	// Spread about 0.22 around 0.5: 0.2 and below is the lowest tenth.
	return clamp((a - 0.5) + (b - 0.5) * 0.45 + 0.5, 0.0, 1.0);
}

// How much snow lies at this spot, 0..1, by the snow cover `amount` (snow_amount): the
// first snow lies texel by texel, thin, and only on the high spots of a patch noise of
// its own; as the cover grows the snow in the patches thickens and the patches spread
// and run together until the whole ground is white (at about 0.6); in spring they
// shrink back the same way. The edge of a patch is a soft rise that the shaders dither
// texel by texel.
// SNOW_SPREAD: how fast the patches grow with the cover; SNOW_EDGE: how sharp their
// edge is (4: a quarter of the noise's range from bare to whole); SNOW_THICKEN: how fast
// the snow in them thickens (2: whole at a cover of 0.5).
const float SNOW_SPREAD = 1.8;
const float SNOW_EDGE = 4.0;
const float SNOW_THICKEN = 2.0;

// The same by that noise, `spot` (ground_patch with 17), where snow lies at all.
float snow_lies(float spot, float amount) {
	return clamp((spot - 1.0 + amount * SNOW_SPREAD) * SNOW_EDGE, 0.0, 1.0) * min(amount * SNOW_THICKEN, 1.0);
}

float snow_cover(vec2 xz, float amount) {
	return amount <= 0.0 ? 0.0 : snow_lies(ground_patch(xz, 17.0), amount);
}

// Whether a texel of grass ground is bare dirt: the low spots of the patch noise that says how `lush` the
// grass is there (ground_patch(xz, 0.0)), with a dithered rim.
bool bare_at(vec2 xz, float lush) {
	return lush + (hash12(floor(xz * TEXELS)) - 0.5) * 0.06 <= 0.2;
}

// The grass of the season: as it withers, its green drains to a pale straw of about
// its own lightness, a little lighter; a hint of the green stays.
vec3 wither(vec3 col) {
	float l = dot(col, vec3(0.3, 0.55, 0.15));
	return mix(col, l * vec3(1.32, 1.12, 0.74), grass_wither * 0.88);
}

// Colour of grass by how `lush` and how `dry` it is at its spot: darker lush islands and drier yellowish meadows.
vec3 grass_tones(float lush, float dry) {
	vec3 k = lush > 0.68 ? vec3(0.88, 0.94, 0.9) : (lush < 0.4 ? vec3(1.05, 1.03, 0.96) : vec3(1.0));
	return dry > 0.7 ? k * vec3(1.1, 1.02, 0.78) : k;
}

vec3 grass_variation(vec2 xz) {
	return grass_tones(ground_patch(xz, 0.0), ground_patch(xz, 3.0));
}

// Each 16x16 tile on the ground (two by two cells) is mirrored one of four ways, so it
// does not repeat visibly.
ivec2 tile_mirror(ivec2 t, vec2 cell) {
	float h = hash12(cell + 71.0);
	if (h < 0.5) {
		t.x = 15 - t.x;
	}
	if (fract(h * 7.31) < 0.5) {
		t.y = 15 - t.y;
	}
	return t;
}

// The column `col` (whole cells x, z): r the roof (see roof_level), g the crown, b the
// top of the ground or water plus one, a 1 over water, under 0.5 on land (a little there
// on a shore's slope going on down, see RoofMap.deep_code, and under eaves, see Eaves).
vec4 column(vec2 col) {
	return texelFetch(roof_map, ivec2(col) & ivec2(wrap_size / CELL) - 1, 0);
}

// Level of the highest cell over the column at `xz` that keeps rain and snow off,
// -1 when the sky is open all the way down.
float roof_level(vec2 xz) {
	return column(floor(xz / CELL)).r * 255.0 - 1.0;
}

// The core's grass and water come first in a fixed order (content/core materials).
const int GRASS_MATERIAL = 1;
const int WATER_MATERIAL = 4;

// True at height `y` under a roof, an overhang or a cave ceiling: below the bottom of
// the column's highest covering cell. The faces of that cell itself, its ramps and
// walls included, lie within its span and are not under it.
bool roofed(vec2 xz, float y) {
	return y < roof_level(xz) * CELL - 0.01;
}

// What of a lamp's light is seen at point `p` whose face looks along `out_way`: all of it in a room and in the depth,
// lamp_open of it under the open sky and under the edge of a roof. Asked for in light() alone, where a lamp does reach.
float lamp_seen(vec3 p, vec3 out_way) {
	if (lamp_open > 0.99) {
		return 1.0;
	}
	vec3 at = p + out_way * CELL * 0.5;
	float seen = mix(lamp_open, 1.0, clamp((sea_top - at.y) / 3.0, 0.0, 1.0));
	bool room = roofed(at.xz + vec2(CELL, 0.0), at.y) && roofed(at.xz - vec2(CELL, 0.0), at.y)
		&& roofed(at.xz + vec2(0.0, CELL), at.y) && roofed(at.xz - vec2(0.0, CELL), at.y);
	return room ? 1.0 : seen;
}

// True for the outer side of a door or a window: under the wall over it, with the open sky two cells before it (past the
// roof's edge).
bool outer_side(vec3 p, vec3 out_way) {
	vec2 back = p.xz - out_way.xz * CELL * 0.25;
	return roofed(back, p.y) && !roofed(p.xz + out_way.xz * CELL * 2.0, p.y);
}

// How much the roofs round point xz cover it at height y, 0..1: whether the four columns
// nearest are roofed, weighed by how near their middles are (bilinear), so it falls off
// over the cell either side of a roof's edge instead of stepping at the line between columns.
float roof_cover(vec2 xz, float y) {
	vec2 c = xz / CELL - 0.5;
	vec2 b = floor(c);
	vec2 f = c - b;
	// roofed() of the four at once.
	ivec2 a = ivec2(b);
	ivec2 last = ivec2(wrap_size / CELL) - 1;
	vec4 tops = vec4(texelFetch(roof_map, a & last, 0).r, texelFetch(roof_map, (a + ivec2(0, 1)) & last, 0).r,
		texelFetch(roof_map, (a + ivec2(1, 0)) & last, 0).r, texelFetch(roof_map, (a + 1) & last, 0).r);
	vec4 over = vec4(lessThan(vec4(y), (tops * 255.0 - 1.0) * CELL - 0.01));
	vec2 r = mix(over.xy, over.zw, f.x);
	return mix(r.x, r.y, f.y);
}

// How much roof (roof_cover) keeps the ground at xz dry in the rain: from right at the roof's edge to nearly half a cell in
// under it, in lobes with a texel here and there on its own (`jitter` a random number of the texel).
float wet_edge(vec2 xz, float jitter) {
	return 0.52 + 0.43 * clamp(noise_at(floor(xz * TEXELS) / TEXELS * 3.0) * 1.4 - 0.35 + 0.3 * jitter, 0.0, 1.0);
}

// True where point xz at height y, open to the sky itself, lies in the rim along the edge of
// a roof, an overhang or a cave ceiling where no snow lies: up to half a cell wide on the open
// side, dithered texel by texel (`jitter` a random number of the texel) as round a fire
// (warm_spot), so the snow does not stop in a straight line along the columns. Never further
// in: the floor by the wall of a house is roofed anyway.
bool roof_rim(vec2 xz, float y, float jitter) {
	return roof_cover(xz, y) > 0.05 + 0.45 * jitter;
}

// Texel distance from texel t of a cell's top to the curve of corner k with corner
// shape `shape` (the edge of its cut or fill, see MeshFaces.corner_curve,
// Mat.corner_shape), positive toward the middle of the cell.
int corner_distance(ivec2 t, int k, int shape) {
	int mid = int(CELL_TEXELS) / 2;
	if (shape == 0) {
		return k == 0 ? t.x + t.y + 1 - mid : (k == 1 ? mid - t.x + t.y : (k == 2 ? 3 * mid - 1 - t.x - t.y : mid + t.x - t.y));
	}
	vec2 o = vec2(k == 1 || k == 2 ? 1.0 : -1.0, k >= 2 ? 1.0 : -1.0);
	vec2 uv = max((vec2(t) + 0.5 - float(mid)) * o, vec2(0.0));
	float p = shape == 1 ? 1.5 : 2.0;
	float r = pow(pow(uv.x, p) + pow(uv.y, p), 1.0 / p);
	return int(floor(float(mid) - r + 0.5));
}

// How far texel `texel` of the screen's plane is from the middle of the player's body, in world units.
float from_body(vec2 texel) {
	return length((texel + 0.5) / TEXELS - grid_plane(player_pos + vec3(0.0, 0.5, 0.0)));
}

// The clear window round the player in the ghost over the cut: whole within WINDOW_IN
// world units of the middle of their body on the screen, thinning out by dither to
// WINDOW_OUT.
const float WINDOW_IN = 1.25;
const float WINDOW_OUT = 2.25;

// Levels above a cut picked by hand stay faintly visible instead of vanishing (and
// darker, see depth_fade), one step per level, so a pit or a cave shows how many levels
// deep it is: the level above the picked one keeps every other texel, the next every fourth,
// then every eighth and sixteenth, and the fifth is gone. Texels are counted on the
// screen plane, so the pattern stays put on the world as the view moves; the player
// always shows through. How much of what stands at height `y` over the cut is drawn at `texel`.
float ghost_share(float y, vec2 texel) {
	// The ghost leaves a clear window around the player, its rim dithered away.
	float rim = clamp((from_body(texel) - WINDOW_IN) / (WINDOW_OUT - WINDOW_IN), 0.0, 1.0);
	float above = floor((y - cut_height) / CELL - 0.01);
	return above > 3.5 ? 0.0 : 0.5 / exp2(above) * rim;
}

// How many slices in front of the player's own the cell `c` (whole cells) is, toward the
// camera, 0 their own, below 0 behind them (see layer_alpha).
float layer_front(vec3 c) {
	vec2 toward = -view_up / max(max(abs(view_up.x), abs(view_up.y)), 0.001);
	return floor(dot(c.xz - layer_view.yw, toward) + 0.5);
}

// How much of the cell `c` (whole cells) the view in layers draws, 0..1. Seen from
// the side, only the quarter in front of the player and at and above the line
// (layer_line levels over their feet) thins out: by vertical slices across the way the
// camera looks (one cell thick, counted from the player's own slice toward the camera;
// on a diagonal view a step along either axis is a slice) and by the levels from the
// line up (the line's own level the first), the less of the two; the slices count from
// layer_back slices behind the player's own. Behind that (the ceiling there too) and
// below the line all stays.
// Mirrored by CaveLayers.share for picking cells.
float layer_alpha(vec3 c) {
	float above = c.y - layer_view.z - layer_line + 1.0;
	float front = layer_front(c) + layer_back;
	if (front < 0.5 || above < 0.5) {
		return 1.0;
	}
	// By the slices and by the levels at once: whole as far as the first of them, then thinner over a stretch.
	vec2 i = vec2(front, above);
	vec2 kept = clamp(1.0 - (i - layer_fade.xz) / max(layer_fade.yw, vec2(1.0)), 0.0, 1.0);
	kept = mix(kept, vec2(1.0), lessThan(i, layer_fade.xz + 0.5));
	return layer_density * min(kept.x, kept.y);
}

// The way from the world toward the camera, of length 1.
vec3 toward_camera() {
	return normalize(unshear_dir(vec3(0.0, 1.0, 0.0)));
}

// True where the texel `texel` (on the screen plane, so the pattern stays put on the world; its bayer4 is `dither`) of a
// thing at `p` is not drawn because of the cut: the view in layers leaves out what is in front of the player and over
// their head (layer_alpha, `p` a point inside its cell), a cut picked by hand the levels above it but their ghost
// (ghost_share).
bool cut_hides(vec3 p, vec2 texel, float dither) {
	bool layers = layer_view.x > 0.5;
	if (!layers && p.y <= cut_height + 0.01) {
		return false;
	}
	return dither >= (layers ? layer_alpha(floor(p / CELL)) : ghost_share(p.y, texel));
}

// Whether a built thing at `p` (a block set by hand, a placed thing, the blueprint's
// ghost) is left out by the build mode's cut of the floors.
bool above_build_cut(vec3 p) {
	return p.y > build_cut + 0.01;
}

bool above_cut(vec3 p) {
	vec2 texel = floor(grid_plane(p) * TEXELS);
	return cut_hides(p, texel, bayer4(texel));
}

// For plants, motes and sunlight: above the cut they stay as a ghost like the ground
// they stand on (the user's pick, 2026-11-04: the cut takes nothing off the surface).
bool gone_above(vec3 p) {
	return above_cut(p);
}

// The window round the player in crowns and trunks nearer the viewer, in world units from the middle of their body on
// the screen: SEE_OPEN of the texels within SEE_WHOLE, then closing evenly by dither as far as SEE_THROUGH.
const float SEE_WHOLE = 0.8;
const float SEE_THROUGH = 2.3;
const float SEE_OPEN = 0.75;
// The same of a low thing (a bush): every other texel within SEE_FIGURE, fewer over a rim beyond it.
const float SEE_FIGURE = 0.6;
const float SEE_RIM = 0.5;
// How far in front of the player a thing starts to clear, and as far again until it
// clears in full.
const float SEE_FRONT = 0.5;
// The same for a low thing (a bush), whose middle is barely above the player's feet.
const float LOW_FRONT = 0.25;

// How many of the texels of a thing at `p` give way round the player where the window is `open`, the thing `front`
// nearer the viewer than the player (see_through).
float clears(float open, vec3 p, float front) {
	// None on the always-on screen: thinned leaves would be a field of dots between two flat colours.
	if (aod_flat == 1.0) {
		return 0.0;
	}
	float toward = view_slope / view_squash;
	float before = p.y - dot(p.xz, view_up) * toward - (player_pos.y - dot(player_pos.xz, view_up) * toward);
	open *= clamp((before - front) / front, 0.0, 1.0);
	// Cut clean on the LCD looks, whose shades are dots themselves.
	return aod_flat > 1.5 ? step(0.25, open) : open;
}

// How many of the texels of a crown or a trunk at `p` (the texel `texel` of the
// picture's pixels on the world) give way round the player when it stands nearer the
// viewer than them: three of four within SEE_WHOLE, fewer and fewer out to SEE_THROUGH (the
// user's pick, 2027-01-02: every other one hid the figure, a clear middle lost the tree), and fewer for a
// thing hardly in front of the player; compared with
// bayer4(texel). Counted in the picture's pixels on the world, so the pattern does
// not crawl as the view moves, and the cards over one another, swaying each its own
// way, keep the window open together; and graded both ways, so a step of the player
// takes or gives back single texels, not whole clumps at once, which flickered.
float see_through(vec2 texel, vec3 p) {
	return clears(SEE_OPEN * clamp((SEE_THROUGH - from_body(texel)) / (SEE_THROUGH - SEE_WHOLE), 0.0, 1.0), p, SEE_FRONT);
}

// As see_through for a tree's wood, `up` world units over the tree's foot: its first cell stays whole, so the player is
// seen to stand behind a trunk, and the TRUNK_RISE cells above it clear more and more from the bottom up.
const float TRUNK_RISE = 3.0;

float trunk_through(vec2 texel, vec3 p, float up) {
	return see_through(texel, p) * clamp((up / CELL - 1.0) / TRUNK_RISE, 0.0, 1.0);
}

// As see_through for a bush: a low thing hides the player only where it lies over
// their figure and just in front of them, so it clears there alone (a bush a few
// cells in front, low under the player's feet on the screen, stays whole).
float low_through(vec2 texel, vec3 p) {
	return clears(0.5 * clamp((SEE_FIGURE + SEE_RIM - from_body(texel)) / SEE_RIM, 0.0, 1.0), p, LOW_FRONT);
}

// How much of the colour at height `y` gives way to `depth_haze`: what shows above the
// cut is a dim ghost, dimmer higher up; below it nothing (the depth darkens by the
// sea's surface instead, see sea_bright).
float depth_fade(float y) {
	if (y > cut_height + 0.01) {
		float above = floor((y - cut_height) / CELL - 0.01);
		return clamp(0.35 + 0.03 * above, 0.0, 0.7);
	}
	return 0.0;
}

// How much of the light of the sun and the sky reaches height `y`: under the sea's
// surface less by depth_steps.x a level, down to none, in caves and in the sea's
// depths alike, so down there only torches and fires show anything. A thing's colour
// is darkened by it and the light of torches and fires undone by it (sea_undo in
// light()); never 0, so that stays finite.
float sea_bright(float y) {
	float below = floor((sea_top - y) / CELL + 0.01);
	return max(1.0 - clamp(below * depth_steps.x, 0.0, 1.0), 1.0 / 256.0);
}

// How much a torch's or a fire's light must be raised to light a colour `col` darkened
// by sea_bright's `bright` as brightly as `col` itself: the GL Compatibility renderer
// takes ALBEDO as sRGB and makes it linear (Godot's srgb_to_linear, this polynomial)
// before the light multiplies it, so the darkened colour is darker there than by
// `bright` (at 1/256 a hundred times darker still).
vec3 sea_undo(vec3 col, float bright) {
	if (bright >= 1.0) {
		return vec3(1.0);
	}
	vec3 dark = col * bright;
	vec3 lin = col * (col * (col * 0.305306011 + 0.682171111) + 0.012522878);
	return lin / max(dark * (dark * (dark * 0.305306011 + 0.682171111) + 0.012522878), vec3(1e-9));
}

// The height of the ground (or water) top of the column at `xz` plus `off` columns.
float ground_top(vec2 xz, vec2 off) {
	return floor(column(floor(xz / CELL) + off).b * 255.0 + 0.5) * CELL;
}

// How wide a texel of ground_low is in the world (RoofMap.LOW columns).
const float LOW_LAND = 2.0;

// ground_low at `xz`, blended between its texels.
vec4 low_land(vec2 xz) {
	vec2 q = xz / LOW_LAND - 0.5;
	ivec2 a = ivec2(floor(q));
	ivec2 last = ivec2(wrap_size / LOW_LAND) - 1;
	q = fract(q);
	return mix(mix(texelFetch(ground_low, a & last, 0), texelFetch(ground_low, (a + ivec2(1, 0)) & last, 0), q.x),
		mix(texelFetch(ground_low, (a + ivec2(0, 1)) & last, 0), texelFetch(ground_low, (a + 1) & last, 0), q.x), q.y);
}

#ifdef FOG_WAYS
#include "res://shaders/fog_ways.gdshaderinc"
#endif

// How far over its depth the fog's layer thins out to nothing (see fog_at).
const float FOG_TOP = 1.6;

// How thick the fog is at `p`, 0..1 (x), and how much of the light its rolling top takes there (y, -1..1). It lies on
// the ground and follows it, deep in the low places and over water, a thin layer over the rest, its top rolling in
// banks that drift with the wind; a thick one (`fog` over 0.5) is about as thick everywhere and veils what stands out
// of it too. The ground under it is blended between the column centres round `p`, a trunk or a wall standing no higher
// in it than a cell over the lowest of them, so the fog goes up their sides; nothing deep under a roof or in a cave gets
// any. The same round the player as anywhere: they see where they go by the way parted behind them (fog_parted), looked
// up at `own`, where the thing itself stands (`p` may be taken in front of it, FOG_AHEAD).
vec2 fog_at(vec3 p, vec2 own) {
	vec2 c = p.xz / CELL - 0.5;
	vec2 b = floor(c);
	// The tops of the four columns about it, and which of them hold water.
	ivec2 a = ivec2(b);
	ivec2 last = ivec2(wrap_size / CELL) - 1;
	vec4 c00 = texelFetch(roof_map, a & last, 0);
	vec4 c10 = texelFetch(roof_map, (a + ivec2(1, 0)) & last, 0);
	vec4 c01 = texelFetch(roof_map, (a + ivec2(0, 1)) & last, 0);
	vec4 c11 = texelFetch(roof_map, (a + 1) & last, 0);
	vec4 tops = floor(vec4(c00.b, c10.b, c01.b, c11.b) * 255.0 + 0.5) * CELL;
	vec4 wet = vec4(c00.a, c10.a, c01.a, c11.a);
	vec4 f = vec4(1.0 - fract(c), fract(c));
	vec4 w = f.xzxz * f.yyww;
	vec4 near = smoothstep(0.0, 0.2, w);
	// Under the edge of a roof the open air reaches in under (Eaves: a code of 82 on in a, 3 for each cell the ground
	// lies under the top, by how many cells in it is) the fog lies on the ground there, all of it in the first cell
	// and less farther in; the roof itself has its own on its top. `under` is how much of a column's is the ground's.
	vec4 code = floor(wet * 255.0 + 0.5) - 82.0;
	vec4 under = step(vec4(0.0), code) * step(code, vec4(44.0)) * clamp((tops - p.y) / CELL - 1.0, 0.0, 1.0);
	float let_in = 1.0;
	if (dot(under, vec4(1.0)) > 0.0) {
		vec4 down = floor(code / 3.0);
		vec4 far = code - down * 3.0;
		// (Right up to a window's sill or a shut door's step, in the middle of the next column.)
		near = mix(near, smoothstep(0.0, 0.03, w), under * step(far, vec4(0.5)));
		vec4 parts = mix(clamp((p.y - tops) / CELL + 3.2, 0.0, 1.0), 1.0 - far / 3.0, under) * near;
		parts.xy = max(parts.xy, parts.zw);
		let_in = max(parts.x, parts.y);
		tops -= under * (down + 1.0) * CELL;
	}
	// The lowest of the four columns, each counting less as `p` nears the line where it
	// drops out of the four (its weight 0): a plain minimum jumps there, and the fog
	// with it, in straight seams along the columns' centres.
	vec4 lows = tops + (1.0 - near) * 64.0;
	lows.xy = min(lows.xy, lows.zw);
	float lowest = min(lows.x, lows.y);
	// Far below the ground about it (a shaft, a cave) the fog does not reach. The bed of a
	// river or a lake does, as under the fog on its water, and so do the slivers of a
	// shore's steps a level or two down: left clear, they showed through the fog as dark
	// spots and triangles where the water's surface leaves a gap at a shore. It thins out
	// over a cell there, not in a straight cut across a wall.
	// Over 0.5 only water: a little on land marks a shore's slope going on down (RoofMap.deep_code).
	float water = dot(step(vec4(0.5), wet), w);
	float reach = clamp(max((p.y - lowest) / CELL + 3.2, water * 5.0), 0.0, 1.0) * let_in;
	if (reach <= 0.0) {
		return vec2(0.0);
	}
	tops = min(tops, vec4(lowest + CELL));
	float ground = dot(tops, w);
	// Low places: below the ground about them, or near the sea's level. The ground about
	// is the coarse mean of the land (ground_low) a few units round, each look held to
	// a little over the ground here: a hill or a wall beside would otherwise make the fog
	// thicker at once where a look passes its edge, in straight lines over flat land.
	// Both sides are the coarse land, the place itself (`here`, the last look) too:
	// measured from the ground right here, the rim of a pit (whose blended ground dips
	// into it) came out a low place, a bright ring of thick fog round the hole.
	vec4 looks = vec4(0.0);
	float here = 0.0;
	vec2 off = vec2(3.0);
	for (int k = 0; k < 5; k++) {
		looks = vec4(looks.yzw, here);
		here = low_land(p.xz + off).r * 255.0 * CELL;
		// The corner across, the two others, then the place itself.
		off = k == 3 ? vec2(0.0) : (k == 1 ? vec2(3.0, -3.0) : -off);
	}
	float around = dot(min(looks, vec4(here + 1.5)), vec4(0.25));
	float low = clamp((around - here) / 1.5, 0.0, 1.0);
	// The layer's floor: the ground here, or the land about where that is higher, so a
	// pit or a narrow hollow fills with fog to the brim instead of keeping a clear
	// bottom under a thin layer of its own.
	float base = max(ground, dot(looks, vec4(0.25)));
	low = max(max(low, clamp(1.0 - (ground - fog_sea) / 4.0, 0.0, 1.0) * 0.8), water);
	// Banks: two layers of drifting noise lift and lower the top and thin the fog, lit where they rise toward the light.
	vec2 q = p.xz + fog_drift - view_up * (view_slope * fog_fill.y * max(fog_fill.x - p.y, 0.0));
	vec2 wide = noise_slope(q / 40.0, light_side);
	vec2 fine = noise_slope(q / 13.0 + 0.37, light_side);
	float bank = wide.x * 0.65 + fine.x * 0.35;
	float slope = wide.y * 0.65 + fine.y * 0.35;
	bank = clamp((bank - 0.3) * 2.2, 0.0, 1.0);
	// Over flat land the layer is still deep enough to hide a ledge or a stump a few
	// levels high, and it thins out up to FOG_TOP times its depth with no edge, so what
	// stands out of it fades into it instead of showing a clear, sharp top.
	float depth = fog_depth * mix(0.6, 1.0, low) * (0.45 + 0.9 * bank) + 0.15;
	float h = max(p.y - base, 0.0);
	float m = 1.0 - smoothstep(0.0, depth * FOG_TOP, h);
	float thick = smoothstep(0.5, 0.75, fog);
	// Thick fog stands over its layer too, thinner.
	m = mix(m, 1.0, thick * min(fog_depth * 0.1, 0.5));
	m = m * mix(mix(0.45, 1.0, low), mix(0.9, 1.0, low), thick) * mix(0.55 + 0.45 * bank, 0.85 + 0.15 * bank, thick) * fog;
	float lit = clamp(slope * 14.0, -1.0, 1.0) * 0.25;
	float in_sea = smoothstep(0.0, 1.6, fog_fill.x + bank * 1.5 - 0.75 - p.y) * fog_fill.y;
	m = max(m * (1.0 - 0.7 * fog_fill.y), in_sea);
	lit = mix(lit, clamp(slope * 16.0, -1.0, 1.0) * 0.4 + (bank - 0.8) * 0.7, in_sea);
#ifdef FOG_WAYS
	if (fog_ways > 0.0 && m > 0.0) {
		// (The finer banks' noise makes its edges uneven.)
		vec2 way = fog_parted(own + fog_drift, p.y, fine.x);
		vec2 off = abs(own - player_pos.xz);
		way *= clamp((WAYS_FAR - max(off.x, off.y)) * 0.3, 0.0, 1.0);
		m *= 1.0 - 0.62 * way.x;
		lit = lit * (1.0 - way.x) + way.y;
	}
#endif
	return vec2(m * reach, lit);
}

// Toon light: a few flat bands instead of smooth shading, hard sun shadows,
// a dithered gradient around torches and fires (light_ring). A cloud does not darken what is already
// in shadow, so cloud and tree shadows merge instead of stacking, and caves (in the
// shadow of the rock above) never see clouds.
// The distance to a torch or a fire as a share of its range, from Godot's attenuation and
// SPECULAR_AMOUNT `specular` (the range, LIGHT_RANGE_CODE). The lights fall off as the
// square of the distance (PixelView.LIGHT_DECAY), so Godot's attenuation is
// (1 - x^4)^2 / (x r)^2 for the share x of range r: r * sqrt(attenuation) = y gives
// x^4 + y x - 1 = 0, solved by Newton's steps from the right of its root (from 1 / y,
// or 1), where they never overshoot. Without a falloff of their own the attenuation was
// (1 - x^4)^2, all but 1 near the light, and Android's renderer (Vulkan Mobile) hands it
// over in half precision: within an eighth of the range it read 1, the share 0, a bright
// disc round the player with an edge, wider the lower the camera (2026-12-05).
float light_share(float attenuation, float specular) {
	float y = specular * 0.5 * LIGHT_RANGE_CODE * sqrt(max(attenuation, 0.0));
	if (y <= 0.0) {
		return 1.0;
	}
	if (y > 1000.0) {
		return 1.0 / y;
	}
	float x = min(1.0, 1.0 / y);
	for (int i = 0; i < 3; i++) {
		float x3 = x * x * x;
		x -= (x3 * x + y * x - 1.0) / (4.0 * x3 + y);
	}
	return x;
}

// How much farther than drawn a torch or a fire is in the world, in shares of its
// range in the world: the light's way `light` (view space, as LIGHT) undone of the shear.
float light_stretch(mat4 inv_view, vec3 light) {
	return light_reach * length(unshear_dir(normalize((inv_view * vec4(light, 0.0)).xyz)));
}

// How far clouds close the sky, 0 (a clear or patchy sky) .. 1 (overcast, rain, a storm): as Sky's
// `overcast`, from the share of the sky under clouds.
float overcast() {
	return clamp((cloud_cover - 0.3) / 0.6, 0.0, 1.0);
}

// sun_reach by the texel's `dither` and how far the sky is closed (`murk`, overcast).
float sun_edge(float attenuation, float dither, float murk) {
	return step(0.5 + (dither - 0.5) * SHADOW_SOFT * murk, attenuation);
}

// What of the sun or the moon reaches a texel, 0 in a shadow .. 1, from Godot's shadow attenuation. Under a
// clear sky the shadow's edge is cut hard at half; the more clouds close the sky, the wider the edge is
// dithered on the picture's texels over the shadow map's own soft rim (PCF and the map's linear filter: two
// or three texels of the map), so a shadow under an overcast sky fades out over a few pixels.
const vec2 SUN_DITHER = vec2(1.0, 3.0);
float sun_reach(float attenuation, vec2 texel) {
	return sun_edge(attenuation, bayer4(texel + SUN_DITHER), overcast());
}

vec3 toon_light(vec3 normal, vec3 light, vec3 light_color, float attenuation, float specular, bool directional,
		float clouds, vec2 texel, float stretch) {
	float ndl = clamp(dot(normal, directional ? sun_view : light), 0.0, 1.0);
	// The dither of the sun's shadow (sun_reach) and that of a lamp's steps (light_ring).
	float dither = bayer4(texel + (directional ? SUN_DITHER : vec2(0.0)));
	if (directional) {
		// The thicker the clouds, the more light the sky's own glow puts into a shadow.
		float murk = overcast();
		float shadow = min(mix(mix(SHADOW_DEEP, SHADOW_DEEP_OVERCAST, murk), 1.0, sun_edge(attenuation, dither, murk)), clouds);
		// The top band is only reached by slopes facing the sun, never by flat ground.
		float lit = dot(clamp((vec4(ndl) - SUN_EDGES) / SUN_BLEND + 0.5, 0.0, 1.0), SUN_BANDS);
		// A face turned away from a low sun is no darker than ground in a shadow, so
		// the slopes of a terraced shore merge with the shadows beside them instead of
		// cutting black triangles into it.
		return light_color * max(lit * shadow, SHADOW_FLOOR) / PI;
	}
	// Godot's attenuation of torches and fires gives back the distance d as a share of
	// the range r (light_share; their specular carries r). The light falls off by that
	// distance in dithered steps (light_ring).
	// Beyond the range the attenuation is 0, which would read as the light's edge and
	// dither it over all the mesh the light touches (a chunk, cut off square far away),
	// so nothing is lit there. The range reaches farther than
	// the light does in the world (PixelView.light_range): the share is the world's.
	if (attenuation <= 0.0) {
		return vec3(0.0);
	}
	// Faces turned away from the light get none, grazing ones a little less; ground
	// the light hardly stands over (a torch held just over the rim of a pit, a lantern
	// over a step) gets it as from farther the flatter it falls, so its light closes in
	// and fade out dithered like the rest instead of lighting a flat disc as far as the
	// angle lets it, cut off sharp.
	if (ndl <= 0.0) {
		return vec3(0.0);
	}
	float d = light_share(attenuation, specular) * stretch * max(LIGHT_GRAZE / ndl, 1.0);
	if (d >= 1.0) {
		return vec3(0.0);
	}
	// A face the light meets at a slant gets less of it, down to 0.7, smoothly and in the
	// dithered steps of the light: a hard step at a slant of 0.2 drew a disc with an edge
	// round a light held high over flat ground (a lantern: 2026-12-04).
	float face = mix(0.7, 1.0, smoothstep(0.08, 0.3, ndl));
	return light_color * light_step(d, dither, face) / PI;
}

// Torches and fires light nothing a block stands in the way of (FireShadows._maps):
// what stands around each of the lights nearest to the player, LIGHT_MAP by LIGHT_MAP
// columns over LIGHT_LEVELS levels from a base level a few under the light's ground.
// light_blocks holds the maps side by side, light i's from column i * LIGHT_MAP: its
// first two rows of LIGHT_MAP texels are the cells that are solid, a bit a level (the
// levels 0..7, then 8..15), then a row a level with the shape of each cell (Chunk.shapes:
// the low corners of a sloping top, then the corners cut off or filled in). light_spots
// is LIGHT_SPOTS by 3 texels: (where light i stands, unsheared, its range), then (the
// column of its map's north-west corner x and z, its base level, 2 when it has one), then
// its glow in the fog (see fog_glow). light_blocks and what reads it are in
// lamp_shadows.gdshaderinc.
global uniform sampler2D light_spots : filter_nearest;
const int LIGHT_MAP = 32;
const int LIGHT_LEVELS = 16;
const int LIGHT_SPOTS = 8;

// The light among light_spots that a point drawn at `at` (sheared) sees in the way
// `dir` (sheared, in the world's axes), -1 for none of them.
int light_spot(vec3 at, vec3 dir) {
	int best = -1;
	float most = 0.9995;
	for (int i = 0; i < LIGHT_SPOTS; i++) {
		if (texelFetch(light_spots, ivec2(i, 1), 0).w < 1.5) {
			continue;
		}
		float c = dot(normalize(shear(texelFetch(light_spots, ivec2(i, 0), 0).xyz) - at), dir);
		if (c > most) {
			most = c;
			best = i;
		}
	}
	return best;
}

// The lights the fog glows round: the first fog_glows of light_spots (FireShadows), each
// with a third row of its glow's colour (linear, by how bright it burns now; black under a
// roof, which would only light the fog outside its walls).
global uniform float fog_glows;
// How far the fog's glow reaches as a share of the light's range, and how bright it is
// where it is thickest (times the fog there).
const float FOG_GLOW_REACH = 1.0;
const float FOG_GLOW = 1.0;

// The light the fog at `p` gives off round the torches and fires: falling off smoothly
// with the distance to the flame, as the fog itself thins out, so the fog round a fire
// glows warm instead of only hiding its light. (In dithered steps the dither showed as
// stripes over the glow under Vulkan.)
vec3 fog_glow(vec3 p) {
	vec3 glow = vec3(0.0);
	for (int i = 0; i < LIGHT_SPOTS; i++) {
		if (float(i) >= fog_glows) {
			break;
		}
		vec4 spot = texelFetch(light_spots, ivec2(i, 0), 0);
		float d = length(p - spot.xyz) / max(spot.w * FOG_GLOW_REACH, 0.01);
		if (d < 1.0) {
			glow += texelFetch(light_spots, ivec2(i, 2), 0).rgb * (1.0 - d) * (1.0 - d);
		}
	}
	return glow * FOG_GLOW;
}

// How far in front of a tree the fog over it is taken from (world units, a
// cell and a half: past a trunk two cells wide). fog_at takes a trunk's column top for
// ground, so on the trunk's own plane the fog would lie a trunk higher (tree_volume.gdshader,
// and the grass at the tree's foot, grass.gdshader).
const float FOG_AHEAD = 0.75;

// What veils the colour at `p` of a thing standing at `own`: the levels below fading away (`haze`, from
// depth_fade) and the fog on the ground, so trunks, walls and the player stand out of
// it and the crowns stay clear, in thick fog half veiled; the fog glows round torches and fires (fog_glow).
// rgb is the colour given off in place, a how much of the thing's own colour gives way.
vec4 veil_ahead(vec3 p, vec2 own, float haze) {
	if (dive.x > 0.0 && p.y > dive.y + 0.02) {
		// From under the water the land over the surface is a dark shape beyond it.
		return vec4(vec3(0.02, 0.085, 0.13), 1.0) * (0.55 + 0.37 * clamp((p.y - dive.y) * 1.6, 0.0, 1.0)) * dive.x;
	}
	if (fog <= 0.0) {
		return vec4(depth_haze * haze, haze);
	}
	vec2 lies = fog_at(p, own);
	float m = min(lies.x, mix(0.85, 0.96, fog_fill.y));
	vec3 glow = m > 0.0 && fog_glows > 0.0 ? fog_glow(p) : vec3(0.0);
	// (Near a fire the fog is as warm as its light, not the sky's blue under it.)
	vec3 own_color = fog_color * (1.0 + 0.25 * lies.y) * (1.0 - 0.7 * min(glow.r, 1.0));
	return vec4(depth_haze * haze * (1.0 - m) + (own_color + glow) * m, 1.0 - (1.0 - haze) * (1.0 - m));
}

// The same of a point in its own place.
vec4 veil(vec3 p, float haze) {
	return veil_ahead(p, p.xz, haze);
}

// How many texels the hot air moves the ground's pattern sideways at world texel
// `texel` at `time` (heat_ground): rows of texels sway together in slow waves, by the world, so
// the trembling lies on the ground and stays still as the camera moves; a texel at most.
float heat_wobble(vec2 texel, float time) {
	float w = sin(texel.y * 0.9 + time * 4.0 + floor(texel.x / 11.0) * 1.3) * 0.6 + sin(texel.y * 0.37 - time * 2.2) * 0.5;
	return floor(w * heat_ground * 1.1 + 0.5);
}

// How many texels the hot air moves what stands over the ground sideways (people, animals,
// plants, things): the row of the picture world point `p` is on sways with the ground's
// waves (heat_wobble), all of a thing's row together (`foot` gives the column), the
// most at the ground and less `h` world units up it, to a quarter by 2.5 units.
float heat_sway(vec3 p, vec3 foot, float h, float time) {
	if (heat_ground <= 0.0) {
		return 0.0;
	}
	vec2 t = vec2(floor(screen_plane(foot).x * TEXELS), floor(screen_plane(p).y * TEXELS + 0.001));
	float w = sin(t.y * 0.9 + time * 4.0 + floor(t.x / 11.0) * 1.3) * 0.6 + sin(t.y * 0.37 - time * 2.2) * 0.5;
	return floor(w * heat_ground * 1.1 * clamp(1.0 - h * 0.3, 0.25, 1.0) + 0.5);
}

// How rough the wind makes the water, 0 still .. 1 a gale: ripples in a breeze, waves breaking
// white in a gale, the surf's foam wider. Not from the length of `wind`, whose gusts come and
// go within a second or two, but the water's own (Sky.wave_rough), which goes down well after them.
float wind_rough() {
	return wave_rough;
}

// The surf (WaterMesher.SWASH_REACH): the farthest a wave runs up from the waterline, in
// cells; SWASH_PERIOD the seconds from one wave to the next on a calm sea, down to
// SURF_PERIOD_STORM in a storm (Sky.SURF_PERIOD, SURF_PERIOD_STORM: the clock surf_sea.x
// goes by them); SWASH_BASE how far up the sand the sea always lies, in cells at most (a
// ragged band the waves start from and never go back behind, so they never meet the
// sea's own water in a straight line).
const float SWASH_REACH = 8.0;
const float SWASH_PERIOD = 7.5;
const float SURF_PERIOD_STORM = 4.5;
const float SWASH_BASE = 2.0;
// How far out over the sea the waves are seen coming in, in cells (WaterMesher.SURF_OUT:
// the sea's water this near the surf carries how far out it lies), and how fast they
// come, in cells a second (the rougher the sea, the oftener, so the closer together);
// the waves of a set, the middle ones the biggest; and how many waves' time the sand a
// wave ran over takes to dry at the waterline (surf_wet; less higher up).
const float SURF_OUT = 12.0;
const float SURF_SPEED = 2.5;
const float SURF_SET = 7.0;
const float SURF_DRY = 3.0;

// The seconds from one wave of the surf to the next now (see SWASH_PERIOD).
float surf_period() {
	return mix(SWASH_PERIOD, SURF_PERIOD_STORM, surf_sea.y);
}

// When the waves reach the sand at world point `xz`, in waves: a noise so slow that a
// wave's crest comes in as one long line, a little aslant (far less than across the way
// the waves come, 1 / (SURF_SPEED * surf_period()) a cell), and breaks along the beach.
float surf_offset(vec2 xz) {
	return noise_at(xz / 90.0);
}

// The band of the sand the sea always covers at `xz` (SWASH_BASE): ragged along the
// shore, slowly breathing.
float surf_base(vec2 xz, float time) {
	return SWASH_BASE * (0.45 + 0.55 * noise_at(xz / 4.0 + vec2(time * 0.004, 0.0)));
}

// surf_offset (x) and surf_base (y) at once.
vec2 surf_place(vec2 xz, float time) {
	vec2 n = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		n = vec2(n.y, noise_at(k == 0 ? xz / 90.0 : xz / 4.0 + vec2(time * 0.004, 0.0)));
	}
	return vec2(n.x, SWASH_BASE * (0.45 + 0.55 * n.y));
}

// surf_size by two random numbers: `dice.x` the set's, `dice.y` the wave's own.
float surf_swell(float wave, vec2 dice) {
	float s = sin(3.14159 * (wave - floor(wave / SURF_SET) * SURF_SET + 0.5) / SURF_SET);
	float size = 0.2 + 0.8 * s * s * s * (0.75 + 0.25 * dice.x) + (dice.y - 0.5) * 0.15;
	return clamp(size * (0.85 + 0.45 * surf_sea.y) + 0.2 * surf_sea.y, 0.1, 1.0);
}

// How big wave number `wave` is, 0..1: they come in sets of SURF_SET, the middle ones of
// a set the biggest and a few small ones between sets; a rough sea makes them all bigger,
// in a storm nearly all of them as big as they get.
float surf_size(float wave) {
	return surf_swell(wave, vec2(hash12(vec2(floor(wave / SURF_SET), 3.7)), hash12(vec2(wave, 8.3))));
}

// How far up the sand from the waterline wave number `wave` runs at world texel `tex`,
// in cells (`base` the band the sea always covers there, surf_base): a big wave of a set
// far up, a small one hardly past the band, along the shore as far as a slow noise says,
// its line ragged; never past the sheet (SWASH_REACH).
float surf_peak(vec2 tex, float wave, float base, float time) {
	vec2 xz = tex / TEXELS;
	// Random numbers of the wave's set, of the wave and of the texel on it, and two noises along the shore (see hash12).
	vec3 dice = vec3(0.0);
	vec2 far = vec2(0.0);
	for (int k = 0; k < 3; k++) {
		dice = vec3(dice.yz, hash12(k == 0 ? vec2(floor(wave / SURF_SET), 3.7) : (k == 1 ? vec2(wave, 8.3)
			: vec2(floor(tex.x / 2.0) + floor(tex.y / 2.0), wave))));
		if (k < 2) {
			far = vec2(far.y, noise_at(k == 0 ? xz / 11.0 + wave * 0.29 : xz / 2.5 + vec2(wave * 0.41, time * 0.02)));
		}
	}
	float reach = (SWASH_REACH - SWASH_BASE - 0.5) * surf_swell(wave, dice.xy) * (0.7 + 0.3 * far.x);
	float rag = (far.y - 0.5) * 0.9 + (dice.z - 0.5) * 0.25;
	return base + max(reach + rag, 0.0);
}

// The surf's wave at world texel `tex` at `time` (drawn by water.gdshader over the sheet,
// mirrored in by sprite_mirror.gdshader): how far from the waterline its front is and
// the farthest this wave got (surf_peak), in cells, and the band the sea always covers
// there (`base`); `p` how far through its time the wave is (0..1); `left` how much of the
// foam it leaves behind is still there; `lace`, `fizz` the noise that foam is laid by;
// `wave` which wave it is. Each comes in over the sea first (surf_crest) and reaches the
// band at the start of its time.
void surf_wave(vec2 tex, float time, out float front, out float peak, out float base, out float p, out float left, out float lace, out float fizz, out float wave) {
	vec2 xz = tex / TEXELS;
	vec2 place = surf_place(xz, time);
	float t = surf_sea.x + place.x;
	wave = floor(t);
	p = fract(t);
	base = place.y;
	peak = surf_peak(tex, wave, base, time);
	// Up fast over the first quarter, easing out; back over the rest, easing in.
	float run = p < 0.25 ? 1.0 - (1.0 - p / 0.25) * (1.0 - p / 0.25) : 1.0 - smoothstep(0.25, 1.0, p);
	front = base + (peak - base) * run;
	// How much of the foam the wave leaves behind is still there: all of it as the
	// wave turns, none by the time the next one comes.
	left = p > 0.25 ? 1.0 - smoothstep(0.25, 0.95, p) : 0.0;
	lace = noise_at(xz / 1.6 + vec2(wave * 0.37, 0.0));
	fizz = hash12(tex + wave * 13.0);
}

// How wet the sand is `far` cells up from the waterline at world texel `tex`, 0 dry .. 1
// just run over (surf_wave's `wave`, `p`, `base`): wet as far as this wave (once it has
// turned) and the few before it ran up, each drying over SURF_DRY waves' time after it
// turned, from the top down (the sand low down, which the small waves keep wetting,
// the slowest), so the big waves of a set leave a wet band high up that dries before
// the next set comes.
float surf_wet(vec2 tex, float far, float wave, float p, float base, float time) {
	float wet = 0.0;
	for (int k = 0; k < 4; k++) {
		float age = p - 0.25 + float(k);
		if (age < 0.0) {
			continue;
		}
		if (age > SURF_DRY) {
			break;
		}
		float w = wave - float(k);
		// Too small to have got this far: no need to look closer.
		if (far > base + (SWASH_REACH - SWASH_BASE - 0.5) * surf_size(w) + 0.6) {
			continue;
		}
		float top = surf_peak(tex, w, base, time);
		if (far < top) {
			float dry = SURF_DRY * (0.3 + 0.7 * (1.0 - far / max(top, 0.1)));
			wet = max(wet, 1.0 - smoothstep(0.3 * dry, dry, age));
		}
	}
	return wet;
}

// The waves coming in over the sea to the surf at world texel `tex`, `s` cells from the
// waterline (below 0 out at sea, from SURF_OUT in, up to the band of the sand the sea
// always covers): each comes in as a white comb, a line of white texels from far out,
// thicker and whiter as it nears, its back a little lighter and its face in front darker;
// breaks where the water gets shallow (a big wave of a set farther out, the more so in a
// storm) into a band of white water that rolls on in to the sand and runs up it
// (surf_wave: the same wave), and leaves lace behind on the water that dissolves before
// the next. `white`: 1 the white water, below it the thinner foam of its lace (0 none);
// `lift`: how much lighter (above 0) or darker (below) the water is. `bayer` dithers
// between the shades.
void surf_crest(vec2 tex, float s, float time, float bayer, float clear, out float white, out float lift) {
	white = 0.0;
	lift = 0.0;
	vec2 xz = tex / TEXELS;
	// The band's ragged edge shapes the crests only near it: farther out they come in as
	// long lines.
	float base = s > -4.0 ? surf_base(xz, time) : SWASH_BASE * 0.72;
	if (s > base) {
		return;
	}
	float rough = surf_sea.y;
	float run = SURF_SPEED * surf_period();
	float b = mix(SWASH_BASE * 0.72, base, smoothstep(-4.0, -0.5, s));
	float q = surf_sea.x + surf_offset(xz) + (b - s) / run;
	float wave = floor(q);
	// How far behind the crest of the wave that passed last this lies, and in front of
	// the next one's, in texels; where each crest is now, in cells from the waterline.
	float u = fract(q) * run * CELL_TEXELS;
	float a = (1.0 - fract(q)) * run * CELL_TEXELS;
	float size = surf_size(wave);
	float next = surf_size(wave + 1.0);
	float crest = s + u / CELL_TEXELS;
	float came = s - a / CELL_TEXELS;
	// Where each breaks: the bigger, the farther out.
	float br = b - 0.8 - (3.2 + 2.5 * rough) * size;
	float br_next = b - 0.8 - (3.2 + 2.5 * rough) * next;
	// How far each has stood up while it has not broken yet: hardly at all far out,
	// the most just before it breaks.
	float near = smoothstep(-SURF_OUT, br, crest);
	float rise = size * near * step(crest, br);
	float rise_next = next * smoothstep(-SURF_OUT, br_next, came) * step(came, br_next);
	float fizz = hash12(tex + wave * 17.0);
	// Over clear shallows (`clear` 1) a crest lightened the pale water to a white line
	// across a whole reef (the user 2026-12-20): there it shows only just before it breaks.
	float comb = mix(1.0, smoothstep(0.75, 0.95, near), clear);
	rise *= comb;
	rise_next *= mix(1.0, smoothstep(0.75, 0.95, smoothstep(-SURF_OUT, br_next, came)), clear);
	if (u < 1.0 + floor(rise * (1.5 + rough)) && rise > 0.05) {
		// Far out only the lighter swell; the white texels come as it nears its break.
		white = fizz < (rise * 1.3 - 0.05) * smoothstep(0.55, 0.85, near) ? 1.0 : 0.0;
		lift = 0.9 * rise;
	} else if (u < 6.0 && rise > 0.05) {
		lift = 0.4 * rise * step(bayer, 1.0 - u / 6.0);
	}
	if (a < 2.0 && rise_next > 0.05) {
		lift = -0.5 * rise_next;
	}
	if (crest >= br && s >= br - 0.1) {
		// The last wave broke: white water, wider in a burst as it breaks, the bigger the
		// wave and the rougher the sea, its back torn; lace behind it, thinning as it
		// gets older.
		float since = crest - br;
		float band = (2.0 + 3.0 * size) * (1.0 + rough) + 4.0 * size * (1.0 - smoothstep(0.0, 1.5, since));
		float rag = noise_at(xz / 1.3 + vec2(wave * 0.53, 0.0));
		float edge = band + (rag - 0.5) * 5.0;
		// Where the band runs thinner than a few texels it drew a thin dashed white line
		// rolling across a wide reef (the user 2026-12-20): there it has gone to lace.
		if (u < edge && edge > 4.5) {
			white = max(white, u < edge - 1.5 || fizz > 0.3 ? 1.0 : 0.6);
		} else {
			float age = u / (run * CELL_TEXELS);
			float lace = noise_at(xz / 1.7 + vec2(wave * 0.37, 0.0));
			float thin = (0.1 + 0.06 * rough) * size * (1.0 - smoothstep(0.1, 0.7, age));
			if (abs(lace - 0.5) < thin && fizz < 0.5 + 0.5 * thin / 0.16) {
				white = max(white, 0.8);
			}
		}
	}
}

// Whether the foam a wave left on the sand behind it is at `far` cells from the
// waterline (see surf_wave): a line along where it reached and lace between, breaking
// up into fewer and fewer bubbles as it dissolves.
bool surf_left_foam(float far, float peak, float left, float lace, float fizz) {
	bool line = peak - far < 5.0 / CELL_TEXELS;
	return line ? fizz < 0.35 + 0.65 * left : abs(lace - 0.5) < 0.1 * left && fizz < 0.4 + 0.6 * left;
}
