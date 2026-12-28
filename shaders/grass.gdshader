// Ground plants standing on the ground (MultiMesh, see foliage.gd and
// PixelTextures.build_plants): grass tufts coloured from the ground texture under them,
// lighter at the tips, in three tiers (low, the ordinary tufts, tall meadow grass), and
// plants in their own colours: flowers, ears of dry grass, reeds and low herbs, moss and
// mushrooms in the shade of the crowns, glowing mushrooms that shine at night with
// spores rising from them (single texels carried up, see foliage.gd). Tips
// sway with the wind in whole pixels and bend away from the player; a tall meadow
// waves as one; where someone walked they lie trodden down a while (trample.gd).
// Tufts sink under snow; the ordinary tufts are thinned by the ground
// patches (see ground_patch), flowers show on the lush patches, reeds stand at the
// water, and all of them stand up again around fires.
// INSTANCE_CUSTOM: x = plant 0..28 (and the mods' after them), y = brightness, z = sway phase and thinning draw,
// w = the shift aside of a card of a wide plant, or the height of tall grass, or FOOT_MARK for a plant round a
// tree's foot (foliage.gd).
// About half the plants are drawn mirrored left to right, by where they stand (mirrored): the same for every player;
// not a mod's plant whose picture has its light drawn on one side (Plants `mirror: false`).
shader_type spatial;
render_mode world_vertex_coords, cull_disabled;
// Grass, flowers and ears are low: the player's silhouette does not show behind them
// (see sprite_xray).
stencil_mode write, compare_always, 2;

#define FOG_WAYS
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/lamp_shadows.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"

global uniform sampler2D terrain_atlas : filter_nearest SRGB_HINT;
uniform sampler2D plant_texture : filter_nearest;
// 0 by day, 1 at night (sky.gd): how much the glowing mushrooms shine.
global uniform float night_glow;
// The light of lava and crystals on each column of land (GlowSkin), its level in a, and what is left of it under the open
// sky, 0 with none of them near.
global uniform sampler2D glow_map : filter_nearest;
global uniform float glow_open;
// As glow_skin.gdshader.
const float GLOW_FULL = 2.1;
// How far the mushrooms that come up after rain have grown, 0..1 (Clock.shrooms, sky.gd).
global uniform float shrooms;
// How far autumn's wave of mushrooms has come, 0..1 (Clock.autumn_wave, sky.gd).
global uniform float autumn_shrooms;
// How far the plants of the rare phenomena that run have come, 0..1 (Calendar.bloom, sky.gd): the steppe in bloom.
global uniform float phenomenon_bloom;
// The way over the ground (x east, y south) the heads of the plants that turn after the sun face (Sky.heads_way).
global uniform vec2 sun_heads;

// The plants in a row of the plants' texture (PixelTextures.PLANT_ROW).
const int PLANT_ROW = 256;
const float WIDTH = 0.5;
const float HEIGHT = 1.5;
// The flowers of spring and of autumn after all the others (PixelTextures.season_flowers, main_scene.gd), four of
// each; summer's are the engine's own (FLOWER).
uniform float season_flowers = 34.0;
// Which flowers bloom (Sky.flower_season): -1 none, 0 spring's, 1 summer's, 2 autumn's; between two, that share of
// the plants has turned to the next.
global uniform float flower_season;
const int GRASS_TOP = 3;
// Kinds of plant by their index in the texture.
const int GRASS = 0;
const int FLOWER = 1;
const int EAR = 2;
const int REED = 3;
const int HERB = 4;
const int LOW = 5;
const int TALL = 6;
const int MOSS = 7;
const int MUSHROOM = 8;
const int GLOW = 9;
const int SPORE = 10;
const int HALO = 11;
// The mods' own plants (Grass.CUSTOM), drawn as their pictures are.
const int CUSTOM = 12;
// The low dense carpets of a moss ground (Grass.CARPET) and of the moss on stone tops
// (Grass.STONE_CARPET, kept on the moss's patches as world.gdshader draws them).
const int CARPET = 13;
const int STONE_CARPET = 14;
// A halo's card is this much larger than the others (foliage.gd scales it).
const float HALO_SCALE = 2.5;
// A plant lying flat on the water shows the lower FLAT_ROWS rows of its picture.
const float FLAT_ROWS = 16.0;
// How tall a plant is for a fire's, a torch's or a lamp's real shadow (see vertex()): its shadow ends near it.
const float OMNI_TALL = 0.6;
// A plant round a tree's foot (foliage.gd FOOT_MARK).
const float FOOT_MARK = 100.0;
const vec3 GLOW_COLOR = vec3(0.35, 0.95, 0.8);
// How long a spore takes to rise and how high it goes, in seconds and world units.
const float SPORE_TIME = 9.0;
const float SPORE_RISE = 1.1;

// The morning's dew (Sky.dew): how much of it lies, 0..1, and how bright the sun in it is, 0..1.
global uniform vec2 dew;
// The plants in the snow that lies all year on the heights (snow_line): the share of the tufts and flowers buried in it
// whole, how many texels of the rest are under it (from, to), and how much paler their colour is, at the top and at the snow.
const float PEAK_BURIED = 0.3;
const vec2 PEAK_DEEP = vec2(1.0, 3.0);
const vec2 PEAK_PALE = vec2(0.1, 0.5);
// How many texels over the snow a plant is as pale as at it, going up to the top's.
const float PEAK_RIME = 5.0;
// The share of the tips with snow on them, and its colour (snow_color of world.gdshader).
const float PEAK_TIPS = 0.1;
const vec3 PEAK_COLOR = vec3(0.7, 0.74, 0.81);
const vec3 DEW_COLOR = vec3(0.84, 0.94, 1.0);
// The share of the blades' tips with a drop on them, and how much paler the wet grass is.
const float DEW_DROPS = 0.5;
const float DEW_SHEEN = 0.26;

