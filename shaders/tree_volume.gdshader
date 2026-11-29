// The trees drawn in 3D (TreeVolumes; the pseudo-3D trees, plan step 2): a chunk's trees as one mesh of quads, each
// kept by its kind (CUSTOM0.x, see tools/art/trees/src/export_p3d.py, which wrote them from the approved mockups):
//   a clump of leaves (the oak's, the broadleaf species'): a card of one of the 8 leaf modules of its species' style
//     (codes), facing the camera at its place on the crown's body, lit leaf by leaf by the body's normal where the
//     leaf lies (p3d_ball.py's light 'mix' with SM5: the facing's steps joined by straight lines, a leaf's own random
//     a quarter step, half a step by the leaf's side of its clump, a soft heart), the dark disc under its leaves by the
//     clump's own normal; a broadleaf species' leaves as p3d_broadleaf.py lights them: each by its lump's true normal
//     where it lies (the lump's normal map, map_cells), a dot's side of its clump by where it lies (none near the
//     middle), the maple's outline half a step darker, the leaves of a species some steps off the oak's rule (the
//     acacia's flat top), its clumps' lift over the body a part of the oak's (smaller leaves);
//   a frond (the spruce's, the fir's, the larch's, the pine's): the one frond drawing laid in 3D along its branch
//     (p3d_spruce.py: the edge toward the camera rolled up, mirrored when it grows to the right, its contour drawn
//     again where it ends on the screen), lit as conifer21's fronds are (the band of the crown's normal there, the
//     half turned from the sun a step darker, its strokes and its root third darker, a lit tip lighter); a pine's tuft
//     by its umbrella's ball instead (conifer21: each pixel by its place in the ellipse the umbrella's fronds cover on
//     the screen, lit softly from above, BALL_WRAP), its root third not darker (nothing over it);
//   the dark core inside the crown: the oak's (a broadleaf's, round each ball of its body) lit as the body two steps
//     under its leaves, the spruce's one flat dark
//     step behind all its fronds (its far side alone);
//   a tube: the trunk, a limb, a root, its bark lying on it (p3d_tubes.py: the relief read from the species' bark
//     map at its place round and along the tube, so it turns with the tree, the pine's trunk down to RELIEF_LOW
//     thick (pine_pr2.RELIEF_R); the steps by its normal and the sun, a
//     step darker in a shadow, never darker than its turned-away side; its rim a step darker, a halftone beside a
//     darker step), and the wood's outline one even tone round the trunk, limbs and roots together (OUTLINE), the
//     dead tree's down to its twigs (TWIG_OUTLINE_R: a twig a pixel or two wide all in the outline's tone).
// The copies (TreeVolumes.variant): the crowns' (cards and core: this code as it is), the wood's (TUBES: the tubes a
// pixel thinner, marking 4 in the stencil), the wood's outline (TUBES and OUTLINE, the wood's next pass: the tubes
// whole, drawn after everything opaque only where no tube marked the stencil and only at a tube's own rim, so the
// line runs round the trunk and roots together, never across them where one meets another; its side turned down on
// the screen, where the wood meets the ground, is its bark instead: user 2026-11-28 23:37 MSK), and the shadows'
// (CASTER).
// All by the sun where it stands in the world (sun_view turned back to the world), so a camera turn shows a tree's
// lit and shaded sides as they are. What hides what is the depth buffer's: the cards stand at their true depth, a
// clump LIFT nearer the camera than its place (it stands out of the body, p3d_ball.LIFT). The sun's shadow (of other
// trees, hills) is taken at the true point, as on the crown's shaded side; the tree's own casts none on it (the CASTER
// copy sinks it behind the crown, TreeVolumes.caster). The wind sways the cards whole by whole pixels as the pictures'
// modules sway (tree.gdshader's SWAY_*), a blow of the axe leans the tree, and the window round the player, the cut,
// the fog and the lamps are the pictures'.
shader_type spatial;
#ifdef CASTER
render_mode world_vertex_coords, cull_disabled, unshaded;
#else
#ifdef OUTLINE
// Transparent (ALPHA), so it comes after every opaque thing has marked the stencil; nearest wins among its own.
render_mode world_vertex_coords, cull_disabled, depth_draw_always;
stencil_mode read, compare_not_equal, 4;
#else
render_mode world_vertex_coords, cull_disabled;
#ifdef TUBES
// The wood: over 2, as a crown's, for the player's silhouette (sprite_xray), and its own for its outline.
stencil_mode write, compare_always, 4;
#else
// Like a crown's for the player's silhouette (sprite_xray).
stencil_mode write, compare_always, 3;
#endif
#endif
#endif

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/tree_seasons.gdshaderinc"

// The ramps (TreeSprites' atlas: a row a species from ramps_at, the leaves' 7 steps first, the bark's 4 from 7).
uniform sampler2D frames : filter_nearest;
uniform ivec2 ramps_at;
// The drawings as codes (export_p3d.py): the leaf modules, the fronds.
uniform sampler2D codes : filter_nearest;
// A frond drawing (TreeVolumes.DRAWINGS): its cell in `codes` (x, y, w, h), its rachis (root x, y, axis x, y; px of
// the drawing) and (its length, its half widths on the right and the left of the rachis, the length it is laid in 3D).
uniform vec4 frond_cells[8];
uniform vec4 frond_axes[8];
uniform vec4 frond_sizes[8];
// A set of leaf modules: where it begins in `codes` (x, y) and the middle of a module (x, y).
uniform vec4 module_cells[8];
// The row of `codes` under which each set of modules has its columns' tops (TreeVolumes.tops: a texel a column of a
// module, its red the first row with a leaf, 255 none), a dry crown's cap of snow lying over them; -1 none.
uniform int tops_at = -1;
// A bark map (TreeVolumes.bark): its cell in `codes` (x, y, its columns round a tube, its rows along it).
uniform vec4 bark_cells[32];
// A broadleaf species' crown lumps' normal maps (by its bark map's index; export_p3d.lump_maps): where the first is
// in `codes` (x, y), how many a row (0: none, the oak's rule) and how many; and its lumps' heights over their middles
// and under them as parts of their radii (the maps are by the way from the middle in a lump's own frame).
uniform vec4 map_cells[32];
uniform vec2 map_heights[32];
// Trees shaken, falling (TreeHits, as tree.gdshader's): a falling tree's mesh is left out until rebuilt (TreeHits
// draws it falling as its picture).
uniform vec4 shakes[4];
uniform int shake_count = 0;
uniform vec4 falls[4];
uniform int fall_count = 0;

