// The trees drawn in 3D (TreeVolumes; the pseudo-3D trees, plan step 2): a chunk's trees as one mesh of quads, each
// kept by its kind (CUSTOM0.x, see tools/art/trees/src/export_p3d.py, which wrote them from the approved mockups):
//   a clump of leaves (the oak's, the broadleaf species'): a card of one of the 8 leaf modules of its species' style
//     (codes), facing the camera at its place on the crown's body, lit leaf by leaf by the body's normal where the
//     leaf lies (p3d_ball.py's light 'mix' with SM5: the facing's steps joined by straight lines, a leaf's own random
//     a quarter step, half a step by the leaf's side of its clump, a soft heart), the dark disc under its leaves by the
//     clump's own normal; a broadleaf species' leaves as p3d_broadleaf.py lights them: each by its lump's true normal
//     where it lies (the lump's normal map, map_cells), a dot's side of its clump by where it lies (none near the
//     middle), the maple's outline half a step darker, the leaves of a species some steps off the oak's rule (the
//     acacia's flat top), its clumps' lift over the body a part of the oak's (smaller leaves); a sapling's leaf (a
//     module of 8 and more: one leaf, under the style's 8 in codes) a card of its own at its place, not lifted, lit by
//     the oak's rule with no curvature, its drawing mirrored where its way turns to the other side of the screen;
//   a frond (the spruce's, the fir's, the larch's, the pine's): the one frond drawing laid in 3D along its branch
//     (p3d_spruce.py: the edge toward the camera rolled up, mirrored when it grows to the right, its contour drawn
//     again where it ends on the screen), lit as conifer21's fronds are (the band of the crown's normal there, the
//     half turned from the sun a step darker, its strokes and its root third darker, a lit tip lighter); a pine's tuft
//     by its umbrella's ball instead (conifer21: each pixel by its place in the ellipse the umbrella's fronds cover on
//     the screen, lit softly from above, BALL_WRAP), its root third not darker (nothing over it);
//   a willow's bunch (p3d_willow_palms.py): one of its species' bunch drawings (bunch_cells: a cap of three blades over
//     hanging strands, the dark backing between them) on a card facing the camera at its anchor on the bell, lit as
//     the mockup lights it (hang_tones): its base step by the bell's normal there, a strand leaf lighter or darker by
//     the sun's way across the view and its place down the strand, a cap's heart where its blade faces the sun on the
//     screen; under its sector's void line (kind.w px under the anchor) no backing, and a bunch on the bell's far side
//     shows its leaves' inner side there, in the shade;
//   a palm's leaf (p3d_willow_palms.palm_leaf): a strip of quads along its blade (export_p3d.palm_leaf_quads, uv its
//     place on the blade: s along, v across), each pixel lit by palm22's rules for the leaf by itself: its base step
//     by its middle's normal and the sun, its distance from its own edge in pixels (by the screen's next pixels' place
//     on the blade: its outline half way to the darkest step), a fan's rim, core and midrib, a frond's fall from its
//     rachis to its toothed edges, the far half and the root darker; its light read where the pixel is nearest the
//     camera, as the mockup's raster keeps each pixel's nearest sample;
//   the dark core inside the crown: the oak's (a broadleaf's, round each ball of its body) lit as the body two steps
//     under its leaves, the willow's dark mass and the palm's heart (its bits 1) one flat step (its custom's), the
//     spruce's one flat dark step behind all its fronds (its far side alone);
//   a tube: the trunk, a limb, a root, its bark lying on it (p3d_tubes.py: the relief read from the species' bark
//     map at its place round and along the tube, so it turns with the tree, the pine's trunk (pine_pr2.RELIEF_R) and
//     the birch's (export_p3d.PALE) down to RELIEF_LOW thick; the steps by its normal and the sun, a
//     step darker in a shadow, never darker than its turned-away side; its rim a step darker, a halftone beside a
//     darker step), and the wood's outline one even tone round the trunk, limbs and roots together (OUTLINE), the
//     dead tree's down to its twigs (TWIG_OUTLINE_R: a twig a pixel or two wide all in the outline's tone); a palm's
//     wood (its bits 16) its diamond scales at any thickness, lit 0 / -1 with no halftones, its spikes and root nubs
//     all in the outline's tone off the trunk.
//   a face (export_p3d.py's p3d_wood): the cut of a stump, of a log's end, a break, one quad over its disc in its
//     plane, its drawing in `codes` (each texel's role and facing, face_facing): the wood's rings by its steps a band
//     darker by the face's turn from the sun, the sapwood by its facing to the sun, the rim in the outline's tone
//     where it faces away on the screen the way the face does, else lit bark (stump23's face_roles); a standing tree's
//     cut (its bit 1) is drawn only while it falls: on what its chunk keeps (the stump) and on the falling trunk.
// A felled tree falls as its own copy (TreeHits.fall, TreeVolumes.falling_mesh: COLOR.a + FALLING) turned
// over about its stump's cut (falls[i].y: the foot + the cut) as the pictured trees fell (fall_angle), crown
// and wood on one clock, the crown crushed on the ground (CRUSH_*), its wood over the cut but its roots; what still
// lies under the ground is drawn over it (its depth), spread toward the camera; it fades out lying. Its chunk keeps the wood under the cut (until it
// is rebuilt with the stump) and drops its crown.
// The copies (TreeVolumes.variant): the crowns' (cards and core: this code as it is), the wood's (TUBES: the tubes a
// pixel thinner, marking 4 in the stencil), the wood's outline (TUBES and OUTLINE, the wood's next pass: the tubes
// whole, drawn after everything opaque only where no tube marked the stencil and only at a tube's own rim, so the
// line runs round the trunk and roots together, never across them where one meets another; its side turned down on
// the screen, where the wood meets the ground, is its bark instead: user 2026-11-28 23:37 MSK), and the shadows'
// (CASTER). The light trees (whole_wood) leave the outline pass out and draw the wood whole.
// All by the sun where it stands in the world (sun_view turned back to the world), so a camera turn shows a tree's
// lit and shaded sides as they are. What hides what is the depth buffer's: the cards stand at their true depth, a
// clump LIFT nearer the camera than its place (it stands out of the body, p3d_ball.LIFT). The sun's shadow (of other
// trees, hills) is taken at the true point, as on the crown's shaded side; the tree's own casts none on it (the CASTER
// copy sinks it behind the crown, TreeVolumes.caster; a bush's leaves read it off its spheroid's sun side, vertex()).
// The wind sways the cards whole by whole pixels as the pictures' modules swayed (SWAY_*), a blow of the
// axe leans the tree, and the window round the player, the cut and the fog are as the pictures' were. A torch, a lantern or a
// fire lights each leaf, frond and tube by its own normal by where it stands in the world, in its rings by the distance
// in the world, as it lights the ground under the tree; the leaves let LEAF_THROUGH of it through to what of the crown
// is turned away from it (light()).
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
// Like a crown's for the player's silhouette (sprite_xray). Not on the APK (Mobile): there the crowns' mark cost the
// Huawei's Mali-G76 ~9 ms of a 42 ms frame (optimization row 13, 2026-12-13), so the silhouette shows through crowns.
#if CURRENT_RENDERER != RENDERER_MOBILE
stencil_mode write, compare_always, 3;
#endif
#endif
#endif
#endif

#define FOG_WAYS
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/tree_seasons.gdshaderinc"

// The share of a lamp's light that comes through the leaves to what of a crown is turned away from it (light()).
const float LEAF_THROUGH = 0.3;

// The drawings as codes (export_p3d.py): the leaf modules, the fronds; under them the ramps.
uniform sampler2D codes : filter_nearest;
// The row of `codes` the species' ramps start at (TreeVolumes.RAMP_W texels a row, COLOR.r its row: the leaves' 7
// steps first, the bark's 4 from 7, the dry leaves', the blossom's and the cut wood's further on).
uniform int ramps_y = 0;
// A frond drawing (TreeVolumes.DRAWINGS): its cell in `codes` (x, y, w, h), its rachis (root x, y, axis x, y; px of
// the drawing) and (its length, its half widths on the right and the left of the rachis, the length it is laid in 3D).
uniform vec4 frond_cells[16];
uniform vec4 frond_axes[16];
uniform vec4 frond_sizes[16];
// A set of leaf modules: where it begins in `codes` (x, y) and the middle of a module (x, y).
uniform vec4 module_cells[16];
// The row of `codes` under which each set of modules has its columns' tops (TreeVolumes.tops: a texel a column of a
// module, its red the first row with a leaf, 255 none), a dry crown's cap of snow lying over them; -1 none.
uniform int tops_at = -1;
// The row of `codes` the bushes' ramps start at (TreeVolumes.BUSH_RAMP texels a row: a bush's COLOR.r 128 + its row).
uniform int bush_ramps_y = 0;
// How much of the bushes' berries is ripe (Sky, as leaves.gdshader's).
global uniform float berry_amount;
// How ripe a fruit tree's fruit is (x) and how much of it hangs (y): Sky.fruit_ripe.
global uniform vec2 fruit_ripe;
// How dark the night is for the lamps (Sky, as grass.gdshader's: a bush's leaves read the sun's shadow off their place
// by day only, the lamps' light where they stand).
global uniform float night_glow;
// A set of a willow's bunch drawings (TreeVolumes.BUNCHES): where it begins in `codes` (x, y), its drawings a row and
// how many; and a drawing's size (w, h) and anchor (x, y; an odd drawing is mirrored: its anchor's x is w - 1 - x).
uniform vec4 bunch_cells[2];
uniform vec4 bunch_sizes[2];
// A bark map (TreeVolumes.bark; the bushes' from BUSH_BARKS on): its cell in `codes` (x, y, its columns round a tube,
// its rows along it).
uniform vec4 bark_cells[48];
// How much grows on a species' bark, by its bark map's index (trees.yaml's `bark_marks`, 0..1; a bush's none): moss up
// from its foot, lichens, drops of resin, hollows (bark_life).
uniform vec4 bark_marks[48];
// A broadleaf species' crown lumps' normal maps (by its bark map's index; export_p3d.lump_maps): where the first is
// in `codes` (x, y), how many a row (0: none, the oak's rule) and how many; and its lumps' heights over their middles
// and under them as parts of their radii (the maps are by the way from the middle in a lump's own frame).
uniform vec4 map_cells[48];
uniform vec2 map_heights[48];
// Trees shaken, falling (TreeHits, as leaves.gdshader's shakes): a falling tree's foot (xz; y its pivot: the foot + its stump's
// cut) and its turn, the way it falls (xz), the seconds since it began and its fade (0..1, once it lies).
uniform vec4 shakes[8];
uniform int shake_count = 0;
uniform vec4 falls[16];
uniform vec4 fall_ways[16];
uniform int fall_count = 0;
#ifndef CASTER
// The light trees of a weak phone (TreeVolumes.set_light, on the wood's material): no outline pass, so the wood is
// drawn whole, as wide as with its outline (user 2026-12-11), and this pass draws what the outline pass alone drew (a
// palm's spikes in the outline's tone).
uniform bool whole_wood = false;
#endif

const int KIND_CLUMP = 0;
const int KIND_FROND = 1;
const int KIND_CORE = 2;
const int KIND_FLAT_CORE = 3;
const int KIND_TUBE = 4;
const int KIND_BUNCH = 6;
const int KIND_PALM = 7;
// Each tree's own height off its look's (Growth.OWN_SPREAD, OWN_STEPS; the step in COLOR's alpha).
const float OWN_SPREAD = 0.15;
const float OWN_STEPS = 14.0;
const int KIND_FACE = 5;
// A falling tree's own corners: this added to COLOR.a (TreeVolumes.FALLING).
const float FALLING = 128.0;
// A tree's turn (Growth.turn_of): TURNS-ths of a full one (TreeLooks.TURNS), its low 3 bits in COLOR.a (under the step
// of its own height), its high ones in COLOR.b over the bark map x TURN_HIGH (TreeVolumes.TURN_HIGH, BARKS).
const float TURNS = 64.0;
const float TURN_HIGH = 32.0;
// Where the bushes' bark maps begin, behind the most a species has room for (TreeVolumes.BARKS).
const float BUSH_BARKS = 32.0;
// The fall (TreeHits.fall_at: keep the two alike): faster and faster to FALL_ANGLE in FALL_TIME,
// a bounce of FALL_BOUNCE in BOUNCE_TIME; crown and wood together.
const float FALL_TIME = 1.0;
const float FALL_ANGLE = PI / 2.0;
const float FALL_BOUNCE = 0.06;
const float BOUNCE_TIME = 0.25;
// A felled crown crushed on the ground (world units): its clumps, fronds and core that fall under CRUSH_LOW over the
// foot are pressed into a heap there at most CRUSH_HEAP deep under it, pushed aside from the trunk by CRUSH_SPREAD of
// the way they rose (the wood lies as it fell).
const float CRUSH_LOW = 0.7;
const float CRUSH_HEAP = 0.35;
const float CRUSH_SPREAD = 0.9;
// How far past a falling tree's cut its two copies may each draw its wood (world units), so no gap opens there.
const float CUT_ROOM = 0.01;
// The wood's colours in a ramp row (TreeVolumes.WOOD_AT: its 6 steps, then the resin's).
const float WOOD_AT = 26.0;
// A leaf module's side (px). A sapling's leaves are modules from 8 on (export_p3d.leaf_rows: 8 a row under the style's
// 8, each a leaf by itself, 4 and their mirrors), a leaf's clump of bits LEAF_BIT x (1 + its row) + its place: past
// every flag a clump takes (a sprout's 8, a cushion's 32 and 64).
const float MODULE = 30.0;
const float LEAF_BIT = 256.0;
// A bush's clump drawings (export_bush.py): a clump of LEAF_BIT x (1 + its row) + its place, the rows of its own set
// of modules (TreeVolumes._bushes), its POOL plain ones first and the same again with berries BUSH_BERRIES further on:
// a clump with BERRY_BIT shows those while its berries are ripe; a berry's pixel is a code's role 3 (a bush has no
// maple outline), + 4 its shine, + 8 its shade (BERRY_LIT; p3d_bush.berry_dots), a step darker (BERRY_SHADED) on the
// bush's side turned from the sun past BERRY_SIDE (the clump's normal there . the sun).
const float BERRY_BIT = 128.0;
const int BUSH_BERRIES = 16;
const vec3 BERRY_LIT = vec3(1.45, 1.0, 0.72);
const float BERRY_SHADED = 0.8;
const float BERRY_SIDE = -0.1;
// A juniper's berry (p3d_bush.juniper): one a frond with BERRY_BIT, 2 x 2 px (its shine, two middles, its shade) on
// its rachis between JUNIPER_BERRY of its length, where its own random puts it.
const vec2 JUNIPER_BERRY = vec2(0.35, 0.8);
// The oak's light (p3d_ball.py, the approved gifc: fn 'lin', SM5): the facing's middles of the bands 2..5 (lin), a
// leaf's own random (jd and jts), half a step by its side of its clump, a soft heart over HEART_D.
const vec4 LIN_D = vec4(-0.175, 0.15, 0.46, 0.81);
const float LEAF_JITTER = 0.05;
const float LEAF_SIDE = 0.5;
const float HEART_D = 0.75;
const float HEART_ADD = 0.5;
// The maple's leaf outline (a code's role 3) this much under the others' (module_maple.OUT_EXTRA).
const float MAPLE_OUT = 0.5;
// A willow's bunch (willow22's d1, d2, dp): its base step 4 where the bell's normal faces the sun over x, 3 over y,
// else 2; the palest step only over z. A strand's halves lit as approved where the sun's x across the view is
// BUNCH_SIDE_X (p3d_willow_palms.SIDE_X), alike where it is behind or in front of the camera; a cap's heart lit by
// the sun's way on the screen as long as BUNCH_SCREEN (SIDE_SCREEN), less where it is shorter.
const vec3 BUNCH_LIT = vec3(0.64, 0.36, 0.8);
const float BUNCH_SIDE_X = 0.46;
const float BUNCH_SCREEN = 0.51;
// A palm's leaf (p3d_willow_palms.palm_leaf with palms22.FAN_DRAW, FEATHER_DRAW; palm22.leaf_base): a fan's base step
// 4 / 3 / 2 where its middle faces the sun past PALM_FAN_LIT (a frond's by FRONDS_BANDS), a step down in the lower
// layer; a fan's rim (the pixel inside its outline) a step darker unless it faces the sun more than its middle, its
// core (deeper than PALM_FAN_RING px, 3 where it faces the sun more) PALM_FAN_CORE lighter, a whole step PALM_FAN_INNER
// px further in, none of it on the half turned from the sun (past PALM_SPLIT of its width, the sun PALM_SPLIT_SUN
// across it) near its rim, its midrib (PALM_FAN_MID along) at the base step, the palest step only where its middle
// faces the sun past PALM_FAN_PALE; a frond's step falling PALM_FEATHER_DROP from its rachis to its edges, half a step
// on its far half, a step past PALM_FEATHER_TIP, in half steps, its teeth (PALM_TEETH: how many along it, how deep, from
// where) cut from its edges; both a step darker at the root and one more (PALM_*_BASE along).
const vec2 PALM_FAN_LIT = vec2(0.64, 0.36);
const float PALM_FAN_RING = 2.0;
const float PALM_FAN_CORE = 0.5;
const float PALM_FAN_INNER = 4.0;
const vec2 PALM_FAN_MID = vec2(0.06, 0.88);
const vec2 PALM_FAN_BASE = vec2(0.12, 0.3);
const float PALM_FAN_PALE = 0.85;
const float PALM_SPLIT = 0.1;
const float PALM_SPLIT_SUN = 0.12;
const float PALM_FEATHER_DROP = 3.5;
const float PALM_FEATHER_TIP = 0.86;
const vec2 PALM_FEATHER_BASE = vec2(0.2, 0.4);
const float PALM_FEATHER_PALE = 0.92;
const vec3 PALM_TEETH = vec3(5.0, 0.6, 0.55);
// The oak's core: its bands (p3d_ball.BANDS), two steps under the leaves.
const vec4 CORE_BANDS = vec4(0.62, 0.30, 0.0, -0.35);
// How much nearer the camera a clump stands than its place, along the view's ray (px; p3d_ball.LIFT is 13 of
// height + depth at the default view).
const float LIFT = 9.19;
// How much nearer the camera than its clump's leaves a fruit stands (px, along the view's ray: the same place on the
// screen): enough to lie whole on the leaves of the clumps round it (TreeVolumes._fruits) while its clump faces the
// camera, so that it goes behind them bit by bit only as the crown turns it away; and how far its clump may turn from
// the camera (its normal . toward_camera) before it is left out (well behind the crown's rim, hidden there anyway).
const float FRUIT_LIFT = 16.0;
const float FRUIT_HIDDEN = -0.5;
// A sprout's clump (bit 8): only its drawing's middle, this many px round its hang point, the edge ragged (a whole
// module is a crown lump's part, larger than a sprout on a broken trunk).
const float SPROUT_R = 3.5;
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
// own frame (export_p3d.crown_shades), and its own azimuth round the axis there, which tells the tree's turn (to the
// nearest of TURNS: its own azimuth is in 256ths).
const float CROWN_SHADE_AZ = 16.0;
// How much nearer the camera a frond stands than its place, along the view's ray (px): the mockup's fronds hide the
// wood up to 2 of height + depth behind them (p3d_tubes.py, p3d_conifers.py), so a thin trunk's top or a twig at a
// pine tuft's root does not peep through the fronds round it.
const float FROND_LIFT = 1.414;
// As the pictures' were: the drawings' colours are the ground's at noon (TONE), the wind (SWAY_*), a blow of the axe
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
// A bush shaken by someone walking through it (BushBrush) leans fully from this high (world units: a bush is low).
const float BUSH_SHAKE_RISE = 0.5;
// How far over (pixels) a foot is taken for its pixel (the foot's snap in vertex): far past the floats' error, far
// short of a pixel.
const float FOOT_BIAS = 0.01;
const float DEPTH_TIE = 0.04;
// How much of its depth a tree loses toward the plane through its trunk, on its side toward the camera and behind (less:
// its far boughs would come over who stands behind it), from how high over its foot (world units), and how much of a
// point's height over that it may sink in depth at most.
const float FLAT = 0.94;
const float FLAT_BEHIND = 0.5;
const float FLAT_FROM = 0.5;
const float FLAT_KEEP = 0.7;
// The shadow's casters (CASTER): sunk along the light to the far side of the crown's spheroid (CUSTOM1), so the
// crown takes no shadow of its own while the ground and the trees behind take it where it falls; at most SINK_SHARE
// of a point's height over the foot (its shadow stays on the ground), and the tubes at least SINK (their own sides; a
// palm's trunk its own width: it takes no shadow of its own). A sapling's leaves, all low over the ground, as far as
// that whatever its spheroid: they would shade each other where the sun stands behind it, which its mockup does not
// draw (p3d_sapling.py: their shadows on the ground only).
const float SINK = 0.1;
const float SINK_SHARE = 0.75;
// How high over the foot the casters stay while snowdrifts lie (world units, x drift_size): over a trunk's collar of
// snow (Drifts._trunks: up to 0.28 high) and a low mound's top, so a tree's shadow falls on them, not under.
const float DRIFT_KEEP = 0.4;
// How much thinner the shadow's wood is than the drawn wood (px each side, at most half its radius; CASTER).
const float SHADE_THIN = 1.0;
// How far over a fire's or a torch's light its casters reach (world units, CASTER): the parts higher up are laid at
// this height (see the sinking in vertex()).
const float OMNI_ROOF = 0.02;
// The bark (p3d_tubes.py): a tube this thick (radius, px) or more shows the bark map, thinner ones a plain plate with
// darker sides (none under BARK_PLAIN); its rim, where the camera looks this far across it, a step darker; its outline
// (a tube OUTLINE_R thick or more) in the bark's colour, half a step under a lit plate's rim (OUTLINE_TONE: the user
// found the darkest steps' near black too stark, 2026-11-29) and darker by the light's bands as the bark is, so it
// never rings a dark side with a lighter line (a cast shadow cannot darken it: Compatibility gives a transparent pass
// no sun shadow); a pixel wide: the tube drawn that much thinner, the outline where the whole one's surface is
// within OUTLINE_RIM px of its silhouette (the stencil then keeps its last pixel); a side turned down on the screen
// within OUTLINE_DOWN (the cosine) is the wood's bottom.
const float BARK_THICK = 3.5;
// The pine's trunk, the birch's and its log and fallen trunk show the bark map down to this radius (px; the rim then as
// a thick tube's: p3d_conifers.py).
const float RELIEF_LOW = 1.5;
const float BARK_PLAIN = 1.6;
const float BARK_SIDE = 0.8;
const float BARK_RIM = 0.86;
// A tube whose middle line rises this steeply (its way's y) is a trunk's: its round wood stands on the plumb line
// (round_bark).
const float UPRIGHT = 0.7;
const float OUTLINE_R = 1.25;
// How the leaves of one tree differ from another's of its species: its hue between these two, its tone between LEAF_DIM's.
const vec3 LEAF_COOL = vec3(0.88, 0.97, 1.02);
const vec3 LEAF_WARM = vec3(1.04, 1.02, 0.94);
const vec2 LEAF_DIM = vec2(0.9, 1.07);
// The sun through the leaves: how much more of red, green and blue a leaf at the crown's rim shows with the sun behind it.
const vec3 LEAF_GLOW = vec3(0.8, 0.62, 0.1);
// The dead tree's (a tube's bits 4): its outline reaches its twigs (p3d_broadleaf.TWIG_OUTLINE_R), all its wood seen.
const float TWIG_OUTLINE_R = 0.5;
// A bare bush's wood (its leaves going or gone, p3d_bush.bare_twigs): thinner than this (px) a dark line half a step
// under the outline's tone, its band of the light by half steps, a step lighter on its edge toward the sun on the
// screen; as thick or more outlined (p3d_bush: every twig is, the thin ones all line).
const float BUSH_THICK = 0.45;
// A lump's normal map: its texels square (export_p3d.MAP_N).
const float MAP_N = 64.0;
const float OUTLINE_TONE = 1.5;
const float OUTLINE_RIM = 1.5;
const float OUTLINE_DOWN = 0.7071;