varying vec3 root;
// Phone GPUs have few varyings (MAX_VARYINGS in tools/lint.py), each a slot however small,
// so the plant's small ones share vec4s, named by the defines below (REND-106).
// Where the fog over the plant is taken from: its root, or FOG_AHEAD in front of the tree
// for a plant round a tree's foot (on the trunk's column the trunk's top is taken for
// ground and the plant stood clear of the fog); and how hard the gust under the plant
// blows, 0..1, for the light on its tips (gust).
varying vec4 fog_gust;
#define fog_root fog_gust.xyz
#define gust fog_gust.w
varying flat vec3 custom;
// The snow on it (under 0 in the snow of the heights: how many texels of it are under, and after the point how thick the
// snow lies), the open sky over it, how far a spore is through its rise, 0..1
// (life), and the plant's column in the texture: its own, or its other look's
// (looks_texel; plant_column).
varying flat vec4 plant_here;
#define snow_here plant_here.x
#define sky plant_here.y
#define life plant_here.z
#define plant_column plant_here.w
varying flat int kind;
varying float clouds;
// How much brighter a torch or a fire lights this than sea_bright left its colour (sea_undo).
varying vec3 lamp_gain;
// Someone this close (world units) folds a shy plant (Plants `looks`).
const float SHY_REACH = 0.9;
// How many ways round a plant whose head turns after the sun is drawn (Plants.SUN_VIEWS), and how far apart in time the
// plants of a field turn, as a share of the time from one way to the next.
const float SUN_VIEWS = 16.0;
const float SUN_APART = 0.9;

// Gusts run over the plants in patches along the wind (wind_wave) at GUST_SPEED units a second: GUST_SIZE and GUST_RAGS
// are how far the noise of the patches and of the smaller ones at their edges, going at GUST_SLOW, is stretched along
// the wind and across it (a patch is about a third of it); a gust begins where the noise is over GUST_EDGE.x and blows
// its hardest over GUST_EDGE.y. Under a gust the tips lean downwind by GUST_BEND pixels plus GUST_WIND a unit of wind
// (at most GUST_MAX) and catch the light, GUST_LIGHT brighter at the tip.
const float GUST_SPEED = 3.2;
const float GUST_SLOW = 2.1;
const vec2 GUST_SIZE = vec2(30.0, 52.0);
const vec2 GUST_RAGS = vec2(16.0, 22.0);
const vec2 GUST_EDGE = vec2(0.42, 0.92);
const float GUST_BEND = 2.0;
const float GUST_WIND = 1.1;
const float GUST_MAX = 3.0;
const float GUST_LIGHT = 0.3;
// A field is no carpet: a plant of a crop stands lower than the tallest by up to CROP_LOW of its picture, by chance and
// more so in the poorer spots of the field (straw is cut off at its foot, its ears stay whole; what bears at its root is
// squeezed); LAGGARDS of the young ones are a stage behind; and grown straw lies laid over in places, where a patch of noise is over LAID.x, wholly over LAID.y.
const float CROP_LOW = 0.3;
const float LAGGARDS = 0.12;
// The share of the plain grass left on the LCD looks.
const float LCD_TUFTS = 0.06;
const vec2 LAID = vec2(0.72, 0.84);
// How far the tips of laid straw lean over, in texels, and how much lower it stands.
const float LAID_OVER = 9.0;
const float LAID_DOWN = 0.3;
// (How hard the gust under the plant blows: `gust`, in fog_gust above.)

// The gusts at world point `p` running along the way at angle `a`: patches of noise longer across the wind than along
// it, and smaller ones going slower that eat at their edges, so no two gusts are of a size, they come at odd times and
// change as they go, with calm between them (even waves showed as stripes on a garden's beds).
float gust_along(vec2 p, float a, float time) {
	vec2 dir = vec2(cos(a), sin(a));
	float s = dot(p, dir);
	float c = dot(p, vec2(-dir.y, dir.x));
	float big = noise_at(vec2(s - time * GUST_SPEED, c) / GUST_SIZE);
	float small = noise_at(vec2(s - time * GUST_SLOW, c) / GUST_RAGS + vec2(0.37, 0.61));
	return smoothstep(GUST_EDGE.x, GUST_EDGE.y, big + (small - 0.5) * 0.4);
}

// How hard a gust blows at world point `p`, 0..1. The gusts run along the nearest of 8
// fixed ways to the wind's, crossfaded near halfway between two: a pattern turned by
// the wind's own angle would swing about the world's origin as the wind veers.
float wind_wave(vec2 p, float time) {
	float a = length(wind) > 0.05 ? atan(wind.y, wind.x) : 0.6;
	float way = a / 0.78539816;
	float lo = floor(way);
	float k = smoothstep(0.35, 0.65, way - lo);
	float g = 0.0;
	if (k < 1.0) {
		g += gust_along(p, lo * 0.78539816, time) * (1.0 - k);
	}
	if (k > 0.0) {
		g += gust_along(p, (lo + 1.0) * 0.78539816, time) * k;
	}
	return g;
}

#include "res://shaders/trample.gdshaderinc"

// How much darker the grass of a trail's lane is where it lies lowest (trodden).
const float LANE_SHADE = 0.2;

int kind_of(int plant) {
	if (plant >= 34) {
		return CUSTOM;
	}
	if (plant >= 30) {
		return plant < 32 ? CARPET : STONE_CARPET;
	}
	if (plant >= 22) {
		return plant < 24 ? MOSS : (plant < 26 ? MUSHROOM : (plant < 28 ? GLOW : (plant < 29 ? SPORE : HALO)));
	}
	return plant < 4 ? GRASS : (plant < 8 ? FLOWER : (plant < 10 ? EAR : (plant < 12 ? REED : (plant < 14 ? HERB : (plant < 18 ? LOW : TALL)))));
}

