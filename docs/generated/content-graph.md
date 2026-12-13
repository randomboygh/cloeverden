# Content graph

Written by `tools/content_report.gd` from the data of every mod by the graph `src/shared/content/content_graph.gd`;
do not edit by hand, CI checks that the graph is fresh. The rules: section 11 of
[BUNDLE_SYSTEM.md](../specifications/BUNDLE_SYSTEM.md), what the checks found: [content-checks.md](content-checks.md),
every record: [content-index.md](content-index.md).

The graph goes from the start by the rules of the hands (`Tools`, the same as in the game): the world gives biomes,
cells, plants, trees and bushes; an action on them with a tool already had gives things; recipes make new ones of
them at the stations set down; what is set down, planted and sown gives its own, until nothing new is added.
Depth: how many steps of making stand between a thing and the start: what the world and the start give to bare
hands is 0, what a tool gets has the depth of the earliest tool that can, a thing made is 1 more than the deepest
of the materials, station and tools of its recipe.

## Start

A new world starts by record `core:default` «Standard start».

- Bag: empty.
- By the spawn: Campfire, 4 cells west and 4 south.
- By the spawn: Chest, 4 cells east and 2 south.

## Items by depth

| Depth | Items |
|---|---|
| 0 | Rot, Cross, Stone cross, Headstone, Cairn, Blueberry, Prickly pear fruit, Cranberry, Currant, Herb seeds, Carrot seeds, Carrot, Mushroom, Glowing mushroom, Morels, Nettle leaves, Peas, Puffball, Raspberry, Rose hip, Turnip seeds, Turnip, Woad leaves, Fiber, Moss, Peat, Salt, Snow, Land, Sand, Clay, Amber, Seashell, Feather, Ochre, Murex snail, Stone, Flint, Branch, Apple, Banana, Cherries, Acorn, Coconut, Rowan, Cone, Stairs, Caught hare, Small carcass, Carcass, Driftwood, Seaweed, Hare fluff, Flax seeds, Flax stems, Sundew leaves, Seed, Evening primrose flowers, Thyme sprigs, Mint sprigs, Fireweed leaves |
| 1 | Campfire, Roast mushrooms, Cord, Bandage, Wattle, Straw hat, Bait, Pebbles, Torch, Raw meat, Hide, Bone, Fluffy yarn, Linen thread, Flour, Flower wreath, Ash |
| 2 | Copper ore, Crystal, Poultice, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Perch, Fence, Wicket, Gate, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fishing rod, Ladder, Sling, Live trap, Woven pouch, Workbench, Roast meat, Salted meat, Grass bedding, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword |
| 3 | Log, Roast fish, Cut stone, Arrow, Drying rack, Fat, Tooth, Salted fish, Shell beads, Bone amulet, Kiln, Hide rug, Hide on the wall, Stone axe, Bone needle, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Slate |
| 4 | Brick, Charcoal, Planks, Log wall, Boundary post, Jerky, Leather, Dried seaweed, Fur sleeping bag, Tallow candle, Fur hat, Tooth necklace, Poncho, Stone bench, Stone table, Raft, Flatbread, Roof tiles, Dried thyme, Dried mint, Dried fireweed |
| 5 | Blueberry bush, Currant bush, Juniper bush, Madder root, Raspberry bush, Rose hip bush, Bush, Snowman, Banana plant, Big chest, Bloomery, Wooden bow, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Fireplace, Forge, Bellows, Hatch, Hatch 2×2, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Rain barrel, Rain catcher, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Watering can, Watering can with water, Waterskin, Waterskin with water, Waterskin with sea water, Well, Bucket, Bucket of water |
| 6 | Cloth, Copper ingot, Smoked meat, Smoked fish, Glass, Raw pot, Raw crucible, Raw oil lamp, Dye vat |
| 7 | Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Tin ore, Empty mushroom lamp, Copper hoe, Ice auger, Copper ring, Bed, Rug, Stone bed, Clay pot, Crucible, Copper axe, Copper knife, Copper needle, Oil lamp, Empty oil lamp, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Jug, Mugs, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 |
| 8 | Tin ingot, Mushroom lamp, Bone glue, Tar, Roasted acorns, Vase of flowers, Primrose tea, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew |
| 9 | Bronze ingot, Rowing boat, Composite bow, Lantern, Empty lantern, Tar torch, Tarred cloak, Green roof tiles |
| 10 | Iron ore, Gold ore, Platinum ore, Silver ore, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword |
| 11 | Bloom, Gold ingot, Platinum ingot, Silver ingot |
| 12 | Iron ingot |
| 13 | Anvil, Dutch stove, Steel ingot |
| 14 | Gold block, Platinum block, Silver block, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Gold circlet, Crystal pendant, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron spear, Iron sword, Steel sword, Candlestick |
| 15 | Compass |

## Where from and where to

Where from: every way to the item, first the one that gives it its depth. Where to: the recipes that use it up,
the recipes made at it as a station, what is mended with it, and what it is for itself.