#ifdef CASTER
// The way toward the light that draws this shadow map, from world point `p` (shear undone): the sun's the same
// everywhere (its orthogonal map's own way back); a fire's or a torch's (a perspective face of its cube map) from `p`
// to where the light stands, sheared (PixelView.shear).
vec3 toward_light(vec3 p, mat4 inv_view, mat4 proj) {
	if (proj[3][3] > 0.5) {
		return normalize(unshear_dir(normalize(inv_view[2].xyz)));
	}
	return normalize(unshear_dir(inv_view[3].xyz - shear(p)));
}
#endif

#ifdef CASTER
// The spots of sun under the trees (TreeVolumes.spot): the crowns' shadows let the sun
// through where the world's ground has one, a cell SPOT_CELL wide at most one, so they lie still while the shadow goes
// over them, whatever tree throws it. `sun_spots` how large they are now (Sky: 0 none .. 1); a row of `codes`
// (TreeVolumes._spots) holds SPOT_SIDE x SPOT_SIDE cells over and over: the spot's middle in its cell, its radius.
global uniform float sun_spots;
uniform int spots_y = 0;
varying vec3 spot_at;
const float SPOT_CELL = 0.7;
const float SPOT_SIDE = 32.0;

bool spot_hole(vec2 p) {
	p /= SPOT_CELL;
	vec2 c = floor(p);
	vec2 m = mod(c, SPOT_SIDE);
	vec3 s = texelFetch(codes, ivec2(int(m.x + m.y * SPOT_SIDE), spots_y), 0).rgb;
	vec2 v = p - c - s.xy;
	// Ragged, as the gap in the leaves is.
	v += 0.07 * sin(v.yx * 17.0 + s.xy * 40.0);
	return dot(v, v) < s.z * s.z * sun_spots * sun_spots;
}
#endif

// The texel of `codes` the drawing shows (clumps, fronds) or the bark's place (around, along px).
// Whether a sprout's clump (bit 8, short of a sapling's leaf) leaves out this texel of its module: outside SPROUT_R
// round its middle.
bool sprout_cut(float bits, int di, vec2 at) {
	if (bits < 7.5 || bits > LEAF_BIT - 0.5) {
		return false;
	}
	int m = int(mod(bits, 8.0));
	vec4 mc = module_cells[di];
	float mid_x = m >= 4 ? MODULE - 1.0 - mc.z : mc.z;
	vec2 mid = mc.xy + vec2(float(m) * MODULE + mid_x + 0.5, mc.w + 0.5);
	vec2 t = floor(at);
	return length(t + 0.5 - mid) > SPROUT_R + 1.5 * fract(sin(dot(t, vec2(12.9898, 78.233))) * 43758.5453);
}

varying vec2 src;
// A frond's place on its card: along the rachis (0..1) and across it (px, + on the side its edge axis points); a
// pine's wood: x 1 where its crown hides the sun (CROWN_SHADE_AZ); a tube's and a face's y: below 0 cut away (a
// falling tree's copies: CUT_ROOM).
// z: the crown's baked shade there (AO_UNIT: 0 open to the sky .. 1), in the same slot (a phone's chip has few).
varying vec3 card_shade;
#define card card_shade.xy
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
// A falling tree's turn now (a quaternion) x (1 + its fade): its clumps' maps and its faces' facings are in its own frame.
varying flat vec4 fall_q;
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
// + AO_UNIT x a crown corner's baked shade, 0..15 (TreeVolumes.ranked, tools/art/trees/src/crown_shade.py: how little of
// the sky reaches it through the rest of its crown), and what the darkest is multiplied by (the user's pick, 2026-12-26).
const float AO_UNIT = 1048576.0;
const vec3 AO_DARK = vec3(0.70, 0.72, 0.70);

// The gaps in a broadleaf's crown, through which its limbs and what stands behind it show: a clump is left out where a
// smooth field in the tree's own space (`p` over its foot, by its random `own`: each tree its own gaps) is over
// GAP_OVER; and the share of a conifer's fronds left out.
const float GAP_OVER = 0.13;
const float FROND_GAPS = 0.1;

bool crown_gap(vec3 p, float own) {
	vec3 q = p * 1.3 + own * 40.0;
	return sin(q.x * 1.9 + 1.3 * sin(q.z * 1.3)) * sin(q.y * 2.1 + 1.1 * sin(q.x * 1.1)) * 0.6
		+ sin(q.z * 2.3 + q.y * 1.2) * 0.4 > GAP_OVER;
}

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

// A world direction in a tree's own frame: its turn (TURNS-ths of a full one, TreeVolumes.build) undone.
vec3 untwist(vec3 v, float turn) {
	float a = turn * (TAU / TURNS);
	float ca = cos(a);
	float sa = sin(a);
	return vec3(ca * v.x + sa * v.z, v.y, ca * v.z - sa * v.x);
}

// A direction in a tree's own frame back in the world's (untwist's way back).
vec3 twist(vec3 v, float turn) {
	return untwist(v, -turn);
}

// Where a fruit lies off its clump's place (TreeVolumes.fruit_off; world units): `ab` px across the clump's normal
// `n`, x along the level line across it, y down its slope (a normal straight up: x its tree's own x, turned `turn`):
// it turns with the tree as the clump does.
vec3 fruit_off(vec3 n, vec2 ab, float turn) {
	vec3 u = normalize(n);
	vec3 e1 = cross(u, vec3(0.0, 1.0, 0.0));
	e1 = length(e1) > 1e-3 ? normalize(e1) : twist(vec3(1.0, 0.0, 0.0), turn);
	return (e1 * ab.x + cross(u, e1) * ab.y) / TEXELS;
}

// A tube's outline reaches down to this radius (px): the dead tree's twigs too (its bits 4), a bare bush's (`bare`)
// all its wood but the thin twigs, which are lines of their own (BUSH_THICK).
float outline_r(float bits, bool bare) {
	return bare ? BUSH_THICK : (mod(floor(bits / 4.0), 2.0) > 0.5 ? TWIG_OUTLINE_R : OUTLINE_R);
}

// Whether a bush's wood is bare (its ramp row 128 or more, one going bare whose leaves have begun to fall).
bool bush_bare(float row, int year) {
	return row > 127.5 && year == YEAR_BARE && cards_left(year_leaves(year)) < 0.999;
}

float frond_band(float d) {
	return d > FRONDS_BANDS.x ? 5.0 : (d > FRONDS_BANDS.y ? 4.0 : (d > FRONDS_BANDS.z ? 3.0
		: (d > FRONDS_BANDS.w ? 2.0 : 1.0)));
}

// How far a falling tree has turned over `t` seconds after it began (TreeHits.fall_at).
float fall_angle(float t) {
	if (t < FALL_TIME) {
		float k = max(t, 0.0) / FALL_TIME;
		return FALL_ANGLE * k * k;
	}
	return FALL_ANGLE - FALL_BOUNCE * sin(PI * min(t - FALL_TIME, BOUNCE_TIME) / BOUNCE_TIME);
}

// `v` turned by `a` about `axis` (Rodrigues).
vec3 turned_by(vec3 v, vec3 axis, float a) {
	return v * cos(a) + cross(axis, v) * sin(a) + axis * dot(axis, v) * (1.0 - cos(a));
}

