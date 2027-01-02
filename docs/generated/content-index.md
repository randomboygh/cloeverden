# Register of records

Written by `tools/content_report.gd` from the data of every mod as the game loads it; do not edit by hand.
After changing the data: `godot --headless --path . --script res://tools/content_report.gd`; CI checks that
the register is fresh. The rules of the system: [BUNDLE_SYSTEM.md](../specifications/BUNDLE_SYSTEM.md).

Category: for items the one the game works out (for a recipe, its item's), for the rest their role or kind.
Bundle: where the record is defined; «→» who replaced it (`replaces`), «patches» who changed it.
Era: for items and recipes the one the graph works out (the map of the eras is in [content-graph.md](content-graph.md)).
Links: how many records this one names and how many name it (the reference fields with a link type `rel`).
Check: what the loader's and the graph's checks say of the record: «ok», errors or warnings. The graph:
[content-graph.md](content-graph.md), what the checks found: [content-checks.md](content-checks.md).

## Mods and bundles

- `core` Core
- `animals` Animals: `animals/bat` Bats, `animals/bear` Bear, `animals/beaver` Beavers, `animals/boar` Boar, `animals/butterfly` Butterfly, `animals/camel` Camels, `animals/cat` Wild cat, `animals/cave_fish` Blind fish, `animals/cave_spider` Cave spiders, `animals/centipede` Centipedes, `animals/chicken` Hens, `animals/cow` Cows, `animals/crayfish` Cave crayfish, `animals/crocodile` Crocodiles, `animals/crow` Crow, `animals/deer` Deer, `animals/dens` Dens and burrows, `animals/dog` Dog, `animals/donkey` Donkeys, `animals/duck` Duck, `animals/eagle` Golden eagles, `animals/fennec` Fennecs, `animals/fish` Fish, `animals/flocks` Migrating birds, `animals/fox` Fox, `animals/frog` Frog, `animals/game` Game animals, `animals/gazelle` Gazelles, `animals/goat` Goats, `animals/grass_snake` Grass snakes, `animals/grouse` Black grouse, `animals/hedgehog` Hedgehog, `animals/heron` Herons, `animals/horse` Horses, `animals/house_cat` House cat, `animals/ibex` Ibexes, `animals/insects` Insects, `animals/lion` Lions, `animals/manure` Manure, `animals/marmot` Marmots, `animals/milk` Milk and cheese, `animals/mole` Moles, `animals/monitor` Monitor lizards, `animals/moose` Moose, `animals/ostrich` Ostriches, `animals/owl` Owl, `animals/perch` Perch, `animals/pig` Pigs, `animals/pika` Pikas, `animals/ptarmigan` Ptarmigans, `animals/rabbit` Hare, `animals/raven` Raven, `animals/roe` Red roe, `animals/salamander` Fire salamanders, `animals/salting` Salting, `animals/scorpion` Scorpions, `animals/sheep` Sheep, `animals/shellfish` Shellfish and pearls, `animals/smoking` Smoking, `animals/snow_leopard` Snow leopards, `animals/songbirds` Garden birds, `animals/sparrow` Sparrow, `animals/squirrel` Squirrel, `animals/stew` Meat stew and fish soup, `animals/trophies` Hunting trophies, `animals/turtle` Pond turtles, `animals/viper` Vipers, `animals/whale` Whales, `animals/wolf` Wolf, `animals/wool` Wool, `animals/yak` Yaks, `animals/yard` Yard, `animals/zebra` Zebras
- `biomes` Biomes: `biomes/alpine_meadow` Alpine meadow, `biomes/beach` Shore, `biomes/birch_grove` Birch grove, `biomes/cave` Cave, `biomes/crystal_cave` Crystal cave, `biomes/deep_cave` Deep cave, `biomes/desert` Desert, `biomes/flooded_cave` Flooded cave, `biomes/floodplain` Floodplain, `biomes/forest` Forest, `biomes/forest_steppe` Forest steppe, `biomes/glacier` Glacier, `biomes/ice_waste` Ice waste, `biomes/island` Far islands, `biomes/jungle` Jungle, `biomes/lava_cave` Lava cave, `biomes/mangrove` Mangroves, `biomes/maple_wood` Maple wood, `biomes/meadow` Meadow, `biomes/mushroom_cave` Mushroom cave, `biomes/oasis` Oasis, `biomes/peat_bog` Peat bog, `biomes/pine_wood` Pine forest, `biomes/plateau` Plateau, `biomes/red_rocks` Red rocks, `biomes/rock` Rocks, `biomes/rocky_desert` Rocky desert, `biomes/salt_flat` Salt flat, `biomes/savanna` Savanna, `biomes/sea` Sea, `biomes/steppe` Steppe, `biomes/stony_tundra` Stony tundra, `biomes/swamp` Swamp, `biomes/taiga` Taiga, `biomes/tropical_beach` Tropical shore, `biomes/tropical_sea` Tropical sea, `biomes/tundra` Tundra, `biomes/volcanic` Volcanic land
- `materials` Materials: `materials/bone_glue` Bone glue, `materials/brick` Brick, `materials/bronze` Bronze, `materials/charcoal` Charcoal, `materials/cloth` Cloth, `materials/copper` Copper, `materials/coral` Corals, `materials/cord` Cord, `materials/cut_basalt` Cut basalt, `materials/cut_stone` Cut stone, `materials/finds` Finds, `materials/glass` Glass, `materials/gold` Gold, `materials/iron` Iron, `materials/leather` Leather, `materials/log_wall` Log wall, `materials/paper` Paper, `materials/parquet` Parquet, `materials/planks` Planks, `materials/platinum` Platinum, `materials/roof_tiles` Roof tiles, `materials/silver` Silver, `materials/steel` Steel, `materials/tar` Tar, `materials/tin` Tin, `materials/wattle` Wattle
- `music` Music
- `plants` Plants: `plants/acacia` Acacia, `plants/apple` Apple tree, `plants/banana` Banana and cocoa, `plants/beekeeping` Beekeeping, `plants/beet` Beet, `plants/birch` Birch, `plants/bird_cherry` Bird cherry, `plants/blueberry` Blueberry, `plants/bouquets` Bouquets, `plants/cabbage` Cabbage, `plants/cactus` Cacti, `plants/carrot` Carrot, `plants/cattail` Cattail, `plants/ceiba` Jungle trees, `plants/cherry` Cherry, `plants/clover` Clover, `plants/cocoa` Cocoa and chocolate, `plants/compost` Compost, `plants/cranberry` Cranberry, `plants/currant` Currant, `plants/deadwood` Dead tree, `plants/dried_fruit` Dried berries and mushrooms, `plants/dyes` Dyes, `plants/ears` Ears, `plants/evening_primrose` Evening primrose, `plants/fan_palm` Fan palm, `plants/fermenting` Fermenting, `plants/fern` Fern, `plants/fir` Fir, `plants/flax` Flax, `plants/grapes` Grapes, `plants/grass` Herbs, `plants/hanging_basket` Hanging flower baskets, `plants/hedge` Living hedge, `plants/herbal_tea` Herbal tea, `plants/ivy` Ivy, `plants/juniper` Juniper, `plants/larch` Larch, `plants/linden` Linden, `plants/madder` Madder, `plants/mangrove` Mangrove, `plants/maple` Maple, `plants/marinade` Marinade, `plants/mimosa` Shy mimosa, `plants/monstera` Monstera, `plants/moss` Moss, `plants/mushrooms` Mushrooms, `plants/nettle` Nettle, `plants/northern` Northern fare, `plants/oak` Oak, `plants/onion` Onion, `plants/ore_dyes` Ore dyes, `plants/palm` Palm, `plants/pear` Pear tree, `plants/peas` Peas, `plants/pies` Pies, `plants/pine` Pine, `plants/plum` Plum tree, `plants/poplar` Poplar, `plants/poppy_baking` Poppy-seed baking, `plants/potato` Potato, `plants/puffball` Giant puffball, `plants/pumpkin` Pumpkin, `plants/quern` Hand quern, `plants/raspberry` Raspberry, `plants/red_maple` Red maple, `plants/reeds` Reed, `plants/roasted_acorns` Roasted acorns, `plants/rosehip` Rose hip, `plants/rowan` Rowan, `plants/shrub` Bush, `plants/snowman` Snowman, `plants/spruce` Spruce, `plants/stew` Stew, `plants/sundew` Sundew, `plants/sunflower` Sunflower, `plants/tub_tree` Fruit trees in tubs, `plants/turnip` Turnip, `plants/viburnum` Guelder rose, `plants/wasp_nest` Wasp nest, `plants/water_lily` Water lily, `plants/weeds` Weeds, `plants/willow` Willow, `plants/winter_decor` Winter decor, `plants/woad` Woad, `plants/wood` Timber
- `resources` Resources: `resources/bottle` Message bottle, `resources/caves` Cave rock, `resources/fiber` Fiber, `resources/flotsam` Flotsam, `resources/peat` Peat, `resources/salt` Salt, `resources/snow` Snow, `resources/soil` Soil, `resources/stone` Stone, `resources/volcanic` Volcanic rock, `resources/wood` Wood
- `sounds` Sounds: `sounds/nature` Nature, `sounds/player` Player, `sounds/ui` Interface
- `tools` Tools and crafting: `tools/anvil` Anvil, `tools/aquarium` Aquariums, `tools/axe` Axe, `tools/banner` Team banner, `tools/bear_cloak` Bear cloak, `tools/bedding` Bedding, `tools/bell` Bell, `tools/bellows` Bellows, `tools/big_chest` Big chest, `tools/big_snare` Big snare, `tools/bloomery` Bloomery, `tools/board_games` Board games, `tools/boats` Raft and boat, `tools/boiled_water` Boiled water, `tools/books` Books, `tools/boundary_post` Boundary post, `tools/bow` Bow, `tools/cache` Treasure of one's own, `tools/camps` Traveller's camps, `tools/candle` Tallow candle, `tools/canvas_backpack` Canvas backpack, `tools/carved_pole` Carved pole, `tools/carved_wood` Carved doors and shutters, `tools/cellar_bin` Cellar bin, `tools/chest` Chest, `tools/cloth_clothes` Cloth clothes, `tools/compass` Compass, `tools/composite_bow` Composite bow, `tools/crayfish_trap` Crayfish trap, `tools/door` Door, `tools/drip_barrel` Drip barrel, `tools/drying_rack` Drying rack, `tools/fence` Fence, `tools/fiber_clothes` Fiber clothes, `tools/figurines` Carved figurines, `tools/fire_arrow` Fire arrows, `tools/firefly_jar` Fireflies in a jar, `tools/fireplace` Fireplace, `tools/fish_trap` Fish trap, `tools/fishing_net` Fishing nets, `tools/fishing_rod` Fishing rod, `tools/floating_lantern` Floating lantern, `tools/forge` Forge, `tools/furniture` Furniture, `tools/gems` Gem jewellery, `tools/glow_lamp` Mushroom lamp, `tools/gold_pan` Gold panning, `tools/grapple` Rope with a grappling hook, `tools/greenhouse` Greenhouse, `tools/hatch` Hatch, `tools/hide_clothes` Hide clothes, `tools/hoe` Hoe, `tools/ice_carving` Ice carving, `tools/ice_fishing` Ice fishing, `tools/instruments` Musical instruments, `tools/ivory` Mammoth ivory, `tools/jewellery` Jewellery, `tools/kapok` Things of kapok, `tools/kiln` Kiln, `tools/kite` Kite, `tools/knife` Knife, `tools/ladder` Ladder, `tools/lantern` Lantern, `tools/leather_bag` Leather bag, `tools/leather_sling` Leather sling, `tools/leister` Fish spear, `tools/long_rope` Long rope, `tools/loom` Loom, `tools/mahogany` Things of mahogany, `tools/meteorite` Meteorite, `tools/mirrors` Mirrors, `tools/mosaic` Mosaic floors, `tools/music_box` Music box, `tools/needle` Needle, `tools/notes` Notes, `tools/obsidian` Things of obsidian, `tools/oil_lamp` Oil lamp, `tools/paintings` Paintings, `tools/pickaxe` Pickaxe, `tools/pit_trap` Trap pit, `tools/pot_dishes` Own dishes, `tools/potters_wheel` Potter's wheel, `tools/precious` Treasures, `tools/quiver` Quivers, `tools/rain_barrel` Rain barrel, `tools/rain_catcher` Rain catcher, `tools/rope_arrow` Rope arrow, `tools/rubber` Rubber, `tools/scarecrow` Scarecrow, `tools/scythe` Scythe, `tools/shears` Shears, `tools/shield` Shield, `tools/shovel` Shovel, `tools/sickle` Sickle, `tools/signs` Signs, `tools/skates` Skates, `tools/sky_lantern` Sky lanterns, `tools/sling` Sling, `tools/snare` Bird snare, `tools/snow_water` Melted snow, `tools/snowshoes` Snowshoes, `tools/soapstone` Soapstone, `tools/spear` Spear, `tools/spinning_wheel` Spinning wheel, `tools/stairs` Stairs, `tools/stone_statue` Stone statue, `tools/sulfur_light` Sulphur lights, `tools/sundial` Sundial, `tools/sunken_boats` Sunken boats, `tools/sword` Sword, `tools/tableware` Tableware, `tools/tar_torch` Tar torch, `tools/tarred_cloak` Tarred cloak, `tools/tent` Tent, `tools/torch` Torch, `tools/training` Training, `tools/trap` Live trap, `tools/watering_can` Watering can, `tools/waterskin` Waterskin, `tools/weather_vane` Weather vane, `tools/well` Well, `tools/whetstone` Whetstone, `tools/wicker_bag` Woven pouch, `tools/wicker_furniture` Wicker furniture, `tools/wind_chime` Wind chime, `tools/window` Window, `tools/workbench` Workbench, `tools/woven_rugs` Woven rugs, `tools/zip_line` Zip line

## Items (`items`, 950)

| Id | Title | Category | Description | Bundle | Era | Links out / in | Check |
|---|---|---|---|---|---|---|---|
| `core:campfire` | Campfire | Stations |  | `core`; patches: `plants/dyes` | 1. Primitive tools | 2 / 103 | ok |
| `core:rot` | Rot | Materials |  | `core` | 0. Survival without tools | 0 / 163 | ok |
| `core:grave` | Cross | Decor | Stands where a dead player's sack used to lie. Come close to read who died here. | `core` | 0. Survival without tools | 0 / 1 | ok |
| `core:grave_stone_cross` | Stone cross | Decor | Stands where a dead player's sack used to lie. Come close to read who died here. | `core` | 0. Survival without tools | 0 / 0 | ok |
| `core:grave_headstone` | Headstone | Decor | Stands where a dead player's sack used to lie. Come close to read who died here. | `core` | 0. Survival without tools | 0 / 0 | ok |
| `core:grave_cairn` | Cairn | Decor | Stands where a dead player's sack used to lie. Come close to read who died here. | `core` | 0. Survival without tools | 0 / 0 | ok |
| `core:card` | Collectible card | Decor | Taken out of the album in the knowledge book. Hang it on a wall, give it to a friend, trade it, or put it back into an album. | `core` | 0. Survival without tools | 0 / 1 | ok |
| `animals:bat_guano` | Heap under the bats | Furniture | A flock of bats sleeps under the vault right above it. Droppings gather here, and some may be taken: beds love them. | `animals/bat` | 0. Survival without tools | 0 / 1 | ok |
| `animals:guano` | Bat droppings | Materials | A strong fertiliser: put on a bed, it makes the crop grow half as fast again. | `animals/bat` | 0. Survival without tools | 0 / 1 | ok |
| `animals:beaver_lodge` | Beaver lodge | Decor | A house of sticks and mud by the water. The beavers sleep in it, and in winter they do not come out at all. | `animals/beaver` | 0. Survival without tools | 0 / 1 | ok |
| `animals:cave_fish` | Blind fish | Food | Pale and without eyes: in the water of the caves it has no use for them. Fried on a campfire it is more filling. | `animals/cave_fish` | 1. Primitive tools | 2 / 2 | ok |
| `animals:wolf_den` | Wolf den | Decor | A burrow under a bank where a wolf family sleeps and brings up its pups | `animals/dens` | 0. Survival without tools | 0 / 1 | ok |
| `animals:fox_den` | Fox den | Decor | A fox sleeps here by day | `animals/dens` | 0. Survival without tools | 0 / 1 | ok |
| `animals:hare_hole` | Rabbit burrow | Decor | A rabbit hides and sleeps here | `animals/dens` | 0. Survival without tools | 0 / 1 | ok |
| `animals:bear_den` | Bear den | Decor | A bear sleeps the whole winter here. Go by with a quiet step | `animals/dens` | 0. Survival without tools | 0 / 1 | ok |
| `animals:deer_lay` | Deer bed | Decor | Grass pressed flat where a herd of deer sleeps | `animals/dens` | 0. Survival without tools | 0 / 1 | ok |
| `animals:boar_bed` | Boar bed | Decor | A heap of leaves and twigs where boars sleep | `animals/dens` | 0. Survival without tools | 0 / 1 | ok |
| `animals:live_pup` | Puppy in your arms | Materials | A wolf's pup, a dog to be. Let it out where it is going to live. | `animals/dog` | 0. Survival without tools | 0 / 2 | ok |
| `animals:eagle_nest` | Eagle's nest | Furniture | A wide heap of branches with big feathers in it. While they are there, the eagle keeps the nest and strikes whoever comes near. | `animals/eagle` | 0. Survival without tools | 0 / 1 | ok |
| `animals:fennec_den` | Fennec's burrow | Decor | A small hole in the sand. The fennecs sleep in it by day and come out at night. Step loudly beside it and they will wake. | `animals/fennec` | 0. Survival without tools | 0 / 1 | ok |
| `animals:live_kitten` | Kitten in your arms | Materials | A small and warm one. Let it out where it is going to live. | `animals/house_cat` | 0. Survival without tools | 0 / 2 | ok |
| `animals:caught_mouse` | Caught mouse | Materials | A present from a cat. It eats mice too, and beasts of prey come to one left on the ground. | `animals/house_cat` | 0. Survival without tools | 1 / 4 | ok |
| `animals:marmot_burrow` | Marmots' burrow | Decor | A family of marmots lives here and sleeps here all winter. One of them always looks round: if it whistles, somebody is near, and not always it is you. | `animals/marmot` | 0. Survival without tools | 0 / 1 | ok |
| `animals:molehill` | Molehill | Furniture | A mole lives under it and looks out nearby when all is quiet. It is worth looking into the heap: worms turn up there, and now and then something better. | `animals/mole` | 0. Survival without tools | 0 / 1 | ok |
| `animals:pika_hay` | Pika's hay | Furniture | Grass and flowers a pika has dried between the stones for the winter. You may take a little: while it is warm, it brings more. | `animals/pika` | 0. Survival without tools | 0 / 1 | ok |
| `animals:leopard_lay` | Snow leopard's lay | Decor | A dry spot under a slab of rock, with tufts of thick grey fur. Whoever sleeps here by day hunts at dusk. It lets people be, but better not come here alone in the evening. | `animals/snow_leopard` | 0. Survival without tools | 0 / 1 | ok |
| `animals:stag_antlers` | Stag antlers | Materials | A point for every autumn. | `animals/trophies` | 0. Survival without tools | 0 / 4 | warnings: 1 |
| `animals:moose_antlers` | Moose antlers | Materials | Broad enough to lie in, like a hammock. | `animals/trophies` | 0. Survival without tools | 0 / 3 | warnings: 1 |
| `animals:ibex_horns` | Ibex horns | Materials | Every ridge on them was lived through on a cliff. | `animals/trophies` | 0. Survival without tools | 0 / 2 | warnings: 1 |
| `animals:gazelle_horns` | Gazelle horns | Materials | Curved like a lyre. | `animals/trophies` | 0. Survival without tools | 0 / 2 | warnings: 1 |
| `animals:yak_horns` | Yak horns | Materials | A lock of its brow stayed on them for memory. | `animals/trophies` | 0. Survival without tools | 0 / 2 | warnings: 1 |
| `animals:boar_tusks` | Boar tusks | Materials | A pair, tied with a cord. | `animals/trophies` | 0. Survival without tools | 0 / 2 | warnings: 1 |
| `animals:bear_claw` | Bear claw | Materials | It stripped bark and reached for honey. | `animals/trophies` | 0. Survival without tools | 0 / 2 | warnings: 1 |
| `animals:wolf_fang` | Wolf fang | Materials | Worn by those who fear the night no more. | `animals/trophies` | 0. Survival without tools | 0 / 2 | warnings: 1 |
| `animals:crocodile_skull` | Crocodile skull | Materials | Smiling still. | `animals/trophies` | 0. Survival without tools | 0 / 2 | warnings: 1 |
| `animals:lion_mane` | Lock of a lion's mane | Materials | Warm as an evening on the savanna. | `animals/trophies` | 0. Survival without tools | 0 / 2 | warnings: 1 |
| `animals:ostrich_plume` | Ostrich plume | Materials | Lighter than it looks, and softer too. | `animals/trophies` | 0. Survival without tools | 0 / 2 | warnings: 1 |
| `animals:eagle_feather` | Golden eagle feather | Materials | It has seen the mountains from above. | `animals/trophies` | 0. Survival without tools | 0 / 3 | warnings: 1 |
| `animals:viper_slough` | Viper slough | Materials | The viper has grown, and left its shirt behind. | `animals/trophies` | 0. Survival without tools | 0 / 2 | warnings: 1 |
| `biomes:feather_grass` | Feather grass | Materials | Its silky plumes wave over the steppe only in the years when it blooms. Tie them into a dry bouquet. | `biomes/steppe` | 0. Survival without tools | 0 / 2 | ok |
| `biomes:dry_bouquet` | Dry bouquet | Decor | Feather grass tied with its own stalks. Put it on a table: it never wilts. | `biomes/steppe` | 0. Survival without tools | 0 / 1 | ok |
| `biomes:tulip_bulb_red` | Red tulip bulb | Planting | Pulled up with a wild tulip of the steppe in bloom. Plant it on a bed or right on the grass: each tulip gives new bulbs. | `biomes/steppe` | 0. Survival without tools | 1 / 2 | ok |
| `biomes:tulip_bulb_yellow` | Yellow tulip bulb | Planting | Pulled up with a wild tulip of the steppe in bloom. Plant it on a bed or right on the grass: each tulip gives new bulbs. | `biomes/steppe` | 0. Survival without tools | 1 / 2 | ok |
| `biomes:tulip_bulb_white` | White tulip bulb | Planting | Pulled up with a wild tulip of the steppe in bloom. Plant it on a bed or right on the grass: each tulip gives new bulbs. | `biomes/steppe` | 0. Survival without tools | 1 / 2 | ok |
| `biomes:tulip_bulb_pink` | Pink tulip bulb | Planting | Pulled up with a wild tulip of the steppe in bloom. Plant it on a bed or right on the grass: each tulip gives new bulbs. | `biomes/steppe` | 0. Survival without tools | 1 / 2 | ok |
| `biomes:poppy_seeds` | Poppy seeds | Materials | Shaken out of the dry heads of the steppe's poppies. They go into baking. | `biomes/steppe` | 0. Survival without tools | 0 / 2 | ok |
| `materials:brick` | Brick | Blocks |  | `materials/brick` | 3. Pottery and early metalworking | 1 / 8 | ok |
| `materials:charcoal` | Charcoal | Materials | Burns hot, for the forge and the bloomery. Draws on stone, brick and boards. | `materials/charcoal` | 3. Pottery and early metalworking | 0 / 23 | ok |
| `materials:cloth` | Cloth | Materials | Fabric from the loom. Goes into bandages and torches, later into clothes. | `materials/cloth` | 2. Wood, bone and leather | 1 / 56 | ok |
| `materials:copper_ore` | Copper ore | Materials |  | `materials/copper` | 3. Pottery and early metalworking | 1 / 4 | ok |
| `materials:copper_bar` | Copper ingot | Materials |  | `materials/copper` | 3. Pottery and early metalworking | 0 / 36 | ok |
| `materials:copperwort` | Copperwort | Materials |  | `materials/copper` | 0. Survival without tools | 1 / 4 | ok |
| `materials:copperwort_seeds` | Copperwort seeds | Planting | Small seeds. Sown on a bed or right on the grass in spring, they grow anywhere: only the wild plant tells of ore. | `materials/copper` | 0. Survival without tools | 1 / 2 | ok |
| `materials:planks` | Planks | Blocks |  | `materials/planks` | 1. Primitive tools | 1 / 163 | ok |
| `materials:boardwalk` | Deck boards | Blocks | Short planks. Laid into the ground they make a boardwalk: walking on it is a fifth faster. Where nobody comes, it slowly rots. | `materials/planks` | 1. Primitive tools | 1 / 2 | ok |
| `plants:blueberry` | Blueberry | Food |  | `plants/blueberry` | 0. Survival without tools | 2 / 7 | ok |
| `plants:blueberry_bush` | Blueberry bush | Planting |  | `plants/blueberry` | 1. Primitive tools | 1 / 1 | ok |
| `plants:cactus_fruit` | Prickly pear fruit | Food | Sweet and juicy under its prickly skin: a little food in the desert. | `plants/cactus` | 0. Survival without tools | 2 / 1 | ok |
| `plants:cactus_seeds` | Cactus seeds | Planting | Hard black seeds. Sow them on sand or stone; they need no watering. | `plants/cactus` | 0. Survival without tools | 1 / 2 | ok |
| `plants:cattail_seeds` | Cattail seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/cattail` | 0. Survival without tools | 1 / 2 | ok |
| `plants:clover_seeds` | Clover seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/clover` | 0. Survival without tools | 1 / 3 | ok |
| `plants:cranberry` | Cranberry | Food |  | `plants/cranberry` | 0. Survival without tools | 3 / 4 | ok |
| `plants:cranberry_frosted` | Frosted cranberries | Food | Picked after the frost: sweeter and more filling than in autumn, and they keep longer. | `plants/cranberry` | 0. Survival without tools | 2 / 1 | ok |
| `plants:cranberry_seeds` | Cranberry seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/cranberry` | 0. Survival without tools | 1 / 2 | ok |
| `plants:currant` | Currant | Food |  | `plants/currant` | 0. Survival without tools | 2 / 2 | ok |
| `plants:currant_bush` | Currant bush | Planting |  | `plants/currant` | 1. Primitive tools | 1 / 1 | ok |
| `plants:fern_seeds` | Fern spores | Planting | Fine brown dust from under the fronds. Sow it on a bed or right on the grass in spring. | `plants/fern` | 0. Survival without tools | 1 / 2 | ok |
| `plants:grass_seeds` | Herb seeds | Planting |  | `plants/grass` | 0. Survival without tools | 1 / 9 | ok |
| `plants:sedge_seeds` | Sedge seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/grass` | 0. Survival without tools | 1 / 2 | ok |
| `plants:tall_grass_seeds` | Tall grass seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/grass` | 0. Survival without tools | 1 / 2 | ok |
| `plants:herbs_seeds` | Meadow herb seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/grass` | 0. Survival without tools | 1 / 4 | ok |
| `plants:flowers_seeds` | Yellow flower seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/grass` | 0. Survival without tools | 1 / 6 | ok |
| `plants:flowers_seeds_white` | White flower seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/grass` | 0. Survival without tools | 4 / 3 | ok |
| `plants:flowers_seeds_red` | Red flower seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/grass` | 0. Survival without tools | 4 / 4 | ok |
| `plants:flowers_seeds_pink` | Pink flower seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/grass` | 0. Survival without tools | 1 / 2 | ok |
| `plants:flowers_seeds_orange` | Orange flower seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/grass` | 0. Survival without tools | 1 / 2 | ok |
| `plants:flowers_seeds_violet` | Violet flower seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/grass` | 0. Survival without tools | 1 / 3 | ok |
| `plants:flowers_seeds_blue` | Blue flower seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/grass` | 0. Survival without tools | 1 / 2 | ok |
| `plants:beet_seeds` | Beet seeds | Planting | Knobby brown seed clusters. Sow them on a bed in spring. | `plants/beet` | 0. Survival without tools | 1 / 4 | ok |
| `plants:beet` | Beet | Food | A deep red sweet root. Stains your hands. | `plants/beet` | 0. Survival without tools | 2 / 7 | ok |
| `plants:cabbage_seeds` | Cabbage seeds | Planting | Small round brown seeds. Sow them on a bed in spring. | `plants/cabbage` | 0. Survival without tools | 1 / 4 | ok |
| `plants:cabbage` | Cabbage | Food | A tight head of pale leaves. Heavy, but keeps well. | `plants/cabbage` | 0. Survival without tools | 2 / 8 | ok |
| `plants:carrot_seeds` | Carrot seeds | Planting | Small ribbed seeds. Sow them on a bed in spring. | `plants/carrot` | 0. Survival without tools | 1 / 3 | ok |
| `plants:carrot` | Carrot | Food | A sweet orange root. | `plants/carrot` | 0. Survival without tools | 2 / 27 | ok |
| `plants:ivy` | Ivy | Decor | Plant it in the soil at the foot of a wall: it climbs the wall by itself, turns red in autumn and stands bare in winter. A knife or a sickle cuts it off where it is not wanted. | `plants/ivy` | 0. Survival without tools | 0 / 1 | ok |
| `plants:juniper_bush` | Juniper bush | Planting |  | `plants/juniper` | 1. Primitive tools | 1 / 2 | ok |
| `plants:madder_root` | Madder root | Materials |  | `plants/madder` | 0. Survival without tools | 0 / 4 | ok |
| `plants:madder_seeds` | Madder seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/madder` | 0. Survival without tools | 1 / 2 | ok |
| `plants:mimosa_seeds` | Mimosa seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/mimosa` | 0. Survival without tools | 1 / 2 | ok |
| `plants:monstera_seeds` | Monstera seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/monstera` | 0. Survival without tools | 1 / 2 | ok |
| `plants:mushroom` | Mushroom | Food |  | `plants/mushrooms` | 0. Survival without tools | 2 / 8 | warnings: 1 |
| `plants:glow_mushroom` | Glowing mushroom | Food |  | `plants/mushrooms` | 0. Survival without tools | 1 / 3 | ok |
| `plants:fried_mushrooms` | Roast mushrooms | Food |  | `plants/mushrooms` | 0. Survival without tools | 1 / 4 | ok |
| `plants:morel` | Morels | Food |  | `plants/mushrooms` | 0. Survival without tools | 2 / 5 | ok |
| `plants:honey_fungus` | Honey fungus | Food |  | `plants/mushrooms` | 0. Survival without tools | 2 / 7 | warnings: 1 |
| `plants:porcini` | Porcini | Food |  | `plants/mushrooms` | 0. Survival without tools | 2 / 7 | ok |
| `plants:chanterelle` | Chanterelles | Food |  | `plants/mushrooms` | 0. Survival without tools | 2 / 7 | ok |
| `plants:fly_agaric` | Fly agaric | Food | Poisonous: eaten, it makes you ill and the world swims before your eyes. | `plants/mushrooms` | 0. Survival without tools | 1 / 2 | ok |
| `plants:mushrooms_seeds` | Mushroom spores | Planting | Fine dust. Sow it on a bed or on the ground in the shade of trees. | `plants/mushrooms` | 0. Survival without tools | 1 / 2 | ok |
| `plants:glow_mushrooms_seeds` | Glowing mushroom spores | Planting | Fine dust. Sow it on a bed or on the ground in the shade of trees. | `plants/mushrooms` | 0. Survival without tools | 1 / 2 | ok |
| `plants:morel_seeds` | Morel spores | Planting | Fine dust. Sow it on a bed or on the ground in the shade of trees. | `plants/mushrooms` | 0. Survival without tools | 1 / 2 | ok |
| `plants:honey_fungus_seeds` | Honey fungus spores | Planting | Fine dust. Sow it on a bed or on the ground in the shade of trees. | `plants/mushrooms` | 0. Survival without tools | 1 / 2 | ok |
| `plants:porcini_seeds` | Porcini spores | Planting | Fine dust. Sow it on a bed or on the ground in the shade of trees. | `plants/mushrooms` | 0. Survival without tools | 1 / 2 | ok |
| `plants:chanterelle_seeds` | Chanterelle spores | Planting | Fine dust. Sow it on a bed or on the ground in the shade of trees. | `plants/mushrooms` | 0. Survival without tools | 1 / 2 | ok |
| `plants:fly_agaric_seeds` | Fly agaric spores | Planting | Fine dust. Sow it on a bed or on the ground in the shade of trees. | `plants/mushrooms` | 0. Survival without tools | 1 / 2 | ok |
| `plants:onion_seeds` | Onion seeds | Planting | Tiny black seeds. Sow them on a bed in spring. | `plants/onion` | 0. Survival without tools | 1 / 4 | ok |
| `plants:onion` | Onion | Food | A sharp golden bulb. Keeps for months and adds taste to a stew. | `plants/onion` | 0. Survival without tools | 2 / 8 | ok |
| `plants:peas` | Peas | Food | Dry peas. Eaten, or sown on a bed in spring. | `plants/peas` | 0. Survival without tools | 2 / 4 | ok |
| `plants:seed_potato` | Seed potato | Planting | A small potato kept for planting. Set it in a bed in spring. | `plants/potato` | 0. Survival without tools | 1 / 3 | ok |
| `plants:potato` | Potato | Food | A starchy tuber. Raw it fills little: bake it on a fire. | `plants/potato` | 0. Survival without tools | 2 / 9 | ok |
| `plants:baked_potato` | Baked potato | Food | Baked in the embers until the skin cracks. Fills you and warms a little. | `plants/potato` | 0. Survival without tools | 1 / 4 | ok |
| `plants:raspberry` | Raspberry | Food |  | `plants/raspberry` | 0. Survival without tools | 2 / 6 | ok |
| `plants:raspberry_bush` | Raspberry bush | Planting |  | `plants/raspberry` | 1. Primitive tools | 1 / 1 | ok |
| `plants:reeds_seeds` | Reed seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/reeds` | 0. Survival without tools | 1 / 2 | ok |
| `plants:shrub_bush` | Bush | Planting |  | `plants/shrub` | 1. Primitive tools | 1 / 2 | ok |
| `plants:turnip_seeds` | Turnip seeds | Planting | Small dark seeds. Sow them on a bed in spring. | `plants/turnip` | 0. Survival without tools | 1 / 4 | ok |
| `plants:turnip` | Turnip | Food | A round sweetish root. Keeps for a long time. | `plants/turnip` | 0. Survival without tools | 2 / 13 | ok |
| `plants:viburnum` | Guelder rose berries | Food |  | `plants/viburnum` | 0. Survival without tools | 3 / 1 | ok |
| `plants:viburnum_frosted` | Frosted guelder rose | Food | Picked after the frost: sweeter and more filling than in autumn, and they keep longer. | `plants/viburnum` | 0. Survival without tools | 2 / 2 | ok |
| `plants:viburnum_bush` | Guelder rose bush | Planting |  | `plants/viburnum` | 1. Primitive tools | 1 / 1 | ok |
| `plants:wasp_nest` | Wasp nest | Materials | Grey paper from a tree shaken in summer. Its wasps sting whoever stays near it: walk off or jump into water. Empty, it is good kindling. | `plants/wasp_nest` | 0. Survival without tools | 1 / 1 | ok |
| `plants:water_lily_seeds` | Water lily seeds | Planting | Sow them on shallow still water, a pond or a lake; they need no watering. | `plants/water_lily` | 0. Survival without tools | 1 / 2 | ok |
| `plants:woad_leaves` | Woad leaves | Materials |  | `plants/woad` | 0. Survival without tools | 1 / 3 | ok |
| `plants:woad_seeds` | Woad seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/woad` | 0. Survival without tools | 1 / 2 | ok |
| `resources:crystal` | Rock crystal | Blocks | Clear rock crystal from the walls of a crystal cave. It glows softly in the dark. | `resources/caves` | 0. Survival without tools | 1 / 7 | ok |
| `resources:amethyst` | Amethyst | Blocks | Violet quartz that grows in whole brushes in the amethyst caves. | `resources/caves` | 5. Iron | 1 / 4 | ok |
| `resources:emerald` | Emerald | Blocks | A deep green stone, the dearer the clearer it is. | `resources/caves` | 5. Iron | 1 / 3 | ok |
| `resources:topaz` | Topaz | Blocks | A golden stone, as warm as a candle in the dark of its cave. | `resources/caves` | 5. Iron | 1 / 3 | ok |
| `resources:ruby` | Ruby | Blocks | A crimson stone that glows like an ember. | `resources/caves` | 6. Steel | 1 / 3 | ok |
| `resources:turquoise` | Turquoise | Blocks | A sky-blue stone in a net of dark veins. | `resources/caves` | 5. Iron | 1 / 4 | ok |
| `resources:fiber` | Fiber | Materials |  | `resources/fiber` | 0. Survival without tools | 0 / 81 | ok |
| `materials:cord` | Cord | Materials |  | `materials/cord` | 1. Primitive tools | 1 / 179 | ok |
| `materials:coral` | Piece of coral | Materials | A branch of coral broken off a reef round a far island. Strung into beads or set on a table. | `materials/coral` | 0. Survival without tools | 0 / 5 | ok |
| `materials:coral_beads` | Coral beads | Clothes and bags | Six pieces of coral on a cord. Worn for their looks. | `materials/coral` | 1. Primitive tools | 0 / 1 | warnings: 1 |
| `materials:coral_pendant` | Coral pendant | Clothes and bags | A piece of coral on a cord. Worn for its looks. | `materials/coral` | 1. Primitive tools | 0 / 1 | ok |
| `materials:table_coral` | Coral on a stand | Decor | A branch of coral on a wooden stand. Set on a table for its looks. | `materials/coral` | 1. Primitive tools | 0 / 1 | ok |
| `plants:moss` | Moss | Materials |  | `plants/moss` | 0. Survival without tools | 0 / 13 | ok |
| `plants:bandage` | Bandage | Healing |  | `plants/moss` | 0. Survival without tools | 0 / 4 | ok |
| `plants:poultice` | Poultice | Healing | Warm moss in a bandage. Heals not at once but bit by bit, twice as much as a bandage, even when hungry and frozen. | `plants/moss` | 0. Survival without tools | 0 / 3 | ok |
| `plants:moss_seeds` | Moss spores | Planting | Fine dust. Sow it on a bed or on the ground in the shade of trees. | `plants/moss` | 0. Survival without tools | 1 / 2 | ok |
| `resources:peat` | Peat | Blocks |  | `resources/peat` | 0. Survival without tools | 1 / 1 | ok |
| `resources:salt` | Salt | Blocks |  | `resources/salt` | 0. Survival without tools | 1 / 11 | ok |
| `resources:snow` | Snow | Blocks | A handful quenches a little but chills you. Melt it in a clay pot on a campfire to fill a waterskin. | `resources/snow` | 0. Survival without tools | 1 / 4 | ok |
| `resources:snowball` | Snowball | Tools | Throw it at anyone: it hurts no one, only wets and chills a little. An animal takes fright and runs. | `resources/snow` | 0. Survival without tools | 1 / 1 | ok |
| `resources:ice` | Ice | Blocks | Blue ice of a glacier. A knife cuts a lantern and sculptures out of it, and berries are frozen in it. In the bag and set down it does not melt. | `resources/snow` | 1. Primitive tools | 1 / 7 | ok |
| `resources:mammoth_tusk` | Mammoth tusk | Materials | It lay in the frozen ground for thousands of years. Makes handles for steel tools, a flute, figurines and an arch. An iron pickaxe frees it from the ground of the tundra and the ice waste, a steel one from the ice of a glacier. | `resources/snow` | 5. Iron | 1 / 13 | ok |
| `resources:soapstone` | Soapstone | Materials | A soft greenish stone, smooth to the touch, that takes the heat in and is slow to give it back: good for a stove and a lamp. Lies in the stony tundra; an iron pickaxe or a better one breaks it. | `resources/snow` | 5. Iron | 0 / 4 | ok |
| `resources:golden_root` | Golden root | Materials | Its tea drives sleep off. Grows in the stony tundra from spring to autumn; dug out with an iron shovel or a better one. It does not take at home. | `resources/snow` | 5. Iron | 0 / 2 | ok |
| `resources:cloudberry` | Cloudberry | Food | Keeps fresh for thirty days, longer than any other berry: good for a long way. | `resources/snow` | 0. Survival without tools | 2 / 3 | ok |
| `resources:cloudberry_seeds` | Cloudberry seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `resources/snow` | 0. Survival without tools | 1 / 2 | ok |
| `resources:dirt` | Land | Blocks |  | `resources/soil` | 0. Survival without tools | 1 / 12 | ok |
| `resources:sand` | Sand | Blocks |  | `resources/soil` | 0. Survival without tools | 1 / 10 | ok |
| `resources:clay` | Clay | Blocks |  | `resources/soil` | 0. Survival without tools | 1 / 16 | ok |
| `materials:ammonite` | Ammonite | Decor | A shell turned to stone long ago. Found now and then deep in rock. | `materials/finds` | 1. Primitive tools | 0 / 4 | ok |
| `materials:fossil_bone` | Fossil bone | Decor | The bone of a beast that lived long before people, turned to stone. Found only deep in rock. | `materials/finds` | 1. Primitive tools | 0 / 3 | ok |
| `materials:leaf_fossil` | Leaf imprint | Decor | A flat stone split along the print of a fern leaf from a forest long gone. Found only deep in rock. | `materials/finds` | 1. Primitive tools | 0 / 3 | ok |
| `materials:lodestone` | Lodestone | Materials | A heavy black stone that iron sticks to, found now and then digging stone. A sliver of it floating on water turns to the north. | `materials/finds` | 1. Primitive tools | 0 / 3 | ok |
| `materials:geode` | Geode | Decor | A plain stone, hollow and full of violet crystals inside. | `materials/finds` | 1. Primitive tools | 0 / 3 | ok |
| `materials:amber` | Amber | Decor | Old resin, warm to the touch, with a tiny midge caught inside. | `materials/finds` | 0. Survival without tools | 0 / 10 | ok |
| `materials:seashell` | Seashell | Materials | A small shell found in the sand. Strung on a cord, it makes beads. | `materials/finds` | 0. Survival without tools | 0 / 7 | ok |
| `materials:feather` | Feather | Materials | A bird's feather: found in the grass, and hens of your yard drop them. Goes into arrows, pillows and a hair ornament. | `materials/finds` | 0. Survival without tools | 0 / 12 | ok |
| `materials:chalk` | Chalk | Materials | Soft white stone, found now and then digging stone on the plateau, in the rocks and on the shore. Boiled into the white dye; draws on stone, brick and boards. | `materials/finds` | 1. Primitive tools | 3 / 4 | ok |
| `materials:ochre` | Ochre | Materials | Yellow-brown earth, found now and then digging the clay and the sand of the red rocks, the savanna and the desert. Boiled into the ochre dye; draws on stone, brick and boards. | `materials/finds` | 0. Survival without tools | 3 / 4 | ok |
| `materials:murex` | Murex snail | Materials | A rare spiny sea snail, found in the sand of a tropical beach. Boiled into the purple dye. | `materials/finds` | 0. Survival without tools | 1 / 3 | ok |
| `resources:stone` | Stone | Blocks |  | `resources/stone` | 0. Survival without tools | 1 / 27 | ok |
| `resources:flint` | Flint | Materials |  | `resources/stone` | 0. Survival without tools | 0 / 33 | ok |
| `resources:meteoric_iron` | Meteoric iron | Materials |  | `resources/stone` | 5. Iron | 0 / 10 | ok |
| `resources:obsidian` | Obsidian | Decor | Volcanic glass, its edge keener than any metal. Lies on the slopes of a volcano and in the walls of a lava cave; only a steel pickaxe breaks it off. | `resources/volcanic` | 6. Steel | 1 / 7 | ok |
| `resources:basalt` | Basalt | Blocks | The dark stone of cooled lava. Only an iron pickaxe or a better one takes it. | `resources/volcanic` | 5. Iron | 1 / 3 | ok |
| `resources:cut_basalt` | Cut basalt | Blocks | A dark even block, six-sided on top. | `resources/volcanic` | 5. Iron | 1 / 2 | ok |
| `resources:volcanic_ash` | Volcanic ash | Materials | Put on a bed it makes the crop grow half as fast again and lasts three harvests. Dug by a crater with an iron shovel or a better one, or gathered by hand after an ash fall. | `resources/volcanic` | 5. Iron | 0 / 1 | ok |
| `resources:sulfur` | Sulphur | Materials | Yellow crystals that burn with a blue flame. They grow round the hot springs of a volcano; an iron pickaxe or a better one breaks them off. | `resources/volcanic` | 5. Iron | 0 / 4 | ok |
| `resources:pumice` | Pumice | Materials | A light stone full of holes that soaks up water. In a bed it makes it dry half as fast. Lies in the ash by a crater; dug out with an iron shovel or a better one. | `resources/volcanic` | 5. Iron | 0 / 1 | ok |
| `resources:branch` | Branch | Materials |  | `resources/wood` | 0. Survival without tools | 0 / 147 | ok |
| `resources:log` | Log | Blocks |  | `resources/wood`; patches: `plants/wood` | 1. Primitive tools | 1 / 59 | ok |
| `animals:feeder` | Feeder | Stations | Put feed into it, and the tame animals told to stay nearby eat from it by themselves. | `animals/yard` | 1. Primitive tools | 0 / 1 | ok |
| `animals:waterer` | Waterer | Stations | A hollowed log your animals drink from. It fills with rain, and you can pour water into it from a bucket or a waterskin. | `animals/yard` | 1. Primitive tools | 0 / 1 | ok |
| `animals:haystack` | Haystack | Stations | Lay up mown grass (fiber) here for the winter: the sheep told to stay nearby eat from it by themselves. It holds twice as much as a feeder. | `animals/yard` | 1. Primitive tools | 0 / 1 | ok |
| `materials:log_wall` | Log wall | Blocks | Hewn logs for walls and floors. Placed as a block. | `materials/log_wall` | 1. Primitive tools | 1 / 3 | ok |
| `materials:wattle` | Wattle | Blocks | Woven branches. A light wall until you have an axe. | `materials/wattle` | 0. Survival without tools | 1 / 2 | ok |
| `plants:snowman` | Snowman | Decor | Three balls of snow with twig arms, coal eyes and a carrot nose. It melts in the warmth and leaves its twigs, coal and carrot. | `plants/snowman` | 3. Pottery and early metalworking | 3 / 1 | ok |
| `plants:acacia_pod` | Acacia pod | Planting |  | `plants/acacia` | 0. Survival without tools | 2 / 1 | ok |
| `plants:apple` | Apple | Food |  | `plants/apple` | 0. Survival without tools | 3 / 28 | ok |
| `plants:apple_seeds` | Apple seeds | Planting |  | `plants/apple` | 0. Survival without tools | 3 / 2 | ok |
| `plants:banana` | Banana | Food |  | `plants/banana` | 0. Survival without tools | 2 / 1 | ok |
| `plants:banana_bush` | Banana bush | Planting |  | `plants/banana` | 1. Primitive tools | 1 / 1 | ok |
| `plants:cocoa_pod` | Cocoa pod | Materials | It grows right on the trunk of a little jungle tree and ripens in summer and autumn. Open it by hand for the beans inside. | `plants/banana` | 0. Survival without tools | 0 / 2 | ok |
| `plants:cocoa_bush` | Cocoa tree | Planting |  | `plants/banana` | 1. Primitive tools | 1 / 1 | ok |
| `plants:birch_catkin` | Birch catkin | Planting |  | `plants/birch` | 0. Survival without tools | 2 / 1 | ok |
| `plants:bird_cherry` | Bird cherry | Planting |  | `plants/bird_cherry` | 0. Survival without tools | 2 / 1 | ok |
| `plants:ceiba_pod` | Ceiba pod | Planting | Opened by hand, it gives white fluff for feather beds, pillows and vests. Planted, it grows into a ceiba. | `plants/ceiba` | 0. Survival without tools | 2 / 2 | ok |
| `plants:hevea_seed` | Rubber tree seed | Planting |  | `plants/ceiba` | 0. Survival without tools | 2 / 1 | ok |
| `plants:mahogany_seed` | Mahogany seed | Planting |  | `plants/ceiba` | 0. Survival without tools | 2 / 1 | ok |
| `plants:kapok` | Kapok | Materials | Light white fluff from the pod of a ceiba. It does not soak up water, and it floats: feather beds, pillows and swimming vests are stuffed with it. | `plants/ceiba` | 0. Survival without tools | 0 / 4 | ok |
| `plants:latex` | Rubber tree sap | Materials | Thick and white. Smoke it over a fire, and it turns into rubber. | `plants/ceiba` | 1. Primitive tools | 0 / 2 | ok |
| `plants:mahogany_log` | Mahogany log | Materials | A heavy log of red wood. At the workbench it is sawn into red planks. | `plants/ceiba` | 5. Iron | 0 / 2 | ok |
| `plants:cherry` | Cherries | Food |  | `plants/cherry` | 0. Survival without tools | 3 / 3 | ok |
| `plants:cherry_pit` | Cherry pit | Planting |  | `plants/cherry` | 0. Survival without tools | 3 / 2 | ok |
| `plants:fan_palm_fruit` | Fan palm fruit | Planting |  | `plants/fan_palm` | 0. Survival without tools | 2 / 1 | ok |
| `plants:fir_cone` | Fir cone | Planting |  | `plants/fir` | 0. Survival without tools | 2 / 1 | ok |
| `plants:larch_cone` | Larch cone | Planting |  | `plants/larch` | 0. Survival without tools | 2 / 1 | ok |
| `plants:linden_nut` | Linden nutlets | Planting |  | `plants/linden` | 0. Survival without tools | 2 / 2 | ok |
| `plants:mangrove_propagule` | Mangrove propagule | Planting |  | `plants/mangrove` | 0. Survival without tools | 2 / 1 | ok |
| `plants:maple_samara` | Maple samara | Planting |  | `plants/maple` | 0. Survival without tools | 2 / 1 | ok |
| `plants:acorn` | Acorn | Planting |  | `plants/oak` | 0. Survival without tools | 1 / 12 | ok |
| `plants:coconut` | Coconut | Food |  | `plants/palm` | 0. Survival without tools | 1 / 2 | ok |
| `plants:sprouted_coconut` | Sprouted coconut | Planting |  | `plants/palm` | 0. Survival without tools | 2 / 1 | ok |
| `plants:pine_cone` | Pine cone | Planting |  | `plants/pine` | 0. Survival without tools | 2 / 1 | ok |
| `plants:poplar_fluff` | Poplar fluff | Planting |  | `plants/poplar` | 0. Survival without tools | 2 / 1 | ok |
| `plants:red_samara` | Red maple samara | Planting |  | `plants/red_maple` | 0. Survival without tools | 2 / 1 | ok |
| `plants:roasted_acorns` | Roasted acorns | Food | Acorns roasted in a pot over a campfire. Filling, but a little bitter. | `plants/roasted_acorns` | 3. Pottery and early metalworking | 0 / 2 | ok |
| `plants:rowan` | Rowan | Food |  | `plants/rowan` | 0. Survival without tools | 4 / 1 | ok |
| `plants:rowan_frosted` | Frosted rowan | Food | Picked after the frost: sweeter and more filling than in autumn, and it keeps longer. | `plants/rowan` | 0. Survival without tools | 2 / 2 | ok |
| `plants:rowan_seeds` | Rowan seeds | Planting |  | `plants/rowan` | 0. Survival without tools | 2 / 2 | ok |
| `plants:cone` | Cone | Planting |  | `plants/spruce` | 0. Survival without tools | 1 / 4 | ok |
| `plants:willow_catkin` | Willow catkin | Planting |  | `plants/willow` | 0. Survival without tools | 2 / 1 | ok |
| `plants:spruce_wreath` | Spruce wreath | Decor | A thick ring of spruce twigs with cones and rowan berries. Hang it on a wall for the winter. | `plants/winter_decor` | 1. Primitive tools | 0 / 1 | ok |
| `plants:spruce_garland` | Spruce garland | Decor | Spruce twigs bound on a cord with cones and rowan berries, two cells long. Hang it along a wall. | `plants/winter_decor` | 1. Primitive tools | 0 / 1 | ok |
| `tools:big_snare` | Big snare | Stations | A rope noose on a bent stem that holds a large beast by the leg: a deer for a long while, a boar or a wolf for less, a bear only for a moment. Bait it with fruit, roots or meat. A caught boar, wolf or bear strikes anyone who comes close. Lay new bait in it to set it again. | `tools/big_snare` | 1. Primitive tools | 1 / 2 | ok |
| `tools:boundary_post` | Boundary post | Construction |  | `tools/boundary_post` | 1. Primitive tools | 1 / 3 | ok |
| `tools:carved_pole` | Carved pole | Furniture | A whole log with the heads of beasts carved one over another. Tap it to pick the beasts, how many there are and whether they are painted. | `tools/carved_pole` | 1. Primitive tools | 0 / 1 | ok |
| `tools:fence` | Fence | Construction | A section of a pole fence. Built in build mode as a line, like a wall, and joins its neighbours by itself. | `tools/fence` | 1. Primitive tools | 1 / 2 | ok |
| `tools:wicket` | Wicket | Construction | A pole leaf in a fence line, one cell wide. A tap opens and closes it; it shuts by itself behind whoever went through. | `tools/fence` | 1. Primitive tools | 1 / 1 | ok |
| `tools:gate` | Gate | Construction | Two pole leaves in a fence line, two cells wide. A tap opens both; they shut by themselves behind whoever went through. | `tools/fence` | 1. Primitive tools | 1 / 1 | ok |
| `tools:fiber_hat` | Woven hat | Clothes and bags | A hat woven of dry grass. Warms the head a little. | `tools/fiber_clothes` | 0. Survival without tools | 0 / 1 | ok |
| `tools:straw_hat` | Straw hat | Clothes and bags | A finely woven hat with a wide brim and a ribbon. Its shade keeps off the heat of the sun by day. | `tools/fiber_clothes` | 1. Primitive tools | 0 / 1 | ok |
| `tools:grass_cape` | Grass cape | Clothes and bags | A cape of tightly woven fiber on a cord. The warmest of the grass clothes. | `tools/fiber_clothes` | 1. Primitive tools | 0 / 1 | ok |
| `tools:leg_wraps` | Leg wraps | Clothes and bags | Strips of fiber wound round the legs and tied with cord. | `tools/fiber_clothes` | 1. Primitive tools | 0 / 1 | ok |
| `tools:bast_shoes` | Bast shoes | Clothes and bags | Woven fiber shoes with cord ties. | `tools/fiber_clothes` | 1. Primitive tools | 0 / 1 | ok |
| `tools:fiber_tunic` | Fiber tunic | Clothes and bags | A long shirt of woven fiber, belted with cord. | `tools/fiber_clothes` | 1. Primitive tools | 0 / 1 | ok |
| `tools:fish_trap` | Fish trap | Stations | A basket of rods with a funnel mouth. Set it on the bottom in water one cell deep: fish swim in by themselves, much more often with bait inside. It holds three fish, and they stay fresh in it. | `tools/fish_trap` | 1. Primitive tools | 2 / 2 | ok |
| `tools:fishing_rod` | Fishing rod | Tools | A flexible rod with a line and a flint hook. Cast it into the water and wait for a bite. | `tools/fishing_rod` | 1. Primitive tools | 2 / 5 | ok |
| `tools:bait` | Bait | Materials | Worms dug from the ground. They go on the hook, and fish bite much more often. | `tools/fishing_rod` | 0. Survival without tools | 0 / 9 | ok |
| `tools:ladder` | Ladder | Construction | A ladder section one cell high. Placed against a wall, section over section; you climb up and down it. | `tools/ladder` | 1. Primitive tools | 1 / 1 | ok |
| `tools:pit_cover` | Pit cover | Stations | Sticks and grass to hide a pit. Dig a pit 3 by 3 cells and 2 deep, lay the cover over it and bait it: fruit or roots for a deer or a boar, meat for a wolf or a bear. A large beast that steps on it falls in and climbs out only a day later. People and tame animals walk over it safely. After a catch the pit needs a new cover. | `tools/pit_trap` | 1. Primitive tools | 1 / 2 | ok |
| `tools:pot_odd` | Strange brew | Food | Sweet and savoury in one pot. It can be eaten, but feeds poorly. | `tools/pot_dishes` | 3. Pottery and early metalworking | 3 / 0 | warnings: 1 |
| `tools:pot_mixed` | Solyanka | Food | A thick soup of meat and fish together. | `tools/pot_dishes` | 3. Pottery and early metalworking | 5 / 0 | warnings: 1 |
| `tools:pot_roast` | Pot roast | Food | Meat stewed in a pot with whatever there was. | `tools/pot_dishes` | 3. Pottery and early metalworking | 4 / 0 | warnings: 1 |
| `tools:pot_fish` | Fisherman's soup | Food | A soup of the day's catch. | `tools/pot_dishes` | 3. Pottery and early metalworking | 4 / 0 | warnings: 1 |
| `tools:pot_porridge` | Porridge | Food | Grain boiled soft with whatever was put in. | `tools/pot_dishes` | 3. Pottery and early metalworking | 4 / 0 | warnings: 1 |
| `tools:pot_compote` | Compote | Food | Fruit and berries boiled in water. It quenches thirst well. | `tools/pot_dishes` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:pot_mushroom` | Mushroom soup | Food | A soup with the smell of the forest. | `tools/pot_dishes` | 3. Pottery and early metalworking | 4 / 0 | warnings: 1 |
| `tools:pot_milk` | Milk soup | Food | A light soup on milk. | `tools/pot_dishes` | 3. Pottery and early metalworking | 4 / 0 | warnings: 1 |
| `tools:pot_vegetable` | Garden soup | Food | A soup of roots and greens. | `tools/pot_dishes` | 3. Pottery and early metalworking | 4 / 0 | warnings: 1 |
| `tools:pot_egg` | Egg soup | Food | Eggs beaten into boiling water. | `tools/pot_dishes` | 3. Pottery and early metalworking | 3 / 0 | warnings: 1 |
| `tools:cord_sling` | Sling | Tools | A cord strap: throws pebbles farther than a hand. | `tools/sling` | 1. Primitive tools | 2 / 1 | ok |
| `tools:sling_stone` | Pebbles | Materials | Round pebbles for a sling. | `tools/sling` | 0. Survival without tools | 0 / 3 | ok |
| `tools:snare` | Bird snare | Stations | A cord noose between two stakes before a little pen of twigs. Put berries inside for a black grouse, grain or flatbread for a duck: the bird comes for the bait and is caught in the noose. | `tools/snare` | 1. Primitive tools | 1 / 6 | ok |
| `tools:stairs` | Stairs | Construction | Old plank stairs. Now steps are built from any block in build mode. | `tools/stairs` | 0. Survival without tools | 0 / 1 | ok |
| `tools:sunken_rowboat` | Sunken rowing boat | Stations | It went down long ago, its side stove in. A chest may lie by it. | `tools/sunken_boats` | 0. Survival without tools | 0 / 1 | warnings: 1 |
| `tools:sunken_longboat` | Sunken fishing boat | Stations | It went down long ago, half in the sand by now. A chest may lie by it. | `tools/sunken_boats` | 0. Survival without tools | 0 / 1 | warnings: 1 |
| `tools:sunken_ribs` | Ribs of an old boat | Stations | The planks of the bow and the ribs are all that is left of it. A chest may lie among them. | `tools/sunken_boats` | 0. Survival without tools | 0 / 1 | warnings: 1 |
| `tools:sunken_chest` | Sunken chest | Furniture | Swollen planks, shells and seaweed on the lid. It still keeps things well. | `tools/sunken_boats` | 0. Survival without tools | 11 / 3 | ok |
| `tools:torch` | Torch | Light |  | `tools/torch` | 1. Primitive tools | 1 / 5 | ok |
| `tools:trap` | Live trap | Stations | A cage of branches with a trigger door. Put a carrot or a turnip inside, and a hare will come into it by itself. | `tools/trap` | 1. Primitive tools | 1 / 1 | ok |
| `tools:live_rabbit` | Caught hare | Materials | A live hare from a live trap. Take it in hand and press the action to release it: it's already tame and will follow you. | `tools/trap` | 1. Primitive tools | 1 / 1 | warnings: 1 |
| `tools:weather_vane` | Weather vane | Stations | A pole with an arrow that turns to the wind. Touch it to learn where the wind comes from and whether a storm is coming: it warns about half a day ahead. | `tools/weather_vane` | 1. Primitive tools | 0 / 3 | warnings: 1 |
| `tools:whetstone` | Whetstone | Tools | Sharpens blades and points anywhere, with no workbench. A little of the tool is ground away each time; only a workbench makes it whole again. | `tools/whetstone` | 0. Survival without tools | 1 / 2 | ok |
| `tools:wicker_bag` | Woven pouch | Clothes and bags | A fiber pouch on cord straps. Worn on the back, it gives 8 more slots. | `tools/wicker_bag` | 1. Primitive tools | 0 / 2 | ok |
| `tools:wicker_chair` | Wicker armchair | Furniture | A deep round armchair woven of twigs, with a soft cushion. Sit down, and your strength comes back three times as fast. The dye vat can recolour the cushion. | `tools/wicker_furniture` | 2. Wood, bone and leather | 0 / 1 | ok |
| `tools:wicker_screen` | Folding screen | Decor | Three woven leaves with bands of cloth. It parts a room or hides a corner. The dye vat can recolour the bands. | `tools/wicker_furniture` | 2. Wood, bone and leather | 0 / 1 | ok |
| `tools:workbench` | Workbench | Stations |  | `tools/workbench` | 1. Primitive tools | 1 / 238 | ok |
| `animals:roach` | Roach | Food | A small river fish. It's roasted on a campfire. | `animals/fish` | 1. Primitive tools | 2 / 11 | ok |
| `animals:pike` | Pike | Food | A predator of quiet backwaters. It's roasted on a campfire. | `animals/fish` | 1. Primitive tools | 2 / 4 | ok |
| `animals:salmon` | Salmon | Food | A fish of cold northern rivers. It's roasted on a campfire. | `animals/fish` | 1. Primitive tools | 2 / 4 | warnings: 1 |
| `animals:spawning_sockeye` | Sockeye in spawning dress | Food | A male of the salmon run in the mountain rivers: red, with a green head and a hooked jaw. The heaviest go on a trophy board. It's roasted on a campfire. | `animals/fish` | 1. Primitive tools | 2 / 4 | ok |
| `animals:roe_sockeye` | Sockeye with roe | Food | A female sockeye, full of red roe. Cut it up with a knife to take the roe out: the fish stays. | `animals/fish` | 1. Primitive tools | 2 / 3 | ok |
| `animals:spawning_atlantic` | Atlantic salmon in spawning dress | Food | A male of the salmon run in the rivers of the taiga: brown with dark and red spots, the biggest of the salmon. The heaviest go on a trophy board. It's roasted on a campfire. | `animals/fish` | 1. Primitive tools | 2 / 3 | ok |
| `animals:roe_atlantic` | Atlantic salmon with roe | Food | A female Atlantic salmon, full of red roe. Cut it up with a knife to take the roe out: the fish stays. | `animals/fish` | 1. Primitive tools | 2 / 3 | ok |
| `animals:spawning_pink` | Pink salmon in spawning dress | Food | A male of the salmon run in the rivers of the tundra, the peat bogs and the birch groves: small, with a high hump and pink sides. The heaviest go on a trophy board. It's roasted on a campfire. | `animals/fish` | 1. Primitive tools | 2 / 3 | warnings: 1 |
| `animals:roe_pink` | Pink salmon with roe | Food | A female pink salmon, full of red roe. Cut it up with a knife to take the roe out: the fish stays. | `animals/fish` | 1. Primitive tools | 2 / 3 | ok |
| `animals:salmon_roe` | Red roe | Food | The roe of a salmon caught on its run. Fresh, it spoils as soon as the fish does: salt it or make bait of it. | `animals/fish` | 1. Primitive tools | 2 / 3 | ok |
| `animals:cod` | Cod | Food | A sea fish of the cold coast. It's roasted on a campfire. | `animals/fish` | 1. Primitive tools | 2 / 3 | ok |
| `animals:parrotfish` | Parrotfish | Food | A bright fish of the warm sea. It's roasted on a campfire. | `animals/fish` | 1. Primitive tools | 2 / 3 | ok |
| `animals:catfish` | Catfish | Food | A big fish of warm swamps and rivers. It's roasted on a campfire. | `animals/fish` | 1. Primitive tools | 2 / 4 | ok |
| `animals:burbot` | Burbot | Food | A cold-water fish of the north that bites on winter nights. It's roasted on a campfire. | `animals/fish` | 1. Primitive tools | 2 / 3 | ok |
| `animals:tench` | Tench | Food | A slow golden-green fish of summer swamps and backwaters. It's roasted on a campfire. | `animals/fish` | 1. Primitive tools | 2 / 3 | ok |
| `animals:perch` | Perch | Food | A striped fish of rivers and lakes. It's roasted on a campfire. | `animals/fish` | 1. Primitive tools | 2 / 12 | ok |
| `animals:roasted_fish` | Roast fish | Food | Fish roasted on a campfire. Filling. | `animals/fish` | 1. Primitive tools | 1 / 1 | ok |
| `animals:trophy_board` | Trophy board | Decor | A wooden shield for the wall, for the pride of an angler or a hunter. Tap it with a fish in hand whose trophy is in your bag, or with a beast's trophy, to hang the largest one; a larger one takes its place. Tap it with an empty hand to see its card, hold it to take it down. | `animals/fish` | 1. Primitive tools | 1 / 2 | ok |
| `animals:cord_net` | Insect net | Tools | A light bag of cord on a hoop. Swing it at a butterfly to catch it; swept over tall grass, flowers or water it now and then finds a beetle, a grasshopper or a dragonfly. | `animals/insects` | 1. Primitive tools | 2 / 2 | ok |
| `animals:butterfly_white` | Cabbage white | Materials | A white butterfly with black wingtips, common over meadows and gardens. Let it go, or pin it in a case. | `animals/insects` | 1. Primitive tools | 1 / 2 | warnings: 1 |
| `animals:butterfly_yellow` | Brimstone | Materials | A lemon-yellow butterfly, one of the first in spring. Let it go, or pin it in a case. | `animals/insects` | 1. Primitive tools | 1 / 2 | warnings: 1 |
| `animals:butterfly_orange` | Small tortoiseshell | Materials | An orange butterfly with black blotches, fond of nettles and flowers. Let it go, or pin it in a case. | `animals/insects` | 1. Primitive tools | 1 / 3 | warnings: 1 |
| `animals:butterfly_blue` | Common blue | Materials | A small sky-blue butterfly of sunny meadows. Let it go, or pin it in a case. | `animals/insects` | 1. Primitive tools | 1 / 2 | warnings: 1 |
| `animals:butterfly_purple` | Purple emperor | Materials | A large dark purple butterfly with a white band, a rare find. Let it go, or pin it in a case. | `animals/insects` | 1. Primitive tools | 1 / 2 | warnings: 1 |
| `animals:ladybird` | Ladybird | Materials | A little red beetle with black spots, found in the grass from spring to autumn. | `animals/insects` | 1. Primitive tools | 1 / 1 | warnings: 1 |
| `animals:stag_beetle` | Stag beetle | Materials | A big beetle with antlers like a stag's. Rarely found in the grass in summer, by day or night. | `animals/insects` | 1. Primitive tools | 1 / 2 | warnings: 1 |
| `animals:rose_chafer` | Rose chafer | Materials | A shining green beetle that sits on flowers in spring and summer. | `animals/insects` | 1. Primitive tools | 1 / 1 | warnings: 1 |
| `animals:grasshopper` | Grasshopper | Materials | A green jumper of the tall grass, chirping in summer and autumn. | `animals/insects` | 1. Primitive tools | 1 / 1 | warnings: 1 |
| `animals:dragonfly` | Dragonfly | Materials | A quick blue flier over the water on summer days. | `animals/insects` | 1. Primitive tools | 1 / 1 | warnings: 1 |
| `animals:insect_case` | Insect case | Decor | A case for a wall with six places. Tap it with an insect in hand to pin it, or with a trophy of the hunt; tap a pinned one to see its card, hold it to take it back. | `animals/insects` | 1. Primitive tools | 1 / 1 | ok |
| `animals:insect_frame` | Insect frame | Decor | A small frame for a wall with one place. Tap it with an insect in hand to pin it, or with a trophy of the hunt; tap again to see its card, hold it to take it back. | `animals/insects` | 1. Primitive tools | 1 / 1 | ok |
| `materials:cut_stone` | Cut stone | Blocks | Even stone blocks for strong walls and floors. | `materials/cut_stone` | 1. Primitive tools | 1 / 13 | ok |
| `materials:paving` | Setts | Blocks | Small blocks of cut stone. Laid into the ground they make a paved road: walking on it is a quarter faster, and it never grows over. | `materials/cut_stone` | 1. Primitive tools | 1 / 3 | ok |
| `materials:whitewash` | Whitewashed stone | Blocks | Cut stone washed white with chalk: the walls of a lighthouse that is seen from afar. | `materials/cut_stone` | 1. Primitive tools | 1 / 2 | ok |
| `tools:banner_small` | Wall flag | Decor | A small cloth on a rod out of a wall. Tap it to paint your sign on it with dyes. It flies in the wind. | `tools/banner` | 2. Wood, bone and leather | 1 / 1 | warnings: 1 |
| `tools:banner` | Team banner | Decor | A cloth on a tall pole. Set it down on your own land and tap it to paint your sign on it with dyes. It flies in the wind: the stronger the wind, the harder it flaps. Your land shows on the map in your team's colour. | `tools/banner` | 2. Wood, bone and leather | 1 / 1 | warnings: 1 |
| `tools:banner_large` | Great banner | Decor | A large cloth on a very tall pole, seen from afar. Set it down on your own land and tap it to paint your sign on it with dyes. It flies in the wind. Your land shows on the map in your team's colour. | `tools/banner` | 2. Wood, bone and leather | 1 / 1 | warnings: 1 |
| `tools:big_chest` | Big chest | Furniture |  | `tools/big_chest` | 1. Primitive tools | 0 / 2 | ok |
| `tools:bloomery` | Bloomery | Stations |  | `tools/bloomery` | 5. Iron | 1 / 6 | ok |
| `tools:wooden_bow` | Wooden bow | Tools | Shoots arrows farthest of all. | `tools/bow` | 1. Primitive tools | 2 / 5 | ok |
| `tools:arrow` | Arrow | Materials | A shaft with a flint head. After a shot it can be picked up. | `tools/bow` | 1. Primitive tools | 0 / 14 | ok |
| `tools:carved_door_sun` | Carved door “Sun” | Construction | A door with a rising sun carved on it. A tap opens and closes it. Can be dyed: the carving stays pale. | `tools/carved_wood` | 1. Primitive tools | 0 / 1 | ok |
| `tools:carved_door_sun_2x2` | Carved door 2×2 “Sun” | Construction | A double door with a rising sun carved on its leaves, two cells wide and two high. A tap opens and closes it. Can be dyed: the carving stays pale. | `tools/carved_wood` | 1. Primitive tools | 0 / 1 | ok |
| `tools:carved_door_vine` | Carved door “Branch” | Construction | A door with a branch with leaves carved on it. A tap opens and closes it. Can be dyed: the carving stays pale. | `tools/carved_wood` | 1. Primitive tools | 0 / 1 | ok |
| `tools:carved_door_vine_2x2` | Carved door 2×2 “Branch” | Construction | A double door with a branch with leaves carved on its leaves, two cells wide and two high. A tap opens and closes it. Can be dyed: the carving stays pale. | `tools/carved_wood` | 1. Primitive tools | 0 / 1 | ok |
| `tools:carved_door_rhomb` | Carved door “Lozenges” | Construction | A door with rows of lozenges carved on it. A tap opens and closes it. Can be dyed: the carving stays pale. | `tools/carved_wood` | 1. Primitive tools | 0 / 1 | ok |
| `tools:carved_door_rhomb_2x2` | Carved door 2×2 “Lozenges” | Construction | A double door with rows of lozenges carved on its leaves, two cells wide and two high. A tap opens and closes it. Can be dyed: the carving stays pale. | `tools/carved_wood` | 1. Primitive tools | 0 / 1 | ok |
| `tools:carved_shutters_sun` | Carved shutters “Sun” | Decor | Shutters with a rising sun carved on them, for a window of any size. Hold them and tap a window to hang them outside it; a tap then shuts and opens them. Shut, they let no light through. Can be dyed: the carving stays pale. | `tools/carved_wood` | 1. Primitive tools | 0 / 1 | ok |
| `tools:carved_shutters_vine` | Carved shutters “Branch” | Decor | Shutters with a branch with leaves carved on them, for a window of any size. Hold them and tap a window to hang them outside it; a tap then shuts and opens them. Shut, they let no light through. Can be dyed: the carving stays pale. | `tools/carved_wood` | 1. Primitive tools | 0 / 1 | ok |
| `tools:carved_shutters_rhomb` | Carved shutters “Lozenges” | Decor | Shutters with rows of lozenges carved on them, for a window of any size. Hold them and tap a window to hang them outside it; a tap then shuts and opens them. Shut, they let no light through. Can be dyed: the carving stays pale. | `tools/carved_wood` | 1. Primitive tools | 0 / 1 | ok |
| `tools:cellar_bin` | Cellar bin | Furniture | A plank bin plastered with clay that holds the cold. Food in it keeps longer than in a chest, longest at the bottom of a deep cellar. | `tools/cellar_bin` | 1. Primitive tools | 0 / 2 | ok |
| `tools:chest` | Chest | Furniture |  | `tools/chest` | 1. Primitive tools | 0 / 8 | ok |
| `tools:travel_box` | Box for travellers | Furniture |  | `tools/chest` | 1. Primitive tools | 0 / 2 | ok |
| `tools:bandana` | Bandana | Clothes and bags | A kerchief tied over the head. | `tools/cloth_clothes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:hood` | Hood | Clothes and bags | A cloth hood that covers the head and the neck from wind. | `tools/cloth_clothes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:linen_shirt` | Linen shirt | Clothes and bags | A light shirt of woven cloth. | `tools/cloth_clothes` | 2. Wood, bone and leather | 1 / 2 | ok |
| `tools:kilt` | Kilt | Clothes and bags | A pleated cloth skirt to the knee, belted at the waist. | `tools/cloth_clothes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:linen_trousers` | Linen trousers | Clothes and bags | Light trousers of woven cloth. | `tools/cloth_clothes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:door` | Door | Construction | A plank door for an opening in a wall. A tap opens and closes it. | `tools/door` | 1. Primitive tools | 0 / 2 | ok |
| `tools:door_2x2` | Door 2×2 | Construction | A double plank door, two cells wide and two high. | `tools/door` | 1. Primitive tools | 0 / 1 | ok |
| `tools:door_2x3` | Door 2×3 | Construction | A tall double door, two cells wide and three high. | `tools/door` | 1. Primitive tools | 0 / 1 | ok |
| `tools:door_3x3` | Gate 3×3 | Construction | Big double plank gates for an opening in a wall, three cells wide and three high. | `tools/door` | 1. Primitive tools | 0 / 1 | ok |
| `tools:drying_rack` | Drying rack | Stations | A frame of branches. Hides are tanned and meat is dried on it by itself: no need to stand by, come back for it later. | `tools/drying_rack` | 2. Wood, bone and leather | 1 / 18 | ok |
| `animals:small_carcass` | Small carcass | Materials | A small animal or bird. Butchered by hand. | `animals/game` | 0. Survival without tools | 0 / 52 | ok |
| `animals:carcass` | Carcass | Materials | A big animal. It can be butchered only with a knife. | `animals/game` | 0. Survival without tools | 1 / 23 | ok |
| `animals:raw_meat` | Raw meat | Food | Edible, but roasted is more filling. | `animals/game` | 0. Survival without tools | 2 / 26 | ok |
| `animals:roasted_meat` | Roast meat | Food | Meat roasted on a campfire. Very filling. | `animals/game` | 0. Survival without tools | 1 / 7 | ok |
| `animals:hide` | Hide | Materials | An animal's raw hide. | `animals/game` | 0. Survival without tools | 0 / 18 | ok |
| `animals:bone` | Bone | Materials |  | `animals/game` | 0. Survival without tools | 0 / 16 | ok |
| `animals:fat` | Fat | Materials |  | `animals/game` | 1. Primitive tools | 0 / 11 | ok |
| `animals:jerky` | Jerky | Food | Meat dried on a drying rack. Light and filling, no fire needed. | `animals/game` | 2. Wood, bone and leather | 1 / 4 | ok |
| `animals:tooth` | Tooth | Materials | A big beast's tooth. Bored and strung, it makes a necklace. | `animals/game` | 1. Primitive tools | 0 / 3 | ok |
| `animals:bear_carcass` | Bear carcass | Materials | A whole bear. It is butchered with a knife and gives its hide. | `animals/bear` | 0. Survival without tools | 1 / 2 | ok |
| `animals:bear_hide` | Bear hide | Materials | Thick dark fur, whole with the head and the claws. One comes off each bear. | `animals/bear` | 1. Primitive tools | 0 / 2 | ok |
| `animals:bird_call` | Bird call | Materials | A small wooden pipe with the voice of a goose. Blow it when a wedge calls overhead: the flock turns and comes down on water or a meadow near you. | `animals/flocks` | 2. Wood, bone and leather | 1 / 1 | ok |
| `animals:goose_down` | Goose down | Materials | Soft and nearly weightless. It lies on the shore where geese have rested, and a warm jacket is stuffed with it. | `animals/flocks` | 0. Survival without tools | 0 / 4 | ok |
| `animals:goose_carcass` | Goose carcass | Materials | Pluck and butcher it by hand, or roast it whole with apples. | `animals/flocks` | 0. Survival without tools | 0 / 4 | ok |
| `animals:goose_with_apples` | Goose with apples | Food | A dish for a feast: a whole goose roasted with apples. One goose feeds four. | `animals/flocks` | 0. Survival without tools | 1 / 1 | ok |
| `animals:down_jacket` | Down jacket | Clothes and bags | As warm as a fur coat at a third of its weight, but rain and snow soak it fast. | `animals/flocks` | 2. Wood, bone and leather | 1 / 1 | ok |
| `animals:moose_lay` | Moose's bed | Decor | Moss and grass pressed flat by something very big. If there is a calf with the cow, go round. | `animals/moose` | 0. Survival without tools | 0 / 1 | ok |
| `animals:moose_carcass` | Moose's body | Materials | Butcher it with a knife: meat for many days and big hides. | `animals/moose` | 0. Survival without tools | 1 / 2 | ok |
| `animals:salted_meat` | Salted meat | Food | Raw meat rubbed with salt. It keeps for two months instead of two days: a store for winter and the long road. | `animals/salting` | 0. Survival without tools | 2 / 2 | ok |
| `animals:salted_fish` | Salted fish | Food | Fish rubbed with salt. It keeps for forty days instead of a day and a half. | `animals/salting` | 1. Primitive tools | 2 / 2 | ok |
| `animals:smokehouse` | Smokehouse | Stations | A board hut on a stone firebox. Light it and feed it fuel: while it smoulders, raw meat and fish hung inside are smoked by themselves: no need to stand by, come back for them later. | `animals/smoking` | 1. Primitive tools | 0 / 5 | ok |
| `animals:smoked_meat` | Smoked meat | Food | Meat smoked in a smokehouse. It never spoils and feeds better than jerky. | `animals/smoking` | 1. Primitive tools | 1 / 1 | ok |
| `animals:smoked_fish` | Smoked fish | Food | Fish smoked in a smokehouse. It never spoils: a store for winter. | `animals/smoking` | 1. Primitive tools | 1 / 2 | ok |
| `animals:live_pigling` | Piglet in your arms | Materials | A boar's young one, a pig to be. Let it out where it is going to live. | `animals/pig` | 0. Survival without tools | 0 / 2 | ok |
| `animals:pig_carcass` | Pig carcass | Materials | Much meat and lard. It is butchered with a knife. | `animals/pig` | 0. Survival without tools | 1 / 3 | ok |
| `animals:lard` | Lard | Food | Fresh lard of a pig. Fry in it, or salt or smoke it to keep. | `animals/pig` | 1. Primitive tools | 1 / 3 | ok |
| `animals:salted_lard` | Salted lard | Food | Lard in salt. Keeps for three months. | `animals/pig` | 1. Primitive tools | 1 / 1 | ok |
| `animals:smoked_lard` | Smoked lard | Food | Golden and smelling of smoke. Never spoils. | `animals/pig` | 1. Primitive tools | 0 / 1 | ok |
| `animals:truffle` | Truffle | Food | A black mushroom from under the ground. Only a pig can find it. | `animals/pig` | 0. Survival without tools | 2 / 4 | ok |
| `animals:truffle_roast` | Roast with truffle | Food | Meat stewed in its own juice with slices of truffle. Very filling. | `animals/pig` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `materials:bone_glue` | Bone glue | Materials | Glue boiled out of bones. Holds a composite bow together. | `materials/bone_glue` | 3. Pottery and early metalworking | 0 / 4 | ok |
| `materials:leather` | Leather | Materials | Tanned hide. It's sewn with a needle. | `materials/leather` | 2. Wood, bone and leather | 1 / 27 | ok |
| `materials:paper` | Paper | Materials | Sheets of fibre beaten wet and dried on a drying rack. Books are sewn from it. | `materials/paper` | 2. Wood, bone and leather | 1 / 8 | ok |
| `plants:dried_berries` | Dried berries | Food | A handful of berries dried on a rack. They never spoil: a sweet bite in winter or on the road. | `plants/dried_fruit` | 2. Wood, bone and leather | 1 / 1 | ok |
| `plants:dried_mushrooms` | Dried mushrooms | Food | Mushrooms dried on strings. Light, they never spoil and feed well. | `plants/dried_fruit` | 2. Wood, bone and leather | 1 / 1 | ok |
| `plants:pastila` | Pastila | Food | Apple mash dried into a thin sheet, sometimes with tart berries. Sweet, it never spoils. | `plants/dried_fruit` | 2. Wood, bone and leather | 0 / 2 | ok |
| `plants:nettle_leaves` | Nettle leaves | Materials |  | `plants/nettle` | 0. Survival without tools | 1 / 4 | ok |
| `plants:nettle_seeds` | Nettle seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/nettle` | 0. Survival without tools | 1 / 2 | ok |
| `plants:nettle_salve` | Nettle salve | Healing | Nettle boiled down in fat. Spread on wounds, it heals a great deal over a minute. | `plants/nettle` | 3. Pottery and early metalworking | 0 / 2 | ok |
| `plants:pear` | Pear | Food |  | `plants/pear` | 0. Survival without tools | 3 / 7 | ok |
| `plants:pear_seeds` | Pear seeds | Planting |  | `plants/pear` | 0. Survival without tools | 3 / 2 | ok |
| `plants:dried_pears` | Dried pears | Food | Pear halves dried on a rack, sweet and chewy. They never spoil. | `plants/pear` | 2. Wood, bone and leather | 1 / 1 | ok |
| `plants:plum` | Plums | Food |  | `plants/plum` | 0. Survival without tools | 3 / 7 | ok |
| `plants:plum_pit` | Plum pit | Planting |  | `plants/plum` | 0. Survival without tools | 3 / 2 | ok |
| `plants:prunes` | Prunes | Food | Plums dried on a rack until black and wrinkled. They never spoil and are good for the stomach. | `plants/plum` | 2. Wood, bone and leather | 1 / 1 | ok |
| `plants:puffball` | Puffball | Food |  | `plants/puffball` | 0. Survival without tools | 2 / 6 | ok |
| `plants:puffball_seeds` | Puffball spores | Planting | Fine dust. Sow it on a bed or on the ground in the shade of trees. | `plants/puffball` | 0. Survival without tools | 1 / 2 | ok |
| `plants:puffball_powder` | Puffball powder | Healing | The dried puffball crumbled to brown dust. Sprinkled on a wound it stops the blood: heals at once, more than a bandage. | `plants/puffball` | 2. Wood, bone and leather | 0 / 1 | ok |
| `plants:sundew` | Sundew leaves | Materials | Sticky with dew that never dries; boiled down they make glue. | `plants/sundew` | 0. Survival without tools | 0 / 3 | ok |
| `plants:sundew_seeds` | Sundew seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/sundew` | 0. Survival without tools | 1 / 2 | ok |
| `resources:driftwood` | Driftwood | Materials | A bough the sea brought ashore, bleached grey by salt and sun. Dry: it burns longer than a branch, and an axe splits a plank out of it. | `resources/flotsam` | 0. Survival without tools | 0 / 4 | ok |
| `resources:seaweed` | Seaweed | Food | A wet tangle the storm threw out. Salty, but it can be eaten; it spoils fast, dried on the rack it keeps. | `resources/flotsam` | 0. Survival without tools | 2 / 4 | ok |
| `resources:dried_seaweed` | Dried seaweed | Food | Crisp dark sheets dried on the rack. They keep long and fill more than fresh. | `resources/flotsam` | 2. Wood, bone and leather | 1 / 1 | ok |
| `plants:compost_bin` | Compost bin | Stations | A box of planks with gaps for the air: rot, seaweed and cut grass thrown into it rot down into compost by themselves: come back for it later. | `plants/compost` | 1. Primitive tools | 0 / 6 | ok |
| `plants:compost` | Compost | Materials | Dark, crumbly fertiliser. Put on a bed, it makes the crop grow half as fast again until it is reaped. | `plants/compost` | 1. Primitive tools | 0 / 12 | ok |
| `animals:manure` | Manure | Materials | Piles up at night beside the coop where hens sleep. Put on a bed, it makes the crop grow a quarter faster until it is reaped. The compost bin turns it into compost, which does more. | `animals/manure` | 0. Survival without tools | 0 / 24 | ok |
| `plants:weeds` | Weeds | Materials | Weeds pulled from a bed, roots and all. They rot down into compost in the compost bin or can be twisted into fibre. | `plants/weeds` | 0. Survival without tools | 1 / 5 | ok |
| `tools:bear_cloak` | Bear cloak | Clothes and bags | The warmest thing there is, sewn of two bears' hides. The bear's head goes over your own as a hood; put a hat on and it is down. The thick fur keeps off some of the rain and snow. | `tools/bear_cloak` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:grass_mat` | Grass bedding | Furniture | An armful of dry grass tied with cord. Sleeping on it is better than on bare ground. | `tools/bedding` | 1. Primitive tools | 0 / 3 | ok |
| `tools:fur_bedroll` | Fur sleeping bag | Furniture | Hides sewn into a bag. You sleep twice as fast in it. | `tools/bedding` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:game_table` | Game table | Decor | A table with a board of light and dark squares and its pieces. Two players play chess or draughts at it, others may watch. | `tools/board_games` | 1. Primitive tools | 0 / 1 | ok |
| `tools:game_board` | Game board | Decor | A board with pieces for chess and draughts, played by two. Hold it and touch a table to lay it there. | `tools/board_games` | 1. Primitive tools | 0 / 1 | ok |
| `tools:card_table` | Card table | Decor | A large table covered with green cloth, with a pack of cards on it. Two to six play durak or poker at it, anyone may look on. | `tools/board_games` | 2. Wood, bone and leather | 0 / 1 | ok |
| `tools:card_deck` | Pack of cards | Decor | Playing cards for two to six: durak and poker. Hold them and touch a table to lay them on it. | `tools/board_games` | 2. Wood, bone and leather | 0 / 1 | ok |
| `tools:blank_book` | Blank book | Materials | Write a recipe, a story or a map in it, then put it on a bookcase for others to read. | `tools/books` | 2. Wood, bone and leather | 2 / 1 | warnings: 1 |
| `tools:book` | Book | Materials | A book written by hand. Whoever holds it can write on in it; its writer can remove others' text. On a bookcase anyone nearby can read it. | `tools/books` | 2. Wood, bone and leather | 1 / 2 | warnings: 1 |
| `tools:cache_box` | Treasure chest | Furniture | A little chest for a treasure of your own. Put things in it and bury it from the bag where you stand: you get a map of the place. Whoever digs there first finds it. | `tools/cache` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:cache_map` | Treasure map | Materials | A map of a treasure somebody buried, with a red cross and a hint. While it is in the bag, the cross shows on the minimap: dig there with a shovel. Give it away, leave it in a chest or send it in a bottle. | `tools/cache` | 2. Wood, bone and leather | 0 / 1 | warnings: 1 |
| `tools:tallow_candle` | Tallow candle | Light | A wick in fat. Gives less light than a torch, but burns longer. | `tools/candle` | 1. Primitive tools | 0 / 11 | ok |
| `plants:pumpkin_seeds` | Pumpkin seeds | Planting | Flat pale seeds of the wild pumpkin. Sow them on a bed in spring. | `plants/pumpkin` | 0. Survival without tools | 1 / 4 | ok |
| `plants:pumpkin` | Pumpkin | Food | A big heavy orange pumpkin. Keeps all winter; baked by the fire it feeds more. | `plants/pumpkin` | 0. Survival without tools | 2 / 9 | ok |
| `plants:baked_pumpkin` | Baked pumpkin | Food | A sweet soft slice baked by the fire. Warms a little. | `plants/pumpkin` | 0. Survival without tools | 1 / 4 | ok |
| `plants:pumpkin_lantern` | Pumpkin lantern | Light | A hollow pumpkin with a face cut in it and a candle inside. Its face glows in the autumn dark until the candle burns down. | `plants/pumpkin` | 1. Primitive tools | 1 / 2 | ok |
| `plants:pumpkin_lantern_empty` | Empty pumpkin lantern | Light | A carved pumpkin whose candle has burned down. Put a new tallow candle in it to light it again. | `plants/pumpkin` | 1. Primitive tools | 2 / 1 | ok |
| `plants:pumpkin_scarecrow` | Pumpkin scarecrow | Decor | A scarecrow with a carved pumpkin for a head. Crows will not land on the ripe beds within 8 cells of it and fly off from it. | `plants/pumpkin` | 2. Wood, bone and leather | 0 / 2 | warnings: 1 |
| `tools:canvas_backpack` | Canvas backpack | Clothes and bags | A cloth backpack with leather straps and a flap. Worn on the back, it gives 24 more slots. | `tools/canvas_backpack` | 2. Wood, bone and leather | 0 / 1 | ok |
| `tools:composite_bow` | Composite bow | Tools | A wooden bow reinforced with bone and wrapped in leather. Shoots farther and harder. | `tools/composite_bow` | 3. Pottery and early metalworking | 2 / 1 | ok |
| `tools:figurine_hare` | Carved hare | Decor | A little hare carved of lime wood, its long ears laid back. Hold it and touch a table or a figurine shelf to stand it there. | `tools/figurines` | 1. Primitive tools | 0 / 2 | ok |
| `tools:figurine_duck` | Carved duck | Decor | A plump wooden duck with a burnt-in eye. Hold it and touch a table or a figurine shelf to stand it there. | `tools/figurines` | 1. Primitive tools | 0 / 2 | ok |
| `tools:figurine_horse` | Carved horse | Decor | A wooden horse with a dark mane, like an old toy. Hold it and touch a table or a figurine shelf to stand it there. | `tools/figurines` | 1. Primitive tools | 0 / 2 | ok |
| `tools:figurine_person` | Carved figure | Decor | A small carved person in a belted shirt. Hold it and touch a table or a figurine shelf to stand it there. | `tools/figurines` | 1. Primitive tools | 0 / 2 | ok |
| `tools:figurine_fox` | Carved fox | Decor | A wooden fox with a bushy tail. Hold it and touch a table or a figurine shelf to stand it there. | `tools/figurines` | 1. Primitive tools | 0 / 2 | ok |
| `tools:figurine_deer` | Carved deer | Decor | A wooden deer with branching antlers. Hold it and touch a table or a figurine shelf to stand it there. | `tools/figurines` | 1. Primitive tools | 0 / 2 | ok |
| `tools:figurine_bear` | Carved bear | Decor | A heavy wooden bear, the hardest of the figurines to carve. Hold it and touch a table or a figurine shelf to stand it there. | `tools/figurines` | 1. Primitive tools | 0 / 2 | ok |
| `tools:figurine_shelf` | Figurine shelf | Furniture | A small open shelf of planks with three boards. Hold a figurine or another small thing and touch the shelf to stand it there. | `tools/figurines` | 1. Primitive tools | 0 / 1 | ok |
| `tools:fireplace` | Fireplace | Stations | A brick hearth for the house. Warms like a campfire, burns fuel, and you can cook on it. | `tools/fireplace`; patches: `plants/dyes` | 3. Pottery and early metalworking | 2 / 1 | ok |
| `tools:floating_lantern` | Floating lantern | Light | A candle in a cloth shade on a little raft of bark. Set it down on open water on a summer evening: it floats, glowing, until the candle burns down. | `tools/floating_lantern` | 2. Wood, bone and leather | 0 / 1 | ok |
| `tools:forge` | Forge | Stations |  | `tools/forge` | 3. Pottery and early metalworking | 1 / 14 | ok |
| `materials:glass` | Glass | Materials | Cloudy green glass from sand. Goes into a lantern. | `materials/glass` | 3. Pottery and early metalworking | 0 / 19 | ok |
| `materials:iron_ore` | Iron ore | Materials | A heavy rusty-brown ore. A bronze pickaxe mines it. | `materials/iron` | 4. Bronze | 0 / 2 | ok |
| `materials:iron_bloom` | Bloom | Materials | A porous lump of iron and slag from a bloomery. The forge turns it into two ingots. | `materials/iron` | 5. Iron | 1 / 2 | ok |
| `materials:iron_bar` | Iron ingot | Materials | A dark, strong metal. It makes the anvil and iron tools. | `materials/iron` | 5. Iron | 1 / 38 | ok |
| `materials:rustwort` | Rustwort | Materials |  | `materials/iron` | 0. Survival without tools | 1 / 3 | ok |
| `materials:rustwort_seeds` | Rustwort seeds | Planting | Small seeds. Sown on a bed or right on the grass in spring, they grow anywhere: only the wild plant tells of ore. | `materials/iron` | 0. Survival without tools | 1 / 2 | ok |
| `animals:packs` | Packs | Materials | Put them on your tame grown donkey, and it carries 24 slots of your things. They fit a saddled horse or camel too. | `animals/donkey` | 2. Wood, bone and leather | 0 / 1 | warnings: 1 |
| `animals:cart` | Cart | Materials | Put your tame grown donkey or horse to it: it holds 40 slots of things, and you can ride on it. A laden cart goes slower. | `animals/donkey` | 5. Iron | 0 / 2 | warnings: 1 |
| `animals:saddle` | Saddle | Materials | Put it on your tame grown horse or camel, and you can ride it. | `animals/horse` | 5. Iron | 0 / 2 | warnings: 1 |
| `animals:saddlebags` | Saddlebags | Materials | Put them on a saddled horse or camel, and it carries 16 slots of your things. A laden animal gallops slower. | `animals/horse` | 2. Wood, bone and leather | 0 / 1 | warnings: 1 |
| `materials:steel_bar` | Steel ingot | Materials | Iron soaked with carbon: harder and springier. Steel makes the best tools. | `materials/steel` | 6. Steel | 1 / 30 | ok |
| `materials:tin_ore` | Tin ore | Materials | A dark heavy ore with light grains. A copper pickaxe mines it. | `materials/tin` | 3. Pottery and early metalworking | 0 / 2 | ok |
| `materials:tin_bar` | Tin ingot | Materials | A soft silvery metal. With copper it makes bronze. | `materials/tin` | 3. Pottery and early metalworking | 0 / 2 | ok |
| `materials:tinwort` | Tinwort | Materials |  | `materials/tin` | 0. Survival without tools | 1 / 3 | ok |
| `materials:tinwort_seeds` | Tinwort seeds | Planting | Small seeds. Sown on a bed or right on the grass in spring, they grow anywhere: only the wild plant tells of ore. | `materials/tin` | 0. Survival without tools | 1 / 2 | ok |
| `resources:message_bottle` | Bottle with a message | Materials | A corked bottle the sea brought ashore, a rolled note inside. Open it in the bag. | `resources/bottle` | 0. Survival without tools | 4 / 4 | warnings: 1 |
| `resources:glass_bottle` | Glass bottle | Materials | An empty green bottle. Take it in the hand and touch fresh water to fill it. | `resources/bottle` | 0. Survival without tools | 1 / 7 | ok |
| `resources:glass_bottle_full` | Bottle of water | Materials | Fresh water to drink on the way. | `resources/bottle` | 0. Survival without tools | 1 / 1 | ok |
| `resources:traveller_note` | Traveller's note | Materials | A note from a traveller who walked here long ago. Read it in the bag. | `resources/bottle` | 0. Survival without tools | 0 / 1 | warnings: 1 |
| `resources:sea_tune` | Sheet of notes | Materials | A sheet of notes from a bottle, a tune someone wrote far away. Read it in the bag to hear it and save it to your melodies. | `resources/bottle` | 0. Survival without tools | 0 / 1 | warnings: 1 |
| `resources:treasure_map` | Piece of a map | Materials | A torn piece of an old map with a red cross on it. While it is in the bag, the cross shows on the minimap: dig there with a shovel. | `resources/bottle` | 0. Survival without tools | 1 / 1 | warnings: 1 |
| `resources:treasure_box` | Traveller's chest | Furniture | A little old chest a traveller buried long ago. Set it down to keep things in it. | `resources/bottle` | 0. Survival without tools | 12 / 2 | ok |
| `resources:post_bottle` | Bottle for a message | Materials | An empty bottle with a cork. Drag a written note into it, and one small thing if you like, then throw it into the sea from the bag. Some day a storm will bring it to the shore of someone you may never meet. | `resources/bottle` | 0. Survival without tools | 1 / 2 | warnings: 1 |
| `resources:sealed_bottle` | Bottle with a message | Materials | A corked bottle the sea brought ashore, a rolled note inside. Open it in the bag. | `resources/bottle` | 0. Survival without tools | 1 / 2 | warnings: 1 |
| `tools:anvil` | Anvil | Stations |  | `tools/anvil` | 5. Iron | 1 / 56 | ok |
| `materials:gold_ore` | Gold ore | Materials | Quartz with yellow veins of gold. A bronze pickaxe mines it. | `materials/gold` | 4. Bronze | 0 / 2 | ok |
| `materials:gold_bar` | Gold ingot | Materials | A heavy, soft yellow metal. Ingots are put together into gold blocks. | `materials/gold` | 3. Pottery and early metalworking | 0 / 10 | ok |
| `materials:gold_block` | Gold block | Blocks | A shiny yellow block for buildings. | `materials/gold` | 5. Iron | 1 / 2 | ok |
| `materials:goldbloom` | Goldbloom | Materials |  | `materials/gold` | 0. Survival without tools | 1 / 3 | ok |
| `materials:goldbloom_seeds` | Goldbloom seeds | Planting | Small seeds. Sown on a bed or right on the grass in spring, they grow anywhere: only the wild plant tells of ore. | `materials/gold` | 0. Survival without tools | 1 / 2 | ok |
| `materials:platinum_ore` | Platinum ore | Materials | A dark heavy rock with grey grains of platinum. A bronze pickaxe mines it. | `materials/platinum` | 4. Bronze | 0 / 2 | ok |
| `materials:platinum_bar` | Platinum ingot | Materials | A heavy metal that is hard to melt: the forge smelts it long, with double charcoal. Ingots are put together into platinum blocks. | `materials/platinum` | 4. Bronze | 0 / 2 | ok |
| `materials:platinum_block` | Platinum block | Blocks | A heavy grey-white block for buildings. | `materials/platinum` | 5. Iron | 1 / 2 | ok |
| `materials:silver_ore` | Silver ore | Materials | A grey rock with white specks of native silver. A bronze pickaxe mines it. | `materials/silver` | 4. Bronze | 0 / 2 | ok |
| `materials:silver_bar` | Silver ingot | Materials | A soft white metal. Ingots are put together into silver blocks. | `materials/silver` | 4. Bronze | 0 / 10 | ok |
| `materials:silver_block` | Silver block | Blocks | A smooth light metal block for buildings. | `materials/silver` | 5. Iron | 1 / 2 | ok |
| `materials:silverweed` | Silverweed | Materials |  | `materials/silver` | 0. Survival without tools | 1 / 3 | ok |
| `materials:silverweed_seeds` | Silverweed seeds | Planting | Small seeds. Sown on a bed or right on the grass in spring, they grow anywhere: only the wild plant tells of ore. | `materials/silver` | 0. Survival without tools | 1 / 2 | ok |
| `tools:bellows` | Bellows | Stations | Two boards with pleated leather between them. Set down beside a forge or a bloomery, they blow into its fire: smelting goes one and a half times faster and the charcoal lasts longer. | `tools/bellows` | 3. Pottery and early metalworking | 3 / 2 | ok |
| `tools:turquoise_beads` | Turquoise beads | Clothes and bags | Turquoise bored through and strung on a cord. In the dark they glow faintly round you. | `tools/gems` | 5. Iron | 0 / 1 | ok |
| `tools:amethyst_pendant` | Amethyst pendant | Clothes and bags | A cave amethyst set in silver on a cord. In the dark it glows faintly round you. | `tools/gems` | 5. Iron | 0 / 1 | ok |
| `tools:topaz_bracelet` | Topaz bracelet | Clothes and bags | A gold bracelet with a cave topaz. In the dark it glows faintly round you. | `tools/gems` | 5. Iron | 0 / 1 | ok |
| `tools:emerald_ring` | Emerald ring | Clothes and bags | A gold ring with a large emerald. In the dark it glows faintly round you. | `tools/gems` | 5. Iron | 0 / 1 | ok |
| `tools:ruby_diadem` | Ruby diadem | Clothes and bags | A gold diadem with rubies, worn on the head. In the dark it glows faintly round you. | `tools/gems` | 6. Steel | 0 / 1 | ok |
| `tools:glow_lamp` | Mushroom lamp | Light | Glowing mushrooms in a glass jar. A dim cold light with no fire: no wind or rain puts it out, but it fades as the mushrooms wither. | `tools/glow_lamp` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:glow_lamp_empty` | Glass jar | Materials | A glass jar with a cord to carry it by. Fill it with glowing mushrooms, or catch fireflies into it on a summer night by the water. | `tools/glow_lamp`; patches: `tools/firefly_jar` | 3. Pottery and early metalworking | 1 / 4 | ok |
| `tools:firefly_jar` | Fireflies in a jar | Light | Fireflies caught on a summer night by the water. They glow a soft blinking light for two or three nights, then fly away, leaving the jar empty. | `tools/firefly_jar` | 3. Pottery and early metalworking | 1 / 3 | ok |
| `tools:gold_pan` | Gold pan | Tools | A wide shallow bowl carved of wood. Hold it facing a river and wash the sand of its bed: now and then grains of gold are left at the bottom. Rivers in the hills are richer than those near the sea, and a stretch of river runs out of gold for the day after a few grains. | `tools/gold_pan` | 1. Primitive tools | 6 / 4 | ok |
| `tools:copper_gold_pan` | Copper gold pan | Tools | A wide shallow pan beaten of copper. It washes river sand for gold like the wooden one, a little quicker, and wears out far slower. | `tools/gold_pan` | 5. Iron | 6 / 1 | ok |
| `tools:gold_grain` | Grains of gold | Materials | Tiny lumps of gold washed out of river sand. Six of them melt into a gold bar in the forge. | `tools/gold_pan` | 1. Primitive tools | 1 / 6 | ok |
| `tools:grapple` | Rope with a grappling hook | Tools | A copper hook on a long cord. Take it in hand and tap a cliff up to 4 cells high: the hook catches on the edge and you climb the rope like a ladder. From the top, tap the edge to climb down. The rope stays hanging until you tap it to take it back. | `tools/grapple` | 3. Pottery and early metalworking | 1 / 4 | ok |
| `tools:greenhouse` | Greenhouse | Stations | Glass panes in a plank frame, set down over beds. Crops under it grow a little faster in the warm seasons and in winter too, at half their pace. No rain gets in: water the beds yourself. | `tools/greenhouse` | 3. Pottery and early metalworking | 0 / 2 | warnings: 1 |
| `tools:hatch` | Hatch | Construction | A plank lid for a hole in a floor or ceiling. A tap opens and closes it. | `tools/hatch` | 1. Primitive tools | 0 / 2 | ok |
| `tools:hatch_2x2` | Hatch 2×2 | Construction | A wide plank lid for a hole in the floor, two cells wide and two deep. | `tools/hatch` | 1. Primitive tools | 0 / 1 | ok |
| `tools:fur_hat` | Fur hat | Clothes and bags | A hat of hide, fur inside. Keeps the head warm in the frost. | `tools/hide_clothes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:fur_coat` | Fur coat | Clothes and bags | A long hide garment, fur inside. A winter night is no danger in it. | `tools/hide_clothes` | 2. Wood, bone and leather | 1 / 2 | ok |
| `tools:leather_trousers` | Leather trousers | Clothes and bags | Trousers of tanned leather. The wind doesn't blow through them. | `tools/hide_clothes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:fur_boots` | Fur boots | Clothes and bags | High boots of hide on a leather sole. | `tools/hide_clothes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:leather_hat` | Leather hat | Clothes and bags | A round leather hat with a band and a short brim. | `tools/hide_clothes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:leather_vest` | Leather vest | Clothes and bags | A sleeveless leather vest laced down the front. | `tools/hide_clothes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:apron` | Leather apron | Clothes and bags | A leather apron tied at the waist: for the forge, the workbench and the kitchen. | `tools/hide_clothes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:sandals` | Sandals | Clothes and bags | Leather soles tied to the feet with straps. | `tools/hide_clothes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:moccasins` | Moccasins | Clothes and bags | Soft leather shoes sewn in one piece. | `tools/hide_clothes` | 2. Wood, bone and leather | 1 / 2 | ok |
| `tools:high_boots` | High boots | Clothes and bags | Tall leather boots up the shin. | `tools/hide_clothes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:stone_hoe` | Stone hoe | Tools | Tills grass and earth into a bed for sowing. | `tools/hoe` | 1. Primitive tools | 2 / 4 | ok |
| `tools:copper_hoe` | Copper hoe | Tools | Tills two cells per swing. | `tools/hoe` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:iron_hoe` | Iron hoe | Tools | Tills three cells per swing. | `tools/hoe` | 5. Iron | 1 / 1 | ok |
| `tools:ice_lantern` | Ice lantern | Light | A candle inside a block of blue ice: the wind does not reach it, and it burns twice as long. The ice does not melt; only the candle is changed. | `tools/ice_carving` | 1. Primitive tools | 1 / 2 | ok |
| `tools:ice_lantern_empty` | Empty ice lantern | Light | The candle in it has burnt out. Put in a tallow candle and it shines again. | `tools/ice_carving` | 1. Primitive tools | 2 / 1 | ok |
| `tools:ice_swan` | Ice swan | Furniture | A swan of blue ice for the yard. It does not melt even in summer. | `tools/ice_carving` | 1. Primitive tools | 0 / 1 | ok |
| `tools:ice_mammoth` | Ice mammoth | Furniture | A mammoth of blue ice for the yard, tusks and all. It does not melt even in summer. | `tools/ice_carving` | 1. Primitive tools | 0 / 1 | ok |
| `tools:ice_deer` | Ice deer | Furniture | A deer of blue ice for the yard, its antlers spread. It does not melt even in summer. | `tools/ice_carving` | 1. Primitive tools | 0 / 1 | ok |
| `tools:berry_ice` | Berry ice | Food | Berries frozen in a piece of ice: food and drink at once, and relief in the heat of a desert. Never spoils. In the cold better left alone. | `tools/ice_carving` | 1. Primitive tools | 0 / 1 | ok |
| `tools:ice_pick` | Ice pick | Tools | A heavy pole with a stone chisel. A few blows cut a hole in the ice to fish through. | `tools/ice_fishing` | 1. Primitive tools | 1 / 3 | ok |
| `tools:ice_auger` | Ice auger | Tools | A copper screw on a crank. Drills a hole in the ice twice as fast as an ice pick. | `tools/ice_fishing` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:winter_rod` | Winter rod | Tools | A short rod with a little reel. Cast it into a hole close by: fish come to it twice as often. | `tools/ice_fishing` | 1. Primitive tools | 2 / 1 | ok |
| `tools:ivory_mammoth` | Ivory mammoth | Decor | A little shaggy mammoth. Take it in your hand and tap a table or the figurines' shelf to stand it there. | `tools/ivory` | 5. Iron | 0 / 1 | ok |
| `tools:ivory_seal` | Ivory seal | Decor | A seal with its head up, polished smooth. Take it in your hand and tap a table or the figurines' shelf to stand it there. | `tools/ivory` | 5. Iron | 0 / 1 | ok |
| `tools:ivory_owl` | Ivory owl | Decor | A round-eyed owl of the far north. Take it in your hand and tap a table or the figurines' shelf to stand it there. | `tools/ivory` | 5. Iron | 0 / 1 | ok |
| `tools:tusk_arch` | Tusk arch | Furniture | Two tusks set in stones, their tips tied over the way. Put it up before a gate or a house: one walks under it. | `tools/ivory` | 5. Iron | 0 / 1 | ok |
| `tools:ivory_axe` | Ivory-handled axe | Tools | As strong as a steel axe and serves twice as long: a handle of mammoth ivory neither cracks nor works loose. | `tools/ivory` | 6. Steel | 1 / 1 | ok |
| `tools:ivory_pickaxe` | Ivory-handled pickaxe | Tools | As strong as a steel pickaxe and serves twice as long: a handle of mammoth ivory neither cracks nor works loose. | `tools/ivory` | 6. Steel | 1 / 1 | ok |
| `tools:ivory_shovel` | Ivory-handled shovel | Tools | As strong as a steel shovel and serves twice as long: a handle of mammoth ivory neither cracks nor works loose. | `tools/ivory` | 6. Steel | 1 / 1 | ok |
| `tools:ivory_knife` | Ivory-handled knife | Tools | As strong as a steel knife and serves twice as long: a handle of mammoth ivory neither cracks nor works loose. | `tools/ivory` | 6. Steel | 1 / 1 | ok |
| `tools:ivory_sword` | Ivory-handled sword | Tools | As strong as a steel sword and serves twice as long: a handle of mammoth ivory neither cracks nor works loose. | `tools/ivory` | 6. Steel | 1 / 1 | ok |
| `tools:ivory_flute` | Ivory flute | Music | Its voice is softer and deeper than a pipe's. Hold it and choose «Play»: play by ear or one of your melodies; everyone near hears it. | `tools/ivory` | 5. Iron | 0 / 1 | ok |
| `tools:shell_beads` | Shell beads | Clothes and bags | Seashells strung on a cord. Worn on the neck for beauty. | `tools/jewellery` | 1. Primitive tools | 0 / 1 | warnings: 1 |
| `tools:tooth_necklace` | Tooth necklace | Clothes and bags | A string of beasts' teeth: a hunter's pride. | `tools/jewellery` | 1. Primitive tools | 0 / 1 | ok |
| `tools:bone_amulet` | Bone amulet | Clothes and bags | A carved bone on a cord. | `tools/jewellery` | 1. Primitive tools | 0 / 1 | ok |
| `tools:bracelet` | Braided bracelet | Clothes and bags | A bracelet braided of cord, worn on both wrists. | `tools/jewellery` | 1. Primitive tools | 0 / 1 | warnings: 1 |
| `tools:copper_ring` | Copper ring | Clothes and bags | A ring beaten out of copper. | `tools/jewellery` | 3. Pottery and early metalworking | 0 / 1 | warnings: 1 |
| `tools:hair_feather` | Feather ornament | Clothes and bags | A bird's feather tied to a cord, worn stuck in the hair. | `tools/jewellery` | 1. Primitive tools | 0 / 1 | ok |
| `tools:kiln` | Kiln | Stations |  | `tools/kiln` | 3. Pottery and early metalworking | 1 / 21 | ok |
| `materials:tar` | Tar | Materials | Thick black tar from logs. Burns long and bright, glues things. | `materials/tar` | 3. Pottery and early metalworking | 0 / 11 | ok |
| `tools:raft` | Raft | Tools | Logs tied with cord. Take it in hand and press the action by the water to launch it and get on. | `tools/boats` | 1. Primitive tools | 1 / 3 | ok |
| `tools:boat` | Rowing boat | Tools | A light tarred boat of planks with a pair of oars. Faster than a raft. | `tools/boats` | 3. Pottery and early metalworking | 1 / 4 | ok |
| `tools:drip_barrel` | Drip barrel | Stations | A barrel on a stand with tarred pipes. Once a day it waters the planted beds within two cells of it. Rain fills it, or pour in a bucket or a watering can. | `tools/drip_barrel` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:fire_arrow` | Fire arrow | Materials | A tarred rag round the head takes light as the bow is drawn: hold these in the other hand, by the bow. It lights the dark, sets dry grass and trees on fire and lights campfires from afar. | `tools/fire_arrow` | 3. Pottery and early metalworking | 2 / 1 | warnings: 1 |
| `tools:small_fishing_net` | Small fishing net | Tools | A round net of cord with pebbles along its rim. Throw it onto the water from the shore or a boat over a shoal: it falls open three cells across and brings in a fish or two at once. | `tools/fishing_net` | 1. Primitive tools | 1 / 1 | ok |
| `tools:fishing_net` | Fishing net | Tools | A net of bleached linen, four cells across: it covers half a shoal. | `tools/fishing_net` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:big_fishing_net` | Big fishing net | Tools | A heavy net soaked in tar, five cells across: it covers a whole shoal and lasts long. | `tools/fishing_net` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:kite` | Kite | Tools | Cloth on a cross of sticks, with a tail of bows. Take it in hand outdoors and tap to launch it: it flies downwind, the higher the stronger the wind. In still air it falls. | `tools/kite` | 2. Wood, bone and leather | 1 / 2 | warnings: 1 |
| `tools:lantern` | Lantern | Light | Glass in a copper frame with tar burning inside. Shines farther than a torch and burns much longer. | `tools/lantern` | 3. Pottery and early metalworking | 1 / 3 | ok |
| `tools:lantern_empty` | Empty lantern | Light | A lantern with its tar burned out. Refill it with tar or fat and it shines again. | `tools/lantern` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:leather_bag` | Leather bag | Clothes and bags | A bag sewn of leather with a shoulder strap. Worn on the back, it gives 16 more slots. | `tools/leather_bag` | 2. Wood, bone and leather | 0 / 2 | ok |
| `tools:leather_sling` | Leather sling | Tools | Leather straps and a pouch. Throws pebbles farther and harder than the cord one. | `tools/leather_sling` | 2. Wood, bone and leather | 2 / 1 | ok |
| `tools:bone_leister` | Fish spear | Tools | Three bone points on a long shaft. It strikes close by: wade into the shallows and strike the outlined fish, even as it leaps. Salmon on their run crowd past and mind no one; any other fish is scared off by quick steps, so walk up to it quietly. | `tools/leister` | 1. Primitive tools | 2 / 1 | ok |
| `tools:long_rope` | Long rope | Tools | A rope with an iron hook, up to 16 cells long. Stand at the edge of a cliff, take it in hand and tap the edge: it hangs down and you can slide to the bottom. It cannot be thrown up. It stays hanging until you tap it to take it back. | `tools/long_rope` | 5. Iron | 1 / 1 | ok |
| `tools:loom` | Loom | Stations |  | `tools/loom` | 2. Wood, bone and leather | 1 / 11 | ok |
| `tools:table` | Table | Furniture | A plank table on four legs, two cells long. | `tools/furniture` | 1. Primitive tools | 0 / 2 | ok |
| `tools:stool` | Stool | Furniture | Sit nearby — strength comes back twice as fast. | `tools/furniture` | 1. Primitive tools | 0 / 3 | ok |
| `tools:wooden_bed` | Bed | Furniture | A wooden bed with a canvas mattress. Sleep on it restores more than any bedding. | `tools/furniture` | 2. Wood, bone and leather | 0 / 2 | ok |
| `tools:cupboard` | Cupboard | Furniture | A tall plank cupboard; holds more than a chest. | `tools/furniture` | 1. Primitive tools | 0 / 1 | ok |
| `tools:wide_cupboard` | Wide cupboard | Furniture | A cupboard two cells wide and two high, with four doors. Holds more than a big chest. | `tools/furniture` | 1. Primitive tools | 0 / 1 | ok |
| `tools:barrel` | Barrel | Furniture | A hooped barrel. Food in it spoils half as fast. | `tools/furniture` | 1. Primitive tools | 0 / 2 | ok |
| `tools:rug` | Rug | Decor | A woven floor rug, two cells by two. Tap it to weave in your own pattern of 16 by 16 points with dyes. Tap the side of a wall with it in the build mode to hang it there. | `tools/furniture` | 2. Wood, bone and leather | 1 / 2 | ok |
| `tools:rug_hung` | Rug | Decor | A woven floor rug, two cells by two. Tap it to weave in your own pattern of 16 by 16 points with dyes. Tap the side of a wall with it in the build mode to hang it there. | `tools/furniture` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:pillow` | Pillow | Furniture | A soft floor cushion stuffed with feathers. Put it down and sit on it: strength comes back twice as fast. A dye vat gives it another colour. | `tools/furniture` | 2. Wood, bone and leather | 0 / 2 | ok |
| `tools:wooden_chair` | Chair | Furniture | A plank chair with a back. Sit nearby to get your strength back faster. | `tools/furniture` | 1. Primitive tools | 0 / 3 | ok |
| `tools:iron_chair` | Iron chair | Furniture | A forged chair with a cushion. Sit nearby to get your strength back faster; it never burns. | `tools/furniture` | 5. Iron | 0 / 1 | ok |
| `tools:wooden_bench` | Bench | Furniture | A plank bench two cells long. Sit nearby to get your strength back faster. | `tools/furniture` | 1. Primitive tools | 0 / 1 | ok |
| `tools:stone_bench` | Stone bench | Furniture | A slab of cut stone on two blocks. Cold to sit on, but it lasts forever. | `tools/furniture` | 1. Primitive tools | 0 / 1 | ok |
| `tools:stone_table` | Stone table | Furniture | A table of cut stone on two pillars, two cells long. | `tools/furniture` | 1. Primitive tools | 0 / 1 | ok |
| `tools:stone_bed` | Stone bed | Furniture | A bed on a stone plinth with a canvas mattress. Sleep on it is a little colder than in a wooden bed. | `tools/furniture` | 2. Wood, bone and leather | 0 / 1 | ok |
| `tools:iron_bed` | Iron bed | Furniture | A forged bed with railings and a canvas mattress. Sleeps as well as a wooden one and never burns. | `tools/furniture` | 5. Iron | 0 / 1 | ok |
| `tools:iron_safe` | Safe | Furniture | A riveted iron cabinet with a heavy door. Holds as much as a cupboard. | `tools/furniture` | 5. Iron | 0 / 1 | ok |
| `tools:hide_rug` | Hide rug | Decor | A whole hide laid on the floor, two cells across. | `tools/furniture` | 1. Primitive tools | 0 / 1 | ok |
| `tools:wall_hide` | Hide on the wall | Decor | A hide stretched on sticks. Set it by a wall: it hangs flat. | `tools/furniture` | 1. Primitive tools | 0 / 1 | ok |
| `tools:brine_tub` | Brine tub | Furniture | A low tub of salt water under a stone weight. Food in it keeps five times longer. | `tools/furniture` | 1. Primitive tools | 0 / 2 | ok |
| `tools:brick_stove` | Dutch stove | Stations | A tall brick stove with an iron door. Warms the room like a fireplace; the fire stays hidden inside. | `tools/furniture` | 5. Iron | 0 / 1 | ok |
| `tools:door_wreath` | Door wreath | Decor | A wreath of twigs with berries and a bow. Hold it and tap a door to hang it there. | `tools/furniture` | 1. Primitive tools | 0 / 1 | ok |
| `tools:bookcase` | Bookcase | Furniture | Open plank shelves full of books, two cells tall. | `tools/furniture` | 1. Primitive tools | 0 / 1 | ok |
| `tools:wide_bookcase` | Wide bookcase | Furniture | A bookcase full of books, two cells wide and two high. | `tools/furniture` | 1. Primitive tools | 0 / 1 | ok |
| `tools:wall_shelf` | Wall shelf | Decor | A plank shelf on brackets with books and a jug. Set it by a wall: it hangs there. | `tools/furniture` | 1. Primitive tools | 0 / 1 | ok |
| `tools:feather_bed` | Feather bed | Furniture | A thick quilted mattress stuffed with kapok, laid on the floor. You sleep better on it than in a wooden bed. The dye vat can recolour it. | `tools/kapok` | 2. Wood, bone and leather | 0 / 2 | ok |
| `tools:swim_vest` | Swimming vest | Clothes and bags | Stuffed with kapok, which floats. You ride higher in the water, hardly tire as you swim and do not drown when your strength runs out. | `tools/kapok` | 2. Wood, bone and leather | 0 / 1 | ok |
| `tools:sky_knife` | Sky iron knife | Tools | Crossed bars run through its blade: no smith can forge them, only iron that cooled among the stars has them. As sharp as steel, it lasts twice as long. | `tools/meteorite` | 5. Iron | 1 / 1 | ok |
| `tools:pallasite_lamp` | Pallasite lamp | Decor | A slab of the meteorite cut so thin that the light behind it shines through its crystals. It never burns down. | `tools/meteorite` | 5. Iron | 0 / 1 | ok |
| `tools:singing_bowl` | Singing bowl | Decor | Cast of iron from the sky. Touch it and it sings long and clear. | `tools/meteorite` | 5. Iron | 0 / 1 | ok |
| `tools:sky_shard` | Piece of the sky | Decor | A cut and etched piece of the meteorite. The plate says when it fell. | `tools/meteorite` | 5. Iron | 0 / 1 | ok |
| `tools:mosaic_small` | Small mosaic tile | Decor | A tile of cut stone one cell wide, laid into any floor in the build mode. For borders and corners: by a wall it turns the right way by itself. Hold it there to choose or lay out a pattern of pebbles. | `tools/mosaic` | 1. Primitive tools | 0 / 1 | ok |
| `tools:mosaic` | Mosaic tile | Decor | A tile of cut stone two by two cells, laid into any floor in the build mode, level with it: furniture stands on it. Hold it there to choose or lay out a pattern of pebbles. The next tiles are laid with the same pattern. | `tools/mosaic` | 1. Primitive tools | 0 / 1 | ok |
| `tools:mosaic_large` | Large mosaic tile | Decor | A slab of cut stone four by four cells for the middle of a hall, laid into any floor in the build mode. Hold it there to choose or lay out a pattern of pebbles. | `tools/mosaic` | 1. Primitive tools | 0 / 1 | ok |
| `tools:white_pebbles` | White pebbles | Materials | A handful of pebbles of one colour, for the pattern of a mosaic tile: a tile takes a handful of each colour, whatever its size. | `tools/mosaic` | 1. Primitive tools | 0 / 1 | ok |
| `tools:grey_pebbles` | Grey pebbles | Materials | A handful of pebbles of one colour, for the pattern of a mosaic tile: a tile takes a handful of each colour, whatever its size. | `tools/mosaic` | 1. Primitive tools | 0 / 1 | ok |
| `tools:black_pebbles` | Black pebbles | Materials | A handful of pebbles of one colour, for the pattern of a mosaic tile: a tile takes a handful of each colour, whatever its size. | `tools/mosaic` | 1. Primitive tools | 0 / 2 | ok |
| `tools:red_pebbles` | Red pebbles | Materials | A handful of pebbles of one colour, for the pattern of a mosaic tile: a tile takes a handful of each colour, whatever its size. | `tools/mosaic` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:yellow_pebbles` | Yellow pebbles | Materials | A handful of pebbles of one colour, for the pattern of a mosaic tile: a tile takes a handful of each colour, whatever its size. | `tools/mosaic` | 1. Primitive tools | 0 / 1 | ok |
| `tools:teal_pebbles` | Teal pebbles | Materials | A handful of pebbles of one colour, for the pattern of a mosaic tile: a tile takes a handful of each colour, whatever its size. | `tools/mosaic` | 5. Iron | 0 / 1 | ok |
| `tools:green_pebbles` | Green pebbles | Materials | A handful of pebbles of one colour, for the pattern of a mosaic tile: a tile takes a handful of each colour, whatever its size. | `tools/mosaic` | 5. Iron | 0 / 1 | ok |
| `tools:violet_pebbles` | Violet pebbles | Materials | A handful of pebbles of one colour, for the pattern of a mosaic tile: a tile takes a handful of each colour, whatever its size. | `tools/mosaic` | 5. Iron | 0 / 1 | ok |
| `tools:blank_note` | Blank note | Materials | Write a few lines on it and sign it, then leave it for someone: drop it, hang it on a wall or a tree, or put it in a chest. | `tools/notes` | 3. Pottery and early metalworking | 1 / 1 | warnings: 1 |
| `tools:note` | Note | Materials | A note written by hand and signed. Anyone can read it; only its writer can change it. Lying on the ground it is taken only by a tap. | `tools/notes` | 3. Pottery and early metalworking | 0 / 4 | ok |
| `tools:note_board` | Note board | Furniture | A board on two posts under a little roof. Anyone passing pins a note to it. | `tools/notes` | 1. Primitive tools | 0 / 1 | ok |
| `tools:wall_note_board` | Wall note board | Furniture | A wide board for a wall. Anyone passing pins a note to it. | `tools/notes` | 1. Primitive tools | 0 / 1 | ok |
| `tools:obsidian_knife` | Obsidian knife | Tools | Keener than steel, but it chips away soon. | `tools/obsidian` | 6. Steel | 1 / 1 | ok |
| `tools:obsidian_sword` | Obsidian sword | Tools | A wooden sword edged with obsidian. Keener than steel, but it chips away soon. | `tools/obsidian` | 6. Steel | 1 / 1 | ok |
| `tools:mirror_obsidian` | Obsidian mirror | Decor | A round of polished black glass. Hang it on a wall: in it you are dark, as at dusk. Tap to change your hair and face. | `tools/obsidian` | 6. Steel | 0 / 1 | ok |
| `tools:canvas_small` | Small canvas | Decor | Linen stretched on a little plank frame. Hang it on a wall and tap it to paint a picture 16 by 16 points with dyes. | `tools/paintings` | 2. Wood, bone and leather | 4 / 2 | ok |
| `tools:canvas_wide` | Wide canvas | Decor | A landscape canvas, twice as wide as it is tall. Hang it on a wall and paint a picture 32 by 16 points with dyes. | `tools/paintings` | 2. Wood, bone and leather | 4 / 1 | ok |
| `tools:canvas_tall` | Tall canvas | Decor | A portrait canvas as tall as a wall. Hang it on a wall and paint a picture 16 by 24 points with dyes. | `tools/paintings` | 2. Wood, bone and leather | 4 / 1 | ok |
| `tools:canvas_large` | Large canvas | Decor | A big canvas filling a wall. Hang it on a wall and paint a picture 32 by 24 points with dyes. | `tools/paintings` | 2. Wood, bone and leather | 4 / 1 | ok |
| `tools:canvas_mini` | Tiny canvas | Decor | A canvas one cell square. Hang it on a wall and paint a picture 8 by 8 points with dyes. | `tools/paintings` | 2. Wood, bone and leather | 4 / 1 | ok |
| `tools:canvas_mini_wide` | Strip canvas | Decor | A low canvas two cells wide. Hang it on a wall and paint a picture 16 by 8 points with dyes. | `tools/paintings` | 2. Wood, bone and leather | 4 / 1 | ok |
| `tools:canvas_mini_tall` | Narrow canvas | Decor | A narrow canvas two cells tall. Hang it on a wall and paint a picture 8 by 16 points with dyes. | `tools/paintings` | 2. Wood, bone and leather | 4 / 1 | ok |
| `tools:canvas_broad` | Broad canvas | Decor | A canvas wider than the large one. A picture of the photo mode looks good on it. Hang it on a wall or paint a picture of 48 by 32 points with dyes. | `tools/paintings` | 2. Wood, bone and leather | 4 / 1 | ok |
| `tools:canvas_upright` | Full-length canvas | Decor | A canvas taller than a person, for a high wall. Good for a picture of the photo mode or a painting of 32 by 48 points in dyes. | `tools/paintings` | 2. Wood, bone and leather | 4 / 1 | ok |
| `tools:canvas_huge` | Huge canvas | Decor | The largest canvas, for a spacious hall. Good for a picture of the photo mode or a painting of 64 by 40 points in dyes. | `tools/paintings` | 2. Wood, bone and leather | 4 / 1 | ok |
| `tools:potters_wheel` | Potter's wheel | Stations |  | `tools/potters_wheel` | 1. Primitive tools | 0 / 6 | ok |
| `tools:raw_pot` | Raw pot | Materials | A pot shaped of clay. It still has to be fired in a kiln. | `tools/potters_wheel` | 1. Primitive tools | 0 / 4 | ok |
| `tools:pot` | Clay pot | Tools | A fired pot. Tar is drawn and acorns roasted in it; it isn't used up. | `tools/potters_wheel` | 3. Pottery and early metalworking | 0 / 6 | ok |
| `materials:raw_crucible` | Raw crucible | Materials | A thick-walled bowl of clay with sand. It still has to be fired in a kiln. | `materials/bronze` | 1. Primitive tools | 0 / 2 | ok |
| `materials:crucible` | Crucible | Tools | A fired bowl for smelting. Copper and tin are alloyed in it; it isn't used up. | `materials/bronze` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `materials:bronze_bar` | Bronze ingot | Materials | Copper with tin: harder than copper. Bronze makes tools that can mine iron ore. | `materials/bronze` | 4. Bronze | 1 / 29 | ok |
| `tools:aquarium` | Aquarium | Decor | Glass on a wooden cabinet, with sand and water weeds. Two fish of yours can live in it. Tap it with a fish you have just caught in your hand to let it in. Tap a fish with your hand empty to take it out alive. The fish need no care, and sea and river fish get along. | `tools/aquarium` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:fish_bowl` | Fish bowl | Decor | A round glass on a turned foot for one small fish: a roach, a perch, a tench or a cave fish. Tap it with a live fish in your hand to let it in. The fish needs no care. | `tools/aquarium` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:large_aquarium` | Large aquarium | Decor | A long tank in a bronze frame, room for three fish of any kind, even a catfish. Tap it with a live fish in your hand to let it in. Tap a fish with your hand empty to take it out alive. | `tools/aquarium` | 4. Bronze | 0 / 1 | ok |
| `tools:stone_axe` | Stone axe | Tools |  | `tools/axe` | 1. Primitive tools | 2 / 6 | ok |
| `tools:copper_axe` | Copper axe | Tools |  | `tools/axe` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:bronze_axe` | Bronze axe | Tools |  | `tools/axe` | 4. Bronze | 1 / 1 | ok |
| `tools:iron_axe` | Iron axe | Tools |  | `tools/axe` | 5. Iron | 1 / 1 | ok |
| `tools:steel_axe` | Steel axe | Tools |  | `tools/axe` | 6. Steel | 1 / 1 | ok |
| `tools:bell` | Bell | Stations | A bronze bell in a wooden frame. Ring it and everyone far around hears it; your team also sees on the minimap where it rang. | `tools/bell` | 4. Bronze | 1 / 1 | warnings: 1 |
| `tools:pipe` | Pipe | Music | A whistle pipe cut from a branch. Hold it and choose «Play»: play by ear or one of your melodies; everyone near hears it. | `tools/instruments` | 1. Primitive tools | 1 / 1 | ok |
| `tools:drum` | Drum | Music | A frame drum of planks and hide. Strike its middle for a deep boom, its rim for a dry knock; it keeps the beat of a melody. | `tools/instruments` | 1. Primitive tools | 1 / 1 | ok |
| `tools:gusli` | Gusli | Music | A wing-shaped psaltery of planks strung with cord, hung at the belly. Its strings ring on after each pluck. | `tools/instruments` | 1. Primitive tools | 1 / 2 | ok |
| `tools:flute` | Flute | Music | A side-blown flute of a branch bound with cord. Its soft, breathy voice leads the game's quiet melodies; hold it and choose «Play». | `tools/instruments` | 1. Primitive tools | 1 / 1 | ok |
| `tools:kalimba` | Kalimba | Music | A small box of planks with copper tongues plucked by the thumbs. Rings warm and short, like drops of water. | `tools/instruments` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:lyre` | Lyre | Music | A frame of planks strung with cord, held at the chest. Its low, soft strings are the ones heard in the game's own music. | `tools/instruments` | 1. Primitive tools | 1 / 1 | ok |
| `tools:bells` | Bells | Music | Little bronze bells on a wooden rail, struck with a mallet. Each stroke is clear and rings on for a long time. | `tools/instruments` | 4. Bronze | 1 / 1 | ok |
| `tools:flint_knife` | Flint knife | Tools | A sharp flint shard on a handle. Butchers carcasses and hits animals. | `tools/knife` | 1. Primitive tools | 1 / 1 | ok |
| `tools:copper_knife` | Copper knife | Tools |  | `tools/knife` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `tools:bronze_knife` | Bronze knife | Tools |  | `tools/knife` | 4. Bronze | 1 / 1 | ok |
| `tools:iron_knife` | Iron knife | Tools |  | `tools/knife` | 5. Iron | 1 / 1 | ok |
| `tools:steel_knife` | Steel knife | Tools |  | `tools/knife` | 6. Steel | 1 / 1 | ok |
| `tools:mahogany_planks` | Red planks | Materials | Smooth mahogany planks for the finest furniture, parquet and a canoe. Walls are not built of them. | `tools/mahogany` | 5. Iron | 0 / 8 | ok |
| `tools:rocking_chair` | Rocking chair | Furniture | A mahogany chair on rockers. Sit down, and your strength comes back three times as fast. | `tools/mahogany` | 5. Iron | 0 / 1 | ok |
| `tools:canopy_bed` | Canopy bed | Furniture | Tall posts, curtains and a feather bed. No other bed gives a better sleep. The dye vat can recolour it. | `tools/mahogany` | 5. Iron | 0 / 1 | ok |
| `tools:tall_clock` | Grandfather clock | Decor | A tall clock with a pendulum. Touch it to learn the time, by night and under clouds too. It strikes every hour, three times at noon and at midnight. | `tools/mahogany` | 5. Iron | 0 / 1 | ok |
| `tools:canoe` | Canoe | Tools | A light narrow boat of mahogany. A third faster than a rowing boat, but it carries half as much. | `tools/mahogany` | 5. Iron | 0 / 1 | ok |
| `materials:parquet` | Herringbone parquet | Blocks | Light boards and boards of mahogany, laid in a herringbone. A floor for the finest rooms. | `materials/parquet` | 5. Iron | 1 / 2 | ok |
| `materials:parquet_steps` | Stepped parquet | Blocks | Light boards and boards of mahogany, laid in steps that run aslant across the floor. | `materials/parquet` | 5. Iron | 1 / 2 | ok |
| `materials:parquet_rows` | Slanting parquet | Blocks | Light boards laid across and boards of mahogany laid along, in slanting rows. | `materials/parquet` | 5. Iron | 1 / 2 | ok |
| `tools:mirror_bronze` | Bronze mirror | Decor | An oval of polished bronze. Hang it on a wall: it shows you a little dim and warm. Tap it to change your hair and face. | `tools/mirrors` | 4. Bronze | 1 / 2 | ok |
| `tools:mirror_silver` | Silver mirror | Decor | Polished silver in a silver frame. Hang it on a wall: it shows you bright and clear. Tap it to change your hair and face. | `tools/mirrors` | 4. Bronze | 1 / 1 | ok |
| `tools:mirror_glass` | Glass mirror | Decor | Glass in a wooden frame, as tall as a wall. Hang it on a wall: it shows you clearest of all. Tap it to change your hair and face. | `tools/mirrors` | 4. Bronze | 1 / 1 | ok |
| `tools:music_box` | Music box | Music | Plays a melody by itself, once each time it is wound up. Set it on a table or a shelf, wind it up and put a melody of your own in: everyone near hears it. | `tools/music_box` | 4. Bronze | 1 / 1 | ok |
| `tools:bone_needle` | Bone needle | Tools | Sews leather. Stays in the bag while you sew. | `tools/needle` | 1. Primitive tools | 0 / 2 | ok |
| `tools:copper_needle` | Copper needle | Tools | Sews leather and cloth, and lasts much longer than a bone one. Stays in the bag while you sew. | `tools/needle` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:bronze_needle` | Bronze needle | Tools | Sews leather and cloth, and lasts much longer than a bone one. Stays in the bag while you sew. | `tools/needle` | 4. Bronze | 1 / 1 | ok |
| `tools:iron_needle` | Iron needle | Tools | Sews leather and cloth, and lasts much longer than a bone one. Stays in the bag while you sew. | `tools/needle` | 5. Iron | 1 / 2 | ok |
| `tools:steel_needle` | Steel needle | Tools | Sews leather and cloth, and lasts much longer than a bone one. Stays in the bag while you sew. | `tools/needle` | 6. Steel | 1 / 1 | ok |
| `tools:compass` | Compass | Tools | An iron needle on a copper case under glass. Kept in the bag, it keeps the marks of your bed, fire, chest and station (the nearest of each) and of your land at the edge of the minimap when you wander off, and shows the north. | `tools/compass` | 6. Steel | 1 / 4 | ok |
| `tools:water_compass` | Water compass | Tools | A sliver of lodestone floating in a wooden bowl of water. Kept in the bag, it keeps the marks of your bed and campfire at the edge of the minimap when you wander off. | `tools/compass` | 1. Primitive tools | 1 / 2 | ok |
| `tools:oil_lamp` | Oil lamp | Light | A fired clay lamp with fat burning on a wick. Shines brighter and longer than a candle. | `tools/oil_lamp` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:oil_lamp_empty` | Empty oil lamp | Light | An oil lamp with its fat burned out. Refill it with fat and it shines again. | `tools/oil_lamp` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `tools:raw_oil_lamp` | Raw oil lamp | Materials | A clay lamp shaped on the potter's wheel. Fire it in the kiln. | `tools/oil_lamp` | 1. Primitive tools | 0 / 2 | ok |
| `tools:stone_pickaxe` | Stone pickaxe | Tools |  | `tools/pickaxe` | 1. Primitive tools | 2 / 3 | ok |
| `tools:wooden_pickaxe` | Wooden pickaxe | Tools |  | `tools/pickaxe` | 1. Primitive tools | 1 / 1 | ok |
| `tools:copper_pickaxe` | Copper pickaxe | Tools |  | `tools/pickaxe` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:bronze_pickaxe` | Bronze pickaxe | Tools |  | `tools/pickaxe` | 4. Bronze | 1 / 2 | ok |
| `tools:iron_pickaxe` | Iron pickaxe | Tools |  | `tools/pickaxe` | 5. Iron | 1 / 1 | ok |
| `tools:steel_pickaxe` | Steel pickaxe | Tools |  | `tools/pickaxe` | 6. Steel | 1 / 1 | ok |
| `tools:gold_ring` | Gold ring | Clothes and bags | A ring beaten out of gold. Worn for beauty. | `tools/precious` | 5. Iron | 0 / 3 | ok |
| `tools:silver_ring` | Silver ring | Clothes and bags | A ring beaten out of silver. Worn for beauty. | `tools/precious` | 5. Iron | 0 / 3 | warnings: 1 |
| `tools:gold_circlet` | Gold circlet | Clothes and bags | A thin band of gold with a rock crystal set in it, worn round the head. | `tools/precious` | 5. Iron | 0 / 1 | ok |
| `tools:amber_pendant` | Amber pendant | Clothes and bags | A drop of amber bored through and hung on a cord. Worn on the neck for beauty. | `tools/precious` | 1. Primitive tools | 0 / 2 | warnings: 1 |
| `tools:crystal_pendant` | Rock crystal pendant | Clothes and bags | A piece of cave rock crystal set in silver, on a cord. In the dark it glows faintly round you. | `tools/precious` | 5. Iron | 0 / 2 | ok |
| `tools:gold_goblet` | Gold goblet | Decor | A goblet raised out of gold. Stands on a table for beauty. | `tools/precious` | 5. Iron | 0 / 2 | ok |
| `tools:silver_goblet` | Silver goblet | Decor | A goblet raised out of silver. Stands on a table for beauty. | `tools/precious` | 5. Iron | 0 / 2 | ok |
| `tools:wicker_quiver` | Wicker quiver | Clothes and bags | Woven of plant fiber. Worn on the back beside the bag, it holds 30 arrows, which take no room in the bag. | `tools/quiver` | 1. Primitive tools | 1 / 1 | ok |
| `tools:hide_quiver` | Hide quiver | Clothes and bags | Sewn of hides, with fur round the top. Worn on the back beside the bag, it holds 60 arrows. | `tools/quiver` | 1. Primitive tools | 1 / 1 | ok |
| `tools:leather_quiver` | Leather quiver | Clothes and bags | Sewn of leather and bound with bronze. Worn on the back beside the bag, it holds 90 arrows. | `tools/quiver` | 4. Bronze | 1 / 1 | ok |
| `tools:rain_barrel` | Rain barrel | Stations | An open barrel. Under the open sky it fills with rain; holds less than a hide catcher but takes one cell. Under the edge of a roof it fills twice as fast. | `tools/rain_barrel` | 1. Primitive tools | 0 / 1 | ok |
| `tools:rain_catcher` | Rain catcher | Stations | A hide stretched on posts. Under the open sky it fills with rain; touch it to drink or to fill a waterskin. | `tools/rain_catcher` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:rope_arrow` | Rope arrow | Tools | Carries the end of a zip line over a gorge. Tie the rope to a post, take a bow in one hand and this arrow in the other, and shoot at the far side. If it misses, it lies there with the rope and you have to walk. | `tools/rope_arrow` | 3. Pottery and early metalworking | 3 / 2 | ok |
| `tools:rope_arrow_stuck` | Rope arrow | Stations | Carries the end of a zip line over a gorge. Tie the rope to a post, take a bow in one hand and this arrow in the other, and shoot at the far side. If it misses, it lies there with the rope and you have to walk. | `tools/rope_arrow` | 3. Pottery and early metalworking | 2 / 1 | ok |
| `tools:latex_cup` | Sap cup | Stations | Hang it on the trunk of a rubber tree: your knife makes the cuts, and in a day two portions of white sap run into it. Touch it to take the sap; the tree is not harmed and gives more. | `tools/rubber` | 1. Primitive tools | 0 / 2 | ok |
| `tools:rubber` | Rubber | Materials | The sap of a rubber tree smoked over a fire. It stretches and lets no water through: good for boots and a ball. | `tools/rubber` | 1. Primitive tools | 0 / 3 | ok |
| `tools:rubber_boots` | Rubber boots | Clothes and bags | In them you walk through shallow water and bogs almost as on dry land, and the rain soaks you more slowly. | `tools/rubber` | 2. Wood, bone and leather | 0 / 1 | ok |
| `tools:rubber_ball` | Ball | Decor | Put it on the ground and run into it: it rolls away and bounces off walls. The faster you run, the harder the kick. It is more fun together. Touch it to take it back. | `tools/rubber` | 1. Primitive tools | 0 / 1 | ok |
| `tools:scarecrow` | Scarecrow | Decor | An old shirt on a pole, stuffed with straw, a sack head under a straw hat. Crows will not land on the ripe beds within 8 cells of it and fly off from it. | `tools/scarecrow` | 2. Wood, bone and leather | 0 / 3 | warnings: 1 |
| `tools:stone_scythe` | Stone scythe | Tools |  | `tools/scythe` | 1. Primitive tools | 2 / 2 | ok |
| `tools:wooden_scythe` | Wooden scythe | Tools |  | `tools/scythe` | 1. Primitive tools | 1 / 1 | ok |
| `tools:copper_scythe` | Copper scythe | Tools |  | `tools/scythe` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:bronze_scythe` | Bronze scythe | Tools |  | `tools/scythe` | 4. Bronze | 1 / 1 | ok |
| `tools:iron_scythe` | Iron scythe | Tools |  | `tools/scythe` | 5. Iron | 1 / 1 | ok |
| `tools:steel_scythe` | Steel scythe | Tools |  | `tools/scythe` | 6. Steel | 1 / 1 | ok |
| `tools:bronze_shears` | Bronze shears | Tools | Shear a tame sheep or hare whose wool has grown: twice as much wool as a knife takes, and faster. | `tools/shears` | 4. Bronze | 1 / 1 | ok |
| `tools:iron_shears` | Iron shears | Tools | Shear a tame sheep or hare whose wool has grown: twice as much wool as a knife takes, and faster. | `tools/shears` | 5. Iron | 1 / 1 | ok |
| `tools:steel_shears` | Steel shears | Tools | Shear a tame sheep or hare whose wool has grown: twice as much wool as a knife takes, and faster. | `tools/shears` | 6. Steel | 1 / 1 | ok |
| `tools:wicker_shield` | Wicker shield | Tools |  | `tools/shield` | 1. Primitive tools | 1 / 1 | ok |
| `tools:wooden_shield` | Wooden shield | Tools |  | `tools/shield` | 1. Primitive tools | 1 / 2 | ok |
| `tools:copper_shield` | Copper shield | Tools |  | `tools/shield` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:bronze_shield` | Bronze shield | Tools |  | `tools/shield` | 4. Bronze | 1 / 1 | ok |
| `tools:iron_shield` | Iron shield | Tools |  | `tools/shield` | 5. Iron | 1 / 1 | ok |
| `tools:steel_shield` | Steel shield | Tools |  | `tools/shield` | 6. Steel | 1 / 1 | ok |
| `tools:wooden_shovel` | Wooden shovel | Tools |  | `tools/shovel` | 1. Primitive tools | 1 / 2 | ok |
| `tools:copper_shovel` | Copper shovel | Tools |  | `tools/shovel` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:bronze_shovel` | Bronze shovel | Tools |  | `tools/shovel` | 4. Bronze | 1 / 1 | ok |
| `tools:iron_shovel` | Iron shovel | Tools |  | `tools/shovel` | 5. Iron | 1 / 1 | ok |
| `tools:steel_shovel` | Steel shovel | Tools |  | `tools/shovel` | 6. Steel | 1 / 1 | ok |
| `tools:stone_sickle` | Stone sickle | Tools | Reaps ripe crops from beds, three cells per swing. | `tools/sickle` | 1. Primitive tools | 2 / 1 | ok |
| `tools:copper_sickle` | Copper sickle | Tools | Reaps ripe crops from beds, four cells per swing. | `tools/sickle` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:iron_sickle` | Iron sickle | Tools | Reaps ripe crops from beds, five cells per swing. | `tools/sickle` | 5. Iron | 1 / 1 | ok |
| `tools:sign` | Sign | Decor | A board on a peg. Three lines of text, seen by everyone who comes near. | `tools/signs` | 1. Primitive tools | 0 / 1 | ok |
| `tools:signpost` | Signpost | Decor | An arrow on a post. Two lines of text; the arrow can be turned any way. | `tools/signs` | 1. Primitive tools | 0 / 1 | ok |
| `tools:notice_board` | Wall board | Decor | A big board hung on a wall. Six lines of text — for rules and notices. | `tools/signs` | 1. Primitive tools | 0 / 1 | ok |
| `tools:skates` | Bone skates | Clothes and bags | Runners of polished bone strapped under the feet. On the firm ice of a frozen lake you glide much faster and coast on when you stop pushing; on the ground you walk slowly on the blades. Thin ice by the edge breaks under skates too. | `tools/skates` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:iron_skates` | Iron skates | Clothes and bags | Forged iron blades strapped under the feet. On firm ice they are faster than bone skates; on the ground you walk slowly on the blades. Thin ice by the edge breaks under them too. | `tools/skates` | 5. Iron | 1 / 1 | ok |
| `tools:sky_lantern` | Sky lantern | Tools | A paper dome over a candle. Take it in hand under the open sky and let it go: the wind carries it high and far away. Put a written note into it, and someone will find it where the lantern comes down. Rain puts it out. | `tools/sky_lantern` | 2. Wood, bone and leather | 1 / 1 | warnings: 1 |
| `tools:sky_lantern_round` | Round sky lantern | Tools | A round paper lantern with ribs. Let go under the open sky, it rises over the treetops and drifts off with the wind. It can carry a written note. Rain puts it out. | `tools/sky_lantern` | 2. Wood, bone and leather | 1 / 1 | warnings: 1 |
| `tools:sky_lantern_box` | Box sky lantern | Tools | A paper box on twigs. Let go under the open sky, it floats low over the ground and stays in sight for long. It can carry a written note. Rain puts it out. | `tools/sky_lantern` | 2. Wood, bone and leather | 1 / 1 | warnings: 1 |
| `tools:sky_lantern_fallen` | Fallen lantern | Materials | A lantern the wind brought from afar. There is something inside its scorched paper: open it in the bag. | `tools/sky_lantern` | 2. Wood, bone and leather | 1 / 3 | warnings: 1 |
| `tools:snowshoes` | Snowshoes | Clothes and bags | Wide frames of bent branches laced with raw hide, tied on the feet. In deep snow you sink less: it hardly slows or tires you. They warm the feet a little less than boots. | `tools/snowshoes` | 2. Wood, bone and leather | 1 / 2 | ok |
| `tools:soapstone_stove` | Soapstone stove | Stations | Holds twice as much wood as a Dutch stove, and once it has burnt down the stone goes on warming the room. The longer it burned, the longer it warms. | `tools/soapstone` | 5. Iron | 0 / 1 | ok |
| `tools:soapstone_lamp` | Soapstone lamp | Light | Fat burns in it on a wick of moss. Set down, it warms a little right beside it: enough for a tent. | `tools/soapstone` | 5. Iron | 1 / 2 | ok |
| `tools:soapstone_lamp_empty` | Empty soapstone lamp | Light | The fat in it has burnt out. Fill it with fat and it burns again. | `tools/soapstone` | 5. Iron | 2 / 1 | ok |
| `tools:flint_spear` | Flint spear | Tools | A long spear with a flint head. It's thrown at an animal and picked up again. | `tools/spear` | 1. Primitive tools | 1 / 1 | ok |
| `tools:bronze_spear` | Bronze spear | Tools |  | `tools/spear` | 4. Bronze | 1 / 1 | ok |
| `tools:iron_spear` | Iron spear | Tools |  | `tools/spear` | 5. Iron | 1 / 1 | ok |
| `tools:spinning_wheel` | Spinning wheel | Stations | Spins wool into yarn and flax into thread faster than your hands do, and gets more out of the same wool. | `tools/spinning_wheel` | 2. Wood, bone and leather | 1 / 3 | ok |
| `animals:rabbit_fluff` | Hare fluff | Materials | Soft fluff of a tame hare. It's cut with a knife or shears and spun into yarn. | `animals/wool` | 0. Survival without tools | 0 / 1 | ok |
| `animals:sheep_wool` | Sheep's wool | Materials | The wool of a tame sheep. It's spun into yarn, by hand or at a spinning wheel, and felted into boots. | `animals/wool` | 0. Survival without tools | 0 / 5 | ok |
| `animals:goat_down` | Goat down | Materials | The soft down of a tame billy goat. It's spun into yarn or knitted into a shawl. | `animals/wool` | 0. Survival without tools | 0 / 3 | ok |
| `animals:wool_yarn` | Wool yarn | Materials | Warm yarn of sheep's wool or hare fluff. Warm clothes are knitted from it, and cloth is woven on a loom. | `animals/wool` | 0. Survival without tools | 0 / 7 | ok |
| `animals:poncho` | Poncho | Clothes and bags | A warm striped poncho of wool yarn, pulled over the head. | `animals/wool` | 2. Wood, bone and leather | 1 / 1 | ok |
| `animals:wool_sweater` | Wool sweater | Clothes and bags | A thick knitted sweater with a high neck. Warmer than a poncho. | `animals/wool` | 2. Wood, bone and leather | 1 / 1 | ok |
| `animals:wool_hat` | Knitted hat | Clothes and bags | A warm hat of wool with a turned-up brim. | `animals/wool` | 2. Wood, bone and leather | 1 / 1 | ok |
| `animals:wool_scarf` | Wool scarf | Clothes and bags | A long scarf wound round the neck. It keeps you a little warmer still. | `animals/wool` | 2. Wood, bone and leather | 1 / 1 | ok |
| `animals:down_shawl` | Down shawl | Clothes and bags | A light, fluffy shawl over the shoulders. Nothing keeps the neck warmer. | `animals/wool` | 2. Wood, bone and leather | 1 / 1 | ok |
| `animals:felt_boots` | Felt boots | Clothes and bags | High boots of felted wool, the warmest there are. | `animals/wool` | 2. Wood, bone and leather | 1 / 1 | ok |
| `plants:flax_seeds` | Flax seeds | Planting | Smooth shiny seeds. Sow them on a bed in spring. | `plants/flax` | 0. Survival without tools | 1 / 3 | ok |
| `plants:flax_stalks` | Flax stems | Materials | Cut wild flax. Linen thread is spun from it. | `plants/flax` | 0. Survival without tools | 0 / 4 | ok |
| `plants:linen_thread` | Linen thread | Materials | A thin strong thread. Cloth is woven from it on a loom. | `plants/flax` | 0. Survival without tools | 0 / 4 | ok |
| `animals:spider_web` | Spider's web | Decor | It holds the feet of whoever walks into it, and its master feels it. Cut it with a knife for the silk, or burn it with a torch. | `animals/cave_spider` | 0. Survival without tools | 1 / 1 | ok |
| `animals:spider_silk` | Spider's silk | Materials | Thin and very strong. Two strands twist into a thread. | `animals/cave_spider` | 0. Survival without tools | 0 / 2 | ok |
| `tools:stone_statue` | Stone statue | Furniture | A beast cut in stone, as large as life. Tap it to pick which one, of those you have met, and the stone. | `tools/stone_statue` | 1. Primitive tools | 2 / 3 | ok |
| `tools:stone_statue_medium` | Stone statue | Furniture | A beast cut in stone, as large as life. Tap it to pick which one, of those you have met, and the stone. | `tools/stone_statue` | 1. Primitive tools | 1 / 1 | ok |
| `tools:stone_statue_large` | Stone statue | Furniture | A beast cut in stone, as large as life. Tap it to pick which one, of those you have met, and the stone. | `tools/stone_statue` | 1. Primitive tools | 1 / 1 | ok |
| `tools:sulfur_torch` | Sulphur torch | Light | A branch wrapped in cloth rubbed with sulphur. Burns with a blue flame, twice as long as a plain torch. | `tools/sulfur_light` | 5. Iron | 0 / 1 | ok |
| `tools:sulfur_lantern` | Sulphur lantern | Light | Glass in a copper frame with sulphur burning blue inside. Shines as far as a common lantern and burns as long. | `tools/sulfur_light` | 5. Iron | 1 / 2 | ok |
| `tools:sulfur_lantern_empty` | Empty sulphur lantern | Light | A lantern with its sulphur burned out. Put a piece of sulphur in and it shines blue again. | `tools/sulfur_light` | 5. Iron | 2 / 1 | ok |
| `tools:sundial` | Sundial | Decor | A stone dial with a copper fin. Its shadow moves with the sun and shows the time of day. It shows nothing at night or under thick clouds. Touch it to read the hour. | `tools/sundial` | 3. Pottery and early metalworking | 0 / 1 | warnings: 1 |
| `tools:wooden_sword` | Wooden sword | Tools |  | `tools/sword` | 1. Primitive tools | 1 / 1 | ok |
| `tools:stone_sword` | Stone sword | Tools |  | `tools/sword` | 1. Primitive tools | 2 / 2 | ok |
| `tools:copper_sword` | Copper sword | Tools |  | `tools/sword` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:bronze_sword` | Bronze sword | Tools |  | `tools/sword` | 4. Bronze | 1 / 1 | ok |
| `tools:iron_sword` | Iron sword | Tools |  | `tools/sword` | 5. Iron | 1 / 1 | ok |
| `tools:steel_sword` | Steel sword | Tools |  | `tools/sword` | 6. Steel | 1 / 1 | ok |
| `tools:table_jug` | Jug | Decor | A fired clay jug. Set it on a table. | `tools/tableware` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:table_cups` | Mugs | Decor | Two glazed mugs. Set them on a table. | `tools/tableware` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:table_bread` | Bread in a bowl | Decor | A round loaf in a wooden bowl. Set it on a table. | `tools/tableware` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:table_vase` | Vase of flowers | Decor | A blue vase with field flowers. Set it on a table. | `tools/tableware` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `tools:table_candle` | Candlestick | Decor | An iron candlestick with a candle. Set it on a table; a tap lights it or puts it out. | `tools/tableware` | 5. Iron | 0 / 1 | ok |
| `tools:wilted_vase` | Wilted flowers | Decor | A vase whose flowers have wilted. Take it off the table to get the pot back. | `tools/tableware` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:wild_flowers` | Wild flowers | Materials | Picked on a flower patch. Tie them into a bouquet or a wreath before they wilt. | `plants/bouquets` | 0. Survival without tools | 1 / 26 | ok |
| `plants:bouquet` | Bouquet | Materials | Wild flowers tied with fibre. Put it in a pot for a vase on a table; it wilts in a few days. | `plants/bouquets` | 0. Survival without tools | 1 / 2 | ok |
| `plants:wild_wreath` | Wreath of wild flowers | Clothes and bags | A bright wreath of wild flowers. Only for beauty. | `plants/bouquets` | 0. Survival without tools | 0 / 1 | warnings: 1 |
| `plants:grain` | Seed | Planting |  | `plants/ears` | 0. Survival without tools | 2 / 38 | ok |
| `plants:flour` | Flour | Materials |  | `plants/ears` | 0. Survival without tools | 0 / 12 | ok |
| `plants:flatbread` | Flatbread | Food |  | `plants/ears` | 3. Pottery and early metalworking | 0 / 10 | ok |
| `animals:salted_roe` | Salted roe | Food | Red roe in salt. It keeps for forty days and is good on a flatbread. | `animals/roe` | 1. Primitive tools | 1 / 2 | ok |
| `animals:roe_flatbread` | Flatbread with roe | Food | A flatbread spread with salted red roe. Very filling. | `animals/roe` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:evening_primrose` | Evening primrose flowers | Materials |  | `plants/evening_primrose` | 0. Survival without tools | 1 / 7 | ok |
| `plants:primrose_tea` | Primrose tea | Materials | A calming brew: drunk before bed, sleep comes deeper and rests faster. | `plants/evening_primrose` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:flower_wreath` | Flower wreath | Clothes and bags | A wreath of evening primrose flowers. Only for beauty. | `plants/evening_primrose` | 0. Survival without tools | 0 / 1 | warnings: 1 |
| `plants:flower_frame` | Framed flower | Decor | A dried evening primrose under a plank frame. Set it by a wall: it hangs flat. | `plants/evening_primrose` | 1. Primitive tools | 0 / 1 | ok |
| `plants:evening_primrose_seeds` | Evening primrose seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/evening_primrose` | 0. Survival without tools | 1 / 2 | ok |
| `plants:hanging_basket` | Hanging basket of wild flowers | Decor | Living flowers in a wicker basket. Hangs from a ceiling or on a wall. Outside in winter only the greenery is left; in a closed room it blooms all year. | `plants/hanging_basket` | 1. Primitive tools | 0 / 1 | warnings: 1 |
| `plants:hanging_basket_yellow` | Hanging basket of yellow flowers | Decor | Living flowers in a wicker basket. Hangs from a ceiling or on a wall. Outside in winter only the greenery is left; in a closed room it blooms all year. | `plants/hanging_basket` | 1. Primitive tools | 0 / 1 | warnings: 1 |
| `plants:hanging_basket_white` | Hanging basket of white flowers | Decor | Living flowers in a wicker basket. Hangs from a ceiling or on a wall. Outside in winter only the greenery is left; in a closed room it blooms all year. | `plants/hanging_basket` | 1. Primitive tools | 0 / 1 | warnings: 1 |
| `plants:hanging_basket_red` | Hanging basket of red flowers | Decor | Living flowers in a wicker basket. Hangs from a ceiling or on a wall. Outside in winter only the greenery is left; in a closed room it blooms all year. | `plants/hanging_basket` | 1. Primitive tools | 0 / 1 | warnings: 1 |
| `plants:hanging_basket_pink` | Hanging basket of pink flowers | Decor | Living flowers in a wicker basket. Hangs from a ceiling or on a wall. Outside in winter only the greenery is left; in a closed room it blooms all year. | `plants/hanging_basket` | 1. Primitive tools | 0 / 1 | warnings: 1 |
| `plants:hanging_basket_orange` | Hanging basket of orange flowers | Decor | Living flowers in a wicker basket. Hangs from a ceiling or on a wall. Outside in winter only the greenery is left; in a closed room it blooms all year. | `plants/hanging_basket` | 1. Primitive tools | 0 / 1 | warnings: 1 |
| `plants:hanging_basket_violet` | Hanging basket of violet flowers | Decor | Living flowers in a wicker basket. Hangs from a ceiling or on a wall. Outside in winter only the greenery is left; in a closed room it blooms all year. | `plants/hanging_basket` | 1. Primitive tools | 0 / 1 | warnings: 1 |
| `plants:hanging_basket_blue` | Hanging basket of blue flowers | Decor | Living flowers in a wicker basket. Hangs from a ceiling or on a wall. Outside in winter only the greenery is left; in a closed room it blooms all year. | `plants/hanging_basket` | 1. Primitive tools | 0 / 1 | warnings: 1 |
| `plants:poppy_bun` | Poppy-seed roll | Food | Baked in the oven from flour and the poppy seeds of the steppe in bloom. Filling. | `plants/poppy_baking` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `plants:quern` | Hand quern | Stations | Two round millstones on a board: grain poured into the eye of the upper one is ground as its handle turns it. Flour comes faster and twice as much as from grinding by hand. | `plants/quern` | 1. Primitive tools | 0 / 6 | ok |
| `plants:sunflower_seeds` | Sunflower seeds | Food | Striped seeds. Nibble them, sow them on a bed, roast them or press oil from them. | `plants/sunflower` | 0. Survival without tools | 1 / 9 | ok |
| `plants:roasted_seeds` | Roasted seeds | Food | A handful of sunflower seeds roasted by the fire. Filling. | `plants/sunflower` | 0. Survival without tools | 0 / 1 | ok |
| `plants:sunflower_oil` | Sunflower oil | Materials | Golden oil pressed at the quern. Refills an empty lamp or lantern. | `plants/sunflower` | 1. Primitive tools | 0 / 1 | ok |
| `tools:tar_torch` | Tar torch | Light | A branch wrapped in tarred cloth. Burns three times longer than a plain torch and shines farther. | `tools/tar_torch` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:tarred_cloak` | Tarred cloak | Clothes and bags | A long cloak of cloth soaked in hot tar, clasped at the neck. Rain and snow hardly soak through it, but it warms less than a coat. | `tools/tarred_cloak` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `tools:hide_tent` | Hide tent | Furniture | Hides laced over poles. Inside it the rain and snow do not wet you, it is warmer, and you sleep on the hay as fast as under a roof. Heavy to carry. Fold it back into the bag in the build mode. | `tools/tent` | 2. Wood, bone and leather | 1 / 2 | ok |
| `tools:tent` | Canvas tent | Furniture | Canvas on poles. Inside it the rain and snow do not wet you, it is warmer, and you sleep on the hay as fast as under a roof. Light to carry. Fold it back into the bag in the build mode. | `tools/tent` | 2. Wood, bone and leather | 1 / 3 | ok |
| `tools:straw_target` | Straw target | Furniture | A round mat of coiled straw on a stand. Shoot at it with a bow, a sling or a spear to learn Hunting, up to level 4. What hits it sticks in it: touch the target to take it back. | `tools/training` | 1. Primitive tools | 0 / 3 | warnings: 1 |
| `tools:straw_dummy` | Straw dummy | Furniture | A sack stuffed with straw on a post. Strike it with a weapon or your fists to learn Hunting, up to level 4. | `tools/training` | 1. Primitive tools | 0 / 2 | warnings: 1 |
| `tools:watering_can` | Watering can | Tools | Empty. Take it in hand and touch fresh water to fill it. | `tools/watering_can` | 1. Primitive tools | 1 / 2 | ok |
| `tools:watering_can_full` | Watering can with water | Tools | Waters the beds. The water lasts for ten cells. | `tools/watering_can` | 1. Primitive tools | 1 / 1 | ok |
| `tools:copper_watering_can` | Copper watering can | Tools | Empty. Take it in hand and touch fresh water to fill it. | `tools/watering_can` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `tools:copper_watering_can_full` | Copper watering can with water | Tools | Waters three beds at a swing. The water lasts for twenty cells. | `tools/watering_can` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:iron_watering_can` | Iron watering can | Tools | Empty. Take it in hand and touch fresh water to fill it. | `tools/watering_can` | 5. Iron | 1 / 2 | ok |
| `tools:iron_watering_can_full` | Iron watering can with water | Tools | Waters five beds at a swing. The water lasts for forty cells. | `tools/watering_can` | 5. Iron | 1 / 1 | ok |
| `tools:waterskin` | Waterskin | Tools | A leather bag for water. Take it in hand and touch fresh water to fill it. | `tools/waterskin` | 2. Wood, bone and leather | 3 / 49 | ok |
| `tools:waterskin_full` | Waterskin with water | Tools | A full waterskin. Quenches thirst far from water. | `tools/waterskin` | 2. Wood, bone and leather | 2 / 57 | ok |
| `tools:waterskin_sea` | Waterskin with sea water | Tools | Salty, not for drinking. Boil it on a campfire: right in the waterskin half boils off, in a clay pot little. | `tools/waterskin` | 2. Wood, bone and leather | 1 / 3 | ok |
| `animals:egg` | Egg | Food | Laid by your hens. Raw it hardly fills you; boiled or fried it is far better. | `animals/chicken` | 0. Survival without tools | 2 / 8 | ok |
| `animals:boiled_egg` | Boiled egg | Food | Keeps for several days and is handy on the road. | `animals/chicken` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `animals:fried_eggs` | Fried eggs | Food | Two eggs fried in fat. A quick breakfast that warms you. | `animals/chicken` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `animals:omelette` | Mushroom omelette | Food | Three eggs with mushrooms: a filling dish that keeps you warm for a long time. | `animals/chicken` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `animals:live_hen` | Live hen | Materials | Let it out with the action button and tell it to stay: with feed and water nearby it lays eggs, best of all in a nest or a coop. | `animals/chicken` | 0. Survival without tools | 0 / 1 | ok |
| `animals:live_rooster` | Live rooster | Materials | Let it out with the action button. With a rooster in the yard your hens can hatch chicks, and he crows at dawn. | `animals/chicken` | 0. Survival without tools | 0 / 1 | warnings: 1 |
| `animals:live_chick` | Live chick | Materials | Let it out with the action button. Fed and watered, it grows into a hen or a rooster in four days. | `animals/chicken` | 0. Survival without tools | 0 / 2 | ok |
| `animals:nest` | Nest | Stations | A box of straw where your hens lay. Leave three eggs in it, and with a rooster in the yard a hen will sit on them: in spring, or at any time by a burning fire. | `animals/chicken` | 1. Primitive tools | 0 / 1 | ok |
| `animals:coop_hut` | Wicker coop | Stations | Four birds sleep in it at night, out of the fox's reach, and lay their eggs there. | `animals/chicken` | 0. Survival without tools | 0 / 1 | ok |
| `animals:coop_house` | Plank coop | Stations | Eight birds sleep in it at night, out of the fox's reach, and lay their eggs there. | `animals/chicken` | 1. Primitive tools | 0 / 1 | ok |
| `animals:ostrich_nest` | Ostrich's nest | Furniture | A wide hollow in the ground with eggs in it. While there are eggs, the ostriches stay close and kick anyone who comes near. | `animals/ostrich` | 0. Survival without tools | 0 / 1 | ok |
| `animals:ostrich_egg` | Ostrich's egg | Food | One is enough for a whole pan: fried eggs for four or a big omelette. | `animals/ostrich` | 0. Survival without tools | 2 / 3 | ok |
| `animals:ostrich_carcass` | Ostrich's body | Materials | Butcher it with a knife for meat and a whole armful of feathers. | `animals/ostrich` | 0. Survival without tools | 1 / 2 | ok |
| `animals:clam` | Clam | Food | A sea clam dug out of the wet sand where little bubbles come up. Better baked or in a chowder than raw. | `animals/shellfish` | 0. Survival without tools | 2 / 5 | ok |
| `animals:mussel` | Pearl mussel | Food | A freshwater mussel dug out of the sand of a lake or a river where little bubbles come up. Now and then one holds a pearl. | `animals/shellfish` | 0. Survival without tools | 2 / 4 | ok |
| `animals:baked_clams` | Baked shellfish | Food | Clams or mussels baked in their shells over the coals. | `animals/shellfish` | 0. Survival without tools | 1 / 2 | ok |
| `animals:clam_chowder` | Shellfish chowder | Food | Shellfish boiled with a carrot into a thick soup. Fills you up, and a hot bowl warms you for a while. | `animals/shellfish` | 3. Pottery and early metalworking | 1 / 3 | ok |
| `animals:pearl` | Pearl | Materials | A smooth glimmering pearl, found now and then in a mussel. Strung on a necklace or set in a ring. | `animals/shellfish` | 0. Survival without tools | 0 / 8 | ok |
| `animals:pearl_necklace` | Pearl necklace | Clothes and bags | Six pearls on a cord. Worn for its looks. | `animals/shellfish` | 1. Primitive tools | 0 / 1 | ok |
| `animals:pearl_ring` | Pearl ring | Clothes and bags | A silver ring with a pearl. Worn for its looks. | `animals/shellfish` | 5. Iron | 0 / 1 | warnings: 1 |
| `animals:meat_stew` | Meat stew | Food | Meat boiled with a turnip or an onion and a carrot. Fills more than roast meat, heals a little and warms you for a long while. | `animals/stew` | 3. Pottery and early metalworking | 1 / 3 | ok |
| `animals:fish_soup` | Fish soup | Food | Fish boiled with a carrot. Fills more than roast fish, and a hot bowl warms you for a while. | `animals/stew` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `plants:log_hive` | Log hive | Stations | A hollowed log with a lid. Set it down among flowers: in spring and summer a swarm settles in it within a day or two, and the bees fill it with honeycombs. Take them out with a smoker or a burning torch in hand, or the bees sting. Its bees pollinate the beds and fruit trees round it: they bear more. | `plants/beekeeping` | 1. Primitive tools | 3 / 3 | ok |
| `plants:frame_hive` | Frame hive | Stations | A box of planks on legs with frames inside. Bees settle in it as in a log hive, but it holds twice the honeycombs and they fill it twice as fast. Its bees pollinate the beds and fruit trees round it: they bear more. | `plants/beekeeping` | 1. Primitive tools | 3 / 1 | ok |
| `plants:bee_colony` | Bee colony | Materials | A swarm of bees with its queen. It lives in a hive; carried to another hive, it settles there. | `plants/beekeeping` | 1. Primitive tools | 0 / 2 | ok |
| `plants:honeycomb` | Honeycomb | Food | Wax cells full of honey. Pressed by hand, it gives two honeys and a beeswax. | `plants/beekeeping` | 1. Primitive tools | 0 / 4 | ok |
| `plants:honey` | Honey | Food | Sweet and thick, it never spoils. Jam, mead and gingerbread are made with it. | `plants/beekeeping` | 1. Primitive tools | 1 / 19 | ok |
| `plants:beeswax` | Beeswax | Materials | Pressed out of the honeycombs. Candles are made of it. | `plants/beekeeping` | 1. Primitive tools | 0 / 3 | ok |
| `plants:wax_candle` | Wax candle | Light | Burns brighter and twice as long as a tallow candle. | `plants/beekeeping` | 2. Wood, bone and leather | 1 / 1 | ok |
| `plants:smoker` | Smoker | Materials | A clay pot of smouldering grass. Held in the hand at a hive, its smoke calms the bees: they do not sting. | `plants/beekeeping` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:blueberry_jam` | Blueberry jam | Food | Blueberries boiled with honey. It never spoils. | `plants/beekeeping` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:raspberry_jam` | Raspberry jam | Food | Raspberries boiled with honey. It never spoils. | `plants/beekeeping` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:currant_jam` | Currant jam | Food | Currants boiled with honey. It never spoils. | `plants/beekeeping` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:cranberry_jam` | Cranberry jam | Food | Tart cranberries boiled with honey. It never spoils. | `plants/beekeeping` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:rosehip_jam` | Rose hip jam | Food | Rose hips boiled with honey. It never spoils. | `plants/beekeeping` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:rowan_jam` | Rowan jam | Food | Bitter rowan berries softened by honey. It never spoils. | `plants/beekeeping` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:cherry_jam` | Cherry jam | Food | Cherries boiled with honey. It never spoils. | `plants/beekeeping` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:apple_jam` | Apple jam | Food | Apples boiled with honey. It never spoils. | `plants/beekeeping` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:pear_jam` | Pear jam | Food | Pears boiled with honey, amber and thick. It never spoils. | `plants/beekeeping` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:plum_jam` | Plum jam | Food | Plums boiled with honey, dark and tart. It never spoils. | `plants/beekeeping` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:mead_wort` | Mead wort | Materials | Honey stirred into water. In the fermenting barrel it becomes mead in three days. | `plants/beekeeping` | 2. Wood, bone and leather | 2 / 1 | ok |
| `plants:mead` | Mead | Food | A sweet honey drink. More than three mugs and the head spins. | `plants/beekeeping` | 2. Wood, bone and leather | 1 / 1 | ok |
| `plants:honey_gingerbread` | Honey gingerbread | Food | Baked in the oven from flour and honey. Filling and keeps long. | `plants/beekeeping` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `animals:ambergris` | Ambergris | Materials | A grey waxy lump that floats up where a sperm whale dived. It smells of the sea and of sweet wood. Makes an incense or a perfume. | `animals/whale` | 0. Survival without tools | 0 / 3 | ok |
| `animals:incense` | Ambergris incense | Light | Ambergris and wax in a clay dish. Set it down by the bed: whoever sleeps beside it while it burns has a rested morning twice as long. | `animals/whale` | 2. Wood, bone and leather | 1 / 1 | ok |
| `animals:ambergris_perfume` | Ambergris perfume | Materials | Ambergris and wild flowers in fat. Rubbed on, it hides your scent for half a game day: beasts of prey do not go for you first. Strike one, and it fights back all the same. | `animals/whale` | 2. Wood, bone and leather | 1 / 1 | ok |
| `plants:cocoa_beans` | Cocoa beans | Materials | Hot cocoa and chocolate are made from them. | `plants/cocoa` | 0. Survival without tools | 0 / 4 | ok |
| `plants:hot_cocoa` | Hot cocoa | Decor | A mug of thick cocoa. It warms you longer than any tea or soup and feeds you a little. It can stand on a table. | `plants/cocoa` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:chocolate` | Chocolate | Decor | A bar wrapped in cloth. Filling, it weighs next to nothing, never spoils and drives a little sleep away. It can lie on a table. | `plants/cocoa` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `animals:milk` | Milk | Food | A jug of milk, a cow's or a goat's. It can be drunk; in two days it turns sour. | `animals/milk` | 1. Primitive tools | 2 / 8 | ok |
| `animals:sour_milk` | Sour milk | Food | Milk that has turned sour by itself. It can be drunk, made into cottage cheese or churned into butter. | `animals/milk` | 1. Primitive tools | 2 / 3 | ok |
| `animals:butter` | Butter | Food | Churned from milk. Keeps for twenty days; eggs are fried in it. | `animals/milk` | 1. Primitive tools | 1 / 3 | ok |
| `animals:cottage_cheese` | Cottage cheese | Food | Sour milk curdled over a fire. Keeps for three days. | `animals/milk` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `animals:young_cheese` | Young cheese | Food | Milk curdled with salt. In a cheese press it becomes cheese in two days, out of it it spoils in six. | `animals/milk` | 3. Pottery and early metalworking | 3 / 1 | ok |
| `animals:cheese` | Cheese | Food | Ripened in a press. Keeps for forty days; left in the press for six days more, it becomes aged cheese. | `animals/milk` | 3. Pottery and early metalworking | 3 / 3 | ok |
| `animals:aged_cheese` | Aged cheese | Food | A long-ripened cheese in a hard rind. Never spoils. | `animals/milk` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `animals:churn` | Churn | Stations | A tall tub with a dasher. Milk, fresh or sour, is churned into butter in it. | `animals/milk` | 1. Primitive tools | 0 / 3 | ok |
| `animals:cheese_press` | Cheese press | Stations | A press with a form for cheese. A young cheese laid in it becomes cheese in two days, and in six more an aged one. | `animals/milk` | 1. Primitive tools | 0 / 4 | ok |
| `animals:milk_porridge` | Milk porridge | Food | Grain boiled in milk. Filling and warming. | `animals/milk` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `animals:pancakes` | Pancakes | Food | A stack of thin pancakes made with milk and an egg. | `animals/milk` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `animals:syrniki` | Syrniki | Food | Little cakes of cottage cheese, fried until brown. | `animals/milk` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `animals:cheese_flatbread` | Cheese flatbread | Food | A flatbread with cheese melted over it. Very filling. | `animals/milk` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `animals:milk_cocoa` | Cocoa with milk | Decor | Cocoa boiled with milk. Warms for a long time. | `animals/milk` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:dye_black` | Black dye | Materials | Boiled of charcoal: dyes clothes and beads black. | `plants/dyes` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:dye_yellow` | Yellow dye | Materials | Boiled of evening primrose flowers: dyes clothes and beads yellow. | `plants/dyes` | 3. Pottery and early metalworking | 0 / 11 | ok |
| `plants:dye_pink` | Pink dye | Materials | Boiled of cranberries or raspberries: dyes clothes and beads pink. | `plants/dyes` | 3. Pottery and early metalworking | 0 / 2 | ok |
| `plants:dye_violet` | Violet dye | Materials | Boiled of blueberries: dyes clothes and beads violet. | `plants/dyes` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:dye_brown` | Brown dye | Materials | Boiled of acorns: dyes clothes and beads brown. | `plants/dyes` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:dye_white` | White dye | Materials | Boiled of chalk: dyes clothes and beads white. | `plants/dyes` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:dye_grey` | Grey dye | Materials | Boiled of ash: dyes clothes and beads grey. | `plants/dyes` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:dye_green` | Green dye | Materials | Boiled of nettle leaves: dyes clothes and beads green. | `plants/dyes` | 3. Pottery and early metalworking | 0 / 2 | ok |
| `plants:dye_ochre` | Ochre dye | Materials | Boiled of ochre: dyes clothes and beads ochre. | `plants/dyes` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:dye_red` | Red dye | Materials | Boiled of madder roots: dyes clothes and beads red. | `plants/dyes` | 3. Pottery and early metalworking | 0 / 11 | ok |
| `plants:dye_blue` | Blue dye | Materials | Boiled of woad leaves: dyes clothes and beads blue. | `plants/dyes` | 3. Pottery and early metalworking | 0 / 11 | ok |
| `plants:dye_purple` | Purple dye | Materials | Boiled of murex snails: dyes clothes and beads purple. | `plants/dyes` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:ash` | Ash | Materials | Left by a campfire or a fireplace that burns down to its end. Boiled into the grey dye. | `plants/dyes` | 1. Primitive tools | 0 / 4 | ok |
| `plants:dye_vat` | Dye vat | Stations | A tub of water to dye things anew: pick a thing of the bag and a dye, or wash a dye out with ash. | `plants/dyes` | 2. Wood, bone and leather | 1 / 3 | ok |
| `materials:roof_tiles` | Roof tiles | Blocks | Red clay tiles fired in a kiln. Lay them as slopes for a roof. | `materials/roof_tiles` | 3. Pottery and early metalworking | 1 / 3 | ok |
| `materials:roof_slate` | Slate | Blocks | Thin grey plates split from stone. Lay them as slopes for a roof. | `materials/roof_tiles` | 1. Primitive tools | 1 / 3 | ok |
| `materials:roof_green` | Green roof tiles | Blocks | Clay tiles glazed green in a kiln. Lay them as slopes for a roof. | `materials/roof_tiles` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `plants:fermenting_barrel` | Fermenting barrel | Furniture | A tall barrel with a lid and a stone on it. What is set in it ferments in a few days: wort into kvass or beer, juice into cider, roots in brine go sour. Cider left in it turns to vinegar. | `plants/fermenting` | 1. Primitive tools | 0 / 3 | ok |
| `plants:kvass_wort` | Kvass wort | Materials | Bread soaked in water. In the fermenting barrel it becomes kvass in a day; out of it it goes off in two. | `plants/fermenting` | 3. Pottery and early metalworking | 2 / 1 | ok |
| `plants:apple_juice` | Apple juice | Food | Pressed from apples. Quenches thirst; in the fermenting barrel it becomes cider in three days. | `plants/fermenting` | 0. Survival without tools | 2 / 1 | ok |
| `plants:beer_wort` | Beer wort | Materials | Grain boiled in water. In the fermenting barrel it becomes beer in four days. | `plants/fermenting` | 3. Pottery and early metalworking | 2 / 1 | ok |
| `plants:brined_turnip` | Turnip in brine | Materials | Cut turnips with salt. In the fermenting barrel they turn sour in three days and then keep for months. | `plants/fermenting` | 0. Survival without tools | 2 / 1 | ok |
| `plants:brined_carrot` | Carrot in brine | Materials | Cut carrots with salt. In the fermenting barrel they turn sour in three days and then keep for months. | `plants/fermenting` | 0. Survival without tools | 2 / 1 | ok |
| `plants:kvass` | Kvass | Food | A mug of sour bread kvass. Quenches thirst and feeds a little; keeps for six days. | `plants/fermenting` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:cider` | Cider | Food | A mug of apple cider. Quenches thirst and keeps long; more than three mugs in a row and the walk sways. Left in the barrel a week, it turns to vinegar. | `plants/fermenting` | 1. Primitive tools | 2 / 1 | ok |
| `plants:beer` | Beer | Food | A mug of grain beer. Quenches thirst and feeds a little; more than three mugs in a row and the walk sways. | `plants/fermenting` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:sour_turnip` | Sour turnip | Food | Turnip fermented in brine. Keeps for four months: food for the winter. | `plants/fermenting` | 1. Primitive tools | 2 / 1 | ok |
| `plants:sour_carrot` | Sour carrot | Food | Carrot fermented in brine. Keeps for four months: food for the winter. | `plants/fermenting` | 1. Primitive tools | 2 / 1 | ok |
| `plants:vinegar` | Vinegar | Materials | Cider soured in the barrel. Pickles mushrooms and keeps meat and fish instead of salt. | `plants/fermenting` | 1. Primitive tools | 0 / 4 | ok |
| `plants:pickled_mushrooms` | Pickled mushrooms | Food | Mushrooms in vinegar. Keep for two months. | `plants/fermenting` | 1. Primitive tools | 2 / 1 | ok |
| `plants:brined_cabbage` | Cabbage in brine | Materials | Shredded cabbage with salt. In the fermenting barrel it turns sour in three days and then keeps for months. | `plants/fermenting` | 0. Survival without tools | 2 / 1 | ok |
| `plants:sauerkraut` | Sauerkraut | Food | Cabbage fermented in brine. Keeps for four months: food for the winter. | `plants/fermenting` | 1. Primitive tools | 2 / 1 | ok |
| `plants:brined_beet` | Beet in brine | Materials | Cut beets with salt. In the fermenting barrel they turn sour in three days and then keep for months. | `plants/fermenting` | 0. Survival without tools | 2 / 1 | ok |
| `plants:sour_beet` | Sour beet | Food | Beet fermented in brine. Keeps for four months: food for the winter. | `plants/fermenting` | 1. Primitive tools | 2 / 1 | ok |
| `plants:grape` | Dark grapes | Food | Sweet and juicy. Dried on a rack they make raisins, pressed by hand red juice for wine. | `plants/grapes` | 0. Survival without tools | 3 / 2 | ok |
| `plants:white_grape` | White grapes | Food | Light and honey-sweet. Pressed by hand they make white juice for wine. | `plants/grapes` | 1. Primitive tools | 3 / 2 | ok |
| `plants:pink_grape` | Pink grapes | Food | Tart and fragrant. They give red juice as the dark ones do. | `plants/grapes` | 1. Primitive tools | 3 / 1 | ok |
| `plants:grape_cutting` | Dark grape cutting | Materials | Plant it at a trellis standing on soil, any time but winter. The vine grows up in ten days and bears year after year. | `plants/grapes` | 0. Survival without tools | 1 / 2 | ok |
| `plants:white_grape_cutting` | White grape cutting | Materials | Plant it at a trellis standing on soil, any time but winter. The vine grows up in ten days and bears year after year. | `plants/grapes` | 0. Survival without tools | 1 / 2 | ok |
| `plants:pink_grape_cutting` | Pink grape cutting | Materials | Plant it at a trellis standing on soil, any time but winter. The vine grows up in ten days and bears year after year. | `plants/grapes` | 0. Survival without tools | 1 / 2 | ok |
| `plants:raisins` | Raisins | Food | Grapes dried on a rack. They never spoil: good for the road and for the winter. | `plants/grapes` | 2. Wood, bone and leather | 1 / 1 | ok |
| `plants:grape_juice` | Grape juice | Food | Red juice pressed by hand. In a fermenting barrel it turns to red wine in five days. | `plants/grapes` | 0. Survival without tools | 2 / 1 | ok |
| `plants:grape_wine` | Red wine | Food | It makes one a little tipsy. Left in the fermenting barrel for two weeks more it becomes aged wine. | `plants/grapes` | 1. Primitive tools | 2 / 1 | ok |
| `plants:aged_wine` | Aged red wine | Food | Thick and rich after long days in the barrel. More filling than young wine, and it never spoils. | `plants/grapes` | 1. Primitive tools | 0 / 1 | ok |
| `plants:white_grape_juice` | White grape juice | Food | Light juice pressed by hand. In a fermenting barrel it turns to white wine in five days. | `plants/grapes` | 1. Primitive tools | 2 / 1 | ok |
| `plants:white_wine` | White wine | Food | It makes one a little tipsy. Left in the fermenting barrel for two weeks more it becomes aged wine. | `plants/grapes` | 1. Primitive tools | 2 / 1 | ok |
| `plants:aged_white_wine` | Aged white wine | Food | Golden after long days in the barrel. More filling than young wine, and it never spoils. | `plants/grapes` | 1. Primitive tools | 0 / 1 | ok |
| `plants:grape_trellis` | Grape trellis | Decor | Set it on soil and plant a grape cutting at it. Set side by side, trellises make a row. The vine needs no watering. | `plants/grapes` | 1. Primitive tools | 0 / 1 | ok |
| `plants:grape_lattice` | Grape lattice | Decor | It hangs on a wall just above the soil. A grape cutting planted at it climbs the wall. | `plants/grapes` | 1. Primitive tools | 0 / 1 | ok |
| `plants:grape_arbour` | Grape arbour | Decor | Walk under it into the shade. Vines grow up both sides and bear twice as many grapes as a trellis. | `plants/grapes` | 1. Primitive tools | 0 / 1 | ok |
| `plants:thyme` | Thyme sprigs | Materials |  | `plants/herbal_tea` | 0. Survival without tools | 1 / 3 | ok |
| `plants:mint` | Mint sprigs | Materials |  | `plants/herbal_tea` | 0. Survival without tools | 1 / 3 | ok |
| `plants:dried_thyme` | Dried thyme | Materials | A bunch dried on the rack. It keeps long; brewed with water it makes a warming tea. | `plants/herbal_tea` | 2. Wood, bone and leather | 0 / 4 | ok |
| `plants:dried_mint` | Dried mint | Materials | A bunch dried on the rack. It keeps long; brewed with water it makes a tea that gives strength. | `plants/herbal_tea` | 2. Wood, bone and leather | 0 / 3 | ok |
| `plants:thyme_tea` | Thyme tea | Materials | A hot cup that warms from inside: for a while the cold bites less. Good before a long road in winter. | `plants/herbal_tea` | 3. Pottery and early metalworking | 1 / 2 | warnings: 1 |
| `plants:mint_tea` | Mint tea | Materials | A fresh brew that brings strength back: stamina fills up, and for a while work tires less. | `plants/herbal_tea` | 3. Pottery and early metalworking | 1 / 1 | warnings: 1 |
| `plants:fireweed` | Fireweed leaves | Materials |  | `plants/herbal_tea` | 0. Survival without tools | 1 / 3 | ok |
| `plants:dried_fireweed` | Dried fireweed | Materials | Leaves dried on the rack. They keep long; brewed with water they make a tea that heals. | `plants/herbal_tea` | 2. Wood, bone and leather | 0 / 3 | ok |
| `plants:fireweed_tea` | Fireweed tea | Healing | A dark amber brew from the burns: it quenches thirst and slowly mends wounds. | `plants/herbal_tea` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:thyme_seeds` | Thyme seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/herbal_tea` | 0. Survival without tools | 1 / 2 | ok |
| `plants:mint_seeds` | Mint seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/herbal_tea` | 0. Survival without tools | 1 / 2 | ok |
| `plants:fireweed_seeds` | Fireweed seeds | Planting | Small seeds. Sow them on a bed or right on the grass in spring. | `plants/herbal_tea` | 0. Survival without tools | 1 / 2 | ok |
| `plants:herbal_blend` | Herbal blend | Healing | Thyme, mint and fireweed brewed together: it drives an illness out at once, warms, gives strength and mends a little. | `plants/herbal_tea` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:healing_balm` | Healing balm | Healing | The herbalist's best: nettle salve with thyme and moss. Heals the most and drives out an illness. | `plants/herbal_tea` | 3. Pottery and early metalworking | 0 / 2 | ok |
| `plants:golden_root_tea` | Golden root tea | Materials | A cup drives sleep off at once: good before a night on the road. | `plants/northern` | 5. Iron | 1 / 1 | ok |
| `plants:cloudberry_jam` | Cloudberry jam | Food | Amber berries boiled with honey. It eases a cold as a herbal tea does, and never spoils. | `plants/northern` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:dye_teal` | Blue-green dye | Materials | Boiled of copperwort leaves: dyes clothes and beads blue-green. | `plants/ore_dyes` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:dye_rust` | Rust dye | Materials | Boiled of rustwort leaves: dyes clothes and beads rust red. | `plants/ore_dyes` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:dye_slate` | Slate dye | Materials | Boiled of tinwort blades: dyes clothes and beads slate blue-grey. | `plants/ore_dyes` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:dye_silver` | Silver dye | Materials | Boiled of silverweed leaves: dyes clothes and beads silvery grey. | `plants/ore_dyes` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:dye_gold` | Gold dye | Materials | Boiled of goldbloom flowers: dyes clothes and beads deep gold. | `plants/ore_dyes` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:apple_pie` | Apple pie | Decor | Slices of apple laid like a rose, baked with honey. It can be set on a table. | `plants/pies` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:berry_pie` | Berry pie | Decor | Any berries with honey under a lattice of dough. It can be set on a table. | `plants/pies` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:fish_pie` | Fish pie | Decor | Baked in the shape of a fish, with a whole catch inside. Very filling. It can be set on a table. | `plants/pies` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:mushroom_pie` | Mushroom pie | Decor | Any mushrooms in a closed crust, a mushroom of dough on its lid. It can be set on a table. | `plants/pies` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:rosehip` | Rose hip | Food |  | `plants/rosehip` | 0. Survival without tools | 3 / 1 | ok |
| `plants:rosehip_frosted` | Frosted rose hips | Food | Picked after the frost: sweeter and more filling than in autumn, and they keep longer. | `plants/rosehip` | 0. Survival without tools | 2 / 1 | ok |
| `plants:rosehip_bush` | Rose hip bush | Planting |  | `plants/rosehip` | 1. Primitive tools | 1 / 2 | ok |
| `plants:rosehip_tea` | Rosehip tea | Healing | A tart red brew: it eases an illness and slowly mends wounds over a minute. | `plants/rosehip` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `plants:shrub_hedge` | Shrub hedge | Construction | Planted in a line as a fence, it grows up in three days. Shears give it its form. Golden in autumn, bare in winter. | `plants/hedge` | 2. Wood, bone and leather | 4 / 1 | ok |
| `plants:juniper_hedge` | Juniper hedge | Construction | Planted in a line as a fence, it grows up in three days. Shears give it its form. Green all the year round. | `plants/hedge` | 2. Wood, bone and leather | 4 / 1 | ok |
| `plants:rosehip_hedge` | Rosehip hedge | Construction | Planted in a line as a fence, it grows up in three days. Shears give it its form. In flower in summer, in red hips in autumn and winter. | `plants/hedge` | 2. Wood, bone and leather | 4 / 1 | ok |
| `plants:vegetable_stew` | Vegetable stew | Food | Turnip, carrot and peas boiled in a pot. Fills more than the vegetables eaten raw, and a hot bowl warms you for a while. | `plants/stew` | 3. Pottery and early metalworking | 1 / 5 | ok |
| `plants:mushroom_stew` | Mushroom stew | Food | Mushrooms and a turnip boiled in a pot. Thick and filling; a hot bowl warms you for a while. | `plants/stew` | 3. Pottery and early metalworking | 1 / 5 | ok |
| `plants:shchi` | Shchi | Food | Cabbage soup with potatoes and an onion. Filling and hot: warms you for a while. | `plants/stew` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `plants:borscht` | Borscht | Food | A red soup of beet, cabbage, potatoes and an onion. The most filling of the soups; warms you for a while. | `plants/stew` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `plants:fruit_tub` | Wooden tub for a tree | Decor | Plant a seed of an apple, a pear, a plum, a cherry or a lemon in it. The tree needs no watering; in a shut room it bears all year. The tub is carried with its tree. | `plants/tub_tree` | 5. Iron | 0 / 1 | ok |
| `plants:fruit_tub_clay` | Clay tub for a tree | Decor | A fired pot with a light band. A fruit tree grows in it as in a wooden tub, and it is carried with its tree. | `plants/tub_tree` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:fruit_tub_box` | Plank box for a tree | Decor | A square box on four posts. A fruit tree grows in it as in a wooden tub, and it is carried with its tree. | `plants/tub_tree` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `plants:lemon` | Lemon | Food | Sour and juicy. It grows wild in the oases; a seed of it makes a tree in a tub, green all year. | `plants/tub_tree` | 0. Survival without tools | 3 / 3 | ok |
| `plants:lemon_seeds` | Lemon seeds | Materials | Plant one in a tub for a tree. It keeps its leaves in winter, blooms and bears at the same time. | `plants/tub_tree` | 0. Survival without tools | 1 / 2 | ok |
| `plants:lemonade` | Lemonade | Food | Water with lemon and honey. It quenches thirst very well. | `plants/tub_tree` | 2. Wood, bone and leather | 1 / 1 | ok |
| `tools:crayfish_trap` | Crayfish trap | Stations | A drum of net on hoops with a funnel at each end. Set it on the bottom of a river or a lake one cell deep: at night crayfish crawl in by themselves, two or three by morning with bait (worms, raw meat or fish), seldom without. It holds eight, and they stay alive in it. | `tools/crayfish_trap` | 1. Primitive tools | 6 / 2 | ok |
| `tools:crayfish` | Crayfish | Materials | A live crayfish from a trap. Not eaten raw: boil it in a pot by a campfire. It keeps only a day out of the water. | `tools/crayfish_trap` | 0. Survival without tools | 2 / 5 | ok |
| `tools:boiled_crayfish` | Boiled crayfish | Food | Red from the pot, salty and sweet. A small, tasty bite. | `tools/crayfish_trap` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:crayfish_soup` | Crayfish soup | Food | A red broth of crayfish and carrot. Filling and warming. | `tools/crayfish_trap` | 3. Pottery and early metalworking | 1 / 2 | ok |
| `tools:well` | Well | Stations | A stone well with a windlass. Never runs dry: with a bucket in the bag, drink your fill and top up every vessel. | `tools/well` | 1. Primitive tools | 1 / 2 | ok |
| `tools:bucket` | Bucket | Tools | A wooden bucket. Draw water at a well, or fill it at fresh water. | `tools/well` | 1. Primitive tools | 1 / 3 | ok |
| `tools:bucket_full` | Bucket of water | Tools | A full bucket: lots of water, but heavy. | `tools/well` | 1. Primitive tools | 1 / 2 | ok |
| `tools:wind_chime` | Wind chime | Decor | Copper tubes hanging from a post. They swing in the wind and ring softly: the stronger the wind, the more often. Heard only nearby. | `tools/wind_chime` | 1. Primitive tools | 0 / 2 | warnings: 1 |
| `tools:window` | Window | Construction | A frame with glass for an opening in a wall. | `tools/window` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:window_1x2` | Window 1×2 | Construction | A tall glass window, one cell wide and two high. | `tools/window` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:window_2x1` | Window 2×1 | Construction | A wide glass window, two cells wide and one high. | `tools/window` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:window_2x2` | Window 2×2 | Construction | A big glass window, two cells wide and two high. | `tools/window` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:window_3x2` | Window 3×2 | Construction | A window the whole wall wide, three cells wide and two high. | `tools/window` | 3. Pottery and early metalworking | 0 / 1 | ok |
| `tools:rug_mat` | Little rug | Decor | A small rug two cells by one, for a doorway or a bedside. Lay it on the floor and tap it to weave in your own pattern of 16 by 8 points with dyes. Tap the side of a wall with it in the build mode to hang it there. | `tools/woven_rugs` | 2. Wood, bone and leather | 2 / 2 | ok |
| `tools:rug_mat_hung` | Little rug | Decor | A small rug two cells by one, for a doorway or a bedside. Lay it on the floor and tap it to weave in your own pattern of 16 by 8 points with dyes. Tap the side of a wall with it in the build mode to hang it there. | `tools/woven_rugs` | 2. Wood, bone and leather | 2 / 1 | ok |
| `tools:rug_wide` | Wide rug | Decor | A rug three cells by two. Lay it on the floor and tap it to weave in your own pattern of 24 by 16 points with dyes. Tap the side of a wall with it in the build mode to hang it there. | `tools/woven_rugs` | 2. Wood, bone and leather | 2 / 2 | ok |
| `tools:rug_wide_hung` | Wide rug | Decor | A rug three cells by two. Lay it on the floor and tap it to weave in your own pattern of 24 by 16 points with dyes. Tap the side of a wall with it in the build mode to hang it there. | `tools/woven_rugs` | 2. Wood, bone and leather | 2 / 1 | ok |
| `tools:rug_large` | Large rug | Decor | A big rug for a whole room, four cells by three. Lay it on the floor and tap it to weave in your own pattern of 32 by 24 points with dyes. Tap the side of a wall with it in the build mode to hang it there. | `tools/woven_rugs` | 2. Wood, bone and leather | 2 / 2 | ok |
| `tools:rug_large_hung` | Large rug | Decor | A big rug for a whole room, four cells by three. Lay it on the floor and tap it to weave in your own pattern of 32 by 24 points with dyes. Tap the side of a wall with it in the build mode to hang it there. | `tools/woven_rugs` | 2. Wood, bone and leather | 2 / 1 | ok |
| `tools:rug_runner` | Runner rug | Decor | A long narrow rug for a passage, four cells by one. Lay it on the floor and tap it to weave in your own pattern of 32 by 8 points with dyes. Tap the side of a wall with it in the build mode to hang it there. | `tools/woven_rugs` | 2. Wood, bone and leather | 2 / 2 | ok |
| `tools:rug_runner_hung` | Runner rug | Decor | A long narrow rug for a passage, four cells by one. Lay it on the floor and tap it to weave in your own pattern of 32 by 8 points with dyes. Tap the side of a wall with it in the build mode to hang it there. | `tools/woven_rugs` | 2. Wood, bone and leather | 2 / 1 | ok |
| `tools:zip_post` | Zip line post | Stations | A stout post with a brace, set in stones. Put one on each side of a gorge, or at the top and the foot of a slope, and string a rope between them. | `tools/zip_line` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:zip_trestle` | Zip line trestle | Stations | Two crossed logs held back by a guy rope. Holds one end of a zip line, like any of its posts. | `tools/zip_line` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:zip_gate` | Zip line gate | Stations | A gate of logs over a platform of planks. Holds one end of a zip line, like any of its posts. | `tools/zip_line` | 3. Pottery and early metalworking | 1 / 1 | ok |
| `tools:zip_rope` | Zip line rope | Tools | A strong rope with a copper roller, up to 48 cells long. Take it in hand and tap a post to tie it, then walk to the other post and tap that one. Tap a post with a rope on it to ride. | `tools/zip_line` | 3. Pottery and early metalworking | 1 / 2 | ok |

## Recipes (`recipes`, 623)

| Id | Title | Category | Description | Bundle | Era | Links out / in | Check |
|---|---|---|---|---|---|---|---|
| `biomes:dry_bouquet` | Dry bouquet | Decor |  | `biomes/steppe` | 0. Survival without tools | 2 / 0 | ok |
| `plants:fried_mushrooms` | Roast mushrooms | Food |  | `plants/mushrooms` | 0. Survival without tools | 2 / 0 | ok |
| `plants:baked_potato` | Baked potato | Food |  | `plants/potato` | 0. Survival without tools | 3 / 0 | ok |
| `materials:cord` | Cord | Materials |  | `materials/cord` | 0. Survival without tools | 2 / 0 | ok |
| `materials:coral_beads` | Coral beads | Clothes and bags |  | `materials/coral` | 1. Primitive tools | 3 / 0 | ok |
| `materials:coral_pendant` | Coral pendant | Clothes and bags |  | `materials/coral` | 1. Primitive tools | 3 / 0 | ok |
| `materials:table_coral` | Coral on a stand | Decor |  | `materials/coral` | 1. Primitive tools | 3 / 0 | ok |
| `plants:bandage` | Bandage | Healing |  | `plants/moss` | 0. Survival without tools | 3 / 0 | ok |
| `plants:poultice` | Poultice | Healing |  | `plants/moss` | 0. Survival without tools | 4 / 0 | ok |
| `resources:snowball` | Snowball | Tools |  | `resources/snow` | 0. Survival without tools | 2 / 0 | ok |
| `resources:campfire` | Campfire | Stations |  | `resources/wood` | 0. Survival without tools | 3 / 0 | ok |
| `animals:feeder` | Feeder | Stations |  | `animals/yard` | 1. Primitive tools | 3 / 0 | ok |
| `animals:waterer` | Waterer | Stations |  | `animals/yard` | 1. Primitive tools | 2 / 0 | ok |
| `animals:haystack` | Haystack | Stations |  | `animals/yard` | 1. Primitive tools | 3 / 0 | ok |
| `materials:log_wall` | Log wall | Blocks |  | `materials/log_wall` | 1. Primitive tools | 2 / 0 | ok |
| `materials:wattle` | Wattle | Blocks |  | `materials/wattle` | 0. Survival without tools | 2 / 0 | ok |
| `plants:snowman` | Snowman | Decor |  | `plants/snowman` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:kapok` | Kapok | Materials |  | `plants/ceiba` | 0. Survival without tools | 2 / 0 | ok |
| `plants:roasted_acorns` | Roasted acorns | Food |  | `plants/roasted_acorns` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `plants:spruce_wreath` | Spruce wreath | Decor |  | `plants/winter_decor` | 1. Primitive tools | 4 / 0 | ok |
| `plants:spruce_garland` | Spruce garland | Decor |  | `plants/winter_decor` | 1. Primitive tools | 4 / 0 | ok |
| `tools:big_snare` | Big snare | Stations |  | `tools/big_snare` | 1. Primitive tools | 3 / 0 | ok |
| `tools:boundary_post` | Boundary post | Construction |  | `tools/boundary_post` | 1. Primitive tools | 4 / 0 | ok |
| `tools:carved_pole` | Carved pole | Furniture |  | `tools/carved_pole` | 1. Primitive tools | 2 / 0 | ok |
| `tools:fence` | Fence | Construction |  | `tools/fence` | 1. Primitive tools | 3 / 0 | ok |
| `tools:wicket` | Wicket | Construction |  | `tools/fence` | 1. Primitive tools | 3 / 0 | ok |
| `tools:gate` | Gate | Construction |  | `tools/fence` | 1. Primitive tools | 3 / 0 | ok |
| `tools:fiber_hat` | Woven hat | Clothes and bags |  | `tools/fiber_clothes` | 0. Survival without tools | 2 / 0 | ok |
| `tools:straw_hat` | Straw hat | Clothes and bags |  | `tools/fiber_clothes` | 1. Primitive tools | 3 / 0 | ok |
| `tools:grass_cape` | Grass cape | Clothes and bags |  | `tools/fiber_clothes` | 1. Primitive tools | 3 / 0 | ok |
| `tools:leg_wraps` | Leg wraps | Clothes and bags |  | `tools/fiber_clothes` | 1. Primitive tools | 3 / 0 | ok |
| `tools:bast_shoes` | Bast shoes | Clothes and bags |  | `tools/fiber_clothes` | 1. Primitive tools | 3 / 0 | ok |
| `tools:fiber_tunic` | Fiber tunic | Clothes and bags |  | `tools/fiber_clothes` | 1. Primitive tools | 3 / 0 | ok |
| `tools:fish_trap` | Fish trap | Stations |  | `tools/fish_trap` | 1. Primitive tools | 3 / 0 | ok |
| `tools:fishing_rod` | Fishing rod | Tools |  | `tools/fishing_rod` | 1. Primitive tools | 4 / 0 | ok |
| `tools:bait` | Bait | Materials |  | `tools/fishing_rod` | 0. Survival without tools | 2 / 0 | ok |
| `tools:ladder` | Ladder | Construction |  | `tools/ladder` | 1. Primitive tools | 3 / 0 | ok |
| `tools:pit_cover` | Pit cover | Stations |  | `tools/pit_trap` | 0. Survival without tools | 3 / 0 | ok |
| `tools:cord_sling` | Sling | Tools |  | `tools/sling` | 1. Primitive tools | 3 / 0 | ok |
| `tools:sling_stone` | Pebbles | Materials |  | `tools/sling` | 0. Survival without tools | 2 / 0 | ok |
| `tools:snare` | Bird snare | Stations |  | `tools/snare` | 1. Primitive tools | 3 / 0 | ok |
| `tools:torch` | Torch | Light |  | `tools/torch` | 0. Survival without tools | 3 / 0 | ok |
| `tools:trap` | Live trap | Stations |  | `tools/trap` | 1. Primitive tools | 3 / 0 | ok |
| `tools:weather_vane` | Weather vane | Stations |  | `tools/weather_vane` | 1. Primitive tools | 4 / 0 | ok |
| `tools:whetstone` | Whetstone | Tools |  | `tools/whetstone` | 0. Survival without tools | 3 / 0 | ok |
| `tools:wicker_bag` | Woven pouch | Clothes and bags |  | `tools/wicker_bag` | 1. Primitive tools | 3 / 0 | ok |
| `tools:wicker_chair` | Wicker armchair | Furniture |  | `tools/wicker_furniture` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:wicker_screen` | Folding screen | Decor |  | `tools/wicker_furniture` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:workbench` | Workbench | Stations |  | `tools/workbench` | 1. Primitive tools | 3 / 0 | ok |
| `animals:roasted_fish` | Roast fish | Food |  | `animals/fish` | 1. Primitive tools | 3 / 0 | ok |
| `animals:salmon_roe` | Red roe (cut up a salmon with roe) | Food |  | `animals/fish` | 1. Primitive tools | 2 / 0 | ok |
| `animals:trophy_board` | Trophy board | Decor |  | `animals/fish` | 1. Primitive tools | 4 / 0 | ok |
| `animals:cord_net` | Insect net | Tools |  | `animals/insects` | 1. Primitive tools | 3 / 0 | ok |
| `animals:insect_frame` | Insect frame | Decor |  | `animals/insects` | 1. Primitive tools | 3 / 0 | ok |
| `animals:insect_case` | Insect case | Decor |  | `animals/insects` | 1. Primitive tools | 4 / 0 | ok |
| `materials:cut_basalt` | Cut basalt | Blocks |  | `materials/cut_basalt` | 5. Iron | 3 / 0 | ok |
| `materials:cut_stone` | Cut stone | Blocks |  | `materials/cut_stone` | 1. Primitive tools | 3 / 0 | ok |
| `materials:paving` | Setts | Blocks |  | `materials/cut_stone` | 1. Primitive tools | 3 / 0 | ok |
| `materials:whitewash` | Whitewashed stone | Blocks |  | `materials/cut_stone` | 1. Primitive tools | 4 / 0 | ok |
| `tools:banner_small` | Wall flag | Decor |  | `tools/banner` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:banner` | Team banner | Decor |  | `tools/banner` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:banner_large` | Great banner | Decor |  | `tools/banner` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:big_chest` | Big chest | Furniture |  | `tools/big_chest` | 1. Primitive tools | 4 / 0 | ok |
| `tools:bloomery` | Bloomery | Stations |  | `tools/bloomery` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:wooden_bow` | Wooden bow | Tools |  | `tools/bow` | 1. Primitive tools | 4 / 0 | ok |
| `tools:arrow` | Arrows | Materials |  | `tools/bow` | 1. Primitive tools | 5 / 0 | ok |
| `tools:arrow_from_feather` | Fletched arrows | Materials |  | `tools/bow` | 1. Primitive tools | 5 / 0 | ok |
| `tools:carved_door_sun` | Carved door “Sun” | Construction |  | `tools/carved_wood` | 1. Primitive tools | 3 / 0 | ok |
| `tools:carved_door_sun_2x2` | Carved door 2×2 “Sun” | Construction |  | `tools/carved_wood` | 1. Primitive tools | 3 / 0 | ok |
| `tools:carved_door_vine` | Carved door “Branch” | Construction |  | `tools/carved_wood` | 1. Primitive tools | 3 / 0 | ok |
| `tools:carved_door_vine_2x2` | Carved door 2×2 “Branch” | Construction |  | `tools/carved_wood` | 1. Primitive tools | 3 / 0 | ok |
| `tools:carved_door_rhomb` | Carved door “Lozenges” | Construction |  | `tools/carved_wood` | 1. Primitive tools | 3 / 0 | ok |
| `tools:carved_door_rhomb_2x2` | Carved door 2×2 “Lozenges” | Construction |  | `tools/carved_wood` | 1. Primitive tools | 3 / 0 | ok |
| `tools:carved_shutters_sun` | Carved shutters “Sun” | Decor |  | `tools/carved_wood` | 1. Primitive tools | 3 / 0 | ok |
| `tools:carved_shutters_vine` | Carved shutters “Branch” | Decor |  | `tools/carved_wood` | 1. Primitive tools | 3 / 0 | ok |
| `tools:carved_shutters_rhomb` | Carved shutters “Lozenges” | Decor |  | `tools/carved_wood` | 1. Primitive tools | 3 / 0 | ok |
| `tools:cellar_bin` | Cellar bin | Furniture |  | `tools/cellar_bin` | 1. Primitive tools | 4 / 0 | ok |
| `tools:chest` | Chest | Furniture |  | `tools/chest` | 1. Primitive tools | 3 / 0 | ok |
| `tools:travel_box` | Box for travellers | Furniture |  | `tools/chest` | 1. Primitive tools | 3 / 0 | ok |
| `tools:bandana` | Bandana | Clothes and bags |  | `tools/cloth_clothes` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:hood` | Hood | Clothes and bags |  | `tools/cloth_clothes` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:linen_shirt` | Linen shirt | Clothes and bags |  | `tools/cloth_clothes` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:kilt` | Kilt | Clothes and bags |  | `tools/cloth_clothes` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:linen_trousers` | Linen trousers | Clothes and bags |  | `tools/cloth_clothes` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:door` | Door | Construction |  | `tools/door` | 1. Primitive tools | 3 / 0 | ok |
| `tools:door_2x2` | Door 2×2 | Construction |  | `tools/door` | 1. Primitive tools | 3 / 0 | ok |
| `tools:door_2x3` | Door 2×3 | Construction |  | `tools/door` | 1. Primitive tools | 3 / 0 | ok |
| `tools:door_3x3` | Gate 3×3 | Construction |  | `tools/door` | 1. Primitive tools | 3 / 0 | ok |
| `tools:drying_rack` | Drying rack | Stations |  | `tools/drying_rack` | 1. Primitive tools | 4 / 0 | ok |
| `animals:raw_meat_from_small_carcass` | Raw meat (butcher a small carcass) | Food |  | `animals/game` | 0. Survival without tools | 4 / 0 | ok |
| `animals:raw_meat_from_carcass` | Raw meat (butcher a carcass) | Food |  | `animals/game` | 1. Primitive tools | 6 / 0 | ok |
| `animals:roasted_meat` | Roast meat | Food |  | `animals/game` | 0. Survival without tools | 4 / 0 | ok |
| `animals:jerky` | Jerky | Food |  | `animals/game` | 2. Wood, bone and leather | 3 / 0 | ok |
| `animals:raw_meat_from_bear_carcass` | Raw meat (butcher a bear) | Food |  | `animals/bear` | 1. Primitive tools | 6 / 0 | ok |
| `animals:bird_call` | Bird call | Materials |  | `animals/flocks` | 1. Primitive tools | 3 / 0 | ok |
| `animals:raw_meat_from_goose_carcass` | Raw meat (butcher a goose) | Food |  | `animals/flocks` | 0. Survival without tools | 5 / 0 | ok |
| `animals:goose_with_apples` | Goose with apples | Food |  | `animals/flocks` | 0. Survival without tools | 5 / 0 | ok |
| `animals:down_jacket` | Down jacket | Clothes and bags |  | `animals/flocks` | 2. Wood, bone and leather | 5 / 0 | ok |
| `animals:raw_meat_from_moose_carcass` | Raw meat (butcher a moose) | Food |  | `animals/moose` | 1. Primitive tools | 5 / 0 | ok |
| `animals:salted_meat` | Salted meat | Food |  | `animals/salting` | 0. Survival without tools | 3 / 0 | ok |
| `animals:salted_fish` | Salted fish | Food |  | `animals/salting` | 1. Primitive tools | 2 / 0 | ok |
| `animals:smokehouse` | Smokehouse | Stations |  | `animals/smoking` | 1. Primitive tools | 6 / 0 | ok |
| `animals:smoked_meat` | Smoked meat | Food |  | `animals/smoking` | 1. Primitive tools | 3 / 0 | ok |
| `animals:smoked_fish` | Smoked fish | Food |  | `animals/smoking` | 1. Primitive tools | 2 / 0 | ok |
| `animals:raw_meat_from_pig_carcass` | Raw meat (butcher a pig) | Food |  | `animals/pig` | 1. Primitive tools | 6 / 0 | ok |
| `animals:salted_lard` | Salted lard | Food |  | `animals/pig` | 1. Primitive tools | 3 / 0 | ok |
| `animals:smoked_lard` | Smoked lard | Food |  | `animals/pig` | 1. Primitive tools | 3 / 0 | ok |
| `animals:truffle_roast` | Roast with truffle | Food |  | `animals/pig` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `materials:bone_glue` | Bone glue | Materials |  | `materials/bone_glue` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `materials:leather` | Leather | Materials |  | `materials/leather` | 2. Wood, bone and leather | 4 / 0 | ok |
| `materials:paper` | Paper | Materials |  | `materials/paper` | 2. Wood, bone and leather | 3 / 0 | ok |
| `plants:dried_berries` | Dried berries | Food |  | `plants/dried_fruit` | 2. Wood, bone and leather | 2 / 0 | ok |
| `plants:dried_mushrooms` | Dried mushrooms | Food |  | `plants/dried_fruit` | 2. Wood, bone and leather | 2 / 0 | ok |
| `plants:pastila` | Apple pastila | Food |  | `plants/dried_fruit` | 2. Wood, bone and leather | 3 / 0 | ok |
| `plants:pastila_from_berries` | Berry pastila | Food |  | `plants/dried_fruit` | 2. Wood, bone and leather | 3 / 0 | ok |
| `plants:nettle_salve` | Nettle salve | Healing |  | `plants/nettle` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:dried_pears` | Dried pears | Food |  | `plants/pear` | 2. Wood, bone and leather | 3 / 0 | ok |
| `plants:prunes` | Prunes | Food |  | `plants/plum` | 2. Wood, bone and leather | 3 / 0 | ok |
| `plants:puffball_powder` | Puffball powder | Healing |  | `plants/puffball` | 2. Wood, bone and leather | 3 / 0 | ok |
| `plants:bone_glue_from_sundew` | Sundew glue | Materials |  | `plants/sundew` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `resources:planks_from_driftwood` | Plank of driftwood | Blocks |  | `resources/flotsam` | 1. Primitive tools | 3 / 0 | ok |
| `resources:dried_seaweed` | Dried seaweed | Food |  | `resources/flotsam` | 2. Wood, bone and leather | 3 / 0 | ok |
| `plants:compost_bin` | Compost bin | Stations |  | `plants/compost` | 1. Primitive tools | 5 / 0 | ok |
| `plants:compost_from_rot` | Compost from rot | Materials |  | `plants/compost` | 1. Primitive tools | 3 / 0 | ok |
| `plants:compost_from_seaweed` | Compost from seaweed | Materials |  | `plants/compost` | 1. Primitive tools | 3 / 0 | ok |
| `plants:compost_from_fiber` | Compost from grass | Materials |  | `plants/compost` | 1. Primitive tools | 3 / 0 | ok |
| `animals:compost_from_manure` | Compost from manure | Materials |  | `animals/manure` | 1. Primitive tools | 4 / 0 | ok |
| `plants:compost_from_weeds` | Compost from weeds | Materials |  | `plants/weeds` | 1. Primitive tools | 3 / 0 | ok |
| `plants:fiber_from_weeds` | Fibre from weeds | Materials |  | `plants/weeds` | 0. Survival without tools | 2 / 0 | ok |
| `tools:bear_cloak` | Bear cloak | Clothes and bags |  | `tools/bear_cloak` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:grass_mat` | Grass bedding | Furniture |  | `tools/bedding` | 1. Primitive tools | 3 / 0 | ok |
| `tools:fur_bedroll` | Fur sleeping bag | Furniture |  | `tools/bedding` | 1. Primitive tools | 3 / 0 | ok |
| `tools:game_board` | Game board | Decor |  | `tools/board_games` | 1. Primitive tools | 3 / 0 | ok |
| `tools:game_table` | Game table | Decor |  | `tools/board_games` | 1. Primitive tools | 4 / 0 | ok |
| `tools:card_deck` | Pack of cards | Decor |  | `tools/board_games` | 2. Wood, bone and leather | 2 / 0 | ok |
| `tools:card_table` | Card table | Decor |  | `tools/board_games` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:blank_book` | Blank book | Materials |  | `tools/books` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:cache_box` | Treasure chest | Furniture |  | `tools/cache` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:tallow_candle` | Tallow candle | Light |  | `tools/candle` | 1. Primitive tools | 3 / 0 | ok |
| `plants:baked_pumpkin` | Baked pumpkin | Food |  | `plants/pumpkin` | 0. Survival without tools | 3 / 0 | ok |
| `plants:pumpkin_lantern` | Pumpkin lantern | Light |  | `plants/pumpkin` | 1. Primitive tools | 3 / 0 | ok |
| `plants:pumpkin_scarecrow` | Pumpkin scarecrow | Decor |  | `plants/pumpkin` | 2. Wood, bone and leather | 6 / 0 | ok |
| `tools:canvas_backpack` | Canvas backpack | Clothes and bags |  | `tools/canvas_backpack` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:composite_bow` | Composite bow | Tools |  | `tools/composite_bow` | 3. Pottery and early metalworking | 6 / 0 | ok |
| `tools:arrow_from_bone` | Bone-tipped arrows | Materials |  | `tools/composite_bow` | 1. Primitive tools | 5 / 0 | ok |
| `tools:figurine_hare` | Carved hare | Decor |  | `tools/figurines` | 1. Primitive tools | 2 / 0 | ok |
| `tools:figurine_duck` | Carved duck | Decor |  | `tools/figurines` | 1. Primitive tools | 2 / 0 | ok |
| `tools:figurine_horse` | Carved horse | Decor |  | `tools/figurines` | 1. Primitive tools | 2 / 0 | ok |
| `tools:figurine_person` | Carved figure | Decor |  | `tools/figurines` | 1. Primitive tools | 2 / 0 | ok |
| `tools:figurine_fox` | Carved fox | Decor |  | `tools/figurines` | 1. Primitive tools | 2 / 0 | ok |
| `tools:figurine_deer` | Carved deer | Decor |  | `tools/figurines` | 1. Primitive tools | 2 / 0 | ok |
| `tools:figurine_bear` | Carved bear | Decor |  | `tools/figurines` | 1. Primitive tools | 2 / 0 | ok |
| `tools:figurine_shelf` | Figurine shelf | Furniture |  | `tools/figurines` | 1. Primitive tools | 3 / 0 | ok |
| `tools:fireplace` | Fireplace | Stations |  | `tools/fireplace` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:floating_lantern` | Floating lanterns | Light |  | `tools/floating_lantern` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:forge` | Forge | Stations |  | `tools/forge` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:copper_bar` | Copper ingot | Materials |  | `tools/forge` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `materials:glass` | Glass | Materials |  | `materials/glass` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `materials:iron_bloom` | Bloom | Materials |  | `materials/iron` | 5. Iron | 4 / 0 | ok |
| `materials:iron_bar` | Iron ingot | Materials |  | `materials/iron` | 5. Iron | 4 / 0 | ok |
| `animals:packs` | Packs | Materials |  | `animals/donkey` | 2. Wood, bone and leather | 5 / 0 | ok |
| `animals:cart` | Cart | Materials |  | `animals/donkey` | 5. Iron | 6 / 0 | ok |
| `animals:saddle` | Saddle | Materials |  | `animals/horse` | 5. Iron | 6 / 0 | ok |
| `animals:saddlebags` | Saddlebags | Materials |  | `animals/horse` | 2. Wood, bone and leather | 5 / 0 | ok |
| `materials:steel_bar` | Steel ingot | Materials |  | `materials/steel` | 5. Iron | 4 / 0 | ok |
| `materials:tin_bar` | Tin ingot | Materials |  | `materials/tin` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `resources:post_bottle` | Bottle for a message | Materials |  | `resources/bottle` | 0. Survival without tools | 3 / 0 | ok |
| `resources:glass_bottle` | Glass bottle | Materials |  | `resources/bottle` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:anvil` | Anvil | Stations |  | `tools/anvil` | 5. Iron | 4 / 0 | ok |
| `materials:gold_bar` | Gold ingot | Materials |  | `materials/gold` | 4. Bronze | 4 / 0 | ok |
| `materials:gold_block` | Gold block | Blocks |  | `materials/gold` | 5. Iron | 3 / 0 | ok |
| `materials:platinum_bar` | Platinum ingot | Materials |  | `materials/platinum` | 4. Bronze | 4 / 0 | ok |
| `materials:platinum_block` | Platinum block | Blocks |  | `materials/platinum` | 5. Iron | 3 / 0 | ok |
| `materials:silver_bar` | Silver ingot | Materials |  | `materials/silver` | 4. Bronze | 4 / 0 | ok |
| `materials:silver_block` | Silver block | Blocks |  | `materials/silver` | 5. Iron | 3 / 0 | ok |
| `tools:bellows` | Bellows | Stations |  | `tools/bellows` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:turquoise_beads` | Turquoise beads | Clothes and bags |  | `tools/gems` | 5. Iron | 3 / 0 | ok |
| `tools:amethyst_pendant` | Amethyst pendant | Clothes and bags |  | `tools/gems` | 5. Iron | 5 / 0 | ok |
| `tools:topaz_bracelet` | Topaz bracelet | Clothes and bags |  | `tools/gems` | 5. Iron | 4 / 0 | ok |
| `tools:emerald_ring` | Emerald ring | Clothes and bags |  | `tools/gems` | 5. Iron | 4 / 0 | ok |
| `tools:ruby_diadem` | Ruby diadem | Clothes and bags |  | `tools/gems` | 6. Steel | 4 / 0 | ok |
| `tools:glow_lamp_empty` | Glass jar | Materials |  | `tools/glow_lamp` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:glow_lamp` | Mushroom lamp | Light |  | `tools/glow_lamp` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:gold_pan` | Gold pan | Tools |  | `tools/gold_pan` | 1. Primitive tools | 2 / 0 | ok |
| `tools:gold_pan_from_planks` | Gold pan of planks | Tools |  | `tools/gold_pan` | 1. Primitive tools | 3 / 0 | ok |
| `tools:copper_gold_pan` | Copper gold pan | Tools |  | `tools/gold_pan` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:gold_bar_from_gold_grain` | Gold bar from grains | Materials |  | `tools/gold_pan` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:grapple` | Rope with a grappling hook | Tools |  | `tools/grapple` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:greenhouse` | Greenhouse | Stations |  | `tools/greenhouse` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:hatch` | Hatch | Construction |  | `tools/hatch` | 1. Primitive tools | 3 / 0 | ok |
| `tools:hatch_2x2` | Hatch 2×2 | Construction |  | `tools/hatch` | 1. Primitive tools | 3 / 0 | ok |
| `tools:fur_hat` | Fur hat | Clothes and bags |  | `tools/hide_clothes` | 1. Primitive tools | 4 / 0 | ok |
| `tools:fur_coat` | Fur coat | Clothes and bags |  | `tools/hide_clothes` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:leather_trousers` | Leather trousers | Clothes and bags |  | `tools/hide_clothes` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:fur_boots` | Fur boots | Clothes and bags |  | `tools/hide_clothes` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:leather_hat` | Leather hat | Clothes and bags |  | `tools/hide_clothes` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:leather_vest` | Leather vest | Clothes and bags |  | `tools/hide_clothes` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:apron` | Leather apron | Clothes and bags |  | `tools/hide_clothes` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:sandals` | Sandals | Clothes and bags |  | `tools/hide_clothes` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:moccasins` | Moccasins | Clothes and bags |  | `tools/hide_clothes` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:high_boots` | High boots | Clothes and bags |  | `tools/hide_clothes` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:stone_hoe` | Stone hoe | Tools |  | `tools/hoe` | 1. Primitive tools | 4 / 0 | ok |
| `tools:copper_hoe` | Copper hoe | Tools |  | `tools/hoe` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:iron_hoe` | Iron hoe | Tools |  | `tools/hoe` | 5. Iron | 4 / 0 | ok |
| `tools:ice_lantern` | Ice lantern | Light |  | `tools/ice_carving` | 1. Primitive tools | 3 / 0 | ok |
| `tools:ice_swan` | Ice swan | Furniture |  | `tools/ice_carving` | 1. Primitive tools | 2 / 0 | ok |
| `tools:ice_deer` | Ice deer | Furniture |  | `tools/ice_carving` | 1. Primitive tools | 2 / 0 | ok |
| `tools:ice_mammoth` | Ice mammoth | Furniture |  | `tools/ice_carving` | 1. Primitive tools | 2 / 0 | ok |
| `tools:berry_ice` | Berry ice | Food |  | `tools/ice_carving` | 1. Primitive tools | 2 / 0 | ok |
| `tools:ice_pick` | Ice pick | Tools |  | `tools/ice_fishing` | 1. Primitive tools | 4 / 0 | ok |
| `tools:ice_auger` | Ice auger | Tools |  | `tools/ice_fishing` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:winter_rod` | Winter rod | Tools |  | `tools/ice_fishing` | 1. Primitive tools | 4 / 0 | ok |
| `tools:ivory_axe` | Ivory-handled axe | Tools |  | `tools/ivory` | 6. Steel | 4 / 0 | ok |
| `tools:ivory_pickaxe` | Ivory-handled pickaxe | Tools |  | `tools/ivory` | 6. Steel | 4 / 0 | ok |
| `tools:ivory_shovel` | Ivory-handled shovel | Tools |  | `tools/ivory` | 6. Steel | 4 / 0 | ok |
| `tools:ivory_knife` | Ivory-handled knife | Tools |  | `tools/ivory` | 6. Steel | 4 / 0 | ok |
| `tools:ivory_sword` | Ivory-handled sword | Tools |  | `tools/ivory` | 6. Steel | 4 / 0 | ok |
| `tools:ivory_flute` | Ivory flute | Music |  | `tools/ivory` | 5. Iron | 2 / 0 | ok |
| `tools:ivory_seal` | Ivory seal | Decor |  | `tools/ivory` | 5. Iron | 2 / 0 | ok |
| `tools:ivory_owl` | Ivory owl | Decor |  | `tools/ivory` | 5. Iron | 2 / 0 | ok |
| `tools:ivory_mammoth` | Ivory mammoth | Decor |  | `tools/ivory` | 5. Iron | 2 / 0 | ok |
| `tools:tusk_arch` | Tusk arch | Furniture |  | `tools/ivory` | 5. Iron | 4 / 0 | ok |
| `tools:shell_beads` | Shell beads | Clothes and bags |  | `tools/jewellery` | 1. Primitive tools | 3 / 0 | ok |
| `tools:tooth_necklace` | Tooth necklace | Clothes and bags |  | `tools/jewellery` | 1. Primitive tools | 3 / 0 | ok |
| `tools:bone_amulet` | Bone amulet | Clothes and bags |  | `tools/jewellery` | 1. Primitive tools | 3 / 0 | ok |
| `tools:bracelet` | Braided bracelet | Clothes and bags |  | `tools/jewellery` | 1. Primitive tools | 2 / 0 | ok |
| `tools:copper_ring` | Copper ring | Clothes and bags |  | `tools/jewellery` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:hair_feather` | Feather ornament | Clothes and bags |  | `tools/jewellery` | 1. Primitive tools | 3 / 0 | ok |
| `tools:kiln` | Kiln | Stations |  | `tools/kiln` | 1. Primitive tools | 4 / 0 | ok |
| `tools:brick` | Brick | Blocks |  | `tools/kiln` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:charcoal` | Charcoal | Materials |  | `tools/kiln` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `materials:tar` | Tar | Materials |  | `materials/tar` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:raft` | Raft | Tools |  | `tools/boats` | 1. Primitive tools | 3 / 0 | ok |
| `tools:boat` | Rowing boat | Tools |  | `tools/boats` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:drip_barrel` | Drip barrel | Stations |  | `tools/drip_barrel` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:fire_arrow` | Fire arrows | Materials |  | `tools/fire_arrow` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:small_fishing_net` | Small fishing net | Tools |  | `tools/fishing_net` | 1. Primitive tools | 3 / 0 | ok |
| `tools:fishing_net` | Fishing net | Tools |  | `tools/fishing_net` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:big_fishing_net` | Big fishing net | Tools |  | `tools/fishing_net` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:kite` | Kite | Tools |  | `tools/kite` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:lantern` | Lantern | Light |  | `tools/lantern` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:leather_bag` | Leather bag | Clothes and bags |  | `tools/leather_bag` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:leather_sling` | Leather sling | Tools |  | `tools/leather_sling` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:bone_leister` | Fish spear | Tools |  | `tools/leister` | 1. Primitive tools | 4 / 0 | ok |
| `tools:long_rope` | Long rope | Tools |  | `tools/long_rope` | 5. Iron | 4 / 0 | ok |
| `tools:loom` | Loom | Stations |  | `tools/loom` | 1. Primitive tools | 5 / 0 | ok |
| `tools:cloth_from_cord` | Coarse cloth | Materials |  | `tools/loom` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:table` | Table | Furniture |  | `tools/furniture` | 1. Primitive tools | 3 / 0 | ok |
| `tools:stool` | Stool | Furniture |  | `tools/furniture` | 1. Primitive tools | 3 / 0 | ok |
| `tools:wooden_bed` | Bed | Furniture |  | `tools/furniture` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:cupboard` | Cupboard | Furniture |  | `tools/furniture` | 1. Primitive tools | 3 / 0 | ok |
| `tools:wide_cupboard` | Wide cupboard | Furniture |  | `tools/furniture` | 1. Primitive tools | 3 / 0 | ok |
| `tools:barrel` | Barrel | Furniture |  | `tools/furniture` | 1. Primitive tools | 4 / 0 | ok |
| `tools:rug` | Rug | Decor |  | `tools/furniture` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:pillow` | Pillow | Furniture |  | `tools/furniture` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:wooden_chair` | Chair | Furniture |  | `tools/furniture` | 1. Primitive tools | 3 / 0 | ok |
| `tools:wooden_bench` | Bench | Furniture |  | `tools/furniture` | 1. Primitive tools | 3 / 0 | ok |
| `tools:hide_rug` | Hide rug | Decor |  | `tools/furniture` | 1. Primitive tools | 3 / 0 | ok |
| `tools:wall_hide` | Hide on the wall | Decor |  | `tools/furniture` | 1. Primitive tools | 5 / 0 | ok |
| `tools:brine_tub` | Brine tub | Furniture |  | `tools/furniture` | 1. Primitive tools | 5 / 0 | ok |
| `tools:stone_bench` | Stone bench | Furniture |  | `tools/furniture` | 1. Primitive tools | 3 / 0 | ok |
| `tools:stone_table` | Stone table | Furniture |  | `tools/furniture` | 1. Primitive tools | 3 / 0 | ok |
| `tools:stone_bed` | Stone bed | Furniture |  | `tools/furniture` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:iron_chair` | Iron chair | Furniture |  | `tools/furniture` | 5. Iron | 4 / 0 | ok |
| `tools:iron_bed` | Iron bed | Furniture |  | `tools/furniture` | 5. Iron | 4 / 0 | ok |
| `tools:iron_safe` | Safe | Furniture |  | `tools/furniture` | 5. Iron | 3 / 0 | ok |
| `tools:brick_stove` | Dutch stove | Stations |  | `tools/furniture` | 5. Iron | 5 / 0 | ok |
| `tools:door_wreath` | Door wreath | Decor |  | `tools/furniture` | 1. Primitive tools | 3 / 0 | ok |
| `tools:bookcase` | Bookcase | Furniture |  | `tools/furniture` | 1. Primitive tools | 3 / 0 | ok |
| `tools:wide_bookcase` | Wide bookcase | Furniture |  | `tools/furniture` | 1. Primitive tools | 3 / 0 | ok |
| `tools:wall_shelf` | Wall shelf | Decor |  | `tools/furniture` | 1. Primitive tools | 4 / 0 | ok |
| `tools:feather_bed` | Feather bed | Furniture |  | `tools/kapok` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:pillow_from_kapok` | Kapok pillow | Furniture |  | `tools/kapok` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:swim_vest` | Swimming vest | Clothes and bags |  | `tools/kapok` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:sky_knife` | Sky iron knife | Tools |  | `tools/meteorite` | 5. Iron | 4 / 0 | ok |
| `tools:pallasite_lamp` | Pallasite lamp | Decor |  | `tools/meteorite` | 5. Iron | 5 / 0 | ok |
| `tools:singing_bowl` | Singing bowl | Decor |  | `tools/meteorite` | 5. Iron | 4 / 0 | ok |
| `tools:sky_shard` | Piece of the sky | Decor |  | `tools/meteorite` | 5. Iron | 4 / 0 | ok |
| `tools:mosaic_small` | Small mosaic tile | Decor |  | `tools/mosaic` | 1. Primitive tools | 3 / 0 | ok |
| `tools:mosaic` | Mosaic tile | Decor |  | `tools/mosaic` | 1. Primitive tools | 3 / 0 | ok |
| `tools:mosaic_large` | Large mosaic tile | Decor |  | `tools/mosaic` | 1. Primitive tools | 3 / 0 | ok |
| `tools:white_pebbles` | White pebbles | Materials |  | `tools/mosaic` | 1. Primitive tools | 3 / 0 | ok |
| `tools:grey_pebbles` | Grey pebbles | Materials |  | `tools/mosaic` | 1. Primitive tools | 3 / 0 | ok |
| `tools:black_pebbles` | Black pebbles | Materials |  | `tools/mosaic` | 5. Iron | 3 / 0 | ok |
| `tools:red_pebbles` | Red pebbles | Materials |  | `tools/mosaic` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:yellow_pebbles` | Yellow pebbles | Materials |  | `tools/mosaic` | 1. Primitive tools | 3 / 0 | ok |
| `tools:teal_pebbles` | Teal pebbles | Materials |  | `tools/mosaic` | 5. Iron | 3 / 0 | ok |
| `tools:green_pebbles` | Green pebbles | Materials |  | `tools/mosaic` | 5. Iron | 3 / 0 | ok |
| `tools:violet_pebbles` | Violet pebbles | Materials |  | `tools/mosaic` | 5. Iron | 3 / 0 | ok |
| `tools:blank_note` | Blank notes | Materials |  | `tools/notes` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:note_board` | Note board | Furniture |  | `tools/notes` | 1. Primitive tools | 4 / 0 | ok |
| `tools:wall_note_board` | Wall note board | Furniture |  | `tools/notes` | 1. Primitive tools | 3 / 0 | ok |
| `tools:obsidian_knife` | Obsidian knife | Tools |  | `tools/obsidian` | 6. Steel | 5 / 0 | ok |
| `tools:obsidian_sword` | Obsidian sword | Tools |  | `tools/obsidian` | 6. Steel | 5 / 0 | ok |
| `tools:mirror_obsidian` | Obsidian mirror | Decor |  | `tools/obsidian` | 6. Steel | 4 / 0 | ok |
| `tools:canvas_small` | Small canvas | Decor |  | `tools/paintings` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:canvas_wide` | Wide canvas | Decor |  | `tools/paintings` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:canvas_tall` | Tall canvas | Decor |  | `tools/paintings` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:canvas_large` | Large canvas | Decor |  | `tools/paintings` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:canvas_mini` | Tiny canvas | Decor |  | `tools/paintings` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:canvas_mini_wide` | Strip canvas | Decor |  | `tools/paintings` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:canvas_mini_tall` | Narrow canvas | Decor |  | `tools/paintings` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:canvas_broad` | Broad canvas | Decor |  | `tools/paintings` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:canvas_upright` | Full-length canvas | Decor |  | `tools/paintings` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:canvas_huge` | Huge canvas | Decor |  | `tools/paintings` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:potters_wheel` | Potter's wheel | Stations |  | `tools/potters_wheel` | 1. Primitive tools | 5 / 0 | ok |
| `tools:raw_pot` | Raw pot | Materials |  | `tools/potters_wheel` | 1. Primitive tools | 3 / 0 | ok |
| `tools:pot` | Clay pot | Tools |  | `tools/potters_wheel` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `materials:raw_crucible` | Raw crucible | Materials |  | `materials/bronze` | 1. Primitive tools | 4 / 0 | ok |
| `materials:crucible` | Crucible | Tools |  | `materials/bronze` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `materials:bronze_bar` | Bronze ingot | Materials |  | `materials/bronze` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:fish_bowl` | Fish bowl | Decor |  | `tools/aquarium` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:aquarium` | Aquarium | Decor |  | `tools/aquarium` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:large_aquarium` | Large aquarium | Decor |  | `tools/aquarium` | 4. Bronze | 6 / 0 | ok |
| `tools:stone_axe` | Stone axe | Tools |  | `tools/axe` | 1. Primitive tools | 5 / 0 | ok |
| `tools:planks` | Planks | Blocks |  | `tools/axe` | 1. Primitive tools | 3 / 0 | ok |
| `tools:boardwalk` | Deck boards | Blocks |  | `tools/axe` | 1. Primitive tools | 3 / 0 | ok |
| `tools:copper_axe` | Copper axe | Tools |  | `tools/axe` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:bronze_axe` | Bronze axe | Tools |  | `tools/axe` | 4. Bronze | 4 / 0 | ok |
| `tools:iron_axe` | Iron axe | Tools |  | `tools/axe` | 5. Iron | 4 / 0 | ok |
| `tools:steel_axe` | Steel axe | Tools |  | `tools/axe` | 6. Steel | 4 / 0 | ok |
| `tools:bell` | Bell | Stations |  | `tools/bell` | 4. Bronze | 5 / 0 | ok |
| `tools:pipe` | Pipe | Music |  | `tools/instruments` | 1. Primitive tools | 2 / 0 | ok |
| `tools:drum` | Drum | Music |  | `tools/instruments` | 1. Primitive tools | 5 / 0 | ok |
| `tools:gusli` | Gusli | Music |  | `tools/instruments` | 1. Primitive tools | 4 / 0 | ok |
| `tools:flute` | Flute | Music |  | `tools/instruments` | 1. Primitive tools | 3 / 0 | ok |
| `tools:kalimba` | Kalimba | Music |  | `tools/instruments` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:lyre` | Lyre | Music |  | `tools/instruments` | 1. Primitive tools | 4 / 0 | ok |
| `tools:bells` | Bells | Music |  | `tools/instruments` | 4. Bronze | 5 / 0 | ok |
| `tools:flint_knife` | Flint knife | Tools |  | `tools/knife` | 1. Primitive tools | 4 / 0 | ok |
| `tools:copper_knife` | Copper knife | Tools |  | `tools/knife` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:bronze_knife` | Bronze knife | Tools |  | `tools/knife` | 4. Bronze | 4 / 0 | ok |
| `tools:iron_knife` | Iron knife | Tools |  | `tools/knife` | 5. Iron | 4 / 0 | ok |
| `tools:steel_knife` | Steel knife | Tools |  | `tools/knife` | 6. Steel | 4 / 0 | ok |
| `tools:mahogany_planks` | Red planks | Materials |  | `tools/mahogany` | 5. Iron | 3 / 0 | ok |
| `tools:rocking_chair` | Rocking chair | Furniture |  | `tools/mahogany` | 5. Iron | 3 / 0 | ok |
| `tools:canopy_bed` | Canopy bed | Furniture |  | `tools/mahogany` | 5. Iron | 5 / 0 | ok |
| `tools:tall_clock` | Grandfather clock | Decor |  | `tools/mahogany` | 5. Iron | 5 / 0 | ok |
| `tools:canoe` | Canoe | Tools |  | `tools/mahogany` | 5. Iron | 4 / 0 | ok |
| `materials:parquet` | Herringbone parquet | Blocks |  | `materials/parquet` | 5. Iron | 4 / 0 | ok |
| `materials:parquet_steps` | Stepped parquet | Blocks |  | `materials/parquet` | 5. Iron | 4 / 0 | ok |
| `materials:parquet_rows` | Slanting parquet | Blocks |  | `materials/parquet` | 5. Iron | 4 / 0 | ok |
| `tools:mirror_bronze` | Bronze mirror | Decor |  | `tools/mirrors` | 4. Bronze | 3 / 0 | ok |
| `tools:mirror_silver` | Silver mirror | Decor |  | `tools/mirrors` | 4. Bronze | 3 / 0 | ok |
| `tools:mirror_glass` | Glass mirror | Decor |  | `tools/mirrors` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:music_box` | Music box | Music |  | `tools/music_box` | 4. Bronze | 4 / 0 | ok |
| `tools:bone_needle` | Bone needle | Tools |  | `tools/needle` | 1. Primitive tools | 2 / 0 | ok |
| `tools:copper_needle` | Copper needle | Tools |  | `tools/needle` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:bronze_needle` | Bronze needle | Tools |  | `tools/needle` | 4. Bronze | 3 / 0 | ok |
| `tools:iron_needle` | Iron needle | Tools |  | `tools/needle` | 5. Iron | 3 / 0 | ok |
| `tools:steel_needle` | Steel needle | Tools |  | `tools/needle` | 6. Steel | 3 / 0 | ok |
| `tools:compass` | Compass | Tools |  | `tools/compass` | 5. Iron | 5 / 0 | ok |
| `tools:water_compass` | Water compass | Tools |  | `tools/compass` | 1. Primitive tools | 3 / 0 | ok |
| `tools:water_compass_from_bone_needle` | Water compass (needle) | Tools |  | `tools/compass` | 1. Primitive tools | 3 / 0 | ok |
| `tools:raw_oil_lamp` | Raw oil lamp | Materials |  | `tools/oil_lamp` | 1. Primitive tools | 3 / 0 | ok |
| `tools:oil_lamp_empty` | Oil lamp | Light |  | `tools/oil_lamp` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:stone_pickaxe` | Stone pickaxe | Tools |  | `tools/pickaxe` | 1. Primitive tools | 5 / 0 | ok |
| `tools:wooden_pickaxe` | Wooden pickaxe | Tools |  | `tools/pickaxe` | 1. Primitive tools | 3 / 0 | ok |
| `tools:copper_pickaxe` | Copper pickaxe | Tools |  | `tools/pickaxe` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:bronze_pickaxe` | Bronze pickaxe | Tools |  | `tools/pickaxe` | 4. Bronze | 4 / 0 | ok |
| `tools:iron_pickaxe` | Iron pickaxe | Tools |  | `tools/pickaxe` | 5. Iron | 4 / 0 | ok |
| `tools:steel_pickaxe` | Steel pickaxe | Tools |  | `tools/pickaxe` | 6. Steel | 4 / 0 | ok |
| `tools:amber_pendant` | Amber pendant | Clothes and bags |  | `tools/precious` | 1. Primitive tools | 3 / 0 | ok |
| `tools:gold_ring` | Gold ring | Clothes and bags |  | `tools/precious` | 5. Iron | 3 / 0 | ok |
| `tools:silver_ring` | Silver ring | Clothes and bags |  | `tools/precious` | 5. Iron | 3 / 0 | ok |
| `tools:crystal_pendant` | Rock crystal pendant | Clothes and bags |  | `tools/precious` | 5. Iron | 5 / 0 | ok |
| `tools:gold_circlet` | Gold circlet | Clothes and bags |  | `tools/precious` | 5. Iron | 4 / 0 | ok |
| `tools:gold_goblet` | Gold goblet | Decor |  | `tools/precious` | 5. Iron | 3 / 0 | ok |
| `tools:silver_goblet` | Silver goblet | Decor |  | `tools/precious` | 5. Iron | 3 / 0 | ok |
| `tools:wicker_quiver` | Wicker quiver | Clothes and bags |  | `tools/quiver` | 1. Primitive tools | 3 / 0 | ok |
| `tools:hide_quiver` | Hide quiver | Clothes and bags |  | `tools/quiver` | 1. Primitive tools | 3 / 0 | ok |
| `tools:leather_quiver` | Leather quiver | Clothes and bags |  | `tools/quiver` | 4. Bronze | 5 / 0 | ok |
| `tools:rain_barrel` | Rain barrel | Stations |  | `tools/rain_barrel` | 1. Primitive tools | 4 / 0 | ok |
| `tools:rain_catcher` | Rain catcher | Stations |  | `tools/rain_catcher` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:rope_arrow` | Rope arrow | Tools |  | `tools/rope_arrow` | 1. Primitive tools | 5 / 0 | ok |
| `tools:latex_cup` | Sap cup | Stations |  | `tools/rubber` | 1. Primitive tools | 2 / 0 | ok |
| `tools:latex_cup_from_coconut` | Sap cup from a coconut | Stations |  | `tools/rubber` | 1. Primitive tools | 2 / 0 | ok |
| `tools:rubber` | Rubber | Materials |  | `tools/rubber` | 1. Primitive tools | 3 / 0 | ok |
| `tools:rubber_boots` | Rubber boots | Clothes and bags |  | `tools/rubber` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:rubber_ball` | Ball | Decor |  | `tools/rubber` | 1. Primitive tools | 3 / 0 | ok |
| `tools:scarecrow` | Scarecrow | Decor |  | `tools/scarecrow` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:stone_scythe` | Stone scythe | Tools |  | `tools/scythe` | 1. Primitive tools | 5 / 0 | ok |
| `tools:wooden_scythe` | Wooden scythe | Tools |  | `tools/scythe` | 1. Primitive tools | 3 / 0 | ok |
| `tools:copper_scythe` | Copper scythe | Tools |  | `tools/scythe` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:bronze_scythe` | Bronze scythe | Tools |  | `tools/scythe` | 4. Bronze | 4 / 0 | ok |
| `tools:iron_scythe` | Iron scythe | Tools |  | `tools/scythe` | 5. Iron | 4 / 0 | ok |
| `tools:steel_scythe` | Steel scythe | Tools |  | `tools/scythe` | 6. Steel | 4 / 0 | ok |
| `tools:bronze_shears` | Bronze shears | Tools |  | `tools/shears` | 4. Bronze | 3 / 0 | ok |
| `tools:iron_shears` | Iron shears | Tools |  | `tools/shears` | 5. Iron | 3 / 0 | ok |
| `tools:steel_shears` | Steel shears | Tools |  | `tools/shears` | 6. Steel | 3 / 0 | ok |
| `tools:wicker_shield` | Wicker shield | Tools |  | `tools/shield` | 1. Primitive tools | 3 / 0 | ok |
| `tools:wooden_shield` | Wooden shield | Tools |  | `tools/shield` | 1. Primitive tools | 4 / 0 | ok |
| `tools:copper_shield` | Copper shield | Tools |  | `tools/shield` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:bronze_shield` | Bronze shield | Tools |  | `tools/shield` | 4. Bronze | 4 / 0 | ok |
| `tools:iron_shield` | Iron shield | Tools |  | `tools/shield` | 5. Iron | 4 / 0 | ok |
| `tools:steel_shield` | Steel shield | Tools |  | `tools/shield` | 6. Steel | 4 / 0 | ok |
| `tools:wooden_shovel` | Wooden shovel | Tools |  | `tools/shovel` | 1. Primitive tools | 4 / 0 | ok |
| `tools:copper_shovel` | Copper shovel | Tools |  | `tools/shovel` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:bronze_shovel` | Bronze shovel | Tools |  | `tools/shovel` | 4. Bronze | 4 / 0 | ok |
| `tools:iron_shovel` | Iron shovel | Tools |  | `tools/shovel` | 5. Iron | 4 / 0 | ok |
| `tools:steel_shovel` | Steel shovel | Tools |  | `tools/shovel` | 6. Steel | 4 / 0 | ok |
| `tools:stone_sickle` | Stone sickle | Tools |  | `tools/sickle` | 1. Primitive tools | 4 / 0 | ok |
| `tools:copper_sickle` | Copper sickle | Tools |  | `tools/sickle` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:iron_sickle` | Iron sickle | Tools |  | `tools/sickle` | 5. Iron | 4 / 0 | ok |
| `tools:sign` | Sign | Decor |  | `tools/signs` | 1. Primitive tools | 3 / 0 | ok |
| `tools:signpost` | Signpost | Decor |  | `tools/signs` | 1. Primitive tools | 3 / 0 | ok |
| `tools:notice_board` | Wall board | Decor |  | `tools/signs` | 1. Primitive tools | 3 / 0 | ok |
| `tools:skates` | Bone skates | Clothes and bags |  | `tools/skates` | 1. Primitive tools | 4 / 0 | ok |
| `tools:iron_skates` | Iron skates | Clothes and bags |  | `tools/skates` | 5. Iron | 4 / 0 | ok |
| `tools:sky_lantern` | Sky lanterns | Tools |  | `tools/sky_lantern` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:sky_lantern_round` | Round sky lanterns | Tools |  | `tools/sky_lantern` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:sky_lantern_box` | Box sky lanterns | Tools |  | `tools/sky_lantern` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:snowshoes` | Snowshoes | Clothes and bags |  | `tools/snowshoes` | 1. Primitive tools | 4 / 0 | ok |
| `tools:soapstone_lamp` | Soapstone lamp | Light |  | `tools/soapstone` | 5. Iron | 3 / 0 | ok |
| `tools:soapstone_stove` | Soapstone stove | Stations |  | `tools/soapstone` | 5. Iron | 3 / 0 | ok |
| `tools:flint_spear` | Flint spear | Tools |  | `tools/spear` | 1. Primitive tools | 4 / 0 | ok |
| `tools:bronze_spear` | Bronze spear | Tools |  | `tools/spear` | 4. Bronze | 4 / 0 | ok |
| `tools:iron_spear` | Iron spear | Tools |  | `tools/spear` | 5. Iron | 4 / 0 | ok |
| `tools:spinning_wheel` | Spinning wheel | Stations |  | `tools/spinning_wheel` | 1. Primitive tools | 5 / 0 | ok |
| `animals:wool_yarn` | Wool yarn | Materials |  | `animals/wool` | 0. Survival without tools | 1 / 0 | ok |
| `animals:wool_yarn_from_wool` | Wool yarn on the spinning wheel | Materials |  | `animals/wool` | 2. Wood, bone and leather | 2 / 0 | ok |
| `animals:cloth_from_wool_yarn` | Cloth from yarn | Materials |  | `animals/wool` | 2. Wood, bone and leather | 3 / 0 | ok |
| `animals:poncho` | Poncho | Clothes and bags |  | `animals/wool` | 1. Primitive tools | 3 / 0 | ok |
| `animals:wool_sweater` | Wool sweater | Clothes and bags |  | `animals/wool` | 1. Primitive tools | 3 / 0 | ok |
| `animals:wool_hat` | Knitted hat | Clothes and bags |  | `animals/wool` | 1. Primitive tools | 3 / 0 | ok |
| `animals:wool_scarf` | Wool scarf | Clothes and bags |  | `animals/wool` | 1. Primitive tools | 3 / 0 | ok |
| `animals:down_shawl` | Down shawl | Clothes and bags |  | `animals/wool` | 1. Primitive tools | 3 / 0 | ok |
| `animals:felt_boots` | Felt boots | Clothes and bags |  | `animals/wool` | 1. Primitive tools | 3 / 0 | ok |
| `plants:linen_thread` | Linen thread | Materials |  | `plants/flax` | 0. Survival without tools | 2 / 0 | ok |
| `plants:linen_thread_from_flax_stalks` | Linen thread on the spinning wheel | Materials |  | `plants/flax` | 2. Wood, bone and leather | 3 / 0 | ok |
| `plants:cloth` | Linen cloth | Materials |  | `plants/flax` | 2. Wood, bone and leather | 3 / 0 | ok |
| `animals:linen_thread_from_spider_silk` | Thread (of silk) | Materials |  | `animals/cave_spider` | 0. Survival without tools | 2 / 0 | ok |
| `tools:stone_statue` | Stone statue | Furniture |  | `tools/stone_statue` | 1. Primitive tools | 3 / 0 | ok |
| `tools:sulfur_torch` | Sulphur torch | Light |  | `tools/sulfur_light` | 5. Iron | 4 / 0 | ok |
| `tools:sulfur_lantern` | Sulphur lantern | Light |  | `tools/sulfur_light` | 5. Iron | 5 / 0 | ok |
| `tools:sundial` | Sundial | Decor |  | `tools/sundial` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:wooden_sword` | Wooden sword | Tools |  | `tools/sword` | 1. Primitive tools | 3 / 0 | ok |
| `tools:stone_sword` | Stone sword | Tools |  | `tools/sword` | 1. Primitive tools | 5 / 0 | ok |
| `tools:copper_sword` | Copper sword | Tools |  | `tools/sword` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:bronze_sword` | Bronze sword | Tools |  | `tools/sword` | 4. Bronze | 4 / 0 | ok |
| `tools:iron_sword` | Iron sword | Tools |  | `tools/sword` | 5. Iron | 4 / 0 | ok |
| `tools:steel_sword` | Steel sword | Tools |  | `tools/sword` | 6. Steel | 4 / 0 | ok |
| `tools:table_jug` | Jug | Decor |  | `tools/tableware` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:table_cups` | Mugs | Decor |  | `tools/tableware` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:table_candle` | Candlestick | Decor |  | `tools/tableware` | 5. Iron | 4 / 0 | ok |
| `plants:bouquet` | Bouquet | Materials |  | `plants/bouquets` | 0. Survival without tools | 3 / 0 | ok |
| `plants:wild_wreath` | Wreath of wild flowers | Clothes and bags |  | `plants/bouquets` | 0. Survival without tools | 3 / 0 | ok |
| `plants:table_vase_from_bouquet` | Vase with a bouquet | Decor |  | `plants/bouquets` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `plants:flour` | Flour | Materials |  | `plants/ears` | 0. Survival without tools | 2 / 0 | ok |
| `plants:flatbread` | Flatbread | Food |  | `plants/ears` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `plants:table_bread` | Bread in a bowl | Decor |  | `plants/ears` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `animals:salted_roe` | Salted roe | Food |  | `animals/roe` | 1. Primitive tools | 3 / 0 | ok |
| `animals:roe_flatbread` | Flatbread with roe | Food |  | `animals/roe` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `animals:bait_from_salmon_roe` | Bait (from red roe) | Materials |  | `animals/roe` | 1. Primitive tools | 2 / 0 | ok |
| `plants:primrose_tea` | Primrose tea | Materials |  | `plants/evening_primrose` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `plants:flower_wreath` | Flower wreath | Clothes and bags |  | `plants/evening_primrose` | 0. Survival without tools | 3 / 0 | ok |
| `plants:flower_frame` | Framed flower | Decor |  | `plants/evening_primrose` | 1. Primitive tools | 4 / 0 | ok |
| `plants:table_vase` | Vase of flowers | Decor |  | `plants/evening_primrose` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `plants:hanging_basket` | Hanging basket of wild flowers | Decor |  | `plants/hanging_basket` | 1. Primitive tools | 5 / 0 | ok |
| `plants:hanging_basket_yellow` | Hanging basket of yellow flowers | Decor |  | `plants/hanging_basket` | 1. Primitive tools | 5 / 0 | ok |
| `plants:hanging_basket_white` | Hanging basket of white flowers | Decor |  | `plants/hanging_basket` | 1. Primitive tools | 5 / 0 | ok |
| `plants:hanging_basket_red` | Hanging basket of red flowers | Decor |  | `plants/hanging_basket` | 1. Primitive tools | 5 / 0 | ok |
| `plants:hanging_basket_pink` | Hanging basket of pink flowers | Decor |  | `plants/hanging_basket` | 1. Primitive tools | 5 / 0 | ok |
| `plants:hanging_basket_orange` | Hanging basket of orange flowers | Decor |  | `plants/hanging_basket` | 1. Primitive tools | 5 / 0 | ok |
| `plants:hanging_basket_violet` | Hanging basket of violet flowers | Decor |  | `plants/hanging_basket` | 1. Primitive tools | 5 / 0 | ok |
| `plants:hanging_basket_blue` | Hanging basket of blue flowers | Decor |  | `plants/hanging_basket` | 1. Primitive tools | 5 / 0 | ok |
| `plants:poppy_bun` | Poppy-seed roll | Food |  | `plants/poppy_baking` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:quern` | Hand quern | Stations |  | `plants/quern` | 1. Primitive tools | 5 / 0 | ok |
| `plants:flour_from_grain` | Flour on the quern | Materials |  | `plants/quern` | 1. Primitive tools | 3 / 0 | ok |
| `plants:flour_from_roasted_acorns` | Acorn flour | Materials |  | `plants/quern` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `plants:roasted_seeds` | Roasted seeds | Food |  | `plants/sunflower` | 0. Survival without tools | 3 / 0 | ok |
| `plants:sunflower_oil` | Sunflower oil | Materials |  | `plants/sunflower` | 1. Primitive tools | 3 / 0 | ok |
| `tools:tar_torch` | Tar torch | Light |  | `tools/tar_torch` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:tarred_cloak` | Tarred cloak | Clothes and bags |  | `tools/tarred_cloak` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:hide_tent` | Hide tent | Furniture |  | `tools/tent` | 1. Primitive tools | 4 / 0 | ok |
| `tools:tent` | Canvas tent | Furniture |  | `tools/tent` | 2. Wood, bone and leather | 4 / 0 | ok |
| `tools:straw_target` | Straw target | Furniture |  | `tools/training` | 1. Primitive tools | 5 / 0 | ok |
| `tools:straw_dummy` | Straw dummy | Furniture |  | `tools/training` | 1. Primitive tools | 5 / 0 | ok |
| `tools:watering_can` | Watering can | Tools |  | `tools/watering_can` | 1. Primitive tools | 4 / 0 | ok |
| `tools:copper_watering_can` | Copper watering can | Tools |  | `tools/watering_can` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `tools:iron_watering_can` | Iron watering can | Tools |  | `tools/watering_can` | 5. Iron | 3 / 0 | ok |
| `tools:waterskin` | Waterskin | Tools |  | `tools/waterskin` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:waterskin_full_from_waterskin_sea` | Waterskin with water (boil sea water) | Tools |  | `tools/waterskin` | 2. Wood, bone and leather | 3 / 0 | ok |
| `animals:nest` | Nest | Stations |  | `animals/chicken` | 1. Primitive tools | 3 / 0 | ok |
| `animals:coop_hut` | Wicker coop | Stations |  | `animals/chicken` | 0. Survival without tools | 3 / 0 | ok |
| `animals:coop_house` | Plank coop | Stations |  | `animals/chicken` | 1. Primitive tools | 5 / 0 | ok |
| `animals:boiled_egg` | Boiled egg | Food |  | `animals/chicken` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `animals:fried_eggs` | Fried eggs | Food |  | `animals/chicken` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `animals:omelette` | Mushroom omelette | Food |  | `animals/chicken` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `animals:raw_meat_from_ostrich_carcass` | Raw meat (butcher an ostrich) | Food |  | `animals/ostrich` | 1. Primitive tools | 6 / 0 | ok |
| `animals:fried_eggs_from_ostrich_egg` | Fried eggs (an ostrich's egg) | Food |  | `animals/ostrich` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `animals:omelette_from_ostrich_egg` | Omelette (an ostrich's egg) | Food |  | `animals/ostrich` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `animals:baked_clams_from_clam` | Baked shellfish (clams) | Food |  | `animals/shellfish` | 0. Survival without tools | 4 / 0 | ok |
| `animals:baked_clams_from_mussel` | Baked shellfish (mussels) | Food |  | `animals/shellfish` | 0. Survival without tools | 5 / 0 | ok |
| `animals:clam_chowder_from_clam` | Shellfish chowder (clams) | Food |  | `animals/shellfish` | 3. Pottery and early metalworking | 6 / 0 | ok |
| `animals:clam_chowder_from_mussel` | Shellfish chowder (mussels) | Food |  | `animals/shellfish` | 3. Pottery and early metalworking | 7 / 0 | ok |
| `animals:bait_from_mussel` | Bait (from a mussel) | Materials |  | `animals/shellfish` | 1. Primitive tools | 3 / 0 | ok |
| `animals:pearl_necklace` | Pearl necklace | Clothes and bags |  | `animals/shellfish` | 1. Primitive tools | 3 / 0 | ok |
| `animals:pearl_ring` | Pearl ring | Clothes and bags |  | `animals/shellfish` | 5. Iron | 4 / 0 | ok |
| `animals:meat_stew` | Meat stew | Food |  | `animals/stew` | 3. Pottery and early metalworking | 7 / 0 | ok |
| `animals:meat_stew_from_onion` | Meat stew | Food |  | `animals/stew` | 3. Pottery and early metalworking | 7 / 0 | ok |
| `animals:fish_soup` | Fish soup | Food |  | `animals/stew` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:log_hive` | Log hive | Stations |  | `plants/beekeeping` | 1. Primitive tools | 4 / 0 | ok |
| `plants:frame_hive` | Frame hive | Stations |  | `plants/beekeeping` | 1. Primitive tools | 5 / 0 | ok |
| `plants:smoker` | Smoker | Materials |  | `plants/beekeeping` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:honey_from_honeycomb` | Honey and wax | Food |  | `plants/beekeeping` | 1. Primitive tools | 3 / 0 | ok |
| `plants:wax_candle` | Wax candle | Light |  | `plants/beekeeping` | 1. Primitive tools | 3 / 0 | ok |
| `plants:blueberry_jam` | Blueberry jam | Food |  | `plants/beekeeping` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:raspberry_jam` | Raspberry jam | Food |  | `plants/beekeeping` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:currant_jam` | Currant jam | Food |  | `plants/beekeeping` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:cranberry_jam` | Cranberry jam | Food |  | `plants/beekeeping` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `plants:rosehip_jam` | Rose hip jam | Food |  | `plants/beekeeping` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `plants:rowan_jam` | Rowan jam | Food |  | `plants/beekeeping` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `plants:cherry_jam` | Cherry jam | Food |  | `plants/beekeeping` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:apple_jam` | Apple jam | Food |  | `plants/beekeeping` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:pear_jam` | Pear jam | Food |  | `plants/beekeeping` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:plum_jam` | Plum jam | Food |  | `plants/beekeeping` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:mead_wort` | Mead wort | Materials |  | `plants/beekeeping` | 2. Wood, bone and leather | 4 / 0 | ok |
| `plants:honey_gingerbread` | Honey gingerbread | Food |  | `plants/beekeeping` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `animals:incense` | Ambergris incense | Light |  | `animals/whale` | 1. Primitive tools | 3 / 0 | ok |
| `animals:ambergris_perfume` | Ambergris perfume | Materials |  | `animals/whale` | 1. Primitive tools | 4 / 0 | ok |
| `plants:cocoa_beans` | Cocoa beans | Materials |  | `plants/cocoa` | 0. Survival without tools | 2 / 0 | ok |
| `plants:hot_cocoa` | Hot cocoa | Decor |  | `plants/cocoa` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:chocolate` | Chocolate | Decor |  | `plants/cocoa` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `animals:churn` | Churn | Stations |  | `animals/milk` | 1. Primitive tools | 5 / 0 | ok |
| `animals:butter` | Butter | Food |  | `animals/milk` | 1. Primitive tools | 3 / 0 | ok |
| `animals:butter_from_sour_milk` | Butter from sour milk | Food |  | `animals/milk` | 1. Primitive tools | 3 / 0 | ok |
| `animals:cottage_cheese` | Cottage cheese | Food |  | `animals/milk` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `animals:cheese_press` | Cheese press | Stations |  | `animals/milk` | 1. Primitive tools | 5 / 0 | ok |
| `animals:young_cheese` | Young cheese | Food |  | `animals/milk` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `animals:milk_porridge` | Milk porridge | Food |  | `animals/milk` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `animals:pancakes` | Pancakes | Food |  | `animals/milk` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `animals:syrniki` | Syrniki | Food |  | `animals/milk` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `animals:cheese_flatbread` | Cheese flatbread | Food |  | `animals/milk` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `animals:milk_cocoa` | Cocoa with milk | Decor |  | `animals/milk` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:dye_black` | Black dye | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_yellow` | Yellow dye | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_pink` | Pink dye | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:dye_pink_from_raspberry` | Pink dye of raspberries | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_violet` | Violet dye | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_brown` | Brown dye | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_white` | White dye | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_grey` | Grey dye | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_green` | Green dye | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_ochre` | Ochre dye | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_red` | Red dye | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_blue` | Blue dye | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_purple` | Purple dye | Materials |  | `plants/dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_vat` | Dye vat | Stations |  | `plants/dyes` | 2. Wood, bone and leather | 6 / 0 | ok |
| `materials:roof_tiles` | Roof tiles | Blocks |  | `materials/roof_tiles` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `materials:roof_green` | Green roof tiles | Blocks |  | `materials/roof_tiles` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `materials:roof_slate` | Slate | Blocks |  | `materials/roof_tiles` | 1. Primitive tools | 3 / 0 | ok |
| `materials:black_pebbles_from_roof_slate` | Black pebbles | Materials |  | `materials/roof_tiles` | 1. Primitive tools | 3 / 0 | ok |
| `plants:fermenting_barrel` | Fermenting barrel | Furniture |  | `plants/fermenting` | 1. Primitive tools | 5 / 0 | ok |
| `plants:kvass_wort` | Kvass wort | Materials |  | `plants/fermenting` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:brined_turnip` | Turnip in brine | Materials |  | `plants/fermenting` | 0. Survival without tools | 3 / 0 | ok |
| `plants:brined_carrot` | Carrot in brine | Materials |  | `plants/fermenting` | 0. Survival without tools | 3 / 0 | ok |
| `plants:brined_cabbage` | Cabbage in brine | Materials |  | `plants/fermenting` | 0. Survival without tools | 3 / 0 | ok |
| `plants:brined_beet` | Beet in brine | Materials |  | `plants/fermenting` | 0. Survival without tools | 3 / 0 | ok |
| `plants:apple_juice` | Apple juice | Food |  | `plants/fermenting` | 0. Survival without tools | 2 / 0 | ok |
| `plants:beer_wort` | Beer wort | Materials |  | `plants/fermenting` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:pickled_mushrooms` | Pickled mushrooms | Food |  | `plants/fermenting` | 1. Primitive tools | 2 / 0 | ok |
| `plants:grape_trellis` | Grape trellis | Decor |  | `plants/grapes` | 1. Primitive tools | 5 / 0 | ok |
| `plants:grape_lattice` | Grape lattice | Decor |  | `plants/grapes` | 1. Primitive tools | 5 / 0 | ok |
| `plants:grape_arbour` | Grape arbour | Decor |  | `plants/grapes` | 1. Primitive tools | 5 / 0 | ok |
| `plants:raisins` | Raisins | Food |  | `plants/grapes` | 2. Wood, bone and leather | 2 / 0 | ok |
| `plants:grape_juice` | Grape juice | Food |  | `plants/grapes` | 0. Survival without tools | 1 / 0 | ok |
| `plants:white_grape_juice` | White grape juice | Food |  | `plants/grapes` | 1. Primitive tools | 2 / 0 | ok |
| `plants:dried_thyme` | Dried thyme | Materials |  | `plants/herbal_tea` | 2. Wood, bone and leather | 3 / 0 | ok |
| `plants:dried_mint` | Dried mint | Materials |  | `plants/herbal_tea` | 2. Wood, bone and leather | 3 / 0 | ok |
| `plants:thyme_tea` | Thyme tea | Materials |  | `plants/herbal_tea` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:mint_tea` | Mint tea | Materials |  | `plants/herbal_tea` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dried_fireweed` | Dried fireweed | Materials |  | `plants/herbal_tea` | 2. Wood, bone and leather | 3 / 0 | ok |
| `plants:fireweed_tea` | Fireweed tea | Healing |  | `plants/herbal_tea` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:herbal_blend` | Herbal blend | Healing |  | `plants/herbal_tea` | 3. Pottery and early metalworking | 7 / 0 | ok |
| `plants:healing_balm` | Healing balm | Healing |  | `plants/herbal_tea` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:salted_meat_from_raw_meat` | Meat in vinegar | Food |  | `plants/marinade` | 1. Primitive tools | 3 / 0 | ok |
| `plants:salted_fish_from_vinegar` | Fish in vinegar | Food |  | `plants/marinade` | 1. Primitive tools | 2 / 0 | ok |
| `plants:golden_root_tea` | Golden root tea | Materials |  | `plants/northern` | 5. Iron | 5 / 0 | ok |
| `plants:cloudberry_jam` | Cloudberry jam | Food |  | `plants/northern` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:dye_teal` | Blue-green dye | Materials |  | `plants/ore_dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_rust` | Rust dye | Materials |  | `plants/ore_dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_slate` | Slate dye | Materials |  | `plants/ore_dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_silver` | Silver dye | Materials |  | `plants/ore_dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:dye_gold` | Gold dye | Materials |  | `plants/ore_dyes` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:apple_pie` | Apple pie | Decor |  | `plants/pies` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:berry_pie` | Berry pie | Decor |  | `plants/pies` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:fish_pie` | Fish pie | Decor |  | `plants/pies` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `plants:mushroom_pie` | Mushroom pie | Decor |  | `plants/pies` | 3. Pottery and early metalworking | 3 / 0 | ok |
| `plants:rosehip_tea` | Rosehip tea | Healing |  | `plants/rosehip` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:shrub_hedge` | Shrub hedge | Construction |  | `plants/hedge` | 1. Primitive tools | 3 / 0 | ok |
| `plants:juniper_hedge` | Juniper hedge | Construction |  | `plants/hedge` | 1. Primitive tools | 3 / 0 | ok |
| `plants:rosehip_hedge` | Rosehip hedge | Construction |  | `plants/hedge` | 1. Primitive tools | 3 / 0 | ok |
| `plants:vegetable_stew` | Vegetable stew | Food |  | `plants/stew` | 3. Pottery and early metalworking | 7 / 0 | ok |
| `plants:mushroom_stew` | Mushroom stew | Food |  | `plants/stew` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:shchi` | Shchi | Food |  | `plants/stew` | 3. Pottery and early metalworking | 7 / 0 | ok |
| `plants:borscht` | Borscht | Food |  | `plants/stew` | 3. Pottery and early metalworking | 8 / 0 | ok |
| `plants:fruit_tub` | Wooden tub for a tree | Decor |  | `plants/tub_tree` | 5. Iron | 5 / 0 | ok |
| `plants:fruit_tub_clay` | Clay tub for a tree | Decor |  | `plants/tub_tree` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `plants:fruit_tub_box` | Plank box for a tree | Decor |  | `plants/tub_tree` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `plants:lemonade` | Lemonade | Food |  | `plants/tub_tree` | 2. Wood, bone and leather | 5 / 0 | ok |
| `tools:waterskin_full_from_pot` | Waterskin with water (boil sea water in a pot) | Tools |  | `tools/boiled_water` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:crayfish_trap` | Crayfish trap | Stations |  | `tools/crayfish_trap` | 1. Primitive tools | 3 / 0 | ok |
| `tools:boiled_crayfish` | Boiled crayfish | Food |  | `tools/crayfish_trap` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:crayfish_soup` | Crayfish soup | Food |  | `tools/crayfish_trap` | 3. Pottery and early metalworking | 6 / 0 | ok |
| `tools:waterskin_full_from_snow` | Waterskin with water (melt snow in a pot) | Tools |  | `tools/snow_water` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:well` | Well | Stations |  | `tools/well` | 1. Primitive tools | 6 / 0 | ok |
| `tools:bucket` | Bucket | Tools |  | `tools/well` | 1. Primitive tools | 4 / 0 | ok |
| `tools:wind_chime` | Wind chime | Decor |  | `tools/wind_chime` | 3. Pottery and early metalworking | 5 / 0 | ok |
| `tools:wind_chime_from_seashell` | Wind chime of shells | Decor |  | `tools/wind_chime` | 1. Primitive tools | 4 / 0 | ok |
| `tools:window` | Window | Construction |  | `tools/window` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:window_1x2` | Window 1×2 | Construction |  | `tools/window` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:window_2x1` | Window 2×1 | Construction |  | `tools/window` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:window_2x2` | Window 2×2 | Construction |  | `tools/window` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:window_3x2` | Window 3×2 | Construction |  | `tools/window` | 3. Pottery and early metalworking | 4 / 0 | ok |
| `tools:rug_mat` | Little rug | Decor |  | `tools/woven_rugs` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:rug_wide` | Wide rug | Decor |  | `tools/woven_rugs` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:rug_large` | Large rug | Decor |  | `tools/woven_rugs` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:rug_runner` | Runner rug | Decor |  | `tools/woven_rugs` | 2. Wood, bone and leather | 3 / 0 | ok |
| `tools:zip_post` | Zip line post | Stations |  | `tools/zip_line` | 1. Primitive tools | 5 / 0 | ok |
| `tools:zip_trestle` | Zip line trestle | Stations |  | `tools/zip_line` | 1. Primitive tools | 4 / 0 | ok |
| `tools:zip_gate` | Zip line gate | Stations |  | `tools/zip_line` | 1. Primitive tools | 5 / 0 | ok |
| `tools:zip_rope` | Zip line rope | Tools |  | `tools/zip_line` | 3. Pottery and early metalworking | 5 / 0 | ok |

## Cell materials (`materials`, 60)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:air` | Air |  |  | `core` | 0 / 0 | ok |
| `core:grass` | Grass |  |  | `core`; patches: `materials/finds` | 7 / 4 | ok |
| `core:dirt` | Land |  |  | `core` | 2 / 7 | ok |
| `core:stone` | Stone |  |  | `core`; patches: `materials/finds` | 7 / 1 | ok |
| `core:water` | Water |  |  | `core` | 0 / 0 | ok |
| `materials:brick` | Brick |  |  | `materials/brick` | 1 / 1 | ok |
| `materials:copper_ore` | Copper ore | ore |  | `materials/copper` | 1 / 1 | ok |
| `materials:planks` | Planks |  |  | `materials/planks` | 1 / 1 | ok |
| `materials:boardwalk` | Boardwalk |  |  | `materials/planks` | 1 / 1 | ok |
| `resources:mycelium` | Mycelium | mycelium |  | `resources/caves` | 2 / 1 | ok |
| `resources:deepstone` | Deep rock |  |  | `resources/caves` | 2 / 4 | ok |
| `resources:lava` | Lava |  |  | `resources/caves` | 0 / 2 | ok |
| `materials:reef` | Reef | coral |  | `materials/coral` | 1 / 1 | ok |
| `plants:moss_ground` | Moss | moss |  | `plants/moss` | 4 / 5 | ok |
| `resources:peat` | Peat | peat |  | `resources/peat`; patches: `materials/finds` | 2 / 1 | ok |
| `resources:salt` | Salt | salt |  | `resources/salt` | 1 / 1 | ok |
| `resources:snow` | Snow | snow |  | `resources/snow` | 1 / 3 | ok |
| `resources:ice` | Ice | ice |  | `resources/snow` | 2 / 1 | ok |
| `resources:sand` | Sand | beach |  | `resources/soil`; patches: `materials/finds` | 6 / 6 | ok |
| `resources:clay` | Clay | bank |  | `resources/soil`; patches: `materials/finds` | 3 / 7 | ok |
| `resources:bed` | Garden bed | bed |  | `resources/soil` | 1 / 0 | ok |
| `resources:bed_wet` | Wet garden bed | bed_wet |  | `resources/soil` | 1 / 0 | ok |
| `resources:path` | Trodden path |  |  | `resources/soil` | 1 / 2 | ok |
| `resources:scorched` | Scorched ground |  |  | `resources/soil` | 2 / 2 | ok |
| `resources:old_burn` | Old burn |  |  | `resources/soil` | 2 / 2 | ok |
| `resources:green_burn` | Overgrowing burn |  |  | `resources/soil` | 1 / 2 | ok |
| `resources:scree` | Scree | scree |  | `resources/stone` | 2 / 0 | ok |
| `resources:basalt` | Basalt |  |  | `resources/volcanic` | 1 / 4 | ok |
| `resources:black_sand` | Black sand |  |  | `resources/volcanic` | 1 / 2 | ok |
| `resources:ash` | Ash |  |  | `resources/volcanic` | 1 / 3 | ok |
| `resources:cut_basalt` | Cut basalt |  |  | `resources/volcanic` | 1 / 1 | ok |
| `materials:log_wall` | Log wall |  |  | `materials/log_wall` | 1 / 3 | ok |
| `materials:wattle` | Wattle |  |  | `materials/wattle` | 1 / 4 | ok |
| `plants:log` | Log | trunk |  | `plants/wood` | 1 / 1 | ok |
| `plants:leaves` | Leaves | crown |  | `plants/wood` | 0 / 0 | ok |
| `materials:cut_stone` | Cut stone |  |  | `materials/cut_stone` | 1 / 1 | ok |
| `materials:whitewash` | Whitewashed stone |  |  | `materials/cut_stone` | 1 / 1 | ok |
| `materials:paving` | Paved road |  |  | `materials/cut_stone` | 1 / 1 | ok |
| `materials:iron_ore` | Iron ore | ore |  | `materials/iron` | 1 / 1 | ok |
| `materials:tin_ore` | Tin ore | ore |  | `materials/tin` | 1 / 1 | ok |
| `materials:gold_ore` | Gold ore | ore |  | `materials/gold` | 1 / 1 | ok |
| `materials:gold_block` | Gold block |  |  | `materials/gold` | 1 / 1 | ok |
| `materials:platinum_ore` | Platinum ore | ore |  | `materials/platinum` | 1 / 0 | ok |
| `materials:platinum_block` | Platinum block |  |  | `materials/platinum` | 1 / 1 | ok |
| `materials:silver_ore` | Silver ore | ore |  | `materials/silver` | 1 / 1 | ok |
| `materials:silver_block` | Silver block |  |  | `materials/silver` | 1 / 1 | ok |
| `materials:parquet` | Herringbone parquet |  |  | `materials/parquet` | 1 / 1 | ok |
| `materials:parquet_steps` | Stepped parquet |  |  | `materials/parquet` | 1 / 1 | ok |
| `materials:parquet_rows` | Slanting parquet |  |  | `materials/parquet` | 1 / 1 | ok |
| `materials:roof_tiles` | Roof tiles |  |  | `materials/roof_tiles` | 1 / 1 | ok |
| `materials:roof_slate` | Slate |  |  | `materials/roof_tiles` | 1 / 1 | ok |
| `materials:roof_green` | Green roof tiles |  |  | `materials/roof_tiles` | 1 / 1 | ok |
| `resources:crystal` | Rock crystal |  |  | `resources/caves` | 1 / 3 | ok |
| `resources:amethyst` | Amethyst |  |  | `resources/caves` | 1 / 2 | ok |
| `resources:emerald` | Emerald |  |  | `resources/caves` | 1 / 2 | ok |
| `resources:topaz` | Topaz |  |  | `resources/caves` | 1 / 2 | ok |
| `resources:ruby` | Ruby |  |  | `resources/caves` | 1 / 2 | ok |
| `resources:turquoise` | Turquoise |  |  | `resources/caves` | 1 / 2 | ok |
| `resources:meteorite_hot` | Hot meteorite | meteorite_hot |  | `resources/stone` | 2 / 0 | ok |
| `resources:meteorite` | Meteorite | meteorite |  | `resources/stone` | 2 / 0 | ok |

## Trees (`trees`, 25)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `plants:acacia` | Acacia | broad |  | `plants/acacia` | 3 / 3 | ok |
| `plants:apple` | Apple tree | broad |  | `plants/apple` | 4 / 3 | ok |
| `plants:birch` | Birch | broad |  | `plants/birch` | 3 / 6 | ok |
| `plants:bird_cherry` | Bird cherry | broad |  | `plants/bird_cherry` | 3 / 6 | ok |
| `plants:ceiba` | Ceiba | broad |  | `plants/ceiba` | 3 / 2 | ok |
| `plants:hevea` | Rubber tree | broad |  | `plants/ceiba` | 4 / 2 | ok |
| `plants:mahogany` | Mahogany | broad |  | `plants/ceiba` | 3 / 2 | ok |
| `plants:cherry` | Cherry | broad |  | `plants/cherry` | 4 / 3 | ok |
| `plants:deadwood` | Dead tree | broad |  | `plants/deadwood` | 2 / 6 | ok |
| `plants:fan_palm` | Fan palm | broad |  | `plants/fan_palm` | 3 / 4 | ok |
| `plants:fir` | Fir | needles |  | `plants/fir` | 3 / 2 | ok |
| `plants:larch` | Larch | needles |  | `plants/larch` | 3 / 6 | ok |
| `plants:linden` | Linden | broad |  | `plants/linden` | 3 / 4 | ok |
| `plants:mangrove` | Mangrove | broad |  | `plants/mangrove` | 3 / 2 | ok |
| `plants:maple` | Maple | broad |  | `plants/maple` | 3 / 3 | ok |
| `plants:oak` | Oak | broad |  | `plants/oak` | 3 / 10 | ok |
| `plants:palm` | Palm | broad |  | `plants/palm` | 4 / 6 | ok |
| `plants:pine` | Pine | needles |  | `plants/pine` | 3 / 5 | ok |
| `plants:poplar` | Poplar | broad |  | `plants/poplar` | 3 / 4 | ok |
| `plants:red_maple` | Red maple | broad |  | `plants/red_maple` | 3 / 2 | ok |
| `plants:rowan` | Rowan | broad |  | `plants/rowan` | 4 / 6 | ok |
| `plants:spruce` | Spruce | needles |  | `plants/spruce` | 3 / 6 | ok |
| `plants:willow` | Willow | broad |  | `plants/willow` | 3 / 3 | ok |
| `plants:pear` | Pear tree | broad |  | `plants/pear` | 4 / 4 | ok |
| `plants:plum` | Plum tree | broad |  | `plants/plum` | 4 / 4 | ok |

## Bushes (`bushes`, 9)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `plants:blueberry` | Blueberry |  |  | `plants/blueberry` | 3 / 14 | ok |
| `plants:currant` | Currant |  |  | `plants/currant` | 3 / 7 | ok |
| `plants:juniper` | Juniper |  |  | `plants/juniper` | 2 / 6 | ok |
| `plants:raspberry` | Raspberry |  |  | `plants/raspberry` | 3 / 8 | ok |
| `plants:shrub` | Bush |  |  | `plants/shrub` | 2 / 29 | ok |
| `plants:viburnum` | Guelder rose |  |  | `plants/viburnum` | 3 / 8 | ok |
| `plants:banana` | Banana |  |  | `plants/banana` | 3 / 3 | ok |
| `plants:cocoa` | Cocoa tree |  |  | `plants/banana` | 3 / 2 | ok |
| `plants:rosehip` | Rose hip |  |  | `plants/rosehip` | 3 / 10 | ok |

## Plants (`plants`, 138)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `biomes:tulip_red` | Red tulip | custom |  | `biomes/steppe` | 3 / 2 | ok |
| `biomes:tulip_yellow` | Yellow tulip | custom |  | `biomes/steppe` | 3 / 3 | ok |
| `biomes:tulip_white` | White tulip | custom |  | `biomes/steppe` | 3 / 1 | ok |
| `biomes:tulip_pink` | Pink tulip | custom |  | `biomes/steppe` | 3 / 2 | ok |
| `biomes:poppy` | Poppy | custom |  | `biomes/steppe` | 3 / 4 | ok |
| `biomes:steppe_flax` | Steppe flax | custom |  | `biomes/steppe` | 3 / 1 | ok |
| `biomes:daisy` | Daisy | custom |  | `biomes/steppe` | 3 / 2 | ok |
| `biomes:feather_grass` | Feather grass | custom |  | `biomes/steppe` | 2 / 1 | ok |
| `biomes:steppe_sage` | Steppe sage | custom |  | `biomes/steppe` | 3 / 4 | ok |
| `biomes:adonis` | Adonis | custom |  | `biomes/steppe` | 3 / 2 | ok |
| `biomes:sown_tulip_red` | Red tulip | crop |  | `biomes/steppe` | 2 / 2 | ok |
| `biomes:sown_tulip_yellow` | Yellow tulip | crop |  | `biomes/steppe` | 2 / 2 | ok |
| `biomes:sown_tulip_white` | White tulip | crop |  | `biomes/steppe` | 2 / 2 | ok |
| `biomes:sown_tulip_pink` | Pink tulip | crop |  | `biomes/steppe` | 2 / 2 | ok |
| `materials:copperwort` | Copperwort | custom |  | `materials/copper` | 3 / 0 | ok |
| `materials:sown_copperwort` | Copperwort | crop |  | `materials/copper` | 2 / 1 | ok |
| `plants:cactus` | Cactus | custom |  | `plants/cactus` | 7 / 0 | ok |
| `plants:sown_cactus` | Cactus | crop |  | `plants/cactus` | 2 / 1 | ok |
| `plants:cattail` | Cattail | custom |  | `plants/cattail` | 7 / 0 | ok |
| `plants:sown_cattail` | Cattail | crop |  | `plants/cattail` | 2 / 1 | ok |
| `plants:clover` | Clover | custom |  | `plants/clover` | 9 / 34 | ok |
| `plants:sown_clover` | Clover | crop |  | `plants/clover` | 2 / 1 | ok |
| `plants:cranberry` | Cranberry | custom |  | `plants/cranberry` | 2 / 2 | ok |
| `plants:sown_cranberry` | Cranberry | crop |  | `plants/cranberry` | 2 / 1 | ok |
| `plants:fern` | Fern | custom |  | `plants/fern` | 10 / 0 | ok |
| `plants:sown_fern` | Fern | crop |  | `plants/fern` | 2 / 1 | ok |
| `plants:tuft` | Grass | tuft |  | `plants/grass` | 1 / 33 | ok |
| `plants:tall_grass` | Tall grass | tall_grass |  | `plants/grass`; patches: `plants/beet`, `plants/cabbage`, `plants/turnip` | 5 / 31 | ok |
| `plants:flowers` | Flowers | flowers |  | `plants/grass`; patches: `plants/peas`, `plants/bouquets` | 6 / 3 | ok |
| `plants:herbs` | Herbs | herbs |  | `plants/grass`; patches: `plants/carrot`, `plants/onion`, `plants/potato` | 5 / 0 | ok |
| `plants:sedge` | Sedge | custom |  | `plants/grass` | 2 / 0 | ok |
| `plants:sown_sedge` | Sedge | crop |  | `plants/grass` | 2 / 1 | ok |
| `plants:sown_tall_grass` | Tall grass | crop |  | `plants/grass` | 2 / 1 | ok |
| `plants:sown_herbs` | Herbs | crop |  | `plants/grass` | 2 / 1 | ok |
| `plants:sown_flowers` | Yellow flowers | crop |  | `plants/grass`; patches: `plants/bouquets` | 3 / 4 | ok |
| `plants:sown_flowers_white` | White flowers | crop |  | `plants/grass`; patches: `plants/bouquets` | 3 / 5 | ok |
| `plants:sown_flowers_red` | Red flowers | crop |  | `plants/grass`; patches: `plants/bouquets` | 7 / 3 | ok |
| `plants:sown_flowers_pink` | Pink flowers | crop |  | `plants/grass`; patches: `plants/bouquets` | 5 / 4 | ok |
| `plants:sown_flowers_orange` | Orange flowers | crop |  | `plants/grass`; patches: `plants/bouquets` | 3 / 5 | ok |
| `plants:sown_flowers_violet` | Violet flowers | crop |  | `plants/grass`; patches: `plants/bouquets` | 5 / 4 | ok |
| `plants:sown_flowers_blue` | Blue flowers | crop |  | `plants/grass`; patches: `plants/bouquets` | 3 / 4 | ok |
| `plants:beet` | Beet | crop |  | `plants/beet` | 3 / 1 | ok |
| `plants:giant_beet` | Giant beet | giant |  | `plants/beet` | 2 / 1 | ok |
| `plants:wild_beet` | Sea beet | custom |  | `plants/beet` | 6 / 0 | ok |
| `plants:cabbage` | Cabbage | crop |  | `plants/cabbage` | 3 / 1 | ok |
| `plants:giant_cabbage` | Giant cabbage | giant |  | `plants/cabbage` | 2 / 1 | ok |
| `plants:wild_cabbage` | Wild cabbage | custom |  | `plants/cabbage` | 6 / 0 | ok |
| `plants:carrot` | Carrot | crop |  | `plants/carrot` | 3 / 1 | ok |
| `plants:giant_carrot` | Giant carrot | giant |  | `plants/carrot` | 2 / 1 | ok |
| `plants:ivy` | Ivy | custom |  | `plants/ivy` | 6 / 0 | ok |
| `plants:madder` | Madder | custom |  | `plants/madder` | 5 / 0 | ok |
| `plants:sown_madder` | Madder | crop |  | `plants/madder` | 2 / 1 | ok |
| `plants:mimosa` | Shy mimosa | custom |  | `plants/mimosa` | 5 / 0 | ok |
| `plants:sown_mimosa` | Shy mimosa | crop |  | `plants/mimosa` | 2 / 1 | ok |
| `plants:monstera` | Monstera | custom |  | `plants/monstera` | 4 / 0 | ok |
| `plants:sown_monstera` | Monstera | crop |  | `plants/monstera` | 2 / 1 | ok |
| `plants:mushrooms` | Mushrooms | mushrooms |  | `plants/mushrooms` | 2 / 5 | ok |
| `plants:glow_mushrooms` | Glowing mushrooms | glow_mushrooms |  | `plants/mushrooms` | 2 / 0 | ok |
| `plants:morel` | Morels | custom |  | `plants/mushrooms` | 3 / 1 | ok |
| `plants:honey_fungus` | Honey fungus | custom |  | `plants/mushrooms` | 13 / 1 | ok |
| `plants:porcini` | Porcini | custom |  | `plants/mushrooms` | 8 / 1 | ok |
| `plants:chanterelle` | Chanterelles | custom |  | `plants/mushrooms` | 8 / 1 | ok |
| `plants:fly_agaric` | Fly agaric | custom |  | `plants/mushrooms` | 8 / 0 | ok |
| `plants:sown_mushrooms` | Mushrooms | crop |  | `plants/mushrooms` | 2 / 1 | ok |
| `plants:sown_glow_mushrooms` | Glowing mushrooms | crop |  | `plants/mushrooms` | 2 / 1 | ok |
| `plants:sown_morel` | Morels | crop |  | `plants/mushrooms` | 2 / 1 | ok |
| `plants:sown_honey_fungus` | Honey fungus | crop |  | `plants/mushrooms` | 2 / 1 | ok |
| `plants:sown_porcini` | Porcini | crop |  | `plants/mushrooms` | 2 / 1 | ok |
| `plants:sown_chanterelle` | Chanterelles | crop |  | `plants/mushrooms` | 2 / 1 | ok |
| `plants:sown_fly_agaric` | Fly agaric | crop |  | `plants/mushrooms` | 2 / 1 | ok |
| `plants:onion` | Onion | crop |  | `plants/onion` | 3 / 1 | ok |
| `plants:giant_onion` | Giant onion | giant |  | `plants/onion` | 2 / 1 | ok |
| `plants:wild_onion` | Wild onion | custom |  | `plants/onion` | 5 / 0 | ok |
| `plants:peas` | Peas | crop |  | `plants/peas` | 2 / 1 | ok |
| `plants:giant_peas` | Giant pea pod | giant |  | `plants/peas` | 1 / 1 | ok |
| `plants:potato` | Potato | crop |  | `plants/potato` | 3 / 1 | ok |
| `plants:giant_potato` | Giant potato | giant |  | `plants/potato` | 2 / 1 | ok |
| `plants:reeds` | Reed | reeds |  | `plants/reeds` | 2 / 0 | ok |
| `plants:sown_reeds` | Reed | crop |  | `plants/reeds` | 2 / 1 | ok |
| `plants:turnip` | Turnip | crop |  | `plants/turnip` | 3 / 1 | ok |
| `plants:giant_turnip` | Giant turnip | giant |  | `plants/turnip` | 2 / 1 | ok |
| `plants:water_lily` | Water lily | custom |  | `plants/water_lily` | 14 / 0 | ok |
| `plants:sown_water_lily` | Water lily | crop |  | `plants/water_lily` | 1 / 1 | ok |
| `plants:woad` | Woad | custom |  | `plants/woad` | 4 / 0 | ok |
| `plants:sown_woad` | Woad | crop |  | `plants/woad` | 2 / 1 | ok |
| `materials:coral` | Coral | custom |  | `materials/coral` | 2 / 0 | ok |
| `plants:moss` | Moss | moss |  | `plants/moss` | 2 / 0 | ok |
| `plants:sown_moss` | Moss | crop |  | `plants/moss` | 2 / 1 | ok |
| `resources:mammoth_tusk` | Mammoth tusks | custom |  | `resources/snow` | 8 / 0 | ok |
| `resources:soapstone` | Soapstone lumps | custom |  | `resources/snow` | 4 / 0 | ok |
| `resources:golden_root` | Golden root | custom |  | `resources/snow` | 4 / 0 | ok |
| `resources:cloudberry` | Cloudberry | custom |  | `resources/snow` | 3 / 0 | ok |
| `resources:sown_cloudberry` | Cloudberry | crop |  | `resources/snow` | 2 / 1 | ok |
| `materials:sunken_shell` | Seashell on the bed | custom |  | `materials/finds` | 3 / 0 | ok |
| `materials:sunken_amber` | Amber on the bed | custom |  | `materials/finds` | 3 / 0 | ok |
| `resources:obsidian_shards` | Obsidian shards | custom |  | `resources/volcanic` | 2 / 0 | ok |
| `resources:sulfur_crust` | Sulphur crust | custom |  | `resources/volcanic` | 4 / 0 | ok |
| `resources:pumice_lumps` | Pumice lumps | custom |  | `resources/volcanic` | 2 / 0 | ok |
| `plants:oak_sapling` | Oak sapling | sapling |  | `plants/oak` | 2 / 20 | ok |
| `plants:spruce_sapling` | Spruce sapling | sapling |  | `plants/spruce` | 2 / 4 | ok |
| `plants:nettle` | Nettle | custom |  | `plants/nettle` | 3 / 0 | ok |
| `plants:sown_nettle` | Nettle | crop |  | `plants/nettle` | 3 / 1 | ok |
| `plants:puffball` | Giant puffball | custom |  | `plants/puffball` | 7 / 0 | ok |
| `plants:sown_puffball` | Giant puffball | crop |  | `plants/puffball` | 2 / 1 | ok |
| `plants:sundew` | Sundew | custom |  | `plants/sundew` | 7 / 0 | ok |
| `plants:sown_sundew` | Sundew | crop |  | `plants/sundew` | 2 / 1 | ok |
| `resources:seaweed` | Seaweed | custom |  | `resources/flotsam` | 3 / 0 | ok |
| `plants:weeds` | Weeds | weed |  | `plants/weeds` | 1 / 0 | ok |
| `plants:pumpkin` | Pumpkin | crop |  | `plants/pumpkin` | 3 / 1 | ok |
| `plants:wild_pumpkin` | Wild pumpkin | custom |  | `plants/pumpkin` | 4 / 0 | ok |
| `plants:giant_pumpkin` | Giant pumpkin | giant |  | `plants/pumpkin` | 2 / 1 | ok |
| `materials:rustwort` | Rustwort | custom |  | `materials/iron` | 3 / 0 | ok |
| `materials:sown_rustwort` | Rustwort | crop |  | `materials/iron` | 2 / 1 | ok |
| `materials:tinwort` | Tinwort | custom |  | `materials/tin` | 3 / 0 | ok |
| `materials:sown_tinwort` | Tinwort | crop |  | `materials/tin` | 2 / 1 | ok |
| `materials:goldbloom` | Goldbloom | custom |  | `materials/gold` | 3 / 0 | ok |
| `materials:sown_goldbloom` | Goldbloom | crop |  | `materials/gold` | 2 / 1 | ok |
| `materials:silverweed` | Silverweed | custom |  | `materials/silver` | 3 / 0 | ok |
| `materials:sown_silverweed` | Silverweed | crop |  | `materials/silver` | 2 / 1 | ok |
| `plants:flax` | Flax | custom |  | `plants/flax` | 5 / 0 | ok |
| `plants:sown_flax` | Flax | crop |  | `plants/flax` | 2 / 1 | ok |
| `plants:ears` | Ears | ears |  | `plants/ears` | 1 / 2 | ok |
| `plants:wheat` | Wheat | crop |  | `plants/ears` | 1 / 1 | ok |
| `plants:evening_primrose` | Evening primrose | custom |  | `plants/evening_primrose` | 7 / 0 | ok |
| `plants:sown_evening_primrose` | Evening primrose | crop |  | `plants/evening_primrose` | 2 / 1 | ok |
| `plants:sunflower` | Sunflower | crop |  | `plants/sunflower` | 2 / 4 | ok |
| `plants:wild_sunflower` | Wild sunflower | custom |  | `plants/sunflower` | 3 / 0 | ok |
| `plants:giant_sunflower` | Giant sunflower | giant |  | `plants/sunflower` | 1 / 1 | ok |
| `animals:clam_bed` | Sea clams | custom |  | `animals/shellfish` | 3 / 0 | ok |
| `animals:mussel_bed` | Freshwater mussels | custom |  | `animals/shellfish` | 3 / 0 | ok |
| `plants:wild_grape` | Wild vine | custom |  | `plants/grapes` | 8 / 0 | ok |
| `plants:thyme` | Wild thyme | custom |  | `plants/herbal_tea` | 8 / 0 | ok |
| `plants:mint` | Mint | custom |  | `plants/herbal_tea` | 13 / 0 | ok |
| `plants:fireweed` | Fireweed | custom |  | `plants/herbal_tea` | 3 / 0 | ok |
| `plants:sown_thyme` | Wild thyme | crop |  | `plants/herbal_tea` | 2 / 1 | ok |
| `plants:sown_mint` | Mint | crop |  | `plants/herbal_tea` | 2 / 1 | ok |
| `plants:sown_fireweed` | Fireweed | crop |  | `plants/herbal_tea` | 2 / 1 | ok |
| `plants:wild_lemon` | Wild lemon | custom |  | `plants/tub_tree` | 3 / 0 | ok |

## Creatures (`creatures`, 112)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:human` | Human |  |  | `core` | 0 / 0 | ok |
| `animals:bat` | Bat |  |  | `animals/bat` | 11 / 2 | ok |
| `animals:beaver` | Beaver |  |  | `animals/beaver` | 5 / 3 | ok |
| `animals:beaver_kit` | Beaver kit |  |  | `animals/beaver` | 4 / 1 | ok |
| `animals:boar` | Boar |  |  | `animals/boar`; patches: `biomes/pine_wood` | 11 / 6 | ok |
| `animals:piglet` | Piglet |  |  | `animals/boar` | 6 / 1 | ok |
| `animals:butterfly` | Butterfly |  |  | `animals/butterfly` | 13 / 1 | ok |
| `animals:camel` | Camel |  |  | `animals/camel` | 13 / 5 | ok |
| `animals:camel_calf` | Camel calf |  |  | `animals/camel` | 12 / 1 | ok |
| `animals:cat` | Wild cat |  |  | `animals/cat` | 9 / 2 | ok |
| `animals:cave_fish` | Blind fish |  |  | `animals/cave_fish` | 2 / 0 | ok |
| `animals:centipede` | Centipede |  |  | `animals/centipede` | 4 / 2 | ok |
| `animals:cow` | Cow |  |  | `animals/cow` | 12 / 5 | ok |
| `animals:bull` | Bull |  |  | `animals/cow` | 9 / 2 | ok |
| `animals:calf` | Calf |  |  | `animals/cow` | 12 / 1 | ok |
| `animals:crayfish` | Cave crayfish |  |  | `animals/crayfish` | 3 / 2 | ok |
| `animals:crocodile` | Crocodile |  |  | `animals/crocodile` | 3 / 4 | ok |
| `animals:crow` | Crow |  |  | `animals/crow` | 2 / 1 | ok |
| `animals:deer` | Deer |  |  | `animals/deer`; patches: `biomes/birch_grove`, `biomes/steppe` | 16 / 4 | ok |
| `animals:fawn` | Fawn |  |  | `animals/deer` | 8 / 1 | ok |
| `animals:dog` | Dog |  |  | `animals/dog` | 6 / 3 | ok |
| `animals:dog_pup` | Puppy |  |  | `animals/dog` | 6 / 2 | ok |
| `animals:duck` | Duck |  |  | `animals/duck` | 5 / 3 | ok |
| `animals:duckling` | Duckling |  |  | `animals/duck` | 2 / 1 | ok |
| `animals:eagle` | Golden eagle |  |  | `animals/eagle` | 10 / 2 | ok |
| `animals:fennec` | Fennec |  |  | `animals/fennec` | 5 / 3 | ok |
| `animals:fennec_cub` | Fennec cub |  |  | `animals/fennec` | 4 / 1 | ok |
| `animals:fox` | Fox |  |  | `animals/fox`; patches: `biomes/birch_grove`, `biomes/steppe` | 8 / 4 | ok |
| `animals:fox_cub` | Fox cub |  |  | `animals/fox` | 5 / 1 | ok |
| `animals:frog` | Frog |  |  | `animals/frog` | 0 / 1 | ok |
| `animals:gazelle` | Gazelle |  |  | `animals/gazelle` | 10 / 3 | ok |
| `animals:gazelle_fawn` | Gazelle fawn |  |  | `animals/gazelle` | 6 / 1 | ok |
| `animals:goat` | Goat |  |  | `animals/goat` | 13 / 5 | ok |
| `animals:billy_goat` | Billy goat |  |  | `animals/goat` | 11 / 2 | ok |
| `animals:kid` | Kid |  |  | `animals/goat` | 13 / 1 | ok |
| `animals:grass_snake` | Grass snake |  |  | `animals/grass_snake` | 3 / 2 | ok |
| `animals:grouse` | Black grouse |  |  | `animals/grouse` | 11 / 2 | ok |
| `animals:hedgehog` | Hedgehog |  |  | `animals/hedgehog`; patches: `biomes/birch_grove` | 11 / 2 | ok |
| `animals:heron` | Heron |  |  | `animals/heron` | 4 / 2 | ok |
| `animals:house_cat` | Cat |  |  | `animals/house_cat` | 7 / 3 | ok |
| `animals:kitten` | Kitten |  |  | `animals/house_cat` | 7 / 1 | ok |
| `animals:mouse` | Mouse |  |  | `animals/house_cat` | 1 / 0 | ok |
| `animals:ibex` | Ibex |  |  | `animals/ibex` | 12 / 3 | ok |
| `animals:ibex_kid` | Ibex kid |  |  | `animals/ibex` | 6 / 1 | ok |
| `animals:lion` | Lion |  |  | `animals/lion` | 5 / 5 | ok |
| `animals:lion_cub` | Lion cub |  |  | `animals/lion` | 3 / 1 | ok |
| `animals:marmot` | Marmot |  |  | `animals/marmot` | 11 / 3 | ok |
| `animals:marmot_pup` | Marmot pup |  |  | `animals/marmot` | 7 / 1 | ok |
| `animals:mole` | Mole |  |  | `animals/mole` | 6 / 2 | ok |
| `animals:monitor` | Monitor lizard |  |  | `animals/monitor` | 4 / 2 | ok |
| `animals:owl` | Owl |  |  | `animals/owl`; patches: `biomes/birch_grove`, `biomes/pine_wood` | 5 / 1 | ok |
| `animals:perch` | Perch |  |  | `animals/perch` | 1 / 0 | ok |
| `animals:pika` | Pika |  |  | `animals/pika` | 9 / 2 | ok |
| `animals:ptarmigan` | Ptarmigan |  |  | `animals/ptarmigan` | 12 / 2 | ok |
| `animals:rabbit` | Hare |  |  | `animals/rabbit`; patches: `biomes/birch_grove`, `biomes/steppe` | 15 / 4 | ok |
| `animals:leveret` | Leveret |  |  | `animals/rabbit` | 10 / 1 | ok |
| `animals:raven` | Raven |  |  | `animals/raven` | 20 / 3 | ok |
| `animals:salamander` | Fire salamander |  |  | `animals/salamander` | 9 / 2 | ok |
| `animals:scorpion` | Scorpion |  |  | `animals/scorpion` | 4 / 2 | ok |
| `animals:sheep` | Sheep |  |  | `animals/sheep` | 13 / 5 | ok |
| `animals:ram` | Ram |  |  | `animals/sheep` | 11 / 2 | ok |
| `animals:lamb` | Lamb |  |  | `animals/sheep` | 10 / 1 | ok |
| `animals:snow_leopard` | Snow leopard |  |  | `animals/snow_leopard` | 8 / 3 | ok |
| `animals:leopard_cub` | Snow leopard cub |  |  | `animals/snow_leopard` | 5 / 1 | ok |
| `animals:tit` | Tit |  |  | `animals/songbirds` | 7 / 0 | ok |
| `animals:robin` | Robin |  |  | `animals/songbirds` | 5 / 0 | ok |
| `animals:goldfinch` | Goldfinch |  |  | `animals/songbirds` | 8 / 0 | ok |
| `animals:bullfinch` | Bullfinch |  |  | `animals/songbirds` | 3 / 0 | ok |
| `animals:sparrow` | Sparrow |  |  | `animals/sparrow` | 1 / 1 | ok |
| `animals:squirrel` | Squirrel |  |  | `animals/squirrel`; patches: `biomes/pine_wood` | 5 / 3 | ok |
| `animals:turtle` | Pond turtle |  |  | `animals/turtle` | 3 / 2 | ok |
| `animals:viper` | Viper |  |  | `animals/viper` | 5 / 2 | ok |
| `animals:wolf` | Wolf |  |  | `animals/wolf`; patches: `biomes/pine_wood` | 10 / 6 | ok |
| `animals:wolf_pup` | Wolf pup |  |  | `animals/wolf` | 6 / 1 | ok |
| `animals:yak` | Yak |  |  | `animals/yak` | 18 / 5 | ok |
| `animals:yak_calf` | Yak calf |  |  | `animals/yak` | 12 / 1 | ok |
| `animals:zebra` | Zebra |  |  | `animals/zebra` | 9 / 3 | ok |
| `animals:zebra_foal` | Zebra foal |  |  | `animals/zebra` | 6 / 1 | ok |
| `animals:roach` | Roach |  |  | `animals/fish` | 21 / 0 | ok |
| `animals:pike` | Pike |  |  | `animals/fish` | 18 / 0 | ok |
| `animals:salmon` | Salmon |  |  | `animals/fish` | 11 / 0 | ok |
| `animals:cod` | Cod |  |  | `animals/fish` | 4 / 0 | ok |
| `animals:parrotfish` | Parrotfish |  |  | `animals/fish` | 3 / 0 | ok |
| `animals:catfish` | Catfish |  |  | `animals/fish` | 15 / 0 | ok |
| `animals:burbot` | Burbot |  |  | `animals/fish` | 9 / 0 | ok |
| `animals:tench` | Tench |  |  | `animals/fish` | 9 / 0 | ok |
| `animals:spawning_sockeye` | Sockeye in spawning dress |  |  | `animals/fish` | 5 / 1 | ok |
| `animals:roe_sockeye` | Sockeye with roe |  |  | `animals/fish` | 5 / 1 | ok |
| `animals:spawning_atlantic` | Atlantic salmon in spawning dress |  |  | `animals/fish` | 3 / 1 | ok |
| `animals:roe_atlantic` | Atlantic salmon with roe |  |  | `animals/fish` | 3 / 1 | ok |
| `animals:spawning_pink` | Pink salmon in spawning dress |  |  | `animals/fish` | 6 / 1 | ok |
| `animals:roe_pink` | Pink salmon with roe |  |  | `animals/fish` | 6 / 1 | ok |
| `animals:bear` | Bear |  |  | `animals/bear`; patches: `biomes/pine_wood` | 11 / 6 | ok |
| `animals:bear_cub` | Bear cub |  |  | `animals/bear` | 5 / 1 | ok |
| `animals:goose` | Goose |  |  | `animals/flocks` | 2 / 4 | ok |
| `animals:crane` | Crane |  |  | `animals/flocks` | 7 / 3 | ok |
| `animals:swan` | Swan |  |  | `animals/flocks` | 9 / 3 | ok |
| `animals:moose` | Moose |  |  | `animals/moose` | 13 / 3 | ok |
| `animals:moose_calf` | Moose calf |  |  | `animals/moose` | 6 / 1 | ok |
| `animals:sow` | Sow |  |  | `animals/pig` | 38 / 4 | ok |
| `animals:hog` | Hog |  |  | `animals/pig` | 36 / 4 | ok |
| `animals:pigling` | Piglet |  |  | `animals/pig` | 34 / 2 | ok |
| `animals:donkey` | Donkey |  |  | `animals/donkey` | 13 / 5 | ok |
| `animals:donkey_foal` | Donkey foal |  |  | `animals/donkey` | 12 / 1 | ok |
| `animals:horse` | Horse |  |  | `animals/horse` | 12 / 5 | ok |
| `animals:foal` | Foal |  |  | `animals/horse` | 11 / 1 | ok |
| `animals:cave_spider` | Cave spider |  |  | `animals/cave_spider` | 3 / 2 | ok |
| `animals:hen` | Hen |  |  | `animals/chicken` | 11 / 5 | ok |
| `animals:rooster` | Rooster |  |  | `animals/chicken` | 8 / 3 | ok |
| `animals:chick` | Chick |  |  | `animals/chicken` | 8 / 1 | ok |
| `animals:ostrich` | Ostrich |  |  | `animals/ostrich` | 11 / 3 | ok |
| `animals:ostrich_chick` | Ostrich chick |  |  | `animals/ostrich` | 6 / 1 | ok |

## Biomes (`biomes`, 45)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `biomes:alpine_meadow` | Alpine meadow | alpine |  | `biomes/alpine_meadow` | 4 / 29 | ok |
| `biomes:beach` | Shore | beach |  | `biomes/beach` | 0 / 5 | ok |
| `biomes:birch_grove` | Birch grove | climate |  | `biomes/birch_grove` | 10 / 30 | ok |
| `biomes:cave` | Cave | cave |  | `biomes/cave` | 0 / 6 | ok |
| `biomes:crystal_cave` | Crystal cave | cave |  | `biomes/crystal_cave` | 1 / 3 | ok |
| `biomes:turquoise_cave` | Turquoise cave | cave |  | `biomes/crystal_cave` | 7 / 3 | ok |
| `biomes:emerald_cave` | Emerald cave | cave |  | `biomes/crystal_cave` | 6 / 3 | ok |
| `biomes:amethyst_cave` | Amethyst cave | cave |  | `biomes/crystal_cave` | 7 / 3 | ok |
| `biomes:topaz_cave` | Topaz cave | cave |  | `biomes/crystal_cave` | 5 / 3 | ok |
| `biomes:ruby_cave` | Ruby cave | cave |  | `biomes/crystal_cave` | 4 / 3 | ok |
| `biomes:deep_cave` | Deep cave | cave |  | `biomes/deep_cave` | 2 / 4 | ok |
| `biomes:desert` | Desert | climate |  | `biomes/desert` | 2 / 12 | ok |
| `biomes:flooded_cave` | Flooded cave | cave |  | `biomes/flooded_cave` | 0 / 5 | ok |
| `biomes:floodplain` | Floodplain | climate |  | `biomes/floodplain` | 8 / 28 | ok |
| `biomes:forest` | Forest | climate |  | `biomes/forest` | 13 / 36 | ok |
| `biomes:forest_steppe` | Forest steppe | climate |  | `biomes/forest_steppe` | 6 / 30 | ok |
| `biomes:glacier` | Glacier | glacier |  | `biomes/glacier` | 0 / 13 | ok |
| `biomes:ice_waste` | Ice waste | climate |  | `biomes/ice_waste` | 0 / 8 | ok |
| `biomes:island` | Island | island |  | `biomes/island` | 6 / 1 | ok |
| `biomes:tropical_island` | Tropical island | island |  | `biomes/island` | 4 / 2 | ok |
| `biomes:rocky_island` | Rocky island | island |  | `biomes/island` | 3 / 1 | ok |
| `biomes:jungle` | Jungle | climate |  | `biomes/jungle` | 8 / 12 | ok |
| `biomes:lava_cave` | Lava cave | cave |  | `biomes/lava_cave` | 2 / 3 | ok |
| `biomes:mangrove` | Mangroves | swamp |  | `biomes/mangrove` | 3 / 9 | ok |
| `biomes:maple_wood` | Maple wood | climate |  | `biomes/maple_wood` | 9 / 16 | ok |
| `biomes:meadow` | Meadow | climate |  | `biomes/meadow` | 11 / 33 | ok |
| `biomes:mushroom_cave` | Mushroom cave | cave |  | `biomes/mushroom_cave` | 1 / 4 | ok |
| `biomes:oasis` | Oasis | by_water |  | `biomes/oasis` | 4 / 11 | ok |
| `biomes:peat_bog` | Peat bog | climate |  | `biomes/peat_bog` | 5 / 22 | ok |
| `biomes:plateau` | Plateau | plateau |  | `biomes/plateau` | 2 / 21 | ok |
| `biomes:red_rocks` | Red rocks | climate |  | `biomes/red_rocks` | 2 / 10 | ok |
| `biomes:rock` | Rocks | rock |  | `biomes/rock` | 0 / 19 | ok |
| `biomes:rocky_desert` | Rocky desert | climate |  | `biomes/rocky_desert` | 1 / 11 | ok |
| `biomes:salt_flat` | Salt flat | climate |  | `biomes/salt_flat` | 0 / 4 | ok |
| `biomes:savanna` | Savanna | climate |  | `biomes/savanna` | 4 / 20 | ok |
| `biomes:sea` | Sea | sea |  | `biomes/sea` | 0 / 1 | ok |
| `biomes:steppe` | Steppe | climate |  | `biomes/steppe` | 2 / 36 | ok |
| `biomes:stony_tundra` | Stony tundra | climate |  | `biomes/stony_tundra` | 3 / 18 | ok |
| `biomes:swamp` | Swamp | swamp |  | `biomes/swamp` | 5 / 24 | ok |
| `biomes:taiga` | Taiga | climate |  | `biomes/taiga` | 8 / 32 | ok |
| `biomes:tropical_beach` | Tropical shore | beach |  | `biomes/tropical_beach` | 1 / 4 | ok |
| `biomes:tropical_sea` | Tropical sea | sea |  | `biomes/tropical_sea` | 0 / 3 | ok |
| `biomes:tundra` | Tundra | climate |  | `biomes/tundra` | 4 / 20 | ok |
| `biomes:volcanic` | Volcanic land | volcanic |  | `biomes/volcanic` | 5 / 1 | ok |
| `biomes:pine_wood` | Pine forest | climate |  | `biomes/pine_wood` | 6 / 24 | ok |

## Start (`starts`, 1)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:default` | Standard start |  | Empty hands, an empty bag and a campfire at the spawn point. | `core`; patches: `tools/chest` | 2 / 0 | ok |

## Eras (`eras`, 7)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:foraging` | Survival without tools | order 0 | Gathering by hand: branches, fiber, stones, berries and mushrooms; simple things made from them by hand. | `core` | 0 / 0 | ok |
| `core:primitive` | Primitive tools | order 1 | Cord, campfire, workbench, stone and wooden tools, logs and planks, chest. | `core` | 0 / 40 | ok |
| `core:bone_leather` | Wood, bone and leather | order 2 | Butchering, drying rack, leather from hide and fat, bone needle and glue, candle, bows and sling, cloth. | `core` | 0 / 69 | ok |
| `core:bronze` | Pottery and early metalworking | order 3 | Kiln, brick, charcoal, forge, copper and copper tools. | `core` | 0 / 14 | ok |
| `core:alloy` | Bronze | order 4 | Tin, crucible, bronze alloy and bronze tools that can mine iron ore. | `core` | 0 / 6 | ok |
| `core:iron` | Iron | order 5 | Iron ore, bloomery and bloom, iron ingots, anvil and iron tools. | `core` | 0 / 7 | ok |
| `core:steel` | Steel | order 6 | Steel from iron and charcoal in a crucible, and steel tools. | `core` | 0 / 2 | ok |

## Sounds (`sounds`, 206)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `animals:bat` | Bat: squeaks |  |  | `animals/bat` | 0 / 0 | ok |
| `animals:beaver_gnaw` | Beaver: gnawing |  |  | `animals/beaver` | 0 / 0 | ok |
| `animals:beaver_slap` | Beaver: a slap of the tail |  |  | `animals/beaver` | 0 / 0 | ok |
| `animals:boar` | Boar grunt |  |  | `animals/boar` | 0 / 0 | ok |
| `animals:camel` | Camel: a groan |  |  | `animals/camel` | 0 / 0 | ok |
| `animals:camel_snort` | Camel: a snort |  |  | `animals/camel` | 0 / 0 | ok |
| `animals:camel_calf` | Camel calf: a bleat |  |  | `animals/camel` | 0 / 0 | ok |
| `animals:cat` | Meow |  |  | `animals/cat` | 0 / 0 | ok |
| `animals:centipede` | Centipede: a rustle |  |  | `animals/centipede` | 0 / 0 | ok |
| `animals:cow` | Cow: a moo |  |  | `animals/cow` | 0 / 0 | ok |
| `animals:bull` | Bull: a bellow |  |  | `animals/cow` | 0 / 0 | ok |
| `animals:bull_snort` | Bull: a snort |  |  | `animals/cow` | 0 / 0 | ok |
| `animals:calf` | Calf: a moo |  |  | `animals/cow` | 0 / 0 | ok |
| `animals:crocodile` | Crocodile: a growl |  |  | `animals/crocodile` | 0 / 0 | ok |
| `animals:crow` | Caw |  |  | `animals/crow` | 0 / 0 | ok |
| `animals:deer` | Deer call |  |  | `animals/deer` | 0 / 0 | ok |
| `animals:dog_bark` | Dog: barking |  |  | `animals/dog` | 0 / 0 | ok |
| `animals:pup_yap` | Puppy: yapping |  |  | `animals/dog` | 0 / 0 | ok |
| `animals:duck` | Quack |  |  | `animals/duck` | 0 / 0 | ok |
| `animals:duckling` | Duckling: a peep |  |  | `animals/duck` | 0 / 0 | ok |
| `animals:eagle` | Golden eagle: a cry |  |  | `animals/eagle` | 0 / 0 | ok |
| `animals:fennec` | Fennec: a yap |  |  | `animals/fennec` | 0 / 0 | ok |
| `animals:fox` | Fox bark |  |  | `animals/fox` | 0 / 0 | ok |
| `animals:frog` | Croak |  |  | `animals/frog` | 0 / 0 | ok |
| `animals:gazelle` | Gazelle: a snort |  |  | `animals/gazelle` | 0 / 0 | ok |
| `animals:goat` | Goat: a bleat |  |  | `animals/goat` | 0 / 0 | ok |
| `animals:billy_goat` | Billy goat: a bleat |  |  | `animals/goat` | 0 / 0 | ok |
| `animals:kid` | Kid: a bleat |  |  | `animals/goat` | 0 / 0 | ok |
| `animals:snake_hiss` | Grass snake: a hiss |  |  | `animals/grass_snake` | 0 / 0 | ok |
| `animals:grouse` | Black grouse: bubbling and hissing |  |  | `animals/grouse` | 0 / 0 | ok |
| `animals:hedgehog` | Hedgehog snort |  |  | `animals/hedgehog` | 0 / 0 | ok |
| `animals:heron` | Heron: a croak |  |  | `animals/heron` | 0 / 0 | ok |
| `animals:house_cat_meow` | Cat: meow |  |  | `animals/house_cat` | 0 / 0 | ok |
| `animals:kitten_mew` | Kitten: mew |  |  | `animals/house_cat` | 0 / 0 | ok |
| `animals:cat_purr` | Cat: purring |  |  | `animals/house_cat` | 0 / 0 | ok |
| `animals:mouse_squeak` | Mouse: squeak |  |  | `animals/house_cat` | 0 / 0 | ok |
| `animals:ibex` | Ibex: a bleat |  |  | `animals/ibex` | 0 / 0 | ok |
| `animals:ibex_snort` | Ibex: a snort |  |  | `animals/ibex` | 0 / 0 | ok |
| `animals:ibex_clash` | Ibexes: horns clash |  |  | `animals/ibex` | 0 / 0 | ok |
| `animals:lion` | Lion: a roar |  |  | `animals/lion` | 0 / 0 | ok |
| `animals:lion_growl` | Lion: a growl |  |  | `animals/lion` | 0 / 0 | ok |
| `animals:lion_cub` | Lion cub: a mew |  |  | `animals/lion` | 0 / 0 | ok |
| `animals:marmot_whistle` | Marmot: a whistle |  |  | `animals/marmot` | 0 / 0 | ok |
| `animals:mole` | Mole: a squeak |  |  | `animals/mole` | 0 / 0 | ok |
| `animals:monitor` | Monitor lizard: a hiss |  |  | `animals/monitor` | 0 / 0 | ok |
| `animals:owl` | Owl |  |  | `animals/owl` | 0 / 0 | ok |
| `animals:pika` | Pika: a squeak |  |  | `animals/pika` | 0 / 0 | ok |
| `animals:ptarmigan` | Ptarmigan: a croak |  |  | `animals/ptarmigan` | 0 / 0 | ok |
| `animals:rabbit` | Rabbit squeak |  |  | `animals/rabbit` | 0 / 0 | ok |
| `animals:raven` | Raven: croaking |  |  | `animals/raven` | 0 / 0 | ok |
| `animals:scorpion` | Scorpion: a rustle |  |  | `animals/scorpion` | 0 / 0 | ok |
| `animals:sheep` | Sheep: a bleat |  |  | `animals/sheep` | 0 / 0 | ok |
| `animals:lamb` | Lamb: a bleat |  |  | `animals/sheep` | 0 / 0 | ok |
| `animals:snow_leopard` | Snow leopard: a chuff |  |  | `animals/snow_leopard` | 0 / 0 | ok |
| `animals:snow_leopard_growl` | Snow leopard: a growl |  |  | `animals/snow_leopard` | 0 / 0 | ok |
| `animals:leopard_cub` | Snow leopard cub: a mew |  |  | `animals/snow_leopard` | 0 / 0 | ok |
| `animals:sparrow` | Chirping |  |  | `animals/sparrow` | 0 / 0 | ok |
| `animals:bird` | Birds |  |  | `animals/sparrow` | 0 / 0 | ok |
| `animals:squirrel` | Squirrel chatter |  |  | `animals/squirrel` | 0 / 0 | ok |
| `animals:viper_hiss` | Viper: a hiss |  |  | `animals/viper` | 0 / 0 | ok |
| `animals:wolf_howl` | Wolf howl |  |  | `animals/wolf` | 0 / 0 | ok |
| `animals:wolf_growl` | Wolf growl |  |  | `animals/wolf` | 0 / 0 | ok |
| `animals:yak` | Yak: a grunt |  |  | `animals/yak` | 0 / 0 | ok |
| `animals:yak_snort` | Yak: a snort |  |  | `animals/yak` | 0 / 0 | ok |
| `animals:yak_calf` | Yak calf: a grunt |  |  | `animals/yak` | 0 / 0 | ok |
| `animals:zebra` | Zebra: a bark |  |  | `animals/zebra` | 0 / 0 | ok |
| `materials:knock` | Knock on planks |  |  | `materials/planks` | 0 / 0 | ok |
| `music:note_pluck` | Note, pluck |  |  | `music` | 0 / 0 | ok |
| `music:note_bell` | Note, bell |  |  | `music` | 0 / 0 | ok |
| `music:pad` | Long tone |  |  | `music` | 0 / 0 | ok |
| `music:note_flute` | Note, flute |  |  | `music` | 0 / 0 | ok |
| `music:note_kalimba` | Note, kalimba |  |  | `music` | 0 / 0 | ok |
| `music:note_choir` | Note, choir |  |  | `music` | 0 / 0 | ok |
| `music:drone` | Low drone |  |  | `music` | 0 / 0 | ok |
| `plants:wasps` | Wasps buzzing |  |  | `plants/wasp_nest` | 0 / 0 | ok |
| `resources:step_sand` | Step on sand |  |  | `resources/soil` | 0 / 0 | ok |
| `resources:step_mud` | Step in mud |  |  | `resources/soil` | 0 / 0 | ok |
| `resources:step_gravel` | Step on scree |  |  | `resources/stone` | 0 / 0 | ok |
| `plants:chop` | Hit on wood |  |  | `plants/wood` | 0 / 0 | ok |
| `plants:rustle` | Rustle of leaves |  |  | `plants/wood` | 0 / 0 | ok |
| `plants:step_wood` | Step on wood |  |  | `plants/wood` | 0 / 0 | ok |
| `plants:step_leaves` | Step in fallen leaves |  |  | `plants/wood` | 0 / 0 | ok |
| `sounds:wind` | Wind |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:rain` | Rain |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:hail` | Hail |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:blizzard` | Blizzard |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:water` | Water |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:spring` | Spring |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:whirl` | Whirlwind |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:fire` | Campfire |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:crickets` | Crickets |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:cricket` | A cricket |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:thunder` | Thunder |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:meteor_fly` | Meteor flying over |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:meteor_boom` | Meteor striking far off |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:meteor_strike` | Meteor striking near |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:meteor_tick` | Cooling meteorite |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:meteor_hiss` | Water on a hot meteorite |  |  | `sounds/nature` | 0 / 0 | ok |
| `sounds:step_grass` | Step on grass |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:step_dirt` | Step on earth |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:step_stone` | Step on stone |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:step_snow` | Step on snow |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:step_water` | Step in water |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:swim` | Stroke |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:jump` | Jump |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:land` | Landing |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:land_snow` | Landing in snow |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:ice_crack` | Ice cracking |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:tool_break` | Tool breaking |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:splash` | Splash |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:dig` | Digging |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:hit_stone` | Hit on stone |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:place` | Block placed |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:pickup` | Pickup |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:craft` | Done |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:eat` | Food |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:whistle` | Whistle |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:ignite` | Fire lit |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death` | Death |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death_light` | A light rising |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death_dust` | Dust blown away |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death_sepia` | An old photograph |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death_flowers` | Flowers coming up |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death_ghost` | A ghost rising |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death_rings` | Rings on water |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death_night` | Night falling |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death_moths` | Moths |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death_leaves` | Falling leaves |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death_snow` | Snow |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death_stars` | Stars coming out |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:death_fog` | Fog |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:draw_tick` | Drawing a bow |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:blow_charge` | A blow gathering strength |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:shot_fly` | Arrow in flight |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:shot_hit` | Arrow hits |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:shot_land` | Arrow into the ground |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:hit_blade` | Blade hits |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:hit_blunt` | Blunt blow |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:hit_fist` | Fist hits |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:hit_shell` | Blow on a shell |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:body_hit` | Blow taken |  |  | `sounds/player` | 0 / 0 | ok |
| `sounds:click` | Button |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:tab` | Tab |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:open` | Window opened |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:close` | Window closed |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:level_up` | New skill level |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:call_here` | Call «Here» |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:ask` | Another player asks |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:discovery` | A place discovered |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:duel_count` | Duel: countdown |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:duel_fight` | Duel: «Fight!» |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:duel_won` | Duel won |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:duel_lost` | Duel lost |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:card_lands` | Card falls into place |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:card_gather` | Cards draw together |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:card_made` | Card put together |  |  | `sounds/ui` | 0 / 0 | ok |
| `sounds:card_off` | Card flies off |  |  | `sounds/ui` | 0 / 0 | ok |
| `tools:bow_loose` | Bowstring |  |  | `tools/bow` | 0 / 0 | ok |
| `animals:bear` | Bear roar |  |  | `animals/bear` | 0 / 0 | ok |
| `animals:goose` | Honking of a goose |  |  | `animals/flocks` | 0 / 0 | ok |
| `animals:bird_call` | Bird call |  |  | `animals/flocks` | 0 / 0 | ok |
| `animals:crane` | Trumpeting of a crane |  |  | `animals/flocks` | 0 / 0 | ok |
| `animals:swan` | Call of a swan |  |  | `animals/flocks` | 0 / 0 | ok |
| `animals:moose` | Moose: a low |  |  | `animals/moose` | 0 / 0 | ok |
| `animals:moose_calf` | Moose calf: a bleat |  |  | `animals/moose` | 0 / 0 | ok |
| `animals:pig` | Pig: a grunt |  |  | `animals/pig` | 0 / 0 | ok |
| `animals:pigling` | Piglet: a squeal |  |  | `animals/pig` | 0 / 0 | ok |
| `animals:donkey` | Donkey: a bray |  |  | `animals/donkey` | 0 / 0 | ok |
| `animals:donkey_snort` | Donkey: a snort |  |  | `animals/donkey` | 0 / 0 | ok |
| `animals:donkey_foal` | Donkey foal: a bray |  |  | `animals/donkey` | 0 / 0 | ok |
| `animals:horse` | Horse: a neigh |  |  | `animals/horse` | 0 / 0 | ok |
| `animals:horse_snort` | Horse: a snort |  |  | `animals/horse` | 0 / 0 | ok |
| `animals:foal` | Foal: a neigh |  |  | `animals/horse` | 0 / 0 | ok |
| `animals:hoof` | Horse: a hoofbeat |  |  | `animals/horse` | 0 / 0 | ok |
| `tools:ivory_note` | Ivory flute |  |  | `tools/ivory` | 0 / 0 | ok |
| `tools:bowl_ring` | Singing bowl |  |  | `tools/meteorite` | 0 / 0 | ok |
| `tools:bell_ring` | Bell |  |  | `tools/bell` | 0 / 0 | ok |
| `tools:pipe_note` | Pipe |  |  | `tools/instruments` | 0 / 0 | ok |
| `tools:gusli_note` | Gusli |  |  | `tools/instruments` | 0 / 0 | ok |
| `tools:drum_boom` | Drum: the middle |  |  | `tools/instruments` | 0 / 0 | ok |
| `tools:drum_tap` | Drum: the rim |  |  | `tools/instruments` | 0 / 0 | ok |
| `tools:clock_strike` | Clock striking |  |  | `tools/mahogany` | 0 / 0 | ok |
| `tools:music_box_note` | Music box note |  |  | `tools/music_box` | 0 / 0 | ok |
| `tools:ball_kick` | Ball kicked |  |  | `tools/rubber` | 0 / 0 | ok |
| `tools:mow` | Mowing |  |  | `tools/scythe` | 0 / 0 | ok |
| `tools:shield_wood` | Blow on a wooden shield |  |  | `tools/shield` | 0 / 0 | ok |
| `tools:shield_metal` | Blow on a metal shield |  |  | `tools/shield` | 0 / 0 | ok |
| `tools:skate` | Skating on ice |  |  | `tools/skates` | 0 / 0 | ok |
| `animals:spider_hiss` | Cave spider: a hiss |  |  | `animals/cave_spider` | 0 / 0 | ok |
| `tools:swish` | Swing |  |  | `tools/sword` | 0 / 0 | ok |
| `animals:hen` | Clucking |  |  | `animals/chicken` | 0 / 0 | ok |
| `animals:hen_alarm` | Startled cackling |  |  | `animals/chicken` | 0 / 0 | ok |
| `animals:rooster` | Rooster crowing |  |  | `animals/chicken` | 0 / 0 | ok |
| `animals:chick` | Peeping |  |  | `animals/chicken` | 0 / 0 | ok |
| `animals:ostrich` | Ostrich: a boom |  |  | `animals/ostrich` | 0 / 0 | ok |
| `animals:ostrich_hiss` | Ostrich: a hiss |  |  | `animals/ostrich` | 0 / 0 | ok |
| `animals:ostrich_chick` | Ostrich chick: a peep |  |  | `animals/ostrich` | 0 / 0 | ok |
| `plants:bees` | Bees humming |  |  | `plants/beekeeping` | 0 / 0 | ok |
| `animals:whale_song` | Humpback whale: song |  |  | `animals/whale` | 0 / 0 | ok |
| `animals:whale_clicks` | Sperm whale: clicks |  |  | `animals/whale` | 0 / 0 | ok |
| `animals:whale_blow` | Whale: a breath |  |  | `animals/whale` | 0 / 0 | ok |
| `animals:whale_rise` | Whale: rising out of the water |  |  | `animals/whale` | 0 / 0 | ok |
| `animals:whale_splash` | Whale: falling back into the water |  |  | `animals/whale` | 0 / 0 | ok |
| `animals:milk_jet` | Milking: a jet into the bucket |  |  | `animals/milk` | 0 / 0 | ok |
| `tools:wind_chime` | Wind chime |  |  | `tools/wind_chime` | 0 / 0 | ok |
| `tools:zip_roll` | Zip line roller |  |  | `tools/zip_line` | 0 / 0 | ok |

## Knowledge book articles (`guide`, 92)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:first_day` | The first day |  | Good steps to start with. They tick themselves off as you go. Nothing is given for them, and none of them is a must. | `core` | 11 / 0 | ok |
| `core:book` | The knowledge book |  | The book keeps what your character has learned: things and their recipes, stations, animals and plants. New entries carry a dot. Articles about the world open as you meet it, and the tips are open from the start. | `core` | 0 / 0 | ok |
| `core:night` | Night |  | At night it is dark and some beasts go hunting. A campfire or a torch gives light and keeps the animals off. When every player sleeps, the night passes faster. | `core` | 0 / 0 | ok |
| `core:eclipse` | Solar eclipse |  | Once in three years, on a clear day, the moon goes over the sun, and each time in another season. A little before it a line on the screen says so.
First the light thins, and the sun's spots in the shade of the trees turn into crescents. Then the moon's shadow runs over the land, and for a short while it is dark. It gets about eight degrees colder, so in the cold months have something warm on or a fire at hand.
The animals take it for the evening: the birds fall silent, the hens settle down to sleep, owls and wolves wake up. The fish bite as at dusk. When the light comes back, the birds greet it as they do the morning. | `core` | 1 / 0 | ok |
| `core:hunger` | Satiety |  | Satiety is the bar under the loaf, 100 at most. It drops by 60 a game day, so a full stomach lasts about a day and a half.
Below 25 you are hungry: stamina fills only to 60 and comes back half as fast. Wounds heal only while satiety is over 50. At zero you lose 100 health a game day.
Eat berries, mushrooms, fish and meat: the card of a food shows how much it fills, and better quality fills more. A hearty meal also gives golden health.
A varied table: three different dishes (cooked, dried, salted, a jam, a bread; the card of such food shows a steaming bowl) eaten within a game day make a hearty table while it holds: stamina comes back a quarter faster, and as it begins you get a cell of golden health. Eating the same every day is no harm. | `core` | 0 / 0 | ok |
| `core:thirst` | Water |  | Water is the bar under the mug, 100 at most. It drops by 70 a game day, half as fast again while you are hot.
Below 25 you are thirsty: stamina fills only to 60, comes back half as fast, and wounds do not heal. At zero you lose 120 health a game day, faster than from hunger.
Drink at a river or a lake, or carry water in a waterskin or a bucket. Now and then in the woods and on wooded hillsides a spring rises: a small pool among stones whose water is clean.
In deep winter, when all the water is ice, drink at a hole cut in it, or melt snow (6) in a clay pot on a campfire into an empty waterskin. A handful of snow quenches a little but chills you. | `core` | 0 / 0 | ok |
| `core:cold` | Warmth |  | Warmth is the bar under the thermometer: 50 is comfortable. It moves towards what the air feels like: from 12 to 26 °C is comfortable, night, winter and wet clothes make it colder.
Below 30 you are cold: stamina fills only to 60 and wounds do not heal. Below 12 you freeze and lose 50 health a game day. Over 80 you are hot: stamina fills only to 75 and thirst comes half as fast again.
Clothes add degrees (wet ones half as many), a fire and a roof warm you, a warming tea makes the cold felt less. A hot spring of volcanic land warms you in the hardest frost too, and keeping still in it you rest as by a fire; warmed through, you catch no cold wet for a while. | `core` | 0 / 0 | ok |
| `core:illness` | Illness |  | Food past half its freshness may upset your stomach, the staler the likelier; so may a gulp of raw water from a lake or a river, and more often from a swamp. A waterskin, a well, a spring, rain and boiled water are safe.
While ill, satiety goes half as fast again and work, jumps and swimming cost half as much stamina again. It never takes health and passes by itself in two game days.
A cup of herbal tea takes half the time left off, more with herbalism; the herbal blend and the healing balm cure at once.
A cold: stay long wet (half soaked or more) in air colder than 12° and you catch one. Half way there a drop with a snowflake shows by the bars. Drying off, warming up or a fire near takes the chill away, sitting by a fire stops it at once. With a cold you sneeze now and then and the air feels 5° colder for about ten minutes; it never takes health, may come on top of an upset stomach, and a herbal tea eases both. | `core` | 0 / 0 | ok |
| `core:wet` | Wet clothes |  | Rain under the open sky soaks you in a few minutes, snow four times slower; in water you are wet through at once. A drop beside the bars shows it.
Wet clothes keep only half their warmth. They dry by themselves in about a quarter of a game day, twice as fast under a roof and much faster by a fire. | `core` | 0 / 0 | ok |
| `core:rain` | Rain |  | Rain soaks your clothes and falls on the fires under the open sky. Beds in the rain are watered by it. | `core` | 0 / 0 | ok |
| `core:snow` | Snow |  | Snow falls only in winter. It lies on the ground, and hands can gather it. Still water freezes: cut a hole in the ice to fish through it. | `core` | 0 / 0 | ok |
| `core:wounds` | Health |  | Health is the row of cells by the heart: 100, ten cells of 10. Physique adds a cell every second level, up to five more. Golden cells over the row (a hearty meal, a tea, sleep or sitting by a fire: up to 30) are lost first and fade with time.
It heals by itself, 50 a game day, while satiety is over 50, water over 25 and you are not cold, or sitting by a fire with any satiety above nothing; asleep, twice as fast. A bandage or puffball powder heals at once, a poultice, nettle salve or the healing balm over a while, a rosehip or fireweed tea as you drink. Herbalism makes every medicine heal more.
It is lost to hunger and thirst at zero, to freezing, to falls from more than 6 levels (8 for each level more, half into shallow water), to fire, to drowning and to blows of beasts and players. At zero you die. | `core` | 0 / 0 | ok |
| `core:sleep` | Vigour and sleep |  | Vigour is the bar under the moon, 100 at most. Awake it drops by 45 a game day. Below 25 you are sleepy: stamina fills only to 60 and comes back half as fast.
Sleep brings it back, 150 a game day, faster under a roof and on bedding, faster still after a calming tea. Asleep, stamina comes back and wounds heal twice as fast. You can lie down once vigour is below 90, and you wake by yourself when rested in daylight. A whole night (6 game hours or more) in a bed under a roof gives a rested morning: for half a game day work costs a quarter less stamina.
When every player sleeps, the night passes faster. | `core` | 0 / 0 | ok |
| `core:death` | Death and the sack |  | What your bag holds stays in a sack where you died, what you wear stays on you. The sack lies for five days of the game, then it is gone. An amber mark at the edge of the screen leads to it: press the mark to see how long the sack will lie, or to walk there. You choose where to wake up: in your bed, at your campfire or at a teammate's. Your skills and the recipes you learned stay with you.
You can play otherwise: lose everything, what you wear too, or nothing at all. For your own worlds this is chosen in «Settings → Game», on a server its host decides. | `core` | 0 / 0 | ok |
| `core:stamina` | Stamina |  | Stamina is the thin bar under the health, 100 at most. Jumps cost 4, a swing of an axe 5, of a pickaxe or a shovel 3, gathering 1; swimming costs 5 a second, and walking against a blizzard eats it too. A skilled hand spends less per swing.
At rest it comes back 12 a second: a little slower just after work, twice as fast asleep, half as fast overloaded. Hungry, thirsty, sleepy or cold, it fills only to 60 and comes back half as fast; hot, only to 75. Below 10 you walk slower.
In deep water with no stamina left you drown: get ashore in time. A strengthening tea, or a rested morning after a good night in a bed under a roof, makes work cheaper for a while. | `core` | 0 / 0 | ok |
| `core:load` | Load |  | What you carry weighs: the bag shows the kilograms and the limit, 40 kg, plus 6 for each level of strength (up to 60 more).
From 70% of the limit strength grows as you walk, twice as fast past the limit. Over the limit stamina comes back half as fast and you walk slower and slower: at half again the limit you barely crawl. | `core` | 0 / 0 | ok |
| `core:campfire` | The campfire |  | A campfire warms, gives light, keeps the animals off and cooks. It needs fuel: put branches and logs on it from the bag or, when it has none, from the chests near. Rain can put it out.
Tap it and lay meat, fish or mushrooms into its slots: they roast by themselves while the fire burns, and what is ready waits there. For a stew lay the meat in and choose the dish: the rest and the water come from the bag and the chests near.
Sit down by a burning fire (on a seat or with the «Sit» gesture): you warm up and dry twice as fast, wounds heal even when you are hungry (as long as you are not starving or parched), and golden health grows, up to 10. Sitting there, you never stay cold and the frost does not hurt. | `core` | 1 / 0 | ok |
| `core:stations` | Stations |  | At a station you make what hands alone cannot. Stand next to it to see its recipes in crafting. Materials are taken from the bag, then from the chests near; with the bag full, what is made goes into a chest near. | `core` | 1 / 0 | ok |
| `core:autumn` | Autumn |  | In autumn the fruit of the trees ripens and the days grow shorter. Store food: in winter there is little to gather. | `core` | 1 / 0 | ok |
| `core:winter` | Winter |  | Winter is cold and its days are short. Herbs and berries do not grow, many birds fly south. Warm clothes and fire matter most. Unripe crops on open beds die at its first frost, ripe ones wait under the snow until reaped; two days before it a line warns you and frost whitens the beds in the morning. | `core` | 0 / 0 | ok |
| `core:thin_ice` | Thin ice |  | While the water is still freezing, the ice by its edge is thin: dark, with a web of cracks. It cracks underfoot and gives way if you linger. Icy water chills you fast: get out and warm up by a fire. Once all the water is frozen, the ice holds. | `core` | 1 / 0 | ok |
| `core:path` | Trodden paths |  | Where people walk often, the grass is trampled short, then worn into a bare path. Walking along a path is a little quicker. A path nobody walks for several days grows over again. A road laid of setts or deck boards is quicker still and never grows over. | `core` | 1 / 0 | ok |
| `core:wildfire` | Forest fire |  | In a dry summer thunderstorm lightning can set a tree alight. The fire creeps downwind through the trees and dry grass; rain and water put it out, and it keeps away from claimed land and from what people built. Burnt trees leave charcoal and ash by their stumps, and the burn comes back to life: in a couple of days morels come up on it, a week on fireweed blooms there and young trees take root, and in about three weeks it is grass again. | `core` | 1 / 0 | ok |
| `core:weather_signs` | Weather signs |  | Nature tells of the weather ahead. Before rain the smoke of a campfire lies low along the ground and birds fly low; a red sunset foretells a storm in the night or by morning. Silent flashes at the edge of the land are heat lightning: a thunderstorm will come from that side. While it plays, watered crops grow three times as fast and fish bite more often. When the sun comes out right after a summer rain, the ground and the roofs steam for a couple of minutes: puffballs come up twice as fast, and animals notice you only from a quarter closer. A weather vane shows where the wind comes from and how hard it blows, and warns of a downpour, thunderstorm, hail or blizzard about half a day before it comes. | `core` | 1 / 0 | ok |
| `core:crew` | Working together |  | When another player fells a tree, digs, builds by the blueprint or works at a station near you, the action button turns lilac with the same word: press it to help. Two work 2.2 times faster, three 3.3 times, five 5.5 times: together each works faster than alone.
Felling needs an axe in your hand, digging a shovel or a pickaxe. You spend your own stamina and your tool wears; you learn the skill of the work, and what it gives goes as usual. Press it again to stop. | `core` | 1 / 0 | ok |
| `core:cellar` | Cellar |  | Food keeps longer in a chest under a roof, and longer still in the cold of the ground: dig a pit, set a chest at its bottom and close it with a hatch. The deeper, the colder, up to five times longer at six cells down. A cave keeps food too; in winter everything keeps longer. | `core` | 1 / 0 | ok |
| `core:tools` | Tools |  | A tap on what the tool in your hand cannot work, a tree with a pickaxe, stone with a shovel, ore too hard for the pickaxe, takes the best tool for it from the bag; so does the action button when the hand has nothing to do in front. A tool that breaks is replaced by the best of its kind from the bag.
Weapons, a fishing rod and the farming tools stay in the hand. Turn it off in «Settings → Game → More settings → Take the right tool».
The strip under a tool shows how many strokes it has left; with a tenth of them left it blinks at every stroke. A tool is mended with a button in the bag: near a workbench for materials, far from one with a whetstone, if it lies in the bag. The stone grinds away a fifth of what it gives back (the grey end of the strip), and a workbench brings that back too. | `core` | 1 / 0 | ok |
| `core:pickup` | What not to pick up |  | Things lying near your feet fly into the bag by themselves; «Settings → Game → Auto pickup» says which: everything, what the bag already has, food or nothing.
What you never want, earth and stone from a pit, for one, mark in the bag: choose it and press the struck-through hand, «Don't pick up». A small red cross shows on its cell, and the pickup leaves it lying in every mode; a tap on it still takes it. Press again to take the mark off; the marked things are also listed under «Auto pickup», with a button that takes every mark off. | `core` | 1 / 0 | ok |
| `core:skills` | Skills |  | A skill grows from its own work: chopping from chopping, crafting from things made, smithing from metal smelted and forged. Each level makes the work faster, and many recipes open only at a certain level, up to the tenth — the book shows it on such a recipe, a skill's card lists what each level opens, and the skill's hint on the «Character» tab names what the next one opens. The same recipe made again teaches less until four other recipes were made in between, so vary the work. A skill left unused for long fades very slowly, never below half of its best; recipes once open are never forgotten. | `core` | 0 / 0 | ok |
| `core:mastery` | Hallmarks and masterpieces |  | The more things of one kind you have made, the better the new ones come out. There are five kinds: tools, weapons, clothes, ornaments and furniture.
A practised hand sets its hallmark beside your name on the thing: copper, bronze, iron, steel, gold. Each adds 4 to the quality of new things of that kind. A thing better than 100 is a masterpiece: tools and weapons last longer than plain ones and clothes are warmer, by up to 70%. The cell of a masterpiece has golden corners.
Harder recipes teach more, the same thing over and over teaches less. A hallmark never fades, however long you have made nothing. | `core` | 0 / 0 | ok |
| `core:tips_first_steps` | First steps |  |  | `core` | 10 / 0 | ok |
| `core:tips_craft` | Crafting |  |  | `core` | 14 / 0 | ok |
| `core:tips_metal` | Ore and metal |  |  | `core` | 12 / 0 | ok |
| `core:tips_body` | Body and health |  |  | `core` | 4 / 0 | ok |
| `core:tips_food` | Food and water |  |  | `core` | 7 / 0 | ok |
| `core:tips_weather` | Weather and seasons |  |  | `core` | 7 / 0 | ok |
| `core:tips_garden` | Garden and orchard |  |  | `core` | 12 / 0 | ok |
| `core:tips_fishing` | Fishing and water |  |  | `core` | 11 / 0 | ok |
| `core:tips_hunting` | Hunting and animals |  |  | `core` | 11 / 0 | ok |
| `core:tips_building` | Building |  |  | `core` | 4 / 0 | ok |
| `core:tips_home` | Home and rest |  |  | `core` | 12 / 0 | ok |
| `core:tips_travel` | Travel and the map |  |  | `core` | 8 / 0 | ok |
| `core:tips_together` | Together |  |  | `core` | 4 / 0 | ok |
| `core:tips_controls` | Controls and settings |  |  | `core` | 3 / 0 | ok |
| `animals:camels` | Camels |  | Wild camels wander the deserts in small herds. Feed one mown grass, grain or apples from your hand eight times, and it is yours. A camel is kept as a horse is, only it bears drought far better: having drunk its fill, it goes five days without water, and without food it holds out for two weeks. It eats grass by itself where it grows, and in the desert and in winter it needs a feeder or a haystack. Two well-fed camels in one yard have a calf, which grows up in eight well-fed days. An ordinary saddle fits a camel, and over it you can hang saddlebags or packs. It steps a little slower than a horse, but runs three times as long, so it is best for long ways. It is not put to a cart. | `animals/camel` | 0 / 0 | ok |
| `animals:cows` | Cows |  | Wild cows graze in herds in the forest-steppe, and now and then in the steppe, with a bull in every herd. Feed a cow mown grass or grain from your hand eight times, and it is yours. It does not go into the bag: lead it after you, and call the whole herd with a whistle. From spring to autumn cows feed themselves wherever grass grows, and in winter they eat hay from a feeder or a haystack, twice as much as sheep. They always need water, and after ten days without food a cow dies. A well-fed cow can be milked once a day: take an empty bucket in your hand and go up to her. You can see when her udder is full, and she needs no calf to give milk. The milk goes into your bag in jugs, and the bucket stays empty. | `animals/cow` | 1 / 0 | ok |
| `animals:calves` | Calves and bulls |  | With a bull in the herd a fed and watered cow bears a calf: every eight days in spring, and in the other seasons only if she sleeps under a roof. A calf takes the coat of one of its parents, rarely a new one, and grows up in six well-fed days. With eight cows about they raise no more. A wolf leaves cows and bulls alone, but it may carry off a calf if the fence has a gap or its gate is open. A wild bull never attacks first. If someone hits it, it paws the ground, and that is the time to run: then it charges and butts. A tame bull does not butt. | `animals/cow` | 0 / 0 | ok |
| `animals:dogs` | Dogs |  | A dog is raised from a wolf's pup. In spring and in summer wolves have pups by their lairs. Come up to the lair or to a pup and take it in your arms: the whole pack wakes and goes for you, so think of the way home first. At home let the pup out with the action button, and it is yours. It becomes a laika, a yard dog with hanging ears or a shepherd dog, whichever it happens to be, and keeps its coat. Fed with meat or fish, it is grown in about five days. A dog goes with you, or guards the place where you told it to stay. It bites foxes and wolves; round a boar or a bear it runs barking and draws them off you. It brings a small kill to your feet and sits barking by a big one. Told to stay, it barks at strangers but never bites people. Hold your finger on it and choose "Search": it leads you to the nearest beast. A beaten dog does not die: it lies for a day and gets up, sooner if you feed it. A hungry dog neither guards nor searches. Two dogs that live in one place have puppies. | `animals/dog` | 1 / 0 | ok |
| `animals:goats` | Goats |  | Wild goats live in flocks on the rocks and alpine meadows, and now and then on plateaus, with a billy goat in every flock. Feed a goat mown grass or grain from the hand five times and it is yours. It is too big for the bag: lead it behind you, and call the whole flock with a whistle. From spring to autumn goats feed themselves where grass grows, and in winter they eat hay from a feeder or a haystack. They always need water, and with nothing to eat a goat dies after ten days. A fed goat can be milked once a day: take an empty bucket in your hand and walk up to her. She gives half as much milk as a cow, and eats half as much. The billy goat gives no milk, but he grows long warm down in three days: shears take all of it, a knife half. Yarn is spun from the down, and a shawl is knitted from it. | `animals/goat` | 1 / 0 | ok |
| `animals:kids` | Kids and billy goats |  | With a billy goat in the flock a fed and watered goat bears a kid: every six days in spring, and in the other seasons only if she sleeps under a roof. The kid takes the coat of one of its parents, now and then a new one, and is grown up after five well-fed days. Once there are ten goats, they have no more young. Goats jump up ledges two blocks high, where a wolf can't follow. Your own goat climbs rocks after you too, but told to stay it keeps to its place, and a fence holds it. At night a wolf may come for a goat if the fence has a gap or the gate is open. A wild billy goat never attacks first. If you hit him, he lowers his horns, and that is the time to run: then he charges. A tame one doesn't butt. | `animals/goat` | 0 / 0 | ok |
| `animals:cats` | Cats and mice |  | A house cat is won over from the wild. Stand quietly by a wild cat with raw or roasted meat, a perch or a roach in your hand and feed it when it comes up: after a few times it trusts you and goes home with you. Its coat is a matter of luck: tabby, ginger, black, white, tortoiseshell or Siamese. Tell it to stay, and it lives there by itself: it walks about and washes by day, lies down by a burning fire in the evening and sleeps on a bed at night. Fences and doors do not stop it. Told to follow, it goes along with you. At night mice come out to ripe beds and feeders and eat a little. A cat catches them near its home, or near you if it goes with you, and brings them to you. Stroke it and it purrs and comes to trust you more. Sleep with a cat on your bed, and the rested morning lasts half as long again. It never dies: struck, it runs off, hides, and is back in a day. Put meat, fish or a mouse in a feeder near its home. Two cats living in one place have kittens. | `animals/house_cat` | 1 / 0 | ok |
| `animals:ravens` | Ravens |  | Ravens are rare and live in pairs in the woods, in the mountains, on plateaus and in the tundra. A raven is bigger than a crow and black with a blue sheen. Take raw meat, a perch, a roach or grain in your hand and stand calmly: the bird comes down to you by itself. Feed it five times from the hand, and the raven is yours. It does not perch on you, but flies after you and keeps near. One raven goes with a player at a time, the others wait where you left them. About once a day, in daylight, the raven flies off and brings a trifle in its beak: seeds, a feather, a seashell and, once it is used to you, flint and now and then amber. The more it trusts you, the more often it brings things and the better they are. When a dangerous beast is near, the raven cries and circles over you, and a red mark shows which side the beast is on. It does not warn of people. A wounded raven does not die: it flies away and is back a day later, healed. | `animals/raven` | 1 / 0 | ok |
| `animals:sheep` | Sheep |  | Wild sheep graze in flocks on alpine meadows and plateaus, and now and then on ordinary meadows. Feed one mown grass or grain from your hand five times, and it is yours. It does not go into the bag: lead it after you, and call the whole flock with a whistle. From spring to autumn sheep feed themselves wherever grass grows, and in winter they eat hay from a feeder or a haystack. They always need water, and after ten days without food a sheep dies. In three well-fed days its whole fleece grows back, and you can see it on the sheep. Shears are quick and take all the wool, a knife only half. Wool is spun into yarn, and a spinning wheel gets more out of it than bare hands. | `animals/sheep` | 1 / 0 | ok |
| `animals:lambs` | Lambs |  | With a ram in the flock a fed and watered ewe bears a lamb: every five days in spring, and in the other seasons only if she sleeps under a roof. At dusk sheep go under a roof near them or into a shed by themselves, if there is a way in. A lamb takes the breed of one of its parents, rarely a new one, and grows up in four well-fed days. With twelve sheep about they raise no more. A wolf comes now and then for a flock that sleeps in the open. A whole fence with its gate shut keeps it out, but it finds any gap or open gate. Come up to it or keep a fire close by, and it runs away. | `animals/sheep` | 0 / 0 | ok |
| `animals:gardens` | Garden |  | Plant a few flowers or bushes close together under the open sky, and in a day or two guests settle there by themselves. The more kinds of plants a garden has, the more guests live in it, up to a dozen.

Butterflies come to sown flowers, each to its own color. Tits and robins love berry bushes, goldfinches sunflowers and flowers, and in winter bullfinches fly to viburnum, rosehip and rowan. A hedgehog sleeps under thick bushes and comes out in the evening.

Where butterflies live, flowers cross twice as often. The hedgehog catches mice by the beds, and the birds sing at dawn. Nobody can hurt the birds and the hedgehog of a garden. A butterfly can be caught with a net; another will come in its place. If you dig the plants up, the guests leave. | `animals/songbirds` | 1 / 0 | ok |
| `animals:yaks` | Yaks |  | Wild yaks graze the plateaus and the alpine meadows in small herds. They let people be, but whoever hits one is butted hard. Feed a yak mown grass, grain or apples from your hand eight times, and it is yours. It is kept as a cow is: it needs grass or hay and always water, and the cold does it no harm. A yak is not ridden, but it carries packs on its bare back without any saddle: 24 slots of things. Every three well-fed days it can be sheared: up to five pieces of wool with shears, half as many with a knife. Two well-fed yaks in one yard have a calf, which grows up in eight well-fed days. | `animals/yak` | 0 / 0 | ok |
| `biomes:steppe_bloom` | The steppe in bloom |  | Once a year the steppe is covered in flowers for a few days, and each year in other ones: tulips, poppies with flax, or feather grass with sage and adonis. The day is never the same: tulips open in the middle of spring, feather grass towards its end, poppies early in summer. Whoever has been in a steppe hears of it at once, and while it blooms a flower stands over it on their map. | `biomes/steppe` | 4 / 0 | ok |
| `biomes:meteorite` | A stone from the sky |  | Once a year, on a clear night, a stone falls from the sky over the taiga, and each year in another season. It flies over with a glow and a roar, and where it comes down a crater is left with the wood lying round it. For five days a circle on the map shows where to look: the crater is somewhere in it. Go by the smoke and the fallen trees. Until the next sunrise the stone is hot and burns whoever comes close; a bucket of water cools it at once. An iron pickaxe breaks it, and its iron makes a knife, a lamp, a singing bowl and a keepsake. | `biomes/taiga` | 2 / 0 | ok |
| `materials:ore_flowers` | Flowers over ore |  | Some plants grow only where a vein of ore lies close under the grass. Copperwort, a low tuft of blue-green leaves with small violet flowers, grows over copper; rustwort, rust-red stems with small yellow heads, over iron; tinwort, slender grey-blue blades with white stars, over tin; silverweed, a low rosette of silver leaves, over silver; goldbloom, a bush of deep gold flowers, over gold. Where you see a patch of them, dig down through the earth: the ore lies in the stone a few cells under it. Their seeds grow anywhere, so only a wild patch tells of ore. Each of them boils into its own dye: blue-green, rust, slate, silver and gold. | `materials/copper` | 1 / 0 | ok |
| `plants:crossing` | Crossing flowers |  | Wild flowers give seeds of yellow flowers, of white ones on mountain meadows, in birch groves and on river floodplains, of red ones in the steppe. Sow two colours side by side on beds: in bloom, watered or rained on, now and then they give a sprout of a new shade on a free bed next to them. Red and yellow give orange, red and white pink, pink and orange violet, violet and white the rarest, blue. | `plants/grass` | 1 / 0 | ok |
| `plants:resow` | Resowing |  | A bed you reap by hand, with a sickle or in the farming mode is sown again at once with seeds of the same crop: from the bag, or one of the seeds the bed just gave. The fertiliser of the bed stays. Not in winter outside a greenhouse.
Turn it off in «Settings → Game → More settings → Resow when harvesting». | `plants/turnip` | 1 / 0 | ok |
| `plants:winter_berries` | Berries after the frost |  | Rowan, guelder rose and rose hips keep some of their berries on the bare twigs through the winter, and cranberries wait under the snow by the water. Once the mornings turn frosty they grow sweeter: picked then, they are more filling and keep longer, and they serve wherever the autumn ones do. Where the winter stays warm they never sweeten. | `plants/viburnum` | 1 / 0 | ok |
| `materials:far_islands` | Far islands |  | Far out in the open sea, out of sight of the coast, small islands lie by ones, twos and threes. On a warm sea palms grow there and a reef of corals lies round them; in the cold they are bare and rocky. In the rock in the middle of an island gold, silver and platinum are found more often. Corals are broken off by hand from a boat or swimming over them. | `materials/coral` | 1 / 0 | ok |
| `materials:fossils` | Fossils |  | Long before people, other beasts and other forests lived here. Their shells, bones and leaves sank into the mud, and the mud turned to stone. Dig deep in rock, in a cave or into a hillside, and now and then one comes out. Set it on a shelf or a table to look at. | `materials/finds` | 1 / 0 | ok |
| `animals:whistle` | The whistle |  | Whistle, and your animals within forty cells get up and come to you, wherever you told them to wait. With all of them at hand, a second whistle tells them to wait here: so a flock is led from place to place. The whistle is on the wheel of gestures and in an animal's menu (hold your finger on it), and on a computer it has a key of its own too. A hen on her eggs and those asleep in a coop do not get up, and other people's animals do not heed you. | `animals/yard` | 0 / 0 | ok |
| `animals:fish_hours` | Fish bite in their hours |  | Each fish bites in its own hours: some at dawn and at dusk, some by day, the catfish and the burbot at night. Out of its hours a fish bites five times more seldom. Some are about only in their season: the salmon in summer and autumn, the tench in summer, the burbot in autumn and winter. A fish's card in the book tells its hours and season once you have caught it. | `animals/fish` | 1 / 0 | ok |
| `animals:fish_pond` | A fish pond |  | Dig a closed pit and fill it with water from a full bucket: a level of the pit fills at once when as many buckets are poured as it has cells. Soon after the catch, while the fish is still alive (about a minute), hold it in your hand and let it out over the water with the action button: it swims there as yours and bites at any hour; a net scoops it out. River and lake fish go into fresh water, sea fish only into the sea; a trophy is not let go. In spring and summer a pair of one kind has young every three days while there is room: one fish to four cells of water. Dig the pond two cells deep: in water frozen shallower the fish die in winter. | `animals/fish` | 1 / 0 | ok |
| `animals:salmon_run` | The salmon run |  | At the start of every autumn the salmon come up the northern rivers from the sea to spawn, leaping over the rapids and the falls. In the mountains it is the red sockeye, in the taiga and the pines the spotted Atlantic salmon, the biggest of them, in the tundra, the peat bogs and the birch groves the pink salmon. It lasts five days, then those that are left go down the river again. In these days they bite at any hour and swim into fish traps, and in the shallows and in a leap a fish spear takes them: it does not reach far, so wade in knee-deep where they pass and strike the one that has come close and is outlined. The male in his spawning dress is a fine one for a trophy board. The female is cut up with a knife: her roe is salted, spread on a flatbread or cut up for bait, and the fish stays. However many you catch, the river has no fewer of its own fish. | `animals/fish` | 2 / 0 | ok |
| `animals:insects` | Insects |  | A net catches a butterfly with a swing at it. Swept over tall grass, flowers or water it now and then finds a beetle, a grasshopper or a dragonfly: each lives in its own place and season, some only by day. Hold an insect and press the action button to let it go. Pin insects in a case or a frame on a wall: tap it with the insect in hand. The larger an insect, the richer its card. | `animals/insects` | 1 / 0 | ok |
| `animals:flight` | The flight of the birds |  | In spring wedges of birds go north to nest, in autumn south for the winter. It lasts five days, with up to two flocks a day over you, some of them by moonlight. Geese fly over every land, swans over the woods and the tundra, cranes over meadows, steppes and swamps. Some flocks come down to rest: geese and swans on water, cranes on open grass. Walk up close and the whole flock rises at once. Where geese rested their down is left on the shore, so look there once they are gone. A bird call brings a flock down: blow it while a wedge is overhead, and it turns round and lands near you, but each flock only once. A whole goose is roasted with apples over a campfire and feeds four, and the down is sewn into a jacket as warm as a fur coat at a third of its weight, though it soaks through fast. | `animals/flocks` | 3 / 0 | ok |
| `animals:pigs` | Pigs |  | A pig is raised from a boar's young one. In spring and in summer wild boars have piglets by their beds in the woods and the swamps. Come up to the bed or to a piglet and take it in your arms: the boars wake and go for you, so think of the way home first. At home let the piglet out with the action button, and it is yours. It stays brown as a boar, and is grown in about four well-fed days: a sow, or now and then a hog. Put a feeder by the pigs and give them almost anything: rot, what is left of dinner, vegetables, mushrooms, acorns. They need water too, and with nothing to eat a pig dies after eight days. A fed sow with a hog in the yard has two to four piglets at once: every six days in spring, and in the other seasons only if she sleeps under a roof. Those born at home are of any coat: pink, spotted, black, ginger, belted or brown. Once there are ten pigs, they have no more young. At night a wolf may come for a pig if the fence has a gap or the gate is open. | `animals/pig` | 1 / 0 | ok |
| `animals:truffles` | What pigs find and give |  | Pigs smell what grows under the ground. About once a day a fed pig digs up something near its home: a carrot, a turnip, a madder root. Lead it behind you through a wood, and it roots five times as often: under the trees it finds mushrooms, acorns in autumn, and now and then a truffle, a black mushroom that nobody finds without a pig. A truffle with meat makes the most filling dish there is. What a pig has dug up lies on the ground, so look where it rooted. Pigs do not root in winter, when the ground is frozen, and never spoil beds. A grown pig gives more meat and fat than any other beast, and lard besides. Salt it, and it keeps for three months; smoke it in a smokehouse, and it never spoils. | `animals/pig` | 1 / 0 | ok |
| `resources:storm` | Storms |  | A strong wind breaks branches off the trees and now and then fells an old one: after a storm the forest has firewood lying about. On the sea it washes things up on the sandy shore: driftwood, seaweed, shells, now and then a piece of amber. Go down to the beach while they lie there: in a few days the sea takes them back. | `resources/flotsam` | 1 / 0 | ok |
| `animals:manure` | Manure |  | Well kept hens leave droppings at night: they pile up beside the coop, never among the eggs. Put them on a bed, and the crop grows a quarter faster until it is reaped. Better still, put them with cut grass into the compost bin: compost makes a crop grow half as fast again, and it may go on a bed over manure. Left lying, manure is gone in eight days. | `animals/manure` | 1 / 0 | ok |
| `plants:weeds` | Weeds |  | In spring, summer and autumn weeds come up on the beds by themselves, sown or not, about once in three days. Grown, they halve a crop's pace. Weed a bed by hand or with a hoe (a ripe crop is reaped first): the grown weeds give pulled weeds for the compost bin or for fibre. Winter takes them; under a greenhouse they come up half as often. | `plants/weeds` | 1 / 0 | ok |
| `animals:donkeys` | Donkeys and the cart |  | Wild donkeys live in the dry lands: the savanna, the rocky desert and the red rocks. Feed one mown grass, grain or apples from your hand eight times, and it is yours. It is kept as a horse is: it needs grass or hay and always water. Two well-fed donkeys in one yard have a foal, which grows up in eight well-fed days. A donkey is not ridden, but it carries packs without any saddle: 24 slots of things. A cart holds 40 slots, and a donkey or a horse draws it. Take the cart in your hand, go up to your own grown animal and put it to the cart. Then get on and drive, or call the animal and it follows you with the cart. A horse is faster, a donkey runs longer and is slowed less by the same load. How full the cart is can be seen from afar. A cart does not go into deep water and does not jump. Unhitched, it goes back into your bag with everything in it. If the animal dies, the cart and the things stay on the ground. | `animals/donkey` | 1 / 0 | ok |
| `animals:horses` | Horses |  | Wild horses graze in herds in the steppe, and now and then in the forest-steppe. Feed one mown grass, grain or apples from your hand eight times, and it is yours. It does not go into the bag: lead it after you or call it with a whistle. From spring to autumn a horse feeds itself wherever grass grows, and in winter it eats hay from a feeder or a haystack. It always needs water, and after ten days without food it dies. Two well-fed horses in one yard have a foal: every ten days in spring, and in the other seasons only if the mare sleeps under a roof. All wild horses are dun, but a foal may be born bay, chestnut, pinto, grey or black. It grows up in eight well-fed days. | `animals/horse` | 0 / 0 | ok |
| `animals:riding` | Riding |  | Take a saddle in your hand, go up to your own grown horse and saddle it: after that you can ride it. A horse walks faster than you do and never tires of it. Push the stick all the way, and in a moment it breaks into a gallop. A gallop takes the horse's strength, not yours, and the bar of its strength is seen while you ride. When the strength is spent, the horse goes on at a walk and rests. In the saddle you can eat, drink and carry a torch, but to work or fight you have to dismount. Saddlebags hold 16 slots of things, and the horse carries their weight, but a laden horse gallops slower. Only you and your team can ride your horse. If it dies, the saddle and everything in the bags stay on the ground. | `animals/horse` | 1 / 0 | ok |
| `resources:message_bottle` | Message in a bottle |  | Now and then a storm brings a corked bottle to the sandy shore of the sea. Inside is a note from a traveller who walked this land long ago, and a piece of a map. Sometimes instead of the note there is a sheet of notes: read it in the bag to hear the tune and save it to your melodies. Open the bottle in the bag: while the map is in your bag, its red cross shows on the minimap and the map. Dig at the cross with a shovel to find the traveller's little chest. Only you see the cross, but the chest is anyone's who digs there first. Make a bottle of your own from an empty bottle and a branch for a cork: put your note and one small thing into it and throw it into the sea. In a storm a few days later it washes up near another player. | `resources/bottle` | 1 / 0 | ok |
| `tools:fireflies` | Fireflies |  | On calm spring and summer nights fireflies glow over grass, bushes and under the trees, thickest by the water. Swing an empty glass jar among them to catch some: they light it softly for two or three nights, then fly away. | `tools/firefly_jar` | 1 / 0 | ok |
| `tools:gold_panning` | Gold panning |  | Gold washes out of the hills into the rivers. Carve a pan of a log with a knife, stand facing a river with it in hand and wash the sand of its bed. Most washes leave nothing; now and then a grain of gold is left at the bottom, sometimes a flint or a lump of clay. Rivers high in the hills hold more gold than those near the sea, and a stretch of river gives only a few grains a day, so walk along it. Six grains melt with charcoal into a gold bar in the forge. | `tools/gold_pan` | 1 / 0 | ok |
| `tools:climbing` | Climbing |  | A ladder stands against a wall or a cliff, link over link. A rope with a grappling hook is thrown instead: take it in hand and tap a cliff up to 4 cells over your feet, or from the top tap its edge or the ground below. The rope hangs from the edge; push toward the wall to climb up, away from it to climb down, sideways or jump to let go. It stays hanging for anyone until you tap it to take it back; if the edge under the hook is dug away, it falls. | `tools/grapple` | 1 / 0 | ok |
| `tools:boats` | Rafts and boats |  | Take a raft or a boat in hand and press the action facing the water to launch it and get in. Tap one on the water to walk up to it and sit down; a second player can ride along. A raft carries 2 slots of things, a boat 6: its cargo is in the bag, with the chests near you. Hold your finger on it to open the cargo, to take it into the bag or, sitting in it, to get out. The things ride with it and stay in it at the shore; taken into the bag, it keeps them, like a chest. A load slows it down. A boat is faster than a raft, and a tail wind helps both. | `tools/boats` | 1 / 0 | ok |
| `animals:hens` | Hens |  | Wild hens go about the jungle in flocks, and now and then on meadows. Feed one grain or sunflower seeds from your hand three times, or catch it in a live trap, and it is yours. Tell it to stay by a feeder and a waterer. Fed, watered and having slept under a roof, it lays an egg every day, stroked a little more often. A hungry one lays nothing, and after a week without food it dies. It spends the night in a coop or under a roof by a nest: a fox may carry off one asleep in the open, and no fence stops it. What a hen lacks is shown by a mark over it and in its menu: hold your finger on it. | `animals/chicken` | 1 / 0 | ok |
| `animals:chicks` | Chicks |  | For chicks a yard needs a rooster, and a nest or a coop three eggs. In spring, or at any time with a fire burning close by, a hen sits down on them and hatches the chicks in two days. Leave the eggs alone while she sits. A chick takes the breed of one of its parents, rarely a new one, and grows up in four well-fed days. With twelve birds in the yard they raise no more. | `animals/chicken` | 1 / 0 | ok |
| `animals:shellfish` | Shellfish in the sand |  | On wet sand right at the water's edge, look for cells where little bubbles come up: a shellfish breathes under them. Dig such a cell with a shovel and it comes out with the sand. Clams live by the sea, pearl mussels by lakes and rivers; the bubbles move to new places every day. Bake them on a campfire, boil a chowder in a pot, or cut a mussel up for fishing bait. Now and then a mussel holds a pearl: six make a necklace, and one set in silver at the anvil makes a ring. | `animals/shellfish` | 1 / 0 | ok |
| `plants:beekeeping` | Beekeeping |  | Set a hive down among flowers. In spring and summer bees settle in it by themselves within a day or two. The more flowers and blooming trees around (lindens, apple and cherry trees), the faster it fills with honeycombs; in autumn little, in winter none. Open it with a smoker or a burning torch in hand, or the bees sting. A honeycomb pressed by hand gives honey and wax. | `plants/beekeeping` | 1 / 0 | ok |
| `animals:whales` | Whales |  | Whales come up only far out, over the deep open sea, and seldom: years may pass between two of them, and nothing tells of one beforehand. Go out in a boat and be patient. There are two: the dark humpback with its long fins, now and then with a calf, and the grey sperm whale with its blunt head.
A whale is curious about a boat that lies still: it goes by and breathes, then looks at you from right beneath. Row at it, and it dives and is gone. It hurts nobody, and nobody can hurt it. Seldom one leaves with a leap; its wave rocks the boat, but never sinks it.
Where a sperm whale dived a lump of ambergris sometimes floats up: pick it up from the boat within three days. With wax it makes an incense: sleep by it while it burns, and the rested morning lasts twice as long. With fat and wild flowers it makes a perfume: rubbed on, it hides your scent for half a day, and beasts of prey do not go for you first. | `animals/whale` | 1 / 0 | ok |
| `animals:milk` | Milk and cheese |  | Milk can be drunk, but it keeps for only two days. Then it turns sour, and that is no loss: sour milk heated in a clay pot over a fire becomes cottage cheese. In a churn milk, fresh or sour, becomes butter, which keeps longer and fries eggs as well as fat does. For cheese, heat milk with salt in a clay pot: that gives young cheese. Lay it in a cheese press, and in two days it is a cheese that keeps for forty days. Leave it there for six days more, and it becomes aged cheese, which never spoils. A fermenting barrel does not ripen cheese. Porridge and cocoa are boiled with milk, pancakes are fried with it, and syrniki are made of cottage cheese. | `animals/milk` | 1 / 0 | ok |
| `plants:fermenting` | Fermenting |  | A fermenting barrel turns stores into food that keeps. Put wort, juice or roots in brine in it: in a few days they become kvass, beer, cider or sour roots, and the strip on the cell shows how far they have got. Taken out early, they wait and go off as food. Cider left in the barrel a week sours into vinegar for pickles. | `plants/fermenting` | 1 / 0 | ok |
| `plants:herbal_tea` | Herbal tea |  | Wild thyme grows on dry steppes and stony slopes, mint on the banks of lakes and rivers. Dry the sprigs on a drying rack, then brew them with a full waterskin in a clay pot on a campfire. Thyme tea warms you on the road in the cold, mint tea brings your strength back for work. | `plants/herbal_tea` | 1 / 0 | ok |
| `tools:zip_lines` | Zip lines |  | A rope between two posts carries you over a gorge or down a mountain. Set down a post on each side, take the rope in hand, tap the first post, walk to the second and tap it. With a bow you need not walk: tie the rope to the post and shoot a rope arrow, held in the other hand, to the far side. If it falls short, it lies there with the rope. Tap a post to ride: downhill the roller flies by itself, on the level and slightly uphill you go hand over hand, and a steep rope only goes down. A jump lets go. Anyone may ride. To take the rope off, hold a finger on the post. | `tools/zip_line` | 1 / 0 | ok |

## Music themes (`music`, 29)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `music:dawn` | Dawn |  |  | `music` | 0 / 0 | ok |
| `music:place` | A new place |  |  | `music` | 0 / 0 | ok |
| `music:day` | Day |  |  | `music` | 0 / 0 | ok |
| `music:night` | Night |  |  | `music` | 0 / 0 | ok |
| `music:fire` | By the fire |  |  | `music` | 0 / 0 | ok |
| `music:stars` | Starry night |  |  | `music` | 0 / 0 | ok |
| `music:first_snow` | First snow |  |  | `music` | 0 / 0 | ok |
| `music:after_storm` | After the storm |  |  | `music` | 0 / 0 | ok |
| `music:cave` | Cave |  |  | `music` | 0 / 0 | ok |
| `music:home` | Home |  |  | `music` | 0 / 0 | ok |
| `music:spring` | Spring |  |  | `music` | 0 / 0 | ok |
| `music:summer` | Summer |  |  | `music` | 0 / 0 | ok |
| `music:autumn` | Autumn |  |  | `music` | 0 / 0 | ok |
| `music:winter` | Winter |  |  | `music` | 0 / 0 | ok |
| `music:summit` | Summit |  |  | `music` | 0 / 0 | ok |
| `music:boat` | On a boat |  |  | `music` | 0 / 0 | ok |
| `music:sleep` | Sleep |  |  | `music` | 0 / 0 | ok |
| `music:aurora` | Northern lights |  |  | `music` | 0 / 0 | ok |
| `music:rainbow` | Rainbow |  |  | `music` | 0 / 0 | ok |
| `music:rain` | Rain outside |  |  | `music` | 0 / 0 | ok |
| `music:sunset` | Sunset |  |  | `music` | 0 / 0 | ok |
| `music:together` | Friends nearby |  |  | `music` | 0 / 0 | ok |
| `music:fishing` | Fishing |  |  | `music` | 0 / 0 | ok |
| `music:skate` | Skating |  |  | `music` | 0 / 0 | ok |
| `music:swim` | Swimming |  |  | `music` | 0 / 0 | ok |
| `music:road` | On the road |  |  | `music` | 0 / 0 | ok |
| `music:shore` | By the sea |  |  | `music` | 0 / 0 | ok |
| `music:forest` | In the woods |  |  | `music` | 0 / 0 | ok |
| `music:work` | At work |  |  | `music` | 0 / 0 | ok |

## Melodies (`melodies`, 10)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `tools:ode_to_joy` | Ode to Joy |  |  | `tools/instruments` | 0 / 0 | ok |
| `tools:frere_jacques` | Brother John |  |  | `tools/instruments` | 0 / 0 | ok |
| `tools:lullaby` | Lullaby |  |  | `tools/instruments` | 0 / 1 | ok |
| `tools:twinkle` | Twinkle, Little Star |  |  | `tools/instruments` | 0 / 0 | ok |
| `tools:by_the_fire` | By the Fire |  |  | `tools/instruments` | 0 / 0 | ok |
| `tools:dance` | Dance |  |  | `tools/instruments` | 0 / 0 | ok |
| `tools:shepherd` | Shepherd's Tune |  |  | `tools/instruments` | 0 / 0 | ok |
| `tools:road_home` | The Road Home |  |  | `tools/instruments` | 0 / 0 | ok |
| `tools:rain` | Rain |  |  | `tools/instruments` | 0 / 0 | ok |
| `tools:round_dance` | Round Dance |  |  | `tools/instruments` | 0 / 0 | ok |

## Collectible cards (`cards`, 240)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:birch_grove` | Birch grove |  | White trunks, and so much light between them. | `core` | 1 / 0 | ok |
| `core:pine_wood` | Pine wood |  | It smells of resin, and the needles hush every step. | `core` | 1 / 0 | ok |
| `core:maple_wood` | Maple wood |  | In autumn it burns without a flame. | `core` | 1 / 0 | ok |
| `core:taiga` | Taiga |  | Spruces shoulder to shoulder, and no end to them. | `core` | 1 / 0 | ok |
| `core:tundra` | Tundra |  | Low plants under a very tall sky. | `core` | 2 / 0 | ok |
| `core:steppe` | Steppe |  | The wind is the master here, the grass only nods. | `core` | 2 / 0 | ok |
| `core:alpine_meadow` | Alpine meadow |  | Flowers up where the clouds begin. | `core` | 1 / 0 | ok |
| `core:swamp` | Swamp |  | From tussock to tussock, and no hurry. | `core` | 2 / 0 | ok |
| `core:desert` | Desert |  | Sand, sun and a cactus that waits for rain. | `core` | 2 / 0 | ok |
| `core:oasis` | Oasis |  | The water the whole desert dreams of. | `core` | 1 / 0 | ok |
| `core:salt_flat` | Salt flat |  | The sea went away and left its floor behind. | `core` | 1 / 0 | ok |
| `core:red_rocks` | Red rocks |  | The evening sun lives in them all day long. | `core` | 1 / 0 | ok |
| `core:savanna` | Savanna |  | The shade of one acacia is enough for everyone. | `core` | 1 / 0 | ok |
| `core:jungle` | Jungle |  | Green above, green below, and green in between. | `core` | 1 / 0 | ok |
| `core:mangrove` | Mangroves |  | Trees on tiptoe at the very edge of the sea. | `core` | 1 / 0 | ok |
| `core:palm_beach` | Palm beach |  | Warm sand, and the coconuts fall by themselves. | `core` | 1 / 0 | ok |
| `core:reef` | Coral reef |  | A garden nobody waters. | `core` | 1 / 0 | ok |
| `core:island` | Island |  | Land you can walk all the way round. | `core` | 3 / 0 | ok |
| `core:ice_waste` | Ice waste |  | White to the very edge, and past the edge white again. | `core` | 1 / 0 | ok |
| `core:glacier` | Glacier |  | A river that has been flowing for a thousand years. | `core` | 1 / 0 | ok |
| `core:volcano` | Volcano |  | The mountain breathes in its sleep. | `core` | 1 / 0 | ok |
| `core:crystal_cave` | Crystal cave |  | The dark here is full of light. | `core` | 1 / 0 | ok |
| `core:mushroom_cave` | Mushroom cave |  | They glow so that it is not so lonely. | `core` | 1 / 0 | ok |
| `core:lava_cave` | Lava cave |  | Warm even in winter, but not for long walks. | `core` | 1 / 0 | ok |
| `core:flooded_cave` | Flooded cave |  | This water has never seen the sun. | `core` | 1 / 0 | ok |
| `core:gem_cave` | Gem grotto |  | The mountain hid this till you brought a light. | `core` | 5 / 0 | ok |
| `core:rainbow` | Rainbow |  | That is how rain says sorry. | `core` | 0 / 0 | ok |
| `core:storm` | Thunderstorm |  | Count the seconds from the flash to the thunder. | `core` | 0 / 0 | ok |
| `core:downpour` | Downpour |  | The sky tipped over like a bucket. | `core` | 0 / 0 | ok |
| `core:hail` | Hail |  | Winter is throwing pebbles. | `core` | 0 / 0 | ok |
| `core:dense_fog` | Thick fog |  | The world ends three steps away. | `core` | 0 / 0 | ok |
| `core:morning_fog` | Morning mist |  | The lake has pulled up its blanket. | `core` | 0 / 0 | ok |
| `core:sandstorm` | Sandstorm |  | Today the desert came to visit by itself. | `core` | 0 / 0 | ok |
| `core:leaf_fall` | Leaf fall |  | The trees let go of all they no longer need. | `core` | 0 / 0 | ok |
| `core:snowfall` | Snowfall |  | The quietest weather there is. | `core` | 0 / 0 | ok |
| `core:blizzard` | Blizzard |  | Best listened to from beside a stove. | `core` | 0 / 0 | ok |
| `core:aurora` | Northern lights |  | The night shows what it has been sewing. | `core` | 0 / 0 | ok |
| `core:fireflies` | Fireflies |  | Stars that wanted to look at the grass. | `core` | 0 / 0 | ok |
| `core:tulips` | Tulips in bloom |  | Once a year the steppe dresses up. | `core` | 1 / 0 | ok |
| `core:poppies` | Poppies in bloom |  | A red sea that makes no sound. | `core` | 1 / 0 | ok |
| `core:feathers` | Feather grass |  | Silver waves without any water. | `core` | 1 / 0 | ok |
| `core:wildfire` | Forest fire |  | The forest will remember it, and grow back. | `core` | 0 / 0 | ok |
| `core:eclipse` | Eclipse |  | Noon, and the crickets are singing. | `core` | 1 / 0 | ok |
| `core:meteorite` | Meteorite |  | A guest from afar, and with a gift. | `core` | 1 / 0 | ok |
| `core:bird_flight` | Flight of the birds |  | They know the way without a map. | `core` | 2 / 0 | ok |
| `core:bear` | Bear |  | The master of the forest. Best met by eyes alone, from afar. | `core` | 3 / 0 | ok |
| `core:wolf` | Wolf |  | Where you see one, look for three more. | `core` | 3 / 0 | ok |
| `core:boar` | Boar |  | First it runs, and then it thinks. | `core` | 3 / 0 | ok |
| `core:deer` | Deer |  | It hears you before you see it. | `core` | 3 / 0 | ok |
| `core:fox` | Fox |  | Just passing by. Still, count your supplies. | `core` | 3 / 0 | ok |
| `core:hare` | Hare |  | All ears, and the rest is legs. | `core` | 3 / 0 | ok |
| `core:hedgehog` | Hedgehog |  | Stern on the outside, kind on the inside. | `core` | 2 / 0 | ok |
| `core:squirrel` | Squirrel |  | She remembers half her hiding places. The other half become trees. | `core` | 3 / 0 | ok |
| `core:cat` | Wild cat |  | Lives by itself and lets you live nearby. | `core` | 2 / 0 | ok |
| `core:frog` | Frog |  | Sings only about the rain, but with feeling. | `core` | 1 / 0 | ok |
| `core:owl` | Owl |  | She knows who walks at night, and tells nobody. | `core` | 1 / 0 | ok |
| `core:grouse` | Black grouse |  | He sings with his eyes shut and hears nothing. | `core` | 2 / 0 | ok |
| `core:crow` | Crow |  | She has seen everything and will discuss it. | `core` | 1 / 0 | ok |
| `core:duck` | Duck |  | Calm on top, busy paddling underneath. | `core` | 2 / 0 | ok |
| `core:sparrow` | Sparrow |  | Small, but there are many of them. | `core` | 1 / 0 | ok |
| `core:lion` | Lion |  | By day the king of the shade, by night of the whole savanna. | `core` | 2 / 0 | ok |
| `core:gazelle` | Gazelle |  | You blinked, and it is already on the horizon. | `core` | 2 / 0 | ok |
| `core:zebra` | Zebra |  | Best not to come up from behind. | `core` | 2 / 0 | ok |
| `core:ostrich` | Ostrich |  | It cannot fly and does not mind one bit. | `core` | 2 / 0 | ok |
| `core:fennec` | Fennec |  | It hears a beetle crawl under the sand. | `core` | 2 / 0 | ok |
| `core:monitor` | Monitor |  | It basks from dawn and is in no hurry till noon. | `core` | 2 / 0 | ok |
| `core:scorpion` | Scorpion |  | Watch your step, at night above all. | `core` | 2 / 0 | ok |
| `core:camel` | Camel |  | One good drink, and five days without a thought of water. | `core` | 3 / 0 | ok |
| `core:moose` | Moose |  | It crosses a bog as if it were a puddle. | `core` | 2 / 0 | ok |
| `core:beaver` | Beaver |  | Gnaws in the evening, and gnaws in the morning too. | `core` | 2 / 0 | ok |
| `core:heron` | Heron |  | Better at waiting than any angler. | `core` | 2 / 0 | ok |
| `core:crocodile` | Crocodile |  | That was not a log. | `core` | 2 / 0 | ok |
| `core:viper` | Viper |  | An honest hiss: step back, and all will be well. | `core` | 2 / 0 | ok |
| `core:grass_snake` | Grass snake |  | Playing dead, and peeking. | `core` | 2 / 0 | ok |
| `core:turtle` | Pond turtle |  | Always at home, so why hurry. | `core` | 2 / 0 | ok |
| `core:snow_leopard` | Snow leopard |  | If you have seen it, it has long been watching you. | `core` | 2 / 0 | ok |
| `core:ibex` | Ibex |  | Your wall is its staircase. | `core` | 2 / 0 | ok |
| `core:yak` | Yak |  | A walking fur coat with a kind heart. | `core` | 3 / 0 | ok |
| `core:marmot` | Marmot |  | One whistles, all of them hide. | `core` | 2 / 0 | ok |
| `core:pika` | Pika |  | It makes hay all summer. For itself. | `core` | 2 / 0 | ok |
| `core:eagle` | Golden eagle |  | Its shadow arrives first. | `core` | 2 / 0 | ok |
| `core:ptarmigan` | Ptarmigan |  | In winter only the snow can see it. | `core` | 2 / 0 | ok |
| `core:horse` | Horse |  | Easier to befriend with an apple in hand. | `core` | 3 / 0 | ok |
| `core:cow` | Cow |  | She thinks slowly, but of pleasant things. | `core` | 3 / 0 | ok |
| `core:sheep` | Sheep |  | A cloud that came down for some grass. | `core` | 3 / 0 | ok |
| `core:goat` | Goat |  | It eats everything, then gives you a look. | `core` | 3 / 0 | ok |
| `core:pig` | Pig |  | Eats anything, and finds you a truffle. | `core` | 4 / 0 | ok |
| `core:hen` | Hen and rooster |  | He announces the morning, she gets on with it. | `core` | 4 / 0 | ok |
| `core:donkey` | Donkey |  | Not stubborn, just a mind of its own. | `core` | 3 / 0 | ok |
| `core:dog` | Dog |  | Once a wolf cub, now a friend. | `core` | 1 / 0 | ok |
| `core:raven` | Raven |  | It remembers who fed it. | `core` | 3 / 0 | ok |
| `core:goose` | Goose |  | First to pick the way south. | `core` | 2 / 0 | ok |
| `core:swan` | Swan |  | The lake minds its manners when it is here. | `core` | 1 / 0 | ok |
| `core:crane` | Crane |  | Spring begins with its call. | `core` | 1 / 0 | ok |
| `core:butterfly` | Butterfly |  | A flower that decided to fly. | `core` | 6 / 0 | ok |
| `core:bat` | Bat |  | By day it hangs upside down and thinks of midges. | `core` | 2 / 0 | ok |
| `core:salamander` | Fire salamander |  | Lovely to look at. Do not touch. | `core` | 2 / 0 | ok |
| `core:mole` | Mole |  | Digs without looking, but with all its heart. | `core` | 2 / 0 | ok |
| `core:cave_crayfish` | Cave crayfish |  | Shakes hands with a claw. | `core` | 2 / 0 | ok |
| `core:cave_spider` | Cave spider |  | Waits for guests, patiently. | `core` | 2 / 0 | ok |
| `core:centipede` | Centipede |  | Afraid of the light. Hold your torch high. | `core` | 2 / 0 | ok |
| `core:cave_fish` | Blind fish |  | No eyes, yet it finds the bait. | `core` | 1 / 0 | ok |
| `core:roach` | Roach |  | The first fish of every angler. | `core` | 1 / 0 | ok |
| `core:perch` | Perch |  | Striped, and always hungry. | `core` | 1 / 0 | ok |
| `core:pike` | Pike |  | Grants no wishes, but bites willingly. | `core` | 1 / 0 | ok |
| `core:tench` | Tench |  | Takes the bait slowly and with dignity. | `core` | 1 / 0 | ok |
| `core:burbot` | Burbot |  | Awake when all the others are asleep in the cold. | `core` | 1 / 0 | ok |
| `core:catfish` | Catfish |  | The owner of the deepest pool. | `core` | 1 / 0 | ok |
| `core:salmon` | Salmon |  | Swims home against the whole river. | `core` | 8 / 0 | ok |
| `core:cod` | Cod |  | A fish of cold and honest seas. | `core` | 1 / 0 | ok |
| `core:parrotfish` | Parrotfish |  | It paints itself, and never the same way twice. | `core` | 1 / 0 | ok |
| `core:smith` | Smith |  | Strike while it glows. | `core` | 1 / 0 | ok |
| `core:smelter` | Smelter |  | A stone goes in, a river comes out. | `core` | 2 / 0 | ok |
| `core:potter` | Potter |  | The clay already knows what it will become. | `core` | 2 / 0 | ok |
| `core:weaver` | Weaver |  | Thread by thread, and the cold stays outside. | `core` | 1 / 0 | ok |
| `core:joiner` | Joiner |  | Measure seven times, then once more. | `core` | 1 / 0 | ok |
| `core:tanner` | Tanner |  | Patience and salt turn a hide into leather. | `core` | 3 / 0 | ok |
| `core:dyer` | Dyer |  | Madder, woad and a little courage. | `core` | 1 / 0 | ok |
| `core:miller` | Miller |  | The stone goes round, and the bread comes nearer. | `core` | 1 / 0 | ok |
| `core:carver` | Carver |  | The hare was in the log all along. | `core` | 7 / 0 | ok |
| `core:glassblower` | Glassblower |  | Sand that has learned to let the light through. | `core` | 2 / 0 | ok |
| `core:shipwright` | Shipwright |  | First the keel, and then the dream. | `core` | 2 / 0 | ok |
| `core:trapper` | Trapper |  | A good trap gives nothing away. | `core` | 2 / 0 | ok |
| `core:against_bear` | Against a bear |  | One of you two will have to step back. | `core` | 2 / 0 | ok |
| `core:against_wolf` | Against a wolf |  | Keep your back to a tree. | `core` | 2 / 0 | ok |
| `core:against_boar` | Against a boar |  | Step aside in time: that is the whole art. | `core` | 2 / 0 | ok |
| `core:against_lion` | Against a lion |  | It leaps far. A spear reaches farther. | `core` | 2 / 0 | ok |
| `core:against_crocodile` | Against a crocodile |  | Just never argue with it in the water. | `core` | 2 / 0 | ok |
| `core:archer` | Archer |  | Breathe out, and only then let go. | `core` | 1 / 0 | ok |
| `core:spearman` | Spearman |  | A long answer to sharp teeth. | `core` | 0 / 0 | ok |
| `core:swordsman` | Swordsman |  | The straw man never complains. | `core` | 1 / 0 | ok |
| `core:duel` | Duel |  | Shake hands before it and after it. | `core` | 0 / 0 | ok |
| `core:road` | The road |  | The farther you go, the lighter the thoughts. | `core` | 0 / 0 | ok |
| `core:night_road` | Night road |  | A lantern shows three steps, and three are enough. | `core` | 0 / 0 | ok |
| `core:rain_road` | In the rain |  | You cannot get any wetter, so there is no hurry. | `core` | 0 / 0 | ok |
| `core:snow_road` | Through the snow |  | A line of footprints behind, and none ahead. | `core` | 0 / 0 | ok |
| `core:ice_road` | On the ice |  | A whole lake as smooth as a thought. | `core` | 0 / 0 | ok |
| `core:swimming` | Swimming |  | The water holds you if you let it. | `core` | 0 / 0 | ok |
| `core:boat` | By boat |  | The oars count the time. | `core` | 0 / 0 | ok |
| `core:raft` | By raft |  | The river knows the way by itself. | `core` | 0 / 0 | ok |
| `core:rope` | On the rope |  | Do not look down. Well, maybe just once. | `core` | 0 / 0 | ok |
| `core:underground` | Underground |  | A mountain seen from the inside. | `core` | 0 / 0 | ok |
| `core:heights` | On the heights |  | From here your house is no bigger than a nut. | `core` | 0 / 0 | ok |
| `core:rider` | On horseback |  | Four legs are good, six are better. | `core` | 0 / 0 | ok |
| `core:hut` | Wattle shelter |  | The first roof is always the best one. | `core` | 1 / 0 | ok |
| `core:well_roof` | Well |  | Look in, and the sky looks back at you. | `core` | 1 / 0 | ok |
| `core:cabin` | Log cabin |  | Smoke over the chimney: somebody is home. | `core` | 1 / 0 | ok |
| `core:mud_hut` | Whitewashed hut |  | Clay, straw and bare feet. | `core` | 1 / 0 | ok |
| `core:watchtower` | Watchtower |  | You can see tomorrow's guests from here. | `core` | 1 / 0 | ok |
| `core:stall` | Market stalls |  | Come closer, looking costs nothing. | `core` | 1 / 0 | ok |
| `core:gazebo` | Gazebo |  | A house for conversations. | `core` | 1 / 0 | ok |
| `core:bakery` | Bakery |  | The road here can be found by the smell. | `core` | 1 / 0 | ok |
| `core:bell_tower` | Bell tower |  | Its voice reaches farther than any road. | `core` | 1 / 0 | ok |
| `core:glasshouse` | Glasshouse |  | Summer lives here all year round. | `core` | 1 / 0 | ok |
| `core:fisher_hut` | Fisher's hut |  | The fish swim right under the floor. | `core` | 1 / 0 | ok |
| `core:stone_bridge` | Stone bridge |  | Two banks shook hands. | `core` | 1 / 0 | ok |
| `core:round_tower` | Round tower |  | No corners, so there is nowhere to sulk. | `core` | 1 / 0 | ok |
| `core:covered_bridge` | Covered bridge |  | A bridge that is afraid of the rain. | `core` | 1 / 0 | ok |
| `core:terem` | Terem |  | Carved windows, and a tale in every one. | `core` | 1 / 0 | ok |
| `core:lighthouse` | Lighthouse |  | It is awake so that others get home. | `core` | 1 / 0 | ok |
| `core:vegetables` | Kitchen garden |  | Weed it in the morning, and by evening it smiles. | `core` | 0 / 0 | ok |
| `core:flowers` | Flower garden |  | Two flowers met, and there was a third one. | `core` | 0 / 0 | ok |
| `core:giant` | Giant crop |  | Somebody has been eating too well. | `core` | 0 / 0 | ok |
| `core:orchard` | Orchard |  | Plant a tree, and someone will sit in its shade. | `core` | 4 / 0 | ok |
| `core:mushrooms` | Mushrooms |  | Every one of them deserves a bow. | `core` | 5 / 0 | ok |
| `core:bread` | Bread |  | This smell wakes up the whole house. | `core` | 3 / 0 | ok |
| `core:honey` | Honey |  | A summer that fits in a jar. | `core` | 1 / 0 | ok |
| `core:stew` | Stew |  | Everyone brings something, and everyone is full. | `core` | 8 / 0 | ok |
| `core:barrel` | From the barrel |  | Leave it alone, it knows what it is doing. | `core` | 1 / 0 | ok |
| `core:smoked` | Smokehouse |  | Smoke can be useful too. | `core` | 1 / 0 | ok |
| `core:cheese` | Cheese dairy |  | Milk that has learned patience. | `core` | 2 / 0 | ok |
| `core:scarecrow` | Scarecrow |  | It has no friends among the crows. | `core` | 2 / 0 | ok |
| `core:fossils` | Fossils |  | Someone lived here long before your house. | `core` | 3 / 0 | ok |
| `core:amber` | Amber |  | A drop of a forest that is long gone. | `core` | 1 / 0 | ok |
| `core:geode` | Geode |  | A plain stone outside, a night sky within. | `core` | 1 / 0 | ok |
| `core:gold_panner` | Gold panner |  | A bucket of sand and a grain of joy. | `core` | 1 / 0 | ok |
| `core:sea_gifts` | Gifts of the sea |  | The storm always pays for the noise. | `core` | 3 / 0 | ok |
| `core:bottle` | Message in a bottle |  | Somebody far away was thinking of someone. | `core` | 2 / 0 | ok |
| `core:treasure` | Treasure |  | The map did not lie. | `core` | 1 / 0 | ok |
| `core:trophy` | Trophy fish |  | It was THIS big, honestly. | `core` | 0 / 0 | ok |
| `core:campfire` | By the fire |  | The best stories start in the middle. | `core` | 0 / 0 | ok |
| `core:concert` | Concert |  | Nobody rehearsed, and it came out well. | `core` | 0 / 0 | ok |
| `core:helpers` | Helping hands |  | Two people do the work of three. | `core` | 0 / 0 | ok |
| `core:barter` | A fair trade |  | Both went home pleased. | `core` | 0 / 0 | ok |
| `core:whale` | Whale |  | Came to look at your boat. Found it small. | `core` | 0 / 0 | ok |
| `animals:stag_antlers` | Stag antlers |  | A point for every autumn. | `animals/trophies` | 1 / 0 | ok |
| `animals:moose_antlers` | Moose antlers |  | Broad enough to lie in, like a hammock. | `animals/trophies` | 1 / 0 | ok |
| `animals:ibex_horns` | Ibex horns |  | Every ridge on them was lived through on a cliff. | `animals/trophies` | 1 / 0 | ok |
| `animals:gazelle_horns` | Gazelle horns |  | Curved like a lyre. | `animals/trophies` | 1 / 0 | ok |
| `animals:yak_horns` | Yak horns |  | A lock of its brow stayed on them for memory. | `animals/trophies` | 1 / 0 | ok |
| `animals:boar_tusks` | Boar tusks |  | A pair, tied with a cord. | `animals/trophies` | 1 / 0 | ok |
| `animals:bear_claw` | Bear claw |  | It stripped bark and reached for honey. | `animals/trophies` | 1 / 0 | ok |
| `animals:wolf_fang` | Wolf fang |  | Worn by those who fear the night no more. | `animals/trophies` | 1 / 0 | ok |
| `animals:crocodile_skull` | Crocodile skull |  | Smiling still. | `animals/trophies` | 1 / 0 | ok |
| `animals:lion_mane` | Lock of a lion's mane |  | Warm as an evening on the savanna. | `animals/trophies` | 1 / 0 | ok |
| `animals:ostrich_plume` | Ostrich plume |  | Lighter than it looks, and softer too. | `animals/trophies` | 1 / 0 | ok |
| `animals:eagle_feather` | Golden eagle feather |  | It has seen the mountains from above. | `animals/trophies` | 1 / 0 | ok |
| `animals:viper_slough` | Viper slough |  | The viper has grown, and left its shirt behind. | `animals/trophies` | 1 / 0 | ok |
| `resources:crystal` | Rock crystal |  | Clear rock crystal from the walls of a crystal cave. It glows softly in the dark. | `resources/caves` | 1 / 0 | ok |
| `resources:amethyst` | Amethyst |  | Violet quartz that grows in whole brushes in the amethyst caves. | `resources/caves` | 1 / 0 | ok |
| `resources:emerald` | Emerald |  | A deep green stone, the dearer the clearer it is. | `resources/caves` | 1 / 0 | ok |
| `resources:topaz` | Topaz |  | A golden stone, as warm as a candle in the dark of its cave. | `resources/caves` | 1 / 0 | ok |
| `resources:ruby` | Ruby |  | A crimson stone that glows like an ember. | `resources/caves` | 1 / 0 | ok |
| `resources:turquoise` | Turquoise |  | A sky-blue stone in a net of dark veins. | `resources/caves` | 1 / 0 | ok |
| `resources:mammoth_tusk` | Mammoth tusk |  | It lay in the frozen ground for thousands of years. Makes handles for steel tools, a flute, figurines and an arch. An iron pickaxe frees it from the ground of the tundra and the ice waste, a steel one from the ice of a glacier. | `resources/snow` | 1 / 0 | ok |
| `materials:ammonite` | Ammonite |  | A shell turned to stone long ago. Found now and then deep in rock. | `materials/finds` | 1 / 0 | ok |
| `materials:fossil_bone` | Fossil bone |  | The bone of a beast that lived long before people, turned to stone. Found only deep in rock. | `materials/finds` | 1 / 0 | ok |
| `materials:leaf_fossil` | Leaf imprint |  | A flat stone split along the print of a fern leaf from a forest long gone. Found only deep in rock. | `materials/finds` | 1 / 0 | ok |
| `materials:lodestone` | Lodestone |  | A heavy black stone that iron sticks to, found now and then digging stone. A sliver of it floating on water turns to the north. | `materials/finds` | 1 / 0 | ok |
| `materials:geode` | Geode |  | A plain stone, hollow and full of violet crystals inside. | `materials/finds` | 1 / 0 | ok |
| `materials:amber` | Amber |  | Old resin, warm to the touch, with a tiny midge caught inside. | `materials/finds` | 1 / 0 | ok |
| `materials:seashell` | Seashell |  | A small shell found in the sand. Strung on a cord, it makes beads. | `materials/finds` | 1 / 0 | ok |
| `materials:murex` | Murex snail |  | A rare spiny sea snail, found in the sand of a tropical beach. Boiled into the purple dye. | `materials/finds` | 1 / 0 | ok |
| `materials:feather` | Feather |  | A bird's feather: found in the grass, and hens of your yard drop them. Goes into arrows, pillows and a hair ornament. | `materials/finds` | 1 / 0 | ok |
| `animals:roach` | Roach |  | A small river fish. It's roasted on a campfire. | `animals/fish` | 1 / 0 | ok |
| `animals:perch` | Perch |  | A striped fish of rivers and lakes. It's roasted on a campfire. | `animals/fish` | 1 / 0 | ok |
| `animals:tench` | Tench |  | A slow golden-green fish of summer swamps and backwaters. It's roasted on a campfire. | `animals/fish` | 1 / 0 | ok |
| `animals:burbot` | Burbot |  | A cold-water fish of the north that bites on winter nights. It's roasted on a campfire. | `animals/fish` | 1 / 0 | ok |
| `animals:pike` | Pike |  | A predator of quiet backwaters. It's roasted on a campfire. | `animals/fish` | 1 / 0 | ok |
| `animals:catfish` | Catfish |  | A big fish of warm swamps and rivers. It's roasted on a campfire. | `animals/fish` | 1 / 0 | ok |
| `animals:salmon` | Salmon |  | A fish of cold northern rivers. It's roasted on a campfire. | `animals/fish` | 1 / 0 | ok |
| `animals:cod` | Cod |  | A sea fish of the cold coast. It's roasted on a campfire. | `animals/fish` | 1 / 0 | ok |
| `animals:parrotfish` | Parrotfish |  | A bright fish of the warm sea. It's roasted on a campfire. | `animals/fish` | 1 / 0 | ok |
| `animals:spawning_sockeye` | Sockeye in spawning dress |  | A male of the salmon run in the mountain rivers: red, with a green head and a hooked jaw. The heaviest go on a trophy board. It's roasted on a campfire. | `animals/fish` | 1 / 0 | ok |
| `animals:roe_sockeye` | Sockeye with roe |  | A female sockeye, full of red roe. Cut it up with a knife to take the roe out: the fish stays. | `animals/fish` | 1 / 0 | ok |
| `animals:spawning_atlantic` | Atlantic salmon in spawning dress |  | A male of the salmon run in the rivers of the taiga: brown with dark and red spots, the biggest of the salmon. The heaviest go on a trophy board. It's roasted on a campfire. | `animals/fish` | 1 / 0 | ok |
| `animals:roe_atlantic` | Atlantic salmon with roe |  | A female Atlantic salmon, full of red roe. Cut it up with a knife to take the roe out: the fish stays. | `animals/fish` | 1 / 0 | ok |
| `animals:spawning_pink` | Pink salmon in spawning dress |  | A male of the salmon run in the rivers of the tundra, the peat bogs and the birch groves: small, with a high hump and pink sides. The heaviest go on a trophy board. It's roasted on a campfire. | `animals/fish` | 1 / 0 | ok |
| `animals:roe_pink` | Pink salmon with roe |  | A female pink salmon, full of red roe. Cut it up with a knife to take the roe out: the fish stays. | `animals/fish` | 1 / 0 | ok |
| `animals:butterfly_white` | Cabbage white |  | A white butterfly with black wingtips, common over meadows and gardens. Let it go, or pin it in a case. | `animals/insects` | 1 / 0 | ok |
| `animals:butterfly_yellow` | Brimstone |  | A lemon-yellow butterfly, one of the first in spring. Let it go, or pin it in a case. | `animals/insects` | 1 / 0 | ok |
| `animals:butterfly_orange` | Small tortoiseshell |  | An orange butterfly with black blotches, fond of nettles and flowers. Let it go, or pin it in a case. | `animals/insects` | 1 / 0 | ok |
| `animals:butterfly_blue` | Common blue |  | A small sky-blue butterfly of sunny meadows. Let it go, or pin it in a case. | `animals/insects` | 1 / 0 | ok |
| `animals:butterfly_purple` | Purple emperor |  | A large dark purple butterfly with a white band, a rare find. Let it go, or pin it in a case. | `animals/insects` | 1 / 0 | ok |
| `animals:ladybird` | Ladybird |  | A little red beetle with black spots, found in the grass from spring to autumn. | `animals/insects` | 1 / 0 | ok |
| `animals:stag_beetle` | Stag beetle |  | A big beetle with antlers like a stag's. Rarely found in the grass in summer, by day or night. | `animals/insects` | 1 / 0 | ok |
| `animals:rose_chafer` | Rose chafer |  | A shining green beetle that sits on flowers in spring and summer. | `animals/insects` | 1 / 0 | ok |
| `animals:grasshopper` | Grasshopper |  | A green jumper of the tall grass, chirping in summer and autumn. | `animals/insects` | 1 / 0 | ok |
| `animals:dragonfly` | Dragonfly |  | A quick blue flier over the water on summer days. | `animals/insects` | 1 / 0 | ok |
| `animals:pearl` | Pearl |  | A smooth glimmering pearl, found now and then in a mussel. Strung on a necklace or set in a ring. | `animals/shellfish` | 1 / 0 | ok |

## A traveller's camps (`camps`, 6)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `tools:sunken_rowboat_lies` | Sunken rowing boat |  |  | `tools/sunken_boats` | 2 / 0 | ok |
| `tools:sunken_longboat_lies` | Sunken fishing boat |  |  | `tools/sunken_boats` | 2 / 0 | ok |
| `tools:sunken_ribs_lies` | Ribs of an old boat |  |  | `tools/sunken_boats` | 2 / 0 | ok |
| `tools:hide_tent_camp` | Camp with a hide tent |  |  | `tools/camps` | 20 / 0 | ok |
| `tools:canopy_camp` | Camp under a canopy |  |  | `tools/camps` | 23 / 0 | ok |
| `tools:tent_camp` | Camp with a tent |  |  | `tools/camps` | 17 / 0 | ok |

## Natures of the tame animals (`natures`, 6)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:gentle` | gentle |  |  | `core` | 0 / 0 | ok |
| `core:brave` | brave |  |  | `core` | 0 / 0 | ok |
| `core:timid` | timid |  |  | `core` | 0 / 0 | ok |
| `core:lazy` | lazy |  |  | `core` | 0 / 0 | ok |
| `core:lively` | lively |  |  | `core` | 0 / 0 | ok |
| `core:calm` | calm |  |  | `core` | 0 / 0 | ok |

## Kinds of products for a pot (`pot_kinds`, 9)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:meat` | meat |  |  | `core` | 0 / 6 | ok |
| `core:fish` | fish |  |  | `core` | 0 / 24 | ok |
| `core:egg` | eggs |  |  | `core` | 0 / 2 | ok |
| `core:grain` | grain |  |  | `core` | 0 / 2 | ok |
| `core:mushroom` | mushrooms |  |  | `core` | 0 / 10 | ok |
| `core:vegetable` | vegetables |  |  | `core` | 0 / 15 | ok |
| `core:berry` | berries and fruit |  |  | `core` | 0 / 27 | ok |
| `core:milk` | milk |  |  | `core` | 0 / 3 | ok |
| `core:honey` | honey |  |  | `core` | 0 / 1 | ok |

## illnesses (`illnesses`, 8)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:upset_stomach` | Upset stomach |  | From stale food or raw water: satiety goes faster and work tires more for a while | `core` | 0 / 0 | ok |
| `core:cold` | Cold |  | From being long wet in the cold: you sneeze and feel the cold more for a while | `core` | 0 / 0 | ok |
| `animals:centipede_venom` | Centipede bite |  | For a couple of minutes health does not come back by itself. A bandage helps. | `animals/centipede` | 0 / 1 | ok |
| `animals:salamander_skin` | Salamander's poison |  | The head swims a little from the poison of its skin. It passes by itself in less than a minute. | `animals/salamander` | 0 / 1 | ok |
| `animals:scorpion_sting` | Scorpion's sting |  | Your leg has gone numb: for a minute you walk slower. | `animals/scorpion` | 0 / 1 | ok |
| `animals:viper_venom` | Viper's bite |  | For a couple of minutes health does not come back by itself. A bandage still helps. | `animals/viper` | 0 / 1 | ok |
| `plants:wasp_stings` | Wasp stings |  | Swollen from the stings: work tires you more for a minute and a half. | `plants/wasp_nest` | 0 / 1 | ok |
| `plants:bee_stings` | Bee stings |  | Swollen from the stings: work tires you more for a couple of minutes. | `plants/beekeeping` | 0 / 2 | ok |

## phenomena (`phenomena`, 8)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:eclipse` | Solar eclipse |  |  | `core` | 0 / 2 | ok |
| `biomes:tulip_bloom` | Tulips in the steppe |  |  | `biomes/steppe` | 9 / 2 | ok |
| `biomes:poppy_bloom` | Poppies in the steppe |  |  | `biomes/steppe` | 7 / 2 | ok |
| `biomes:feather_bloom` | Feather grass in the steppe |  |  | `biomes/steppe` | 9 / 2 | ok |
| `biomes:meteorite` | Meteorite |  |  | `biomes/taiga` | 1 / 2 | ok |
| `animals:salmon_run` | Salmon run |  |  | `animals/fish` | 17 / 2 | ok |
| `animals:flight_north` | Birds flying north |  |  | `animals/flocks` | 3 / 2 | ok |
| `animals:flight_south` | Birds flying south |  |  | `animals/flocks` | 3 / 2 | ok |

## blueprints (`blueprints`, 50)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:hut` | Wattle shelter |  |  | `core` | 0 / 1 | ok |
| `core:cabin` | Log cabin |  |  | `core` | 0 / 1 | ok |
| `core:house` | House with windows |  |  | `core` | 0 / 0 | ok |
| `core:terem` | Two-storey terem |  |  | `core` | 0 / 1 | ok |
| `core:canopy` | Canopy |  |  | `core` | 0 / 0 | ok |
| `core:cellar` | Cellar |  |  | `core` | 0 / 0 | ok |
| `core:smithy` | Smithy |  |  | `core` | 0 / 0 | ok |
| `core:glasshouse` | Glasshouse |  |  | `core` | 0 / 1 | ok |
| `core:footbridge` | Footbridge |  |  | `core` | 0 / 0 | ok |
| `core:pier` | Pier |  |  | `core` | 0 / 0 | ok |
| `core:bridge` | Railed bridge |  |  | `core` | 0 / 0 | ok |
| `core:stone_bridge` | Stone arch bridge |  |  | `core` | 0 / 1 | ok |
| `core:palisade` | Palisade |  |  | `core` | 0 / 0 | ok |
| `core:watchtower` | Watchtower |  |  | `core` | 0 / 1 | ok |
| `core:stone_wall` | Stone wall with towers |  |  | `core` | 0 / 0 | ok |
| `core:lighthouse` | Lighthouse |  |  | `core` | 0 / 1 | ok |
| `core:garden` | Fenced garden |  |  | `core` | 0 / 0 | ok |
| `core:stairs` | Steps up a slope |  |  | `core` | 0 / 0 | ok |
| `core:gazebo` | Gazebo |  |  | `core` | 0 / 1 | ok |
| `core:square` | Square with a well |  |  | `core` | 0 / 0 | ok |
| `core:dugout` | Dugout |  |  | `core` | 0 / 0 | ok |
| `core:mud_hut` | Whitewashed hut |  |  | `core` | 0 / 1 | ok |
| `core:timber_house` | Timber-framed house |  |  | `core` | 0 / 0 | ok |
| `core:brick_house` | Brick house |  |  | `core` | 0 / 0 | ok |
| `core:inn` | Inn |  |  | `core` | 0 / 0 | ok |
| `core:keep` | Keep |  |  | `core` | 0 / 0 | ok |
| `core:woodshed` | Woodshed |  |  | `core` | 0 / 0 | ok |
| `core:shed` | Shed |  |  | `core` | 0 / 0 | ok |
| `core:bakery` | Bakery |  |  | `core` | 0 / 1 | ok |
| `core:barn` | Barn |  |  | `core` | 0 / 0 | ok |
| `core:pottery` | Pottery |  |  | `core` | 0 / 0 | ok |
| `core:shop` | Shop |  |  | `core` | 0 / 0 | ok |
| `core:ford` | Stepping-stone ford |  |  | `core` | 0 / 0 | ok |
| `core:well_roof` | Well with a roof |  |  | `core` | 0 / 1 | ok |
| `core:boathouse` | Boathouse |  |  | `core` | 0 / 0 | ok |
| `core:fisher_hut` | Fisher's hut on piles |  |  | `core` | 0 / 1 | ok |
| `core:covered_bridge` | Covered bridge |  |  | `core` | 0 / 1 | ok |
| `core:embankment` | Embankment |  |  | `core` | 0 / 0 | ok |
| `core:wattle_fence` | Wattle fence |  |  | `core` | 0 / 0 | ok |
| `core:log_gate` | Log gate |  |  | `core` | 0 / 0 | ok |
| `core:bell_tower` | Bell tower |  |  | `core` | 0 / 1 | ok |
| `core:round_tower` | Round tower |  |  | `core` | 0 / 1 | ok |
| `core:barracks` | Barracks |  |  | `core` | 0 / 0 | ok |
| `core:town_gate` | Town gate |  |  | `core` | 0 / 0 | ok |
| `core:path` | Path with a kerb |  |  | `core` | 0 / 0 | ok |
| `core:flower_bed` | Flower bed with benches |  |  | `core` | 0 / 0 | ok |
| `core:stall` | Market stalls |  |  | `core` | 0 / 1 | ok |
| `core:street` | Street with lanterns |  |  | `core` | 0 / 0 | ok |
| `core:church` | Church |  |  | `core` | 0 / 0 | ok |
| `core:hall` | Feasting hall |  |  | `core` | 0 / 0 | ok |

## terrain (`terrain`, 1)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:default` | Standard terrain |  | The noises and numbers every world's land is laid out by. | `core` | 0 / 0 | ok |

## skills (`skills`, 18)

| Id | Title | Category | Description | Bundle | Links out / in | Check |
|---|---|---|---|---|---|---|
| `core:gathering` | Forage |  | Berries, herbs, fiber, fruit and mowing. Gathers faster, sometimes takes one more. Levels open woven things: the wicker bag, bracelet and door wreath at 1, the grass cape and bast shoes at 2, the vase and flower frame at 3. | `core` | 1 / 0 | ok |
| `core:chopping` | Chopping |  | Trees and bushes with an axe. Chops faster, tires less, sometimes gets an extra log. Levels open the log wall, the raft and charcoal at 1, tar at 3. | `core` | 1 / 0 | ok |
| `core:digging` | Digging |  | Earth, sand, stone and ore. Digs faster, sometimes gets one more piece of ore; from level 3 ore hidden behind the stone you strike now and then glints through it, deeper with each level. Digging up what you placed yourself gives no experience. Levels open cut stone and slate at 1, the well at 2, stone furniture at 3. | `core` | 1 / 0 | ok |
| `core:crafting` | Craftsmanship |  | Things by hand, at the workbench, loom and kiln. Crafts faster; tools and clothes come out sturdier. Levels open new recipes up to the tenth: leather and cloth at 1, pottery and the forge at 2, dyes at 3, lamps at 4, then the boat, the composite bow and its glue, the brick stove and the bell. | `core` | 1 / 0 | ok |
| `core:smithing` | Smithing |  | Metal at the forge, the bloomery and the anvil, and metal tools. Smelts and forges faster; what is forged comes out sturdier. Levels open new recipes: the copper bar at once, copper tools at 3, bronze at 5, the bloomery at 6, iron at 7, steel at 9, the finest work at 10. | `core` | 1 / 0 | ok |
| `core:building` | Building |  | Walls, floors, blueprints and furniture. Builds faster; opens big doors and the boardwalk, paving and roof tiles, then windows. | `core` | 1 / 0 | ok |
| `core:cooking` | Cook |  | Roasting, stew, bread and everything cooked on fire. Cooks faster, sometimes makes a bigger portion. Levels open salting and dried berries at 1, stews, pastila and bread at 2, the smokehouse at 3, drinks at 4. Teas are herbalism. | `core` | 1 / 0 | ok |
| `core:herbalism` | Herbalism |  | Bandages, poultices, herbal teas and medicines. Makes them faster; medicines heal more, teas drive an illness out sooner, stale food or raw water makes you ill less often, and seeds of plants and trees are found more often. Levels open new recipes: the bandage at once, the poultice and dried herbs at 1, teas at 2, rosehip tea at 3, puffball powder at 4, nettle salve at 6, the herbal blend at 8, the healing balm at 10. | `core` | 1 / 0 | ok |
| `core:hunting` | Hunt |  | Animals with weapons and bare hands. Strikes faster and harder, misses less, stalks closer to the wary and reads their trails ever farther back; butchering sometimes gives more meat; opens the snare. | `core` | 1 / 0 | ok |
| `core:fishing` | Fishing |  | Fish with a rod and a fish spear. Bites come sooner, sometimes pulls out two, the fish spear misses less; opens the fish trap, the winter rod and the ice auger. | `core` | 1 / 0 | ok |
| `core:swimming` | Swim |  | Grows while you swim or row. Swims faster and tires less in the water. | `core` | 1 / 0 | ok |
| `core:farming` | Farm |  | Beds with a hoe, sowing, watering and harvest. Works the beds faster, sometimes harvests one more. | `core` | 1 / 0 | ok |
| `core:physique` | Physique |  | The body grows tougher from heavy loads, wounds, hunger, thirst, cold and heat. Every second level adds a cell of health, every level 6 kg to the weight you can carry. | `core` | 1 / 0 | ok |
| `core:toolmaking` | Tools |  | Axes, pickaxes, shovels, knives, rods and other tools. The more of them you have made, the better the new ones come out. | `core` | 1 / 0 | ok |
| `core:armoury` | Weapons |  | Swords, spears, bows and slings. The more of them you have made, the better the new ones come out. | `core` | 1 / 0 | ok |
| `core:tailoring` | Clothes |  | Clothes, shoes and bags. The more of them you have sewn, the better the new ones come out. | `core` | 1 / 0 | ok |
| `core:jewellery` | Ornaments |  | Rings, beads, pendants, bracelets. The more of them you have made, the better the new ones come out. | `core` | 1 / 0 | ok |
| `core:joinery` | Furniture |  | Furniture, chests and musical instruments. The more of them you have made, the better the new ones come out. | `core` | 1 / 0 | ok |