const int KIND_CLUMP = 0;
const int KIND_FROND = 1;
const int KIND_CORE = 2;
const int KIND_FLAT_CORE = 3;
const int KIND_TUBE = 4;
// A leaf module's side (px).
const float MODULE = 30.0;
// The oak's light (p3d_ball.py, the approved gifc: fn 'lin', SM5): the facing's middles of the bands 2..5 (lin), a
// leaf's own random (jd and jts), half a step by its side of its clump, a soft heart over HEART_D.
const vec4 LIN_D = vec4(-0.175, 0.15, 0.46, 0.81);
const float LEAF_JITTER = 0.05;
const float LEAF_SIDE = 0.5;
const float HEART_D = 0.75;
const float HEART_ADD = 0.5;
// The maple's leaf outline (a code's role 3) this much under the others' (module_maple.OUT_EXTRA).
const float MAPLE_OUT = 0.5;
// The oak's core: its bands (p3d_ball.BANDS), two steps under the leaves.
const vec4 CORE_BANDS = vec4(0.62, 0.30, 0.0, -0.35);
// How much nearer the camera a clump stands than its place, along the view's ray (px; p3d_ball.LIFT is 13 of
// height + depth at the default view).
const float LIFT = 9.19;
// The fronds' light (conifer21.Conifer.module_pixels): the bands of the crown normal, the palest step only over
// FRONDS_PALE, the side of the frond facing the sun told only past FRONDS_SIDE; the roll of a side frond (its
// edge toward the camera up, p3d_spruce's roll 20 degrees).
const vec4 FRONDS_BANDS = vec4(0.8, 0.5, 0.2, -0.15);
const float FRONDS_PALE = 0.92;
const float FRONDS_SIDE = 0.12;
const float ROLL = 0.349;
// A pine's tuft: its umbrella's ball normal + this x up (conifer21.BALL_WRAP: lit softly from above).
const float BALL_WRAP = 1.0;
// A pine's wood (a tube's bits 2) in its own crown's shade where the crown stands between it and the sun, as the
// mockup darkens it (p3d_tubes.shade_layer's crown_shade), where the casters sunk to the spheroid's far side leave
// it lit: each corner knows it for a sun as high as the mockup's at CROWN_SHADE_AZ azimuths round the tree in its
// own frame (export_p3d.crown_shades), and its own azimuth round the axis there, which tells the tree's turn.
const float CROWN_SHADE_AZ = 16.0;
// How much nearer the camera a frond stands than its place, along the view's ray (px): the mockup's fronds hide the
// wood up to 2 of height + depth behind them (p3d_tubes.py, p3d_conifers.py), so a thin trunk's top or a twig at a
// pine tuft's root does not peep through the fronds round it.
const float FROND_LIFT = 1.414;
// As tree.gdshader's: the drawings' colours are the ground's at noon (TONE), the wind (SWAY_*), a blow of the axe
// (SHAKE_RISE), two trees at one depth (DEPTH_TIE).
const float TONE = 0.8;
const float SWAY_PX = 0.5;
const float SWAY_WIND = 1.2;
const float SWAY_BOB = 0.35;
const float SWAY_LEAN = 0.6;
const float SWAY_FROM = 1.0;
const float SWAY_RISE = 5.0;
const float SWAY_WAVE = 0.25;
const float SWAY_APART = 2.0;
const float SWAY_SPEED = 1.3;
const float SWAY_ROOM = 4.0;
const float SHAKE_RISE = 4.0;
const float DEPTH_TIE = 0.04;
// The shadow's casters (CASTER): sunk along the light to the far side of the crown's spheroid (CUSTOM1), so the
// crown takes no shadow of its own while the ground and the trees behind take it where it falls; at most SINK_SHARE
// of a point's height over the foot (its shadow stays on the ground), and the tubes at least SINK (their own sides).
const float SINK = 0.1;
const float SINK_SHARE = 0.75;
// The bark (p3d_tubes.py): a tube this thick (radius, px) or more shows the bark map, thinner ones a plain plate with
// darker sides (none under BARK_PLAIN); its rim, where the camera looks this far across it, a step darker; its outline
// (a tube OUTLINE_R thick or more) in the bark's colour, half a step under a lit plate's rim (OUTLINE_TONE: the user
// found the darkest steps' near black too stark, 2026-11-29) and darker by the light's bands as the bark is, so it
// never rings a dark side with a lighter line (a cast shadow cannot darken it: Compatibility gives a transparent pass
// no sun shadow); a pixel wide: the tube drawn that much thinner, the outline where the whole one's surface is
// within OUTLINE_RIM px of its silhouette (the stencil then keeps its last pixel); a side turned down on the screen
// within OUTLINE_DOWN (the cosine) is the wood's bottom.
const float BARK_THICK = 3.5;
// The pine's trunk shows the bark map down to this radius (px; its rim then as a thick tube's: p3d_conifers.py).
const float RELIEF_LOW = 1.5;
const float BARK_PLAIN = 1.6;
const float BARK_SIDE = 0.8;
const float BARK_RIM = 0.86;
const float OUTLINE_R = 1.25;
// The dead tree's (a tube's bits 4): its outline reaches its twigs (p3d_broadleaf.TWIG_OUTLINE_R), all its wood seen.
const float TWIG_OUTLINE_R = 0.5;
// A lump's normal map: its texels square (export_p3d.MAP_N).
const float MAP_N = 64.0;
const float OUTLINE_TONE = 1.5;
const float OUTLINE_RIM = 1.5;
const float OUTLINE_DOWN = 0.7071;

// The texel of `codes` the drawing shows (clumps, fronds) or the bark's place (around, along px).
varying vec2 src;
// A frond's place on its card: along the rachis (0..1) and across it (px, + on the side its edge axis points); a
// pine's wood: x 1 where its crown hides the sun (CROWN_SHADE_AZ).
varying vec2 card;
// kind, its bits (a clump's module, a frond's leader / inner ring), the drawing, and a clump's curvature (a
// broadleaf's: its middle's distance from its lump's, px) or a tube's radius.
varying flat vec4 kind;
#ifndef CASTER
varying vec3 world_pos;
varying vec3 foot_pos;
varying vec2 light_xz;
varying vec3 nrm;
// A clump's own random, its leaves' light off the oak's and its lump's map (x, y + 4096 x its tree's turn; x -1 for
// none); a frond's band, facing and its side axis' facing to the sun, 1 for the leader.
varying flat vec4 lit_data;
varying flat float ramp_row;
varying vec4 lamp_gain;
// The colour in the sun's shadow (-1 none), for light().
varying vec3 shaded;
#endif

// lin() of p3d_ball: the steps 2..5 at the middles of the bands, joined by straight lines.
float lin(float d) {
	if (d <= LIN_D.x) {
		return 2.0;
	}
	if (d <= LIN_D.y) {
		return 2.0 + (d - LIN_D.x) / (LIN_D.y - LIN_D.x);
	}
	if (d <= LIN_D.z) {
		return 3.0 + (d - LIN_D.y) / (LIN_D.z - LIN_D.y);
	}
	return min(4.0 + (d - LIN_D.z) / (LIN_D.w - LIN_D.z), 5.0);
}

// A look's leaves (CUSTOM1.w, TreeVolumes.leaf_word): its clumps' lift as a part of the oak's (thousandths) and its
// leaves' light off the oak's rule (quarter steps + 16, x 4096); + RANK_UNIT x a crown card's quarter in autumn
// (TreeVolumes.ranked).
const float RANK_UNIT = 262144.0;

float leaf_lift(float w) {
	return (w - floor(w / 4096.0) * 4096.0) / 1000.0;
}

float leaf_light(float w) {
	return floor(mod(w, RANK_UNIT) / 4096.0) / 4.0 - 4.0;
}

// A lump's normal map (export_p3d.lump_maps: MAP_N texels square at `at` in codes, octahedral, y up): its outward
// normal the way `v` goes from its middle, both in its tree's own frame, its nearest texel (4 mixed came within half
// a step of the mockup for 2 % more of the acacia's leaves, at 4 reads a leaf); the map is by the way in the lump's
// own frame, its height over the middle / heights.x, under it / heights.y.
vec3 lump_normal(vec2 at, vec3 v, vec2 heights) {
	v.y /= v.y > 0.0 ? heights.x : heights.y;
	vec3 a = v / max(abs(v.x) + abs(v.y) + abs(v.z), 1e-6);
	vec2 f = a.y >= 0.0 ? a.xz
		: (1.0 - abs(a.zx)) * vec2(a.x >= 0.0 ? 1.0 : -1.0, a.z >= 0.0 ? 1.0 : -1.0);
	vec2 c = clamp(floor((f + 1.0) * (0.5 * MAP_N)), vec2(0.0), vec2(MAP_N - 1.0));
	return normalize(texelFetch(codes, ivec2(at + c), 0).rgb * (255.0 / 127.5) - 1.0);
}

// A world direction in a tree's own frame: its turn (whole eighths, TreeVolumes.build) undone.
vec3 untwist(vec3 v, float turn) {
	float a = turn * (PI / 4.0);
	float ca = cos(a);
	float sa = sin(a);
	return vec3(ca * v.x + sa * v.z, v.y, ca * v.z - sa * v.x);
}

// A tube's outline reaches down to this radius (px): the dead tree's twigs too (its bits 4).
float outline_r(float bits) {
	return mod(floor(bits / 4.0), 2.0) > 0.5 ? TWIG_OUTLINE_R : OUTLINE_R;
}

float frond_band(float d) {
	return d > FRONDS_BANDS.x ? 5.0 : (d > FRONDS_BANDS.y ? 4.0 : (d > FRONDS_BANDS.z ? 3.0
		: (d > FRONDS_BANDS.w ? 2.0 : 1.0)));
}

int code_at(vec2 s) {
	return int(round(texelFetch(codes, ivec2(floor(s)), 0).r * 255.0));
}