// `v` turned by the unit quaternion `q`.
vec3 quat_turn(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

// A face's texel's facing (its green and blue: octahedral, y up; p3d_wood.oct_code), in its tree's own frame.
vec3 face_facing(vec2 gb) {
	vec2 f = gb * (255.0 / 127.5) - 1.0;
	vec3 v = vec3(f.x, 1.0 - abs(f.x) - abs(f.y), f.y);
	if (v.y < 0.0) {
		v.xz = (1.0 - abs(v.zx)) * vec2(v.x >= 0.0 ? 1.0 : -1.0, v.z >= 0.0 ? 1.0 : -1.0);
	}
	return normalize(v);
}

int code_at(vec2 s) {
	return int(round(texelFetch(codes, ivec2(floor(s)), 0).r * 255.0));
}

// A frond drawing's code at `s`, 0 outside its cell `fc`.
int frond_code(vec2 s, vec4 fc) {
	return s.x < fc.x || s.y < fc.y || s.x >= fc.x + fc.z || s.y >= fc.y + fc.w ? 0 : code_at(s);
}

// A palm's leaf, cut out of its strip (sv: along 0..1, across -1..1; grow.py's palm): a frond's leaflets, PALM_LEAFLETS a
// side, swept toward its tip, the gaps between them opening from its rib out; a fan's blade round PALM_FAN_AT of its
// length, its rim split into PALM_FINGERS over its opening, on a thin stalk. x: whether the leaf is there; y: the place
// across its leaflet or finger, 0 its lit edge, 1 its shaded one.
const vec2 PALM_LEAFLETS = vec2(17.0, 0.12);
const vec3 PALM_FAN_AT = vec3(0.42, 0.58, 0.62);
const float PALM_FINGERS = 13.0;
const float PALM_OPENING = 4.3;
vec2 palm_cut(bool fan, vec2 sv, float ph) {
	float a = abs(sv.y);
	if (fan) {
		vec2 p = vec2(sv.x - PALM_FAN_AT.x, sv.y * PALM_FAN_AT.y);
		if (p.x < 0.0 && abs(p.y) < 0.045) {
			return vec2(1.0, 0.7);
		}
		float w = atan(p.y, p.x);
		float f = fract(w / PALM_OPENING * PALM_FINGERS + 0.5);
		float rim = mix(PALM_FAN_AT.z, 1.0, sqrt(1.0 - abs(2.0 * f - 1.0)));
		return vec2(abs(w) < PALM_OPENING * 0.5 && length(p) < rim * (1.0 - PALM_FAN_AT.x) ? 1.0 : 0.0, f);
	}
	float f = fract((sv.x - a * PALM_LEAFLETS.y) * PALM_LEAFLETS.x + ph);
	return vec2(a < 1.0 && (a < 0.16 || f > 0.10 + 0.38 * a) ? 1.0 : 0.0, f);
}

// A frond's teeth phase on the side of v (palm_leaf_words: 64ths, the side v < 0 first) from its word.
float palm_phase(float word, float v) {
	int w = int(round(word)) >> 10;
	return float(v < 0.0 ? (w & 63) : ((w >> 6) & 63)) / 64.0;
}

// Whether a bunch's row at `y` (px of its drawing) hangs under its sector's void line, `deep` px under its anchor.
bool in_void(float y, int set, float deep) {
	return floor(y) - bunch_sizes[set].w > deep;
}

void vertex() {
	vec4 cu = CUSTOM0;
	float bits = floor((cu.x + 0.5) / 8.0);
	int k = int(round(cu.x - bits * 8.0));
	// A bush's corner (TreeVolumes._bushes: COLOR.r 128 + its ramp row).
	bool bush = COLOR.r * 255.0 > 127.5;
	// A sapling's leaf: a clump of LEAF_BIT or more; a bush's such clump is one of its own clump drawings (BUSH_ROWS).
	bool sap_leaf = k == KIND_CLUMP && bits > LEAF_BIT - 0.5 && !bush;
	bool bush_clump = k == KIND_CLUMP && bits > LEAF_BIT - 0.5 && bush;
	// The tree's turn's low 3 bits and the step of its own height (TreeVolumes.build: COLOR's alpha, them + 8 x the
	// step, Growth.own_scale; its top bit left to other marks): its corners stand `own` times as far from its foot, so
	// what CUSTOM keeps in the look's own sizes (heights, radii, a frond's scale) grows with them; a leaf keeps its
	// pixels. COLOR's blue: its bark map (a bush's counted from BUSH_BARKS), + TURN_HIGH x the turn's high bits.
	float word = round(COLOR.a * 255.0);
	float blue = round(COLOR.b * 255.0);
	float bark_map = mod(blue, TURN_HIGH) + (bush ? BUSH_BARKS : 0.0);
	float own = 1.0 - OWN_SPREAD + floor(mod(word, 128.0) / 8.0) * (2.0 * OWN_SPREAD / OWN_STEPS);
	float high = cu.w * own;
	// The drawing and what the tree does over the year (TreeVolumes: COLOR.g, the drawing + 16 x the year).
	int gw = int(round(COLOR.g * 255.0));
	int di = gw & 15;
	// (A bush's: + 128 when picked, TreeVolumes.PICKED.)
	int year = (gw >> 4) & 7;
	// A bush's clump or juniper's frond with berries (BERRY_BIT) shows them while they are ripe (berry_amount: each by
	// its own random, as leaves.gdshader's), none once the bush is picked; the fragment sees the bit only then. Those it
	// keeps on its bare twigs in winter (YEAR_BERRIES: TreeVolumes._winter_clumps chose them) all show till picked.
	bool berried = bush && (k == KIND_CLUMP || k == KIND_FROND) && mod(floor(bits / BERRY_BIT), 2.0) > 0.5;
	bool berries = berried && (gw & 128) == 0 && (year == YEAR_BERRIES
		|| fract((k == KIND_CLUMP ? cu.z : hash12(VERTEX.xz * 5.3 + VERTEX.y * 2.9)) * 3.7) < berry_amount);
	// A falling tree's own copy (TreeVolumes.falling_mesh: the word's top bit).
	bool mine = word >= FALLING;
	float turn = mod(word, 8.0) + 8.0 * floor(blue / TURN_HIGH);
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
		if (length(shakes[i].xz - foot.xz) < 0.1 && !mine) {
			lean += shakes[i].w;
		}
	}
	int fi = -1;
	for (int i = 0; i < fall_count; i++) {
		if (length(falls[i].xz - foot.xz) < 0.1) {
			fi = i;
		}
	}
	// Autumn takes the leaves card by card, the outer quarters first (TreeVolumes.ranked: by its place in the crown, the
	// same whichever way the camera looks), a card gone drawn nowhere; the dark core shrinks to the spheroid's middle a
	// little ahead of them.
	// A willow's bunches lie one deep on its bell (its dark mass, a flat core, goes with them): they keep the
	// pictures' share, not cards_left's.
	bool one_deep = k == KIND_BUNCH || (k == KIND_CORE && mod(bits, 2.0) > 0.5);
	float left = one_deep ? year_leaves(year) : cards_left(year_leaves(year));
	// The crown's middle (CUSTOM1.x over the foot, as the tree grew): the core shrinks to it.
	vec3 cmid = foot + vec3(0.0, CUSTOM1.x * own, 0.0);
	bool season_gone = false;
	// The winter's wood (WINTER_BIT: the twigs, the wood the crown hid) shows while the leaves are going or gone.
	// A cushion of snow on a stump's cut (CUSHION_BIT, TreeVolumes._cushions): from the stumps' winter on.
	bool cushion = k == KIND_CLUMP && mod(floor(bits / CUSHION_BIT), 2.0) > 0.5;
	// A fruit on a clump of the crown (TreeVolumes._fruits: its corners at the clump's place, its rank in autumn and
	// own random the clump's, so it sways and falls with it).
	bool fruit = k == KIND_CLUMP && !bush && is_fruit(bits);
	bool fruit_gone = false;
	if ((k == KIND_CLUMP && !cushion) || k == KIND_FROND || k == KIND_BUNCH) {
		// Its own random: a clump's, a frond's or a willow's bunch's by its place (all its corners at its root or anchor).
		float rnd = k == KIND_CLUMP ? cu.z : hash12(VERTEX.xz * 3.1 + VERTEX.y * 1.7 + NORMAL.xz * 7.3);
		float quarter = floor(mod(CUSTOM1.w, AO_UNIT) / RANK_UNIT);
		float rank = one_deep ? mix(clamp(quarter, 0.0, 3.0) / 3.0, rnd, ONE_DEEP_MIX) : card_rank(quarter, rnd);
		season_gone = card_fallen(rank, left);
	} else if (cushion) {
		season_gone = !stump_winter(year);
	} else if (k == KIND_TUBE && mod(floor(bits / WINTER_BIT), 2.0) > 0.5 && mod(floor(bits / RIBBON_BIT), 2.0) > 0.5) {
		// (The limbs show all year, through the crown's gaps: TreeVolumes._opened.)
		season_gone = left >= 0.999;
	}
	// The gaps in a tree's crown: whole clumps left out (a fruit on one with it), here and there a frond.
	if (!bush && !cushion && ((k == KIND_CLUMP && (bits < 7.5 || fruit)) || k == KIND_FROND)) {
		season_gone = season_gone || (k == KIND_CLUMP
			? crown_gap((VERTEX - foot) / own, own_random(foot))
			: hash12(VERTEX.xz * 4.7 + VERTEX.y * 2.3) < FROND_GAPS);
	}
	bool falling = fi >= 0;
	// Where a falling tree turns over: its stump's cut over the foot (TreeHits: falls' y).
	float cut = falling ? falls[fi].y - foot.y : 0.0;
	// The foot on the middle of a pixel (as the pictures'), the whole tree with it: of the picture's pixel grid,
	// which runs through a point by the player while the view turns (grid_plane; on the world's own grid each tree
	// snapped to a new fraction of a pixel each frame of a turn and its trunk jumped to and fro, 2026-12-13). Taken
	// a hair over (FOOT_BIAS): a foot right on a pixel's corner, as one right under that point is all the turn
	// round, flipped between two pixels with the last bits of the floats.
	// (With the ground it stands on: ground_way.)
	vec3 aside = ground_way(foot);
	vec2 sp = grid_plane(foot + aside) * TEXELS;
	vec2 fix = (floor(sp + FOOT_BIAS) + 0.5 - sp) / TEXELS;
	vec3 shift = aside + vec3(right2.x * fix.x - view_up.x * fix.y, 0.0, right2.y * fix.x - view_up.y * fix.y);
	// A shaken tree leans in whole pixels, the more the higher.
	shift += right * (round(lean * clamp(high / (bush ? BUSH_SHAKE_RISE : SHAKE_RISE), 0.0, 1.0)) / TEXELS);
	vec3 p = VERTEX + shift;
	if (k == KIND_TUBE && mod(floor(bits / PIECE_BIT), 2.0) > 0.5 && stump_winter(year)) {
		// A piece of wood's layer of snow (logs23.snow_pass): the wood as much thicker where it lies.
		vec3 nw = normalize(NORMAL);
		p += nw * (layer_t(nw.y, cu.y * own) / TEXELS);
	}
	if (k == KIND_TUBE && bush && snow_grown() > 0.0 && bush_bare(COLOR.r * 255.0, year)) {
		// A bare bush's wood as much thicker where its patches of snow lie.
		p += normalize(NORMAL) * (BUSH_LIFT * smoothstep(BUSH_SNOW - 0.05, BUSH_SNOW + 0.1,
			twig_snow((VERTEX - foot) * TEXELS, own_random(foot), BUSH_PATCH)) * snow_grown() / TEXELS);
	}
	bool bare_tree = !bush && (year == YEAR_BARE || year == YEAR_DEAD);
	if (k == KIND_TUBE && bare_tree && mod(floor(bits / RIBBON_BIT), 2.0) < 0.5 && mod(floor(bits / PIECE_BIT), 2.0) < 0.5) {
		// A bare tree's limbs as much thicker as the snow lies on them.
		p.y += LIMB_LIFT * sqrt(clamp((normalize(NORMAL).y - 0.3) / 0.7, 0.0, 1.0)) * snow_grown() / TEXELS;
	}
	if (k == KIND_CORE || k == KIND_FLAT_CORE) {
		p = cmid + shift + (p - cmid - shift) * (one_deep ? one_deep_core(left) : core_left(left));
	}
	// The wind's move of a card (a pine's tuft keeps its light: it moves with the card).
	vec3 sway = vec3(0.0);
	bool ribbon = k == KIND_TUBE && mod(floor(bits / RIBBON_BIT), 2.0) > 0.5;
	// How much nearer its middle line a tube's corner was drawn (px).
	float sunk = 0.0;
#ifdef TUBES
#ifndef OUTLINE
	if (k == KIND_TUBE && !ribbon && !whole_wood && cu.y * own >= outline_r(bits, bush_bare(COLOR.r * 255.0, year))) {
		// A pixel thinner (a twig thinner than that, all of it): the OUTLINE pass draws its last pixel round all the
		// wood together (the light trees' wood, whole_wood, keeps it).
		sunk = min(cu.y * own, 1.0);
		p -= normalize(NORMAL) * (sunk / TEXELS);
	}
#endif
#else
#ifdef CASTER
	if (k == KIND_TUBE && !ribbon) {
		// The shadow's wood thinner by SHADE_THIN (at most half its radius): the map's filter spreads a shadow's edge
		// about a texel each way (a phone's 1024 map: a pixel), so a thin trunk's shadow came out half again as wide.
		p -= normalize(NORMAL) * (min(cu.y * own * 0.5, SHADE_THIN) / TEXELS);
	}
#endif
	if ((k == KIND_CLUMP || k == KIND_FROND || k == KIND_BUNCH || k == KIND_PALM) && !mine) {
		// The wind: a card moves whole, by whole pixels (as the pictures' sway_texel did); a palm's leaf too, as high as
		// its crown (CUSTOM1.x), its own random by its words.
		bool palm = k == KIND_PALM;
		float h = palm ? CUSTOM1.x * own : high;
		float bend = clamp((h - SWAY_FROM) / SWAY_RISE, 0.0, 1.0);
		float gust = SWAY_PX + length(wind) * SWAY_WIND;
		float ph = game_time * SWAY_SPEED + hash12(foot.xz * 1.7) * 6.2832 - h * SWAY_WAVE
			+ (palm ? hash12(vec2(cu.z, cu.y) * 1e-4) : hash12(VERTEX.xz * 3.1 + high)) * SWAY_APART;
		vec2 d = vec2(sin(ph) * gust + dot(wind, right2) * SWAY_LEAN, sin(ph * 1.7 + 1.3) * gust * SWAY_BOB);
		d = round(clamp(d * bend * bend, -SWAY_ROOM, SWAY_ROOM));
		sway = (right * d.x + down * d.y) / TEXELS;
		p += sway;
	}
#endif
	// A falling tree turned over about its cut, the whole tree on one clock, a point and its normal (a cut's
	// face down: the trunk's bottom).
	vec3 dir_n = k == KIND_FACE && mine ? -NORMAL : NORMAL;
	vec3 fall_axis = vec3(1.0, 0.0, 0.0);
	float fall_a = 0.0;
	vec3 pivot = foot + shift + vec3(0.0, cut, 0.0);
	if (mine && falling) {
		// The whole tree on one clock: its crown and its wood together (user 2026-11-29: the wood fell first).
		fall_a = fall_angle(fall_ways[fi].z);
		fall_axis = normalize(cross(vec3(0.0, 1.0, 0.0), vec3(fall_ways[fi].x, 0.0, fall_ways[fi].y)));
		p = pivot + turned_by(p - pivot, fall_axis, fall_a);
		dir_n = turned_by(dir_n, fall_axis, fall_a);
		// Crushed on the ground: what would go under it is pressed up into a low heap over it, spread aside from
		// the trunk (user 2026-11-29: the crown crumples on the ground).
		float under = foot.y + CRUSH_LOW - p.y;
		if (under > 0.0 && k != KIND_TUBE && k != KIND_FACE) {
			float lift = under - CRUSH_HEAP * (1.0 - exp(-under / CRUSH_HEAP));
			float side = dot(p - pivot, fall_axis) >= 0.0 ? 1.0 : -1.0;
			p += vec3(0.0, lift, 0.0) + fall_axis * side * lift * CRUSH_SPREAD;
		}
	}
	vec3 at = p;
	// A twig as a ribbon (p3d_seasons.ribbon_quads: a quad a stretch, not a tube's faces): its corners on its middle line
	// (NORMAL the way along it), laid out across it (UV.x: -1, 1) facing the camera (the light, for its shadow) as wide
	// as the mockup draws it, a pixel narrower where the outline pass draws its last pixel (as a tube); `side` gives its
	// normal across it (the fragment rounds it).
	vec3 side = vec3(0.0);
	// How far off its middle line (px) the ribbon's corner is, over the twig's half width; with snow, the side up on the
	// screen (1, -1; 0 none), where the ribbon has TWIG_SNOW px more for it.
	float across = 0.0;
	float half_w = 1.0;
	float snow_side = 0.0;
	if (ribbon) {
#ifdef CASTER
		vec3 face = toward_light(p, INV_VIEW_MATRIX, PROJECTION_MATRIX);
#else
		vec3 face = toward;
#endif
		side = cross(normalize(dir_n), face);
		side = length(side) > 1e-4 ? normalize(side) : right;
		float rt = cu.y * own;
		float hw = sqrt(rt * rt + TWIG_KEEP);
#ifdef TUBES
#ifndef OUTLINE
		if (rt >= outline_r(bits, false) && !whole_wood) {
			hw = max(hw - min(rt, 1.0), 0.3);
		}
#endif
#endif
		across = UV.x * hw;
		half_w = hw;
#ifndef CASTER
		if (bare_tree && snow_grown() > 0.0) {
			snow_side = side.y >= 0.0 ? 1.0 : -1.0;
			across += UV.x * snow_side > 0.0 ? snow_side * TWIG_SNOW : 0.0;
		}
#endif
		at = p + side * (across / TEXELS);
	}
	// A tube's drawing is its species' bark map, a face's too (its drawing is under it in `codes`); a palm's leaf
	// keeps its words. A tube's radius, an oak clump's curvature (a broadleaf's: below; a sapling's leaf none) and a
	// bunch's void depth (px: its drawing keeps its pixels) as its tree grew.
	// (A juniper's frond keeps its BERRY_BIT only while its berry shows.)
	kind = vec4(float(k), berried && !berries ? bits - BERRY_BIT : bits,
		k == KIND_TUBE || k == KIND_FACE ? bark_map : (k == KIND_PALM ? cu.z : float(di)),
		k == KIND_TUBE || k == KIND_BUNCH ? cu.y * own
			: (k == KIND_CLUMP ? (sap_leaf ? 0.0 : cu.y / own) : cu.y));
	card_shade = vec3(0.0, 0.0, floor(CUSTOM1.w / AO_UNIT) / 15.0);
	src = UV;
	if (k == KIND_FACE) {
		src = bark_cells[int(bark_map)].xy + UV;
	}
	if (k == KIND_TUBE) {
		// A row of the bark map a pixel along the tube, as long as it grew.
		src.y *= own;
	}
	if (k == KIND_TUBE || k == KIND_FACE) {
		// What a falling tree's copies keep of its wood: the falling one over the cut but its roots (bit 8), its chunk's
		// the stump's part under it until rebuilt; a standing tree keeps all.
		bool root = k == KIND_TUBE && mod(floor(bits / 8.0), 2.0) > 0.5;
		card.y = !falling ? 1e4 : (mine ? (root ? -1.0 : high - cut) : cut - high);
	}
#ifndef CASTER
	// (A cut's face: its tree's own random, as its wood's lit_data.w, and its turn.)
	lit_data = vec4(cu.z, k == KIND_FACE ? hash12(foot.xz * 0.37 + 11.0) : leaf_light(CUSTOM1.w), -1.0, k == KIND_FACE ? turn : 0.0);
	nrm = ribbon ? side * (across / half_w) : dir_n;
	if (snow_side != 0.0) {
		// A twig with snow (z 1): how level it lies, how much of its side is seen from the side (0 along the view), its
		// tree's own random; card.x the way across it (px, + up).
		float level = length(normalize(dir_n).xz);
		card.x = across * snow_side;
		lit_data = vec4(smoothstep(0.35, 0.75, level), clamp(abs(side.y) / max(level, 0.05) * 1.3, 0.0, 1.0), 1.0,
			own_random(foot));
	}
#ifdef TUBES
	if (k == KIND_TUBE && !ribbon && mod(floor(bits / 16.0), 2.0) < 0.5) {
		// The round wood (the fragment's round_normal): its normal times how far the corner stands off the tube's middle
		// line (its radius, less what the outline's pass draws; the light trees' coarser faces' corners stand out by
		// the same share all round) and that distance in src.x, so that across a face both run as a pixel's place off
		// that line does; its bark laid on it (round_bark) from the tree's own lit_data.w.
		float off = max(cu.y * own - sunk, 0.01);
		nrm = dir_n * off;
		src.x = off;
		lit_data.w = hash12(foot.xz * 0.37 + 11.0);
	}
#endif
	fall_q = vec4(fall_axis * sin(fall_a * 0.5), cos(fall_a * 0.5)) * (1.0 + (mine && falling ? fall_ways[fi].w : 0.0));
	float species = bark_map;
	vec4 lumps = map_cells[int(species)];
	if (k == KIND_CLUMP && lumps.z > 0.5 && (bits < 7.5 || bush_clump)) {
		// A broadleaf's clump (a bush's too: its lumps' maps in one frame for all of them, export_bush.py): its word
		// (cu.y) its lump's map x 4096 + how far its middle is from the lump's (1/16 px), its normal the way from there;
		// the map's place in `codes` (z, w + 4096 x the tree's turn), its species (map_heights) for the
		// drawing's index, which a clump's light does not need.
		float tile = floor(cu.y / 4096.0);
		kind.z = species;
		kind.w = (cu.y - tile * 4096.0) / 16.0 * own;
		vec2 at0 = lumps.xy + vec2(mod(tile, lumps.z), floor(tile / lumps.z)) * MAP_N;
		lit_data.zw = vec2(at0.x, at0.y + 4096.0 * turn);
	}
	if (k == KIND_BUNCH) {
		// A willow's bunch: its base step by the bell's normal at its anchor, that normal's facing to the sun, and
		// whether it is on the bell's far side (its leaves in the voids show their inner side, in the shade).
		float d = dot(normalize(NORMAL), L);
		lit_data = vec4(d > BUNCH_LIT.x ? 4.0 : (d > BUNCH_LIT.y ? 3.0 : 2.0), d,
			dot(NORMAL, toward_h) < 0.0 ? 1.0 : 0.0,
			round((normalize(NORMAL).y + 1.0) * 32.0) + 128.0 * floor(hash12(VERTEX.xz * 3.1 + VERTEX.y * 1.7) * 64.0));
	}
	if (k == KIND_PALM) {
		// A palm's leaf (export_p3d.palm_leaf_words): its middle's normal and its azimuth in its tree's own frame (the
		// sun turned there: the tree's turn undone), so its base step by its middle's facing to the sun (and that
		// facing, the palest step's) and the sun's way across it (its far half).
		vec3 lt = untwist(L, turn);
		int nw = int(round(cu.y));
		vec3 nm = normalize(vec3(float(nw & 255), float((nw >> 8) & 255), float((nw >> 16) & 255)) / 127.5 - 1.0);
		float phi = float(int(round(cu.z)) & 1023) / 1024.0 * TAU;
		float d = dot(nm, lt);
		bool fan = mod(floor(bits / 2.0), 2.0) > 0.5;
		float b = fan ? (d > PALM_FAN_LIT.x ? 4.0 : (d > PALM_FAN_LIT.y ? 3.0 : 2.0)) : frond_band(d);
		lit_data = vec4(b - mod(bits, 2.0), d, dot(vec3(sin(phi), 0.0, cos(phi)), lt), 0.0);
	}
	if (k == KIND_TUBE && mod(floor(bits / 2.0), 2.0) > 0.5) {
		// A pine's wood: whether its crown hides the sun from this corner (card.x, its crown's shade; cu.z: the
		// corner's azimuth round the axis in its tree's own frame, 256ths of a turn, + 256 x the bits of the
		// azimuths of the sun hidden there). The tree's turn: the corner's azimuth now less its own, to the nearest
		// TURNS-th.
		int pk = int(round(cu.z));
		vec2 q = VERTEX.xz - foot.xz;
		float turned = atan(q.y, q.x) - float(pk & 255) * (TAU / 256.0);
		turned = round(turned / (TAU / TURNS)) * (TAU / TURNS);
		float az = (atan(L.z, L.x) - turned) / TAU * CROWN_SHADE_AZ;
		int bin = int(mod(round(az), CROWN_SHADE_AZ));
		card.x = mine ? 0.0 : float((pk >> (8 + bin)) & 1);
	}
#endif
	if (cushion) {
		// A cushion of snow (drawn with the wood, its corners at its cut's middle, its normal the cut's: cu.y its
		// radius, cu.z its own random): a card facing the camera over all of it (card: the corner's place from the
		// cut's middle, px, x right, y down), nearer the camera than the cut by its radius (over its near rim). Its
		// thickness, the cut's slope on the screen (g: its rise a px right and toward the camera) and its own random,
		// the stump's mixed in, for the fragment (stump23.snow_layer's columns).
		float rc = cu.y * own;
		vec3 nc = normalize(dir_n);
		vec2 g = vec2(-dot(nc, right), -dot(nc, toward_h)) / max(nc.y, 0.2);
		float t0 = clamp(CUSHION_T * rc * (mod(floor(bits / BREAK_BIT), 2.0) > 0.5 ? CUSHION_BREAK : 1.0),
			CUSHION_T_LO, CUSHION_T_HI);
		vec2 rw = cushion_radii(rc) * (1.0 + CUSHION_WOB);
		float lean = view_slope * abs(g.x) * rw.x;
		float deep = rw.y * max(view_squash - view_slope * g.y, 0.2);
		vec2 off = vec2(mix(-1.0, 1.0, UV.x) * (ceil(rw.x) + 2.0),
			UV.y < 0.5 ? -(deep + lean + view_slope * t0 * 3.4 + 2.0) : deep + lean + CUSHION_OVER + 2.0);
		card = off;
		kind.z = fract(cu.z + hash12(foot.xz * 1.37 + 5.0));
		kind.w = rc;
#ifndef CASTER
		at = p + toward * (rc / TEXELS) + (right * off.x + down * off.y) / TEXELS;
		lit_data = vec4(g, t0, 0.0);
#endif
#ifndef TUBES
	} else if (fruit) {
#ifdef CASTER
		at = p;
#else
		// A fruit (TreeVolumes._fruits): its word (cu.y) its place off its clump's (fruit_off's px + 8, 4 bits each),
		// its size less 2 (2 bits), whether in pairs and whether it ripens on the tree (a bit each), its own random (10
		// bits). A card as wide and high as the fruit (a pair: both) on its clump's card where that place comes on the
		// screen, whole pixels off the card's middle (on a pixel's middle: they move together by whole pixels as the
		// camera turns), as much nearer the camera as the place is, and FRUIT_LIFT more, so that it lies whole on
		// the leaves of the clumps round it; drawn as much as is ripe (fruit_ripe.y; berry_amount for one that hangs
		// ripe), by its own random and its tree's, not on a picked tree, nor on a falling one, nor while its clump
		// turns far from the camera (FRUIT_HIDDEN: the crown hides it).
		int fw = int(round(cu.y));
		float fsize = float(((fw >> 8) & 3) + 2);
		bool fpair = ((fw >> 10) & 1) != 0;
		bool fripens = ((fw >> 11) & 1) != 0;
		float fown = fract(float(fw >> 12) / 1024.0 + hash12(foot.xz * 1.37 + 3.0));
		float hangs = year == YEAR_BERRIES ? 1.0 : (fripens ? fruit_ripe.y : berry_amount);
		fruit_gone = season_hash(vec2(fown * 97.0, 11.0)) >= hangs || (gw & 128) != 0 || mine || falling
			|| dot(normalize(dir_n), toward) < FRUIT_HIDDEN;
		vec3 c = p + toward * (LIFT * leaf_lift(CUSTOM1.w) / TEXELS);
		vec2 cs = grid_plane(c) * TEXELS;
		vec2 cf = floor(cs) + 0.5 - cs;
		c += (right * cf.x + down * cf.y) / TEXELS;
		vec3 o = fruit_off(dir_n, vec2(float(fw & 15), float((fw >> 4) & 15)) - 8.0, turn);
		vec2 room = fpair ? vec2(fsize * 2.0, fsize + 1.0) : vec2(fsize);
		vec2 off = round(screen_plane(o) * TEXELS) - floor(room * 0.5) - 0.5 + UV * room;
		at = c + toward * (FRUIT_LIFT / TEXELS + dot(o, toward)) + (right * off.x + down * off.y) / TEXELS;
		card = UV * room;
		kind.w = fsize + (fpair ? 16.0 : 0.0) + (fripens ? 32.0 : 0.0);
		lit_data = vec4(fown, dot(normalize(dir_n), L), -1.0, 0.0);
#endif
	} else if (k == KIND_CLUMP || k == KIND_BUNCH) {
		// A clump's module: its style's (a sprout's: bit 8, on no crown lump), a sapling leaf's its own (8 + 8 x its
		// leaf row + its place: LEAF_BIT), a bush's clump its drawing in its bush's set (8 x its row + its place, the
		// same with berries BUSH_BERRIES on while they show).
		int m = k == KIND_CLUMP ? (sap_leaf ? 8 * int(bits / LEAF_BIT) + int(mod(bits, 8.0))
				: (bush_clump ? 8 * (int(bits / LEAF_BIT) - 1) + int(mod(bits, 8.0)) + (berries ? BUSH_BERRIES : 0)
				: int(mod(bits, 8.0))))
			: int(bits);
		vec2 off;
		if (k == KIND_CLUMP) {
			if (sap_leaf) {
				// A sapling's leaf: its way (x, z in the tree's own frame, packed in its word) turned with the tree
				// (its turn); drawn mirrored the other way where it has turned to the other side of the screen.
				int pw = int(round(cu.y));
				vec2 w0 = vec2(float(pw & 255), float((pw >> 8) & 255)) / 127.5 - 1.0;
				float tt = -turn * (TAU / TURNS);
				vec2 wt = vec2(cos(tt) * w0.x + sin(tt) * w0.y, -sin(tt) * w0.x + cos(tt) * w0.y);
				float sx = dot(wt, right2);
				if (abs(w0.x) > 0.2 && abs(sx) > 0.2 && (sx > 0.0) != (w0.x > 0.0)) {
					m ^= 4;
				}
			}
			vec4 mc = module_cells[di];
			float mid_x = (m & 4) != 0 ? MODULE - 1.0 - mc.z : mc.z;
			vec2 corner = UV * MODULE;
			off = corner - vec2(mid_x + 0.5, mc.w + 0.5);
			// 8 modules a row: the style's 8, then its sapling leaves' rows.
			src = mc.xy + vec2(float(m & 7), float(m >> 3)) * MODULE + corner;
		} else {
			// A bunch hangs from its anchor; card is its place in the drawing (px), for the voids.
			vec4 bc = bunch_cells[di];
			vec4 bs = bunch_sizes[di];
			int cols = max(int(bc.z), 1);
			float ax = m % 2 == 1 ? bs.x - 1.0 - bs.z : bs.z;
			vec2 corner = UV * bs.xy;
			off = corner - vec2(ax + 0.5, bs.w + 0.5);
			src = bc.xy + vec2(float(m % cols), float(m / cols)) * bs.xy + corner;
			card = corner;
		}
#ifdef CASTER
		// Facing the light, as the light sees the crown.
		vec3 lw = toward_light(p, INV_VIEW_MATRIX, PROJECTION_MATRIX);
		vec3 e1 = normalize(abs(lw.y) > 0.99 ? right : cross(vec3(0.0, 1.0, 0.0), lw));
		vec3 e2 = cross(lw, e1);
		at = p + (e1 * off.x - e2 * off.y) / TEXELS;
#else
		// Nearer the camera than its place (LIFT, a part of it for smaller leaves: leaf_lift), its middle on the
		// middle of a pixel, facing the camera.
		vec3 c = p + toward * (sap_leaf ? 0.0 : LIFT * leaf_lift(CUSTOM1.w) / TEXELS);
		vec2 cs = grid_plane(c) * TEXELS;
		vec2 cf = floor(cs) + 0.5 - cs;
		c += (right * cf.x + down * cf.y) / TEXELS;
		at = c + (right * off.x + down * off.y) / TEXELS;
#endif
	} else if (k == KIND_FROND) {
		vec3 dir = normalize(dir_n);
		float sc = cu.y * own;
		bool top = mod(bits, 2.0) > 0.5;
		// A pine's tuft (bits 4) packs its scale x 64 and its umbrella's ellipse on the screen (half width, half
		// height, px x 2) as whole numbers (export_p3d.py).
		bool ball = mod(floor(bits / 4.0), 2.0) > 0.5;
		vec2 radii = vec2(1.0);
		if (ball) {
			int pk = int(round(cu.y));
			sc = float(pk & 255) / 64.0 * own;
			radii = vec2(float((pk >> 8) & 255), float((pk >> 16) & 255)) * (0.5 * own);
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
		float tuft_d = ball ? (bush ? BUSH_TUFT_DEEP : TUFT_DEEP) : 0.0;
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
			vec3 mid = p - sway + (dir * o.x + e * o.y + vec3(0.0, o.z, 0.0)) * own / TEXELS;
			nrm = vec3((screen_plane(at - sway) - screen_plane(mid)) * TEXELS / radii, 0.0);
			// Its leaves' light off the rule (a bush's: the juniper's 1) in quarter steps x 4 + its way's facing to the
			// sun + 1 (a berry's side, p3d_bush.berry_dots): the fragment finds its band by its place in the ellipse.
			lit_data = vec4(-inner, round(leaf_light(CUSTOM1.w) * 4.0) * 4.0 + clamp(dot(dir, L), -1.0, 1.0) + 1.0,
				dot(e, L), 0.0);
		} else {
			vec3 d0 = normalize(NORMAL);
			vec3 ncr = top ? normalize(vec3(0.0, 1.0, 0.0) + toward_h * 0.6)
				: normalize(normalize(vec3(d0.x, 0.0, d0.z)) * cos(cu.z) + vec3(0.0, sin(cu.z), 0.0));
			ncr = turned_by(ncr, fall_axis, fall_a);
			if (mine && falling && !top) {
				// Lying, the fronds seen from over it are the ones going aside (those going up are edge-on), their crown
				// normals turned level: tilted up again by the crown's angle there (cu.z), as the crown's top over them
				// faces the sun, or the whole crown went dark as it fell (user 2026-11-30). Its way round stays the
				// turned one: the side away from the sun stays in the shade.
				vec2 h = ncr.xz;
				float hl = length(h);
				vec3 up_n = normalize(vec3(h.x / max(hl, 1e-4) * cos(cu.z), sin(cu.z), h.y / max(hl, 1e-4) * cos(cu.z)));
				ncr = normalize(mix(ncr, up_n, smoothstep(0.05, 0.3, hl) * clamp(fall_a / FALL_ANGLE, 0.0, 1.0)));
			}
			float dl = dot(ncr, L);
			lit_data = vec4(frond_band(dl) - inner, dl, dot(e, L), top ? 1.0 : 0.0);
			// The crown's normal where the frond lies, for a lamp's light (the fragment reads no other nrm of it).
			nrm = ncr;
		}
		// Nearer the camera along the view's ray: the same place on the screen.
		at += toward * (FROND_LIFT / TEXELS);
#endif
#endif
	}
#ifdef CASTER
	// Sunk along the light to the far side of the crown's spheroid (CUSTOM1: its middle's height over the foot,
	// half height, radius): the sun's. A fire's or a torch's real shadow (Effects.pick_shadow_fires) falls only on the
	// ground and the things (PixelView.real_shadow: the trees are lit by its twin, unshaded), so nothing sinks there.
	bool omni = PROJECTION_MATRIX[3][3] < 0.5;
	vec3 lw = toward_light(at, INV_VIEW_MATRIX, PROJECTION_MATRIX);
	// As the tree grew, never smaller: a lower tree's leaves keep their pixels, so reach as far past its body; a
	// falling tree's spheroid turned with it (the ray taken in its own frame).
	vec3 rad = max(vec3(CUSTOM1.z, CUSTOM1.y, CUSTOM1.z) * max(own, 1.0), vec3(0.1));
	vec3 mid = pivot + turned_by(foot + shift + vec3(0.0, CUSTOM1.x * own, 0.0) - pivot, fall_axis, fall_a);
	vec3 q = turned_by(at - mid, fall_axis, -fall_a) / rad;
	vec3 dq = -turned_by(lw, fall_axis, -fall_a) / rad;
	float qa = dot(dq, dq);
	float qb = dot(q, dq);
	float disc = qb * qb - qa * (dot(q, q) - 1.0);
	float t = disc > 0.0 ? max((-qb + sqrt(disc)) / qa, 0.0) : 0.0;
	if (k == KIND_TUBE || k == KIND_FACE) {
		// A palm's wood (bits 16) sunk past its own far side: the mockup lights its trunk by n . L alone, while the
		// shadow's light in the drawn world (PixelView.light_dir) is not L, so the trunk's own shadow darkened half of
		// it seen side on.
		t = max(t, k == KIND_TUBE && mod(floor(bits / 16.0), 2.0) > 0.5 ? (2.0 * cu.y * own + 1.0) / TEXELS : SINK);
	}
	// Never under the snowdrifts (DRIFT_KEEP over the foot while they lie, drift_size): sunk lower, the trunk's and the
	// low boughs' shadow went under the collar of snow round the foot, the collar lit over it.
	float over = max(at.y - foot.y, 0.0);
	float low = min(SINK_SHARE * over, max(over - DRIFT_KEEP * drift_size(), 0.0)) / max(lw.y, 0.05);
	t = sap_leaf ? low : min(t, low);
	at -= lw * (omni ? 0.0 : t);
	if (omni) {
		// What stands higher than the fire or the torch throws its shadow up, onto nothing: laid flat at the light's
		// height, seen edge-on from it, it draws nothing into its map (a crown over a campfire filled a face of it).
		at.y = min(at.y, INV_VIEW_MATRIX[3].y + OMNI_ROOF);
	}
#endif
	// Gone to the foot: the crown of a falling tree's chunk's copy (its own copy falls), a standing tree's cut (bit 1)
	// but while it falls, and what the season leaves out (a card fallen, the winter's
	// wood in summer, a stump's cushion of snow out of its winter).
	// A winter's clump of berries (YEAR_BERRIES) goes with its berries.
	bool gone = season_gone || fruit_gone || (falling && !mine && k != KIND_TUBE && k != KIND_FACE)
		|| (bush && year == YEAR_BERRIES && !berries)
		|| (!falling && k == KIND_FACE && mod(bits, 2.0) > 0.5);
#ifdef CASTER
	// A felled tree's shadow goes as it fades out lying (halfway through its fade); a cushion of snow casts none (as
	// the pictures' stumps: their shadow is the wood's).
	gone = gone || (mine && falling && fall_ways[fi].w > 0.5) || cushion || fruit;
	// Where the sun would lay this point on the level of the tree's foot (the spots of sun: spot_hole); the wood and the
	// bushes let none through, nor does a lamp's shadow.
	spot_at = vec3(at.xz - L.xz * ((at.y - foot.y) / max(L.y, 0.05)),
		omni || bush || k == KIND_TUBE || k == KIND_FACE ? 0.0 : 1.0);
	VERTEX = gone ? foot : shear(at);
#else
	world_pos = at;
	foot_pos = foot + shift;
	// The species' ramp row + 256 x the year (the fragment's seasons) + 2048 x its drawing (a broadleaf's clump
	// keeps its species in kind.z: a dry crown's cap reads its modules' tops by the drawing).
	ramp_row = round(COLOR.r * 255.0) + 256.0 * float(year) + 2048.0 * float(di);
	VERTEX = gone ? foot : shear(at);
	if (mine && falling) {
		// Lying, what sinks under the ground is drawn over it (its depth only), spread toward the camera as
		// the pictured trees' falling crowns were.
		VERTEX.y = max(VERTEX.y, foot.y + 0.05 + 0.01 * (at.y - foot.y));
	}
	light_xz = VERTEX.xz;
	vec4 seen = VIEW_MATRIX * vec4(VERTEX, 1.0);
	seen.z += DEPTH_TIE * (0.1 + 0.9 * hash12(foot.xz * 3.7 + 11.0));
	if (PROJECTION_MATRIX[3][3] > 0.5 && !bush && !falling && !(k == KIND_TUBE && mod(floor(bits / PIECE_BIT), 2.0) > 0.5)) {
		// A tree is wholly in front of another or wholly behind it, as a picture (decision 455): its depth goes most of
		// the way (FLAT) along the view's ray to the upright plane through its trunk that faces the camera, so the crowns
		// of two trees do not come out of one another. Less near its ground, which would hide what went under it.
		float back = dot(at - foot - shift, toward_h) / max(dot(toward, toward_h), 0.1);
		back *= back > 0.0 ? FLAT : FLAT_BEHIND;
		back = min(back, max(at.y - foot.y - FLAT_FROM, 0.0) * FLAT_KEEP / max(toward.y, 0.1));
		seen.z -= back * toward.y;
	}
	POSITION = PROJECTION_MATRIX * seen;
	if (bush && !gone && !cushion && (k == KIND_CLUMP || k == KIND_FROND || k == KIND_CORE)) {
		// A bush's leaves take no shadow of their own, as a crown's (its casters sunk to its spheroid's far side): a
		// bush is too low for its casters to sink that far (SINK_SHARE), so the shadow is read where the point would
		// be on the plane touching its spheroid on the side toward the sun, in front of all its own casters while a
		// tree over it still shades it (Godot reads it at VERTEX, the picture drawn where POSITION puts it, as
		// the pictures' CROWN_LEAN was). Along the light in the drawn world (PixelView.light_dir), as far as that
		// plane: a straight measure, so a card's pixels between its corners reach it too. By day
		// only (the lamps light it at VERTEX).
		vec2 cast = vec2(0.0, -1.0) - sun_xz / max(sun_view.z, 0.05);
		vec2 run = view_up * view_slope - cast - view_up * dot(cast, view_up) * (view_squash - 1.0);
		vec3 lw = normalize(unshear_dir(normalize(vec3(run.x, 1.0, run.y))));
		vec3 rad = max(vec3(CUSTOM1.z, CUSTOM1.y, CUSTOM1.z) * max(own, 1.0), vec3(0.1));
		float t = length(rad * lw) - dot(at - foot - shift - vec3(0.0, CUSTOM1.x * own, 0.0), lw);
		VERTEX = shear(at + lw * (t * (1.0 - night_glow)));
	}
#endif
}

