# The "Plants" mod

A Russian copy: [README_RU.md](README_RU.md).

Oak, spruce, birch, pine, willow, apple, rowan, maple, red maple, linden, poplar, larch, fir, cherry,
bird cherry, pear, plum, the dead tree and the trees of the hot lands (acacia, palm, fan palm, ceiba, hevea, mahogany, mangrove), bushes (shrub,
raspberry, blueberry, currant, rosehip, banana, cocoa, juniper), herbs (grass, tall grass, flowers, herbs, ears, reeds, nettle,
fern, clover, cranberry, flax, sedge, cattail, water lily, madder, woad, sundew, evening primrose, wild thyme, mint, monstera, mimosa, cacti), moss and
mushrooms, crops (wheat, turnip, carrot, peas), their seeds, berries and fruits, grain and what is made of all this:
flour, flatbread, bandage, roasted mushrooms and acorns, linen thread and cloth, dyes; and the snowman. It used to be part of the base game (`content/core`), and the code knew every species by
name; now it is a separate mod of data alone. Each tree, bush and plant is its own bundle,
which can be switched off on the "New world" screen; switch them all off and the world goes without trees, bushes and
herbs: bare, but alive (the sparrows of "Animals" will remain, but without ears they have nowhere to feed, and without crowns they sleep on the ground).

## What is in the folder