| Item | Depth | Where from | Where to |
|---|---|---|---|
| Campfire `core:campfire` | 1 | recipe: Campfire | station of recipes: Roast mushrooms, Poultice, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast meat, Bone glue, Roasted acorns, Sundew glue, Primrose tea, Boil sea water, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Boil sea water in a pot; burns: put out and lit with fuel |
| Rot `core:rot` | 0 | special source; spoil: Blueberry, Prickly pear fruit, Cranberry, Currant, Carrot, Mushroom, Glowing mushroom, Roast mushrooms, Morels, Nettle leaves, Puffball, Raspberry, Rose hip, Turnip, Woad leaves, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Perch, Roast fish, Apple, Banana, Cherries, Rowan, Raw meat, Roast meat, Salted meat, Salted fish, Seaweed, Evening primrose flowers, Primrose tea, Meat stew, Fish soup, Thyme sprigs, Mint sprigs, Thyme tea, Mint tea, Fireweed leaves, Fireweed tea, Vegetable stew, Mushroom stew | — |
| Cross `core:grave` | 0 | special source | station |
| Stone cross `core:grave_stone_cross` | 0 | special source | station |
| Headstone `core:grave_headstone` | 0 | special source | station |
| Cairn `core:grave_cairn` | 0 | special source | station |
| Brick `materials:brick` | 4 | recipe: Brick; dig: Brick | into recipes: Bloomery, Fireplace, Forge, Dutch stove; block: Brick |
| Charcoal `materials:charcoal` | 4 | recipe: Charcoal; melt: Snowman; by-product: Tar | into recipes: Snowman, Copper ingot, Glass, Bloom, Iron ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Bronze ingot, Steel ingot, Black dye; fuel |
| Cloth `materials:cloth` | 6 | recipe: Coarse cloth, Cloth from yarn, Linen cloth | into recipes: Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Bed, Rug, Stone bed, Iron chair, Iron bed, Tar torch, Tarred cloak |
| Copper ore `materials:copper_ore` | 2 | dig: Copper ore | into recipes: Copper ingot |
| Copper ingot `materials:copper_bar` | 6 | recipe: Copper ingot | mends: Copper hoe, Ice auger, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword; into recipes: Copper hoe, Ice auger, Copper ring, Bronze ingot, Copper axe, Copper knife, Lantern, Copper needle, Compass, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword |
| Planks `materials:planks` | 4 | recipe: Plank of driftwood, Planks; dig: Planks | mends: Wooden shovel; into recipes: Big chest, Wooden bow, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Bellows, Hatch, Hatch 2×2, Copper hoe, Iron hoe, Ice auger, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Copper axe, Bronze axe, Iron axe, Steel axe, Bell, Rowing boat, Copper knife, Bronze knife, Iron knife, Steel knife, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Rain barrel, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Sign, Signpost, Wall board, Bronze spear, Iron spear, Copper sword, Bronze sword, Iron sword, Steel sword, Bread in a bowl, Framed flower, Hand quern, Watering can, Dye vat, Well, Bucket, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2; block: Planks |
| Blueberry `plants:blueberry` | 0 | gather: Blueberry | into recipes: Violet dye; food |
| Blueberry bush `plants:blueberry_bush` | 5 | dig out: Blueberry | plants: Blueberry |
| Prickly pear fruit `plants:cactus_fruit` | 0 | mow: Cactus | food |
| Cranberry `plants:cranberry` | 0 | mow: Cranberry | into recipes: Pink dye; food |
| Currant `plants:currant` | 0 | gather: Currant | food |
| Currant bush `plants:currant_bush` | 5 | dig out: Currant | plants: Currant |
| Herb seeds `plants:grass_seeds` | 0 | mow: Grass, Flowers | sows: Grass |
| Carrot seeds `plants:carrot_seeds` | 0 | mow: Carrot, Herbs | grows: Carrot |
| Carrot `plants:carrot` | 0 | mow: Carrot; melt: Snowman | feeds_on: Hare; into recipes: Snowman, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Vegetable stew; food |
| Juniper bush `plants:juniper_bush` | 5 | dig out: Juniper | plants: Juniper |
| Madder root `plants:madder_root` | 5 | dig out: Madder | into recipes: Red dye |
| Mushroom `plants:mushroom` | 0 | mow: Mushrooms | into recipes: Roast mushrooms, Mushroom stew; food |
| Glowing mushroom `plants:glow_mushroom` | 0 | mow: Glowing mushrooms | into recipes: Mushroom lamp; food |
| Roast mushrooms `plants:fried_mushrooms` | 1 | recipe: Roast mushrooms | food; cures |
| Morels `plants:morel` | 0 | mow: Morels | food |
| Nettle leaves `plants:nettle_leaves` | 0 | mow: Nettle | into recipes: Green dye |
| Peas `plants:peas` | 0 | mow: Peas, Flowers | into recipes: Vegetable stew; grows: Peas; food |
| Puffball `plants:puffball` | 0 | mow: Giant puffball | food |
| Raspberry `plants:raspberry` | 0 | gather: Raspberry | into recipes: Pink dye of raspberries; food |
| Raspberry bush `plants:raspberry_bush` | 5 | dig out: Raspberry | plants: Raspberry |
| Rose hip `plants:rosehip` | 0 | gather: Rose hip | food |
| Rose hip bush `plants:rosehip_bush` | 5 | dig out: Rose hip | plants: Rose hip |
| Bush `plants:shrub_bush` | 5 | dig out: Bush | plants: Bush |
| Turnip seeds `plants:turnip_seeds` | 0 | mow: Turnip, Tall grass | grows: Turnip |
| Turnip `plants:turnip` | 0 | mow: Turnip | feeds_on: Hare; into recipes: Meat stew, Vegetable stew, Mushroom stew; food |
| Woad leaves `plants:woad_leaves` | 0 | mow: Woad | into recipes: Blue dye |
| Crystal `resources:crystal` | 2 | dig: Crystal | into recipes: Crystal pendant, Gold circlet; block: Crystal |
| Fiber `resources:fiber` | 0 | dig: Grass; mow: Grass, Cactus, Cattail, Clover, Fern, Tall grass, Herbs, Sedge, Madder, Shy mimosa, Monstera, Nettle, Reed | into recipes: Cord, Bandage, Campfire, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Sling, Torch, Woven pouch, Arrows, Grass bedding, Tallow candle, Bone-tipped arrows, Flower wreath |
| Cord `materials:cord` | 1 | recipe: Cord | mends: Fishing rod, Sling, Wooden bow, Stone hoe, Winter rod, Stone axe, Stone pickaxe, Stone scythe, Stone sickle, Stone sword; into recipes: Boundary post, Fence, Wicket, Gate, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fishing rod, Ladder, Sling, Live trap, Woven pouch, Workbench, Big chest, Wooden bow, Hood, Linen shirt, Kilt, Linen trousers, Drying rack, Smokehouse, Grass bedding, Fur sleeping bag, Canvas backpack, Bellows, Empty mushroom lamp, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Stone hoe, Ice pick, Winter rod, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Leather bag, Leather sling, Loom, Coarse cloth, Barrel, Hide on the wall, Brine tub, Door wreath, Wall shelf, Stone axe, Bell, Raft, Flint knife, Stone pickaxe, Wooden pickaxe, Amber pendant, Crystal pendant, Rain barrel, Rain catcher, Stone scythe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Stone sword, Tarred cloak, Watering can, Waterskin, Dye vat, Well, Bucket |
| Moss `plants:moss` | 0 | mow: Moss | into recipes: Bandage, Poultice |
| Bandage `plants:bandage` | 1 | recipe: Bandage | into recipes: Poultice; cures |
| Poultice `plants:poultice` | 2 | recipe: Poultice | cures |
| Peat `resources:peat` | 0 | dig: Peat | block: Peat; fuel |
| Salt `resources:salt` | 0 | dig: Salt; by-product: Boil sea water in a pot | into recipes: Salted meat, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish; block: Salt |
| Snow `resources:snow` | 0 | dig: Snow | into recipes: Snowman; block: Snow |
| Ice `resources:ice` | 2 | dig: Ice | block: Ice |
| Land `resources:dirt` | 0 | dig: Grass, Land, Mycelium, Moss, Garden bed, Wet garden bed, Trodden path, Scorched ground, Old burn, Overgrowing burn, Ash | into recipes: Bait; block: Land |
| Sand `resources:sand` | 0 | dig: Sand, Black sand | into recipes: Glass, Raw crucible; block: Sand |
| Clay `resources:clay` | 0 | dig: Clay | into recipes: Bloomery, Smokehouse, Fireplace, Forge, Kiln, Brick, Dutch stove, Raw pot, Raw crucible, Raw oil lamp, Roof tiles; block: Clay |
| Ammonite `materials:ammonite` | 2 | dig: Stone | station |
| Fossil bone `materials:fossil_bone` | 2 | dig: Stone | station |
| Leaf imprint `materials:leaf_fossil` | 2 | dig: Stone | station |
| Geode `materials:geode` | 2 | dig: Stone | station |
| Amber `materials:amber` | 0 | wash: Sand; dig: Peat, Sand, Clay | into recipes: Amber pendant; station |
| Seashell `materials:seashell` | 0 | wash: Sand; dig: Sand | into recipes: Shell beads |
| Feather `materials:feather` | 0 | dig: Grass | into recipes: Feather ornament |
| Chalk `materials:chalk` | 2 | dig: Stone | into recipes: White dye |
| Ochre `materials:ochre` | 0 | dig: Sand, Clay | into recipes: Ochre dye |
| Murex snail `materials:murex` | 0 | dig: Sand | into recipes: Purple dye |
| Stone `resources:stone` | 0 | dig: Scree, Stone, Deep rock, Basalt | mends: Ice pick; into recipes: Pebbles, Cut stone, Bloomery, Smokehouse, Fireplace, Forge, Ice pick, Kiln, Brine tub, Potter's wheel, Slate, Well; block: Stone |
| Flint `resources:flint` | 0 | dig: Land, Sand, Scree | mends: Stone hoe, Stone axe, Flint knife, Stone pickaxe, Stone scythe, Stone sickle, Flint spear, Stone sword; into recipes: Fishing rod, Arrows, Stone hoe, Winter rod, Stone axe, Flint knife, Stone pickaxe, Stone scythe, Stone sickle, Flint spear, Stone sword |
| Branch `resources:branch` | 0 | gather: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Cherry, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Oak, Palm, Pine, Poplar, Red maple, Rowan, Spruce, Willow, Blueberry, Currant, Juniper, Raspberry, Rose hip, Bush, Banana; melt: Snowman | mends: Wooden pickaxe, Wooden scythe, Wooden sword; into recipes: Campfire, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Wattle, Snowman, Boundary post, Fence, Wicket, Gate, Fishing rod, Ladder, Torch, Live trap, Workbench, Arrows, Drying rack, Roast meat, Stone hoe, Ice pick, Winter rod, Loom, Hide on the wall, Door wreath, Potter's wheel, Bone glue, Sundew glue, Stone axe, Bone-tipped arrows, Flint knife, Stone pickaxe, Wooden pickaxe, Rain catcher, Stone scythe, Wooden scythe, Wooden shovel, Stone sickle, Copper sickle, Iron sickle, Sign, Signpost, Snowshoes, Flint spear, Wooden sword, Stone sword, Hand quern, Tar torch; fuel |
| Log `resources:log` | 3 | fell: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Cherry, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Oak, Palm, Pine, Poplar, Red maple, Rowan, Spruce, Willow; dig: Log | into recipes: Log wall, Boundary post, Anvil, Charcoal, Tar, Planks, Raft, Well; block: Log; fuel |
| Roach `animals:roach` | 2 | fish: Roach | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup; food |
| Pike `animals:pike` | 2 | fish: Pike | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup; food |
| Salmon `animals:salmon` | 2 | fish: Salmon | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup; food |
| Cod `animals:cod` | 2 | fish: Cod | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup; food |
| Parrotfish `animals:parrotfish` | 2 | fish: Parrotfish | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup; food |
| Catfish `animals:catfish` | 2 | fish: Catfish | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup; food |
| Perch `animals:perch` | 2 | fish: Perch | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup; food |
| Roast fish `animals:roasted_fish` | 3 | recipe: Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish | food; cures |
| Log wall `materials:log_wall` | 4 | recipe: Log wall; dig: Log wall | block: Log wall |
| Wattle `materials:wattle` | 1 | recipe: Wattle; dig: Wattle | block: Wattle |
| Snowman `plants:snowman` | 5 | recipe: Snowman | station |
| Apple `plants:apple` | 0 | gather: Apple tree | food |
| Banana `plants:banana` | 0 | gather: Banana | food |
| Banana plant `plants:banana_bush` | 5 | dig out: Banana | plants: Banana |
| Cherries `plants:cherry` | 0 | gather: Cherry | food |
| Acorn `plants:acorn` | 0 | mow: Oak sapling; gather: Oak | into recipes: Roasted acorns, Brown dye; grows: Oak sapling |
| Coconut `plants:coconut` | 0 | gather: Palm | food |
| Rowan `plants:rowan` | 0 | gather: Rowan | food |
| Cone `plants:cone` | 0 | mow: Spruce sapling; gather: Pine, Spruce | grows: Spruce sapling; fuel |
| Boundary post `tools:boundary_post` | 4 | recipe: Boundary post | station |
| Fence `tools:fence` | 2 | recipe: Fence | station |
| Wicket `tools:wicket` | 2 | recipe: Wicket | station |
| Gate `tools:gate` | 2 | recipe: Gate | station |
| Straw hat `tools:fiber_hat` | 1 | recipe: Straw hat | — |
| Grass cape `tools:grass_cape` | 2 | recipe: Grass cape | — |
| Leg wraps `tools:leg_wraps` | 2 | recipe: Leg wraps | — |
| Bast shoes `tools:bast_shoes` | 2 | recipe: Bast shoes | — |
| Fiber tunic `tools:fiber_tunic` | 2 | recipe: Fiber tunic | — |
| Fishing rod `tools:fishing_rod` | 2 | recipe: Fishing rod | tool: fishing rod |
| Bait `tools:bait` | 1 | recipe: Bait | into recipes: Fishing rod, Winter rod |
| Ladder `tools:ladder` | 2 | recipe: Ladder | station |
| Sling `tools:cord_sling` | 2 | recipe: Sling | tool: sling |
| Pebbles `tools:sling_stone` | 1 | recipe: Pebbles | into recipes: Sling, Leather sling |
| Stairs `tools:stairs` | 0 | special source | station |
| Torch `tools:torch` | 1 | recipe: Torch | light |
| Live trap `tools:trap` | 2 | recipe: Live trap | stores things: 2 slots |
| Caught hare `tools:live_rabbit` | 0 | trap: Hare | — |
| Woven pouch `tools:wicker_bag` | 2 | recipe: Woven pouch | — |
| Workbench `tools:workbench` | 2 | recipe: Workbench | station of recipes: Cut stone, Big chest, Bloomery, Wooden bow, Arrows, Chest, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Door, Door 2×2, Door 2×3, Gate 3×3, Drying rack, Smokehouse, Plank of driftwood, Fireplace, Forge, Anvil, Bellows, Empty mushroom lamp, Hatch, Hatch 2×2, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Copper hoe, Ice auger, Copper ring, Kiln, Loom, Poncho, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Hide rug, Hide on the wall, Brine tub, Stone bench, Stone table, Stone bed, Dutch stove, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Stone axe, Planks, Copper axe, Bronze axe, Bell, Rowing boat, Composite bow, Bone-tipped arrows, Copper knife, Bronze knife, Lantern, Copper needle, Bronze needle, Stone pickaxe, Copper pickaxe, Bronze pickaxe, Rain barrel, Rain catcher, Stone scythe, Copper scythe, Bronze scythe, Wooden shovel, Copper shovel, Bronze shovel, Copper sickle, Wall board, Bronze spear, Stone sword, Copper sword, Bronze sword, Bread in a bowl, Framed flower, Hand quern, Tarred cloak, Watering can, Dye vat, Slate, Well, Bucket, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2; tools are mended here |
| Cut stone `materials:cut_stone` | 3 | recipe: Cut stone; dig: Cut stone | into recipes: Stone bench, Stone table, Stone bed, Hand quern; block: Cut stone |
| Big chest `tools:big_chest` | 5 | recipe: Big chest | stores things: 40 slots |
| Bloomery `tools:bloomery` | 5 | recipe: Bloomery | station of recipes: Bloom, Steel ingot; burns: put out and lit with fuel |
| Wooden bow `tools:wooden_bow` | 5 | recipe: Wooden bow | into recipes: Composite bow; tool: bow |
| Arrow `tools:arrow` | 3 | recipe: Arrows, Bone-tipped arrows | into recipes: Wooden bow, Composite bow |
| Chest `tools:chest` | 5 | recipe: Chest | stores things: 16 slots |
| Bandana `tools:bandana` | 7 | recipe: Bandana | — |
| Hood `tools:hood` | 7 | recipe: Hood | — |
| Linen shirt `tools:linen_shirt` | 7 | recipe: Linen shirt | — |
| Kilt `tools:kilt` | 7 | recipe: Kilt | — |
| Linen trousers `tools:linen_trousers` | 7 | recipe: Linen trousers | — |
| Door `tools:door` | 5 | recipe: Door | station |
| Door 2×2 `tools:door_2x2` | 5 | recipe: Door 2×2 | station |
| Door 2×3 `tools:door_2x3` | 5 | recipe: Door 2×3 | station |
| Gate 3×3 `tools:door_3x3` | 5 | recipe: Gate 3×3 | station |
| Drying rack `tools:drying_rack` | 3 | recipe: Drying rack | station of recipes: Jerky, Leather, Dried seaweed, Dried thyme, Dried mint, Dried fireweed |
| Small carcass `animals:small_carcass` | 0 | hunt: Wild cat, Crow, Duck, Fox, Black grouse, Hedgehog, Owl, Hare, Squirrel; spoil: Carcass | into recipes: Butcher a small carcass |
| Carcass `animals:carcass` | 0 | hunt: Bear, Boar, Deer, Wolf | into recipes: Butcher a carcass |
| Raw meat `animals:raw_meat` | 1 | recipe: Butcher a small carcass, Butcher a carcass | into recipes: Roast meat, Jerky, Salted meat, Smoked meat, Meat stew; food |
| Roast meat `animals:roasted_meat` | 2 | recipe: Roast meat | food; cures |
| Hide `animals:hide` | 1 | by-product: Butcher a small carcass, Butcher a carcass | into recipes: Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Hide rug, Hide on the wall, Snowshoes |
| Bone `animals:bone` | 1 | by-product: Butcher a small carcass, Butcher a carcass | into recipes: Bone amulet, Bone glue, Composite bow, Bone-tipped arrows, Bone needle |
| Fat `animals:fat` | 3 | by-product: Butcher a carcass | into recipes: Leather, Tallow candle |
| Jerky `animals:jerky` | 4 | recipe: Jerky | food; cures |
| Tooth `animals:tooth` | 3 | by-product: Butcher a carcass | into recipes: Tooth necklace |
| Salted meat `animals:salted_meat` | 2 | recipe: Salted meat | food; cures |
| Salted fish `animals:salted_fish` | 3 | recipe: Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish | food; cures |
| Smokehouse `animals:smokehouse` | 5 | recipe: Smokehouse | station of recipes: Smoked meat, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish; burns: put out and lit with fuel |
| Smoked meat `animals:smoked_meat` | 6 | recipe: Smoked meat | food; cures |
| Smoked fish `animals:smoked_fish` | 6 | recipe: Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish | food; cures |
| Leather `materials:leather` | 4 | recipe: Leather | mends: Leather sling; into recipes: Canvas backpack, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Composite bow, Rain catcher, Waterskin |
| Driftwood `resources:driftwood` | 0 | wash: Sand | into recipes: Plank of driftwood; fuel |
| Seaweed `resources:seaweed` | 0 | wash: Sand | into recipes: Dried seaweed; food |
| Dried seaweed `resources:dried_seaweed` | 4 | recipe: Dried seaweed | food |
| Grass bedding `tools:grass_mat` | 2 | recipe: Grass bedding | station |
| Fur sleeping bag `tools:fur_bedroll` | 4 | recipe: Fur sleeping bag | station |
| Tallow candle `tools:tallow_candle` | 4 | recipe: Tallow candle | into recipes: Candlestick; light |
| Canvas backpack `tools:canvas_backpack` | 7 | recipe: Canvas backpack | — |
| Fireplace `tools:fireplace` | 5 | recipe: Fireplace | station; burns: put out and lit with fuel; stands in for: Campfire |
| Forge `tools:forge` | 5 | recipe: Forge | station of recipes: Copper ingot, Glass, Iron ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Bronze ingot; burns: put out and lit with fuel |
| Glass `materials:glass` | 6 | recipe: Glass | into recipes: Empty mushroom lamp, Lantern, Compass, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 |
| Iron ore `materials:iron_ore` | 10 | dig: Iron ore | into recipes: Bloom |
| Bloom `materials:iron_bloom` | 11 | recipe: Bloom | into recipes: Iron ingot |
| Iron ingot `materials:iron_bar` | 12 | recipe: Iron ingot | mends: Iron hoe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword; into recipes: Anvil, Iron hoe, Iron chair, Iron bed, Safe, Dutch stove, Steel ingot, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick |
| Tin ore `materials:tin_ore` | 7 | dig: Tin ore | into recipes: Tin ingot |
| Tin ingot `materials:tin_bar` | 8 | recipe: Tin ingot | into recipes: Bronze ingot |
| Anvil `tools:anvil` | 13 | recipe: Anvil | station of recipes: Gold block, Platinum block, Silver block, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Compass, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron spear, Iron sword, Steel sword, Candlestick |
| Gold ore `materials:gold_ore` | 10 | dig: Gold ore | into recipes: Gold ingot |
| Gold ingot `materials:gold_bar` | 11 | recipe: Gold ingot | into recipes: Gold block, Gold ring, Gold circlet, Gold goblet |
| Gold block `materials:gold_block` | 14 | recipe: Gold block; dig: Gold block | block: Gold block |
| Platinum ore `materials:platinum_ore` | 10 | dig: Platinum ore | into recipes: Platinum ingot |
| Platinum ingot `materials:platinum_bar` | 11 | recipe: Platinum ingot | into recipes: Platinum block |
| Platinum block `materials:platinum_block` | 14 | recipe: Platinum block; dig: Platinum block | block: Platinum block |
| Silver ore `materials:silver_ore` | 10 | dig: Silver ore | into recipes: Silver ingot |
| Silver ingot `materials:silver_bar` | 11 | recipe: Silver ingot | into recipes: Silver block, Silver ring, Crystal pendant, Silver goblet |
| Silver block `materials:silver_block` | 14 | recipe: Silver block; dig: Silver block | block: Silver block |
| Bellows `tools:bellows` | 5 | recipe: Bellows | station |
| Mushroom lamp `tools:glow_lamp` | 8 | recipe: Mushroom lamp | light |
| Empty mushroom lamp `tools:glow_lamp_empty` | 7 | recipe: Empty mushroom lamp; spoil: Mushroom lamp | into recipes: Mushroom lamp |
| Hatch `tools:hatch` | 5 | recipe: Hatch | station |
| Hatch 2×2 `tools:hatch_2x2` | 5 | recipe: Hatch 2×2 | station |
| Fur hat `tools:fur_hat` | 4 | recipe: Fur hat | — |
| Fur coat `tools:fur_coat` | 5 | recipe: Fur coat | — |
| Leather trousers `tools:leather_trousers` | 5 | recipe: Leather trousers | — |
| Fur boots `tools:fur_boots` | 5 | recipe: Fur boots | — |
| Leather hat `tools:leather_hat` | 5 | recipe: Leather hat | — |
| Leather vest `tools:leather_vest` | 5 | recipe: Leather vest | — |
| Leather apron `tools:apron` | 5 | recipe: Leather apron | — |
| Sandals `tools:sandals` | 5 | recipe: Sandals | — |
| Moccasins `tools:moccasins` | 5 | recipe: Moccasins | — |
| High boots `tools:high_boots` | 5 | recipe: High boots | — |
| Stone hoe `tools:stone_hoe` | 2 | recipe: Stone hoe | tool: hoe |
| Copper hoe `tools:copper_hoe` | 7 | recipe: Copper hoe | tool: hoe |
| Iron hoe `tools:iron_hoe` | 14 | recipe: Iron hoe | tool: hoe |
| Ice pick `tools:ice_pick` | 2 | recipe: Ice pick | tool: ice pick |
| Ice auger `tools:ice_auger` | 7 | recipe: Ice auger | tool: ice pick |
| Winter rod `tools:winter_rod` | 2 | recipe: Winter rod | tool: fishing rod |
| Shell beads `tools:shell_beads` | 3 | recipe: Shell beads | — |
| Tooth necklace `tools:tooth_necklace` | 4 | recipe: Tooth necklace | — |
| Bone amulet `tools:bone_amulet` | 3 | recipe: Bone amulet | — |
| Braided bracelet `tools:bracelet` | 2 | recipe: Braided bracelet | — |
| Copper ring `tools:copper_ring` | 7 | recipe: Copper ring | — |
| Feather ornament `tools:hair_feather` | 2 | recipe: Feather ornament | — |
| Kiln `tools:kiln` | 3 | recipe: Kiln | station of recipes: Brick, Charcoal, Clay pot, Crucible, Tar, Oil lamp, Jug, Mugs, Flatbread, Roof tiles, Green roof tiles; burns: put out and lit with fuel |
| Leather bag `tools:leather_bag` | 5 | recipe: Leather bag | — |
| Leather sling `tools:leather_sling` | 5 | recipe: Leather sling | tool: sling |
| Loom `tools:loom` | 5 | recipe: Loom | station of recipes: Coarse cloth, Cloth from yarn, Linen cloth, Rug |
| Hare fluff `animals:rabbit_fluff` | 0 | shear: Hare | into recipes: Fluffy yarn |
| Fluffy yarn `animals:wool_yarn` | 1 | recipe: Fluffy yarn | into recipes: Cloth from yarn, Poncho |
| Poncho `animals:poncho` | 4 | recipe: Poncho | — |
| Flax seeds `plants:flax_seeds` | 0 | mow: Flax, Flax | grows: Flax |
| Flax stems `plants:flax_stalks` | 0 | mow: Flax, Flax | into recipes: Linen thread |
| Linen thread `plants:linen_thread` | 1 | recipe: Linen thread | into recipes: Linen cloth |
| Table `tools:table` | 5 | recipe: Table | station |
| Stool `tools:stool` | 5 | recipe: Stool | station |
| Bed `tools:wooden_bed` | 7 | recipe: Bed | station |
| Cupboard `tools:cupboard` | 5 | recipe: Cupboard | stores things: 24 slots |
| Wide cupboard `tools:wide_cupboard` | 5 | recipe: Wide cupboard | stores things: 48 slots |
| Barrel `tools:barrel` | 5 | recipe: Barrel | stores things: 8 slots |
| Rug `tools:rug` | 7 | recipe: Rug | station |
| Chair `tools:wooden_chair` | 5 | recipe: Chair | station |
| Iron chair `tools:iron_chair` | 14 | recipe: Iron chair | station |
| Bench `tools:wooden_bench` | 5 | recipe: Bench | station |
| Stone bench `tools:stone_bench` | 4 | recipe: Stone bench | station |
| Stone table `tools:stone_table` | 4 | recipe: Stone table | station |
| Stone bed `tools:stone_bed` | 7 | recipe: Stone bed | station |
| Iron bed `tools:iron_bed` | 14 | recipe: Iron bed | station |
| Safe `tools:iron_safe` | 14 | recipe: Safe | stores things: 24 slots |
| Hide rug `tools:hide_rug` | 3 | recipe: Hide rug | station |
| Hide on the wall `tools:wall_hide` | 3 | recipe: Hide on the wall | station |
| Brine tub `tools:brine_tub` | 5 | recipe: Brine tub | stores things: 8 slots |
| Dutch stove `tools:brick_stove` | 13 | recipe: Dutch stove | station; burns: put out and lit with fuel |
| Door wreath `tools:door_wreath` | 2 | recipe: Door wreath | — |
| Bookcase `tools:bookcase` | 5 | recipe: Bookcase | station |
| Wide bookcase `tools:wide_bookcase` | 5 | recipe: Wide bookcase | station |
| Wall shelf `tools:wall_shelf` | 5 | recipe: Wall shelf | station |
| Potter's wheel `tools:potters_wheel` | 5 | recipe: Potter's wheel | station of recipes: Raw pot, Raw crucible, Raw oil lamp |
| Raw pot `tools:raw_pot` | 6 | recipe: Raw pot | into recipes: Clay pot, Jug, Mugs |
| Clay pot `tools:pot` | 7 | recipe: Clay pot | into recipes: Vase of flowers; kept in the bag by recipes: Bone glue, Tar, Roasted acorns, Sundew glue, Primrose tea, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Boil sea water in a pot |
| Bone glue `materials:bone_glue` | 8 | recipe: Bone glue, Sundew glue | mends: Composite bow; into recipes: Composite bow |
| Raw crucible `materials:raw_crucible` | 6 | recipe: Raw crucible | into recipes: Crucible |
| Crucible `materials:crucible` | 7 | recipe: Crucible | kept in the bag by recipes: Bronze ingot, Steel ingot |
| Bronze ingot `materials:bronze_bar` | 9 | recipe: Bronze ingot | mends: Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword; into recipes: Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword |
| Steel ingot `materials:steel_bar` | 13 | recipe: Steel ingot | mends: Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword; into recipes: Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword |
| Tar `materials:tar` | 8 | recipe: Tar | into recipes: Rowing boat, Lantern, Tar torch, Tarred cloak; fuel |
| Roasted acorns `plants:roasted_acorns` | 8 | recipe: Roasted acorns | into recipes: Acorn flour; food; cures |
| Sundew leaves `plants:sundew` | 0 | mow: Sundew | into recipes: Sundew glue |
| Stone axe `tools:stone_axe` | 3 | recipe: Stone axe | tool: axe |
| Copper axe `tools:copper_axe` | 7 | recipe: Copper axe | tool: axe |
| Bronze axe `tools:bronze_axe` | 10 | recipe: Bronze axe | tool: axe |
| Iron axe `tools:iron_axe` | 14 | recipe: Iron axe | tool: axe |
| Steel axe `tools:steel_axe` | 14 | recipe: Steel axe | tool: axe |
| Bell `tools:bell` | 10 | recipe: Bell | station |
| Raft `tools:raft` | 4 | recipe: Raft | — |
| Rowing boat `tools:boat` | 9 | recipe: Rowing boat | — |
| Composite bow `tools:composite_bow` | 9 | recipe: Composite bow | tool: bow |
| Flint knife `tools:flint_knife` | 2 | recipe: Flint knife | tool: knife |
| Copper knife `tools:copper_knife` | 7 | recipe: Copper knife | tool: knife |
| Bronze knife `tools:bronze_knife` | 10 | recipe: Bronze knife | tool: knife |
| Iron knife `tools:iron_knife` | 14 | recipe: Iron knife | tool: knife |
| Steel knife `tools:steel_knife` | 14 | recipe: Steel knife | tool: knife |
| Lantern `tools:lantern` | 9 | recipe: Lantern; fill: Empty lantern | light |
| Empty lantern `tools:lantern_empty` | 9 | spoil: Lantern | — |
| Bone needle `tools:bone_needle` | 3 | recipe: Bone needle | tool: bone needle |
| Copper needle `tools:copper_needle` | 7 | recipe: Copper needle | tool: bone needle |
| Bronze needle `tools:bronze_needle` | 10 | recipe: Bronze needle | tool: bone needle |
| Iron needle `tools:iron_needle` | 14 | recipe: Iron needle | into recipes: Compass; tool: bone needle |
| Steel needle `tools:steel_needle` | 14 | recipe: Steel needle | tool: bone needle |
| Compass `tools:compass` | 15 | recipe: Compass | — |
| Oil lamp `tools:oil_lamp` | 7 | fill: Empty oil lamp | light |
| Empty oil lamp `tools:oil_lamp_empty` | 7 | recipe: Oil lamp; spoil: Oil lamp | — |
| Raw oil lamp `tools:raw_oil_lamp` | 6 | recipe: Raw oil lamp | into recipes: Oil lamp |
| Stone pickaxe `tools:stone_pickaxe` | 3 | recipe: Stone pickaxe | tool: pickaxe |
| Wooden pickaxe `tools:wooden_pickaxe` | 2 | recipe: Wooden pickaxe | tool: pickaxe |
| Copper pickaxe `tools:copper_pickaxe` | 7 | recipe: Copper pickaxe | tool: pickaxe |
| Bronze pickaxe `tools:bronze_pickaxe` | 10 | recipe: Bronze pickaxe | tool: pickaxe |
| Iron pickaxe `tools:iron_pickaxe` | 14 | recipe: Iron pickaxe | tool: pickaxe |
| Steel pickaxe `tools:steel_pickaxe` | 14 | recipe: Steel pickaxe | tool: pickaxe |
| Gold ring `tools:gold_ring` | 14 | recipe: Gold ring | — |
| Silver ring `tools:silver_ring` | 14 | recipe: Silver ring | — |
| Gold circlet `tools:gold_circlet` | 14 | recipe: Gold circlet | — |
| Amber pendant `tools:amber_pendant` | 3 | recipe: Amber pendant | — |
| Crystal pendant `tools:crystal_pendant` | 14 | recipe: Crystal pendant | — |
| Gold goblet `tools:gold_goblet` | 14 | recipe: Gold goblet | — |
| Silver goblet `tools:silver_goblet` | 14 | recipe: Silver goblet | — |
| Rain barrel `tools:rain_barrel` | 5 | recipe: Rain barrel | station |
| Rain catcher `tools:rain_catcher` | 5 | recipe: Rain catcher | station |
| Stone scythe `tools:stone_scythe` | 3 | recipe: Stone scythe | tool: scythe |
| Wooden scythe `tools:wooden_scythe` | 2 | recipe: Wooden scythe | tool: scythe |
| Copper scythe `tools:copper_scythe` | 7 | recipe: Copper scythe | tool: scythe |
| Bronze scythe `tools:bronze_scythe` | 10 | recipe: Bronze scythe | tool: scythe |
| Iron scythe `tools:iron_scythe` | 14 | recipe: Iron scythe | tool: scythe |
| Steel scythe `tools:steel_scythe` | 14 | recipe: Steel scythe | tool: scythe |
| Wooden shovel `tools:wooden_shovel` | 5 | recipe: Wooden shovel | tool: shovel |
| Copper shovel `tools:copper_shovel` | 7 | recipe: Copper shovel | tool: shovel |
| Bronze shovel `tools:bronze_shovel` | 10 | recipe: Bronze shovel | tool: shovel |
| Iron shovel `tools:iron_shovel` | 14 | recipe: Iron shovel | tool: shovel |
| Steel shovel `tools:steel_shovel` | 14 | recipe: Steel shovel | tool: shovel |
| Stone sickle `tools:stone_sickle` | 2 | recipe: Stone sickle | tool: sickle |
| Copper sickle `tools:copper_sickle` | 7 | recipe: Copper sickle | tool: sickle |
| Iron sickle `tools:iron_sickle` | 14 | recipe: Iron sickle | tool: sickle |
| Sign `tools:sign` | 5 | recipe: Sign | station |
| Signpost `tools:signpost` | 5 | recipe: Signpost | station |
| Wall board `tools:notice_board` | 5 | recipe: Wall board | station |
| Snowshoes `tools:snowshoes` | 2 | recipe: Snowshoes | — |
| Flint spear `tools:flint_spear` | 2 | recipe: Flint spear | tool: spear |
| Bronze spear `tools:bronze_spear` | 10 | recipe: Bronze spear | tool: spear |
| Iron spear `tools:iron_spear` | 14 | recipe: Iron spear | tool: spear |
| Wooden sword `tools:wooden_sword` | 2 | recipe: Wooden sword | tool: sword |
| Stone sword `tools:stone_sword` | 3 | recipe: Stone sword | tool: sword |
| Copper sword `tools:copper_sword` | 7 | recipe: Copper sword | tool: sword |
| Bronze sword `tools:bronze_sword` | 10 | recipe: Bronze sword | tool: sword |
| Iron sword `tools:iron_sword` | 14 | recipe: Iron sword | tool: sword |
| Steel sword `tools:steel_sword` | 14 | recipe: Steel sword | tool: sword |
| Jug `tools:table_jug` | 7 | recipe: Jug | — |
| Mugs `tools:table_cups` | 7 | recipe: Mugs | — |
| Bread in a bowl `tools:table_bread` | 5 | recipe: Bread in a bowl | — |
| Vase of flowers `tools:table_vase` | 8 | recipe: Vase of flowers | — |
| Candlestick `tools:table_candle` | 14 | recipe: Candlestick | — |
| Seed `plants:grain` | 0 | mow: Ears, Wheat | into recipes: Flour, Flour on the quern; grows: Wheat |
| Flour `plants:flour` | 1 | recipe: Flour, Flour on the quern, Acorn flour | into recipes: Flatbread |
| Flatbread `plants:flatbread` | 4 | recipe: Flatbread | into recipes: Bread in a bowl; food; cures |
| Evening primrose flowers `plants:evening_primrose` | 0 | mow: Evening primrose | into recipes: Primrose tea, Flower wreath, Framed flower, Vase of flowers, Yellow dye |
| Primrose tea `plants:primrose_tea` | 8 | recipe: Primrose tea | — |
| Flower wreath `plants:flower_wreath` | 1 | recipe: Flower wreath | — |
| Framed flower `plants:flower_frame` | 5 | recipe: Framed flower | station |
| Hand quern `plants:quern` | 5 | recipe: Hand quern | station of recipes: Flour on the quern, Acorn flour |
| Tar torch `tools:tar_torch` | 9 | recipe: Tar torch | light |
| Tarred cloak `tools:tarred_cloak` | 9 | recipe: Tarred cloak | — |
| Watering can `tools:watering_can` | 5 | recipe: Watering can; empty: Watering can with water | — |
| Watering can with water `tools:watering_can_full` | 5 | fill: Watering can | tool: watering can with water |
| Waterskin `tools:waterskin` | 5 | recipe: Waterskin; empty: Waterskin with water; by-product: Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew | — |
| Waterskin with water `tools:waterskin_full` | 5 | fill: Waterskin; recipe: Boil sea water, Boil sea water in a pot | into recipes: Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew |
| Waterskin with sea water `tools:waterskin_sea` | 5 | fill: Waterskin | into recipes: Boil sea water, Boil sea water in a pot |
| Meat stew `animals:meat_stew` | 8 | recipe: Meat stew | food; cures |
| Fish soup `animals:fish_soup` | 8 | recipe: Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup | food; cures |
| Black dye `plants:dye_black` | 8 | recipe: Black dye | — |
| Yellow dye `plants:dye_yellow` | 8 | recipe: Yellow dye | — |
| Pink dye `plants:dye_pink` | 8 | recipe: Pink dye, Pink dye of raspberries | — |
| Violet dye `plants:dye_violet` | 8 | recipe: Violet dye | — |
| Brown dye `plants:dye_brown` | 8 | recipe: Brown dye | — |
| White dye `plants:dye_white` | 8 | recipe: White dye | — |
| Grey dye `plants:dye_grey` | 8 | recipe: Grey dye | — |
| Green dye `plants:dye_green` | 8 | recipe: Green dye | into recipes: Green roof tiles |
| Ochre dye `plants:dye_ochre` | 8 | recipe: Ochre dye | — |
| Red dye `plants:dye_red` | 8 | recipe: Red dye | — |
| Blue dye `plants:dye_blue` | 8 | recipe: Blue dye | — |
| Purple dye `plants:dye_purple` | 8 | recipe: Purple dye | — |
| Ash `plants:ash` | 1 | left by fire: Campfire, Fireplace | kept in the bag by recipes: Dye vat; into recipes: Grey dye |
| Dye vat `plants:dye_vat` | 6 | recipe: Dye vat | station |
| Roof tiles `materials:roof_tiles` | 4 | recipe: Roof tiles; dig: Roof tiles | into recipes: Green roof tiles; block: Roof tiles |
| Slate `materials:roof_slate` | 3 | recipe: Slate; dig: Slate | block: Slate |
| Green roof tiles `materials:roof_green` | 9 | recipe: Green roof tiles; dig: Green roof tiles | block: Green roof tiles |
| Thyme sprigs `plants:thyme` | 0 | mow: Wild thyme | into recipes: Dried thyme |
| Mint sprigs `plants:mint` | 0 | mow: Mint | into recipes: Dried mint |
| Dried thyme `plants:dried_thyme` | 4 | recipe: Dried thyme | into recipes: Thyme tea |
| Dried mint `plants:dried_mint` | 4 | recipe: Dried mint | into recipes: Mint tea |
| Thyme tea `plants:thyme_tea` | 8 | recipe: Thyme tea | — |
| Mint tea `plants:mint_tea` | 8 | recipe: Mint tea | — |
| Fireweed leaves `plants:fireweed` | 0 | mow: Fireweed | into recipes: Dried fireweed |
| Dried fireweed `plants:dried_fireweed` | 4 | recipe: Dried fireweed | into recipes: Fireweed tea |
| Fireweed tea `plants:fireweed_tea` | 8 | recipe: Fireweed tea | cures |
| Vegetable stew `plants:vegetable_stew` | 8 | recipe: Vegetable stew | food; cures |
| Mushroom stew `plants:mushroom_stew` | 8 | recipe: Mushroom stew | food; cures |
| Well `tools:well` | 5 | recipe: Well | station |
| Bucket `tools:bucket` | 5 | recipe: Bucket; empty: Bucket of water | kept in the bag by recipes: Well |
| Bucket of water `tools:bucket_full` | 5 | fill: Bucket | — |
| Window `tools:window` | 7 | recipe: Window | station |
| Window 1×2 `tools:window_1x2` | 7 | recipe: Window 1×2 | station |
| Window 2×1 `tools:window_2x1` | 7 | recipe: Window 2×1 | station |
| Window 2×2 `tools:window_2x2` | 7 | recipe: Window 2×2 | station |
| Window 3×2 `tools:window_3x2` | 7 | recipe: Window 3×2 | station |