#ifndef CASTER
vec3 ramp(float k, float i) {
	if (k > 127.5) {
		// A bush's (TreeVolumes._bushes: its row in `codes`; its berries' colour at BUSH_RAMP_BERRY).
		return texelFetch(codes, ivec2(int(i), bush_ramps_y + int(k) - 128), 0).rgb;
	}
	return texelFetch(codes, ivec2(int(i), ramps_y + int(k)), 0).rgb;
}

// Where a bush's ramp row keeps its berries' colour (export_bush.py's `ramp`: 7 leaves, 4 bark, the berries).
const float BUSH_RAMP_BERRY = 11.0;
// Where a species' ramp row (a bush's) keeps the colour its leaves' middle step turns in autumn (TreeVolumes.AUTUMN_AT,
// BUSH_AUTUMN_AT), and foliage_tint's red in autumn (Sky.FOLIAGE[2]): how far the season is autumn's.
const int AUTUMN_AT = 11;
const int BUSH_AUTUMN_AT = 12;
const float AUTUMN_RED = 2.2;
// Where a species' ramp row keeps its fruit's colour (TreeVolumes.FRUIT_AT: alpha 0 none), past the next texel its
// other shades (alpha 0: the first); a fruit's size and whether in pairs come with its card (vertex()).
const int FRUIT_AT = 33;
// Where a ripening fruit's colours are (TreeVolumes.FRUIT_UNRIPE_AT: alpha 0 none, ripe all the time it hangs): green,
// then turning; how many steps it ripens in.
const int FRUIT_UNRIPE_AT = 38;
const float FRUIT_STAGES = 4.0;
// A ball fruit's lit rim (fruit_pixel's 4), between its middle and its shine.
const float FRUIT_LIT_SIDE = 1.2;

