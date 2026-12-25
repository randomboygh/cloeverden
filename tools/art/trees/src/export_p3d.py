"""Steps 2 and 4 of the pseudo-3D trees (the library's plan/design/trees-requirements.md): the oak, the spruce, the fir,
the larch, the pine, the broadleaf species, the dead tree, the willow and the palms as their approved mockups build them,
written as the data the game draws them from in 3D (src/client/world/tree_volumes.gd, shaders/tree_volume.gdshader):
  oak     p3d_ball.py's job gifc: the crown one bumpy body (Ball), the leaf clumps set over it (Ball.place), the dark
          core the same body x 0.92, lit leaf by leaf by the body's normal where the leaf lies (the game's shader keeps
          the rule: p3d_ball.job, light 'mix', fn 'lin', SM5);
  spruce  p3d_spruce.py's job h6_d9: frond 6 of reference 124 with needle strokes (hatch 4) laid in 3D along every
          branch of the approved tiers (widened W5, base B5, the crown 9 px lower, each frond's random its own), the
          dark core the tiers' shape x 0.7.
  fir, larch  as the spruce (p3d_conifers.py's fir_NN, larch_NN: p3d_tubes.spruce with their own generator data,
          conifer21.CSPEC): the fronds along a tier SPACING_K of the generator's spacing apart, the cone as wide and
          the crown as low (CONES, LOWER) as the game's pictures were;
  pine    p3d_conifers.py's pineC_NN (the user's pick Б «пышнее», 2026-11-28 23:58 MSK): pine_pr2's whorls with no
          depth squash, at the end of every twig a tuft of the same frond (1.5 x the fronds of the game's caps, each
          1.25 x its spoke), the umbrellas round a whorl one per 3.5 x their twigs, the crown raised 31 px so that the
          bare trunk under it stays as the game's; an umbrella's fronds lit together as one ball (conifer21's rule:
          each pixel by its place in the ellipse the umbrella covers on the screen, BALL_WRAP up), no dark core; its
          trunk shows the bark's relief down to pine_pr2.RELIEF_R;
  linden, birch, poplar, maple, red_maple, apple, cherry, bird_cherry, rowan, acacia, ceiba, mangrove
          p3d_broadleaf.py's <key>_NN (approved 2026-11-29 02:55 MSK, the mild relief): the oak's rule on the
          species' own crown body (p3d_broadleaf.SHAPES: one lump or several, each a ball of its own), its clumps of
          its leaf style's modules (dots, round, blades, maple; the species of a style share them in the game), lifted
          over the body as much less as its leaves are smaller (tree123.RATIO), the acacia's leaves a step darker
          (p3d_broadleaf.DL), the dark core each lump x 0.92; each lump's normal map (lump_maps), so that the game
          lights a leaf by the lump's true normal where it lies, as the mockup does;
  deadwood  p3d_broadleaf.py's deadwood_NN: no crown, its trunk, limbs and twigs down to TWIG_MIN_R as tubes as wide
          as the mockup draws them (wide_r), the twigs outlined thinner (TWIG_BIT).
  willow  p3d_willow_palms.py's willow_NN (approved 2026-11-29, pick A: honest depth): willow22's bell taken whole into
          the true frame, its hanging bunches set on it as willow22 sets them, each a card of its bunch drawing at its
          anchor (hangmod22's, all 72 in the codes and the small ones, WILLOW_SMALL: willow_codes), lifted
          WILLOW_LIFT x the oak's clumps' lift; the
          dark mass the bell x 0.92 down to each sector's void line (willow22's voids, its own height a sector), one
          flat step; the trunk, limbs and roots as tubes in the bell's shade (willow_shades, as the pine's crown_shades).
  palm, fan_palm  p3d_willow_palms.py's palm_NN, fan_palm_NN (approved 2026-11-29 with the willow): palmtree22's palm
          (the game's pictures' seed) with no depth squash, each leaf (palm22.Leaf) a strip of quads along its blade
          (palm_leaf_quads), its light the mockup's rule (the shader's palm_tone: a fan's lit rim, inner ribs and core,
          a frond's fall from its rachis, its teeth cut by the shader); the heart a flat dark ball; the trunk one tube
          of palmtree22's scales (palm_scales) in the crown's shade (palm_shades), its spikes and root nubs short tubes
          drawn in the outline's tone.
The trunk, the limbs and the roots are tubes as p3d_tubes.py (plan step 1) lays them: the generator's limbs in the true
frame, the trunk's foot carried down into the ground widening as the reference's foot, feet25's roots shorter and
thicker at the trunk ('short'), the crowns lowered (LOWER) so that the trunk shows as tall as approved.
Every look of look.yaml (3 sizes x VARIANTS variants) is built at its size the way the generator builds the approved tree's
(h = s^(2/3)): the oak's crown and the broadleaf ones (x h, their clumps keep their pixel size: fewer on a smaller
tree), the spruce's tiers (conifer21). So is the young tree (a sapling grown its `young` share, Growth.place_young),
YOUNG_VARIANTS variants at size YOUNG as p3d_young.py's approved mockup (the user's pick 4А, 2026-11-29; the pine's at 05:47 MSK):
a broadleaf crown's lowest point higher over the ground than the grown tree's scaled down (p3d_young.cy0_of), so its
stem shows, the stem kept down to YOUNG_MIN_R and YOUNG_STEM times as wide as the mockup draws it (wide_r). Writes volume.yaml beside its look.yaml (where.py: content/plants/<key>/tree/) and a `volume:` line there.

volume.yaml (the tree's own frame: x right, y up from the ground, z
toward the camera at turn 0, the trunk's axis at x = z = 0; arrays base64, float32 little-endian or bytes):
  codes: [w, h, RGBA8 bytes]  the drawings as codes. A leaf module's texel (8 modules of 30 x 30 in a row, as
          render7.MODS: 4 layouts, then the same mirrored): red, green 128 + the leaf's middle from the module's
          middle (px, x right, y down), blue the leaf's angle about the middle (256ths of a turn, y down), alpha 128 +
          role (bits 0..1: 0 outline, 1 body, 2 vein, 3 the maple's outline, half a step darker) + 4 its inside (1 px
          or more from its edge; a dots leaf's heart) + 8 a leaf on top (in the middle) + 16 a leaf + 32 the dark disc
          under the leaves + 64 a dot (lit by where it lies off its clump's middle, none near it: module123.facing).
          A broadleaf's modules are its style's (style_codes); the dead tree has none (its codes only its bark map).
          A frond's texel: red 1 a stroke (needles, the rachis), 2 its body (with its contour, drawn again after the
          turn); 0 nothing. A willow's bunch texel: see willow_codes.
  modules: [x, y, size, middle x, middle y, count]       where the leaf modules are in `codes`
  style, lift, light  a broadleaf's leaf style (its modules shared in the game by the species of the style), its
          clumps' lift over the body as a part of the oak's LIFT and its leaves' light in steps off the oak's rule
  frond: [x, y, w, h, root x, root y, axis x, axis y, length, half width on the right, on the left, length in 3D]
          where the frond is in `codes`, its rachis (root -> tip, px of the drawing) and how long it is laid
  bunches: [x, y, w, h, anchor x, anchor y, count, a row]  the willow's: where its bunch drawings are in `codes`, a
          drawing's size and anchor (an odd drawing is mirrored: its anchor's x is w - 1 - this), how many, how many a
          row; with `lift` (its bunches' lift over the bell, a part of the oak's LIFT)
  bark: [x, y, w, h]  where the bark map is in `codes` (p3d_tubes.bark_wrap: red the relief 0..4, 0..2 a crevice, 3 a
          plate, 4 a plate's raised edge; w columns round a tube, a row a px along it, wrapping; a palm's: its scales,
          palm_scales, red palmtree22's relief, one scale round in its columns, PALM_ROWS rows a row of scales)
  maps: [x, y, cols, count, up, down]  a broadleaf's: where its crown lumps' normal maps are in `codes` (lump_maps:
          MAP_N texels square each, cols a row; variant 0's lumps, then variant 1's and so on): a lump's outward normal by the way
          from its middle in its own frame (the way's height over the middle / up, under it / down: its lumps' heights
          as parts of their radii), octahedral (y up), its x, y, z as (n + 1) x 127.5 in red, green, blue
  looks: one per size and variant, in look.yaml's order: size, variant; reach [y, half height, radius] (world
          units): a spheroid about the axis holding the whole crown (the shadow's casters sink to its far side);
          quads, cards, tubes: how many quads its mesh has, the first `cards` of them its clumps or fronds, the last
          `tubes` its trunk, limbs and roots (the game draws them apart, their outline round them all); then its
          corners (4 a quad, the game's mesh takes them as they are: tree_volume.gdshader), each array base64 float32:
    pos     x, y, z (world units): a clump's middle, a frond's root, a bunch's anchor, the core's and the tubes' corners
    nrm     x, y, z: a clump's body normal (a broadleaf's: the way from its lump's middle), a frond's direction, a
            bunch's bell normal, the core's and the tubes' normals
    uv      a clump's corner (0 / 1, 0 / 1), a frond's (along the rachis -0.08 / 1.08, across -1 / 1), a tube's bark
            (around 0..1; along px, from the tube's own row of the bark map), a palm leaf's (along it 0..1, across -1..1)
    custom  kind + 8 x its bits (0 a clump + 8 x its module, 1 a frond + 8 x (1 the leader + 2 a frond of an inner ring
            + 4 a pine's tuft, lit as its umbrella's ball), 2 the oak's core (a broadleaf's; + 8 x 1 one flat step,
            its next number: the willow's dark mass), 3 the spruce's core (the
            fir's, the larch's; + 8 x 2 an evergreen's: the palm's heart), 4 a tube + 8 x (1 its bark's relief down to
            RELIEF_LOW: the pine's trunk, the birch's (PALE) and its pieces, + 2 in its own crown's shade: the pine's wood, the willow's and the palm's, + 4
            a twig outlined thinner: the dead tree's and a piece's, with 16 a palm's spike or root nub, + 8 a root: a
            falling tree leaves it in the ground, + 16 a palm's wood: its scales, + 32 a piece's wood: no darker rim),
            5 a cut's face (p3d_wood: its radius, its drawing under the bark maps; + 8 x 1 a standing tree's cut,
            drawn while it falls), 6 a willow's bunch + 8 x its drawing, 7 a palm leaf + 8 x (1 a leaf of the lower layer, a step
            darker, + 2 a fan's)), then a clump's curvature
            (the oak's: how fast the body's normal turns across it, 1 / px; a broadleaf's word: its lump's map, an index
            of `maps`, x 4096 + its distance from the lump's middle in 1/16 px, its nrm the way from there) and its own
            random, a bunch's void depth (px its anchor is over its sector's void line: its rows further under the
            anchor hang in the voids) and 0, a frond's scale and slope (its
            crown normal's angle over the ground, radians), a tube's radius (px) and its shade word (the pine's wood,
            crown_shades(): its azimuth round the axis in 256ths of a turn + 256 x a bit for each of SHADE_AZ suns round
            the tree its own crown hides; else 0); last the height over the foot (world units, below 0 for a root in the
            ground; the shader finds the foot's level from it). A pine's tuft packs whole numbers into its two (exact in
            a float32): its scale x 64 + 256 x its umbrella's ellipse half width on the screen (px x 2) + 65536 x its
            half height (px x 2); and where the umbrella's middle is from the frond's root, (a, b, c) px along the
            frond's direction, its side (direction x up) and up, each + 128: a + 256 b + 65536 c (ball()). A palm
            leaf's two: its normal at its middle (palm_leaf_words: (n + 1) x 127.5 as x + 256 y + 65536 z) and its
            angle round the axis (1024ths of a turn) + 1024 x its teeth's phases (64ths, the left side's + 64 x the
            right's; 0 a fan's).

    winter_quads, winter_cards, winter_pos, winter_nrm, winter_uv, winter_custom  a look of a tree going bare (or a
            dead one's): what it adds while its leaves are going or gone (p3d_seasons.py), as quads, cards and its
            corners: its balls of snow (clumps with BALL_BIT) first, then its winter's wood (tubes with WINTER_BIT, its
            twigs with RIBBON_BIT)
  stumps  as `looks`, a stump a look (p3d_wood.stump, a palm's palm_stump): + cut (its height over the
          foot) and box [radius, lowest y, highest y] (world units), its wood (tubes, then the cut's face) last; a
          look's own wood ends with the face of its cut (drawn while the tree falls)
  pieces  {log, fallen, broken: as a stump with no cut} the wood lying in the woods (p3d_wood.pieces, broken; a palm's
          palm_pieces, palm_broken), a broken trunk's sprout cards as the species' looks' (a willow's bunches, a palm's
          leaf strips) or p3d_wood.card_vertices'
  young   as `looks`, the young tree's 2 looks (variant 0, 1; the palms' at YOUNG_PALM, the willow's crown raised on
          its stem: p3d_young_willow_palms.willow_up)
  sapling as `looks`, the sapling's 4 (stage 0, the sprout, YOUNG_VARIANTS variants, then stage 1, the shoot; sapling_look):
          a broadleaf's leaves one by one, clump cards of single leaf modules (8 + 8 x the leaf row + its place, + 4
          a mirror: leaf_rows, under the 8 modules in `codes`, `modules` counting them; the clump's bits LEAF_BIT 256
          x (1 + the row) + the place), the word in place of the
          curvature the leaf's way (x, z of the unit way in the tree's frame, each (v + 1) x 127.5 rounded, x + 256 z);
          the willow's bunches of its small drawings (willow_sapling_look), a palm's leaf strips and no wood
          (palm_sapling_look); `young` and `sapling` the last blocks of the file
Run from tools/art/trees/src:  python3 export_p3d.py [repo root] [oak,spruce,fir,...: KEYS] [--young | --sapling]
(each species in a process of its own: the generator's modules keep state, some of it only a fresh process resets;
--young builds only the young looks and puts them into the species' volume.yaml as it is, the rest kept; --sapling
the saplings' looks and a broadleaf's leaf rows the same way)"""
import sys, os, math, base64, random
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import p3d_seasons as PS3
import where

SIZES = (0.42, 0.68, 1.0)
VARIANTS = 2                # a size's variants: each a seed of the species' recipe (1 + 7 v and the like). 4 were tried
                            # with the trees turned any way (2026-11-30) and dropped for their cost: the game's data
                            # file 80 -> 121 MB, its memory +61 MB (more: look_seed, export_pr3.WILLOW_WARP)
YOUNG_VARIANTS = 2          # the young tree's and the sapling's
YOUNG = 0.16                # the young tree's size (p3d_young.SIZES 'a', the user's pick 4А)
YOUNG_PALM = 0.25           # the palms' (p3d_young_willow_palms.py, the user's pick 1А: at 0.16 under their shoot)
YOUNG_CY0 = 24.0            # the young oak's crown body's lowest point over the ground, px (another species': p3d_young.cy0_of)
YOUNG_STEM = 2.0            # a young tree's trunk and roots drawn this many times as wide (their corners only: the radius
                            # the shader lights them by kept, so a thin stem shows no outline or rim; the user asked for
                            # wider young trunks, 2026-11-29); not a young palm's (palm_build), a thick tube already,
                            # lit and outlined by its own radius: kept as it was, the user's pick
YOUNG_MIN_R = 0.3           # a young tree keeps its stem down to this radius (px; the acacia's thins to 0.32 under its
                            # crown), drawn as wide as the mockup draws it (wide_r): all of it under TUBE_MIN_R on most
                            # species, which would leave the young acacia and mangrove no stem and cut the others' short
OAK_JOB = 'gifc00'          # p3d_ball.JOBS2: the approved oak (its turn, deg, is the game's to make)
SPRUCE_JOB = 'h6_d9'        # p3d_spruce.JOBS2: the approved spruce
RING_STEP = {'trunk': (7.0, 0.75), 'limb': (6.0, 0.75), 'root': (4.0, 1.5)}   # px along a tube between its rings, and
                            # the change of radius (px) that takes a ring sooner (the trunk's foot widening)
TUBE_MIN_R = 0.6            # thinner limbs (twigs) are left out
TUBE_BEND = 0.97            # a ring where a tube turns more than this (the cosine) since the last ring
LOWER = {'oak': 18.0, 'spruce': 12.0, 'fir': 8.0, 'larch': 20.0}   # p3d_tubes.LOWER, p3d_conifers.CONE: the crowns
                            # lowered (px at full size)
