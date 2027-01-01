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
| 0 | Rot, Cross, Stone cross, Headstone, Cairn, Collectible card, Heap under the bats, Bat droppings, Beaver lodge, Wolf den, Fox den, Rabbit burrow, Bear den, Deer bed, Boar bed, Puppy in your arms, Eagle's nest, Fennec's burrow, Kitten in your arms, Caught mouse, Marmots' burrow, Molehill, Pika's hay, Snow leopard's lay, Stag antlers, Moose antlers, Ibex horns, Gazelle horns, Yak horns, Boar tusks, Bear claw, Wolf fang, Crocodile skull, Lock of a lion's mane, Ostrich plume, Golden eagle feather, Viper slough, Feather grass, Red tulip bulb, Yellow tulip bulb, White tulip bulb, Pink tulip bulb, Poppy seeds, Copperwort, Copperwort seeds, Blueberry, Prickly pear fruit, Cactus seeds, Cattail seeds, Clover seeds, Cranberry, Frosted cranberries, Cranberry seeds, Currant, Fern spores, Herb seeds, Sedge seeds, Tall grass seeds, Meadow herb seeds, Yellow flower seeds, White flower seeds, Red flower seeds, Pink flower seeds, Orange flower seeds, Violet flower seeds, Blue flower seeds, Beet seeds, Beet, Cabbage seeds, Cabbage, Carrot seeds, Carrot, Ivy, Madder root, Madder seeds, Mimosa seeds, Monstera seeds, Mushroom, Glowing mushroom, Morels, Honey fungus, Porcini, Chanterelles, Fly agaric, Mushroom spores, Glowing mushroom spores, Morel spores, Honey fungus spores, Porcini spores, Chanterelle spores, Fly agaric spores, Onion seeds, Onion, Peas, Seed potato, Potato, Raspberry, Reed seeds, Turnip seeds, Turnip, Guelder rose berries, Frosted guelder rose, Wasp nest, Water lily seeds, Woad leaves, Woad seeds, Rock crystal, Fiber, Piece of coral, Moss, Moss spores, Peat, Salt, Snow, Cloudberry, Cloudberry seeds, Land, Sand, Clay, Amber, Seashell, Feather, Ochre, Murex snail, Stone, Flint, Branch, Acacia pod, Apple, Apple seeds, Banana, Cocoa pod, Birch catkin, Bird cherry, Ceiba pod, Rubber tree seed, Mahogany seed, Cherries, Cherry pit, Fan palm fruit, Fir cone, Larch cone, Linden nutlets, Mangrove propagule, Maple samara, Acorn, Coconut, Sprouted coconut, Pine cone, Poplar fluff, Red maple samara, Rowan, Frosted rowan, Rowan seeds, Cone, Willow catkin, Bait, Stairs, Sunken rowing boat, Sunken fishing boat, Ribs of an old boat, Sunken chest, Caught hare, Small carcass, Carcass, Bear carcass, Goose down, Goose carcass, Moose's bed, Moose's body, Piglet in your arms, Pig carcass, Truffle, Nettle leaves, Nettle seeds, Pear, Pear seeds, Plums, Plum pit, Puffball, Puffball spores, Sundew leaves, Sundew seeds, Driftwood, Seaweed, Manure, Weeds, Pumpkin seeds, Pumpkin, Rustwort, Rustwort seeds, Tinwort, Tinwort seeds, Bottle with a message, Glass bottle, Bottle of water, Traveller's note, Sheet of notes, Piece of a map, Traveller's chest, Goldbloom, Goldbloom seeds, Silverweed, Silverweed seeds, Hare fluff, Sheep's wool, Goat down, Flax seeds, Flax stems, Spider's web, Spider's silk, Wild flowers, Seed, Evening primrose flowers, Evening primrose seeds, Sunflower seeds, Egg, Live hen, Live rooster, Live chick, Ostrich's nest, Ostrich's egg, Ostrich's body, Clam, Pearl mussel, Ambergris, Dark grapes, Dark grape cutting, White grape cutting, Pink grape cutting, Thyme sprigs, Mint sprigs, Fireweed leaves, Thyme seeds, Mint seeds, Fireweed seeds, Rose hip, Frosted rose hips, Lemon, Lemon seeds, Crayfish |
| 1 | Campfire, Dry bouquet, Roast mushrooms, Baked potato, Cord, Bandage, Snowball, Wattle, Kapok, Woven hat, Pit cover, Pebbles, Torch, Whetstone, Raw meat, Hide, Bone, Goose with apples, Baked pumpkin, Bottle for a message, Bottle with a message, Wool yarn, Linen thread, Bouquet, Wreath of wild flowers, Flour, Flower wreath, Roasted seeds, Wicker coop, Baked shellfish, Pearl, Cocoa beans, Ash, Apple juice, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine, Grape juice |
| 2 | Blind fish, Copper ore, Poultice, Ice, Ammonite, Fossil bone, Leaf imprint, Lodestone, Geode, Chalk, Spruce wreath, Spruce garland, Big snare, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Woven pouch, Workbench, Roach, Pike, Salmon, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Cod, Parrotfish, Catfish, Burbot, Tench, Perch, Insect net, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Roast meat, Salted meat, Grass bedding, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Small fishing net, Fish spear, Door wreath, Flint knife, Wooden pickaxe, Wicker quiver, Wooden scythe, Wicker shield, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Hide tent, Crayfish trap, Wind chime |
| 3 | Coral beads, Coral pendant, Log, Rubber tree sap, Red roe, Roast fish, Cut stone, Arrow, Drying rack, Fat, Tooth, Bear hide, Bird call, Salted fish, Lard, Ice swan, Ice mammoth, Ice deer, Berry ice, Shell beads, Bone amulet, Kiln, Hide rug, Hide on the wall, White pebbles, Grey pebbles, Yellow pebbles, Stone axe, Pipe, Flute, Bone needle, Stone pickaxe, Amber pendant, Sap cup, Stone scythe, Felt boots, Stone sword, Pearl necklace, Slate |
| 4 | Brick, Charcoal, Planks, Waterer, Haystack, Log wall, Boundary post, Carved pole, Setts, Whitewashed stone, Jerky, Salted lard, Leather, Paper, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Fur sleeping bag, Tallow candle, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Grains of gold, Fur hat, Tooth necklace, Raft, Stone bench, Stone table, Small mosaic tile, Mosaic tile, Large mosaic tile, Black pebbles, Water compass, Hide quiver, Rope arrow, Rope arrow, Rubber, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Stone statue, Stone statue, Stone statue, Flatbread, Salted roe, Poppy-seed roll, Straw dummy, Ambergris perfume, Roof tiles, Raisins, Dried thyme, Dried mint, Dried fireweed, Fish pie, Mushroom pie, Zip line post, Zip line trestle |
| 5 | Deck boards, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Coral on a stand, Feeder, Snowman, Banana bush, Cocoa tree, Weather vane, Trophy board, Insect case, Insect frame, Big chest, Bloomery, Wooden bow, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Bear cloak, Game table, Game board, Pack of cards, Treasure chest, Treasure map, Pumpkin lantern, Empty pumpkin lantern, Figurine shelf, Fireplace, Forge, Bellows, Hatch, Hatch 2×2, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Ice lantern, Empty ice lantern, Leather bag, Leather sling, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Red pebbles, Blank note, Note, Note board, Wall note board, Potter's wheel, Drum, Gusli, Lyre, Rain barrel, Rain catcher, Ball, Wooden shield, Wooden shovel, Sign, Signpost, Wall board, Sky lantern, Round sky lantern, Box sky lantern, Fallen lantern, Spinning wheel, Bread in a bowl, Flatbread with roe, Framed flower, Hand quern, Straw target, Watering can, Watering can with water, Waterskin, Waterskin with water, Waterskin with sea water, Nest, Plank coop, Log hive, Frame hive, Bee colony, Honeycomb, Milk, Sour milk, Churn, Cheese press, Fermenting barrel, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, White grapes, Pink grapes, Red wine, Aged red wine, Grape trellis, Grape lattice, Grape arbour, Rose hip bush, Well, Bucket, Bucket of water, Zip line gate |
| 6 | Cloth, Copper ingot, Smoked meat, Smoked fish, Smoked lard, Compost, Glass, Gold ingot, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Honey, Beeswax, Butter, Dye vat, Kvass wort, Kvass, Pickled mushrooms, White grape juice, White wine, Aged white wine |
| 7 | Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Wicker armchair, Folding screen, Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Card table, Blank book, Book, Pumpkin scarecrow, Canvas backpack, Floating lantern, Packs, Saddlebags, Tin ore, Glass jar, Fireflies in a jar, Copper gold pan, Rope with a grappling hook, Greenhouse, Copper hoe, Ice auger, Copper ring, Fishing net, Kite, Bed, Rug, Rug, Pillow, Stone bed, Feather bed, Swimming vest, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Clay pot, Crucible, Aquarium, Fish bowl, Copper axe, Kalimba, Copper knife, Glass mirror, Copper needle, Oil lamp, Empty oil lamp, Copper pickaxe, Rubber boots, Scarecrow, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Jug, Mugs, Canvas tent, Copper watering can, Copper watering can with water, Wax candle, Mead wort, Mead, Honey gingerbread, Ambergris incense, Apple pie, Berry pie, Shrub hedge, Juniper hedge, Rosehip hedge, Clay tub for a tree, Lemonade, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Little rug, Little rug, Wide rug, Wide rug, Large rug, Large rug, Runner rug, Runner rug, Zip line rope |
| 8 | Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Tin ingot, Mushroom lamp, Tar, Vase of flowers, Wilted flowers, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Smoker, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Cheese, Aged cheese, Milk porridge, Pancakes, Cocoa with milk, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Beer, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup |
| 9 | Composite bow, Rowing boat, Drip barrel, Fire arrow, Big fishing net, Lantern, Empty lantern, Bronze ingot, Tar torch, Tarred cloak, Syrniki, Cheese flatbread, Green roof tiles, Healing balm, Plank box for a tree |
| 10 | Iron ore, Gold ore, Platinum ore, Silver ore, Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword |
| 11 | Bloom, Platinum ingot, Silver ingot |
| 12 | Iron ingot, Silver mirror |
| 13 | Cart, Saddle, Steel ingot, Anvil, Long rope, Dutch stove, Wooden tub for a tree |
| 14 | Amethyst, Emerald, Topaz, Ruby, Turquoise, Mammoth tusk, Soapstone, Golden root, Meteoric iron, Obsidian, Basalt, Volcanic ash, Sulphur, Pumice, Mahogany log, Gold block, Platinum block, Silver block, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Gold circlet, Rock crystal pendant, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shears, Steel shears, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Iron watering can, Iron watering can with water, Pearl ring |
| 15 | Cut basalt, Turquoise beads, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Ivory mammoth, Ivory seal, Ivory owl, Tusk arch, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Teal pebbles, Green pebbles, Violet pebbles, Obsidian knife, Obsidian sword, Obsidian mirror, Red planks, Compass, Soapstone stove, Soapstone lamp, Empty soapstone lamp, Sulphur torch, Sulphur lantern, Empty sulphur lantern, Golden root tea |
| 16 | Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |

## Where from and where to

Where from: every way to the item, first the one that gives it its depth. Where to: the recipes that use it up,
the recipes made at it as a station, what is mended with it, and what it is for itself.

