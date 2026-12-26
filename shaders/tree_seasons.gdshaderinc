// The seasons of the trees drawn in 3D (tree_volume.gdshader, after common.gdshaderinc): the leaves a tree has left
// (autumn takes them card by card), the dry leaves some keep, the blossom, the snow. The rules and numbers are the
// approved winter pictures' (round 23 of the redraw, PR 4; the pictures are gone since the 3D trees took their place)
// laid out in the volume: the seasons of the library's plan/design/trees-requirements.md.

// How much of the trees' blossom is out (Sky): all of it in spring.
global uniform float blossom_amount;

// What a tree does over the year (TreeVolumes.YEAR_*: COLOR.g's high bits, as TreeVolumes.year_of picks it): an
// evergreen (snow on it), one going bare, one keeping its dry leaves, a dead tree, a tree of the hot zones (no snow,
// no dry leaves).
const int YEAR_EVERGREEN = 0;
const int YEAR_BARE = 1;
const int YEAR_DRY = 2;
const int YEAR_DEAD = 3;
const int YEAR_HOT = 4;
// The berries a bare bush or tree keeps on its twigs in winter (TreeVolumes.YEAR_BERRIES: its winter_berries, backlog
// 2д.4): a bush's clumps with berries drawn as their berries alone, a tree's fruit on its bare crown, none once picked.
const int YEAR_BERRIES = 5;
// Where a ramp row's dry leaves' 7 steps and its blossom's lie (TreeVolumes.DRY_AT, BLOSSOM_AT: alpha 0 for none).
const int SEASON_DRY_AT = 12;
const int SEASON_BLOSSOM_AT = 19;
// The snow on the trees comes as the snow cover grows (snow_amount): from SNOW_FIRST, all of it at SNOW_FULL.
const float SEASON_SNOW_FIRST = 0.05;
const float SEASON_SNOW_FULL = 0.6;
// Blossom (the pictures' rule, spring23): this share of the leaves at full bloom, a cross of flowers in each block of the drawing.
const float BLOSSOM_SHARE = 0.8;
const float CROSS_BLOCK = 5.0;
// A tree's fruit in summer (TreeVolumes._fruits): a card of its own on a clump of its crown (FRUIT_BIT), as much as
// is ripe of them drawn (fruit_ripe.y, berry_amount; all of a winter's, YEAR_BERRIES), each in one of FRUIT_SHADES colours of its species
// (TreeVolumes.FRUIT_AT, fruit_card).
const int FRUIT_SHADES = 4;
// How far a fruit's ripening runs ahead of its tree's or behind it (fruit_ripe.x).
const float FRUIT_SPREAD = 0.18;
// A clump of a dry crown under its cap of snow (winter23.cap2 'crown'): how much by its normal's up (none under
// CAP_UP0, all from CAP_UP1), how deep as a part of its module's width (its leaves' columns: CAP_K0..CAP_K1, 0.6 of the
// pictures' 0.42..0.6: the 3D crown shows the top of every clump on its face, the pictures' bundles hide much of
// theirs, and its caps came out twice theirs), its bumps CAP_BUMP px apart, the part of its depth it stands over the
// leaves' top (CAP_LIFT), its light lifted CAP_LIT.
const float CAP_UP0 = -0.15;
const float CAP_UP1 = 0.45;
const float CAP_K0 = 0.25;
const float CAP_K1 = 0.36;
const float CAP_BUMP = 8.0;
const float CAP_LIFT = 0.3;
const float CAP_LIT = 0.2;
// A dry willow's cap lies on its bunch's leaves up to this many px under the cap's depth past its anchor's row (its
// strands' tops, where the pictures' hanging modules take their caps).
const float BUNCH_CAP_REACH = 3.0;
// A frond's snow (winter23.frond_snow): over the half up on the screen past FSNOW_U0 along it, its lower edge in lumps
// FSNOW_LUMP_W px apart hanging up to FSNOW_LUMP px under the rachis, its light lifted FSNOW_LIT; it comes from the
// frond's top edge down, FSNOW_DEEP px of it at a time as the snow grows.
const float FSNOW_U0 = 0.4;
const float FSNOW_LUMP = 1.6;
const float FSNOW_LUMP_W = 5.0;
const float FSNOW_LIT = 0.2;
const float FSNOW_DEEP = 4.0;
// A pine's tuft's cap of snow (winter23.cap2 'ever': (d0 + d1 x the tree's scale) px deep x how level the tuft lies,
// here the big look's for a tuft lying fairly level, its fronds fan out every way, its own way is not theirs): a px
// deeper than the pictures' 5, the 3D tufts are bigger and the ones in front hide part of each.
const float TUFT_DEEP = 6.0;
// The caps lie on the needles up to this many px under the top of the umbrella's ellipse: the needles' own top (its
// shoulders, up to ~8 px under it) and the needle groups inside it, each with its own cap as the pictures' bundles
// have (with them the 3D pine is as snowy as the pictures', ~30 % of it).
const float TUFT_REACH = 14.0;
// A juniper's (a bush's tufts: its one ball is the whole bush, its fronds short): its caps this deep, on the needles up
// to this many px under the top of its ball (the mockup has none: the snow kept to the bush's top).
const float BUSH_TUFT_DEEP = 3.0;
const float BUSH_TUFT_REACH = 4.0;
// The snow on the wood: on what of a tube faces up past 1 - TUBE_SNOW x the snow grown.
const float TUBE_SNOW = 0.45;
// A tube's bits: the winter's wood, a ribbon (p3d_seasons.WINTER_BIT, RIBBON_BIT;
// a tube's 32 is a piece's wood, PIECE_BIT, and a clump's 8 a sprout's: p3d_wood.py). A clump's 32: a cushion of snow
// on a stump's cut, 64 with it on a broken trunk's (TreeVolumes.CUSHION_BIT, BREAK_BIT); a clump's 64 without it: a
// fruit (TreeVolumes.FRUIT_BIT, is_fruit).
const float WINTER_BIT = 128.0;
const float RIBBON_BIT = 64.0;
const float PIECE_BIT = 32.0;
const float CUSHION_BIT = 32.0;
const float BREAK_BIT = 64.0;
const float FRUIT_BIT = 64.0;
// A ribbon is as wide as the mockup draws a tube: sqrt(r^2 + this) px each side (export_p3d.TWIG_KEEP).
const float TWIG_KEEP = 0.3;
// A winter's twig this thick (px) or more shows its top lit and its bottom dark (bare23.twig_colours' wide twigs).
const float TWIG_WIDE = 0.85;
// The snow on a winter's twigs (the ribbons; the user's pick 2026-12-26: balls before, then a line of snow on each twig,
// whose dark and white stripes rippled): the wood under rime, near the snow's tones (RIME of the way), and big soft
// patches of snow over it, one field in the whole crown (twig_snow) and not twig by twig. A patch is TWIG_PATCH px
// across, lies where the field is over TWIG_PATCH_LO (whole at _HI; a level twig TWIG_LEVEL more) and stands up to
// TWIG_SNOW px over its twig; the rime a step darker where the field is under RIME_DEEP. Under TWIG_SNOW_MIN px: none.
const float RIME = 0.84;
const float RIME_DEEP = 0.45;
const float TWIG_PATCH = 11.0;
const float TWIG_PATCH_LO = 0.54;
const float TWIG_PATCH_HI = 0.7;
const float TWIG_LEVEL = 0.1;
const float TWIG_SNOW = 3.2;
const float TWIG_SNOW_MIN = 0.4;
// The snow on a bare tree's limbs and trunk (its round wood): on what faces up past 1 - LIMB_SNOW, the wood up to
// LIMB_LIFT px thicker there.
const float LIMB_SNOW = 0.52;
const float LIMB_LIFT = 1.14;
// The snow on a bare bush (the user's pick 2026-12-26): in patches of the same field, BUSH_PATCH px across, where it is
// over BUSH_SNOW, its wood up to BUSH_LIFT px thicker there; the other twigs bare (under rime a bush was lost on the snow).
const float BUSH_PATCH = 4.2;
const float BUSH_SNOW = 0.5;
const float BUSH_LIFT = 1.0;