## Shared resources

Items that two recipes or more use up. Stands on it: everything made of it directly or further along the
chains (by the ways that give the depths), through stations and tools too.

| Resource | Used up by recipes | Stands on it |
|---|---|---|
| Brick `materials:brick` | Bloomery, Fireplace, Forge, Dutch stove | Bloomery, Fireplace, Forge, Dutch stove, Bloom, Steel ingot, Copper ingot, Glass, Tin ingot, Bronze ingot, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Lantern, Compass, Empty mushroom lamp, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick, Tin ore, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Mushroom lamp |
| Charcoal `materials:charcoal` | Snowman, Copper ingot, Glass, Bloom, Iron ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Bronze ingot, Steel ingot, Black dye | Snowman, Copper ingot, Glass, Black dye, Tin ingot, Bronze ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Lantern, Compass, Empty mushroom lamp, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Anvil, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Tin ore, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Mushroom lamp |
| Cloth `materials:cloth` | Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Bed, Rug, Stone bed, Iron chair, Iron bed, Tar torch, Tarred cloak | Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Bed, Rug, Stone bed, Tar torch, Tarred cloak, Iron chair, Iron bed |
| Copper ingot `materials:copper_bar` | Copper hoe, Ice auger, Copper ring, Bronze ingot, Copper axe, Copper knife, Lantern, Copper needle, Compass, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword | Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Lantern, Bronze ingot, Compass, Tin ore, Empty lantern, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Tin ingot, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Anvil, Dutch stove, Steel ingot, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword |
| Planks `materials:planks` | Big chest, Wooden bow, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Bellows, Hatch, Hatch 2×2, Copper hoe, Iron hoe, Ice auger, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Copper axe, Bronze axe, Iron axe, Steel axe, Bell, Rowing boat, Copper knife, Bronze knife, Iron knife, Steel knife, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Rain barrel, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Sign, Signpost, Wall board, Bronze spear, Iron spear, Copper sword, Bronze sword, Iron sword, Steel sword, Bread in a bowl, Framed flower, Hand quern, Watering can, Dye vat, Well, Bucket, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | Big chest, Wooden bow, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Bellows, Hatch, Hatch 2×2, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Rain barrel, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Watering can, Well, Bucket, Copper hoe, Ice auger, Bed, Copper axe, Copper knife, Copper pickaxe, Copper scythe, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Bronze axe, Bell, Bronze knife, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Rose hip bush, Bush, Banana plant, Madder root, Watering can with water, Bucket of water, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Composite bow, Smoked meat, Smoked fish, Cloth, Rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Tin ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Stone bed, Tar torch, Tarred cloak, Iron chair, Iron bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Bronze ingot, Iron ingot, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Oil lamp, Bone glue, Tar, Roasted acorns, Primrose tea, Vase of flowers, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Steel ingot, Bronze needle, Anvil, Dutch stove, Safe, Iron needle, Iron sickle, Candlestick, Lantern, Green roof tiles, Steel needle, Compass, Empty lantern |
| Carrot `plants:carrot` | Snowman, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Vegetable stew | Snowman, Meat stew, Fish soup, Vegetable stew |
| Mushroom `plants:mushroom` | Roast mushrooms, Mushroom stew | Roast mushrooms, Mushroom stew |
| Turnip `plants:turnip` | Meat stew, Vegetable stew, Mushroom stew | Meat stew, Vegetable stew, Mushroom stew |
| Crystal `resources:crystal` | Crystal pendant, Gold circlet | Crystal pendant, Gold circlet |
| Fiber `resources:fiber` | Cord, Bandage, Campfire, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Sling, Torch, Woven pouch, Arrows, Grass bedding, Tallow candle, Bone-tipped arrows, Flower wreath | Cord, Bandage, Straw hat, Flower wreath, Campfire, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Sling, Torch, Woven pouch, Grass bedding, Arrow, Tallow candle, Ash, Fence, Wicket, Gate, Fishing rod, Ladder, Live trap, Workbench, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Drying rack, Shell beads, Bone amulet, Hide on the wall, Stone axe, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Fur sleeping bag, Fur hat, Tooth necklace, Boundary post, Big chest, Wooden bow, Smokehouse, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Loom, Barrel, Brine tub, Wall shelf, Raft, Rain barrel, Rain catcher, Watering can, Waterskin, Well, Bucket, Cloth, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Empty mushroom lamp, Dye vat, Tarred cloak, Bell, Crystal pendant, Poultice, Candlestick, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Copper ore, Crystal, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Log, Watering can with water, Waterskin with water, Waterskin with sea water, Bucket of water, Grey dye, Composite bow, Bandana, Bed, Rug, Stone bed, Tar torch, Iron chair, Iron bed, Mushroom lamp, Roast fish, Salted fish, Smoked fish, Fish soup, Cut stone, Kiln, Hide rug, Slate, Planks, Poncho, Stone bench, Stone table, Bloomery, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Fireplace, Forge, Hatch, Hatch 2×2, Table, Stool, Cupboard, Wide cupboard, Chair, Bench, Bookcase, Wide bookcase, Potter's wheel, Wooden shovel, Wall board, Bread in a bowl, Framed flower, Hand quern, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Anvil, Dutch stove, Fat, Tooth, Bone needle, Copper ingot, Gold circlet, White dye, Jerky, Leather, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Log wall, Charcoal, Tar, Smoked meat, Meat stew, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Rose hip bush, Bush, Banana plant, Madder root, Tin ore, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Sign, Signpost, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Bronze ingot, Compass, Snowman, Glass, Tin ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Green roof tiles, Brick, Flatbread, Roof tiles, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Raw pot, Raw crucible, Raw oil lamp, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold goblet, Silver goblet, Iron sickle, Oil lamp, Bone glue, Roasted acorns, Primrose tea, Vase of flowers |
| Cord `materials:cord` | Boundary post, Fence, Wicket, Gate, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fishing rod, Ladder, Sling, Live trap, Woven pouch, Workbench, Big chest, Wooden bow, Hood, Linen shirt, Kilt, Linen trousers, Drying rack, Smokehouse, Grass bedding, Fur sleeping bag, Canvas backpack, Bellows, Empty mushroom lamp, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Stone hoe, Ice pick, Winter rod, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Leather bag, Leather sling, Loom, Coarse cloth, Barrel, Hide on the wall, Brine tub, Door wreath, Wall shelf, Stone axe, Bell, Raft, Flint knife, Stone pickaxe, Wooden pickaxe, Amber pendant, Crystal pendant, Rain barrel, Rain catcher, Stone scythe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Stone sword, Tarred cloak, Watering can, Waterskin, Dye vat, Well, Bucket | Fence, Wicket, Gate, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fishing rod, Ladder, Sling, Live trap, Woven pouch, Workbench, Grass bedding, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Drying rack, Shell beads, Bone amulet, Hide on the wall, Stone axe, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Fur sleeping bag, Fur hat, Tooth necklace, Boundary post, Big chest, Wooden bow, Smokehouse, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Loom, Barrel, Brine tub, Wall shelf, Raft, Rain barrel, Rain catcher, Watering can, Waterskin, Well, Bucket, Cloth, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Empty mushroom lamp, Dye vat, Tarred cloak, Bell, Crystal pendant, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Copper ore, Crystal, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Log, Watering can with water, Waterskin with water, Waterskin with sea water, Bucket of water, Composite bow, Bandana, Bed, Rug, Stone bed, Tar torch, Iron chair, Iron bed, Mushroom lamp, Roast fish, Salted fish, Smoked fish, Fish soup, Cut stone, Arrow, Kiln, Hide rug, Slate, Planks, Poncho, Stone bench, Stone table, Bloomery, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Fireplace, Forge, Hatch, Hatch 2×2, Table, Stool, Cupboard, Wide cupboard, Chair, Bench, Bookcase, Wide bookcase, Potter's wheel, Wooden shovel, Wall board, Bread in a bowl, Framed flower, Hand quern, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Anvil, Dutch stove, Fat, Tooth, Bone needle, Copper ingot, Gold circlet, White dye, Jerky, Leather, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Log wall, Charcoal, Tar, Smoked meat, Meat stew, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Rose hip bush, Bush, Banana plant, Madder root, Tin ore, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Sign, Signpost, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Tallow candle, Bronze ingot, Compass, Snowman, Glass, Tin ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Green roof tiles, Brick, Flatbread, Roof tiles, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Raw pot, Raw crucible, Raw oil lamp, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold goblet, Silver goblet, Iron sickle, Candlestick, Oil lamp, Bone glue, Roasted acorns, Primrose tea, Vase of flowers |
| Moss `plants:moss` | Bandage, Poultice | Bandage, Poultice |
| Salt `resources:salt` | Salted meat, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish | Salted meat, Salted fish |
| Sand `resources:sand` | Glass, Raw crucible | Glass, Raw crucible, Empty mushroom lamp, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Lantern, Compass, Crucible, Empty lantern, Mushroom lamp, Bronze ingot, Steel ingot, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Anvil, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick |
| Clay `resources:clay` | Bloomery, Smokehouse, Fireplace, Forge, Kiln, Brick, Dutch stove, Raw pot, Raw crucible, Raw oil lamp, Roof tiles | Kiln, Brick, Roof tiles, Bloomery, Smokehouse, Fireplace, Forge, Raw pot, Raw crucible, Raw oil lamp, Dutch stove, Green roof tiles, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Flatbread, Charcoal, Tar, Bloom, Steel ingot, Smoked meat, Smoked fish, Copper ingot, Glass, Tin ingot, Bronze ingot, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Oil lamp, Bone glue, Roasted acorns, Primrose tea, Vase of flowers, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Bread in a bowl, Snowman, Rowing boat, Lantern, Tar torch, Tarred cloak, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Compass, Empty mushroom lamp, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick, Empty lantern, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Composite bow, Mushroom lamp |
| Stone `resources:stone` | Pebbles, Cut stone, Bloomery, Smokehouse, Fireplace, Forge, Ice pick, Kiln, Brine tub, Potter's wheel, Slate, Well | Pebbles, Ice pick, Cut stone, Kiln, Slate, Bloomery, Smokehouse, Fireplace, Forge, Brine tub, Potter's wheel, Well, Stone bench, Stone table, Hand quern, Stone bed, Brick, Flatbread, Roof tiles, Charcoal, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Tar, Green roof tiles, Bloom, Steel ingot, Smoked meat, Smoked fish, Copper ingot, Glass, Tin ingot, Bronze ingot, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Raw pot, Raw crucible, Raw oil lamp, Oil lamp, Dutch stove, Bread in a bowl, Snowman, Black dye, Bone glue, Roasted acorns, Primrose tea, Vase of flowers, Meat stew, Fish soup, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Rowing boat, Lantern, Tar torch, Tarred cloak, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Compass, Empty mushroom lamp, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick, Empty lantern, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Composite bow, Mushroom lamp |
| Flint `resources:flint` | Fishing rod, Arrows, Stone hoe, Winter rod, Stone axe, Flint knife, Stone pickaxe, Stone scythe, Stone sickle, Flint spear, Stone sword | Fishing rod, Stone hoe, Winter rod, Flint knife, Stone sickle, Flint spear, Arrow, Stone axe, Stone pickaxe, Stone scythe, Stone sword, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Log, Roast fish, Salted fish, Smoked fish, Fish soup, Fat, Tooth, Shell beads, Bone amulet, Bone needle, Amber pendant, Tooth necklace, Planks, Log wall, Boundary post, Charcoal, Raft, Well, Tar, Anvil, Leather, Tallow candle, Big chest, Wooden bow, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Bellows, Hatch, Hatch 2×2, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Rain barrel, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Watering can, Bucket, Copper hoe, Ice auger, Bed, Copper axe, Copper knife, Copper pickaxe, Copper scythe, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Bronze axe, Bell, Bronze knife, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Snowman, Copper ingot, Glass, Black dye, Tin ingot, Bronze ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Lantern, Tar torch, Tarred cloak, Fur sleeping bag, Fur hat, Poncho, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Waterskin, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Rose hip bush, Bush, Banana plant, Madder root, Watering can with water, Bucket of water, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Empty lantern, Gold block, Platinum block, Silver block, Iron chair, Iron bed, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron sickle, Candlestick, Compass, Rain catcher, Composite bow, Waterskin with water, Waterskin with sea water, Copper ring, Copper needle, Copper sickle, Empty mushroom lamp, Bronze needle, Dutch stove, Smoked meat, Cloth, Rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Meat stew, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Mushroom lamp, Stone bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Green roof tiles, Oil lamp, Bone glue, Roasted acorns, Primrose tea, Vase of flowers |
| Branch `resources:branch` | Campfire, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Wattle, Snowman, Boundary post, Fence, Wicket, Gate, Fishing rod, Ladder, Torch, Live trap, Workbench, Arrows, Drying rack, Roast meat, Stone hoe, Ice pick, Winter rod, Loom, Hide on the wall, Door wreath, Potter's wheel, Bone glue, Sundew glue, Stone axe, Bone-tipped arrows, Flint knife, Stone pickaxe, Wooden pickaxe, Rain catcher, Stone scythe, Wooden scythe, Wooden shovel, Stone sickle, Copper sickle, Iron sickle, Sign, Signpost, Snowshoes, Flint spear, Wooden sword, Stone sword, Hand quern, Tar torch | Campfire, Wattle, Fence, Wicket, Gate, Fishing rod, Ladder, Torch, Live trap, Workbench, Roast meat, Stone hoe, Ice pick, Winter rod, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Arrow, Drying rack, Hide on the wall, Stone axe, Stone pickaxe, Stone scythe, Stone sword, Roast fish, Boundary post, Loom, Potter's wheel, Rain catcher, Wooden shovel, Sign, Signpost, Hand quern, Snowman, Copper sickle, Bone glue, Tar torch, Iron sickle, Ash, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Copper ore, Crystal, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Log, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Rose hip bush, Bush, Banana plant, Madder root, Composite bow, Grey dye, Salted fish, Smoked fish, Fish soup, Cut stone, Kiln, Hide rug, Slate, Planks, Fur hat, Poncho, Stone bench, Stone table, Big chest, Bloomery, Wooden bow, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Fireplace, Forge, Bellows, Hatch, Hatch 2×2, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Rain barrel, Wall board, Bread in a bowl, Framed flower, Watering can, Well, Bucket, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Empty mushroom lamp, Copper hoe, Ice auger, Copper ring, Bed, Stone bed, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Tarred cloak, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Anvil, Dutch stove, Fat, Tooth, Shell beads, Bone amulet, Bone needle, Amber pendant, Tooth necklace, Copper ingot, Crystal pendant, Gold circlet, White dye, Jerky, Leather, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Log wall, Charcoal, Raft, Tar, Cloth, Rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Watering can with water, Bucket of water, Tin ore, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Mushroom lamp, Tallow candle, Bronze ingot, Compass, Leather bag, Leather sling, Waterskin, Canvas backpack, Thyme tea, Mint tea, Fireweed tea, Glass, Black dye, Tin ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Iron chair, Iron bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Brick, Flatbread, Roof tiles, Green roof tiles, Smoked meat, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold goblet, Silver goblet, Candlestick, Fur sleeping bag, Waterskin with water, Waterskin with sea water, Oil lamp, Roasted acorns, Primrose tea, Vase of flowers, Meat stew, Yellow dye, Pink dye, Violet dye, Brown dye, Green dye, Ochre dye, Blue dye, Purple dye, Vegetable stew, Mushroom stew |
| Log `resources:log` | Log wall, Boundary post, Anvil, Charcoal, Tar, Planks, Raft, Well | Log wall, Boundary post, Charcoal, Raft, Well, Tar, Anvil, Snowman, Copper ingot, Glass, Black dye, Tin ingot, Bronze ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Rowing boat, Lantern, Tar torch, Tarred cloak, Empty lantern, Gold block, Platinum block, Silver block, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron spear, Iron sword, Steel sword, Candlestick, Compass, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Empty mushroom lamp, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Dutch stove, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Mushroom lamp |
| Roach `animals:roach` | Roast fish, Salted fish, Smoked fish, Fish soup | Roast fish, Salted fish, Smoked fish, Fish soup |
| Pike `animals:pike` | Roast fish, Salted fish, Smoked fish, Fish soup | — |
| Salmon `animals:salmon` | Roast fish, Salted fish, Smoked fish, Fish soup | — |
| Cod `animals:cod` | Roast fish, Salted fish, Smoked fish, Fish soup | — |
| Parrotfish `animals:parrotfish` | Roast fish, Salted fish, Smoked fish, Fish soup | — |
| Catfish `animals:catfish` | Roast fish, Salted fish, Smoked fish, Fish soup | — |
| Perch `animals:perch` | Roast fish, Salted fish, Smoked fish, Fish soup | — |
| Acorn `plants:acorn` | Roasted acorns, Brown dye | Roasted acorns, Brown dye |
| Bait `tools:bait` | Fishing rod, Winter rod | — |
| Pebbles `tools:sling_stone` | Sling, Leather sling | — |
| Cut stone `materials:cut_stone` | Stone bench, Stone table, Stone bed, Hand quern | Stone bench, Stone table, Hand quern, Stone bed |
| Arrow `tools:arrow` | Wooden bow, Composite bow | — |
| Raw meat `animals:raw_meat` | Roast meat, Jerky, Salted meat, Smoked meat, Meat stew | Roast meat, Salted meat, Jerky, Smoked meat, Meat stew |
| Hide `animals:hide` | Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Hide rug, Hide on the wall, Snowshoes | Snowshoes, Hide rug, Hide on the wall, Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Bellows, Leather trousers, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Canvas backpack, Composite bow, Waterskin with water, Waterskin with sea water, Dye vat, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Green roof tiles |
| Bone `animals:bone` | Bone amulet, Bone glue, Composite bow, Bone-tipped arrows, Bone needle | Bone amulet, Bone needle, Bone glue, Composite bow, Fur sleeping bag, Fur hat, Poncho, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Waterskin, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Tarred cloak, Waterskin with water, Waterskin with sea water, Dye vat, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Green roof tiles |
| Fat `animals:fat` | Leather, Tallow candle | Leather, Tallow candle, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Canvas backpack, Composite bow, Candlestick, Waterskin with water, Waterskin with sea water, Dye vat, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Green roof tiles |
| Leather `materials:leather` | Canvas backpack, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Composite bow, Rain catcher, Waterskin | Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Canvas backpack, Composite bow, Waterskin with water, Waterskin with sea water, Dye vat, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Green roof tiles |
| Glass `materials:glass` | Empty mushroom lamp, Lantern, Compass, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | Empty mushroom lamp, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Lantern, Compass, Empty lantern, Mushroom lamp |
| Iron ingot `materials:iron_bar` | Anvil, Iron hoe, Iron chair, Iron bed, Safe, Dutch stove, Steel ingot, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick | Anvil, Dutch stove, Steel ingot, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Compass, Gold block, Platinum block, Silver block, Gold ring, Silver ring, Crystal pendant, Gold circlet, Gold goblet, Silver goblet |
| Gold ingot `materials:gold_bar` | Gold block, Gold ring, Gold circlet, Gold goblet | Gold block, Gold ring, Gold circlet, Gold goblet |
| Silver ingot `materials:silver_bar` | Silver block, Silver ring, Crystal pendant, Silver goblet | Silver block, Silver ring, Crystal pendant, Silver goblet |
| Fluffy yarn `animals:wool_yarn` | Cloth from yarn, Poncho | Poncho |
| Raw pot `tools:raw_pot` | Clay pot, Jug, Mugs | Clay pot, Jug, Mugs, Bone glue, Tar, Roasted acorns, Primrose tea, Vase of flowers, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Composite bow, Rowing boat, Lantern, Tar torch, Tarred cloak, Green roof tiles, Empty lantern |
| Bronze ingot `materials:bronze_bar` | Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword | Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Anvil, Dutch stove, Steel ingot, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Compass |
| Steel ingot `materials:steel_bar` | Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword | Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword |
| Tar `materials:tar` | Rowing boat, Lantern, Tar torch, Tarred cloak | Rowing boat, Lantern, Tar torch, Tarred cloak, Empty lantern |
| Seed `plants:grain` | Flour, Flour on the quern | Flour, Flatbread, Bread in a bowl |
| Evening primrose flowers `plants:evening_primrose` | Primrose tea, Flower wreath, Framed flower, Vase of flowers, Yellow dye | Flower wreath, Framed flower, Primrose tea, Vase of flowers, Yellow dye |
| Waterskin with water `tools:waterskin_full` | Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew | Dye vat, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Green roof tiles |
| Waterskin with sea water `tools:waterskin_sea` | Boil sea water, Boil sea water in a pot | — |

