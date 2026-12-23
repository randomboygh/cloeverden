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
| 0 | Rot, Cross, Stone cross, Headstone, Cairn, Collectible card, Feather grass, Red tulip bulb, Yellow tulip bulb, White tulip bulb, Pink tulip bulb, Poppy seeds, Copperwort, Copperwort seeds, Blueberry, Prickly pear fruit, Cactus seeds, Cattail seeds, Clover seeds, Cranberry, Frosted cranberries, Cranberry seeds, Currant, Fern spores, Herb seeds, Sedge seeds, Tall grass seeds, Meadow herb seeds, Yellow flower seeds, White flower seeds, Red flower seeds, Pink flower seeds, Orange flower seeds, Violet flower seeds, Blue flower seeds, Beet seeds, Beet, Cabbage seeds, Cabbage, Carrot seeds, Carrot, Madder seeds, Mimosa seeds, Monstera seeds, Mushroom, Glowing mushroom, Morels, Honey fungus, Porcini, Chanterelles, Fly agaric, Mushroom spores, Glowing mushroom spores, Morel spores, Honey fungus spores, Porcini spores, Chanterelle spores, Fly agaric spores, Onion seeds, Onion, Peas, Seed potato, Potato, Raspberry, Reed seeds, Turnip seeds, Turnip, Guelder rose berries, Frosted guelder rose, Wasp nest, Water lily seeds, Woad leaves, Woad seeds, Fiber, Piece of coral, Moss, Moss spores, Peat, Salt, Snow, Cloudberry, Cloudberry seeds, Land, Sand, Clay, Amber, Seashell, Feather, Ochre, Murex snail, Stone, Flint, Branch, Acacia pod, Apple, Apple seeds, Banana, Cocoa pod, Birch catkin, Bird cherry, Ceiba pod, Rubber tree seed, Mahogany seed, Cherries, Cherry pit, Fan palm fruit, Fir cone, Larch cone, Linden nutlets, Mangrove propagule, Maple samara, Acorn, Coconut, Sprouted coconut, Pine cone, Poplar fluff, Red maple samara, Rowan, Frosted rowan, Rowan seeds, Cone, Willow catkin, Stairs, Caught hare, Small carcass, Carcass, Nettle leaves, Nettle seeds, Pear, Pear seeds, Plums, Plum pit, Puffball, Puffball spores, Sundew leaves, Sundew seeds, Driftwood, Seaweed, Manure, Weeds, Pumpkin seeds, Pumpkin, Rustwort, Rustwort seeds, Tinwort, Tinwort seeds, Bottle with a message, Glass bottle, Bottle of water, Traveller's note, Sheet of notes, Piece of a map, Traveller's chest, Goldbloom, Goldbloom seeds, Silverweed, Silverweed seeds, Hare fluff, Flax seeds, Flax stems, Wild flowers, Seed, Evening primrose flowers, Evening primrose seeds, Sunflower seeds, Egg, Live hen, Live rooster, Live chick, Clam, Pearl mussel, Thyme sprigs, Mint sprigs, Fireweed leaves, Thyme seeds, Mint seeds, Fireweed seeds, Rose hip, Frosted rose hips |
| 1 | Campfire, Dry bouquet, Roast mushrooms, Baked potato, Cord, Bandage, Wattle, Kapok, Woven hat, Bait, Pebbles, Torch, Whetstone, Raw meat, Hide, Bone, Baked pumpkin, Bottle for a message, Bottle with a message, Fluffy yarn, Linen thread, Bouquet, Wreath of wild flowers, Flour, Flower wreath, Roasted seeds, Wicker coop, Baked shellfish, Pearl, Cocoa beans, Ash, Apple juice, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine |
| 2 | Copper ore, Rock crystal, Poultice, Ice, Ammonite, Fossil bone, Leaf imprint, Lodestone, Geode, Chalk, Spruce wreath, Spruce garland, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Woven pouch, Workbench, Roach, Pike, Salmon, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Cod, Parrotfish, Catfish, Burbot, Tench, Perch, Insect net, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Roast meat, Salted meat, Grass bedding, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Fish spear, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Hide tent, Crayfish trap, Crayfish, Wind chime |
| 3 | Coral beads, Coral pendant, Log, Rubber tree sap, Red roe, Roast fish, Cut stone, Arrow, Drying rack, Fat, Tooth, Salted fish, Ice swan, Ice mammoth, Ice deer, Berry ice, Pipe, Shell beads, Bone amulet, Kiln, Hide rug, Hide on the wall, Stone axe, Bone needle, Stone pickaxe, Amber pendant, Sap cup, Stone scythe, Stone sword, Pearl necklace, Slate |
| 4 | Brick, Charcoal, Planks, Waterer, Log wall, Boundary post, Setts, Whitewashed stone, Jerky, Leather, Paper, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Fur sleeping bag, Tallow candle, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Grains of gold, Fur hat, Tooth necklace, Raft, Poncho, Stone bench, Stone table, Water compass, Rubber, Flatbread, Salted roe, Poppy-seed roll, Straw dummy, Roof tiles, Dried thyme, Dried mint, Dried fireweed |
| 5 | Deck boards, Blueberry bush, Currant bush, Juniper bush, Madder root, Raspberry bush, Bush, Guelder rose bush, Coral on a stand, Feeder, Snowman, Banana bush, Cocoa tree, Weather vane, Trophy board, Insect case, Insect frame, Big chest, Bloomery, Wooden bow, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Pumpkin lantern, Empty pumpkin lantern, Figurine shelf, Fireplace, Forge, Bellows, Hatch, Hatch 2×2, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Ice lantern, Empty ice lantern, Drum, Gusli, Leather bag, Leather sling, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Blank note, Note, Potter's wheel, Rain barrel, Rain catcher, Ball, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Flatbread with roe, Framed flower, Hand quern, Straw target, Watering can, Watering can with water, Waterskin, Waterskin with water, Waterskin with sea water, Nest, Plank coop, Log hive, Frame hive, Bee colony, Honeycomb, Fermenting barrel, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Rose hip bush, Well, Bucket, Bucket of water |
| 6 | Cloth, Copper ingot, Smoked meat, Smoked fish, Compost, Glass, Gold ingot, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Honey, Beeswax, Dye vat, Kvass wort, Kvass, Pickled mushrooms |
| 7 | Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Book, Pumpkin scarecrow, Canvas backpack, Floating lantern, Tin ore, Glass jar, Fireflies in a jar, Copper gold pan, Rope with a grappling hook, Greenhouse, Copper hoe, Ice auger, Copper ring, Kite, Bed, Rug, Rug, Pillow, Stone bed, Feather bed, Swimming vest, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Clay pot, Crucible, Copper axe, Copper knife, Glass mirror, Copper needle, Oil lamp, Empty oil lamp, Copper pickaxe, Rubber boots, Scarecrow, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Jug, Mugs, Canvas tent, Copper watering can, Copper watering can with water, Wax candle, Mead wort, Mead, Honey gingerbread, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Little rug, Little rug, Wide rug, Wide rug, Large rug, Large rug, Runner rug, Runner rug |
| 8 | Roasted acorns, Bone glue, Nettle salve, Tin ingot, Mushroom lamp, Tar, Vase of flowers, Wilted flowers, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Smoker, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Beer, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup |
| 9 | Composite bow, Rowing boat, Drip barrel, Lantern, Empty lantern, Bronze ingot, Tar torch, Tarred cloak, Green roof tiles, Healing balm |
| 10 | Iron ore, Gold ore, Platinum ore, Silver ore, Bronze axe, Bell, Bronze knife, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword |
| 11 | Bloom, Platinum ingot, Silver ingot |
| 12 | Iron ingot, Silver mirror |
| 13 | Steel ingot, Anvil, Dutch stove |
| 14 | Mammoth tusk, Soapstone, Golden root, Obsidian, Basalt, Volcanic ash, Sulphur, Pumice, Mahogany log, Gold block, Platinum block, Silver block, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Gold circlet, Rock crystal pendant, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Iron watering can, Iron watering can with water, Pearl ring |
| 15 | Cut basalt, Ivory mammoth, Ivory seal, Ivory owl, Tusk arch, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Obsidian knife, Obsidian sword, Obsidian mirror, Red planks, Compass, Soapstone stove, Soapstone lamp, Empty soapstone lamp, Sulphur torch, Sulphur lantern, Empty sulphur lantern, Golden root tea |
| 16 | Rocking chair, Canopy bed, Grandfather clock, Canoe |

## Where from and where to

Where from: every way to the item, first the one that gives it its depth. Where to: the recipes that use it up,
the recipes made at it as a station, what is mended with it, and what it is for itself.