// The ash lying on the trees by a volcano, 0..1 (AshFall.on_trees): on what of a crown and of the wood faces up, fleck
// by fleck, each of a grey of its own.
global uniform float ash_lies;
const vec3 ASH_COOL = vec3(0.50, 0.51, 0.54);
const vec3 ASH_WARM = vec3(0.56, 0.53, 0.49);
const float ASH_SHARE = 0.75;

// Ash over the colours `col` and `shade` of a texel: `at` its place in its drawing, `own` its part's random, `up` how
// far it faces up, `lit` and `dim` how light it is in the sun and in a shadow (0..1).
void ash_over(vec2 at, float own, float up, float lit, float dim, inout vec3 col, inout vec3 shade) {
	float h = hash12(floor(at * vec2(0.5, 1.0)) + own * 131.0);
	// Some parts have more of it than others.
	if (h < ash_lies * ASH_SHARE * (0.25 + 0.75 * own) * smoothstep(0.0, 0.9, up)) {
		vec3 grey = mix(ASH_COOL, ASH_WARM, fract(h * 37.0)) * (0.88 + 0.24 * fract(h * 91.0));
		col = grey * (0.55 + 0.5 * lit);
		shade = grey * (0.55 + 0.5 * dim) * 0.8;
	}
}

// How much of the trees' snow has come (0..1).
float snow_grown() {
	return clamp((snow_amount - SEASON_SNOW_FIRST) / (SEASON_SNOW_FULL - SEASON_SNOW_FIRST), 0.0, 1.0);
}