## Tools and harvest

What the world gives by each action and what does it: the hands or a tool item (by the rules of `Tools`, the
same as in the game). What is the same for several records is one line.

### Cells

| What | Action | Gives | By |
|---|---|---|---|
| Land | dig | Land, Flint | hands, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Grass | dig | Land, Fiber, Feather | hands, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Grass | mow | Land, Fiber | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe |
| Stone | dig | Stone, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Brick | dig | Brick | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Copper ore | dig | Copper ore | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Cut stone | dig | Cut stone | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Gold block | dig | Gold block | Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Gold ore | dig | Gold ore | Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Iron ore | dig | Iron ore | Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Log wall | dig | Log wall | Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Planks | dig | Planks | Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Platinum block | dig | Platinum block | Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Platinum ore | dig | Platinum ore | Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Green roof tiles | dig | Green roof tiles | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Slate | dig | Slate | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Roof tiles | dig | Roof tiles | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Silver block | dig | Silver block | Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Silver ore | dig | Silver ore | Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Tin ore | dig | Tin ore | Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Wattle | dig | Wattle | hands, Fishing rod, Stone hoe, Copper hoe, Iron hoe, Ice pick, Ice auger, Winter rod, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword, Watering can with water |
| Log | dig | Log | Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Moss, Ash, Garden bed, Wet garden bed, Overgrowing burn, Mycelium, Old burn, Trodden path, Scorched ground | dig | Land | hands, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Moss, Mycelium | mow | Land | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe |
| Basalt, Deep rock | dig | Stone | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Black sand | dig | Sand | hands, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Clay | dig | Clay, Amber, Ochre | hands, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Crystal | dig | Crystal | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Ice | dig | Ice | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Peat | dig | Peat, Amber | hands, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Salt | dig | Salt | hands, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Sand | dig | Sand, Flint, Amber, Seashell, Ochre, Murex snail | hands, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Scree | dig | Stone, Flint | hands, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Snow | dig | Snow | hands, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |

### Trees

| What | Action | Gives | By |
|---|---|---|---|
| Acacia, Apple tree, Birch, Bird cherry, Ceiba, Cherry, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Oak, Palm, Pine, Poplar, Red maple, Rowan, Spruce, Willow | fell | Log | Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Acacia, Birch, Bird cherry, Ceiba, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Poplar, Red maple, Willow | gather | Branch | hands |
| Apple tree | gather | Apple, Branch | hands |
| Cherry | gather | Branch, Cherries | hands |
| Oak | gather | Acorn, Branch | hands |
| Palm | gather | Coconut, Branch | hands |
| Pine, Spruce | gather | Cone, Branch | hands |
| Rowan | gather | Rowan, Branch | hands |

### Bushes

| What | Action | Gives | By |
|---|---|---|---|
| Banana | dig out | Banana plant | Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Banana | gather | Banana, Branch | hands |
| Blueberry | dig out | Blueberry bush | Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Blueberry | gather | Blueberry, Branch | hands |
| Currant | dig out | Currant bush | Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Currant | gather | Currant, Branch | hands |
| Juniper | dig out | Juniper bush | Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Juniper, Bush | gather | Branch | hands |
| Raspberry | dig out | Raspberry bush | Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Raspberry | gather | Raspberry, Branch | hands |
| Rose hip | dig out | Rose hip bush | Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Rose hip | gather | Rose hip, Branch | hands |
| Bush | dig out | Bush | Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |

### Plants

| What | Action | Gives | By |
|---|---|---|---|
| Cactus | mow | Fiber, Prickly pear fruit | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Carrot | mow | Carrot, Carrot seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Cattail, Clover, Fern, Madder, Shy mimosa, Monstera, Reed, Sedge | mow | Fiber | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Cranberry | mow | Cranberry | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Ears, Wheat | mow | Seed | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Evening primrose | mow | Evening primrose flowers | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Fireweed | mow | Fireweed leaves | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Flax, Flax | mow | Flax stems, Flax seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Flowers | mow | Herb seeds, Peas | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Glowing mushrooms | mow | Glowing mushroom | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Herbs | mow | Fiber, Carrot seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Madder | dig out | Madder root | Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Mint | mow | Mint sprigs | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Morels | mow | Morels | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Moss | mow | Moss | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Mushrooms | mow | Mushroom | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Nettle | mow | Fiber, Nettle leaves | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Oak sapling | mow | Acorn | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Peas | mow | Peas | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant puffball | mow | Puffball | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Spruce sapling | mow | Cone | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Sundew | mow | Sundew leaves | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Tall grass | mow | Fiber, Turnip seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Wild thyme | mow | Thyme sprigs | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Grass | mow | Herb seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe |
| Turnip | mow | Turnip, Turnip seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Woad | mow | Woad leaves | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |

## Stations

| Station | Class | Depth | Recipes | Also |
|---|---|---|---|---|
| Hands, no station | — | 0 | Cord, Bandage, Campfire, Log wall, Wattle, Snowman, Boundary post, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fishing rod, Bait, Ladder, Sling, Pebbles, Torch, Live trap, Woven pouch, Workbench, Butcher a small carcass, Butcher a carcass, Salted meat, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Grass bedding, Fur sleeping bag, Tallow candle, Canvas backpack, Mushroom lamp, Stone hoe, Ice pick, Winter rod, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Leather bag, Leather sling, Fluffy yarn, Linen thread, Door wreath, Raft, Flint knife, Bone needle, Wooden pickaxe, Amber pendant, Wooden scythe, Stone sickle, Sign, Signpost, Snowshoes, Flint spear, Wooden sword, Flour, Flower wreath, Vase of flowers, Tar torch, Waterskin | — |
| Campfire `core:campfire` | `campfire` | 0 | Roast mushrooms, Poultice, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast meat, Bone glue, Roasted acorns, Sundew glue, Primrose tea, Boil sea water, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Boil sea water in a pot | burns: put out and lit with fuel |
| Workbench `tools:workbench` | `workbench` | 2 | Cut stone, Big chest, Bloomery, Wooden bow, Arrows, Chest, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Door, Door 2×2, Door 2×3, Gate 3×3, Drying rack, Smokehouse, Plank of driftwood, Fireplace, Forge, Anvil, Bellows, Empty mushroom lamp, Hatch, Hatch 2×2, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Copper hoe, Ice auger, Copper ring, Kiln, Loom, Poncho, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Hide rug, Hide on the wall, Brine tub, Stone bench, Stone table, Stone bed, Dutch stove, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Stone axe, Planks, Copper axe, Bronze axe, Bell, Rowing boat, Composite bow, Bone-tipped arrows, Copper knife, Bronze knife, Lantern, Copper needle, Bronze needle, Stone pickaxe, Copper pickaxe, Bronze pickaxe, Rain barrel, Rain catcher, Stone scythe, Copper scythe, Bronze scythe, Wooden shovel, Copper shovel, Bronze shovel, Copper sickle, Wall board, Bronze spear, Stone sword, Copper sword, Bronze sword, Bread in a bowl, Framed flower, Hand quern, Tarred cloak, Watering can, Dye vat, Slate, Well, Bucket, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | tools are mended here |
| Bloomery `tools:bloomery` | `bloomery` | 5 | Bloom, Steel ingot | burns: put out and lit with fuel |
| Drying rack `tools:drying_rack` | `drying_rack` | 3 | Jerky, Leather, Dried seaweed, Dried thyme, Dried mint, Dried fireweed | — |
| Smokehouse `animals:smokehouse` | `smokehouse` | 5 | Smoked meat, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish | burns: put out and lit with fuel |
| Fireplace `tools:fireplace` | `fireplace` | 5 | — | burns: put out and lit with fuel; stands in for: Campfire |
| Forge `tools:forge` | `forge` | 5 | Copper ingot, Glass, Iron ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Bronze ingot | burns: put out and lit with fuel |
| Anvil `tools:anvil` | `anvil` | 13 | Gold block, Platinum block, Silver block, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Compass, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron spear, Iron sword, Steel sword, Candlestick | — |
| Bellows `tools:bellows` | `bellows` | 5 | — | — |
| Kiln `tools:kiln` | `kiln` | 3 | Brick, Charcoal, Clay pot, Crucible, Tar, Oil lamp, Jug, Mugs, Flatbread, Roof tiles, Green roof tiles | burns: put out and lit with fuel |
| Loom `tools:loom` | `loom` | 5 | Coarse cloth, Cloth from yarn, Linen cloth, Rug | — |
| Dutch stove `tools:brick_stove` | `brick_stove` | 13 | — | burns: put out and lit with fuel |
| Potter's wheel `tools:potters_wheel` | `potters_wheel` | 5 | Raw pot, Raw crucible, Raw oil lamp | — |
| Bell `tools:bell` | `bell` | 10 | — | — |
| Rain barrel `tools:rain_barrel` | `rain_barrel` | 5 | — | — |
| Rain catcher `tools:rain_catcher` | `rain_catcher` | 5 | — | — |
| Hand quern `plants:quern` | `quern` | 5 | Flour on the quern, Acorn flour | — |
| Dye vat `plants:dye_vat` | `dye_vat` | 6 | — | — |
| Well `tools:well` | `well` | 5 | — | — |

## Chains

What each thing made comes of, by the ways that give it its depth: raw, what the world and the start give;
intermediate, things made on the way; stations and tools, those this way cannot do without.