| Item | Depth | Where from | Where to |
|---|---|---|---|
| Campfire `core:campfire` | 1 | recipe: Campfire | station of recipes: Roast mushrooms, Baked potato, Poultice, Roasted acorns, Roast fish, Roast meat, Bone glue, Nettle salve, Sundew glue, Baked pumpkin, Rubber, Primrose tea, Roasted seeds, Waterskin with water (boil sea water), Boiled egg, Fried eggs, Mushroom omelette, Baked shellfish (clams), Baked shellfish (mussels), Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Healing balm, Golden root tea, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Waterskin with water (boil sea water in a pot), Boiled crayfish, Crayfish soup, Waterskin with water (melt snow in a pot); stores things: 3 slots; burns: put out and lit with fuel |
| Rot `core:rot` | 0 | special source; spoil: Copperwort, Blueberry, Prickly pear fruit, Cranberry, Frosted cranberries, Currant, Beet, Cabbage, Carrot, Mushroom, Glowing mushroom, Roast mushrooms, Morels, Honey fungus, Porcini, Chanterelles, Fly agaric, Onion, Potato, Baked potato, Raspberry, Turnip, Guelder rose berries, Frosted guelder rose, Woad leaves, Cloudberry, Apple, Banana, Cherries, Rowan, Frosted rowan, Roach, Pike, Salmon, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Red roe, Cod, Parrotfish, Catfish, Burbot, Tench, Perch, Roast fish, Raw meat, Roast meat, Salted meat, Salted fish, Nettle leaves, Pear, Plums, Puffball, Seaweed, Weeds, Pumpkin, Baked pumpkin, Rustwort, Tinwort, Goldbloom, Silverweed, Wild flowers, Bouquet, Salted roe, Flatbread with roe, Evening primrose flowers, Primrose tea, Poppy-seed roll, Egg, Boiled egg, Fried eggs, Mushroom omelette, Clam, Pearl mussel, Baked shellfish, Shellfish chowder, Meat stew, Fish soup, Mead wort, Mead, Honey gingerbread, Hot cocoa, Kvass wort, Apple juice, Beer wort, Turnip in brine, Carrot in brine, Kvass, Cider, Beer, Sour turnip, Sour carrot, Pickled mushrooms, Cabbage in brine, Sauerkraut, Beet in brine, Sour beet, Thyme sprigs, Mint sprigs, Thyme tea, Mint tea, Fireweed leaves, Fireweed tea, Herbal blend, Golden root tea, Rose hip, Frosted rose hips, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Crayfish, Boiled crayfish, Crayfish soup | into recipes: Compost from rot |
| Cross `core:grave` | 0 | special source | station |
| Stone cross `core:grave_stone_cross` | 0 | special source | station |
| Headstone `core:grave_headstone` | 0 | special source | station |
| Cairn `core:grave_cairn` | 0 | special source | station |
| Collectible card `core:card` | 0 | special source | station |
| Feather grass `biomes:feather_grass` | 0 | mow: Feather grass | into recipes: Dry bouquet |
| Dry bouquet `biomes:dry_bouquet` | 1 | recipe: Dry bouquet | — |
| Red tulip bulb `biomes:tulip_bulb_red` | 0 | mow: Red tulip | grows: Red tulip |
| Yellow tulip bulb `biomes:tulip_bulb_yellow` | 0 | mow: Yellow tulip | grows: Yellow tulip |
| White tulip bulb `biomes:tulip_bulb_white` | 0 | mow: White tulip | grows: White tulip |
| Pink tulip bulb `biomes:tulip_bulb_pink` | 0 | mow: Pink tulip | grows: Pink tulip |
| Poppy seeds `biomes:poppy_seeds` | 0 | mow: Poppy | into recipes: Poppy-seed roll |
| Brick `materials:brick` | 4 | recipe: Brick; dig: Brick | into recipes: Bloomery, Fireplace, Forge, Dutch stove; block: Brick |
| Charcoal `materials:charcoal` | 4 | recipe: Charcoal; melt: Snowman; by-product: Tar | into recipes: Snowman, Copper ingot, Glass, Bloom, Iron ingot, Steel ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Blank notes, Bronze ingot, Black dye; fuel |
| Cloth `materials:cloth` | 6 | recipe: Coarse cloth, Cloth from yarn, Linen cloth | into recipes: Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Pumpkin scarecrow, Canvas backpack, Floating lanterns, Kite, Bed, Rug, Pillow, Stone bed, Iron chair, Iron bed, Feather bed, Kapok pillow, Swimming vest, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Canopy bed, Rubber boots, Scarecrow, Sulphur torch, Tar torch, Tarred cloak, Canvas tent, Little rug, Wide rug, Large rug, Runner rug |
| Copper ore `materials:copper_ore` | 2 | dig: Copper ore | into recipes: Copper ingot |
| Copper ingot `materials:copper_bar` | 6 | recipe: Copper ingot | mends: Copper gold pan, Copper hoe, Ice auger, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword; into recipes: Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Lantern, Bronze ingot, Copper axe, Copper knife, Copper needle, Compass, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sulphur lantern, Sundial, Copper sword, Copper watering can, Wind chime |
| Copperwort `materials:copperwort` | 0 | mow: Copperwort | into recipes: Blue-green dye |
| Copperwort seeds `materials:copperwort_seeds` | 0 | mow: Copperwort | grows: Copperwort |
| Planks `materials:planks` | 4 | recipe: Plank of driftwood, Planks; dig: Planks | mends: Wooden shovel; into recipes: Coral on a stand, Feeder, Weather vane, Trophy board, Insect frame, Insect case, Wall flag, Big chest, Wooden bow, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Pumpkin scarecrow, Figurine shelf, Bellows, Gold pan of planks, Greenhouse, Hatch, Hatch 2×2, Copper hoe, Iron hoe, Ice auger, Drum, Gusli, Rowing boat, Drip barrel, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Obsidian sword, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Potter's wheel, Deck boards, Copper axe, Bronze axe, Iron axe, Steel axe, Bell, Copper knife, Bronze knife, Iron knife, Steel knife, Glass mirror, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Rain barrel, Scarecrow, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Sign, Signpost, Wall board, Bronze spear, Iron spear, Copper sword, Bronze sword, Iron sword, Steel sword, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Log hive, Frame hive, Dye vat, Fermenting barrel, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2; block: Planks |
| Deck boards `materials:boardwalk` | 5 | recipe: Deck boards; dig: Boardwalk | block: Boardwalk |
| Blueberry `plants:blueberry` | 0 | gather: Blueberry | feeds_on: Black grouse; into recipes: Blueberry jam, Violet dye; food |
| Blueberry bush `plants:blueberry_bush` | 5 | dig out: Blueberry | plants: Blueberry |
| Prickly pear fruit `plants:cactus_fruit` | 0 | mow: Cactus | food |
| Cactus seeds `plants:cactus_seeds` | 0 | mow: Cactus | grows: Cactus |
| Cattail seeds `plants:cattail_seeds` | 0 | mow: Cattail | grows: Cattail |
| Clover seeds `plants:clover_seeds` | 0 | mow: Clover | grows: Clover |
| Cranberry `plants:cranberry` | 0 | mow: Cranberry | feeds_on: Black grouse; food |
| Frosted cranberries `plants:cranberry_frosted` | 0 | spoil: Cranberry | food |
| Cranberry seeds `plants:cranberry_seeds` | 0 | mow: Cranberry | grows: Cranberry |
| Currant `plants:currant` | 0 | gather: Currant | into recipes: Currant jam; food |
| Currant bush `plants:currant_bush` | 5 | dig out: Currant | plants: Currant |
| Fern spores `plants:fern_seeds` | 0 | mow: Fern | grows: Fern |
| Herb seeds `plants:grass_seeds` | 0 | mow: Grass, Flowers, Yellow flowers, White flowers, Red flowers, Pink flowers, Orange flowers, Violet flowers, Blue flowers | sows: Grass |
| Sedge seeds `plants:sedge_seeds` | 0 | mow: Sedge | grows: Sedge |
| Tall grass seeds `plants:tall_grass_seeds` | 0 | mow: Tall grass | grows: Tall grass |
| Meadow herb seeds `plants:herbs_seeds` | 0 | mow: Herbs, Steppe sage, Adonis | grows: Herbs |
| Yellow flower seeds `plants:flowers_seeds` | 0 | mow: Yellow flowers, Daisy, Flowers | grows: Yellow flowers |
| White flower seeds `plants:flowers_seeds_white` | 0 | mow: White flowers, Flowers | grows: White flowers |
| Red flower seeds `plants:flowers_seeds_red` | 0 | mow: Red flowers, Flowers | grows: Red flowers |
| Pink flower seeds `plants:flowers_seeds_pink` | 0 | mow: Pink flowers | grows: Pink flowers |
| Orange flower seeds `plants:flowers_seeds_orange` | 0 | mow: Orange flowers | grows: Orange flowers |
| Violet flower seeds `plants:flowers_seeds_violet` | 0 | mow: Violet flowers | grows: Violet flowers |
| Blue flower seeds `plants:flowers_seeds_blue` | 0 | mow: Blue flowers | grows: Blue flowers |
| Beet seeds `plants:beet_seeds` | 0 | mow: Beet, Giant beet, Sea beet, Tall grass | grows: Beet |
| Beet `plants:beet` | 0 | mow: Beet, Giant beet | into recipes: Beet in brine, Borscht; food |
| Cabbage seeds `plants:cabbage_seeds` | 0 | mow: Cabbage, Giant cabbage, Wild cabbage, Tall grass | grows: Cabbage |
| Cabbage `plants:cabbage` | 0 | mow: Cabbage, Giant cabbage | into recipes: Cabbage in brine, Shchi, Borscht; food |
| Carrot seeds `plants:carrot_seeds` | 0 | mow: Carrot, Giant carrot, Herbs | grows: Carrot |
| Carrot `plants:carrot` | 0 | mow: Carrot, Giant carrot; melt: Snowman | feeds_on: Hare; into recipes: Snowman, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Carrot in brine, Vegetable stew, Crayfish soup; food |
| Juniper bush `plants:juniper_bush` | 5 | dig out: Juniper | plants: Juniper |
| Madder root `plants:madder_root` | 5 | dig out: Madder | into recipes: Red dye |
| Madder seeds `plants:madder_seeds` | 0 | mow: Madder | grows: Madder |
| Mimosa seeds `plants:mimosa_seeds` | 0 | mow: Shy mimosa | grows: Shy mimosa |
| Monstera seeds `plants:monstera_seeds` | 0 | mow: Monstera | grows: Monstera |
| Mushroom `plants:mushroom` | 0 | mow: Mushrooms | food |
| Glowing mushroom `plants:glow_mushroom` | 0 | mow: Glowing mushrooms | into recipes: Mushroom lamp; food |
| Roast mushrooms `plants:fried_mushrooms` | 1 | recipe: Roast mushrooms | food; cures |
| Morels `plants:morel` | 0 | mow: Morels | food |
| Honey fungus `plants:honey_fungus` | 0 | mow: Honey fungus | food |
| Porcini `plants:porcini` | 0 | mow: Porcini | food |
| Chanterelles `plants:chanterelle` | 0 | mow: Chanterelles | food |
| Fly agaric `plants:fly_agaric` | 0 | mow: Fly agaric | food |
| Mushroom spores `plants:mushrooms_seeds` | 0 | mow: Mushrooms | grows: Mushrooms |
| Glowing mushroom spores `plants:glow_mushrooms_seeds` | 0 | mow: Glowing mushrooms | grows: Glowing mushrooms |
| Morel spores `plants:morel_seeds` | 0 | mow: Morels | grows: Morels |
| Honey fungus spores `plants:honey_fungus_seeds` | 0 | mow: Honey fungus | grows: Honey fungus |
| Porcini spores `plants:porcini_seeds` | 0 | mow: Porcini | grows: Porcini |
| Chanterelle spores `plants:chanterelle_seeds` | 0 | mow: Chanterelles | grows: Chanterelles |
| Fly agaric spores `plants:fly_agaric_seeds` | 0 | mow: Fly agaric | grows: Fly agaric |
| Onion seeds `plants:onion_seeds` | 0 | mow: Onion, Giant onion, Wild onion, Herbs | grows: Onion |
| Onion `plants:onion` | 0 | mow: Onion, Giant onion | into recipes: Meat stew, Shchi, Borscht; food |
| Peas `plants:peas` | 0 | mow: Peas, Giant pea pod, Flowers | into recipes: Vegetable stew; grows: Peas; food |
| Seed potato `plants:seed_potato` | 0 | mow: Potato, Giant potato, Herbs | grows: Potato |
| Potato `plants:potato` | 0 | mow: Potato, Giant potato | into recipes: Baked potato, Shchi, Borscht; food |
| Baked potato `plants:baked_potato` | 1 | recipe: Baked potato | food |
| Raspberry `plants:raspberry` | 0 | gather: Raspberry | feeds_on: Black grouse; into recipes: Raspberry jam, Pink dye of raspberries; food |
| Raspberry bush `plants:raspberry_bush` | 5 | dig out: Raspberry | plants: Raspberry |
| Reed seeds `plants:reeds_seeds` | 0 | mow: Reed | grows: Reed |
| Bush `plants:shrub_bush` | 5 | dig out: Bush | plants: Bush |
| Turnip seeds `plants:turnip_seeds` | 0 | mow: Turnip, Giant turnip, Tall grass | grows: Turnip |
| Turnip `plants:turnip` | 0 | mow: Turnip, Giant turnip | feeds_on: Hare; into recipes: Meat stew, Turnip in brine, Vegetable stew, Mushroom stew; food |
| Guelder rose berries `plants:viburnum` | 0 | gather: Guelder rose | food |
| Frosted guelder rose `plants:viburnum_frosted` | 0 | spoil: Guelder rose berries | food |
| Guelder rose bush `plants:viburnum_bush` | 5 | dig out: Guelder rose | plants: Guelder rose |
| Wasp nest `plants:wasp_nest` | 0 | gather: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Rubber tree, Mahogany, Cherry, Fan palm, Linden, Mangrove, Maple, Oak, Palm, Poplar, Red maple, Rowan, Willow, Pear tree, Plum tree | fuel |
| Water lily seeds `plants:water_lily_seeds` | 0 | mow: Water lily | grows: Water lily |
| Woad leaves `plants:woad_leaves` | 0 | mow: Woad | into recipes: Blue dye |
| Woad seeds `plants:woad_seeds` | 0 | mow: Woad | grows: Woad |
| Rock crystal `resources:crystal` | 2 | dig: Rock crystal | into recipes: Rock crystal pendant, Gold circlet; block: Rock crystal |
| Fiber `resources:fiber` | 0 | dig: Grass; mow: Grass, Cactus, Cattail, Clover, Fern, Tall grass, Herbs, Sedge, Madder, Shy mimosa, Monstera, Reed, Nettle; recipe: Fibre from weeds | into recipes: Cord, Bandage, Campfire, Woven hat, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Sling, Torch, Woven pouch, Arrows, Paper, Compost from grass, Compost from manure, Grass bedding, Tallow candle, Pumpkin scarecrow, Bone-tipped arrows, Scarecrow, Bouquet, Wreath of wild flowers, Flower wreath, Straw target, Straw dummy, Nest, Wicker coop, Plank coop, Smoker, Wax candle |
| Cord `materials:cord` | 1 | recipe: Cord | mends: Fishing rod, Sling, Insect net, Wooden bow, Stone hoe, Winter rod, Stone axe, Stone pickaxe, Stone scythe, Stone sickle, Stone sword; into recipes: Coral beads, Coral pendant, Spruce wreath, Spruce garland, Boundary post, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Weather vane, Woven pouch, Workbench, Trophy board, Insect net, Insect case, Wall flag, Team banner, Great banner, Big chest, Wooden bow, Hood, Linen shirt, Kilt, Linen trousers, Drying rack, Smokehouse, Compost bin, Grass bedding, Fur sleeping bag, Canvas backpack, Bellows, Glass jar, Rope with a grappling hook, Greenhouse, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Stone hoe, Ice pick, Winter rod, Drum, Gusli, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Raft, Drip barrel, Kite, Leather bag, Leather sling, Fish spear, Loom, Coarse cloth, Barrel, Hide on the wall, Brine tub, Door wreath, Wall shelf, Swimming vest, Obsidian knife, Obsidian sword, Stone axe, Bell, Flint knife, Stone pickaxe, Wooden pickaxe, Amber pendant, Rock crystal pendant, Rain barrel, Rain catcher, Stone scythe, Wooden scythe, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Stone sword, Tarred cloak, Hide tent, Canvas tent, Straw target, Straw dummy, Watering can, Waterskin, Plank coop, Pearl necklace, Log hive, Frame hive, Dye vat, Fermenting barrel, Crayfish trap, Well, Bucket, Wind chime, Wind chime of shells |
| Piece of coral `materials:coral` | 0 | mow: Coral | into recipes: Coral beads, Coral pendant, Coral on a stand |
| Coral beads `materials:coral_beads` | 3 | recipe: Coral beads | — |
| Coral pendant `materials:coral_pendant` | 3 | recipe: Coral pendant | — |
| Coral on a stand `materials:table_coral` | 5 | recipe: Coral on a stand | — |
| Moss `plants:moss` | 0 | mow: Moss | into recipes: Bandage, Poultice, Healing balm |
| Bandage `plants:bandage` | 1 | recipe: Bandage | into recipes: Poultice; cures |
| Poultice `plants:poultice` | 2 | recipe: Poultice | cures |
| Moss spores `plants:moss_seeds` | 0 | mow: Moss | grows: Moss |
| Peat `resources:peat` | 0 | dig: Peat | block: Peat; fuel |
| Salt `resources:salt` | 0 | dig: Salt; by-product: Waterskin with water (boil sea water in a pot) | into recipes: Salted meat, Salted fish, Salted roe, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine; block: Salt |
| Snow `resources:snow` | 0 | dig: Snow | into recipes: Snowman, Waterskin with water (melt snow in a pot); block: Snow |
| Ice `resources:ice` | 2 | dig: Ice | into recipes: Ice lantern, Ice swan, Ice deer, Ice mammoth, Berry ice; block: Ice |
| Mammoth tusk `resources:mammoth_tusk` | 14 | dig: Ice, Mammoth tusks | into recipes: Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch |
| Soapstone `resources:soapstone` | 14 | dig: Soapstone lumps | into recipes: Soapstone lamp, Soapstone stove |
| Golden root `resources:golden_root` | 14 | dig: Golden root | into recipes: Golden root tea |
| Cloudberry `resources:cloudberry` | 0 | mow: Cloudberry | into recipes: Cloudberry jam; food |
| Cloudberry seeds `resources:cloudberry_seeds` | 0 | mow: Cloudberry | grows: Cloudberry |
| Land `resources:dirt` | 0 | dig: Grass, Land, Mycelium, Moss, Garden bed, Wet garden bed, Trodden path, Scorched ground, Old burn, Overgrowing burn | into recipes: Bait; block: Land |
| Sand `resources:sand` | 0 | dig: Sand, Black sand | mends: Whetstone; into recipes: Whetstone, Glass, Obsidian mirror, Raw crucible; block: Sand |
| Clay `resources:clay` | 0 | dig: Clay; pan | into recipes: Bloomery, Cellar bin, Smokehouse, Fireplace, Forge, Kiln, Brick, Dutch stove, Raw pot, Raw crucible, Raw oil lamp, Roof tiles; block: Clay |
| Ammonite `materials:ammonite` | 2 | dig: Stone | station |
| Fossil bone `materials:fossil_bone` | 2 | dig: Stone | station |
| Leaf imprint `materials:leaf_fossil` | 2 | dig: Stone | station |
| Lodestone `materials:lodestone` | 2 | dig: Stone | into recipes: Water compass |
| Geode `materials:geode` | 2 | dig: Stone | station |
| Amber `materials:amber` | 0 | wash: Sand; dig: Peat, Sand, Clay | into recipes: Amber pendant; station |
| Seashell `materials:seashell` | 0 | wash: Sand; dig: Sand | into recipes: Shell beads, Wind chime of shells |
| Feather `materials:feather` | 0 | dig: Grass; shed: Hen, Rooster | into recipes: Fletched arrows, Feather ornament, Pillow |
| Chalk `materials:chalk` | 2 | dig: Stone | into recipes: Whitewashed stone, White dye |
| Ochre `materials:ochre` | 0 | dig: Sand, Clay | into recipes: Ochre dye |
| Murex snail `materials:murex` | 0 | dig: Sand | into recipes: Purple dye |
| Stone `resources:stone` | 0 | dig: Scree, Stone, Deep rock, Reef | mends: Ice pick; into recipes: Pebbles, Whetstone, Cut stone, Bloomery, Smokehouse, Fireplace, Forge, Ice pick, Tusk arch, Kiln, Brine tub, Potter's wheel, Slate, Well; block: Stone |
| Flint `resources:flint` | 0 | dig: Land, Sand, Scree; pan | mends: Stone hoe, Stone axe, Flint knife, Stone pickaxe, Stone scythe, Stone sickle, Flint spear, Stone sword; into recipes: Fishing rod, Arrows, Fletched arrows, Stone hoe, Winter rod, Stone axe, Flint knife, Stone pickaxe, Stone scythe, Stone sickle, Flint spear, Stone sword |
| Obsidian `resources:obsidian` | 14 | dig: Deep rock, Obsidian shards | mends: Obsidian knife, Obsidian sword; into recipes: Obsidian knife, Obsidian sword, Obsidian mirror; station |
| Basalt `resources:basalt` | 14 | dig: Basalt | into recipes: Cut basalt; block: Basalt |
| Cut basalt `resources:cut_basalt` | 15 | recipe: Cut basalt; dig: Cut basalt | block: Cut basalt |
| Volcanic ash `resources:volcanic_ash` | 14 | dig: Ash | — |
| Sulphur `resources:sulfur` | 14 | dig: Sulphur crust | into recipes: Empty sulphur lantern, Sulphur torch, Sulphur lantern |
| Pumice `resources:pumice` | 14 | dig: Pumice lumps | — |
| Branch `resources:branch` | 0 | gather: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Rubber tree, Mahogany, Cherry, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Oak, Palm, Pine, Poplar, Red maple, Rowan, Spruce, Willow, Pear tree, Plum tree, Blueberry, Currant, Juniper, Raspberry, Bush, Guelder rose, Banana, Cocoa tree, Rose hip; melt: Snowman | mends: Wooden pickaxe, Wooden scythe, Wooden sword; into recipes: Campfire, Feeder, Wattle, Snowman, Spruce wreath, Spruce garland, Boundary post, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Bird snare, Torch, Live trap, Workbench, Roast fish, Insect net, Arrows, Fletched arrows, Drying rack, Roast meat, Bone glue, Sundew glue, Compost bin, Bone-tipped arrows, Floating lanterns, Bottle for a message, Stone hoe, Ice pick, Winter rod, Pipe, Kite, Fish spear, Loom, Hide on the wall, Door wreath, Obsidian knife, Potter's wheel, Stone axe, Flint knife, Stone pickaxe, Wooden pickaxe, Rain catcher, Stone scythe, Wooden scythe, Wooden shovel, Stone sickle, Copper sickle, Iron sickle, Sign, Signpost, Snowshoes, Flint spear, Sulphur torch, Wooden sword, Stone sword, Hand quern, Tar torch, Hide tent, Canvas tent, Wicker coop, Baked shellfish (clams), Baked shellfish (mussels), Frame hive, Smoker, Fermenting barrel, Crayfish trap; fuel |
| Log `resources:log` | 3 | fell: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Rubber tree, Cherry, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Oak, Palm, Pine, Poplar, Red maple, Rowan, Spruce, Willow, Pear tree, Plum tree; dig: Log | mends: Gold pan; into recipes: Waterer, Log wall, Boundary post, Weather vane, Team banner, Great banner, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Anvil, Gold pan, Charcoal, Tar, Raft, Planks, Water compass, Water compass (needle), Sap cup, Straw dummy, Log hive, Well; block: Log; fuel |
| Feeder `animals:feeder` | 5 | recipe: Feeder | stores things: 4 slots |
| Waterer `animals:waterer` | 4 | recipe: Waterer | station |
| Log wall `materials:log_wall` | 4 | recipe: Log wall; dig: Log wall | block: Log wall |
| Wattle `materials:wattle` | 1 | recipe: Wattle; dig: Wattle | block: Wattle |
| Snowman `plants:snowman` | 5 | recipe: Snowman | station |
| Acacia pod `plants:acacia_pod` | 0 | gather: Acacia | grows: Oak sapling |
| Apple `plants:apple` | 0 | gather: Apple tree | into recipes: Apple pastila, Berry pastila, Apple jam, Apple juice; food |
| Apple seeds `plants:apple_seeds` | 0 | gather: Apple tree; eat: Apple | grows: Oak sapling |
| Banana `plants:banana` | 0 | gather: Banana | food |
| Banana bush `plants:banana_bush` | 5 | dig out: Banana | plants: Banana |
| Cocoa pod `plants:cocoa_pod` | 0 | gather: Cocoa tree | into recipes: Cocoa beans |
| Cocoa tree `plants:cocoa_bush` | 5 | dig out: Cocoa tree | plants: Cocoa tree |
| Birch catkin `plants:birch_catkin` | 0 | gather: Birch | grows: Oak sapling |
| Bird cherry `plants:bird_cherry` | 0 | gather: Bird cherry | grows: Oak sapling |
| Ceiba pod `plants:ceiba_pod` | 0 | gather: Ceiba | into recipes: Kapok; grows: Oak sapling |
| Rubber tree seed `plants:hevea_seed` | 0 | gather: Rubber tree | grows: Oak sapling |
| Mahogany seed `plants:mahogany_seed` | 0 | gather: Mahogany | grows: Oak sapling |
| Kapok `plants:kapok` | 1 | recipe: Kapok | into recipes: Feather bed, Kapok pillow, Swimming vest |
| Rubber tree sap `plants:latex` | 3 | tap: Rubber tree | into recipes: Rubber |
| Mahogany log `plants:mahogany_log` | 14 | fell: Mahogany | into recipes: Red planks |
| Cherries `plants:cherry` | 0 | gather: Cherry | into recipes: Cherry jam; food |
| Cherry pit `plants:cherry_pit` | 0 | gather: Cherry; eat: Cherries | grows: Oak sapling |
| Fan palm fruit `plants:fan_palm_fruit` | 0 | gather: Fan palm | grows: Oak sapling |
| Fir cone `plants:fir_cone` | 0 | gather: Fir | grows: Spruce sapling; fuel |
| Larch cone `plants:larch_cone` | 0 | gather: Larch | grows: Spruce sapling; fuel |
| Linden nutlets `plants:linden_nut` | 0 | gather: Linden | grows: Oak sapling |
| Mangrove propagule `plants:mangrove_propagule` | 0 | gather: Mangrove | grows: Oak sapling |
| Maple samara `plants:maple_samara` | 0 | gather: Maple | grows: Oak sapling |
| Acorn `plants:acorn` | 0 | mow: Oak sapling; gather: Oak | into recipes: Roasted acorns, Brown dye; grows: Oak sapling |
| Coconut `plants:coconut` | 0 | gather: Palm | into recipes: Sap cup from a coconut; food |
| Sprouted coconut `plants:sprouted_coconut` | 0 | gather: Palm | grows: Oak sapling |
| Pine cone `plants:pine_cone` | 0 | gather: Pine | grows: Spruce sapling; fuel |
| Poplar fluff `plants:poplar_fluff` | 0 | gather: Poplar | grows: Oak sapling |
| Red maple samara `plants:red_samara` | 0 | gather: Red maple | grows: Oak sapling |
| Roasted acorns `plants:roasted_acorns` | 8 | recipe: Roasted acorns | into recipes: Acorn flour; food; cures |
| Rowan `plants:rowan` | 0 | gather: Rowan | food |
| Frosted rowan `plants:rowan_frosted` | 0 | spoil: Rowan | food |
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
| Bait `tools:bait` | 1 | recipe: Bait, Bait (from red roe), Bait (from a mussel) | into recipes: Fishing rod, Winter rod, Fish trap, Crayfish trap |
| Ladder `tools:ladder` | 2 | recipe: Ladder | station |
| Sling `tools:cord_sling` | 2 | recipe: Sling | tool: sling |
| Pebbles `tools:sling_stone` | 1 | recipe: Pebbles | into recipes: Sling, Leather sling |
| Bird snare `tools:snare` | 2 | recipe: Bird snare | stores things: 1 slots |
| Stairs `tools:stairs` | 0 | special source | station |
| Torch `tools:torch` | 1 | recipe: Torch | light |
| Live trap `tools:trap` | 2 | recipe: Live trap | stores things: 2 slots |
| Caught hare `tools:live_rabbit` | 0 | trap: Hare | — |
| Weather vane `tools:weather_vane` | 5 | recipe: Weather vane | station |
| Whetstone `tools:whetstone` | 1 | recipe: Whetstone | — |
| Woven pouch `tools:wicker_bag` | 2 | recipe: Woven pouch | — |
| Workbench `tools:workbench` | 2 | recipe: Workbench | station of recipes: Trophy board, Insect frame, Insect case, Cut basalt, Cut stone, Setts, Whitewashed stone, Wall flag, Team banner, Great banner, Big chest, Bloomery, Wooden bow, Arrows, Fletched arrows, Cellar bin, Chest, Box for travellers, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Door, Door 2×2, Door 2×3, Gate 3×3, Drying rack, Smokehouse, Plank of driftwood, Compost bin, Blank book, Pumpkin scarecrow, Composite bow, Bone-tipped arrows, Figurine shelf, Fireplace, Forge, Anvil, Bellows, Glass jar, Gold pan of planks, Copper gold pan, Rope with a grappling hook, Greenhouse, Hatch, Hatch 2×2, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Copper hoe, Ice auger, Drum, Gusli, Tusk arch, Copper ring, Kiln, Rowing boat, Drip barrel, Kite, Lantern, Loom, Poncho, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Hide rug, Hide on the wall, Brine tub, Stone bench, Stone table, Stone bed, Dutch stove, Bookcase, Wide bookcase, Wall shelf, Obsidian knife, Obsidian sword, Obsidian mirror, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Potter's wheel, Stone axe, Planks, Deck boards, Copper axe, Bronze axe, Bell, Copper knife, Bronze knife, Red planks, Rocking chair, Canopy bed, Grandfather clock, Canoe, Bronze mirror, Silver mirror, Glass mirror, Copper needle, Bronze needle, Stone pickaxe, Copper pickaxe, Bronze pickaxe, Rain barrel, Rain catcher, Rubber boots, Ball, Scarecrow, Stone scythe, Copper scythe, Bronze scythe, Wooden shovel, Copper shovel, Bronze shovel, Copper sickle, Wall board, Soapstone stove, Bronze spear, Sulphur lantern, Sundial, Stone sword, Copper sword, Bronze sword, Bread in a bowl, Framed flower, Hand quern, Tarred cloak, Straw target, Straw dummy, Watering can, Copper watering can, Plank coop, Frame hive, Dye vat, Slate, Fermenting barrel, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2; tools are mended here |
| Roach `animals:roach` | 2 | fish: Roach | into recipes: Crayfish trap; food |
| Pike `animals:pike` | 2 | fish: Pike | food |
| Salmon `animals:salmon` | 2 | fish: Salmon; by-product: Red roe (cut up a salmon with roe) | food |
| Sockeye in spawning dress `animals:spawning_sockeye` | 2 | fish: Sockeye in spawning dress | food |
| Sockeye with roe `animals:roe_sockeye` | 2 | fish: Sockeye with roe | food |
| Atlantic salmon in spawning dress `animals:spawning_atlantic` | 2 | fish: Atlantic salmon in spawning dress | food |
| Atlantic salmon with roe `animals:roe_atlantic` | 2 | fish: Atlantic salmon with roe | food |
| Pink salmon in spawning dress `animals:spawning_pink` | 2 | fish: Pink salmon in spawning dress | food |
| Pink salmon with roe `animals:roe_pink` | 2 | fish: Pink salmon with roe | food |
| Red roe `animals:salmon_roe` | 3 | recipe: Red roe (cut up a salmon with roe) | into recipes: Salted roe, Bait (from red roe); food |
| Cod `animals:cod` | 2 | fish: Cod | food |
| Parrotfish `animals:parrotfish` | 2 | fish: Parrotfish | food |
| Catfish `animals:catfish` | 2 | fish: Catfish | food |
| Burbot `animals:burbot` | 2 | fish: Burbot | food |
| Tench `animals:tench` | 2 | fish: Tench | food |
| Perch `animals:perch` | 2 | fish: Perch | into recipes: Crayfish trap; food |
| Roast fish `animals:roasted_fish` | 3 | recipe: Roast fish | food; cures |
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
| Cut stone `materials:cut_stone` | 3 | recipe: Cut stone; dig: Cut stone | into recipes: Setts, Whitewashed stone, Stone bench, Stone table, Stone bed, Sundial, Hand quern; block: Cut stone |
| Setts `materials:paving` | 4 | recipe: Setts; dig: Paved road | block: Paved road |
| Whitewashed stone `materials:whitewash` | 4 | recipe: Whitewashed stone; dig: Whitewashed stone | block: Whitewashed stone |
| Wall flag `tools:banner_small` | 7 | recipe: Wall flag | station |
| Team banner `tools:banner` | 7 | recipe: Team banner | station |
| Great banner `tools:banner_large` | 7 | recipe: Great banner | station |
| Big chest `tools:big_chest` | 5 | recipe: Big chest | stores things: 40 slots |
| Bloomery `tools:bloomery` | 5 | recipe: Bloomery | station of recipes: Bloom, Steel ingot; stores things: 6 slots; burns: put out and lit with fuel |
| Wooden bow `tools:wooden_bow` | 5 | recipe: Wooden bow | into recipes: Composite bow; tool: bow |
| Arrow `tools:arrow` | 3 | recipe: Arrows, Fletched arrows, Bone-tipped arrows | into recipes: Wooden bow, Composite bow |
| Cellar bin `tools:cellar_bin` | 5 | recipe: Cellar bin | stores things: 12 slots |
| Chest `tools:chest` | 5 | recipe: Chest | stores things: 16 slots |
| Box for travellers `tools:travel_box` | 5 | recipe: Box for travellers | stores things: 16 slots |
| Bandana `tools:bandana` | 7 | recipe: Bandana | — |
| Hood `tools:hood` | 7 | recipe: Hood | — |
| Linen shirt `tools:linen_shirt` | 7 | recipe: Linen shirt | — |
| Kilt `tools:kilt` | 7 | recipe: Kilt | — |
| Linen trousers `tools:linen_trousers` | 7 | recipe: Linen trousers | — |
| Door `tools:door` | 5 | recipe: Door | station |
| Door 2×2 `tools:door_2x2` | 5 | recipe: Door 2×2 | station |
| Door 2×3 `tools:door_2x3` | 5 | recipe: Door 2×3 | station |
| Gate 3×3 `tools:door_3x3` | 5 | recipe: Gate 3×3 | station |
| Drying rack `tools:drying_rack` | 3 | recipe: Drying rack | station of recipes: Jerky, Leather, Paper, Dried berries, Dried mushrooms, Apple pastila, Berry pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed; stores things: 6 slots |
| Small carcass `animals:small_carcass` | 0 | hunt: Wild cat, Crow, Duck, Fox, Black grouse, Hedgehog, Owl, Hare, Squirrel, Hen, Rooster; spoil: Carcass | into recipes: Raw meat (butcher a small carcass) |
| Carcass `animals:carcass` | 0 | hunt: Bear, Boar, Deer, Wolf | into recipes: Raw meat (butcher a carcass) |
| Raw meat `animals:raw_meat` | 1 | recipe: Raw meat (butcher a small carcass), Raw meat (butcher a carcass) | into recipes: Crayfish trap, Roast meat, Jerky, Salted meat, Smoked meat, Meat stew, Meat stew, Meat in vinegar; food |
| Roast meat `animals:roasted_meat` | 2 | recipe: Roast meat | food; cures |
| Hide `animals:hide` | 1 | by-product: Raw meat (butcher a small carcass), Raw meat (butcher a carcass) | into recipes: Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Drum, Hide rug, Hide on the wall, Bone skates, Iron skates, Snowshoes, Hide tent |
| Bone `animals:bone` | 1 | by-product: Raw meat (butcher a small carcass), Raw meat (butcher a carcass) | mends: Fish spear; into recipes: Bone glue, Composite bow, Bone-tipped arrows, Bone amulet, Fish spear, Bone needle, Bone skates |
| Fat `animals:fat` | 3 | by-product: Raw meat (butcher a carcass) | into recipes: Empty soapstone lamp, Leather, Nettle salve, Tallow candle, Soapstone lamp, Fried eggs |
| Jerky `animals:jerky` | 4 | recipe: Jerky | food; cures |
| Tooth `animals:tooth` | 3 | by-product: Raw meat (butcher a carcass) | into recipes: Tooth necklace |
| Salted meat `animals:salted_meat` | 2 | recipe: Salted meat, Meat in vinegar | food; cures |
| Salted fish `animals:salted_fish` | 3 | recipe: Salted fish, Fish in vinegar | food; cures |
| Smokehouse `animals:smokehouse` | 5 | recipe: Smokehouse | station of recipes: Smoked meat, Smoked fish; stores things: 6 slots; burns: put out and lit with fuel |
| Smoked meat `animals:smoked_meat` | 6 | recipe: Smoked meat | food; cures |
| Smoked fish `animals:smoked_fish` | 6 | recipe: Smoked fish | food; cures |
| Bone glue `materials:bone_glue` | 8 | recipe: Bone glue, Sundew glue | mends: Composite bow; into recipes: Composite bow |
| Leather `materials:leather` | 4 | recipe: Leather | mends: Leather sling; into recipes: Blank book, Canvas backpack, Composite bow, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin |
| Paper `materials:paper` | 4 | recipe: Paper | into recipes: Blank book, Blank notes |
| Dried berries `plants:dried_berries` | 4 | recipe: Dried berries | food |
| Dried mushrooms `plants:dried_mushrooms` | 4 | recipe: Dried mushrooms | food |
| Pastila `plants:pastila` | 4 | recipe: Apple pastila, Berry pastila | food; cures |
| Nettle leaves `plants:nettle_leaves` | 0 | mow: Nettle | into recipes: Nettle salve, Green dye |
| Nettle seeds `plants:nettle_seeds` | 0 | mow: Nettle | grows: Nettle |
| Nettle salve `plants:nettle_salve` | 8 | recipe: Nettle salve | into recipes: Healing balm; cures |
| Pear `plants:pear` | 0 | gather: Pear tree | into recipes: Dried pears, Pear jam; food |
| Pear seeds `plants:pear_seeds` | 0 | gather: Pear tree; eat: Pear | grows: Oak sapling |
| Dried pears `plants:dried_pears` | 4 | recipe: Dried pears | food |
| Plums `plants:plum` | 0 | gather: Plum tree | into recipes: Prunes, Plum jam; food |
| Plum pit `plants:plum_pit` | 0 | gather: Plum tree; eat: Plums | grows: Oak sapling |
| Prunes `plants:prunes` | 4 | recipe: Prunes | food; cures |
| Puffball `plants:puffball` | 0 | mow: Giant puffball | into recipes: Puffball powder; food |
| Puffball spores `plants:puffball_seeds` | 0 | mow: Giant puffball | grows: Giant puffball |
| Puffball powder `plants:puffball_powder` | 4 | recipe: Puffball powder | cures |
| Sundew leaves `plants:sundew` | 0 | mow: Sundew | into recipes: Sundew glue |
| Sundew seeds `plants:sundew_seeds` | 0 | mow: Sundew | grows: Sundew |
| Driftwood `resources:driftwood` | 0 | wash: Sand | into recipes: Plank of driftwood, Wind chime of shells; fuel |
| Seaweed `resources:seaweed` | 0 | wash: Sand | into recipes: Dried seaweed, Compost from seaweed; food |
| Dried seaweed `resources:dried_seaweed` | 4 | recipe: Dried seaweed | food |
| Compost bin `plants:compost_bin` | 5 | recipe: Compost bin | station of recipes: Compost from rot, Compost from seaweed, Compost from grass, Compost from manure, Compost from weeds; stores things: 6 slots |
| Compost `plants:compost` | 6 | recipe: Compost from rot, Compost from seaweed, Compost from grass, Compost from manure, Compost from weeds | — |
| Manure `animals:manure` | 0 | leave: Hen, Rooster | into recipes: Compost from manure |
| Weeds `plants:weeds` | 0 | mow: Weeds | into recipes: Compost from weeds, Fibre from weeds |
| Grass bedding `tools:grass_mat` | 2 | recipe: Grass bedding | station |
| Fur sleeping bag `tools:fur_bedroll` | 4 | recipe: Fur sleeping bag | station |
| Blank book `tools:blank_book` | 7 | recipe: Blank book | — |
| Book `tools:book` | 7 | write: Blank book | — |
| Tallow candle `tools:tallow_candle` | 4 | recipe: Tallow candle | into recipes: Empty pumpkin lantern, Empty ice lantern, Pumpkin lantern, Floating lanterns, Ice lantern, Candlestick; light |
| Pumpkin seeds `plants:pumpkin_seeds` | 0 | mow: Pumpkin, Wild pumpkin, Giant pumpkin | grows: Pumpkin |
| Pumpkin `plants:pumpkin` | 0 | mow: Pumpkin, Giant pumpkin | into recipes: Baked pumpkin, Pumpkin lantern, Pumpkin scarecrow; food |
| Baked pumpkin `plants:baked_pumpkin` | 1 | recipe: Baked pumpkin | food; cures |
| Pumpkin lantern `plants:pumpkin_lantern` | 5 | recipe: Pumpkin lantern; fill: Empty pumpkin lantern | light |
| Empty pumpkin lantern `plants:pumpkin_lantern_empty` | 5 | spoil: Pumpkin lantern | — |
| Pumpkin scarecrow `plants:pumpkin_scarecrow` | 7 | recipe: Pumpkin scarecrow | station |
| Canvas backpack `tools:canvas_backpack` | 7 | recipe: Canvas backpack | — |
| Composite bow `tools:composite_bow` | 9 | recipe: Composite bow | tool: bow |
| Carved hare `tools:figurine_hare` | 4 | recipe: Carved hare | — |
| Carved duck `tools:figurine_duck` | 4 | recipe: Carved duck | — |
| Carved horse `tools:figurine_horse` | 4 | recipe: Carved horse | — |
| Carved figure `tools:figurine_person` | 4 | recipe: Carved figure | — |
| Carved fox `tools:figurine_fox` | 4 | recipe: Carved fox | — |
| Carved deer `tools:figurine_deer` | 4 | recipe: Carved deer | — |
| Carved bear `tools:figurine_bear` | 4 | recipe: Carved bear | — |
| Figurine shelf `tools:figurine_shelf` | 5 | recipe: Figurine shelf | station |
| Fireplace `tools:fireplace` | 5 | recipe: Fireplace | stores things: 5 slots; burns: put out and lit with fuel; stands in for: Campfire |
| Floating lantern `tools:floating_lantern` | 7 | recipe: Floating lanterns | light |
| Forge `tools:forge` | 5 | recipe: Forge | station of recipes: Copper ingot, Glass, Iron ingot, Tin ingot, Glass bottle, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Bronze ingot; stores things: 6 slots; burns: put out and lit with fuel |
| Glass `materials:glass` | 6 | recipe: Glass | into recipes: Glass bottle, Glass jar, Greenhouse, Lantern, Grandfather clock, Glass mirror, Compass, Sulphur lantern, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 |
| Iron ore `materials:iron_ore` | 10 | dig: Iron ore | into recipes: Bloom |
| Bloom `materials:iron_bloom` | 11 | recipe: Bloom | into recipes: Iron ingot |
| Iron ingot `materials:iron_bar` | 12 | recipe: Iron ingot | mends: Iron hoe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword; into recipes: Steel ingot, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Dutch stove, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can |
| Rustwort `materials:rustwort` | 0 | mow: Rustwort | into recipes: Rust dye |
| Rustwort seeds `materials:rustwort_seeds` | 0 | mow: Rustwort | grows: Rustwort |
| Steel ingot `materials:steel_bar` | 13 | recipe: Steel ingot | mends: Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword; into recipes: Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword |
| Tin ore `materials:tin_ore` | 7 | dig: Tin ore | into recipes: Tin ingot |
| Tin ingot `materials:tin_bar` | 8 | recipe: Tin ingot | into recipes: Bronze ingot |
| Tinwort `materials:tinwort` | 0 | mow: Tinwort | into recipes: Slate dye |
| Tinwort seeds `materials:tinwort_seeds` | 0 | mow: Tinwort | grows: Tinwort |
| Bottle with a message `resources:message_bottle` | 0 | wash: Sand | — |
| Glass bottle `resources:glass_bottle` | 0 | open: Bottle with a message; empty: Bottle of water; recipe: Glass bottle | into recipes: Bottle for a message |
| Bottle of water `resources:glass_bottle_full` | 0 | fill: Glass bottle | — |
| Traveller's note `resources:traveller_note` | 0 | open: Bottle with a message | — |
| Sheet of notes `resources:sea_tune` | 0 | open: Bottle with a message | — |
| Piece of a map `resources:treasure_map` | 0 | open: Bottle with a message | — |
| Traveller's chest `resources:treasure_box` | 0 | treasure: Piece of a map | stores things: 4 slots |
| Bottle for a message `resources:post_bottle` | 1 | recipe: Bottle for a message | stores things: 2 slots |
| Bottle with a message `resources:sealed_bottle` | 1 | cast: Bottle for a message | — |
| Anvil `tools:anvil` | 13 | recipe: Anvil | station of recipes: Gold block, Platinum block, Silver block, Iron hoe, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Compass, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Iron watering can, Pearl ring |
| Gold ore `materials:gold_ore` | 10 | dig: Gold ore | into recipes: Gold ingot |
| Gold ingot `materials:gold_bar` | 6 | recipe: Gold bar from grains, Gold ingot | into recipes: Gold block, Gold ring, Gold circlet, Gold goblet |
| Gold block `materials:gold_block` | 14 | recipe: Gold block; dig: Gold block | block: Gold block |
| Goldbloom `materials:goldbloom` | 0 | mow: Goldbloom | into recipes: Gold dye |
| Goldbloom seeds `materials:goldbloom_seeds` | 0 | mow: Goldbloom | grows: Goldbloom |
| Platinum ore `materials:platinum_ore` | 10 | dig: Platinum ore | into recipes: Platinum ingot |
| Platinum ingot `materials:platinum_bar` | 11 | recipe: Platinum ingot | into recipes: Platinum block |
| Platinum block `materials:platinum_block` | 14 | recipe: Platinum block; dig: Platinum block | block: Platinum block |
| Silver ore `materials:silver_ore` | 10 | dig: Silver ore | into recipes: Silver ingot |
| Silver ingot `materials:silver_bar` | 11 | recipe: Silver ingot | into recipes: Silver block, Silver mirror, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring |
| Silver block `materials:silver_block` | 14 | recipe: Silver block; dig: Silver block | block: Silver block |
| Silverweed `materials:silverweed` | 0 | mow: Silverweed | into recipes: Silver dye |
| Silverweed seeds `materials:silverweed_seeds` | 0 | mow: Silverweed | grows: Silverweed |
| Bellows `tools:bellows` | 5 | recipe: Bellows | station |
| Mushroom lamp `tools:glow_lamp` | 8 | recipe: Mushroom lamp | light |
| Glass jar `tools:glow_lamp_empty` | 7 | recipe: Glass jar; spoil: Mushroom lamp, Fireflies in a jar | into recipes: Mushroom lamp |
| Fireflies in a jar `tools:firefly_jar` | 7 | fill: Glass jar | light |
| Gold pan `tools:gold_pan` | 4 | recipe: Gold pan, Gold pan of planks | tool: gold pan |
| Copper gold pan `tools:copper_gold_pan` | 7 | recipe: Copper gold pan | tool: gold pan |
| Grains of gold `tools:gold_grain` | 4 | pan | into recipes: Gold bar from grains |
| Rope with a grappling hook `tools:grapple` | 7 | recipe: Rope with a grappling hook | — |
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
| Ice lantern `tools:ice_lantern` | 5 | recipe: Ice lantern; fill: Empty ice lantern | light |
| Empty ice lantern `tools:ice_lantern_empty` | 5 | spoil: Ice lantern | — |
| Ice swan `tools:ice_swan` | 3 | recipe: Ice swan | station |
| Ice mammoth `tools:ice_mammoth` | 3 | recipe: Ice mammoth | station |
| Ice deer `tools:ice_deer` | 3 | recipe: Ice deer | station |
| Berry ice `tools:berry_ice` | 3 | recipe: Berry ice | food |
| Ice pick `tools:ice_pick` | 2 | recipe: Ice pick | tool: ice pick |
| Ice auger `tools:ice_auger` | 7 | recipe: Ice auger | tool: ice pick |
| Winter rod `tools:winter_rod` | 2 | recipe: Winter rod | tool: fishing rod |
| Pipe `tools:pipe` | 3 | recipe: Pipe | — |
| Drum `tools:drum` | 5 | recipe: Drum | — |
| Gusli `tools:gusli` | 5 | recipe: Gusli | — |
| Ivory mammoth `tools:ivory_mammoth` | 15 | recipe: Ivory mammoth | — |
| Ivory seal `tools:ivory_seal` | 15 | recipe: Ivory seal | — |
| Ivory owl `tools:ivory_owl` | 15 | recipe: Ivory owl | — |
| Tusk arch `tools:tusk_arch` | 15 | recipe: Tusk arch | station |
| Ivory-handled axe `tools:ivory_axe` | 15 | recipe: Ivory-handled axe | tool: axe |
| Ivory-handled pickaxe `tools:ivory_pickaxe` | 15 | recipe: Ivory-handled pickaxe | tool: pickaxe |
| Ivory-handled shovel `tools:ivory_shovel` | 15 | recipe: Ivory-handled shovel | tool: shovel |
| Ivory-handled knife `tools:ivory_knife` | 15 | recipe: Ivory-handled knife | tool: knife |
| Ivory-handled sword `tools:ivory_sword` | 15 | recipe: Ivory-handled sword | tool: sword |
| Ivory flute `tools:ivory_flute` | 15 | recipe: Ivory flute | — |
| Shell beads `tools:shell_beads` | 3 | recipe: Shell beads | — |
| Tooth necklace `tools:tooth_necklace` | 4 | recipe: Tooth necklace | — |
| Bone amulet `tools:bone_amulet` | 3 | recipe: Bone amulet | — |
| Braided bracelet `tools:bracelet` | 2 | recipe: Braided bracelet | — |
| Copper ring `tools:copper_ring` | 7 | recipe: Copper ring | — |
| Feather ornament `tools:hair_feather` | 2 | recipe: Feather ornament | — |
| Kiln `tools:kiln` | 3 | recipe: Kiln | station of recipes: Brick, Charcoal, Tar, Clay pot, Crucible, Oil lamp, Jug, Mugs, Flatbread, Poppy-seed roll, Honey gingerbread, Roof tiles, Green roof tiles; stores things: 6 slots; burns: put out and lit with fuel |
| Tar `materials:tar` | 8 | recipe: Tar | into recipes: Rowing boat, Drip barrel, Lantern, Canoe, Tar torch, Tarred cloak; fuel |
| Raft `tools:raft` | 4 | recipe: Raft | — |
| Rowing boat `tools:boat` | 9 | recipe: Rowing boat | — |
| Drip barrel `tools:drip_barrel` | 9 | recipe: Drip barrel | station |
| Kite `tools:kite` | 7 | recipe: Kite | — |
| Lantern `tools:lantern` | 9 | recipe: Lantern; fill: Empty lantern | light |
| Empty lantern `tools:lantern_empty` | 9 | spoil: Lantern | — |
| Leather bag `tools:leather_bag` | 5 | recipe: Leather bag | — |
| Leather sling `tools:leather_sling` | 5 | recipe: Leather sling | tool: sling |
| Fish spear `tools:bone_leister` | 2 | recipe: Fish spear | tool: fish spear |
| Loom `tools:loom` | 5 | recipe: Loom | station of recipes: Coarse cloth, Cloth from yarn, Linen cloth, Rug, Little rug, Wide rug, Large rug, Runner rug |
| Hare fluff `animals:rabbit_fluff` | 0 | shear: Hare | into recipes: Fluffy yarn |
| Fluffy yarn `animals:wool_yarn` | 1 | recipe: Fluffy yarn | into recipes: Cloth from yarn, Poncho |
| Poncho `animals:poncho` | 4 | recipe: Poncho | — |
| Flax seeds `plants:flax_seeds` | 0 | mow: Flax, Steppe flax, Flax | grows: Flax |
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
| Pillow `tools:pillow` | 7 | recipe: Pillow, Kapok pillow | station |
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
| Feather bed `tools:feather_bed` | 7 | recipe: Feather bed | into recipes: Canopy bed; station |
| Swimming vest `tools:swim_vest` | 7 | recipe: Swimming vest | — |
| Blank note `tools:blank_note` | 5 | recipe: Blank notes | — |
| Note `tools:note` | 5 | write: Blank note | station |
| Obsidian knife `tools:obsidian_knife` | 15 | recipe: Obsidian knife | tool: knife |
| Obsidian sword `tools:obsidian_sword` | 15 | recipe: Obsidian sword | tool: sword |
| Obsidian mirror `tools:mirror_obsidian` | 15 | recipe: Obsidian mirror | station |
| Small canvas `tools:canvas_small` | 7 | recipe: Small canvas | station |
| Wide canvas `tools:canvas_wide` | 7 | recipe: Wide canvas | station |
| Tall canvas `tools:canvas_tall` | 7 | recipe: Tall canvas | station |
| Large canvas `tools:canvas_large` | 7 | recipe: Large canvas | station |
| Tiny canvas `tools:canvas_mini` | 7 | recipe: Tiny canvas | station |
| Strip canvas `tools:canvas_mini_wide` | 7 | recipe: Strip canvas | station |
| Narrow canvas `tools:canvas_mini_tall` | 7 | recipe: Narrow canvas | station |
| Potter's wheel `tools:potters_wheel` | 5 | recipe: Potter's wheel | station of recipes: Raw pot, Raw crucible, Raw oil lamp |
| Raw pot `tools:raw_pot` | 6 | recipe: Raw pot | into recipes: Clay pot, Jug, Mugs |
| Clay pot `tools:pot` | 7 | recipe: Clay pot; empty: Wilted flowers | into recipes: Vase with a bouquet, Vase of flowers, Smoker; tool: clay pot |
| Raw crucible `materials:raw_crucible` | 6 | recipe: Raw crucible | into recipes: Crucible |
| Crucible `materials:crucible` | 7 | recipe: Crucible | tool: crucible |
| Bronze ingot `materials:bronze_bar` | 9 | recipe: Bronze ingot | mends: Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword; into recipes: Bronze axe, Bell, Bronze knife, Grandfather clock, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword |
| Stone axe `tools:stone_axe` | 3 | recipe: Stone axe | tool: axe |
| Copper axe `tools:copper_axe` | 7 | recipe: Copper axe | tool: axe |
| Bronze axe `tools:bronze_axe` | 10 | recipe: Bronze axe | tool: axe |
| Iron axe `tools:iron_axe` | 14 | recipe: Iron axe | tool: axe |
| Steel axe `tools:steel_axe` | 14 | recipe: Steel axe | tool: axe |
| Bell `tools:bell` | 10 | recipe: Bell | station |
| Flint knife `tools:flint_knife` | 2 | recipe: Flint knife | tool: knife |
| Copper knife `tools:copper_knife` | 7 | recipe: Copper knife | tool: knife |
| Bronze knife `tools:bronze_knife` | 10 | recipe: Bronze knife | tool: knife |
| Iron knife `tools:iron_knife` | 14 | recipe: Iron knife | tool: knife |
| Steel knife `tools:steel_knife` | 14 | recipe: Steel knife | tool: knife |
| Red planks `tools:mahogany_planks` | 15 | recipe: Red planks | into recipes: Rocking chair, Canopy bed, Grandfather clock, Canoe |
| Rocking chair `tools:rocking_chair` | 16 | recipe: Rocking chair | station |
| Canopy bed `tools:canopy_bed` | 16 | recipe: Canopy bed | station |
| Grandfather clock `tools:tall_clock` | 16 | recipe: Grandfather clock | station |
| Canoe `tools:canoe` | 16 | recipe: Canoe | — |
| Bronze mirror `tools:mirror_bronze` | 10 | recipe: Bronze mirror | station |
| Silver mirror `tools:mirror_silver` | 12 | recipe: Silver mirror | station |
| Glass mirror `tools:mirror_glass` | 7 | recipe: Glass mirror | station |
| Bone needle `tools:bone_needle` | 3 | recipe: Bone needle | into recipes: Water compass (needle); tool: bone needle |
| Copper needle `tools:copper_needle` | 7 | recipe: Copper needle | tool: bone needle |
| Bronze needle `tools:bronze_needle` | 10 | recipe: Bronze needle | tool: bone needle |
| Iron needle `tools:iron_needle` | 14 | recipe: Iron needle | into recipes: Compass; tool: bone needle |
| Steel needle `tools:steel_needle` | 14 | recipe: Steel needle | tool: bone needle |
| Compass `tools:compass` | 15 | recipe: Compass | — |
| Water compass `tools:water_compass` | 4 | recipe: Water compass, Water compass (needle) | — |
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
| Rock crystal pendant `tools:crystal_pendant` | 14 | recipe: Rock crystal pendant | — |
| Gold goblet `tools:gold_goblet` | 14 | recipe: Gold goblet | — |
| Silver goblet `tools:silver_goblet` | 14 | recipe: Silver goblet | — |
| Rain barrel `tools:rain_barrel` | 5 | recipe: Rain barrel | station |
| Rain catcher `tools:rain_catcher` | 5 | recipe: Rain catcher | station |
| Sap cup `tools:latex_cup` | 3 | recipe: Sap cup from a coconut, Sap cup | station; set down with in the bag: knife |
| Rubber `tools:rubber` | 4 | recipe: Rubber | into recipes: Rubber boots, Ball |
| Rubber boots `tools:rubber_boots` | 7 | recipe: Rubber boots | — |
| Ball `tools:rubber_ball` | 5 | recipe: Ball | station |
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
| Soapstone stove `tools:soapstone_stove` | 15 | recipe: Soapstone stove | station; burns: put out and lit with fuel |
| Soapstone lamp `tools:soapstone_lamp` | 15 | recipe: Soapstone lamp; fill: Empty soapstone lamp | light |
| Empty soapstone lamp `tools:soapstone_lamp_empty` | 15 | spoil: Soapstone lamp | — |
| Flint spear `tools:flint_spear` | 2 | recipe: Flint spear | tool: spear |
| Bronze spear `tools:bronze_spear` | 10 | recipe: Bronze spear | tool: spear |
| Iron spear `tools:iron_spear` | 14 | recipe: Iron spear | tool: spear |
| Sulphur torch `tools:sulfur_torch` | 15 | recipe: Sulphur torch | light |
| Sulphur lantern `tools:sulfur_lantern` | 15 | recipe: Sulphur lantern; fill: Empty sulphur lantern | light |
| Empty sulphur lantern `tools:sulfur_lantern_empty` | 15 | spoil: Sulphur lantern | — |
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
| Wild flowers `plants:wild_flowers` | 0 | mow: Red tulip, Yellow tulip, White tulip, Pink tulip, Poppy, Steppe flax, Daisy, Steppe sage, Adonis, Flowers, Yellow flowers, White flowers, Red flowers, Pink flowers, Orange flowers, Violet flowers, Blue flowers | into recipes: Bouquet, Wreath of wild flowers |
| Bouquet `plants:bouquet` | 1 | recipe: Bouquet | into recipes: Vase with a bouquet |
| Wreath of wild flowers `plants:wild_wreath` | 1 | recipe: Wreath of wild flowers | — |
| Seed `plants:grain` | 0 | mow: Ears, Wheat | feeds_on: Hen, Rooster, Chick, Duck; into recipes: Flour, Flour on the quern, Beer wort; grows: Wheat |
| Flour `plants:flour` | 1 | recipe: Flour, Flour on the quern, Acorn flour | into recipes: Flatbread, Poppy-seed roll, Honey gingerbread |
| Flatbread `plants:flatbread` | 4 | recipe: Flatbread | feeds_on: Duck; into recipes: Bread in a bowl, Flatbread with roe, Kvass wort; food; cures |
| Salted roe `animals:salted_roe` | 4 | recipe: Salted roe | into recipes: Flatbread with roe; food; cures |
| Flatbread with roe `animals:roe_flatbread` | 5 | recipe: Flatbread with roe | food; cures |
| Evening primrose flowers `plants:evening_primrose` | 0 | mow: Evening primrose | into recipes: Primrose tea, Flower wreath, Framed flower, Vase of flowers, Yellow dye |
| Primrose tea `plants:primrose_tea` | 8 | recipe: Primrose tea | — |
| Flower wreath `plants:flower_wreath` | 1 | recipe: Flower wreath | — |
| Framed flower `plants:flower_frame` | 5 | recipe: Framed flower | station |
| Evening primrose seeds `plants:evening_primrose_seeds` | 0 | mow: Evening primrose | grows: Evening primrose |
| Poppy-seed roll `plants:poppy_bun` | 4 | recipe: Poppy-seed roll | food; cures |
| Hand quern `plants:quern` | 5 | recipe: Hand quern | station of recipes: Flour on the quern, Acorn flour, Sunflower oil |
| Sunflower seeds `plants:sunflower_seeds` | 0 | mow: Sunflower, Wild sunflower, Giant sunflower | feeds_on: Hen, Rooster, Chick; into recipes: Roasted seeds, Sunflower oil; grows: Sunflower; food |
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
| Copper watering can `tools:copper_watering_can` | 7 | recipe: Copper watering can; empty: Copper watering can with water | — |
| Copper watering can with water `tools:copper_watering_can_full` | 7 | fill: Copper watering can | tool: watering can with water |
| Iron watering can `tools:iron_watering_can` | 14 | recipe: Iron watering can; empty: Iron watering can with water | — |
| Iron watering can with water `tools:iron_watering_can_full` | 14 | fill: Iron watering can | tool: watering can with water |
| Waterskin `tools:waterskin` | 5 | recipe: Waterskin; empty: Waterskin with water; by-product: Boiled egg, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Kvass wort, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Golden root tea, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup | into recipes: Waterskin with water (melt snow in a pot) |
| Waterskin with water `tools:waterskin_full` | 5 | fill: Waterskin; recipe: Waterskin with water (boil sea water), Waterskin with water (boil sea water in a pot), Waterskin with water (melt snow in a pot) | into recipes: Boiled egg, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Kvass wort, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Golden root tea, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup |
| Waterskin with sea water `tools:waterskin_sea` | 5 | fill: Waterskin | into recipes: Waterskin with water (boil sea water), Waterskin with water (boil sea water in a pot) |
| Egg `animals:egg` | 0 | lay: Hen | into recipes: Boiled egg, Fried eggs, Mushroom omelette; food |
| Boiled egg `animals:boiled_egg` | 8 | recipe: Boiled egg | food; cures |
| Fried eggs `animals:fried_eggs` | 8 | recipe: Fried eggs | food; cures |
| Mushroom omelette `animals:omelette` | 8 | recipe: Mushroom omelette | food; cures |
| Live hen `animals:live_hen` | 0 | trap: Hen | — |
| Live rooster `animals:live_rooster` | 0 | trap: Rooster | — |
| Live chick `animals:live_chick` | 0 | trap: Chick | — |
| Nest `animals:nest` | 5 | recipe: Nest | stores things: 1 slots |
| Wicker coop `animals:coop_hut` | 1 | recipe: Wicker coop | stores things: 2 slots |
| Plank coop `animals:coop_house` | 5 | recipe: Plank coop | stores things: 4 slots |
| Clam `animals:clam` | 0 | dig: Sand | into recipes: Baked shellfish (clams), Shellfish chowder (clams); food |
| Pearl mussel `animals:mussel` | 0 | dig: Sand | into recipes: Baked shellfish (mussels), Shellfish chowder (mussels), Bait (from a mussel); food |
| Baked shellfish `animals:baked_clams` | 1 | recipe: Baked shellfish (clams), Baked shellfish (mussels) | food; cures |
| Shellfish chowder `animals:clam_chowder` | 8 | recipe: Shellfish chowder (clams), Shellfish chowder (mussels) | food; cures |
| Pearl `animals:pearl` | 1 | by-product: Baked shellfish (mussels), Shellfish chowder (mussels), Bait (from a mussel) | into recipes: Pearl necklace, Pearl ring |
| Pearl necklace `animals:pearl_necklace` | 3 | recipe: Pearl necklace | — |
| Pearl ring `animals:pearl_ring` | 14 | recipe: Pearl ring | — |
| Meat stew `animals:meat_stew` | 8 | recipe: Meat stew | food; cures |
| Fish soup `animals:fish_soup` | 8 | recipe: Fish soup | food; cures |
| Log hive `plants:log_hive` | 5 | recipe: Log hive | stores things: 6 slots |
| Frame hive `plants:frame_hive` | 5 | recipe: Frame hive | stores things: 10 slots |
| Bee colony `plants:bee_colony` | 5 | hive: Log hive, Frame hive | lives_in: Log hive, Frame hive |
| Honeycomb `plants:honeycomb` | 5 | hive: Log hive, Frame hive | into recipes: Honey and wax; food; cures |
| Honey `plants:honey` | 6 | recipe: Honey and wax | into recipes: Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam; food; cures |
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
| Pear jam `plants:pear_jam` | 8 | recipe: Pear jam | food; cures |
| Plum jam `plants:plum_jam` | 8 | recipe: Plum jam | food; cures |
| Mead wort `plants:mead_wort` | 7 | recipe: Mead wort | — |
| Mead `plants:mead` | 7 | ferment: Mead wort | food |
| Honey gingerbread `plants:honey_gingerbread` | 7 | recipe: Honey gingerbread | food; cures |
| Cocoa beans `plants:cocoa_beans` | 1 | recipe: Cocoa beans | into recipes: Hot cocoa, Chocolate |
| Hot cocoa `plants:hot_cocoa` | 8 | recipe: Hot cocoa | food |
| Chocolate `plants:chocolate` | 8 | recipe: Chocolate | food |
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
| Vinegar `plants:vinegar` | 5 | ferment: Cider | into recipes: Pickled mushrooms, Meat in vinegar, Fish in vinegar |
| Pickled mushrooms `plants:pickled_mushrooms` | 6 | recipe: Pickled mushrooms | food |
| Cabbage in brine `plants:brined_cabbage` | 1 | recipe: Cabbage in brine | — |
| Sauerkraut `plants:sauerkraut` | 5 | ferment: Cabbage in brine | food; cures |
| Beet in brine `plants:brined_beet` | 1 | recipe: Beet in brine | — |
| Sour beet `plants:sour_beet` | 5 | ferment: Beet in brine | food; cures |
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
| Golden root tea `plants:golden_root_tea` | 15 | recipe: Golden root tea | — |
| Cloudberry jam `plants:cloudberry_jam` | 8 | recipe: Cloudberry jam | food; cures |
| Blue-green dye `plants:dye_teal` | 8 | recipe: Blue-green dye | — |
| Rust dye `plants:dye_rust` | 8 | recipe: Rust dye | — |
| Slate dye `plants:dye_slate` | 8 | recipe: Slate dye | — |
| Silver dye `plants:dye_silver` | 8 | recipe: Silver dye | — |
| Gold dye `plants:dye_gold` | 8 | recipe: Gold dye | — |
| Rose hip `plants:rosehip` | 0 | gather: Rose hip | food |
| Frosted rose hips `plants:rosehip_frosted` | 0 | spoil: Rose hip | food |
| Rose hip bush `plants:rosehip_bush` | 5 | dig out: Rose hip | plants: Rose hip |
| Rosehip tea `plants:rosehip_tea` | 8 | recipe: Rosehip tea | cures |
| Vegetable stew `plants:vegetable_stew` | 8 | recipe: Vegetable stew | food; cures |
| Mushroom stew `plants:mushroom_stew` | 8 | recipe: Mushroom stew | food; cures |
| Shchi `plants:shchi` | 8 | recipe: Shchi | food; cures |
| Borscht `plants:borscht` | 8 | recipe: Borscht | food; cures |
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
| Brick `materials:brick` | Bloomery, Fireplace, Forge, Dutch stove | Bloomery, Fireplace, Forge, Dutch stove, Bloom, Steel ingot, Copper ingot, Glass, Gold ingot, Tin ingot, Bronze ingot, Platinum ingot, Silver ingot, Iron ingot, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Lantern, Compass, Sulphur lantern, Glass jar, Greenhouse, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Grandfather clock, Gold block, Gold ring, Gold circlet, Gold goblet, Bronze axe, Bell, Bronze knife, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Obsidian, Mammoth tusk, Tin ore, Copper watering can with water, Empty lantern, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Mushroom lamp, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Red planks, Cut basalt, Soapstone lamp, Soapstone stove, Sulphur torch, Golden root tea, Empty soapstone lamp, Rocking chair, Canopy bed, Canoe |
| Charcoal `materials:charcoal` | Snowman, Copper ingot, Glass, Bloom, Iron ingot, Steel ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Blank notes, Bronze ingot, Black dye | Snowman, Copper ingot, Glass, Blank note, Gold ingot, Black dye, Tin ingot, Bronze ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Note, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Lantern, Compass, Sulphur lantern, Glass jar, Greenhouse, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Grandfather clock, Gold block, Gold ring, Gold circlet, Gold goblet, Bronze axe, Bell, Bronze knife, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Anvil, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Tin ore, Copper watering can with water, Empty lantern, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Obsidian, Mammoth tusk, Mushroom lamp, Red planks, Cut basalt, Soapstone lamp, Soapstone stove, Sulphur torch, Golden root tea, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Empty soapstone lamp, Rocking chair, Canopy bed, Canoe |
| Cloth `materials:cloth` | Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Pumpkin scarecrow, Canvas backpack, Floating lanterns, Kite, Bed, Rug, Pillow, Stone bed, Iron chair, Iron bed, Feather bed, Kapok pillow, Swimming vest, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Canopy bed, Rubber boots, Scarecrow, Sulphur torch, Tar torch, Tarred cloak, Canvas tent, Little rug, Wide rug, Large rug, Runner rug | Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Pumpkin scarecrow, Canvas backpack, Floating lantern, Kite, Bed, Rug, Pillow, Stone bed, Feather bed, Swimming vest, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Rubber boots, Scarecrow, Canvas tent, Little rug, Wide rug, Large rug, Runner rug, Tar torch, Tarred cloak, Iron chair, Iron bed, Sulphur torch, Canopy bed, Book, Rug, Little rug, Wide rug, Large rug, Runner rug |
| Copper ingot `materials:copper_bar` | Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Lantern, Bronze ingot, Copper axe, Copper knife, Copper needle, Compass, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sulphur lantern, Sundial, Copper sword, Copper watering can, Wind chime | Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Lantern, Bronze ingot, Compass, Sulphur lantern, Tin ore, Copper watering can with water, Empty lantern, Empty sulphur lantern, Bronze axe, Bell, Bronze knife, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Grandfather clock, Tin ingot, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Platinum ingot, Silver ingot, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Steel ingot, Anvil, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Mahogany log, Basalt, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Obsidian, Mammoth tusk, Gold block, Gold ring, Gold circlet, Gold goblet, Red planks, Cut basalt, Soapstone lamp, Soapstone stove, Sulphur torch, Golden root tea, Empty soapstone lamp, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Rocking chair, Canopy bed, Canoe |
| Planks `materials:planks` | Coral on a stand, Feeder, Weather vane, Trophy board, Insect frame, Insect case, Wall flag, Big chest, Wooden bow, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Pumpkin scarecrow, Figurine shelf, Bellows, Gold pan of planks, Greenhouse, Hatch, Hatch 2×2, Copper hoe, Iron hoe, Ice auger, Drum, Gusli, Rowing boat, Drip barrel, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Obsidian sword, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Potter's wheel, Deck boards, Copper axe, Bronze axe, Iron axe, Steel axe, Bell, Copper knife, Bronze knife, Iron knife, Steel knife, Glass mirror, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Rain barrel, Scarecrow, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Sign, Signpost, Wall board, Bronze spear, Iron spear, Copper sword, Bronze sword, Iron sword, Steel sword, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Log hive, Frame hive, Dye vat, Fermenting barrel, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | Coral on a stand, Feeder, Weather vane, Trophy board, Insect frame, Insect case, Big chest, Wooden bow, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Figurine shelf, Bellows, Hatch, Hatch 2×2, Drum, Gusli, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Deck boards, Rain barrel, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Log hive, Frame hive, Fermenting barrel, Well, Bucket, Wall flag, Pumpkin scarecrow, Greenhouse, Copper hoe, Ice auger, Bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Copper axe, Copper knife, Glass mirror, Copper pickaxe, Scarecrow, Copper scythe, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Drip barrel, Bronze axe, Bell, Bronze knife, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Obsidian sword, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Madder root, Watering can with water, Bucket of water, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Soapstone, Sulphur, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Composite bow, Honeycomb, Bee colony, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Kvass, Mead, Beer, Smoked meat, Smoked fish, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Sunflower oil, Tin ingot, Bloom, Platinum ingot, Silver ingot, Red planks, Cut basalt, Soapstone lamp, Soapstone stove, Sulphur torch, Sulphur lantern, Obsidian knife, Obsidian mirror, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Golden root tea, Rug, Little rug, Wide rug, Large rug, Runner rug, Honey, Beeswax, Pickled mushrooms, Empty soapstone lamp, Empty sulphur lantern, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Canvas backpack, Floating lantern, Kite, Pillow, Stone bed, Feather bed, Swimming vest, Rubber boots, Canvas tent, Tar torch, Tarred cloak, Iron chair, Iron bed, Canopy bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Bronze ingot, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Rocking chair, Grandfather clock, Canoe, Book, Oil lamp, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Wax candle, Vase of flowers, Smoker, Bronze mirror, Bronze needle, Steel ingot, Anvil, Dutch stove, Safe, Iron needle, Iron sickle, Iron skates, Candlestick, Iron watering can, Roasted acorns, Bone glue, Nettle salve, Tar, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Healing balm, Wilted flowers, Iron watering can with water, Steel needle, Compass, Lantern, Green roof tiles, Gold block, Gold ring, Gold circlet, Gold goblet, Empty lantern |
| Blueberry `plants:blueberry` | Blueberry jam, Violet dye | Blueberry jam, Violet dye |
| Beet `plants:beet` | Beet in brine, Borscht | Beet in brine, Borscht, Sour beet |
| Cabbage `plants:cabbage` | Cabbage in brine, Shchi, Borscht | Cabbage in brine, Shchi, Borscht, Sauerkraut |
| Carrot `plants:carrot` | Snowman, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Carrot in brine, Vegetable stew, Crayfish soup | Carrot in brine, Snowman, Shellfish chowder, Meat stew, Fish soup, Vegetable stew, Crayfish soup, Sour carrot |
| Onion `plants:onion` | Meat stew, Shchi, Borscht | Shchi, Borscht |
| Potato `plants:potato` | Baked potato, Shchi, Borscht | Baked potato, Shchi, Borscht |
| Raspberry `plants:raspberry` | Raspberry jam, Pink dye of raspberries | Raspberry jam |
| Turnip `plants:turnip` | Meat stew, Turnip in brine, Vegetable stew, Mushroom stew | Turnip in brine, Meat stew, Vegetable stew, Mushroom stew, Sour turnip |
| Rock crystal `resources:crystal` | Rock crystal pendant, Gold circlet | Rock crystal pendant, Gold circlet |
| Fiber `resources:fiber` | Cord, Bandage, Campfire, Woven hat, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Sling, Torch, Woven pouch, Arrows, Paper, Compost from grass, Compost from manure, Grass bedding, Tallow candle, Pumpkin scarecrow, Bone-tipped arrows, Scarecrow, Bouquet, Wreath of wild flowers, Flower wreath, Straw target, Straw dummy, Nest, Wicker coop, Plank coop, Smoker, Wax candle | Cord, Bandage, Woven hat, Bouquet, Wreath of wild flowers, Flower wreath, Campfire, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Sling, Torch, Woven pouch, Grass bedding, Wicker coop, Arrow, Paper, Tallow candle, Straw target, Straw dummy, Nest, Plank coop, Pumpkin scarecrow, Scarecrow, Smoker, Wax candle, Ash, Spruce wreath, Spruce garland, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Bird snare, Live trap, Workbench, Insect net, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Fish spear, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Hide tent, Crayfish trap, Wind chime, Coral beads, Coral pendant, Drying rack, Shell beads, Bone amulet, Hide on the wall, Stone axe, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Pearl necklace, Fur sleeping bag, Fur hat, Tooth necklace, Boundary post, Weather vane, Trophy board, Insect case, Big chest, Wooden bow, Smokehouse, Compost bin, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Drum, Gusli, Raft, Leather bag, Leather sling, Loom, Barrel, Brine tub, Wall shelf, Rain barrel, Rain catcher, Watering can, Waterskin, Log hive, Frame hive, Fermenting barrel, Well, Bucket, Cloth, Wall flag, Team banner, Great banner, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Glass jar, Rope with a grappling hook, Greenhouse, Kite, Swimming vest, Canvas tent, Dye vat, Drip barrel, Tarred cloak, Bell, Rock crystal pendant, Obsidian knife, Obsidian sword, Poultice, Vase of flowers, Blank note, Blank book, Pumpkin lantern, Ice lantern, Floating lantern, Candlestick, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Copper ore, Rock crystal, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Lodestone, Crayfish, Log, Watering can with water, Waterskin with water, Waterskin with sea water, Bucket of water, Fireflies in a jar, Wilted flowers, Grey dye, Note, Book, Empty pumpkin lantern, Empty ice lantern, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Composite bow, Honeycomb, Bee colony, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Kvass, Mead, Beer, Bandana, Bed, Rug, Pillow, Stone bed, Feather bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Rubber boots, Little rug, Wide rug, Large rug, Runner rug, Tar torch, Iron chair, Iron bed, Sulphur torch, Canopy bed, Mushroom lamp, Cut stone, Kiln, Hide rug, Slate, Setts, Whitewashed stone, Planks, Poncho, Stone bench, Stone table, Insect frame, Bloomery, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Figurine shelf, Fireplace, Forge, Hatch, Hatch 2×2, Table, Stool, Cupboard, Wide cupboard, Chair, Bench, Bookcase, Wide bookcase, Potter's wheel, Deck boards, Wooden shovel, Wall board, Bread in a bowl, Framed flower, Hand quern, Ball, Copper gold pan, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Glass mirror, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Bronze axe, Bronze knife, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Silver mirror, Anvil, Dutch stove, Cut basalt, Tusk arch, Obsidian mirror, Red planks, Soapstone stove, Sulphur lantern, Rocking chair, Grandfather clock, Canoe, Fat, Tooth, Pipe, Bone needle, Sap cup, Rubber tree sap, Red roe, Ice swan, Ice deer, Ice mammoth, Coral on a stand, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Water compass, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Soapstone lamp, Copper ingot, Gold circlet, Berry ice, White dye, Boiled crayfish, Crayfish soup, Jerky, Leather, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Feeder, Waterer, Log wall, Charcoal, Tar, Smoked meat, Smoked fish, Compost, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Golden root tea, Rug, Little rug, Wide rug, Large rug, Runner rug, Roast fish, Salted fish, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Madder root, Tin ore, Copper watering can with water, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Empty sulphur lantern, Empty soapstone lamp, Honey, Beeswax, Pickled mushrooms, Sign, Signpost, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Nettle salve, Fried eggs, Rubber, Salted roe, Grains of gold, Bronze ingot, Compass, Healing balm, Snowman, Glass, Gold ingot, Tin ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Green roof tiles, Brick, Flatbread, Poppy-seed roll, Roof tiles, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Honey gingerbread, Mahogany log, Basalt, Soapstone, Sulphur, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold goblet, Silver goblet, Iron sickle, Iron skates, Iron watering can, Pearl ring, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Chocolate, Cloudberry jam, Oil lamp, Iron watering can with water, Flatbread with roe, Roasted acorns, Bone glue, Primrose tea, Mushroom omelette |
| Cord `materials:cord` | Coral beads, Coral pendant, Spruce wreath, Spruce garland, Boundary post, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Weather vane, Woven pouch, Workbench, Trophy board, Insect net, Insect case, Wall flag, Team banner, Great banner, Big chest, Wooden bow, Hood, Linen shirt, Kilt, Linen trousers, Drying rack, Smokehouse, Compost bin, Grass bedding, Fur sleeping bag, Canvas backpack, Bellows, Glass jar, Rope with a grappling hook, Greenhouse, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Stone hoe, Ice pick, Winter rod, Drum, Gusli, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Raft, Drip barrel, Kite, Leather bag, Leather sling, Fish spear, Loom, Coarse cloth, Barrel, Hide on the wall, Brine tub, Door wreath, Wall shelf, Swimming vest, Obsidian knife, Obsidian sword, Stone axe, Bell, Flint knife, Stone pickaxe, Wooden pickaxe, Amber pendant, Rock crystal pendant, Rain barrel, Rain catcher, Stone scythe, Wooden scythe, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Stone sword, Tarred cloak, Hide tent, Canvas tent, Straw target, Straw dummy, Watering can, Waterskin, Plank coop, Pearl necklace, Log hive, Frame hive, Dye vat, Fermenting barrel, Crayfish trap, Well, Bucket, Wind chime, Wind chime of shells | Spruce wreath, Spruce garland, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Woven pouch, Workbench, Insect net, Grass bedding, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Fish spear, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Hide tent, Crayfish trap, Wind chime, Coral beads, Coral pendant, Drying rack, Shell beads, Bone amulet, Hide on the wall, Stone axe, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Pearl necklace, Fur sleeping bag, Fur hat, Tooth necklace, Boundary post, Weather vane, Trophy board, Insect case, Big chest, Wooden bow, Smokehouse, Compost bin, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Drum, Gusli, Raft, Leather bag, Leather sling, Loom, Barrel, Brine tub, Wall shelf, Rain barrel, Rain catcher, Straw target, Straw dummy, Watering can, Waterskin, Plank coop, Log hive, Frame hive, Fermenting barrel, Well, Bucket, Cloth, Wall flag, Team banner, Great banner, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Glass jar, Rope with a grappling hook, Greenhouse, Kite, Swimming vest, Canvas tent, Dye vat, Drip barrel, Tarred cloak, Bell, Rock crystal pendant, Obsidian knife, Obsidian sword, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Copper ore, Rock crystal, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Lodestone, Crayfish, Log, Watering can with water, Waterskin with water, Waterskin with sea water, Bucket of water, Fireflies in a jar, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Composite bow, Honeycomb, Bee colony, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Kvass, Mead, Beer, Bandana, Blank book, Pumpkin scarecrow, Floating lantern, Bed, Rug, Pillow, Stone bed, Feather bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Rubber boots, Scarecrow, Little rug, Wide rug, Large rug, Runner rug, Tar torch, Iron chair, Iron bed, Sulphur torch, Canopy bed, Mushroom lamp, Cut stone, Arrow, Kiln, Hide rug, Slate, Setts, Whitewashed stone, Planks, Poncho, Stone bench, Stone table, Insect frame, Bloomery, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Figurine shelf, Fireplace, Forge, Hatch, Hatch 2×2, Table, Stool, Cupboard, Wide cupboard, Chair, Bench, Bookcase, Wide bookcase, Potter's wheel, Deck boards, Wooden shovel, Wall board, Bread in a bowl, Framed flower, Hand quern, Ball, Copper gold pan, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Glass mirror, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Bronze axe, Bronze knife, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Silver mirror, Anvil, Dutch stove, Cut basalt, Tusk arch, Obsidian mirror, Red planks, Soapstone stove, Sulphur lantern, Rocking chair, Grandfather clock, Canoe, Fat, Tooth, Pipe, Bone needle, Sap cup, Rubber tree sap, Red roe, Ice swan, Ice deer, Ice mammoth, Coral on a stand, Pumpkin lantern, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Ice lantern, Water compass, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Soapstone lamp, Copper ingot, Gold circlet, Berry ice, White dye, Boiled crayfish, Crayfish soup, Jerky, Leather, Paper, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Feeder, Waterer, Log wall, Charcoal, Tar, Smoked meat, Smoked fish, Compost, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Golden root tea, Book, Rug, Little rug, Wide rug, Large rug, Runner rug, Roast fish, Salted fish, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Madder root, Tin ore, Copper watering can with water, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Empty sulphur lantern, Empty pumpkin lantern, Empty ice lantern, Empty soapstone lamp, Honey, Beeswax, Pickled mushrooms, Sign, Signpost, Nest, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Tallow candle, Nettle salve, Fried eggs, Rubber, Salted roe, Grains of gold, Bronze ingot, Compass, Blank note, Healing balm, Snowman, Glass, Gold ingot, Tin ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Green roof tiles, Brick, Flatbread, Poppy-seed roll, Roof tiles, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Honey gingerbread, Mahogany log, Basalt, Soapstone, Sulphur, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold goblet, Silver goblet, Iron sickle, Iron skates, Candlestick, Iron watering can, Pearl ring, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Note, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Chocolate, Cloudberry jam, Wax candle, Oil lamp, Iron watering can with water, Flatbread with roe, Vase of flowers, Smoker, Roasted acorns, Bone glue, Primrose tea, Mushroom omelette, Wilted flowers |
| Piece of coral `materials:coral` | Coral beads, Coral pendant, Coral on a stand | Coral beads, Coral pendant, Coral on a stand |
| Moss `plants:moss` | Bandage, Poultice, Healing balm | Bandage, Poultice, Healing balm |
| Salt `resources:salt` | Salted meat, Salted fish, Salted roe, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine | Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine, Salted meat, Salted fish, Salted roe, Sour turnip, Sour carrot, Sauerkraut, Sour beet, Flatbread with roe |
| Snow `resources:snow` | Snowman, Waterskin with water (melt snow in a pot) | Snowman |
| Ice `resources:ice` | Ice lantern, Ice swan, Ice deer, Ice mammoth, Berry ice | Ice swan, Ice deer, Ice mammoth, Berry ice, Ice lantern, Empty ice lantern |
| Mammoth tusk `resources:mammoth_tusk` | Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch | Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch |
| Soapstone `resources:soapstone` | Soapstone lamp, Soapstone stove | Soapstone lamp, Soapstone stove, Empty soapstone lamp |
| Sand `resources:sand` | Whetstone, Glass, Obsidian mirror, Raw crucible | Whetstone, Glass, Raw crucible, Obsidian mirror, Glass jar, Greenhouse, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Lantern, Compass, Sulphur lantern, Grandfather clock, Crucible, Fireflies in a jar, Empty lantern, Empty sulphur lantern, Mushroom lamp, Bronze ingot, Steel ingot, Bronze axe, Bell, Bronze knife, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Iron ore, Gold ore, Platinum ore, Silver ore, Obsidian, Mammoth tusk, Bloom, Platinum ingot, Silver ingot, Obsidian knife, Obsidian sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Anvil, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Mahogany log, Basalt, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Gold block, Gold ring, Gold circlet, Gold goblet, Red planks, Cut basalt, Soapstone lamp, Soapstone stove, Sulphur torch, Golden root tea, Empty soapstone lamp, Rocking chair, Canopy bed, Canoe |
| Clay `resources:clay` | Bloomery, Cellar bin, Smokehouse, Fireplace, Forge, Kiln, Brick, Dutch stove, Raw pot, Raw crucible, Raw oil lamp, Roof tiles | Kiln, Brick, Roof tiles, Bloomery, Cellar bin, Smokehouse, Fireplace, Forge, Raw pot, Raw crucible, Raw oil lamp, Dutch stove, Green roof tiles, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Flatbread, Poppy-seed roll, Charcoal, Tar, Honey gingerbread, Bloom, Steel ingot, Smoked meat, Smoked fish, Copper ingot, Glass, Gold ingot, Tin ingot, Bronze ingot, Platinum ingot, Silver ingot, Iron ingot, Oil lamp, Vase of flowers, Smoker, Bread in a bowl, Flatbread with roe, Kvass wort, Snowman, Blank note, Black dye, Rowing boat, Drip barrel, Lantern, Tar torch, Tarred cloak, Canoe, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Compass, Sulphur lantern, Glass jar, Greenhouse, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Grandfather clock, Gold block, Gold ring, Gold circlet, Gold goblet, Bronze axe, Bell, Bronze knife, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Roasted acorns, Bone glue, Nettle salve, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Healing balm, Golden root tea, Wilted flowers, Kvass, Note, Empty lantern, Obsidian, Mammoth tusk, Tin ore, Copper watering can with water, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Beer, Mushroom lamp, Composite bow, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Red planks, Cut basalt, Soapstone lamp, Soapstone stove, Sulphur torch, Empty soapstone lamp, Rocking chair, Canopy bed |
| Seashell `materials:seashell` | Shell beads, Wind chime of shells | Wind chime, Shell beads |
| Feather `materials:feather` | Fletched arrows, Feather ornament, Pillow | Feather ornament, Pillow |
| Chalk `materials:chalk` | Whitewashed stone, White dye | Whitewashed stone, White dye |
| Stone `resources:stone` | Pebbles, Whetstone, Cut stone, Bloomery, Smokehouse, Fireplace, Forge, Ice pick, Tusk arch, Kiln, Brine tub, Potter's wheel, Slate, Well | Pebbles, Whetstone, Ice pick, Cut stone, Kiln, Slate, Bloomery, Smokehouse, Fireplace, Forge, Brine tub, Potter's wheel, Well, Tusk arch, Setts, Whitewashed stone, Stone bench, Stone table, Hand quern, Stone bed, Sundial, Brick, Flatbread, Poppy-seed roll, Roof tiles, Charcoal, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Tar, Honey gingerbread, Green roof tiles, Bloom, Steel ingot, Smoked meat, Smoked fish, Copper ingot, Glass, Gold ingot, Tin ingot, Bronze ingot, Platinum ingot, Silver ingot, Iron ingot, Raw pot, Raw crucible, Raw oil lamp, Oil lamp, Sunflower oil, Dutch stove, Bread in a bowl, Flatbread with roe, Kvass wort, Snowman, Blank note, Black dye, Vase of flowers, Smoker, Rowing boat, Drip barrel, Lantern, Tar torch, Tarred cloak, Canoe, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Copper watering can, Compass, Sulphur lantern, Glass jar, Greenhouse, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Grandfather clock, Gold block, Gold ring, Gold circlet, Gold goblet, Bronze axe, Bell, Bronze knife, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Kvass, Note, Roasted acorns, Bone glue, Nettle salve, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Healing balm, Golden root tea, Wilted flowers, Empty lantern, Obsidian, Mammoth tusk, Tin ore, Copper watering can with water, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Beer, Mushroom lamp, Composite bow, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Red planks, Cut basalt, Soapstone lamp, Soapstone stove, Sulphur torch, Empty soapstone lamp, Rocking chair, Canopy bed |
| Flint `resources:flint` | Fishing rod, Arrows, Fletched arrows, Stone hoe, Winter rod, Stone axe, Flint knife, Stone pickaxe, Stone scythe, Stone sickle, Flint spear, Stone sword | Fishing rod, Stone hoe, Winter rod, Flint knife, Stone sickle, Flint spear, Arrow, Stone axe, Stone pickaxe, Stone scythe, Stone sword, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Log, Coral beads, Coral pendant, Fat, Tooth, Pipe, Shell beads, Bone amulet, Bone needle, Amber pendant, Sap cup, Pearl necklace, Rubber tree sap, Red roe, Ice swan, Ice deer, Ice mammoth, Tooth necklace, Coral on a stand, Pumpkin lantern, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Ice lantern, Water compass, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Soapstone lamp, Planks, Feeder, Waterer, Log wall, Deck boards, Log hive, Red planks, Boundary post, Weather vane, Charcoal, Raft, Straw dummy, Well, Team banner, Great banner, Tar, Anvil, Roast fish, Salted fish, Smoked fish, Fish soup, Empty pumpkin lantern, Empty ice lantern, Empty soapstone lamp, Leather, Tallow candle, Nettle salve, Fried eggs, Rubber, Salted roe, Grains of gold, Trophy board, Insect frame, Insect case, Big chest, Wooden bow, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Figurine shelf, Bellows, Hatch, Hatch 2×2, Drum, Gusli, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Rain barrel, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Frame hive, Fermenting barrel, Bucket, Wall flag, Pumpkin scarecrow, Greenhouse, Copper hoe, Ice auger, Bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Copper axe, Copper knife, Glass mirror, Copper pickaxe, Scarecrow, Copper scythe, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Drip barrel, Bronze axe, Bell, Bronze knife, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Obsidian sword, Honeycomb, Bee colony, Rocking chair, Canopy bed, Grandfather clock, Canoe, Snowman, Copper ingot, Glass, Blank note, Gold ingot, Black dye, Tin ingot, Bronze ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Lantern, Tar torch, Tarred cloak, Fur sleeping bag, Fur hat, Poncho, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Waterskin, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Pillow, Feather bed, Swimming vest, Canvas tent, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Madder root, Watering can with water, Bucket of water, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Soapstone, Sulphur, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Note, Empty lantern, Gold block, Platinum block, Silver block, Iron chair, Iron bed, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron sickle, Iron skates, Candlestick, Iron watering can, Pearl ring, Compass, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Rain catcher, Blank book, Composite bow, Floating lantern, Healing balm, Waterskin with water, Waterskin with sea water, Ball, Rubber boots, Flatbread with roe, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Kvass, Mead, Beer, Honey, Beeswax, Copper gold pan, Rope with a grappling hook, Copper ring, Copper needle, Copper sickle, Sundial, Copper watering can, Sulphur lantern, Glass jar, Bronze mirror, Bronze needle, Silver mirror, Dutch stove, Iron watering can with water, Book, Smoked meat, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Sunflower oil, Cut basalt, Soapstone stove, Sulphur torch, Obsidian knife, Obsidian mirror, Tusk arch, Golden root tea, Copper watering can with water, Empty sulphur lantern, Fireflies in a jar, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Mead wort, Hot cocoa, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Rug, Little rug, Wide rug, Large rug, Runner rug, Pickled mushrooms, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Honey gingerbread, Chocolate, Cloudberry jam, Wax candle, Mushroom lamp, Kite, Stone bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Green roof tiles, Oil lamp, Vase of flowers, Smoker, Roasted acorns, Bone glue, Primrose tea, Mushroom omelette, Wilted flowers |
| Obsidian `resources:obsidian` | Obsidian knife, Obsidian sword, Obsidian mirror | Obsidian knife, Obsidian sword, Obsidian mirror |
| Sulphur `resources:sulfur` | Empty sulphur lantern, Sulphur torch, Sulphur lantern | Sulphur torch, Sulphur lantern, Empty sulphur lantern |
| Branch `resources:branch` | Campfire, Feeder, Wattle, Snowman, Spruce wreath, Spruce garland, Boundary post, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Bird snare, Torch, Live trap, Workbench, Roast fish, Insect net, Arrows, Fletched arrows, Drying rack, Roast meat, Bone glue, Sundew glue, Compost bin, Bone-tipped arrows, Floating lanterns, Bottle for a message, Stone hoe, Ice pick, Winter rod, Pipe, Kite, Fish spear, Loom, Hide on the wall, Door wreath, Obsidian knife, Potter's wheel, Stone axe, Flint knife, Stone pickaxe, Wooden pickaxe, Rain catcher, Stone scythe, Wooden scythe, Wooden shovel, Stone sickle, Copper sickle, Iron sickle, Sign, Signpost, Snowshoes, Flint spear, Sulphur torch, Wooden sword, Stone sword, Hand quern, Tar torch, Hide tent, Canvas tent, Wicker coop, Baked shellfish (clams), Baked shellfish (mussels), Frame hive, Smoker, Fermenting barrel, Crayfish trap | Campfire, Wattle, Spruce wreath, Spruce garland, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Bird snare, Torch, Live trap, Workbench, Insect net, Roast meat, Bottle for a message, Stone hoe, Ice pick, Winter rod, Fish spear, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Snowshoes, Flint spear, Wooden sword, Hide tent, Wicker coop, Baked shellfish, Pearl, Crayfish trap, Arrow, Drying rack, Pipe, Hide on the wall, Stone axe, Stone pickaxe, Stone scythe, Stone sword, Roast fish, Feeder, Boundary post, Compost bin, Loom, Potter's wheel, Rain catcher, Wooden shovel, Sign, Signpost, Hand quern, Frame hive, Fermenting barrel, Snowman, Floating lantern, Kite, Copper sickle, Canvas tent, Bone glue, Smoker, Tar torch, Iron sickle, Obsidian knife, Sulphur torch, Ash, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Bottle with a message, Copper ore, Rock crystal, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Lodestone, Crayfish, Log, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Madder root, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Pearl necklace, Pearl ring, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Kvass, Mead, Beer, Composite bow, Grey dye, Cut stone, Kiln, Hide rug, Slate, Setts, Whitewashed stone, Planks, Fur hat, Poncho, Stone bench, Stone table, Trophy board, Insect frame, Insect case, Big chest, Bloomery, Wooden bow, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Figurine shelf, Fireplace, Forge, Bellows, Hatch, Hatch 2×2, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Drum, Gusli, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Deck boards, Rain barrel, Wall board, Bread in a bowl, Framed flower, Straw target, Straw dummy, Watering can, Plank coop, Well, Bucket, Ball, Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Pumpkin scarecrow, Glass jar, Copper gold pan, Rope with a grappling hook, Greenhouse, Copper hoe, Ice auger, Copper ring, Bed, Stone bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Copper axe, Copper knife, Glass mirror, Copper needle, Copper pickaxe, Rubber boots, Scarecrow, Copper scythe, Copper shovel, Sundial, Copper sword, Copper watering can, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Drip barrel, Lantern, Tarred cloak, Bronze axe, Bell, Bronze knife, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Silver mirror, Anvil, Dutch stove, Cut basalt, Tusk arch, Obsidian sword, Obsidian mirror, Red planks, Soapstone stove, Sulphur lantern, Rocking chair, Canopy bed, Grandfather clock, Canoe, Coral beads, Coral pendant, Fat, Tooth, Shell beads, Bone amulet, Bone needle, Amber pendant, Sap cup, Rubber tree sap, Red roe, Ice swan, Ice deer, Ice mammoth, Tooth necklace, Coral on a stand, Pumpkin lantern, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Ice lantern, Water compass, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Soapstone lamp, Copper ingot, Rock crystal pendant, Gold circlet, Berry ice, White dye, Boiled crayfish, Crayfish soup, Jerky, Leather, Paper, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Waterer, Log wall, Log hive, Weather vane, Charcoal, Raft, Tar, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Sunflower oil, Salted fish, Smoked fish, Fish soup, Watering can with water, Bucket of water, Book, Fireflies in a jar, Tin ore, Copper watering can with water, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Empty sulphur lantern, Empty pumpkin lantern, Empty ice lantern, Empty soapstone lamp, Rug, Little rug, Wide rug, Large rug, Runner rug, Pickled mushrooms, Nest, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Mushroom lamp, Tallow candle, Nettle salve, Fried eggs, Rubber, Salted roe, Grains of gold, Bronze ingot, Compass, Leather bag, Leather sling, Waterskin, Canvas backpack, Blank note, Thyme tea, Herbal blend, Healing balm, Mint tea, Fireweed tea, Honeycomb, Bee colony, Glass, Gold ingot, Black dye, Tin ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Pillow, Feather bed, Swimming vest, Iron chair, Iron bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Brick, Flatbread, Poppy-seed roll, Roof tiles, Honey gingerbread, Green roof tiles, Mahogany log, Basalt, Soapstone, Sulphur, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Smoked meat, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold goblet, Silver goblet, Iron skates, Candlestick, Iron watering can, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Fur sleeping bag, Waterskin with water, Waterskin with sea water, Note, Oil lamp, Iron watering can with water, Flatbread with roe, Honey, Beeswax, Vase of flowers, Kvass wort, Golden root tea, Boiled egg, Shellfish chowder, Meat stew, Mead wort, Hot cocoa, Yellow dye, Pink dye, Violet dye, Brown dye, Green dye, Ochre dye, Blue dye, Purple dye, Beer wort, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Roasted acorns, Primrose tea, Mushroom omelette, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Chocolate, Cloudberry jam, Wilted flowers, Wax candle |
| Log `resources:log` | Waterer, Log wall, Boundary post, Weather vane, Team banner, Great banner, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Anvil, Gold pan, Charcoal, Tar, Raft, Planks, Water compass, Water compass (needle), Sap cup, Straw dummy, Log hive, Well | Waterer, Log wall, Boundary post, Weather vane, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Charcoal, Raft, Water compass, Straw dummy, Log hive, Well, Team banner, Great banner, Tar, Anvil, Grains of gold, Snowman, Copper ingot, Glass, Blank note, Gold ingot, Black dye, Tin ingot, Bronze ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Honeycomb, Bee colony, Rowing boat, Drip barrel, Lantern, Tar torch, Tarred cloak, Canoe, Note, Empty lantern, Gold block, Platinum block, Silver block, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Iron watering can, Pearl ring, Compass, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Sulphur lantern, Glass jar, Greenhouse, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Grandfather clock, Bronze axe, Bell, Bronze knife, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Silver mirror, Dutch stove, Honey, Beeswax, Mahogany log, Basalt, Soapstone, Sulphur, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Iron watering can with water, Tin ore, Copper watering can with water, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mushroom lamp, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Wax candle, Red planks, Cut basalt, Soapstone lamp, Soapstone stove, Sulphur torch, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Golden root tea, Mead, Empty soapstone lamp, Rocking chair, Canopy bed |
| Apple `plants:apple` | Apple pastila, Berry pastila, Apple jam, Apple juice | Apple juice, Pastila, Apple jam, Cider, Vinegar, Pickled mushrooms |
| Kapok `plants:kapok` | Feather bed, Kapok pillow, Swimming vest | Feather bed, Swimming vest, Canopy bed |
| Acorn `plants:acorn` | Roasted acorns, Brown dye | Roasted acorns, Brown dye |
| Cone `plants:cone` | Spruce wreath, Spruce garland | Spruce wreath, Spruce garland |
| Bait `tools:bait` | Fishing rod, Winter rod, Fish trap, Crayfish trap | — |
| Pebbles `tools:sling_stone` | Sling, Leather sling | — |
| Red roe `animals:salmon_roe` | Salted roe, Bait (from red roe) | Salted roe, Flatbread with roe |
| Cut stone `materials:cut_stone` | Setts, Whitewashed stone, Stone bench, Stone table, Stone bed, Sundial, Hand quern | Setts, Whitewashed stone, Stone bench, Stone table, Hand quern, Stone bed, Sundial, Sunflower oil |
| Arrow `tools:arrow` | Wooden bow, Composite bow | — |
| Raw meat `animals:raw_meat` | Crayfish trap, Roast meat, Jerky, Salted meat, Smoked meat, Meat stew, Meat stew, Meat in vinegar | Roast meat, Salted meat, Jerky, Smoked meat, Meat stew |
| Hide `animals:hide` | Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Drum, Hide rug, Hide on the wall, Bone skates, Iron skates, Snowshoes, Hide tent | Bone skates, Snowshoes, Hide tent, Hide rug, Hide on the wall, Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Drum, Iron skates, Bellows, Leather trousers, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Blank book, Canvas backpack, Composite bow, Waterskin with water, Waterskin with sea water, Book, Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Bone `animals:bone` | Bone glue, Composite bow, Bone-tipped arrows, Bone amulet, Fish spear, Bone needle, Bone skates | Fish spear, Bone skates, Bone amulet, Bone needle, Bone glue, Composite bow, Fur sleeping bag, Fur hat, Poncho, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Waterskin, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Canvas backpack, Pillow, Feather bed, Swimming vest, Canvas tent, Tarred cloak, Waterskin with water, Waterskin with sea water, Canopy bed, Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Fat `animals:fat` | Empty soapstone lamp, Leather, Nettle salve, Tallow candle, Soapstone lamp, Fried eggs | Leather, Tallow candle, Nettle salve, Fried eggs, Soapstone lamp, Empty soapstone lamp, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Blank book, Canvas backpack, Composite bow, Pumpkin lantern, Ice lantern, Floating lantern, Candlestick, Healing balm, Waterskin with water, Waterskin with sea water, Book, Empty pumpkin lantern, Empty ice lantern, Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Leather `materials:leather` | Blank book, Canvas backpack, Composite bow, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin | Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Blank book, Canvas backpack, Composite bow, Waterskin with water, Waterskin with sea water, Book, Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Paper `materials:paper` | Blank book, Blank notes | Blank note, Blank book, Note, Book |
| Nettle leaves `plants:nettle_leaves` | Nettle salve, Green dye | Nettle salve, Green dye, Healing balm, Green roof tiles |
| Pear `plants:pear` | Dried pears, Pear jam | Dried pears, Pear jam |
| Plums `plants:plum` | Prunes, Plum jam | Prunes, Plum jam |
| Driftwood `resources:driftwood` | Plank of driftwood, Wind chime of shells | Wind chime, Planks, Coral on a stand, Feeder, Weather vane, Trophy board, Insect frame, Insect case, Big chest, Wooden bow, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Figurine shelf, Bellows, Hatch, Hatch 2×2, Drum, Gusli, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Potter's wheel, Deck boards, Rain barrel, Wooden shovel, Sign, Signpost, Wall board, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Log hive, Frame hive, Fermenting barrel, Well, Bucket, Wall flag, Pumpkin scarecrow, Greenhouse, Copper hoe, Ice auger, Bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Copper axe, Copper knife, Glass mirror, Copper pickaxe, Scarecrow, Copper scythe, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Drip barrel, Bronze axe, Bell, Bronze knife, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Obsidian sword, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Madder root, Watering can with water, Bucket of water, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Soapstone, Sulphur, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Composite bow, Honeycomb, Bee colony, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Kvass, Mead, Beer, Smoked meat, Smoked fish, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Red dye, Sunflower oil, Tin ingot, Bloom, Platinum ingot, Silver ingot, Red planks, Cut basalt, Soapstone lamp, Soapstone stove, Sulphur torch, Sulphur lantern, Obsidian knife, Obsidian mirror, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Golden root tea, Rug, Little rug, Wide rug, Large rug, Runner rug, Honey, Beeswax, Pickled mushrooms, Empty soapstone lamp, Empty sulphur lantern, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Blank book, Canvas backpack, Floating lantern, Kite, Pillow, Stone bed, Feather bed, Swimming vest, Rubber boots, Canvas tent, Tar torch, Tarred cloak, Iron chair, Iron bed, Canopy bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Bronze ingot, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Rocking chair, Grandfather clock, Canoe, Book, Oil lamp, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Wax candle, Vase of flowers, Smoker, Bronze mirror, Bronze needle, Steel ingot, Anvil, Dutch stove, Safe, Iron needle, Iron sickle, Iron skates, Candlestick, Iron watering can, Roasted acorns, Bone glue, Nettle salve, Tar, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Healing balm, Wilted flowers, Iron watering can with water, Steel needle, Compass, Lantern, Green roof tiles, Gold block, Gold ring, Gold circlet, Gold goblet, Empty lantern |
| Seaweed `resources:seaweed` | Dried seaweed, Compost from seaweed | Dried seaweed |
| Weeds `plants:weeds` | Compost from weeds, Fibre from weeds | — |
| Tallow candle `tools:tallow_candle` | Empty pumpkin lantern, Empty ice lantern, Pumpkin lantern, Floating lanterns, Ice lantern, Candlestick | Pumpkin lantern, Ice lantern, Floating lantern, Candlestick, Empty pumpkin lantern, Empty ice lantern |
| Pumpkin `plants:pumpkin` | Baked pumpkin, Pumpkin lantern, Pumpkin scarecrow | Baked pumpkin, Pumpkin lantern, Pumpkin scarecrow, Empty pumpkin lantern |
| Glass `materials:glass` | Glass bottle, Glass jar, Greenhouse, Lantern, Grandfather clock, Glass mirror, Compass, Sulphur lantern, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | Glass jar, Greenhouse, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Lantern, Compass, Sulphur lantern, Grandfather clock, Fireflies in a jar, Empty lantern, Empty sulphur lantern, Mushroom lamp |
| Iron ingot `materials:iron_bar` | Steel ingot, Anvil, Iron hoe, Iron chair, Iron bed, Safe, Dutch stove, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can | Steel ingot, Anvil, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Mahogany log, Basalt, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Compass, Obsidian, Mammoth tusk, Gold block, Platinum block, Silver block, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Pearl ring, Red planks, Cut basalt, Soapstone lamp, Soapstone stove, Sulphur torch, Sulphur lantern, Golden root tea, Empty soapstone lamp, Empty sulphur lantern, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Rocking chair, Canopy bed, Grandfather clock, Canoe |
| Steel ingot `materials:steel_bar` | Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword | Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Obsidian, Mammoth tusk, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch |
| Gold ingot `materials:gold_bar` | Gold block, Gold ring, Gold circlet, Gold goblet | Gold block, Gold ring, Gold circlet, Gold goblet |
| Silver ingot `materials:silver_bar` | Silver block, Silver mirror, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring | Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring |
| Tar `materials:tar` | Rowing boat, Drip barrel, Lantern, Canoe, Tar torch, Tarred cloak | Rowing boat, Drip barrel, Lantern, Tar torch, Tarred cloak, Canoe, Empty lantern |
| Fluffy yarn `animals:wool_yarn` | Cloth from yarn, Poncho | Poncho |
| Raw pot `tools:raw_pot` | Clay pot, Jug, Mugs | Clay pot, Jug, Mugs, Vase of flowers, Smoker, Roasted acorns, Bone glue, Nettle salve, Tar, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Healing balm, Golden root tea, Wilted flowers, Beer, Composite bow, Rowing boat, Drip barrel, Lantern, Tar torch, Tarred cloak, Canoe, Green roof tiles, Empty lantern |
| Clay pot `tools:pot` | Vase with a bouquet, Vase of flowers, Smoker | Vase of flowers, Smoker, Roasted acorns, Bone glue, Nettle salve, Tar, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Healing balm, Golden root tea, Wilted flowers, Beer, Composite bow, Rowing boat, Drip barrel, Lantern, Tar torch, Tarred cloak, Canoe, Green roof tiles, Empty lantern |
| Bronze ingot `materials:bronze_bar` | Bronze axe, Bell, Bronze knife, Grandfather clock, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword | Bronze axe, Bell, Bronze knife, Bronze mirror, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword, Grandfather clock, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Platinum ingot, Silver ingot, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Steel ingot, Anvil, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Mahogany log, Basalt, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Compass, Obsidian, Mammoth tusk, Gold block, Gold ring, Gold circlet, Gold goblet, Red planks, Cut basalt, Soapstone lamp, Soapstone stove, Sulphur torch, Sulphur lantern, Golden root tea, Empty soapstone lamp, Empty sulphur lantern, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Rocking chair, Canopy bed, Canoe |
| Red planks `tools:mahogany_planks` | Rocking chair, Canopy bed, Grandfather clock, Canoe | Rocking chair, Canopy bed, Grandfather clock, Canoe |
| Rubber `tools:rubber` | Rubber boots, Ball | Ball, Rubber boots |
| Wild flowers `plants:wild_flowers` | Bouquet, Wreath of wild flowers | Bouquet, Wreath of wild flowers, Vase of flowers, Wilted flowers |
| Seed `plants:grain` | Flour, Flour on the quern, Beer wort | Flour, Beer wort, Beer, Flatbread, Poppy-seed roll, Honey gingerbread, Bread in a bowl, Flatbread with roe, Kvass wort, Kvass |
| Flour `plants:flour` | Flatbread, Poppy-seed roll, Honey gingerbread | Flatbread, Poppy-seed roll, Honey gingerbread, Bread in a bowl, Flatbread with roe, Kvass wort, Kvass |
| Flatbread `plants:flatbread` | Bread in a bowl, Flatbread with roe, Kvass wort | Bread in a bowl, Flatbread with roe, Kvass wort, Kvass |
| Evening primrose flowers `plants:evening_primrose` | Primrose tea, Flower wreath, Framed flower, Vase of flowers, Yellow dye | Flower wreath, Framed flower, Primrose tea, Yellow dye |
| Sunflower seeds `plants:sunflower_seeds` | Roasted seeds, Sunflower oil | Roasted seeds, Sunflower oil |
| Waterskin with water `tools:waterskin_full` | Boiled egg, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Kvass wort, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Golden root tea, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup | Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Waterskin with sea water `tools:waterskin_sea` | Waterskin with water (boil sea water), Waterskin with water (boil sea water in a pot) | — |
| Egg `animals:egg` | Boiled egg, Fried eggs, Mushroom omelette | Boiled egg, Fried eggs, Mushroom omelette |
| Clam `animals:clam` | Baked shellfish (clams), Shellfish chowder (clams) | Baked shellfish, Shellfish chowder |
| Pearl mussel `animals:mussel` | Baked shellfish (mussels), Shellfish chowder (mussels), Bait (from a mussel) | Pearl, Pearl necklace, Pearl ring |
| Pearl `animals:pearl` | Pearl necklace, Pearl ring | Pearl necklace, Pearl ring |
| Honey `plants:honey` | Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam | Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Mead |
| Cocoa beans `plants:cocoa_beans` | Hot cocoa, Chocolate | Hot cocoa, Chocolate |
| Vinegar `plants:vinegar` | Pickled mushrooms, Meat in vinegar, Fish in vinegar | Pickled mushrooms |
| Dried thyme `plants:dried_thyme` | Thyme tea, Herbal blend, Healing balm | Thyme tea, Herbal blend, Healing balm |
| Dried mint `plants:dried_mint` | Mint tea, Herbal blend | Mint tea, Herbal blend |
| Dried fireweed `plants:dried_fireweed` | Fireweed tea, Herbal blend | Fireweed tea, Herbal blend |
| Crayfish `tools:crayfish` | Boiled crayfish, Crayfish soup | Boiled crayfish, Crayfish soup |