// A tree's fruit's pixel (fruit_card's 1 shine, 4 lit rim, 2 middle, 3 shade: BERRY_LIT, as a bush's berry) in its
// `shade` of the species' colours, a step darker on the crown's side turned from the sun (`facing` past BERRY_SIDE).
vec3 fruit_colour(float k, int part, int shade, float ripe, float facing) {
	float lit = part == 1 ? BERRY_LIT.x : (part == 3 ? BERRY_LIT.z : (part == 4 ? FRUIT_LIT_SIDE : BERRY_LIT.y));
	// (Its column worked out before the fetch: tools/lint.py shader_branches.)
	int column = shade == 0 ? FRUIT_AT : FRUIT_AT + 1 + shade;
	vec4 c = texelFetch(codes, ivec2(column, ramps_y + int(k)), 0);
	if (c.a < 0.5) {
		c = texelFetch(codes, ivec2(FRUIT_AT, ramps_y + int(k)), 0);
	}
	if (ripe < 0.999) {
		// Ripening (fruit_ripe): from green to its turning colour by half way, then to ripe.
		vec3 green = texelFetch(codes, ivec2(FRUIT_UNRIPE_AT, ramps_y + int(k)), 0).rgb;
		vec3 turning = texelFetch(codes, ivec2(FRUIT_UNRIPE_AT + 1, ramps_y + int(k)), 0).rgb;
		c.rgb = ripe < 0.5 ? mix(green, turning, ripe * 2.0) : mix(turning, c.rgb, ripe * 2.0 - 1.0);
	}
	return min(c.rgb * lit
		* (facing > BERRY_SIDE ? 1.0 : BERRY_SHADED), vec3(1.0));
}

// A bush's berry's pixel: its colour by its part (shine, middle or shade: BERRY_LIT), a step darker on the bush's side
// turned from the sun (`facing` past BERRY_SIDE), as p3d_bush.berry_dots draws it (its 255 the most).
vec3 berry_colour(float k, float part, float facing) {
	return min(ramp(k, BUSH_RAMP_BERRY) * part * (facing > BERRY_SIDE ? 1.0 : BERRY_SHADED), vec3(1.0));
}

// A lit edge of the bark's plates over its lightest step.
const vec3 EDGE_LIT = vec3(1.20, 1.16, 1.06);
// The columns of a species' bark map that holds three side by side (bark_maps.py: 64, 32 and 16 cells round); a palm's and a
// bush's hold one.
const float BARK_WIDE = 112.0;

// Ramp row k's bark at step s (0..3, halves mixed, as the pictures' bark_step was; 4 a plate's lit edge, EDGE_LIT).
vec3 bark_step(float k, float s) {
	float lo = floor(s);
	return mix(ramp(k, 7.0 + min(lo, 3.0)), ramp(k, 7.0 + min(lo + 1.0, 3.0)), s - lo) * mix(vec3(1.0), EDGE_LIT, max(s - 3.0, 0.0));
}

// The normal of a tube's round wood where a pixel looks at it: the pixel `side` (-1..1) of the radius its corners stand
// at off the tube's middle line, square to that line and to the way toward the camera (a2), so the way toward the
// camera (a1, square to the line) meets the round tube through its corners that far across: the vertex's nrm . a2 /
// src.x (exact across a face between two rings however it tapers). The faces' own normals and bark ran straight across
// each face, so while the camera turned a pixel saw another place of the round wood each frame, unevenly across the
// faces (user 2026-12-14: the bark rippled).
vec3 round_normal(float side, vec3 a1, vec3 a2) {
	return a1 * sqrt(max(1.0 - side * side, 0.0)) + a2 * side;
}

// How far the camera has turned round a tube (radians, as its round wood's angle runs from a1 toward a2 = way x a1):
// an upright one's by a1's bearing, another's from straight up off its middle line.
float tube_turn(vec3 way, vec3 a1) {
	if (abs(way.y) > UPRIGHT) {
		return sign(way.y) * atan(a1.x, a1.z);
	}
	vec3 r1 = normalize(vec3(0.0, 1.0, 0.0) - way * way.y);
	return atan(dot(a1, cross(way, r1)), dot(a1, r1));
}

// Where a tube's bark is under a pixel (n_p, s_p: its nrm and src): round (0..1 a round) and along (px). Round: a strip
// round the tube, a screen pixel to a cell, of n cells (the power of 2 nearest the round's length in pixels, so that a
// whole trunk has one: an oak's 64), moved a cell for each n-th of a round the camera turns (b.w, tube_turn): the bark
// moves with the turn a whole pixel at once and stands still between; `c` the tree's own. Along: the round wood's row
// under the pixel (the faces' rows rise and fall as they turn): `side` across and the face `dep` deep, of the radius
// its corners stand at (s_p.x x b.y px), b.x how far along a pixel nearer the camera is, b.z the radius's growth along.
// The faces' own bark (#1132: held on the screen a column of its map at a time) changed every 3.6 degrees of a turn,
// a column narrower than a pixel, half a trunk's pixels with it; held still (user 2026-12-14), it must turn with it.
// The third number is n.
vec3 round_bark(vec3 n_p, vec2 s_p, vec3 a1, vec3 a2, vec4 b, float c) {
	float side = clamp(dot(n_p, a2) / max(s_p.x, 1e-4), -1.0, 1.0);
	float dep = dot(n_p, a1) / max(s_p.x, 1e-4);
	float along = clamp((sqrt(max(1.0 - side * side, 0.0)) - dep) * s_p.x * b.y * b.x, -4.0, 4.0);
	float n = exp2(max(round(log2(TAU * max(s_p.x + b.z * along, 0.01) * b.y)), 3.0));
	return vec3(c + (floor(b.w * n / TAU) + dot(n_p, a2) * b.y) / n, s_p.y + along, n);
}

// A tube's step (0..3) where its normal is n and its bark's place uv (around 0..1, along px): the relief of bark map
// `map` (a tube BARK_THICK px thick or more, or `relief` for the pine's and the birch's: as thick as BARK_THICK down to it) or
// a plain plate (`cells` how many go round it: its own map of the three, BARK_WIDE), plus the band of n . L, `dark` steps darker (a shadow: 1) but never under the turned-away side.
float tube_step(vec3 n, vec2 uv, float r, float relief, vec3 L, vec3 toward, int map, float dark, bool rim, float cells) {
	r = r >= relief ? max(r, BARK_THICK) : r;
	n = normalize(n);
	float d = dot(n, L);
	float band = max((d > -0.05 ? 0.0 : (d > -0.36 ? -1.0 : -2.0)) - dark, -2.0);
	float nv = dot(n, toward);
	float across = sqrt(max(1.0 - nv * nv, 0.0));
	float rel = r < BARK_PLAIN ? 3.0 : (across > BARK_SIDE ? 2.0 : 3.0);
	if (r >= BARK_THICK) {
		vec4 bc = bark_cells[map];
		if (bc.z == BARK_WIDE) {
			bc.z = cells == 0.0 || cells > 32.0 ? 64.0 : (cells > 16.0 ? 32.0 : 16.0);
			bc.x += bc.z == 64.0 ? 0.0 : (bc.z == 32.0 ? 64.0 : 96.0);
		}
		ivec2 t = ivec2(bc.xy + vec2(min(floor(fract(uv.x) * bc.z), bc.z - 1.0), mod(floor(uv.y), bc.w)));
		rel = round(texelFetch(codes, t, 0).r * 255.0);
	}
	if (rim && r >= BARK_PLAIN && across > BARK_RIM) {
		rel -= 1.0;
	}
	return clamp(rel + band, 0.0, 4.0);
}

// Moss at step s (0..3, in the shade .. lit).
vec3 moss_step(float s) {
	return s < 0.5 ? vec3(0.19, 0.27, 0.15) : (s < 1.5 ? vec3(0.28, 0.38, 0.18)
		: (s < 2.5 ? vec3(0.39, 0.50, 0.23) : vec3(0.52, 0.61, 0.30)));
}

// Smooth noise (0..1) on the bark's texels p, x `n` of them round the wood (so it meets itself), its lumps `lump` texels.
float bark_noise(vec2 p, float n, vec2 lump, float own) {
	vec2 g = (p + 0.5) / lump;
	vec2 i = floor(g);
	vec2 f = g - i;
	f *= f * (3.0 - 2.0 * f);
	float w = max(floor(n / lump.x + 0.5), 1.0);
	vec4 x = vec4(mod(i.x, w), mod(i.x + 1.0, w), i.y, i.y + 1.0) + vec4(vec2(own * 71.0), vec2(own * 193.0));
	return mix(mix(hash12(x.xz), hash12(x.yz), f.x), mix(hash12(x.xw), hash12(x.yw), f.x), f.y);
}

// How many texels the bark's texel p stands off the middle of its cell's spot (cells `cell` texels, x a part of the
// round), and the cell's own random number.
vec3 bark_spot(vec2 p, vec2 cell, float own) {
	vec2 i = floor(p / cell);
	vec2 s = i + vec2(own * 131.0, own * 47.0) + cell.y;
	vec2 at = (i + 0.3 + 0.4 * vec2(hash12(s), hash12(s + 17.3))) * cell;
	return vec3(p - floor(at), hash12(s + 41.7));
}

// How high moss climbs a trunk of radius r (texels), `much` its species' share, `own` the tree's random, `side` 0..1 how
// near its mossy side.
float moss_high(float much, float own, float side, float r) {
	return much * mix(0.1, 1.0, hash12(vec2(own * 311.0, 5.0))) * mix(2.0, 17.0, side) * clamp(r / 9.0, 0.6, 1.7);
}

// What lives on the bark under a pixel (p its texel: round, along; n of them round; r its radius; `up` texels over the
// tree's foot; `lies` a lying piece's normal's y, -1 on standing wood; `band` the light's; `st` the bark's step there),
// `much` its species' (bark_marks), `own` the tree's own random: moss from its foot up, higher on one side of it, or
// along the top of a lying trunk; lichens; now and then a knot, with resin running from it, and a hollow; and each tree
// its own tone.
void bark_life(float row, vec2 p, float n, float r, float up, float lies, float band, bool line, float st, vec4 much,
		float own, inout vec3 col, inout vec3 shade) {
	vec2 mine = vec2(hash12(vec2(own * 311.0, 7.0)), hash12(vec2(own * 311.0, 9.0)));
	float tone = mix(0.88, 1.08, hash12(vec2(own * 311.0, 3.0)));
	col *= tone;
	shade *= tone;
	bool lying = lies > -0.99;
	// Its moss: how far under its edge (texels) the texel is, and the one over it.
	float m0 = bark_noise(p, n, vec2(4.0, 3.0), own);
	float under;
	float over;
	if (lying) {
		float some = bark_noise(p, 1.0, vec2(1.0, 14.0), own + 0.37);
		under = lies - 1.3 + much.x * mix(0.45, 1.2, hash12(vec2(own * 311.0, 5.0))) * (1.7 * some - 0.1) + (m0 - 0.5) * 0.9;
		over = 1.0;
	} else {
		float high = moss_high(much.x, own, 0.5 + 0.5 * cos(TAU * (p.x / n - own * 7.0)), r);
		under = high * (0.3 + 1.2 * m0) - up;
		over = high * (0.3 + 1.2 * bark_noise(p + vec2(0.0, 1.0), n, vec2(4.0, 3.0), own)) - up - 1.0;
	}
	if (under > 0.0) {
		float g = hash12(p + own * 97.0);
		float s = 1.4 + band * 0.7 + (over <= 0.0 ? 1.0 : 0.0) + (g > 0.7 ? 0.8 : (g < 0.18 ? -0.8 : 0.0));
		s = line ? 0.0 : s;
		col = moss_step(clamp(s, 0.0, 3.0));
		shade = moss_step(clamp(s - 1.0, 0.0, 3.0));
		return;
	}
	if (line) {
		return;
	}
	// A hollow: dark, its rim lit above and in shade below.
	if (r >= 5.5 && !lying && fract(own * 53.0) < much.w) {
		vec2 h = vec2(mod(p.x - floor(mine.y * n) + n * 0.5, n) - n * 0.5, floor(up) - 13.0 - floor(mine.x * 9.0)) + 0.5;
		float q = length(h / vec2(clamp(r * 0.3, 1.8, 3.4), clamp(r * 0.45, 2.7, 5.0)));
		if (q < 1.45) {
			float s = clamp(st + (h.y > 0.0 ? 1.0 : -1.0), 0.0, 3.0);
			float deep = h.y < -1.5 ? 1.0 : 0.65;
			col = q < 1.0 ? bark_step(row, 0.0) * deep : bark_step(row, s) * tone;
			shade = q < 1.0 ? col * 0.85 : bark_step(row, max(s - 1.0, 0.0)) * tone;
			return;
		}
	}
	// A knot: a ring round a dark heart; resin runs down from it.
	vec3 k = bark_spot(p, vec2(min(n, 16.0), 24.0), own);
	if (r >= 4.0 && k.z < 0.34) {
		float q = length(k.xy * vec2(1.0, 1.15));
		if (q < 2.4) {
			float s = q < 1.2 ? 0.5 : clamp(st + (k.y > 0.0 ? 0.5 : -1.0), 0.0, 3.0);
			col = bark_step(row, s) * tone;
			shade = bark_step(row, max(s - 1.0, 0.0)) * tone;
			return;
		}
		float run = 4.0 + floor(k.z * 20.0);
		if (fract(k.z * 77.0) < much.z && k.y < 0.0 && k.y > -run - 2.0 && (k.x == 0.0 || (k.x == 1.0 && k.y < 1.0 - run))) {
			col = (k.y < -run ? vec3(0.62, 0.36, 0.13) : (k.x == 0.0 && k.y == 1.0 - run ? vec3(0.96, 0.80, 0.46) : vec3(0.80, 0.52, 0.20)))
				* (band > -0.5 ? 1.0 : 0.78);
			shade = col * 0.7;
			return;
		}
	}
	// Lichens: pale crumbs, on some trees yellow.
	k = bark_spot(p, vec2(8.0, 7.0), own + 0.21);
	float grain = hash12(p + own * 61.0);
	float size = 1.4 + 1.8 * fract(k.z * 91.0);
	if (k.z < much.y * mine.x * 0.6 && grain > 0.3 + 0.55 * length(k.xy * vec2(1.0, 1.2)) / size) {
		vec3 c = mix(col, (mine.y < 0.22 ? vec3(0.62, 0.57, 0.32) : vec3(0.56, 0.61, 0.49))
			* (band > -0.5 ? 1.0 : (band > -1.5 ? 0.78 : 0.6)), grain > 0.75 ? 0.9 : 0.6);
		col = c;
		shade = c * 0.8;
	}
}

// The light on the wood under a pixel, over its bark's steps (user 2026-12-28, «А + Б»): r its tube's radius, n its normal
// (the outline's turned toward the camera), nr the faces' own; `up` texels over the tree's foot, under 0 where that says
// nothing (a lying piece, a bush); `leafy` in a crown with leaves, `twig` a winter's twig, `root` a root (a mangrove's
// stilts stay as light as its trunk); `at` round the trunk, `own` the
// tree's own random. Never darker than the bark's darkest step: the user wants no black in the wood.
void wood_light(float row, float r, vec3 n, vec3 nr, vec3 to, vec3 L, float up, bool leafy, bool twig, bool root, float at, float own,
		inout vec3 col, inout vec3 shade) {
	const vec3 LUMA = vec3(0.3, 0.55, 0.15);
	if (r >= BARK_PLAIN) {
		// Round: a warm strip toward the sun, a half-tone before the shade, the sky's cool light on the far edge.
		float d = dot(n, L);
		vec3 k = d > 0.78 ? vec3(1.17, 1.11, 1.0) : (d > 0.50 ? vec3(1.05, 1.02, 0.98) : (d > 0.22 ? vec3(0.93, 0.91, 0.91)
			: (d > -0.05 ? vec3(0.80, 0.78, 0.81) : vec3(0.98, 0.97, 1.02))));
		k = d < -0.30 && dot(n, to) < 0.66 ? vec3(1.14, 1.24, 1.30) : k;
		col *= k;
		shade *= mix(vec3(1.0), k, 0.6);
	}
	float a = n.y < -0.25 ? 0.88 : 1.0;
	if (up >= 0.0) {
		// Damp and dark at the ground, darker in the crown; the old bark at the foot greyer than the young over it (not its moss).
		float u = up + 3.0 * hash12(vec2(floor(at * 32.0), own * 91.0));
		a *= u < 4.0 ? (root ? 0.94 : 0.87) : (u < 9.0 ? (root ? 1.0 : 0.94) : (leafy && u > 34.0 ? (u > 46.0 ? 0.84 : 0.92) : 1.0));
		float old = col.g > col.r ? 0.0 : (u < 18.0 ? (root ? 0.20 : 0.34) : (u < 36.0 ? 0.24 : 0.08));
		col = mix(col, dot(col, LUMA) * vec3(1.10, 1.0, 0.86), old);
		shade = mix(shade, dot(shade, LUMA) * vec3(1.10, 1.0, 0.90), old);
	}
	vec3 dim = a * vec3(mix(0.95, 1.0, a), 1.0, mix(1.12, 1.0, a));
	col *= dim;
	shade *= dim;
	if (r < BARK_THICK) {
		// A bough lit from over, its under side dark; a twig among the leaves in their shade and colour, a bare one lighter.
		float s = dot(normalize(nr), normalize(L + vec3(0.0, 0.8, 0.0)));
		float k = twig ? (s > 0.35 ? 1.28 : 1.06) : (r < 1.0 ? (leafy ? 0.74 : 0.88) : (s > 0.62 ? 1.12 : (s > 0.05 ? 0.95 : 0.80)));
		float mute = leafy && !twig ? (r < 1.7 ? 0.5 : 0.2) : 0.0;
		col = mix(col * k, ramp(row, 1.0), mute);
		shade = mix(shade * k, ramp(row, 0.0), mute);
	}
	float least = dot(ramp(row, 7.0), LUMA);
	col *= max(1.0, least / max(dot(col, LUMA), 1e-3));
	shade *= max(1.0, 0.9 * least / max(dot(shade, LUMA), 1e-3));
}

// A bunch's leaf texel `g` (export_p3d.willow_codes: its role and cap bit in `code`) off its base step, as
// p3d_willow_palms.hang_tones lights it: the outline and the vein a step under the body; a cap's leaf a step over,
// its heart one more where its blade's way faces the sun's on the screen (l2); a strand leaf a step over where its
// side of the strand (A, by the sun's way across the view: wx) and its place down the strand (B) put it in the sun,
// its heart one more, a step under (in the shade 3/4) where they put it away.
float bunch_tone(int code, vec4 g, float wx, vec2 l2, bool in_shade) {
	int role = code & 7;
	float v = role == 3 ? -1.0 : 0.0;
	if ((code & 8) != 0) {
		float a = g.b * 255.0 / 256.0 * TAU;
		float f = max(0.3, cos(a) * l2.x + sin(a) * l2.y);
		return v + (role == 4 && f > 0.45 ? 2.0 : 1.0);
	}
	int bi = int(round(g.b * 255.0)) & 3;
	float f = (g.g * 255.0 - 128.0) / 64.0 * wx
		+ (bi == 0 ? 0.45 : (bi == 1 ? 0.2 : (bi == 2 ? -0.15 : -0.35)));
	if (f > 0.3) {
		v += role == 4 && f > 0.55 ? 2.0 : 1.0;
	} else if (f <= -0.4) {
		v -= in_shade ? 0.75 : 1.0;
	}
	return v;
}

