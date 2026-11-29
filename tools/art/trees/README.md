# The trees: the approved drawing as a program

The program the trees were redrawn with (rounds 3 to 25 of the redraw begun in the thread «Перерисовать деревья по
референсам», 2026-11) and the exports that turn its approved drawing into the game's pictures of the trees:
`content/plants/<species>/tree/` `frames.png`, `bare.png`, `snow.png`, `snow_dry.png`, `stumps.png`, `pieces.png` and
the lines of `look.yaml` that place them. Each round of the redraw added modules on top of the earlier ones; `src/`
holds the latest version of every module the exports reach (moved here from the library 2026-11-27), `ref/` the
user's references and the data cut from them. The review sheets of each round stay in the library
(`survivium-builds/trees-redraw/`, its HANDOFF.md has the user's picks round by round).

Needs numpy, Pillow and scipy (`pip install numpy pillow scipy`). Once, from the repository's root:

```
python3 tools/art/trees/setup.py     # ref/c_n.png, l_n.png, k_n.png from the GIFs, ref/bark/pine_bark.png from the game
```

Then, from `tools/art/trees/src/`, a species' pictures are made again step by step, each export into a folder of
its own outside the repository (`<out>`), each pack writing into the repository (`<repo>`, the path of its root):

| Step | Export | Pack into `content/plants/<key>/tree/` |
|---|---|---|
| the broadleaf trees: `frames.png`, `bare.png`, `look.yaml` | `python3 export_pr1.py <out>/e1 <keys> 4` | `python3 pack_pr1.py <out>/e1 <repo> <keys>` |
| the conifers | `python3 export_pr2.py <out>/e2 <keys> 4` | `python3 pack_pr2.py <out>/e2 <repo> <keys>` |
| the willow and the palms | `python3 export_pr3.py <out>/e3 <keys> 4` | `python3 pack_pr3.py <out>/e3 <repo> <keys>` |
| the seasons: winter `bare.png`, `snow.png`, `snow_dry.png`, `frames.png` re-laid | `python3 export_pr4.py <out>/e4 <keys> 4` | `python3 pack_pr4.py <out>/e4 <repo> <keys>` |
| the stumps: `stumps.png` | `python3 export_pr5.py <out>/e5 <keys> 4` | `python3 pack_pr5.py <out>/e5 <repo> <keys>` |
| the pieces in the woods: `pieces.png` | `python3 export_pieces.py <out>/ep <keys> 4` | `python3 pack_pieces.py <out>/ep <repo> <keys>` |

then, from the root, `python3 tools/tree_feet.py` (the trunk's `foot`, `taper`, `cut` and `top` in each look.yaml;
`tools/lint.py` fails while they are stale). `<keys>` is a comma-separated list of species (`oak,birch`); left out,
each step takes all of its own (`export_pr1.BROADLEAF`, `export_pr2.CONIFERS`, `export_pr3.KEYS`, `export_pr4.ALL`,
every tree for the stumps and pieces). The last number is the worker processes. A pack replaces what its step
wrote before, so a step is run again with the steps after it. A species' pictures come out the same as the
repository's pixel for pixel (checked for the oak when the program was moved here). The exports are slow: the oak
takes about a quarter of an hour for its frames on 4 cores, and as much again for its winter.

`decode_pr1.py`, `decode_pr2.py`, `decode_pr3.py` are the game's shader rules in numpy, and `chk_pr1.py`, `chk_pr2.py`
compare an export against the drawing pixel for pixel. The labels in Russian in the modules are the captions of the
review sheets the user read.

## The trees in 3D (the pseudo-3D trees)

`src/p3d_ball.py` (the oak's crown: one bumpy body, its leaf clumps, the dark core), `src/p3d_spruce.py` (the spruce:
one frond drawing laid along every branch of the tiers), `src/p3d_tubes.py` (the trunk, the limbs and the roots as
tubes with the bark round them), `src/p3d_conifers.py` (the fir and the larch in tiers as the spruce, the pine with
tufts of the same frond at its twigs' ends, variant Б «пышнее») and `src/p3d_broadleaf.py` (the broadleaf species from
the linden to the mangrove: the oak's rule on each one's own crown body with its leaf style's clumps; the dead tree's
wood alone, its twigs outlined) are the mockups the user approved in the threads «Сделать деревья псевдотрёхмерными»,
«Нарисовать стволы деревьев трубами», «Сделать объёмными хвойные деревья» and «Сделать объёмными лиственные деревья»
(2026-11-28 and 29; their review sheets and GIFs in the library's `survivium-builds/trees/pseudo-3d/`,
`pseudo-3d-conifers/` and `pseudo-3d-broadleaf/`, the plan of the port in `planning/trees-pseudo-3d/plan.md`). Step 5's
mockups (thread «Сделать объёмными молодые деревья и кусты», 2026-11-29, sheets in `survivium-builds/trees/pseudo-3d-young/`):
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
`survivium-builds/trees/pseudo-3d-felling/`) are `src/p3d_wood.py`: a stump is the look's own tubes cut at
`look.yaml`'s stump top with a face over the cut (`stump`, `face_codes`: stump23's rings and rim), a log and a broken
trunk cut from the middle look, the fallen trunk `logs23.Fallen`'s lying tree in 3D (its limbs laid on the ground:
`up_max`, `limb_min`, limbs that go back along the trunk dropped, `along_min`, `part_min`, the broadleaf's main limbs
turned toward the trunk's top, `fold_max`; the options are off for the pictures). The palms' are cut from their own
trunk in `export_p3d.py` (`palm_stump`, `palm_pieces`, `palm_broken`: the scales of the standing palm, the fibres
thin spikes, a broken trunk's seedling of young leaves); the willow's broken trunk sprouts small bunches of its own
(`WILLOW_SMALL`, also its sapling's). The young willow and palms and their saplings have their own mockup,
`src/p3d_young_willow_palms.py` (approved 2026-11-29, sheets in `survivium-builds/trees/pseudo-3d-young-willow-palms/`:
the willow's crown raised on its stem, the palms at 0.25 of the grown, 1А; the willow's sapling capped one-strand
bunches on its twigs' arches, 2А); `export_p3d.py` lays them in the game from its own parts (`willow_up`,
`willow_sapling_look`, `palm_sapling_look`).
The winter of a look of a species going bare (and the dead tree's) comes from `src/p3d_seasons.py`
(thread «Сезоны объёмных деревьев», approved 2026-11-29, sheets in `survivium-builds/trees/pseudo-3d-seasons/`): the
approved winter pictures' rules (`bare23.py`, `winter23.py`) laid in 3D, the wood the crown hid, the twigs grown
toward the look's clumps as many as the picture's (ribbons facing the camera), the willow's hanging twigs, the larch's
drooping branches, the balls of snow; `export_p3d.py` writes them into each look's `winter_*`. From
`tools/art/trees/src/`:

```
python3 export_p3d.py <repo> [oak,spruce,fir,larch,pine,linden,...]     # some 10 s a species (KEYS: all 18)
```