## Tools and harvest

What the world gives by each action and what does it: the hands or a tool item (by the rules of `Tools`, the
same as in the game). What is the same for several records is one line.

### Cells

| What | Action | Gives | By |
|---|---|---|---|
| Land | dig | Land, Flint | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Grass | dig | Land, Fiber, Feather | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Grass | mow | Land, Fiber | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe |
| Stone | dig | Stone, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Lodestone | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Boardwalk | dig | Deck boards | Ivory-handled axe, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Brick | dig | Brick | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Copper ore | dig | Copper ore | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Cut stone | dig | Cut stone | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Gold block | dig | Gold block | Ivory-handled pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Gold ore | dig | Gold ore | Ivory-handled pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Iron ore | dig | Iron ore | Ivory-handled pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Log wall | dig | Log wall | Ivory-handled axe, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Paved road | dig | Setts | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Planks | dig | Planks | Ivory-handled axe, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Platinum block | dig | Platinum block | Ivory-handled pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Platinum ore | dig | Platinum ore | Ivory-handled pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Reef | dig | Stone | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Green roof tiles | dig | Green roof tiles | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Slate | dig | Slate | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Roof tiles | dig | Roof tiles | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Silver block | dig | Silver block | Ivory-handled pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Silver ore | dig | Silver ore | Ivory-handled pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Tin ore | dig | Tin ore | Ivory-handled pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Wattle | dig | Wattle | hands, Fishing rod, Insect net, Gold pan, Copper gold pan, Stone hoe, Copper hoe, Iron hoe, Ice pick, Ice auger, Winter rod, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled sword, Fish spear, Obsidian sword, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword, Watering can with water, Copper watering can with water, Iron watering can with water |
| Whitewashed stone | dig | Whitewashed stone | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Log | dig | Log | Ivory-handled axe, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Moss, Garden bed, Wet garden bed, Overgrowing burn, Mycelium, Old burn, Trodden path, Scorched ground | dig | Land | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Moss, Mycelium | mow | Land | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe |
| Ash | dig | Volcanic ash | Ivory-handled shovel, Iron shovel, Steel shovel |
| Basalt | dig | Basalt | Ivory-handled pickaxe, Iron pickaxe, Steel pickaxe |
| Black sand | dig | Sand | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Clay | dig | Clay, Amber, Ochre | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Rock crystal | dig | Rock crystal | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Cut basalt | dig | Cut basalt | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Deep rock | dig | Stone, Obsidian | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Ice | dig | Ice, Mammoth tusk | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Peat | dig | Peat, Amber | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Salt | dig | Salt | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Sand | dig | Sand, Flint, Amber, Seashell, Ochre, Murex snail | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Scree | dig | Stone, Flint | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Snow | dig | Snow | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |

### Trees

| What | Action | Gives | By |
|---|---|---|---|
| Acacia, Apple tree, Birch, Bird cherry, Ceiba, Cherry, Dead tree, Fan palm, Fir, Rubber tree, Larch, Linden, Mangrove, Maple, Oak, Palm, Pear tree, Pine, Plum tree, Poplar, Red maple, Rowan, Spruce, Willow | fell | Log | Ivory-handled axe, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Acacia | gather | Wasp nest, Acacia pod, Branch | hands |
| Apple tree | gather | Wasp nest, Apple seeds, Branch, Apple | hands |
| Birch | gather | Wasp nest, Birch catkin, Branch | hands |
| Bird cherry | gather | Wasp nest, Bird cherry, Branch | hands |
| Ceiba | gather | Wasp nest, Ceiba pod, Branch | hands |
| Cherry | gather | Wasp nest, Cherry pit, Branch, Cherries | hands |
| Dead tree | gather | Branch | hands |
| Fan palm | gather | Wasp nest, Fan palm fruit, Branch | hands |
| Fir | gather | Fir cone, Branch | hands |
| Rubber tree | gather | Wasp nest, Rubber tree seed, Branch | hands |
| Larch | gather | Larch cone, Branch | hands |
| Linden | gather | Wasp nest, Linden nutlets, Branch | hands |
| Mahogany | fell | Mahogany log | Ivory-handled axe, Iron axe, Steel axe |
| Mahogany | gather | Wasp nest, Mahogany seed, Branch | hands |
| Mangrove | gather | Wasp nest, Mangrove propagule, Branch | hands |
| Maple | gather | Wasp nest, Maple samara, Branch | hands |
| Oak | gather | Wasp nest, Acorn, Branch | hands |
| Palm | gather | Wasp nest, Sprouted coconut, Branch, Coconut | hands |
| Pear tree | gather | Wasp nest, Pear seeds, Branch, Pear | hands |
| Pine | gather | Pine cone, Branch | hands |
| Plum tree | gather | Wasp nest, Plum pit, Branch, Plums | hands |
| Poplar | gather | Wasp nest, Poplar fluff, Branch | hands |
| Red maple | gather | Wasp nest, Red maple samara, Branch | hands |
| Rowan | gather | Wasp nest, Rowan seeds, Branch, Rowan | hands |
| Spruce | gather | Cone, Branch | hands |
| Willow | gather | Wasp nest, Willow catkin, Branch | hands |

### Bushes

| What | Action | Gives | By |
|---|---|---|---|
| Banana | dig out | Banana bush | Ivory-handled shovel, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Banana | gather | Banana, Branch | hands |
| Blueberry | dig out | Blueberry bush | Ivory-handled shovel, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Blueberry | gather | Blueberry, Branch | hands |
| Cocoa tree | dig out | Cocoa tree | Ivory-handled shovel, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Cocoa tree | gather | Cocoa pod, Branch | hands |
| Currant | dig out | Currant bush | Ivory-handled shovel, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Currant | gather | Currant, Branch | hands |
| Juniper | dig out | Juniper bush | Ivory-handled shovel, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Juniper, Bush | gather | Branch | hands |
| Raspberry | dig out | Raspberry bush | Ivory-handled shovel, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Raspberry | gather | Raspberry, Branch | hands |
| Rose hip | dig out | Rose hip bush | Ivory-handled shovel, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Rose hip | gather | Rose hip, Branch | hands |
| Bush | dig out | Bush | Ivory-handled shovel, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Guelder rose | dig out | Guelder rose bush | Ivory-handled shovel, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Guelder rose | gather | Guelder rose berries, Branch | hands |

### Plants

| What | Action | Gives | By |
|---|---|---|---|
| Adonis, Steppe sage | mow | Wild flowers, Meadow herb seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Daisy | mow | Wild flowers, Yellow flower seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Feather grass | mow | Feather grass | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Poppy | mow | Wild flowers, Poppy seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Steppe flax | mow | Wild flowers, Flax seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Pink tulip, Pink tulip | mow | Wild flowers, Pink tulip bulb | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Red tulip, Red tulip | mow | Wild flowers, Red tulip bulb | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| White tulip, White tulip | mow | Wild flowers, White tulip bulb | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Yellow tulip, Yellow tulip | mow | Wild flowers, Yellow tulip bulb | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Copperwort, Copperwort | mow | Copperwort, Copperwort seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Coral | mow | Piece of coral | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Goldbloom, Goldbloom | mow | Goldbloom, Goldbloom seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Rustwort, Rustwort | mow | Rustwort, Rustwort seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Silverweed, Silverweed | mow | Silverweed, Silverweed seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Tinwort, Tinwort | mow | Tinwort, Tinwort seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Beet, Giant beet | mow | Beet, Beet seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Cabbage, Giant cabbage | mow | Cabbage, Cabbage seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Cactus | mow | Fiber, Prickly pear fruit, Cactus seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Cactus | mow | Fiber, Cactus seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Carrot, Giant carrot | mow | Carrot, Carrot seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Cattail, Cattail | mow | Fiber, Cattail seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Chanterelles, Chanterelles | mow | Chanterelles, Chanterelle spores | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Clover, Clover | mow | Fiber, Clover seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Cranberry, Cranberry | mow | Cranberry, Cranberry seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Ears, Wheat | mow | Seed | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Evening primrose, Evening primrose | mow | Evening primrose flowers, Evening primrose seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Fern, Fern | mow | Fiber, Fern spores | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Fireweed, Fireweed | mow | Fireweed leaves, Fireweed seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Flax, Flax | mow | Flax stems, Flax seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Flowers | mow | Herb seeds, Wild flowers, Yellow flower seeds, White flower seeds, Red flower seeds, Peas | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Fly agaric, Fly agaric | mow | Fly agaric, Fly agaric spores | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant onion, Onion | mow | Onion, Onion seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant pea pod, Peas | mow | Peas | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant potato, Potato | mow | Potato, Seed potato | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant pumpkin, Pumpkin | mow | Pumpkin, Pumpkin seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant sunflower, Sunflower, Wild sunflower | mow | Sunflower seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant turnip, Turnip | mow | Turnip, Turnip seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Glowing mushrooms, Glowing mushrooms | mow | Glowing mushroom, Glowing mushroom spores | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Herbs | mow | Fiber, Meadow herb seeds, Carrot seeds, Onion seeds, Seed potato | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Herbs | mow | Fiber, Meadow herb seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Honey fungus, Honey fungus | mow | Honey fungus, Honey fungus spores | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Madder | dig out | Madder root | Ivory-handled shovel, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Madder, Madder | mow | Fiber, Madder seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Shy mimosa, Shy mimosa | mow | Fiber, Mimosa seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Mint, Mint | mow | Mint sprigs, Mint seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Monstera, Monstera | mow | Fiber, Monstera seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Morels, Morels | mow | Morels, Morel spores | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Moss, Moss | mow | Moss, Moss spores | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Mushrooms, Mushrooms | mow | Mushroom, Mushroom spores | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Nettle, Nettle | mow | Fiber, Nettle leaves, Nettle seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Oak sapling | mow | Acorn | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Porcini, Porcini | mow | Porcini, Porcini spores | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Giant puffball, Giant puffball | mow | Puffball, Puffball spores | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Reed, Reed | mow | Fiber, Reed seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Sedge, Sedge | mow | Fiber, Sedge seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Yellow flowers | mow | Herb seeds, Yellow flower seeds, Wild flowers | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Blue flowers | mow | Herb seeds, Blue flower seeds, Wild flowers | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Orange flowers | mow | Herb seeds, Orange flower seeds, Wild flowers | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Pink flowers | mow | Herb seeds, Pink flower seeds, Wild flowers | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Red flowers | mow | Herb seeds, Red flower seeds, Wild flowers | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Violet flowers | mow | Herb seeds, Violet flower seeds, Wild flowers | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| White flowers | mow | Herb seeds, White flower seeds, Wild flowers | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Spruce sapling | mow | Cone | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Sundew, Sundew | mow | Sundew leaves, Sundew seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Tall grass | mow | Fiber, Tall grass seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Tall grass | mow | Fiber, Tall grass seeds, Beet seeds, Cabbage seeds, Turnip seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Wild thyme, Wild thyme | mow | Thyme sprigs, Thyme seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Grass | mow | Herb seeds | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe |
| Water lily, Water lily | mow | Water lily seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Weeds | mow | Weeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Sea beet | mow | Beet seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Wild cabbage | mow | Cabbage seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Wild onion | mow | Onion seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Wild pumpkin | mow | Pumpkin seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Woad, Woad | mow | Woad leaves, Woad seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Cloudberry, Cloudberry | mow | Cloudberry, Cloudberry seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Golden root | dig | Golden root | Ivory-handled shovel, Iron shovel, Steel shovel |
| Mammoth tusks | dig | Mammoth tusk | Ivory-handled pickaxe, Iron pickaxe, Steel pickaxe |
| Obsidian shards | dig | Obsidian | Ivory-handled pickaxe, Steel pickaxe |
| Pumice lumps | dig | Pumice | Ivory-handled shovel, Iron shovel, Steel shovel |
| Soapstone lumps | dig | Soapstone | Ivory-handled pickaxe, Iron pickaxe, Steel pickaxe |
| Sulphur crust | dig | Sulphur | Ivory-handled pickaxe, Iron pickaxe, Steel pickaxe |