// The share of its leaves a tree of `year` has left (the pictures' picture_leaves): one going bare loses them as
// leaf_amount goes from autumn's to winter's (common.gdshaderinc's leaves_left), the others keep them, a dead tree has
// none.
float year_leaves(int year) {
	if (year == YEAR_DEAD) {
		return 0.0;
	}
	if (year != YEAR_BARE) {
		return 1.0;
	}
	return leaf_amount < 0.7 ? max(0.0, leaf_amount - 0.55) / 0.15 * 0.7 : leaf_amount;
}

// The 3D crown's cards lie several deep where the pictures' bundles lie one or two: it keeps this power of the
// pictures' share of its leaves (year_leaves), so that it thins as theirs does (half way through autumn as open as
// their 58 %, its twigs showing at its edges).
const float FALL_POW = 1.5;

float cards_left(float left) {
	return left >= 1.0 ? 1.0 : pow(max(left, 0.0), FALL_POW);
}

// The dry leaves a step darker than the leaf's own (the 3D crown is lit a step over the pictures' on most of it: the
// dry steps' pale top would wash it out).
const float DRY_DROP = 1.0;

// Whether a clump or a frond is gone, its rank in autumn (0..1: the outer ones first, each its own random within its
// quarter, as the pictures' bundles by their rank from the crown's edge) over the leaves left.
bool card_fallen(float rank, float left) {
	return left < 1.0 && rank > left;
}

// The rank of a card in its crown's `quarter` by how far out it is (0..3, TreeVolumes.ranked: the outer go first) with
// its own random over RANK_MIX of the ranks (the pictures' a quarter: in 3D the inner cards left made a smaller full
// crown, holes all over it look as the pictures' thinning).
const float RANK_MIX = 0.5;

float card_rank(float quarter, float own) {
	return (1.0 - RANK_MIX) * clamp(quarter, 0.0, 3.0) / 3.0 + RANK_MIX * own;
}

// A willow's bunches (one deep on its bell, the whole of it in sight from above) fall each by its own random over
// this share of their ranks, so that its bell thins all over as the pictures' does, not from its top; and its dark mass
// is gone with this share of them left (it showed black through the holes).
const float ONE_DEEP_MIX = 0.85;
const float ONE_DEEP_CORE = 0.55;

float one_deep_core(float left) {
	return sqrt(clamp((left - ONE_DEEP_CORE) / (1.0 - ONE_DEEP_CORE), 0.0, 1.0));
}

// The dark core's share of its size as the leaves go: ahead of the cards over it, gone with a quarter of them left (the
// pictures' dark mass goes a little ahead of the bundles; a 3D core left as large showed through their holes).
float core_left(float left) {
	return sqrt(clamp((left - 0.25) / 0.75, 0.0, 1.0));
}

