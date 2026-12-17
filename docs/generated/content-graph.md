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
| 0 | Rot, Cross, Stone cross, Headstone, Cairn, Copperwort, Copperwort seeds, Blueberry, Prickly pear fruit, Cactus seeds, Cattail seeds, Clover seeds, Cranberry, Cranberry seeds, Currant, Fern spores, Herb seeds, Sedge seeds, Tall grass seeds, Meadow herb seeds, Yellow flower seeds, White flower seeds, Red flower seeds, Pink flower seeds, Orange flower seeds, Violet flower seeds, Blue flower seeds, Carrot seeds, Carrot, Madder seeds, Mimosa seeds, Monstera seeds, Mushroom, Glowing mushroom, Morels, Honey fungus, Porcini, Chanterelles, Fly agaric, Mushroom spores, Glowing mushroom spores, Morel spores, Honey fungus spores, Porcini spores, Chanterelle spores, Fly agaric spores, Peas, Raspberry, Reed seeds, Turnip seeds, Turnip, Wasp nest, Water lily seeds, Woad leaves, Woad seeds, Bottle with a message, Glass bottle, Bottle of water, Traveller's note, Piece of a map, Traveller's chest, Fiber, Moss, Moss spores, Peat, Salt, Snow, Land, Sand, Clay, Amber, Seashell, Feather, Ochre, Murex snail, Stone, Flint, Branch, Acacia pod, Apple, Apple seeds, Banana, Birch catkin, Bird cherry, Ceiba pod, Cherries, Cherry pit, Fan palm fruit, Fir cone, Larch cone, Linden nutlets, Mangrove propagule, Maple samara, Acorn, Coconut, Sprouted coconut, Pine cone, Poplar fluff, Red maple samara, Rowan, Rowan seeds, Cone, Willow catkin, Stairs, Caught hare, Small carcass, Carcass, Puffball, Puffball spores, Driftwood, Seaweed, Weeds, Pumpkin seeds, Pumpkin, Rustwort, Rustwort seeds, Tinwort, Tinwort seeds, Goldbloom, Goldbloom seeds, Silverweed, Silverweed seeds, Hare fluff, Flax seeds, Flax stems, Nettle leaves, Nettle seeds, Sundew leaves, Sundew seeds, Wild flowers, Seed, Evening primrose flowers, Evening primrose seeds, Sunflower seeds, Clam, Pearl mussel, Thyme sprigs, Mint sprigs, Fireweed leaves, Thyme seeds, Mint seeds, Fireweed seeds, Rose hip |
| 1 | Campfire, Roast mushrooms, Cord, Bandage, Wattle, Woven hat, Bait, Pebbles, Torch, Raw meat, Hide, Bone, Baked pumpkin, Fluffy yarn, Linen thread, Bouquet, Wreath of wild flowers, Flour, Flower wreath, Roasted seeds, Baked shellfish, Pearl, Ash, Apple juice, Turnip in brine, Carrot in brine |
| 2 | Copper ore, Crystal, Poultice, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Spruce wreath, Spruce garland, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Woven pouch, Workbench, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Perch, Insect net, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Roast meat, Salted meat, Grass bedding, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Hide tent, Crayfish trap, Crayfish, Wind chime |
| 3 | Log, Roast fish, Cut stone, Arrow, Drying rack, Fat, Tooth, Salted fish, Pipe, Shell beads, Bone amulet, Kiln, Hide rug, Hide on the wall, Stone axe, Bone needle, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Pearl necklace, Slate |
| 4 | Brick, Charcoal, Planks, Log wall, Boundary post, Setts, Jerky, Leather, Paper, Puffball powder, Dried seaweed, Fur sleeping bag, Tallow candle, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Grains of gold, Fur hat, Tooth necklace, Poncho, Stone bench, Stone table, Raft, Flatbread, Straw dummy, Roof tiles, Dried thyme, Dried mint, Dried fireweed, Dried berries, Dried mushrooms, Pastila |
| 5 | Deck boards, Blueberry bush, Currant bush, Juniper bush, Madder root, Raspberry bush, Bush, Snowman, Banana plant, Weather vane, Trophy board, Insect case, Insect frame, Big chest, Bloomery, Wooden bow, Cellar bin, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Pumpkin lantern, Empty pumpkin lantern, Figurine shelf, Fireplace, Forge, Bellows, Hatch, Hatch 2×2, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Drum, Gusli, Leather bag, Leather sling, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Rain barrel, Rain catcher, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Watering can with water, Waterskin, Waterskin with water, Waterskin with sea water, Fermenting barrel, Cider, Sour turnip, Sour carrot, Vinegar, Rose hip bush, Log hive, Frame hive, Bee colony, Honeycomb, Well, Bucket, Bucket of water |
| 6 | Cloth, Copper ingot, Smoked meat, Smoked fish, Compost, Glass, Gold ingot, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Dye vat, Kvass wort, Kvass, Pickled mushrooms, Honey, Beeswax |
| 7 | Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Book, Pumpkin scarecrow, Canvas backpack, Floating lantern, Tin ore, Glass jar, Fireflies in a jar, Greenhouse, Copper hoe, Ice auger, Copper ring, Kite, Bed, Rug, Rug, Stone bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Clay pot, Crucible, Copper axe, Copper knife, Copper needle, Oil lamp, Empty oil lamp, Copper pickaxe, Scarecrow, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Jug, Mugs, Canvas tent, Wax candle, Mead wort, Mead, Honey gingerbread, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Little rug, Little rug, Wide rug, Wide rug, Large rug, Large rug, Runner rug, Runner rug |
| 8 | Tin ingot, Mushroom lamp, Bone glue, Tar, Nettle salve, Roasted acorns, Vase of flowers, Wilted flowers, Primrose tea, Clam chowder, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Beer, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Smoker, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup |
| 9 | Bronze ingot, Rowing boat, Composite bow, Lantern, Empty lantern, Tar torch, Tarred cloak, Green roof tiles, Healing balm |
| 10 | Iron ore, Gold ore, Platinum ore, Silver ore, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword |
| 11 | Bloom, Platinum ingot, Silver ingot |
| 12 | Iron ingot |
| 13 | Anvil, Dutch stove, Steel ingot |
| 14 | Gold block, Platinum block, Silver block, Copper gold pan, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Gold circlet, Crystal pendant, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Pearl ring |
| 15 | Compass |

## Where from and where to

Where from: every way to the item, first the one that gives it its depth. Where to: the recipes that use it up,
the recipes made at it as a station, what is mended with it, and what it is for itself.