// A frond drawing's code at `s`, 0 outside its cell `fc`.
int frond_code(vec2 s, vec4 fc) {
	return s.x < fc.x || s.y < fc.y || s.x >= fc.x + fc.z || s.y >= fc.y + fc.w ? 0 : code_at(s);
}

void vertex() {
	vec4 cu = CUSTOM0;
	float bits = floor((cu.x + 0.5) / 8.0);
	int k = int(round(cu.x - bits * 8.0));
	float high = cu.w;
	// The drawing and what the tree does over the year (TreeVolumes: COLOR.g, the drawing + 16 x the year).
	int gw = int(round(COLOR.g * 255.0));
	int di = gw & 15;
	int year = gw >> 4;
	// The foot stands on a cell's top: its level found again from the corner's height over it, whole.
	vec3 foot = vec3(UV2.x, round((VERTEX.y - high) / CELL) * CELL, UV2.y);
	vec2 right2 = vec2(-view_up.y, view_up.x);
	vec3 right = vec3(right2.x, 0.0, right2.y);
	vec3 toward_h = vec3(-view_up.x, 0.0, -view_up.y);
	vec3 toward = toward_camera();
	// A unit of the screen down, on the plane facing the camera.
	float den = view_squash * view_squash + view_slope * view_slope;
	vec3 down = toward_h * (view_squash / den) - vec3(0.0, view_slope / den, 0.0);
	vec2 sun_xz = right2 * sun_view.x + view_up * sun_view.y;
	vec3 L = normalize(vec3(sun_xz.x, sun_view.z, sun_xz.y));
	float lean = 0.0;
	for (int i = 0; i < shake_count; i++) {
		if (length(shakes[i].xz - foot.xz) < 0.1) {
			lean += shakes[i].w;
		}
	}
	bool falling = false;
	for (int i = 0; i < fall_count; i++) {
		if (length(falls[i].xz - foot.xz) < 0.1) {
			falling = true;
		}
	}
	// Autumn takes the leaves card by card, the outer quarters first (TreeVolumes.ranked: by its place in the crown, the
	// same whichever way the camera looks), a card gone drawn nowhere; the dark core shrinks to the spheroid's middle a
	// little ahead of them.
	float left = cards_left(year_leaves(year));
	vec3 mid = foot + vec3(0.0, CUSTOM1.x, 0.0);
	bool gone = false;
	// A ball of snow (a clump of BALL_BIT, p3d_seasons.py) shows once the snow comes; the winter's wood (WINTER_BIT: the
	// twigs, the wood the crown hid) while the leaves are going or gone.
	bool snowball = k == KIND_CLUMP && mod(floor(bits / BALL_BIT), 2.0) > 0.5;
	if ((k == KIND_CLUMP && !snowball) || k == KIND_FROND) {
		float own = k == KIND_CLUMP ? cu.z : hash12(VERTEX.xz * 3.1 + VERTEX.y * 1.7 + NORMAL.xz * 7.3);
		gone = card_fallen(card_rank(floor(CUSTOM1.w / RANK_UNIT), own), left);
	} else if (snowball) {
		gone = year == YEAR_HOT || snow_grown() <= 0.0;
	} else if (k == KIND_TUBE && mod(floor(bits / WINTER_BIT), 2.0) > 0.5) {
		gone = left >= 0.999;
	}
	// The foot on the middle of a pixel (as the pictures'), the whole tree with it.
	vec2 sp = screen_plane(foot) * TEXELS;
	vec2 fix = (floor(sp) + 0.5 - sp) / TEXELS;
	vec3 shift = vec3(right2.x * fix.x - view_up.x * fix.y, 0.0, right2.y * fix.x - view_up.y * fix.y);
	// A shaken tree leans in whole pixels, the more the higher.
	shift += right * (round(lean * clamp(high / SHAKE_RISE, 0.0, 1.0)) / TEXELS);
	vec3 p = VERTEX + shift;
	if (k == KIND_CORE || k == KIND_FLAT_CORE) {
		p = mid + shift + (p - mid - shift) * core_left(left);
	}
	// The wind's move of a card (a pine's tuft keeps its light: it moves with the card).
	vec3 sway = vec3(0.0);
	bool ribbon = k == KIND_TUBE && mod(floor(bits / RIBBON_BIT), 2.0) > 0.5;
#ifdef TUBES
#ifndef OUTLINE
	if (k == KIND_TUBE && !ribbon && cu.y >= outline_r(bits)) {
		// A pixel thinner (a twig thinner than that, all of it): the OUTLINE pass draws its last pixel round all the
		// wood together.
		p -= normalize(NORMAL) * (min(cu.y, 1.0) / TEXELS);
	}
#endif
#else
	if (k == KIND_CLUMP || k == KIND_FROND) {
		// The wind: a card moves whole, by whole pixels (tree.gdshader's sway_texel).
		float bend = clamp((high - SWAY_FROM) / SWAY_RISE, 0.0, 1.0);
		float gust = SWAY_PX + length(wind) * SWAY_WIND;
		float ph = TIME * SWAY_SPEED + hash12(foot.xz * 1.7) * 6.2832 - high * SWAY_WAVE
			+ hash12(VERTEX.xz * 3.1 + high) * SWAY_APART;
		vec2 d = vec2(sin(ph) * gust + dot(wind, right2) * SWAY_LEAN, sin(ph * 1.7 + 1.3) * gust * SWAY_BOB);
		d = round(clamp(d * bend * bend, -SWAY_ROOM, SWAY_ROOM));
		sway = (right * d.x + down * d.y) / TEXELS;
		p += sway;
	}
#endif
	vec3 at = p;
	// A twig as a ribbon (p3d_seasons.ribbon_quads: a quad a stretch, not a tube's faces): its corners on its middle line
	// (NORMAL the way along it), laid out across it (UV.x: -1, 1) facing the camera (the light, for its shadow) as wide
	// as the mockup draws it, a pixel narrower where the outline pass draws its last pixel (as a tube); `side` gives its
	// normal across it (the fragment rounds it).
	vec3 side = vec3(0.0);
	if (ribbon) {
#ifdef CASTER
		vec3 face = normalize(unshear_dir(normalize(INV_VIEW_MATRIX[2].xyz)));
#else
		vec3 face = toward;
#endif
		side = cross(normalize(NORMAL), face);
		side = length(side) > 1e-4 ? normalize(side) : right;
		float hw = sqrt(cu.y * cu.y + TWIG_KEEP);
#ifdef TUBES
#ifndef OUTLINE
		if (cu.y >= outline_r(bits)) {
			hw = max(hw - min(cu.y, 1.0), 0.3);
		}
#endif
#endif
		at = p + side * (UV.x * hw / TEXELS);
	}
	// A tube's drawing is its species' bark map.
	kind = vec4(float(k), bits, k == KIND_TUBE ? round(COLOR.b * 255.0) : float(di), cu.y);
	card = vec2(0.0);
	src = UV;
#ifndef CASTER
	lit_data = vec4(cu.z, leaf_light(CUSTOM1.w), -1.0, 0.0);
	nrm = ribbon ? side * UV.x : NORMAL;
	float species = round(COLOR.b * 255.0);
	vec4 lumps = map_cells[int(species)];
	if (k == KIND_CLUMP && !snowball && lumps.z > 0.5) {
		// A broadleaf's clump: its word (cu.y) its lump's map x 4096 + how far its middle is from the lump's (1/16
		// px), its normal the way from there; the map's place in `codes` (z, w + 4096 x the tree's turn: COLOR.a),
		// its species (map_heights) for the drawing's index, which a clump's light does not need.
		float tile = floor(cu.y / 4096.0);
		kind.z = species;
		kind.w = (cu.y - tile * 4096.0) / 16.0;
		vec2 at0 = lumps.xy + vec2(mod(tile, lumps.z), floor(tile / lumps.z)) * MAP_N;
		lit_data.zw = vec2(at0.x, at0.y + 4096.0 * round(COLOR.a * 255.0));
	}
	if (k == KIND_TUBE && mod(floor(bits / 2.0), 2.0) > 0.5) {
		// A pine's wood: whether its crown hides the sun from this corner (card.x, its crown's shade; cu.z: the
		// corner's azimuth round the axis in its tree's own frame, 256ths of a turn, + 256 x the bits of the
		// azimuths of the sun hidden there). The tree's turn: the corner's azimuth now less its own, whole eighths.
		int pk = int(round(cu.z));
		vec2 q = VERTEX.xz - foot.xz;
		float turned = atan(q.y, q.x) - float(pk & 255) * (TAU / 256.0);
		turned = round(turned / (PI / 4.0)) * (PI / 4.0);
		float az = (atan(L.z, L.x) - turned) / TAU * CROWN_SHADE_AZ;
		int bin = int(mod(round(az), CROWN_SHADE_AZ));
		card.x = float((pk >> (8 + bin)) & 1);
	}
#endif
	if (snowball) {
		// A ball of snow (drawn with the wood: TreeVolumes.build): a card as wide as it with its outline and a pixel
		// round it (its radius cu.y px), its middle
		// on a pixel's middle, nearer the camera by its radius (in front of the twig it lies on); card: the corner's
		// place from its middle (px, x right, y down).
		float rb = cu.y;
		vec2 off = (UV * 2.0 - 1.0) * (ceil(rb) + 2.0);
		card = off;
#ifdef CASTER
		vec3 lw = normalize(unshear_dir(normalize(INV_VIEW_MATRIX[2].xyz)));
		vec3 e1 = normalize(abs(lw.y) > 0.99 ? right : cross(vec3(0.0, 1.0, 0.0), lw));
		vec3 e2 = cross(lw, e1);
		at = p + (e1 * off.x - e2 * off.y) / TEXELS;
#else
		vec3 c = p + toward * (rb / TEXELS);
		vec2 cs = screen_plane(c) * TEXELS;
		vec2 cf = floor(cs) + 0.5 - cs;
		c += (right * cf.x + down * cf.y) / TEXELS;
		at = c + (right * off.x + down * off.y) / TEXELS;
		// Its own random, its shade (a step in the crown's low quarter: its flags' BALL_LOW; one more on the far
		// side of its tree, 6 px past the trunk's middle) and whether it is round (BALL_ROUND).
		float fl = floor(cu.z);
		float far = dot(p - foot, toward_h) < -6.0 / TEXELS ? 1.0 : 0.0;
		lit_data = vec4(fract(cu.z), min(mod(fl, 2.0) + far, 2.0), mod(floor(fl / 2.0), 2.0), 0.0);
#endif
#ifndef TUBES
	} else if (k == KIND_CLUMP) {
		int m = int(bits);
		vec4 mc = module_cells[di];
		float mid_x = m >= 4 ? MODULE - 1.0 - mc.z : mc.z;
		vec2 corner = UV * MODULE;
		vec2 off = corner - vec2(mid_x + 0.5, mc.w + 0.5);
		src = mc.xy + vec2(float(m) * MODULE, 0.0) + corner;
#ifdef CASTER
		// Facing the light, as the light sees the crown.
		vec3 lw = normalize(unshear_dir(normalize(INV_VIEW_MATRIX[2].xyz)));
		vec3 e1 = normalize(abs(lw.y) > 0.99 ? right : cross(vec3(0.0, 1.0, 0.0), lw));
		vec3 e2 = cross(lw, e1);
		at = p + (e1 * off.x - e2 * off.y) / TEXELS;
#else
		// Nearer the camera than its place (LIFT, a part of it for smaller leaves: leaf_lift), its middle on the
		// middle of a pixel, facing the camera.
		vec3 c = p + toward * (LIFT * leaf_lift(CUSTOM1.w) / TEXELS);
		vec2 cs = screen_plane(c) * TEXELS;
		vec2 cf = floor(cs) + 0.5 - cs;
		c += (right * cf.x + down * cf.y) / TEXELS;
		at = c + (right * off.x + down * off.y) / TEXELS;
#endif
	} else if (k == KIND_FROND) {
		vec3 dir = normalize(NORMAL);
		float sc = cu.y;
		bool top = mod(bits, 2.0) > 0.5;
		// A pine's tuft (bits 4) packs its scale x 64 and its umbrella's ellipse on the screen (half width, half
		// height, px x 2) as whole numbers (export_p3d.py).
		bool ball = mod(floor(bits / 4.0), 2.0) > 0.5;
		vec2 radii = vec2(1.0);
		if (ball) {
			int pk = int(round(cu.y));
			sc = float(pk & 255) / 64.0;
			radii = vec2(float((pk >> 8) & 255), float((pk >> 16) & 255)) * 0.5;
		}
		vec4 fc = frond_cells[di];
		vec4 fa = frond_axes[di];
		vec4 fs = frond_sizes[di];
		vec3 e = right;
		vec3 er = right;
		bool mirror = false;
		if (!top) {
			e = normalize(cross(dir, vec3(0.0, 1.0, 0.0)));
			vec3 dn = cross(dir, e);
			float ro = -ROLL * dot(e, toward_h);
			er = e * cos(ro) + dn * sin(ro);
			mirror = dot(dir, right) > 0.0;
		}
		float mg = mirror ? -1.0 : 1.0;
#ifndef CASTER
		// For its snow (the fragment): how far its + side (er) is up on the screen (-1..1, + 1), its mirror (4), its own
		// random (8 x 64ths) and a pine's tuft's cap's depth (512 x quarter px: winter23.cap2 'ever').
		vec2 er2 = screen_plane(er);
		float tuft_d = ball ? TUFT_DEEP : 0.0;
		kind.w = clamp(-er2.y / max(length(er2), 1e-4), -1.0, 1.0) + 1.0 + (mirror ? 4.0 : 0.0)
			+ 8.0 * floor(hash12(VERTEX.xz * 5.3 + VERTEX.y * 2.9) * 64.0) + 512.0 * round(tuft_d * 4.0);
#endif
		float across = UV.y > 0.0 ? (mirror ? fs.z : fs.y) + 1.0 : -((mirror ? fs.y : fs.z) + 1.0);
		vec2 A = screen_plane(dir) * (fs.w * sc);
		vec2 B = screen_plane(er) * sc;
		float la = length(A);
		// Seen edge-on (p3d_spruce.card): not drawn.
		bool shown = la >= 2.0 && abs(A.x * B.y - A.y * B.x) >= 0.12 * la;
		at = shown ? p + (dir * (UV.x * fs.w * sc) + er * (across * sc)) / TEXELS : p;
		src = fc.xy + fa.xy + fa.zw * (UV.x * fs.x) + vec2(-fa.w, fa.z) * (mg * across);
		card = vec2(UV.x, across);
#ifndef CASTER
		float inner = mod(floor(bits / 2.0), 2.0) > 0.5 ? 1.0 : 0.0;
		if (ball) {
			// The umbrella's middle from the root (cu.z: px along dir, e and up, each + 128, packed), and this
			// corner's place in the ellipse the umbrella covers on the screen, the wind left out (nrm.xy: the
			// fragment's, the light's band found there).
			int po = int(round(cu.z));
			vec3 o = vec3(float(po & 255), float((po >> 8) & 255), float((po >> 16) & 255)) - 128.0;
			vec3 mid = p - sway + (dir * o.x + e * o.y + vec3(0.0, o.z, 0.0)) / TEXELS;
			nrm = vec3((screen_plane(at - sway) - screen_plane(mid)) * TEXELS / radii, 0.0);
			lit_data = vec4(-inner, 0.0, dot(e, L), 0.0);
		} else {
			vec3 ncr = top ? normalize(vec3(0.0, 1.0, 0.0) + toward_h * 0.6)
				: normalize(normalize(vec3(dir.x, 0.0, dir.z)) * cos(cu.z) + vec3(0.0, sin(cu.z), 0.0));
			float dl = dot(ncr, L);
			lit_data = vec4(frond_band(dl) - inner, dl, dot(e, L), top ? 1.0 : 0.0);
		}
		// Nearer the camera along the view's ray: the same place on the screen.
		at += toward * (FROND_LIFT / TEXELS);
#endif
#endif
	}
#ifdef CASTER
	// Sunk along the light to the far side of the crown's spheroid (CUSTOM1: its middle's height over the foot,
	// half height, radius).
	vec3 lw = normalize(unshear_dir(normalize(INV_VIEW_MATRIX[2].xyz)));
	vec3 rad = max(vec3(CUSTOM1.z, CUSTOM1.y, CUSTOM1.z), vec3(0.1));
	vec3 q = (at - (foot + shift + vec3(0.0, CUSTOM1.x, 0.0))) / rad;
	vec3 dq = -lw / rad;
	float qa = dot(dq, dq);
	float qb = dot(q, dq);
	float disc = qb * qb - qa * (dot(q, q) - 1.0);
	float t = disc > 0.0 ? max((-qb + sqrt(disc)) / qa, 0.0) : 0.0;
	if (k == KIND_TUBE) {
		t = max(t, SINK);
	}
	t = min(t, SINK_SHARE * max(at.y - foot.y, 0.0) / max(lw.y, 0.05));
	at -= lw * t;
	VERTEX = falling || gone ? foot : shear(at);
#else
	world_pos = at;
	foot_pos = foot + shift;
	// The species' ramp row + 256 x the year (the fragment's seasons) + 2048 x its drawing (a broadleaf's clump
	// keeps its species in kind.z: a dry crown's cap reads its modules' tops by the drawing).
	ramp_row = round(COLOR.r * 255.0) + 256.0 * float(year) + 2048.0 * float(di);
	VERTEX = falling || gone ? foot : shear(at);
	light_xz = VERTEX.xz;
	vec4 seen = VIEW_MATRIX * vec4(VERTEX, 1.0);
	seen.z += DEPTH_TIE * (0.1 + 0.9 * hash12(foot.xz * 3.7 + 11.0));
	POSITION = PROJECTION_MATRIX * seen;
#endif
}