```
content/plants/
  mod.yaml              id: plants, title, version, api
  README.md             this file
  wood/                 the "Wood" bundle: log and foliage — the materials of the trunk cell (role: trunk) and the crown
                        (role: crown), their textures (48×16: top, sides, bottom; see the README of "Materials") and a patch
                        to the log item of "Resources" (`resources:log`) saying what it places
  oak/, spruce/         "Oak", "Spruce": a species (data/trees.yaml), its seed (acorn, cone) with an icon and a model;
                        the cone is kindling (fuel)
                        bundle.yaml: requires: [wood] — the trunk and crown are roles, and roles do not bind
  birch/, pine/,        "Birch", "Pine", "Willow", "Apple", "Rowan": a species with its own bark (bark —
  willow/, apple/,      textures/<name>_bark.png, 48×16 like a material's), for the apple and rowan the fruit is an item
  rowan/                of the bundle (seed: a felled tree leaves it and it is picked by hand in autumn; the apple's
                        also fruit: hands pick it off the tree in summer, some falls when it is felled); the pine
                        gives the cone of "Spruce" (a soft reference)
  maple/, linden/,      "Maple", "Linden", "Poplar", "Larch" (needles, turns yellow and bare in winter), "Fir",
  poplar/, larch/,      "Cherry" (fruit: the cherry item, picked by hand in summer) and "Bird cherry" (bloom in spring, blossom), "Dead tree" (dead: bare
  fir/, cherry/,        branches all year round); only the dead tree has its own bark, the grey bark
  bird_cherry/,         common/textures/grey_bark.png is shared by the linden, poplar, fir and bird cherry, the cherry's
                        (common/textures/cherry_bark.png) by the mahogany, the maple and
  deadwood/             larch have the log's bark
  pear/, plum/          "Pear" (an upright egg of a crown on a taller trunk, yellow-green pears; the grey bark) and "Plum" (a
                        small tree, a broad uneven crown, blue plums; its own bark): fruit trees of the meadows (the pear
                        also at forest edges, the plum in floodplains), white blossom in spring; their fruit dries on the drying
                        rack into dried pears and prunes (data/recipes.yaml), their seeds and pits grow the tree (backlog 2и.8)
  red_maple/            "Red maple": a maple with a crimson crown all year round (the "Maple wood" biome)
  acacia/               "Acacia": a flat umbrella crown on a thin crooked trunk (the "Savanna" biome)
  palm/, ceiba/,        "Palm" (shape: palm — a tuft of hanging leaves on a tall bare trunk, drops
  mangrove/,            coconuts), "Jungle trees" (below), "Mangrove" (stilt roots,
  fan_palm/             the `stilts` field), "Fan palm" (a short stout palm with broad fan leaves, no fruit: the
                        oases and a few in the jungle): the tropical zone
  ceiba/                "Jungle trees": the ceiba, a giant with buttress roots, whose pod opened by hand gives kapok
                        ("Tools" kapok/); the hevea, whose sap (`sap`) runs into a cup hung on its trunk ("Tools"
                        rubber/); the mahogany, thick and red, which only an iron or a steel axe takes (`hardness`), sawn
                        into red planks ("Tools" mahogany/). The two younger ones live in the ceiba's bundle, their looks in
                        tree_hevea/ and tree_mahogany/: a bundle of their own would never reach a world already begun
  shrub/, raspberry/,   "Shrub", "Raspberry", "Blueberry", "Currant", "Rosehip", "Banana": a bush (data/bushes.yaml), its
  blueberry/, currant/, berries and a bush for planting; the bush model is shared — common/models/bush.png
  rosehip/, banana/     The banana's bundle also has the cocoa (bush_cocoa/), a low tree under the jungle's great ones: its
                        pods grow on the trunk, ripe in summer and autumn
  cocoa/                "Cocoa and chocolate": the pods' beans, hot cocoa (cooking 3; `warms` for 20 minutes) and chocolate
                        (cooking 5; filling, never spoils, `wakes` a little)
  fern/, nettle/,       "Fern", "Nettle", "Cranberry", "Clover": plants with their own picture (kind: custom,
  cranberry/, clover/   sprites/plants/<name>.png — frames of 8×24, the fern's and the clover's 16×24, two cards wide): the
                        fern in the woods (under the crowns and round them), the nettle in patches on meadows (both give
                        fibre), the cranberry by the water (a berry), clover in wide fields on meadows (hares and deer graze it)
  grass/                "Grasses": grass, tall grass, flowers, herbs (four kinds of one grass) and grass seeds
  ears/                 "Ears": ears, grain, flour (ground by hand) and flatbread (baked in the kiln), a loaf set on a table
                        (`tools:table_bread`, at the workbench), wheat — a crop
                        (kind: crop) from grain on a garden bed, a picture per frame for each growth stage
  turnip/, carrot/,     "Turnip", "Carrot", "Peas": crops (kind: crop) from seeds on a garden bed, a picture per frame for
  peas/                 each stage; seeds are sometimes found when cutting tall grass, herbs and flowers (the `finds` patch),
                        the ripe ones give a harvest and seeds; four ripe turnip or carrot beds side by side now and
                        then grow into a giant one (kind: giant, the crop's `giant`, `giant_chance`)
  pumpkin/              "Pumpkin": a crop two cells wide (across: 2) from pumpkin seeds, picked off the wild pumpkin
                        of the steppe, savanna and forest steppe; the pumpkin keeps all winter, baked by the campfire
                        into slices (cooking 1); a pumpkin scarecrow (farming 2, `scares_birds`: see tools/scarecrow); carved with a knife round a candle in autumn into a pumpkin lantern
                        (crafting 1), whose face glows (`glow_inside`); burned down it is an empty one a new candle lights
                        (`refill_with`); a giant pumpkin as the giant turnip. Pictures: tools/art/plants/pumpkin_sunflower.py,
                        the lantern tools/art/voxels/voxel_seasonal_art.gd, the giants tools/art/plants/giant_crops.py
  potato/, cabbage/,    "Potato", "Cabbage", "Onion", "Beet" (backlog 2и item 9): crops as the turnip's, with giants; the seed
  onion/, beet/         potato comes with the harvest, the other seeds also from cutting herbs or tall grass and off the wild
                        plants: wild onion (ramsons) in leafy woods and floodplains, wild cabbage and sea beet by the water
                        (`water_cover`); potatoes bake by the campfire (cooking 0). Pictures: tools/art/plants/vegetables.py
  sunflower/            "Sunflower": a tall crop two cells wide from sunflower seeds, picked off the wild sunflower of
                        the steppe and forest steppe; seeds are eaten, roasted by the campfire (cooking 1) or pressed at
                        the quern into sunflower oil (cooking 2), which refills a lamp or lantern (lamp_oil)
  weeds/                "Weeds": come up by themselves on beds in the warm seasons (kind: weed), slow the crop as they
                        grow; weeded by hand or with a hoe (a ripe crop is reaped first), the grown ones give pulled weeds, compost at the compost bin
                        (farming 2) or fibre by hand. Pictures: tools/art/plants/weeds.py
  reeds/                "Reeds"
  flax/                 "Flax": wild flax in glades on meadows, in the floodplain and forest steppe (kind: custom, the biomes field),
                        its stalks, linen thread (by hand) and linen cloth from it at the loom
                        of "Tools" (twice as much as from cord); flax seeds (sometimes from a cut
                        wild one) are sown on a garden bed and grow into sown flax (kind: crop, it is mown with a scythe too)
  monstera/             "Monstera": the broad cut leaves of the undergrowth of jungle and mangrove (kind: custom, biomes)
  moss/                 "Moss": moss, a bandage from it and moss ground (the woods' floor in new worlds)
  roasted_acorns/       "Roasted acorns": the acorns of "Oak", baked on a campfire in a pot of "Tools"; its own
                        bundle, so that the oak does not depend on the potter's wheel
  mushrooms/            "Mushrooms": mushrooms and glowing mushrooms, roasted mushrooms at a campfire; here and there on the
                        open meadows mushrooms come up in a fairy ring (`rings`), and sleep inside one rests faster and dreams;
                        morels come up on an old burn after a forest fire (`on: [resources:old_burn]`), drawn by
                        tools/art/plants/fireweed.py; autumn's mushrooms come up in a wave only in autumn (`autumn`):
                        honey fungus against stumps and trunks (`trunks`, `stumps`), porcini and chanterelles in the damp
                        woods, fly agaric that sickens (`sickens`, `visions`), drawn by tools/art/plants/autumn_mushrooms.py
  mimosa/               "Shy mimosa": a low tropical plant (savanna, jungle) whose leaves fold as someone passes (`looks: shy`:
                        the second half of the frames is the plant folded)
  puffball/             "Giant puffball": a white ball on the meadows, picked to eat; picking breathes out spores (`puff`); comes up only after rain (`after_rain`), crushed underfoot (`crush`)
  sundew/               "Sundew": red rosettes in clumps round the bog pools (`near_water`: within 4 cells of water), its dew glints in the sun (texels of alpha 220); its leaves,
                        boiled in a clay pot, make the same glue as bones (`bone_glue_from_sundew`)
  cactus/               "Cacti": a tall cactus with arms, a prickly pear, a barrel cactus in flower, alone far apart on the
                        sand and stone of the deserts and the oasis (`grows: bare`); cut, a fibre and now and then a prickly pear
                        fruit (`cactus_fruit`, food)
  water_lily/           "Water lily": round pads, some with a white or a pink flower, lying flat on still shallow water
                        (`grows: water`, `water_depth` 4: lakes, ponds, swamp pools, not the sea or rivers) in clumps;
                        yellow in autumn, gone in winter; drawn by tools/art/plants/water_lily.py
  cattail/              "Cattail": tall stalks with brown heads in clumps on the banks of swamps, bogs, mangroves,
                        floodplains and oases (`grows: bank`); cut, fibre
  juniper/              "Juniper": a low blue-green bush (`small`) of the plateaus and alpine meadows
  evening_primrose/     "Evening primrose": yellow buds by day that open at night (`looks: night`), the flowers brewed into
                        a calming tea (`calm`: asleep in it, sleep rests faster)
  herbal_tea/           "Herbal tea": wild thyme (low cushions on steppe, plateaus, rocks) and mint (by the water,
                        `near_water`); sprigs dry on the drying rack and brew with a full waterskin in a pot on the
                        campfire: thyme tea warms (`warms`), mint tea gives strength (`vigor`); a book article opens with the
                        first cold (`guide.yaml`); fireweed grows thick on a burn greening after a forest fire (`on:
                        [resources:green_burn]`), its dried leaves brew into fireweed tea (`heal`); needs "Tools", so it
                        never joins an old world; drawn by tools/art/plants/herbal_tea.py and fireweed.py
  northern/             "Northern fare": what the tundra's finds ("Resources" snow/) are made into in a pot on the campfire:
                        golden root and a full waterskin into two cups of a tea that drives sleep off (`wakes` 35 of the
                        energy at once; Herbalism 3), cloudberries and honey into a jam that eases a cold (`cures`;
                        cooking level 5)
  stew/                 "Stew": vegetable stew (turnip, carrot, peas), mushroom stew (mushrooms, a turnip) and shchi
                        (cabbage, potatoes, an onion), boiled with a full waterskin in a pot of "Tools" on the campfire
                        (cooking level 2), borscht (beet, cabbage, potato, onion) at level 3; a bowl fills more than
                        what went in and warms like a tea (`warms`); meat stew and fish soup are in "Animals" (`stew/`)
  quern/                "Hand quern": two millstones on a board, a station of one cell made at the workbench of cut stone
                        (crafting level 1); four grains give two flours there in half the time of grinding by hand, and
                        roasted acorns grind into flour too
  compost/              "Compost": a compost bin of planks, stakes and cord (a station of one cell, farming level 2, at the
                        workbench) rots rot, seaweed ("Resources" flotsam) or fiber into compost; compost held in the hand is
                        put on a bed like seeds (`fertilises` 1.5): its crop grows half as fast again until reaped; a fertilised bed
                        shows crumbs (models/compost_bed.png)
  dried_fruit/          "Dried berries and mushrooms": three berries of a kind (blueberry, raspberry, currant, cranberry,
                        cherry, rowan, rosehip) or three mushrooms (two morels) dry on the drying rack of "Tools" into a
                        handful that never spoils (cooking level 1); apples, alone or with cranberries or rowan, dry there
                        into two sheets of pastila (cooking level 2)
  fermenting/           "Fermenting": the fermenting barrel (planks, branches, cord at the workbench, crafting level 2), a store of
                        8 cells where what has `ferments` turns into its `ferments.to` in game days: kvass wort (2 flatbreads,
                        a full waterskin) into kvass in 1 day, turnips, carrots, cabbage and beets in brine (with salt) sour in 3 (cooking
                        level 1); apple juice into cider in 3, beer wort (grain boiled in a pot) into beer in 4, cider left on
                        into vinegar in 7, mushrooms pickled in vinegar (cooking level 2); cider and beer are `strong`; the
                        book's article «Fermenting» opens in the first autumn
  hedge/                "Living hedge": pieces of hedge of the shrub, the juniper and the rosehip, two bushes and compost to four
                        (farming level 7), planted in a line as a fence (docs/systems/crafting/hedges.md)
  grapes/               "Grapes" (requires: [fermenting]): the wild vine of the leafy woods and the floodplains, whose cuttings (`vine`)
                        are planted at a trellis, a lattice on a wall (farming level 5) or an arbour (8; `trellis`,
                        docs/systems/crafting/placed.md); dark, white and pink grapes, raisins of any three on the drying rack,
                        red and white juice pressed by hand, into wine in the barrel in 5 days, into aged wine in 14 more
  tub_tree/             "Fruit trees in tubs" (requires: [compost, beekeeping]): three tubs (`tub`; farming level 9) in which a seed of an
                        apple, a pear, a plum, a cherry or a lemon (`tub.fruit`) grows into a little tree, bearing all year in a shut
                        room (docs/systems/crafting/placed.md); the wild lemon of the oases, lemonade with honey (cooking level 5)
  beekeeping/           "Beekeeping": a log hive (a log, a plank, cord, an axe; crafting level 1) and a frame hive (planks,
                        branches, cord at the workbench, building level 2) settle by a swarm in spring and summer when
                        flowers and blooming trees (`nectar`) are near, then fill with honeycombs by the bloom around and the
                        season (Hives); combs press in a pot into honey and beeswax; wax candles, a jam of each berry with
                        honey, mead wort fermenting into mead in the barrel, honey gingerbread in the kiln; a hive opened
                        without a smoker or a burning torch in hand stings (`bee_stings`)
  poppy_baking/         "Poppy-seed baking": the seeds of the steppe's poppies (picked while it is in bloom, "Biomes" → "Steppe") baked
                        with flour into poppy-seed rolls in the kiln (cooking level 5)
  pies/                 "Pies": an apple and a berry pie (any berries) with honey, cooking level 7, a fish and a mushroom pie (any of
                        them), cooking level 8: flour and fat or butter in the kiln; each can stand on a table (`on_table`)
  wasp_nest/            "Wasp nest": now and then (`shaken_off`) falls off a broadleaf tree shaken by hand in leaf; its
                        swarm comes out as it lands and chases and stings one near (`wasp_stings`, Wasps) till its time
                        is out, unless one walks off or swims; empty, it is kindling (fuel); the swarm's buzz `wasps`
  bouquets/             "Bouquets": a flower patch (wild or sown) cut gives wild flowers, which wilt in the bag in 2 days;
                        a bouquet of them (fibre-tied) and a pied wreath of wild flowers for the head (gathering 0); a pot
                        and a bouquet make the vase of flowers (gathering 1), which wilts on a table in 3 days (`wilts`)
                        into the wilted vase; taken off the table it gives the pot back
  marinade/             "Marinade": meat and fish of "Animals" kept with vinegar instead of salt (cooking level 2)
  snowman/              "Snowman": rolled by hand from snow (gathered where it lies), twigs, charcoal and a carrot; furniture
                        on one cell, a picture in 4 views (`picture`) that melts in warm air (`melts`) stage by stage and leaves its twigs, coal and carrot
  winter_decor/         "Winter decor": a spruce wreath and a spruce garland two cells wide of twigs, cones and rowan
                        berries, bound in winter only (`seasons`; gathering 1 and 2); hung on a wall (`wall`).
                        Models: tools/art/voxels/voxel_seasonal_art.gd
  dyes/                 "Dyes": black (charcoal), yellow (evening primrose), pink (cranberry, raspberry), violet
                        (blueberry), brown (acorns), white (chalk), grey (ash), green (nettle leaves), ochre (ochre), red
                        (madder root), blue (woad leaves), purple (murex snails) boiled in a pot on the campfire; a thing
                        with `cloth` is made dyed. Ash: a campfire or a fireplace that burns down leaves it (`ashes`
                        patched on them); chalk, ochre and murex are finds of "Materials"
  ore_dyes/             "Ore dyes": teal, rust, slate, silver and gold, boiled of the plants that grow over ores ("Materials")
  viburnum/             "Guelder rose": a bush whose berries turn sweet after the frost; what of berries is left in winter
  madder/               "Madder": low whorled leaves with small yellow flowers on meadows and in the forest steppe;
                        cut, a little fibre; digging the cell under it gives its red root (`root`)
  woad/                 "Woad": a stalk of blue-green leaves under yellow flowers on meadows and floodplains; picked
                        for its leaves
  common/models/        models shared by bundles (for now the bush)
  common/textures/      textures shared by bundles (grey bark)
```