SPACING_K = 10.0 / 12.0     # p3d_conifers.SPACING_K: the fir's and the larch's fronds as the spruce's honest spacing
CONES = {'fir': dict(wide=1.5, drop=0.0), 'larch': dict(wide=1.5, drop=0.0)}   # p3d_conifers.CONE: wide and lowered as
                            # the game's pictures (the spruce's own: SPRUCE_JOB)
PINE_JOB = {'raise': 31.0, 'len': 1.25, 'nk': 1.5, 'umb_gap': 3.5, 'roll': 20.0, 'hatch': 4}   # p3d_conifers' pineC:
                            # the crown raised (px), a frond x its spoke, x the fronds a cap, conifer21.UMB_GAP
BARK_ROWS = 128             # rows of the bark map (p3d_tubes.bark_wrap: 1 a px along a tube, W_TEX columns round it)
BARK_SEED = {'oak': 7, 'spruce': 11, 'fir': 13, 'larch': 17, 'pine': 19, 'linden': 23, 'birch': 29, 'poplar': 31,
             'maple': 37, 'red_maple': 41, 'apple': 43, 'cherry': 47, 'bird_cherry': 53, 'rowan': 59, 'acacia': 61,
             'ceiba': 67, 'mangrove': 71, 'deadwood': 73, 'willow': 79, 'pear': 83, 'plum': 89,
             'hevea': 97, 'mahogany': 101}
PALE = ('birch',)           # a smooth pale bark with dark dashes (p3d_tubes.birch_wrap), shown on the thin trunks and the wood
                            # lying about too (a tube's flag 1): plain, they were bare white strips (user 2026-12-25)
KEYS = ('oak', 'spruce', 'fir', 'larch', 'pine', 'linden', 'birch', 'poplar', 'maple', 'red_maple', 'apple', 'cherry',
        'bird_cherry', 'rowan', 'acacia', 'ceiba', 'mangrove', 'deadwood', 'willow', 'palm', 'fan_palm', 'pear', 'plum',
        'hevea', 'mahogany')
BALL_VIEWS = 48             # the camera turns an umbrella's ellipse is measured at (ball())
SHADE_SUN = 0.40            # the pine's wood's crown shade: the sun this high (export_pr2.sun_at, the mockup's GIF_SUN:
SHADE_AZ = 16               # 47 degrees) at this many azimuths round the tree (crown_shades)
ROOTS = 'short'             # p3d_tubes.build_tubes: the roots shorter and thicker at the trunk


def b64(a):
    return base64.b64encode(np.ascontiguousarray(a).tobytes()).decode('ascii')


def f32(a):
    return b64(np.asarray(a, '<f4').reshape(-1))


# ------------------------------------------------------------------ tubes
def _frame(T):
    ref = np.array([0.0, 1.0, 0.0]) if abs(T[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
    e1 = np.cross(T, ref); e1 /= np.linalg.norm(e1)
    e2 = np.cross(T, e1)
    return e1, e2


def tube_quads(pts, rs, sides, along0=0.0, hidden=None, flag=0, wide=False, grow=1.0):
    """Quads of a tube through points pts (n x 3) of radii rs, `sides` faces round: 4 corners x 10 numbers (the
    position, the normal, the bark's around and along, the radius, `flag`: the tube's bits); a stretch whose two ends
    `hidden` says are hidden (inside the crown's dark core) left out. wide: the faces as wide as the mockup draws the
    tube (wide_r), its radius as it is; grow: the corners that many times as far from its middle line (a young tree's
    stem: YOUNG_STEM), the radius the shader takes as it is."""
    pts = np.asarray(pts, float); n = len(pts)
    if n < 2: return []
    T = np.gradient(pts, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]
    e1, e2 = _frame(T[0])
    frames = []
    for i in range(n):        # parallel transport, so the faces do not twist
        if i:
            e1 = e1 - T[i] * float(e1 @ T[i]); e1 /= max(1e-9, np.linalg.norm(e1))
            e2 = np.cross(T[i], e1)
        frames.append((e1.copy(), e2.copy()))
    seg = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]) + along0
    out = []
    for i in range(n - 1):
        if hidden is not None and hidden(pts[i], rs[i]) and hidden(pts[i + 1], rs[i + 1]): continue
        for j in range(sides):
            q = []
            for ii, jj in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                a = math.tau * jj / sides
                e1, e2 = frames[ii]
                nv = math.cos(a) * e1 + math.sin(a) * e2
                p = pts[ii] + (wide_r(rs[ii], sides) if wide else rs[ii]) * grow * nv
                q.append([*p, *nv, jj / sides, seg[ii], rs[ii], flag])
            out.append(q)
    return out


TWIG_KEEP = 0.3             # p3d_tubes.cast_view draws a tube sqrt(r^2 + this) thick: a twig keeps a pixel


def wide_r(r, sides):
    """How far from its middle line a tube of radius r px and `sides` faces puts its corners to look as wide as the
    mockup draws it (p3d_tubes.cast_view: round, TWIG_KEEP added): a convex shape's mean width is its perimeter / pi,
    a prism of 3 faces as wide on average as a round tube with corners 1.21 times as far."""
    return math.sqrt(r * r + TWIG_KEEP) * math.pi / (sides * math.sin(math.pi / sides))


def rings(C, r, step, widen):
    """Which of a tube's dense points (p3d_tubes.Tube: every 0.35 px) become its rings: one every `step` px along it,
    sooner where it turns or its radius changes by `widen`, and its last."""
    T = np.gradient(C, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]
    arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))])
    out = [0]
    for i in range(1, len(C) - 1):
        j = out[-1]
        if arc[i] - arc[j] >= step or abs(r[i] - r[j]) >= widen or float(T[i] @ T[j]) < TUBE_BEND:
            out.append(i)
    out.append(len(C) - 1)
    return np.array(out)


def rings_fit(C, r, tol=0.25, rtol=0.25):
    """Which of a tube's dense points become its rings: as few as keep each stretch between two rings, a straight
    cone, within tol px of the tube's middle line and rtol px of its radius (the bark's place along it and its normals
    are exact on a straight stretch: a straight trunk needs rings only where its taper bends)."""
    n = len(C)
    out = [0]
    i0 = 0
    while i0 < n - 1:
        best = i0 + 1
        for j in range(i0 + 2, n):
            seg = C[j] - C[i0]
            P = C[i0 + 1:j] - C[i0]
            u = np.clip(P @ seg / max(float(seg @ seg), 1e-9), 0.0, 1.0)
            rr = r[i0] + (r[j] - r[i0]) * np.arange(1, j - i0) / (j - i0)
            if np.linalg.norm(P - np.outer(u, seg), axis=1).max() > tol or np.abs(r[i0 + 1:j] - rr).max() > rtol:
                break
            best = j
        out.append(best)
        i0 = best
    return np.array(out)


def wood(t, limbs0, hidden=None, relief=False, fit=False, shade=False, min_r=None, flag=0, wide=False, stem=1.0):
    """The tree's trunk, limbs and roots as p3d_tubes.build_tubes lays them (the tree's true frame, x from the picture's
    origin), as quads in the tree's own frame (the axis at x = 0); twigs thinner than TUBE_MIN_R left out. relief: the
    trunk shows the bark's relief down to the shader's RELIEF_LOW (the pine's, pine_pr2.RELIEF_R; PALE's; a tube's flag 1).
    fit: the rings as few as the tube's shape needs (rings_fit: the pine's ~150 crooked limbs and twigs and its
    straight trunk had twice the spruce's quads), else every RING_STEP px. shade: the wood takes its own crown's shade
    (the shader's CROWN_SHADE, a tube's flag 2: the pine's limbs and twigs seen among its tufts). min_r: the thinnest
    kept (TUBE_MIN_R), flag: more bits every tube takes (TWIG_BIT: the dead tree's); wide: the faces as wide as the
    mockup draws the wood (wide_r: the dead tree's twigs, all it has to show); stem: the trunk and the roots drawn that
    many times as wide (tube_quads' grow: a young tree's, YOUNG_STEM)."""
    import p3d_tubes as PT, render16 as G, p3d_wood as WD
    out = []
    built = PT.build_tubes(t, limbs0, getattr(t, 'base', '122'), ROOTS)
    # the stump of the same tree is cut from these (p3d_wood.stump)
    WD.keep(built, relief=relief, fit=fit, min_r=min_r, flag=flag, wide=wide)
    for k, tb in enumerate(built):
        idx = rings_fit(tb.C, tb.r) if fit else rings(tb.C, tb.r, *RING_STEP[tb.kind])
        idx = idx[tb.r[idx] >= (TUBE_MIN_R if min_r is None else min_r)]
        if len(idx) < 2: continue
        pts = tb.C[idx] - np.array([G.BX, 0.0, 0.0])
        # each tube's bark from its own row of the species' bark map (p3d_tubes gives each its own map)
        along0 = float(tb.v[idx[0]]) + random.Random(int(tb.seed) * 7919 + k).randrange(BARK_ROWS)
        out += tube_quads(pts, tb.r[idx], sides_of(float(tb.r[idx].max()), tb.kind), along0=along0, hidden=hidden,
                          flag=(1 if relief and tb.kind == 'trunk' else 0) + (2 if shade else 0) + flag
                          + (WD.ROOT_BIT if tb.kind == 'root' else 0), wide=wide,
                          grow=stem if tb.kind in ('trunk', 'root') else 1.0)
    return out


def thin(s):
    """wood()'s arguments for a look of size s: a young tree's (s YOUNG) keeps its thin stem (YOUNG_MIN_R, wide), drawn
    YOUNG_STEM times as wide."""
    return dict(min_r=YOUNG_MIN_R, wide=True, stem=YOUNG_STEM) if s <= YOUNG else {}


def sides_of(r, kind):
    """Faces round a tube of greatest radius r px: a trunk 12 (8 under 6 px), so that its outline is a circle's within a
    pixel from every side (with 6 it came up to 13 % narrower than the mockup's round trunk); limbs and roots 6, 4, 3."""
    if kind == 'trunk' and r > 3.0:
        return 12 if r > 6.0 else 8
    return 6 if r > 3.0 else (4 if r > 1.5 else 3)


# ------------------------------------------------------------------ the oak
def oak_codes():
    import render7 as R, module5 as M
    S, C = M.S, M.C
    img = np.zeros((S, S * len(R.MODS), 4), np.uint8)
    for m, mod in enumerate(R.MODS):
        lf, role, depth, flip = mod['leaf'], mod['role'], mod['depth'], mod['flip']
        dsk = R.DISC[flip]
        cx = S - 1 - C[0] if flip else C[0]
        for y in range(S):
            for x in range(S):
                k = lf[y, x]
                a = 128
                px = img[y, m * S + x]
                if k >= 0:
                    ys, xs = np.nonzero(lf == k)
                    dx, dy = xs.mean() - cx, ys.mean() - C[1]
                    px[0] = int(np.clip(round(128 + dx), 0, 255)); px[1] = int(np.clip(round(128 + dy), 0, 255))
                    px[2] = int(round(mod['ang'][k] / math.tau * 256)) % 256
                    a += int(role[y, x]) | (4 if depth[y, x] >= 1 else 0) | (8 if mod['top'][k] else 0) | 16
                if dsk[y, x]: a |= 32
                px[3] = a
    return img, [0, 0, S, cx_of(False), C[1], len(R.MODS)]


def cx_of(flip):
    import module5 as M
    return M.S - 1 - M.C[0] if flip else M.C[0]


def curvature(body, q, n):
    """How fast the body's normal turns per px of a step across the clump (the game turns a leaf's normal by its
    place on the clump's card this much)."""
    e1, e2 = _frame(n)
    ks = []
    for e in (e1, -e1, e2, -e2):
        d = 7.0 * e
        m = body.normal(q + d)
        ang = math.acos(max(-1.0, min(1.0, float(m @ n))))
        ks.append(math.tan(min(ang, 1.2)) / 7.0)
    return float(np.mean(ks))


def oak_look(s, v, cy0=None):
    """The oak's look at size s; cy0: its crown body's lowest point over the ground (px), the young tree's, else the
    approved crown's lowered by LOWER, x h."""
    import p3d_ball as PB
    import export_pr1 as E, feet25 as F, render7 as R, species19 as SP, turn24 as TU, render16 as G
    F.install()
    o = PB.JOBS2[OAK_JOB]
    h = s ** (2 / 3)
    seed = 1 + 7 * v
    width = (o['width'] - 2 * PB.LEAF_R) * h + 2 * PB.LEAF_R
    body, mods = PB.sized(o['R0'] * h, o['kh'], o['amp'], seed, width, o['dmin'],
                          **{k: o[k] for k in ('lobes', 'small', 'kb', 'sepb') if k in o})
    if cy0 is None:
        cy0 = (o['hc'] - LOWER['oak']) * h - body.kh * body.R
    shape = 'ball:%.2f:%.3f:%.1f:%d' % (body.R, body.kh, cy0, seed)
    R.SHAPES[shape] = dict(label='шар', parts=[R.Part(R.ellipsoid(body.kh * body.R), body.R, PB.ZSQ * body.R)], cy=cy0, cut=0)
    spec = SP.SPEC['oak']
    SP.SPEC['oak'] = (spec[0], shape, 1.0 / h, 1.0 / h) + tuple(spec[4:])
    try:
        t = E.build('oak', s, v, lower=False)
    finally:
        SP.SPEC['oak'] = spec
    bx, cy = G.BX, float(t.cy)
    def local(p):          # the body's frame (y from its lowest point) -> the tree's
        return np.array([p[0] - bx, p[1] + cy, p[2]])
    cards = []
    for i, (p, n) in enumerate(mods):
        m = (i * 5 + seed) % len(R.MODS)
        cards.append([*local(p), *n, m, curvature(body, p, n)])
    # the dark core: the body x 0.92, its normals the body's
    core = []
    nu, nv = 14, 9
    for j in range(nv):
        for i in range(nu):
            q = []
            for ii, jj in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)):
                ph = -math.pi / 2 + math.pi * jj / nv; th = math.tau * ii / nu
                u = np.array([math.cos(ph) * math.cos(th), math.sin(ph), math.cos(ph) * math.sin(th)])
                P = body.mid + 0.92 * float(body.rho(u)) * body.sc * u
                nrm = body.normals(P[None, :])[0]
                q.append([*local(P), *nrm])
            core.append(q)
    # the trunk, the limbs and the roots as tubes (true depth: the approved frame's z / ZSQ, as p3d_tubes)
    pos0 = TU.maps(0, TU.ZSQ, 1.0, deg=0.0)[0]
    limbs0 = [TU.XLimb(lb, pos0) for lb in TU.snapshot(t)['limbs']]
    def hidden(p, r):     # inside the dark core (body x 0.92) by more than its own radius
        q = np.array([p[0] + bx, p[1] - cy, p[2]])
        return bool(body.level(q) < 0.92 - (r + 1.0) / body.R)
    tubes = wood(t, limbs0, hidden, **thin(s))
    lo = body.mid[1] - body.sc[1] * body.rmax + cy; hi = body.mid[1] + body.sc[1] * body.rmax + cy
    rad = max(math.hypot(c[0], c[2]) for c in cards) + PB.LEAF_R + 2
    reach = [(lo + hi) / 2, (hi - lo) / 2 + PB.LEAF_R + 2, rad]
    winter = PS3.bare_winter('oak', t, limbs0, hidden, [c[:6] for c in cards], reach, s, seed)
    return dict(size=s, variant=v, cards=cards, core=core, tubes=tubes, reach=reach, winter=winter)


# ------------------------------------------------------------------ the spruce
TIER_GAP_JITTER = 0.12      # a gap between two tiers off the even one, a part of it
TIER_R_JITTER = 0.04        # a tier's radius off its even taper, a part of it
TIER_R_STEP = 1.0           # each tier at least this much (px) narrower than the one under it