| Thing made | Depth | Raw | Intermediate | Stations | Tools |
|---|---|---|---|---|---|
| Bone `animals:bone` | 1 | Small carcass | — | — | — |
| Hide `animals:hide` | 1 | Small carcass | — | — | — |
| Raw meat `animals:raw_meat` | 1 | Small carcass | — | — | — |
| Fluffy yarn `animals:wool_yarn` | 1 | Hare fluff | — | — | — |
| Campfire `core:campfire` | 1 | Branch, Fiber | — | — | — |
| Cord `materials:cord` | 1 | Fiber | — | — | — |
| Wattle `materials:wattle` | 1 | Branch | — | — | — |
| Bandage `plants:bandage` | 1 | Moss, Fiber | — | — | — |
| Flour `plants:flour` | 1 | Seed | — | — | — |
| Flower wreath `plants:flower_wreath` | 1 | Evening primrose flowers, Fiber | — | — | — |
| Roast mushrooms `plants:fried_mushrooms` | 1 | Mushroom | — | — | — |
| Linen thread `plants:linen_thread` | 1 | Flax stems | — | — | — |
| Bait `tools:bait` | 1 | Land | — | — | — |
| Straw hat `tools:fiber_hat` | 1 | Fiber | — | — | — |
| Pebbles `tools:sling_stone` | 1 | Stone | — | — | — |
| Torch `tools:torch` | 1 | Branch, Fiber | — | — | — |
| Roast meat `animals:roasted_meat` | 2 | Branch, Small carcass | Raw meat | — | — |
| Salted meat `animals:salted_meat` | 2 | Salt, Small carcass | Raw meat | — | — |
| Poultice `plants:poultice` | 2 | Moss, Fiber | Bandage | — | — |
| Bast shoes `tools:bast_shoes` | 2 | Fiber | Cord | — | — |
| Braided bracelet `tools:bracelet` | 2 | Fiber | Cord | — | — |
| Sling `tools:cord_sling` | 2 | Fiber | Cord | — | — |
| Door wreath `tools:door_wreath` | 2 | Branch, Fiber | Cord | — | — |
| Fence `tools:fence` | 2 | Branch, Fiber | Cord | — | — |
| Fiber tunic `tools:fiber_tunic` | 2 | Fiber | Cord | — | — |
| Fishing rod `tools:fishing_rod` | 2 | Branch, Flint, Fiber | Cord | — | — |
| Flint knife `tools:flint_knife` | 2 | Flint, Branch, Fiber | Cord | — | — |
| Flint spear `tools:flint_spear` | 2 | Branch, Flint, Fiber | Cord | — | — |
| Gate `tools:gate` | 2 | Branch, Fiber | Cord | — | — |
| Grass cape `tools:grass_cape` | 2 | Fiber | Cord | — | — |
| Grass bedding `tools:grass_mat` | 2 | Fiber | Cord | — | — |
| Feather ornament `tools:hair_feather` | 2 | Feather, Fiber | Cord | — | — |
| Ice pick `tools:ice_pick` | 2 | Branch, Stone, Fiber | Cord | — | — |
| Ladder `tools:ladder` | 2 | Branch, Fiber | Cord | — | — |
| Leg wraps `tools:leg_wraps` | 2 | Fiber | Cord | — | — |
| Snowshoes `tools:snowshoes` | 2 | Branch, Small carcass, Fiber | Hide, Cord | — | — |
| Stone hoe `tools:stone_hoe` | 2 | Flint, Branch, Fiber | Cord | — | — |
| Stone sickle `tools:stone_sickle` | 2 | Flint, Branch, Fiber | Cord | — | — |
| Live trap `tools:trap` | 2 | Branch, Fiber | Cord | — | — |
| Woven pouch `tools:wicker_bag` | 2 | Fiber | Cord | — | — |
| Wicket `tools:wicket` | 2 | Branch, Fiber | Cord | — | — |
| Winter rod `tools:winter_rod` | 2 | Branch, Flint, Fiber | Cord | — | — |
| Wooden pickaxe `tools:wooden_pickaxe` | 2 | Branch, Fiber | Cord | — | — |
| Wooden scythe `tools:wooden_scythe` | 2 | Branch, Fiber | Cord | — | — |
| Wooden sword `tools:wooden_sword` | 2 | Branch, Fiber | Cord | — | — |
| Workbench `tools:workbench` | 2 | Branch, Fiber | Cord | — | — |
| Fat `animals:fat` | 3 | Carcass, Flint, Branch, Fiber | Cord | — | Flint knife |
| Roast fish `animals:roasted_fish` | 3 | Roach, Branch, Flint, Fiber | Cord | — | Fishing rod |
| Salted fish `animals:salted_fish` | 3 | Roach, Salt, Branch, Flint, Fiber | Cord | — | Fishing rod |
| Tooth `animals:tooth` | 3 | Carcass, Flint, Branch, Fiber | Cord | — | Flint knife |
| Cut stone `materials:cut_stone` | 3 | Stone, Branch, Fiber | Cord | Workbench | Wooden pickaxe |
| Slate `materials:roof_slate` | 3 | Stone, Branch, Fiber | Cord | Workbench | Wooden pickaxe |
| Amber pendant `tools:amber_pendant` | 3 | Fiber, Flint, Branch | Cord | Amber | Flint knife |
| Arrow `tools:arrow` | 3 | Branch, Flint, Fiber | Cord | Workbench | — |
| Bone amulet `tools:bone_amulet` | 3 | Small carcass, Fiber, Flint, Branch | Bone, Cord | — | Flint knife |
| Bone needle `tools:bone_needle` | 3 | Small carcass, Flint, Branch, Fiber | Bone, Cord | — | Flint knife |
| Drying rack `tools:drying_rack` | 3 | Branch, Fiber | Cord | Workbench | — |
| Hide rug `tools:hide_rug` | 3 | Small carcass, Branch, Fiber | Hide, Cord | Workbench | — |
| Kiln `tools:kiln` | 3 | Stone, Clay, Branch, Fiber | Cord | Workbench | — |
| Shell beads `tools:shell_beads` | 3 | Seashell, Fiber, Flint, Branch | Cord | — | Flint knife |
| Stone axe `tools:stone_axe` | 3 | Flint, Branch, Fiber | Cord | Workbench | — |
| Stone pickaxe `tools:stone_pickaxe` | 3 | Flint, Branch, Fiber | Cord | Workbench | — |
| Stone scythe `tools:stone_scythe` | 3 | Flint, Branch, Fiber | Cord | Workbench | — |
| Stone sword `tools:stone_sword` | 3 | Flint, Branch, Fiber | Cord | Workbench | — |
| Hide on the wall `tools:wall_hide` | 3 | Branch, Small carcass, Fiber | Hide, Cord | Workbench | — |
| Jerky `animals:jerky` | 4 | Small carcass, Branch, Fiber | Raw meat, Cord | Drying rack, Workbench | — |
| Poncho `animals:poncho` | 4 | Hare fluff, Branch, Fiber, Small carcass, Flint | Fluffy yarn, Cord, Bone | Workbench | Bone needle, Flint knife |
| Brick `materials:brick` | 4 | Clay, Stone, Branch, Fiber | Cord | Kiln, Workbench | — |
| Charcoal `materials:charcoal` | 4 | Log, Flint, Branch, Stone, Clay, Fiber | Cord | Kiln, Workbench | Stone axe |
| Leather `materials:leather` | 4 | Small carcass, Carcass, Branch, Flint, Fiber | Hide, Fat, Cord | Drying rack, Workbench | Flint knife |
| Log wall `materials:log_wall` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe |
| Planks `materials:planks` | 4 | Driftwood, Branch, Flint, Fiber | Cord | Workbench | Stone axe |
| Roof tiles `materials:roof_tiles` | 4 | Clay, Stone, Branch, Fiber | Cord | Kiln, Workbench | — |
| Dried fireweed `plants:dried_fireweed` | 4 | Fireweed leaves, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried mint `plants:dried_mint` | 4 | Mint sprigs, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried thyme `plants:dried_thyme` | 4 | Thyme sprigs, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Flatbread `plants:flatbread` | 4 | Seed, Stone, Clay, Branch, Fiber | Flour, Cord | Kiln, Workbench | — |
| Dried seaweed `resources:dried_seaweed` | 4 | Seaweed, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Boundary post `tools:boundary_post` | 4 | Log, Branch, Fiber, Flint | Cord | Workbench | Stone axe |
| Fur sleeping bag `tools:fur_bedroll` | 4 | Small carcass, Fiber, Flint, Branch | Hide, Cord, Bone | — | Bone needle, Flint knife |
| Fur hat `tools:fur_hat` | 4 | Small carcass, Fiber, Branch, Flint | Hide, Cord, Bone | Workbench | Bone needle, Flint knife |
| Raft `tools:raft` | 4 | Log, Fiber, Flint, Branch | Cord | Workbench | Stone axe |
| Stone bench `tools:stone_bench` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Stone table `tools:stone_table` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Tallow candle `tools:tallow_candle` | 4 | Fiber, Carcass, Flint, Branch | Fat, Cord | — | Flint knife |
| Tooth necklace `tools:tooth_necklace` | 4 | Carcass, Fiber, Flint, Branch | Tooth, Cord | — | Flint knife |
| Smokehouse `animals:smokehouse` | 5 | Stone, Clay, Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Framed flower `plants:flower_frame` | 5 | Evening primrose flowers, Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Hand quern `plants:quern` | 5 | Branch, Stone, Driftwood, Flint, Fiber | Cut stone, Planks, Cord | Workbench | Wooden pickaxe, Stone axe |
| Snowman `plants:snowman` | 5 | Snow, Branch, Carrot, Log, Flint, Stone, Clay, Fiber | Charcoal, Cord | Kiln, Workbench | Stone axe |
| Leather apron `tools:apron` | 5 | Fiber, Branch, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Barrel `tools:barrel` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Bellows `tools:bellows` | 5 | Driftwood, Fiber, Branch, Small carcass, Carcass, Flint | Leather, Planks, Cord, Hide, Fat | Workbench, Drying rack | Stone axe, Flint knife |
| Big chest `tools:big_chest` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Bloomery `tools:bloomery` | 5 | Clay, Stone, Branch, Fiber | Brick, Cord | Workbench, Kiln | — |
| Bookcase `tools:bookcase` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Brine tub `tools:brine_tub` | 5 | Stone, Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Bucket `tools:bucket` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Chest `tools:chest` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Cupboard `tools:cupboard` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Door `tools:door` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Door 2×2 `tools:door_2x2` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Door 2×3 `tools:door_2x3` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Gate 3×3 `tools:door_3x3` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Fireplace `tools:fireplace` | 5 | Stone, Clay, Branch, Fiber | Brick, Cord | Workbench, Kiln | — |
| Forge `tools:forge` | 5 | Stone, Clay, Branch, Fiber | Brick, Cord | Workbench, Kiln | — |
| Fur boots `tools:fur_boots` | 5 | Small carcass, Fiber, Branch, Carcass, Flint | Hide, Leather, Cord, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Fur coat `tools:fur_coat` | 5 | Small carcass, Fiber, Branch, Carcass, Flint | Hide, Leather, Cord, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Hatch `tools:hatch` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Hatch 2×2 `tools:hatch_2x2` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| High boots `tools:high_boots` | 5 | Fiber, Branch, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Leather bag `tools:leather_bag` | 5 | Fiber, Small carcass, Carcass, Branch, Flint | Leather, Cord, Hide, Fat, Bone | Drying rack, Workbench | Bone needle, Flint knife |
| Leather hat `tools:leather_hat` | 5 | Fiber, Branch, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Leather sling `tools:leather_sling` | 5 | Fiber, Small carcass, Carcass, Branch, Flint | Leather, Cord, Hide, Fat, Bone | Drying rack, Workbench | Bone needle, Flint knife |
| Leather trousers `tools:leather_trousers` | 5 | Fiber, Branch, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Leather vest `tools:leather_vest` | 5 | Fiber, Branch, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Loom `tools:loom` | 5 | Branch, Driftwood, Fiber, Flint | Planks, Cord | Workbench | Stone axe |
| Moccasins `tools:moccasins` | 5 | Fiber, Branch, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Wall board `tools:notice_board` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Potter's wheel `tools:potters_wheel` | 5 | Stone, Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Rain barrel `tools:rain_barrel` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Rain catcher `tools:rain_catcher` | 5 | Branch, Fiber, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat | Workbench, Drying rack | Flint knife |
| Sandals `tools:sandals` | 5 | Fiber, Branch, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Sign `tools:sign` | 5 | Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Signpost `tools:signpost` | 5 | Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Stool `tools:stool` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Table `tools:table` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Bread in a bowl `tools:table_bread` | 5 | Driftwood, Branch, Seed, Flint, Stone, Clay, Fiber | Planks, Flatbread, Flour, Cord | Workbench, Kiln | Stone axe |
| Wall shelf `tools:wall_shelf` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Watering can `tools:watering_can` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Waterskin `tools:waterskin` | 5 | Fiber, Small carcass, Carcass, Branch, Flint | Leather, Cord, Hide, Fat, Bone | Drying rack, Workbench | Bone needle, Flint knife |
| Well `tools:well` | 5 | Stone, Log, Driftwood, Fiber, Flint, Branch | Planks, Cord | Workbench | Stone axe |
| Wide bookcase `tools:wide_bookcase` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Wide cupboard `tools:wide_cupboard` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Bench `tools:wooden_bench` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Wooden bow `tools:wooden_bow` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Chair `tools:wooden_chair` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Wooden shovel `tools:wooden_shovel` | 5 | Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Smoked fish `animals:smoked_fish` | 6 | Roach, Branch, Flint, Stone, Clay, Fiber, Driftwood | Cord, Planks | Smokehouse, Workbench | Fishing rod, Stone axe |
| Smoked meat `animals:smoked_meat` | 6 | Small carcass, Stone, Clay, Driftwood, Fiber, Branch, Flint | Raw meat, Planks, Cord | Smokehouse, Workbench | Stone axe |
| Cloth `materials:cloth` | 6 | Fiber, Branch, Driftwood, Flint | Cord, Planks | Loom, Workbench | Stone axe |
| Copper ingot `materials:copper_bar` | 6 | Copper ore, Log, Branch, Stone, Clay, Fiber, Flint | Charcoal, Cord, Brick | Forge, Kiln, Workbench | Wooden pickaxe, Stone axe |
| Glass `materials:glass` | 6 | Sand, Log, Stone, Clay, Flint, Branch, Fiber | Charcoal, Brick, Cord | Forge, Kiln, Workbench | Stone axe |
| Raw crucible `materials:raw_crucible` | 6 | Clay, Sand, Stone, Branch, Driftwood, Flint, Fiber | Planks, Cord | Potter's wheel, Workbench | Stone axe |
| Dye vat `plants:dye_vat` | 6 | Waterskin with water, Driftwood, Fiber, Branch, Flint, Small carcass, Carcass | Planks, Cord, Waterskin, Leather, Hide, Fat, Bone | Workbench, Drying rack | Stone axe, Bone needle, Flint knife |
| Raw oil lamp `tools:raw_oil_lamp` | 6 | Clay, Stone, Branch, Driftwood, Flint, Fiber | Planks, Cord | Potter's wheel, Workbench | Stone axe |
| Raw pot `tools:raw_pot` | 6 | Clay, Stone, Branch, Driftwood, Flint, Fiber | Planks, Cord | Potter's wheel, Workbench | Stone axe |
| Crucible `materials:crucible` | 7 | Clay, Sand, Stone, Branch, Driftwood, Fiber, Flint | Raw crucible, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Bandana `tools:bandana` | 7 | Branch, Fiber, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Canvas backpack `tools:canvas_backpack` | 7 | Fiber, Small carcass, Carcass, Branch, Flint, Driftwood | Cloth, Leather, Cord, Hide, Fat, Bone, Planks | Loom, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Copper axe `tools:copper_axe` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper hoe `tools:copper_hoe` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper knife `tools:copper_knife` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper needle `tools:copper_needle` | 7 | Copper ore, Branch, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper pickaxe `tools:copper_pickaxe` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper ring `tools:copper_ring` | 7 | Copper ore, Branch, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper scythe `tools:copper_scythe` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper shovel `tools:copper_shovel` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper sickle `tools:copper_sickle` | 7 | Branch, Copper ore, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper sword `tools:copper_sword` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Empty mushroom lamp `tools:glow_lamp_empty` | 7 | Sand, Fiber, Branch, Log, Stone, Clay, Flint | Glass, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Stone axe |
| Hood `tools:hood` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Ice auger `tools:ice_auger` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Kilt `tools:kilt` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Linen shirt `tools:linen_shirt` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Linen trousers `tools:linen_trousers` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Empty oil lamp `tools:oil_lamp_empty` | 7 | Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw oil lamp, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Clay pot `tools:pot` | 7 | Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Rug `tools:rug` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Loom, Workbench | Stone axe |
| Stone bed `tools:stone_bed` | 7 | Stone, Branch, Fiber, Driftwood, Flint | Cut stone, Cloth, Cord, Planks | Workbench, Loom | Wooden pickaxe, Stone axe |
| Mugs `tools:table_cups` | 7 | Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Jug `tools:table_jug` | 7 | Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Window `tools:window` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 1×2 `tools:window_1x2` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 2×1 `tools:window_2x1` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 2×2 `tools:window_2x2` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 3×2 `tools:window_3x2` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Bed `tools:wooden_bed` | 7 | Driftwood, Branch, Fiber, Flint | Planks, Cloth, Cord | Workbench, Loom | Stone axe |
| Fish soup `animals:fish_soup` | 8 | Roach, Carrot, Waterskin with water, Branch, Flint, Clay, Fiber, Stone, Small carcass, Carcass, Driftwood | Clay pot, Waterskin, Raw pot, Cord, Leather, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Fishing rod, Bone needle, Flint knife, Stone axe |
| Meat stew `animals:meat_stew` | 8 | Turnip, Carrot, Waterskin with water, Small carcass, Clay, Fiber, Stone, Carcass, Branch, Flint, Driftwood | Raw meat, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Bone glue `materials:bone_glue` | 8 | Branch, Small carcass, Clay, Stone, Driftwood, Fiber, Flint | Bone, Clay pot, Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Tar `materials:tar` | 8 | Log, Flint, Branch, Stone, Clay, Fiber, Driftwood | Clay pot, Raw pot, Cord, Planks | Kiln, Workbench, Potter's wheel | Stone axe |
| Tin ingot `materials:tin_bar` | 8 | Tin ore, Log, Stone, Clay, Copper ore, Driftwood, Flint, Branch, Fiber | Charcoal, Copper ingot, Planks, Brick, Cord | Forge, Kiln, Workbench | Copper pickaxe, Stone axe, Wooden pickaxe |
| Black dye `plants:dye_black` | 8 | Waterskin with water, Log, Clay, Flint, Branch, Stone, Fiber, Small carcass, Carcass, Driftwood | Charcoal, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Workbench, Drying rack | Stone axe, Bone needle, Flint knife |
| Blue dye `plants:dye_blue` | 8 | Woad leaves, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Brown dye `plants:dye_brown` | 8 | Acorn, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Green dye `plants:dye_green` | 8 | Nettle leaves, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Grey dye `plants:dye_grey` | 8 | Ash, Waterskin with water, Branch, Fiber, Clay, Stone, Small carcass, Carcass, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Campfire, Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Ochre dye `plants:dye_ochre` | 8 | Ochre, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Pink dye `plants:dye_pink` | 8 | Cranberry, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Purple dye `plants:dye_purple` | 8 | Murex snail, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Red dye `plants:dye_red` | 8 | Madder root, Waterskin with water, Branch, Clay, Driftwood, Fiber, Stone, Small carcass, Carcass, Flint | Clay pot, Waterskin, Raw pot, Planks, Leather, Cord, Hide, Fat, Bone | Kiln, Workbench, Potter's wheel, Drying rack | Wooden shovel, Bone needle, Stone axe, Flint knife |
| Violet dye `plants:dye_violet` | 8 | Blueberry, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| White dye `plants:dye_white` | 8 | Chalk, Waterskin with water, Branch, Clay, Fiber, Stone, Small carcass, Carcass, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Cord, Leather, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Wooden pickaxe, Bone needle, Flint knife, Stone axe |
| Yellow dye `plants:dye_yellow` | 8 | Evening primrose flowers, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Fireweed tea `plants:fireweed_tea` | 8 | Waterskin with water, Fireweed leaves, Clay, Branch, Fiber, Stone, Small carcass, Carcass, Flint, Driftwood | Dried fireweed, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Drying rack, Kiln, Potter's wheel, Workbench | Bone needle, Flint knife, Stone axe |
| Mint tea `plants:mint_tea` | 8 | Waterskin with water, Mint sprigs, Clay, Branch, Fiber, Stone, Small carcass, Carcass, Flint, Driftwood | Dried mint, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Drying rack, Kiln, Potter's wheel, Workbench | Bone needle, Flint knife, Stone axe |
| Mushroom stew `plants:mushroom_stew` | 8 | Mushroom, Turnip, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Primrose tea `plants:primrose_tea` | 8 | Evening primrose flowers, Clay, Stone, Branch, Driftwood, Fiber, Flint | Clay pot, Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Roasted acorns `plants:roasted_acorns` | 8 | Acorn, Clay, Stone, Branch, Driftwood, Fiber, Flint | Clay pot, Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Thyme tea `plants:thyme_tea` | 8 | Waterskin with water, Thyme sprigs, Clay, Branch, Fiber, Stone, Small carcass, Carcass, Flint, Driftwood | Dried thyme, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Drying rack, Kiln, Potter's wheel, Workbench | Bone needle, Flint knife, Stone axe |
| Vegetable stew `plants:vegetable_stew` | 8 | Turnip, Carrot, Peas, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Mushroom lamp `tools:glow_lamp` | 8 | Glowing mushroom, Sand, Fiber, Branch, Log, Stone, Clay, Flint | Empty mushroom lamp, Glass, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Stone axe |
| Vase of flowers `tools:table_vase` | 8 | Evening primrose flowers, Clay, Stone, Branch, Driftwood, Fiber, Flint | Clay pot, Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Bronze ingot `materials:bronze_bar` | 9 | Copper ore, Tin ore, Log, Stone, Clay, Sand, Branch, Flint, Fiber, Driftwood | Copper ingot, Tin ingot, Charcoal, Crucible, Raw crucible, Brick, Cord, Planks | Forge, Kiln, Workbench, Potter's wheel | Wooden pickaxe, Copper pickaxe, Stone axe |
| Green roof tiles `materials:roof_green` | 9 | Clay, Nettle leaves, Waterskin with water, Stone, Branch, Fiber, Small carcass, Carcass, Flint, Driftwood | Roof tiles, Green dye, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Workbench, Potter's wheel, Drying rack | Bone needle, Flint knife, Stone axe |
| Rowing boat `tools:boat` | 9 | Driftwood, Log, Branch, Flint, Stone, Clay, Fiber | Planks, Tar, Clay pot, Cord, Raw pot | Workbench, Kiln, Potter's wheel | Stone axe |
| Composite bow `tools:composite_bow` | 9 | Small carcass, Branch, Driftwood, Fiber, Carcass, Clay, Flint, Stone | Bone, Bone glue, Leather, Planks, Cord, Clay pot, Hide, Fat, Raw pot | Workbench, Drying rack, Kiln, Potter's wheel | Wooden bow, Stone axe, Flint knife |
| Lantern `tools:lantern` | 9 | Sand, Copper ore, Log, Branch, Stone, Clay, Flint, Fiber, Driftwood | Glass, Copper ingot, Tar, Charcoal, Clay pot, Cord, Raw pot, Brick, Planks | Workbench, Forge, Kiln, Potter's wheel | Wooden pickaxe, Stone axe |
| Tar torch `tools:tar_torch` | 9 | Branch, Log, Fiber, Flint, Stone, Clay, Driftwood | Cloth, Tar, Cord, Clay pot, Raw pot, Planks | Loom, Kiln, Workbench, Potter's wheel | Stone axe |
| Tarred cloak `tools:tarred_cloak` | 9 | Log, Fiber, Branch, Flint, Stone, Clay, Small carcass, Driftwood | Cloth, Tar, Cord, Clay pot, Bone, Raw pot, Planks | Workbench, Loom, Kiln, Potter's wheel | Bone needle, Stone axe, Flint knife |
| Bell `tools:bell` | 10 | Driftwood, Fiber, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Sand | Bronze ingot, Planks, Cord, Copper ingot, Tin ingot, Charcoal, Crucible, Raw crucible, Brick | Workbench, Forge, Kiln, Potter's wheel | Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze axe `tools:bronze_axe` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Crucible, Cord, Raw crucible, Brick | Workbench, Forge, Kiln, Potter's wheel | Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze knife `tools:bronze_knife` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Crucible, Cord, Raw crucible, Brick | Workbench, Forge, Kiln, Potter's wheel | Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze needle `tools:bronze_needle` | 10 | Branch, Copper ore, Tin ore, Log, Stone, Clay, Fiber, Sand, Flint, Driftwood | Bronze ingot, Copper ingot, Tin ingot, Charcoal, Crucible, Cord, Raw crucible, Brick, Planks | Workbench, Forge, Kiln, Potter's wheel | Wooden pickaxe, Copper pickaxe, Stone axe |
| Bronze pickaxe `tools:bronze_pickaxe` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Crucible, Cord, Raw crucible, Brick | Workbench, Forge, Kiln, Potter's wheel | Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze scythe `tools:bronze_scythe` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Crucible, Cord, Raw crucible, Brick | Workbench, Forge, Kiln, Potter's wheel | Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze shovel `tools:bronze_shovel` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Crucible, Cord, Raw crucible, Brick | Workbench, Forge, Kiln, Potter's wheel | Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze spear `tools:bronze_spear` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Crucible, Cord, Raw crucible, Brick | Workbench, Forge, Kiln, Potter's wheel | Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze sword `tools:bronze_sword` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Crucible, Cord, Raw crucible, Brick | Workbench, Forge, Kiln, Potter's wheel | Stone axe, Wooden pickaxe, Copper pickaxe |
| Gold ingot `materials:gold_bar` | 11 | Gold ore, Log, Stone, Clay, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Crucible, Cord, Raw crucible | Forge, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bloom `materials:iron_bloom` | 11 | Iron ore, Log, Clay, Stone, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Crucible, Cord, Raw crucible | Bloomery, Kiln, Workbench, Forge, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Platinum ingot `materials:platinum_bar` | 11 | Platinum ore, Log, Stone, Clay, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Crucible, Cord, Raw crucible | Forge, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Silver ingot `materials:silver_bar` | 11 | Silver ore, Log, Stone, Clay, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Crucible, Cord, Raw crucible | Forge, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Iron ingot `materials:iron_bar` | 12 | Iron ore, Log, Stone, Clay, Flint, Branch, Driftwood, Fiber, Copper ore, Tin ore, Sand | Bloom, Charcoal, Brick, Bronze ingot, Planks, Cord, Copper ingot, Tin ingot, Crucible, Raw crucible | Forge, Bloomery, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Steel ingot `materials:steel_bar` | 13 | Log, Clay, Stone, Iron ore, Sand, Flint, Branch, Fiber, Driftwood, Copper ore, Tin ore | Iron ingot, Charcoal, Crucible, Bloom, Raw crucible, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot | Bloomery, Forge, Kiln, Workbench, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Anvil `tools:anvil` | 13 | Log, Flint, Branch, Iron ore, Stone, Clay, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Bloom, Charcoal, Cord, Brick, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Workbench, Forge, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Dutch stove `tools:brick_stove` | 13 | Clay, Branch, Iron ore, Log, Stone, Fiber, Flint, Driftwood, Copper ore, Tin ore, Sand | Brick, Iron ingot, Bloom, Charcoal, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Workbench, Kiln, Forge, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Gold block `materials:gold_block` | 14 | Gold ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Platinum block `materials:platinum_block` | 14 | Platinum ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Platinum ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Silver block `materials:silver_block` | 14 | Silver ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Silver ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Crystal pendant `tools:crystal_pendant` | 14 | Crystal, Silver ore, Fiber, Branch, Log, Stone, Clay, Flint, Driftwood, Iron ore, Copper ore, Tin ore, Sand | Silver ingot, Cord, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Wooden pickaxe, Bronze pickaxe, Stone axe, Copper pickaxe |
| Gold circlet `tools:gold_circlet` | 14 | Crystal, Gold ore, Branch, Log, Stone, Clay, Fiber, Flint, Driftwood, Iron ore, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Cord, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Wooden pickaxe, Bronze pickaxe, Stone axe, Copper pickaxe |
| Gold goblet `tools:gold_goblet` | 14 | Gold ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Gold ring `tools:gold_ring` | 14 | Gold ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Iron axe `tools:iron_axe` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Iron bed `tools:iron_bed` | 14 | Log, Iron ore, Fiber, Stone, Clay, Branch, Flint, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Cloth, Bloom, Charcoal, Cord, Brick, Planks, Bronze ingot, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Loom, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Iron chair `tools:iron_chair` | 14 | Log, Iron ore, Fiber, Stone, Clay, Branch, Flint, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Cloth, Bloom, Charcoal, Cord, Brick, Planks, Bronze ingot, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Loom, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Iron hoe `tools:iron_hoe` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Iron knife `tools:iron_knife` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Iron needle `tools:iron_needle` | 14 | Log, Iron ore, Stone, Clay, Flint, Branch, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Bloom, Charcoal, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Iron pickaxe `tools:iron_pickaxe` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Safe `tools:iron_safe` | 14 | Log, Iron ore, Stone, Clay, Flint, Branch, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Bloom, Charcoal, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Iron scythe `tools:iron_scythe` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Iron shovel `tools:iron_shovel` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Iron sickle `tools:iron_sickle` | 14 | Branch, Log, Iron ore, Stone, Clay, Flint, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Bloom, Charcoal, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Iron spear `tools:iron_spear` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Iron sword `tools:iron_sword` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Silver goblet `tools:silver_goblet` | 14 | Silver ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Silver ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Silver ring `tools:silver_ring` | 14 | Silver ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Silver ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Steel axe `tools:steel_axe` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Crucible, Bloom, Raw crucible, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel knife `tools:steel_knife` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Crucible, Bloom, Raw crucible, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel needle `tools:steel_needle` | 14 | Log, Clay, Stone, Iron ore, Sand, Flint, Branch, Fiber, Driftwood, Copper ore, Tin ore | Steel ingot, Iron ingot, Charcoal, Crucible, Bloom, Raw crucible, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel pickaxe `tools:steel_pickaxe` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Crucible, Bloom, Raw crucible, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel scythe `tools:steel_scythe` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Crucible, Bloom, Raw crucible, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel shovel `tools:steel_shovel` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Crucible, Bloom, Raw crucible, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel sword `tools:steel_sword` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Crucible, Bloom, Raw crucible, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Candlestick `tools:table_candle` | 14 | Fiber, Log, Iron ore, Carcass, Stone, Clay, Flint, Branch, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Tallow candle, Bloom, Charcoal, Fat, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Flint knife, Wooden pickaxe, Copper pickaxe |
| Compass `tools:compass` | 15 | Copper ore, Sand, Log, Branch, Stone, Clay, Iron ore, Flint, Fiber, Driftwood, Tin ore | Copper ingot, Glass, Iron ingot, Charcoal, Bloom, Cord, Brick, Bronze ingot, Planks, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Iron needle, Wooden pickaxe, Stone axe, Bronze pickaxe, Copper pickaxe |