| Item | Depth | Where from | Where to |
|---|---|---|---|
| Campfire `core:campfire` | 1 | recipe: Campfire | station of recipes: Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Roast mushrooms, Baked potato, Poultice, Roasted acorns, Roast fish, Roast meat, Goose with apples, Roast with truffle, Bone glue, Nettle salve, Sundew glue, Baked pumpkin, Rubber, Primrose tea, Roasted seeds, Waterskin with water (boil sea water), Boiled egg, Fried eggs, Mushroom omelette, Fried eggs (an ostrich's egg), Omelette (an ostrich's egg), Baked shellfish (clams), Baked shellfish (mussels), Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Milk porridge, Pancakes, Syrniki, Cheese flatbread, Cocoa with milk, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Healing balm, Golden root tea, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Waterskin with water (boil sea water in a pot), Boiled crayfish, Crayfish soup, Waterskin with water (melt snow in a pot); stores things: 3 slots; burns: put out and lit with fuel |
| Rot `core:rot` | 0 | special source; spoil: Blind fish, Caught mouse, Copperwort, Blueberry, Prickly pear fruit, Cranberry, Frosted cranberries, Currant, Beet, Cabbage, Carrot, Mushroom, Glowing mushroom, Roast mushrooms, Morels, Honey fungus, Porcini, Chanterelles, Fly agaric, Onion, Potato, Baked potato, Raspberry, Turnip, Guelder rose berries, Frosted guelder rose, Woad leaves, Cloudberry, Apple, Banana, Cherries, Rowan, Frosted rowan, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Roach, Pike, Salmon, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Red roe, Cod, Parrotfish, Catfish, Burbot, Tench, Perch, Roast fish, Raw meat, Roast meat, Goose with apples, Salted meat, Salted fish, Lard, Salted lard, Truffle, Roast with truffle, Nettle leaves, Pear, Plums, Puffball, Seaweed, Weeds, Pumpkin, Baked pumpkin, Rustwort, Tinwort, Goldbloom, Silverweed, Wild flowers, Bouquet, Salted roe, Flatbread with roe, Evening primrose flowers, Primrose tea, Poppy-seed roll, Egg, Boiled egg, Fried eggs, Mushroom omelette, Ostrich's egg, Clam, Pearl mussel, Baked shellfish, Shellfish chowder, Meat stew, Fish soup, Mead wort, Mead, Honey gingerbread, Hot cocoa, Sour milk, Butter, Cottage cheese, Young cheese, Cheese, Milk porridge, Pancakes, Syrniki, Cheese flatbread, Cocoa with milk, Kvass wort, Apple juice, Beer wort, Turnip in brine, Carrot in brine, Kvass, Cider, Beer, Sour turnip, Sour carrot, Pickled mushrooms, Cabbage in brine, Sauerkraut, Beet in brine, Sour beet, Dark grapes, White grapes, Pink grapes, Grape juice, Red wine, White grape juice, White wine, Thyme sprigs, Mint sprigs, Thyme tea, Mint tea, Fireweed leaves, Fireweed tea, Herbal blend, Golden root tea, Apple pie, Berry pie, Fish pie, Mushroom pie, Rose hip, Frosted rose hips, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemon, Lemonade, Crayfish, Boiled crayfish, Crayfish soup | feeds_on: Sow, Hog, Piglet; into recipes: Compost from rot |
| Cross `core:grave` | 0 | special source | station |
| Stone cross `core:grave_stone_cross` | 0 | special source | station |
| Headstone `core:grave_headstone` | 0 | special source | station |
| Cairn `core:grave_cairn` | 0 | special source | station |
| Collectible card `core:card` | 0 | special source | station |
| Heap under the bats `animals:bat_guano` | 0 | special source | stores things: 1 slots |
| Bat droppings `animals:guano` | 0 | lay: Bat | — |
| Beaver lodge `animals:beaver_lodge` | 0 | special source | station |
| Blind fish `animals:cave_fish` | 2 | fish: Blind fish | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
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
| Planks `materials:planks` | 4 | recipe: Plank of driftwood, Planks; dig: Planks | mends: Wooden shield, Wooden shovel; into recipes: Coral on a stand, Feeder, Weather vane, Trophy board, Insect frame, Insect case, Wall flag, Big chest, Wooden bow, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Game board, Game table, Card table, Treasure chest, Pumpkin scarecrow, Figurine shelf, Cart, Saddle, Bellows, Gold pan of planks, Greenhouse, Hatch, Hatch 2×2, Copper hoe, Iron hoe, Ice auger, Rowing boat, Drip barrel, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Sky iron knife, Piece of the sky, Note board, Wall note board, Obsidian sword, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Potter's wheel, Fish bowl, Aquarium, Large aquarium, Deck boards, Copper axe, Bronze axe, Iron axe, Steel axe, Bell, Drum, Gusli, Kalimba, Lyre, Bells, Copper knife, Bronze knife, Iron knife, Steel knife, Herringbone parquet, Stepped parquet, Slanting parquet, Glass mirror, Music box, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Rain barrel, Scarecrow, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shield, Copper shield, Bronze shield, Iron shield, Steel shield, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Sign, Signpost, Wall board, Bronze spear, Iron spear, Spinning wheel, Copper sword, Bronze sword, Iron sword, Steel sword, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Log hive, Frame hive, Churn, Cheese press, Dye vat, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Wooden tub for a tree, Plank box for a tree, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line gate, Zip line rope; block: Planks |
| Deck boards `materials:boardwalk` | 5 | recipe: Deck boards; dig: Boardwalk | block: Boardwalk |
| Blueberry `plants:blueberry` | 0 | gather: Blueberry | into recipes: Dried berries, Berry pastila, Berry ice, Berry pie, Blueberry jam, Violet dye; feeds_on: Black grouse, Marmot, Ptarmigan; food |
| Blueberry bush `plants:blueberry_bush` | 5 | dig out: Blueberry | plants: Blueberry |
| Prickly pear fruit `plants:cactus_fruit` | 0 | mow: Cactus | food |
| Cactus seeds `plants:cactus_seeds` | 0 | mow: Cactus | grows: Cactus |
| Cattail seeds `plants:cattail_seeds` | 0 | mow: Cattail | grows: Cattail |
| Clover seeds `plants:clover_seeds` | 0 | bring: Raven; mow: Clover | grows: Clover |
| Cranberry `plants:cranberry` | 0 | mow: Cranberry | into recipes: Dried berries, Berry pastila, Berry ice, Cranberry jam, Pink dye, Berry pie; feeds_on: Black grouse, Ptarmigan; food |
| Frosted cranberries `plants:cranberry_frosted` | 0 | spoil: Cranberry | into recipes: Dried berries, Berry pastila, Berry ice, Cranberry jam, Pink dye, Berry pie; food |
| Cranberry seeds `plants:cranberry_seeds` | 0 | mow: Cranberry | grows: Cranberry |
| Currant `plants:currant` | 0 | gather: Currant | into recipes: Dried berries, Berry pastila, Berry ice, Berry pie, Currant jam; food |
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
| Juniper bush `plants:juniper_bush` | 5 | dig out: Juniper | into recipes: Juniper hedge; plants: Juniper |
| Madder root `plants:madder_root` | 0 | root: Sow, Hog; dig out: Madder | into recipes: Red dye |
| Madder seeds `plants:madder_seeds` | 0 | mow: Madder | grows: Madder |
| Mimosa seeds `plants:mimosa_seeds` | 0 | mow: Shy mimosa | grows: Shy mimosa |
| Monstera seeds `plants:monstera_seeds` | 0 | mow: Monstera | grows: Monstera |
| Mushroom `plants:mushroom` | 0 | root: Sow, Hog, Piglet; mow: Mushrooms | into recipes: Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom pie, Mushroom stew; feeds_on: Sow, Hog, Piglet; food |
| Glowing mushroom `plants:glow_mushroom` | 0 | mow: Glowing mushrooms | into recipes: Mushroom lamp; food |
| Roast mushrooms `plants:fried_mushrooms` | 1 | recipe: Roast mushrooms | feeds_on: Sow, Hog, Piglet; food; cures |
| Morels `plants:morel` | 0 | mow: Morels | into recipes: Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom pie, Mushroom stew; feeds_on: Sow, Hog, Piglet; food |
| Honey fungus `plants:honey_fungus` | 0 | root: Sow, Hog; mow: Honey fungus | into recipes: Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom pie, Mushroom stew; feeds_on: Sow, Hog, Piglet; food |
| Porcini `plants:porcini` | 0 | root: Sow, Hog; mow: Porcini | into recipes: Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom pie, Mushroom stew; feeds_on: Sow, Hog, Piglet; food |
| Chanterelles `plants:chanterelle` | 0 | root: Sow, Hog; mow: Chanterelles | into recipes: Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom pie, Mushroom stew; feeds_on: Sow, Hog, Piglet; food |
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
| Raspberry `plants:raspberry` | 0 | gather: Raspberry | into recipes: Dried berries, Berry pastila, Berry ice, Berry pie, Raspberry jam, Pink dye of raspberries; feeds_on: Black grouse, Marmot, Ptarmigan; food |
| Raspberry bush `plants:raspberry_bush` | 5 | dig out: Raspberry | plants: Raspberry |
| Reed seeds `plants:reeds_seeds` | 0 | mow: Reed | grows: Reed |
| Bush `plants:shrub_bush` | 5 | dig out: Bush | into recipes: Shrub hedge; plants: Bush |
| Turnip seeds `plants:turnip_seeds` | 0 | mow: Turnip, Giant turnip, Tall grass | grows: Turnip |
| Turnip `plants:turnip` | 0 | root: Sow, Hog; mow: Turnip, Giant turnip | feeds_on: Hare, Leveret, Sow, Hog, Piglet; into recipes: Meat stew, Turnip in brine, Vegetable stew, Mushroom stew; food |
| Guelder rose berries `plants:viburnum` | 0 | gather: Guelder rose | into recipes: Dried berries, Berry pastila, Berry ice, Berry pie; food |
| Frosted guelder rose `plants:viburnum_frosted` | 0 | spoil: Guelder rose berries | into recipes: Dried berries, Berry pastila, Berry ice, Berry pie; food |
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
| Cord `materials:cord` | 1 | recipe: Cord | mends: Fishing rod, Sling, Insect net, Wooden bow, Stone hoe, Winter rod, Small fishing net, Fishing net, Big fishing net, Stone axe, Stone pickaxe, Stone scythe, Stone sickle, Stone sword; into recipes: Coral beads, Coral pendant, Haystack, Spruce wreath, Spruce garland, Big snare, Boundary post, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Weather vane, Woven pouch, Wicker armchair, Folding screen, Workbench, Trophy board, Insect net, Insect case, Wall flag, Team banner, Great banner, Big chest, Wooden bow, Hood, Linen shirt, Kilt, Linen trousers, Drying rack, Bird call, Down jacket, Smokehouse, Compost bin, Bear cloak, Grass bedding, Fur sleeping bag, Canvas backpack, Packs, Cart, Saddle, Saddlebags, Bellows, Turquoise beads, Amethyst pendant, Glass jar, Rope with a grappling hook, Greenhouse, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Stone hoe, Ice pick, Winter rod, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Raft, Drip barrel, Small fishing net, Fishing net, Big fishing net, Kite, Leather bag, Leather sling, Fish spear, Long rope, Loom, Coarse cloth, Barrel, Hide on the wall, Brine tub, Door wreath, Wall shelf, Swimming vest, Obsidian knife, Obsidian sword, Stone axe, Bell, Drum, Gusli, Flute, Lyre, Bells, Flint knife, Stone pickaxe, Wooden pickaxe, Amber pendant, Rock crystal pendant, Wicker quiver, Hide quiver, Leather quiver, Rain barrel, Rain catcher, Rope arrow, Stone scythe, Wooden scythe, Wicker shield, Wooden shield, Stone sickle, Bone skates, Snowshoes, Flint spear, Spinning wheel, Wooden sword, Stone sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Tarred cloak, Hide tent, Canvas tent, Straw target, Straw dummy, Watering can, Waterskin, Plank coop, Pearl necklace, Log hive, Frame hive, Churn, Cheese press, Dye vat, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Crayfish trap, Well, Bucket, Wind chime, Wind chime of shells, Zip line post, Zip line trestle, Zip line gate, Zip line rope |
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
| Cloudberry `resources:cloudberry` | 0 | mow: Cloudberry | into recipes: Dried berries, Berry pastila, Berry ice, Berry pie, Cloudberry jam; food |
| Cloudberry seeds `resources:cloudberry_seeds` | 0 | mow: Cloudberry | grows: Cloudberry |
| Land `resources:dirt` | 0 | dig: Grass, Land, Mycelium, Moss, Garden bed, Wet garden bed, Trodden path, Scorched ground, Old burn, Overgrowing burn | into recipes: Bait; block: Land |
| Sand `resources:sand` | 0 | dig: Sand, Black sand | mends: Whetstone; into recipes: Whetstone, Glass, Obsidian mirror, Raw crucible, Fish bowl, Aquarium, Large aquarium; block: Sand |
| Clay `resources:clay` | 0 | dig: Clay; pan | into recipes: Bloomery, Cellar bin, Smokehouse, Fireplace, Forge, Kiln, Brick, Dutch stove, Raw pot, Raw crucible, Raw oil lamp, Roof tiles, Clay tub for a tree; block: Clay |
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
| Branch `resources:branch` | 0 | gather: Acacia, Shrub hedge, Juniper hedge, Rosehip hedge, Apple tree, Birch, Bird cherry, Ceiba, Rubber tree, Mahogany, Cherry, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Oak, Palm, Pine, Poplar, Red maple, Rowan, Spruce, Willow, Pear tree, Plum tree, Blueberry, Currant, Juniper, Raspberry, Bush, Guelder rose, Banana, Cocoa tree, Rose hip; open: Fallen lantern; melt: Snowman | mends: Wooden pickaxe, Wooden scythe, Wicker shield, Wooden sword; into recipes: Campfire, Feeder, Haystack, Wattle, Snowman, Spruce wreath, Spruce garland, Big snare, Boundary post, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Pit cover, Bird snare, Torch, Live trap, Wicker armchair, Folding screen, Workbench, Roast fish, Insect net, Arrows, Fletched arrows, Drying rack, Roast meat, Bird call, Bone glue, Sundew glue, Compost bin, Game board, Game table, Card table, Bone-tipped arrows, Floating lanterns, Bottle for a message, Stone hoe, Ice pick, Winter rod, Kite, Fish spear, Loom, Hide on the wall, Door wreath, Note board, Obsidian knife, Potter's wheel, Stone axe, Pipe, Flute, Flint knife, Stone pickaxe, Wooden pickaxe, Rain catcher, Stone scythe, Wooden scythe, Wicker shield, Wooden shovel, Stone sickle, Copper sickle, Iron sickle, Sign, Signpost, Sky lanterns, Round sky lanterns, Box sky lanterns, Snowshoes, Flint spear, Spinning wheel, Sulphur torch, Wooden sword, Stone sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Hand quern, Tar torch, Hide tent, Canvas tent, Wicker coop, Baked shellfish (clams), Baked shellfish (mussels), Frame hive, Smoker, Churn, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Crayfish trap; fuel |
| Log `resources:log` | 3 | fell: Acacia, Apple tree, Birch, Bird cherry, Ceiba, Rubber tree, Cherry, Dead tree, Fan palm, Fir, Larch, Linden, Mangrove, Maple, Oak, Palm, Pine, Poplar, Red maple, Rowan, Spruce, Willow, Pear tree, Plum tree; dig: Log | mends: Gold pan; into recipes: Waterer, Log wall, Boundary post, Carved pole, Weather vane, Team banner, Great banner, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Anvil, Gold pan, Charcoal, Tar, Raft, Planks, Water compass, Water compass (needle), Sap cup, Straw dummy, Log hive, Well, Zip line post, Zip line trestle, Zip line gate; block: Log; fuel |
| Feeder `animals:feeder` | 5 | recipe: Feeder | stores things: 4 slots |
| Waterer `animals:waterer` | 4 | recipe: Waterer | station |
| Haystack `animals:haystack` | 4 | recipe: Haystack | stores things: 8 slots |
| Log wall `materials:log_wall` | 4 | recipe: Log wall; dig: Log wall | block: Log wall |
| Wattle `materials:wattle` | 1 | recipe: Wattle; dig: Wattle | block: Wattle |
| Snowman `plants:snowman` | 5 | recipe: Snowman | station |
| Acacia pod `plants:acacia_pod` | 0 | gather: Acacia | grows: Oak sapling |
| Apple `plants:apple` | 0 | gather: Apple tree, Apple seeds | feeds_on: Camel, Camel calf, Yak, Yak calf, Sow, Hog, Piglet, Donkey, Donkey foal, Horse, Foal, Boar, Deer, Gazelle, Ibex, Yak, Zebra, Moose, Ostrich; into recipes: Goose with apples, Apple pastila, Berry pastila, Apple jam, Apple juice, Apple pie; food |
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
| Cherries `plants:cherry` | 0 | gather: Cherry, Cherry pit | into recipes: Dried berries, Berry pastila, Berry ice, Berry pie, Cherry jam; food |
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
| Rowan `plants:rowan` | 0 | gather: Rowan | into recipes: Spruce wreath, Spruce garland, Dried berries, Berry pastila, Berry ice, Rowan jam, Berry pie; food |
| Frosted rowan `plants:rowan_frosted` | 0 | spoil: Rowan | into recipes: Spruce wreath, Spruce garland, Dried berries, Berry pastila, Berry ice, Rowan jam, Berry pie; food |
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
| Workbench `tools:workbench` | 2 | recipe: Workbench | station of recipes: Trophy board, Insect frame, Insect case, Cut basalt, Cut stone, Setts, Whitewashed stone, Wall flag, Team banner, Great banner, Big chest, Bloomery, Wooden bow, Arrows, Fletched arrows, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Door, Door 2×2, Door 2×3, Gate 3×3, Drying rack, Down jacket, Smokehouse, Plank of driftwood, Compost bin, Bear cloak, Game table, Card table, Blank book, Pumpkin scarecrow, Composite bow, Bone-tipped arrows, Figurine shelf, Fireplace, Forge, Packs, Cart, Saddle, Saddlebags, Anvil, Bellows, Glass jar, Gold pan of planks, Copper gold pan, Rope with a grappling hook, Greenhouse, Hatch, Hatch 2×2, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Copper hoe, Ice auger, Tusk arch, Copper ring, Kiln, Rowing boat, Drip barrel, Fire arrows, Kite, Lantern, Long rope, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Hide rug, Hide on the wall, Brine tub, Stone bench, Stone table, Stone bed, Dutch stove, Bookcase, Wide bookcase, Wall shelf, Small mosaic tile, Mosaic tile, Large mosaic tile, White pebbles, Grey pebbles, Black pebbles, Red pebbles, Yellow pebbles, Teal pebbles, Green pebbles, Violet pebbles, Note board, Wall note board, Obsidian knife, Obsidian sword, Obsidian mirror, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Potter's wheel, Fish bowl, Aquarium, Large aquarium, Stone axe, Planks, Deck boards, Copper axe, Bronze axe, Bell, Drum, Gusli, Kalimba, Lyre, Bells, Copper knife, Bronze knife, Red planks, Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet, Bronze mirror, Silver mirror, Glass mirror, Music box, Copper needle, Bronze needle, Stone pickaxe, Copper pickaxe, Bronze pickaxe, Leather quiver, Rain barrel, Rain catcher, Rope arrow, Rubber boots, Ball, Scarecrow, Stone scythe, Copper scythe, Bronze scythe, Bronze shears, Wooden shield, Copper shield, Bronze shield, Wooden shovel, Copper shovel, Bronze shovel, Copper sickle, Wall board, Soapstone stove, Bronze spear, Spinning wheel, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Felt boots, Stone statue, Sulphur lantern, Sundial, Stone sword, Copper sword, Bronze sword, Bread in a bowl, Framed flower, Hand quern, Tarred cloak, Straw target, Straw dummy, Watering can, Copper watering can, Plank coop, Frame hive, Churn, Cheese press, Dye vat, Slate, Black pebbles, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Wooden tub for a tree, Plank box for a tree, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line post, Zip line trestle, Zip line gate, Zip line rope; tools are mended here |
| Roach `animals:roach` | 2 | fish: Roach | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie, Crayfish trap; feeds_on: Wild cat, Dog, Puppy, Cat, Kitten, Raven; food |
| Pike `animals:pike` | 2 | fish: Pike | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Salmon `animals:salmon` | 2 | fish: Salmon; by-product: Red roe (cut up a salmon with roe) | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Sockeye in spawning dress `animals:spawning_sockeye` | 2 | fish: Sockeye in spawning dress | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Sockeye with roe `animals:roe_sockeye` | 2 | fish: Sockeye with roe | into recipes: Roast fish, Red roe (cut up a salmon with roe), Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Atlantic salmon in spawning dress `animals:spawning_atlantic` | 2 | fish: Atlantic salmon in spawning dress | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Atlantic salmon with roe `animals:roe_atlantic` | 2 | fish: Atlantic salmon with roe | into recipes: Roast fish, Red roe (cut up a salmon with roe), Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Pink salmon in spawning dress `animals:spawning_pink` | 2 | fish: Pink salmon in spawning dress | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Pink salmon with roe `animals:roe_pink` | 2 | fish: Pink salmon with roe | into recipes: Roast fish, Red roe (cut up a salmon with roe), Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Red roe `animals:salmon_roe` | 3 | recipe: Red roe (cut up a salmon with roe) | into recipes: Salted roe, Bait (from red roe); food |
| Cod `animals:cod` | 2 | fish: Cod | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Parrotfish `animals:parrotfish` | 2 | fish: Parrotfish | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Catfish `animals:catfish` | 2 | fish: Catfish | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Burbot `animals:burbot` | 2 | fish: Burbot | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Tench `animals:tench` | 2 | fish: Tench | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie; food |
| Perch `animals:perch` | 2 | fish: Perch | into recipes: Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie, Crayfish trap; feeds_on: Wild cat, Dog, Puppy, Cat, Kitten, Raven, Bear; food |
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
| Drying rack `tools:drying_rack` | 3 | recipe: Drying rack | station of recipes: Jerky, Leather, Paper, Dried berries, Dried mushrooms, Apple pastila, Berry pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Raisins, Dried thyme, Dried mint, Dried fireweed; stores things: 6 slots |
| Small carcass `animals:small_carcass` | 0 | hunt: Beaver, Beaver kit, Piglet, Camel calf, Wild cat, Calf, Crow, Fawn, Duck, Duckling, Golden eagle, Fennec, Fennec cub, Fox, Fox cub, Gazelle fawn, Kid, Black grouse, Hedgehog, Heron, Ibex kid, Lion cub, Marmot, Marmot pup, Monitor lizard, Owl, Pika, Ptarmigan, Hare, Leveret, Raven, Lamb, Snow leopard cub, Squirrel, Pond turtle, Wolf pup, Yak calf, Bear cub, Crane, Swan, Piglet, Donkey foal, Foal, Hen, Rooster, Ostrich chick; spoil: Carcass, Bear carcass, Moose's body, Pig carcass, Ostrich's body | into recipes: Raw meat (butcher a small carcass) |
| Carcass `animals:carcass` | 0 | hunt: Boar, Camel, Cow, Bull, Crocodile, Deer, Gazelle, Goat, Billy goat, Ibex, Lion, Sheep, Ram, Snow leopard, Wolf, Yak, Zebra, Zebra foal, Moose calf, Donkey, Horse | into recipes: Raw meat (butcher a carcass) |
| Raw meat `animals:raw_meat` | 1 | recipe: Raw meat (butcher a small carcass), Raw meat (butcher a carcass), Raw meat (butcher a bear), Raw meat (butcher a goose), Raw meat (butcher a moose), Raw meat (butcher a pig), Raw meat (butcher an ostrich) | into recipes: Crayfish trap, Roast meat, Jerky, Salted meat, Smoked meat, Roast with truffle, Meat stew, Meat stew, Meat in vinegar; feeds_on: Wild cat, Dog, Puppy, Cat, Kitten, Raven, Lion, Snow leopard, Wolf, Bear; food |
| Roast meat `animals:roasted_meat` | 2 | recipe: Roast meat | feeds_on: Wild cat, Dog, Puppy, Cat, Kitten; food; cures |
| Hide `animals:hide` | 1 | by-product: Raw meat (butcher a small carcass), Raw meat (butcher a carcass), Raw meat (butcher a moose), Raw meat (butcher a pig), Raw meat (butcher an ostrich) | into recipes: Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Hide rug, Hide on the wall, Drum, Hide quiver, Bone skates, Iron skates, Snowshoes, Hide tent |
| Bone `animals:bone` | 1 | by-product: Raw meat (butcher a small carcass), Raw meat (butcher a carcass), Raw meat (butcher a bear), Raw meat (butcher a goose), Raw meat (butcher a moose), Raw meat (butcher a pig), Raw meat (butcher an ostrich) | mends: Fish spear; into recipes: Bone glue, Composite bow, Bone-tipped arrows, Bone amulet, Fish spear, Bone needle, Bone skates |
| Fat `animals:fat` | 3 | by-product: Raw meat (butcher a carcass), Raw meat (butcher a bear), Raw meat (butcher a moose), Raw meat (butcher a pig), Raw meat (butcher an ostrich) | into recipes: Roast with truffle, Fried eggs, Fried eggs (an ostrich's egg), Apple pie, Berry pie, Fish pie, Mushroom pie, Empty soapstone lamp, Leather, Nettle salve, Tallow candle, Soapstone lamp, Ambergris perfume |
| Jerky `animals:jerky` | 4 | recipe: Jerky | food; cures |
| Tooth `animals:tooth` | 3 | by-product: Raw meat (butcher a carcass), Raw meat (butcher a bear) | into recipes: Tooth necklace |
| Bear carcass `animals:bear_carcass` | 0 | hunt: Bear | into recipes: Raw meat (butcher a bear) |
| Bear hide `animals:bear_hide` | 3 | by-product: Raw meat (butcher a bear) | into recipes: Bear cloak |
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
| Lard `animals:lard` | 3 | by-product: Raw meat (butcher a pig) | into recipes: Roast with truffle, Fried eggs, Fried eggs (an ostrich's egg), Apple pie, Berry pie, Fish pie, Mushroom pie, Salted lard, Smoked lard; food |
| Salted lard `animals:salted_lard` | 4 | recipe: Salted lard | food; cures |
| Smoked lard `animals:smoked_lard` | 6 | recipe: Smoked lard | food; cures |
| Truffle `animals:truffle` | 0 | root: Sow, Hog | into recipes: Roast with truffle; food |
| Roast with truffle `animals:truffle_roast` | 8 | recipe: Roast with truffle | food; cures |
| Bone glue `materials:bone_glue` | 8 | recipe: Bone glue, Sundew glue | mends: Composite bow; into recipes: Composite bow |
| Leather `materials:leather` | 4 | recipe: Leather | mends: Leather sling; into recipes: Bear cloak, Blank book, Canvas backpack, Composite bow, Packs, Cart, Saddle, Saddlebags, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Leather quiver, Rain catcher, Waterskin |
| Paper `materials:paper` | 4 | recipe: Paper | into recipes: Pack of cards, Blank book, Treasure chest, Blank notes, Sky lanterns, Round sky lanterns, Box sky lanterns |
| Dried berries `plants:dried_berries` | 4 | recipe: Dried berries | food |
| Dried mushrooms `plants:dried_mushrooms` | 4 | recipe: Dried mushrooms | food |
| Pastila `plants:pastila` | 4 | recipe: Apple pastila, Berry pastila | food; cures |
| Nettle leaves `plants:nettle_leaves` | 0 | mow: Nettle | into recipes: Nettle salve, Green dye |
| Nettle seeds `plants:nettle_seeds` | 0 | mow: Nettle | grows: Nettle |
| Nettle salve `plants:nettle_salve` | 8 | recipe: Nettle salve | into recipes: Healing balm; cures |
| Pear `plants:pear` | 0 | gather: Pear tree, Pear seeds | feeds_on: Sow, Hog, Piglet; into recipes: Dried pears, Pear jam; food |
| Pear seeds `plants:pear_seeds` | 0 | gather: Pear tree; eat: Pear | grows: Oak sapling |
| Dried pears `plants:dried_pears` | 4 | recipe: Dried pears | food |
| Plums `plants:plum` | 0 | gather: Plum tree, Plum pit | feeds_on: Sow, Hog, Piglet; into recipes: Prunes, Plum jam; food |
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
| Compost `plants:compost` | 6 | recipe: Compost from rot, Compost from seaweed, Compost from grass, Compost from manure, Compost from weeds | into recipes: Shrub hedge, Juniper hedge, Rosehip hedge, Wooden tub for a tree, Clay tub for a tree, Plank box for a tree |
| Manure `animals:manure` | 0 | leave: Camel, Camel calf, Cow, Bull, Calf, Goat, Billy goat, Kid, Sheep, Ram, Lamb, Yak, Yak calf, Sow, Hog, Piglet, Donkey, Donkey foal, Horse, Foal, Hen, Rooster | into recipes: Compost from manure |
| Weeds `plants:weeds` | 0 | mow: Weeds | into recipes: Compost from weeds, Fibre from weeds |
| Bear cloak `tools:bear_cloak` | 5 | recipe: Bear cloak | — |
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
| Iron ingot `materials:iron_bar` | 12 | recipe: Iron ingot | mends: Iron hoe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron spear, Iron sword; into recipes: Cart, Saddle, Steel ingot, Anvil, Iron hoe, Long rope, Iron chair, Iron bed, Safe, Dutch stove, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Wooden tub for a tree |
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
| Kiln `tools:kiln` | 3 | recipe: Kiln | station of recipes: Brick, Charcoal, Tar, Clay pot, Crucible, Oil lamp, Jug, Mugs, Flatbread, Poppy-seed roll, Honey gingerbread, Roof tiles, Green roof tiles, Apple pie, Berry pie, Fish pie, Mushroom pie, Clay tub for a tree; stores things: 6 slots; burns: put out and lit with fuel |
| Tar `materials:tar` | 8 | recipe: Tar | into recipes: Rowing boat, Drip barrel, Fire arrows, Big fishing net, Lantern, Canoe, Tar torch, Tarred cloak, Plank box for a tree; fuel |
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
| Flour `plants:flour` | 1 | recipe: Flour, Flour on the quern, Acorn flour | into recipes: Flatbread, Poppy-seed roll, Honey gingerbread, Pancakes, Syrniki, Apple pie, Berry pie, Fish pie, Mushroom pie |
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
| Waterskin `tools:waterskin` | 5 | recipe: Waterskin; empty: Waterskin with water; by-product: Boiled egg, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Kvass wort, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Golden root tea, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemonade, Boiled crayfish, Crayfish soup | into recipes: Waterskin with water (melt snow in a pot) |
| Waterskin with water `tools:waterskin_full` | 5 | fill: Waterskin; recipe: Waterskin with water (boil sea water), Waterskin with water (boil sea water in a pot), Waterskin with water (melt snow in a pot) | into recipes: Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Boiled egg, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Kvass wort, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Golden root tea, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemonade, Boiled crayfish, Crayfish soup |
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
| Honey `plants:honey` | 6 | recipe: Honey and wax | into recipes: Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Apple pie, Berry pie, Lemonade; food; cures |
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
| Butter `animals:butter` | 6 | recipe: Butter, Butter from sour milk | into recipes: Roast with truffle, Fried eggs, Fried eggs (an ostrich's egg), Apple pie, Berry pie, Fish pie, Mushroom pie; food |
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
| Dark grapes `plants:grape` | 0 | mow: Wild vine; gather: Dark grape cutting | into recipes: Raisins, Grape juice; food |
| White grapes `plants:white_grape` | 5 | gather: White grape cutting | into recipes: Raisins, White grape juice; food |
| Pink grapes `plants:pink_grape` | 5 | gather: Pink grape cutting | into recipes: Raisins, Grape juice; food |
| Dark grape cutting `plants:grape_cutting` | 0 | mow: Wild vine | — |
| White grape cutting `plants:white_grape_cutting` | 0 | mow: Wild vine | — |
| Pink grape cutting `plants:pink_grape_cutting` | 0 | mow: Wild vine | — |
| Raisins `plants:raisins` | 4 | recipe: Raisins | food |
| Grape juice `plants:grape_juice` | 1 | recipe: Grape juice | food |
| Red wine `plants:grape_wine` | 5 | ferment: Grape juice | food |
| Aged red wine `plants:aged_wine` | 5 | ferment: Red wine | food |
| White grape juice `plants:white_grape_juice` | 6 | recipe: White grape juice | food |
| White wine `plants:white_wine` | 6 | ferment: White grape juice | food |
| Aged white wine `plants:aged_white_wine` | 6 | ferment: White wine | food |
| Grape trellis `plants:grape_trellis` | 5 | recipe: Grape trellis | station |
| Grape lattice `plants:grape_lattice` | 5 | recipe: Grape lattice | station |
| Grape arbour `plants:grape_arbour` | 5 | recipe: Grape arbour | station |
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
| Apple pie `plants:apple_pie` | 7 | recipe: Apple pie | food; cures |
| Berry pie `plants:berry_pie` | 7 | recipe: Berry pie | food; cures |
| Fish pie `plants:fish_pie` | 4 | recipe: Fish pie | food; cures |
| Mushroom pie `plants:mushroom_pie` | 4 | recipe: Mushroom pie | food; cures |
| Rose hip `plants:rosehip` | 0 | gather: Rose hip | into recipes: Dried berries, Berry pastila, Berry ice, Rose hip jam, Berry pie, Rosehip tea; food |
| Frosted rose hips `plants:rosehip_frosted` | 0 | spoil: Rose hip | into recipes: Dried berries, Berry pastila, Berry ice, Rose hip jam, Berry pie, Rosehip tea; food |
| Rose hip bush `plants:rosehip_bush` | 5 | dig out: Rose hip | into recipes: Rosehip hedge; plants: Rose hip |
| Rosehip tea `plants:rosehip_tea` | 8 | recipe: Rosehip tea | cures |
| Shrub hedge `plants:shrub_hedge` | 7 | recipe: Shrub hedge | station |
| Juniper hedge `plants:juniper_hedge` | 7 | recipe: Juniper hedge | station |
| Rosehip hedge `plants:rosehip_hedge` | 7 | recipe: Rosehip hedge | station |
| Vegetable stew `plants:vegetable_stew` | 8 | recipe: Vegetable stew | feeds_on: Sow, Hog, Piglet; food; cures |
| Mushroom stew `plants:mushroom_stew` | 8 | recipe: Mushroom stew | feeds_on: Sow, Hog, Piglet; food; cures |
| Shchi `plants:shchi` | 8 | recipe: Shchi | food; cures |
| Borscht `plants:borscht` | 8 | recipe: Borscht | food; cures |
| Wooden tub for a tree `plants:fruit_tub` | 13 | recipe: Wooden tub for a tree | station |
| Clay tub for a tree `plants:fruit_tub_clay` | 7 | recipe: Clay tub for a tree | station |
| Plank box for a tree `plants:fruit_tub_box` | 9 | recipe: Plank box for a tree | station |
| Lemon `plants:lemon` | 0 | mow: Wild lemon; gather: Lemon seeds | into recipes: Lemonade; food |
| Lemon seeds `plants:lemon_seeds` | 0 | mow: Wild lemon; eat: Lemon | — |
| Lemonade `plants:lemonade` | 7 | recipe: Lemonade | food |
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
| Blind fish `animals:cave_fish` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | Roast fish, Salted fish, Fish pie, Smoked fish, Fish soup |
| Brick `materials:brick` | Bloomery, Fireplace, Forge, Dutch stove, Red pebbles | Bloomery, Fireplace, Forge, Red pebbles, Dutch stove, Bloom, Steel ingot, Copper ingot, Glass, Gold ingot, Tin ingot, Bronze ingot, Platinum ingot, Silver ingot, Iron ingot, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Kalimba, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Zip line rope, Lantern, Compass, Sulphur lantern, Glass jar, Greenhouse, Fish bowl, Aquarium, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Large aquarium, Pallasite lamp, Grandfather clock, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Anvil, Long rope, Wooden tub for a tree, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Ruby, Obsidian, Mammoth tusk, Tin ore, Copper watering can with water, Empty lantern, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Mushroom lamp, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Sky iron knife, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Golden root tea, Empty soapstone lamp, Rocking chair, Canopy bed, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Charcoal `materials:charcoal` | Snowman, Copper ingot, Glass, Bloom, Iron ingot, Steel ingot, Tin ingot, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Blank notes, Bronze ingot, Black dye | Snowman, Copper ingot, Glass, Blank note, Gold ingot, Black dye, Tin ingot, Bronze ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Note, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Kalimba, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Zip line rope, Lantern, Compass, Sulphur lantern, Glass jar, Greenhouse, Fish bowl, Aquarium, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Large aquarium, Pallasite lamp, Grandfather clock, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Anvil, Long rope, Dutch stove, Wooden tub for a tree, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Tin ore, Copper watering can with water, Empty lantern, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Ruby, Obsidian, Mammoth tusk, Mushroom lamp, Sky iron knife, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Golden root tea, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Empty soapstone lamp, Rocking chair, Canopy bed, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Cloth `materials:cloth` | Wicker armchair, Folding screen, Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Card table, Blank book, Pumpkin scarecrow, Canvas backpack, Floating lanterns, Packs, Saddlebags, Fire arrows, Fishing net, Kite, Bed, Rug, Pillow, Stone bed, Iron chair, Iron bed, Feather bed, Kapok pillow, Swimming vest, Singing bowl, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Canopy bed, Rubber boots, Scarecrow, Sulphur torch, Tar torch, Tarred cloak, Canvas tent, Little rug, Wide rug, Large rug, Runner rug | Wicker armchair, Folding screen, Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Card table, Blank book, Pumpkin scarecrow, Canvas backpack, Floating lantern, Packs, Saddlebags, Fishing net, Kite, Bed, Rug, Pillow, Stone bed, Feather bed, Swimming vest, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Rubber boots, Scarecrow, Canvas tent, Little rug, Wide rug, Large rug, Runner rug, Fire arrow, Tar torch, Tarred cloak, Iron chair, Iron bed, Singing bowl, Sulphur torch, Canopy bed, Book, Rug, Little rug, Wide rug, Large rug, Runner rug |
| Copper ingot `materials:copper_bar` | Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Lantern, Bronze ingot, Copper axe, Kalimba, Copper knife, Copper needle, Compass, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sulphur lantern, Sundial, Copper sword, Copper watering can, Wind chime, Zip line rope | Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Kalimba, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Zip line rope, Lantern, Bronze ingot, Compass, Sulphur lantern, Tin ore, Copper watering can with water, Empty lantern, Empty sulphur lantern, Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Grandfather clock, Tin ingot, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Platinum ingot, Silver ingot, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Steel ingot, Anvil, Long rope, Dutch stove, Wooden tub for a tree, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ruby, Obsidian, Mammoth tusk, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Golden root tea, Empty soapstone lamp, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Rocking chair, Canopy bed, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Planks `materials:planks` | Coral on a stand, Feeder, Weather vane, Trophy board, Insect frame, Insect case, Wall flag, Big chest, Wooden bow, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Game board, Game table, Card table, Treasure chest, Pumpkin scarecrow, Figurine shelf, Cart, Saddle, Bellows, Gold pan of planks, Greenhouse, Hatch, Hatch 2×2, Copper hoe, Iron hoe, Ice auger, Rowing boat, Drip barrel, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Sky iron knife, Piece of the sky, Note board, Wall note board, Obsidian sword, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Potter's wheel, Fish bowl, Aquarium, Large aquarium, Deck boards, Copper axe, Bronze axe, Iron axe, Steel axe, Bell, Drum, Gusli, Kalimba, Lyre, Bells, Copper knife, Bronze knife, Iron knife, Steel knife, Herringbone parquet, Stepped parquet, Slanting parquet, Glass mirror, Music box, Copper pickaxe, Bronze pickaxe, Iron pickaxe, Steel pickaxe, Rain barrel, Scarecrow, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Wooden shield, Copper shield, Bronze shield, Iron shield, Steel shield, Wooden shovel, Copper shovel, Bronze shovel, Iron shovel, Steel shovel, Sign, Signpost, Wall board, Bronze spear, Iron spear, Spinning wheel, Copper sword, Bronze sword, Iron sword, Steel sword, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Log hive, Frame hive, Churn, Cheese press, Dye vat, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Wooden tub for a tree, Plank box for a tree, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line gate, Zip line rope | Coral on a stand, Feeder, Weather vane, Trophy board, Insect frame, Insect case, Big chest, Wooden bow, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Game board, Game table, Treasure chest, Figurine shelf, Bellows, Hatch, Hatch 2×2, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Note board, Wall note board, Potter's wheel, Deck boards, Drum, Gusli, Lyre, Rain barrel, Wooden shield, Wooden shovel, Sign, Signpost, Wall board, Spinning wheel, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Log hive, Frame hive, Churn, Cheese press, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Well, Bucket, Zip line gate, Wall flag, Card table, Pumpkin scarecrow, Greenhouse, Copper hoe, Ice auger, Bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Fish bowl, Aquarium, Copper axe, Kalimba, Copper knife, Glass mirror, Copper pickaxe, Scarecrow, Copper scythe, Copper shield, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line rope, Rowing boat, Drip barrel, Plank box for a tree, Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Music box, Bronze pickaxe, Bronze scythe, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Cart, Saddle, Wooden tub for a tree, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Sky iron knife, Piece of the sky, Obsidian sword, Herringbone parquet, Stepped parquet, Slanting parquet, Treasure map, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Watering can with water, Bucket of water, Milk, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Composite bow, Honeycomb, Bee colony, Cheese, Aged cheese, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Red wine, Aged red wine, Kvass, White wine, Aged white wine, Mead, Beer, White grapes, Pink grapes, Sour milk, Smoked meat, Smoked fish, Smoked lard, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Juniper hedge, Shrub hedge, Rosehip hedge, Sunflower oil, Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Tin ingot, Bloom, Platinum ingot, Silver ingot, Red planks, Cut basalt, Amethyst pendant, Violet pebbles, Emerald ring, Topaz bracelet, Turquoise beads, Teal pebbles, Pallasite lamp, Singing bowl, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Sulphur lantern, Ruby diadem, Obsidian knife, Obsidian mirror, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Golden root tea, Rug, Little rug, Wide rug, Large rug, Runner rug, Honey, Beeswax, Cheese flatbread, Pickled mushrooms, White grape juice, Cottage cheese, Empty soapstone lamp, Empty sulphur lantern, Clay tub for a tree, Wicker armchair, Folding screen, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Blank book, Canvas backpack, Floating lantern, Packs, Saddlebags, Fishing net, Kite, Pillow, Stone bed, Feather bed, Swimming vest, Rubber boots, Canvas tent, Fire arrow, Tar torch, Tarred cloak, Iron chair, Iron bed, Canopy bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Bronze ingot, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Rocking chair, Grandfather clock, Canoe, Book, Oil lamp, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Apple pie, Berry pie, Lemonade, Wax candle, Ambergris incense, Syrniki, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Bronze mirror, Bronze needle, Leather quiver, Bronze shears, Steel ingot, Anvil, Long rope, Dutch stove, Safe, Iron needle, Iron shears, Iron sickle, Iron skates, Candlestick, Iron watering can, Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Tar, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Healing balm, Wilted flowers, Iron watering can with water, Steel needle, Steel shears, Compass, Big fishing net, Lantern, Green roof tiles, Gold block, Gold ring, Gold circlet, Gold goblet, Empty lantern |
| Blueberry `plants:blueberry` | Dried berries, Berry pastila, Berry ice, Berry pie, Blueberry jam, Violet dye | Blueberry jam, Violet dye |
| Cranberry `plants:cranberry` | Dried berries, Berry pastila, Berry ice, Cranberry jam, Pink dye, Berry pie | Frosted cranberries, Dried berries, Berry ice, Berry pie, Cranberry jam, Pink dye |
| Frosted cranberries `plants:cranberry_frosted` | Dried berries, Berry pastila, Berry ice, Cranberry jam, Pink dye, Berry pie | — |
| Currant `plants:currant` | Dried berries, Berry pastila, Berry ice, Berry pie, Currant jam | Currant jam |
| Beet `plants:beet` | Beet in brine, Borscht | Beet in brine, Borscht, Sour beet |
| Cabbage `plants:cabbage` | Cabbage in brine, Shchi, Borscht | Cabbage in brine, Shchi, Borscht, Sauerkraut |
| Carrot `plants:carrot` | Snowman, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Carrot in brine, Vegetable stew, Crayfish soup | Carrot in brine, Snowman, Shellfish chowder, Meat stew, Fish soup, Vegetable stew, Crayfish soup, Sour carrot |
| Mushroom `plants:mushroom` | Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom pie, Mushroom stew | Roast mushrooms, Dried mushrooms, Mushroom pie, Pickled mushrooms, Mushroom omelette, Mushroom stew |
| Morels `plants:morel` | Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom pie, Mushroom stew | — |
| Honey fungus `plants:honey_fungus` | Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom pie, Mushroom stew | — |
| Porcini `plants:porcini` | Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom pie, Mushroom stew | — |
| Chanterelles `plants:chanterelle` | Roast mushrooms, Dried mushrooms, Mushroom omelette, Omelette (an ostrich's egg), Pickled mushrooms, Mushroom pie, Mushroom stew | — |
| Onion `plants:onion` | Meat stew, Shchi, Borscht | Shchi, Borscht |
| Potato `plants:potato` | Baked potato, Shchi, Borscht | Baked potato, Shchi, Borscht |
| Raspberry `plants:raspberry` | Dried berries, Berry pastila, Berry ice, Berry pie, Raspberry jam, Pink dye of raspberries | Raspberry jam |
| Turnip `plants:turnip` | Meat stew, Turnip in brine, Vegetable stew, Mushroom stew | Turnip in brine, Meat stew, Vegetable stew, Mushroom stew, Sour turnip |
| Guelder rose berries `plants:viburnum` | Dried berries, Berry pastila, Berry ice, Berry pie | Frosted guelder rose |
| Frosted guelder rose `plants:viburnum_frosted` | Dried berries, Berry pastila, Berry ice, Berry pie | — |
| Rock crystal `resources:crystal` | Rock crystal pendant, Gold circlet | Rock crystal pendant, Gold circlet |
| Amethyst `resources:amethyst` | Amethyst pendant, Violet pebbles | Amethyst pendant, Violet pebbles |
| Turquoise `resources:turquoise` | Turquoise beads, Teal pebbles | Turquoise beads, Teal pebbles |
| Fiber `resources:fiber` | Cord, Bandage, Campfire, Woven hat, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Pit cover, Sling, Torch, Woven pouch, Wicker armchair, Folding screen, Arrows, Paper, Compost from grass, Compost from manure, Grass bedding, Tallow candle, Pumpkin scarecrow, Bone-tipped arrows, Wicker quiver, Scarecrow, Bouquet, Wreath of wild flowers, Flower wreath, Straw target, Straw dummy, Nest, Wicker coop, Plank coop, Smoker, Wax candle | Cord, Bandage, Woven hat, Bouquet, Wreath of wild flowers, Flower wreath, Campfire, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Pit cover, Sling, Torch, Woven pouch, Grass bedding, Wicker quiver, Wicker coop, Arrow, Paper, Tallow candle, Straw target, Straw dummy, Nest, Plank coop, Wicker armchair, Folding screen, Pumpkin scarecrow, Scarecrow, Smoker, Wax candle, Ash, Spruce wreath, Spruce garland, Big snare, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Bird snare, Live trap, Workbench, Insect net, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Small fishing net, Fish spear, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Wicker shield, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Hide tent, Crayfish trap, Wind chime, Coral beads, Coral pendant, Drying rack, Bird call, Shell beads, Bone amulet, Hide on the wall, Stone axe, Flute, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Pearl necklace, Haystack, Fur sleeping bag, Fur hat, Tooth necklace, Hide quiver, Rope arrow, Boundary post, Weather vane, Trophy board, Insect case, Big chest, Wooden bow, Smokehouse, Compost bin, Bear cloak, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Raft, Leather bag, Leather sling, Loom, Barrel, Brine tub, Wall shelf, Drum, Gusli, Lyre, Rain barrel, Rain catcher, Wooden shield, Spinning wheel, Watering can, Waterskin, Log hive, Frame hive, Churn, Cheese press, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Well, Bucket, Zip line post, Zip line trestle, Zip line gate, Cloth, Wall flag, Team banner, Great banner, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Canvas backpack, Packs, Saddlebags, Glass jar, Rope with a grappling hook, Greenhouse, Fishing net, Kite, Swimming vest, Canvas tent, Dye vat, Zip line rope, Drip barrel, Big fishing net, Tarred cloak, Bell, Bells, Leather quiver, Cart, Saddle, Long rope, Rock crystal pendant, Turquoise beads, Amethyst pendant, Obsidian knife, Obsidian sword, Poultice, Vase of flowers, Fire arrow, Pack of cards, Treasure chest, Sky lantern, Round sky lantern, Box sky lantern, Blank note, Blank book, Pumpkin lantern, Ice lantern, Floating lantern, Candlestick, Pallasite lamp, Blind fish, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Copper ore, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Lodestone, Log, Rope arrow, Watering can with water, Waterskin with water, Waterskin with sea water, Bucket of water, Milk, Fireflies in a jar, Wilted flowers, Grey dye, Treasure map, Fallen lantern, Note, Book, Empty pumpkin lantern, Empty ice lantern, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Composite bow, Honeycomb, Bee colony, Cheese, Aged cheese, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Red wine, Aged red wine, Kvass, White wine, Aged white wine, Mead, Beer, White grapes, Pink grapes, Sour milk, Bandana, Card table, Bed, Rug, Pillow, Stone bed, Feather bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Rubber boots, Little rug, Wide rug, Large rug, Runner rug, Tar torch, Iron chair, Iron bed, Singing bowl, Sulphur torch, Canopy bed, Mushroom lamp, Cut stone, Kiln, Hide rug, Grey pebbles, Yellow pebbles, Felt boots, Slate, Setts, Whitewashed stone, Planks, Stone bench, Stone table, Small mosaic tile, Mosaic tile, Large mosaic tile, White pebbles, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Stone statue, Black pebbles, Insect frame, Bloomery, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Game table, Figurine shelf, Fireplace, Forge, Hatch, Hatch 2×2, Table, Stool, Cupboard, Wide cupboard, Chair, Bench, Bookcase, Wide bookcase, Red pebbles, Note board, Wall note board, Potter's wheel, Deck boards, Wooden shovel, Wall board, Bread in a bowl, Framed flower, Hand quern, Ball, Copper gold pan, Copper hoe, Ice auger, Copper ring, Fish bowl, Aquarium, Copper axe, Kalimba, Copper knife, Glass mirror, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Plank box for a tree, Large aquarium, Bronze axe, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Silver mirror, Anvil, Dutch stove, Wooden tub for a tree, Cut basalt, Tusk arch, Teal pebbles, Green pebbles, Violet pebbles, Obsidian mirror, Red planks, Soapstone stove, Sulphur lantern, Rocking chair, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet, Fat, Tooth, Bear hide, Lard, Pipe, Bone needle, Sap cup, Rubber tree sap, Red roe, Ice swan, Ice deer, Ice mammoth, Coral on a stand, Carved pole, Game board, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Water compass, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Soapstone lamp, Copper ingot, Berry ice, White dye, Jerky, Leather, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Raisins, Dried thyme, Dried mint, Dried fireweed, Feeder, Waterer, Log wall, Charcoal, Tar, Smoked meat, Smoked fish, Smoked lard, Compost, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemonade, Boiled crayfish, Crayfish soup, Golden root tea, Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Rug, Little rug, Wide rug, Large rug, Runner rug, Roast fish, Salted fish, Fish pie, Stone statue, Stone statue, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Tin ore, Copper watering can with water, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Empty sulphur lantern, Empty soapstone lamp, Honey, Beeswax, Cheese flatbread, Pickled mushrooms, White grape juice, Cottage cheese, Sign, Signpost, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Sky iron knife, Piece of the sky, Ambergris perfume, Nettle salve, Salted lard, Rubber, Salted roe, Grains of gold, Bronze ingot, Compass, Healing balm, Snowman, Glass, Gold ingot, Tin ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Shrub hedge, Juniper hedge, Rosehip hedge, Clay tub for a tree, Green roof tiles, Brick, Flatbread, Poppy-seed roll, Roof tiles, Mushroom pie, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Honey gingerbread, Apple pie, Berry pie, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold circlet, Gold goblet, Silver goblet, Iron shears, Steel shears, Iron sickle, Iron skates, Iron watering can, Pearl ring, Topaz bracelet, Emerald ring, Ruby diadem, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Roast with truffle, Fried eggs, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Chocolate, Cloudberry jam, Ambergris incense, Syrniki, Oil lamp, Iron watering can with water, Flatbread with roe, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Roasted acorns, Bone glue, Primrose tea, Mushroom omelette |
| Cord `materials:cord` | Coral beads, Coral pendant, Haystack, Spruce wreath, Spruce garland, Big snare, Boundary post, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Weather vane, Woven pouch, Wicker armchair, Folding screen, Workbench, Trophy board, Insect net, Insect case, Wall flag, Team banner, Great banner, Big chest, Wooden bow, Hood, Linen shirt, Kilt, Linen trousers, Drying rack, Bird call, Down jacket, Smokehouse, Compost bin, Bear cloak, Grass bedding, Fur sleeping bag, Canvas backpack, Packs, Cart, Saddle, Saddlebags, Bellows, Turquoise beads, Amethyst pendant, Glass jar, Rope with a grappling hook, Greenhouse, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Stone hoe, Ice pick, Winter rod, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Raft, Drip barrel, Small fishing net, Fishing net, Big fishing net, Kite, Leather bag, Leather sling, Fish spear, Long rope, Loom, Coarse cloth, Barrel, Hide on the wall, Brine tub, Door wreath, Wall shelf, Swimming vest, Obsidian knife, Obsidian sword, Stone axe, Bell, Drum, Gusli, Flute, Lyre, Bells, Flint knife, Stone pickaxe, Wooden pickaxe, Amber pendant, Rock crystal pendant, Wicker quiver, Hide quiver, Leather quiver, Rain barrel, Rain catcher, Rope arrow, Stone scythe, Wooden scythe, Wicker shield, Wooden shield, Stone sickle, Bone skates, Snowshoes, Flint spear, Spinning wheel, Wooden sword, Stone sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Tarred cloak, Hide tent, Canvas tent, Straw target, Straw dummy, Watering can, Waterskin, Plank coop, Pearl necklace, Log hive, Frame hive, Churn, Cheese press, Dye vat, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Crayfish trap, Well, Bucket, Wind chime, Wind chime of shells, Zip line post, Zip line trestle, Zip line gate, Zip line rope | Spruce wreath, Spruce garland, Big snare, Fence, Wicket, Gate, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Ladder, Sling, Bird snare, Live trap, Woven pouch, Workbench, Insect net, Grass bedding, Stone hoe, Ice pick, Winter rod, Braided bracelet, Feather ornament, Small fishing net, Fish spear, Door wreath, Flint knife, Wooden pickaxe, Wicker quiver, Wooden scythe, Wicker shield, Stone sickle, Bone skates, Snowshoes, Flint spear, Wooden sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Hide tent, Crayfish trap, Wind chime, Coral beads, Coral pendant, Drying rack, Bird call, Shell beads, Bone amulet, Hide on the wall, Stone axe, Flute, Stone pickaxe, Amber pendant, Stone scythe, Stone sword, Pearl necklace, Haystack, Fur sleeping bag, Fur hat, Tooth necklace, Hide quiver, Rope arrow, Boundary post, Weather vane, Trophy board, Insect case, Big chest, Wooden bow, Smokehouse, Compost bin, Bear cloak, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Raft, Leather bag, Leather sling, Loom, Barrel, Brine tub, Wall shelf, Drum, Gusli, Lyre, Rain barrel, Rain catcher, Wooden shield, Spinning wheel, Straw target, Straw dummy, Watering can, Waterskin, Plank coop, Log hive, Frame hive, Churn, Cheese press, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Well, Bucket, Zip line post, Zip line trestle, Zip line gate, Cloth, Wicker armchair, Folding screen, Wall flag, Team banner, Great banner, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Canvas backpack, Packs, Saddlebags, Glass jar, Rope with a grappling hook, Greenhouse, Fishing net, Kite, Swimming vest, Canvas tent, Dye vat, Zip line rope, Drip barrel, Big fishing net, Tarred cloak, Bell, Bells, Leather quiver, Cart, Saddle, Long rope, Rock crystal pendant, Turquoise beads, Amethyst pendant, Obsidian knife, Obsidian sword, Blind fish, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Copper ore, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Lodestone, Log, Rope arrow, Watering can with water, Waterskin with water, Waterskin with sea water, Bucket of water, Milk, Fireflies in a jar, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Composite bow, Honeycomb, Bee colony, Cheese, Aged cheese, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Red wine, Aged red wine, Kvass, White wine, Aged white wine, Mead, Beer, White grapes, Pink grapes, Sour milk, Bandana, Card table, Blank book, Pumpkin scarecrow, Floating lantern, Bed, Rug, Pillow, Stone bed, Feather bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Rubber boots, Scarecrow, Little rug, Wide rug, Large rug, Runner rug, Fire arrow, Tar torch, Iron chair, Iron bed, Singing bowl, Sulphur torch, Canopy bed, Mushroom lamp, Cut stone, Arrow, Kiln, Hide rug, Grey pebbles, Yellow pebbles, Felt boots, Slate, Setts, Whitewashed stone, Planks, Stone bench, Stone table, Small mosaic tile, Mosaic tile, Large mosaic tile, White pebbles, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Stone statue, Black pebbles, Insect frame, Bloomery, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Game table, Figurine shelf, Fireplace, Forge, Hatch, Hatch 2×2, Table, Stool, Cupboard, Wide cupboard, Chair, Bench, Bookcase, Wide bookcase, Red pebbles, Note board, Wall note board, Potter's wheel, Deck boards, Wooden shovel, Wall board, Bread in a bowl, Framed flower, Hand quern, Ball, Copper gold pan, Copper hoe, Ice auger, Copper ring, Fish bowl, Aquarium, Copper axe, Kalimba, Copper knife, Glass mirror, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Rowing boat, Lantern, Plank box for a tree, Large aquarium, Bronze axe, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Silver mirror, Anvil, Dutch stove, Wooden tub for a tree, Cut basalt, Tusk arch, Teal pebbles, Green pebbles, Violet pebbles, Obsidian mirror, Red planks, Soapstone stove, Sulphur lantern, Rocking chair, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet, Fat, Tooth, Bear hide, Lard, Pipe, Bone needle, Sap cup, Rubber tree sap, Red roe, Ice swan, Ice deer, Ice mammoth, Coral on a stand, Carved pole, Game board, Pack of cards, Pumpkin lantern, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Ice lantern, Water compass, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Soapstone lamp, Copper ingot, Berry ice, White dye, Jerky, Leather, Paper, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Raisins, Dried thyme, Dried mint, Dried fireweed, Feeder, Waterer, Log wall, Charcoal, Tar, Smoked meat, Smoked fish, Smoked lard, Compost, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemonade, Boiled crayfish, Crayfish soup, Golden root tea, Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Book, Rug, Little rug, Wide rug, Large rug, Runner rug, Roast fish, Salted fish, Fish pie, Stone statue, Stone statue, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Tin ore, Copper watering can with water, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Empty sulphur lantern, Empty pumpkin lantern, Empty ice lantern, Empty soapstone lamp, Honey, Beeswax, Cheese flatbread, Pickled mushrooms, White grape juice, Cottage cheese, Treasure chest, Sign, Signpost, Nest, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Sky iron knife, Piece of the sky, Tallow candle, Ambergris perfume, Nettle salve, Salted lard, Rubber, Salted roe, Grains of gold, Bronze ingot, Compass, Sky lantern, Round sky lantern, Box sky lantern, Blank note, Healing balm, Snowman, Glass, Gold ingot, Tin ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Shrub hedge, Juniper hedge, Rosehip hedge, Clay tub for a tree, Green roof tiles, Brick, Flatbread, Poppy-seed roll, Roof tiles, Mushroom pie, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Honey gingerbread, Apple pie, Berry pie, Treasure map, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Gold circlet, Gold goblet, Silver goblet, Iron shears, Steel shears, Iron sickle, Iron skates, Candlestick, Iron watering can, Pearl ring, Topaz bracelet, Emerald ring, Ruby diadem, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Pallasite lamp, Roast with truffle, Fried eggs, Fallen lantern, Note, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Chocolate, Cloudberry jam, Wax candle, Ambergris incense, Syrniki, Oil lamp, Iron watering can with water, Flatbread with roe, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Roasted acorns, Bone glue, Primrose tea, Mushroom omelette, Wilted flowers |
| Piece of coral `materials:coral` | Coral beads, Coral pendant, Coral on a stand | Coral beads, Coral pendant, Coral on a stand |
| Moss `plants:moss` | Bandage, Poultice, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Healing balm | Bandage, Poultice, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Healing balm |
| Salt `resources:salt` | Salted meat, Salted fish, Salted lard, Salted roe, Young cheese, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine | Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine, Salted meat, Salted fish, Salted lard, Salted roe, Young cheese, Sour turnip, Sour carrot, Sauerkraut, Sour beet, Cheese, Flatbread with roe, Aged cheese, Cheese flatbread |
| Snow `resources:snow` | Snowball, Snowman, Waterskin with water (melt snow in a pot) | Snowball, Snowman |
| Ice `resources:ice` | Ice lantern, Ice swan, Ice deer, Ice mammoth, Berry ice | Ice swan, Ice deer, Ice mammoth, Berry ice, Ice lantern, Empty ice lantern |
| Mammoth tusk `resources:mammoth_tusk` | Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch | Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch |
| Soapstone `resources:soapstone` | Green pebbles, Soapstone lamp, Soapstone stove | Green pebbles, Soapstone lamp, Soapstone stove, Empty soapstone lamp |
| Cloudberry `resources:cloudberry` | Dried berries, Berry pastila, Berry ice, Berry pie, Cloudberry jam | Cloudberry jam |
| Sand `resources:sand` | Whetstone, Glass, Obsidian mirror, Raw crucible, Fish bowl, Aquarium, Large aquarium | Whetstone, Glass, Raw crucible, Fish bowl, Aquarium, Large aquarium, Obsidian mirror, Glass jar, Greenhouse, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Lantern, Compass, Pallasite lamp, Sulphur lantern, Grandfather clock, Crucible, Fireflies in a jar, Empty lantern, Empty sulphur lantern, Mushroom lamp, Bronze ingot, Steel ingot, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Iron ore, Gold ore, Platinum ore, Silver ore, Ruby, Obsidian, Mammoth tusk, Bloom, Platinum ingot, Silver ingot, Ruby diadem, Obsidian knife, Obsidian sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Anvil, Long rope, Dutch stove, Wooden tub for a tree, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Sky iron knife, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Golden root tea, Empty soapstone lamp, Rocking chair, Canopy bed, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Clay `resources:clay` | Bloomery, Cellar bin, Smokehouse, Fireplace, Forge, Kiln, Brick, Dutch stove, Raw pot, Raw crucible, Raw oil lamp, Roof tiles, Clay tub for a tree | Kiln, Brick, Roof tiles, Bloomery, Cellar bin, Smokehouse, Fireplace, Forge, Raw pot, Raw crucible, Raw oil lamp, Clay tub for a tree, Dutch stove, Red pebbles, Green roof tiles, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Flatbread, Poppy-seed roll, Fish pie, Mushroom pie, Charcoal, Tar, Honey gingerbread, Apple pie, Berry pie, Bloom, Steel ingot, Smoked meat, Smoked fish, Smoked lard, Copper ingot, Glass, Gold ingot, Tin ingot, Bronze ingot, Platinum ingot, Silver ingot, Iron ingot, Oil lamp, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Bread in a bowl, Flatbread with roe, Kvass wort, Cheese flatbread, Snowman, Blank note, Black dye, Rowing boat, Drip barrel, Fire arrow, Big fishing net, Lantern, Tar torch, Tarred cloak, Plank box for a tree, Canoe, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Kalimba, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Zip line rope, Compass, Sulphur lantern, Glass jar, Greenhouse, Fish bowl, Aquarium, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Large aquarium, Pallasite lamp, Grandfather clock, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Anvil, Long rope, Wooden tub for a tree, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Syrniki, Healing balm, Golden root tea, Wilted flowers, Kvass, Note, Empty lantern, Ruby, Obsidian, Mammoth tusk, Tin ore, Copper watering can with water, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Cheese, Beer, Mushroom lamp, Composite bow, Aged cheese, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Sky iron knife, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Empty soapstone lamp, Rocking chair, Canopy bed, Herringbone parquet, Stepped parquet, Slanting parquet |
| Seashell `materials:seashell` | Shell beads, Wind chime of shells | Wind chime, Shell beads |
| Feather `materials:feather` | Fletched arrows, Feather ornament, Pillow | Feather ornament, Pillow |
| Chalk `materials:chalk` | Whitewashed stone, White pebbles, White dye | Whitewashed stone, White pebbles, White dye |
| Ochre `materials:ochre` | Yellow pebbles, Ochre dye | Yellow pebbles, Ochre dye |
| Stone `resources:stone` | Pebbles, Whetstone, Cut stone, Bloomery, Smokehouse, Fireplace, Forge, Ice pick, Tusk arch, Kiln, Small fishing net, Fishing net, Big fishing net, Brine tub, Grey pebbles, Potter's wheel, Cheese press, Slate, Well, Zip line post | Pebbles, Whetstone, Ice pick, Small fishing net, Cut stone, Kiln, Grey pebbles, Slate, Bloomery, Smokehouse, Fireplace, Forge, Brine tub, Potter's wheel, Cheese press, Well, Zip line post, Fishing net, Big fishing net, Tusk arch, Setts, Whitewashed stone, Stone bench, Stone table, Small mosaic tile, Mosaic tile, Large mosaic tile, Stone statue, Hand quern, Stone bed, Sundial, Black pebbles, Cheese, Aged cheese, Stone statue, Stone statue, Brick, Flatbread, Poppy-seed roll, Roof tiles, Fish pie, Mushroom pie, Charcoal, Clay pot, Crucible, Empty oil lamp, Jug, Mugs, Clay tub for a tree, Tar, Honey gingerbread, Apple pie, Berry pie, Green roof tiles, Bloom, Steel ingot, Smoked meat, Smoked fish, Smoked lard, Copper ingot, Glass, Gold ingot, Tin ingot, Bronze ingot, Platinum ingot, Silver ingot, Iron ingot, Raw pot, Raw crucible, Raw oil lamp, Oil lamp, Cheese flatbread, Sunflower oil, Red pebbles, Dutch stove, Bread in a bowl, Flatbread with roe, Kvass wort, Snowman, Blank note, Black dye, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Rowing boat, Drip barrel, Fire arrow, Lantern, Tar torch, Tarred cloak, Plank box for a tree, Canoe, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Kalimba, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Copper sword, Copper watering can, Zip line rope, Compass, Sulphur lantern, Glass jar, Greenhouse, Fish bowl, Aquarium, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Large aquarium, Pallasite lamp, Grandfather clock, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Anvil, Long rope, Wooden tub for a tree, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Kvass, Note, Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Syrniki, Healing balm, Golden root tea, Wilted flowers, Empty lantern, Ruby, Obsidian, Mammoth tusk, Tin ore, Copper watering can with water, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Beer, Mushroom lamp, Composite bow, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Sky iron knife, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Empty soapstone lamp, Rocking chair, Canopy bed, Herringbone parquet, Stepped parquet, Slanting parquet |
| Flint `resources:flint` | Fishing rod, Arrows, Fletched arrows, Stone hoe, Winter rod, Stone axe, Flint knife, Stone pickaxe, Rope arrow, Stone scythe, Stone sickle, Flint spear, Stone sword | Fishing rod, Stone hoe, Winter rod, Flint knife, Stone sickle, Flint spear, Arrow, Stone axe, Stone pickaxe, Stone scythe, Stone sword, Rope arrow, Blind fish, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Log, Rope arrow, Fire arrow, Coral beads, Coral pendant, Fat, Tooth, Bear hide, Bird call, Lard, Shell beads, Bone amulet, Pipe, Flute, Bone needle, Amber pendant, Sap cup, Pearl necklace, Rubber tree sap, Red roe, Ice swan, Ice deer, Ice mammoth, Tooth necklace, Coral on a stand, Carved pole, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Game board, Pack of cards, Pumpkin lantern, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Ice lantern, Water compass, Turquoise beads, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Soapstone lamp, Haystack, Planks, Feeder, Waterer, Log wall, Deck boards, Log hive, Cart, Red planks, Herringbone parquet, Stepped parquet, Slanting parquet, Boundary post, Weather vane, Charcoal, Raft, Straw dummy, Well, Zip line post, Zip line trestle, Zip line gate, Team banner, Great banner, Tar, Anvil, Roast fish, Salted fish, Fish pie, Smoked fish, Fish soup, Empty pumpkin lantern, Empty ice lantern, Empty soapstone lamp, Leather, Tallow candle, Ambergris perfume, Nettle salve, Bear cloak, Salted lard, Smoked lard, Rubber, Salted roe, Grains of gold, Trophy board, Insect frame, Insect case, Big chest, Wooden bow, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Game table, Treasure chest, Figurine shelf, Bellows, Hatch, Hatch 2×2, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Note board, Wall note board, Potter's wheel, Drum, Gusli, Lyre, Rain barrel, Wooden shield, Wooden shovel, Sign, Signpost, Wall board, Spinning wheel, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Frame hive, Churn, Cheese press, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Bucket, Wall flag, Card table, Pumpkin scarecrow, Greenhouse, Copper hoe, Ice auger, Bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Fish bowl, Aquarium, Copper axe, Kalimba, Copper knife, Glass mirror, Copper pickaxe, Scarecrow, Copper scythe, Copper shield, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line rope, Rowing boat, Drip barrel, Plank box for a tree, Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Music box, Bronze pickaxe, Bronze scythe, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Saddle, Wooden tub for a tree, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Sky iron knife, Piece of the sky, Obsidian sword, Honeycomb, Bee colony, Rocking chair, Canopy bed, Grandfather clock, Canoe, Snowman, Copper ingot, Glass, Blank note, Gold ingot, Black dye, Tin ingot, Bronze ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Big fishing net, Lantern, Tar torch, Tarred cloak, Mushroom pie, Roast with truffle, Fried eggs, Apple pie, Berry pie, Fur sleeping bag, Fur hat, Hide quiver, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Waterskin, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Canvas backpack, Packs, Saddlebags, Pillow, Feather bed, Swimming vest, Canvas tent, Leather quiver, Treasure map, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Watering can with water, Bucket of water, Milk, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Note, Empty lantern, Gold block, Platinum block, Silver block, Iron chair, Iron bed, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron shears, Steel shears, Iron sickle, Iron skates, Candlestick, Iron watering can, Pearl ring, Compass, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Pallasite lamp, Singing bowl, Rain catcher, Blank book, Composite bow, Sky lantern, Round sky lantern, Box sky lantern, Floating lantern, Healing balm, Waterskin with water, Waterskin with sea water, Ball, Rubber boots, Flatbread with roe, Cheese, Aged cheese, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Red wine, Aged red wine, Kvass, White wine, Aged white wine, Mead, Beer, White grapes, Pink grapes, Sour milk, Honey, Beeswax, Copper gold pan, Rope with a grappling hook, Copper ring, Copper needle, Copper sickle, Sundial, Copper watering can, Sulphur lantern, Glass jar, Bronze mirror, Bronze needle, Bronze shears, Silver mirror, Long rope, Dutch stove, Iron watering can with water, Book, Fallen lantern, Smoked meat, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Juniper hedge, Shrub hedge, Rosehip hedge, Sunflower oil, Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Cut basalt, Violet pebbles, Teal pebbles, Green pebbles, Soapstone stove, Sulphur torch, Obsidian knife, Obsidian mirror, Tusk arch, Golden root tea, Copper watering can with water, Empty sulphur lantern, Fireflies in a jar, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Mead wort, Hot cocoa, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemonade, Boiled crayfish, Crayfish soup, Rug, Little rug, Wide rug, Large rug, Runner rug, Cheese flatbread, Pickled mushrooms, White grape juice, Cottage cheese, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Honey gingerbread, Chocolate, Cloudberry jam, Wax candle, Ambergris incense, Mushroom lamp, Clay tub for a tree, Wicker armchair, Folding screen, Fishing net, Kite, Stone bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Green roof tiles, Oil lamp, Syrniki, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Roasted acorns, Bone glue, Primrose tea, Mushroom omelette, Wilted flowers |
| Meteoric iron `resources:meteoric_iron` | Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky | Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky |
| Obsidian `resources:obsidian` | Obsidian knife, Obsidian sword, Obsidian mirror | Obsidian knife, Obsidian sword, Obsidian mirror |
| Basalt `resources:basalt` | Cut basalt, Black pebbles | Cut basalt |
| Sulphur `resources:sulfur` | Empty sulphur lantern, Sulphur torch, Sulphur lantern | Sulphur torch, Sulphur lantern, Empty sulphur lantern |
| Branch `resources:branch` | Campfire, Feeder, Haystack, Wattle, Snowman, Spruce wreath, Spruce garland, Big snare, Boundary post, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Pit cover, Bird snare, Torch, Live trap, Wicker armchair, Folding screen, Workbench, Roast fish, Insect net, Arrows, Fletched arrows, Drying rack, Roast meat, Bird call, Bone glue, Sundew glue, Compost bin, Game board, Game table, Card table, Bone-tipped arrows, Floating lanterns, Bottle for a message, Stone hoe, Ice pick, Winter rod, Kite, Fish spear, Loom, Hide on the wall, Door wreath, Note board, Obsidian knife, Potter's wheel, Stone axe, Pipe, Flute, Flint knife, Stone pickaxe, Wooden pickaxe, Rain catcher, Stone scythe, Wooden scythe, Wicker shield, Wooden shovel, Stone sickle, Copper sickle, Iron sickle, Sign, Signpost, Sky lanterns, Round sky lanterns, Box sky lanterns, Snowshoes, Flint spear, Spinning wheel, Sulphur torch, Wooden sword, Stone sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Hand quern, Tar torch, Hide tent, Canvas tent, Wicker coop, Baked shellfish (clams), Baked shellfish (mussels), Frame hive, Smoker, Churn, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Crayfish trap | Campfire, Wattle, Spruce wreath, Spruce garland, Big snare, Fence, Wicket, Gate, Fish trap, Fishing rod, Ladder, Pit cover, Bird snare, Torch, Live trap, Workbench, Insect net, Roast meat, Bottle for a message, Stone hoe, Ice pick, Winter rod, Fish spear, Door wreath, Flint knife, Wooden pickaxe, Wooden scythe, Wicker shield, Stone sickle, Snowshoes, Flint spear, Wooden sword, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Hide tent, Wicker coop, Baked shellfish, Pearl, Crayfish trap, Arrow, Drying rack, Bird call, Hide on the wall, Stone axe, Pipe, Flute, Stone pickaxe, Stone scythe, Stone sword, Haystack, Roast fish, Feeder, Boundary post, Compost bin, Game board, Game table, Loom, Note board, Potter's wheel, Rain catcher, Wooden shovel, Sign, Signpost, Sky lantern, Round sky lantern, Box sky lantern, Spinning wheel, Hand quern, Frame hive, Churn, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Snowman, Wicker armchair, Folding screen, Card table, Floating lantern, Kite, Copper sickle, Canvas tent, Bone glue, Smoker, Tar torch, Iron sickle, Obsidian knife, Sulphur torch, Ash, Blind fish, Perch, Roach, Pike, Salmon, Cod, Parrotfish, Catfish, Burbot, Tench, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Bottle with a message, Copper ore, Ice, Ammonite, Fossil bone, Leaf imprint, Geode, Chalk, Lodestone, Log, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Fallen lantern, Cabbage white, Brimstone, Small tortoiseshell, Common blue, Purple emperor, Ladybird, Stag beetle, Rose chafer, Grasshopper, Dragonfly, Pearl necklace, Pearl ring, Rope arrow, Fire arrow, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Red wine, Aged red wine, Kvass, White wine, Aged white wine, Mead, Beer, White grapes, Pink grapes, Composite bow, Grey dye, Cut stone, Kiln, Hide rug, Grey pebbles, Yellow pebbles, Felt boots, Slate, Setts, Whitewashed stone, Planks, Fur hat, Stone bench, Stone table, Small mosaic tile, Mosaic tile, Large mosaic tile, White pebbles, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Stone statue, Black pebbles, Trophy board, Insect frame, Insect case, Big chest, Bloomery, Wooden bow, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Bear cloak, Figurine shelf, Fireplace, Forge, Bellows, Hatch, Hatch 2×2, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Red pebbles, Wall note board, Deck boards, Drum, Gusli, Lyre, Rain barrel, Wooden shield, Wall board, Bread in a bowl, Framed flower, Straw target, Straw dummy, Watering can, Plank coop, Cheese press, Well, Bucket, Zip line post, Zip line trestle, Zip line gate, Ball, Wall flag, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Blank book, Pumpkin scarecrow, Packs, Saddlebags, Glass jar, Copper gold pan, Rope with a grappling hook, Greenhouse, Copper hoe, Ice auger, Copper ring, Bed, Stone bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Fish bowl, Aquarium, Copper axe, Kalimba, Copper knife, Glass mirror, Copper needle, Copper pickaxe, Rubber boots, Scarecrow, Copper scythe, Copper shield, Copper shovel, Sundial, Copper sword, Copper watering can, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line rope, Rowing boat, Drip barrel, Lantern, Tarred cloak, Plank box for a tree, Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Silver mirror, Cart, Saddle, Anvil, Long rope, Dutch stove, Wooden tub for a tree, Cut basalt, Tusk arch, Teal pebbles, Green pebbles, Violet pebbles, Obsidian sword, Obsidian mirror, Red planks, Soapstone stove, Sulphur lantern, Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet, Coral beads, Coral pendant, Fat, Tooth, Bear hide, Lard, Shell beads, Bone amulet, Bone needle, Amber pendant, Sap cup, Rubber tree sap, Red roe, Ice swan, Ice deer, Ice mammoth, Tooth necklace, Coral on a stand, Carved pole, Pack of cards, Pumpkin lantern, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Ice lantern, Water compass, Turquoise beads, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Soapstone lamp, Copper ingot, Berry ice, White dye, Rope arrow, Jerky, Leather, Paper, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Raisins, Dried thyme, Dried mint, Dried fireweed, Waterer, Log wall, Log hive, Weather vane, Charcoal, Raft, Tar, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Juniper hedge, Shrub hedge, Rosehip hedge, Sunflower oil, Butter, Salted fish, Fish pie, Smoked fish, Fish soup, Stone statue, Stone statue, Watering can with water, Bucket of water, Milk, Book, Fireflies in a jar, Tin ore, Copper watering can with water, Empty lantern, Iron ore, Gold ore, Platinum ore, Silver ore, Empty sulphur lantern, Empty pumpkin lantern, Empty ice lantern, Empty soapstone lamp, Rug, Little rug, Wide rug, Large rug, Runner rug, Pickled mushrooms, White grape juice, Treasure chest, Nest, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Sky iron knife, Piece of the sky, Cheese, Aged cheese, Sour milk, Mushroom lamp, Tallow candle, Ambergris perfume, Nettle salve, Salted lard, Smoked lard, Rubber, Salted roe, Grains of gold, Bronze ingot, Compass, Leather bag, Leather sling, Waterskin, Canvas backpack, Blank note, Thyme tea, Herbal blend, Healing balm, Mint tea, Fireweed tea, Honeycomb, Bee colony, Glass, Gold ingot, Black dye, Tin ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Big fishing net, Clay tub for a tree, Fishing net, Pillow, Feather bed, Swimming vest, Iron chair, Iron bed, Singing bowl, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Brick, Flatbread, Poppy-seed roll, Roof tiles, Mushroom pie, Honey gingerbread, Apple pie, Berry pie, Green roof tiles, Treasure map, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Smoked meat, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Gold block, Platinum block, Silver block, Safe, Iron needle, Steel needle, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron shears, Steel shears, Iron skates, Candlestick, Iron watering can, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Pallasite lamp, Roast with truffle, Fried eggs, Fur sleeping bag, Hide quiver, Waterskin with water, Waterskin with sea water, Note, Oil lamp, Cheese flatbread, Cottage cheese, Iron watering can with water, Flatbread with roe, Honey, Beeswax, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Kvass wort, Golden root tea, Boiled egg, Shellfish chowder, Meat stew, Mead wort, Hot cocoa, Yellow dye, Pink dye, Violet dye, Brown dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemonade, Boiled crayfish, Crayfish soup, Roasted acorns, Primrose tea, Mushroom omelette, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Chocolate, Cloudberry jam, Syrniki, Wilted flowers, Wax candle, Ambergris incense |
| Log `resources:log` | Waterer, Log wall, Boundary post, Carved pole, Weather vane, Team banner, Great banner, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Anvil, Gold pan, Charcoal, Tar, Raft, Planks, Water compass, Water compass (needle), Sap cup, Straw dummy, Log hive, Well, Zip line post, Zip line trestle, Zip line gate | Waterer, Log wall, Boundary post, Carved pole, Weather vane, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Gold pan, Charcoal, Raft, Water compass, Straw dummy, Log hive, Well, Zip line post, Zip line trestle, Zip line gate, Team banner, Great banner, Tar, Anvil, Grains of gold, Snowman, Copper ingot, Glass, Blank note, Gold ingot, Black dye, Tin ingot, Bronze ingot, Bloom, Platinum ingot, Silver ingot, Iron ingot, Steel ingot, Honeycomb, Bee colony, Rowing boat, Drip barrel, Fire arrow, Big fishing net, Lantern, Tar torch, Tarred cloak, Plank box for a tree, Canoe, Note, Empty lantern, Gold block, Platinum block, Silver block, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shears, Steel shears, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Iron watering can, Pearl ring, Compass, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Copper gold pan, Rope with a grappling hook, Copper hoe, Ice auger, Copper ring, Copper axe, Kalimba, Copper knife, Copper needle, Copper pickaxe, Copper scythe, Copper shield, Copper shovel, Copper sickle, Sundial, Copper sword, Copper watering can, Zip line rope, Sulphur lantern, Glass jar, Greenhouse, Fish bowl, Aquarium, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Large aquarium, Grandfather clock, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Silver mirror, Cart, Saddle, Long rope, Dutch stove, Wooden tub for a tree, Honey, Beeswax, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Iron watering can with water, Tin ore, Copper watering can with water, Empty sulphur lantern, Fireflies in a jar, Iron ore, Gold ore, Platinum ore, Silver ore, Mushroom lamp, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Apple pie, Berry pie, Lemonade, Wax candle, Ambergris incense, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Golden root tea, Mead, Empty soapstone lamp, Rocking chair, Canopy bed, Herringbone parquet, Stepped parquet, Slanting parquet |
| Apple `plants:apple` | Goose with apples, Apple pastila, Berry pastila, Apple jam, Apple juice, Apple pie | Goose with apples, Apple juice, Pastila, Apple jam, Apple pie, Cider, Vinegar, Pickled mushrooms |
| Kapok `plants:kapok` | Feather bed, Kapok pillow, Swimming vest | Feather bed, Swimming vest, Canopy bed |
| Cherries `plants:cherry` | Dried berries, Berry pastila, Berry ice, Berry pie, Cherry jam | Cherry jam |
| Acorn `plants:acorn` | Roasted acorns, Brown dye | Roasted acorns, Brown dye |
| Rowan `plants:rowan` | Spruce wreath, Spruce garland, Dried berries, Berry pastila, Berry ice, Rowan jam, Berry pie | Frosted rowan, Spruce wreath, Spruce garland, Rowan jam |
| Frosted rowan `plants:rowan_frosted` | Spruce wreath, Spruce garland, Dried berries, Berry pastila, Berry ice, Rowan jam, Berry pie | — |
| Cone `plants:cone` | Spruce wreath, Spruce garland | Spruce wreath, Spruce garland |
| Bait `tools:bait` | Fishing rod, Winter rod, Fish trap, Crayfish trap | — |
| Pebbles `tools:sling_stone` | Sling, Leather sling | — |
| Roach `animals:roach` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie, Crayfish trap | — |
| Pike `animals:pike` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | — |
| Salmon `animals:salmon` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | — |
| Sockeye in spawning dress `animals:spawning_sockeye` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | — |
| Sockeye with roe `animals:roe_sockeye` | Roast fish, Red roe (cut up a salmon with roe), Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | Red roe, Salted roe, Flatbread with roe |
| Atlantic salmon in spawning dress `animals:spawning_atlantic` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | — |
| Atlantic salmon with roe `animals:roe_atlantic` | Roast fish, Red roe (cut up a salmon with roe), Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | — |
| Pink salmon in spawning dress `animals:spawning_pink` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | — |
| Pink salmon with roe `animals:roe_pink` | Roast fish, Red roe (cut up a salmon with roe), Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | — |
| Red roe `animals:salmon_roe` | Salted roe, Bait (from red roe) | Salted roe, Flatbread with roe |
| Cod `animals:cod` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | — |
| Parrotfish `animals:parrotfish` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | — |
| Catfish `animals:catfish` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | — |
| Burbot `animals:burbot` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | — |
| Tench `animals:tench` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie | — |
| Perch `animals:perch` | Roast fish, Salted fish, Smoked fish, Fish soup, Fish in vinegar, Fish pie, Crayfish trap | — |
| Cut stone `materials:cut_stone` | Setts, Whitewashed stone, Stone bench, Stone table, Stone bed, Small mosaic tile, Mosaic tile, Large mosaic tile, Stone statue, Sundial, Hand quern | Setts, Whitewashed stone, Stone bench, Stone table, Small mosaic tile, Mosaic tile, Large mosaic tile, Stone statue, Hand quern, Stone bed, Sundial, Stone statue, Stone statue, Sunflower oil |
| Arrow `tools:arrow` | Wooden bow, Composite bow, Fire arrows, Rope arrow | Rope arrow, Fire arrow, Rope arrow |
| Raw meat `animals:raw_meat` | Crayfish trap, Roast meat, Jerky, Salted meat, Smoked meat, Roast with truffle, Meat stew, Meat stew, Meat in vinegar | Roast meat, Salted meat, Jerky, Smoked meat, Roast with truffle, Meat stew |
| Hide `animals:hide` | Leather, Fur sleeping bag, Fur hat, Fur coat, Fur boots, Hide rug, Hide on the wall, Drum, Hide quiver, Bone skates, Iron skates, Snowshoes, Hide tent | Bone skates, Snowshoes, Hide tent, Hide rug, Hide on the wall, Leather, Fur sleeping bag, Fur hat, Hide quiver, Fur coat, Fur boots, Drum, Iron skates, Bear cloak, Bellows, Leather trousers, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Blank book, Canvas backpack, Packs, Saddlebags, Composite bow, Leather quiver, Cart, Saddle, Waterskin with water, Waterskin with sea water, Book, Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemonade, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Bone `animals:bone` | Bone glue, Composite bow, Bone-tipped arrows, Bone amulet, Fish spear, Bone needle, Bone skates | Fish spear, Bone skates, Bone amulet, Bone needle, Bone glue, Composite bow, Fur sleeping bag, Fur hat, Hide quiver, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Bear cloak, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Waterskin, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Canvas backpack, Packs, Saddlebags, Pillow, Feather bed, Swimming vest, Canvas tent, Tarred cloak, Leather quiver, Saddle, Waterskin with water, Waterskin with sea water, Canopy bed, Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemonade, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Fat `animals:fat` | Roast with truffle, Fried eggs, Fried eggs (an ostrich's egg), Apple pie, Berry pie, Fish pie, Mushroom pie, Empty soapstone lamp, Leather, Nettle salve, Tallow candle, Soapstone lamp, Ambergris perfume | Leather, Tallow candle, Ambergris perfume, Nettle salve, Soapstone lamp, Fish pie, Mushroom pie, Roast with truffle, Fried eggs, Apple pie, Berry pie, Empty soapstone lamp, Bear cloak, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Blank book, Canvas backpack, Packs, Saddlebags, Composite bow, Leather quiver, Cart, Saddle, Pumpkin lantern, Ice lantern, Sky lantern, Round sky lantern, Box sky lantern, Floating lantern, Candlestick, Pallasite lamp, Healing balm, Waterskin with water, Waterskin with sea water, Book, Empty pumpkin lantern, Empty ice lantern, Fallen lantern, Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemonade, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Goose carcass `animals:goose_carcass` | Raw meat (butcher a goose), Goose with apples | Goose with apples |
| Lard `animals:lard` | Roast with truffle, Fried eggs, Fried eggs (an ostrich's egg), Apple pie, Berry pie, Fish pie, Mushroom pie, Salted lard, Smoked lard | Salted lard, Smoked lard |
| Leather `materials:leather` | Bear cloak, Blank book, Canvas backpack, Composite bow, Packs, Cart, Saddle, Saddlebags, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Leather quiver, Rain catcher, Waterskin | Bear cloak, Bellows, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Leather bag, Leather sling, Rain catcher, Waterskin, Blank book, Canvas backpack, Packs, Saddlebags, Composite bow, Leather quiver, Cart, Saddle, Waterskin with water, Waterskin with sea water, Book, Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemonade, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Paper `materials:paper` | Pack of cards, Blank book, Treasure chest, Blank notes, Sky lanterns, Round sky lanterns, Box sky lanterns | Pack of cards, Treasure chest, Sky lantern, Round sky lantern, Box sky lantern, Blank note, Blank book, Treasure map, Fallen lantern, Note, Book |
| Nettle leaves `plants:nettle_leaves` | Nettle salve, Green dye | Nettle salve, Green dye, Healing balm, Green roof tiles |
| Pear `plants:pear` | Dried pears, Pear jam | Dried pears, Pear jam |
| Plums `plants:plum` | Prunes, Plum jam | Prunes, Plum jam |
| Driftwood `resources:driftwood` | Plank of driftwood, Wind chime of shells | Wind chime, Planks, Coral on a stand, Feeder, Weather vane, Trophy board, Insect frame, Insect case, Big chest, Wooden bow, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Door, Door 2×2, Door 2×3, Gate 3×3, Smokehouse, Compost bin, Game board, Game table, Treasure chest, Figurine shelf, Bellows, Hatch, Hatch 2×2, Loom, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Wall shelf, Note board, Wall note board, Potter's wheel, Deck boards, Drum, Gusli, Lyre, Rain barrel, Wooden shield, Wooden shovel, Sign, Signpost, Wall board, Spinning wheel, Bread in a bowl, Framed flower, Hand quern, Straw target, Watering can, Nest, Plank coop, Log hive, Frame hive, Churn, Cheese press, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Well, Bucket, Zip line gate, Wall flag, Card table, Pumpkin scarecrow, Greenhouse, Copper hoe, Ice auger, Bed, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Fish bowl, Aquarium, Copper axe, Kalimba, Copper knife, Glass mirror, Copper pickaxe, Scarecrow, Copper scythe, Copper shield, Copper shovel, Copper sword, Dye vat, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line rope, Rowing boat, Drip barrel, Plank box for a tree, Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Music box, Bronze pickaxe, Bronze scythe, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Cart, Saddle, Wooden tub for a tree, Iron hoe, Iron axe, Steel axe, Iron knife, Steel knife, Iron pickaxe, Steel pickaxe, Iron scythe, Steel scythe, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron spear, Iron sword, Steel sword, Sky iron knife, Piece of the sky, Obsidian sword, Herringbone parquet, Stepped parquet, Slanting parquet, Treasure map, Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush, Watering can with water, Bucket of water, Milk, Tin ore, Iron ore, Gold ore, Platinum ore, Silver ore, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Ruby, Obsidian, Mammoth tusk, Volcanic ash, Golden root, Pumice, Composite bow, Honeycomb, Bee colony, Cheese, Aged cheese, Cider, Sour turnip, Sour carrot, Vinegar, Sauerkraut, Sour beet, Red wine, Aged red wine, Kvass, White wine, Aged white wine, Mead, Beer, White grapes, Pink grapes, Sour milk, Smoked meat, Smoked fish, Smoked lard, Compost, Cloth, Rug, Little rug, Wide rug, Large rug, Runner rug, Raw pot, Raw crucible, Raw oil lamp, Juniper hedge, Shrub hedge, Rosehip hedge, Sunflower oil, Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Tin ingot, Bloom, Platinum ingot, Silver ingot, Red planks, Cut basalt, Amethyst pendant, Violet pebbles, Emerald ring, Topaz bracelet, Turquoise beads, Teal pebbles, Pallasite lamp, Singing bowl, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Sulphur lantern, Ruby diadem, Obsidian knife, Obsidian mirror, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Golden root tea, Rug, Little rug, Wide rug, Large rug, Runner rug, Honey, Beeswax, Cheese flatbread, Pickled mushrooms, White grape juice, Cottage cheese, Empty soapstone lamp, Empty sulphur lantern, Clay tub for a tree, Wicker armchair, Folding screen, Team banner, Great banner, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Down jacket, Blank book, Canvas backpack, Floating lantern, Packs, Saddlebags, Fishing net, Kite, Pillow, Stone bed, Feather bed, Swimming vest, Rubber boots, Canvas tent, Fire arrow, Tar torch, Tarred cloak, Iron chair, Iron bed, Canopy bed, Clay pot, Jug, Mugs, Crucible, Empty oil lamp, Bronze ingot, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Rocking chair, Grandfather clock, Canoe, Book, Oil lamp, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Apple pie, Berry pie, Lemonade, Wax candle, Ambergris incense, Syrniki, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Bronze mirror, Bronze needle, Leather quiver, Bronze shears, Steel ingot, Anvil, Long rope, Dutch stove, Safe, Iron needle, Iron shears, Iron sickle, Iron skates, Candlestick, Iron watering can, Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Tar, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Healing balm, Wilted flowers, Iron watering can with water, Steel needle, Steel shears, Compass, Big fishing net, Lantern, Green roof tiles, Gold block, Gold ring, Gold circlet, Gold goblet, Empty lantern |
| Seaweed `resources:seaweed` | Dried seaweed, Compost from seaweed | Dried seaweed |
| Compost `plants:compost` | Shrub hedge, Juniper hedge, Rosehip hedge, Wooden tub for a tree, Clay tub for a tree, Plank box for a tree | Shrub hedge, Juniper hedge, Rosehip hedge, Clay tub for a tree, Plank box for a tree, Wooden tub for a tree |
| Weeds `plants:weeds` | Compost from weeds, Fibre from weeds | — |
| Tallow candle `tools:tallow_candle` | Empty pumpkin lantern, Empty ice lantern, Pumpkin lantern, Floating lanterns, Ice lantern, Pallasite lamp, Sky lanterns, Round sky lanterns, Box sky lanterns, Candlestick | Pumpkin lantern, Ice lantern, Sky lantern, Round sky lantern, Box sky lantern, Floating lantern, Candlestick, Pallasite lamp, Empty pumpkin lantern, Empty ice lantern, Fallen lantern |
| Pumpkin `plants:pumpkin` | Baked pumpkin, Pumpkin lantern, Pumpkin scarecrow | Baked pumpkin, Pumpkin lantern, Pumpkin scarecrow, Empty pumpkin lantern |
| Glass `materials:glass` | Glass bottle, Glass jar, Greenhouse, Lantern, Pallasite lamp, Fish bowl, Aquarium, Large aquarium, Grandfather clock, Glass mirror, Compass, Sulphur lantern, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2 | Glass jar, Greenhouse, Fish bowl, Aquarium, Glass mirror, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Lantern, Large aquarium, Compass, Pallasite lamp, Sulphur lantern, Grandfather clock, Fireflies in a jar, Empty lantern, Empty sulphur lantern, Mushroom lamp |
| Iron ingot `materials:iron_bar` | Cart, Saddle, Steel ingot, Anvil, Iron hoe, Long rope, Iron chair, Iron bed, Safe, Dutch stove, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Wooden tub for a tree | Cart, Saddle, Steel ingot, Anvil, Long rope, Dutch stove, Wooden tub for a tree, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Compass, Ruby, Obsidian, Mammoth tusk, Gold block, Platinum block, Silver block, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Pearl ring, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Sulphur lantern, Golden root tea, Empty soapstone lamp, Empty sulphur lantern, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Steel ingot `materials:steel_bar` | Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword | Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Ruby, Obsidian, Mammoth tusk, Ruby diadem, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch |
| Gold ingot `materials:gold_bar` | Gold block, Topaz bracelet, Emerald ring, Ruby diadem, Gold ring, Gold circlet, Gold goblet | Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem |
| Silver ingot `materials:silver_bar` | Silver block, Amethyst pendant, Silver mirror, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring | Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant |
| Tar `materials:tar` | Rowing boat, Drip barrel, Fire arrows, Big fishing net, Lantern, Canoe, Tar torch, Tarred cloak, Plank box for a tree | Rowing boat, Drip barrel, Fire arrow, Big fishing net, Lantern, Tar torch, Tarred cloak, Plank box for a tree, Canoe, Empty lantern |
| Raw pot `tools:raw_pot` | Clay pot, Jug, Mugs | Clay pot, Jug, Mugs, Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Tar, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Syrniki, Healing balm, Golden root tea, Wilted flowers, Cheese, Beer, Composite bow, Rowing boat, Drip barrel, Fire arrow, Big fishing net, Lantern, Tar torch, Tarred cloak, Plank box for a tree, Canoe, Aged cheese, Green roof tiles, Empty lantern, Cheese flatbread |
| Clay pot `tools:pot` | Vase with a bouquet, Vase of flowers, Smoker | Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Vase of flowers, Smoker, Roasted acorns, Roast with truffle, Bone glue, Nettle salve, Tar, Primrose tea, Boiled egg, Fried eggs, Mushroom omelette, Shellfish chowder, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Boiled crayfish, Crayfish soup, Syrniki, Healing balm, Golden root tea, Wilted flowers, Cheese, Beer, Composite bow, Rowing boat, Drip barrel, Fire arrow, Big fishing net, Lantern, Tar torch, Tarred cloak, Plank box for a tree, Canoe, Aged cheese, Green roof tiles, Empty lantern, Cheese flatbread |
| Bronze ingot `materials:bronze_bar` | Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Grandfather clock, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword | Large aquarium, Bronze axe, Bell, Bells, Bronze knife, Bronze mirror, Music box, Bronze needle, Bronze pickaxe, Leather quiver, Bronze scythe, Bronze shears, Bronze shield, Bronze shovel, Bronze spear, Bronze sword, Grandfather clock, Iron ore, Gold ore, Platinum ore, Silver ore, Bloom, Platinum ingot, Silver ingot, Iron ingot, Platinum block, Silver mirror, Silver block, Silver ring, Rock crystal pendant, Silver goblet, Pearl ring, Amethyst pendant, Cart, Saddle, Steel ingot, Anvil, Long rope, Dutch stove, Wooden tub for a tree, Iron hoe, Iron chair, Iron bed, Safe, Iron axe, Iron knife, Iron needle, Iron pickaxe, Iron scythe, Iron shears, Iron shield, Iron shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Candlestick, Iron watering can, Mahogany log, Basalt, Amethyst, Emerald, Topaz, Turquoise, Meteoric iron, Soapstone, Sulphur, Volcanic ash, Golden root, Pumice, Iron watering can with water, Steel axe, Steel knife, Steel needle, Steel pickaxe, Steel scythe, Steel shears, Steel shield, Steel shovel, Steel sword, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Compass, Ruby, Obsidian, Mammoth tusk, Gold block, Gold ring, Gold circlet, Gold goblet, Topaz bracelet, Emerald ring, Ruby diadem, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Red planks, Cut basalt, Violet pebbles, Turquoise beads, Teal pebbles, Green pebbles, Soapstone lamp, Soapstone stove, Sulphur torch, Sulphur lantern, Golden root tea, Empty soapstone lamp, Empty sulphur lantern, Obsidian knife, Obsidian sword, Obsidian mirror, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Tusk arch, Rocking chair, Canopy bed, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Red planks `tools:mahogany_planks` | Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet | Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet |
| Rubber `tools:rubber` | Rubber boots, Ball | Ball, Rubber boots |
| Hare fluff `animals:rabbit_fluff` | Wool yarn, Wool yarn on the spinning wheel | Wool yarn, Poncho, Wool sweater, Knitted hat, Wool scarf |
| Sheep's wool `animals:sheep_wool` | Wool yarn, Wool yarn on the spinning wheel, Felt boots | Felt boots |
| Goat down `animals:goat_down` | Wool yarn, Wool yarn on the spinning wheel, Down shawl | Down shawl |
| Wool yarn `animals:wool_yarn` | Cloth from yarn, Poncho, Wool sweater, Knitted hat, Wool scarf | Poncho, Wool sweater, Knitted hat, Wool scarf |
| Flax stems `plants:flax_stalks` | Linen thread, Linen thread on the spinning wheel | Linen thread |
| Wild flowers `plants:wild_flowers` | Bouquet, Wreath of wild flowers, Hanging basket of wild flowers, Ambergris perfume | Bouquet, Wreath of wild flowers, Hanging basket of wild flowers, Ambergris perfume, Vase of flowers, Wilted flowers |
| Seed `plants:grain` | Flour, Flour on the quern, Milk porridge, Beer wort | Flour, Milk porridge, Beer wort, Beer, Flatbread, Poppy-seed roll, Fish pie, Mushroom pie, Honey gingerbread, Pancakes, Apple pie, Berry pie, Syrniki, Bread in a bowl, Flatbread with roe, Kvass wort, Cheese flatbread, Kvass |
| Flour `plants:flour` | Flatbread, Poppy-seed roll, Honey gingerbread, Pancakes, Syrniki, Apple pie, Berry pie, Fish pie, Mushroom pie | Flatbread, Poppy-seed roll, Fish pie, Mushroom pie, Honey gingerbread, Pancakes, Apple pie, Berry pie, Syrniki, Bread in a bowl, Flatbread with roe, Kvass wort, Cheese flatbread, Kvass |
| Flatbread `plants:flatbread` | Bread in a bowl, Flatbread with roe, Cheese flatbread, Kvass wort | Bread in a bowl, Flatbread with roe, Kvass wort, Cheese flatbread, Kvass |
| Evening primrose flowers `plants:evening_primrose` | Primrose tea, Flower wreath, Framed flower, Vase of flowers, Yellow dye | Flower wreath, Framed flower, Primrose tea, Yellow dye |
| Sunflower seeds `plants:sunflower_seeds` | Roasted seeds, Sunflower oil | Roasted seeds, Sunflower oil |
| Waterskin with water `tools:waterskin_full` | Strange brew, Solyanka, Pot roast, Fisherman's soup, Porridge, Compote, Mushroom soup, Milk soup, Garden soup, Egg soup, Boiled egg, Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Dye vat, Kvass wort, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Golden root tea, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemonade, Boiled crayfish, Crayfish soup | Dye vat, Kvass wort, Boiled egg, Shellfish chowder, Meat stew, Fish soup, Mead wort, Hot cocoa, Black dye, Yellow dye, Pink dye, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Lemonade, Boiled crayfish, Crayfish soup, Golden root tea, Kvass, Mead, Beer, Green roof tiles |
| Waterskin with sea water `tools:waterskin_sea` | Waterskin with water (boil sea water), Waterskin with water (boil sea water in a pot) | — |
| Egg `animals:egg` | Boiled egg, Fried eggs, Mushroom omelette, Pancakes, Syrniki | Boiled egg, Fried eggs, Mushroom omelette, Pancakes, Syrniki |
| Ostrich's egg `animals:ostrich_egg` | Fried eggs (an ostrich's egg), Omelette (an ostrich's egg) | — |
| Clam `animals:clam` | Baked shellfish (clams), Shellfish chowder (clams) | Baked shellfish, Shellfish chowder |
| Pearl mussel `animals:mussel` | Baked shellfish (mussels), Shellfish chowder (mussels), Bait (from a mussel) | Pearl, Pearl necklace, Pearl ring |
| Pearl `animals:pearl` | Pearl necklace, Pearl ring | Pearl necklace, Pearl ring |
| Honey `plants:honey` | Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Apple pie, Berry pie, Lemonade | Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Mead wort, Honey gingerbread, Chocolate, Cloudberry jam, Apple pie, Berry pie, Lemonade, Mead |
| Beeswax `plants:beeswax` | Wax candle, Ambergris incense | Wax candle, Ambergris incense |
| Ambergris `animals:ambergris` | Ambergris incense, Ambergris perfume | Ambergris perfume, Ambergris incense |
| Cocoa beans `plants:cocoa_beans` | Hot cocoa, Chocolate, Cocoa with milk | Hot cocoa, Chocolate, Cocoa with milk |
| Milk `animals:milk` | Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk | Sour milk, Butter, Young cheese, Milk porridge, Pancakes, Cocoa with milk, Cottage cheese, Cheese, Aged cheese, Syrniki, Cheese flatbread |
| Sour milk `animals:sour_milk` | Butter from sour milk, Cottage cheese | Cottage cheese, Syrniki |
| Butter `animals:butter` | Roast with truffle, Fried eggs, Fried eggs (an ostrich's egg), Apple pie, Berry pie, Fish pie, Mushroom pie | — |
| Yellow dye `plants:dye_yellow` | Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas | — |
| Red dye `plants:dye_red` | Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas | — |
| Blue dye `plants:dye_blue` | Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas | — |
| Vinegar `plants:vinegar` | Pickled mushrooms, Meat in vinegar, Fish in vinegar | Pickled mushrooms |
| Dark grapes `plants:grape` | Raisins, Grape juice | Raisins, Grape juice, Red wine, Aged red wine |
| White grapes `plants:white_grape` | Raisins, White grape juice | White grape juice, White wine, Aged white wine |
| Pink grapes `plants:pink_grape` | Raisins, Grape juice | — |
| Dried thyme `plants:dried_thyme` | Thyme tea, Herbal blend, Healing balm | Thyme tea, Herbal blend, Healing balm |
| Dried mint `plants:dried_mint` | Mint tea, Herbal blend | Mint tea, Herbal blend |
| Dried fireweed `plants:dried_fireweed` | Fireweed tea, Herbal blend | Fireweed tea, Herbal blend |
| Rose hip `plants:rosehip` | Dried berries, Berry pastila, Berry ice, Rose hip jam, Berry pie, Rosehip tea | Frosted rose hips, Rose hip jam, Rosehip tea |
| Frosted rose hips `plants:rosehip_frosted` | Dried berries, Berry pastila, Berry ice, Rose hip jam, Berry pie, Rosehip tea | — |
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
| Wild vine | mow | Dark grape cutting, White grape cutting, Pink grape cutting, Dark grapes | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
| Wild lemon | mow | Lemon, Lemon seeds | hands, Ivory-handled sword, Obsidian sword, Stone scythe, Wooden scythe, Copper scythe, Bronze scythe, Iron scythe, Steel scythe, Stone sickle, Copper sickle, Iron sickle, Wooden sword, Stone sword, Copper sword, Bronze sword, Iron sword, Steel sword |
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
| Hands, no station | — | 0 | Dry bouquet, Cord, Coral beads, Coral pendant, Coral on a stand, Bandage, Snowball, Campfire, Feeder, Waterer, Haystack, Log wall, Wattle, Snowman, Kapok, Spruce wreath, Spruce garland, Big snare, Boundary post, Carved pole, Fence, Wicket, Gate, Woven hat, Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Fish trap, Fishing rod, Bait, Ladder, Pit cover, Sling, Pebbles, Bird snare, Torch, Live trap, Weather vane, Whetstone, Woven pouch, Wicker armchair, Folding screen, Workbench, Red roe (cut up a salmon with roe), Insect net, Raw meat (butcher a small carcass), Raw meat (butcher a carcass), Raw meat (butcher a bear), Bird call, Raw meat (butcher a goose), Raw meat (butcher a moose), Salted meat, Salted fish, Raw meat (butcher a pig), Salted lard, Fibre from weeds, Grass bedding, Fur sleeping bag, Game board, Pack of cards, Treasure chest, Tallow candle, Pumpkin lantern, Canvas backpack, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Floating lanterns, Bottle for a message, Turquoise beads, Mushroom lamp, Gold pan, Stone hoe, Ice lantern, Ice swan, Ice deer, Ice mammoth, Berry ice, Ice pick, Winter rod, Ivory flute, Ivory seal, Ivory owl, Ivory mammoth, Shell beads, Tooth necklace, Bone amulet, Braided bracelet, Feather ornament, Raft, Small fishing net, Fishing net, Big fishing net, Leather bag, Leather sling, Fish spear, Pillow, Door wreath, Feather bed, Kapok pillow, Swimming vest, Blank notes, Pipe, Flute, Flint knife, Bone needle, Water compass, Water compass (needle), Wooden pickaxe, Amber pendant, Wicker quiver, Hide quiver, Sap cup, Sap cup from a coconut, Wooden scythe, Wicker shield, Stone sickle, Sign, Signpost, Bone skates, Sky lanterns, Round sky lanterns, Box sky lanterns, Snowshoes, Soapstone lamp, Flint spear, Wool yarn, Linen thread, Thread (of silk), Sulphur torch, Wooden sword, Bouquet, Wreath of wild flowers, Vase with a bouquet, Flour, Salted roe, Flatbread with roe, Bait (from red roe), Flower wreath, Vase of flowers, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Tar torch, Hide tent, Canvas tent, Waterskin, Nest, Wicker coop, Raw meat (butcher an ostrich), Bait (from a mussel), Pearl necklace, Log hive, Smoker, Honey and wax, Wax candle, Mead wort, Ambergris incense, Ambergris perfume, Cocoa beans, Kvass wort, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine, Apple juice, Pickled mushrooms, Grape juice, White grape juice, Meat in vinegar, Fish in vinegar, Shrub hedge, Juniper hedge, Rosehip hedge, Lemonade, Crayfish trap, Wind chime of shells | — |
| Campfire `core:campfire` | `campfire` | 0 | Roast mushrooms, Baked potato, Poultice, Roasted acorns, Roast fish, Roast meat, Goose with apples, Roast with truffle, Bone glue, Nettle salve, Sundew glue, Baked pumpkin, Rubber, Primrose tea, Roasted seeds, Waterskin with water (boil sea water), Boiled egg, Fried eggs, Mushroom omelette, Fried eggs (an ostrich's egg), Omelette (an ostrich's egg), Baked shellfish (clams), Baked shellfish (mussels), Shellfish chowder (clams), Shellfish chowder (mussels), Meat stew, Meat stew, Fish soup, Blueberry jam, Raspberry jam, Currant jam, Cranberry jam, Rose hip jam, Rowan jam, Cherry jam, Apple jam, Pear jam, Plum jam, Hot cocoa, Chocolate, Cottage cheese, Young cheese, Milk porridge, Pancakes, Syrniki, Cheese flatbread, Cocoa with milk, Black dye, Yellow dye, Pink dye, Pink dye of raspberries, Violet dye, Brown dye, White dye, Grey dye, Green dye, Ochre dye, Red dye, Blue dye, Purple dye, Beer wort, Thyme tea, Mint tea, Fireweed tea, Herbal blend, Healing balm, Golden root tea, Cloudberry jam, Blue-green dye, Rust dye, Slate dye, Silver dye, Gold dye, Rosehip tea, Vegetable stew, Mushroom stew, Shchi, Borscht, Waterskin with water (boil sea water in a pot), Boiled crayfish, Crayfish soup, Waterskin with water (melt snow in a pot) | burns: put out and lit with fuel |
| Waterer `animals:waterer` | `waterer` | 4 | — | — |
| Sunken rowing boat `tools:sunken_rowboat` | `sunken_rowboat` | 0 | — | — |
| Sunken fishing boat `tools:sunken_longboat` | `sunken_longboat` | 0 | — | — |
| Ribs of an old boat `tools:sunken_ribs` | `sunken_ribs` | 0 | — | — |
| Weather vane `tools:weather_vane` | `vane` | 5 | — | — |
| Workbench `tools:workbench` | `workbench` | 2 | Trophy board, Insect frame, Insect case, Cut basalt, Cut stone, Setts, Whitewashed stone, Wall flag, Team banner, Great banner, Big chest, Bloomery, Wooden bow, Arrows, Fletched arrows, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Cellar bin, Chest, Box for travellers, Bandana, Hood, Linen shirt, Kilt, Linen trousers, Door, Door 2×2, Door 2×3, Gate 3×3, Drying rack, Down jacket, Smokehouse, Plank of driftwood, Compost bin, Bear cloak, Game table, Card table, Blank book, Pumpkin scarecrow, Composite bow, Bone-tipped arrows, Figurine shelf, Fireplace, Forge, Packs, Cart, Saddle, Saddlebags, Anvil, Bellows, Glass jar, Gold pan of planks, Copper gold pan, Rope with a grappling hook, Greenhouse, Hatch, Hatch 2×2, Fur hat, Fur coat, Leather trousers, Fur boots, Leather hat, Leather vest, Leather apron, Sandals, Moccasins, High boots, Copper hoe, Ice auger, Tusk arch, Copper ring, Kiln, Rowing boat, Drip barrel, Fire arrows, Kite, Lantern, Long rope, Loom, Table, Stool, Bed, Cupboard, Wide cupboard, Barrel, Chair, Bench, Hide rug, Hide on the wall, Brine tub, Stone bench, Stone table, Stone bed, Dutch stove, Bookcase, Wide bookcase, Wall shelf, Small mosaic tile, Mosaic tile, Large mosaic tile, White pebbles, Grey pebbles, Black pebbles, Red pebbles, Yellow pebbles, Teal pebbles, Green pebbles, Violet pebbles, Note board, Wall note board, Obsidian knife, Obsidian sword, Obsidian mirror, Small canvas, Wide canvas, Tall canvas, Large canvas, Tiny canvas, Strip canvas, Narrow canvas, Broad canvas, Full-length canvas, Huge canvas, Potter's wheel, Fish bowl, Aquarium, Large aquarium, Stone axe, Planks, Deck boards, Copper axe, Bronze axe, Bell, Drum, Gusli, Kalimba, Lyre, Bells, Copper knife, Bronze knife, Red planks, Rocking chair, Canopy bed, Grandfather clock, Canoe, Herringbone parquet, Stepped parquet, Slanting parquet, Bronze mirror, Silver mirror, Glass mirror, Music box, Copper needle, Bronze needle, Stone pickaxe, Copper pickaxe, Bronze pickaxe, Leather quiver, Rain barrel, Rain catcher, Rope arrow, Rubber boots, Ball, Scarecrow, Stone scythe, Copper scythe, Bronze scythe, Bronze shears, Wooden shield, Copper shield, Bronze shield, Wooden shovel, Copper shovel, Bronze shovel, Copper sickle, Wall board, Soapstone stove, Bronze spear, Spinning wheel, Poncho, Wool sweater, Knitted hat, Wool scarf, Down shawl, Felt boots, Stone statue, Sulphur lantern, Sundial, Stone sword, Copper sword, Bronze sword, Bread in a bowl, Framed flower, Hand quern, Tarred cloak, Straw target, Straw dummy, Watering can, Copper watering can, Plank coop, Frame hive, Churn, Cheese press, Dye vat, Slate, Black pebbles, Fermenting barrel, Grape trellis, Grape lattice, Grape arbour, Wooden tub for a tree, Plank box for a tree, Well, Bucket, Wind chime, Window, Window 1×2, Window 2×1, Window 2×2, Window 3×2, Zip line post, Zip line trestle, Zip line gate, Zip line rope | tools are mended here |
| Wall flag `tools:banner_small` | `banner_small` | 7 | — | — |
| Team banner `tools:banner` | `banner` | 7 | — | — |
| Great banner `tools:banner_large` | `banner_large` | 7 | — | — |
| Bloomery `tools:bloomery` | `bloomery` | 5 | Bloom, Steel ingot | burns: put out and lit with fuel |
| Drying rack `tools:drying_rack` | `drying_rack` | 3 | Jerky, Leather, Paper, Dried berries, Dried mushrooms, Apple pastila, Berry pastila, Dried pears, Prunes, Puffball powder, Dried seaweed, Raisins, Dried thyme, Dried mint, Dried fireweed | — |
| Smokehouse `animals:smokehouse` | `smokehouse` | 5 | Smoked meat, Smoked fish, Smoked lard | burns: put out and lit with fuel |
| Compost bin `plants:compost_bin` | `compost_bin` | 5 | Compost from rot, Compost from seaweed, Compost from grass, Compost from manure, Compost from weeds | — |
| Pumpkin scarecrow `plants:pumpkin_scarecrow` | `pumpkin_scarecrow` | 7 | — | — |
| Fireplace `tools:fireplace` | `fireplace` | 5 | — | burns: put out and lit with fuel; stands in for: Campfire |
| Forge `tools:forge` | `forge` | 5 | Copper ingot, Glass, Iron ingot, Tin ingot, Glass bottle, Gold ingot, Platinum ingot, Silver ingot, Gold bar from grains, Bronze ingot | burns: put out and lit with fuel |
| Anvil `tools:anvil` | `anvil` | 13 | Gold block, Platinum block, Silver block, Amethyst pendant, Topaz bracelet, Emerald ring, Ruby diadem, Iron hoe, Ivory-handled axe, Ivory-handled pickaxe, Ivory-handled shovel, Ivory-handled knife, Ivory-handled sword, Iron chair, Iron bed, Safe, Sky iron knife, Pallasite lamp, Singing bowl, Piece of the sky, Iron axe, Steel axe, Iron knife, Steel knife, Iron needle, Steel needle, Compass, Iron pickaxe, Steel pickaxe, Gold ring, Silver ring, Rock crystal pendant, Gold circlet, Gold goblet, Silver goblet, Iron scythe, Steel scythe, Iron shears, Steel shears, Iron shield, Steel shield, Iron shovel, Steel shovel, Iron sickle, Iron skates, Iron spear, Iron sword, Steel sword, Candlestick, Iron watering can, Pearl ring | — |
| Bellows `tools:bellows` | `bellows` | 5 | — | — |
| Greenhouse `tools:greenhouse` | `greenhouse` | 7 | — | — |
| Kiln `tools:kiln` | `kiln` | 3 | Brick, Charcoal, Tar, Clay pot, Crucible, Oil lamp, Jug, Mugs, Flatbread, Poppy-seed roll, Honey gingerbread, Roof tiles, Green roof tiles, Apple pie, Berry pie, Fish pie, Mushroom pie, Clay tub for a tree | burns: put out and lit with fuel |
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
| Grape juice `plants:grape_juice` | 1 | Dark grapes | — | — | — |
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
| Bear hide `animals:bear_hide` | 3 | Bear carcass, Flint, Branch, Fiber | Cord | — | Flint knife |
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
| Fish pie `plants:fish_pie` | 4 | Blind fish, Seed, Stone, Clay, Carcass, Branch, Flint, Fiber | Flour, Fat, Cord | Kiln, Workbench | Fishing rod, Flint knife |
| Flatbread `plants:flatbread` | 4 | Seed, Stone, Clay, Branch, Fiber | Flour, Cord | Kiln, Workbench | — |
| Mushroom pie `plants:mushroom_pie` | 4 | Mushroom, Seed, Stone, Clay, Carcass, Branch, Flint, Fiber | Flour, Fat, Cord | Kiln, Workbench | Flint knife |
| Pastila `plants:pastila` | 4 | Apple, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Poppy-seed roll `plants:poppy_bun` | 4 | Poppy seeds, Seed, Stone, Clay, Branch, Fiber | Flour, Cord | Kiln, Workbench | — |
| Prunes `plants:prunes` | 4 | Plums, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Puffball powder `plants:puffball_powder` | 4 | Puffball, Branch, Fiber | Cord | Drying rack, Workbench | — |
| Raisins `plants:raisins` | 4 | Dark grapes, Branch, Fiber | Cord | Drying rack, Workbench | — |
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
| Grape arbour `plants:grape_arbour` | 5 | Branch, Driftwood, Fiber, Flint | Planks, Cord | Workbench | Stone axe |
| Grape lattice `plants:grape_lattice` | 5 | Branch, Driftwood, Fiber, Flint | Planks, Cord | Workbench | Stone axe |
| Grape trellis `plants:grape_trellis` | 5 | Branch, Driftwood, Fiber, Flint | Planks, Cord | Workbench | Stone axe |
| Log hive `plants:log_hive` | 5 | Log, Driftwood, Fiber, Flint, Branch | Planks, Cord | Workbench | Stone axe |
| Pumpkin lantern `plants:pumpkin_lantern` | 5 | Pumpkin, Fiber, Flint, Branch, Carcass | Tallow candle, Fat, Cord | — | Flint knife |
| Hand quern `plants:quern` | 5 | Branch, Stone, Driftwood, Flint, Fiber | Cut stone, Planks, Cord | Workbench | Wooden pickaxe, Stone axe |
| Snowman `plants:snowman` | 5 | Snow, Branch, Carrot, Log, Flint, Stone, Clay, Fiber | Charcoal, Cord | Kiln, Workbench | Stone axe |
| Leather apron `tools:apron` | 5 | Fiber, Branch, Small carcass, Carcass, Flint | Leather, Cord, Hide, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
| Barrel `tools:barrel` | 5 | Driftwood, Fiber, Branch, Flint | Planks, Cord | Workbench | Stone axe |
| Bear cloak `tools:bear_cloak` | 5 | Bear carcass, Fiber, Branch, Small carcass, Carcass, Flint | Bear hide, Leather, Cord, Hide, Fat, Bone | Workbench, Drying rack | Bone needle, Flint knife |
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
| White grape juice `plants:white_grape_juice` | 6 | White grapes, White grape cutting, Branch, Driftwood, Fiber, Flint | Planks, Cord | Grape trellis, Workbench | Stone axe |
| Raw oil lamp `tools:raw_oil_lamp` | 6 | Clay, Stone, Branch, Driftwood, Flint, Fiber | Planks, Cord | Potter's wheel, Workbench | Stone axe |
| Raw pot `tools:raw_pot` | 6 | Clay, Stone, Branch, Driftwood, Flint, Fiber | Planks, Cord | Potter's wheel, Workbench | Stone axe |
| Down jacket `animals:down_jacket` | 7 | Goose down, Fiber, Branch, Small carcass, Flint, Driftwood | Cloth, Cord, Bone, Planks | Workbench, Loom | Bone needle, Flint knife, Stone axe |
| Ambergris incense `animals:incense` | 7 | Ambergris, Honeycomb, Log, Driftwood, Fiber, Flint, Branch | Beeswax, Planks, Cord | Log hive, Workbench | Stone axe |
| Packs `animals:packs` | 7 | Fiber, Branch, Small carcass, Carcass, Flint, Driftwood | Leather, Cloth, Cord, Hide, Fat, Bone, Planks | Workbench, Drying rack, Loom | Bone needle, Flint knife, Stone axe |
| Saddlebags `animals:saddlebags` | 7 | Fiber, Branch, Small carcass, Carcass, Flint, Driftwood | Leather, Cloth, Cord, Hide, Fat, Bone, Planks | Workbench, Drying rack, Loom | Bone needle, Flint knife, Stone axe |
| Crucible `materials:crucible` | 7 | Clay, Sand, Stone, Branch, Driftwood, Fiber, Flint | Raw crucible, Planks, Cord | Kiln, Potter's wheel, Workbench | Stone axe |
| Apple pie `plants:apple_pie` | 7 | Apple, Seed, Honeycomb, Stone, Clay, Carcass, Log, Branch, Flint, Driftwood, Fiber | Flour, Honey, Fat, Planks, Cord | Kiln, Log hive, Workbench | Flint knife, Stone axe |
| Berry pie `plants:berry_pie` | 7 | Cranberry, Seed, Honeycomb, Stone, Clay, Carcass, Log, Branch, Flint, Driftwood, Fiber | Flour, Honey, Fat, Planks, Cord | Kiln, Log hive, Workbench | Flint knife, Stone axe |
| Clay tub for a tree `plants:fruit_tub_clay` | 7 | Clay, Rot, Stone, Branch, Driftwood, Fiber, Flint | Compost, Planks, Cord | Kiln, Compost bin, Workbench | Stone axe |
| Honey gingerbread `plants:honey_gingerbread` | 7 | Seed, Honeycomb, Stone, Clay, Log, Branch, Driftwood, Fiber, Flint | Flour, Honey, Planks, Cord | Kiln, Log hive, Workbench | Stone axe |
| Juniper hedge `plants:juniper_hedge` | 7 | Juniper bush, Rot, Branch, Driftwood, Fiber, Flint | Compost, Planks, Cord | Compost bin, Workbench | Wooden shovel, Stone axe |
| Lemonade `plants:lemonade` | 7 | Lemon, Waterskin with water, Honeycomb, Fiber, Log, Small carcass, Carcass, Driftwood, Branch, Flint | Honey, Waterskin, Leather, Cord, Hide, Fat, Planks, Bone | Log hive, Drying rack, Workbench | Bone needle, Stone axe, Flint knife |
| Mead wort `plants:mead_wort` | 7 | Waterskin with water, Honeycomb, Fiber, Log, Small carcass, Carcass, Driftwood, Branch, Flint | Honey, Waterskin, Leather, Cord, Hide, Fat, Planks, Bone | Log hive, Drying rack, Workbench | Bone needle, Stone axe, Flint knife |
| Pumpkin scarecrow `plants:pumpkin_scarecrow` | 7 | Fiber, Pumpkin, Driftwood, Branch, Flint | Planks, Cloth, Cord | Workbench, Loom | Stone axe |
| Rosehip hedge `plants:rosehip_hedge` | 7 | Rose hip bush, Rot, Branch, Driftwood, Fiber, Flint | Compost, Planks, Cord | Compost bin, Workbench | Wooden shovel, Stone axe |
| Shrub hedge `plants:shrub_hedge` | 7 | Bush, Rot, Branch, Driftwood, Fiber, Flint | Compost, Planks, Cord | Compost bin, Workbench | Wooden shovel, Stone axe |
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
| Plank box for a tree `plants:fruit_tub_box` | 9 | Driftwood, Log, Rot, Branch, Flint, Stone, Clay, Fiber | Planks, Tar, Compost, Cord, Raw pot | Workbench, Kiln, Compost bin, Potter's wheel | Stone axe, Clay pot |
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
| Wooden tub for a tree `plants:fruit_tub` | 13 | Driftwood, Rot, Branch, Iron ore, Log, Flint, Stone, Clay, Fiber, Copper ore, Tin ore, Sand | Planks, Iron ingot, Compost, Bloom, Charcoal, Cord, Brick, Bronze ingot, Copper ingot, Tin ingot, Raw crucible | Workbench, Forge, Compost bin, Bloomery, Kiln, Potter's wheel | Stone axe, Bronze pickaxe, Crucible, Wooden pickaxe, Copper pickaxe |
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
- Materials: Rot, Bat droppings, Puppy in your arms, Kitten in your arms, Caught mouse, Stag antlers, Moose antlers, Ibex horns, Gazelle horns, Yak horns, Boar tusks, Bear claw, Wolf fang, Crocodile skull, Lock of a lion's mane, Ostrich plume, Golden eagle feather, Viper slough, Feather grass, Poppy seeds, Copperwort, Madder root, Wasp nest, Woad leaves, Fiber, Piece of coral, Moss, Seashell, Feather, Ochre, Murex snail, Flint, Branch, Cocoa pod, Bait, Small carcass, Carcass, Bear carcass, Goose down, Goose carcass, Moose's body, Piglet in your arms, Pig carcass, Nettle leaves, Sundew leaves, Driftwood, Manure, Weeds, Rustwort, Tinwort, Bottle with a message, Glass bottle, Bottle of water, Traveller's note, Sheet of notes, Piece of a map, Goldbloom, Silverweed, Hare fluff, Sheep's wool, Goat down, Flax stems, Spider's silk, Wild flowers, Evening primrose flowers, Live hen, Live rooster, Live chick, Ostrich's body, Ambergris, Dark grape cutting, White grape cutting, Pink grape cutting, Thyme sprigs, Mint sprigs, Fireweed leaves, Lemon seeds, Crayfish, Kapok, Pebbles, Hide, Bone, Bottle for a message, Bottle with a message, Wool yarn, Linen thread, Bouquet, Flour, Pearl, Cocoa beans, Turnip in brine, Carrot in brine, Cabbage in brine, Beet in brine.
- Food: Blueberry, Prickly pear fruit, Cranberry, Frosted cranberries, Currant, Beet, Cabbage, Carrot, Mushroom, Glowing mushroom, Morels, Honey fungus, Porcini, Chanterelles, Fly agaric, Onion, Peas, Potato, Raspberry, Turnip, Guelder rose berries, Frosted guelder rose, Cloudberry, Apple, Banana, Cherries, Coconut, Rowan, Frosted rowan, Truffle, Pear, Plums, Puffball, Seaweed, Pumpkin, Sunflower seeds, Egg, Ostrich's egg, Clam, Pearl mussel, Dark grapes, Rose hip, Frosted rose hips, Lemon, Roast mushrooms, Baked potato, Raw meat, Goose with apples, Baked pumpkin, Roasted seeds, Baked shellfish, Apple juice, Grape juice, Roast meat, Salted meat.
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
- Materials: **Caught hare**, **Cord**, Ash, Lodestone, Chalk, **Cabbage white**, **Brimstone**, **Small tortoiseshell**, **Common blue**, **Purple emperor**, **Ladybird**, **Stag beetle**, **Rose chafer**, **Grasshopper**, **Dragonfly**, Rubber tree sap, Arrow, Fat, Tooth, Bear hide, White pebbles, Grey pebbles, Yellow pebbles, **Grains of gold**, Black pebbles, Rubber, Bee colony, Vinegar, Compost, Raw pot, Raw crucible, Raw oil lamp, Sunflower oil, Beeswax.
- Food: Blind fish, Roach, Pike, Salmon, Sockeye in spawning dress, Sockeye with roe, Atlantic salmon in spawning dress, Atlantic salmon with roe, Pink salmon in spawning dress, Pink salmon with roe, Cod, Parrotfish, Catfish, Burbot, Tench, Perch, Red roe, Roast fish, Salted fish, Lard, Berry ice, Salted lard, Salted roe, Honeycomb, Milk, Sour milk, Cider, Sour turnip, Sour carrot, Sauerkraut, Sour beet, White grapes, Pink grapes, Red wine, Aged red wine, Smoked meat, Smoked fish, Smoked lard, Honey, Butter, Pickled mushrooms, White grape juice, White wine, Aged white wine.
- Light: **Torch**, Tallow candle, Pumpkin lantern, Empty pumpkin lantern, Ice lantern, Empty ice lantern.
- Clothes and bags: Straw hat, Grass cape, Leg wraps, Bast shoes, Fiber tunic, Woven pouch, Braided bracelet, Feather ornament, Wicker quiver, Coral beads, Coral pendant, Shell beads, Bone amulet, Amber pendant, Pearl necklace, Tooth necklace, Hide quiver.
- Planting: Blueberry bush, Currant bush, Juniper bush, Raspberry bush, Bush, Guelder rose bush, Banana bush, Cocoa tree, Rose hip bush.
- Blocks: Ice, Log, Cut stone, Slate, Planks, Log wall, Setts, Whitewashed stone, Deck boards.
- Construction: **Fence**, **Wicket**, **Gate**, **Ladder**, **Boundary post**, Carved door “Sun”, Carved door 2×2 “Sun”, Carved door “Branch”, Carved door 2×2 “Branch”, Carved door “Lozenges”, Carved door 2×2 “Lozenges”, Door, Door 2×2, Door 2×3, Gate 3×3, Hatch, Hatch 2×2.
- Furniture: Grass bedding, Ice swan, Ice mammoth, Ice deer, Carved pole, Stone bench, Stone table, Stone statue, Stone statue, Stone statue, Straw dummy, Big chest, Cellar bin, Chest, Box for travellers, Figurine shelf, Table, Stool, Cupboard, Wide cupboard, Barrel, Chair, Bench, Brine tub, Bookcase, Wide bookcase, Note board, Wall note board, Straw target, Fermenting barrel.
- Decor: Ammonite, Fossil bone, Leaf imprint, Geode, Spruce wreath, Spruce garland, Door wreath, Hanging basket of wild flowers, Hanging basket of yellow flowers, Hanging basket of white flowers, Hanging basket of red flowers, Hanging basket of pink flowers, Hanging basket of orange flowers, Hanging basket of violet flowers, Hanging basket of blue flowers, Wind chime, Hide rug, Hide on the wall, Carved hare, Carved duck, Carved horse, Carved figure, Carved fox, Carved deer, Carved bear, Small mosaic tile, Mosaic tile, Large mosaic tile, Coral on a stand, **Trophy board**, **Insect case**, **Insect frame**, Carved shutters “Sun”, Carved shutters “Branch”, Carved shutters “Lozenges”, Game table, Game board, Wall shelf, Ball, Sign, Signpost, Wall board, Framed flower, Grape trellis, Grape lattice, Grape arbour.
- Music: **Pipe**, **Flute**, **Drum**, **Gusli**, **Lyre**.

### 2. Wood, bone and leather `core:bone_leather`

Butchering, drying rack, leather from hide and fat, bone needle and glue, candle, bows and sling, cloth. Chains of up to 8 steps from the start.

- Tools: Leather sling, Sky lantern, Round sky lantern, Box sky lantern, **Waterskin**, **Waterskin with water**, **Waterskin with sea water**, Fishing net, **Kite**.
- Stations: **Drying rack**, **Loom**, **Rain catcher**, **Spinning wheel**, Dye vat.
- Materials: **Bird call**, **Leather**, **Paper**, **Ambergris perfume**, Dried thyme, Dried mint, Dried fireweed, Treasure map, Fallen lantern, **Cloth**, **Blank book**, **Book**, Packs, Saddlebags, Mead wort.
- Food: Jerky, Dried berries, Dried mushrooms, Pastila, Dried pears, Prunes, Dried seaweed, Raisins, Mead, Lemonade.
- Healing: Puffball powder.
- Light: Floating lantern, **Wax candle**, **Ambergris incense**.
- Clothes and bags: **Bone skates**, **Snowshoes**, **Felt boots**, **Fur hat**, **Poncho**, **Wool sweater**, **Knitted hat**, **Wool scarf**, **Down shawl**, **Bear cloak**, **Fur coat**, **Leather trousers**, **Fur boots**, **Leather hat**, **Leather vest**, **Leather apron**, **Sandals**, **Moccasins**, **High boots**, Leather bag, **Bandana**, **Hood**, **Linen shirt**, **Kilt**, **Linen trousers**, **Down jacket**, Canvas backpack, Swimming vest, Rubber boots.
- Construction: **Shrub hedge**, **Juniper hedge**, **Rosehip hedge**.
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
- Decor: Fish pie, Mushroom pie, Snowman, Bread in a bowl, Aquarium, Fish bowl, Sundial, Jug, Mugs, Apple pie, Berry pie, Clay tub for a tree, Vase of flowers, Wilted flowers, Hot cocoa, Chocolate, Cocoa with milk, Plank box for a tree.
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
- Decor: Wooden tub for a tree, Gold goblet, Silver goblet, Candlestick, Ivory mammoth, Ivory seal, Ivory owl, Pallasite lamp, Singing bowl, Piece of the sky, Grandfather clock.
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
    b69["Gold pan"]
    b71["Grains of gold"]
    b84["Stone hoe"]
    b87["Ice pick"]
    b89["Winter rod"]
    b96["Raft"]
    b99["Small fishing net"]
    b104["Fish spear"]
    b121["Potter's wheel"]
    b125["Stone axe"]
    b131["Pipe"]
    b132["Drum"]
    b133["Gusli"]
    b134["Flute"]
    b136["Lyre"]
    b138["Flint knife"]
    b146["Bone needle"]
    b152["Water compass"]
    b153["Stone pickaxe"]
    b154["Wooden pickaxe"]
    b159["Rain barrel"]
    b164["Stone scythe"]
    b165["Wooden scythe"]
    b173["Wicker shield"]
    b174["Wooden shield"]
    b179["Wooden shovel"]
    b184["Stone sickle"]
    b191["Flint spear"]
    b202["Wooden sword"]
    b203["Stone sword"]
    b208["Hand quern"]
    b212["Straw target"]
    b213["Straw dummy"]
    b214["Watering can with water"]
    b223["Churn"]
    b228["Crayfish trap"]
    b229["Well"]
    b230["Wind chime"]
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
    b56["Bear cloak"]
    b57["Fur sleeping bag"]
    b58["Blank book"]
    b59["Book"]
    b60["Pumpkin scarecrow"]
    b74["Fur hat"]
    b75["Fur coat"]
    b76["Leather trousers"]
    b77["Fur boots"]
    b78["Leather hat"]
    b79["Leather vest"]
    b80["Leather apron"]
    b81["Sandals"]
    b82["Moccasins"]
    b83["High boots"]
    b100["Fishing net"]
    b102["Kite"]
    b103["Leather sling"]
    b106["Loom"]
    b111["Small canvas"]
    b112["Wide canvas"]
    b113["Tall canvas"]
    b114["Large canvas"]
    b115["Tiny canvas"]
    b116["Strip canvas"]
    b117["Narrow canvas"]
    b118["Broad canvas"]
    b119["Full-length canvas"]
    b120["Huge canvas"]
    b160["Rain catcher"]
    b163["Scarecrow"]
    b187["Bone skates"]
    b189["Snowshoes"]
    b194["Spinning wheel"]
    b195["Poncho"]
    b196["Wool sweater"]
    b197["Knitted hat"]
    b198["Wool scarf"]
    b199["Down shawl"]
    b200["Felt boots"]
    b210["Hide tent"]
    b211["Canvas tent"]
    b217["Waterskin"]
    b218["Waterskin with water"]
    b219["Waterskin with sea water"]
    b220["Wax candle"]
    b221["Ambergris incense"]
    b222["Ambergris perfume"]
    b224["Dye vat"]
    b225["Shrub hedge"]
    b226["Juniper hedge"]
    b227["Rosehip hedge"]
    b231["Little rug"]
    b232["Little rug"]
    b233["Wide rug"]
    b234["Wide rug"]
    b235["Large rug"]
    b236["Large rug"]
    b237["Runner rug"]
    b238["Runner rug"]
  end
  subgraph e3["3. Pottery and early metalworking"]
    b2["Copper ore"]
    b61["Composite bow"]
    b62["Fireplace"]
    b63["Forge"]
    b68["Bellows"]
    b72["Rope with a grappling hook"]
    b73["Greenhouse"]
    b85["Copper hoe"]
    b88["Ice auger"]
    b95["Kiln"]
    b97["Rowing boat"]
    b98["Drip barrel"]
    b101["Big fishing net"]
    b122["Clay pot"]
    b123["Crucible"]
    b126["Copper axe"]
    b135["Kalimba"]
    b139["Copper knife"]
    b147["Copper needle"]
    b155["Copper pickaxe"]
    b161["Rope arrow"]
    b162["Rope arrow"]
    b166["Copper scythe"]
    b175["Copper shield"]
    b180["Copper shovel"]
    b185["Copper sickle"]
    b201["Sundial"]
    b204["Copper sword"]
    b209["Tarred cloak"]
    b215["Copper watering can with water"]
    b239["Zip line post"]
    b240["Zip line trestle"]
    b241["Zip line gate"]
    b242["Zip line rope"]
  end
  subgraph e4["4. Bronze"]
    b124["Bronze ingot"]
    b127["Bronze axe"]
    b130["Bell"]
    b137["Bells"]
    b140["Bronze knife"]
    b143["Bronze mirror"]
    b144["Silver mirror"]
    b145["Glass mirror"]
    b148["Bronze needle"]
    b156["Bronze pickaxe"]
    b167["Bronze scythe"]
    b170["Bronze shears"]
    b176["Bronze shield"]
    b181["Bronze shovel"]
    b192["Bronze spear"]
    b205["Bronze sword"]
  end
  subgraph e5["5. Iron"]
    b42["Bloomery"]
    b64["Bloom"]
    b65["Iron ingot"]
    b67["Anvil"]
    b70["Copper gold pan"]
    b86["Iron hoe"]
    b105["Long rope"]
    b107["Dutch stove"]
    b108["Sky iron knife"]
    b128["Iron axe"]
    b141["Iron knife"]
    b149["Iron needle"]
    b157["Iron pickaxe"]
    b168["Iron scythe"]
    b171["Iron shears"]
    b177["Iron shield"]
    b182["Iron shovel"]
    b186["Iron sickle"]
    b188["Iron skates"]
    b190["Soapstone stove"]
    b193["Iron spear"]
    b206["Iron sword"]
    b216["Iron watering can with water"]
  end
  subgraph e6["6. Steel"]
    b66["Steel ingot"]
    b90["Ivory-handled axe"]
    b91["Ivory-handled pickaxe"]
    b92["Ivory-handled shovel"]
    b93["Ivory-handled knife"]
    b94["Ivory-handled sword"]
    b109["Obsidian knife"]
    b110["Obsidian sword"]
    b129["Steel axe"]
    b142["Steel knife"]
    b150["Steel needle"]
    b151["Compass"]
    b158["Steel pickaxe"]
    b169["Steel scythe"]
    b172["Steel shears"]
    b178["Steel shield"]
    b183["Steel shovel"]
    b207["Steel sword"]
  end
  b106 --> b1
  b153 --> b2
  b125 --> b5
  b3 --> b6
  b125 --> b7
  b3 --> b8
  b3 --> b9
  b3 --> b10
  b3 --> b11
  b3 --> b12
  b3 --> b13
  b3 --> b15
  b3 --> b16
  b3 --> b21
  b125 --> b23
  b3 --> b24
  b125 --> b25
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
  b125 --> b37
  b125 --> b38
  b1 --> b39
  b1 --> b40
  b1 --> b41
  b95 --> b42
  b125 --> b43
  b1 --> b44
  b146 --> b44
  b1 --> b45
  b146 --> b45
  b1 --> b46
  b146 --> b46
  b1 --> b47
  b146 --> b47
  b1 --> b48
  b146 --> b48
  b24 --> b49
  b138 --> b50
  b1 --> b51
  b146 --> b51
  b125 --> b52
  b49 --> b53
  b138 --> b53
  b49 --> b54
  b125 --> b55
  b53 --> b56
  b146 --> b56
  b146 --> b57
  b1 --> b58
  b53 --> b58
  b54 --> b58
  b58 --> b59
  b1 --> b60
  b43 --> b61
  b53 --> b61
  b122 --> b61
  b95 --> b62
  b95 --> b63
  b42 --> b64
  b156 --> b64
  b64 --> b65
  b65 --> b66
  b65 --> b67
  b53 --> b68
  b125 --> b68
  b125 --> b69
  b138 --> b69
  b2 --> b70
  b63 --> b70
  b125 --> b70
  b69 --> b71
  b2 --> b72
  b63 --> b72
  b125 --> b72
  b63 --> b73
  b125 --> b73
  b24 --> b74
  b146 --> b74
  b53 --> b75
  b146 --> b75
  b53 --> b76
  b146 --> b76
  b53 --> b77
  b146 --> b77
  b53 --> b78
  b146 --> b78
  b53 --> b79
  b146 --> b79
  b53 --> b80
  b146 --> b80
  b53 --> b81
  b146 --> b81
  b53 --> b82
  b146 --> b82
  b53 --> b83
  b146 --> b83
  b3 --> b84
  b2 --> b85
  b63 --> b85
  b125 --> b85
  b67 --> b86
  b3 --> b87
  b2 --> b88
  b63 --> b88
  b125 --> b88
  b3 --> b89
  b66 --> b90
  b157 --> b90
  b66 --> b91
  b157 --> b91
  b66 --> b92
  b157 --> b92
  b66 --> b93
  b157 --> b93
  b66 --> b94
  b157 --> b94
  b24 --> b95
  b125 --> b96
  b122 --> b97
  b122 --> b98
  b3 --> b99
  b1 --> b100
  b122 --> b101
  b1 --> b102
  b53 --> b103
  b146 --> b103
  b3 --> b104
  b65 --> b105
  b125 --> b106
  b65 --> b107
  b157 --> b108
  b91 --> b109
  b91 --> b110
  b1 --> b111
  b1 --> b112
  b1 --> b113
  b1 --> b114
  b1 --> b115
  b1 --> b116
  b1 --> b117
  b1 --> b118
  b1 --> b119
  b1 --> b120
  b125 --> b121
  b95 --> b122
  b121 --> b122
  b95 --> b123
  b121 --> b123
  b123 --> b124
  b155 --> b124
  b24 --> b125
  b2 --> b126
  b63 --> b126
  b125 --> b126
  b124 --> b127
  b67 --> b128
  b66 --> b129
  b67 --> b129
  b124 --> b130
  b138 --> b131
  b125 --> b132
  b125 --> b133
  b138 --> b134
  b2 --> b135
  b63 --> b135
  b125 --> b135
  b125 --> b136
  b124 --> b137
  b3 --> b138
  b2 --> b139
  b63 --> b139
  b125 --> b139
  b124 --> b140
  b67 --> b141
  b66 --> b142
  b67 --> b142
  b124 --> b143
  b156 --> b144
  b63 --> b145
  b125 --> b145
  b138 --> b146
  b2 --> b147
  b63 --> b147
  b125 --> b147
  b124 --> b148
  b67 --> b149
  b66 --> b150
  b67 --> b150
  b149 --> b151
  b125 --> b152
  b138 --> b152
  b153 --> b152
  b24 --> b153
  b3 --> b154
  b2 --> b155
  b63 --> b155
  b125 --> b155
  b124 --> b156
  b67 --> b157
  b66 --> b158
  b67 --> b158
  b125 --> b159
  b53 --> b160
  b24 --> b161
  b161 --> b162
  b1 --> b163
  b24 --> b164
  b3 --> b165
  b2 --> b166
  b63 --> b166
  b125 --> b166
  b124 --> b167
  b67 --> b168
  b66 --> b169
  b67 --> b169
  b124 --> b170
  b67 --> b171
  b66 --> b172
  b67 --> b172
  b3 --> b173
  b125 --> b174
  b2 --> b175
  b63 --> b175
  b125 --> b175
  b124 --> b176
  b67 --> b177
  b66 --> b178
  b67 --> b178
  b125 --> b179
  b2 --> b180
  b63 --> b180
  b125 --> b180
  b124 --> b181
  b67 --> b182
  b66 --> b183
  b67 --> b183
  b3 --> b184
  b2 --> b185
  b63 --> b185
  b125 --> b185
  b67 --> b186
  b3 --> b187
  b67 --> b188
  b3 --> b189
  b157 --> b190
  b3 --> b191
  b124 --> b192
  b67 --> b193
  b125 --> b194
  b24 --> b195
  b146 --> b195
  b24 --> b196
  b146 --> b196
  b24 --> b197
  b146 --> b197
  b24 --> b198
  b146 --> b198
  b24 --> b199
  b146 --> b199
  b24 --> b200
  b2 --> b201
  b63 --> b201
  b125 --> b201
  b154 --> b201
  b3 --> b202
  b24 --> b203
  b2 --> b204
  b63 --> b204
  b125 --> b204
  b124 --> b205
  b67 --> b206
  b66 --> b207
  b67 --> b207
  b125 --> b208
  b154 --> b208
  b1 --> b209
  b122 --> b209
  b146 --> b209
  b3 --> b210
  b1 --> b211
  b146 --> b211
  b125 --> b212
  b125 --> b213
  b125 --> b214
  b2 --> b215
  b63 --> b215
  b125 --> b215
  b67 --> b216
  b53 --> b217
  b146 --> b217
  b217 --> b218
  b217 --> b219
  b125 --> b220
  b125 --> b221
  b138 --> b222
  b125 --> b223
  b125 --> b224
  b218 --> b224
  b55 --> b225
  b179 --> b225
  b55 --> b226
  b179 --> b226
  b55 --> b227
  b179 --> b227
  b3 --> b228
  b125 --> b229
  b3 --> b230
  b1 --> b231
  b231 --> b232
  b1 --> b233
  b233 --> b234
  b1 --> b235
  b235 --> b236
  b1 --> b237
  b237 --> b238
  b125 --> b239
  b125 --> b240
  b125 --> b241
  b2 --> b242
  b63 --> b242
  b125 --> b242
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
  n131(["Bear carcass"])
  n131 --> n122
  n132["Bear hide"]
  n131 --> n132
  n131 --> n124
  n131 --> n127
  n131 --> n128
  n11 -.-> n122
  n133["Bird call"]
  n20 --> n133
  n7 --> n133
  n11 -.-> n133
  n134(["Goose carcass"])
  n134 --> n122
  n135["Goose down"]
  n134 --> n135
  n134 --> n98
  n134 --> n124
  n136["Goose with apples"]
  n134 --> n136
  n137(["Apple"])
  n137 --> n136
  n134 --> n135
  n137 --> n135
  n4 -.-> n136
  n138["Down jacket"]
  n135 --> n138
  n70 --> n138
  n7 --> n138
  n72 -.-> n138
  n112 -.-> n138
  n139(["Moose's body"])
  n139 --> n122
  n139 --> n125
  n139 --> n124
  n139 --> n127
  n11 -.-> n122
  n140["Salted meat"]
  n122 --> n140
  n141["Salt"]
  n141 --> n140
  n142["Salted fish"]
  n141 --> n142
  n74 --> n142
  n143[["Smokehouse"]]
  n61 --> n143
  n94 --> n143
  n14 --> n143
  n7 --> n143
  n72 -.-> n143
  n144["Smoked meat"]
  n122 --> n144
  n143 -.-> n144
  n145["Smoked fish"]
  n74 --> n145
  n143 -.-> n145
  n146(["Pig carcass"])
  n146 --> n122
  n147["Lard"]
  n146 --> n147
  n146 --> n127
  n146 --> n125
  n146 --> n124
  n11 -.-> n122
  n148["Salted lard"]
  n147 --> n148
  n141 --> n148
  n149["Smoked lard"]
  n147 --> n149
  n143 -.-> n149
  n150["Roast with truffle"]
  n122 --> n150
  n151(["Truffle"])
  n151 --> n150
  n152{{"Fat or butter"}}
  n152 --> n150
  n4 -.-> n150
  n35 -.-> n150
  n153["Bone glue"]
  n124 --> n153
  n20 --> n153
  n4 -.-> n153
  n35 -.-> n153
  n154["Leather"]
  n125 --> n154
  n127 --> n154
  n121 -.-> n154
  n155["Paper"]
  n8 --> n155
  n121 -.-> n155
  n156["Dried berries"]
  n157{{"Berries (any)"}}
  n157 --> n156
  n121 -.-> n156
  n158["Dried mushrooms"]
  n3 --> n158
  n121 -.-> n158
  n159["Pastila"]
  n137 --> n159
  n121 -.-> n159
  n137 --> n159
  n157 --> n159
  n121 -.-> n159
  n160["Nettle salve"]
  n161(["Nettle leaves"])
  n161 --> n160
  n127 --> n160
  n4 -.-> n160
  n35 -.-> n160
  n162["Dried pears"]
  n163(["Pear"])
  n163 --> n162
  n121 -.-> n162
  n164["Prunes"]
  n165(["Plums"])
  n165 --> n164
  n121 -.-> n164
  n166["Puffball powder"]
  n167(["Puffball"])
  n167 --> n166
  n121 -.-> n166
  n168(["Sundew leaves"])
  n168 --> n153
  n20 --> n153
  n4 -.-> n153
  n35 -.-> n153
  n169(["Driftwood"])
  n169 --> n14
  n72 -.-> n14
  n22 -.-> n14
  n170["Dried seaweed"]
  n171(["Seaweed"])
  n171 --> n170
  n121 -.-> n170
  n172[["Compost bin"]]
  n14 --> n172
  n20 --> n172
  n7 --> n172
  n72 -.-> n172
  n173["Compost"]
  n174(["Rot"])
  n174 --> n173
  n172 -.-> n173
  n171 --> n173
  n172 -.-> n173
  n8 --> n173
  n172 -.-> n173
  n175(["Manure"])
  n175 --> n173
  n8 --> n173
  n172 -.-> n173
  n176(["Weeds"])
  n176 --> n173
  n172 -.-> n173
  n176 --> n8
  n177["Bear cloak"]
  n132 --> n177
  n154 --> n177
  n7 --> n177
  n72 -.-> n177
  n112 -.-> n177
  n178[["Grass bedding"]]
  n8 --> n178
  n7 --> n178
  n179[["Fur sleeping bag"]]
  n125 --> n179
  n7 --> n179
  n112 -.-> n179
  n180["Game board"]
  n14 --> n180
  n20 --> n180
  n11 -.-> n180
  n181[["Game table"]]
  n14 --> n181
  n20 --> n181
  n72 -.-> n181
  n182["Pack of cards"]
  n155 --> n182
  n11 -.-> n182
  n183[["Card table"]]
  n14 --> n183
  n70 --> n183
  n20 --> n183
  n72 -.-> n183
  n184["Blank book"]
  n155 --> n184
  n154 --> n184
  n70 --> n184
  n72 -.-> n184
  n185[["Treasure chest"]]
  n14 --> n185
  n155 --> n185
  n186["Tallow candle"]
  n127 --> n186
  n8 --> n186
  n187["Baked pumpkin"]
  n188(["Pumpkin"])
  n188 --> n187
  n4 -.-> n187
  n189["Pumpkin lantern"]
  n188 --> n189
  n186 --> n189
  n11 -.-> n189
  n190[["Pumpkin scarecrow"]]
  n14 --> n190
  n8 --> n190
  n70 --> n190
  n188 --> n190
  n72 -.-> n190
  n191["Canvas backpack"]
  n70 --> n191
  n154 --> n191
  n7 --> n191
  n112 -.-> n191
  n192["Composite bow"]
  n96 --> n192
  n124 --> n192
  n153 --> n192
  n154 --> n192
  n72 -.-> n192
  n20 --> n97
  n124 --> n97
  n8 --> n97
  n72 -.-> n97
  n193["Carved hare"]
  n24 --> n193
  n11 -.-> n193
  n194["Carved duck"]
  n24 --> n194
  n11 -.-> n194
  n195["Carved horse"]
  n24 --> n195
  n11 -.-> n195
  n196["Carved figure"]
  n24 --> n196
  n11 -.-> n196
  n197["Carved fox"]
  n24 --> n197
  n11 -.-> n197
  n198["Carved deer"]
  n24 --> n198
  n11 -.-> n198
  n199["Carved bear"]
  n24 --> n199
  n11 -.-> n199
  n200[["Figurine shelf"]]
  n14 --> n200
  n72 -.-> n200
  n201[["Fireplace"]]
  n95 --> n201
  n61 --> n201
  n94 --> n201
  n72 -.-> n201
  n202["Floating lantern"]
  n70 --> n202
  n20 --> n202
  n186 --> n202
  n203[["Forge"]]
  n95 --> n203
  n61 --> n203
  n94 --> n203
  n72 -.-> n203
  n204["Copper ingot"]
  n205(["Copper ore"])
  n205 --> n204
  n29 --> n204
  n203 -.-> n204
  n206["Glass"]
  n67 --> n206
  n29 --> n206
  n203 -.-> n206
  n207["Bloom"]
  n208(["Iron ore"])
  n208 --> n207
  n29 --> n207
  n93 -.-> n207
  n209["Iron ingot"]
  n207 --> n209
  n29 --> n209
  n203 -.-> n209
  n210["Packs"]
  n154 --> n210
  n70 --> n210
  n7 --> n210
  n72 -.-> n210
  n112 -.-> n210
  n211["Cart"]
  n14 --> n211
  n209 --> n211
  n154 --> n211
  n7 --> n211
  n72 -.-> n211
  n22 -.-> n211
  n212["Saddle"]
  n154 --> n212
  n14 --> n212
  n209 --> n212
  n7 --> n212
  n72 -.-> n212
  n112 -.-> n212
  n213["Saddlebags"]
  n154 --> n213
  n70 --> n213
  n7 --> n213
  n72 -.-> n213
  n112 -.-> n213
  n214["Steel ingot"]
  n209 --> n214
  n29 --> n214
  n93 -.-> n214
  n215{{"crucible (any)"}}
  n215 -.-> n214
  n216["Tin ingot"]
  n217(["Tin ore"])
  n217 --> n216
  n29 --> n216
  n203 -.-> n216
  n218["Bottle for a message"]
  n219["Glass bottle"]
  n219 --> n218
  n20 --> n218
  n206 --> n219
  n203 -.-> n219
  n220[["Anvil"]]
  n209 --> n220
  n24 --> n220
  n72 -.-> n220
  n221["Gold ingot"]
  n222(["Gold ore"])
  n222 --> n221
  n29 --> n221
  n203 -.-> n221
  n223["Gold block"]
  n221 --> n223
  n220 -.-> n223
  n224["Platinum ingot"]
  n225(["Platinum ore"])
  n225 --> n224
  n29 --> n224
  n203 -.-> n224
  n226["Platinum block"]
  n224 --> n226
  n220 -.-> n226
  n227["Silver ingot"]
  n228(["Silver ore"])
  n228 --> n227
  n29 --> n227
  n203 -.-> n227
  n229["Silver block"]
  n227 --> n229
  n220 -.-> n229
  n230[["Bellows"]]
  n154 --> n230
  n14 --> n230
  n7 --> n230
  n72 -.-> n230
  n231["Turquoise beads"]
  n232(["Turquoise"])
  n232 --> n231
  n7 --> n231
  n11 -.-> n231
  n233["Amethyst pendant"]
  n234(["Amethyst"])
  n234 --> n233
  n227 --> n233
  n7 --> n233
  n220 -.-> n233
  n235["Topaz bracelet"]
  n236(["Topaz"])
  n236 --> n235
  n221 --> n235
  n220 -.-> n235
  n237["Emerald ring"]
  n238(["Emerald"])
  n238 --> n237
  n221 --> n237
  n220 -.-> n237
  n239["Ruby diadem"]
  n240(["Ruby"])
  n240 --> n239
  n221 --> n239
  n220 -.-> n239
  n241["Glass jar"]
  n206 --> n241
  n7 --> n241
  n72 -.-> n241
  n242["Mushroom lamp"]
  n241 --> n242
  n243(["Glowing mushroom"])
  n243 --> n242
  n244["Gold pan"]
  n24 --> n244
  n11 -.-> n244
  n14 --> n244
  n72 -.-> n244
  n245["Copper gold pan"]
  n204 --> n245
  n72 -.-> n245
  n246(["Grains of gold"])
  n246 --> n221
  n29 --> n221
  n203 -.-> n221
  n247["Rope with a grappling hook"]
  n204 --> n247
  n7 --> n247
  n72 -.-> n247
  n248[["Greenhouse"]]
  n206 --> n248
  n14 --> n248
  n7 --> n248
  n72 -.-> n248
  n249[["Hatch"]]
  n14 --> n249
  n72 -.-> n249
  n250[["Hatch 2×2"]]
  n14 --> n250
  n72 -.-> n250
  n251["Fur hat"]
  n125 --> n251
  n7 --> n251
  n72 -.-> n251
  n112 -.-> n251
  n252["Fur coat"]
  n125 --> n252
  n154 --> n252
  n7 --> n252
  n72 -.-> n252
  n112 -.-> n252
  n253["Leather trousers"]
  n154 --> n253
  n7 --> n253
  n72 -.-> n253
  n112 -.-> n253
  n254["Fur boots"]
  n125 --> n254
  n154 --> n254
  n7 --> n254
  n72 -.-> n254
  n112 -.-> n254
  n255["Leather hat"]
  n154 --> n255
  n7 --> n255
  n72 -.-> n255
  n112 -.-> n255
  n256["Leather vest"]
  n154 --> n256
  n7 --> n256
  n72 -.-> n256
  n112 -.-> n256
  n257["Leather apron"]
  n154 --> n257
  n7 --> n257
  n72 -.-> n257
  n112 -.-> n257
  n258["Sandals"]
  n154 --> n258
  n7 --> n258
  n72 -.-> n258
  n112 -.-> n258
  n259["Moccasins"]
  n154 --> n259
  n7 --> n259
  n72 -.-> n259
  n112 -.-> n259
  n260["High boots"]
  n154 --> n260
  n7 --> n260
  n72 -.-> n260
  n112 -.-> n260
  n261["Stone hoe"]
  n54 --> n261
  n20 --> n261
  n7 --> n261
  n262["Copper hoe"]
  n204 --> n262
  n14 --> n262
  n72 -.-> n262
  n263["Iron hoe"]
  n209 --> n263
  n14 --> n263
  n220 -.-> n263
  n264["Ice lantern"]
  n265(["Ice"])
  n265 --> n264
  n186 --> n264
  n11 -.-> n264
  n266[["Ice swan"]]
  n265 --> n266
  n11 -.-> n266
  n267[["Ice deer"]]
  n265 --> n267
  n11 -.-> n267
  n268[["Ice mammoth"]]
  n265 --> n268
  n11 -.-> n268
  n269["Berry ice"]
  n265 --> n269
  n157 --> n269
  n270["Ice pick"]
  n20 --> n270
  n61 --> n270
  n7 --> n270
  n271["Ice auger"]
  n204 --> n271
  n14 --> n271
  n72 -.-> n271
  n272["Winter rod"]
  n20 --> n272
  n7 --> n272
  n54 --> n272
  n273["Ivory-handled axe"]
  n214 --> n273
  n274(["Mammoth tusk"])
  n274 --> n273
  n220 -.-> n273
  n275["Ivory-handled pickaxe"]
  n214 --> n275
  n274 --> n275
  n220 -.-> n275
  n276["Ivory-handled shovel"]
  n214 --> n276
  n274 --> n276
  n220 -.-> n276
  n277["Ivory-handled knife"]
  n214 --> n277
  n274 --> n277
  n220 -.-> n277
  n278["Ivory-handled sword"]
  n214 --> n278
  n274 --> n278
  n220 -.-> n278
  n279["Ivory flute"]
  n274 --> n279
  n11 -.-> n279
  n280["Ivory seal"]
  n274 --> n280
  n11 -.-> n280
  n281["Ivory owl"]
  n274 --> n281
  n11 -.-> n281
  n282["Ivory mammoth"]
  n274 --> n282
  n11 -.-> n282
  n283[["Tusk arch"]]
  n274 --> n283
  n61 --> n283
  n72 -.-> n283
  n284["Shell beads"]
  n285(["Seashell"])
  n285 --> n284
  n7 --> n284
  n11 -.-> n284
  n286["Tooth necklace"]
  n128 --> n286
  n7 --> n286
  n11 -.-> n286
  n287["Bone amulet"]
  n124 --> n287
  n7 --> n287
  n11 -.-> n287
  n288["Braided bracelet"]
  n7 --> n288
  n289["Copper ring"]
  n204 --> n289
  n72 -.-> n289
  n290["Feather ornament"]
  n98 --> n290
  n7 --> n290
  n291[["Kiln"]]
  n61 --> n291
  n94 --> n291
  n72 -.-> n291
  n94 --> n95
  n291 -.-> n95
  n24 --> n29
  n291 -.-> n29
  n292["Tar"]
  n24 --> n292
  n24 --> n29
  n291 -.-> n292
  n35 -.-> n292
  n293["Raft"]
  n24 --> n293
  n7 --> n293
  n294["Rowing boat"]
  n14 --> n294
  n292 --> n294
  n72 -.-> n294
  n295[["Drip barrel"]]
  n14 --> n295
  n7 --> n295
  n292 --> n295
  n72 -.-> n295
  n296["Fire arrow"]
  n97 --> n296
  n70 --> n296
  n292 --> n296
  n72 -.-> n296
  n297["Small fishing net"]
  n7 --> n297
  n61 --> n297
  n298["Fishing net"]
  n7 --> n298
  n70 --> n298
  n61 --> n298
  n299["Big fishing net"]
  n7 --> n299
  n292 --> n299
  n61 --> n299
  n300["Kite"]
  n20 --> n300
  n70 --> n300
  n7 --> n300
  n72 -.-> n300
  n301["Lantern"]
  n206 --> n301
  n204 --> n301
  n292 --> n301
  n72 -.-> n301
  n302["Leather bag"]
  n154 --> n302
  n7 --> n302
  n112 -.-> n302
  n303["Leather sling"]
  n154 --> n303
  n7 --> n303
  n112 -.-> n303
  n304["Fish spear"]
  n20 --> n304
  n124 --> n304
  n7 --> n304
  n305["Long rope"]
  n209 --> n305
  n7 --> n305
  n72 -.-> n305
  n306[["Loom"]]
  n14 --> n306
  n20 --> n306
  n7 --> n306
  n72 -.-> n306
  n7 --> n70
  n306 -.-> n70
  n307[["Table"]]
  n14 --> n307
  n72 -.-> n307
  n308[["Stool"]]
  n14 --> n308
  n72 -.-> n308
  n309[["Bed"]]
  n14 --> n309
  n70 --> n309
  n72 -.-> n309
  n310[["Cupboard"]]
  n14 --> n310
  n72 -.-> n310
  n311[["Wide cupboard"]]
  n14 --> n311
  n72 -.-> n311
  n312[["Barrel"]]
  n14 --> n312
  n7 --> n312
  n72 -.-> n312
  n313[["Rug"]]
  n70 --> n313
  n306 -.-> n313
  n314[["Pillow"]]
  n70 --> n314
  n98 --> n314
  n112 -.-> n314
  n315[["Chair"]]
  n14 --> n315
  n72 -.-> n315
  n316[["Bench"]]
  n14 --> n316
  n72 -.-> n316
  n317[["Hide rug"]]
  n125 --> n317
  n72 -.-> n317
  n318[["Hide on the wall"]]
  n125 --> n318
  n20 --> n318
  n7 --> n318
  n72 -.-> n318
  n319[["Brine tub"]]
  n14 --> n319
  n7 --> n319
  n61 --> n319
  n72 -.-> n319
  n320[["Stone bench"]]
  n85 --> n320
  n72 -.-> n320
  n321[["Stone table"]]
  n85 --> n321
  n72 -.-> n321
  n322[["Stone bed"]]
  n85 --> n322
  n70 --> n322
  n72 -.-> n322
  n323[["Iron chair"]]
  n209 --> n323
  n70 --> n323
  n220 -.-> n323
  n324[["Iron bed"]]
  n209 --> n324
  n70 --> n324
  n220 -.-> n324
  n325[["Safe"]]
  n209 --> n325
  n220 -.-> n325
  n326[["Dutch stove"]]
  n95 --> n326
  n209 --> n326
  n94 --> n326
  n72 -.-> n326
  n327["Door wreath"]
  n20 --> n327
  n7 --> n327
  n328[["Bookcase"]]
  n14 --> n328
  n72 -.-> n328
  n329[["Wide bookcase"]]
  n14 --> n329
  n72 -.-> n329
  n330[["Wall shelf"]]
  n14 --> n330
  n7 --> n330
  n72 -.-> n330
  n331[["Feather bed"]]
  n31 --> n331
  n70 --> n331
  n112 -.-> n331
  n70 --> n314
  n31 --> n314
  n112 -.-> n314
  n332["Swimming vest"]
  n31 --> n332
  n70 --> n332
  n7 --> n332
  n112 -.-> n332
  n333["Sky iron knife"]
  n334(["Meteoric iron"])
  n334 --> n333
  n14 --> n333
  n220 -.-> n333
  n335["Pallasite lamp"]
  n334 --> n335
  n206 --> n335
  n186 --> n335
  n220 -.-> n335
  n336["Singing bowl"]
  n334 --> n336
  n70 --> n336
  n220 -.-> n336
  n337["Piece of the sky"]
  n334 --> n337
  n14 --> n337
  n220 -.-> n337
  n338[["Small mosaic tile"]]
  n85 --> n338
  n72 -.-> n338
  n84 -.-> n338
  n339[["Mosaic tile"]]
  n85 --> n339
  n72 -.-> n339
  n84 -.-> n339
  n340[["Large mosaic tile"]]
  n85 --> n340
  n72 -.-> n340
  n84 -.-> n340
  n341["White pebbles"]
  n88 --> n341
  n72 -.-> n341
  n84 -.-> n341
  n342["Grey pebbles"]
  n61 --> n342
  n72 -.-> n342
  n84 -.-> n342
  n343["Black pebbles"]
  n83 --> n343
  n72 -.-> n343
  n84 -.-> n343
  n344["Red pebbles"]
  n95 --> n344
  n72 -.-> n344
  n84 -.-> n344
  n345["Yellow pebbles"]
  n346(["Ochre"])
  n346 --> n345
  n72 -.-> n345
  n84 -.-> n345
  n347["Teal pebbles"]
  n232 --> n347
  n72 -.-> n347
  n84 -.-> n347
  n348["Green pebbles"]
  n349(["Soapstone"])
  n349 --> n348
  n72 -.-> n348
  n84 -.-> n348
  n350["Violet pebbles"]
  n234 --> n350
  n72 -.-> n350
  n84 -.-> n350
  n351["Blank note"]
  n155 --> n351
  n29 --> n351
  n352[["Note board"]]
  n14 --> n352
  n20 --> n352
  n72 -.-> n352
  n353[["Wall note board"]]
  n14 --> n353
  n72 -.-> n353
  n354["Obsidian knife"]
  n355[["Obsidian"]]
  n355 --> n354
  n20 --> n354
  n7 --> n354
  n72 -.-> n354
  n356["Obsidian sword"]
  n355 --> n356
  n14 --> n356
  n7 --> n356
  n72 -.-> n356
  n357[["Obsidian mirror"]]
  n355 --> n357
  n67 --> n357
  n72 -.-> n357
  n358[["Small canvas"]]
  n70 --> n358
  n14 --> n358
  n72 -.-> n358
  n359[["Wide canvas"]]
  n70 --> n359
  n14 --> n359
  n72 -.-> n359
  n360[["Tall canvas"]]
  n70 --> n360
  n14 --> n360
  n72 -.-> n360
  n361[["Large canvas"]]
  n70 --> n361
  n14 --> n361
  n72 -.-> n361
  n362[["Tiny canvas"]]
  n70 --> n362
  n14 --> n362
  n72 -.-> n362
  n363[["Strip canvas"]]
  n70 --> n363
  n14 --> n363
  n72 -.-> n363
  n364[["Narrow canvas"]]
  n70 --> n364
  n14 --> n364
  n72 -.-> n364
  n365[["Broad canvas"]]
  n70 --> n365
  n14 --> n365
  n72 -.-> n365
  n366[["Full-length canvas"]]
  n70 --> n366
  n14 --> n366
  n72 -.-> n366
  n367[["Huge canvas"]]
  n70 --> n367
  n14 --> n367
  n72 -.-> n367
  n368[["Potter's wheel"]]
  n14 --> n368
  n61 --> n368
  n20 --> n368
  n72 -.-> n368
  n369["Raw pot"]
  n94 --> n369
  n368 -.-> n369
  n370["Clay pot"]
  n369 --> n370
  n291 -.-> n370
  n371["Raw crucible"]
  n94 --> n371
  n67 --> n371
  n368 -.-> n371
  n372["Crucible"]
  n371 --> n372
  n291 -.-> n372
  n373["Bronze ingot"]
  n204 --> n373
  n216 --> n373
  n29 --> n373
  n203 -.-> n373
  n215 -.-> n373
  n374[["Fish bowl"]]
  n206 --> n374
  n14 --> n374
  n67 --> n374
  n72 -.-> n374
  n375[["Aquarium"]]
  n206 --> n375
  n14 --> n375
  n67 --> n375
  n72 -.-> n375
  n376[["Large aquarium"]]
  n206 --> n376
  n14 --> n376
  n373 --> n376
  n67 --> n376
  n72 -.-> n376
  n377["Stone axe"]
  n54 --> n377
  n20 --> n377
  n7 --> n377
  n72 -.-> n377
  n24 --> n14
  n72 -.-> n14
  n22 -.-> n14
  n378["Deck boards"]
  n14 --> n378
  n72 -.-> n378
  n22 -.-> n378
  n379["Copper axe"]
  n204 --> n379
  n14 --> n379
  n72 -.-> n379
  n380["Bronze axe"]
  n373 --> n380
  n14 --> n380
  n72 -.-> n380
  n381["Iron axe"]
  n209 --> n381
  n14 --> n381
  n220 -.-> n381
  n382["Steel axe"]
  n214 --> n382
  n14 --> n382
  n220 -.-> n382
  n383[["Bell"]]
  n373 --> n383
  n14 --> n383
  n7 --> n383
  n72 -.-> n383
  n384["Pipe"]
  n20 --> n384
  n11 -.-> n384
  n385["Drum"]
  n14 --> n385
  n125 --> n385
  n7 --> n385
  n72 -.-> n385
  n386["Gusli"]
  n14 --> n386
  n7 --> n386
  n72 -.-> n386
  n387["Flute"]
  n20 --> n387
  n7 --> n387
  n11 -.-> n387
  n388["Kalimba"]
  n14 --> n388
  n204 --> n388
  n72 -.-> n388
  n389["Lyre"]
  n14 --> n389
  n7 --> n389
  n72 -.-> n389
  n390["Bells"]
  n373 --> n390
  n14 --> n390
  n7 --> n390
  n72 -.-> n390
  n391["Flint knife"]
  n54 --> n391
  n20 --> n391
  n7 --> n391
  n392["Copper knife"]
  n204 --> n392
  n14 --> n392
  n72 -.-> n392
  n393["Bronze knife"]
  n373 --> n393
  n14 --> n393
  n72 -.-> n393
  n394["Iron knife"]
  n209 --> n394
  n14 --> n394
  n220 -.-> n394
  n395["Steel knife"]
  n214 --> n395
  n14 --> n395
  n220 -.-> n395
  n396["Red planks"]
  n397(["Mahogany log"])
  n397 --> n396
  n72 -.-> n396
  n22 -.-> n396
  n398[["Rocking chair"]]
  n396 --> n398
  n72 -.-> n398
  n399[["Canopy bed"]]
  n396 --> n399
  n70 --> n399
  n331 --> n399
  n72 -.-> n399
  n400[["Grandfather clock"]]
  n396 --> n400
  n206 --> n400
  n373 --> n400
  n72 -.-> n400
  n401["Canoe"]
  n396 --> n401
  n292 --> n401
  n72 -.-> n401
  n402["Herringbone parquet"]
  n14 --> n402
  n396 --> n402
  n72 -.-> n402
  n22 -.-> n402
  n403["Stepped parquet"]
  n14 --> n403
  n396 --> n403
  n72 -.-> n403
  n22 -.-> n403
  n404["Slanting parquet"]
  n14 --> n404
  n396 --> n404
  n72 -.-> n404
  n22 -.-> n404
  n405[["Bronze mirror"]]
  n373 --> n405
  n72 -.-> n405
  n406[["Silver mirror"]]
  n227 --> n406
  n72 -.-> n406
  n407[["Glass mirror"]]
  n206 --> n407
  n14 --> n407
  n72 -.-> n407
  n408["Music box"]
  n14 --> n408
  n373 --> n408
  n72 -.-> n408
  n409["Bone needle"]
  n124 --> n409
  n11 -.-> n409
  n410["Copper needle"]
  n204 --> n410
  n72 -.-> n410
  n411["Bronze needle"]
  n373 --> n411
  n72 -.-> n411
  n412["Iron needle"]
  n209 --> n412
  n220 -.-> n412
  n413["Steel needle"]
  n214 --> n413
  n220 -.-> n413
  n414["Compass"]
  n412 --> n414
  n204 --> n414
  n206 --> n414
  n220 -.-> n414
  n415["Water compass"]
  n416(["Lodestone"])
  n416 --> n415
  n24 --> n415
  n11 -.-> n415
  n409 --> n415
  n24 --> n415
  n11 -.-> n415
  n417["Raw oil lamp"]
  n94 --> n417
  n368 -.-> n417
  n418["Empty oil lamp"]
  n417 --> n418
  n291 -.-> n418
  n419["Stone pickaxe"]
  n54 --> n419
  n20 --> n419
  n7 --> n419
  n72 -.-> n419
  n420["Wooden pickaxe"]
  n20 --> n420
  n7 --> n420
  n421["Copper pickaxe"]
  n204 --> n421
  n14 --> n421
  n72 -.-> n421
  n422["Bronze pickaxe"]
  n373 --> n422
  n14 --> n422
  n72 -.-> n422
  n423["Iron pickaxe"]
  n209 --> n423
  n14 --> n423
  n220 -.-> n423
  n424["Steel pickaxe"]
  n214 --> n424
  n14 --> n424
  n220 -.-> n424
  n425["Amber pendant"]
  n426[["Amber"]]
  n426 --> n425
  n7 --> n425
  n11 -.-> n425
  n427["Gold ring"]
  n221 --> n427
  n220 -.-> n427
  n428["Silver ring"]
  n227 --> n428
  n220 -.-> n428
  n429["Rock crystal pendant"]
  n430(["Rock crystal"])
  n430 --> n429
  n227 --> n429
  n7 --> n429
  n220 -.-> n429
  n431["Gold circlet"]
  n221 --> n431
  n430 --> n431
  n220 -.-> n431
  n432["Gold goblet"]
  n221 --> n432
  n220 -.-> n432
  n433["Silver goblet"]
  n227 --> n433
  n220 -.-> n433
  n434["Wicker quiver"]
  n8 --> n434
  n7 --> n434
  n435["Hide quiver"]
  n125 --> n435
  n7 --> n435
  n112 -.-> n435
  n436["Leather quiver"]
  n154 --> n436
  n7 --> n436
  n373 --> n436
  n72 -.-> n436
  n112 -.-> n436
  n437[["Rain barrel"]]
  n14 --> n437
  n7 --> n437
  n72 -.-> n437
  n438[["Rain catcher"]]
  n20 --> n438
  n154 --> n438
  n7 --> n438
  n72 -.-> n438
  n439["Rope arrow"]
  n97 --> n439
  n54 --> n439
  n7 --> n439
  n72 -.-> n439
  n440[["Sap cup"]]
  n24 --> n440
  n11 -.-> n440
  n441(["Coconut"])
  n441 --> n440
  n11 -.-> n440
  n442["Rubber"]
  n443(["Rubber tree sap"])
  n443 --> n442
  n4 -.-> n442
  n444["Rubber boots"]
  n442 --> n444
  n70 --> n444
  n72 -.-> n444
  n445[["Ball"]]
  n442 --> n445
  n72 -.-> n445
  n446[["Scarecrow"]]
  n14 --> n446
  n8 --> n446
  n70 --> n446
  n72 -.-> n446
  n447["Stone scythe"]
  n54 --> n447
  n20 --> n447
  n7 --> n447
  n72 -.-> n447
  n448["Wooden scythe"]
  n20 --> n448
  n7 --> n448
  n449["Copper scythe"]
  n204 --> n449
  n14 --> n449
  n72 -.-> n449
  n450["Bronze scythe"]
  n373 --> n450
  n14 --> n450
  n72 -.-> n450
  n451["Iron scythe"]
  n209 --> n451
  n14 --> n451
  n220 -.-> n451
  n452["Steel scythe"]
  n214 --> n452
  n14 --> n452
  n220 -.-> n452
  n453["Bronze shears"]
  n373 --> n453
  n72 -.-> n453
  n454["Iron shears"]
  n209 --> n454
  n220 -.-> n454
  n455["Steel shears"]
  n214 --> n455
  n220 -.-> n455
  n456["Wicker shield"]
  n20 --> n456
  n7 --> n456
  n457["Wooden shield"]
  n14 --> n457
  n7 --> n457
  n72 -.-> n457
  n458["Copper shield"]
  n204 --> n458
  n14 --> n458
  n72 -.-> n458
  n459["Bronze shield"]
  n373 --> n459
  n14 --> n459
  n72 -.-> n459
  n460["Iron shield"]
  n209 --> n460
  n14 --> n460
  n220 -.-> n460
  n461["Steel shield"]
  n214 --> n461
  n14 --> n461
  n220 -.-> n461
  n462["Wooden shovel"]
  n14 --> n462
  n20 --> n462
  n72 -.-> n462
  n463["Copper shovel"]
  n204 --> n463
  n14 --> n463
  n72 -.-> n463
  n464["Bronze shovel"]
  n373 --> n464
  n14 --> n464
  n72 -.-> n464
  n465["Iron shovel"]
  n209 --> n465
  n14 --> n465
  n220 -.-> n465
  n466["Steel shovel"]
  n214 --> n466
  n14 --> n466
  n220 -.-> n466
  n467["Stone sickle"]
  n54 --> n467
  n20 --> n467
  n7 --> n467
  n468["Copper sickle"]
  n204 --> n468
  n20 --> n468
  n72 -.-> n468
  n469["Iron sickle"]
  n209 --> n469
  n20 --> n469
  n220 -.-> n469
  n470[["Sign"]]
  n14 --> n470
  n20 --> n470
  n471[["Signpost"]]
  n14 --> n471
  n20 --> n471
  n472[["Wall board"]]
  n14 --> n472
  n72 -.-> n472
  n473["Bone skates"]
  n124 --> n473
  n125 --> n473
  n7 --> n473
  n474["Iron skates"]
  n209 --> n474
  n125 --> n474
  n220 -.-> n474
  n475["Sky lantern"]
  n155 --> n475
  n20 --> n475
  n186 --> n475
  n476["Round sky lantern"]
  n155 --> n476
  n20 --> n476
  n186 --> n476
  n477["Box sky lantern"]
  n155 --> n477
  n20 --> n477
  n186 --> n477
  n478["Snowshoes"]
  n20 --> n478
  n125 --> n478
  n7 --> n478
  n479["Soapstone lamp"]
  n349 --> n479
  n127 --> n479
  n11 -.-> n479
  n480[["Soapstone stove"]]
  n349 --> n480
  n72 -.-> n480
  n481["Flint spear"]
  n20 --> n481
  n54 --> n481
  n7 --> n481
  n482["Bronze spear"]
  n373 --> n482
  n14 --> n482
  n72 -.-> n482
  n483["Iron spear"]
  n209 --> n483
  n14 --> n483
  n220 -.-> n483
  n484[["Spinning wheel"]]
  n14 --> n484
  n20 --> n484
  n7 --> n484
  n72 -.-> n484
  n485["Wool yarn"]
  n486{{"Wool (any)"}}
  n486 --> n485
  n486 --> n485
  n484 -.-> n485
  n485 --> n70
  n306 -.-> n70
  n487["Poncho"]
  n485 --> n487
  n72 -.-> n487
  n112 -.-> n487
  n488["Wool sweater"]
  n485 --> n488
  n72 -.-> n488
  n112 -.-> n488
  n489["Knitted hat"]
  n485 --> n489
  n72 -.-> n489
  n112 -.-> n489
  n490["Wool scarf"]
  n485 --> n490
  n72 -.-> n490
  n112 -.-> n490
  n491["Down shawl"]
  n492(["Goat down"])
  n492 --> n491
  n72 -.-> n491
  n112 -.-> n491
  n493["Felt boots"]
  n494(["Sheep's wool"])
  n494 --> n493
  n72 -.-> n493
  n495["Linen thread"]
  n496(["Flax stems"])
  n496 --> n495
  n496 --> n495
  n484 -.-> n495
  n495 --> n70
  n306 -.-> n70
  n497(["Spider's silk"])
  n497 --> n495
  n498[["Stone statue"]]
  n85 --> n498
  n72 -.-> n498
  n84 -.-> n498
  n499["Sulphur torch"]
  n20 --> n499
  n70 --> n499
  n500(["Sulphur"])
  n500 --> n499
  n501["Sulphur lantern"]
  n206 --> n501
  n204 --> n501
  n500 --> n501
  n72 -.-> n501
  n502[["Sundial"]]
  n85 --> n502
  n204 --> n502
  n72 -.-> n502
  n503["Wooden sword"]
  n20 --> n503
  n7 --> n503
  n504["Stone sword"]
  n54 --> n504
  n20 --> n504
  n7 --> n504
  n72 -.-> n504
  n505["Copper sword"]
  n204 --> n505
  n14 --> n505
  n72 -.-> n505
  n506["Bronze sword"]
  n373 --> n506
  n14 --> n506
  n72 -.-> n506
  n507["Iron sword"]
  n209 --> n507
  n14 --> n507
  n220 -.-> n507
  n508["Steel sword"]
  n214 --> n508
  n14 --> n508
  n220 -.-> n508
  n509["Jug"]
  n369 --> n509
  n291 -.-> n509
  n510["Mugs"]
  n369 --> n510
  n291 -.-> n510
  n511["Candlestick"]
  n209 --> n511
  n186 --> n511
  n220 -.-> n511
  n512["Bouquet"]
  n513(["Wild flowers"])
  n513 --> n512
  n8 --> n512
  n514["Wreath of wild flowers"]
  n513 --> n514
  n8 --> n514
  n515["Vase of flowers"]
  n370 --> n515
  n512 --> n515
  n516["Flour"]
  n517(["Seed"])
  n517 --> n516
  n518["Flatbread"]
  n516 --> n518
  n291 -.-> n518
  n519["Bread in a bowl"]
  n14 --> n519
  n518 --> n519
  n72 -.-> n519
  n520["Salted roe"]
  n75 --> n520
  n141 --> n520
  n521["Flatbread with roe"]
  n518 --> n521
  n520 --> n521
  n75 --> n55
  n522["Primrose tea"]
  n523(["Evening primrose flowers"])
  n523 --> n522
  n4 -.-> n522
  n35 -.-> n522
  n524["Flower wreath"]
  n523 --> n524
  n8 --> n524
  n525[["Framed flower"]]
  n523 --> n525
  n14 --> n525
  n72 -.-> n525
  n370 --> n515
  n523 --> n515
  n526["Hanging basket of wild flowers"]
  n20 --> n526
  n16 --> n526
  n7 --> n526
  n513 --> n526
  n527["Hanging basket of yellow flowers"]
  n20 --> n527
  n16 --> n527
  n7 --> n527
  n528(["Yellow flower seeds"])
  n528 --> n527
  n529["Hanging basket of white flowers"]
  n20 --> n529
  n16 --> n529
  n7 --> n529
  n530(["White flower seeds"])
  n530 --> n529
  n531["Hanging basket of red flowers"]
  n20 --> n531
  n16 --> n531
  n7 --> n531
  n532(["Red flower seeds"])
  n532 --> n531
  n533["Hanging basket of pink flowers"]
  n20 --> n533
  n16 --> n533
  n7 --> n533
  n534(["Pink flower seeds"])
  n534 --> n533
  n535["Hanging basket of orange flowers"]
  n20 --> n535
  n16 --> n535
  n7 --> n535
  n536(["Orange flower seeds"])
  n536 --> n535
  n537["Hanging basket of violet flowers"]
  n20 --> n537
  n16 --> n537
  n7 --> n537
  n538(["Violet flower seeds"])
  n538 --> n537
  n539["Hanging basket of blue flowers"]
  n20 --> n539
  n16 --> n539
  n7 --> n539
  n540(["Blue flower seeds"])
  n540 --> n539
  n541["Poppy-seed roll"]
  n516 --> n541
  n542(["Poppy seeds"])
  n542 --> n541
  n291 -.-> n541
  n543[["Hand quern"]]
  n85 --> n543
  n14 --> n543
  n20 --> n543
  n72 -.-> n543
  n517 --> n516
  n543 -.-> n516
  n33 --> n516
  n543 -.-> n516
  n544["Roasted seeds"]
  n545(["Sunflower seeds"])
  n545 --> n544
  n4 -.-> n544
  n546["Sunflower oil"]
  n545 --> n546
  n543 -.-> n546
  n547["Tar torch"]
  n20 --> n547
  n70 --> n547
  n292 --> n547
  n548["Tarred cloak"]
  n70 --> n548
  n292 --> n548
  n7 --> n548
  n72 -.-> n548
  n112 -.-> n548
  n549[["Hide tent"]]
  n125 --> n549
  n7 --> n549
  n20 --> n549
  n550[["Canvas tent"]]
  n70 --> n550
  n7 --> n550
  n20 --> n550
  n112 -.-> n550
  n551[["Straw target"]]
  n8 --> n551
  n7 --> n551
  n14 --> n551
  n72 -.-> n551
  n552[["Straw dummy"]]
  n24 --> n552
  n8 --> n552
  n7 --> n552
  n72 -.-> n552
  n553["Watering can"]
  n14 --> n553
  n7 --> n553
  n72 -.-> n553
  n554["Copper watering can"]
  n204 --> n554
  n72 -.-> n554
  n555["Iron watering can"]
  n209 --> n555
  n220 -.-> n555
  n556["Waterskin"]
  n154 --> n556
  n7 --> n556
  n112 -.-> n556
  n557["Waterskin with water"]
  n558(["Waterskin with sea water"])
  n558 --> n557
  n4 -.-> n557
  n559[["Nest"]]
  n14 --> n559
  n8 --> n559
  n560[["Wicker coop"]]
  n20 --> n560
  n8 --> n560
  n561[["Plank coop"]]
  n14 --> n561
  n8 --> n561
  n7 --> n561
  n72 -.-> n561
  n562["Boiled egg"]
  n563(["Egg"])
  n563 --> n562
  n557 --> n562
  n563 --> n556
  n557 --> n556
  n4 -.-> n562
  n35 -.-> n562
  n564["Fried eggs"]
  n563 --> n564
  n152 --> n564
  n4 -.-> n564
  n35 -.-> n564
  n565["Mushroom omelette"]
  n563 --> n565
  n3 --> n565
  n4 -.-> n565
  n35 -.-> n565
  n566(["Ostrich's body"])
  n566 --> n122
  n566 --> n98
  n566 --> n125
  n566 --> n124
  n566 --> n127
  n11 -.-> n122
  n567(["Ostrich's egg"])
  n567 --> n564
  n152 --> n564
  n4 -.-> n564
  n35 -.-> n564
  n567 --> n565
  n3 --> n565
  n4 -.-> n565
  n35 -.-> n565
  n568["Baked shellfish"]
  n569(["Clam"])
  n569 --> n568
  n20 --> n568
  n4 -.-> n568
  n570(["Pearl mussel"])
  n570 --> n568
  n20 --> n568
  n571["Pearl"]
  n570 --> n571
  n20 --> n571
  n4 -.-> n568
  n572["Shellfish chowder"]
  n569 --> n572
  n30 --> n572
  n557 --> n572
  n569 --> n556
  n30 --> n556
  n557 --> n556
  n4 -.-> n572
  n35 -.-> n572
  n570 --> n572
  n30 --> n572
  n557 --> n572
  n570 --> n556
  n30 --> n556
  n557 --> n556
  n570 --> n571
  n30 --> n571
  n557 --> n571
  n4 -.-> n572
  n35 -.-> n572
  n570 --> n55
  n570 --> n571
  n11 -.-> n55
  n573["Pearl necklace"]
  n571 --> n573
  n7 --> n573
  n11 -.-> n573
  n574["Pearl ring"]
  n571 --> n574
  n227 --> n574
  n220 -.-> n574
  n575["Meat stew"]
  n122 --> n575
  n576(["Turnip"])
  n576 --> n575
  n30 --> n575
  n557 --> n575
  n122 --> n556
  n576 --> n556
  n30 --> n556
  n557 --> n556
  n4 -.-> n575
  n35 -.-> n575
  n122 --> n575
  n577(["Onion"])
  n577 --> n575
  n30 --> n575
  n557 --> n575
  n122 --> n556
  n577 --> n556
  n30 --> n556
  n557 --> n556
  n4 -.-> n575
  n35 -.-> n575
  n578["Fish soup"]
  n30 --> n578
  n557 --> n578
  n74 --> n578
  n30 --> n556
  n557 --> n556
  n74 --> n556
  n4 -.-> n578
  n35 -.-> n578
  n579[["Log hive"]]
  n24 --> n579
  n14 --> n579
  n7 --> n579
  n22 -.-> n579
  n580[["Frame hive"]]
  n14 --> n580
  n20 --> n580
  n7 --> n580
  n72 -.-> n580
  n581["Smoker"]
  n370 --> n581
  n8 --> n581
  n20 --> n581
  n582["Honey"]
  n583(["Honeycomb"])
  n583 --> n582
  n584["Beeswax"]
  n583 --> n584
  n585["Wax candle"]
  n584 --> n585
  n8 --> n585
  n586["Blueberry jam"]
  n587(["Blueberry"])
  n587 --> n586
  n582 --> n586
  n4 -.-> n586
  n35 -.-> n586
  n588["Raspberry jam"]
  n589(["Raspberry"])
  n589 --> n588
  n582 --> n588
  n4 -.-> n588
  n35 -.-> n588
  n590["Currant jam"]
  n591(["Currant"])
  n591 --> n590
  n582 --> n590
  n4 -.-> n590
  n35 -.-> n590
  n592["Cranberry jam"]
  n582 --> n592
  n593{{"Cranberries (any)"}}
  n593 --> n592
  n4 -.-> n592
  n35 -.-> n592
  n594["Rose hip jam"]
  n582 --> n594
  n595{{"Rose hips (any)"}}
  n595 --> n594
  n4 -.-> n594
  n35 -.-> n594
  n596["Rowan jam"]
  n582 --> n596
  n38 --> n596
  n4 -.-> n596
  n35 -.-> n596
  n597["Cherry jam"]
  n598(["Cherries"])
  n598 --> n597
  n582 --> n597
  n4 -.-> n597
  n35 -.-> n597
  n599["Apple jam"]
  n137 --> n599
  n582 --> n599
  n4 -.-> n599
  n35 -.-> n599
  n600["Pear jam"]
  n163 --> n600
  n582 --> n600
  n4 -.-> n600
  n35 -.-> n600
  n601["Plum jam"]
  n165 --> n601
  n582 --> n601
  n4 -.-> n601
  n35 -.-> n601
  n602["Mead wort"]
  n582 --> n602
  n557 --> n602
  n582 --> n556
  n557 --> n556
  n603["Honey gingerbread"]
  n516 --> n603
  n582 --> n603
  n291 -.-> n603
  n604["Ambergris incense"]
  n605(["Ambergris"])
  n605 --> n604
  n584 --> n604
  n606["Ambergris perfume"]
  n605 --> n606
  n127 --> n606
  n513 --> n606
  n607["Cocoa beans"]
  n608(["Cocoa pod"])
  n608 --> n607
  n609["Hot cocoa"]
  n607 --> n609
  n557 --> n609
  n607 --> n556
  n557 --> n556
  n4 -.-> n609
  n35 -.-> n609
  n610["Chocolate"]
  n607 --> n610
  n582 --> n610
  n4 -.-> n610
  n35 -.-> n610
  n611[["Churn"]]
  n14 --> n611
  n20 --> n611
  n7 --> n611
  n72 -.-> n611
  n612["Butter"]
  n613(["Milk"])
  n613 --> n612
  n611 -.-> n612
  n614(["Sour milk"])
  n614 --> n612
  n611 -.-> n612
  n615["Cottage cheese"]
  n614 --> n615
  n4 -.-> n615
  n35 -.-> n615
  n616[["Cheese press"]]
  n14 --> n616
  n61 --> n616
  n7 --> n616
  n72 -.-> n616
  n617["Young cheese"]
  n613 --> n617
  n141 --> n617
  n4 -.-> n617
  n35 -.-> n617
  n618["Milk porridge"]
  n517 --> n618
  n613 --> n618
  n4 -.-> n618
  n35 -.-> n618
  n619["Pancakes"]
  n516 --> n619
  n613 --> n619
  n563 --> n619
  n4 -.-> n619
  n35 -.-> n619
  n620["Syrniki"]
  n615 --> n620
  n516 --> n620
  n563 --> n620
  n4 -.-> n620
  n35 -.-> n620
  n621["Cheese flatbread"]
  n518 --> n621
  n622(["Cheese"])
  n622 --> n621
  n4 -.-> n621
  n623["Cocoa with milk"]
  n607 --> n623
  n613 --> n623
  n4 -.-> n623
  n35 -.-> n623
  n624["Black dye"]
  n29 --> n624
  n557 --> n624
  n29 --> n556
  n557 --> n556
  n4 -.-> n624
  n35 -.-> n624
  n625["Yellow dye"]
  n523 --> n625
  n557 --> n625
  n523 --> n556
  n557 --> n556
  n4 -.-> n625
  n35 -.-> n625
  n626["Pink dye"]
  n557 --> n626
  n593 --> n626
  n557 --> n556
  n593 --> n556
  n4 -.-> n626
  n35 -.-> n626
  n589 --> n626
  n557 --> n626
  n589 --> n556
  n557 --> n556
  n4 -.-> n626
  n35 -.-> n626
  n627["Violet dye"]
  n587 --> n627
  n557 --> n627
  n587 --> n556
  n557 --> n556
  n4 -.-> n627
  n35 -.-> n627
  n628["Brown dye"]
  n34 --> n628
  n557 --> n628
  n34 --> n556
  n557 --> n556
  n4 -.-> n628
  n35 -.-> n628
  n629["White dye"]
  n88 --> n629
  n557 --> n629
  n88 --> n556
  n557 --> n556
  n4 -.-> n629
  n35 -.-> n629
  n630["Grey dye"]
  n631(["Ash"])
  n631 --> n630
  n557 --> n630
  n631 --> n556
  n557 --> n556
  n4 -.-> n630
  n35 -.-> n630
  n632["Green dye"]
  n161 --> n632
  n557 --> n632
  n161 --> n556
  n557 --> n556
  n4 -.-> n632
  n35 -.-> n632
  n633["Ochre dye"]
  n346 --> n633
  n557 --> n633
  n346 --> n556
  n557 --> n556
  n4 -.-> n633
  n35 -.-> n633
  n634["Red dye"]
  n635(["Madder root"])
  n635 --> n634
  n557 --> n634
  n635 --> n556
  n557 --> n556
  n4 -.-> n634
  n35 -.-> n634
  n636["Blue dye"]
  n637(["Woad leaves"])
  n637 --> n636
  n557 --> n636
  n637 --> n556
  n557 --> n556
  n4 -.-> n636
  n35 -.-> n636
  n638["Purple dye"]
  n639(["Murex snail"])
  n639 --> n638
  n557 --> n638
  n639 --> n556
  n557 --> n556
  n4 -.-> n638
  n35 -.-> n638
  n640[["Dye vat"]]
  n14 --> n640
  n7 --> n640
  n557 --> n640
  n14 --> n556
  n7 --> n556
  n557 --> n556
  n72 -.-> n640
  n641["Roof tiles"]
  n94 --> n641
  n291 -.-> n641
  n642["Green roof tiles"]
  n641 --> n642
  n632 --> n642
  n291 -.-> n642
  n643["Slate"]
  n61 --> n643
  n72 -.-> n643
  n84 -.-> n643
  n643 --> n343
  n72 -.-> n343
  n84 -.-> n343
  n644[["Fermenting barrel"]]
  n14 --> n644
  n20 --> n644
  n7 --> n644
  n72 -.-> n644
  n645["Kvass wort"]
  n518 --> n645
  n557 --> n645
  n518 --> n556
  n557 --> n556
  n646["Turnip in brine"]
  n576 --> n646
  n141 --> n646
  n647["Carrot in brine"]
  n30 --> n647
  n141 --> n647
  n648["Cabbage in brine"]
  n649(["Cabbage"])
  n649 --> n648
  n141 --> n648
  n650["Beet in brine"]
  n651(["Beet"])
  n651 --> n650
  n141 --> n650
  n652["Apple juice"]
  n137 --> n652
  n653["Beer wort"]
  n517 --> n653
  n557 --> n653
  n517 --> n556
  n557 --> n556
  n4 -.-> n653
  n35 -.-> n653
  n654["Pickled mushrooms"]
  n655(["Vinegar"])
  n655 --> n654
  n3 --> n654
  n656[["Grape trellis"]]
  n14 --> n656
  n20 --> n656
  n7 --> n656
  n72 -.-> n656
  n657[["Grape lattice"]]
  n20 --> n657
  n14 --> n657
  n7 --> n657
  n72 -.-> n657
  n658[["Grape arbour"]]
  n14 --> n658
  n20 --> n658
  n7 --> n658
  n72 -.-> n658
  n659["Raisins"]
  n660{{"Grapes (any)"}}
  n660 --> n659
  n121 -.-> n659
  n661["Grape juice"]
  n662{{"Dark or pink grapes"}}
  n662 --> n661
  n663["White grape juice"]
  n664(["White grapes"])
  n664 --> n663
  n665["Dried thyme"]
  n666(["Thyme sprigs"])
  n666 --> n665
  n121 -.-> n665
  n667["Dried mint"]
  n668(["Mint sprigs"])
  n668 --> n667
  n121 -.-> n667
  n669["Thyme tea"]
  n665 --> n669
  n557 --> n669
  n665 --> n556
  n557 --> n556
  n4 -.-> n669
  n35 -.-> n669
  n670["Mint tea"]
  n667 --> n670
  n557 --> n670
  n667 --> n556
  n557 --> n556
  n4 -.-> n670
  n35 -.-> n670
  n671["Dried fireweed"]
  n672(["Fireweed leaves"])
  n672 --> n671
  n121 -.-> n671
  n673["Fireweed tea"]
  n671 --> n673
  n557 --> n673
  n671 --> n556
  n557 --> n556
  n4 -.-> n673
  n35 -.-> n673
  n674["Herbal blend"]
  n665 --> n674
  n667 --> n674
  n671 --> n674
  n557 --> n674
  n665 --> n556
  n667 --> n556
  n671 --> n556
  n557 --> n556
  n4 -.-> n674
  n35 -.-> n674
  n675["Healing balm"]
  n160 --> n675
  n665 --> n675
  n16 --> n675
  n4 -.-> n675
  n35 -.-> n675
  n122 --> n140
  n655 --> n140
  n655 --> n142
  n74 --> n142
  n676["Golden root tea"]
  n677(["Golden root"])
  n677 --> n676
  n557 --> n676
  n677 --> n556
  n557 --> n556
  n4 -.-> n676
  n35 -.-> n676
  n678["Cloudberry jam"]
  n679(["Cloudberry"])
  n679 --> n678
  n582 --> n678
  n4 -.-> n678
  n35 -.-> n678
  n680["Blue-green dye"]
  n681(["Copperwort"])
  n681 --> n680
  n557 --> n680
  n681 --> n556
  n557 --> n556
  n4 -.-> n680
  n35 -.-> n680
  n682["Rust dye"]
  n683(["Rustwort"])
  n683 --> n682
  n557 --> n682
  n683 --> n556
  n557 --> n556
  n4 -.-> n682
  n35 -.-> n682
  n684["Slate dye"]
  n685(["Tinwort"])
  n685 --> n684
  n557 --> n684
  n685 --> n556
  n557 --> n556
  n4 -.-> n684
  n35 -.-> n684
  n686["Silver dye"]
  n687(["Silverweed"])
  n687 --> n686
  n557 --> n686
  n687 --> n556
  n557 --> n556
  n4 -.-> n686
  n35 -.-> n686
  n688["Gold dye"]
  n689(["Goldbloom"])
  n689 --> n688
  n557 --> n688
  n689 --> n556
  n557 --> n556
  n4 -.-> n688
  n35 -.-> n688
  n690["Apple pie"]
  n516 --> n690
  n137 --> n690
  n582 --> n690
  n152 --> n690
  n291 -.-> n690
  n691["Berry pie"]
  n516 --> n691
  n582 --> n691
  n152 --> n691
  n157 --> n691
  n291 -.-> n691
  n692["Fish pie"]
  n516 --> n692
  n152 --> n692
  n74 --> n692
  n291 -.-> n692
  n693["Mushroom pie"]
  n516 --> n693
  n152 --> n693
  n3 --> n693
  n291 -.-> n693
  n694["Rosehip tea"]
  n557 --> n694
  n595 --> n694
  n557 --> n556
  n595 --> n556
  n4 -.-> n694
  n35 -.-> n694
  n695[["Shrub hedge"]]
  n696(["Bush"])
  n696 --> n695
  n173 --> n695
  n697[["Juniper hedge"]]
  n698(["Juniper bush"])
  n698 --> n697
  n173 --> n697
  n699[["Rosehip hedge"]]
  n700(["Rose hip bush"])
  n700 --> n699
  n173 --> n699
  n701["Vegetable stew"]
  n576 --> n701
  n30 --> n701
  n702(["Peas"])
  n702 --> n701
  n557 --> n701
  n576 --> n556
  n30 --> n556
  n702 --> n556
  n557 --> n556
  n4 -.-> n701
  n35 -.-> n701
  n703["Mushroom stew"]
  n576 --> n703
  n557 --> n703
  n3 --> n703
  n576 --> n556
  n557 --> n556
  n3 --> n556
  n4 -.-> n703
  n35 -.-> n703
  n704["Shchi"]
  n649 --> n704
  n6 --> n704
  n577 --> n704
  n557 --> n704
  n649 --> n556
  n6 --> n556
  n577 --> n556
  n557 --> n556
  n4 -.-> n704
  n35 -.-> n704
  n705["Borscht"]
  n651 --> n705
  n649 --> n705
  n6 --> n705
  n577 --> n705
  n557 --> n705
  n651 --> n556
  n649 --> n556
  n6 --> n556
  n577 --> n556
  n557 --> n556
  n4 -.-> n705
  n35 -.-> n705
  n706[["Wooden tub for a tree"]]
  n14 --> n706
  n209 --> n706
  n173 --> n706
  n72 -.-> n706
  n707[["Clay tub for a tree"]]
  n94 --> n707
  n173 --> n707
  n291 -.-> n707
  n708[["Plank box for a tree"]]
  n14 --> n708
  n292 --> n708
  n173 --> n708
  n72 -.-> n708
  n709["Lemonade"]
  n710(["Lemon"])
  n710 --> n709
  n582 --> n709
  n557 --> n709
  n710 --> n556
  n582 --> n556
  n557 --> n556
  n558 --> n557
  n558 --> n141
  n4 -.-> n557
  n35 -.-> n557
  n711[["Crayfish trap"]]
  n20 --> n711
  n7 --> n711
  n712["Boiled crayfish"]
  n713(["Crayfish"])
  n713 --> n712
  n557 --> n712
  n713 --> n556
  n557 --> n556
  n4 -.-> n712
  n35 -.-> n712
  n714["Crayfish soup"]
  n713 --> n714
  n30 --> n714
  n557 --> n714
  n713 --> n556
  n30 --> n556
  n557 --> n556
  n4 -.-> n714
  n35 -.-> n714
  n19 --> n557
  n556 --> n557
  n4 -.-> n557
  n35 -.-> n557
  n715[["Well"]]
  n61 --> n715
  n24 --> n715
  n14 --> n715
  n7 --> n715
  n72 -.-> n715
  n716["Bucket"]
  n14 --> n716
  n7 --> n716
  n72 -.-> n716
  n717[["Wind chime"]]
  n204 --> n717
  n14 --> n717
  n7 --> n717
  n72 -.-> n717
  n285 --> n717
  n169 --> n717
  n7 --> n717
  n718[["Window"]]
  n14 --> n718
  n206 --> n718
  n72 -.-> n718
  n719[["Window 1×2"]]
  n14 --> n719
  n206 --> n719
  n72 -.-> n719
  n720[["Window 2×1"]]
  n14 --> n720
  n206 --> n720
  n72 -.-> n720
  n721[["Window 2×2"]]
  n14 --> n721
  n206 --> n721
  n72 -.-> n721
  n722[["Window 3×2"]]
  n14 --> n722
  n206 --> n722
  n72 -.-> n722
  n723[["Little rug"]]
  n70 --> n723
  n306 -.-> n723
  n724[["Wide rug"]]
  n70 --> n724
  n306 -.-> n724
  n725[["Large rug"]]
  n70 --> n725
  n306 -.-> n725
  n726[["Runner rug"]]
  n70 --> n726
  n306 -.-> n726
  n727[["Zip line post"]]
  n24 --> n727
  n61 --> n727
  n7 --> n727
  n72 -.-> n727
  n728[["Zip line trestle"]]
  n24 --> n728
  n7 --> n728
  n72 -.-> n728
  n729[["Zip line gate"]]
  n24 --> n729
  n14 --> n729
  n7 --> n729
  n72 -.-> n729
  n730["Zip line rope"]
  n204 --> n730
  n14 --> n730
  n7 --> n730
  n72 -.-> n730
```