Each bundle is a folder with `bundle.yaml` (`title`) and its own `data/<kind>.yaml`, `icons/`, `models/`,
`textures/`, `sprites/plants/` (the pictures of plants and crops), `lang/` (its phrases, a file per language); a tree
species also has `tree/look.yaml` and `tree/volume.yaml` (its looks, see below), a bush may have `bush/volume.yaml` (its 3D
looks). It can be switched off separately on the "New world" screen ("Mods" → "Plants"). What the bundle's
folder lacks, the game looks for in the mod's `common/`.

## How it works

- The engine asks for plants **by role, not by name**. Which species and which bush grow where is told
  not by the tree but by the biome — an entry of the "Biomes" mod (`content/biomes/`): the taiga has `trees: {plants:spruce: 0.6,
  plants:fir: 0.2, plants:larch: 0.12, plants:oak: 0.05, plants:deadwood: 0.03}` and `bushes: {plants:blueberry: 0.6,
  plants:shrub: 0.4}`; the references are soft,
  so without the species' bundle its share is simply empty. A grass has a kind `kind`: `tuft`, `tall_grass`,
  `flowers`, `herbs`, `ears`, `reeds`, `moss`, `mushrooms`, `glow_mushrooms`; where each kind grows
  (meadows, fields, banks, the shade of crowns) is decided by the grass rules `src/shared/world/grass.gd`, and how it is drawn is
  up to the client. A kind with no entry does not grow in the world. The tenth kind is `custom`: a plant with its own picture
  (`sprite`, a row of `frames` frames of 8×24 in the bundle's `sprites/plants/`, or wider with `across`: a frame of
  `across` such columns drawn as that many cards side by side), which says itself where it
  grows (`grows`: `meadow` — open grass, `shade` — the shade of crowns, `woods` — that shade and the open grass a few
  cells round the crowns, `bank` — by the water, `bare` — open ground other than grass: the sand and stone of a desert), what share of such land it takes (`cover`), whether it grows in
  patches (`clumps` — a noise threshold, no field — everywhere) and how wide they are (`clump_size`, in cells, 10 if
  not given), and in which biomes (`biomes`, none — in any); `near_water` keeps it within that many cells of
  water (from two levels below the ground to one above, not over a cave's water), and with `water_cover` it grows
  anywhere at `cover` but on that share of the ground near water, there also on clay banks, on the sand of rivers
  and lakes above the sea's beaches and on the bare spots of the grass (sedge); `tint: grass` draws its picture as
  greys times the grass colour of the place (128 the grass itself), so it takes the meadow's hue as tall grass does;
  there can be any number of such plants, they grow side by side (fern, nettle, cranberry, clover, sedge).
- A tree's trunk is drawn with the log of "Wood", and a species with a `bark` field with its own texture
  (`textures/<bark>.png`, 48×16 like a material's: end, bark, bottom); the cell stays the same (a log),
  so it is chopped and yields the same. Bark is not a material: materials together with barks can be no
  more than 63 (room in the atlas, `PixelTextures.MOST_MATERIALS`; a species with a shared bark from `common/` takes no
  room), the validator checks it.
- A grown tree is drawn in 3D from its looks: `picture` (required) — the bundle's `tree/look.yaml`: 3 sizes × 2
  variants, each with its trunk's height, its crown's cells and its trunk's rings, the stumps and pieces of wood, the
  colours of leaves, bark and blossom, which the server grows and fells its trees by; it names `tree/volume.yaml`, the
  3D crowns and trunks the client draws (with the young tree's and the sapling's). Both are made by
  `tools/art/trees/src/export_p3d.py` and fitted by `tools/tree_fit.gd`, never by hand (`tools/art/trees/README.md`,
  `docs/systems/world-generation.md`, `docs/systems/chunks/foliage-trees.md`). The species' data still says
  `shape` — the form (round, of caps, column, weeping, an umbrella on a bare trunk, a cone in tiers, palm), `leaf` —
  the pattern of the foliage (pointed leaves, curly balls, big round overlapping leaves, needles), `blossom` — the
  spring bloom colour, `dead` — a dead tree: the leaf clusters a young tree is drawn in when its species has no 3D
  young looks. The fields are described in `oak/data/trees.yaml`. A 3D crown casts the sun's shadow of its own mesh.
- So the mod can not only be switched off but **replaced**: a mod with a birch and a pine and its own biome
  (or a patch of shares in someone else's) will give other forests with no code change; a tree with no biome that named it
  grows only in mountain forests, where the generator plants any species.
- The trunk and crown are cell materials of this mod with the roles `trunk` and `crown` (`data/materials.yaml`):
  without them trees do not grow, and a mod with another species can give them its own. The log as an item is
  an entry of "Resources" (`resources:log`); the "Wood" bundle appends to it by a patch what it places
  (`place: plants:log`), and a species says what is left of it (`log`, `twig`, `seed`), a bush — its own
  twigs (`twig`). What a bundle needs the game derives from its references: grass and campfire are base game entries,
  fibre is of "Resources" (`resources:fiber`), the kiln for the flatbread is of the "Tools and crafting" mod (so "Ears" without it
  switches off with the caption "needed"). Grain is an item of the "Ears" bundle: it is sown on a garden bed
  (`crop: wheat`) and grows into wheat — a crop (`kind: crop`, `grows: field`): it grows `grow_days` days on a wet
  bed in spring, summer and autumn, and dies in winter; the ripe one is reaped by hand, with a sickle and a scythe (`mown: true`), and gives `gives`.
  The acorn of "Oak" and the cone of "Spruce" are planted (`crop`) and grow into a sprout (`kind: sapling`, `tree` — the species): on open
  ground one cell away from trees, in spring, summer and autumn without watering; the sprout, a shoot, from the `young` share of its time is
  a small tree (chopped into twigs), and when grown it becomes a tree. Every living species has a seed (`seed`): the
  other species' bundles have their own (`tree` on the item — a pine cone, a maple's samara, a mangrove's propagule;
  its `crop` is then the sapling of that species, else one with the same leaves, and the sapling keeps the species);
  a fruit tree's seed is not its fruit (apple seeds, a cherry pit, rowan seeds, a sprouted coconut), and a fruit
  eaten now and then leaves one (the item's `pips`: item -> chance). A felled
  tree leaves its seeds at `seed_chance` (`seed_fall` of them), more for rare species; by hand in autumn `seeds` a year.
  `roots_on` lets the seed root on sand or clay too (palms, acacia, mangrove). A frame can be wider than a cell: `across: 2`
  — the picture is two cards side by side (frames of 16 px, the oak and spruce sprouts), drawn as one picture.
  A plant's `finds` are items that are found now and then when it is cut (the item and the probability of one per
  plant, separate from `chance`): this is how turnip seeds turn up in tall grass. Its `root` is what digging the cell
  it grows on gives besides the cell's own (madder root).
- What a tree leaves when it is felled (`seed: acorn`), what a bush gives (`fruit`, `item`) and a grass
  (`gives`) are items of the same bundle, so they are written without a prefix (the namespace is the mod's:
  `acorn` is `plants:acorn`). Such references are soft: without their bundle they are simply dropped.
- A new species: a folder `content/plants/<name>/` with `bundle.yaml` (`title`, `requires: [wood]`) and
  `data/trees.yaml`, `tree/look.yaml` and `tree/volume.yaml` (see above) and a share in the `trees` of some biome
  (see the README of "Biomes"; a species that no biome named grows only in mountain forests and on the "New world"
  screen); a new bush is `data/bushes.yaml` and a share in
  `bushes`; a new plant on grass is an entry with one of the nine `kind` (two entries of one kind —
  the last one grows) or `kind: custom` with its own picture. Where the code says "oak" or "raspberry"
  (the test world, screenshots, tests: `Trees.first`, `Bushes.first`), it takes the species that the biomes
  give the most — not the first alphabetically. Check:
  `godot --headless --path . --script res://tools/validate.gd` checks the fields, the references and that each
  bundle loads alone, with only what it cannot do without; `tests/progress_test.gd` — that all
  recipes can be made in a new world.