| Item | Depth | Where from | Where to |
|---|---|---|---|
| Campfire `core:campfire` | 1 | recipe: Campfire | station of recipes: Roast mushrooms, Roast honey fungus, Roast porcini, Roast chanterelles, Poultice, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast meat, Baked pumpkin, Bone glue, Nettle salve, Roasted acorns, Sundew glue, Primrose tea, Roasted seeds, Boil sea water, Baked clams, Baked mussels, Clam chowder, Mussel chowder, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Healing balm, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Vegetable stew, Mushroom stew, Porcini stew, Honey fungus stew, Chanterelle stew, Boil sea water in a pot, Boiled crayfish, Crayfish soup; burns: put out and lit with fuel |
| Rot `core:rot` | 0 | special source; spoil: Copperwort, Blueberry, Prickly pear fruit, Cranberry, Currant, Carrot, Mushroom, Glowing mushroom, Roast mushrooms, Morels, Honey fungus, Porcini, Chanterelles, Fly agaric, Raspberry, Turnip, Woad leaves, Apple, Banana, Cherries, Rowan, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Perch, Roast fish, Raw meat, Roast meat, Salted meat, Salted fish, Puffball, Seaweed, Weeds, Pumpkin, Baked pumpkin, Rustwort, Tinwort, Goldbloom, Silverweed, Nettle leaves, Wild flowers, Bouquet, Evening primrose flowers, Primrose tea, Clam, Pearl mussel, Baked shellfish, Clam chowder, Meat stew, Fish soup, Kvass wort, Apple juice, Beer wort, Turnip in brine, Carrot in brine, Kvass, Cider, Beer, Sour turnip, Sour carrot, Pickled mushrooms, Thyme sprigs, Mint sprigs, Thyme tea, Mint tea, Fireweed leaves, Fireweed tea, Herbal blend, Rose hip, Rosehip tea, Mead wort, Mead, Honey gingerbread, Vegetable stew, Mushroom stew, Crayfish, Boiled crayfish, Crayfish soup | into recipes: Compost from rot |
| Cross `core:grave` | 0 | special source | station |
| Stone cross `core:grave_stone_cross` | 0 | special source | station |
| Headstone `core:grave_headstone` | 0 | special source | station |
| Cairn `core:grave_cairn` | 0 | special source | station |
| Brick `materials:brick` | 4 | recipe: Brick; dig: Brick | into recipes: Bloomery, Fireplace, Forge, Dutch stove; block: Brick |
| Charcoal `materials:charcoal` | 4 | recipe: Charcoal; melt: Snowman; by-product: Tar | into recipes: Snowman, Copper ingot, Glass, Bloom, Iron ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Bronze ingot, Steel ingot, Black dye; fuel |
| Cloth `materials:cloth` | 6 | recipe: Coarse cloth, Cloth from yarn, Linen cloth | into recipes: Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Pumpkin scarecrow, Canvas backpack, Floating lanterns, Kite, Bed, Rug, Stone bed, Iron chair, Iron bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Scarecrow, Tar torch, Tarred cloak, Canvas tent, Little rug, Wide rug, Large rug, Runner rug |
| Copper ore `materials:copper_ore` | 2 | dig: Copper ore | into recipes: Copper ingot |
| Copper ingot `materials:copper_bar` | 6 | recipe: Copper ingot | mends: Copper gold pan, Copper hoe, Ice auger, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword; into recipes: Copper gold pan, Copper hoe, Ice auger, Copper ring, Bronze ingot, Copper axe, Copper knife, Lantern, Copper needle, Compass, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Wind chime |
| Copperwort `materials:copperwort` | 0 | mow: Copperwort | into recipes: Blue-green dye |
| Copperwort seeds `materials:copperwort_seeds` | 0 | mow: Copperwort | grows: Copperwort |
| Planks `materials:planks` | 4 | recipe: Plank of driftwood, Planks; dig: Planks | mends: Wooden shovel; into recipes: Weather vane, Trophy board, Insect frame, Insect case, Wall flag, Big chest, Wooden bow, Cellar bin, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Pumpkin scarecrow, Figurine shelf, Bellows, Gold pan of planks, Greenhouse, Hatch, Hatch 2×2, Copper hoe, Iron hoe, Ice auger, Drum, Gusli, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Potter's wheel, Deck boards, Copper axe, Bronze axe, Iron axe, Steel axe, Bell, Rowing boat, Copper knife, Bronze knife, Iron knife, Steel knife, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Rain barrel, Scarecrow, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Sign, Signpost, Wall board, Bronze spear, Iron spear, Copper sword, Bronze sword, Iron sword, Steel sword, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Dye vat, Fermenting barrel, Log hive, Frame hive, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2; block: Planks |
| Deck boards `materials:boardwalk` | 5 | recipe: Deck boards; dig: Boardwalk | block: Boardwalk |
| Blueberry `plants:blueberry` | 0 | gather: Blueberry | feeds_on: Black grouse; into recipes: Violet dye, Blueberry jam, Dried blueberries; food |
| Blueberry bush `plants:blueberry_bush` | 5 | dig out: Blueberry | plants: Blueberry |
| Prickly pear fruit `plants:cactus_fruit` | 0 | mow: Cactus | food |
| Cactus seeds `plants:cactus_seeds` | 0 | mow: Cactus | grows: Cactus |
| Cattail seeds `plants:cattail_seeds` | 0 | mow: Cattail | grows: Cattail |
| Clover seeds `plants:clover_seeds` | 0 | mow: Clover | grows: Clover |
| Cranberry `plants:cranberry` | 0 | mow: Cranberry | feeds_on: Black grouse; into recipes: Pink dye, Cranberry jam, Dried cranberries, Cranberry pastila; food |
| Cranberry seeds `plants:cranberry_seeds` | 0 | mow: Cranberry | grows: Cranberry |
| Currant `plants:currant` | 0 | gather: Currant | into recipes: Currant jam, Dried currants; food |
| Currant bush `plants:currant_bush` | 5 | dig out: Currant | plants: Currant |
| Fern spores `plants:fern_seeds` | 0 | mow: Fern | grows: Fern |
| Herb seeds `plants:grass_seeds` | 0 | mow: Grass, Flowers, Yellow flowers, White flowers, Red flowers, Pink flowers, Orange flowers, Violet flowers, Blue flowers | sows: Grass |
| Sedge seeds `plants:sedge_seeds` | 0 | mow: Sedge | grows: Sedge |
| Tall grass seeds `plants:tall_grass_seeds` | 0 | mow: Tall grass | grows: Tall grass |
| Meadow herb seeds `plants:herbs_seeds` | 0 | mow: Herbs | grows: Herbs |
| Yellow flower seeds `plants:flowers_seeds` | 0 | mow: Yellow flowers, Flowers | grows: Yellow flowers |
| White flower seeds `plants:flowers_seeds_white` | 0 | mow: White flowers, Flowers | grows: White flowers |
| Red flower seeds `plants:flowers_seeds_red` | 0 | mow: Red flowers, Flowers | grows: Red flowers |
| Pink flower seeds `plants:flowers_seeds_pink` | 0 | mow: Pink flowers | grows: Pink flowers |
| Orange flower seeds `plants:flowers_seeds_orange` | 0 | mow: Orange flowers | grows: Orange flowers |
| Violet flower seeds `plants:flowers_seeds_violet` | 0 | mow: Violet flowers | grows: Violet flowers |
| Blue flower seeds `plants:flowers_seeds_blue` | 0 | mow: Blue flowers | grows: Blue flowers |
| Carrot seeds `plants:carrot_seeds` | 0 | mow: Carrot, Giant carrot, Herbs | grows: Carrot |
| Carrot `plants:carrot` | 0 | mow: Carrot, Giant carrot; melt: Snowman | feeds_on: Hare; into recipes: Snowman, Clam chowder, Mussel chowder, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Carrot in brine, Vegetable stew, Crayfish soup; food |
| Juniper bush `plants:juniper_bush` | 5 | dig out: Juniper | plants: Juniper |
| Madder root `plants:madder_root` | 5 | dig out: Madder | into recipes: Red dye |
| Madder seeds `plants:madder_seeds` | 0 | mow: Madder | grows: Madder |
| Mimosa seeds `plants:mimosa_seeds` | 0 | mow: Shy mimosa | grows: Shy mimosa |
| Monstera seeds `plants:monstera_seeds` | 0 | mow: Monstera | grows: Monstera |
| Mushroom `plants:mushroom` | 0 | mow: Mushrooms | into recipes: Roast mushrooms, Pickled mushrooms, Dried mushrooms, Mushroom stew; food |
| Glowing mushroom `plants:glow_mushroom` | 0 | mow: Glowing mushrooms | into recipes: Mushroom lamp; food |
| Roast mushrooms `plants:fried_mushrooms` | 1 | recipe: Roast mushrooms, Roast honey fungus, Roast porcini, Roast chanterelles | food; cures |
| Morels `plants:morel` | 0 | mow: Morels | into recipes: Dried morels; food |
| Honey fungus `plants:honey_fungus` | 0 | mow: Honey fungus | into recipes: Roast honey fungus, Pickled honey fungus, Dried honey fungus, Honey fungus stew; food |
| Porcini `plants:porcini` | 0 | mow: Porcini | into recipes: Roast porcini, Dried porcini, Porcini stew; food |
| Chanterelles `plants:chanterelle` | 0 | mow: Chanterelles | into recipes: Roast chanterelles, Pickled chanterelles, Dried chanterelles, Chanterelle stew; food |
| Fly agaric `plants:fly_agaric` | 0 | mow: Fly agaric | food |
| Mushroom spores `plants:mushrooms_seeds` | 0 | mow: Mushrooms | grows: Mushrooms |
| Glowing mushroom spores `plants:glow_mushrooms_seeds` | 0 | mow: Glowing mushrooms | grows: Glowing mushrooms |
| Morel spores `plants:morel_seeds` | 0 | mow: Morels | grows: Morels |
| Honey fungus spores `plants:honey_fungus_seeds` | 0 | mow: Honey fungus | grows: Honey fungus |
| Porcini spores `plants:porcini_seeds` | 0 | mow: Porcini | grows: Porcini |
| Chanterelle spores `plants:chanterelle_seeds` | 0 | mow: Chanterelles | grows: Chanterelles |
| Fly agaric spores `plants:fly_agaric_seeds` | 0 | mow: Fly agaric | grows: Fly agaric |
| Peas `plants:peas` | 0 | mow: Peas, Giant pea pod, Flowers | into recipes: Vegetable stew; grows: Peas; food |
| Raspberry `plants:raspberry` | 0 | gather: Raspberry | feeds_on: Black grouse; into recipes: Pink dye of raspberries, Raspberry jam, Dried raspberries; food |
| Raspberry bush `plants:raspberry_bush` | 5 | dig out: Raspberry | plants: Raspberry |
| Reed seeds `plants:reeds_seeds` | 0 | mow: Reed | grows: Reed |
| Bush `plants:shrub_bush` | 5 | dig out: Bush | plants: Bush |
| Turnip seeds `plants:turnip_seeds` | 0 | mow: Turnip, Giant turnip, Tall grass | grows: Turnip |
| Turnip `plants:turnip` | 0 | mow: Turnip, Giant turnip | feeds_on: Hare; into recipes: Meat stew, Turnip in brine, Vegetable stew, Mushroom stew, Porcini stew, Honey fungus stew, Chanterelle stew; food |
| Wasp nest `plants:wasp_nest` | 0 | gather: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Cherry, Fan palm, Linden, Mangrove, Maple, Oak, Palm, Poplar, Red maple, Rowan, Willow | fuel |
| Water lily seeds `plants:water_lily_seeds` | 0 | mow: Water lily | grows: Water lily |
| Woad leaves `plants:woad_leaves` | 0 | mow: Woad | into recipes: Blue dye |
| Woad seeds `plants:woad_seeds` | 0 | mow: Woad | grows: Woad |
| Bottle with a message `resources:message_bottle` | 0 | wash: Sand | — |
| Glass bottle `resources:glass_bottle` | 0 | open: Bottle with a message; empty: Bottle of water | — |
| Bottle of water `resources:glass_bottle_full` | 0 | fill: Glass bottle | — |
| Traveller's note `resources:traveller_note` | 0 | open: Bottle with a message | — |
| Piece of a map `resources:treasure_map` | 0 | open: Bottle with a message | — |
| Traveller's chest `resources:treasure_box` | 0 | treasure: Piece of a map | stores things: 4 slots |
| Crystal `resources:crystal` | 2 | dig: Crystal | into recipes: Crystal pendant, Gold circlet; block: Crystal |
| Fiber `resources:fiber` | 0 | dig: Grass; mow: Grass, Cactus, Cattail, Clover, Fern, Tall grass, Herbs, Sedge, Madder, Shy mimosa, Monstera, Reed, Nettle; recipe: Fibre from weeds | into recipes: Cord, Bandage, Campfire, Woven hat, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Sling, Torch, Woven pouch, Arrows, Paper, Compost from grass, Grass bedding, Tallow candle, Pumpkin scarecrow, Bone-tipped arrows, Scarecrow, Bouquet, Wreath of wild flowers, Flower wreath, Straw target, Straw dummy, Smoker, Wax candle |
| Cord `materials:cord` | 1 | recipe: Cord | mends: Fishing rod, Sling, Insect net, Wooden bow, Stone hoe, Winter rod, Stone axe, Stone pickaxe, Stone scythe, Stone sickle, Stone sword; into recipes: Spruce wreath, Spruce garland, Boundary post, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Weather vane, Woven pouch, Workbench, Trophy board, Insect net, Insect case, Wall flag, Team banner, Great banner, Big chest, Wooden bow, Hood, Linen shirt, Kilt, Linen trousers, Drying rack, Smokehouse, Compost bin, Grass bedding, Fur sleeping bag, Canvas backpack, Bellows, Glass jar, Greenhouse, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Stone hoe, Ice pick, Winter rod, Drum, Gusli, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Kite, Leather bag, Leather sling, Loom, Coarse cloth, Barrel, Hide on the wall, Brine tub, Door wreath, Wall shelf, Stone axe, Bell, Raft, Flint knife, Stone pickaxe, Wooden pickaxe, Amber pendant, Crystal pendant, Rain barrel, Rain catcher, Stone scythe, Wooden scythe, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Stone sword, Tarred cloak, Hide tent, Canvas tent, Straw target, Straw dummy, Watering can, Waterskin, Pearl necklace, Dye vat, Fermenting barrel, Log hive, Frame hive, Crayfish trap, Well, Bucket, Wind chime, Wind chime of shells |
| Moss `plants:moss` | 0 | mow: Moss | into recipes: Bandage, Poultice, Healing balm |
| Bandage `plants:bandage` | 1 | recipe: Bandage | into recipes: Poultice; cures |
| Poultice `plants:poultice` | 2 | recipe: Poultice | cures |
| Moss spores `plants:moss_seeds` | 0 | mow: Moss | grows: Moss |
| Peat `resources:peat` | 0 | dig: Peat | block: Peat; fuel |
| Salt `resources:salt` | 0 | dig: Salt; by-product: Boil sea water in a pot | into recipes: Salted meat, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Turnip in brine, Carrot in brine; block: Salt |
| Snow `resources:snow` | 0 | dig: Snow | into recipes: Snowman; block: Snow |
| Ice `resources:ice` | 2 | dig: Ice | block: Ice |
| Land `resources:dirt` | 0 | dig: Grass, Land, Mycelium, Moss, Garden bed, Wet garden bed, Trodden path, Scorched ground, Old burn, Overgrowing burn, Ash | into recipes: Bait; block: Land |
| Sand `resources:sand` | 0 | dig: Sand, Black sand | into recipes: Glass, Raw crucible; block: Sand |
| Clay `resources:clay` | 0 | dig: Clay; pan | into recipes: Bloomery, Cellar bin, Smokehouse, Fireplace, Forge, Kiln, Brick, Dutch stove, Raw pot, Raw crucible, Raw oil lamp, Roof tiles; block: Clay |
| Ammonite `materials:ammonite` | 2 | dig: Stone | station |
| Fossil bone `materials:fossil_bone` | 2 | dig: Stone | station |
| Leaf imprint `materials:leaf_fossil` | 2 | dig: Stone | station |
| Geode `materials:geode` | 2 | dig: Stone | station |
| Amber `materials:amber` | 0 | wash: Sand; dig: Peat, Sand, Clay | into recipes: Amber pendant; station |
| Seashell `materials:seashell` | 0 | wash: Sand; dig: Sand | into recipes: Shell beads, Wind chime of shells |
| Feather `materials:feather` | 0 | dig: Grass | into recipes: Feather ornament |
| Chalk `materials:chalk` | 2 | dig: Stone | into recipes: White dye |
| Ochre `materials:ochre` | 0 | dig: Sand, Clay | into recipes: Ochre dye |
| Murex snail `materials:murex` | 0 | dig: Sand | into recipes: Purple dye |
| Stone `resources:stone` | 0 | dig: Scree, Stone, Deep rock, Basalt | mends: Ice pick; into recipes: Pebbles, Cut stone, Bloomery, Smokehouse, Fireplace, Forge, Ice pick, Kiln, Brine tub, Potter's wheel, Slate, Well; block: Stone |
| Flint `resources:flint` | 0 | dig: Land, Sand, Scree; pan | mends: Stone hoe, Stone axe, Flint knife, Stone pickaxe, Stone scythe, Stone sickle, Flint spear, Stone sword; into recipes: Fishing rod, Arrows, Stone hoe, Winter rod, Stone axe, Flint knife, Stone pickaxe, Stone scythe, Stone sickle, Flint spear, Stone sword |
| Branch `resources:branch` | 0 | gather: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Cherry, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Oak, Palm, Pine, Poplar, Red maple, Rowan, Spruce, Willow, Blueberry, Currant, Juniper, Raspberry, Bush, Banana, Rose hip; melt: Snowman | mends: Wooden pickaxe, Wooden scythe, Wooden sword; into recipes: Campfire, Wattle, Snowman, Spruce wreath, Spruce garland, Boundary post, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Bird snare, Torch, Live trap, Workbench, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Insect net, Arrows, Drying rack, Roast meat, Compost bin, Floating lanterns, Stone hoe, Ice pick, Winter rod, Pipe, Kite, Loom, Hide on the wall, Door wreath, Potter's wheel, Bone glue, Sundew glue, Stone axe, Bone-tipped arrows, Flint knife, Stone pickaxe, Wooden pickaxe, Rain catcher, Stone scythe, Wooden scythe, Wooden shovel, Stone sickle, Copper sickle, Iron sickle, Sign, Signpost, Snowshoes, Flint spear, Wooden sword, Stone sword, Hand quern, Tar torch, Hide tent, Canvas tent, Baked clams, Baked mussels, Fermenting barrel, Frame hive, Smoker, Crayfish trap; fuel |
| Log `resources:log` | 3 | fell: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Cherry, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Oak, Palm, Pine, Poplar, Red maple, Rowan, Spruce, Willow; dig: Log | mends: Gold pan; into recipes: Log wall, Boundary post, Weather vane, Team banner, Great banner, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Anvil, Gold pan, Charcoal, Tar, Planks, Raft, Straw dummy, Log hive, Well; block: Log; fuel |
| Log wall `materials:log_wall` | 4 | recipe: Log wall; dig: Log wall | block: Log wall |
| Wattle `materials:wattle` | 1 | recipe: Wattle; dig: Wattle | block: Wattle |
| Snowman `plants:snowman` | 5 | recipe: Snowman | station |
| Acacia pod `plants:acacia_pod` | 0 | gather: Acacia | grows: Oak sapling |
| Apple `plants:apple` | 0 | gather: Apple tree | into recipes: Apple juice, Apple jam, Apple pastila, Cranberry pastila, Rowan pastila; food |
| Apple seeds `plants:apple_seeds` | 0 | gather: Apple tree; eat: Apple | grows: Oak sapling |
| Banana `plants:banana` | 0 | gather: Banana | food |
| Banana plant `plants:banana_bush` | 5 | dig out: Banana | plants: Banana |
| Birch catkin `plants:birch_catkin` | 0 | gather: Birch | grows: Oak sapling |
| Bird cherry `plants:bird_cherry` | 0 | gather: Bird cherry | grows: Oak sapling |
| Ceiba pod `plants:ceiba_pod` | 0 | gather: Ceiba | grows: Oak sapling |
| Cherries `plants:cherry` | 0 | gather: Cherry | into recipes: Cherry jam, Dried cherries; food |
| Cherry pit `plants:cherry_pit` | 0 | gather: Cherry; eat: Cherries | grows: Oak sapling |
| Fan palm fruit `plants:fan_palm_fruit` | 0 | gather: Fan palm | grows: Oak sapling |
| Fir cone `plants:fir_cone` | 0 | gather: Fir | grows: Spruce sapling; fuel |
| Larch cone `plants:larch_cone` | 0 | gather: Larch | grows: Spruce sapling; fuel |
| Linden nutlets `plants:linden_nut` | 0 | gather: Linden | grows: Oak sapling |
| Mangrove propagule `plants:mangrove_propagule` | 0 | gather: Mangrove | grows: Oak sapling |
| Maple samara `plants:maple_samara` | 0 | gather: Maple | grows: Oak sapling |
| Acorn `plants:acorn` | 0 | mow: Oak sapling; gather: Oak | into recipes: Roasted acorns, Brown dye; grows: Oak sapling |
| Coconut `plants:coconut` | 0 | gather: Palm | food |
| Sprouted coconut `plants:sprouted_coconut` | 0 | gather: Palm | grows: Oak sapling |
| Pine cone `plants:pine_cone` | 0 | gather: Pine | grows: Spruce sapling; fuel |
| Poplar fluff `plants:poplar_fluff` | 0 | gather: Poplar | grows: Oak sapling |
| Red maple samara `plants:red_samara` | 0 | gather: Red maple | grows: Oak sapling |
| Rowan `plants:rowan` | 0 | gather: Rowan | into recipes: Spruce wreath, Spruce garland, Rowan jam, Dried rowan berries, Rowan pastila; food |
| Rowan seeds `plants:rowan_seeds` | 0 | gather: Rowan; eat: Rowan | grows: Oak sapling |
| Cone `plants:cone` | 0 | mow: Spruce sapling; gather: Spruce | into recipes: Spruce wreath, Spruce garland; grows: Spruce sapling; fuel |
| Willow catkin `plants:willow_catkin` | 0 | gather: Willow | grows: Oak sapling |
| Spruce wreath `plants:spruce_wreath` | 2 | recipe: Spruce wreath | station |
| Spruce garland `plants:spruce_garland` | 2 | recipe: Spruce garland | station |
| Boundary post `tools:boundary_post` | 4 | recipe: Boundary post | station |
| Fence `tools:fence` | 2 | recipe: Fence | station |
| Wicket `tools:wicket` | 2 | recipe: Wicket | station |
| Gate `tools:gate` | 2 | recipe: Gate | station |
| Woven hat `tools:fiber_hat` | 1 | recipe: Woven hat | — |
| Straw hat `tools:straw_hat` | 2 | recipe: Straw hat | — |
| Grass cape `tools:grass_cape` | 2 | recipe: Grass cape | — |
| Leg wraps `tools:leg_wraps` | 2 | recipe: Leg wraps | — |
| Bast shoes `tools:bast_shoes` | 2 | recipe: Bast shoes | — |
| Fiber tunic `tools:fiber_tunic` | 2 | recipe: Fiber tunic | — |
| Fish trap `tools:fish_trap` | 2 | recipe: Fish trap | stores things: 4 slots |
| Fishing rod `tools:fishing_rod` | 2 | recipe: Fishing rod | tool: fishing rod |
| Bait `tools:bait` | 1 | recipe: Bait, Bait from a mussel | into recipes: Fishing rod, Winter rod, Fish trap, Crayfish trap |
| Ladder `tools:ladder` | 2 | recipe: Ladder | station |
| Sling `tools:cord_sling` | 2 | recipe: Sling | tool: sling |
| Pebbles `tools:sling_stone` | 1 | recipe: Pebbles | into recipes: Sling, Leather sling |
| Bird snare `tools:snare` | 2 | recipe: Bird snare | stores things: 1 slots |
| Stairs `tools:stairs` | 0 | special source | station |
| Torch `tools:torch` | 1 | recipe: Torch | light |
| Live trap `tools:trap` | 2 | recipe: Live trap | stores things: 2 slots |
| Caught hare `tools:live_rabbit` | 0 | trap: Hare | — |
| Weather vane `tools:weather_vane` | 5 | recipe: Weather vane | station |
| Woven pouch `tools:wicker_bag` | 2 | recipe: Woven pouch | — |
| Workbench `tools:workbench` | 2 | recipe: Workbench | station of recipes: Trophy board, Insect frame, Insect case, Cut stone, Setts, Wall flag, Team banner, Great banner, Big chest, Bloomery, Wooden bow, Arrows, Cellar bin, Chest, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Door, Door 2×2, Door 2×3, Gate 3×3, Drying rack, Smokehouse, Plank of driftwood, Compost bin, Blank book, Pumpkin scarecrow, Figurine shelf, Fireplace, Forge, Anvil, Bellows, Glass jar, Gold pan of planks, Greenhouse, Hatch, Hatch 2×2, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Copper hoe, Ice auger, Drum, Gusli, Copper ring, Kiln, Kite, Loom, Poncho, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Hide rug, Hide on the wall, Brine tub, Stone bench, Stone table, Stone bed, Dutch stove, Bookcase, Wide bookcase, Wall shelf, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Potter's wheel, Stone axe, Planks, Deck boards, Copper axe, Bronze axe, Bell, Rowing boat, Composite bow, Bone-tipped arrows, Copper knife, Bronze knife, Lantern, Copper needle, Bronze needle, Stone pickaxe, Copper pickaxe, Bronze pickaxe, Rain barrel, Rain catcher, Scarecrow, Stone scythe, Copper scythe, Bronze scythe, Wooden shovel, Copper shovel, Bronze shovel, Copper sickle, Wall board, Bronze spear, Sundial, Stone sword, Copper sword, Bronze sword, Bread in a bowl, Framed flower, Hand quern, Tarred cloak, Straw target, Straw dummy, Watering can, Dye vat, Slate, Fermenting barrel, Frame hive, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2; tools are mended here |
| Roach `animals:roach` | 2 | fish: Roach | into recipes: Crayfish trap, Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Pike `animals:pike` | 2 | fish: Pike | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Salmon `animals:salmon` | 2 | fish: Salmon | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Cod `animals:cod` | 2 | fish: Cod | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Parrotfish `animals:parrotfish` | 2 | fish: Parrotfish | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Catfish `animals:catfish` | 2 | fish: Catfish | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Burbot `animals:burbot` | 2 | fish: Burbot | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Tench `animals:tench` | 2 | fish: Tench | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Perch `animals:perch` | 2 | fish: Perch | into recipes: Crayfish trap, Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Roast fish `animals:roasted_fish` | 3 | recipe: Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish | food; cures |
| Trophy board `animals:trophy_board` | 5 | recipe: Trophy board | station |
| Insect net `animals:cord_net` | 2 | recipe: Insect net | tool: insect net |
| Cabbage white `animals:butterfly_white` | 2 | net: Butterfly | pinned_in: Insect case, Insect frame |
| Brimstone `animals:butterfly_yellow` | 2 | net: Butterfly | pinned_in: Insect case, Insect frame |
| Small tortoiseshell `animals:butterfly_orange` | 2 | net: Butterfly | pinned_in: Insect case, Insect frame |
| Common blue `animals:butterfly_blue` | 2 | net: Butterfly | pinned_in: Insect case, Insect frame |
| Purple emperor `animals:butterfly_purple` | 2 | net: Butterfly | pinned_in: Insect case, Insect frame |
| Ladybird `animals:ladybird` | 2 | net | pinned_in: Insect case, Insect frame |
| Stag beetle `animals:stag_beetle` | 2 | net | pinned_in: Insect case, Insect frame |
| Rose chafer `animals:rose_chafer` | 2 | net | pinned_in: Insect case, Insect frame |
| Grasshopper `animals:grasshopper` | 2 | net | pinned_in: Insect case, Insect frame |
| Dragonfly `animals:dragonfly` | 2 | net | pinned_in: Insect case, Insect frame |
| Insect case `animals:insect_case` | 5 | recipe: Insect case | station |
| Insect frame `animals:insect_frame` | 5 | recipe: Insect frame | station |
| Cut stone `materials:cut_stone` | 3 | recipe: Cut stone; dig: Cut stone | into recipes: Setts, Stone bench, Stone table, Stone bed, Sundial, Hand quern; block: Cut stone |
| Setts `materials:paving` | 4 | recipe: Setts; dig: Paved road | block: Paved road |
| Wall flag `tools:banner_small` | 7 | recipe: Wall flag | station |
| Team banner `tools:banner` | 7 | recipe: Team banner | station |
| Great banner `tools:banner_large` | 7 | recipe: Great banner | station |
| Big chest `tools:big_chest` | 5 | recipe: Big chest | stores things: 40 slots |
| Bloomery `tools:bloomery` | 5 | recipe: Bloomery | station of recipes: Bloom, Steel ingot; burns: put out and lit with fuel |
| Wooden bow `tools:wooden_bow` | 5 | recipe: Wooden bow | into recipes: Composite bow; tool: bow |
| Arrow `tools:arrow` | 3 | recipe: Arrows, Bone-tipped arrows | into recipes: Wooden bow, Composite bow |
| Cellar bin `tools:cellar_bin` | 5 | recipe: Cellar bin | stores things: 12 slots |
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
| Drying rack `tools:drying_rack` | 3 | recipe: Drying rack | station of recipes: Jerky, Leather, Paper, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Dried blueberries, Dried raspberries, Dried currants, Dried cranberries, Dried cherries, Dried rowan berries, Dried rosehips, Dried mushrooms, Dried morels, Dried honey fungus, Dried porcini, Dried chanterelles, Apple pastila, Cranberry pastila, Rowan pastila |
| Small carcass `animals:small_carcass` | 0 | hunt: Wild cat, Crow, Duck, Fox, Black grouse, Hedgehog, Owl, Hare, Squirrel; spoil: Carcass | into recipes: Butcher a small carcass |
| Carcass `animals:carcass` | 0 | hunt: Bear, Boar, Deer, Wolf | into recipes: Butcher a carcass |
| Raw meat `animals:raw_meat` | 1 | recipe: Butcher a small carcass, Butcher a carcass | into recipes: Crayfish trap, Roast meat, Jerky, Salted meat, Smoked meat, Meat stew, Meat in vinegar; food |
| Roast meat `animals:roasted_meat` | 2 | recipe: Roast meat | food; cures |
| Hide `animals:hide` | 1 | by-product: Butcher a small carcass, Butcher a carcass | into recipes: Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Drum, Hide rug, Hide on the wall, Bone skates, Iron skates, Snowshoes, Hide tent |
| Bone `animals:bone` | 1 | by-product: Butcher a small carcass, Butcher a carcass | into recipes: Bone amulet, Bone glue, Composite bow, Bone-tipped arrows, Bone needle, Bone skates |
| Fat `animals:fat` | 3 | by-product: Butcher a carcass | into recipes: Leather, Tallow candle, Nettle salve |
| Jerky `animals:jerky` | 4 | recipe: Jerky | food; cures |
| Tooth `animals:tooth` | 3 | by-product: Butcher a carcass | into recipes: Tooth necklace |
| Salted meat `animals:salted_meat` | 2 | recipe: Salted meat, Meat in vinegar | food; cures |
| Salted fish `animals:salted_fish` | 3 | recipe: Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar | food; cures |
| Smokehouse `animals:smokehouse` | 5 | recipe: Smokehouse | station of recipes: Smoked meat, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish; burns: put out and lit with fuel |
| Smoked meat `animals:smoked_meat` | 6 | recipe: Smoked meat | food; cures |
| Smoked fish `animals:smoked_fish` | 6 | recipe: Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish | food; cures |
| Leather `materials:leather` | 4 | recipe: Leather | mends: Leather sling; into recipes: Blank book, Canvas backpack, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Composite bow, Rain catcher, Waterskin |
| Paper `materials:paper` | 4 | recipe: Paper | into recipes: Blank book |
| Puffball `plants:puffball` | 0 | mow: Giant puffball | into recipes: Puffball powder; food |
| Puffball spores `plants:puffball_seeds` | 0 | mow: Giant puffball | grows: Giant puffball |
| Puffball powder `plants:puffball_powder` | 4 | recipe: Puffball powder | cures |
| Driftwood `resources:driftwood` | 0 | wash: Sand | into recipes: Plank of driftwood, Wind chime of shells; fuel |
| Seaweed `resources:seaweed` | 0 | wash: Sand | into recipes: Dried seaweed, Compost from seaweed; food |
| Dried seaweed `resources:dried_seaweed` | 4 | recipe: Dried seaweed | food |
| Compost bin `plants:compost_bin` | 5 | recipe: Compost bin | station of recipes: Compost from rot, Compost from seaweed, Compost from grass, Compost from weeds |
| Compost `plants:compost` | 6 | recipe: Compost from rot, Compost from seaweed, Compost from grass, Compost from weeds | — |
| Weeds `plants:weeds` | 0 | mow: Weeds | into recipes: Compost from weeds, Fibre from weeds |
| Grass bedding `tools:grass_mat` | 2 | recipe: Grass bedding | station |
| Fur sleeping bag `tools:fur_bedroll` | 4 | recipe: Fur sleeping bag | station |
| Blank book `tools:blank_book` | 7 | recipe: Blank book | — |
| Book `tools:book` | 7 | write: Blank book | — |
| Tallow candle `tools:tallow_candle` | 4 | recipe: Tallow candle | into recipes: Empty pumpkin lantern, Pumpkin lantern, Floating lanterns, Candlestick; light |
| Pumpkin seeds `plants:pumpkin_seeds` | 0 | mow: Pumpkin, Wild pumpkin, Giant pumpkin | grows: Pumpkin |
| Pumpkin `plants:pumpkin` | 0 | mow: Pumpkin, Giant pumpkin | into recipes: Baked pumpkin, Pumpkin lantern, Pumpkin scarecrow; food |
| Baked pumpkin `plants:baked_pumpkin` | 1 | recipe: Baked pumpkin | food; cures |
| Pumpkin lantern `plants:pumpkin_lantern` | 5 | recipe: Pumpkin lantern; fill: Empty pumpkin lantern | light |
| Empty pumpkin lantern `plants:pumpkin_lantern_empty` | 5 | spoil: Pumpkin lantern | — |
| Pumpkin scarecrow `plants:pumpkin_scarecrow` | 7 | recipe: Pumpkin scarecrow | station |
| Canvas backpack `tools:canvas_backpack` | 7 | recipe: Canvas backpack | — |
| Carved hare `tools:figurine_hare` | 4 | recipe: Carved hare | — |
| Carved duck `tools:figurine_duck` | 4 | recipe: Carved duck | — |
| Carved horse `tools:figurine_horse` | 4 | recipe: Carved horse | — |
| Carved figure `tools:figurine_person` | 4 | recipe: Carved figure | — |
| Carved fox `tools:figurine_fox` | 4 | recipe: Carved fox | — |
| Carved deer `tools:figurine_deer` | 4 | recipe: Carved deer | — |
| Carved bear `tools:figurine_bear` | 4 | recipe: Carved bear | — |
| Figurine shelf `tools:figurine_shelf` | 5 | recipe: Figurine shelf | station |
| Fireplace `tools:fireplace` | 5 | recipe: Fireplace | station; burns: put out and lit with fuel; stands in for: Campfire |
| Floating lantern `tools:floating_lantern` | 7 | recipe: Floating lanterns | light |
| Forge `tools:forge` | 5 | recipe: Forge | station of recipes: Copper ingot, Glass, Iron ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Bronze ingot; burns: put out and lit with fuel |
| Glass `materials:glass` | 6 | recipe: Glass | into recipes: Glass jar, Greenhouse, Lantern, Compass, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 |
| Iron ore `materials:iron_ore` | 10 | dig: Iron ore | into recipes: Bloom |
| Bloom `materials:iron_bloom` | 11 | recipe: Bloom | into recipes: Iron ingot |
| Iron ingot `materials:iron_bar` | 12 | recipe: Iron ingot | mends: Iron hoe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword; into recipes: Anvil, Iron hoe, Iron chair, Iron bed, Safe, Dutch stove, Steel ingot, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick |
| Rustwort `materials:rustwort` | 0 | mow: Rustwort | into recipes: Rust dye |
| Rustwort seeds `materials:rustwort_seeds` | 0 | mow: Rustwort | grows: Rustwort |
| Tin ore `materials:tin_ore` | 7 | dig: Tin ore | into recipes: Tin ingot |
| Tin ingot `materials:tin_bar` | 8 | recipe: Tin ingot | into recipes: Bronze ingot |
| Tinwort `materials:tinwort` | 0 | mow: Tinwort | into recipes: Slate dye |
| Tinwort seeds `materials:tinwort_seeds` | 0 | mow: Tinwort | grows: Tinwort |
| Anvil `tools:anvil` | 13 | recipe: Anvil | station of recipes: Gold block, Platinum block, Silver block, Copper gold pan, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Compass, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Pearl ring |
| Gold ore `materials:gold_ore` | 10 | dig: Gold ore | into recipes: Gold ingot |
| Gold ingot `materials:gold_bar` | 6 | recipe: Gold bar from grains, Gold ingot | into recipes: Gold block, Gold ring, Gold circlet, Gold goblet |
| Gold block `materials:gold_block` | 14 | recipe: Gold block; dig: Gold block | block: Gold block |
| Goldbloom `materials:goldbloom` | 0 | mow: Goldbloom | into recipes: Gold dye |
| Goldbloom seeds `materials:goldbloom_seeds` | 0 | mow: Goldbloom | grows: Goldbloom |
| Platinum ore `materials:platinum_ore` | 10 | dig: Platinum ore | into recipes: Platinum ingot |
| Platinum ingot `materials:platinum_bar` | 11 | recipe: Platinum ingot | into recipes: Platinum block |
| Platinum block `materials:platinum_block` | 14 | recipe: Platinum block; dig: Platinum block | block: Platinum block |
| Silver ore `materials:silver_ore` | 10 | dig: Silver ore | into recipes: Silver ingot |
| Silver ingot `materials:silver_bar` | 11 | recipe: Silver ingot | into recipes: Silver block, Silver ring, Crystal pendant, Silver goblet, Pearl ring |
| Silver block `materials:silver_block` | 14 | recipe: Silver block; dig: Silver block | block: Silver block |
| Silverweed `materials:silverweed` | 0 | mow: Silverweed | into recipes: Silver dye |
| Silverweed seeds `materials:silverweed_seeds` | 0 | mow: Silverweed | grows: Silverweed |
| Bellows `tools:bellows` | 5 | recipe: Bellows | station |
| Mushroom lamp `tools:glow_lamp` | 8 | recipe: Mushroom lamp | light |
| Glass jar `tools:glow_lamp_empty` | 7 | recipe: Glass jar; spoil: Mushroom lamp, Fireflies in a jar | into recipes: Mushroom lamp |
| Fireflies in a jar `tools:firefly_jar` | 7 | fill: Glass jar | light |
| Gold pan `tools:gold_pan` | 4 | recipe: Gold pan, Gold pan of planks | tool: gold pan |
| Copper gold pan `tools:copper_gold_pan` | 14 | recipe: Copper gold pan | tool: gold pan |
| Grains of gold `tools:gold_grain` | 4 | pan | into recipes: Gold bar from grains |
| Greenhouse `tools:greenhouse` | 7 | recipe: Greenhouse | station |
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
| Kiln `tools:kiln` | 3 | recipe: Kiln | station of recipes: Brick, Charcoal, Clay pot, Crucible, Tar, Oil lamp, Jug, Mugs, Flatbread, Roof tiles, Green roof tiles, Honey gingerbread; burns: put out and lit with fuel |
| Kite `tools:kite` | 7 | recipe: Kite | — |
| Leather bag `tools:leather_bag` | 5 | recipe: Leather bag | — |
| Leather sling `tools:leather_sling` | 5 | recipe: Leather sling | tool: sling |
| Loom `tools:loom` | 5 | recipe: Loom | station of recipes: Coarse cloth, Cloth from yarn, Linen cloth, Rug, Little rug, Wide rug, Large rug, Runner rug |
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
| Rug `tools:rug` | 7 | recipe: Rug; empty: Rug | station |
| Rug `tools:rug_hung` | 7 | empty: Rug | station |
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
| Small canvas `tools:canvas_small` | 7 | recipe: Small canvas | station |
| Wide canvas `tools:canvas_wide` | 7 | recipe: Wide canvas | station |
| Tall canvas `tools:canvas_tall` | 7 | recipe: Tall canvas | station |
| Large canvas `tools:canvas_large` | 7 | recipe: Large canvas | station |
| Tiny canvas `tools:canvas_mini` | 7 | recipe: Tiny canvas | station |
| Strip canvas `tools:canvas_mini_wide` | 7 | recipe: Strip canvas | station |
| Narrow canvas `tools:canvas_mini_tall` | 7 | recipe: Narrow canvas | station |
| Potter's wheel `tools:potters_wheel` | 5 | recipe: Potter's wheel | station of recipes: Raw pot, Raw crucible, Raw oil lamp |
| Raw pot `tools:raw_pot` | 6 | recipe: Raw pot | into recipes: Clay pot, Jug, Mugs |
| Clay pot `tools:pot` | 7 | recipe: Clay pot; empty: Wilted flowers | into recipes: Vase with a bouquet, Vase of flowers, Smoker; kept in the bag by recipes: Bone glue, Tar, Nettle salve, Roasted acorns, Sundew glue, Primrose tea, Clam chowder, Mussel chowder, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Healing balm, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Vegetable stew, Mushroom stew, Porcini stew, Honey fungus stew, Chanterelle stew, Boil sea water in a pot, Boiled crayfish, Crayfish soup |
| Bone glue `materials:bone_glue` | 8 | recipe: Bone glue, Sundew glue | mends: Composite bow; into recipes: Composite bow |
| Raw crucible `materials:raw_crucible` | 6 | recipe: Raw crucible | into recipes: Crucible |
| Crucible `materials:crucible` | 7 | recipe: Crucible | kept in the bag by recipes: Bronze ingot, Steel ingot |
| Bronze ingot `materials:bronze_bar` | 9 | recipe: Bronze ingot | mends: Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword; into recipes: Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword |
| Steel ingot `materials:steel_bar` | 13 | recipe: Steel ingot | mends: Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword; into recipes: Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword |
| Tar `materials:tar` | 8 | recipe: Tar | into recipes: Rowing boat, Lantern, Tar torch, Tarred cloak; fuel |
| Nettle leaves `plants:nettle_leaves` | 0 | mow: Nettle | into recipes: Nettle salve, Green dye |
| Nettle seeds `plants:nettle_seeds` | 0 | mow: Nettle | grows: Nettle |
| Nettle salve `plants:nettle_salve` | 8 | recipe: Nettle salve | into recipes: Healing balm; cures |
| Roasted acorns `plants:roasted_acorns` | 8 | recipe: Roasted acorns | into recipes: Acorn flour; food; cures |
| Sundew leaves `plants:sundew` | 0 | mow: Sundew | into recipes: Sundew glue |
| Sundew seeds `plants:sundew_seeds` | 0 | mow: Sundew | grows: Sundew |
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
| Scarecrow `tools:scarecrow` | 7 | recipe: Scarecrow | station |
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
| Bone skates `tools:skates` | 2 | recipe: Bone skates | — |
| Iron skates `tools:iron_skates` | 14 | recipe: Iron skates | — |
| Snowshoes `tools:snowshoes` | 2 | recipe: Snowshoes | — |
| Flint spear `tools:flint_spear` | 2 | recipe: Flint spear | tool: spear |
| Bronze spear `tools:bronze_spear` | 10 | recipe: Bronze spear | tool: spear |
| Iron spear `tools:iron_spear` | 14 | recipe: Iron spear | tool: spear |
| Sundial `tools:sundial` | 7 | recipe: Sundial | station |
| Wooden sword `tools:wooden_sword` | 2 | recipe: Wooden sword | tool: sword |
| Stone sword `tools:stone_sword` | 3 | recipe: Stone sword | tool: sword |
| Copper sword `tools:copper_sword` | 7 | recipe: Copper sword | tool: sword |
| Bronze sword `tools:bronze_sword` | 10 | recipe: Bronze sword | tool: sword |
| Iron sword `tools:iron_sword` | 14 | recipe: Iron sword | tool: sword |
| Steel sword `tools:steel_sword` | 14 | recipe: Steel sword | tool: sword |
| Jug `tools:table_jug` | 7 | recipe: Jug | — |
| Mugs `tools:table_cups` | 7 | recipe: Mugs | — |
| Bread in a bowl `tools:table_bread` | 5 | recipe: Bread in a bowl | — |
| Vase of flowers `tools:table_vase` | 8 | recipe: Vase with a bouquet, Vase of flowers | — |
| Candlestick `tools:table_candle` | 14 | recipe: Candlestick | — |
| Wilted flowers `tools:wilted_vase` | 8 | spoil: Vase of flowers | — |
| Wild flowers `plants:wild_flowers` | 0 | mow: Flowers, Yellow flowers, White flowers, Red flowers, Pink flowers, Orange flowers, Violet flowers, Blue flowers | into recipes: Bouquet, Wreath of wild flowers |
| Bouquet `plants:bouquet` | 1 | recipe: Bouquet | into recipes: Vase with a bouquet |
| Wreath of wild flowers `plants:wild_wreath` | 1 | recipe: Wreath of wild flowers | — |
| Seed `plants:grain` | 0 | mow: Ears, Wheat | feeds_on: Duck; into recipes: Flour, Flour on the quern, Beer wort; grows: Wheat |
| Flour `plants:flour` | 1 | recipe: Flour, Flour on the quern, Acorn flour | into recipes: Flatbread, Honey gingerbread |
| Flatbread `plants:flatbread` | 4 | recipe: Flatbread | feeds_on: Duck; into recipes: Bread in a bowl, Kvass wort; food; cures |
| Evening primrose flowers `plants:evening_primrose` | 0 | mow: Evening primrose | into recipes: Primrose tea, Flower wreath, Framed flower, Vase of flowers, Yellow dye |
| Primrose tea `plants:primrose_tea` | 8 | recipe: Primrose tea | — |
| Flower wreath `plants:flower_wreath` | 1 | recipe: Flower wreath | — |
| Framed flower `plants:flower_frame` | 5 | recipe: Framed flower | station |
| Evening primrose seeds `plants:evening_primrose_seeds` | 0 | mow: Evening primrose | grows: Evening primrose |
| Hand quern `plants:quern` | 5 | recipe: Hand quern | station of recipes: Flour on the quern, Acorn flour, Sunflower oil |
| Sunflower seeds `plants:sunflower_seeds` | 0 | mow: Sunflower, Wild sunflower, Giant sunflower | into recipes: Roasted seeds, Sunflower oil; grows: Sunflower; food |
| Roasted seeds `plants:roasted_seeds` | 1 | recipe: Roasted seeds | food; cures |
| Sunflower oil `plants:sunflower_oil` | 6 | recipe: Sunflower oil | — |
| Tar torch `tools:tar_torch` | 9 | recipe: Tar torch | light |
| Tarred cloak `tools:tarred_cloak` | 9 | recipe: Tarred cloak | — |
| Hide tent `tools:hide_tent` | 2 | recipe: Hide tent | station |
| Canvas tent `tools:tent` | 7 | recipe: Canvas tent | station |
| Straw target `tools:straw_target` | 5 | recipe: Straw target | station |
| Straw dummy `tools:straw_dummy` | 4 | recipe: Straw dummy | station |
| Watering can `tools:watering_can` | 5 | recipe: Watering can; empty: Watering can with water | — |
| Watering can with water `tools:watering_can_full` | 5 | fill: Watering can | tool: watering can with water |
| Waterskin `tools:waterskin` | 5 | recipe: Waterskin; empty: Waterskin with water; by-product: Clam chowder, Mussel chowder, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Kvass wort, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Mead wort, Vegetable stew, Mushroom stew, Porcini stew, Honey fungus stew, Chanterelle stew, Boiled crayfish, Crayfish soup | — |
| Waterskin with water `tools:waterskin_full` | 5 | fill: Waterskin; recipe: Boil sea water, Boil sea water in a pot | into recipes: Clam chowder, Mussel chowder, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Kvass wort, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Mead wort, Vegetable stew, Mushroom stew, Porcini stew, Honey fungus stew, Chanterelle stew, Boiled crayfish, Crayfish soup |
| Waterskin with sea water `tools:waterskin_sea` | 5 | fill: Waterskin | into recipes: Boil sea water, Boil sea water in a pot |
| Clam `animals:clam` | 0 | dig: Sand | into recipes: Baked clams, Clam chowder; food |
| Pearl mussel `animals:mussel` | 0 | dig: Sand | into recipes: Baked mussels, Mussel chowder, Bait from a mussel; food |
| Baked shellfish `animals:baked_clams` | 1 | recipe: Baked clams, Baked mussels | food; cures |
| Clam chowder `animals:clam_chowder` | 8 | recipe: Clam chowder, Mussel chowder | food; cures |
| Pearl `animals:pearl` | 1 | by-product: Baked mussels, Mussel chowder, Bait from a mussel | into recipes: Pearl necklace, Pearl ring |
| Pearl necklace `animals:pearl_necklace` | 3 | recipe: Pearl necklace | — |
| Pearl ring `animals:pearl_ring` | 14 | recipe: Pearl ring | — |
| Meat stew `animals:meat_stew` | 8 | recipe: Meat stew | food; cures |
| Fish soup `animals:fish_soup` | 8 | recipe: Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup | food; cures |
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
| Fermenting barrel `plants:fermenting_barrel` | 5 | recipe: Fermenting barrel | stores things: 8 slots |
| Kvass wort `plants:kvass_wort` | 6 | recipe: Kvass wort | — |
| Apple juice `plants:apple_juice` | 1 | recipe: Apple juice | food |
| Beer wort `plants:beer_wort` | 8 | recipe: Beer wort | — |
| Turnip in brine `plants:brined_turnip` | 1 | recipe: Turnip in brine | — |
| Carrot in brine `plants:brined_carrot` | 1 | recipe: Carrot in brine | — |
| Kvass `plants:kvass` | 6 | ferment: Kvass wort | food |
| Cider `plants:cider` | 5 | ferment: Apple juice | food |
| Beer `plants:beer` | 8 | ferment: Beer wort | food |
| Sour turnip `plants:sour_turnip` | 5 | ferment: Turnip in brine | food; cures |
| Sour carrot `plants:sour_carrot` | 5 | ferment: Carrot in brine | food; cures |
| Vinegar `plants:vinegar` | 5 | ferment: Cider | into recipes: Pickled mushrooms, Pickled honey fungus, Pickled chanterelles, Meat in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar |
| Pickled mushrooms `plants:pickled_mushrooms` | 6 | recipe: Pickled mushrooms, Pickled honey fungus, Pickled chanterelles | food |
| Thyme sprigs `plants:thyme` | 0 | mow: Wild thyme | into recipes: Dried thyme |
| Mint sprigs `plants:mint` | 0 | mow: Mint | into recipes: Dried mint |
| Dried thyme `plants:dried_thyme` | 4 | recipe: Dried thyme | into recipes: Thyme tea, Herbal blend, Healing balm |
| Dried mint `plants:dried_mint` | 4 | recipe: Dried mint | into recipes: Mint tea, Herbal blend |
| Thyme tea `plants:thyme_tea` | 8 | recipe: Thyme tea | — |
| Mint tea `plants:mint_tea` | 8 | recipe: Mint tea | — |
| Fireweed leaves `plants:fireweed` | 0 | mow: Fireweed | into recipes: Dried fireweed |
| Dried fireweed `plants:dried_fireweed` | 4 | recipe: Dried fireweed | into recipes: Fireweed tea, Herbal blend |
| Fireweed tea `plants:fireweed_tea` | 8 | recipe: Fireweed tea | cures |
| Thyme seeds `plants:thyme_seeds` | 0 | mow: Wild thyme | grows: Wild thyme |
| Mint seeds `plants:mint_seeds` | 0 | mow: Mint | grows: Mint |
| Fireweed seeds `plants:fireweed_seeds` | 0 | mow: Fireweed | grows: Fireweed |
| Herbal blend `plants:herbal_blend` | 8 | recipe: Herbal blend | cures |
| Healing balm `plants:healing_balm` | 9 | recipe: Healing balm | cures |
| Blue-green dye `plants:dye_teal` | 8 | recipe: Blue-green dye | — |
| Rust dye `plants:dye_rust` | 8 | recipe: Rust dye | — |
| Slate dye `plants:dye_slate` | 8 | recipe: Slate dye | — |
| Silver dye `plants:dye_silver` | 8 | recipe: Silver dye | — |
| Gold dye `plants:dye_gold` | 8 | recipe: Gold dye | — |
| Rose hip `plants:rosehip` | 0 | gather: Rose hip | into recipes: Rosehip tea, Rose hip jam, Dried rosehips; food |
| Rose hip bush `plants:rosehip_bush` | 5 | dig out: Rose hip | plants: Rose hip |
| Rosehip tea `plants:rosehip_tea` | 8 | recipe: Rosehip tea | cures |
| Log hive `plants:log_hive` | 5 | recipe: Log hive | stores things: 6 slots |
| Frame hive `plants:frame_hive` | 5 | recipe: Frame hive | stores things: 10 slots |
| Bee colony `plants:bee_colony` | 5 | hive: Log hive, Frame hive | lives_in: Log hive, Frame hive |
| Honeycomb `plants:honeycomb` | 5 | hive: Log hive, Frame hive | into recipes: Honey and wax; food; cures |
| Honey `plants:honey` | 6 | recipe: Honey and wax | into recipes: Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Mead wort, Honey gingerbread; food; cures |
| Beeswax `plants:beeswax` | 6 | by-product: Honey and wax | into recipes: Wax candle |
| Wax candle `plants:wax_candle` | 7 | recipe: Wax candle | light |
| Smoker `plants:smoker` | 8 | recipe: Smoker | — |
| Blueberry jam `plants:blueberry_jam` | 8 | recipe: Blueberry jam | food; cures |
| Raspberry jam `plants:raspberry_jam` | 8 | recipe: Raspberry jam | food; cures |
| Currant jam `plants:currant_jam` | 8 | recipe: Currant jam | food; cures |
| Cranberry jam `plants:cranberry_jam` | 8 | recipe: Cranberry jam | food; cures |
| Rose hip jam `plants:rosehip_jam` | 8 | recipe: Rose hip jam | food; cures |
| Rowan jam `plants:rowan_jam` | 8 | recipe: Rowan jam | food; cures |
| Cherry jam `plants:cherry_jam` | 8 | recipe: Cherry jam | food; cures |
| Apple jam `plants:apple_jam` | 8 | recipe: Apple jam | food; cures |
| Mead wort `plants:mead_wort` | 7 | recipe: Mead wort | — |
| Mead `plants:mead` | 7 | ferment: Mead wort | food |
| Honey gingerbread `plants:honey_gingerbread` | 7 | recipe: Honey gingerbread | food; cures |
| Dried berries `plants:dried_berries` | 4 | recipe: Dried blueberries, Dried raspberries, Dried currants, Dried cranberries, Dried cherries, Dried rowan berries, Dried rosehips | food |
| Dried mushrooms `plants:dried_mushrooms` | 4 | recipe: Dried mushrooms, Dried morels, Dried honey fungus, Dried porcini, Dried chanterelles | food |
| Pastila `plants:pastila` | 4 | recipe: Apple pastila, Cranberry pastila, Rowan pastila | food; cures |
| Vegetable stew `plants:vegetable_stew` | 8 | recipe: Vegetable stew | food; cures |
| Mushroom stew `plants:mushroom_stew` | 8 | recipe: Mushroom stew, Porcini stew, Honey fungus stew, Chanterelle stew | food; cures |
| Crayfish trap `tools:crayfish_trap` | 2 | recipe: Crayfish trap | stores things: 4 slots |
| Crayfish `tools:crayfish` | 2 | trap: Crayfish trap | into recipes: Boiled crayfish, Crayfish soup |
| Boiled crayfish `tools:boiled_crayfish` | 8 | recipe: Boiled crayfish | food; cures |
| Crayfish soup `tools:crayfish_soup` | 8 | recipe: Crayfish soup | food; cures |
| Well `tools:well` | 5 | recipe: Well | station |
| Bucket `tools:bucket` | 5 | recipe: Bucket; empty: Bucket of water | kept in the bag by recipes: Well |
| Bucket of water `tools:bucket_full` | 5 | fill: Bucket | — |
| Wind chime `tools:wind_chime` | 2 | recipe: Wind chime of shells, Wind chime | station |
| Window `tools:window` | 7 | recipe: Window | station |
| Window 1×2 `tools:window_1x2` | 7 | recipe: Window 1×2 | station |
| Window 2×1 `tools:window_2x1` | 7 | recipe: Window 2×1 | station |
| Window 2×2 `tools:window_2x2` | 7 | recipe: Window 2×2 | station |
| Window 3×2 `tools:window_3x2` | 7 | recipe: Window 3×2 | station |
| Little rug `tools:rug_mat` | 7 | recipe: Little rug; empty: Little rug | station |
| Little rug `tools:rug_mat_hung` | 7 | empty: Little rug | station |
| Wide rug `tools:rug_wide` | 7 | recipe: Wide rug; empty: Wide rug | station |
| Wide rug `tools:rug_wide_hung` | 7 | empty: Wide rug | station |
| Large rug `tools:rug_large` | 7 | recipe: Large rug; empty: Large rug | station |
| Large rug `tools:rug_large_hung` | 7 | empty: Large rug | station |
| Runner rug `tools:rug_runner` | 7 | recipe: Runner rug; empty: Runner rug | station |
| Runner rug `tools:rug_runner_hung` | 7 | empty: Runner rug | station |

