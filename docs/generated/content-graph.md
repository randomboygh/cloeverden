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
| 0 | Rot, Cross, Stone cross, Headstone, Cairn, Collectible card, Heap under the bats, Bat droppings, Beaver lodge, Wolf den, Fox den, Rabbit burrow, Bear den, Deer bed, Boar bed, Puppy in your arms, Eagle's nest, Fennec's burrow, Kitten in your arms, Caught mouse, Marmots' burrow, Molehill, Pika's hay, Snow leopard's lay, Stag antlers, Moose antlers, Ibex horns, Gazelle horns, Yak horns, Boar tusks, Bear claw, Wolf fang, Crocodile skull, Lock of a lion's mane, Ostrich plume, Golden eagle feather, Viper slough, Feather grass, Red tulip bulb, Yellow tulip bulb, White tulip bulb, Pink tulip bulb, Poppy seeds, Copperwort, Copperwort seeds, Blueberry, Prickly pear fruit, Cactus seeds, Cattail seeds, Clover seeds, Cranberry, Frosted cranberries, Cranberry seeds, Currant, Fern spores, Herb seeds, Sedge seeds, Tall grass seeds, Meadow herb seeds, Yellow flower seeds, White flower seeds, Red flower seeds, Pink flower seeds, Orange flower seeds, Violet flower seeds, Blue flower seeds, Beet seeds, Beet, Cabbage seeds, Cabbage, Carrot seeds, Carrot, Ivy, Madder root, Madder seeds, Mimosa seeds, Monstera seeds, Mushroom, Glowing mushroom, Morels, Honey fungus, Porcini, Chanterelles, Fly agaric, Mushroom spores, Glowing mushroom spores, Morel spores, Honey fungus spores, Porcini spores, Chanterelle spores, Fly agaric spores, Onion seeds, Onion, Peas, Seed potato, Potato, Raspberry, Reed seeds, Turnip seeds, Turnip, Guelder rose berries, Frosted guelder rose, Wasp nest, Water lily seeds, Woad leaves, Woad seeds, Rock crystal, Fiber, Piece of coral, Moss, Moss spores, Peat, Salt, Snow, Cloudberry, Cloudberry seeds, Land, Sand, Clay, Amber, Seashell, Feather, Ochre, Murex snail, Stone, Flint, Branch, Acacia pod, Apple, Apple seeds, Banana, Cocoa pod, Birch catkin, Bird cherry, Ceiba pod, Rubber tree seed, Mahogany seed, Cherries, Cherry pit, Fan palm fruit, Fir cone, Larch cone, Linden nutlets, Mangrove propagule, Maple samara, Acorn, Coconut, Sprouted coconut, Pine cone, Poplar fluff, Red maple samara, Rowan, Frosted rowan, Rowan seeds, Cone, Willow catkin, Bait, Stairs, Sunken rowing boat, Sunken fishing boat, Ribs of an old boat, Sunken chest, Caught hare, Small carcass, Carcass, Goose down, Goose carcass, Moose's bed, Moose's body, Piglet in your arms, Pig carcass, Truffle, Nettle leaves, Nettle seeds, Pear, Pear seeds, Plums, Plum pit, Puffball, Puffball spores, Sundew leaves, Sundew seeds, Driftwood, Seaweed, Manure, Weeds, Pumpkin seeds, Pumpkin, Rustwort, Rustwort seeds, Tinwort, Tinwort seeds, Bottle with a message, Glass bottle, Bottle of water, Traveller's note, Sheet of notes, Piece of a map, Traveller's chest, Goldbloom, Goldbloom seeds, Silverweed, Silverweed seeds, Hare fluff, Sheep's wool, Goat down, Flax seeds, Flax stems, Spider's web, Spider's silk, Wild flowers, Seed, Evening primrose flowers, Evening primrose seeds, Sunflower seeds, Egg, Live hen, Live rooster, Live chick, Ostrich's nest, Ostrich's egg, Ostrich's body, Clam, Pearl mussel, Ambergris, Thyme sprigs, Mint sprigs, Fireweed leaves, Thyme seeds, Mint seeds, Fireweed seeds, Rose hip, Frosted rose hips, Crayfish |
| 1 | Campfire, Dry bouquet, Roast mushrooms, Baked potato, Cord, Bandage, Snowball, Wattle, Kapok, Woven hat, Pit cover, Pebbles, Torch, Whetstone, Raw meat, Hide, Bone, Goose with apples, Baked pumpkin, Bottle for a message, Bottle with a message, Wool yarn, Linen thread, Bouquet, Wreath of wild flowers, Flour, Flower wreath, Roasted seeds, Wicker coop, Baked shellfish, Pearl, Cocoa beans, Ash, Apple juice, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine |
| 2 | Blind fish, Copper ore, Poultice, Ice, Ammonite, Fossil bone, Leaf imprint, Lodestone, Geode, Chalk, Spruce wreath, Spruce garland, Big snare, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Woven pouch, Workbench, Roach, Pike, Salmon, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Cod, Parrotfish, Catfish, Burbot, Tench, Perch, Insect net, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Roast meat, Salted meat, Grass bedding, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Small fishing net, Fish spear, Door wreath, Flint knife, Wooden pickaxe, Wicker quiver, Wooden scythe, Wicker shield, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Hide tent, Crayfish trap, Wind chime |
| 3 | Coral beads, Coral pendant, Log, Rubber tree sap, Red roe, Roast fish, Cut stone, Arrow, Drying rack, Fat, Tooth, Bird call, Salted fish, Lard, Ice swan, Ice mammoth, Ice deer, Berry ice, Shell beads, Bone amulet, Kiln, Hide rug, Hide on the wall, White pebbles, Grey pebbles, Yellow pebbles, Stone axe, Pipe, Flute, Bone needle, Stone pickaxe, Amber pendant, Sap cup, Stone scythe, Felt boots, Stone sword, Pearl necklace, Slate |
| 4 | Brick, Charcoal, Planks, Waterer, Haystack, Log wall, Boundary post, Carved pole, Setts, Whitewashed stone, Jerky, Salted lard, Leather, Paper, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Fur sleeping bag, Tallow candle, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Grains of gold, Fur hat, Tooth necklace, Raft, Stone bench, Stone table, Small mosaic tile, Mosaic tile, Large mosaic tile, Black pebbles, Water compass, Hide quiver, Rope arrow, Rope arrow, Rubber, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Stone statue, Stone statue, Stone statue, Flatbread, Salted roe, Poppy-seed roll, Straw dummy, Ambergris perfume, Roof tiles, Dried thyme, Dried mint, Dried fireweed, Zip line post, Zip line trestle |
| 5 | Deck boards, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Coral on a stand, Feeder, Snowman, Banana bush, Cocoa tree, Weather vane, Trophy board, Insect case, Insect frame, Big chest, Bloomery, Wooden bow, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Game table, Game board, Pack of cards, Treasure chest, Treasure map, Pumpkin lantern, Empty pumpkin lantern, Figurine shelf, Fireplace, Forge, Bellows, Hatch, Hatch 2×2, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Ice lantern, Empty ice lantern, Leather bag, Leather sling, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Red pebbles, Blank note, Note, Note board, Wall note board, Potter's wheel, Drum, Gusli, Lyre, Rain barrel, Rain catcher, Ball, Wooden shield, Wooden shovel, Sign, Signpost, Wall board, Sky lantern, Round sky lantern, Box sky lantern, Fallen lantern, Spinning wheel, Bread in a bowl, Flatbread with roe, Framed flower, Hand quern, Straw target, Watering can, Watering can with water, Waterskin, Waterskin with water, Waterskin with sea water, Nest, Plank coop, Log hive, Frame hive, Bee colony, Honeycomb, Milk, Sour milk, Churn, Cheese press, Fermenting barrel, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Rose hip bush, Well, Bucket, Bucket of water, Zip line gate |
| 6 | Cloth, Copper ingot, Smoked meat, Smoked fish, Smoked lard, Compost, Glass, Gold ingot, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Honey, Beeswax, Butter, Dye vat, Kvass wort, Kvass, Pickled mushrooms |
| 7 | Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Wicker armchair, Folding screen, Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Card table, Blank book, Book, Pumpkin scarecrow, Canvas backpack, Floating lantern, Packs, Saddlebags, Tin ore, Glass jar, Fireflies in a jar, Copper gold pan, Rope with a grappling hook, Greenhouse, Copper hoe, Ice auger, Copper ring, Fishing net, Kite, Bed, Rug, Rug, Pillow, Stone bed, Feather bed, Swimming vest, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Clay pot, Crucible, Aquarium, Fish bowl, Copper axe, Kalimba, Copper knife, Glass mirror, Copper needle, Oil lamp, Empty oil lamp, Copper pickaxe, Rubber boots, Scarecrow, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Jug, Mugs, Canvas tent, Copper watering can, Copper watering can with water, Wax candle, Mead wort, Mead, Honey gingerbread, Ambergris incense, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Little rug, Little rug, Wide rug, Wide rug, Large rug, Large rug, Runner rug, Runner rug, Zip line rope |
| 8 | Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Tin ingot, Mushroom lamp, Tar, Vase of flowers, Wilted flowers, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Smoker, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Cheese, Aged cheese, Milk porridge, Pancakes, Cocoa with milk, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Beer, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup |
| 9 | Composite bow, Rowing boat, Drip barrel, Fire arrow, Big fishing net, Lantern, Empty lantern, Bronze ingot, Tar torch, Tarred cloak, Syrniki, Cheese flatbread, Green roof tiles, Healing balm |
| 10 | Iron ore, Gold ore, Platinum ore, Silver ore, Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword |
| 11 | Bloom, Platinum ingot, Silver ingot |
| 12 | Iron ingot, Silver mirror |
| 13 | Cart, Saddle, Steel ingot, Anvil, Long rope, Dutch stove |
| 14 | Amethyst, Emerald, Topaz, Ruby, Turquoise, Mammoth tusk, Soapstone, Golden root, Meteoric iron, Obsidian, Basalt, Volcanic ash, Sulphur, Pumice, Mahogany log, Gold block, Platinum block, Silver block, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Gold circlet, Rock crystal pendant, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shears, Steel shears, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Iron watering can, Iron watering can with water, Pearl ring |
| 15 | Cut basalt, Turquoise beads, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Ivory mammoth, Ivory seal, Ivory owl, Tusk arch, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Teal pebbles, Green pebbles, Violet pebbles, Obsidian knife, Obsidian sword, Obsidian mirror, Red planks, Compass, Soapstone stove, Soapstone lamp, Empty soapstone lamp, Sulphur torch, Sulphur lantern, Empty sulphur lantern, Golden root tea |
| 16 | Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |

## Where from and where to

Where from: every way to the item, first the one that gives it its depth. Where to: the recipes that use it up,
the recipes made at it as a station, what is mended with it, and what it is for itself.