// A palm's wood step (its bits 16; p3d_willow_palms.palm_wood): its scales' relief at any thickness (its bark map holds
// one scale round and two rows along: uv the scales round and the map's rows along, export_p3d.palm_trunk), lit 0 / -1
// by n . L (its shaded side a step down, not two: the scales keep their pattern all round), `dark` steps darker but
// never under -1; no rim, no halftones.
float palm_step(vec3 n, vec2 uv, vec3 L, int map, float dark) {
	float band = max((dot(normalize(n), L) > -0.05 ? 0.0 : -1.0) - dark, -1.0);
	vec4 bc = bark_cells[map];
	ivec2 t = ivec2(bc.xy + vec2(min(floor(fract(uv.x) * bc.z), bc.z - 1.0), mod(floor(uv.y), bc.w)));
	return clamp(round(texelFetch(codes, t, 0).r * 255.0) + band, 0.0, 3.0);
}

// A palm's leaf pixel's step off its base b: s and v its place on the blade, f across its leaflet (palm_cut), lfac how much
// more it faces the sun than the leaf's middle, far on the half turned from the sun, rib on its rib.
float palm_tone(bool fan, float b, float f, float s, float v, float lfac, bool far, bool rib) {
	float t = b + clamp(lfac * 3.0, -1.0, 1.0) - (far ? 0.5 : 0.0);
	if (fan) {
		// A pleat's two sides; dark where the pleats meet.
		vec2 p = vec2(s - PALM_FAN_AT.x, v * PALM_FAN_AT.y);
		t += (f < 0.5 ? 0.75 : -0.75) - (length(p) < 0.10 ? 1.0 : 0.0);
	} else {
		t += rib ? 1.0 : (f > 0.78 ? 0.75 : (f < 0.42 ? -1.0 : 0.0)) - abs(v);
		t -= s < 0.16 ? 1.0 : 0.0;
	}
	return clamp(round(t * 2.0) / 2.0, 0.0, 6.0);
}

// A bush's leaves under the sky's light (user 2026-12-08: bushes read as dark blots on the grass, black under clouds):
// their steps under BUSH_FILL_TOP come up by BUSH_FILL, and by BUSH_FILL_OVERCAST more as clouds close the sky, whose
// even light leaves a low bush hardly a shaded side; by quarter steps (steps_colour). A tree's (row under 128) as is.
const float BUSH_FILL = 0.5;
const float BUSH_FILL_OVERCAST = 1.0;
const float BUSH_FILL_TOP = 4.0;
float bush_fill(float row, float t) {
	if (row < 127.5 || t >= BUSH_FILL_TOP) {
		return t;
	}
	return min(t + round((BUSH_FILL + BUSH_FILL_OVERCAST * overcast()) * 4.0) / 4.0, BUSH_FILL_TOP);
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

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);
// How far a tone in another's shadow goes from the shaded side's darkness toward the ground's in a shadow (light()).
const float SHADE_FLOOR = 0.175;
const float SHADOW_SHARE = 0.6;
// The grass's colour (sRGB) whose darkening in a shadow a tree's follows (ground_share).
const vec3 SHADOW_GROUND = vec3(0.36, 0.5, 0.2);
// How bright the ground (SHADOW_GROUND) shows under the sun's light `dim` in a shadow as a share of how it shows under
// `lit`, the sun added to the ambient light in sRGB as Compatibility adds it (compat_sun).
float ground_share(vec3 lit, vec3 dim) {
	vec3 g = SHADOW_GROUND * (SHADOW_GROUND * (SHADOW_GROUND * 0.305306011 + 0.682171111) + 0.012522878);
	vec3 a = max(1.055 * pow(g * ambient_light, vec3(0.416666667)) - 0.055, vec3(0.0));
	vec3 l = min(a + max(1.055 * pow(g * lit, vec3(0.416666667)) - 0.055, vec3(0.0)), vec3(1.0));
	vec3 d = min(a + max(1.055 * pow(g * dim, vec3(0.416666667)) - 0.055, vec3(0.0)), vec3(1.0));
	return dot(d, LUMA) / max(dot(l, LUMA), 1e-4);
}

// As the pictures' was: what the sun's light must be for `albedo` to show as `shade` under the light `lit`.
vec3 sun_as(vec3 lit, vec3 albedo, vec3 shade) {
	vec3 s = shade * (shade * (shade * 0.305306011 + 0.682171111) + 0.012522878);
	vec3 base = albedo * ambient_light;
	vec3 sum = max(1.055 * pow(s * ambient_light, vec3(0.416666667)) - 0.055, vec3(0.0))
		+ max(1.055 * pow(s * lit, vec3(0.416666667)) - 0.055, vec3(0.0));
	vec3 inv = 1.0 / max(albedo, vec3(1e-4));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// In the sun's own pass (see compat_sun), added in sRGB.
	if (sun_shadowed > 0.5) {
		vec3 add = max(sum - max(1.055 * pow(base, vec3(0.416666667)) - 0.055, vec3(0.0)), vec3(0.0));
		return pow((add + 0.055) / 1.055, vec3(2.4)) * inv;
	}
#endif
	sum = min(sum, vec3(1.0));
	return max(sum * (sum * (sum * 0.305306011 + 0.682171111) + 0.012522878) - base, vec3(0.0)) * inv;
}
#endif