## Shared resources

Items that two recipes or more use up. Stands on it: everything made of it directly or further along the
chains (by the ways that give the depths), through stations and tools too.

| Resource | Used up by recipes | Stands on it |
|---|---|---|
| Brick `materials:brick` | Bloomery, Fireplace, Forge, Dutch stove | Bloomery, Fireplace, Forge, Dutch stove, Bloom, Steel ingot, Copper ingot, Glass, Gold ingot, Tin ingot, Bronze ingot, Platinum ingot, Silver ingot, Iron ingot, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Lantern, Copper gold pan, Compass, Glass jar, Greenhouse, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Gold block, Gold ring, Gold circlet, Gold goblet, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Pearl ring, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Tin ore, Empty lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mushroom lamp |
| Charcoal `materials:charcoal` | Snowman, Copper ingot, Glass, Bloom, Iron ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Bronze ingot, Steel ingot, Black dye | Snowman, Copper ingot, Glass, Gold ingot, Black dye, Tin ingot, Bronze ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Lantern, Copper gold pan, Compass, Glass jar, Greenhouse, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Gold block, Gold ring, Gold circlet, Gold goblet, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Pearl ring, Anvil, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Tin ore, Empty lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mushroom lamp |
| Cloth `materials:cloth` | Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Pumpkin scarecrow, Canvas backpack, Floating lanterns, Kite, Bed, Rug, Stone bed, Iron chair, Iron bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Scarecrow, Tar torch, Tarred cloak, Canvas tent, Little rug, Wide rug, Large rug, Runner rug | Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Pumpkin scarecrow, Canvas backpack, Floating lantern, Kite, Bed, Rug, Stone bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Scarecrow, Canvas tent, Little rug, Wide rug, Large rug, Runner rug, Tar torch, Tarred cloak, Iron chair, Iron bed, Book, Rug, Little rug, Wide rug, Large rug, Runner rug |
| Copper ingot `materials:copper_bar` | Copper gold pan, Copper hoe, Ice auger, Copper ring, Bronze ingot, Copper axe, Copper knife, Lantern, Copper needle, Compass, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Wind chime | Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Lantern, Bronze ingot, Copper gold pan, Compass, Tin ore, Empty lantern, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Tin ingot, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Platinum ingot, Silver ingot, Iron ingot, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Pearl ring, Anvil, Dutch stove, Steel ingot, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Gold block, Gold ring, Gold circlet, Gold goblet |
| Planks `materials:planks` | Weather vane, Trophy board, Insect frame, Insect case, Wall flag, Big chest, Wooden bow, Cellar bin, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Pumpkin scarecrow, Figurine shelf, Bellows, Gold pan of planks, Greenhouse, Hatch, Hatch 2×2, Copper hoe, Iron hoe, Ice auger, Drum, Gusli, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Potter's wheel, Deck boards, Copper axe, Bronze axe, Iron axe, Steel axe, Bell, Rowing boat, Copper knife, Bronze knife, Iron knife, Steel knife, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Rain barrel, Scarecrow, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Sign, Signpost, Wall board, Bronze spear, Iron spear, Copper sword, Bronze sword, Iron sword, Steel sword, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Dye vat, Fermenting barrel, Log hive, Frame hive, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | Weather vane, Trophy board, Insect frame, Insect case, Big chest, Wooden bow, Cellar bin, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Figurine shelf, Bellows, Hatch, Hatch 2×2, Drum, Gusli, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Deck boards, Rain barrel, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Fermenting barrel, Log hive, Frame hive, Well, Bucket, Wall flag, Pumpkin scarecrow, Greenhouse, Copper hoe, Ice auger, Bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Copper axe, Copper knife, Copper pickaxe, Scarecrow, Copper scythe, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Bronze axe, Bell, Bronze knife, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Banana plant, Rose hip bush, Madder root, Watering can with water, Bucket of water, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Composite bow, Cider, Sour turnip, Sour carrot, Vinegar, Kvass, Beer, Mead, Honeycomb, Bee colony, Smoked meat, Smoked fish, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Sunflower oil, Tin ingot, Bloom, Platinum ingot, Silver ingot, Rug, Little rug, Wide rug, Large rug, Runner rug, Pickled mushrooms, Honey, Beeswax, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Canvas backpack, Floating lantern, Kite, Stone bed, Canvas tent, Tar torch, Tarred cloak, Iron chair, Iron bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Bronze ingot, Iron ingot, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Pearl ring, Book, Oil lamp, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Mead wort, Honey gingerbread, Wax candle, Bone glue, Tar, Nettle salve, Roasted acorns, Vase of flowers, Primrose tea, Clam chowder, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Smoker, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup, Healing balm, Steel ingot, Bronze needle, Anvil, Dutch stove, Safe, Iron needle, Iron sickle, Iron skates, Candlestick, Wilted flowers, Lantern, Green roof tiles, Steel needle, Compass, Empty lantern, Gold block, Copper gold pan, Gold ring, Gold circlet, Gold goblet |
| Blueberry `plants:blueberry` | Violet dye, Blueberry jam, Dried blueberries | Dried berries, Violet dye, Blueberry jam |
| Cranberry `plants:cranberry` | Pink dye, Cranberry jam, Dried cranberries, Cranberry pastila | Pink dye, Cranberry jam |
| Currant `plants:currant` | Currant jam, Dried currants | Currant jam |
| Carrot `plants:carrot` | Snowman, Clam chowder, Mussel chowder, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Carrot in brine, Vegetable stew, Crayfish soup | Carrot in brine, Snowman, Clam chowder, Meat stew, Fish soup, Vegetable stew, Crayfish soup, Sour carrot |
| Mushroom `plants:mushroom` | Roast mushrooms, Pickled mushrooms, Dried mushrooms, Mushroom stew | Roast mushrooms, Dried mushrooms, Pickled mushrooms, Mushroom stew |
| Honey fungus `plants:honey_fungus` | Roast honey fungus, Pickled honey fungus, Dried honey fungus, Honey fungus stew | — |
| Porcini `plants:porcini` | Roast porcini, Dried porcini, Porcini stew | — |
| Chanterelles `plants:chanterelle` | Roast chanterelles, Pickled chanterelles, Dried chanterelles, Chanterelle stew | — |
| Raspberry `plants:raspberry` | Pink dye of raspberries, Raspberry jam, Dried raspberries | Raspberry jam |
| Turnip `plants:turnip` | Meat stew, Turnip in brine, Vegetable stew, Mushroom stew, Porcini stew, Honey fungus stew, Chanterelle stew | Turnip in brine, Meat stew, Vegetable stew, Mushroom stew, Sour turnip |
| Crystal `resources:crystal` | Crystal pendant, Gold circlet | Crystal pendant, Gold circlet |
| Fiber `resources:fiber` | Cord, Bandage, Campfire, Woven hat, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Sling, Torch, Woven pouch, Arrows, Paper, Compost from grass, Grass bedding, Tallow candle, Pumpkin scarecrow, Bone-tipped arrows, Scarecrow, Bouquet, Wreath of wild flowers, Flower wreath, Straw target, Straw dummy, Smoker, Wax candle | Cord, Bandage, Woven hat, Bouquet, Wreath of wild flowers, Flower wreath, Campfire, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Sling, Torch, Woven pouch, Grass bedding, Arrow, Paper, Tallow candle, Straw target, Straw dummy, Pumpkin scarecrow, Scarecrow, Smoker, Wax candle, Ash, Spruce wreath, Spruce garland, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Bird snare, Live trap, Workbench, Insect net, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Hide tent, Crayfish trap, Wind chime, Drying rack, Shell beads, Bone amulet, Hide on the wall, Stone axe, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Pearl necklace, Fur sleeping bag, Fur hat, Tooth necklace, Boundary post, Weather vane, Trophy board, Insect case, Big chest, Wooden bow, Smokehouse, Compost bin, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Drum, Gusli, Leather bag, Leather sling, Loom, Barrel, Brine tub, Wall shelf, Raft, Rain barrel, Rain catcher, Watering can, Waterskin, Fermenting barrel, Log hive, Frame hive, Well, Bucket, Cloth, Wall flag, Team banner, Great banner, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Glass jar, Greenhouse, Kite, Canvas tent, Dye vat, Tarred cloak, Bell, Crystal pendant, Poultice, Vase of flowers, Blank book, Pumpkin lantern, Floating lantern, Candlestick, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Copper ore, Crystal, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Crayfish, Log, Watering can with water, Waterskin with water, Waterskin with sea water, Bucket of water, Fireflies in a jar, Wilted flowers, Grey dye, Book, Empty pumpkin lantern, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Composite bow, Cider, Sour turnip, Sour carrot, Vinegar, Kvass, Beer, Mead, Honeycomb, Bee colony, Bandana, Bed, Rug, Stone bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Little rug, Wide rug, Large rug, Runner rug, Tar torch, Iron chair, Iron bed, Mushroom lamp, Roast fish, Salted fish, Smoked fish, Fish soup, Cut stone, Kiln, Hide rug, Slate, Setts, Planks, Poncho, Stone bench, Stone table, Insect frame, Bloomery, Cellar bin, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Figurine shelf, Fireplace, Forge, Hatch, Hatch 2×2, Table, Stool, Cupboard, Wide cupboard, Chair, Bench, Bookcase, Wide bookcase, Potter's wheel, Deck boards, Wooden shovel, Wall board, Bread in a bowl, Framed flower, Hand quern, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Anvil, Dutch stove, Fat, Tooth, Pipe, Bone needle, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Copper ingot, Gold circlet, White dye, Boiled crayfish, Crayfish soup, Jerky, Leather, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Dried berries, Dried mushrooms, Pastila, Log wall, Charcoal, Tar, Smoked meat, Compost, Kvass wort, Clam chowder, Meat stew, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Mead wort, Vegetable stew, Mushroom stew, Rug, Little rug, Wide rug, Large rug, Runner rug, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Banana plant, Rose hip bush, Madder root, Tin ore, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Pickled mushrooms, Honey, Beeswax, Sign, Signpost, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Nettle salve, Grains of gold, Bronze ingot, Copper gold pan, Compass, Healing balm, Snowman, Glass, Gold ingot, Tin ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Green roof tiles, Brick, Flatbread, Roof tiles, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Honey gingerbread, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold goblet, Silver goblet, Iron sickle, Iron skates, Pearl ring, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Oil lamp, Bone glue, Roasted acorns, Primrose tea |
| Cord `materials:cord` | Spruce wreath, Spruce garland, Boundary post, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Weather vane, Woven pouch, Workbench, Trophy board, Insect net, Insect case, Wall flag, Team banner, Great banner, Big chest, Wooden bow, Hood, Linen shirt, Kilt, Linen trousers, Drying rack, Smokehouse, Compost bin, Grass bedding, Fur sleeping bag, Canvas backpack, Bellows, Glass jar, Greenhouse, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Stone hoe, Ice pick, Winter rod, Drum, Gusli, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Kite, Leather bag, Leather sling, Loom, Coarse cloth, Barrel, Hide on the wall, Brine tub, Door wreath, Wall shelf, Stone axe, Bell, Raft, Flint knife, Stone pickaxe, Wooden pickaxe, Amber pendant, Crystal pendant, Rain barrel, Rain catcher, Stone scythe, Wooden scythe, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Stone sword, Tarred cloak, Hide tent, Canvas tent, Straw target, Straw dummy, Watering can, Waterskin, Pearl necklace, Dye vat, Fermenting barrel, Log hive, Frame hive, Crayfish trap, Well, Bucket, Wind chime, Wind chime of shells | Spruce wreath, Spruce garland, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Woven pouch, Workbench, Insect net, Grass bedding, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Hide tent, Crayfish trap, Wind chime, Drying rack, Shell beads, Bone amulet, Hide on the wall, Stone axe, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Pearl necklace, Fur sleeping bag, Fur hat, Tooth necklace, Boundary post, Weather vane, Trophy board, Insect case, Big chest, Wooden bow, Smokehouse, Compost bin, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Drum, Gusli, Leather bag, Leather sling, Loom, Barrel, Brine tub, Wall shelf, Raft, Rain barrel, Rain catcher, Straw target, Straw dummy, Watering can, Waterskin, Fermenting barrel, Log hive, Frame hive, Well, Bucket, Cloth, Wall flag, Team banner, Great banner, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Glass jar, Greenhouse, Kite, Canvas tent, Dye vat, Tarred cloak, Bell, Crystal pendant, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Copper ore, Crystal, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Crayfish, Log, Watering can with water, Waterskin with water, Waterskin with sea water, Bucket of water, Fireflies in a jar, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Composite bow, Cider, Sour turnip, Sour carrot, Vinegar, Kvass, Beer, Mead, Honeycomb, Bee colony, Bandana, Blank book, Pumpkin scarecrow, Floating lantern, Bed, Rug, Stone bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Scarecrow, Little rug, Wide rug, Large rug, Runner rug, Tar torch, Iron chair, Iron bed, Mushroom lamp, Roast fish, Salted fish, Smoked fish, Fish soup, Cut stone, Arrow, Kiln, Hide rug, Slate, Setts, Planks, Poncho, Stone bench, Stone table, Insect frame, Bloomery, Cellar bin, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Figurine shelf, Fireplace, Forge, Hatch, Hatch 2×2, Table, Stool, Cupboard, Wide cupboard, Chair, Bench, Bookcase, Wide bookcase, Potter's wheel, Deck boards, Wooden shovel, Wall board, Bread in a bowl, Framed flower, Hand quern, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Anvil, Dutch stove, Fat, Tooth, Pipe, Bone needle, Pumpkin lantern, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Copper ingot, Gold circlet, White dye, Boiled crayfish, Crayfish soup, Jerky, Leather, Paper, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Dried berries, Dried mushrooms, Pastila, Log wall, Charcoal, Tar, Smoked meat, Compost, Kvass wort, Clam chowder, Meat stew, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Mead wort, Vegetable stew, Mushroom stew, Book, Rug, Little rug, Wide rug, Large rug, Runner rug, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Banana plant, Rose hip bush, Madder root, Tin ore, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Empty pumpkin lantern, Pickled mushrooms, Honey, Beeswax, Sign, Signpost, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Tallow candle, Nettle salve, Grains of gold, Bronze ingot, Copper gold pan, Compass, Healing balm, Snowman, Glass, Gold ingot, Tin ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Green roof tiles, Brick, Flatbread, Roof tiles, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Honey gingerbread, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold goblet, Silver goblet, Iron sickle, Iron skates, Candlestick, Pearl ring, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Wax candle, Oil lamp, Bone glue, Roasted acorns, Vase of flowers, Primrose tea, Smoker, Wilted flowers |
| Moss `plants:moss` | Bandage, Poultice, Healing balm | Bandage, Poultice, Healing balm |
| Salt `resources:salt` | Salted meat, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Turnip in brine, Carrot in brine | Turnip in brine, Carrot in brine, Salted meat, Salted fish, Sour turnip, Sour carrot |
| Sand `resources:sand` | Glass, Raw crucible | Glass, Raw crucible, Glass jar, Greenhouse, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Lantern, Compass, Crucible, Fireflies in a jar, Empty lantern, Mushroom lamp, Bronze ingot, Steel ingot, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Platinum ingot, Silver ingot, Iron ingot, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Pearl ring, Anvil, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Gold block, Copper gold pan, Gold ring, Gold circlet, Gold goblet |
| Clay `resources:clay` | Bloomery, Cellar bin, Smokehouse, Fireplace, Forge, Kiln, Brick, Dutch stove, Raw pot, Raw crucible, Raw oil lamp, Roof tiles | Kiln, Brick, Roof tiles, Bloomery, Cellar bin, Smokehouse, Fireplace, Forge, Raw pot, Raw crucible, Raw oil lamp, Dutch stove, Green roof tiles, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Flatbread, Charcoal, Tar, Honey gingerbread, Bloom, Steel ingot, Smoked meat, Smoked fish, Copper ingot, Glass, Gold ingot, Tin ingot, Bronze ingot, Platinum ingot, Silver ingot, Iron ingot, Oil lamp, Bone glue, Nettle salve, Roasted acorns, Vase of flowers, Primrose tea, Clam chowder, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Smoker, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup, Healing balm, Bread in a bowl, Kvass wort, Snowman, Rowing boat, Lantern, Tar torch, Tarred cloak, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Copper gold pan, Compass, Glass jar, Greenhouse, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Gold block, Gold ring, Gold circlet, Gold goblet, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Pearl ring, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Wilted flowers, Beer, Kvass, Empty lantern, Tin ore, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Composite bow, Mushroom lamp |
| Seashell `materials:seashell` | Shell beads, Wind chime of shells | Wind chime, Shell beads |
| Stone `resources:stone` | Pebbles, Cut stone, Bloomery, Smokehouse, Fireplace, Forge, Ice pick, Kiln, Brine tub, Potter's wheel, Slate, Well | Pebbles, Ice pick, Cut stone, Kiln, Slate, Bloomery, Smokehouse, Fireplace, Forge, Brine tub, Potter's wheel, Well, Setts, Stone bench, Stone table, Hand quern, Stone bed, Sundial, Brick, Flatbread, Roof tiles, Charcoal, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Tar, Honey gingerbread, Green roof tiles, Bloom, Steel ingot, Smoked meat, Smoked fish, Copper ingot, Glass, Gold ingot, Tin ingot, Bronze ingot, Platinum ingot, Silver ingot, Iron ingot, Raw pot, Raw crucible, Raw oil lamp, Oil lamp, Sunflower oil, Dutch stove, Bread in a bowl, Kvass wort, Snowman, Black dye, Bone glue, Nettle salve, Roasted acorns, Vase of flowers, Primrose tea, Clam chowder, Meat stew, Fish soup, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Smoker, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup, Healing balm, Rowing boat, Lantern, Tar torch, Tarred cloak, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Copper gold pan, Compass, Glass jar, Greenhouse, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Gold block, Gold ring, Gold circlet, Gold goblet, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Pearl ring, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Kvass, Wilted flowers, Beer, Empty lantern, Tin ore, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Composite bow, Mushroom lamp |
| Flint `resources:flint` | Fishing rod, Arrows, Stone hoe, Winter rod, Stone axe, Flint knife, Stone pickaxe, Stone scythe, Stone sickle, Flint spear, Stone sword | Fishing rod, Stone hoe, Winter rod, Flint knife, Stone sickle, Flint spear, Arrow, Stone axe, Stone pickaxe, Stone scythe, Stone sword, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Log, Roast fish, Salted fish, Smoked fish, Fish soup, Fat, Tooth, Pipe, Shell beads, Bone amulet, Bone needle, Amber pendant, Pearl necklace, Tooth necklace, Pumpkin lantern, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Planks, Log wall, Deck boards, Log hive, Boundary post, Weather vane, Charcoal, Raft, Straw dummy, Well, Team banner, Great banner, Tar, Anvil, Empty pumpkin lantern, Leather, Tallow candle, Nettle salve, Grains of gold, Trophy board, Insect frame, Insect case, Big chest, Wooden bow, Cellar bin, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Figurine shelf, Bellows, Hatch, Hatch 2×2, Drum, Gusli, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Rain barrel, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Fermenting barrel, Frame hive, Bucket, Wall flag, Pumpkin scarecrow, Greenhouse, Copper hoe, Ice auger, Bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Copper axe, Copper knife, Copper pickaxe, Scarecrow, Copper scythe, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Bronze axe, Bell, Bronze knife, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Honeycomb, Bee colony, Snowman, Copper ingot, Glass, Gold ingot, Black dye, Tin ingot, Bronze ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Lantern, Tar torch, Tarred cloak, Fur sleeping bag, Fur hat, Poncho, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Waterskin, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Canvas tent, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Banana plant, Rose hip bush, Madder root, Watering can with water, Bucket of water, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Empty lantern, Gold block, Platinum block, Silver block, Copper gold pan, Iron chair, Iron bed, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron sickle, Iron skates, Candlestick, Pearl ring, Compass, Rain catcher, Blank book, Composite bow, Floating lantern, Healing balm, Waterskin with water, Waterskin with sea water, Cider, Sour turnip, Sour carrot, Vinegar, Kvass, Beer, Mead, Honey, Beeswax, Copper ring, Copper needle, Copper sickle, Sundial, Glass jar, Bronze needle, Dutch stove, Book, Smoked meat, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Sunflower oil, Fireflies in a jar, Kvass wort, Clam chowder, Meat stew, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Mead wort, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup, Rug, Little rug, Wide rug, Large rug, Runner rug, Pickled mushrooms, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Honey gingerbread, Wax candle, Mushroom lamp, Kite, Stone bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Green roof tiles, Oil lamp, Bone glue, Roasted acorns, Vase of flowers, Primrose tea, Smoker, Wilted flowers |
| Branch `resources:branch` | Campfire, Wattle, Snowman, Spruce wreath, Spruce garland, Boundary post, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Bird snare, Torch, Live trap, Workbench, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Insect net, Arrows, Drying rack, Roast meat, Compost bin, Floating lanterns, Stone hoe, Ice pick, Winter rod, Pipe, Kite, Loom, Hide on the wall, Door wreath, Potter's wheel, Bone glue, Sundew glue, Stone axe, Bone-tipped arrows, Flint knife, Stone pickaxe, Wooden pickaxe, Rain catcher, Stone scythe, Wooden scythe, Wooden shovel, Stone sickle, Copper sickle, Iron sickle, Sign, Signpost, Snowshoes, Flint spear, Wooden sword, Stone sword, Hand quern, Tar torch, Hide tent, Canvas tent, Baked clams, Baked mussels, Fermenting barrel, Frame hive, Smoker, Crayfish trap | Campfire, Wattle, Spruce wreath, Spruce garland, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Bird snare, Torch, Live trap, Workbench, Insect net, Roast meat, Stone hoe, Ice pick, Winter rod, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Hide tent, Baked shellfish, Pearl, Crayfish trap, Arrow, Drying rack, Pipe, Hide on the wall, Stone axe, Stone pickaxe, Stone scythe, Stone sword, Roast fish, Boundary post, Compost bin, Loom, Potter's wheel, Rain catcher, Wooden shovel, Sign, Signpost, Hand quern, Fermenting barrel, Frame hive, Snowman, Floating lantern, Kite, Copper sickle, Canvas tent, Bone glue, Smoker, Tar torch, Iron sickle, Ash, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Copper ore, Crystal, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Crayfish, Log, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Banana plant, Rose hip bush, Madder root, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Pearl necklace, Pearl ring, Cider, Sour turnip, Sour carrot, Vinegar, Kvass, Beer, Mead, Composite bow, Grey dye, Salted fish, Smoked fish, Fish soup, Cut stone, Kiln, Hide rug, Slate, Setts, Planks, Fur hat, Poncho, Stone bench, Stone table, Trophy board, Insect frame, Insect case, Big chest, Bloomery, Wooden bow, Cellar bin, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Figurine shelf, Fireplace, Forge, Bellows, Hatch, Hatch 2×2, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Drum, Gusli, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Deck boards, Rain barrel, Wall board, Bread in a bowl, Framed flower, Straw target, Straw dummy, Watering can, Well, Bucket, Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Pumpkin scarecrow, Glass jar, Greenhouse, Copper hoe, Ice auger, Copper ring, Bed, Stone bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Copper axe, Copper knife, Copper needle, Copper pickaxe, Scarecrow, Copper scythe, Copper shovel, Sundial, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Tarred cloak, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Anvil, Dutch stove, Fat, Tooth, Shell beads, Bone amulet, Bone needle, Amber pendant, Tooth necklace, Pumpkin lantern, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Copper ingot, Crystal pendant, Gold circlet, White dye, Boiled crayfish, Crayfish soup, Jerky, Leather, Paper, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Dried berries, Dried mushrooms, Pastila, Log wall, Log hive, Weather vane, Charcoal, Raft, Tar, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Sunflower oil, Watering can with water, Bucket of water, Book, Fireflies in a jar, Tin ore, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Empty pumpkin lantern, Rug, Little rug, Wide rug, Large rug, Runner rug, Pickled mushrooms, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Mushroom lamp, Tallow candle, Nettle salve, Grains of gold, Bronze ingot, Copper gold pan, Compass, Leather bag, Leather sling, Waterskin, Canvas backpack, Thyme tea, Herbal blend, Healing balm, Mint tea, Fireweed tea, Honeycomb, Bee colony, Glass, Gold ingot, Black dye, Tin ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Iron chair, Iron bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Brick, Flatbread, Roof tiles, Honey gingerbread, Green roof tiles, Smoked meat, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold goblet, Silver goblet, Iron skates, Candlestick, Fur sleeping bag, Waterskin with water, Waterskin with sea water, Oil lamp, Honey, Beeswax, Roasted acorns, Vase of flowers, Primrose tea, Clam chowder, Meat stew, Yellow dye, Pink dye, Violet dye, Brown dye, Green dye, Ochre dye, Blue dye, Purple dye, Beer wort, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Vegetable stew, Mushroom stew, Kvass wort, Mead wort, Wilted flowers, Wax candle |
| Log `resources:log` | Log wall, Boundary post, Weather vane, Team banner, Great banner, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Anvil, Gold pan, Charcoal, Tar, Planks, Raft, Straw dummy, Log hive, Well | Log wall, Boundary post, Weather vane, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Charcoal, Raft, Straw dummy, Log hive, Well, Team banner, Great banner, Tar, Anvil, Grains of gold, Snowman, Copper ingot, Glass, Gold ingot, Black dye, Tin ingot, Bronze ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Honeycomb, Bee colony, Rowing boat, Lantern, Tar torch, Tarred cloak, Empty lantern, Gold block, Platinum block, Silver block, Copper gold pan, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Pearl ring, Compass, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Glass jar, Greenhouse, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Dutch stove, Honey, Beeswax, Tin ore, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mushroom lamp, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Mead wort, Honey gingerbread, Wax candle, Mead |
| Apple `plants:apple` | Apple juice, Apple jam, Apple pastila, Cranberry pastila, Rowan pastila | Apple juice, Pastila, Apple jam, Cider, Vinegar, Pickled mushrooms |
| Cherries `plants:cherry` | Cherry jam, Dried cherries | Cherry jam |
| Acorn `plants:acorn` | Roasted acorns, Brown dye | Roasted acorns, Brown dye |
| Rowan `plants:rowan` | Spruce wreath, Spruce garland, Rowan jam, Dried rowan berries, Rowan pastila | Spruce wreath, Spruce garland, Rowan jam |
| Cone `plants:cone` | Spruce wreath, Spruce garland | Spruce wreath, Spruce garland |
| Bait `tools:bait` | Fishing rod, Winter rod, Fish trap, Crayfish trap | — |
| Pebbles `tools:sling_stone` | Sling, Leather sling | — |
| Roach `animals:roach` | Crayfish trap, Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | Roast fish, Salted fish, Smoked fish, Fish soup |
| Pike `animals:pike` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Salmon `animals:salmon` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Cod `animals:cod` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Parrotfish `animals:parrotfish` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Catfish `animals:catfish` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Burbot `animals:burbot` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Tench `animals:tench` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Perch `animals:perch` | Crayfish trap, Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Cut stone `materials:cut_stone` | Setts, Stone bench, Stone table, Stone bed, Sundial, Hand quern | Setts, Stone bench, Stone table, Hand quern, Stone bed, Sundial, Sunflower oil |
| Arrow `tools:arrow` | Wooden bow, Composite bow | — |
| Raw meat `animals:raw_meat` | Crayfish trap, Roast meat, Jerky, Salted meat, Smoked meat, Meat stew, Meat in vinegar | Roast meat, Salted meat, Jerky, Smoked meat, Meat stew |
| Hide `animals:hide` | Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Drum, Hide rug, Hide on the wall, Bone skates, Iron skates, Snowshoes, Hide tent | Bone skates, Snowshoes, Hide tent, Hide rug, Hide on the wall, Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Drum, Iron skates, Bellows, Leather trousers, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Blank book, Canvas backpack, Composite bow, Waterskin with water, Waterskin with sea water, Book, Dye vat, Kvass wort, Clam chowder, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Mead wort, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup, Kvass, Beer, Mead, Green roof tiles |
| Bone `animals:bone` | Bone amulet, Bone glue, Composite bow, Bone-tipped arrows, Bone needle, Bone skates | Bone skates, Bone amulet, Bone needle, Bone glue, Composite bow, Fur sleeping bag, Fur hat, Poncho, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Waterskin, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Canvas tent, Tarred cloak, Waterskin with water, Waterskin with sea water, Dye vat, Kvass wort, Clam chowder, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Mead wort, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup, Kvass, Beer, Mead, Green roof tiles |
| Fat `animals:fat` | Leather, Tallow candle, Nettle salve | Leather, Tallow candle, Nettle salve, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Blank book, Canvas backpack, Composite bow, Pumpkin lantern, Floating lantern, Candlestick, Healing balm, Waterskin with water, Waterskin with sea water, Book, Empty pumpkin lantern, Dye vat, Kvass wort, Clam chowder, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Mead wort, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup, Kvass, Beer, Mead, Green roof tiles |
| Leather `materials:leather` | Blank book, Canvas backpack, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Composite bow, Rain catcher, Waterskin | Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Blank book, Canvas backpack, Composite bow, Waterskin with water, Waterskin with sea water, Book, Dye vat, Kvass wort, Clam chowder, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Mead wort, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup, Kvass, Beer, Mead, Green roof tiles |
| Driftwood `resources:driftwood` | Plank of driftwood, Wind chime of shells | Wind chime, Planks, Weather vane, Trophy board, Insect frame, Insect case, Big chest, Wooden bow, Cellar bin, Chest, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Figurine shelf, Bellows, Hatch, Hatch 2×2, Drum, Gusli, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Deck boards, Rain barrel, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Fermenting barrel, Log hive, Frame hive, Well, Bucket, Wall flag, Pumpkin scarecrow, Greenhouse, Copper hoe, Ice auger, Bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Copper axe, Copper knife, Copper pickaxe, Scarecrow, Copper scythe, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Bronze axe, Bell, Bronze knife, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Banana plant, Rose hip bush, Madder root, Watering can with water, Bucket of water, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Composite bow, Cider, Sour turnip, Sour carrot, Vinegar, Kvass, Beer, Mead, Honeycomb, Bee colony, Smoked meat, Smoked fish, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Sunflower oil, Tin ingot, Bloom, Platinum ingot, Silver ingot, Rug, Little rug, Wide rug, Large rug, Runner rug, Pickled mushrooms, Honey, Beeswax, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Canvas backpack, Floating lantern, Kite, Stone bed, Canvas tent, Tar torch, Tarred cloak, Iron chair, Iron bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Bronze ingot, Iron ingot, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Pearl ring, Book, Oil lamp, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Mead wort, Honey gingerbread, Wax candle, Bone glue, Tar, Nettle salve, Roasted acorns, Vase of flowers, Primrose tea, Clam chowder, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Smoker, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup, Healing balm, Steel ingot, Bronze needle, Anvil, Dutch stove, Safe, Iron needle, Iron sickle, Iron skates, Candlestick, Wilted flowers, Lantern, Green roof tiles, Steel needle, Compass, Empty lantern, Gold block, Copper gold pan, Gold ring, Gold circlet, Gold goblet |
| Seaweed `resources:seaweed` | Dried seaweed, Compost from seaweed | Dried seaweed |
| Weeds `plants:weeds` | Compost from weeds, Fibre from weeds | — |
| Tallow candle `tools:tallow_candle` | Empty pumpkin lantern, Pumpkin lantern, Floating lanterns, Candlestick | Pumpkin lantern, Floating lantern, Candlestick, Empty pumpkin lantern |
| Pumpkin `plants:pumpkin` | Baked pumpkin, Pumpkin lantern, Pumpkin scarecrow | Baked pumpkin, Pumpkin lantern, Pumpkin scarecrow, Empty pumpkin lantern |
| Glass `materials:glass` | Glass jar, Greenhouse, Lantern, Compass, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | Glass jar, Greenhouse, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Lantern, Compass, Fireflies in a jar, Empty lantern, Mushroom lamp |
| Iron ingot `materials:iron_bar` | Anvil, Iron hoe, Iron chair, Iron bed, Safe, Dutch stove, Steel ingot, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick | Anvil, Dutch stove, Steel ingot, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Compass, Gold block, Platinum block, Silver block, Copper gold pan, Gold ring, Silver ring, Crystal pendant, Gold circlet, Gold goblet, Silver goblet, Pearl ring |
| Gold ingot `materials:gold_bar` | Gold block, Gold ring, Gold circlet, Gold goblet | Gold block, Gold ring, Gold circlet, Gold goblet |
| Silver ingot `materials:silver_bar` | Silver block, Silver ring, Crystal pendant, Silver goblet, Pearl ring | Silver block, Silver ring, Crystal pendant, Silver goblet, Pearl ring |
| Fluffy yarn `animals:wool_yarn` | Cloth from yarn, Poncho | Poncho |
| Raw pot `tools:raw_pot` | Clay pot, Jug, Mugs | Clay pot, Jug, Mugs, Bone glue, Tar, Nettle salve, Roasted acorns, Vase of flowers, Primrose tea, Clam chowder, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Smoker, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup, Healing balm, Wilted flowers, Beer, Composite bow, Rowing boat, Lantern, Tar torch, Tarred cloak, Green roof tiles, Empty lantern |
| Clay pot `tools:pot` | Vase with a bouquet, Vase of flowers, Smoker | Bone glue, Tar, Nettle salve, Roasted acorns, Vase of flowers, Primrose tea, Clam chowder, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Smoker, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup, Healing balm, Wilted flowers, Beer, Composite bow, Rowing boat, Lantern, Tar torch, Tarred cloak, Green roof tiles, Empty lantern |
| Bronze ingot `materials:bronze_bar` | Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword | Bronze axe, Bell, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Platinum ingot, Silver ingot, Iron ingot, Platinum block, Silver block, Silver ring, Crystal pendant, Silver goblet, Pearl ring, Anvil, Dutch stove, Steel ingot, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Compass, Gold block, Copper gold pan, Gold ring, Gold circlet, Gold goblet |
| Steel ingot `materials:steel_bar` | Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword | Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword |
| Tar `materials:tar` | Rowing boat, Lantern, Tar torch, Tarred cloak | Rowing boat, Lantern, Tar torch, Tarred cloak, Empty lantern |
| Nettle leaves `plants:nettle_leaves` | Nettle salve, Green dye | Nettle salve, Green dye, Healing balm, Green roof tiles |
| Wild flowers `plants:wild_flowers` | Bouquet, Wreath of wild flowers | Bouquet, Wreath of wild flowers, Vase of flowers, Wilted flowers |
| Seed `plants:grain` | Flour, Flour on the quern, Beer wort | Flour, Beer wort, Beer, Flatbread, Honey gingerbread, Bread in a bowl, Kvass wort, Kvass |
| Flour `plants:flour` | Flatbread, Honey gingerbread | Flatbread, Honey gingerbread, Bread in a bowl, Kvass wort, Kvass |
| Flatbread `plants:flatbread` | Bread in a bowl, Kvass wort | Bread in a bowl, Kvass wort, Kvass |
| Evening primrose flowers `plants:evening_primrose` | Primrose tea, Flower wreath, Framed flower, Vase of flowers, Yellow dye | Flower wreath, Framed flower, Primrose tea, Yellow dye |
| Sunflower seeds `plants:sunflower_seeds` | Roasted seeds, Sunflower oil | Roasted seeds, Sunflower oil |
| Waterskin with water `tools:waterskin_full` | Clam chowder, Mussel chowder, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Kvass wort, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Mead wort, Vegetable stew, Mushroom stew, Porcini stew, Honey fungus stew, Chanterelle stew, Boiled crayfish, Crayfish soup | Dye vat, Kvass wort, Clam chowder, Meat stew, Fish soup, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Mead wort, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup, Kvass, Beer, Mead, Green roof tiles |
| Waterskin with sea water `tools:waterskin_sea` | Boil sea water, Boil sea water in a pot | — |
| Clam `animals:clam` | Baked clams, Clam chowder | Baked shellfish, Clam chowder |
| Pearl mussel `animals:mussel` | Baked mussels, Mussel chowder, Bait from a mussel | Pearl, Pearl necklace, Pearl ring |
| Pearl `animals:pearl` | Pearl necklace, Pearl ring | Pearl necklace, Pearl ring |
| Vinegar `plants:vinegar` | Pickled mushrooms, Pickled honey fungus, Pickled chanterelles, Meat in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar | Pickled mushrooms |
| Dried thyme `plants:dried_thyme` | Thyme tea, Herbal blend, Healing balm | Thyme tea, Herbal blend, Healing balm |
| Dried mint `plants:dried_mint` | Mint tea, Herbal blend | Mint tea, Herbal blend |
| Dried fireweed `plants:dried_fireweed` | Fireweed tea, Herbal blend | Fireweed tea, Herbal blend |
| Rose hip `plants:rosehip` | Rosehip tea, Rose hip jam, Dried rosehips | Rosehip tea, Rose hip jam |
| Honey `plants:honey` | Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Mead wort, Honey gingerbread | Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Mead wort, Honey gingerbread, Mead |
| Crayfish `tools:crayfish` | Boiled crayfish, Crayfish soup | Boiled crayfish, Crayfish soup |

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
| Boardwalk | dig | Deck boards | Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Brick | dig | Brick | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Copper ore | dig | Copper ore | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Cut stone | dig | Cut stone | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Gold block | dig | Gold block | Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Gold ore | dig | Gold ore | Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Iron ore | dig | Iron ore | Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Log wall | dig | Log wall | Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Paved road | dig | Setts | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Planks | dig | Planks | Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Platinum block | dig | Platinum block | Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Platinum ore | dig | Platinum ore | Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Green roof tiles | dig | Green roof tiles | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Slate | dig | Slate | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Roof tiles | dig | Roof tiles | Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Silver block | dig | Silver block | Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Silver ore | dig | Silver ore | Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Tin ore | dig | Tin ore | Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Wattle | dig | Wattle | hands, Fishing rod, Insect net, Gold pan, Copper gold pan, Stone hoe, Copper hoe, Iron hoe, Ice pick, Ice auger, Winter rod, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword, Watering can with water |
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
| Acacia | gather | Wasp nest, Acacia pod, Branch | hands |
| Apple tree | gather | Wasp nest, Apple seeds, Branch, Apple | hands |
| Birch | gather | Wasp nest, Birch catkin, Branch | hands |
| Bird cherry | gather | Wasp nest, Bird cherry, Branch | hands |
| Ceiba | gather | Wasp nest, Ceiba pod, Branch | hands |
| Cherry | gather | Wasp nest, Cherry pit, Branch, Cherries | hands |
| Dead tree | gather | Branch | hands |
| Fan palm | gather | Wasp nest, Fan palm fruit, Branch | hands |
| Fir | gather | Fir cone, Branch | hands |
| Larch | gather | Larch cone, Branch | hands |
| Linden | gather | Wasp nest, Linden nutlets, Branch | hands |
| Mangrove | gather | Wasp nest, Mangrove propagule, Branch | hands |
| Maple | gather | Wasp nest, Maple samara, Branch | hands |
| Oak | gather | Wasp nest, Acorn, Branch | hands |
| Palm | gather | Wasp nest, Sprouted coconut, Branch, Coconut | hands |
| Pine | gather | Pine cone, Branch | hands |
| Poplar | gather | Wasp nest, Poplar fluff, Branch | hands |
| Red maple | gather | Wasp nest, Red maple samara, Branch | hands |
| Rowan | gather | Wasp nest, Rowan seeds, Branch, Rowan | hands |
| Spruce | gather | Cone, Branch | hands |
| Willow | gather | Wasp nest, Willow catkin, Branch | hands |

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
| Copperwort, Copperwort | mow | Copperwort, Copperwort seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Goldbloom, Goldbloom | mow | Goldbloom, Goldbloom seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Rustwort, Rustwort | mow | Rustwort, Rustwort seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Silverweed, Silverweed | mow | Silverweed, Silverweed seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Tinwort, Tinwort | mow | Tinwort, Tinwort seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Cactus | mow | Fiber, Prickly pear fruit, Cactus seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Cactus | mow | Fiber, Cactus seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Carrot, Giant carrot | mow | Carrot, Carrot seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Cattail, Cattail | mow | Fiber, Cattail seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Chanterelles, Chanterelles | mow | Chanterelles, Chanterelle spores | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Clover, Clover | mow | Fiber, Clover seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Cranberry, Cranberry | mow | Cranberry, Cranberry seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Ears, Wheat | mow | Seed | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Evening primrose, Evening primrose | mow | Evening primrose flowers, Evening primrose seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Fern, Fern | mow | Fiber, Fern spores | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Fireweed, Fireweed | mow | Fireweed leaves, Fireweed seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Flax, Flax | mow | Flax stems, Flax seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Flowers | mow | Herb seeds, Wild flowers, Yellow flower seeds, White flower seeds, Red flower seeds, Peas | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Fly agaric, Fly agaric | mow | Fly agaric, Fly agaric spores | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant pea pod, Peas | mow | Peas | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant pumpkin, Pumpkin | mow | Pumpkin, Pumpkin seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant sunflower, Sunflower, Wild sunflower | mow | Sunflower seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant turnip, Turnip | mow | Turnip, Turnip seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Glowing mushrooms, Glowing mushrooms | mow | Glowing mushroom, Glowing mushroom spores | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Herbs | mow | Fiber, Meadow herb seeds, Carrot seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Herbs | mow | Fiber, Meadow herb seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Honey fungus, Honey fungus | mow | Honey fungus, Honey fungus spores | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Madder | dig out | Madder root | Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Madder, Madder | mow | Fiber, Madder seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Shy mimosa, Shy mimosa | mow | Fiber, Mimosa seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Mint, Mint | mow | Mint sprigs, Mint seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Monstera, Monstera | mow | Fiber, Monstera seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Morels, Morels | mow | Morels, Morel spores | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Moss, Moss | mow | Moss, Moss spores | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Mushrooms, Mushrooms | mow | Mushroom, Mushroom spores | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Nettle, Nettle | mow | Fiber, Nettle leaves, Nettle seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Oak sapling | mow | Acorn | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Porcini, Porcini | mow | Porcini, Porcini spores | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant puffball, Giant puffball | mow | Puffball, Puffball spores | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Reed, Reed | mow | Fiber, Reed seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Sedge, Sedge | mow | Fiber, Sedge seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Yellow flowers | mow | Herb seeds, Yellow flower seeds, Wild flowers | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Blue flowers | mow | Herb seeds, Blue flower seeds, Wild flowers | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Orange flowers | mow | Herb seeds, Orange flower seeds, Wild flowers | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Pink flowers | mow | Herb seeds, Pink flower seeds, Wild flowers | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Red flowers | mow | Herb seeds, Red flower seeds, Wild flowers | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Violet flowers | mow | Herb seeds, Violet flower seeds, Wild flowers | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| White flowers | mow | Herb seeds, White flower seeds, Wild flowers | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Spruce sapling | mow | Cone | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Sundew, Sundew | mow | Sundew leaves, Sundew seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Tall grass | mow | Fiber, Tall grass seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Tall grass | mow | Fiber, Tall grass seeds, Turnip seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Wild thyme, Wild thyme | mow | Thyme sprigs, Thyme seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Grass | mow | Herb seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe |
| Water lily, Water lily | mow | Water lily seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Weeds | mow | Weeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Wild pumpkin | mow | Pumpkin seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Woad, Woad | mow | Woad leaves, Woad seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |

## Stations

| Station | Class | Depth | Recipes | Also |
|---|---|---|---|---|
| Hands, no station | — | 0 | Cord, Bandage, Campfire, Log wall, Wattle, Snowman, Spruce wreath, Spruce garland, Boundary post, Fence, Wicket, Gate, Woven hat, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Bait, Ladder, Sling, Pebbles, Bird snare, Torch, Live trap, Weather vane, Woven pouch, Workbench, Insect net, Butcher a small carcass, Butcher a carcass, Salted meat, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Salted fish, Fibre from weeds, Grass bedding, Fur sleeping bag, Tallow candle, Pumpkin lantern, Canvas backpack, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Floating lanterns, Mushroom lamp, Gold pan, Stone hoe, Ice pick, Winter rod, Pipe, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Leather bag, Leather sling, Fluffy yarn, Linen thread, Door wreath, Raft, Flint knife, Bone needle, Wooden pickaxe, Amber pendant, Wooden scythe, Stone sickle, Sign, Signpost, Bone skates, Snowshoes, Flint spear, Wooden sword, Bouquet, Wreath of wild flowers, Vase with a bouquet, Flour, Flower wreath, Vase of flowers, Tar torch, Hide tent, Canvas tent, Waterskin, Bait from a mussel, Pearl necklace, Kvass wort, Turnip in brine, Carrot in brine, Apple juice, Pickled mushrooms, Pickled honey fungus, Pickled chanterelles, Meat in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Fish in vinegar, Log hive, Smoker, Honey and wax, Wax candle, Mead wort, Crayfish trap, Wind chime of shells | — |
| Campfire `core:campfire` | `campfire` | 0 | Roast mushrooms, Roast honey fungus, Roast porcini, Roast chanterelles, Poultice, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast fish, Roast meat, Baked pumpkin, Bone glue, Nettle salve, Roasted acorns, Sundew glue, Primrose tea, Roasted seeds, Boil sea water, Baked clams, Baked mussels, Clam chowder, Mussel chowder, Meat stew, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Fish soup, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Healing balm, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Vegetable stew, Mushroom stew, Porcini stew, Honey fungus stew, Chanterelle stew, Boil sea water in a pot, Boiled crayfish, Crayfish soup | burns: put out and lit with fuel |
| Weather vane `tools:weather_vane` | `vane` | 5 | — | — |
| Workbench `tools:workbench` | `workbench` | 2 | Trophy board, Insect frame, Insect case, Cut stone, Setts, Wall flag, Team banner, Great banner, Big chest, Bloomery, Wooden bow, Arrows, Cellar bin, Chest, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Door, Door 2×2, Door 2×3, Gate 3×3, Drying rack, Smokehouse, Plank of driftwood, Compost bin, Blank book, Pumpkin scarecrow, Figurine shelf, Fireplace, Forge, Anvil, Bellows, Glass jar, Gold pan of planks, Greenhouse, Hatch, Hatch 2×2, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Copper hoe, Ice auger, Drum, Gusli, Copper ring, Kiln, Kite, Loom, Poncho, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Hide rug, Hide on the wall, Brine tub, Stone bench, Stone table, Stone bed, Dutch stove, Bookcase, Wide bookcase, Wall shelf, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Potter's wheel, Stone axe, Planks, Deck boards, Copper axe, Bronze axe, Bell, Rowing boat, Composite bow, Bone-tipped arrows, Copper knife, Bronze knife, Lantern, Copper needle, Bronze needle, Stone pickaxe, Copper pickaxe, Bronze pickaxe, Rain barrel, Rain catcher, Scarecrow, Stone scythe, Copper scythe, Bronze scythe, Wooden shovel, Copper shovel, Bronze shovel, Copper sickle, Wall board, Bronze spear, Sundial, Stone sword, Copper sword, Bronze sword, Bread in a bowl, Framed flower, Hand quern, Tarred cloak, Straw target, Straw dummy, Watering can, Dye vat, Slate, Fermenting barrel, Frame hive, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | tools are mended here |
| Wall flag `tools:banner_small` | `banner_small` | 7 | — | — |
| Team banner `tools:banner` | `banner` | 7 | — | — |
| Great banner `tools:banner_large` | `banner_large` | 7 | — | — |
| Bloomery `tools:bloomery` | `bloomery` | 5 | Bloom, Steel ingot | burns: put out and lit with fuel |
| Drying rack `tools:drying_rack` | `drying_rack` | 3 | Jerky, Leather, Paper, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Dried blueberries, Dried raspberries, Dried currants, Dried cranberries, Dried cherries, Dried rowan berries, Dried rosehips, Dried mushrooms, Dried morels, Dried honey fungus, Dried porcini, Dried chanterelles, Apple pastila, Cranberry pastila, Rowan pastila | — |
| Smokehouse `animals:smokehouse` | `smokehouse` | 5 | Smoked meat, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish, Smoked fish | burns: put out and lit with fuel |
| Compost bin `plants:compost_bin` | `compost_bin` | 5 | Compost from rot, Compost from seaweed, Compost from grass, Compost from weeds | — |
| Pumpkin scarecrow `plants:pumpkin_scarecrow` | `pumpkin_scarecrow` | 7 | — | — |
| Fireplace `tools:fireplace` | `fireplace` | 5 | — | burns: put out and lit with fuel; stands in for: Campfire |
| Forge `tools:forge` | `forge` | 5 | Copper ingot, Glass, Iron ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Bronze ingot | burns: put out and lit with fuel |
| Anvil `tools:anvil` | `anvil` | 13 | Gold block, Platinum block, Silver block, Copper gold pan, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Compass, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Pearl ring | — |
| Bellows `tools:bellows` | `bellows` | 5 | — | — |
| Greenhouse `tools:greenhouse` | `greenhouse` | 7 | — | — |
| Kiln `tools:kiln` | `kiln` | 3 | Brick, Charcoal, Clay pot, Crucible, Tar, Oil lamp, Jug, Mugs, Flatbread, Roof tiles, Green roof tiles, Honey gingerbread | burns: put out and lit with fuel |
| Loom `tools:loom` | `loom` | 5 | Coarse cloth, Cloth from yarn, Linen cloth, Rug, Little rug, Wide rug, Large rug, Runner rug | — |
| Dutch stove `tools:brick_stove` | `brick_stove` | 13 | — | burns: put out and lit with fuel |
| Potter's wheel `tools:potters_wheel` | `potters_wheel` | 5 | Raw pot, Raw crucible, Raw oil lamp | — |
| Bell `tools:bell` | `bell` | 10 | — | — |
| Rain barrel `tools:rain_barrel` | `rain_barrel` | 5 | — | — |
| Rain catcher `tools:rain_catcher` | `rain_catcher` | 5 | — | — |
| Scarecrow `tools:scarecrow` | `scarecrow` | 7 | — | — |
| Sundial `tools:sundial` | `sundial` | 7 | — | — |
| Hand quern `plants:quern` | `quern` | 5 | Flour on the quern, Acorn flour, Sunflower oil | — |
| Straw target `tools:straw_target` | `target` | 5 | — | — |
| Straw dummy `tools:straw_dummy` | `dummy` | 4 | — | — |
| Dye vat `plants:dye_vat` | `dye_vat` | 6 | — | — |
| Well `tools:well` | `well` | 5 | — | — |
| Wind chime `tools:wind_chime` | `chime` | 2 | — | — |