## Stations

| Station | Class | Depth | Recipes | Also |
|---|---|---|---|---|
| Hands, no station | — | 0 | Dry bouquet, Cord, Coral beads, Coral pendant, Coral on a stand, Bandage, Campfire, Feeder, Waterer, Log wall, Wattle, Snowman, Kapok, Spruce wreath, Spruce garland, Boundary post, Fence, Wicket, Gate, Woven hat, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Bait, Ladder, Sling, Pebbles, Bird snare, Torch, Live trap, Weather vane, Whetstone, Woven pouch, Workbench, Red roe (cut up a salmon with roe), Insect net, Raw meat (butcher a small carcass), Raw meat (butcher a carcass), Salted meat, Salted fish, Fibre from weeds, Grass bedding, Fur sleeping bag, Tallow candle, Pumpkin lantern, Canvas backpack, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Floating lanterns, Bottle for a message, Mushroom lamp, Gold pan, Stone hoe, Ice lantern, Ice swan, Ice deer, Ice mammoth, Berry ice, Ice pick, Winter rod, Pipe, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Raft, Leather bag, Leather sling, Fish spear, Fluffy yarn, Linen thread, Pillow, Door wreath, Feather bed, Kapok pillow, Swimming vest, Blank notes, Flint knife, Bone needle, Water compass, Water compass (needle), Wooden pickaxe, Amber pendant, Sap cup, Sap cup from a coconut, Wooden scythe, Stone sickle, Sign, Signpost, Bone skates, Snowshoes, Soapstone lamp, Flint spear, Sulphur torch, Wooden sword, Bouquet, Wreath of wild flowers, Vase with a bouquet, Flour, Salted roe, Flatbread with roe, Bait (from red roe), Flower wreath, Vase of flowers, Tar torch, Hide tent, Canvas tent, Waterskin, Nest, Wicker coop, Bait (from a mussel), Pearl necklace, Log hive, Smoker, Honey and wax, Wax candle, Mead wort, Cocoa beans, Kvass wort, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine, Apple juice, Pickled mushrooms, Meat in vinegar, Fish in vinegar, Crayfish trap, Wind chime of shells | — |
| Campfire `core:campfire` | `campfire` | 0 | Roast mushrooms, Baked potato, Poultice, Roasted acorns, Roast fish, Roast meat, Bone glue, Nettle salve, Sundew glue, Baked pumpkin, Rubber, Primrose tea, Roasted seeds, Waterskin with water (boil sea water), Boiled egg, Fried eggs, Mushroom omelette, Baked shellfish (clams), Baked shellfish (mussels), Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Healing balm, Golden root tea, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Waterskin with water (boil sea water in a pot), Boiled crayfish, Crayfish soup, Waterskin with water (melt snow in a pot) | burns: put out and lit with fuel |
| Waterer `animals:waterer` | `waterer` | 4 | — | — |
| Weather vane `tools:weather_vane` | `vane` | 5 | — | — |
| Workbench `tools:workbench` | `workbench` | 2 | Trophy board, Insect frame, Insect case, Cut basalt, Cut stone, Setts, Whitewashed stone, Wall flag, Team banner, Great banner, Big chest, Bloomery, Wooden bow, Arrows, Fletched arrows, Cellar bin, Chest, Box for travellers, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Door, Door 2×2, Door 2×3, Gate 3×3, Drying rack, Smokehouse, Plank of driftwood, Compost bin, Blank book, Pumpkin scarecrow, Composite bow, Bone-tipped arrows, Figurine shelf, Fireplace, Forge, Anvil, Bellows, Glass jar, Gold pan of planks, Copper gold pan, Rope with a grappling hook, Greenhouse, Hatch, Hatch 2×2, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Copper hoe, Ice auger, Drum, Gusli, Tusk arch, Copper ring, Kiln, Rowing boat, Drip barrel, Kite, Lantern, Loom, Poncho, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Hide rug, Hide on the wall, Brine tub, Stone bench, Stone table, Stone bed, Dutch stove, Bookcase, Wide bookcase, Wall shelf, Obsidian knife, Obsidian sword, Obsidian mirror, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Potter's wheel, Stone axe, Planks, Deck boards, Copper axe, Bronze axe, Bell, Copper knife, Bronze knife, Red planks, Rocking chair, Canopy bed, Grandfather clock, Canoe, Bronze mirror, Silver mirror, Glass mirror, Copper needle, Bronze needle, Stone pickaxe, Copper pickaxe, Bronze pickaxe, Rain barrel, Rain catcher, Rubber boots, Ball, Scarecrow, Stone scythe, Copper scythe, Bronze scythe, Wooden shovel, Copper shovel, Bronze shovel, Copper sickle, Wall board, Soapstone stove, Bronze spear, Sulphur lantern, Sundial, Stone sword, Copper sword, Bronze sword, Bread in a bowl, Framed flower, Hand quern, Tarred cloak, Straw target, Straw dummy, Watering can, Copper watering can, Plank coop, Frame hive, Dye vat, Slate, Fermenting barrel, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | tools are mended here |
| Wall flag `tools:banner_small` | `banner_small` | 7 | — | — |
| Team banner `tools:banner` | `banner` | 7 | — | — |
| Great banner `tools:banner_large` | `banner_large` | 7 | — | — |
| Bloomery `tools:bloomery` | `bloomery` | 5 | Bloom, Steel ingot | burns: put out and lit with fuel |
| Drying rack `tools:drying_rack` | `drying_rack` | 3 | Jerky, Leather, Paper, Dried berries, Dried mushrooms, Apple pastila, Berry pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed | — |
| Smokehouse `animals:smokehouse` | `smokehouse` | 5 | Smoked meat, Smoked fish | burns: put out and lit with fuel |
| Compost bin `plants:compost_bin` | `compost_bin` | 5 | Compost from rot, Compost from seaweed, Compost from grass, Compost from manure, Compost from weeds | — |
| Pumpkin scarecrow `plants:pumpkin_scarecrow` | `pumpkin_scarecrow` | 7 | — | — |
| Fireplace `tools:fireplace` | `fireplace` | 5 | — | burns: put out and lit with fuel; stands in for: Campfire |
| Forge `tools:forge` | `forge` | 5 | Copper ingot, Glass, Iron ingot, Tin ingot, Glass bottle, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Bronze ingot | burns: put out and lit with fuel |
| Anvil `tools:anvil` | `anvil` | 13 | Gold block, Platinum block, Silver block, Iron hoe, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Compass, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Iron watering can, Pearl ring | — |
| Bellows `tools:bellows` | `bellows` | 5 | — | — |
| Greenhouse `tools:greenhouse` | `greenhouse` | 7 | — | — |
| Kiln `tools:kiln` | `kiln` | 3 | Brick, Charcoal, Tar, Clay pot, Crucible, Oil lamp, Jug, Mugs, Flatbread, Poppy-seed roll, Honey gingerbread, Roof tiles, Green roof tiles | burns: put out and lit with fuel |
| Drip barrel `tools:drip_barrel` | `drip_barrel` | 9 | — | — |
| Loom `tools:loom` | `loom` | 5 | Coarse cloth, Cloth from yarn, Linen cloth, Rug, Little rug, Wide rug, Large rug, Runner rug | — |
| Dutch stove `tools:brick_stove` | `brick_stove` | 13 | — | burns: put out and lit with fuel |
| Potter's wheel `tools:potters_wheel` | `potters_wheel` | 5 | Raw pot, Raw crucible, Raw oil lamp | — |
| Bell `tools:bell` | `bell` | 10 | — | — |
| Rain barrel `tools:rain_barrel` | `rain_barrel` | 5 | — | — |
| Rain catcher `tools:rain_catcher` | `rain_catcher` | 5 | — | — |
| Scarecrow `tools:scarecrow` | `scarecrow` | 7 | — | — |
| Soapstone stove `tools:soapstone_stove` | `soapstone_stove` | 15 | — | burns: put out and lit with fuel |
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
| Wicker coop `animals:coop_hut` | 1 | Branch, Fiber | — | — | — |
| Hide `animals:hide` | 1 | Small carcass | — | — | — |
| Pearl `animals:pearl` | 1 | Pearl mussel, Branch | — | — | — |
| Raw meat `animals:raw_meat` | 1 | Small carcass | — | — | — |
| Fluffy yarn `animals:wool_yarn` | 1 | Hare fluff | — | — | — |
| Dry bouquet `biomes:dry_bouquet` | 1 | Feather grass | — | — | — |
| Campfire `core:campfire` | 1 | Branch, Fiber | — | — | — |
| Cord `materials:cord` | 1 | Fiber | — | — | — |
| Wattle `materials:wattle` | 1 | Branch | — | — | — |
| Apple juice `plants:apple_juice` | 1 | Apple | — | — | — |
| Baked potato `plants:baked_potato` | 1 | Potato | — | — | — |
| Baked pumpkin `plants:baked_pumpkin` | 1 | Pumpkin | — | — | — |
| Bandage `plants:bandage` | 1 | Moss, Fiber | — | — | — |
| Bouquet `plants:bouquet` | 1 | Wild flowers, Fiber | — | — | — |
| Beet in brine `plants:brined_beet` | 1 | Beet, Salt | — | — | — |
| Cabbage in brine `plants:brined_cabbage` | 1 | Cabbage, Salt | — | — | — |
| Carrot in brine `plants:brined_carrot` | 1 | Carrot, Salt | — | — | — |
| Turnip in brine `plants:brined_turnip` | 1 | Turnip, Salt | — | — | — |
| Cocoa beans `plants:cocoa_beans` | 1 | Cocoa pod | — | — | — |
| Flour `plants:flour` | 1 | Seed | — | — | — |
| Flower wreath `plants:flower_wreath` | 1 | Evening primrose flowers, Fiber | — | — | — |
| Roast mushrooms `plants:fried_mushrooms` | 1 | Mushroom | — | — | — |
| Kapok `plants:kapok` | 1 | Ceiba pod | — | — | — |
| Linen thread `plants:linen_thread` | 1 | Flax stems | — | — | — |
| Roasted seeds `plants:roasted_seeds` | 1 | Sunflower seeds | — | — | — |
| Wreath of wild flowers `plants:wild_wreath` | 1 | Wild flowers, Fiber | — | — | — |
| Bottle for a message `resources:post_bottle` | 1 | Glass bottle, Branch, Bottle with a message | — | — | — |
| Bait `tools:bait` | 1 | Land | — | — | — |
| Woven hat `tools:fiber_hat` | 1 | Fiber | — | — | — |
| Pebbles `tools:sling_stone` | 1 | Stone | — | — | — |
| Torch `tools:torch` | 1 | Branch, Fiber | — | — | — |
| Whetstone `tools:whetstone` | 1 | Stone, Sand | — | — | — |
| Insect net `animals:cord_net` | 2 | Branch, Fiber | Cord | — | — |
| Roast meat `animals:roasted_meat` | 2 | Branch, Small carcass | Raw meat | — | — |
| Salted meat `animals:salted_meat` | 2 | Salt, Small carcass | Raw meat | — | — |
| Poultice `plants:poultice` | 2 | Moss, Fiber | Bandage | — | — |
| Spruce garland `plants:spruce_garland` | 2 | Branch, Cone, Rowan, Fiber | Cord | — | — |
| Spruce wreath `plants:spruce_wreath` | 2 | Branch, Cone, Rowan, Fiber | Cord | — | — |
| Bast shoes `tools:bast_shoes` | 2 | Fiber | Cord | — | — |
| Fish spear `tools:bone_leister` | 2 | Branch, Small carcass, Fiber | Bone, Cord | — | — |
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
| Roast fish `animals:roasted_fish` | 3 | Branch, Roach, Flint, Fiber | Cord | — | Fishing rod |
| Red roe `animals:salmon_roe` | 3 | Sockeye with roe, Flint, Branch, Fiber | Cord | — | Flint knife, Fishing rod |
| Salted fish `animals:salted_fish` | 3 | Salt, Roach, Branch, Flint, Fiber | Cord | — | Fishing rod |
| Tooth `animals:tooth` | 3 | Carcass, Flint, Branch, Fiber | Cord | — | Flint knife |
| Coral beads `materials:coral_beads` | 3 | Piece of coral, Fiber, Flint, Branch | Cord | — | Flint knife |
| Coral pendant `materials:coral_pendant` | 3 | Piece of coral, Fiber, Flint, Branch | Cord | — | Flint knife |
| Cut stone `materials:cut_stone` | 3 | Stone, Branch, Fiber | Cord | Workbench | Wooden pickaxe |
| Slate `materials:roof_slate` | 3 | Stone, Branch, Fiber | Cord | Workbench | Wooden pickaxe |
| Amber pendant `tools:amber_pendant` | 3 | Fiber, Flint, Branch | Cord | Amber | Flint knife |
| Arrow `tools:arrow` | 3 | Branch, Flint, Fiber | Cord | Workbench | — |
| Berry ice `tools:berry_ice` | 3 | Ice, Cranberry, Branch, Fiber | Cord | — | Wooden pickaxe |
| Bone amulet `tools:bone_amulet` | 3 | Small carcass, Fiber, Flint, Branch | Bone, Cord | — | Flint knife |
| Bone needle `tools:bone_needle` | 3 | Small carcass, Flint, Branch, Fiber | Bone, Cord | — | Flint knife |
| Drying rack `tools:drying_rack` | 3 | Branch, Fiber | Cord | Workbench | — |
| Hide rug `tools:hide_rug` | 3 | Small carcass, Branch, Fiber | Hide, Cord | Workbench | — |
| Ice deer `tools:ice_deer` | 3 | Ice, Branch, Flint, Fiber | Cord | — | Wooden pickaxe, Flint knife |
| Ice mammoth `tools:ice_mammoth` | 3 | Ice, Branch, Flint, Fiber | Cord | — | Wooden pickaxe, Flint knife |
| Ice swan `tools:ice_swan` | 3 | Ice, Branch, Flint, Fiber | Cord | — | Wooden pickaxe, Flint knife |
| Kiln `tools:kiln` | 3 | Stone, Clay, Branch, Fiber | Cord | Workbench | — |
| Sap cup `tools:latex_cup` | 3 | Coconut, Flint, Branch, Fiber | Cord | — | Flint knife |
| Pipe `tools:pipe` | 3 | Branch, Flint, Fiber | Cord | — | Flint knife |
| Shell beads `tools:shell_beads` | 3 | Seashell, Fiber, Flint, Branch | Cord | — | Flint knife |
| Stone axe `tools:stone_axe` | 3 | Flint, Branch, Fiber | Cord | Workbench | — |
| Stone pickaxe `tools:stone_pickaxe` | 3 | Flint, Branch, Fiber | Cord | Workbench | — |
| Stone scythe `tools:stone_scythe` | 3 | Flint, Branch, Fiber | Cord | Workbench | — |
| Stone sword `tools:stone_sword` | 3 | Flint, Branch, Fiber | Cord | Workbench | — |
| Hide on the wall `tools:wall_hide` | 3 | Branch, Small carcass, Fiber | Hide, Cord | Workbench | — |
| Jerky `animals:jerky` | 4 | Small carcass, Branch, Fiber | Raw meat, Cord | Drying rack, Workbench | — |
| Poncho `animals:poncho` | 4 | Hare fluff, Branch, Fiber, Small carcass, Flint | Fluffy yarn, Cord, Bone | Workbench | Bone needle, Flint knife |
| Salted roe `animals:salted_roe` | 4 | Salt, Sockeye with roe, Flint, Branch, Fiber | Red roe, Cord | — | Flint knife, Fishing rod |
| Waterer `animals:waterer` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe |
| Brick `materials:brick` | 4 | Clay, Stone, Branch, Fiber | Cord | Kiln, Workbench | — |
| Charcoal `materials:charcoal` | 4 | Log, Flint, Branch, Stone, Clay, Fiber | Cord | Kiln, Workbench | Stone axe |
| Leather `materials:leather` | 4 | Small carcass, Carcass, Branch, Flint, Fiber | Hide, Fat, Cord | Drying rack, Workbench | Flint knife |
| Log wall `materials:log_wall` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe |
| Paper `materials:paper` | 4 | Fiber, Branch | Cord | Drying rack, Workbench | — |
| Setts `materials:paving` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Planks `materials:planks` | 4 | Driftwood, Branch, Flint, Fiber | Cord | Workbench | Stone axe |
| Roof tiles `materials:roof_tiles` | 4 | Clay, Stone, Branch, Fiber | Cord | Kiln, Workbench | — |
| Whitewashed stone `materials:whitewash` | 4 | Chalk, Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Dried berries `plants:dried_berries` | 4 | Cranberry, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried fireweed `plants:dried_fireweed` | 4 | Fireweed leaves, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried mint `plants:dried_mint` | 4 | Mint sprigs, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried mushrooms `plants:dried_mushrooms` | 4 | Mushroom, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried pears `plants:dried_pears` | 4 | Pear, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Dried thyme `plants:dried_thyme` | 4 | Thyme sprigs, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Flatbread `plants:flatbread` | 4 | Seed, Stone, Clay, Branch, Fiber | Flour, Cord | Kiln, Workbench | — |
| Pastila `plants:pastila` | 4 | Apple, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Poppy-seed roll `plants:poppy_bun` | 4 | Poppy seeds, Seed, Stone, Clay, Branch, Fiber | Flour, Cord | Kiln, Workbench | — |
| Prunes `plants:prunes` | 4 | Plums, Branch, Fiber | Cord | Drying rack, Workbench | — |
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
| Rubber `tools:rubber` | 4 | Rubber tree sap, Coconut, Flint, Branch, Fiber | Cord | Sap cup | Flint knife |
| Stone bench `tools:stone_bench` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Stone table `tools:stone_table` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Straw dummy `tools:straw_dummy` | 4 | Log, Fiber, Flint, Branch | Cord | Workbench | Stone axe |
| Tallow candle `tools:tallow_candle` | 4 | Fiber, Carcass, Flint, Branch | Fat, Cord | — | Flint knife |
| Tooth necklace `tools:tooth_necklace` | 4 | Carcass, Fiber, Flint, Branch | Tooth, Cord | — | Flint knife |
| Water compass `tools:water_compass` | 4 | Lodestone, Log, Branch, Flint, Fiber | Cord | Workbench | Wooden pickaxe, Stone axe, Flint knife |
| Plank coop `animals:coop_house` | 5 | Fiber, Driftwood, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Feeder `animals:feeder` | 5 | Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Insect case `animals:insect_case` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Insect frame `animals:insect_frame` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Nest `animals:nest` | 5 | Fiber, Driftwood, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Flatbread with roe `animals:roe_flatbread` | 5 | Salt, Seed, Stone, Clay, Sockeye with roe, Flint, Branch, Fiber | Flatbread, Salted roe, Flour, Red roe, Cord | Kiln, Workbench | Flint knife, Fishing rod |
| Smokehouse `animals:smokehouse` | 5 | Stone, Clay, Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Trophy board `animals:trophy_board` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Deck boards `materials:boardwalk` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Coral on a stand `materials:table_coral` | 5 | Piece of coral, Driftwood, Flint, Branch, Fiber | Planks, Cord | Workbench | Flint knife, Stone axe |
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
| Blank note `tools:blank_note` | 5 | Fiber, Log, Branch, Flint, Stone, Clay | Paper, Charcoal, Cord | Drying rack, Kiln, Workbench | Stone axe |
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
| Ice lantern `tools:ice_lantern` | 5 | Ice, Fiber, Branch, Flint, Carcass | Tallow candle, Fat, Cord | — | Wooden pickaxe, Flint knife |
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
| Ball `tools:rubber_ball` | 5 | Rubber tree sap, Branch, Fiber, Coconut, Flint | Rubber, Cord | Workbench, Sap cup | Flint knife |
| Sandals `tools:sandals` | 5 | Fiber, Branch, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Sign `tools:sign` | 5 | Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Signpost `tools:signpost` | 5 | Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Stool `tools:stool` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Straw target `tools:straw_target` | 5 | Fiber, Driftwood, Branch, Flint | Cord, Planks | Workbench | Stone axe |
| Table `tools:table` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Bread in a bowl `tools:table_bread` | 5 | Driftwood, Branch, Seed, Flint, Stone, Clay, Fiber | Planks, Flatbread, Flour, Cord | Workbench, Kiln | Stone axe |
| Box for travellers `tools:travel_box` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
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
| Smoked fish `animals:smoked_fish` | 6 | Roach, Stone, Clay, Branch, Flint, Driftwood, Fiber | Planks, Cord | Smokehouse, Workbench | Fishing rod, Stone axe |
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
| Pickled mushrooms `plants:pickled_mushrooms` | 6 | Vinegar, Cider, Mushroom, Apple, Branch, Driftwood, Fiber, Flint | Apple juice, Planks, Cord | Fermenting barrel, Workbench | Stone axe |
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
| Copper gold pan `tools:copper_gold_pan` | 7 | Copper ore, Branch, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper hoe `tools:copper_hoe` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper knife `tools:copper_knife` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper needle `tools:copper_needle` | 7 | Copper ore, Branch, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper pickaxe `tools:copper_pickaxe` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper ring `tools:copper_ring` | 7 | Copper ore, Branch, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper scythe `tools:copper_scythe` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper shovel `tools:copper_shovel` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper sickle `tools:copper_sickle` | 7 | Branch, Copper ore, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper sword `tools:copper_sword` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper watering can `tools:copper_watering_can` | 7 | Copper ore, Branch, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Feather bed `tools:feather_bed` | 7 | Ceiba pod, Fiber, Branch, Small carcass, Flint, Driftwood | Kapok, Cloth, Cord, Bone, Planks | Loom, Workbench | Bone needle, Flint knife, Stone axe |
| Floating lantern `tools:floating_lantern` | 7 | Branch, Fiber, Carcass, Driftwood, Flint | Cloth, Tallow candle, Cord, Fat, Planks | Loom, Workbench | Flint knife, Stone axe |
| Glass jar `tools:glow_lamp_empty` | 7 | Sand, Fiber, Branch, Log, Stone, Clay, Flint | Glass, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Stone axe |
| Rope with a grappling hook `tools:grapple` | 7 | Copper ore, Fiber, Branch, Log, Stone, Clay, Flint | Copper ingot, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Greenhouse `tools:greenhouse` | 7 | Sand, Driftwood, Fiber, Branch, Log, Stone, Clay, Flint | Glass, Planks, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Stone axe |
| Hood `tools:hood` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Ice auger `tools:ice_auger` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Kilt `tools:kilt` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Kite `tools:kite` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Workbench, Loom | Stone axe |
| Linen shirt `tools:linen_shirt` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Linen trousers `tools:linen_trousers` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Glass mirror `tools:mirror_glass` | 7 | Sand, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Glass, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Empty oil lamp `tools:oil_lamp_empty` | 7 | Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw oil lamp, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Pillow `tools:pillow` | 7 | Feather, Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Loom, Workbench | Bone needle, Flint knife, Stone axe |
| Clay pot `tools:pot` | 7 | Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Rubber boots `tools:rubber_boots` | 7 | Rubber tree sap, Branch, Fiber, Coconut, Flint, Driftwood | Rubber, Cloth, Cord, Planks | Workbench, Loom, Sap cup | Flint knife, Stone axe |
| Rug `tools:rug` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Loom, Workbench | Stone axe |
| Large rug `tools:rug_large` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Loom, Workbench | Stone axe |
| Little rug `tools:rug_mat` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Loom, Workbench | Stone axe |
| Runner rug `tools:rug_runner` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Loom, Workbench | Stone axe |
| Wide rug `tools:rug_wide` | 7 | Branch, Fiber, Driftwood, Flint | Cloth, Cord, Planks | Loom, Workbench | Stone axe |
| Scarecrow `tools:scarecrow` | 7 | Fiber, Driftwood, Branch, Flint | Planks, Cloth, Cord | Workbench, Loom | Stone axe |
| Stone bed `tools:stone_bed` | 7 | Stone, Branch, Fiber, Driftwood, Flint | Cut stone, Cloth, Cord, Planks | Workbench, Loom | Wooden pickaxe, Stone axe |
| Sundial `tools:sundial` | 7 | Stone, Copper ore, Branch, Log, Clay, Fiber, Flint | Cut stone, Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Swimming vest `tools:swim_vest` | 7 | Ceiba pod, Fiber, Branch, Small carcass, Flint, Driftwood | Kapok, Cloth, Cord, Bone, Planks | Loom, Workbench | Bone needle, Flint knife, Stone axe |
| Mugs `tools:table_cups` | 7 | Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Jug `tools:table_jug` | 7 | Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Canvas tent `tools:tent` | 7 | Branch, Fiber, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Loom, Workbench | Bone needle, Flint knife, Stone axe |
| Window `tools:window` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 1×2 `tools:window_1x2` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 2×1 `tools:window_2x1` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 2×2 `tools:window_2x2` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 3×2 `tools:window_3x2` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Bed `tools:wooden_bed` | 7 | Driftwood, Branch, Fiber, Flint | Planks, Cloth, Cord | Workbench, Loom | Stone axe |
| Boiled egg `animals:boiled_egg` | 8 | Egg, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Shellfish chowder `animals:clam_chowder` | 8 | Clam, Carrot, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Fish soup `animals:fish_soup` | 8 | Carrot, Waterskin with water, Roach, Branch, Flint, Fiber, Clay, Stone, Small carcass, Carcass, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Fishing rod, Bone needle, Flint knife, Stone axe |
| Fried eggs `animals:fried_eggs` | 8 | Egg, Carcass, Flint, Branch, Clay, Stone, Fiber, Driftwood | Fat, Raw pot, Cord, Planks | Kiln, Potter's wheel, Workbench | Clay pot, Flint knife, Stone axe |
| Meat stew `animals:meat_stew` | 8 | Turnip, Carrot, Waterskin with water, Small carcass, Fiber, Clay, Stone, Carcass, Branch, Flint, Driftwood | Raw meat, Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Mushroom omelette `animals:omelette` | 8 | Egg, Mushroom, Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Bone glue `materials:bone_glue` | 8 | Branch, Small carcass, Clay, Stone, Driftwood, Fiber, Flint | Bone, Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Tar `materials:tar` | 8 | Log, Flint, Branch, Stone, Clay, Fiber, Driftwood | Cord, Raw pot, Planks | Kiln, Workbench, Potter's wheel | Stone axe, Clay pot |
| Tin ingot `materials:tin_bar` | 8 | Tin ore, Log, Stone, Clay, Copper ore, Driftwood, Flint, Branch, Fiber | Charcoal, Copper ingot, Planks, Brick, Cord | Forge, Kiln, Workbench | Copper pickaxe, Stone axe, Wooden pickaxe |
| Apple jam `plants:apple_jam` | 8 | Apple, Honeycomb, Clay, Log, Stone, Driftwood, Fiber, Branch, Flint | Honey, Raw pot, Planks, Cord | Log hive, Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Beer wort `plants:beer_wort` | 8 | Seed, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Blueberry jam `plants:blueberry_jam` | 8 | Blueberry, Honeycomb, Clay, Log, Stone, Driftwood, Fiber, Branch, Flint | Honey, Raw pot, Planks, Cord | Log hive, Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Borscht `plants:borscht` | 8 | Beet, Cabbage, Potato, Onion, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Cherry jam `plants:cherry_jam` | 8 | Cherries, Honeycomb, Clay, Log, Stone, Driftwood, Fiber, Branch, Flint | Honey, Raw pot, Planks, Cord | Log hive, Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Chocolate `plants:chocolate` | 8 | Cocoa pod, Honeycomb, Clay, Log, Stone, Driftwood, Fiber, Branch, Flint | Cocoa beans, Honey, Raw pot, Planks, Cord | Log hive, Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Cloudberry jam `plants:cloudberry_jam` | 8 | Cloudberry, Honeycomb, Clay, Log, Stone, Driftwood, Fiber, Branch, Flint | Honey, Raw pot, Planks, Cord | Log hive, Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Cranberry jam `plants:cranberry_jam` | 8 | Cranberry, Honeycomb, Clay, Log, Stone, Driftwood, Fiber, Branch, Flint | Honey, Raw pot, Planks, Cord | Log hive, Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Currant jam `plants:currant_jam` | 8 | Currant, Honeycomb, Clay, Log, Stone, Driftwood, Fiber, Branch, Flint | Honey, Raw pot, Planks, Cord | Log hive, Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Black dye `plants:dye_black` | 8 | Waterskin with water, Log, Flint, Branch, Stone, Clay, Fiber, Small carcass, Carcass, Driftwood | Charcoal, Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Workbench, Drying rack, Potter's wheel | Clay pot, Stone axe, Bone needle, Flint knife |
| Blue dye `plants:dye_blue` | 8 | Woad leaves, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Brown dye `plants:dye_brown` | 8 | Acorn, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Gold dye `plants:dye_gold` | 8 | Goldbloom, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Green dye `plants:dye_green` | 8 | Nettle leaves, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Grey dye `plants:dye_grey` | 8 | Ash, Waterskin with water, Branch, Fiber, Clay, Stone, Small carcass, Carcass, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Campfire, Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Ochre dye `plants:dye_ochre` | 8 | Ochre, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Pink dye `plants:dye_pink` | 8 | Waterskin with water, Cranberry, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Purple dye `plants:dye_purple` | 8 | Murex snail, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Red dye `plants:dye_red` | 8 | Madder root, Waterskin with water, Branch, Driftwood, Fiber, Clay, Stone, Small carcass, Carcass, Flint | Waterskin, Planks, Leather, Cord, Raw pot, Hide, Fat, Bone | Workbench, Kiln, Drying rack, Potter's wheel | Wooden shovel, Clay pot, Bone needle, Stone axe, Flint knife |
| Rust dye `plants:dye_rust` | 8 | Rustwort, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Silver dye `plants:dye_silver` | 8 | Silverweed, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Slate dye `plants:dye_slate` | 8 | Tinwort, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Blue-green dye `plants:dye_teal` | 8 | Copperwort, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Violet dye `plants:dye_violet` | 8 | Blueberry, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| White dye `plants:dye_white` | 8 | Chalk, Waterskin with water, Branch, Fiber, Clay, Stone, Small carcass, Carcass, Flint, Driftwood | Waterskin, Cord, Leather, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Wooden pickaxe, Clay pot, Bone needle, Flint knife, Stone axe |
| Yellow dye `plants:dye_yellow` | 8 | Evening primrose flowers, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Fireweed tea `plants:fireweed_tea` | 8 | Waterskin with water, Fireweed leaves, Branch, Fiber, Clay, Stone, Small carcass, Carcass, Flint, Driftwood | Dried fireweed, Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Drying rack, Kiln, Workbench, Potter's wheel | Clay pot, Bone needle, Flint knife, Stone axe |
| Herbal blend `plants:herbal_blend` | 8 | Waterskin with water, Thyme sprigs, Mint sprigs, Fireweed leaves, Branch, Fiber, Clay, Stone, Small carcass, Carcass, Flint, Driftwood | Dried thyme, Dried mint, Dried fireweed, Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Drying rack, Kiln, Workbench, Potter's wheel | Clay pot, Bone needle, Flint knife, Stone axe |
| Hot cocoa `plants:hot_cocoa` | 8 | Waterskin with water, Cocoa pod, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Cocoa beans, Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Mint tea `plants:mint_tea` | 8 | Waterskin with water, Mint sprigs, Branch, Fiber, Clay, Stone, Small carcass, Carcass, Flint, Driftwood | Dried mint, Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Drying rack, Kiln, Workbench, Potter's wheel | Clay pot, Bone needle, Flint knife, Stone axe |
| Mushroom stew `plants:mushroom_stew` | 8 | Turnip, Waterskin with water, Mushroom, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Nettle salve `plants:nettle_salve` | 8 | Nettle leaves, Carcass, Flint, Branch, Clay, Stone, Fiber, Driftwood | Fat, Raw pot, Cord, Planks | Kiln, Potter's wheel, Workbench | Clay pot, Flint knife, Stone axe |
| Pear jam `plants:pear_jam` | 8 | Pear, Honeycomb, Clay, Log, Stone, Driftwood, Fiber, Branch, Flint | Honey, Raw pot, Planks, Cord | Log hive, Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Plum jam `plants:plum_jam` | 8 | Plums, Honeycomb, Clay, Log, Stone, Driftwood, Fiber, Branch, Flint | Honey, Raw pot, Planks, Cord | Log hive, Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Primrose tea `plants:primrose_tea` | 8 | Evening primrose flowers, Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Raspberry jam `plants:raspberry_jam` | 8 | Raspberry, Honeycomb, Clay, Log, Stone, Driftwood, Fiber, Branch, Flint | Honey, Raw pot, Planks, Cord | Log hive, Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Roasted acorns `plants:roasted_acorns` | 8 | Acorn, Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Rose hip jam `plants:rosehip_jam` | 8 | Rose hip, Honeycomb, Clay, Log, Stone, Driftwood, Fiber, Branch, Flint | Honey, Raw pot, Planks, Cord | Log hive, Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Rosehip tea `plants:rosehip_tea` | 8 | Waterskin with water, Rose hip, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Rowan jam `plants:rowan_jam` | 8 | Rowan, Honeycomb, Clay, Log, Stone, Driftwood, Fiber, Branch, Flint | Honey, Raw pot, Planks, Cord | Log hive, Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Shchi `plants:shchi` | 8 | Cabbage, Potato, Onion, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Smoker `plants:smoker` | 8 | Fiber, Branch, Clay, Stone, Driftwood, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Thyme tea `plants:thyme_tea` | 8 | Waterskin with water, Thyme sprigs, Branch, Fiber, Clay, Stone, Small carcass, Carcass, Flint, Driftwood | Dried thyme, Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Drying rack, Kiln, Workbench, Potter's wheel | Clay pot, Bone needle, Flint knife, Stone axe |
| Vegetable stew `plants:vegetable_stew` | 8 | Turnip, Carrot, Peas, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Boiled crayfish `tools:boiled_crayfish` | 8 | Crayfish, Waterskin with water, Branch, Fiber, Clay, Stone, Small carcass, Carcass, Flint, Driftwood | Waterskin, Cord, Leather, Raw pot, Hide, Fat, Bone, Planks | Crayfish trap, Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Crayfish soup `tools:crayfish_soup` | 8 | Crayfish, Carrot, Waterskin with water, Branch, Fiber, Clay, Stone, Small carcass, Carcass, Flint, Driftwood | Waterskin, Cord, Leather, Raw pot, Hide, Fat, Bone, Planks | Crayfish trap, Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Mushroom lamp `tools:glow_lamp` | 8 | Glowing mushroom, Sand, Fiber, Branch, Log, Stone, Clay, Flint | Glass jar, Glass, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Stone axe |
| Vase of flowers `tools:table_vase` | 8 | Wild flowers, Fiber, Clay, Stone, Branch, Driftwood, Flint | Bouquet, Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Bronze ingot `materials:bronze_bar` | 9 | Copper ore, Tin ore, Log, Stone, Clay, Branch, Flint, Sand, Fiber, Driftwood | Copper ingot, Tin ingot, Charcoal, Brick, Raw crucible, Cord, Planks | Forge, Kiln, Workbench, Potter's wheel | Crucible, Wooden pickaxe, Copper pickaxe, Stone axe |
| Green roof tiles `materials:roof_green` | 9 | Clay, Nettle leaves, Waterskin with water, Stone, Branch, Fiber, Small carcass, Carcass, Flint, Driftwood | Roof tiles, Green dye, Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Workbench, Drying rack, Potter's wheel | Clay pot, Bone needle, Flint knife, Stone axe |
| Healing balm `plants:healing_balm` | 9 | Moss, Nettle leaves, Thyme sprigs, Carcass, Branch, Clay, Stone, Flint, Fiber, Driftwood | Nettle salve, Dried thyme, Fat, Raw pot, Cord, Planks | Drying rack, Kiln, Workbench, Potter's wheel | Clay pot, Flint knife, Stone axe |
| Rowing boat `tools:boat` | 9 | Driftwood, Log, Branch, Flint, Stone, Clay, Fiber | Planks, Tar, Cord, Raw pot | Workbench, Kiln, Potter's wheel | Stone axe, Clay pot |
| Composite bow `tools:composite_bow` | 9 | Small carcass, Branch, Driftwood, Fiber, Carcass, Flint, Clay, Stone | Bone, Bone glue, Leather, Planks, Cord, Hide, Fat, Raw pot | Workbench, Drying rack, Kiln, Potter's wheel | Wooden bow, Clay pot, Stone axe, Flint knife |
| Drip barrel `tools:drip_barrel` | 9 | Driftwood, Fiber, Log, Branch, Flint, Stone, Clay | Planks, Cord, Tar, Raw pot | Workbench, Kiln, Potter's wheel | Stone axe, Clay pot |
| Lantern `tools:lantern` | 9 | Sand, Copper ore, Log, Branch, Stone, Clay, Flint, Fiber, Driftwood | Glass, Copper ingot, Tar, Charcoal, Cord, Brick, Raw pot, Planks | Workbench, Forge, Kiln, Potter's wheel | Wooden pickaxe, Stone axe, Clay pot |
| Tar torch `tools:tar_torch` | 9 | Branch, Log, Fiber, Flint, Stone, Clay, Driftwood | Cloth, Tar, Cord, Planks, Raw pot | Loom, Kiln, Workbench, Potter's wheel | Stone axe, Clay pot |
| Tarred cloak `tools:tarred_cloak` | 9 | Log, Fiber, Branch, Flint, Stone, Clay, Small carcass, Driftwood | Cloth, Tar, Cord, Bone, Planks, Raw pot | Workbench, Loom, Kiln, Potter's wheel | Bone needle, Stone axe, Clay pot, Flint knife |
| Bell `tools:bell` | 10 | Driftwood, Fiber, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Sand | Bronze ingot, Planks, Cord, Copper ingot, Tin ingot, Charcoal, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze axe `tools:bronze_axe` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze knife `tools:bronze_knife` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze needle `tools:bronze_needle` | 10 | Branch, Copper ore, Tin ore, Log, Stone, Clay, Fiber, Flint, Sand, Driftwood | Bronze ingot, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible, Planks | Workbench, Forge, Kiln, Potter's wheel | Crucible, Wooden pickaxe, Copper pickaxe, Stone axe |
| Bronze pickaxe `tools:bronze_pickaxe` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze scythe `tools:bronze_scythe` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze shovel `tools:bronze_shovel` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze spear `tools:bronze_spear` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze sword `tools:bronze_sword` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze mirror `tools:mirror_bronze` | 10 | Branch, Copper ore, Tin ore, Log, Stone, Clay, Fiber, Flint, Sand, Driftwood | Bronze ingot, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible, Planks | Workbench, Forge, Kiln, Potter's wheel | Crucible, Wooden pickaxe, Copper pickaxe, Stone axe |
| Bloom `materials:iron_bloom` | 11 | Iron ore, Log, Clay, Stone, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Cord, Raw crucible | Bloomery, Kiln, Workbench, Forge, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Platinum ingot `materials:platinum_bar` | 11 | Platinum ore, Log, Stone, Clay, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Cord, Raw crucible | Forge, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Silver ingot `materials:silver_bar` | 11 | Silver ore, Log, Stone, Clay, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Cord, Raw crucible | Forge, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron ingot `materials:iron_bar` | 12 | Iron ore, Log, Stone, Clay, Flint, Branch, Driftwood, Fiber, Copper ore, Tin ore, Sand | Bloom, Charcoal, Brick, Bronze ingot, Planks, Cord, Copper ingot, Tin ingot, Raw crucible | Forge, Bloomery, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Silver mirror `tools:mirror_silver` | 12 | Silver ore, Branch, Log, Stone, Clay, Fiber, Driftwood, Flint, Copper ore, Tin ore, Sand | Silver ingot, Charcoal, Cord, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Steel ingot `materials:steel_bar` | 13 | Log, Clay, Stone, Iron ore, Flint, Branch, Sand, Fiber, Driftwood, Copper ore, Tin ore | Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot | Bloomery, Forge, Kiln, Workbench, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Anvil `tools:anvil` | 13 | Log, Flint, Branch, Iron ore, Stone, Clay, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Bloom, Charcoal, Cord, Brick, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Workbench, Forge, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Dutch stove `tools:brick_stove` | 13 | Clay, Branch, Iron ore, Log, Stone, Fiber, Flint, Driftwood, Copper ore, Tin ore, Sand | Brick, Iron ingot, Bloom, Charcoal, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Workbench, Kiln, Forge, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Pearl ring `animals:pearl_ring` | 14 | Pearl mussel, Branch, Silver ore, Log, Stone, Clay, Flint, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Pearl, Silver ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Gold block `materials:gold_block` | 14 | Grains of gold, Log, Stone, Clay, Flint, Branch, Iron ore, Fiber, Driftwood, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Brick, Bloom, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Gold pan, Stone axe, Flint knife, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Platinum block `materials:platinum_block` | 14 | Platinum ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Platinum ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Silver block `materials:silver_block` | 14 | Silver ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Silver ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Rock crystal pendant `tools:crystal_pendant` | 14 | Rock crystal, Silver ore, Fiber, Branch, Log, Stone, Clay, Flint, Driftwood, Iron ore, Copper ore, Tin ore, Sand | Silver ingot, Cord, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Wooden pickaxe, Bronze pickaxe, Stone axe, Crucible, Copper pickaxe |
| Gold circlet `tools:gold_circlet` | 14 | Rock crystal, Grains of gold, Branch, Log, Stone, Clay, Fiber, Flint, Iron ore, Driftwood, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Cord, Iron ingot, Brick, Bloom, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Wooden pickaxe, Gold pan, Stone axe, Flint knife, Bronze pickaxe, Crucible, Copper pickaxe |
| Gold goblet `tools:gold_goblet` | 14 | Grains of gold, Log, Stone, Clay, Flint, Branch, Iron ore, Fiber, Driftwood, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Brick, Bloom, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Gold pan, Stone axe, Flint knife, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Gold ring `tools:gold_ring` | 14 | Grains of gold, Log, Stone, Clay, Flint, Branch, Iron ore, Fiber, Driftwood, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Brick, Bloom, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Gold pan, Stone axe, Flint knife, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron axe `tools:iron_axe` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron bed `tools:iron_bed` | 14 | Log, Iron ore, Fiber, Stone, Clay, Branch, Flint, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Cloth, Bloom, Charcoal, Cord, Brick, Planks, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Loom, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron chair `tools:iron_chair` | 14 | Log, Iron ore, Fiber, Stone, Clay, Branch, Flint, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Cloth, Bloom, Charcoal, Cord, Brick, Planks, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Loom, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron hoe `tools:iron_hoe` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron knife `tools:iron_knife` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron needle `tools:iron_needle` | 14 | Log, Iron ore, Stone, Clay, Flint, Branch, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Bloom, Charcoal, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron pickaxe `tools:iron_pickaxe` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Safe `tools:iron_safe` | 14 | Log, Iron ore, Stone, Clay, Flint, Branch, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Bloom, Charcoal, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron scythe `tools:iron_scythe` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron shovel `tools:iron_shovel` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron sickle `tools:iron_sickle` | 14 | Branch, Log, Iron ore, Stone, Clay, Flint, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Bloom, Charcoal, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron skates `tools:iron_skates` | 14 | Small carcass, Log, Iron ore, Stone, Clay, Flint, Branch, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Hide, Bloom, Charcoal, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron spear `tools:iron_spear` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron sword `tools:iron_sword` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron watering can `tools:iron_watering_can` | 14 | Log, Iron ore, Stone, Clay, Flint, Branch, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Bloom, Charcoal, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Silver goblet `tools:silver_goblet` | 14 | Silver ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Silver ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Silver ring `tools:silver_ring` | 14 | Silver ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Silver ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Steel axe `tools:steel_axe` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel knife `tools:steel_knife` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel needle `tools:steel_needle` | 14 | Log, Clay, Stone, Iron ore, Flint, Branch, Sand, Fiber, Driftwood, Copper ore, Tin ore | Steel ingot, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel pickaxe `tools:steel_pickaxe` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel scythe `tools:steel_scythe` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel shovel `tools:steel_shovel` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel sword `tools:steel_sword` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Candlestick `tools:table_candle` | 14 | Fiber, Log, Iron ore, Carcass, Stone, Clay, Flint, Branch, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Tallow candle, Bloom, Charcoal, Fat, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Flint knife, Crucible, Wooden pickaxe, Copper pickaxe |
| Golden root tea `plants:golden_root_tea` | 15 | Golden root, Waterskin with water, Driftwood, Fiber, Clay, Log, Stone, Iron ore, Small carcass, Carcass, Branch, Flint, Copper ore, Tin ore, Sand | Waterskin, Iron ingot, Planks, Leather, Cord, Raw pot, Bloom, Charcoal, Hide, Fat, Bone, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Kiln, Forge, Workbench, Drying rack, Potter's wheel, Bloomery | Iron shovel, Clay pot, Bone needle, Stone axe, Flint knife, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Cut basalt `resources:cut_basalt` | 15 | Basalt, Branch, Driftwood, Fiber, Log, Iron ore, Stone, Clay, Flint, Copper ore, Tin ore, Sand | Iron ingot, Planks, Cord, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Wooden pickaxe, Stone axe, Bronze pickaxe, Crucible, Copper pickaxe |
| Compass `tools:compass` | 15 | Copper ore, Sand, Log, Branch, Stone, Clay, Iron ore, Flint, Fiber, Driftwood, Tin ore | Copper ingot, Glass, Iron ingot, Charcoal, Bloom, Cord, Brick, Bronze ingot, Planks, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Iron needle, Wooden pickaxe, Stone axe, Bronze pickaxe, Crucible, Copper pickaxe |
| Ivory-handled axe `tools:ivory_axe` | 15 | Mammoth tusk, Log, Clay, Stone, Driftwood, Iron ore, Flint, Branch, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Iron ingot, Charcoal, Planks, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Steel pickaxe, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Ivory flute `tools:ivory_flute` | 15 | Mammoth tusk, Flint, Branch, Driftwood, Fiber, Log, Clay, Stone, Iron ore, Sand, Copper ore, Tin ore | Steel ingot, Planks, Cord, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Steel pickaxe, Flint knife, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Ivory-handled knife `tools:ivory_knife` | 15 | Mammoth tusk, Log, Clay, Stone, Driftwood, Iron ore, Flint, Branch, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Iron ingot, Charcoal, Planks, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Steel pickaxe, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Ivory mammoth `tools:ivory_mammoth` | 15 | Mammoth tusk, Flint, Branch, Driftwood, Fiber, Log, Clay, Stone, Iron ore, Sand, Copper ore, Tin ore | Steel ingot, Planks, Cord, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Steel pickaxe, Flint knife, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Ivory owl `tools:ivory_owl` | 15 | Mammoth tusk, Flint, Branch, Driftwood, Fiber, Log, Clay, Stone, Iron ore, Sand, Copper ore, Tin ore | Steel ingot, Planks, Cord, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Steel pickaxe, Flint knife, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Ivory-handled pickaxe `tools:ivory_pickaxe` | 15 | Mammoth tusk, Log, Clay, Stone, Driftwood, Iron ore, Flint, Branch, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Iron ingot, Charcoal, Planks, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Steel pickaxe, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Ivory seal `tools:ivory_seal` | 15 | Mammoth tusk, Flint, Branch, Driftwood, Fiber, Log, Clay, Stone, Iron ore, Sand, Copper ore, Tin ore | Steel ingot, Planks, Cord, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Steel pickaxe, Flint knife, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Ivory-handled shovel `tools:ivory_shovel` | 15 | Mammoth tusk, Log, Clay, Stone, Driftwood, Iron ore, Flint, Branch, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Iron ingot, Charcoal, Planks, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Steel pickaxe, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Ivory-handled sword `tools:ivory_sword` | 15 | Mammoth tusk, Log, Clay, Stone, Driftwood, Iron ore, Flint, Branch, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Iron ingot, Charcoal, Planks, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Steel pickaxe, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Red planks `tools:mahogany_planks` | 15 | Mahogany log, Branch, Flint, Driftwood, Fiber, Log, Iron ore, Stone, Clay, Copper ore, Tin ore, Sand | Iron ingot, Planks, Cord, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Iron axe, Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Obsidian mirror `tools:mirror_obsidian` | 15 | Sand, Branch, Driftwood, Fiber, Log, Clay, Stone, Flint, Iron ore, Copper ore, Tin ore | Steel ingot, Planks, Cord, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Bronze ingot, Copper ingot, Tin ingot | Obsidian, Workbench, Anvil, Bloomery, Forge, Kiln, Potter's wheel | Steel pickaxe, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Obsidian knife `tools:obsidian_knife` | 15 | Branch, Fiber, Driftwood, Log, Clay, Stone, Flint, Iron ore, Sand, Copper ore, Tin ore | Cord, Steel ingot, Planks, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Bronze ingot, Copper ingot, Tin ingot | Obsidian, Workbench, Anvil, Bloomery, Forge, Kiln, Potter's wheel | Steel pickaxe, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Obsidian sword `tools:obsidian_sword` | 15 | Driftwood, Fiber, Branch, Flint, Log, Clay, Stone, Iron ore, Sand, Copper ore, Tin ore | Planks, Cord, Steel ingot, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Bronze ingot, Copper ingot, Tin ingot | Obsidian, Workbench, Anvil, Bloomery, Forge, Kiln, Potter's wheel | Steel pickaxe, Stone axe, Crucible, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Soapstone lamp `tools:soapstone_lamp` | 15 | Soapstone, Carcass, Flint, Branch, Driftwood, Fiber, Log, Iron ore, Stone, Clay, Copper ore, Tin ore, Sand | Fat, Iron ingot, Planks, Cord, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Flint knife, Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Soapstone stove `tools:soapstone_stove` | 15 | Soapstone, Branch, Driftwood, Fiber, Log, Iron ore, Stone, Clay, Flint, Copper ore, Tin ore, Sand | Iron ingot, Planks, Cord, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Sulphur lantern `tools:sulfur_lantern` | 15 | Sulphur, Sand, Copper ore, Branch, Log, Stone, Clay, Driftwood, Fiber, Flint, Iron ore, Tin ore | Glass, Copper ingot, Charcoal, Iron ingot, Planks, Cord, Brick, Bloom, Bronze ingot, Tin ingot, Raw crucible | Workbench, Forge, Anvil, Kiln, Bloomery, Potter's wheel | Iron pickaxe, Wooden pickaxe, Stone axe, Bronze pickaxe, Crucible, Copper pickaxe |
| Sulphur torch `tools:sulfur_torch` | 15 | Branch, Sulphur, Fiber, Driftwood, Log, Iron ore, Stone, Clay, Flint, Copper ore, Tin ore, Sand | Cloth, Cord, Iron ingot, Planks, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Loom, Anvil, Workbench, Forge, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Tusk arch `tools:tusk_arch` | 15 | Mammoth tusk, Stone, Branch, Driftwood, Fiber, Log, Clay, Flint, Iron ore, Sand, Copper ore, Tin ore | Steel ingot, Planks, Cord, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Bronze ingot, Copper ingot, Tin ingot | Workbench, Anvil, Bloomery, Forge, Kiln, Potter's wheel | Steel pickaxe, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Canoe `tools:canoe` | 16 | Mahogany log, Log, Branch, Flint, Stone, Clay, Fiber, Driftwood, Iron ore, Copper ore, Tin ore, Sand | Red planks, Tar, Cord, Iron ingot, Planks, Raw pot, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Kiln, Anvil, Forge, Potter's wheel, Bloomery | Iron axe, Stone axe, Clay pot, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Canopy bed `tools:canopy_bed` | 16 | Mahogany log, Branch, Fiber, Ceiba pod, Flint, Driftwood, Small carcass, Log, Iron ore, Stone, Clay, Copper ore, Tin ore, Sand | Red planks, Cloth, Cord, Kapok, Iron ingot, Planks, Bone, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Feather bed, Workbench, Loom, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Iron axe, Stone axe, Bone needle, Flint knife, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Rocking chair `tools:rocking_chair` | 16 | Mahogany log, Branch, Flint, Fiber, Driftwood, Log, Iron ore, Stone, Clay, Copper ore, Tin ore, Sand | Red planks, Cord, Iron ingot, Planks, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Iron axe, Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Grandfather clock `tools:tall_clock` | 16 | Mahogany log, Sand, Branch, Log, Copper ore, Tin ore, Flint, Stone, Clay, Fiber, Driftwood, Iron ore | Red planks, Glass, Bronze ingot, Charcoal, Copper ingot, Tin ingot, Cord, Iron ingot, Planks, Brick, Raw crucible, Bloom | Workbench, Forge, Kiln, Anvil, Potter's wheel, Bloomery | Iron axe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe, Bronze pickaxe |

