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
| 2 | Copper ore, Crystal, Poultice, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Perch, Fence, Wicket, Gate, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Live trap, Woven pouch, Workbench, Roast meat, Salted meat, Grass bedding, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Hide tent |
| 3 | Log, Roast fish, Cut stone, Arrow, Drying rack, Fat, Tooth, Salted fish, Pipe, Shell beads, Bone amulet, Kiln, Hide rug, Hide on the wall, Stone axe, Bone needle, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Slate |
| 4 | Brick, Charcoal, Planks, Log wall, Boundary post, Jerky, Leather, Dried berries, Dried mushrooms, Pastila, Dried seaweed, Fur sleeping bag, Tallow candle, Fur hat, Tooth necklace, Poncho, Stone bench, Stone table, Raft, Flatbread, Roof tiles, Dried thyme, Dried mint, Dried fireweed |
| 5 | Blueberry bush, Currant bush, Juniper bush, Madder root, Raspberry bush, Rose hip bush, Bush, Snowman, Banana plant, Big chest, Bloomery, Wooden bow, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Fireplace, Forge, Bellows, Hatch, Hatch 2×2, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Drum, Gusli, Leather bag, Leather sling, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Rain barrel, Rain catcher, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Watering can, Watering can with water, Waterskin, Waterskin with water, Waterskin with sea water, Well, Bucket, Bucket of water |
| 6 | Cloth, Copper ingot, Smoked meat, Smoked fish, Compost, Glass, Raw pot, Raw crucible, Raw oil lamp, Dye vat |
| 7 | Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Tin ore, Empty mushroom lamp, Copper hoe, Ice auger, Copper ring, Bed, Rug, Stone bed, Clay pot, Crucible, Copper axe, Copper knife, Copper needle, Oil lamp, Empty oil lamp, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Jug, Mugs, Canvas tent, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 |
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
| Rot `core:rot` | 0 | special source; spoil: Blueberry, Prickly pear fruit, Cranberry, Currant, Carrot, Mushroom, Glowing mushroom, Roast mushrooms, Morels, Nettle leaves, Puffball, Raspberry, Rose hip, Turnip, Woad leaves, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Perch, Roast fish, Apple, Banana, Cherries, Rowan, Raw meat, Roast meat, Salted meat, Salted fish, Seaweed, Evening primrose flowers, Primrose tea, Meat stew, Fish soup, Thyme sprigs, Mint sprigs, Thyme tea, Mint tea, Fireweed leaves, Fireweed tea, Vegetable stew, Mushroom stew | into recipes: Compost from rot |
| Cross `core:grave` | 0 | special source | station |
| Stone cross `core:grave_stone_cross` | 0 | special source | station |
| Headstone `core:grave_headstone` | 0 | special source | station |
| Cairn `core:grave_cairn` | 0 | special source | station |
| Brick `materials:brick` | 4 | recipe: Brick; dig: Brick | into recipes: Bloomery, Fireplace, Forge, Dutch stove; block: Brick |
| Charcoal `materials:charcoal` | 4 | recipe: Charcoal; melt: Snowman; by-product: Tar | into recipes: Snowman, Copper ingot, Glass, Bloom, Iron ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Bronze ingot, Steel ingot, Black dye; fuel |
| Cloth `materials:cloth` | 6 | recipe: Coarse cloth, Cloth from yarn, Linen cloth | into recipes: Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Bed, Rug, Stone bed, Iron chair, Iron bed, Tar torch, Tarred cloak, Canvas tent |
| Copper ore `materials:copper_ore` | 2 | dig: Copper ore | into recipes: Copper ingot |
| Copper ingot `materials:copper_bar` | 6 | recipe: Copper ingot | mends: Copper hoe, Ice auger, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword; into recipes: Copper hoe, Ice auger, Copper ring, Bronze ingot, Copper axe, Copper knife, Lantern, Copper needle, Compass, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword |
| Planks `materials:planks` | 4 | recipe: Plank of driftwood, Planks; dig: Planks | mends: Wooden shovel; into recipes: Big chest, Wooden bow, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Bellows, Hatch, Hatch 2×2, Copper hoe, Iron hoe, Ice auger, Drum, Gusli, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Copper axe, Bronze axe, Iron axe, Steel axe, Bell, Rowing boat, Copper knife, Bronze knife, Iron knife, Steel knife, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Rain barrel, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Sign, Signpost, Wall board, Bronze spear, Iron spear, Copper sword, Bronze sword, Iron sword, Steel sword, Bread in a bowl, Framed flower, Hand quern, Watering can, Dye vat, Well, Bucket, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2; block: Planks |
| Blueberry `plants:blueberry` | 0 | gather: Blueberry | into recipes: Dried blueberries, Violet dye; food |
| Blueberry bush `plants:blueberry_bush` | 5 | dig out: Blueberry | plants: Blueberry |
| Prickly pear fruit `plants:cactus_fruit` | 0 | mow: Cactus | food |
| Cranberry `plants:cranberry` | 0 | mow: Cranberry | into recipes: Dried cranberries, Cranberry pastila, Pink dye; food |
| Currant `plants:currant` | 0 | gather: Currant | into recipes: Dried currants; food |
| Currant bush `plants:currant_bush` | 5 | dig out: Currant | plants: Currant |
| Herb seeds `plants:grass_seeds` | 0 | mow: Grass, Flowers | sows: Grass |
| Carrot seeds `plants:carrot_seeds` | 0 | mow: Carrot, Herbs | grows: Carrot |
| Carrot `plants:carrot` | 0 | mow: Carrot; melt: Snowman | feeds_on: Hare; into recipes: Snowman, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Vegetable stew; food |
| Juniper bush `plants:juniper_bush` | 5 | dig out: Juniper | plants: Juniper |
| Madder root `plants:madder_root` | 5 | dig out: Madder | into recipes: Red dye |
| Mushroom `plants:mushroom` | 0 | mow: Mushrooms | into recipes: Roast mushrooms, Dried mushrooms, Mushroom stew; food |
| Glowing mushroom `plants:glow_mushroom` | 0 | mow: Glowing mushrooms | into recipes: Mushroom lamp; food |
| Roast mushrooms `plants:fried_mushrooms` | 1 | recipe: Roast mushrooms | food; cures |
| Morels `plants:morel` | 0 | mow: Morels | into recipes: Dried morels; food |
| Nettle leaves `plants:nettle_leaves` | 0 | mow: Nettle | into recipes: Green dye |
| Peas `plants:peas` | 0 | mow: Peas, Flowers | into recipes: Vegetable stew; grows: Peas; food |
| Puffball `plants:puffball` | 0 | mow: Giant puffball | food |
| Raspberry `plants:raspberry` | 0 | gather: Raspberry | into recipes: Dried raspberries, Pink dye of raspberries; food |
| Raspberry bush `plants:raspberry_bush` | 5 | dig out: Raspberry | plants: Raspberry |
| Rose hip `plants:rosehip` | 0 | gather: Rose hip | into recipes: Dried rosehips; food |
| Rose hip bush `plants:rosehip_bush` | 5 | dig out: Rose hip | plants: Rose hip |
| Bush `plants:shrub_bush` | 5 | dig out: Bush | plants: Bush |
| Turnip seeds `plants:turnip_seeds` | 0 | mow: Turnip, Tall grass | grows: Turnip |
| Turnip `plants:turnip` | 0 | mow: Turnip | feeds_on: Hare; into recipes: Meat stew, Vegetable stew, Mushroom stew; food |
| Woad leaves `plants:woad_leaves` | 0 | mow: Woad | into recipes: Blue dye |
| Crystal `resources:crystal` | 2 | dig: Crystal | into recipes: Crystal pendant, Gold circlet; block: Crystal |
| Fiber `resources:fiber` | 0 | dig: Grass; mow: Grass, Cactus, Cattail, Clover, Fern, Tall grass, Herbs, Sedge, Madder, Shy mimosa, Monstera, Nettle, Reed | into recipes: Cord, Bandage, Campfire, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Sling, Torch, Woven pouch, Arrows, Compost from grass, Grass bedding, Tallow candle, Bone-tipped arrows, Flower wreath |
| Cord `materials:cord` | 1 | recipe: Cord | mends: Fishing rod, Sling, Wooden bow, Stone hoe, Winter rod, Stone axe, Stone pickaxe, Stone scythe, Stone sickle, Stone sword; into recipes: Boundary post, Fence, Wicket, Gate, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Live trap, Woven pouch, Workbench, Big chest, Wooden bow, Hood, Linen shirt, Kilt, Linen trousers, Drying rack, Smokehouse, Compost bin, Grass bedding, Fur sleeping bag, Canvas backpack, Bellows, Empty mushroom lamp, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Stone hoe, Ice pick, Winter rod, Drum, Gusli, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Leather bag, Leather sling, Loom, Coarse cloth, Barrel, Hide on the wall, Brine tub, Door wreath, Wall shelf, Stone axe, Bell, Raft, Flint knife, Stone pickaxe, Wooden pickaxe, Amber pendant, Crystal pendant, Rain barrel, Rain catcher, Stone scythe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Stone sword, Tarred cloak, Hide tent, Canvas tent, Watering can, Waterskin, Dye vat, Well, Bucket |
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
| Branch `resources:branch` | 0 | gather: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Cherry, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Oak, Palm, Pine, Poplar, Red maple, Rowan, Spruce, Willow, Blueberry, Currant, Juniper, Raspberry, Rose hip, Bush, Banana; melt: Snowman | mends: Wooden pickaxe, Wooden scythe, Wooden sword; into recipes: Campfire, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Wattle, Snowman, Boundary post, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Torch, Live trap, Workbench, Arrows, Drying rack, Roast meat, Compost bin, Stone hoe, Ice pick, Winter rod, Pipe, Loom, Hide on the wall, Door wreath, Potter's wheel, Bone glue, Sundew glue, Stone axe, Bone-tipped arrows, Flint knife, Stone pickaxe, Wooden pickaxe, Rain catcher, Stone scythe, Wooden scythe, Wooden shovel, Stone sickle, Copper sickle, Iron sickle, Sign, Signpost, Snowshoes, Flint spear, Wooden sword, Stone sword, Hand quern, Tar torch, Hide tent, Canvas tent; fuel |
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
| Apple `plants:apple` | 0 | gather: Apple tree | into recipes: Apple pastila, Cranberry pastila, Rowan pastila; food |
| Banana `plants:banana` | 0 | gather: Banana | food |
| Banana plant `plants:banana_bush` | 5 | dig out: Banana | plants: Banana |
| Cherries `plants:cherry` | 0 | gather: Cherry | into recipes: Dried cherries; food |
| Acorn `plants:acorn` | 0 | mow: Oak sapling; gather: Oak | into recipes: Roasted acorns, Brown dye; grows: Oak sapling |
| Coconut `plants:coconut` | 0 | gather: Palm | food |
| Rowan `plants:rowan` | 0 | gather: Rowan | into recipes: Dried rowan berries, Rowan pastila; food |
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
| Fish trap `tools:fish_trap` | 2 | recipe: Fish trap | stores things: 4 slots |
| Fishing rod `tools:fishing_rod` | 2 | recipe: Fishing rod | tool: fishing rod |
| Bait `tools:bait` | 1 | recipe: Bait | into recipes: Fishing rod, Winter rod, Fish trap |
| Ladder `tools:ladder` | 2 | recipe: Ladder | station |
| Sling `tools:cord_sling` | 2 | recipe: Sling | tool: sling |
| Pebbles `tools:sling_stone` | 1 | recipe: Pebbles | into recipes: Sling, Leather sling |
| Stairs `tools:stairs` | 0 | special source | station |
| Torch `tools:torch` | 1 | recipe: Torch | light |
| Live trap `tools:trap` | 2 | recipe: Live trap | stores things: 2 slots |
| Caught hare `tools:live_rabbit` | 0 | trap: Hare | — |
| Woven pouch `tools:wicker_bag` | 2 | recipe: Woven pouch | — |
| Workbench `tools:workbench` | 2 | recipe: Workbench | station of recipes: Cut stone, Big chest, Bloomery, Wooden bow, Arrows, Chest, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Door, Door 2×2, Door 2×3, Gate 3×3, Drying rack, Smokehouse, Plank of driftwood, Compost bin, Fireplace, Forge, Anvil, Bellows, Empty mushroom lamp, Hatch, Hatch 2×2, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Copper hoe, Ice auger, Drum, Gusli, Copper ring, Kiln, Loom, Poncho, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Hide rug, Hide on the wall, Brine tub, Stone bench, Stone table, Stone bed, Dutch stove, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Stone axe, Planks, Copper axe, Bronze axe, Bell, Rowing boat, Composite bow, Bone-tipped arrows, Copper knife, Bronze knife, Lantern, Copper needle, Bronze needle, Stone pickaxe, Copper pickaxe, Bronze pickaxe, Rain barrel, Rain catcher, Stone scythe, Copper scythe, Bronze scythe, Wooden shovel, Copper shovel, Bronze shovel, Copper sickle, Wall board, Bronze spear, Stone sword, Copper sword, Bronze sword, Bread in a bowl, Framed flower, Hand quern, Tarred cloak, Watering can, Dye vat, Slate, Well, Bucket, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2; tools are mended here |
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
| Drying rack `tools:drying_rack` | 3 | recipe: Drying rack | station of recipes: Jerky, Leather, Dried blueberries, Dried raspberries, Dried currants, Dried cranberries, Dried cherries, Dried rowan berries, Dried rosehips, Dried mushrooms, Dried morels, Apple pastila, Cranberry pastila, Rowan pastila, Dried seaweed, Dried thyme, Dried mint, Dried fireweed |
| Small carcass `animals:small_carcass` | 0 | hunt: Wild cat, Crow, Duck, Fox, Black grouse, Hedgehog, Owl, Hare, Squirrel; spoil: Carcass | into recipes: Butcher a small carcass |
| Carcass `animals:carcass` | 0 | hunt: Bear, Boar, Deer, Wolf | into recipes: Butcher a carcass |
| Raw meat `animals:raw_meat` | 1 | recipe: Butcher a small carcass, Butcher a carcass | into recipes: Roast meat, Jerky, Salted meat, Smoked meat, Meat stew; food |
| Roast meat `animals:roasted_meat` | 2 | recipe: Roast meat | food; cures |
| Hide `animals:hide` | 1 | by-product: Butcher a small carcass, Butcher a carcass | into recipes: Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Drum, Hide rug, Hide on the wall, Snowshoes, Hide tent |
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
| Dried berries `plants:dried_berries` | 4 | recipe: Dried blueberries, Dried raspberries, Dried currants, Dried cranberries, Dried cherries, Dried rowan berries, Dried rosehips | food |
| Dried mushrooms `plants:dried_mushrooms` | 4 | recipe: Dried mushrooms, Dried morels | food |
| Pastila `plants:pastila` | 4 | recipe: Apple pastila, Cranberry pastila, Rowan pastila | food; cures |
| Driftwood `resources:driftwood` | 0 | wash: Sand | into recipes: Plank of driftwood; fuel |
| Seaweed `resources:seaweed` | 0 | wash: Sand | into recipes: Dried seaweed, Compost from seaweed; food |
| Dried seaweed `resources:dried_seaweed` | 4 | recipe: Dried seaweed | food |
| Compost bin `plants:compost_bin` | 5 | recipe: Compost bin | station of recipes: Compost from rot, Compost from seaweed, Compost from grass |
| Compost `plants:compost` | 6 | recipe: Compost from rot, Compost from seaweed, Compost from grass | — |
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
| Pipe `tools:pipe` | 3 | recipe: Pipe | — |
| Drum `tools:drum` | 5 | recipe: Drum | — |
| Gusli `tools:gusli` | 5 | recipe: Gusli | — |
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
| Hide tent `tools:hide_tent` | 2 | recipe: Hide tent | station |
| Canvas tent `tools:tent` | 7 | recipe: Canvas tent | station |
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
| Cloth `materials:cloth` | Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Bed, Rug, Stone bed, Iron chair, Iron bed, Tar torch, Tarred cloak, Canvas tent | Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Bed, Rug, Stone bed, Canvas tent, Tar torch, Tarred cloak, Iron chair, Iron bed |
| Copper ingot `materials:copper_bar` | Copper hoe, Ice auger, Copper ring, Bronze ingot, Copper axe, Copper knife, Lantern, Copper needle, Compass, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword | Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Lantern, Bronze ingot, Compass, Tin ore, Empty lantern, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Tin ingot, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Anvil, Dutch stove, Steel ingot, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword |
| Planks `materials:planks` | Big chest, Wooden bow, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Bellows, Hatch, Hatch 2×2, Copper hoe, Iron hoe, Ice auger, Drum, Gusli, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Copper axe, Bronze axe, Iron axe, Steel axe, Bell, Rowing boat, Copper knife, Bronze knife, Iron knife, Steel knife, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Rain barrel, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Sign, Signpost, Wall board, Bronze spear, Iron spear, Copper sword, Bronze sword, Iron sword, Steel sword, Bread in a bowl, Framed flower, Hand quern, Watering can, Dye vat, Well, Bucket, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | Big chest, Wooden bow, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Bellows, Hatch, Hatch 2×2, Drum, Gusli, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Rain barrel, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Watering can, Well, Bucket, Copper hoe, Ice auger, Bed, Copper axe, Copper knife, Copper pickaxe, Copper scythe, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Bronze axe, Bell, Bronze knife, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Rose hip bush, Bush, Banana plant, Madder root, Watering can with water, Bucket of water, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Composite bow, Smoked meat, Smoked fish, Compost, Cloth, Rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Tin ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Stone bed, Canvas tent, Tar torch, Tarred cloak, Iron chair, Iron bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Bronze ingot, Iron ingot, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Oil lamp, Bone glue, Tar, Roasted acorns, Primrose tea, Vase of flowers, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Steel ingot, Bronze needle, Anvil, Dutch stove, Safe, Iron needle, Iron sickle, Candlestick, Lantern, Green roof tiles, Steel needle, Compass, Empty lantern |
| Blueberry `plants:blueberry` | Dried blueberries, Violet dye | Dried berries, Violet dye |
| Cranberry `plants:cranberry` | Dried cranberries, Cranberry pastila, Pink dye | Pink dye |
| Carrot `plants:carrot` | Snowman, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Vegetable stew | Snowman, Meat stew, Fish soup, Vegetable stew |
| Mushroom `plants:mushroom` | Roast mushrooms, Dried mushrooms, Mushroom stew | Roast mushrooms, Dried mushrooms, Mushroom stew |
| Raspberry `plants:raspberry` | Dried raspberries, Pink dye of raspberries | — |
| Turnip `plants:turnip` | Meat stew, Vegetable stew, Mushroom stew | Meat stew, Vegetable stew, Mushroom stew |
| Crystal `resources:crystal` | Crystal pendant, Gold circlet | Crystal pendant, Gold circlet |
| Fiber `resources:fiber` | Cord, Bandage, Campfire, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Sling, Torch, Woven pouch, Arrows, Compost from grass, Grass bedding, Tallow candle, Bone-tipped arrows, Flower wreath | Cord, Bandage, Straw hat, Flower wreath, Campfire, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Sling, Torch, Woven pouch, Grass bedding, Arrow, Tallow candle, Ash, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Live trap, Workbench, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Hide tent, Drying rack, Shell beads, Bone amulet, Hide on the wall, Stone axe, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Fur sleeping bag, Fur hat, Tooth necklace, Boundary post, Big chest, Wooden bow, Smokehouse, Compost bin, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Drum, Gusli, Leather bag, Leather sling, Loom, Barrel, Brine tub, Wall shelf, Raft, Rain barrel, Rain catcher, Watering can, Waterskin, Well, Bucket, Cloth, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Empty mushroom lamp, Canvas tent, Dye vat, Tarred cloak, Bell, Crystal pendant, Poultice, Candlestick, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Copper ore, Crystal, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Log, Watering can with water, Waterskin with water, Waterskin with sea water, Bucket of water, Grey dye, Composite bow, Bandana, Bed, Rug, Stone bed, Tar torch, Iron chair, Iron bed, Mushroom lamp, Roast fish, Salted fish, Smoked fish, Fish soup, Cut stone, Kiln, Hide rug, Slate, Planks, Poncho, Stone bench, Stone table, Bloomery, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Fireplace, Forge, Hatch, Hatch 2×2, Table, Stool, Cupboard, Wide cupboard, Chair, Bench, Bookcase, Wide bookcase, Potter's wheel, Wooden shovel, Wall board, Bread in a bowl, Framed flower, Hand quern, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Anvil, Dutch stove, Fat, Tooth, Pipe, Bone needle, Copper ingot, Gold circlet, White dye, Jerky, Leather, Dried berries, Dried mushrooms, Pastila, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Log wall, Charcoal, Tar, Smoked meat, Compost, Meat stew, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Rose hip bush, Bush, Banana plant, Madder root, Tin ore, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Sign, Signpost, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Bronze ingot, Compass, Snowman, Glass, Tin ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Green roof tiles, Brick, Flatbread, Roof tiles, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Raw pot, Raw crucible, Raw oil lamp, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold goblet, Silver goblet, Iron sickle, Oil lamp, Bone glue, Roasted acorns, Primrose tea, Vase of flowers |
| Cord `materials:cord` | Boundary post, Fence, Wicket, Gate, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Live trap, Woven pouch, Workbench, Big chest, Wooden bow, Hood, Linen shirt, Kilt, Linen trousers, Drying rack, Smokehouse, Compost bin, Grass bedding, Fur sleeping bag, Canvas backpack, Bellows, Empty mushroom lamp, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Stone hoe, Ice pick, Winter rod, Drum, Gusli, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Leather bag, Leather sling, Loom, Coarse cloth, Barrel, Hide on the wall, Brine tub, Door wreath, Wall shelf, Stone axe, Bell, Raft, Flint knife, Stone pickaxe, Wooden pickaxe, Amber pendant, Crystal pendant, Rain barrel, Rain catcher, Stone scythe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Stone sword, Tarred cloak, Hide tent, Canvas tent, Watering can, Waterskin, Dye vat, Well, Bucket | Fence, Wicket, Gate, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Live trap, Woven pouch, Workbench, Grass bedding, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Hide tent, Drying rack, Shell beads, Bone amulet, Hide on the wall, Stone axe, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Fur sleeping bag, Fur hat, Tooth necklace, Boundary post, Big chest, Wooden bow, Smokehouse, Compost bin, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Drum, Gusli, Leather bag, Leather sling, Loom, Barrel, Brine tub, Wall shelf, Raft, Rain barrel, Rain catcher, Watering can, Waterskin, Well, Bucket, Cloth, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Empty mushroom lamp, Canvas tent, Dye vat, Tarred cloak, Bell, Crystal pendant, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Copper ore, Crystal, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Log, Watering can with water, Waterskin with water, Waterskin with sea water, Bucket of water, Composite bow, Bandana, Bed, Rug, Stone bed, Tar torch, Iron chair, Iron bed, Mushroom lamp, Roast fish, Salted fish, Smoked fish, Fish soup, Cut stone, Arrow, Kiln, Hide rug, Slate, Planks, Poncho, Stone bench, Stone table, Bloomery, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Fireplace, Forge, Hatch, Hatch 2×2, Table, Stool, Cupboard, Wide cupboard, Chair, Bench, Bookcase, Wide bookcase, Potter's wheel, Wooden shovel, Wall board, Bread in a bowl, Framed flower, Hand quern, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Anvil, Dutch stove, Fat, Tooth, Pipe, Bone needle, Copper ingot, Gold circlet, White dye, Jerky, Leather, Dried berries, Dried mushrooms, Pastila, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Log wall, Charcoal, Tar, Smoked meat, Compost, Meat stew, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Rose hip bush, Bush, Banana plant, Madder root, Tin ore, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Sign, Signpost, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Tallow candle, Bronze ingot, Compass, Snowman, Glass, Tin ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Green roof tiles, Brick, Flatbread, Roof tiles, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Raw pot, Raw crucible, Raw oil lamp, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold goblet, Silver goblet, Iron sickle, Candlestick, Oil lamp, Bone glue, Roasted acorns, Primrose tea, Vase of flowers |
| Moss `plants:moss` | Bandage, Poultice | Bandage, Poultice |
| Salt `resources:salt` | Salted meat, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish | Salted meat, Salted fish |
| Sand `resources:sand` | Glass, Raw crucible | Glass, Raw crucible, Empty mushroom lamp, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Lantern, Compass, Crucible, Empty lantern, Mushroom lamp, Bronze ingot, Steel ingot, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Anvil, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick |
| Clay `resources:clay` | Bloomery, Smokehouse, Fireplace, Forge, Kiln, Brick, Dutch stove, Raw pot, Raw crucible, Raw oil lamp, Roof tiles | Kiln, Brick, Roof tiles, Bloomery, Smokehouse, Fireplace, Forge, Raw pot, Raw crucible, Raw oil lamp, Dutch stove, Green roof tiles, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Flatbread, Charcoal, Tar, Bloom, Steel ingot, Smoked meat, Smoked fish, Copper ingot, Glass, Tin ingot, Bronze ingot, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Oil lamp, Bone glue, Roasted acorns, Primrose tea, Vase of flowers, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Bread in a bowl, Snowman, Rowing boat, Lantern, Tar torch, Tarred cloak, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Compass, Empty mushroom lamp, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick, Empty lantern, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Composite bow, Mushroom lamp |
| Stone `resources:stone` | Pebbles, Cut stone, Bloomery, Smokehouse, Fireplace, Forge, Ice pick, Kiln, Brine tub, Potter's wheel, Slate, Well | Pebbles, Ice pick, Cut stone, Kiln, Slate, Bloomery, Smokehouse, Fireplace, Forge, Brine tub, Potter's wheel, Well, Stone bench, Stone table, Hand quern, Stone bed, Brick, Flatbread, Roof tiles, Charcoal, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Tar, Green roof tiles, Bloom, Steel ingot, Smoked meat, Smoked fish, Copper ingot, Glass, Tin ingot, Bronze ingot, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Raw pot, Raw crucible, Raw oil lamp, Oil lamp, Dutch stove, Bread in a bowl, Snowman, Black dye, Bone glue, Roasted acorns, Primrose tea, Vase of flowers, Meat stew, Fish soup, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Rowing boat, Lantern, Tar torch, Tarred cloak, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Compass, Empty mushroom lamp, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Gold block, Gold ring, Gold circlet, Gold goblet, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Candlestick, Empty lantern, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Composite bow, Mushroom lamp |
| Flint `resources:flint` | Fishing rod, Arrows, Stone hoe, Winter rod, Stone axe, Flint knife, Stone pickaxe, Stone scythe, Stone sickle, Flint spear, Stone sword | Fishing rod, Stone hoe, Winter rod, Flint knife, Stone sickle, Flint spear, Arrow, Stone axe, Stone pickaxe, Stone scythe, Stone sword, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Log, Roast fish, Salted fish, Smoked fish, Fish soup, Fat, Tooth, Pipe, Shell beads, Bone amulet, Bone needle, Amber pendant, Tooth necklace, Planks, Log wall, Boundary post, Charcoal, Raft, Well, Tar, Anvil, Leather, Tallow candle, Big chest, Wooden bow, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Bellows, Hatch, Hatch 2×2, Drum, Gusli, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Rain barrel, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Watering can, Bucket, Copper hoe, Ice auger, Bed, Copper axe, Copper knife, Copper pickaxe, Copper scythe, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Bronze axe, Bell, Bronze knife, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Snowman, Copper ingot, Glass, Black dye, Tin ingot, Bronze ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Lantern, Tar torch, Tarred cloak, Fur sleeping bag, Fur hat, Poncho, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Waterskin, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Canvas tent, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Rose hip bush, Bush, Banana plant, Madder root, Watering can with water, Bucket of water, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Empty lantern, Gold block, Platinum block, Silver block, Iron chair, Iron bed, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron sickle, Candlestick, Compass, Rain catcher, Composite bow, Waterskin with water, Waterskin with sea water, Copper ring, Copper needle, Copper sickle, Empty mushroom lamp, Bronze needle, Dutch stove, Smoked meat, Compost, Cloth, Rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Meat stew, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Mushroom lamp, Stone bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Green roof tiles, Oil lamp, Bone glue, Roasted acorns, Primrose tea, Vase of flowers |
| Branch `resources:branch` | Campfire, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Wattle, Snowman, Boundary post, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Torch, Live trap, Workbench, Arrows, Drying rack, Roast meat, Compost bin, Stone hoe, Ice pick, Winter rod, Pipe, Loom, Hide on the wall, Door wreath, Potter's wheel, Bone glue, Sundew glue, Stone axe, Bone-tipped arrows, Flint knife, Stone pickaxe, Wooden pickaxe, Rain catcher, Stone scythe, Wooden scythe, Wooden shovel, Stone sickle, Copper sickle, Iron sickle, Sign, Signpost, Snowshoes, Flint spear, Wooden sword, Stone sword, Hand quern, Tar torch, Hide tent, Canvas tent | Campfire, Wattle, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Torch, Live trap, Workbench, Roast meat, Stone hoe, Ice pick, Winter rod, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Hide tent, Arrow, Drying rack, Pipe, Hide on the wall, Stone axe, Stone pickaxe, Stone scythe, Stone sword, Roast fish, Boundary post, Compost bin, Loom, Potter's wheel, Rain catcher, Wooden shovel, Sign, Signpost, Hand quern, Snowman, Copper sickle, Canvas tent, Bone glue, Tar torch, Iron sickle, Ash, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Copper ore, Crystal, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Log, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Rose hip bush, Bush, Banana plant, Madder root, Composite bow, Grey dye, Salted fish, Smoked fish, Fish soup, Cut stone, Kiln, Hide rug, Slate, Planks, Fur hat, Poncho, Stone bench, Stone table, Big chest, Bloomery, Wooden bow, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Fireplace, Forge, Bellows, Hatch, Hatch 2×2, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Drum, Gusli, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Rain barrel, Wall board, Bread in a bowl, Framed flower, Watering can, Well, Bucket, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Empty mushroom lamp, Copper hoe, Ice auger, Copper ring, Bed, Stone bed, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Tarred cloak, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Anvil, Dutch stove, Fat, Tooth, Shell beads, Bone amulet, Bone needle, Amber pendant, Tooth necklace, Copper ingot, Crystal pendant, Gold circlet, White dye, Jerky, Leather, Dried berries, Dried mushrooms, Pastila, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Log wall, Charcoal, Raft, Tar, Compost, Cloth, Rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Watering can with water, Bucket of water, Tin ore, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Mushroom lamp, Tallow candle, Bronze ingot, Compass, Leather bag, Leather sling, Waterskin, Canvas backpack, Thyme tea, Mint tea, Fireweed tea, Glass, Black dye, Tin ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Iron chair, Iron bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Brick, Flatbread, Roof tiles, Green roof tiles, Smoked meat, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold goblet, Silver goblet, Candlestick, Fur sleeping bag, Waterskin with water, Waterskin with sea water, Oil lamp, Roasted acorns, Primrose tea, Vase of flowers, Meat stew, Yellow dye, Pink dye, Violet dye, Brown dye, Green dye, Ochre dye, Blue dye, Purple dye, Vegetable stew, Mushroom stew |
| Log `resources:log` | Log wall, Boundary post, Anvil, Charcoal, Tar, Planks, Raft, Well | Log wall, Boundary post, Charcoal, Raft, Well, Tar, Anvil, Snowman, Copper ingot, Glass, Black dye, Tin ingot, Bronze ingot, Bloom, Gold ingot, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Rowing boat, Lantern, Tar torch, Tarred cloak, Empty lantern, Gold block, Platinum block, Silver block, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron spear, Iron sword, Steel sword, Candlestick, Compass, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Empty mushroom lamp, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Dutch stove, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Mushroom lamp |
| Roach `animals:roach` | Roast fish, Salted fish, Smoked fish, Fish soup | Roast fish, Salted fish, Smoked fish, Fish soup |
| Pike `animals:pike` | Roast fish, Salted fish, Smoked fish, Fish soup | — |
| Salmon `animals:salmon` | Roast fish, Salted fish, Smoked fish, Fish soup | — |
| Cod `animals:cod` | Roast fish, Salted fish, Smoked fish, Fish soup | — |
| Parrotfish `animals:parrotfish` | Roast fish, Salted fish, Smoked fish, Fish soup | — |
| Catfish `animals:catfish` | Roast fish, Salted fish, Smoked fish, Fish soup | — |
| Perch `animals:perch` | Roast fish, Salted fish, Smoked fish, Fish soup | — |
| Apple `plants:apple` | Apple pastila, Cranberry pastila, Rowan pastila | Pastila |
| Acorn `plants:acorn` | Roasted acorns, Brown dye | Roasted acorns, Brown dye |
| Rowan `plants:rowan` | Dried rowan berries, Rowan pastila | — |
| Bait `tools:bait` | Fishing rod, Winter rod, Fish trap | — |
| Pebbles `tools:sling_stone` | Sling, Leather sling | — |
| Cut stone `materials:cut_stone` | Stone bench, Stone table, Stone bed, Hand quern | Stone bench, Stone table, Hand quern, Stone bed |
| Arrow `tools:arrow` | Wooden bow, Composite bow | — |
| Raw meat `animals:raw_meat` | Roast meat, Jerky, Salted meat, Smoked meat, Meat stew | Roast meat, Salted meat, Jerky, Smoked meat, Meat stew |
| Hide `animals:hide` | Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Drum, Hide rug, Hide on the wall, Snowshoes, Hide tent | Snowshoes, Hide tent, Hide rug, Hide on the wall, Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Drum, Bellows, Leather trousers, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Canvas backpack, Composite bow, Waterskin with water, Waterskin with sea water, Dye vat, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Green roof tiles |
| Bone `animals:bone` | Bone amulet, Bone glue, Composite bow, Bone-tipped arrows, Bone needle | Bone amulet, Bone needle, Bone glue, Composite bow, Fur sleeping bag, Fur hat, Poncho, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Waterskin, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Canvas tent, Tarred cloak, Waterskin with water, Waterskin with sea water, Dye vat, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Green roof tiles |
| Fat `animals:fat` | Leather, Tallow candle | Leather, Tallow candle, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Canvas backpack, Composite bow, Candlestick, Waterskin with water, Waterskin with sea water, Dye vat, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Green roof tiles |
| Leather `materials:leather` | Canvas backpack, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Composite bow, Rain catcher, Waterskin | Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Canvas backpack, Composite bow, Waterskin with water, Waterskin with sea water, Dye vat, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Green roof tiles |
| Seaweed `resources:seaweed` | Dried seaweed, Compost from seaweed | Dried seaweed |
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
| Hands, no station | — | 0 | Cord, Bandage, Campfire, Log wall, Wattle, Snowman, Boundary post, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Bait, Ladder, Sling, Pebbles, Torch, Live trap, Woven pouch, Workbench, Butcher a small carcass, Butcher a carcass, Salted meat, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Grass bedding, Fur sleeping bag, Tallow candle, Canvas backpack, Mushroom lamp, Stone hoe, Ice pick, Winter rod, Pipe, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Leather bag, Leather sling, Fluffy yarn, Linen thread, Door wreath, Raft, Flint knife, Bone needle, Wooden pickaxe, Amber pendant, Wooden scythe, Stone sickle, Sign, Signpost, Snowshoes, Flint spear, Wooden sword, Flour, Flower wreath, Vase of flowers, Tar torch, Hide tent, Canvas tent, Waterskin | — |
| Campfire `core:campfire` | `campfire` | 0 | Roast mushrooms, Poultice, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast meat, Bone glue, Roasted acorns, Sundew glue, Primrose tea, Boil sea water, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Thyme tea, Mint tea, Fireweed tea, Vegetable stew, Mushroom stew, Boil sea water in a pot | burns: put out and lit with fuel |
| Workbench `tools:workbench` | `workbench` | 2 | Cut stone, Big chest, Bloomery, Wooden bow, Arrows, Chest, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Door, Door 2×2, Door 2×3, Gate 3×3, Drying rack, Smokehouse, Plank of driftwood, Compost bin, Fireplace, Forge, Anvil, Bellows, Empty mushroom lamp, Hatch, Hatch 2×2, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Copper hoe, Ice auger, Drum, Gusli, Copper ring, Kiln, Loom, Poncho, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Hide rug, Hide on the wall, Brine tub, Stone bench, Stone table, Stone bed, Dutch stove, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Stone axe, Planks, Copper axe, Bronze axe, Bell, Rowing boat, Composite bow, Bone-tipped arrows, Copper knife, Bronze knife, Lantern, Copper needle, Bronze needle, Stone pickaxe, Copper pickaxe, Bronze pickaxe, Rain barrel, Rain catcher, Stone scythe, Copper scythe, Bronze scythe, Wooden shovel, Copper shovel, Bronze shovel, Copper sickle, Wall board, Bronze spear, Stone sword, Copper sword, Bronze sword, Bread in a bowl, Framed flower, Hand quern, Tarred cloak, Watering can, Dye vat, Slate, Well, Bucket, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | tools are mended here |
| Bloomery `tools:bloomery` | `bloomery` | 5 | Bloom, Steel ingot | burns: put out and lit with fuel |
| Drying rack `tools:drying_rack` | `drying_rack` | 3 | Jerky, Leather, Dried blueberries, Dried raspberries, Dried currants, Dried cranberries, Dried cherries, Dried rowan berries, Dried rosehips, Dried mushrooms, Dried morels, Apple pastila, Cranberry pastila, Rowan pastila, Dried seaweed, Dried thyme, Dried mint, Dried fireweed | — |
| Smokehouse `animals:smokehouse` | `smokehouse` | 5 | Smoked meat, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish | burns: put out and lit with fuel |
| Compost bin `plants:compost_bin` | `compost_bin` | 5 | Compost from rot, Compost from seaweed, Compost from grass | — |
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
| Fish trap `tools:fish_trap` | 2 | Branch, Fiber | Cord | — | — |
| Fishing rod `tools:fishing_rod` | 2 | Branch, Flint, Fiber | Cord | — | — |
| Flint knife `tools:flint_knife` | 2 | Flint, Branch, Fiber | Cord | — | — |
| Flint spear `tools:flint_spear` | 2 | Branch, Flint, Fiber | Cord | — | — |
| Gate `tools:gate` | 2 | Branch, Fiber | Cord | — | — |
| Grass cape `tools:grass_cape` | 2 | Fiber | Cord | — | — |
| Grass bedding `tools:grass_mat` | 2 | Fiber | Cord | — | — |
| Feather ornament `tools:hair_feather` | 2 | Feather, Fiber | Cord | — | — |
| Hide tent `tools:hide_tent` | 2 | Branch, Small carcass, Fiber | Hide, Cord | — | — |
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
| Pipe `tools:pipe` | 3 | Branch, Flint, Fiber | Cord | — | Flint knife |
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
| Dried berries `plants:dried_berries` | 4 | Blueberry, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried fireweed `plants:dried_fireweed` | 4 | Fireweed leaves, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried mint `plants:dried_mint` | 4 | Mint sprigs, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried mushrooms `plants:dried_mushrooms` | 4 | Mushroom, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried thyme `plants:dried_thyme` | 4 | Thyme sprigs, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Flatbread `plants:flatbread` | 4 | Seed, Stone, Clay, Branch, Fiber | Flour, Cord | Kiln, Workbench | — |
| Pastila `plants:pastila` | 4 | Apple, Branch, Fiber | Cord | Drying rack, Workbench | — |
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
| Compost bin `plants:compost_bin` | 5 | Branch, Driftwood, Fiber, Flint | Planks, Cord | Workbench | Stone axe |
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
| Drum `tools:drum` | 5 | Driftwood, Small carcass, Fiber, Branch, Flint | Planks, Hide, Cord | Workbench | Stone axe |
| Fireplace `tools:fireplace` | 5 | Stone, Clay, Branch, Fiber | Brick, Cord | Workbench, Kiln | — |
| Forge `tools:forge` | 5 | Stone, Clay, Branch, Fiber | Brick, Cord | Workbench, Kiln | — |
| Fur boots `tools:fur_boots` | 5 | Small carcass, Fiber, Branch, Carcass, Flint | Hide, Leather, Cord, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Fur coat `tools:fur_coat` | 5 | Small carcass, Fiber, Branch, Carcass, Flint | Hide, Leather, Cord, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Gusli `tools:gusli` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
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
| Compost `plants:compost` | 6 | Rot, Branch, Driftwood, Fiber, Flint | Planks, Cord | Compost bin, Workbench | Stone axe |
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
| Canvas tent `tools:tent` | 7 | Branch, Fiber, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Loom, Workbench | Bone needle, Flint knife, Stone axe |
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
- Stations: **Campfire**, **Fish trap**, **Live trap**, **Workbench**, Smokehouse, Compost bin, Potter's wheel, Rain barrel, Hand quern, Well.
- Materials: **Caught hare**, **Cord**, Ash, Chalk, Arrow, Fat, Tooth, **Raft**, Madder root, Watering can, Bucket, Bucket of water, Compost, Raw pot, Raw crucible, Raw oil lamp.
- Food: Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Perch, Roast fish, Salted fish, Smoked meat, Smoked fish.
- Light: **Torch**, Tallow candle.
- Clothes and bags: Grass cape, Leg wraps, Bast shoes, Fiber tunic, Woven pouch, Braided bracelet, Feather ornament, Shell beads, Bone amulet, Amber pendant, Tooth necklace.
- Construction: **Fence**, **Wicket**, **Gate**, **Ladder**, **Boundary post**, Door, Door 2×2, Door 2×3, Gate 3×3, Hatch, Hatch 2×2.
- Blocks: Crystal, Ice, Log, Cut stone, Slate, Planks, Log wall.
- Furniture: Grass bedding, Stone bench, Stone table, Big chest, Chest, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase.
- Planting: Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Rose hip bush, Bush, Banana plant.
- Music: **Pipe**, **Drum**, **Gusli**.
- Decor: Ammonite, Fossil bone, Leaf imprint, Geode, Door wreath, Hide rug, Hide on the wall, Wall shelf, Sign, Signpost, Wall board, Framed flower.