## Chains

What each thing made comes of, by the ways that give it its depth: raw, what the world and the start give;
intermediate, things made on the way; stations and tools, those this way cannot do without.

| Thing made | Depth | Raw | Intermediate | Stations | Tools |
|---|---|---|---|---|---|
| Baked shellfish `animals:baked_clams` | 1 | Clam, Branch | — | — | — |
| Bone `animals:bone` | 1 | Small carcass | — | — | — |
| Hide `animals:hide` | 1 | Small carcass | — | — | — |
| Pearl `animals:pearl` | 1 | Pearl mussel, Branch | — | — | — |
| Raw meat `animals:raw_meat` | 1 | Small carcass | — | — | — |
| Fluffy yarn `animals:wool_yarn` | 1 | Hare fluff | — | — | — |
| Campfire `core:campfire` | 1 | Branch, Fiber | — | — | — |
| Cord `materials:cord` | 1 | Fiber | — | — | — |
| Wattle `materials:wattle` | 1 | Branch | — | — | — |
| Apple juice `plants:apple_juice` | 1 | Apple | — | — | — |
| Baked pumpkin `plants:baked_pumpkin` | 1 | Pumpkin | — | — | — |
| Bandage `plants:bandage` | 1 | Moss, Fiber | — | — | — |
| Bouquet `plants:bouquet` | 1 | Wild flowers, Fiber | — | — | — |
| Carrot in brine `plants:brined_carrot` | 1 | Carrot, Salt | — | — | — |
| Turnip in brine `plants:brined_turnip` | 1 | Turnip, Salt | — | — | — |
| Flour `plants:flour` | 1 | Seed | — | — | — |
| Flower wreath `plants:flower_wreath` | 1 | Evening primrose flowers, Fiber | — | — | — |
| Roast mushrooms `plants:fried_mushrooms` | 1 | Mushroom | — | — | — |
| Linen thread `plants:linen_thread` | 1 | Flax stems | — | — | — |
| Roasted seeds `plants:roasted_seeds` | 1 | Sunflower seeds | — | — | — |
| Wreath of wild flowers `plants:wild_wreath` | 1 | Wild flowers, Fiber | — | — | — |
| Bait `tools:bait` | 1 | Land | — | — | — |
| Woven hat `tools:fiber_hat` | 1 | Fiber | — | — | — |
| Pebbles `tools:sling_stone` | 1 | Stone | — | — | — |
| Torch `tools:torch` | 1 | Branch, Fiber | — | — | — |
| Insect net `animals:cord_net` | 2 | Branch, Fiber | Cord | — | — |
| Roast meat `animals:roasted_meat` | 2 | Branch, Small carcass | Raw meat | — | — |
| Salted meat `animals:salted_meat` | 2 | Salt, Small carcass | Raw meat | — | — |
| Poultice `plants:poultice` | 2 | Moss, Fiber | Bandage | — | — |
| Spruce garland `plants:spruce_garland` | 2 | Branch, Cone, Rowan, Fiber | Cord | — | — |
| Spruce wreath `plants:spruce_wreath` | 2 | Branch, Cone, Rowan, Fiber | Cord | — | — |
| Bast shoes `tools:bast_shoes` | 2 | Fiber | Cord | — | — |
| Braided bracelet `tools:bracelet` | 2 | Fiber | Cord | — | — |
| Sling `tools:cord_sling` | 2 | Fiber | Cord | — | — |
| Crayfish trap `tools:crayfish_trap` | 2 | Branch, Fiber | Cord | — | — |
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
| Bone skates `tools:skates` | 2 | Small carcass, Fiber | Bone, Hide, Cord | — | — |
| Bird snare `tools:snare` | 2 | Branch, Fiber | Cord | — | — |
| Snowshoes `tools:snowshoes` | 2 | Branch, Small carcass, Fiber | Hide, Cord | — | — |
| Stone hoe `tools:stone_hoe` | 2 | Flint, Branch, Fiber | Cord | — | — |
| Stone sickle `tools:stone_sickle` | 2 | Flint, Branch, Fiber | Cord | — | — |
| Straw hat `tools:straw_hat` | 2 | Fiber | Cord | — | — |
| Live trap `tools:trap` | 2 | Branch, Fiber | Cord | — | — |
| Woven pouch `tools:wicker_bag` | 2 | Fiber | Cord | — | — |
| Wicket `tools:wicket` | 2 | Branch, Fiber | Cord | — | — |
| Wind chime `tools:wind_chime` | 2 | Seashell, Driftwood, Fiber | Cord | — | — |
| Winter rod `tools:winter_rod` | 2 | Branch, Flint, Fiber | Cord | — | — |
| Wooden pickaxe `tools:wooden_pickaxe` | 2 | Branch, Fiber | Cord | — | — |
| Wooden scythe `tools:wooden_scythe` | 2 | Branch, Fiber | Cord | — | — |
| Wooden sword `tools:wooden_sword` | 2 | Branch, Fiber | Cord | — | — |
| Workbench `tools:workbench` | 2 | Branch, Fiber | Cord | — | — |
| Fat `animals:fat` | 3 | Carcass, Flint, Branch, Fiber | Cord | — | Flint knife |
| Pearl necklace `animals:pearl_necklace` | 3 | Pearl mussel, Branch, Fiber, Flint | Pearl, Cord | — | Flint knife |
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
| Paper `materials:paper` | 4 | Fiber, Branch | Cord | Drying rack, Workbench | — |
| Setts `materials:paving` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Planks `materials:planks` | 4 | Driftwood, Branch, Flint, Fiber | Cord | Workbench | Stone axe |
| Roof tiles `materials:roof_tiles` | 4 | Clay, Stone, Branch, Fiber | Cord | Kiln, Workbench | — |
| Dried berries `plants:dried_berries` | 4 | Blueberry, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried fireweed `plants:dried_fireweed` | 4 | Fireweed leaves, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried mint `plants:dried_mint` | 4 | Mint sprigs, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried mushrooms `plants:dried_mushrooms` | 4 | Mushroom, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried thyme `plants:dried_thyme` | 4 | Thyme sprigs, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Flatbread `plants:flatbread` | 4 | Seed, Stone, Clay, Branch, Fiber | Flour, Cord | Kiln, Workbench | — |
| Pastila `plants:pastila` | 4 | Apple, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Puffball powder `plants:puffball_powder` | 4 | Puffball, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried seaweed `resources:dried_seaweed` | 4 | Seaweed, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Boundary post `tools:boundary_post` | 4 | Log, Branch, Fiber, Flint | Cord | Workbench | Stone axe |
| Carved bear `tools:figurine_bear` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe, Flint knife |
| Carved deer `tools:figurine_deer` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe, Flint knife |
| Carved duck `tools:figurine_duck` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe, Flint knife |
| Carved fox `tools:figurine_fox` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe, Flint knife |
| Carved hare `tools:figurine_hare` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe, Flint knife |
| Carved horse `tools:figurine_horse` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe, Flint knife |
| Carved figure `tools:figurine_person` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe, Flint knife |
| Fur sleeping bag `tools:fur_bedroll` | 4 | Small carcass, Fiber, Flint, Branch | Hide, Cord, Bone | — | Bone needle, Flint knife |
| Fur hat `tools:fur_hat` | 4 | Small carcass, Fiber, Branch, Flint | Hide, Cord, Bone | Workbench | Bone needle, Flint knife |
| Gold pan `tools:gold_pan` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe, Flint knife |
| Raft `tools:raft` | 4 | Log, Fiber, Flint, Branch | Cord | Workbench | Stone axe |
| Stone bench `tools:stone_bench` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Stone table `tools:stone_table` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Straw dummy `tools:straw_dummy` | 4 | Log, Fiber, Flint, Branch | Cord | Workbench | Stone axe |
| Tallow candle `tools:tallow_candle` | 4 | Fiber, Carcass, Flint, Branch | Fat, Cord | — | Flint knife |
| Tooth necklace `tools:tooth_necklace` | 4 | Carcass, Fiber, Flint, Branch | Tooth, Cord | — | Flint knife |
| Insect case `animals:insect_case` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Insect frame `animals:insect_frame` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Smokehouse `animals:smokehouse` | 5 | Stone, Clay, Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Trophy board `animals:trophy_board` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Deck boards `materials:boardwalk` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Compost bin `plants:compost_bin` | 5 | Branch, Driftwood, Fiber, Flint | Planks, Cord | Workbench | Stone axe |
| Fermenting barrel `plants:fermenting_barrel` | 5 | Branch, Driftwood, Fiber, Flint | Planks, Cord | Workbench | Stone axe |
| Framed flower `plants:flower_frame` | 5 | Evening primrose flowers, Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Frame hive `plants:frame_hive` | 5 | Branch, Driftwood, Fiber, Flint | Planks, Cord | Workbench | Stone axe |
| Log hive `plants:log_hive` | 5 | Log, Driftwood, Fiber, Flint, Branch | Planks, Cord | Workbench | Stone axe |
| Pumpkin lantern `plants:pumpkin_lantern` | 5 | Pumpkin, Fiber, Flint, Branch, Carcass | Tallow candle, Fat, Cord | — | Flint knife |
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
| Cellar bin `tools:cellar_bin` | 5 | Clay, Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Chest `tools:chest` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Cupboard `tools:cupboard` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Door `tools:door` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Door 2×2 `tools:door_2x2` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Door 2×3 `tools:door_2x3` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Gate 3×3 `tools:door_3x3` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Drum `tools:drum` | 5 | Driftwood, Small carcass, Fiber, Branch, Flint | Planks, Hide, Cord | Workbench | Stone axe |
| Figurine shelf `tools:figurine_shelf` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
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
| Straw target `tools:straw_target` | 5 | Fiber, Driftwood, Branch, Flint | Cord, Planks | Workbench | Stone axe |
| Table `tools:table` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Bread in a bowl `tools:table_bread` | 5 | Driftwood, Branch, Seed, Flint, Stone, Clay, Fiber | Planks, Flatbread, Flour, Cord | Workbench, Kiln | Stone axe |
| Wall shelf `tools:wall_shelf` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Watering can `tools:watering_can` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Waterskin `tools:waterskin` | 5 | Fiber, Small carcass, Carcass, Branch, Flint | Leather, Cord, Hide, Fat, Bone | Drying rack, Workbench | Bone needle, Flint knife |
| Weather vane `tools:weather_vane` | 5 | Log, Driftwood, Fiber, Flint, Branch | Planks, Cord | Workbench | Stone axe |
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
| Gold ingot `materials:gold_bar` | 6 | Grains of gold, Log, Stone, Clay, Flint, Branch, Fiber | Charcoal, Brick, Cord | Forge, Kiln, Workbench | Gold pan, Stone axe, Flint knife |
| Raw crucible `materials:raw_crucible` | 6 | Clay, Sand, Stone, Branch, Driftwood, Flint, Fiber | Planks, Cord | Potter's wheel, Workbench | Stone axe |
| Beeswax `plants:beeswax` | 6 | Honeycomb, Log, Driftwood, Fiber, Flint, Branch | Planks, Cord | Log hive, Workbench | Stone axe |
| Compost `plants:compost` | 6 | Rot, Branch, Driftwood, Fiber, Flint | Planks, Cord | Compost bin, Workbench | Stone axe |
| Dye vat `plants:dye_vat` | 6 | Waterskin with water, Driftwood, Fiber, Branch, Flint, Small carcass, Carcass | Planks, Cord, Waterskin, Leather, Hide, Fat, Bone | Workbench, Drying rack | Stone axe, Bone needle, Flint knife |
| Honey `plants:honey` | 6 | Honeycomb, Log, Driftwood, Fiber, Flint, Branch | Planks, Cord | Log hive, Workbench | Stone axe |
| Kvass wort `plants:kvass_wort` | 6 | Waterskin with water, Seed, Stone, Clay, Fiber, Small carcass, Carcass, Branch, Flint | Flatbread, Waterskin, Flour, Leather, Cord, Hide, Fat, Bone | Kiln, Workbench, Drying rack | Bone needle, Flint knife |
| Pickled mushrooms `plants:pickled_mushrooms` | 6 | Mushroom, Vinegar, Cider, Apple, Branch, Driftwood, Fiber, Flint | Apple juice, Planks, Cord | Fermenting barrel, Workbench | Stone axe |
| Sunflower oil `plants:sunflower_oil` | 6 | Sunflower seeds, Branch, Stone, Driftwood, Flint, Fiber | Cut stone, Planks, Cord | Hand quern, Workbench | Wooden pickaxe, Stone axe |
| Raw oil lamp `tools:raw_oil_lamp` | 6 | Clay, Stone, Branch, Driftwood, Flint, Fiber | Planks, Cord | Potter's wheel, Workbench | Stone axe |
| Raw pot `tools:raw_pot` | 6 | Clay, Stone, Branch, Driftwood, Flint, Fiber | Planks, Cord | Potter's wheel, Workbench | Stone axe |
| Crucible `materials:crucible` | 7 | Clay, Sand, Stone, Branch, Driftwood, Fiber, Flint | Raw crucible, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Honey gingerbread `plants:honey_gingerbread` | 7 | Seed, Honeycomb, Stone, Clay, Log, Branch, Driftwood, Fiber, Flint | Flour, Honey, Planks, Cord | Kiln, Log hive, Workbench | Stone axe |
| Mead wort `plants:mead_wort` | 7 | Waterskin with water, Honeycomb, Fiber, Log, Small carcass, Carcass, Driftwood, Branch, Flint | Honey, Waterskin, Leather, Cord, Hide, Fat, Planks, Bone | Log hive, Drying rack, Workbench | Bone needle, Stone axe, Flint knife |
| Pumpkin scarecrow `plants:pumpkin_scarecrow` | 7 | Fiber, Pumpkin, Driftwood, Branch, Flint | Planks, Cloth, Cord | Workbench, Loom | Stone axe |
| Wax candle `plants:wax_candle` | 7 | Fiber, Honeycomb, Log, Driftwood, Flint, Branch | Beeswax, Planks, Cord | Log hive, Workbench | Stone axe |
| Bandana `tools:bandana` | 7 | Branch, Fiber, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Team banner `tools:banner` | 7 | Log, Fiber, Flint, Branch, Driftwood | Cloth, Cord, Planks | Workbench, Loom | Stone axe |
| Great banner `tools:banner_large` | 7 | Log, Fiber, Flint, Branch, Driftwood | Cloth, Cord, Planks | Workbench, Loom | Stone axe |
| Wall flag `tools:banner_small` | 7 | Driftwood, Fiber, Branch, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Blank book `tools:blank_book` | 7 | Fiber, Branch, Small carcass, Carcass, Flint, Driftwood | Paper, Leather, Cloth, Hide, Fat, Cord, Planks | Workbench, Drying rack, Loom | Flint knife, Stone axe |
| Canvas backpack `tools:canvas_backpack` | 7 | Fiber, Small carcass, Carcass, Branch, Flint, Driftwood | Cloth, Leather, Cord, Hide, Fat, Bone, Planks | Loom, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Large canvas `tools:canvas_large` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Tiny canvas `tools:canvas_mini` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Narrow canvas `tools:canvas_mini_tall` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Strip canvas `tools:canvas_mini_wide` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Small canvas `tools:canvas_small` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Tall canvas `tools:canvas_tall` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Wide canvas `tools:canvas_wide` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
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
| Floating lantern `tools:floating_lantern` | 7 | Branch, Fiber, Carcass, Driftwood, Flint | Cloth, Tallow candle, Cord, Fat, Planks | Loom, Workbench | Flint knife, Stone axe |
| Glass jar `tools:glow_lamp_empty` | 7 | Sand, Fiber, Branch, Log, Stone, Clay, Flint | Glass, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Stone axe |
| Greenhouse `tools:greenhouse` | 7 | Sand, Driftwood, Fiber, Branch, Log, Stone, Clay, Flint | Glass, Planks, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Stone axe |
| Hood `tools:hood` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Ice auger `tools:ice_auger` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Kilt `tools:kilt` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Kite `tools:kite` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Workbench, Loom | Stone axe |
| Linen shirt `tools:linen_shirt` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Linen trousers `tools:linen_trousers` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Empty oil lamp `tools:oil_lamp_empty` | 7 | Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw oil lamp, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Clay pot `tools:pot` | 7 | Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Rug `tools:rug` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Loom, Workbench | Stone axe |
| Large rug `tools:rug_large` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Loom, Workbench | Stone axe |
| Little rug `tools:rug_mat` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Loom, Workbench | Stone axe |
| Runner rug `tools:rug_runner` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Loom, Workbench | Stone axe |
| Wide rug `tools:rug_wide` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Loom, Workbench | Stone axe |
| Scarecrow `tools:scarecrow` | 7 | Fiber, Driftwood, Branch, Flint | Planks, Cloth, Cord | Workbench, Loom | Stone axe |
| Stone bed `tools:stone_bed` | 7 | Stone, Branch, Fiber, Driftwood, Flint | Cut stone, Cloth, Cord, Planks | Workbench, Loom | Wooden pickaxe, Stone axe |
| Sundial `tools:sundial` | 7 | Stone, Copper ore, Branch, Log, Clay, Fiber, Flint | Cut stone, Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Mugs `tools:table_cups` | 7 | Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Jug `tools:table_jug` | 7 | Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Canvas tent `tools:tent` | 7 | Branch, Fiber, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Loom, Workbench | Bone needle, Flint knife, Stone axe |
| Window `tools:window` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 1×2 `tools:window_1x2` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 2×1 `tools:window_2x1` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 2×2 `tools:window_2x2` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 3×2 `tools:window_3x2` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Bed `tools:wooden_bed` | 7 | Driftwood, Branch, Fiber, Flint | Planks, Cloth, Cord | Workbench, Loom | Stone axe |
| Clam chowder `animals:clam_chowder` | 8 | Clam, Carrot, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Fish soup `animals:fish_soup` | 8 | Roach, Carrot, Waterskin with water, Branch, Flint, Clay, Fiber, Stone, Small carcass, Carcass, Driftwood | Clay pot, Waterskin, Raw pot, Cord, Leather, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Fishing rod, Bone needle, Flint knife, Stone axe |
| Meat stew `animals:meat_stew` | 8 | Turnip, Carrot, Waterskin with water, Small carcass, Clay, Fiber, Stone, Carcass, Branch, Flint, Driftwood | Raw meat, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Bone glue `materials:bone_glue` | 8 | Branch, Small carcass, Clay, Stone, Driftwood, Fiber, Flint | Bone, Clay pot, Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Tar `materials:tar` | 8 | Log, Flint, Branch, Stone, Clay, Fiber, Driftwood | Clay pot, Raw pot, Cord, Planks | Kiln, Workbench, Potter's wheel | Stone axe |
| Tin ingot `materials:tin_bar` | 8 | Tin ore, Log, Stone, Clay, Copper ore, Driftwood, Flint, Branch, Fiber | Charcoal, Copper ingot, Planks, Brick, Cord | Forge, Kiln, Workbench | Copper pickaxe, Stone axe, Wooden pickaxe |
| Apple jam `plants:apple_jam` | 8 | Apple, Honeycomb, Clay, Stone, Log, Branch, Driftwood, Fiber, Flint | Honey, Clay pot, Raw pot, Planks, Cord | Kiln, Log hive, Potter's wheel, Workbench | Stone axe |
| Beer wort `plants:beer_wort` | 8 | Seed, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Blueberry jam `plants:blueberry_jam` | 8 | Blueberry, Honeycomb, Clay, Stone, Log, Branch, Driftwood, Fiber, Flint | Honey, Clay pot, Raw pot, Planks, Cord | Kiln, Log hive, Potter's wheel, Workbench | Stone axe |
| Cherry jam `plants:cherry_jam` | 8 | Cherries, Honeycomb, Clay, Stone, Log, Branch, Driftwood, Fiber, Flint | Honey, Clay pot, Raw pot, Planks, Cord | Kiln, Log hive, Potter's wheel, Workbench | Stone axe |
| Cranberry jam `plants:cranberry_jam` | 8 | Cranberry, Honeycomb, Clay, Stone, Log, Branch, Driftwood, Fiber, Flint | Honey, Clay pot, Raw pot, Planks, Cord | Kiln, Log hive, Potter's wheel, Workbench | Stone axe |
| Currant jam `plants:currant_jam` | 8 | Currant, Honeycomb, Clay, Stone, Log, Branch, Driftwood, Fiber, Flint | Honey, Clay pot, Raw pot, Planks, Cord | Kiln, Log hive, Potter's wheel, Workbench | Stone axe |
| Black dye `plants:dye_black` | 8 | Waterskin with water, Log, Clay, Flint, Branch, Stone, Fiber, Small carcass, Carcass, Driftwood | Charcoal, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Workbench, Drying rack | Stone axe, Bone needle, Flint knife |
| Blue dye `plants:dye_blue` | 8 | Woad leaves, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Brown dye `plants:dye_brown` | 8 | Acorn, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Gold dye `plants:dye_gold` | 8 | Goldbloom, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Green dye `plants:dye_green` | 8 | Nettle leaves, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Grey dye `plants:dye_grey` | 8 | Ash, Waterskin with water, Branch, Fiber, Clay, Stone, Small carcass, Carcass, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Campfire, Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Ochre dye `plants:dye_ochre` | 8 | Ochre, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Pink dye `plants:dye_pink` | 8 | Cranberry, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Purple dye `plants:dye_purple` | 8 | Murex snail, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Red dye `plants:dye_red` | 8 | Madder root, Waterskin with water, Branch, Clay, Driftwood, Fiber, Stone, Small carcass, Carcass, Flint | Clay pot, Waterskin, Raw pot, Planks, Leather, Cord, Hide, Fat, Bone | Kiln, Workbench, Potter's wheel, Drying rack | Wooden shovel, Bone needle, Stone axe, Flint knife |
| Rust dye `plants:dye_rust` | 8 | Rustwort, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Silver dye `plants:dye_silver` | 8 | Silverweed, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Slate dye `plants:dye_slate` | 8 | Tinwort, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Blue-green dye `plants:dye_teal` | 8 | Copperwort, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Violet dye `plants:dye_violet` | 8 | Blueberry, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| White dye `plants:dye_white` | 8 | Chalk, Waterskin with water, Branch, Clay, Fiber, Stone, Small carcass, Carcass, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Cord, Leather, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Wooden pickaxe, Bone needle, Flint knife, Stone axe |
| Yellow dye `plants:dye_yellow` | 8 | Evening primrose flowers, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Fireweed tea `plants:fireweed_tea` | 8 | Waterskin with water, Fireweed leaves, Clay, Branch, Fiber, Stone, Small carcass, Carcass, Flint, Driftwood | Dried fireweed, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Drying rack, Kiln, Potter's wheel, Workbench | Bone needle, Flint knife, Stone axe |
| Herbal blend `plants:herbal_blend` | 8 | Waterskin with water, Thyme sprigs, Mint sprigs, Fireweed leaves, Clay, Branch, Fiber, Stone, Small carcass, Carcass, Flint, Driftwood | Dried thyme, Dried mint, Dried fireweed, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Drying rack, Kiln, Potter's wheel, Workbench | Bone needle, Flint knife, Stone axe |
| Mint tea `plants:mint_tea` | 8 | Waterskin with water, Mint sprigs, Clay, Branch, Fiber, Stone, Small carcass, Carcass, Flint, Driftwood | Dried mint, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Drying rack, Kiln, Potter's wheel, Workbench | Bone needle, Flint knife, Stone axe |
| Mushroom stew `plants:mushroom_stew` | 8 | Mushroom, Turnip, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Nettle salve `plants:nettle_salve` | 8 | Nettle leaves, Carcass, Clay, Flint, Branch, Stone, Fiber, Driftwood | Fat, Clay pot, Raw pot, Cord, Planks | Kiln, Potter's wheel, Workbench | Flint knife, Stone axe |
| Primrose tea `plants:primrose_tea` | 8 | Evening primrose flowers, Clay, Stone, Branch, Driftwood, Fiber, Flint | Clay pot, Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Raspberry jam `plants:raspberry_jam` | 8 | Raspberry, Honeycomb, Clay, Stone, Log, Branch, Driftwood, Fiber, Flint | Honey, Clay pot, Raw pot, Planks, Cord | Kiln, Log hive, Potter's wheel, Workbench | Stone axe |
| Roasted acorns `plants:roasted_acorns` | 8 | Acorn, Clay, Stone, Branch, Driftwood, Fiber, Flint | Clay pot, Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Rose hip jam `plants:rosehip_jam` | 8 | Rose hip, Honeycomb, Clay, Stone, Log, Branch, Driftwood, Fiber, Flint | Honey, Clay pot, Raw pot, Planks, Cord | Kiln, Log hive, Potter's wheel, Workbench | Stone axe |
| Rosehip tea `plants:rosehip_tea` | 8 | Rose hip, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Rowan jam `plants:rowan_jam` | 8 | Rowan, Honeycomb, Clay, Stone, Log, Branch, Driftwood, Fiber, Flint | Honey, Clay pot, Raw pot, Planks, Cord | Kiln, Log hive, Potter's wheel, Workbench | Stone axe |
| Smoker `plants:smoker` | 8 | Fiber, Branch, Clay, Stone, Driftwood, Flint | Clay pot, Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Thyme tea `plants:thyme_tea` | 8 | Waterskin with water, Thyme sprigs, Clay, Branch, Fiber, Stone, Small carcass, Carcass, Flint, Driftwood | Dried thyme, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Drying rack, Kiln, Potter's wheel, Workbench | Bone needle, Flint knife, Stone axe |
| Vegetable stew `plants:vegetable_stew` | 8 | Turnip, Carrot, Peas, Waterskin with water, Clay, Fiber, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Boiled crayfish `tools:boiled_crayfish` | 8 | Crayfish, Waterskin with water, Branch, Clay, Fiber, Stone, Small carcass, Carcass, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Cord, Leather, Hide, Fat, Bone, Planks | Crayfish trap, Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Crayfish soup `tools:crayfish_soup` | 8 | Crayfish, Carrot, Waterskin with water, Branch, Clay, Fiber, Stone, Small carcass, Carcass, Flint, Driftwood | Clay pot, Waterskin, Raw pot, Cord, Leather, Hide, Fat, Bone, Planks | Crayfish trap, Kiln, Potter's wheel, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Mushroom lamp `tools:glow_lamp` | 8 | Glowing mushroom, Sand, Fiber, Branch, Log, Stone, Clay, Flint | Glass jar, Glass, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Stone axe |
| Vase of flowers `tools:table_vase` | 8 | Wild flowers, Fiber, Clay, Stone, Branch, Driftwood, Flint | Clay pot, Bouquet, Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Bronze ingot `materials:bronze_bar` | 9 | Copper ore, Tin ore, Log, Stone, Clay, Sand, Branch, Flint, Fiber, Driftwood | Copper ingot, Tin ingot, Charcoal, Crucible, Raw crucible, Brick, Cord, Planks | Forge, Kiln, Workbench, Potter's wheel | Wooden pickaxe, Copper pickaxe, Stone axe |
| Green roof tiles `materials:roof_green` | 9 | Clay, Nettle leaves, Waterskin with water, Stone, Branch, Fiber, Small carcass, Carcass, Flint, Driftwood | Roof tiles, Green dye, Clay pot, Waterskin, Raw pot, Leather, Cord, Hide, Fat, Bone, Planks | Kiln, Workbench, Potter's wheel, Drying rack | Bone needle, Flint knife, Stone axe |
| Healing balm `plants:healing_balm` | 9 | Moss, Nettle leaves, Thyme sprigs, Carcass, Clay, Branch, Stone, Flint, Fiber, Driftwood | Nettle salve, Dried thyme, Clay pot, Fat, Raw pot, Cord, Planks | Drying rack, Kiln, Potter's wheel, Workbench | Flint knife, Stone axe |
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
| Bloom `materials:iron_bloom` | 11 | Iron ore, Log, Clay, Stone, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Crucible, Cord, Raw crucible | Bloomery, Kiln, Workbench, Forge, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Platinum ingot `materials:platinum_bar` | 11 | Platinum ore, Log, Stone, Clay, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Crucible, Cord, Raw crucible | Forge, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Silver ingot `materials:silver_bar` | 11 | Silver ore, Log, Stone, Clay, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Crucible, Cord, Raw crucible | Forge, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Iron ingot `materials:iron_bar` | 12 | Iron ore, Log, Stone, Clay, Flint, Branch, Driftwood, Fiber, Copper ore, Tin ore, Sand | Bloom, Charcoal, Brick, Bronze ingot, Planks, Cord, Copper ingot, Tin ingot, Crucible, Raw crucible | Forge, Bloomery, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Steel ingot `materials:steel_bar` | 13 | Log, Clay, Stone, Iron ore, Sand, Flint, Branch, Fiber, Driftwood, Copper ore, Tin ore | Iron ingot, Charcoal, Crucible, Bloom, Raw crucible, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot | Bloomery, Forge, Kiln, Workbench, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Anvil `tools:anvil` | 13 | Log, Flint, Branch, Iron ore, Stone, Clay, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Bloom, Charcoal, Cord, Brick, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Workbench, Forge, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Dutch stove `tools:brick_stove` | 13 | Clay, Branch, Iron ore, Log, Stone, Fiber, Flint, Driftwood, Copper ore, Tin ore, Sand | Brick, Iron ingot, Bloom, Charcoal, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Workbench, Kiln, Forge, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Pearl ring `animals:pearl_ring` | 14 | Pearl mussel, Branch, Silver ore, Log, Stone, Clay, Flint, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Pearl, Silver ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Gold block `materials:gold_block` | 14 | Grains of gold, Log, Stone, Clay, Flint, Branch, Iron ore, Fiber, Driftwood, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Brick, Bloom, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Gold pan, Stone axe, Flint knife, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Platinum block `materials:platinum_block` | 14 | Platinum ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Platinum ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Silver block `materials:silver_block` | 14 | Silver ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Silver ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Wooden pickaxe, Copper pickaxe |
| Copper gold pan `tools:copper_gold_pan` | 14 | Copper ore, Log, Branch, Stone, Clay, Flint, Fiber, Iron ore, Driftwood, Tin ore, Sand | Copper ingot, Charcoal, Iron ingot, Cord, Brick, Bloom, Bronze ingot, Planks, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Wooden pickaxe, Stone axe, Bronze pickaxe, Copper pickaxe |
| Crystal pendant `tools:crystal_pendant` | 14 | Crystal, Silver ore, Fiber, Branch, Log, Stone, Clay, Flint, Driftwood, Iron ore, Copper ore, Tin ore, Sand | Silver ingot, Cord, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Wooden pickaxe, Bronze pickaxe, Stone axe, Copper pickaxe |
| Gold circlet `tools:gold_circlet` | 14 | Crystal, Grains of gold, Branch, Log, Stone, Clay, Fiber, Flint, Iron ore, Driftwood, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Cord, Iron ingot, Brick, Bloom, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Wooden pickaxe, Gold pan, Stone axe, Flint knife, Bronze pickaxe, Copper pickaxe |
| Gold goblet `tools:gold_goblet` | 14 | Grains of gold, Log, Stone, Clay, Flint, Branch, Iron ore, Fiber, Driftwood, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Brick, Bloom, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Gold pan, Stone axe, Flint knife, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Gold ring `tools:gold_ring` | 14 | Grains of gold, Log, Stone, Clay, Flint, Branch, Iron ore, Fiber, Driftwood, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Brick, Bloom, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Gold pan, Stone axe, Flint knife, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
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
| Iron skates `tools:iron_skates` | 14 | Small carcass, Log, Iron ore, Stone, Clay, Flint, Branch, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Hide, Bloom, Charcoal, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Crucible, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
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