// The snow's colour at step s (1..5; + 5: its soft outline, half way to the darkest).
vec3 snow_tone(float s) {
	// Local, not global: Godot 4.5 leaks a global const array's initializer on each parse.
	// The snow's 6 steps, darkest (its outline) first (the winter pictures' SNOW_STEPS).
	const vec3 SEASON_SNOW[6] = vec3[](vec3(0.251, 0.329, 0.361), vec3(0.455, 0.533, 0.596),
		vec3(0.533, 0.627, 0.659), vec3(0.659, 0.737, 0.769), vec3(0.816, 0.894, 0.894),
		vec3(0.941, 0.988, 0.988));
	int i = int(clamp(s > 5.5 ? s - 5.0 : s, 0.0, 5.0));
	return s > 5.5 ? mix(SEASON_SNOW[i], SEASON_SNOW[0], 0.5) : SEASON_SNOW[i];
}

// A tree's own random by its foot (the cell it stands in: the foot's snap to the pixels does not change it).
float own_random(vec3 foot) {
	return hash12(floor(foot.xz * 2.0) * 0.37 + 11.0);
}

// The snow's field in a crown at `p` (px over the tree's foot; `own` the tree's own random): 0..1, soft, about
// `grain` px a patch.
float twig_snow(vec3 p, float own, float grain) {
	vec3 q = p / grain + own * 97.0;
	vec3 i = floor(q);
	vec3 f = q - i;
	f = f * f * (3.0 - 2.0 * f);
	vec4 low = vec4(hash13(i), hash13(i + vec3(1.0, 0.0, 0.0)), hash13(i + vec3(0.0, 1.0, 0.0)),
		hash13(i + vec3(1.0, 1.0, 0.0)));
	vec4 high = vec4(hash13(i + vec3(0.0, 0.0, 1.0)), hash13(i + vec3(1.0, 0.0, 1.0)), hash13(i + vec3(0.0, 1.0, 1.0)),
		hash13(i + vec3(1.0)));
	vec4 v = mix(low, high, f.z);
	return mix(mix(v.x, v.y, f.x), mix(v.z, v.w, f.x), f.y);
}

// The snow's step for the light d (bare23.ball_parts' bands).
float snow_band(float d) {
	return d > 0.78 ? 5.0 : (d > 0.5 ? 4.0 : (d > 0.2 ? 3.0 : (d > -0.1 ? 2.0 : 1.0)));
}