## Map of the eras

An era is a step of progress (`core/data/eras.yaml`, section 9 of [BUNDLE_SYSTEM.md](../specifications/BUNDLE_SYSTEM.md));
in the game it forbids nothing. A thing's era is the earliest it can be had in: for a thing made, the latest
era of what its recipe needs (materials, a thing in the bag, a station, tools); for one got out of the world,
the era of the earliest tool that can; for one the start sets down, the first; but not before the era the item
names (`era`). In bold: the items that name their era, they open the step. In each era the things by kind,
from the smaller depth to the larger.

### 0. Survival without tools `core:foraging`

Gathering by hand: branches, fiber, stones, berries and mushrooms; simple things made from them by hand. Chains of up to 2 steps from the start.

- Materials: Rot, Nettle leaves, Woad leaves, Fiber, Moss, Seashell, Feather, Ochre, Murex snail, Flint, Branch, Small carcass, Carcass, Driftwood, Hare fluff, Flax stems, Sundew leaves, Evening primrose flowers, Thyme sprigs, Mint sprigs, Fireweed leaves, Bait, Pebbles, Hide, Bone, Fluffy yarn, Linen thread, Flour.
- Food: Blueberry, Prickly pear fruit, Cranberry, Currant, Carrot, Mushroom, Glowing mushroom, Morels, Peas, Puffball, Raspberry, Rose hip, Turnip, Apple, Banana, Cherries, Coconut, Rowan, Seaweed, Roast mushrooms, Raw meat, Roast meat, Salted meat.
- Healing: Bandage, Poultice.
- Clothes and bags: Straw hat, Flower wreath.
- Construction: Stairs.
- Blocks: Peat, Salt, Snow, Land, Sand, Clay, Stone, Wattle.
- Planting: Herb seeds, Carrot seeds, Turnip seeds, Acorn, Cone, Flax seeds, Seed.
- Decor: Cross, Stone cross, Headstone, Cairn, Amber.

### 1. Primitive tools `core:primitive`

Cord, campfire, workbench, stone and wooden tools, logs and planks, chest. Chains of up to 6 steps from the start.

- Tools: Fishing rod, Sling, Stone hoe, Ice pick, Winter rod, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Flint spear, Wooden sword, Stone axe, Bone needle, Stone pickaxe, Stone scythe, Stone sword, Wooden bow, Wooden shovel, Watering can with water.
- Stations: **Campfire**, **Live trap**, **Workbench**, Smokehouse, Potter's wheel, Rain barrel, Hand quern, Well.
- Materials: **Caught hare**, **Cord**, Ash, Chalk, Arrow, Fat, Tooth, **Raft**, Madder root, Watering can, Bucket, Bucket of water, Raw pot, Raw crucible, Raw oil lamp.
- Food: Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Perch, Roast fish, Salted fish, Smoked meat, Smoked fish.
- Light: **Torch**, Tallow candle.
- Clothes and bags: Grass cape, Leg wraps, Bast shoes, Fiber tunic, Woven pouch, Braided bracelet, Feather ornament, Shell beads, Bone amulet, Amber pendant, Tooth necklace.
- Construction: **Fence**, **Wicket**, **Gate**, **Ladder**, **Boundary post**, Door, Door 2×2, Door 2×3, Gate 3×3, Hatch, Hatch 2×2.
- Blocks: Crystal, Ice, Log, Cut stone, Slate, Planks, Log wall.
- Furniture: Grass bedding, Stone bench, Stone table, Big chest, Chest, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase.
- Planting: Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Rose hip bush, Bush, Banana plant.
- Decor: Ammonite, Fossil bone, Leaf imprint, Geode, Door wreath, Hide rug, Hide on the wall, Wall shelf, Sign, Signpost, Wall board, Framed flower.

### 2. Wood, bone and leather `core:bone_leather`

Butchering, drying rack, leather from hide and fat, bone needle and glue, candle, bows and sling, cloth. Chains of up to 8 steps from the start.

- Tools: Leather sling.
- Stations: **Drying rack**, **Loom**, **Rain catcher**, Dye vat.
- Materials: **Leather**, Dried thyme, Dried mint, Dried fireweed, **Waterskin**, **Waterskin with water**, **Waterskin with sea water**, **Cloth**.
- Food: Jerky, Dried seaweed.
- Clothes and bags: **Snowshoes**, **Fur hat**, **Poncho**, **Fur coat**, **Leather trousers**, **Fur boots**, **Leather hat**, **Leather vest**, **Leather apron**, **Sandals**, **Moccasins**, **High boots**, Leather bag, **Bandana**, **Hood**, **Linen shirt**, **Kilt**, **Linen trousers**, Canvas backpack.
- Furniture: **Fur sleeping bag**, Bed, Stone bed.
- Decor: Rug.

### 3. Pottery and early metalworking `core:bronze`

Kiln, brick, charcoal, forge, copper and copper tools. Chains of up to 10 steps from the start.

- Tools: Copper hoe, Ice auger, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Composite bow.
- Stations: **Kiln**, Fireplace, **Forge**, **Bellows**.
- Materials: **Copper ore**, Charcoal, Copper ingot, Glass, Tin ore, Empty mushroom lamp, Clay pot, Crucible, Tin ingot, Bone glue, Tar, Primrose tea, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, **Rowing boat**.
- Food: Flatbread, Roasted acorns, Meat stew, Fish soup, Vegetable stew, Mushroom stew.
- Healing: Fireweed tea.
- Light: Oil lamp, Empty oil lamp, Mushroom lamp, Lantern, Empty lantern, Tar torch.
- Clothes and bags: Copper ring, **Tarred cloak**.
- Construction: Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2.
- Blocks: Brick, Roof tiles, Green roof tiles.
- Decor: Snowman, Bread in a bowl, Jug, Mugs, Vase of flowers.

### 4. Bronze `core:alloy`

Tin, crucible, bronze alloy and bronze tools that can mine iron ore. Chains of up to 13 steps from the start.

- Tools: Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword.
- Stations: **Bell**.
- Materials: **Bronze ingot**, Iron ore, Gold ore, Platinum ore, Silver ore, Gold ingot, Platinum ingot, Silver ingot.

### 5. Iron `core:iron`

Iron ore, bloomery and bloom, iron ingots, anvil and iron tools. Chains of up to 14 steps from the start.

- Tools: Iron hoe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword.
- Stations: **Bloomery**, **Anvil**, Dutch stove.
- Materials: **Bloom**, **Iron ingot**.
- Clothes and bags: Gold ring, Silver ring, Gold circlet, Crystal pendant.
- Blocks: Gold block, Platinum block, Silver block.
- Furniture: Iron chair, Iron bed, Safe.
- Decor: Gold goblet, Silver goblet, Candlestick.

### 6. Steel `core:steel`

Steel from iron and charcoal in a crucible, and steel tools. Chains of up to 15 steps from the start.

- Tools: Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword.
- Materials: **Steel ingot**, **Compass**.

### Branches

Tools, stations and what opens an era, by era; an arrow: what a thing comes of directly (through materials
and the rest not shown). Branches side by side do not depend on each other.