#ifndef CASTER
vec3 ramp(float k, float i) {
	return texelFetch(frames, ramps_at + ivec2(int(i), int(k)), 0).rgb;
}

// Ramp row k's bark at step s (0..3, halves mixed), as tree.gdshader's bark_step.
vec3 bark_step(float k, float s) {
	float lo = floor(s);
	return mix(ramp(k, 7.0 + lo), ramp(k, 7.0 + min(lo + 1.0, 3.0)), s - lo);
}

// A tube's step (0..3) where its normal is n and its bark's place uv (around 0..1, along px): the relief of bark map
// `map` (a tube BARK_THICK px thick or more, or `relief` for the pine's trunk: as thick as BARK_THICK down to it) or
// a plain plate, plus the band of n . L, `dark` steps darker (a shadow: 1) but never under the turned-away side.
float tube_step(vec3 n, vec2 uv, float r, float relief, vec3 L, vec3 toward, int map, float dark) {
	r = r >= relief ? max(r, BARK_THICK) : r;
	n = normalize(n);
	float d = dot(n, L);
	float band = max((d > -0.05 ? 0.0 : (d > -0.36 ? -1.0 : -2.0)) - dark, -2.0);
	float nv = dot(n, toward);
	float across = sqrt(max(1.0 - nv * nv, 0.0));
	float rel = r < BARK_PLAIN ? 3.0 : (across > BARK_SIDE ? 2.0 : 3.0);
	if (r >= BARK_THICK) {
		vec4 bc = bark_cells[map];
		ivec2 t = ivec2(bc.xy + vec2(min(floor(fract(uv.x) * bc.z), bc.z - 1.0), mod(floor(uv.y), bc.w)));
		rel = round(texelFetch(codes, t, 0).r * 255.0);
	}
	if (r >= BARK_PLAIN && across > BARK_RIM) {
		rel -= 1.0;
	}
	return clamp(rel + band, 0.0, 3.0);
}