void fragment() {
	int k = int(kind.x);
	int di = int(kind.z);
#ifdef CASTER
	if (sun_spots > 0.0 && spot_at.z > 0.5 && spot_hole(spot_at.xy)) {
		discard;
	}
#endif
	// The screen's next texels in the drawing (a frond's contour), taken before any branch.
	vec2 dx = dFdx(src);
	vec2 dy = dFdy(src);
	vec2 dal = vec2(dFdx(card.x), dFdy(card.x));
#ifndef CASTER
	// A tube's normal a screen pixel away (its halftones).
	vec3 dnx = dFdx(nrm);
	vec3 dny = dFdy(nrm);
	// The world a screen pixel away (a tube's middle line's way, for its round wood: round_normal).
	vec3 dpx = dFdx(world_pos);
	vec3 dpy = dFdy(world_pos);
	// Toward the pixel's corner nearest the camera, by how the nearness grows across the screen: a palm's leaf is lit
	// as it is there (the mockup's raster keeps each pixel's nearest sample of the leaf).
	float near_d = dot(world_pos, toward_camera());
	vec2 nearer = 0.5 * sign(vec2(dFdx(near_d), dFdy(near_d)));
	// Whether the window's rows run down the screen (1) or up it (-1): the texels' rows (light_texel).
	float wdown = -dot(dFdy(light_xz), view_up) >= 0.0 ? 1.0 : -1.0;
#endif
	// A falling tree's wood cut away where its other copy draws it.
	if ((k == KIND_TUBE || k == KIND_FACE) && card.y < -CUT_ROOM) {
		discard;
	}
#if !defined(CASTER) && !defined(TUBES) && !defined(ALPHA_LATE)
	// A crown's empty texel thrown away first (SHADERS-3A): most of what a crown's cards cover is empty, and each
	// such pixel would otherwise work out the window round the player, the season and its light before its own
	// branch below throws it away by the same test. Only where that test cannot change its mind: a cap of snow
	// (a dry crown's, a dry willow's, an evergreen's frond) may cover an empty texel, so not while one may lie.
	// The benchmark's case «trees' alpha late» (BenchShaders: ALPHA_LATE) leaves this out, to time what it saves.
	float snow_first = snow_grown();
	if (k == KIND_CLUMP) {
		if (mod(floor(kind.y / CUSHION_BIT), 2.0) < 0.5
				&& !is_fruit(kind.y)) {
			int a_first = int(round(texelFetch(codes, ivec2(floor(src)), 0).a * 255.0));
			int year_first = int(mod(floor(ramp_row / 256.0), 8.0));
			bool capped = (year_first == YEAR_DRY || year_first == YEAR_EVERGREEN) && tops_at >= 0 && kind.y < LEAF_BIT - 0.5
				&& snow_first > 0.0;
			if (((a_first & 48) == 0 && !capped) || sprout_cut(kind.y, di, src)) {
				discard;
			}
		}
	} else if (k == KIND_FROND) {
		if (frond_code(src, frond_cells[di]) == 0
				&& !(int(mod(floor(ramp_row / 256.0), 8.0)) == YEAR_EVERGREEN && snow_first > 0.0)) {
			discard;
		}
	} else if (k == KIND_BUNCH) {
		int role_first = code_at(src) & 7;
		if ((role_first == 0 || (role_first == 1 && in_void(card.y, di, kind.w)))
				&& !(int(mod(floor(ramp_row / 256.0), 8.0)) == YEAR_DRY && snow_first > 0.0)) {
			discard;
		}
	} else if (k == KIND_PALM) {
		bool fan_first = mod(floor(kind.y / 2.0), 2.0) > 0.5;
		if (palm_cut(fan_first, src, palm_phase(kind.z, src.y)).x < 0.5) {
			discard;
		}
	} else if (k == KIND_FLAT_CORE) {
		if (dot(normalize(nrm), toward_camera()) > 0.0) {
			discard;
		}
	}
#endif
#ifdef CASTER
	if (k == KIND_CLUMP) {
		int a = int(round(texelFetch(codes, ivec2(floor(src)), 0).a * 255.0));
		if ((a & 48) == 0 || sprout_cut(kind.y, di, src)) {
			discard;
		}
	} else if (k == KIND_FROND) {
		vec4 fc = frond_cells[di];
		if (src.x < fc.x || src.y < fc.y || src.x >= fc.x + fc.z || src.y >= fc.y + fc.w || code_at(src) == 0) {
			discard;
		}
	} else if (k == KIND_BUNCH) {
		int role = code_at(src) & 7;
		if (role == 0 || (role == 1 && in_void(card.y, di, kind.w))) {
			discard;
		}
	} else if (k == KIND_PALM) {
		// Between its leaflets, off its fan.
		if (palm_cut(mod(floor(kind.y / 2.0), 2.0) > 0.5, src, palm_phase(kind.z, src.y)).x < 0.5) {
			discard;
		}
	} else if (k == KIND_FACE) {
		// A cut face's quad casts only its disc (role 0 outside it).
		if (texelFetch(codes, ivec2(floor(src)), 0).r < 0.5 / 255.0) {
			discard;
		}
	}
	ALBEDO = vec3(0.0);
#else
	vec2 texel = light_texel(light_xz);
	float dither = bayer4(texel);
	if (cut_hides(world_pos, texel, dither)) {
		discard;
	}
	// A felled tree lying fades out (fall_q's length: 1 + its fade), dithered.
	float fq_len = length(fall_q);
	if (fq_len > 1.001 && dither < fq_len - 1.0) {
		discard;
	}
	vec4 fq = fall_q / max(fq_len, 1e-4);
	vec2 right2 = vec2(-view_up.y, view_up.x);
	vec2 sun_xz = right2 * sun_view.x + view_up * sun_view.y;
	vec3 L = normalize(vec3(sun_xz.x, sun_view.z, sun_xz.y));
	float row = mod(ramp_row, 256.0);
	// A bush is low: it clears round the player only over their figure and just in front of them (low_through, as
	// the 2D bushes did), not in a crown's wide window, which opened while the player was still well north of it and
	// left its leaves over them once they stood in it (the user, 2026-12-05).
	bool low = row > 127.5;
	// What the tree does over the year (TreeVolumes.YEAR_*), how much snow has come to it (none to the hot zones').
	int year = int(mod(floor(ramp_row / 256.0), 8.0));
	float grown = year == YEAR_HOT ? 0.0 : snow_grown();
	// A species' (a bush's) own autumn: its leaves' middle step turns its `autumn` colour (TreeVolumes.AUTUMN_AT, a
	// bush's BUSH_AUTUMN_AT; alpha 0: none, the season's shared tint) as far as the season is autumn's (foliage_tint's
	// red from summer's 1 to autumn's 2.2, Sky.FOLIAGE).
	vec3 tint_of = foliage_tint;
	vec4 own_autumn = row > 127.5 ? texelFetch(codes, ivec2(BUSH_AUTUMN_AT, bush_ramps_y + int(row) - 128), 0)
		: texelFetch(codes, ivec2(AUTUMN_AT, ramps_y + int(row)), 0);
	if (own_autumn.a > 0.5) {
		vec3 own = own_autumn.rgb / max(ramp(row, 3.0), vec3(0.02));
		tint_of = mix(foliage_tint, own, clamp((foliage_tint.r - 1.0) / (AUTUMN_RED - 1.0), 0.0, 1.0));
	}
	// Autumn colours differ from tree to tree (as the pictures' did), the bushes' little by little over the land, so that a
	// hedge of them (HedgeModel) turns with no seams; the evergreens' hardly change.
	float own_hue = low ? 0.2 * sin(dot(foot_pos.xz, vec2(0.31, 0.43))) - 0.25 : hash12(floor(foot_pos.xz / 3.0) + 5.0) - 0.5;
	vec3 season = tint_of * (1.0 + own_hue * (tint_of - 1.0) * vec3(0.5, 0.8, 1.0));
	// The evergreens' (and the hot zones', the palms' leaves and heart) colours hardly change over the year.
	bool evergreen = year == YEAR_EVERGREEN || year == YEAR_HOT || k == KIND_PALM
		|| (k == KIND_CORE && mod(floor(kind.y / 2.0), 2.0) > 0.5);
	season = evergreen ? mix(vec3(1.0), season, 0.15) : season;
	// Each tree's leaves a little warmer or cooler, lighter or darker than its neighbours'.
	vec2 own_leaf = vec2(own_random(foot_pos), hash12(floor(foot_pos.xz * 2.0) + 31.0));
	vec3 tint = season * (1.0 - 0.25 * wetness);
	if (row < 127.5) {
		tint *= mix(LEAF_COOL, LEAF_WARM, own_leaf.x) * mix(LEAF_DIM.x, LEAF_DIM.y, own_leaf.y);
	}
	vec3 col;
	vec3 shade;
	// The normal a torch's or a fire's light falls on (light()): a leaf's, a frond's crown's, a tube's, the core's.
	vec3 lamp_n = nrm;
	if (k == KIND_CLUMP && mod(floor(kind.y / CUSHION_BIT), 2.0) > 0.5) {
#if !defined(TUBES) || defined(OUTLINE)
		discard;
#else
		// A cushion of snow on a stump's cut (stump23.snow_layer): its pixel covered by the nearest of its columns
		// (cushion_hit), lit by that one's normal; its pixels with one of their four next ones outside it its soft
		// outline (all of it in this pass: the wood's outline pass does not ring it).
		if (dither < (low ? low_through(texel, world_pos) : trunk_through(texel, world_pos, world_pos.y - foot_pos.y))) {
			discard;
		}
		float rc = kind.w;
		float t0 = lit_data.z;
		vec2 g = lit_data.xy;
		vec2 rr = cushion_radii(rc);
		float h = kind.z;
		vec4 b0 = cushion_bump(0, h, rr, t0, rc);
		vec4 b1 = cushion_bump(1, h, rr, t0, rc);
		vec4 b2 = cushion_bump(2, h, rr, t0, rc);
		vec2 w = vec2(season_hash(vec2(h * 97.0, 11.0)), season_hash(vec2(h * 97.0, 13.0))) * TAU;
		float z = cushion_hit(card, rr, t0, g, w, b0, b1, b2);
		if (z < -1e3) {
			discard;
		}
		vec3 nb = cushion_normal(vec2(card.x, z), rr, t0, g, w, b0, b1, b2);
		lamp_n = normalize(vec3(right2.x, 0.0, right2.y) * nb.x + vec3(0.0, nb.y, 0.0)
			- vec3(view_up.x, 0.0, view_up.y) * nb.z);
		float st = snow_band(dot(lamp_n, L) + CUSHION_LIT);
		bool rim = cushion_hit(card + vec2(1.0, 0.0), rr, t0, g, w, b0, b1, b2) < -1e3
			|| cushion_hit(card - vec2(1.0, 0.0), rr, t0, g, w, b0, b1, b2) < -1e3
			|| cushion_hit(card + vec2(0.0, 1.0), rr, t0, g, w, b0, b1, b2) < -1e3
			|| cushion_hit(card - vec2(0.0, 1.0), rr, t0, g, w, b0, b1, b2) < -1e3;
		col = snow_tone(rim ? st + 5.0 : st);
		shade = snow_tone(rim ? max(st - 1.0, 1.0) + 5.0 : max(st - 1.0, 1.0));
#endif
	} else if (k == KIND_TUBE) {
#ifndef TUBES
		discard;
#else
		if (dither < (low ? low_through(texel, world_pos) : trunk_through(texel, world_pos, world_pos.y - foot_pos.y))) {
			discard;
		}
		float r = kind.w;
		int map = int(di);
		vec3 to = toward_camera();
		// A bare twig's snow: its field here and how thick it lies (px, twig_snow); nothing drawn past it.
		bool snowy_twig = mod(floor(kind.y / RIBBON_BIT), 2.0) > 0.5 && lit_data.z > 0.5;
		float field = 0.0;
		float deep = 0.0;
		if (snowy_twig) {
			field = twig_snow((world_pos - foot_pos) * TEXELS, lit_data.w, TWIG_PATCH);
			deep = TWIG_SNOW * smoothstep(TWIG_PATCH_LO, TWIG_PATCH_HI, field + TWIG_LEVEL * lit_data.x) * grown
				* mix(0.5, 1.0, lit_data.x);
			deep = deep > TWIG_SNOW_MIN ? deep : 0.0;
			if (card.x > sqrt(r * r + TWIG_KEEP) + deep * lit_data.y) {
				discard;
			}
		}
		bool bare = bush_bare(row, year);
		// A palm's wood (bits 16), its spikes and root nubs (and 4): all of a spike in the outline's pass, off the trunk.
		bool palm = mod(floor(kind.y / 16.0), 2.0) > 0.5;
		bool spike = palm && mod(floor(kind.y / 4.0), 2.0) > 0.5;
#ifndef OUTLINE
		if (spike && !whole_wood) {
			discard;
		}
#endif
		// A ribbon's normal: across it on the screen (nrm, -1..1 its side), toward the camera in its middle, round.
		bool ribbon = mod(floor(kind.y / RIBBON_BIT), 2.0) > 0.5;
		vec3 nr = ribbon ? nrm + to * sqrt(max(0.0, 1.0 - dot(nrm, nrm))) : nrm;
		float relief = mod(kind.y, 2.0) > 0.5 ? RELIEF_LOW : BARK_THICK;
		// A piece's wood lying on the ground (bits 32) has no darker rim: along a lying trunk's top it read as a
		// black stripe beside the outline (user 2026-11-29).
		bool rim = mod(floor(kind.y / 32.0), 2.0) < 0.5;
		// The tube's middle line's way: where its bark's rows (src.y) stay the same across the screen, turned round its
		// normal (that comes out down the tube, the rows counting up it).
		vec3 way = cross(normalize(nr), dpx * dy.y - dpy * dx.y);
		way = length(way) > 1e-6 ? -normalize(way) : vec3(0.0);
		// An upright one's (a trunk's) on the plumb line: its faces' own ways part by its bends and taper (degrees), and
		// all its bark must turn as one (round_bark).
		way = abs(way.y) > UPRIGHT ? vec3(0.0, sign(way.y), 0.0) : way;
		// Its wood lit and its bark laid as the round tube's under the pixel (round_normal, round_bark; the vertex: nrm
		// and src.x), a palm's and a ribbon's as their faces' (nr: the outline, the snow, a twig's edge keep it).
		vec3 a1 = to - way * dot(to, way);
		bool round_wood = !palm && !ribbon && dot(way, way) > 0.5 && dot(a1, a1) > 1e-4;
		a1 = round_wood ? normalize(a1) : a1;
		vec3 a2 = cross(way, a1);
		float side0 = dot(nrm, a2);
		vec3 ln = nr;
		vec2 bark = src;
		vec4 bw = vec4(0.0);
		float round_px = 0.0;
		if (round_wood) {
			// The light trees' corners stand out by their tube's share (export_shade.coarse_wood: 12, 8 or 6 sides
			// halved), read off how fast the pixel's place across grows on the screen.
			float share = 1.0;
			if (whole_wood) {
				float k = 1.0 / max(length(vec2(dot(dnx, a2), dot(dny, a2))) * length(screen_plane(a2)), 1e-3);
				share = k < 1.0176 ? 1.0 : (k < 1.0588 ? 1.0353 : (k < 1.1186 ? 1.0824 : 1.1547));
			}
			bw = vec4(dot(to, way) / max(dot(to, a1), 0.05), share,
				(dx.x * dx.y + dy.x * dy.y) / max(dx.y * dx.y + dy.y * dy.y, 1e-6), tube_turn(way, a1));
			ln = round_normal(clamp(side0 / max(src.x, 1e-4), -1.0, 1.0), a1, a2);
			vec3 laid = round_bark(nrm, src, a1, a2, bw, lit_data.w);
			bark = laid.xy;
			round_px = laid.z;
		}
		lamp_n = ln;
		float st = palm ? palm_step(nrm, src, L, map, 0.0) : tube_step(ln, bark, r, relief, L, to, map, 0.0, rim, round_px);
		float sh = palm ? palm_step(nrm, src, L, map, 1.0) : tube_step(ln, bark, r, relief, L, to, map, 1.0, rim, round_px);
		bool line = false;
		float band = 0.0;
#ifdef OUTLINE
		// The whole tube's rim only (the stencil keeps where no tube is drawn: its last pixel), not through the
		// holes of the window round the player; in the bark's colour by the light alone (not its relief, so the
		// line is even along a band), but where its side is turned down on the screen (the wood's bottom, on the
		// ground) its bark.
		vec3 n = normalize(nr);
		float nv = dot(n, to);
		if (r < outline_r(kind.y, bare) || sqrt(max(1.0 - nv * nv, 0.0)) < 1.0 - OUTLINE_RIM / r) {
			discard;
		}
		vec2 out2 = screen_plane(n);
		line = spike || out2.y < OUTLINE_DOWN * length(out2);
		// The light's band of the bark beside it (its normal turned toward the camera: the silhouette's own is
		// side-on to a sun behind the tree and would ring a dark trunk with a lit line); a palm's 0 / -1.
		float d = dot(normalize(n + to), L);
		band = d > -0.05 ? 0.0 : (palm || d > -0.36 ? -1.0 : -2.0);
#else
		if (spike && whole_wood) {
			// The light trees (no outline pass): a palm's spike here, as that pass drew it.
			line = true;
			band = dot(normalize(normalize(nr) + to), L) > -0.05 ? 0.0 : -1.0;
		}
#endif
		if (line) {
			st = clamp(OUTLINE_TONE + band, 0.0, 3.0);
			sh = clamp(OUTLINE_TONE + (palm ? max(band - 1.0, -1.0) : band - 1.0), 0.0, 3.0);
		} else if (!palm) {
			// A halftone beside a darker step of its own (bark_look): its neighbours a screen pixel away (the round
			// wood's there too).
			bool darker = false;
			for (int i = 0; i < 4; i++) {
				float sg = i < 2 ? 1.0 : -1.0;
				vec3 dn = (i % 2 == 0 ? dnx : dny) * sg;
				vec2 du = (i % 2 == 0 ? dx : dy) * sg;
				vec3 n2 = nr + dn;
				vec2 b2 = bark + du;
				if (round_wood) {
					n2 = round_normal(clamp((side0 + dot(dn, a2)) / max(src.x + du.x, 1e-4), -1.0, 1.0), a1, a2);
					b2 = round_bark(nrm + dn, src + du, a1, a2, bw, lit_data.w).xy;
				}
				darker = darker || tube_step(n2, b2, r, relief, L, to, map, 0.0, rim, round_px) < st;
			}
			if (darker) {
				st = max(st - 0.5, 0.0);
				sh = max(sh - 0.5, 0.0);
			}
		}
		if (!line && bare && r < BUSH_THICK) {
			// A bare bush's thin twig (p3d_bush.bare_twigs): a dark line, lit a step more on its edge toward the sun on
			// the screen, where the next pixel that way is off it (by the pixel's place across it: its normal, as wide
			// as the mockup draws it; its way on the screen: its bark's rows along it).
			vec3 n = normalize(nr);
			float d = dot(normalize(n + to), L);
			float body = clamp(OUTLINE_TONE - 0.5 + 0.5 * (d > -0.05 ? 0.0 : (d > -0.36 ? -1.0 : -2.0)), 0.0, 3.0);
			vec2 s2 = screen_plane(L);
			vec2 o = length(s2) > 0.2 ? round(normalize(s2)) : vec2(0.0, -1.0);
			vec2 ax = vec2(dx.y, dy.y * wdown);
			ax = length(ax) > 1e-6 ? normalize(ax) : vec2(1.0, 0.0);
			vec2 ac = vec2(-ax.y, ax.x);
			float wr = sqrt(r * r + TWIG_KEEP);
			st = abs(dot(screen_plane(n), ac) * wr + dot(o, ac)) > wr ? min(body + 1.0, 3.0) : body;
			sh = body;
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
		if (round_px > 7.5 && r >= relief && !bare) {
			float d = dot(normalize(line ? normalize(nr) + to : ln), L);
			bark_life(row, vec2(floor(fract(bark.x) * round_px), floor(bark.y)), round_px, r, (world_pos.y - foot_pos.y) * TEXELS,
				rim ? -1.0 : ln.y, d > -0.05 ? 0.0 : (d > -0.36 ? -1.0 : -2.0), line, st, bark_marks[map], lit_data.w, col, shade);
		}
		wood_light(row, r, normalize(line ? normalize(nr) + to : ln), nr, to, L, rim && row < 128.0 ? max((world_pos.y - foot_pos.y) * TEXELS, 0.0) : -1.0,
			rim && !bare && year != YEAR_BARE && year != YEAR_DEAD, mod(floor(kind.y / WINTER_BIT), 2.0) > 0.5, mod(floor(kind.y / 8.0), 2.0) > 0.5,
			bark.x, lit_data.w, col, shade);
		// Snow on what of the wood faces up, its top edge (the outline's pixel) its soft outline; a bare tree's twigs under
		// rime and patches of snow, a bush's under patches alone. A piece of wood lying in the woods (PIECE_BIT) has its
		// own layer (logs23.snow_pass, the vertex thickened it): its edge against the bark too its soft outline.
		vec3 nn = normalize(nr);
		if (mod(floor(kind.y / PIECE_BIT), 2.0) > 0.5) {
			if (stump_winter(year) && layer_t(nn.y, r) > 0.0) {
				float sb = snow_band(dot(normalize(nn + vec3(0.0, LAYER_TIP, 0.0)), L) + LAYER_LIT);
				bool edge = line || layer_t(normalize(nr + dnx).y, r) <= 0.0 || layer_t(normalize(nr - dnx).y, r) <= 0.0
					|| layer_t(normalize(nr + dny).y, r) <= 0.0 || layer_t(normalize(nr - dny).y, r) <= 0.0;
				col = snow_tone(edge ? sb + 5.0 : sb);
				shade = snow_tone(edge ? max(sb - 1.0, 1.0) + 5.0 : max(sb - 1.0, 1.0));
			}
		} else if (bare && grown > 0.0) {
			// A bare bush's patches of snow, its other twigs bare.
			if (twig_snow((world_pos - foot_pos) * TEXELS, own_random(foot_pos), BUSH_PATCH) > 1.0 - (1.0 - BUSH_SNOW) * grown) {
				float s = nn.y < 0.1 ? 3.0 : 4.0;
				col = snow_tone(s);
				shade = snow_tone(s - 1.0);
			}
		} else if (snowy_twig) {
			// (Its underside alone in the shade: no line of light and dark along each twig.)
			float s = deep > 0.0 ? (card.x < -0.2 * sqrt(r * r + TWIG_KEEP) ? 3.0 : 4.0) : (field < RIME_DEEP ? 3.0 : 4.0);
			float cover = deep > 0.0 ? 1.0 : RIME * grown;
			col = mix(col, snow_tone(s), cover);
			shade = mix(shade, snow_tone(deep > 0.0 ? s - 1.0 : 2.0), cover);
		} else if (grown > 0.0 && (mod(floor(kind.y / 4.0), 2.0) < 0.5 || year == YEAR_DEAD)
				&& nn.y > 1.0 - ((year == YEAR_BARE || year == YEAR_DEAD) ? LIMB_SNOW : TUBE_SNOW) * grown) {
			float sb = snow_band(dot(nn, L) + 0.25);
			col = snow_tone(line ? sb + 5.0 : sb);
			shade = snow_tone(line ? max(sb - 1.0, 1.0) + 5.0 : max(sb - 1.0, 1.0));
		}
		if (ash_lies > 0.0 && !line) {
			ash_over(floor(world_pos.xz * TEXELS), 0.7, nn.y * 1.4 - 0.3, st / 3.0, sh / 3.0, col, shade);
		}
#endif
	} else if (k == KIND_FACE) {
#if !defined(TUBES) || defined(OUTLINE)
		discard;
#else
		// A cut's face: its texel's role and facing (turned with its tree, falling too), the face a band darker by its
		// turn from the sun (stump23's face light).
		if (dither < (low ? low_through(texel, world_pos) : trunk_through(texel, world_pos, world_pos.y - foot_pos.y))) {
			discard;
		}
		vec4 g = texelFetch(codes, ivec2(floor(src)), 0);
		int role = int(round(g.r * 255.0));
		if (role == 0) {
			discard;
		}
		vec3 n = normalize(nrm);
		vec3 f = quat_turn(fq, untwist(face_facing(g.gb), -lit_data.w));
		float fd = dot(n, L);
		float fb = fd > 0.1 ? 0.0 : (fd > -0.3 ? -1.0 : -2.0);
		vec3 lp = L - n * dot(n, L);
		float nl = dot(f, lp) / max(length(lp), 1e-4);
		if (role == 8) {
			// The rim: the outline where it faces away on the screen as the face does (the far side), else bark.
			float d = dot(f, L);
			float band = d > -0.05 ? 0.0 : (d > -0.36 ? -1.0 : -2.0);
			bool far_side = dot(screen_plane(f), screen_plane(n)) > 0.0;
			float b = far_side ? clamp(OUTLINE_TONE + band, 0.0, 3.0)
				: (kind.w >= 3.0 ? clamp(2.0 + band, 1.0, 3.0) : 1.0);
			col = bark_step(row, b);
			shade = bark_step(row, max(b - 1.0, 0.0));
		} else if (role == 9) {
			col = ramp(row, WOOD_AT + 6.0);
			shade = ramp(row, WOOD_AT + 2.0);
		} else {
			// The wood's steps; the sapwood by its facing to the sun.
			float w = role == 7 ? (nl > 0.3 ? 5.0 : (nl < -0.3 ? 3.0 : 4.0)) : float(role - 1);
			col = ramp(row, WOOD_AT + max(w + fb, 0.0));
			shade = ramp(row, WOOD_AT + max(w + fb - 1.0, 0.0));
		}
		// Each cut its own tone, some gone grey; the bark's tone and moss (bark_life) on its rim, on the tree's mossy side.
		float own = lit_data.y;
		if (role != 8) {
			float old = hash12(vec2(own * 311.0, 13.0));
			float k2 = mix(1.05, 0.88, old);
			col = mix(col, vec3(dot(col, vec3(0.36, 0.4, 0.24))), 0.34 * old) * k2;
			shade = mix(shade, vec3(dot(shade, vec3(0.36, 0.4, 0.24))), 0.34 * old) * k2;
		} else {
			float round_at = atan(f.x, f.z);
			float up = (world_pos.y - foot_pos.y) * TEXELS;
			float high = moss_high(bark_marks[int(kind.z)].x, own, 0.5 + 0.5 * cos(round_at - TAU * 6.0 * own), kind.w);
			if (high * (0.3 + 1.2 * bark_noise(vec2(floor(fract(round_at / TAU) * 32.0), floor(up)), 32.0, vec2(4.0, 3.0), own)) > up - 1.0) {
				float s = 1.4 + clamp(fd, -1.0, 0.0) * 1.4 + (hash12(floor(src) + own * 97.0) > 0.6 ? 0.8 : 0.0);
				col = moss_step(clamp(s, 0.0, 3.0));
				shade = moss_step(clamp(s - 1.0, 0.0, 3.0));
			} else {
				float tone = mix(0.88, 1.08, hash12(vec2(own * 311.0, 3.0)));
				col *= tone;
				shade *= tone;
			}
		}
#endif
	} else if (k == KIND_CLUMP && is_fruit(kind.y)) {
#ifdef TUBES
		discard;
#else
		// A fruit (vertex(): its card, kind.w its size + 16 when in pairs + 32 when it ripens on the tree, lit_data its
		// own random and its clump's facing to the sun): its pixel's part (fruit_card), as ripe as it is in FRUIT_STAGES
		// (fruit_ripe.x, each by its own `early`; ripe all the time it hangs if it does not ripen on the tree), a step
		// darker on the crown's side turned from the sun, not tinted by the season.
		if (dither < see_through(texel, world_pos)) {
			discard;
		}
		float fsize = mod(kind.w, 16.0);
		int fshade;
		float early;
		int fp = fruit_card(floor(card), lit_data.x, fsize, mod(floor(kind.w / 16.0), 2.0) > 0.5, fshade, early);
		if (fp == 0) {
			discard;
		}
		float fripe = kind.w > 31.5 ? round(clamp(fruit_ripe.x + early * FRUIT_SPREAD, 0.0, 1.0) * FRUIT_STAGES)
			/ FRUIT_STAGES : 1.0;
		vec3 wet = vec3(1.0 - 0.25 * wetness);
		col = fruit_colour(row, fp, fshade, fripe, lit_data.y) * wet;
		shade = col * BERRY_SHADED;
#endif
	} else {
#ifdef TUBES
		discard;
#else
		if (dither < (low ? low_through(texel, world_pos) : see_through(texel, world_pos))) {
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
			// bumps across the module, standing a little over the leaves' top in each column, lit as a pad (not on a
			// sapling's leaf: tops_at holds the style's 8 modules only).
			float cap = -1.0;
			float under_cap = 0.0;
			if ((year == YEAR_DRY || year == YEAR_EVERGREEN) && grown > 0.0 && tops_at >= 0 && kind.y < LEAF_BIT - 0.5) {
				int m = int(kind.y) & 7;
				int mset = int(mod(floor(ramp_row / 2048.0), 16.0));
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
			if (((a & 48) == 0 && cap < 0.0) || sprout_cut(kind.y, di, src)) {
				discard;
			}
			bool berry = false;
			float dm = dot(n, L);
			// A broadleaf's: its lump's normal by the way from its middle (lit_data.zw: its map, the tree's turn).
			bool mapped = lit_data.z >= 0.0;
			float turn = floor(lit_data.w / 4096.0);
			vec2 at0 = vec2(lit_data.z, lit_data.w - 4096.0 * turn);
			vec2 heights = map_heights[di];
			// A falling tree's in its own frame (fall_q undone).
			vec4 qi = vec4(-fq.xyz, fq.w);
			vec3 lt = untwist(quat_turn(qi, L), turn);
			lamp_n = n;
			if (mapped) {
				vec3 ln = lump_normal(at0, untwist(quat_turn(qi, n), turn), heights);
				dm = dot(ln, lt);
				lamp_n = quat_turn(fq, twist(ln, turn));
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
					vec3 ln = lump_normal(at0, untwist(quat_turn(qi, n * kind.w + delta), turn), heights);
					d = dot(ln, lt);
					lamp_n = quat_turn(fq, twist(ln, turn));
				} else {
					// The oak's: the clump's normal turned by the body's curvature (kind.w) toward where the leaf lies.
					lamp_n = normalize(n + (delta - n * dot(delta, n)) * kind.w);
					d = dot(lamp_n, L);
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
				// A bush's role 3 is a berry's pixel (it has no maple outline); on its bare twigs in winter
				// (YEAR_BERRIES) its clump shows the berries alone.
				berry = row > 127.5 && role == 3;
				if (year == YEAR_BERRIES && !berry) {
					discard;
				}
				// The outline and the vein a step under the body, the maple's outline (role 3) half a step more.
				float drop = body ? 0.0 : (role == 3 ? 1.0 + MAPLE_OUT : 1.0);
				tone = b - drop;
				shade_tone = bs - drop;
				if (d > HEART_D && body && (a & 4) != 0) {
					tone = min(6.0, b + HEART_ADD);
				}
			}
			// (The crown's far side, seen through a gap: its dark leaves lighter, still told apart.)
			tone = clamp(tone - under_cap + (!low && dot(n, toward_camera()) < 0.0 ? 0.9 * (1.0 - smoothstep(1.5, 3.0, tone)) : 0.0), 1.0, 6.0);
			shade_tone = clamp(min(shade_tone, tone), 1.0, 6.0);
			col = steps_colour(row, bush_fill(row, tone));
			shade = steps_colour(row, bush_fill(row, shade_tone));
			vec3 wet = vec3(1.0 - 0.25 * wetness);
			if (berry) {
				// Its berry (p3d_bush.berry_dots: shine, middle, shade) by the side of the bush its clump is on (its
				// lump's normal at its middle), a step darker in a shadow, not tinted by the season.
				col = berry_colour(row, (a & 4) != 0 ? BERRY_LIT.x : ((a & 8) != 0 ? BERRY_LIT.z : BERRY_LIT.y), dm);
				shade = col * BERRY_SHADED;
				tint_k = wet;
			} else if (cap >= 0.0) {
				col = snow_tone(cap);
				shade = snow_tone(cap > 5.5 ? max(cap - 6.0, 1.0) + 5.0 : max(cap - 1.0, 1.0));
				tint_k = vec3(1.0);
			} else if ((a & 16) != 0 && blossom_amount > 0.0 && row < 127.5
					&& texelFetch(codes, ivec2(SEASON_BLOSSOM_AT, ramps_y + int(row)), 0).a > 0.5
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
		} else if (k == KIND_BUNCH) {
			vec4 g = texelFetch(codes, ivec2(floor(src)), 0);
			int code = int(round(g.r * 255.0));
			int role = code & 7;
			bool hole = in_void(card.y, di, kind.w);
			bool leaf = !(role == 0 || (role == 1 && hole));
			// A dry willow's cap of snow on its bunch's top (winter23.cap2 'crown' on the pictures' hanging modules):
			// on its leaves near its anchor's row with fewer of their own over them than the cap is deep (the drawing's
			// width x CAP_K, deeper as the bell's normal there is up, lit_data.w, and as the snow grows; in bumps), and a
			// pixel over them its soft outline.
			float cap = -1.0;
			if (year == YEAR_DRY && grown > 0.0) {
				vec4 bs = bunch_sizes[di];
				float ny = mod(lit_data.w, 128.0) / 32.0 - 1.0;
				float rnd = floor(lit_data.w / 128.0) / 64.0;
				float deep = bs.x * mix(CAP_K0, CAP_K1, rnd) * clamp((ny - CAP_UP0) / (CAP_UP1 - CAP_UP0), 0.0, 1.0)
					* grown;
				float cd = round(cap_depth(card.x / max(bs.x, 1.0) * MODULE, deep, rnd));
				float up_n = 0.0;
				for (int j = 1; j <= 6; j++) {
					vec2 q = src - vec2(0.0, float(j));
					if (up_n > float(j) - 1.5 && card.y - float(j) >= 0.0 && (code_at(q) & 7) != 0) {
						up_n += 1.0;
					}
				}
				bool below = card.y + 1.0 < bs.y && (code_at(src + vec2(0.0, 1.0)) & 7) != 0;
				if (cd >= 1.0 && card.y < bs.w + cd + BUNCH_CAP_REACH && ((leaf && up_n < cd) || (!leaf && below))) {
					float v = leaf ? (up_n + 0.5) / cd : 0.0;
					float nx = 0.6 * (card.x - bs.x * 0.5) / max(bs.x * 0.5, 1.0);
					float nu = 1.0 - 2.0 * v;
					float nz = sqrt(max(0.0, 1.0 - nx * nx - 0.6 * nu * nu));
					cap = snow_band(nx * dot(L, vec3(right2.x, 0.0, right2.y)) + nu * 0.62 + nz * 0.48 + CAP_LIT);
					cap = max(1.0, cap - (lit_data.z > 0.5 ? 1.0 : 0.0)) + (leaf ? 0.0 : 5.0);
				}
			}
			if (!leaf && cap < 0.0) {
				discard;
			}
			// The sun in the camera's frame (x right, y up, z toward the camera), as the mockup's.
			float lx = dot(L, vec3(right2.x, 0.0, right2.y));
			float wx = clamp(lx / BUNCH_SIDE_X, -1.0, 1.0);
			vec2 l2 = vec2(lx, dot(L, vec3(-view_up.x, 0.0, -view_up.y)) - L.y) / BUNCH_SCREEN;
			l2 /= max(1.0, length(l2));
			float b = lit_data.x;
			float v = role == 1 ? -1.0 : bunch_tone(code, g, wx, l2, b < 2.5);
			float vs = role == 1 ? -1.0 : bunch_tone(code, g, wx, l2, true);
			tone = b + v;
			if (lit_data.y < BUNCH_LIT.z) {
				tone = min(tone, 5.0);
			}
			if (hole && lit_data.z > 0.5) {
				// A far bunch's leaves under the void line: their inner side, in the shade.
				tone = 2.0 + vs;
			}
			tone = clamp(tone, 0.0, 6.0);
			shade_tone = clamp(min(2.0 + vs, tone), 0.0, 6.0);
			col = steps_colour(row, tone);
			shade = steps_colour(row, shade_tone);
			if (cap >= 0.0) {
				col = snow_tone(cap);
				shade = snow_tone(cap > 5.5 ? max(cap - 6.0, 1.0) + 5.0 : max(cap - 1.0, 1.0));
				tint_k = vec3(1.0);
			} else if (year == YEAR_DRY && leaf_amount < 0.8) {
				// The dry leaves of a willow keeping them, as a clump's.
				vec3 wet = vec3(1.0 - 0.25 * wetness);
				float dry = clamp((0.8 - leaf_amount) / 0.25, 0.0, 1.0);
				col = mix(col * tint, steps_at(row, max(tone - DRY_DROP, 1.0), SEASON_DRY_AT) * wet, dry);
				shade = mix(shade * tint, steps_at(row, max(shade_tone - DRY_DROP, 1.0), SEASON_DRY_AT) * wet, dry);
				tint_k = vec3(1.0);
			}
		} else if (k == KIND_PALM) {
			// A palm's leaf: off it where a frond's teeth cut its side; its distance from its own edge (px) by the
			// screen's next pixels' place on the blade (its sides, its root, its tip); its light read where the pixel
			// is nearest the camera (nearer).
			bool fan = mod(floor(kind.y / 2.0), 2.0) > 0.5;
			float s = src.x;
			float vu = src.y;
			float ph = fan ? 0.0 : palm_phase(kind.z, vu);
			vec2 cut = palm_cut(fan, vec2(s, vu), ph);
			if (cut.x < 0.5) {
				discard;
			}
			vec2 sl = src + nearer.x * dx + nearer.y * dy;
			vec3 n = normalize(nrm + nearer.x * dnx + nearer.y * dny);
			float b = lit_data.x;
			float d = lit_data.y;
			bool far = abs(lit_data.z) > PALM_SPLIT_SUN && vu * sign(lit_data.z) < -PALM_SPLIT;
			bool rib = abs(vu) < 0.5 * max(abs(dx.y), abs(dy.y));
			tone = palm_tone(fan, b, cut.y, sl.x, vu, dot(n, L) - d, far, rib);
			// In the sun's shadow: as if its middle faced away (at most the base step 2), nothing lit more than it.
			shade_tone = min(tone, palm_tone(fan, min(b, 2.0 - mod(kind.y, 2.0)), cut.y, sl.x, vu, 0.0, far, rib));
			col = steps_colour(row, tone);
			shade = steps_colour(row, shade_tone);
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
					bool at_top = cd >= 1.0 && below < cd + (row > 127.5 ? BUSH_TUFT_REACH : TUFT_REACH);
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
			// A tuft's own light off the rule (quarter steps: a bush's, the juniper's 1) and its way's facing to the sun
			// (packed in lit_data.y, which its band does not take).
			float own_l = ball ? floor(lit_data.y / 4.0) / 4.0 : 0.0;
			float way_l = lit_data.y - 4.0 * floor(lit_data.y / 4.0) - 1.0;
			if (ball) {
				// A pine's tuft: the band of its umbrella's ball where this pixel is in its ellipse (conifer21:
				// the front half of a ball facing the camera, + BALL_WRAP up), lit_data.x its inner ring's step.
				vec2 q = nrm.xy / max(1.0, length(nrm.xy));
				vec3 to = toward_camera();
				vec3 rt = vec3(right2.x, 0.0, right2.y);
				lamp_n = rt * q.x - normalize(cross(to, rt)) * q.y + to * sqrt(max(1.0 - dot(q, q), 0.0));
				vec3 nb = lamp_n + vec3(0.0, BALL_WRAP, 0.0);
				dl = dot(nb, L) / length(nb);
				b = frond_band(dl) + lit_data.x;
			}
			bool lit = abs(lit_data.z) > FRONDS_SIDE ? ((lit_data.z > 0.0) == (card.y > 0.0)) : true;
			// A pine's needles half a step under its body: a cushion reads as one, not as strokes.
			float stroke = body ? 0.0 : (ball ? 0.5 : 1.0);
			float t = (lit ? b : b - 1.0) - stroke;
			float ts = (lit ? min(b, 2.0) : min(b, 2.0) - 1.0) - stroke;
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
			// Its own light on top of the rule's steps (p3d_bush.juniper: none under its floor, which its ramp keeps).
			tone = clamp(clamp(min(t, dl < FRONDS_PALE ? 5.0 : 6.0), 0.0, 6.0) + own_l, 0.0, 6.0);
			shade_tone = clamp(min(clamp(ts, 0.0, 6.0) + own_l, tone), 0.0, 6.0);
			col = steps_colour(row, bush_fill(row, tone));
			shade = steps_colour(row, bush_fill(row, shade_tone));
			if (ball && !snowy && mod(floor(kind.y / BERRY_BIT), 2.0) > 0.5) {
				// A juniper's berry (one a frond: p3d_bush.juniper's berry_dots), its top left pixel where its rachis
				// is JUNIPER_BERRY along it by its own random, found on the screen by the drawing's next texels (dx, dy:
				// the card is flat, they hold all over it); this pixel's part of it its place from there.
				vec4 fa = frond_axes[di];
				float ub = mix(JUNIPER_BERRY.x, JUNIPER_BERRY.y, fract(fown * 13.7 + 0.31));
				vec2 dd = fc.xy + fa.xy + fa.zw * (ub * frond_sizes[di].x) - src;
				float det = dx.x * dy.y - dx.y * dy.x;
				// The screen pixels from this one to there (x right, y down the screen: nrm.y grows down it).
				vec2 o = vec2(dd.x * dy.y - dd.y * dy.x, dx.x * dd.y - dx.y * dd.x) / (abs(det) > 1e-6 ? det : 1e-6);
				o.y *= dny.y > 0.0 ? 1.0 : -1.0;
				vec2 ij = -floor(o + 0.5);
				if (abs(det) > 1e-6 && ij.x >= 0.0 && ij.x <= 1.0 && ij.y >= 0.0 && ij.y <= 1.0) {
					col = berry_colour(row, ij.x + ij.y < 0.5 ? BERRY_LIT.x : (ij.x + ij.y > 1.5 ? BERRY_LIT.z
						: BERRY_LIT.y), way_l);
					shade = col * BERRY_SHADED;
					tint_k = vec3(1.0 - 0.25 * wetness);
				}
			}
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
			// A bush's by its own light (lit_data.y) up to its leaves' third step, the evergreen juniper's by the fronds'
			// bands (p3d_bush.juniper's dome).
			bool bush = row > 127.5;
			float own_l = bush ? lit_data.y : 0.0;
			st = bush && year == YEAR_EVERGREEN ? frond_band(d) : st;
			// The willow's (bits 1): one flat step, its custom's (kind.w).
			tone = mod(kind.y, 2.0) > 0.5 ? kind.w : clamp(st - 2.0 + own_l, 1.0, 2.0 + max(own_l, 1.0));
			col = steps_colour(row, bush_fill(row, tone));
			shade = steps_colour(row, bush_fill(row, min(tone, 1.0)));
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
		if (!low && year != YEAR_DEAD && (k == KIND_CLUMP || k == KIND_FROND || k == KIND_BUNCH) && tint_k == tint) {
			// The sun through the leaves (none of it in another's shadow: `shade` stays): where they face a little away
			// from it, at the crown's rim, where it is a leaf or two deep and open to the sky, a leaf more or less.
			vec3 ln = normalize(lamp_n);
			float to_sun = dot(ln, L);
			float thru = smoothstep(-0.75, 0.0, to_sun) * (1.0 - smoothstep(0.15, 0.6, to_sun))
				* smoothstep(0.15, 0.7, 1.0 - abs(dot(ln, toward_camera()))) * (1.0 - card_shade.z)
				* (0.6 + 0.8 * hash12(floor(src / 3.0) + lit_data.x * 50.0)) * cloud_light(world_pos);
			thru = floor(thru * 5.0 + 0.5) / 5.0;
			// (Red leaves and pink blossom let little of it through: they would burn like neon.)
			col *= 1.0 + thru * LEAF_GLOW * mix(0.25, 1.0, smoothstep(0.35, 0.85, col.g / max(col.r, 0.01)));
		}
		if (ash_lies > 0.0 && (k == KIND_CLUMP || k == KIND_FROND || k == KIND_BUNCH)) {
			ash_over(floor(src), fract(lit_data.x * 7.0), normalize(lamp_n).y, tone / 6.0, shade_tone / 6.0, col, shade);
		}
		// Hoarfrost on a clear frosty morning (hoarfrost): a bush's leaves with nothing over them in the drawing go
		// white, leaf by leaf, and a few inside.
		if (hoarfrost > 0.0 && low && k == KIND_CLUMP) {
			vec2 at = floor(src);
			float hf = hash12(at + fract(lit_data.x * 7.0) * 131.0);
			int a_up = int(round(texelFetch(codes, ivec2(at) - ivec2(0, 1), 0).a * 255.0));
			if (((a_up & 48) == 0 && hf < hoarfrost * 1.2) || hf < hoarfrost * 0.1) {
				col = HOAR_COLOR * (0.94 + 0.1 * hf);
				shade = col * vec3(0.72, 0.8, 0.92);
			}
		}
#endif
	}
#ifndef TUBES
	// The crown's baked shade: the less of the sky a card sees, the darker, in its 16 steps along a frond too.
	// (What a gap shows of the crown's far side is lit through the leaves: less dark.)
	bool inner = k == KIND_CLUMP && !low && dot(nrm, toward_camera()) < 0.0;
	vec3 ao = mix(vec3(1.0), AO_DARK, floor(card_shade.z * 15.0 + 0.5) / 15.0 * (inner ? 0.4 : 1.0));
	col *= ao;
	shade *= ao;
#endif
	// No black on a tree (user 2026-12-28): its darkest tones are raised to SHADE_FLOOR, their hue kept.
	float shade_l = max(dot(shade, LUMA), 0.02);
	shade *= max(1.0, (SHADE_FLOOR + 0.3 * shade_l) / shade_l);
	// The fog as at a point FOG_AHEAD in front (as the pictures').
	vec3 fog_pos = world_pos - vec3(view_up.x, 0.0, view_up.y) * FOG_AHEAD;
	vec4 veiled = veil_ahead(fog_pos, world_pos.xz, depth_fade(world_pos.y));
	float sun_part = sea_bright(world_pos.y);
	vec3 lit_col = col * TONE * (1.0 - veiled.a);
	ALBEDO = lit_col * sun_part;
	// For light(): the normal a lamp lights (view space, its z's sign that of the next), how much the lamps' light
	// must be raised under the sea (sea_undo, one for all colours: a tree's parts stand over it but the mangrove's
	// roots) and how much of the sun the clouds let through.
	vec3 nv = normalize((VIEW_MATRIX * vec4(lamp_n, 0.0)).xyz);
	float gain = dot(sea_undo(lit_col, sun_part), vec3(1.0 / 3.0));
	lamp_gain = vec4(nv.xy, nv.z < 0.0 ? -gain : gain, cloud_light(world_pos));
	shaded = shade != col ? shade * TONE * (1.0 - veiled.a) * sun_part : vec3(-1.0);
	EMISSION = veiled.rgb;
	// Lit as the pictures are: as if facing up and toward the viewer.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.6, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#ifdef OUTLINE
	ALPHA = 1.0;
#endif
	// The always-on screen: a tree's wood in one flat colour and its leaves in another, both its own (by its foot).
	if (aod_flat > 0.0) {
		vec3 shone = EMISSION;
		bool wood = k == KIND_TUBE || k == KIND_FACE || k == KIND_CORE || k == KIND_FLAT_CORE;
		ALBEDO = vec3(0.0);
		EMISSION = aod_flat_look(hash13(floor(foot_pos * 2.0)) * 977.0 + (wood ? 300.0 : 400.0), vec3(0.0, 1.0, 0.0));
		shaded = vec3(-1.0);
		if (aod_flat > 1.5) {
			float tone = wood ? 0.35 : 0.45 + 0.5 * lcd_side(lamp_n);
			ALBEDO = vec3(tone * (1.0 - veiled.a) * sun_part, 0.0, 0.0);
			EMISSION = lcd_look(hash13(floor(foot_pos * 2.0)) * 977.0 + (wood ? 300.0 : 400.0), vec3(0.0, 1.0, 0.0), shone);
		}
	}
	COMPAT_COLORS
#endif
}

#ifndef CASTER
void light() {
	// A light without colour (Sky.ever_light: no energy, always there on Compatibility) gives nothing: skipped as if
	// it were not there (light() may not return early).
	if (LIGHT_IS_DIRECTIONAL || dot(LIGHT_COLOR, LIGHT_COLOR) > 0.0) {
		if (!LIGHT_IS_DIRECTIONAL) {
			// A torch or a fire lights what of the tree is turned to where it stands in the world (world.gdshader's way:
			// the light's way undone of the shear), each leaf, frond and tube by its own normal (lamp_gain), in its
			// rings by the distance in the world, as the ground under the tree.
			vec3 n = vec3(lamp_gain.xy, sign(lamp_gain.z) * sqrt(max(1.0 - dot(lamp_gain.xy, lamp_gain.xy), 0.0)));
			vec3 to_light = normalize((VIEW_MATRIX * vec4(unshear_dir((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz), 0.0)).xyz);
			vec2 texel = light_texel(light_xz);
			float stretch = light_stretch(INV_VIEW_MATRIX, LIGHT);
			vec3 lit = toon_light(n, to_light, LIGHT_COLOR, ATTENUATION, SPECULAR_AMOUNT, false, 1.0, texel, stretch);
#ifndef TUBES
			// Leaves let a lamp's light through: what of a crown is turned away from it gets a share of what it would
			// if it faced it, in the same rings.
			lit = max(lit, toon_light(to_light, to_light, LIGHT_COLOR, ATTENUATION, SPECULAR_AMOUNT, false, 1.0, texel, stretch)
				* LEAF_THROUGH);
#endif
			DIFFUSE_LIGHT += lit * abs(lamp_gain.z);
		} else {
			vec3 lit = toon_light(NORMAL, LIGHT, LIGHT_COLOR, 1.0, 1.0, true, lamp_gain.a, light_texel(light_xz), light_reach);
			if (shaded.r >= 0.0 && sun_reach(ATTENUATION, light_texel(light_xz)) < 0.5) {
				// In another's shadow: the shaded side's tone (its blue) as much darker than the lit tone as half way
				// (SHADOW_SHARE) from how much darker it is by itself to how much darker the ground is in a shadow
				// (ground_share): the shaded tone alone drew the shadows on crowns twice as dark as the ground's (user
				// 2026-12-13).
				vec3 dim = toon_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, 1.0, true, lamp_gain.a, light_texel(light_xz),
					light_reach);
				vec3 tone = max(1.055 * pow(ALBEDO, vec3(0.416666667)) - 0.055, vec3(0.0));
				float keep = ground_share(lit, dim) * dot(tone, LUMA) / max(dot(shaded, LUMA), 1e-4);
				vec3 in_shadow = shaded * mix(1.0, keep, SHADOW_SHARE);
				// (No black here either, the leaves still told apart: the least by the lit tone.)
				// Dark in the leaf's own hue, not in the shadow's blue (user 2026-12-28).
				in_shadow = mix(in_shadow, tone * dot(in_shadow, LUMA) / max(dot(tone, LUMA), 0.01), 0.75);
				in_shadow *= max(1.0, min(dot(shaded, LUMA), SHADE_FLOOR - 0.01 + 0.2 * dot(tone, LUMA)) / max(dot(in_shadow, LUMA), 0.01));
				DIFFUSE_LIGHT += sun_as(lit, ALBEDO, in_shadow);
			} else {
				DIFFUSE_LIGHT += compat_sun(lit, ALBEDO);
			}
		}
	}
}
#endif