```mermaid
flowchart LR
  subgraph e1["1. Primitive tools"]
    b0["Campfire"]
    b3["Cord"]
    b4["Boundary post"]
    b5["Fence"]
    b6["Wicket"]
    b7["Gate"]
    b8["Fishing rod"]
    b9["Ladder"]
    b10["Sling"]
    b11["Torch"]
    b12["Live trap"]
    b13["Caught hare"]
    b14["Workbench"]
    b16["Wooden bow"]
    b23["Smokehouse"]
    b42["Stone hoe"]
    b45["Ice pick"]
    b47["Winter rod"]
    b53["Potter's wheel"]
    b56["Stone axe"]
    b62["Raft"]
    b65["Flint knife"]
    b70["Bone needle"]
    b76["Stone pickaxe"]
    b77["Wooden pickaxe"]
    b82["Rain barrel"]
    b84["Stone scythe"]
    b85["Wooden scythe"]
    b90["Wooden shovel"]
    b95["Stone sickle"]
    b99["Flint spear"]
    b102["Wooden sword"]
    b103["Stone sword"]
    b108["Hand quern"]
    b110["Watering can with water"]
    b115["Well"]
  end
  subgraph e2["2. Wood, bone and leather"]
    b1["Cloth"]
    b17["Bandana"]
    b18["Hood"]
    b19["Linen shirt"]
    b20["Kilt"]
    b21["Linen trousers"]
    b22["Drying rack"]
    b24["Leather"]
    b25["Fur sleeping bag"]
    b32["Fur hat"]
    b33["Fur coat"]
    b34["Leather trousers"]
    b35["Fur boots"]
    b36["Leather hat"]
    b37["Leather vest"]
    b38["Leather apron"]
    b39["Sandals"]
    b40["Moccasins"]
    b41["High boots"]
    b49["Leather sling"]
    b50["Loom"]
    b51["Poncho"]
    b83["Rain catcher"]
    b98["Snowshoes"]
    b111["Waterskin"]
    b112["Waterskin with water"]
    b113["Waterskin with sea water"]
    b114["Dye vat"]
  end
  subgraph e3["3. Pottery and early metalworking"]
    b2["Copper ore"]
    b26["Fireplace"]
    b27["Forge"]
    b31["Bellows"]
    b43["Copper hoe"]
    b46["Ice auger"]
    b48["Kiln"]
    b57["Copper axe"]
    b63["Rowing boat"]
    b64["Composite bow"]
    b66["Copper knife"]
    b71["Copper needle"]
    b78["Copper pickaxe"]
    b86["Copper scythe"]
    b91["Copper shovel"]
    b96["Copper sickle"]
    b104["Copper sword"]
    b109["Tarred cloak"]
  end
  subgraph e4["4. Bronze"]
    b54["Bronze ingot"]
    b58["Bronze axe"]
    b61["Bell"]
    b67["Bronze knife"]
    b72["Bronze needle"]
    b79["Bronze pickaxe"]
    b87["Bronze scythe"]
    b92["Bronze shovel"]
    b100["Bronze spear"]
    b105["Bronze sword"]
  end
  subgraph e5["5. Iron"]
    b15["Bloomery"]
    b28["Bloom"]
    b29["Iron ingot"]
    b30["Anvil"]
    b44["Iron hoe"]
    b52["Dutch stove"]
    b59["Iron axe"]
    b68["Iron knife"]
    b73["Iron needle"]
    b80["Iron pickaxe"]
    b88["Iron scythe"]
    b93["Iron shovel"]
    b97["Iron sickle"]
    b101["Iron spear"]
    b106["Iron sword"]
  end
  subgraph e6["6. Steel"]
    b55["Steel ingot"]
    b60["Steel axe"]
    b69["Steel knife"]
    b74["Steel needle"]
    b75["Compass"]
    b81["Steel pickaxe"]
    b89["Steel scythe"]
    b94["Steel shovel"]
    b107["Steel sword"]
  end
  b50 --> b1
  b76 --> b2
  b56 --> b4
  b3 --> b5
  b3 --> b6
  b3 --> b7
  b3 --> b8
  b3 --> b9
  b3 --> b10
  b3 --> b12
  b3 --> b14
  b48 --> b15
  b56 --> b16
  b1 --> b17
  b70 --> b17
  b1 --> b18
  b70 --> b18
  b1 --> b19
  b70 --> b19
  b1 --> b20
  b70 --> b20
  b1 --> b21
  b70 --> b21
  b14 --> b22
  b56 --> b23
  b22 --> b24
  b65 --> b24
  b70 --> b25
  b48 --> b26
  b48 --> b27
  b15 --> b28
  b79 --> b28
  b28 --> b29
  b29 --> b30
  b24 --> b31
  b56 --> b31
  b14 --> b32
  b70 --> b32
  b24 --> b33
  b70 --> b33
  b24 --> b34
  b70 --> b34
  b24 --> b35
  b70 --> b35
  b24 --> b36
  b70 --> b36
  b24 --> b37
  b70 --> b37
  b24 --> b38
  b70 --> b38
  b24 --> b39
  b70 --> b39
  b24 --> b40
  b70 --> b40
  b24 --> b41
  b70 --> b41
  b3 --> b42
  b2 --> b43
  b27 --> b43
  b56 --> b43
  b30 --> b44
  b3 --> b45
  b2 --> b46
  b27 --> b46
  b56 --> b46
  b3 --> b47
  b14 --> b48
  b24 --> b49
  b70 --> b49
  b56 --> b50
  b14 --> b51
  b70 --> b51
  b29 --> b52
  b56 --> b53
  b53 --> b54
  b78 --> b54
  b29 --> b55
  b14 --> b56
  b2 --> b57
  b27 --> b57
  b56 --> b57
  b54 --> b58
  b30 --> b59
  b30 --> b60
  b55 --> b60
  b54 --> b61
  b56 --> b62
  b48 --> b63
  b53 --> b63
  b16 --> b64
  b24 --> b64
  b48 --> b64
  b53 --> b64
  b3 --> b65
  b2 --> b66
  b27 --> b66
  b56 --> b66
  b54 --> b67
  b30 --> b68
  b30 --> b69
  b55 --> b69
  b65 --> b70
  b2 --> b71
  b27 --> b71
  b56 --> b71
  b54 --> b72
  b30 --> b73
  b30 --> b74
  b55 --> b74
  b73 --> b75
  b14 --> b76
  b3 --> b77
  b2 --> b78
  b27 --> b78
  b56 --> b78
  b54 --> b79
  b30 --> b80
  b30 --> b81
  b55 --> b81
  b56 --> b82
  b24 --> b83
  b14 --> b84
  b3 --> b85
  b2 --> b86
  b27 --> b86
  b56 --> b86
  b54 --> b87
  b30 --> b88
  b30 --> b89
  b55 --> b89
  b56 --> b90
  b2 --> b91
  b27 --> b91
  b56 --> b91
  b54 --> b92
  b30 --> b93
  b30 --> b94
  b55 --> b94
  b3 --> b95
  b2 --> b96
  b27 --> b96
  b56 --> b96
  b30 --> b97
  b3 --> b98
  b3 --> b99
  b54 --> b100
  b30 --> b101
  b3 --> b102
  b14 --> b103
  b2 --> b104
  b27 --> b104
  b56 --> b104
  b54 --> b105
  b30 --> b106
  b30 --> b107
  b55 --> b107
  b56 --> b108
  b77 --> b108
  b1 --> b109
  b48 --> b109
  b53 --> b109
  b70 --> b109
  b56 --> b110
  b24 --> b111
  b70 --> b111
  b111 --> b112
  b111 --> b113
  b56 --> b114
  b112 --> b114
  b56 --> b115
```

## Diagram of the recipes

A solid arrow: a material of a recipe (to the thing made and the by-products); dotted: what is not used up, a
station, a tool, a thing kept in the bag. Rounded: what no recipe makes (the world or the start gives it);
framed: stations; a hexagon: a tool of any kind.

