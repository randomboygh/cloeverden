// The seasons of the trees drawn in 3D (tree_volume.gdshader, after common.gdshaderinc): the leaves a tree has left
// (autumn takes them card by card), the dry leaves some keep, the blossom, the snow. The rules and numbers are the
// pictures' (tree.gdshader, tree_pictures.gdshaderinc: round 23 of the redraw, PR 4) laid out in the volume: the
// library's planning/trees-pseudo-3d/seasons.md.

// How much of the trees' blossom is out (Sky): all of it in spring.
global uniform float blossom_amount;

// What a tree does over the year (TreeVolumes.YEAR_*: COLOR.g's high bits, as TreeSprites._year_kind picks it): an
// evergreen (snow on it), one going bare, one keeping its dry leaves, a dead tree, a tree of the hot zones (no snow,
// no dry leaves, as the pictures').
const int YEAR_EVERGREEN = 0;
const int YEAR_BARE = 1;
const int YEAR_DRY = 2;
const int YEAR_DEAD = 3;
const int YEAR_HOT = 4;
// Where a ramp row's dry leaves' 7 steps and its blossom's lie (TreeSprites.DRY_AT, BLOSSOM_AT: alpha 0 for none).
const int SEASON_DRY_AT = 12;
const int SEASON_BLOSSOM_AT = 19;
// The snow on the trees comes as the snow cover grows (snow_amount): from SNOW_FIRST, all of it at SNOW_FULL.
const float SEASON_SNOW_FIRST = 0.05;
const float SEASON_SNOW_FULL = 0.6;
// The snow's 6 steps, darkest (its outline) first (tree_pictures.gdshaderinc's SNOW_STEPS).
const vec3 SEASON_SNOW[6] = vec3[](vec3(0.251, 0.329, 0.361), vec3(0.455, 0.533, 0.596),
	vec3(0.533, 0.627, 0.659), vec3(0.659, 0.737, 0.769), vec3(0.816, 0.894, 0.894),
	vec3(0.941, 0.988, 0.988));
// Blossom (tree.gdshader's): this share of the leaves at full bloom, a cross of flowers in each block of the drawing.
const float BLOSSOM_SHARE = 0.8;
const float CROSS_BLOCK = 5.0;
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
// The snow on the wood: on what of a tube faces up past 1 - TUBE_SNOW x the snow grown.
const float TUBE_SNOW = 0.45;
// A clump's bit: a ball of snow; a tube's: the winter's wood, a ribbon (p3d_seasons.BALL_BIT, WINTER_BIT, RIBBON_BIT;
// a tube's 32 is a piece's wood, a clump's 8 a sprout's: p3d_wood.py).
const float BALL_BIT = 16.0;
const float WINTER_BIT = 128.0;
const float RIBBON_BIT = 64.0;
// A ribbon is as wide as the mockup draws a tube: sqrt(r^2 + this) px each side (export_p3d.TWIG_KEEP).
const float TWIG_KEEP = 0.3;
// A winter's twig this thick (px) or more shows its top lit and its bottom dark (bare23.twig_colours' wide twigs).
const float TWIG_WIDE = 0.85;
// A ball of snow (bare23.SNOWK): a pad its height this part of its width, lit this much more.
const float BALL_FLAT = 0.92;
const float BALL_LIT = 0.25;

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
	int i = int(clamp(s > 5.5 ? s - 5.0 : s, 0.0, 5.0));
	return s > 5.5 ? mix(SEASON_SNOW[i], SEASON_SNOW[0], 0.5) : SEASON_SNOW[i];
}

// The snow's step for the light d (ball_parts' bands).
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

// A ball of snow's normal at `e` (px from its middle, y down) of a ball of radius rb as flat as fl, in the view's frame
// (x right, y up the screen, z toward the camera: bare23.ball_parts').
vec3 ball_normal(vec2 e, float rb, float fl) {
	vec2 q = vec2(e.x, -e.y / fl) / max(rb, 0.8);
	return vec3(q, sqrt(max(0.0, 1.0 - dot(q, q))));
}

// Whether the pixel at `e` of a ball of snow is drawn: inside it (ball_parts' rule) and come with the snow (its normal
// up past th in the world: up_k the world's up in the view's frame).
bool ball_shown(vec2 e, float rb, float fl, vec3 up_k, float th) {
	vec2 f = vec2(e.x, e.y / fl);
	return dot(f, f) <= rb * rb + 0.3 && dot(ball_normal(e, rb, fl), up_k) >= th;
}