## Map of the eras

An era is a step of progress (`core/data/eras.yaml`, section 9 of [BUNDLE_SYSTEM.md](../specifications/BUNDLE_SYSTEM.md));
in the game it forbids nothing. A thing's era is the earliest it can be had in: for a thing made, the latest
era of what its recipe needs (materials, a thing in the bag, a station, tools); for one got out of the world,
the era of the earliest tool that can; for one the start sets down, the first; but not before the era the item
names (`era`). In bold: the items that name their era, they open the step. In each era the things by kind,
from the smaller depth to the larger.

### 0. Survival without tools `core:foraging`

Gathering by hand: branches, fiber, stones, berries and mushrooms; simple things made from them by hand. Chains of up to 2 steps from the start.

- Tools: Whetstone.
- Stations: Wicker coop.
- Materials: Rot, Feather grass, Poppy seeds, Copperwort, Wasp nest, Woad leaves, Fiber, Piece of coral, Moss, Seashell, Feather, Ochre, Murex snail, Flint, Branch, Cocoa pod, Small carcass, Carcass, Nettle leaves, Sundew leaves, Driftwood, Manure, Weeds, Rustwort, Tinwort, Bottle with a message, Glass bottle, Bottle of water, Traveller's note, Sheet of notes, Piece of a map, Goldbloom, Silverweed, Hare fluff, Flax stems, Wild flowers, Evening primrose flowers, Live hen, Live rooster, Live chick, Thyme sprigs, Mint sprigs, Fireweed leaves, Kapok, Bait, Pebbles, Hide, Bone, Bottle for a message, Bottle with a message, Fluffy yarn, Linen thread, Bouquet, Flour, Pearl, Cocoa beans, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine.
- Food: Blueberry, Prickly pear fruit, Cranberry, Frosted cranberries, Currant, Beet, Cabbage, Carrot, Mushroom, Glowing mushroom, Morels, Honey fungus, Porcini, Chanterelles, Fly agaric, Onion, Peas, Potato, Raspberry, Turnip, Guelder rose berries, Frosted guelder rose, Cloudberry, Apple, Banana, Cherries, Coconut, Rowan, Frosted rowan, Pear, Plums, Puffball, Seaweed, Pumpkin, Sunflower seeds, Egg, Clam, Pearl mussel, Rose hip, Frosted rose hips, Roast mushrooms, Baked potato, Raw meat, Baked pumpkin, Roasted seeds, Baked shellfish, Apple juice, Roast meat, Salted meat.
- Healing: Bandage, Poultice.
- Clothes and bags: Woven hat, Wreath of wild flowers, Flower wreath.
- Construction: Stairs.
- Blocks: Peat, Salt, Snow, Land, Sand, Clay, Stone, Wattle.
- Furniture: Traveller's chest.
- Planting: Red tulip bulb, Yellow tulip bulb, White tulip bulb, Pink tulip bulb, Copperwort seeds, Cactus seeds, Cattail seeds, Clover seeds, Cranberry seeds, Fern spores, Herb seeds, Sedge seeds, Tall grass seeds, Meadow herb seeds, Yellow flower seeds, White flower seeds, Red flower seeds, Pink flower seeds, Orange flower seeds, Violet flower seeds, Blue flower seeds, Beet seeds, Cabbage seeds, Carrot seeds, Madder seeds, Mimosa seeds, Monstera seeds, Mushroom spores, Glowing mushroom spores, Morel spores, Honey fungus spores, Porcini spores, Chanterelle spores, Fly agaric spores, Onion seeds, Seed potato, Reed seeds, Turnip seeds, Water lily seeds, Woad seeds, Moss spores, Cloudberry seeds, Acacia pod, Apple seeds, Birch catkin, Bird cherry, Ceiba pod, Rubber tree seed, Mahogany seed, Cherry pit, Fan palm fruit, Fir cone, Larch cone, Linden nutlets, Mangrove propagule, Maple samara, Acorn, Sprouted coconut, Pine cone, Poplar fluff, Red maple samara, Rowan seeds, Cone, Willow catkin, Nettle seeds, Pear seeds, Plum pit, Puffball spores, Sundew seeds, Pumpkin seeds, Rustwort seeds, Tinwort seeds, Goldbloom seeds, Silverweed seeds, Flax seeds, Seed, Evening primrose seeds, Thyme seeds, Mint seeds, Fireweed seeds.
- Decor: Cross, Stone cross, Headstone, Cairn, Collectible card, Amber, Dry bouquet.

### 1. Primitive tools `core:primitive`

Cord, campfire, workbench, stone and wooden tools, logs and planks, chest. Chains of up to 6 steps from the start.

- Tools: Fishing rod, Sling, **Insect net**, Stone hoe, Ice pick, Winter rod, **Fish spear**, Flint knife, Wooden pickaxe, Wooden scythe, Stone sickle, Flint spear, Wooden sword, Stone axe, Bone needle, Stone pickaxe, Stone scythe, Stone sword, **Gold pan**, Wooden bow, Wooden shovel, Watering can with water.
- Stations: **Campfire**, **Fish trap**, **Bird snare**, **Live trap**, **Workbench**, **Crayfish trap**, Sap cup, Waterer, Feeder, Weather vane, Smokehouse, Compost bin, Potter's wheel, Rain barrel, Hand quern, Nest, Plank coop, Log hive, Frame hive, Well.
- Materials: **Caught hare**, **Cord**, Ash, Lodestone, Chalk, **Cabbage white**, **Brimstone**, **Small tortoiseshell**, **Common blue**, **Purple emperor**, **Ladybird**, **Stag beetle**, **Rose chafer**, **Grasshopper**, **Dragonfly**, Crayfish, Rubber tree sap, Arrow, Fat, Tooth, **Grains of gold**, **Raft**, **Water compass**, Rubber, Madder root, Watering can, Bee colony, Vinegar, Bucket, Bucket of water, Compost, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Beeswax.
- Food: Roach, Pike, Salmon, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Cod, Parrotfish, Catfish, Burbot, Tench, Perch, Red roe, Roast fish, Salted fish, Berry ice, Salted roe, Honeycomb, Cider, Sour turnip, Sour carrot, Sauerkraut, Sour beet, Smoked meat, Smoked fish, Honey, Pickled mushrooms.
- Light: **Torch**, Tallow candle, Pumpkin lantern, Empty pumpkin lantern, Ice lantern, Empty ice lantern.
- Clothes and bags: Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Woven pouch, Braided bracelet, Feather ornament, Coral beads, Coral pendant, Shell beads, Bone amulet, Amber pendant, Pearl necklace, Tooth necklace.
- Construction: **Fence**, **Wicket**, **Gate**, **Ladder**, **Boundary post**, Door, Door 2×2, Door 2×3, Gate 3×3, Hatch, Hatch 2×2.
- Blocks: Rock crystal, Ice, Log, Cut stone, Slate, Planks, Log wall, Setts, Whitewashed stone, Deck boards.
- Furniture: Grass bedding, Ice swan, Ice mammoth, Ice deer, Stone bench, Stone table, Straw dummy, Big chest, Cellar bin, Chest, Box for travellers, Figurine shelf, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Straw target, Fermenting barrel.
- Planting: Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush.
- Music: **Pipe**, **Drum**, **Gusli**.
- Decor: Ammonite, Fossil bone, Leaf imprint, Geode, Spruce wreath, Spruce garland, Door wreath, Wind chime, Hide rug, Hide on the wall, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Coral on a stand, **Trophy board**, **Insect case**, **Insect frame**, Wall shelf, Ball, Sign, Signpost, Wall board, Framed flower.

### 2. Wood, bone and leather `core:bone_leather`

Butchering, drying rack, leather from hide and fat, bone needle and glue, candle, bows and sling, cloth. Chains of up to 8 steps from the start.

- Tools: Leather sling.
- Stations: **Drying rack**, **Loom**, **Rain catcher**, Dye vat.
- Materials: **Leather**, **Paper**, Dried thyme, Dried mint, Dried fireweed, **Waterskin**, **Waterskin with water**, **Waterskin with sea water**, **Cloth**, **Blank book**, **Book**, **Kite**, Mead wort.
- Food: Jerky, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Dried seaweed, Mead.
- Healing: Puffball powder.
- Light: Floating lantern, **Wax candle**.
- Clothes and bags: **Bone skates**, **Snowshoes**, **Fur hat**, **Poncho**, **Fur coat**, **Leather trousers**, **Fur boots**, **Leather hat**, **Leather vest**, **Leather apron**, **Sandals**, **Moccasins**, **High boots**, Leather bag, **Bandana**, **Hood**, **Linen shirt**, **Kilt**, **Linen trousers**, Canvas backpack, Swimming vest, Rubber boots.
- Furniture: **Hide tent**, **Fur sleeping bag**, Bed, Pillow, Stone bed, Feather bed, **Canvas tent**.
- Decor: **Wall flag**, **Team banner**, **Great banner**, Pumpkin scarecrow, Rug, Rug, **Small canvas**, **Wide canvas**, **Tall canvas**, **Large canvas**, **Tiny canvas**, **Strip canvas**, **Narrow canvas**, Scarecrow, **Little rug**, **Little rug**, **Wide rug**, **Wide rug**, **Large rug**, **Large rug**, **Runner rug**, **Runner rug**.

### 3. Pottery and early metalworking `core:bronze`

Kiln, brick, charcoal, forge, copper and copper tools. Chains of up to 10 steps from the start.

- Tools: Copper hoe, Ice auger, Clay pot, Crucible, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shovel, Copper sickle, Copper sword, Copper watering can with water, Composite bow.
- Stations: **Kiln**, Fireplace, **Forge**, **Bellows**, Greenhouse, Drip barrel.
- Materials: **Copper ore**, Charcoal, Blank note, Note, Copper ingot, Glass, Gold ingot, Kvass wort, Tin ore, Glass jar, **Rope with a grappling hook**, Copper watering can, Bone glue, Tin ingot, Tar, Primrose tea, Smoker, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, **Rowing boat**.
- Food: Flatbread, Poppy-seed roll, Flatbread with roe, Kvass, Honey gingerbread, Roasted acorns, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Beer, Cloudberry jam, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup.
- Healing: Nettle salve, Fireweed tea, Herbal blend, Rosehip tea, Healing balm.
- Light: Fireflies in a jar, Oil lamp, Empty oil lamp, Mushroom lamp, Lantern, Empty lantern, Tar torch.
- Clothes and bags: Copper ring, **Tarred cloak**.
- Construction: Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2.
- Blocks: Brick, Roof tiles, Green roof tiles.
- Decor: Snowman, Bread in a bowl, Sundial, Jug, Mugs, Vase of flowers, Wilted flowers, Hot cocoa, Chocolate.

### 4. Bronze `core:alloy`

Tin, crucible, bronze alloy and bronze tools that can mine iron ore. Chains of up to 13 steps from the start.

- Tools: Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shovel, Bronze spear, Bronze sword.
- Stations: **Bell**.
- Materials: **Bronze ingot**, Iron ore, Gold ore, Platinum ore, Silver ore, Platinum ingot, Silver ingot.
- Decor: **Glass mirror**, **Bronze mirror**, **Silver mirror**.

### 5. Iron `core:iron`

Iron ore, bloomery and bloom, iron ingots, anvil and iron tools. Chains of up to 16 steps from the start.

