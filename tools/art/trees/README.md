# The trees: the approved drawing as a program

The program the trees were redrawn with (rounds 3 to 25 of the redraw begun in the thread «Перерисовать деревья по
референсам», 2026-11) and the export that lays its approved drawing out in 3D for the game:
`content/plants/<species>/tree/volume.yaml` (below; a tree that lives in another's bundle has its folder there,
`tree_<species>/`: `src/where.py` finds it). Each round of the redraw added modules on top of the earlier
ones; `src/` holds the latest version of every module the export reaches (moved here from the library 2026-11-27),
`ref/` the user's references and the data cut from them. The review sheets of each round stay in the library
(`cloeverden-builds/trees-redraw/`, its HANDOFF.md has the user's picks round by round). The labels in Russian in the
modules are the captions of the review sheets the user read.

Needs numpy, Pillow and scipy (`pip install numpy pillow scipy`). Once, from the repository's root:

```
python3 tools/art/trees/setup.py     # ref/c_n.png, l_n.png, k_n.png from the GIFs, ref/bark/pine_bark.png from the game
```

The trees were first drawn in the game as pictures from 8 sides (`frames.png`, `bare.png`, the snow, the stumps'
and the pieces' pictures), which the exports `export_pr1.py` … `export_pr5.py`, `export_pieces.py` and their packs
made. The pictures, their packs and their own exports were removed once every species was drawn in 3D (step 6 of the
pseudo-3D trees, 2026-11-30); `export_pr1.py`, `export_pr2.py` and `export_pr3.py` stay for the trees they build
(`build`: the trunk, the limbs, the feet and the bark of each species, which the 3D export and its mockups start
from). What the server grows a tree by is in each `look.yaml`: its looks' crown cells, their trunks' cells of log and
rings, the stumps' cuts and rings, the pieces' axes and a broken trunk's rings, fitted to the looks in 3D by
`tools/tree_fit.gd` (run it after `export_p3d.py`, below), and its colours; the cells of log and the stumps' `top`
were measured on the pictures by those packs and are kept (`tree_fit.gd` lowers a trunk its crown would not reach
over).

## The trees as they are now (`grow.py`, `grow_bush.py`)

Every tree, palm and bush was grown anew, none of its earlier parts kept (the user's ask of 2026-12-28, thread «Сделать
деревья реалистичнее»; sheets 13 to 33 in the library's `cloeverden-builds/trees/realism/`). `src/grow.py` grows a
species' trunk, boughs and twigs by its own habit (`HABIT` and a rule each: `oak`, `birch`, `broad`, `conifer`,
`spruce`, `pine`, `palm`, `dead`), hangs a spray of leaves on a real twig's end (`LEAF`, `STYLE`, `spray`), draws its
bark (`src/bark_maps.py`: each species' map drawn three times side by side, 64, 32 and 16 cells round, a cell a screen
pixel, since a map read at another width loses its thin cracks by chance; 4 is a plate's lit edge), and writes the whole `volume.yaml`: the 3 sizes x 2 variants, their winters, the stumps, the pieces of wood, the
young tree (`young`: the smallest tree's rule at the young one's size) and the sapling (`sapling`: lone leaves,
`lone_leaf`, on `p3d_sapling.STAGES`' stems). `src/grow_bush.py` does the bushes (all but the banana). How big each
stands is `ref/sizes.json`, measured on the trees they took the place of, so the trunks' cells of log and the stumps'
cuts still hold. The colours are data: the ramps of `look.yaml` (a tree) and of the bush's own `volume.yaml`.

`src/grow_sizes.py` adds the sizes picked on 2027-01-01 to what `grow.py` wrote (idempotent, the rest of the file left
as it is): the sapling's stages 2 and 3 (small trees by the young one's rule) and the great tree, size 1.50, with its
stump: the thick variant 0's own growth set 1.45 times as large with as many more sprays, cones by their own rule. Of the
oak and the birch, which `fill_shell` does not fill, `ended` takes off what hangs apart and ends every bough in leaves.
`tree_fit.gd` is run twice for a new great stump: the first pass rounds its cut.

What the user holds them to: no black in a crown, on a bough or a trunk (`SHADE_FLOOR` of `tree_volume.gdshader`), yet the
shades keep their contrast and go to a dark hue of the tree's own leaves, not to blue and not to pale; the maple's leaves small;
the pine's crown calm (cushions of needles, no lone strokes); no twig with a bright line of its own.

A change of the wood alone must leave the crowns as they are: the crown takes its chances from the same `rng` after the
roots, so `roots` first uses up what `former_roots` did, and `git diff` of `look.yaml` stays empty after `tree_fit.gd`
(else the species needs a new `since`, and old worlds grow its trees again).

From the repository's root, after a change of either program (a few seconds a species, `xargs -P 4` over the keys; the
first once `setup.py` has run):

```
(cd tools/art/trees/src && python3 grow.py ../../../.. oak,birch,...)   # the keys: export_p3d.KEYS
(cd tools/art/trees/src && python3 grow_sizes.py ../../../.. oak,birch,...)   # always after grow.py
(cd tools/art/trees/src && python3 grow_bush.py ../../../.. [raspberry,...])   # all bushes by default
python3 tools/art/trees/src/export_shade.py [key,...]
python3 tools/art/trees/src/order_crowns.py [key,...]
python3 tools/art/trees/src/crown_shade.py [key,...]
godot --headless --path . --script res://tools/tree_fit.gd -- oak,... [--since N]
python3 tools/art/trees/book_pictures.py [species ...]
```

What follows is the former trees' program. `grow.py` still takes from it what draws a tube, a stump, a log, a fallen and
a broken trunk, a conifer's and a palm's sapling (`export_p3d.py`, `p3d_wood.py`, `p3d_seasons.py`), so it stays; do not run
`export_p3d.py` or `export_bush.py` themselves: they would write the former trees back.

## The former trees in 3D (the pseudo-3D trees)

`src/p3d_ball.py` (the oak's crown: one bumpy body, its leaf clumps, the dark core), `src/p3d_spruce.py` (the spruce:
one frond drawing laid along every branch of the tiers), `src/p3d_tubes.py` (the trunk, the limbs and the roots as
tubes with the bark round them; the birch's pale bark with dark dashes of its own, `birch_wrap`, `PALE` of `export_p3d.py`), `src/p3d_conifers.py` (the fir and the larch in tiers as the spruce, the pine with
tufts of the same frond at its twigs' ends, variant Б «пышнее») and `src/p3d_broadleaf.py` (the broadleaf species from
the linden to the mangrove: the oak's rule on each one's own crown body with its leaf style's clumps; the dead tree's
wood alone, its twigs outlined) are the mockups the user approved in the threads «Сделать деревья псевдотрёхмерными»,
«Нарисовать стволы деревьев трубами», «Сделать объёмными хвойные деревья» and «Сделать объёмными лиственные деревья»
(2026-11-28 and 29; their review sheets and GIFs in the library's `cloeverden-builds/trees/pseudo-3d/`,
`pseudo-3d-conifers/` and `pseudo-3d-broadleaf/`; what the trees hold to now: `plan/design/trees-requirements.md`). Step 5's
mockups (thread «Сделать объёмными молодые деревья и кусты», 2026-11-29, sheets in `cloeverden-builds/trees/pseudo-3d-young/`):
`src/p3d_young.py` (a young tree: its species' recipe, smaller), `src/p3d_sapling.py` (the sprout and the shoot: the
species' own leaves one by one, a conifer's whorls of short fronds) and `src/p3d_bush.py` (a bush as a small tree: a
body of lumps with clumps of a tree's leaves and its berries on them, the bare twigs in winter dark lines lit on their
edge toward the sun, the juniper with short fronds; approved, the user's answer 2А); `src/export_bush.py` writes the
bushes' looks from it (`content/plants/<bush>/bush/volume.yaml`, named by the bush's `volume` in its `bushes.yaml`:
the clumps' drawings, their berried copies, the lumps' maps, the bush's ramp; its docstring has the format; run
`python3 export_bush.py <repo>` from `src/`, a minute a leafy bush). `src/export_p3d.py` builds each
look of a species from them at its size and writes what the game draws it from in 3D
(`content/plants/<key>/tree/volume.yaml` and a `volume:` line in its `look.yaml`; the format is in its docstring,
`src/client/world/tree_volumes.gd` and `shaders/tree_volume.gdshader` read it). It differs from the mockups where the
user asked in the game: a cone's tiers (the spruce's, the fir's, the larch's) lie evenly (`_even_tiers`, 2026-11-28;
the mockup's widened 2nd and 3rd tiers over a narrow 4th read as a missing tier). What the mockups decide per pixel
the export lays out for the shader: the stretch of a cone's trunk inside the dark core is left out (no margin, or its
thin top peeps between the top tiers), and a pine's wood carries which suns its own crown hides from it
(`crown_shades`). Their stumps and pieces of wood (thread «Сделать объёмными пни и рубку», 2026-11-29, sheets in
`cloeverden-builds/trees/pseudo-3d-felling/`) are `src/p3d_wood.py`: a stump is the look's own tubes cut at
`look.yaml`'s stump top with a face over the cut (`stump`, `face_codes`: stump23's rings and rim), a log and a broken
trunk cut from the middle look, the fallen trunk `logs23.Fallen`'s lying tree in 3D (its limbs laid on the ground:
`up_max`, `limb_min`, limbs that go back along the trunk dropped, `along_min`, `part_min`, the broadleaf's main limbs
turned toward the trunk's top, `fold_max`; the options are off for the pictures). The palms' are cut from their own
trunk in `export_p3d.py` (`palm_stump`, `palm_pieces`, `palm_broken`: the scales of the standing palm, the fibres
thin spikes, a broken trunk's seedling of young leaves); the willow's broken trunk sprouts small bunches of its own
(`WILLOW_SMALL`, also its sapling's). The young willow and palms and their saplings have their own mockup,
`src/p3d_young_willow_palms.py` (approved 2026-11-29, sheets in `cloeverden-builds/trees/pseudo-3d-young-willow-palms/`:
the willow's crown raised on its stem, the palms at 0.25 of the grown, 1А; the willow's sapling capped one-strand
bunches on its twigs' arches, 2А); `export_p3d.py` lays them in the game from its own parts (`willow_up`,
`willow_sapling_look`, `palm_sapling_look`).
The winter of a look of a species going bare comes from `src/p3d_seasons.py`
(thread «Сезоны объёмных деревьев», approved 2026-11-29, sheets in `cloeverden-builds/trees/pseudo-3d-seasons/`): the
approved winter pictures' rules (`bare23.py`, `winter23.py`) laid in 3D, the wood the crown hid, the twigs grown
toward the look's clumps as many as the picture's (ribbons facing the camera), the willow's hanging twigs, the larch's
drooping branches (the snow on them is the shader's, `twig_snow`); `export_p3d.py` writes them into each look's `winter_*`. After `export_p3d.py` or
`export_bush.py`, run `python3 tools/art/trees/src/export_shade.py` from the repo root: it adds each look's lighter copy
for the sun's shadow (`shade_*`: the cards, a coarse core, the wood laid coarser; its docstring), which the export does
not write (`view_trees_test` checks every grown tree's look has one). Then run
`python3 tools/art/trees/src/order_crowns.py` from the repo root: it lays each look's crown out to cost less on a GPU
(SHADERS-3B, 2026-12-13): its cards from the highest down, so the ones drawn first mostly hide the later ones, whose
hidden pixels a GPU testing depth first then throws away unshaded, and each leaf clump's card cut to its module's
leaves (its docstring; the same picture; `view_trees_test` `_test_crowns_ordered` fails until it is run). Last run
`python3 tools/art/trees/src/crown_shade.py` (its docstring): each crown's baked shade, a look's `ao`
(`_test_crowns_shaded` fails until it is run). From
`tools/art/trees/src/`:

```
python3 export_p3d.py <repo> [oak,spruce,fir,larch,pine,linden,...]     # some 10-25 s a species (KEYS: all 18)
python3 export_p3d.py <repo> [keys] --sapling                         # then the saplings' block again
```

A species has 3 sizes x `VARIANTS` (2) looks, its young tree and sapling `YOUNG_VARIANTS` (2). 4 variants were
tried on 2026-11-30 and dropped for their cost (about 0.5 MB of `volume.yaml` a variant of a species: the game's
data file 80 → 121 MB, its memory +61 MB); should they come back, `look_seed` keeps variants 0 and 1 on the seeds
they were approved with, and the willow's 2 and 3 take a smooth bell's warp (`export_pr3.WILLOW_WARP`: on a dented
bell its bunches leave the dark mass bare between them). A run without `--sapling` writes no saplings' block: run it
after.

Then, from the repository, fit each species' `look.yaml` to its new looks (`tools/tree_fit.gd`: the crown cells, the
trunks' cells of log and rings, the stumps' and the pieces'; view_trees_test `_test_tree_fit` fails until it is run; a
change of the crown cells also raises `since` with `WorldCells.TREE_LOOKS`, so old worlds grow their trees again):

```
godot --headless --path . --script res://tools/tree_fit.gd [-- oak,spruce,... [--since N]]
```

## The pictures of «Книга знаний»

`book_pictures.py` shoots every tree and bush in the game alone (tools/shot.gd, the ground hidden on a magenta
background, the game's camera) and cuts it out into `content/plants/<species>/tree/book.png` and `bush/book.png`,
the `book` field of trees.yaml and bushes.yaml. Run it again after a species' look changes.