// Whether the plant rooted at `p` is drawn mirrored left to right: by its place in the world, in 1/16 of a unit, so
// the plants of one bed (each its own root) differ while the cards of a wide plant (one root) stay one picture.
bool mirrored(vec3 p) {
	return hash12(floor(p.xz * 16.0) + 0.5) < 0.5;
}

// The corner of plant `v` in the plants' texture, laid out in rows of PLANT_ROW (PixelTextures.plant_at).
ivec2 plant_at(int v) {
	return ivec2((v % PLANT_ROW) * 8, (v / PLANT_ROW) * 25);
}

// How late the plants of a rare phenomenon of column `col` come up, 0..1: the same hash of whole numbers as
// Clock.bloom_place.
float bloom_place(vec2 col) {
	uint h = (uint(int(col.x)) * 73856093u) ^ (uint(int(col.y)) * 19349663u);
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h >> 16u) & 1023u) / 1023.0;
}

// Where the point is in the picture, for the dither of the light rings (light_texel).
varying vec2 light_xz;
// Where the point is drawn (sheared), to tell which light shines on it (light_hidden).
varying vec3 drawn;

void vertex() {
	custom = INSTANCE_CUSTOM.xyz;
	kind = kind_of(int(custom.x + 0.5));
	root = VERTEX - vec3((UV.x - 0.5) * WIDTH, (1.0 - UV.y) * HEIGHT, 0.0) * (kind == HALO ? HALO_SCALE : 1.0);
	fog_root = root;
	// A halo and a spore are drawn without the picture; a mirrored wide plant's cards swap sides too (`aside`).
	// A mod's plant with a light drawn on one side keeps it (Plants `mirror: false`, the third looks texel's green).
	bool flip = kind != HALO && kind != SPORE && mirrored(root)
		&& !(kind == CUSTOM && texelFetch(plant_texture, plant_at(int(custom.x + 0.5)) + ivec2(2, 24), 0).g > 0.5);
	float aside = flip ? -INSTANCE_CUSTOM.w : INSTANCE_CUSTOM.w;
	bool lying = kind == CUSTOM && texelFetch(plant_texture, plant_at(int(custom.x + 0.5)) + ivec2(2, 24), 0).r > 0.5;
	if (lying) {
		// A plant floating on the water (Plants `grows: water`, water lilies): its card lies
		// flat on the surface, the lower FLAT_ROWS rows of its picture FLAT_ROWS texels deep,
		// a hair over the water (a little more for each, so two that overlap do not
		// flicker), drifting a texel to and fro.
		// Where a swimmer or a boat passed (Trample.part) it glides aside, up to PART_TEXELS, and
		// floats back slowly as the stamp ages (trodden).
		float drift = round(sin(game_time * 0.35 + custom.z * 6.28) * 0.7) / TEXELS;
		vec2 parted = round(trodden(root, true).xy * PART_TEXELS) / TEXELS;
		VERTEX = root + vec3((UV.x - 0.5) * WIDTH + aside + drift + parted.x, 0.02 + custom.z * 0.02,
			(UV.y - 0.5) * FLAT_ROWS / TEXELS + parted.y);
		sky = roofed(root.xz, root.y) ? 0.0 : 1.0;
		snow_here = 0.0;
		life = 0.0;
		gust = 0.0;
		plant_column = float(int(custom.x + 0.5));
	} else {
		// A plant drawn as cards side by side (a sapling, Plants `across`): each stands on the
		// plant's root, shifted aside, so all face the view and sway as one picture.
		// Tall grass takes the 4th float as its height instead (foliage.gd): lower toward a
		// meadow's rim, in whole texels of the card.
		if (kind == TALL) {
			float tall_h = INSTANCE_CUSTOM.w > 0.0 ? round(INSTANCE_CUSTOM.w * 24.0) / 24.0 : 1.0;
			VERTEX.y = root.y + (VERTEX.y - root.y) * tall_h;
		} else if (INSTANCE_CUSTOM.w > FOOT_MARK * 0.5) {
			// A plant round a tree's foot (foliage.gd _foot_grass) stands where it is in the world; its fog is the
			// tree's, in front of it (on the trunk's column fog_at takes the trunk's top for ground).
			fog_root = root - vec3(view_up.x, 0.0, view_up.y) * FOG_AHEAD;
		} else {
			VERTEX.x += aside;
		}
		// The quad is as tall as the tall grass; the other plants fill two thirds of it, so
		// their tips bend as far as tall tips do.
		plant_column = float(int(custom.x + 0.5));
		// A crop sown (its fourth texel, PixelTextures.crop_texel: red how tall its picture is, 0 for no crop, green 1 for
		// grown straw, blue 1 for a growing stage) and the wild ears: each stands a texel or a few lower than the tallest,
		// lower together on the poorer patches of a field; here and there one is a stage behind the rest.
		vec4 sown = kind == CUSTOM ? texelFetch(plant_texture, plant_at(int(custom.x + 0.5)) + ivec2(3, 24), 0)
			: (kind == EAR ? vec4(0.7, 1.0, 0.0, 1.0) : vec4(0.0));
		vec2 laid = vec2(0.0);
		if (sown.r > 0.0) {
			float own = fract(custom.z * 17.3);
			float low = clamp(own * 0.7 + (0.62 - ground_patch(root.xz, 31.0)) * 1.8, 0.0, 1.0);
			low = floor(sown.r * 24.0 * CROP_LOW * low + 0.5) / 24.0;
			VERTEX.y = root.y + (VERTEX.y - root.y) * (1.0 - low);
			if (sown.b > 0.5 && fract(custom.z * 29.7) < LAGGARDS) {
				plant_column -= 1.0;
			}
			if (sown.g > 0.5) {
				UV.y *= 1.0 - low;
				// All of a patch lies one way, turning a little across it.
				float way = TAU * 2.0 * noise_at(floor(root.xz) / 90.0 + 0.31);
				float flat_here = smoothstep(LAID.x, LAID.y, ground_patch(root.xz, 47.0));
				laid = vec2(cos(way), sin(way)) * flat_here * (0.7 + 0.3 * own);
				VERTEX.y = root.y + (VERTEX.y - root.y) * (1.0 - LAID_DOWN * round(flat_here * 4.0) / 4.0);
			}
		}
		float tip = (1.0 - UV.y) * (kind == TALL ? 1.0 : 1.5);
		// Moss and mushrooms are too stiff to sway; the mods' own plants (clover, ferns,
		// crops on the beds, saplings) sway as far as their `sway` says (PixelTextures.sway_texel).
		if (kind == CUSTOM) {
			tip *= texelFetch(plant_texture, plant_at(int(custom.x + 0.5)) + ivec2(1, 24), 0).r * 2.0;
		} else if (kind >= MOSS) {
			tip = 0.0;
		}
		// Each blade flutters a little on its own; the gusts (wind_wave) lay the tips
		// downwind together as they roll over, so the wind runs over a meadow or a field of
		// ears in patches. Tall blades bend farther.
		float reach = kind == TALL ? 1.7 : 1.0;
		float strength = length(wind);
		vec2 downwind = strength > 0.05 ? wind / strength : vec2(0.0);
		float g = tip > 0.0 ? wind_wave(root.xz, game_time) : 0.0;
		float lean = g * min(GUST_BEND + strength * GUST_WIND, GUST_MAX) * reach;
		float sway = sin(game_time * 2.1 + root.x * 0.9 + root.z * 0.5 + custom.z * 6.28) * (0.35 + strength * 0.5) * reach
			+ wind.x * 1.2 * reach + downwind.x * lean;
		vec2 away = root.xz - player_pos.xz;
		float d = length(away);
		if (d < 0.6 && abs(root.y - player_pos.y) < 0.6) {
			sway += sign(away.x + 0.001) * 2.0 * (1.0 - d / 0.6) + 0.5 * sign(away.x);
		}
		// Where someone walked the plant lies over the way it was pushed and lower, swaying
		// less, and stands up again (trodden); a stiff one (tip 0: moss, a cactus) does not.
		// A tuft is asked at its foot too: the lane of a trail is darker all of its height.
		bool tuft = kind == GRASS || kind == LOW || kind == TALL;
		vec3 trod = tip > 0.0 || tuft ? trodden(root, false) : vec3(0.0);
		float lying = length(trod.xy);
		float free = max(1.0 - lying, 0.0);
		sway *= free;
		lean *= free;
		gust = g * free * min(1.0, tip);
		if (tuft) {
			custom.y *= 1.0 - LANE_SHADE * trod.z;
		}
		float bend = min(tip, 1.5);
		VERTEX.x += round(sway) / TEXELS * tip + round(trod.x * 5.0) / TEXELS * bend;
		VERTEX.z += round(trod.y * 5.0) / TEXELS * bend;
		VERTEX.y = root.y + (VERTEX.y - root.y) * (1.0 - round(lying * 4.0) * 0.16);
		VERTEX.xz += round(laid * LAID_OVER * (1.0 - lying)) / TEXELS * (1.0 - UV.y);
		// In the heat over sand and the sea a plant sways aside with the air, its foot most (heat_sway).
		float up = (1.0 - UV.y) * HEIGHT;
		VERTEX.x += heat_sway(vec3(VERTEX.x, root.y + up, VERTEX.z), root, up, game_time) / TEXELS;
		// A wind from the north or the south lays the tips over that way a little.
		VERTEX.z += round(wind.y * 1.2 * reach + downwind.y * lean) / TEXELS * tip;
		// Plants under a roof or an overhang see no snow and no rain, and in the dithered rim
		// on the open side of its edge (roof_rim) no snow, as the ground there.
		sky = roofed(root.xz, root.y) ? 0.0 : 1.0;
		float snow_sky = sky;
		if (sky > 0.0 && snow_amount > 0.0 && roof_rim(root.xz, root.y, fract(custom.z * 7.31))) {
			snow_sky = 0.0;
		}
		if (sky <= 0.0 && wetness > 0.0 && roof_cover(root.xz, root.y) < wet_edge(root.xz, fract(custom.z * 7.31))) {
			// Under a roof, but by its edge, where the rain comes in: wet as the ground there.
			sky = 0.5;
		}
		snow_here = snow_sky * snow_cover(root.xz, snow_amount) * (1.0 - warm_spot(root, custom.z));
		// Tufts and herbs sink under the snow, reeds, ears and the crops on the beds (the third looks texel's
		// blue 1) poke out of it; a plant whose berries show over the snow (blue 0.5, Plants `snow_berries`:
		// cranberries) sinks less.
		float snowy = kind == CUSTOM ? texelFetch(plant_texture, plant_at(int(custom.x + 0.5)) + ivec2(2, 24), 0).b : 0.0;
		bool crop = snowy > 0.75;
		bool over_snow = snowy > 0.25 && !crop;
		float sink = kind == REED || crop ? 0.3 : (kind == EAR || over_snow ? 0.5 : 0.9);
		VERTEX.y = root.y + (VERTEX.y - root.y) * (1.0 - snow_here * sink);
		// In the snow of the heights, thick all year, a plant stands to its waist, more or less of it, and most tufts and
		// flowers are buried. Cards of one plant share its root, so they go together. Not a crop (its bed is built: no
		// snow lies on it) nor a reed (it stands in water), nor on a spot the wind swept bare (world.gdshader `swept`).
		if (root.y > snow_line && snow_sky > 0.0 && !crop && kind != REED && kind != EAR) {
			float peak = clamp((root.y - snow_line) / (2.0 * CELL), 0.0, 1.0) * land_of(floor(root.xz / CELL)).g
				* (1.0 - warm_spot(root, custom.z));
			if (peak > 0.0 && ground_patch(root.xz, 5.0) > 0.07) {
				float own = hash12(floor(root.xz * TEXELS) + 41.0);
				bool small = kind == MOSS || kind >= CARPET;
				if (kind != CUSTOM && own < peak * (small ? 1.0 : PEAK_BURIED)) {
					VERTEX = root;
				} else {
					float under = floor(mix(PEAK_DEEP.x, PEAK_DEEP.y, fract(own * 13.7)) * peak * (kind == TALL ? 2.0 : 1.0) + 0.5);
					VERTEX.y = root.y + (VERTEX.y - root.y) * (1.0 - under / 24.0);
					UV.y *= 1.0 - under / 24.0;
					if (snow_here < 0.5) {
						snow_here = -under - 0.99 * peak;
					}
				}
			}
		}
		// The dew on it (in `life`, a spore's alone otherwise): none under a roof or by a fire, and shaken off where
		// someone has just walked.
		life = dew.x > 0.0 && (kind < MUSHROOM || kind == CUSTOM || kind >= CARPET)
			? dew.x * sky * (1.0 - warm_spot(root, custom.z)) * (1.0 - smoothstep(0.02, 0.3, length(trod))) : 0.0;
		if (kind == SPORE) {
			// A spore drifts up from its mushroom, wavering, and starts again from it.
			life = fract(game_time / SPORE_TIME + custom.z * 7.3);
			float t = game_time * 0.7 + custom.z * 40.0;
			VERTEX += vec3(round(sin(t) * 2.0 * life) / TEXELS, life * SPORE_RISE, round(cos(t * 0.8) * 1.5 * life) / TEXELS);
		}
		if (kind == FLOWER) {
			// The season's set (Sky.flower_season), each plant turning to the next on a day of its own.
			int set = int(floor(flower_season + fract(custom.z * 13.7)));
			if (set < 0) {
				VERTEX = root;
			} else if (set != 1) {
				plant_column = season_flowers + float(min(set, 2) / 2 * 4) + plant_column - 4.0;
			}
		}
		if (kind == CUSTOM) {
			// A plant that looks some other way at times (PixelTextures.looks_texel): folded
			// while the player stands by (a mimosa), open at night, each a little sooner or
			// later than the next (an evening primrose).
			vec4 looks = texelFetch(plant_texture, plant_at(int(plant_column)) + ivec2(0, 24), 0);
			bool near = length(root.xz - player_pos.xz) < SHY_REACH && abs(root.y - player_pos.y) < 1.0;
			if ((looks.r > 0.5 && near) || (looks.g > 0.5 && night_glow > 0.2 + 0.6 * custom.z)) {
				plant_column += floor(looks.b * 255.0 + 0.5);
			}
			if (looks.r > 0.1 && looks.r < 0.4) {
				// A head that turns after the sun (a sunflower): the way it is drawn that faces there as seen from here,
				// each plant a little sooner or later than the next. A plant drawn mirrored shows the other side's.
				float way = atan(dot(sun_heads, vec2(-view_up.y, view_up.x)), -dot(sun_heads, view_up));
				float view = floor(way / TAU * SUN_VIEWS + 0.5 + (custom.z - 0.5) * SUN_APART);
				plant_column += mod(flip ? -view : view, SUN_VIEWS) * floor(looks.b * 255.0 + 0.5);
			}
			if (looks.a > 0.75 || (looks.a > 0.03 && looks.a < 0.375)) {
				// It comes up only after rain (or in autumn's wave: alpha 0.25; or with a rare phenomenon: 16 of 255),
				// each column a little later than the next, and grows in four steps (the same sum as Clock.shroom_size;
				// none under 0.15 of it).
				vec2 col = floor(root.xz / CELL);
				float late = fract(col.x * 0.7548777 + col.y * 0.5698403);
				float wave = looks.a > 0.75 ? shrooms : autumn_shrooms;
				if (looks.a < 0.125) {
					late = bloom_place(col);
					wave = phenomenon_bloom;
				}
				float size = clamp((wave - 0.7 * late) / 0.3, 0.0, 1.0);
				size = size < 0.15 ? 0.0 : ceil(size * 4.0) / 4.0;
				VERTEX = root + (VERTEX - root) * size;
			}
		}
		if (tuft && chipped(root)) {
			// A tuft rooted where wood chips lie is gone (Tracks.chips).
			VERTEX = root;
		}
		if (!IN_SHADOW_PASS) {
			VERTEX = stand_tall(face_view(VERTEX, root), root);
		} else {
			// A plant's shadow («realistic» shadows, ChunkStreamer._caster_twin) falls only from a fire, a torch or a
			// lamp with a real shadow (the sun's map leaves its twin out, Sky.SUN_CASTERS): the card turned about its
			// root to face the light (turned to the camera, seen side on from a fire beside it, it threw a thin line).
			vec2 to = INV_VIEW_MATRIX[3].xz - shear(root).xz;
			if (dot(to, to) > 1e-6) {
				vec2 side = normalize(vec2(to.y, -to.x));
				VERTEX.xz = root.xz + side * (VERTEX.x - root.x);
			}
		}
	}
	VERTEX = shear(VERTEX + warped(root) - root);
	if (IN_SHADOW_PASS) {
		// What stands higher than the light is laid at its height (as the trees' casters, OMNI_ROOF): seen edge-on
		// from it, it throws no shadow up onto nothing. Below it, a plant casts only its lower OMNI_TALL (user
		// 2026-12-07: the tufts' shadows from a fire ran long rays to the edge of its light).
		VERTEX.y = min(VERTEX.y, min(INV_VIEW_MATRIX[3].y + 0.02, root.y + OMNI_TALL));
		if (kind != TALL && kind != EAR) {
			// Only the tall grass and the ears cast (user 2026-12-10): the low tufts, flowers, reeds and herbs fold
			// to a point.
			VERTEX = vec3(0.0);
		}
	}
	light_xz = VERTEX.xz;
	drawn = VERTEX;
	NORMAL = vec3(0.0, 1.0, 0.0);
	if (flip) {
		UV.x = 1.0 - UV.x;
	}
}