def _even_tiers(tiers, PS):
    """conifer21's tiers of a cone, laid evenly (user 2026-11-28 23:37 MSK: a tier about the 4th from the bottom seemed
    missing and its place lay in shade): the mockup's widening of the 2nd and 3rd tiers to the lowest one's width
    (PS._WIDEN) over its 4th a narrow odd one (conifer21's x 0.88 every other tier) left a step. The lowest and the
    highest tier stay where conifer21 lays them, those between at even gaps; the radii narrow evenly by the height,
    from the lowest tier's (x PS._BASE, as the mockup's) to the highest one's; each a little off (TIER_*_JITTER,
    drawn from the tree's own numbers, so conifer21's random draws stay as they were) and each narrower than the
    one under it."""
    def laid(self):
        out = tiers(self)
        n = len(out)
        if self.form != 'cone' or n < 3:
            return out
        y0, y1 = out[0]['y'], out[-1]['y']
        r0 = (self.Rb + 2.0) * (PS._BASE or 1.0)
        r1 = self.Rb * (1.0 / n) ** 0.9 + 2.0
        rng = random.Random(int(round(y0 * 1000.0)) * 31 + n)
        gaps = [1.0 + rng.uniform(-TIER_GAP_JITTER, TIER_GAP_JITTER) for _ in range(n - 1)]
        y = y0
        for k in range(n):
            if k:
                y = y1 if k == n - 1 else y + (y1 - y0) * gaps[k - 1] / sum(gaps)
            r = r1 + (r0 - r1) * max(0.0, 1.0 - (y - y0) / (y1 - y0)) ** 0.9
            if k:
                r = min(r * (1.0 + rng.uniform(-TIER_R_JITTER, TIER_R_JITTER)), out[k - 1]['R'] - TIER_R_STEP)
            out[k]['y'], out[k]['R'] = y, (r if k < n - 1 else r1)
        return out
    return laid


_SPEC0 = {}                 # conifer21.CSPEC as the generator has it, a species' before its first build here


def spec0(key):
    import conifer21 as C
    return _SPEC0.setdefault(key, C.CSPEC[key])


def spruce_build(s, v, key='spruce'):
    """p3d_spruce.job's tree for SPRUCE_JOB, at size s and variant v (the tree's seed 11 + 7 v, as export_pr2); the fir
    and the larch (key) as p3d_conifers.py builds them: the spruce's job with their own generator data, CONES and
    LOWER."""
    import p3d_spruce as PS
    import feet25 as F
    F.install()
    import conifer24 as C24, conifer21 as C, all23 as A, render7 as R
    PS.KEY = key
    o = dict(PS.JOBS2[SPRUCE_JOB], seed=1 + v)
    if key in CONES:
        o.update(CONES[key], spacing=spec0(key)[6] * SPACING_K)
    PS._WIDEN = o.get('widen'); PS._BASE = o.get('base')
    PS.ZS_PLACES = C.ZS = float(o.get('zs', 0.45))
    PS._SPEC0 = spec0(key)
    sp_ = list(PS._SPEC0); sp_[6] = o.get('spacing', PS._SPEC0[6]); sp_[3] = o.get('hc', PS._SPEC0[3])
    sp_[4] = PS._SPEC0[4] - o.get('drop', 0.0) - LOWER[key]; C.CSPEC[PS.KEY] = tuple(sp_)
    for k_ in [k_ for k_ in R.SHAPES if k_.startswith('conifer:')]: del R.SHAPES[k_]
    C.VIEW = np.array([0.0, C.ZS, 1.0]) / math.hypot(C.ZS, 1.0); C.SUP = np.array([0.0, 1.0, -C.ZS]) / math.hypot(C.ZS, 1.0)
    import pine_pr2 as P2_
    P2_._ORIG['zs'] = C.ZS
    import all23 as A_, shapes24 as S24, trees22 as TR, look24 as LK, pine_pr2 as P2
    A_._taller(); S24.use3d(True); P2.install(); P2.squash(PS.KEY)
    if not getattr(C.Conifer, '_widen_patched', False):
        C.Conifer._tiers = _even_tiers(C.Conifer._tiers, PS); C.Conifer._widen_patched = True
    t = TR.conifer(PS.KEY, s, W=LK.W, H=LK.H, seed=11 + 7 * v, wide=o.get('wide', 1.5), tiers_k=o.get('tiers_k', 1.5))
    snap = C24.snapshot(t)
    rng0 = random.Random(o['seed'] * 7919 + 17)
    jy0, ja0, jl0, jdr0, jr0 = o.get('jy', 0.0), math.radians(o.get('ja', 0.0)), o.get('jl', 0.0), o.get('jdroop', 0.0), o.get('jr')
    for g in snap['geom']:
        if g['top']: continue
        root, tip = g['root'].copy(), g['tip'].copy(); hh = tip - root
        Lh, ph = math.hypot(hh[0], hh[2]), math.atan2(hh[2], hh[0]); d0 = -hh[1] / max(Lh, 1e-6)
        root[1] += rng0.uniform(-jy0, jy0)
        ph += rng0.uniform(-ja0, ja0) * (1.0 if jr0 is None else min(1.0, jr0 / max(ja0 * Lh, 1e-6)))
        Lh *= 1.0 + rng0.uniform(-jl0, jl0)
        g['root'], g['tip'] = root, root + np.array([Lh * math.cos(ph), -d0 * Lh, Lh * math.sin(ph)])
        g['jturn'] = rng0.uniform(-ja0, ja0) if jr0 is not None else 0.0
        g['jdroop'] = rng0.uniform(-jdr0, jdr0)
    t.limbs0 = list(snap['limbs'])        # no squash (zs 1): the tree's own true frame (p3d_tubes.spruce)
    C24.turn(t, 0, snap, deg=None)
    return t, o


def frond_codes(src, hatch, droop, k=1.0):
    """The frond drawing (p3d_spruce.source: frond src of reference 124, needle strokes every `hatch` px) as codes,
    and where it is: its rachis, half widths and the length it is laid in 3D (k x the drawing's length seen at the
    camera when the frond points at it drooping by `droop`)."""
    import p3d_spruce as PS
    S = PS.source(src, hatch)
    f = S['f']
    img = np.zeros((f.h, f.w, 4), np.uint8)
    img[..., 3] = 255
    img[..., 0] = np.where(S['kind'] >= 0, S['kind'] + 1, 0)
    Lc = k * f.length / float(np.linalg.norm(PS.cam(PS.branch_dir(math.pi / 2, droop))))
    return img, [0, 0, f.w, f.h, float(f.root[0]), float(f.root[1]), float(f.ax[0]), float(f.ax[1]), float(f.length),
                 S['wp'], S['wm'], Lc]


def spruce_codes(key='spruce'):
    import p3d_spruce as PS, conifer21 as C
    o = PS.JOBS2[SPRUCE_JOB]
    return frond_codes(o.get('src', 6), o.get('hatch', 0), C.CSPEC[key][10], o.get('len', 1.0))


def spruce_look(s, v, frond, key='spruce'):
    import p3d_spruce as PS
    import conifer21 as C, render16 as G
    t, o = spruce_build(s, v, key)
    Lc = frond[11]
    UP = PS.UP
    bx = G.BX
    def local(p):
        return np.array([p[0] - bx, p[1], p[2]])
    ys_ = [m['ctr'][1] for _, _, m in t.mods if not m['top']]
    ylo, yhi = min(ys_), max(ys_)
    cards = []
    fronds = []
    for ctr, up, m in t.mods:
        if m['top']:
            dvec = dbr = UP.copy(); tip = m['tip']
        else:
            root, tip = m['root'].copy(), m['tip'].copy()
            hh = tip - root
            ph = math.atan2(hh[2], hh[0]); Lh = math.hypot(hh[0], hh[2])
            d0 = -hh[1] / max(Lh, 1e-6)
            dbr = PS.unit(tip - root)
            hy = (m['ctr'][1] - ylo) / max(1.0, yhi - ylo)
            d1 = d0 + o.get('droop', 0.0) * (1.0 - hy) + o.get('droop_top', 0.0) * hy + m.get('jdroop', 0.0)
            dvec = PS.branch_dir(ph + m.get('jturn', 0.0), d1)
        sc = o.get('leader', 0.8) if m['top'] else 1.0
        if not m['top'] and o.get('shrink', True):
            sc = float(np.clip(m.get('R', 99.0) / (0.8 * Lc), o.get('smin', 0.5), 1.0))
        la = float(np.linalg.norm(Lc * sc * PS.cam(dbr)))
        if m['top'] or m.get('R', 99.0) >= 0.75 * la: root3 = tip - Lc * sc * dbr
        else: root3 = m['root']
        # the light's slope (conifer21.module_pixels): the crown's normal tilted up more near the top
        hyl = (m['ctr'][1] - (t.top - t.Hc)) / max(1.0, t.Hc)
        a = math.radians(min(85.0, m['slope'] + (25 * hyl if t.form == 'cone' else 0.0)))
        cards.append([*local(root3), *dvec, sc, 1.0 if m['top'] else 0.0, 1.0 if m['deep'] < 0 else 0.0, a])
        # the larch's winter branch: from its root on the trunk (a leader's: its frond's) to the frond's tip as laid
        fronds.append((local(root3 if m['top'] else m['root']), local(root3) + np.asarray(dvec) * (Lc * sc), m['top'],
                       m['deep'] < 0, m['ctr']))
    # the dark core: the tiers' shape (conifer21._register: a surface of revolution) x core_k
    part = t.parts[0]
    nu, nv = 12, 14
    us = np.linspace(0, 1, nv + 1)
    prof = [part.prof(u) for u in us]
    core = []
    k = t.core_k
    for j in range(nv):
        r0, y0 = prof[j]; r1, y1 = prof[j + 1]
        for i in range(nu):
            q = []
            for jj, ii in ((j, i), (j + 1, i), (j + 1, i + 1), (j, i + 1)):
                rr, yy = prof[jj]
                th = math.tau * ii / nu
                x = part.x0 + k * rr * part.rx * math.cos(th)
                z = part.z0 + k * rr * part.rz * math.sin(th)
                # the normal of the surface of revolution: out, and up as the radius narrows with height
                j0, j1 = max(0, jj - 1), min(nv, jj + 1)
                dr = (prof[j1][0] - prof[j0][0]) * k * part.rx; dy = prof[j1][1] - prof[j0][1]
                nrm = np.array([math.cos(th) * dy, -dr, math.sin(th) * dy])
                nrm /= max(1e-9, np.linalg.norm(nrm))
                q.append([x - bx, yy + t.cy, z, *nrm])
            core.append(q)
    # a stretch of the trunk inside the dark core is never seen: the mockup's core stands in front of it wherever it is
    # wider than the trunk (p3d_tubes.spruce), and the game draws the core's far side alone; a margin of a pixel left
    # the thin top of the trunk peeping between the top tiers' fronds
    ring_y, ring_r = zip(*sorted((yy + t.cy, k * rr * min(part.rx, part.rz)) for rr, yy in prof))
    def hidden(p, r):
        if p[1] <= ring_y[0] or p[1] >= ring_y[-1]: return False
        reach_r = float(np.interp(p[1], ring_y, ring_r))
        return math.hypot(p[0] - (part.x0 - bx), p[2] - part.z0) + r < reach_r
    tubes = wood(t, t.limbs0, hidden, **thin(s))
    # The spheroid holds every frond (its root, middle and tip, 6 px more for its width) with its middle at the
    # lowest fronds' level: the cone's widest tiers are inside it as well as its top. The shadow's casters sink to its
    # far side; a frond left outside it (the lowest tiers of a spheroid about the cone's middle) took the shadow of
    # the crown over it and went dark.
    ys = [c[1] for c in cards]
    mid = min(ys)
    half = max(ys) + Lc + 4 - mid
    rad = 0.0
    for c in cards:
        for u in (0.0, 0.5, 1.0):
            x, y, z = (c[i] + c[3 + i] * Lc * c[6] * u for i in range(3))
            e = (y - mid) / half
            rad = max(rad, (math.hypot(x, z) + 6) / math.sqrt(max(0.05, 1.0 - e * e)))
    winter = PS3.larch_winter(t, t.limbs0, hidden, fronds, s, 1 + 7 * v) if key == 'larch' else None
    return dict(size=s, variant=v, cards=cards, core=core, tubes=tubes, reach=[mid, half, rad], winter=winter)


# ------------------------------------------------------------------ the pine
def pine_build(s, v):
    """p3d_conifers.pine's tree for its job pineC (PINE_JOB), at size s and variant v (the tree's seed 11 + 7 v): pine_pr2's
    whorls with no depth squash (its ZS_PINE 1), the crown raised, x nk the fronds a cap, the umbrellas round a whorl
    closer (conifer21.UMB_GAP)."""
    import p3d_spruce as PS
    import feet25 as F
    F.install()
    import conifer24 as C24, conifer21 as C, all23 as A, render7 as R, pine_pr2 as P2
    import shapes24 as S24, trees22 as TR, look24 as LK
    PS.KEY = 'pine'
    PS.ZS_PLACES = C.ZS = 1.0
    P2.ZS_PINE = 1.0
    for k_ in [k_ for k_ in R.SHAPES if k_.startswith('conifer:')]: del R.SHAPES[k_]
    sp = list(spec0('pine')); sp[4] += PINE_JOB['raise']; C.CSPEC['pine'] = tuple(sp)     # the bare trunk under it
    A._taller(); S24.use3d(True); P2.install(); P2.squash('pine')
    C.UMB_GAP = PINE_JOB['umb_gap']
    if not getattr(C.Conifer, '_tufts_patched', False):
        def _tiers_k(self, _t0=C.Conifer._tiers):
            out = _t0(self)
            for tt in out:
                if tt.get('spokes'): tt['n'] = int(round(tt['n'] * PINE_JOB['nk']))
            return out
        C.Conifer._tiers = _tiers_k; C.Conifer._tufts_patched = True
    t = TR.conifer('pine', s, W=LK.W, H=LK.H, seed=11 + 7 * v)
    snap = C24.snapshot(t)
    t.limbs0 = list(snap['limbs'])                    # honest (zs 1): the tree's own true frame
    C24.turn(t, 0, snap, deg=None)
    return t


def pine_codes():
    import conifer21 as C
    return frond_codes(6, PINE_JOB['hatch'], C.OUT_DROOP)


def balls(cards, Lc):
    """Each umbrella's ball (conifer21: an umbrella's fronds lit as one dome, each pixel by its place in the ellipse
    its fronds cover on the screen; p3d_conifers.pine measures it in each view): the fronds' pixels laid in 3D as
    p3d_spruce.card lays them (rolled, mirrored when growing to the right, left out seen edge-on), their box on the
    screen at BALL_VIEWS turns of the camera; the ball's middle the 3D point whose place on the screen is the boxes'
    middles at every turn (least squares), its half width and height (px) the turns' mean. {umbrella: (middle, half
    width, half height, the middle's worst miss px)}."""
    import p3d_spruce as PS
    S = PS.source(6, PINE_JOB['hatch'])
    f = S['f']
    ys, xs = np.nonzero(S['kind'] >= 0)
    q = np.stack([xs + 0.5, ys + 0.5], 1) - f.root
    al = (q @ f.ax) / f.length
    be = q @ S['nS']
    roll = math.radians(PINE_JOB['roll'])
    UP = np.array([0.0, 1.0, 0.0])
    by = {}
    for i, c in enumerate(cards):
        by.setdefault(c['umbel'], []).append(i)
    out = {}
    for u, idx in by.items():
        rows, rhs, hw, hh = [], [], [], []
        for k in range(BALL_VIEWS):
            a = math.tau * k / BALL_VIEWS
            ca, sa = math.cos(a), math.sin(a)
            def rot(P):
                return np.array([ca * P[0] - sa * P[2], P[1], sa * P[0] + ca * P[2]])
            pts = []
            for i in idx:
                c = cards[i]
                d, r0 = rot(c['dir']), rot(c['root'])
                e = np.cross(d, UP); e /= np.linalg.norm(e)
                dn = np.cross(d, e)
                ro = -roll * e[2]
                er = e * math.cos(ro) + dn * math.sin(ro)
                A = Lc * c['sc'] * PS.cam(d)
                B = c['sc'] * PS.cam(er)
                la = float(np.linalg.norm(A))
                if la < 2.0 or abs(A[0] * B[1] - A[1] * B[0]) < 0.12 * la:
                    continue
                mg = -1.0 if d[0] > 0 else 1.0
                P = r0 + np.outer(al * Lc * c['sc'], d) + np.outer(mg * be * c['sc'], er)
                pts.append(np.stack([P[:, 0], P[:, 2] - P[:, 1]], 1))
            if not pts:
                continue
            pts = np.concatenate(pts)
            lo, hi = pts.min(0), pts.max(0)
            hw.append((hi[0] - lo[0]) / 2 + 1); hh.append((hi[1] - lo[1]) / 2 + 1)
            rows += [[ca, 0.0, -sa], [sa, -1.0, ca]]; rhs += [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2]
        M, b = np.array(rows), np.array(rhs)
        cen = np.linalg.lstsq(M, b, rcond=None)[0]
        out[u] = (cen, float(np.mean(hw)), float(np.mean(hh)), float(np.abs(M @ cen - b).max()))
    return out