- Tools: **Copper gold pan**, Iron hoe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shovel, Iron sickle, Iron spear, Iron sword, Iron watering can with water.
- Stations: **Bloomery**, **Anvil**, Dutch stove, Soapstone stove.
- Materials: **Bloom**, **Iron ingot**, Mammoth tusk, Soapstone, Golden root, Volcanic ash, Sulphur, Pumice, Mahogany log, Iron watering can, Red planks, Golden root tea, Canoe.
- Light: Soapstone lamp, Empty soapstone lamp, Sulphur torch, Sulphur lantern, Empty sulphur lantern.
- Clothes and bags: Gold ring, Silver ring, Gold circlet, Rock crystal pendant, **Iron skates**, Pearl ring.
- Blocks: Basalt, Gold block, Platinum block, Silver block, Cut basalt.
- Furniture: Iron chair, Iron bed, Safe, Tusk arch, Rocking chair, Canopy bed.
- Music: Ivory flute.
- Decor: Gold goblet, Silver goblet, Candlestick, Ivory mammoth, Ivory seal, Ivory owl, Grandfather clock.

### 6. Steel `core:steel`

Steel from iron and charcoal in a crucible, and steel tools. Chains of up to 16 steps from the start.

- Tools: Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Obsidian knife, Obsidian sword.
- Materials: **Steel ingot**, **Compass**.
- Decor: Obsidian, Obsidian mirror.

### Branches

Tools, stations and what opens an era, by era; an arrow: what a thing comes of directly (through materials
and the rest not shown). Branches side by side do not depend on each other.

```mermaid
flowchart LR
  subgraph e1["1. Primitive tools"]
    b0["Campfire"]
    b3["Cord"]
    b4["Waterer"]
    b5["Boundary post"]
    b6["Fence"]
    b7["Wicket"]
    b8["Gate"]
    b9["Fish trap"]
    b10["Fishing rod"]
    b11["Ladder"]
    b12["Sling"]
    b13["Bird snare"]
    b14["Torch"]
    b15["Live trap"]
    b16["Caught hare"]
    b17["Weather vane"]
    b18["Workbench"]
    b19["Trophy board"]
    b20["Insect net"]
    b21["Cabbage white"]
    b22["Brimstone"]
    b23["Small tortoiseshell"]
    b24["Common blue"]
    b25["Purple emperor"]
    b26["Ladybird"]
    b27["Stag beetle"]
    b28["Rose chafer"]
    b29["Grasshopper"]
    b30["Dragonfly"]
    b31["Insect case"]
    b32["Insect frame"]
    b37["Wooden bow"]
    b44["Smokehouse"]
    b47["Compost bin"]
    b60["Gold pan"]
    b62["Grains of gold"]
    b75["Stone hoe"]
    b78["Ice pick"]
    b80["Winter rod"]
    b81["Pipe"]
    b82["Drum"]
    b83["Gusli"]
    b90["Raft"]
    b95["Fish spear"]
    b108["Potter's wheel"]
    b112["Stone axe"]
    b118["Flint knife"]
    b126["Bone needle"]
    b132["Water compass"]
    b133["Stone pickaxe"]
    b134["Wooden pickaxe"]
    b139["Rain barrel"]
    b142["Stone scythe"]
    b143["Wooden scythe"]
    b148["Wooden shovel"]
    b153["Stone sickle"]
    b160["Flint spear"]
    b164["Wooden sword"]
    b165["Stone sword"]
    b170["Hand quern"]
    b174["Straw target"]
    b175["Straw dummy"]
    b176["Watering can with water"]
    b184["Crayfish trap"]
    b185["Well"]
    b186["Wind chime"]
  end
  subgraph e2["2. Wood, bone and leather"]
    b1["Cloth"]
    b33["Wall flag"]
    b34["Team banner"]
    b35["Great banner"]
    b38["Bandana"]
    b39["Hood"]
    b40["Linen shirt"]
    b41["Kilt"]
    b42["Linen trousers"]
    b43["Drying rack"]
    b45["Leather"]
    b46["Paper"]
    b48["Fur sleeping bag"]
    b49["Blank book"]
    b50["Book"]
    b51["Pumpkin scarecrow"]
    b65["Fur hat"]
    b66["Fur coat"]
    b67["Leather trousers"]
    b68["Fur boots"]
    b69["Leather hat"]
    b70["Leather vest"]
    b71["Leather apron"]
    b72["Sandals"]
    b73["Moccasins"]
    b74["High boots"]
    b93["Kite"]
    b94["Leather sling"]
    b96["Loom"]
    b97["Poncho"]
    b101["Small canvas"]
    b102["Wide canvas"]
    b103["Tall canvas"]
    b104["Large canvas"]
    b105["Tiny canvas"]
    b106["Strip canvas"]
    b107["Narrow canvas"]
    b140["Rain catcher"]
    b141["Scarecrow"]
    b156["Bone skates"]
    b158["Snowshoes"]
    b172["Hide tent"]
    b173["Canvas tent"]
    b179["Waterskin"]
    b180["Waterskin with water"]
    b181["Waterskin with sea water"]
    b182["Wax candle"]
    b183["Dye vat"]
    b187["Little rug"]
    b188["Little rug"]
    b189["Wide rug"]
    b190["Wide rug"]
    b191["Large rug"]
    b192["Large rug"]
    b193["Runner rug"]
    b194["Runner rug"]
  end
  subgraph e3["3. Pottery and early metalworking"]
    b2["Copper ore"]
    b52["Composite bow"]
    b53["Fireplace"]
    b54["Forge"]
    b59["Bellows"]
    b63["Rope with a grappling hook"]
    b64["Greenhouse"]
    b76["Copper hoe"]
    b79["Ice auger"]
    b89["Kiln"]
    b91["Rowing boat"]
    b92["Drip barrel"]
    b109["Clay pot"]
    b110["Crucible"]
    b113["Copper axe"]
    b119["Copper knife"]
    b127["Copper needle"]
    b135["Copper pickaxe"]
    b144["Copper scythe"]
    b149["Copper shovel"]
    b154["Copper sickle"]
    b163["Sundial"]
    b166["Copper sword"]
    b171["Tarred cloak"]
    b177["Copper watering can with water"]
  end
  subgraph e4["4. Bronze"]
    b111["Bronze ingot"]
    b114["Bronze axe"]
    b117["Bell"]
    b120["Bronze knife"]
    b123["Bronze mirror"]
    b124["Silver mirror"]
    b125["Glass mirror"]
    b128["Bronze needle"]
    b136["Bronze pickaxe"]
    b145["Bronze scythe"]
    b150["Bronze shovel"]
    b161["Bronze spear"]
    b167["Bronze sword"]
  end
  subgraph e5["5. Iron"]
    b36["Bloomery"]
    b55["Bloom"]
    b56["Iron ingot"]
    b58["Anvil"]
    b61["Copper gold pan"]
    b77["Iron hoe"]
    b98["Dutch stove"]
    b115["Iron axe"]
    b121["Iron knife"]
    b129["Iron needle"]
    b137["Iron pickaxe"]
    b146["Iron scythe"]
    b151["Iron shovel"]
    b155["Iron sickle"]
    b157["Iron skates"]
    b159["Soapstone stove"]
    b162["Iron spear"]
    b168["Iron sword"]
    b178["Iron watering can with water"]
  end
  subgraph e6["6. Steel"]
    b57["Steel ingot"]
    b84["Ivory-handled axe"]
    b85["Ivory-handled pickaxe"]
    b86["Ivory-handled shovel"]
    b87["Ivory-handled knife"]
    b88["Ivory-handled sword"]
    b99["Obsidian knife"]
    b100["Obsidian sword"]
    b116["Steel axe"]
    b122["Steel knife"]
    b130["Steel needle"]
    b131["Compass"]
    b138["Steel pickaxe"]
    b147["Steel scythe"]
    b152["Steel shovel"]
    b169["Steel sword"]
  end
  b96 --> b1
  b133 --> b2
  b112 --> b4
  b112 --> b5
  b3 --> b6
  b3 --> b7
  b3 --> b8
  b3 --> b9
  b3 --> b10
  b3 --> b11
  b3 --> b12
  b3 --> b13
  b3 --> b15
  b112 --> b17
  b3 --> b18
  b112 --> b19
  b3 --> b20
  b20 --> b21
  b20 --> b22
  b20 --> b23
  b20 --> b24
  b20 --> b25
  b20 --> b26
  b20 --> b27
  b20 --> b28
  b20 --> b29
  b20 --> b30
  b112 --> b31
  b112 --> b32
  b1 --> b33
  b1 --> b34
  b1 --> b35
  b89 --> b36
  b112 --> b37
  b1 --> b38
  b126 --> b38
  b1 --> b39
  b126 --> b39
  b1 --> b40
  b126 --> b40
  b1 --> b41
  b126 --> b41
  b1 --> b42
  b126 --> b42
  b18 --> b43
  b112 --> b44
  b43 --> b45
  b118 --> b45
  b43 --> b46
  b112 --> b47
  b126 --> b48
  b1 --> b49
  b45 --> b49
  b46 --> b49
  b49 --> b50
  b1 --> b51
  b37 --> b52
  b45 --> b52
  b109 --> b52
  b89 --> b53
  b89 --> b54
  b36 --> b55
  b136 --> b55
  b55 --> b56
  b56 --> b57
  b56 --> b58
  b45 --> b59
  b112 --> b59
  b112 --> b60
  b118 --> b60
  b2 --> b61
  b54 --> b61
  b112 --> b61
  b60 --> b62
  b2 --> b63
  b54 --> b63
  b112 --> b63
  b54 --> b64
  b112 --> b64
  b18 --> b65
  b126 --> b65
  b45 --> b66
  b126 --> b66
  b45 --> b67
  b126 --> b67
  b45 --> b68
  b126 --> b68
  b45 --> b69
  b126 --> b69
  b45 --> b70
  b126 --> b70
  b45 --> b71
  b126 --> b71
  b45 --> b72
  b126 --> b72
  b45 --> b73
  b126 --> b73
  b45 --> b74
  b126 --> b74
  b3 --> b75
  b2 --> b76
  b54 --> b76
  b112 --> b76
  b58 --> b77
  b3 --> b78
  b2 --> b79
  b54 --> b79
  b112 --> b79
  b3 --> b80
  b118 --> b81
  b112 --> b82
  b112 --> b83
  b57 --> b84
  b137 --> b84
  b57 --> b85
  b137 --> b85
  b57 --> b86
  b137 --> b86
  b57 --> b87
  b137 --> b87
  b57 --> b88
  b137 --> b88
  b18 --> b89
  b112 --> b90
  b109 --> b91
  b109 --> b92
  b1 --> b93
  b45 --> b94
  b126 --> b94
  b3 --> b95
  b112 --> b96
  b18 --> b97
  b126 --> b97
  b56 --> b98
  b85 --> b99
  b85 --> b100
  b1 --> b101
  b1 --> b102
  b1 --> b103
  b1 --> b104
  b1 --> b105
  b1 --> b106
  b1 --> b107
  b112 --> b108
  b89 --> b109
  b108 --> b109
  b89 --> b110
  b108 --> b110
  b110 --> b111
  b135 --> b111
  b18 --> b112
  b2 --> b113
  b54 --> b113
  b112 --> b113
  b111 --> b114
  b58 --> b115
  b57 --> b116
  b58 --> b116
  b111 --> b117
  b3 --> b118
  b2 --> b119
  b54 --> b119
  b112 --> b119
  b111 --> b120
  b58 --> b121
  b57 --> b122
  b58 --> b122
  b111 --> b123
  b136 --> b124
  b54 --> b125
  b112 --> b125
  b118 --> b126
  b2 --> b127
  b54 --> b127
  b112 --> b127
  b111 --> b128
  b58 --> b129
  b57 --> b130
  b58 --> b130
  b129 --> b131
  b112 --> b132
  b118 --> b132
  b133 --> b132
  b18 --> b133
  b3 --> b134
  b2 --> b135
  b54 --> b135
  b112 --> b135
  b111 --> b136
  b58 --> b137
  b57 --> b138
  b58 --> b138
  b112 --> b139
  b45 --> b140
  b1 --> b141
  b18 --> b142
  b3 --> b143
  b2 --> b144
  b54 --> b144
  b112 --> b144
  b111 --> b145
  b58 --> b146
  b57 --> b147
  b58 --> b147
  b112 --> b148
  b2 --> b149
  b54 --> b149
  b112 --> b149
  b111 --> b150
  b58 --> b151
  b57 --> b152
  b58 --> b152
  b3 --> b153
  b2 --> b154
  b54 --> b154
  b112 --> b154
  b58 --> b155
  b3 --> b156
  b58 --> b157
  b3 --> b158
  b137 --> b159
  b3 --> b160
  b111 --> b161
  b58 --> b162
  b2 --> b163
  b54 --> b163
  b112 --> b163
  b134 --> b163
  b3 --> b164
  b18 --> b165
  b2 --> b166
  b54 --> b166
  b112 --> b166
  b111 --> b167
  b58 --> b168
  b57 --> b169
  b58 --> b169
  b112 --> b170
  b134 --> b170
  b1 --> b171
  b109 --> b171
  b126 --> b171
  b3 --> b172
  b1 --> b173
  b126 --> b173
  b112 --> b174
  b112 --> b175
  b112 --> b176
  b2 --> b177
  b54 --> b177
  b112 --> b177
  b58 --> b178
  b45 --> b179
  b126 --> b179
  b179 --> b180
  b179 --> b181
  b112 --> b182
  b112 --> b183
  b180 --> b183
  b3 --> b184
  b112 --> b185
  b3 --> b186
  b1 --> b187
  b187 --> b188
  b1 --> b189
  b189 --> b190
  b1 --> b191
  b191 --> b192
  b1 --> b193
  b193 --> b194
```

## Diagram of the recipes

A solid arrow: a material of a recipe (to the thing made and the by-products); dotted: what is not used up, a
station, a tool, a thing kept in the bag. Rounded: what no recipe makes (the world or the start gives it);
framed: stations; a hexagon: a tool of any kind.