- Materials: Rot, Copperwort, Wasp nest, Woad leaves, Bottle with a message, Glass bottle, Bottle of water, Traveller's note, Piece of a map, Fiber, Moss, Seashell, Feather, Ochre, Murex snail, Flint, Branch, Small carcass, Carcass, Driftwood, Weeds, Rustwort, Tinwort, Goldbloom, Silverweed, Hare fluff, Flax stems, Nettle leaves, Sundew leaves, Wild flowers, Evening primrose flowers, Thyme sprigs, Mint sprigs, Fireweed leaves, Bait, Pebbles, Hide, Bone, Fluffy yarn, Linen thread, Bouquet, Flour, Pearl, Turnip in brine, Carrot in brine.
- Food: Blueberry, Prickly pear fruit, Cranberry, Currant, Carrot, Mushroom, Glowing mushroom, Morels, Honey fungus, Porcini, Chanterelles, Fly agaric, Peas, Raspberry, Turnip, Apple, Banana, Cherries, Coconut, Rowan, Puffball, Seaweed, Pumpkin, Sunflower seeds, Clam, Pearl mussel, Rose hip, Roast mushrooms, Raw meat, Baked pumpkin, Roasted seeds, Baked shellfish, Apple juice, Roast meat, Salted meat.
- Healing: Bandage, Poultice.
- Clothes and bags: Woven hat, Wreath of wild flowers, Flower wreath.
- Construction: Stairs.
- Blocks: Peat, Salt, Snow, Land, Sand, Clay, Stone, Wattle.
- Furniture: Traveller's chest.
- Planting: Copperwort seeds, Cactus seeds, Cattail seeds, Clover seeds, Cranberry seeds, Fern spores, Herb seeds, Sedge seeds, Tall grass seeds, Meadow herb seeds, Yellow flower seeds, White flower seeds, Red flower seeds, Pink flower seeds, Orange flower seeds, Violet flower seeds, Blue flower seeds, Carrot seeds, Madder seeds, Mimosa seeds, Monstera seeds, Mushroom spores, Glowing mushroom spores, Morel spores, Honey fungus spores, Porcini spores, Chanterelle spores, Fly agaric spores, Reed seeds, Turnip seeds, Water lily seeds, Woad seeds, Moss spores, Acacia pod, Apple seeds, Birch catkin, Bird cherry, Ceiba pod, Cherry pit, Fan palm fruit, Fir cone, Larch cone, Linden nutlets, Mangrove propagule, Maple samara, Acorn, Sprouted coconut, Pine cone, Poplar fluff, Red maple samara, Rowan seeds, Cone, Willow catkin, Puffball spores, Pumpkin seeds, Rustwort seeds, Tinwort seeds, Goldbloom seeds, Silverweed seeds, Flax seeds, Nettle seeds, Sundew seeds, Seed, Evening primrose seeds, Thyme seeds, Mint seeds, Fireweed seeds.
- Decor: Cross, Stone cross, Headstone, Cairn, Amber.

### 1. Primitive tools `core:primitive`

Cord, campfire, workbench, stone and wooden tools, logs and planks, chest. Chains of up to 6 steps from the start.

- Tools: Fishing rod, Sling, **Insect net**, Stone hoe, Ice pick, Winter rod, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Flint spear, Wooden sword, Stone axe, Bone needle, Stone pickaxe, Stone scythe, Stone sword, **Gold pan**, Wooden bow, Wooden shovel, Watering can with water.
- Stations: **Campfire**, **Fish trap**, **Bird snare**, **Live trap**, **Workbench**, **Crayfish trap**, Weather vane, Smokehouse, Compost bin, Potter's wheel, Rain barrel, Hand quern, Log hive, Frame hive, Well.
- Materials: **Caught hare**, **Cord**, Ash, Chalk, **Cabbage white**, **Brimstone**, **Small tortoiseshell**, **Common blue**, **Purple emperor**, **Ladybird**, **Stag beetle**, **Rose chafer**, **Grasshopper**, **Dragonfly**, Crayfish, Arrow, Fat, Tooth, **Grains of gold**, **Raft**, Madder root, Watering can, Vinegar, Bee colony, Bucket, Bucket of water, Compost, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Beeswax.
- Food: Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Perch, Roast fish, Salted fish, Cider, Sour turnip, Sour carrot, Honeycomb, Smoked meat, Smoked fish, Pickled mushrooms, Honey.
- Light: **Torch**, Tallow candle, Pumpkin lantern, Empty pumpkin lantern.
- Clothes and bags: Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Woven pouch, Braided bracelet, Feather ornament, Shell beads, Bone amulet, Amber pendant, Pearl necklace, Tooth necklace.
- Construction: **Fence**, **Wicket**, **Gate**, **Ladder**, **Boundary post**, Door, Door 2×2, Door 2×3, Gate 3×3, Hatch, Hatch 2×2.
- Blocks: Crystal, Ice, Log, Cut stone, Slate, Planks, Log wall, Setts, Deck boards.
- Furniture: Grass bedding, Stone bench, Stone table, Straw dummy, Big chest, Cellar bin, Chest, Figurine shelf, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Straw target, Fermenting barrel.
- Planting: Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Banana plant, Rose hip bush.
- Music: **Pipe**, **Drum**, **Gusli**.
- Decor: Ammonite, Fossil bone, Leaf imprint, Geode, Spruce wreath, Spruce garland, Door wreath, Wind chime, Hide rug, Hide on the wall, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, **Trophy board**, **Insect case**, **Insect frame**, Wall shelf, Sign, Signpost, Wall board, Framed flower.

### 2. Wood, bone and leather `core:bone_leather`

Butchering, drying rack, leather from hide and fat, bone needle and glue, candle, bows and sling, cloth. Chains of up to 8 steps from the start.

- Tools: Leather sling.
- Stations: **Drying rack**, **Loom**, **Rain catcher**, Dye vat.
- Materials: **Leather**, **Paper**, Dried thyme, Dried mint, Dried fireweed, **Waterskin**, **Waterskin with water**, **Waterskin with sea water**, **Cloth**, **Blank book**, **Book**, **Kite**, Mead wort.
- Food: Jerky, Dried seaweed, Dried berries, Dried mushrooms, Pastila, Mead.
- Healing: Puffball powder.
- Light: Floating lantern, **Wax candle**.
- Clothes and bags: **Bone skates**, **Snowshoes**, **Fur hat**, **Poncho**, **Fur coat**, **Leather trousers**, **Fur boots**, **Leather hat**, **Leather vest**, **Leather apron**, **Sandals**, **Moccasins**, **High boots**, Leather bag, **Bandana**, **Hood**, **Linen shirt**, **Kilt**, **Linen trousers**, Canvas backpack.
- Furniture: **Hide tent**, **Fur sleeping bag**, Bed, Stone bed, **Canvas tent**.
- Decor: **Wall flag**, **Team banner**, **Great banner**, Pumpkin scarecrow, Rug, Rug, **Small canvas**, **Wide canvas**, **Tall canvas**, **Large canvas**, **Tiny canvas**, **Strip canvas**, **Narrow canvas**, Scarecrow, **Little rug**, **Little rug**, **Wide rug**, **Wide rug**, **Large rug**, **Large rug**, **Runner rug**, **Runner rug**.

### 3. Pottery and early metalworking `core:bronze`

Kiln, brick, charcoal, forge, copper and copper tools. Chains of up to 10 steps from the start.

- Tools: Copper hoe, Ice auger, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Composite bow.
- Stations: **Kiln**, Fireplace, **Forge**, **Bellows**, Greenhouse.
- Materials: **Copper ore**, Charcoal, Copper ingot, Glass, Gold ingot, Kvass wort, Tin ore, Glass jar, Clay pot, Crucible, Tin ingot, Bone glue, Tar, Primrose tea, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Smoker, **Rowing boat**.
- Food: Flatbread, Kvass, Honey gingerbread, Roasted acorns, Clam chowder, Meat stew, Fish soup, Beer, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Vegetable stew, Mushroom stew, Boiled crayfish, Crayfish soup.
- Healing: Nettle salve, Fireweed tea, Herbal blend, Rosehip tea, Healing balm.
- Light: Fireflies in a jar, Oil lamp, Empty oil lamp, Mushroom lamp, Lantern, Empty lantern, Tar torch.
- Clothes and bags: Copper ring, **Tarred cloak**.
- Construction: Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2.
- Blocks: Brick, Roof tiles, Green roof tiles.
- Decor: Snowman, Bread in a bowl, Sundial, Jug, Mugs, Vase of flowers, Wilted flowers.

### 4. Bronze `core:alloy`

Tin, crucible, bronze alloy and bronze tools that can mine iron ore. Chains of up to 13 steps from the start.

- Tools: Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword.
- Stations: **Bell**.
- Materials: **Bronze ingot**, Iron ore, Gold ore, Platinum ore, Silver ore, Platinum ingot, Silver ingot.

### 5. Iron `core:iron`

Iron ore, bloomery and bloom, iron ingots, anvil and iron tools. Chains of up to 14 steps from the start.