// Ramp row k's leaves at step c (0..6, quarters between two steps mixed).
vec3 steps_colour(float k, float c) {
	float lo = floor(c);
	return mix(ramp(k, lo), ramp(k, min(lo + 1.0, 6.0)), c - lo);
}

// Ramp row k's steps from texel `at` of the row at step c (0..6, quarters mixed): the dry leaves', the blossom's.
vec3 steps_at(float k, float c, int at) {
	float lo = floor(c);
	return mix(ramp(k, float(at) + lo), ramp(k, float(at) + min(lo + 1.0, 6.0)), c - lo);
}

// As tree.gdshader's: what the sun's light must be for `albedo` to show as `shade` under the light `lit`.
vec3 sun_as(vec3 lit, vec3 albedo, vec3 shade) {
	vec3 s = shade * (shade * (shade * 0.305306011 + 0.682171111) + 0.012522878);
	vec3 base = albedo * ambient_light;
	vec3 sum = max(1.055 * pow(s * ambient_light, vec3(0.416666667)) - 0.055, vec3(0.0))
		+ max(1.055 * pow(s * lit, vec3(0.416666667)) - 0.055, vec3(0.0));
	vec3 inv = 1.0 / max(albedo, vec3(1e-4));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 add = max(sum - max(1.055 * pow(base, vec3(0.416666667)) - 0.055, vec3(0.0)), vec3(0.0));
	return pow((add + 0.055) / 1.055, vec3(2.4)) * inv;
#else
	if (sun_shadowed < 0.5) {
		return max(s * (ambient_light + lit) - base, vec3(0.0)) * inv;
	}
	sum = min(sum, vec3(1.0));
	return max(sum * (sum * (sum * 0.305306011 + 0.682171111) + 0.012522878) - base, vec3(0.0)) * inv;
#endif
}
#endif