### 2. Wood, bone and leather `core:bone_leather`

Butchering, drying rack, leather from hide and fat, bone needle and glue, candle, bows and sling, cloth. Chains of up to 8 steps from the start.

- Tools: Leather sling.
- Stations: **Drying rack**, **Loom**, **Rain catcher**, Dye vat.
- Materials: **Leather**, Dried thyme, Dried mint, Dried fireweed, **Waterskin**, **Waterskin with water**, **Waterskin with sea water**, **Cloth**.
- Food: Jerky, Dried berries, Dried mushrooms, Pastila, Dried seaweed.
- Clothes and bags: **Snowshoes**, **Fur hat**, **Poncho**, **Fur coat**, **Leather trousers**, **Fur boots**, **Leather hat**, **Leather vest**, **Leather apron**, **Sandals**, **Moccasins**, **High boots**, Leather bag, **Bandana**, **Hood**, **Linen shirt**, **Kilt**, **Linen trousers**, Canvas backpack.
- Furniture: **Hide tent**, **Fur sleeping bag**, Bed, Stone bed, **Canvas tent**.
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
    b8["Fish trap"]
    b9["Fishing rod"]
    b10["Ladder"]
    b11["Sling"]
    b12["Torch"]
    b13["Live trap"]
    b14["Caught hare"]
    b15["Workbench"]
    b17["Wooden bow"]
    b24["Smokehouse"]
    b26["Compost bin"]
    b44["Stone hoe"]
    b47["Ice pick"]
    b49["Winter rod"]
    b50["Pipe"]
    b51["Drum"]
    b52["Gusli"]
    b58["Potter's wheel"]
    b61["Stone axe"]
    b67["Raft"]
    b70["Flint knife"]
    b75["Bone needle"]
    b81["Stone pickaxe"]
    b82["Wooden pickaxe"]
    b87["Rain barrel"]
    b89["Stone scythe"]
    b90["Wooden scythe"]
    b95["Wooden shovel"]
    b100["Stone sickle"]
    b104["Flint spear"]
    b107["Wooden sword"]
    b108["Stone sword"]
    b113["Hand quern"]
    b117["Watering can with water"]
    b122["Well"]
  end
  subgraph e2["2. Wood, bone and leather"]
    b1["Cloth"]
    b18["Bandana"]
    b19["Hood"]
    b20["Linen shirt"]
    b21["Kilt"]
    b22["Linen trousers"]
    b23["Drying rack"]
    b25["Leather"]
    b27["Fur sleeping bag"]
    b34["Fur hat"]
    b35["Fur coat"]
    b36["Leather trousers"]
    b37["Fur boots"]
    b38["Leather hat"]
    b39["Leather vest"]
    b40["Leather apron"]
    b41["Sandals"]
    b42["Moccasins"]
    b43["High boots"]
    b54["Leather sling"]
    b55["Loom"]
    b56["Poncho"]
    b88["Rain catcher"]
    b103["Snowshoes"]
    b115["Hide tent"]
    b116["Canvas tent"]
    b118["Waterskin"]
    b119["Waterskin with water"]
    b120["Waterskin with sea water"]
    b121["Dye vat"]
  end
  subgraph e3["3. Pottery and early metalworking"]
    b2["Copper ore"]
    b28["Fireplace"]
    b29["Forge"]
    b33["Bellows"]
    b45["Copper hoe"]
    b48["Ice auger"]
    b53["Kiln"]
    b62["Copper axe"]
    b68["Rowing boat"]
    b69["Composite bow"]
    b71["Copper knife"]
    b76["Copper needle"]
    b83["Copper pickaxe"]
    b91["Copper scythe"]
    b96["Copper shovel"]
    b101["Copper sickle"]
    b109["Copper sword"]
    b114["Tarred cloak"]
  end
  subgraph e4["4. Bronze"]
    b59["Bronze ingot"]
    b63["Bronze axe"]
    b66["Bell"]
    b72["Bronze knife"]
    b77["Bronze needle"]
    b84["Bronze pickaxe"]
    b92["Bronze scythe"]
    b97["Bronze shovel"]
    b105["Bronze spear"]
    b110["Bronze sword"]
  end
  subgraph e5["5. Iron"]
    b16["Bloomery"]
    b30["Bloom"]
    b31["Iron ingot"]
    b32["Anvil"]
    b46["Iron hoe"]
    b57["Dutch stove"]
    b64["Iron axe"]
    b73["Iron knife"]
    b78["Iron needle"]
    b85["Iron pickaxe"]
    b93["Iron scythe"]
    b98["Iron shovel"]
    b102["Iron sickle"]
    b106["Iron spear"]
    b111["Iron sword"]
  end
  subgraph e6["6. Steel"]
    b60["Steel ingot"]
    b65["Steel axe"]
    b74["Steel knife"]
    b79["Steel needle"]
    b80["Compass"]
    b86["Steel pickaxe"]
    b94["Steel scythe"]
    b99["Steel shovel"]
    b112["Steel sword"]
  end
  b55 --> b1
  b81 --> b2
  b61 --> b4
  b3 --> b5
  b3 --> b6
  b3 --> b7
  b3 --> b8
  b3 --> b9
  b3 --> b10
  b3 --> b11
  b3 --> b13
  b3 --> b15
  b53 --> b16
  b61 --> b17
  b1 --> b18
  b75 --> b18
  b1 --> b19
  b75 --> b19
  b1 --> b20
  b75 --> b20
  b1 --> b21
  b75 --> b21
  b1 --> b22
  b75 --> b22
  b15 --> b23
  b61 --> b24
  b23 --> b25
  b70 --> b25
  b61 --> b26
  b75 --> b27
  b53 --> b28
  b53 --> b29
  b16 --> b30
  b84 --> b30
  b30 --> b31
  b31 --> b32
  b25 --> b33
  b61 --> b33
  b15 --> b34
  b75 --> b34
  b25 --> b35
  b75 --> b35
  b25 --> b36
  b75 --> b36
  b25 --> b37
  b75 --> b37
  b25 --> b38
  b75 --> b38
  b25 --> b39
  b75 --> b39
  b25 --> b40
  b75 --> b40
  b25 --> b41
  b75 --> b41
  b25 --> b42
  b75 --> b42
  b25 --> b43
  b75 --> b43
  b3 --> b44
  b2 --> b45
  b29 --> b45
  b61 --> b45
  b32 --> b46
  b3 --> b47
  b2 --> b48
  b29 --> b48
  b61 --> b48
  b3 --> b49
  b70 --> b50
  b61 --> b51
  b61 --> b52
  b15 --> b53
  b25 --> b54
  b75 --> b54
  b61 --> b55
  b15 --> b56
  b75 --> b56
  b31 --> b57
  b61 --> b58
  b58 --> b59
  b83 --> b59
  b31 --> b60
  b15 --> b61
  b2 --> b62
  b29 --> b62
  b61 --> b62
  b59 --> b63
  b32 --> b64
  b32 --> b65
  b60 --> b65
  b59 --> b66
  b61 --> b67
  b53 --> b68
  b58 --> b68
  b17 --> b69
  b25 --> b69
  b53 --> b69
  b58 --> b69
  b3 --> b70
  b2 --> b71
  b29 --> b71
  b61 --> b71
  b59 --> b72
  b32 --> b73
  b32 --> b74
  b60 --> b74
  b70 --> b75
  b2 --> b76
  b29 --> b76
  b61 --> b76
  b59 --> b77
  b32 --> b78
  b32 --> b79
  b60 --> b79
  b78 --> b80
  b15 --> b81
  b3 --> b82
  b2 --> b83
  b29 --> b83
  b61 --> b83
  b59 --> b84
  b32 --> b85
  b32 --> b86
  b60 --> b86
  b61 --> b87
  b25 --> b88
  b15 --> b89
  b3 --> b90
  b2 --> b91
  b29 --> b91
  b61 --> b91
  b59 --> b92
  b32 --> b93
  b32 --> b94
  b60 --> b94
  b61 --> b95
  b2 --> b96
  b29 --> b96
  b61 --> b96
  b59 --> b97
  b32 --> b98
  b32 --> b99
  b60 --> b99
  b3 --> b100
  b2 --> b101
  b29 --> b101
  b61 --> b101
  b32 --> b102
  b3 --> b103
  b3 --> b104
  b59 --> b105
  b32 --> b106
  b3 --> b107
  b15 --> b108
  b2 --> b109
  b29 --> b109
  b61 --> b109
  b59 --> b110
  b32 --> b111
  b32 --> b112
  b60 --> b112
  b61 --> b113
  b82 --> b113
  b1 --> b114
  b53 --> b114
  b58 --> b114
  b75 --> b114
  b3 --> b115
  b1 --> b116
  b75 --> b116
  b61 --> b117
  b25 --> b118
  b75 --> b118
  b118 --> b119
  b118 --> b120
  b61 --> b121
  b119 --> b121
  b61 --> b122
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
  n34[["Fish trap"]]
  n8 --> n34
  n3 --> n34
  n35["Fishing rod"]
  n8 --> n35
  n3 --> n35
  n36(["Flint"])
  n36 --> n35
  n37["Bait"]
  n38(["Land"])
  n38 --> n37
  n39[["Ladder"]]
  n8 --> n39
  n3 --> n39
  n40["Sling"]
  n3 --> n40
  n4 --> n40
  n41["Pebbles"]
  n42(["Stone"])
  n42 --> n41
  n43["Torch"]
  n8 --> n43
  n4 --> n43
  n44[["Live trap"]]
  n8 --> n44
  n3 --> n44
  n45["Woven pouch"]
  n4 --> n45
  n3 --> n45
  n46[["Workbench"]]
  n8 --> n46
  n3 --> n46
  n47["Cut stone"]
  n42 --> n47
  n46 -.-> n47
  n48{{"pickaxe (any)"}}
  n48 -.-> n47
  n49[["Big chest"]]
  n50["Planks"]
  n50 --> n49
  n3 --> n49
  n46 -.-> n49
  n51[["Bloomery"]]
  n52(["Clay"])
  n52 --> n51
  n42 --> n51
  n53["Brick"]
  n53 --> n51
  n46 -.-> n51
  n54["Wooden bow"]
  n50 --> n54
  n3 --> n54
  n46 -.-> n54
  n55["Arrow"]
  n8 --> n55
  n36 --> n55
  n4 --> n55
  n46 -.-> n55
  n56[["Chest"]]
  n50 --> n56
  n46 -.-> n56
  n57["Bandana"]
  n58["Cloth"]
  n58 --> n57
  n46 -.-> n57
  n59{{"bone needle (any)"}}
  n59 -.-> n57
  n60["Hood"]
  n58 --> n60
  n3 --> n60
  n46 -.-> n60
  n59 -.-> n60
  n61["Linen shirt"]
  n58 --> n61
  n3 --> n61
  n46 -.-> n61
  n59 -.-> n61
  n62["Kilt"]
  n58 --> n62
  n3 --> n62
  n46 -.-> n62
  n59 -.-> n62
  n63["Linen trousers"]
  n58 --> n63
  n3 --> n63
  n46 -.-> n63
  n59 -.-> n63
  n64[["Door"]]
  n50 --> n64
  n46 -.-> n64
  n65[["Door 2×2"]]
  n50 --> n65
  n46 -.-> n65
  n66[["Door 2×3"]]
  n50 --> n66
  n46 -.-> n66
  n67[["Gate 3×3"]]
  n50 --> n67
  n46 -.-> n67
  n68[["Drying rack"]]
  n8 --> n68
  n3 --> n68
  n46 -.-> n68
  n69["Raw meat"]
  n70(["Small carcass"])
  n70 --> n69
  n71["Bone"]
  n70 --> n71
  n72["Hide"]
  n70 --> n72
  n73(["Carcass"])
  n73 --> n69
  n73 --> n72
  n73 --> n71
  n74["Fat"]
  n73 --> n74
  n75["Tooth"]
  n73 --> n75
  n76{{"knife (any)"}}
  n76 -.-> n69
  n77["Roast meat"]
  n69 --> n77
  n8 --> n77
  n2 -.-> n77
  n78["Jerky"]
  n69 --> n78
  n68 -.-> n78
  n79["Salted meat"]
  n69 --> n79
  n80["Salt"]
  n80 --> n79
  n81["Salted fish"]
  n10 --> n81
  n80 --> n81
  n11 --> n81
  n80 --> n81
  n12 --> n81
  n80 --> n81
  n13 --> n81
  n80 --> n81
  n14 --> n81
  n80 --> n81
  n15 --> n81
  n80 --> n81
  n16 --> n81
  n80 --> n81
  n82[["Smokehouse"]]
  n42 --> n82
  n52 --> n82
  n50 --> n82
  n3 --> n82
  n46 -.-> n82
  n83["Smoked meat"]
  n69 --> n83
  n82 -.-> n83
  n84["Smoked fish"]
  n10 --> n84
  n82 -.-> n84
  n11 --> n84
  n82 -.-> n84
  n12 --> n84
  n82 -.-> n84
  n13 --> n84
  n82 -.-> n84
  n14 --> n84
  n82 -.-> n84
  n15 --> n84
  n82 -.-> n84
  n16 --> n84
  n82 -.-> n84
  n85["Leather"]
  n72 --> n85
  n74 --> n85
  n68 -.-> n85
  n86["Dried berries"]
  n87(["Blueberry"])
  n87 --> n86
  n68 -.-> n86
  n88(["Raspberry"])
  n88 --> n86
  n68 -.-> n86
  n89(["Currant"])
  n89 --> n86
  n68 -.-> n86
  n90(["Cranberry"])
  n90 --> n86
  n68 -.-> n86
  n91(["Cherries"])
  n91 --> n86
  n68 -.-> n86
  n92(["Rowan"])
  n92 --> n86
  n68 -.-> n86
  n93(["Rose hip"])
  n93 --> n86
  n68 -.-> n86
  n94["Dried mushrooms"]
  n1 --> n94
  n68 -.-> n94
  n95(["Morels"])
  n95 --> n94
  n68 -.-> n94
  n96["Pastila"]
  n97(["Apple"])
  n97 --> n96
  n68 -.-> n96
  n97 --> n96
  n90 --> n96
  n68 -.-> n96
  n97 --> n96
  n92 --> n96
  n68 -.-> n96
  n98(["Driftwood"])
  n98 --> n50
  n46 -.-> n50
  n19 -.-> n50
  n99["Dried seaweed"]
  n100(["Seaweed"])
  n100 --> n99
  n68 -.-> n99
  n101[["Compost bin"]]
  n50 --> n101
  n8 --> n101
  n3 --> n101
  n46 -.-> n101
  n102["Compost"]
  n103(["Rot"])
  n103 --> n102
  n101 -.-> n102
  n100 --> n102
  n101 -.-> n102
  n4 --> n102
  n101 -.-> n102
  n104[["Grass bedding"]]
  n4 --> n104
  n3 --> n104
  n105[["Fur sleeping bag"]]
  n72 --> n105
  n3 --> n105
  n59 -.-> n105
  n106["Tallow candle"]
  n74 --> n106
  n4 --> n106
  n107["Canvas backpack"]
  n58 --> n107
  n85 --> n107
  n3 --> n107
  n59 -.-> n107
  n108[["Fireplace"]]
  n53 --> n108
  n42 --> n108
  n52 --> n108
  n46 -.-> n108
  n109[["Forge"]]
  n53 --> n109
  n42 --> n109
  n52 --> n109
  n46 -.-> n109
  n110["Copper ingot"]
  n111(["Copper ore"])
  n111 --> n110
  n23 --> n110
  n109 -.-> n110
  n112["Glass"]
  n113(["Sand"])
  n113 --> n112
  n23 --> n112
  n109 -.-> n112
  n114["Bloom"]
  n115(["Iron ore"])
  n115 --> n114
  n23 --> n114
  n51 -.-> n114
  n116["Iron ingot"]
  n114 --> n116
  n23 --> n116
  n109 -.-> n116
  n117["Tin ingot"]
  n118(["Tin ore"])
  n118 --> n117
  n23 --> n117
  n109 -.-> n117
  n119[["Anvil"]]
  n116 --> n119
  n18 --> n119
  n46 -.-> n119
  n120["Gold ingot"]
  n121(["Gold ore"])
  n121 --> n120
  n23 --> n120
  n109 -.-> n120
  n122["Gold block"]
  n120 --> n122
  n119 -.-> n122
  n123["Platinum ingot"]
  n124(["Platinum ore"])
  n124 --> n123
  n23 --> n123
  n109 -.-> n123
  n125["Platinum block"]
  n123 --> n125
  n119 -.-> n125
  n126["Silver ingot"]
  n127(["Silver ore"])
  n127 --> n126
  n23 --> n126
  n109 -.-> n126
  n128["Silver block"]
  n126 --> n128
  n119 -.-> n128
  n129[["Bellows"]]
  n85 --> n129
  n50 --> n129
  n3 --> n129
  n46 -.-> n129
  n130["Empty mushroom lamp"]
  n112 --> n130
  n3 --> n130
  n46 -.-> n130
  n131["Mushroom lamp"]
  n130 --> n131
  n132(["Glowing mushroom"])
  n132 --> n131
  n133[["Hatch"]]
  n50 --> n133
  n46 -.-> n133
  n134[["Hatch 2×2"]]
  n50 --> n134
  n46 -.-> n134
  n135["Fur hat"]
  n72 --> n135
  n3 --> n135
  n46 -.-> n135
  n59 -.-> n135
  n136["Fur coat"]
  n72 --> n136
  n85 --> n136
  n3 --> n136
  n46 -.-> n136
  n59 -.-> n136
  n137["Leather trousers"]
  n85 --> n137
  n3 --> n137
  n46 -.-> n137
  n59 -.-> n137
  n138["Fur boots"]
  n72 --> n138
  n85 --> n138
  n3 --> n138
  n46 -.-> n138
  n59 -.-> n138
  n139["Leather hat"]
  n85 --> n139
  n3 --> n139
  n46 -.-> n139
  n59 -.-> n139
  n140["Leather vest"]
  n85 --> n140
  n3 --> n140
  n46 -.-> n140
  n59 -.-> n140
  n141["Leather apron"]
  n85 --> n141
  n3 --> n141
  n46 -.-> n141
  n59 -.-> n141
  n142["Sandals"]
  n85 --> n142
  n3 --> n142
  n46 -.-> n142
  n59 -.-> n142
  n143["Moccasins"]
  n85 --> n143
  n3 --> n143
  n46 -.-> n143
  n59 -.-> n143
  n144["High boots"]
  n85 --> n144
  n3 --> n144
  n46 -.-> n144
  n59 -.-> n144
  n145["Stone hoe"]
  n36 --> n145
  n8 --> n145
  n3 --> n145
  n146["Copper hoe"]
  n110 --> n146
  n50 --> n146
  n46 -.-> n146
  n147["Iron hoe"]
  n116 --> n147
  n50 --> n147
  n119 -.-> n147
  n148["Ice pick"]
  n8 --> n148
  n42 --> n148
  n3 --> n148
  n149["Ice auger"]
  n110 --> n149
  n50 --> n149
  n46 -.-> n149
  n150["Winter rod"]
  n8 --> n150
  n3 --> n150
  n36 --> n150
  n151["Pipe"]
  n8 --> n151
  n76 -.-> n151
  n152["Drum"]
  n50 --> n152
  n72 --> n152
  n3 --> n152
  n46 -.-> n152
  n153["Gusli"]
  n50 --> n153
  n3 --> n153
  n46 -.-> n153
  n154["Shell beads"]
  n155(["Seashell"])
  n155 --> n154
  n3 --> n154
  n76 -.-> n154
  n156["Tooth necklace"]
  n75 --> n156
  n3 --> n156
  n76 -.-> n156
  n157["Bone amulet"]
  n71 --> n157
  n3 --> n157
  n76 -.-> n157
  n158["Braided bracelet"]
  n3 --> n158
  n159["Copper ring"]
  n110 --> n159
  n46 -.-> n159
  n160["Feather ornament"]
  n161(["Feather"])
  n161 --> n160
  n3 --> n160
  n162[["Kiln"]]
  n42 --> n162
  n52 --> n162
  n46 -.-> n162
  n52 --> n53
  n162 -.-> n53
  n18 --> n23
  n162 -.-> n23
  n163["Leather bag"]
  n85 --> n163
  n3 --> n163
  n59 -.-> n163
  n164["Leather sling"]
  n85 --> n164
  n3 --> n164
  n59 -.-> n164
  n165[["Loom"]]
  n50 --> n165
  n8 --> n165
  n3 --> n165
  n46 -.-> n165
  n3 --> n58
  n165 -.-> n58
  n166["Fluffy yarn"]
  n167(["Hare fluff"])
  n167 --> n166
  n166 --> n58
  n165 -.-> n58
  n168["Poncho"]
  n166 --> n168
  n46 -.-> n168
  n59 -.-> n168
  n169["Linen thread"]
  n170(["Flax stems"])
  n170 --> n169
  n169 --> n58
  n165 -.-> n58
  n171[["Table"]]
  n50 --> n171
  n46 -.-> n171
  n172[["Stool"]]
  n50 --> n172
  n46 -.-> n172
  n173[["Bed"]]
  n50 --> n173
  n58 --> n173
  n46 -.-> n173
  n174[["Cupboard"]]
  n50 --> n174
  n46 -.-> n174
  n175[["Wide cupboard"]]
  n50 --> n175
  n46 -.-> n175
  n176[["Barrel"]]
  n50 --> n176
  n3 --> n176
  n46 -.-> n176
  n177[["Rug"]]
  n58 --> n177
  n165 -.-> n177
  n178[["Chair"]]
  n50 --> n178
  n46 -.-> n178
  n179[["Bench"]]
  n50 --> n179
  n46 -.-> n179
  n180[["Hide rug"]]
  n72 --> n180
  n46 -.-> n180
  n181[["Hide on the wall"]]
  n72 --> n181
  n8 --> n181
  n3 --> n181
  n46 -.-> n181
  n182[["Brine tub"]]
  n50 --> n182
  n3 --> n182
  n42 --> n182
  n46 -.-> n182
  n183[["Stone bench"]]
  n47 --> n183
  n46 -.-> n183
  n184[["Stone table"]]
  n47 --> n184
  n46 -.-> n184
  n185[["Stone bed"]]
  n47 --> n185
  n58 --> n185
  n46 -.-> n185
  n186[["Iron chair"]]
  n116 --> n186
  n58 --> n186
  n119 -.-> n186
  n187[["Iron bed"]]
  n116 --> n187
  n58 --> n187
  n119 -.-> n187
  n188[["Safe"]]
  n116 --> n188
  n119 -.-> n188
  n189[["Dutch stove"]]
  n53 --> n189
  n116 --> n189
  n52 --> n189
  n46 -.-> n189
  n190["Door wreath"]
  n8 --> n190
  n3 --> n190
  n191[["Bookcase"]]
  n50 --> n191
  n46 -.-> n191
  n192[["Wide bookcase"]]
  n50 --> n192
  n46 -.-> n192
  n193[["Wall shelf"]]
  n50 --> n193
  n3 --> n193
  n46 -.-> n193
  n194[["Potter's wheel"]]
  n50 --> n194
  n42 --> n194
  n8 --> n194
  n46 -.-> n194
  n195["Raw pot"]
  n52 --> n195
  n194 -.-> n195
  n196["Clay pot"]
  n195 --> n196
  n162 -.-> n196
  n197["Bone glue"]
  n71 --> n197
  n8 --> n197
  n2 -.-> n197
  n196 -.-> n197
  n198["Raw crucible"]
  n52 --> n198
  n113 --> n198
  n194 -.-> n198
  n199["Crucible"]
  n198 --> n199
  n162 -.-> n199
  n200["Bronze ingot"]
  n110 --> n200
  n117 --> n200
  n23 --> n200
  n109 -.-> n200
  n199 -.-> n200
  n201["Steel ingot"]
  n116 --> n201
  n23 --> n201
  n51 -.-> n201
  n199 -.-> n201
  n202["Tar"]
  n18 --> n202
  n18 --> n23
  n162 -.-> n202
  n196 -.-> n202
  n203["Roasted acorns"]
  n204(["Acorn"])
  n204 --> n203
  n2 -.-> n203
  n196 -.-> n203
  n205(["Sundew leaves"])
  n205 --> n197
  n8 --> n197
  n2 -.-> n197
  n196 -.-> n197
  n206["Stone axe"]
  n36 --> n206
  n8 --> n206
  n3 --> n206
  n46 -.-> n206
  n18 --> n50
  n46 -.-> n50
  n19 -.-> n50
  n207["Copper axe"]
  n110 --> n207
  n50 --> n207
  n46 -.-> n207
  n208["Bronze axe"]
  n200 --> n208
  n50 --> n208
  n46 -.-> n208
  n209["Iron axe"]
  n116 --> n209
  n50 --> n209
  n119 -.-> n209
  n210["Steel axe"]
  n201 --> n210
  n50 --> n210
  n119 -.-> n210
  n211[["Bell"]]
  n200 --> n211
  n50 --> n211
  n3 --> n211
  n46 -.-> n211
  n212["Raft"]
  n18 --> n212
  n3 --> n212
  n213["Rowing boat"]
  n50 --> n213
  n202 --> n213
  n46 -.-> n213
  n214["Composite bow"]
  n54 --> n214
  n71 --> n214
  n197 --> n214
  n85 --> n214
  n46 -.-> n214
  n8 --> n55
  n71 --> n55
  n4 --> n55
  n46 -.-> n55
  n215["Flint knife"]
  n36 --> n215
  n8 --> n215
  n3 --> n215
  n216["Copper knife"]
  n110 --> n216
  n50 --> n216
  n46 -.-> n216
  n217["Bronze knife"]
  n200 --> n217
  n50 --> n217
  n46 -.-> n217
  n218["Iron knife"]
  n116 --> n218
  n50 --> n218
  n119 -.-> n218
  n219["Steel knife"]
  n201 --> n219
  n50 --> n219
  n119 -.-> n219
  n220["Lantern"]
  n112 --> n220
  n110 --> n220
  n202 --> n220
  n46 -.-> n220
  n221["Bone needle"]
  n71 --> n221
  n76 -.-> n221
  n222["Copper needle"]
  n110 --> n222
  n46 -.-> n222
  n223["Bronze needle"]
  n200 --> n223
  n46 -.-> n223
  n224["Iron needle"]
  n116 --> n224
  n119 -.-> n224
  n225["Steel needle"]
  n201 --> n225
  n119 -.-> n225
  n226["Compass"]
  n224 --> n226
  n110 --> n226
  n112 --> n226
  n119 -.-> n226
  n227["Raw oil lamp"]
  n52 --> n227
  n194 -.-> n227
  n228["Empty oil lamp"]
  n227 --> n228
  n162 -.-> n228
  n229["Stone pickaxe"]
  n36 --> n229
  n8 --> n229
  n3 --> n229
  n46 -.-> n229
  n230["Wooden pickaxe"]
  n8 --> n230
  n3 --> n230
  n231["Copper pickaxe"]
  n110 --> n231
  n50 --> n231
  n46 -.-> n231
  n232["Bronze pickaxe"]
  n200 --> n232
  n50 --> n232
  n46 -.-> n232
  n233["Iron pickaxe"]
  n116 --> n233
  n50 --> n233
  n119 -.-> n233
  n234["Steel pickaxe"]
  n201 --> n234
  n50 --> n234
  n119 -.-> n234
  n235["Amber pendant"]
  n236[["Amber"]]
  n236 --> n235
  n3 --> n235
  n76 -.-> n235
  n237["Gold ring"]
  n120 --> n237
  n119 -.-> n237
  n238["Silver ring"]
  n126 --> n238
  n119 -.-> n238
  n239["Crystal pendant"]
  n240(["Crystal"])
  n240 --> n239
  n126 --> n239
  n3 --> n239
  n119 -.-> n239
  n241["Gold circlet"]
  n120 --> n241
  n240 --> n241
  n119 -.-> n241
  n242["Gold goblet"]
  n120 --> n242
  n119 -.-> n242
  n243["Silver goblet"]
  n126 --> n243
  n119 -.-> n243
  n244[["Rain barrel"]]
  n50 --> n244
  n3 --> n244
  n46 -.-> n244
  n245[["Rain catcher"]]
  n8 --> n245
  n85 --> n245
  n3 --> n245
  n46 -.-> n245
  n246["Stone scythe"]
  n36 --> n246
  n8 --> n246
  n3 --> n246
  n46 -.-> n246
  n247["Wooden scythe"]
  n8 --> n247
  n3 --> n247
  n248["Copper scythe"]
  n110 --> n248
  n50 --> n248
  n46 -.-> n248
  n249["Bronze scythe"]
  n200 --> n249
  n50 --> n249
  n46 -.-> n249
  n250["Iron scythe"]
  n116 --> n250
  n50 --> n250
  n119 -.-> n250
  n251["Steel scythe"]
  n201 --> n251
  n50 --> n251
  n119 -.-> n251
  n252["Wooden shovel"]
  n50 --> n252
  n8 --> n252
  n46 -.-> n252
  n253["Copper shovel"]
  n110 --> n253
  n50 --> n253
  n46 -.-> n253
  n254["Bronze shovel"]
  n200 --> n254
  n50 --> n254
  n46 -.-> n254
  n255["Iron shovel"]
  n116 --> n255
  n50 --> n255
  n119 -.-> n255
  n256["Steel shovel"]
  n201 --> n256
  n50 --> n256
  n119 -.-> n256
  n257["Stone sickle"]
  n36 --> n257
  n8 --> n257
  n3 --> n257
  n258["Copper sickle"]
  n110 --> n258
  n8 --> n258
  n46 -.-> n258
  n259["Iron sickle"]
  n116 --> n259
  n8 --> n259
  n119 -.-> n259
  n260[["Sign"]]
  n50 --> n260
  n8 --> n260
  n261[["Signpost"]]
  n50 --> n261
  n8 --> n261
  n262[["Wall board"]]
  n50 --> n262
  n46 -.-> n262
  n263["Snowshoes"]
  n8 --> n263
  n72 --> n263
  n3 --> n263
  n264["Flint spear"]
  n8 --> n264
  n36 --> n264
  n3 --> n264
  n265["Bronze spear"]
  n200 --> n265
  n50 --> n265
  n46 -.-> n265
  n266["Iron spear"]
  n116 --> n266
  n50 --> n266
  n119 -.-> n266
  n267["Wooden sword"]
  n8 --> n267
  n3 --> n267
  n268["Stone sword"]
  n36 --> n268
  n8 --> n268
  n3 --> n268
  n46 -.-> n268
  n269["Copper sword"]
  n110 --> n269
  n50 --> n269
  n46 -.-> n269
  n270["Bronze sword"]
  n200 --> n270
  n50 --> n270
  n46 -.-> n270
  n271["Iron sword"]
  n116 --> n271
  n50 --> n271
  n119 -.-> n271
  n272["Steel sword"]
  n201 --> n272
  n50 --> n272
  n119 -.-> n272
  n273["Jug"]
  n195 --> n273
  n162 -.-> n273
  n274["Mugs"]
  n195 --> n274
  n162 -.-> n274
  n275["Candlestick"]
  n116 --> n275
  n106 --> n275
  n119 -.-> n275
  n276["Flour"]
  n277(["Seed"])
  n277 --> n276
  n278["Flatbread"]
  n276 --> n278
  n162 -.-> n278
  n279["Bread in a bowl"]
  n50 --> n279
  n278 --> n279
  n46 -.-> n279
  n280["Primrose tea"]
  n281(["Evening primrose flowers"])
  n281 --> n280
  n2 -.-> n280
  n196 -.-> n280
  n282["Flower wreath"]
  n281 --> n282
  n4 --> n282
  n283[["Framed flower"]]
  n281 --> n283
  n50 --> n283
  n46 -.-> n283
  n284["Vase of flowers"]
  n196 --> n284
  n281 --> n284
  n285[["Hand quern"]]
  n47 --> n285
  n50 --> n285
  n8 --> n285
  n46 -.-> n285
  n277 --> n276
  n285 -.-> n276
  n203 --> n276
  n285 -.-> n276
  n286["Tar torch"]
  n8 --> n286
  n58 --> n286
  n202 --> n286
  n287["Tarred cloak"]
  n58 --> n287
  n202 --> n287
  n3 --> n287
  n46 -.-> n287
  n59 -.-> n287
  n288[["Hide tent"]]
  n72 --> n288
  n3 --> n288
  n8 --> n288
  n289[["Canvas tent"]]
  n58 --> n289
  n3 --> n289
  n8 --> n289
  n59 -.-> n289
  n290["Watering can"]
  n50 --> n290
  n3 --> n290
  n46 -.-> n290
  n291["Waterskin"]
  n85 --> n291
  n3 --> n291
  n59 -.-> n291
  n292["Waterskin with water"]
  n293(["Waterskin with sea water"])
  n293 --> n292
  n2 -.-> n292
  n294["Meat stew"]
  n69 --> n294
  n295(["Turnip"])
  n295 --> n294
  n24 --> n294
  n292 --> n294
  n69 --> n291
  n295 --> n291
  n24 --> n291
  n292 --> n291
  n2 -.-> n294
  n196 -.-> n294
  n296["Fish soup"]
  n10 --> n296
  n24 --> n296
  n292 --> n296
  n10 --> n291
  n24 --> n291
  n292 --> n291
  n2 -.-> n296
  n196 -.-> n296
  n11 --> n296
  n24 --> n296
  n292 --> n296
  n11 --> n291
  n24 --> n291
  n292 --> n291
  n2 -.-> n296
  n196 -.-> n296
  n12 --> n296
  n24 --> n296
  n292 --> n296
  n12 --> n291
  n24 --> n291
  n292 --> n291
  n2 -.-> n296
  n196 -.-> n296
  n13 --> n296
  n24 --> n296
  n292 --> n296
  n13 --> n291
  n24 --> n291
  n292 --> n291
  n2 -.-> n296
  n196 -.-> n296
  n14 --> n296
  n24 --> n296
  n292 --> n296
  n14 --> n291
  n24 --> n291
  n292 --> n291
  n2 -.-> n296
  n196 -.-> n296
  n15 --> n296
  n24 --> n296
  n292 --> n296
  n15 --> n291
  n24 --> n291
  n292 --> n291
  n2 -.-> n296
  n196 -.-> n296
  n16 --> n296
  n24 --> n296
  n292 --> n296
  n16 --> n291
  n24 --> n291
  n292 --> n291
  n2 -.-> n296
  n196 -.-> n296
  n297["Black dye"]
  n23 --> n297
  n292 --> n297
  n23 --> n291
  n292 --> n291
  n2 -.-> n297
  n196 -.-> n297
  n298["Yellow dye"]
  n281 --> n298
  n292 --> n298
  n281 --> n291
  n292 --> n291
  n2 -.-> n298
  n196 -.-> n298
  n299["Pink dye"]
  n90 --> n299
  n292 --> n299
  n90 --> n291
  n292 --> n291
  n2 -.-> n299
  n196 -.-> n299
  n88 --> n299
  n292 --> n299
  n88 --> n291
  n292 --> n291
  n2 -.-> n299
  n196 -.-> n299
  n300["Violet dye"]
  n87 --> n300
  n292 --> n300
  n87 --> n291
  n292 --> n291
  n2 -.-> n300
  n196 -.-> n300
  n301["Brown dye"]
  n204 --> n301
  n292 --> n301
  n204 --> n291
  n292 --> n291
  n2 -.-> n301
  n196 -.-> n301
  n302["White dye"]
  n303(["Chalk"])
  n303 --> n302
  n292 --> n302
  n303 --> n291
  n292 --> n291
  n2 -.-> n302
  n196 -.-> n302
  n304["Grey dye"]
  n305(["Ash"])
  n305 --> n304
  n292 --> n304
  n305 --> n291
  n292 --> n291
  n2 -.-> n304
  n196 -.-> n304
  n306["Green dye"]
  n307(["Nettle leaves"])
  n307 --> n306
  n292 --> n306
  n307 --> n291
  n292 --> n291
  n2 -.-> n306
  n196 -.-> n306
  n308["Ochre dye"]
  n309(["Ochre"])
  n309 --> n308
  n292 --> n308
  n309 --> n291
  n292 --> n291
  n2 -.-> n308
  n196 -.-> n308
  n310["Red dye"]
  n311(["Madder root"])
  n311 --> n310
  n292 --> n310
  n311 --> n291
  n292 --> n291
  n2 -.-> n310
  n196 -.-> n310
  n312["Blue dye"]
  n313(["Woad leaves"])
  n313 --> n312
  n292 --> n312
  n313 --> n291
  n292 --> n291
  n2 -.-> n312
  n196 -.-> n312
  n314["Purple dye"]
  n315(["Murex snail"])
  n315 --> n314
  n292 --> n314
  n315 --> n291
  n292 --> n291
  n2 -.-> n314
  n196 -.-> n314
  n316[["Dye vat"]]
  n50 --> n316
  n3 --> n316
  n292 --> n316
  n50 --> n291
  n3 --> n291
  n292 --> n291
  n46 -.-> n316
  n317["Roof tiles"]
  n52 --> n317
  n162 -.-> n317
  n318["Green roof tiles"]
  n317 --> n318
  n306 --> n318
  n162 -.-> n318
  n319["Slate"]
  n42 --> n319
  n46 -.-> n319
  n48 -.-> n319
  n320["Dried thyme"]
  n321(["Thyme sprigs"])
  n321 --> n320
  n68 -.-> n320
  n322["Dried mint"]
  n323(["Mint sprigs"])
  n323 --> n322
  n68 -.-> n322
  n324["Thyme tea"]
  n320 --> n324
  n292 --> n324
  n320 --> n291
  n292 --> n291
  n2 -.-> n324
  n196 -.-> n324
  n325["Mint tea"]
  n322 --> n325
  n292 --> n325
  n322 --> n291
  n292 --> n291
  n2 -.-> n325
  n196 -.-> n325
  n326["Dried fireweed"]
  n327(["Fireweed leaves"])
  n327 --> n326
  n68 -.-> n326
  n328["Fireweed tea"]
  n326 --> n328
  n292 --> n328
  n326 --> n291
  n292 --> n291
  n2 -.-> n328
  n196 -.-> n328
  n329["Vegetable stew"]
  n295 --> n329
  n24 --> n329
  n330(["Peas"])
  n330 --> n329
  n292 --> n329
  n295 --> n291
  n24 --> n291
  n330 --> n291
  n292 --> n291
  n2 -.-> n329
  n196 -.-> n329
  n331["Mushroom stew"]
  n1 --> n331
  n295 --> n331
  n292 --> n331
  n1 --> n291
  n295 --> n291
  n292 --> n291
  n2 -.-> n331
  n196 -.-> n331
  n293 --> n292
  n293 --> n80
  n2 -.-> n292
  n196 -.-> n292
  n332[["Well"]]
  n42 --> n332
  n18 --> n332
  n50 --> n332
  n3 --> n332
  n46 -.-> n332
  n333["Bucket"]
  n50 --> n333
  n3 --> n333
  n46 -.-> n333
  n334[["Window"]]
  n50 --> n334
  n112 --> n334
  n46 -.-> n334
  n335[["Window 1×2"]]
  n50 --> n335
  n112 --> n335
  n46 -.-> n335
  n336[["Window 2×1"]]
  n50 --> n336
  n112 --> n336
  n46 -.-> n336
  n337[["Window 2×2"]]
  n50 --> n337
  n112 --> n337
  n46 -.-> n337
  n338[["Window 3×2"]]
  n50 --> n338
  n112 --> n338
  n46 -.-> n338
```