float season_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Whether the leaf at `lp` (its middle on its clump's card, px) of a clump with its own random `own` is in blossom.
bool leaf_blossoms(vec2 lp, float own, int role) {
	return role != 2 && season_hash(lp * 1.37 + own * 113.0 + 5.0) < blossom_amount * BLOSSOM_SHARE;
}

// Whether texel `p` of a clump's drawing is the middle of a cross of flowers (one place in each block).
bool cross_middle(vec2 p, float own) {
	vec2 block = floor(p / CROSS_BLOCK);
	vec2 at = block * CROSS_BLOCK + floor(vec2(season_hash(block + own * 71.0 + 3.0),
		season_hash(block + own * 71.0 + 7.0)) * CROSS_BLOCK);
	return all(equal(at, floor(p)));
}

// The part of pixel `d` of a fruit `size` px across: 0 none, 1 its shine, 4 its lit side, 2 its middle, 3 its shade.
// A 4 px one is a ball (its corners cut): the shine a pixel in from its top left, its lit rim round that, its shaded
// rim on the bottom right; a smaller one its top left pixel the shine, the pixels past its diagonal the shade.
int fruit_pixel(vec2 d, float size) {
	if (d.x < 0.0 || d.y < 0.0 || d.x >= size || d.y >= size) {
		return 0;
	}
	float s = d.x + d.y;
	if (size > 3.5) {
		if (abs(d.x - 1.5) > 1.0 && abs(d.y - 1.5) > 1.0) {
			return 0;
		}
		return s < 1.5 ? 4 : (s < 2.5 ? (d.x == 1.0 ? 1 : 2) : (s < 3.5 ? 2 : 3));
	}
	return s < 0.5 ? 1 : (s > size - 0.5 ? 3 : 2);
}

// Whether a clump of `bits` (CUSTOM0.x over 8) is a fruit's card (FRUIT_BIT without CUSHION_BIT, under LEAF_BIT's
// sapling leaves: TreeVolumes._fruits).
bool is_fruit(float bits) {
	return bits < 255.5 && mod(floor(bits / FRUIT_BIT), 2.0) > 0.5 && mod(floor(bits / CUSHION_BIT), 2.0) < 0.5;
}

// Which part of pixel `e` (px from its top left) of a fruit's card is (fruit_pixel): the fruit `size` px square, with
// `pair` a second one beside it (a pair of cherries: size px to the right, a pixel up or down, in another shade), by
// the fruit's own random `own`; `shade` which of its species' colours it is in, `early` how far ahead of the tree's
// ripening it is (-1..1: FRUIT_SPREAD). Its card is as wide and high as they are (TreeVolumes._fruits, vertex()).
int fruit_card(vec2 e, float own, float size, bool pair, out int shade, out float early) {
	vec2 key = vec2(own * 977.0, own * 131.0);
	vec2 next = vec2(size, season_hash(key + 23.0) < 0.5 ? -1.0 : 1.0);
	vec2 at = pair && next.y < 0.0 ? vec2(0.0, 1.0) : vec2(0.0);
	int p = fruit_pixel(e - at, size);
	shade = int(season_hash(key + 19.0) * float(FRUIT_SHADES));
	early = season_hash(key + 31.0) * 2.0 - 1.0;
	if (p == 0 && pair) {
		// The second of a pair in another shade than the first.
		p = fruit_pixel(e - at - next, size);
		shade = (shade + 1 + int(season_hash(key + 29.0) * float(FRUIT_SHADES - 1))) % FRUIT_SHADES;
		early = season_hash(key + 37.0) * 2.0 - 1.0;
	}
	return p;
}

// The depth of a dry crown's cap of snow over column x of a clump's module (px from the column's top), the clump's
// cap `deep` (its whole depth) and own random: CAP_BUMP-wide bumps across the module.
float cap_depth(float x, float deep, float own) {
	float span = 30.0 / 3.0;
	float dep = 0.0;
	for (int b = 0; b < 3; b++) {
		float r1 = season_hash(vec2(float(b) * 3.1, own * 57.0 + 1.0));
		float r2 = season_hash(vec2(float(b) * 5.7, own * 57.0 + 2.0));
		float r3 = season_hash(vec2(float(b) * 7.3, own * 57.0 + 3.0));
		float cx = span * (float(b) + 0.5) + (r1 - 0.5) * 0.5 * span;
		float bw = span * (0.6 + 0.25 * r2) + 1.0;
		float h = deep * (0.75 + 0.45 * r3);
		float f = (x - cx) / bw;
		dep = max(dep, h * sqrt(max(0.0, 1.0 - f * f)));
	}
	return dep;
}

// How far below the rachis a frond's snow reaches at `along` px (winter23.frond_snow's lumps: one every FSNOW_LUMP_W
// px, its own random `own`).
float frond_hang(float along, float len, float own) {
	float n = max(1.0, round(len / FSNOW_LUMP_W));
	float step = len / n;
	float k = floor(along / step);
	float hang = 0.0;
	for (int i = -1; i <= 1; i++) {
		float j = k + float(i);
		if (j < 0.0 || j >= n) {
			continue;
		}
		float c = step * (j + 0.5) + (season_hash(vec2(j, own * 31.0)) * 2.0 - 1.0);
		float hw = step * 0.55 + 0.5;
		float f = (along - c) / hw;
		hang = max(hang, FSNOW_LUMP * (0.6 + 0.6 * season_hash(vec2(j * 1.7, own * 29.0 + 4.0)))
			* sqrt(max(0.0, 1.0 - f * f)));
	}
	return hang;
}

// A stump's and a piece of wood's snow (the pictures': stump23.snow_layer, stumps24.snow_on_break24, logs23.snow_pass)
// shows from STUMP_WINTER of snow cover on, all at once, as their pictures' winter row did; none on the
// hot zones'.
const float STUMP_WINTER = 0.3;
// A cushion of snow on a stump's cut (stump23's LAYER; TreeVolumes._cushions lays its card): a layer CUSHION_T x the
// cut's radius thick (CUSHION_T_LO..CUSHION_T_HI px), flat on top and its edge rounded (1 - u^8, u its place out to the
// edge), its outline wobbling CUSHION_WOB; a bump on it (three on a cut 3.5 px across or more, two over its back half)
// CUSHION_BUMP_H x its thickness high and CUSHION_BUMP_S x the cut's radius wide; its footprint the cut's disc reaching
// CUSHION_OVER px over its near rim; lit by its own normal, CUSHION_LIT more. On a broken trunk's slanted break
// (BREAK_BIT, stumps24.snow_on_break24) CUSHION_BREAK as thick, its foot rising with the break.
const float CUSHION_T = 0.14;
const float CUSHION_T_LO = 0.9;
const float CUSHION_T_HI = 2.6;
const vec2 CUSHION_BUMP_H = vec2(0.4, 0.8);
const vec2 CUSHION_BUMP_S = vec2(0.2, 0.3);
const float CUSHION_OVER = 0.7;
const float CUSHION_WOB = 0.06;
const float CUSHION_LIT = 0.2;
const float CUSHION_BREAK = 0.85;
// The columns a cushion's pixel is looked for in (cushion_hit): its footprint's depth in this many steps, the nearest
// found to a sixteenth of one.
const int CUSHION_STEPS = 24;
// A piece of wood's layer of snow (logs23's SNOW_T): over its top where its normal is up past LAYER_N0, LAYER_K x its
// radius thick (LAYER_LO..LAYER_HI px; LAYER_THIN_T at most on one thinner than LAYER_THIN px), thinning to nothing
// (a square root) as its side turns down, none thinner than LAYER_MIN px; lit by its normal tipped LAYER_TIP up,
// LAYER_LIT more.
const float LAYER_N0 = 0.62;
const float LAYER_K = 0.28;
const float LAYER_LO = 0.8;
const float LAYER_HI = 2.4;
const float LAYER_THIN = 1.6;
const float LAYER_THIN_T = 0.9;
const float LAYER_MIN = 0.2;
const float LAYER_TIP = 0.6;
const float LAYER_LIT = 0.2;

// Whether a stump's or a piece's snow shows on a tree of `year`.
bool stump_winter(int year) {
	return year != YEAR_HOT && snow_amount >= STUMP_WINTER;
}

// The thickness (px) of a piece of wood's layer of snow where its normal is up ny, its radius r px (0: none).
float layer_t(float ny, float r) {
	float th = clamp(LAYER_K * r, LAYER_LO, LAYER_HI);
	th = r < LAYER_THIN ? min(th, LAYER_THIN_T) : th;
	float q = clamp((ny - LAYER_N0) / (1.0 - LAYER_N0), 0.0, 1.0);
	float t = th * sqrt(q);
	return t > LAYER_MIN ? t : 0.0;
}

// A cushion's footprint's radii (px: right, toward the camera) over a cut of radius rc.
vec2 cushion_radii(float rc) {
	return vec2(rc, rc + CUSHION_OVER / view_squash);
}

// A cushion's bump i (its own random h, its footprint's radii rr, its thickness t0, its cut's radius rc): its middle
// (px from the footprint's middle: x right, y toward the camera), height and width (px); none (its width 0) past the
// bumps it has.
vec4 cushion_bump(int i, float h, vec2 rr, float t0, float rc) {
	if (i > 0 && rc < 3.5) {
		return vec4(0.0);
	}
	float fi = float(i);
	float a = season_hash(vec2(fi * 3.7 + 1.0, h * 131.0));
	a = i < 2 ? PI * mix(1.1, 1.9, a) : TAU * a;
	float q = mix(0.25, 0.65, season_hash(vec2(fi * 5.3 + 2.0, h * 131.0)));
	return vec4(q * rr.x * cos(a), q * rr.y * sin(a),
		t0 * mix(CUSHION_BUMP_H.x, CUSHION_BUMP_H.y, season_hash(vec2(fi * 7.1 + 3.0, h * 131.0))),
		rc * mix(CUSHION_BUMP_S.x, CUSHION_BUMP_S.y, season_hash(vec2(fi * 9.9 + 4.0, h * 131.0))));
}

float cushion_bumped(vec2 p, vec4 b) {
	if (b.w <= 0.0) {
		return 0.0;
	}
	vec2 d = p - b.xy;
	return b.z * exp(-dot(d, d) / (2.0 * b.w * b.w));
}

// A cushion's thickness (px) at p (px from its footprint's middle: x right, y toward the camera), -1 outside it: rr its
// footprint's radii, t0 its thickness, w its outline's wobble's phases, b0..b2 its bumps.
float cushion_t(vec2 p, vec2 rr, float t0, vec2 w, vec4 b0, vec4 b1, vec4 b2) {
	vec2 e = p / rr;
	float th = atan(e.y, abs(e.x) < 1e-5 ? 1e-5 : e.x);
	float u = length(e) / (1.0 + CUSHION_WOB * (0.6 * sin(3.0 * th + w.x) + 0.4 * sin(5.0 * th + w.y)));
	if (u >= 1.0) {
		return -1.0;
	}
	float u4 = u * u;
	u4 *= u4;
	return t0 * sqrt(max(1.0 - u4 * u4, 0.0)) + cushion_bumped(p, b0) + cushion_bumped(p, b1) + cushion_bumped(p, b2);
}

// The nearest column (its place toward the camera from the footprint's middle, px) of a cushion over the pixel at s
// (px from the cut's middle on the screen: x right, y down), -1e4 for none. Each column stands on the cut from a
// quarter of a px over its top to half a px under its foot (stump23.snow_layer's), its foot `a` px down the screen a px
// toward the camera, rising g.x a px right (the cut's slope, g.y toward the camera, in a).
float cushion_hit(vec2 s, vec2 rr, float t0, vec2 g, vec2 w, vec4 b0, vec4 b1, vec4 b2) {
	vec2 rw = rr * (1.0 + CUSHION_WOB);
	float f = 1.0 - s.x * s.x / (rw.x * rw.x);
	if (f <= 0.0) {
		return -1e4;
	}
	float a = max(view_squash - view_slope * g.y, 0.2);
	float c0 = CUSHION_OVER * 0.5 - view_slope * g.x * s.x;
	float zm = rw.y * sqrt(f);
	float dz = 2.0 * zm / float(CUSHION_STEPS);
	for (int i = 0; i <= CUSHION_STEPS; i++) {
		float z = zm - float(i) * dz;
		// A column's foot over the pixel by more than half a px: so are those behind it.
		if (s.y > c0 + z * a + 0.5) {
			return -1e4;
		}
		float t = cushion_t(vec2(s.x, z), rr, t0, w, b0, b1, b2);
		if (t >= 0.0 && s.y >= c0 + z * a - view_slope * t - 0.25) {
			// The nearest: between it and the one in front of it.
			float lo = z;
			float hi = i == 0 ? z : z + dz;
			for (int j = 0; j < 4; j++) {
				float m = 0.5 * (lo + hi);
				float tm = cushion_t(vec2(s.x, m), rr, t0, w, b0, b1, b2);
				if (tm >= 0.0 && s.y >= c0 + m * a - view_slope * tm - 0.25) {
					lo = m;
				} else {
					hi = m;
				}
			}
			return lo;
		}
	}
	return -1e4;
}

// A cushion's normal at p (px from its footprint's middle) in the view's frame (x right, y up, z toward the camera),
// on a cut rising g: by its thickness's slope over 0.08 px (none where steeper than 40), as stump23.snow_layer's.
vec3 cushion_normal(vec2 p, vec2 rr, float t0, vec2 g, vec2 w, vec4 b0, vec4 b1, vec4 b2) {
	vec2 d = vec2(0.04, 0.0);
	float tx = (cushion_t(p + d, rr, t0, w, b0, b1, b2) - cushion_t(p - d, rr, t0, w, b0, b1, b2)) / 0.08;
	float tz = (cushion_t(p + d.yx, rr, t0, w, b0, b1, b2) - cushion_t(p - d.yx, rr, t0, w, b0, b1, b2)) / 0.08;
	tx = abs(tx) < 40.0 ? tx : 0.0;
	tz = abs(tz) < 40.0 ? tz : 0.0;
	return normalize(vec3(-tx - g.x, 1.0, -tz - g.y));
}