void fragment() {
	int k = int(kind.x);
	int di = int(kind.z);
	// The screen's next texels in the drawing (a frond's contour), taken before any branch.
	vec2 dx = dFdx(src);
	vec2 dy = dFdy(src);
	vec2 dal = vec2(dFdx(card.x), dFdy(card.x));
#ifndef CASTER
	// A tube's normal a screen pixel away (its halftones).
	vec3 dnx = dFdx(nrm);
	vec3 dny = dFdy(nrm);
#endif
#ifdef CASTER
	if (k == KIND_CLUMP && mod(floor(kind.y / BALL_BIT), 2.0) > 0.5) {
		vec2 e = round(card);
		if (dot(e, e) > kind.w * kind.w + 0.3) {
			discard;
		}
	} else if (k == KIND_CLUMP) {
		int a = int(round(texelFetch(codes, ivec2(floor(src)), 0).a * 255.0));
		if ((a & 48) == 0) {
			discard;
		}
	} else if (k == KIND_FROND) {
		vec4 fc = frond_cells[di];
		if (src.x < fc.x || src.y < fc.y || src.x >= fc.x + fc.z || src.y >= fc.y + fc.w || code_at(src) == 0) {
			discard;
		}
	}
	ALBEDO = vec3(0.0);
#else
	vec2 texel = light_texel(light_xz);
	if (cut_hides(world_pos, texel)) {
		discard;
	}
	vec2 right2 = vec2(-view_up.y, view_up.x);
	vec2 sun_xz = right2 * sun_view.x + view_up * sun_view.y;
	vec3 L = normalize(vec3(sun_xz.x, sun_view.z, sun_xz.y));
	float row = mod(ramp_row, 256.0);
	// What the tree does over the year (TreeVolumes.YEAR_*), how much snow has come to it (none to the hot zones').
	int year = int(mod(floor(ramp_row / 256.0), 8.0));
	float grown = year == YEAR_HOT ? 0.0 : snow_grown();
	// Autumn colours differ from tree to tree (as tree.gdshader's); the evergreens' hardly change.
	vec3 season = foliage_tint * (1.0 + (hash12(floor(foot_pos.xz / 3.0) + 5.0) - 0.5) * (foliage_tint - 1.0) * vec3(0.5, 0.8, 1.0));
	season = year == YEAR_EVERGREEN || year == YEAR_HOT ? mix(vec3(1.0), season, 0.15) : season;
	vec3 tint = season * (1.0 - 0.25 * wetness);
	vec3 col;
	vec3 shade;
	if (k == KIND_CLUMP && mod(floor(kind.y / BALL_BIT), 2.0) > 0.5) {
#ifndef TUBES
		discard;
#else
		// A ball of snow (bare23.snow_balls' ball_parts): a pad a little flatter than wide (the larch's lumps round,
		// lit_data.z), lit as a ball facing the camera, a step darker low in the crown and on its far side
		// (lit_data.y); it comes from its top as the snow grows (as the pictures' snow_fallen: where its normal is up
		// enough). Its pixels with one of their four next ones outside it are its soft outline, which the OUTLINE
		// pass draws only where neither the wood nor another ball is (the stencil): balls that touch are one patch
		// with one outline round it (as bare23's merged patches).
		if (bayer4(texel) < see_through(texel, world_pos)) {
			discard;
		}
		vec2 e = round(card);
		float rb = kind.w;
		float fl = lit_data.z > 0.5 || rb <= 2.2 ? 1.0 : BALL_FLAT;
		vec3 to = toward_camera();
		vec3 rt = vec3(right2.x, 0.0, right2.y);
		vec3 su = normalize(cross(to, rt));
		vec3 up_k = vec3(rt.y, su.y, to.y);
		float th = grown >= 1.0 ? -2.0 : sqrt(max(0.0, 1.0 - grown * grown));
		if (!ball_shown(e, rb, fl, up_k, th)) {
			discard;
		}
		vec3 nb = ball_normal(e, rb, fl);
		float d = nb.x * dot(rt, L) + nb.y * dot(su, L) + nb.z * dot(to, L) + BALL_LIT;
		float st = max(snow_band(d) - lit_data.y, 1.0);
#ifdef OUTLINE
		col = snow_tone(st + 5.0);
		shade = snow_tone(max(st - 1.0, 1.0) + 5.0);
#else
		if (!ball_shown(e + vec2(1.0, 0.0), rb, fl, up_k, th) || !ball_shown(e - vec2(1.0, 0.0), rb, fl, up_k, th)
				|| !ball_shown(e + vec2(0.0, 1.0), rb, fl, up_k, th)
				|| !ball_shown(e - vec2(0.0, 1.0), rb, fl, up_k, th)) {
			discard;
		}
		col = snow_tone(st);
		shade = snow_tone(max(st - 1.0, 1.0));
#endif
#endif
	} else if (k == KIND_TUBE) {
#ifndef TUBES
		discard;
#else
		if (bayer4(texel) < trunk_through(texel, world_pos)) {
			discard;
		}
		float r = kind.w;
		int map = int(di);
		vec3 to = toward_camera();
		// A ribbon's normal: across it on the screen (nrm, -1..1 its side), toward the camera in its middle, round.
		vec3 nr = mod(floor(kind.y / RIBBON_BIT), 2.0) > 0.5 ? nrm + to * sqrt(max(0.0, 1.0 - dot(nrm, nrm))) : nrm;
		float relief = mod(kind.y, 2.0) > 0.5 ? RELIEF_LOW : BARK_THICK;
		float st = tube_step(nr, src, r, relief, L, to, map, 0.0);
		float sh = tube_step(nr, src, r, relief, L, to, map, 1.0);
		bool line = false;
		float band = 0.0;
#ifdef OUTLINE
		// The whole tube's rim only (the stencil keeps where no tube is drawn: its last pixel), not through the
		// holes of the window round the player; in the bark's colour by the light alone (not its relief, so the
		// line is even along a band), but where its side is turned down on the screen (the wood's bottom, on the
		// ground) its bark.
		vec3 n = normalize(nr);
		float nv = dot(n, to);
		if (r < outline_r(kind.y) || sqrt(max(1.0 - nv * nv, 0.0)) < 1.0 - OUTLINE_RIM / r) {
			discard;
		}
		vec2 out2 = screen_plane(n);
		line = out2.y < OUTLINE_DOWN * length(out2);
		// The light's band of the bark beside it (its normal turned toward the camera: the silhouette's own is
		// side-on to a sun behind the tree and would ring a dark trunk with a lit line).
		float d = dot(normalize(n + to), L);
		band = d > -0.05 ? 0.0 : (d > -0.36 ? -1.0 : -2.0);
#endif
		if (line) {
			st = clamp(OUTLINE_TONE + band, 0.0, 3.0);
			sh = clamp(OUTLINE_TONE + band - 1.0, 0.0, 3.0);
		} else {
			// A halftone beside a darker step of its own (bark_look): its neighbours a screen pixel away.
			bool darker = false;
			for (int i = 0; i < 4; i++) {
				float sg = i < 2 ? 1.0 : -1.0;
				vec3 dn = (i % 2 == 0 ? dnx : dny) * sg;
				vec2 du = (i % 2 == 0 ? dx : dy) * sg;
				darker = darker || tube_step(nr + dn, src + du, r, relief, L, to, map, 0.0) < st;
			}
			if (darker) {
				st = max(st - 0.5, 0.0);
				sh = max(sh - 0.5, 0.0);
			}
		}
		if (!line && mod(floor(kind.y / 2.0), 2.0) > 0.5 && card.x > 0.5) {
			// A pine's wood in its crown's shade (CROWN_SHADE_AZ): a band darker.
			st = min(sh, st);
		}
		if (mod(floor(kind.y / WINTER_BIT), 2.0) > 0.5 && mod(floor(kind.y / 4.0), 2.0) > 0.5) {
			// A winter's twig in the pictures' twig colours (bare23.twig_colours): a step darker than the bark's
			// middle, a wider one's top a step lighter and its bottom a step darker, whatever the light.
			vec3 rt = vec3(right2.x, 0.0, right2.y);
			float up_s = dot(normalize(nr), normalize(cross(to, rt)));
			st = up_s > 0.45 && r >= TWIG_WIDE ? 2.0 : (up_s < -0.45 && r >= TWIG_WIDE ? 0.0 : 1.0);
			sh = min(st, 1.0);
		}
		col = bark_step(row, st);
		shade = bark_step(row, min(sh, st));
		// Snow on what of the wood faces up, its top edge (the outline's pixel) its soft outline; none on a twig (the
		// pictures' bare twigs hold balls of snow, not a layer).
		vec3 nn = normalize(nr);
		if (grown > 0.0 && nn.y > 1.0 - TUBE_SNOW * grown && mod(floor(kind.y / 4.0), 2.0) < 0.5) {
			float sb = snow_band(dot(nn, L) + 0.25);
			col = snow_tone(line ? sb + 5.0 : sb);
			shade = snow_tone(line ? max(sb - 1.0, 1.0) + 5.0 : max(sb - 1.0, 1.0));
		}
#endif
	} else {
#ifdef TUBES
		discard;
#else
		if (bayer4(texel) < see_through(texel, world_pos)) {
			discard;
		}
		float tone;
		float shade_tone;
		// The season's tint on the leaves (the snow and the blossom have their own colours).
		vec3 tint_k = tint;
		if (k == KIND_CLUMP) {
			vec4 g = texelFetch(codes, ivec2(floor(src)), 0);
			int a = int(round(g.a * 255.0));
			vec3 n = normalize(nrm);
			// A dry crown's cap of snow over the clump's top (winter23.cap2 'crown'): as deep as its normal is up, in
			// bumps across the module, standing a little over the leaves' top in each column, lit as a pad.
			float cap = -1.0;
			float under_cap = 0.0;
			if (year == YEAR_DRY && grown > 0.0 && tops_at >= 0) {
				int m = int(kind.y) & 7;
				int mset = int(floor(ramp_row / 2048.0));
				vec4 mc = module_cells[mset];
				vec2 c = floor(src - mc.xy - vec2(float(m) * MODULE, 0.0));
				vec4 tw = texelFetch(codes, ivec2(m * int(MODULE) + int(c.x), tops_at + mset), 0);
				float top = round(tw.r * 255.0);
				float deep = round(tw.g * 255.0) * mix(CAP_K0, CAP_K1, fract(lit_data.x * 7.0))
					* clamp((n.y - CAP_UP0) / (CAP_UP1 - CAP_UP0), 0.0, 1.0) * grown;
				if (top < 254.5 && deep >= 0.8) {
					float dep = cap_depth(c.x + 0.5, deep, lit_data.x);
					float dd = round(dep);
					float t0 = top - floor(dep * CAP_LIFT + 0.35);
					if (dd >= 1.0 && c.y >= t0 && c.y < t0 + dd) {
						float v = (c.y - t0 + 0.5) / dd;
						float nx = 0.6 * (c.x - (MODULE - 1.0) * 0.5) / (MODULE * 0.5);
						float nu = 1.0 - 2.0 * v;
						float nz = sqrt(max(0.0, 1.0 - nx * nx - 0.6 * nu * nu));
						cap = snow_band(nx * dot(L, vec3(right2.x, 0.0, right2.y)) + nu * 0.62 + nz * 0.48 + CAP_LIT);
						cap = max(1.0, cap - (dot(n, toward_camera()) < -0.2 ? 1.0 : 0.0));
						cap += c.y < t0 + 0.5 ? 5.0 : 0.0;
					}
					under_cap = dd >= 1.0 && abs(c.y - (t0 + dd)) < 0.5 ? 1.0 : 0.0;
				}
			}
			if ((a & 48) == 0 && cap < 0.0) {
				discard;
			}
			float dm = dot(n, L);
			// A broadleaf's: its lump's normal by the way from its middle (lit_data.zw: its map, the tree's turn).
			bool mapped = lit_data.z >= 0.0;
			float turn = floor(lit_data.w / 4096.0);
			vec2 at0 = vec2(lit_data.z, lit_data.w - 4096.0 * turn);
			vec2 heights = map_heights[di];
			vec3 lt = untwist(L, turn);
			if (mapped) {
				dm = dot(lump_normal(at0, untwist(n, turn), heights), lt);
			}
			if ((a & 16) == 0) {
				// The dark disc under the leaves.
				tone = max(1.0, round(lin(dm) + lit_data.y - 1.0));
				shade_tone = 1.0;
			} else {
				// The leaf's normal: the body's where the leaf lies on the card (its middle, px from the clump's).
				vec2 lp = round(g.rg * 255.0) - 128.0;
				vec2 r2 = vec2(-view_up.y, view_up.x);
				vec3 right = vec3(r2.x, 0.0, r2.y);
				float den = view_squash * view_squash + view_slope * view_slope;
				vec3 down = vec3(-view_up.x, 0.0, -view_up.y) * (view_squash / den) - vec3(0.0, view_slope / den, 0.0);
				vec3 delta = right * lp.x + down * lp.y;
				float d;
				if (mapped) {
					d = dot(lump_normal(at0, untwist(n * kind.w + delta, turn), heights), lt);
				} else {
					// The oak's: the clump's normal turned by the body's curvature (kind.w) toward where the leaf lies.
					d = dot(normalize(n + (delta - n * dot(delta, n)) * kind.w), L);
				}
				float own = lit_data.x * 97.0;
				float jit = (hash12(lp + own) * 2.0 - 1.0) * LEAF_JITTER;
				float r = hash12(lp.yx * 1.7 + own + 11.0);
				float jt = r < 0.25 ? -0.25 : (r >= 0.75 ? 0.25 : 0.0);
				// Half a step by the leaf's side of its clump, toward the sun on the screen or away.
				float ang = g.b * 255.0 / 256.0 * TAU;
				vec2 light2 = normalize(screen_plane(L) + vec2(1e-5, 0.0));
				float f = cos(ang) * light2.x + sin(ang) * light2.y;
				if ((a & 64) != 0) {
					// A dot: its side is where it lies, none near the middle (module123.facing).
					f *= min(1.0, length(lp) / 4.0);
				} else if ((a & 8) != 0) {
					f = max(f, 0.5);
				}
				float side = LEAF_SIDE * (f > 0.2 ? 1.0 : (f > -0.5 ? 0.0 : -1.0));
				// The species' leaves some steps off the oak's rule (lit_data.y, p3d_broadleaf.DL).
				float b = round((lin(d + jit) + jt + lit_data.y + side) * 4.0) / 4.0;
				float bs = round((lin(min(d, LIN_D.x) + jit) + jt + lit_data.y + side) * 4.0) / 4.0;
				int role = a & 3;
				bool body = role == 1;
				// The outline and the vein a step under the body, the maple's outline (role 3) half a step more.
				float drop = body ? 0.0 : (role == 3 ? 1.0 + MAPLE_OUT : 1.0);
				tone = b - drop;
				shade_tone = bs - drop;
				if (d > HEART_D && body && (a & 4) != 0) {
					tone = min(6.0, b + HEART_ADD);
				}
			}
			tone = clamp(tone - under_cap, 1.0, 6.0);
			shade_tone = clamp(min(shade_tone, tone), 1.0, 6.0);
			col = steps_colour(row, tone);
			shade = steps_colour(row, shade_tone);
			vec3 wet = vec3(1.0 - 0.25 * wetness);
			if (cap >= 0.0) {
				col = snow_tone(cap);
				shade = snow_tone(cap > 5.5 ? max(cap - 6.0, 1.0) + 5.0 : max(cap - 1.0, 1.0));
				tint_k = vec3(1.0);
			} else if ((a & 16) != 0 && blossom_amount > 0.0
					&& texelFetch(frames, ramps_at + ivec2(SEASON_BLOSSOM_AT, int(row)), 0).a > 0.5
					&& leaf_blossoms(round(g.rg * 255.0) - 128.0, lit_data.x, a & 3)) {
				// In blossom (spring23): the blossom's own steps, not tinted by the season; little crosses of flowers
				// on the lit blossom, the palest step at a cross's middle, the next on its arms.
				vec2 dp = floor(src);
				float cb = tone;
				if (cross_middle(dp, lit_data.x)) {
					cb = floor(tone) >= 3.0 && floor(tone) <= 4.0 ? 6.0 : tone;
				} else if (floor(tone) >= 3.0 && (cross_middle(dp + vec2(1.0, 0.0), lit_data.x)
						|| cross_middle(dp - vec2(1.0, 0.0), lit_data.x) || cross_middle(dp + vec2(0.0, 1.0), lit_data.x)
						|| cross_middle(dp - vec2(0.0, 1.0), lit_data.x))) {
					cb = max(tone, 5.0);
				}
				col = steps_at(row, cb, SEASON_BLOSSOM_AT);
				shade = steps_at(row, shade_tone, SEASON_BLOSSOM_AT);
				tint_k = wet;
			} else if (year == YEAR_DRY && (a & 16) != 0 && leaf_amount < 0.8) {
				// The dry leaves of a tree keeping them come as the others fall (leaf_amount from autumn's to
				// winter's), in their own steps.
				float dry = clamp((0.8 - leaf_amount) / 0.25, 0.0, 1.0);
				col = mix(col * tint, steps_at(row, max(tone - DRY_DROP, 1.0), SEASON_DRY_AT) * wet, dry);
				shade = mix(shade * tint, steps_at(row, max(shade_tone - DRY_DROP, 1.0), SEASON_DRY_AT) * wet, dry);
				tint_k = vec3(1.0);
			}
		} else if (k == KIND_FROND) {
			vec4 fc = frond_cells[di];
			int v = frond_code(src, fc);
			// An evergreen's frond under snow (winter23.frond_snow): its half up on the screen (kind.w: how far its +
			// side is up, its mirror, its own random) past FSNOW_U0, from its lower edge in lumps round the rachis
			// (`lo`, px over it) to a pixel over its top edge; the snow comes from that lower edge up.
			bool snowy = false;
			// Under the snow's lower edge (a step of shadow there) and how far up the snow this pixel is (0..1).
			bool under = false;
			float vv = 0.0;
			// The frond's own top edge inside the snow (no needle over it): lit a step at least.
			bool edge_in = false;
			float fown = floor(mod(kind.w, 512.0) / 8.0) / 64.0;
			bool ball = mod(floor(kind.y / 4.0), 2.0) > 0.5;
			if (year == YEAR_EVERGREEN && grown > 0.0) {
				float sw = mod(kind.w, 4.0) - 1.0;
				float side = sw >= 0.0 ? 1.0 : -1.0;
				vec4 fa = frond_axes[di];
				// A texel of the drawing toward its side up on the screen.
				vec2 sdir = vec2(-fa.w, fa.z) * (mod(floor(kind.w / 4.0), 2.0) > 0.5 ? -1.0 : 1.0) * side;
				if (ball) {
					// A pine's tuft (winter23.cap2 'ever'): a cap over the top of its umbrella, as deep as kind.w
					// says and deeper as the snow grows, in bumps: on its needles with fewer of their own over them
					// on the screen than that, near the umbrella's top (nrm.xy: the place in its ellipse, a screen
					// pixel its derivative), and a pixel over them.
					vec2 q = nrm.xy / max(1.0, length(nrm.xy));
					float below = (q.y + sqrt(max(0.0, 1.0 - q.x * q.x))) / max(abs(dny.y), 1e-3);
					float cd = round(cap_depth((q.x + 1.0) * 15.0, floor(kind.w / 512.0) / 4.0 * grown, fown));
					// A screen pixel up in the drawing (nrm.y grows down the screen).
					vec2 up_t = dny.y > 0.0 ? -dy : dy;
					float up_n = 0.0;
					for (int j = 1; j <= 5; j++) {
						if (up_n > float(j) - 1.5 && frond_code(src + up_t * float(j), fc) != 0) {
							up_n += 1.0;
						}
					}
					bool at_top = cd >= 1.0 && below < cd + TUFT_REACH;
					if (at_top && up_n < cd && (v != 0 || frond_code(src - up_t, fc) != 0)) {
						snowy = true;
						vv = 1.0 - up_n / cd;
					}
					under = at_top && v != 0 && up_n >= cd && up_n < cd + 1.0;
				} else {
					float len = max(4.0, frond_sizes[di].x);
					float along = clamp(card.x, 0.0, 1.0) * len;
					float off = card.y * side;
					float lo = (1.0 - frond_hang(along, len, fown)) * (lit_data.w > 0.5 ? 0.6 : 1.0)
						* mix(0.5, 1.0, abs(sw));
					if (card.x > FSNOW_U0 + season_hash(vec2(fown * 91.0, 3.0)) * 0.13 - 0.05 && off > lo
							&& (grown >= 1.0 || off - lo < grown * FSNOW_DEEP)) {
						float up_n = 0.0;
						for (int j = 1; j <= 4; j++) {
							if (up_n > float(j) - 1.5 && frond_code(src + sdir * float(j), fc) != 0) {
								up_n += 1.0;
							}
						}
						snowy = v != 0 || frond_code(src - sdir, fc) != 0;
						vv = clamp((off - lo) / max(1.0, off - lo + up_n), 0.0, 1.0);
						edge_in = up_n < 0.5;
					}
					under = off > lo - 1.0 && off <= lo;
				}
			}
			if (v == 0 && !snowy) {
				discard;
			}
			// Its contour drawn again where it ends on the screen: a texel by one outside the drawing.
			bool edge = false;
			for (int i = 0; i < 4; i++) {
				vec2 o = i == 0 ? dx : (i == 1 ? -dx : (i == 2 ? dy : -dy));
				vec2 q = src + o;
				float al = card.x + (i == 0 ? dal.x : (i == 1 ? -dal.x : (i == 2 ? dal.y : -dal.y)));
				if (q.x < fc.x || q.y < fc.y || q.x >= fc.x + fc.z || q.y >= fc.y + fc.w || al < -0.08 || al > 1.08
						|| code_at(q) == 0) {
					edge = true;
				}
			}
			bool body = !edge && v == 2;
			float u = clamp(card.x, 0.0, 1.0);
			float b = lit_data.x;
			float dl = lit_data.y;
			bool top = lit_data.w > 0.5;
			if (ball) {
				// A pine's tuft: the band of its umbrella's ball where this pixel is in its ellipse (conifer21:
				// the front half of a ball facing the camera, + BALL_WRAP up), lit_data.x its inner ring's step.
				vec2 q = nrm.xy / max(1.0, length(nrm.xy));
				vec3 to = toward_camera();
				vec3 rt = vec3(right2.x, 0.0, right2.y);
				vec3 nb = rt * q.x - normalize(cross(to, rt)) * q.y + to * sqrt(max(1.0 - dot(q, q), 0.0))
					+ vec3(0.0, BALL_WRAP, 0.0);
				dl = dot(nb, L) / length(nb);
				b = frond_band(dl) + lit_data.x;
			}
			bool lit = abs(lit_data.z) > FRONDS_SIDE ? ((lit_data.z > 0.0) == (card.y > 0.0)) : true;
			float t = (lit ? b : b - 1.0) - (body ? 0.0 : 1.0);
			float ts = (lit ? min(b, 2.0) : min(b, 2.0) - 1.0) - (body ? 0.0 : 1.0);
			if (!top && !ball && u < 0.3) {
				t -= 1.0;
				ts -= 1.0;
			}
			if (u > 0.68 && lit && b >= 4.0 && body) {
				t += 1.0;
			}
			if (!snowy && under) {
				// A step of shadow on the frond under the snow's lower edge.
				t -= 1.0;
				ts -= 1.0;
			}
			tone = clamp(min(t, dl < FRONDS_PALE ? 5.0 : 6.0), 0.0, 6.0);
			shade_tone = clamp(min(ts, tone), 0.0, 6.0);
			col = ramp(row, tone);
			shade = ramp(row, shade_tone);
			if (snowy) {
				// Lit from the snow's lower edge up to its top, out along the frond and by the side the sun is on; a
				// pixel over the frond's top its soft outline, the frond's own top edge inside the snow.
				float sun_side = dl > 0.0 ? 1.0 : -1.0;
				float d = 0.75 * (vv - 0.35) + 0.25 * clamp(card.x, 0.0, 1.0) + 0.15 * sun_side + FSNOW_LIT;
				float sn = d > 0.62 ? 5.0 : (d > 0.38 ? 4.0 : (d > 0.12 ? 3.0 : (d > -0.12 ? 2.0 : 1.0)));
				sn = max(1.0, sn - (mod(floor(kind.y / 2.0), 2.0) > 0.5 ? 1.0 : 0.0));
				if (v == 0) {
					sn = (sun_side > 0.0 ? 5.0 : 4.0) + 5.0;
				} else if (edge_in) {
					sn = max(3.0, sn);
				}
				col = snow_tone(sn);
				shade = snow_tone(sn > 5.5 ? max(sn - 6.0, 1.0) + 5.0 : max(sn - 1.0, 1.0));
				tint_k = vec3(1.0);
			}
		} else if (k == KIND_CORE) {
			float d = dot(normalize(nrm), L);
			float st = d > CORE_BANDS.x ? 5.0 : (d > CORE_BANDS.y ? 4.0 : (d > CORE_BANDS.z ? 3.0 : 2.0));
			tone = clamp(st - 2.0, 1.0, 3.0);
			col = ramp(row, tone);
			shade = ramp(row, 1.0);
		} else {
			// The spruce's core: its far side alone, behind every frond.
			if (dot(normalize(nrm), toward_camera()) > 0.0) {
				discard;
			}
			col = ramp(row, 1.0);
			shade = col;
		}
		col *= tint_k;
		shade *= tint_k;
#endif
	}
	// The fog as at a point FOG_AHEAD in front (as the pictures').
	vec3 fog_pos = world_pos - vec3(view_up.x, 0.0, view_up.y) * FOG_AHEAD;
	vec4 veiled = veil(fog_pos, depth_fade(world_pos.y));
	float sun_part = sea_bright(world_pos.y);
	vec3 lit_col = col * TONE * (1.0 - veiled.a);
	ALBEDO = lit_col * sun_part;
	lamp_gain = vec4(sea_undo(lit_col, sun_part), cloud_light(world_pos));
	shaded = shade != col ? shade * TONE * (1.0 - veiled.a) * sun_part : vec3(-1.0);
	EMISSION = veiled.rgb;
	// Lit as the pictures are: as if facing up and toward the viewer.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.6, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#ifdef OUTLINE
	ALPHA = 1.0;
#endif
	COMPAT_COLORS
#endif
}

#ifndef CASTER
void light() {
	float stretch = light_reach;
	vec3 lit = toon_light(LIGHT_IS_DIRECTIONAL ? NORMAL : LIGHT, LIGHT, LIGHT_COLOR,
		LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION, LIGHT_IS_DIRECTIONAL, lamp_gain.a, light_texel(light_xz), stretch);
	if (!LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += lit * lamp_gain.rgb;
	} else if (shaded.r >= 0.0 && ATTENUATION < 0.5) {
		DIFFUSE_LIGHT += sun_as(lit, ALBEDO, shaded);
	} else {
		DIFFUSE_LIGHT += compat_sun(lit, ALBEDO);
	}
}
#endif