```mermaid
flowchart LR
  n0["Roast mushrooms"]
  n1(["Mushroom"])
  n1 --> n0
  n2[["Campfire"]]
  n2 -.-> n0
  n3["Cord"]
  n4(["Fiber"])
  n4 --> n3
  n5["Bandage"]
  n6(["Moss"])
  n6 --> n5
  n4 --> n5
  n7["Poultice"]
  n6 --> n7
  n5 --> n7
  n2 -.-> n7
  n8(["Branch"])
  n8 --> n2
  n4 --> n2
  n9["Roast fish"]
  n10(["Roach"])
  n10 --> n9
  n8 --> n9
  n2 -.-> n9
  n11(["Pike"])
  n11 --> n9
  n8 --> n9
  n2 -.-> n9
  n12(["Salmon"])
  n12 --> n9
  n8 --> n9
  n2 -.-> n9
  n13(["Cod"])
  n13 --> n9
  n8 --> n9
  n2 -.-> n9
  n14(["Parrotfish"])
  n14 --> n9
  n8 --> n9
  n2 -.-> n9
  n15(["Catfish"])
  n15 --> n9
  n8 --> n9
  n2 -.-> n9
  n16(["Perch"])
  n16 --> n9
  n8 --> n9
  n2 -.-> n9
  n17["Log wall"]
  n18(["Log"])
  n18 --> n17
  n19{{"axe (any)"}}
  n19 -.-> n17
  n20["Wattle"]
  n8 --> n20
  n21[["Snowman"]]
  n22(["Snow"])
  n22 --> n21
  n8 --> n21
  n23["Charcoal"]
  n23 --> n21
  n24(["Carrot"])
  n24 --> n21
  n25[["Boundary post"]]
  n18 --> n25
  n8 --> n25
  n3 --> n25
  n26[["Fence"]]
  n8 --> n26
  n3 --> n26
  n27[["Wicket"]]
  n8 --> n27
  n3 --> n27
  n28[["Gate"]]
  n8 --> n28
  n3 --> n28
  n29["Straw hat"]
  n4 --> n29
  n30["Grass cape"]
  n4 --> n30
  n3 --> n30
  n31["Leg wraps"]
  n4 --> n31
  n3 --> n31
  n32["Bast shoes"]
  n4 --> n32
  n3 --> n32
  n33["Fiber tunic"]
  n4 --> n33
  n3 --> n33
  n34["Fishing rod"]
  n8 --> n34
  n3 --> n34
  n35(["Flint"])
  n35 --> n34
  n36["Bait"]
  n37(["Land"])
  n37 --> n36
  n38[["Ladder"]]
  n8 --> n38
  n3 --> n38
  n39["Sling"]
  n3 --> n39
  n4 --> n39
  n40["Pebbles"]
  n41(["Stone"])
  n41 --> n40
  n42["Torch"]
  n8 --> n42
  n4 --> n42
  n43[["Live trap"]]
  n8 --> n43
  n3 --> n43
  n44["Woven pouch"]
  n4 --> n44
  n3 --> n44
  n45[["Workbench"]]
  n8 --> n45
  n3 --> n45
  n46["Cut stone"]
  n41 --> n46
  n45 -.-> n46
  n47{{"pickaxe (any)"}}
  n47 -.-> n46
  n48[["Big chest"]]
  n49["Planks"]
  n49 --> n48
  n3 --> n48
  n45 -.-> n48
  n50[["Bloomery"]]
  n51(["Clay"])
  n51 --> n50
  n41 --> n50
  n52["Brick"]
  n52 --> n50
  n45 -.-> n50
  n53["Wooden bow"]
  n49 --> n53
  n3 --> n53
  n45 -.-> n53
  n54["Arrow"]
  n8 --> n54
  n35 --> n54
  n4 --> n54
  n45 -.-> n54
  n55[["Chest"]]
  n49 --> n55
  n45 -.-> n55
  n56["Bandana"]
  n57["Cloth"]
  n57 --> n56
  n45 -.-> n56
  n58{{"bone needle (any)"}}
  n58 -.-> n56
  n59["Hood"]
  n57 --> n59
  n3 --> n59
  n45 -.-> n59
  n58 -.-> n59
  n60["Linen shirt"]
  n57 --> n60
  n3 --> n60
  n45 -.-> n60
  n58 -.-> n60
  n61["Kilt"]
  n57 --> n61
  n3 --> n61
  n45 -.-> n61
  n58 -.-> n61
  n62["Linen trousers"]
  n57 --> n62
  n3 --> n62
  n45 -.-> n62
  n58 -.-> n62
  n63[["Door"]]
  n49 --> n63
  n45 -.-> n63
  n64[["Door 2×2"]]
  n49 --> n64
  n45 -.-> n64
  n65[["Door 2×3"]]
  n49 --> n65
  n45 -.-> n65
  n66[["Gate 3×3"]]
  n49 --> n66
  n45 -.-> n66
  n67[["Drying rack"]]
  n8 --> n67
  n3 --> n67
  n45 -.-> n67
  n68["Raw meat"]
  n69(["Small carcass"])
  n69 --> n68
  n70["Bone"]
  n69 --> n70
  n71["Hide"]
  n69 --> n71
  n72(["Carcass"])
  n72 --> n68
  n72 --> n71
  n72 --> n70
  n73["Fat"]
  n72 --> n73
  n74["Tooth"]
  n72 --> n74
  n75{{"knife (any)"}}
  n75 -.-> n68
  n76["Roast meat"]
  n68 --> n76
  n8 --> n76
  n2 -.-> n76
  n77["Jerky"]
  n68 --> n77
  n67 -.-> n77
  n78["Salted meat"]
  n68 --> n78
  n79["Salt"]
  n79 --> n78
  n80["Salted fish"]
  n10 --> n80
  n79 --> n80
  n11 --> n80
  n79 --> n80
  n12 --> n80
  n79 --> n80
  n13 --> n80
  n79 --> n80
  n14 --> n80
  n79 --> n80
  n15 --> n80
  n79 --> n80
  n16 --> n80
  n79 --> n80
  n81[["Smokehouse"]]
  n41 --> n81
  n51 --> n81
  n49 --> n81
  n3 --> n81
  n45 -.-> n81
  n82["Smoked meat"]
  n68 --> n82
  n81 -.-> n82
  n83["Smoked fish"]
  n10 --> n83
  n81 -.-> n83
  n11 --> n83
  n81 -.-> n83
  n12 --> n83
  n81 -.-> n83
  n13 --> n83
  n81 -.-> n83
  n14 --> n83
  n81 -.-> n83
  n15 --> n83
  n81 -.-> n83
  n16 --> n83
  n81 -.-> n83
  n84["Leather"]
  n71 --> n84
  n73 --> n84
  n67 -.-> n84
  n85(["Driftwood"])
  n85 --> n49
  n45 -.-> n49
  n19 -.-> n49
  n86["Dried seaweed"]
  n87(["Seaweed"])
  n87 --> n86
  n67 -.-> n86
  n88[["Grass bedding"]]
  n4 --> n88
  n3 --> n88
  n89[["Fur sleeping bag"]]
  n71 --> n89
  n3 --> n89
  n58 -.-> n89
  n90["Tallow candle"]
  n73 --> n90
  n4 --> n90
  n91["Canvas backpack"]
  n57 --> n91
  n84 --> n91
  n3 --> n91
  n58 -.-> n91
  n92[["Fireplace"]]
  n52 --> n92
  n41 --> n92
  n51 --> n92
  n45 -.-> n92
  n93[["Forge"]]
  n52 --> n93
  n41 --> n93
  n51 --> n93
  n45 -.-> n93
  n94["Copper ingot"]
  n95(["Copper ore"])
  n95 --> n94
  n23 --> n94
  n93 -.-> n94
  n96["Glass"]
  n97(["Sand"])
  n97 --> n96
  n23 --> n96
  n93 -.-> n96
  n98["Bloom"]
  n99(["Iron ore"])
  n99 --> n98
  n23 --> n98
  n50 -.-> n98
  n100["Iron ingot"]
  n98 --> n100
  n23 --> n100
  n93 -.-> n100
  n101["Tin ingot"]
  n102(["Tin ore"])
  n102 --> n101
  n23 --> n101
  n93 -.-> n101
  n103[["Anvil"]]
  n100 --> n103
  n18 --> n103
  n45 -.-> n103
  n104["Gold ingot"]
  n105(["Gold ore"])
  n105 --> n104
  n23 --> n104
  n93 -.-> n104
  n106["Gold block"]
  n104 --> n106
  n103 -.-> n106
  n107["Platinum ingot"]
  n108(["Platinum ore"])
  n108 --> n107
  n23 --> n107
  n93 -.-> n107
  n109["Platinum block"]
  n107 --> n109
  n103 -.-> n109
  n110["Silver ingot"]
  n111(["Silver ore"])
  n111 --> n110
  n23 --> n110
  n93 -.-> n110
  n112["Silver block"]
  n110 --> n112
  n103 -.-> n112
  n113[["Bellows"]]
  n84 --> n113
  n49 --> n113
  n3 --> n113
  n45 -.-> n113
  n114["Empty mushroom lamp"]
  n96 --> n114
  n3 --> n114
  n45 -.-> n114
  n115["Mushroom lamp"]
  n114 --> n115
  n116(["Glowing mushroom"])
  n116 --> n115
  n117[["Hatch"]]
  n49 --> n117
  n45 -.-> n117
  n118[["Hatch 2×2"]]
  n49 --> n118
  n45 -.-> n118
  n119["Fur hat"]
  n71 --> n119
  n3 --> n119
  n45 -.-> n119
  n58 -.-> n119
  n120["Fur coat"]
  n71 --> n120
  n84 --> n120
  n3 --> n120
  n45 -.-> n120
  n58 -.-> n120
  n121["Leather trousers"]
  n84 --> n121
  n3 --> n121
  n45 -.-> n121
  n58 -.-> n121
  n122["Fur boots"]
  n71 --> n122
  n84 --> n122
  n3 --> n122
  n45 -.-> n122
  n58 -.-> n122
  n123["Leather hat"]
  n84 --> n123
  n3 --> n123
  n45 -.-> n123
  n58 -.-> n123
  n124["Leather vest"]
  n84 --> n124
  n3 --> n124
  n45 -.-> n124
  n58 -.-> n124
  n125["Leather apron"]
  n84 --> n125
  n3 --> n125
  n45 -.-> n125
  n58 -.-> n125
  n126["Sandals"]
  n84 --> n126
  n3 --> n126
  n45 -.-> n126
  n58 -.-> n126
  n127["Moccasins"]
  n84 --> n127
  n3 --> n127
  n45 -.-> n127
  n58 -.-> n127
  n128["High boots"]
  n84 --> n128
  n3 --> n128
  n45 -.-> n128
  n58 -.-> n128
  n129["Stone hoe"]
  n35 --> n129
  n8 --> n129
  n3 --> n129
  n130["Copper hoe"]
  n94 --> n130
  n49 --> n130
  n45 -.-> n130
  n131["Iron hoe"]
  n100 --> n131
  n49 --> n131
  n103 -.-> n131
  n132["Ice pick"]
  n8 --> n132
  n41 --> n132
  n3 --> n132
  n133["Ice auger"]
  n94 --> n133
  n49 --> n133
  n45 -.-> n133
  n134["Winter rod"]
  n8 --> n134
  n3 --> n134
  n35 --> n134
  n135["Shell beads"]
  n136(["Seashell"])
  n136 --> n135
  n3 --> n135
  n75 -.-> n135
  n137["Tooth necklace"]
  n74 --> n137
  n3 --> n137
  n75 -.-> n137
  n138["Bone amulet"]
  n70 --> n138
  n3 --> n138
  n75 -.-> n138
  n139["Braided bracelet"]
  n3 --> n139
  n140["Copper ring"]
  n94 --> n140
  n45 -.-> n140
  n141["Feather ornament"]
  n142(["Feather"])
  n142 --> n141
  n3 --> n141
  n143[["Kiln"]]
  n41 --> n143
  n51 --> n143
  n45 -.-> n143
  n51 --> n52
  n143 -.-> n52
  n18 --> n23
  n143 -.-> n23
  n144["Leather bag"]
  n84 --> n144
  n3 --> n144
  n58 -.-> n144
  n145["Leather sling"]
  n84 --> n145
  n3 --> n145
  n58 -.-> n145
  n146[["Loom"]]
  n49 --> n146
  n8 --> n146
  n3 --> n146
  n45 -.-> n146
  n3 --> n57
  n146 -.-> n57
  n147["Fluffy yarn"]
  n148(["Hare fluff"])
  n148 --> n147
  n147 --> n57
  n146 -.-> n57
  n149["Poncho"]
  n147 --> n149
  n45 -.-> n149
  n58 -.-> n149
  n150["Linen thread"]
  n151(["Flax stems"])
  n151 --> n150
  n150 --> n57
  n146 -.-> n57
  n152[["Table"]]
  n49 --> n152
  n45 -.-> n152
  n153[["Stool"]]
  n49 --> n153
  n45 -.-> n153
  n154[["Bed"]]
  n49 --> n154
  n57 --> n154
  n45 -.-> n154
  n155[["Cupboard"]]
  n49 --> n155
  n45 -.-> n155
  n156[["Wide cupboard"]]
  n49 --> n156
  n45 -.-> n156
  n157[["Barrel"]]
  n49 --> n157
  n3 --> n157
  n45 -.-> n157
  n158[["Rug"]]
  n57 --> n158
  n146 -.-> n158
  n159[["Chair"]]
  n49 --> n159
  n45 -.-> n159
  n160[["Bench"]]
  n49 --> n160
  n45 -.-> n160
  n161[["Hide rug"]]
  n71 --> n161
  n45 -.-> n161
  n162[["Hide on the wall"]]
  n71 --> n162
  n8 --> n162
  n3 --> n162
  n45 -.-> n162
  n163[["Brine tub"]]
  n49 --> n163
  n3 --> n163
  n41 --> n163
  n45 -.-> n163
  n164[["Stone bench"]]
  n46 --> n164
  n45 -.-> n164
  n165[["Stone table"]]
  n46 --> n165
  n45 -.-> n165
  n166[["Stone bed"]]
  n46 --> n166
  n57 --> n166
  n45 -.-> n166
  n167[["Iron chair"]]
  n100 --> n167
  n57 --> n167
  n103 -.-> n167
  n168[["Iron bed"]]
  n100 --> n168
  n57 --> n168
  n103 -.-> n168
  n169[["Safe"]]
  n100 --> n169
  n103 -.-> n169
  n170[["Dutch stove"]]
  n52 --> n170
  n100 --> n170
  n51 --> n170
  n45 -.-> n170
  n171["Door wreath"]
  n8 --> n171
  n3 --> n171
  n172[["Bookcase"]]
  n49 --> n172
  n45 -.-> n172
  n173[["Wide bookcase"]]
  n49 --> n173
  n45 -.-> n173
  n174[["Wall shelf"]]
  n49 --> n174
  n3 --> n174
  n45 -.-> n174
  n175[["Potter's wheel"]]
  n49 --> n175
  n41 --> n175
  n8 --> n175
  n45 -.-> n175
  n176["Raw pot"]
  n51 --> n176
  n175 -.-> n176
  n177["Clay pot"]
  n176 --> n177
  n143 -.-> n177
  n178["Bone glue"]
  n70 --> n178
  n8 --> n178
  n2 -.-> n178
  n177 -.-> n178
  n179["Raw crucible"]
  n51 --> n179
  n97 --> n179
  n175 -.-> n179
  n180["Crucible"]
  n179 --> n180
  n143 -.-> n180
  n181["Bronze ingot"]
  n94 --> n181
  n101 --> n181
  n23 --> n181
  n93 -.-> n181
  n180 -.-> n181
  n182["Steel ingot"]
  n100 --> n182
  n23 --> n182
  n50 -.-> n182
  n180 -.-> n182
  n183["Tar"]
  n18 --> n183
  n18 --> n23
  n143 -.-> n183
  n177 -.-> n183
  n184["Roasted acorns"]
  n185(["Acorn"])
  n185 --> n184
  n2 -.-> n184
  n177 -.-> n184
  n186(["Sundew leaves"])
  n186 --> n178
  n8 --> n178
  n2 -.-> n178
  n177 -.-> n178
  n187["Stone axe"]
  n35 --> n187
  n8 --> n187
  n3 --> n187
  n45 -.-> n187
  n18 --> n49
  n45 -.-> n49
  n19 -.-> n49
  n188["Copper axe"]
  n94 --> n188
  n49 --> n188
  n45 -.-> n188
  n189["Bronze axe"]
  n181 --> n189
  n49 --> n189
  n45 -.-> n189
  n190["Iron axe"]
  n100 --> n190
  n49 --> n190
  n103 -.-> n190
  n191["Steel axe"]
  n182 --> n191
  n49 --> n191
  n103 -.-> n191
  n192[["Bell"]]
  n181 --> n192
  n49 --> n192
  n3 --> n192
  n45 -.-> n192
  n193["Raft"]
  n18 --> n193
  n3 --> n193
  n194["Rowing boat"]
  n49 --> n194
  n183 --> n194
  n45 -.-> n194
  n195["Composite bow"]
  n53 --> n195
  n70 --> n195
  n178 --> n195
  n84 --> n195
  n45 -.-> n195
  n8 --> n54
  n70 --> n54
  n4 --> n54
  n45 -.-> n54
  n196["Flint knife"]
  n35 --> n196
  n8 --> n196
  n3 --> n196
  n197["Copper knife"]
  n94 --> n197
  n49 --> n197
  n45 -.-> n197
  n198["Bronze knife"]
  n181 --> n198
  n49 --> n198
  n45 -.-> n198
  n199["Iron knife"]
  n100 --> n199
  n49 --> n199
  n103 -.-> n199
  n200["Steel knife"]
  n182 --> n200
  n49 --> n200
  n103 -.-> n200
  n201["Lantern"]
  n96 --> n201
  n94 --> n201
  n183 --> n201
  n45 -.-> n201
  n202["Bone needle"]
  n70 --> n202
  n75 -.-> n202
  n203["Copper needle"]
  n94 --> n203
  n45 -.-> n203
  n204["Bronze needle"]
  n181 --> n204
  n45 -.-> n204
  n205["Iron needle"]
  n100 --> n205
  n103 -.-> n205
  n206["Steel needle"]
  n182 --> n206
  n103 -.-> n206
  n207["Compass"]
  n205 --> n207
  n94 --> n207
  n96 --> n207
  n103 -.-> n207
  n208["Raw oil lamp"]
  n51 --> n208
  n175 -.-> n208
  n209["Empty oil lamp"]
  n208 --> n209
  n143 -.-> n209
  n210["Stone pickaxe"]
  n35 --> n210
  n8 --> n210
  n3 --> n210
  n45 -.-> n210
  n211["Wooden pickaxe"]
  n8 --> n211
  n3 --> n211
  n212["Copper pickaxe"]
  n94 --> n212
  n49 --> n212
  n45 -.-> n212
  n213["Bronze pickaxe"]
  n181 --> n213
  n49 --> n213
  n45 -.-> n213
  n214["Iron pickaxe"]
  n100 --> n214
  n49 --> n214
  n103 -.-> n214
  n215["Steel pickaxe"]
  n182 --> n215
  n49 --> n215
  n103 -.-> n215
  n216["Amber pendant"]
  n217[["Amber"]]
  n217 --> n216
  n3 --> n216
  n75 -.-> n216
  n218["Gold ring"]
  n104 --> n218
  n103 -.-> n218
  n219["Silver ring"]
  n110 --> n219
  n103 -.-> n219
  n220["Crystal pendant"]
  n221(["Crystal"])
  n221 --> n220
  n110 --> n220
  n3 --> n220
  n103 -.-> n220
  n222["Gold circlet"]
  n104 --> n222
  n221 --> n222
  n103 -.-> n222
  n223["Gold goblet"]
  n104 --> n223
  n103 -.-> n223
  n224["Silver goblet"]
  n110 --> n224
  n103 -.-> n224
  n225[["Rain barrel"]]
  n49 --> n225
  n3 --> n225
  n45 -.-> n225
  n226[["Rain catcher"]]
  n8 --> n226
  n84 --> n226
  n3 --> n226
  n45 -.-> n226
  n227["Stone scythe"]
  n35 --> n227
  n8 --> n227
  n3 --> n227
  n45 -.-> n227
  n228["Wooden scythe"]
  n8 --> n228
  n3 --> n228
  n229["Copper scythe"]
  n94 --> n229
  n49 --> n229
  n45 -.-> n229
  n230["Bronze scythe"]
  n181 --> n230
  n49 --> n230
  n45 -.-> n230
  n231["Iron scythe"]
  n100 --> n231
  n49 --> n231
  n103 -.-> n231
  n232["Steel scythe"]
  n182 --> n232
  n49 --> n232
  n103 -.-> n232
  n233["Wooden shovel"]
  n49 --> n233
  n8 --> n233
  n45 -.-> n233
  n234["Copper shovel"]
  n94 --> n234
  n49 --> n234
  n45 -.-> n234
  n235["Bronze shovel"]
  n181 --> n235
  n49 --> n235
  n45 -.-> n235
  n236["Iron shovel"]
  n100 --> n236
  n49 --> n236
  n103 -.-> n236
  n237["Steel shovel"]
  n182 --> n237
  n49 --> n237
  n103 -.-> n237
  n238["Stone sickle"]
  n35 --> n238
  n8 --> n238
  n3 --> n238
  n239["Copper sickle"]
  n94 --> n239
  n8 --> n239
  n45 -.-> n239
  n240["Iron sickle"]
  n100 --> n240
  n8 --> n240
  n103 -.-> n240
  n241[["Sign"]]
  n49 --> n241
  n8 --> n241
  n242[["Signpost"]]
  n49 --> n242
  n8 --> n242
  n243[["Wall board"]]
  n49 --> n243
  n45 -.-> n243
  n244["Snowshoes"]
  n8 --> n244
  n71 --> n244
  n3 --> n244
  n245["Flint spear"]
  n8 --> n245
  n35 --> n245
  n3 --> n245
  n246["Bronze spear"]
  n181 --> n246
  n49 --> n246
  n45 -.-> n246
  n247["Iron spear"]
  n100 --> n247
  n49 --> n247
  n103 -.-> n247
  n248["Wooden sword"]
  n8 --> n248
  n3 --> n248
  n249["Stone sword"]
  n35 --> n249
  n8 --> n249
  n3 --> n249
  n45 -.-> n249
  n250["Copper sword"]
  n94 --> n250
  n49 --> n250
  n45 -.-> n250
  n251["Bronze sword"]
  n181 --> n251
  n49 --> n251
  n45 -.-> n251
  n252["Iron sword"]
  n100 --> n252
  n49 --> n252
  n103 -.-> n252
  n253["Steel sword"]
  n182 --> n253
  n49 --> n253
  n103 -.-> n253
  n254["Jug"]
  n176 --> n254
  n143 -.-> n254
  n255["Mugs"]
  n176 --> n255
  n143 -.-> n255
  n256["Candlestick"]
  n100 --> n256
  n90 --> n256
  n103 -.-> n256
  n257["Flour"]
  n258(["Seed"])
  n258 --> n257
  n259["Flatbread"]
  n257 --> n259
  n143 -.-> n259
  n260["Bread in a bowl"]
  n49 --> n260
  n259 --> n260
  n45 -.-> n260
  n261["Primrose tea"]
  n262(["Evening primrose flowers"])
  n262 --> n261
  n2 -.-> n261
  n177 -.-> n261
  n263["Flower wreath"]
  n262 --> n263
  n4 --> n263
  n264[["Framed flower"]]
  n262 --> n264
  n49 --> n264
  n45 -.-> n264
  n265["Vase of flowers"]
  n177 --> n265
  n262 --> n265
  n266[["Hand quern"]]
  n46 --> n266
  n49 --> n266
  n8 --> n266
  n45 -.-> n266
  n258 --> n257
  n266 -.-> n257
  n184 --> n257
  n266 -.-> n257
  n267["Tar torch"]
  n8 --> n267
  n57 --> n267
  n183 --> n267
  n268["Tarred cloak"]
  n57 --> n268
  n183 --> n268
  n3 --> n268
  n45 -.-> n268
  n58 -.-> n268
  n269["Watering can"]
  n49 --> n269
  n3 --> n269
  n45 -.-> n269
  n270["Waterskin"]
  n84 --> n270
  n3 --> n270
  n58 -.-> n270
  n271["Waterskin with water"]
  n272(["Waterskin with sea water"])
  n272 --> n271
  n2 -.-> n271
  n273["Meat stew"]
  n68 --> n273
  n274(["Turnip"])
  n274 --> n273
  n24 --> n273
  n271 --> n273
  n68 --> n270
  n274 --> n270
  n24 --> n270
  n271 --> n270
  n2 -.-> n273
  n177 -.-> n273
  n275["Fish soup"]
  n10 --> n275
  n24 --> n275
  n271 --> n275
  n10 --> n270
  n24 --> n270
  n271 --> n270
  n2 -.-> n275
  n177 -.-> n275
  n11 --> n275
  n24 --> n275
  n271 --> n275
  n11 --> n270
  n24 --> n270
  n271 --> n270
  n2 -.-> n275
  n177 -.-> n275
  n12 --> n275
  n24 --> n275
  n271 --> n275
  n12 --> n270
  n24 --> n270
  n271 --> n270
  n2 -.-> n275
  n177 -.-> n275
  n13 --> n275
  n24 --> n275
  n271 --> n275
  n13 --> n270
  n24 --> n270
  n271 --> n270
  n2 -.-> n275
  n177 -.-> n275
  n14 --> n275
  n24 --> n275
  n271 --> n275
  n14 --> n270
  n24 --> n270
  n271 --> n270
  n2 -.-> n275
  n177 -.-> n275
  n15 --> n275
  n24 --> n275
  n271 --> n275
  n15 --> n270
  n24 --> n270
  n271 --> n270
  n2 -.-> n275
  n177 -.-> n275
  n16 --> n275
  n24 --> n275
  n271 --> n275
  n16 --> n270
  n24 --> n270
  n271 --> n270
  n2 -.-> n275
  n177 -.-> n275
  n276["Black dye"]
  n23 --> n276
  n271 --> n276
  n23 --> n270
  n271 --> n270
  n2 -.-> n276
  n177 -.-> n276
  n277["Yellow dye"]
  n262 --> n277
  n271 --> n277
  n262 --> n270
  n271 --> n270
  n2 -.-> n277
  n177 -.-> n277
  n278["Pink dye"]
  n279(["Cranberry"])
  n279 --> n278
  n271 --> n278
  n279 --> n270
  n271 --> n270
  n2 -.-> n278
  n177 -.-> n278
  n280(["Raspberry"])
  n280 --> n278
  n271 --> n278
  n280 --> n270
  n271 --> n270
  n2 -.-> n278
  n177 -.-> n278
  n281["Violet dye"]
  n282(["Blueberry"])
  n282 --> n281
  n271 --> n281
  n282 --> n270
  n271 --> n270
  n2 -.-> n281
  n177 -.-> n281
  n283["Brown dye"]
  n185 --> n283
  n271 --> n283
  n185 --> n270
  n271 --> n270
  n2 -.-> n283
  n177 -.-> n283
  n284["White dye"]
  n285(["Chalk"])
  n285 --> n284
  n271 --> n284
  n285 --> n270
  n271 --> n270
  n2 -.-> n284
  n177 -.-> n284
  n286["Grey dye"]
  n287(["Ash"])
  n287 --> n286
  n271 --> n286
  n287 --> n270
  n271 --> n270
  n2 -.-> n286
  n177 -.-> n286
  n288["Green dye"]
  n289(["Nettle leaves"])
  n289 --> n288
  n271 --> n288
  n289 --> n270
  n271 --> n270
  n2 -.-> n288
  n177 -.-> n288
  n290["Ochre dye"]
  n291(["Ochre"])
  n291 --> n290
  n271 --> n290
  n291 --> n270
  n271 --> n270
  n2 -.-> n290
  n177 -.-> n290
  n292["Red dye"]
  n293(["Madder root"])
  n293 --> n292
  n271 --> n292
  n293 --> n270
  n271 --> n270
  n2 -.-> n292
  n177 -.-> n292
  n294["Blue dye"]
  n295(["Woad leaves"])
  n295 --> n294
  n271 --> n294
  n295 --> n270
  n271 --> n270
  n2 -.-> n294
  n177 -.-> n294
  n296["Purple dye"]
  n297(["Murex snail"])
  n297 --> n296
  n271 --> n296
  n297 --> n270
  n271 --> n270
  n2 -.-> n296
  n177 -.-> n296
  n298[["Dye vat"]]
  n49 --> n298
  n3 --> n298
  n271 --> n298
  n49 --> n270
  n3 --> n270
  n271 --> n270
  n45 -.-> n298
  n299["Roof tiles"]
  n51 --> n299
  n143 -.-> n299
  n300["Green roof tiles"]
  n299 --> n300
  n288 --> n300
  n143 -.-> n300
  n301["Slate"]
  n41 --> n301
  n45 -.-> n301
  n47 -.-> n301
  n302["Dried thyme"]
  n303(["Thyme sprigs"])
  n303 --> n302
  n67 -.-> n302
  n304["Dried mint"]
  n305(["Mint sprigs"])
  n305 --> n304
  n67 -.-> n304
  n306["Thyme tea"]
  n302 --> n306
  n271 --> n306
  n302 --> n270
  n271 --> n270
  n2 -.-> n306
  n177 -.-> n306
  n307["Mint tea"]
  n304 --> n307
  n271 --> n307
  n304 --> n270
  n271 --> n270
  n2 -.-> n307
  n177 -.-> n307
  n308["Dried fireweed"]
  n309(["Fireweed leaves"])
  n309 --> n308
  n67 -.-> n308
  n310["Fireweed tea"]
  n308 --> n310
  n271 --> n310
  n308 --> n270
  n271 --> n270
  n2 -.-> n310
  n177 -.-> n310
  n311["Vegetable stew"]
  n274 --> n311
  n24 --> n311
  n312(["Peas"])
  n312 --> n311
  n271 --> n311
  n274 --> n270
  n24 --> n270
  n312 --> n270
  n271 --> n270
  n2 -.-> n311
  n177 -.-> n311
  n313["Mushroom stew"]
  n1 --> n313
  n274 --> n313
  n271 --> n313
  n1 --> n270
  n274 --> n270
  n271 --> n270
  n2 -.-> n313
  n177 -.-> n313
  n272 --> n271
  n272 --> n79
  n2 -.-> n271
  n177 -.-> n271
  n314[["Well"]]
  n41 --> n314
  n18 --> n314
  n49 --> n314
  n3 --> n314
  n45 -.-> n314
  n315["Bucket"]
  n49 --> n315
  n3 --> n315
  n45 -.-> n315
  n316[["Window"]]
  n49 --> n316
  n96 --> n316
  n45 -.-> n316
  n317[["Window 1×2"]]
  n49 --> n317
  n96 --> n317
  n45 -.-> n317
  n318[["Window 2×1"]]
  n49 --> n318
  n96 --> n318
  n45 -.-> n318
  n319[["Window 2×2"]]
  n49 --> n319
  n96 --> n319
  n45 -.-> n319
  n320[["Window 3×2"]]
  n49 --> n320
  n96 --> n320
  n45 -.-> n320
```