| Item | Depth | Where from | Where to |
|---|---|---|---|
| Campfire `core:campfire` | 1 | recipe: Campfire | station of recipes: Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Roast mushrooms, Baked potato, Poultice, Roasted acorns, Roast fish, Roast meat, Goose with apples, Roast with truffle, Bone glue, Nettle salve, Sundew glue, Baked pumpkin, Rubber, Primrose tea, Roasted seeds, Waterskin with water (boil sea water), Boiled egg, Fried eggs, Mushroom omelette, Fried eggs (an ostrich's egg), Omelette (an ostrich's egg), Baked shellfish (clams), Baked shellfish (mussels), Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Milk porridge, Pancakes, Syrniki, Cheese flatbread, Cocoa with milk, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Healing balm, Golden root tea, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Waterskin with water (boil sea water in a pot), Boiled crayfish, Crayfish soup, Waterskin with water (melt snow in a pot); stores things: 3 slots; burns: put out and lit with fuel |
| Rot `core:rot` | 0 | special source; spoil: Blind fish, Caught mouse, Copperwort, Blueberry, Prickly pear fruit, Cranberry, Frosted cranberries, Currant, Beet, Cabbage, Carrot, Mushroom, Glowing mushroom, Roast mushrooms, Morels, Honey fungus, Porcini, Chanterelles, Fly agaric, Onion, Potato, Baked potato, Raspberry, Turnip, Guelder rose berries, Frosted guelder rose, Woad leaves, Cloudberry, Apple, Banana, Cherries, Rowan, Frosted rowan, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Roach, Pike, Salmon, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Red roe, Cod, Parrotfish, Catfish, Burbot, Tench, Perch, Roast fish, Raw meat, Roast meat, Goose with apples, Salted meat, Salted fish, Lard, Salted lard, Truffle, Roast with truffle, Nettle leaves, Pear, Plums, Puffball, Seaweed, Weeds, Pumpkin, Baked pumpkin, Rustwort, Tinwort, Goldbloom, Silverweed, Wild flowers, Bouquet, Salted roe, Flatbread with roe, Evening primrose flowers, Primrose tea, Poppy-seed roll, Egg, Boiled egg, Fried eggs, Mushroom omelette, Ostrich's egg, Clam, Pearl mussel, Baked shellfish, Shellfish chowder, Meat stew, Fish soup, Mead wort, Mead, Honey gingerbread, Hot cocoa, Sour milk, Butter, Cottage cheese, Young cheese, Cheese, Milk porridge, Pancakes, Syrniki, Cheese flatbread, Cocoa with milk, Kvass wort, Apple juice, Beer wort, Turnip in brine, Carrot in brine, Kvass, Cider, Beer, Sour turnip, Sour carrot, Pickled mushrooms, Cabbage in brine, Sauerkraut, Beet in brine, Sour beet, Thyme sprigs, Mint sprigs, Thyme tea, Mint tea, Fireweed leaves, Fireweed tea, Herbal blend, Golden root tea, Rose hip, Frosted rose hips, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Crayfish, Boiled crayfish, Crayfish soup | feeds_on: Sow, Hog, Piglet; into recipes: Compost from rot |
| Cross `core:grave` | 0 | special source | station |
| Stone cross `core:grave_stone_cross` | 0 | special source | station |
| Headstone `core:grave_headstone` | 0 | special source | station |
| Cairn `core:grave_cairn` | 0 | special source | station |
| Collectible card `core:card` | 0 | special source | station |
| Heap under the bats `animals:bat_guano` | 0 | special source | stores things: 1 slots |
| Bat droppings `animals:guano` | 0 | lay: Bat | — |
| Beaver lodge `animals:beaver_lodge` | 0 | special source | station |
| Blind fish `animals:cave_fish` | 2 | fish: Blind fish | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Wolf den `animals:wolf_den` | 0 | special source | station |
| Fox den `animals:fox_den` | 0 | special source | station |
| Rabbit burrow `animals:hare_hole` | 0 | special source | station |
| Bear den `animals:bear_den` | 0 | special source | station |
| Deer bed `animals:deer_lay` | 0 | special source | station |
| Boar bed `animals:boar_bed` | 0 | special source | station |
| Puppy in your arms `animals:live_pup` | 0 | trap: Puppy | — |
| Eagle's nest `animals:eagle_nest` | 0 | special source | stores things: 1 slots |
| Fennec's burrow `animals:fennec_den` | 0 | special source | station |
| Kitten in your arms `animals:live_kitten` | 0 | trap: Kitten | — |
| Caught mouse `animals:caught_mouse` | 0 | hunt: Mouse | feeds_on: Wild cat, Cat, Kitten |
| Marmots' burrow `animals:marmot_burrow` | 0 | special source | station |
| Molehill `animals:molehill` | 0 | special source | stores things: 1 slots |
| Pika's hay `animals:pika_hay` | 0 | special source | stores things: 1 slots |
| Snow leopard's lay `animals:leopard_lay` | 0 | special source | station |
| Stag antlers `animals:stag_antlers` | 0 | hunt: Deer; shed: Deer | — |
| Moose antlers `animals:moose_antlers` | 0 | hunt: Moose; shed: Moose | — |
| Ibex horns `animals:ibex_horns` | 0 | hunt: Ibex | — |
| Gazelle horns `animals:gazelle_horns` | 0 | hunt: Gazelle | — |
| Yak horns `animals:yak_horns` | 0 | hunt: Yak | — |
| Boar tusks `animals:boar_tusks` | 0 | hunt: Boar | — |
| Bear claw `animals:bear_claw` | 0 | hunt: Bear | — |
| Wolf fang `animals:wolf_fang` | 0 | hunt: Wolf | — |
| Crocodile skull `animals:crocodile_skull` | 0 | hunt: Crocodile | — |
| Lock of a lion's mane `animals:lion_mane` | 0 | hunt: Lion | — |
| Ostrich plume `animals:ostrich_plume` | 0 | hunt: Ostrich | — |
| Golden eagle feather `animals:eagle_feather` | 0 | hunt: Golden eagle; shed: Golden eagle | — |
| Viper slough `animals:viper_slough` | 0 | shed: Viper | — |
| Feather grass `biomes:feather_grass` | 0 | mow: Feather grass | into recipes: Dry bouquet |
| Dry bouquet `biomes:dry_bouquet` | 1 | recipe: Dry bouquet | — |
| Red tulip bulb `biomes:tulip_bulb_red` | 0 | mow: Red tulip | grows: Red tulip |
| Yellow tulip bulb `biomes:tulip_bulb_yellow` | 0 | mow: Yellow tulip | grows: Yellow tulip |
| White tulip bulb `biomes:tulip_bulb_white` | 0 | mow: White tulip | grows: White tulip |
| Pink tulip bulb `biomes:tulip_bulb_pink` | 0 | mow: Pink tulip | grows: Pink tulip |
| Poppy seeds `biomes:poppy_seeds` | 0 | mow: Poppy | into recipes: Poppy-seed roll |
| Brick `materials:brick` | 4 | recipe: Brick; dig: Brick | into recipes: Bloomery, Fireplace, Forge, Dutch stove, Red pebbles; block: Brick |
| Charcoal `materials:charcoal` | 4 | recipe: Charcoal; melt: Snowman; by-product: Tar | into recipes: Snowman, Copper ingot, Glass, Bloom, Iron ingot, Steel ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Blank notes, Bronze ingot, Black dye; fuel |
| Cloth `materials:cloth` | 6 | recipe: Coarse cloth, Cloth from yarn, Linen cloth | into recipes: Wicker armchair, Folding screen, Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Card table, Blank book, Pumpkin scarecrow, Canvas backpack, Floating lanterns, Packs, Saddlebags, Fire arrows, Fishing net, Kite, Bed, Rug, Pillow, Stone bed, Iron chair, Iron bed, Feather bed, Kapok pillow, Swimming vest, Singing bowl, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Canopy bed, Rubber boots, Scarecrow, Sulphur torch, Tar torch, Tarred cloak, Canvas tent, Little rug, Wide rug, Large rug, Runner rug |
| Copper ore `materials:copper_ore` | 2 | dig: Copper ore | into recipes: Copper ingot |
| Copper ingot `materials:copper_bar` | 6 | recipe: Copper ingot | mends: Copper gold pan, Copper hoe, Ice auger, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Copper sword; into recipes: Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Lantern, Bronze ingot, Copper axe, Kalimba, Copper knife, Copper needle, Compass, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sulphur lantern, Sundial, Copper sword, Copper watering can, Wind chime, Zip line rope |
| Copperwort `materials:copperwort` | 0 | mow: Copperwort | into recipes: Blue-green dye |
| Copperwort seeds `materials:copperwort_seeds` | 0 | mow: Copperwort | grows: Copperwort |
| Planks `materials:planks` | 4 | recipe: Plank of driftwood, Planks; dig: Planks | mends: Wooden shield, Wooden shovel; into recipes: Coral on a stand, Feeder, Weather vane, Trophy board, Insect frame, Insect case, Wall flag, Big chest, Wooden bow, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Game board, Game table, Card table, Treasure chest, Pumpkin scarecrow, Figurine shelf, Cart, Saddle, Bellows, Gold pan of planks, Greenhouse, Hatch, Hatch 2×2, Copper hoe, Iron hoe, Ice auger, Rowing boat, Drip barrel, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Sky iron knife, Piece of the sky, Note board, Wall note board, Obsidian sword, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Potter's wheel, Fish bowl, Aquarium, Large aquarium, Deck boards, Copper axe, Bronze axe, Iron axe, Steel axe, Bell, Drum, Gusli, Kalimba, Lyre, Bells, Copper knife, Bronze knife, Iron knife, Steel knife, Herringbone parquet, Stepped parquet, Slanting parquet, Glass mirror, Music box, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Rain barrel, Scarecrow, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shield, Copper shield, Bronze shield, Iron shield, Steel shield, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Sign, Signpost, Wall board, Bronze spear, Iron spear, Spinning wheel, Copper sword, Bronze sword, Iron sword, Steel sword, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Log hive, Frame hive, Churn, Cheese press, Dye vat, Fermenting barrel, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line gate, Zip line rope; block: Planks |
| Deck boards `materials:boardwalk` | 5 | recipe: Deck boards; dig: Boardwalk | block: Boardwalk |
| Blueberry `plants:blueberry` | 0 | gather: Blueberry | into recipes: Dried berries, Berry pastila, Berry ice, Blueberry jam, Violet dye; feeds_on: Black grouse, Marmot, Ptarmigan; food |
| Blueberry bush `plants:blueberry_bush` | 5 | dig out: Blueberry | plants: Blueberry |
| Prickly pear fruit `plants:cactus_fruit` | 0 | mow: Cactus | food |
| Cactus seeds `plants:cactus_seeds` | 0 | mow: Cactus | grows: Cactus |
| Cattail seeds `plants:cattail_seeds` | 0 | mow: Cattail | grows: Cattail |
| Clover seeds `plants:clover_seeds` | 0 | bring: Raven; mow: Clover | grows: Clover |
| Cranberry `plants:cranberry` | 0 | mow: Cranberry | into recipes: Dried berries, Berry pastila, Berry ice, Cranberry jam, Pink dye; feeds_on: Black grouse, Ptarmigan; food |
| Frosted cranberries `plants:cranberry_frosted` | 0 | spoil: Cranberry | into recipes: Dried berries, Berry pastila, Berry ice, Cranberry jam, Pink dye; food |
| Cranberry seeds `plants:cranberry_seeds` | 0 | mow: Cranberry | grows: Cranberry |
| Currant `plants:currant` | 0 | gather: Currant | into recipes: Dried berries, Berry pastila, Berry ice, Currant jam; food |
| Currant bush `plants:currant_bush` | 5 | dig out: Currant | plants: Currant |
| Fern spores `plants:fern_seeds` | 0 | mow: Fern | grows: Fern |
| Herb seeds `plants:grass_seeds` | 0 | mow: Grass, Flowers, Yellow flowers, White flowers, Red flowers, Pink flowers, Orange flowers, Violet flowers, Blue flowers | sows: Grass |
| Sedge seeds `plants:sedge_seeds` | 0 | mow: Sedge | grows: Sedge |
| Tall grass seeds `plants:tall_grass_seeds` | 0 | mow: Tall grass | grows: Tall grass |
| Meadow herb seeds `plants:herbs_seeds` | 0 | mow: Herbs, Steppe sage, Adonis | grows: Herbs |
| Yellow flower seeds `plants:flowers_seeds` | 0 | bring: Raven; mow: Yellow flowers, Daisy, Flowers | into recipes: Hanging basket of yellow flowers; grows: Yellow flowers |
| White flower seeds `plants:flowers_seeds_white` | 0 | mow: White flowers, Flowers | into recipes: Hanging basket of white flowers; grows: White flowers |
| Red flower seeds `plants:flowers_seeds_red` | 0 | mow: Red flowers, Flowers | into recipes: Hanging basket of red flowers; grows: Red flowers |
| Pink flower seeds `plants:flowers_seeds_pink` | 0 | mow: Pink flowers | into recipes: Hanging basket of pink flowers; grows: Pink flowers |
| Orange flower seeds `plants:flowers_seeds_orange` | 0 | mow: Orange flowers | into recipes: Hanging basket of orange flowers; grows: Orange flowers |
| Violet flower seeds `plants:flowers_seeds_violet` | 0 | mow: Violet flowers | into recipes: Hanging basket of violet flowers; grows: Violet flowers |
| Blue flower seeds `plants:flowers_seeds_blue` | 0 | mow: Blue flowers | into recipes: Hanging basket of blue flowers; grows: Blue flowers |
| Beet seeds `plants:beet_seeds` | 0 | mow: Beet, Giant beet, Sea beet, Tall grass | grows: Beet |
| Beet `plants:beet` | 0 | mow: Beet, Giant beet | feeds_on: Sow, Hog, Piglet; into recipes: Beet in brine, Borscht; food |
| Cabbage seeds `plants:cabbage_seeds` | 0 | mow: Cabbage, Giant cabbage, Wild cabbage, Tall grass | grows: Cabbage |
| Cabbage `plants:cabbage` | 0 | mow: Cabbage, Giant cabbage | feeds_on: Sow, Hog, Piglet; into recipes: Cabbage in brine, Shchi, Borscht; food |
| Carrot seeds `plants:carrot_seeds` | 0 | mow: Carrot, Giant carrot, Herbs | grows: Carrot |
| Carrot `plants:carrot` | 0 | root: Sow, Hog, Piglet; melt: Snowman; mow: Carrot, Giant carrot | feeds_on: Hare, Leveret, Sow, Hog, Piglet, Deer, Gazelle, Ibex, Yak, Zebra, Moose; into recipes: Snowman, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Carrot in brine, Vegetable stew, Crayfish soup; food |
| Ivy `plants:ivy` | 0 | mow: Ivy | station |
| Juniper bush `plants:juniper_bush` | 5 | dig out: Juniper | plants: Juniper |
| Madder root `plants:madder_root` | 0 | root: Sow, Hog; dig out: Madder | into recipes: Red dye |
| Madder seeds `plants:madder_seeds` | 0 | mow: Madder | grows: Madder |
| Mimosa seeds `plants:mimosa_seeds` | 0 | mow: Shy mimosa | grows: Shy mimosa |
| Monstera seeds `plants:monstera_seeds` | 0 | mow: Monstera | grows: Monstera |
| Mushroom `plants:mushroom` | 0 | root: Sow, Hog, Piglet; mow: Mushrooms | into recipes: Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom stew; feeds_on: Sow, Hog, Piglet; food |
| Glowing mushroom `plants:glow_mushroom` | 0 | mow: Glowing mushrooms | into recipes: Mushroom lamp; food |
| Roast mushrooms `plants:fried_mushrooms` | 1 | recipe: Roast mushrooms | feeds_on: Sow, Hog, Piglet; food; cures |
| Morels `plants:morel` | 0 | mow: Morels | into recipes: Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom stew; feeds_on: Sow, Hog, Piglet; food |
| Honey fungus `plants:honey_fungus` | 0 | root: Sow, Hog; mow: Honey fungus | into recipes: Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom stew; feeds_on: Sow, Hog, Piglet; food |
| Porcini `plants:porcini` | 0 | root: Sow, Hog; mow: Porcini | into recipes: Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom stew; feeds_on: Sow, Hog, Piglet; food |
| Chanterelles `plants:chanterelle` | 0 | root: Sow, Hog; mow: Chanterelles | into recipes: Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom stew; feeds_on: Sow, Hog, Piglet; food |
| Fly agaric `plants:fly_agaric` | 0 | mow: Fly agaric | food |
| Mushroom spores `plants:mushrooms_seeds` | 0 | mow: Mushrooms | grows: Mushrooms |
| Glowing mushroom spores `plants:glow_mushrooms_seeds` | 0 | mow: Glowing mushrooms | grows: Glowing mushrooms |
| Morel spores `plants:morel_seeds` | 0 | mow: Morels | grows: Morels |
| Honey fungus spores `plants:honey_fungus_seeds` | 0 | mow: Honey fungus | grows: Honey fungus |
| Porcini spores `plants:porcini_seeds` | 0 | mow: Porcini | grows: Porcini |
| Chanterelle spores `plants:chanterelle_seeds` | 0 | mow: Chanterelles | grows: Chanterelles |
| Fly agaric spores `plants:fly_agaric_seeds` | 0 | mow: Fly agaric | grows: Fly agaric |
| Onion seeds `plants:onion_seeds` | 0 | mow: Onion, Giant onion, Wild onion, Herbs | grows: Onion |
| Onion `plants:onion` | 0 | mow: Onion, Giant onion | feeds_on: Sow, Hog, Piglet; into recipes: Meat stew, Shchi, Borscht; food |
| Peas `plants:peas` | 0 | mow: Peas, Giant pea pod, Flowers | into recipes: Vegetable stew; grows: Peas; food |
| Seed potato `plants:seed_potato` | 0 | mow: Potato, Giant potato, Herbs | grows: Potato |
| Potato `plants:potato` | 0 | mow: Potato, Giant potato | feeds_on: Sow, Hog, Piglet, Boar; into recipes: Baked potato, Shchi, Borscht; food |
| Baked potato `plants:baked_potato` | 1 | recipe: Baked potato | feeds_on: Sow, Hog, Piglet; food |
| Raspberry `plants:raspberry` | 0 | gather: Raspberry | into recipes: Dried berries, Berry pastila, Berry ice, Raspberry jam, Pink dye of raspberries; feeds_on: Black grouse, Marmot, Ptarmigan; food |
| Raspberry bush `plants:raspberry_bush` | 5 | dig out: Raspberry | plants: Raspberry |
| Reed seeds `plants:reeds_seeds` | 0 | mow: Reed | grows: Reed |
| Bush `plants:shrub_bush` | 5 | dig out: Bush | plants: Bush |
| Turnip seeds `plants:turnip_seeds` | 0 | mow: Turnip, Giant turnip, Tall grass | grows: Turnip |
| Turnip `plants:turnip` | 0 | root: Sow, Hog; mow: Turnip, Giant turnip | feeds_on: Hare, Leveret, Sow, Hog, Piglet; into recipes: Meat stew, Turnip in brine, Vegetable stew, Mushroom stew; food |
| Guelder rose berries `plants:viburnum` | 0 | gather: Guelder rose | into recipes: Dried berries, Berry pastila, Berry ice; food |
| Frosted guelder rose `plants:viburnum_frosted` | 0 | spoil: Guelder rose berries | into recipes: Dried berries, Berry pastila, Berry ice; food |
| Guelder rose bush `plants:viburnum_bush` | 5 | dig out: Guelder rose | plants: Guelder rose |
| Wasp nest `plants:wasp_nest` | 0 | gather: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Rubber tree, Mahogany, Cherry, Fan palm, Linden, Mangrove, Maple, Oak, Palm, Poplar, Red maple, Rowan, Willow, Pear tree, Plum tree | fuel |
| Water lily seeds `plants:water_lily_seeds` | 0 | mow: Water lily | grows: Water lily |
| Woad leaves `plants:woad_leaves` | 0 | mow: Woad | into recipes: Blue dye |
| Woad seeds `plants:woad_seeds` | 0 | mow: Woad | grows: Woad |
| Rock crystal `resources:crystal` | 0 | lay: Mole; dig: Rock crystal | into recipes: Rock crystal pendant, Gold circlet; block: Rock crystal |
| Amethyst `resources:amethyst` | 14 | dig: Amethyst | into recipes: Amethyst pendant, Violet pebbles; block: Amethyst |
| Emerald `resources:emerald` | 14 | dig: Emerald | into recipes: Emerald ring; block: Emerald |
| Topaz `resources:topaz` | 14 | dig: Topaz | into recipes: Topaz bracelet; block: Topaz |
| Ruby `resources:ruby` | 14 | dig: Ruby | into recipes: Ruby diadem; block: Ruby |
| Turquoise `resources:turquoise` | 14 | dig: Turquoise | into recipes: Turquoise beads, Teal pebbles; block: Turquoise |
| Fiber `resources:fiber` | 0 | dig: Grass; mow: Grass, Cactus, Cattail, Clover, Fern, Tall grass, Herbs, Sedge, Madder, Shy mimosa, Monstera, Reed, Nettle; lay: Pika; recipe: Fibre from weeds | feeds_on: Camel, Camel calf, Cow, Bull, Calf, Goat, Billy goat, Kid, Sheep, Ram, Lamb, Yak, Yak calf, Donkey, Donkey foal, Horse, Foal; into recipes: Cord, Bandage, Campfire, Woven hat, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Pit cover, Sling, Torch, Woven pouch, Wicker armchair, Folding screen, Arrows, Paper, Compost from grass, Compost from manure, Grass bedding, Tallow candle, Pumpkin scarecrow, Bone-tipped arrows, Wicker quiver, Scarecrow, Bouquet, Wreath of wild flowers, Flower wreath, Straw target, Straw dummy, Nest, Wicker coop, Plank coop, Smoker, Wax candle |
| Cord `materials:cord` | 1 | recipe: Cord | mends: Fishing rod, Sling, Insect net, Wooden bow, Stone hoe, Winter rod, Small fishing net, Fishing net, Big fishing net, Stone axe, Stone pickaxe, Stone scythe, Stone sickle, Stone sword; into recipes: Coral beads, Coral pendant, Haystack, Spruce wreath, Spruce garland, Big snare, Boundary post, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Weather vane, Woven pouch, Wicker armchair, Folding screen, Workbench, Trophy board, Insect net, Insect case, Wall flag, Team banner, Great banner, Big chest, Wooden bow, Hood, Linen shirt, Kilt, Linen trousers, Drying rack, Bird call, Down jacket, Smokehouse, Compost bin, Grass bedding, Fur sleeping bag, Canvas backpack, Packs, Cart, Saddle, Saddlebags, Bellows, Turquoise beads, Amethyst pendant, Glass jar, Rope with a grappling hook, Greenhouse, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Stone hoe, Ice pick, Winter rod, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Raft, Drip barrel, Small fishing net, Fishing net, Big fishing net, Kite, Leather bag, Leather sling, Fish spear, Long rope, Loom, Coarse cloth, Barrel, Hide on the wall, Brine tub, Door wreath, Wall shelf, Swimming vest, Obsidian knife, Obsidian sword, Stone axe, Bell, Drum, Gusli, Flute, Lyre, Bells, Flint knife, Stone pickaxe, Wooden pickaxe, Amber pendant, Rock crystal pendant, Wicker quiver, Hide quiver, Leather quiver, Rain barrel, Rain catcher, Rope arrow, Stone scythe, Wooden scythe, Wicker shield, Wooden shield, Stone sickle, Bone skates, Snowshoes, Flint spear, Spinning wheel, Wooden sword, Stone sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Tarred cloak, Hide tent, Canvas tent, Straw target, Straw dummy, Watering can, Waterskin, Plank coop, Pearl necklace, Log hive, Frame hive, Churn, Cheese press, Dye vat, Fermenting barrel, Crayfish trap, Well, Bucket, Wind chime, Wind chime of shells, Zip line post, Zip line trestle, Zip line gate, Zip line rope |
| Piece of coral `materials:coral` | 0 | mow: Coral | into recipes: Coral beads, Coral pendant, Coral on a stand |
| Coral beads `materials:coral_beads` | 3 | recipe: Coral beads | — |
| Coral pendant `materials:coral_pendant` | 3 | recipe: Coral pendant | — |
| Coral on a stand `materials:table_coral` | 5 | recipe: Coral on a stand | — |
| Moss `plants:moss` | 0 | mow: Moss | into recipes: Bandage, Poultice, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Healing balm |
| Bandage `plants:bandage` | 1 | recipe: Bandage | into recipes: Poultice; cures |
| Poultice `plants:poultice` | 2 | recipe: Poultice | cures |
| Moss spores `plants:moss_seeds` | 0 | mow: Moss | grows: Moss |
| Peat `resources:peat` | 0 | dig: Peat | block: Peat; fuel |
| Salt `resources:salt` | 0 | dig: Salt; by-product: Waterskin with water (boil sea water in a pot) | into recipes: Salted meat, Salted fish, Salted lard, Salted roe, Young cheese, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine; block: Salt |
| Snow `resources:snow` | 0 | dig: Snow | into recipes: Snowball, Snowman, Waterskin with water (melt snow in a pot); block: Snow |
| Snowball `resources:snowball` | 1 | recipe: Snowball | tool: snowball |
| Ice `resources:ice` | 2 | dig: Ice | into recipes: Ice lantern, Ice swan, Ice deer, Ice mammoth, Berry ice; block: Ice |
| Mammoth tusk `resources:mammoth_tusk` | 14 | dig: Ice, Mammoth tusks | into recipes: Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch |
| Soapstone `resources:soapstone` | 14 | dig: Soapstone lumps | into recipes: Green pebbles, Soapstone lamp, Soapstone stove |
| Golden root `resources:golden_root` | 14 | dig: Golden root | into recipes: Golden root tea |
| Cloudberry `resources:cloudberry` | 0 | mow: Cloudberry | into recipes: Dried berries, Berry pastila, Berry ice, Cloudberry jam; food |
| Cloudberry seeds `resources:cloudberry_seeds` | 0 | mow: Cloudberry | grows: Cloudberry |
| Land `resources:dirt` | 0 | dig: Grass, Land, Mycelium, Moss, Garden bed, Wet garden bed, Trodden path, Scorched ground, Old burn, Overgrowing burn | into recipes: Bait; block: Land |
| Sand `resources:sand` | 0 | dig: Sand, Black sand | mends: Whetstone; into recipes: Whetstone, Glass, Obsidian mirror, Raw crucible, Fish bowl, Aquarium, Large aquarium; block: Sand |
| Clay `resources:clay` | 0 | dig: Clay; pan | into recipes: Bloomery, Cellar bin, Smokehouse, Fireplace, Forge, Kiln, Brick, Dutch stove, Raw pot, Raw crucible, Raw oil lamp, Roof tiles; block: Clay |
| Ammonite `materials:ammonite` | 2 | dig: Stone | station |
| Fossil bone `materials:fossil_bone` | 2 | dig: Stone | station |
| Leaf imprint `materials:leaf_fossil` | 2 | dig: Stone | station |
| Lodestone `materials:lodestone` | 2 | dig: Stone | into recipes: Water compass |
| Geode `materials:geode` | 2 | dig: Stone | station |
| Amber `materials:amber` | 0 | wash: Sand; dig: Peat, Sand, Clay; bring: Raven; mow: Amber on the bed | into recipes: Amber pendant; station |
| Seashell `materials:seashell` | 0 | wash: Sand; dig: Sand; bring: Raven; mow: Seashell on the bed | into recipes: Shell beads, Wind chime of shells |
| Feather `materials:feather` | 0 | dig: Grass; bring: Raven; lay: Golden eagle; shed: Hen, Rooster; by-product: Raw meat (butcher a goose), Raw meat (butcher an ostrich) | into recipes: Fletched arrows, Feather ornament, Pillow |
| Chalk `materials:chalk` | 2 | dig: Stone | into recipes: Whitewashed stone, White pebbles, White dye |
| Ochre `materials:ochre` | 0 | dig: Sand, Clay | into recipes: Yellow pebbles, Ochre dye |
| Murex snail `materials:murex` | 0 | dig: Sand | into recipes: Purple dye |
| Stone `resources:stone` | 0 | dig: Scree, Stone, Deep rock, Reef; lay: Mole | mends: Ice pick; into recipes: Pebbles, Whetstone, Cut stone, Bloomery, Smokehouse, Fireplace, Forge, Ice pick, Tusk arch, Kiln, Small fishing net, Fishing net, Big fishing net, Brine tub, Grey pebbles, Potter's wheel, Cheese press, Slate, Well, Zip line post; block: Stone |
| Flint `resources:flint` | 0 | dig: Land, Sand, Scree; pan; lay: Mole; bring: Raven | mends: Stone hoe, Stone axe, Flint knife, Stone pickaxe, Stone scythe, Stone sickle, Flint spear, Stone sword; into recipes: Fishing rod, Arrows, Fletched arrows, Stone hoe, Winter rod, Stone axe, Flint knife, Stone pickaxe, Rope arrow, Stone scythe, Stone sickle, Flint spear, Stone sword |
| Meteoric iron `resources:meteoric_iron` | 14 | dig: Hot meteorite, Meteorite | mends: Sky iron knife; into recipes: Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky |
| Obsidian `resources:obsidian` | 14 | dig: Deep rock, Obsidian shards | mends: Obsidian knife, Obsidian sword; into recipes: Obsidian knife, Obsidian sword, Obsidian mirror; station |
| Basalt `resources:basalt` | 14 | dig: Basalt | into recipes: Cut basalt, Black pebbles; block: Basalt |
| Cut basalt `resources:cut_basalt` | 15 | recipe: Cut basalt; dig: Cut basalt | block: Cut basalt |
| Volcanic ash `resources:volcanic_ash` | 14 | dig: Ash | — |
| Sulphur `resources:sulfur` | 14 | dig: Sulphur crust | into recipes: Empty sulphur lantern, Sulphur torch, Sulphur lantern |
| Pumice `resources:pumice` | 14 | dig: Pumice lumps | — |
| Branch `resources:branch` | 0 | gather: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Rubber tree, Mahogany, Cherry, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Oak, Palm, Pine, Poplar, Red maple, Rowan, Spruce, Willow, Pear tree, Plum tree, Blueberry, Currant, Juniper, Raspberry, Bush, Guelder rose, Banana, Cocoa tree, Rose hip; open: Fallen lantern; melt: Snowman | mends: Wooden pickaxe, Wooden scythe, Wicker shield, Wooden sword; into recipes: Campfire, Feeder, Haystack, Wattle, Snowman, Spruce wreath, Spruce garland, Big snare, Boundary post, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Pit cover, Bird snare, Torch, Live trap, Wicker armchair, Folding screen, Workbench, Roast fish, Insect net, Arrows, Fletched arrows, Drying rack, Roast meat, Bird call, Bone glue, Sundew glue, Compost bin, Game board, Game table, Card table, Bone-tipped arrows, Floating lanterns, Bottle for a message, Stone hoe, Ice pick, Winter rod, Kite, Fish spear, Loom, Hide on the wall, Door wreath, Note board, Obsidian knife, Potter's wheel, Stone axe, Pipe, Flute, Flint knife, Stone pickaxe, Wooden pickaxe, Rain catcher, Stone scythe, Wooden scythe, Wicker shield, Wooden shovel, Stone sickle, Copper sickle, Iron sickle, Sign, Signpost, Sky lanterns, Round sky lanterns, Box sky lanterns, Snowshoes, Flint spear, Spinning wheel, Sulphur torch, Wooden sword, Stone sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Hand quern, Tar torch, Hide tent, Canvas tent, Wicker coop, Baked shellfish (clams), Baked shellfish (mussels), Frame hive, Smoker, Churn, Fermenting barrel, Crayfish trap; fuel |
| Log `resources:log` | 3 | fell: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Rubber tree, Cherry, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Oak, Palm, Pine, Poplar, Red maple, Rowan, Spruce, Willow, Pear tree, Plum tree; dig: Log | mends: Gold pan; into recipes: Waterer, Log wall, Boundary post, Carved pole, Weather vane, Team banner, Great banner, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Anvil, Gold pan, Charcoal, Tar, Raft, Planks, Water compass, Water compass (needle), Sap cup, Straw dummy, Log hive, Well, Zip line post, Zip line trestle, Zip line gate; block: Log; fuel |
| Feeder `animals:feeder` | 5 | recipe: Feeder | stores things: 4 slots |
| Waterer `animals:waterer` | 4 | recipe: Waterer | station |
| Haystack `animals:haystack` | 4 | recipe: Haystack | stores things: 8 slots |
| Log wall `materials:log_wall` | 4 | recipe: Log wall; dig: Log wall | block: Log wall |
| Wattle `materials:wattle` | 1 | recipe: Wattle; dig: Wattle | block: Wattle |
| Snowman `plants:snowman` | 5 | recipe: Snowman | station |
| Acacia pod `plants:acacia_pod` | 0 | gather: Acacia | grows: Oak sapling |
| Apple `plants:apple` | 0 | gather: Apple tree | feeds_on: Camel, Camel calf, Yak, Yak calf, Sow, Hog, Piglet, Donkey, Donkey foal, Horse, Foal, Boar, Deer, Gazelle, Ibex, Yak, Zebra, Moose, Ostrich; into recipes: Goose with apples, Apple pastila, Berry pastila, Apple jam, Apple juice; food |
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
| Cherries `plants:cherry` | 0 | gather: Cherry | into recipes: Dried berries, Berry pastila, Berry ice, Cherry jam; food |
| Cherry pit `plants:cherry_pit` | 0 | gather: Cherry; eat: Cherries | grows: Oak sapling |
| Fan palm fruit `plants:fan_palm_fruit` | 0 | gather: Fan palm | grows: Oak sapling |
| Fir cone `plants:fir_cone` | 0 | gather: Fir | grows: Spruce sapling; fuel |
| Larch cone `plants:larch_cone` | 0 | gather: Larch | grows: Spruce sapling; fuel |
| Linden nutlets `plants:linden_nut` | 0 | bring: Raven; gather: Linden | grows: Oak sapling |
| Mangrove propagule `plants:mangrove_propagule` | 0 | gather: Mangrove | grows: Oak sapling |
| Maple samara `plants:maple_samara` | 0 | gather: Maple | grows: Oak sapling |
| Acorn `plants:acorn` | 0 | root: Sow, Hog, Piglet; gather: Oak; mow: Oak sapling | feeds_on: Sow, Hog, Piglet, Boar; into recipes: Roasted acorns, Brown dye; grows: Oak sapling |
| Coconut `plants:coconut` | 0 | gather: Palm | into recipes: Sap cup from a coconut; food |
| Sprouted coconut `plants:sprouted_coconut` | 0 | gather: Palm | grows: Oak sapling |
| Pine cone `plants:pine_cone` | 0 | gather: Pine | grows: Spruce sapling; fuel |
| Poplar fluff `plants:poplar_fluff` | 0 | gather: Poplar | grows: Oak sapling |
| Red maple samara `plants:red_samara` | 0 | gather: Red maple | grows: Oak sapling |
| Roasted acorns `plants:roasted_acorns` | 8 | recipe: Roasted acorns | into recipes: Acorn flour; food; cures |
| Rowan `plants:rowan` | 0 | gather: Rowan | into recipes: Spruce wreath, Spruce garland, Dried berries, Berry pastila, Berry ice, Rowan jam; food |
| Frosted rowan `plants:rowan_frosted` | 0 | spoil: Rowan | into recipes: Spruce wreath, Spruce garland, Dried berries, Berry pastila, Berry ice, Rowan jam; food |
| Rowan seeds `plants:rowan_seeds` | 0 | gather: Rowan; eat: Rowan | grows: Oak sapling |
| Cone `plants:cone` | 0 | mow: Spruce sapling; gather: Spruce | into recipes: Spruce wreath, Spruce garland; grows: Spruce sapling; fuel |
| Willow catkin `plants:willow_catkin` | 0 | gather: Willow | grows: Oak sapling |
| Spruce wreath `plants:spruce_wreath` | 2 | recipe: Spruce wreath | station |
| Spruce garland `plants:spruce_garland` | 2 | recipe: Spruce garland | station |
| Big snare `tools:big_snare` | 2 | recipe: Big snare | stores things: 1 slots |
| Boundary post `tools:boundary_post` | 4 | recipe: Boundary post | station |
| Carved pole `tools:carved_pole` | 4 | recipe: Carved pole | station |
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
| Bait `tools:bait` | 0 | lay: Mole; recipe: Bait, Bait (from red roe), Bait (from a mussel) | into recipes: Fishing rod, Winter rod, Fish trap, Crayfish trap |
| Ladder `tools:ladder` | 2 | recipe: Ladder | station |
| Pit cover `tools:pit_cover` | 1 | recipe: Pit cover | stores things: 1 slots |
| Strange brew `tools:pot_odd` | 7 | cook | food |
| Solyanka `tools:pot_mixed` | 7 | cook | food |
| Pot roast `tools:pot_roast` | 7 | cook | food |
| Fisherman's soup `tools:pot_fish` | 7 | cook | food |
| Porridge `tools:pot_porridge` | 7 | cook | food |
| Compote `tools:pot_compote` | 7 | cook | food |
| Mushroom soup `tools:pot_mushroom` | 7 | cook | food |
| Milk soup `tools:pot_milk` | 7 | cook | food |
| Garden soup `tools:pot_vegetable` | 7 | cook | food |
| Egg soup `tools:pot_egg` | 7 | cook | food |
| Sling `tools:cord_sling` | 2 | recipe: Sling | tool: sling |
| Pebbles `tools:sling_stone` | 1 | recipe: Pebbles | into recipes: Sling, Leather sling |
| Bird snare `tools:snare` | 2 | recipe: Bird snare | stores things: 1 slots |
| Stairs `tools:stairs` | 0 | special source | station |
| Sunken rowing boat `tools:sunken_rowboat` | 0 | special source | station |
| Sunken fishing boat `tools:sunken_longboat` | 0 | special source | station |
| Ribs of an old boat `tools:sunken_ribs` | 0 | special source | station |
| Sunken chest `tools:sunken_chest` | 0 | special source | stores things: 8 slots |
| Torch `tools:torch` | 1 | recipe: Torch | light |
| Live trap `tools:trap` | 2 | recipe: Live trap | stores things: 2 slots |
| Caught hare `tools:live_rabbit` | 0 | trap: Hare | — |
| Weather vane `tools:weather_vane` | 5 | recipe: Weather vane | station |
| Whetstone `tools:whetstone` | 1 | recipe: Whetstone | — |
| Woven pouch `tools:wicker_bag` | 2 | recipe: Woven pouch | — |
| Wicker armchair `tools:wicker_chair` | 7 | recipe: Wicker armchair | station |
| Folding screen `tools:wicker_screen` | 7 | recipe: Folding screen | station |
| Workbench `tools:workbench` | 2 | recipe: Workbench | station of recipes: Trophy board, Insect frame, Insect case, Cut basalt, Cut stone, Setts, Whitewashed stone, Wall flag, Team banner, Great banner, Big chest, Bloomery, Wooden bow, Arrows, Fletched arrows, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Door, Door 2×2, Door 2×3, Gate 3×3, Drying rack, Down jacket, Smokehouse, Plank of driftwood, Compost bin, Game table, Card table, Blank book, Pumpkin scarecrow, Composite bow, Bone-tipped arrows, Figurine shelf, Fireplace, Forge, Packs, Cart, Saddle, Saddlebags, Anvil, Bellows, Glass jar, Gold pan of planks, Copper gold pan, Rope with a grappling hook, Greenhouse, Hatch, Hatch 2×2, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Copper hoe, Ice auger, Tusk arch, Copper ring, Kiln, Rowing boat, Drip barrel, Fire arrows, Kite, Lantern, Long rope, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Hide rug, Hide on the wall, Brine tub, Stone bench, Stone table, Stone bed, Dutch stove, Bookcase, Wide bookcase, Wall shelf, Small mosaic tile, Mosaic tile, Large mosaic tile, White pebbles, Grey pebbles, Black pebbles, Red pebbles, Yellow pebbles, Teal pebbles, Green pebbles, Violet pebbles, Note board, Wall note board, Obsidian knife, Obsidian sword, Obsidian mirror, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Potter's wheel, Fish bowl, Aquarium, Large aquarium, Stone axe, Planks, Deck boards, Copper axe, Bronze axe, Bell, Drum, Gusli, Kalimba, Lyre, Bells, Copper knife, Bronze knife, Red planks, Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet, Bronze mirror, Silver mirror, Glass mirror, Music box, Copper needle, Bronze needle, Stone pickaxe, Copper pickaxe, Bronze pickaxe, Leather quiver, Rain barrel, Rain catcher, Rope arrow, Rubber boots, Ball, Scarecrow, Stone scythe, Copper scythe, Bronze scythe, Bronze shears, Wooden shield, Copper shield, Bronze shield, Wooden shovel, Copper shovel, Bronze shovel, Copper sickle, Wall board, Soapstone stove, Bronze spear, Spinning wheel, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Felt boots, Stone statue, Sulphur lantern, Sundial, Stone sword, Copper sword, Bronze sword, Bread in a bowl, Framed flower, Hand quern, Tarred cloak, Straw target, Straw dummy, Watering can, Copper watering can, Plank coop, Frame hive, Churn, Cheese press, Dye vat, Slate, Black pebbles, Fermenting barrel, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line post, Zip line trestle, Zip line gate, Zip line rope; tools are mended here |
| Roach `animals:roach` | 2 | fish: Roach | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Crayfish trap; feeds_on: Wild cat, Dog, Puppy, Cat, Kitten, Raven; food |
| Pike `animals:pike` | 2 | fish: Pike | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Salmon `animals:salmon` | 2 | fish: Salmon; by-product: Red roe (cut up a salmon with roe) | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Sockeye in spawning dress `animals:spawning_sockeye` | 2 | fish: Sockeye in spawning dress | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Sockeye with roe `animals:roe_sockeye` | 2 | fish: Sockeye with roe | into recipes: Roast fish, Red roe (cut up a salmon with roe), Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Atlantic salmon in spawning dress `animals:spawning_atlantic` | 2 | fish: Atlantic salmon in spawning dress | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Atlantic salmon with roe `animals:roe_atlantic` | 2 | fish: Atlantic salmon with roe | into recipes: Roast fish, Red roe (cut up a salmon with roe), Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Pink salmon in spawning dress `animals:spawning_pink` | 2 | fish: Pink salmon in spawning dress | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Pink salmon with roe `animals:roe_pink` | 2 | fish: Pink salmon with roe | into recipes: Roast fish, Red roe (cut up a salmon with roe), Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Red roe `animals:salmon_roe` | 3 | recipe: Red roe (cut up a salmon with roe) | into recipes: Salted roe, Bait (from red roe); food |
| Cod `animals:cod` | 2 | fish: Cod | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Parrotfish `animals:parrotfish` | 2 | fish: Parrotfish | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Catfish `animals:catfish` | 2 | fish: Catfish | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Burbot `animals:burbot` | 2 | fish: Burbot | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Tench `animals:tench` | 2 | fish: Tench | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar; food |
| Perch `animals:perch` | 2 | fish: Perch | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Crayfish trap; feeds_on: Wild cat, Dog, Puppy, Cat, Kitten, Raven, Bear; food |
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
| Cut stone `materials:cut_stone` | 3 | recipe: Cut stone; dig: Cut stone | into recipes: Setts, Whitewashed stone, Stone bench, Stone table, Stone bed, Small mosaic tile, Mosaic tile, Large mosaic tile, Stone statue, Sundial, Hand quern; block: Cut stone |
| Setts `materials:paving` | 4 | recipe: Setts; dig: Paved road | block: Paved road |
| Whitewashed stone `materials:whitewash` | 4 | recipe: Whitewashed stone; dig: Whitewashed stone | block: Whitewashed stone |
| Wall flag `tools:banner_small` | 7 | recipe: Wall flag | station |
| Team banner `tools:banner` | 7 | recipe: Team banner | station |
| Great banner `tools:banner_large` | 7 | recipe: Great banner | station |
| Big chest `tools:big_chest` | 5 | recipe: Big chest | stores things: 40 slots |
| Bloomery `tools:bloomery` | 5 | recipe: Bloomery | station of recipes: Bloom, Steel ingot; stores things: 6 slots; burns: put out and lit with fuel |
| Wooden bow `tools:wooden_bow` | 5 | recipe: Wooden bow | into recipes: Composite bow; tool: bow |
| Arrow `tools:arrow` | 3 | recipe: Arrows, Fletched arrows, Bone-tipped arrows; empty: Fire arrow | into recipes: Wooden bow, Composite bow, Fire arrows, Rope arrow |
| Carved door “Sun” `tools:carved_door_sun` | 5 | recipe: Carved door “Sun” | station |
| Carved door 2×2 “Sun” `tools:carved_door_sun_2x2` | 5 | recipe: Carved door 2×2 “Sun” | station |
| Carved door “Branch” `tools:carved_door_vine` | 5 | recipe: Carved door “Branch” | station |
| Carved door 2×2 “Branch” `tools:carved_door_vine_2x2` | 5 | recipe: Carved door 2×2 “Branch” | station |
| Carved door “Lozenges” `tools:carved_door_rhomb` | 5 | recipe: Carved door “Lozenges” | station |
| Carved door 2×2 “Lozenges” `tools:carved_door_rhomb_2x2` | 5 | recipe: Carved door 2×2 “Lozenges” | station |
| Carved shutters “Sun” `tools:carved_shutters_sun` | 5 | recipe: Carved shutters “Sun” | — |
| Carved shutters “Branch” `tools:carved_shutters_vine` | 5 | recipe: Carved shutters “Branch” | — |
| Carved shutters “Lozenges” `tools:carved_shutters_rhomb` | 5 | recipe: Carved shutters “Lozenges” | — |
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
| Small carcass `animals:small_carcass` | 0 | hunt: Bear cub, Beaver, Beaver kit, Piglet, Camel calf, Wild cat, Calf, Crow, Fawn, Duck, Duckling, Golden eagle, Fennec, Fennec cub, Fox, Fox cub, Gazelle fawn, Kid, Black grouse, Hedgehog, Heron, Ibex kid, Lion cub, Marmot, Marmot pup, Monitor lizard, Owl, Pika, Ptarmigan, Hare, Leveret, Raven, Lamb, Snow leopard cub, Squirrel, Pond turtle, Wolf pup, Yak calf, Crane, Swan, Piglet, Donkey foal, Foal, Hen, Rooster, Ostrich chick; spoil: Carcass, Moose's body, Pig carcass, Ostrich's body | into recipes: Raw meat (butcher a small carcass) |
| Carcass `animals:carcass` | 0 | hunt: Bear, Boar, Camel, Cow, Bull, Crocodile, Deer, Gazelle, Goat, Billy goat, Ibex, Lion, Sheep, Ram, Snow leopard, Wolf, Yak, Zebra, Zebra foal, Moose calf, Donkey, Horse | into recipes: Raw meat (butcher a carcass) |
| Raw meat `animals:raw_meat` | 1 | recipe: Raw meat (butcher a small carcass), Raw meat (butcher a carcass), Raw meat (butcher a goose), Raw meat (butcher a moose), Raw meat (butcher a pig), Raw meat (butcher an ostrich) | into recipes: Crayfish trap, Roast meat, Jerky, Salted meat, Smoked meat, Roast with truffle, Meat stew, Meat stew, Meat in vinegar; feeds_on: Wild cat, Dog, Puppy, Cat, Kitten, Raven, Bear, Lion, Snow leopard, Wolf; food |
| Roast meat `animals:roasted_meat` | 2 | recipe: Roast meat | feeds_on: Wild cat, Dog, Puppy, Cat, Kitten; food; cures |
| Hide `animals:hide` | 1 | by-product: Raw meat (butcher a small carcass), Raw meat (butcher a carcass), Raw meat (butcher a moose), Raw meat (butcher a pig), Raw meat (butcher an ostrich) | into recipes: Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Hide rug, Hide on the wall, Drum, Hide quiver, Bone skates, Iron skates, Snowshoes, Hide tent |
| Bone `animals:bone` | 1 | by-product: Raw meat (butcher a small carcass), Raw meat (butcher a carcass), Raw meat (butcher a goose), Raw meat (butcher a moose), Raw meat (butcher a pig), Raw meat (butcher an ostrich) | mends: Fish spear; into recipes: Bone glue, Composite bow, Bone-tipped arrows, Bone amulet, Fish spear, Bone needle, Bone skates |
| Fat `animals:fat` | 3 | by-product: Raw meat (butcher a carcass), Raw meat (butcher a moose), Raw meat (butcher a pig), Raw meat (butcher an ostrich) | into recipes: Roast with truffle, Fried eggs, Fried eggs (an ostrich's egg), Empty soapstone lamp, Leather, Nettle salve, Tallow candle, Soapstone lamp, Ambergris perfume |
| Jerky `animals:jerky` | 4 | recipe: Jerky | food; cures |
| Tooth `animals:tooth` | 3 | by-product: Raw meat (butcher a carcass) | into recipes: Tooth necklace |
| Bird call `animals:bird_call` | 3 | recipe: Bird call | — |
| Goose down `animals:goose_down` | 0 | shed: Goose; by-product: Raw meat (butcher a goose), Goose with apples | into recipes: Down jacket |
| Goose carcass `animals:goose_carcass` | 0 | hunt: Goose | into recipes: Raw meat (butcher a goose), Goose with apples |
| Goose with apples `animals:goose_with_apples` | 1 | recipe: Goose with apples | food; cures |
| Down jacket `animals:down_jacket` | 7 | recipe: Down jacket | — |
| Moose's bed `animals:moose_lay` | 0 | special source | station |
| Moose's body `animals:moose_carcass` | 0 | hunt: Moose | into recipes: Raw meat (butcher a moose) |
| Salted meat `animals:salted_meat` | 2 | recipe: Salted meat, Meat in vinegar | food; cures |
| Salted fish `animals:salted_fish` | 3 | recipe: Salted fish, Fish in vinegar | food; cures |
| Smokehouse `animals:smokehouse` | 5 | recipe: Smokehouse | station of recipes: Smoked meat, Smoked fish, Smoked lard; stores things: 6 slots; burns: put out and lit with fuel |
| Smoked meat `animals:smoked_meat` | 6 | recipe: Smoked meat | food; cures |
| Smoked fish `animals:smoked_fish` | 6 | recipe: Smoked fish | food; cures |
| Piglet in your arms `animals:live_pigling` | 0 | trap: Piglet | — |
| Pig carcass `animals:pig_carcass` | 0 | hunt: Sow, Hog | into recipes: Raw meat (butcher a pig) |
| Lard `animals:lard` | 3 | by-product: Raw meat (butcher a pig) | into recipes: Roast with truffle, Fried eggs, Fried eggs (an ostrich's egg), Salted lard, Smoked lard; food |
| Salted lard `animals:salted_lard` | 4 | recipe: Salted lard | food; cures |
| Smoked lard `animals:smoked_lard` | 6 | recipe: Smoked lard | food; cures |
| Truffle `animals:truffle` | 0 | root: Sow, Hog | into recipes: Roast with truffle; food |
| Roast with truffle `animals:truffle_roast` | 8 | recipe: Roast with truffle | food; cures |
| Bone glue `materials:bone_glue` | 8 | recipe: Bone glue, Sundew glue | mends: Composite bow; into recipes: Composite bow |
| Leather `materials:leather` | 4 | recipe: Leather | mends: Leather sling; into recipes: Blank book, Canvas backpack, Composite bow, Packs, Cart, Saddle, Saddlebags, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Leather quiver, Rain catcher, Waterskin |
| Paper `materials:paper` | 4 | recipe: Paper | into recipes: Pack of cards, Blank book, Treasure chest, Blank notes, Sky lanterns, Round sky lanterns, Box sky lanterns |
| Dried berries `plants:dried_berries` | 4 | recipe: Dried berries | food |
| Dried mushrooms `plants:dried_mushrooms` | 4 | recipe: Dried mushrooms | food |
| Pastila `plants:pastila` | 4 | recipe: Apple pastila, Berry pastila | food; cures |
| Nettle leaves `plants:nettle_leaves` | 0 | mow: Nettle | into recipes: Nettle salve, Green dye |
| Nettle seeds `plants:nettle_seeds` | 0 | mow: Nettle | grows: Nettle |
| Nettle salve `plants:nettle_salve` | 8 | recipe: Nettle salve | into recipes: Healing balm; cures |
| Pear `plants:pear` | 0 | gather: Pear tree | feeds_on: Sow, Hog, Piglet; into recipes: Dried pears, Pear jam; food |
| Pear seeds `plants:pear_seeds` | 0 | gather: Pear tree; eat: Pear | grows: Oak sapling |
| Dried pears `plants:dried_pears` | 4 | recipe: Dried pears | food |
| Plums `plants:plum` | 0 | gather: Plum tree | feeds_on: Sow, Hog, Piglet; into recipes: Prunes, Plum jam; food |
| Plum pit `plants:plum_pit` | 0 | gather: Plum tree; eat: Plums | grows: Oak sapling |
| Prunes `plants:prunes` | 4 | recipe: Prunes | food; cures |
| Puffball `plants:puffball` | 0 | mow: Giant puffball | feeds_on: Sow, Hog, Piglet; into recipes: Puffball powder; food |
| Puffball spores `plants:puffball_seeds` | 0 | mow: Giant puffball | grows: Giant puffball |
| Puffball powder `plants:puffball_powder` | 4 | recipe: Puffball powder | cures |
| Sundew leaves `plants:sundew` | 0 | mow: Sundew | into recipes: Sundew glue |
| Sundew seeds `plants:sundew_seeds` | 0 | mow: Sundew | grows: Sundew |
| Driftwood `resources:driftwood` | 0 | wash: Sand | into recipes: Plank of driftwood, Wind chime of shells; fuel |
| Seaweed `resources:seaweed` | 0 | wash: Sand; mow: Seaweed | into recipes: Dried seaweed, Compost from seaweed; food |
| Dried seaweed `resources:dried_seaweed` | 4 | recipe: Dried seaweed | food |
| Compost bin `plants:compost_bin` | 5 | recipe: Compost bin | station of recipes: Compost from rot, Compost from seaweed, Compost from grass, Compost from manure, Compost from weeds; stores things: 6 slots |
| Compost `plants:compost` | 6 | recipe: Compost from rot, Compost from seaweed, Compost from grass, Compost from manure, Compost from weeds | — |
| Manure `animals:manure` | 0 | leave: Camel, Camel calf, Cow, Bull, Calf, Goat, Billy goat, Kid, Sheep, Ram, Lamb, Yak, Yak calf, Sow, Hog, Piglet, Donkey, Donkey foal, Horse, Foal, Hen, Rooster | into recipes: Compost from manure |
| Weeds `plants:weeds` | 0 | mow: Weeds | into recipes: Compost from weeds, Fibre from weeds |
| Grass bedding `tools:grass_mat` | 2 | recipe: Grass bedding | station |
| Fur sleeping bag `tools:fur_bedroll` | 4 | recipe: Fur sleeping bag | station |
| Game table `tools:game_table` | 5 | recipe: Game table | station |
| Game board `tools:game_board` | 5 | recipe: Game board | — |
| Card table `tools:card_table` | 7 | recipe: Card table | station |
| Pack of cards `tools:card_deck` | 5 | recipe: Pack of cards | — |
| Blank book `tools:blank_book` | 7 | recipe: Blank book | — |
| Book `tools:book` | 7 | write: Blank book | — |
| Treasure chest `tools:cache_box` | 5 | recipe: Treasure chest | stores things: 6 slots |
| Treasure map `tools:cache_map` | 5 | bury: Treasure chest | — |
| Tallow candle `tools:tallow_candle` | 4 | recipe: Tallow candle | into recipes: Empty pumpkin lantern, Empty ice lantern, Pumpkin lantern, Floating lanterns, Ice lantern, Pallasite lamp, Sky lanterns, Round sky lanterns, Box sky lanterns, Candlestick; light |
| Pumpkin seeds `plants:pumpkin_seeds` | 0 | bring: Raven; mow: Pumpkin, Wild pumpkin, Giant pumpkin | grows: Pumpkin |
| Pumpkin `plants:pumpkin` | 0 | mow: Pumpkin, Giant pumpkin | feeds_on: Sow, Hog, Piglet; into recipes: Baked pumpkin, Pumpkin lantern, Pumpkin scarecrow; food |
| Baked pumpkin `plants:baked_pumpkin` | 1 | recipe: Baked pumpkin | feeds_on: Sow, Hog, Piglet; food; cures |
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
| Glass `materials:glass` | 6 | recipe: Glass | into recipes: Glass bottle, Glass jar, Greenhouse, Lantern, Pallasite lamp, Fish bowl, Aquarium, Large aquarium, Grandfather clock, Glass mirror, Compass, Sulphur lantern, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 |
| Iron ore `materials:iron_ore` | 10 | dig: Iron ore | into recipes: Bloom |
| Bloom `materials:iron_bloom` | 11 | recipe: Bloom | into recipes: Iron ingot |
| Iron ingot `materials:iron_bar` | 12 | recipe: Iron ingot | mends: Iron hoe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron spear, Iron sword; into recipes: Cart, Saddle, Steel ingot, Anvil, Iron hoe, Long rope, Iron chair, Iron bed, Safe, Dutch stove, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can |
| Rustwort `materials:rustwort` | 0 | mow: Rustwort | into recipes: Rust dye |
| Rustwort seeds `materials:rustwort_seeds` | 0 | mow: Rustwort | grows: Rustwort |
| Packs `animals:packs` | 7 | recipe: Packs | — |
| Cart `animals:cart` | 13 | recipe: Cart | — |
| Saddle `animals:saddle` | 13 | recipe: Saddle | — |
| Saddlebags `animals:saddlebags` | 7 | recipe: Saddlebags | — |
| Steel ingot `materials:steel_bar` | 13 | recipe: Steel ingot | mends: Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword; into recipes: Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword |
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
| Anvil `tools:anvil` | 13 | recipe: Anvil | station of recipes: Gold block, Platinum block, Silver block, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Iron hoe, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Iron chair, Iron bed, Safe, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Compass, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shears, Steel shears, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Iron watering can, Pearl ring |
| Gold ore `materials:gold_ore` | 10 | dig: Gold ore | into recipes: Gold ingot |
| Gold ingot `materials:gold_bar` | 6 | recipe: Gold bar from grains, Gold ingot | into recipes: Gold block, Topaz bracelet, Emerald ring, Ruby diadem, Gold ring, Gold circlet, Gold goblet |
| Gold block `materials:gold_block` | 14 | recipe: Gold block; dig: Gold block | block: Gold block |
| Goldbloom `materials:goldbloom` | 0 | mow: Goldbloom | into recipes: Gold dye |
| Goldbloom seeds `materials:goldbloom_seeds` | 0 | mow: Goldbloom | grows: Goldbloom |
| Platinum ore `materials:platinum_ore` | 10 | dig: Platinum ore | into recipes: Platinum ingot |
| Platinum ingot `materials:platinum_bar` | 11 | recipe: Platinum ingot | into recipes: Platinum block |
| Platinum block `materials:platinum_block` | 14 | recipe: Platinum block; dig: Platinum block | block: Platinum block |
| Silver ore `materials:silver_ore` | 10 | dig: Silver ore | into recipes: Silver ingot |
| Silver ingot `materials:silver_bar` | 11 | recipe: Silver ingot | into recipes: Silver block, Amethyst pendant, Silver mirror, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring |
| Silver block `materials:silver_block` | 14 | recipe: Silver block; dig: Silver block | block: Silver block |
| Silverweed `materials:silverweed` | 0 | mow: Silverweed | into recipes: Silver dye |
| Silverweed seeds `materials:silverweed_seeds` | 0 | mow: Silverweed | grows: Silverweed |
| Bellows `tools:bellows` | 5 | recipe: Bellows | station |
| Turquoise beads `tools:turquoise_beads` | 15 | recipe: Turquoise beads | — |
| Amethyst pendant `tools:amethyst_pendant` | 15 | recipe: Amethyst pendant | — |
| Topaz bracelet `tools:topaz_bracelet` | 15 | recipe: Topaz bracelet | — |
| Emerald ring `tools:emerald_ring` | 15 | recipe: Emerald ring | — |
| Ruby diadem `tools:ruby_diadem` | 15 | recipe: Ruby diadem | — |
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
| Tar `materials:tar` | 8 | recipe: Tar | into recipes: Rowing boat, Drip barrel, Fire arrows, Big fishing net, Lantern, Canoe, Tar torch, Tarred cloak; fuel |
| Raft `tools:raft` | 4 | recipe: Raft | — |
| Rowing boat `tools:boat` | 9 | recipe: Rowing boat | — |
| Drip barrel `tools:drip_barrel` | 9 | recipe: Drip barrel | station |
| Fire arrow `tools:fire_arrow` | 9 | recipe: Fire arrows | — |
| Small fishing net `tools:small_fishing_net` | 2 | recipe: Small fishing net | tool: fishing net |
| Fishing net `tools:fishing_net` | 7 | recipe: Fishing net | tool: fishing net |
| Big fishing net `tools:big_fishing_net` | 9 | recipe: Big fishing net | tool: fishing net |
| Kite `tools:kite` | 7 | recipe: Kite | — |
| Lantern `tools:lantern` | 9 | recipe: Lantern; fill: Empty lantern | light |
| Empty lantern `tools:lantern_empty` | 9 | spoil: Lantern | — |
| Leather bag `tools:leather_bag` | 5 | recipe: Leather bag | — |
| Leather sling `tools:leather_sling` | 5 | recipe: Leather sling | tool: sling |
| Fish spear `tools:bone_leister` | 2 | recipe: Fish spear | tool: fish spear |
| Long rope `tools:long_rope` | 13 | recipe: Long rope | — |
| Loom `tools:loom` | 5 | recipe: Loom | station of recipes: Coarse cloth, Rug, Cloth from yarn, Linen cloth, Little rug, Wide rug, Large rug, Runner rug |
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
| Sky iron knife `tools:sky_knife` | 15 | recipe: Sky iron knife | tool: knife |
| Pallasite lamp `tools:pallasite_lamp` | 15 | recipe: Pallasite lamp | light |
| Singing bowl `tools:singing_bowl` | 15 | recipe: Singing bowl | — |
| Piece of the sky `tools:sky_shard` | 15 | recipe: Piece of the sky | — |
| Small mosaic tile `tools:mosaic_small` | 4 | recipe: Small mosaic tile | station |
| Mosaic tile `tools:mosaic` | 4 | recipe: Mosaic tile | station |
| Large mosaic tile `tools:mosaic_large` | 4 | recipe: Large mosaic tile | station |
| White pebbles `tools:white_pebbles` | 3 | recipe: White pebbles | — |
| Grey pebbles `tools:grey_pebbles` | 3 | recipe: Grey pebbles | — |
| Black pebbles `tools:black_pebbles` | 4 | recipe: Black pebbles, Black pebbles | — |
| Red pebbles `tools:red_pebbles` | 5 | recipe: Red pebbles | — |
| Yellow pebbles `tools:yellow_pebbles` | 3 | recipe: Yellow pebbles | — |
| Teal pebbles `tools:teal_pebbles` | 15 | recipe: Teal pebbles | — |
| Green pebbles `tools:green_pebbles` | 15 | recipe: Green pebbles | — |
| Violet pebbles `tools:violet_pebbles` | 15 | recipe: Violet pebbles | — |
| Blank note `tools:blank_note` | 5 | recipe: Blank notes | — |
| Note `tools:note` | 5 | write: Blank note | station |
| Note board `tools:note_board` | 5 | recipe: Note board | station |
| Wall note board `tools:wall_note_board` | 5 | recipe: Wall note board | station |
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
| Broad canvas `tools:canvas_broad` | 7 | recipe: Broad canvas | station |
| Full-length canvas `tools:canvas_upright` | 7 | recipe: Full-length canvas | station |
| Huge canvas `tools:canvas_huge` | 7 | recipe: Huge canvas | station |
| Potter's wheel `tools:potters_wheel` | 5 | recipe: Potter's wheel | station of recipes: Raw pot, Raw crucible, Raw oil lamp |
| Raw pot `tools:raw_pot` | 6 | recipe: Raw pot | into recipes: Clay pot, Jug, Mugs |
| Clay pot `tools:pot` | 7 | recipe: Clay pot; empty: Wilted flowers | into recipes: Vase with a bouquet, Vase of flowers, Smoker; tool: clay pot |
| Raw crucible `materials:raw_crucible` | 6 | recipe: Raw crucible | into recipes: Crucible |
| Crucible `materials:crucible` | 7 | recipe: Crucible | tool: crucible |
| Bronze ingot `materials:bronze_bar` | 9 | recipe: Bronze ingot | mends: Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword; into recipes: Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Grandfather clock, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword |
| Aquarium `tools:aquarium` | 7 | recipe: Aquarium | station |
| Fish bowl `tools:fish_bowl` | 7 | recipe: Fish bowl | station |
| Large aquarium `tools:large_aquarium` | 10 | recipe: Large aquarium | station |
| Stone axe `tools:stone_axe` | 3 | recipe: Stone axe | tool: axe |
| Copper axe `tools:copper_axe` | 7 | recipe: Copper axe | tool: axe |
| Bronze axe `tools:bronze_axe` | 10 | recipe: Bronze axe | tool: axe |
| Iron axe `tools:iron_axe` | 14 | recipe: Iron axe | tool: axe |
| Steel axe `tools:steel_axe` | 14 | recipe: Steel axe | tool: axe |
| Bell `tools:bell` | 10 | recipe: Bell | station |
| Pipe `tools:pipe` | 3 | recipe: Pipe | — |
| Drum `tools:drum` | 5 | recipe: Drum | — |
| Gusli `tools:gusli` | 5 | recipe: Gusli | — |
| Flute `tools:flute` | 3 | recipe: Flute | — |
| Kalimba `tools:kalimba` | 7 | recipe: Kalimba | — |
| Lyre `tools:lyre` | 5 | recipe: Lyre | — |
| Bells `tools:bells` | 10 | recipe: Bells | — |
| Flint knife `tools:flint_knife` | 2 | recipe: Flint knife | tool: knife |
| Copper knife `tools:copper_knife` | 7 | recipe: Copper knife | tool: knife |
| Bronze knife `tools:bronze_knife` | 10 | recipe: Bronze knife | tool: knife |
| Iron knife `tools:iron_knife` | 14 | recipe: Iron knife | tool: knife |
| Steel knife `tools:steel_knife` | 14 | recipe: Steel knife | tool: knife |
| Red planks `tools:mahogany_planks` | 15 | recipe: Red planks | into recipes: Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Rocking chair `tools:rocking_chair` | 16 | recipe: Rocking chair | station |
| Canopy bed `tools:canopy_bed` | 16 | recipe: Canopy bed | station |
| Grandfather clock `tools:tall_clock` | 16 | recipe: Grandfather clock | station |
| Canoe `tools:canoe` | 16 | recipe: Canoe | — |
| Herringbone parquet `materials:parquet` | 16 | recipe: Herringbone parquet; dig: Herringbone parquet | block: Herringbone parquet |
| Stepped parquet `materials:parquet_steps` | 16 | recipe: Stepped parquet; dig: Stepped parquet | block: Stepped parquet |
| Slanting parquet `materials:parquet_rows` | 16 | recipe: Slanting parquet; dig: Slanting parquet | block: Slanting parquet |
| Bronze mirror `tools:mirror_bronze` | 10 | recipe: Bronze mirror | station |
| Silver mirror `tools:mirror_silver` | 12 | recipe: Silver mirror | station |
| Glass mirror `tools:mirror_glass` | 7 | recipe: Glass mirror | station |
| Music box `tools:music_box` | 10 | recipe: Music box | — |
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
| Wicker quiver `tools:wicker_quiver` | 2 | recipe: Wicker quiver | — |
| Hide quiver `tools:hide_quiver` | 4 | recipe: Hide quiver | — |
| Leather quiver `tools:leather_quiver` | 10 | recipe: Leather quiver | — |
| Rain barrel `tools:rain_barrel` | 5 | recipe: Rain barrel | station |
| Rain catcher `tools:rain_catcher` | 5 | recipe: Rain catcher | station |
| Rope arrow `tools:rope_arrow` | 4 | recipe: Rope arrow; empty: Rope arrow | — |
| Rope arrow `tools:rope_arrow_stuck` | 4 | empty: Rope arrow | station |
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
| Bronze shears `tools:bronze_shears` | 10 | recipe: Bronze shears | tool: shears |
| Iron shears `tools:iron_shears` | 14 | recipe: Iron shears | tool: shears |
| Steel shears `tools:steel_shears` | 14 | recipe: Steel shears | tool: shears |
| Wicker shield `tools:wicker_shield` | 2 | recipe: Wicker shield | tool: shield |
| Wooden shield `tools:wooden_shield` | 5 | recipe: Wooden shield | tool: shield |
| Copper shield `tools:copper_shield` | 7 | recipe: Copper shield | tool: shield |
| Bronze shield `tools:bronze_shield` | 10 | recipe: Bronze shield | tool: shield |
| Iron shield `tools:iron_shield` | 14 | recipe: Iron shield | tool: shield |
| Steel shield `tools:steel_shield` | 14 | recipe: Steel shield | tool: shield |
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
| Sky lantern `tools:sky_lantern` | 5 | recipe: Sky lanterns | stores things: 1 slots |
| Round sky lantern `tools:sky_lantern_round` | 5 | recipe: Round sky lanterns | stores things: 1 slots |
| Box sky lantern `tools:sky_lantern_box` | 5 | recipe: Box sky lanterns | stores things: 1 slots |
| Fallen lantern `tools:sky_lantern_fallen` | 5 | fly: Sky lantern, Round sky lantern, Box sky lantern | — |
| Snowshoes `tools:snowshoes` | 2 | recipe: Snowshoes | — |
| Soapstone stove `tools:soapstone_stove` | 15 | recipe: Soapstone stove | station; burns: put out and lit with fuel |
| Soapstone lamp `tools:soapstone_lamp` | 15 | recipe: Soapstone lamp; fill: Empty soapstone lamp | light |
| Empty soapstone lamp `tools:soapstone_lamp_empty` | 15 | spoil: Soapstone lamp | — |
| Flint spear `tools:flint_spear` | 2 | recipe: Flint spear | tool: spear |
| Bronze spear `tools:bronze_spear` | 10 | recipe: Bronze spear | tool: spear |
| Iron spear `tools:iron_spear` | 14 | recipe: Iron spear | tool: spear |
| Spinning wheel `tools:spinning_wheel` | 5 | recipe: Spinning wheel | station of recipes: Wool yarn on the spinning wheel, Linen thread on the spinning wheel |
| Hare fluff `animals:rabbit_fluff` | 0 | shear: Hare | into recipes: Wool yarn, Wool yarn on the spinning wheel |
| Sheep's wool `animals:sheep_wool` | 0 | shear: Sheep, Ram, Yak | into recipes: Wool yarn, Wool yarn on the spinning wheel, Felt boots |
| Goat down `animals:goat_down` | 0 | shear: Billy goat | into recipes: Wool yarn, Wool yarn on the spinning wheel, Down shawl |
| Wool yarn `animals:wool_yarn` | 1 | recipe: Wool yarn, Wool yarn on the spinning wheel | into recipes: Cloth from yarn, Poncho, Wool sweater, Knitted hat, Wool scarf |
| Poncho `animals:poncho` | 4 | recipe: Poncho | — |
| Wool sweater `animals:wool_sweater` | 4 | recipe: Wool sweater | — |
| Knitted hat `animals:wool_hat` | 4 | recipe: Knitted hat | — |
| Wool scarf `animals:wool_scarf` | 4 | recipe: Wool scarf | — |
| Down shawl `animals:down_shawl` | 4 | recipe: Down shawl | — |
| Felt boots `animals:felt_boots` | 3 | recipe: Felt boots | — |
| Flax seeds `plants:flax_seeds` | 0 | mow: Flax, Steppe flax, Flax | grows: Flax |
| Flax stems `plants:flax_stalks` | 0 | mow: Flax, Flax | into recipes: Linen thread, Linen thread on the spinning wheel |
| Linen thread `plants:linen_thread` | 1 | recipe: Linen thread, Linen thread on the spinning wheel, Thread (of silk) | into recipes: Linen cloth |
| Spider's web `animals:spider_web` | 0 | special source | station |
| Spider's silk `animals:spider_silk` | 0 | gather: Spider's web | into recipes: Thread (of silk) |
| Stone statue `tools:stone_statue` | 4 | recipe: Stone statue; empty: Stone statue | station |
| Stone statue `tools:stone_statue_medium` | 4 | empty: Stone statue | station |
| Stone statue `tools:stone_statue_large` | 4 | empty: Stone statue | station |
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
| Wild flowers `plants:wild_flowers` | 0 | mow: Red tulip, Yellow tulip, White tulip, Pink tulip, Poppy, Steppe flax, Daisy, Steppe sage, Adonis, Flowers, Yellow flowers, White flowers, Red flowers, Pink flowers, Orange flowers, Violet flowers, Blue flowers | into recipes: Bouquet, Wreath of wild flowers, Hanging basket of wild flowers, Ambergris perfume |
| Bouquet `plants:bouquet` | 1 | recipe: Bouquet | into recipes: Vase with a bouquet |
| Wreath of wild flowers `plants:wild_wreath` | 1 | recipe: Wreath of wild flowers | — |
| Seed `plants:grain` | 0 | mow: Ears, Wheat | feeds_on: Camel, Camel calf, Cow, Bull, Calf, Goat, Billy goat, Kid, Raven, Sheep, Ram, Lamb, Yak, Yak calf, Sow, Hog, Piglet, Donkey, Donkey foal, Horse, Foal, Hen, Rooster, Chick, Deer, Duck, Gazelle, Ibex, Yak, Zebra, Ostrich; into recipes: Flour, Flour on the quern, Milk porridge, Beer wort; grows: Wheat |
| Flour `plants:flour` | 1 | recipe: Flour, Flour on the quern, Acorn flour | into recipes: Flatbread, Poppy-seed roll, Honey gingerbread, Pancakes, Syrniki |
| Flatbread `plants:flatbread` | 4 | recipe: Flatbread | feeds_on: Sow, Hog, Piglet, Duck; into recipes: Bread in a bowl, Flatbread with roe, Cheese flatbread, Kvass wort; food; cures |
| Salted roe `animals:salted_roe` | 4 | recipe: Salted roe | into recipes: Flatbread with roe; food; cures |
| Flatbread with roe `animals:roe_flatbread` | 5 | recipe: Flatbread with roe | food; cures |
| Evening primrose flowers `plants:evening_primrose` | 0 | mow: Evening primrose | into recipes: Primrose tea, Flower wreath, Framed flower, Vase of flowers, Yellow dye |
| Primrose tea `plants:primrose_tea` | 8 | recipe: Primrose tea | — |
| Flower wreath `plants:flower_wreath` | 1 | recipe: Flower wreath | — |
| Framed flower `plants:flower_frame` | 5 | recipe: Framed flower | station |
| Evening primrose seeds `plants:evening_primrose_seeds` | 0 | mow: Evening primrose | grows: Evening primrose |
| Hanging basket of wild flowers `plants:hanging_basket` | 2 | recipe: Hanging basket of wild flowers | — |
| Hanging basket of yellow flowers `plants:hanging_basket_yellow` | 2 | recipe: Hanging basket of yellow flowers | — |
| Hanging basket of white flowers `plants:hanging_basket_white` | 2 | recipe: Hanging basket of white flowers | — |
| Hanging basket of red flowers `plants:hanging_basket_red` | 2 | recipe: Hanging basket of red flowers | — |
| Hanging basket of pink flowers `plants:hanging_basket_pink` | 2 | recipe: Hanging basket of pink flowers | — |
| Hanging basket of orange flowers `plants:hanging_basket_orange` | 2 | recipe: Hanging basket of orange flowers | — |
| Hanging basket of violet flowers `plants:hanging_basket_violet` | 2 | recipe: Hanging basket of violet flowers | — |
| Hanging basket of blue flowers `plants:hanging_basket_blue` | 2 | recipe: Hanging basket of blue flowers | — |
| Poppy-seed roll `plants:poppy_bun` | 4 | recipe: Poppy-seed roll | food; cures |
| Hand quern `plants:quern` | 5 | recipe: Hand quern | station of recipes: Flour on the quern, Acorn flour, Sunflower oil |
| Sunflower seeds `plants:sunflower_seeds` | 0 | bring: Raven; mow: Sunflower, Wild sunflower, Giant sunflower | feeds_on: Hen, Rooster, Chick; into recipes: Roasted seeds, Sunflower oil; grows: Sunflower; food |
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
| Waterskin with water `tools:waterskin_full` | 5 | fill: Waterskin; recipe: Waterskin with water (boil sea water), Waterskin with water (boil sea water in a pot), Waterskin with water (melt snow in a pot) | into recipes: Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Boiled egg, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Kvass wort, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Golden root tea, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup |
| Waterskin with sea water `tools:waterskin_sea` | 5 | fill: Waterskin | into recipes: Waterskin with water (boil sea water), Waterskin with water (boil sea water in a pot) |
| Egg `animals:egg` | 0 | lay: Hen | into recipes: Boiled egg, Fried eggs, Mushroom omelette, Pancakes, Syrniki; food |
| Boiled egg `animals:boiled_egg` | 8 | recipe: Boiled egg | food; cures |
| Fried eggs `animals:fried_eggs` | 8 | recipe: Fried eggs, Fried eggs (an ostrich's egg) | food; cures |
| Mushroom omelette `animals:omelette` | 8 | recipe: Mushroom omelette, Omelette (an ostrich's egg) | food; cures |
| Live hen `animals:live_hen` | 0 | trap: Hen | — |
| Live rooster `animals:live_rooster` | 0 | trap: Rooster | — |
| Live chick `animals:live_chick` | 0 | trap: Chick | — |
| Nest `animals:nest` | 5 | recipe: Nest | stores things: 1 slots |
| Wicker coop `animals:coop_hut` | 1 | recipe: Wicker coop | stores things: 2 slots |
| Plank coop `animals:coop_house` | 5 | recipe: Plank coop | stores things: 4 slots |
| Ostrich's nest `animals:ostrich_nest` | 0 | special source | stores things: 1 slots |
| Ostrich's egg `animals:ostrich_egg` | 0 | lay: Ostrich | into recipes: Fried eggs (an ostrich's egg), Omelette (an ostrich's egg); food |
| Ostrich's body `animals:ostrich_carcass` | 0 | hunt: Ostrich | into recipes: Raw meat (butcher an ostrich) |
| Clam `animals:clam` | 0 | dig: Sand; mow: Sea clams | into recipes: Baked shellfish (clams), Shellfish chowder (clams); food |
| Pearl mussel `animals:mussel` | 0 | dig: Sand; mow: Freshwater mussels | into recipes: Baked shellfish (mussels), Shellfish chowder (mussels), Bait (from a mussel); food |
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
| Honeycomb `plants:honeycomb` | 5 | hive: Log hive, Frame hive | feeds_on: Bear; into recipes: Honey and wax; food; cures |
| Honey `plants:honey` | 6 | recipe: Honey and wax | into recipes: Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam; food; cures |
| Beeswax `plants:beeswax` | 6 | by-product: Honey and wax | into recipes: Wax candle, Ambergris incense |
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
| Ambergris `animals:ambergris` | 0 | world | into recipes: Ambergris incense, Ambergris perfume |
| Ambergris incense `animals:incense` | 7 | recipe: Ambergris incense | light |
| Ambergris perfume `animals:ambergris_perfume` | 4 | recipe: Ambergris perfume | — |
| Cocoa beans `plants:cocoa_beans` | 1 | recipe: Cocoa beans | into recipes: Hot cocoa, Chocolate, Cocoa with milk |
| Hot cocoa `plants:hot_cocoa` | 8 | recipe: Hot cocoa | food |
| Chocolate `plants:chocolate` | 8 | recipe: Chocolate | food |
| Milk `animals:milk` | 5 | milk: Cow, Goat | into recipes: Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk; food |
| Sour milk `animals:sour_milk` | 5 | spoil: Milk | into recipes: Butter from sour milk, Cottage cheese; food |
| Butter `animals:butter` | 6 | recipe: Butter, Butter from sour milk | into recipes: Roast with truffle, Fried eggs, Fried eggs (an ostrich's egg); food |
| Cottage cheese `animals:cottage_cheese` | 8 | recipe: Cottage cheese | into recipes: Syrniki; food; cures |
| Young cheese `animals:young_cheese` | 8 | recipe: Young cheese | food |
| Cheese `animals:cheese` | 8 | ripen: Young cheese | into recipes: Cheese flatbread; food; cures |
| Aged cheese `animals:aged_cheese` | 8 | ripen: Cheese | food; cures |
| Churn `animals:churn` | 5 | recipe: Churn | station of recipes: Butter, Butter from sour milk |
| Cheese press `animals:cheese_press` | 5 | recipe: Cheese press | station of recipes: Young cheese, Cheese; stores things: 4 slots |
| Milk porridge `animals:milk_porridge` | 8 | recipe: Milk porridge | food; cures |
| Pancakes `animals:pancakes` | 8 | recipe: Pancakes | food; cures |
| Syrniki `animals:syrniki` | 9 | recipe: Syrniki | food; cures |
| Cheese flatbread `animals:cheese_flatbread` | 9 | recipe: Cheese flatbread | food; cures |
| Cocoa with milk `animals:milk_cocoa` | 8 | recipe: Cocoa with milk | food |
| Black dye `plants:dye_black` | 8 | recipe: Black dye | — |
| Yellow dye `plants:dye_yellow` | 8 | recipe: Yellow dye | into recipes: Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas |
| Pink dye `plants:dye_pink` | 8 | recipe: Pink dye, Pink dye of raspberries | — |
| Violet dye `plants:dye_violet` | 8 | recipe: Violet dye | — |
| Brown dye `plants:dye_brown` | 8 | recipe: Brown dye | — |
| White dye `plants:dye_white` | 8 | recipe: White dye | — |
| Grey dye `plants:dye_grey` | 8 | recipe: Grey dye | — |
| Green dye `plants:dye_green` | 8 | recipe: Green dye | into recipes: Green roof tiles |
| Ochre dye `plants:dye_ochre` | 8 | recipe: Ochre dye | — |
| Red dye `plants:dye_red` | 8 | recipe: Red dye | into recipes: Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas |
| Blue dye `plants:dye_blue` | 8 | recipe: Blue dye | into recipes: Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas |
| Purple dye `plants:dye_purple` | 8 | recipe: Purple dye | — |
| Ash `plants:ash` | 1 | left by fire: Campfire, Fireplace | kept in the bag by recipes: Dye vat; into recipes: Grey dye |
| Dye vat `plants:dye_vat` | 6 | recipe: Dye vat | station |
| Roof tiles `materials:roof_tiles` | 4 | recipe: Roof tiles; dig: Roof tiles | into recipes: Green roof tiles; block: Roof tiles |
| Slate `materials:roof_slate` | 3 | recipe: Slate; dig: Slate | into recipes: Black pebbles; block: Slate |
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
| Rose hip `plants:rosehip` | 0 | gather: Rose hip | into recipes: Dried berries, Berry pastila, Berry ice, Rose hip jam, Rosehip tea; food |
| Frosted rose hips `plants:rosehip_frosted` | 0 | spoil: Rose hip | into recipes: Dried berries, Berry pastila, Berry ice, Rose hip jam, Rosehip tea; food |
| Rose hip bush `plants:rosehip_bush` | 5 | dig out: Rose hip | plants: Rose hip |
| Rosehip tea `plants:rosehip_tea` | 8 | recipe: Rosehip tea | cures |
| Vegetable stew `plants:vegetable_stew` | 8 | recipe: Vegetable stew | feeds_on: Sow, Hog, Piglet; food; cures |
| Mushroom stew `plants:mushroom_stew` | 8 | recipe: Mushroom stew | feeds_on: Sow, Hog, Piglet; food; cures |
| Shchi `plants:shchi` | 8 | recipe: Shchi | food; cures |
| Borscht `plants:borscht` | 8 | recipe: Borscht | food; cures |
| Crayfish trap `tools:crayfish_trap` | 2 | recipe: Crayfish trap | stores things: 4 slots |
| Crayfish `tools:crayfish` | 0 | hunt: Cave crayfish; trap: Crayfish trap; fish: Cave crayfish | into recipes: Boiled crayfish, Crayfish soup |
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
| Zip line post `tools:zip_post` | 4 | recipe: Zip line post | station |
| Zip line trestle `tools:zip_trestle` | 4 | recipe: Zip line trestle | station |
| Zip line gate `tools:zip_gate` | 5 | recipe: Zip line gate | station |
| Zip line rope `tools:zip_rope` | 7 | recipe: Zip line rope | — |

## Shared resources

Items that two recipes or more use up. Stands on it: everything made of it directly or further along the
chains (by the ways that give the depths), through stations and tools too.

| Resource | Used up by recipes | Stands on it |
|---|---|---|
| Blind fish `animals:cave_fish` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | Roast fish, Salted fish, Smoked fish, Fish soup |
| Brick `materials:brick` | Bloomery, Fireplace, Forge, Dutch stove, Red pebbles | Bloomery, Fireplace, Forge, Red pebbles, Dutch stove, Bloom, Steel ingot, Copper ingot, Glass, Gold ingot, Tin ingot, Bronze ingot, Platinum ingot, Silver ingot, Iron ingot, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Kalimba, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Zip line rope, Lantern, Compass, Sulphur lantern, Glass jar, Greenhouse, Fish bowl, Aquarium, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Large aquarium, Pallasite lamp, Grandfather clock, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Anvil, Long rope, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Ruby, Obsidian, Mammoth tusk, Tin ore, Copper watering can with water, Empty lantern, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Mushroom lamp, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Sky iron knife, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Golden root tea, Empty soapstone lamp, Rocking chair, Canopy bed, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Charcoal `materials:charcoal` | Snowman, Copper ingot, Glass, Bloom, Iron ingot, Steel ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Blank notes, Bronze ingot, Black dye | Snowman, Copper ingot, Glass, Blank note, Gold ingot, Black dye, Tin ingot, Bronze ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Note, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Kalimba, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Zip line rope, Lantern, Compass, Sulphur lantern, Glass jar, Greenhouse, Fish bowl, Aquarium, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Large aquarium, Pallasite lamp, Grandfather clock, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Anvil, Long rope, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Tin ore, Copper watering can with water, Empty lantern, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Ruby, Obsidian, Mammoth tusk, Mushroom lamp, Sky iron knife, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Golden root tea, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Empty soapstone lamp, Rocking chair, Canopy bed, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Cloth `materials:cloth` | Wicker armchair, Folding screen, Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Card table, Blank book, Pumpkin scarecrow, Canvas backpack, Floating lanterns, Packs, Saddlebags, Fire arrows, Fishing net, Kite, Bed, Rug, Pillow, Stone bed, Iron chair, Iron bed, Feather bed, Kapok pillow, Swimming vest, Singing bowl, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Canopy bed, Rubber boots, Scarecrow, Sulphur torch, Tar torch, Tarred cloak, Canvas tent, Little rug, Wide rug, Large rug, Runner rug | Wicker armchair, Folding screen, Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Card table, Blank book, Pumpkin scarecrow, Canvas backpack, Floating lantern, Packs, Saddlebags, Fishing net, Kite, Bed, Rug, Pillow, Stone bed, Feather bed, Swimming vest, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Rubber boots, Scarecrow, Canvas tent, Little rug, Wide rug, Large rug, Runner rug, Fire arrow, Tar torch, Tarred cloak, Iron chair, Iron bed, Singing bowl, Sulphur torch, Canopy bed, Book, Rug, Little rug, Wide rug, Large rug, Runner rug |
| Copper ingot `materials:copper_bar` | Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Lantern, Bronze ingot, Copper axe, Kalimba, Copper knife, Copper needle, Compass, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sulphur lantern, Sundial, Copper sword, Copper watering can, Wind chime, Zip line rope | Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Kalimba, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Zip line rope, Lantern, Bronze ingot, Compass, Sulphur lantern, Tin ore, Copper watering can with water, Empty lantern, Empty sulphur lantern, Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Grandfather clock, Tin ingot, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Platinum ingot, Silver ingot, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Steel ingot, Anvil, Long rope, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ruby, Obsidian, Mammoth tusk, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Golden root tea, Empty soapstone lamp, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Rocking chair, Canopy bed, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Planks `materials:planks` | Coral on a stand, Feeder, Weather vane, Trophy board, Insect frame, Insect case, Wall flag, Big chest, Wooden bow, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Game board, Game table, Card table, Treasure chest, Pumpkin scarecrow, Figurine shelf, Cart, Saddle, Bellows, Gold pan of planks, Greenhouse, Hatch, Hatch 2×2, Copper hoe, Iron hoe, Ice auger, Rowing boat, Drip barrel, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Sky iron knife, Piece of the sky, Note board, Wall note board, Obsidian sword, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Potter's wheel, Fish bowl, Aquarium, Large aquarium, Deck boards, Copper axe, Bronze axe, Iron axe, Steel axe, Bell, Drum, Gusli, Kalimba, Lyre, Bells, Copper knife, Bronze knife, Iron knife, Steel knife, Herringbone parquet, Stepped parquet, Slanting parquet, Glass mirror, Music box, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Rain barrel, Scarecrow, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shield, Copper shield, Bronze shield, Iron shield, Steel shield, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Sign, Signpost, Wall board, Bronze spear, Iron spear, Spinning wheel, Copper sword, Bronze sword, Iron sword, Steel sword, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Log hive, Frame hive, Churn, Cheese press, Dye vat, Fermenting barrel, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line gate, Zip line rope | Coral on a stand, Feeder, Weather vane, Trophy board, Insect frame, Insect case, Big chest, Wooden bow, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Game board, Game table, Treasure chest, Figurine shelf, Bellows, Hatch, Hatch 2×2, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Note board, Wall note board, Potter's wheel, Deck boards, Drum, Gusli, Lyre, Rain barrel, Wooden shield, Wooden shovel, Sign, Signpost, Wall board, Spinning wheel, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Log hive, Frame hive, Churn, Cheese press, Fermenting barrel, Well, Bucket, Zip line gate, Wall flag, Card table, Pumpkin scarecrow, Greenhouse, Copper hoe, Ice auger, Bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Fish bowl, Aquarium, Copper axe, Kalimba, Copper knife, Glass mirror, Copper pickaxe, Scarecrow, Copper scythe, Copper shield, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line rope, Rowing boat, Drip barrel, Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Music box, Bronze pickaxe, Bronze scythe, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Cart, Saddle, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Sky iron knife, Piece of the sky, Obsidian sword, Herringbone parquet, Stepped parquet, Slanting parquet, Treasure map, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Watering can with water, Bucket of water, Milk, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Composite bow, Honeycomb, Bee colony, Cheese, Aged cheese, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Kvass, Mead, Beer, Sour milk, Smoked meat, Smoked fish, Smoked lard, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Tin ingot, Bloom, Platinum ingot, Silver ingot, Red planks, Cut basalt, Amethyst pendant, Violet pebbles, Emerald ring, Topaz bracelet, Turquoise beads, Teal pebbles, Pallasite lamp, Singing bowl, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Sulphur lantern, Ruby diadem, Obsidian knife, Obsidian mirror, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Golden root tea, Rug, Little rug, Wide rug, Large rug, Runner rug, Honey, Beeswax, Cheese flatbread, Pickled mushrooms, Cottage cheese, Empty soapstone lamp, Empty sulphur lantern, Wicker armchair, Folding screen, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Blank book, Canvas backpack, Floating lantern, Packs, Saddlebags, Fishing net, Kite, Pillow, Stone bed, Feather bed, Swimming vest, Rubber boots, Canvas tent, Fire arrow, Tar torch, Tarred cloak, Iron chair, Iron bed, Canopy bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Bronze ingot, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Rocking chair, Grandfather clock, Canoe, Book, Oil lamp, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Wax candle, Ambergris incense, Syrniki, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Bronze mirror, Bronze needle, Leather quiver, Bronze shears, Steel ingot, Anvil, Long rope, Dutch stove, Safe, Iron needle, Iron shears, Iron sickle, Iron skates, Candlestick, Iron watering can, Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Tar, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Healing balm, Wilted flowers, Iron watering can with water, Steel needle, Steel shears, Compass, Big fishing net, Lantern, Green roof tiles, Gold block, Gold ring, Gold circlet, Gold goblet, Empty lantern |
| Blueberry `plants:blueberry` | Dried berries, Berry pastila, Berry ice, Blueberry jam, Violet dye | Blueberry jam, Violet dye |
| Cranberry `plants:cranberry` | Dried berries, Berry pastila, Berry ice, Cranberry jam, Pink dye | Frosted cranberries, Dried berries, Berry ice, Cranberry jam, Pink dye |
| Frosted cranberries `plants:cranberry_frosted` | Dried berries, Berry pastila, Berry ice, Cranberry jam, Pink dye | — |
| Currant `plants:currant` | Dried berries, Berry pastila, Berry ice, Currant jam | Currant jam |
| Beet `plants:beet` | Beet in brine, Borscht | Beet in brine, Borscht, Sour beet |
| Cabbage `plants:cabbage` | Cabbage in brine, Shchi, Borscht | Cabbage in brine, Shchi, Borscht, Sauerkraut |
| Carrot `plants:carrot` | Snowman, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Carrot in brine, Vegetable stew, Crayfish soup | Carrot in brine, Snowman, Shellfish chowder, Meat stew, Fish soup, Vegetable stew, Crayfish soup, Sour carrot |
| Mushroom `plants:mushroom` | Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom stew | Roast mushrooms, Dried mushrooms, Pickled mushrooms, Mushroom omelette, Mushroom stew |
| Morels `plants:morel` | Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom stew | — |
| Honey fungus `plants:honey_fungus` | Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom stew | — |
| Porcini `plants:porcini` | Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom stew | — |
| Chanterelles `plants:chanterelle` | Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom stew | — |
| Onion `plants:onion` | Meat stew, Shchi, Borscht | Shchi, Borscht |
| Potato `plants:potato` | Baked potato, Shchi, Borscht | Baked potato, Shchi, Borscht |
| Raspberry `plants:raspberry` | Dried berries, Berry pastila, Berry ice, Raspberry jam, Pink dye of raspberries | Raspberry jam |
| Turnip `plants:turnip` | Meat stew, Turnip in brine, Vegetable stew, Mushroom stew | Turnip in brine, Meat stew, Vegetable stew, Mushroom stew, Sour turnip |
| Guelder rose berries `plants:viburnum` | Dried berries, Berry pastila, Berry ice | Frosted guelder rose |
| Frosted guelder rose `plants:viburnum_frosted` | Dried berries, Berry pastila, Berry ice | — |
| Rock crystal `resources:crystal` | Rock crystal pendant, Gold circlet | Rock crystal pendant, Gold circlet |
| Amethyst `resources:amethyst` | Amethyst pendant, Violet pebbles | Amethyst pendant, Violet pebbles |
| Turquoise `resources:turquoise` | Turquoise beads, Teal pebbles | Turquoise beads, Teal pebbles |
| Fiber `resources:fiber` | Cord, Bandage, Campfire, Woven hat, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Pit cover, Sling, Torch, Woven pouch, Wicker armchair, Folding screen, Arrows, Paper, Compost from grass, Compost from manure, Grass bedding, Tallow candle, Pumpkin scarecrow, Bone-tipped arrows, Wicker quiver, Scarecrow, Bouquet, Wreath of wild flowers, Flower wreath, Straw target, Straw dummy, Nest, Wicker coop, Plank coop, Smoker, Wax candle | Cord, Bandage, Woven hat, Bouquet, Wreath of wild flowers, Flower wreath, Campfire, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Pit cover, Sling, Torch, Woven pouch, Grass bedding, Wicker quiver, Wicker coop, Arrow, Paper, Tallow candle, Straw target, Straw dummy, Nest, Plank coop, Wicker armchair, Folding screen, Pumpkin scarecrow, Scarecrow, Smoker, Wax candle, Ash, Spruce wreath, Spruce garland, Big snare, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Bird snare, Live trap, Workbench, Insect net, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Small fishing net, Fish spear, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Wicker shield, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Hide tent, Crayfish trap, Wind chime, Coral beads, Coral pendant, Drying rack, Bird call, Shell beads, Bone amulet, Hide on the wall, Stone axe, Flute, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Pearl necklace, Haystack, Fur sleeping bag, Fur hat, Tooth necklace, Hide quiver, Rope arrow, Boundary post, Weather vane, Trophy board, Insect case, Big chest, Wooden bow, Smokehouse, Compost bin, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Raft, Leather bag, Leather sling, Loom, Barrel, Brine tub, Wall shelf, Drum, Gusli, Lyre, Rain barrel, Rain catcher, Wooden shield, Spinning wheel, Watering can, Waterskin, Log hive, Frame hive, Churn, Cheese press, Fermenting barrel, Well, Bucket, Zip line post, Zip line trestle, Zip line gate, Cloth, Wall flag, Team banner, Great banner, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Canvas backpack, Packs, Saddlebags, Glass jar, Rope with a grappling hook, Greenhouse, Fishing net, Kite, Swimming vest, Canvas tent, Dye vat, Zip line rope, Drip barrel, Big fishing net, Tarred cloak, Bell, Bells, Leather quiver, Cart, Saddle, Long rope, Rock crystal pendant, Turquoise beads, Amethyst pendant, Obsidian knife, Obsidian sword, Poultice, Vase of flowers, Fire arrow, Pack of cards, Treasure chest, Sky lantern, Round sky lantern, Box sky lantern, Blank note, Blank book, Pumpkin lantern, Ice lantern, Floating lantern, Candlestick, Pallasite lamp, Blind fish, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Copper ore, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Lodestone, Log, Rope arrow, Watering can with water, Waterskin with water, Waterskin with sea water, Bucket of water, Milk, Fireflies in a jar, Wilted flowers, Grey dye, Treasure map, Fallen lantern, Note, Book, Empty pumpkin lantern, Empty ice lantern, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Composite bow, Honeycomb, Bee colony, Cheese, Aged cheese, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Kvass, Mead, Beer, Sour milk, Bandana, Card table, Bed, Rug, Pillow, Stone bed, Feather bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Rubber boots, Little rug, Wide rug, Large rug, Runner rug, Tar torch, Iron chair, Iron bed, Singing bowl, Sulphur torch, Canopy bed, Mushroom lamp, Cut stone, Kiln, Hide rug, Grey pebbles, Yellow pebbles, Felt boots, Slate, Setts, Whitewashed stone, Planks, Stone bench, Stone table, Small mosaic tile, Mosaic tile, Large mosaic tile, White pebbles, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Stone statue, Black pebbles, Insect frame, Bloomery, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Game table, Figurine shelf, Fireplace, Forge, Hatch, Hatch 2×2, Table, Stool, Cupboard, Wide cupboard, Chair, Bench, Bookcase, Wide bookcase, Red pebbles, Note board, Wall note board, Potter's wheel, Deck boards, Wooden shovel, Wall board, Bread in a bowl, Framed flower, Hand quern, Ball, Copper gold pan, Copper hoe, Ice auger, Copper ring, Fish bowl, Aquarium, Copper axe, Kalimba, Copper knife, Glass mirror, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Large aquarium, Bronze axe, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Silver mirror, Anvil, Dutch stove, Cut basalt, Tusk arch, Teal pebbles, Green pebbles, Violet pebbles, Obsidian mirror, Red planks, Soapstone stove, Sulphur lantern, Rocking chair, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet, Fat, Tooth, Lard, Pipe, Bone needle, Sap cup, Rubber tree sap, Red roe, Ice swan, Ice deer, Ice mammoth, Coral on a stand, Carved pole, Game board, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Water compass, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Soapstone lamp, Copper ingot, Berry ice, White dye, Jerky, Leather, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Feeder, Waterer, Log wall, Charcoal, Tar, Smoked meat, Smoked fish, Smoked lard, Compost, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Golden root tea, Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Rug, Little rug, Wide rug, Large rug, Runner rug, Roast fish, Salted fish, Stone statue, Stone statue, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Tin ore, Copper watering can with water, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Empty sulphur lantern, Empty soapstone lamp, Honey, Beeswax, Cheese flatbread, Pickled mushrooms, Cottage cheese, Sign, Signpost, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Sky iron knife, Piece of the sky, Ambergris perfume, Nettle salve, Salted lard, Rubber, Salted roe, Grains of gold, Bronze ingot, Compass, Healing balm, Snowman, Glass, Gold ingot, Tin ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Green roof tiles, Brick, Flatbread, Poppy-seed roll, Roof tiles, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Honey gingerbread, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold circlet, Gold goblet, Silver goblet, Iron shears, Steel shears, Iron sickle, Iron skates, Iron watering can, Pearl ring, Topaz bracelet, Emerald ring, Ruby diadem, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Roast with truffle, Fried eggs, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Chocolate, Cloudberry jam, Ambergris incense, Syrniki, Oil lamp, Iron watering can with water, Flatbread with roe, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Roasted acorns, Bone glue, Primrose tea, Mushroom omelette |
| Cord `materials:cord` | Coral beads, Coral pendant, Haystack, Spruce wreath, Spruce garland, Big snare, Boundary post, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Weather vane, Woven pouch, Wicker armchair, Folding screen, Workbench, Trophy board, Insect net, Insect case, Wall flag, Team banner, Great banner, Big chest, Wooden bow, Hood, Linen shirt, Kilt, Linen trousers, Drying rack, Bird call, Down jacket, Smokehouse, Compost bin, Grass bedding, Fur sleeping bag, Canvas backpack, Packs, Cart, Saddle, Saddlebags, Bellows, Turquoise beads, Amethyst pendant, Glass jar, Rope with a grappling hook, Greenhouse, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Stone hoe, Ice pick, Winter rod, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Raft, Drip barrel, Small fishing net, Fishing net, Big fishing net, Kite, Leather bag, Leather sling, Fish spear, Long rope, Loom, Coarse cloth, Barrel, Hide on the wall, Brine tub, Door wreath, Wall shelf, Swimming vest, Obsidian knife, Obsidian sword, Stone axe, Bell, Drum, Gusli, Flute, Lyre, Bells, Flint knife, Stone pickaxe, Wooden pickaxe, Amber pendant, Rock crystal pendant, Wicker quiver, Hide quiver, Leather quiver, Rain barrel, Rain catcher, Rope arrow, Stone scythe, Wooden scythe, Wicker shield, Wooden shield, Stone sickle, Bone skates, Snowshoes, Flint spear, Spinning wheel, Wooden sword, Stone sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Tarred cloak, Hide tent, Canvas tent, Straw target, Straw dummy, Watering can, Waterskin, Plank coop, Pearl necklace, Log hive, Frame hive, Churn, Cheese press, Dye vat, Fermenting barrel, Crayfish trap, Well, Bucket, Wind chime, Wind chime of shells, Zip line post, Zip line trestle, Zip line gate, Zip line rope | Spruce wreath, Spruce garland, Big snare, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Woven pouch, Workbench, Insect net, Grass bedding, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Small fishing net, Fish spear, Door wreath, Flint knife, Wooden pickaxe, Wicker quiver, Wooden scythe, Wicker shield, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Hide tent, Crayfish trap, Wind chime, Coral beads, Coral pendant, Drying rack, Bird call, Shell beads, Bone amulet, Hide on the wall, Stone axe, Flute, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Pearl necklace, Haystack, Fur sleeping bag, Fur hat, Tooth necklace, Hide quiver, Rope arrow, Boundary post, Weather vane, Trophy board, Insect case, Big chest, Wooden bow, Smokehouse, Compost bin, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Raft, Leather bag, Leather sling, Loom, Barrel, Brine tub, Wall shelf, Drum, Gusli, Lyre, Rain barrel, Rain catcher, Wooden shield, Spinning wheel, Straw target, Straw dummy, Watering can, Waterskin, Plank coop, Log hive, Frame hive, Churn, Cheese press, Fermenting barrel, Well, Bucket, Zip line post, Zip line trestle, Zip line gate, Cloth, Wicker armchair, Folding screen, Wall flag, Team banner, Great banner, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Canvas backpack, Packs, Saddlebags, Glass jar, Rope with a grappling hook, Greenhouse, Fishing net, Kite, Swimming vest, Canvas tent, Dye vat, Zip line rope, Drip barrel, Big fishing net, Tarred cloak, Bell, Bells, Leather quiver, Cart, Saddle, Long rope, Rock crystal pendant, Turquoise beads, Amethyst pendant, Obsidian knife, Obsidian sword, Blind fish, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Copper ore, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Lodestone, Log, Rope arrow, Watering can with water, Waterskin with water, Waterskin with sea water, Bucket of water, Milk, Fireflies in a jar, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Composite bow, Honeycomb, Bee colony, Cheese, Aged cheese, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Kvass, Mead, Beer, Sour milk, Bandana, Card table, Blank book, Pumpkin scarecrow, Floating lantern, Bed, Rug, Pillow, Stone bed, Feather bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Rubber boots, Scarecrow, Little rug, Wide rug, Large rug, Runner rug, Fire arrow, Tar torch, Iron chair, Iron bed, Singing bowl, Sulphur torch, Canopy bed, Mushroom lamp, Cut stone, Arrow, Kiln, Hide rug, Grey pebbles, Yellow pebbles, Felt boots, Slate, Setts, Whitewashed stone, Planks, Stone bench, Stone table, Small mosaic tile, Mosaic tile, Large mosaic tile, White pebbles, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Stone statue, Black pebbles, Insect frame, Bloomery, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Game table, Figurine shelf, Fireplace, Forge, Hatch, Hatch 2×2, Table, Stool, Cupboard, Wide cupboard, Chair, Bench, Bookcase, Wide bookcase, Red pebbles, Note board, Wall note board, Potter's wheel, Deck boards, Wooden shovel, Wall board, Bread in a bowl, Framed flower, Hand quern, Ball, Copper gold pan, Copper hoe, Ice auger, Copper ring, Fish bowl, Aquarium, Copper axe, Kalimba, Copper knife, Glass mirror, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Large aquarium, Bronze axe, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Silver mirror, Anvil, Dutch stove, Cut basalt, Tusk arch, Teal pebbles, Green pebbles, Violet pebbles, Obsidian mirror, Red planks, Soapstone stove, Sulphur lantern, Rocking chair, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet, Fat, Tooth, Lard, Pipe, Bone needle, Sap cup, Rubber tree sap, Red roe, Ice swan, Ice deer, Ice mammoth, Coral on a stand, Carved pole, Game board, Pack of cards, Pumpkin lantern, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Ice lantern, Water compass, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Soapstone lamp, Copper ingot, Berry ice, White dye, Jerky, Leather, Paper, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Feeder, Waterer, Log wall, Charcoal, Tar, Smoked meat, Smoked fish, Smoked lard, Compost, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Golden root tea, Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Book, Rug, Little rug, Wide rug, Large rug, Runner rug, Roast fish, Salted fish, Stone statue, Stone statue, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Tin ore, Copper watering can with water, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Empty sulphur lantern, Empty pumpkin lantern, Empty ice lantern, Empty soapstone lamp, Honey, Beeswax, Cheese flatbread, Pickled mushrooms, Cottage cheese, Treasure chest, Sign, Signpost, Nest, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Sky iron knife, Piece of the sky, Tallow candle, Ambergris perfume, Nettle salve, Salted lard, Rubber, Salted roe, Grains of gold, Bronze ingot, Compass, Sky lantern, Round sky lantern, Box sky lantern, Blank note, Healing balm, Snowman, Glass, Gold ingot, Tin ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Green roof tiles, Brick, Flatbread, Poppy-seed roll, Roof tiles, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Honey gingerbread, Treasure map, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold circlet, Gold goblet, Silver goblet, Iron shears, Steel shears, Iron sickle, Iron skates, Candlestick, Iron watering can, Pearl ring, Topaz bracelet, Emerald ring, Ruby diadem, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Pallasite lamp, Roast with truffle, Fried eggs, Fallen lantern, Note, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Chocolate, Cloudberry jam, Wax candle, Ambergris incense, Syrniki, Oil lamp, Iron watering can with water, Flatbread with roe, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Roasted acorns, Bone glue, Primrose tea, Mushroom omelette, Wilted flowers |
| Piece of coral `materials:coral` | Coral beads, Coral pendant, Coral on a stand | Coral beads, Coral pendant, Coral on a stand |
| Moss `plants:moss` | Bandage, Poultice, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Healing balm | Bandage, Poultice, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Healing balm |
| Salt `resources:salt` | Salted meat, Salted fish, Salted lard, Salted roe, Young cheese, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine | Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine, Salted meat, Salted fish, Salted lard, Salted roe, Young cheese, Sour turnip, Sour carrot, Sauerkraut, Sour beet, Cheese, Flatbread with roe, Aged cheese, Cheese flatbread |
| Snow `resources:snow` | Snowball, Snowman, Waterskin with water (melt snow in a pot) | Snowball, Snowman |
| Ice `resources:ice` | Ice lantern, Ice swan, Ice deer, Ice mammoth, Berry ice | Ice swan, Ice deer, Ice mammoth, Berry ice, Ice lantern, Empty ice lantern |
| Mammoth tusk `resources:mammoth_tusk` | Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch | Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch |
| Soapstone `resources:soapstone` | Green pebbles, Soapstone lamp, Soapstone stove | Green pebbles, Soapstone lamp, Soapstone stove, Empty soapstone lamp |
| Cloudberry `resources:cloudberry` | Dried berries, Berry pastila, Berry ice, Cloudberry jam | Cloudberry jam |
| Sand `resources:sand` | Whetstone, Glass, Obsidian mirror, Raw crucible, Fish bowl, Aquarium, Large aquarium | Whetstone, Glass, Raw crucible, Fish bowl, Aquarium, Large aquarium, Obsidian mirror, Glass jar, Greenhouse, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Lantern, Compass, Pallasite lamp, Sulphur lantern, Grandfather clock, Crucible, Fireflies in a jar, Empty lantern, Empty sulphur lantern, Mushroom lamp, Bronze ingot, Steel ingot, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Iron ore, Gold ore, Platinum ore, Silver ore, Ruby, Obsidian, Mammoth tusk, Bloom, Platinum ingot, Silver ingot, Ruby diadem, Obsidian knife, Obsidian sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Anvil, Long rope, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Sky iron knife, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Golden root tea, Empty soapstone lamp, Rocking chair, Canopy bed, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Clay `resources:clay` | Bloomery, Cellar bin, Smokehouse, Fireplace, Forge, Kiln, Brick, Dutch stove, Raw pot, Raw crucible, Raw oil lamp, Roof tiles | Kiln, Brick, Roof tiles, Bloomery, Cellar bin, Smokehouse, Fireplace, Forge, Raw pot, Raw crucible, Raw oil lamp, Dutch stove, Red pebbles, Green roof tiles, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Flatbread, Poppy-seed roll, Charcoal, Tar, Honey gingerbread, Bloom, Steel ingot, Smoked meat, Smoked fish, Smoked lard, Copper ingot, Glass, Gold ingot, Tin ingot, Bronze ingot, Platinum ingot, Silver ingot, Iron ingot, Oil lamp, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Bread in a bowl, Flatbread with roe, Kvass wort, Cheese flatbread, Snowman, Blank note, Black dye, Rowing boat, Drip barrel, Fire arrow, Big fishing net, Lantern, Tar torch, Tarred cloak, Canoe, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Kalimba, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Zip line rope, Compass, Sulphur lantern, Glass jar, Greenhouse, Fish bowl, Aquarium, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Large aquarium, Pallasite lamp, Grandfather clock, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Anvil, Long rope, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Syrniki, Healing balm, Golden root tea, Wilted flowers, Kvass, Note, Empty lantern, Ruby, Obsidian, Mammoth tusk, Tin ore, Copper watering can with water, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Cheese, Beer, Mushroom lamp, Composite bow, Aged cheese, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Sky iron knife, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Empty soapstone lamp, Rocking chair, Canopy bed, Herringbone parquet, Stepped parquet, Slanting parquet |
| Seashell `materials:seashell` | Shell beads, Wind chime of shells | Wind chime, Shell beads |
| Feather `materials:feather` | Fletched arrows, Feather ornament, Pillow | Feather ornament, Pillow |
| Chalk `materials:chalk` | Whitewashed stone, White pebbles, White dye | Whitewashed stone, White pebbles, White dye |
| Ochre `materials:ochre` | Yellow pebbles, Ochre dye | Yellow pebbles, Ochre dye |
| Stone `resources:stone` | Pebbles, Whetstone, Cut stone, Bloomery, Smokehouse, Fireplace, Forge, Ice pick, Tusk arch, Kiln, Small fishing net, Fishing net, Big fishing net, Brine tub, Grey pebbles, Potter's wheel, Cheese press, Slate, Well, Zip line post | Pebbles, Whetstone, Ice pick, Small fishing net, Cut stone, Kiln, Grey pebbles, Slate, Bloomery, Smokehouse, Fireplace, Forge, Brine tub, Potter's wheel, Cheese press, Well, Zip line post, Fishing net, Big fishing net, Tusk arch, Setts, Whitewashed stone, Stone bench, Stone table, Small mosaic tile, Mosaic tile, Large mosaic tile, Stone statue, Hand quern, Stone bed, Sundial, Black pebbles, Cheese, Aged cheese, Stone statue, Stone statue, Brick, Flatbread, Poppy-seed roll, Roof tiles, Charcoal, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Tar, Honey gingerbread, Green roof tiles, Bloom, Steel ingot, Smoked meat, Smoked fish, Smoked lard, Copper ingot, Glass, Gold ingot, Tin ingot, Bronze ingot, Platinum ingot, Silver ingot, Iron ingot, Raw pot, Raw crucible, Raw oil lamp, Oil lamp, Cheese flatbread, Sunflower oil, Red pebbles, Dutch stove, Bread in a bowl, Flatbread with roe, Kvass wort, Snowman, Blank note, Black dye, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Rowing boat, Drip barrel, Fire arrow, Lantern, Tar torch, Tarred cloak, Canoe, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Kalimba, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Copper sword, Copper watering can, Zip line rope, Compass, Sulphur lantern, Glass jar, Greenhouse, Fish bowl, Aquarium, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Large aquarium, Pallasite lamp, Grandfather clock, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Anvil, Long rope, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Kvass, Note, Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Syrniki, Healing balm, Golden root tea, Wilted flowers, Empty lantern, Ruby, Obsidian, Mammoth tusk, Tin ore, Copper watering can with water, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Beer, Mushroom lamp, Composite bow, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Sky iron knife, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Empty soapstone lamp, Rocking chair, Canopy bed, Herringbone parquet, Stepped parquet, Slanting parquet |
| Flint `resources:flint` | Fishing rod, Arrows, Fletched arrows, Stone hoe, Winter rod, Stone axe, Flint knife, Stone pickaxe, Rope arrow, Stone scythe, Stone sickle, Flint spear, Stone sword | Fishing rod, Stone hoe, Winter rod, Flint knife, Stone sickle, Flint spear, Arrow, Stone axe, Stone pickaxe, Stone scythe, Stone sword, Rope arrow, Blind fish, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Log, Rope arrow, Fire arrow, Coral beads, Coral pendant, Fat, Tooth, Bird call, Lard, Shell beads, Bone amulet, Pipe, Flute, Bone needle, Amber pendant, Sap cup, Pearl necklace, Rubber tree sap, Red roe, Ice swan, Ice deer, Ice mammoth, Tooth necklace, Coral on a stand, Carved pole, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Game board, Pack of cards, Pumpkin lantern, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Ice lantern, Water compass, Turquoise beads, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Soapstone lamp, Haystack, Planks, Feeder, Waterer, Log wall, Deck boards, Log hive, Cart, Red planks, Herringbone parquet, Stepped parquet, Slanting parquet, Boundary post, Weather vane, Charcoal, Raft, Straw dummy, Well, Zip line post, Zip line trestle, Zip line gate, Team banner, Great banner, Tar, Anvil, Roast fish, Salted fish, Smoked fish, Fish soup, Empty pumpkin lantern, Empty ice lantern, Empty soapstone lamp, Leather, Tallow candle, Ambergris perfume, Nettle salve, Salted lard, Smoked lard, Rubber, Salted roe, Grains of gold, Trophy board, Insect frame, Insect case, Big chest, Wooden bow, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Game table, Treasure chest, Figurine shelf, Bellows, Hatch, Hatch 2×2, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Note board, Wall note board, Potter's wheel, Drum, Gusli, Lyre, Rain barrel, Wooden shield, Wooden shovel, Sign, Signpost, Wall board, Spinning wheel, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Frame hive, Churn, Cheese press, Fermenting barrel, Bucket, Wall flag, Card table, Pumpkin scarecrow, Greenhouse, Copper hoe, Ice auger, Bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Fish bowl, Aquarium, Copper axe, Kalimba, Copper knife, Glass mirror, Copper pickaxe, Scarecrow, Copper scythe, Copper shield, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line rope, Rowing boat, Drip barrel, Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Music box, Bronze pickaxe, Bronze scythe, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Saddle, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Sky iron knife, Piece of the sky, Obsidian sword, Honeycomb, Bee colony, Rocking chair, Canopy bed, Grandfather clock, Canoe, Snowman, Copper ingot, Glass, Blank note, Gold ingot, Black dye, Tin ingot, Bronze ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Big fishing net, Lantern, Tar torch, Tarred cloak, Roast with truffle, Fried eggs, Fur sleeping bag, Fur hat, Hide quiver, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Waterskin, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Canvas backpack, Packs, Saddlebags, Pillow, Feather bed, Swimming vest, Canvas tent, Leather quiver, Treasure map, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Watering can with water, Bucket of water, Milk, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Note, Empty lantern, Gold block, Platinum block, Silver block, Iron chair, Iron bed, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron shears, Steel shears, Iron sickle, Iron skates, Candlestick, Iron watering can, Pearl ring, Compass, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Pallasite lamp, Singing bowl, Rain catcher, Blank book, Composite bow, Sky lantern, Round sky lantern, Box sky lantern, Floating lantern, Healing balm, Waterskin with water, Waterskin with sea water, Ball, Rubber boots, Flatbread with roe, Cheese, Aged cheese, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Kvass, Mead, Beer, Sour milk, Honey, Beeswax, Copper gold pan, Rope with a grappling hook, Copper ring, Copper needle, Copper sickle, Sundial, Copper watering can, Sulphur lantern, Glass jar, Bronze mirror, Bronze needle, Bronze shears, Silver mirror, Long rope, Dutch stove, Iron watering can with water, Book, Fallen lantern, Smoked meat, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Cut basalt, Violet pebbles, Teal pebbles, Green pebbles, Soapstone stove, Sulphur torch, Obsidian knife, Obsidian mirror, Tusk arch, Golden root tea, Copper watering can with water, Empty sulphur lantern, Fireflies in a jar, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Mead wort, Hot cocoa, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Rug, Little rug, Wide rug, Large rug, Runner rug, Cheese flatbread, Pickled mushrooms, Cottage cheese, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Honey gingerbread, Chocolate, Cloudberry jam, Wax candle, Ambergris incense, Mushroom lamp, Wicker armchair, Folding screen, Fishing net, Kite, Stone bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Green roof tiles, Oil lamp, Syrniki, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Roasted acorns, Bone glue, Primrose tea, Mushroom omelette, Wilted flowers |
| Meteoric iron `resources:meteoric_iron` | Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky | Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky |
| Obsidian `resources:obsidian` | Obsidian knife, Obsidian sword, Obsidian mirror | Obsidian knife, Obsidian sword, Obsidian mirror |
| Basalt `resources:basalt` | Cut basalt, Black pebbles | Cut basalt |
| Sulphur `resources:sulfur` | Empty sulphur lantern, Sulphur torch, Sulphur lantern | Sulphur torch, Sulphur lantern, Empty sulphur lantern |
| Branch `resources:branch` | Campfire, Feeder, Haystack, Wattle, Snowman, Spruce wreath, Spruce garland, Big snare, Boundary post, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Pit cover, Bird snare, Torch, Live trap, Wicker armchair, Folding screen, Workbench, Roast fish, Insect net, Arrows, Fletched arrows, Drying rack, Roast meat, Bird call, Bone glue, Sundew glue, Compost bin, Game board, Game table, Card table, Bone-tipped arrows, Floating lanterns, Bottle for a message, Stone hoe, Ice pick, Winter rod, Kite, Fish spear, Loom, Hide on the wall, Door wreath, Note board, Obsidian knife, Potter's wheel, Stone axe, Pipe, Flute, Flint knife, Stone pickaxe, Wooden pickaxe, Rain catcher, Stone scythe, Wooden scythe, Wicker shield, Wooden shovel, Stone sickle, Copper sickle, Iron sickle, Sign, Signpost, Sky lanterns, Round sky lanterns, Box sky lanterns, Snowshoes, Flint spear, Spinning wheel, Sulphur torch, Wooden sword, Stone sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Hand quern, Tar torch, Hide tent, Canvas tent, Wicker coop, Baked shellfish (clams), Baked shellfish (mussels), Frame hive, Smoker, Churn, Fermenting barrel, Crayfish trap | Campfire, Wattle, Spruce wreath, Spruce garland, Big snare, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Pit cover, Bird snare, Torch, Live trap, Workbench, Insect net, Roast meat, Bottle for a message, Stone hoe, Ice pick, Winter rod, Fish spear, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Wicker shield, Stone sickle, Snowshoes, Flint spear, Wooden sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Hide tent, Wicker coop, Baked shellfish, Pearl, Crayfish trap, Arrow, Drying rack, Bird call, Hide on the wall, Stone axe, Pipe, Flute, Stone pickaxe, Stone scythe, Stone sword, Haystack, Roast fish, Feeder, Boundary post, Compost bin, Game board, Game table, Loom, Note board, Potter's wheel, Rain catcher, Wooden shovel, Sign, Signpost, Sky lantern, Round sky lantern, Box sky lantern, Spinning wheel, Hand quern, Frame hive, Churn, Fermenting barrel, Snowman, Wicker armchair, Folding screen, Card table, Floating lantern, Kite, Copper sickle, Canvas tent, Bone glue, Smoker, Tar torch, Iron sickle, Obsidian knife, Sulphur torch, Ash, Blind fish, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Bottle with a message, Copper ore, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Lodestone, Log, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Fallen lantern, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Pearl necklace, Pearl ring, Rope arrow, Fire arrow, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Kvass, Mead, Beer, Composite bow, Grey dye, Cut stone, Kiln, Hide rug, Grey pebbles, Yellow pebbles, Felt boots, Slate, Setts, Whitewashed stone, Planks, Fur hat, Stone bench, Stone table, Small mosaic tile, Mosaic tile, Large mosaic tile, White pebbles, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Stone statue, Black pebbles, Trophy board, Insect frame, Insect case, Big chest, Bloomery, Wooden bow, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Figurine shelf, Fireplace, Forge, Bellows, Hatch, Hatch 2×2, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Red pebbles, Wall note board, Deck boards, Drum, Gusli, Lyre, Rain barrel, Wooden shield, Wall board, Bread in a bowl, Framed flower, Straw target, Straw dummy, Watering can, Plank coop, Cheese press, Well, Bucket, Zip line post, Zip line trestle, Zip line gate, Ball, Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Blank book, Pumpkin scarecrow, Packs, Saddlebags, Glass jar, Copper gold pan, Rope with a grappling hook, Greenhouse, Copper hoe, Ice auger, Copper ring, Bed, Stone bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Fish bowl, Aquarium, Copper axe, Kalimba, Copper knife, Glass mirror, Copper needle, Copper pickaxe, Rubber boots, Scarecrow, Copper scythe, Copper shield, Copper shovel, Sundial, Copper sword, Copper watering can, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line rope, Rowing boat, Drip barrel, Lantern, Tarred cloak, Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Silver mirror, Cart, Saddle, Anvil, Long rope, Dutch stove, Cut basalt, Tusk arch, Teal pebbles, Green pebbles, Violet pebbles, Obsidian sword, Obsidian mirror, Red planks, Soapstone stove, Sulphur lantern, Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet, Coral beads, Coral pendant, Fat, Tooth, Lard, Shell beads, Bone amulet, Bone needle, Amber pendant, Sap cup, Rubber tree sap, Red roe, Ice swan, Ice deer, Ice mammoth, Tooth necklace, Coral on a stand, Carved pole, Pack of cards, Pumpkin lantern, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Ice lantern, Water compass, Turquoise beads, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Soapstone lamp, Copper ingot, Berry ice, White dye, Rope arrow, Jerky, Leather, Paper, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed, Waterer, Log wall, Log hive, Weather vane, Charcoal, Raft, Tar, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Butter, Salted fish, Smoked fish, Fish soup, Stone statue, Stone statue, Watering can with water, Bucket of water, Milk, Book, Fireflies in a jar, Tin ore, Copper watering can with water, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Empty sulphur lantern, Empty pumpkin lantern, Empty ice lantern, Empty soapstone lamp, Rug, Little rug, Wide rug, Large rug, Runner rug, Pickled mushrooms, Treasure chest, Nest, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Sky iron knife, Piece of the sky, Cheese, Aged cheese, Sour milk, Mushroom lamp, Tallow candle, Ambergris perfume, Nettle salve, Salted lard, Smoked lard, Rubber, Salted roe, Grains of gold, Bronze ingot, Compass, Leather bag, Leather sling, Waterskin, Canvas backpack, Blank note, Thyme tea, Herbal blend, Healing balm, Mint tea, Fireweed tea, Honeycomb, Bee colony, Glass, Gold ingot, Black dye, Tin ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Big fishing net, Fishing net, Pillow, Feather bed, Swimming vest, Iron chair, Iron bed, Singing bowl, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Brick, Flatbread, Poppy-seed roll, Roof tiles, Honey gingerbread, Green roof tiles, Treasure map, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Smoked meat, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron shears, Steel shears, Iron skates, Candlestick, Iron watering can, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Pallasite lamp, Roast with truffle, Fried eggs, Fur sleeping bag, Hide quiver, Waterskin with water, Waterskin with sea water, Note, Oil lamp, Cheese flatbread, Cottage cheese, Iron watering can with water, Flatbread with roe, Honey, Beeswax, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Kvass wort, Golden root tea, Boiled egg, Shellfish chowder, Meat stew, Mead wort, Hot cocoa, Yellow dye, Pink dye, Violet dye, Brown dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Roasted acorns, Primrose tea, Mushroom omelette, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Chocolate, Cloudberry jam, Syrniki, Wilted flowers, Wax candle, Ambergris incense |
| Log `resources:log` | Waterer, Log wall, Boundary post, Carved pole, Weather vane, Team banner, Great banner, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Anvil, Gold pan, Charcoal, Tar, Raft, Planks, Water compass, Water compass (needle), Sap cup, Straw dummy, Log hive, Well, Zip line post, Zip line trestle, Zip line gate | Waterer, Log wall, Boundary post, Carved pole, Weather vane, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Charcoal, Raft, Water compass, Straw dummy, Log hive, Well, Zip line post, Zip line trestle, Zip line gate, Team banner, Great banner, Tar, Anvil, Grains of gold, Snowman, Copper ingot, Glass, Blank note, Gold ingot, Black dye, Tin ingot, Bronze ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Honeycomb, Bee colony, Rowing boat, Drip barrel, Fire arrow, Big fishing net, Lantern, Tar torch, Tarred cloak, Canoe, Note, Empty lantern, Gold block, Platinum block, Silver block, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shears, Steel shears, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Iron watering can, Pearl ring, Compass, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Kalimba, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Zip line rope, Sulphur lantern, Glass jar, Greenhouse, Fish bowl, Aquarium, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Large aquarium, Grandfather clock, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Silver mirror, Cart, Saddle, Long rope, Dutch stove, Honey, Beeswax, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Iron watering can with water, Tin ore, Copper watering can with water, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mushroom lamp, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Wax candle, Ambergris incense, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Golden root tea, Mead, Empty soapstone lamp, Rocking chair, Canopy bed, Herringbone parquet, Stepped parquet, Slanting parquet |
| Apple `plants:apple` | Goose with apples, Apple pastila, Berry pastila, Apple jam, Apple juice | Goose with apples, Apple juice, Pastila, Apple jam, Cider, Vinegar, Pickled mushrooms |
| Kapok `plants:kapok` | Feather bed, Kapok pillow, Swimming vest | Feather bed, Swimming vest, Canopy bed |
| Cherries `plants:cherry` | Dried berries, Berry pastila, Berry ice, Cherry jam | Cherry jam |
| Acorn `plants:acorn` | Roasted acorns, Brown dye | Roasted acorns, Brown dye |
| Rowan `plants:rowan` | Spruce wreath, Spruce garland, Dried berries, Berry pastila, Berry ice, Rowan jam | Frosted rowan, Spruce wreath, Spruce garland, Rowan jam |
| Frosted rowan `plants:rowan_frosted` | Spruce wreath, Spruce garland, Dried berries, Berry pastila, Berry ice, Rowan jam | — |
| Cone `plants:cone` | Spruce wreath, Spruce garland | Spruce wreath, Spruce garland |
| Bait `tools:bait` | Fishing rod, Winter rod, Fish trap, Crayfish trap | — |
| Pebbles `tools:sling_stone` | Sling, Leather sling | — |
| Roach `animals:roach` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Crayfish trap | — |
| Pike `animals:pike` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Salmon `animals:salmon` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Sockeye in spawning dress `animals:spawning_sockeye` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Sockeye with roe `animals:roe_sockeye` | Roast fish, Red roe (cut up a salmon with roe), Salted fish, Smoked fish, Fish soup, Fish in vinegar | Red roe, Salted roe, Flatbread with roe |
| Atlantic salmon in spawning dress `animals:spawning_atlantic` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Atlantic salmon with roe `animals:roe_atlantic` | Roast fish, Red roe (cut up a salmon with roe), Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Pink salmon in spawning dress `animals:spawning_pink` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Pink salmon with roe `animals:roe_pink` | Roast fish, Red roe (cut up a salmon with roe), Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Red roe `animals:salmon_roe` | Salted roe, Bait (from red roe) | Salted roe, Flatbread with roe |
| Cod `animals:cod` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Parrotfish `animals:parrotfish` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Catfish `animals:catfish` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Burbot `animals:burbot` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Tench `animals:tench` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar | — |
| Perch `animals:perch` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Crayfish trap | — |
| Cut stone `materials:cut_stone` | Setts, Whitewashed stone, Stone bench, Stone table, Stone bed, Small mosaic tile, Mosaic tile, Large mosaic tile, Stone statue, Sundial, Hand quern | Setts, Whitewashed stone, Stone bench, Stone table, Small mosaic tile, Mosaic tile, Large mosaic tile, Stone statue, Hand quern, Stone bed, Sundial, Stone statue, Stone statue, Sunflower oil |
| Arrow `tools:arrow` | Wooden bow, Composite bow, Fire arrows, Rope arrow | Rope arrow, Fire arrow, Rope arrow |
| Raw meat `animals:raw_meat` | Crayfish trap, Roast meat, Jerky, Salted meat, Smoked meat, Roast with truffle, Meat stew, Meat stew, Meat in vinegar | Roast meat, Salted meat, Jerky, Smoked meat, Roast with truffle, Meat stew |
| Hide `animals:hide` | Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Hide rug, Hide on the wall, Drum, Hide quiver, Bone skates, Iron skates, Snowshoes, Hide tent | Bone skates, Snowshoes, Hide tent, Hide rug, Hide on the wall, Leather, Fur sleeping bag, Fur hat, Hide quiver, Fur coat, Fur boots, Drum, Iron skates, Bellows, Leather trousers, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Blank book, Canvas backpack, Packs, Saddlebags, Composite bow, Leather quiver, Cart, Saddle, Waterskin with water, Waterskin with sea water, Book, Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Bone `animals:bone` | Bone glue, Composite bow, Bone-tipped arrows, Bone amulet, Fish spear, Bone needle, Bone skates | Fish spear, Bone skates, Bone amulet, Bone needle, Bone glue, Composite bow, Fur sleeping bag, Fur hat, Hide quiver, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Waterskin, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Canvas backpack, Packs, Saddlebags, Pillow, Feather bed, Swimming vest, Canvas tent, Tarred cloak, Leather quiver, Saddle, Waterskin with water, Waterskin with sea water, Canopy bed, Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Fat `animals:fat` | Roast with truffle, Fried eggs, Fried eggs (an ostrich's egg), Empty soapstone lamp, Leather, Nettle salve, Tallow candle, Soapstone lamp, Ambergris perfume | Leather, Tallow candle, Ambergris perfume, Nettle salve, Soapstone lamp, Roast with truffle, Fried eggs, Empty soapstone lamp, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Blank book, Canvas backpack, Packs, Saddlebags, Composite bow, Leather quiver, Cart, Saddle, Pumpkin lantern, Ice lantern, Sky lantern, Round sky lantern, Box sky lantern, Floating lantern, Candlestick, Pallasite lamp, Healing balm, Waterskin with water, Waterskin with sea water, Book, Empty pumpkin lantern, Empty ice lantern, Fallen lantern, Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Goose carcass `animals:goose_carcass` | Raw meat (butcher a goose), Goose with apples | Goose with apples |
| Lard `animals:lard` | Roast with truffle, Fried eggs, Fried eggs (an ostrich's egg), Salted lard, Smoked lard | Salted lard, Smoked lard |
| Leather `materials:leather` | Blank book, Canvas backpack, Composite bow, Packs, Cart, Saddle, Saddlebags, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Leather quiver, Rain catcher, Waterskin | Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Blank book, Canvas backpack, Packs, Saddlebags, Composite bow, Leather quiver, Cart, Saddle, Waterskin with water, Waterskin with sea water, Book, Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Paper `materials:paper` | Pack of cards, Blank book, Treasure chest, Blank notes, Sky lanterns, Round sky lanterns, Box sky lanterns | Pack of cards, Treasure chest, Sky lantern, Round sky lantern, Box sky lantern, Blank note, Blank book, Treasure map, Fallen lantern, Note, Book |
| Nettle leaves `plants:nettle_leaves` | Nettle salve, Green dye | Nettle salve, Green dye, Healing balm, Green roof tiles |
| Pear `plants:pear` | Dried pears, Pear jam | Dried pears, Pear jam |
| Plums `plants:plum` | Prunes, Plum jam | Prunes, Plum jam |
| Driftwood `resources:driftwood` | Plank of driftwood, Wind chime of shells | Wind chime, Planks, Coral on a stand, Feeder, Weather vane, Trophy board, Insect frame, Insect case, Big chest, Wooden bow, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Game board, Game table, Treasure chest, Figurine shelf, Bellows, Hatch, Hatch 2×2, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Note board, Wall note board, Potter's wheel, Deck boards, Drum, Gusli, Lyre, Rain barrel, Wooden shield, Wooden shovel, Sign, Signpost, Wall board, Spinning wheel, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Log hive, Frame hive, Churn, Cheese press, Fermenting barrel, Well, Bucket, Zip line gate, Wall flag, Card table, Pumpkin scarecrow, Greenhouse, Copper hoe, Ice auger, Bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Fish bowl, Aquarium, Copper axe, Kalimba, Copper knife, Glass mirror, Copper pickaxe, Scarecrow, Copper scythe, Copper shield, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line rope, Rowing boat, Drip barrel, Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Music box, Bronze pickaxe, Bronze scythe, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Cart, Saddle, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Sky iron knife, Piece of the sky, Obsidian sword, Herringbone parquet, Stepped parquet, Slanting parquet, Treasure map, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Watering can with water, Bucket of water, Milk, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Composite bow, Honeycomb, Bee colony, Cheese, Aged cheese, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Kvass, Mead, Beer, Sour milk, Smoked meat, Smoked fish, Smoked lard, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Tin ingot, Bloom, Platinum ingot, Silver ingot, Red planks, Cut basalt, Amethyst pendant, Violet pebbles, Emerald ring, Topaz bracelet, Turquoise beads, Teal pebbles, Pallasite lamp, Singing bowl, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Sulphur lantern, Ruby diadem, Obsidian knife, Obsidian mirror, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Golden root tea, Rug, Little rug, Wide rug, Large rug, Runner rug, Honey, Beeswax, Cheese flatbread, Pickled mushrooms, Cottage cheese, Empty soapstone lamp, Empty sulphur lantern, Wicker armchair, Folding screen, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Blank book, Canvas backpack, Floating lantern, Packs, Saddlebags, Fishing net, Kite, Pillow, Stone bed, Feather bed, Swimming vest, Rubber boots, Canvas tent, Fire arrow, Tar torch, Tarred cloak, Iron chair, Iron bed, Canopy bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Bronze ingot, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Rocking chair, Grandfather clock, Canoe, Book, Oil lamp, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Wax candle, Ambergris incense, Syrniki, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Bronze mirror, Bronze needle, Leather quiver, Bronze shears, Steel ingot, Anvil, Long rope, Dutch stove, Safe, Iron needle, Iron shears, Iron sickle, Iron skates, Candlestick, Iron watering can, Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Tar, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Healing balm, Wilted flowers, Iron watering can with water, Steel needle, Steel shears, Compass, Big fishing net, Lantern, Green roof tiles, Gold block, Gold ring, Gold circlet, Gold goblet, Empty lantern |
| Seaweed `resources:seaweed` | Dried seaweed, Compost from seaweed | Dried seaweed |
| Weeds `plants:weeds` | Compost from weeds, Fibre from weeds | — |
| Tallow candle `tools:tallow_candle` | Empty pumpkin lantern, Empty ice lantern, Pumpkin lantern, Floating lanterns, Ice lantern, Pallasite lamp, Sky lanterns, Round sky lanterns, Box sky lanterns, Candlestick | Pumpkin lantern, Ice lantern, Sky lantern, Round sky lantern, Box sky lantern, Floating lantern, Candlestick, Pallasite lamp, Empty pumpkin lantern, Empty ice lantern, Fallen lantern |
| Pumpkin `plants:pumpkin` | Baked pumpkin, Pumpkin lantern, Pumpkin scarecrow | Baked pumpkin, Pumpkin lantern, Pumpkin scarecrow, Empty pumpkin lantern |
| Glass `materials:glass` | Glass bottle, Glass jar, Greenhouse, Lantern, Pallasite lamp, Fish bowl, Aquarium, Large aquarium, Grandfather clock, Glass mirror, Compass, Sulphur lantern, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | Glass jar, Greenhouse, Fish bowl, Aquarium, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Lantern, Large aquarium, Compass, Pallasite lamp, Sulphur lantern, Grandfather clock, Fireflies in a jar, Empty lantern, Empty sulphur lantern, Mushroom lamp |
| Iron ingot `materials:iron_bar` | Cart, Saddle, Steel ingot, Anvil, Iron hoe, Long rope, Iron chair, Iron bed, Safe, Dutch stove, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can | Cart, Saddle, Steel ingot, Anvil, Long rope, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Compass, Ruby, Obsidian, Mammoth tusk, Gold block, Platinum block, Silver block, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Pearl ring, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Sulphur lantern, Golden root tea, Empty soapstone lamp, Empty sulphur lantern, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Steel ingot `materials:steel_bar` | Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword | Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ruby, Obsidian, Mammoth tusk, Ruby diadem, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch |
| Gold ingot `materials:gold_bar` | Gold block, Topaz bracelet, Emerald ring, Ruby diadem, Gold ring, Gold circlet, Gold goblet | Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem |
| Silver ingot `materials:silver_bar` | Silver block, Amethyst pendant, Silver mirror, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring | Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant |
| Tar `materials:tar` | Rowing boat, Drip barrel, Fire arrows, Big fishing net, Lantern, Canoe, Tar torch, Tarred cloak | Rowing boat, Drip barrel, Fire arrow, Big fishing net, Lantern, Tar torch, Tarred cloak, Canoe, Empty lantern |
| Raw pot `tools:raw_pot` | Clay pot, Jug, Mugs | Clay pot, Jug, Mugs, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Tar, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Syrniki, Healing balm, Golden root tea, Wilted flowers, Cheese, Beer, Composite bow, Rowing boat, Drip barrel, Fire arrow, Big fishing net, Lantern, Tar torch, Tarred cloak, Canoe, Aged cheese, Green roof tiles, Empty lantern, Cheese flatbread |
| Clay pot `tools:pot` | Vase with a bouquet, Vase of flowers, Smoker | Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Tar, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Syrniki, Healing balm, Golden root tea, Wilted flowers, Cheese, Beer, Composite bow, Rowing boat, Drip barrel, Fire arrow, Big fishing net, Lantern, Tar torch, Tarred cloak, Canoe, Aged cheese, Green roof tiles, Empty lantern, Cheese flatbread |
| Bronze ingot `materials:bronze_bar` | Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Grandfather clock, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword | Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Grandfather clock, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Platinum ingot, Silver ingot, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Steel ingot, Anvil, Long rope, Dutch stove, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Compass, Ruby, Obsidian, Mammoth tusk, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Sulphur lantern, Golden root tea, Empty soapstone lamp, Empty sulphur lantern, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Rocking chair, Canopy bed, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Red planks `tools:mahogany_planks` | Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet | Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Rubber `tools:rubber` | Rubber boots, Ball | Ball, Rubber boots |
| Hare fluff `animals:rabbit_fluff` | Wool yarn, Wool yarn on the spinning wheel | Wool yarn, Poncho, Wool sweater, Knitted hat, Wool scarf |
| Sheep's wool `animals:sheep_wool` | Wool yarn, Wool yarn on the spinning wheel, Felt boots | Felt boots |
| Goat down `animals:goat_down` | Wool yarn, Wool yarn on the spinning wheel, Down shawl | Down shawl |
| Wool yarn `animals:wool_yarn` | Cloth from yarn, Poncho, Wool sweater, Knitted hat, Wool scarf | Poncho, Wool sweater, Knitted hat, Wool scarf |
| Flax stems `plants:flax_stalks` | Linen thread, Linen thread on the spinning wheel | Linen thread |
| Wild flowers `plants:wild_flowers` | Bouquet, Wreath of wild flowers, Hanging basket of wild flowers, Ambergris perfume | Bouquet, Wreath of wild flowers, Hanging basket of wild flowers, Ambergris perfume, Vase of flowers, Wilted flowers |
| Seed `plants:grain` | Flour, Flour on the quern, Milk porridge, Beer wort | Flour, Milk porridge, Beer wort, Beer, Flatbread, Poppy-seed roll, Honey gingerbread, Pancakes, Syrniki, Bread in a bowl, Flatbread with roe, Kvass wort, Cheese flatbread, Kvass |
| Flour `plants:flour` | Flatbread, Poppy-seed roll, Honey gingerbread, Pancakes, Syrniki | Flatbread, Poppy-seed roll, Honey gingerbread, Pancakes, Syrniki, Bread in a bowl, Flatbread with roe, Kvass wort, Cheese flatbread, Kvass |
| Flatbread `plants:flatbread` | Bread in a bowl, Flatbread with roe, Cheese flatbread, Kvass wort | Bread in a bowl, Flatbread with roe, Kvass wort, Cheese flatbread, Kvass |
| Evening primrose flowers `plants:evening_primrose` | Primrose tea, Flower wreath, Framed flower, Vase of flowers, Yellow dye | Flower wreath, Framed flower, Primrose tea, Yellow dye |
| Sunflower seeds `plants:sunflower_seeds` | Roasted seeds, Sunflower oil | Roasted seeds, Sunflower oil |
| Waterskin with water `tools:waterskin_full` | Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Boiled egg, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Kvass wort, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Golden root tea, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup | Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Waterskin with sea water `tools:waterskin_sea` | Waterskin with water (boil sea water), Waterskin with water (boil sea water in a pot) | — |
| Egg `animals:egg` | Boiled egg, Fried eggs, Mushroom omelette, Pancakes, Syrniki | Boiled egg, Fried eggs, Mushroom omelette, Pancakes, Syrniki |
| Ostrich's egg `animals:ostrich_egg` | Fried eggs (an ostrich's egg), Omelette (an ostrich's egg) | — |
| Clam `animals:clam` | Baked shellfish (clams), Shellfish chowder (clams) | Baked shellfish, Shellfish chowder |
| Pearl mussel `animals:mussel` | Baked shellfish (mussels), Shellfish chowder (mussels), Bait (from a mussel) | Pearl, Pearl necklace, Pearl ring |
| Pearl `animals:pearl` | Pearl necklace, Pearl ring | Pearl necklace, Pearl ring |
| Honey `plants:honey` | Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam | Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Mead |
| Beeswax `plants:beeswax` | Wax candle, Ambergris incense | Wax candle, Ambergris incense |
| Ambergris `animals:ambergris` | Ambergris incense, Ambergris perfume | Ambergris perfume, Ambergris incense |
| Cocoa beans `plants:cocoa_beans` | Hot cocoa, Chocolate, Cocoa with milk | Hot cocoa, Chocolate, Cocoa with milk |
| Milk `animals:milk` | Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk | Sour milk, Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Cottage cheese, Cheese, Aged cheese, Syrniki, Cheese flatbread |
| Sour milk `animals:sour_milk` | Butter from sour milk, Cottage cheese | Cottage cheese, Syrniki |
| Butter `animals:butter` | Roast with truffle, Fried eggs, Fried eggs (an ostrich's egg) | — |
| Yellow dye `plants:dye_yellow` | Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas | — |
| Red dye `plants:dye_red` | Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas | — |
| Blue dye `plants:dye_blue` | Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas | — |
| Vinegar `plants:vinegar` | Pickled mushrooms, Meat in vinegar, Fish in vinegar | Pickled mushrooms |
| Dried thyme `plants:dried_thyme` | Thyme tea, Herbal blend, Healing balm | Thyme tea, Herbal blend, Healing balm |
| Dried mint `plants:dried_mint` | Mint tea, Herbal blend | Mint tea, Herbal blend |
| Dried fireweed `plants:dried_fireweed` | Fireweed tea, Herbal blend | Fireweed tea, Herbal blend |
| Rose hip `plants:rosehip` | Dried berries, Berry pastila, Berry ice, Rose hip jam, Rosehip tea | Frosted rose hips, Rose hip jam, Rosehip tea |
| Frosted rose hips `plants:rosehip_frosted` | Dried berries, Berry pastila, Berry ice, Rose hip jam, Rosehip tea | — |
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
| Herringbone parquet | dig | Herringbone parquet | Ivory-handled axe, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Slanting parquet | dig | Slanting parquet | Ivory-handled axe, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Stepped parquet | dig | Stepped parquet | Ivory-handled axe, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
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
| Wattle | dig | Wattle | hands, Fishing rod, Insect net, Gold pan, Copper gold pan, Stone hoe, Copper hoe, Iron hoe, Ice pick, Ice auger, Winter rod, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled sword, Small fishing net, Fishing net, Big fishing net, Fish spear, Obsidian sword, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword, Watering can with water, Copper watering can with water, Iron watering can with water |
| Whitewashed stone | dig | Whitewashed stone | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Log | dig | Log | Ivory-handled axe, Stone axe, Copper axe, Bronze axe, Iron axe, Steel axe |
| Moss, Garden bed, Wet garden bed, Overgrowing burn, Mycelium, Old burn, Trodden path, Scorched ground | dig | Land | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Moss, Mycelium | mow | Land | hands, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe |
| Amethyst | dig | Amethyst | Ivory-handled pickaxe, Iron pickaxe, Steel pickaxe |
| Ash | dig | Volcanic ash | Ivory-handled shovel, Iron shovel, Steel shovel |
| Basalt | dig | Basalt | Ivory-handled pickaxe, Iron pickaxe, Steel pickaxe |
| Black sand | dig | Sand | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Clay | dig | Clay, Amber, Ochre | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Rock crystal | dig | Rock crystal | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Cut basalt | dig | Cut basalt | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Deep rock | dig | Stone, Obsidian | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Emerald | dig | Emerald | Ivory-handled pickaxe, Iron pickaxe, Steel pickaxe |
| Ice | dig | Ice, Mammoth tusk | Ivory-handled pickaxe, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe |
| Meteorite, Hot meteorite | dig | Meteoric iron | Ivory-handled pickaxe, Iron pickaxe, Steel pickaxe |
| Peat | dig | Peat, Amber | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Ruby | dig | Ruby | Ivory-handled pickaxe, Steel pickaxe |
| Salt | dig | Salt | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Sand | dig | Sand, Flint, Amber, Seashell, Ochre, Murex snail | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Scree | dig | Stone, Flint | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Snow | dig | Snow | hands, Ivory-handled pickaxe, Ivory-handled shovel, Stone pickaxe, Wooden pickaxe, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel |
| Topaz | dig | Topaz | Ivory-handled pickaxe, Iron pickaxe, Steel pickaxe |
| Turquoise | dig | Turquoise | Ivory-handled pickaxe, Iron pickaxe, Steel pickaxe |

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
| Sea clams | mow | Clam | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Freshwater mussels | mow | Pearl mussel | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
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
| Amber on the bed | mow | Amber | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Seashell on the bed | mow | Seashell | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Tinwort, Tinwort | mow | Tinwort, Tinwort seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Ivy | mow | Ivy | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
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
| Seaweed | mow | Seaweed | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Soapstone lumps | dig | Soapstone | Ivory-handled pickaxe, Iron pickaxe, Steel pickaxe |
| Sulphur crust | dig | Sulphur | Ivory-handled pickaxe, Iron pickaxe, Steel pickaxe |

## Stations

| Station | Class | Depth | Recipes | Also |
|---|---|---|---|---|
| Hands, no station | — | 0 | Dry bouquet, Cord, Coral beads, Coral pendant, Coral on a stand, Bandage, Snowball, Campfire, Feeder, Waterer, Haystack, Log wall, Wattle, Snowman, Kapok, Spruce wreath, Spruce garland, Big snare, Boundary post, Carved pole, Fence, Wicket, Gate, Woven hat, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Bait, Ladder, Pit cover, Sling, Pebbles, Bird snare, Torch, Live trap, Weather vane, Whetstone, Woven pouch, Wicker armchair, Folding screen, Workbench, Red roe (cut up a salmon with roe), Insect net, Raw meat (butcher a small carcass), Raw meat (butcher a carcass), Bird call, Raw meat (butcher a goose), Raw meat (butcher a moose), Salted meat, Salted fish, Raw meat (butcher a pig), Salted lard, Fibre from weeds, Grass bedding, Fur sleeping bag, Game board, Pack of cards, Treasure chest, Tallow candle, Pumpkin lantern, Canvas backpack, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Floating lanterns, Bottle for a message, Turquoise beads, Mushroom lamp, Gold pan, Stone hoe, Ice lantern, Ice swan, Ice deer, Ice mammoth, Berry ice, Ice pick, Winter rod, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Raft, Small fishing net, Fishing net, Big fishing net, Leather bag, Leather sling, Fish spear, Pillow, Door wreath, Feather bed, Kapok pillow, Swimming vest, Blank notes, Pipe, Flute, Flint knife, Bone needle, Water compass, Water compass (needle), Wooden pickaxe, Amber pendant, Wicker quiver, Hide quiver, Sap cup, Sap cup from a coconut, Wooden scythe, Wicker shield, Stone sickle, Sign, Signpost, Bone skates, Sky lanterns, Round sky lanterns, Box sky lanterns, Snowshoes, Soapstone lamp, Flint spear, Wool yarn, Linen thread, Thread (of silk), Sulphur torch, Wooden sword, Bouquet, Wreath of wild flowers, Vase with a bouquet, Flour, Salted roe, Flatbread with roe, Bait (from red roe), Flower wreath, Vase of flowers, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Tar torch, Hide tent, Canvas tent, Waterskin, Nest, Wicker coop, Raw meat (butcher an ostrich), Bait (from a mussel), Pearl necklace, Log hive, Smoker, Honey and wax, Wax candle, Mead wort, Ambergris incense, Ambergris perfume, Cocoa beans, Kvass wort, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine, Apple juice, Pickled mushrooms, Meat in vinegar, Fish in vinegar, Crayfish trap, Wind chime of shells | — |
| Campfire `core:campfire` | `campfire` | 0 | Roast mushrooms, Baked potato, Poultice, Roasted acorns, Roast fish, Roast meat, Goose with apples, Roast with truffle, Bone glue, Nettle salve, Sundew glue, Baked pumpkin, Rubber, Primrose tea, Roasted seeds, Waterskin with water (boil sea water), Boiled egg, Fried eggs, Mushroom omelette, Fried eggs (an ostrich's egg), Omelette (an ostrich's egg), Baked shellfish (clams), Baked shellfish (mussels), Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Milk porridge, Pancakes, Syrniki, Cheese flatbread, Cocoa with milk, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Healing balm, Golden root tea, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Waterskin with water (boil sea water in a pot), Boiled crayfish, Crayfish soup, Waterskin with water (melt snow in a pot) | burns: put out and lit with fuel |
| Waterer `animals:waterer` | `waterer` | 4 | — | — |
| Sunken rowing boat `tools:sunken_rowboat` | `sunken_rowboat` | 0 | — | — |
| Sunken fishing boat `tools:sunken_longboat` | `sunken_longboat` | 0 | — | — |
| Ribs of an old boat `tools:sunken_ribs` | `sunken_ribs` | 0 | — | — |
| Weather vane `tools:weather_vane` | `vane` | 5 | — | — |
| Workbench `tools:workbench` | `workbench` | 2 | Trophy board, Insect frame, Insect case, Cut basalt, Cut stone, Setts, Whitewashed stone, Wall flag, Team banner, Great banner, Big chest, Bloomery, Wooden bow, Arrows, Fletched arrows, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Door, Door 2×2, Door 2×3, Gate 3×3, Drying rack, Down jacket, Smokehouse, Plank of driftwood, Compost bin, Game table, Card table, Blank book, Pumpkin scarecrow, Composite bow, Bone-tipped arrows, Figurine shelf, Fireplace, Forge, Packs, Cart, Saddle, Saddlebags, Anvil, Bellows, Glass jar, Gold pan of planks, Copper gold pan, Rope with a grappling hook, Greenhouse, Hatch, Hatch 2×2, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Copper hoe, Ice auger, Tusk arch, Copper ring, Kiln, Rowing boat, Drip barrel, Fire arrows, Kite, Lantern, Long rope, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Hide rug, Hide on the wall, Brine tub, Stone bench, Stone table, Stone bed, Dutch stove, Bookcase, Wide bookcase, Wall shelf, Small mosaic tile, Mosaic tile, Large mosaic tile, White pebbles, Grey pebbles, Black pebbles, Red pebbles, Yellow pebbles, Teal pebbles, Green pebbles, Violet pebbles, Note board, Wall note board, Obsidian knife, Obsidian sword, Obsidian mirror, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Potter's wheel, Fish bowl, Aquarium, Large aquarium, Stone axe, Planks, Deck boards, Copper axe, Bronze axe, Bell, Drum, Gusli, Kalimba, Lyre, Bells, Copper knife, Bronze knife, Red planks, Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet, Bronze mirror, Silver mirror, Glass mirror, Music box, Copper needle, Bronze needle, Stone pickaxe, Copper pickaxe, Bronze pickaxe, Leather quiver, Rain barrel, Rain catcher, Rope arrow, Rubber boots, Ball, Scarecrow, Stone scythe, Copper scythe, Bronze scythe, Bronze shears, Wooden shield, Copper shield, Bronze shield, Wooden shovel, Copper shovel, Bronze shovel, Copper sickle, Wall board, Soapstone stove, Bronze spear, Spinning wheel, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Felt boots, Stone statue, Sulphur lantern, Sundial, Stone sword, Copper sword, Bronze sword, Bread in a bowl, Framed flower, Hand quern, Tarred cloak, Straw target, Straw dummy, Watering can, Copper watering can, Plank coop, Frame hive, Churn, Cheese press, Dye vat, Slate, Black pebbles, Fermenting barrel, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line post, Zip line trestle, Zip line gate, Zip line rope | tools are mended here |
| Wall flag `tools:banner_small` | `banner_small` | 7 | — | — |
| Team banner `tools:banner` | `banner` | 7 | — | — |
| Great banner `tools:banner_large` | `banner_large` | 7 | — | — |
| Bloomery `tools:bloomery` | `bloomery` | 5 | Bloom, Steel ingot | burns: put out and lit with fuel |
| Drying rack `tools:drying_rack` | `drying_rack` | 3 | Jerky, Leather, Paper, Dried berries, Dried mushrooms, Apple pastila, Berry pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Dried thyme, Dried mint, Dried fireweed | — |
| Smokehouse `animals:smokehouse` | `smokehouse` | 5 | Smoked meat, Smoked fish, Smoked lard | burns: put out and lit with fuel |
| Compost bin `plants:compost_bin` | `compost_bin` | 5 | Compost from rot, Compost from seaweed, Compost from grass, Compost from manure, Compost from weeds | — |
| Pumpkin scarecrow `plants:pumpkin_scarecrow` | `pumpkin_scarecrow` | 7 | — | — |
| Fireplace `tools:fireplace` | `fireplace` | 5 | — | burns: put out and lit with fuel; stands in for: Campfire |
| Forge `tools:forge` | `forge` | 5 | Copper ingot, Glass, Iron ingot, Tin ingot, Glass bottle, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Bronze ingot | burns: put out and lit with fuel |
| Anvil `tools:anvil` | `anvil` | 13 | Gold block, Platinum block, Silver block, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Iron hoe, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Iron chair, Iron bed, Safe, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Compass, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shears, Steel shears, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Iron watering can, Pearl ring | — |
| Bellows `tools:bellows` | `bellows` | 5 | — | — |
| Greenhouse `tools:greenhouse` | `greenhouse` | 7 | — | — |
| Kiln `tools:kiln` | `kiln` | 3 | Brick, Charcoal, Tar, Clay pot, Crucible, Oil lamp, Jug, Mugs, Flatbread, Poppy-seed roll, Honey gingerbread, Roof tiles, Green roof tiles | burns: put out and lit with fuel |
| Drip barrel `tools:drip_barrel` | `drip_barrel` | 9 | — | — |
| Loom `tools:loom` | `loom` | 5 | Coarse cloth, Rug, Cloth from yarn, Linen cloth, Little rug, Wide rug, Large rug, Runner rug | — |
| Dutch stove `tools:brick_stove` | `brick_stove` | 13 | — | burns: put out and lit with fuel |
| Potter's wheel `tools:potters_wheel` | `potters_wheel` | 5 | Raw pot, Raw crucible, Raw oil lamp | — |
| Bell `tools:bell` | `bell` | 10 | — | — |
| Rain barrel `tools:rain_barrel` | `rain_barrel` | 5 | — | — |
| Rain catcher `tools:rain_catcher` | `rain_catcher` | 5 | — | — |
| Rope arrow `tools:rope_arrow_stuck` | `rope_arrow_stuck` | 4 | — | — |
| Scarecrow `tools:scarecrow` | `scarecrow` | 7 | — | — |
| Soapstone stove `tools:soapstone_stove` | `soapstone_stove` | 15 | — | burns: put out and lit with fuel |
| Spinning wheel `tools:spinning_wheel` | `spinning_wheel` | 5 | Wool yarn on the spinning wheel, Linen thread on the spinning wheel | — |
| Sundial `tools:sundial` | `sundial` | 7 | — | — |
| Hand quern `plants:quern` | `quern` | 5 | Flour on the quern, Acorn flour, Sunflower oil | — |
| Straw target `tools:straw_target` | `target` | 5 | — | — |
| Straw dummy `tools:straw_dummy` | `dummy` | 4 | — | — |
| Churn `animals:churn` | `churn` | 5 | Butter, Butter from sour milk | — |
| Dye vat `plants:dye_vat` | `dye_vat` | 6 | — | — |
| Well `tools:well` | `well` | 5 | — | — |
| Wind chime `tools:wind_chime` | `chime` | 2 | — | — |
| Zip line post `tools:zip_post` | `zip_post` | 4 | — | — |
| Zip line trestle `tools:zip_trestle` | `zip_trestle` | 4 | — | — |
| Zip line gate `tools:zip_gate` | `zip_gate` | 5 | — | — |

## Chains

What each thing made comes of, by the ways that give it its depth: raw, what the world and the start give;
intermediate, things made on the way; stations and tools, those this way cannot do without.

| Thing made | Depth | Raw | Intermediate | Stations | Tools |
|---|---|---|---|---|---|
| Baked shellfish `animals:baked_clams` | 1 | Clam, Branch | — | — | — |
| Bone `animals:bone` | 1 | Small carcass | — | — | — |
| Wicker coop `animals:coop_hut` | 1 | Branch, Fiber | — | — | — |
| Goose with apples `animals:goose_with_apples` | 1 | Goose carcass, Apple | — | — | — |
| Hide `animals:hide` | 1 | Small carcass | — | — | — |
| Pearl `animals:pearl` | 1 | Pearl mussel, Branch | — | — | — |
| Raw meat `animals:raw_meat` | 1 | Small carcass | — | — | — |
| Wool yarn `animals:wool_yarn` | 1 | Hare fluff | — | — | — |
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
| Snowball `resources:snowball` | 1 | Snow | — | — | — |
| Woven hat `tools:fiber_hat` | 1 | Fiber | — | — | — |
| Pit cover `tools:pit_cover` | 1 | Branch, Fiber | — | — | — |
| Pebbles `tools:sling_stone` | 1 | Stone | — | — | — |
| Torch `tools:torch` | 1 | Branch, Fiber | — | — | — |
| Whetstone `tools:whetstone` | 1 | Stone, Sand | — | — | — |
| Insect net `animals:cord_net` | 2 | Branch, Fiber | Cord | — | — |
| Roast meat `animals:roasted_meat` | 2 | Branch, Small carcass | Raw meat | — | — |
| Salted meat `animals:salted_meat` | 2 | Salt, Small carcass | Raw meat | — | — |
| Hanging basket of wild flowers `plants:hanging_basket` | 2 | Branch, Moss, Wild flowers, Fiber | Cord | — | — |
| Hanging basket of blue flowers `plants:hanging_basket_blue` | 2 | Branch, Moss, Blue flower seeds, Fiber | Cord | — | — |
| Hanging basket of orange flowers `plants:hanging_basket_orange` | 2 | Branch, Moss, Orange flower seeds, Fiber | Cord | — | — |
| Hanging basket of pink flowers `plants:hanging_basket_pink` | 2 | Branch, Moss, Pink flower seeds, Fiber | Cord | — | — |
| Hanging basket of red flowers `plants:hanging_basket_red` | 2 | Branch, Moss, Red flower seeds, Fiber | Cord | — | — |
| Hanging basket of violet flowers `plants:hanging_basket_violet` | 2 | Branch, Moss, Violet flower seeds, Fiber | Cord | — | — |
| Hanging basket of white flowers `plants:hanging_basket_white` | 2 | Branch, Moss, White flower seeds, Fiber | Cord | — | — |
| Hanging basket of yellow flowers `plants:hanging_basket_yellow` | 2 | Branch, Moss, Yellow flower seeds, Fiber | Cord | — | — |
| Poultice `plants:poultice` | 2 | Moss, Fiber | Bandage | — | — |
| Spruce garland `plants:spruce_garland` | 2 | Branch, Cone, Rowan, Fiber | Cord | — | — |
| Spruce wreath `plants:spruce_wreath` | 2 | Branch, Cone, Rowan, Fiber | Cord | — | — |
| Bast shoes `tools:bast_shoes` | 2 | Fiber | Cord | — | — |
| Big snare `tools:big_snare` | 2 | Branch, Fiber | Cord | — | — |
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
| Small fishing net `tools:small_fishing_net` | 2 | Stone, Fiber | Cord | — | — |
| Bird snare `tools:snare` | 2 | Branch, Fiber | Cord | — | — |
| Snowshoes `tools:snowshoes` | 2 | Branch, Small carcass, Fiber | Hide, Cord | — | — |
| Stone hoe `tools:stone_hoe` | 2 | Flint, Branch, Fiber | Cord | — | — |
| Stone sickle `tools:stone_sickle` | 2 | Flint, Branch, Fiber | Cord | — | — |
| Straw hat `tools:straw_hat` | 2 | Fiber | Cord | — | — |
| Live trap `tools:trap` | 2 | Branch, Fiber | Cord | — | — |
| Woven pouch `tools:wicker_bag` | 2 | Fiber | Cord | — | — |
| Wicker quiver `tools:wicker_quiver` | 2 | Fiber | Cord | — | — |
| Wicker shield `tools:wicker_shield` | 2 | Branch, Fiber | Cord | — | — |
| Wicket `tools:wicket` | 2 | Branch, Fiber | Cord | — | — |
| Wind chime `tools:wind_chime` | 2 | Seashell, Driftwood, Fiber | Cord | — | — |
| Winter rod `tools:winter_rod` | 2 | Branch, Flint, Fiber | Cord | — | — |
| Wooden pickaxe `tools:wooden_pickaxe` | 2 | Branch, Fiber | Cord | — | — |
| Wooden scythe `tools:wooden_scythe` | 2 | Branch, Fiber | Cord | — | — |
| Wooden sword `tools:wooden_sword` | 2 | Branch, Fiber | Cord | — | — |
| Workbench `tools:workbench` | 2 | Branch, Fiber | Cord | — | — |
| Bird call `animals:bird_call` | 3 | Branch, Fiber, Flint | Cord | — | Flint knife |
| Fat `animals:fat` | 3 | Carcass, Flint, Branch, Fiber | Cord | — | Flint knife |
| Felt boots `animals:felt_boots` | 3 | Sheep's wool, Branch, Fiber | Cord | Workbench | — |
| Lard `animals:lard` | 3 | Pig carcass, Flint, Branch, Fiber | Cord | — | Flint knife |
| Pearl necklace `animals:pearl_necklace` | 3 | Pearl mussel, Branch, Fiber, Flint | Pearl, Cord | — | Flint knife |
| Roast fish `animals:roasted_fish` | 3 | Branch, Blind fish, Flint, Fiber | Cord | — | Fishing rod |
| Red roe `animals:salmon_roe` | 3 | Sockeye with roe, Flint, Branch, Fiber | Cord | — | Flint knife, Fishing rod |
| Salted fish `animals:salted_fish` | 3 | Salt, Blind fish, Branch, Flint, Fiber | Cord | — | Fishing rod |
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
| Flute `tools:flute` | 3 | Branch, Fiber, Flint | Cord | — | Flint knife |
| Grey pebbles `tools:grey_pebbles` | 3 | Stone, Branch, Fiber | Cord | Workbench | Wooden pickaxe |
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
| White pebbles `tools:white_pebbles` | 3 | Chalk, Branch, Fiber | Cord | Workbench | Wooden pickaxe |
| Yellow pebbles `tools:yellow_pebbles` | 3 | Ochre, Branch, Fiber | Cord | Workbench | Wooden pickaxe |
| Ambergris perfume `animals:ambergris_perfume` | 4 | Ambergris, Wild flowers, Carcass, Flint, Branch, Fiber | Fat, Cord | — | Flint knife |
| Down shawl `animals:down_shawl` | 4 | Goat down, Branch, Fiber, Small carcass, Flint | Cord, Bone | Workbench | Bone needle, Flint knife |
| Haystack `animals:haystack` | 4 | Branch, Fiber, Flint | Cord | Workbench | Stone axe |
| Jerky `animals:jerky` | 4 | Small carcass, Branch, Fiber | Raw meat, Cord | Drying rack, Workbench | — |
| Poncho `animals:poncho` | 4 | Hare fluff, Branch, Fiber, Small carcass, Flint | Wool yarn, Cord, Bone | Workbench | Bone needle, Flint knife |
| Salted lard `animals:salted_lard` | 4 | Salt, Pig carcass, Flint, Branch, Fiber | Lard, Cord | — | Flint knife |
| Salted roe `animals:salted_roe` | 4 | Salt, Sockeye with roe, Flint, Branch, Fiber | Red roe, Cord | — | Flint knife, Fishing rod |
| Waterer `animals:waterer` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe |
| Knitted hat `animals:wool_hat` | 4 | Hare fluff, Branch, Fiber, Small carcass, Flint | Wool yarn, Cord, Bone | Workbench | Bone needle, Flint knife |
| Wool scarf `animals:wool_scarf` | 4 | Hare fluff, Branch, Fiber, Small carcass, Flint | Wool yarn, Cord, Bone | Workbench | Bone needle, Flint knife |
| Wool sweater `animals:wool_sweater` | 4 | Hare fluff, Branch, Fiber, Small carcass, Flint | Wool yarn, Cord, Bone | Workbench | Bone needle, Flint knife |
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
| Black pebbles `tools:black_pebbles` | 4 | Stone, Branch, Fiber | Slate, Cord | Workbench | Wooden pickaxe |
| Boundary post `tools:boundary_post` | 4 | Log, Branch, Fiber, Flint | Cord | Workbench | Stone axe |
| Carved pole `tools:carved_pole` | 4 | Log, Flint, Branch, Fiber | Cord | Workbench | Stone axe, Flint knife |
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
| Hide quiver `tools:hide_quiver` | 4 | Small carcass, Fiber, Flint, Branch | Hide, Cord, Bone | — | Bone needle, Flint knife |
| Mosaic tile `tools:mosaic` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Large mosaic tile `tools:mosaic_large` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Small mosaic tile `tools:mosaic_small` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Raft `tools:raft` | 4 | Log, Fiber, Flint, Branch | Cord | Workbench | Stone axe |
| Rope arrow `tools:rope_arrow` | 4 | Flint, Branch, Fiber | Arrow, Cord | Workbench | — |
| Rubber `tools:rubber` | 4 | Rubber tree sap, Coconut, Flint, Branch, Fiber | Cord | Sap cup | Flint knife |
| Stone bench `tools:stone_bench` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Stone statue `tools:stone_statue` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Stone table `tools:stone_table` | 4 | Stone, Branch, Fiber | Cut stone, Cord | Workbench | Wooden pickaxe |
| Straw dummy `tools:straw_dummy` | 4 | Log, Fiber, Flint, Branch | Cord | Workbench | Stone axe |
| Tallow candle `tools:tallow_candle` | 4 | Fiber, Carcass, Flint, Branch | Fat, Cord | — | Flint knife |
| Tooth necklace `tools:tooth_necklace` | 4 | Carcass, Fiber, Flint, Branch | Tooth, Cord | — | Flint knife |
| Water compass `tools:water_compass` | 4 | Lodestone, Log, Branch, Flint, Fiber | Cord | Workbench | Wooden pickaxe, Stone axe, Flint knife |
| Zip line post `tools:zip_post` | 4 | Log, Stone, Fiber, Flint, Branch | Cord | Workbench | Stone axe |
| Zip line trestle `tools:zip_trestle` | 4 | Log, Fiber, Flint, Branch | Cord | Workbench | Stone axe |
| Cheese press `animals:cheese_press` | 5 | Stone, Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Churn `animals:churn` | 5 | Branch, Driftwood, Fiber, Flint | Planks, Cord | Workbench | Stone axe |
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
| Treasure chest `tools:cache_box` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Paper, Cord | Workbench, Drying rack | Stone axe |
| Pack of cards `tools:card_deck` | 5 | Fiber, Flint, Branch | Paper, Cord | Drying rack, Workbench | Flint knife |
| Carved door “Lozenges” `tools:carved_door_rhomb` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Flint knife, Stone axe |
| Carved door 2×2 “Lozenges” `tools:carved_door_rhomb_2x2` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Flint knife, Stone axe |
| Carved door “Sun” `tools:carved_door_sun` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Flint knife, Stone axe |
| Carved door 2×2 “Sun” `tools:carved_door_sun_2x2` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Flint knife, Stone axe |
| Carved door “Branch” `tools:carved_door_vine` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Flint knife, Stone axe |
| Carved door 2×2 “Branch” `tools:carved_door_vine_2x2` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Flint knife, Stone axe |
| Carved shutters “Lozenges” `tools:carved_shutters_rhomb` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Flint knife, Stone axe |
| Carved shutters “Sun” `tools:carved_shutters_sun` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Flint knife, Stone axe |
| Carved shutters “Branch” `tools:carved_shutters_vine` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Flint knife, Stone axe |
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
| Game board `tools:game_board` | 5 | Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Flint knife, Stone axe |
| Game table `tools:game_table` | 5 | Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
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
| Lyre `tools:lyre` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Moccasins `tools:moccasins` | 5 | Fiber, Branch, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Note board `tools:note_board` | 5 | Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Wall board `tools:notice_board` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Potter's wheel `tools:potters_wheel` | 5 | Stone, Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Rain barrel `tools:rain_barrel` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Rain catcher `tools:rain_catcher` | 5 | Branch, Fiber, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat | Workbench, Drying rack | Flint knife |
| Red pebbles `tools:red_pebbles` | 5 | Clay, Branch, Stone, Fiber | Brick, Cord | Workbench, Kiln | Wooden pickaxe |
| Ball `tools:rubber_ball` | 5 | Rubber tree sap, Branch, Fiber, Coconut, Flint | Rubber, Cord | Workbench, Sap cup | Flint knife |
| Sandals `tools:sandals` | 5 | Fiber, Branch, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Sign `tools:sign` | 5 | Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Signpost `tools:signpost` | 5 | Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Sky lantern `tools:sky_lantern` | 5 | Branch, Fiber, Carcass, Flint | Paper, Tallow candle, Fat, Cord | Drying rack, Workbench | Flint knife |
| Box sky lantern `tools:sky_lantern_box` | 5 | Branch, Fiber, Carcass, Flint | Paper, Tallow candle, Fat, Cord | Drying rack, Workbench | Flint knife |
| Round sky lantern `tools:sky_lantern_round` | 5 | Branch, Fiber, Carcass, Flint | Paper, Tallow candle, Fat, Cord | Drying rack, Workbench | Flint knife |
| Spinning wheel `tools:spinning_wheel` | 5 | Branch, Driftwood, Fiber, Flint | Planks, Cord | Workbench | Stone axe |
| Stool `tools:stool` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Straw target `tools:straw_target` | 5 | Fiber, Driftwood, Branch, Flint | Cord, Planks | Workbench | Stone axe |
| Table `tools:table` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Bread in a bowl `tools:table_bread` | 5 | Driftwood, Branch, Seed, Flint, Stone, Clay, Fiber | Planks, Flatbread, Flour, Cord | Workbench, Kiln | Stone axe |
| Box for travellers `tools:travel_box` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Wall note board `tools:wall_note_board` | 5 | Driftwood, Branch, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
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
| Wooden shield `tools:wooden_shield` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Wooden shovel `tools:wooden_shovel` | 5 | Branch, Driftwood, Flint, Fiber | Planks, Cord | Workbench | Stone axe |
| Zip line gate `tools:zip_gate` | 5 | Log, Driftwood, Fiber, Flint, Branch | Planks, Cord | Workbench | Stone axe |
| Butter `animals:butter` | 6 | Milk, Branch, Driftwood, Fiber, Flint | Bucket, Planks, Cord | Churn, Workbench | Stone axe |
| Smoked fish `animals:smoked_fish` | 6 | Blind fish, Stone, Clay, Branch, Flint, Driftwood, Fiber | Planks, Cord | Smokehouse, Workbench | Fishing rod, Stone axe |
| Smoked lard `animals:smoked_lard` | 6 | Pig carcass, Stone, Clay, Flint, Branch, Driftwood, Fiber | Lard, Planks, Cord | Smokehouse, Workbench | Flint knife, Stone axe |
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
| Down jacket `animals:down_jacket` | 7 | Goose down, Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Ambergris incense `animals:incense` | 7 | Ambergris, Honeycomb, Log, Driftwood, Fiber, Flint, Branch | Beeswax, Planks, Cord | Log hive, Workbench | Stone axe |
| Packs `animals:packs` | 7 | Fiber, Branch, Small carcass, Carcass, Flint, Driftwood | Leather, Cloth, Cord, Hide, Fat, Bone, Planks | Workbench, Drying rack, Loom | Bone needle, Flint knife, Stone axe |
| Saddlebags `animals:saddlebags` | 7 | Fiber, Branch, Small carcass, Carcass, Flint, Driftwood | Leather, Cloth, Cord, Hide, Fat, Bone, Planks | Workbench, Drying rack, Loom | Bone needle, Flint knife, Stone axe |
| Crucible `materials:crucible` | 7 | Clay, Sand, Stone, Branch, Driftwood, Fiber, Flint | Raw crucible, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Honey gingerbread `plants:honey_gingerbread` | 7 | Seed, Honeycomb, Stone, Clay, Log, Branch, Driftwood, Fiber, Flint | Flour, Honey, Planks, Cord | Kiln, Log hive, Workbench | Stone axe |
| Mead wort `plants:mead_wort` | 7 | Waterskin with water, Honeycomb, Fiber, Log, Small carcass, Carcass, Driftwood, Branch, Flint | Honey, Waterskin, Leather, Cord, Hide, Fat, Planks, Bone | Log hive, Drying rack, Workbench | Bone needle, Stone axe, Flint knife |
| Pumpkin scarecrow `plants:pumpkin_scarecrow` | 7 | Fiber, Pumpkin, Driftwood, Branch, Flint | Planks, Cloth, Cord | Workbench, Loom | Stone axe |
| Wax candle `plants:wax_candle` | 7 | Fiber, Honeycomb, Log, Driftwood, Flint, Branch | Beeswax, Planks, Cord | Log hive, Workbench | Stone axe |
| Aquarium `tools:aquarium` | 7 | Sand, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Glass, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Bandana `tools:bandana` | 7 | Branch, Fiber, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Team banner `tools:banner` | 7 | Log, Fiber, Flint, Branch, Driftwood | Cloth, Cord, Planks | Workbench, Loom | Stone axe |
| Great banner `tools:banner_large` | 7 | Log, Fiber, Flint, Branch, Driftwood | Cloth, Cord, Planks | Workbench, Loom | Stone axe |
| Wall flag `tools:banner_small` | 7 | Driftwood, Fiber, Branch, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Blank book `tools:blank_book` | 7 | Fiber, Branch, Small carcass, Carcass, Flint, Driftwood | Paper, Leather, Cloth, Hide, Fat, Cord, Planks | Workbench, Drying rack, Loom | Flint knife, Stone axe |
| Canvas backpack `tools:canvas_backpack` | 7 | Fiber, Small carcass, Carcass, Branch, Flint, Driftwood | Cloth, Leather, Cord, Hide, Fat, Bone, Planks | Loom, Drying rack, Workbench | Bone needle, Flint knife, Stone axe |
| Broad canvas `tools:canvas_broad` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Huge canvas `tools:canvas_huge` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Large canvas `tools:canvas_large` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Tiny canvas `tools:canvas_mini` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Narrow canvas `tools:canvas_mini_tall` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Strip canvas `tools:canvas_mini_wide` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Small canvas `tools:canvas_small` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Tall canvas `tools:canvas_tall` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Full-length canvas `tools:canvas_upright` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Wide canvas `tools:canvas_wide` | 7 | Driftwood, Branch, Fiber, Flint | Cloth, Planks, Cord | Workbench, Loom | Stone axe |
| Card table `tools:card_table` | 7 | Branch, Driftwood, Fiber, Flint | Planks, Cloth, Cord | Workbench, Loom | Stone axe |
| Copper axe `tools:copper_axe` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper gold pan `tools:copper_gold_pan` | 7 | Copper ore, Branch, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper hoe `tools:copper_hoe` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper knife `tools:copper_knife` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper needle `tools:copper_needle` | 7 | Copper ore, Branch, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper pickaxe `tools:copper_pickaxe` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper ring `tools:copper_ring` | 7 | Copper ore, Branch, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper scythe `tools:copper_scythe` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper shield `tools:copper_shield` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper shovel `tools:copper_shovel` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper sickle `tools:copper_sickle` | 7 | Branch, Copper ore, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper sword `tools:copper_sword` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Copper watering can `tools:copper_watering_can` | 7 | Copper ore, Branch, Log, Stone, Clay, Fiber, Flint | Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Feather bed `tools:feather_bed` | 7 | Ceiba pod, Fiber, Branch, Small carcass, Flint, Driftwood | Kapok, Cloth, Cord, Bone, Planks | Loom, Workbench | Bone needle, Flint knife, Stone axe |
| Fish bowl `tools:fish_bowl` | 7 | Sand, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Glass, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Fishing net `tools:fishing_net` | 7 | Stone, Fiber, Branch, Driftwood, Flint | Cord, Cloth, Planks | Loom, Workbench | Stone axe |
| Floating lantern `tools:floating_lantern` | 7 | Branch, Fiber, Carcass, Driftwood, Flint | Cloth, Tallow candle, Cord, Fat, Planks | Loom, Workbench | Flint knife, Stone axe |
| Glass jar `tools:glow_lamp_empty` | 7 | Sand, Fiber, Branch, Log, Stone, Clay, Flint | Glass, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Stone axe |
| Rope with a grappling hook `tools:grapple` | 7 | Copper ore, Fiber, Branch, Log, Stone, Clay, Flint | Copper ingot, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Greenhouse `tools:greenhouse` | 7 | Sand, Driftwood, Fiber, Branch, Log, Stone, Clay, Flint | Glass, Planks, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Stone axe |
| Hood `tools:hood` | 7 | Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Ice auger `tools:ice_auger` | 7 | Copper ore, Driftwood, Branch, Log, Stone, Clay, Flint, Fiber | Copper ingot, Planks, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Kalimba `tools:kalimba` | 7 | Driftwood, Copper ore, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Copper ingot, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe, Wooden pickaxe |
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
| Wicker armchair `tools:wicker_chair` | 7 | Branch, Fiber, Driftwood, Flint | Cord, Cloth, Planks | Loom, Workbench | Stone axe |
| Folding screen `tools:wicker_screen` | 7 | Branch, Fiber, Driftwood, Flint | Cord, Cloth, Planks | Loom, Workbench | Stone axe |
| Window `tools:window` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 1×2 `tools:window_1x2` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 2×1 `tools:window_2x1` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 2×2 `tools:window_2x2` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Window 3×2 `tools:window_3x2` | 7 | Driftwood, Sand, Branch, Log, Flint, Stone, Clay, Fiber | Planks, Glass, Charcoal, Cord, Brick | Workbench, Forge, Kiln | Stone axe |
| Bed `tools:wooden_bed` | 7 | Driftwood, Branch, Fiber, Flint | Planks, Cloth, Cord | Workbench, Loom | Stone axe |
| Zip line rope `tools:zip_rope` | 7 | Copper ore, Driftwood, Fiber, Branch, Log, Stone, Clay, Flint | Copper ingot, Planks, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Wooden pickaxe, Stone axe |
| Boiled egg `animals:boiled_egg` | 8 | Egg, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Shellfish chowder `animals:clam_chowder` | 8 | Clam, Carrot, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Cottage cheese `animals:cottage_cheese` | 8 | Sour milk, Milk, Clay, Driftwood, Fiber, Stone, Branch, Flint | Bucket, Raw pot, Planks, Cord | Kiln, Workbench, Potter's wheel | Clay pot, Stone axe |
| Fish soup `animals:fish_soup` | 8 | Carrot, Waterskin with water, Blind fish, Branch, Flint, Fiber, Clay, Stone, Small carcass, Carcass, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Fishing rod, Bone needle, Flint knife, Stone axe |
| Fried eggs `animals:fried_eggs` | 8 | Egg, Carcass, Clay, Stone, Flint, Branch, Fiber, Driftwood | Fat, Raw pot, Cord, Planks | Kiln, Potter's wheel, Workbench | Clay pot, Flint knife, Stone axe |
| Meat stew `animals:meat_stew` | 8 | Turnip, Carrot, Waterskin with water, Small carcass, Fiber, Clay, Stone, Carcass, Branch, Flint, Driftwood | Raw meat, Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Cocoa with milk `animals:milk_cocoa` | 8 | Milk, Cocoa pod, Driftwood, Fiber, Clay, Branch, Stone, Flint | Cocoa beans, Bucket, Planks, Cord, Raw pot | Workbench, Kiln, Potter's wheel | Clay pot, Stone axe |
| Milk porridge `animals:milk_porridge` | 8 | Seed, Milk, Driftwood, Fiber, Clay, Branch, Stone, Flint | Bucket, Planks, Cord, Raw pot | Workbench, Kiln, Potter's wheel | Clay pot, Stone axe |
| Mushroom omelette `animals:omelette` | 8 | Egg, Mushroom, Clay, Stone, Branch, Driftwood, Fiber, Flint | Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Pancakes `animals:pancakes` | 8 | Milk, Egg, Seed, Driftwood, Fiber, Clay, Branch, Stone, Flint | Flour, Bucket, Planks, Cord, Raw pot | Workbench, Kiln, Potter's wheel | Clay pot, Stone axe |
| Roast with truffle `animals:truffle_roast` | 8 | Truffle, Small carcass, Carcass, Clay, Stone, Flint, Branch, Fiber, Driftwood | Raw meat, Fat, Raw pot, Cord, Planks | Kiln, Potter's wheel, Workbench | Clay pot, Flint knife, Stone axe |
| Young cheese `animals:young_cheese` | 8 | Milk, Salt, Driftwood, Fiber, Clay, Branch, Stone, Flint | Bucket, Planks, Cord, Raw pot | Workbench, Kiln, Potter's wheel | Clay pot, Stone axe |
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
| Red dye `plants:dye_red` | 8 | Madder root, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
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
| Boiled crayfish `tools:boiled_crayfish` | 8 | Crayfish, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Crayfish soup `tools:crayfish_soup` | 8 | Crayfish, Carrot, Waterskin with water, Fiber, Clay, Stone, Small carcass, Carcass, Branch, Flint, Driftwood | Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Drying rack, Potter's wheel, Workbench | Clay pot, Bone needle, Flint knife, Stone axe |
| Mushroom lamp `tools:glow_lamp` | 8 | Glowing mushroom, Sand, Fiber, Branch, Log, Stone, Clay, Flint | Glass jar, Glass, Cord, Charcoal, Brick | Workbench, Forge, Kiln | Stone axe |
| Vase of flowers `tools:table_vase` | 8 | Wild flowers, Fiber, Clay, Stone, Branch, Driftwood, Flint | Bouquet, Raw pot, Planks, Cord | Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Cheese flatbread `animals:cheese_flatbread` | 9 | Cheese, Milk, Salt, Seed, Stone, Clay, Driftwood, Fiber, Branch, Flint | Flatbread, Young cheese, Flour, Bucket, Planks, Cord, Raw pot | Cheese press, Kiln, Workbench, Potter's wheel | Clay pot, Stone axe |
| Syrniki `animals:syrniki` | 9 | Egg, Sour milk, Seed, Milk, Clay, Stone, Driftwood, Fiber, Branch, Flint | Cottage cheese, Flour, Raw pot, Bucket, Planks, Cord | Kiln, Potter's wheel, Workbench | Clay pot, Stone axe |
| Bronze ingot `materials:bronze_bar` | 9 | Copper ore, Tin ore, Log, Stone, Clay, Branch, Flint, Sand, Fiber, Driftwood | Copper ingot, Tin ingot, Charcoal, Brick, Raw crucible, Cord, Planks | Forge, Kiln, Workbench, Potter's wheel | Crucible, Wooden pickaxe, Copper pickaxe, Stone axe |
| Green roof tiles `materials:roof_green` | 9 | Clay, Nettle leaves, Waterskin with water, Stone, Branch, Fiber, Small carcass, Carcass, Flint, Driftwood | Roof tiles, Green dye, Waterskin, Leather, Cord, Raw pot, Hide, Fat, Bone, Planks | Kiln, Workbench, Drying rack, Potter's wheel | Clay pot, Bone needle, Flint knife, Stone axe |
| Healing balm `plants:healing_balm` | 9 | Moss, Nettle leaves, Thyme sprigs, Carcass, Branch, Clay, Stone, Flint, Fiber, Driftwood | Nettle salve, Dried thyme, Fat, Raw pot, Cord, Planks | Drying rack, Kiln, Workbench, Potter's wheel | Clay pot, Flint knife, Stone axe |
| Big fishing net `tools:big_fishing_net` | 9 | Stone, Fiber, Log, Flint, Branch, Clay, Driftwood | Cord, Tar, Raw pot, Planks | Kiln, Workbench, Potter's wheel | Stone axe, Clay pot |
| Rowing boat `tools:boat` | 9 | Driftwood, Log, Branch, Flint, Stone, Clay, Fiber | Planks, Tar, Cord, Raw pot | Workbench, Kiln, Potter's wheel | Stone axe, Clay pot |
| Composite bow `tools:composite_bow` | 9 | Small carcass, Branch, Driftwood, Fiber, Carcass, Flint, Clay, Stone | Bone, Bone glue, Leather, Planks, Cord, Hide, Fat, Raw pot | Workbench, Drying rack, Kiln, Potter's wheel | Wooden bow, Clay pot, Stone axe, Flint knife |
| Drip barrel `tools:drip_barrel` | 9 | Driftwood, Fiber, Log, Branch, Flint, Stone, Clay | Planks, Cord, Tar, Raw pot | Workbench, Kiln, Potter's wheel | Stone axe, Clay pot |
| Fire arrow `tools:fire_arrow` | 9 | Branch, Flint, Fiber, Log, Stone, Clay, Driftwood | Arrow, Cloth, Tar, Cord, Planks, Raw pot | Workbench, Loom, Kiln, Potter's wheel | Stone axe, Clay pot |
| Lantern `tools:lantern` | 9 | Sand, Copper ore, Log, Branch, Stone, Clay, Flint, Fiber, Driftwood | Glass, Copper ingot, Tar, Charcoal, Cord, Brick, Raw pot, Planks | Workbench, Forge, Kiln, Potter's wheel | Wooden pickaxe, Stone axe, Clay pot |
| Tar torch `tools:tar_torch` | 9 | Branch, Log, Fiber, Flint, Stone, Clay, Driftwood | Cloth, Tar, Cord, Planks, Raw pot | Loom, Kiln, Workbench, Potter's wheel | Stone axe, Clay pot |
| Tarred cloak `tools:tarred_cloak` | 9 | Log, Fiber, Branch, Flint, Stone, Clay, Small carcass, Driftwood | Cloth, Tar, Cord, Bone, Planks, Raw pot | Workbench, Loom, Kiln, Potter's wheel | Bone needle, Stone axe, Clay pot, Flint knife |
| Bell `tools:bell` | 10 | Driftwood, Fiber, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Sand | Bronze ingot, Planks, Cord, Copper ingot, Tin ingot, Charcoal, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bells `tools:bells` | 10 | Driftwood, Fiber, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Sand | Bronze ingot, Planks, Cord, Copper ingot, Tin ingot, Charcoal, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze axe `tools:bronze_axe` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze knife `tools:bronze_knife` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze needle `tools:bronze_needle` | 10 | Branch, Copper ore, Tin ore, Log, Stone, Clay, Fiber, Flint, Sand, Driftwood | Bronze ingot, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible, Planks | Workbench, Forge, Kiln, Potter's wheel | Crucible, Wooden pickaxe, Copper pickaxe, Stone axe |
| Bronze pickaxe `tools:bronze_pickaxe` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze scythe `tools:bronze_scythe` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze shears `tools:bronze_shears` | 10 | Branch, Copper ore, Tin ore, Log, Stone, Clay, Fiber, Flint, Sand, Driftwood | Bronze ingot, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible, Planks | Workbench, Forge, Kiln, Potter's wheel | Crucible, Wooden pickaxe, Copper pickaxe, Stone axe |
| Bronze shield `tools:bronze_shield` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze shovel `tools:bronze_shovel` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze spear `tools:bronze_spear` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Bronze sword `tools:bronze_sword` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Stone, Clay, Flint, Fiber, Sand | Bronze ingot, Planks, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Wooden pickaxe, Copper pickaxe |
| Large aquarium `tools:large_aquarium` | 10 | Sand, Driftwood, Branch, Log, Copper ore, Tin ore, Stone, Clay, Flint, Fiber | Glass, Planks, Bronze ingot, Charcoal, Copper ingot, Tin ingot, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Leather quiver `tools:leather_quiver` | 10 | Fiber, Branch, Small carcass, Carcass, Copper ore, Tin ore, Log, Stone, Clay, Flint, Sand, Driftwood | Leather, Cord, Bronze ingot, Hide, Fat, Copper ingot, Tin ingot, Charcoal, Bone, Brick, Raw crucible, Planks | Workbench, Drying rack, Forge, Kiln, Potter's wheel | Bone needle, Crucible, Flint knife, Wooden pickaxe, Copper pickaxe, Stone axe |
| Bronze mirror `tools:mirror_bronze` | 10 | Branch, Copper ore, Tin ore, Log, Stone, Clay, Fiber, Flint, Sand, Driftwood | Bronze ingot, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible, Planks | Workbench, Forge, Kiln, Potter's wheel | Crucible, Wooden pickaxe, Copper pickaxe, Stone axe |
| Music box `tools:music_box` | 10 | Driftwood, Branch, Copper ore, Tin ore, Log, Flint, Stone, Clay, Fiber, Sand | Planks, Bronze ingot, Copper ingot, Tin ingot, Charcoal, Cord, Brick, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Bloom `materials:iron_bloom` | 11 | Iron ore, Log, Clay, Stone, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Cord, Raw crucible | Bloomery, Kiln, Workbench, Forge, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Platinum ingot `materials:platinum_bar` | 11 | Platinum ore, Log, Stone, Clay, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Cord, Raw crucible | Forge, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Silver ingot `materials:silver_bar` | 11 | Silver ore, Log, Stone, Clay, Driftwood, Flint, Branch, Copper ore, Tin ore, Fiber, Sand | Charcoal, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Cord, Raw crucible | Forge, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron ingot `materials:iron_bar` | 12 | Iron ore, Log, Stone, Clay, Flint, Branch, Driftwood, Fiber, Copper ore, Tin ore, Sand | Bloom, Charcoal, Brick, Bronze ingot, Planks, Cord, Copper ingot, Tin ingot, Raw crucible | Forge, Bloomery, Kiln, Workbench, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Silver mirror `tools:mirror_silver` | 12 | Silver ore, Branch, Log, Stone, Clay, Fiber, Driftwood, Flint, Copper ore, Tin ore, Sand | Silver ingot, Charcoal, Cord, Bronze ingot, Planks, Brick, Copper ingot, Tin ingot, Raw crucible | Workbench, Forge, Kiln, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Cart `animals:cart` | 13 | Driftwood, Fiber, Branch, Flint, Iron ore, Log, Small carcass, Carcass, Stone, Clay, Copper ore, Tin ore, Sand | Planks, Iron ingot, Leather, Cord, Bloom, Charcoal, Hide, Fat, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Forge, Drying rack, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Flint knife, Crucible, Wooden pickaxe, Copper pickaxe |
| Saddle `animals:saddle` | 13 | Driftwood, Fiber, Branch, Small carcass, Carcass, Iron ore, Log, Flint, Stone, Clay, Copper ore, Tin ore, Sand | Leather, Planks, Iron ingot, Cord, Hide, Fat, Bloom, Charcoal, Bone, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Drying rack, Forge, Bloomery, Kiln, Potter's wheel | Bone needle, Stone axe, Flint knife, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Steel ingot `materials:steel_bar` | 13 | Log, Clay, Stone, Iron ore, Flint, Branch, Sand, Fiber, Driftwood, Copper ore, Tin ore | Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot | Bloomery, Forge, Kiln, Workbench, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Anvil `tools:anvil` | 13 | Log, Flint, Branch, Iron ore, Stone, Clay, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Bloom, Charcoal, Cord, Brick, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Workbench, Forge, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Dutch stove `tools:brick_stove` | 13 | Clay, Branch, Iron ore, Log, Stone, Fiber, Flint, Driftwood, Copper ore, Tin ore, Sand | Brick, Iron ingot, Bloom, Charcoal, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Workbench, Kiln, Forge, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Long rope `tools:long_rope` | 13 | Fiber, Branch, Iron ore, Log, Stone, Clay, Flint, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Cord, Bloom, Charcoal, Brick, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Workbench, Forge, Bloomery, Kiln, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Pearl ring `animals:pearl_ring` | 14 | Pearl mussel, Branch, Silver ore, Log, Stone, Clay, Flint, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Pearl, Silver ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Gold block `materials:gold_block` | 14 | Grains of gold, Log, Stone, Clay, Flint, Branch, Iron ore, Fiber, Driftwood, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Brick, Bloom, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Gold pan, Stone axe, Flint knife, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Platinum block `materials:platinum_block` | 14 | Platinum ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Platinum ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Silver block `materials:silver_block` | 14 | Silver ore, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Fiber, Copper ore, Tin ore, Sand | Silver ingot, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Cord, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Rock crystal pendant `tools:crystal_pendant` | 14 | Rock crystal, Silver ore, Fiber, Log, Stone, Clay, Flint, Branch, Driftwood, Iron ore, Copper ore, Tin ore, Sand | Silver ingot, Cord, Charcoal, Iron ingot, Bronze ingot, Planks, Brick, Bloom, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Gold circlet `tools:gold_circlet` | 14 | Rock crystal, Grains of gold, Log, Stone, Clay, Flint, Branch, Iron ore, Fiber, Driftwood, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Brick, Bloom, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Gold pan, Stone axe, Flint knife, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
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
| Iron shears `tools:iron_shears` | 14 | Log, Iron ore, Stone, Clay, Flint, Branch, Fiber, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Bloom, Charcoal, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Iron shield `tools:iron_shield` | 14 | Driftwood, Log, Iron ore, Stone, Clay, Branch, Flint, Fiber, Copper ore, Tin ore, Sand | Iron ingot, Planks, Bloom, Charcoal, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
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
| Steel shears `tools:steel_shears` | 14 | Log, Clay, Stone, Iron ore, Flint, Branch, Sand, Fiber, Driftwood, Copper ore, Tin ore | Steel ingot, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel shield `tools:steel_shield` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel shovel `tools:steel_shovel` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Steel sword `tools:steel_sword` | 14 | Driftwood, Log, Clay, Stone, Branch, Flint, Iron ore, Sand, Fiber, Copper ore, Tin ore | Steel ingot, Planks, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Cord, Bronze ingot, Copper ingot, Tin ingot | Anvil, Bloomery, Workbench, Forge, Kiln, Potter's wheel | Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Candlestick `tools:table_candle` | 14 | Fiber, Log, Iron ore, Carcass, Stone, Clay, Flint, Branch, Driftwood, Copper ore, Tin ore, Sand | Iron ingot, Tallow candle, Bloom, Charcoal, Fat, Brick, Cord, Bronze ingot, Planks, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Flint knife, Crucible, Wooden pickaxe, Copper pickaxe |
| Golden root tea `plants:golden_root_tea` | 15 | Golden root, Waterskin with water, Driftwood, Fiber, Clay, Log, Stone, Iron ore, Small carcass, Carcass, Branch, Flint, Copper ore, Tin ore, Sand | Waterskin, Iron ingot, Planks, Leather, Cord, Raw pot, Bloom, Charcoal, Hide, Fat, Bone, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Kiln, Forge, Workbench, Drying rack, Potter's wheel, Bloomery | Iron shovel, Clay pot, Bone needle, Stone axe, Flint knife, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Cut basalt `resources:cut_basalt` | 15 | Basalt, Branch, Driftwood, Fiber, Log, Iron ore, Stone, Clay, Flint, Copper ore, Tin ore, Sand | Iron ingot, Planks, Cord, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Wooden pickaxe, Stone axe, Bronze pickaxe, Crucible, Copper pickaxe |
| Amethyst pendant `tools:amethyst_pendant` | 15 | Amethyst, Silver ore, Fiber, Log, Driftwood, Stone, Clay, Flint, Branch, Iron ore, Copper ore, Tin ore, Sand | Silver ingot, Cord, Charcoal, Iron ingot, Planks, Bloom, Bronze ingot, Brick, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Iron pickaxe, Bronze pickaxe, Stone axe, Crucible, Wooden pickaxe, Copper pickaxe |
| Compass `tools:compass` | 15 | Copper ore, Sand, Log, Branch, Stone, Clay, Iron ore, Flint, Fiber, Driftwood, Tin ore | Copper ingot, Glass, Iron ingot, Charcoal, Bloom, Cord, Brick, Bronze ingot, Planks, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Iron needle, Wooden pickaxe, Stone axe, Bronze pickaxe, Crucible, Copper pickaxe |
| Emerald ring `tools:emerald_ring` | 15 | Emerald, Grains of gold, Log, Driftwood, Stone, Clay, Flint, Branch, Iron ore, Fiber, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Planks, Bloom, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Iron pickaxe, Gold pan, Stone axe, Flint knife, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Green pebbles `tools:green_pebbles` | 15 | Soapstone, Branch, Driftwood, Fiber, Log, Iron ore, Stone, Clay, Flint, Copper ore, Tin ore, Sand | Iron ingot, Planks, Cord, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Wooden pickaxe, Stone axe, Bronze pickaxe, Crucible, Copper pickaxe |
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
| Pallasite lamp `tools:pallasite_lamp` | 15 | Meteoric iron, Sand, Fiber, Log, Carcass, Driftwood, Stone, Clay, Flint, Branch, Iron ore, Copper ore, Tin ore | Glass, Tallow candle, Charcoal, Fat, Iron ingot, Planks, Bloom, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Iron pickaxe, Stone axe, Flint knife, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Ruby diadem `tools:ruby_diadem` | 15 | Ruby, Grains of gold, Log, Driftwood, Stone, Clay, Flint, Branch, Iron ore, Fiber, Sand, Copper ore, Tin ore | Gold ingot, Charcoal, Steel ingot, Planks, Iron ingot, Brick, Bloom, Cord, Raw crucible, Bronze ingot, Copper ingot, Tin ingot | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Steel pickaxe, Gold pan, Stone axe, Crucible, Flint knife, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Singing bowl `tools:singing_bowl` | 15 | Meteoric iron, Log, Fiber, Driftwood, Branch, Flint, Iron ore, Stone, Clay, Copper ore, Tin ore, Sand | Cloth, Cord, Iron ingot, Planks, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Loom, Workbench, Forge, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Sky iron knife `tools:sky_knife` | 15 | Meteoric iron, Driftwood, Log, Branch, Flint, Iron ore, Fiber, Stone, Clay, Copper ore, Tin ore, Sand | Planks, Iron ingot, Bloom, Charcoal, Cord, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Workbench, Forge, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Piece of the sky `tools:sky_shard` | 15 | Meteoric iron, Driftwood, Log, Branch, Flint, Iron ore, Fiber, Stone, Clay, Copper ore, Tin ore, Sand | Planks, Iron ingot, Bloom, Charcoal, Cord, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Workbench, Forge, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Soapstone lamp `tools:soapstone_lamp` | 15 | Soapstone, Carcass, Flint, Branch, Driftwood, Fiber, Log, Iron ore, Stone, Clay, Copper ore, Tin ore, Sand | Fat, Iron ingot, Planks, Cord, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Flint knife, Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Soapstone stove `tools:soapstone_stove` | 15 | Soapstone, Branch, Driftwood, Fiber, Log, Iron ore, Stone, Clay, Flint, Copper ore, Tin ore, Sand | Iron ingot, Planks, Cord, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Sulphur lantern `tools:sulfur_lantern` | 15 | Sulphur, Sand, Copper ore, Branch, Log, Stone, Clay, Driftwood, Fiber, Flint, Iron ore, Tin ore | Glass, Copper ingot, Charcoal, Iron ingot, Planks, Cord, Brick, Bloom, Bronze ingot, Tin ingot, Raw crucible | Workbench, Forge, Anvil, Kiln, Bloomery, Potter's wheel | Iron pickaxe, Wooden pickaxe, Stone axe, Bronze pickaxe, Crucible, Copper pickaxe |
| Sulphur torch `tools:sulfur_torch` | 15 | Branch, Sulphur, Fiber, Driftwood, Log, Iron ore, Stone, Clay, Flint, Copper ore, Tin ore, Sand | Cloth, Cord, Iron ingot, Planks, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Loom, Anvil, Workbench, Forge, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Teal pebbles `tools:teal_pebbles` | 15 | Turquoise, Branch, Driftwood, Fiber, Log, Iron ore, Stone, Clay, Flint, Copper ore, Tin ore, Sand | Iron ingot, Planks, Cord, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Wooden pickaxe, Stone axe, Bronze pickaxe, Crucible, Copper pickaxe |
| Topaz bracelet `tools:topaz_bracelet` | 15 | Topaz, Grains of gold, Log, Driftwood, Stone, Clay, Flint, Branch, Iron ore, Fiber, Copper ore, Tin ore, Sand | Gold ingot, Charcoal, Iron ingot, Planks, Bloom, Brick, Cord, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Kiln, Bloomery, Potter's wheel | Iron pickaxe, Gold pan, Stone axe, Flint knife, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Turquoise beads `tools:turquoise_beads` | 15 | Turquoise, Fiber, Flint, Branch, Driftwood, Log, Iron ore, Stone, Clay, Copper ore, Tin ore, Sand | Cord, Iron ingot, Planks, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Anvil, Forge, Workbench, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Flint knife, Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Tusk arch `tools:tusk_arch` | 15 | Mammoth tusk, Stone, Branch, Driftwood, Fiber, Log, Clay, Flint, Iron ore, Sand, Copper ore, Tin ore | Steel ingot, Planks, Cord, Iron ingot, Charcoal, Bloom, Brick, Raw crucible, Bronze ingot, Copper ingot, Tin ingot | Workbench, Anvil, Bloomery, Forge, Kiln, Potter's wheel | Steel pickaxe, Crucible, Stone axe, Bronze pickaxe, Wooden pickaxe, Copper pickaxe |
| Violet pebbles `tools:violet_pebbles` | 15 | Amethyst, Branch, Driftwood, Fiber, Log, Iron ore, Stone, Clay, Flint, Copper ore, Tin ore, Sand | Iron ingot, Planks, Cord, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Iron pickaxe, Wooden pickaxe, Stone axe, Bronze pickaxe, Crucible, Copper pickaxe |
| Herringbone parquet `materials:parquet` | 16 | Driftwood, Mahogany log, Branch, Flint, Fiber, Log, Iron ore, Stone, Clay, Copper ore, Tin ore, Sand | Planks, Red planks, Cord, Iron ingot, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Stone axe, Iron axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Slanting parquet `materials:parquet_rows` | 16 | Driftwood, Mahogany log, Branch, Flint, Fiber, Log, Iron ore, Stone, Clay, Copper ore, Tin ore, Sand | Planks, Red planks, Cord, Iron ingot, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Stone axe, Iron axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
| Stepped parquet `materials:parquet_steps` | 16 | Driftwood, Mahogany log, Branch, Flint, Fiber, Log, Iron ore, Stone, Clay, Copper ore, Tin ore, Sand | Planks, Red planks, Cord, Iron ingot, Bloom, Charcoal, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Anvil, Forge, Bloomery, Kiln, Potter's wheel | Stone axe, Iron axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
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

- Tools: Snowball, Whetstone.
- Stations: Sunken rowing boat, Sunken fishing boat, Ribs of an old boat, Wicker coop.
- Materials: Rot, Bat droppings, Puppy in your arms, Kitten in your arms, Caught mouse, Stag antlers, Moose antlers, Ibex horns, Gazelle horns, Yak horns, Boar tusks, Bear claw, Wolf fang, Crocodile skull, Lock of a lion's mane, Ostrich plume, Golden eagle feather, Viper slough, Feather grass, Poppy seeds, Copperwort, Madder root, Wasp nest, Woad leaves, Fiber, Piece of coral, Moss, Seashell, Feather, Ochre, Murex snail, Flint, Branch, Cocoa pod, Bait, Small carcass, Carcass, Goose down, Goose carcass, Moose's body, Piglet in your arms, Pig carcass, Nettle leaves, Sundew leaves, Driftwood, Manure, Weeds, Rustwort, Tinwort, Bottle with a message, Glass bottle, Bottle of water, Traveller's note, Sheet of notes, Piece of a map, Goldbloom, Silverweed, Hare fluff, Sheep's wool, Goat down, Flax stems, Spider's silk, Wild flowers, Evening primrose flowers, Live hen, Live rooster, Live chick, Ostrich's body, Ambergris, Thyme sprigs, Mint sprigs, Fireweed leaves, Crayfish, Kapok, Pebbles, Hide, Bone, Bottle for a message, Bottle with a message, Wool yarn, Linen thread, Bouquet, Flour, Pearl, Cocoa beans, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine.
- Food: Blueberry, Prickly pear fruit, Cranberry, Frosted cranberries, Currant, Beet, Cabbage, Carrot, Mushroom, Glowing mushroom, Morels, Honey fungus, Porcini, Chanterelles, Fly agaric, Onion, Peas, Potato, Raspberry, Turnip, Guelder rose berries, Frosted guelder rose, Cloudberry, Apple, Banana, Cherries, Coconut, Rowan, Frosted rowan, Truffle, Pear, Plums, Puffball, Seaweed, Pumpkin, Sunflower seeds, Egg, Ostrich's egg, Clam, Pearl mussel, Rose hip, Frosted rose hips, Roast mushrooms, Baked potato, Raw meat, Goose with apples, Baked pumpkin, Roasted seeds, Baked shellfish, Apple juice, Roast meat, Salted meat.
- Healing: Bandage, Poultice.
- Clothes and bags: Woven hat, Wreath of wild flowers, Flower wreath.
- Planting: Red tulip bulb, Yellow tulip bulb, White tulip bulb, Pink tulip bulb, Copperwort seeds, Cactus seeds, Cattail seeds, Clover seeds, Cranberry seeds, Fern spores, Herb seeds, Sedge seeds, Tall grass seeds, Meadow herb seeds, Yellow flower seeds, White flower seeds, Red flower seeds, Pink flower seeds, Orange flower seeds, Violet flower seeds, Blue flower seeds, Beet seeds, Cabbage seeds, Carrot seeds, Madder seeds, Mimosa seeds, Monstera seeds, Mushroom spores, Glowing mushroom spores, Morel spores, Honey fungus spores, Porcini spores, Chanterelle spores, Fly agaric spores, Onion seeds, Seed potato, Reed seeds, Turnip seeds, Water lily seeds, Woad seeds, Moss spores, Cloudberry seeds, Acacia pod, Apple seeds, Birch catkin, Bird cherry, Ceiba pod, Rubber tree seed, Mahogany seed, Cherry pit, Fan palm fruit, Fir cone, Larch cone, Linden nutlets, Mangrove propagule, Maple samara, Acorn, Sprouted coconut, Pine cone, Poplar fluff, Red maple samara, Rowan seeds, Cone, Willow catkin, Nettle seeds, Pear seeds, Plum pit, Puffball spores, Sundew seeds, Pumpkin seeds, Rustwort seeds, Tinwort seeds, Goldbloom seeds, Silverweed seeds, Flax seeds, Seed, Evening primrose seeds, Thyme seeds, Mint seeds, Fireweed seeds.
- Blocks: Rock crystal, Peat, Salt, Snow, Land, Sand, Clay, Stone, Wattle.
- Construction: Stairs.
- Furniture: Heap under the bats, Eagle's nest, Molehill, Pika's hay, Sunken chest, Traveller's chest, Ostrich's nest.
- Decor: Cross, Stone cross, Headstone, Cairn, Collectible card, Beaver lodge, Wolf den, Fox den, Rabbit burrow, Bear den, Deer bed, Boar bed, Fennec's burrow, Marmots' burrow, Snow leopard's lay, Ivy, Amber, Moose's bed, Spider's web, Dry bouquet.

### 1. Primitive tools `core:primitive`

Cord, campfire, workbench, stone and wooden tools, logs and planks, chest. Chains of up to 6 steps from the start.

- Tools: Fishing rod, Sling, **Insect net**, Stone hoe, Ice pick, Winter rod, Small fishing net, **Fish spear**, Flint knife, Wooden pickaxe, Wooden scythe, Wicker shield, Stone sickle, Flint spear, Wooden sword, Stone axe, Bone needle, Stone pickaxe, Stone scythe, Stone sword, **Gold pan**, **Raft**, **Water compass**, Wooden bow, Wooden shield, Wooden shovel, Watering can, Watering can with water, Bucket, Bucket of water.
- Stations: **Campfire**, **Pit cover**, **Big snare**, **Fish trap**, **Bird snare**, **Live trap**, **Workbench**, **Crayfish trap**, Sap cup, Waterer, Haystack, Feeder, Weather vane, Smokehouse, Compost bin, Potter's wheel, Rain barrel, Hand quern, Nest, Plank coop, Log hive, Frame hive, Churn, Cheese press, Well.
- Materials: **Caught hare**, **Cord**, Ash, Lodestone, Chalk, **Cabbage white**, **Brimstone**, **Small tortoiseshell**, **Common blue**, **Purple emperor**, **Ladybird**, **Stag beetle**, **Rose chafer**, **Grasshopper**, **Dragonfly**, Rubber tree sap, Arrow, Fat, Tooth, White pebbles, Grey pebbles, Yellow pebbles, **Grains of gold**, Black pebbles, Rubber, Bee colony, Vinegar, Compost, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Beeswax.
- Food: Blind fish, Roach, Pike, Salmon, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Cod, Parrotfish, Catfish, Burbot, Tench, Perch, Red roe, Roast fish, Salted fish, Lard, Berry ice, Salted lard, Salted roe, Honeycomb, Milk, Sour milk, Cider, Sour turnip, Sour carrot, Sauerkraut, Sour beet, Smoked meat, Smoked fish, Smoked lard, Honey, Butter, Pickled mushrooms.
- Light: **Torch**, Tallow candle, Pumpkin lantern, Empty pumpkin lantern, Ice lantern, Empty ice lantern.
- Clothes and bags: Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Woven pouch, Braided bracelet, Feather ornament, Wicker quiver, Coral beads, Coral pendant, Shell beads, Bone amulet, Amber pendant, Pearl necklace, Tooth necklace, Hide quiver.
- Planting: Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush.
- Blocks: Ice, Log, Cut stone, Slate, Planks, Log wall, Setts, Whitewashed stone, Deck boards.
- Construction: **Fence**, **Wicket**, **Gate**, **Ladder**, **Boundary post**, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Door, Door 2×2, Door 2×3, Gate 3×3, Hatch, Hatch 2×2.
- Furniture: Grass bedding, Ice swan, Ice mammoth, Ice deer, Carved pole, Stone bench, Stone table, Stone statue, Stone statue, Stone statue, Straw dummy, Big chest, Cellar bin, Chest, Box for travellers, Figurine shelf, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Note board, Wall note board, Straw target, Fermenting barrel.
- Decor: Ammonite, Fossil bone, Leaf imprint, Geode, Spruce wreath, Spruce garland, Door wreath, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Wind chime, Hide rug, Hide on the wall, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Small mosaic tile, Mosaic tile, Large mosaic tile, Coral on a stand, **Trophy board**, **Insect case**, **Insect frame**, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Game table, Game board, Wall shelf, Ball, Sign, Signpost, Wall board, Framed flower.
- Music: **Pipe**, **Flute**, **Drum**, **Gusli**, **Lyre**.

### 2. Wood, bone and leather `core:bone_leather`

Butchering, drying rack, leather from hide and fat, bone needle and glue, candle, bows and sling, cloth. Chains of up to 8 steps from the start.

- Tools: Leather sling, Sky lantern, Round sky lantern, Box sky lantern, **Waterskin**, **Waterskin with water**, **Waterskin with sea water**, Fishing net, **Kite**.
- Stations: **Drying rack**, **Loom**, **Rain catcher**, **Spinning wheel**, Dye vat.
- Materials: **Bird call**, **Leather**, **Paper**, **Ambergris perfume**, Dried thyme, Dried mint, Dried fireweed, Treasure map, Fallen lantern, **Cloth**, **Blank book**, **Book**, Packs, Saddlebags, Mead wort.
- Food: Jerky, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Dried seaweed, Mead.
- Healing: Puffball powder.
- Light: Floating lantern, **Wax candle**, **Ambergris incense**.
- Clothes and bags: **Bone skates**, **Snowshoes**, **Felt boots**, **Fur hat**, **Poncho**, **Wool sweater**, **Knitted hat**, **Wool scarf**, **Down shawl**, **Fur coat**, **Leather trousers**, **Fur boots**, **Leather hat**, **Leather vest**, **Leather apron**, **Sandals**, **Moccasins**, **High boots**, Leather bag, **Bandana**, **Hood**, **Linen shirt**, **Kilt**, **Linen trousers**, **Down jacket**, Canvas backpack, Swimming vest, Rubber boots.
- Furniture: **Hide tent**, **Fur sleeping bag**, Treasure chest, Wicker armchair, Bed, Pillow, Stone bed, Feather bed, **Canvas tent**.
- Decor: Pack of cards, Folding screen, **Wall flag**, **Team banner**, **Great banner**, Card table, Pumpkin scarecrow, Rug, Rug, **Small canvas**, **Wide canvas**, **Tall canvas**, **Large canvas**, **Tiny canvas**, **Strip canvas**, **Narrow canvas**, **Broad canvas**, **Full-length canvas**, **Huge canvas**, Scarecrow, **Little rug**, **Little rug**, **Wide rug**, **Wide rug**, **Large rug**, **Large rug**, **Runner rug**, **Runner rug**.

### 3. Pottery and early metalworking `core:bronze`

Kiln, brick, charcoal, forge, copper and copper tools. Chains of up to 10 steps from the start.

- Tools: **Rope arrow**, **Rope with a grappling hook**, Copper hoe, Ice auger, Clay pot, Crucible, Copper axe, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Copper sword, Copper watering can, Copper watering can with water, **Zip line rope**, Composite bow, **Rowing boat**, Big fishing net.
- Stations: **Kiln**, **Rope arrow**, **Zip line post**, **Zip line trestle**, Fireplace, **Forge**, **Bellows**, **Zip line gate**, Greenhouse, Drip barrel.
- Materials: **Copper ore**, Charcoal, Red pebbles, Blank note, Note, Copper ingot, Glass, Gold ingot, Kvass wort, Tin ore, Glass jar, Bone glue, Tin ingot, Tar, Primrose tea, Smoker, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Fire arrow.
- Food: Flatbread, Poppy-seed roll, Flatbread with roe, Kvass, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Honey gingerbread, Roasted acorns, Roast with truffle, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Cottage cheese, Young cheese, Cheese, Aged cheese, Milk porridge, Pancakes, Beer, Cloudberry jam, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Syrniki, Cheese flatbread.
- Healing: Nettle salve, Fireweed tea, Herbal blend, Rosehip tea, Healing balm.
- Light: Fireflies in a jar, Oil lamp, Empty oil lamp, Mushroom lamp, Lantern, Empty lantern, Tar torch.
- Clothes and bags: Copper ring, **Tarred cloak**.
- Blocks: Brick, Roof tiles, Green roof tiles.
- Construction: Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2.
- Decor: Snowman, Bread in a bowl, Aquarium, Fish bowl, Sundial, Jug, Mugs, Vase of flowers, Wilted flowers, Hot cocoa, Chocolate, Cocoa with milk.
- Music: **Kalimba**.

### 4. Bronze `core:alloy`

Tin, crucible, bronze alloy and bronze tools that can mine iron ore. Chains of up to 13 steps from the start.

- Tools: Bronze axe, Bronze knife, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword.
- Stations: **Bell**.
- Materials: **Bronze ingot**, Iron ore, Gold ore, Platinum ore, Silver ore, Platinum ingot, Silver ingot.
- Clothes and bags: Leather quiver.
- Decor: **Glass mirror**, Large aquarium, **Bronze mirror**, **Silver mirror**.
- Music: **Bells**, Music box.

### 5. Iron `core:iron`

Iron ore, bloomery and bloom, iron ingots, anvil and iron tools. Chains of up to 16 steps from the start.

- Tools: **Copper gold pan**, **Long rope**, Iron hoe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron spear, Iron sword, Iron watering can, Iron watering can with water, Sky iron knife, Canoe.
- Stations: **Bloomery**, **Anvil**, Dutch stove, Soapstone stove.
- Materials: **Bloom**, **Iron ingot**, Cart, Saddle, Mammoth tusk, Soapstone, Golden root, Meteoric iron, Volcanic ash, Sulphur, Pumice, Mahogany log, Teal pebbles, Green pebbles, Violet pebbles, Red planks, Golden root tea.
- Light: Soapstone lamp, Empty soapstone lamp, Sulphur torch, Sulphur lantern, Empty sulphur lantern.
- Clothes and bags: Gold ring, Silver ring, Gold circlet, Rock crystal pendant, **Iron skates**, Pearl ring, Turquoise beads, Amethyst pendant, Topaz bracelet, Emerald ring.
- Blocks: Amethyst, Emerald, Topaz, Turquoise, Basalt, Gold block, Platinum block, Silver block, Cut basalt, Herringbone parquet, Stepped parquet, Slanting parquet.
- Furniture: Iron chair, Iron bed, Safe, Tusk arch, Rocking chair, Canopy bed.
- Decor: Gold goblet, Silver goblet, Candlestick, Ivory mammoth, Ivory seal, Ivory owl, Pallasite lamp, Singing bowl, Piece of the sky, Grandfather clock.
- Music: Ivory flute.

### 6. Steel `core:steel`

Steel from iron and charcoal in a crucible, and steel tools. Chains of up to 16 steps from the start.

- Tools: Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Obsidian knife, Obsidian sword, **Compass**.
- Materials: **Steel ingot**.
- Clothes and bags: Ruby diadem.
- Blocks: Ruby.
- Decor: Obsidian, Obsidian mirror.

### Branches

Tools, stations and what opens an era, by era; an arrow: what a thing comes of directly (through materials
and the rest not shown). Branches side by side do not depend on each other.

```mermaid
flowchart LR
  subgraph e0["0. Survival without tools"]
    b4["Snowball"]
    b17["Sunken rowing boat"]
    b18["Sunken fishing boat"]
    b19["Ribs of an old boat"]
  end
  subgraph e1["1. Primitive tools"]
    b0["Campfire"]
    b3["Cord"]
    b5["Waterer"]
    b6["Big snare"]
    b7["Boundary post"]
    b8["Fence"]
    b9["Wicket"]
    b10["Gate"]
    b11["Fish trap"]
    b12["Fishing rod"]
    b13["Ladder"]
    b14["Pit cover"]
    b15["Sling"]
    b16["Bird snare"]
    b20["Torch"]
    b21["Live trap"]
    b22["Caught hare"]
    b23["Weather vane"]
    b24["Workbench"]
    b25["Trophy board"]
    b26["Insect net"]
    b27["Cabbage white"]
    b28["Brimstone"]
    b29["Small tortoiseshell"]
    b30["Common blue"]
    b31["Purple emperor"]
    b32["Ladybird"]
    b33["Stag beetle"]
    b34["Rose chafer"]
    b35["Grasshopper"]
    b36["Dragonfly"]
    b37["Insect case"]
    b38["Insect frame"]
    b43["Wooden bow"]
    b52["Smokehouse"]
    b55["Compost bin"]
    b68["Gold pan"]
    b70["Grains of gold"]
    b83["Stone hoe"]
    b86["Ice pick"]
    b88["Winter rod"]
    b95["Raft"]
    b98["Small fishing net"]
    b103["Fish spear"]
    b120["Potter's wheel"]
    b124["Stone axe"]
    b130["Pipe"]
    b131["Drum"]
    b132["Gusli"]
    b133["Flute"]
    b135["Lyre"]
    b137["Flint knife"]
    b145["Bone needle"]
    b151["Water compass"]
    b152["Stone pickaxe"]
    b153["Wooden pickaxe"]
    b158["Rain barrel"]
    b163["Stone scythe"]
    b164["Wooden scythe"]
    b172["Wicker shield"]
    b173["Wooden shield"]
    b178["Wooden shovel"]
    b183["Stone sickle"]
    b190["Flint spear"]
    b201["Wooden sword"]
    b202["Stone sword"]
    b207["Hand quern"]
    b211["Straw target"]
    b212["Straw dummy"]
    b213["Watering can with water"]
    b222["Churn"]
    b224["Crayfish trap"]
    b225["Well"]
    b226["Wind chime"]
  end
  subgraph e2["2. Wood, bone and leather"]
    b1["Cloth"]
    b39["Wall flag"]
    b40["Team banner"]
    b41["Great banner"]
    b44["Bandana"]
    b45["Hood"]
    b46["Linen shirt"]
    b47["Kilt"]
    b48["Linen trousers"]
    b49["Drying rack"]
    b50["Bird call"]
    b51["Down jacket"]
    b53["Leather"]
    b54["Paper"]
    b56["Fur sleeping bag"]
    b57["Blank book"]
    b58["Book"]
    b59["Pumpkin scarecrow"]
    b73["Fur hat"]
    b74["Fur coat"]
    b75["Leather trousers"]
    b76["Fur boots"]
    b77["Leather hat"]
    b78["Leather vest"]
    b79["Leather apron"]
    b80["Sandals"]
    b81["Moccasins"]
    b82["High boots"]
    b99["Fishing net"]
    b101["Kite"]
    b102["Leather sling"]
    b105["Loom"]
    b110["Small canvas"]
    b111["Wide canvas"]
    b112["Tall canvas"]
    b113["Large canvas"]
    b114["Tiny canvas"]
    b115["Strip canvas"]
    b116["Narrow canvas"]
    b117["Broad canvas"]
    b118["Full-length canvas"]
    b119["Huge canvas"]
    b159["Rain catcher"]
    b162["Scarecrow"]
    b186["Bone skates"]
    b188["Snowshoes"]
    b193["Spinning wheel"]
    b194["Poncho"]
    b195["Wool sweater"]
    b196["Knitted hat"]
    b197["Wool scarf"]
    b198["Down shawl"]
    b199["Felt boots"]
    b209["Hide tent"]
    b210["Canvas tent"]
    b216["Waterskin"]
    b217["Waterskin with water"]
    b218["Waterskin with sea water"]
    b219["Wax candle"]
    b220["Ambergris incense"]
    b221["Ambergris perfume"]
    b223["Dye vat"]
    b227["Little rug"]
    b228["Little rug"]
    b229["Wide rug"]
    b230["Wide rug"]
    b231["Large rug"]
    b232["Large rug"]
    b233["Runner rug"]
    b234["Runner rug"]
  end
  subgraph e3["3. Pottery and early metalworking"]
    b2["Copper ore"]
    b60["Composite bow"]
    b61["Fireplace"]
    b62["Forge"]
    b67["Bellows"]
    b71["Rope with a grappling hook"]
    b72["Greenhouse"]
    b84["Copper hoe"]
    b87["Ice auger"]
    b94["Kiln"]
    b96["Rowing boat"]
    b97["Drip barrel"]
    b100["Big fishing net"]
    b121["Clay pot"]
    b122["Crucible"]
    b125["Copper axe"]
    b134["Kalimba"]
    b138["Copper knife"]
    b146["Copper needle"]
    b154["Copper pickaxe"]
    b160["Rope arrow"]
    b161["Rope arrow"]
    b165["Copper scythe"]
    b174["Copper shield"]
    b179["Copper shovel"]
    b184["Copper sickle"]
    b200["Sundial"]
    b203["Copper sword"]
    b208["Tarred cloak"]
    b214["Copper watering can with water"]
    b235["Zip line post"]
    b236["Zip line trestle"]
    b237["Zip line gate"]
    b238["Zip line rope"]
  end
  subgraph e4["4. Bronze"]
    b123["Bronze ingot"]
    b126["Bronze axe"]
    b129["Bell"]
    b136["Bells"]
    b139["Bronze knife"]
    b142["Bronze mirror"]
    b143["Silver mirror"]
    b144["Glass mirror"]
    b147["Bronze needle"]
    b155["Bronze pickaxe"]
    b166["Bronze scythe"]
    b169["Bronze shears"]
    b175["Bronze shield"]
    b180["Bronze shovel"]
    b191["Bronze spear"]
    b204["Bronze sword"]
  end
  subgraph e5["5. Iron"]
    b42["Bloomery"]
    b63["Bloom"]
    b64["Iron ingot"]
    b66["Anvil"]
    b69["Copper gold pan"]
    b85["Iron hoe"]
    b104["Long rope"]
    b106["Dutch stove"]
    b107["Sky iron knife"]
    b127["Iron axe"]
    b140["Iron knife"]
    b148["Iron needle"]
    b156["Iron pickaxe"]
    b167["Iron scythe"]
    b170["Iron shears"]
    b176["Iron shield"]
    b181["Iron shovel"]
    b185["Iron sickle"]
    b187["Iron skates"]
    b189["Soapstone stove"]
    b192["Iron spear"]
    b205["Iron sword"]
    b215["Iron watering can with water"]
  end
  subgraph e6["6. Steel"]
    b65["Steel ingot"]
    b89["Ivory-handled axe"]
    b90["Ivory-handled pickaxe"]
    b91["Ivory-handled shovel"]
    b92["Ivory-handled knife"]
    b93["Ivory-handled sword"]
    b108["Obsidian knife"]
    b109["Obsidian sword"]
    b128["Steel axe"]
    b141["Steel knife"]
    b149["Steel needle"]
    b150["Compass"]
    b157["Steel pickaxe"]
    b168["Steel scythe"]
    b171["Steel shears"]
    b177["Steel shield"]
    b182["Steel shovel"]
    b206["Steel sword"]
  end
  b105 --> b1
  b152 --> b2
  b124 --> b5
  b3 --> b6
  b124 --> b7
  b3 --> b8
  b3 --> b9
  b3 --> b10
  b3 --> b11
  b3 --> b12
  b3 --> b13
  b3 --> b15
  b3 --> b16
  b3 --> b21
  b124 --> b23
  b3 --> b24
  b124 --> b25
  b3 --> b26
  b26 --> b27
  b26 --> b28
  b26 --> b29
  b26 --> b30
  b26 --> b31
  b26 --> b32
  b26 --> b33
  b26 --> b34
  b26 --> b35
  b26 --> b36
  b124 --> b37
  b124 --> b38
  b1 --> b39
  b1 --> b40
  b1 --> b41
  b94 --> b42
  b124 --> b43
  b1 --> b44
  b145 --> b44
  b1 --> b45
  b145 --> b45
  b1 --> b46
  b145 --> b46
  b1 --> b47
  b145 --> b47
  b1 --> b48
  b145 --> b48
  b24 --> b49
  b137 --> b50
  b1 --> b51
  b145 --> b51
  b124 --> b52
  b49 --> b53
  b137 --> b53
  b49 --> b54
  b124 --> b55
  b145 --> b56
  b1 --> b57
  b53 --> b57
  b54 --> b57
  b57 --> b58
  b1 --> b59
  b43 --> b60
  b53 --> b60
  b121 --> b60
  b94 --> b61
  b94 --> b62
  b42 --> b63
  b155 --> b63
  b63 --> b64
  b64 --> b65
  b64 --> b66
  b53 --> b67
  b124 --> b67
  b124 --> b68
  b137 --> b68
  b2 --> b69
  b62 --> b69
  b124 --> b69
  b68 --> b70
  b2 --> b71
  b62 --> b71
  b124 --> b71
  b62 --> b72
  b124 --> b72
  b24 --> b73
  b145 --> b73
  b53 --> b74
  b145 --> b74
  b53 --> b75
  b145 --> b75
  b53 --> b76
  b145 --> b76
  b53 --> b77
  b145 --> b77
  b53 --> b78
  b145 --> b78
  b53 --> b79
  b145 --> b79
  b53 --> b80
  b145 --> b80
  b53 --> b81
  b145 --> b81
  b53 --> b82
  b145 --> b82
  b3 --> b83
  b2 --> b84
  b62 --> b84
  b124 --> b84
  b66 --> b85
  b3 --> b86
  b2 --> b87
  b62 --> b87
  b124 --> b87
  b3 --> b88
  b65 --> b89
  b156 --> b89
  b65 --> b90
  b156 --> b90
  b65 --> b91
  b156 --> b91
  b65 --> b92
  b156 --> b92
  b65 --> b93
  b156 --> b93
  b24 --> b94
  b124 --> b95
  b121 --> b96
  b121 --> b97
  b3 --> b98
  b1 --> b99
  b121 --> b100
  b1 --> b101
  b53 --> b102
  b145 --> b102
  b3 --> b103
  b64 --> b104
  b124 --> b105
  b64 --> b106
  b156 --> b107
  b90 --> b108
  b90 --> b109
  b1 --> b110
  b1 --> b111
  b1 --> b112
  b1 --> b113
  b1 --> b114
  b1 --> b115
  b1 --> b116
  b1 --> b117
  b1 --> b118
  b1 --> b119
  b124 --> b120
  b94 --> b121
  b120 --> b121
  b94 --> b122
  b120 --> b122
  b122 --> b123
  b154 --> b123
  b24 --> b124
  b2 --> b125
  b62 --> b125
  b124 --> b125
  b123 --> b126
  b66 --> b127
  b65 --> b128
  b66 --> b128
  b123 --> b129
  b137 --> b130
  b124 --> b131
  b124 --> b132
  b137 --> b133
  b2 --> b134
  b62 --> b134
  b124 --> b134
  b124 --> b135
  b123 --> b136
  b3 --> b137
  b2 --> b138
  b62 --> b138
  b124 --> b138
  b123 --> b139
  b66 --> b140
  b65 --> b141
  b66 --> b141
  b123 --> b142
  b155 --> b143
  b62 --> b144
  b124 --> b144
  b137 --> b145
  b2 --> b146
  b62 --> b146
  b124 --> b146
  b123 --> b147
  b66 --> b148
  b65 --> b149
  b66 --> b149
  b148 --> b150
  b124 --> b151
  b137 --> b151
  b152 --> b151
  b24 --> b152
  b3 --> b153
  b2 --> b154
  b62 --> b154
  b124 --> b154
  b123 --> b155
  b66 --> b156
  b65 --> b157
  b66 --> b157
  b124 --> b158
  b53 --> b159
  b24 --> b160
  b160 --> b161
  b1 --> b162
  b24 --> b163
  b3 --> b164
  b2 --> b165
  b62 --> b165
  b124 --> b165
  b123 --> b166
  b66 --> b167
  b65 --> b168
  b66 --> b168
  b123 --> b169
  b66 --> b170
  b65 --> b171
  b66 --> b171
  b3 --> b172
  b124 --> b173
  b2 --> b174
  b62 --> b174
  b124 --> b174
  b123 --> b175
  b66 --> b176
  b65 --> b177
  b66 --> b177
  b124 --> b178
  b2 --> b179
  b62 --> b179
  b124 --> b179
  b123 --> b180
  b66 --> b181
  b65 --> b182
  b66 --> b182
  b3 --> b183
  b2 --> b184
  b62 --> b184
  b124 --> b184
  b66 --> b185
  b3 --> b186
  b66 --> b187
  b3 --> b188
  b156 --> b189
  b3 --> b190
  b123 --> b191
  b66 --> b192
  b124 --> b193
  b24 --> b194
  b145 --> b194
  b24 --> b195
  b145 --> b195
  b24 --> b196
  b145 --> b196
  b24 --> b197
  b145 --> b197
  b24 --> b198
  b145 --> b198
  b24 --> b199
  b2 --> b200
  b62 --> b200
  b124 --> b200
  b153 --> b200
  b3 --> b201
  b24 --> b202
  b2 --> b203
  b62 --> b203
  b124 --> b203
  b123 --> b204
  b66 --> b205
  b65 --> b206
  b66 --> b206
  b124 --> b207
  b153 --> b207
  b1 --> b208
  b121 --> b208
  b145 --> b208
  b3 --> b209
  b1 --> b210
  b145 --> b210
  b124 --> b211
  b124 --> b212
  b124 --> b213
  b2 --> b214
  b62 --> b214
  b124 --> b214
  b66 --> b215
  b53 --> b216
  b145 --> b216
  b216 --> b217
  b216 --> b218
  b124 --> b219
  b124 --> b220
  b137 --> b221
  b124 --> b222
  b124 --> b223
  b217 --> b223
  b3 --> b224
  b124 --> b225
  b3 --> b226
  b1 --> b227
  b227 --> b228
  b1 --> b229
  b229 --> b230
  b1 --> b231
  b231 --> b232
  b1 --> b233
  b233 --> b234
  b124 --> b235
  b124 --> b236
  b124 --> b237
  b2 --> b238
  b62 --> b238
  b124 --> b238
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
  n18["Snowball"]
  n19(["Snow"])
  n19 --> n18
  n20(["Branch"])
  n20 --> n4
  n8 --> n4
  n21[["Feeder"]]
  n14 --> n21
  n20 --> n21
  n22{{"axe (any)"}}
  n22 -.-> n21
  n23[["Waterer"]]
  n24(["Log"])
  n24 --> n23
  n22 -.-> n23
  n25[["Haystack"]]
  n20 --> n25
  n7 --> n25
  n22 -.-> n25
  n26["Log wall"]
  n24 --> n26
  n22 -.-> n26
  n27["Wattle"]
  n20 --> n27
  n28[["Snowman"]]
  n19 --> n28
  n20 --> n28
  n29["Charcoal"]
  n29 --> n28
  n30(["Carrot"])
  n30 --> n28
  n31["Kapok"]
  n32(["Ceiba pod"])
  n32 --> n31
  n33["Roasted acorns"]
  n34(["Acorn"])
  n34 --> n33
  n4 -.-> n33
  n35{{"clay pot (any)"}}
  n35 -.-> n33
  n36[["Spruce wreath"]]
  n20 --> n36
  n37(["Cone"])
  n37 --> n36
  n7 --> n36
  n38{{"Rowan (any)"}}
  n38 --> n36
  n39[["Spruce garland"]]
  n20 --> n39
  n37 --> n39
  n7 --> n39
  n38 --> n39
  n40[["Big snare"]]
  n20 --> n40
  n7 --> n40
  n41[["Boundary post"]]
  n24 --> n41
  n20 --> n41
  n7 --> n41
  n42[["Carved pole"]]
  n24 --> n42
  n22 -.-> n42
  n11 -.-> n42
  n43[["Fence"]]
  n20 --> n43
  n7 --> n43
  n44[["Wicket"]]
  n20 --> n44
  n7 --> n44
  n45[["Gate"]]
  n20 --> n45
  n7 --> n45
  n46["Woven hat"]
  n8 --> n46
  n47["Straw hat"]
  n8 --> n47
  n7 --> n47
  n48["Grass cape"]
  n8 --> n48
  n7 --> n48
  n49["Leg wraps"]
  n8 --> n49
  n7 --> n49
  n50["Bast shoes"]
  n8 --> n50
  n7 --> n50
  n51["Fiber tunic"]
  n8 --> n51
  n7 --> n51
  n52[["Fish trap"]]
  n20 --> n52
  n7 --> n52
  n53["Fishing rod"]
  n20 --> n53
  n7 --> n53
  n54(["Flint"])
  n54 --> n53
  n55["Bait"]
  n56(["Land"])
  n56 --> n55
  n57[["Ladder"]]
  n20 --> n57
  n7 --> n57
  n58[["Pit cover"]]
  n20 --> n58
  n8 --> n58
  n59["Sling"]
  n7 --> n59
  n8 --> n59
  n60["Pebbles"]
  n61(["Stone"])
  n61 --> n60
  n62[["Bird snare"]]
  n20 --> n62
  n7 --> n62
  n63["Torch"]
  n20 --> n63
  n8 --> n63
  n64[["Live trap"]]
  n20 --> n64
  n7 --> n64
  n65[["Weather vane"]]
  n24 --> n65
  n14 --> n65
  n7 --> n65
  n66["Whetstone"]
  n61 --> n66
  n67(["Sand"])
  n67 --> n66
  n68["Woven pouch"]
  n8 --> n68
  n7 --> n68
  n69[["Wicker armchair"]]
  n20 --> n69
  n8 --> n69
  n7 --> n69
  n70["Cloth"]
  n70 --> n69
  n71[["Folding screen"]]
  n20 --> n71
  n8 --> n71
  n7 --> n71
  n70 --> n71
  n72[["Workbench"]]
  n20 --> n72
  n7 --> n72
  n73["Roast fish"]
  n20 --> n73
  n74{{"Fish (any)"}}
  n74 --> n73
  n4 -.-> n73
  n75["Red roe"]
  n76{{"Salmon with roe (any)"}}
  n76 --> n75
  n77["Salmon"]
  n76 --> n77
  n11 -.-> n75
  n78[["Trophy board"]]
  n14 --> n78
  n7 --> n78
  n72 -.-> n78
  n79["Insect net"]
  n20 --> n79
  n7 --> n79
  n80[["Insect frame"]]
  n14 --> n80
  n72 -.-> n80
  n81[["Insect case"]]
  n14 --> n81
  n7 --> n81
  n72 -.-> n81
  n82["Cut basalt"]
  n83(["Basalt"])
  n83 --> n82
  n72 -.-> n82
  n84{{"pickaxe (any)"}}
  n84 -.-> n82
  n85["Cut stone"]
  n61 --> n85
  n72 -.-> n85
  n84 -.-> n85
  n86["Setts"]
  n85 --> n86
  n72 -.-> n86
  n84 -.-> n86
  n87["Whitewashed stone"]
  n85 --> n87
  n88(["Chalk"])
  n88 --> n87
  n72 -.-> n87
  n89[["Wall flag"]]
  n70 --> n89
  n14 --> n89
  n7 --> n89
  n72 -.-> n89
  n90[["Team banner"]]
  n24 --> n90
  n70 --> n90
  n7 --> n90
  n72 -.-> n90
  n91[["Great banner"]]
  n24 --> n91
  n70 --> n91
  n7 --> n91
  n72 -.-> n91
  n92[["Big chest"]]
  n14 --> n92
  n7 --> n92
  n72 -.-> n92
  n93[["Bloomery"]]
  n94(["Clay"])
  n94 --> n93
  n61 --> n93
  n95["Brick"]
  n95 --> n93
  n72 -.-> n93
  n96["Wooden bow"]
  n14 --> n96
  n7 --> n96
  n72 -.-> n96
  n97["Arrow"]
  n20 --> n97
  n54 --> n97
  n8 --> n97
  n72 -.-> n97
  n20 --> n97
  n54 --> n97
  n98["Feather"]
  n98 --> n97
  n72 -.-> n97
  n99[["Carved door “Sun”"]]
  n14 --> n99
  n72 -.-> n99
  n11 -.-> n99
  n100[["Carved door 2×2 “Sun”"]]
  n14 --> n100
  n72 -.-> n100
  n11 -.-> n100
  n101[["Carved door “Branch”"]]
  n14 --> n101
  n72 -.-> n101
  n11 -.-> n101
  n102[["Carved door 2×2 “Branch”"]]
  n14 --> n102
  n72 -.-> n102
  n11 -.-> n102
  n103[["Carved door “Lozenges”"]]
  n14 --> n103
  n72 -.-> n103
  n11 -.-> n103
  n104[["Carved door 2×2 “Lozenges”"]]
  n14 --> n104
  n72 -.-> n104
  n11 -.-> n104
  n105["Carved shutters “Sun”"]
  n14 --> n105
  n72 -.-> n105
  n11 -.-> n105
  n106["Carved shutters “Branch”"]
  n14 --> n106
  n72 -.-> n106
  n11 -.-> n106
  n107["Carved shutters “Lozenges”"]
  n14 --> n107
  n72 -.-> n107
  n11 -.-> n107
  n108[["Cellar bin"]]
  n14 --> n108
  n94 --> n108
  n72 -.-> n108
  n109[["Chest"]]
  n14 --> n109
  n72 -.-> n109
  n110[["Box for travellers"]]
  n14 --> n110
  n72 -.-> n110
  n111["Bandana"]
  n70 --> n111
  n72 -.-> n111
  n112{{"bone needle (any)"}}
  n112 -.-> n111
  n113["Hood"]
  n70 --> n113
  n7 --> n113
  n72 -.-> n113
  n112 -.-> n113
  n114["Linen shirt"]
  n70 --> n114
  n7 --> n114
  n72 -.-> n114
  n112 -.-> n114
  n115["Kilt"]
  n70 --> n115
  n7 --> n115
  n72 -.-> n115
  n112 -.-> n115
  n116["Linen trousers"]
  n70 --> n116
  n7 --> n116
  n72 -.-> n116
  n112 -.-> n116
  n117[["Door"]]
  n14 --> n117
  n72 -.-> n117
  n118[["Door 2×2"]]
  n14 --> n118
  n72 -.-> n118
  n119[["Door 2×3"]]
  n14 --> n119
  n72 -.-> n119
  n120[["Gate 3×3"]]
  n14 --> n120
  n72 -.-> n120
  n121[["Drying rack"]]
  n20 --> n121
  n7 --> n121
  n72 -.-> n121
  n122["Raw meat"]
  n123(["Small carcass"])
  n123 --> n122
  n124["Bone"]
  n123 --> n124
  n125["Hide"]
  n123 --> n125
  n126(["Carcass"])
  n126 --> n122
  n126 --> n125
  n126 --> n124
  n127["Fat"]
  n126 --> n127
  n128["Tooth"]
  n126 --> n128
  n11 -.-> n122
  n129["Roast meat"]
  n122 --> n129
  n20 --> n129
  n4 -.-> n129
  n130["Jerky"]
  n122 --> n130
  n121 -.-> n130
  n131["Bird call"]
  n20 --> n131
  n7 --> n131
  n11 -.-> n131
  n132(["Goose carcass"])
  n132 --> n122
  n133["Goose down"]
  n132 --> n133
  n132 --> n98
  n132 --> n124
  n134["Goose with apples"]
  n132 --> n134
  n135(["Apple"])
  n135 --> n134
  n132 --> n133
  n135 --> n133
  n4 -.-> n134
  n136["Down jacket"]
  n133 --> n136
  n70 --> n136
  n7 --> n136
  n72 -.-> n136
  n112 -.-> n136
  n137(["Moose's body"])
  n137 --> n122
  n137 --> n125
  n137 --> n124
  n137 --> n127
  n11 -.-> n122
  n138["Salted meat"]
  n122 --> n138
  n139["Salt"]
  n139 --> n138
  n140["Salted fish"]
  n139 --> n140
  n74 --> n140
  n141[["Smokehouse"]]
  n61 --> n141
  n94 --> n141
  n14 --> n141
  n7 --> n141
  n72 -.-> n141
  n142["Smoked meat"]
  n122 --> n142
  n141 -.-> n142
  n143["Smoked fish"]
  n74 --> n143
  n141 -.-> n143
  n144(["Pig carcass"])
  n144 --> n122
  n145["Lard"]
  n144 --> n145
  n144 --> n127
  n144 --> n125
  n144 --> n124
  n11 -.-> n122
  n146["Salted lard"]
  n145 --> n146
  n139 --> n146
  n147["Smoked lard"]
  n145 --> n147
  n141 -.-> n147
  n148["Roast with truffle"]
  n122 --> n148
  n149(["Truffle"])
  n149 --> n148
  n150{{"Fat or butter"}}
  n150 --> n148
  n4 -.-> n148
  n35 -.-> n148
  n151["Bone glue"]
  n124 --> n151
  n20 --> n151
  n4 -.-> n151
  n35 -.-> n151
  n152["Leather"]
  n125 --> n152
  n127 --> n152
  n121 -.-> n152
  n153["Paper"]
  n8 --> n153
  n121 -.-> n153
  n154["Dried berries"]
  n155{{"Berries (any)"}}
  n155 --> n154
  n121 -.-> n154
  n156["Dried mushrooms"]
  n3 --> n156
  n121 -.-> n156
  n157["Pastila"]
  n135 --> n157
  n121 -.-> n157
  n135 --> n157
  n155 --> n157
  n121 -.-> n157
  n158["Nettle salve"]
  n159(["Nettle leaves"])
  n159 --> n158
  n127 --> n158
  n4 -.-> n158
  n35 -.-> n158
  n160["Dried pears"]
  n161(["Pear"])
  n161 --> n160
  n121 -.-> n160
  n162["Prunes"]
  n163(["Plums"])
  n163 --> n162
  n121 -.-> n162
  n164["Puffball powder"]
  n165(["Puffball"])
  n165 --> n164
  n121 -.-> n164
  n166(["Sundew leaves"])
  n166 --> n151
  n20 --> n151
  n4 -.-> n151
  n35 -.-> n151
  n167(["Driftwood"])
  n167 --> n14
  n72 -.-> n14
  n22 -.-> n14
  n168["Dried seaweed"]
  n169(["Seaweed"])
  n169 --> n168
  n121 -.-> n168
  n170[["Compost bin"]]
  n14 --> n170
  n20 --> n170
  n7 --> n170
  n72 -.-> n170
  n171["Compost"]
  n172(["Rot"])
  n172 --> n171
  n170 -.-> n171
  n169 --> n171
  n170 -.-> n171
  n8 --> n171
  n170 -.-> n171
  n173(["Manure"])
  n173 --> n171
  n8 --> n171
  n170 -.-> n171
  n174(["Weeds"])
  n174 --> n171
  n170 -.-> n171
  n174 --> n8
  n175[["Grass bedding"]]
  n8 --> n175
  n7 --> n175
  n176[["Fur sleeping bag"]]
  n125 --> n176
  n7 --> n176
  n112 -.-> n176
  n177["Game board"]
  n14 --> n177
  n20 --> n177
  n11 -.-> n177
  n178[["Game table"]]
  n14 --> n178
  n20 --> n178
  n72 -.-> n178
  n179["Pack of cards"]
  n153 --> n179
  n11 -.-> n179
  n180[["Card table"]]
  n14 --> n180
  n70 --> n180
  n20 --> n180
  n72 -.-> n180
  n181["Blank book"]
  n153 --> n181
  n152 --> n181
  n70 --> n181
  n72 -.-> n181
  n182[["Treasure chest"]]
  n14 --> n182
  n153 --> n182
  n183["Tallow candle"]
  n127 --> n183
  n8 --> n183
  n184["Baked pumpkin"]
  n185(["Pumpkin"])
  n185 --> n184
  n4 -.-> n184
  n186["Pumpkin lantern"]
  n185 --> n186
  n183 --> n186
  n11 -.-> n186
  n187[["Pumpkin scarecrow"]]
  n14 --> n187
  n8 --> n187
  n70 --> n187
  n185 --> n187
  n72 -.-> n187
  n188["Canvas backpack"]
  n70 --> n188
  n152 --> n188
  n7 --> n188
  n112 -.-> n188
  n189["Composite bow"]
  n96 --> n189
  n124 --> n189
  n151 --> n189
  n152 --> n189
  n72 -.-> n189
  n20 --> n97
  n124 --> n97
  n8 --> n97
  n72 -.-> n97
  n190["Carved hare"]
  n24 --> n190
  n11 -.-> n190
  n191["Carved duck"]
  n24 --> n191
  n11 -.-> n191
  n192["Carved horse"]
  n24 --> n192
  n11 -.-> n192
  n193["Carved figure"]
  n24 --> n193
  n11 -.-> n193
  n194["Carved fox"]
  n24 --> n194
  n11 -.-> n194
  n195["Carved deer"]
  n24 --> n195
  n11 -.-> n195
  n196["Carved bear"]
  n24 --> n196
  n11 -.-> n196
  n197[["Figurine shelf"]]
  n14 --> n197
  n72 -.-> n197
  n198[["Fireplace"]]
  n95 --> n198
  n61 --> n198
  n94 --> n198
  n72 -.-> n198
  n199["Floating lantern"]
  n70 --> n199
  n20 --> n199
  n183 --> n199
  n200[["Forge"]]
  n95 --> n200
  n61 --> n200
  n94 --> n200
  n72 -.-> n200
  n201["Copper ingot"]
  n202(["Copper ore"])
  n202 --> n201
  n29 --> n201
  n200 -.-> n201
  n203["Glass"]
  n67 --> n203
  n29 --> n203
  n200 -.-> n203
  n204["Bloom"]
  n205(["Iron ore"])
  n205 --> n204
  n29 --> n204
  n93 -.-> n204
  n206["Iron ingot"]
  n204 --> n206
  n29 --> n206
  n200 -.-> n206
  n207["Packs"]
  n152 --> n207
  n70 --> n207
  n7 --> n207
  n72 -.-> n207
  n112 -.-> n207
  n208["Cart"]
  n14 --> n208
  n206 --> n208
  n152 --> n208
  n7 --> n208
  n72 -.-> n208
  n22 -.-> n208
  n209["Saddle"]
  n152 --> n209
  n14 --> n209
  n206 --> n209
  n7 --> n209
  n72 -.-> n209
  n112 -.-> n209
  n210["Saddlebags"]
  n152 --> n210
  n70 --> n210
  n7 --> n210
  n72 -.-> n210
  n112 -.-> n210
  n211["Steel ingot"]
  n206 --> n211
  n29 --> n211
  n93 -.-> n211
  n212{{"crucible (any)"}}
  n212 -.-> n211
  n213["Tin ingot"]
  n214(["Tin ore"])
  n214 --> n213
  n29 --> n213
  n200 -.-> n213
  n215["Bottle for a message"]
  n216["Glass bottle"]
  n216 --> n215
  n20 --> n215
  n203 --> n216
  n200 -.-> n216
  n217[["Anvil"]]
  n206 --> n217
  n24 --> n217
  n72 -.-> n217
  n218["Gold ingot"]
  n219(["Gold ore"])
  n219 --> n218
  n29 --> n218
  n200 -.-> n218
  n220["Gold block"]
  n218 --> n220
  n217 -.-> n220
  n221["Platinum ingot"]
  n222(["Platinum ore"])
  n222 --> n221
  n29 --> n221
  n200 -.-> n221
  n223["Platinum block"]
  n221 --> n223
  n217 -.-> n223
  n224["Silver ingot"]
  n225(["Silver ore"])
  n225 --> n224
  n29 --> n224
  n200 -.-> n224
  n226["Silver block"]
  n224 --> n226
  n217 -.-> n226
  n227[["Bellows"]]
  n152 --> n227
  n14 --> n227
  n7 --> n227
  n72 -.-> n227
  n228["Turquoise beads"]
  n229(["Turquoise"])
  n229 --> n228
  n7 --> n228
  n11 -.-> n228
  n230["Amethyst pendant"]
  n231(["Amethyst"])
  n231 --> n230
  n224 --> n230
  n7 --> n230
  n217 -.-> n230
  n232["Topaz bracelet"]
  n233(["Topaz"])
  n233 --> n232
  n218 --> n232
  n217 -.-> n232
  n234["Emerald ring"]
  n235(["Emerald"])
  n235 --> n234
  n218 --> n234
  n217 -.-> n234
  n236["Ruby diadem"]
  n237(["Ruby"])
  n237 --> n236
  n218 --> n236
  n217 -.-> n236
  n238["Glass jar"]
  n203 --> n238
  n7 --> n238
  n72 -.-> n238
  n239["Mushroom lamp"]
  n238 --> n239
  n240(["Glowing mushroom"])
  n240 --> n239
  n241["Gold pan"]
  n24 --> n241
  n11 -.-> n241
  n14 --> n241
  n72 -.-> n241
  n242["Copper gold pan"]
  n201 --> n242
  n72 -.-> n242
  n243(["Grains of gold"])
  n243 --> n218
  n29 --> n218
  n200 -.-> n218
  n244["Rope with a grappling hook"]
  n201 --> n244
  n7 --> n244
  n72 -.-> n244
  n245[["Greenhouse"]]
  n203 --> n245
  n14 --> n245
  n7 --> n245
  n72 -.-> n245
  n246[["Hatch"]]
  n14 --> n246
  n72 -.-> n246
  n247[["Hatch 2×2"]]
  n14 --> n247
  n72 -.-> n247
  n248["Fur hat"]
  n125 --> n248
  n7 --> n248
  n72 -.-> n248
  n112 -.-> n248
  n249["Fur coat"]
  n125 --> n249
  n152 --> n249
  n7 --> n249
  n72 -.-> n249
  n112 -.-> n249
  n250["Leather trousers"]
  n152 --> n250
  n7 --> n250
  n72 -.-> n250
  n112 -.-> n250
  n251["Fur boots"]
  n125 --> n251
  n152 --> n251
  n7 --> n251
  n72 -.-> n251
  n112 -.-> n251
  n252["Leather hat"]
  n152 --> n252
  n7 --> n252
  n72 -.-> n252
  n112 -.-> n252
  n253["Leather vest"]
  n152 --> n253
  n7 --> n253
  n72 -.-> n253
  n112 -.-> n253
  n254["Leather apron"]
  n152 --> n254
  n7 --> n254
  n72 -.-> n254
  n112 -.-> n254
  n255["Sandals"]
  n152 --> n255
  n7 --> n255
  n72 -.-> n255
  n112 -.-> n255
  n256["Moccasins"]
  n152 --> n256
  n7 --> n256
  n72 -.-> n256
  n112 -.-> n256
  n257["High boots"]
  n152 --> n257
  n7 --> n257
  n72 -.-> n257
  n112 -.-> n257
  n258["Stone hoe"]
  n54 --> n258
  n20 --> n258
  n7 --> n258
  n259["Copper hoe"]
  n201 --> n259
  n14 --> n259
  n72 -.-> n259
  n260["Iron hoe"]
  n206 --> n260
  n14 --> n260
  n217 -.-> n260
  n261["Ice lantern"]
  n262(["Ice"])
  n262 --> n261
  n183 --> n261
  n11 -.-> n261
  n263[["Ice swan"]]
  n262 --> n263
  n11 -.-> n263
  n264[["Ice deer"]]
  n262 --> n264
  n11 -.-> n264
  n265[["Ice mammoth"]]
  n262 --> n265
  n11 -.-> n265
  n266["Berry ice"]
  n262 --> n266
  n155 --> n266
  n267["Ice pick"]
  n20 --> n267
  n61 --> n267
  n7 --> n267
  n268["Ice auger"]
  n201 --> n268
  n14 --> n268
  n72 -.-> n268
  n269["Winter rod"]
  n20 --> n269
  n7 --> n269
  n54 --> n269
  n270["Ivory-handled axe"]
  n211 --> n270
  n271(["Mammoth tusk"])
  n271 --> n270
  n217 -.-> n270
  n272["Ivory-handled pickaxe"]
  n211 --> n272
  n271 --> n272
  n217 -.-> n272
  n273["Ivory-handled shovel"]
  n211 --> n273
  n271 --> n273
  n217 -.-> n273
  n274["Ivory-handled knife"]
  n211 --> n274
  n271 --> n274
  n217 -.-> n274
  n275["Ivory-handled sword"]
  n211 --> n275
  n271 --> n275
  n217 -.-> n275
  n276["Ivory flute"]
  n271 --> n276
  n11 -.-> n276
  n277["Ivory seal"]
  n271 --> n277
  n11 -.-> n277
  n278["Ivory owl"]
  n271 --> n278
  n11 -.-> n278
  n279["Ivory mammoth"]
  n271 --> n279
  n11 -.-> n279
  n280[["Tusk arch"]]
  n271 --> n280
  n61 --> n280
  n72 -.-> n280
  n281["Shell beads"]
  n282(["Seashell"])
  n282 --> n281
  n7 --> n281
  n11 -.-> n281
  n283["Tooth necklace"]
  n128 --> n283
  n7 --> n283
  n11 -.-> n283
  n284["Bone amulet"]
  n124 --> n284
  n7 --> n284
  n11 -.-> n284
  n285["Braided bracelet"]
  n7 --> n285
  n286["Copper ring"]
  n201 --> n286
  n72 -.-> n286
  n287["Feather ornament"]
  n98 --> n287
  n7 --> n287
  n288[["Kiln"]]
  n61 --> n288
  n94 --> n288
  n72 -.-> n288
  n94 --> n95
  n288 -.-> n95
  n24 --> n29
  n288 -.-> n29
  n289["Tar"]
  n24 --> n289
  n24 --> n29
  n288 -.-> n289
  n35 -.-> n289
  n290["Raft"]
  n24 --> n290
  n7 --> n290
  n291["Rowing boat"]
  n14 --> n291
  n289 --> n291
  n72 -.-> n291
  n292[["Drip barrel"]]
  n14 --> n292
  n7 --> n292
  n289 --> n292
  n72 -.-> n292
  n293["Fire arrow"]
  n97 --> n293
  n70 --> n293
  n289 --> n293
  n72 -.-> n293
  n294["Small fishing net"]
  n7 --> n294
  n61 --> n294
  n295["Fishing net"]
  n7 --> n295
  n70 --> n295
  n61 --> n295
  n296["Big fishing net"]
  n7 --> n296
  n289 --> n296
  n61 --> n296
  n297["Kite"]
  n20 --> n297
  n70 --> n297
  n7 --> n297
  n72 -.-> n297
  n298["Lantern"]
  n203 --> n298
  n201 --> n298
  n289 --> n298
  n72 -.-> n298
  n299["Leather bag"]
  n152 --> n299
  n7 --> n299
  n112 -.-> n299
  n300["Leather sling"]
  n152 --> n300
  n7 --> n300
  n112 -.-> n300
  n301["Fish spear"]
  n20 --> n301
  n124 --> n301
  n7 --> n301
  n302["Long rope"]
  n206 --> n302
  n7 --> n302
  n72 -.-> n302
  n303[["Loom"]]
  n14 --> n303
  n20 --> n303
  n7 --> n303
  n72 -.-> n303
  n7 --> n70
  n303 -.-> n70
  n304[["Table"]]
  n14 --> n304
  n72 -.-> n304
  n305[["Stool"]]
  n14 --> n305
  n72 -.-> n305
  n306[["Bed"]]
  n14 --> n306
  n70 --> n306
  n72 -.-> n306
  n307[["Cupboard"]]
  n14 --> n307
  n72 -.-> n307
  n308[["Wide cupboard"]]
  n14 --> n308
  n72 -.-> n308
  n309[["Barrel"]]
  n14 --> n309
  n7 --> n309
  n72 -.-> n309
  n310[["Rug"]]
  n70 --> n310
  n303 -.-> n310
  n311[["Pillow"]]
  n70 --> n311
  n98 --> n311
  n112 -.-> n311
  n312[["Chair"]]
  n14 --> n312
  n72 -.-> n312
  n313[["Bench"]]
  n14 --> n313
  n72 -.-> n313
  n314[["Hide rug"]]
  n125 --> n314
  n72 -.-> n314
  n315[["Hide on the wall"]]
  n125 --> n315
  n20 --> n315
  n7 --> n315
  n72 -.-> n315
  n316[["Brine tub"]]
  n14 --> n316
  n7 --> n316
  n61 --> n316
  n72 -.-> n316
  n317[["Stone bench"]]
  n85 --> n317
  n72 -.-> n317
  n318[["Stone table"]]
  n85 --> n318
  n72 -.-> n318
  n319[["Stone bed"]]
  n85 --> n319
  n70 --> n319
  n72 -.-> n319
  n320[["Iron chair"]]
  n206 --> n320
  n70 --> n320
  n217 -.-> n320
  n321[["Iron bed"]]
  n206 --> n321
  n70 --> n321
  n217 -.-> n321
  n322[["Safe"]]
  n206 --> n322
  n217 -.-> n322
  n323[["Dutch stove"]]
  n95 --> n323
  n206 --> n323
  n94 --> n323
  n72 -.-> n323
  n324["Door wreath"]
  n20 --> n324
  n7 --> n324
  n325[["Bookcase"]]
  n14 --> n325
  n72 -.-> n325
  n326[["Wide bookcase"]]
  n14 --> n326
  n72 -.-> n326
  n327[["Wall shelf"]]
  n14 --> n327
  n7 --> n327
  n72 -.-> n327
  n328[["Feather bed"]]
  n31 --> n328
  n70 --> n328
  n112 -.-> n328
  n70 --> n311
  n31 --> n311
  n112 -.-> n311
  n329["Swimming vest"]
  n31 --> n329
  n70 --> n329
  n7 --> n329
  n112 -.-> n329
  n330["Sky iron knife"]
  n331(["Meteoric iron"])
  n331 --> n330
  n14 --> n330
  n217 -.-> n330
  n332["Pallasite lamp"]
  n331 --> n332
  n203 --> n332
  n183 --> n332
  n217 -.-> n332
  n333["Singing bowl"]
  n331 --> n333
  n70 --> n333
  n217 -.-> n333
  n334["Piece of the sky"]
  n331 --> n334
  n14 --> n334
  n217 -.-> n334
  n335[["Small mosaic tile"]]
  n85 --> n335
  n72 -.-> n335
  n84 -.-> n335
  n336[["Mosaic tile"]]
  n85 --> n336
  n72 -.-> n336
  n84 -.-> n336
  n337[["Large mosaic tile"]]
  n85 --> n337
  n72 -.-> n337
  n84 -.-> n337
  n338["White pebbles"]
  n88 --> n338
  n72 -.-> n338
  n84 -.-> n338
  n339["Grey pebbles"]
  n61 --> n339
  n72 -.-> n339
  n84 -.-> n339
  n340["Black pebbles"]
  n83 --> n340
  n72 -.-> n340
  n84 -.-> n340
  n341["Red pebbles"]
  n95 --> n341
  n72 -.-> n341
  n84 -.-> n341
  n342["Yellow pebbles"]
  n343(["Ochre"])
  n343 --> n342
  n72 -.-> n342
  n84 -.-> n342
  n344["Teal pebbles"]
  n229 --> n344
  n72 -.-> n344
  n84 -.-> n344
  n345["Green pebbles"]
  n346(["Soapstone"])
  n346 --> n345
  n72 -.-> n345
  n84 -.-> n345
  n347["Violet pebbles"]
  n231 --> n347
  n72 -.-> n347
  n84 -.-> n347
  n348["Blank note"]
  n153 --> n348
  n29 --> n348
  n349[["Note board"]]
  n14 --> n349
  n20 --> n349
  n72 -.-> n349
  n350[["Wall note board"]]
  n14 --> n350
  n72 -.-> n350
  n351["Obsidian knife"]
  n352[["Obsidian"]]
  n352 --> n351
  n20 --> n351
  n7 --> n351
  n72 -.-> n351
  n353["Obsidian sword"]
  n352 --> n353
  n14 --> n353
  n7 --> n353
  n72 -.-> n353
  n354[["Obsidian mirror"]]
  n352 --> n354
  n67 --> n354
  n72 -.-> n354
  n355[["Small canvas"]]
  n70 --> n355
  n14 --> n355
  n72 -.-> n355
  n356[["Wide canvas"]]
  n70 --> n356
  n14 --> n356
  n72 -.-> n356
  n357[["Tall canvas"]]
  n70 --> n357
  n14 --> n357
  n72 -.-> n357
  n358[["Large canvas"]]
  n70 --> n358
  n14 --> n358
  n72 -.-> n358
  n359[["Tiny canvas"]]
  n70 --> n359
  n14 --> n359
  n72 -.-> n359
  n360[["Strip canvas"]]
  n70 --> n360
  n14 --> n360
  n72 -.-> n360
  n361[["Narrow canvas"]]
  n70 --> n361
  n14 --> n361
  n72 -.-> n361
  n362[["Broad canvas"]]
  n70 --> n362
  n14 --> n362
  n72 -.-> n362
  n363[["Full-length canvas"]]
  n70 --> n363
  n14 --> n363
  n72 -.-> n363
  n364[["Huge canvas"]]
  n70 --> n364
  n14 --> n364
  n72 -.-> n364
  n365[["Potter's wheel"]]
  n14 --> n365
  n61 --> n365
  n20 --> n365
  n72 -.-> n365
  n366["Raw pot"]
  n94 --> n366
  n365 -.-> n366
  n367["Clay pot"]
  n366 --> n367
  n288 -.-> n367
  n368["Raw crucible"]
  n94 --> n368
  n67 --> n368
  n365 -.-> n368
  n369["Crucible"]
  n368 --> n369
  n288 -.-> n369
  n370["Bronze ingot"]
  n201 --> n370
  n213 --> n370
  n29 --> n370
  n200 -.-> n370
  n212 -.-> n370
  n371[["Fish bowl"]]
  n203 --> n371
  n14 --> n371
  n67 --> n371
  n72 -.-> n371
  n372[["Aquarium"]]
  n203 --> n372
  n14 --> n372
  n67 --> n372
  n72 -.-> n372
  n373[["Large aquarium"]]
  n203 --> n373
  n14 --> n373
  n370 --> n373
  n67 --> n373
  n72 -.-> n373
  n374["Stone axe"]
  n54 --> n374
  n20 --> n374
  n7 --> n374
  n72 -.-> n374
  n24 --> n14
  n72 -.-> n14
  n22 -.-> n14
  n375["Deck boards"]
  n14 --> n375
  n72 -.-> n375
  n22 -.-> n375
  n376["Copper axe"]
  n201 --> n376
  n14 --> n376
  n72 -.-> n376
  n377["Bronze axe"]
  n370 --> n377
  n14 --> n377
  n72 -.-> n377
  n378["Iron axe"]
  n206 --> n378
  n14 --> n378
  n217 -.-> n378
  n379["Steel axe"]
  n211 --> n379
  n14 --> n379
  n217 -.-> n379
  n380[["Bell"]]
  n370 --> n380
  n14 --> n380
  n7 --> n380
  n72 -.-> n380
  n381["Pipe"]
  n20 --> n381
  n11 -.-> n381
  n382["Drum"]
  n14 --> n382
  n125 --> n382
  n7 --> n382
  n72 -.-> n382
  n383["Gusli"]
  n14 --> n383
  n7 --> n383
  n72 -.-> n383
  n384["Flute"]
  n20 --> n384
  n7 --> n384
  n11 -.-> n384
  n385["Kalimba"]
  n14 --> n385
  n201 --> n385
  n72 -.-> n385
  n386["Lyre"]
  n14 --> n386
  n7 --> n386
  n72 -.-> n386
  n387["Bells"]
  n370 --> n387
  n14 --> n387
  n7 --> n387
  n72 -.-> n387
  n388["Flint knife"]
  n54 --> n388
  n20 --> n388
  n7 --> n388
  n389["Copper knife"]
  n201 --> n389
  n14 --> n389
  n72 -.-> n389
  n390["Bronze knife"]
  n370 --> n390
  n14 --> n390
  n72 -.-> n390
  n391["Iron knife"]
  n206 --> n391
  n14 --> n391
  n217 -.-> n391
  n392["Steel knife"]
  n211 --> n392
  n14 --> n392
  n217 -.-> n392
  n393["Red planks"]
  n394(["Mahogany log"])
  n394 --> n393
  n72 -.-> n393
  n22 -.-> n393
  n395[["Rocking chair"]]
  n393 --> n395
  n72 -.-> n395
  n396[["Canopy bed"]]
  n393 --> n396
  n70 --> n396
  n328 --> n396
  n72 -.-> n396
  n397[["Grandfather clock"]]
  n393 --> n397
  n203 --> n397
  n370 --> n397
  n72 -.-> n397
  n398["Canoe"]
  n393 --> n398
  n289 --> n398
  n72 -.-> n398
  n399["Herringbone parquet"]
  n14 --> n399
  n393 --> n399
  n72 -.-> n399
  n22 -.-> n399
  n400["Stepped parquet"]
  n14 --> n400
  n393 --> n400
  n72 -.-> n400
  n22 -.-> n400
  n401["Slanting parquet"]
  n14 --> n401
  n393 --> n401
  n72 -.-> n401
  n22 -.-> n401
  n402[["Bronze mirror"]]
  n370 --> n402
  n72 -.-> n402
  n403[["Silver mirror"]]
  n224 --> n403
  n72 -.-> n403
  n404[["Glass mirror"]]
  n203 --> n404
  n14 --> n404
  n72 -.-> n404
  n405["Music box"]
  n14 --> n405
  n370 --> n405
  n72 -.-> n405
  n406["Bone needle"]
  n124 --> n406
  n11 -.-> n406
  n407["Copper needle"]
  n201 --> n407
  n72 -.-> n407
  n408["Bronze needle"]
  n370 --> n408
  n72 -.-> n408
  n409["Iron needle"]
  n206 --> n409
  n217 -.-> n409
  n410["Steel needle"]
  n211 --> n410
  n217 -.-> n410
  n411["Compass"]
  n409 --> n411
  n201 --> n411
  n203 --> n411
  n217 -.-> n411
  n412["Water compass"]
  n413(["Lodestone"])
  n413 --> n412
  n24 --> n412
  n11 -.-> n412
  n406 --> n412
  n24 --> n412
  n11 -.-> n412
  n414["Raw oil lamp"]
  n94 --> n414
  n365 -.-> n414
  n415["Empty oil lamp"]
  n414 --> n415
  n288 -.-> n415
  n416["Stone pickaxe"]
  n54 --> n416
  n20 --> n416
  n7 --> n416
  n72 -.-> n416
  n417["Wooden pickaxe"]
  n20 --> n417
  n7 --> n417
  n418["Copper pickaxe"]
  n201 --> n418
  n14 --> n418
  n72 -.-> n418
  n419["Bronze pickaxe"]
  n370 --> n419
  n14 --> n419
  n72 -.-> n419
  n420["Iron pickaxe"]
  n206 --> n420
  n14 --> n420
  n217 -.-> n420
  n421["Steel pickaxe"]
  n211 --> n421
  n14 --> n421
  n217 -.-> n421
  n422["Amber pendant"]
  n423[["Amber"]]
  n423 --> n422
  n7 --> n422
  n11 -.-> n422
  n424["Gold ring"]
  n218 --> n424
  n217 -.-> n424
  n425["Silver ring"]
  n224 --> n425
  n217 -.-> n425
  n426["Rock crystal pendant"]
  n427(["Rock crystal"])
  n427 --> n426
  n224 --> n426
  n7 --> n426
  n217 -.-> n426
  n428["Gold circlet"]
  n218 --> n428
  n427 --> n428
  n217 -.-> n428
  n429["Gold goblet"]
  n218 --> n429
  n217 -.-> n429
  n430["Silver goblet"]
  n224 --> n430
  n217 -.-> n430
  n431["Wicker quiver"]
  n8 --> n431
  n7 --> n431
  n432["Hide quiver"]
  n125 --> n432
  n7 --> n432
  n112 -.-> n432
  n433["Leather quiver"]
  n152 --> n433
  n7 --> n433
  n370 --> n433
  n72 -.-> n433
  n112 -.-> n433
  n434[["Rain barrel"]]
  n14 --> n434
  n7 --> n434
  n72 -.-> n434
  n435[["Rain catcher"]]
  n20 --> n435
  n152 --> n435
  n7 --> n435
  n72 -.-> n435
  n436["Rope arrow"]
  n97 --> n436
  n54 --> n436
  n7 --> n436
  n72 -.-> n436
  n437[["Sap cup"]]
  n24 --> n437
  n11 -.-> n437
  n438(["Coconut"])
  n438 --> n437
  n11 -.-> n437
  n439["Rubber"]
  n440(["Rubber tree sap"])
  n440 --> n439
  n4 -.-> n439
  n441["Rubber boots"]
  n439 --> n441
  n70 --> n441
  n72 -.-> n441
  n442[["Ball"]]
  n439 --> n442
  n72 -.-> n442
  n443[["Scarecrow"]]
  n14 --> n443
  n8 --> n443
  n70 --> n443
  n72 -.-> n443
  n444["Stone scythe"]
  n54 --> n444
  n20 --> n444
  n7 --> n444
  n72 -.-> n444
  n445["Wooden scythe"]
  n20 --> n445
  n7 --> n445
  n446["Copper scythe"]
  n201 --> n446
  n14 --> n446
  n72 -.-> n446
  n447["Bronze scythe"]
  n370 --> n447
  n14 --> n447
  n72 -.-> n447
  n448["Iron scythe"]
  n206 --> n448
  n14 --> n448
  n217 -.-> n448
  n449["Steel scythe"]
  n211 --> n449
  n14 --> n449
  n217 -.-> n449
  n450["Bronze shears"]
  n370 --> n450
  n72 -.-> n450
  n451["Iron shears"]
  n206 --> n451
  n217 -.-> n451
  n452["Steel shears"]
  n211 --> n452
  n217 -.-> n452
  n453["Wicker shield"]
  n20 --> n453
  n7 --> n453
  n454["Wooden shield"]
  n14 --> n454
  n7 --> n454
  n72 -.-> n454
  n455["Copper shield"]
  n201 --> n455
  n14 --> n455
  n72 -.-> n455
  n456["Bronze shield"]
  n370 --> n456
  n14 --> n456
  n72 -.-> n456
  n457["Iron shield"]
  n206 --> n457
  n14 --> n457
  n217 -.-> n457
  n458["Steel shield"]
  n211 --> n458
  n14 --> n458
  n217 -.-> n458
  n459["Wooden shovel"]
  n14 --> n459
  n20 --> n459
  n72 -.-> n459
  n460["Copper shovel"]
  n201 --> n460
  n14 --> n460
  n72 -.-> n460
  n461["Bronze shovel"]
  n370 --> n461
  n14 --> n461
  n72 -.-> n461
  n462["Iron shovel"]
  n206 --> n462
  n14 --> n462
  n217 -.-> n462
  n463["Steel shovel"]
  n211 --> n463
  n14 --> n463
  n217 -.-> n463
  n464["Stone sickle"]
  n54 --> n464
  n20 --> n464
  n7 --> n464
  n465["Copper sickle"]
  n201 --> n465
  n20 --> n465
  n72 -.-> n465
  n466["Iron sickle"]
  n206 --> n466
  n20 --> n466
  n217 -.-> n466
  n467[["Sign"]]
  n14 --> n467
  n20 --> n467
  n468[["Signpost"]]
  n14 --> n468
  n20 --> n468
  n469[["Wall board"]]
  n14 --> n469
  n72 -.-> n469
  n470["Bone skates"]
  n124 --> n470
  n125 --> n470
  n7 --> n470
  n471["Iron skates"]
  n206 --> n471
  n125 --> n471
  n217 -.-> n471
  n472["Sky lantern"]
  n153 --> n472
  n20 --> n472
  n183 --> n472
  n473["Round sky lantern"]
  n153 --> n473
  n20 --> n473
  n183 --> n473
  n474["Box sky lantern"]
  n153 --> n474
  n20 --> n474
  n183 --> n474
  n475["Snowshoes"]
  n20 --> n475
  n125 --> n475
  n7 --> n475
  n476["Soapstone lamp"]
  n346 --> n476
  n127 --> n476
  n11 -.-> n476
  n477[["Soapstone stove"]]
  n346 --> n477
  n72 -.-> n477
  n478["Flint spear"]
  n20 --> n478
  n54 --> n478
  n7 --> n478
  n479["Bronze spear"]
  n370 --> n479
  n14 --> n479
  n72 -.-> n479
  n480["Iron spear"]
  n206 --> n480
  n14 --> n480
  n217 -.-> n480
  n481[["Spinning wheel"]]
  n14 --> n481
  n20 --> n481
  n7 --> n481
  n72 -.-> n481
  n482["Wool yarn"]
  n483{{"Wool (any)"}}
  n483 --> n482
  n483 --> n482
  n481 -.-> n482
  n482 --> n70
  n303 -.-> n70
  n484["Poncho"]
  n482 --> n484
  n72 -.-> n484
  n112 -.-> n484
  n485["Wool sweater"]
  n482 --> n485
  n72 -.-> n485
  n112 -.-> n485
  n486["Knitted hat"]
  n482 --> n486
  n72 -.-> n486
  n112 -.-> n486
  n487["Wool scarf"]
  n482 --> n487
  n72 -.-> n487
  n112 -.-> n487
  n488["Down shawl"]
  n489(["Goat down"])
  n489 --> n488
  n72 -.-> n488
  n112 -.-> n488
  n490["Felt boots"]
  n491(["Sheep's wool"])
  n491 --> n490
  n72 -.-> n490
  n492["Linen thread"]
  n493(["Flax stems"])
  n493 --> n492
  n493 --> n492
  n481 -.-> n492
  n492 --> n70
  n303 -.-> n70
  n494(["Spider's silk"])
  n494 --> n492
  n495[["Stone statue"]]
  n85 --> n495
  n72 -.-> n495
  n84 -.-> n495
  n496["Sulphur torch"]
  n20 --> n496
  n70 --> n496
  n497(["Sulphur"])
  n497 --> n496
  n498["Sulphur lantern"]
  n203 --> n498
  n201 --> n498
  n497 --> n498
  n72 -.-> n498
  n499[["Sundial"]]
  n85 --> n499
  n201 --> n499
  n72 -.-> n499
  n500["Wooden sword"]
  n20 --> n500
  n7 --> n500
  n501["Stone sword"]
  n54 --> n501
  n20 --> n501
  n7 --> n501
  n72 -.-> n501
  n502["Copper sword"]
  n201 --> n502
  n14 --> n502
  n72 -.-> n502
  n503["Bronze sword"]
  n370 --> n503
  n14 --> n503
  n72 -.-> n503
  n504["Iron sword"]
  n206 --> n504
  n14 --> n504
  n217 -.-> n504
  n505["Steel sword"]
  n211 --> n505
  n14 --> n505
  n217 -.-> n505
  n506["Jug"]
  n366 --> n506
  n288 -.-> n506
  n507["Mugs"]
  n366 --> n507
  n288 -.-> n507
  n508["Candlestick"]
  n206 --> n508
  n183 --> n508
  n217 -.-> n508
  n509["Bouquet"]
  n510(["Wild flowers"])
  n510 --> n509
  n8 --> n509
  n511["Wreath of wild flowers"]
  n510 --> n511
  n8 --> n511
  n512["Vase of flowers"]
  n367 --> n512
  n509 --> n512
  n513["Flour"]
  n514(["Seed"])
  n514 --> n513
  n515["Flatbread"]
  n513 --> n515
  n288 -.-> n515
  n516["Bread in a bowl"]
  n14 --> n516
  n515 --> n516
  n72 -.-> n516
  n517["Salted roe"]
  n75 --> n517
  n139 --> n517
  n518["Flatbread with roe"]
  n515 --> n518
  n517 --> n518
  n75 --> n55
  n519["Primrose tea"]
  n520(["Evening primrose flowers"])
  n520 --> n519
  n4 -.-> n519
  n35 -.-> n519
  n521["Flower wreath"]
  n520 --> n521
  n8 --> n521
  n522[["Framed flower"]]
  n520 --> n522
  n14 --> n522
  n72 -.-> n522
  n367 --> n512
  n520 --> n512
  n523["Hanging basket of wild flowers"]
  n20 --> n523
  n16 --> n523
  n7 --> n523
  n510 --> n523
  n524["Hanging basket of yellow flowers"]
  n20 --> n524
  n16 --> n524
  n7 --> n524
  n525(["Yellow flower seeds"])
  n525 --> n524
  n526["Hanging basket of white flowers"]
  n20 --> n526
  n16 --> n526
  n7 --> n526
  n527(["White flower seeds"])
  n527 --> n526
  n528["Hanging basket of red flowers"]
  n20 --> n528
  n16 --> n528
  n7 --> n528
  n529(["Red flower seeds"])
  n529 --> n528
  n530["Hanging basket of pink flowers"]
  n20 --> n530
  n16 --> n530
  n7 --> n530
  n531(["Pink flower seeds"])
  n531 --> n530
  n532["Hanging basket of orange flowers"]
  n20 --> n532
  n16 --> n532
  n7 --> n532
  n533(["Orange flower seeds"])
  n533 --> n532
  n534["Hanging basket of violet flowers"]
  n20 --> n534
  n16 --> n534
  n7 --> n534
  n535(["Violet flower seeds"])
  n535 --> n534
  n536["Hanging basket of blue flowers"]
  n20 --> n536
  n16 --> n536
  n7 --> n536
  n537(["Blue flower seeds"])
  n537 --> n536
  n538["Poppy-seed roll"]
  n513 --> n538
  n539(["Poppy seeds"])
  n539 --> n538
  n288 -.-> n538
  n540[["Hand quern"]]
  n85 --> n540
  n14 --> n540
  n20 --> n540
  n72 -.-> n540
  n514 --> n513
  n540 -.-> n513
  n33 --> n513
  n540 -.-> n513
  n541["Roasted seeds"]
  n542(["Sunflower seeds"])
  n542 --> n541
  n4 -.-> n541
  n543["Sunflower oil"]
  n542 --> n543
  n540 -.-> n543
  n544["Tar torch"]
  n20 --> n544
  n70 --> n544
  n289 --> n544
  n545["Tarred cloak"]
  n70 --> n545
  n289 --> n545
  n7 --> n545
  n72 -.-> n545
  n112 -.-> n545
  n546[["Hide tent"]]
  n125 --> n546
  n7 --> n546
  n20 --> n546
  n547[["Canvas tent"]]
  n70 --> n547
  n7 --> n547
  n20 --> n547
  n112 -.-> n547
  n548[["Straw target"]]
  n8 --> n548
  n7 --> n548
  n14 --> n548
  n72 -.-> n548
  n549[["Straw dummy"]]
  n24 --> n549
  n8 --> n549
  n7 --> n549
  n72 -.-> n549
  n550["Watering can"]
  n14 --> n550
  n7 --> n550
  n72 -.-> n550
  n551["Copper watering can"]
  n201 --> n551
  n72 -.-> n551
  n552["Iron watering can"]
  n206 --> n552
  n217 -.-> n552
  n553["Waterskin"]
  n152 --> n553
  n7 --> n553
  n112 -.-> n553
  n554["Waterskin with water"]
  n555(["Waterskin with sea water"])
  n555 --> n554
  n4 -.-> n554
  n556[["Nest"]]
  n14 --> n556
  n8 --> n556
  n557[["Wicker coop"]]
  n20 --> n557
  n8 --> n557
  n558[["Plank coop"]]
  n14 --> n558
  n8 --> n558
  n7 --> n558
  n72 -.-> n558
  n559["Boiled egg"]
  n560(["Egg"])
  n560 --> n559
  n554 --> n559
  n560 --> n553
  n554 --> n553
  n4 -.-> n559
  n35 -.-> n559
  n561["Fried eggs"]
  n560 --> n561
  n150 --> n561
  n4 -.-> n561
  n35 -.-> n561
  n562["Mushroom omelette"]
  n560 --> n562
  n3 --> n562
  n4 -.-> n562
  n35 -.-> n562
  n563(["Ostrich's body"])
  n563 --> n122
  n563 --> n98
  n563 --> n125
  n563 --> n124
  n563 --> n127
  n11 -.-> n122
  n564(["Ostrich's egg"])
  n564 --> n561
  n150 --> n561
  n4 -.-> n561
  n35 -.-> n561
  n564 --> n562
  n3 --> n562
  n4 -.-> n562
  n35 -.-> n562
  n565["Baked shellfish"]
  n566(["Clam"])
  n566 --> n565
  n20 --> n565
  n4 -.-> n565
  n567(["Pearl mussel"])
  n567 --> n565
  n20 --> n565
  n568["Pearl"]
  n567 --> n568
  n20 --> n568
  n4 -.-> n565
  n569["Shellfish chowder"]
  n566 --> n569
  n30 --> n569
  n554 --> n569
  n566 --> n553
  n30 --> n553
  n554 --> n553
  n4 -.-> n569
  n35 -.-> n569
  n567 --> n569
  n30 --> n569
  n554 --> n569
  n567 --> n553
  n30 --> n553
  n554 --> n553
  n567 --> n568
  n30 --> n568
  n554 --> n568
  n4 -.-> n569
  n35 -.-> n569
  n567 --> n55
  n567 --> n568
  n11 -.-> n55
  n570["Pearl necklace"]
  n568 --> n570
  n7 --> n570
  n11 -.-> n570
  n571["Pearl ring"]
  n568 --> n571
  n224 --> n571
  n217 -.-> n571
  n572["Meat stew"]
  n122 --> n572
  n573(["Turnip"])
  n573 --> n572
  n30 --> n572
  n554 --> n572
  n122 --> n553
  n573 --> n553
  n30 --> n553
  n554 --> n553
  n4 -.-> n572
  n35 -.-> n572
  n122 --> n572
  n574(["Onion"])
  n574 --> n572
  n30 --> n572
  n554 --> n572
  n122 --> n553
  n574 --> n553
  n30 --> n553
  n554 --> n553
  n4 -.-> n572
  n35 -.-> n572
  n575["Fish soup"]
  n30 --> n575
  n554 --> n575
  n74 --> n575
  n30 --> n553
  n554 --> n553
  n74 --> n553
  n4 -.-> n575
  n35 -.-> n575
  n576[["Log hive"]]
  n24 --> n576
  n14 --> n576
  n7 --> n576
  n22 -.-> n576
  n577[["Frame hive"]]
  n14 --> n577
  n20 --> n577
  n7 --> n577
  n72 -.-> n577
  n578["Smoker"]
  n367 --> n578
  n8 --> n578
  n20 --> n578
  n579["Honey"]
  n580(["Honeycomb"])
  n580 --> n579
  n581["Beeswax"]
  n580 --> n581
  n582["Wax candle"]
  n581 --> n582
  n8 --> n582
  n583["Blueberry jam"]
  n584(["Blueberry"])
  n584 --> n583
  n579 --> n583
  n4 -.-> n583
  n35 -.-> n583
  n585["Raspberry jam"]
  n586(["Raspberry"])
  n586 --> n585
  n579 --> n585
  n4 -.-> n585
  n35 -.-> n585
  n587["Currant jam"]
  n588(["Currant"])
  n588 --> n587
  n579 --> n587
  n4 -.-> n587
  n35 -.-> n587
  n589["Cranberry jam"]
  n579 --> n589
  n590{{"Cranberries (any)"}}
  n590 --> n589
  n4 -.-> n589
  n35 -.-> n589
  n591["Rose hip jam"]
  n579 --> n591
  n592{{"Rose hips (any)"}}
  n592 --> n591
  n4 -.-> n591
  n35 -.-> n591
  n593["Rowan jam"]
  n579 --> n593
  n38 --> n593
  n4 -.-> n593
  n35 -.-> n593
  n594["Cherry jam"]
  n595(["Cherries"])
  n595 --> n594
  n579 --> n594
  n4 -.-> n594
  n35 -.-> n594
  n596["Apple jam"]
  n135 --> n596
  n579 --> n596
  n4 -.-> n596
  n35 -.-> n596
  n597["Pear jam"]
  n161 --> n597
  n579 --> n597
  n4 -.-> n597
  n35 -.-> n597
  n598["Plum jam"]
  n163 --> n598
  n579 --> n598
  n4 -.-> n598
  n35 -.-> n598
  n599["Mead wort"]
  n579 --> n599
  n554 --> n599
  n579 --> n553
  n554 --> n553
  n600["Honey gingerbread"]
  n513 --> n600
  n579 --> n600
  n288 -.-> n600
  n601["Ambergris incense"]
  n602(["Ambergris"])
  n602 --> n601
  n581 --> n601
  n603["Ambergris perfume"]
  n602 --> n603
  n127 --> n603
  n510 --> n603
  n604["Cocoa beans"]
  n605(["Cocoa pod"])
  n605 --> n604
  n606["Hot cocoa"]
  n604 --> n606
  n554 --> n606
  n604 --> n553
  n554 --> n553
  n4 -.-> n606
  n35 -.-> n606
  n607["Chocolate"]
  n604 --> n607
  n579 --> n607
  n4 -.-> n607
  n35 -.-> n607
  n608[["Churn"]]
  n14 --> n608
  n20 --> n608
  n7 --> n608
  n72 -.-> n608
  n609["Butter"]
  n610(["Milk"])
  n610 --> n609
  n608 -.-> n609
  n611(["Sour milk"])
  n611 --> n609
  n608 -.-> n609
  n612["Cottage cheese"]
  n611 --> n612
  n4 -.-> n612
  n35 -.-> n612
  n613[["Cheese press"]]
  n14 --> n613
  n61 --> n613
  n7 --> n613
  n72 -.-> n613
  n614["Young cheese"]
  n610 --> n614
  n139 --> n614
  n4 -.-> n614
  n35 -.-> n614
  n615["Milk porridge"]
  n514 --> n615
  n610 --> n615
  n4 -.-> n615
  n35 -.-> n615
  n616["Pancakes"]
  n513 --> n616
  n610 --> n616
  n560 --> n616
  n4 -.-> n616
  n35 -.-> n616
  n617["Syrniki"]
  n612 --> n617
  n513 --> n617
  n560 --> n617
  n4 -.-> n617
  n35 -.-> n617
  n618["Cheese flatbread"]
  n515 --> n618
  n619(["Cheese"])
  n619 --> n618
  n4 -.-> n618
  n620["Cocoa with milk"]
  n604 --> n620
  n610 --> n620
  n4 -.-> n620
  n35 -.-> n620
  n621["Black dye"]
  n29 --> n621
  n554 --> n621
  n29 --> n553
  n554 --> n553
  n4 -.-> n621
  n35 -.-> n621
  n622["Yellow dye"]
  n520 --> n622
  n554 --> n622
  n520 --> n553
  n554 --> n553
  n4 -.-> n622
  n35 -.-> n622
  n623["Pink dye"]
  n554 --> n623
  n590 --> n623
  n554 --> n553
  n590 --> n553
  n4 -.-> n623
  n35 -.-> n623
  n586 --> n623
  n554 --> n623
  n586 --> n553
  n554 --> n553
  n4 -.-> n623
  n35 -.-> n623
  n624["Violet dye"]
  n584 --> n624
  n554 --> n624
  n584 --> n553
  n554 --> n553
  n4 -.-> n624
  n35 -.-> n624
  n625["Brown dye"]
  n34 --> n625
  n554 --> n625
  n34 --> n553
  n554 --> n553
  n4 -.-> n625
  n35 -.-> n625
  n626["White dye"]
  n88 --> n626
  n554 --> n626
  n88 --> n553
  n554 --> n553
  n4 -.-> n626
  n35 -.-> n626
  n627["Grey dye"]
  n628(["Ash"])
  n628 --> n627
  n554 --> n627
  n628 --> n553
  n554 --> n553
  n4 -.-> n627
  n35 -.-> n627
  n629["Green dye"]
  n159 --> n629
  n554 --> n629
  n159 --> n553
  n554 --> n553
  n4 -.-> n629
  n35 -.-> n629
  n630["Ochre dye"]
  n343 --> n630
  n554 --> n630
  n343 --> n553
  n554 --> n553
  n4 -.-> n630
  n35 -.-> n630
  n631["Red dye"]
  n632(["Madder root"])
  n632 --> n631
  n554 --> n631
  n632 --> n553
  n554 --> n553
  n4 -.-> n631
  n35 -.-> n631
  n633["Blue dye"]
  n634(["Woad leaves"])
  n634 --> n633
  n554 --> n633
  n634 --> n553
  n554 --> n553
  n4 -.-> n633
  n35 -.-> n633
  n635["Purple dye"]
  n636(["Murex snail"])
  n636 --> n635
  n554 --> n635
  n636 --> n553
  n554 --> n553
  n4 -.-> n635
  n35 -.-> n635
  n637[["Dye vat"]]
  n14 --> n637
  n7 --> n637
  n554 --> n637
  n14 --> n553
  n7 --> n553
  n554 --> n553
  n72 -.-> n637
  n638["Roof tiles"]
  n94 --> n638
  n288 -.-> n638
  n639["Green roof tiles"]
  n638 --> n639
  n629 --> n639
  n288 -.-> n639
  n640["Slate"]
  n61 --> n640
  n72 -.-> n640
  n84 -.-> n640
  n640 --> n340
  n72 -.-> n340
  n84 -.-> n340
  n641[["Fermenting barrel"]]
  n14 --> n641
  n20 --> n641
  n7 --> n641
  n72 -.-> n641
  n642["Kvass wort"]
  n515 --> n642
  n554 --> n642
  n515 --> n553
  n554 --> n553
  n643["Turnip in brine"]
  n573 --> n643
  n139 --> n643
  n644["Carrot in brine"]
  n30 --> n644
  n139 --> n644
  n645["Cabbage in brine"]
  n646(["Cabbage"])
  n646 --> n645
  n139 --> n645
  n647["Beet in brine"]
  n648(["Beet"])
  n648 --> n647
  n139 --> n647
  n649["Apple juice"]
  n135 --> n649
  n650["Beer wort"]
  n514 --> n650
  n554 --> n650
  n514 --> n553
  n554 --> n553
  n4 -.-> n650
  n35 -.-> n650
  n651["Pickled mushrooms"]
  n652(["Vinegar"])
  n652 --> n651
  n3 --> n651
  n653["Dried thyme"]
  n654(["Thyme sprigs"])
  n654 --> n653
  n121 -.-> n653
  n655["Dried mint"]
  n656(["Mint sprigs"])
  n656 --> n655
  n121 -.-> n655
  n657["Thyme tea"]
  n653 --> n657
  n554 --> n657
  n653 --> n553
  n554 --> n553
  n4 -.-> n657
  n35 -.-> n657
  n658["Mint tea"]
  n655 --> n658
  n554 --> n658
  n655 --> n553
  n554 --> n553
  n4 -.-> n658
  n35 -.-> n658
  n659["Dried fireweed"]
  n660(["Fireweed leaves"])
  n660 --> n659
  n121 -.-> n659
  n661["Fireweed tea"]
  n659 --> n661
  n554 --> n661
  n659 --> n553
  n554 --> n553
  n4 -.-> n661
  n35 -.-> n661
  n662["Herbal blend"]
  n653 --> n662
  n655 --> n662
  n659 --> n662
  n554 --> n662
  n653 --> n553
  n655 --> n553
  n659 --> n553
  n554 --> n553
  n4 -.-> n662
  n35 -.-> n662
  n663["Healing balm"]
  n158 --> n663
  n653 --> n663
  n16 --> n663
  n4 -.-> n663
  n35 -.-> n663
  n122 --> n138
  n652 --> n138
  n652 --> n140
  n74 --> n140
  n664["Golden root tea"]
  n665(["Golden root"])
  n665 --> n664
  n554 --> n664
  n665 --> n553
  n554 --> n553
  n4 -.-> n664
  n35 -.-> n664
  n666["Cloudberry jam"]
  n667(["Cloudberry"])
  n667 --> n666
  n579 --> n666
  n4 -.-> n666
  n35 -.-> n666
  n668["Blue-green dye"]
  n669(["Copperwort"])
  n669 --> n668
  n554 --> n668
  n669 --> n553
  n554 --> n553
  n4 -.-> n668
  n35 -.-> n668
  n670["Rust dye"]
  n671(["Rustwort"])
  n671 --> n670
  n554 --> n670
  n671 --> n553
  n554 --> n553
  n4 -.-> n670
  n35 -.-> n670
  n672["Slate dye"]
  n673(["Tinwort"])
  n673 --> n672
  n554 --> n672
  n673 --> n553
  n554 --> n553
  n4 -.-> n672
  n35 -.-> n672
  n674["Silver dye"]
  n675(["Silverweed"])
  n675 --> n674
  n554 --> n674
  n675 --> n553
  n554 --> n553
  n4 -.-> n674
  n35 -.-> n674
  n676["Gold dye"]
  n677(["Goldbloom"])
  n677 --> n676
  n554 --> n676
  n677 --> n553
  n554 --> n553
  n4 -.-> n676
  n35 -.-> n676
  n678["Rosehip tea"]
  n554 --> n678
  n592 --> n678
  n554 --> n553
  n592 --> n553
  n4 -.-> n678
  n35 -.-> n678
  n679["Vegetable stew"]
  n573 --> n679
  n30 --> n679
  n680(["Peas"])
  n680 --> n679
  n554 --> n679
  n573 --> n553
  n30 --> n553
  n680 --> n553
  n554 --> n553
  n4 -.-> n679
  n35 -.-> n679
  n681["Mushroom stew"]
  n573 --> n681
  n554 --> n681
  n3 --> n681
  n573 --> n553
  n554 --> n553
  n3 --> n553
  n4 -.-> n681
  n35 -.-> n681
  n682["Shchi"]
  n646 --> n682
  n6 --> n682
  n574 --> n682
  n554 --> n682
  n646 --> n553
  n6 --> n553
  n574 --> n553
  n554 --> n553
  n4 -.-> n682
  n35 -.-> n682
  n683["Borscht"]
  n648 --> n683
  n646 --> n683
  n6 --> n683
  n574 --> n683
  n554 --> n683
  n648 --> n553
  n646 --> n553
  n6 --> n553
  n574 --> n553
  n554 --> n553
  n4 -.-> n683
  n35 -.-> n683
  n555 --> n554
  n555 --> n139
  n4 -.-> n554
  n35 -.-> n554
  n684[["Crayfish trap"]]
  n20 --> n684
  n7 --> n684
  n685["Boiled crayfish"]
  n686(["Crayfish"])
  n686 --> n685
  n554 --> n685
  n686 --> n553
  n554 --> n553
  n4 -.-> n685
  n35 -.-> n685
  n687["Crayfish soup"]
  n686 --> n687
  n30 --> n687
  n554 --> n687
  n686 --> n553
  n30 --> n553
  n554 --> n553
  n4 -.-> n687
  n35 -.-> n687
  n19 --> n554
  n553 --> n554
  n4 -.-> n554
  n35 -.-> n554
  n688[["Well"]]
  n61 --> n688
  n24 --> n688
  n14 --> n688
  n7 --> n688
  n72 -.-> n688
  n689["Bucket"]
  n14 --> n689
  n7 --> n689
  n72 -.-> n689
  n690[["Wind chime"]]
  n201 --> n690
  n14 --> n690
  n7 --> n690
  n72 -.-> n690
  n282 --> n690
  n167 --> n690
  n7 --> n690
  n691[["Window"]]
  n14 --> n691
  n203 --> n691
  n72 -.-> n691
  n692[["Window 1×2"]]
  n14 --> n692
  n203 --> n692
  n72 -.-> n692
  n693[["Window 2×1"]]
  n14 --> n693
  n203 --> n693
  n72 -.-> n693
  n694[["Window 2×2"]]
  n14 --> n694
  n203 --> n694
  n72 -.-> n694
  n695[["Window 3×2"]]
  n14 --> n695
  n203 --> n695
  n72 -.-> n695
  n696[["Little rug"]]
  n70 --> n696
  n303 -.-> n696
  n697[["Wide rug"]]
  n70 --> n697
  n303 -.-> n697
  n698[["Large rug"]]
  n70 --> n698
  n303 -.-> n698
  n699[["Runner rug"]]
  n70 --> n699
  n303 -.-> n699
  n700[["Zip line post"]]
  n24 --> n700
  n61 --> n700
  n7 --> n700
  n72 -.-> n700
  n701[["Zip line trestle"]]
  n24 --> n701
  n7 --> n701
  n72 -.-> n701
  n702[["Zip line gate"]]
  n24 --> n702
  n14 --> n702
  n7 --> n702
  n72 -.-> n702
  n703["Zip line rope"]
  n201 --> n703
  n14 --> n703
  n7 --> n703
  n72 -.-> n703
```