def tight_spheroid(P, grow=6.0):
    """The smallest spheroid about the trunk's axis holding points P (n x 3, px) with `grow` px round each:
    [its middle's height, half height, radius] (the shadow's casters sink to its far side, so it must hold the whole
    crown, or what is left out takes the crown's shadow: export_p3d.spruce_look)."""
    rho = np.hypot(P[:, 0], P[:, 2]) + grow
    y = np.concatenate([P[:, 1] - grow, P[:, 1] + grow])
    rho = np.concatenate([rho, rho])
    lo, hi = float(y.min()), float(y.max())
    best = None
    for mid in np.linspace(lo, hi, 61):
        h0 = max(hi - mid, mid - lo) + 0.5
        for half in h0 * np.linspace(1.0, 2.5, 46):
            e = (y - mid) / half
            rad = float(np.max(rho / np.sqrt(np.maximum(1e-6, 1.0 - e * e))))
            if best is None or rad * rad * half < best[0]:
                best = (rad * rad * half, float(mid), float(half), rad)
    return list(best[1:])


def crown_shades(t, tubes):
    """Each corner of the pine's wood with its crown's shade as the mockup has it (render14._crown_shade_px: the crown
    between it and the sun), for a sun SHADE_SUN high at SHADE_AZ azimuths round the tree in its own frame, packed
    whole for the shader (CROWN_SHADE): the corner's own azimuth round the axis in 256ths of a turn (the shader finds
    the tree's turn from it and the corner's place) + 256 x the bits of the azimuths whose sun the crown hides."""
    import export_pr2 as E2, render7 as R, render16 as G
    L0 = R.norm(E2.sun_at(SHADE_SUN))
    el = math.asin(L0[1])
    P = np.array([[c[0] + G.BX, c[1], c[2]] for q in tubes for c in q])
    bits = np.zeros(len(P), np.int64)
    keep = getattr(t, 'L', None)
    for i in range(SHADE_AZ):
        a = math.tau * i / SHADE_AZ
        t.L = np.array([math.cos(el) * math.cos(a), math.sin(el), math.cos(el) * math.sin(a)])
        bits |= t._crown_shade_px(P).astype(np.int64) << i
    t.L = keep
    out, j = [], 0
    for q in tubes:
        qq = []
        for c in q:
            ref = int(round(math.atan2(c[2], c[0]) / math.tau * 256)) & 255
            qq.append(list(c) + [float(ref + 256 * int(bits[j]))]); j += 1
        out.append(qq)
    print(t.key if hasattr(t, 'key') else 'pine', 'wood corners', len(P), 'in the crown\'s shade at the mockup\'s sun share %.2f'
          % float(np.mean([(b >> int(round(math.atan2(L0[2], L0[0]) / math.tau * SHADE_AZ)) % SHADE_AZ) & 1 for b in bits])))
    return out


def pine_look(s, v, frond):
    """The pine's look: every frond of a cap a card from its twig's end, as long as its spoke x PINE_JOB len, lit by
    its umbrella's ball (balls); no dark core; the trunk, limbs, twigs and roots tubes, the trunk's bark relief down to
    pine_pr2.RELIEF_R; the spheroid the tightest holding every tuft."""
    import p3d_spruce as PS
    import render16 as G
    t = pine_build(s, v)
    Lc = frond[11]
    bx = G.BX
    cards = []
    for ctr, up, m in t.mods:
        root, tip = np.array(m['root'], float), np.array(m['tip'], float)
        cards.append(dict(root=np.array([root[0] - bx, root[1], root[2]]), dir=PS.unit(tip - root),
                          sc=float(np.linalg.norm(tip - root)) * PINE_JOB['len'] / Lc, deep=float(m['deep']),
                          umbel=m['umbel']))
    bl = balls(cards, Lc)
    UP = np.array([0.0, 1.0, 0.0])
    out = []
    for c in cards:
        cen, hw, hh, _ = bl[c['umbel']]
        d = c['dir']
        e = np.cross(d, UP); e /= np.linalg.norm(e)
        abc = np.linalg.solve(np.stack([d, e, UP], 1), cen - c['root'])
        o = [int(round(float(x))) for x in abc]
        assert all(-128 <= x <= 127 for x in o), o
        rx2, ry2 = int(round(2 * hw)), int(round(2 * hh))
        assert rx2 <= 255 and ry2 <= 255 and c['sc'] * 64 < 255.5, (rx2, ry2, c['sc'])
        out.append([*c['root'], *d, c['sc'], 1.0 if c['deep'] < 0 else 0.0, rx2, ry2, *o])
    tubes = crown_shades(t, wood(t, t.limbs0, None, relief=True, fit=True, shade=True, **thin(s)))
    pts = []
    for c in cards:
        for u in (0.0, 0.5, 1.0):
            pts.append(c['root'] + c['dir'] * Lc * c['sc'] * u)
    reach = tight_spheroid(np.array(pts))
    miss = max(x[3] for x in bl.values())
    print('pine', s, v, 'umbrellas', len(bl), 'ball middle off by at most %.1f px' % miss, flush=True)
    return dict(size=s, variant=v, cards=out, core=[], tubes=tubes, reach=reach)



# ------------------------------------------------------------------ the broadleaf species and the dead tree (step 4)
BROADLEAF = ('linden', 'birch', 'poplar', 'maple', 'red_maple', 'apple', 'cherry', 'bird_cherry', 'rowan', 'acacia',
             'ceiba', 'mangrove', 'pear', 'plum', 'hevea', 'mahogany')
BARE = ('deadwood',)
EVERGREEN = ('acacia', 'ceiba', 'mangrove', 'hevea', 'mahogany')   # look.yaml's evergreen (the hot zones'): no winter look
TWIG_MIN_R = 0.35           # the dead tree keeps its twigs down to this radius (px): they are all it has to show
TWIG_BIT = 4                # a tube's bit: outlined down to the shader's TWIG_OUTLINE_R (p3d_broadleaf.TWIG_OUTLINE_R)
CORE_GRID = {1: (14, 9)}    # the dark core's quads round a lump (round it, up it): one lump as the oak's, more lumps
CORE_GRID_MANY = (8, 6)     # (the caps apart, each a small ball) fewer each
MAP_N = 64                  # a lump's normal map: MAP_N x MAP_N texels (the shader's MAP_N, which takes the nearest:
                            # the acacia's leaves 98 % within half a step of the mockup's light)
MAP_COLS = 4                # the maps a row under the bark in the codes
MAP_DIST = 16.0             # a clump's distance from its lump's middle in its word: 1/16 px (the map's index x 4096)


def oct_dirs(n):
    """The unit directions of an n x n octahedral map's texels (a row a step in z, a column in x; y up, the lower
    half folded out to the corners)."""
    g = (np.arange(n) + 0.5) / n * 2 - 1
    x, z = np.meshgrid(g, g, indexing='xy')
    y = 1.0 - np.abs(x) - np.abs(z)
    t = np.clip(-y, 0, None)
    x = x + np.where(x >= 0, -t, t); z = z + np.where(z >= 0, -t, t)
    v = np.stack([x, y, z], -1)
    return v / np.linalg.norm(v, axis=-1)[..., None]


def lump_maps(body):
    """Each lump's outward normal by the way from its middle in its own frame (p3d_broadleaf.Lump.coords: its height
    over the middle by ku, under it by kd; a flat lump's clumps all lie within a few degrees of its middle's level in
    the world's, too few texels), taken where that way meets its surface as the mockup takes it at its clumps (Body's
    normals), an octahedral map MAP_N texels square: the normal's x, y, z (the tree's frame) as (n + 1) x 127.5 in red,
    green, blue. The game lights a leaf by its lump's normal where the leaf lies (the mockup's crown_tree: the body's
    normal there), looked up in it; a lump's normal by the way from its middle is the same at every size."""
    U = oct_dirs(MAP_N).reshape(-1, 3)
    out = []
    for l in body.lumps:
        n = l.normals(l.point(U)).reshape(MAP_N, MAP_N, 3)
        img = np.full((MAP_N, MAP_N, 4), 255, np.uint8)
        img[..., :3] = np.clip(np.round((n + 1.0) * 127.5), 0, 255)
        out.append(img)
    return out


def lump_heights(key):
    """A species' crown lumps' heights over their middles and under them, parts of their radii (one for all its lumps:
    the shader takes them a species): the frame its lumps' maps are by."""
    import p3d_broadleaf as B
    ks = {(float(ku), float(kd)) for (R, ku, kd, p, pd, x, y, z) in B.lumps_of(key, None)}
    assert len(ks) == 1, (key, ks)
    return ks.pop()