```mermaid
flowchart LR
  n0["Dry bouquet"]
  n1(["Feather grass"])
  n1 --> n0
  n2["Roast mushrooms"]
  n3{{"Mushrooms (any)"}}
  n3 --> n2
  n4[["Campfire"]]
  n4 -.-> n2
  n5["Baked potato"]
  n6(["Potato"])
  n6 --> n5
  n4 -.-> n5
  n7["Cord"]
  n8["Fiber"]
  n8 --> n7
  n9["Coral beads"]
  n10(["Piece of coral"])
  n10 --> n9
  n7 --> n9
  n11{{"knife (any)"}}
  n11 -.-> n9
  n12["Coral pendant"]
  n10 --> n12
  n7 --> n12
  n11 -.-> n12
  n13["Coral on a stand"]
  n10 --> n13
  n14["Planks"]
  n14 --> n13
  n11 -.-> n13
  n15["Bandage"]
  n16(["Moss"])
  n16 --> n15
  n8 --> n15
  n17["Poultice"]
  n16 --> n17
  n15 --> n17
  n4 -.-> n17
  n18(["Branch"])
  n18 --> n4
  n8 --> n4
  n19[["Feeder"]]
  n14 --> n19
  n18 --> n19
  n20{{"axe (any)"}}
  n20 -.-> n19
  n21[["Waterer"]]
  n22(["Log"])
  n22 --> n21
  n20 -.-> n21
  n23["Log wall"]
  n22 --> n23
  n20 -.-> n23
  n24["Wattle"]
  n18 --> n24
  n25[["Snowman"]]
  n26(["Snow"])
  n26 --> n25
  n18 --> n25
  n27["Charcoal"]
  n27 --> n25
  n28(["Carrot"])
  n28 --> n25
  n29["Kapok"]
  n30(["Ceiba pod"])
  n30 --> n29
  n31["Roasted acorns"]
  n32(["Acorn"])
  n32 --> n31
  n4 -.-> n31
  n33{{"clay pot (any)"}}
  n33 -.-> n31
  n34[["Spruce wreath"]]
  n18 --> n34
  n35(["Cone"])
  n35 --> n34
  n7 --> n34
  n36{{"Rowan (any)"}}
  n36 --> n34
  n37[["Spruce garland"]]
  n18 --> n37
  n35 --> n37
  n7 --> n37
  n36 --> n37
  n38[["Boundary post"]]
  n22 --> n38
  n18 --> n38
  n7 --> n38
  n39[["Fence"]]
  n18 --> n39
  n7 --> n39
  n40[["Wicket"]]
  n18 --> n40
  n7 --> n40
  n41[["Gate"]]
  n18 --> n41
  n7 --> n41
  n42["Woven hat"]
  n8 --> n42
  n43["Straw hat"]
  n8 --> n43
  n7 --> n43
  n44["Grass cape"]
  n8 --> n44
  n7 --> n44
  n45["Leg wraps"]
  n8 --> n45
  n7 --> n45
  n46["Bast shoes"]
  n8 --> n46
  n7 --> n46
  n47["Fiber tunic"]
  n8 --> n47
  n7 --> n47
  n48[["Fish trap"]]
  n18 --> n48
  n7 --> n48
  n49["Fishing rod"]
  n18 --> n49
  n7 --> n49
  n50(["Flint"])
  n50 --> n49
  n51["Bait"]
  n52(["Land"])
  n52 --> n51
  n53[["Ladder"]]
  n18 --> n53
  n7 --> n53
  n54["Sling"]
  n7 --> n54
  n8 --> n54
  n55["Pebbles"]
  n56(["Stone"])
  n56 --> n55
  n57[["Bird snare"]]
  n18 --> n57
  n7 --> n57
  n58["Torch"]
  n18 --> n58
  n8 --> n58
  n59[["Live trap"]]
  n18 --> n59
  n7 --> n59
  n60[["Weather vane"]]
  n22 --> n60
  n14 --> n60
  n7 --> n60
  n61["Whetstone"]
  n56 --> n61
  n62(["Sand"])
  n62 --> n61
  n63["Woven pouch"]
  n8 --> n63
  n7 --> n63
  n64[["Workbench"]]
  n18 --> n64
  n7 --> n64
  n65["Roast fish"]
  n18 --> n65
  n66{{"Fish (any)"}}
  n66 --> n65
  n4 -.-> n65
  n67["Red roe"]
  n68{{"Salmon with roe (any)"}}
  n68 --> n67
  n69["Salmon"]
  n68 --> n69
  n11 -.-> n67
  n70[["Trophy board"]]
  n14 --> n70
  n7 --> n70
  n64 -.-> n70
  n71["Insect net"]
  n18 --> n71
  n7 --> n71
  n72[["Insect frame"]]
  n14 --> n72
  n64 -.-> n72
  n73[["Insect case"]]
  n14 --> n73
  n7 --> n73
  n64 -.-> n73
  n74["Cut basalt"]
  n75(["Basalt"])
  n75 --> n74
  n64 -.-> n74
  n76{{"pickaxe (any)"}}
  n76 -.-> n74
  n77["Cut stone"]
  n56 --> n77
  n64 -.-> n77
  n76 -.-> n77
  n78["Setts"]
  n77 --> n78
  n64 -.-> n78
  n76 -.-> n78
  n79["Whitewashed stone"]
  n77 --> n79
  n80(["Chalk"])
  n80 --> n79
  n64 -.-> n79
  n81[["Wall flag"]]
  n82["Cloth"]
  n82 --> n81
  n14 --> n81
  n7 --> n81
  n64 -.-> n81
  n83[["Team banner"]]
  n22 --> n83
  n82 --> n83
  n7 --> n83
  n64 -.-> n83
  n84[["Great banner"]]
  n22 --> n84
  n82 --> n84
  n7 --> n84
  n64 -.-> n84
  n85[["Big chest"]]
  n14 --> n85
  n7 --> n85
  n64 -.-> n85
  n86[["Bloomery"]]
  n87(["Clay"])
  n87 --> n86
  n56 --> n86
  n88["Brick"]
  n88 --> n86
  n64 -.-> n86
  n89["Wooden bow"]
  n14 --> n89
  n7 --> n89
  n64 -.-> n89
  n90["Arrow"]
  n18 --> n90
  n50 --> n90
  n8 --> n90
  n64 -.-> n90
  n18 --> n90
  n50 --> n90
  n91(["Feather"])
  n91 --> n90
  n64 -.-> n90
  n92[["Cellar bin"]]
  n14 --> n92
  n87 --> n92
  n64 -.-> n92
  n93[["Chest"]]
  n14 --> n93
  n64 -.-> n93
  n94[["Box for travellers"]]
  n14 --> n94
  n64 -.-> n94
  n95["Bandana"]
  n82 --> n95
  n64 -.-> n95
  n96{{"bone needle (any)"}}
  n96 -.-> n95
  n97["Hood"]
  n82 --> n97
  n7 --> n97
  n64 -.-> n97
  n96 -.-> n97
  n98["Linen shirt"]
  n82 --> n98
  n7 --> n98
  n64 -.-> n98
  n96 -.-> n98
  n99["Kilt"]
  n82 --> n99
  n7 --> n99
  n64 -.-> n99
  n96 -.-> n99
  n100["Linen trousers"]
  n82 --> n100
  n7 --> n100
  n64 -.-> n100
  n96 -.-> n100
  n101[["Door"]]
  n14 --> n101
  n64 -.-> n101
  n102[["Door 2×2"]]
  n14 --> n102
  n64 -.-> n102
  n103[["Door 2×3"]]
  n14 --> n103
  n64 -.-> n103
  n104[["Gate 3×3"]]
  n14 --> n104
  n64 -.-> n104
  n105[["Drying rack"]]
  n18 --> n105
  n7 --> n105
  n64 -.-> n105
  n106["Raw meat"]
  n107(["Small carcass"])
  n107 --> n106
  n108["Bone"]
  n107 --> n108
  n109["Hide"]
  n107 --> n109
  n110(["Carcass"])
  n110 --> n106
  n110 --> n109
  n110 --> n108
  n111["Fat"]
  n110 --> n111
  n112["Tooth"]
  n110 --> n112
  n11 -.-> n106
  n113["Roast meat"]
  n106 --> n113
  n18 --> n113
  n4 -.-> n113
  n114["Jerky"]
  n106 --> n114
  n105 -.-> n114
  n115["Salted meat"]
  n106 --> n115
  n116["Salt"]
  n116 --> n115
  n117["Salted fish"]
  n116 --> n117
  n66 --> n117
  n118[["Smokehouse"]]
  n56 --> n118
  n87 --> n118
  n14 --> n118
  n7 --> n118
  n64 -.-> n118
  n119["Smoked meat"]
  n106 --> n119
  n118 -.-> n119
  n120["Smoked fish"]
  n66 --> n120
  n118 -.-> n120
  n121["Bone glue"]
  n108 --> n121
  n18 --> n121
  n4 -.-> n121
  n33 -.-> n121
  n122["Leather"]
  n109 --> n122
  n111 --> n122
  n105 -.-> n122
  n123["Paper"]
  n8 --> n123
  n105 -.-> n123
  n124["Dried berries"]
  n125{{"Berries (any)"}}
  n125 --> n124
  n105 -.-> n124
  n126["Dried mushrooms"]
  n3 --> n126
  n105 -.-> n126
  n127["Pastila"]
  n128(["Apple"])
  n128 --> n127
  n105 -.-> n127
  n128 --> n127
  n125 --> n127
  n105 -.-> n127
  n129["Nettle salve"]
  n130(["Nettle leaves"])
  n130 --> n129
  n111 --> n129
  n4 -.-> n129
  n33 -.-> n129
  n131["Dried pears"]
  n132(["Pear"])
  n132 --> n131
  n105 -.-> n131
  n133["Prunes"]
  n134(["Plums"])
  n134 --> n133
  n105 -.-> n133
  n135["Puffball powder"]
  n136(["Puffball"])
  n136 --> n135
  n105 -.-> n135
  n137(["Sundew leaves"])
  n137 --> n121
  n18 --> n121
  n4 -.-> n121
  n33 -.-> n121
  n138(["Driftwood"])
  n138 --> n14
  n64 -.-> n14
  n20 -.-> n14
  n139["Dried seaweed"]
  n140(["Seaweed"])
  n140 --> n139
  n105 -.-> n139
  n141[["Compost bin"]]
  n14 --> n141
  n18 --> n141
  n7 --> n141
  n64 -.-> n141
  n142["Compost"]
  n143(["Rot"])
  n143 --> n142
  n141 -.-> n142
  n140 --> n142
  n141 -.-> n142
  n8 --> n142
  n141 -.-> n142
  n144(["Manure"])
  n144 --> n142
  n8 --> n142
  n141 -.-> n142
  n145(["Weeds"])
  n145 --> n142
  n141 -.-> n142
  n145 --> n8
  n146[["Grass bedding"]]
  n8 --> n146
  n7 --> n146
  n147[["Fur sleeping bag"]]
  n109 --> n147
  n7 --> n147
  n96 -.-> n147
  n148["Blank book"]
  n123 --> n148
  n122 --> n148
  n82 --> n148
  n64 -.-> n148
  n149["Tallow candle"]
  n111 --> n149
  n8 --> n149
  n150["Baked pumpkin"]
  n151(["Pumpkin"])
  n151 --> n150
  n4 -.-> n150
  n152["Pumpkin lantern"]
  n151 --> n152
  n149 --> n152
  n11 -.-> n152
  n153[["Pumpkin scarecrow"]]
  n14 --> n153
  n8 --> n153
  n82 --> n153
  n151 --> n153
  n64 -.-> n153
  n154["Canvas backpack"]
  n82 --> n154
  n122 --> n154
  n7 --> n154
  n96 -.-> n154
  n155["Composite bow"]
  n89 --> n155
  n108 --> n155
  n121 --> n155
  n122 --> n155
  n64 -.-> n155
  n18 --> n90
  n108 --> n90
  n8 --> n90
  n64 -.-> n90
  n156["Carved hare"]
  n22 --> n156
  n11 -.-> n156
  n157["Carved duck"]
  n22 --> n157
  n11 -.-> n157
  n158["Carved horse"]
  n22 --> n158
  n11 -.-> n158
  n159["Carved figure"]
  n22 --> n159
  n11 -.-> n159
  n160["Carved fox"]
  n22 --> n160
  n11 -.-> n160
  n161["Carved deer"]
  n22 --> n161
  n11 -.-> n161
  n162["Carved bear"]
  n22 --> n162
  n11 -.-> n162
  n163[["Figurine shelf"]]
  n14 --> n163
  n64 -.-> n163
  n164[["Fireplace"]]
  n88 --> n164
  n56 --> n164
  n87 --> n164
  n64 -.-> n164
  n165["Floating lantern"]
  n82 --> n165
  n18 --> n165
  n149 --> n165
  n166[["Forge"]]
  n88 --> n166
  n56 --> n166
  n87 --> n166
  n64 -.-> n166
  n167["Copper ingot"]
  n168(["Copper ore"])
  n168 --> n167
  n27 --> n167
  n166 -.-> n167
  n169["Glass"]
  n62 --> n169
  n27 --> n169
  n166 -.-> n169
  n170["Bloom"]
  n171(["Iron ore"])
  n171 --> n170
  n27 --> n170
  n86 -.-> n170
  n172["Iron ingot"]
  n170 --> n172
  n27 --> n172
  n166 -.-> n172
  n173["Steel ingot"]
  n172 --> n173
  n27 --> n173
  n86 -.-> n173
  n174{{"crucible (any)"}}
  n174 -.-> n173
  n175["Tin ingot"]
  n176(["Tin ore"])
  n176 --> n175
  n27 --> n175
  n166 -.-> n175
  n177["Bottle for a message"]
  n178["Glass bottle"]
  n178 --> n177
  n18 --> n177
  n169 --> n178
  n166 -.-> n178
  n179[["Anvil"]]
  n172 --> n179
  n22 --> n179
  n64 -.-> n179
  n180["Gold ingot"]
  n181(["Gold ore"])
  n181 --> n180
  n27 --> n180
  n166 -.-> n180
  n182["Gold block"]
  n180 --> n182
  n179 -.-> n182
  n183["Platinum ingot"]
  n184(["Platinum ore"])
  n184 --> n183
  n27 --> n183
  n166 -.-> n183
  n185["Platinum block"]
  n183 --> n185
  n179 -.-> n185
  n186["Silver ingot"]
  n187(["Silver ore"])
  n187 --> n186
  n27 --> n186
  n166 -.-> n186
  n188["Silver block"]
  n186 --> n188
  n179 -.-> n188
  n189[["Bellows"]]
  n122 --> n189
  n14 --> n189
  n7 --> n189
  n64 -.-> n189
  n190["Glass jar"]
  n169 --> n190
  n7 --> n190
  n64 -.-> n190
  n191["Mushroom lamp"]
  n190 --> n191
  n192(["Glowing mushroom"])
  n192 --> n191
  n193["Gold pan"]
  n22 --> n193
  n11 -.-> n193
  n14 --> n193
  n64 -.-> n193
  n194["Copper gold pan"]
  n167 --> n194
  n64 -.-> n194
  n195(["Grains of gold"])
  n195 --> n180
  n27 --> n180
  n166 -.-> n180
  n196["Rope with a grappling hook"]
  n167 --> n196
  n7 --> n196
  n64 -.-> n196
  n197[["Greenhouse"]]
  n169 --> n197
  n14 --> n197
  n7 --> n197
  n64 -.-> n197
  n198[["Hatch"]]
  n14 --> n198
  n64 -.-> n198
  n199[["Hatch 2×2"]]
  n14 --> n199
  n64 -.-> n199
  n200["Fur hat"]
  n109 --> n200
  n7 --> n200
  n64 -.-> n200
  n96 -.-> n200
  n201["Fur coat"]
  n109 --> n201
  n122 --> n201
  n7 --> n201
  n64 -.-> n201
  n96 -.-> n201
  n202["Leather trousers"]
  n122 --> n202
  n7 --> n202
  n64 -.-> n202
  n96 -.-> n202
  n203["Fur boots"]
  n109 --> n203
  n122 --> n203
  n7 --> n203
  n64 -.-> n203
  n96 -.-> n203
  n204["Leather hat"]
  n122 --> n204
  n7 --> n204
  n64 -.-> n204
  n96 -.-> n204
  n205["Leather vest"]
  n122 --> n205
  n7 --> n205
  n64 -.-> n205
  n96 -.-> n205
  n206["Leather apron"]
  n122 --> n206
  n7 --> n206
  n64 -.-> n206
  n96 -.-> n206
  n207["Sandals"]
  n122 --> n207
  n7 --> n207
  n64 -.-> n207
  n96 -.-> n207
  n208["Moccasins"]
  n122 --> n208
  n7 --> n208
  n64 -.-> n208
  n96 -.-> n208
  n209["High boots"]
  n122 --> n209
  n7 --> n209
  n64 -.-> n209
  n96 -.-> n209
  n210["Stone hoe"]
  n50 --> n210
  n18 --> n210
  n7 --> n210
  n211["Copper hoe"]
  n167 --> n211
  n14 --> n211
  n64 -.-> n211
  n212["Iron hoe"]
  n172 --> n212
  n14 --> n212
  n179 -.-> n212
  n213["Ice lantern"]
  n214(["Ice"])
  n214 --> n213
  n149 --> n213
  n11 -.-> n213
  n215[["Ice swan"]]
  n214 --> n215
  n11 -.-> n215
  n216[["Ice deer"]]
  n214 --> n216
  n11 -.-> n216
  n217[["Ice mammoth"]]
  n214 --> n217
  n11 -.-> n217
  n218["Berry ice"]
  n214 --> n218
  n125 --> n218
  n219["Ice pick"]
  n18 --> n219
  n56 --> n219
  n7 --> n219
  n220["Ice auger"]
  n167 --> n220
  n14 --> n220
  n64 -.-> n220
  n221["Winter rod"]
  n18 --> n221
  n7 --> n221
  n50 --> n221
  n222["Pipe"]
  n18 --> n222
  n11 -.-> n222
  n223["Drum"]
  n14 --> n223
  n109 --> n223
  n7 --> n223
  n64 -.-> n223
  n224["Gusli"]
  n14 --> n224
  n7 --> n224
  n64 -.-> n224
  n225["Ivory-handled axe"]
  n173 --> n225
  n226(["Mammoth tusk"])
  n226 --> n225
  n179 -.-> n225
  n227["Ivory-handled pickaxe"]
  n173 --> n227
  n226 --> n227
  n179 -.-> n227
  n228["Ivory-handled shovel"]
  n173 --> n228
  n226 --> n228
  n179 -.-> n228
  n229["Ivory-handled knife"]
  n173 --> n229
  n226 --> n229
  n179 -.-> n229
  n230["Ivory-handled sword"]
  n173 --> n230
  n226 --> n230
  n179 -.-> n230
  n231["Ivory flute"]
  n226 --> n231
  n11 -.-> n231
  n232["Ivory seal"]
  n226 --> n232
  n11 -.-> n232
  n233["Ivory owl"]
  n226 --> n233
  n11 -.-> n233
  n234["Ivory mammoth"]
  n226 --> n234
  n11 -.-> n234
  n235[["Tusk arch"]]
  n226 --> n235
  n56 --> n235
  n64 -.-> n235
  n236["Shell beads"]
  n237(["Seashell"])
  n237 --> n236
  n7 --> n236
  n11 -.-> n236
  n238["Tooth necklace"]
  n112 --> n238
  n7 --> n238
  n11 -.-> n238
  n239["Bone amulet"]
  n108 --> n239
  n7 --> n239
  n11 -.-> n239
  n240["Braided bracelet"]
  n7 --> n240
  n241["Copper ring"]
  n167 --> n241
  n64 -.-> n241
  n242["Feather ornament"]
  n91 --> n242
  n7 --> n242
  n243[["Kiln"]]
  n56 --> n243
  n87 --> n243
  n64 -.-> n243
  n87 --> n88
  n243 -.-> n88
  n22 --> n27
  n243 -.-> n27
  n244["Tar"]
  n22 --> n244
  n22 --> n27
  n243 -.-> n244
  n33 -.-> n244
  n245["Raft"]
  n22 --> n245
  n7 --> n245
  n246["Rowing boat"]
  n14 --> n246
  n244 --> n246
  n64 -.-> n246
  n247[["Drip barrel"]]
  n14 --> n247
  n7 --> n247
  n244 --> n247
  n64 -.-> n247
  n248["Kite"]
  n18 --> n248
  n82 --> n248
  n7 --> n248
  n64 -.-> n248
  n249["Lantern"]
  n169 --> n249
  n167 --> n249
  n244 --> n249
  n64 -.-> n249
  n250["Leather bag"]
  n122 --> n250
  n7 --> n250
  n96 -.-> n250
  n251["Leather sling"]
  n122 --> n251
  n7 --> n251
  n96 -.-> n251
  n252["Fish spear"]
  n18 --> n252
  n108 --> n252
  n7 --> n252
  n253[["Loom"]]
  n14 --> n253
  n18 --> n253
  n7 --> n253
  n64 -.-> n253
  n7 --> n82
  n253 -.-> n82
  n254["Fluffy yarn"]
  n255(["Hare fluff"])
  n255 --> n254
  n254 --> n82
  n253 -.-> n82
  n256["Poncho"]
  n254 --> n256
  n64 -.-> n256
  n96 -.-> n256
  n257["Linen thread"]
  n258(["Flax stems"])
  n258 --> n257
  n257 --> n82
  n253 -.-> n82
  n259[["Table"]]
  n14 --> n259
  n64 -.-> n259
  n260[["Stool"]]
  n14 --> n260
  n64 -.-> n260
  n261[["Bed"]]
  n14 --> n261
  n82 --> n261
  n64 -.-> n261
  n262[["Cupboard"]]
  n14 --> n262
  n64 -.-> n262
  n263[["Wide cupboard"]]
  n14 --> n263
  n64 -.-> n263
  n264[["Barrel"]]
  n14 --> n264
  n7 --> n264
  n64 -.-> n264
  n265[["Rug"]]
  n82 --> n265
  n253 -.-> n265
  n266[["Pillow"]]
  n82 --> n266
  n91 --> n266
  n96 -.-> n266
  n267[["Chair"]]
  n14 --> n267
  n64 -.-> n267
  n268[["Bench"]]
  n14 --> n268
  n64 -.-> n268
  n269[["Hide rug"]]
  n109 --> n269
  n64 -.-> n269
  n270[["Hide on the wall"]]
  n109 --> n270
  n18 --> n270
  n7 --> n270
  n64 -.-> n270
  n271[["Brine tub"]]
  n14 --> n271
  n7 --> n271
  n56 --> n271
  n64 -.-> n271
  n272[["Stone bench"]]
  n77 --> n272
  n64 -.-> n272
  n273[["Stone table"]]
  n77 --> n273
  n64 -.-> n273
  n274[["Stone bed"]]
  n77 --> n274
  n82 --> n274
  n64 -.-> n274
  n275[["Iron chair"]]
  n172 --> n275
  n82 --> n275
  n179 -.-> n275
  n276[["Iron bed"]]
  n172 --> n276
  n82 --> n276
  n179 -.-> n276
  n277[["Safe"]]
  n172 --> n277
  n179 -.-> n277
  n278[["Dutch stove"]]
  n88 --> n278
  n172 --> n278
  n87 --> n278
  n64 -.-> n278
  n279["Door wreath"]
  n18 --> n279
  n7 --> n279
  n280[["Bookcase"]]
  n14 --> n280
  n64 -.-> n280
  n281[["Wide bookcase"]]
  n14 --> n281
  n64 -.-> n281
  n282[["Wall shelf"]]
  n14 --> n282
  n7 --> n282
  n64 -.-> n282
  n283[["Feather bed"]]
  n29 --> n283
  n82 --> n283
  n96 -.-> n283
  n82 --> n266
  n29 --> n266
  n96 -.-> n266
  n284["Swimming vest"]
  n29 --> n284
  n82 --> n284
  n7 --> n284
  n96 -.-> n284
  n285["Blank note"]
  n123 --> n285
  n27 --> n285
  n286["Obsidian knife"]
  n287[["Obsidian"]]
  n287 --> n286
  n18 --> n286
  n7 --> n286
  n64 -.-> n286
  n288["Obsidian sword"]
  n287 --> n288
  n14 --> n288
  n7 --> n288
  n64 -.-> n288
  n289[["Obsidian mirror"]]
  n287 --> n289
  n62 --> n289
  n64 -.-> n289
  n290[["Small canvas"]]
  n82 --> n290
  n14 --> n290
  n64 -.-> n290
  n291[["Wide canvas"]]
  n82 --> n291
  n14 --> n291
  n64 -.-> n291
  n292[["Tall canvas"]]
  n82 --> n292
  n14 --> n292
  n64 -.-> n292
  n293[["Large canvas"]]
  n82 --> n293
  n14 --> n293
  n64 -.-> n293
  n294[["Tiny canvas"]]
  n82 --> n294
  n14 --> n294
  n64 -.-> n294
  n295[["Strip canvas"]]
  n82 --> n295
  n14 --> n295
  n64 -.-> n295
  n296[["Narrow canvas"]]
  n82 --> n296
  n14 --> n296
  n64 -.-> n296
  n297[["Potter's wheel"]]
  n14 --> n297
  n56 --> n297
  n18 --> n297
  n64 -.-> n297
  n298["Raw pot"]
  n87 --> n298
  n297 -.-> n298
  n299["Clay pot"]
  n298 --> n299
  n243 -.-> n299
  n300["Raw crucible"]
  n87 --> n300
  n62 --> n300
  n297 -.-> n300
  n301["Crucible"]
  n300 --> n301
  n243 -.-> n301
  n302["Bronze ingot"]
  n167 --> n302
  n175 --> n302
  n27 --> n302
  n166 -.-> n302
  n174 -.-> n302
  n303["Stone axe"]
  n50 --> n303
  n18 --> n303
  n7 --> n303
  n64 -.-> n303
  n22 --> n14
  n64 -.-> n14
  n20 -.-> n14
  n304["Deck boards"]
  n14 --> n304
  n64 -.-> n304
  n20 -.-> n304
  n305["Copper axe"]
  n167 --> n305
  n14 --> n305
  n64 -.-> n305
  n306["Bronze axe"]
  n302 --> n306
  n14 --> n306
  n64 -.-> n306
  n307["Iron axe"]
  n172 --> n307
  n14 --> n307
  n179 -.-> n307
  n308["Steel axe"]
  n173 --> n308
  n14 --> n308
  n179 -.-> n308
  n309[["Bell"]]
  n302 --> n309
  n14 --> n309
  n7 --> n309
  n64 -.-> n309
  n310["Flint knife"]
  n50 --> n310
  n18 --> n310
  n7 --> n310
  n311["Copper knife"]
  n167 --> n311
  n14 --> n311
  n64 -.-> n311
  n312["Bronze knife"]
  n302 --> n312
  n14 --> n312
  n64 -.-> n312
  n313["Iron knife"]
  n172 --> n313
  n14 --> n313
  n179 -.-> n313
  n314["Steel knife"]
  n173 --> n314
  n14 --> n314
  n179 -.-> n314
  n315["Red planks"]
  n316(["Mahogany log"])
  n316 --> n315
  n64 -.-> n315
  n20 -.-> n315
  n317[["Rocking chair"]]
  n315 --> n317
  n64 -.-> n317
  n318[["Canopy bed"]]
  n315 --> n318
  n82 --> n318
  n283 --> n318
  n64 -.-> n318
  n319[["Grandfather clock"]]
  n315 --> n319
  n169 --> n319
  n302 --> n319
  n64 -.-> n319
  n320["Canoe"]
  n315 --> n320
  n244 --> n320
  n64 -.-> n320
  n321[["Bronze mirror"]]
  n302 --> n321
  n64 -.-> n321
  n322[["Silver mirror"]]
  n186 --> n322
  n64 -.-> n322
  n323[["Glass mirror"]]
  n169 --> n323
  n14 --> n323
  n64 -.-> n323
  n324["Bone needle"]
  n108 --> n324
  n11 -.-> n324
  n325["Copper needle"]
  n167 --> n325
  n64 -.-> n325
  n326["Bronze needle"]
  n302 --> n326
  n64 -.-> n326
  n327["Iron needle"]
  n172 --> n327
  n179 -.-> n327
  n328["Steel needle"]
  n173 --> n328
  n179 -.-> n328
  n329["Compass"]
  n327 --> n329
  n167 --> n329
  n169 --> n329
  n179 -.-> n329
  n330["Water compass"]
  n331(["Lodestone"])
  n331 --> n330
  n22 --> n330
  n11 -.-> n330
  n324 --> n330
  n22 --> n330
  n11 -.-> n330
  n332["Raw oil lamp"]
  n87 --> n332
  n297 -.-> n332
  n333["Empty oil lamp"]
  n332 --> n333
  n243 -.-> n333
  n334["Stone pickaxe"]
  n50 --> n334
  n18 --> n334
  n7 --> n334
  n64 -.-> n334
  n335["Wooden pickaxe"]
  n18 --> n335
  n7 --> n335
  n336["Copper pickaxe"]
  n167 --> n336
  n14 --> n336
  n64 -.-> n336
  n337["Bronze pickaxe"]
  n302 --> n337
  n14 --> n337
  n64 -.-> n337
  n338["Iron pickaxe"]
  n172 --> n338
  n14 --> n338
  n179 -.-> n338
  n339["Steel pickaxe"]
  n173 --> n339
  n14 --> n339
  n179 -.-> n339
  n340["Amber pendant"]
  n341[["Amber"]]
  n341 --> n340
  n7 --> n340
  n11 -.-> n340
  n342["Gold ring"]
  n180 --> n342
  n179 -.-> n342
  n343["Silver ring"]
  n186 --> n343
  n179 -.-> n343
  n344["Rock crystal pendant"]
  n345(["Rock crystal"])
  n345 --> n344
  n186 --> n344
  n7 --> n344
  n179 -.-> n344
  n346["Gold circlet"]
  n180 --> n346
  n345 --> n346
  n179 -.-> n346
  n347["Gold goblet"]
  n180 --> n347
  n179 -.-> n347
  n348["Silver goblet"]
  n186 --> n348
  n179 -.-> n348
  n349[["Rain barrel"]]
  n14 --> n349
  n7 --> n349
  n64 -.-> n349
  n350[["Rain catcher"]]
  n18 --> n350
  n122 --> n350
  n7 --> n350
  n64 -.-> n350
  n351[["Sap cup"]]
  n22 --> n351
  n11 -.-> n351
  n352(["Coconut"])
  n352 --> n351
  n11 -.-> n351
  n353["Rubber"]
  n354(["Rubber tree sap"])
  n354 --> n353
  n4 -.-> n353
  n355["Rubber boots"]
  n353 --> n355
  n82 --> n355
  n64 -.-> n355
  n356[["Ball"]]
  n353 --> n356
  n64 -.-> n356
  n357[["Scarecrow"]]
  n14 --> n357
  n8 --> n357
  n82 --> n357
  n64 -.-> n357
  n358["Stone scythe"]
  n50 --> n358
  n18 --> n358
  n7 --> n358
  n64 -.-> n358
  n359["Wooden scythe"]
  n18 --> n359
  n7 --> n359
  n360["Copper scythe"]
  n167 --> n360
  n14 --> n360
  n64 -.-> n360
  n361["Bronze scythe"]
  n302 --> n361
  n14 --> n361
  n64 -.-> n361
  n362["Iron scythe"]
  n172 --> n362
  n14 --> n362
  n179 -.-> n362
  n363["Steel scythe"]
  n173 --> n363
  n14 --> n363
  n179 -.-> n363
  n364["Wooden shovel"]
  n14 --> n364
  n18 --> n364
  n64 -.-> n364
  n365["Copper shovel"]
  n167 --> n365
  n14 --> n365
  n64 -.-> n365
  n366["Bronze shovel"]
  n302 --> n366
  n14 --> n366
  n64 -.-> n366
  n367["Iron shovel"]
  n172 --> n367
  n14 --> n367
  n179 -.-> n367
  n368["Steel shovel"]
  n173 --> n368
  n14 --> n368
  n179 -.-> n368
  n369["Stone sickle"]
  n50 --> n369
  n18 --> n369
  n7 --> n369
  n370["Copper sickle"]
  n167 --> n370
  n18 --> n370
  n64 -.-> n370
  n371["Iron sickle"]
  n172 --> n371
  n18 --> n371
  n179 -.-> n371
  n372[["Sign"]]
  n14 --> n372
  n18 --> n372
  n373[["Signpost"]]
  n14 --> n373
  n18 --> n373
  n374[["Wall board"]]
  n14 --> n374
  n64 -.-> n374
  n375["Bone skates"]
  n108 --> n375
  n109 --> n375
  n7 --> n375
  n376["Iron skates"]
  n172 --> n376
  n109 --> n376
  n179 -.-> n376
  n377["Snowshoes"]
  n18 --> n377
  n109 --> n377
  n7 --> n377
  n378["Soapstone lamp"]
  n379(["Soapstone"])
  n379 --> n378
  n111 --> n378
  n11 -.-> n378
  n380[["Soapstone stove"]]
  n379 --> n380
  n64 -.-> n380
  n381["Flint spear"]
  n18 --> n381
  n50 --> n381
  n7 --> n381
  n382["Bronze spear"]
  n302 --> n382
  n14 --> n382
  n64 -.-> n382
  n383["Iron spear"]
  n172 --> n383
  n14 --> n383
  n179 -.-> n383
  n384["Sulphur torch"]
  n18 --> n384
  n82 --> n384
  n385(["Sulphur"])
  n385 --> n384
  n386["Sulphur lantern"]
  n169 --> n386
  n167 --> n386
  n385 --> n386
  n64 -.-> n386
  n387[["Sundial"]]
  n77 --> n387
  n167 --> n387
  n64 -.-> n387
  n388["Wooden sword"]
  n18 --> n388
  n7 --> n388
  n389["Stone sword"]
  n50 --> n389
  n18 --> n389
  n7 --> n389
  n64 -.-> n389
  n390["Copper sword"]
  n167 --> n390
  n14 --> n390
  n64 -.-> n390
  n391["Bronze sword"]
  n302 --> n391
  n14 --> n391
  n64 -.-> n391
  n392["Iron sword"]
  n172 --> n392
  n14 --> n392
  n179 -.-> n392
  n393["Steel sword"]
  n173 --> n393
  n14 --> n393
  n179 -.-> n393
  n394["Jug"]
  n298 --> n394
  n243 -.-> n394
  n395["Mugs"]
  n298 --> n395
  n243 -.-> n395
  n396["Candlestick"]
  n172 --> n396
  n149 --> n396
  n179 -.-> n396
  n397["Bouquet"]
  n398(["Wild flowers"])
  n398 --> n397
  n8 --> n397
  n399["Wreath of wild flowers"]
  n398 --> n399
  n8 --> n399
  n400["Vase of flowers"]
  n299 --> n400
  n397 --> n400
  n401["Flour"]
  n402(["Seed"])
  n402 --> n401
  n403["Flatbread"]
  n401 --> n403
  n243 -.-> n403
  n404["Bread in a bowl"]
  n14 --> n404
  n403 --> n404
  n64 -.-> n404
  n405["Salted roe"]
  n67 --> n405
  n116 --> n405
  n406["Flatbread with roe"]
  n403 --> n406
  n405 --> n406
  n67 --> n51
  n407["Primrose tea"]
  n408(["Evening primrose flowers"])
  n408 --> n407
  n4 -.-> n407
  n33 -.-> n407
  n409["Flower wreath"]
  n408 --> n409
  n8 --> n409
  n410[["Framed flower"]]
  n408 --> n410
  n14 --> n410
  n64 -.-> n410
  n299 --> n400
  n408 --> n400
  n411["Poppy-seed roll"]
  n401 --> n411
  n412(["Poppy seeds"])
  n412 --> n411
  n243 -.-> n411
  n413[["Hand quern"]]
  n77 --> n413
  n14 --> n413
  n18 --> n413
  n64 -.-> n413
  n402 --> n401
  n413 -.-> n401
  n31 --> n401
  n413 -.-> n401
  n414["Roasted seeds"]
  n415(["Sunflower seeds"])
  n415 --> n414
  n4 -.-> n414
  n416["Sunflower oil"]
  n415 --> n416
  n413 -.-> n416
  n417["Tar torch"]
  n18 --> n417
  n82 --> n417
  n244 --> n417
  n418["Tarred cloak"]
  n82 --> n418
  n244 --> n418
  n7 --> n418
  n64 -.-> n418
  n96 -.-> n418
  n419[["Hide tent"]]
  n109 --> n419
  n7 --> n419
  n18 --> n419
  n420[["Canvas tent"]]
  n82 --> n420
  n7 --> n420
  n18 --> n420
  n96 -.-> n420
  n421[["Straw target"]]
  n8 --> n421
  n7 --> n421
  n14 --> n421
  n64 -.-> n421
  n422[["Straw dummy"]]
  n22 --> n422
  n8 --> n422
  n7 --> n422
  n64 -.-> n422
  n423["Watering can"]
  n14 --> n423
  n7 --> n423
  n64 -.-> n423
  n424["Copper watering can"]
  n167 --> n424
  n64 -.-> n424
  n425["Iron watering can"]
  n172 --> n425
  n179 -.-> n425
  n426["Waterskin"]
  n122 --> n426
  n7 --> n426
  n96 -.-> n426
  n427["Waterskin with water"]
  n428(["Waterskin with sea water"])
  n428 --> n427
  n4 -.-> n427
  n429[["Nest"]]
  n14 --> n429
  n8 --> n429
  n430[["Wicker coop"]]
  n18 --> n430
  n8 --> n430
  n431[["Plank coop"]]
  n14 --> n431
  n8 --> n431
  n7 --> n431
  n64 -.-> n431
  n432["Boiled egg"]
  n433(["Egg"])
  n433 --> n432
  n427 --> n432
  n433 --> n426
  n427 --> n426
  n4 -.-> n432
  n33 -.-> n432
  n434["Fried eggs"]
  n433 --> n434
  n111 --> n434
  n4 -.-> n434
  n33 -.-> n434
  n435["Mushroom omelette"]
  n433 --> n435
  n3 --> n435
  n4 -.-> n435
  n33 -.-> n435
  n436["Baked shellfish"]
  n437(["Clam"])
  n437 --> n436
  n18 --> n436
  n4 -.-> n436
  n438(["Pearl mussel"])
  n438 --> n436
  n18 --> n436
  n439["Pearl"]
  n438 --> n439
  n18 --> n439
  n4 -.-> n436
  n440["Shellfish chowder"]
  n437 --> n440
  n28 --> n440
  n427 --> n440
  n437 --> n426
  n28 --> n426
  n427 --> n426
  n4 -.-> n440
  n33 -.-> n440
  n438 --> n440
  n28 --> n440
  n427 --> n440
  n438 --> n426
  n28 --> n426
  n427 --> n426
  n438 --> n439
  n28 --> n439
  n427 --> n439
  n4 -.-> n440
  n33 -.-> n440
  n438 --> n51
  n438 --> n439
  n11 -.-> n51
  n441["Pearl necklace"]
  n439 --> n441
  n7 --> n441
  n11 -.-> n441
  n442["Pearl ring"]
  n439 --> n442
  n186 --> n442
  n179 -.-> n442
  n443["Meat stew"]
  n106 --> n443
  n444(["Turnip"])
  n444 --> n443
  n28 --> n443
  n427 --> n443
  n106 --> n426
  n444 --> n426
  n28 --> n426
  n427 --> n426
  n4 -.-> n443
  n33 -.-> n443
  n106 --> n443
  n445(["Onion"])
  n445 --> n443
  n28 --> n443
  n427 --> n443
  n106 --> n426
  n445 --> n426
  n28 --> n426
  n427 --> n426
  n4 -.-> n443
  n33 -.-> n443
  n446["Fish soup"]
  n28 --> n446
  n427 --> n446
  n66 --> n446
  n28 --> n426
  n427 --> n426
  n66 --> n426
  n4 -.-> n446
  n33 -.-> n446
  n447[["Log hive"]]
  n22 --> n447
  n14 --> n447
  n7 --> n447
  n20 -.-> n447
  n448[["Frame hive"]]
  n14 --> n448
  n18 --> n448
  n7 --> n448
  n64 -.-> n448
  n449["Smoker"]
  n299 --> n449
  n8 --> n449
  n18 --> n449
  n450["Honey"]
  n451(["Honeycomb"])
  n451 --> n450
  n452["Beeswax"]
  n451 --> n452
  n453["Wax candle"]
  n452 --> n453
  n8 --> n453
  n454["Blueberry jam"]
  n455(["Blueberry"])
  n455 --> n454
  n450 --> n454
  n4 -.-> n454
  n33 -.-> n454
  n456["Raspberry jam"]
  n457(["Raspberry"])
  n457 --> n456
  n450 --> n456
  n4 -.-> n456
  n33 -.-> n456
  n458["Currant jam"]
  n459(["Currant"])
  n459 --> n458
  n450 --> n458
  n4 -.-> n458
  n33 -.-> n458
  n460["Cranberry jam"]
  n450 --> n460
  n461{{"Cranberries (any)"}}
  n461 --> n460
  n4 -.-> n460
  n33 -.-> n460
  n462["Rose hip jam"]
  n450 --> n462
  n463{{"Rose hips (any)"}}
  n463 --> n462
  n4 -.-> n462
  n33 -.-> n462
  n464["Rowan jam"]
  n450 --> n464
  n36 --> n464
  n4 -.-> n464
  n33 -.-> n464
  n465["Cherry jam"]
  n466(["Cherries"])
  n466 --> n465
  n450 --> n465
  n4 -.-> n465
  n33 -.-> n465
  n467["Apple jam"]
  n128 --> n467
  n450 --> n467
  n4 -.-> n467
  n33 -.-> n467
  n468["Pear jam"]
  n132 --> n468
  n450 --> n468
  n4 -.-> n468
  n33 -.-> n468
  n469["Plum jam"]
  n134 --> n469
  n450 --> n469
  n4 -.-> n469
  n33 -.-> n469
  n470["Mead wort"]
  n450 --> n470
  n427 --> n470
  n450 --> n426
  n427 --> n426
  n471["Honey gingerbread"]
  n401 --> n471
  n450 --> n471
  n243 -.-> n471
  n472["Cocoa beans"]
  n473(["Cocoa pod"])
  n473 --> n472
  n474["Hot cocoa"]
  n472 --> n474
  n427 --> n474
  n472 --> n426
  n427 --> n426
  n4 -.-> n474
  n33 -.-> n474
  n475["Chocolate"]
  n472 --> n475
  n450 --> n475
  n4 -.-> n475
  n33 -.-> n475
  n476["Black dye"]
  n27 --> n476
  n427 --> n476
  n27 --> n426
  n427 --> n426
  n4 -.-> n476
  n33 -.-> n476
  n477["Yellow dye"]
  n408 --> n477
  n427 --> n477
  n408 --> n426
  n427 --> n426
  n4 -.-> n477
  n33 -.-> n477
  n478["Pink dye"]
  n427 --> n478
  n461 --> n478
  n427 --> n426
  n461 --> n426
  n4 -.-> n478
  n33 -.-> n478
  n457 --> n478
  n427 --> n478
  n457 --> n426
  n427 --> n426
  n4 -.-> n478
  n33 -.-> n478
  n479["Violet dye"]
  n455 --> n479
  n427 --> n479
  n455 --> n426
  n427 --> n426
  n4 -.-> n479
  n33 -.-> n479
  n480["Brown dye"]
  n32 --> n480
  n427 --> n480
  n32 --> n426
  n427 --> n426
  n4 -.-> n480
  n33 -.-> n480
  n481["White dye"]
  n80 --> n481
  n427 --> n481
  n80 --> n426
  n427 --> n426
  n4 -.-> n481
  n33 -.-> n481
  n482["Grey dye"]
  n483(["Ash"])
  n483 --> n482
  n427 --> n482
  n483 --> n426
  n427 --> n426
  n4 -.-> n482
  n33 -.-> n482
  n484["Green dye"]
  n130 --> n484
  n427 --> n484
  n130 --> n426
  n427 --> n426
  n4 -.-> n484
  n33 -.-> n484
  n485["Ochre dye"]
  n486(["Ochre"])
  n486 --> n485
  n427 --> n485
  n486 --> n426
  n427 --> n426
  n4 -.-> n485
  n33 -.-> n485
  n487["Red dye"]
  n488(["Madder root"])
  n488 --> n487
  n427 --> n487
  n488 --> n426
  n427 --> n426
  n4 -.-> n487
  n33 -.-> n487
  n489["Blue dye"]
  n490(["Woad leaves"])
  n490 --> n489
  n427 --> n489
  n490 --> n426
  n427 --> n426
  n4 -.-> n489
  n33 -.-> n489
  n491["Purple dye"]
  n492(["Murex snail"])
  n492 --> n491
  n427 --> n491
  n492 --> n426
  n427 --> n426
  n4 -.-> n491
  n33 -.-> n491
  n493[["Dye vat"]]
  n14 --> n493
  n7 --> n493
  n427 --> n493
  n14 --> n426
  n7 --> n426
  n427 --> n426
  n64 -.-> n493
  n494["Roof tiles"]
  n87 --> n494
  n243 -.-> n494
  n495["Green roof tiles"]
  n494 --> n495
  n484 --> n495
  n243 -.-> n495
  n496["Slate"]
  n56 --> n496
  n64 -.-> n496
  n76 -.-> n496
  n497[["Fermenting barrel"]]
  n14 --> n497
  n18 --> n497
  n7 --> n497
  n64 -.-> n497
  n498["Kvass wort"]
  n403 --> n498
  n427 --> n498
  n403 --> n426
  n427 --> n426
  n499["Turnip in brine"]
  n444 --> n499
  n116 --> n499
  n500["Carrot in brine"]
  n28 --> n500
  n116 --> n500
  n501["Cabbage in brine"]
  n502(["Cabbage"])
  n502 --> n501
  n116 --> n501
  n503["Beet in brine"]
  n504(["Beet"])
  n504 --> n503
  n116 --> n503
  n505["Apple juice"]
  n128 --> n505
  n506["Beer wort"]
  n402 --> n506
  n427 --> n506
  n402 --> n426
  n427 --> n426
  n4 -.-> n506
  n33 -.-> n506
  n507["Pickled mushrooms"]
  n508(["Vinegar"])
  n508 --> n507
  n3 --> n507
  n509["Dried thyme"]
  n510(["Thyme sprigs"])
  n510 --> n509
  n105 -.-> n509
  n511["Dried mint"]
  n512(["Mint sprigs"])
  n512 --> n511
  n105 -.-> n511
  n513["Thyme tea"]
  n509 --> n513
  n427 --> n513
  n509 --> n426
  n427 --> n426
  n4 -.-> n513
  n33 -.-> n513
  n514["Mint tea"]
  n511 --> n514
  n427 --> n514
  n511 --> n426
  n427 --> n426
  n4 -.-> n514
  n33 -.-> n514
  n515["Dried fireweed"]
  n516(["Fireweed leaves"])
  n516 --> n515
  n105 -.-> n515
  n517["Fireweed tea"]
  n515 --> n517
  n427 --> n517
  n515 --> n426
  n427 --> n426
  n4 -.-> n517
  n33 -.-> n517
  n518["Herbal blend"]
  n509 --> n518
  n511 --> n518
  n515 --> n518
  n427 --> n518
  n509 --> n426
  n511 --> n426
  n515 --> n426
  n427 --> n426
  n4 -.-> n518
  n33 -.-> n518
  n519["Healing balm"]
  n129 --> n519
  n509 --> n519
  n16 --> n519
  n4 -.-> n519
  n33 -.-> n519
  n106 --> n115
  n508 --> n115
  n508 --> n117
  n66 --> n117
  n520["Golden root tea"]
  n521(["Golden root"])
  n521 --> n520
  n427 --> n520
  n521 --> n426
  n427 --> n426
  n4 -.-> n520
  n33 -.-> n520
  n522["Cloudberry jam"]
  n523(["Cloudberry"])
  n523 --> n522
  n450 --> n522
  n4 -.-> n522
  n33 -.-> n522
  n524["Blue-green dye"]
  n525(["Copperwort"])
  n525 --> n524
  n427 --> n524
  n525 --> n426
  n427 --> n426
  n4 -.-> n524
  n33 -.-> n524
  n526["Rust dye"]
  n527(["Rustwort"])
  n527 --> n526
  n427 --> n526
  n527 --> n426
  n427 --> n426
  n4 -.-> n526
  n33 -.-> n526
  n528["Slate dye"]
  n529(["Tinwort"])
  n529 --> n528
  n427 --> n528
  n529 --> n426
  n427 --> n426
  n4 -.-> n528
  n33 -.-> n528
  n530["Silver dye"]
  n531(["Silverweed"])
  n531 --> n530
  n427 --> n530
  n531 --> n426
  n427 --> n426
  n4 -.-> n530
  n33 -.-> n530
  n532["Gold dye"]
  n533(["Goldbloom"])
  n533 --> n532
  n427 --> n532
  n533 --> n426
  n427 --> n426
  n4 -.-> n532
  n33 -.-> n532
  n534["Rosehip tea"]
  n427 --> n534
  n463 --> n534
  n427 --> n426
  n463 --> n426
  n4 -.-> n534
  n33 -.-> n534
  n535["Vegetable stew"]
  n444 --> n535
  n28 --> n535
  n536(["Peas"])
  n536 --> n535
  n427 --> n535
  n444 --> n426
  n28 --> n426
  n536 --> n426
  n427 --> n426
  n4 -.-> n535
  n33 -.-> n535
  n537["Mushroom stew"]
  n444 --> n537
  n427 --> n537
  n3 --> n537
  n444 --> n426
  n427 --> n426
  n3 --> n426
  n4 -.-> n537
  n33 -.-> n537
  n538["Shchi"]
  n502 --> n538
  n6 --> n538
  n445 --> n538
  n427 --> n538
  n502 --> n426
  n6 --> n426
  n445 --> n426
  n427 --> n426
  n4 -.-> n538
  n33 -.-> n538
  n539["Borscht"]
  n504 --> n539
  n502 --> n539
  n6 --> n539
  n445 --> n539
  n427 --> n539
  n504 --> n426
  n502 --> n426
  n6 --> n426
  n445 --> n426
  n427 --> n426
  n4 -.-> n539
  n33 -.-> n539
  n428 --> n427
  n428 --> n116
  n4 -.-> n427
  n33 -.-> n427
  n540[["Crayfish trap"]]
  n18 --> n540
  n7 --> n540
  n541["Boiled crayfish"]
  n542(["Crayfish"])
  n542 --> n541
  n427 --> n541
  n542 --> n426
  n427 --> n426
  n4 -.-> n541
  n33 -.-> n541
  n543["Crayfish soup"]
  n542 --> n543
  n28 --> n543
  n427 --> n543
  n542 --> n426
  n28 --> n426
  n427 --> n426
  n4 -.-> n543
  n33 -.-> n543
  n26 --> n427
  n426 --> n427
  n4 -.-> n427
  n33 -.-> n427
  n544[["Well"]]
  n56 --> n544
  n22 --> n544
  n14 --> n544
  n7 --> n544
  n64 -.-> n544
  n545["Bucket"]
  n14 --> n545
  n7 --> n545
  n64 -.-> n545
  n546[["Wind chime"]]
  n167 --> n546
  n14 --> n546
  n7 --> n546
  n64 -.-> n546
  n237 --> n546
  n138 --> n546
  n7 --> n546
  n547[["Window"]]
  n14 --> n547
  n169 --> n547
  n64 -.-> n547
  n548[["Window 1×2"]]
  n14 --> n548
  n169 --> n548
  n64 -.-> n548
  n549[["Window 2×1"]]
  n14 --> n549
  n169 --> n549
  n64 -.-> n549
  n550[["Window 2×2"]]
  n14 --> n550
  n169 --> n550
  n64 -.-> n550
  n551[["Window 3×2"]]
  n14 --> n551
  n169 --> n551
  n64 -.-> n551
  n552[["Little rug"]]
  n82 --> n552
  n253 -.-> n552
  n553[["Wide rug"]]
  n82 --> n553
  n253 -.-> n553
  n554[["Large rug"]]
  n82 --> n554
  n253 -.-> n554
  n555[["Runner rug"]]
  n82 --> n555
  n253 -.-> n555
```