// A field is darker and lighter by turns.
vec3 field_tone(vec2 xz) {
	return mix(vec3(0.89, 0.92, 0.86), vec3(1.02, 1.0, 0.98), smoothstep(0.3, 0.7, ground_patch(xz, 11.0)));
}

void fragment() {
	// A plant's shadow is cast by every other texel of its card, in a checker: the shadow map's soft edge
	// (PCF) blends it into a lighter shade than a tree's (user 2026-12-07: «тени трав сделать слабее»).
	if (IN_SHADOW_PASS) {
		vec2 tx = floor(UV * vec2(8.0, 24.0));
		if (mod(tx.x + tx.y, 2.0) > 0.5) {
			discard;
		}
	}
	// Glowing mushrooms, their spores and halo glow at night, and always deep down where
	// no daylight comes (a mushroom cave).
	float dark_glow = max(night_glow, 1.0 - sea_bright(root.y));
	// A row of the texture is a texel taller than the plants (the looks of the columns).
	ivec2 corner = plant_at(int(plant_column + 0.5));
	bool lying = kind == CUSTOM && texelFetch(plant_texture, corner + ivec2(2, 24), 0).r > 0.5;
	vec2 at = lying ? vec2(UV.x * 8.0, 24.0 - FLAT_ROWS + UV.y * FLAT_ROWS) : UV * vec2(8.0, 24.0);
	// The texel is taken by its number and never outside the plant's own picture. A gust lays the tips over by a pixel
	// and a half, so the top edge of a card often runs through the very middles of a row of pixels, where UV comes out
	// a hair under 0: texture(), which repeats, took the last row of the texture there, the looks of other plants, and
	// drew black and violet dots over the meadows (v0.6.1700). The 0.002 gives a point on the border of two texels to
	// the same one always: by its rounding alone it went now to one, now to the other, and the grass shimmered as the
	// camera moved.
	ivec2 px = clamp(ivec2(floor(at + 0.002)), ivec2(0), ivec2(7, 23));
	vec4 m = texelFetch(plant_texture, corner + px, 0);
	// Plants are too small to show above the cut (in the open cave view, only in front
	// of the player). (A halo is drawn without the texture.)
	if ((m.a < 0.5 && kind != HALO) || gone_above(root)) {
		discard;
	}
	float patch = ground_patch(root.xz, 0.0);
	bool bare = bare_at(root.xz, patch);
	vec3 col;
	if (kind == GRASS || kind == LOW || kind == TALL) {
		// No tufts on bare spots, except that a tall meadow grows over them. The
		// ordinary tufts are thinned by the patch, about half of them on a plain
		// meadow, so the ground shows between them; low and tall grass is placed by
		// its tier and stays as placed.
		if ((bare && kind != TALL) || snow_here > 0.85 || (kind == GRASS && custom.z > patch * 1.1 - 0.05)) {
			discard;
		}
		ivec2 t = tile_mirror(ivec2(floor(fract(root.xz) * TEXELS)), floor(root.xz));
		vec3 ground = texture(terrain_atlas, atlas_uv(GRASS_TOP, vec2(t))).rgb;
		// Tall blades run from a shaded base to a lit tip.
		float light = kind == TALL ? mix(0.66, 1.12, m.r) : mix(0.76, 1.1, m.r);
		col = wither(ground * grass_tint * biome_tint(GRASS_MATERIAL, root.xz) * grass_variation(root.xz)) * light * custom.y;
		// Each tall blade has a shade of its own (green of the mask): darker and bluer, or
		// lighter and yellower, so the blades of a tuft read apart.
		if (kind == TALL) {
			col *= mix(vec3(0.84, 0.88, 0.92), vec3(1.12, 1.1, 0.9), m.g);
		} else {
			// A tuft trodden down where a print lies under it (tracks.gd) is darkened like the ground before the fog
			// falls on it; the lit lip of a print is the ground's alone.
			col *= min(footprint(vec3(root.x + (UV.x - 0.5) * WIDTH * (mirrored(root) ? -1.0 : 1.0), root.y, root.z)), vec3(1.0));
		}
	} else if (kind == FLOWER) {
		// Flowers bloom on the lush patches and are gone under the first snow, and
		// one by one as the grass withers (none in the withered winter grass); spring's
		// come up through last year's straw as the snow goes.
		bool spring = plant_column >= season_flowers && plant_column < season_flowers + 4.0;
		if (bare || patch < 0.5 || snow_here > 0.3 || (!spring && grass_wither > 0.5 + 0.45 * hash12(floor(root.xz * 4.0)))) {
			discard;
		}
		col = m.rgb * custom.y;
	} else if (kind == EAR) {
		// Ears are placed in fields on fertile ground (foliage.gd) and poke out of
		// the early snow.
		if (bare || snow_here > 0.6) {
			discard;
		}
		col = m.rgb * custom.y * field_tone(root.xz);
	} else if (kind == REED) {
		if (snow_here > 0.95) {
			discard;
		}
		col = mix(m.rgb, wither(m.rgb), 0.7) * mix(vec3(1.0), grass_tint, 0.5) * custom.y;
	} else if (kind == MOSS) {
		if (snow_here > 0.6) {
			discard;
		}
		col = m.rgb * mix(vec3(1.0), grass_tint, 0.4) * custom.y;
	} else if (kind == CARPET || kind == STONE_CARPET) {
		if (snow_here > 0.5 || (kind == STONE_CARPET && ground_patch(root.xz + 7.0, 21.0) <= 0.66)) {
			discard;
		}
		col = m.rgb * mix(vec3(1.0), grass_tint, 0.4) * custom.y;
	} else if (kind == CUSTOM) {
		// A crop (the third looks texel's blue 1) stays over the snow: a ripe one waits there for the harvest.
		// Any other plant is gone under it, but for the berries of one that shows them (blue 0.5, Plants
		// `snow_berries`: a cranberry's red pixels peep out of the snow, backlog 2д.4).
		float snowy = texelFetch(plant_texture, corner + ivec2(2, 24), 0).b;
		if (snow_here > 0.6 && snowy < 0.75 && !(snowy > 0.25 && m.r > m.g * 1.6 && m.r > 0.4)) {
			discard;
		}
		col = m.rgb * custom.y;
		if (snowy > 0.75) {
			col *= field_tone(root.xz);
		}
		if (lying) {
			// Pads on the water yellow in the autumn as the grass does.
			col = wither(col);
		}
		vec4 look = texelFetch(plant_texture, plant_at(int(custom.x + 0.5)) + ivec2(1, 24), 0);
		// A plant gone in winter (Plants `winter: false`, PixelTextures.sway_texel) is
		// gone one by one as the grass withers.
		if (look.b > 0.5 && grass_wither > 0.5 + 0.45 * hash12(floor(root.xz * 4.0))) {
			discard;
		}
		// A plant tinted like the grass (Plants `tint: grass`, PixelTextures.sway_texel,
		// sedge): its picture is greys times the grass colour of the place, twice over
		// (128 the grass itself), so it takes the meadow's hue as tall grass does.
		if (look.g > 0.5) {
			ivec2 t = tile_mirror(ivec2(floor(fract(root.xz) * TEXELS)), floor(root.xz));
			vec3 ground = texture(terrain_atlas, atlas_uv(GRASS_TOP, vec2(t))).rgb;
			col = wither(col * 2.0 * ground * grass_tint * biome_tint(GRASS_MATERIAL, root.xz) * grass_variation(root.xz));
		}
	} else if (kind == MUSHROOM || kind == GLOW) {
		// Mushrooms are gone under the snow.
		if (snow_here > 0.4) {
			discard;
		}
		col = m.rgb * custom.y * (kind == GLOW ? 0.7 : 1.0);
	} else if (kind == SPORE) {
		// Spores only show in the dark, and are gone near the top of their rise.
		if (dark_glow < 0.3 || life > 0.92 || snow_here > 0.4) {
			discard;
		}
		col = vec3(0.0);
	} else if (kind == HALO) {
		// A soft round glow about the glowing mushrooms at night, dithered thinner
		// toward its edge. The dither goes by the texels of the card, not of the
		// screen, so it moves with the glow instead of crawling over it as the camera
		// moves.
		vec2 p = floor(vec2((UV.x - 0.5) * 8.0, (1.0 - UV.y) * 24.0) * HALO_SCALE);
		float k = max(1.0 - length(p + vec2(0.5, -2.5)) / 9.0, 0.0);
		k = k * k * dark_glow;
		if (k <= 0.0 || snow_here > 0.4 || bayer4(p + 64.0) > k * 1.2) {
			discard;
		}
		col = vec3(0.0);
	} else {
		if (bare || snow_here > 0.85) {
			discard;
		}
		col = wither(m.rgb * grass_tint) * custom.y;
	}
	// In the snow of the heights it is pale, the more the nearer the snow, with snow on some of its tips.
	if (snow_here < 0.0) {
		float over = 23.0 - floor(-snow_here) - float(px.y);
		float pale = mix(PEAK_PALE.y, PEAK_PALE.x, clamp(over / PEAK_RIME, 0.0, 1.0));
		if (hash12(vec2(px) + root.xz * 71.0) < PEAK_TIPS && (px.y < 1 || texelFetch(plant_texture, corner + px - ivec2(0, 1), 0).a < 0.5)) {
			pale = 0.9;
		}
		col = mix(col, PEAK_COLOR, pale * fract(-snow_here));
	}
	// Hoarfrost on a clear frosty morning (hoarfrost): the plant goes pale and cold, and the
	// top texel of each blade and leaf (one with nothing above it in the picture) white; none
	// under a roof nor by a fire.
	if (hoarfrost > 0.0 && sky > 0.5 && (kind < MUSHROOM || kind == CUSTOM || kind >= CARPET)) {
		float h = hash12(vec2(px) + root.xz * 37.0);
		float frost = hoarfrost * (1.0 - warm_spot(root, custom.z));
		bool tip = !lying && (px.y < 1 || texelFetch(plant_texture, corner + px - ivec2(0, 1), 0).a < 0.5);
		col = mix(col, HOAR_COLOR * (0.55 + 0.45 * dot(col, vec3(0.6))), frost * 0.45);
		if (tip && h < frost * 1.3) {
			col = mix(col, HOAR_COLOR * (0.94 + 0.12 * h), 0.9);
		}
	}
	col *= 1.0 - 0.3 * min(sky * 2.0, 1.0) * wetness * (1.0 - 0.7 * warm_spot(root, custom.z));
	// Blades bent by a gust catch the light, the more toward the tip (wind_wave).
	col *= 1.0 + GUST_LIGHT * gust * (1.0 - 0.5 * UV.y);
	// Dew on a clear morning: the plant goes silvery, and a drop hangs on many a tip; each catches the sun now and then,
	// as it sways and as one walks by.
	vec3 spark = vec3(0.0);
	if (life > 0.0 && kind != SPORE) {
		float h = hash12(vec2(px) + root.xz * 53.0);
		col = mix(col, DEW_COLOR * (0.35 + 0.65 * dot(col, vec3(0.6))), life * DEW_SHEEN * (1.0 - UV.y * 0.5));
		if (!lying && h < life * DEW_DROPS && (px.y < 1 || texelFetch(plant_texture, corner + px - ivec2(0, 1), 0).a < 0.5)) {
			float own = fract(h * 91.7 + custom.z);
			float turn = game_time * (0.5 + 0.9 * own) + own * 40.0 + dot(root.xz - player_pos.xz, vec2(1.3, 0.8));
			float flash = smoothstep(0.88, 1.0, sin(turn));
			col = mix(col, DEW_COLOR, 0.28);
			spark = mix(vec3(1.0, 0.93, 0.78), vec3(0.8, 0.93, 1.0), step(0.5, own)) * (0.04 + 1.1 * flash) * dew.y;
		}
	}
	float high = lying ? 0.0 : (1.0 - UV.y) * HEIGHT;
	// (Parted as the ground it hides on the screen: a tall blade at a way's edge fades into the fog with it.)
	vec4 veiled = veil_ahead(vec3(fog_root.x, root.y + high, fog_root.z), root.xz + view_up * (view_slope * high), depth_fade(root.y));
	// The share of the sun's and the sky's light that comes down this deep; light()
	// undoes it for torches and fires (lamp_gain).
	float sun_part = sea_bright(root.y);
	vec3 lit_col = col * (1.0 - veiled.a);
	ALBEDO = lit_col * sun_part;
	lamp_gain = sea_undo(lit_col, sun_part);
	EMISSION = veiled.rgb;
	// (Lava and crystals light the plants by them, as the ground.)
	if (glow_open > 0.0) {
		vec4 near = texelFetch(glow_map, ivec2(floor(root.xz / CELL)) & ivec2(255), 0);
		if (abs(near.a * 255.0 - floor(root.y / CELL + 0.1)) < 1.5) {
			EMISSION += lit_col * near.rgb * (GLOW_FULL * (roofed(root.xz, root.y) ? 1.0 : glow_open));
		}
	}
	if (kind == GLOW) {
		// The caps (green well above red) glow at night, breathing slowly; softly, as the
		// nearest light the ground round them too (GlowLights).
		float cap = clamp((m.g - m.r) * 2.5, 0.0, 1.0);
		EMISSION += m.rgb * cap * dark_glow * (2.0 + 0.45 * sin(game_time * 1.1 + custom.z * 6.28)) * (1.0 - veiled.a);
	} else if (kind == SPORE) {
		// The fog hides a spore as it hides the mushroom it rose from (it showed through
		// a morning fog as bright green specks over the empty grass).
		EMISSION += m.rgb * dark_glow * custom.y * 2.5 * (1.0 - life * 0.6) * (1.0 - veiled.a);
	} else if (kind == HALO) {
		EMISSION += GLOW_COLOR * custom.y * 0.45 * (1.0 - veiled.a);
	} else if (kind == CUSTOM && m.a < 0.95 && dark_glow < 0.5) {
		// Dew on a plant's picture (texels of alpha 200..240, a sundew's drops) glints in
		// the sun, a drop now and then.
		vec2 t = floor(UV * vec2(8.0, 24.0));
		float glint = step(0.9, fract(sin(dot(t, vec2(12.9898, 78.233)) + floor(game_time * 1.5 + custom.z * 9.0)) * 43758.5453));
		EMISSION += vec3(1.0, 0.95, 0.9) * glint * 0.8 * sky * (1.0 - veiled.a);
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	clouds = cloud_light(root);
	EMISSION += spark * clouds * (1.0 - veiled.a);
	// The LCD looks (lcd_look): a plant is a mark of ink on its ground, and of the plain grass only a tuft here and there.
	if (aod_flat > 1.5) {
		bool plain = kind == GRASS || kind == LOW || kind == TALL || kind == MOSS || kind == CARPET;
		if (kind == HALO || (plain && fract(custom.z * 37.0) > LCD_TUFTS)) {
			discard;
		}
		vec3 shone = EMISSION;
		float tone = 0.1 * (1.0 - veiled.a);
		ALBEDO = vec3(tone * sun_part, 0.0, 0.0);
		lamp_gain = sea_undo(vec3(tone), sun_part);
		EMISSION = lcd_look(lcd_ground(root.y, float(GRASS_MATERIAL)), vec3(0.0, 1.0, 0.0), shone);
	}
	COMPAT_COLORS
}

void light() {
	// A light without colour (Sky.ever_light: no energy, always there on Compatibility) gives nothing: skipped as if
	// it were not there (light() may not return early).
	if (LIGHT_IS_DIRECTIONAL || dot(LIGHT_COLOR, LIGHT_COLOR) > 0.0) {
		// A plant is a flat card standing in the light with a normal pointing up: a fire
		// lights all of it, tip too, even where the tip stands higher than the flame.
		vec3 normal = LIGHT_IS_DIRECTIONAL ? NORMAL : LIGHT;
		// The plant stands up in the drawn world (stand_tall): its light rings go by the way
		// from its foot to the light in the world where that light is known (light_spots),
		// so they match the ground's; else by the drawn way.
		vec3 dir = normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz);
		float stretch = light_reach;
		int spot = LIGHT_IS_DIRECTIONAL ? -1 : light_spot(drawn, dir);
		if (spot >= 0) {
			vec4 s = texelFetch(light_spots, ivec2(spot, 0), 0);
			stretch = distance(root, s.xyz) / s.w / max(light_share(ATTENUATION, SPECULAR_AMOUNT), 1e-4);
		}
		vec3 lit = toon_light(normal, LIGHT, LIGHT_COLOR, ATTENUATION, SPECULAR_AMOUNT, LIGHT_IS_DIRECTIONAL, clouds, light_texel(light_xz),
			stretch);
		// None where a block stands between the plant's foot and the light, like the
		// ground it grows on.
		if (spot >= 0 && lit != vec3(0.0) && light_blocked(spot, root + vec3(0.0, 0.1, 0.0))) {
			lit = vec3(0.0);
		}
		if (!LIGHT_IS_DIRECTIONAL && lit != vec3(0.0)) {
			lit *= lamp_seen(root, vec3(0.0, 1.0, 0.0));
		}
		DIFFUSE_LIGHT += LIGHT_IS_DIRECTIONAL ? compat_sun(lit, ALBEDO) : lit * lamp_gain;
	}
}