def with_maps(codes, maps):
    """The codes with the lumps' normal maps under them, MAP_COLS a row: (codes, [x, y, maps a row, count])."""
    cols = min(len(maps), MAP_COLS)
    h, w = codes.shape[:2]
    out = np.zeros((h + -(-len(maps) // cols) * MAP_N, max(w, cols * MAP_N), 4), np.uint8)
    out[:h, :w] = codes
    for k, m in enumerate(maps):
        y, x = h + (k // cols) * MAP_N, (k % cols) * MAP_N
        out[y:y + MAP_N, x:x + MAP_N] = m
    return out, [0, h, cols, len(maps)]


def style_codes(style):
    """A broadleaf style's 8 leaf modules (module123's dots, round, blades; module_maple's maple: p3d_broadleaf's
    leaves) as oak_codes writes the oak's, the roles as the mockup tones them: 0 the outline, 1 the body (a heart pixel
    the body + 4 its inside: module123's H, the brightest), 2 the vein, 3 the maple's outline (module_maple.OUT_EXTRA:
    half a step darker still); + 64 a dot (module123.facing: a dot's side of its clump is where it lies, none near the
    middle)."""
    import render7 as R, module123 as MM, module_maple  # noqa: F401 (installs the maple style)
    S, C = MM.S, MM.C
    mods = MM.modules(style)
    roles = {MM.OUT: 3 if style == 'maple' else 0, MM.BODY: 1, MM.VEIN: 2, MM.HEART: 1 | 4}
    img = np.zeros((S, S * len(mods), 4), np.uint8)
    for m, mod in enumerate(mods):
        lf, role, flip = mod['leaf'], mod['role'], mod['flip']
        dsk = R.DISC[flip]                     # the mockup's disc (p3d_broadleaf.crown_tree)
        cx = cx_of(flip)
        for y in range(S):
            for x in range(S):
                k = lf[y, x]
                a = 128
                px = img[y, m * S + x]
                if k >= 0:
                    ys, xs = np.nonzero(lf == k)
                    dx, dy = xs.mean() - cx, ys.mean() - C[1]
                    px[0] = int(np.clip(round(128 + dx), 0, 255)); px[1] = int(np.clip(round(128 + dy), 0, 255))
                    px[2] = int(round(mod['ang'][k] / math.tau * 256)) % 256
                    a += roles[int(role[y, x])] | (8 if mod['top'][k] else 0) | 16 | (64 if style == 'dots' else 0)
                if dsk[y, x]: a |= 32
                px[3] = a
    return img, [0, 0, S, cx_of(False), C[1], len(mods)]


def broadleaf_leaves(key):
    """The species' leaf style and what the mockup sets by it: the clumps' lift over the body as a part of the oak's
    (tree123.RATIO: the modules' leaves as much smaller), the leaves' light off the oak's rule (p3d_broadleaf.DL)."""
    import p3d_broadleaf as B, tree123 as TT, module_maple  # noqa: F401 (the maple's ratio)
    style = B.leaf_style(key)
    return style, TT.RATIO.get(style, 1.0), B.DL.get(key, 0.0)


def lump_core(body, l, nu, nv, local):
    """A lump's share of the dark core: its surface x 0.92 about its middle (the level is of degree 1 along a ray
    from it), the body's normals; quads wholly inside another lump's core left out (never seen)."""
    others = [o for o in body.lumps if o is not l]
    out = []
    for j in range(nv):
        for i in range(nu):
            q, hid = [], True
            for ii, jj in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)):
                ph = -math.pi / 2 + math.pi * jj / nv; th = math.tau * ii / nu
                u = np.array([math.cos(ph) * math.cos(th), math.sin(ph), math.cos(ph) * math.sin(th)])
                P = l.mid + 0.92 * (l.point(u) - l.mid)
                hid &= any(float(o.level(P)) < 0.92 for o in others)
                q.append([*local(P), *body.normals(P[None, :])[0]])
            if not hid: out.append(q)
    return out


def broadleaf_look(s, v, key, cy0=None):
    """A broadleaf species' look as p3d_broadleaf.crown_tree builds it (the approved mockup, 2026-11-29 02:55 MSK): its
    crown body at the look's size (h = s^(2/3), as the oak's: as wide as the game's picture's crown x h less the
    leaves' reach, its clumps keep their pixel size), set over the generator's tree of the species (its trunk under the
    crown as long as the game's picture's x h: SIZE's cy0), the clumps of its own leaf modules, the dark core (each
    lump x 0.92), the trunk, the limbs and the roots as tubes. cy0: the crown body's lowest point over the ground (px),
    the young tree's (p3d_young.cy0_of), else SIZE's x h."""
    import p3d_ball as PB, p3d_broadleaf as B
    import export_pr1 as E, feet25 as F, render7 as R, species19 as SP, turn24 as TU, render16 as G
    F.install()
    style, ratio, _ = broadleaf_leaves(key)
    h = s ** (2 / 3)
    seed = 1 + 7 * v
    leaf_r = PB.LEAF_R * ratio
    sz = B.SIZE[key]
    width = (sz['width'] - 2 * leaf_r) * h + 2 * leaf_r
    body, mods, _ = B.sized_body(key, seed, width, 11.0 * ratio, leaf_r)
    if cy0 is None:
        cy0 = sz['cy0'] * h
    shape = 'p3d:%s:%d:%.2f' % (key, seed, cy0)
    R.SHAPES[shape] = dict(label='тело', parts=body.parts(R, PB.ZSQ), cy=cy0, cut=0)
    spec = SP.SPEC[key]
    SP.SPEC[key] = (spec[0], shape, 1.0 / h, 1.0 / h) + tuple(spec[4:])
    try:
        t = E.build(key, s, v, lower=False)
    finally:
        SP.SPEC[key] = spec
    bx, cy = G.BX, float(t.cy)
    # the body's frame (y from its lowest point, the axis 2 px right of the trunk's) -> the tree's
    def local(p):
        return np.array([p[0] - bx, p[1] + cy, p[2]])
    # a clump: the way from its lump's middle (the lump it lies on: Body.normals') and its word (that lump's map, the
    # look's variant's set, x 4096 + its distance from the middle in 1/MAP_DIST px)
    cards = []
    for i, (p, n) in enumerate(mods):
        own = int(np.argmin([float(l.level(p[None, :])[0]) for l in body.lumps]))
        d = p - body.lumps[own].mid
        dist = float(np.linalg.norm(d))
        word = (v * len(body.lumps) + own) * 4096 + min(round(dist * MAP_DIST), 4095)
        cards.append([*local(p), *(d / max(dist, 1e-9)), (i * 5 + seed) % 8, word])
    nu, nv = CORE_GRID.get(len(body.lumps), CORE_GRID_MANY)
    core = []
    for l in body.lumps:
        core += lump_core(body, l, nu, nv, local)
    pos0 = TU.maps(0, TU.ZSQ, 1.0, deg=0.0)[0]
    limbs0 = [TU.XLimb(lb, pos0) for lb in TU.snapshot(t)['limbs']]
    def hidden(p, r):     # inside the dark core (a lump x 0.92) by more than its own radius
        q = np.array([p[0] + bx, p[1] - cy, p[2]])
        return any(float(l.level(q)) < 0.92 - (r + 1.0) / l.R for l in body.lumps)
    tubes = wood(t, limbs0, hidden, relief=key in PALE, **thin(s))
    reach = tight_spheroid(np.array([c[:3] for c in cards]), grow=leaf_r + 2.0)
    winter = None if key in EVERGREEN else PS3.bare_winter(key, t, limbs0, hidden, [c[:6] for c in cards], reach, s,
                                                             seed)
    return dict(size=s, variant=v, cards=cards, core=core, tubes=tubes, reach=reach, maps=lump_maps(body),
                winter=winter)


def bare_look(s, v, key):
    """The dead tree as p3d_broadleaf.bare_tree builds it: the generator's tree, its trunk, limbs, twigs and roots as
    tubes as wide as the mockup's (wide_r), the twigs down to TWIG_MIN_R and outlined down to the shader's
    TWIG_OUTLINE_R (TWIG_BIT); its spheroid round all its wood above the ground (the shadow's casters sink in it: no
    wood shades its own tree, as in the mockup)."""
    import export_pr1 as E, feet25 as F, turn24 as TU
    F.install()
    t = E.build(key, s, v)
    pos0 = TU.maps(0, TU.ZSQ, 1.0, deg=0.0)[0]
    limbs0 = [TU.XLimb(lb, pos0) for lb in TU.snapshot(t)['limbs']]
    tubes = wood(t, limbs0, None, min_r=TWIG_MIN_R, flag=TWIG_BIT, wide=True)
    P = np.array([c[:3] for q in tubes for c in q])
    reach = tight_spheroid(P[P[:, 1] > 0], grow=2.0)
    return dict(size=s, variant=v, cards=[], core=[], tubes=tubes, reach=reach,
                winter=PS3.dead_winter(limbs0, s, 1 + 7 * v))

# ------------------------------------------------------------------ the willow (step 4, the last family)
WILLOW = ('willow',)
BUNCH_COLS = 25             # the bunch drawings a row in the codes (40 px each: 1000 px, under TreeVolumes.ATLAS_W)
WILLOW_LIFT = 0.89          # p3d_willow_palms.LIFT_K: a bunch's lift over the bell, a part of the oak's clumps'
CORE_SUB = 1                # the dark mass's columns a sector of the voids' round (each column's bottom its sector's)
CORE_ROWS = 10              # and its rows from a sector's void line up to the bell's top


WILLOW_SMALL = ((14, True), (14, False), (20, False))  # the small bunches (one strand, capped or not: length, cap) of
                            # the willow's sapling (p3d_young_willow_palms.py, pick 2A) and its broken trunk's sprout


def willow_bunches():
    """The bunch drawings the willow's codes hold, in their order: hangmod22's every length x seed, each as drawn and
    mirrored (an odd drawing is mirrored: its anchor's x is w - 1 - the drawn one's), then the small ones (WILLOW_SMALL
    x seed x mirrored: (length, seed, mirrored, cap))."""
    import hangmod22 as HM
    return [(ln, sd, fl) for ln in HM.LENGTHS for sd in HM.SEEDS for fl in (False, True)] \
        + [(ln, sd, fl, cap) for ln, cap in WILLOW_SMALL for sd in HM.SEEDS for fl in (False, True)]


def willow_small(ln, sd, fl, cap):
    """The drawing number of a small bunch (WILLOW_SMALL) in the willow's codes."""
    return willow_bunches().index((ln, sd, fl, cap))


def willow_codes():
    """The willow's bunch drawings (hangmod22.module as willow22 asks for them: kind 'mix', spread 10) as codes, BUNCH_COLS
    a row, each texel what p3d_willow_palms.hang_tones lights it by: red its role (0 nothing, 1 the dark backing, 2 a
    leaf's body (B), 3 its outline or vein (O, V), 4 its heart (H)) + 8 a cap's leaf; green 128 + 64 x a strand leaf's A (its x off
    the anchor / the half width x 0.9: how much the sun's side lights it); blue a strand leaf's place down its strand
    (0 the first, 1 to 0.4 of it, 2 further, 3 the last) or a cap leaf's blade way on the screen (256ths of a turn, y
    down, mirrored with the drawing); alpha 255 where anything is. -> (codes, [x, y, w, h, anchor x, anchor y, count,
    a row])"""
    import hangmod22 as HM, hang22 as HG
    keys = willow_bunches()
    rows = (len(keys) + BUNCH_COLS - 1) // BUNCH_COLS
    out = np.zeros((rows * HM.HH, BUNCH_COLS * HM.HW, 4), np.uint8)
    roles = {'B': 2, 'O': 3, 'V': 3, 'H': 4}
    for j, key in enumerate(keys):
        ln, sd, fl = key[:3]
        if len(key) > 3:        # a small one: one strand under its cap or none
            mod = HM.module(sd, flip=fl, length=ln, kind='mix', nstr=1, spread=5, cap=key[3])
        else:
            mod = HM.module(sd, flip=fl, length=ln, kind='mix', spread=10)
        assert mod['anchor'] == ((HM.HW - 1 - HM.AX) if fl else HM.AX, HM.AY) and 'half_w' not in mod
        ox = mod['anchor'][0]
        c = np.zeros((HM.HH, HM.HW, 4), np.uint8)
        for y, x in zip(*np.nonzero(mod['back'])):
            c[y, x] = (1, 128, 0, 255)
        leaf, role = mod['leaf'], mod['role']
        for y, x in zip(*np.nonzero(leaf >= 0)):
            nm, x0, y0, ax, si, i, n = mod['leaves'][leaf[y, x]]
            r = roles[role[y, x]]
            if si < 0:
                way = HG.B[nm].way if not fl else math.pi - HG.B[nm].way
                c[y, x] = (r + 8, 128, int(round(way / math.tau * 256)) & 255, 255)
            else:
                a = (ax - ox) / 12.0 * 0.9
                assert abs(a) * 64 < 127, a
                c[y, x] = (r, int(round(128 + 64 * a)), 0 if i == 0 else (1 if i < n * 0.4 else (2 if i < n - 1 else 3)),
                           255)
        oy, ox_ = (j // BUNCH_COLS) * HM.HH, (j % BUNCH_COLS) * HM.HW
        out[oy:oy + HM.HH, ox_:ox_ + HM.HW] = c
    return out, [0, 0, HM.HW, HM.HH, HM.AX, HM.AY, len(keys), BUNCH_COLS]


def willow_look(s, v, up=0.0):
    """The willow's look as p3d_willow_palms.willow_3d builds it (the approved mockup, 2026-11-29, pick A): the bell taken
    whole into the true frame at the look's size, its bunches on it (each a card of its drawing at its anchor, its void
    depth: how far its anchor is over its sector's void line, px), the dark mass (the bell x 0.92 down to each sector's
    void line, no bottom: the camera's rays go down and never enter it from under), the trunk, the limbs and the roots
    as tubes in the bell's shade (willow_shades); the spheroid holding every strand as it hangs at any turn of the camera
    (its card laid on the plane facing the camera: a strand of length l comes l / 2 down and l / 2 toward the camera).
    up: the young willow's crown raised this many px on its stem, the trunk stretched under it (willow_3d's `up`,
    p3d_young_willow_palms.willow_up: approved 2026-11-29)."""
    import p3d_willow_palms as WP, hangmod22 as HM
    import feet25 as F
    F.install()
    t, limbs0 = WP.willow_tree(s, v)
    if up:
        import turn24 as TU
        t.cy += up
        ya, yb = float(t.h0), float(limbs0[0].at(1.0)[1])

        def lift_pt(p, ya=ya, yb=yb):
            return p + np.array([0.0, up * min(1.0, max(0.0, (p[1] - ya) / (yb - ya))), 0.0])
        limbs0 = [TU.XLimb(lb, lift_pt) for lb in limbs0]
    pt = t.parts[0]
    cy, bx = float(t.cy), WP.BX
    y_void, joff = WP.void_heights(t)
    nsec = len(joff)
    index = {k: j for j, k in enumerate(willow_bunches())}

    def local(p):
        return np.array([p[0] - bx, p[1] + cy, p[2]])

    def void_at(p):        # the void line's height (the crown's frame) in the sector p is in
        cx, cz = pt.axis(p[1] - pt.y0)
        return y_void + joff[int(WP.sector_of(np.array(math.atan2(p[2] - cz, p[0] - cx)), nsec))]
    cards, pts = [], []
    for p, n, mod in t.mods:
        if mod.get('style') != 'hang': continue
        j = index[(mod['length'], mod['seed'], mod['flip'])]
        cards.append([*local(p), *n, j, float(p[1] - void_at(p))])
        rows = np.nonzero(((mod['leaf'] >= 0) | mod['back']).any(axis=1))[0]
        ln = float(rows.max() - HM.AY) if len(rows) else 0.0
        q = local(p)
        rho = math.hypot(q[0], q[2])
        for k in range(8):
            a = math.tau * k / 8
            pts.append([(rho + HM.HW / 2) * math.cos(a), q[1], (rho + HM.HW / 2) * math.sin(a)])
            pts.append([(rho + ln / 2) * math.cos(a), q[1] - ln / 2, (rho + ln / 2) * math.sin(a)])
        pts.append([q[0], q[1] - ln, q[2]])
    # the dark mass: each column of the bell's round from its sector's void line up to the top, the bell x 0.92
    us = np.linspace(0.0, 1.0, 2001)
    prof = np.array([pt.prof(u) for u in us])

    def point(u, ph, k=0.92):
        r, y = pt.prof(u)
        cx, cz = pt.axis(y)
        w = float(pt.wf(ph, pt.t_of(y)))
        return np.array([cx + k * pt.rx * r * w * math.cos(ph), pt.y0 + y, cz + k * pt.rz * r * w * math.sin(ph)])
    core = []
    ncol = nsec * CORE_SUB
    for c in range(ncol):
        ph0, ph1 = math.tau * c / ncol, math.tau * (c + 1) / ncol
        mid = point(0.5, (ph0 + ph1) / 2)
        yv = void_at(mid) - pt.y0
        u0 = float(np.interp(yv, prof[:, 1], us))
        ur = np.linspace(u0, 1.0, CORE_ROWS + 1)
        for i in range(CORE_ROWS):
            q = []
            for uu, ph in ((ur[i], ph0), (ur[i], ph1), (ur[i + 1], ph1), (ur[i + 1], ph0)):
                q.append([*local(point(uu, ph)), *pt.normal(uu, ph)])
            core.append(q)

    def hidden(p, r):      # inside the dark mass by more than its own radius
        q = np.array([p[0] + bx, p[1] - cy, p[2]])
        return bool(t.inside(q[0], q[1], q[2], k=0.92 - (r + 1.0) / pt.rx)) and q[1] > void_at(q) + r + 1.0
    tubes = willow_shades(t, wood(t, limbs0, hidden, shade=True, **thin(s)))
    P = np.array(pts + [c[:3] for c in cards] + [c[:3] for q in core for c in q])
    reach = tight_spheroid(P, grow=3.0)
    winter = PS3.willow_winter(t, limbs0, hidden, [c[:6] for c in cards], reach, s, 1 + 7 * v)
    print('willow', s, v, 'bunches', len(cards), 'core', len(core), 'tubes', len(tubes), flush=True)
    return dict(size=s, variant=v, cards=cards, core=core, tubes=tubes, reach=reach, winter=winter)


def willow_shades(t, tubes):
    """Each corner of the willow's wood with the bell's shade as the mockup has it (p3d_willow_palms.willow_3d's
    crown_shade: the bell between it and the sun), for a sun SHADE_SUN high at SHADE_AZ azimuths round the tree in its
    own frame, packed as crown_shades packs the pine's."""
    import export_pr2 as E2, render7 as R, p3d_willow_palms as WP
    L0 = R.norm(E2.sun_at(SHADE_SUN))
    el = math.asin(L0[1])
    cy = float(t.cy)
    lo, hi = t.yrange()
    P = np.array([[c[0] + WP.BX, c[1], c[2]] for q in tubes for c in q])
    bits = np.zeros(len(P), np.int64)
    for i in range(SHADE_AZ):
        a = math.tau * i / SHADE_AZ
        L = np.array([math.cos(el) * math.cos(a), math.sin(el), math.cos(el) * math.sin(a)])
        res = np.zeros(len(P), bool)
        for hh in np.arange(cy + lo, cy + hi + 1, 1.5):
            tt = (hh - P[:, 1]) / L[1]
            q = P + L[None, :] * tt[:, None]
            res |= (tt > 0) & t.inside(q[:, 0], np.full(len(P), hh - cy), q[:, 2], lim=0.95)
        bits |= res.astype(np.int64) << i
    out, j = [], 0
    for q in tubes:
        qq = []
        for c in q:
            ref = int(round(math.atan2(c[2], c[0]) / math.tau * 256)) & 255
            qq.append(list(c) + [float(ref + 256 * int(bits[j]))]); j += 1
        out.append(qq)
    return out


# ------------------------------------------------------------------ the palms (step 4, the last family)
PALMS = ('palm', 'fan_palm')
PALM_SEG = 3.0              # a leaf's strip: a quad along its blade about this many px long, at least PALM_SEGS_MIN
PALM_SEGS_MIN = 8           # (palm_s: closer toward its end, the n-th of m at s = 1 - (1 - n / m) ^ PALM_TIP; from 16
PALM_TIP = 1.5              # a frond down to 10, the mockup's light held within half a step on 89 % of the pixels)
PALM_ACROSS = {'fan': (-1.0, 0.0, 1.0), 'feather': (-1.0, -0.5, 0.0, 0.5, 1.0)}   # and its corners across the blade
                            # (v): a frond's arch is steep (palm22.Leaf.arch 0.6), its light falls from its rachis
PALM_MARGIN = {'fan': 0.15, 'feather': 0.25}   # px a leaf's strip is wider each side than its blade: the mockup's
                            # raster counts a pixel a quarter covered by its samples (palm22.Crown.raster), a frond's
                            # at 0.42 of it (palm_leaf), so its leaves come about this much wider than their geometry
PALM_COLS = 32              # the scales' map (palm_scales): one scale round in its columns, two rows of scales along
PALM_ROWS = 16              # (every other row half a scale aside), PALM_ROWS rows a row of scales
PALM_RING = (3.0, 7.0)      # px along the trunk between its rings: under its crown (PALM_RING_TOP px from its top:
PALM_RING_TOP = 24.0        # its crown's shade), below it
PALM_BIT = 16               # a tube's bit: the palm's wood (its scales at any thickness, lit 0 / -1, no halftones;
                            # with TWIG_BIT a spike or a root nub, all of it in the outline's tone off the trunk)
SPIKE_MIN_R = 0.5           # a spike's radius as the shader reads it: its outline reaches down to TWIG_OUTLINE_R
CORE_EVERGREEN = 2          # a core's bit: an evergreen's (the palm's heart), its colours hardly change with the seasons
HEART_ROUND = (8, 6)        # the heart's quads round it and up it


def palm_build(key, s, v):
    """The look's palm as the game's pictures build it (export_pr3.build_palm: seed 11 + 7 v), its depth not squashed
    (p3d_willow_palms.palm_3d: ZS 1), in its own frame (the trunk's foot at the origin, its crown's middle C)."""
    import palmtree22 as PT2, palm22 as P
    PT2.ZS = P.ZS = 1.0
    p = PT2.Palm('feather' if key == 'palm' else 'fan', s, seed=11 + 7 * v)
    p.crown = P.Crown(p.leaves, W=p.W, H=p.H, ox=p.ox, oy=p.oy, C=p.trunk.top(), zs=1.0)
    return p


def palm_s(segs, tip=PALM_TIP):
    """The places along a leaf (s 0..1) its strip's rings are at: closer toward its end, where its width falls."""
    return 1.0 - (1.0 - np.arange(segs + 1) / segs) ** tip


def palm_leaf_quads(lf, C, ss=None, vs=None, margin=None):
    """A palm leaf (palm22.Leaf from the crown's middle C) as a strip of quads along its blade: its corners at (s, v) of
    its surface as palm22.Crown.raster samples it (as finely: the blade's middle line is summed along it), the frond's
    teeth left out (the shader cuts them: palm_teeth), as wide as the mockup's raster covers it (`margin` px more each
    side: PALM_MARGIN, a pixel the leaf covers at the mockup's share or more is drawn), each with the surface's normal
    there (palm22.normals: the upper side) -> quads of 4 corners [x, y, z, nx, ny, nz, s, v] (px, the palm's own
    frame; v +-1 at the widened edges)."""
    import palm22 as P
    ss = palm_s(max(PALM_SEGS_MIN, int(round(lf.L / PALM_SEG)))) if ss is None else ss
    vs = PALM_ACROSS[lf.kind] if vs is None else vs
    margin = PALM_MARGIN[lf.kind] if margin is None else margin
    teeth = lf.teeth
    lf.teeth = 0
    ns = int(lf.L * 2.2 * P.SS) + 8
    nv = int(lf.W * 2 * 2.2 * P.SS) + 8
    C = np.asarray(C, float)
    sf, vf, Q = lf.surface(C, ns, nv)
    N = P.normals(Q)
    lf.teeth = teeth
    Pa, _, n0, _ = lf.axis(C, sf)
    cs = np.array([math.sin(math.radians(lf.phi)), 0.0, math.cos(math.radians(lf.phi))])
    assert not lf.roll and not lf.fold
    w = lf.W * lf.width(sf)
    si = np.round(np.asarray(ss) * (ns - 1)).astype(int)
    vi = np.round((np.asarray(vs) + 1.0) / 2.0 * (nv - 1)).astype(int)

    def corner(i, j):
        v = vf[j]
        x = Pa[i] + v * (w[i] + margin) * cs - lf.arch * v * v * w[i] * n0[i]
        return [*x, *N[i, j], sf[i], v]
    quads = []
    for a in range(len(si) - 1):
        for b in range(len(vi) - 1):
            quads.append([corner(i, j) for i, j in ((si[a], vi[b]), (si[a + 1], vi[b]), (si[a + 1], vi[b + 1]),
                                                     (si[a], vi[b + 1]))])
    return quads


def palm_leaf_words(lf, C):
    """What the shader lights a leaf by, whole numbers exact in a float: its middle's normal (palm22.leaf_base's:
    palm22.normals of its 3 x 3 surface, at its middle) as (n + 1) x 127.5 in three bytes; its azimuth (1024ths of a
    turn) + 1024 x its teeth's two phases (the frond's sides, 64ths: palm22.Leaf.surface's random)."""
    import palm22 as P
    _, _, Q = lf.surface(np.asarray(C, float), 3, 3)
    n = P.normals(Q)[1, 1]
    b = np.clip(np.round((n + 1.0) * 127.5), 0, 255).astype(int)
    nw = int(b[0]) + 256 * int(b[1]) + 65536 * int(b[2])
    ph = np.random.default_rng(lf.seed).uniform(0, 1, 2) if lf.teeth else np.zeros(2)
    pq = np.round(ph * 64).astype(int) % 64
    aw = (int(round(lf.phi / 360.0 * 1024)) % 1024) + 1024 * (int(pq[0]) + 64 * int(pq[1]))
    return float(nw), float(aw)


def palm_scales():
    """The palm's bark: palmtree22.relief's diamond scales (1 the crevice, 2 the body, 3 its lifted upper rim) as a
    map of one scale round (PALM_COLS columns) and two rows of scales along (PALM_ROWS rows each): a tube of the
    palm's wood (PALM_BIT) gives its bark's place as scales round and the map's rows along (palm_trunk)."""
    import palmtree22 as PT2
    U, V = np.meshgrid((np.arange(PALM_COLS) + 0.5) / PALM_COLS, (np.arange(2 * PALM_ROWS) + 0.5) / PALM_ROWS)
    rel, _, _, _ = PT2.relief(U, V)
    out = np.zeros((2 * PALM_ROWS, PALM_COLS, 4), np.uint8)
    out[..., 0] = rel
    out[..., 3] = 255
    return out


def palm_trunk(p, key, tb, end=None, flag=PALM_BIT + 2):
    """The trunk (p3d_willow_palms.palm_tubes' tube) as quads every PALM_RING px along (closer under the crown, where
    its shade falls, and where it bends), its faces round it in the
    tube's own frame (p3d_tubes.Tube: carried along from x, as the mockup reads the bark's angle in), its bark's place
    as the scales round (palmtree22's count of them round this trunk and its phase) and the map's rows along (its rows
    of scales PALM_PV px apart at the approved size, as the mockup's, the smaller trunks' as their own). end: (a point,
    its normal) the plane its last ring is laid on (a stump's cut, palm_stump); flag: its bits (the standing palm's in
    its crown's shade, 2)."""
    import palmtree22 as PT2, p3d_willow_palms as WP
    tr = p.trunk
    n_around = max(4, int(round(2 * math.pi * float(np.mean(tr.radius(np.linspace(0, 1, 50)))) / tr.pu)))
    pv = tr.pv * WP.PALM_PV[key] / PT2.make_trunk(p.kind, 1.0).pv
    arc = tb.v - tb.v[0]
    idx = [0]
    for i in range(1, len(tb.C) - 1):
        if arc[i] - arc[idx[-1]] >= PALM_RING[int(arc[-1] - arc[i] > PALM_RING_TOP)] \
                or float(tb.T[i] @ tb.T[idx[-1]]) < TUBE_BEND:
            idx.append(i)
    idx.append(len(tb.C) - 1)
    sides = sides_of(float(tb.r.max()), 'trunk')
    out = []
    for a in range(len(idx) - 1):
        for j in range(sides):
            q = []
            for i, jj in ((idx[a], j), (idx[a + 1], j), (idx[a + 1], j + 1), (idx[a], j + 1)):
                th = math.tau * jj / sides
                nv = math.cos(th) * tb.E1[i] + math.sin(th) * tb.E2[i]
                P_ = tb.C[i] + tb.r[i] * nv
                if end is not None and i == idx[-1]:
                    # on the cut's plane along the trunk (a lean or a slope would leave the ring off the face)
                    P_ = P_ + tb.T[i] * float((end[0] - P_) @ end[1]) / float(tb.T[i] @ end[1])
                q.append([*P_, *nv, jj / sides * n_around + tr.phase, float(tb.v[i]) / pv * PALM_ROWS, float(tb.r[i]),
                          flag])
            out.append(q)
    return out


def palm_shades(p, quads):
    """Each corner of the palm's trunk with its crown's shade as the mockup has it (palmtree22.ShadowMap of the leaves,
    as far as 14 x k px from the trunk: palm leaves let the light through, only the crown right over the trunk shades
    it), for a sun SHADE_SUN high at SHADE_AZ azimuths round the tree in its own frame, packed as crown_shades packs
    the pine's."""
    import export_pr2 as E2, render7 as R, palmtree22 as PT2
    L0 = R.norm(E2.sun_at(SHADE_SUN))
    el = math.asin(L0[1])
    lp = PT2.leaf_points(p.crown)
    P = np.array([c[:3] for q in quads for c in q])
    bits = np.zeros(len(P), np.int64)
    for i in range(SHADE_AZ):
        a = math.tau * i / SHADE_AZ
        L = np.array([math.cos(el) * math.cos(a), math.sin(el), math.cos(el) * math.sin(a)])
        bits |= PT2.ShadowMap(lp, L).shaded(P, reach=14 * p.k).astype(np.int64) << i
    out, j = [], 0
    for q in quads:
        qq = []
        for c in q:
            ref = int(round(math.atan2(c[2], c[0]) / math.tau * 256)) & 255
            qq.append(list(c) + [float(ref + 256 * int(bits[j]))]); j += 1
        out.append(qq)
    i0 = int(round(math.atan2(L0[2], L0[0]) / math.tau * SHADE_AZ)) % SHADE_AZ
    print('palm wood corners', len(P), 'in the crown\'s shade at the mockup\'s sun share %.2f'
          % float(np.mean((bits >> i0) & 1)), flush=True)
    return out


def ball_quads(c, r, nu=HEART_ROUND[0], nv=HEART_ROUND[1]):
    """A ball of radius r round c as quads, corners [x, y, z, nx, ny, nz]."""
    out = []
    for i in range(nv):
        for j in range(nu):
            q = []
            for ii, jj in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                th, ph = math.pi * ii / nv - math.pi / 2, math.tau * jj / nu
                n = np.array([math.cos(th) * math.cos(ph), math.sin(th), math.cos(th) * math.sin(ph)])
                q.append([*(np.asarray(c, float) + r * n), *n])
            out.append(q)
    return out


def palm_look(s, v, key):
    """The palm's look as p3d_willow_palms.palm_3d builds it (the approved mockup, 2026-11-29): each leaf a strip of
    quads along its blade (palm_leaf_quads) with its words (palm_leaf_words), drawn by the shader by palm22's rules on
    its own (KIND_PALM); the heart a ball in the crown's middle (one flat step, an evergreen's: the flat core); the
    trunk a tube of the scales (palm_trunk) in its crown's shade (palm_shades), its spikes and root nubs thin tubes in
    the outline's tone (PALM_BIT + TWIG_BIT, as wide as the mockup draws them: wide_r)."""
    import p3d_willow_palms as WP
    p = palm_build(key, s, v)
    C = p.crown.C
    cards, pts = [], []
    for li, lf in enumerate(p.crown.leaves):
        nw, aw = palm_leaf_words(lf, C)
        bits = (1 if lf.layer else 0) + (2 if lf.kind == 'fan' else 0)
        for q in palm_leaf_quads(lf, C):
            cards.append([c + [bits, nw, aw] for c in q])
            pts += [c[:3] for c in q]
    kw = WP.palm_draw_kw(p)
    r_h, st_h = kw['heart']
    r_h = max(r_h * 0.8, WP.HEART_K * float(p.trunk.radius(np.array([1.0]))[0]))
    core = ball_quads(C, r_h)
    pts += [c[:3] for q in core for c in q]
    tubes = WP.palm_tubes(p, key)
    wood_q = palm_shades(p, palm_trunk(p, key, tubes[0]))
    for tb in tubes[1:]:
        idx = np.arange(len(tb.C))
        idx = np.unique(np.concatenate([idx[::4], [len(tb.C) - 1]]))
        for q in tube_quads(tb.C[idx], tb.r[idx], sides_of(float(tb.r.max()), 'spike'), flag=PALM_BIT + TWIG_BIT,
                            wide=True):
            wood_q.append([c[:8] + [max(c[8], SPIKE_MIN_R), c[9]] for c in q])
    reach = tight_spheroid(np.array(pts), grow=2.0)
    print(key, s, v, 'leaves', len(p.crown.leaves), 'strips', len(cards), 'heart', round(r_h, 2), 'tone', st_h,
          'wood', len(wood_q), flush=True)
    return dict(size=s, variant=v, cards=cards, core=core, tubes=wood_q, reach=reach, heart=float(st_h))


# ------------------------------------------------------------------ the palms' wood past a standing tree
PALM_SPROUT_OFF = 3.5       # a broken palm's seedling (its sapling's sprout) this far out of the trunk's foot
                            # (p3d_wood.SEEDLING's off)


def palm_cut(tb, y):
    """The palm's trunk tube tb (p3d_willow_palms.palm_tubes' first, a p3d_tubes.Tube; it always rises) up to height y
    over its foot (px): its samples under y and one on it, its frame carried on."""
    import copy
    ys = tb.C[:, 1]
    n = int(np.clip(np.searchsorted(ys, y), 1, len(ys) - 1))
    f = float(np.clip((y - ys[n - 1]) / max(float(ys[n] - ys[n - 1]), 1e-9), 0.0, 1.0))
    out = copy.copy(tb)
    for name in ('C', 'r', 'v', 'T', 'E1'):
        a = np.asarray(getattr(tb, name), float)
        setattr(out, name, np.concatenate([a[:n], (a[n - 1] + (a[n] - a[n - 1]) * f)[None]], 0))
    out.T[-1] /= np.linalg.norm(out.T[-1])
    e = out.E1[-1] - out.T[-1] * float(out.E1[-1] @ out.T[-1])
    out.E1[-1] = e / np.linalg.norm(e)
    out.E2 = np.cross(out.T, out.E1)
    return out


def palm_spike_quads(tb, flag):
    """A spike's or a root nub's quads as palm_look lays them (its outline's tone: PALM_BIT + TWIG_BIT in flag)."""
    idx = np.arange(len(tb.C))
    idx = np.unique(np.concatenate([idx[::4], [len(tb.C) - 1]]))
    return [[c[:8] + [max(c[8], SPIKE_MIN_R), c[9]] for c in q]
            for q in tube_quads(tb.C[idx], tb.r[idx], sides_of(float(tb.r.max()), 'spike'), flag=flag, wide=True)]


def palm_stump(p, key, cut, how='cut', slope=None):
    """The palm's stump as p3d_wood.stump cuts the other trees' (the palm's trunk is no export_p3d.wood tube): its
    trunk (p3d_willow_palms.palm_tubes') up to height `cut` (px over the foot; slope: (rise a px, the way it rises) a
    broken top aslant, the trunk on to the plane's highest point over its rim), its scales as the standing palm's but
    for its crown's shade, the spikes and root nubs wholly under the cut, and the face there (palm fibres: logs23.wood_uv).
    {tubes, face, cut, reach, box}"""
    import p3d_willow_palms as WP, p3d_wood as WD
    tubes = WP.palm_tubes(p, key)
    at = palm_cut(tubes[0], cut)
    c, r_c = at.C[-1].copy(), float(at.r[-1])
    nc = np.array([0.0, 1.0, 0.0]) if slope is None else WD.unit([-slope[0] * slope[1][0], 1.0, -slope[0] * slope[1][1]])
    trunk = palm_cut(tubes[0], cut + (slope[0] * r_c + 1.0 if slope is not None else 0.0))
    quads = palm_trunk(p, key, trunk, end=(c, nc), flag=PALM_BIT)
    for tb in tubes[1:]:
        if float((tb.C[:, 1] + tb.r).max()) < cut:
            quads += palm_spike_quads(tb, PALM_BIT + TWIG_BIT)
    face = WD.face(c, at.T[-1], nc, r_c, int(p.trunk.seed) * 3 + 6, key, how)
    P = np.array([q_[:3] for q in quads for q_ in q])
    return dict(tubes=quads, face=face, cut=cut, reach=[WD.BELOW, 0.1, 0.1],
                box=[float(np.hypot(P[:, 0], P[:, 2]).max()), float(P[:, 1].min()), float(P[:, 1].max())])


def palm_leaf_cards(leaves, C):
    """Palm leaves (palm22.Leaf from C) as the look's cards: each a strip (palm_leaf_quads) with its bits and words."""
    cards = []
    for lf in leaves:
        nw, aw = palm_leaf_words(lf, C)
        bits = (1 if lf.layer else 0) + (2 if lf.kind == 'fan' else 0)
        cards += [[c + [bits, nw, aw] for c in q] for q in palm_leaf_quads(lf, C)]
    return cards


def palm_broken(key):
    """The palm's broken trunk (p3d_wood.broken's for the palm, on the middle look's palm, variant 0): its stump
    (palm_stump) cut at its pictures' height aslant (a stump's: stump23.HS_K x its width), the face torn, splinters up from the high side as thin spikes
    in the outline's tone (the trunk's fibres), and a seedling on the ground beside the foot on the low side, as
    sprout23 puts one: the approved sapling's sprout (p3d_young_willow_palms.palm_sapling_leaves, stage 0).
    {tubes, faces, cards, reach, box}"""
    import broken23 as BR, p3d_wood as WD, stump23 as S, p3d_young_willow_palms as PYW
    p = palm_build(key, SIZES[1], 0)
    B = BR.BROKEN
    rng = random.Random(sum(ord(c) * (i + 1) for i, c in enumerate(key)) * 5 + 1)
    r0 = float(p.trunk.r_foot)
    # as low as the pictures break it: a palm's broken23.Broken takes its stump's height (stump23.Stump._palm)
    hb = max(S.HS_MIN, int(round(S.HS_K * 2 * r0)))
    side = rng.choice((-1, 1))
    sl = rng.uniform(*B['slope'])
    st = palm_stump(p, key, float(hb), how='fresh', slope=(sl, (side, 0.0)))
    tubes, faces = list(st['tubes']), [st['face']]
    c = np.mean([q[:3] for q in st['face']['quad']], axis=0)
    rc = st['face']['r']
    for k in range(B['spikes'] + 3):
        # the fibres: thin and many, the longest on the high side
        uk = side * rc * rng.uniform(0.2, 0.9) if k < 3 else rc * rng.uniform(-0.8, 0.8)
        zk = -math.sqrt(max(0.0, (rc * 0.85) ** 2 - uk * uk)) * rng.uniform(-0.9, 0.9)
        hk = rc * rng.uniform(*B['spike_h']) * (1.0 if k < 3 else 0.5)
        y0 = c[1] + sl * side * uk - 0.5
        base = np.array([c[0] + uk, y0, c[2] + zk])
        tip = base + np.array([rng.uniform(-0.6, 0.6), hk + 0.5, rng.uniform(-0.6, 0.6)])
        n = max(2, int(math.ceil(hk / 2.0)) + 1)
        pts = np.array([base + (tip - base) * i / (n - 1) for i in range(n)])
        tubes += [[c_[:8] + [max(c_[8], SPIKE_MIN_R), c_[9]] for c_ in q]
                  for q in tube_quads(pts, np.linspace(0.45, 0.3, n), 3, flag=PALM_BIT + TWIG_BIT, wide=True)]
    # the seedling: young leaves round a point on the ground beside the foot, on the low side
    a = rng.uniform(-0.8, 0.8)
    out = np.array([-side * math.cos(a), 0.0, math.sin(a)])
    C = out * (r0 + PALM_SPROUT_OFF) + np.array([0.0, 0.6, 0.0])
    leaves = PYW.palm_sapling_leaves(key, 0, 0)
    cards = palm_leaf_cards(leaves, C)
    pts = [q_[:3] for q in cards for q_ in q]
    return dict(tubes=tubes, faces=faces, cards=cards, reach=[WD.BELOW, 0.1, 0.1], box=WD._box(tubes, faces, pts))


def palm_pieces(key):
    """The palm's log and fallen trunk (p3d_wood.pieces: logs23's palm at PIECE_S, its trunk in its scales as
    palm_trunk lays them, its fibres and its leaf stalks' bases spikes in the outline's tone)."""
    import p3d_wood as WD, logs23 as LG, palmtree22 as PT2, p3d_willow_palms as WP
    out = {}
    for kind, cls in (('log', LG.Log), ('fallen', LG.Fallen)):
        pc = cls(key, WD.PIECE_S)
        tr = pc.palm_obj.trunk
        n_around = max(4, int(round(2 * math.pi * float(np.mean(tr.radius(np.linspace(0, 1, 50)))) / tr.pu)))
        pv = tr.pv * WP.PALM_PV[key] / PT2.make_trunk(pc.palm_obj.kind, 1.0).pv
        palm = dict(n=n_around, phase=tr.phase, pv=pv, rows=PALM_ROWS, bit=PALM_BIT, spike=TWIG_BIT,
                    spike_r=SPIKE_MIN_R)
        tubes, faces = WD.piece_tubes(pc.sc, key, flag=32, wide=True, palm=palm)
        out[kind] = dict(tubes=tubes, faces=faces, cards=[], reach=[WD.BELOW, 0.1, 0.1], box=WD._box(tubes, faces))
    return out


# ------------------------------------------------------------------ writing
TEX = 16.0                  # px a world unit
CORNERS = ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0))
FROND_CORNERS = ((-0.08, -1.0), (1.08, -1.0), (1.08, 1.0), (-0.08, 1.0))
KIND_CLUMP, KIND_FROND, KIND_CORE, KIND_FLAT_CORE, KIND_TUBE, KIND_BUNCH, KIND_PALM = 0, 1, 2, 3, 4, 6, 7
CORE_FLAT = 1               # a core's bit: one flat step of the ramp (its custom's first), whatever its normal


def vertices(key, lk, seed, places=None):
    """The look's quads as the game's mesh takes them, 4 corners a quad: position (world units, the clumps' and the
    fronds' at their place: the shader lays the card), normal (a frond's: its direction), uv (a card's corner, a
    tube's bark: around 0..1, along px), custom (kind + 8 x its own bits, then 3 floats of its own, the height over
    the foot in world units last); see tree_volume.gdshader."""
    pos, nrm, uv, cu = [], [], [], []
    rng = random.Random(seed)
    for c in lk['cards']:
        if key in PALMS:
            # a leaf's strip: its corners as they are, its place on the blade (s, v), its bits and words
            for x, y, z, nx, ny, nz, s_, v_, bits, nw, aw in c:
                pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((nx, ny, nz)); uv.append((s_, v_))
                cu.append((KIND_PALM + 8 * bits, nw, aw, y / TEX))
        elif key == 'oak' or key in BROADLEAF:
            x, y, z, nx, ny, nz, m, k = c
            r = rng.random()
            for u in CORNERS:
                pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((nx, ny, nz)); uv.append(u)
                cu.append((KIND_CLUMP + 8 * m, k, r, y / TEX))
        elif key == 'pine' and len(c) == 13:
            # a tuft lit by its umbrella's ball: whole numbers packed into its two (see the docstring)
            x, y, z, dx, dy, dz, sc, deep, rx2, ry2, oa, ob, oc = c
            pk_s = int(round(sc * 64)) + 256 * rx2 + 65536 * ry2
            pk_o = (oa + 128) + 256 * (ob + 128) + 65536 * (oc + 128)
            for u in FROND_CORNERS:
                pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((dx, dy, dz)); uv.append(u)
                cu.append((KIND_FROND + 8 * (4 + 2 * deep), pk_s, pk_o, y / TEX))
        elif key in WILLOW:
            # a bunch: its anchor's place, the bell's normal there, its drawing and its void depth (px)
            x, y, z, nx, ny, nz, j, vd = c
            for u in CORNERS:
                pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((nx, ny, nz)); uv.append(u)
                cu.append((KIND_BUNCH + 8 * j, vd, 0.0, y / TEX))
        else:
            x, y, z, dx, dy, dz, sc, top, deep, a = c
            for u in FROND_CORNERS:
                pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((dx, dy, dz)); uv.append(u)
                cu.append((KIND_FROND + 8 * (top + 2 * deep), sc, a, y / TEX))
    kind = KIND_CORE if key == 'oak' or key in BROADLEAF else KIND_FLAT_CORE
    flat = 0.0
    if key in WILLOW:       # the willow's dark mass: the ramp's step 1 all over (the mockup's)
        kind, flat = KIND_CORE + 8 * CORE_FLAT, 1.0
    if key in PALMS:        # the palm's heart: its flat step (palms22's), an evergreen's
        kind, flat = KIND_CORE + 8 * (CORE_FLAT + CORE_EVERGREEN), lk.get('heart', 0.0)
    for q in lk['core']:
        for x, y, z, nx, ny, nz in q:
            pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((nx, ny, nz)); uv.append((0.0, 0.0))
            cu.append((kind, flat, 0.0, y / TEX))
    for q in lk['tubes']:
        for x, y, z, nx, ny, nz, ar, al, r, fl, *shade in q:
            pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((nx, ny, nz)); uv.append((ar, al))
            cu.append((KIND_TUBE + 8 * fl, r, shade[0] if shade else 0.0, y / TEX))
    # the faces of its cuts (p3d_wood.face), their drawings where with_faces put them (from the bark map's origin)
    for f in lk.get('faces', []):
        ox, oy = places[id(f['codes'])]
        for x, y, z, nx, ny, nz, u, v in f['quad']:
            pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((nx, ny, nz)); uv.append((ox + u, oy + v))
            cu.append((WD_KIND_FACE + 8 * f['bits'], f['r'], 0.0, y / TEX))
    return pos, nrm, uv, cu


WD_KIND_FACE = 5


def with_faces(codes, bark, groups):
    """The species' codes with its faces' drawings (p3d_wood.face_codes) under them, in shelves as wide as the codes:
    (codes, {id of a drawing: its place from the bark map's origin}), a drawing shared by faces given it once."""
    draws = {}
    for g in groups:
        for f in g:
            draws.setdefault(id(f['codes']), f['codes'])
    h0, w0 = codes.shape[:2]
    x = y = row = 0
    at = {}
    for k, d in sorted(draws.items(), key=lambda kv: -kv[1].shape[0]):
        hh, ww = d.shape[:2]
        if x and x + ww > w0:
            x, y, row = 0, y + row, 0
        at[k] = (x, y)
        x += ww
        row = max(row, hh)
    out = np.zeros((h0 + y + row, w0, 4), np.uint8)
    out[:h0] = codes
    places = {}
    for k, (fx, fy) in at.items():
        d = draws[k]
        out[h0 + fy:h0 + fy + d.shape[0], fx:fx + d.shape[1]] = d
        places[k] = (fx - bark[0], h0 + fy - bark[1])
    return out, places


def with_bark(codes, key):
    """The species' drawing codes with its bark map under them (p3d_tubes.bark_wrap, PALE's birch_wrap: the relief 0..4 in
    red, a row a px along a tube, W_TEX columns round it): (codes, [x, y, w, h] of the map)."""
    import p3d_tubes as PT
    if key in PALMS:        # the palm's scales (palm_scales), one scale round and two rows along
        rel = palm_scales()
        h, w = codes.shape[:2]
        out = np.zeros((h + rel.shape[0], max(w, rel.shape[1]), 4), np.uint8)
        out[:h, :w] = codes
        out[h:, :rel.shape[1]] = rel
        return out, [0, h, rel.shape[1], rel.shape[0]]
    rel = (PT.birch_wrap if key in PALE else PT.bark_wrap)(BARK_ROWS, BARK_SEED[key])
    h, w = codes.shape[:2]
    out = np.zeros((h + BARK_ROWS, max(w, PT.W_TEX), 4), np.uint8)
    out[:h, :w] = codes
    out[h:, :PT.W_TEX, 0] = np.clip(rel, 0, 255)
    out[h:, :PT.W_TEX, 3] = 255
    return out, [0, h, PT.W_TEX, BARK_ROWS]


def _arrays(L, ind, pos, nrm, uv, cu):
    for k_, a in (('pos', pos), ('nrm', nrm), ('uv', uv), ('custom', cu)):
        L.append('%s%s: "%s"' % (ind, k_, f32(a)))


def _wood_lines(L, ind, key, lk, places):
    """A stump's or a piece's lines (p3d_wood): its box and spheroid (world units), quads, then its corners: the
    sprout's cards first, its tubes and faces last."""
    import p3d_wood as WD
    cards = lk.get('cards', [])
    if key in WILLOW + PALMS:
        # a sprout of the willow's bunches, a seedling of palm leaves: as their looks' cards
        c = ([], [], [], [])
        w = vertices(key, dict(cards=cards, core=[], tubes=lk['tubes'], faces=lk['faces']), 0, places)
    else:
        c = WD.card_vertices(cards, TEX, CORNERS, FROND_CORNERS)
        w = vertices(key, dict(cards=[], core=[], tubes=lk['tubes'], faces=lk['faces']), 0, places)
    n = len(cards) + len(lk['tubes']) + len(lk['faces'])
    L.append('%sbox: [%s]' % (ind, ', '.join('%.3f' % (x / TEX) for x in lk['box'])))
    L.append('%sreach: [%s]' % (ind, ', '.join('%.3f' % (x / TEX) for x in lk['reach'])))
    L.append('%squads: %d' % (ind, n))
    L.append('%scards: %d' % (ind, len(cards)))
    L.append('%stubes: %d' % (ind, len(lk['tubes']) + len(lk['faces'])))
    _arrays(L, ind, *(a + b for a, b in zip(c, w)))


def write(repo, key, codes, place, looks, name, pieces=None):
    d = where.folder(repo, key)
    L = ['# The %s drawn in 3D (pseudo-3D trees, plan step %d), generated by tools/art/trees/src/export_p3d.py from the'
         % (key, 2 if key in ('oak', 'spruce') else 4),
         '# approved mockup (%s); do not edit by hand. The format is in export_p3d.py.' % name,
         'codes: [%d, %d, "%s"]' % (codes.shape[1], codes.shape[0], b64(codes.astype(np.uint8)))]
    codes, bark = with_bark(codes, key)
    maps = None
    if key in BROADLEAF:
        # each variant's lumps' maps (the same at every size: the largest's), in the order the clumps' words count them
        big = {lk['variant']: lk for lk in sorted(looks, key=lambda lk: lk['size'])}
        codes, maps = with_maps(codes, [m for v in range(VARIANTS) for m in big[v]['maps']])
    # the faces of the cuts (p3d_wood): the looks' (their stumps' tops), the stumps', the pieces'
    pieces = pieces or {}
    groups = [lk.get('faces', []) for lk in looks] + [[lk['stump']['face']] for lk in looks if lk.get('stump')] \
        + [pc['faces'] for pc in pieces.values()]
    codes, places = with_faces(codes, bark, groups)
    L[-1] = 'codes: [%d, %d, "%s"]' % (codes.shape[1], codes.shape[0], b64(codes.astype(np.uint8)))
    if key not in BARE and key not in PALMS:
        L.append('%s: [%s]' % ('modules' if key == 'oak' or key in BROADLEAF else
                               ('bunches' if key in WILLOW else 'frond'),
                               ', '.join('%g' % round(float(x), 4) for x in place)))
    if key in WILLOW:
        L.append('lift: %.4f' % WILLOW_LIFT)
    if key in BROADLEAF:
        # its leaves' style (the species of one style share its modules in the game), its clumps' lift over the body
        # (a part of the oak's) and its leaves' light (steps off the oak's rule)
        style, ratio, dl = broadleaf_leaves(key)
        L += ['style: %s' % style, 'lift: %.4f' % ratio, 'light: %g' % dl]
    L.append('bark: [%s]' % ', '.join('%d' % x for x in bark))
    if maps:
        L.append('maps: [%s, %g, %g]' % (', '.join('%d' % x for x in maps), *(round(k, 4) for k in lump_heights(key))))
    L += looks_block('looks', key, looks, places=places)
    # the stumps (p3d_wood.stump: one a look, in its order) and the pieces lying in the woods (log, fallen, broken)
    if all(lk.get('stump') for lk in looks):
        L.append('stumps:')
        for lk in looks:
            st = lk['stump']
            L.append('  - size: %.2f' % lk['size'])
            L.append('    variant: %d' % lk['variant'])
            L.append('    cut: %.3f' % (st['cut'] / TEX))
            _wood_lines(L, '    ', key, dict(st, faces=[st['face']]), places)
    if pieces:
        L.append('pieces:')
        for kind in ('log', 'fallen', 'broken'):
            if kind in pieces:
                L.append('  %s:' % kind)
                _wood_lines(L, '    ', key, pieces[kind], places)
    with open(os.path.join(d, 'volume.yaml'), 'w') as fh:
        fh.write('\n'.join(L) + '\n')
    look = os.path.join(d, 'look.yaml')
    text = open(look).read()
    if '\nvolume:' not in text:
        with open(look, 'a') as fh:
            fh.write('# Drawn in 3D (tools/art/trees/src/export_p3d.py): what volume.yaml holds.\n'
                     'volume: volume.yaml\n')
    for lk in looks:
        w = lk.get('winter') or dict(balls=[], tubes=[])
        print(key, lk['size'], lk['variant'], 'cards', len(lk['cards']), 'core', len(lk['core']), 'tubes', len(lk['tubes']),
              'reach', [round(float(x), 1) for x in lk['reach']], 'winter balls', len(w['balls']), 'tubes',
              len(w['tubes']), flush=True)


def look_seed(i, lk, name):
    """The seed of the corners' own randoms of the `i`th look of list `name`: a grown look's by its size and variant as
    when a size had 2 variants (their looks unchanged by the ones added since), the added variants' after them."""
    if name != 'looks' or lk['size'] not in SIZES:
        return i
    si, v = SIZES.index(lk['size']), int(lk['variant'])
    return si * 2 + v if v < 2 else 2 * len(SIZES) + si * (VARIANTS - 2) + v - 2


def looks_block(name, key, looks, seed0=0, places=None):
    """The lines of volume.yaml's list `name` of these looks (places: where with_faces put the cuts' drawings)."""
    L = ['%s:' % name]
    for i, lk in enumerate(looks):
        pos, nrm, uv, cu = vertices(key, lk, 1000 * (look_seed(i, lk, name) + seed0) + 7, places)
        n = len(lk['cards']) + len(lk['core']) + len(lk['tubes']) + len(lk.get('faces', []))
        L.append('  - size: %.2f' % lk['size'])
        L.append('    variant: %d' % lk['variant'])
        if 'stage' in lk:
            L.append('    stage: %d' % lk['stage'])
        L.append('    reach: [%s]' % ', '.join('%.3f' % (x / TEX) for x in lk['reach']))
        L.append('    quads: %d' % n)
        L.append('    cards: %d' % len(lk['cards']))
        L.append('    tubes: %d' % (len(lk['tubes']) + len(lk.get('faces', []))))
        _arrays(L, '    ', pos, nrm, uv, cu)
        w = lk.get('winter')
        if w and (w['balls'] or w['tubes']):
            # what a tree going bare (or dead) adds while its leaves are going or gone (p3d_seasons.py): its balls of
            # snow first, then its wood
            pos, nrm, uv, cu = PS3.vertices(w, TEX, (KIND_CLUMP, KIND_TUBE))
            L.append('    winter_quads: %d' % (len(w['balls']) + len(w['tubes'])))
            L.append('    winter_cards: %d' % len(w['balls']))
            _arrays(L, '    winter_', pos, nrm, uv, cu)
    return L


def write_young(repo, key, looks):
    """The young looks put into the species' volume.yaml as it is: its block `young` replaced where it is, or added."""
    path = os.path.join(where.folder(repo, key), 'volume.yaml')
    lines = open(path).read().split('\n')
    if lines and lines[-1] == '':
        lines.pop()
    block = looks_block('young', key, looks, 100)
    if 'young:' in lines:
        a = lines.index('young:')
        b = a + 1
        while b < len(lines) and lines[b].startswith(' '):
            b += 1
        lines = lines[:a] + block + lines[b:]
    else:
        lines += block
    with open(path, 'w') as fh:
        fh.write('\n'.join(lines) + '\n')
    for lk in looks:
        print(key, 'young', lk['variant'], 'cards', len(lk['cards']), 'core', len(lk['core']), 'tubes',
              len(lk['tubes']), 'reach', [round(float(x), 1) for x in lk['reach']], flush=True)


# ------------------------------------------------------------------ the saplings (step 5)
SAPLING_STAGES = 2          # a sapling's stages (Plants: its frames), the sprout and the shoot (p3d_sapling.STAGES)
LEAF_ROW = 4                # a leaf row of the codes: this many sapling leaves of the style, then their mirrors
LEAF_BIT = 256              # a sapling leaf's clump: LEAF_BIT x (1 + its row) + its place in the row (+ LEAF_ROW mirrored),
                            # past every flag a clump takes (a sprout's 8, a ball of snow's 16, a cushion's 32 and 64);
                            # its module 8 + 8 x the row + the place (tree_volume.gdshader)


def leaf_rows(style):
    """A style's sapling leaves (p3d_sapling.game_leaves) as rows of codes to go under its 8 modules: each leaf alone in a
    module of its own, its middle (the mean of its pixels) on the module's middle, LEAF_ROW a row and their mirrors
    after them (as the modules' 4 layouts and their mirrors); its texels its module's (oak_codes, style_codes: the
    leaf's middle off its module's, its angle, its roles), the dark disc left out; a mirror's middle and angle
    mirrored, as p3d_sapling lights a mirrored leaf. (rows x S, 8 S, 4) uint8."""
    import p3d_sapling as SAP, module5 as M
    S, C = M.S, M.C
    codes = oak_codes()[0] if style == '122' else style_codes(style)[0]
    pool = SAP.game_leaves(style)
    n = (len(pool) + LEAF_ROW - 1) // LEAF_ROW
    out = np.zeros((n * S, 2 * LEAF_ROW * S, 4), np.uint8)
    cx = cx_of(False)
    for j, d in enumerate(pool):
        r, k = divmod(j, LEAF_ROW)
        # Moved whole by one shift (each pixel rounded alone, a middle on a half pixel folds pairs of them together).
        X = np.clip(cx + d['xs'] - int(math.floor(d['c'][0] + 0.5)), 0, S - 1)
        Y = np.clip(C[1] + d['ys'] - int(math.floor(d['c'][1] + 0.5)), 0, S - 1)
        px = codes[d['ys'], d['mi'] * S + d['xs']].copy()
        px[:, 3] &= ~np.uint8(32)
        out[r * S + Y, k * S + X] = px
        mir = px.copy()
        mir[:, 0] = (256 - mir[:, 0].astype(int)) % 256
        mir[:, 2] = (128 - mir[:, 2].astype(int)) % 256
        out[r * S + Y, (k + LEAF_ROW) * S + S - 1 - X] = mir
    return out


def sapling_look(key, stage, v, place):
    """A sapling of the species (Plants kind sapling: the sprout, stage 0, the shoot, 1) as p3d_sapling's approved mockup
    lays it (the user's «ок», 2026-11-29 14:39 MSK): its stem and twigs as tubes (kept down to YOUNG_MIN_R, as wide as
    the mockup draws them); a broadleaf's leaves one by one, each a clump card of one leaf module (leaf_rows: the module
    8 + 8 x its row + its place in the row, + 4 mirrored at turn 0; its bits LEAF_BIT x (1 + the row) + the place) at
    its middle, its normal the small body's round the
    leaves (the oak's rule lights it, no curvature), its way (x, z in the tree's frame: the shader mirrors the drawing
    where the way turns to the other side of the screen) packed in place of the curvature; a conifer's fronds (the
    leader, the whorls' with the light's slope, a pine cap's lit as its ball) scaled as the mockup draws them."""
    import p3d_sapling as SAP
    if key in WILLOW:
        return willow_sapling_look(stage, v)
    if key in PALMS:
        return palm_sapling_look(key, stage, v)
    out = []
    reach = []
    if key == 'oak' or key in BROADLEAF:
        parts = SAP.broadleaf_parts(key, stage, v)
        cb, rad = parts['middle'], parts['radii']
        for p, u, j, flip0 in parts['leaves']:
            n = SAP.unit((p - cb) / rad ** 2)
            r, k = divmod(j, LEAF_ROW)
            m = LEAF_BIT * (1 + r) + k + (LEAF_ROW if flip0 else 0)
            way = int(round((u[0] + 1.0) * 127.5)) + 256 * int(round((u[2] + 1.0) * 127.5))
            out.append([*p, *n, m, float(way)])
            reach.append(p)
    else:
        SAP.conifer_species(key)
        parts = SAP.conifer_parts(key, stage, v)
        Lm = parts['Lc']
        UP = np.array([0.0, 1.0, 0.0])
        for root, way, ln, top, hy, cap in parts['fronds']:
            sc = ln / Lm
            if cap is not None:
                e = np.cross(way, UP); e /= np.linalg.norm(e)
                o = [int(round(float(x))) for x in np.linalg.solve(np.stack([way, e, UP], 1), cap[0] - root)]
                r2 = int(round(2 * cap[1]))
                out.append([*root, *way, sc, 0.0, r2, r2, *o])
            else:
                a = math.radians(min(85.0, 45.0 + 25.0 * hy))
                out.append([*root, *way, sc, 1.0 if top else 0.0, 0.0, a])
            for q in (0.0, 0.5, 1.0):
                reach.append(root + way * ln * q)
    tubes = sapling_tubes(parts['tubes'], reach)
    return dict(size=0.0, stage=stage, variant=v, cards=out, core=[], tubes=tubes,
                reach=tight_spheroid(np.array(reach), 4.0))


def sapling_tubes(tbs, reach):
    """A sapling's stem and twigs (p3d_tubes.Tube) as tubes, kept down to YOUNG_MIN_R, as wide as the mockup draws them;
    their rings' middles added to reach."""
    tubes = []
    for k, tb in enumerate(tbs):
        idx = rings(tb.C, tb.r, *RING_STEP['limb'])
        idx = idx[tb.r[idx] >= YOUNG_MIN_R]
        if len(idx) < 2: continue
        along0 = float(tb.v[idx[0]]) + random.Random(int(tb.seed) * 7919 + k).randrange(BARK_ROWS)
        tubes += tube_quads(tb.C[idx], tb.r[idx], sides_of(float(tb.r[idx].max()), 'limb'), along0=along0, wide=True)
        reach += list(tb.C[idx])
    return tubes


SAPLING_VOID = 99.0         # a willow sapling's bunch keeps its dark backing all down (no void line: its mockup draws it)


def willow_sapling_look(stage, v):
    """The willow's sapling as its approved mockup lays it (p3d_young_willow_palms.willow_parts, plan A: the user's pick
    2А, 2026-11-29): its stem and twig arches as tubes (sapling_tubes), each bunch a card of its small drawing
    (WILLOW_SMALL: one strand, the top one capped) at its anchor, its normal the way out from the sapling's middle (the
    mockup lights it by that), its backing all down (SAPLING_VOID)."""
    import p3d_young_willow_palms as PYW
    parts = PYW.willow_parts(stage, v)
    cards, reach = [], []
    for p, n, mod, cap in parts['bunches']:
        cards.append([*p, *n, willow_small(mod['length'], mod['seed'], mod['flip'], cap), SAPLING_VOID])
        reach += [p, p - np.array([0.0, float(mod['length']), 0.0])]
    tubes = sapling_tubes(parts['tubes'], reach)
    return dict(size=0.0, stage=stage, variant=v, cards=cards, core=[], tubes=tubes,
                reach=tight_spheroid(np.array(reach), 4.0))


def palm_sapling_look(key, stage, v):
    """A palm's sapling as its approved mockup lays it (p3d_young_willow_palms.palm_sapling_leaves): its young leaves
    from the ground, each a strip as a grown palm's (palm_leaf_cards), no wood."""
    import p3d_young_willow_palms as PYW, palmtree22 as PT2, palm22 as P
    PT2.ZS = P.ZS = 1.0
    cards = palm_leaf_cards(PYW.palm_sapling_leaves(key, stage, v), np.array([0.0, 1.0, 0.0]))
    pts = [c_[:3] for q in cards for c_ in q]
    return dict(size=0.0, stage=stage, variant=v, cards=cards, core=[], tubes=[], heart=0.0,
                reach=tight_spheroid(np.array(pts), 4.0))


def with_leaf_rows(codes, place, rows):
    """The style's codes (its 8 leaf modules a row) with the sapling leaf rows under them, before the bark, the lumps'
    maps and the cuts' faces go under all (write): `modules` (place[5]) counting the rows' modules."""
    S = int(place[2])
    out = np.zeros((codes.shape[0] + rows.shape[0], max(codes.shape[1], rows.shape[1]), 4), np.uint8)
    out[:codes.shape[0], :codes.shape[1]] = codes
    out[codes.shape[0]:, :rows.shape[1]] = rows
    return out, list(place[:5]) + [8 + 8 * (rows.shape[0] // S)]


def write_sapling(repo, key, looks):
    """The saplings' looks put into the species' volume.yaml as it is (its block `sapling` replaced or added: stage 0's
    variants, then stage 1's). A broadleaf's leaf rows are in its codes from the whole export (codes_of)."""
    path = os.path.join(where.folder(repo, key), 'volume.yaml')
    lines = open(path).read().split('\n')
    if lines and lines[-1] == '':
        lines.pop()
    if 'sapling:' in lines:
        a = lines.index('sapling:')
        b = a + 1
        while b < len(lines) and lines[b].startswith(' '):
            b += 1
        lines = lines[:a] + lines[b:]
    lines += looks_block('sapling', key, looks, 200)
    with open(path, 'w') as fh:
        fh.write('\n'.join(lines) + '\n')
    for lk in looks:
        print(key, 'sapling', lk['stage'], lk['variant'], 'cards', len(lk['cards']), 'tubes', len(lk['tubes']),
              'reach', [round(float(x), 1) for x in lk['reach']], flush=True)


NAMES = {'oak': 'p3d_ball.py, job %s' % OAK_JOB, 'spruce': 'p3d_spruce.py, job %s' % SPRUCE_JOB,
         'fir': 'p3d_conifers.py, jobs fir_NN', 'larch': 'p3d_conifers.py, jobs larch_NN',
         'pine': 'p3d_conifers.py, jobs pineC_NN'}
NAMES.update({k: 'p3d_broadleaf.py, jobs %s_NN' % k for k in BROADLEAF + BARE})
NAMES['willow'] = 'p3d_willow_palms.py, jobs willow_NN'
NAMES.update({k: 'p3d_willow_palms.py, jobs %s_NN' % k for k in PALMS})


def codes_of(key):
    if key == 'oak' or key in BROADLEAF:
        codes, place = oak_codes() if key == 'oak' else style_codes(broadleaf_leaves(key)[0])
        return with_leaf_rows(codes, place, leaf_rows('122' if key == 'oak' else broadleaf_leaves(key)[0]))
    if key in BARE or key in PALMS:
        return np.zeros((0, 0, 4), np.uint8), []
    if key in WILLOW:
        return willow_codes()
    return pine_codes() if key == 'pine' else spruce_codes(key)


def look_of(a):
    key, s, v, place = a[:4]
    young = len(a) > 4 and a[4]
    tops = a[5] if len(a) > 5 else []
    if key == 'oak':
        lk = oak_look(s, v, YOUNG_CY0 if young else None)
    elif key in BROADLEAF:
        import p3d_young as PY
        lk = broadleaf_look(s, v, key, PY.cy0_of(key, YOUNG_CY0, s) if young else None)
    elif key in BARE:
        lk = bare_look(s, v, key)
    elif key in WILLOW:
        import p3d_young_willow_palms as PYW
        lk = willow_look(s, v, PYW.willow_up(s) if young else 0.0)
    elif key in PALMS:
        lk = palm_look(s, v, key)
    else:
        lk = pine_look(s, v, place) if key == 'pine' else spruce_look(s, v, place, key)
    # its stump cut where look.yaml's stump of its size stands (p3d_wood), the cut under it (the stump's top while it
    # falls), and on the middle look the broken trunk lying in the woods
    import p3d_wood as WD
    if tops:
        st = palm_stump(palm_build(key, s, v), key, tops[SIZES.index(s)]) if key in PALMS \
            else WD.stump(key, tops[SIZES.index(s)])
        lk['stump'] = st
        lk['faces'] = [dict(st['face'], bits=WD.CUT_BIT)]
        if s == SIZES[1] and v == 0:
            lk['broken'] = palm_broken(key) if key in PALMS else \
                WD.broken(key, None if key in BARE else ('clumps' if key == 'oak' or key in BROADLEAF
                                                         else ('bunches' if key in WILLOW else 'fronds')))
    return lk


def tops_of(repo, key):
    """The heights its stumps' cuts stand at (look.yaml `stumps`' top, px; one a size: its stumps are one a look,
    tools/tree_fit.gd's, a size's variants cut alike), [] for none."""
    import re
    text = open(os.path.join(where.folder(repo, key), 'look.yaml')).read()
    m = re.search(r'\nstumps:\n((?:  .*\n)*)', text)
    tops = [float(x) for x in re.findall(r'top: ([0-9.]+)', m.group(1))] if m else []
    if tops and len(tops) % len(SIZES) == 0:
        tops = tops[::len(tops) // len(SIZES)]
    return tops if len(tops) == len(SIZES) else []


def pieces_of(key):
    import p3d_wood as WD
    return palm_pieces(key) if key in PALMS else WD.pieces(key)


def main():
    from multiprocessing import Pool
    repo = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..', '..'))
    args = [a for a in sys.argv[2:] if not a.startswith('--')]
    only_young = '--young' in sys.argv
    keys = args[0].split(',') if args else list(KEYS)
    if '--sapling' in sys.argv:
        for key in keys:
            if key in BARE:     # no sapling of the dead tree
                continue
            with Pool(min(4, os.cpu_count() or 1), maxtasksperchild=1) as pool:
                looks = pool.starmap(sapling_look, [(key, st, v, None) for st in range(SAPLING_STAGES)
                                                    for v in range(YOUNG_VARIANTS)], chunksize=1)
            write_sapling(repo, key, looks)
        return
    for key in keys:
        # a fresh process for the drawing and for each look: the generator's modules keep state (conifer21.CSPEC,
        # its patched methods, R.SHAPES), and a species must not inherit another's
        # the dead tree grows from no sapling
        grows = key not in BARE
        tops = [] if only_young else tops_of(repo, key)
        with Pool(min(4, os.cpu_count() or 1), maxtasksperchild=1) as pool:
            codes, place = pool.apply(codes_of, (key,))
            todo = [] if only_young else [(key, s, v, place, False, tops) for s in SIZES for v in range(VARIANTS)]
            todo += [(key, YOUNG_PALM if key in PALMS else YOUNG, v, place, True) for v in range(YOUNG_VARIANTS)] \
                if grows else []
            got = pool.map(look_of, todo, chunksize=1)
            pieces = pool.apply(pieces_of, (key,)) if tops else {}
        nyoung = YOUNG_VARIANTS if grows else 0
        looks, young = got[:len(got) - nyoung], got[len(got) - nyoung:]
        for lk in looks:
            if lk.get('broken'):
                pieces['broken'] = lk.pop('broken')
        if not only_young:
            write(repo, key, codes, place, looks, NAMES[key], pieces)
        if young:
            write_young(repo, key, young)


if __name__ == '__main__':
    main()