- Tools: **Copper gold pan**, Iron hoe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword.
- Stations: **Bloomery**, **Anvil**, Dutch stove.
- Materials: **Bloom**, **Iron ingot**.
- Clothes and bags: Gold ring, Silver ring, Gold circlet, Crystal pendant, **Iron skates**, Pearl ring.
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
    b12["Bird snare"]
    b13["Torch"]
    b14["Live trap"]
    b15["Caught hare"]
    b16["Weather vane"]
    b17["Workbench"]
    b18["Trophy board"]
    b19["Insect net"]
    b20["Cabbage white"]
    b21["Brimstone"]
    b22["Small tortoiseshell"]
    b23["Common blue"]
    b24["Purple emperor"]
    b25["Ladybird"]
    b26["Stag beetle"]
    b27["Rose chafer"]
    b28["Grasshopper"]
    b29["Dragonfly"]
    b30["Insect case"]
    b31["Insect frame"]
    b36["Wooden bow"]
    b43["Smokehouse"]
    b46["Compost bin"]
    b57["Gold pan"]
    b59["Grains of gold"]
    b71["Stone hoe"]
    b74["Ice pick"]
    b76["Winter rod"]
    b77["Pipe"]
    b78["Drum"]
    b79["Gusli"]
    b93["Potter's wheel"]
    b96["Stone axe"]
    b102["Raft"]
    b105["Flint knife"]
    b110["Bone needle"]
    b116["Stone pickaxe"]
    b117["Wooden pickaxe"]
    b122["Rain barrel"]
    b125["Stone scythe"]
    b126["Wooden scythe"]
    b131["Wooden shovel"]
    b136["Stone sickle"]
    b142["Flint spear"]
    b146["Wooden sword"]
    b147["Stone sword"]
    b152["Hand quern"]
    b156["Straw target"]
    b157["Straw dummy"]
    b158["Watering can with water"]
    b164["Crayfish trap"]
    b165["Well"]
    b166["Wind chime"]
  end
  subgraph e2["2. Wood, bone and leather"]
    b1["Cloth"]
    b32["Wall flag"]
    b33["Team banner"]
    b34["Great banner"]
    b37["Bandana"]
    b38["Hood"]
    b39["Linen shirt"]
    b40["Kilt"]
    b41["Linen trousers"]
    b42["Drying rack"]
    b44["Leather"]
    b45["Paper"]
    b47["Fur sleeping bag"]
    b48["Blank book"]
    b49["Book"]
    b50["Pumpkin scarecrow"]
    b61["Fur hat"]
    b62["Fur coat"]
    b63["Leather trousers"]
    b64["Fur boots"]
    b65["Leather hat"]
    b66["Leather vest"]
    b67["Leather apron"]
    b68["Sandals"]
    b69["Moccasins"]
    b70["High boots"]
    b81["Kite"]
    b82["Leather sling"]
    b83["Loom"]
    b84["Poncho"]
    b86["Small canvas"]
    b87["Wide canvas"]
    b88["Tall canvas"]
    b89["Large canvas"]
    b90["Tiny canvas"]
    b91["Strip canvas"]
    b92["Narrow canvas"]
    b123["Rain catcher"]
    b124["Scarecrow"]
    b139["Bone skates"]
    b141["Snowshoes"]
    b154["Hide tent"]
    b155["Canvas tent"]
    b159["Waterskin"]
    b160["Waterskin with water"]
    b161["Waterskin with sea water"]
    b162["Dye vat"]
    b163["Wax candle"]
    b167["Little rug"]
    b168["Little rug"]
    b169["Wide rug"]
    b170["Wide rug"]
    b171["Large rug"]
    b172["Large rug"]
    b173["Runner rug"]
    b174["Runner rug"]
  end
  subgraph e3["3. Pottery and early metalworking"]
    b2["Copper ore"]
    b51["Fireplace"]
    b52["Forge"]
    b56["Bellows"]
    b60["Greenhouse"]
    b72["Copper hoe"]
    b75["Ice auger"]
    b80["Kiln"]
    b97["Copper axe"]
    b103["Rowing boat"]
    b104["Composite bow"]
    b106["Copper knife"]
    b111["Copper needle"]
    b118["Copper pickaxe"]
    b127["Copper scythe"]
    b132["Copper shovel"]
    b137["Copper sickle"]
    b145["Sundial"]
    b148["Copper sword"]
    b153["Tarred cloak"]
  end
  subgraph e4["4. Bronze"]
    b94["Bronze ingot"]
    b98["Bronze axe"]
    b101["Bell"]
    b107["Bronze knife"]
    b112["Bronze needle"]
    b119["Bronze pickaxe"]
    b128["Bronze scythe"]
    b133["Bronze shovel"]
    b143["Bronze spear"]
    b149["Bronze sword"]
  end
  subgraph e5["5. Iron"]
    b35["Bloomery"]
    b53["Bloom"]
    b54["Iron ingot"]
    b55["Anvil"]
    b58["Copper gold pan"]
    b73["Iron hoe"]
    b85["Dutch stove"]
    b99["Iron axe"]
    b108["Iron knife"]
    b113["Iron needle"]
    b120["Iron pickaxe"]
    b129["Iron scythe"]
    b134["Iron shovel"]
    b138["Iron sickle"]
    b140["Iron skates"]
    b144["Iron spear"]
    b150["Iron sword"]
  end
  subgraph e6["6. Steel"]
    b95["Steel ingot"]
    b100["Steel axe"]
    b109["Steel knife"]
    b114["Steel needle"]
    b115["Compass"]
    b121["Steel pickaxe"]
    b130["Steel scythe"]
    b135["Steel shovel"]
    b151["Steel sword"]
  end
  b83 --> b1
  b116 --> b2
  b96 --> b4
  b3 --> b5
  b3 --> b6
  b3 --> b7
  b3 --> b8
  b3 --> b9
  b3 --> b10
  b3 --> b11
  b3 --> b12
  b3 --> b14
  b96 --> b16
  b3 --> b17
  b96 --> b18
  b3 --> b19
  b19 --> b20
  b19 --> b21
  b19 --> b22
  b19 --> b23
  b19 --> b24
  b19 --> b25
  b19 --> b26
  b19 --> b27
  b19 --> b28
  b19 --> b29
  b96 --> b30
  b96 --> b31
  b1 --> b32
  b1 --> b33
  b1 --> b34
  b80 --> b35
  b96 --> b36
  b1 --> b37
  b110 --> b37
  b1 --> b38
  b110 --> b38
  b1 --> b39
  b110 --> b39
  b1 --> b40
  b110 --> b40
  b1 --> b41
  b110 --> b41
  b17 --> b42
  b96 --> b43
  b42 --> b44
  b105 --> b44
  b42 --> b45
  b96 --> b46
  b110 --> b47
  b1 --> b48
  b44 --> b48
  b45 --> b48
  b48 --> b49
  b1 --> b50
  b80 --> b51
  b80 --> b52
  b35 --> b53
  b119 --> b53
  b53 --> b54
  b54 --> b55
  b44 --> b56
  b96 --> b56
  b96 --> b57
  b105 --> b57
  b55 --> b58
  b57 --> b59
  b52 --> b60
  b96 --> b60
  b17 --> b61
  b110 --> b61
  b44 --> b62
  b110 --> b62
  b44 --> b63
  b110 --> b63
  b44 --> b64
  b110 --> b64
  b44 --> b65
  b110 --> b65
  b44 --> b66
  b110 --> b66
  b44 --> b67
  b110 --> b67
  b44 --> b68
  b110 --> b68
  b44 --> b69
  b110 --> b69
  b44 --> b70
  b110 --> b70
  b3 --> b71
  b2 --> b72
  b52 --> b72
  b96 --> b72
  b55 --> b73
  b3 --> b74
  b2 --> b75
  b52 --> b75
  b96 --> b75
  b3 --> b76
  b105 --> b77
  b96 --> b78
  b96 --> b79
  b17 --> b80
  b1 --> b81
  b44 --> b82
  b110 --> b82
  b96 --> b83
  b17 --> b84
  b110 --> b84
  b54 --> b85
  b1 --> b86
  b1 --> b87
  b1 --> b88
  b1 --> b89
  b1 --> b90
  b1 --> b91
  b1 --> b92
  b96 --> b93
  b93 --> b94
  b118 --> b94
  b54 --> b95
  b17 --> b96
  b2 --> b97
  b52 --> b97
  b96 --> b97
  b94 --> b98
  b55 --> b99
  b55 --> b100
  b95 --> b100
  b94 --> b101
  b96 --> b102
  b80 --> b103
  b93 --> b103
  b36 --> b104
  b44 --> b104
  b80 --> b104
  b93 --> b104
  b3 --> b105
  b2 --> b106
  b52 --> b106
  b96 --> b106
  b94 --> b107
  b55 --> b108
  b55 --> b109
  b95 --> b109
  b105 --> b110
  b2 --> b111
  b52 --> b111
  b96 --> b111
  b94 --> b112
  b55 --> b113
  b55 --> b114
  b95 --> b114
  b113 --> b115
  b17 --> b116
  b3 --> b117
  b2 --> b118
  b52 --> b118
  b96 --> b118
  b94 --> b119
  b55 --> b120
  b55 --> b121
  b95 --> b121
  b96 --> b122
  b44 --> b123
  b1 --> b124
  b17 --> b125
  b3 --> b126
  b2 --> b127
  b52 --> b127
  b96 --> b127
  b94 --> b128
  b55 --> b129
  b55 --> b130
  b95 --> b130
  b96 --> b131
  b2 --> b132
  b52 --> b132
  b96 --> b132
  b94 --> b133
  b55 --> b134
  b55 --> b135
  b95 --> b135
  b3 --> b136
  b2 --> b137
  b52 --> b137
  b96 --> b137
  b55 --> b138
  b3 --> b139
  b55 --> b140
  b3 --> b141
  b3 --> b142
  b94 --> b143
  b55 --> b144
  b2 --> b145
  b52 --> b145
  b96 --> b145
  b117 --> b145
  b3 --> b146
  b17 --> b147
  b2 --> b148
  b52 --> b148
  b96 --> b148
  b94 --> b149
  b55 --> b150
  b55 --> b151
  b95 --> b151
  b96 --> b152
  b117 --> b152
  b1 --> b153
  b80 --> b153
  b93 --> b153
  b110 --> b153
  b3 --> b154
  b1 --> b155
  b110 --> b155
  b96 --> b156
  b96 --> b157
  b96 --> b158
  b44 --> b159
  b110 --> b159
  b159 --> b160
  b159 --> b161
  b96 --> b162
  b160 --> b162
  b96 --> b163
  b3 --> b164
  b96 --> b165
  b3 --> b166
  b1 --> b167
  b167 --> b168
  b1 --> b169
  b169 --> b170
  b1 --> b171
  b171 --> b172
  b1 --> b173
  b173 --> b174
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
  n3(["Honey fungus"])
  n3 --> n0
  n2 -.-> n0
  n4(["Porcini"])
  n4 --> n0
  n2 -.-> n0
  n5(["Chanterelles"])
  n5 --> n0
  n2 -.-> n0
  n6["Cord"]
  n7["Fiber"]
  n7 --> n6
  n8["Bandage"]
  n9(["Moss"])
  n9 --> n8
  n7 --> n8
  n10["Poultice"]
  n9 --> n10
  n8 --> n10
  n2 -.-> n10
  n11(["Branch"])
  n11 --> n2
  n7 --> n2
  n12["Log wall"]
  n13(["Log"])
  n13 --> n12
  n14{{"axe (any)"}}
  n14 -.-> n12
  n15["Wattle"]
  n11 --> n15
  n16[["Snowman"]]
  n17(["Snow"])
  n17 --> n16
  n11 --> n16
  n18["Charcoal"]
  n18 --> n16
  n19(["Carrot"])
  n19 --> n16
  n20[["Spruce wreath"]]
  n11 --> n20
  n21(["Cone"])
  n21 --> n20
  n22(["Rowan"])
  n22 --> n20
  n6 --> n20
  n23[["Spruce garland"]]
  n11 --> n23
  n21 --> n23
  n22 --> n23
  n6 --> n23
  n24[["Boundary post"]]
  n13 --> n24
  n11 --> n24
  n6 --> n24
  n25[["Fence"]]
  n11 --> n25
  n6 --> n25
  n26[["Wicket"]]
  n11 --> n26
  n6 --> n26
  n27[["Gate"]]
  n11 --> n27
  n6 --> n27
  n28["Woven hat"]
  n7 --> n28
  n29["Straw hat"]
  n7 --> n29
  n6 --> n29
  n30["Grass cape"]
  n7 --> n30
  n6 --> n30
  n31["Leg wraps"]
  n7 --> n31
  n6 --> n31
  n32["Bast shoes"]
  n7 --> n32
  n6 --> n32
  n33["Fiber tunic"]
  n7 --> n33
  n6 --> n33
  n34[["Fish trap"]]
  n11 --> n34
  n6 --> n34
  n35["Fishing rod"]
  n11 --> n35
  n6 --> n35
  n36(["Flint"])
  n36 --> n35
  n37["Bait"]
  n38(["Land"])
  n38 --> n37
  n39[["Ladder"]]
  n11 --> n39
  n6 --> n39
  n40["Sling"]
  n6 --> n40
  n7 --> n40
  n41["Pebbles"]
  n42(["Stone"])
  n42 --> n41
  n43[["Bird snare"]]
  n11 --> n43
  n6 --> n43
  n44["Torch"]
  n11 --> n44
  n7 --> n44
  n45[["Live trap"]]
  n11 --> n45
  n6 --> n45
  n46[["Weather vane"]]
  n13 --> n46
  n47["Planks"]
  n47 --> n46
  n6 --> n46
  n48["Woven pouch"]
  n7 --> n48
  n6 --> n48
  n49[["Workbench"]]
  n11 --> n49
  n6 --> n49
  n50["Roast fish"]
  n51(["Roach"])
  n51 --> n50
  n11 --> n50
  n2 -.-> n50
  n52(["Pike"])
  n52 --> n50
  n11 --> n50
  n2 -.-> n50
  n53(["Salmon"])
  n53 --> n50
  n11 --> n50
  n2 -.-> n50
  n54(["Cod"])
  n54 --> n50
  n11 --> n50
  n2 -.-> n50
  n55(["Parrotfish"])
  n55 --> n50
  n11 --> n50
  n2 -.-> n50
  n56(["Catfish"])
  n56 --> n50
  n11 --> n50
  n2 -.-> n50
  n57(["Burbot"])
  n57 --> n50
  n11 --> n50
  n2 -.-> n50
  n58(["Tench"])
  n58 --> n50
  n11 --> n50
  n2 -.-> n50
  n59(["Perch"])
  n59 --> n50
  n11 --> n50
  n2 -.-> n50
  n60[["Trophy board"]]
  n47 --> n60
  n6 --> n60
  n49 -.-> n60
  n61["Insect net"]
  n11 --> n61
  n6 --> n61
  n62[["Insect frame"]]
  n47 --> n62
  n49 -.-> n62
  n63[["Insect case"]]
  n47 --> n63
  n6 --> n63
  n49 -.-> n63
  n64["Cut stone"]
  n42 --> n64
  n49 -.-> n64
  n65{{"pickaxe (any)"}}
  n65 -.-> n64
  n66["Setts"]
  n64 --> n66
  n49 -.-> n66
  n65 -.-> n66
  n67[["Wall flag"]]
  n68["Cloth"]
  n68 --> n67
  n47 --> n67
  n6 --> n67
  n49 -.-> n67
  n69[["Team banner"]]
  n13 --> n69
  n68 --> n69
  n6 --> n69
  n49 -.-> n69
  n70[["Great banner"]]
  n13 --> n70
  n68 --> n70
  n6 --> n70
  n49 -.-> n70
  n71[["Big chest"]]
  n47 --> n71
  n6 --> n71
  n49 -.-> n71
  n72[["Bloomery"]]
  n73(["Clay"])
  n73 --> n72
  n42 --> n72
  n74["Brick"]
  n74 --> n72
  n49 -.-> n72
  n75["Wooden bow"]
  n47 --> n75
  n6 --> n75
  n49 -.-> n75
  n76["Arrow"]
  n11 --> n76
  n36 --> n76
  n7 --> n76
  n49 -.-> n76
  n77[["Cellar bin"]]
  n47 --> n77
  n73 --> n77
  n49 -.-> n77
  n78[["Chest"]]
  n47 --> n78
  n49 -.-> n78
  n79["Bandana"]
  n68 --> n79
  n49 -.-> n79
  n80{{"bone needle (any)"}}
  n80 -.-> n79
  n81["Hood"]
  n68 --> n81
  n6 --> n81
  n49 -.-> n81
  n80 -.-> n81
  n82["Linen shirt"]
  n68 --> n82
  n6 --> n82
  n49 -.-> n82
  n80 -.-> n82
  n83["Kilt"]
  n68 --> n83
  n6 --> n83
  n49 -.-> n83
  n80 -.-> n83
  n84["Linen trousers"]
  n68 --> n84
  n6 --> n84
  n49 -.-> n84
  n80 -.-> n84
  n85[["Door"]]
  n47 --> n85
  n49 -.-> n85
  n86[["Door 2×2"]]
  n47 --> n86
  n49 -.-> n86
  n87[["Door 2×3"]]
  n47 --> n87
  n49 -.-> n87
  n88[["Gate 3×3"]]
  n47 --> n88
  n49 -.-> n88
  n89[["Drying rack"]]
  n11 --> n89
  n6 --> n89
  n49 -.-> n89
  n90["Raw meat"]
  n91(["Small carcass"])
  n91 --> n90
  n92["Bone"]
  n91 --> n92
  n93["Hide"]
  n91 --> n93
  n94(["Carcass"])
  n94 --> n90
  n94 --> n93
  n94 --> n92
  n95["Fat"]
  n94 --> n95
  n96["Tooth"]
  n94 --> n96
  n97{{"knife (any)"}}
  n97 -.-> n90
  n98["Roast meat"]
  n90 --> n98
  n11 --> n98
  n2 -.-> n98
  n99["Jerky"]
  n90 --> n99
  n89 -.-> n99
  n100["Salted meat"]
  n90 --> n100
  n101["Salt"]
  n101 --> n100
  n102["Salted fish"]
  n51 --> n102
  n101 --> n102
  n52 --> n102
  n101 --> n102
  n53 --> n102
  n101 --> n102
  n54 --> n102
  n101 --> n102
  n55 --> n102
  n101 --> n102
  n56 --> n102
  n101 --> n102
  n57 --> n102
  n101 --> n102
  n58 --> n102
  n101 --> n102
  n59 --> n102
  n101 --> n102
  n103[["Smokehouse"]]
  n42 --> n103
  n73 --> n103
  n47 --> n103
  n6 --> n103
  n49 -.-> n103
  n104["Smoked meat"]
  n90 --> n104
  n103 -.-> n104
  n105["Smoked fish"]
  n51 --> n105
  n103 -.-> n105
  n52 --> n105
  n103 -.-> n105
  n53 --> n105
  n103 -.-> n105
  n54 --> n105
  n103 -.-> n105
  n55 --> n105
  n103 -.-> n105
  n56 --> n105
  n103 -.-> n105
  n57 --> n105
  n103 -.-> n105
  n58 --> n105
  n103 -.-> n105
  n59 --> n105
  n103 -.-> n105
  n106["Leather"]
  n93 --> n106
  n95 --> n106
  n89 -.-> n106
  n107["Paper"]
  n7 --> n107
  n89 -.-> n107
  n108["Puffball powder"]
  n109(["Puffball"])
  n109 --> n108
  n89 -.-> n108
  n110(["Driftwood"])
  n110 --> n47
  n49 -.-> n47
  n14 -.-> n47
  n111["Dried seaweed"]
  n112(["Seaweed"])
  n112 --> n111
  n89 -.-> n111
  n113[["Compost bin"]]
  n47 --> n113
  n11 --> n113
  n6 --> n113
  n49 -.-> n113
  n114["Compost"]
  n115(["Rot"])
  n115 --> n114
  n113 -.-> n114
  n112 --> n114
  n113 -.-> n114
  n7 --> n114
  n113 -.-> n114
  n116(["Weeds"])
  n116 --> n114
  n113 -.-> n114
  n116 --> n7
  n117[["Grass bedding"]]
  n7 --> n117
  n6 --> n117
  n118[["Fur sleeping bag"]]
  n93 --> n118
  n6 --> n118
  n80 -.-> n118
  n119["Blank book"]
  n107 --> n119
  n106 --> n119
  n68 --> n119
  n49 -.-> n119
  n120["Tallow candle"]
  n95 --> n120
  n7 --> n120
  n121["Baked pumpkin"]
  n122(["Pumpkin"])
  n122 --> n121
  n2 -.-> n121
  n123["Pumpkin lantern"]
  n122 --> n123
  n120 --> n123
  n97 -.-> n123
  n124[["Pumpkin scarecrow"]]
  n47 --> n124
  n7 --> n124
  n68 --> n124
  n122 --> n124
  n49 -.-> n124
  n125["Canvas backpack"]
  n68 --> n125
  n106 --> n125
  n6 --> n125
  n80 -.-> n125
  n126["Carved hare"]
  n13 --> n126
  n97 -.-> n126
  n127["Carved duck"]
  n13 --> n127
  n97 -.-> n127
  n128["Carved horse"]
  n13 --> n128
  n97 -.-> n128
  n129["Carved figure"]
  n13 --> n129
  n97 -.-> n129
  n130["Carved fox"]
  n13 --> n130
  n97 -.-> n130
  n131["Carved deer"]
  n13 --> n131
  n97 -.-> n131
  n132["Carved bear"]
  n13 --> n132
  n97 -.-> n132
  n133[["Figurine shelf"]]
  n47 --> n133
  n49 -.-> n133
  n134[["Fireplace"]]
  n74 --> n134
  n42 --> n134
  n73 --> n134
  n49 -.-> n134
  n135["Floating lantern"]
  n68 --> n135
  n11 --> n135
  n120 --> n135
  n136[["Forge"]]
  n74 --> n136
  n42 --> n136
  n73 --> n136
  n49 -.-> n136
  n137["Copper ingot"]
  n138(["Copper ore"])
  n138 --> n137
  n18 --> n137
  n136 -.-> n137
  n139["Glass"]
  n140(["Sand"])
  n140 --> n139
  n18 --> n139
  n136 -.-> n139
  n141["Bloom"]
  n142(["Iron ore"])
  n142 --> n141
  n18 --> n141
  n72 -.-> n141
  n143["Iron ingot"]
  n141 --> n143
  n18 --> n143
  n136 -.-> n143
  n144["Tin ingot"]
  n145(["Tin ore"])
  n145 --> n144
  n18 --> n144
  n136 -.-> n144
  n146[["Anvil"]]
  n143 --> n146
  n13 --> n146
  n49 -.-> n146
  n147["Gold ingot"]
  n148(["Gold ore"])
  n148 --> n147
  n18 --> n147
  n136 -.-> n147
  n149["Gold block"]
  n147 --> n149
  n146 -.-> n149
  n150["Platinum ingot"]
  n151(["Platinum ore"])
  n151 --> n150
  n18 --> n150
  n136 -.-> n150
  n152["Platinum block"]
  n150 --> n152
  n146 -.-> n152
  n153["Silver ingot"]
  n154(["Silver ore"])
  n154 --> n153
  n18 --> n153
  n136 -.-> n153
  n155["Silver block"]
  n153 --> n155
  n146 -.-> n155
  n156[["Bellows"]]
  n106 --> n156
  n47 --> n156
  n6 --> n156
  n49 -.-> n156
  n157["Glass jar"]
  n139 --> n157
  n6 --> n157
  n49 -.-> n157
  n158["Mushroom lamp"]
  n157 --> n158
  n159(["Glowing mushroom"])
  n159 --> n158
  n160["Gold pan"]
  n13 --> n160
  n97 -.-> n160
  n47 --> n160
  n49 -.-> n160
  n161["Copper gold pan"]
  n137 --> n161
  n146 -.-> n161
  n162(["Grains of gold"])
  n162 --> n147
  n18 --> n147
  n136 -.-> n147
  n163[["Greenhouse"]]
  n139 --> n163
  n47 --> n163
  n6 --> n163
  n49 -.-> n163
  n164[["Hatch"]]
  n47 --> n164
  n49 -.-> n164
  n165[["Hatch 2×2"]]
  n47 --> n165
  n49 -.-> n165
  n166["Fur hat"]
  n93 --> n166
  n6 --> n166
  n49 -.-> n166
  n80 -.-> n166
  n167["Fur coat"]
  n93 --> n167
  n106 --> n167
  n6 --> n167
  n49 -.-> n167
  n80 -.-> n167
  n168["Leather trousers"]
  n106 --> n168
  n6 --> n168
  n49 -.-> n168
  n80 -.-> n168
  n169["Fur boots"]
  n93 --> n169
  n106 --> n169
  n6 --> n169
  n49 -.-> n169
  n80 -.-> n169
  n170["Leather hat"]
  n106 --> n170
  n6 --> n170
  n49 -.-> n170
  n80 -.-> n170
  n171["Leather vest"]
  n106 --> n171
  n6 --> n171
  n49 -.-> n171
  n80 -.-> n171
  n172["Leather apron"]
  n106 --> n172
  n6 --> n172
  n49 -.-> n172
  n80 -.-> n172
  n173["Sandals"]
  n106 --> n173
  n6 --> n173
  n49 -.-> n173
  n80 -.-> n173
  n174["Moccasins"]
  n106 --> n174
  n6 --> n174
  n49 -.-> n174
  n80 -.-> n174
  n175["High boots"]
  n106 --> n175
  n6 --> n175
  n49 -.-> n175
  n80 -.-> n175
  n176["Stone hoe"]
  n36 --> n176
  n11 --> n176
  n6 --> n176
  n177["Copper hoe"]
  n137 --> n177
  n47 --> n177
  n49 -.-> n177
  n178["Iron hoe"]
  n143 --> n178
  n47 --> n178
  n146 -.-> n178
  n179["Ice pick"]
  n11 --> n179
  n42 --> n179
  n6 --> n179
  n180["Ice auger"]
  n137 --> n180
  n47 --> n180
  n49 -.-> n180
  n181["Winter rod"]
  n11 --> n181
  n6 --> n181
  n36 --> n181
  n182["Pipe"]
  n11 --> n182
  n97 -.-> n182
  n183["Drum"]
  n47 --> n183
  n93 --> n183
  n6 --> n183
  n49 -.-> n183
  n184["Gusli"]
  n47 --> n184
  n6 --> n184
  n49 -.-> n184
  n185["Shell beads"]
  n186(["Seashell"])
  n186 --> n185
  n6 --> n185
  n97 -.-> n185
  n187["Tooth necklace"]
  n96 --> n187
  n6 --> n187
  n97 -.-> n187
  n188["Bone amulet"]
  n92 --> n188
  n6 --> n188
  n97 -.-> n188
  n189["Braided bracelet"]
  n6 --> n189
  n190["Copper ring"]
  n137 --> n190
  n49 -.-> n190
  n191["Feather ornament"]
  n192(["Feather"])
  n192 --> n191
  n6 --> n191
  n193[["Kiln"]]
  n42 --> n193
  n73 --> n193
  n49 -.-> n193
  n73 --> n74
  n193 -.-> n74
  n13 --> n18
  n193 -.-> n18
  n194["Kite"]
  n11 --> n194
  n68 --> n194
  n6 --> n194
  n49 -.-> n194
  n195["Leather bag"]
  n106 --> n195
  n6 --> n195
  n80 -.-> n195
  n196["Leather sling"]
  n106 --> n196
  n6 --> n196
  n80 -.-> n196
  n197[["Loom"]]
  n47 --> n197
  n11 --> n197
  n6 --> n197
  n49 -.-> n197
  n6 --> n68
  n197 -.-> n68
  n198["Fluffy yarn"]
  n199(["Hare fluff"])
  n199 --> n198
  n198 --> n68
  n197 -.-> n68
  n200["Poncho"]
  n198 --> n200
  n49 -.-> n200
  n80 -.-> n200
  n201["Linen thread"]
  n202(["Flax stems"])
  n202 --> n201
  n201 --> n68
  n197 -.-> n68
  n203[["Table"]]
  n47 --> n203
  n49 -.-> n203
  n204[["Stool"]]
  n47 --> n204
  n49 -.-> n204
  n205[["Bed"]]
  n47 --> n205
  n68 --> n205
  n49 -.-> n205
  n206[["Cupboard"]]
  n47 --> n206
  n49 -.-> n206
  n207[["Wide cupboard"]]
  n47 --> n207
  n49 -.-> n207
  n208[["Barrel"]]
  n47 --> n208
  n6 --> n208
  n49 -.-> n208
  n209[["Rug"]]
  n68 --> n209
  n197 -.-> n209
  n210[["Chair"]]
  n47 --> n210
  n49 -.-> n210
  n211[["Bench"]]
  n47 --> n211
  n49 -.-> n211
  n212[["Hide rug"]]
  n93 --> n212
  n49 -.-> n212
  n213[["Hide on the wall"]]
  n93 --> n213
  n11 --> n213
  n6 --> n213
  n49 -.-> n213
  n214[["Brine tub"]]
  n47 --> n214
  n6 --> n214
  n42 --> n214
  n49 -.-> n214
  n215[["Stone bench"]]
  n64 --> n215
  n49 -.-> n215
  n216[["Stone table"]]
  n64 --> n216
  n49 -.-> n216
  n217[["Stone bed"]]
  n64 --> n217
  n68 --> n217
  n49 -.-> n217
  n218[["Iron chair"]]
  n143 --> n218
  n68 --> n218
  n146 -.-> n218
  n219[["Iron bed"]]
  n143 --> n219
  n68 --> n219
  n146 -.-> n219
  n220[["Safe"]]
  n143 --> n220
  n146 -.-> n220
  n221[["Dutch stove"]]
  n74 --> n221
  n143 --> n221
  n73 --> n221
  n49 -.-> n221
  n222["Door wreath"]
  n11 --> n222
  n6 --> n222
  n223[["Bookcase"]]
  n47 --> n223
  n49 -.-> n223
  n224[["Wide bookcase"]]
  n47 --> n224
  n49 -.-> n224
  n225[["Wall shelf"]]
  n47 --> n225
  n6 --> n225
  n49 -.-> n225
  n226[["Small canvas"]]
  n68 --> n226
  n47 --> n226
  n49 -.-> n226
  n227[["Wide canvas"]]
  n68 --> n227
  n47 --> n227
  n49 -.-> n227
  n228[["Tall canvas"]]
  n68 --> n228
  n47 --> n228
  n49 -.-> n228
  n229[["Large canvas"]]
  n68 --> n229
  n47 --> n229
  n49 -.-> n229
  n230[["Tiny canvas"]]
  n68 --> n230
  n47 --> n230
  n49 -.-> n230
  n231[["Strip canvas"]]
  n68 --> n231
  n47 --> n231
  n49 -.-> n231
  n232[["Narrow canvas"]]
  n68 --> n232
  n47 --> n232
  n49 -.-> n232
  n233[["Potter's wheel"]]
  n47 --> n233
  n42 --> n233
  n11 --> n233
  n49 -.-> n233
  n234["Raw pot"]
  n73 --> n234
  n233 -.-> n234
  n235["Clay pot"]
  n234 --> n235
  n193 -.-> n235
  n236["Bone glue"]
  n92 --> n236
  n11 --> n236
  n2 -.-> n236
  n235 -.-> n236
  n237["Raw crucible"]
  n73 --> n237
  n140 --> n237
  n233 -.-> n237
  n238["Crucible"]
  n237 --> n238
  n193 -.-> n238
  n239["Bronze ingot"]
  n137 --> n239
  n144 --> n239
  n18 --> n239
  n136 -.-> n239
  n238 -.-> n239
  n240["Steel ingot"]
  n143 --> n240
  n18 --> n240
  n72 -.-> n240
  n238 -.-> n240
  n241["Tar"]
  n13 --> n241
  n13 --> n18
  n193 -.-> n241
  n235 -.-> n241
  n242["Nettle salve"]
  n243(["Nettle leaves"])
  n243 --> n242
  n95 --> n242
  n2 -.-> n242
  n235 -.-> n242
  n244["Roasted acorns"]
  n245(["Acorn"])
  n245 --> n244
  n2 -.-> n244
  n235 -.-> n244
  n246(["Sundew leaves"])
  n246 --> n236
  n11 --> n236
  n2 -.-> n236
  n235 -.-> n236
  n247["Stone axe"]
  n36 --> n247
  n11 --> n247
  n6 --> n247
  n49 -.-> n247
  n13 --> n47
  n49 -.-> n47
  n14 -.-> n47
  n248["Deck boards"]
  n47 --> n248
  n49 -.-> n248
  n14 -.-> n248
  n249["Copper axe"]
  n137 --> n249
  n47 --> n249
  n49 -.-> n249
  n250["Bronze axe"]
  n239 --> n250
  n47 --> n250
  n49 -.-> n250
  n251["Iron axe"]
  n143 --> n251
  n47 --> n251
  n146 -.-> n251
  n252["Steel axe"]
  n240 --> n252
  n47 --> n252
  n146 -.-> n252
  n253[["Bell"]]
  n239 --> n253
  n47 --> n253
  n6 --> n253
  n49 -.-> n253
  n254["Raft"]
  n13 --> n254
  n6 --> n254
  n255["Rowing boat"]
  n47 --> n255
  n241 --> n255
  n49 -.-> n255
  n256["Composite bow"]
  n75 --> n256
  n92 --> n256
  n236 --> n256
  n106 --> n256
  n49 -.-> n256
  n11 --> n76
  n92 --> n76
  n7 --> n76
  n49 -.-> n76
  n257["Flint knife"]
  n36 --> n257
  n11 --> n257
  n6 --> n257
  n258["Copper knife"]
  n137 --> n258
  n47 --> n258
  n49 -.-> n258
  n259["Bronze knife"]
  n239 --> n259
  n47 --> n259
  n49 -.-> n259
  n260["Iron knife"]
  n143 --> n260
  n47 --> n260
  n146 -.-> n260
  n261["Steel knife"]
  n240 --> n261
  n47 --> n261
  n146 -.-> n261
  n262["Lantern"]
  n139 --> n262
  n137 --> n262
  n241 --> n262
  n49 -.-> n262
  n263["Bone needle"]
  n92 --> n263
  n97 -.-> n263
  n264["Copper needle"]
  n137 --> n264
  n49 -.-> n264
  n265["Bronze needle"]
  n239 --> n265
  n49 -.-> n265
  n266["Iron needle"]
  n143 --> n266
  n146 -.-> n266
  n267["Steel needle"]
  n240 --> n267
  n146 -.-> n267
  n268["Compass"]
  n266 --> n268
  n137 --> n268
  n139 --> n268
  n146 -.-> n268
  n269["Raw oil lamp"]
  n73 --> n269
  n233 -.-> n269
  n270["Empty oil lamp"]
  n269 --> n270
  n193 -.-> n270
  n271["Stone pickaxe"]
  n36 --> n271
  n11 --> n271
  n6 --> n271
  n49 -.-> n271
  n272["Wooden pickaxe"]
  n11 --> n272
  n6 --> n272
  n273["Copper pickaxe"]
  n137 --> n273
  n47 --> n273
  n49 -.-> n273
  n274["Bronze pickaxe"]
  n239 --> n274
  n47 --> n274
  n49 -.-> n274
  n275["Iron pickaxe"]
  n143 --> n275
  n47 --> n275
  n146 -.-> n275
  n276["Steel pickaxe"]
  n240 --> n276
  n47 --> n276
  n146 -.-> n276
  n277["Amber pendant"]
  n278[["Amber"]]
  n278 --> n277
  n6 --> n277
  n97 -.-> n277
  n279["Gold ring"]
  n147 --> n279
  n146 -.-> n279
  n280["Silver ring"]
  n153 --> n280
  n146 -.-> n280
  n281["Crystal pendant"]
  n282(["Crystal"])
  n282 --> n281
  n153 --> n281
  n6 --> n281
  n146 -.-> n281
  n283["Gold circlet"]
  n147 --> n283
  n282 --> n283
  n146 -.-> n283
  n284["Gold goblet"]
  n147 --> n284
  n146 -.-> n284
  n285["Silver goblet"]
  n153 --> n285
  n146 -.-> n285
  n286[["Rain barrel"]]
  n47 --> n286
  n6 --> n286
  n49 -.-> n286
  n287[["Rain catcher"]]
  n11 --> n287
  n106 --> n287
  n6 --> n287
  n49 -.-> n287
  n288[["Scarecrow"]]
  n47 --> n288
  n7 --> n288
  n68 --> n288
  n49 -.-> n288
  n289["Stone scythe"]
  n36 --> n289
  n11 --> n289
  n6 --> n289
  n49 -.-> n289
  n290["Wooden scythe"]
  n11 --> n290
  n6 --> n290
  n291["Copper scythe"]
  n137 --> n291
  n47 --> n291
  n49 -.-> n291
  n292["Bronze scythe"]
  n239 --> n292
  n47 --> n292
  n49 -.-> n292
  n293["Iron scythe"]
  n143 --> n293
  n47 --> n293
  n146 -.-> n293
  n294["Steel scythe"]
  n240 --> n294
  n47 --> n294
  n146 -.-> n294
  n295["Wooden shovel"]
  n47 --> n295
  n11 --> n295
  n49 -.-> n295
  n296["Copper shovel"]
  n137 --> n296
  n47 --> n296
  n49 -.-> n296
  n297["Bronze shovel"]
  n239 --> n297
  n47 --> n297
  n49 -.-> n297
  n298["Iron shovel"]
  n143 --> n298
  n47 --> n298
  n146 -.-> n298
  n299["Steel shovel"]
  n240 --> n299
  n47 --> n299
  n146 -.-> n299
  n300["Stone sickle"]
  n36 --> n300
  n11 --> n300
  n6 --> n300
  n301["Copper sickle"]
  n137 --> n301
  n11 --> n301
  n49 -.-> n301
  n302["Iron sickle"]
  n143 --> n302
  n11 --> n302
  n146 -.-> n302
  n303[["Sign"]]
  n47 --> n303
  n11 --> n303
  n304[["Signpost"]]
  n47 --> n304
  n11 --> n304
  n305[["Wall board"]]
  n47 --> n305
  n49 -.-> n305
  n306["Bone skates"]
  n92 --> n306
  n93 --> n306
  n6 --> n306
  n307["Iron skates"]
  n143 --> n307
  n93 --> n307
  n146 -.-> n307
  n308["Snowshoes"]
  n11 --> n308
  n93 --> n308
  n6 --> n308
  n309["Flint spear"]
  n11 --> n309
  n36 --> n309
  n6 --> n309
  n310["Bronze spear"]
  n239 --> n310
  n47 --> n310
  n49 -.-> n310
  n311["Iron spear"]
  n143 --> n311
  n47 --> n311
  n146 -.-> n311
  n312[["Sundial"]]
  n64 --> n312
  n137 --> n312
  n49 -.-> n312
  n313["Wooden sword"]
  n11 --> n313
  n6 --> n313
  n314["Stone sword"]
  n36 --> n314
  n11 --> n314
  n6 --> n314
  n49 -.-> n314
  n315["Copper sword"]
  n137 --> n315
  n47 --> n315
  n49 -.-> n315
  n316["Bronze sword"]
  n239 --> n316
  n47 --> n316
  n49 -.-> n316
  n317["Iron sword"]
  n143 --> n317
  n47 --> n317
  n146 -.-> n317
  n318["Steel sword"]
  n240 --> n318
  n47 --> n318
  n146 -.-> n318
  n319["Jug"]
  n234 --> n319
  n193 -.-> n319
  n320["Mugs"]
  n234 --> n320
  n193 -.-> n320
  n321["Candlestick"]
  n143 --> n321
  n120 --> n321
  n146 -.-> n321
  n322["Bouquet"]
  n323(["Wild flowers"])
  n323 --> n322
  n7 --> n322
  n324["Wreath of wild flowers"]
  n323 --> n324
  n7 --> n324
  n325["Vase of flowers"]
  n235 --> n325
  n322 --> n325
  n326["Flour"]
  n327(["Seed"])
  n327 --> n326
  n328["Flatbread"]
  n326 --> n328
  n193 -.-> n328
  n329["Bread in a bowl"]
  n47 --> n329
  n328 --> n329
  n49 -.-> n329
  n330["Primrose tea"]
  n331(["Evening primrose flowers"])
  n331 --> n330
  n2 -.-> n330
  n235 -.-> n330
  n332["Flower wreath"]
  n331 --> n332
  n7 --> n332
  n333[["Framed flower"]]
  n331 --> n333
  n47 --> n333
  n49 -.-> n333
  n235 --> n325
  n331 --> n325
  n334[["Hand quern"]]
  n64 --> n334
  n47 --> n334
  n11 --> n334
  n49 -.-> n334
  n327 --> n326
  n334 -.-> n326
  n244 --> n326
  n334 -.-> n326
  n335["Roasted seeds"]
  n336(["Sunflower seeds"])
  n336 --> n335
  n2 -.-> n335
  n337["Sunflower oil"]
  n336 --> n337
  n334 -.-> n337
  n338["Tar torch"]
  n11 --> n338
  n68 --> n338
  n241 --> n338
  n339["Tarred cloak"]
  n68 --> n339
  n241 --> n339
  n6 --> n339
  n49 -.-> n339
  n80 -.-> n339
  n340[["Hide tent"]]
  n93 --> n340
  n6 --> n340
  n11 --> n340
  n341[["Canvas tent"]]
  n68 --> n341
  n6 --> n341
  n11 --> n341
  n80 -.-> n341
  n342[["Straw target"]]
  n7 --> n342
  n6 --> n342
  n47 --> n342
  n49 -.-> n342
  n343[["Straw dummy"]]
  n13 --> n343
  n7 --> n343
  n6 --> n343
  n49 -.-> n343
  n344["Watering can"]
  n47 --> n344
  n6 --> n344
  n49 -.-> n344
  n345["Waterskin"]
  n106 --> n345
  n6 --> n345
  n80 -.-> n345
  n346["Waterskin with water"]
  n347(["Waterskin with sea water"])
  n347 --> n346
  n2 -.-> n346
  n348["Baked shellfish"]
  n349(["Clam"])
  n349 --> n348
  n11 --> n348
  n2 -.-> n348
  n350(["Pearl mussel"])
  n350 --> n348
  n11 --> n348
  n351["Pearl"]
  n350 --> n351
  n11 --> n351
  n2 -.-> n348
  n352["Clam chowder"]
  n349 --> n352
  n19 --> n352
  n346 --> n352
  n349 --> n345
  n19 --> n345
  n346 --> n345
  n2 -.-> n352
  n235 -.-> n352
  n350 --> n352
  n19 --> n352
  n346 --> n352
  n350 --> n345
  n19 --> n345
  n346 --> n345
  n350 --> n351
  n19 --> n351
  n346 --> n351
  n2 -.-> n352
  n235 -.-> n352
  n350 --> n37
  n350 --> n351
  n97 -.-> n37
  n353["Pearl necklace"]
  n351 --> n353
  n6 --> n353
  n97 -.-> n353
  n354["Pearl ring"]
  n351 --> n354
  n153 --> n354
  n146 -.-> n354
  n355["Meat stew"]
  n90 --> n355
  n356(["Turnip"])
  n356 --> n355
  n19 --> n355
  n346 --> n355
  n90 --> n345
  n356 --> n345
  n19 --> n345
  n346 --> n345
  n2 -.-> n355
  n235 -.-> n355
  n357["Fish soup"]
  n51 --> n357
  n19 --> n357
  n346 --> n357
  n51 --> n345
  n19 --> n345
  n346 --> n345
  n2 -.-> n357
  n235 -.-> n357
  n52 --> n357
  n19 --> n357
  n346 --> n357
  n52 --> n345
  n19 --> n345
  n346 --> n345
  n2 -.-> n357
  n235 -.-> n357
  n53 --> n357
  n19 --> n357
  n346 --> n357
  n53 --> n345
  n19 --> n345
  n346 --> n345
  n2 -.-> n357
  n235 -.-> n357
  n54 --> n357
  n19 --> n357
  n346 --> n357
  n54 --> n345
  n19 --> n345
  n346 --> n345
  n2 -.-> n357
  n235 -.-> n357
  n55 --> n357
  n19 --> n357
  n346 --> n357
  n55 --> n345
  n19 --> n345
  n346 --> n345
  n2 -.-> n357
  n235 -.-> n357
  n56 --> n357
  n19 --> n357
  n346 --> n357
  n56 --> n345
  n19 --> n345
  n346 --> n345
  n2 -.-> n357
  n235 -.-> n357
  n57 --> n357
  n19 --> n357
  n346 --> n357
  n57 --> n345
  n19 --> n345
  n346 --> n345
  n2 -.-> n357
  n235 -.-> n357
  n58 --> n357
  n19 --> n357
  n346 --> n357
  n58 --> n345
  n19 --> n345
  n346 --> n345
  n2 -.-> n357
  n235 -.-> n357
  n59 --> n357
  n19 --> n357
  n346 --> n357
  n59 --> n345
  n19 --> n345
  n346 --> n345
  n2 -.-> n357
  n235 -.-> n357
  n358["Black dye"]
  n18 --> n358
  n346 --> n358
  n18 --> n345
  n346 --> n345
  n2 -.-> n358
  n235 -.-> n358
  n359["Yellow dye"]
  n331 --> n359
  n346 --> n359
  n331 --> n345
  n346 --> n345
  n2 -.-> n359
  n235 -.-> n359
  n360["Pink dye"]
  n361(["Cranberry"])
  n361 --> n360
  n346 --> n360
  n361 --> n345
  n346 --> n345
  n2 -.-> n360
  n235 -.-> n360
  n362(["Raspberry"])
  n362 --> n360
  n346 --> n360
  n362 --> n345
  n346 --> n345
  n2 -.-> n360
  n235 -.-> n360
  n363["Violet dye"]
  n364(["Blueberry"])
  n364 --> n363
  n346 --> n363
  n364 --> n345
  n346 --> n345
  n2 -.-> n363
  n235 -.-> n363
  n365["Brown dye"]
  n245 --> n365
  n346 --> n365
  n245 --> n345
  n346 --> n345
  n2 -.-> n365
  n235 -.-> n365
  n366["White dye"]
  n367(["Chalk"])
  n367 --> n366
  n346 --> n366
  n367 --> n345
  n346 --> n345
  n2 -.-> n366
  n235 -.-> n366
  n368["Grey dye"]
  n369(["Ash"])
  n369 --> n368
  n346 --> n368
  n369 --> n345
  n346 --> n345
  n2 -.-> n368
  n235 -.-> n368
  n370["Green dye"]
  n243 --> n370
  n346 --> n370
  n243 --> n345
  n346 --> n345
  n2 -.-> n370
  n235 -.-> n370
  n371["Ochre dye"]
  n372(["Ochre"])
  n372 --> n371
  n346 --> n371
  n372 --> n345
  n346 --> n345
  n2 -.-> n371
  n235 -.-> n371
  n373["Red dye"]
  n374(["Madder root"])
  n374 --> n373
  n346 --> n373
  n374 --> n345
  n346 --> n345
  n2 -.-> n373
  n235 -.-> n373
  n375["Blue dye"]
  n376(["Woad leaves"])
  n376 --> n375
  n346 --> n375
  n376 --> n345
  n346 --> n345
  n2 -.-> n375
  n235 -.-> n375
  n377["Purple dye"]
  n378(["Murex snail"])
  n378 --> n377
  n346 --> n377
  n378 --> n345
  n346 --> n345
  n2 -.-> n377
  n235 -.-> n377
  n379[["Dye vat"]]
  n47 --> n379
  n6 --> n379
  n346 --> n379
  n47 --> n345
  n6 --> n345
  n346 --> n345
  n49 -.-> n379
  n380["Roof tiles"]
  n73 --> n380
  n193 -.-> n380
  n381["Green roof tiles"]
  n380 --> n381
  n370 --> n381
  n193 -.-> n381
  n382["Slate"]
  n42 --> n382
  n49 -.-> n382
  n65 -.-> n382
  n383[["Fermenting barrel"]]
  n47 --> n383
  n11 --> n383
  n6 --> n383
  n49 -.-> n383
  n384["Kvass wort"]
  n328 --> n384
  n346 --> n384
  n328 --> n345
  n346 --> n345
  n385["Turnip in brine"]
  n356 --> n385
  n101 --> n385
  n386["Carrot in brine"]
  n19 --> n386
  n101 --> n386
  n387["Apple juice"]
  n388(["Apple"])
  n388 --> n387
  n389["Beer wort"]
  n327 --> n389
  n346 --> n389
  n327 --> n345
  n346 --> n345
  n2 -.-> n389
  n235 -.-> n389
  n390["Pickled mushrooms"]
  n1 --> n390
  n391(["Vinegar"])
  n391 --> n390
  n3 --> n390
  n391 --> n390
  n5 --> n390
  n391 --> n390
  n392["Dried thyme"]
  n393(["Thyme sprigs"])
  n393 --> n392
  n89 -.-> n392
  n394["Dried mint"]
  n395(["Mint sprigs"])
  n395 --> n394
  n89 -.-> n394
  n396["Thyme tea"]
  n392 --> n396
  n346 --> n396
  n392 --> n345
  n346 --> n345
  n2 -.-> n396
  n235 -.-> n396
  n397["Mint tea"]
  n394 --> n397
  n346 --> n397
  n394 --> n345
  n346 --> n345
  n2 -.-> n397
  n235 -.-> n397
  n398["Dried fireweed"]
  n399(["Fireweed leaves"])
  n399 --> n398
  n89 -.-> n398
  n400["Fireweed tea"]
  n398 --> n400
  n346 --> n400
  n398 --> n345
  n346 --> n345
  n2 -.-> n400
  n235 -.-> n400
  n401["Herbal blend"]
  n392 --> n401
  n394 --> n401
  n398 --> n401
  n346 --> n401
  n392 --> n345
  n394 --> n345
  n398 --> n345
  n346 --> n345
  n2 -.-> n401
  n235 -.-> n401
  n402["Healing balm"]
  n242 --> n402
  n392 --> n402
  n9 --> n402
  n2 -.-> n402
  n235 -.-> n402
  n90 --> n100
  n391 --> n100
  n51 --> n102
  n391 --> n102
  n52 --> n102
  n391 --> n102
  n53 --> n102
  n391 --> n102
  n54 --> n102
  n391 --> n102
  n55 --> n102
  n391 --> n102
  n56 --> n102
  n391 --> n102
  n57 --> n102
  n391 --> n102
  n58 --> n102
  n391 --> n102
  n59 --> n102
  n391 --> n102
  n403["Blue-green dye"]
  n404(["Copperwort"])
  n404 --> n403
  n346 --> n403
  n404 --> n345
  n346 --> n345
  n2 -.-> n403
  n235 -.-> n403
  n405["Rust dye"]
  n406(["Rustwort"])
  n406 --> n405
  n346 --> n405
  n406 --> n345
  n346 --> n345
  n2 -.-> n405
  n235 -.-> n405
  n407["Slate dye"]
  n408(["Tinwort"])
  n408 --> n407
  n346 --> n407
  n408 --> n345
  n346 --> n345
  n2 -.-> n407
  n235 -.-> n407
  n409["Silver dye"]
  n410(["Silverweed"])
  n410 --> n409
  n346 --> n409
  n410 --> n345
  n346 --> n345
  n2 -.-> n409
  n235 -.-> n409
  n411["Gold dye"]
  n412(["Goldbloom"])
  n412 --> n411
  n346 --> n411
  n412 --> n345
  n346 --> n345
  n2 -.-> n411
  n235 -.-> n411
  n413["Rosehip tea"]
  n414(["Rose hip"])
  n414 --> n413
  n346 --> n413
  n414 --> n345
  n346 --> n345
  n2 -.-> n413
  n235 -.-> n413
  n415[["Log hive"]]
  n13 --> n415
  n47 --> n415
  n6 --> n415
  n14 -.-> n415
  n416[["Frame hive"]]
  n47 --> n416
  n11 --> n416
  n6 --> n416
  n49 -.-> n416
  n417["Smoker"]
  n235 --> n417
  n7 --> n417
  n11 --> n417
  n418["Honey"]
  n419(["Honeycomb"])
  n419 --> n418
  n420["Beeswax"]
  n419 --> n420
  n421["Wax candle"]
  n420 --> n421
  n7 --> n421
  n422["Blueberry jam"]
  n364 --> n422
  n418 --> n422
  n2 -.-> n422
  n235 -.-> n422
  n423["Raspberry jam"]
  n362 --> n423
  n418 --> n423
  n2 -.-> n423
  n235 -.-> n423
  n424["Currant jam"]
  n425(["Currant"])
  n425 --> n424
  n418 --> n424
  n2 -.-> n424
  n235 -.-> n424
  n426["Cranberry jam"]
  n361 --> n426
  n418 --> n426
  n2 -.-> n426
  n235 -.-> n426
  n427["Rose hip jam"]
  n414 --> n427
  n418 --> n427
  n2 -.-> n427
  n235 -.-> n427
  n428["Rowan jam"]
  n22 --> n428
  n418 --> n428
  n2 -.-> n428
  n235 -.-> n428
  n429["Cherry jam"]
  n430(["Cherries"])
  n430 --> n429
  n418 --> n429
  n2 -.-> n429
  n235 -.-> n429
  n431["Apple jam"]
  n388 --> n431
  n418 --> n431
  n2 -.-> n431
  n235 -.-> n431
  n432["Mead wort"]
  n418 --> n432
  n346 --> n432
  n418 --> n345
  n346 --> n345
  n433["Honey gingerbread"]
  n326 --> n433
  n418 --> n433
  n193 -.-> n433
  n434["Dried berries"]
  n364 --> n434
  n89 -.-> n434
  n362 --> n434
  n89 -.-> n434
  n425 --> n434
  n89 -.-> n434
  n361 --> n434
  n89 -.-> n434
  n430 --> n434
  n89 -.-> n434
  n22 --> n434
  n89 -.-> n434
  n414 --> n434
  n89 -.-> n434
  n435["Dried mushrooms"]
  n1 --> n435
  n89 -.-> n435
  n436(["Morels"])
  n436 --> n435
  n89 -.-> n435
  n3 --> n435
  n89 -.-> n435
  n4 --> n435
  n89 -.-> n435
  n5 --> n435
  n89 -.-> n435
  n437["Pastila"]
  n388 --> n437
  n89 -.-> n437
  n388 --> n437
  n361 --> n437
  n89 -.-> n437
  n388 --> n437
  n22 --> n437
  n89 -.-> n437
  n438["Vegetable stew"]
  n356 --> n438
  n19 --> n438
  n439(["Peas"])
  n439 --> n438
  n346 --> n438
  n356 --> n345
  n19 --> n345
  n439 --> n345
  n346 --> n345
  n2 -.-> n438
  n235 -.-> n438
  n440["Mushroom stew"]
  n1 --> n440
  n356 --> n440
  n346 --> n440
  n1 --> n345
  n356 --> n345
  n346 --> n345
  n2 -.-> n440
  n235 -.-> n440
  n4 --> n440
  n356 --> n440
  n346 --> n440
  n4 --> n345
  n356 --> n345
  n346 --> n345
  n2 -.-> n440
  n235 -.-> n440
  n3 --> n440
  n356 --> n440
  n346 --> n440
  n3 --> n345
  n356 --> n345
  n346 --> n345
  n2 -.-> n440
  n235 -.-> n440
  n5 --> n440
  n356 --> n440
  n346 --> n440
  n5 --> n345
  n356 --> n345
  n346 --> n345
  n2 -.-> n440
  n235 -.-> n440
  n347 --> n346
  n347 --> n101
  n2 -.-> n346
  n235 -.-> n346
  n441[["Crayfish trap"]]
  n11 --> n441
  n6 --> n441
  n442["Boiled crayfish"]
  n443(["Crayfish"])
  n443 --> n442
  n346 --> n442
  n443 --> n345
  n346 --> n345
  n2 -.-> n442
  n235 -.-> n442
  n444["Crayfish soup"]
  n443 --> n444
  n19 --> n444
  n346 --> n444
  n443 --> n345
  n19 --> n345
  n346 --> n345
  n2 -.-> n444
  n235 -.-> n444
  n445[["Well"]]
  n42 --> n445
  n13 --> n445
  n47 --> n445
  n6 --> n445
  n49 -.-> n445
  n446["Bucket"]
  n47 --> n446
  n6 --> n446
  n49 -.-> n446
  n447[["Wind chime"]]
  n137 --> n447
  n47 --> n447
  n6 --> n447
  n49 -.-> n447
  n186 --> n447
  n110 --> n447
  n6 --> n447
  n448[["Window"]]
  n47 --> n448
  n139 --> n448
  n49 -.-> n448
  n449[["Window 1×2"]]
  n47 --> n449
  n139 --> n449
  n49 -.-> n449
  n450[["Window 2×1"]]
  n47 --> n450
  n139 --> n450
  n49 -.-> n450
  n451[["Window 2×2"]]
  n47 --> n451
  n139 --> n451
  n49 -.-> n451
  n452[["Window 3×2"]]
  n47 --> n452
  n139 --> n452
  n49 -.-> n452
  n453[["Little rug"]]
  n68 --> n453
  n197 -.-> n453
  n454[["Wide rug"]]
  n68 --> n454
  n197 -.-> n454
  n455[["Large rug"]]
  n68 --> n455
  n197 -.-> n455
  n456[["Runner rug"]]
  n68 --> n456
  n197 -.-> n456
```
